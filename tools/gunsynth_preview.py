"""Renders the listening set for the code-made gunshots: every calibre, barrels, muzzle parts, places, distances,
cover and hearing protection, with the game's present recordings beside them.

Run: python3 tools/gunsynth_preview.py <out folder>
Writes <name>.mp3 for each clip and clips.json (what each one is, and its measured numbers).
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gunsynth as G

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/gunsynth_preview"
os.makedirs(OUT, exist_ok=True)
AUDIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
clips = []
NAMES = {"pistol": "Pistol (G17, 9x19)", "pistol9": "Auto Pistol (9x19)", "smg": "SMG (MP5, 9x19)", "revolver": "Revolver (.454 Casull)",
	"shotgun": "Pump Shotgun (12 ga 00 buck)", "autoshotgun": "Autoshotgun (12 ga)", "hand_cannon": "Hand Cannon (sawed-off 12 ga)",
	"machine_gun": "Machine Gun (HK416, 5.56)", "carbine": "Sunglass Carbine (M14, 7.62x51)", "lmg": "Belt Gun (M60, 7.62x51)",
	"minigun": "Minigun (7.62x51)", "sniper": "Sniper Rifle (Mosin, 7.62x54R)"}
GAME_FILE = {"pistol": "pistol45_1", "pistol9": "pistol9_1", "smg": "smg_1", "revolver": "revolver_1", "shotgun": "shotgun_1",
	"autoshotgun": "autoshotgun_1", "hand_cannon": "shotgun_2", "machine_gun": "rifle_1", "carbine": "rifle_2", "lmg": "mg_1",
	"minigun": "minigun_1", "sniper": "sniper_1"}


def emit(name, group, title, p, info, gain_db=0.0, note=""):
	x = G.to_digital(p * 10 ** (gain_db / 20))
	G.save(x, os.path.join(OUT, name + ".mp3"))
	clean = {k: (float(v) if isinstance(v, (np.floating,)) else v) for k, v in info.items()}
	clips.append({"file": name + ".mp3", "group": group, "title": title, "info": clean, "gain_db": gain_db, "note": note})
	print(name, clean.get("peak_db"))


def game(name, group, title, file, note):
	path = os.path.join(AUDIO, file + ".ogg")
	if not os.path.exists(path):
		return
	x = G.load(path)
	x = x / max(np.max(np.abs(x)), 1e-9) * 0.9
	G.save(x, os.path.join(OUT, name + ".mp3"))
	clips.append({"file": name + ".mp3", "group": group, "title": title, "info": {}, "gain_db": 0.0, "note": note, "game": True})
	print(name, "(game)")


# 1. Every gun at the shooter's ear, outdoors on grass, bare muzzle; the game's recording beside it
for g in NAMES:
	p, info, row = G.render(g, place_kind="open", dur=2.2, seed=3)
	emit("cal_" + g, "calibres", NAMES[g], p, info)
	game("game_" + g, "calibres", NAMES[g] + ": the game's recording now", GAME_FILE[g], "Today's in-game shot, normalised")

# 2. Barrel lengths: Sawn, stock, Long
for g in ["machine_gun", "shotgun", "sniper", "pistol"]:
	for b, lab in [("sawn_barrel", "Sawn Barrel"), (None, "stock barrel"), ("long_barrel", "Long Barrel")]:
		p, info, row = G.render(g, barrel=b, place_kind="open", dur=1.8, seed=4)
		emit("barrel_%s_%s" % (g, b or "stock"), "barrels", "%s, %s %.1f in" % (NAMES[g], lab, row["barrel_now_in"]), p, info)

# 3. Muzzle parts on the HK416 and others
for dev, lab in [("bare", "bare muzzle"), ("flash_hider", "Flash Hider"), ("compensator", "Compensator"), ("muzzle_brake", "Muzzle Brake"),
		("suppressor", "Suppressor"), ("heavy_suppressor", "Heavy Suppressor")]:
	p, info, row = G.render("machine_gun", device=dev, place_kind="open", dur=1.8, seed=5)
	emit("dev_mg_" + dev, "muzzle", "HK416, " + lab, p, info)
p, info, row = G.render("machine_gun", device="suppressor", place_kind="open", dur=1.8, seed=5, first_round=True)
emit("dev_mg_firstround", "muzzle", "HK416, Suppressor, first round pop (cold can)", p, info)
for g in ["smg", "pistol", "sniper", "shotgun", "revolver"]:
	p, info, row = G.render(g, device="suppressor", place_kind="open", dur=1.8, seed=5)
	emit("dev_%s_supp" % g, "muzzle", NAMES[g] + ", Suppressor", p, info)
p, info, row = G.render("sniper", device="muzzle_brake", place_kind="open", dur=1.8, seed=5)
emit("dev_sniper_brake", "muzzle", NAMES["sniper"] + ", Muzzle Brake", p, info)

# 4. Places, at the shooter
for pk, lab in [("open", "open grassland"), ("desert", "open desert"), ("forest", "forest"), ("valley", "valley with hills around"),
		("wood_room", "wooden house room"), ("concrete_room", "bare concrete room"), ("stone_hall", "great stone hall / cave")]:
	p, info, row = G.render("machine_gun", place_kind=pk, dur=3.2, seed=6)
	emit("place_mg_" + pk, "places", "HK416 in a " + lab if "room" in pk else "HK416, " + lab, p, info)
for pk in ["wood_room", "stone_hall"]:
	p, info, row = G.render("pistol", place_kind=pk, dur=3.0, seed=6)
	emit("place_pistol_" + pk, "places", "G17 in a " + ("wooden house room" if pk == "wood_room" else "great stone hall / cave"), p, info)
	p, info, row = G.render("shotgun", place_kind=pk, dur=3.0, seed=6)
	emit("place_shotgun_" + pk, "places", "Pump shotgun in a " + ("wooden house room" if pk == "wood_room" else "great stone hall / cave"), p, info)

# 5. Distance and the crack: downrange beside the line, off to the side, behind
LIFT = {25: 6, 50: 10, 100: 14, 150: 16, 300: 22, 400: 24, 800: 30}
for g, spots in [("machine_gun", [(50, 2), (150, 2), (400, 3), (100, 100), (-100, 0.5), (800, 10)]),
		("sniper", [(150, 3), (400, 3), (800, 10)]),
		("pistol", [(25, 2), (80, 2), (60, 60)]),
		("shotgun", [(15, 2), (60, 2)]),
		("revolver", [(50, 2), (200, 3)])]:
	for (x, y) in spots:
		r = float(np.hypot(x, y))
		lift = min([v for k, v in LIFT.items() if k >= r] or [30])
		p, info, row = G.render(g, listener=(x, y), place_kind="open", dur=3.6, seed=7)
		where = ("%d m downrange, %g m beside the bullet's line" % (x, y)) if x > abs(y) else (
			"%d m behind the shooter" % -x if x < 0 else "%d m off to the side" % round(r))
		emit("far_%s_%d_%d" % (g, x, y), "distance", "%s, %s" % (NAMES[g], where), p, info, gain_db=lift,
			note="Played %d dB louder than true so it can be heard against the near shots" % lift)
# subsonic: the same 9 mm can with and without a crack
p, info, row = G.render("smg", device="suppressor", listener=(40, 2), dur=2.4, seed=8)
emit("far_smg_supp_40", "distance", "MP5 suppressed, 40 m downrange (its 9 mm still cracks)", p, info, gain_db=10,
	note="Played 10 dB louder than true")

# 6. Behind cover: a rock, a wooden wall, a stone house
for obs, lab in [(None, "in the open"), (("rock", 0.25), "behind a rock taller than you"),
		(("wall", 25.0, 0.01, "wood_room"), "inside a wooden house"), (("wall", 300.0, 0.002, "wood_room"), "inside a stone house, shutters closed")]:
	p, info, row = G.render("machine_gun", listener=(60, 40), obstacle=obs, place_kind="open", dur=3.2, seed=9)
	emit("cover_mg_%s" % (obs[0] + ("_%d" % obs[1]) if obs else "open"), "cover", "HK416 72 m away, heard " + lab, p, info, gain_db=14,
		note="Played 14 dB louder than true")

# 7. Hearing protection, at the shooter, outdoors and in a room. The birds are lifted to be heard at all.
amb = G.load(os.path.join(AUDIO, "amb_birds.ogg"))
amb_pa_rms = G.pa(52.0)   # a quiet morning, about 52 dB


def with_ears(gun, place, prot_key, dur=4.0, ring=False):
	n = int(G.SR * dur)
	a = np.resize(amb, n)
	a = a / (np.sqrt(np.mean(a ** 2)) + 1e-12) * amb_pa_rms
	shot, info, row = G.render(gun, place_kind=place, dur=dur, shots=[0.8], seed=10)
	shot = shot[:n]
	lift = 10 ** (66 / 20)   # the birds lifted 66 dB, to be heard beside a shot at all
	prot = G.PROTECTION.get(prot_key) if prot_key else None
	if prot is None:
		ear_shot, ear_amb = shot, a
	else:
		ear_shot, ear_amb = G.through_protection(shot, prot), G.through_protection(a, prot)
	out = ear_shot + ear_amb * lift
	if prot is not None and "mic" in prot:
		line, g = G.mic_path(shot + a, prot["mic"])
		amb_line = G.hp(G.lp(a, prot["mic"]["hi"]), prot["mic"]["lo"]) * 10 ** (prot["mic"]["gain_db"] / 20) * g
		shot_line = line - G.hp(G.lp(a, prot["mic"]["hi"]), prot["mic"]["lo"]) * 10 ** (prot["mic"]["gain_db"] / 20) * g
		# the line's own hiss
		rng = np.random.default_rng(2)
		hiss = G.hp(G.lp(rng.standard_normal(n), 7000), 300) * G.pa(28) * g
		out = ear_shot + shot_line + (amb_line + hiss) * lift
	info["peak_db"] = round(G.spl(ear_shot), 1)
	if ring:
		# bare ears after a shot this loud: dull and ringing for a while (as the game plays it)
		t = np.arange(n) / G.SR
		k = np.clip((t - 0.82) / 0.02, 0, 1) * np.exp(-np.maximum(t - 0.82, 0) / 6.0)
		dull = G.lp(ear_amb, 1500) * lift
		out = ear_shot + ear_amb * lift * (1 - k) + dull * k * 0.4
		tone = np.sin(2 * np.pi * 5000 * t) * k * G.pa(155) * 10 ** (-46 / 20)
		out = out + tone
	return out, info


for place in ["open", "wood_room"]:
	where = "outdoors" if place == "open" else "in a wooden room"
	for key, lab in [(None, "bare ears"), ("cotton", "Cotton Plugs"), ("foam", "Earplugs (foam, deep fit)"), ("muffs", "Earmuffs"),
			("electronic", "Electronic Earmuffs"), ("double", "Earplugs under Earmuffs")]:
		p, info = with_ears("machine_gun", place, key, ring=(key is None))
		emit("ears_%s_%s" % (place, key or "bare"), "ears", "HK416 %s, %s" % (where, lab), p, info,
			note="The birds are lifted 66 dB so they can be heard at all; the shot is at its true level" + (
				". The ringing after is the game's own" if key is None else ""))

json.dump(clips, open(os.path.join(OUT, "clips.json"), "w"), indent=1)
print(len(clips), "clips")
