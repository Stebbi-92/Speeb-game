#!/usr/bin/env python3
"""Bakes the code-made bullet impacts (tools/impactsynth.py) into the game: assets/audio/gs_hit_*.ogg and the
table the game plays them by, scripts/hit_sim.gd (class HitSim).

For each surface the game has (cover: iron, stone, wood, earth, water; bodies: flesh, armour, glass, bone,
shell) and each class of round (s: a 9 mm, b: buckshot, m: a 5.56, l: a full-power rifle round), three takes:
  gs_hit_<surface>_<class>_1..2  heard 3 m off
  gs_hit_<surface>_<class>_far   heard 150 m off (the air has taken its highs)
and two ricochets' whine (gs_rico_1..2). Each take is shaped by the ear stage, peak-normalised to -1 dBFS, and
the table keeps its peak dB SPL at 1 m (L1), so the game plays a hit at
  GunSim.vol(take, L1 - 20 log10(d) - air) + 10 log10(E / E_ref)
for a round of energy E where its class's reference had E_ref.

Run from the repository root: python3 tools/bake_impacts.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import gunsynth as G  # noqa: E402
import impactsynth as I  # noqa: E402
from bake_gunsynth import heard, trim, write, NORM_PEAK  # noqa: E402

OUT_GD = "scripts/hit_sim.gd"
SURFACES = ["iron", "stone", "wood", "earth", "water", "flesh", "armour", "glass", "bone", "shell"]
CLASSES = {"s": ("pistol", 15.0), "b": ("shotgun", 15.0), "m": ("machine_gun", 50.0), "l": ("sniper", 50.0)}
NEAR_M = 3.0
FAR_M = 150.0


def take(gun, surf, x, r, seed):
	p, info = I.impact(gun, surf, x=x, seed=seed, dur=1.6)
	y = I.carry(np.r_[np.zeros(int(G.SR * 0.005)), p], r, rng=np.random.default_rng(seed))
	y = y[int(r / G.C * G.SR):]   # the game delays it by the distance itself
	st = G.spatial(y, 0.0, np.random.default_rng(seed + 5), direct_ms=3.0)
	L = G.spl(y)
	st = G.ear_compress(st)
	st = trim(st, -55.0, 0.04, 0.25)
	m = st.mean(axis=0)
	m = m / max(np.max(np.abs(m)), 1e-12) * NORM_PEAK
	return m, L, info


def main():
	table = {}
	for surf in SURFACES:
		for c, (gun, x) in CLASSES.items():
			Ls = []
			for k in (1, 2):
				m, L, info = take(gun, surf, x, NEAR_M, 100 + k)
				write(m, "gs_hit_%s_%s_%d" % (surf, c, k))
				Ls.append(L + 20 * np.log10(NEAR_M))
			m, Lf, info = take(gun, surf, x, FAR_M, 103)
			write(m, "gs_hit_%s_%s_far" % (surf, c))
			# the far take's extra loss beyond spreading (air, ground) at FAR_M
			extra = float(np.mean(Ls)) - 20 * np.log10(FAR_M) - Lf
			table["%s_%s" % (surf, c)] = {"L1": round(float(np.mean(Ls)), 1), "far_extra": round(extra, 1), "E": round(I.round_at(gun, x)["E"])}
			print(surf, c, table["%s_%s" % (surf, c)], flush=True)
	rico = []
	for k in (1, 2):
		w, wi = I.ricochet("machine_gun", 800.0, keep=0.55, seed=200 + k, dur=1.6, listener=(6.0, -4.0), dir_out=(1.0, 0.3 if k == 1 else -0.2))
		L = G.spl(w)
		st = G.ear_compress(np.stack([w, w]))
		m = st.mean(axis=0)
		m = m / max(np.max(np.abs(m)), 1e-12) * NORM_PEAK
		write(m, "gs_rico_%d" % k)
		rico.append(L + 20 * np.log10(np.hypot(6.0, 4.0)))
	with open(OUT_GD, "w") as f:
		f.write(gd(table, round(float(np.mean(rico)), 1)))


def gd(table, rico_L1):
	L = ["class_name HitSim", "extends RefCounted",
		"## The code-made bullet impacts' table, written by tools/bake_impacts.py from the model (tools/impactsynth.py,",
		"## docs/gunshot_acoustics.md): do not edit by hand, run the tool. For each surface and class of round: L1, the",
		"## hit's peak dB SPL at 1 m; far_extra, what the air and ground take beyond spreading at FAR m; E, the reference",
		"## round's energy (J). Takes gs_hit_<surface>_<class>_1..2 (heard close) and _far are played by GunSim.vol.", "",
		"const NEAR := %.1f" % NEAR_M, "const FAR := %.1f" % FAR_M, "const RICO_L1 := %.1f" % rico_L1, "const HITS := {"]
	for k in sorted(table):
		v = table[k]
		L.append('\t"%s": {"L1": %.1f, "far_extra": %.1f, "E": %d},' % (k, v["L1"], v["far_extra"], v["E"]))
	L.append("}")
	L += ["", "", "## The class of round a gun fires: s a 9 mm (and the .45), b buckshot, m a 5.56, l a full-power rifle or magnum.",
		"static func klass(g: String) -> String:",
		"\tif g in [\"shotgun\", \"autoshotgun\", \"hand_cannon\"]:", "\t\treturn \"b\"",
		"\tif g in [\"pistol\", \"pistol9\", \"smg\"]:", "\t\treturn \"s\"",
		"\tif g == \"machine_gun\":", "\t\treturn \"m\"",
		"\treturn \"l\"", "", "",
		"## A hit on surface by gun's round landing at v m/s, heard d m off: [take, peak dB SPL at the ear]. \"\" if unknown.",
		"static func at(surface: String, g: String, v: float, d: float) -> Array:",
		"\tvar key := \"%s_%s\" % [surface, klass(g)]",
		"\tif not HITS.has(key):", "\t\treturn [\"\", 0.0]",
		"\tvar h: Dictionary = HITS[key]",
		"\tvar row: Dictionary = Calibres.row(g)",
		"\tvar e := 0.5 * float(row.get(\"mass_g\", 8.0)) / 1000.0 * v * v",
		"\t# a stronger or weaker round than the class's own: its energy (cavities, craters) or momentum (plates) moves the level",
		"\tvar l := float(h.L1) + 10.0 * log(maxf(e, 1.0) / float(h.E)) / log(10.0) - 20.0 * log(maxf(d, 0.5)) / log(10.0)",
		"\tvar far := d > sqrt(NEAR * FAR)",
		"\tif far:",
		"\t\tl -= float(h.far_extra) + (d - FAR) * 0.01   # (beyond, the air takes about 10 dB a km of what is left)",
		"\tvar take := \"gs_hit_%s%s\" % [key, \"_far\" if far else \"\"]",
		"\treturn [take, l]", "", "",
		"## The volume to play a hit or ricochet take at so it is heard at peak level l (the takes peak at -1 dBFS).",
		"static func vol(l: float) -> float:",
		"\treturn GunSim.heard(l) - GunSim.FS + 1.0", ""]
	return "\n".join(L)


if __name__ == "__main__":
	main()
