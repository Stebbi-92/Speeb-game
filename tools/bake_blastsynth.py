#!/usr/bin/env python3
"""Bakes the code-made blasts, the RPG-7 (tools/blastsynth.py) and the AH-64D (tools/helisynth.py) into the game:
assets/audio/gs_*.ogg and the table the game plays them by, scripts/blast_sim.gd (class BlastSim).

  gs_blast_<kind>_near_1..2   a burst 10 m off, as loud as the ear stage lets it be
  gs_blast_<kind>_mid_1..2    60 m off
  gs_blast_<kind>_far_1..2    350 m off: the shock's thump and the land rolling it back
  gs_blast_<kind>_room_1..2   in the room one stands in (grenade, rocket)
  gs_blast_<kind>_wall_1      15 m off, through a wall
  gs_rocket_1..2, _room_1..2  one's own launch; _near (15 m), _far (300 m) another's
  gs_rocket_light             the motor lighting, 11 m off
  gs_loop_motor / _coast      the motor's jet and the air over the coasting grenade, loops
  gs_loop_heli_slap/_tail/_wash  the helicopter's three layers, loops of 24 rotor turns
  gs_m230_near_1..3, _far_1..2   one round of the cannon, 40 m and 500 m off
  gs_loop_hellfire            the missile's motor, a loop

Run from the repository root: python3 tools/bake_blastsynth.py
"""
import os
import sys
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blastsynth as B  # noqa: E402
import gunsynth as G  # noqa: E402
import helisynth as H  # noqa: E402
from bake_gunsynth import heard, trim, NORM_PEAK, PROT  # noqa: E402

OUT_GD = "scripts/blast_sim.gd"
KINDS = ["frag", "rocket", "he30", "hellfire"]
DIST = [2, 5, 10, 20, 40, 80, 150, 300, 600, 1000, 2000]
AT = {"near": 10.0, "mid": 60.0, "far": 350.0}
CAP = G.FS_EAR + B.LOUDEST
LOOP_S = 5.0


def write(x, name):
	"""As the guns' takes, but finer (Vorbis q8): the jets' and rotors' hiss is where a coarse codec is heard."""
	import subprocess
	y = np.ascontiguousarray(np.atleast_2d(np.clip(x, -1, 1)).astype(np.float32).T)
	subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(G.SR), "-ac", str(y.shape[1]), "-i", "-", "-c:a", "libvorbis",
		"-q:a", "8", os.path.join("assets/audio", name + ".ogg")], input=y.tobytes(), check=True)


def capped(L):
	return min(heard(L), CAP)


def put(st, name, L):
	"""Writes a take; returns the dB its 0 dB stands for on the shots' scale (so vol = capped(l) - FS - ref)."""
	y = B.ear(st)
	if capped(L) >= G.FS_EAR - 1.0:
		x, _ = G.to_digital(y, G.FS_EAR, 0.8)      # as loud as it goes: the limiter's work is in the take
		ref = capped(L) - G.FS_EAR
	else:
		x = y / G.pa(capped(L)) * NORM_PEAK
		ref = -1.0
	write(trim(x, -58.0, 0.05, 0.3), name)
	return round(ref, 2)


def dry(kind, r, seed, dur, **kw):
	return B.blast(kind, r, seed=seed, dur=dur, delay=False, **kw)


def looped(x, xf=0.25):
	"""Folds a stretch of noise onto itself so it loops without a seam."""
	if np.ndim(x) == 2:
		return np.stack([looped(c, xf) for c in x])
	k = int(G.SR * xf)
	n = len(x) - k
	t = np.linspace(0, np.pi / 2, k)
	y = x[:n].copy()
	y[:k] = x[:k] * np.sin(t) + x[n:n + k] * np.cos(t)
	return y


def write_loop(x, name):
	"""A loop at an RMS of 0.1 of full scale (-20 dBFS), or as near as its peaks allow; returns its RMS in dBFS."""
	x = x / np.sqrt(np.mean(x ** 2)) * 0.1
	pk = np.max(np.abs(x))
	if pk > 0.95:
		x = x * 0.95 / pk
	write(np.atleast_2d(x), name)
	return round(float(20 * np.log10(np.sqrt(np.mean(x ** 2)))), 2)


def task(t):
	what = t[0]
	if what == "take":
		_, k, tag, i = t
		name = "gs_blast_%s_%s" % (k, tag)
		if tag == "room":
			st, info = dry(k, 4.0, 60 + i, 2.4, place="concrete_room")
		elif tag == "wall":
			st, info = dry(k, 15.0, 50 + i, 2.6, wall=(200.0, 0.01))
		else:
			r = AT[tag]
			st, info = B.blast(k, r, seed=40 + i, dur=3.4 + r / G.C, delay=False)
		ref = put(st, "%s_%d" % (name, i), info["peak_db"])
		return ("ref", name, ref, info["peak_db"])
	if what == "fall":
		_, k, d = t
		st, info = dry(k, float(d), 5, 0.7 + d / G.C, frags=False)
		return ("fall", k, d, info["peak_db"])
	if what == "prot":
		st, _ = dry(t[1], 20.0, 5, 0.6, frags=False)
		return ("prot", "blast_" + t[1], {g: round(float(G.spl(G.through_protection(st, G.PROTECTION[p], None)) - G.spl(st)), 1) for g, p in PROT.items()})
	if what == "launch":
		_, tag, i = t
		name = "gs_rocket" + ("_" + tag if tag else "")
		if tag in ("", "room"):
			st, info = B.launch("own", seed=5 + i, dur=1.6, place="concrete_room" if tag else "open")
		else:
			r = 15.0 if tag == "near" else 300.0
			st, info = B.launch("side", r, seed=5 + i, dur=2.4 + r / G.C)
			st = st[:, int(r / G.C * G.SR):]
		return ("ref", name, put(st, "%s_%d" % (name, i), info["peak_db"]), info["peak_db"])
	if what == "launch_prot":
		st, _ = B.launch("own", seed=6, dur=0.6)
		return ("prot", "rocket", {g: round(float(G.spl(G.through_protection(st, G.PROTECTION[p], 1)) - G.spl(st)), 1) for g, p in PROT.items()})
	if what == "launch_fall":
		st, info = B.launch("side", float(t[1]), seed=6, dur=0.6 + t[1] / G.C)
		return ("fall", "launch", t[1], info["peak_db"])
	if what == "light":
		y = np.zeros(int(G.SR * 0.25))
		G.place(y, G.friedlander(0.0014, G.pa(158.0) / B.LIGHT_M), 0.004)
		L = float(G.spl(y))
		return ("ref", "gs_rocket_light", put(np.stack([y, y]), "gs_rocket_light", L), L)
	if what == "loop":
		n = int(G.SR * (LOOP_S + 0.25))
		rng = np.random.default_rng(8)
		x = {"motor": lambda: looped(B.jet_noise(n, rng, two=True)), "coast": lambda: looped(B.coast_noise(n, rng)),
			"hellfire": lambda: looped(B.jet_noise(n, rng, f_pk=520.0, two=True)),
			"heli_slap": lambda: H.loop("slap", 2), "heli_tail": lambda: H.loop("tail", 2), "heli_wash": lambda: H.loop("wash", 2)}[t[1]]()
		extra = float(20 * np.log10(np.sqrt(np.mean(x ** 2)) / 2e-5) - H.dba(x)) if t[1].startswith("heli") else 0.0
		return ("loop", t[1], write_loop(x, "gs_loop_" + t[1]), round(extra, 2))
	if what == "gun":
		_, tag, i = t
		st, L = H.cannon(40.0 if tag == "near" else 500.0, 20 + i, 0.0, dur=1.2 if tag == "near" else 3.4)
		return ("ref", "gs_m230_" + tag, put(st, "gs_m230_%s_%d" % (tag, i), L), L)
	st, L = H.cannon(float(t[1]), 5, 0.0, dur=0.6 + t[1] / G.C)
	return ("fall", "m230", t[1], L)


def main():
	tasks = [("take", k, tag, i) for k in KINDS for tag in ("near", "mid", "far") for i in (1, 2)]
	tasks += [("take", k, "room", i) for k in ("frag", "rocket") for i in (1, 2)] + [("take", k, "wall", 1) for k in KINDS]
	tasks += [("fall", k, d) for k in KINDS for d in DIST] + [("prot", k) for k in KINDS]
	tasks += [("launch", tag, i) for tag in ("", "room", "near", "far") for i in (1, 2)] + [("launch_prot",), ("light",)]
	tasks += [("launch_fall", d) for d in DIST] + [("gunfall", d) for d in DIST if d >= 10]
	tasks += [("loop", k) for k in ("motor", "coast", "hellfire", "heli_slap", "heli_tail", "heli_wash")]
	tasks += [("gun", "near", i) for i in (1, 2, 3)] + [("gun", "far", i) for i in (1, 2)]
	with Pool(os.cpu_count() or 2) as p:
		got = p.map(task, tasks, chunksize=1)
	refs, falls, prots, loops, walls, rooms = {}, {}, {}, {}, {}, {}
	for g in got:
		if g[0] == "ref":
			refs.setdefault(g[1], []).append(g[2])
			if g[1].endswith("_wall"):
				walls[g[1][9:-5]] = g[3]
		elif g[0] == "fall":
			falls.setdefault(g[1], []).append([g[2], round(float(g[3]), 1)])
		elif g[0] == "prot":
			prots[g[1]] = g[2]
		else:
			loops[g[1]] = (g[2], g[3])
	with open(OUT_GD, "w") as f:
		f.write(gd({k: round(float(np.mean(v)), 2) for k, v in refs.items()}, falls, prots, loops, walls))


def num(x):
	return "%.1f" % x


def gd(refs, falls, prots, loops, walls):
	q = lambda s: '"%s"' % s
	near = lambda k, d: float(np.interp(np.log(d), [np.log(a) for a, _ in falls[k]], [b for _, b in falls[k]]))
	L = ["class_name BlastSim", "extends RefCounted",
		"## The code-made blasts', rocket's and helicopter's table, written by tools/bake_blastsynth.py from the models",
		"## (tools/blastsynth.py, tools/helisynth.py; docs/gunshot_acoustics.md): do not edit by hand, run the tool.",
		"## REF: what a take stands for at 0 dB, on the shots' scale (GunSim.heard, FS). FALL: peak dB SPL by distance, on",
		"## open ground. PROT: what each piece worn in the Ears slot takes off. WALL: dB a wall takes off that blast.", "",
		"const LOUDEST := %.1f      ## (dB SPL, heard) past this the ear hears no louder" % CAP, "const REF := {"]
	L += ["\t%s: %.2f," % (q(k), refs[k]) for k in sorted(refs)] + ["}", "const FALL := {"]
	L += ["\t%s: [%s]," % (q(k), ", ".join("[%d, %s]" % (d, num(v)) for d, v in falls[k])) for k in sorted(falls)] + ["}", "const PROT := {"]
	L += ["\t%s: {%s}," % (q(k), ", ".join("%s: %s" % (q(g), num(v)) for g, v in prots[k].items())) for k in sorted(prots)] + ["}"]
	L += ["const WALL := {%s}" % ", ".join("%s: %s" % (q(k), num(near(k, 15.0) - walls[k])) for k in sorted(walls)),
		"const LOOPS := {%s}   ## each loop's RMS, dBFS" % ", ".join("%s: %.2f" % (q(k), loops[k][0]) for k in sorted(loops)), "",
		"## The RPG-7: out of the tube, the motor lighting and its burn, the drag, its self-destruct",
		"const V_OUT := %.1f" % B.V_OUT, "const LIGHT_M := %.1f" % B.LIGHT_M, "const BURN_S := %.2f" % B.BURN_S,
		"const BURN_ACC := %.1f" % ((B.V_MAX - B.V_OUT) / B.BURN_S + 8.0e-4 * 210.0 ** 2), "const DRAG := 0.0008", "const LIFE_S := 4.5",
		"const MOTOR_1M := %.1f    ## dB RMS 1 m from the motor's jet" % B.JET_1M, "const COAST_1M := %.1f    ## and from the coasting grenade at 250 m/s" % B.COAST_1M,
		"const LAUNCH_OWN := %.1f  ## peak dB SPL at the ear of whoever fires it" % B.LAUNCH_DB, "const HF_ACC := %.1f" % H.HF_ACC, "const HF_1M := %.1f" % H.HF_1M, "",
		"## The AH-64D's layers: dBA at REF_M, the air's loss (dB a km), dB its RMS is over its dBA",
		"const REF_M := %.1f" % H.REF_M, "const STEADY_DBFS := %.1f    ## a steady sound of STEADY_AT dBA is played at this" % H.STEADY_DBFS, "const STEADY_AT := %.1f" % H.STEADY_AT,
		"const HELI := {%s}" % ", ".join('%s: {"dba": %s, "air": %s, "over": %.2f}' % (q(k), num(v["dba"]), num(v["air"]), loops["heli_" + k][1]) for k, v in H.LAYERS.items()),
		"const RATE_S := %.3f" % H.RATE_S, TAIL]
	return "\n".join(L)


TAIL = '''

## Peak dB SPL of a kind (a FALL key) heard d metres off, on open ground (between the reckoned distances by log).
static func at(kind: String, d: float) -> float:
	var f: Array = FALL.get(kind, FALL.frag)
	if d <= float(f[0][0]):
		return float(f[0][1]) - 20.0 * log(maxf(d, 0.5) / float(f[0][0])) / log(10.0)
	for i in f.size() - 1:
		var b: Array = f[i + 1]
		if d <= float(b[0]):
			var a: Array = f[i]
			return lerpf(float(a[1]), float(b[1]), log(d / float(a[0])) / log(float(b[0]) / float(a[0])))
	var z: Array = f[-1]
	return float(z[1]) - 26.0 * log(d / float(z[0])) / log(10.0)


## The volume (dB) to play a take at so it is heard as a peak of l dB SPL at the ear.
static func vol(take: String, l: float) -> float:
	return minf(GunSim.heard(l), LOUDEST) - GunSim.FS - float(REF.get(take, -1.0))


## The volume to play a jet's loop at so it is heard as l dB (RMS) at the ear.
static func loop_vol(name: String, l: float) -> float:
	return minf(GunSim.heard(l) - GunSim.FS, -6.0) - float(LOOPS.get(name, -20.0))


## The volume of one of the helicopter's layers d metres off: fwd how far toward its nose the listener is (1 ahead,
## -1 behind), down how far below it (1 straight under).
static func heli_vol(layer: String, d: float, fwd: float, down: float) -> float:
	var h: Dictionary = HELI[layer]
	var l := float(h.dba) - 20.0 * log(maxf(d, 3.0) / REF_M) / log(10.0) - float(h.air) * (d - REF_M) / 1000.0
	match layer:
		"slap":
			l += 3.5 * fwd + 1.5 * down
		"tail":
			l += 3.0 - 6.5 * absf(fwd) - 2.0 * maxf(down, 0.0)
		_:
			l -= 2.5 * fwd
	return STEADY_DBFS + GunSim.KEEP * (l - STEADY_AT) + float(h.over) - float(LOOPS["heli_" + layer])


## How much louder a jet is toward the listener: cosb is 1 straight ahead of it, -1 straight behind (loudest some 40
## degrees off its tail).
static func jet_dir(cosb: float) -> float:
	var b := rad_to_deg(acos(clampf(cosb, -1.0, 1.0)))
	return 5.0 - 17.0 * pow(clampf((140.0 - b) / 140.0, 0.0, 1.0), 0.9) - 5.0 * clampf((b - 140.0) / 40.0, 0.0, 1.0)
'''

if __name__ == "__main__":
	main()
