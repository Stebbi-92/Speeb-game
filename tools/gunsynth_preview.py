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


def emit(name, group, title, p, info, gain_db=0.0, note="", mode="ear", post=None):
	"""Writes a clip. mode "ear": as the ear hears it (G.ear_compress); "true": pressure as it is, only the
	limiter between. gain_db lifts far clips after that, so they can be heard at all."""
	st = info.get("_stereo") if np.ndim(p) == 1 else p
	if st is None:
		st = np.stack([p, p])
	if mode == "ear":
		x = G.ear_compress(st) * 10 ** (gain_db / 20)
		fs = G.FS_EAR
	else:
		x = st * 10 ** (gain_db / 20)
		fs = G.FS_TRUE
	if post is not None:
		x = post(x)
	x, lim = G.to_digital(x, fs)
	G.save(x, os.path.join(OUT, name + ".mp3"))
	clean = {k: (float(v) if isinstance(v, (np.floating,)) else v) for k, v in info.items() if not k.startswith("_")}
	clean["limit_db"] = round(lim, 1)
	clean["mode"] = mode
	clips.append({"file": name + ".mp3", "group": group, "title": title, "info": clean, "gain_db": gain_db, "note": note})
	print(name, clean.get("peak_db"), lim)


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
	emit("true_" + g, "calibres", NAMES[g] + ": pressure as it is", p, info, mode="true",
		note="No ear stage: the pressure on the same scale as every other clip, with only the limiter over the peak")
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
	a1 = np.resize(amb, n)
	a = np.stack([a1, np.roll(a1, int(G.SR * 1.3))])
	a = a / (np.sqrt(np.mean(a ** 2)) + 1e-12) * amb_pa_rms
	_, info, row = G.render(gun, place_kind=place, dur=dur, shots=[0.8], seed=10)
	shot = info["_stereo"][:, :n]
	lift = 10 ** (52 / 20)   # the birds lifted, to be heard beside a shot at all
	prot = G.PROTECTION.get(prot_key) if prot_key else None
	if prot is None:
		ear_shot, ear_amb = shot, a
	else:
		ear_shot, ear_amb = G.through_protection(shot, prot), G.through_protection(a, prot)
	heard = G.ear_compress(ear_shot)
	world = ear_amb * lift
	if prot is not None and "mic" in prot:
		mic = prot["mic"]
		line, g = G.mic_path(shot + a, mic)
		band = np.stack([G.hp(G.lp(c, mic["hi"]), mic["lo"]) for c in a]) * 10 ** (mic["gain_db"] / 20) * g
		shot_line = line - band
		rng = np.random.default_rng(2)
		hiss = np.stack([G.hp(G.lp(rng.standard_normal(n), 7000), 300) for _ in range(2)]) * G.pa(28) * g
		heard = G.ear_compress(ear_shot + shot_line)
		world = (band + hiss) * lift
	info["peak_db"] = round(G.spl(ear_shot), 1)
	out = heard + world
	if ring:
		# bare ears after a shot this loud: dull and ringing for a while (as the game plays it)
		t = np.arange(n) / G.SR
		k = np.clip((t - 0.82) / 0.02, 0, 1) * np.exp(-np.maximum(t - 0.82, 0) / 6.0)
		dull = np.stack([G.lp(c, 1500) for c in ear_amb]) * lift
		out = heard + world * (1 - k) + dull * k * 0.4
		out = out + np.sin(2 * np.pi * 5000 * t) * k * G.pa(G.FS_EAR) * 10 ** (-40 / 20)
	return out, info


for place in ["open", "wood_room"]:
	where = "outdoors" if place == "open" else "in a wooden room"
	for key, lab in [(None, "bare ears"), ("cotton", "Cotton Plugs"), ("foam", "Earplugs (foam, deep fit)"), ("muffs", "Earmuffs"),
			("electronic", "Electronic Earmuffs"), ("double", "Earplugs under Earmuffs")]:
		p, info = with_ears("machine_gun", place, key, ring=(key is None))
		x, lim = G.to_digital(p, G.FS_EAR)
		G.save(x, os.path.join(OUT, "ears_%s_%s.mp3" % (place, key or "bare")))
		clips.append({"file": "ears_%s_%s.mp3" % (place, key or "bare"), "group": "ears", "title": "HK416 %s, %s" % (where, lab),
			"info": {"peak_db": info["peak_db"]}, "gain_db": 0, "note": "The birds are lifted 52 dB so they can be heard at all; the shot is as the ear hears it" + (
				". The ringing after is the game's own" if key is None else "")})
		continue
		emit("ears_%s_%s" % (place, key or "bare"), "ears", "HK416 %s, %s" % (where, lab), p, info,
			note="The birds are lifted 66 dB so they can be heard at all; the shot is at its true level" + (
				". The ringing after is the game's own" if key is None else ""))

# 8. The mechanisms: each self-loader's cycle, suppressed so it can be heard, and alone
import gunmech
for g in ["pistol", "smg", "machine_gun", "carbine", "autoshotgun"]:
	p, info, row = G.render(g, device="suppressor", place_kind="open", dur=1.6, seed=11)
	emit("act_%s_supp" % g, "actions", NAMES[g] + ", suppressed: the action through the can's shot", p, info)
	mech, _ = gunmech.mechanism(g, np.random.default_rng(12), "grass")
	m = mech * G.pa(max(e for _, _, e in row["action"]))
	m2 = G.pan(np.r_[np.zeros(int(G.SR * 0.05)), m, np.zeros(int(G.SR * 0.3))], 50.0)
	emit("act_%s_alone" % g, "actions", NAMES[g] + ": the action alone, by the cheek", m2, {"peak_db": round(G.spl(m), 1)}, gain_db=12,
		note="The mechanism with no shot, lifted 12 dB")
p, info, row = G.render("machine_gun", device="suppressor", place_kind="concrete_room", dur=2.2, seed=13)
emit("act_mg_concrete", "actions", "HK416 suppressed in a concrete room: the brass rings on the floor after", p, info)

# 9. Small speakers: the low end a laptop or phone cannot play, given back as its harmonics
for g in ["shotgun", "sniper", "machine_gun"]:
	p, info, row = G.render(g, place_kind="open", dur=1.8, seed=3)
	emit("spk_%s_cut" % g, "speakers", NAMES[g] + ": on small speakers (nothing under 150 Hz)", p, info,
		post=lambda x: np.stack([G.hp(c, 150.0, 4) for c in x]))
	emit("spk_%s_vb" % g, "speakers", NAMES[g] + ": small speakers, with the lows given back as harmonics", p, info,
		post=lambda x: np.stack([G.hp(c, 150.0, 4) for c in G.virtual_bass(x)]))

json.dump(clips, open(os.path.join(OUT, "clips.json"), "w"), indent=1)
print(len(clips), "clips")
