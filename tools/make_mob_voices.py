"""The forms' voices, remade (mob sound overhaul, 2026-12-25): growls, roars, groans, shrieks and screams with
weight and a tail, the Howler's ringing scream, the dying cries, and new hurt cries.

Run: python3 tools/make_mob_voices.py <folder holding the unpacked packs> [family ...]
  (unzip the Fantasy Ambient pack's Human_amb.zip and Horse.zip there: Human_amb/ and Horse/)

Every voice is built from the pack's recorded human screams and horses (CC0, kmontesdev's Fantasy Ambient
Sound Effects Pack, the same pack the game's other creature voices and body falls come from), changed in code
until it is no longer a person or a horse: pitched up into a shriek or down into a growl, a throat
(tools/sfxkit.py glottal) under it, a ring of something not alive, a little grit, and a room. Each take is a
different cut of a different recording, so no two cries are the same.

Each family is levelled to where the old one sat (the loudest 300 ms, as scripts/level.gd MIX was measured), so
the game's volumes still hold. New families are set by ear beside the old ones.
"""
import os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sfxkit as K
from sfxkit import SR, N, noise, lp, hp, bp, filt, peak, fade, sat, room, track

SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
H = "Human_amb/"
HO = "Horse/"

_cache = {}


def load(path):
	if path not in _cache:
		raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(SRC, path), "-ac", "1", "-ar", str(SR),
			"-f", "f32le", "-"], capture_output=True, check=True).stdout
		x = np.frombuffer(raw, np.float32).astype(np.float64)
		_cache[path] = hp(x - x.mean(), 40)
	return _cache[path]


def cut(path, t0, t1, a=0.004, r=0.06):
	x = load(path)[N(t0):N(t1)]
	return fade(x / (np.max(np.abs(x)) + 1e-9), a, min(r, len(x) / SR / 3))


def upto(x, d, r=0.08):
	"""The first d seconds of x, let go of gently (a hard cut clicks)."""
	return fade(x[:N(d)], 0.0, min(r, d / 3))


def straight(fn, x, pad=0.08):
	"""Runs a filter as if it were not circular: sfxkit's filters work round the buffer (for loops), so a
	cry's first strike leaked onto its last sample as a click. Padded with silence, then the front pad cut."""
	p = N(pad)
	return fn(np.concatenate([np.zeros(p), x, np.zeros(p)]))[p:]


def bend(x, points):
	"""Plays x at a speed that changes over the take: points [(fraction of the output, speed)]. Pitch and
	throat move together, as a bigger or smaller mouth would."""
	sp = np.array([p[1] for p in points])
	n = int(len(x) / sp.mean())
	r = track(points, np.linspace(0, 1, n))
	pos = np.cumsum(r)
	pos = pos[pos < len(x) - 1]
	return np.interp(pos, np.arange(len(x)), x)


def ring(x, f, mix):
	"""A ring of something not alive: the voice multiplied by a slow wavering tone."""
	t = np.arange(len(x)) / SR
	m = np.sin(2 * np.pi * f * t * K.wobble(len(x), 3, 0.06))
	return x * (1 - mix) + x * m * mix * 1.6


def throat(d, f0a, f0b, vowels, scale=0.7, rough=0.6, tilt=-5):
	"""A growling throat under a cry: a rough buzz gliding from f0a to f0b through moving vowels."""
	n = N(d)
	f0 = np.linspace(f0a, f0b, n) * K.wobble(n, 6, 0.04)
	src = K.glottal(f0, jitter=0.04, shimmer=0.3, breath=0.25, tilt=tilt, rough=rough)
	y = K.formants_moving(src, K.vowel_tracks([(d * f, v) for f, v in vowels], scale), floor=0.02)
	return fade(y / (np.std(y) + 1e-9), 0.02, min(0.15, d / 3))


def mix(*parts):
	"""Lays (signal, gain, start seconds) parts together; each part is brought to the same strength first."""
	n = max(N(s) + len(x) for x, g, s in parts)
	out = np.zeros(n)
	for x, g, s in parts:
		x = fade(x, 0.002, min(0.02, len(x) / SR / 4))   # no part starts or stops with a click
		out[N(s):N(s) + len(x)] += g * x / (np.sqrt(np.mean(x ** 2)) + 1e-9)
	return out


def env_shape(n, a, r):
	"""Swell in over a seconds, hold, die away over the last r seconds (a breath running out)."""
	t = np.arange(n) / SR
	d = n / SR
	return np.minimum(1, t / max(a, 1e-3)) * np.clip((d - t) / max(r, 1e-3), 0, 1) ** 1.5


def finish(x, rt60, wet, drive=1.6, lo=60, hi=9000, size=0.4, w=0.25):
	"""Grit, a band to sit in, a room, and a stereo spread."""
	x = sat(x / (np.max(np.abs(x)) + 1e-9), drive)
	x = straight(lambda y: lp(hp(y, lo), hi), x)
	# the dry voice in the middle (the game places it), the room's own tails apart in the two ears. (A delayed
	# copy for width combed the sound when the two sides were summed, so w is no longer used.)
	dry = K.to_stereo(x)
	tail = room(x, rt60=rt60, size=size, wet=1.0, damp=0.7)
	tail = tail * wet
	tail[:len(dry)] += dry * (1 - wet)
	return tail


def jitter_take(i):
	"""Each take its own small differences (a seeded wander)."""
	K.seed(9000 + i * 37)
	return K.rng


# ================================================================= the cries
# Each maker takes the take's number (from 0) and returns a stereo take.

F_LONG = [(H + "Scream Female 1.wav", 0.0, 3.0), (H + "Scream Female 3.wav", 0.0, 3.0), (H + "Scream Female 29.wav", 0.0, 2.7),
	(H + "Scream Female 28.wav", 0.0, 2.0), (H + "Scream Female 25 .wav", 0.0, 1.8)]
F_SHORT = [(H + "Scream Female 2 .wav", 0.0, 0.92), (H + "Scream Female 4.wav", 0.0, 0.98), (H + "Scream Female 30.wav", 0.0, 1.05),
	(H + "Scream Female 6.wav", 0.0, 0.5)]
M_SHORT = [(H + "Scream Male 26.wav", 0.03, 0.93), (H + "Scream Male 28 .wav", 0.04, 1.12), (H + "Scream Male 47.wav", 0.02, 1.33),
	(H + "Scream Male 61.wav", 0.0, 1.41), (H + "Scream Male 60.wav", 0.0, 1.83), (H + "Scream Male 62.wav", 0.0, 2.0),
	(H + "Scream Male 59.wav", 0.0, 2.29)]
M_LONG = [(H + "Male Screams .wav", 0.40, 2.36), (H + "Male Screams 2.wav", 0.19, 2.47), (H + "Male Screams 5 .wav", 1.88, 3.87),
	(H + "Male Screams 4 .wav", 1.57, 3.60), (H + "Male Screams 5 .wav", 4.02, 5.54), (H + "Male Screams 4 .wav", 4.4, 6.2),
	(H + "Male Screams 5 .wav", 6.27, 7.83), (H + "Male Screams .wav", 4.26, 5.05), (H + "Male Screams 3.wav", 3.44, 4.16)]
HORSE_HI = [(HO + "Horse Whinny 1.wav", 0.12, 1.94), (HO + "Horse Neigh 3 .wav", 0.0, 1.25), (HO + "Horse Neigh 4.wav", 0.0, 1.29),
	(HO + "Horse Neigh 2.wav", 0.21, 1.39)]
HORSE_LO = [(HO + "Horse Snort 1.wav", 0.0, 0.52), (HO + "Horse Clydesdale 12 .wav", 0.03, 1.57), (HO + "Horse Neigh 1 .wav", 0.11, 1.0),
	(HO + "Horse Clydesdale 14.wav", 0.0, 1.88), (HO + "Horse Neigh 5.wav", 0.0, 0.66), (HO + "Horse Breath Heavy.wav", 0.04, 0.5)]
# (the Clydesdale takes 3, 5 and 6 are hooves on cobbles, not its voice)


def pick(lst, i, k=0):
	return lst[(i * 3 + k) % len(lst)]


def shriek(i):
	"""A form's shriek as it closes (Ash Stalker, motes, idols): a scream thrown high and thin, a whinny's
	bray inside it, and a ring that no throat makes."""
	g = jitter_take(i)
	v = cut(*pick(F_LONG + F_SHORT, i))
	v = upto(v, g.uniform(0.9, 1.4))
	sp = g.uniform(1.12, 1.35)
	v = bend(fade(v, 0.003, 0.15), [(0, sp * 0.92), (0.15, sp * 1.05), (0.75, sp), (1, sp * 0.85)])
	hz = cut(*pick(HORSE_HI, i))
	hz = bend(upto(hz, 1.2), [(0, 1.25), (1, 1.1)])
	twin = bend(v, [(0, 1.018), (1, 1.012)])   # a second mouth a hair apart
	x = mix((v, 1.0, 0), (twin, 0.5, 0.012), (hz, 0.35, 0.03))
	x = ring(x, g.uniform(70, 120), 0.28)
	x = filt(x, lambda f: 1 + 0.8 * peak(f, 3200, 1400) - 0.5 * peak(f, 900, 500))
	return finish(x * env_shape(len(x), 0.01, 0.25), 0.7, 0.18, drive=2.2, lo=250)


def screech(i):
	"""The Bile Choir's and the lurker's screech: short, wet and ragged, higher than a shriek."""
	g = jitter_take(i + 40)
	v = cut(*pick(F_SHORT + F_LONG, i, 1))
	v = upto(v, g.uniform(0.6, 0.85))
	sp = g.uniform(1.4, 1.6)
	v = bend(v, [(0, sp), (0.6, sp * 1.05), (1, sp * 0.8)])
	wet = bp(noise(len(v)), 2500, 7000) * np.abs(lp(noise(len(v)), 30)) * 3
	x = mix((v, 1.0, 0), (wet, 0.25, 0))
	x = ring(x, g.uniform(130, 180), 0.4)
	return finish(x * env_shape(len(x), 0.005, 0.2), 0.5, 0.15, drive=2.8, lo=400)


def growl(i):
	"""A form's growl (the stalker circling, the lion, a lurker crouched): a scream dropped an octave and more
	into a snarl, a rough throat under it, and a snort's breath at the start."""
	g = jitter_take(i + 80)
	v = cut(*pick(M_SHORT + M_LONG, i))
	v = upto(v, g.uniform(0.55, 0.8))
	sp = g.uniform(0.5, 0.6)
	v = bend(v, [(0, sp * 0.9), (0.3, sp), (1, sp * 0.88)])
	d = len(v) / SR
	th = throat(d, g.uniform(55, 75), g.uniform(45, 60), [(0, "a"), (0.5, "o"), (1, "u")], scale=0.62, rough=0.75)
	sn = cut(*pick(HORSE_LO, i))
	sn = bend(upto(sn, 0.7), [(0, 0.7), (1, 0.6)])
	x = mix((v, 1.0, 0), (th, 0.55, 0), (sn, 0.3, 0))
	x = filt(x, lambda f: 1 + 0.9 * peak(f, 180, 160) - 0.4 * peak(f, 2500, 1500))
	return finish(x * env_shape(len(x), 0.04, 0.3), 0.6, 0.14, drive=3.0, lo=45, hi=6500)


def roar(i):
	"""The great forms' roar (the Ash Lion, the Bone Hauler setting its load down): a man's bellow dropped to a
	beast's, a throat and a chest under it, and the room it fills."""
	g = jitter_take(i + 120)
	v = cut(*pick(M_LONG, i))
	v = upto(v, g.uniform(0.75, 1.0))
	sp = g.uniform(0.46, 0.54)
	v = bend(v, [(0, sp * 0.85), (0.2, sp * 1.05), (0.8, sp), (1, sp * 0.8)])
	d = len(v) / SR
	th = throat(d, g.uniform(45, 60), g.uniform(35, 45), [(0, "o"), (0.3, "a"), (1, "o")], scale=0.55, rough=0.8)
	sub = lp(upto(bend(v, [(0, 0.5), (1, 0.5)]), d), 300)
	hz = cut(*pick(HORSE_LO, i, 1))
	hz = bend(upto(hz, 1.3), [(0, 0.55), (1, 0.5)])
	x = mix((v, 1.0, 0), (th, 0.6, 0), (sub, 0.45, 0), (hz, 0.25, 0.05))
	x = filt(x, lambda f: 1 + 1.0 * peak(f, 120, 120) + 0.3 * peak(f, 1800, 900))
	return finish(x * env_shape(len(x), 0.06, 0.45), 1.1, 0.22, drive=2.6, lo=35, hi=7000, size=0.6)


def troll(i):
	"""The brutes' groan (the Breaker, the Colossus, the knights' hollow plate, the Hollowed): long, low, tired,
	more a weight than a threat."""
	g = jitter_take(i + 160)
	v = cut(*pick(M_LONG, i, 2))
	v = upto(v, g.uniform(0.55, 0.75))
	sp = g.uniform(0.38, 0.45)
	v = bend(v, [(0, sp), (0.5, sp * 1.04), (1, sp * 0.82)])
	d = len(v) / SR
	th = throat(d, g.uniform(40, 50), g.uniform(30, 38), [(0, "o"), (0.6, "u"), (1, "m")], scale=0.5, rough=0.85, tilt=-8)
	x = mix((v, 1.0, 0), (th, 0.8, 0))
	x = filt(x, lambda f: 1 + 1.2 * peak(f, 100, 100) - 0.6 * peak(f, 3000, 2000))
	return finish(x * env_shape(len(x), 0.08, 0.5), 0.9, 0.2, drive=2.0, lo=30, hi=4000, size=0.5)


def howl(i):
	"""The Howler's scream (bible: the Order's bell-ringers, who ring the hours in their throats): a long scream
	that rings like a struck bell, its pitch beating as a bell's does, a bell's own tone struck under it.
	About 1.4 s, to the length of its act (enemy.gd _howl)."""
	g = jitter_take(i + 200)
	v = cut(*pick(F_LONG[:3] + M_LONG[1:2], i))
	v = upto(v, g.uniform(1.25, 1.4))
	sp = g.uniform(0.98, 1.08)
	v = bend(v, [(0, sp * 0.94), (0.1, sp), (0.85, sp * 1.02), (1, sp * 0.9)])
	n = len(v)
	t = np.arange(n) / SR
	v = v * (1 + 0.35 * np.sin(2 * np.pi * g.uniform(5.5, 7.0) * t))   # the ring's beat
	# a comb: the throat as a bell's mouth, ringing at its note
	f0 = g.uniform(330, 420)
	dly = int(SR / f0)
	y = v.copy()
	for _ in range(3):
		y[dly:] += 0.55 * y[:-dly]
	bell = K.metal(f0, 1.6, decay=1.0, bright=0.4)
	x = mix((y, 1.0, 0), (v, 0.6, 0), (bell, 0.22, 0.02))
	x = ring(x, f0 * 0.5, 0.15)
	return finish(x * env_shape(len(x), 0.02, 0.3), 1.6, 0.3, drive=1.8, lo=200, size=0.8, w=0.4)


def death_shriek(i):
	"""A form's last cry as it falls (stalkers, howlers): a shriek that breaks and falls away, and a wet rattle
	at its end."""
	g = jitter_take(i + 240)
	v = cut(*pick(F_LONG + M_SHORT, i))
	v = upto(v, g.uniform(0.85, 1.2))
	sp = g.uniform(1.15, 1.3)
	v = bend(v, [(0, sp), (0.3, sp * 1.02), (0.7, sp * 0.8), (1, sp * 0.55)])
	n = len(v)
	v = v * env_shape(n, 0.005, 0.5)
	rat = lp(noise(N(0.35)), 900) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * g.uniform(22, 30) * np.arange(N(0.35)) / SR)))
	rat = rat * np.linspace(1, 0, len(rat)) ** 2
	x = mix((v, 1.0, 0), (rat, 0.35, n / SR * 0.7))
	x = ring(x, g.uniform(60, 90), 0.22)
	return finish(x, 0.8, 0.2, drive=2.0, lo=200)


def pain_beast(i):
	"""A form struck: a short yelp, cut from the front of a scream."""
	g = jitter_take(i + 280)
	v = cut(*pick(F_SHORT + M_SHORT, i), r=0.04)
	v = upto(v, g.uniform(0.22, 0.35))
	sp = g.uniform(1.05, 1.25)
	v = bend(fade(v, 0.002, 0.08), [(0, sp * 1.05), (1, sp * 0.8)])
	v = ring(v, g.uniform(80, 120), 0.25)
	return finish(v * env_shape(len(v), 0.003, 0.12), 0.4, 0.12, drive=2.4, lo=300)


def pain_brute(i):
	"""A heavy form struck: a grunt from deep in the chest."""
	g = jitter_take(i + 320)
	v = cut(*pick(M_SHORT, i), r=0.05)
	v = upto(v, g.uniform(0.2, 0.3))
	sp = g.uniform(0.5, 0.6)
	v = bend(fade(v, 0.002, 0.08), [(0, sp * 1.05), (1, sp * 0.85)])
	th = throat(len(v) / SR, g.uniform(55, 70), 45, [(0, "a"), (1, "u")], scale=0.55, rough=0.8)
	x = mix((v, 1.0, 0), (th, 0.6, 0))
	return finish(x * env_shape(len(x), 0.005, 0.15), 0.6, 0.14, drive=2.6, lo=40, hi=5000)


def pain_human(i):
	"""One of the Unlit struck. They never shout (bible): a breath driven out, a stifled sound, no more."""
	g = jitter_take(i + 360)
	v = cut(*pick(M_SHORT + F_SHORT[:2], i), r=0.05)
	v = upto(v, g.uniform(0.16, 0.26))
	v = bend(fade(v, 0.004, 0.08), [(0, g.uniform(0.9, 1.0)), (1, 0.85)])
	br = bp(noise(N(0.3)), 300, 1600) * env_shape(N(0.3), 0.06, 0.25)
	x = mix((v, 1.0, 0), (br, 0.25, len(v) / SR * 0.6))
	x = lp(x, 2600)
	return finish(x * env_shape(len(x), 0.006, 0.12), 0.4, 0.1, drive=1.3, lo=120, hi=4000)


def unlit_death(i):
	"""One of the Unlit falling: a real cry, but choked and low, that runs out into a breath."""
	g = jitter_take(i + 400)
	v = cut(*pick(M_SHORT + F_LONG[3:], i), r=0.1)
	v = upto(v, g.uniform(0.55, 0.85))
	sp = g.uniform(0.9, 0.98)
	v = bend(v, [(0, sp), (0.5, sp * 0.96), (1, sp * 0.78)])
	v = v * env_shape(len(v), 0.01, 0.4)
	br = bp(noise(N(0.6)), 300, 1600) * env_shape(N(0.6), 0.12, 0.5)
	x = mix((v, 1.0, 0), (br, 0.2, len(v) / SR * 0.75))
	x = filt(x, lambda f: 1 / (1 + (f / 2800) ** 2) + 0.3 * peak(f, 600, 400))
	return finish(x, 0.6, 0.12, drive=1.4, lo=100, hi=5500)


def hollow_death(i):
	"""One of the Hollowed (and the Tar-Drowned) going down: the pilgrim it was, let out at last, a long moan
	that falls and thins into air."""
	g = jitter_take(i + 440)
	v = cut(*pick(M_LONG, i, 1), r=0.2)
	v = upto(v, g.uniform(0.9, 1.2))
	sp = g.uniform(0.66, 0.74)
	v = bend(v, [(0, sp), (0.4, sp * 0.96), (1, sp * 0.7)])
	n = len(v)
	air = K.formants_moving(noise(n), K.vowel_tracks([(0, "o"), (n / SR, "u")], 0.8), floor=0.05)
	x = mix((v, 1.0, 0), (air, 0.4, 0))
	x = lp(x, 3500) * env_shape(n, 0.08, 0.7)
	return finish(x, 2.0, 0.35, drive=1.5, lo=70, hi=4000, size=0.9, w=0.45)


# family: (maker, names and takes, level dB)
# The old families' levels are where their takes sat (measured 2026-12-25): growl -10.5, shriek -12.5,
# roar -9.5, troll -14.5, screech -10.8. The new ones sit by them.
FAMILIES = {
	"shriek": (shriek, ["shriek_%d" % k for k in range(4)], 3, -12.0),
	"screech": (screech, ["screech"], 3, -11.0),
	"growl": (growl, ["growl_%d" % k for k in range(3)], 3, -10.5),
	"roar": (roar, ["roar"], 4, -9.5),
	"troll": (troll, ["troll"], 4, -13.5),
	"howl": (howl, ["howl"], 3, -9.0),
	"death_shriek": (death_shriek, ["death_shriek"], 4, -11.0),
	"pain_beast": (pain_beast, ["pain_beast"], 4, -14.0),
	"pain_brute": (pain_brute, ["pain_brute"], 4, -13.0),
	"pain_human": (pain_human, ["pain_human"], 4, -18.0),
	"unlit_death": (unlit_death, ["unlit_death"], 4, -14.0),
	"hollow_death": (hollow_death, ["hollow_death"], 3, -13.0),
}


# ================================================================= the far forms and the sea's things (2026-12-26)
# Each of these had borrowed its base form's voice (a Nykur shrieked like an Ash Stalker, the Grey Wyrm only
# hissed as it died). Now each has its own, made to frighten: scripts/enemy.gd VOICE says which plays when.

def bubbles(d, rate, lo=300, hi=1400):
	"""Water: bubbles rising at random, rate per second."""
	n = N(d)
	out = np.zeros(n)
	for _ in range(K.rng.poisson(rate * d)):
		b = K.bubble(K.rng.uniform(0.02, 0.08), K.rng.uniform(lo, hi), rise=K.rng.uniform(0.5, 1.5), decay=K.rng.uniform(30, 80))
		at = int(K.rng.integers(0, max(1, n - len(b))))
		out[at:at + len(b)] += b * K.rng.uniform(0.2, 1.0)
	return out


def cracks(d, count, lo=1200, hi=5000, dry=0.004):
	"""Joints and knuckles: dry snaps with a bony ring, unevenly spaced (it feels its way)."""
	n = N(d)
	out = np.zeros(n)
	t = 0.02
	for _ in range(count):
		m = N(0.05)
		u = np.arange(m) / SR
		f = K.rng.uniform(lo, hi)
		snap = filt(noise(m), lambda fr: peak(fr, f, f * 0.4) + 0.3) * np.exp(-u / dry)
		bone = K.modes(0.05, [(f * 0.31, 0.6, 0.04), (f * 0.57, 0.4, 0.03)])
		c = snap / (np.max(np.abs(snap)) + 1e-9) + 0.5 * bone / (np.max(np.abs(bone)) + 1e-9)
		i = N(t)
		if i + m >= n:
			break
		out[i:i + m] += c * K.rng.uniform(0.4, 1.0)
		t += K.rng.uniform(0.04, 0.22) if K.rng.random() < 0.7 else K.rng.uniform(0.005, 0.02)   # some in a quick double
	return out


def underwater(x, cut=1400):
	"""Heard through water: the highs gone, a slow waver in the pitch of it."""
	n = len(x)
	x = np.concatenate([x, np.zeros(N(0.1))])   # room for the waver to run late without cutting the end off
	w = K.wobble(n, 0.7, 0.004)
	pos = np.clip(np.cumsum(w), 0, len(x) - 1)
	return straight(lambda y: lp(y, cut, order=4), np.interp(pos, np.arange(len(x)), x))


def gaunt_click(i):
	"""The Gaunt feeling its way on its knuckles: dry cracks one limb at a time, and its thin wheeze."""
	g = jitter_take(i + 500)
	d = g.uniform(1.1, 1.5)
	c = cracks(d, int(g.integers(6, 10)))
	n = len(c)
	wz = bp(noise(n), 1500, 5000) * (0.5 + 0.5 * np.sin(2 * np.pi * g.uniform(1.2, 2.0) * np.arange(n) / SR)) ** 3
	x = mix((c, 1.0, 0), (wz, 0.12, 0))
	return finish(x, 0.5, 0.15, drive=1.3, lo=300)


def gaunt_rise(i):
	"""The Gaunt standing up out of the ash: its joints crack open, and it draws in a scream (a scream played
	backwards, swelling to its height and stopping dead)."""
	g = jitter_take(i + 520)
	v = cut(*pick(F_LONG + M_SHORT, i, 1))
	v = upto(v, g.uniform(0.9, 1.2))[::-1].copy()
	v = bend(fade(v, 0.15, 0.004), [(0, 0.85), (1, 1.0)])
	n = len(v)
	c = cracks(0.5, 5, 800, 3000, 0.003)
	x = mix((c, 0.7, 0), (v, 1.0, 0.25))
	x = ring(x, g.uniform(50, 80), 0.3)
	return finish(x, 0.9, 0.2, drive=2.2, lo=150)


def gaunt_shriek(i):
	"""The Gaunt at its full height, raking down: a thin, rasping shriek through a throat too long."""
	g = jitter_take(i + 540)
	v = cut(*pick(F_SHORT + F_LONG, i, 2))
	v = upto(v, g.uniform(0.55, 0.8))
	sp = g.uniform(1.25, 1.4)
	v = bend(v, [(0, sp * 1.1), (0.3, sp), (1, sp * 0.7)])
	dly = int(SR / g.uniform(180, 260))
	y = v.copy()
	y[dly:] += 0.7 * v[:-dly]   # a hollow pipe of a throat
	x = ring(y, g.uniform(130, 170), 0.45)
	return finish(x * env_shape(len(x), 0.004, 0.2), 0.6, 0.15, drive=3.5, lo=350)


def gaunt_death(i):
	"""The Gaunt falling: a breath drawn backwards, then the long body folding, joint by joint."""
	g = jitter_take(i + 560)
	v = cut(*pick(M_SHORT + F_LONG, i, 1))
	v = upto(v, g.uniform(0.6, 0.8))[::-1].copy()
	v = bend(fade(v, 0.1, 0.01), [(0, 1.1), (1, 0.75)])
	c = cracks(0.9, 9, 600, 2500, 0.005)
	x = mix((v, 1.0, 0), (c, 0.8, len(v) / SR * 0.85))
	return finish(x, 0.9, 0.2, drive=2.0, lo=150)


def draugr_moan(i):
	"""The Draugr, a dead man of the north who would not lie in his mound: a moan from far down in a cold chest,
	a throat-singer's whistle riding over it, in the room of a barrow."""
	g = jitter_take(i + 600)
	v = cut(*pick(M_LONG, i, 1), r=0.2)
	v = upto(v, g.uniform(0.6, 0.75))
	sp = g.uniform(0.3, 0.36)
	v = bend(v, [(0, sp * 0.95), (0.5, sp), (1, sp * 0.85)])
	d = len(v) / SR
	f0a = g.uniform(32, 40)
	th = throat(d, f0a, f0a * 0.85, [(0, "o"), (0.5, "u"), (1, "o")], scale=0.48, rough=0.9, tilt=-7)
	# the overtone: one narrow band of the buzz, wandering slowly (a dead man's throat-singing)
	src = K.glottal(np.full(len(v), f0a) * K.wobble(len(v), 3, 0.02), rough=0.3, breath=0.05)
	fc = [(0, g.uniform(700, 900)), (d * 0.5, g.uniform(1100, 1400)), (d, g.uniform(800, 1000))]
	whistle = K.stft_filt(src, lambda t, f: peak(f, track(fc, t), 40))
	x = mix((v, 1.0, 0), (th, 0.8, 0), (whistle, 0.25, 0))
	x = x * env_shape(len(x), 0.25, 0.6)
	return finish(x, 2.4, 0.3, drive=1.8, lo=28, hi=4000, size=0.7, w=0.35)


def draugr_death(i):
	"""The Draugr going back into the ground: the moan let all the way down, and his bones settling."""
	g = jitter_take(i + 620)
	v = cut(*pick(M_LONG, i, 2), r=0.2)
	v = upto(v, g.uniform(0.7, 0.9))
	v = bend(v, [(0, 0.34), (0.6, 0.3), (1, 0.2)])
	d = len(v) / SR
	th = throat(d, 36, 22, [(0, "o"), (1, "m")], scale=0.45, rough=0.95, tilt=-8)
	rat = K.crackle(N(0.8), 40, 0.002, 400, 3000)
	x = mix((v, 1.0, 0), (th, 0.9, 0), (rat, 0.3, d * 0.7))
	x = x * env_shape(len(x), 0.05, 1.0)
	return finish(x, 2.6, 0.32, drive=1.8, lo=25, hi=3500, size=0.7, w=0.35)


def nykur_scream(i):
	"""The Nykur, the grey horse with backward hooves: a horse's scream with a woman's in it, ringing wrong,
	and water in its throat."""
	g = jitter_take(i + 640)
	hz = cut(*pick(HORSE_HI, i))
	hz = upto(hz, g.uniform(1.0, 1.3))
	hz = bend(hz, [(0, 0.82), (0.5, 0.88), (1, 0.7)])
	v = cut(*pick(F_LONG, i, 1))
	v = bend(upto(v, len(hz) / SR * 0.9), [(0, 0.95), (1, 0.8)])
	wet = bubbles(len(hz) / SR, 25, 200, 900)
	x = mix((hz, 1.0, 0), (v, 0.55, 0.04), (wet, 0.2, 0))
	x = ring(x, g.uniform(45, 70), 0.3)
	return finish(x * env_shape(len(x), 0.01, 0.3), 1.0, 0.2, drive=2.4, lo=120)


def nykur_snort(i):
	"""The Nykur by the water: a wet snort, a low nicker, and the bubbling of something long drowned."""
	g = jitter_take(i + 660)
	sn = cut(HO + "Horse Snort 1.wav", 0.0, 0.52)
	sn = bend(sn, [(0, g.uniform(0.7, 0.85)), (1, 0.7)])
	d = len(sn) / SR + 0.3
	th = throat(d, g.uniform(70, 90), 55, [(0, "o"), (1, "u")], scale=0.6, rough=0.8)
	wet = bubbles(d, 45, 150, 700)
	x = mix((sn, 1.0, 0), (th, 0.35, 0.15), (wet, 0.45, 0.05))
	return finish(x * env_shape(len(x), 0.005, 0.25), 0.7, 0.15, drive=2.0, lo=60, hi=6000)


def nykur_death(i):
	"""The Nykur falling: its scream drowning as it goes down."""
	g = jitter_take(i + 680)
	hz = cut(*pick(HORSE_HI, i, 1))
	hz = upto(hz, g.uniform(1.0, 1.25))
	hz = bend(hz, [(0, 0.8), (0.4, 0.75), (1, 0.42)])
	n = len(hz)
	k = np.linspace(0, 1, n)
	drown = lp(hz, 5000) * (1 - k) + underwater(hz, 900)[:n] * k
	wet = bubbles(n / SR + 0.4, 50, 120, 600)
	x = mix((drown, 1.0, 0), (wet, 0.5, n / SR * 0.5))
	return finish(x * env_shape(len(x), 0.01, 0.5), 1.0, 0.2, drive=2.0, lo=80)


def kulshedra_roar(i):
	"""The Kulshedra, the she-dragon of the south: a woman's scream dropped into a dragon's chest, fire
	crackling in her throat, a roar that fills a valley."""
	g = jitter_take(i + 700)
	v = cut(*pick(F_LONG, i), r=0.15)
	v = upto(v, g.uniform(1.0, 1.3))
	sp = g.uniform(0.5, 0.58)
	v = bend(v, [(0, sp * 0.85), (0.2, sp * 1.05), (0.8, sp), (1, sp * 0.8)])
	m = cut(*pick(M_LONG, i, 1), r=0.15)
	m = bend(upto(m, len(v) / SR * 0.5), [(0, 0.48), (1, 0.42)])
	d = len(v) / SR
	th = throat(d, g.uniform(42, 52), 34, [(0, "a"), (0.4, "o"), (1, "a")], scale=0.5, rough=0.85)
	fire = K.crackle(len(v), 90, 0.001, 900, 7000) + 0.4 * lp(noise(len(v)), 600)
	x = mix((v, 1.0, 0), (m, 0.6, 0), (th, 0.6, 0), (fire, 0.25, 0))
	x = filt(x, lambda f: 1 + 1.0 * peak(f, 110, 110) + 0.4 * peak(f, 2200, 1200))
	return finish(x * env_shape(len(x), 0.08, 0.5), 1.8, 0.25, drive=2.6, lo=30, hi=7500, size=0.9, w=0.4)


def kulshedra_hiss(i):
	"""The Kulshedra gathering her fire: a long breath drawn in through the teeth, embers waking in it."""
	g = jitter_take(i + 720)
	d = g.uniform(0.65, 0.8)
	n = N(d)
	t = np.arange(n) / SR
	swell = (t / d) ** 2
	air = K.stft_filt(noise(n), lambda tt, f: peak(f, 1500 + 3500 * tt / d, 1800) + 0.1)
	fire = K.crackle(n, 60 + 200 * g.random(), 0.0008, 1200, 8000) * swell
	th = throat(d, 30, 40, [(0, "u"), (1, "a")], scale=0.5, rough=0.9)
	x = mix((air * swell, 1.0, 0), (fire, 0.5, 0), (th * swell, 0.3, 0))
	return finish(fade(x, 0.02, 0.03), 0.6, 0.15, drive=1.6, lo=60)


def kulshedra_death(i):
	"""The Kulshedra falling: her roar breaking down into a groan, the fire going out of it."""
	g = jitter_take(i + 740)
	v = cut(*pick(F_LONG, i, 2), r=0.2)
	v = upto(v, g.uniform(1.1, 1.4))
	v = bend(v, [(0, 0.55), (0.3, 0.52), (1, 0.3)])
	n = len(v)
	th = throat(n / SR, 45, 25, [(0, "a"), (1, "u")], scale=0.5, rough=0.9)
	fire = K.crackle(n, 80, 0.001, 900, 6000) * np.linspace(1, 0, n) ** 2
	x = mix((v, 1.0, 0), (th, 0.7, 0), (fire, 0.3, 0))
	return finish(x * env_shape(len(x), 0.05, 0.8), 2.0, 0.28, drive=2.2, lo=30, hi=6000, size=0.9, w=0.4)


def sack_slosh(i):
	"""The Ember Sack (bible: "It sloshes"): poisoned oil heaving in a skin bag, and something bubbling in it."""
	g = jitter_take(i + 760)
	d = g.uniform(0.7, 1.0)
	n = N(d)
	t = np.arange(n) / SR
	heave = np.clip(np.sin(np.pi * t / d * g.uniform(1.5, 2.5)), 0, 1) ** 2
	slop = lp(noise(n), 700) * heave
	wet = bubbles(d, 60, 120, 500)
	x = mix((slop, 1.0, 0), (wet, 0.7, 0))
	return finish(x, 0.4, 0.12, drive=1.5, lo=60, hi=3000)


def sack_moan(i):
	"""Inside the Ember Sack, the oil-taster it was: a moan muffled by the skin and the oil, choking on bubbles."""
	g = jitter_take(i + 780)
	v = cut(*pick(M_SHORT + M_LONG, i, 2), r=0.15)
	v = upto(v, g.uniform(0.7, 1.0))
	v = bend(v, [(0, 0.82), (1, 0.7)])
	n = len(v)
	choke = 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * g.uniform(5, 8) * np.arange(n) / SR))
	v = lp(v, 650, order=4) * choke
	wet = bubbles(n / SR, 40, 150, 500)
	x = mix((v, 1.0, 0), (wet, 0.4, 0))
	return finish(x * env_shape(n, 0.06, 0.4), 0.5, 0.12, drive=1.6, lo=70, hi=2500)


def eel_hiss(i):
	"""The Weed Eel coming up under a swimmer: a wet hiss through kelp, little clicks of its jaw."""
	g = jitter_take(i + 800)
	d = g.uniform(0.7, 0.9)
	n = N(d)
	h = bp(noise(n), 2000, 7000) * env_shape(n, 0.03, 0.4)
	c = cracks(d, 6, 2500, 6000, 0.002)
	wet = bubbles(d, 35, 300, 1200)
	x = mix((h, 1.0, 0), (c, 0.4, 0), (wet, 0.5, 0))
	return finish(x, 0.4, 0.12, drive=1.8, lo=200)


def _drowned_crowd(g, i, d, fall):
	"""Five drowned voices moaning together under the water; fall is how far their pitch sinks over the take."""
	parts = []
	for k in range(5):
		v = cut(*pick(M_LONG + F_LONG, i + k, k), r=0.3)
		sp = g.uniform(0.42, 0.62)
		v = upto(bend(v, [(0, sp), (0.5, sp * 1.03 * (1 - fall * 0.5)), (1, sp * 0.85 * (1 - fall))]), d * g.uniform(0.7, 1.0), 0.5)
		v = v * env_shape(len(v), g.uniform(0.3, 0.8), 0.6)
		parts.append((v, g.uniform(0.5, 1.0), g.uniform(0, 0.5)))
	return underwater(mix(*parts), 1300)


def wyrm_chorus(i):
	"""The Grey Wyrm rising beside a boat: the many drowned it was made of, moaning together under the water
	(bible: it is a crowd, never said outright; so this is heard, not told)."""
	g = jitter_take(i + 820)
	d = g.uniform(2.0, 2.5)
	x = _drowned_crowd(g, i, d, 0.0)
	x = mix((x, 1.0, 0), (bubbles(d + 0.5, 20, 100, 400), 0.2, 0))
	return finish(x, 2.2, 0.35, drive=1.5, lo=40, hi=2500, size=1.0, w=0.5)


def wyrm_death(i):
	"""The Grey Wyrm going down: the crowd's moan sinking, and the sea closing over it."""
	g = jitter_take(i + 840)
	d = g.uniform(2.0, 2.4)
	x = _drowned_crowd(g, i + 2, d, 0.4)
	x = mix((x, 1.0, 0), (bubbles(d, 70, 80, 400), 0.6, d * 0.4))
	return finish(x * env_shape(len(x), 0.02, 1.0), 2.2, 0.3, drive=1.3, lo=40, hi=2500, size=1.0, w=0.5)


def lampeater_bellow(i):
	"""The Lamp-Eater, a huge pale thing rising under a lit boat: a bellow so low it is felt in the hull, a
	throat the size of a house, in the dark of the open sea."""
	g = jitter_take(i + 860)
	v = cut(*pick(M_LONG, i, 1), r=0.3)
	v = upto(v, g.uniform(0.75, 0.95))
	sp = g.uniform(0.22, 0.27)
	v = bend(v, [(0, sp * 0.9), (0.3, sp), (1, sp * 0.8)])
	d = len(v) / SR
	th = throat(d, g.uniform(24, 30), 18, [(0, "o"), (0.5, "a"), (1, "u")], scale=0.35, rough=0.9, tilt=-9)
	n = len(v)
	sub = K.sine(np.linspace(g.uniform(38, 44), 28, n)) * env_shape(n, 0.4, 1.0)
	x = mix((v, 1.0, 0), (th, 0.9, 0), (sub, 0.6, 0))
	x = underwater(x, 900)
	x = x * env_shape(len(x), 0.3, 1.0)
	return finish(x, 3.5, 0.35, drive=2.0, lo=20, hi=1800, size=1.0, w=0.4)


def bellwound_toll(i):
	"""The Bell-Wound: the drowned great bell struck under the water, and the fen-folk it called, screaming in
	the sound of it as it rings."""
	g = jitter_take(i + 880)
	f0 = g.uniform(88, 110)
	bell = K.metal(f0, 4.0, ratios=(0.5, 1, 1.19, 1.5, 2.0, 2.5, 3.0), decay=3.5, bright=0.75, spread=0.003)
	bell = underwater(bell, 1800)
	parts = [(bell, 1.0, 0)]
	for k in range(3):
		v = cut(*pick(F_LONG + M_LONG, i + k, k + 1), r=0.3)
		v = upto(bend(v, [(0, 0.7), (1, 0.55)]), g.uniform(1.6, 2.4), 0.6)
		v = underwater(v * env_shape(len(v), g.uniform(0.5, 1.0), 0.8), 1500)
		parts.append((v, g.uniform(0.25, 0.4), g.uniform(0.3, 0.9)))
	x = mix(*parts)
	return finish(x, 3.5, 0.35, drive=1.4, lo=40, hi=4000, size=1.0, w=0.5)


def bellwound_death(i):
	"""The Bell-Wound falling: the bell cracks, its voices break off, and the deep takes the rest."""
	g = jitter_take(i + 900)
	f0 = g.uniform(80, 95)
	bell = K.metal(f0, 3.0, ratios=(0.5, 1, 1.13, 1.43, 2.11, 2.73), decay=1.6, bright=0.8, spread=0.012)   # cracked: wrong partials, beating
	v = cut(*pick(F_LONG, i, 2), r=0.2)
	v = upto(bend(v, [(0, 0.6), (1, 0.3)]), 2.0, 0.8)
	wet = bubbles(3.0, 50, 70, 350)
	x = mix((underwater(bell, 2000), 1.0, 0), (underwater(v, 1300), 0.5, 0.1), (wet, 0.4, 0.6))
	return finish(x * env_shape(len(x), 0.005, 1.5), 3.5, 0.35, drive=1.5, lo=35, hi=3500, size=1.0, w=0.5)


FAMILIES.update({
	"gaunt_click": (gaunt_click, ["gaunt_click"], 3, -17.0),
	"gaunt_rise": (gaunt_rise, ["gaunt_rise"], 3, -10.0),
	"gaunt_shriek": (gaunt_shriek, ["gaunt_shriek"], 4, -11.0),
	"gaunt_death": (gaunt_death, ["gaunt_death"], 3, -12.0),
	"draugr_moan": (draugr_moan, ["draugr_moan"], 4, -11.5),
	"draugr_death": (draugr_death, ["draugr_death"], 3, -11.0),
	"nykur_scream": (nykur_scream, ["nykur_scream"], 4, -10.5),
	"nykur_snort": (nykur_snort, ["nykur_snort"], 3, -13.0),
	"nykur_death": (nykur_death, ["nykur_death"], 3, -11.0),
	"kulshedra_roar": (kulshedra_roar, ["kulshedra_roar"], 4, -8.5),
	"kulshedra_hiss": (kulshedra_hiss, ["kulshedra_hiss"], 3, -12.0),
	"kulshedra_death": (kulshedra_death, ["kulshedra_death"], 3, -9.5),
	"sack_slosh": (sack_slosh, ["sack_slosh"], 4, -16.0),
	"sack_moan": (sack_moan, ["sack_moan"], 3, -14.0),
	"eel_hiss": (eel_hiss, ["eel_hiss"], 3, -13.0),
	"wyrm_chorus": (wyrm_chorus, ["wyrm_chorus"], 3, -10.0),
	"wyrm_death": (wyrm_death, ["wyrm_death"], 3, -10.0),
	"lampeater_bellow": (lampeater_bellow, ["lampeater_bellow"], 3, -8.0),
	"bellwound_toll": (bellwound_toll, ["bellwound_toll"], 3, -8.0),
	"bellwound_death": (bellwound_death, ["bellwound_death"], 2, -8.0),
})


# ================================================================= the armoured forms (0.52)
# Each is a common form's body under something it carries or wears, so each gets the sound of that thing (an iron
# wagon-bed, a crust of salt, boiled horn, a gravestone, a warden's plate and a roll call, a furnace shovel) over a
# throat of its own.

def iron_creak(d, f0, g):
	"""Old iron flexing: a slow, rough grind through a few rusted partials, swelling and letting go."""
	n = N(d)
	t = np.arange(n) / SR
	stick = (0.5 + 0.5 * np.sin(2 * np.pi * g.uniform(9, 15) * t + 3 * np.sin(2 * np.pi * 0.7 * t))) ** 6
	src = bp(noise(n), f0 * 0.8, f0 * 6) * stick
	body = K.modes(d, [(f0, 0.5, d * 0.5), (f0 * 2.31, 0.35, d * 0.35), (f0 * 3.9, 0.2, d * 0.2)])
	return mix((src, 1.0, 0), (body[:n] * 0.6, 0.6, 0)) * env_shape(n, d * 0.3, d * 0.3)


def wagonback_cry(i):
	"""The Wagon-Back: a driver's groan under the iron bed it carries, the bed grinding as it heaves."""
	g = jitter_take(i + 900)
	v = cut(*pick(M_SHORT + M_LONG, i, 1), r=0.15)
	v = upto(v, g.uniform(0.6, 0.85))
	v = bend(v, [(0, 0.62), (0.6, 0.58), (1, 0.5)])
	n = len(v)
	cr = iron_creak(n / SR, g.uniform(180, 260), g)
	x = mix((lp(v, 2400), 1.0, 0), (cr, 0.55, 0))
	x = ring(x, g.uniform(60, 90), 0.2)
	return finish(x * env_shape(len(x), 0.04, 0.3), 0.7, 0.18, drive=2.2, lo=60, hi=6000)


def wagonback_idle(i):
	"""The Wagon-Back crawling: its wagon creaks and its chains knock as it goes, and its legs click under it."""
	g = jitter_take(i + 920)
	d = g.uniform(1.2, 1.7)
	cr = iron_creak(d, g.uniform(140, 220), g)
	ch = K.crackle(N(d), 9, 0.004, 900, 4000)
	c = cracks(d, int(g.integers(5, 9)), 1500, 4000)
	x = mix((cr, 1.0, 0), (ch, 0.35, 0), (c, 0.35, 0))
	return finish(x, 0.5, 0.15, drive=1.6, lo=80, hi=7000)


def salthauler_cry(i):
	"""The Salt-Crusted Hauler: a carter's strain, slowed under a load it cannot set down, the crust cracking off."""
	g = jitter_take(i + 940)
	v = cut(*pick(M_LONG, i, 2), r=0.2)
	v = upto(v, g.uniform(0.8, 1.0))
	v = bend(v, [(0, 0.42), (0.5, 0.46), (1, 0.36)])
	d = len(v) / SR
	th = throat(d, g.uniform(48, 58), 40, [(0, "a"), (0.6, "o"), (1, "u")], scale=0.6, rough=0.8, tilt=-6)
	c = cracks(d, int(g.integers(8, 13)), 2500, 7000, 0.002)
	x = mix((v, 1.0, 0), (th, 0.7, 0), (c, 0.5, d * 0.25))
	return finish(x * env_shape(len(x), 0.12, 0.4), 1.4, 0.24, drive=2.0, lo=35, hi=7000, size=0.6)


def salthauler_idle(i):
	"""The Salt-Crusted Hauler dragging its blocks: salt grinding on salt, and the crust ticking as it shifts."""
	g = jitter_take(i + 960)
	d = g.uniform(1.4, 2.0)
	n = N(d)
	t = np.arange(n) / SR
	drag = bp(noise(n), 300, 2500) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * g.uniform(0.8, 1.2) * t)) ** 2)
	tick = cracks(d, int(g.integers(6, 11)), 3000, 8000, 0.0015)
	x = mix((drag, 1.0, 0), (tick, 0.5, 0))
	return finish(x, 0.6, 0.15, drive=1.4, lo=120, hi=8000)


def scalded_cry(i):
	"""The Scalded Penitent: a voice the Lesser Silence took, forced out through a boiled throat; steam behind it."""
	g = jitter_take(i + 980)
	v = cut(*pick(F_SHORT + M_SHORT, i, 1), r=0.12)
	v = upto(v, g.uniform(0.55, 0.8))
	v = bend(v, [(0, 0.9), (0.4, 0.8), (1, 0.7)])
	n = len(v)
	v = bp(v, 500, 3500) * (0.6 + 0.4 * noise(n).clip(-1, 1) ** 2)   # a voice with no voice in it: a rasp
	steam = bp(noise(n), 3000, 11000) * env_shape(n, 0.02, 0.5)
	x = mix((v, 1.0, 0), (steam, 0.6, 0))
	return finish(x * env_shape(len(x), 0.01, 0.3), 0.9, 0.2, drive=2.4, lo=200, hi=11000)


def scalded_idle(i):
	"""The Scalded Penitent washing: water hissing off hot skin, its hands wringing, a small breath."""
	g = jitter_take(i + 1000)
	d = g.uniform(1.3, 1.8)
	n = N(d)
	t = np.arange(n) / SR
	hiss = bp(noise(n), 2500, 10000) * (0.3 + 0.7 * (0.5 + 0.5 * np.sin(2 * np.pi * g.uniform(0.6, 1.0) * t)) ** 3)
	wet = bubbles(d, 25, 400, 1600)
	x = mix((hiss, 1.0, 0), (wet, 0.5, 0))
	return finish(x, 0.5, 0.15, drive=1.3, lo=300, hi=12000)


def stonecarrier_cry(i):
	"""The Stone-Carrier: a fen voice, low and patient, sounding from behind the stone it holds up."""
	g = jitter_take(i + 1020)
	v = cut(*pick(M_LONG + M_SHORT, i, 2), r=0.2)
	v = upto(v, g.uniform(0.8, 1.1))
	v = bend(v, [(0, 0.5), (1, 0.42)])
	n = len(v)
	v = lp(v, 900, order=4)   # behind the stone
	knock = K.modes(0.4, [(g.uniform(90, 130), 0.8, 0.15), (g.uniform(260, 340), 0.4, 0.08)])
	x = mix((v, 1.0, 0), (knock, 0.6, 0), (bubbles(n / SR, 10, 150, 500), 0.25, 0))
	return finish(x * env_shape(len(x), 0.1, 0.5), 1.3, 0.25, drive=1.7, lo=40, hi=4000, size=0.6)


def stonecarrier_idle(i):
	"""The Stone-Carrier setting its stone down facing uphill: stone grinding into wet ground, then a deep knock."""
	g = jitter_take(i + 1040)
	d = g.uniform(1.0, 1.4)
	n = N(d)
	grind = lp(bp(noise(n), 150, 1800), 1200) * env_shape(n, 0.2, 0.25)
	knock = K.modes(0.6, [(g.uniform(70, 100), 1.0, 0.25), (g.uniform(190, 240), 0.5, 0.12)])
	x = mix((grind, 0.8, 0), (knock, 1.0, d * 0.7), (bubbles(d, 20, 120, 400), 0.3, 0))
	return finish(x, 0.8, 0.2, drive=1.4, lo=40, hi=5000)


def sergeant_call(i):
	"""The Muster Sergeant calling the roll: a parade-ground bark from a skull of salt, flat and hollow in a helm,
	and the rattle of the bones in the plate after it."""
	g = jitter_take(i + 1060)
	v = cut(*pick(M_SHORT, i, 2), r=0.08)
	v = upto(v, g.uniform(0.35, 0.5))
	v = bend(v, [(0, 0.78), (1, 0.72)])
	dly = int(SR / g.uniform(320, 420))
	y = v.copy()
	y[dly:] += 0.65 * v[:-dly]   # inside the helm
	y = bp(y, 300, 3200)
	rat = K.crackle(N(0.5), 35, 0.0015, 1500, 6000)
	x = mix((y, 1.0, 0), (rat, 0.35, len(y) / SR * 0.9))
	return finish(x, 1.6, 0.28, drive=2.6, lo=150, hi=6000, size=0.7)


def sergeant_cry(i):
	"""The Muster Sergeant struck: plate ringing over a dry, clipped shout."""
	g = jitter_take(i + 1080)
	v = cut(*pick(M_SHORT, i, 1), r=0.06)
	v = upto(v, g.uniform(0.3, 0.45))
	v = bend(v, [(0, 0.7), (1, 0.6)])
	clang = K.metal(g.uniform(380, 520), 0.9, decay=0.6, bright=0.5)
	x = mix((bp(v, 300, 3000), 1.0, 0), (clang, 0.45, 0))
	return finish(x * env_shape(len(x), 0.005, 0.4), 1.0, 0.2, drive=2.4, lo=150, hi=7000)


def stoker_idle(i):
	"""The Unlit Stoker: a red-hot shovel dragged on stone, embers ticking off it, and its slow breath in the mask."""
	g = jitter_take(i + 1100)
	d = g.uniform(1.3, 1.8)
	n = N(d)
	scrape = bp(noise(n), 900, 5000) * env_shape(n, 0.15, 0.3) * (0.5 + 0.5 * K.wobble(n, 6, 0.6))
	emb = K.crackle(n, 30, 0.0008, 2000, 9000)
	t = np.arange(n) / SR
	breath = lp(noise(n), 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.6 * t)) ** 4
	x = mix((scrape, 1.0, 0), (emb, 0.5, 0), (breath, 0.35, 0))
	return finish(x, 0.5, 0.15, drive=1.5, lo=100, hi=10000)


FAMILIES.update({
	"wagonback_cry": (wagonback_cry, ["wagonback_cry"], 3, -11.0),
	"wagonback_idle": (wagonback_idle, ["wagonback_idle"], 3, -16.0),
	"salthauler_cry": (salthauler_cry, ["salthauler_cry"], 3, -10.5),
	"salthauler_idle": (salthauler_idle, ["salthauler_idle"], 3, -17.0),
	"scalded_cry": (scalded_cry, ["scalded_cry"], 3, -12.0),
	"scalded_idle": (scalded_idle, ["scalded_idle"], 3, -18.0),
	"stonecarrier_cry": (stonecarrier_cry, ["stonecarrier_cry"], 3, -11.5),
	"stonecarrier_idle": (stonecarrier_idle, ["stonecarrier_idle"], 3, -15.0),
	"sergeant_call": (sergeant_call, ["sergeant_call"], 4, -11.0),
	"sergeant_cry": (sergeant_cry, ["sergeant_cry"], 3, -12.0),
	"stoker_idle": (stoker_idle, ["stoker_idle"], 3, -17.0),
})

def main():
	only = set(sys.argv[2:])
	for fam, (fn, names, takes, level) in FAMILIES.items():
		if only and fam not in only:
			continue
		i = 0
		for name in names:
			for k in range(1, takes + 1):
				x = K.to_stereo(fn(i))
				i += 1
				pad = np.zeros((N(0.3), 2))
				x = K.trim(hp(np.concatenate([pad, x, pad]), 25)[N(0.3):], -55)
				for _ in range(3):
					x = K.match(x, level)
					if K.loudness(x) > level - 0.4:
						break
				K.save(OUT, "%s_%d" % (name, k), x, ogg=True)
				print(f"{name}_{k:<3d} {len(x) / SR:5.2f}s  {K.loudness(x):6.1f} dB  peak {20 * np.log10(np.max(np.abs(x)) + 1e-9):5.1f}")
		# takes past the new count, left from an older pass, would still be played
		for name in names:
			k = takes + 1
			while os.path.exists(os.path.join(OUT, "%s_%d.ogg" % (name, k))):
				os.remove(os.path.join(OUT, "%s_%d.ogg" % (name, k)))
				if os.path.exists(os.path.join(OUT, "%s_%d.ogg.import" % (name, k))):
					os.remove(os.path.join(OUT, "%s_%d.ogg.import" % (name, k)))
				k += 1


if __name__ == "__main__":
	main()
