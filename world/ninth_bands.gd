class_name WNinthBands
extends RefCounted
## The Ninth's men on the Far Shores (the road ledger, 17 to 19): three bands sworn to the Mouth's keepers, in pale
## coats with a cold lamp, who keep near their shore's shrine-bowl. No hail: come near and they fight.
##
## - The Bell-Followers (the Frostmark), Hakon the Cold and five Frostfolk who left their hearths, round the Frost Bowl
##   every second dawn. Beaten, Hakon's coat holds a letter to his sister Thora, never sent: carry it to Thora (she
##   puts out his hearth and names it again for his son) or burn it (his hearth stays lit for a man who is gone).
## - The Dry Hands (the Sunward Reach), Kemal Dry-Hand and five water-runners who went over, by the Sun Bowl. Beaten,
##   Nur's skin, taken from her body, is full of the Sun Bowl's oil: bring it to Ennis at Shadewell (the cistern feeds
##   the bowl from then, no oil wanted) or to her cousin Idris (he runs it to her mother; the Reach warms to the pilgrim).
## - Ottilie's Riders (the Pale Steppe), Arslan White-Lamp and four riders, round the Horn Bowl, fast. Bair the
##   cat-keeper at Stillwater kept the kit of Arslan's dying cat: bring the kit to the fight (Arslan breaks his lamp and
##   rides away, never seen again) or beat him (Mother Ileana asks for his saddle to burn).
##
## Where each stands comes from the day; the fight is the host's; what is settled is in the flags.

const BANDS := {
	"bell_followers": {"land": "frost", "name": "The Bell-Followers", "leader": "Hakon the Cold", "n": 6, "every": 2, "item": "hakon_letter"},
	"dry_hands": {"land": "sun", "name": "The Dry Hands", "leader": "Kemal Dry-Hand", "n": 6, "every": 3, "item": "nur_skin"},
	"ottilies_riders": {"land": "steppe", "name": "Ottilie's Riders", "leader": "Arslan White-Lamp", "n": 5, "every": 1, "item": "arslan_saddle"},
}
const RING := 150.0          ## how far from the bowl they keep
const SHOW := 170.0
const CHARGE := 42.0         ## they rise this near
const GIVE_UP := 160.0
const PALE := Color(0.86, 0.86, 0.84)
const REACH_REP := 3

const SAY_RISE := {
	"bell_followers": "Pale coats on the ice, and a cold lamp. They come at you without a word.",
	"dry_hands": "Pale scarves on the glass, and a cold lamp. They come at you without a word.",
	"ottilies_riders": "Hooves on the grass, and a cold lamp swinging from a saddle. They charge.",
}
const SAY_DOWN := {
	"bell_followers": "In Hakon's coat there is a letter to Thora at Hearthholm, folded small. It was never sent.",
	"dry_hands": "Among the Dry Hands' packs is a water-skin, full. It is not water. It smells of the Sun Bowl.",
	"ottilies_riders": "Arslan White-Lamp is down. His saddle is still warm, and the cold lamp hangs from it.",
}
const SAY_KEEP := "Keep it for Thora."
const SAY_BURN := "Burn it."
const SAY_BURNED := "The letter catches at the corner and goes. Somewhere in Hearthholm, Hakon's hearth stays lit for a man who is gone."
const SAY_THORA_ASK := "A letter from your brother Hakon."
const SAY_THORA := "Thora reads it twice, standing. Then she goes to his hearth and puts it out with her own hands, and lights it again. \"Hakon's son's hearth,\" she says. \"Say it with me.\""
const SAY_ENNIS_ASK := "This skin is full of the Sun Bowl's oil."
const SAY_ENNIS := "Ennis pours it into the cistern's lamp-jar, slowly. \"Then the cistern will feed the bowl. It won't want your oil again.\""
const SAY_IDRIS_ASK := "This was Nur's."
const SAY_IDRIS := "Idris holds the skin a long time. \"She never drank from it. Never.\" Then he runs, faster than you have seen anyone run, to take it to her mother."
const SAY_BAIR_ASK := "Arslan White-Lamp rides with the Ninth."
const SAY_BAIR := "Bair goes very still. \"His cat had a kit before she died. I kept it. He doesn't know.\" He puts it in your arms, basket and all. \"Show him. Before you fight him.\""
const SAY_KIT := "Arslan sees the kit in your arms and reins in. For a long time he just looks. Then he takes the cold lamp off his saddle, breaks it on a stone, and rides away east. Nobody sees him again."
const SAY_ILEANA_ASK := "I have Arslan's saddle."
const SAY_ILEANA := "Mother Ileana takes the saddle. \"Then he is done with it.\" She burns it on the prow fire, and says nothing while it burns."

var w
var said: Array = []          ## (testing aid)
var _nodes := {}              ## id -> {root, figs}
var _foes := {}               ## (host) id -> its foes
var _rise_told := {}


func _init(world) -> void:
	w = world


func ended(id: String) -> String:
	for f in w.flags:
		var fs := str(f)
		if fs.begins_with("bandend_%s_" % id):
			return fs.substr(("bandend_%s_" % id).length())
	return ""


func beaten(id: String) -> bool:
	return w.flags.has("ninthbeaten_" + id)


## Where a band stands today: on a ring round its shore's bowl, moving on every so many days; INF with no bowl.
func camp(id: String) -> Vector3:
	var b: Dictionary = BANDS[id]
	var bp = w.bowl_pos(str(b.land)) if w.has_method("bowl_pos") else null
	if bp == null:
		return Vector3.INF
	var step := int(w.day) / int(b.every)
	var th := float(posmod(hash([id, step]), 628)) / 100.0
	var c := Vector2((bp as Vector3).x, (bp as Vector3).z) + Vector2(sin(th), cos(th)) * RING
	return w.gpos(c)


## Out on the shore: not beaten, not ended, not fighting.
func standing(id: String) -> bool:
	return not beaten(id) and ended(id) == "" and not w.flags.has("ninthfight_" + id)


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null:
		return
	var pp: Vector3 = w.player.global_position
	for id in BANDS:
		var c := camp(id)
		if c == Vector3.INF:
			continue
		var d := c.distance_to(pp)
		if d > SHOW or not standing(id):
			_free(id)
		else:
			_draw(id, c)
		if standing(id) and d < CHARGE:
			if id == "ottilies_riders" and w.inv.count("arslan_kit") > 0:
				kit_shown()
			elif not w.flags.has("ninthfight_" + id):
				w.shared("_w_flag", ["ninthfight_" + id])
				if not w.flags.has("bandmet_" + id):
					w.shared("_w_flag", ["bandmet_" + id])
				_tell(SAY_RISE[id])
		# Beaten: what was on them, to the one who stands by
		if beaten(id) and not w.flags.has("ninthgot_" + id) and d < 80.0:
			took(id)


## The pilgrim takes what the beaten band carried: the letter asks what is to be done with it.
func took(id: String) -> void:
	w.shared("_w_flag", ["ninthgot_" + id])
	var b: Dictionary = BANDS[id]
	w.inv.add(str(b.item), 1)
	_tell(SAY_DOWN[id])
	if id == "bell_followers" and w.get("ui") != null and not w.ui.is_open():
		w.ui.open_meeting({"name": "Hakon's letter", "title": "To Thora, at Hearthholm", "say": SAY_DOWN[id],
			"replies": [[SAY_KEEP, func(): w.ui.close_all()], [SAY_BURN, func(): w.ui.close_all(); burn_letter()]]})


func burn_letter() -> void:
	if w.inv.count("hakon_letter") < 1 or ended("bell_followers") != "":
		return
	w.inv.take("hakon_letter", 1)
	w.shared("_w_flag", ["bandend_bell_followers_burned"])
	_tell(SAY_BURNED)


func kit_shown() -> void:
	w.inv.take("arslan_kit", 1)
	w.shared("_w_flag", ["bandmet_ottilies_riders"])
	w.shared("_w_flag", ["bandend_ottilies_riders_kit"])
	_tell(SAY_KIT)


## The townsfolk's word: Thora, Ennis, Idris, Bair, Ileana.
func word(pid: String) -> Array:
	match pid:
		"thora":
			if w.inv.count("hakon_letter") > 0 and ended("bell_followers") == "":
				return [[SAY_THORA_ASK, func(): return to_thora()]]
		"ennis":
			if w.inv.count("nur_skin") > 0 and ended("dry_hands") == "":
				return [[SAY_ENNIS_ASK, func(): return to_ennis()]]
		"idris":
			if w.inv.count("nur_skin") > 0 and ended("dry_hands") == "":
				return [[SAY_IDRIS_ASK, func(): return to_idris()]]
		"bair":
			if w.flags.has("bandmet_ottilies_riders") and not w.flags.has("ninth_kit") and ended("ottilies_riders") == "" and not beaten("ottilies_riders"):
				return [[SAY_BAIR_ASK, func(): return from_bair()]]
		"ileana":
			if w.inv.count("arslan_saddle") > 0 and ended("ottilies_riders") == "":
				return [[SAY_ILEANA_ASK, func(): return to_ileana()]]
	return []


func to_thora() -> String:
	w.inv.take("hakon_letter", 1)
	w.shared("_w_flag", ["bandend_bell_followers_thora"])
	said.append(SAY_THORA)
	return SAY_THORA


func to_ennis() -> String:
	w.inv.take("nur_skin", 1)
	w.shared("_w_flag", ["bandend_dry_hands_ennis"])
	w.shared("_w_flag", ["bowlfed_sun"])
	said.append(SAY_ENNIS)
	return SAY_ENNIS


func to_idris() -> String:
	w.inv.take("nur_skin", 1)
	w.shared("_w_flag", ["bandend_dry_hands_idris"])
	for k in ["shadewell", "hanging"]:
		if WPlaces.SETTLEMENTS.has(k):
			w.rep[k] = int(w.rep.get(k, 0)) + REACH_REP
	said.append(SAY_IDRIS)
	return SAY_IDRIS


func from_bair() -> String:
	w.shared("_w_flag", ["ninth_kit"])
	w.inv.add("arslan_kit", 1)
	said.append(SAY_BAIR)
	return SAY_BAIR


func to_ileana() -> String:
	w.inv.take("arslan_saddle", 1)
	w.shared("_w_flag", ["bandend_ottilies_riders_saddle"])
	said.append(SAY_ILEANA)
	return SAY_ILEANA


## (host) A band roused rises as the shore's foes in pale dress; all down, it is beaten; let alone, put by.
func host_tick(_dt: float) -> void:
	for id in BANDS:
		if not w.flags.has("ninthfight_" + id) or beaten(id) or ended(id) != "":
			continue
		var at := camp(id)
		if at == Vector3.INF:
			continue
		var foes: Array = _foes.get(id, [])
		if foes.is_empty():
			var rr := RandomNumberGenerator.new()
			rr.seed = hash([int(w.world_seed), id, int(w.day)])
			for k in WHearthless.roster(rr, int(BANDS[id].n), WHearthless.early(w)):
				var e = w._spawn_near(k, at, 4.0, 12.0, true)
				if e == null:
					continue
				e.set_meta("raid", true)
				if e.has_method("seek"):
					e.seek(at, 50.0)
				foes.append(e)
			_foes[id] = foes
			if not foes.is_empty():
				w.shared("_w_band_dress", [foes.map(func(f): return int(f.net_id)), PALE, "coat"])
			continue
		var up := foes.filter(func(f): return is_instance_valid(f) and f.is_alive())
		if up.is_empty():
			_foes.erase(id)
			w.shared("_w_flag", ["ninthbeaten_" + id])
			continue
		if not w.targets().any(func(t): return is_instance_valid(t) and (t as Node3D).global_position.distance_to(at) < GIVE_UP):
			for f in up:
				f.die(false)
			_foes.erase(id)
			w.flags.erase("ninthfight_" + id)


# ------------------------------------------------------------------ drawing

func _draw(id: String, c: Vector3) -> void:
	if not _nodes.has(id) or not is_instance_valid(_nodes[id].root):
		_build(id)
	var figs: Array = _nodes[id].figs
	for i in figs.size():
		var f: Figure = figs[i]
		var th := TAU * float(i) / figs.size()
		var p := c + Vector3(sin(th), 0, cos(th)) * 2.6
		p.y = w.terrain.height_at(p.x, p.z)
		f.global_position = p
		f.rotation.y = th
		f.stride = 0.0


func _build(id: String) -> void:
	_free(id)
	var b: Dictionary = BANDS[id]
	var root := Node3D.new()
	root.name = "Ninth_" + id
	w.add_child(root)
	var figs: Array = []
	var cold := StandardMaterial3D.new()
	cold.albedo_color = Color(0.8, 0.9, 1.0)
	cold.emission_enabled = true
	cold.emission = Color(0.7, 0.85, 1.0)
	cold.emission_energy_multiplier = 2.0
	for i in int(b.n):
		var look := Figure.seeded(hash("ninth:%s:%d" % [id, i]))
		look.coat = 1
		look.dye = 6       # pale
		look.head = 3 if id == "dry_hands" else 1
		var f := Figure.new().setup(look)
		f.arms_forward = false
		root.add_child(f)
		figs.append(f)
		if i == 0:
			var lm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.1
			sm.height = 0.2
			lm.mesh = sm
			lm.material_override = cold
			lm.position = Vector3(0.0, 1.3, 0.22)
			f.add_child(lm)
			var ol := OmniLight3D.new()
			ol.light_color = Color(0.7, 0.85, 1.0)
			ol.light_energy = 0.8
			ol.omni_range = 6.0
			ol.position = Vector3(0, 1.4, 0.3)
			f.add_child(ol)
			var lbl := Label3D.new()
			lbl.text = str(b.name)
			lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.pixel_size = 0.006
			lbl.modulate = PALE
			lbl.position = Vector3(0, 2.3, 0)
			lbl.visibility_range_end = 45.0
			f.add_child(lbl)
	_nodes[id] = {"root": root, "figs": figs}


func _free(id: String) -> void:
	if _nodes.has(id) and is_instance_valid(_nodes[id].root):
		(_nodes[id].root as Node3D).queue_free()
	_nodes.erase(id)


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)
