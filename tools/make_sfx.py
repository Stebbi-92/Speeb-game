"""Brelm's code-made sounds, the ones still heard in the game, made again with more detail (2026-12).

Run: python3 tools/make_sfx.py assets/audio [name ...]

Each sound is one function below. Each is levelled to where the old sound sat in the mix (LEVEL, the loudest
300 ms in dB, as scripts/level.gd MIX was measured), so the game's volumes still hold. Loops are made whole
in their own length, so they repeat without a seam. The DSP pieces are in tools/sfxkit.py.

The sounds that have recorded takes (name_1.ogg ...) are not here: the game plays those. The older
generators (tools/make_audio.py, make_audio2.py) now write only those takes' unused fallbacks.
Two sounds are made in the game itself, not here: the whistle (world/whistle.gd) and the townsfolk's
murmur (world/babble.gd).
"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxkit as K
from sfxkit import SR, T, N, noise, pink, brown, lp, hp, bp, filt, peak, env, place, place_wrap, fade, sat, pan, width, room

# Where each old sound sat (loudest 300 ms, dB), measured 2026-12-23 from the files they replace
LEVEL = {
    "birds": -18.7, "cave": -12.4, "combat": -8.3, "drone": -8.0, "glitchbed": -12.7, "heartbeat": -12.5,
    "lull": -12.9, "whispers": -16.2, "saucer_hum": -9.6, "choir": -8.0, "horror_deep": -6.0,
    "carve": -16.0, "dissolve": -10.9, "glitch": -8.7, "hiss": -14.7, "ripple": -11.0, "spit": -12.9,
    "beam": -8.8, "censer": -18.0, "chitter": -16.5, "critter_1": -8.9, "critter_2": -8.0, "drink": -8.8,
    "grapple": -14.5, "lantern": -17.0, "relic": -13.5, "skitter": -19.0, "spider_hiss": -13.1,
    "unseen_breath": -14.0, "unseen_call": -8.8, "unseen_click": -20.0, "unseen_scream": -8.2,
    "step": -20.2, "shell": -26.0, "horse_engine": -12.6, "whistle_1": -8.0, "whistle_2": -8.0, "whistle_3": -8.0,
}
# (a few very quiet ones are lifted by 2-6 dB: they were hard to hear at all; the audit's "quiet ones" note)

SOUNDS = {}   # name -> (function, ogg?)
LOOP_WAV = {"horse_engine"}   # loops kept as .wav: the game sets their pitch every frame, and their import loops them
ONE_SHOT_OGG = {"whistle_1", "whistle_2", "whistle_3", "choir", "unseen_call", "unseen_breath", "unseen_click", "unseen_scream", "horror_deep"}   # the rest of the oggs are loops


def sound(name, ogg=False):
    def reg(fn):
        SOUNDS[name] = (fn, ogg)
        return fn
    return reg


def cyc(f, d):
    """f rounded to a whole number of cycles in d seconds, so a loop of d seconds closes on itself."""
    return round(f * d) / d


# ================================================================= beds (loops)

@sound("drone", ogg=True)
def drone():
    """The low drone (the title, the prologue, the tenth trial): beating fifths, a slow-breathing organ of air."""
    D = 22.0; x = T(D); n = len(x)
    out = np.zeros(n)
    # the body: band-limited reeds on A1 and E2, each a pair a hair apart so they beat
    for f, a in [(55, 1.0), (55.27, 0.8), (82.41, 0.55), (82.6, 0.35), (110.2, 0.3), (164.8, 0.12), (27.5, 0.5)]:
        out += a * K.saw(np.full(n, cyc(f, D)), start=K.rng.uniform())
    # the reeds' colour opens and closes, very slowly (whole cycles in the loop)
    sw = 0.5 + 0.5 * np.sin(2 * np.pi * x / 11 + 0.3) * np.sin(2 * np.pi * x / 22)
    out = K.stft_filt(np.tile(out, 3), lambda t, f: 1 / np.sqrt(1 + (f / (220 + 520 * np.interp(t % D, x, sw))) ** 4))[n:2 * n]
    # air: a low wind in the pipes, and a faint overtone choir high above
    air = bp(pink(n), 80, 600) * (0.6 + 0.4 * np.sin(2 * np.pi * x / 7.333))
    hi = sum(a * np.sin(2 * np.pi * cyc(f, D) * x + K.rng.uniform(0, 6)) * (0.5 + 0.5 * np.sin(2 * np.pi * x / D * k + k))
             for k, (f, a) in enumerate([(440, .05), (660.5, .035), (880.3, .02), (1320.7, .01)], 1))
    out = out / np.std(out) + 0.25 * air / np.std(air) + hi * 6
    out *= 0.78 + 0.22 * np.sin(2 * np.pi * x / 11.0)
    return room(width(out, 0.5, circular=True), rt60=3.0, size=1.0, wet=0.35, damp=0.7, circular=True)


@sound("whispers", ogg=True)
def whispers():
    """Whispers in the dark: several unseen speakers, each with its own throat and place, saying nothing."""
    D = 22.0; n = N(D)
    out = np.zeros((n, 2))
    voices = [(-0.7, 1.0, 1.0), (0.6, 1.12, 0.8), (-0.2, 0.9, 0.55), (0.9, 1.25, 0.45), (0.15, 1.05, 0.35)]
    for pos, scale, gain in voices:
        t0 = t = K.rng.uniform(0, D)
        far = 1 - gain   # the fainter, the further: darker and wetter
        sp = np.zeros(n)
        while t < t0 + D - 1.0:
            # a phrase of 2 to 7 syllables, then a pause
            for _ in range(K.rng.integers(2, 8)):
                syl = whisper_syllable(scale)
                place_wrap(sp, syl * K.rng.uniform(0.5, 1.0), N(t))
                t += len(syl) / SR * K.rng.uniform(0.75, 1.0)
            t += K.rng.uniform(0.6, 2.5)
        sp = lp(sp, 7000 - 4000 * far)
        out += pan(sp * gain, pos + 0.15 * np.sin(2 * np.pi * np.arange(n) / SR / D * K.rng.integers(1, 3)))
    return room(out, rt60=2.4, size=0.8, wet=0.4, damp=0.6, circular=True)


CONS = {   # unvoiced consonants: (centre Hz, bandwidth Hz, length s)
    "s": (6500, 3500, 0.11), "sh": (3000, 1800, 0.12), "f": (5000, 7000, 0.08), "h": (1500, 2500, 0.07),
    "k": (2200, 1500, 0.025), "t": (4500, 3000, 0.02), "p": (900, 1200, 0.018), "th": (6000, 6000, 0.07),
}


def whisper_syllable(scale=1.0):
    """One whispered syllable: a consonant, then a breathed vowel gliding toward the next."""
    c = K.rng.choice(list(CONS)); v1, v2 = K.rng.choice(list("aeiou"), 2)
    fc, bw, cl = CONS[c]
    m = N(cl)
    cons = filt(noise(m), lambda f: peak(f, fc * scale, bw)) * np.hanning(m) ** (0.5 if cl > 0.05 else 2)
    vd = K.rng.uniform(0.12, 0.3); vm = N(vd)
    vow = K.formants_moving(hp(noise(vm), 300), K.vowel_tracks([(0, v1), (vd, v2)], scale), tilt=-2)
    vow *= np.sin(np.pi * np.arange(vm) / vm) ** 1.5
    end = ""
    if K.rng.random() < 0.35:
        end = K.rng.choice(["s", "sh", "t", "f"])
    parts = [cons * 0.7, vow / (np.std(vow) + 1e-9) * 0.25]
    if end:
        fc, bw, cl = CONS[end]; m = N(cl)
        parts.append(filt(noise(m), lambda f: peak(f, fc * scale, bw)) * np.hanning(m) * 0.5)
    return np.concatenate(parts)


@sound("birds", ogg=True)
def birds():
    """Birds in the ruins: a warbler's run, a two-note whistler, a far dove, and chips from the brush, over leaves."""
    D = 22.0; n = N(D); x = T(D)
    out = np.zeros((n, 2))

    def chirp(d, f0, f1, harm=0.15, trill=0.0, trill_rate=0.0):
        tt = T(d); u = tt / d
        f = f0 + (f1 - f0) * (3 * u * u - 2 * u ** 3)
        if trill:
            f = f * (1 + trill * np.sin(2 * np.pi * trill_rate * tt))
        s = K.sine(f) + harm * K.sine(2 * f) + harm * 0.3 * K.sine(3 * f)
        return s * np.sin(np.pi * u) ** 1.5

    # the warbler: quick runs of falling-rising notes, 1.5 to 2.5 s long, from the left of the ruin
    t = 0.7
    while t < D:
        run = []
        k = K.rng.integers(6, 14); base = K.rng.uniform(3600, 4800)
        for i in range(k):
            d = K.rng.uniform(0.035, 0.07)
            f0 = base * K.rng.uniform(0.9, 1.15); f1 = f0 * K.rng.uniform(0.7, 1.35)
            run.append(chirp(d, f0, f1, trill=0.04 * K.rng.random(), trill_rate=60))
            run.append(np.zeros(N(K.rng.uniform(0.01, 0.04))))
        s = np.concatenate(run) * K.rng.uniform(0.5, 1.0)
        place_wrap(out[:, 0], s * 0.8, N(t)); place_wrap(out[:, 1], s * 0.35, N(t) + 18)
        t += len(s) / SR + K.rng.uniform(2.5, 6.0)
    # the whistler: "tee-oo", a clear two-note call answered from across the way
    for side, start in [(0.7, 2.1), (-0.4, 4.3)]:
        t = start
        while t < D:
            hi_f = K.rng.uniform(2900, 3300)
            s = np.concatenate([chirp(0.16, hi_f, hi_f * 1.02, 0.05), np.zeros(N(0.05)), chirp(0.22, hi_f * 0.8, hi_f * 0.72, 0.05)])
            if K.rng.random() < 0.4:
                s = np.concatenate([s, np.zeros(N(0.25)), s * 0.85])
            st = pan(s * (0.55 if side > 0 else 0.35), side)
            for c in (0, 1):
                place_wrap(out[:, c], st[:, c], N(t))
            t += K.rng.uniform(5.0, 9.0)
    # a dove, far off and low: "hoo-HOO-hoo hoo"
    t = 6.0
    while t < D + 6:
        notes = [(0.25, 560, 600), (0.45, 640, 600), (0.25, 560, 540), (0.3, 540, 520)]
        s = np.concatenate([np.concatenate([chirp(d, a, b, 0.25) * np.hanning(N(d)) ** 0.3, np.zeros(N(0.09))]) for d, a, b in notes])
        s = lp(s, 1500)
        st = pan(s * 0.35, 0.3)
        for c in (0, 1):
            place_wrap(out[:, c], st[:, c], N(t))
        t += 11.0
    # chips from the brush, close and scattered
    for _ in range(26):
        s = chirp(K.rng.uniform(0.015, 0.03), K.rng.uniform(5000, 7000), K.rng.uniform(3500, 5000), 0.1) * K.rng.uniform(0.2, 0.5)
        st = pan(s, K.rng.uniform(-1, 1))
        at = N(K.rng.uniform(0, D))
        for c in (0, 1):
            place_wrap(out[:, c], st[:, c], at)
    # leaves: a breeze in the brush, swelling and falling
    leaf = bp(pink(n), 600, 6000) * (0.4 + 0.6 * (0.5 + 0.5 * np.sin(2 * np.pi * x / 11 + 1)) ** 2)
    leaf += 0.5 * K.crackle(n, 30, 0.0006, 1500, 8000) * (0.5 + 0.5 * np.sin(2 * np.pi * x / 7.333))
    out += width(leaf / np.std(leaf) * 0.02, 1.0, 0.004, circular=True)
    return room(out, rt60=0.9, size=1.0, wet=0.18, damp=0.5, er=0.7, circular=True)


@sound("cave", ogg=True)
def cave():
    """A cave: the deep air of it, a wind moaning in a far passage, and drips that keep their own time."""
    D = 22.0; n = N(D); x = T(D)
    rumble = lp(brown(n), 90) * (0.75 + 0.25 * np.sin(2 * np.pi * x / 11))
    moan_src = pink(n)
    moan = K.stft_filt(np.tile(moan_src, 3), lambda t, f: peak(f, 260 + 60 * np.sin(2 * np.pi * (t % D) / 22), 25)
                       + 0.5 * peak(f, 520 + 90 * np.sin(2 * np.pi * (t % D) / 11 + 1), 40))[n:2 * n]
    moan *= (0.3 + 0.7 * (0.5 + 0.5 * np.sin(2 * np.pi * x / 22 - 1)) ** 3)
    bed = 1.0 * rumble / np.std(rumble) + 0.4 * moan / np.std(moan)
    out = width(bed * 0.25, 0.8, 0.006, circular=True)
    # drips: four places in the rock, each dripping on its own beat into its own pool
    for pos, period, f0, g in [(-0.8, 2.2, 1400, 0.9), (0.5, 3.142857, 950, 0.7), (0.1, 1.692308, 2100, 0.45), (0.85, 5.5, 700, 0.8)]:
        t = K.rng.uniform(0, period)
        while t < D:
            d = K.bubble(0.12, f0 * K.rng.uniform(0.95, 1.05), rise=1.5, decay=35)
            d = place(d, 0.25 * K.bubble(0.08, f0 * 1.9, rise=1.0, decay=60), 0)
            if K.rng.random() < 0.3:   # sometimes a second, smaller drop just after
                d = place(np.concatenate([d, np.zeros(N(0.1))]), K.bubble(0.08, f0 * 1.2, 1.2, 45) * 0.4, N(0.07))
            st = pan(d * g, pos)
            for c in (0, 1):
                place_wrap(out[:, c], st[:, c] * 0.5, N(t))
            t += period * K.rng.uniform(0.97, 1.03)
    # a pebble falls somewhere, now and then
    for at in (7.3, 16.8):
        p = np.zeros(N(0.8))
        for k, (dt, a) in enumerate([(0, 1), (0.13, 0.5), (0.22, 0.3), (0.28, 0.15)]):
            place(p, K.metal(K.rng.uniform(1800, 2600), 0.08, ratios=(1, 1.7, 2.9), decay=0.05, bright=0.5) * a, N(dt))
        st = pan(p * 0.3, K.rng.uniform(-0.6, 0.6))
        for c in (0, 1):
            place_wrap(out[:, c], st[:, c], N(at))
    return room(out, rt60=3.2, size=1.0, wet=0.5, damp=0.55, er=0.6, predelay=0.03, circular=True)


@sound("lull", ogg=True)
def lull():
    """The Hollow of False Comfort: a warm, soft pad that rocks between two chords like a cradle, and a far music box."""
    D = 22.0; n = N(D); x = T(D)
    midi = lambda m: 440 * 2 ** ((m - 69) / 12)
    A = [57, 61, 64, 69, 73]     # A major (as before)
    Dm = [57, 62, 66, 69, 74]    # D over A: the rock of a cradle
    cross = 0.5 + 0.5 * np.cos(2 * np.pi * x / 11)   # A at the loop's start, D halfway, A again
    out = np.zeros(n)
    for ca, cb in zip(A, Dm):
        for det in (-0.004, 0.0, 0.0045):
            for chord, w in ((ca, cross), (cb, 1 - cross)):
                vib = 1 + 0.002 * np.sin(2 * np.pi * cyc(4.3, D) * x + K.rng.uniform(0, 6))
                out += w * K.saw(cyc(midi(chord) * (1 + det), D) * vib, n) * (0.6 if chord < 64 else 0.4)
    out = lp(out, 1100, 3)
    out *= 0.7 + 0.3 * np.sin(2 * np.pi * x / 5.5)   # it breathes
    # a far music box, a slow falling figure on the chord, twice in the loop
    box = np.zeros(n)
    tune = [(0, 81), (0.7, 76), (1.4, 73), (2.1, 69), (3.2, 73), (3.9, 76)]
    for start, notes in ((1.0, tune), (12.0, [(t0, m + (1 if m % 12 in (1,) else 0)) for t0, m in tune])):
        for t0, m in notes:
            tone = K.modes(2.5, [(midi(m), 1, 1.6), (midi(m) * 3.0, 0.15, 0.5), (midi(m) * 5.97, 0.05, 0.25)])
            place_wrap(box, tone, N(start + t0))
    out = out / np.std(out) + 0.6 * lp(box, 5000) / (np.std(box) + 1e-9)
    return room(width(out, 0.7, 0.002, circular=True), rt60=2.6, size=0.8, wet=0.45, damp=0.75, circular=True)


@sound("glitchbed", ogg=True)
def glitchbed():
    """The fields where the world wears thin: the drone, but stuttering, crushed and torn, with data chattering in it."""
    D = 22.0; n = N(D); x = T(D)
    base = K.to_stereo(drone_base(D))
    out = base.copy()
    # stutters: a scrap of the bed caught and repeated, shorter each time
    for _ in range(14):
        at = N(K.rng.uniform(0, D - 1)); L = N(K.rng.uniform(0.03, 0.12)); reps = K.rng.integers(3, 9)
        scrap = base[at:at + L].copy() * np.hanning(L)[:, None]
        for r in range(reps):
            seg = scrap[:max(16, int(L * 0.85 ** r))]
            place_wrap(out[:, r % 2], seg[:, 0] * 1.4, at + r * len(scrap))
    # tears: the bed crushed to a few bits and slowed to a stop, now and then
    for _ in range(5):
        at = N(K.rng.uniform(0, D - 2)); L = N(K.rng.uniform(0.3, 0.8))
        seg = base[at:at + L, 0]
        bits = 2 ** K.rng.integers(2, 5)
        crushed = np.round(seg / np.max(np.abs(seg) + 1e-9) * bits) / bits
        hold = K.rng.integers(8, 40)
        crushed = np.repeat(crushed[::hold], hold)[:L]
        u = np.linspace(0, 1, L)
        idx = np.clip((np.cumsum(1 - u ** 1.5) / np.sum(1 - u ** 1.5) * L * 0.6).astype(int), 0, L - 1)   # tape stop
        tear = crushed[idx] * np.sin(np.pi * u) ** 0.3
        st = pan(tear * 0.5, K.rng.uniform(-0.8, 0.8))
        for c in (0, 1):
            place_wrap(out[:, c], st[:, c], at)
    # data: quick FM chirps and square tones, panned about
    for _ in range(70):
        d = K.rng.uniform(0.015, 0.15); tt = T(d)
        f = K.rng.uniform(300, 2400) * (1 + K.rng.uniform(-0.5, 0.5) * tt / d)
        s = np.sign(K.sine(f + 300 * K.sine(np.full(len(tt), K.rng.uniform(30, 300))))) * np.hanning(len(tt)) ** 0.2
        s = lp(s, 6000) * K.rng.uniform(0.05, 0.25)
        st = pan(s, K.rng.uniform(-1, 1))
        at = N(K.rng.uniform(0, D))
        for c in (0, 1):
            place_wrap(out[:, c], st[:, c], at)
    # crackle, like a wire badly made
    cr = K.crackle(n, 20, 0.0003, 1000, 10000)
    out += width(cr / (np.std(cr) + 1e-9) * 0.03, 1.0, 0.003, circular=True)
    return room(out, rt60=1.4, size=0.6, wet=0.22, damp=0.4, circular=True)


def drone_base(D):
    x = T(D); n = len(x)
    out = sum(a * K.saw(np.full(n, cyc(f, D)), start=K.rng.uniform()) for f, a in [(55, 1), (55.3, .8), (82.4, .5), (110.2, .3)])
    out = lp(out, 500, 2) * (0.7 + 0.3 * np.sin(2 * np.pi * x / 11))
    return out / np.std(out) * 0.3


@sound("heartbeat", ogg=True)
def heartbeat():
    """A heart heard from inside: lub (a deep thump and the valves' close), dub (sharper), the blood's rush between."""
    D = 23.5; n = N(D)
    beats = 21
    gaps = 1 + 0.025 * K.rng.standard_normal(beats)
    gaps = gaps / gaps.sum() * D
    out = np.zeros(n)
    rush = np.zeros(n)
    t = 0.0

    def thump(d, f0, f1, decay, click):
        tt = T(d)
        f = f1 + (f0 - f1) * np.exp(-tt * 30)
        s = K.sine(f) * np.exp(-tt * decay) * np.minimum(1, tt / 0.004)
        s += click * lp(noise(len(tt)), 180) * np.exp(-tt * decay * 2.5)
        return s

    for g in gaps:
        k = K.rng.uniform(0.92, 1.05)
        place_wrap(out, thump(0.22, 70, 38, 18, 0.6) * k, N(t))
        place_wrap(out, thump(0.15, 95, 52, 26, 0.4) * 0.72 * k, N(t + 0.29 * g))
        sw = np.hanning(N(0.5)) ** 2
        place_wrap(rush, sw, N(t + 0.05))
        t += g
    blood = lp(brown(n), 160) * rush
    out = out + 0.12 * blood / (np.std(blood) + 1e-9)
    out = lp(out, 260, 2)          # through the chest, muffled
    return width(sat(out / np.max(np.abs(out)), 1.5), 0.15, 0.0004, circular=True)


@sound("combat", ogg=True)
def combat():
    """The trials' fight loop: great war drums, low toms, a frame drum on the off beats, and a low string drone."""
    D = 16.0; n = N(D); x = T(D)
    out = np.zeros((n, 2))
    midi = lambda m: 440 * 2 ** ((m - 69) / 12)

    def drum(d, f_hi, f_lo, decay, skin=0.3, shell=None):
        tt = T(d)
        f = f_lo + (f_hi - f_lo) * np.exp(-tt * 25)
        s = K.sine(f) * np.exp(-tt * decay)
        s += 0.5 * K.sine(f * 1.59) * np.exp(-tt * decay * 1.8)        # the head's second mode
        s += skin * bp(noise(len(tt)), 200, 3000) * np.exp(-tt * 60)     # the stick's slap
        if shell:
            s += 0.15 * K.modes(d, [(shell, 1, 0.25), (shell * 2.3, 0.4, 0.15)])
        return sat(s * np.minimum(1, tt / 0.002), 1.3)

    big = [(0, 1), (0.75, 0.5), (1.5, 0.8), (2.0, 1), (2.75, 0.5), (3.5, 0.9)]   # the old pattern, kept
    for bar in range(4):
        for beat, a in big:
            s = drum(0.9, 110, 52, 5.5, 0.35, 180) * a * K.rng.uniform(0.92, 1.05)
            st = pan(s, -0.15)
            for c in (0, 1):
                place_wrap(out[:, c], st[:, c], N(bar * 4 + beat))
        # toms walking down in the last bar of each pair
        if bar % 2 == 1:
            for i, (b, f) in enumerate([(3.0, 150), (3.25, 130), (3.5, 110), (3.75, 95)]):
                s = drum(0.4, f * 1.6, f, 9, 0.4, f * 2.1) * 0.45
                st = pan(s, 0.5 - i * 0.3)
                for c in (0, 1):
                    place_wrap(out[:, c], st[:, c], N(bar * 4 + b))
        # the frame drum on the off beats, with a jingle of rings
        for b in (0.5, 1.0, 2.5, 3.0):
            d = 0.2; tt = T(d)
            s = 0.5 * bp(noise(len(tt)), 400, 6000) * np.exp(-tt * 40) + 0.4 * K.sine(np.full(len(tt), 240)) * np.exp(-tt * 30)
            s += 0.2 * K.metal(4200, d, decay=0.15, bright=0.7)
            s *= 0.35 * K.rng.uniform(0.8, 1.1)
            st = pan(s, 0.35)
            for c in (0, 1):
                place_wrap(out[:, c], st[:, c], N(bar * 4 + b + K.rng.uniform(-0.006, 0.006)))
    # the strings: low bowed saws, D minor and its shadow (the old pad's notes)
    pad = np.zeros(n)
    for f, a in [(midi(33), 1), (midi(40), 0.5), (midi(34), 0.35), (midi(45), 0.3)]:
        for det in (-0.003, 0, 0.003):
            pad += a * K.saw(cyc(f * (1 + det), D) * (1 + 0.003 * np.sin(2 * np.pi * cyc(5.0, D) * x + K.rng.uniform(0, 6))), n)
    bow = 0.55 + 0.45 * np.sin(2 * np.pi * x / 8)
    pad = lp(pad, 700, 3) * bow
    pad += 0.1 * bp(noise(n), 1500, 5000) * bow   # rosin
    out += width(pad / np.std(pad) * 0.18, 0.8, 0.003, circular=True)
    out /= np.max(np.abs(out))
    return room(out, rt60=2.0, size=1.0, wet=0.25, damp=0.6, circular=True)


@sound("saucer_hum", ogg=True)
def saucer_hum():
    """The Watching Disc: a pulsing engine, a whine that wavers like something turning, an electric buzz (loop)."""
    D = 6.0; n = N(D); x = T(D)
    eng = np.sin(2 * np.pi * 62 * x) + 0.6 * np.sin(2 * np.pi * 93.5 * x + 1) + 0.4 * np.sin(2 * np.pi * 124 * x)
    eng *= 0.7 + 0.3 * np.sin(2 * np.pi * 2.0 * x)
    buzz = lp(K.pulse(np.full(n, 31.0), 0.2), 1800) * 0.25 * (0.6 + 0.4 * np.sin(2 * np.pi * 1.0 * x))
    whine_f = 1300 + 260 * np.sin(2 * np.pi * 0.5 * x)
    whine = K.sine(whine_f) + 0.3 * K.sine(whine_f * 2.01) + 0.15 * K.sine(whine_f * 1.5)
    whine *= 0.5 + 0.5 * np.sin(2 * np.pi * 7.0 * x) ** 2    # the turning
    # a slow phaser over air: the disc's edge cutting through
    air = noise(n)
    air = K.stft_filt(np.tile(air, 3), lambda t, f: sum(peak(f, (400 + 300 * np.sin(2 * np.pi * (t % D) / 3)) * k, 60 * k) for k in (1, 2.1, 3.3)))[n:2 * n]
    out = eng / np.std(eng) + 0.5 * buzz / np.std(buzz) + 0.22 * whine / np.std(whine) + 0.18 * air / np.std(air)
    # it shimmers a little left to right as it turns
    return pan(lp(out, 4000) * 0.3, 0.25 * np.sin(2 * np.pi * 1.0 * x))


# ================================================================= the unearthly

@sound("choir", ogg=True)
def choir():
    """The Praying Hands: a gospel choir sings A-men, swelling out of the light, with an organ and a high bell."""
    midi = lambda m: 440 * 2 ** ((m - 69) / 12)
    L = 4.3; n = N(L); x = T(L)
    eb = [51, 58, 63, 67, 70, 75, 79]
    bb = [46, 58, 62, 65, 70, 74, 77, 82]
    # each part a few singers; formants for the throat size of the part
    parts = [("bass", 0.85, 0.0), ("tenor", 0.95, 0.0), ("alto", 1.08, 0.0), ("sop", 1.18, 0.0)]

    def part_of(m):
        return 0 if m < 52 else 1 if m < 62 else 2 if m < 72 else 3

    out = np.zeros((n, 2))
    for pi, (pname, scale, _) in enumerate(parts):
        group = np.zeros(n)
        for chord, t0, t1 in ((eb, 0.0, 1.15), (bb, 1.0, L)):
            for m in chord:
                if part_of(m) != pi:
                    continue
                for singer in range(3):
                    f = midi(m) * (1 + K.rng.uniform(-0.004, 0.004))
                    on = t0 + K.rng.uniform(0, 0.06)
                    # a scoop up into the note, vibrato that comes in after a moment
                    scoop = 1 - 0.04 * np.exp(-np.maximum(x - on, 0) / 0.06)
                    vib = 1 + 0.012 * np.clip((x - on - 0.25) / 0.4, 0, 1) * np.sin(2 * np.pi * K.rng.uniform(5.0, 6.0) * x + K.rng.uniform(0, 6))
                    v = K.glottal(f * scoop * vib, jitter=0.004, shimmer=0.05, breath=0.12, tilt=-4)
                    g = np.clip((x - on) / 0.12, 0, 1) * np.clip((t1 - x) / 0.25, 0, 1)
                    group += v * g
        # "A-" on the first chord; "-men" on the second: hum, open to e, close on n
        seq = [(0, "a"), (1.0, "a"), (1.12, "m"), (1.3, "e"), (3.1, "e"), (3.6, "m")]
        group = K.formants_moving(group, K.vowel_tracks(seq, scale), tilt=-1, floor=0.02)
        out += pan(group / (np.std(group) + 1e-9), (-0.6, -0.2, 0.25, 0.6)[pi])
    out *= np.minimum(1, (L - x) / 0.6)[:, None]
    org = sum(np.sin(2 * np.pi * midi(m) * x) * w for m, w in [(34, .5), (46, .5), (58, .25), (70, .12)])
    org *= (1 + 0.15 * np.sin(2 * np.pi * 6.7 * x)) * np.minimum(1, x / 0.3) * np.exp(-x * 0.45)
    bell = sum(K.modes(L, [(midi(m), 1, 2.2), (midi(m) * 2.76, 0.3, 0.8), (midi(m) * 5.4, 0.1, 0.4)]) for m in (82, 89, 94))
    out = out / np.max(np.abs(out)) * 0.8 + width(org * 0.4 + bell * 0.12, 0.6, 0.002)
    return room(out, rt60=3.0, size=1.0, wet=0.45, damp=0.6, predelay=0.025)


@sound("relic")
def relic():
    """A relic found: three bell-glass tones struck one after another, a breath of air rising under them, a glitter."""
    midi = lambda m: 440 * 2 ** ((m - 69) / 12)
    L = 1.6; out = np.zeros((N(L), 2))
    for i, (m, p) in enumerate([(76, -0.4), (83, 0.4), (88, 0.0)]):
        f = midi(m)
        tone = K.modes(1.5, [(f, 1, 1.4), (f * 2.0, 0.35, 0.8), (f * 2.92, 0.2, 0.5), (f * 4.16, 0.12, 0.3), (f * 5.4, 0.06, 0.2), (f * 1.002, 0.5, 1.4)])
        st = pan(tone, p)
        for c in (0, 1):
            place(out[:, c], st[:, c] * (1 - 0.1 * i), N(0.07 * i))
    # air swelling into the first strike
    sw = bp(noise(N(L)), 2000, 9000) * env([(0, 0), (0.05, 1), (0.7, 0.15), (L, 0)], N(L))
    out += width(sw * 0.04, 1.0, 0.003)
    # glitter: tiny high bells scattered in the tail
    for _ in range(9):
        at = N(K.rng.uniform(0.15, 1.0)); f = K.rng.uniform(4000, 8000)
        g = K.modes(0.3, [(f, 1, 0.2), (f * 2.4, 0.3, 0.1)]) * K.rng.uniform(0.04, 0.1)
        st = pan(g, K.rng.uniform(-1, 1))
        for c in (0, 1):
            place(out[:, c], st[:, c], at)
    return room(out, rt60=1.6, size=0.7, wet=0.35, damp=0.5)


@sound("beam")
def beam():
    """The Disc's red light falls: a tone sliding down through a sweeping comb, an electric crackle, a low swell."""
    L = 1.6; x = T(L); u = x / L; n = len(x)
    f0 = 900 * (1 - 0.6 * u) * (1 + 0.1 * np.sin(2 * np.pi * 14 * x))
    tone = K.sine(f0) + 0.4 * K.saw(f0 * 0.25) + 0.25 * K.sine(f0 * 1.5 + 40 * np.sin(2 * np.pi * 60 * x))
    air = noise(n)
    comb = K.stft_filt(air, lambda t, f: sum(peak(f, (1800 - 1200 * np.clip(t / L, 0, 1)) * k, 80 * k) for k in (1, 2, 3, 4)))
    crack = K.crackle(n, 120, 0.0004, 2000, 10000) * np.sin(np.pi * u) ** 0.5
    low = K.sine(np.full(n, 55.0)) * np.sin(np.pi * u) ** 1.2
    out = tone / np.std(tone) * 0.5 + comb / np.std(comb) * 0.4 + crack / (np.std(crack) + 1e-9) * 0.12 + low * 0.5
    out *= np.sin(np.pi * u) ** 0.6 * np.minimum(1, x / 0.02)
    return room(pan(out, 0.3 * np.sin(2 * np.pi * 3 * x)), rt60=1.0, size=0.6, wet=0.35, damp=0.5)


@sound("glitch")
def glitch():
    """The world skipping: a buzz caught and stuttered, shorter and shorter, crushed, then dropped like a stopped tape."""
    L = 0.6; n = N(L); x = T(L)
    src = np.sign(np.sin(2 * np.pi * 180 * x * (1 + 3 * x))) * 0.6 + 0.4 * K.saw(np.full(n, 360.0)) + 0.3 * bp(noise(n), 2000, 8000)
    out = np.zeros((n, 2))
    at = 0; L0 = N(0.06); r = 0
    while at < N(0.4):
        seg = src[at:at + max(32, L0)] * np.hanning(max(32, L0)) ** 0.1
        seg = np.round(seg * 4) / 4 if r % 2 else seg
        place(out[:, r % 2], seg, at)
        place(out[:, (r + 1) % 2], seg * 0.4, at + 30)
        at += len(seg); L0 = int(L0 * 0.8); r += 1
    tail = src[:N(0.2)]
    u = np.linspace(0, 1, len(tail))
    idx = np.clip((np.cumsum(1 - u) / np.sum(1 - u) * len(tail) * 0.5).astype(int), 0, len(tail) - 1)
    stopped = tail[idx] * (1 - u)
    for c in (0, 1):
        place(out[:, c], stopped * 0.8, N(0.4))
    return fade(lp(out, 9000), 0.001, 0.02)


@sound("unseen_call", ogg=True)
def unseen_call():
    """A wail from far off: a voice sliding down, too long for any lungs, with a second throat a little behind it."""
    L = 4.5; x = T(L)
    f0 = 330 * np.exp(-x * 0.25) * (1 + 0.04 * np.sin(2 * np.pi * 5.5 * x * (1 + 0.1 * x))) + 30 * np.sin(2 * np.pi * 0.7 * x)
    seq = [(0, "o"), (1.2, "u"), (2.6, "a"), (3.8, "o"), (L, "u")]
    v = K.glottal(f0, jitter=0.008, shimmer=0.1, breath=0.35, tilt=-5)
    v = K.formants_moving(v, K.vowel_tracks(seq, 1.05), floor=0.01)
    v2 = K.glottal(f0 * 1.497 * (1 + 0.006 * np.sin(2 * np.pi * 0.3 * x)), jitter=0.01, breath=0.5, tilt=-6)
    v2 = K.formants_moving(v2, K.vowel_tracks([(0, "u"), (L, "o")], 1.15), floor=0.01)
    v2 = np.concatenate([np.zeros(N(0.35)), v2])[:len(x)]
    out = v / np.std(v) + 0.35 * v2 / np.std(v2)
    out *= np.sin(np.pi * x / L) ** 0.7
    out = lp(out, 2200)
    return room(pan(out, 0.0), rt60=3.5, size=1.0, wet=0.55, damp=0.75, predelay=0.06, er=0.8)


@sound("unseen_breath", ogg=True)
def unseen_breath():
    """Breath beside the ear: slow, wet, wrong. In through the teeth, a held moment, out with a click of the throat."""
    L = 3.2; n = N(L); out = np.zeros(n)
    for t0, kind in [(0.0, "in"), (1.6, "out")]:
        d = 1.2 if kind == "in" else 1.4; m = N(d)
        u = np.linspace(0, 1, m)
        e = (np.sin(np.pi * u) ** (1.2 if kind == "in" else 0.8)) * (u ** 0.3 if kind == "in" else (1 - u) ** 0.5)
        src = noise(m)
        seq = [(0, "e"), (d, "i")] if kind == "in" else [(0, "a"), (d, "o")]
        b = K.formants_moving(src, K.vowel_tracks(seq, 0.95), floor=0.15)
        b += (0.5 if kind == "in" else 0.2) * filt(noise(m), lambda f: peak(f, 4500, 3000))   # the teeth
        b = b / np.std(b) * e
        # wet: little clicks of spit and throat along it
        wet = np.zeros(m)
        for _ in range(K.rng.integers(5, 12)):
            place(wet, K.bubble(0.02, K.rng.uniform(700, 1800), 2, 200) * K.rng.uniform(0.2, 0.6), N(K.rng.uniform(0, d - 0.03)))
        place(out, hp(b, 250) * 0.3 + wet * 0.25, N(t0))
    # a rattle deep in the chest under the out-breath
    m = N(1.0); rattle = K.glottal(np.full(m, 38.0), jitter=0.2, shimmer=0.4, breath=0.0, tilt=-8, rough=0.6)
    rattle = lp(rattle, 600) * np.hanning(m) * 0.15
    place(out, rattle / (np.max(np.abs(rattle)) + 1e-9) * 0.3, N(1.8))
    return room(out, rt60=0.5, size=0.15, wet=0.15, damp=0.5)


@sound("unseen_click", ogg=True)
def unseen_click():
    """A throat working, bones settling: a creaking croak that clicks, slower and slower, in a cold space."""
    L = 1.6; n = N(L); out = np.zeros(n)
    t = 0.0; gap = 0.025
    while t < 1.4:
        m = N(0.014)
        click = filt(noise(m), lambda f: peak(f, 1200, 800) + 0.6 * peak(f, 2600, 1200) + 0.3 * peak(f, 450, 200))
        click *= np.exp(-np.arange(m) / SR * 380) * K.rng.uniform(0.5, 1.0)
        place(out, click, N(t))
        t += gap * K.rng.uniform(0.7, 1.4); gap = min(0.14, gap * 1.07)
    # under it, the croak: a fry voice too low to be a voice
    m = N(1.3); x = T(1.3)
    fry = K.glottal(14 + 10 * np.exp(-x * 2), jitter=0.15, shimmer=0.3, breath=0.05, tilt=-3)
    fry = K.formants_moving(fry, K.vowel_tracks([(0, "a"), (1.3, "o")], 0.9))
    place(out, fry / (np.max(np.abs(fry)) + 1e-9) * 0.35 * np.hanning(m) ** 0.5, 0)
    # a bone settling, twice
    for at in (0.55, 1.15):
        b = K.modes(0.12, [(K.rng.uniform(350, 600), 1, 0.06), (K.rng.uniform(1300, 1800), 0.5, 0.04)])
        place(out, b * 0.5, N(at))
    return room(out, rt60=1.2, size=0.6, wet=0.35, damp=0.6)


@sound("unseen_scream", ogg=True)
def unseen_scream():
    """The scream, close: two torn throats at once, one cracking up as the other breaks down."""
    L = K.rng.uniform(1.2, 1.6); x = T(L)
    f0 = K.rng.uniform(470, 580) + 260 * np.sin(2 * np.pi * 7 * x) * np.exp(-x * 1.5) + 80 * np.clip(x / 0.1, 0, 1)
    a = K.glottal(f0, jitter=0.03, shimmer=0.25, breath=0.6, tilt=-2, rough=0.35)
    a = K.formants_moving(a, K.vowel_tracks([(0, "a"), (0.6, "a"), (L, "e")], 1.2), floor=0.05)
    b = K.glottal(f0 * 1.41 * (1 + 0.15 * x), jitter=0.04, shimmer=0.3, breath=0.8, tilt=-1)
    b = K.formants_moving(b, K.vowel_tracks([(0, "e"), (L, "i")], 1.3), floor=0.05)
    out = a / np.std(a) + 0.6 * b / np.std(b)
    out = sat(out / np.max(np.abs(out)) * 1.5, 2.5)
    out *= np.minimum(1, x / 0.03) * np.exp(-x * 1.1)
    return room(width(out, 0.4, 0.0012), rt60=1.5, size=0.8, wet=0.4, damp=0.5)


@sound("horror_deep", ogg=True)
def horror_deep():
    """Something enormous moving below the ground, far away at night: rock grinding, a groan with no mouth."""
    L = 7.0; n = N(L); x = T(L)
    swell = np.sin(np.pi * x / L) ** 2
    rumble = lp(brown(n), 70, 3) * swell
    groan_f = 28 + 3 * np.sin(2 * np.pi * 0.2 * x) + 4 * np.sin(np.pi * x / L)
    groan = K.glottal(groan_f, jitter=0.05, shimmer=0.3, breath=0.1, tilt=-6, rough=0.4)
    groan = K.formants_moving(groan, K.vowel_tracks([(0, "u"), (3.5, "o"), (L, "u")], 0.5))
    groan = lp(groan, 400) * np.sin(np.pi * x / L)
    grind = K.crackle(n, 60, 0.004, 80, 900) * swell ** 1.5
    out = rumble / np.std(rumble) + 0.5 * groan / (np.std(groan) + 1e-9) + 0.4 * grind / (np.std(grind) + 1e-9)
    return room(width(out, 0.6, 0.008), rt60=3.0, size=1.0, wet=0.4, damp=0.8, predelay=0.08)


# ================================================================= the foes' small sounds

@sound("chitter")
def chitter():
    """The Mites: many small mouths clicking, each a quick train of chitin ticks, a little rasp over them."""
    L = 0.6; n = N(L); out = np.zeros((n, 2))
    for k in range(5):
        at = K.rng.uniform(0, 0.4); rate = K.rng.uniform(45, 90); count = K.rng.integers(3, 9)
        fc = K.rng.uniform(3000, 5500); p = K.rng.uniform(-0.7, 0.7)
        train = np.zeros(n)
        for i in range(count):
            m = N(0.006)
            tick = filt(noise(m), lambda f: peak(f, fc, 1200) + 0.4 * peak(f, fc * 1.7, 1500)) * np.exp(-np.arange(m) / SR * 900)
            place(train, tick * (1 - 0.5 * i / count), N(at + i / rate))
        st = pan(train, p)
        out += st
    rasp = bp(noise(n), 4000, 9000) * np.sin(np.pi * np.arange(n) / n) * 0.08
    out += width(rasp, 1.0, 0.0008)
    return fade(out, 0.001, 0.03)


@sound("skitter")
def skitter():
    """The spider's eight feet on dry ground: quick ticks in a running gait, a scuff of grit under each."""
    L = 0.7; n = N(L); out = np.zeros((n, 2))
    stride = 0.085
    t = 0.0; k = 0
    while t < 0.62:
        for leg in range(4):   # four feet down in a ripple, the other four the next stride
            at = t + leg * 0.012 + K.rng.uniform(-0.003, 0.003)
            m = N(0.01)
            fc = K.rng.uniform(2500, 5000)
            tick = filt(noise(m), lambda f: peak(f, fc, 1500) + 0.5 * peak(f, 1400, 600)) * np.exp(-np.arange(m) / SR * 700)
            m2 = N(0.03)
            scuff = bp(noise(m2), 1500, 7000) * np.exp(-np.arange(m2) / SR * 120) * 0.3
            s = place(np.zeros(m2), tick, 0) + scuff
            st = pan(s * K.rng.uniform(0.5, 1.0), (-0.5 if (leg + k) % 2 else 0.5) * 0.6)
            for c in (0, 1):
                place(out[:, c], st[:, c], N(at))
        t += stride * K.rng.uniform(0.9, 1.1); k += 1
    return fade(out, 0.001, 0.04)


@sound("critter_1")
def critter_1():
    """A small throat's chirrup, the way a cat trills: a rolling, rising mrrp."""
    L = K.rng.uniform(0.5, 0.7); x = T(L); u = x / L
    f0 = K.rng.uniform(460, 600) * (1 + 0.45 * np.sin(np.pi * u ** 0.8)) * (1 + 0.02 * np.sin(2 * np.pi * 9 * x))
    v = K.glottal(f0, jitter=0.01, shimmer=0.1, breath=0.25, tilt=-3)
    v = K.formants_moving(v, K.vowel_tracks([(0, "m"), (0.08, "u"), (0.35, "a"), (L, "o")], 1.9), floor=0.03)
    v *= 0.55 + 0.45 * np.sin(2 * np.pi * K.rng.uniform(22, 32) * x) ** 2    # the roll of the trill
    v *= np.minimum(1, x / 0.02) * np.sin(np.pi * np.minimum(u * 1.15, 1)) ** 0.6
    return room(width(v, 0.3, 0.0005), rt60=0.5, size=0.3, wet=0.2, damp=0.5)


@sound("critter_2")
def critter_2():
    """A harsh squawk, twice: a torn little throat, raven-rough (it calls the ravens, too)."""
    out = np.zeros(N(0.97))
    k = K.rng.uniform(0.9, 1.1)
    calls = [(0.0, 0.32, 760 * k), (0.42, 0.42, 680 * k)] if K.rng.uniform() < 0.7 else [(0.0, 0.5, 720 * k)]
    for at, d, f in calls:
        x = T(d); u = x / d
        f0 = f * (1 + 0.15 * np.sin(np.pi * u)) * (1 - 0.1 * u)
        v = K.glottal(f0, jitter=0.06, shimmer=0.35, breath=0.4, tilt=-1, rough=0.55)
        v = K.formants_moving(v, K.vowel_tracks([(0, "a"), (d, "o")], 1.45), floor=0.04)
        v = sat(v / (np.max(np.abs(v)) + 1e-9) * 1.4, 2.0) * np.minimum(1, x / 0.01) * (1 - u) ** 0.7
        place(out, v, N(at))
    return room(width(out, 0.3, 0.0005), rt60=0.9, size=0.6, wet=0.25, damp=0.5)


@sound("spider_hiss")
def spider_hiss():
    """A cat's hiss from a thing too big for a cat: a spat 'kh', then a long forced breath through bared teeth."""
    L = K.rng.uniform(0.7, 1.1); x = T(L); u = x / L; n = len(x)
    s = K.rng.uniform(0.88, 1.12)   # each take a slightly other mouth
    spit = filt(noise(N(0.03)), lambda f: peak(f, 1800 * s, 2000)) * np.exp(-np.arange(N(0.03)) / SR * 150)
    breath = filt(noise(n), lambda f: 0.6 * peak(f, 2900 * s, 900) + peak(f, 4800 * s, 1400) + 0.7 * peak(f, 7200 * s, 2500) + 0.08)
    breath *= np.minimum(1, x / 0.025) * (1 - u) ** 1.3 * (1 + 0.15 * np.sin(2 * np.pi * K.rng.uniform(14, 24) * x))
    # the chelicerae working under it: a few dry clicks
    for _ in range(int(K.rng.integers(2, 6))):
        m = N(0.008); fc = K.rng.uniform(2500, 4500)
        ck = filt(noise(m), lambda f: peak(f, fc, 1000)) * np.exp(-np.arange(m) / SR * 800)
        place(breath, ck * 4.0, N(K.rng.uniform(0.05, L * 0.6)))
    growl = K.glottal(np.full(n, K.rng.uniform(55, 85)) * (1 - 0.1 * u), jitter=0.05, shimmer=0.3, breath=0.0, tilt=-6, rough=0.5)
    growl = lp(growl, 500) * np.minimum(1, x / 0.1) * (1 - u) ** 2
    out = breath / np.std(breath) + 0.25 * growl / (np.std(growl) + 1e-9)
    out = place(out, spit / np.max(np.abs(spit)) * 1.5, 0)
    return room(width(out, 0.4, 0.0006), rt60=0.6, size=0.4, wet=0.25, damp=0.4)


@sound("spit")
def spit():
    """A spitter's gob: a hawk in the throat, a wet pop as it leaves, and the gob's wobbling flight away."""
    L = 0.7; n = N(L); x = T(L); out = np.zeros(n)
    s = K.rng.uniform(0.85, 1.15)
    hd = K.rng.uniform(0.06, 0.12)   # a longer hawk, a wetter one
    hawk = K.glottal(np.full(N(hd), 150.0 * s), jitter=0.2, shimmer=0.4, breath=1.2, tilt=0, rough=0.5)
    hawk = filt(hawk, lambda f: peak(f, 1600 * s, 900) + 0.5 * peak(f, 3200 * s, 1500)) * np.hanning(N(hd))
    place(out, hawk / (np.max(np.abs(hawk)) + 1e-9) * 0.6, 0)
    pop = K.bubble(0.06, 260 * s, 3, 50) + 0.6 * lp(noise(N(0.06)), 900) * np.exp(-np.arange(N(0.06)) / SR * 70)
    place(out, pop, N(0.07))
    for _ in range(6):
        place(out, K.bubble(0.03, K.rng.uniform(600, 1600), 2, 120) * K.rng.uniform(0.2, 0.5), N(0.07 + K.rng.uniform(0, 0.08)))
    fly = bp(noise(n), 500, 2500) * np.exp(-np.maximum(x - 0.1, 0) * 6) * np.clip((x - 0.08) / 0.02, 0, 1)
    fly *= 1 + 0.4 * np.sin(2 * np.pi * 16 * x)
    out += 0.25 * fly
    return room(fade(out, 0.002, 0.05), rt60=0.5, size=0.4, wet=0.15, damp=0.5)


@sound("hiss")
def hiss():
    """Steam forced out: a spit of water first, then a hard jet of it, tearing, and its pressure falling away."""
    L = K.rng.uniform(0.6, 1.0); x = T(L); u = x / L; n = len(x)
    s = K.rng.uniform(0.85, 1.15)
    jet = filt(noise(n), lambda f: peak(f, 3500 * s, 3000) + 0.6 * peak(f, 7500 * s, 5000) + 0.25 * peak(f, 1200 * s, 1500))
    tear = 1 + 0.35 * lp(noise(n), 40) / 0.05
    shape = np.minimum(1, x / 0.012) * (1 - u) ** 1.2 * (0.7 + 0.3 * np.exp(-x * 6))
    out = jet / np.std(jet) * np.clip(tear, 0.4, 1.8) * shape
    sputter = np.zeros(n)
    for _ in range(8):
        place(sputter, K.bubble(0.015, K.rng.uniform(1200, 3000), 3, 250), N(K.rng.uniform(0, 0.08)))
    out += 0.6 * sputter + 0.15 * lp(noise(n), 300) * shape
    return width(fade(out, 0.001, 0.05), 0.6, 0.0008)


@sound("dissolve")
def dissolve():
    """A form coming apart: a low whump, a groan falling away, and the body sizzling down to grit and ash."""
    L = 1.2; x = T(L); u = x / L; n = len(x)
    whump = K.sine(70 + 80 * np.exp(-x * 20)) * np.exp(-x * 9) * np.minimum(1, x / 0.004)
    groan = K.glottal(300 * np.exp(-x * 2.2) + 40, jitter=0.03, shimmer=0.2, breath=0.5, tilt=-5)
    groan = K.formants_moving(groan, K.vowel_tracks([(0, "a"), (L, "u")], 0.9)) * np.exp(-x * 3)
    sizzle = hp(noise(n), 3000) * (1 + 3 * K.crackle(n, 300, 0.0004, 3000, 12000)) * np.exp(-x * 2.5) * np.minimum(1, x / 0.05)
    grit = K.crackle(n, 150, 0.0015, 600, 5000) * np.exp(-x * 2.0)
    air = K.stft_filt(noise(n), lambda t, f: peak(f, 2500 * np.exp(-t * 1.6) + 200, 900))
    out = whump * 0.8 + 0.4 * groan / (np.std(groan) + 1e-9) + 0.2 * sizzle / np.std(sizzle) \
        + 0.25 * grit / (np.std(grit) + 1e-9) + 0.3 * air / np.std(air) * np.sin(np.pi * u)
    return room(width(fade(out, 0.002, 0.08), 0.5, 0.0008), rt60=0.8, size=0.5, wet=0.2, damp=0.5)


@sound("ripple")
def ripple():
    """Something touching still water: a plop, its bubble ringing up, a few drops falling back, the lap at the edge."""
    L = 1.5; x = T(L); n = len(x); out = np.zeros(n)
    place(out, K.bubble(0.25, 620, 1.3, 9) * 0.9, 0)                                  # the plop's bubble
    place(out, lp(noise(N(0.04)), 2000) * np.exp(-np.arange(N(0.04)) / SR * 90) * 0.5, 0)   # the splash's skin
    for at, f, a in [(0.18, 1500, 0.35), (0.27, 1900, 0.25), (0.33, 1200, 0.3), (0.5, 2300, 0.15)]:
        place(out, K.bubble(0.07, f * K.rng.uniform(0.9, 1.1), 1.5, 45) * a, N(at))
    lap = lp(noise(n), 500) * np.clip((x - 0.25) / 0.2, 0, 1) * np.exp(-np.maximum(x - 0.25, 0) * 2.5) * (1 + 0.6 * np.sin(2 * np.pi * 3 * x))
    out += 0.05 * lap / np.std(lap)
    return room(fade(out, 0.0005, 0.1), rt60=1.4, size=0.7, wet=0.3, damp=0.5)


@sound("drink")
def drink():
    """Three gulps: each the throat closing, a glug of liquid, a swallow; the bottle's slosh under them."""
    L = 0.9; n = N(L); out = np.zeros(n)
    for k in range(3):
        at = 0.06 + k * 0.25 + K.rng.uniform(-0.01, 0.01)
        thump = K.sine(np.full(N(0.06), 110.0)) * np.exp(-np.arange(N(0.06)) / SR * 50)
        glug = np.zeros(N(0.14))
        for j in range(3):
            place(glug, K.bubble(0.07, K.rng.uniform(220, 420), 2.5, 30) * K.rng.uniform(0.5, 1), N(j * 0.03))
        sw = filt(noise(N(0.1)), lambda f: peak(f, 900, 500)) * np.hanning(N(0.1)) * 0.15
        place(out, thump * 0.5, N(at)); place(out, glug, N(at + 0.02)); place(out, sw, N(at + 0.1))
    slosh = lp(noise(n), 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 4 * T(L))) * 0.08
    return room(fade(out + slosh, 0.002, 0.05), rt60=0.3, size=0.15, wet=0.12, damp=0.5)


# ================================================================= relics and hands

@sound("lantern")
def lantern():
    """The lantern lit: its little door clicked open, the wick catching with a soft whump, a breath of flame."""
    L = 0.6; x = T(L); n = len(x); out = np.zeros(n)
    place(out, K.metal(2400, 0.08, ratios=(1, 2.3, 3.9), decay=0.06, bright=0.6) * 0.5, 0)       # the door's latch
    catch = lp(noise(n), 900) * np.clip((x - 0.06) / 0.04, 0, 1) * np.exp(-np.maximum(x - 0.06, 0) * 7)
    flame = bp(noise(n), 300, 2500) * np.clip((x - 0.08) / 0.1, 0, 1) * np.exp(-np.maximum(x - 0.08, 0) * 3)
    fizz = K.crackle(n, 80, 0.0004, 2000, 9000) * np.clip((x - 0.07) / 0.05, 0, 1) * np.exp(-x * 3)
    out += 0.6 * catch / np.std(catch) * 0.3 + 0.3 * flame / np.std(flame) * 0.3 + 0.15 * fizz / (np.std(fizz) + 1e-9) * 0.3
    return room(width(fade(out, 0.001, 0.08), 0.4, 0.0006), rt60=0.4, size=0.2, wet=0.12, damp=0.5)


@sound("censer")
def censer():
    """The censer swung alight: its chains chinking, the brass bowl's ring, the coals breathing up."""
    L = 0.9; x = T(L); n = len(x); out = np.zeros((n, 2))
    for _ in range(14):   # the chain's links
        at = K.rng.choice([K.rng.uniform(0.0, 0.12), K.rng.uniform(0.35, 0.5)])
        link = K.metal(K.rng.uniform(3200, 5200), 0.07, ratios=(1, 2.1, 3.3), decay=0.04, bright=0.5) * K.rng.uniform(0.15, 0.4)
        st = pan(link, K.rng.uniform(-0.5, 0.5))
        for c in (0, 1):
            place(out[:, c], st[:, c], N(at))
    bowl = K.metal(880, 0.85, ratios=(1, 2.32, 4.25, 6.63), decay=0.8, bright=0.45, spread=0.003) * 0.6
    for c in (0, 1):
        place(out[:, c], bowl, N(0.06))
    coals = bp(noise(n), 300, 3000) * np.clip((x - 0.1) / 0.15, 0, 1) * np.exp(-x * 2.5) * 0.15
    coals += 0.4 * K.crackle(n, 40, 0.0006, 1500, 7000) * np.exp(-x * 2)
    out += width(coals / (np.max(np.abs(coals)) + 1e-9) * 0.3, 0.8, 0.002)
    return room(fade(out, 0.001, 0.08), rt60=0.7, size=0.4, wet=0.2, damp=0.4)


@sound("grapple")
def grapple():
    """The grapple: a chain paying out link by link, the hook's whirr through the air, its bite at the end."""
    L = 0.9; x = T(L); n = len(x); out = np.zeros((n, 2))
    t = 0.0; gap = 0.018
    while t < 0.7:   # links running out, faster then slowing
        link = K.metal(K.rng.uniform(2600, 4200), 0.05, ratios=(1, 2.4, 3.7), decay=0.035, bright=0.5) * K.rng.uniform(0.3, 0.7)
        st = pan(link, 0.4 * np.sin(t * 9))
        for c in (0, 1):
            place(out[:, c], st[:, c], N(t))
        t += gap * K.rng.uniform(0.7, 1.3); gap *= 1.04
    whirr = bp(noise(n), 400, 3000) * np.sin(np.pi * np.clip(x / 0.75, 0, 1)) ** 2 * (1 + 0.5 * np.sin(2 * np.pi * 22 * x))
    out += width(whirr / np.std(whirr) * 0.12, 0.8, 0.002)
    bite = K.metal(1100, 0.25, ratios=(1, 2.6, 4.9), decay=0.2, bright=0.5) + 0.8 * lp(noise(N(0.25)), 1500) * np.exp(-np.arange(N(0.25)) / SR * 40)
    for c in (0, 1):
        place(out[:, c], bite * 0.7, N(0.72))
    return room(fade(out, 0.001, 0.05), rt60=0.6, size=0.5, wet=0.2, damp=0.5)


@sound("carve")
def carve():
    """A blade working wood: three strokes, each a scrape that grabs and slips along the grain, and a chip that flies."""
    L = 0.9; x = T(L); n = len(x); out = np.zeros(n)
    for k, (at, d) in enumerate([(0.02, 0.22), (0.32, 0.2), (0.6, 0.26)]):
        m = N(d); tt = np.arange(m) / SR; u = tt / d
        grain = np.zeros(m)
        rate = K.rng.uniform(140, 260)
        for i in np.arange(0, d, 1 / rate):   # stick and slip
            place(grain, np.exp(-np.arange(N(0.004)) / SR * 1500) * K.rng.uniform(0.3, 1), N(i))
        scrape = filt(noise(m) * (0.3 + grain), lambda f: peak(f, 950, 300) + 0.8 * peak(f, 2100, 500) + 0.5 * peak(f, 3800, 900) + 0.1)
        scrape *= np.sin(np.pi * u) ** 0.8 * (0.7 + 0.3 * u)
        place(out, scrape / np.std(scrape) * 0.25, N(at))
        chip = K.modes(0.05, [(K.rng.uniform(1800, 2600), 1, 0.03), (K.rng.uniform(4000, 5000), 0.4, 0.02)])
        place(out, chip * 0.4, N(at + d - 0.02))
    return room(width(fade(out, 0.001, 0.03), 0.3, 0.0005), rt60=0.4, size=0.2, wet=0.12, damp=0.5)


@sound("shell")
def shell():
    """A spent brass case landing: a bright ring, a second smaller bounce, a roll (the tally's tick, too)."""
    L = 0.6; out = np.zeros(N(L))
    for at, a in [(0.0, 1.0), (0.085, 0.45), (0.14, 0.2)]:
        ring = K.metal(K.rng.uniform(3900, 4300), 0.35, ratios=(1, 2.03, 2.97, 4.4), decay=0.25 * a + 0.05, bright=0.55, spread=0.002)
        place(out, ring * a, N(at))
    roll = bp(noise(N(0.25)), 3000, 9000) * np.hanning(N(0.25)) * 0.04 * (1 + np.sin(2 * np.pi * 40 * T(0.25)))
    place(out, roll, N(0.16))
    return width(fade(out, 0.0005, 0.05), 0.3, 0.0004)


@sound("horse_engine")
def horse_engine():
    """The Lamp-Horse's engine (loop): Wendel's one big cylinder burning lamp oil, slow and uneven. Each firing is a
    thump down the exhaust (a pressure pulse ringing the pipe), with the valves ticking, the chain and tappets
    rattling, and the intake sucking between. The game raises its pitch with speed (world/lamp_horse.gd), so the
    loop is the engine at a fast idle: 9 firings a second."""
    D = 2.0; n = N(D)
    out = np.zeros(n)
    rate = 9.0
    count = int(rate * D)
    pipe = lambda f: (0.25 + peak(f, 95, 40, 1.4) + peak(f, 190, 60, 1.0) + peak(f, 290, 70, 0.6) + peak(f, 410, 90, 0.35)
                      + peak(f, 1150, 400, 0.12)) / np.sqrt(1 + (f / 2200) ** 4)
    for k in range(count):
        t0 = k / rate + K.rng.normal(0, 0.004)   # a slow engine never fires quite on time
        weak = k in (5, 13)                       # an oil engine stumbles now and then
        a = K.rng.uniform(0.85, 1.1) * (0.45 if weak else 1.0)
        L = 0.11; x = T(L); m = len(x)
        # the blast: a sharp rise of pressure, a low ringing fall
        p = brown(m) * np.exp(-x * 45) * 0.6 + noise(m) * np.exp(-x * 120) * 0.35
        p += np.sin(2 * np.pi * K.rng.uniform(52, 60) * x) * np.exp(-x * 30) * 1.2
        p *= np.minimum(1, x / 0.0015)
        place_wrap(out, p * a, N(t0))
        # the valves: two small iron ticks in each cycle, the second after the blast
        for dt, g in ((0.035, 0.05), (0.07, 0.035)):
            tk = K.metal(K.rng.uniform(2300, 2700), 0.05, ratios=(1, 2.4, 4.1), decay=0.03, bright=0.5)
            place_wrap(out, tk * g, N(t0 + dt))
    # the chain and tappets: a dry rattle that swells with each stroke
    x = T(D)
    stroke = 0.5 + 0.5 * np.cos(2 * np.pi * rate * x) ** 2
    rattle = K.crackle(n, 260, 0.0004, 1800, 6000) * stroke * 0.05
    # the intake: a breathy suck between firings
    suck = bp(noise(n), 300, 1600) * (0.5 + 0.5 * np.sin(2 * np.pi * rate * x + 2.2)) ** 3 * 0.05
    body = filt(out, pipe)
    y = body / np.std(body) + rattle / (np.std(rattle) + 1e-9) * 0.16 + suck / (np.std(suck) + 1e-9) * 0.1
    y = sat(y * 0.6, 1.6)                      # the pipe's metal driven a little hard
    y = hp(y, 35)
    return width(y, 0.25, circular=True)


def whistle(notes, echo=0.32):
    """A two-fingered whistle (the pilgrim calling the cat home): the air through the lips is the sound, a narrow,
    breathy tone that follows the pitch, louder as it climbs (a whistler blows harder for the high notes), with a
    hiss of the air that misses, a waver in the pitch, a scoop up into each note, and the hills sending it back.
    notes: [(start Hz, end Hz, seconds, rest after), ...]."""
    parts = []
    for f0, f1, d, rest in notes:
        n = N(d); x = np.arange(n) / n
        glide = f0 + (f1 - f0) * x * x * (3 - 2 * x)
        hz = glide * (1 - 0.035 * np.exp(-x * d * 40))                       # the scoop up
        hz *= (1 + 0.007 * np.sin(2 * np.pi * K.rng.uniform(9, 12) * x * d)) * K.wobble(n, 3.0, 0.008)
        e = np.minimum(1, x * d / 0.05) * np.minimum(1, (1 - x) * d / 0.09)
        e *= (hz / 2400) ** 1.2                                                # harder blown, higher and louder
        e *= K.wobble(n, 6.0, 0.12)                                            # the breath is never even
        tone = K.sine(hz) + 0.04 * K.sine(hz * 2) + 0.01 * K.sine(hz * 3)
        # the air rung through the lips' resonance: noise narrowed round the note (a moving band)
        breath_tone = K.stft_filt(noise(n), lambda t, f: peak(f, np.interp(t, np.arange(n) / SR, hz), 70), win=1024, hop=128)
        breath_tone /= np.std(breath_tone) + 1e-9
        hiss = bp(noise(n), 3000, 9000) * 0.03
        a0 = np.minimum(1, x * d / 0.015) * np.minimum(1, (1 - x) * d / 0.04)
        parts.append((tone * 0.75 + breath_tone * 0.35) * e + hiss * a0)
        parts.append(np.zeros(N(rest)))
    y = np.concatenate(parts)
    y = np.concatenate([y, np.zeros(N(1.2))])
    # out in the open: the far slopes answer once or twice, darker
    out = y.copy()
    for k, (dly, g) in enumerate([(echo, 0.22), (echo * 1.9, 0.1)]):
        out = place(out, lp(y, 3500 - 1000 * k) * g, N(dly))
    return K.room(out, rt60=0.9, size=1.0, wet=0.08, damp=0.8)


@sound("whistle_1", ogg=True)
def whistle_1():
    """Short up, then the long call that climbs and falls away."""
    return whistle([(1900, 2500, 0.16, 0.07), (2200, 2900, 0.12, 0.0), (2900, 1750, 0.38, 0.0)])


@sound("whistle_2", ogg=True)
def whistle_2():
    """Two calls rising, the second higher."""
    return whistle([(1800, 2600, 0.22, 0.12), (2000, 3000, 0.3, 0.0)], 0.36)


@sound("whistle_3", ogg=True)
def whistle_3():
    """One long sweep up and down, the way one whistles across a field."""
    return whistle([(1700, 3000, 0.28, 0.0), (3000, 1900, 0.42, 0.0)], 0.28)


@sound("step")
def step():
    """A footfall on packed earth (only heard where the ground has no recorded steps): heel, then the toe's grit."""
    L = 0.22; x = T(L); n = len(x)
    heel = lp(noise(n), 350) * np.exp(-x * 40) + 0.6 * K.sine(np.full(n, 85.0)) * np.exp(-x * 45)
    toe = np.zeros(n)
    place(toe, bp(noise(N(0.08)), 800, 5000) * np.exp(-np.arange(N(0.08)) / SR * 50), N(0.05))
    grit = K.crackle(n, 120, 0.0005, 2000, 8000) * np.exp(-x * 15)
    return fade(heel / np.max(np.abs(heel)) + 0.2 * toe + 0.3 * grit / (np.max(np.abs(grit)) + 1e-9), 0.001, 0.03)


# ================================================================= footfalls on the grounds that had no recorded steps

def _heel(n, x, f=80.0, k=38.0, lpf=320):
    """The body's weight coming down: a soft low thump with a little give."""
    return lp(noise(n), lpf) * np.exp(-x * k) * 1.4 + 0.5 * K.sine(np.full(n, f * K.rng.uniform(0.9, 1.1))) * np.exp(-x * (k + 6))


def step_ash():
    """A boot in deep ash: a muffled heel sinking in, the dry hush of the powder giving way, a puff, a few cinders."""
    L = 0.42; x = T(L); n = len(x)
    heel = _heel(n, x, 70.0, 30.0, 260)
    a = K.rng.uniform(0.012, 0.03)
    hush = bp(pink(n), 500, 3500) * env([(0, 0), (a, 1.0), (0.09, 0.55), (0.26, 0.12), (L, 0)], n)
    puff = hp(noise(n), 2500) * env([(0, 0), (0.05, 0.0), (0.09, 0.25), (0.3, 0)], n)
    cinders = K.crackle(n, 55, 0.0004, 2500, 7000) * env([(0, 0), (0.03, 1), (0.2, 0.2), (L, 0)], n)
    y = heel / (np.max(np.abs(heel)) + 1e-9) + 0.55 * hush / (np.max(np.abs(hush)) + 1e-9) + 0.12 * puff + 0.18 * cinders / (np.max(np.abs(cinders)) + 1e-9)
    return width(fade(y, 0.002, 0.06), 0.35)


def step_mud():
    """A boot in the marsh mud: the heel slaps and sinks, the mud squelches round it, and lets go with a suck and a pop."""
    L = 0.55; x = T(L); n = len(x)
    heel = _heel(n, x, 95.0, 45.0, 420)
    # The squelch: wet noise through a throat-like band that closes as the foot sinks
    sq = noise(n) * env([(0, 0), (0.008, 1), (0.12, 0.5), (0.22, 0.1), (L, 0)], n)
    lo = K.rng.uniform(380, 520)
    sq = K.formants_moving(sq, [([(0, 1400), (0.18, lo)], [(0, 500)], [(0, 1.0)]), ([(0, 2600), (0.18, 1500)], [(0, 700)], [(0, 0.6)])], tilt=-3.0)
    # The pull: a suck as the boot comes free, gliding up, and the bubbles that follow it
    at = K.rng.uniform(0.26, 0.33)
    m = N(0.12); u = np.arange(m) / SR
    suck = bp(noise(m), 300, 2200) * np.sin(np.pi * np.clip(u / 0.12, 0, 1)) ** 2
    suck = K.formants_moving(suck, [([(0, 600), (0.12, 1500)], [(0, 400)], [(0, 1.0)])], tilt=-2.0)
    pull = np.zeros(n); place(pull, suck, N(at))
    pops = np.zeros(n)
    for i in range(int(K.rng.integers(2, 5))):
        b = K.bubble(0.05, K.rng.uniform(350, 900), rise=1.4, decay=70)
        place(pops, b * K.rng.uniform(0.4, 1.0), N(at + 0.05 + i * K.rng.uniform(0.02, 0.05)))
    y = heel / (np.max(np.abs(heel)) + 1e-9) + 0.6 * sq / (np.max(np.abs(sq)) + 1e-9) + 0.45 * pull / (np.max(np.abs(pull)) + 1e-9) + 0.35 * pops / (np.max(np.abs(pops)) + 1e-9)
    return width(fade(y, 0.001, 0.06), 0.4)


def step_wade():
    """A step through shallow water: the shin parts it with a rush, the foot comes down under it, drops fall after."""
    L = 0.7; x = T(L); n = len(x)
    rush = noise(n) * env([(0, 0), (0.02, 1), (0.1, 0.6), (0.3, 0.12), (L, 0)], n)
    rush = K.formants_moving(rush, [([(0, 900), (0.25, 2600)], [(0, 900)], [(0, 1.0)]), ([(0, 3200), (0.25, 5200)], [(0, 1800)], [(0, 0.6)])], tilt=-2.5, floor=0.08)
    body = lp(noise(n), 260) * np.exp(-np.maximum(x - 0.04, 0) * 25) * (x > 0.04)
    plop = np.zeros(n)
    for i in range(int(K.rng.integers(6, 12))):
        b = K.bubble(K.rng.uniform(0.03, 0.07), K.rng.uniform(500, 1800), rise=K.rng.uniform(1.2, 2.2), decay=K.rng.uniform(50, 110))
        place(plop, b * K.rng.uniform(0.3, 1.0), N(K.rng.uniform(0.02, 0.2)))
    drops = np.zeros(n)
    for i in range(int(K.rng.integers(4, 9))):
        b = K.bubble(0.04, K.rng.uniform(1200, 3000), rise=1.8, decay=90)
        place(drops, b * K.rng.uniform(0.15, 0.5), N(K.rng.uniform(0.2, 0.6)))
    y = 0.8 * rush / (np.max(np.abs(rush)) + 1e-9) + 0.5 * body / (np.max(np.abs(body)) + 1e-9) + 0.55 * plop / (np.max(np.abs(plop)) + 1e-9) + 0.25 * drops / (np.max(np.abs(drops)) + 1e-9)
    return width(fade(y, 0.002, 0.08), 0.6)


def gear():
    """What the pilgrim carries, moving with each step: coat and straps rubbing, and now and then a buckle's tick."""
    L = 0.3; x = T(L); n = len(x)
    a = K.rng.uniform(0.02, 0.05)
    rub = bp(pink(n), K.rng.uniform(900, 1400), K.rng.uniform(4500, 7000)) * env([(0, 0), (a, 1), (a + 0.06, 0.5), (0.22, 0.1), (L, 0)], n)
    rub *= np.maximum(K.wobble(n, K.rng.uniform(25, 45), 0.5), 0.0)
    y = rub / (np.max(np.abs(rub)) + 1e-9)
    if K.rng.uniform() < 0.5:
        tick = K.metal(K.rng.uniform(2400, 3600), 0.08, decay=0.05, bright=0.8)
        place(y, 0.25 * tick / (np.max(np.abs(tick)) + 1e-9), N(a + K.rng.uniform(0.0, 0.04)))
    return width(fade(y, 0.002, 0.05), 0.5)


for _i in range(1, 7):
    for _nm, _fn in (("step_ash", step_ash), ("step_mud", step_mud), ("step_wade", step_wade)):
        SOUNDS["%s_%d" % (_nm, _i)] = (_fn, True)
for _i in range(1, 9):
    SOUNDS["gear_%d" % _i] = (gear, True)
LEVEL.update({"step_ash_%d" % i: -24.0 for i in range(1, 7)})
LEVEL.update({"step_mud_%d" % i: -23.0 for i in range(1, 7)})
LEVEL.update({"step_wade_%d" % i: -22.0 for i in range(1, 7)})
LEVEL.update({"gear_%d" % i: -36.0 for i in range(1, 9)})
ONE_SHOT_OGG |= {k for k in SOUNDS if k.startswith(("step_", "gear_"))}


def foe_step():
    """A beast of the waste putting a foot down: the pad's soft weight, its claws clicking on the ground, a little grit."""
    L = 0.3; x = T(L); n = len(x)
    pad = _heel(n, x, K.rng.uniform(60, 90), 50.0, 300)
    y = pad / (np.max(np.abs(pad)) + 1e-9)
    for c in range(int(K.rng.integers(2, 4))):   # the claws land a moment apart
        m = N(0.012); u = np.arange(m) / SR
        fc = K.rng.uniform(2200, 4200)
        click = filt(noise(m), lambda f: peak(f, fc, 1200) + 0.4 * peak(f, fc * 0.45, 500)) * np.exp(-u * 600)
        place(y, 0.35 * click / (np.max(np.abs(click)) + 1e-9), N(0.006 + c * K.rng.uniform(0.008, 0.02)))
    grit = K.crackle(n, 80, 0.0005, 2000, 7000) * np.exp(-x * 20)
    y = y + 0.15 * grit / (np.max(np.abs(grit)) + 1e-9)
    return width(fade(y, 0.001, 0.04), 0.3)


for _i in range(1, 7):
    SOUNDS["foe_step_%d" % _i] = (foe_step, True)
LEVEL.update({"foe_step_%d" % i: -24.0 for i in range(1, 7)})
ONE_SHOT_OGG |= {k for k in SOUNDS if k.startswith("foe_step")}


# The foes' voices in takes, so no two cries are the same (sound pass two, 2026-12-25). The game plays name_N
# when it exists, so the single files these replace are gone.
_VOICE_TAKES = {"spider_hiss": (spider_hiss, 5), "spit": (spit, 4), "hiss": (hiss, 4), "critter_1": (critter_1, 4),
                "critter_2": (critter_2, 4), "unseen_scream": (unseen_scream, 3)}
for _nm, (_fn, _k) in _VOICE_TAKES.items():
    for _i in range(1, _k + 1):
        SOUNDS["%s_%d" % (_nm, _i)] = (_fn, True)
        LEVEL["%s_%d" % (_nm, _i)] = LEVEL[_nm]
        ONE_SHOT_OGG.add("%s_%d" % (_nm, _i))
    del SOUNDS[_nm]


# ================================================================= run

def main():
    out_dir = sys.argv[1]
    only = set(sys.argv[2:])
    for name, (fn, ogg) in SOUNDS.items():
        if only and name not in only:
            continue
        K.seed(abs(hash(name)) % 2 ** 31 if False else sum(map(ord, name)) * 131)
        x = K.to_stereo(fn())
        loop = (ogg and name not in ONE_SHOT_OGG) or name in LOOP_WAV
        if loop:
            x = hp(x, 22)   # nothing below hearing: no DC, no wasted headroom (circular, so the seam holds)
        else:
            pad = np.zeros((N(0.5), 2))
            x = K.trim(hp(np.concatenate([pad, x, pad]), 22)[N(0.5):])
        for _ in range(3):   # the soft ceiling can take a little of the level back: settle on it
            x = K.match(x, LEVEL[name])
            if K.loudness(x) > LEVEL[name] - 0.4:
                break
        K.save(out_dir, name, x, ogg)
        print(f"{name:14s} {len(x) / SR:5.2f}s  {K.loudness(x):6.1f} dB  peak {20 * np.log10(np.max(np.abs(x)) + 1e-9):5.1f}")


if __name__ == "__main__":
    main()
