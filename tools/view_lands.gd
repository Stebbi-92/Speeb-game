extends Node3D
## Picture aid: the Ash Plains, the Rust Dunes and the Dead Forest at noon and at dusk, without the whole world.
## Lays the real ground (WTerrain's own tiles and ground shader) about one open spot well inside each land,
## the forest's own trees (WTrees), and the land's sky, sun, haze and sights (WLands, WAir) as the waste sets them.
## Saves SHOT_OUT_<land>_<hour>.png. Run (Vulkan, a minute or two on lavapipe):
##   SHOT_OUT=/tmp/x/l xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 res://tools/view_lands.tscn
## Set OLD=1 to see the lands as they were before Phase 2 (one sky for all, no sights).

## Stands in for the waste where WLands, WTrees and the hour's light ask it something.
class Stub:
	extends Node3D
	var terrain: WTerrain
	var player: Pl
	var hall = null
	var flags := {}
	var weather := Wx.new()
	var sea := Sea.new()
	var day := 3
	var clock := 12.0
	var sun: DirectionalLight3D
	var world_seed := 1771
	var downed := false
	var hud := Hud.new()
	var woodcut := Cut.new()
	func land_at(p: Vector3) -> String:
		return terrain.biome_name(p.x, p.z)
	func settlement_at(_p: Vector3, _extra := 0.0) -> String:
		return ""
	func base_at(_p: Vector3, _extra := 0.0, _x := false) -> int:
		return -1
	func gentle_at(_p: Vector3) -> bool:
		return false
	func in_city(_q: Vector2, _r := 0.0) -> bool:
		return false
	func _clear_of_places(_q: Vector2, _a := 0.0, _b := 0.0) -> bool:
		return true
	func give(_items: Array) -> void:
		pass
	func sfx(_n: String, _v := 0.0, _p = null, _pitch := 1.0) -> void:
		pass

class Pl:
	extends Node3D
	var velocity := Vector3.ZERO
	var mount = null
	var vessel = null
	var stamina := 100.0
	var land_slow := 1.0
	func shake(_k: float) -> void:
		pass

class Wx:
	var kind := "clear"
	var k := 0.0
	var inside := 0.0
	func dawn() -> float:
		return 5.0
	func dusk() -> float:
		return 20.0

class Sea:
	var wind := 0.75
	var wind_ang := 0.6

class Hud:
	func notify(_t: String) -> void:
		pass

class Cut:
	func add_stand(_a, _b, _c) -> void:
		pass

var w: Stub
var cam: Camera3D
var env: Environment
var sky_m: ProceduralSkyMaterial
var lands: WLands
var growth: WGrowth


func _ready() -> void:
	var out := OS.get_environment("SHOT_OUT")
	var old := OS.get_environment("OLD") != ""
	w = Stub.new()
	add_child(w)
	var t := WTerrain.new()
	t.setup(w.world_seed)
	w.terrain = t
	w.add_child(t)
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_m = ProceduralSkyMaterial.new()
	sky_m.ground_bottom_color = Color(0.22, 0.2, 0.18)
	sky_m.sun_angle_max = 8
	sky_m.sky_curve = 0.12
	sky.sky_material = sky_m
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_sky_affect = 0.6
	env.fog_aerial_perspective = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	w.sun = DirectionalLight3D.new()
	w.sun.shadow_enabled = true
	w.sun.directional_shadow_max_distance = 90
	add_child(w.sun)
	cam = Camera3D.new()
	cam.fov = 75
	cam.far = 1500
	add_child(cam)
	cam.make_current()
	w.player = Pl.new()
	add_child(w.player)
	lands = WLands.new().setup(w)
	if not old:
		add_child(lands)
		growth = WGrowth.new().setup(w)
		add_child(growth)
	var spots := _spots(t)
	var mat := Wasteland.ground_mat()
	for bn in ["ash", "dunes", "forest"]:
		if not spots.has(bn):
			print("VIEWLANDS no spot for ", bn)
			continue
		var p: Vector2 = spots[bn]
		var holder := Node3D.new()
		add_child(holder)
		_ground(t, p, mat, holder)
		var y := t.height_at(p.x, p.y)
		w.player.global_position = Vector3(p.x, y, p.y)
		if bn == "forest":
			_trees(t, p, holder, old)
		if growth != null:
			growth.relay(w.player.global_position)
		for hr in [12.0, 17.4]:
			w.clock = hr
			cam.global_position = Vector3(p.x, y + 1.7, p.y)
			var look := Vector3(p.x + 60, y + 4.0, p.y - 45)
			cam.look_at(look, Vector3.UP)
			_light(bn, hr, old)
			if not old:
				lands._survey(w.player.global_position)
				for i in 30:
					lands._process(10.0)   # (eased all the way)
				_light(bn, hr, old)
				lands._survey(w.player.global_position)
				if bn == "ash":
					# One devil in view, whatever the clock's squares would raise just here
					var now := lands.clock_s()
					var a := Vector2(p.x, p.y) + Vector2(60, -45).normalized() * 55.0
					lands._t = 99.0   # (no survey to clear it again)
					lands.devils = [{"id": "view", "a": a, "d": Vector2(1, 0), "v": 0.0, "t0": now - 30.0, "life": 60.0}]
				for i in 8:
					lands._process(0.25)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var f := "%s_%s_%s.png" % [out, bn, str(hr)]
			get_viewport().get_texture().get_image().save_png(f)
			print("VIEWLANDS ", f)
		holder.queue_free()
	get_tree().quit()


## Open level spots well inside each land, from the same seed the checks use.
func _spots(t: WTerrain) -> Dictionary:
	var spot := {}
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 20000:
		var x := r.randf_range(-1500, 1500)
		var z := r.randf_range(-1500, 1500)
		var bn := t.biome_name(x, z)
		if spot.has(bn) or not bn in ["ash", "dunes", "forest"]:
			continue
		if t.weights(x, z)[WTerrain.BIOMES.find(bn)] < 0.9:
			continue
		spot[bn] = Vector2(x, z)
		if spot.size() == 3:
			break
	return spot


## The land's heights about p, and its tiles laid with the ground's own shader.
func _ground(t: WTerrain, p: Vector2, mat: Material, holder: Node3D) -> void:
	var w1 := WTerrain.N + 1
	if t.h.size() != w1 * w1:
		t.h.resize(w1 * w1)
	var half := WTerrain.N * WTerrain.CELL * 0.5
	var size := WTerrain.TILE_CELLS * WTerrain.CELL
	var ti := int((p.x + half) / size)
	var tj := int((p.y + half) / size)
	var j0 := maxi(0, (tj - 1) * WTerrain.TILE_CELLS - 2)
	var j1 := mini(WTerrain.N, (tj + 2) * WTerrain.TILE_CELLS + 2)
	var i0 := maxi(0, (ti - 1) * WTerrain.TILE_CELLS - 2)
	var i1 := mini(WTerrain.N, (ti + 2) * WTerrain.TILE_CELLS + 2)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			t.h[j * w1 + i] = t._raw(-half + i * WTerrain.CELL, -half + j * WTerrain.CELL)
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var k := Vector2i(ti + di, tj + dj)
			var o: Array = []
			t._tile_arrays(k, 0, o)
			if o.is_empty():
				continue
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o[0], [], {}, WTerrain.LAND_FORMAT)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.material_override = mat
			holder.add_child(mi)


## The forest's own dead trees about p, in clumps as WTrees.woods lays them.
## OLD: the thinner stands of before, every kind mixed in each tile.
func _trees(t: WTerrain, p: Vector2, holder: Node3D, old: bool) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = 7731
	var feet: Array = []
	for c in (9 if old else 20):
		var cc := p + Vector2(rr.randf_range(-90, 90), rr.randf_range(-90, 90))
		for i in (rr.randi_range(8, 16) if old else rr.randi_range(WTrees.STAND_MIN, WTrees.STAND_MAX)):
			var q := cc + (Vector2(rr.randf_range(-1, 1), rr.randf_range(-1, 1)) * 30.0 if old else
				Vector2(rr.randf_range(-1, 1), rr.randf_range(-1, 1)).limit_length(1.0) * 36.0 * sqrt(rr.randf()))
			if q.distance_to(p) < 4.0:
				continue
			feet.append(Vector3(q.x, t.height_at(q.x, q.y), q.y))
	var n := WTrees.plant(w, feet, rr, WTrees.MIX, 0.75, 1.15, 0 if old else WTrees.TILE_KINDS)
	n.reparent(holder)


## The hour's light as Wasteland._apply_time sets it, with the land's own sky and sun laid under it (WLands) and
## its haze over it (WAir.LOOK). OLD: the one sky of 0.44.
func _light(bn: String, clock: float, old: bool) -> void:
	var rise := 6.0
	var down := 18.0
	var sun_ang: float
	if clock >= rise and clock < down:
		sun_ang = (clock - rise) / (down - rise) * PI
	else:
		sun_ang = PI + wrapf(clock - down, 0.0, 24.0) / (24.0 - (down - rise)) * PI
	var day_k := clampf(sin(sun_ang) * 3.0 + 0.3, 0.0, 1.0)
	var dusk_k := clampf(1.0 - absf(sin(sun_ang)) * 4.0, 0.0, 1.0) * clampf(day_k * 2.0, 0.0, 1.0)
	var night_k := 1.0 - day_k
	var blue_k := clampf(night_k * (1.0 - night_k) * 4.0, 0.0, 1.0)
	var sun := w.sun
	sun.rotation = Vector3(-maxf(sin(sun_ang), 0.08) * PI * 0.45 - 0.05, 0.6, 0)
	var sc: Color = Color(1.0, 0.86, 0.68) if old else lands.sun_col
	sun.light_color = sc.lerp(Color(1.0, 0.55, 0.3), dusk_k)
	sun.light_energy = 1.45 * day_k * (1.0 if old else lerpf(1.0, lands.sun_k, 1.0 - dusk_k))
	var top: Color = Wasteland.DAY_TOP if old else lands.top
	var hor: Color = Wasteland.DAY_HORIZON if old else lands.hor
	sky_m.sky_top_color = top.lerp(Wasteland.DUSK_TOP, dusk_k * 0.7).lerp(Wasteland.BLUE_HOUR_TOP, blue_k * 0.8).lerp(Color(0.002, 0.0025, 0.006), night_k * night_k)
	sky_m.sky_horizon_color = hor.lerp(Wasteland.DUSK_HORIZON, dusk_k * 0.9).lerp(Wasteland.BLUE_HOUR_HORIZON, blue_k * 0.7).lerp(Color(0.005, 0.006, 0.01), night_k * night_k)
	sky_m.ground_horizon_color = sky_m.sky_horizon_color
	env.fog_light_color = Color(0.62, 0.55, 0.46).lerp(Color(0.003, 0.004, 0.006), night_k)
	env.fog_density = lerpf(0.0035, 0.016, night_k)
	env.ambient_light_energy = lerpf(0.7 * (1.0 if old else lands.amb), Wasteland.NIGHT_AMBIENT, night_k)
	env.tonemap_exposure = 1.0 if old else lands.exposure(day_k)
	var lk: Dictionary = WAir.LOOK[bn]
	env.fog_light_color = env.fog_light_color.lerp((lk.fog as Color).lerp(env.fog_light_color, 1.0 - day_k), 0.65)
	env.fog_density *= float(lk.thick)
