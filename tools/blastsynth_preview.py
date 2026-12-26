#!/usr/bin/env python3
"""Renders the listening set for the code-made blasts and the RPG-7 (tools/blastsynth.py).

Run: python3 tools/blastsynth_preview.py <out folder>
Writes <name>.mp3 for each clip and data.js (what each one is, and its numbers).
"""
import json
import os
import sys
from multiprocessing import Pool

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blastsynth as B  # noqa: E402
import gunsynth as G  # noqa: E402
import helisynth as H  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/blast_preview"
SR, C = G.SR, G.C


def add(dst, src, at_s):
	i = int(max(at_s, 0) * SR)
	m = min(src.shape[1], dst.shape[1] - i)
	if m > 0:
		dst[:, i:i + m] += src[:, :m]


def blast_clip(kind, r, **kw):
	st, info = B.blast(kind, r, dur=max(3.0, r / C + 2.8), **kw)
	info["delay_s"] = round(r / C, 2)
	i = int(max(0, r / C - 0.05) * SR)     # the wait is told, not played
	return st[:, i:], info


def rpg(ear, target, dur, own=False, seed=5, prot=None, launch_r=None, blast=True, place="open"):
	"""The whole shot: the booster, the motor and coast, the burst at target m down its path, for an ear at (x, y)."""
	t0 = 0.05
	out = np.zeros((2, int(SR * dur)))
	if own:
		st, li = B.launch("own", seed=seed, dur=dur, place=place)
	else:
		st, li = B.launch("side", launch_r, seed=seed, dur=dur, place=place)
	att = (lambda q: G.through_protection(q, G.PROTECTION[prot], 1)) if prot else (lambda q: q)
	# (each part goes through the ear stage by itself, as the game plays them)
	add(out, B.ear(att(st)), t0)
	y, az, _ = B.passage(ear, seed, dur, stop_m=target)
	add(out, B.ear(att(B.pan_moving(y, az))), t0)
	info = {"peak_db": li["peak_db"]}
	if blast:
		t, x, v, _ = B.flight()
		tf = float(t[np.searchsorted(x, target)])
		r = float(np.hypot(target - ear[0], ear[1]))
		b, bi = B.blast("rocket", r, seed=seed, dur=dur, place=place)
		add(out, B.ear(att(b)), t0 + tf)
		info.update({"blast_db": bi["peak_db"], "blast_after_s": round(tf + r / C, 2), "v_ms": round(float(v[np.searchsorted(x, target)]))})
	return out, info


def digital(st, l=None):
	"""One part through the ear stage, on the shots' scale, as samples."""
	return B.ear(st) / G.pa(G.FS_EAR)


def duck(x, hits, dur):
	"""The world under loud shots, as the game does it to a steady sound: (l - 130) x 1.2 dB, held 0.12 s, back in 0.6 s."""
	t = np.arange(x.shape[1]) / SR
	g = np.zeros(len(t))
	for at, l in hits:
		k = np.clip((l - 130.0) * 1.2, 0, 24)
		g = np.maximum(g, np.where(t >= at, k * np.clip(1 - (t - at - 0.12) / 0.6, 0, 1), 0))
	return x * 10 ** (-g / 20)


def heli(path=None, nose=None, dur=8.0, bursts=(), cannon_r=40.0, cannon_fwd=0.7, land_r=None, land_after=0.05, missiles=(), seed=2, wall=None):
	"""The helicopter (path, or None for the cannon alone), its bursts (start times, ten rounds each), where they land."""
	out = np.zeros((2, int(SR * dur)))
	hits = []
	info = {}
	n = int(SR * dur)
	rng = np.random.default_rng(seed)
	if bursts:
		shots = [H.cannon(cannon_r, k, cannon_fwd) for k in range(4)]
		lands = [B.blast("he30", land_r, seed=k, dur=1.8, delay=False) for k in range(4)] if land_r else []
		info["peak_db"] = round(shots[0][1], 1)
		for b in bursts:
			for k in range(10):
				at = b + k * H.RATE_S + rng.uniform(-0.002, 0.002)
				st, l = shots[int(rng.integers(4))]
				add(out, digital(st) * 10 ** (rng.uniform(-0.7, 0.3) / 20), at + cannon_r / C)
				hits.append((at + cannon_r / C, l))
				if lands:
					st2, bi = lands[int(rng.integers(4))]
					r2 = land_r * rng.uniform(0.8, 1.3)
					add(out, digital(st2) * (land_r / r2) ** 0.85, at + land_after + r2 / C)
					hits.append((at + land_after + r2 / C, bi["peak_db"]))
					info["blast_db"] = bi["peak_db"]
	for at, dist, ear, r2 in missiles:
		y, T = H.hellfire(dist, ear, seed, 3.0)
		y = G.lp(y, 9000, 1)[:len(y)]
		add(out, digital(np.stack([y, y])), at)
		hits.append((at + 0.1, G.spl(y)))
		st, bi = B.blast("hellfire", r2, seed=seed, dur=3.5)
		add(out, digital(st), at + T)
		hits.append((at + T + r2 / C, bi["peak_db"]))
		info["blast_db"] = bi["peak_db"]
	if path:
		x, l = H.fly(path, (0.0, 1.7, 0.0), dur, seed, nose)
		if wall:
			x = np.stack([G.minphase_filter(c, lambda q: 10 ** (-G.wall_tl(q, *wall) / 20), 0.02)[:n] for c in x])
		info["dba"] = round(float(l), 1)
		out += duck(x[:, :n], hits, dur)
	return out * G.pa(G.FS_EAR), info


def straight(speed, side, height, t_pass):
	return lambda t: np.stack([speed * (np.asarray(t) - t_pass), np.full(np.shape(t), height), np.full(np.shape(t), -side)], 1)


def orbit(r, height, rate=0.22, off=0.0):
	return lambda t: np.stack([r * np.cos(rate * np.asarray(t) + 1.0) + off, np.full(np.shape(t), height), r * np.sin(rate * np.asarray(t) + 1.0) - 4.0], 1)


def inward(r, height, rate=0.22, off=0.0):
	p = orbit(r, height, rate, off)
	return lambda t: (np.array([off, height, -4.0]) - p(t)) / r


def still(x, y, z):
	return lambda t: np.stack([np.full(np.shape(t), float(x)), np.full(np.shape(t), float(y)), np.full(np.shape(t), float(z))], 1)


def toward(x, y, z):
	u = -np.array([x, 0.0, z], float)
	u = u / np.linalg.norm(u)
	return lambda t: np.tile(u, (len(np.atleast_1d(t)), 1))


JOBS = []


def job(name, group, title, fn, args=(), kw=None, note="", gain=0.0):
	JOBS.append((name, group, title, fn, args, kw or {}, note, gain))


for r in (10, 30, 100, 300, 1000):
	job("frag_%d" % r, "frag", "Frag grenade, %d m off" % r, "blast", ("frag", r), {"seed": 3})
	job("rocket_%d" % r, "warhead", "RPG warhead, %d m off" % r, "blast", ("rocket", r), {"seed": 4})
job("frag_wall", "place", "Frag grenade 10 m off, behind a brick wall", "blast", ("frag", 10), {"seed": 3, "wall": (200.0, 0.01)})
job("frag_room", "place", "Frag grenade in your own concrete room", "blast", ("frag", 5), {"seed": 3, "place": "concrete_room"},
	note="You would not live to hear this one; it is here for the sound of a room")
job("frag_hall", "place", "Frag grenade in a stone hall, 15 m off", "blast", ("frag", 15), {"seed": 3, "place": "stone_hall"})
job("frag_forest", "place", "Frag grenade in a forest, 60 m off", "blast", ("frag", 60), {"seed": 3, "place": "forest", "ground": "forest"})
job("rocket_valley", "place", "RPG warhead in a valley, 300 m off", "blast", ("rocket", 300), {"seed": 4, "place": "valley"})
job("own_80", "gunner", "You fire at something 80 m off", "rpg", ((-0.5, 0.0), 80.0, 3.4, True))
job("own_250", "gunner", "You fire at something 250 m off", "rpg", ((-0.5, 0.0), 250.0, 4.6, True))
job("own_miss", "gunner", "You fire at the sky: no burst until it kills itself", "rpg", ((-0.5, 0.0), 1000.0, 4.0, True), {"blast": False})
job("own_80_foam", "gunner", "The same 80 m shot, foam plugs in", "rpg", ((-0.5, 0.0), 80.0, 3.4, True), {"prot": "foam"}, note="The peak is outside the plugs")
job("own_80_muffs", "gunner", "The same 80 m shot, earmuffs on", "rpg", ((-0.5, 0.0), 80.0, 3.4, True), {"prot": "muffs"}, note="The peak is outside the muffs")
job("by_side", "others", "Someone fires 15 m to your left", "rpg", ((0.0, 15.0), 200.0, 4.2), {"launch_r": 15.0})
job("by_pass", "others", "Fired from 150 m off, it passes 4 m from you and bursts 60 m behind", "rpg", ((150.0, 4.0), 210.0, 4.2), {"launch_r": 150.0})
job("by_far", "others", "Fired 300 m off, bursting 100 m from you", "rpg", ((300.0, 60.0), 220.0, 5.4), {"launch_r": 306.0})
job("heli_pass", "heli", "It comes from 500 m, passes 40 m up and goes", "heli", (straight(62.0, 25.0, 40.0, 8.0),), {"dur": 15.0})
job("heli_orbit", "heli", "It circles you as the Gunship does, 40 m off", "heli", (orbit(26.0, 30.0), inward(26.0, 30.0)), {"dur": 12.0})
job("heli_300", "heli", "Holding still 300 m off, nose toward you", "heli", (still(-60, 40, -290), toward(-60, 0, -290)), {"dur": 6.0})
job("heli_1500", "heli", "1.5 km off", "heli", (still(200, 80, -1480), toward(200, 0, -1480)), {"dur": 6.0})
job("heli_roof", "heli", "Circling 40 m off, heard from inside a building", "heli", (orbit(26.0, 30.0), inward(26.0, 30.0)), {"dur": 6.0, "wall": (200.0, 0.01)})
job("m230_near", "m230", "A ten-round burst, 40 m from you", "heli", (), {"dur": 3.0, "bursts": (0.05,)})
job("m230_land", "m230", "The gun 40 m off, its shells landing 20 m from you", "heli", (), {"dur": 3.0, "bursts": (0.05,), "land_r": 20.0})
job("m230_far", "m230", "A burst heard 800 m off", "heli", (), {"dur": 6.0, "bursts": (0.0,), "cannon_r": 800.0, "cannon_fwd": 0.0, "land_r": 780.0, "land_after": 0.2})
job("hellfire", "m230", "A Hellfire leaves 40 m from you and hits 45 m away", "heli", (), {"dur": 4.0, "missiles": ((0.05, 60.0, (5.0, 40.0), 45.0),)})
job("heli_all", "m230", "All of it: circling, two bursts, a Hellfire", "heli", (orbit(26.0, 30.0), inward(26.0, 30.0)), {"dur": 13.0, "bursts": (2.0, 4.6, 10.0), "land_r": 22.0, "missiles": ((7.2, 60.0, (5.0, 40.0), 45.0),)})
job("game_rotor", "m230", "The rotor in the game now", "file", ("assets/audio/rotor_gunship.wav",))
job("game_cannon", "m230", "The cannon in the game now", "file", ("assets/audio/gunship_cannon_1.ogg",))
job("cmp_pistol", "scale", "9 mm pistol, your own shot", "gun", ("pistol9",))
job("cmp_revolver", "scale", ".454 revolver, your own shot", "gun", ("revolver",))
job("cmp_sniper", "scale", "Mosin rifle, your own shot", "gun", ("sniper",))
job("cmp_launch", "scale", "RPG, your own launch alone", "launch", ())
job("game_boom", "scale", "The blast in the game now (recording)", "file", ("assets/audio/boom.ogg",))
job("game_rocket", "scale", "The rocket in the game now (recording)", "file", ("assets/audio/rocket.ogg",))


def run(j):
	name, group, title, fn, args, kw, note, gain = j
	clip = {"file": name + ".mp3", "group": group, "title": title, "note": note, "gain_db": gain, "info": {}}
	if fn == "file":
		x = G.load(args[0])
		G.save(np.atleast_2d(x), os.path.join(OUT, name + ".mp3"))
		clip["game"] = True
		return clip
	if fn == "blast":
		st, info = blast_clip(*args, **kw)
	elif fn == "rpg":
		st, info = rpg(*args, **kw)
	elif fn == "heli":
		st, info = heli(*args, **kw)
	elif fn == "launch":
		st, info = B.launch("own", seed=5)
	else:
		_, info, _ = G.render(args[0], dur=2.0, seed=5, brass=False)
		st = info["_stereo"]
		info = {"peak_db": info["peak_db"]}
	x = (st if fn in ("rpg", "heli") else B.ear(st) if fn in ("blast", "launch") else G.ear_compress(st)) * 10 ** (gain / 20)
	x, lim = G.to_digital(x, G.FS_EAR, ceiling=0.7)
	info["limit_db"] = round(float(lim), 1)
	G.save(x, os.path.join(OUT, name + ".mp3"))
	clip["info"] = {k: (float(v) if isinstance(v, np.floating) else v) for k, v in info.items()}
	print(name, clip["info"], flush=True)
	return clip


def run_at(k):
	return run(JOBS[k])     # (by number: the paths are made in place and do not travel between processes)


GROUPS = [
	{"id": "frag", "title": "Frag grenade by distance", "text": "Each at its true level against the others. The wait for the sound to arrive is given, not played. Close up the fragments go by just before the shock, and earth falls back after it."},
	{"id": "warhead", "title": "RPG warhead by distance", "text": "A little over twice the explosive of the grenade, in a thinner case: a longer, deeper push."},
	{"id": "gunner", "title": "Firing the RPG", "text": "The booster throws the grenade out, the motor lights 11 metres on and goes away from you, and the burst comes back when sound would."},
	{"id": "others", "title": "Hearing one fired", "text": "The motor is loudest off its tail, so it roars as it goes past, and its pitch drops."},
	{"id": "heli", "title": "The Apache", "text": "Three parts: the main rotor's beat (19 a second), the tail rotor's buzz, and the wash and engines. Each is louder in its own directions, so the sound turns as it does."},
	{"id": "m230", "title": "Its cannon and its Hellfire", "text": "625 rounds a minute. Each shot is its own blast, and each shell bursts where it lands, which you often hear first. The last two are the sounds in the game now."},
	{"id": "place", "title": "Walls, rooms, forest and valley", "text": "The same bursts with something around or between."},
	{"id": "scale", "title": "Next to the guns, and the sounds in the game now", "text": "The guns as they already are in the game, on the same scale. The two recordings are the ones these would replace."},
]

if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True)
	# (a second argument: only the clips whose names start with it; data.js is written on a full run)
	only = sys.argv[2] if len(sys.argv) > 2 else ""
	if only:
		for j in JOBS:
			if j[0].startswith(only):
				run(j)
		sys.exit()
	with Pool(max(1, (os.cpu_count() or 2))) as p:
		clips = p.map(run_at, range(len(JOBS)), chunksize=1)
	with open(os.path.join(OUT, "data.js"), "w") as f:
		f.write("const DATA=" + json.dumps({"groups": GROUPS, "clips": clips}) + ";\n")
