"""Renders the listening set for the code-made bullet impacts: every surface, every calibre, the round's speed,
heard near and far, from the shooter's place and from beside where it lands, with ricochets.

Run: python3 tools/impactsynth_preview.py <out folder>
Writes <name>.mp3 for each clip and data.js (what each one is, and its numbers).
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gunsynth as G
import impactsynth as I

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/impact_preview"
os.makedirs(OUT, exist_ok=True)
clips = []
NAMES = {"pistol": "9 mm pistol", "smg": "9 mm SMG", "revolver": ".454 revolver", "shotgun": "12 ga buckshot",
	"machine_gun": "5.56 HK416", "carbine": "7.62x51 M14", "sniper": "7.62x54R Mosin"}
SURF = {"steel_target": "an AR500 steel target", "iron": "heavy scrap iron", "sheet": "a car's body panel", "armour": "plate armour",
	"wood": "a pine board", "glass": "a window pane", "stone": "stone or concrete", "earth": "earth", "sand": "sand", "water": "water",
	"flesh": "a body (chest)", "flesh_bone": "a body, through bone", "bone": "a skeleton's form", "shell": "a crawler's shell"}
LIFT_ALONE = 24.0   # impacts on their own are lifted this much (all alike, so they keep their proportions)


def emit(name, group, title, st, info, gain_db=0.0, note="", crack=None):
	x = G.ear_compress(st, crack=crack) * 10 ** (gain_db / 20)
	x, lim = G.to_digital(x, G.FS_EAR)
	G.save(x, os.path.join(OUT, name + ".mp3"))
	clean = {k: (float(v) if isinstance(v, (np.floating,)) else (bool(v) if isinstance(v, np.bool_) else v)) for k, v in info.items() if not k.startswith("_")}
	clean["limit_db"] = round(lim, 1)
	clips.append({"file": name + ".mp3", "group": group, "title": title, "info": clean, "gain_db": gain_db, "note": note})
	print(name, clean.get("peak_db"), clean.get("hit_db"), lim, flush=True)


def heard(p1, r, az, seed, ground="grass", place="open", hs=0.5, dur=None):
	"""An impact's 1 m pressure carried r metres, as the two ears hear it from az degrees."""
	y = I.carry(p1, r, ground=ground, place=place, hs=hs, rng=np.random.default_rng(seed))
	if dur:
		y = np.r_[y, np.zeros(max(0, int(SR * dur) - len(y)))][:int(SR * dur)]
	return G.spatial(y, az, np.random.default_rng(seed + 7), direct_ms=3.0), y


SR = G.SR


def alone(name, group, title, gun, surf, x, r=10.0, seed=1, note="", ground="grass", place="open", dur=1.4, lift=LIFT_ALONE):
	p, info = I.impact(gun, surf, x=x, seed=seed, dur=dur)
	st, y = heard(np.r_[np.zeros(int(SR * 0.03)), p], r, 25.0, seed, ground=ground, place=place, dur=dur + r / G.C + 0.1)
	info["hit_db"] = round(G.spl(y), 1)
	info["r_m"] = r
	emit(name, group, title, st, info, gain_db=lift, note=note)


# 1. Every surface, one round: the HK416's 5.56 at 50 m, heard from 10 m
for s in SURF:
	alone("surf_mg_" + s, "surfaces", "5.56 into " + SURF[s], "machine_gun", s, 50.0, seed=11,
		note="A 5.56 M855 at 50 m (about %d m/s) striking %s, heard 10 m off, lifted %d dB" % (round(I.round_at("machine_gun", 50.0)["v"]), SURF[s], LIFT_ALONE))
for s in ["steel_target", "wood", "stone", "earth", "flesh", "water"]:
	alone("surf_pistol_" + s, "surfaces", "9 mm into " + SURF[s], "pistol", s, 15.0, seed=12,
		note="A 9 mm at 15 m striking %s, heard 10 m off, lifted %d dB" % (SURF[s], LIFT_ALONE))

# 2. Every calibre on the same things
for s in ["flesh", "steel_target", "earth", "iron"]:
	for g in NAMES:
		alone("cal_%s_%s" % (s, g), "calibres", "%s into %s" % (NAMES[g], SURF[s]), g, s, 30.0, seed=13,
			note="At 30 m from the muzzle, heard 10 m off, lifted %d dB" % LIFT_ALONE)

# 3. The round's speed: the Mosin's round landing at 25 m, 400 m and 900 m
for s in ["flesh", "earth", "steel_target"]:
	for x in [25, 400, 900]:
		v = I.round_at("sniper", float(x))["v"]
		alone("speed_%s_%d" % (s, x), "speed", "Mosin round at %d m (%d m/s) into %s" % (x, v, SURF[s]), "sniper", s, float(x), seed=14,
			note="The same round slower: its energy goes as v squared, heard 10 m off, lifted %d dB" % LIFT_ALONE)


# 4. From the shooter: the shot, then the hit coming back
def from_shooter(name, title, gun, surf, d, place="open", seed=21, note="", ground="grass", dur=None):
	t0 = 0.05
	v, tf = G.flight(G.gun_info(gun), d)
	dur = dur or max(2.6, t0 + tf + d / G.C + 1.4)
	pk = place if place in G.OUTDOORS else "open"
	p_shot, info, row = G.render(gun, place_kind=place, dur=dur, seed=seed, brass=False)
	st = info["_stereo"]
	p1, ii = I.impact(gun, surf, x=d, seed=seed, dur=1.6)
	if place in G.ROOMS:
		y = I.carry(p1, d, place=place, rng=np.random.default_rng(seed))
		y = np.r_[np.zeros(int(SR * (t0 + tf))), y]
		h2 = G.spatial(y, 5.0, np.random.default_rng(seed + 3), direct_ms=3.0)
	else:
		h2, y = heard(p1, d, 5.0, seed, ground=ground, place=pk)
		h2 = np.concatenate([np.zeros((2, int(SR * (t0 + tf)))), h2], axis=1)
	n = st.shape[1]
	st = st.copy()
	m = min(n, h2.shape[1])
	st[:, :m] += h2[:, :m]
	info.update({"hit_db": round(G.spl(y), 1), "hit_after_ms": round((tf + d / G.C) * 1000), "surface": surf, "d_m": d})
	emit(name, "shooter", title, st, info, note=note)


from_shooter("sh_pistol_steel25", "9 mm pistol at a steel plate 25 m off", "pistol", "steel_target", 25.0)
from_shooter("sh_mg_steel100", "HK416 at a steel plate 100 m off", "machine_gun", "steel_target", 100.0)
from_shooter("sh_sniper_steel400", "Mosin at a steel plate 400 m off", "sniper", "steel_target", 400.0)
from_shooter("sh_sniper_steel1000", "Mosin at a steel plate 1 km off", "sniper", "steel_target", 1000.0, dur=5.5)
from_shooter("sh_sniper_deer200", "Mosin at a deer 200 m off", "sniper", "flesh", 200.0,
	note="Hunters hear this 'thwack' at 100-250 m when the muzzle doesn't drown it: listen after the shot's own echo")
from_shooter("sh_mg_flesh60", "HK416 into a body 60 m off", "machine_gun", "flesh", 60.0)
from_shooter("sh_shotgun_sheet15", "Buckshot into a car door 15 m off", "shotgun", "sheet", 15.0)
from_shooter("sh_mg_stone30", "HK416 into a concrete wall 30 m off", "machine_gun", "stone", 30.0)
from_shooter("sh_revolver_iron20", ".454 into scrap iron 20 m off", "revolver", "iron", 20.0)
from_shooter("sh_pistol_room", "9 mm into a concrete room's far wall (4 m)", "pistol", "stone", 4.0, place="concrete_room")
for d, lift in [(400, 60), (1000, 75)]:
	alone("sh_steel_alone_%d" % d, "shooter", "The ping alone from %d m, lifted %d dB" % (d, lift), "sniper", "steel_target", float(d), r=float(d),
		seed=21, lift=lift, dur=1.8, note="A real ear rests a moment after the shot and hears this clearly in a quiet field; played at the shot's scale it is %d dB under it" % lift)
from_shooter("sh_mg_water80", "HK416 into a pond 80 m off", "machine_gun", "water", 80.0)


# 5. Where it lands: the round striking beside you (its crack, the hit, then the shot)
def incoming(name, title, gun, surf, D, miss=2.0, seed=31, note="", ground="grass"):
	t0 = 0.05
	v, tf = G.flight(G.gun_info(gun), D)
	dur = max(2.6, t0 + D / G.C + 1.5)
	p_shot, info, row = G.render(gun, place_kind="open", listener=(D, miss), dur=dur, seed=seed, brass=False)
	st = info["_stereo"].copy()
	cr = info.get("_crack2")
	p1, ii = I.impact(gun, surf, x=D, seed=seed, dur=1.6)
	h2, y = heard(p1, miss, 35.0, seed, ground=ground)
	h2 = np.concatenate([np.zeros((2, int(SR * (t0 + tf)))), h2], axis=1)
	m = min(st.shape[1], h2.shape[1])
	st[:, :m] += h2[:, :m]
	info.update({"hit_db": round(G.spl(y), 1), "surface": surf, "d_m": D})
	emit(name, "incoming", title, st, info, note=note, crack=cr if cr is not None and np.any(cr) else None)


incoming("in_mg_earth150", "HK416 from 150 m, into the dirt 2 m from you", "machine_gun", "earth", 150.0)
incoming("in_sniper_stone500", "Mosin from 500 m, into the wall 1.5 m from you", "sniper", "stone", 500.0, miss=1.5)
incoming("in_pistol_wood25", "9 mm from 25 m, into the post 1 m from you", "pistol", "wood", 25.0, miss=1.0)
incoming("in_shotgun_earth20", "Buckshot from 20 m, into the ground 2 m from you", "shotgun", "earth", 20.0)
incoming("in_mg_iron100", "HK416 from 100 m, into the wreck you hide behind (1 m)", "machine_gun", "iron", 100.0, miss=1.0)
incoming("in_mg_flesh50", "HK416 from 50 m, into the pilgrim 3 m from you", "machine_gun", "flesh", 50.0, miss=3.0)


# 6. Ricochets: the hit, then the whine as it tumbles away
def rico(name, title, gun, surf, x, keep, listener, dir_out, seed=41, r_hit=8.0, note=""):
	v = I.round_at(gun, x)["v"]
	p1, ii = I.impact(gun, surf, v=v * 0.8, seed=seed, dur=1.2)
	h, y = heard(np.r_[np.zeros(int(SR * 0.03)), p1 * 0.5], r_hit, 20.0, seed, dur=2.0)
	w, wi = I.ricochet(gun, v, keep=keep, seed=seed, dur=1.8, listener=listener, dir_out=dir_out)
	w = np.r_[np.zeros(int(SR * 0.03)), w]
	w2 = G.spatial(w, -30.0, np.random.default_rng(seed + 1), direct_ms=200.0)
	n = max(h.shape[1], w2.shape[1])
	st = np.zeros((2, n))
	st[:, :h.shape[1]] += h
	st[:, :w2.shape[1]] += w2
	wi.update({"surface": surf, "v_ms": round(v), "hit_db": round(G.spl(y), 1), "whine_db": round(G.spl(w), 1)})
	emit(name, "ricochet", title, st, wi, gain_db=LIFT_ALONE / 2, note=note or "Lifted %d dB" % (LIFT_ALONE / 2))


rico("rico_mg_stone", "5.56 glancing off stone, flying away", "machine_gun", "stone", 60.0, 0.55, (8.0, -6.0), (1.0, 0.25))
rico("rico_pistol_iron", "9 mm glancing off iron", "pistol", "iron", 10.0, 0.6, (6.0, -5.0), (1.0, 0.3))
rico("rico_sniper_stone", "Mosin round glancing off a rock, passing near you", "sniper", "stone", 300.0, 0.5, (8.0, -6.0), (-0.3, -1.0))
rico("rico_smg_stone", "9 mm SMG glancing off a wall", "smg", "stone", 20.0, 0.6, (6.0, -4.0), (1.0, 0.4))

GROUPS = [
	{"id": "surfaces", "title": "What it strikes", "text": "The same round into each thing, heard from 10 m. Steel rings by its plate modes; a car panel or a board is shot through and gives up little; earth and water are pushed out and fall back; a body is pushed out by the bullet's cavity; stone spalls and chips fall."},
	{"id": "calibres", "title": "Calibre, mass and speed", "text": "Every round, landing at 30 m, into the same things. Energy (half m v squared) sets how much a body's cavity opens and how much soil is thrown; momentum (m v) sets how hard a plate is struck; speed sets how fast (a faster stop is brighter) and whether it goes through."},
	{"id": "speed", "title": "Slower rounds, further off", "text": "The Mosin's round as it lands near, at 400 m and at 900 m: it has lost much of its speed, so it hits softer and duller."},
	{"id": "shooter", "title": "From where you shoot", "text": "The shot, then the hit coming back: it lands after the bullet's flight, and is heard after the sound's way back. Levels are true to the shot (nothing lifted), so a far hit is small beside your own shot, as it is."},
	{"id": "incoming", "title": "Where it lands", "text": "You are near where the round lands: its crack (if still supersonic), the hit beside you, then the shot from afar. Nothing lifted."},
	{"id": "ricochet", "title": "Ricochets", "text": "A round that glances off is bent and tumbles: it whines at twice its tumbling rate, falling in pitch as its spin dies, and is shifted as it flies off."},
]
with open(os.path.join(OUT, "data.js"), "w") as f:
	f.write("const DATA=" + json.dumps({"groups": GROUPS, "clips": clips}) + ";\n")
print(len(clips), "clips")
