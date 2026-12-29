extends Node3D
## The Sweetwater Mariachi alone in a lit studio, posed at moments of a song, saved as pictures (a check of how
## their instruments look and how they play them). Run under a display:
##   xvfb-run godot --path . --fixed-fps 60 --resolution 1280x720 tools/band_studio.tscn -- out=/tmp/band seed=7

var band: Array = []
var cam: Camera3D
var out := "/tmp/band"
var song: Dictionary
var tl: Dictionary


func _ready() -> void:
	var seed := 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("seed="):
			seed = int(a.substr(5))
	var top := self
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.1, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.5)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	top.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	top.add_child(sun)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.6, 0.3)
	fire.light_energy = 3.0
	fire.omni_range = 14.0
	fire.position = Vector3(0, 1.2, 0)
	top.add_child(fire)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.4, 0.3, 0.22)
	ground.material_override = gm
	top.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 50
	top.add_child(cam)
	band = WRoadshow.make_band(top)
	for i in band.size():
		var a := PI * 0.5 + (i - 2.5) * 0.24
		var p := Vector3(cos(a) * WRoadshow.RING, 0, sin(a) * WRoadshow.RING)
		var f: Dictionary = band[i]
		(f.fig as Node3D).position = p
		f.yaw = atan2(-p.x, -p.z)
	song = WBandSong.compose(seed, "Cinderwick", ["Maud"], "")
	tl = WBandLook.timeline(song)
	print("STUDIO song=", song.title, " kind=", song.kind)
	_run.call_deferred()


func _when(voice: String, after := 0.0) -> float:
	var st: PackedFloat32Array = tl[voice][0]
	for i in st.size():
		if st[i] >= after and i + 2 < st.size():
			return st[i + 1] + 0.05
	return after


## A moment one voice plays with the other quiet for a second and a half either side.
func _alone(voice: String, quiet: String, after: float) -> float:
	var st: PackedFloat32Array = tl[voice][0]
	var qs: PackedFloat32Array = tl[quiet][0]
	var qd: PackedFloat32Array = tl[quiet][1]
	for i in st.size():
		var t := st[i] + 0.05
		if t < after:
			continue
		var clear := true
		for j in qs.size():
			if qs[j] < t + 1.5 and qs[j] + qd[j] > t - 1.5:
				clear = false
				break
		if clear:
			return t
	return _when(voice, after)


func _pose_for(mode: String, t0: float, frames: int) -> void:
	var beat: float = float(song.step) * (3.0 if song.style == "son" else 2.0)
	for k in frames:
		var t := t0 + k / 60.0
		for f in band:
			WBandLook.pose(f, mode, t, tl, beat, 1.0 / 60.0, t)
		await get_tree().process_frame


func _shot(name: String, eye: Vector3, at: Vector3) -> void:
	cam.position = eye
	cam.look_at(at)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, name])
	print("STUDIO shot ", name)


func _run() -> void:
	var c := Vector3(0, 1.2, WRoadshow.RING)   # the band's middle
	var front := Vector3(0, 1.6, WRoadshow.RING - 4.2)
	# A verse: the violins have the tune, the trumpets wait
	var tv := _when("vln1", 4.0)
	await _pose_for("play", tv - 1.0, 60)
	await _shot("verse", front, c)
	await _shot("violin", _near(2, 1.3, 0.25), _member(2) + Vector3(0, 1.35, 0))
	await _shot("guitars", _near(4.5, 1.9, 0.0), _member(4) + Vector3(0.6, 1.1, 0))
	# The chorus: trumpets up
	var tc := _alone("tpt1", "vln1", tv + 4.0)
	await _pose_for("play", tc - 1.0, 60)
	await _shot("chorus", front, c)
	await _shot("trumpets", _near(0.5, 1.6, 0.2), _member(0).lerp(_member(1), 0.5) + Vector3(0, 1.45, 0))
	# The bow at the end, and the road
	await _pose_for("bow", 0.0, 70)
	await _shot("bow", front, c)
	await _pose_for("walk", 0.0, 30)
	for f in band:
		(f.fig as Node3D).rotation.y = PI * 0.5
	await get_tree().process_frame
	await _shot("road", c + Vector3(3.5, 0.6, 1.5), c + Vector3(0, -0.1, 0))
	get_tree().quit()


func _member(i: int) -> Vector3:
	return (band[i].fig as Node3D).position


## A spot to look at member(s) i from: in front of them, at this distance and height, a little to one side.
func _near(i: float, dist: float, side: float) -> Vector3:
	var a := floori(i)
	var b := mini(a + 1, band.size() - 1)
	var p := _member(a).lerp(_member(b), i - a)
	var to_fire := -p.normalized()
	return p + to_fire * dist + Vector3(0, 1.45, 0) + to_fire.cross(Vector3.UP) * side
