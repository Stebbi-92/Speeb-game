"""Code-made bullet impacts: what a round sounds like when it strikes, by what it is (calibre, mass and speed where
it lands) and what it strikes, heard at any distance, indoors or out, through the same air, ground and ear as the
shots (tools/gunsynth.py).

An impact makes sound in a few ways, and each surface is made of those that it has (Richards; Westcott and
Jeyapalan, Impact noise in machinery I and II):
  - the stop itself ("acceleration noise"): the round and what splashes off it are brought to rest in tens of
    microseconds, a sharp click. Richards: a body stopped at once radiates up to half the energy of the air that
    moved with it, less the longer the stop takes beside the time sound needs to cross it.
  - the ring: what is struck vibrates and radiates. A plate's modes (Leissa) are given the bullet's impulse
    (m v and its rebound, over a contact of about its length over its speed), and each mode radiates by its
    radiation efficiency (Maidanik; Crocker and Price) and dies by its damping plus what it radiates.
  - the push: what yields is pushed out as a whole. A bullet's temporary cavity in flesh is a few hundred
    millilitres to litres, opened in about a millisecond and pulsing as it closes (Schyma 2019; the cavity grows
    with the energy left in the body). Tissue does not compress, so the body's skin moves out by that volume and
    radiates as a small pulsating source: p = rho V''(t) / (2 pi r) on the ground. Soil thrown out of a crater
    and a water splash do the same, faster.
  - the break: stone spalls, glass shatters, wood splits, bone cracks: a short burst of broadband noise, and the
    bits thrown out fall back as a patter, each a tiny impact of its own.
  - the bubble: a round into water drags a cavity that pinches off into bubbles, which ring at their Minnaert
    frequency (3.26 kHz / radius in mm), the "plop".
  - a glance: a round that ricochets is bent and tumbles; it whines at twice its tumbling rate (with weaker tones
    from its precession), falling in pitch as the spin dies, and it is shifted by its flight.

Levels are worked out in pascals at 1 m in the open (a surface radiates into a half space). Some coupling factors
are estimates, marked so; they are set to agree with how far hits are heard (hunters hear a hit on game at about
100-250 m when the muzzle doesn't mask it; a steel plate is heard ringing back from 1 km and more).
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gunsynth as G

SR, C = G.SR, G.C
RHO = 1.21
Z0 = RHO * C
P0 = 101325.0


# ------------------------------------------------------------------ the round where it lands

def round_at(gun, x=None, v=None, barrel=None):
	"""The round as it lands: speed v (m/s, else its speed after x metres of flight), mass m (kg), calibre d and
	length l (m), energy E (J) and impulse J (N s). Shotguns: one pellet, and how many there are."""
	row = G.gun_info(gun, barrel)
	if v is None:
		v = float(G.flight(row, x or 0.0)[0])
	m = row["mass_g"] / 1000.0
	pel = 9 if "buck" in row["round"] else 1
	return {"gun": gun, "v": v, "m": m, "d": row["dia_mm"] / 1000.0, "l": row["len_mm"] / 1000.0, "E": 0.5 * m * v * v,
		"J": m * v, "pellets": pel, "round": row["round"], "pen_flesh_m": row["pen_flesh_mm"] / 1000.0,
		"pen_steel_m": row["pen_steel_mm"] / 1000.0 * (v / row["v_ms"]) ** 2, "pen_pine_m": row["pen_pine_mm"] / 1000.0 * (v / row["v_ms"]) ** 1.5}


# ------------------------------------------------------------------ the parts of an impact

def _norm_energy(w, joules, r=1.0):
	"""Scales w so the energy it carries through a half sphere at r metres is joules."""
	e = np.sum(w ** 2) / SR
	if e <= 0:
		return w
	return w * np.sqrt(joules * Z0 / (2 * np.pi * r * r) / e)


def stop_click(rd, frac=1.0, rng=None):
	"""Acceleration noise: the round (and what splashes off it) stopped in about its length over its speed.
	Richards: up to half the energy of the air moving with it, falling as the stop outlasts the time sound takes
	to cross it. frac: how much of it this surface gives (1 for hard stuff, far less for what yields)."""
	tau = max(rd["l"] / max(rd["v"], 1.0), 8e-6)
	vol = np.pi / 4 * rd["d"] ** 2 * rd["l"]
	e_air = 0.5 * RHO * vol * rd["v"] ** 2
	cross = tau * C / rd["d"]
	e = 0.5 * e_air / (1 + cross ** 2) * frac
	n = max(int(tau * SR * 2) + 4, 6)
	t = np.arange(n) / SR
	# the force's rise and fall: a pressure pulse like its derivative, over the stop
	w = np.where(t < tau, np.sin(2 * np.pi * t / tau), 0.0)
	w = np.convolve(w, [0.25, 0.5, 0.25])[:n]
	return _norm_energy(w, e)


def plate(E_pa, rho, h, a, b, eta, nu=0.3):
	"""A plate of a material: Young's modulus, density, thickness and sides (m), its own damping loss factor."""
	D = E_pa * h ** 3 / (12 * (1 - nu ** 2))
	return {"D": D, "rho": rho, "h": h, "a": a, "b": b, "eta": eta, "ms": rho * h}


def sigma_rad(f, P):
	"""A plate's radiation efficiency (Maidanik's, in Crocker and Price's form): far below its coincidence
	frequency only its edges and corners radiate; above it, all of it."""
	ms, D = P["ms"], P["D"]
	fc = C ** 2 / (2 * np.pi) * np.sqrt(ms / D)
	S = P["a"] * P["b"]
	U = 2 * (P["a"] + P["b"])
	lc = C / fc
	f = np.asarray(f, float)
	al = np.sqrt(np.clip(f / fc, 1e-6, 0.9999))
	g1 = np.where(f < fc / 2, 4 / np.pi ** 4 * (1 - 2 * al ** 2) / (al * np.sqrt(1 - al ** 2)), 0.0)
	g2 = ((1 - al ** 2) * np.log((1 + al) / (1 - al)) + 2 * al) / (4 * np.pi ** 2 * (1 - al ** 2) ** 1.5)
	below = lc * U / S * g2 + 4 * lc ** 2 / S * g1
	above = 1 / np.sqrt(np.clip(1 - fc / np.maximum(f, 1), 1e-4, 1))
	cap = 0.45 * np.sqrt(U / lc)
	s = np.where(f < fc, below, above)
	return np.clip(s, 1e-5, max(cap, 1.0)), fc


def ring(P, J, tau, at, rng, dur=1.5, fmax=18000.0, max_modes=1400, e_cap=None):
	"""The plate's modes, struck at (x, y) as parts of its sides by impulse J over a contact of tau seconds.
	Each mode starts at v = J S(f) phi(at) / M (M its modal mass, S the pulse's spectrum), radiates
	p = Z0 v sqrt(sigma S / 8 pi) at 1 m, and decays by its own damping plus its radiation damping."""
	a, b, ms, D = P["a"], P["b"], P["ms"], P["D"]
	k0 = np.pi / 2 * np.sqrt(D / ms)
	mm = int(np.sqrt(fmax / k0) * a) + 1
	nn = int(np.sqrt(fmax / k0) * b) + 1
	M, N = np.meshgrid(np.arange(1, mm + 1), np.arange(1, nn + 1), indexing="ij")
	f = k0 * ((M / a) ** 2 + (N / b) ** 2)
	ok = (f < fmax) & (f > 20)
	M, N, f = M[ok], N[ok], f[ok]
	weight = 1.0
	if len(f) > max_modes:
		pick = rng.choice(len(f), max_modes, replace=False)
		weight = np.sqrt(len(f) / max_modes)
		M, N, f = M[pick], N[pick], f[pick]
	phi = np.sin(M * np.pi * at[0]) * np.sin(N * np.pi * at[1])
	w = 2 * np.pi * f
	x = w * tau / np.pi
	S = np.abs(np.cos(w * tau / 2) / np.where(np.abs(1 - x * x) < 1e-3, 1e-3, 1 - x * x))
	S = np.minimum(S, 1.0)
	v = J * S * phi / (ms * a * b / 4)
	sg, fc = sigma_rad(f, P)
	eta_rad = Z0 * sg / (w * ms)
	eta = P["eta"] + eta_rad
	# the plate can't take more than the round gives up: cap its modes' energy at e_cap
	e_vib = float(np.sum(0.5 * (ms * a * b / 4) * v ** 2)) * weight ** 2
	if e_cap is not None and e_vib > e_cap:
		v = v * np.sqrt(e_cap / e_vib)
		e_vib = e_cap
	amp = Z0 * v * np.sqrt(sg * a * b / (8 * np.pi)) * weight
	n = int(SR * dur)
	t = np.arange(n) / SR
	out = np.zeros(n)
	# (each mode reaches the ear with its own sign: the plate's pattern is lobed differently for each)
	sgn = np.sign(rng.uniform(-1, 1, len(f)))
	for i in range(0, len(f), 200):
		sl = slice(i, i + 200)
		env = np.exp(-np.outer(np.pi * f[sl] * eta[sl], t))
		out += ((amp[sl] * sgn[sl])[:, None] * env * np.sin(np.outer(w[sl], t))).sum(axis=0)
	# a damped piece wants a fade at its end
	out *= np.clip((n - np.arange(n)) / (SR * 0.02), 0, 1)
	return out, {"e_vib_J": round(e_vib, 1), "fc_hz": round(float(fc)), "modes": int(ok.sum()), "f1_hz": round(float(k0 * ((1 / a) ** 2 + (1 / b) ** 2)))}


def pulse_volume(V, t_open, rng, beats=3, damp=0.45, dur=0.12):
	"""A volume that opens over t_open and pulses as it closes (a cavity in flesh, a crater's throw, a splash):
	returns the pressure at 1 m on the ground, rho V''(t) / (2 pi)."""
	n = int(SR * dur)
	t = np.arange(n) / SR
	vt = np.zeros(n)
	T = 2 * t_open
	for k in range(beats):
		a = V * damp ** k
		t0 = k * T * (1 + 0.15 * k)
		m = (t >= t0) & (t < t0 + T)
		vt[m] += a * 0.5 * (1 - np.cos(2 * np.pi * (t[m] - t0) / T))
	vt = G.lp(vt, 6000, 2)
	acc = np.gradient(np.gradient(vt, 1 / SR), 1 / SR)
	return RHO * acc / (2 * np.pi)


def burst(dur, lo, hi, joules, rng, decay=None):
	"""A break: a short broadband burst carrying joules of sound."""
	n = max(int(SR * dur), 8)
	x = rng.standard_normal(n)
	x *= np.exp(-np.arange(n) / (n / (decay or 3.0)))
	x = G.hp(G.lp(x, hi, 2), lo, 2)
	return _norm_energy(x, joules)


def tick(f0, q, dur, rng, n_modes=3):
	"""A small hard bit landing: a few short modes."""
	n = int(SR * dur)
	t = np.arange(n) / SR
	x = np.zeros(n)
	for k in range(n_modes):
		f = f0 * (1 + k * rng.uniform(0.6, 1.7))
		if f > 20000:
			break
		x += rng.uniform(0.4, 1.0) / (k + 1) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.3)) * np.exp(-np.pi * f * t / q)
	return x


def patter(count, t_lo, t_hi, make, joules_each, rng, dur):
	"""What was thrown up falling back: count bits landing between t_lo and t_hi s (most early)."""
	n = int(SR * dur)
	out = np.zeros(n)
	for i in range(int(count)):
		t0 = t_lo + (t_hi - t_lo) * rng.beta(1.6, 3.0)
		x = make(rng)
		x = _norm_energy(x, joules_each * rng.lognormal(0, 0.8))
		G.place(out, x, t0)
	return out


def bubble(R, dur, rng):
	"""A bubble pinched off under water, ringing at its Minnaert frequency (3.26 kHz over its radius in mm)."""
	f = 3.26 / (R * 1000.0) * 1000.0
	n = int(SR * dur)
	t = np.arange(n) / SR
	delta = 0.013 + 0.0015 * np.sqrt(f / 1000.0)   # (thermal, viscous and radiation damping, Devin)
	# (a bubble's pitch rises a little as it rises and its pressure falls)
	return np.sin(2 * np.pi * f * t * (1 + 0.08 * t / max(dur, 1e-3))) * np.exp(-np.pi * f * delta * t)


# ------------------------------------------------------------------ the surfaces

STEEL = 2.0e11
SURFACES = {
	# A hanging AR500 plate, 12 x 20 in, 3/8 in: a target. Little damping on chains.
	"steel_target": {"plate": plate(STEEL, 7850, 0.0095, 0.30, 0.50, 3e-4), "at": (0.45, 0.55), "click": 1.0, "ring_s": 2.6,
		"rebound": 0.1, "spall": 0.0},
	# Scrap iron in the waste: a wreck's heavy panel or a girder's web, 6 mm, bolted and rusted (damped).
	"iron": {"plate": plate(STEEL, 7850, 0.006, 0.9, 0.7, 4e-3), "at": (0.37, 0.61), "click": 1.0, "ring_s": 1.4, "rebound": 0.05},
	# A car's body panel: thin, painted and lined, so it thunks more than it rings.
	"sheet": {"plate": plate(STEEL, 7850, 0.0009, 1.1, 0.8, 0.008), "at": (0.4, 0.55), "click": 0.2, "ring_s": 0.9, "rebound": 0.0},
	# Armour worn on a body or an iron idol's skin: 4 mm, held by what's behind it.
	"armour": {"plate": plate(STEEL, 7850, 0.004, 0.45, 0.35, 0.03), "at": (0.4, 0.5), "click": 1.0, "ring_s": 0.6, "rebound": 0.05},
	# Pine boards and posts: a 25 mm board, a metre long; wood's own damping is high.
	"wood": {"plate": plate(1.0e10, 500, 0.025, 1.0, 0.25, 0.025), "at": (0.47, 0.4), "click": 0.15, "ring_s": 0.5, "rebound": 0.0, "soft": True,
		"split": 2.5e-5},
	# A window pane, 4 mm: it rings and shatters.
	"glass": {"plate": plate(7.0e10, 2500, 0.004, 0.6, 0.8, 1.5e-3), "at": (0.4, 0.45), "click": 0.4, "pen_mult": 4.0, "ring_s": 0.25, "rebound": 0.0,
		"shards": True},
	"stone": {"click": 0.5, "spall": 6e-5, "chips": True},
	"earth": {"crater": 4.0e6, "click": 0.03},
	"sand": {"crater": 2.0e6, "click": 0.02, "sandy": True},
	"water": {"water": True, "click": 0.02},
	# Bodies. The cavity's push reaches the skin; in a chest the lungs' air takes up most of it (an estimate:
	# a tenth of the volume; a belly or a block of gelatine takes all of it).
	"flesh": {"cavity": 0.12, "click": 0.02},
	"gel": {"cavity": 1.0, "click": 0.02},
	"bone": {"cavity": 0.06, "click": 0.3, "bone": True},       # a skeleton's form: dry bone, little to push
	"flesh_bone": {"cavity": 0.12, "click": 0.05, "bone": True},  # a hit that breaks a rib or a shoulder
	"shell": {"cavity": 0.08, "click": 0.3, "crunch": True},      # a crawler's chitin over its wet inside
}
# The temporary cavity's volume grows with the energy left in the body: about 2.5 ml per joule (from the cavity
# sizes in gelatine for 9 mm and 7.62 rounds), opening in about 0.8 ms for a pistol's few hundred ml and about
# 2 ms for a rifle's litres (Schyma 2019: a 9 mm FMJ's expansion ends at 0.7 ms, a .38 hollow point's at 1.7 ms).
CAVITY_M3_PER_J = 2.5e-6
# Soil thrown out of a crater (dry loam ~4 MJ per cubic metre of crater; sand half that).


def flesh_energy(rd, thick=0.35):
	"""What a round leaves in a body thick metres through: all of it if it stops, else what it loses on the way
	(its speed falls about evenly over its reach in flesh, Calibres.flesh_m)."""
	reach = max(rd["pen_flesh_m"] * (rd["v"] / 800.0 if rd["v"] > 500 else 1.0), 0.05)
	if thick >= reach:
		return rd["E"]
	return rd["E"] * (1 - (1 - thick / reach) ** 2)


def impact(gun, surface, x=None, v=None, seed=1, dur=1.6, barrel=None, near=None):
	"""Pressure at 1 m (open air, a half space) from one round (or a shotgun's pellets) striking surface.
	x: how far it flew (its speed there), or v: its speed. Returns (pascals, info)."""
	rng = np.random.default_rng(seed)
	rd = round_at(gun, x, v, barrel)
	S = SURFACES[surface]
	n = int(SR * dur)
	out = np.zeros(n)
	info = {"gun": gun, "surface": surface, "v_ms": round(rd["v"]), "E_J": round(rd["E"]), "pellets": rd["pellets"]}
	parts = {}
	for k in range(rd["pellets"]):
		# a shotgun's pellets arrive strung out over a few milliseconds, each where it lands
		t0 = 0.0 if rd["pellets"] == 1 else rng.uniform(0, 0.003) + (x or 10.0) * 0.00004 * rng.random()
		y = _one(rd, S, rng, dur, parts)
		G.place(out, y, t0)
	for k, p in parts.items():
		info[k] = p
	info["peak_1m_db"] = round(G.spl(out), 1)
	return out, info


def _one(rd, S, rng, dur, parts):
	n = int(SR * dur)
	out = np.zeros(n)
	v, J, E = rd["v"], rd["J"], rd["E"]
	tau = max(rd["l"] / max(v, 1.0), 1e-5)
	if S.get("click"):
		G.place(out, stop_click(rd, S["click"]), 0.0)
	if "plate" in S:
		at = (S["at"][0] + rng.uniform(-0.06, 0.06), S["at"][1] + rng.uniform(-0.06, 0.06))
		# Through or not: a round that goes through gives up only what it loses on the way, over the time it
		# takes to pass; one that stops gives all its momentum, over its own length (it splashes on steel) or
		# over the depth it digs (timber)
		Pl = S["plate"]
		pen = rd["pen_pine_m"] if S.get("soft") else rd["pen_steel_m"] * S.get("pen_mult", 1.0)
		if pen > Pl["h"]:
			loss = Pl["h"] / pen
			Jt = rd["m"] * v * (1 - np.sqrt(1 - loss))
			tau_p = (Pl["h"] + rd["l"]) / v
			parts["through"] = True
		else:
			loss = 1.0
			Jt = J * (1 + S.get("rebound", 0.0))
			tau_p = 2 * pen / v if S.get("soft") else tau
			parts["through"] = False
		y, pi = ring(Pl, Jt, tau_p, at, rng, dur=min(S["ring_s"], dur), e_cap=0.08 * E * loss)
		G.place(out, y, 0.0)
		parts.update(pi)
	if S.get("split"):
		# timber splitting along its grain: a dry crack, then a few splinters
		G.place(out, burst(0.004, 400, 9000, S["split"] * E, rng), 0.0002)
		G.place(out, patter(min(E / 300, 10), 0.002, 0.03, lambda r: tick(r.uniform(1500, 5000), 8, 0.01, r), S["split"] * E * 0.05, rng, 0.1), 0.0)
	if S.get("spall"):
		# stone or concrete breaking: the crack of the spall, its dust, then the chips coming down on hard ground
		G.place(out, burst(0.006, 600, 14000, S["spall"] * E, rng, decay=4.0), 0.0)
		G.place(out, burst(0.12, 200, 3000, S["spall"] * E * 0.08, rng, decay=2.0), 0.002)
		cnt = np.clip(E / 120, 3, 40)
		G.place(out, patter(cnt, 0.06, 0.6, lambda r: tick(r.uniform(2500, 7000), 15, 0.02, r), S["spall"] * E * 0.004, rng, dur), 0.0)
	if S.get("crater"):
		# soil thrown out of its crater: a dull push, and the clods and grit falling back
		# (most of the bullet's tunnel is soil pressed aside, not thrown out: a third of it is thrown, over a
		# millisecond or so: an estimate from the plumes in high-speed film)
		V = E * 0.7 / S["crater"]
		t_open = 0.0012 * (V / 2e-4) ** (1 / 3)
		G.place(out, pulse_volume(V * 0.3, t_open, rng, beats=1, dur=0.05), 0.0)
		mass = V * 1500
		cnt = np.clip(mass / 0.004, 4, 60)
		hz = (5000, 9000) if S.get("sandy") else (900, 2600)
		G.place(out, patter(cnt, 0.08, 0.7, lambda r: G.lp(tick(r.uniform(*hz), 3, 0.006, r), 4000 if not S.get("sandy") else 9000, 1),
			E * 1.5e-8, rng, dur), 0.0)
		# the fine stuff hissing down
		G.place(out, burst(0.4, 1500 if S.get("sandy") else 600, 8000, E * (2e-8 if S.get("sandy") else 6e-9), rng, decay=1.5), 0.1)
		parts["crater_l"] = round(V * 1000, 2)
	if S.get("water"):
		# the splash's push, the cavity's bubbles ringing as it pinches off, and the drops falling back
		V = E * 0.3 / 3.0e6
		G.place(out, pulse_volume(V, 0.001 * (V / 1e-4) ** (1 / 3), rng, beats=1, dur=0.04), 0.0)
		Rb = np.clip(0.004 * (E / 500) ** (1 / 3), 0.002, 0.012)
		for k in range(int(rng.integers(2, 5))):
			b = bubble(Rb * rng.uniform(0.5, 1.2), 0.15, rng)
			G.place(out, _norm_energy(b, E * 4e-9 * rng.uniform(0.3, 1.0)), rng.uniform(0.012, 0.05))
		G.place(out, patter(np.clip(E / 60, 6, 50), 0.15, 0.8, lambda r: bubble(r.uniform(0.0004, 0.0018), 0.03, r), E * 1e-10, rng, dur), 0.0)
		parts["bubble_hz"] = round(3.26 / (Rb * 1000) * 1000)
	if S.get("cavity"):
		Ed = flesh_energy(rd)
		V = Ed * CAVITY_M3_PER_J
		t_open = 0.0008 * (V / 3.75e-4) ** (1 / 3)
		# only fast rounds stretch tissue fast enough to open a true cavity; a slow, heavy one pushes through
		fast = np.clip((v - 200.0) / 400.0, 0.25, 1.0)
		y = pulse_volume(V * S["cavity"] * fast, t_open, rng, beats=3, dur=0.06)
		G.place(out, y, 0.0003)
		# and the wet of it: fluid and tissue torn and thrown
		G.place(out, burst(0.012, 250, 2500, Ed * 2e-7 * S["cavity"] / 0.12, rng, decay=2.5), 0.0005)
		parts["cavity_l"] = round(V * 1000, 2)
		parts["cavity_open_ms"] = round(t_open * 1000, 2)
	if S.get("bone"):
		G.place(out, burst(0.0025, 900, 9000, E * 1.2e-6, rng, decay=3.0), 0.0002)
		G.place(out, patter(4, 0.004, 0.04, lambda r: tick(r.uniform(1200, 3500), 10, 0.012, r), E * 2e-8, rng, 0.08), 0.0)
	if S.get("crunch"):
		G.place(out, burst(0.004, 600, 7000, E * 6e-7, rng, decay=3.0), 0.0)
	if S.get("shards"):
		# a pane gone: the break, then the pieces coming down and tinkling on the ground
		G.place(out, burst(0.003, 1500, 16000, E * 8e-6, rng), 0.0)
		G.place(out, patter(np.clip(E / 25, 10, 70), 0.12, 0.65, lambda r: tick(r.uniform(3500, 11000), 60, 0.06, r, 4), E * 1.2e-8, rng, dur), 0.0)
	return out


# ------------------------------------------------------------------ the glance

def ricochet(gun, v_in, keep=0.6, seed=1, dur=1.6, listener=(5.0, 0.0), dir_out=(1.0, 0.3)):
	"""A round glancing off and tumbling away. It whines at twice its tumbling rate, with weaker tones from its
	precession (a recorded ricochet: peaks at 0.51, 1 and 1.44 of the main tone), the spin dying away
	exponentially (drag goes as speed squared). Its aeroacoustic dipole's pressure grows as v^3 (Curle).
	The tumbling rate: a few hundred turns a second for a rifle round (that recording: 317 rev/s).
	listener: where the ear is from the impact (m, in the plane of flight). Returns (pascals at the ear, info)."""
	rng = np.random.default_rng(seed)
	rd = round_at(gun, v=v_in)
	v0 = v_in * keep
	rev = v0 / (13 * np.pi * rd["l"])
	n = int(SR * dur)
	t = np.arange(n) / SR
	tau_spin = 0.35 * (rd["m"] / 0.009) ** 0.3
	tau_v = 0.9 * (rd["m"] / 0.009) ** 0.3
	# its path: off along dir_out, slowing, falling a little
	d = np.array(dir_out, float)
	d /= np.linalg.norm(d)
	s = v0 * tau_v * (1 - np.exp(-t / tau_v))
	pos = s[:, None] * d[None, :]
	ear = np.array(listener, float)
	r = np.linalg.norm(pos - ear[None, :], axis=1)
	r = np.maximum(r, 0.5)
	t_arr = t + r / C
	vel = v0 * np.exp(-t / tau_v)
	f0 = 2 * rev * np.exp(-t / tau_spin)
	amp = 2.5 * (vel / 400.0) ** 3 * (rd["d"] * rd["l"] / 2.5e-4) / r
	sig = np.zeros(n)
	for mult, g in [(1.0, 1.0), (0.51, 0.45), (1.44, 0.35), (2.0, 0.12)]:
		ph = 2 * np.pi * np.cumsum(f0 * mult) / SR + rng.uniform(0, 6.3)
		# (a tumbling body's tone wavers as its axis wobbles)
		ph += 0.6 * np.sin(2 * np.pi * rng.uniform(5, 11) * t)
		sig += g * np.sin(ph)
	sig *= amp * np.clip(t / 0.004, 0, 1)
	# heard at the arrival times (Doppler follows)
	out = np.interp(t, t_arr, sig, left=0.0, right=0.0)
	out = G.hp(out, 80)
	return out, {"rev_s": round(rev), "tone_hz": round(2 * rev), "v_out": round(v0)}


# ------------------------------------------------------------------ to the ear

def carry(p1, r, ground="grass", hs=0.5, hr=1.6, place="open", rng=None, room_at=None):
	"""From 1 m to an ear r metres off: spreading, the air, the ground's bounce (with turbulence), the land's
	scatter and echoes (gunsynth's OUTDOORS), or a room (gunsynth's ROOMS). Delayed by r/c."""
	rng = rng or np.random.default_rng(0)
	n = len(p1)
	if place in G.ROOMS:
		room = G.ROOMS[place]
		Lx, Ly, Lz = room["size"]
		src = np.array([Lx * 0.15, Ly * 0.8, 1.2])
		ear = src + np.array([min(r, Lx * 0.6), -min(r, Ly * 0.5), 0.4]) / np.sqrt(2)
		h = G.room_ir(room, src, np.array([0.0, 1.0, 0.0]), ear, lambda ph: ph * 0.0, rng, dur=n / SR)
		# the room's IR includes the direct path at its true distance
		y = G.conv(p1, h)[:n]
		return y
	sigma = G.GROUNDS[ground]
	rd = max(r, 0.3)
	rr = np.hypot(rd, hs + hr)
	rdir = np.hypot(rd, hr - hs)
	sin_psi = (hs + hr) / rr
	delay = (rr - rdir) / C
	N = G._nfft(n + int(SR * (rd / C + 0.05)))
	f = np.fft.rfftfreq(N, 1 / SR)
	f1 = np.maximum(f, 1.0)
	Hd = (1 / rdir) * 10 ** (-G.air_absorption(f1) * rdir / 20)
	Q = G.ground_q(f1, sin_psi, sigma, rr)
	R = Q * (rdir / rr) * 10 ** (-G.air_absorption(f1) * (rr - rdir) / 20) * np.exp(-2j * np.pi * f * delay)
	R *= np.exp(-(f / 6000.0) ** 2 * 0.5) if rd > 5 else 1.0
	H = Hd * G.ground_path(f1, R, rd) * np.exp(-2j * np.pi * f * rdir / C)
	X = np.fft.rfft(np.r_[p1, np.zeros(N - n)])
	y = np.fft.irfft(X * H, N)
	# the land around: a scatter of near returns and the far echoes, as for a shot, set against the impact
	od = G.OUTDOORS.get(place, G.OUTDOORS["open"])
	env = np.zeros(N)
	for te, edb, ehz in od["echoes"]:
		h = np.zeros(int(SR * 0.12))
		sl = int(SR * rng.uniform(0.04, 0.1))
		h[:sl] = rng.standard_normal(sl) * np.exp(-np.arange(sl) / (sl / 3))
		h /= np.sqrt(np.sum(h ** 2))
		e = G.lp(G.conv(p1, h)[:n], ehz, 2) * 10 ** ((edb + G.ECHO_TRIM_DB) / 20) / (r + C * te)
		G.place(env, e, te + rd / C)
	tail = G.three_band_tail(int(SR * (od["tail_rt"] + 0.3)), (od["tail_rt"], od["tail_rt"] * 0.8, od["tail_rt"] * 0.5), rng, 0.01,
		weights=(0.3, 1.0, 0.8))
	tail = G.lp(tail, od["tail_hz"])
	tail /= max(np.sqrt(np.sum(tail ** 2) / SR), 1e-9)
	e_in = np.sqrt(np.sum(p1 ** 2) / SR)
	tail *= e_in * 10 ** (od["tail_db"] / 20) * 3.0 / (r + 30.0)
	G.place(env, tail, rd / C + 0.01)
	if rd > 20:
		Qe = G.ground_q(f1, sin_psi, sigma, rr)
		He = G.ground_path(f1, Qe * (rdir / rr) * np.exp(-2j * np.pi * f * delay) * np.exp(-(f / 6000.0) ** 2 * 0.5), rd)
		He *= 10 ** (-G.air_absorption(f1) * rd / 20)
		env = np.fft.irfft(np.fft.rfft(env) * He, N)
	return (y + env)[:n + int(SR * rd / C)]
