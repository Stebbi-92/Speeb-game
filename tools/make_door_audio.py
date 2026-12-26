"""Doors, from recorded doors (Kenney RPG Audio and Impact Sounds, CC0), made heavier and given a room (2026-12).

Run: python3 tools/make_door_audio.py <sources> assets/audio
  <sources> holds kenney-RPG-Audio/ and kenney-Impact-Sounds/ (unzip the two packs there, as for tools/cut_sounds2.py)

The packs' doors are a cupboard's: bright and light. A town door is a slab of old timber on iron hinges, so each
take here is the recording slowed a little (deeper, heavier), with the weight under it that the recording lacks
and the parts a real door makes in order:

- door_open_1..4: the latch lifted, the hinge's creak (slowed, so a big strap hinge groans and not a cupboard
  squeaks), the door's own recording, the air it moves, a small room.
- door_close_1..4: a short creak as it swings to, the slam (the recording over a heavy wooden thump), the latch
  dropping into its keeper a moment after, a little more room.
- door_iron_open_1..3, door_iron_close_1..3: the salt store's iron door: a bolt drawn, a long low groan with an
  iron ring in it, a heavy clank; shut, it booms and the bolt is shot. A stone room behind it.
- door_locked_1..3: a shut door tried: the latch rattled twice or three times, the door knocking in its frame.
- door_knock_1..3: knuckles on a shut wooden door, three raps (a two-and-one now and then), the door booming a little.
- drop_1..3: something thrown out of the pack: a leather bundle landing, its contents shifting.

Each is levelled (the loudest 300 ms, as tools/make_sfx.py does) to sit with the footsteps and the carving the
built doors played before. Same sources, same takes.
"""
import os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxkit as K
from sfxkit import SR, N, pink, lp, hp, bp, filt, peak, env, place, fade, room

SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = sys.argv[2] if len(sys.argv) > 2 else "assets/audio"
RPG = os.path.join(SRC, "kenney-RPG-Audio", "Audio")
IMP = os.path.join(SRC, "kenney-Impact-Sounds", "Audio")

LEVEL = {"door_open": -17.0, "door_close": -15.0, "door_iron_open": -14.5, "door_iron_close": -12.5,
         "door_locked": -19.0, "door_knock": -18.0, "drop": -18.0}


def load(name, speed=1.0, pack=None):
    """A recording, mono, slowed by speed < 1 (read at the full rate, played slower: deeper and longer)."""
    path = os.path.join(pack or RPG, name)
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
    x = x / (np.max(np.abs(x)) + 1e-9)   # some of the packs' files decode past full scale
    if speed != 1.0:
        n = int(len(x) / speed)
        x = np.interp(np.arange(n) * speed, np.arange(len(x)), x)
    return hp(x, 30)


def imp(name, speed=1.0):
    return load(name, speed, IMP)


def onset(x, below_db=-18.0):
    """Where a recording starts: the first sample within below_db of its peak."""
    m = np.abs(x)
    return int(np.argmax(m > m.max() * 10 ** (below_db / 20)))


def at(buf, x, t, gain=1.0, align=False):
    """Lay x into buf at t seconds (align: so its onset, not its first sample, falls at t)."""
    s = N(t) - (onset(x) if align else 0)
    return place(buf, x * gain, s)


def body(x, fc=500, amount=1.0):
    """The weight under a light recording: its own lows brought up."""
    return x + lp(x, fc, 2) * amount


def iron_ring(x, f0):
    """An iron plate's ring laid over a sound: a few inharmonic resonances, narrow."""
    rs = [(f0, 1.0), (f0 * 2.32, 0.7), (f0 * 4.25, 0.45), (f0 * 6.63, 0.3)]
    return x * 0.5 + filt(x, lambda f: sum(peak(f, c, c * 0.02, a) for c, a in rs)) * 1.6


def air(d, swell):
    """The air a swinging door pushes: dark, soft, swelling and falling."""
    n = N(d)
    return lp(pink(n), 700) * env([(0, 0), (swell, 1), (d, 0)], n) * 0.06


def finish(name, x, rt60, size, wet, damp=0.6):
    x = K.width(x, 0.35) if x.ndim == 1 else x
    x = room(x, rt60=rt60, size=size, wet=wet, damp=damp)
    pad = np.zeros((N(0.3), 2))
    x = K.trim(hp(np.concatenate([pad, x, pad]), 25)[N(0.3):], floor_db=-55)
    x = fade(x, 0.002, 0.04)
    base = name.rsplit("_", 1)[0]
    for _ in range(3):
        x = K.match(x, LEVEL[base])
        if K.loudness(x) > LEVEL[base] - 0.4:
            break
    pk = np.max(np.abs(x))
    if pk > 0.84:   # a knock or a slam is mostly attack: keep its peak clear of full scale (Vorbis overshoots)
        x *= 0.84 / pk
    K.save(OUT, name, x, ogg=True)
    print(f"{name:18s} {len(x) / SR:5.2f}s  {K.loudness(x):6.1f} dB  peak {20 * np.log10(np.max(np.abs(x))):5.1f}")


# ================================================================= wooden doors

def door_open(i, r):
    rec = ["doorOpen_1.ogg", "doorOpen_2.ogg"][i % 2]
    sp = r.uniform(0.82, 0.92)
    buf = np.zeros(N(2.6))
    at(buf, load("metalLatch.ogg", r.uniform(0.62, 0.72)), 0.02, 0.45, align=True)          # the latch lifted
    at(buf, lp(load("metalClick.ogg", r.uniform(0.7, 0.8)), 5000), 0.09, 0.2, align=True)    # and let go
    at(buf, body(load(rec, sp), 450, 1.3), 0.06, 0.9)                                          # the door itself
    cr = ["creak1.ogg", "creak2.ogg", "creak3.ogg"][i % 3]
    c = bp(load(cr, r.uniform(0.55, 0.7)), 180, 4500)                                          # the strap hinge
    at(buf, body(c, 400, 0.6), 0.16 + r.uniform(0, 0.08), 0.55)
    at(buf, air(1.1, 0.45), 0.12)
    return buf


def door_close(i, r):
    rec = ["doorClose_1.ogg", "doorClose_2.ogg", "doorClose_3.ogg", "doorClose_4.ogg"][i % 4]
    buf = np.zeros(N(2.2))
    hit = 0.22 + r.uniform(0, 0.06)
    c = bp(load("creak3.ogg", r.uniform(0.75, 0.85)), 250, 4000)
    at(buf, c * env([(0, 1), (0.18, 1), (0.3, 0)], len(c)), 0.0, 0.3)                        # swinging to
    at(buf, air(hit + 0.05, hit * 0.8), 0.0)
    at(buf, body(load(rec, r.uniform(0.84, 0.94)), 500, 1.0), hit, 0.85, align=True)          # the slam
    at(buf, lp(imp("impactWood_heavy_%03d.ogg" % (i % 5), r.uniform(0.75, 0.85)), 1800), hit, 0.9, align=True)
    at(buf, load("metalClick.ogg", r.uniform(0.75, 0.85)), hit + r.uniform(0.05, 0.08), 0.3, align=True)
    return buf


# ================================================================= the iron door

def door_iron_open(i, r):
    buf = np.zeros(N(3.6))
    # the bolt drawn back: a scrape of iron on iron and its knock against the stop
    at(buf, iron_ring(load("metalLatch.ogg", r.uniform(0.45, 0.52)), 520), 0.02, 0.7, align=True)
    at(buf, lp(imp("impactMetal_light_%03d.ogg" % (i % 5), r.uniform(0.6, 0.7)), 4000), 0.2, 0.5, align=True)
    # the hinges: a long, low groan, iron ringing in it
    for k, (cr, t, g) in enumerate([("creak2.ogg", 0.45, 0.8), ("creak1.ogg", 1.05, 0.55)]):
        c = load(cr, r.uniform(0.38, 0.46))
        c = iron_ring(bp(c, 90, 3500), r.uniform(150, 190) * (1 + 0.2 * k))
        at(buf, body(c, 300, 0.8), t + r.uniform(-0.05, 0.05), g)
    at(buf, air(2.2, 1.2) * 1.6, 0.5)
    # it swings wide and knocks to a stop
    at(buf, lp(imp("impactMetal_heavy_%03d.ogg" % ((i + 2) % 5), r.uniform(0.55, 0.62)), 2500), 2.35, 0.45, align=True)
    return buf


def door_iron_close(i, r):
    buf = np.zeros(N(3.4))
    hit = 0.5 + r.uniform(0, 0.08)
    c = iron_ring(bp(load("creak3.ogg", r.uniform(0.42, 0.5)), 90, 3500), r.uniform(160, 200))
    at(buf, c, 0.0, 0.6)
    at(buf, air(hit + 0.05, hit * 0.8) * 1.6, 0.0)
    # the boom: the plate, its weight, and the frame taking it
    at(buf, imp("impactMetal_heavy_%03d.ogg" % (i % 5), r.uniform(0.55, 0.62)), hit, 0.9, align=True)
    at(buf, lp(imp("impactPlate_heavy_%03d.ogg" % (i % 5), r.uniform(0.6, 0.7)), 3000), hit, 0.6, align=True)
    at(buf, lp(imp("impactWood_heavy_%03d.ogg" % ((i + 1) % 5), 0.6), 900), hit, 0.9, align=True)
    ring = lp(load(["metalPot1.ogg", "metalPot2.ogg", "metalPot3.ogg"][i % 3], r.uniform(0.32, 0.38)), 2500)
    at(buf, ring * env([(0, 1), (0.6, 0.5), (len(ring) / SR, 0)], len(ring)), hit + 0.01, 0.16, align=True)
    # the bolt shot home
    bt = hit + r.uniform(0.5, 0.65)
    at(buf, iron_ring(load("metalLatch.ogg", r.uniform(0.5, 0.56)), 560), bt, 0.75, align=True)
    at(buf, lp(imp("impactMetal_light_%03d.ogg" % ((i + 3) % 5), 0.7), 4500), bt + 0.04, 0.4, align=True)
    return buf


# ================================================================= tried and found shut; something dropped

def door_locked(i, r):
    buf = np.zeros(N(1.4))
    t = 0.02
    for k in range(2 + i % 2):
        at(buf, load("metalLatch.ogg", r.uniform(0.6, 0.75)), t, 0.6 - 0.1 * k, align=True)
        at(buf, lp(imp("impactWood_light_%03d.ogg" % ((i + k) % 5), r.uniform(0.7, 0.8)), 2500), t + 0.012, 0.55, align=True)
        at(buf, lp(load("metalClick.ogg", r.uniform(0.8, 0.95)), 6000), t + r.uniform(0.07, 0.1), 0.18, align=True)
        t += r.uniform(0.17, 0.24)
    return buf


def door_knock(i, r):
    buf = np.zeros(N(1.4))
    gaps = [(0.21, 0.2), (0.19, 0.2), (0.15, 0.3)][i % 3]   # the third take knocks two quick and one slow
    t = 0.02
    for k in range(3):
        h = imp("impactWood_light_%03d.ogg" % ((i * 2 + k) % 5), r.uniform(0.72, 0.8))
        h = body(lp(h, 3500), 260, 1.2)   # a knuckle, and the slab answering low
        at(buf, h, t, (1.0, 0.85, 0.95)[k] * r.uniform(0.9, 1.0), align=True)
        at(buf, lp(imp("impactPlank_medium_%03d.ogg" % ((i + k) % 5), 0.7), 1500), t + 0.003, 0.25, align=True)
        t += gaps[min(k, 1)] + r.uniform(-0.015, 0.015)
    return buf


def drop(i, r):
    buf = np.zeros(N(1.0))
    at(buf, body(load("dropLeather.ogg", r.uniform(0.85, 1.0)), 400, 0.6), 0.02, 0.9, align=True)
    at(buf, lp(imp("impactSoft_medium_%03d.ogg" % (i % 5), r.uniform(0.85, 1.0)), 2500), 0.02, 0.5, align=True)
    at(buf, load(["handleSmallLeather.ogg", "handleSmallLeather2.ogg", "beltHandle1.ogg"][i % 3], r.uniform(0.9, 1.05)),
       0.09 + r.uniform(0, 0.04), 0.3, align=True)
    return buf


SOUNDS = [  # name, maker, takes, room: (rt60, size, wet)
    ("door_open", door_open, 4, (0.7, 0.35, 0.2)),
    ("door_close", door_close, 4, (0.8, 0.35, 0.22)),
    ("door_iron_open", door_iron_open, 3, (1.6, 0.6, 0.32)),
    ("door_iron_close", door_iron_close, 3, (1.8, 0.6, 0.34)),
    ("door_locked", door_locked, 3, (0.5, 0.3, 0.15)),
    ("door_knock", door_knock, 3, (0.6, 0.35, 0.18)),
    ("drop", drop, 3, (0.35, 0.2, 0.1)),
]


def main():
    only = set(sys.argv[3:])
    for name, fn, takes, (rt, size, wet) in SOUNDS:
        if only and name not in only:
            continue
        for i in range(takes):
            r = np.random.default_rng(sum(map(ord, name)) * 131 + i)
            K.seed(sum(map(ord, name)) * 17 + i)
            finish("%s_%d" % (name, i + 1), fn(i, r), rt, size, wet)


if __name__ == "__main__":
    main()
