extends Node
## A check of liquid on surfaces (Stain, BileSplash) on a small stage of its own: level ground, a slope, two
## steps, a wall and a boulder. Run by tools/stain_check.sh.
## Headless it counts: the caps hold, a long trail is remembered but only the near drops drawn, what is laid
## goes again, nothing is laid with blood off (and what was there is wiped), a wound goes with its body.
## With SHOTS=<folder> and a real renderer it saves pictures there instead (OLD=1: as liquid was drawn before).

var lvl: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var out := OS.get_environment("SHOTS")
var old := OS.get_environment("OLD") != ""
const RED := Color(0.3, 0.015, 0.01)


class Harm extends Node3D:
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_stage()
	for i in 3:
		await get_tree().physics_frame
	if out != "" and "marsh" in OS.get_environment("SHOT_ONLY"):
		await _marsh()
	elif out != "":
		await _pictures()
	else:
		await _count()
	get_tree().quit()


func _solid(size: Vector3, at: Vector3, rot := Vector3.ZERO, col := Color(0.52, 0.48, 0.43), tile := 0.25) -> StaticBody3D:
	var b := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * tile
	m.roughness = 0.95
	m.albedo_texture = _grain()
	mi.material_override = m
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	lvl.add_child(b)
	b.position = at
	b.rotation = rot
	return b


var _grain_tex: Texture2D


## The ash's photographed ground, in grey.
func _grain() -> Texture2D:
	if _grain_tex == null:
		var im: Image = (load("res://assets/textures/ground/ground_a.png") as Texture2D).get_image()
		im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(256, 256)
		for y in 256:
			for x in 256:
				var g := im.get_pixel(x, y).r * 1.6
				im.set_pixel(x, y, Color(g, g, g))
		im.generate_mipmaps()
		_grain_tex = ImageTexture.create_from_image(im)
	return _grain_tex


func _stage() -> void:
	lvl = Node3D.new()
	add_child(lvl)
	_solid(Vector3(60, 1, 60), Vector3(0, -0.5, 0))
	_solid(Vector3(10, 1, 10), Vector3(-14, 1.6, 0), Vector3(0, 0, -0.45))
	_solid(Vector3(4, 0.22, 3), Vector3(8, 0.11, 0), Vector3.ZERO, Color(0.5, 0.5, 0.48))
	_solid(Vector3(4, 0.44, 1.5), Vector3(8, 0.22, -0.75), Vector3.ZERO, Color(0.5, 0.5, 0.48))
	_solid(Vector3(6, 3, 0.4), Vector3(0, 1.5, -5), Vector3.ZERO, Color(0.6, 0.55, 0.46))
	var rock := _solid(Vector3(0.9, 0.6, 0.8), Vector3(3.2, 0.12, 1.2), Vector3(0.3, 0.5, 0.2), Color(0.35, 0.33, 0.32))
	rock.name = "Rock"
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.4, 0.43, 0.48)
	sm.sky_horizon_color = Color(0.72, 0.62, 0.5)
	sm.ground_bottom_color = Color(0.22, 0.2, 0.18)
	sm.ground_horizon_color = sm.sky_horizon_color
	env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	lvl.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 55, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	lvl.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 60
	lvl.add_child(cam)
	cam.current = true


func _shot(name: String, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, "before" if old else "after", name])


func _bile(at: Vector3) -> Node3D:
	if old:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.7
		cm.bottom_radius = 1.7
		cm.height = 0.04
		cm.radial_segments = 20
		mi.mesh = cm
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.6, 0.72, 0.1, 0.55)
		mi.material_override = m
		lvl.add_child(mi)
		mi.global_position = at
		return mi
	var h := Harm.new()
	lvl.add_child(h)
	h.global_position = at
	BileSplash.make(lvl, h, 1.7, 5.0)
	return h


func _lay(pos: Vector3, n: Vector3, way: Vector3, size: float) -> void:
	if not old:
		Stain.lay(lvl, pos, n, way, RED, size)
		return
	var dec := Decal.new()
	dec.texture_albedo = load("res://assets/textures/blood/splat_%d.png" % (randi() % 4 + 1))
	dec.modulate = Color(RED, 0.95)
	dec.size = Vector3(size, 0.6, size * 1.25)
	dec.normal_fade = 0.6
	dec.upper_fade = 0.3
	dec.lower_fade = 0.3
	lvl.add_child(dec)
	var y := n.normalized()
	var fwd := -way.slide(y).normalized()
	dec.global_transform = Transform3D(Basis(y.cross(fwd).normalized(), y, fwd), pos + y * 0.05)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _pictures() -> void:
	seed(4)
	Game.blood = true
	var only := OS.get_environment("SHOT_ONLY")
	if only == "" or "bile" in only:
		var a := _bile(Vector3(0, 0.05, 0))
		var b := _bile(Vector3(-14, 2.15, 0))
		await _wait(1.6)
		await _shot("bile_flat", Vector3(0, 1.7, 4.2), Vector3(0, 0, -0.2))
		await _shot("bile_slope", Vector3(-14.5, 3.6, 5.2), Vector3(-14, 2.0, 0))
		if not old:
			while is_instance_valid(a) and a._t < 6.2:
				await get_tree().process_frame
			await _shot("bile_drying", Vector3(0, 1.7, 4.2), Vector3(0, 0, -0.2))
		a.queue_free()
		b.queue_free()
		await _wait(5.0)
		var c := _bile(Vector3(3.0, 0.3, 1.2))
		var e := _bile(Vector3(8, 0.3, 0.6))
		await _wait(1.0)
		await _shot("bile_rock", Vector3(3.4, 1.8, 4.6), Vector3(3.1, 0, 1.2))
		await _shot("bile_step", Vector3(8.6, 1.9, 4.4), Vector3(8, 0.1, 0.4))
		sun.light_energy = 0.03
		sun.light_color = Color(0.6, 0.7, 1.0)
		await _shot("bile_night", Vector3(3.4, 1.8, 4.6), Vector3(3.1, 0, 1.2))
		sun.light_energy = 1.3
		sun.light_color = Color(1.0, 0.93, 0.82)
		c.queue_free()
		e.queue_free()
		await _wait(BileSplash.DRYING + 1.0)
	if (only == "" or "tar" in only) and not old:
		Stain.tar(lvl, Vector3(0.6, 0.1, 0.4), Vector3(0.6, -0.4, -1), 1.1)
		Stain.tar(lvl, Vector3(-0.9, 0.1, 0.2), Vector3(0, -1, 0.1), 1.1)
		Stain.tar(lvl, Vector3(0.9, 1.2, -4.75), Vector3(0, 0, -1), 1.1)
		await _shot("tar_gob", Vector3(0.2, 1.6, 2.4), Vector3(0.2, 0, -0.1))
		await _shot("tar_gob_wall", Vector3(0.8, 1.6, -1.9), Vector3(0.4, 1.2, -4.8))
		await _wait(22.0)
	if only == "" or "blood" in only:
		for k in 4:
			_lay(Vector3(-0.6 + k * 0.5, 0, 0.3 * k - 0.3), Vector3.UP, Vector3(1, 0, -0.4), 1.3)
			_lay(Vector3(-1.2 + k * 0.8, 1.4 + 0.25 * (k % 2), -4.8), Vector3.BACK, Vector3.DOWN * 0.7, 1.2)
			_lay(Vector3(7.2 + k * 0.5, 0.0 + 0.22 * (k % 2), 1.5 - 0.1 * (k % 2)), Vector3.UP, Vector3(0.2, 0, -1), 1.5)
		_lay(Vector3(3.2, 0.4, 1.2), Vector3(0.1, 1, 0.1).normalized(), Vector3(1, 0, 0), 1.3)
		await _shot("blood_ground", Vector3(0.2, 1.6, 2.4), Vector3(0.2, 0, -0.1))
		await _shot("blood_wall", Vector3(0.8, 1.6, -1.9), Vector3(0, 1.2, -4.8))
		await _shot("blood_step", Vector3(8.4, 1.6, 3.8), Vector3(8, 0.1, 0.9))
		await _shot("blood_rock", Vector3(3.6, 1.4, 3.3), Vector3(3.2, 0.1, 1.2))
	if old:
		return
	if only == "" or "trail" in only:
		for k in 60:
			var x := -8.0 + k * 0.27
			Stain.drip(lvl, Vector3(x, 0.8, 6.0 + sin(x * 0.7) * 1.2 + randf_range(-0.12, 0.12)), RED, randf_range(0.08, 0.2))
		await _wait(0.6)
		await _shot("blood_trail", Vector3(-7.5, 1.7, 9.3), Vector3(-2, 0, 6.0))
		await _shot("blood_trail_near", Vector3(-0.4, 1.1, 7.3), Vector3(-0.4, 0, 6.0))
	if only == "" or "pool" in only:
		Stain.pool(lvl, Vector3(-4, 0.4, 2), RED, 1.8, 3.0, 120.0)
		Stain.pool(lvl, Vector3(-13, 1.9, 2.5), RED, 1.6, 3.0, 120.0)
		await _wait(0.5)
		await _shot("blood_pool_start", Vector3(-3.6, 1.6, 4.4), Vector3(-4, 0, 2))
		await _wait(3.0)
		await _shot("blood_pool", Vector3(-3.6, 1.6, 4.4), Vector3(-4, 0, 2))
		await _shot("blood_pool_slope", Vector3(-12.5, 3.4, 6.0), Vector3(-12.8, 1.2, 2.5))
		await _wait(60.0)
		await _shot("blood_pool_dry", Vector3(-3.6, 1.6, 4.4), Vector3(-4, 0, 2))


	if only == "" or "wound" in only:
		await _wounded()


## The Tar Marsh's pools on the land itself (its ground and nothing else: the whole world is too much for a
## software renderer), and one hot spring laid beside them.
func _marsh() -> void:
	for c in lvl.get_children():
		if c is StaticBody3D:
			c.queue_free()
	var tr := WTerrain.new()
	tr.setup(1111)
	await tr.generate()
	lvl.add_child(tr)
	await tr.build(Wasteland.ground_mat())
	var r := RandomNumberGenerator.new()
	r.seed = 3131
	var pools: Array = []
	var discs: Array = []
	for i in 60000:
		var x := r.randf_range(-950, 950) * WPlaces.K
		var z := r.randf_range(-950, 950) * WPlaces.K
		var sc := r.randf_range(1.5, 5.0)
		if tr.biome_name(x, z) != "marsh":
			continue
		var lo := INF
		var hi := -INF
		for k in 8:
			var h := tr.height_at(x + cos(TAU * k / 8.0) * sc, z + sin(TAU * k / 8.0) * sc)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		if hi - lo > 0.25 * sc:
			continue
		var turn := r.randf() * TAU
		var thin := r.randf_range(0.5, 1.0)
		pools.append(WLiquid.spot(Vector2(x, z), sc, turn, thin))
		discs.append(Transform3D(Basis(Quaternion(Vector3.UP, tr.normal_at(x, z))) * Basis(Vector3.UP, turn).scaled(Vector3(sc, 1, sc * thin)), Vector3(x, tr.height_at(x, z) + 0.03, z)))
		if pools.size() >= 900:
			break
	# Where they lie thickest, by a big one
	var best := 0
	var most := -1.0
	for i in pools.size():
		var n: float = pools.filter(func(o): return (o.at as Vector2).distance_to(pools[i].at) < 45.0).size() + float(pools[i].r) * 0.8
		if n > most:
			most = n
			best = i
	var c: Vector2 = pools[best].at
	var at := Vector3(c.x, tr.height_at(c.x, c.y), c.y)
	print("MARSH pools=%d best=%.1f at %s r=%.1f" % [pools.size(), most, at, pools[best].r])
	tr.stream_to(at, true)
	if old:
		var tar := StandardMaterial3D.new()
		tar.albedo_color = Color(0.03, 0.025, 0.02)
		tar.metallic = 0.6
		tar.roughness = 0.08
		var disc := CylinderMesh.new()
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		disc.height = 0.05
		disc.radial_segments = 14
		for t in discs:
			var mi := MeshInstance3D.new()
			mi.mesh = disc
			mi.material_override = tar
			mi.transform = t
			lvl.add_child(mi)
	else:
		var t0 := Time.get_ticks_msec()
		var v := WLiquid.lay(lvl, tr, pools, WLiquid.tar_mat())
		print("MARSH laid cells=%d ms=%d" % [v.size() / 4, Time.get_ticks_msec() - t0])
	var up := func(p: Vector3, h: float) -> Vector3: return Vector3(p.x, tr.height_at(p.x, p.z) + h, p.z)
	await _shot("tar_near", up.call(at + Vector3(8.5, 0, 7.0), 1.7), at)
	await _shot("tar_close", up.call(at + Vector3(2.4, 0, 3.6), 1.7), at + Vector3(0, 0, -0.4))
	await _shot("tar_far", up.call(at + Vector3(55, 0, 45), 14.0), at)
	await _shot("tar_away", up.call(at + Vector3(-90, 0, 60), 30.0), at + Vector3(120, 0, -80))
	if old:
		return
	var s := at + Vector3(0, 0, 30)
	WLiquid.lay(lvl, tr, [WLiquid.spot(Vector2(s.x, s.z), 4.3, 1.0)], WLiquid.spring_mat(), 900.0)
	s = up.call(s, 0.0)
	await _shot("spring", up.call(s + Vector3(6.0, 0, 6.5), 2.0), s)


## Holes in a form drawn in code and in an imported beast, near the ground and each other, and after they move.
func _wounded() -> void:
	var f := Node3D.new()
	lvl.add_child(f)
	f.global_position = Vector3(-4, 0, 12)
	f.rotation.y = PI * 0.5
	var sf := SculptForm.new()
	f.add_child(sf)
	sf.setup("stalker", 1.6)
	var g := Node3D.new()
	lvl.add_child(g)
	g.global_position = Vector3(-1.2, 0, 12)
	g.rotation.y = PI * 0.5
	var gm: Node3D = (load("res://assets/models/beasts/boar_male.glb") as PackedScene).instantiate()
	g.add_child(gm)
	var long := _bounds(g)
	gm.scale *= 1.9 / maxf(long.size.x, long.size.z)
	await get_tree().process_frame
	gm.position.y -= _bounds(g).position.y
	await get_tree().process_frame
	for b in [f, g]:
		var box := _bounds(b)
		var c := box.get_center()
		for k in 3:
			var hit := _skin(b, Vector3(c.x + (k - 1) * box.size.x * 0.16, c.y + box.size.y * 0.12, c.z + 5.0), Vector3.FORWARD)
			if not hit.is_empty():
				Stain.wound(b, hit[0], hit[1], RED, 0.36)
	for d: Decal in f.find_children("*", "Decal", true, false) + g.find_children("*", "Decal", true, false):
		print("WOUND on ", d.get_parent().name, " at ", d.global_position)
	await _shot("wound_form", Vector3(-4.4, 1.3, 13.6), Vector3(-4.4, 0.9, 12))
	for k in 40:   # and as it walks: they ride on its bones
		sf.pace = 3.0
		sf.tick(0.03)
	await _shot("wound_form_walking", Vector3(-4.4, 1.3, 13.6), Vector3(-4.4, 0.9, 12))
	var at := (g.find_children("*", "Decal", true, false)[0] as Node3D).global_position
	await _shot("wound_beast", at + Vector3(0.5, 0.3, 1.8), at)


func _bounds(b: Node3D) -> AABB:
	var box := AABB()
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var bb := m.global_transform * m.get_aabb()
		box = bb if box.size == Vector3.ZERO else box.merge(bb)
	return box


## Where a line meets a body's skin as it is posed: [point, normal], or [].
func _skin(b: Node3D, from: Vector3, way: Vector3) -> Array:
	var best: Array = []
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var tm := (m.bake_mesh_from_current_skeleton_pose() if m.skin else m.mesh).generate_triangle_mesh()
		var inv := m.global_transform.affine_inverse()
		var r := tm.intersect_ray(inv * from, (inv.basis * way).normalized())
		if not r.is_empty():
			var p: Vector3 = m.global_transform * (r.position as Vector3)
			if best.is_empty() or p.distance_to(from) < (best[0] as Vector3).distance_to(from):
				best = [p, (m.global_transform.basis * (r.normal as Vector3)).normalized()]
	return best


func _count() -> void:
	Game.blood = false
	Stain.lay(lvl, Vector3.ZERO, Vector3.UP, Vector3.RIGHT, RED, 1.0)
	Stain.drip(lvl, Vector3(0, 1, 0), RED, 0.1)
	Stain.pool(lvl, Vector3(0, 1, 0), RED, 1.0, 1.0, 5.0)
	var c := Stain.counts(lvl)
	print("STAIN off laid=%d pools=%d drips=%d" % [c.laid, c.pools, c.drips])
	Game.blood = true
	cam.global_position = Vector3(0, 2, 0)
	for i in 300:
		Stain.lay(lvl, Vector3(randf() * 4, 0, 0), Vector3.UP, Vector3.RIGHT, RED, 1.0, 1.0)
		Stain.pool(lvl, Vector3(randf() * 4, 0.2, 2), RED, 1.0, 0.5, 1.0)
	var t0 := Time.get_ticks_usec()
	for i in 1500:
		Stain.drip(lvl, Vector3(fmod(i * 0.7, 50.0) - 25.0, 0.5, int(i * 0.7 / 50.0) * 0.8 - 8.0), RED, 0.12)
	var us := (Time.get_ticks_usec() - t0) / 1500.0
	await _wait(0.6)
	c = Stain.counts(lvl)
	print("STAIN caps laid=%d pools=%d drips=%d drawn=%d nodes=%d ok=%s" % [c.laid, c.pools, c.drips, c.drawn, c.nodes,
		c.laid == Stain.LAID and c.pools == Stain.POOLS and c.drips == Stain.DRIPS and c.drawn == Stain.DRIPS_DRAWN and c.nodes < 220])
	print("STAIN drip_us=%.0f" % us)
	# One drop on another is one stain
	for i in 10:
		Stain.drip(lvl, Vector3(20, 0.5, 20), RED, 0.12)
	print("STAIN merged=%d" % Stain.of(lvl)._drips.filter(func(m): return m.at.origin.z > 19.0).size())
	var d0: int = Stain.counts(lvl).drips
	# Laid for a second: gone after it and the fade
	await _wait(1.0 + Stain.FADE + 1.5)
	c = Stain.counts(lvl)
	print("STAIN gone laid=%d pools=%d drips_kept=%s" % [c.laid, c.pools, c.drips == d0])
	# A body's wounds: few, on its own layer, and gone with it
	var b := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = SphereMesh.new()
	b.add_child(mi)
	lvl.add_child(b)
	for i in 12:
		var n := Vector3(sin(i * 0.5), 0, cos(i * 0.5))
		Stain.wound(b, b.global_position + n * 0.5, n, RED, 0.25)
	var w := Stain.wound_count()
	var own: bool = mi.layers != 1 and b.find_children("*", "Decal", true, false).all(func(d): return d.cull_mask & 1 == 0 and d.cull_mask & mi.layers != 0)
	b.queue_free()
	await _wait(0.2)
	print("STAIN wounds each=%d own_layer=%s left=%d" % [w, own, Stain.wound_count()])
	# Turned off in the options: what lies there is wiped, but not tar
	Stain.lay(lvl, Vector3.ZERO, Vector3.UP, Vector3.RIGHT, RED, 1.0)
	Stain.tar(lvl, Vector3(1, 0.1, 1), Vector3.DOWN, 1.0)
	Game.blood = false
	await _wait(0.6)
	c = Stain.counts(lvl)
	print("STAIN wiped laid=%d drips=%d" % [c.laid, c.drips])
	Game.blood = true
	# Bile is laid on the ground under it, out to where its harm ends, and goes a little after
	var h := Harm.new()
	lvl.add_child(h)
	h.global_position = Vector3(-14, 2.6, 0)
	var s := BileSplash.make(lvl, h, 1.7, 1.0)
	await _wait(0.5)
	var dec: Decal = s.mark
	var flat := Vector2(dec.global_basis.z.x, dec.global_basis.z.z).length() * dec.size.z * BileSplash.EDGE * 0.5
	print("STAIN bile across=%.2f down=%.2f tilted=%s" % [dec.size.x * BileSplash.EDGE * 0.5, flat, dec.global_basis.y.y < 0.95])
	h.queue_free()
	await _wait(BileSplash.DRYING + 1.0)
	print("STAIN bile_gone=%s" % (not is_instance_valid(s)))
