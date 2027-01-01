#!/usr/bin/env python3
"""Bakes the code-made gunshots (tools/gunsynth.py) into the game: assets/audio/gs_*.ogg and the table the game
plays them by, scripts/gun_sim.gd (class GunSim).

Per gun (the twelve firearms):
  gs_<gun>_1..3        one's own shot: stock barrel, bare muzzle, outdoors, as the ear hears it
  gs_<gun>_brake_1..2  one's own shot through a muzzle brake (longer, and thrown back at you)
  gs_<gun>_supp_1..2   one's own shot through a suppressor
  gs_<gun>_room_1..2   one's own shot under a roof (a ruin's room: about 0.9 s of ring)
  gs_<gun>_near_1..2   another's shot heard 15 m to the side
  gs_<gun>_far_1..2    another's shot heard 300 m to the side
and the bullet's crack, three lengths of N-wave (gs_crack_a/b/c_1..2), laid on by the game where a supersonic
round passes the listener.

Every take is written as the ear stage gives it (gunsynth.ear_compress) and then peak-normalised; the table
keeps, for each take, the heard level (dB SPL after the ear's mapping) that playing it at 0 dB stands for, so
the game can play any shot at the level the model gives for where it is heard:
  volume_db = heard(level) - GunSim.REF[take]
with heard(L) = PIVOT + KEEP * (L - PIVOT). Own shots are not normalised: they are the reference (0 dB).

Run from the repository root: python3 tools/bake_gunsynth.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import gunsynth as G  # noqa: E402
import shot_body as SB  # noqa: E402

AUDIO = "assets/audio"
OUT_GD = "scripts/gun_sim.gd"
GUNS = ["pistol", "pistol9", "smg", "revolver", "shotgun", "autoshotgun", "hand_cannon", "machine_gun", "carbine",
	"lmg", "minigun", "sniper"]
PIVOT = 145.0
KEEP = 0.85
DIST = [1, 3, 7, 15, 30, 60, 120, 250, 500, 1000, 1500, 2000]
PROT = {"cotton_plugs": "cotton", "earplugs": "foam", "earmuffs": "muffs", "electronic_earmuffs": "electronic"}
NORM_PEAK = 0.891   # -1 dBFS


def heard(L):
	return PIVOT + KEEP * (L - PIVOT)


def write(x, name):
	# a shot's body is brought up to where the ear hears it (tools/shot_body.py); its peak, and so REF, stays
	if SB.is_shot(name):
		x = SB.body(x, G.SR)
		SB.mark([name + ".ogg"])
	G.save(x, os.path.join(AUDIO, name + ".ogg"), fmt="ogg")


def trim(st, tail_db=-60.0, pad_s=0.05, min_s=0.4):
	"""Cut a take where it has fallen tail_db under its peak (and fade the last few ms)."""
	e = np.max(np.abs(st), 0)
	pk = np.max(e)
	idx = np.flatnonzero(e > pk * 10 ** (tail_db / 20))
	n = max(int(idx[-1] + G.SR * pad_s) if len(idx) else st.shape[1], int(G.SR * min_s))
	n = min(n, st.shape[1])
	y = st[:, :n].copy()
	f = int(G.SR * 0.02)
	y[:, -f:] *= np.linspace(1, 0, f)
	return y


def own(gun, seed, **kw):
	"""One's own shot as the ear hears it, on the own-shot scale (FS_EAR), not normalised. Returns the samples
	and its heard peak level."""
	_, info, row = G.render(gun, dur=2.6 if kw.get("place_kind", "open") != "open" else 1.8, seed=seed, brass=False, **kw)
	L = info["peak_db"]
	x, _ = G.to_digital(G.ear_compress(info["_stereo"], crack=info["_crack2"] if np.any(info["_crack2"]) else None), G.FS_EAR)
	return trim(x), L


def heard_take(gun, listener, seed, dur):
	"""Another's shot at listener, normalised; returns samples, raw peak (blast) and the gain applied (dB)."""
	_, info, row = G.render(gun, listener=listener, dur=dur, seed=seed, brass=False)
	st = info["_stereo"] - info["_crack2"]
	L = G.spl(st)
	y = G.ear_compress(st)
	y = y / G.pa(heard(L)) * NORM_PEAK   # the take's heard peak becomes -1 dBFS
	y, _ = G.limiter(y, NORM_PEAK, 1.5, 100.0)
	# REF: normalised, a take's peak is -1 dBFS at 0 dB whatever its level: played at heard(L) - FS + 1 it peaks
	# where the model puts it on the own-shot scale (0 dBFS = FS_EAR)
	return trim(y), L, -1.0


def main():
	refs = {}
	table = {}
	for g in GUNS:
		row = G.gun_info(g)
		t = {}
		Ls = []
		for k in range(3):
			x, L = own(g, 11 + k)
			write(x, "gs_%s_%d" % (g, k + 1))
			Ls.append(L)
		L_own = float(np.mean(Ls))
		refs["gs_" + g] = round(heard(L_own) - G.FS_EAR, 2)
		t["ear"] = round(L_own, 1)
		# one's own through a brake, a can, under a roof: each its own takes, each its own reference
		for tag, kw in [("brake", {"device": "muzzle_brake"}), ("supp", {"device": "suppressor"}), ("room", {"place_kind": "concrete_room"})]:
			Lk = []
			for k in range(2):
				x, L = own(g, 21 + k, **kw)
				write(x, "gs_%s_%s_%d" % (g, tag, k + 1))
				Lk.append(L)
			refs["gs_%s_%s" % (g, tag)] = round(heard(float(np.mean(Lk))) - G.FS_EAR, 2)
			t[tag] = round(float(np.mean(Lk)), 1)
		# the other devices and barrels, as dB on the bare take (at the ear)
		dev = {}
		for d in ["compensator", "flash_hider", "heavy_suppressor"]:
			_, info, _ = G.render(g, device=d, dur=0.4, brass=False)
			dev[d] = round(info["peak_db"] - L_own, 1)
		t["dev"] = dev
		bar = {}
		for b in ["long_barrel", "sawn_barrel"]:
			_, info, _ = G.render(g, barrel=b, dur=0.4, brass=False)
			bar[b] = round(info["peak_db"] - L_own, 1)
		t["barrel"] = bar
		# what reaches the eardrum under each piece worn in the Ears slot (a long gun's stock lifts the right cup)
		_, info, rowi = G.render(g, dur=0.4, brass=False)
		st = info["_stereo"]
		lk = 1 if rowi["ear_back"] is not None else None
		t["prot"] = {gid: round(float(G.spl(G.through_protection(st, G.PROTECTION[k], lk)) - G.spl(st)), 1) for gid, k in PROT.items()}
		# another's shot: two takes at 15 m and two at 300 m, and the level by distance, side-on, outdoors
		for tag, lst, dur in [("near", (0.0, 15.0), 1.6), ("far", (0.0, 300.0), 3.4)]:
			refs_k = []
			for k in range(2):
				y, L, ref = heard_take(g, lst, 31 + k, dur)
				write(y, "gs_%s_%s_%d" % (g, tag, k + 1))
				refs_k.append(ref)
			refs["gs_%s_%s" % (g, tag)] = round(float(np.mean(refs_k)), 2)
		fall = []
		for d in DIST:
			_, info, _ = G.render(g, listener=(0.0, float(d)), dur=d / G.C + 0.6, seed=5, brass=False)
			fall.append([d, round(float(G.spl(info["_stereo"] - info["_crack2"])), 1)])
		t["fall"] = fall
		table[g] = t
		print(g, t["ear"], t["dev"], t["barrel"], t["prot"], fall[3], fall[-3])
	# The crack: N-waves of three lengths, each with its ground bounce and its short ring
	cracks = {}
	rng = np.random.default_rng(3)
	for tag, T_us in [("a", 120.0), ("b", 180.0), ("c", 270.0)]:
		vals = []
		for k in range(2):
			row = dict(G.gun_info("machine_gun"))
			# find a miss distance and range giving this length, with the HK416's round
			best = None
			for y_m in [1.0, 2.0, 3.0, 5.0, 8.0, 12.0, 20.0]:
				for x_m in [30.0, 100.0, 200.0, 400.0, 600.0]:
					c = G.crack_for(row, np.array([x_m, y_m]), rng)
					if c is None:
						continue
					if best is None or abs(c[3] * 1e6 - T_us) < abs(best[3] * 1e6 - T_us):
						best = c
			cw, t_arr, dp, T, x_e, M = best
			lateral = -1.0
			az = float(np.degrees(np.arctan2(lateral * 3.0, 30.0)))
			st = G.spatial(cw, az, rng, direct_ms=2.0)
			Lc = G.spl(st)
			y = st / G.pa(heard(Lc)) * NORM_PEAK
			write(trim(y, tail_db=-55.0, min_s=0.15), "gs_crack_%s_%d" % (tag, k + 1))
			vals.append(-1.0)
		refs["gs_crack_" + tag] = round(float(np.mean(vals)), 2)
		cracks[tag] = T_us
	gd(refs, table, cracks)


def gd(refs, table, cracks):
	L = []
	L.append("class_name GunSim")
	L.append("extends RefCounted")
	L.append("## The code-made gunshots' table, written by tools/bake_gunsynth.py from the acoustic model (tools/gunsynth.py,")
	L.append("## docs/gunshot_acoustics.md): do not edit by hand, run the tool. Levels are peak dB SPL; the ear's mapping of a level")
	L.append("## to how loud it is played is heard(L) = PIVOT + KEEP * (L - PIVOT), and a take played at 0 dB stands for REF[take]")
	L.append("## (dB on the own-shot scale, full scale at FS: own shots their own level, the rest -1, being normalised), so a shot")
	L.append("## is played at heard(level) - FS - REF[take].")
	L.append("")
	L.append("const PIVOT := %.1f" % PIVOT)
	L.append("const KEEP := %.2f" % KEEP)
	L.append("const FS := %.1f" % G.FS_EAR)
	L.append("const REF := {")
	for k in sorted(refs):
		L.append('\t"%s": %.2f,' % (k, refs[k]))
	L.append("}")
	L.append("## Each gun: ear = peak at the shooter's ear (stock barrel, bare muzzle, outdoors); brake/supp/room = the same with")
	L.append("## a muzzle brake, a suppressor, under a roof; dev and barrel = dB on the bare shot at the ear; prot = dB the piece")
	L.append("## worn in the Ears slot takes off the shot at the eardrum (impulse figures; a long gun's stock lifts the right")
	L.append("## cup); fall = [metres, peak dB] heard side-on outdoors, ground, air and wind's eddies included.")
	L.append("const GUNS := {")
	for g, t in table.items():
		L.append('\t"%s": {"ear": %.1f, "brake": %.1f, "supp": %.1f, "room": %.1f,' % (g, t["ear"], t["brake"], t["supp"], t["room"]))
		L.append('\t\t"dev": %s, "barrel": %s,' % (fmt(t["dev"]), fmt(t["barrel"])))
		L.append('\t\t"prot": %s,' % fmt(t["prot"]))
		L.append('\t\t"fall": [%s]},' % ", ".join("[%d, %.1f]" % (d, l) for d, l in t["fall"]))
	L.append("}")
	L.append("## The crack takes by their N-wave's length (microseconds)")
	L.append("const CRACKS := {%s}" % ", ".join('"%s": %.0f' % (k, v) for k, v in cracks.items()))
	L.append("")
	L.append("")
	L.append("static func heard(l: float) -> float:")
	L.append("\treturn PIVOT + KEEP * (l - PIVOT)")
	L.append("")
	L.append("")
	L.append("## The volume (dB) to play a take at so it is heard as a level l (peak dB SPL at the ear).")
	L.append("static func vol(take: String, l: float) -> float:")
	L.append("\treturn heard(l) - FS - float(REF.get(take, 0.0))")
	L.append("")
	L.append("")
	L.append("## A gun's shot heard d metres off, side-on, outdoors: its peak dB SPL (between the measured distances by log).")
	L.append("static func at(g: String, d: float) -> float:")
	L.append("\tvar f: Array = GUNS.get(g, GUNS.machine_gun).fall")
	L.append("\tif d <= float(f[0][0]):")
	L.append("\t\treturn float(f[0][1]) - 20.0 * log(maxf(d, 0.3) / float(f[0][0])) / log(10.0)")
	L.append("\tfor i in f.size() - 1:")
	L.append("\t\tvar b: Array = f[i + 1]")
	L.append("\t\tif d <= float(b[0]):")
	L.append("\t\t\tvar a: Array = f[i]")
	L.append("\t\t\tvar k := log(d / float(a[0])) / log(float(b[0]) / float(a[0]))")
	L.append("\t\t\treturn lerpf(float(a[1]), float(b[1]), k)")
	L.append("\tvar z: Array = f[-1]")
	L.append("\treturn float(z[1]) - 26.0 * log(d / float(z[0])) / log(10.0)")
	open(OUT_GD, "w").write("\n".join(L) + "\n")


def fmt(d):
	return "{" + ", ".join('"%s": %.1f' % (k, v) for k, v in d.items()) + "}"


if __name__ == "__main__":
	main()
