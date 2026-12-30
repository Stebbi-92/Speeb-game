class_name WBandLook
extends RefCounted
## How the Sweetwater Mariachi look and move (WRoadshow): their dress over the figure, their instruments, and the
## playing of them, driven by the song itself (WBandSong). A violin's bow changes direction on every note it plays,
## and goes the longer way for a long note; the violins come down while the trumpets have the tune. A trumpet goes up
## to the lips for its part and down to the chest between, a finger pressing on each new note. The vihuela's hand
## crosses the strings on every strum, down and up; the guitarrón's pulls on every note. They sway and nod to the
## beat, and bow when a song is done. On the road the guitars and violins are slung on the back and the trumpets at
## the hip. Everything here is local to one figure; nothing needs the world, so a studio scene can show them alone.

const VOICES := {"ramiro": "vln1", "jacinto": "vln2", "paloma": "tpt1", "chayo": "tpt2", "luz": "vih", "benito": "gtn"}

static var _mats := {}


static func _m(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var k := "%s/%.2f/%.2f" % [c.to_html(), rough, metal]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_mats[k] = m
	return m


static func _box(p: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi


## A cylinder about its own Y; rot turns it.
static func _cyl(p: Node3D, r_top: float, r_bot: float, h: float, at: Vector3, m: Material, rot := Vector3.ZERO, seg := 18) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	p.add_child(mi)
	return mi


static func _ball(p: Node3D, r: float, at: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = m
	mi.position = at
	mi.scale = sc
	p.add_child(mi)
	return mi


## Half a sphere bulging back (-Z) from `at`, this deep for its radius: a guitar's vaulted back.
static func _dome(p: Node3D, r: float, at: Vector3, m: Material, deep: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r
	sm.is_hemisphere = true
	sm.radial_segments = 24
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = m
	mi.position = at
	mi.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(1, deep, 1))
	p.add_child(mi)
	return mi


## A tube between two points (a string, a pipe, a stick).
static func _rod(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var mi := _cyl(p, r, r, a.distance_to(b), (a + b) * 0.5, m, Vector3.ZERO, 8)
	var d := (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, d))
	return mi


## A right-handed basis whose Z runs along `along`, its Y as near `up` as it can be.
static func frame(along: Vector3, up: Vector3) -> Basis:
	var z := along.normalized()
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


# ------------------------------------------------------------------ dress

## A member's look: the town look under a charro's black, bone-white trim, a long coat.
static func look_of(id: String, over: Dictionary) -> Dictionary:
	var look := Figure.townsman(id.hash(), "")
	look.head = 0
	look.coat = 1
	look.dye = 7
	for k in ["pack", "trinket", "held", "apron", "cloak", "mask", "eyes", "neck"]:
		look[k] = 0
	look.trim = 4
	for k in over:
		look[k] = over[k]
	return look


## The Reach's dress over the figure: a broad crowned hat, a turquoise bow at the throat, silver down the legs.
static func dress(fig: Figure) -> void:
	var felt := _m(Color(0.1, 0.085, 0.075), 0.95)
	var silver := _m(Color(0.86, 0.86, 0.84), 0.3, 0.8)
	var turq := _m(Color(0.16, 0.66, 0.66), 0.7)
	var hat := Node3D.new()
	(fig.head_node if fig.head_node else fig).add_child(hat)
	hat.position = Vector3(0, 0.085, -0.01) if fig.head_node else Vector3(0, 1.785, 0)
	_cyl(hat, 0.36, 0.38, 0.018, Vector3.ZERO, felt, Vector3.ZERO, 28)
	_cyl(hat, 0.39, 0.375, 0.045, Vector3(0, 0.02, 0), felt, Vector3.ZERO, 28).scale = Vector3(1, 0.6, 1)   # the rim, turned up
	_cyl(hat, 0.392, 0.392, 0.012, Vector3(0, 0.036, 0), silver, Vector3.ZERO, 28)   # its stitched edge
	_cyl(hat, 0.075, 0.125, 0.22, Vector3(0, 0.12, 0), felt, Vector3.ZERO, 20)
	_ball(hat, 0.075, Vector3(0, 0.23, 0), felt, Vector3(1, 0.45, 1))
	_cyl(hat, 0.13, 0.13, 0.035, Vector3(0, 0.035, 0), silver, Vector3.ZERO, 20)
	# The bow at the throat: two wings and a knot
	for s in [-1.0, 1.0]:
		_box(fig, Vector3(0.07, 0.055, 0.03), Vector3(s * 0.045, 1.5, 0.155), turq, Vector3(0, 0, s * 0.25))
	_box(fig, Vector3(0.03, 0.035, 0.035), Vector3(0, 1.5, 0.165), turq)
	# Silver buttons down the outside of each leg, and a silver buckle
	for side in [-1.0, 1.0]:
		for k in 7:
			_ball(fig, 0.014, Vector3(side * 0.162, 0.2 + k * 0.1, 0.0), silver)


# ------------------------------------------------------------------ instruments
# Each is built in its own frame and placed on the figure each frame (pose). The anchors are where the hands go.

## A violin: strings along +Z from the chin rest (0) to the scroll (0.58), its face up (+Y).
static func violin() -> Node3D:
	var n := Node3D.new()
	var varnish := _m(Color(0.6, 0.27, 0.08), 0.35)
	var ebony := _m(Color(0.05, 0.04, 0.04), 0.4)
	var pale := _m(Color(0.85, 0.75, 0.55), 0.7)
	var string := _m(Color(0.85, 0.85, 0.8), 0.3, 0.6)
	_cyl(n, 0.102, 0.102, 0.045, Vector3(0, 0, 0.085), varnish, Vector3.ZERO, 22)   # the lower bout
	_cyl(n, 0.086, 0.086, 0.045, Vector3(0, 0, 0.265), varnish, Vector3.ZERO, 22)   # the upper bout
	_box(n, Vector3(0.12, 0.045, 0.12), Vector3(0, 0, 0.175), varnish)                       # the waist
	_box(n, Vector3(0.05, 0.012, 0.27), Vector3(0, 0.03, 0.34), ebony)                      # fingerboard
	_box(n, Vector3(0.034, 0.03, 0.12), Vector3(0, 0.005, 0.42), varnish)                    # neck
	_box(n, Vector3(0.03, 0.042, 0.075), Vector3(0, 0.012, 0.515), varnish)                  # peg box
	_ball(n, 0.022, Vector3(0, 0.02, 0.565), varnish, Vector3(0.8, 1, 1))                  # scroll
	for s in [-1.0, 1.0]:
		for k in 2:
			_rod(n, Vector3(s * 0.012, 0.015, 0.495 + k * 0.03), Vector3(s * 0.04, 0.015, 0.495 + k * 0.03), 0.005, ebony)   # pegs
		_box(n, Vector3(0.006, 0.003, 0.055), Vector3(s * 0.036, 0.0235, 0.165), ebony, Vector3(0, s * 0.12, 0))   # f-holes
	_box(n, Vector3(0.038, 0.01, 0.075), Vector3(0, 0.03, 0.06), ebony)                      # tailpiece
	_box(n, Vector3(0.052, 0.026, 0.006), Vector3(0, 0.035, 0.135), pale)                    # bridge
	_box(n, Vector3(0.06, 0.016, 0.05), Vector3(-0.035, 0.03, 0.02), ebony)                  # chin rest
	for k in 4:
		var x := (k - 1.5) * 0.008
		_rod(n, Vector3(x, 0.04, 0.03), Vector3(x, 0.04, 0.49), 0.0012, string)
	return n


## A bow: from the frog in the hand (0) along +X to the tip (0.72).
static func bow() -> Node3D:
	var n := Node3D.new()
	var stick := _m(Color(0.35, 0.16, 0.06), 0.5)
	var hair := _m(Color(0.93, 0.9, 0.82), 0.9)
	var ebony := _m(Color(0.05, 0.04, 0.04), 0.4)
	_rod(n, Vector3(-0.03, 0.0, 0), Vector3(0.72, 0.008, 0), 0.0045, stick)
	_rod(n, Vector3(0.02, -0.022, 0), Vector3(0.71, -0.012, 0), 0.003, hair)
	_box(n, Vector3(0.04, 0.026, 0.014), Vector3(0.015, -0.012, 0), ebony)    # the frog
	_box(n, Vector3(0.012, 0.03, 0.01), Vector3(0.715, -0.004, 0), _m(Color(0.92, 0.9, 0.85), 0.5))   # the tip
	return n


## A trumpet: from the mouthpiece (0, -0.045, 0) forward along +Z to the bell (0.5), the valves on top.
static func trumpet() -> Node3D:
	var n := Node3D.new()
	var brass := _m(Color(0.9, 0.7, 0.3), 0.22, 0.9)
	var dark := _m(Color(0.55, 0.4, 0.15), 0.3, 0.9)
	var pearl := _m(Color(0.95, 0.93, 0.88), 0.4)
	_cyl(n, 0.006, 0.012, 0.045, Vector3(0, -0.045, 0.02), brass, Vector3(PI * 0.5, 0, 0), 10)   # mouthpiece
	_rod(n, Vector3(0, -0.045, 0.04), Vector3(0, -0.045, 0.2), 0.0065, brass)                     # lead pipe
	_rod(n, Vector3(0, 0.0, 0.07), Vector3(0, 0.0, 0.36), 0.008, brass)                           # bell pipe
	_cyl(n, 0.065, 0.012, 0.15, Vector3(0, 0, 0.43), brass, Vector3(PI * 0.5, 0, 0), 22)          # bell
	_cyl(n, 0.068, 0.068, 0.006, Vector3(0, 0, 0.503), dark, Vector3(PI * 0.5, 0, 0), 22)          # its rim
	for k in 3:
		var z := 0.2 + k * 0.026
		_cyl(n, 0.0115, 0.0115, 0.105, Vector3(0, -0.025, z), brass, Vector3.ZERO, 12)              # valve casing
		_rod(n, Vector3(0, 0.028, z), Vector3(0, 0.045, z), 0.003, brass)                           # stem
		_cyl(n, 0.009, 0.009, 0.006, Vector3(0, 0.048, z), pearl, Vector3.ZERO, 10)                 # finger button
	_rod(n, Vector3(0, -0.045, 0.2), Vector3(0, -0.08, 0.24), 0.0065, brass)
	_rod(n, Vector3(0, -0.08, 0.24), Vector3(0, -0.08, 0.32), 0.0065, brass)                       # tuning slide
	_rod(n, Vector3(0, -0.08, 0.32), Vector3(0, 0.0, 0.32), 0.0065, brass)
	_rod(n, Vector3(0, 0.0, 0.07), Vector3(0, -0.03, 0.05), 0.008, brass)                          # the crook
	_rod(n, Vector3(0, -0.03, 0.05), Vector3(0, -0.045, 0.07), 0.008, brass)
	return n


## A guitar of the band: its face toward +Z, its neck along -X, strings along X. The vihuela is small and
## round-backed; the guitarrón (big) half again as large with a deep belly.
static func guitar(big: bool) -> Node3D:
	var n := Node3D.new()
	var s := 1.45 if big else 1.0
	var top := _m(Color(0.78, 0.55, 0.28) if not big else Color(0.7, 0.45, 0.22), 0.45)
	var back := _m(Color(0.32, 0.14, 0.06), 0.4)
	var ebony := _m(Color(0.05, 0.04, 0.04), 0.4)
	var hole := _m(Color(0.04, 0.03, 0.02), 1.0)
	var inlay := _m(Color(0.95, 0.92, 0.85), 0.4)
	var string := _m(Color(0.85, 0.85, 0.8), 0.3, 0.6)
	var face := Vector3(PI * 0.5, 0, 0)   # (a cylinder's axis, Y, turned to face Z)
	_cyl(n, 0.165 * s, 0.165 * s, 0.03, Vector3(0.07 * s, 0, 0), top, face, 28)     # lower bout
	_cyl(n, 0.125 * s, 0.125 * s, 0.03, Vector3(-0.12 * s, 0, 0), top, face, 28)    # upper bout
	_box(n, Vector3(0.2 * s, 0.2 * s, 0.03), Vector3(-0.03 * s, 0, 0), top)         # the waist
	# The vaulted back, deep on the guitarrón
	_dome(n, 0.165 * s, Vector3(0.07 * s, 0, -0.015), back, 0.75 if big else 0.42)
	_dome(n, 0.125 * s, Vector3(-0.12 * s, 0, -0.015), back, 0.7 if big else 0.4)
	_cyl(n, 0.05 * s, 0.05 * s, 0.033, Vector3(-0.07 * s, 0, 0.001), inlay, face, 22)   # rosette
	_cyl(n, 0.042 * s, 0.042 * s, 0.035, Vector3(-0.07 * s, 0, 0.002), hole, face, 22)  # sound hole
	_box(n, Vector3(0.025, 0.13 * s, 0.012), Vector3(0.13 * s, 0, 0.02), ebony)           # bridge
	var neck_from := -0.22 * s
	var neck_to := neck_from - (0.32 if not big else 0.36)
	_box(n, Vector3(neck_from - neck_to, 0.05 * s, 0.035), Vector3((neck_from + neck_to) * 0.5, 0, 0.0), back)
	_box(n, Vector3(neck_from - neck_to + 0.12 * s, 0.052 * s, 0.008), Vector3((neck_from + neck_to) * 0.5 + 0.06 * s, 0, 0.021), ebony)   # fingerboard
	var head := Node3D.new()
	head.position = Vector3(neck_to, 0, 0)
	head.rotation = Vector3(0, 0.25, 0)   # (tilted back)
	n.add_child(head)
	_box(head, Vector3(0.13, 0.07 * s, 0.022), Vector3(-0.065, 0, 0), back)
	for k in 3:
		for sd in [-1.0, 1.0]:
			_rod(head, Vector3(-0.03 - k * 0.035, sd * 0.035 * s, 0), Vector3(-0.03 - k * 0.035, sd * 0.06 * s, 0), 0.006, inlay)   # tuning pegs
	var strings := 5 if not big else 4
	for k in strings:
		var y := (k - (strings - 1) * 0.5) * 0.009 * s
		_rod(n, Vector3(0.13 * s, y, 0.028), Vector3(neck_to, y, 0.028), 0.0012 if not big else 0.002, string)
	return n


## The instrument for a member, and the bow if a violin.
static func make(kind: String) -> Array:
	match kind:
		"vln":
			return [violin(), bow()]
		"tpt":
			return [trumpet(), null]
		"vih":
			return [guitar(false), null]
		"gtn":
			return [guitar(true), null]
	return [Node3D.new(), null]


# ------------------------------------------------------------------ the song, as hands see it

## The song's notes by voice, for the hands: {voice: [starts (PackedFloat32Array), durs], "vih": [strums], "gtn":
## [plucks, pitches]}, all sorted by start.
static func timeline(song: Dictionary) -> Dictionary:
	var by := {}
	for nt in song.notes:
		var v := str(nt[2])
		if not by.has(v):
			by[v] = []
		by[v].append([float(nt[0]), float(nt[1])])
	var out := {}
	for v in by:
		var rows: Array = by[v]
		rows.sort_custom(func(a, b): return a[0] < b[0])
		var st := PackedFloat32Array()
		var du := PackedFloat32Array()
		for r in rows:
			st.append(r[0])
			du.append(r[1])
		out[v] = [st, du]
	var strums: Array = []
	var plucks: Array = []
	for p in song.plucks:
		if str(p[1]) == "vih":
			strums.append(float(p[0]))
		else:
			plucks.append([float(p[0]), int(p[2])])
	strums.sort()
	plucks.sort_custom(func(a, b): return a[0] < b[0])
	var sv := PackedFloat32Array()
	var last := -9.0
	for t in strums:
		if t - last > 0.03:   # (the five strings of a strum are one stroke)
			sv.append(t)
		last = t
	var gp := PackedFloat32Array()
	var gm := PackedInt32Array()
	for p in plucks:
		gp.append(p[0])
		gm.append(p[1])
	out["vih"] = [sv]
	out["gtn"] = [gp, gm]
	return out


## The index of the last start at or before t, or -1.
static func _at(starts: PackedFloat32Array, t: float) -> int:
	return starts.bsearch(t, false) - 1


# ------------------------------------------------------------------ playing

## One member, posed for this moment. f: {fig, inst, bow, kind, voice, up (0..1, kept between frames)}.
## mode: "walk" (slung), "rest" (stood with it, not playing), "play" (t: seconds into the song), "bow" (t: seconds
## since it ended). beat: seconds a beat.
static func pose(f: Dictionary, mode: String, t: float, tl: Dictionary, beat: float, delta: float, wall: float) -> void:
	var fig: Figure = f.fig
	var inst: Node3D = f.inst
	var kind: String = f.kind
	var voice: String = f.voice
	var bw: Node3D = f.get("bow")
	var head: Node3D = fig.head_node
	var sway := 0.0
	var lean := 0.0
	var nod := 0.0
	var ph := (t / maxf(beat, 0.1)) * TAU if mode == "play" else wall * 1.3
	if mode == "walk":
		f.up = 0.0
		fig.hands_at = []
		_sling(f)
		if head:
			head.rotation.x = 0.0
		return
	if mode == "play":
		sway = sin(ph * 0.5 + float(f.get("seed", 0.0))) * 0.045
		nod = maxf(0.0, sin(ph)) * 0.07
	elif mode == "bow":
		lean = 0.3 * sin(clampf(t / 2.4, 0.0, 1.0) * PI)   # the bow to the fire when it is done
	else:
		sway = sin(wall * 0.6 + float(f.get("seed", 0.0))) * 0.015
	# Up to play or down to rest: the leads go up a little before their part and come down when it has gone by
	var want_up := 0.0
	var cur := -1
	var sounding := false
	var since := 99.0
	if mode == "play" and kind in ["vln", "tpt"] and tl.has(voice):
		var st: PackedFloat32Array = tl[voice][0]
		var du: PackedFloat32Array = tl[voice][1]
		cur = _at(st, t)
		var nxt := cur + 1
		if cur >= 0:
			since = t - st[cur]
			sounding = t < st[cur] + du[cur] + 0.04
		var gap_after := t - (st[cur] + du[cur]) if cur >= 0 else 99.0
		var gap_before := st[nxt] - t if nxt < st.size() else 99.0
		want_up = 1.0 if sounding or gap_after < 1.4 or gap_before < 0.9 else 0.0
	if kind in ["vih", "gtn"]:
		want_up = 1.0   # the guitars are held up all evening
	elif mode == "bow":
		want_up = 0.0
	f.up = move_toward(float(f.up), want_up, delta * 2.6)
	var k := smoothstep(0.0, 1.0, float(f.up))
	match kind:
		"vln":
			var play_t := Transform3D(frame(Vector3(-0.44, -0.16, 1.0), Vector3(0.38, 1, 0)), Vector3(-0.075, 1.5, 0.075))
			var rest_t := Transform3D(frame(Vector3(-0.05, -1.0, 0.25), Vector3(0.1, 0.2, 1)), Vector3(-0.2, 1.3, 0.2))
			var vt := rest_t.interpolate_with(play_t, k)
			inst.transform = vt
			var left := vt * Vector3(0, -0.012, 0.43)
			# The bow: across the strings between bridge and fingerboard, its hand moving with the stroke
			var contact := vt * Vector3(0, 0.046, 0.18)
			var d := (vt.basis.x * 0.85 + Vector3(0, 0, 0.5)).normalized()
			var stroke := float(f.get("stroke", 0.2))
			if sounding and cur >= 0:
				var du2: float = tl[voice][1][cur]
				var p := clampf(since / maxf(du2, 0.05), 0.0, 1.0)
				var length := clampf(du2 * 0.8, 0.12, 0.48)
				stroke = lerpf(0.12, 0.12 + length, p) if cur % 2 == 0 else lerpf(0.12 + length, 0.12, p)
				f.stroke = stroke
			var hand := contact + d * stroke
			var rest_hand := Vector3(0.24, 1.05, 0.14)
			hand = rest_hand.lerp(hand, k)
			if bw:
				bw.transform = Transform3D(_bow_basis((-d).lerp(Vector3(0.1, -1, 0.3).normalized(), 1.0 - k)), hand)
			fig.hands_at = [left, hand]
			lean = lean + 0.03 * k
		"tpt":
			var lips := Vector3(0, 1.648, 0.125)
			var pb := frame(Vector3(0, -0.12 + 0.05 * sin(ph * 0.25), 1.0), Vector3.UP)
			var play_t := Transform3D(pb, lips - pb * Vector3(0, -0.045, 0))
			var rb := frame(Vector3(0.05, -0.8, 0.6), Vector3(0, 0.6, 0.8))
			var rest_t := Transform3D(rb, Vector3(0.03, 1.22, 0.22) - rb * Vector3(0, -0.045, 0))
			var tt := rest_t.interpolate_with(play_t, k)
			inst.transform = tt
			var press := 0.0
			if sounding and since < 0.09:
				press = -0.012   # a finger down on a valve for the new note
			fig.hands_at = [tt * Vector3(-0.03, -0.06, 0.235), tt * Vector3(0.012, 0.05 + press, 0.226)]
			if sounding:
				lean -= 0.04   # leaning back into a held note
		"vih", "gtn":
			var big := kind == "gtn"
			var neck := Vector3(-0.9, 0.42 if not big else 0.36, 0.12).normalized()
			var gb := frame(Vector3(0, 0.12, 1.0), Vector3.UP)
			# turn the face's frame so its -X runs along the neck
			var x := -neck
			var z := (gb.z - x * gb.z.dot(x)).normalized()
			var y := z.cross(x)
			var b := Basis(x, y, z)
			var c := Vector3(0.05, 1.12, 0.21) if not big else Vector3(0.04, 1.05, 0.3)
			inst.transform = Transform3D(b, c)
			var s := 1.45 if big else 1.0
			var fret := -0.4 if not big else -0.62
			var hand := Vector3(0.02 * s, 0.0, 0.065 if not big else 0.13)
			if mode == "play":
				if big:
					var gp: PackedFloat32Array = tl["gtn"][0]
					var gi := _at(gp, t)
					if gi >= 0:
						var dt := t - gp[gi]
						hand.z += 0.05 * maxf(0.0, 1.0 - dt / 0.18) * minf(1.0, dt / 0.03)   # the pull of a plucked note
						fret += float(posmod(int(tl["gtn"][1][gi]), 5)) * 0.025
				else:
					var sv: PackedFloat32Array = tl["vih"][0]
					var si := _at(sv, t)
					if si >= 0:
						var dt2 := t - sv[si]
						var p2 := clampf(dt2 / 0.07, 0.0, 1.0)
						var from := 0.08 if si % 2 == 0 else -0.08
						hand.y = lerpf(from, -from, p2)   # across the strings: down, then up
						hand.z += 0.03 * (1.0 - p2)
			fig.hands_at = [inst.transform * Vector3(fret * s, -0.01, -0.03), inst.transform * hand]
	fig.rotation.y = float(f.yaw) + sway
	fig.rotation.x = lean
	if head:
		head.rotation.x = nod


static func _bow_basis(tip: Vector3) -> Basis:
	var x := tip.normalized()
	var up := Vector3.UP if absf(x.dot(Vector3.UP)) < 0.95 else Vector3.BACK
	var z := x.cross(up).normalized()
	var y := z.cross(x)
	return Basis(x, y, z)


## Waiting at the fire for the evening: sat with the instrument laid on the ground beside them, or stood with it
## slung (and their hands to their act, WDayBook.ACTS, which the figure plays). The owner lowers the sat body.
static func camp(f: Dictionary, sat: bool) -> void:
	var fig: Figure = f.fig
	f.up = 0.0
	fig.hands_at = []
	if fig.head_node:
		fig.head_node.rotation.x = 0.0
	if not sat:
		_sling(f)
		return
	fig.rotation.x = 0.0
	fig.rotation.y = float(f.yaw)
	var inst: Node3D = f.inst
	var g := Figure.SIT_DROP   # (the ground, in the sat figure's own frame)
	match str(f.kind):
		"vln":
			inst.transform = Transform3D(frame(Vector3(0.25, 0, 1), Vector3.UP), Vector3(0.5, g + 0.05, 0.2))
			var bw: Node3D = f.get("bow")
			if bw:
				bw.transform = Transform3D(_bow_basis(Vector3(0.15, 0, 1)), Vector3(0.62, g + 0.02, -0.05))
		"tpt":
			inst.transform = Transform3D(frame(Vector3(0.3, 0, 1), Vector3.UP), Vector3(0.5, g + 0.07, 0.25))
		"vih", "gtn":
			# Flat on its back beside them, the neck pointing the way they face
			var x := Vector3(0.15, 0, -1).normalized()
			var z := Vector3.UP
			var y := z.cross(x)
			inst.transform = Transform3D(Basis(x, y, z), Vector3(0.62 if str(f.kind) == "vih" else 0.8, g + 0.08, 0.1))


## Slung for the road: the guitars and violin on the back, the trumpet at the hip.
static func _sling(f: Dictionary) -> void:
	var inst: Node3D = f.inst
	var fig: Figure = f.fig
	fig.rotation.x = 0.0
	fig.rotation.y = float(f.yaw)
	match str(f.kind):
		"vln":
			inst.transform = Transform3D(frame(Vector3(-0.35, 1.0, 0), Vector3(0, 0, -1)), Vector3(0.12, 0.98, -0.2))
			var bw: Node3D = f.get("bow")
			if bw:
				bw.transform = Transform3D(_bow_basis(Vector3(-0.3, 1.0, 0)), Vector3(0.18, 0.95, -0.18))
		"tpt":
			inst.transform = Transform3D(frame(Vector3(0, -1, 0.15), Vector3(1, 0, 0)), Vector3(0.26, 1.08, 0.03))
		"vih", "gtn":
			var big: bool = f.kind == "gtn"
			var neck := Vector3(-0.45, 0.9, 0).normalized()
			var x := -neck
			var z := Vector3(0, 0, -1)
			var y := z.cross(x)
			inst.transform = Transform3D(Basis(x, y, z), Vector3(0.02, 1.15, -0.25 if not big else -0.33))
