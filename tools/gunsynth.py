"""Code-made gunshots from physics: the muzzle blast, the bullet's sonic crack, the action, and the way they
travel (distance, air, ground, rooms, walls) to an ear, bare or protected.

Everything is worked in pascals at the listener and only turned into samples at the end, so a 9 mm and a
7.62x54R, a 10 in and a 20 in barrel, a brake and a can, keep their measured proportions.
Numbers and sources: docs/gunshot_acoustics.md. Calibres: the table shared with the ballistics work
(calibres.json, later scripts/calibres.gd).

Library only: tools/gunsynth_preview.py renders the preview set.
"""
import json, os, subprocess
import numpy as np
import gunmech

SR = 48000
C = 343.0
P0 = 101325.0
PREF = 20e-6


def pa(db):
	return PREF * 10 ** (db / 20.0)


def spl(p):
	return 20 * np.log10(max(float(np.max(np.abs(p))), 1e-12) / PREF)


# ------------------------------------------------------------------ filters

def _nfft(n):
	return 1 << int(np.ceil(np.log2(max(n, 2))))


def minphase_filter(x, mag_fn, pad=0.3):
	"""Filters x by the magnitude mag_fn(f) (linear), made minimum phase so it stays causal (no pre-echo on a
	shot's front)."""
	n = len(x) + int(pad * SR)
	N = _nfft(n * 2)
	f = np.fft.rfftfreq(N, 1 / SR)
	m = np.maximum(np.asarray(mag_fn(f), float), 1e-6)
	# Minimum phase by the folded cepstrum
	logm = np.log(np.concatenate([m, m[-2:0:-1]]))
	cep = np.fft.ifft(logm).real
	fold = np.zeros(N)
	fold[0] = cep[0]
	fold[1:N // 2] = 2 * cep[1:N // 2]
	fold[N // 2] = cep[N // 2]
	H = np.exp(np.fft.fft(fold))[:N // 2 + 1]
	y = np.fft.irfft(np.fft.rfft(x, N) * H, N)[:n]
	return y


def conv(x, h):
	n = len(x) + len(h) - 1
	N = _nfft(n)
	return np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(h, N), N)[:n]


def lp(x, hz, order=2):
	return minphase_filter(x, lambda f: 1 / np.sqrt(1 + (f / hz) ** (2 * order)), 0.05)[:len(x)]


def hp(x, hz, order=2):
	return minphase_filter(x, lambda f: 1 / np.sqrt(1 + (hz / np.maximum(f, 1e-3)) ** (2 * order)), 0.05)[:len(x)]


def band_interp(f, hz, db):
	"""dB given at octave centres hz, read off at f along log frequency (held flat past the ends)."""
	lf = np.log2(np.maximum(f, 1.0))
	return np.interp(lf, np.log2(hz), db)


# ------------------------------------------------------------------ the calibre table

HERE = os.path.dirname(os.path.abspath(__file__))
TABLE_PATHS = [os.path.join(HERE, "calibres.json"), "/mnt/project-files/arms/calibres.json"]


def table():
	for p in TABLE_PATHS:
		if os.path.exists(p):
			return json.load(open(p))
	raise FileNotFoundError("calibres.json")


## What the sound needs beyond the shared table, by gun. Rounded from the sources in docs/gunshot_acoustics.md.
##  td_ms     A-duration of the blast 1 m from the muzzle (a few tenths of a millisecond for small arms)
##  dir_db    how much quieter the blast is straight behind the muzzle than to its side (Maher: 10-15, more
##            for a shotgun)
##  ear_m     muzzle-to-ear distance with the stock barrel; ear_back: how much of that is behind the breech
##  charge    propellant, relative to a 5.56 (gas cloud and jet size)
##  sec       the afterburn's second blast (flash), relative to the first, at the stock barrel
##  action    the mechanism heard after the shot: [(ms, kind, dB at the ear)]
##  lam_m     the distance over which the bullet's speed falls by e (crack range), from the ballistics rows
SOUND = {
	"pistol":      {"td_ms": 0.20, "dir_db": 12, "ear_m": 0.70, "ear_back": None, "charge": 0.25, "sec": 0.25, "lam_m": 830,
		"action": [(2.5, "slide", 126), (14, "slide_home", 122)]},
	"pistol9":     {"td_ms": 0.20, "dir_db": 12, "ear_m": 0.70, "ear_back": None, "charge": 0.25, "sec": 0.25, "lam_m": 830,
		"action": [(2.0, "slide", 126), (11, "slide_home", 122)]},
	"smg":         {"td_ms": 0.22, "dir_db": 13, "ear_m": 0.58, "ear_back": 0.35, "charge": 0.25, "sec": 0.2, "lam_m": 830,
		"action": [(3.0, "roller", 124), (28, "bolt_home", 121)]},
	"revolver":    {"td_ms": 0.32, "dir_db": 9, "ear_m": 0.72, "ear_back": None, "charge": 0.75, "sec": 0.35, "lam_m": 470,
		"action": [], "gap": True},
	"shotgun":     {"td_ms": 0.42, "dir_db": 16, "ear_m": 0.95, "ear_back": 0.48, "charge": 1.75, "sec": 0.3, "lam_m": 163, "pellets": 9,
		"action": []},
	"autoshotgun": {"td_ms": 0.42, "dir_db": 16, "ear_m": 0.95, "ear_back": 0.48, "charge": 1.75, "sec": 0.3, "lam_m": 163, "pellets": 9,
		"action": [(6, "bolt", 127), (48, "bolt_home", 124)]},
	"hand_cannon": {"td_ms": 0.40, "dir_db": 13, "ear_m": 0.62, "ear_back": 0.31, "charge": 1.75, "sec": 0.55, "lam_m": 163, "pellets": 9,
		"action": []},
	"machine_gun": {"td_ms": 0.28, "dir_db": 15, "ear_m": 0.72, "ear_back": 0.35, "charge": 1.0, "sec": 0.5, "lam_m": 925,
		"action": [(3.0, "carrier", 128), (9, "buffer", 125), (34, "bolt_home", 124)]},
	"carbine":     {"td_ms": 0.36, "dir_db": 15, "ear_m": 0.92, "ear_back": 0.36, "charge": 1.75, "sec": 0.3, "lam_m": 1345,
		"action": [(4.0, "oprod", 128), (52, "bolt_home", 125)]},
	"lmg":         {"td_ms": 0.36, "dir_db": 15, "ear_m": 0.95, "ear_back": 0.39, "charge": 1.75, "sec": 0.3, "lam_m": 1345,
		"action": [(5.0, "oprod", 127), (60, "bolt_home", 125)]},
	"minigun":     {"td_ms": 0.36, "dir_db": 15, "ear_m": 0.95, "ear_back": 0.39, "charge": 1.75, "sec": 0.3, "lam_m": 1345,
		"action": []},
	"sniper":      {"td_ms": 0.38, "dir_db": 15, "ear_m": 1.10, "ear_back": 0.37, "charge": 2.0, "sec": 0.2, "lam_m": 1400,
		"action": []},
}

## What a muzzle device does to the blast: dB to the side, dB extra toward the shooter, how much of the afterburn
## flash it leaves, and for a can, how long and dull it makes the blast.
DEVICES = {
	"bare":             {"side": 0.0, "rear": 0.0, "sec": 1.0},
	"flash_hider":      {"side": -0.5, "rear": -0.5, "sec": 0.25},
	"compensator":      {"side": 1.0, "rear": 3.5, "sec": 0.8, "ports": 0.5},
	"muzzle_brake":     {"side": 2.3, "rear": 8.0, "sec": 0.9, "ports": 1.0},
	"suppressor":       {"side": -26.0, "rear": -23.0, "sec": 0.0, "can": 1.0},
	"heavy_suppressor": {"side": -31.0, "rear": -27.0, "sec": 0.0, "can": 1.4},
}
## A suppressor takes less from some guns: a revolver's cylinder gap, a shotgun's bore, a short 9 mm's can
CAN_BY_GUN = {"pistol": -1.0, "pistol9": -1.0, "smg": -3.0, "revolver": 16.0, "shotgun": 4.0, "autoshotgun": 4.0, "hand_cannon": 6.0}


def gun_info(g, barrel_mod=None):
	"""The shared row for a gun, with its barrel changed by a part, and what that does: speed, exit pressure."""
	t = table()
	row = dict(t["guns"][g])
	row.update(SOUND[g])
	k = float(t["barrel_mods"].get(barrel_mod, 1.0)) if barrel_mod else 1.0
	L0 = float(row["barrel_in"])
	L = L0 * k
	row["barrel_now_in"] = L
	row["v_ms"] = float(row["v_ref_ms"]) * (L / L0) ** float(row["v_exp"])
	row["p_exit_psi"] = float(row["p_exit_ref_psi"]) * (L0 / L)
	# A longer barrel puts the muzzle further from the ear (a side arm is held out the same, so it barely moves)
	d_l = (L - L0) * 0.0254
	row["ear_now_m"] = row["ear_m"] + (d_l if row["ear_back"] is not None else d_l * 0.5)
	return row


# ------------------------------------------------------------------ the shot at its source

def friedlander(td, peak, n_td=10, shape=1.0):
	"""A blast wave: a sharp rise then the positive phase and the negative one, with no net push (b = 1)."""
	t = np.arange(int(td * n_td * SR) + 2) / SR
	return peak * (1 - t / td) * np.exp(-shape * t / td)


def place(buf, x, at_s, gain=1.0):
	i = int(round(at_s * SR))
	if i < 0 or i >= len(buf):
		return
	n = min(len(x), len(buf) - i)
	buf[i:i + n] += x[:n] * gain


def noise(n, rng):
	return rng.standard_normal(n)


def action_sound(kind, rng):
	"""The mechanism: a struck steel part rings as a few decaying modes, over a click; springs boing."""
	modes = {
		"slide":      ([2300, 3700, 5200, 7900], 0.012),
		"slide_home": ([1900, 3100, 4800, 6600], 0.018),
		"roller":     ([2100, 3500, 4600, 7200], 0.014),
		"bolt_home":  ([1500, 2600, 3900, 5600], 0.03),
		"carrier":    ([1800, 2900, 4400, 6800], 0.016),
		"buffer":     ([720, 1500, 2350, 3300], 0.06),
		"oprod":      ([1300, 2400, 3600, 5100], 0.025),
		"bolt":       ([1600, 2700, 4100, 6000], 0.02),
	}[kind]
	freqs, tau = modes
	n = int(SR * tau * 6)
	t = np.arange(n) / SR
	y = np.zeros(n)
	for i, f0 in enumerate(freqs):
		f = f0 * rng.uniform(0.96, 1.04)
		y += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / (tau * rng.uniform(0.6, 1.2))) / (1 + 0.5 * i)
	click = noise(n, rng) * np.exp(-t / 0.0008)
	y = y + hp(click, 1500) * 1.5
	if kind == "buffer":
		# the AR's buffer spring: a twang that slides down as it settles
		ph = 2 * np.pi * np.cumsum(820 - 160 * t / t[-1]) / SR
		y += 0.8 * np.sin(ph) * np.exp(-t / 0.05)
	return y / np.max(np.abs(y))


def blast_at(row, device, phi_deg, rng, first_round=False):
	"""The blast as it would be 1 m from the muzzle in the direction phi (0 = down the bore, 180 = back at the
	shooter), in pascals, before any spreading. Returns (wave, the dB peak at 1 m that direction)."""
	dv = DEVICES[device]
	g = row
	L = float(g["spl_1m"]) + 3.6 * np.log10(g["p_exit_psi"] / float(g["p_exit_ref_psi"]))
	cosr = (1 - np.cos(np.radians(phi_deg))) / 2    # 0 ahead, 1 behind
	L -= g["dir_db"] * cosr
	L += float(g.get("rear_cal", 0.0)) * cosr ** 4   # matched to the measured level at the shooter's ear (see calibrate)
	if np.cos(np.radians(phi_deg)) > 0:
		L += 2.0 * np.cos(np.radians(phi_deg))         # a little louder ahead of the muzzle than to its side
	can = dv.get("can", 0.0)
	dev_db = dv["side"] + (dv["rear"] - dv["side"]) * cosr
	if can:
		dev_db += CAN_BY_GUN.get(g["key"], 0.0) * (1.0 if dev_db < 0 else 0.0)
		dev_db = min(dev_db, -6.0)
		if first_round:
			dev_db += 4.0   # the can's first shot: the air in it burns too
	L += dev_db
	P = pa(L)
	td = g["td_ms"] / 1000.0 * (1 + 1.0 * can) * (1 + 0.2 * cosr)   # (0.53: was 3x can, far too dull)
	n = int(SR * 0.4)
	y = np.zeros(n)
	place(y, friedlander(td, P), 0.0)
	# The afterburn: unburnt powder meeting air flashes a moment later, more from a short barrel
	sec = g["sec"] * (g["p_exit_psi"] / float(g["p_exit_ref_psi"])) ** 0.8 * dv["sec"]
	sec = min(sec, 0.9)
	if sec > 0.01:
		place(y, friedlander(td * 1.6, P * sec), 0.0012 + 0.0006 * row["charge"])
	# A brake or compensator's ports: each jet a small blast of its own, slightly apart
	for k in range(int(round(dv.get("ports", 0) * 3))):
		place(y, friedlander(td * 0.7, P * 0.35), 0.00015 * (k + 1))
	# The gas efflux: after the bullet the bore empties for a few milliseconds, a turbulent plume whose large
	# eddies (tens of cm across, moving at hundreds of m/s) roar at a few hundred Hz to a couple of kHz. A
	# brake splits it into side jets that take longer to empty; a can holds it and lets it out slowly.
	ports = dv.get("ports", 0.0)
	jet_t = 0.0013 * row["charge"] ** 0.4 * (g["p_exit_psi"] / float(g["p_exit_ref_psi"])) ** 0.35 * (1 + 0.9 * ports) * (1.8 if can else 1)
	nj = int(SR * (jet_t * 7 + 0.003))
	tj = np.arange(nj) / SR
	raw = noise(nj, rng)
	lo_band = hp(lp(raw, 1400), 180)          # the big eddies
	hi_band = hp(lp(raw, 6000), 1400)         # the shear layer's hiss
	jet = (lo_band * 1.0 + hi_band * 0.45) * np.exp(-tj / jet_t) * (1 - np.exp(-tj / 0.0004))
	if can:
		jet = lp(jet, 3000)   # (0.53) the can holds the roar back, not all its hiss
	jet *= P * (0.30 + 0.12 * ports) * (0.5 if can else 1) / max(np.max(np.abs(jet)), 1e-9)
	place(y, jet, 0.0002)
	# The gas cloud's slow push: what gives a heavy load its thump
	# (the expanding cloud's push is a slower, rounder pulse: a few hundred Hz for a pistol, lower for a heavy load)
	body_td = 0.0006 * row["charge"] ** (1 / 3) * (1.25 if can else 1)
	place(y, lp(friedlander(body_td, P * 0.38 * (1.2 if can else 1)), 1500), 0.0002)
	# and the slower swell under it, felt in the chest more than heard (a heavy load's concussion)
	place(y, lp(friedlander(body_td * 3.2, P * (0.10 + 0.05 * row["charge"]) * (0.6 if can else 1)), 400), 0.0004)
	if can:
		y = lp(y, 4200, 1) + 0.3 * y   # (0.53) a can dulls the blast, but a supersonic rifle's is still a hard crack
	# The revolver's cylinder gap sprays sideways and back: no can stops it
	if g.get("gap") and phi_deg > 60:
		gap_db = float(g["spl_1m"]) - 9.0 - 4.0 * cosr
		place(y, friedlander(td * 0.8, pa(gap_db)), 0.00005)
	return y, L


def crack_wave(M, d, l, b):
	"""A supersonic bullet's N-wave passing at miss distance b (Whitham): peak pascals and length in seconds."""
	if M <= 1.0:
		return None
	m2 = M * M - 1
	dp = 0.53 * P0 * m2 ** 0.125 * d / (b ** 0.75 * l ** 0.25)
	# Just over Mach 1 the far-field rule overstates it: the shock stands off and is weak (9 mm, buckshot)
	dp *= min(1.0, (M - 1.0) / 0.15) ** 0.5
	T = 1.82 * M * b ** 0.25 * d / (C * m2 ** 0.375 * l ** 0.25)
	n = max(int(T * SR * 4), 6)
	t = np.arange(n) / SR
	w = np.where(t < T, dp * (1 - 2 * t / T), 0.0)
	# shocks are not perfectly sharp: a few tens of microseconds of rise
	w = np.convolve(w, np.array([0.25, 0.5, 0.25]), mode="full")[:n]
	return w, dp, T


def flight(row, x):
	"""The bullet's speed at x metres, and when it got there: drag slows it by e over lam_m."""
	lam = row["lam_m"]
	v0 = row["v_ms"]
	v = v0 * np.exp(-x / lam)
	t = lam / v0 * (np.exp(x / lam) - 1)
	return v, t


# ------------------------------------------------------------------ the ground, air and walls on the way

def air_absorption(f, T=288.15, hr=50.0, p=101.325):
	"""ISO 9613-1 atmospheric absorption, dB per metre."""
	T0, T01, pr = 293.15, 273.16, 101.325
	psat = pr * 10 ** (-6.8346 * (T01 / T) ** 1.261 + 4.6151)
	h = hr * psat / p
	frO = (p / pr) * (24 + 4.04e4 * h * (0.02 + h) / (0.391 + h))
	frN = (p / pr) * (T / T0) ** -0.5 * (9 + 280 * h * np.exp(-4.170 * ((T / T0) ** (-1 / 3) - 1)))
	f2 = f * f
	return 8.686 * f2 * (1.84e-11 * (pr / p) * (T / T0) ** 0.5 + (T / T0) ** -2.5 * (
		0.01275 * np.exp(-2239.1 / T) / (frO + f2 / frO) + 0.1068 * np.exp(-3352.0 / T) / (frN + f2 / frN)))


def _wofz(z):
	"""The Faddeeva function w(z) = exp(-z^2) erfc(-iz), by Weideman's rational approximation (1994, N = 32)."""
	z = np.asarray(z, complex)
	out = np.empty_like(z)
	neg = z.imag < 0
	zz = np.where(neg, -z, z)
	N = 32
	M = 2 * N
	k = np.arange(-M + 1, M)
	L = np.sqrt(N / np.sqrt(2))
	t = L * np.tan(k * np.pi / M / 2)
	f = np.r_[0.0, np.exp(-t * t) * (L * L + t * t)]
	a = np.real(np.fft.fft(np.fft.fftshift(f))) / (2 * M)
	a = a[1:N + 1][::-1]
	Z = (L + 1j * zz) / (L - 1j * zz)
	pz = np.polyval(a, Z)
	w = 2 * pz / (L - 1j * zz) ** 2 + (1 / np.sqrt(np.pi)) / (L - 1j * zz)
	out = np.where(neg, 2 * np.exp(-z * z) - w, w)
	return out


def ground_q(f, sin_psi, sigma, r2=None):
	"""The ground's spherical-wave reflection coefficient Q = Rp + (1 - Rp) F(w): Delany-Bazley impedance from
	the flow resistivity sigma (kPa s/m2; grass about 200, snow 20, sand 400, water and rock hard), the plane-wave
	coefficient Rp, and the ground wave F(w) of the numerical distance w (Attenborough, Li and Horoshenkov, ch. 2).
	It is the ground wave that makes the dip far over grass or snow, where a plane-wave sum would not."""
	f = np.maximum(np.asarray(f, float), 10.0)
	X = f / sigma   # (the form with sigma in kPa s/m2)
	# (worked in the exp(-iwt) convention the ground-wave formula is written in, then conjugated to the
	# exp(+iwt) one the rest of this file filters with)
	Z = 1 + 9.08 * X ** -0.75 + 1j * 11.9 * X ** -0.73
	beta = 1 / Z
	Rp = (sin_psi - beta) / (sin_psi + beta)
	if r2 is None:
		return np.conj(Rp)
	k = 2 * np.pi * f / C
	w = np.sqrt(0.5j * k * r2) * (sin_psi + beta)
	F = 1 + 1j * np.sqrt(np.pi) * w * _wofz(w)
	return np.conj(Rp + (1 - Rp) * F)


GROUNDS = {"grass": 200.0, "sand": 400.0, "forest": 60.0, "concrete": 20000.0, "snow": 20.0, "water": 2.0e6, "rock": 5000.0}


def weather_db(f, r, kind, hs=1.5, hr=1.6):
	"""What the wind and temperature do over the ground, in dB (positive louder), by distance and frequency.
	Sound speed rising with height (downwind, or a night inversion) bends sound back down: the ground dip fills
	and far shots carry, a few dB more. Sound speed falling with height (upwind, or a hot day) bends it up, and
	past a shadow distance the listener is in a shadow zone the sound reaches only by diffraction and scattering:
	tens of dB less, most at the highs (Embleton 1996; Attenborough, Li and Horoshenkov, Predicting Outdoor Sound).
	Shadow distance r_s = sqrt(2 Rc) (sqrt(hs) + sqrt(hr)), Rc = c / (dc/dz), dc/dz about 0.1 /s for a moderate wind."""
	f = np.asarray(f, float)
	if kind in ("downwind", "night"):
		gain = 4.0 if kind == "downwind" else 6.0
		ramp = np.clip((r - 50.0) / 250.0, 0.0, 1.0)
		return gain * ramp * (0.6 + 0.4 * np.exp(-((np.log2(np.maximum(f, 1)) - np.log2(500)) ** 2) / 2))
	if kind == "upwind":
		rc = C / 0.1
		rs = np.sqrt(2 * rc) * (np.sqrt(hs) + np.sqrt(hr))
		if r <= rs:
			return np.zeros_like(f)
		depth = np.minimum(28.0, 9.0 * (r / rs - 1.0) ** 0.6 * (np.maximum(f, 50) / 500.0) ** 0.33 + 5.0)
		return -depth
	return np.zeros_like(f)


def turb_coherence(f, r, mu2=8.0e-7, L=1.1):
	"""How coherent the ground-bounced sound still is with the direct sound after r metres of turbulent air.
	Eddies (mean-square refractive index fluctuation mu2, outer scale L) jitter the phase between the two paths,
	so far off, and the higher the note, the less they cancel: the deep ground dip of a still, flat model fills
	in, as measurements of shots at 0.5-2 km show (Daigle et al. 1983; Attenborough, Li and Horoshenkov ch. 6).
	mu2 = 3e-7 (weak, an ordinary day) puts the model on the measured ranges at which shots fall to 65 dB LAImax
	(Paakkonen 2008: a pistol about 1 km ahead, a shotgun about 2 km ahead and 1.4 km to the side; here 67, 65
	and 65 dB(A))."""
	k = 2 * np.pi * np.asarray(f, float) / C
	return np.exp(-0.5 * np.sqrt(np.pi) * mu2 * k * k * r * L)


def ground_path(f, R, r):
	"""The direct sound plus its ground bounce R (complex, with its delay), the bounce only partly coherent
	(turbulence): the coherent sum keeps its phase, the incoherent share adds energy without cancelling."""
	Cf = turb_coherence(f, r)
	H = 1 + Cf * R
	mag = np.sqrt(np.abs(H) ** 2 + (1 - Cf ** 2) * np.abs(R) ** 2)
	return mag * np.exp(1j * np.angle(H))


def maekawa(f, delta):
	"""A barrier's dB loss for path difference delta (m)."""
	N = 2 * delta * f / C
	return np.minimum(10 * np.log10(3 + 20 * N), 24.0)


def wall_tl(f, kg_m2, leak):
	"""A wall's loss: the mass law, with what leaks through gaps, shutters and doors."""
	tl = np.clip(20 * np.log10(kg_m2 * np.maximum(f, 20)) - 47.0, 3.0, 70.0)
	tau = (1 - leak) * 10 ** (-tl / 10) + leak
	return -10 * np.log10(tau)


# ------------------------------------------------------------------ places

ECHO_TRIM_DB = -4.0  # the echoes' level against the side blast (set so a pistol's stay as they were)

ROOMS = {
	# size (m), reflection (pressure) of its surfaces, RT60 low / mid / high (s)
	# (RT60s for rooms as Brelm has them: broken windows, a doorway, rubble and dust, not sealed and bare;
	# a sealed bare concrete box would ring for 3-5 s, a furnished one under half a second)
	"concrete_room": {"size": (4.0, 5.0, 2.8), "refl": 0.90, "rt": (1.1, 0.9, 0.55)},
	"wood_room":     {"size": (4.5, 5.5, 2.6), "refl": 0.80, "rt": (0.75, 0.55, 0.4)},
	# (a rough-walled hall or cave: the rock's roughness scatters and the openings let it out; 1.5-2.5 s, as
	# measured in show caves and large ruined halls, not a cathedral's 4-5 s)
	"stone_hall":    {"size": (14.0, 30.0, 8.0), "refl": 0.88, "rt": (2.0, 1.7, 1.0)},
}
OUTDOORS = {
	# the far echoes: [(seconds, dB under the direct at 1 m-equivalent, lowpass Hz)], and the diffuse tail
	"open":   {"scatter_db": -27, "ground": "grass", "echoes": [(0.35, -34, 2200), (0.9, -38, 1500), (1.6, -44, 900)], "tail_db": -44, "tail_rt": 1.6, "tail_hz": 1500},
	"desert": {"scatter_db": -32, "ground": "sand", "echoes": [(1.3, -42, 1200), (2.4, -50, 700)], "tail_db": -52, "tail_rt": 1.2, "tail_hz": 1000},
	"forest": {"scatter_db": -23, "ground": "forest", "echoes": [(0.12, -32, 3500)], "tail_db": -32, "tail_rt": 1.6, "tail_hz": 2500},
	"valley": {"scatter_db": -26, "ground": "grass", "echoes": [(0.45, -30, 2500), (0.9, -33, 1800), (1.35, -37, 1200), (1.9, -41, 900), (2.6, -46, 700)],
		"tail_db": -40, "tail_rt": 2.8, "tail_hz": 1400},
}


def three_band_tail(n, rt, rng, onset_s, hz=(400, 3000), weights=(1.0, 1.0, 1.0)):
	"""A diffuse tail: noise whose lows, mids and highs die at their own RT60 (each band at its weight)."""
	t = np.arange(n) / SR
	out = np.zeros(n)
	for k, r in enumerate(rt):
		x = noise(n, rng) * np.exp(-6.91 * t / r)
		if k == 0:
			x = lp(x, hz[0])[:n]
		elif k == 1:
			x = hp(lp(x, hz[1]), hz[0])[:n]
		else:
			x = hp(x, hz[1])[:n]
		out += x * weights[k]
	ramp = np.clip((t - onset_s) / 0.02, 0, 1)
	return out * ramp


def room_ir(room, src, bore, ear, dir_fn, rng, dur=None, order=9):
	"""A shoebox room by image sources (each with the muzzle's directivity toward the ear), then a diffuse tail
	matched to the last of them. Returns an IR in 1/m units (the direct path included)."""
	Lx, Ly, Lz = room["size"]
	R = room["refl"]
	dur = dur or max(room["rt"]) * 1.1
	n = int(SR * dur)
	h = np.zeros(n)
	rng_i = np.arange(-order, order + 1)
	src = np.asarray(src, float)
	ear = np.asarray(ear, float)
	bore = np.asarray(bore, float)
	for nx in rng_i:
		for ny in rng_i:
			nz = np.arange(-order, order + 1)
			def img(nn, s, L):
				return np.where(nn % 2 == 0, nn * L + s, (nn + 1) * L - s), np.where(nn % 2 == 0, 1.0, -1.0)
			ix, sx = img(nx, src[0], Lx)
			iy, sy = img(ny, src[1], Ly)
			iz, sz = img(nz, src[2], Lz)
			refl = abs(nx) + abs(ny) + np.abs(nz)
			px = np.full(nz.shape, ix)
			py = np.full(nz.shape, iy)
			v = np.stack([ear[0] - px, ear[1] - py, ear[2] - iz], 1)
			dist = np.linalg.norm(v, axis=1)
			b = np.stack([np.full(nz.shape, bore[0] * sx), np.full(nz.shape, bore[1] * sy), bore[2] * sz], 1)
			cosphi = np.sum(v * b, 1) / np.maximum(dist, 1e-6)
			phi = np.degrees(np.arccos(np.clip(cosphi, -1, 1)))
			g = R ** refl * 10 ** (dir_fn(phi) / 20) / np.maximum(dist, 0.3)
			idx = np.round(dist / C * SR).astype(int)
			ok = idx < n
			np.add.at(h, idx[ok], g[ok])
	# The diffuse tail past the images' reach, matched to their energy around 30-45 ms
	t_img = order * min(Lx, Ly, Lz) / C
	onset = min(0.045, t_img * 0.8)
	tail = three_band_tail(n, room["rt"], rng, onset)
	a, b2 = int(SR * onset), int(SR * (onset + 0.015))
	e_img = np.sum(h[a:b2] ** 2)
	e_tail = np.sum(tail[a:b2] ** 2) + 1e-20
	tail *= np.sqrt(e_img / e_tail)
	h[a:] = tail[a:] + h[a:] * 0.5
	return h


# ------------------------------------------------------------------ putting a shot at an ear

def render(gun, barrel=None, device="bare", place_kind="open", listener=(-0.6, 0.0), facing_deg=0.0,
		obstacle=None, protect=None, ambient=None, seed=1, dur=2.4, first_round=False, shots=None, _cal=False,
		ground=None, ridge=None, weather="neutral", heights=(1.5, 1.6), brass=True):
	"""One shot (or a string: shots = list of start times) heard by a listener.

	listener: (x, y) in metres from the muzzle, x down the bore, y to the side. (-ear_m, 0) is the shooter.
	ground: the ground between (a GROUNDS key), else the place's own.
	ridge: (height above the line of sight, m; distance from the shooter, m): a hill or ridge in the way.
	weather: "neutral", "downwind", "upwind" or "night" (a temperature inversion): see weather_db.
	heights: the muzzle's and the far listener's heights above the ground (m).
	place_kind: an OUTDOORS key or a ROOMS key.
	obstacle: None, ("rock", path difference m), ("wall", kg/m2, leak fraction, room inside).
	protect: None or a dict from PROTECTION.
	ambient: an array of pascals to lay under the shot (lifted for the listener, see preview).
	Returns (pascals at the eardrum, info)."""
	rng = np.random.default_rng(seed)
	row = gun_info(gun, barrel)
	row["key"] = gun
	row["rear_cal"] = 0.0 if _cal else calibrate(gun)
	n = int(SR * dur)
	shooter = listener is None or (listener[0] < 0 and abs(listener[1]) < 0.3)
	if shooter:
		ear = np.array([-row["ear_now_m"], 0.0])
		# the ear is a little up and to the side of the bore
		r = row["ear_now_m"]
		phi = 168.0
	else:
		ear = np.array(listener, float)
		r = float(np.hypot(*ear))
		phi = float(np.degrees(np.arctan2(abs(ear[1]), ear[0])))
	info = {"gun": gun, "round": row["round"], "barrel_in": round(row["barrel_now_in"], 1), "v_ms": round(row["v_ms"]),
		"device": device, "place": place_kind, "r_m": round(r, 1)}

	dir_fn = lambda ph: (-row["dir_db"] * (1 - np.cos(np.radians(ph))) / 2)
	src_wave, L1 = blast_at(row, device, phi, rng, first_round)
	info["blast_1m_db"] = round(L1, 1)
	out = np.zeros(n)
	out2 = np.zeros((2, n))   # the same, as the two ears hear it
	crack2 = np.zeros((2, n))   # the bullet's crack alone (within out2 too)
	times = shots or [0.05]
	# Where things are, as the listener's head is turned: the shooter looks down the bore; anyone else faces
	# the shooter. Degrees, positive to the right.
	az_src = 3.0 if shooter else 0.0
	floor = "concrete" if is_room_kind(place_kind) else (ground or OUTDOORS.get(place_kind, {}).get("ground", "grass"))

	is_room = place_kind in ROOMS
	L_side = blast_at(row, device, 90.0, np.random.default_rng(0))[1]
	for si, t0 in enumerate(times):
		rng_s = np.random.default_rng(seed * 100 + si)
		w, _ = blast_at(row, device, phi, rng_s, first_round and si == 0)
		if is_room:
			room = ROOMS[place_kind]
			Lx, Ly, Lz = room["size"]
			# the shooter stands a third of the way in, shooting along the long side
			muzzle = np.array([Lx * 0.45, Ly * 0.3, 1.5])
			bore = np.array([0.0, 1.0, 0.0])
			if shooter:
				e3 = muzzle - bore * row["ear_now_m"] + np.array([0.08, 0, 0.1])
			else:
				e3 = np.array([muzzle[0] + ear[1], muzzle[1] + ear[0], 1.6])
			# the IR carries the directivity per path, so the blast goes in as it is to the side
			w_side, _ = blast_at(row, device, 90.0, rng_s, first_round and si == 0)

			def dir_rel(ph):
				cr = (1 - np.cos(np.radians(ph))) / 2
				return dir_fn(ph) - dir_fn(90.0) + (DEVICES[device]["rear"] - DEVICES[device]["side"]) * (cr - 0.5) \
					+ row["rear_cal"] * cr ** 4 + 2.0 * np.maximum(np.cos(np.radians(ph)), 0)
			h = room_ir(room, muzzle, bore, e3, dir_rel, rng_s, dur=dur)
			y = conv(w_side, h)
		else:
			od = OUTDOORS[place_kind]
			sigma = GROUNDS[ground or od["ground"]]
			hs, hr = (1.5, 1.62) if shooter else heights
			rd = max(r, 0.1)
			rr = np.hypot(rd, hs + hr)
			rdir = np.hypot(rd, hr - hs)
			sin_psi = (hs + hr) / rr
			delay = (rr - rdir) / C
			# Spreading and the air on the direct path (minimum phase, causal), then the ground's reflection as the
			# complex reflection coefficient of that ground (its dip where the two paths cancel), a little later
			fdist = rdir
			y = minphase_filter(w, lambda f: (1 / fdist) * 10 ** (-air_absorption(f) * fdist / 20), 0.05)
			yy = np.zeros(len(y) + int(SR * 0.05))
			yy[:len(y)] = y
			N = _nfft(len(yy))
			f = np.fft.rfftfreq(N, 1 / SR)
			Q = ground_q(f, sin_psi, sigma, rr)
			R = Q * (rdir / rr) * 10 ** (-air_absorption(f) * (rr - rdir) / 20) * np.exp(-2j * np.pi * f * delay)
			# real ground is rough: high frequencies come back scattered, not as one mirror
			R *= np.exp(-(f / 6000.0) ** 2 * 0.5) if rd > 5 else 1.0
			Y = np.fft.rfft(yy, N)
			y = np.fft.irfft(Y * ground_path(f, R, rd), N)[:len(yy)]
			# A far shot's blast lengthens and is smeared by the moving air
			if rd > 150:
				sm = int(SR * 0.0004 * np.sqrt(rd / 150))
				k = np.hanning(2 * sm + 1)
				y = np.convolve(y, k / k.sum(), mode="same")
			# The land throws it back: echoes, and a soft tail (relative to the blast 1 m off). Their paths are as
			# long as the direct one give or take the land's own size, so far off they fall with distance as it does
			p1 = pa(L1)
			tail_n = int(SR * (od["tail_rt"] + 0.5))
			env = np.zeros(int(SR * dur))
			for k_e, (te, edb, ehz) in enumerate(od["echoes"]):
				# a hillside or tree line throws it back spread out over a few tens of ms, its highs gone. What
				# reaches the land is the blast in that direction, not toward this listener: the first, the
				# land downrange, gets the blast ahead of the muzzle (a long gun throws it forward more than a
				# pistol, so its echo rolls back louder and, its blast being lower, deeper); the rest come off
				# the land around. edb is set against the side blast.
				ang = 15.0 if k_e == 0 else float(rng_s.uniform(40.0, 140.0))
				we, Le = blast_at(row, device, ang, rng_s)
				we = we * 10 ** ((Le - L_side) / 20) / max(np.max(np.abs(we)), 1e-9) * pa(L_side)
				sl = int(SR * rng_s.uniform(0.04, 0.12))
				scat = noise(sl, rng_s) * np.exp(-np.arange(sl) / (sl / 3.0))
				scat /= np.sqrt(np.sum(scat ** 2))
				ew = lp(conv(we[:int(SR * 0.03)], scat), ehz, 2) * 10 ** ((edb + ECHO_TRIM_DB) / 20) * (C * te) / (r + C * te)
				place(env, ew, te)
			# Rocks, scrub, a ruin or a vehicle within some tens of metres: a scatter of early returns over the
			# first 60 ms (no ground is ever truly empty)
			sc_n = int(SR * 0.09)
			sc = np.zeros(sc_n)
			for k_ in range(48):
				ts = rng_s.uniform(0.005, 0.028) if k_ < 30 else rng_s.uniform(0.028, 0.085)
				sc[int(ts * SR)] += rng_s.uniform(0.3, 1.0) * (0.006 / ts) ** 0.8 * rng_s.choice([1, 1, -1])
			sc = lp(sc, 3500, 1)
			sc *= 10 ** (od.get("scatter_db", -40) / 20) / max(np.max(np.abs(sc)), 1e-9) * 4.0 / (r + 4.0)
			place(env, conv(w[:int(SR * 0.03)], sc), 0.0)
			# what the land scatters back is the blast's own colour, its energy in the mids (trunks, leaves,
			# rocks and scrub scatter the long waves least)
			tail = three_band_tail(tail_n, (od["tail_rt"], od["tail_rt"] * 0.8, od["tail_rt"] * 0.5), rng_s, 0.01,
				weights=(0.3, 1.0, 0.8))
			tail = lp(tail, od["tail_hz"])[:tail_n]
			tail *= p1 * 10 ** (od["tail_db"] / 20) / max(np.max(np.abs(tail)), 1e-9) * 30.0 / (r + 30.0)
			place(env, tail, 0.012)
			if rd > 20:
				# far off, the land's returns come in low over the same ground and air as the blast itself
				Ne = _nfft(len(env))
				fe = np.fft.rfftfreq(Ne, 1 / SR)
				Qe = ground_q(fe, sin_psi, sigma, rr)
				He = ground_path(fe, Qe * (rdir / rr) * np.exp(-2j * np.pi * fe * delay) * np.exp(-(fe / 6000.0) ** 2 * 0.5), rd)
				He *= 10 ** (-air_absorption(fe) * rd / 20)
				env = np.fft.irfft(np.fft.rfft(env, Ne) * He, Ne)[:len(env)]
			y2 = np.zeros(max(len(y), int(SR * dur)))
			y2[:len(y)] += y
			y2[:len(env)] += env
			# What lies between, and the weather over it
			if ridge is not None:
				H, d1 = ridge
				d1 = float(np.clip(d1, 1.0, rd - 1.0))
				dl = np.hypot(d1, H) + np.hypot(rd - d1, H) - rd
				y2 = minphase_filter(y2, lambda f: 10 ** (-maekawa(f, dl) / 20), 0.02)[:len(y2)]
				info["ridge_db_1k"] = round(float(maekawa(np.array([1000.0]), dl)[0]), 1)
			if weather != "neutral":
				y2 = minphase_filter(y2, lambda f: 10 ** (weather_db(f, rd, weather, hs, hr) / 20), 0.02)[:len(y2)]
				info["weather_db_500"] = round(float(weather_db(np.array([500.0]), rd, weather, hs, hr)[0]), 1)
			# shift: the blast arrives after travelling
			y = np.concatenate([np.zeros(int(rd / C * SR)), y2])[:len(y2)]
		# An obstacle between: a rock bends the sound over (Maekawa), a wall takes it by its mass and gaps
		if obstacle:
			if obstacle[0] == "rock":
				dl = obstacle[1]
				y = minphase_filter(y, lambda f: 10 ** (-maekawa(f, dl) / 20), 0.02)[:len(y)]
			elif obstacle[0] == "wall":
				_, m, leak, inside = obstacle
				y = minphase_filter(y, lambda f: 10 ** (-wall_tl(f, m, leak) / 20), 0.02)[:len(y)]
				if inside:
					hroom = room_ir(ROOMS[inside], (1.0, 2.0, 1.5), (0, 1, 0), (3.0, 3.5, 1.6), lambda ph: ph * 0, rng_s, dur=1.2, order=5)
					hroom /= np.max(np.abs(hroom))
					hroom[0] += 0.0
					y = conv(y, hroom * 0.7)[:len(y)]
		if shooter:
			# each ear gets its own scatter off the hands, arms, chest and gun (they are 17 cm apart, and a few
			# centimetres decorrelate a dense scatter above a few hundred Hz), so the shot fills the head
			nfL = near_field(row, w / r, rng_s)
			nfR = near_field(row, w / r, rng_s)
			place(out, 0.5 * (nfL + nfR), t0)
			place2(out2, np.stack([nfL, nfR]), t0)
		place(out, y, t0)
		# at the shooter only the first millisecond is the blast's front; what follows is the jet's turbulence,
		# the ground and the near scatter, from all round and different at each ear
		place2(out2, spatial(y, az_src, rng_s, direct_ms=1.5 if shooter else 6.0), t0)

		# The bullet's crack, for a listener it can reach: emitted where the Mach cone meets them
		if not shooter and gun in SOUND:
			cr = crack_for(row, ear, rng_s)
			if cr is not None:
				cw, t_arr, dp, T, x_e, M = cr
				info.setdefault("crack_db", round(spl(np.array([dp])), 1))
				info.setdefault("crack_us", round(T * 1e6))
				info.setdefault("crack_ahead_ms", round((ear[0] ** 2 + ear[1] ** 2) ** 0.5 / C * 1000 - t_arr * 1000, 1))
				if obstacle:
					if obstacle[0] == "rock":
						cw = minphase_filter(cw, lambda f: 10 ** (-maekawa(f, obstacle[1]) / 20), 0.02)
					else:
						cw = minphase_filter(cw, lambda f: 10 ** (-wall_tl(f, obstacle[1], obstacle[2]) / 20), 0.02)
				place(out, cw, t0 + t_arr)
				# it comes from where the cone left the bullet's line: off to the side the line passes
				lateral = -np.sign(ear[1] if abs(ear[1]) > 1e-6 else 1.0)
				az_c = float(np.degrees(np.arctan2(lateral * max(abs(ear[1]), 0.5), max(ear[0] - x_e, 0.1))))
				c2 = spatial(cw, az_c, rng_s, direct_ms=2.0)
				place2(out2, c2, t0 + t_arr)
				place2(crack2, c2, t0 + t_arr)
		# (0.53 playtest) Through a can the shooter still hears the bullet: its Mach cone sweeps the ground ahead, and
		# the rough ground, scrub and stones throw the snap back, a ragged crackle in the first tenth of a second
		# after the shot. With the blast 25 dB down it is a good part of what a suppressed supersonic rifle sounds
		# like from behind it (bare, the blast buries it, so only the can's takes carry it).
		if shooter and DEVICES[device].get("can") and not is_room and gun in SOUND and not row.get("pellets"):
			bs = back_scatter(row, floor, rng_s)
			if bs is not None:
				place(out, bs[0] + bs[1], t0)
				c2 = np.stack([bs[0], bs[1]])
				place2(out2, c2, t0)
				place2(crack2, c2, t0)
		# The action, heard by the shooter right by the cheek (and faintly by anyone near)
		if row["action"]:
			edb = max(e for _, _, e in row["action"])
			mech, fall = gunmech.mechanism(gun, rng_s, floor)
			a = mech * pa(edb) * (row["ear_now_m"] / max(r, row["ear_now_m"]))
			if is_room:
				a = a + conv(a, np.r_[np.zeros(int(SR * 0.004)), 0.4, np.zeros(int(SR * 0.009)), 0.3])[:len(a)]
			ta = t0 + (r / C if not shooter else 0)
			place(out, a, ta)
			place2(out2, pan(a, 50.0 if shooter else az_src), ta)
			if fall is not None and shooter and brass:   # (the game plays its own, where the case lands)
				b = fall * pa(78.0 if floor in ("concrete", "stone", "rock") else 62.0)
				place(out, b, t0)
				place2(out2, pan(b, 30.0), t0)
	info["peak_db"] = round(spl(out), 1)
	if ambient is not None:
		info["ambient"] = True
	info["_stereo"] = out2
	info["_crack2"] = crack2
	return out, info, row


def is_room_kind(k):
	return k in ROOMS


# ------------------------------------------------------------------ two ears

HEAD_R = 0.0875


def pan(x, az):
	"""A sound from az degrees (right positive) at the two ears: the far ear hears it later (Woodworth) and
	shadowed by the head (its highs cut, more the further round)."""
	th = np.radians(min(abs(az), 90.0))
	itd = HEAD_R / C * (th + np.sin(th))
	s = np.sin(th)
	near = minphase_filter(x, lambda f: 1 + (10 ** (3 * s / 20) - 1) / (1 + (2000 / np.maximum(f, 1)) ** 2), 0.01)[:len(x)]
	far = minphase_filter(x, lambda f: (10 ** (-2 * s / 20)) * (1 - (1 - 10 ** (-12 * s / 20)) / (1 + (1500 / np.maximum(f, 1)) ** 2)), 0.01)[:len(x)]
	d = int(round(itd * SR))
	far = np.r_[np.zeros(d), far][:len(x)]
	L, R = (far, near) if az >= 0 else (near, far)
	return np.stack([L, R])


def diffuser(rng, ms=18.0):
	"""A short velvet-noise burst: convolved with a sound's late part it gives each ear its own version."""
	n = int(SR * ms / 1000)
	h = np.zeros(n)
	for i in range(0, n, 24):
		h[i + rng.integers(0, 24) if i + 24 < n else i] = rng.choice([-1, 1]) * np.exp(-3.0 * i / n)
	return h / np.sqrt(np.sum(h ** 2))


def spatial(y, az, rng, direct_ms=6.0):
	"""A sound's first milliseconds come from its direction; what follows (reflections, the land, the room)
	arrives from all round, each ear hearing it differently."""
	nz = np.flatnonzero(np.abs(y) > np.max(np.abs(y)) * 1e-3)
	i0 = int(nz[0]) if len(nz) else 0
	k = i0 + int(SR * direct_ms / 1000)
	fade = np.clip((np.arange(len(y)) - k) / (SR * 0.003), 0, 1)
	direct = y * (1 - fade)
	late = y * fade
	out = pan(direct, az)
	if np.any(late):
		mid = late * 0.55
		for c in range(2):
			out[c] += mid + conv(late, diffuser(rng)) [:len(y)] * 0.65
	return out


def place2(buf, x2, at_s):
	i = int(round(at_s * SR))
	if i >= buf.shape[1]:
		return
	m = min(x2.shape[1], buf.shape[1] - i)
	buf[:, i:i + m] += x2[:, :m]


def near_field(row, w_ear, rng):
	"""What the shooter alone hears on top of the blast: its reflections off their own hands, arms, chest, face
	and the gun within the first few milliseconds, and the shot's jolt carried through the gun into the hand,
	shoulder and cheekbone (bone conduction).

	Bodies are many small curved surfaces, not a few mirrors, so the reflections come as a dense, soft scatter
	(a few discrete taps would comb-filter the shot into a tube's colour). The jolt is a broadband thud, the
	gun-hand-skull system being heavily damped, not a set of ringing tones."""
	handgun = row["ear_back"] is None
	n = int(SR * 0.06)
	h = np.zeros(n)
	# from the hands and gun at once to the chest, the arms' length off, and the ground and legs below: paths
	# up to about 3 m longer than the direct one, so 9 ms for a pistol held out, 6 ms for a long gun shouldered
	span = 0.009 if handgun else 0.006
	for i in range(90):
		t = 0.0002 + span * rng.random() ** 1.2
		h[int(t * SR)] += rng.uniform(0.2, 1.0) * rng.choice([1, 1, 1, -1])
	# a hand or an arm is small against a long wave: it scatters the lows hardly at all (Rayleigh), so the
	# scatter is a band, not a boost of the lows (which ninety in-phase taps would otherwise sum into)
	h = hp(lp(h, 2800 if handgun else 2400, 1), 450, 2)
	h *= (0.9 if handgun else 0.7) / np.sqrt(np.sum(h ** 2)) * 0.5
	refl = conv(w_ear, h)[:n]
	# The jolt: the recoil impulse (a few ms) through damped flesh and bone, a soft low thud
	t = np.arange(n) / SR
	peak = float(np.max(np.abs(w_ear)))
	thud = lp(hp(noise(n, rng), 70, 2), 500 if handgun else 380, 2)
	thud *= (1 - np.exp(-t / 0.0008)) * np.exp(-t / (0.005 if handgun else 0.007))

	thud *= peak * 0.04 * (row["charge"] ** 0.3) / max(np.max(np.abs(thud)), 1e-9)
	return refl + thud


_CAL = {}


def calibrate(gun):
	"""How far the directivity model misses the measured level at the shooter's ear (spl_ear) with the stock
	barrel and a bare muzzle, outdoors: put back behind the muzzle, so the shooter hears what was measured."""
	if gun not in _CAL:
		_CAL[gun] = 0.0
		_, info, row = render(gun, place_kind="open", dur=0.3, _cal=True)
		_CAL[gun] = float(row["spl_ear"]) - info["peak_db"]
	return _CAL[gun]


def back_scatter(row, floor, rng, h_b=1.5, x_max=80.0, n_pts=70):
	"""The bullet's crack as the shooter hears it thrown back off the ground ahead (two ears, pascals, from the shot's
	start), or None for a subsonic round. Every patch of ground the cone sweeps, x metres out, is struck by the
	N-wave for a miss of h_b, doubled by the ground; a patch's rough face sends a little of it back, falling as
	1/x (SIGMA: how much, by the ground). It reaches the shooter when the cone got there plus x/C back."""
	d = row["dia_mm"] / 1000.0
	l = row["len_mm"] / 1000.0
	sigma = {"grass": 0.12, "dirt": 0.2, "gravel": 0.25, "rock": 0.35, "stone": 0.35, "concrete": 0.3,
		"sand": 0.15, "snow": 0.08}.get(floor, 0.18)
	n = int(SR * 0.4)
	out = np.zeros((2, n))
	hit = False
	for k in range(n_pts):
		x = 2.0 + (x_max - 2.0) * (k + rng.uniform(0, 1)) / n_pts
		v, _ = flight(row, x)
		M = v / C
		if M <= 1.05:
			break
		x_e = max(x - h_b / np.sqrt(M * M - 1), 0.3)
		v_e, t_e = flight(row, x_e)
		M_e = v_e / C
		cw = crack_wave(M_e, d, l, h_b)
		if cw is None:
			continue
		w, dp, T = cw
		R = h_b * M_e / np.sqrt(M_e * M_e - 1)
		t = t_e + R / C + np.hypot(x, 1.6) / C
		g = 2.0 * sigma * rng.uniform(0.4, 1.0) / np.hypot(x, 1.6) * rng.choice([1, 1, -1])
		wk = lp(w, 7000 - 40 * x, 1) * g   # the far patches' snaps come back softer
		# off to one side or the other of the line: a little louder in the nearer ear
		side = rng.uniform(-1, 1)
		place(out[0], wk * (1 + 0.3 * side), t)
		place(out[1], wk * (1 - 0.3 * side), t + 0.0002 * side)
		hit = True
	return out if hit else None


def crack_for(row, ear, rng):
	"""The crack a listener at ear (x down the bore, y aside) hears, or None. Bullets fly at muzzle height; the
	miss distance is the listener's offset from the line (at least half a metre: a head's width off)."""
	x_l, y_l = float(ear[0]), max(abs(float(ear[1])), 0.5)
	d = row["dia_mm"] / 1000.0
	l = row["len_mm"] / 1000.0
	x_e = x_l
	for _ in range(6):
		v, _ = flight(row, max(x_e, 0))
		M = v / C
		if M <= 1.0:
			return None
		x_e = x_l - y_l / np.sqrt(M * M - 1)
	if x_e < 0.5:
		return None
	v, t_e = flight(row, x_e)
	M = v / C
	if M <= 1.02:
		return None
	R = y_l * M / np.sqrt(M * M - 1)
	t_arr = t_e + R / C
	cw = crack_wave(M, d, l, y_l)
	if cw is None:
		return None
	w, dp, T = cw
	pel = row.get("pellets")
	buf = np.zeros(int(SR * 0.03))
	if pel:
		# a spread of pellets: nine small cracks a little apart, each a sphere's (shorter and blunter)
		for k in range(pel):
			wk, _, _ = crack_wave(M * rng.uniform(0.97, 1.0), d, l, y_l + rng.uniform(-0.3, 0.6))
			place(buf, wk * 0.8, 0.001 + rng.uniform(0, 0.0025))
	else:
		place(buf, w, 0.001)
	# The ground's bounce of the crack: a shock reflects off the ground in phase (pressure doubles on hard
	# ground; grass takes some, and the highs), from about the bullet's height and the listener's
	h_b, h_l = 1.5, 1.6
	d_ref = (np.hypot(R, h_b + h_l) - np.hypot(R, h_l - h_b)) / C
	place(buf, lp(buf[:int(SR * 0.006)].copy(), 6000, 1) * 0.6, d_ref)
	# and the land throws it back: the snap rings off rocks, scrub and the ground around for a few tens of ms,
	# then a soft tail (relative to the crack itself)
	sc = np.zeros(int(SR * 0.05))
	for k in range(30):
		ts = rng.uniform(0.002, 0.012) if k < 20 else rng.uniform(0.012, 0.045)
		sc[int(ts * SR)] += rng.uniform(0.3, 1.0) * (0.002 / ts) ** 1.0 * rng.choice([1, 1, -1])
	sc = lp(sc, 5000, 1)
	sc *= 0.07 / max(np.max(np.abs(sc)), 1e-9)
	n2 = int(SR * 0.6)
	out = np.zeros(n2)
	out[:len(buf)] += buf
	place(out, conv(buf[:int(SR * 0.008)], sc), 0.0)
	tl = int(SR * 0.5)
	tail = lp(noise(tl, rng), 2500, 2) * np.exp(-np.arange(tl) / (SR * 0.06)) * (1 - np.exp(-np.arange(tl) / (SR * 0.01)))
	tail *= dp * 0.005 / max(np.max(np.abs(tail)), 1e-9)
	place(out, tail, 0.004)
	return out, t_arr - 0.001, dp, T, x_e, M


# ------------------------------------------------------------------ the ears

## Octave-band attenuation (dB) at 125 Hz-8 kHz, as worn by the game's Ears pieces (world/warms.gd "att")
ATT_HZ = np.array([125, 250, 500, 1000, 2000, 4000, 8000], float)
PROTECTION = {
	"cotton":   {"name": "Cotton Plugs", "att": [3, 4, 5, 7, 10, 13, 15]},
	"foam":     {"name": "Earplugs (foam)", "att": [24, 26, 30, 30, 34, 43, 42]},
	# (muffs against a gunshot, not steady noise: under 400 Hz a cup gives under 10 dB on an impulse, its
	# volume and seal yielding to the shock; Murphy et al., Canadian Audiologist, firearm impulse IIL)
	"muffs":    {"name": "Earmuffs", "att": [9, 14, 30, 38, 35, 42, 40]},
	"electronic": {"name": "Electronic Earmuffs", "att": [8, 11, 21, 28, 32, 36, 37],
		"mic": {"lo": 150.0, "hi": 6000.0, "gain_db": 4.0, "ceiling_db": 82.0, "attack_s": 0.0005, "release_s": 0.08}},
	"double":   {"name": "Foam plugs under muffs", "att": "foam+muffs"},
}
## Past about 40-50 dB the skull carries sound around any protection (bone conduction): double protection
## cannot add more than this, band by band (Berger, Kieper and Gauger 2003, rounded).
BONE_LIMIT = [42, 46, 51, 47, 42, 47, 50]


def att_of(prot):
	a = prot["att"]
	if a == "foam+muffs":
		f, m = np.array(PROTECTION["foam"]["att"], float), np.array(PROTECTION["muffs"]["att"], float)
		# the two add, less what they share, and never past the bone's limit
		tot = np.maximum(f, m) + 0.5 * np.minimum(f, m)
		return np.minimum(tot, BONE_LIMIT)
	return np.array(a, float)


## A muff's seal broken by a rifle's stock under the cheek (or by glasses' arms): with a leak, a muff's impulse
## attenuation falls from about 27-30 dB to 13-15 dB, all of it in the mids and highs (Murphy et al., the
## effect of shooting glasses on earmuff attenuation with firearm impulses). The cap, band by band.
LEAK_CAP = [8, 10, 12, 13, 14, 15, 15]


def through_protection(x, prot, leak=None):
	"""What the eardrum gets through passive protection (a linear filter: foam and cups stay linear at gunshot
	levels). leak: for two ears, the index of the ear whose muff the stock's cheek weld lifts (1, the right, for
	a right-handed shooter with a long gun)."""
	if prot is None:
		return x
	if np.ndim(x) == 2:
		return np.stack([through_protection(c, prot, leak="this" if leak == k else None) for k, c in enumerate(x)])
	a = att_of(prot)
	if leak == "this" and "uffs" in prot["name"]:
		if prot["att"] == "foam+muffs":
			f = np.array(PROTECTION["foam"]["att"], float)
			m = np.minimum(np.array(PROTECTION["muffs"]["att"], float), LEAK_CAP)
			a = np.minimum(np.maximum(f, m) + 0.5 * np.minimum(f, m), BONE_LIMIT)
		else:
			a = np.minimum(a, LEAK_CAP)
	return minphase_filter(x, lambda f: 10 ** (-np.interp(np.log2(np.maximum(f, 20)), np.log2(ATT_HZ), a) * np.where(f < 125, 0.8 + 0.2 * f / 125, 1) / 20), 0.02)[:len(x)]


def mic_path(x, mic):
	"""The electronic pair's microphone line: its band, its gain, and its limiter, which holds the output under
	about 82 dB SPL with a fast attack and lets go over a tenth of a second. Returns (line out, gain curve)."""
	if np.ndim(x) == 2:
		r = [mic_path(c, mic) for c in x]
		return np.stack([a for a, _ in r]), np.stack([g for _, g in r])
	y = hp(lp(x, mic["hi"], 2), mic["lo"], 2)[:len(x)] * 10 ** (mic["gain_db"] / 20)
	ceil = pa(mic["ceiling_db"]) * 1.41
	env = 0.0
	g = np.ones(len(y))
	a_att = 1 - np.exp(-1 / (mic["attack_s"] * SR))
	a_rel = 1 - np.exp(-1 / (mic["release_s"] * SR))
	ay = np.abs(y)
	cur = 1.0
	for i in range(len(y)):
		want = min(1.0, ceil / max(ay[i], 1e-12))
		if want < cur:
			cur += (want - cur) * a_att
		else:
			cur += (want - cur) * a_rel
		g[i] = cur
	return np.clip(y * g, -ceil, ceil), g


# ------------------------------------------------------------------ out to a file

def limiter(x, ceiling=0.891, look_ms=1.5, release_ms=60.0):
	"""A lookahead peak limiter (both channels linked): the gain starts down 1.5 ms before a peak and comes back
	over about 60 ms, so a peak too sharp for any speaker is lowered smoothly instead of clipped. Detects on a
	4x oversampled copy so peaks between samples count too."""
	x = np.atleast_2d(x)
	n = x.shape[1]
	N = 1 << int(np.ceil(np.log2(n)))
	up = np.stack([np.fft.irfft(np.r_[np.fft.rfft(c, N), np.zeros(3 * N // 2)], 4 * N)[:4 * n] * 4 for c in x])
	pk = np.max(np.abs(up), 0).reshape(n, 4).max(1)
	want = np.minimum(1.0, ceiling / np.maximum(pk, 1e-12))
	la = int(SR * look_ms / 1000)
	# the lowest gain wanted over the coming lookahead, then ramped
	from numpy.lib.stride_tricks import sliding_window_view
	padw = np.r_[want, np.ones(la)]
	g_min = sliding_window_view(padw, la + 1).min(1)[:n]
	k = np.ones(la + 1) / (la + 1)
	g_att = np.convolve(np.r_[np.ones(la), g_min], k, "valid")[:n]
	a = np.exp(-1.0 / (SR * release_ms / 1000))
	g = np.empty(n)
	cur = 1.0
	for i in range(n):
		v = g_att[i]
		cur = v if v < cur else v + (cur - v) * a
		g[i] = cur
	y = x * g
	return np.clip(y, -1, 1), float(20 * np.log10(np.min(g)))


def ear_compress(p, depth_db=22.0, ratio=8.0, keep=0.85, pivot_db=145.0, hold_db=20.0, crack=None):
	"""How loud a shot is to the ear, not how much pressure it carries. The cochlea grows compressively at high
	levels (the basilar membrane gives roughly 0.2-0.3 dB per dB above about 40-60 dB, Ruggero et al. 1997), and
	loudness is summed over tens of milliseconds (temporal integration), so to the ear a gunshot is the dense
	first milliseconds of blast, jet, ground bounce and reflections, not its sub-millisecond spike. No speaker can
	play 160 dB, so this plays a shot as the ear weighs it:

	  - the spike is held to within about 9 dB of the body that follows it;
	  - the body: for as long as the shot stays within hold_db of its loudest millisecond (its own dense part:
	    longer for a bigger charge, a brake or a room), everything within depth_db of its peak is brought
	    together by ratio and let go fast, so that part plays as one solid hit. This is the plateau a close
	    recording of a real shot has, and why it sounds punchy;
	  - then the let-go slows to 150 ms (the ear's integration time), so the tail is not lifted after it: the
	    hit ends in a cliff, as it does to the ear;
	  - the acoustic reflex takes the lows of what follows down, after about 30 ms (below);
	  - its level: the shot's peak then lands at pivot + keep x (peak - pivot), so a louder round stays louder,
	    by 85 % of its dB (a bigger round plainly louder, as it is).

	A bullet's crack (crack, same shape as p) is a separate sound that is a fraction of a millisecond long: it
	is not squeezed with the blast (that would spread it into a hiss) but laid on top at its own level, mapped
	the same way. Works on pascals (mono or two ears, linked)."""
	x = np.atleast_2d(p).astype(float)
	if crack is not None:
		x = x - np.atleast_2d(crack)
	Lp = spl(x)
	n = x.shape[1]
	k = int(SR * 0.001)
	e1 = np.sqrt(np.convolve(np.mean(x ** 2, 0), np.ones(k) / k, "same") * 2.0)
	L1 = 20 * np.log10(np.maximum(e1, 1e-9) / PREF)
	top = float(np.max(L1))
	i_top = int(np.argmax(L1))
	w = L1[i_top:i_top + int(SR * 0.06)]
	above = np.flatnonzero(w > top - hold_db)
	i_end = i_top + (int(above[-1]) if len(above) else 0)
	i_end = int(np.clip(i_end, i_top + int(SR * 0.004), min(i_top + int(SR * 0.035), n - 1)))
	rel = np.full(n, 150.0)
	rel[:i_end] = 1.5
	m = min(int(SR * 0.004), n - i_end)
	rel[i_end:i_end + m] = np.linspace(1.5, 150.0, m)
	# peaks, with a half a millisecond's lookahead
	lvl = np.max(np.abs(x), 0)
	la = int(SR * 0.0005)
	lvl = np.maximum(np.r_[lvl[la:], np.zeros(la)], lvl)
	x = x * _gain(lvl, Lp - 9.0, 8.0, 0.03, 1.5)
	lvl = np.max(np.abs(x), 0)
	lvl = np.maximum(np.r_[lvl[la:], np.zeros(la)], lvl)
	y = x * _gain(lvl, Lp - depth_db, ratio, 0.03, rel)
	# The acoustic reflex: past about 130 dB the middle ear's muscles (stapedius) pull in some 25-35 ms after the
	# shot and hold while the sound stays loud, taking up to 10-15 dB off what follows, most below 1-2 kHz
	# (Moller 1974; Borg and Counter 1989). It is why the ring of a room after a close shot is heard quieter
	# than the shot, not as a wash as loud as it.
	depth = float(np.clip((Lp - 130.0) / 2.5, 0.0, 12.0))
	if depth > 0:
		t = (np.arange(n) - i_top) / SR
		on = np.clip((t - 0.03) / 0.06, 0.0, 1.0)
		off = np.exp(-np.maximum(t - 0.6, 0.0) / 0.5)
		r = depth * on * off
		lo = np.stack([lp(c, 1200, 2) for c in y])
		hi = y - lo
		y = lo * 10 ** (-r / 20) + hi * 10 ** (-r / 3 / 20)
	target = pivot_db + keep * (Lp - pivot_db)
	y *= 10 ** ((target - spl(y)) / 20)
	if crack is not None and np.any(crack):
		c = np.atleast_2d(crack).astype(float)
		Lc = spl(c)
		y = y + c * 10 ** ((pivot_db + keep * (Lc - pivot_db) - Lc) / 20)
	return y if np.ndim(p) == 2 else y[0]


def _gain(env_in, thresh_db, ratio, attack_ms, release_ms):
	"""A compressor's gain from a level (pascals), with a release that may change over time (ms, per sample)."""
	n = len(env_in)
	a_a = np.exp(-1.0 / (SR * attack_ms / 1000))
	a_r = np.exp(-1.0 / (SR * np.broadcast_to(release_ms, (n,)) / 1000))
	env = np.empty(n)
	e = 0.0
	for i in range(n):
		v = env_in[i]
		e = v + (e - v) * (a_a if v > e else a_r[i])
		env[i] = e
	L = 20 * np.log10(np.maximum(env, 1e-9) / PREF)
	return 10 ** (-(1 - 1 / ratio) * np.maximum(0.0, L - thresh_db) / 20)


def _comp(x, thresh_db, ratio, attack_ms, release_ms, look_ms):
	"""A linked peak compressor with a little lookahead, on pascals."""
	n = x.shape[1]
	lvl = np.max(np.abs(x), 0)
	la = int(SR * look_ms / 1000)
	if la:
		lvl = np.maximum(np.r_[lvl[la:], np.zeros(la)], lvl)
	a_a = np.exp(-1.0 / (SR * attack_ms / 1000))
	a_r = np.exp(-1.0 / (SR * release_ms / 1000))
	env = np.empty(n)
	e = 0.0
	for i in range(n):
		v = lvl[i]
		e = v + (e - v) * (a_a if v > e else a_r)
		env[i] = e
	L = 20 * np.log10(np.maximum(env, 1e-9) / PREF)
	g_db = -(1 - 1 / ratio) * np.maximum(0.0, L - thresh_db)
	return x * 10 ** (g_db / 20)


## Full scale for each way of listening: pressure as it is (only the limiter between), or as the ear hears it
FS_TRUE = 160.0
FS_EAR = 153.0


def virtual_bass(x, cut=150.0, amount=1.0):
	"""For small speakers that cannot play the lows: the part under cut is turned into its own harmonics (a
	gentle full-wave rectifier makes 2f, 3f, 4f), which the ear hears as the missing low note (the missing
	fundamental), and laid in where the speaker can play it."""
	x = np.atleast_2d(x)
	out = []
	for c in x:
		lo = lp(c, cut, 4)
		h = np.abs(lo) - np.mean(np.abs(lo))
		h = hp(lp(h, cut * 5, 2), cut, 2)
		h *= np.sqrt(np.sum(lo ** 2) / max(np.sum(h ** 2), 1e-20)) * 0.8 * amount
		out.append(hp(c, cut * 0.8, 2) + h)
	return np.stack(out)


def to_digital(p, fs_db=160.0, ceiling=0.891):
	"""Pascals to samples: fs_db dB SPL is full scale (every clip on the same scale, so they keep their true
	proportions), and a lookahead limiter takes any peak over the ceiling (-1 dBFS) down smoothly instead of
	clipping it. Returns (samples, dB the limiter took at most)."""
	x = np.atleast_2d(p) / pa(fs_db)
	return limiter(x, ceiling, 1.5, 100.0)   # (a slow release holds the tail down with the peak)


def save(x, path, fmt="mp3"):
	x = np.atleast_2d(np.clip(x, -1, 1)).astype(np.float32)
	ch = x.shape[0]
	x = np.ascontiguousarray(x.T)
	args = ["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-"]
	if fmt == "mp3":
		args += ["-c:a", "libmp3lame", "-b:a", "320k", path]
	elif fmt == "ogg":
		args += ["-c:a", "libvorbis", "-q:a", "6", path]
	else:
		args += [path]
	subprocess.run(args, input=x.tobytes(), check=True)


def load(path):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
		capture_output=True, check=True).stdout
	return np.frombuffer(raw, np.float32).astype(np.float64)
