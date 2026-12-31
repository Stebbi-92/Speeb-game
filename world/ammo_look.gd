class_name AmmoLook
extends RefCounted
## Rounds, spent cases and shotgun shells drawn in code, each gun's own: the cases a gun throws out as it fires,
## and the piles of spilled rounds found in the waste. Each piece is turned on a lathe to the calibre's true
## measures (a case's body, shoulder and neck, its rim and primer; a bullet's ogive), in drawn brass, copper,
## lead and lacquered steel, and the shotgun's paper-red hull on its brass head.

## The pieces for each calibre: [bullet, case]. A shotgun shell's "bullet" is its crimped top.
const CAL := {
	"9x19": ["9x19_bullet", "9x19_case"], "454": ["454_bullet", "454_case"], "556": ["556_bullet", "556_case"],
	"762x51": ["762x51_bullet", "762x51_case"], "762x54r": ["762x54r_bullet", "762x54r_case"], "shell": ["shell_crimp", "shell_case"],
}
const SPENT_SHELL := "shell_spent"
## What each gun fires
const GUN_CAL := {"pistol": "9x19", "smg": "9x19", "pistol9": "9x19", "revolver": "454", "machine_gun": "556", "lmg": "762x51", "minigun": "762x51",
	"sniper": "762x54r", "shotgun": "shell", "autoshotgun": "shell", "carbine": "762x51", "hand_cannon": "shell"}
## The calibres a heap of each kind of ammunition shows
const ITEM_CAL := {"shells": ["shell"], "rounds": ["9x19", "454"], "rifle": ["556", "762x51", "762x54r"], "belt": ["762x51"]}

## A bullet: [diameter, length out of the case, nose (0 round, 1 flat lead, 2 pointed), copper?]
const BULLETS := {
	"9x19_bullet": [0.009, 0.0111, 0, true], "454_bullet": [0.0115, 0.0069, 1, false], "556_bullet": [0.0057, 0.0123, 2, true],
	"762x51_bullet": [0.0078, 0.0178, 2, true], "762x54r_bullet": [0.0078, 0.0211, 2, true],
}
## A case: [length, body diameter at the head, at the shoulder, neck diameter, shoulder from the head (0: straight), rim
## diameter (over the body: rimmed), steel?]
const CASES := {
	"9x19_case": [0.0179, 0.0099, 0.0096, 0.0096, 0.0, 0.0099, false], "454_case": [0.0362, 0.012, 0.012, 0.012, 0.0, 0.013, false],
	"556_case": [0.0458, 0.0096, 0.0091, 0.0064, 0.0362, 0.0096, false], "762x51_case": [0.053, 0.0119, 0.0115, 0.0087, 0.0396, 0.0119, false],
	"762x54r_case": [0.0557, 0.0124, 0.0115, 0.0085, 0.0418, 0.0144, true],
}

static var _meshes := {}   # piece -> mesh, standing up, its middle at the origin


## Lets the drawn pieces go (on quit).
static func release() -> void:
	_meshes.clear()


static func _mesh(name: String) -> ArrayMesh:
	if _meshes.has(name):
		return _meshes[name]
	var b := WProps.Builder.new()
	var brass := WProps.plain(Color(0.84, 0.66, 0.34), 0.35, 0.75)
	var dark_brass := WProps.plain(Color(0.6, 0.44, 0.22), 0.5, 1.0)
	if BULLETS.has(name):
		var sp: Array = BULLETS[name]
		var r: float = float(sp[0]) * 0.5
		var L: float = sp[1]
		var m := WProps.plain(Color(0.72, 0.42, 0.26), 0.3, 1.0) if sp[3] else WProps.plain(Color(0.42, 0.42, 0.44), 0.55, 0.6)
		var prof: Array = [Vector2(r, 0.0), Vector2(r, L * 0.3)]
		match int(sp[2]):
			0:
				for k in 6:
					var a := PI * 0.5 * float(k + 1) / 6.0
					prof.append(Vector2(r * cos(a), L * 0.3 + L * 0.7 * sin(a)))
			1:
				prof.append_array([Vector2(r * 0.92, L * 0.75), Vector2(r * 0.7, L), Vector2(0.0, L)])
			_:
				for k in 6:
					var t := float(k + 1) / 6.0
					prof.append(Vector2(r * sqrt(maxf(1.0 - t, 0.0)) * (1.0 - t * 0.15), L * 0.3 + L * 0.7 * t))
		b.lathe(m, Transform3D(Basis.IDENTITY, Vector3(0, -L * 0.5, 0)), prof, 10, 1.0, 1.0, true)
	elif CASES.has(name):
		var c: Array = CASES[name]
		var L: float = c[0]
		var r0: float = float(c[1]) * 0.5
		var r1: float = float(c[2]) * 0.5
		var rn: float = float(c[3]) * 0.5
		var sh: float = c[4]
		var rim: float = float(c[5]) * 0.5
		var m := WProps.plain(Color(0.36, 0.38, 0.3), 0.55, 0.7) if c[6] else brass   # lacquered steel, or brass
		var prof: Array = [Vector2(rim * 0.98, 0.0), Vector2(rim, 0.0005), Vector2(rim, 0.0012), Vector2(r0 * 0.85, 0.0016), Vector2(r0 * 0.85, 0.0025), Vector2(r0, 0.0032)]
		if sh > 0.0:
			prof.append_array([Vector2(r1, sh), Vector2(rn, sh + (r1 - rn) * 1.3), Vector2(rn, L)])
		else:
			prof.append(Vector2(r1, L))
		prof.append(Vector2(rn * 0.85, L))
		b.lathe(m, Transform3D(Basis.IDENTITY, Vector3(0, -L * 0.5, 0)), prof, 12, 1.0, 1.0, true)
		# the primer, a duller disc in the head
		b.lathe(dark_brass, Transform3D(Basis.IDENTITY, Vector3(0, -L * 0.5 - 0.0002, 0)), [Vector2(r0 * 0.42, 0.0), Vector2(0.0, 0.0)], 10)
	else:
		# The shotgun shell: a brass head with its rim, a red hull, crimped shut in a star (or, spent, open)
		var spent := name == SPENT_SHELL
		var L := 0.0748 if spent else 0.0686
		var r := 0.0103
		var hull := WProps.plain(Color(0.62, 0.16, 0.12), 0.55)
		var y0 := -L * 0.5
		if name == "shell_crimp":
			b.lathe(hull, Transform3D.IDENTITY, [Vector2(r * 0.98, 0.0), Vector2(r * 0.6, 0.0012), Vector2(0.0, 0.0018)], 12, 1.0, 1.0, true)
		else:
			b.lathe(brass, Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), [Vector2(r * 1.13, 0.0), Vector2(r * 1.13, 0.0014), Vector2(r * 1.02, 0.0016), Vector2(r * 1.02, 0.016), Vector2(r * 0.98, 0.0165)], 14, 1.0, 1.0, true)
			b.lathe(dark_brass, Transform3D(Basis.IDENTITY, Vector3(0, y0 - 0.0002, 0)), [Vector2(r * 0.28, 0.0), Vector2(0.0, 0.0)], 10)
			var top := L if spent else L - 0.004
			b.lathe(hull, Transform3D(Basis.IDENTITY, Vector3(0, y0, 0)), [Vector2(r * 0.99, 0.0165), Vector2(r, 0.017), Vector2(r, top)] + ([Vector2(r * 0.93, top), Vector2(r * 0.93, 0.018)] if spent else [Vector2(r * 0.94, L - 0.001), Vector2(r * 0.35, L - 0.0025), Vector2(0.0, L - 0.003)]), 14, 1.0, 1.0)
			if not spent:
				for k in 6:   # the crimp's folds
					var a := float(k) / 6.0 * TAU
					b.beam(WProps.plain(Color(0.45, 0.1, 0.08), 0.6), Vector3(cos(a) * r * 0.3, y0 + L - 0.0026, sin(a) * r * 0.3), Vector3(cos(a) * r * 0.9, y0 + L - 0.0012, sin(a) * r * 0.9), 0.0007, 0.0006, Vector3.UP, 0.0)
	var am := b.commit()
	_meshes[name] = am
	return am


## One piece as a node of its own (a holder with its mesh), or null if there is no such piece.
static func make(name: String) -> Node3D:
	if not (BULLETS.has(name) or CASES.has(name) or name in ["shell_crimp", "shell_case", SPENT_SHELL]):
		return null
	var h := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(mi)
	return h


## The spent case a gun throws out, or "" if it throws none.
static func spent_of(gun: String) -> String:
	var c: String = GUN_CAL.get(ArmsDB.look(gun), "")
	if c == "":
		return ""
	return SPENT_SHELL if c == "shell" else CAL[c][1]


## A whole round of a calibre: case and bullet together.
static func round_of(cal: String) -> Node3D:
	var c: Array = CAL[cal]
	var h := make(c[1])
	if h == null:
		return null
	if cal == "shell":
		return h   # (its crimp is drawn on it)
	var b := make(c[0])
	if b != null:
		# The bullet sits in the case's mouth
		var case_h := _height(c[1])
		var b_h := _height(c[0])
		b.position.y = case_h * 0.5 + b_h * 0.5 - b_h * 0.25
		h.add_child(b)
	return h


static func _height(name: String) -> float:
	return _mesh(name).get_aabb().size.y


## A heap of rounds of one kind of ammunition, spilled on the ground: some standing, most lying.
static func pile(item: String, r: RandomNumberGenerator, count := 22) -> Node3D:
	var root := Node3D.new()
	var cals: Array = ITEM_CAL.get(item, ["556"])
	for i in count:
		var cal: String = cals[r.randi() % cals.size()]
		var rd := round_of(cal)
		if rd == null:
			break
		var ang := r.randf() * TAU
		var dist := sqrt(r.randf()) * 0.32
		var lying := r.randf() < 0.75
		var h := 0.03 if cal != "shell" else 0.05
		rd.position = Vector3(cos(ang) * dist, h * 0.5 if lying else h, sin(ang) * dist)
		if lying:
			rd.rotation = Vector3(PI * 0.5, r.randf() * TAU, 0)
			rd.rotate_y(r.randf() * TAU)
		else:
			rd.rotation.y = r.randf() * TAU
		root.add_child(rd)
	return root
