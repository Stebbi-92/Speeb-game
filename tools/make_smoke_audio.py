"""The cigarette's own sounds, made in code (2026-12): a draw on it, the smoke let go, a cough, and the hiss of
rain on its lit end.

Run: python3 tools/make_smoke_audio.py assets/audio

- cig_draw: the paper and leaf crackling as the end flares under a draw (a fine, dry crackle that swells and
  dies with the draw), with the soft rush of breath through the filter under it. Heard from the mouth, so quiet.
- cig_exhale_1..3: a long, slow breath out through rounded lips: dark, smooth air, swelling and falling away.
- cough_1..3: a smoker's cough: two or three soft, throaty bursts (each opens over some 25 ms, never a click
  or a crack), the last tailing into a wheeze.
- cig_sizzle_1..2: a raindrop on the coal: a sharp hiss that dies in a few tenths of a second.
"""
import sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxkit as K
from sfxkit import SR, T, N, noise, pink, lp, hp, bp, filt, peak, env, fade, room


def draw():
    d = 2.2
    n = N(d)
    shape = env([(0, 0), (0.25, 0.7), (1.3, 1.0), (1.9, 0.25), (d, 0)], n)
    crack = K.crackle(n, 70, sharp=0.0004, lo=1800, hi=9000) * shape ** 1.5 * 2.2
    crack += K.crackle(n, 18, sharp=0.0012, lo=700, hi=4000) * shape * 1.2
    air = bp(pink(n), 300, 2600) * shape * 0.12
    x = crack + air
    return K.match(room(fade(x, 0.01, 0.2), rt60=0.25, size=0.1, wet=0.08), -30.0)


def exhale(seed):
    """A slow breath out: soft, dark air with no grit. Brown and pink noise (no white), filtered smooth
    through rounded lips (one broad, low peak), rolled off above 2.5 kHz, under a slow swell and fall."""
    K.seed(seed)
    d = K.rng.uniform(1.8, 2.6)
    n = N(d)
    shape = env([(0, 0), (0.25, 0.85), (0.6, 1.0), (d * 0.7, 0.45), (d, 0)], n) ** 1.5
    br, pk = K.brown(n), pink(n)
    src = 0.6 * br / (np.std(br) + 1e-9) + 0.4 * pk / (np.std(pk) + 1e-9)
    x = filt(src, lambda f: (0.35 + K.formant_gain(f, [(650, 700, 1.0)])) / (1 + (f / 2500) ** 4))
    x = hp(x, 90) * shape
    x = lp(x, 3000, order=4)   # once more, for a soft edge
    return K.match(room(fade(x, 0.05, 0.4), rt60=0.3, size=0.15, wet=0.08), -30.0)


def cough(seed):
    """A smoker's cough, soft and throaty, not a bang: each burst opens over some 25 ms (no click), peaks
    in a breathy, voiced "hhuh" through the throat's low resonances, and falls away over a quarter second;
    everything above 3.5 kHz is rolled off. Two or three bursts, the last trailing into a wheeze."""
    K.seed(seed)
    bursts = int(K.rng.integers(2, 4))
    out = np.zeros(N(2.8))
    at = 0.05
    for b in range(bursts):
        last = b == bursts - 1
        dur = K.rng.uniform(0.32, 0.42) + (0.35 if last else 0.0)
        n = N(dur)
        tt = np.arange(n) / SR
        f0 = np.full(n, K.rng.uniform(110, 135)) * (1 - 0.2 * tt / dur)
        voice = K.glottal(f0, jitter=0.03, shimmer=0.2, breath=0.6, tilt=-9.0, rough=0.25)
        air = pink(n)
        air /= np.std(air) + 1e-9
        voice /= np.std(voice) + 1e-9
        body = 0.7 * voice + 0.8 * air
        body = filt(body, lambda f: K.formant_gain(f, [(480, 260, 1.0), (1100, 380, 0.55), (2300, 600, 0.18)], floor=0.03) / (1 + (f / 3500) ** 4))
        # opens over ~25 ms, holds a moment, then falls away
        e = (1 - np.exp(-tt / 0.025)) * np.exp(-np.maximum(0, tt - 0.04) / (0.12 if not last else 0.18))
        body = body * e
        if last:   # the wheeze after: a thin whistle of air drawn back in
            wz = bp(pink(n), 1500, 2800)
            wz = wz / (np.std(wz) + 1e-9) * np.clip((tt - dur * 0.5) / (dur * 0.2), 0, 1) * np.exp(-np.maximum(0, tt - dur * 0.65) / 0.12) * 0.08
            body = body + wz
        i = N(at)
        m = max(0, min(n, len(out) - i))
        out[i:i + m] += body[:m] * (1.0 if b == 0 else K.rng.uniform(0.7, 0.9))
        at += dur * 0.7 + K.rng.uniform(0.04, 0.1)
    out = lp(out, 4000, order=4)
    out = K.trim(out, -55.0)
    return K.match(room(fade(out, 0.01, 0.1), rt60=0.4, size=0.2, wet=0.12), -20.0)


def sizzle(seed):
    K.seed(seed)
    d = K.rng.uniform(0.35, 0.55)
    n = N(d)
    tt = np.arange(n) / SR
    x = hp(noise(n), 3500) * np.exp(-tt / (d * 0.3)) * (1 - np.exp(-tt / 0.002))
    x += K.crackle(n, 40, sharp=0.0003, lo=3000, hi=10000) * np.exp(-tt / 0.1)
    return K.match(fade(x, 0.001, 0.05), -30.0)


def main(out):
    os.makedirs(out, exist_ok=True)
    K.seed(7)
    K.save(out, "cig_draw", draw())
    for i in range(3):
        K.save(out, "cig_exhale_%d" % (i + 1), exhale(100 + i), ogg=True)
        K.save(out, "cough_%d" % (i + 1), cough(200 + i), ogg=True)
    for i in range(2):
        K.save(out, "cig_sizzle_%d" % (i + 1), sizzle(300 + i), ogg=True)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
