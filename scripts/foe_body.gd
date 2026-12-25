class_name FoeBody
extends Node3D
## A body for the foes that are not lesser forms: the Unlit (drawn in code: SculptFolk), the Hollowed,
## the Salt-Bones, the Lost Vigil and the Gravewarden. Each is a CC0 Kenney character with a skin of
## the waste (see tools/retexture.py), and it moves by the character's own animations.

const DIR := "res://assets/models/foes/"
## kind: [model, skin, scale, extra]
const LOOKS := {
	"unlit_gun": ["character-a.glb", "unlit_rust.png", 0.68, "rifle"],
	"unlit_blade": ["character-a.glb", "unlit_ochre.png", 0.7, "sword"],
	"unlit_brute": ["character-a.glb", "unlit_bone.png", 0.86, "maul"],
	"hollow": ["character-zombie.glb", "hollow.png", 3.3, ""],
	"saltbone": ["character-skeleton.glb", "saltbone.png", 3.2, ""],
	"vigil": ["character-ghost.glb", "vigil.png", 3.0, "glow"],
	"warden": ["character-keeper.glb", "warden.png", 3.1, ""],
	"unlit_mark": ["character-a.glb", "unlit_slate.png", 0.68, "rifle"],
	"unlit_flame": ["character-a.glb", "unlit_flame.png", 0.7, "sword"],
	"deacon": ["character-vampire.glb", "deacon.png", 3.2, ""],
	"drowned": ["character-zombie.glb", "tar.png", 3.3, ""],
	"colossus": ["character-zombie.glb", "colossus.png", 5.4, ""],
	"wisp": ["character-ghost.glb", "ember.png", 2.6, "glow"],
	"knight": ["character-keeper.glb", "knight.png", 3.3, "own"],   ## the knight keeps the flamberge it was made with
	"saltrifle": ["character-skeleton.glb", "saltrifle.png", 3.2, "rifle"],
	"stranger": ["character-a.glb", "unlit_slate.png", 0.68, "rifle"],
}

## Real bodies in place of the Kenney figures (CC-BY 4.0, see CREDITS.md), by the figure they replace:
## [file, height in metres at the figure's base scale, that base scale, clips {way: clip}, head bone,
##  hand bone, chest bone, turn, and (for a body whose bones cannot be measured before it stands) its bounds]. Each kind keeps its own skin's colour as a tint, and its own size.
const MODELS := {
	"character-zombie.glb": ["folk/zombie_mud.glb", 1.85, 3.3, {"idle": "idle01", "walk": "walk01", "sprint": "run", "attack-melee-right": "attack01",
		"holding-both": "caution", "die": "death"}, "head_014_16", "hand_R_010_39", "chest_017_14", 0.0],
	"character-keeper.glb": ["folk/knight.glb", 2.0, 3.1, {"idle": "ReadyUp", "walk": "Walk", "sprint": "Walk"}, "Head_M_04", "Wrist_R_015", "Chest_M_03", 0.0],
	"character-vampire.glb": ["folk/lich_guigodead.glb", 2.0, 3.2, {"idle": "Lich_Esqueleto|Lich_Parado_Voando", "walk": "Lich_Esqueleto|Lich_Parado_Voando",
		"sprint": "Lich_Esqueleto|Lich_Parado_Voando", "attack-melee-right": "Lich_Esqueleto|Lich_Ataque_Perto",
		"holding-both-shoot": "Lich_Esqueleto|Lich_Ataque_Distancia"}, "Cabeca_05", "Mao.R_022", "Peito_03", 0.0,
		# its floor is where its robe's hem hangs as it hovers (its staff's foot reaches lower, into the ground)
		AABB(Vector3(-57.3, 20.3, -57.7), Vector3(106.5, 251.1, 114.3))],
	"character-ghost.glb": ["folk/ghost.glb", 1.9, 3.0, {}, "", "", "", 0.0],
	"character-skeleton.glb": ["folk/skelet_warrior.glb", 1.8, 3.2, {"idle": "rig|Idel", "walk": "rig|Walck", "sprint": "rig|Run",
		"attack-melee-right": "rig|Attack_1", "die": "rig|Dead"}, "head_0111", "DEF-hand.R_0245", "chest_019", 0.0,
		AABB(Vector3(-0.26, 0.0, -0.3), Vector3(0.52, 1.65, 0.72))],
}
## Kin with a body of their own in place of their kind's: [file, height, base scale, clips, head bone, hand bone,
## chest bone, turn, bounds or null, moves library (clips baked onto a model that came with none), and (for a rig
## whose hand bone lies another way) the turn of what it holds; that is then held level, the way the body faces;
## and what it holds sized by so much, where the old figure's arm made it too big].
const VARIANT_MODELS := {
	# "Dune Dweller Rig" by DM-913: the Tunnel Unlit, wrapped and hooded. Its walk, run and stance are
	# Nerd Survivor's, baked onto its bones (tools/bake_dweller_moves.gd)
	"tunnel_unlit": ["dweller/dune_dweller_rig.glb", 1.95, 0.68, {"idle": "moves/Idle", "walk": "moves/Walk", "sprint": "moves/Run",
		"holding-both": "moves/Aim", "holding-both-shoot": "moves/Aim"}, "Head_87", "Hand.R_142", "Torso_148", 0.0, null,
		"res://assets/models/foes/dweller/dweller_moves.res", PI],
	# "Man In Coat" by Saitam: the man in the coat. His walk, stance and aim are Nerd Survivor's, baked onto
	# his bones (tools/bake_stranger_moves.gd); the clip he came with is not used
	"stranger": ["stranger/man_in_coat.glb", 1.85, 0.68, {"idle": "moves/Idle", "walk": "moves/Walk", "sprint": "moves/Run",
		"holding-both": "moves/Aim", "holding-both-shoot": "moves/Aim"}, "mixamorig_Head_06", "mixamorig_RightHand_035", "mixamorig_Spine2_04", 0.0, null,
		"res://assets/models/foes/stranger/stranger_moves.res", PI],
	# The Salt Rifleman: the skeleton warrior (as the saltbone), its rifle raised to the shoulder and held at the
	# ready by Nerd Survivor's aim and rifle stance baked onto its bones (tools/make_saltrifle_moves.sh); it walks
	# and runs by its own clips, the rifle carried level, a metre long and not near two. (The saltbone keeps its
	# sword's clips.)
	"saltrifle": ["folk/skelet_warrior.glb", 1.8, 3.2, {"idle": "moves/Idle", "walk": "rig|Walck", "sprint": "rig|Run",
		"attack-melee-right": "rig|Attack_1", "die": "rig|Dead", "holding-both": "moves/Aim", "holding-both-shoot": "moves/Aim"},
		"head_0111", "DEF-hand.R_0245", "chest_019", 0.0, AABB(Vector3(-0.26, 0.0, -0.3), Vector3(0.52, 1.65, 0.72)),
		"res://assets/models/foes/folk/skelet_rifle_moves.res", PI, 0.6],
}
const DROP := ["holster", "hand_knife", "Flamberge"]   ## parts left off: a stray holster, and blades our own arms replace
static var _bounds := {}
static var _kept := {}


## A foe's model, skin or moves, loaded once and kept for the session. load() alone let a kind's model go
## when its last foe went, so every new band of that kind read it from disk again (100-240 ms a spawn).
static func kept(path: String) -> Resource:
	var r = _kept.get(path)
	if r == null:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			r = ResourceLoader.load_threaded_get(path)   # read ahead (prefetch_all)
		if r == null:
			r = load(path)
		_kept[path] = r
	return r


## Starts reading every wandering foe's model, skin and moves on background threads (not the great ones'),
## so the first of a kind met costs no load on the frame it appears (50-475 ms each before).
static func prefetch_all() -> void:
	var paths := {}
	for k in LOOKS:
		paths[DIR + str(LOOKS[k][0])] = true
		paths[DIR + "skins/" + str(LOOKS[k][1])] = true
	for t in [MODELS, VARIANT_MODELS]:
		for k in t:
			paths[DIR + str(t[k][0])] = true
			if t[k].size() > 9 and t[k][9] != null:
				paths[str(t[k][9])] = true
	for k in LesserSpeeb.SCANS:
		if LesserSpeeb.BOSSES.has(k):
			continue
		var sc: Array = LesserSpeeb.SCANS[k]
		paths[str(sc[0])] = true
		if sc.size() > 5 and (sc[5] as Dictionary).has("moves"):
			paths[str(sc[5].moves)] = true
	paths[LesserSpeeb.PANTHER] = true
	for p in paths:
		if not _kept.has(p) and ResourceLoader.exists(p) and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(p)
static var _tints := {}
static var _units := {}


## How big a unit is on a Kenney figure's arm (or torso), against the figure as a whole: what its arms were made for.
static func _kenney_unit(file: String, part: String) -> float:
	var key := file + "/" + part
	if _units.has(key):
		return _units[key]
	var m: Node3D = (kept(DIR + file) as PackedScene).instantiate()
	var n: Node = m.find_child(part, true, false)
	if part == "torso" and m.find_child("head", true, false):
		n = m.find_child("head", true, false).get_parent()
	var k := 1.0
	while n and n != m:
		k *= (n as Node3D).scale.x
		n = n.get_parent()
	m.free()
	_units[key] = k
	return k

var clips := {}           ## the game's ways of moving, as this body's own clips
var metric := 1.0         ## metres to a unit of the hand's and chest's own space
var _float := false       ## a ghost with no bones: it drifts and sways instead
var _t := 0.0
var _fit: Array = []      ## [node, wanted size in the body's units, place in those units]: set once the body stands in the world
var anim: AnimationPlayer
var skel: Skeleton3D      ## its bones (a real body's), for how far its steps carry it
var hand: Node3D          ## the right arm, where a weapon is held
var level_hold := false   ## what it holds points the way the body faces, gripped at the hand (a rig whose hand bone lies another way)
var head_node: Node3D
var muzzle: Node3D        ## the end of a gunman's rifle
var _plate: Node3D        ## iron strapped to the chest, until it breaks
var _now := ""
var _once := 0.0          ## a one-off animation (a swing, a shot) still playing
## The body's bones are posed every this many frames (its foe sets it by how near the fight is: see
## LesserSpeeb._think_every). Far off, a pose every second or third frame looks the same and costs a third.
var anim_every := 1
var form: SculptForm      ## a body drawn in code (the Unlit), in place of a model: posed by its own gaits
var _act_len := 0.0       ## how long its one-off (a swing, a shot) runs, for the form's strike
## The kinds drawn in code, and their forms (scripts/sculpt_folk.gd); kin with a model of their own keep it
const FORMS := {"unlit_gun": "ugun", "unlit_blade": "ublade", "unlit_brute": "ubrute", "unlit_mark": "umark", "unlit_flame": "uflame"}
var _anim_dt := 0.0
var _anim_n := 0


static func make(kind: String, variant := "") -> FoeBody:
	if FORMS.has(kind) and not VARIANT_MODELS.has(variant) and SculptForm.ready_for(FORMS[kind]):
		return _make_form(FORMS[kind])
	var look: Array = LOOKS[kind]
	# A kin's own body, or a kind's (the man in the coat has one of his own)
	var own := variant if VARIANT_MODELS.has(variant) else (kind if VARIANT_MODELS.has(kind) else "")
	if own != "" and ResourceLoader.exists(DIR + str(VARIANT_MODELS[own][0])):
		return _make_real(kind, look, VARIANT_MODELS[own])
	if MODELS.has(look[0]) and ResourceLoader.exists(DIR + str(MODELS[look[0]][0])):
		return _make_real(kind, look)
	var b := FoeBody.new()
	var scene: PackedScene = kept(DIR + look[0])
	var m: Node3D = scene.instantiate()
	m.scale = Vector3.ONE * float(look[2])
	b.add_child(m)
	var skin: Texture2D = kept(DIR + "skins/" + look[1])
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = skin
		mat.roughness = 0.85
		if look[3] == "glow":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(1, 1, 1, 0.72)
			mat.emission_enabled = true
			mat.emission_texture = skin
			mat.emission_energy_multiplier = 0.6
		(mi as MeshInstance3D).material_override = mat
	b.anim = m.find_children("*", "AnimationPlayer", true, false)[0] if not m.find_children("*", "AnimationPlayer", true, false).is_empty() else null
	b.hand = m.find_child("arm-right", true, false)
	b.head_node = m.find_child("head", true, false)
	match look[3]:
		"rifle":
			b._rifle()
		"sword":
			b._blade(0.95, Color(0.62, 0.6, 0.58))
		"maul":
			b._maul()
	if b.anim:
		for a in ["walk", "sprint", "idle"]:
			if b.anim.has_animation(a):
				b.anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	b.play("idle")
	return b


## A body drawn in code: the form stands at the body's feet; the head box (for shots) and the muzzle ride its
## bones. Its play and act set the form's pace, aim and strike, and it is posed in _process.
static func _make_form(k: String) -> FoeBody:
	var b := FoeBody.new()
	var f := SculptForm.new()
	b.add_child(f)
	f.setup(k, 1.0)
	b.form = f
	b.skel = f.skel
	var hb := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.26
	hb.mesh = box
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(1, 1, 1, 0)
	hb.material_override = clear
	hb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ha := BoneAttachment3D.new()
	ha.bone_name = "head"
	f.skel.add_child(ha)
	ha.add_child(hb)
	hb.position = Vector3(0, 0.0, 0.03)
	b.head_node = hb
	var d: Dictionary = SculptForm.data(k)
	if d.weapon == "flame":
		# the firebrand's blade burns along its length
		var fa := BoneAttachment3D.new()
		fa.bone_name = "gun"
		f.skel.add_child(fa)
		var fire := CPUParticles3D.new()
		fire.amount = 28
		fire.lifetime = 0.45
		fire.local_coords = false
		fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fire.emission_box_extents = Vector3(0.02, 0.01, 0.36)
		fire.position = Vector3(0, 0.02, 0.48)
		fire.direction = Vector3(0, 1, 0)
		fire.spread = 15.0
		fire.gravity = Vector3(0, 1.6, 0)
		fire.initial_velocity_min = 0.1
		fire.initial_velocity_max = 0.35
		fire.scale_amount_min = 0.5
		fire.scale_amount_max = 1.0
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.6))
		sc.add_point(Vector2(0.3, 1.0))
		sc.add_point(Vector2(1, 0.0))
		fire.scale_amount_curve = sc
		var gr := Gradient.new()
		gr.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
		gr.set_color(1, Color(0.9, 0.25, 0.05, 0.0))
		fire.color_ramp = gr
		var qm := QuadMesh.new()
		qm.size = Vector2(0.07, 0.1)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.vertex_color_use_as_albedo = true
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		qm.material = fm
		fire.mesh = qm
		fire.visibility_range_end = 40.0
		fa.add_child(fire)
	if d.muzzle != Vector3.ZERO:
		var ga := BoneAttachment3D.new()
		ga.bone_name = "gun"
		f.skel.add_child(ga)
		b.muzzle = Node3D.new()
		ga.add_child(b.muzzle)
		b.muzzle.position = d.muzzle
	return b


## The colour a Kenney skin was painted, to tint the real body the same way.
static func _skin_tint(file: String) -> Color:
	if _tints.has(file):
		return _tints[file]
	var c := Color(1, 1, 1)
	var tex: Texture2D = kept(DIR + "skins/" + file)
	if tex:
		var img := tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img.resize(8, 8)
			var sum := Color(0, 0, 0)
			for y in 8:
				for x in 8:
					sum += img.get_pixel(x, y)
			c = sum / 64.0
	_tints[file] = c
	return c


static func _make_real(kind: String, look: Array, own: Array = []) -> FoeBody:
	var b := FoeBody.new()
	var spec: Array = MODELS[look[0]] if own.is_empty() else own
	var path := DIR + str(spec[0])
	var m: Node3D = (kept(path) as PackedScene).instantiate()
	if spec.size() > 9 and spec[9] != null and ResourceLoader.exists(str(spec[9])):
		var aps0 := m.find_children("*", "AnimationPlayer", true, false)
		var ap0: AnimationPlayer = aps0[0] if not aps0.is_empty() else null
		if ap0 == null:
			ap0 = AnimationPlayer.new()
			ap0.name = "Moves"
			m.add_child(ap0)
		ap0.add_animation_library("moves", kept(str(spec[9])))
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		for d in DROP + (["Weapons"] if look[3] != "" else []):   # a body's own sword and shield give way to what it is given
			if look[3] == "own" and d == "Flamberge":
				continue
			if mm.mesh and d in mm.mesh.resource_name:
				mm.get_parent().remove_child(mm)
				mm.free()
				break
	if not _bounds.has(path):
		# Measured without what it holds, so a raised blade does not shrink the body
		var held: Array = []
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh and "Flamberge" in (mi as MeshInstance3D).mesh.resource_name:
				held.append([mi, mi.get_parent()])
				mi.get_parent().remove_child(mi)
		_bounds[path] = spec[8] if spec.size() > 8 and spec[8] != null else LesserSpeeb._skinned_bounds(m)
		for h in held:
			(h[1] as Node).add_child(h[0])
	var bb: AABB = _bounds[path]
	# As tall as the figure it replaces stood, so each kind keeps its size and its reach
	var kp := DIR + str(look[0])
	if not _bounds.has(kp):
		var km: Node3D = (kept(kp) as PackedScene).instantiate()
		_bounds[kp] = LesserSpeeb._skinned_bounds(km)
		km.free()
	var tall := (_bounds[kp] as AABB).size.y * float(look[2])
	if tall <= 0.01:
		tall = float(spec[1]) * float(look[2]) / float(spec[2])
	var k := tall / maxf(bb.size.y, 0.001)
	# The old figures were broad and boxy; what they carried and wore is narrowed to the new body's girth
	var girth := clampf(bb.size.x * k / maxf((_bounds[kp] as AABB).size.x * float(look[2]), 0.001), 0.2, 1.0)
	var c := bb.get_center()
	var turn := Basis(Vector3.UP, float(spec[7]))
	m.transform = Transform3D(turn.scaled(Vector3.ONE * k), turn * Vector3(-c.x * k, -bb.position.y * k, -c.z * k))
	b.add_child(m)
	b.metric = k
	# Bounds as the body truly stands (with room to swing), for culling and for aim, not as the file stored them
	var w := bb.size.y * 0.15
	var room := AABB(bb.position - Vector3(w, 0, w), bb.size + Vector3(w * 2, bb.size.y * 0.04, w * 2))
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).custom_aabb = WTrees._chain(mi, m).affine_inverse() * room
	var tint := _skin_tint(look[1])
	var glow: bool = look[3] == "glow"
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for si in (mm.mesh.get_surface_count() if mm.mesh else 0):
			var sm := mm.mesh.surface_get_material(si)
			var t: StandardMaterial3D = (sm as StandardMaterial3D).duplicate() if sm is StandardMaterial3D else StandardMaterial3D.new()
			# Its skin's colour over the model's own, half and half, so each kind still reads as itself
			t.albedo_color = t.albedo_color * Color(1, 1, 1).lerp(tint.lightened(0.15), 0.6)
			if glow:
				t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				t.albedo_color = Color(tint.lightened(0.3), 0.7)
				t.emission_enabled = true
				t.emission = tint
				t.emission_energy_multiplier = 0.8
				t.cull_mode = BaseMaterial3D.CULL_DISABLED
			mm.set_surface_override_material(si, t)
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	b.anim = aps[0] if not aps.is_empty() else null
	b.clips = spec[3]
	b._float = b.anim == null
	if b.anim:
		for a in b.clips:
			var cn: String = b.clips[a]
			if cn != "" and b.anim.has_animation(cn):
				_trim_lead(b.anim.get_animation(cn))
		for a in ["idle", "walk", "sprint"]:
			var cn: String = b.clips.get(a, "")
			if cn != "" and b.anim.has_animation(cn):
				b.anim.get_animation(cn).loop_mode = Animation.LOOP_LINEAR
	var sks := m.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = sks[0] if not sks.is_empty() else null
	b.skel = sk
	# Where shots find the head: a small unseen box on the head bone (or where a head would be)
	var hb := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * clampf(tall * 0.12, 0.25, 0.5)
	hb.mesh = box
	# Unseen, yet still there to carry what is worn on the head
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.albedo_color = Color(1, 1, 1, 0)
	hb.material_override = clear
	hb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head_at := _bone_node(sk, str(spec[4]))
	if head_at:
		head_at.add_child(hb)
		b._fit.append([hb, 1.0, Vector3(0, 0.08, 0)])
	else:
		b.add_child(hb)
		hb.position = Vector3(0, tall * 0.9, 0)
	b.head_node = hb
	# A hand to hold a weapon: arranged as the Kenney arm held it (down along the arm), in metres
	var hand_at := _bone_node(sk, str(spec[5]))
	if hand_at:
		var grip := Node3D.new()
		grip.rotation.x = float(spec[10]) if spec.size() > 10 else PI   # the hand's bone runs toward the fingers; the old arm hung the other way
		hand_at.add_child(grip)
		# (sized as the old figure's arm would hold it, or by the entry's own measure where that came out too big)
		b._fit.append([grip, float(look[2]) * girth * _kenney_unit(look[0], "arm-right") * (float(spec[11]) if spec.size() > 11 else 1.0), Vector3(0, -0.8, 0)])
		b.level_hold = spec.size() > 10
		b.hand = grip
	var chest_at := _bone_node(sk, str(spec[6]))
	if chest_at:
		var torso := Node3D.new()
		chest_at.add_child(torso)
		b._fit.append([torso, float(look[2]) * girth * _kenney_unit(look[0], "torso"), Vector3(0, -1.3, 0)])
		b.set_meta("torso", torso)
	match look[3]:
		"rifle":
			b._rifle()
		"sword":
			b._blade(0.95, Color(0.62, 0.6, 0.58))
		"maul":
			b._maul()
	b.play("idle")
	return b


## How high the body reaches above its feet, in its own space: the top of every part it shows.
func top() -> float:
	if form:
		return float(form._d.get("tall", 1.8)) * form.scale.y
	var y := 0.0
	for g in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi == head_node or not gi.visible or gi is Label3D or gi is GPUParticles3D or gi is CPUParticles3D:
			continue
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh and "Flamberge" in (gi as MeshInstance3D).mesh.resource_name:
			continue   # a raised blade is not the top of the body
		# Skinned parts carry their true, posed bounds; the file's own are those of the bind pose
		var bb := gi.custom_aabb if gi.custom_aabb.size != Vector3.ZERO else gi.get_aabb()
		if bb.size == Vector3.ZERO:
			continue
		var tr := WTrees._chain(gi, self)
		for i in 8:
			y = maxf(y, (tr * bb.get_endpoint(i)).y)
	return y


func _fit_now() -> void:
	var mine := global_basis.get_scale().x
	for f in _fit:
		var n: Node3D = f[0]
		var up := (n.get_parent() as Node3D).global_basis.get_scale().x
		var k := float(f[1]) * mine / maxf(up, 0.00001)
		n.scale = Vector3.ONE * k
		n.position = (f[2] as Vector3) * k
	_fit.clear()


static func _bone_node(sk: Skeleton3D, bone: String) -> Node3D:
	if sk == null or bone == "" or sk.find_bone(bone) < 0:
		return null
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	sk.add_child(at)
	return at


## Ears of bone on the hood, so the mask reads from afar: the Unlit mock the cat they put out.
func _ears(_s: float) -> void:
	if head_node == null:
		return
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.88, 0.85, 0.78)
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.16
		c.height = 0.34
		c.radial_segments = 4
		e.mesh = c
		e.material_override = bone
		e.position = Vector3(side * 0.24, 0.95, 0.0)
		e.rotation.z = -side * 0.25
		if not clips.is_empty():
			# On a real head, in metres: small, and just above the crown
			e.scale = Vector3.ONE * 0.45
			e.position = Vector3(side * 0.1, 0.24, -0.02)
		head_node.add_child(e)


func _rifle() -> void:
	if hand == null:
		return
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.11, 0.1)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.22, 0.12)
	# Laid along the arm, so it points where the arms point: down at rest, ahead when raised
	var g := Node3D.new()
	g.position = Vector3(0, -0.8, -0.12)
	hand.add_child(g)
	for part in [[Vector3(0.1, 1.1, 0.12), Vector3(0, -0.35, 0), dark], [Vector3(0.12, 0.5, 0.2), Vector3(0, 0.3, 0.04), wood], [Vector3(0.05, 0.6, 0.05), Vector3(0, -1.1, -0.03), dark]]:
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = part[0]
		mi.mesh = bx
		mi.position = part[1]
		mi.material_override = part[2]
		g.add_child(mi)
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, -1.45, -0.03)
	g.add_child(muzzle)


func _blade(length: float, c: Color) -> void:
	if hand == null:
		return
	var steel := StandardMaterial3D.new()
	steel.albedo_color = c
	steel.metallic = 0.7
	steel.roughness = 0.35
	var g := Node3D.new()
	g.position = Vector3(0, -0.9, 0.1)
	g.rotation.x = -PI * 0.5
	hand.add_child(g)
	var bl := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.06, length * 1.4, 0.14)
	bl.mesh = bx
	bl.position.y = length * 0.7 + 0.15
	bl.material_override = steel
	g.add_child(bl)
	var guard := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(0.1, 0.06, 0.4)
	guard.mesh = gb
	guard.position.y = 0.12
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.2, 0.16, 0.12)
	guard.material_override = dark
	g.add_child(guard)


func _maul() -> void:
	if hand == null:
		return
	# The scanned sledgehammer the pilgrims carry, grown to a breaker's two-handed maul
	var sl := Arms.scanned("sledgehammer_01", Vector3(0, 90, 0), -0.25, 2.1)
	if sl == null:
		_blade(0.7, Color(0.3, 0.28, 0.26))
		return
	sl.position = Vector3(0, -0.9, 0.1)
	sl.rotation.x = PI * 0.5
	hand.add_child(sl)


## Rough iron plates strapped over the chest (and the shoulders, for a heavy one).
func wear_plate(heavy: bool) -> void:
	if form:
		return   # (a body drawn in code wears what it wears; the plate still turns shots)
	var torso: Node3D = get_meta("torso") if has_meta("torso") else (head_node.get_parent() if head_node else null)
	if has_meta("torso") == false and not clips.is_empty():
		return
	if torso == null:
		return
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.6, 0.55, 0.48)
	iron.metallic = 0.6
	iron.roughness = 0.55
	_plate = Node3D.new()
	torso.add_child(_plate)
	# The plates are no longer drawn: the boxes sat on the new bodies like crates. The plate still turns shots.
	_plate.visible = false
	var bits := [[Vector3(0.72, 0.6, 0.07), Vector3(0, 0.8, 0.34)], [Vector3(0.72, 0.6, 0.07), Vector3(0, 0.8, -0.34)]]
	if heavy:
		bits.append([Vector3(0.36, 0.1, 0.56), Vector3(0.5, 1.24, -0.05)])
		bits.append([Vector3(0.36, 0.1, 0.56), Vector3(-0.5, 1.24, -0.05)])
	for b in bits:
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = b[0]
		mi.mesh = bx
		mi.position = b[1]
		mi.material_override = iron
		_plate.add_child(mi)
	# The bones of the new bodies lie every which way: the plate stands upright with the body,
	# as wide as its chest, centred on the chest bone
	if has_meta("torso"):
		_plate_k = top() * 0.21 / 0.72
		iron.albedo_color = Color(0.3, 0.28, 0.26)
		_stand_plate()


var _plate_k := 0.0   ## the plate's size against the body, when it hangs on a new body's chest bone


## Keeps the plate upright with the body as the chest bone moves under it.
func _stand_plate() -> void:
	if _plate_k <= 0.0 or not is_instance_valid(_plate) or not _plate.is_inside_tree():
		return
	var bone := _plate.get_parent().get_parent() as Node3D
	var gb := global_basis
	_plate.global_basis = gb.orthonormalized().scaled(Vector3.ONE * _plate_k * gb.get_scale().x)
	_plate.global_position = bone.global_position - gb * Vector3(0, 0.95 * _plate_k + 0.1, 0)


## The plate falls away in pieces.
func break_plate() -> void:
	if _plate == null:
		return
	for mi in _plate.get_children():
		var gt: Transform3D = (mi as Node3D).global_transform
		var at := gt.origin
		_plate.remove_child(mi)
		get_tree().current_scene.add_child(mi)
		mi.global_transform = gt
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", at + Vector3(randf_range(-0.6, 0.6), -at.y + at.y - 0.9, randf_range(-0.6, 0.6)), 0.35)
		tw.tween_interval(3.0)
		tw.tween_callback(mi.queue_free)
	_plate.queue_free()
	_plate = null


## Plays a looping way of moving (walk, sprint, idle), unless a one-off is still playing.
func play(a: String, speed := 1.0) -> void:
	if form:
		form.aiming = a == "holding-both"
		return
	if not clips.is_empty():
		a = str(clips.get(a, clips.get("idle", "")))
	if anim == null or _once > 0.0 or not anim.has_animation(a):
		return
	anim.speed_scale = speed
	if _now != a:
		_now = a
		anim.play(a, 0.15)


## Walks, runs or stands by its pace over the ground (metres a second): a walk or run is played as fast as its
## steps carry the body, so its feet do not skate.
func pace_play(pace: float, backward := false) -> void:
	if form:
		form.pace = pace
		form.aiming = false
		return
	_pace_play(pace)
	if backward and _now != str(clips.get("idle", "idle")) and anim:
		anim.speed_scale = -absf(anim.speed_scale)   # stepping back: the walk run backward


func _pace_play(pace: float) -> void:
	if pace <= 0.4 or anim == null:
		play("idle")
		return
	if skel == null:
		play("sprint" if pace > 4.5 else "walk", clampf(pace / 3.0, 0.7, 1.6))
		return
	var wn := str(clips.get("walk", "walk")) if not clips.is_empty() else "walk"
	var rn := str(clips.get("sprint", "sprint")) if not clips.is_empty() else "sprint"
	var ws := Stride.of(skel, anim, wn)
	var rs := Stride.of(skel, anim, rn) if rn != wn else 0.0
	# Its run once the pace is well past what its walk can carry; each played as fast as its steps go
	if rs > 0.05 and (ws < 0.05 or pace > ws * 1.7):
		play("sprint", clampf(pace / rs, 0.5, 2.0))
	elif ws > 0.05:
		play("walk", clampf(pace / ws, 0.4, 2.6))
	else:
		play("sprint" if pace > 4.5 else "walk", clampf(pace / 3.0, 0.7, 1.6))


## A one-off: a swing, a shot, a fall. It plays through before the walking takes up again.
func act(a: String, speed := 1.0) -> void:
	if form:
		# a swing or a grab runs about a second at speed 1; a shot is a quick kick
		var t := {"attack-melee-right": 1.0, "holding-both": 0.9, "holding-both-shoot": 0.35}.get(a, 0.0) as float
		if t <= 0.0:
			return
		_act_len = t / maxf(speed, 0.1)
		_once = _act_len
		if a == "holding-both-shoot":
			form.aiming = true
		return
	if not clips.is_empty():
		a = str(clips.get(a, ""))
	if anim == null or not anim.has_animation(a):
		return
	anim.speed_scale = speed
	_now = a
	anim.play(a, 0.08)
	_once = anim.get_animation(a).length / maxf(speed, 0.1)


func _ready() -> void:
	_own_anim()
	if not _fit.is_empty():
		_fit_now()


## Its animation is stepped here, not by the engine, so a far body may be posed less often (anim_every)
func _own_anim() -> void:
	if anim and anim.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _process(delta: float) -> void:
	_once = maxf(0.0, _once - delta)
	if form:
		form.strike = clampf(1.0 - _once / _act_len, 0.0, 0.999) if _once > 0.0 and _act_len > 0.0 else -1.0
		form.tick(delta)
		return
	if anim:
		_anim_dt += delta
		_anim_n += 1
		if _anim_n >= anim_every:
			var t0 := Time.get_ticks_usec() if WPerf.on else 0
			anim.advance(_anim_dt)
			if WPerf.on:
				WPerf.add("foe.pose", Time.get_ticks_usec() - t0)
			_anim_dt = 0.0
			_anim_n = 0
	if not _fit.is_empty():
		_fit_now()
	if level_hold and hand and hand.get_parent() is Node3D:
		# Held level, pointing where the body faces, its grip at the hand
		var k := hand.global_basis.get_scale().x
		var f := global_basis.z.normalized()
		var bx := global_basis.x.normalized()
		var hb := Basis(bx, -f, bx.cross(-f)).scaled(Vector3.ONE * k)
		hand.global_transform = Transform3D(hb, (hand.get_parent() as Node3D).global_position - hb * Vector3(0, -0.8, -0.12))
	_stand_plate()
	if _float:
		# A ghost without bones drifts: a slow sway and rise
		_t += delta
		var m: Node3D = get_child(0)
		m.rotation.z = sin(_t * 1.3) * 0.06
		m.rotation.x = sin(_t * 0.9) * 0.05


## Some bodies came with every clip on one long timeline: a key at nought, then nothing until the moves
## begin many seconds on (the knight's walk is the last second of 28). Played as it is, the body drifts
## through the empty stretch and seems to float. The empty lead is cut, once, so the clip is its moves alone.
static func _trim_lead(an: Animation) -> void:
	if an.has_meta("trimmed"):
		return
	an.set_meta("trimmed", true)
	var start := INF
	for t in an.get_track_count():
		if an.track_get_key_count(t) > 1:
			start = minf(start, an.track_get_key_time(t, 1))
	if start == INF or start < 1.0 or start > an.length - 0.1:
		return
	for t in an.get_track_count():
		var keep := []
		for k in an.track_get_key_count(t):
			var kt := an.track_get_key_time(t, k)
			if kt >= start - 0.001 or an.track_get_key_count(t) == 1:
				keep.append([maxf(kt - start, 0.0), an.track_get_key_value(t, k), an.track_get_key_transition(t, k)])
		while an.track_get_key_count(t) > 0:
			an.track_remove_key(t, 0)
		for kv in keep:
			an.track_insert_key(t, kv[0], kv[1], kv[2])
	an.length = an.length - start
