"""The cigarette's own sounds, made in code (2026-12): a draw on it, the smoke let go, a cough, and the hiss of
rain on its lit end.

Run: python3 tools/make_smoke_audio.py assets/audio

- cig_draw: the paper and leaf crackling as the end flares under a draw (a fine, dry crackle that swells and
  dies with the draw), with the soft rush of breath through the filter under it. Heard from the mouth, so quiet.
- cig_exhale_1..3: a long, slow breath out through rounded lips, the air broadband and soft, falling away.
- cough_1..3: a smoker's cough: two to four bursts, each a closed throat let go (a hard glottal onset into a
  rough, noisy push through the throat's resonances), the last one tailing into a wheeze.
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
    K.seed(seed)
    d = K.rng.uniform(1.8, 2.6)
    n = N(d)
    shape = env([(0, 0), (0.12, 1.0), (0.5, 0.8), (d * 0.75, 0.35), (d, 0)], n)
    # rounded lips: a soft peak near 900 Hz over broadband breath, the peak sliding down as the lungs empty
    src = noise(n)
    x = K.stft_filt(src, lambda t, f: (0.25 + K.formant_gain(f, [(900 - 250 * np.minimum(1, t / d), 500, 1.0), (2600, 900, 0.3)]))
                    / np.sqrt(1 + (f / 5000) ** 4))
    x = hp(x, 120) * shape
    return K.match(room(fade(x, 0.02, 0.3), rt60=0.3, size=0.15, wet=0.1), -28.0)


def cough(seed):
    K.seed(seed)
    bursts = int(K.rng.integers(2, 5))
    out = np.zeros(N(2.6))
    at = 0.02
    for b in range(bursts):
        last = b == bursts - 1
        dur = K.rng.uniform(0.16, 0.26) + (0.35 if last else 0.0)
        n = N(dur)
        tt = np.arange(n) / SR
        # the throat let go: a click, then a rough noisy push, voiced a little (a grown voice's low buzz)
        f0 = np.full(n, K.rng.uniform(105, 135)) * (1 - 0.25 * tt / dur)
        voice = K.glottal(f0, jitter=0.05, shimmer=0.3, breath=0.9, tilt=-4.0, rough=0.5)
        push = noise(n)
        body = 0.6 * voice + push
        body = filt(body, lambda f: K.formant_gain(f, [(520, 220, 1.0), (1300, 300, 0.7), (2500, 500, 0.35), (4200, 900, 0.12)], floor=0.04))
        e = np.exp(-tt / (0.06 if not last else 0.11)) * (1 - np.exp(-tt / 0.004))
        if last:   # the wheeze after: a thin whistle of air drawn back in
            wz = bp(noise(n), 1800, 3400) * np.clip((tt - dur * 0.45) / (dur * 0.2), 0, 1) * np.exp(-np.maximum(0, tt - dur * 0.6) / 0.12) * 0.25
            body = body * e + wz
        else:
            body = body * e
        click = np.zeros(n)
        click[:N(0.003)] = K.rng.standard_normal(N(0.003)) * 1.5
        x = body + hp(click, 800)
        i = N(at)
        out[i:i + n] += x[:max(0, min(n, len(out) - i))]
        at += dur * (0.55 if not last else 1.0) + K.rng.uniform(0.02, 0.09)
    out = K.trim(out, -55.0)
    return K.match(room(fade(out, 0.002, 0.08), rt60=0.4, size=0.2, wet=0.12), -14.0)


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
