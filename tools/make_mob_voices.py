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
	x = lp(hp(x, lo), hi)
	# the dry voice a touch apart in the two ears (w), the room's own tails apart in both
	dry = K.width(x, w)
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
