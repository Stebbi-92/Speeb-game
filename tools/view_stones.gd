extends Node3D
## Pictures of each launch land's own stone and hour, without raising a world: the land's ground hue, its painted
## rocks (WDress.land_stone), the dunes' wind-cut stones (WLandMarks), under the land's sky at an hour (WLands.SKY
## and HOURS, mixed as Wasteland._apply_time mixes them, roughly). Run under a real renderer:
##   xvfb-run godot --path . --resolution 1280x720 res://tools/view_stones.tscn   (OUT=/tmp/stones, LAND=dunes, HOUR=dusk)
## Writes OUT_<land>_<hour>.png.

const GROUND := {"ash": Color("8a7f72"), "dunes": Color("c2693a"), "forest": Color("5e6a5a")}

var cam: Camera3D
var frames := 0
var land := "dunes"
var hour := "noon"


func _ready() -> void:
	land = OS.get_environment("LAND") if OS.get_environment("LAND") != "" else "dunes"
	hour = OS.get_environment("HOUR") if OS.get_environment("HOUR") != "" else "noon"
	var w := self
	var sky_d: Dictionary = WLands.SKY[land]
	var hr: Dictionary = WLands.HOURS[land]
	var low := 0.0 if hour == "noon" else 0.6
	var top: Color = sky_d.top
	var hor: Color = sky_d.hor
	var sun_c: Color = sky_d.sun
	if hour == "dawn":
		top = top.lerp(hr.dawn_top, low * 0.7)
		hor = hor.lerp(hr.dawn_hor, low * 0.9)
		sun_c = sun_c.lerp(hr.dawn_sun, low)
	elif hour == "dusk":
		top = top.lerp(hr.dusk_top, low * 0.7)
		hor = hor.lerp(hr.dusk_hor, low * 0.9)
		sun_c = sun_c.lerp(hr.dusk_sun, low)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = top
	sm.sky_horizon_color = hor
	sm.ground_horizon_color = hor
	sm.ground_bottom_color = GROUND[land]
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7 * float(sky_d.amb)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = float(sky_d.exp)
	env.fog_enabled = true
	env.fog_light_color = hor.lerp(Color(0.86, 0.76, 0.62), 0.6 if hour == "dawn" else 0.0)
	env.fog_density = 0.0035 + (float(hr.mist) if hour == "dawn" else 0.0)
	env.fog_aerial_perspective = 0.5
	if hour == "dawn":
		env.fog_height = -1.5
		env.fog_height_density = float(hr.mist) * 18.0
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85 if hour == "noon" else -0.12, 0.6 if hour != "dawn" else -2.4, 0)
	sun.light_color = sun_c
	sun.light_energy = 1.45 * (float(sky_d.sun_k) if hour == "noon" else 0.7)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200.0
	w.add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	floor_.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = GROUND[land]
	fm.roughness = 0.95
	floor_.material_override = fm
	w.add_child(floor_)
	# The land's rocks, as WDress.cover lays them, each in the land's own paint
	var rr := RandomNumberGenerator.new()
	rr.seed = 3
	var kinds: Array = ["rock_07", "namaqualand_boulder_05", "moon_rock_02"] if land != "forest" else ["namaqualand_boulder_02", "rock_07"]
	for i in 9:
		var model: String = kinds[i % kinds.size()]
		var mt := WDress._mesh_of("scan", model)
		var mi := MeshInstance3D.new()
		mi.mesh = mt[0]
		mi.material_override = WDress.land_stone(land, model, mt[0])
		var s := rr.randf_range(1.6, 3.4)
		mi.transform = Transform3D(Basis(Vector3.UP, rr.randf() * TAU).scaled(Vector3.ONE * s), Vector3(rr.randf_range(-9, 9), -0.05, -rr.randf_range(4, 18))) * (mt[1] as Transform3D)
		w.add_child(mi)
	# The dunes' wind-cut stones, a cluster further off
	if land == "dunes":
		var mat := WLandMarks.stone_paint()
		var spots := [[Vector3(-14, -0.6, -48), 0, 12.0], [Vector3(6, -0.6, -60), 1, 17.0], [Vector3(24, -0.6, -44), 2, 8.0], [Vector3(-34, -0.6, -66), 0, 9.0], [Vector3(40, -0.6, -80), 1, 14.0]]
		for sp in spots:
			var mi := MeshInstance3D.new()
			mi.mesh = WLandMarks.mesh(int(sp[1]))
			mi.material_override = mat
			var h: float = sp[2]
			var r: float = h * float(WLandMarks.SIZES[int(sp[1])][2])
			mi.transform = Transform3D(Basis(Vector3.UP, rr.randf() * TAU).scaled(Vector3(r, h, r)), sp[0])
			w.add_child(mi)
	cam = Camera3D.new()
	cam.fov = 62
	w.add_child(cam)
	cam.position = Vector3(0, 1.7, 6)
	cam.look_at(Vector3(0, 3.5 if land == "dunes" else 1.0, -30))


func _process(_delta: float) -> void:
	frames += 1
	if frames == 12:
		var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/stones"
		get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [out, land, hour])
		print("STONES ", land, " ", hour)
		get_tree().quit()
