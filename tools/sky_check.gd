extends SceneTree
## A check for a real renderer (run by tools/sky_check.sh, on Vulkan): the Rust Dunes' sky and haze on the third
## day at two in the afternoon, in rain, with the glow as High has it, and every shader of the game's own drawn
## in view on a card (the weather's flecks, the beacon columns, the sea, fire, heat haze and the rest), so a
## shader that fails to build shows in the log as SHADER ERROR. Then a card that gives back "not a number" is
## put in the sky, with the scrub pass (WScrubPass) off and on: off, the glow spreads it; on, the picture must
## stay as it was without the card.
## Prints SKYCHECK pass=<ready|failed> shaders=<n> bad_off=<pixels changed> bad_on=<pixels changed> nan_left=<n>,
## and how many the old blended card (scrub.gdshader) alone leaves changed.

const W := 480
const H := 270

var env: Environment
var we: WorldEnvironment
var cam: Camera3D
var fx: WScrubPass
var vp: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	# The waste's sky and haze as setup_env and _apply_time make them, on a rainy afternoon in the dunes
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.4, 0.43, 0.48)
	sm.sky_horizon_color = Color(0.72, 0.62, 0.5)
	sm.ground_bottom_color = Color(0.22, 0.2, 0.18)
	sm.ground_horizon_color = sm.sky_horizon_color
	sm.sun_angle_max = 8
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.62, 0.55)
	env.fog_density = 0.0066
	env.fog_sky_affect = 0.6
	env.fog_aerial_perspective = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	we = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	var sa := (14.03 - 6.0) / 12.0 * PI
	sun.rotation = Vector3(-maxf(sin(sa), 0.08) * PI * 0.45 - 0.05, 0.6, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	vp.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.6, 0.45)
	ground.material_override = gm
	vp.add_child(ground)
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.position = Vector3(0, 1.7, 0)
	cam.rotation = Vector3(0.3, -PI * 0.5, 0)   # east, a little up
	vp.add_child(cam)
	cam.current = true
	# Every shader of the game's own, each on a card in view
	var n := 0
	var codes: Array = []
	for dir in ["res://world", "res://scripts"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gdshader"):
				codes.append(load(dir + "/" + f))
	for path in ["res://world/sea.gd", "res://world/fire.gd"]:
		var sc: GDScript = load(path)
		if sc and sc.get_script_constant_map().has("SHADER"):
			var s := Shader.new()
			s.code = sc.get_script_constant_map()["SHADER"]
			codes.append(s)
	for s in codes:
		if not (s is Shader):
			continue
		var m := ShaderMaterial.new()
		m.shader = s
		if s.get_mode() == Shader.MODE_CANVAS_ITEM:
			var cr := ColorRect.new()
			cr.size = Vector2(32, 32)
			cr.position = Vector2(n * 8 % W, H - 32)
			cr.material = m
			vp.add_child(cr)
		elif s.get_mode() == Shader.MODE_SPATIAL:
			var mi := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.6, 0.6)
			mi.mesh = q
			mi.material_override = m
			vp.add_child(mi)
			mi.position = Vector3(6.0, 0.6 + (n % 4) * 0.7, -3.0 + (n / 4) * 0.8)
			mi.rotation.y = PI * 0.5
		n += 1
	# The weather's own flecks, as the rain and the ash draw them
	var flecks: Array = []
	for streak in [true, false]:
		var ps := GPUParticles3D.new()
		ps.amount = 300
		ps.lifetime = 1.0
		var ppm := ParticleProcessMaterial.new()
		ppm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		ppm.emission_box_extents = Vector3(22, 1, 22)
		ppm.direction = Vector3(0.2, -1, 0)
		ppm.initial_velocity_min = 11.0
		ppm.initial_velocity_max = 17.0
		ppm.color = Color(0.7, 0.75, 0.8, 0.5)
		ps.process_material = ppm
		var q := QuadMesh.new()
		q.size = Vector2(0.03, 0.7) if streak else Vector2(0.12, 0.12)
		var m := ShaderMaterial.new()
		m.shader = load("res://world/weather_fleck.gdshader")
		m.set_shader_parameter("streak", streak)
		q.material = m
		ps.draw_pass_1 = q
		ps.position = Vector3(0, 13.7, 0)
		vp.add_child(ps)
		flecks.append(ps)
	fx = WScrubPass.new()
	var comp := Compositor.new()
	comp.compositor_effects = [fx]
	we.compositor = comp
	await _frames(40)
	for ps in flecks:
		ps.visible = false   # (moving flecks would differ from one picture to the next)
	await _frames(4)
	# Clean, with the pass on
	var clean := await _shot()
	# A card that gives back "not a number", up in the sky, with the pass off and then on
	var bad := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(1.0, 1.0)
	bad.mesh = bq
	var bsh := Shader.new()
	bsh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform float z = 0.0;\nvoid fragment() { ALBEDO = vec3(z / z, sqrt(z - 1.0), log(z)); }"
	var bm := ShaderMaterial.new()
	bm.shader = bsh
	bad.material_override = bm
	cam.add_child(bad)
	bad.position = Vector3(0.0, 0.8, -6.0)
	fx.enabled = false
	await _frames(6)
	var off := await _shot()
	# The old screen-wide card (scrub.gdshader) alone, as it was hung on the eye: a blend cannot take a bad pixel back
	var card := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(1, 1)
	card.mesh = cq
	var cm := ShaderMaterial.new()
	cm.shader = load("res://world/scrub.gdshader")
	cm.render_priority = Material.RENDER_PRIORITY_MIN
	card.material_override = cm
	card.extra_cull_margin = 16384.0
	card.position = Vector3(0, 0, -0.5)
	cam.add_child(card)
	await _frames(6)
	var old_card := await _shot()
	card.visible = false
	fx.enabled = true
	await _frames(6)
	var on := await _shot()
	var out := OS.get_environment("SHOT_DIR")
	if out != "":
		clean.save_png(out + "/skycheck_clean.png")
		off.save_png(out + "/skycheck_off.png")
		old_card.save_png(out + "/skycheck_card.png")
		on.save_png(out + "/skycheck_on.png")
	var nan_left := 0
	for y in H:
		for x in W:
			var c := on.get_pixel(x, y)
			if is_nan(c.r) or is_nan(c.g) or is_nan(c.b):
				nan_left += 1
	print("SKYCHECK pass=%s shaders=%d bad_off=%d bad_on=%d nan_left=%d" % ["ready" if fx.ready else ("failed" if fx.failed else "unbuilt"), n, _changed(clean, off), _changed(clean, on), nan_left])
	print("SKYCHECK old_card bad=%d" % _changed(clean, old_card))
	await _resting(clean)
	quit()


## The drifting lights and mist of a land that has none: after crossing from land to land they must draw nothing,
## even with junk in their buffer, as a real card has where nothing was written (this renderer has only zeros).
## And in the marsh they must come back.
func _resting(clean: Image) -> void:
	var air = load("res://world/air.gd").new()   # (by path: named, it is compiled before the autoloads it needs)
	vp.add_child(air)
	air.set_process(false)
	await _frames(2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var shown := 0
	var worst := 0
	for land in ["ash", "dunes", "salt", "basalt", ""]:
		air.land = land
		air._set_drift()
		await _frames(2)
		for ps: CPUParticles3D in [air._drift, air._mist]:
			var base := ps.get_base()
			var junk := PackedFloat32Array()
			junk.resize(RenderingServer.multimesh_get_buffer(base).size())
			for i in junk.size():
				junk[i] = rng.randf_range(-700.0, 700.0)
			RenderingServer.multimesh_set_buffer(base, junk)
			if RenderingServer.multimesh_get_visible_instances(base) != 0:
				shown += 1
		await _frames(2)
		worst = maxi(worst, _changed(clean, await _shot()))
	air.land = "marsh"
	air._set_drift()
	await _frames(4)
	var back := 0
	for ps: CPUParticles3D in [air._drift, air._mist]:
		if RenderingServer.multimesh_get_visible_instances(ps.get_base()) != 0:
			back += 1
	print("SKYCHECK resting particles drawn=%d bad=%d, running again in the marsh=%d of 2" % [shown, worst, back])
	if shown > 0 or worst > 1000 or back < 2:   # (a hundred or two differ from frame to frame on their own; the fault changes most of the picture)
		print("SKYCHECK FAIL particles at rest are drawn (see Game._still_particles)")
	air.queue_free()


func _frames(k: int) -> void:
	for i in k:
		await process_frame
	await RenderingServer.frame_post_draw


func _shot() -> Image:
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


## How many pixels differ by more than a little, outside the small middle where the bad card itself stands.
func _changed(a: Image, b: Image) -> int:
	var k := 0
	for y in H:
		for x in W:
			if absi(x - W / 2) < 50 and absi(y - (H / 2 - 40)) < 50:
				continue
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.15:
				k += 1
	return k
