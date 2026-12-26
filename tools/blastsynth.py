#!/usr/bin/env python3
"""Explosions and the RPG-7, made from physics (docs/gunshot_acoustics.md, "Code-made blasts"). Pascals in, pascals
out, heard through gunsynth's air, ground, rooms and ear.

A blast: the peak and length of the shock by the scaled distance Z = r / W^(1/3) (Kinney and Graham's fits for TNT
in free air, W taken 1.8 times for a burst on the ground, and half of it for a charge that must break a steel case:
Fisher's share for a grenade's metal). A grenade's 180 g of Composition B gives 164 dB at 15 m by it; the US Army
measured 164 dB for the M26 at 50 ft (National Academies, Noise and Military Service, table 3-1).
Over the shock: the fireball's turbulence, the fragments going by (they outrun the shock at first), the earth thrown
and falling back.

The RPG-7: the booster fires the grenade out at 117 m/s and empties itself backwards (the bang at the shoulder); the
motor lights 11 m out, takes it to 295 m/s in half a second and is a jet: its power is a share of thrust times
exhaust speed, its pitch the nozzle's Strouhal number, loudest some 40 degrees off its tail; then it coasts, a hiss.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gunsynth as G  # noqa: E402
import impactsynth as I  # noqa: E402

SR, C = G.SR, G.C

# kg of TNT heard; radius of the crater's throw is by I.pulse_volume
CHARGES = {
	"frag":   {"name": "Frag grenade (M67: 180 g Composition B)", "tnt": 0.18 * 1.35, "case": 0.55, "frags": 34},
	# (no figure found for the PG-7V's filling; the OG-7V has 210 g and the PG-7VL 730 g: taken between)
	"rocket": {"name": "RPG-7 warhead (some 400 g, taken between the OG-7V's 210 and PG-7VL's 730)", "tnt": 0.40 * 1.5, "case": 0.75, "frags": 14},
	# (the M789: 21.5 g; its case is thick for its charge. The Hellfire's 9 kg warhead: filling not found, estimated)
	"he30":   {"name": "30 mm M789 shell (21.5 g)", "tnt": 0.0215 * 1.6, "case": 0.5, "frags": 10},
	"hellfire": {"name": "Hellfire warhead (9 kg, some 4 kg of it explosive)", "tnt": 4.0, "case": 0.6, "frags": 34},
}
GROUND_K = 1.8
ROLL = 0.16          # the land's low roll against the shock, far off
LOUDEST = 6.0        # dB over full scale the ear stage lets a blast reach (the limiter does the rest)

GRIT_LIFT = 22.0    # dB the falling grit is raised, to be heard in a clip whose bang is 180 dB
LAUNCH_DB = 180.0   # at the gunner's ear: an estimate (the M72's gunner gets 182 dB, table 3-1; none found for the RPG-7)
V_OUT, V_MAX = 117.0, 295.0
LIGHT_M, BURN_S = 11.0, 0.5
MASS_KG, U_EXH = 2.2, 2000.0
JET_EFF = 0.004     # of the jet's power that is sound


def kg_eff(c):
	return c["tnt"] * c["case"] * GROUND_K


def shock(W, r):
	"""Peak (Pa) and positive phase (s) of the shock r metres from W kg of TNT in free air (Kinney-Graham)."""
	w3 = W ** (1 / 3)
	Z = max(r / w3, 0.15)
	p = 101325.0 * 808 * (1 + (Z / 4.5) ** 2) / np.sqrt((1 + (Z / 0.048) ** 2) * (1 + (Z / 0.32) ** 2) * (1 + (Z / 1.35) ** 2))
	t = 980 * (1 + (Z / 0.54) ** 10) / ((1 + (Z / 0.02) ** 3) * (1 + (Z / 0.74) ** 6) * np.sqrt(1 + (Z / 6.9) ** 2)) * w3 / 1000
	# past Z = 40 a weak shock only lengthens slowly (as the root of a logarithm)
	if Z > 40:
		_, t40 = shock(W, 40 * w3)
		t = t40 * np.sqrt(1 + 0.35 * np.log(Z / 40))
	return p, t


def blast_1m(kind, r, seed=1, dur=3.0, ground="earth", debris=True):
	"""The blast as heard toward r metres off, put back to 1 m (so G and I can carry it): its true peak at r once
	spread. Starts at 5 ms, so nothing is cut."""
	c = CHARGES[kind]
	rng = np.random.default_rng(seed)
	W = kg_eff(c)
	rr = max(r, 1.5)
	# (the ground's own doubling is in W, and carry() adds its bounce again: taken off here by carry_db)
	p, td = shock(W, rr)
	P = p * rr
	n = int(SR * dur)
	y = np.zeros(n)
	t0 = 0.005
	w = G.friedlander(td, P)
	# the shock's front thickens in moving air
	G.place(y, w, t0)
	# the products' second pulse (they over-expand and fall back), weaker, a few phases later
	G.place(y, G.lp(G.friedlander(td * 1.3, P * 0.16), 1500), t0 + td * 4.2)
	# the fireball: burning, boiling gas, a few tens of ms of low roar with a rough edge
	nf = int(SR * 0.25)
	tf = np.arange(nf) / SR
	raw = rng.standard_normal(nf)
	tau = 0.022 * (W / 0.24) ** (1 / 3)
	fb = (G.lp(raw, 500) * 1.0 + G.hp(G.lp(raw, 3500), 500) * 0.35) * np.exp(-tf / tau) * (1 - np.exp(-tf / 0.0015))
	fb *= P * 0.16 / max(np.max(np.abs(fb)), 1e-9)
	G.place(y, fb, t0 + 0.0008)
	parts = {}
	if debris:
		# the crater: earth pushed up (a slow heave), then clods and grit falling back over a second or two
		V = 0.05 * (W / 0.24)
		G.place(y, I.pulse_volume(V, 0.012 * (W / 0.24) ** (1 / 3), rng, beats=1, dur=0.1), t0 + 0.001)
		if ground == "earth":
			fall = I.patter(420, 0.35, 2.3, lambda q: G.lp(I.tick(q.uniform(250, 2600), q.uniform(2, 6), 0.012, q), 5000), 4e-5, rng, dur)
		else:
			fall = I.patter(300, 0.25, 1.9, lambda q: I.tick(q.uniform(1200, 6500), q.uniform(6, 22), 0.02, q), 4e-5, rng, dur)
		y += fall[:n]
		parts["fall"] = fall
	return y, {"kg_tnt": round(c["tnt"], 2), "td_ms": round(td * 1000, 2), "shock_db": round(float(G.spl(np.array([p]))), 1)}


def frag_speed(r, v0=1450.0, m_g=0.25):
	"""Speed and time of flight (s) of a fragment r metres on: drag of a jagged chip (Cd 1.2)."""
	A = 5.0e-6 * (m_g / 0.1) ** (2 / 3)     # (m2, presented area of a steel chip)
	k = 0.5 * 1.21 * 1.2 * A / (m_g / 1000)
	v = v0 * np.exp(-k * r)
	return v, (np.exp(k * r) - 1) / (k * v0)


def frags_by(kind, r, seed, dur, near_m=6.0):
	"""The fragments that pass or land near an ear r metres off: each a tiny crack or a buzz, then a slap into the
	ground. They come before the shock up to some 30 m, and after it past that. In pascals at the ear."""
	rng = np.random.default_rng(seed + 77)
	n = int(SR * dur)
	y = np.zeros(n)
	c = CHARGES[kind]
	# how many pass within near_m, by the share of the sky that disc fills (the count is of the ones big enough to hear)
	hear = int(np.clip(c["frags"] * 60 * (near_m ** 2) / (4 * max(r, 4.0) ** 2), 0, 60))
	for _ in range(hear):
		m_g = float(rng.lognormal(np.log(0.2), 0.7))
		v, tof = frag_speed(r, m_g=m_g)
		miss = near_m * np.sqrt(rng.uniform(0.02, 1.0))
		t_at = tof + miss / C
		if t_at > dur - 0.1 or v < 60:
			continue
		if v > 1.1 * C:
			M = v / C
			N, _, T = None, None, None
			d = 0.0025 * (m_g / 0.1) ** (1 / 3)
			N = G.crack_wave(M, d, d * 1.5, miss)
			w = N[0] if isinstance(N, tuple) else N
			G.place(y, w, t_at)
		else:
			# a tumbling chip: a short buzz that falls as it goes by
			f0 = rng.uniform(900, 2600)
			nb = int(SR * rng.uniform(0.05, 0.16))
			t = np.arange(nb) / SR
			sweep = f0 * (1.25 - 0.55 / (1 + np.exp(-(t - t[-1] / 2) * v / miss)))
			env = 1 / (1 + ((t - t[-1] / 2) * v / miss) ** 2)
			b = np.sin(2 * np.pi * np.cumsum(sweep) / SR) + 0.5 * rng.standard_normal(nb)
			G.place(y, b * env * G.pa(96 + 50 * np.log10(v / 200.0)) / miss, t_at)
		# its slap into earth
		hit = I.burst(0.004, 300, 5000, 2e-5 * (v / 400) ** 2, rng)
		G.place(y, hit / rng.uniform(1.5, near_m), t_at + rng.uniform(0.002, 0.02))
	return y


def carry(p1, r, seed=1, ground="grass", place="open"):
	return I.carry(p1, r, ground=ground, hs=0.3, hr=1.6, place=place, rng=np.random.default_rng(seed))


def blast(kind, r, seed=1, dur=None, ground="grass", place="open", wall=None, frags=True, az=0.0, delay=True):
	"""A burst heard r metres off. wall: (kg/m2, leak) between. Returns (two ears in pascals, info)."""
	dur = dur or 3.0
	room = place in G.ROOMS
	p1, info = blast_1m(kind, r, seed, dur, ground="stone" if room else "earth")
	y = carry(p1, r, seed, ground, place)
	if not room:
		# the ground is already in the charge: the carried peak is set to the shock's own, less what air and
		# ground take past 40 m (which carry() works out against a bounce-free source)
		ref = carry(p1, 15.0, seed, "grass", place)
		k = info["shock_db"] + 20 * np.log10(max(r, 1.5) / 15.0) - G.spl(ref)
		y = y * 10 ** (k / 20)
		# the lows of a blast reach the land for a kilometre round and roll back from all of it over a few seconds:
		# lost under a near burst, what a far one is mostly heard by
		rng = np.random.default_rng(seed + 31)
		nt = len(y)
		tt = np.arange(nt) / SR
		roll = G.hp(G.lp(rng.standard_normal(nt), 230, 2), 32, 2)[:nt]
		slow = G.lp(rng.standard_normal(nt + SR), 3.0)[SR // 2:SR // 2 + nt]
		rt = {"desert": 1.4, "forest": 1.6, "valley": 3.6}.get(place, 2.4)
		roll *= (1 + 0.6 * slow / np.std(slow)) * np.exp(-6.91 * tt / rt) * np.clip((tt - 0.02) / 0.08, 0, 1)
		roll *= ROLL * {"desert": 0.5, "valley": 1.7}.get(place, 1.0) * G.pa(info["shock_db"]) * max(r, 1.5) / (r + 400.0) / max(np.max(np.abs(roll)), 1e-9)
		G.place(y, roll, r / C + 0.004)
	if frags and not wall and r < 120:
		f = frags_by(kind, r, seed, dur)
		m = min(len(f), len(y))
		y[:m] += f[:m]
	if wall:
		y = G.minphase_filter(y, lambda q: 10 ** (-G.wall_tl(q, wall[0], wall[1]) / 20), 0.02)[:len(y)]
	if not delay:
		y = y[int(max(0, r / C) * SR):]
	st = G.spatial(y, az, np.random.default_rng(seed + 9), direct_ms=8.0)
	info.update({"peak_db": round(float(G.spl(st)), 1), "r_m": r})
	return st, info


def ear(st):
	"""The ear stage for a blast, on the own-shot scale: past FS_EAR + LOUDEST (about 161 dB at the ear) louder is
	no longer heard as louder (the ear is saturated and, bare, already hurt), so its peak is held there and what
	follows it keeps its shape."""
	y = G.ear_compress(st)
	over = float(G.spl(y)) - (G.FS_EAR + LOUDEST)
	return y * 10 ** (-max(over, 0.0) / 20)


# ------------------------------------------------------------------ the RPG-7

def flight(dt=0.001, T=6.0):
	"""Distance and speed of the grenade along its path by time: out at V_OUT, coasts to LIGHT_M, burns, then drag
	(set so its 4.5 s self-destruct comes at some 920 m, as published)."""
	n = int(T / dt)
	x = np.zeros(n)
	v = np.zeros(n)
	v[0] = V_OUT
	k = 8.0e-4
	a = (V_MAX - V_OUT) / BURN_S + k * 210.0 ** 2
	t_l = None
	for i in range(1, n):
		if t_l is None and x[i - 1] >= LIGHT_M:
			t_l = i * dt
		on = t_l is not None and (i * dt) < t_l + BURN_S
		v[i] = v[i - 1] + ((a if on else 0.0) - k * v[i - 1] ** 2) * dt
		x[i] = x[i - 1] + v[i] * dt
	return np.arange(n) * dt, x, v, t_l


def launch_1m(seed, dur=1.2):
	"""The booster's bang, 1 m off its ends: a big, slow charge in an open tube. The breech's cone lets go first, the
	muzzle as the grenade clears; the tube empties for some 15 ms, a rough jet with a bright, tearing edge; the cloud
	behind boils on and dies over a tenth of a second or two."""
	rng = np.random.default_rng(seed)
	n = int(SR * dur)
	y = np.zeros(n)
	t0 = 0.004
	G.place(y, G.friedlander(0.0011, 1.0), t0)                 # the breech
	G.place(y, G.friedlander(0.0009, 0.55), t0 + 0.0019)       # the muzzle, a tube's length later
	G.place(y, G.lp(G.friedlander(0.0032, 0.35), 900), t0 + 0.0006)   # the cloud's slow push
	nj = int(SR * 0.5)
	t = np.arange(nj) / SR
	raw = rng.standard_normal(nj)
	rise = 1 - np.exp(-t / 0.0006)
	jet = (G.hp(G.lp(raw, 1100), 120) + 0.5 * G.hp(G.lp(raw, 7000), 1100)) * np.exp(-t / 0.014) * rise
	G.place(y, jet * 0.33 / np.max(np.abs(jet)), t0 + 0.0004)
	# the jet's edge: gas tearing past the cone's lip, all the way up to where hearing ends, gone sooner the higher
	tear = sum(g * G.hp(G.lp(rng.standard_normal(nj), hi, 2), lo, 2)[:nj] * np.exp(-t / tau) for lo, hi, tau, g in
		((1800, 5000, 0.030, 1.0), (5000, 11000, 0.021, 0.9), (11000, 20000, 0.013, 0.8)))
	G.place(y, tear * rise * 0.12 / np.max(np.abs(tear)), t0 + 0.0008)
	# the cloud: hot gas boiling behind, slower and lower as it grows
	boil = G.hp(G.lp(rng.standard_normal(nj), 700, 1), 55, 2)[:nj] * (np.exp(-t / 0.055) + 0.25 * np.exp(-t / 0.16)) * (1 - np.exp(-t / 0.006))
	G.place(y, boil * 0.11 / np.max(np.abs(boil)), t0 + 0.002)
	# the tube rings a little (an open pipe 0.95 m long: 180 Hz and up), well damped by the hot gas
	tt = np.arange(int(SR * 0.08)) / SR
	ring = sum(np.sin(2 * np.pi * 235 * k * tt + rng.uniform(0, 6)) / k * np.exp(-tt / (0.012 / k ** 0.5)) for k in (1, 2, 3))
	G.place(y, ring * 0.05, t0 + 0.002)
	return y


def grit(seed, dur, count=260):
	"""What the back blast throws up behind the one who fires, falling and skittering: two ears, pascals at the ear.
	Each grain comes from its own place behind, so it is wide and fine-grained."""
	rng = np.random.default_rng(seed + 400)
	n = int(SR * dur)
	out = np.zeros((2, n))
	for _ in range(count):
		at = 0.05 + 0.9 * rng.beta(1.3, 3.5)
		x = I.tick(rng.uniform(1500, 9500), rng.uniform(4, 18), 0.012, rng) * G.pa(rng.normal(84, 6)) / rng.uniform(1.0, 2.5)
		az = rng.uniform(-90, 90)
		s = np.sin(np.radians(az))
		itd = 0.00033 * s
		for c, sg in ((0, -1), (1, 1)):
			G.place(out[c], x * 10 ** (sg * 5 * s / 20), at + max(0.0, -sg * itd))
	return out


def jet_noise(n, rng, f_pk=1100.0, two=False):
	"""A rocket motor's roar, unit RMS. A supersonic jet mixes in two sizes of eddy (Tam's two spectra): great slow
	ones, a hump around f_pk (Strouhal 0.2 of the exhaust over the nozzles' joined width), and fine ones, a flat, bright
	hiss far above it. Over them its crackle: hundreds of small shocks a second, each a sharp rise and a slow fall
	(Ffowcs Williams), and the grain burning unevenly, a rough flutter. two: heard at two ears, the lows alike in
	both and the fine detail each its own."""
	f = np.fft.rfftfreq(G._nfft(n), 1 / SR)
	ff = np.maximum(f, 5)
	great = (ff / f_pk) ** 1.2 / (1 + (ff / f_pk) ** 2) ** 1.7
	fine = 0.30 * (ff / (4 * f_pk)) ** 0.8 / (1 + (ff / (4 * f_pk)) ** 2) ** 0.55
	def shaped(S, r):
		return np.fft.irfft(np.fft.rfft(r.standard_normal(n), G._nfft(n)) * S)[:n]
	unit = np.std(shaped(great, np.random.default_rng(1)))
	# the shocks: a Poisson train, sizes widely spread
	k = int(n / SR * 520)
	pulse = np.exp(-np.arange(int(SR * 0.0022)) / (SR * 0.00045)) - 0.45 * np.exp(-np.arange(int(SR * 0.0022)) / (SR * 0.0009))
	def shocks(r, count):
		tr = np.zeros(n)
		np.add.at(tr, r.integers(0, n, count), r.lognormal(-0.6, 0.75, count))
		return np.fft.irfft(np.fft.rfft(tr, G._nfft(n)) * np.fft.rfft(pulse, G._nfft(n)))[:n]
	def wander(hz, depth):
		w = G.lp(rng.standard_normal(n + SR), hz)[SR // 2:SR // 2 + n]
		return 1 + depth * np.clip(w / np.std(w), -2.5, 2.5)
	flutter = wander(16, 0.13) * wander(70, 0.10)
	mid = shaped(great, rng) / unit
	both = shocks(rng, int(k * 0.6))
	ch = []
	for _ in range(2 if two else 1):
		own = shaped(great, rng) / unit
		lows = G.lp(mid, 500, 1)[:n]
		x = lows + (0.6 * (mid - lows) + 0.8 * (own - G.lp(own, 500, 1)[:n]))
		x = x + shaped(fine, rng) / unit * 1.4
		cr = both + shocks(rng, int(k * 0.4))
		x = x + 0.55 * (cr - np.mean(cr)) / np.std(cr)
		x = (x - np.mean(x)) * flutter
		ch.append(x / np.std(x))
	return np.stack(ch) if two else ch[0]


def fine_interp(at, x, up=4):
	"""x read at fractional samples without dulling it: brought up to four times its rate first, then between."""
	n = x.shape[-1]
	X = np.fft.rfft(x)
	big = np.fft.irfft(np.r_[X, np.zeros((up * n) // 2 + 1 - len(X))], up * n) * up
	return np.interp(at * up, np.arange(up * n), big)


def coast_noise(n, rng):
	"""Air over the coasting grenade: a hiss from its fins and blunt base, turning (its spin) a few times a second."""
	x = G.hp(G.lp(rng.standard_normal(n), 5200, 1), 700, 1)
	t = np.arange(n) / SR
	return x / np.std(x) * (1 + 0.25 * np.sin(2 * np.pi * 14.0 * t))


JET_1M = 10 * np.log10(JET_EFF * 0.5 * MASS_KG * (V_MAX - V_OUT) / BURN_S * U_EXH / 1e-12) - 11.0   # dB RMS at 1 m
COAST_1M = 104.0    # dB RMS at 1 m at 250 m/s, as the sixth power of speed (an estimate)


def motor_dir(cosb):
	"""The jet's directivity, dB: cosb = 1 straight ahead of the grenade, -1 straight behind. Loudest some 40
	degrees off its tail, a few dB less right behind, 12 dB down ahead."""
	b = np.degrees(np.arccos(np.clip(cosb, -1, 1)))
	return 5.0 - 17.0 * np.clip((140.0 - b) / 140.0, 0, 1) ** 0.9 - 5.0 * np.clip((b - 140.0) / 40.0, 0, 1)


def passage(ear, seed, dur, stop_m=None, ground="grass"):
	"""The rocket in flight as an ear at (x, y) metres (x down its path) hears it: motor and coast, each moment sent
	from where the grenade was, so it is late, shifted (Doppler) and louder off its tail. Pascals, two ears, and azimuth."""
	rng = np.random.default_rng(seed)
	t, x, v, t_l = flight()
	n = int(SR * dur)
	if stop_m:
		m = int(np.searchsorted(x, stop_m))
		t, x, v = t[:m], x[:m], v[:m]
	d = np.hypot(ear[0] - x, ear[1] - 0.0) + 0.3
	cosb = (ear[0] - x) / d
	arr = t + d / C
	on = np.clip((t - t_l) / 0.012, 0, 1) * np.clip((t_l + BURN_S - t) / 0.05, 0, 1)
	jet = jet_noise(int(SR * (t[-1] + 0.1)), rng, two=True)
	co = coast_noise(int(SR * (t[-1] + 0.1)), rng)
	tt = np.arange(n) / SR
	# (subsonic all through, so arrivals are in order: each arrival has one sending time)
	te = np.interp(tt, arr, t, left=-1, right=-1)
	ok = te >= 0
	g = lambda a: np.interp(te, t, a)
	dd = g(d)
	mach = g(v) / C
	conv = 1 / np.maximum(1 - mach * g(cosb), 0.12)     # a moving source is stronger ahead (convective)
	A = G.pa(JET_1M) * 10 ** (motor_dir(g(cosb)) / 20) * g(on) / dd * np.minimum(conv, 3.0)
	B = G.pa(COAST_1M) * (g(v) / 250.0) ** 3 / dd * np.minimum(conv, 3.0)
	y = np.stack([np.where(ok, fine_interp(te * SR, j) * A + fine_interp(te * SR, co) * B, 0.0) for j in jet])
	# the motor lighting: a pop as pressure comes up
	dl = np.hypot(ear[0] - LIGHT_M, ear[1])
	pop = G.friedlander(0.0014, G.pa(158.0) / max(dl, 1.0))
	for c in y:
		G.place(c, pop, t_l + dl / C)
	mean_d = float(np.mean(dd[ok])) if np.any(ok) else 50.0
	y = np.stack([G.minphase_filter(c, lambda f: 10 ** (-G.air_absorption(f) * mean_d / 20), 0.02)[:n] for c in y])
	az = np.degrees(np.arctan2(-(g(x) - ear[0]), ear[1] if abs(ear[1]) > 0.01 else 0.01)) if abs(ear[1]) > 1 else np.zeros(n)
	return y, np.where(ok, az, 0.0), {"light_ms": round(t_l * 1000)}


def pan_moving(y, az):
	"""A sound whose direction moves: level between the ears by its azimuth (the head's shadow, about 8 dB)."""
	s = np.sin(np.radians(np.clip(az, -90, 90)))
	l, r = y if np.ndim(y) == 2 else (y, y)
	return np.stack([l * 10 ** (-4 * s / 20) * 0.85, r * 10 ** (4 * s / 20) * 0.85])


def launch(where, r=0.0, seed=1, dur=2.5, ground="grass", place="open", wall=None):
	"""The booster's bang alone: at the gunner's ear (where = "own"), or r metres to the side ("side")."""
	p = launch_1m(seed, dur)
	if where == "own":
		p1 = p * G.pa(LAUNCH_DB)
		if place in G.ROOMS:
			y = I.carry(p1, 1.0, place=place, rng=np.random.default_rng(seed))
			y *= G.pa(LAUNCH_DB + 1.5) / np.max(np.abs(y))
		else:
			y = I.carry(p1, 1.0, ground=ground, hs=1.5, hr=1.62, place=place, rng=np.random.default_rng(seed))
			y *= G.pa(LAUNCH_DB) / np.max(np.abs(y))
	else:
		# to the side both ends are heard: about 5 dB under what the gunner's ear, some 0.7 m from both, gets at 1 m
		y = I.carry(p * G.pa(LAUNCH_DB - 5.0), r, ground=ground, hs=1.5, hr=1.6, place=place, rng=np.random.default_rng(seed))
	if wall:
		y = G.minphase_filter(y, lambda q: 10 ** (-G.wall_tl(q, wall[0], wall[1]) / 20), 0.02)[:len(y)]
	st = G.spatial(y, 0.0, np.random.default_rng(seed + 9), direct_ms=8.0)
	if where == "own":
		# (the ear is deaf to so fine a thing in the bang's wake; it is laid in after the ear stage has let go)
		g = grit(seed, dur)
		m = min(g.shape[1], st.shape[1])
		st[:, :m] += g[:, :m] * 10 ** (GRIT_LIFT / 20)
	return st, {"peak_db": round(float(G.spl(st)), 1), "r_m": r}
