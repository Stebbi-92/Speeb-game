extends Node3D
## Picture aid: the ground's own shader on each of the Ash Plains, the Rust Dunes and the Dead Forest, dry on the
## left and soaked after rain on the right (WWeather.wet), at noon, without raising a world. Run under a real renderer:
##   xvfb-run godot --path . --resolution 1600x900 res://tools/view_wet.tscn
## OUT (default /tmp/wet), LANDS (some of "ash dunes forest"). Writes OUT_<land>.png.

var cam: Camera3D
var _lands := ["ash", "dunes", "forest"]
var _i := 0
var _t := 0
var _out := ""


func _ready() -> void:
	_out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/wet"
	if OS.get_environment("LANDS") != "":
		_lands = Array(OS.get_environment("LANDS").split(" "))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.45, 0.6)
	sm.sky_horizon_color = Color(0.7, 0.7, 0.68)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.5, 2.6, 0)
	sun.light_energy = 1.2
	add_child(sun)
	for li in _lands.size():
		for side in 2:
			var m: ShaderMaterial = load("res://levels/wasteland.gd").ground_mat()
			m.set_shader_parameter("wet", float(side))
			m.set_shader_parameter("wet_slow", float(side))
			var mi := MeshInstance3D.new()
			mi.mesh = _patch(WTerrain.BIOMES.find(_lands[li]), WTerrain.BIOME_COLORS[_lands[li]])
			mi.material_override = m
			mi.position = Vector3(li * 60.0 + (side - 0.5) * 12.0, 0, 0)
			add_child(mi)
	cam = Camera3D.new()
	cam.fov = 55
	add_child(cam)
	_aim()


## A flat 12 m square of one land, its weights in CUSTOM0/1 as the terrain lays them (WTerrain.LAND_FORMAT).
func _patch(bi: int, col: Color) -> ArrayMesh:
	var n := 25
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var c0 := PackedByteArray()
	var c1 := PackedByteArray()
	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			verts.append(Vector3(i * 0.5 - 6.0, 0, j * 0.5 - 6.0))
			norms.append(Vector3.UP)
			cols.append(col)
			for c in 8:
				(c0 if c < 4 else c1).append(255 if c == bi else 0)
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, WTerrain.LAND_FORMAT)
	return am


func _aim() -> void:
	var base := Vector3(_i * 60.0, 0, 0)
	cam.position = base + Vector3(0, 4.5, 10.0)
	cam.look_at(base + Vector3(0, 0, -1.0))


func _process(_d: float) -> void:
	_t += 1
	if _t < 20:
		return
	var f := "%s_%s.png" % [_out, _lands[_i]]
	get_viewport().get_texture().get_image().save_png(f)
	print("WETSHOT ", f)
	_t = 0
	_i += 1
	if _i >= _lands.size():
		get_tree().quit()
		return
	_aim()
