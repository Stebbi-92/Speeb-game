#!/usr/bin/env python3
"""The AH-64D, its M230 cannon and its Hellfire, made from physics (docs/gunshot_acoustics.md, "Code-made
helicopter"). Three layers, each a loop with whole turns in it, that the game and the previews mix by where the
listener is:

  slap  the main rotor: four blades, 289 turns a minute (4.86 Hz by MIL-STD-810F), 14.6 m across, tips at 221 m/s.
        Each blade that passes pushes the air (a slow pulse, 19 Hz and its harmonics) and cuts the vortices the
        others left (the slap, a millisecond long). Loudest ahead and below.
  tail  the tail rotor: 23.6 turns a second, four blades set 55 and 125 degrees apart. That spacing decides which
        harmonics it has: strong at 142, 189, 283, 330 and 472 Hz, weak between, which is where a recorded AH-64A
        had its peaks (153, 204, 306, 357 and 510 Hz, coming on 8 % high: Vibrationdata, April 2003). The Apache's
        buzz. Loudest to the sides.
  wash  the blades' hiss, beating with them, the thrown air, the engines' rush and a thin turbine tone.

Levels: 98 dBA at 100 ft, 92 at 200, 83 at 500, 77 at 1000, 70 at 2000 (US Army CHPPM, 2009).

The cannon fires 625 rounds a minute, one each 96 ms, at 805 m/s: each muzzle blast by the charge's size from the
rifles' (gunsynth), its shell's crack where it passes, its 21.5 g burst where it lands (blastsynth "he30").
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blastsynth as B  # noqa: E402
import gunsynth as G  # noqa: E402

SR, C = G.SR, G.C
MAIN_HZ, TAIL_HZ = 4.86, 23.6
REVS = 24                      # main rotor turns in a loop
N = int(round(REVS / MAIN_HZ * SR))
TAIL_REVS = int(round(TAIL_HZ * N / SR))
REF_M = 30.5
LAYERS = {
	# dBA at REF_M (all three together 97, and 98 with what its directions add), the air's extra loss in dB per km beyond spreading
	"slap": {"dba": 92.5, "air": 1.5},
	"tail": {"dba": 92.5, "air": 3.0},
	"wash": {"dba": 91.5, "air": 9.0},
}


def a_weight(f):
	f2 = np.maximum(f, 1.0) ** 2
	return 1.2589 * 12194.0 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2))


def dba(x):
	"""A-weighted level of a loop or stretch, dB (RMS, pascals)."""
	X = np.fft.rfft(x) * a_weight(np.fft.rfftfreq(len(x), 1 / SR))
	y = np.fft.irfft(X, len(x))
	return 20 * np.log10(np.sqrt(np.mean(y ** 2)) / 2e-5)


def circ(buf, x, at):
	"""Lays x into the loop from sample at, round its end."""
	i = np.arange(len(x)) + int(round(at))
	np.add.at(buf, i % len(buf), x)


def circ_noise(rng, lo, hi, n=N, slope=0.0):
	f = np.fft.rfftfreq(n, 1 / SR)
	g = 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** 4) / np.sqrt(1 + (f / hi) ** 4) * (np.maximum(f, 20) / 500.0) ** slope
	x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * g, n)
	return x / np.std(x)


def slow_wander(rng, hz, depth):
	x = circ_noise(rng, 0.05, hz)
	return 1 + depth * np.clip(x, -2, 2)


def doublet(width_s):
	"""An air pulse with no net push: up, then down (the slope of a bell curve)."""
	t = np.arange(-4 * width_s, 4 * width_s, 1 / SR)
	y = -t / width_s * np.exp(0.5 - 0.5 * (t / width_s) ** 2)
	return y


def loop(layer, seed=1):
	rng = np.random.default_rng(seed)
	y = np.zeros(N)
	if layer == "slap":
		blade = rng.uniform(0.86, 1.14, 4)     # no two blades track quite alike
		wander = slow_wander(rng, 1.2, 0.16)
		for k in range(REVS * 4):
			at = k * N / (REVS * 4)
			a = blade[k % 4] * wander[int(at)]
			circ(y, doublet(0.0046) * a * 0.45, at)                       # the push
			for j in range(3):                                           # the vortices cut, one after another
				circ(y, doublet(0.00042 * rng.uniform(0.8, 1.4)) * a * rng.uniform(0.25, 0.6) * (0.75 ** j), at + SR * (0.002 + 0.0031 * j + rng.uniform(0, 0.0006)))
			# the slap's rough edge
			m = int(SR * 0.03)
			e = np.exp(-np.arange(m) / (SR * 0.008)) * (1 - np.exp(-np.arange(m) / (SR * 0.001)))
			circ(y, G.lp(rng.standard_normal(m), 1800, 1)[:m] * e * 0.20 * a, at + SR * 0.001)
	elif layer == "tail":
		blade = rng.uniform(0.93, 1.07, 4)
		wander = slow_wander(rng, 2.0, 0.12)
		w = doublet(0.00055)
		for r in range(TAIL_REVS):
			for b, deg in enumerate((0.0, 55.0, 180.0, 235.0)):
				at = (r + deg / 360.0) * N / TAIL_REVS
				circ(y, w * blade[b] * wander[int(at) % N] * rng.uniform(0.94, 1.06), at)
	else:
		t = np.arange(N) / SR
		beat = np.zeros(N)
		for k in range(REVS * 4):
			m = int(SR * 0.045)
			circ(beat, np.hanning(m), k * N / (REVS * 4) - m / 2)
		hiss = circ_noise(rng, 350, 4200, slope=-0.4) * (0.45 + 0.8 * beat) * slow_wander(rng, 3.0, 0.1)
		air = circ_noise(rng, 45, 260) * 1.1 * slow_wander(rng, 1.5, 0.25)
		rush = circ_noise(rng, 200, 1500) * 0.5
		# the power turbine turns at 348 Hz (72.5 times the rotor); its blades and the gears' teeth far higher
		tones = sum(a * np.sin(2 * np.pi * round(f * N / SR) * t * SR / N + rng.uniform(0, 6)) for f, a in ((348, 0.10), (696, 0.06), (1330, 0.07), (2660, 0.05), (3990, 0.03)))
		y = hiss + air + rush + tones * slow_wander(rng, 4.0, 0.2)
	# (under some 50 Hz the ear hardly hears and speakers only strain: taken down, or it would use up all the room)
	f = np.fft.rfftfreq(N, 1 / SR)
	y = np.fft.irfft(np.fft.rfft(y) / np.sqrt(1 + (55.0 / np.maximum(f, 1e-3)) ** 6), N)
	return y * 10 ** ((LAYERS[layer]["dba"] - dba(y)) / 20)


def gain_db(layer, d, fwd, down):
	"""A layer at d metres against its loop at REF_M. fwd: how far toward its nose the listener is (1 ahead, -1
	behind); down: how far under it (1 straight below)."""
	g = -20 * np.log10(np.maximum(d, 3.0) / REF_M) - LAYERS[layer]["air"] * (d - REF_M) / 1000.0
	if layer == "slap":
		return g + 3.5 * fwd + 1.5 * down
	if layer == "tail":
		return g + 3.0 - 6.5 * np.abs(fwd) - 2.0 * np.maximum(down, 0)
	return g - 2.5 * fwd


# How steady sound sits beside the shots: on their scale (0 dBFS = 153 dB at the ear) a helicopter would be a
# whisper. A steady 98 dBA is put here, 10 dB or so over talk, and rises and falls by the same 0.85 as the shots
STEADY_DBFS = -25.0
STEADY_AT = 98.0


def steady_db(l_dba):
	return STEADY_DBFS + G_KEEP * (l_dba - STEADY_AT)


G_KEEP = 0.85


def fly(path, ear, dur, seed=1, nose=None):
	"""The helicopter along path(t) -> (n, 3) metres, y up, as an ear at a point hears it: late, shifted, each layer
	by its directions. nose(t): where its nose points (unit vectors), else along its way. Returns two ears, digital."""
	tm = np.arange(-6.0, dur + 0.01, 0.005)
	p = path(tm)
	v = np.gradient(p, 0.005, axis=0)
	nz = nose(tm) if nose else v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 0.1)
	to = np.asarray(ear, float) - p
	d = np.linalg.norm(to, axis=1)
	u = to / d[:, None]
	fwd = np.sum(u * nz, 1)
	down = -u[:, 1]
	arr = tm + d / C
	tt = np.arange(int(SR * dur)) / SR
	te = np.interp(tt, arr, tm)
	out = np.zeros(len(tt))
	lvl = np.zeros(len(tt))
	idx = np.arange(N)
	for name in LAYERS:
		lp_ = loop(name, seed)
		g = np.interp(te, tm, gain_db(name, d, fwd, down))
		s = np.interp((te * SR) % N, idx, lp_, period=N)
		L = LAYERS[name]["dba"] + g
		digital = steady_db(L) - LAYERS[name]["dba"]
		out += s / 2e-5 * 10 ** (digital / 20)
		lvl += 10 ** (L / 10)
	az = np.degrees(np.arctan2(-to[:, 0], np.maximum(-to[:, 2], 0) + 3.0))
	return B.pan_moving(out, np.interp(te, tm, az)), 10 * np.log10(np.max(lvl))


# ------------------------------------------------------------------ the M230

CANNON_1M = 169.0   # peak dB 1 m to its side: a rifle's 161 (7.62 x 54R), its charge some 14 times greater (W^(1/3)); an estimate
CANNON_FWD = 6.0    # dB louder ahead, as much quieter behind (as sim_shot has it)
RATE_S = 0.096


def muzzle_1m(seed, dur=0.6):
	rng = np.random.default_rng(seed)
	n = int(SR * dur)
	y = np.zeros(n)
	k = 14.0 ** (1 / 3)
	t0 = 0.004
	G.place(y, G.friedlander(0.00033 * k, 1.0), t0)
	G.place(y, G.friedlander(0.00033 * k * 1.6, 0.4), t0 + 0.0024)      # the afterburn
	G.place(y, G.lp(G.friedlander(0.0030, 0.30), 900), t0 + 0.0005)
	nj = int(SR * 0.07)
	t = np.arange(nj) / SR
	raw = rng.standard_normal(nj)
	jet = (G.hp(G.lp(raw, 1000), 130) + 0.4 * G.hp(G.lp(raw, 5500), 1000)) * np.exp(-t / 0.0065) * (1 - np.exp(-t / 0.0005))
	G.place(y, jet * 0.34 / np.max(np.abs(jet)), t0 + 0.0003)
	# the chain, the bolt and the case thrown clear: steel, small beside the blast
	for at, f in ((0.018, 900), (0.041, 1500), (0.063, 1150)):
		c = G.action_sound("carrier", rng)[:int(SR * 0.03)]
		G.place(y, G.lp(c, 6000) * 0.004 * f / 1000.0, at)
	return y * G.pa(CANNON_1M)


def cannon(r, seed=1, fwd=0.0, dur=None, place="open"):
	"""One round's muzzle blast r metres off (its height some 30 m, so little ground in the way)."""
	import impactsynth as I
	dur = dur or 1.6
	p = muzzle_1m(seed, dur) * 10 ** (CANNON_FWD * fwd / 20)
	y = I.carry(p, r, ground="grass", hs=min(30.0, max(2.0, r * 0.4)), hr=1.6, place=place, rng=np.random.default_rng(seed))
	y = y[int(r / C * SR) if r / C * SR < len(y) else 0:]
	st = G.spatial(y, 0.0, np.random.default_rng(seed + 5), direct_ms=6.0)
	return st, float(G.spl(st))


# ------------------------------------------------------------------ the Hellfire

HF_ACC = 180.0      # m/s2: 47 kg to Mach 1.3 in some 2.5 s (the burn time is an estimate)
HF_1M = 10 * np.log10(B.JET_EFF * 0.5 * 47.0 * HF_ACC * 2200.0 / 1e-12) - 11.0


def hellfire(dist, ear, seed=1, dur=3.0):
	"""The motor from its rail to dist metres on, for an ear at (x, y) (x down its path, y off it, both metres)."""
	rng = np.random.default_rng(seed)
	T = np.sqrt(2 * dist / HF_ACC)
	t = np.arange(0, T, 0.001)
	x = 0.5 * HF_ACC * t ** 2
	v = HF_ACC * t
	d = np.hypot(ear[0] - x, ear[1]) + 0.3
	arr = t + d / C
	cosb = (ear[0] - x) / d
	n = int(SR * dur)
	tt = np.arange(n) / SR
	y = np.zeros(n)
	jet = B.jet_noise(int(SR * (T + 0.2)), rng, f_pk=520.0)
	ok = np.maximum.accumulate(arr) == arr
	te = np.interp(tt, arr[ok], t[ok], left=-1, right=-1)
	on = te >= 0
	A = G.pa(HF_1M) * 10 ** (B.motor_dir(np.interp(te, t, cosb)) / 20) / np.interp(te, t, d) * np.clip(te / 0.01, 0, 1)
	y = np.where(on, B.fine_interp(te * SR, jet) * A, 0.0)
	G.place(y, G.friedlander(0.003, G.pa(166.0) / d[0]), d[0] / C)
	return y, T


if __name__ == "__main__":
	x = loop("tail")
	X = np.abs(np.fft.rfft(x))
	f = np.fft.rfftfreq(len(x), 1 / SR)
	pk = [f[i] for i in np.argsort(X)[::-1][:60]]
	print("tail rotor's strongest:", sorted({int(round(p)) for p in pk[:14]}))
	print("Hellfire motor at 1 m: %.0f dB RMS" % HF_1M)
	for d in (30.5, 61, 152, 305, 610, 1524):
		print("%5.0f m: %.1f dBA" % (d, 10 * np.log10(sum(10 ** ((LAYERS[k]["dba"] + gain_db(k, d, 0.0, 0.4)) / 10) for k in LAYERS))))
