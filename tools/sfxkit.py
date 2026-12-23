"""A small sound-design kit for Brelm's code-made sounds (numpy only), used by tools/make_sfx.py.

Everything works on float arrays at 44.1 kHz: mono is shape (n,), stereo is (n, 2).
The pieces, roughly from the bottom up:
  noise, pink, brown           coloured noise
  filt / stft_filt              a still filter (any gain curve), or one that moves over time
  peak / formant_gain           resonant peaks, for throats, bodies and cavities
  saw / pulse / glottal         band-limited sources, and a breathing voice source with jitter
  modes                         struck objects: damped partials (metal, glass, wood)
  bubble                        a water drop or bubble (a rising, dying tone)
  room                          a stereo room: early reflections and a tail whose highs die first
  pan / width / place           where a sound sits
  loop_xfade / circular         seamless loops
  loudness / match              level matching, so a new sound sits where the old one did
"""
import numpy as np, wave, subprocess, os

SR = 44100
rng = np.random.default_rng(2026)


def seed(s):
    global rng
    rng = np.random.default_rng(s)
    return rng


def T(d):
    return np.arange(int(round(d * SR))) / SR


def N(d):
    return int(round(d * SR))


# ---------------------------------------------------------------- noise
def noise(n):
    return rng.standard_normal(n)


def _colour(n, power):
    X = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1]
    y = np.fft.irfft(X / f ** (power / 2), n)
    return y / (np.std(y) + 1e-12)


def pink(n):
    return _colour(n, 1.0)


def brown(n):
    return _colour(n, 2.0)


# ---------------------------------------------------------------- filters
def filt(x, gain):
    """A still filter: gain is a function of frequency (Hz array) -> amplitude. Circular, so loops stay seamless."""
    if x.ndim == 2:
        return np.stack([filt(x[:, c], gain) for c in range(x.shape[1])], 1)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * gain(f), len(x))


def lp(x, fc, order=2):
    return filt(x, lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order)))


def hp(x, fc, order=2):
    return filt(x, lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order)))


def bp(x, lo, hi, order=2):
    return filt(x, lambda f: 1 / np.sqrt(1 + (f / hi) ** (2 * order)) / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order)))


def peak(f, fc, bw, gain=1.0):
    """A resonance's amplitude at frequencies f: centre fc, bandwidth bw (Hz)."""
    return gain / np.sqrt(1 + ((f - fc) / (bw / 2)) ** 2)


def formant_gain(f, peaks, floor=0.0):
    return floor + sum(peak(f, c, w, a) for c, w, a in peaks)


def stft_filt(x, gain, win=2048, hop=256):
    """A filter that moves: gain(t, f) -> amplitude, t the frame times (s, column), f the bin frequencies (row).
    Overlap-add with a Hann window; the length is kept."""
    if x.ndim == 2:
        return np.stack([stft_filt(x[:, c], gain, win, hop) for c in range(x.shape[1])], 1)
    n = len(x)
    pad = np.concatenate([np.zeros(win), x, np.zeros(win)])
    w = np.hanning(win + 1)[:-1]
    starts = np.arange(0, len(pad) - win, hop)
    frames = np.stack([pad[s:s + win] * w for s in starts])
    F = np.fft.rfft(frames, axis=1)
    t = ((starts + win / 2 - win) / SR)[:, None]
    f = np.fft.rfftfreq(win, 1 / SR)[None, :]
    F *= gain(t, f)
    out = np.zeros(len(pad))
    norm = np.zeros(len(pad))
    y = np.fft.irfft(F, win, axis=1)
    for i, s in enumerate(starts):
        out[s:s + win] += y[i] * w
        norm[s:s + win] += w * w
    out /= np.maximum(norm, 1e-6)
    return out[win:win + n]


def track(points, t):
    """A value over time from [(time, value), ...], linear between them; t may be an array of any shape."""
    ts, vs = zip(*points)
    return np.interp(t, ts, vs)


def formants_moving(x, tracks, tilt=0.0, floor=0.0, win=1024, hop=128):
    """Formants that glide: tracks is a list of (centre points, bandwidth points, gain points),
    each a [(time, value), ...] list. tilt is dB per octave above 500 Hz (negative darkens)."""
    def g(t, f):
        out = np.full(np.broadcast(t, f).shape, floor)
        for cs, bs, gs in tracks:
            out = out + peak(f, track(cs, t), track(bs, t), track(gs, t))
        if tilt:
            out = out * (np.maximum(f, 500) / 500) ** (tilt / 6.02)
        return out
    return stft_filt(x, g, win, hop)


# ---------------------------------------------------------------- sources
def _blep(p, dt):
    y = np.zeros_like(p)
    a = p < dt
    q = p[a] / dt[a]
    y[a] = q + q - q * q - 1
    b = p > 1 - dt
    q = (p[b] - 1) / dt[b]
    y[b] = q * q + q + q + 1
    return y


def phase_of(freq, n=None, start=0.0):
    freq = np.broadcast_to(np.asarray(freq, float), (n,)) if n else np.asarray(freq, float)
    return (start + np.cumsum(freq) / SR) % 1.0, freq / SR


def saw(freq, n=None, start=0.0):
    p, dt = phase_of(freq, n, start)
    return 2 * p - 1 - _blep(p, np.maximum(dt, 1e-9))


def pulse(freq, width=0.5, n=None, start=0.0):
    p, dt = phase_of(freq, n, start)
    dt = np.maximum(dt, 1e-9)
    p2 = (p + 1 - width) % 1.0
    return (2 * p - 1 - _blep(p, dt)) - (2 * p2 - 1 - _blep(p2, dt))


def sine(freq, n=None, start=0.0):
    p, _ = phase_of(freq, n, start)
    return np.sin(2 * np.pi * p)


def wobble(n, rate, depth, smooth=None):
    """A slow random wander around 1.0 (for drifting pitch): rate in Hz, depth as a fraction."""
    k = max(4, int(n / SR * rate) + 4)
    pts = rng.standard_normal(k)
    y = np.interp(np.linspace(0, k - 3, n), np.arange(k), pts)
    return 1 + depth * y


def glottal(f0, jitter=0.01, shimmer=0.08, breath=0.15, tilt=-6.0, rough=0.0):
    """A voice's source: a band-limited buzz at pitch f0 (array, Hz) with jitter (pitch shake) and shimmer
    (loudness shake) cycle to cycle, breath noise riding the pulses, and a spectral tilt (dB/oct, negative darkens).
    rough adds a subharmonic (period doubling), the rattle of a growl or a fry."""
    n = len(f0)
    f0 = f0 * (1 + jitter * lp(noise(n), 60) / 0.2)
    src = saw(f0)
    if rough:
        src = src * (1 - rough) + rough * saw(f0 * 0.5) * (0.6 + 0.4 * np.sign(sine(f0 * 0.5)))
    src *= 1 + shimmer * lp(noise(n), 40) / 0.15
    p, _ = phase_of(f0)
    gate = 0.4 + 0.6 * np.clip(np.cos(np.pi * p), 0, 1) ** 2
    src = src + breath * hp(noise(n), 400) * gate
    return filt(src, lambda f: (np.maximum(f, 200) / 200) ** (tilt / 6.02))


# Vowel formants (centre Hz, bandwidth Hz, gain) for a grown voice
VOWELS = {
    "a": [(800, 80, 1.0), (1150, 90, 0.5), (2900, 120, 0.25), (3900, 130, 0.1), (4950, 140, 0.05)],
    "e": [(400, 70, 1.0), (1600, 80, 0.35), (2700, 100, 0.25), (3300, 120, 0.15), (4950, 120, 0.05)],
    "i": [(270, 60, 1.0), (2300, 90, 0.3), (3000, 100, 0.25), (3500, 120, 0.12)],
    "o": [(450, 70, 1.0), (800, 80, 0.4), (2830, 100, 0.12), (3500, 130, 0.08)],
    "u": [(325, 50, 1.0), (700, 60, 0.25), (2530, 170, 0.06), (3500, 180, 0.04)],
    "m": [(250, 60, 1.0), (1100, 200, 0.06), (2500, 300, 0.03)],
}


def vowel_tracks(seq, scale=1.0):
    """[(time, vowel), ...] -> formant tracks for formants_moving; scale shifts the formants (a smaller throat > 1)."""
    out = []
    for k in range(4):
        cs, bs, gs = [], [], []
        for t, v in seq:
            fm = VOWELS[v][min(k, len(VOWELS[v]) - 1)]
            cs.append((t, fm[0] * scale)); bs.append((t, fm[1] * scale)); gs.append((t, fm[2] if k < len(VOWELS[v]) else 0))
        out.append((cs, bs, gs))
    return out


# ---------------------------------------------------------------- objects
def modes(d, partials, strike=0.0015, n=None):
    """A struck thing: partials is [(Hz, amplitude, decay seconds to -60 dB), ...]; strike is the contact time."""
    x = T(d)
    out = np.zeros(len(x))
    for f, a, t60 in partials:
        ph = rng.uniform(0, 2 * np.pi)
        out += a * np.sin(2 * np.pi * f * x + ph) * np.exp(-6.9 * x / t60)
    att = np.minimum(1, x / max(strike, 1e-4)) * np.minimum(1, (d - x) / (0.15 * d))   # no click where it is cut
    return out * att


def metal(f0, d, ratios=(1, 2.76, 5.40, 8.93, 13.34), decay=1.0, bright=0.6, spread=0.004):
    """A small metal bar or plate: inharmonic partials, the high ones dying fast."""
    ps = []
    for k, r in enumerate(ratios):
        for det in (-spread, spread):
            ps.append((f0 * r * (1 + det + rng.uniform(-0.002, 0.002)), bright ** k / 2, decay / (1 + 0.8 * k)))
    return modes(d, ps)


def bubble(d, f0, rise=1.0, decay=40.0):
    """A water drop or bubble (after van den Doel): a tone that rises as it dies."""
    x = T(d)
    f = f0 * (1 + rise * x * decay / 10)
    return sine(f) * np.exp(-x * decay) * np.minimum(1, x / 0.0006) * np.minimum(1, (d - x) / (0.2 * d))


def crackle(n, rate, sharp=0.0008, lo=600, hi=7000):
    """Fire, embers, dry things snapping: little bursts at random, rate per second."""
    out = np.zeros(n)
    m = max(4, int(sharp * 8 * SR))
    k = rng.poisson(rate * n / SR)
    for i in rng.integers(0, max(1, n - m), k):
        tt = np.arange(m) / SR
        out[i:i + m] += rng.standard_normal(m) * np.exp(-tt / sharp) * rng.uniform(0.2, 1) ** 2
    return bp(out, lo, hi)


# ---------------------------------------------------------------- space
def room(x, rt60=1.2, size=0.5, wet=0.3, damp=0.6, predelay=0.012, er=0.5, stereo=True, circular=False):
    """A room: a few early reflections and a dense tail whose highs die faster (damp, 0..1).
    size scales the early reflection spread (0.1 a cupboard, 1 a hall). Stereo tails are decorrelated.
    circular=True wraps the tail onto the start (for loops); else the result is longer by the tail."""
    mono = x if x.ndim == 1 else x.mean(1)
    tail = N(rt60 * 1.1)
    L = len(mono) if circular else len(mono) + tail
    outs = []
    for c in range(2 if stereo else 1):
        ir = np.zeros(tail)
        # the tail: noise whose decay time falls with frequency
        win, hop = 512, 128
        nfr = tail // hop + 1
        F = (rng.standard_normal((nfr, win // 2 + 1)) + 1j * rng.standard_normal((nfr, win // 2 + 1)))
        f = np.fft.rfftfreq(win, 1 / SR)[None, :]
        tt = (np.arange(nfr) * hop / SR)[:, None]
        t60 = rt60 / (1 + damp * 3 * (f / 4000) ** 1.2)
        F *= np.exp(-6.9 * tt / t60) * np.minimum(1, tt / 0.03 + 0.05)
        y = np.fft.irfft(F, win, axis=1) * np.hanning(win)
        diff = np.zeros(tail + win)
        for i in range(nfr):
            s = i * hop
            if s >= tail:
                break
            diff[s:s + win] += y[i]
        ir += diff[:tail] / (np.sqrt(np.sum(diff ** 2)) + 1e-9)
        # early reflections
        for k in range(10):
            dly = predelay + size * rng.uniform(0.004, 0.06)
            i = N(dly)
            if i < tail:
                ir[i] += er * rng.uniform(0.3, 1) * (0.85 ** k) * rng.choice([-1, 1])
        ir[:N(predelay * 0.5)] = 0
        if circular:
            irc = np.zeros(L)
            for s in range(0, tail, L):
                seg = ir[s:s + L]
                irc[:len(seg)] += seg
            Y = np.fft.irfft(np.fft.rfft(mono) * np.fft.rfft(irc), L)
        else:
            Y = np.fft.irfft(np.fft.rfft(mono, L) * np.fft.rfft(ir, L), L)
        Y *= np.sqrt(np.mean(mono ** 2)) / (np.sqrt(np.mean(Y ** 2)) + 1e-12)
        outs.append(Y)
    dry = to_stereo(x) if stereo else (x if x.ndim == 1 else x.mean(1))
    dry = np.concatenate([dry, np.zeros((L - len(dry),) + dry.shape[1:])]) if L > len(dry) else dry
    wetsig = np.stack(outs, 1) if stereo else outs[0]
    return dry * (1 - wet) + wetsig * wet


def to_stereo(x):
    return np.stack([x, x], 1) if x.ndim == 1 else x


def pan(x, p):
    """Constant-power pan: p from -1 (left) to 1 (right); p may be an array (a moving sound)."""
    a = (np.asarray(p) + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * np.sqrt(2)


def width(x, w=1.0, delay=0.0007, circular=False):
    """Widen a mono sound: a tiny delay on one side and a little mid/side spread (circular for loops)."""
    d = N(delay)
    l = x
    r = np.roll(x, d) if circular else np.concatenate([np.zeros(d), x[:len(x) - d]])
    mid, side = (l + r) / 2, (l - r) / 2
    return np.stack([mid + w * side, mid - w * side], 1)


def place(buf, x, at):
    """Add x into buf starting at sample at (clipped at the end)."""
    if at < 0:
        x, at = x[-at:], 0
    if at >= len(buf):
        return buf
    m = min(len(x), len(buf) - at)
    buf[at:at + m] += x[:m]
    return buf


def place_wrap(buf, x, at):
    """Add x into a loop buffer starting at sample at, wrapping round the end (a seamless loop)."""
    n = len(buf)
    at %= n
    i = 0
    while i < len(x):
        m = min(len(x) - i, n - at)
        buf[at:at + m] += x[i:i + m]
        i += m
        at = 0
    return buf


def loop_xfade(x, xf=2.0):
    """Make a loop by fading its last xf seconds into its first (equal power); the result is xf shorter."""
    n = N(xf)
    head, body = x[:n].copy(), x[n:].copy()
    r = np.linspace(0, 1, n)
    if x.ndim == 2:
        r = r[:, None]
    body[-n:] = body[-n:] * np.cos(r * np.pi / 2) + head * np.sin(r * np.pi / 2)
    return body


# ---------------------------------------------------------------- shape and level
def env(points, n):
    """Piecewise-linear envelope from [(time s, level), ...] over n samples."""
    return np.interp(np.arange(n) / SR, *zip(*points))


def adsr(n, a=0.005, d=0.05, s=0.7, r=0.1, curve=2.0):
    x = np.arange(n) / SR
    L = n / SR
    e = np.where(x < a, (x / max(a, 1e-6)), np.where(x < a + d, 1 - (1 - s) * ((x - a) / max(d, 1e-6)), s))
    rel = np.clip((L - x) / max(r, 1e-6), 0, 1)
    return e * rel ** curve


def fade(x, a=0.003, r=0.03):
    x = x.copy()
    n1, n2 = N(a), N(r)
    if n1:
        x[:n1] *= np.linspace(0, 1, n1)[(slice(None),) + (None,) * (x.ndim - 1)]
    if n2:
        x[-n2:] *= np.linspace(1, 0, n2)[(slice(None),) + (None,) * (x.ndim - 1)] ** 2
    return x


def sat(x, drive=2.0):
    """Soft saturation, level kept roughly the same."""
    return np.tanh(x * drive) / np.tanh(drive)


def norm(x, peak=0.9):
    return x / (np.max(np.abs(x)) + 1e-12) * peak


def loudness(x):
    """The loudest 300 ms, in dB RMS (mono sum) - how the mix was measured (scripts/level.gd MIX)."""
    m = x if x.ndim == 1 else x.mean(1)
    w = N(0.3)
    if len(m) <= w:
        return 10 * np.log10(np.mean(m ** 2) + 1e-12)
    c = np.convolve(m ** 2, np.ones(w) / w, "valid")
    return 10 * np.log10(c.max() + 1e-12)


def match(x, target_db, ceiling=0.97):
    """Set x to the old sound's loudness, so it sits where it did in the mix; a soft ceiling keeps peaks in."""
    y = x * 10 ** ((target_db - loudness(x)) / 20)
    pk = np.max(np.abs(y))
    if pk > ceiling:
        # tame the few peaks above the ceiling, then level again
        y = np.where(np.abs(y) > 0.7, np.sign(y) * (0.7 + (ceiling - 0.7) * np.tanh((np.abs(y) - 0.7) / (ceiling - 0.7))), y)
    return y


def trim(x, floor_db=-60.0, tail=0.05):
    """Cut a one-shot's silent end (a room's tail below floor_db of the peak), with a short fade."""
    m = np.abs(x if x.ndim == 1 else x.max(1))
    keep = np.nonzero(m > np.max(m) * 10 ** (floor_db / 20))[0]
    end = min(len(x), keep[-1] + N(tail)) if len(keep) else len(x)
    return fade(x[:end], 0, min(tail, end / SR / 4))


def save(out_dir, name, x, ogg=False):
    x = np.clip(to_stereo(x), -1, 1)
    wp = os.path.join(out_dir, name + ".wav")
    with wave.open(wp, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wp, "-c:a", "libvorbis", "-q:a", "5",
                        os.path.join(out_dir, name + ".ogg")], check=True)
        os.remove(wp)
