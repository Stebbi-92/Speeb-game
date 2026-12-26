class_name WastelandTests
extends Wasteland
## The waste's test hooks: every debug_* the headless checks call (tools/test.sh: call=debug_x). Moved out
## of world/wasteland.gd word for word (tools/split_tests.py); levels/wasteland.gd extends this, so each still
## sees all of Wasteland as its own. Nothing here runs in play: the game never calls a debug_* itself.
## New test hooks go here, not in wasteland.gd.


## Testing aid: embers drift toward the tracked goal when it is far, and stop near it.
func debug_embers() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	quests.tracked = "main"
	var q: Dictionary = quests.quests["main"]
	var t = quests.target_of(q)
	player.weapon._quiet = 99.0   # long since the last shot
	player.global_position = t + Vector3(200, 0, 0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 1.0
	await get_tree().create_timer(1.2).timeout
	var far_on: bool = _embers != null and _embers.emitting
	var toward: bool = _embers != null and _embers.direction.dot(Vector3(-1, 0, 0)) > 0.95
	player.global_position = t + Vector3(10, 0, 0)
	player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 1.0
	await get_tree().create_timer(1.2).timeout
	print("EMBERS far=%s toward=%s near_off=%s" % [far_on, toward, not _embers.emitting])
	get_tree().quit()


## Test: the map is black till walked, the sea and its isles too; a lit beacon shows the land about it;
## an older map's known ground carries over.
func debug_fog() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var il: Dictionary = terrain.isles[0]
	var isle_dark := not is_revealed(Vector3(il.c.x, 0, il.c.y))
	var known := 0
	for v in revealed:
		known += int(v != 0)
	var little := known < revealed.size() / 10
	var bp: Vector3 = beacon_nodes[3].pos
	var far_side := bp + Vector3(400, 0, 0)
	var before := is_revealed(far_side)
	if not 3 in lit:
		lit.append(3)
	reveal_lit()
	var after := is_revealed(far_side)
	revealed.fill(0)
	var old := PackedByteArray()
	old.resize(256 * 256)
	old.fill(1)
	_reveal_from(old, 256, WPlaces.HALF)
	var carried := is_revealed(Vector3(1500, 0, -1500)) and not is_revealed(Vector3(3000, 0, 3000))
	print("FOG isle_dark=%s little=%s beacon=%s carried=%s" % [isle_dark, little, (not before) and after, carried])
	get_tree().quit()


func debug_dream() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var before := 0
	for v in revealed:
		before += int(v != 0)
	var seen := _dream_reveal(player.global_position)
	var after := 0
	for v in revealed:
		after += int(v != 0)
	var again := _dream_reveal(player.global_position)
	print("DREAM seen=%s grew=%s next_differs=%s" % [seen, after > before, again != seen])
	get_tree().quit()


## Testing aid: says what the waste holds, then leaves.
func debug_report() -> void:
	print("WASTE nodes=%d ruins=%d crates=%d people=%d quests=%d offers=%d pos=%s y=%.1f clock=%.2f" % [nodes.size(), ruins.size(), crates.size(), people.size(), quests.quests.size(), quests.offers.size(), str(player.global_position), terrain.height_at(player.global_position.x, player.global_position.z), clock])
	print("WASTE objective: ", hud.objective.text.replace("\n", " | "))
	save_all()
	get_tree().quit()


## Testing aid: walks the survivor through a day's work and prints what came of each step.
func debug_play() -> void:
	var c := gpos(WPlaces.spos("cinderwick"))
	player.place(c + Vector3(0, 0.5, 6), 0.0)
	await get_tree().create_timer(1.5).timeout
	print("PLAY at cinderwick, main stage ", quests.main_stage(), " visited ", visited.keys())
	for o in quests.talk_options("maud"):
		print("PLAY maud option: ", o[0])
		o[1].call()
	await get_tree().create_timer(0.5).timeout
	print("PLAY main stage ", quests.main_stage(), " beacon oil ", inv.count("beacon_oil"))
	var offer: Array = quests.offers.get("cinderwick", [])
	if not offer.is_empty():
		quests.accept(offer[0])
		await get_tree().create_timer(0.3).timeout
		print("PLAY accepted: ", offer[0].title, " / active ", quests.active().size())
	var nd: Dictionary = nodes[nodes.size() - 1]
	_gather(nd.id)
	await get_tree().create_timer(0.3).timeout
	print("PLAY gathered from ", nd.kind, ": pack ", inv.to_data().filter(func(x): return x != null))
	inv.add("wood", 40)
	inv.add("cloth", 5)
	var spot := gpos(Vector2(c.x + 70, c.z + 30))
	player.place(spot + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	builder._rq_build(1, "floor", Vector3(floorf(spot.x / 3) * 3 + 1.5, spot.y + 0.2, floorf(spot.z / 3) * 3 + 1.5), 0.0)
	builder._rq_build(1, "wall", Vector3(floorf(spot.x / 3) * 3 + 1.5, spot.y, floorf(spot.z / 3) * 3), 0.0)
	builder._rq_build(1, "chest", spot + Vector3(4, 0, 4), 0.0)
	await get_tree().create_timer(0.3).timeout
	print("PLAY pieces ", pieces.size(), " containers ", containers.keys())
	var cid: String = crates.keys()[0]
	_rq_open(1, cid)
	await get_tree().create_timer(0.3).timeout
	print("PLAY crate ", cid, " holds ", containers.get(cid))
	_rq_take(1, cid, 0)
	await get_tree().create_timer(0.3).timeout
	clock = 19.99
	await get_tree().create_timer(1.0).timeout
	_wave_t = 0.0
	await get_tree().create_timer(2.0).timeout
	print("PLAY night=", night, " forms=", alive_count())
	_w_vigil(0, 3.0)
	await get_tree().create_timer(5.0).timeout
	print("PLAY lit ", lit, " main stage ", quests.main_stage())
	save_all()
	print("PLAY saved; world file ", FileAccess.file_exists(world_path(slot)))
	get_tree().quit()


## Testing aid: keeps a vigil at the first beacon, then reports what was kept from the last visit.
func debug_vigil() -> void:
	print("VIGIL loaded: day %d clock %.1f pieces %d main stage %d pack %s" % [day, clock, pieces.size(), quests.main_stage(), inv.to_data().filter(func(x): return x != null)])
	player.place(beacon_nodes[0].pos + Vector3(0, 2.5, 8), 0.0)
	await get_tree().create_timer(1.0).timeout
	_beacon_touched(0)
	await get_tree().create_timer(0.5).timeout
	vigils[0] = 2.0
	await get_tree().create_timer(4.0).timeout
	print("VIGIL lit ", lit, " main stage ", quests.main_stage(), " forms ", alive_count(), " safe ", safe_at(player.global_position))
	get_tree().quit()


## Testing aid (first hour): a new pilgrim keeps the first vigil standing still, healed as they go: how
## many forms come, how many at once, how soon the first reaches the bowl, and the harm a keeper who
## never fights back would take. A measure of the first fight, not a pass or fail.
func debug_firstvigil() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Engine.time_scale = 2.0
	var b: Vector3 = beacon_nodes[0].pos
	player.place(b + Vector3(0, 2.5, 6), 0.0)
	await get_tree().create_timer(1.0).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	inv.add("beacon_oil", 1)
	_beacon_touched(0)
	var t0 := Time.get_ticks_msec()
	var seen := {}
	var most := 0
	var first_reach := -1.0
	var harm := 0.0
	while vigils.has(0) and (Time.get_ticks_msec() - t0) / 1000.0 * 2.0 < 400.0:
		var gs := (Time.get_ticks_msec() - t0) / 1000.0 * 2.0
		var now := 0
		for e in enemies:
			if is_instance_valid(e) and e.is_alive():
				now += 1
				seen[e.get_instance_id()] = e.kind
				if first_reach < 0.0 and e.global_position.distance_to(player.global_position) < 4.0:
					first_reach = gs
		most = maxi(most, now)
		if player.health < player.max_health:
			harm += player.max_health - player.health
			player.health = player.max_health
		await get_tree().create_timer(0.25).timeout
	var kinds := {}
	for k in seen.values():
		kinds[k] = int(kinds.get(k, 0)) + 1
	print("FIRSTVIGIL lasted=%.0fs lit=%s came=%d most_at_once=%d first_reach=%.0fs harm=%.0f kinds=%s" % [(Time.get_ticks_msec() - t0) / 1000.0 * 2.0, 0 in lit, seen.size(), most, first_reach, harm, kinds])
	Engine.time_scale = 1.0
	get_tree().quit()


## Testing aid: stands at the south gate of Cinderwick, then opens the map, then the talk of its elder.
func debug_show() -> void:
	print("UI size ", ui.size, " compass ", ui._compass.get_global_rect(), " clock ", ui._clock.get_global_rect(), " root ", hud.root.size)
	var c := gpos(WPlaces.spos("cinderwick"))
	player.place(c + Vector3(0, 0.5, 44), 0.0)
	reveal_place(WPlaces.spos("cinderwick"), 260.0)
	await get_tree().create_timer(7.0).timeout
	ui.open_map()
	await get_tree().create_timer(5.0).timeout
	ui.close_all()
	ui.open_dialogue("maud")
	await get_tree().create_timer(5.0).timeout
	ui.close_all()
	clock = 22.0
	player.place(beacon_nodes[0].pos + Vector3(0, 1.0, 30), 0.0)
	lit.append(0)
	_light_beacon(0, true)


func debug_mapshot() -> void:
	reveal_place(WPlaces.spos("cinderwick"), 300.0)
	reveal_place(WPlaces.bpos(0), 120.0)
	visited["cinderwick"] = true
	ui.open_map()


func debug_talkshot() -> void:
	player.place(people.maud.pos + Vector3(0, 0.5, 3), 0.0)
	ui.open_dialogue("maud")


func debug_facetalk() -> void:
	var m: Vector3 = people.maud.pos
	var e: Dictionary = people.maud
	var off := Vector3(1.6, 0, 0).rotated(Vector3.UP, float(e.yaw) + 1.2)
	player.place(m + off + Vector3(0, 0.3, 0), atan2(off.x, off.z))
	player.pitch = -0.05
	await get_tree().create_timer(0.5).timeout
	ui.open_dialogue("maud")
	await get_tree().create_timer(0.3).timeout
	ui._frame.visible = false
	await get_tree().create_timer(0.6).timeout
	var to: Vector3 = player.global_position - e.node.global_position
	print("FACE yaw0 %.2f now %.2f want %.2f mouth %.2f" % [e.yaw, e.node.rotation.y, atan2(to.x, to.z), e.fig._mouth.scale.y])
	ui.close_all()
	await get_tree().create_timer(3.5).timeout
	print("BACK now %.2f yaw0 %.2f mouth %.2f" % [e.node.rotation.y, e.yaw, e.fig._mouth.scale.y])


## Testing aid for updates (tools/update_test.sh): on version WANT, says what it runs on and ends; on any
## other, looks for the newest release, fetches it and restarts onto it.
func debug_updtest() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	var want := OS.get_environment("WANT")
	if Updater.current == want:
		var from := {}
		for n in Updater.parts_from:
			from[str(n).get_slice("-", 4)] = "install" if Updater.parts_from[n] == "install" else "fetched"
		print("UPDTEST on %s code_pack=%s parts=%s missing=%d" % [Updater.current, Updater.on_code_pack, from, Updater.parts_missing.size()])
		print("UPDTEST leftovers=%s" % DirAccess.dir_exists_absolute(Updater.INSTALL_DIR))
		print("UPDTEST folk %s" % ("ok" if people.has("maud") and people.maud.fig != null else "missing"))
		# tools/update_test.sh's voices case: recorded lines (fake.v<k>, "line <n>") came in the voice parts
		var heard := 0
		for k in 20:
			if WVoices.clip("fake.v%d" % (k * 3), "line %d" % (k * 2)) != null:
				heard += 1
		print("UPDTEST voices %d/20" % heard)
		get_tree().quit()
		return
	Updater.check()
	await Updater.checked
	print("UPDTEST from %s: latest=%s can_patch=%s whole=%s size=%d queue=%s" % [Updater.current, Updater.latest.get("version", ""), Updater.can_patch, Updater.can_reinstall, int(Updater.latest.get("pack_size", 0)), ",".join(Updater._queue.map(func(q): return str(q.dest).get_file()))])
	if Updater.can_reinstall:
		print("UPDTEST whole game %d bytes" % int(Updater.latest.get("zip_size", 0)))
		Updater.download_install()
	elif not Updater.can_patch:
		get_tree().quit()
		return
	else:
		Updater.download()
	# The clean-up runs half a minute after start and on each return to the title, so on a real line it
	# meets the download half done: run it all through this one too (a test download is over in seconds)
	Updater.progress.connect(func(_d, _t): Updater.mark_booted())
	var r = await Updater.finished
	print("UPDTEST fetched ok=%s %s" % [r[0], r[1]])
	if r[0]:
		Updater.restart()
	else:
		get_tree().quit()


## Testing aid: the village elder and the folk about her, seen face on, saved to SHOT_OUT (a picture of how
## the villagers are drawn).
func debug_folkshot() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	var e: Dictionary = people.maud
	var off := Vector3(3.2, 0, 0).rotated(Vector3.UP, float(e.yaw) + 1.3)
	player.place(e.pos + off + Vector3(0, 0.3, 0), atan2(off.x, off.z))
	player.pitch = -0.08
	await get_tree().create_timer(4.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()


## Testing aid: cuttable dead trees wear nothing stuck on (no red band, no notch box), the fire hound
## wears its own head, and a red dot shows only down the sight.
func debug_glitchfix() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	var trees := 0
	var stray := 0
	for nd in nodes:
		if nd.kind != "tree" or not is_instance_valid(nd.node):
			continue
		trees += 1
		for mi in nd.node.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh is BoxMesh or (mi as MeshInstance3D).mesh is CylinderMesh:
				stray += 1
	var e := LesserSpeeb.new().setup(Game.lesser.keys()[3], "boss_ash", self)
	add_child(e)
	e.global_position = player.global_position + Vector3(0, 0, -14)
	await get_tree().create_timer(0.5).timeout
	var own: bool = e._sk == "boss_ash" and not e.head.visible
	e.queue_free()
	var g: String = player.weapon.gun()
	var am: Dictionary = Game.arms_now()
	if not am.has("mounts") or not (am.mounts is Dictionary):
		am["mounts"] = {}
	am.mounts[g] = ["holo"]
	player.weapon.refinish()
	player.weapon._aim = 0.0
	player.weapon._show_dots()
	var dots: Array = player.weapon._dots
	var hip := dots.any(func(q): return q.visible)
	player.weapon._aim = 1.0
	player.weapon._show_dots()
	var aimed := not dots.is_empty() and dots.all(func(q): return q.visible)
	player.weapon._aim = 0.0
	# A wall right ahead draws the gun back; with it gone the gun comes forward again
	var cam: Camera3D = player.cam
	var wall := StaticBody3D.new()
	var wcs := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(3, 3, 0.2)
	wcs.shape = wb
	wall.add_child(wcs)
	add_child(wall)
	wall.global_transform = Transform3D(cam.global_transform.basis, cam.global_position - cam.global_transform.basis.z * 0.45)
	await get_tree().create_timer(0.8).timeout
	var tucked: bool = player.weapon._tuck > 0.6
	wall.queue_free()
	await get_tree().create_timer(0.8).timeout
	var back: bool = player.weapon._tuck < 0.05
	print("GLITCHFIX trees=%s stray=%d hound_own_head=%s dots=%s hip=%s aimed=%s tucked=%s back=%s" % [trees > 0, stray, own, not dots.is_empty(), hip, aimed, tucked, back])
	get_tree().quit()


## Testing aid: one's own arms reach each gun's grip and fore-end (or its magazine, mid-reload), the SMG's
## cocking handle goes back and up and is slapped home, and a cigarette lights and burns while the gun is held.
func debug_hands() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	var arms: Arms = player.weapon
	var h: FPHands = arms.hands
	var far := []
	var n := 0
	for g in ArmsDB.GUNS:
		if not arms._st.has(g):
			arms._st[g] = {"mag": 5, "reserve": 10}
		arms.guns = [g, arms.guns[1]]
		arms.cur = 0
		arms._show_model()
		for k in [-1.0, 0.3]:
			arms._reloading = k >= 0.0
			if k >= 0.0:
				arms._reload_pose(k, 1.0)
			for i in 3:
				await get_tree().process_frame
			var p := arms.hand_pose()
			if not FPHands.SHOWN:
				h.debug_pose = "hip"   # drawn only for this check while the arms are off
				await get_tree().process_frame
				h.debug_pose = ""
			if p.is_empty():
				far.append(g + ":none")
				continue
			for sd in ["R", "L"]:
				var d: Dictionary = h._side[sd]
				var w: Vector3 = h._sk.global_transform * h._sk.get_bone_global_pose(d.wrist).origin
				var palm: Vector3 = w + h._sk.global_transform.basis * (h._sk.get_bone_global_pose(d.wrist).basis.orthonormalized() * (d.palm as Vector3))
				# The palm's middle within a few centimetres of where it was sent (the magazine may drop out of reach).
				# Only while the arms are drawn: with them off (since 2026-11-23) they are posed for one frame for this
				# check alone, and their reach then wanders a few centimetres from run to run (the autoshotgun's left
				# hand at its reload 13 to 21 cm), which no player sees
				if FPHands.SHOWN and palm.distance_to(p[sd].at) > (0.04 if k < 0.0 else 0.12):
					far.append("%s:%s%s:%.2f" % [g, sd, "" if k < 0.0 else "@rl", palm.distance_to(p[sd].at)])
		arms._reloading = false
		arms._reload_rest(1.0)
		n += 1
	# The SMG worked as its makers meant: back and up, the magazine changed, slapped home
	arms.guns = ["smg", arms.guns[1]]
	arms._show_model()
	var rig: bool = arms._model.has_meta("rig")
	arms._reload_pose(0.3, 1.0)
	var locked: bool = arms._handle_back > 0.95 and arms._handle_up > 0.95
	arms._reload_pose(0.9, 1.0)
	var home: bool = arms._handle_back < 0.05 and arms._handle_up < 0.05
	arms._reload_rest(1.0)
	# The belt gun moves as it was made to, our arms following its own; the revolver's crane swings out
	arms.guns = ["lmg", arms.guns[1]]
	arms._show_model()
	var lp := arms.hand_pose()
	var anim: bool = arms._model.has_meta("anim") and lp.has("R") and (lp.R as Dictionary).has("S")
	arms.guns = ["revolver", arms.guns[1]]
	arms._show_model()
	arms._reloading = true
	arms._reload_pose(0.4, 1.0)
	# A gun's own motion steps once a frame from the gun's own tick (0.40), not from the arms' posing, which is off
	# while the arms are not drawn: step it for this moment as the next frame would
	arms._anim_frame = -1
	arms._anim_sync()
	var rsk: Skeleton3D = arms._model.get_meta("anim_sk") if arms._model.has_meta("anim_sk") else null
	var crane := false
	if rsk:
		var cb := rsk.find_bone("Extractor_03")
		crane = cb >= 0 and rsk.get_bone_pose_rotation(cb).angle_to(rsk.get_bone_rest(cb).basis.get_rotation_quaternion()) > 1.0
	arms._reloading = false
	arms._reload_rest(1.0)
	# A cigarette, lit with the gun in hand
	inv.add("cigarettes", 3)
	inv.add("lighter", 1)   # something to light it with
	var lit := smoke("cigarettes")
	var twice := smoke("cigarettes")
	await get_tree().create_timer(1.0).timeout
	var burning: bool = smoking != null and smoking.lit and smoking.left < WSmoke.BURN and inv.count("cigarettes") == 2
	print("HANDS guns=%d far=%s smg_rig=%s locked=%s home=%s anim=%s crane=%s cig=%s once=%s burning=%s seen=%s" % [n, far, rig, locked, home, anim, crane, lit, not twice, burning, _smoking_now()])
	get_tree().quit()


## Testing aid: the bodies Steve fetched stand, move and are their right size: the Hollow, Saltbone,
## Salt Rifle and Deacon on their new bodies, the Ash Weaver's spider and the Tusker's boar in its own coat.
func debug_newbodies() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var out: Array = []
	var i := 0
	for k in ["hollow", "saltbone", "saltrifle", "deacon"]:
		var at: Vector3 = player.global_position + f * 14.0 + f.cross(Vector3.UP) * (i - 2) * 4.0
		at.y = terrain.height_at(at.x, at.z) + 1.0
		i += 1
		var e := spawn_at(k, at)
		e.set_physics_process(false)
		await get_tree().create_timer(0.6).timeout
		var root: Node3D = e._fb if e._fb else e._scan
		var tall := 0.0
		var low := 1e9
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if not (mi as MeshInstance3D).is_visible_in_tree():
				continue
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			tall = maxf(tall, ab.end.y)
		var ap: AnimationPlayer = e._fb.anim if e._fb else e._scan_anim
		var moving: bool = ap != null and ap.is_playing() and ap.current_animation != ""
		if e._fb and e._fb.form:
			moving = e._fb.form.posed > 0   # drawn in code: posed by its own gaits
		var weapons := 0
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh and "Weapons" in (mi as MeshInstance3D).mesh.resource_name:
				weapons += 1
		if e._fb and e._fb.form and str(e._fb.form._d.get("weapon", "")) in ["pick", "sword"]:
			weapons += 1   # drawn in code, holding its own
		out.append("%s=%s,%s%s" % [k, "moves" if moving else "still", "ok" if tall > e.global_position.y else "flat", ",own_arms" if weapons > 0 else ""])
		e.queue_free()
	var b := _w_beast(990001, "tusker", player.global_position + f * 10.0)
	await get_tree().create_timer(0.5).timeout
	var fur := false
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).get_surface_override_material(0) is ShaderMaterial:
			fur = true
	var g0: String = b._gait
	b._clips = b._clips   # (the gait follows the pace each frame)
	var gaits := {}
	for pace in [0.0, 1.5, 4.0, 8.0]:
		var gg: String = b._clips.idle if pace < 0.3 else (b._clips.walk if pace < 2.5 else (b._clips.trot if pace < 5.5 else b._clips.run))
		gaits[gg] = true
	var long := 0.0
	var ab2 := AABB()
	var first := true
	for mi in b.find_children("*", "MeshInstance3D", true, false):
		var a2: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		ab2 = a2 if first else ab2.merge(a2)
		first = false
	print("NEWBODIES %s tusker fur=%s gait=%s gaits=%d" % [" ".join(out), fur, g0.get_slice("|", 1), gaits.size()])
	get_tree().quit()


func debug_nightshot() -> void:
	clock = 22.0
	night = true
	lit.append(0)
	_light_beacon(0, true)
	player.place(beacon_nodes[0].pos + Vector3(0, 1.0, 34), 0.0)
	player.pitch = 0.15


## Testing aid (with a screen): the open waste at night, far from any fire.
func debug_darkshot() -> void:
	clock = 22.0
	night = true
	_apply_time(true)
	player.pitch = 0.0


func debug_coop_host() -> void:
	var am: Dictionary = Game.arms_now()
	if not am.has("mounts") or not (am.mounts is Dictionary):
		am["mounts"] = {}
	am.mounts[player.weapon.gun()] = ["red_dot", "ext_mag"]
	var p := gpos(WPlaces.spos("cinderwick")) + Vector3(80, 0, 20)
	builder._rq_build(1, "chest", p, 0.0)
	_w_vigil_end(0, true)
	await get_tree().create_timer(12.0).timeout
	print("HOST pieces %d lit %s avatars %d foes %d quests %d" % [pieces.size(), lit, avatars.size(), foes.size(), quests.active().size()])


func debug_coop_join() -> void:
	await get_tree().create_timer(8.0).timeout
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	print("JOIN ready %s uid %s day %d pieces %d lit %s main %d offers %d" % [ready_world, world_uid, day, pieces.size(), lit, quests.main_stage(), quests.offers.size()])
	var cid: String = crates.keys()[3]
	_search(cid)
	await get_tree().create_timer(3.0).timeout
	print("JOIN crate ", containers.get(cid))
	shared("_rq_take", [Net.me(), cid, 0])
	await get_tree().create_timer(3.0).timeout
	print("JOIN pack ", inv.to_data().filter(func(x): return x != null), " shells ", player.weapon.reserve)
	var nd: Dictionary = nodes[5]
	_gather(nd.id)
	await get_tree().create_timer(3.0).timeout
	print("JOIN node charges ", nodes[5].charges, " pack ", inv.to_data().filter(func(x): return x != null))
	# Putting something into a crate must take it out of the pack, once
	var slot := -1
	for i in inv.slots.size():
		if inv.slots[i] != null:
			slot = i
			break
	if slot >= 0:
		var it = inv.slots[slot]
		var before := inv.count(it.id)
		ui._cont_id = cid
		ui._put(slot)
		await get_tree().create_timer(3.0).timeout
		print("JOIN put %s: pack %d -> %d, crate has %d" % [it.id, before, inv.count(it.id), _cont_count(cid, it.id)])
	for a in avatars.values():
		print("JOIN sees host gun ", a._gun_key)


## Testing aid (with a screen): pictures of Hrafnsey's and Kalaja's own ground, and a check that
## those isles wear their own maps.
func debug_isleshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 13.0
	_apply_time(true)
	var own := 0
	for il in terrain.isles:
		if not str(il.key) in ["hrafn", "kala"]:
			continue
		var c: Vector2 = il.c
		var d := (c.normalized() * -1.0)
		var at := c + d * float(il.r) * 0.35
		player.place(Vector3(at.x, terrain.height_at(at.x, at.y) + 1.0, at.y), atan2(-d.x, -d.y) + PI)
		player.pitch = -0.25
		await get_tree().create_timer(4.0).timeout
		for ch in terrain.get_children():
			if ch is MeshInstance3D and ch.material_override != _m.ground and ch.global_position.distance_to(Vector3(c.x, 0, c.y)) < 1.0e9:
				own += 1
				break
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_png("user://isle_%s.png" % il.key)
	print("ISLESHOT own=%d" % own)
	get_tree().quit()


## Making aid (with a screen): each of the six lands at noon, late afternoon, dusk and night, in clear weather,
## with no hud and no gun, to judge the colours. Saves user://colour_<land>_<hour>.png.
func debug_colours() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	hud.visible = false
	player.weapon.visible = false
	player.weapon._holder.visible = false
	player.weapon.set_process(false)
	player.weapon.set_physics_process(false)
	combat_frozen = true
	var hours := [13.0, 17.0, weather.dusk() - 1.6, 23.5]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hours="):
			hours = Array(a.substr(6).split_floats(","))
	var lands: Array = WTerrain.BIOMES.duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lands="):
			lands = Array(a.substr(6).split(","))
	for bi in WTerrain.BIOMES.size():
		var bn: String = WTerrain.BIOMES[bi]
		if not bn in lands:
			continue
		# The nearest spot to the middle that is wholly this land, on dry ground
		var at := Vector2.INF
		for r in range(200, 6000, 60):
			for s in 24:
				var a := TAU * s / 24.0
				var p := Vector2(cos(a), sin(a)) * r
				if terrain.weights(p.x, p.y)[bi] > 0.7 and terrain.height_at(p.x, p.y) > 1.0 and settlement_at(Vector3(p.x, 0, p.y), 40.0) == "":
					at = p
					break
			if at != Vector2.INF:
				break
		if at == Vector2.INF:
			print("COLOURS no spot for %s" % bn)
			continue
		player.place(Vector3(at.x, terrain.height_at(at.x, at.y) + 1.0, at.y), atan2(at.x, at.y))
		player.pitch = -0.08
		for hr in hours:
			weather.kind = "clear"
			weather.k = 0.0
			clock = float(hr)
			night = clock > 20.5 or clock < 5.0
			_apply_time(true)
			await get_tree().create_timer(3.0).timeout
			clock = float(hr)
			_apply_time(true)
			await get_tree().process_frame
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless":
				get_viewport().get_texture().get_image().save_png("user://colour_%s_%02d.png" % [bn, int(hr * 10.0)])
			print("COLOURS %s %.1f at %s" % [bn, hr, at])
	print("COLOURS done")
	get_tree().quit()


## Making aid (with a screen): views of the waste with no hud and no gun, for the loading screen's pictures.
## Saves user://vista_<n>.png.
func debug_vistas() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	# [kind, which, hour, offset from it, height of the eye] (refreshed 25 December: the newer towns, beacons and hours)
	var spots := [
		["town", "cinderwick", 6.6, Vector2(46, 34), 3.0],
		["town", "hesk", 17.4, Vector2(-160, 120), 9.0],
		["beacon", "0", 21.8, Vector2(30, 26), 1.6],
		["town", "lanternwell", 19.6, Vector2(44, -36), 2.5],
		["ruin", "stone_field", 6.2, Vector2(34, -22), 1.8],
		["town", "gallowmere", 16.8, Vector2(-48, 40), 3.0],
		["ruin", "order_tower", 17.0, Vector2(52, 44), 6.0],
		["town", "kiln", 8.4, Vector2(44, -34), 2.4],
		["town", "mourners", 20.4, Vector2(50, 22), 3.0],
		["ruin", "sealed_vault", 17.6, Vector2(-34, 30), 1.8],
		["beacon", "1", 22.4, Vector2(-30, 24), 1.6],
		["far", "2", 7.4, Vector2(170, -120), 4.0],
	]
	hud.visible = false
	player.weapon.visible = false
	player.weapon.set_process(false)
	player.weapon.set_physics_process(false)
	player.weapon._holder.visible = false
	var from := 0
	var only := []   ## only=1,6 takes just those views again
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("from="):
			from = int(arg.substr(5))
		elif arg.begins_with("only="):
			for k in arg.substr(5).split(","):
				only.append(int(k))
	for i in range(from, spots.size()):
		if not only.is_empty() and not i in only:
			continue
		var sp: Array = spots[i]
		var c: Vector2
		match sp[0]:
			"town":
				c = WPlaces.spos(sp[1])
			"ruin":
				c = WPlaces.rpos(sp[1])
			"far":
				c = WPlaces.bpos(int(sp[1]))
			"beacon":
				c = WPlaces.bpos(int(sp[1]))
				if not int(sp[1]) in lit:
					lit.append(int(sp[1]))
					_light_beacon(int(sp[1]), true)
		var at: Vector2 = c + sp[3]
		weather.kind = "clear"
		weather.k = 0.0
		clock = sp[2]
		night = clock > 20.5 or clock < 5.0
		_apply_time(true)
		player.place(Vector3(at.x, terrain.height_at(at.x, at.y) + sp[4], at.y), 0.0)
		player.face(Vector3(c.x, terrain.height_at(c.x, c.y) + (40.0 if sp[0] == "far" else 3.0), c.y))
		await get_tree().create_timer(6.0).timeout
		clock = sp[2]
		_apply_time(true)
		await get_tree().process_frame
		await get_tree().process_frame
		if DisplayServer.get_name() != "headless":
			get_viewport().get_texture().get_image().save_png("user://vista_%d.png" % i)
		print("VISTA %d %s %s at %.1f" % [i, sp[0], sp[1], sp[2]])
	print("VISTAS done")
	get_tree().quit()


## Testing aid (with a screen): a picture of the flamethrower going.
func debug_flameshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 20.5
	_apply_time(true)
	var wpn: Arms = player.weapon
	arms.owned.append("flamer")
	arms.primary = "flamer"
	rearm()
	wpn.draw_gun(0)
	await get_tree().create_timer(1.5).timeout
	for k in 40:
		wpn._cool = 0.0
		wpn._try_fire()
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("user://flame.png")
	get_tree().quit()


## Testing aid: the warm-up makes no sound, leaves nothing lit, and puts the muzzle flash away again.
func debug_warmup() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var voices := _voices.size()
	await _warm_up(true)
	await get_tree().create_timer(2.5).timeout
	var left := 0
	for c in get_children():
		if c is CPUParticles3D:
			left += 1
	print("WARMUP quiet=%s hush_off=%s flash_off=%s" % [_voices.size() == voices, not hush, not player.weapon._flash_mesh.visible])
	get_tree().quit()


## Testing aid: the coast of a new world is not a square, and no place laid out on the land is drowned.
func debug_coast() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wet: Array = []
	var spots: Array = []
	for k in WPlaces.SETTLEMENTS:
		spots.append([k, WPlaces.spos(k)])
	for b in WPlaces.beacon_points():
		spots.append(["beacon", b])
	for r in ruins:
		if not r.has("isle"):
			spots.append([r.name, Vector2(r.pos.x, r.pos.z)])
	for l in lairs:
		spots.append([l.name, Vector2(l.pos.x, l.pos.z)])
	for sp in spots:
		var p: Vector2 = sp[1]
		if maxf(absf(p.x), absf(p.y)) < WPlaces.HALF and terrain.height_at(p.x, p.y) < WIsles.SEA_Y + 0.5:
			wet.append(sp[0])
	# Along each side, how far in the sea comes: a square has it the same everywhere
	var reach: Array = []
	var K := WPlaces.K
	for t in range(-1600, 1601, 100):
		var x := 2040.0 * K
		while x > 1500.0 * K and terrain.height_at(x, float(t) * K) < WIsles.SEA_Y:
			x -= 10.0
		reach.append(x)
	var lo: float = reach.min()
	var hi: float = reach.max()
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for j in 256:
		for i in 256:
			var x := (-2300.0 + i * 18.0) * K
			var z := (-2300.0 + j * 18.0) * K
			var y := terrain.height_at(x, z)
			img.set_pixel(i, j, Color(0.1, 0.2, 0.4) if y < WIsles.SEA_Y else Color(0.6, 0.55, 0.4).lerp(Color.WHITE, clampf(y / 200.0, 0.0, 1.0)))
	img.save_png("user://coast.png")
	print("COAST gen=%d bays=%d wet=%s shore_varies=%s (%d..%d) png=%s" % [world_gen, terrain.bays.size(), wet, hi - lo > 60.0 * K, int(lo), int(hi), ProjectSettings.globalize_path("user://coast.png")])
	get_tree().quit()


## Testing aid: the flamethrower roars while held and falls quiet when let go; its smoke rolls up.
func debug_flamer() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn: Arms = player.weapon
	arms.owned.append("flamer")
	arms.primary = "flamer"
	rearm()
	await _debug_home()
	wpn.draw_gun(0)
	player.pitch = -0.35   # at the ground before it, so the fire takes wherever the check stands
	await get_tree().create_timer(0.6).timeout
	var smoke0 := find_children("*", "CPUParticles3D", false, false).size()
	for k in 12:
		wpn._cool = 0.0
		wpn._try_fire()
		await get_tree().process_frame
	var roaring: bool = wpn._flame_snd != null and wpn._flame_snd.playing and (wpn._flame_snd.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	var parts := find_children("*", "CPUParticles3D", false, false).size() - smoke0
	var lit := wpn._flash.light_energy > 1.0
	await get_tree().create_timer(0.4).timeout
	var dark_after := wpn._flash.light_energy == 0.0
	var quiet_after := not wpn._flame_snd.playing
	# Fired, then another gun drawn with the trigger still held: the roar and its glow do not come along
	for k in 6:
		wpn._cool = 0.0
		wpn._try_fire()
		await get_tree().process_frame
	wpn.draw_gun(1)
	await get_tree().process_frame
	await get_tree().process_frame
	var dark_swapped := wpn._flash.light_energy == 0.0 and not wpn._flame_snd.playing
	print("FLAMER roaring=%s quiet_after=%s particles=%s" % [roaring, quiet_after, parts >= 8])   # twelve jets and their smoke, less any other fire that burns out meanwhile
	print("FLAMER lit=%s dark_after=%s dark_swapped=%s swapped=%s" % [lit, dark_after, dark_swapped, wpn.gun() != "flamer"])
	get_tree().quit()


## Testing aid: one who stands in a campfire is scorched and set burning; one who stands beside it to
## warm is not; and the ground a fire bottle leaves burns one too.
func debug_firetouch() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var at: Vector3 = player.global_position + fwd * 6.0
	at.y = terrain.height_at(at.x, at.z)
	var fire := WFire.make(1.1, true, true)
	add_child(fire)
	fire.global_position = at + Vector3(0, 0.25, 0)
	# Beside it, warming: no harm
	_burn = 0.0
	player.health = player.max_health
	player.place(at + fwd.cross(Vector3.UP) * 1.5, 0.0)
	await get_tree().create_timer(1.5).timeout
	var beside_ok := player.health >= player.max_health - 0.01 and _burn <= 0.0
	# In it: scorched, and burning after
	var s0 := FirePool.scorched
	player.place(at, 0.0)
	await get_tree().create_timer(0.4).timeout
	var h_in := player.health
	var burning := _burn > 0.0
	player.place(at + fwd.cross(Vector3.UP) * 3.0, 0.0)
	await get_tree().create_timer(0.5).timeout
	var still := _burn > 0.0
	await get_tree().create_timer(2.0).timeout
	var out := _burn <= 0.0
	# A fire bottle's ground burns one as it does a foe
	_burn = 0.0
	player.health = player.max_health
	var s1 := FirePool.scorched
	Arms.Thrown.burn(self, at + fwd * 10.0, 5.0, 0.0, 3.0, false, true)
	player.place(at + fwd * 10.0 + fwd.cross(Vector3.UP) * 3.0, 0.0)
	await get_tree().create_timer(1.0).timeout
	var pool := FirePool.scorched > s1 and player.health < player.max_health
	fire.queue_free()
	print("FIRETOUCH beside_ok=%s hurt=%s burning=%s still=%s out=%s pool=%s" % [beside_ok, h_in < player.max_health and FirePool.scorched > s0, burning, still, out, pool])
	get_tree().quit()


## Testing aid (0.43): grenades in the waste are carried in the pack. A new pilgrim has two; a throw spends one; none
## come back with time; with the chosen kind gone the hand takes the other; an older save's grenades are put in the
## pack once; and a fall leaves them in the grave, to wake with none.
func debug_grenades() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	combat_frozen = true
	var wp: Arms = player.weapon
	var start := inv.count("frag")
	player.pitch = -0.2
	wp.throw_grenade()
	var spent := inv.count("frag") == start - 1 and wp.grenades == start - 1
	wp._recharge(120.0)
	var no_back := inv.count("frag") == start - 1
	inv.take("frag", inv.count("frag"))
	inv.add("incendiary", 1)
	wp.throw_grenade()
	var other := wp.grenade == "incendiary" and inv.count("incendiary") == 0
	wp.throw_grenade()   # none of either: nothing thrown, nothing made
	var none := inv.count("frag") == 0 and inv.count("incendiary") == 0
	wp.grenade = "frag"
	wp.set_ammo_state({"st": {}, "gren": 1, "gad": 1})
	var old_save := inv.count("frag") == 2
	wp.set_ammo_state(wp.ammo_state())
	var once := inv.count("frag") == 2 and not wp.ammo_state().has("gren")
	rearm()
	var rearmed := inv.count("frag") == 2
	var graves0 := satchels.size()
	_perish("A test of the grave.")
	await get_tree().create_timer(9.0).timeout
	var in_grave := 0
	for sid in satchels:
		if satchels[sid].grave and containers.has(sid):
			var bag := Inventory.new(16)
			bag.from_data(containers[sid])
			in_grave += bag.count("frag")
	var woke_none := inv.count("frag") == 0 and wp.grenades == 0 and not _pfail
	print("GRENADES start=%d spent=%s no_back=%s other=%s none=%s old_save=%s once=%s rearmed=%s grave=%s in_grave=%d woke_none=%s" % [start, spent, no_back, other, none, old_save, once, rearmed, satchels.size() > graves0, in_grave, woke_none])
	get_tree().quit()


## Testing aid: a fire bottle breaks where it lands, and its fire lies on the ground out to the edge of
## the harm; a form in it burns and is harmed; a fellow's word of where it broke wins over their bottle
## here; and all of it is gone again in the end, but for the char.
func debug_firepool() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var fp: Vector3 = player.global_position + fwd * 8.0
	fp.y = terrain.height_at(fp.x, fp.z)
	var foe := spawn_at("hollow", fp)
	foe.set_physics_process(false)
	foe.hp = 100000.0
	var wp: Arms = player.weapon
	wp.grenade = "incendiary"
	wp.grenades = 3
	player.pitch = -0.36
	await get_tree().process_frame
	var made0 := FirePool.made
	wp.throw_grenade()
	var t := 0.0
	while FirePool.made == made0 and t < 3.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	var pool: FirePool = null
	for c in get_children():
		if c is FirePool:
			pool = c
	var on_ground := pool != null and pool.feet.size() >= 20
	var reach := 0.0
	if pool:
		for f in pool.feet:
			var w: Vector3 = pool.global_position + f
			reach = maxf(reach, Vector2(w.x - pool.global_position.x, w.z - pool.global_position.z).length())
			if absf(w.y - terrain.height_at(w.x, w.z)) > 0.35:
				on_ground = false
	await get_tree().create_timer(2.0, false).timeout
	var burning := foe.has_meta("ablaze")
	var harmed := foe.hp < 100000.0
	# A fellow's bottle, still flying here when their word comes, gives way to it
	var shown := Arms.Thrown.make(self, "fire", fp + Vector3(3, 5, 0), Vector3.ZERO, true)
	var made1 := FirePool.made
	net_fx(0, "firepool", fp + Vector3(3, 0.25, 0), Vector3(5.0, 7.0, 0))
	await get_tree().create_timer(2.6, false).timeout
	var gave_way := not is_instance_valid(shown) and FirePool.made == made1 + 1
	await get_tree().create_timer(13.0, false).timeout
	var left := 0
	for c in get_children():
		if c is FirePool:
			left += c.get_child_count()
	print("FIREPOOL burst=%.2f on_ground=%s reach=%.1f burning=%s harmed=%s gave_way=%s live=%d left=%d foe_cool=%s" % [t, on_ground, reach, burning, harmed, gave_way, FirePool.live, left, not foe.has_meta("ablaze")])
	get_tree().quit()


## Testing aid: with the mouse, a click on a chest slot moves it to the pack, and a drag from the
## pack onto the chest moves it back.
func debug_slotdrag() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room()
	ui._move_n = 0   # an earlier check may have left the chest moving one at a time
	var cid := "ptest"
	containers[cid] = [["salt", 40], null, null, null]
	for i in inv.slots.size():
		if inv.slots[i] != null and inv.slots[i].id == "salt":
			inv.slots[i] = null
	inv.changed.emit()
	ui.open_container(cid)
	await get_tree().process_frame
	await get_tree().process_frame
	var grids: Array = ui._body.find_children("*", "GridContainer", true, false)
	var chest_g: GridContainer = grids[0]
	var pack_g: GridContainer = grids[1]
	var vp := get_viewport()
	var press := func(at: Vector2, down: bool):
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		vp.push_input(ev, true)
	var move := func(at: Vector2, held: bool):
		var ev := InputEventMouseMotion.new()
		ev.position = at
		ev.global_position = at
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		vp.push_input(ev, true)
	var c0: Vector2 = (chest_g.get_child(0) as Control).get_global_rect().get_center()
	move.call(c0, false)
	await get_tree().process_frame
	press.call(c0, true)
	await get_tree().process_frame
	press.call(c0, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var clicked: bool = inv.count("salt") == 40 and containers[cid][0] == null
	await get_tree().process_frame
	grids = ui._body.find_children("*", "GridContainer", true, false)
	chest_g = grids[0]
	pack_g = grids[1]
	var from := -1
	for i in inv.slots.size():
		if inv.slots[i] != null and inv.slots[i].id == "salt":
			from = i
	var p0: Vector2 = (pack_g.get_child(from) as Control).get_global_rect().get_center()
	var t0: Vector2 = (chest_g.get_child(2) as Control).get_global_rect().get_center()
	move.call(p0, false)
	await get_tree().process_frame
	press.call(p0, true)
	await get_tree().process_frame
	for k in 8:
		move.call(p0.lerp(t0, (k + 1) / 8.0), true)
		await get_tree().process_frame
	press.call(t0, false)
	await get_tree().process_frame
	await get_tree().process_frame
	var back := 0
	for it in containers[cid]:
		if it != null and it[0] == "salt":
			back += int(it[1])
	print("SLOTDRAG clicked=%s dragged=%s" % [clicked, back == 40 and inv.count("salt") == 0])
	get_tree().quit()


## Testing aid: ways of building (WBuildStyles). A new world builds only in the camp's timber; Safe roads about
## Cinderwick teach its way and open its chimney; pieces are built in a look, given another, built up keeping
## it, and come back through a save in it; the new frame pieces and fittings stand; every look of every piece
## makes a mesh; a pitched roof counts as a roof for a snug camp.
func debug_buildstyles() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	flags["most_lit"] = 4
	inv.from_data([])
	give([["wood", 200], ["stone", 160], ["scrap", 40], ["oil", 10], ["cloth", 20], ["bone", 6], ["red_iron", 4], ["obsidian", 4], ["salt_crystal", 2]])
	var fresh: bool = WBuildStyles.known(self) == ["camp"] and not WBuildTiers.open(self, "chimney")
	town_roads._w_safety("cinderwick", 60 - town_roads.safety_of("cinderwick"), "")
	var learned: bool = "cinderwick" in WBuildStyles.known(self) and flags.has("ways_cinderwick") and WBuildTiers.open(self, "chimney")
	town_roads.safety["cinderwick"] = 10   # the way is kept when the roads slip back
	var kept: bool = WBuildStyles.learned(self, "cinderwick")
	var f: Vector3 = -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var c0: Vector3 = player.global_position + f * 14.0
	var ci := floori(c0.x / WBuilder.GRID)
	var cj := floori(c0.z / WBuilder.GRID)
	var g := WBuilder.GRID
	var gy: float = terrain.height_at((ci + 0.5) * g, (cj + 0.5) * g)
	var newest := func(k: String) -> int:
		var best := -1
		for pid in pieces:
			if pieces[pid].kind == k:
				best = maxi(best, int(pid))
		return best
	# A little house in Cinderwick's way: a floor, three walls and a doorway, a pitched roof and a gable end
	builder._rq_build(1, "floor", Vector3((ci + 0.5) * g, gy, (cj + 0.5) * g), 0.0, 1.0, null, "cinderwick")
	await get_tree().create_timer(0.2).timeout
	var fl: int = newest.call("floor")
	var base: float = pieces[fl].pos.y
	builder._rq_build(1, "wall", Vector3((ci + 0.5) * g, base, cj * g), 0.0, 1.0, null, "cinderwick")
	builder._rq_build(1, "doorway", Vector3((ci + 0.5) * g, base, (cj + 1) * g), 0.0, 1.0, null, "cinderwick")
	builder._rq_build(1, "window", Vector3(ci * g, base, (cj + 0.5) * g), PI * 0.5, 1.0, null, "cinderwick")
	builder._rq_build(1, "wall", Vector3((ci + 1) * g, base, (cj + 0.5) * g), PI * 0.5, 1.0, null, "camp")
	builder._rq_build(1, "slope", Vector3((ci + 0.5) * g, base + 3.0, (cj + 0.5) * g), 0.0, 1.0, null, "cinderwick")
	builder._rq_build(1, "gable", Vector3(ci * g, base + 3.0, (cj + 0.5) * g), PI * 0.5, 1.0, null, "cinderwick")
	builder._rq_build(1, "campfire", Vector3((ci + 0.5) * g, base + 0.15, (cj + 0.5) * g), 0.0)
	await get_tree().create_timer(0.3).timeout
	var styled := 0
	for k in ["floor", "wall", "doorway", "window", "slope", "gable"]:
		var pid: int = newest.call(k)
		if pid >= 0 and str(pieces[pid].get("style", "")) == "cinderwick" or (k == "wall" and pid >= 0):
			var mis: Array = pieces[pid].node.find_children("*", "MeshInstance3D", true, false)
			if not mis.is_empty() and (mis[0] as MeshInstance3D).mesh != null and (mis[0] as MeshInstance3D).mesh.get_surface_count() >= 1:
				styled += 1
	var fire: int = newest.call("campfire")
	_w_fuel(fire, world_hours() + 10.0)
	_snug.clear()
	var snug: bool = snug_fire(fire)
	# Give the camp wall Cinderwick's look, for a quarter of its makings; then build it up, keeping the look
	var cw: int = -1
	for pid in pieces:
		if pieces[pid].kind == "wall" and str(pieces[pid].get("style", "")) == "camp":
			cw = pid
	builder.style = "cinderwick"
	var wood0: int = inv.count("wood")
	var tip: bool = builder._restyles(cw)
	var restyled: bool = builder.restyle_pid(cw, "cinderwick")
	await get_tree().create_timer(0.2).timeout
	restyled = restyled and str(pieces[cw].style) == "cinderwick" and wood0 - inv.count("wood") == int(WBuildStyles.restyle_cost("wall").wood)
	var barred: bool = not builder.restyle_pid(cw, "kiln")   # not learned
	var up: bool = builder.upgrade_pid(cw)
	await get_tree().create_timer(0.2).timeout
	up = up and int(pieces[cw].get("tier", 0)) == 1 and str(pieces[cw].style) == "cinderwick"
	# The new pieces and fittings, built where a pilgrim would set them
	var side: Vector3 = f.cross(Vector3.UP)
	var made := []
	var news := ["half_wall", "railing", "pillar", "iron_fence", "candles", "paw_stone", "lantern", "chimney", "bell", "gargoyle", "fountain", "awning"]
	for i in news.size():
		var p: Vector3 = player.global_position + f * 30.0 + side * (i - 6) * 4.0
		p.y = terrain.height_at(p.x, p.z)
		var k: String = news[i]
		if k in WBuilder.EDGE_KINDS:
			p = Vector3((floori(p.x / g) + 0.5) * g, p.y, roundf(p.z / g) * g)
		elif k == "pillar":
			p = Vector3(roundf(p.x / g) * g, p.y, roundf(p.z / g) * g)
		var before: int = pieces.size()
		builder._rq_build(1, k, p, 0.0)
		await get_tree().create_timer(0.1).timeout
		if pieces.size() == before + 1:
			made.append(k)
	# Through a save: every piece comes back in its look and step
	var d: Dictionary = world_data()
	var before_s := {}
	for pid in pieces:
		before_s[pid] = [pieces[pid].kind, str(pieces[pid].get("style", "camp")), int(pieces[pid].get("tier", 0))]
	for pid in pieces.keys():
		builder._w_piece_gone(pid)
	await get_tree().create_timer(0.3).timeout
	for pid in d.pieces:
		var p: Array = d.pieces[pid]
		builder._w_piece(int(pid), p[0], p[1], p[2], p[3], str(p[5].get("style", "camp")))
		if int(p[5].get("tier", 0)) > 0:
			builder._w_tier(int(pid), int(p[5].tier), float(p[3]))
	var saved := pieces.size() == before_s.size()
	for pid in before_s:
		saved = saved and pieces.has(pid) and [pieces[pid].kind, str(pieces[pid].get("style", "camp")), int(pieces[pid].get("tier", 0))] == before_s[pid]
	# Every look of every piece that takes one makes a mesh
	var meshes := 0
	var want := 0
	for st in WBuildStyles.ORDER:
		for k in WBuildStyles.KINDS:
			if not WBuildStyles.drawn_here(k, st):
				continue
			want += 1
			var am := WBuildStyles.mesh(self, st, k, 1, true, _m.stone)
			if am != null and am.get_surface_count() >= 1:
				meshes += 1
	print("BUILDSTYLES fresh=%s learned=%s kept=%s styled=%d/6 snug=%s tip=%s restyled=%s barred=%s up=%s made=%d/%d %s saved=%s meshes=%d/%d" % [
		fresh, learned, kept, styled, snug, tip, restyled, barred, up, made.size(), news.size(), made, saved, meshes, want])
	get_tree().quit()


## Testing aid for screenshots (call=debug_view_styles): a small house in each of six ways of building, in a row
## before you, gabled, with the fittings beside them. Saves user://shot_0.png (the row) and shot_1.png (close).
func debug_view_styles(first := 0) -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	clock = 10.0
	flags["most_lit"] = 4
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	var looks: Array = WBuildStyles.ORDER.slice(first, first + 6)
	var f: Vector3 = -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized() if absf(f.z) < absf(f.x) else Vector3(0, 0, signf(f.z))
	f = Vector3(signf(f.x), 0, 0) if absf(f.x) > absf(f.z) else Vector3(0, 0, signf(f.z))
	var g := WBuilder.GRID
	var o: Vector3 = player.global_position + f * 18.0
	var oi := floori(o.x / g)
	var oj := floori(o.z / g)
	var gy: float = terrain.height_at(o.x, o.z)
	for n in looks.size():
		var st: String = looks[n]
		var ci := oi + (n - 3) * 4
		var cj := oj
		var y := ceilf(gy * 4.0) / 4.0 + 0.5
		for dj in 2:
			builder._rq_build(1, "floor", Vector3((ci + 0.5) * g, y, (cj + dj + 0.5) * g), 0.0, 1.0, null, st)
		await get_tree().create_timer(0.1).timeout
		var b := y
		builder._rq_build(1, "doorway", Vector3((ci + 0.5) * g, b, cj * g), 0.0, 1.0, null, st)
		builder._rq_build(1, "wall", Vector3((ci + 0.5) * g, b, (cj + 2) * g), 0.0, 1.0, null, st)
		for dj in 2:
			builder._rq_build(1, "window" if dj == 0 else "wall", Vector3(ci * g, b, (cj + dj + 0.5) * g), PI * 0.5, 1.0, null, st)
			builder._rq_build(1, "wall" if dj == 0 else "window", Vector3((ci + 1) * g, b, (cj + dj + 0.5) * g), PI * 0.5, 1.0, null, st)
		await get_tree().create_timer(0.1).timeout
		builder._rq_build(1, "slope", Vector3((ci + 0.5) * g, b + 3.0, (cj + 0.5) * g), 0.0, 1.0, null, st)
		builder._rq_build(1, "slope", Vector3((ci + 0.5) * g, b + 3.0, (cj + 1.5) * g), PI, 1.0, null, st)
		for x in [ci, ci + 1]:
			builder._rq_build(1, "gable", Vector3(x * g, b + 3.0, (cj + 0.5) * g), -PI * 0.5, 1.0, null, st)
			builder._rq_build(1, "gable", Vector3(x * g, b + 3.0, (cj + 1.5) * g), PI * 0.5, 1.0, null, st)
		builder._rq_build(1, "door", Vector3((ci + 0.5) * g, b, cj * g), 0.0, 1.0, null, st)
		builder._rq_build(1, "half_wall", Vector3((ci + 0.5) * g, b, (cj - 1) * g), 0.0, 1.0, null, st)
		builder._rq_build(1, "pillar", Vector3(ci * g, b, (cj - 1) * g), 0.0, 1.0, null, st)
		await get_tree().create_timer(0.1).timeout
	# the fittings in a row before the houses
	var fits := ["candles", "paw_stone", "lantern", "chimney", "bell", "gargoyle", "fountain", "awning", "iron_fence"]
	for i in fits.size():
		var p := Vector3((oi + (i - 4) * 2.5) * g, 0, (oj - 3) * g)
		p.y = terrain.height_at(p.x, p.z)
		builder._rq_build(1, fits[i], p, PI)
	await get_tree().create_timer(10.0).timeout
	var c := Vector3((oi + 0.5) * g, gy + 2.0, (oj + 1) * g)
	var eye: Vector3 = c - Vector3(0, 0, 1) * 34.0 + Vector3(-8.0, 0, 0)
	eye.y = terrain.height_at(eye.x, eye.z) + 0.2
	player.place(eye, atan2(-(c - eye).x, -(c - eye).z))
	player.pitch = -0.08
	await builder._snap(0)
	var c2 := Vector3((oi - 3 * 4 + 0.5) * g, gy + 2.0, (oj + 1) * g)
	var eye2: Vector3 = c2 + Vector3(-9.0, 0, -11.0)
	eye2.y = terrain.height_at(eye2.x, eye2.z) + 0.2
	player.place(eye2, atan2(-(c2 - eye2).x, -(c2 - eye2).z))
	player.pitch = -0.05
	await builder._snap(1)
	get_tree().quit()


## Testing aid: while building, the pack key opens the pieces at the group of the piece in hand.
func debug_buildmenu() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	builder.sel = Items.PIECE_ORDER.size() - 1
	if not builder.active:
		builder.toggle()
	var ev: InputEvent = null
	for k in InputMap.action_get_events("pack"):
		if k is InputEventKey:
			ev = k.duplicate()
			break
	ev.pressed = true
	ui._input(ev)
	await get_tree().process_frame
	print("BUILDMENU open=%s tab=%s group=%s" % [ui._panel_name == "pack", ui._tab, ui._bcat == str(Items.PIECES[builder.kind()].group)])
	get_tree().quit()


## Testing aid: a right click moves half a stack between chest and pack; "1" moves one; "All" the rest.
func debug_split() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var cid := "ptest"
	containers[cid] = [["salt", 40], null, null, null]
	ui._cont_id = cid
	var s0 := inv.count("salt")
	var bag := Inventory.new(4)
	bag.from_data(containers[cid])
	ui._take(bag, 0, true)
	await get_tree().process_frame
	var half: bool = inv.count("salt") - s0 == 20 and int(containers[cid][0][1]) == 20
	var slot := -1
	for i in inv.slots.size():
		if inv.slots[i] != null and inv.slots[i].id == "salt":
			slot = i
	ui._move_n = 1
	var before := inv.count("salt")
	ui._put(slot)
	await get_tree().process_frame
	var one: bool = inv.count("salt") == before - 1 and int(containers[cid][0][1]) == 21
	ui._move_n = 0
	bag.from_data(containers[cid])
	ui._take(bag, 0, false)
	await get_tree().process_frame
	print("SPLIT half=%s one=%s all=%s" % [half, one, containers[cid][0] == null])
	get_tree().quit()


## Testing aid: at a cooking station only what is cooked is listed; at a workbench, everything.
func debug_cooklist() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at_pot := 0
	var at_bench := 0
	var odd := 0
	for r in Items.RECIPES:
		if WUI.station_shows(r, false, true):
			at_pot += 1
			if not r.get("fire", false):
				odd += 1
		if WUI.station_shows(r, true, true):
			at_bench += 1
	print("COOKLIST pot=%d bench=%d odd=%d all=%d" % [at_pot, at_bench, odd, Items.RECIPES.size()])
	get_tree().quit()


## Testing aid: an ember is taken from a lit beacon (only with company), its carrier cannot shoot,
## it kindles a dark beacon with a short vigil, and it goes out if the carrier falls.
func debug_ember() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	if not 0 in lit:
		lit.append(0)
	_ember_take(0)
	var alone_refused := ember_by == 0
	var fake := Node3D.new()
	fake.set("name", "fake")
	avatars[999] = fake
	add_child(fake)
	_ember_take(0)
	var carrying := ember_by == Net.me() and player.weapon.hands_full
	var nxt := next_dark_beacon(beacon_nodes[0].pos)
	_beacon_touched(nxt)
	var kindling: bool = vigils.has(nxt) and absf(float(vigils[nxt]) - EMBER_VIGIL) < 0.1 and ember_by == 0 and not player.weapon.hands_full
	vigils.erase(nxt)
	_ember_take(0)
	downed = true
	_ember_tick(1.0)
	var out := ember_by == 0
	downed = false
	avatars.erase(999)
	fake.queue_free()
	print("EMBER alone_refused=%s carrying=%s kindling=%s out=%s" % [alone_refused, carrying, kindling, out])
	get_tree().quit()


## Testing aid: a beacon lit while far away gives half and no boon; a vigil at it later keeps its credit.
func debug_credit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	kindled = []
	skills.boon_offer.clear()
	lit.append(2)
	player.global_position = beacon_nodes[2].pos + Vector3(600, 0, 0)
	var s0 := inv.count(BEACON_GIFT[0][0])
	_beacon_payoff(2)
	var far_gift := inv.count(BEACON_GIFT[0][0]) - s0
	var far_boon := not skills.boon_offer.is_empty()
	var far_credit: bool = 2 in kindled
	_beacon_touched(2)
	var vigil: bool = 2 in kindled and not skills.boon_offer.is_empty()
	skills.boon_offer.clear()
	lit.append(3)
	player.global_position = beacon_nodes[3].pos + Vector3(20, 0, 0)
	s0 = inv.count(BEACON_GIFT[0][0])
	_beacon_payoff(3)
	var near_gift := inv.count(BEACON_GIFT[0][0]) - s0
	var near_ok: bool = 3 in kindled and not skills.boon_offer.is_empty()
	# Far from the bowl, but named by the host (fought at its front): the full gift and the boon
	skills.boon_offer.clear()
	lit.append(4)
	player.global_position = beacon_nodes[4].pos + Vector3(900, 0, 0)
	s0 = inv.count(BEACON_GIFT[0][0])
	_beacon_payoff(4, [Net.me()])
	var named: bool = 4 in kindled and not skills.boon_offer.is_empty() and inv.count(BEACON_GIFT[0][0]) - s0 >= near_gift
	var back := char_data()
	print("CREDIT far_half=%s far_boon=%s far_credit=%s vigil=%s near=%s saved=%s named=%s" % [far_gift * 2 <= near_gift + 1 and far_gift > 0, far_boon, far_credit, vigil, near_ok, back.kindled.has(2) and back.kindled.has(3), named])
	get_tree().quit()


## Testing aid: from a kindled beacon, the next land's lair is seen and marked.
func debug_sightline() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	# Earlier checks in the same world may have lit beacons and seen lairs: begin from none
	lit = []
	revealed.fill(0)
	var nxt := next_dark_beacon(beacon_nodes[0].pos)
	var l := lair_seen_from(WPlaces.bpos(nxt))
	if l.is_empty():
		print("SIGHTLINE found=false")
		get_tree().quit()
		return
	var before: bool = is_revealed(l.pos)
	_beacon_payoff(0)
	print("SIGHTLINE found=%s before=%s marked=%s" % [not l.is_empty(), before, is_revealed(l.pos)])
	get_tree().quit()


## Testing aid: the night director eases after a fall, builds back after nights held, and lit beacons press harder.
func debug_director() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	flags["ease"] = 0.0
	lit.clear()
	var p0 := night_press()
	night = true
	_w_fell(Net.me())
	_director_dawn()
	var p1 := night_press()
	_director_dawn()
	var p2 := night_press()
	lit.append(0)
	lit.append(1)
	var p3 := night_press()
	print("DIRECTOR base=%.2f after_fall=%.2f held=%.2f beacons=%.2f" % [p0, p1, p2, p3])
	get_tree().quit()


## Testing aid: a carried ash-radio brings a call for help near, and word of the night at dusk.
func debug_radio() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for id in events.active.keys():
		events.active.erase(id)
	inv.add("ash_radio", 1)
	night = false
	clock = weather.dusk() - 3.0
	_radio_t = 0.0
	_radio_tick(0.1)
	var called := events.active.size()
	clock = weather.dusk() - 0.5
	_radio_tick(0.1)
	print("RADIO called=%d warned=%s" % [called, _radio_warned == day])
	get_tree().quit()


## Testing aid (host): a big world for a newcomer, sent in parts. Run with debug_snapclient joining.
func debug_snaphost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	day = 42
	for i in 6000:
		flags["pad_%d" % i] = str(randi()) + "-" + str(randi()) + "-" + str(randi())
	print("SNAPHOST ready")
	await get_tree().create_timer(150.0).timeout
	get_tree().quit()


## Testing aid (host): sends the first joiner away once their world has arrived, then waits for them
## to try again under the same name.
func debug_kickhost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	print("KICKHOST ready")
	var seen := {}
	var done := false
	for t in 150:
		await get_tree().create_timer(1.0).timeout
		for id in Net.players:
			if int(id) == 1:
				continue
			seen[id] = int(seen.get(id, 0)) + 1
			if Net.brisk_links.has(int(id)) and seen[id] >= 3:   # their world has arrived
				Net.kick(int(id))
				print("KICKHOST sent=true away=%s" % Net.sent_away.keys())
				done = true
				break
		if done:
			break
	await get_tree().create_timer(60.0).timeout
	print("KICKHOST after players=%d" % Net.players.size())
	get_tree().quit()


## Testing aid (host): keeps a vigil burning at the first beacon, so a newcomer walks into it.
func debug_fighthost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	shared("_w_vigil", [0, 900.0])
	print("FIGHTHOST ready vigils=%s" % vigils.keys())
	await get_tree().create_timer(150.0).timeout
	get_tree().quit()


## Testing aid (joiner): once its world has come, says whether it sees the vigil the host is keeping.
func debug_fightclient() -> void:
	var t := 0
	while not ready_world and t < 120:
		await get_tree().create_timer(1.0).timeout
		t += 1
	await get_tree().create_timer(4.0).timeout
	var b: Dictionary = beacon_nodes[0] if beacon_nodes.size() > 0 else {}
	print("FIGHTCLIENT ready=%s vigil=%s left=%d flame=%s" % [ready_world, vigils.has(0), int(vigils.get(0, 0.0)), b.flame.visible if not b.is_empty() else false])
	get_tree().quit()


## Testing aid (joiner): waits to be sent away and says why.
func debug_kickclient() -> void:
	var t := 0
	while not ready_world and t < 120:
		await get_tree().create_timer(1.0).timeout
		t += 1
	print("KICKCLIENT in=%s" % ready_world)


## Testing aid (newcomer): the world arrived whole, and what happened meanwhile was played after.
func debug_snapclient() -> void:
	var t := 0
	while not ready_world and t < 120:
		await get_tree().create_timer(1.0).timeout
		t += 1
	var pads := 0
	for k in flags:
		if str(k).begins_with("pad_"):
			pads += 1
	print("SNAPCLIENT ready=%s day=%d pads=%d waiting=%s brisk=%s link=%s" % [ready_world, day, pads, snap_wait, Net.brisk_links.has(1), Net.via_link])
	get_tree().quit()


## Testing aid (host): once a newcomer's world has come, a gunman fires a few rounds close beside them.
## Testing aid (host): the Long Day games at Cinderwick today, for a guest to run. Once the guest's run is in,
## dusk pays the prize. (The guest's half is debug_festguest.)
func debug_festhost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	print("FESTHOST up")
	while Net.players.size() < 2:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(4.0).timeout
	var d: int = WWeather.SEASON_DAYS * 2 + 1   # (a turn of the season: the games are set on it, whatever its own festival)
	shared("_w_dawn", [d])
	await get_tree().create_timer(1.0).timeout
	festivals.cur = {"day": d, "town": "cinderwick", "kind": 1, "done": [], "runs": {}, "paid": false, "over": false, "lanterns": 0}
	festivals.sync()
	print("FESTHOST ready day=%d" % d)
	for t in 150:
		await get_tree().create_timer(1.0).timeout
		if (festivals.cur.runs as Dictionary).size() >= 1:
			var unpaid: bool = not bool(festivals.cur.paid)
			festivals.close()
			print("FESTHOST ran=%s unpaid_before_dusk=%s paid=%s" % [(festivals.cur.runs as Dictionary).keys(), unpaid, bool(festivals.cur.paid)])
			await get_tree().create_timer(15.0).timeout
			break
	get_tree().quit()


## Testing aid (guest): at the host's games, the keeper is at the fire; the guest asks, runs the four posts and
## comes back, and is given the standing and the prize.
func debug_festguest() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000 and not (ready_world and festivals.active() and str(festivals.cur.get("town", "")) == "cinderwick"):
		await get_tree().create_timer(0.5).timeout
	if not festivals.active():
		print("FESTGUEST ready=%s active=false" % ready_world)
		get_tree().quit()
		return
	dev.god = true
	player.place(gpos(WPlaces.spos("cinderwick")) + Vector3(0, 0.5, 14), 0.0)
	festivals._scene_t = 0.0
	festivals.local_tick(0.6)
	var gp: String = WFestivals.giver("cinderwick")
	var kp: Vector3 = people[gp].pos
	var at_fire: bool = festivals._scene != null and Vector2(kp.x, kp.z).distance_to(WPlaces.spos("cinderwick")) < 6.0
	var opts: Array = festivals.talk_options(gp)
	var asked: bool = opts.size() == 1 and str(opts[0][0]) == "I will run the posts."
	var rep0 := int(rep.get("cinderwick", 0))
	var r0: int = inv.count("fittings_rare") + inv.count("fittings_fine")
	if asked:
		opts[0][1].call()
		for p in festivals.posts():
			player.place((p as Vector3) + Vector3(0, 0.5, 0), 0.0)
			festivals.local_tick(9.0)
		player.place(festivals.centre() + Vector3(2, 0.5, 2), 0.0)
		festivals.local_tick(9.0)
	var kept := false
	var prize := false
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 40000 and not (kept and prize):
		await get_tree().create_timer(0.5).timeout
		kept = festivals.did(bed_name()) and int(rep.get("cinderwick", 0)) == rep0 + 1
		prize = inv.count("fittings_rare") + inv.count("fittings_fine") == r0 + 1
	print("FESTGUEST ready=true keeper=%s at_fire=%s asked=%s kept=%s prize=%s" % [gp, at_fire, asked, kept, prize])
	get_tree().quit()


func debug_foegunhost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	print("FOEGUNHOST ready")
	var seen := 0
	for t in 150:
		await get_tree().create_timer(1.0).timeout
		for id in avatars:
			var a = avatars[id]
			if not is_instance_valid(a) or not a.visible or not Net.brisk_links.has(int(id)):
				continue
			seen += 1
			if seen < 8:
				continue
			var gm := _spawn_one("saltrifle", a.global_position, 3.0, 3.5, true)
			if gm == null:
				continue
			for k in 4:
				gm._shoot_at(a, 3.0)
			gm.die(false)
			print("FOEGUNHOST fired")
			await get_tree().create_timer(30.0).timeout
			get_tree().quit()
			return
	get_tree().quit()


## Testing aid (joiner): the most its ears took. It fires nothing itself, so any dose is the gunman's.
func debug_foegunclient() -> void:
	var most := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and most < 0.05:
		await get_tree().process_frame
		if ready_world:
			most = maxf(most, WEars.of(self).dose)
	print("FOEGUNCLIENT ready=%s heard=%s dose=%.2f" % [ready_world, most >= 0.05, most])
	get_tree().quit()


## Testing aid (host): a long co-op soak. The host stays put, sends foes at every bot now and then and
## brings a new dawn every few minutes; every half minute it counts what the world holds, so anything that
## only grows, or a bot that drops away, shows. SOAK_MIN minutes (default 20).
func debug_soakhost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	var mins := float(OS.get_environment("SOAK_MIN")) if OS.get_environment("SOAK_MIN") != "" else 20.0
	print("SOAKHOST ready")
	var t0 := Time.get_ticks_msec()
	var kinds: Array = ["rusher", "spitter", "idol"]
	var first := {}
	var most := 0
	var tick := 0
	while (Time.get_ticks_msec() - t0) / 60000.0 < mins:
		await get_tree().create_timer(10.0).timeout
		tick += 1
		most = maxi(most, Net.players.size())
		if tick % 2 == 0:   # foes for every bot, a few at a time, so the world stays busy but not choked
			for a in avatars.values():
				if is_instance_valid(a) and enemies.size() < 40:
					var at: Vector3 = a.global_position + Vector3(randf_range(-20, 20), 0, randf_range(-20, 20))
					at.y = terrain.height_at(at.x, at.z) + 0.5
					spawn_at(kinds[randi() % kinds.size()], at)
		if tick % 9 == 0:
			shared("_w_dawn", [day + 1])
		if tick % 3 == 0:
			var now := _soak_count()
			if first.is_empty() and tick >= 6:
				first = now
			print("SOAKHOST t=%ds players=%d %s" % [(Time.get_ticks_msec() - t0) / 1000, Net.players.size(), now])
	for i in 240:   # the bots started later than the host: wait for them to finish and leave
		if Net.players.size() <= 1:
			break
		await get_tree().create_timer(1.0).timeout
	var last := _soak_count()
	print("SOAKHOST end players=%d most=%d day=%d lit=%d pieces=%d nodes_grew=%d mem_grew_mb=%.0f" % [Net.players.size(), most, day, lit.size(), pieces.size(),
		int(last.nodes) - int(first.get("nodes", last.nodes)), (float(last.mem_mb) - float(first.get("mem_mb", last.mem_mb)))])
	get_tree().quit()


## Testing aid (joiner): a bot that plays as a restless player would for SOAK_MIN minutes: walks, sprints,
## jumps, dodges, crouches, shoots, reloads, changes gun, swings, gathers, searches crates and takes from
## them, opens the pack, heals; it stays near the host so the world it shares stays busy.
func debug_soakbot() -> void:
	var t := 0
	while not ready_world and t < 180:
		await get_tree().create_timer(1.0).timeout
		t += 1
	if not ready_world:
		print("SOAKBOT never_arrived")
		get_tree().quit()
		return
	dev.god = true
	var mins := float(OS.get_environment("SOAK_MIN")) if OS.get_environment("SOAK_MIN") != "" else 20.0
	var home := player.global_position
	var t0 := Time.get_ticks_msec()
	var acts := {}
	var tick := 0.0
	var last_print := 0
	while (Time.get_ticks_msec() - t0) / 60000.0 < mins and Net.online:
		var act: String = ["walk", "walk", "walk", "run", "jump", "dash", "soft", "fire", "fire", "reload", "swap", "melee", "gather", "crate", "pack", "heal", "smoke", "coop"][randi() % 18]
		acts[act] = int(acts.get(act, 0)) + 1
		var to := home - player.global_position
		to.y = 0.0
		if to.length() > 120.0:   # wandered off: head home
			player.yaw = atan2(-to.x, -to.z)
		else:
			player.yaw += randf_range(-1.2, 1.2)
		player.rotation.y = player.yaw
		match act:
			"walk", "run", "soft":
				var held: String = {"walk": "move_forward", "run": "run", "soft": "soft"}[act]
				Input.action_press("move_forward")
				if held != "move_forward":
					Input.action_press(held)
				await get_tree().create_timer(randf_range(1.0, 3.0)).timeout
				Input.action_release("move_forward")
				Input.action_release(held)
			"jump", "dash", "reload", "swap", "melee", "heal":
				var key: String = {"jump": "jump", "dash": "dash", "reload": "reload", "swap": "swap_gun", "melee": "melee", "heal": "quick_heal"}[act]
				Input.action_press(key)
				await get_tree().physics_frame
				await get_tree().physics_frame
				Input.action_release(key)
				await get_tree().create_timer(0.8).timeout
			"fire":
				Input.action_press("fire")
				await get_tree().create_timer(randf_range(0.2, 1.5)).timeout
				Input.action_release("fire")
			"gather":
				var best := -1
				var bd := 60.0
				for nd in nodes:
					if nd.charges > 0:
						var d: float = Vector2(nd.pos.x - player.global_position.x, nd.pos.z - player.global_position.z).length()
						if d < bd:
							bd = d
							best = nd.id
				if best >= 0:
					_gather(best)
				await get_tree().create_timer(1.0).timeout
			"crate":
				var near := ""
				var cd := 80.0
				for cid in crates:
					var d: float = (crates[cid].pos as Vector3).distance_to(player.global_position)
					if d < cd:
						cd = d
						near = cid
				if near != "":
					_search(near)
					await get_tree().create_timer(1.0).timeout
					shared("_rq_take", [Net.me(), near, 0])
				await get_tree().create_timer(1.0).timeout
			"pack":
				ui.open_inventory("pack")
				await get_tree().create_timer(0.8).timeout
				ui.close_all()
			"smoke":
				if inv.count("cigarettes") < 2:
					inv.add("cigarettes", 6)
				if inv.count("matches") < 2:
					inv.add("matches", 10)
				var opts := smoke_options()
				smoke_do(str(opts[randi() % opts.size()][0]))
				await get_tree().create_timer(1.0).timeout
			"coop":
				var cp := -1
				for pid in pieces:
					if pieces[pid].kind == "coop" and (pieces[pid].pos as Vector3).distance_to(home) < 60.0:
						cp = pid
				if cp < 0:
					var at := home + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12))
					at.y = terrain.height_at(at.x, at.z)
					shared("_rq_build", [Net.me(), "coop", at, randf() * TAU, 1.0, {}])
				else:
					var f: Dictionary = pieces[cp].get("flock", {})
					match randi() % 5:
						0:
							inv.add("crate_hen", 1)
							inv.take("crate_hen", 1)
							shared("_rq_coop", [Net.me(), cp, "loose", "crate_hen"])
						1:
							inv.add("grain", 4)
							inv.take("grain", 4)
							shared("_rq_coop", [Net.me(), cp, "feed", [4, 0]])
						2:
							shared("_rq_coop", [Net.me(), cp, "eggs", 0])
						3:
							shared("_rq_coop", [Net.me(), cp, "sit", 0])
						4:
							if not f.is_empty() and f.get("birds", []).size() > 3:
								shared("_rq_coop", [Net.me(), cp, "butcher", int(f.birds[0].id)])
				await get_tree().create_timer(1.0).timeout
		var secs := (Time.get_ticks_msec() - t0) / 1000
		if secs - last_print >= 30:
			last_print = secs
			print("SOAKBOT t=%ds %s" % [secs, _soak_count()])
	Input.action_release("fire")
	var still := Net.online
	await get_tree().create_timer(3.0).timeout   # what the host sent last arrives, then the bot leaves
	print("SOAKBOT end connected=%s day=%d lit=%d pieces=%d acts=%d kinds=%d" % [still, day, lit.size(), pieces.size(), acts.values().reduce(func(a, b): return a + b, 0), acts.size()])
	var tree := get_tree()
	Net.leave()
	tree.quit()


## Testing aid: a player walks into a dedicated server's running world, stays a while, and leaves.
func debug_serverclient() -> void:
	var t := 0
	while not ready_world and t < 150:
		await get_tree().create_timer(1.0).timeout
		t += 1
	print("SERVERCLIENT ready=%s day=%d waiting=%s" % [ready_world, day, snap_wait])
	await get_tree().create_timer(8.0).timeout
	get_tree().quit()


## Testing aid: a doorway wall is solid where it is drawn, but its door can be walked through.
func debug_gatewalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at := Vector3(0, 600, 0)
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = at
	WIsleLife.put(holder, "castle", "wall-doorway", Vector3.ZERO, 0.0, 4.0, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var through := false
	var solid := false
	for dir in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		for h in [0.6, 1.2, 2.0]:
			var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, h, 0) - dir * 30.0, at + Vector3(0, h, 0) + dir * 30.0)
			q.collision_mask = 1
			if space.intersect_ray(q).is_empty():
				through = true
			else:
				solid = true
	print("GATEWALK through=%s solid=%s" % [through, solid])
	get_tree().quit()


## Testing aid: on every isle the ground can be stood on where it is drawn: no holes, no cells
## where the solid ground lies far from the drawn one.
## Testing aid: each isle has its traces, on dry land with something to look at; finding them all pays.
func debug_traces() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room()
	traces_seen.clear()
	var dry := 0
	for t in life.traces:
		if terrain.height_at(t[1].x, t[1].z) > WIsles.SEA_Y + 0.3:
			dry += 1
	var coins := inv.count("coin")
	for t in life.traces:
		if str(t[0]).begins_with("hrafn_"):
			_trace_seen(t[0], "Hrafnsey", t[2])
	_trace_seen("hrafn_0", "Hrafnsey", "again")
	var paid := inv.count("coin") - coins
	var kept: int = char_data().get("traces", {}).size()
	print("TRACES count=%d dry=%d paid=%d kept=%d" % [life.traces.size(), dry, paid, kept])
	get_tree().quit()


## Testing aid: rain stops falling under a roof (it came through the boards), and starts again outside.
func debug_roofrain() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at := player.global_position
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8, 0.3, 8)
	cs.shape = bs
	roof.add_child(cs)
	add_child(roof)
	roof.global_position = at + Vector3(0, 4.0, 0)
	weather.kind = "rain"
	weather.k = 1.0
	set_physics_process(true)
	await get_tree().create_timer(3.0).timeout
	var dry_under: bool = not weather._rain.emitting and weather.sheltered
	roof.queue_free()
	await get_tree().create_timer(3.0).timeout
	var wet_out: bool = weather._rain.emitting and not weather.sheltered
	print("ROOFRAIN under=%s out=%s" % [dry_under, wet_out])
	get_tree().quit()


## Testing aid: the combat rework. Poise breaks under heavy blows but not under a trickle; a gunman's rounds
## fly where they can be seen; a champion is gilded and tougher; packs are mixed; heavy foes sweep.
func debug_rework() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	# Poise
	var w := spawn_at("warden", player.global_position + f * 12.0 + Vector3(0, 1.0, 0))
	w.set_meta("raid", true)
	w.set_physics_process(false)
	var pm: float = w.poise_max()
	LesserSpeeb.harm_kind = "bullet"
	w.hurt(pm * 0.3, f)
	var held: bool = w._broken <= 0.0
	LesserSpeeb.harm_kind = "blade"
	LesserSpeeb.harm_heavy = true
	w.hurt(pm * 0.3, f)
	LesserSpeeb.harm_heavy = false
	var broke: bool = w._broken > 0.0
	var h0: float = w.hp
	LesserSpeeb.harm_kind = ""
	w.hurt(10.0, f)
	var open: bool = h0 - w.hp > 12.0
	LesserSpeeb.harm_kind = ""
	w.die(false)
	# Champion
	var c := spawn_at("rusher", player.global_position + f * 14.0 + Vector3(0, 1.0, 0))
	c.set_meta("raid", true)
	c.set_physics_process(false)
	var hp1: float = c.max_hp
	c.become_champion("warded")
	var gilded: bool = c.max_hp > hp1 * 1.9 and str(c._name_l.text).begins_with("Warded")
	var ch0: float = c.hp
	LesserSpeeb.harm_kind = "bullet"
	c.hurt(10.0, f)
	LesserSpeeb.harm_kind = ""
	var warded: bool = absf((ch0 - c.hp) - 5.0) < 0.5
	c.die(false)
	# Packs
	var pk := pack_at(player.global_position + f * 400.0)
	# Rounds
	var g := spawn_at("unlit_gun", player.global_position + f * 16.0 + Vector3(0, 1.0, 0))
	g.set_meta("raid", true)
	var rounds := 0
	for i in 8 * 60:
		await get_tree().physics_frame
		for n in get_children():
			if n is LesserSpeeb.Bolt and n.look == "round":
				rounds += 1
		if rounds > 0:
			break
	g.die(false)
	# A heavy one's sweep reaches all round it
	var k := spawn_at("knight", player.global_position + f * 2.0 + Vector3(0, 1.0, 0))
	k.set_meta("raid", true)
	await get_tree().create_timer(0.5).timeout
	var ph := player.health
	k._attack_cd = 9.0
	k._begin_move("sweep", 1.3, f, 1.3 + k.spec.radius)
	await get_tree().create_timer(2.5).timeout
	var swept := player.health < ph
	k.die(false)
	print("REWORK poise_held=%s broke=%s open=%s champion=%s warded=%s pack=%d rounds=%s swept=%s" % [held, broke, open, gilded, warded, pk.size(), rounds > 0, swept])
	get_tree().quit()


## Testing aid: the empty-field test sets the ground, the arms and three forms, and sends three more when they fall.
func debug_field() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.field_test()
	await get_tree().create_timer(1.0).timeout
	var first: int = dev._field_foes.size()
	var armed: bool = player.weapon.gun() == "shotgun" and arms.melee == "hatchet"
	var open: bool = not safe_at(player.global_position) and land_at(player.global_position) == "ash"
	for e in dev._field_foes.duplicate():
		e.die(false)
	await get_tree().create_timer(0.5).timeout
	print("FIELD first=%d armed=%s open=%s kills=%d again=%d" % [first, armed, open, dev.field_kills, dev._field_foes.size()])
	get_tree().quit()


## Testing aid: a blow at a node throws chips (more on the last), and they clear away after.
func debug_chips() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	_debug_room(8)
	var best := -1
	for nd in nodes:
		if nd.kind == "rock" and int(nd.charges) == int(NODE_KINDS.rock.charges) and (best < 0 or nd.pos.distance_to(player.global_position) < nodes[best].pos.distance_to(player.global_position)):
			best = nd.id
	var nd: Dictionary = nodes[best]
	player.place(nd.pos + Vector3(2.0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	_gather(best)
	await get_tree().create_timer(0.2).timeout
	var first := gather_chips
	nd.charges = 1
	_gather(best)
	await get_tree().create_timer(0.2).timeout
	var last := gather_chips - first
	var heard := ",".join(gather_heard)
	await get_tree().create_timer(2.5).timeout
	var left := 0
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh and _chip_mats.values().has((c as MeshInstance3D).material_override):
			left += 1
	print("CHIPS first=%d last=%d left=%d heard=%s floats=%d fell=%d gone=%s" % [first, last, left, heard, gather_floats, gather_falls, not nd.node.visible])
	get_tree().quit()


## Testing aid: the first kill of a form opens its bestiary page (once), and the page is kept.
func debug_bestiary() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	slain_kinds.clear()
	var e := spawn_at("draugr", player.global_position + Vector3(20, 1, 20))
	on_enemy_slain(e)
	await get_tree().create_timer(0.3).timeout
	var page := str(hud._deed_title.text)
	var told := str(hud._deed_text.text)
	for d in hud._deed_queue:   # other deeds (first blood) may be shown before it
		page += str(d[0])
		told += str(d[1])
	var f := spawn_at("draugr", player.global_position + Vector3(-20, 1, 20))
	_bestiary(f)
	var once := slain_kinds.size() == 1
	var kept: bool = char_data().get("slain", {}).has("draugr")
	print("BESTIARY page=%s fire=%s once=%s kept=%s" % [page.contains("Draugr"), told.contains("Weak to fire"), once, kept])
	get_tree().quit()


## Testing aid: leaving right after hosting does not wait on the router's answer.
func debug_hostleave() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Net.host(24611, "leave test", false)
	var t0 := Time.get_ticks_msec()
	Net.leave("")
	var took := Time.get_ticks_msec() - t0
	# Leaving takes the game back to the title, so this check ends here
	print("HOSTLEAVE took=%d quick=%s offline=%s" % [took, took < 500, not Net.online])
	get_tree().quit()


## Testing aid: the old-tale forms roam their own isles, and fight as their kin do (the Shtriga drinks).
## Test (0.13 feel): a struck form rocks away and comes back; each sounds of what it is made of;
## the far forms warn before their ways.
func debug_feel() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	player.max_health = 999999.0
	player.health = 999999.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var rocked := true
	var back := true
	Arms.heard_matter.clear()
	for k in ["hollow", "saltbone", "glass_crawler"]:
		var at: Vector3 = player.global_position + f * 10.0
		at.y = terrain.height_at(at.x, at.z) + 1.0
		var e := spawn_at(k, at)
		e.set_physics_process(true)
		await get_tree().physics_frame
		e.hp = 99999.0
		e.max_hp = 99999.0
		e.hurt(30.0, f)
		player.weapon._impact_sounds({e: 30.0})
		rocked = rocked and e._flinch.length() > 0.02
		for i in 40:
			await get_tree().physics_frame
		back = back and e._flinch.length() < 0.01
		e.queue_free()
	var heard := ",".join(PackedStringArray(Arms.heard_matter.keys()))
	tells_seen.clear()
	for k in ["flicker", "tunnel_unlit", "geyser_wight", "raven_mask", "dust_choir", "grass_stalker"]:
		var at: Vector3 = player.global_position + f * 12.0 + f.cross(Vector3.UP) * randf_range(-6.0, 6.0)
		at.y = terrain.height_at(at.x, at.z) + 1.0
		var e := spawn_at(k, at)
		if e:
			e.mind = "hunt"
			e.set_meta("trait_t", 0.5)
	for i in 14 * 60:
		await get_tree().physics_frame
		player.health = 999999.0
	var told := tells_seen.keys()
	told.sort()
	print("FEEL rocked=%s back=%s heard=%s told=%s" % [rocked, back, heard, ",".join(PackedStringArray(told))])
	get_tree().quit()


## Test: the scanned forms stand on the ground at their height, walk by their own animation and can be struck high.
func debug_scanfoes() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var ok := 0
	var out := []
	var kin: Array = LesserSpeeb.SCANS.keys().filter(func(x): return LesserSpeeb.VARIANTS.has(x))
	for k in kin:
		var at: Vector3 = player.global_position + f * 14.0 + f.cross(Vector3.UP) * (ok - 1) * 4.0
		at.y = terrain.height_at(at.x, at.z) + 1.0
		var e := spawn_at(k, at)
		if e == null:
			out.append(k + "=none")
			continue
		e.set_physics_process(false)
		await get_tree().create_timer(0.6).timeout
		if is_instance_valid(e) and e.kind in ["serpent", "lampeater"]:
			# The sea looks once a second (Wasteland's foe-sea tick), so wait it out: at 0.6 s alone the serpent
			# was gone or not by chance, and the check failed whenever the look fell late
			await get_tree().create_timer(1.2).timeout
		if not is_instance_valid(e) or not e.is_alive():
			out.append(k + "=gone")   # (a sea serpent set down on land sinks back at the sea's next look)
			continue
		var body_ok: bool = e._scan != null and e._scan.get_child_count() > 0
		var moving: bool = e._scan_anim != null and e._scan_anim.is_playing()
		var tall := 0.0
		for mi in e._scan.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			tall = maxf(tall, ab.end.y - e.global_position.y)
		var head_up: bool = e.weak_point()[0].y > e.global_position.y
		if body_ok and moving and head_up and e.spec.name == LesserSpeeb.VARIANTS[k].name:
			ok += 1
		out.append("%s=%.1f" % [k, tall])
		e.queue_free()
	print("SCANFOES ok=%d/%d %s" % [ok, kin.size(), " ".join(out)])
	get_tree().quit()


func debug_folk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 23.0
	var seen := {}
	for il in terrain.isles:
		if WIsles.far(il):
			continue   # the Frostmark has its own draugr: only the near isles' tales here
		var c: Vector2 = il.c
		var roster: Array = forms_at(Vector3(c.x, terrain.height_at(c.x, c.y), c.y))
		for k in ["draugr", "nykur", "shtriga", "kulshedra"]:
			if k in roster:
				seen[k] = il.key
	var named := 0
	var pp := player.global_position
	for k in ["draugr", "nykur", "shtriga", "kulshedra"]:
		var e := spawn_at(k, pp + Vector3(30, 1, 30))
		if e and e.spec.name == LesserSpeeb.VARIANTS[k].name and e.is_alive():
			named += 1
		if e:
			e.queue_free()
	var sh := spawn_at("shtriga", pp + Vector3(-30, 1, -30))
	var drinks := false
	if sh:
		sh.hp = sh.max_hp * 0.5
		var before: float = sh.hp
		sh._afflict(player)
		drinks = sh.hp >= before + 25.0
		sh.queue_free()
	print("FOLK hrafn=%s kala=%s named=%d drinks=%s" % [seen.get("draugr", "") == "hrafn" and seen.get("nykur", "") == "hrafn",
		seen.get("shtriga", "") == "kala" and seen.get("kulshedra", "") == "kala", named, drinks])
	get_tree().quit()


func debug_isleground() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var holes := 0
	var off := 0
	var tried := 0
	var worst := ""
	for il in terrain.isles:
		var c: Vector2 = il.c
		var r: float = il.r
		var step := r / 14.0
		for j in range(-14, 15):
			for i in range(-14, 15):
				var x := c.x + i * step
				var z := c.y + j * step
				var y := terrain.height_at(x, z)
				if y < 1.0 or is_nan(y):
					continue
				tried += 1
				var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 60.0, z), Vector3(x, y - 60.0, z))
				q.collision_mask = 1
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					holes += 1
					worst = "%s hole at %d,%d" % [il.name, int(x), int(z)]
				elif absf(hit.position.y - y) > 1.5 and hit.collider.has_meta("ground"):
					off += 1
					worst = "%s off by %.1f" % [il.name, hit.position.y - y]
	print("ISLEGROUND tried=%d holes=%d off=%d %s" % [tried, holes, off, worst])
	get_tree().quit()


## Testing aid: the marsh at night in an ash storm, the thickest haze there is, stays under the cap.
func debug_fogcap() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var worst := 0.0
	for c in [12.0, 23.0]:
		clock = c
		air.thick = 2.3
		weather.kind = "ashstorm"
		weather.k = 1.0
		_apply_time(true)
		worst = maxf(worst, env.fog_density)
	print("FOGCAP worst=%.4f capped=%s" % [worst, worst <= FOG_CAP + 0.0001])
	get_tree().quit()


## Testing aid: nothing on screen that cannot be seen catches the mouse.
func debug_ghosts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	# Everything that shows for a moment and fades: once faded it must not still catch clicks
	hud.notify("A test.")
	hud.title_card("Test", "A test")
	hud.say("A test.", 1.0)
	ui.xp_gained(5)
	ui.saved_mark(true)
	await get_tree().create_timer(14.0).timeout
	var found: Array = []
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is Control and n.is_visible_in_tree() and n.mouse_filter == Control.MOUSE_FILTER_STOP:
			var a := 1.0
			var c: Node = n
			while c is CanvasItem:
				a *= c.modulate.a * c.self_modulate.a if c == n else c.modulate.a
				c = c.get_parent()
			if n is ColorRect:
				a *= n.color.a
			if a < 0.05 and n.size.x * n.size.y > 400.0:
				found.append("%s %s a=%.2f size=%s" % [n.get_path(), n.get_class(), a, n.size])
	print("GHOSTS n=%d" % found.size())
	for f in found:
		print("  " + f)
	get_tree().quit()


## Testing aid: a world and pilgrim kept by an older Brelm (put in place by tools/oldsave_test.sh)
## come back whole: the same day, beacons, buildings, pack, arms and standing, where they were
## left; then they are kept again by this version and read back.
func debug_oldsave() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(3.0).timeout
	var want = str_to_var(FileAccess.get_file_as_string(OS.get_environment("OLDSAVE_EXPECT")))
	if not want is Dictionary:
		print("OLDSAVE no fixture")
		get_tree().quit()
		return
	var diffs: Array = []
	var have := fixture_summary()
	for k in want:
		if k == "pos":
			if have.pos.distance_to(want.pos) > 6.0:
				diffs.append("pos %s -> %s" % [want.pos, have.pos])
		elif k == "items" or k == "pieces":
			for id in want[k]:
				if int(have[k].get(id, 0)) != int(want[k][id]):
					diffs.append("%s %s %d -> %d" % [k, id, int(want[k][id]), int(have[k].get(id, 0))])
		elif k == "owned" or k == "blades":
			for id in want[k]:
				if not id in have[k]:
					diffs.append("%s lost %s" % [k, id])
		elif k == "tier":
			for id in want.tier:
				if int(have.tier.get(id, 0)) != int(want.tier[id]):
					diffs.append("tier %s %d -> %d" % [id, int(want.tier[id]), int(have.tier.get(id, 0))])
		elif str(have.get(k)) != str(want[k]):
			diffs.append("%s %s -> %s" % [k, want[k], have.get(k)])
	save_all()
	var again = Game.read_var_safe(world_path(slot))
	var char_again = Game.read_var_safe(_char_path())
	var kept: bool = again is Dictionary and char_again is Dictionary and int(again.get("day", -1)) == day and again.get("pieces", {}).size() == pieces.size()
	print("OLDSAVE from=%s same=%s kept=%s diffs=%d" % [OS.get_environment("OLDSAVE_FROM"), diffs.is_empty(), kept, diffs.size()])
	for d in diffs:
		print("  " + d)
	get_tree().quit()


## Testing aid: how much a pilgrim come in by a WebRTC link sends and gets over a minute in the waste
## (what the TURN relay would carry for them, were the link relayed).
func debug_linkrate() -> void:
	while not ready_world or snap_wait:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(5.0).timeout
	var up0 := Net.tunnel.bytes_up
	var down0 := Net.tunnel.bytes_down
	var secs := float(OS.get_environment("LINKRATE_SECS")) if OS.get_environment("LINKRATE_SECS") != "" else 60.0
	# Walk about, as a pilgrim does, so the host has movement to send back
	var t := 0.0
	while t < secs:
		var a := t * 0.4
		player.velocity = Vector3(cos(a), 0, sin(a)) * 5.0
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	var up := (Net.tunnel.bytes_up - up0) / secs / 1024.0
	var down := (Net.tunnel.bytes_down - down0) / secs / 1024.0
	print("LINKRATE link=%s up_kbs=%.1f down_kbs=%.1f players=%d" % [Net.via_link, up, down, Net.players.size()])
	get_tree().quit()


## Testing aid: an autosave is written in the background, and the save it leaves reads back whole.
func debug_bgsave() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	day = 77
	var t0 := Time.get_ticks_usec()
	save_all(true)
	var bg_ms := (Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	_save_wait()
	var wr_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var d = Game.read_var_safe(world_path(slot))
	var back: bool = d is Dictionary and int(d.get("day", -1)) == 77
	day = 78
	save_all(true)
	save_all()   # a save at once waits for the one in the background
	d = Game.read_var_safe(world_path(slot))
	print("BGSAVE back=%s after=%s call_ms=%.1f write_ms=%.1f" % [back, d is Dictionary and int(d.get("day", -1)) == 78, bg_ms, wr_ms])
	get_tree().quit()


## Testing aid: a swarm of spat bolts shares one look, and only a few carry a light.
func debug_bolts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bs: Array = []
	for i in 20:
		var b := LesserSpeeb.Bolt.new()
		b.level = self
		b.life = 30.0
		add_child(b)
		b.global_position = player.global_position + Vector3(i, 40, 0)
		bs.append(b)
	var lights := 0
	for b in bs:
		for c in b.get_children():
			if c is OmniLight3D:
				lights += 1
	var one_mat: bool = bs[0].get_child(1).material_override == bs[19].get_child(1).material_override
	for b in bs:
		b.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("BOLTS lights=%d shared=%s freed=%s" % [lights, one_mat, LesserSpeeb.Bolt.lit == 0])
	get_tree().quit()


## Testing aid: no more than MAX_VOICES sounds play in the world, and a loud one near takes a faint one's place.
func debug_voices() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var cam := get_viewport().get_camera_3d()
	var at: Vector3 = cam.global_position if cam else player.global_position
	# A few far ones begin each frame (STARTS_A_FRAME), so ten on one frame start only that many (0.44)
	await get_tree().process_frame
	var was := _voices.size()
	for i in 10:
		sfx("horror_deep", -20, at + Vector3(100, 0, 0))
	var frame_cap: bool = _voices.size() - was == STARTS_A_FRAME
	for i in 60:
		if i % STARTS_A_FRAME == 0:
			await get_tree().process_frame
		sfx("horror_deep", -20, at + Vector3(100, 0, 0))
	var faint: int = _voices.filter(func(v): return is_instance_valid(v) and not v.is_queued_for_deletion()).size()
	sfx("horror_deep", 0, at + Vector3(2, 0, 0))
	var near_in: bool = _voices.any(func(v): return is_instance_valid(v) and v.volume_db == 0.0)
	print("VOICES capped=%s n=%d near_in=%s frame_cap=%s" % [faint <= MAX_VOICES, faint, near_in, frame_cap])
	get_tree().quit()


## Testing aid: the playtest log notes goals, the first of each kind, and the gap between them.
func debug_playlog() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	award("ruin")
	await get_tree().create_timer(1.1).timeout
	award("beacon")
	award("ruin")
	var path := WPlaylog.path()
	WPlaylog.end()
	var text := FileAccess.get_file_as_string(path)
	print("PLAYLOG begun=%s first_beacon=%s two_ruins=%s gap=%s ended=%s" % [text.contains("Sitting begun"), text.contains("beacon lit (first beacon)"),
		text.count("ruin found") == 2, text.contains("0:00:01 since the last goal"), text.contains("first beacon at")])
	get_tree().quit()


## Testing aid: night pace sets how many nights are named and how big the waves are.
func debug_pace() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var out := []
	for v in 3:
		var r := rules.duplicate()
		r["pace"] = v
		# An earlier check may have sworn the Hunted vow (it names every night), and set_rules keeps vows
		rules["vow_hunted"] = 0
		set_rules(r)
		Game.wrules["vow_hunted"] = 0
		var named := 0
		for n in range(3, 60):
			if night_theme_for(n) != "":
				named += 1
		out.append("%d/%.2f" % [named, float(WRules.pace()[0])])
	var ns: Array = out.map(func(x): return int(str(x).get_slice("/", 0)))
	print("PACE " + " ".join(out) + " rising=%s" % [ns[0] < ns[1] and ns[1] < ns[2] and ns[0] >= 8 and ns[2] <= 50])
	get_tree().quit()


## Testing aid: each beacon's vigil draws from its own land, the fouled send the drowned, and the ninth's
## great one rises, smothers, can be broken off, calls up the fouled, turns to its last loop and falls (WMouth).
func debug_vigils() -> void:
	finale.debug_vigils()


## Testing aid: the load each kind of vigil puts on a keeper (see WVigils.debug_load).
func debug_vigilload() -> void:
	WVigils.debug_load(self)


## Testing aid: a vigil's wave comes from one side, well off the keepers, and runs in; its music is the vigil's.
func debug_vigilwave() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.die(false)
	var bowl: Vector3 = beacon_nodes[0].pos
	player.place(bowl + Vector3(0, 2.5, 8), 0.0)
	await get_tree().create_timer(1.0).timeout
	vigils[0] = 120.0
	_vigil_t = 0.0
	await get_tree().create_timer(0.6).timeout
	var foes: Array = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("rush"))
	var near := INF
	var dirs := Vector2.ZERO
	var d0 := 0.0
	for e in foes:
		near = minf(near, e.global_position.distance_to(player.global_position))
		var v: Vector3 = (e.global_position - bowl)
		dirs += Vector2(v.x, v.z).normalized()
		d0 += e.global_position.distance_to(player.global_position)
	var one_side: bool = foes.size() > 0 and dirs.length() / foes.size() > 0.75
	await get_tree().create_timer(4.0).timeout
	var d1 := 0.0
	var n1 := 0
	for e in foes:
		if is_instance_valid(e) and e.is_alive():
			d1 += e.global_position.distance_to(player.global_position)
			n1 += 1
	var closing: bool = n1 > 0 and d1 / n1 < d0 / maxi(foes.size(), 1) - 10.0
	var tune: String = music.want() if music else "none"
	print("VIGILWAVE n=%d far=%s one_side=%s closing=%s music=%s near=%.0f" % [foes.size(), near > 45.0, one_side, closing, tune, near])
	get_tree().quit()


## Testing aid: the night's prowlers (0.43) come up ahead of a pilgrim out on the roads, a few at a time, and
## never in a town's watch or about a burning beacon's vigil.
func debug_prowl() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.die(false)
	# Out on the roads (the second band of the reach), on open ground
	var spot := Vector3.INF
	for ring in range(1, 40):
		for j in 16:
			var q := spawn_pos + Vector3(cos(TAU * j / 16.0), 0, sin(TAU * j / 16.0)) * ring * 25.0
			q.y = terrain.height_at(q.x, q.z)
			if reach_band(q) == 1 and not terrain.is_water(q.x, q.z, -0.2) and prowl.open_here(q):
				spot = q
				break
		if spot != Vector3.INF:
			break
	player.place(spot + Vector3(0, 0.5, 0), 0.0)
	nights = 0
	clock = fposmod(weather.dusk() + 1.0, 24.0)   # the world's own tick would call the dawn back
	_w_nightfall(day)
	await get_tree().create_timer(0.5).timeout
	var made := 0
	var held := 0
	var dmin := INF
	var dmax := 0.0
	for k in 6:
		prowl._t.clear()
		prowl._t[player.get_instance_id()] = 0.0
		var before := enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("prowl")).size()
		prowl.host_tick(0.1)
		await get_tree().create_timer(0.3).timeout
		var now: Array = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("prowl"))
		made += now.size() - before
		held = maxi(held, prowl.count_near(player.global_position))
		for e in now:
			var d: float = Vector2(e.global_position.x - spot.x, e.global_position.z - spot.z).length()
			dmin = minf(dmin, d)
			dmax = maxf(dmax, d)
	var capped: bool = held <= int(WProwl.HELD[1])
	# In a town's watch: none
	var town := Vector3(WPlaces.spos(WPlaces.settle_at.keys()[0]).x, 0, WPlaces.spos(WPlaces.settle_at.keys()[0]).y)
	town.y = terrain.height_at(town.x, town.z)
	var watch_open: bool = prowl.open_here(town)
	# Keeping a burning beacon: none
	vigils[0] = 120.0
	var vigil_open: bool = prowl.open_here(beacon_nodes[0].pos + Vector3(30, 0, 0))
	vigils.erase(0)
	print("PROWL band=%d made=%d held=%d capped=%s near=%.0f far=%.0f watch_open=%s vigil_open=%s" % [reach_band(spot), made, held, capped, dmin, dmax, watch_open, vigil_open])
	get_tree().quit()


## Testing aid: satchels are taken by walking over them, but what one has just put down stays until one walks off.
func debug_autoloot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	auto_take_on = true
	for i in inv.slots.size():
		inv.slots[i] = null   # earlier checks in the same world may have filled the pack
	var at := player.global_position
	var bone0 := inv.count("bone")
	shared("_rq_satchel", [Net.me(), at + Vector3(1.0, 0, 0), [["bone", 5]], false])
	await get_tree().create_timer(2.0).timeout
	var took: bool = inv.count("bone") == bone0 + 5
	_drop_ms = Time.get_ticks_msec()
	shared("_rq_satchel", [Net.me(), at + Vector3(0, 0, 1.0), [["bone", 3]], false])
	await get_tree().create_timer(2.0).timeout
	var stayed: bool = inv.count("bone") == bone0 + 5
	var fwd := player.global_position + Vector3(8, 0, 0)
	player.place(Vector3(fwd.x, terrain.height_at(fwd.x, fwd.z) + 1.0, fwd.z), 0.0)
	await get_tree().create_timer(1.0).timeout
	player.place(at, 0.0)
	await get_tree().create_timer(2.0).timeout
	var back: bool = inv.count("bone") == bone0 + 8
	Game.auto_loot = false
	shared("_rq_satchel", [Net.me(), at + Vector3(-1.0, 0, 0), [["bone", 2]], false])
	await get_tree().create_timer(2.0).timeout
	var off_ok: bool = inv.count("bone") == bone0 + 8
	Game.auto_loot = true
	print("AUTOLOOT took=%s stayed=%s back=%s off=%s" % [took, stayed, back, off_ok])
	get_tree().quit()


## Testing aid: a new survivor's shots wander wider, and hitting with a kind of gun steadies every gun of that kind
## (0.43: pistols, shotguns, rifles, automatics, heavy guns, rockets and flame), with a little carried over to the rest.
func debug_gunskill() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	skills.use = {}
	var w: Arms = player.weapon
	var g: String = w.gun()
	var kind := WSkills.kind_of(g)
	w._spec_cache.clear()
	var s0: float = w.shot_spread()
	var a0: float = w.sway_amp(true)
	var lv0: int = skills.shot_level(kind)
	# Every gun is of exactly one kind
	var all_kinded := true
	for id in ArmsDB.GUNS:
		var n := 0
		for k in WSkills.KINDS:
			n += 1 if id in WSkills.KINDS[k].guns else 0
		all_kinded = all_kinded and n == 1
	# Another kind's practice: this kind gains only the carried quarter
	var other: String = "carbine" if kind != "rifles" else "pistol"
	skills.practise(other, WSkills.shot_need(4))
	var carried: bool = skills.shot_points(kind) == int(round(WSkills.shot_need(4) * WSkills.CARRY)) and skills.shot_level(WSkills.kind_of(other)) == 4
	var apart: bool = skills.shot_level(kind) < 4
	skills.practise(g, WSkills.shot_need(WSkills.SHOT_MAX))
	w._spec_cache.clear()
	var lv1: int = skills.shot_level(kind)
	var s1: float = w.shot_spread()
	var a1: float = w.sway_amp(true)
	var bonus: float = WSkills.shot_spread(lv1)
	print("GUNSKILL start=%d top=%d wider=%s steadier=%s blade_free=%s top_mult=%.2f text=%s" % [lv0, lv1, s0 > s1 * 1.3, a0 > a1 * 1.25,
			not ArmsDB.GUNS.has("blade"), bonus, WSkills.shot_text(lv0, kind)])
	# Every fifth rank's gift (0.44): at the top, all four are had, and the gun in hand shows them
	var kg: Dictionary = skills.kind_gifts(g)
	var gifts: bool = WSkills.KIND_GIFTS.size() == 4 and kg.reload < 1.0 and kg.aim > 1.0 and kg.kick < 1.0 and kg.dmg > 1.0 \
		and skills.kind_gifts("blade").dmg == 1.0
	print("GUNSKILL kinds=%d all_kinded=%s carried=%s apart=%s gifts=%s names=%s gun=%s kind=%s" % [WSkills.KINDS.size(), all_kinded, carried, apart, gifts,
		WSkills.SHOT_RANKS.size() == WSkills.SHOT_MAX + 1, g, kind])
	get_tree().quit()


## Testing aid (0.43): levels, skills and mastery are paced to the road, not maxed in the first evenings.
## Hours are worked out at the road's own rates (1,750 experience an hour at home, 2,600 in the far lands from
## about hour 62, as tools/roadbot.py counts them; about 270 points of practice an hour with the gun mostly carried).
func debug_pacing() -> void:
	var bits: Array = []
	var all := true
	# Levels: 30 near hour 61, the last near the end of the road, and past level 10 never more than 4.5 hours apart
	var c := 0.0
	var at := {}
	var worst := 0.0
	var even := true
	var last_gap := 0.0
	for lv in range(1, WSkills.MAX_LEVEL):
		var h0: float = c / 1750.0 if c < 1750.0 * 62.0 else 62.0 + (c - 1750.0 * 62.0) / 2600.0
		c += WSkills.need(lv)
		var h1: float = c / 1750.0 if c < 1750.0 * 62.0 else 62.0 + (c - 1750.0 * 62.0) / 2600.0
		at[lv + 1] = h1
		if lv >= 10:
			worst = maxf(worst, h1 - h0)
			if h1 - h0 > 4.5:
				even = false
		last_gap = h1 - h0
	var lv_ok: bool = WSkills.MAX_LEVEL == 50 and at[30] > 55.0 and at[30] < 70.0 and at[WSkills.MAX_LEVEL] > 120.0 and at[WSkills.MAX_LEVEL] < 140.0 and even and at[10] > 3.0
	bits.append("levels l10=%.1fh l30=%.1fh l42=%.1fh l50=%.1fh worst_gap=%.1fh last_gap=%.1fh ok=%s" % [at[10], at[30], at[42], at[WSkills.MAX_LEVEL], worst, last_gap, lv_ok])
	all = all and lv_ok
	# More ranks than points: no one learns everything, even at the last level
	var ranks := 0
	for id in WSkills.SKILLS:
		ranks += int(WSkills.SKILLS[id].ranks)
	var pts: int = WSkills.MAX_LEVEL - 1
	var choose_ok: bool = ranks >= pts + 15 and WSkills.TREES.size() == 5
	bits.append("choose ranks=%d points=%d ok=%s" % [ranks, pts, choose_ok])
	all = all and choose_ok
	# Mastery: the first move within the first hours with a gun, Legend a long arc (bible: a slow arc on the fastest loop)
	var per_h := 270.0
	var m3: float = WSkills.use_need(3) / per_h
	var m6: float = WSkills.use_need(6) / per_h
	var m9: float = WSkills.use_need(WSkills.USE_MAX) / per_h
	# A kind (0.44): twenty ranks, the first within the first hour, the top a climb of most of the road
	var k1: float = WSkills.shot_need(1) / per_h
	var k10: float = WSkills.shot_need(10) / per_h
	var k9: float = WSkills.shot_need(WSkills.SHOT_MAX) / per_h
	var m_ok: bool = m3 > 0.5 and m3 < 3.0 and m6 > 6.0 and m6 < 16.0 and m9 > 20.0 and m9 < 60.0 and WSkills.SHOT_MAX == 20 \
		and k1 < 0.5 and k10 > 10.0 and k10 < 25.0 and k9 > 70.0 and k9 < 120.0 and k9 > 2.0 * m9
	bits.append("mastery seasoned=%.1fh veteran=%.1fh legend=%.1fh kind_10=%.1fh kind_top=%.1fh ok=%s" % [m3, m6, m9, k10, k9, m_ok])
	all = all and m_ok
	# A save from before 0.43 keeps each gun's rank (and so its moves), and its level, which may now rise past 42
	var old := WSkills.new()
	old.from_data({"level": 42, "xp": 0, "points": 0, "use": {"shotgun": WSkills.old_use_need(9) + 300, "pistol": WSkills.old_use_need(3) + 10, "smg": WSkills.old_use_need(6), "sniper": 4}})
	var kept: bool = old.use_level("shotgun") == 9 and old.use_level("pistol") == 3 and old.use_level("smg") == 6 and old.techs("smg") == 2 and old.use_level("sniper") == 0
	var again := WSkills.new()
	again.from_data(old.to_data())
	kept = kept and again.use == old.use
	old.gain(WSkills.need(42))
	kept = kept and old.level == 43 and old.points == 1
	# A save from 0.43, when a kind had nine ranks: ranked on the twenty from the practice it has (Stefan: the old
	# points are a smaller part of the longer climb), and its guns' own ranks untouched
	var o43 := WSkills.new()
	var pts43: int = int(round(20.0 * pow(6, 2.9))) + 5   # rank 6 of 9 under 0.43's curve
	o43.from_data({"level": 20, "pace": 2, "use": {"shotgun": pts43}})
	var steady: bool = o43.shot_level("shotguns") == 8 and o43.use.shotgun == pts43
	kept = kept and steady
	bits.append("old_save kept=%s kinds_rescaled=%s" % [kept, steady])
	all = all and kept
	# Gun-work: each skill works only with its own kind
	var gw := WSkills.new()
	gw.points = 2
	var learnt: bool = gw.learn("scattergun") and gw.learn("marksman")
	var own_kind: bool = gw.gunwork("shotgun").spread < 1.0 and gw.gunwork("hand_cannon").reload < 1.0 and gw.gunwork("pistol").spread == 1.0 \
		and gw.gunwork("sniper").kick < 1.0 and gw.gunwork("smg").kick == 1.0 and gw.gunwork("rocket").dmg == 1.0
	var every_kind := true
	for id in WSkills.TREES.gunwork.skills:
		every_kind = every_kind and WSkills.KINDS.has(str(WSkills.SKILLS[id].get("kind", "")))
	var gw_ok: bool = learnt and own_kind and every_kind and WSkills.TREES.gunwork.skills.size() == WSkills.KINDS.size()
	bits.append("gunwork own_kind=%s every_kind=%s ok=%s" % [own_kind, every_kind, gw_ok])
	all = all and gw_ok
	print("PACING " + "  ".join(bits))
	print("PACING all=%s" % all)
	get_tree().quit()


## Testing aid: vows are kept once sworn, and each one bites and pays.
func debug_vows() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var sell0: float = skills.sell_mult()
	skills.use["pistol"] = 0
	skills.practise("pistol", 3)
	var p0: int = int(skills.use["pistol"])
	var named0 := 0
	for n in range(3, 40):
		if night_theme_for(n) != "":
			named0 += 1
	var r := rules.duplicate()
	r["vow_glass"] = 1
	r["vow_hunted"] = 1
	r["vow_tithe"] = 1
	set_rules(r)   # sworn only when a world begins: this must not take
	var locked: bool = not WRules.sworn("vow_glass")
	_w_rules(r)    # as if the world had begun under them
	skills.use["pistol"] = 0
	skills.practise("pistol", 3)
	var p1: int = int(skills.use["pistol"])
	var named1 := 0
	for n in range(3, 40):
		if night_theme_for(n) != "":
			named1 += 1
	print("VOWS locked=%s learn=%d->%d sell=%.2f->%.2f named=%d->%d text=%s" % [locked, p0, p1, sell0, skills.sell_mult(), named0, named1, WRules.vows_text()])
	get_tree().quit()


func debug_fullmap() -> void:
	revealed.fill(1)
	for k in WPlaces.SETTLEMENTS:
		visited[k] = true
	for r in ruins:
		known_ruins[r.id] = true
	ui.open_map()
	var counts := {}
	for nd in nodes:
		counts[nd.kind] = counts.get(nd.kind, 0) + 1
	print("SEED ", world_seed, " nodes ", counts)


## Testing aid: earns a few levels, learns some skills, and checks that they take hold and are kept.
func debug_skills() -> void:
	await get_tree().create_timer(1.0).timeout
	print("SKILLS start level %d xp %d points %d hp %.0f pack %d" % [skills.level, skills.xp, skills.points, player.max_health, inv.slots.size()])
	if skills.level == 1:
		award("beacon", 4.0)
		print("SKILLS after 1000 xp: level %d xp %d points %d" % [skills.level, skills.xp, skills.points])
		for id in ["hardy", "hardy", "scavenger", "light_step", "steady_hand", "thrift", "deep_pockets"]:
			print("SKILLS learn %s: %s (%s)" % [id, skills.learn(id), skills.blocked(id)])
		print("SKILLS hp %.0f speed %.2f pack %d dmg %.2f cost floor %s" % [player.max_health, player.walk_speed, inv.slots.size(), player.weapon.damage_mult, skills.cost(Items.PIECES["floor"].cost)])
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()


## Test: the Arms page of the pack, with a bench at hand and enough to make things.
func debug_armsshot() -> void:
	await get_tree().create_timer(2.0).timeout
	for it in [["scrap", 40], ["scrap", 30], ["wood", 30], ["oil", 6], ["cloth", 8], ["salt", 120], ["coin", 12], ["bandage", 3], ["bone", 14], ["boots", 1]]:
		inv.add(it[0], it[1])
	ui.debug_bench = true
	arms.owned.append("machine_gun")
	arms.primary = "machine_gun"
	arms.parts["machine_gun"] = ["red_dot", "foregrip"]
	arms.mounts["machine_gun"] = ["red_dot", "foregrip"]
	arms.tier["machine_gun"] = 1
	arms.wear = {"body": "padded_coat", "head": "hood"}
	arms.relics = ["claw"]
	rearm()
	_save_t = 9999.0
	ready_world = false
	if "pack" in OS.get_cmdline_user_args():
		ui._sel = 0
		ui.open_inventory("pack")
	elif not "hud" in OS.get_cmdline_user_args():
		ui.open_inventory("arms")


## Test: a camp is raided; forms near it otherwise are taken by the safe ground.
func debug_raid() -> void:
	await get_tree().create_timer(2.0).timeout
	var c := player.global_position + Vector3(4, 0, 0)
	builder._rq_build(1, "campfire", c, 0.0)
	await get_tree().create_timer(0.5).timeout
	print("RAID safe at camp ", safe_at(c), " base ", base_at(c), " safe 100 m off ", safe_at(c + Vector3(100, 0, 0)))
	var stray := spawn_at("rusher", c + Vector3(10, 1.5, 0))
	clock = 21.0
	night = true
	nights = 3
	await get_tree().create_timer(3.0).timeout
	print("RAID stray taken: ", not is_instance_valid(stray) or not stray.is_alive())
	var before := alive_count()
	_night_wave()
	await get_tree().create_timer(0.5).timeout
	print("RAID night wave near camp spawned ", alive_count() - before)
	var keep := RAID_CHANCE
	nights = 3
	for i in 40:
		_maybe_raid()
		if not raiding.is_empty():
			break
	await get_tree().create_timer(24.0).timeout
	var raiders := enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("raid")).size()
	print("RAID raiding ", raiding.keys(), " raiders alive ", raiders)
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Test: the new pieces of a camp, a planter grown and lifted, two waystones paired.
func debug_camp() -> void:
	await get_tree().create_timer(2.0).timeout
	var c := player.global_position
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	inv.add("tuber_seed", 3)
	inv.add("wood", 30)
	var at := func(f: float, sd: float) -> Vector3:
		var p: Vector3 = c + fwd * f + side * sd
		return Vector3(p.x, terrain.height_at(p.x, p.z), p.z)
	builder._rq_build(1, "campfire", at.call(6.0, 0.0), 0.0)
	builder._rq_build(1, "torch", at.call(5.0, -3.0), 0.0)
	builder._rq_build(1, "planter", at.call(6.0, 3.5), player.yaw)
	builder._rq_build(1, "portal", at.call(11.0, -1.5), player.yaw)
	builder._rq_build(1, "portal", at.call(60.0, 30.0), player.yaw)
	builder._rq_build(1, "stairs", at.call(9.0, 5.0), player.yaw)
	builder._rq_build(1, "bedroll", at.call(4.0, 2.0), player.yaw)
	await get_tree().create_timer(0.5).timeout
	var planter := -1
	var portals: Array = []
	for pid in pieces:
		if pieces[pid].kind == "planter":
			planter = pid
		if pieces[pid].kind == "portal":
			portals.append(pid)
	inv.take("tuber_seed", 1)
	_rq_plant(1, planter, "tuber_seed")
	print("CAMP planted, left %.1f h" % crop_left(planter))
	pieces[planter].sown -= 13.0
	_crop_look(planter)
	print("CAMP after 13 h, left %.1f h" % crop_left(planter))
	pieces[planter].sown -= 2.0
	var before := inv.count("tuber")
	_rq_harvest(1, planter)
	print("CAMP harvested tubers ", inv.count("tuber") - before, " crop now '", pieces[planter].crop, "'")
	_rq_plant(1, planter, "tuber_seed")
	pieces[planter].sown -= 9.0
	_crop_look(planter)
	_rq_portal_name(portals[0], "Ember Hill")
	print("CAMP pair before ", portal_pair(portals[0]))
	_rq_portal_name(portals[1], "ember hill")
	print("CAMP pair after ", portal_pair(portals[0]), " ", portal_pair(portals[1]))
	print("CAMP safe by torch ", base_at(at.call(5.0, -3.0)), " food ", food, " rest ", rest)
	food = 15.0
	rest = 10.0
	var hp := player.health
	eat("meat")
	print("CAMP ate meat: food ", food, " hp ", hp, " -> ", player.health)
	clock = 22.0
	night = true
	vote_sleep(true)
	await get_tree().create_timer(5.0).timeout
	print("CAMP after sleep vote clock %.2f rest %.0f" % [clock, rest])
	if "guide" in OS.get_cmdline_user_args():
		ui.open_inventory("build")
	elif "bar" in OS.get_cmdline_user_args():
		builder.toggle()
		builder.sel = Items.PIECE_ORDER.find("portal")
		builder._hint()
	elif "portal" in OS.get_cmdline_user_args():
		ui.open_portal(portals[0])
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Test: one of every kind of form, frozen in a row before the eye.
func debug_formshot() -> void:
	await get_tree().create_timer(2.0).timeout
	combat_frozen = true
	var c := player.global_position
	var fwd := -player.global_transform.basis.z
	var side := player.global_transform.basis.x
	var ks: Array = ["rusher", "idol", "elite", "brute", "howler", "lurker", "spider", "bloater", "spitter", "swarm"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			ks = Array(a.substr(6).split(","))
	for i in ks.size():
		var p := c + fwd * 7.0 + side * (i - (ks.size() - 1) * 0.5) * 2.2
		p.y = terrain.height_at(p.x, p.z) + 1.5
		var e := spawn_at(ks[i], p)
		e._buried = 0.0
		e.rotation.y = player.yaw + PI + 0.5
		e._bar_t = 99.0
	if DisplayServer.get_name() == "headless":
		await get_tree().create_timer(3.0).timeout
		for e in enemies:
			if is_instance_valid(e):
				print("FORM ", e.kind, " ", e.spec.name, " at y %.2f over ground %.2f" % [e.global_position.y, terrain.height_at(e.global_position.x, e.global_position.z)])
		get_tree().quit()


func debug_chest() -> void:
	await get_tree().create_timer(2.0).timeout
	inv.add("wood", 40)
	var spot := player.global_position + Vector3(3, 0, 0)
	builder._rq_build(1, "chest", spot, 0.0)
	await get_tree().create_timer(0.5).timeout
	for pid in pieces:
		print("CHEST piece ", pid, " ", pieces[pid].kind, " holds ", containers.get("p%d" % pid))
		_rq_open(1, "p%d" % pid)
	await get_tree().create_timer(0.5).timeout
	for pid in pieces:
		print("CHEST after open ", containers.get("p%d" % pid))
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Testing aid: holding interact on a chest stores what it already holds, and nothing else.
func debug_chest_store() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("wood", 40)
	var spot := player.global_position + Vector3(3, 0, 0)
	var before := pieces.keys()
	builder._rq_build(Net.me(), "chest", spot, 0.0)
	await get_tree().create_timer(0.5).timeout
	var pid = pieces.keys().filter(func(k): return not k in before and pieces[k].kind == "chest").front()
	var id := "p%d" % pid
	var body: StaticBody3D = pieces[pid].node.get_meta("body")
	var held: bool = body.has_meta("on_hold") and str(body.get_meta("hold_prompt", "")) != ""
	containers[id] = [["salt", 5]]
	containers[id].resize(12)
	for i in inv.slots.size():
		inv.take_slot(i)
	inv.add("salt", 7)
	inv.add("bandage", 2)
	(body.get_meta("on_hold") as Callable).call()
	await get_tree().create_timer(0.3).timeout
	var salt_in := 0
	for it in containers[id]:
		if it != null and str(it[0]) == "salt":
			salt_in += int(it[1])
	var ok: bool = held and salt_in == 12 and inv.count("salt") == 0 and inv.count("bandage") == 2
	print("CHESTSTORE held=%s salt_in=%d pack_salt=%d bandage=%d ok=%s" % [held, salt_in, inv.count("salt"), inv.count("bandage"), ok])
	get_tree().quit()


## Testing aid: typing a chest's name with letters that are also hotkeys.
func debug_chestname() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("wood", 40)
	builder._rq_build(1, "chest", player.global_position + Vector3(3, 0, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var pid := -1
	for k in pieces:
		if pieces[k].kind == "chest":
			pid = k
	_rq_open(1, "p%d" % pid)
	await get_tree().create_timer(0.5).timeout
	var field: LineEdit = null
	for n in ui.find_children("*", "LineEdit", true, false):
		field = n
	field.grab_focus()
	await get_tree().process_frame
	for k in [KEY_M, KEY_J, KEY_I, KEY_K, KEY_B, KEY_R]:
		for down in [true, false]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			ev.keycode = k
			ev.unicode = k + 32
			ev.pressed = down
			Input.parse_input_event(ev)
			await get_tree().process_frame
	var ent := InputEventKey.new()
	ent.physical_keycode = KEY_ENTER
	ent.keycode = KEY_ENTER
	ent.pressed = true
	Input.parse_input_event(ent)
	await get_tree().create_timer(1.5).timeout
	print("CHESTNAME text=%s panel=%s saved=%s" % [field.text if is_instance_valid(field) else "?", ui._panel_name, pieces[pid].get("name", "")])
	get_tree().quit()


func debug_skillshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	award("beacon", 6.0)
	for id in ["hardy", "hardy", "steady_hand", "scattergun", "sidearm"]:
		skills.learn(id)
	if OS.get_environment("SHOT_SCALE") != "":   # one of the menu sizes, by its place in Game.UI_SCALES
		Game.ui_scale = clampi(int(OS.get_environment("SHOT_SCALE")), 0, Game.UI_SCALES.size() - 1)
		Game.apply_display()
	ui.open_skills()
	if OS.get_environment("SHOT_OUT") != "":   # a picture of the page, with all five trees (0.43)
		await get_tree().create_timer(2.0).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
		get_tree().quit()


## Testing aid: many nights' waves far from shelter, counting what comes that can hardly be seen.
func debug_unseen_nights() -> void:
	await get_tree().create_timer(1.0).timeout
	var at := player.global_position + Vector3(300, 0, 300)
	at.y = terrain.height_at(at.x, at.z) + 2.0
	player.place(at, 0.0)
	await get_tree().create_timer(1.0).timeout
	nights = 6
	print("UNSEEN pre targets=%d safe=%s pos=%s" % [targets().size(), safe_at(player.global_position), player.global_position])
	for k in 40:
		_night_wave()
		await get_tree().process_frame
		for e in foes.values():
			if is_instance_valid(e) and e.kind != "unseen":
				e.die(false)
	await get_tree().create_timer(1.0).timeout
	print("UNSEEN NIGHTS count=%d alive=%d" % [_unseen_count(), alive_count()])
	get_tree().quit()


## Testing aid (polish pass, 2.1): a task of the daily work can be let go and frees its place; the beacon road
## and the tales cannot be.
func debug_qdrop() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	quests.refresh_offers()
	var errand := ""
	for k in quests.offers:
		for o in quests.offers[k]:
			if errand == "" and str(o.id) == "":
				errand = str(o.title)
				quests.rq_accept(Net.me(), str(k), errand)
	var eq := ""
	for qid in quests.quests:
		if str(qid).begins_with("q") and quests.quests[qid].state == "active":
			eq = str(qid)
	quests.rq_accept(Net.me(), "cinderwick", "story_wagon")
	var n0: int = quests.active().size()
	var can_e: bool = eq != "" and WQuests.can_drop(quests.quests[eq])
	var can_s: bool = quests.quests.has("story_wagon") and WQuests.can_drop(quests.quests["story_wagon"])
	var can_m: bool = WQuests.can_drop(quests.quests["main"])
	quests.tracked = eq
	shared("_rq_qdrop", [Net.me(), eq])
	shared("_rq_qdrop", [Net.me(), "story_wagon"])
	shared("_rq_qdrop", [Net.me(), "main"])
	await get_tree().create_timer(0.3).timeout
	print("QDROP errand=%s can=%s,%s,%s gone=%s kept=%s,%s freed=%s untracked=%s" % [eq != "", can_e, can_s, can_m, not quests.quests.has(eq), quests.quests.has("story_wagon"), quests.quests.has("main"), quests.active().size() == n0 - 1, quests.tracked != eq])
	get_tree().quit()


## Testing aid (polish pass, 2.3): a satchel holding what a tale waits for (here the wagon's keepsake, as a
## herald's name-plate would be) does not blow away at dawn; an ordinary one beside it does.
func debug_questsatchel() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	quests.refresh_offers()
	quests.rq_accept(Net.me(), "cinderwick", "story_wagon")
	var q: Dictionary = quests.quests.get("story_wagon", {})
	if not q.is_empty():
		q.stage = 2   # at the hand-in to Tobin
	var far := player.global_position + Vector3(400, 0, 0)
	day = 10
	var before := satchels.keys()
	_rq_satchel(0, far, [["keepsake", 1]], false)
	_rq_satchel(0, far + Vector3(0, 0, 6), [["bone", 1]], false)
	await get_tree().process_frame
	var made: Array = satchels.keys().filter(func(k): return not k in before)
	day = 20
	_age_satchels()
	await get_tree().process_frame
	var wanted: bool = quests.wanted_items().has("keepsake")
	print("QUESTSATCHEL taken=%s wanted=%s kept=%s plain_gone=%s" % [not q.is_empty(), wanted, made.size() == 2 and satchels.has(made[0]), made.size() == 2 and not satchels.has(made[1])])
	get_tree().quit()


## Testing aid: shares of loot that belong to another pilgrim are kept but not seen, and stay theirs through a save.
## Testing aid: old satchels far from anyone blow away at dawn; fresh ones, your belongings and ones
## near you stay, and the day they were left is saved.
func debug_satchelage() -> void:
	await get_tree().create_timer(1.0).timeout
	var far := player.global_position + Vector3(400, 0, 0)
	day = 10
	var before := satchels.keys()
	_rq_satchel(0, far, [["bone", 1]], false)
	_rq_satchel(0, far + Vector3(0, 0, 4), [["bone", 1]], true)
	_rq_satchel(0, player.global_position + Vector3(3, 0, 0), [["bone", 1]], false)
	day = 12
	_rq_satchel(0, far + Vector3(0, 0, 8), [["bone", 1]], false)
	day = 10
	_rq_satchel(0, far + Vector3(0, 0, 12), [["bone", 1]], false, "", true)
	day = 12
	await get_tree().process_frame
	var made: Array = satchels.keys().filter(func(k): return not k in before)
	var saved_day: bool = made.size() == 5 and int(world_data().satchels[made[0]][3]) == 10
	day = 14
	_age_satchels()
	await get_tree().process_frame
	var left: Array = made.filter(func(k): return satchels.has(k))
	print("SATCHELAGE made=%d saved_day=%s old_gone=%s grave=%s near=%s fresh=%s" % [made.size(), saved_day,
		not satchels.has(made[0]), satchels.has(made[1]), satchels.has(made[2]), satchels.has(made[3]) and satchels.has(made[4])])
	get_tree().quit()


## Testing aid: a damaged save is kept aside, not written over; a finished .tmp is read before the .bak.
func debug_damaged() -> void:
	await get_tree().create_timer(1.0).timeout
	var p := world_path("zz_test")
	for e in ["", ".tmp", ".bak", ".damaged", ".bak.damaged", ".tmp.damaged"]:
		DirAccess.remove_absolute(p + e)
	Game.write_safe(p, var_to_str({"n": 1}))
	Game.write_safe(p, var_to_str({"n": 2}))   # now n=2 is the save and n=1 the .bak
	DirAccess.rename_absolute(p, p + ".tmp")   # as if stopped between the renames
	var from_tmp = Game.read_var_safe(p)
	var tmp_first: bool = from_tmp is Dictionary and int(from_tmp.n) == 2
	for e in ["", ".tmp", ".bak"]:
		var f := FileAccess.open(p + e, FileAccess.WRITE)
		f.store_string("garbage {{{")
		f.close()
	var unread: bool = Game.read_var_safe(p) == null
	var moved := Game.set_aside_damaged(p)
	var kept: bool = FileAccess.file_exists(p + ".damaged") and FileAccess.file_exists(p + ".bak.damaged") and not FileAccess.file_exists(p)
	for e in ["", ".tmp", ".bak", ".damaged", ".bak.damaged", ".tmp.damaged"]:
		DirAccess.remove_absolute(p + e)
	print("DAMAGED tmp_first=%s unread=%s moved=%s kept=%s" % [tmp_first, unread, moved, kept])
	get_tree().quit()


## Testing aid: at the best prices a pilgrim can ever get (full standing, three ranks of Haggler, a feast
## day), nothing bought can be sold back, or made into something sold, for more salt than it cost.
func debug_arbitrage() -> void:
	await get_tree().create_timer(1.0).timeout
	skills.ranks["haggler"] = 3
	var at := "cinderwick"
	rep[at] = 99
	while feast_town(day) != at and day < 400:
		day += 1
	var sold := {}
	for role in Items.STOCK:
		for id in town_roads.stock_at(role, at) + WTownRoads.SAFE_STOCK.get(role, []):
			sold[id] = true
	var bad: Array = []
	for id in sold:
		if not Items.DB.has(id) and not WArms.WEAR.has(id):
			continue
		var each_buy: float = float(ui.buy_price(id, at)) / (ui._lot(id) if ui.AMMO_PRICE.has(id) else 1)
		var each_sell: float = float(ui.sell_price(id)) / (ui._lot(id) if ui.AMMO_PRICE.has(id) else 1)
		if each_sell >= each_buy:
			bad.append("%s %.2f>=%.2f" % [id, each_sell, each_buy])
	for r in Items.RECIPES:
		var cost := 0.0
		var all_bought := true
		for k in r.cost:
			if k == "salt":
				cost += float(r.cost[k])
			elif sold.has(k):
				cost += float(ui.buy_price(k, at)) / (ui._lot(k) if ui.AMMO_PRICE.has(k) else 1) * float(r.cost[k])
			else:
				all_bought = false
		if not all_bought:
			continue
		var out: float = float(ui.sell_price(r.id)) / (ui._lot(r.id) if ui.AMMO_PRICE.has(r.id) else 1) * float(r.n)
		if out > cost:
			bad.append("make %s %.1f>%.1f" % [r.id, out, cost])
	print("ARBITRAGE none=%s %s" % [bad.is_empty(), bad])
	get_tree().quit()


## Testing aid (review 4): no well of salt at the very best prices, in any trade, with every making skill. A
## friend of the far towns with full standing and three ranks of Haggler, Thrift and Far Wright, at a far town on
## its feast day: nothing bought sells back for more; no making from bought goods (bench, fire, furnace, draughts,
## ale; with the trade's and the skills' extra) sells for more than its makings cost; nothing bought and broken
## down sells for more than it cost. Prices here are the real ones the trade screen asks and pays.
func debug_saltwell() -> void:
	await get_tree().create_timer(1.0).timeout
	skills.ranks["haggler"] = 3
	skills.ranks["thrift"] = 3
	skills.ranks["far_wright"] = 2
	skills.ranks["tinker"] = 1
	if not skills.has_reward("far_friend"):
		skills.rewards.append("far_friend")
	var at := ""
	for d in range(2, 2000):
		var ft := feast_town(d)
		if ft != "" and town_roads.far_town(ft):
			day = d
			at = ft
			break
	rep[at] = 99
	town_roads.safety[at] = 100
	var lot := func(id: String) -> float: return float(ui._lot(id)) if ui.AMMO_PRICE.has(id) else 1.0
	var bad: Array = []
	var checked := 0
	for tr in [""] + WTrades.TRADES.keys():
		trades.trade = tr
		var cost_of := {"salt": 1.0}   # salt for one, bought here today
		for id in Items.DB:
			if ui.sold_anywhere(id):
				cost_of[id] = float(ui.buy_price(id, at)) / lot.call(id)
		for id in cost_of:
			if id != "salt" and float(ui.sell_price(id)) / lot.call(id) >= float(cost_of[id]):
				bad.append("%s: sell %s back %.2f>=%.2f" % [tr, id, float(ui.sell_price(id)) / lot.call(id), cost_of[id]])
			checked += 1
		for m in ui.makings_all():
			var c := 0.0
			for k in m[2]:
				if not cost_of.has(k):
					c = INF
					break
				c += float(cost_of[k]) * float(m[2][k])
			if c == INF:
				continue
			var got: float = float(ui.sell_price(m[0])) * floorf(float(m[1]) / lot.call(m[0]))   # (only whole lots sell)
			checked += 1
			if got > c + 0.001:
				bad.append("%s: make %d %s %.1f>%.1f" % [tr, m[1], m[0], got, c])
		for id in cost_of:
			for furnace in [false, true]:
				var back: Array = Items.break_yield(id, 100, furnace)
				if back.is_empty():
					continue
				var got := 0.0
				for b in back:
					got += float(ui.sell_price(b[0])) / lot.call(b[0]) * float(b[1]) / 100.0
				checked += 1
				if got >= float(cost_of[id]):
					bad.append("%s: break %s %.1f>=%.1f" % [tr, id, got, cost_of[id]])
	print("SALTWELL none=%s town=%s checked=%d %s" % [bad.is_empty(), at, checked, bad])
	get_tree().quit()


## Testing aid (review 4): what the furnace, the takedown and the brewing pot give back. A furnace raked out gives
## back what was paid (Thrift's price, not the recipe's), and holds a sender's "per piece" to the recipe; a doorway
## taken down gives back its door's half too; a furnace taken down mid-work gives back its makings; a draught
## brewed into a full pack is left on the ground; Wendel's engine block is never sold away.
func debug_econfix() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(10)
	skills.ranks["thrift"] = 3
	trades.trade = ""
	var p := player.global_position + Vector3(3, 0, 0)
	builder._rq_build(1, "furnace", gpos(Vector2(p.x, p.z)), 0.0)
	await get_tree().create_timer(0.5).timeout
	var fp := furnace_at(player.global_position)
	inv.take("wood", inv.count("wood"))
	inv.add("wood", 30)
	ui.open_furnace()
	ui._fsel = "charcoal"
	await get_tree().process_frame
	ui._smelt(5)
	var paid: int = 30 - inv.count("wood")
	_rq_smelt_stop(1, fp)
	var raked: int = inv.count("wood") - (30 - paid)
	var thrift_ok: bool = paid == 5 * int(skills.cost({"wood": 3}).wood) and raked == paid
	ui.close_all()
	# A sender's word on how many come out of each is held to the recipe
	_rq_smelt(1, fp, "charcoal", 1, 99, {"wood": 2})
	var per_ok: bool = int(smelt_job(fp).get("per", 0)) <= 4
	_rq_smelt_stop(1, fp)
	# A furnace at work, taken down: its makings come back with half the furnace
	inv.take("wood", inv.count("wood"))
	inv.add("wood", 30)
	ui.open_furnace()
	ui._fsel = "charcoal"
	await get_tree().process_frame
	ui._smelt(3)
	ui.close_all()
	var w0 := inv.count("wood")
	builder._rq_unbuild(1, fp)
	var furnace_ok: bool = inv.count("wood") - w0 == 3 * int(skills.cost({"wood": 3}).wood) + int(Items.PIECES.furnace.cost.wood) / 2
	# A doorway with its door, taken down: both halves come back
	var dp := player.global_position + Vector3(-6, 0, 6)
	var at := gpos(Vector2(dp.x, dp.z))
	builder._rq_build(1, "doorway", at, 0.0)
	await get_tree().create_timer(0.3).timeout
	var dw := -1
	for pid in pieces:
		if pieces[pid].kind == "doorway" and pieces[pid].pos.distance_to(at) < 0.2:
			dw = pid
	if dw >= 0:
		builder._rq_build(1, "door", pieces[dw].pos, 0.0)
	await get_tree().create_timer(0.3).timeout
	var w1 := inv.count("wood")
	if dw >= 0:
		builder._rq_unbuild(1, dw)
	var door_ok: bool = dw >= 0 and inv.count("wood") - w1 == int(Items.PIECES.doorway.cost.wood) / 2 + int(Items.PIECES.door.cost.wood) / 2
	# A draught brewed into a full pack
	inv.add("herb", 3)
	inv.add("tuber", 3)
	inv.add("salt", 10)
	var guard := 0
	while inv.room_for("brew_breath", 1) and guard < 100:
		inv.add("stone", Items.stack_of("stone"))
		guard += 1
	var s0: int = satchel_next
	alchemy.brew("herb", "tuber")
	await get_tree().create_timer(0.3).timeout
	var on_ground := false
	for sid in containers:
		if str(sid).begins_with("s") and int(str(sid).substr(1)) >= s0:
			for it in containers[sid]:
				if it != null and str(it[0]) == "brew_breath":
					on_ground = true
	var brew_ok: bool = inv.count("brew_breath") == 0 and on_ground
	print("ECONFIX thrift=%s per=%s furnace=%s door=%s brew=%s block=%d" % [thrift_ok, per_ok, furnace_ok, door_ok, brew_ok, ui.sell_price("wendel_block")])
	get_tree().quit()


## Testing aid: a month in the waste in a hurry. Each day foes fall and leave their satchels, the pilgrim
## goes somewhere else, and dawn comes; what the world holds is counted as it goes, so anything that only
## ever grows shows.
func debug_longrun() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(2.0).timeout
	var kinds: Array = ["rusher", "spitter", "idol"]
	var places: Array = WPlaces.SETTLEMENTS.keys()
	var first := {}
	for d in 30:
		var k: String = places[d % places.size()]
		player.place(gpos(WPlaces.spos(k) + Vector2(120, 40)) + Vector3(0, 0.4, 0), 0.0)
		await get_tree().create_timer(0.6).timeout
		for i in 8:
			var at := player.global_position + Vector3(randf_range(-15, 15), 0, randf_range(10, 20))
			at.y = terrain.height_at(at.x, at.z) + 0.5
			var e = spawn_at(kinds[i % kinds.size()], at)
			if e:
				e.hurt(9999.0, Vector3.FORWARD)
			await get_tree().process_frame
		await get_tree().create_timer(0.8).timeout
		day += 1
		_w_dawn(day)
		await get_tree().create_timer(0.4).timeout
		var now := {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "objs": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "satchels": satchels.size(), "foes": enemies.size(), "containers": containers.size()}
		if d == 4:
			first = now
		if d % 5 == 4:
			print("LONG day=%d %s" % [day, now])
	var last := {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "satchels": satchels.size(), "containers": containers.size()}
	print("LONGRUN nodes_grew=%d satchels=%d containers=%d" % [last.nodes - int(first.nodes), last.satchels, last.containers])
	get_tree().quit()


func debug_ownloot() -> void:
	await get_tree().create_timer(1.0).timeout
	var at := player.global_position + Vector3(3, 0, 0)
	var before := satchels.size()
	var n := drop_for_each(at, func(): return [["bone", 2]])
	_rq_satchel(0, at + Vector3(0, 0, 3), [["bone", 1]], false, "Someone Else")
	_rq_satchel(0, at + Vector3(0, 0, -3), [["bone", 1]], false, Net.my_name())
	await get_tree().process_frame
	var theirs := ""
	var mine := ""
	for sid in satchels:
		if str(satchels[sid].get("owner", "")) == "Someone Else":
			theirs = sid
		elif str(satchels[sid].get("owner", "")) == Net.my_name():
			mine = sid
	var hidden: bool = theirs != "" and not satchels[theirs].node.visible
	var seen: bool = mine != "" and satchels[mine].node.visible
	var kept: bool = theirs != "" and str(world_data().satchels[theirs][2]) == "Someone Else"
	print("OWNLOOT alone=%d made=%d hidden=%s seen=%s kept=%s" % [n, satchels.size() - before, hidden, seen, kept])
	get_tree().quit()


## Testing aid: a new pilgrim in a world with beacons lit starts with better kit; in a fresh world, the plain start.
func debug_dropin() -> void:
	await get_tree().create_timer(1.0).timeout
	var was := lit.duplicate()
	lit = []
	arms.owned.erase("machine_gun")
	arms.primary2 = ""
	arms.blades.erase("machete")
	var none := drop_in_kit()
	lit = ["a", "b", "c", "d"]
	var shells0 := inv.count("shells")
	var four := drop_in_kit()
	print("DROPIN plain=%d four=%d tier=%d revolver=%s mg=%s machete=%s shells=%d" % [none, four, int(arms.tier.get("shotgun", 0)),
		"revolver" in arms.owned, arms.primary2 == "machine_gun", "machete" in arms.blades, inv.count("shells") - shells0])
	lit = was
	get_tree().quit()


## Testing aid: a friend's trade, once told, shows in What now as someone to ask; not once they leave.
func debug_tradeask() -> void:
	await get_tree().create_timer(1.0).timeout
	trades.trade = "cook"
	inv.take("tempered", inv.count("tempered"))
	inv.take("clockwork", inv.count("clockwork"))
	skills.boon_offer = []
	skills.points = 0
	var plain := trade_ask().is_empty()
	Net.players[77] = {"name": "Dana", "slot": 1}
	Net.players[1] = {"name": Net.my_name(), "slot": 0}
	_w_trade_of(77, "Dana", "smith")
	var g: Dictionary = what_now()[2]
	var asked := str(g.title) == "Ask Dana for tempered steel"
	inv.add("tempered", 1)
	var had := trade_ask().is_empty()
	inv.take("tempered", 1)
	Net.players.erase(77)
	var gone := trade_ask().is_empty()
	print("TRADEASK plain=%s asked=%s had=%s gone=%s title=%s" % [plain, asked, had, gone, g.title])
	get_tree().quit()


## Testing aid: a second front falls on the camp nearest a vigil, not on one beside it, and only for five or more.
func debug_front() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var b: Vector3 = beacon_nodes[0].pos
	var nc := ground_below(b + Vector3(30, 20, 0))
	var fc := ground_below(b + Vector3(130, 40, 0))
	# Camps earlier checks left about the beacon would be nearer: take them away
	for pid in pieces.keys():
		if pieces[pid].kind == "campfire" and pieces[pid].pos.distance_to(b) < 400.0:
			_w_piece_gone(pid)
	_w_piece(piece_next, "campfire", nc, 0.0, 100.0)
	_w_piece(piece_next, "campfire", fc, 0.0, 100.0)
	var few = second_front(b)
	var at = second_front(b, true, 0)
	var right: bool = at != null and (at as Vector3).distance_to(fc) < 20.0
	player.max_health = 100000.0
	player.health = 100000.0
	player.place(fc + Vector3(3, 1, 0), 0.0)
	await get_tree().create_timer(42.0).timeout
	var raiders := enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("raid") and e.global_position.distance_to(fc) < 80.0).size()
	_front_tick(0, 1.0)
	var fought: bool = fronts.has(0) and fronts[0].fought.has(Net.me())
	var open_while: bool = not _front_held(0)
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.has_meta("raid"):
			e.die(false)
	await get_tree().process_frame
	var held := _front_held(0)
	print("FRONT few=%s right=%s raiders=%s fought=%s open=%s held=%s" % [few == null, right, raiders > 0, fought, open_while, held])
	get_tree().quit()


## Testing aid: a boat's seats are stations; a sail-hand trims, oars add, the gunner shoots harder,
## a rider can move to a free station, and the lookout's bearings read right.
func debug_boatcrew() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var me := Net.me()
	_w_boat(97, "sloop", player.global_position + Vector3(8, 0, 0), 0.0, 420.0)
	var b: WBoat = boats[97]
	b.set_riders({me: 0, 77: 1, 78: 2, 79: 3})
	var names := []
	for pid in [me, 77, 78, 79]:
		names.append(b.station_of(pid))
	var trim := b.manned("sail") == 1
	_w_boat(98, "longboat", player.global_position + Vector3(-12, 0, 0), 0.0, 640.0)
	var lb: WBoat = boats[98]
	lb.set_riders({me: 0, 71: 4, 72: 5, 73: 6, 74: 7})
	var oars := lb.manned("oar") == 4
	b.set_riders({me: 3, 77: 0})
	player.vessel = b
	var gun := is_equal_approx(player.weapon.station_mult(), WBoat.GUN_MULT)
	_rq_station(97, me, b.next_free_after(3))
	await get_tree().process_frame
	var moved := b.station_of(me) == "sail"
	player.vessel = null
	var bearing := WBoat.bearing(Vector3(0, 0, 1), Vector3(-1, 0, 0.3)) == "off the starboard bow" and WBoat.bearing(Vector3(0, 0, 1), Vector3(0, 0, -5)) == "astern"
	print("BOATCREW stations=%s trim=%s oars=%s gun=%s moved=%s bearing=%s" % [",".join(names), trim, oars, gun, moved, bearing])
	get_tree().quit()


## Testing aid: two who keep together fall into a squad; a third and fourth join; a fifth cannot;
## one who strays leaves after a while, and a squad left with one is none.
func debug_squads() -> void:
	await get_tree().create_timer(1.0).timeout
	var o := Vector3(5000, 0, 5000)
	var pos := {1: o, 2: o + Vector3(5, 0, 0)}
	for k in 14:
		squads_step(pos, 2.0)
	var early := squads.is_empty()
	squads_step(pos, 2.0)
	squads_step(pos, 2.0)
	var pair: bool = squads.get(1, 0) != 0 and squads.get(1) == squads.get(2)
	pos[3] = o + Vector3(0, 0, 6)
	pos[4] = o + Vector3(0, 0, -6)
	pos[5] = o + Vector3(6, 0, 6)
	for k in 17:
		squads_step(pos, 2.0)
	var four := _squad_size(int(squads.get(1, 0))) == 4
	var fifth := not squads.has(5)
	pos[2] = o + Vector3(900, 0, 0)
	for k in 91:
		squads_step(pos, 2.0)
	var left := not squads.has(2)
	pos.erase(3)
	pos.erase(4)
	pos.erase(5)
	squads_step(pos, 2.0)
	var none := not squads.has(1)
	print("SQUADS early=%s pair=%s four=%s fifth=%s left=%s none=%s" % [early, pair, four, fifth, left, none])
	get_tree().quit()


## Testing aid: ammunition bought costs more than making it, sold fetches less than making it, and
## a drop in the harder lands carries more.
func debug_ammoprice() -> void:
	await get_tree().create_timer(1.0).timeout
	var ok_buy := true
	var ok_sell := true
	var scrap_v: float = ui.buy_price("scrap", "")
	for r in Items.RECIPES:
		if not r.bench or not r.id in ["shells", "rounds", "rifle"]:
			continue
		var make: float = (float(r.cost.get("salt", 0)) + float(r.cost.get("scrap", 0)) * scrap_v) / float(r.n) * 10.0
		var buy: float = ui.buy_price(r.id, "")
		var sell: float = ui.sell_price(r.id)
		ok_buy = ok_buy and buy > make
		ok_sell = ok_sell and sell * float(r.n) / 10.0 < float(r.cost.get("salt", 0)) + float(r.cost.get("scrap", 0)) * 2.0
	# Shells cost most of the three by the ten
	var dearest: bool = ui.buy_price("shells", "") > ui.buy_price("rounds", "")
	print("AMMOPRICE buy_over_make=%s sell_under_make=%s shells_dearest=%s" % [ok_buy, ok_sell, dearest])
	get_tree().quit()


## Testing aid: deeds near a town make its roads safer and raise standing there; days of neglect and a
## camp standing near lower it; a band left alone digs in and costs the town.
func debug_safety() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t := "cinderwick"
	town_roads.safety.erase(t)
	town_roads.deeds.erase(t)
	var start := town_roads.safety_of(t)
	var rep0 := int(rep.get(t, 0))
	for k in 12:
		town_roads._w_safety(t, WTownRoads.SAFETY_KILL, Net.my_name())
	var up: bool = town_roads.safety_of(t) == start + 12 and int(rep.get(t, 0)) == rep0 + 1
	var nearest: bool = town_roads.town_near(gpos(WPlaces.spos(t) + Vector2(100, 0)), WTownRoads.SAFETY_REACH) == t
	var s1 := town_roads.safety_of(t)
	town_roads._safety_dawn()
	var slipped := town_roads.safety_of(t) == s1 - WTownRoads.SAFETY_DECAY
	# A band left alone, far from anyone, digs in and costs the town
	var at := gpos(WPlaces.spos(t) + Vector2(260, 0))
	var f = spawn_at("rusher", at + Vector3(0, 1.5, 0))
	_track_band(at, [f])
	var s2 := town_roads.safety_of(t)
	var camps0 := events.active.values().filter(func(x): return x.kind == "camp").size()
	player.place(at + Vector3(600, 2, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	_bands_tick(BAND_DIG + 1.0)
	await get_tree().process_frame
	var dug: bool = events.active.values().filter(func(x): return x.kind == "camp").size() == camps0 + 1 and town_roads.safety_of(t) == s2 - WTownRoads.SAFETY_FLED
	var s3 := town_roads.safety_of(t)
	town_roads._safety_dawn()
	var camp_hurts := town_roads.safety_of(t) <= s3 - WTownRoads.SAFETY_DECAY - WTownRoads.SAFETY_CAMP_DECAY
	print("SAFETY up=%s nearest=%s slipped=%s dug=%s camp_hurts=%s word=%s" % [up, nearest, slipped, dug, camp_hurts, town_roads.safety_word(town_roads.safety_of(t))])
	get_tree().quit()


## Testing aid: what safe and dangerous roads bring: stock, prices, barred gates and the knock, the
## plea, a bounty, honours and the town's gift, rivals' grumbling, the watch, and caravans to rob.
func debug_roads() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(6)
	var a := "cinderwick"
	var ks := WPlaces.SETTLEMENTS.keys()
	ks.sort_custom(func(x, y): return WPlaces.spos(x).distance_to(WPlaces.spos(a)) < WPlaces.spos(y).distance_to(WPlaces.spos(a)))
	var b: String = ks[1]
	visited[a] = true
	town_roads.safety[a] = 70
	var stock_safe := town_roads.stock_at("smith", a).has("tempered")
	town_roads.safety[a] = 40
	var stock_plain := not town_roads.stock_at("smith", a).has("tempered")
	town_roads.safety[a] = 10
	var dear := town_roads.price_mult_at(a) > 1.0
	# Gates barred at night, and the knock
	night = true
	rep[a] = 0
	_gates_tick(1.0)
	var shut: bool = town_roads.gates_shut.get(a, false) and (town_roads.gates[a][0].body as CollisionObject3D).collision_layer == 1
	_knock(a, 0)
	_gates_tick(0.1)
	var stranger_kept: bool = (town_roads.gates[a][0].body as CollisionObject3D).collision_layer == 1
	rep[a] = 3
	_knock(a, 0)
	_gates_tick(0.1)
	var known_in: bool = (town_roads.gates[a][0].body as CollisionObject3D).collision_layer == 0
	night = false
	_gates_tick(0.1)
	town_roads.pleas.clear()
	town_roads.plea_day.clear()
	town_roads._pleas_check()   # (a land sends its plea at dawn, or as its roads go dangerous)
	var plea: Dictionary = town_plea(gpos(WPlaces.spos(a)) + Vector3(50, 0, 0))
	# Honours, and the gift once
	rep[a] = 4
	flags.erase("honour_gift_" + a)
	var fr0 := inv.count("fittings_rare")
	_bounty(a, player.global_position, Net.me())
	var friend := town_roads.honour_title(a).begins_with("Friend")
	rep[a] = 7
	_bounty(a, player.global_position, Net.me())
	var gift := inv.count("fittings_rare") == fr0 + 1
	_bounty(a, player.global_position, Net.me())
	var once := inv.count("fittings_rare") == fr0 + 1
	# Rivals: a dangerous town beside a safe one grumbles
	town_roads.safety[a] = 10
	town_roads.safety[b] = 80
	rep[a] = 3
	flags.erase("grumble_" + a)
	_rivals_dawn()
	var grumble := int(rep[a]) == 2
	# The watch walks the roads of a peaceful town
	town_roads.safety[b] = 95
	town_roads._militia_tick(1.0)
	var watch := town_roads.militia.filter(func(m): return m.town == b).size() == WTownRoads.MILITIA_N
	# A caravan between safe towns, robbed
	town_roads.safety[a] = 70
	town_roads.safety[b] = 70
	var mid: Vector2 = (WPlaces.spos(a) + WPlaces.spos(b)) * 0.5
	var route := convoy_route(gpos(mid)).size() == 2
	rep[a] = 5
	var s0 := town_roads.safety_of(a)
	_w_robbed(Net.me(), gpos(mid))
	var robbed: bool = town_roads.safety_of(a) == s0 - 10 and int(rep[a]) == 2
	print("ROADS stock=%s plain=%s dear=%s shut=%s stranger=%s known=%s plea=%s friend=%s gift=%s once=%s grumble=%s watch=%s route=%s robbed=%s" % [stock_safe, stock_plain, dear, shut, stranger_kept, known_in, not plea.is_empty(), friend, gift, once, grumble, watch, route, robbed])
	get_tree().quit()


func debug_boss() -> void:
	await get_tree().create_timer(1.0).timeout
	print("BOSS lairs: ", lairs.map(func(l): return [l.id, Vector2i(int(l.pos.x), int(l.pos.z))]))
	var l: Dictionary = lairs[0]
	var at: Vector3 = l.pos + Vector3(0, 2.0, 24)
	player.place(at, 0.0)
	await get_tree().create_timer(1.5).timeout
	player.place(l.pos + Vector3(0, 2.0, 20), 0.0)
	await get_tree().create_timer(2.0).timeout
	var b = _lair_boss.get(l.id)
	print("BOSS awake=%s hp=%s" % [b != null, b.hp if b else 0])
	if b:
		player.health = 99999.0
		for k in 30:
			b.last_hitter = Net.me()
			b.hurt(200.0, Vector3.FORWARD)
			await get_tree().create_timer(0.2).timeout
			if not b.is_alive():
				break
	await get_tree().create_timer(1.0).timeout
	print("BOSS after: flags=%s ready=%s points=%d satchels=%d" % [flags.get("lair_" + str(l.id)), lair_ready(l), skills.points, satchels.size()])
	get_tree().quit()


func debug_bossshot() -> void:
	await get_tree().create_timer(1.0).timeout
	var l: Dictionary = lairs[int(Game.get_meta("lair", 0)) if Game.has_meta("lair") else 0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lair="):
			for x in lairs:
				if x.id == a.substr(5):
					l = x
	clock = 17.0
	player.place(l.pos + Vector3(0, 2.0, 26), 0.0)
	await get_tree().create_timer(3.0).timeout
	combat_frozen = true
	var b = _lair_boss.get(l.id)
	if b:
		b.global_position = l.pos + Vector3(0, 3.5, 6)
	_debug_aim(l.pos + Vector3(0, 3.0, 0))


## Testing aid: a great one shows its ways with warnings, stands spent after a charge, and grows wroth.
func debug_greatones() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	clock = 12.0   # midday, so that no dawn unmakes the test's foes
	player.health = 999999.0
	player.max_health = 999999.0
	var names := ["boss_ash", "boss_dunes"]
	for b in names:
		marks_seen = {}
		var e := spawn_at(b, player.global_position + Vector3(0, 2, -18))
		e.set_meta("raid", true)
		var spent := false
		for i in 20 * 60:
			await get_tree().physics_frame
			if not is_instance_valid(e):
				break
			if e._spent > 0.0:
				spent = true
		if e.spec.ways.has("charge"):
			player.global_position = e.global_position + Vector3(0, 0, 16)
			e._busy = 0.0
			e._spent = 0.0
			e._start_charge(player)
			for i in 4 * 60:
				await get_tree().physics_frame
				if e._spent > 0.0:
					spent = true
		var w0: bool = e._wroth
		e.hurt(e.max_hp * 0.55, Vector3(0, 0, -1))
		e._spent = 0.5
		var h0: float = e.hp
		e.hurt(100.0, Vector3(0, 0, -1))
		await get_tree().physics_frame
		await get_tree().physics_frame
		print("GREAT %s ring=%d lane=%d fire=%d spent=%s wroth %s->%s spent_harm=%.0f" % [b, marks_seen.get(0, 0), marks_seen.get(1, 0), marks_seen.get(2, 0), spent, w0, e._wroth, h0 - e.hp])
		e.die(false)
	get_tree().quit()


## Test: the great ones fight in learnable loops; their worst tricks (the Idol's rings, the Disc's line,
## the Watcher's ambush) are each shown before they land.
func debug_patterns() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	clock = 12.0
	player.health = 999999.0
	player.max_health = 999999.0
	var out := []
	for spec in [["boss_basalt", "quake", 0], ["boss_salt", "line", 2], ["boss_forest", "ambush", 1]]:
		marks_seen = {}
		var e := spawn_at(spec[0], player.global_position + Vector3(0, 2, -14))
		e.set_meta("raid", true)
		e.hurt(e.max_hp * 0.55, Vector3(0, 0, -1))
		await get_tree().physics_frame
		var before: Vector3 = e.global_position
		e._busy = 0.0
		e._spent = 0.0
		e._combo = []
		e._do_way(spec[1], player)
		for i in 5 * 60:
			await get_tree().physics_frame
		var moved: bool = e.global_position.distance_to(before) > 5.0
		out.append("%s=%d%s" % [spec[1], marks_seen.get(spec[2], 0), " moved" if moved else ""])
		# Its loop: the wroth loop is the one it now walks
		out.append("%s_wroth=%s" % [spec[0], e._wroth])
		e.die(false)
	print("PATTERNS " + " ".join(out))
	get_tree().quit()


func debug_allbosses() -> void:
	await get_tree().create_timer(1.0).timeout
	player.health = 999999.0
	player.max_health = 999999.0
	var i := 0
	for b in LesserSpeeb.BOSSES:
		var e := spawn_at(b, player.global_position + Vector3(cos(i) * 14, 3, sin(i) * 14))
		i += 1
	await get_tree().create_timer(14.0).timeout
	var alive := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.boss != "":
			alive += 1
	print("ALLBOSS alive=%d foes=%d" % [alive, alive_count()])
	get_tree().quit()


## Test: the relics and kit of the waste. The claw bites rock, the censer's smoke and a flare show forms.
func debug_gadgets() -> void:
	await get_tree().create_timer(2.0).timeout
	var r: Relics = player.relics
	print("GADGETS has claw before ", Game.has_relic("claw"), " milk ", Game.milk_count())
	arms.relics.append("claw")
	arms.relics.append("censer")
	print("GADGETS has claw after ", Game.has_relic("claw"), " censer ", Game.has_relic("censer"))
	# Face the ground a few metres ahead: the claw should find something to bite
	player.pitch = -0.5
	player.head.rotation.x = -0.5
	await get_tree().physics_frame
	var a = r._find_anchor()
	print("GADGETS claw anchor ", a != null, " landing ", a.get_meta("landing") if a else null)
	var lk = spawn_at("lurker", player.global_position + Vector3(8, 1.5, 0))
	await get_tree().create_timer(1.0).timeout
	print("GADGETS lurker buried ", lk._buried)
	cense(player.global_position, 12.0)
	await get_tree().create_timer(0.6).timeout
	print("GADGETS smoked ", lk.smoke_t > 0.0, " seen ", lk.seen_t > 0.0, " buried ", snappedf(lk._buried, 0.01))
	var far = spawn_at("rusher", player.global_position + Vector3(-15, 1.5, 0))
	var fl := Arms.Thrown.make(self, "flare", player.global_position + Vector3(-12, 1, 0), Vector3.ZERO)
	fl.fuse = 10.0
	await get_tree().create_timer(1.5).timeout
	print("GADGETS flare shows ", far.seen_t > 0.0)
	player.health = 40.0
	r.select(5)
	r._use(self)
	print("GADGETS milk after drink ", Game.milk_count(), " hp ", player.health)
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Test (co-op): the joiner takes up a quest; the host should hear of it and follow it.
func debug_qshare() -> void:
	await get_tree().create_timer(14.0).timeout
	if not Net.authority():
		for k in quests.offers:
			if not quests.offers[k].is_empty():
				var o: Dictionary = quests.offers[k][0]
				print("QSHARE joiner takes ", o.title)
				quests.accept(o)
				break
	await get_tree().create_timer(4.0).timeout
	print("QSHARE ", "host" if Net.authority() else "joiner", " tracked ", quests.tracked, " title ", quests.quests.get(quests.tracked, {}).get("title", ""))


## Test (co-op): the host walks off from the start; a joiner should come in beside them.
func debug_joinnear() -> void:
	if Net.authority():
		await get_tree().create_timer(6.0).timeout
		player.place(ground_below(spawn_pos + Vector3(70, 0, 50)) + Vector3(0, 0.3, 0), 0.0)
		await get_tree().create_timer(45.0).timeout
		print("JOINNEAR host at ", player.global_position)
		return
	await get_tree().create_timer(20.0).timeout
	for id in avatars:
		print("JOINNEAR joiner at ", player.global_position, " other at ", avatars[id].global_position, " apart ", snappedf(player.global_position.distance_to(avatars[id].global_position), 0.1))


## Test (co-op): a pilgrim joining late sees the fellowship's quest progress; leaving keeps where they stood and what they carried.
func debug_latesync() -> void:
	if Net.authority():
		await get_tree().create_timer(4.0).timeout
		for k in quests.offers:
			if not quests.offers[k].is_empty():
				quests.accept(quests.offers[k][0])
				break
		await get_tree().create_timer(1.0).timeout
		for qid in quests.quests:
			if qid != "main":
				quests.quests[qid].have = 1
				shared("_w_quest", [qid, quests.quests[qid]])
				print("LATESYNC host quest ", qid, " have 1")
		return
	await get_tree().create_timer(15.0).timeout
	var q: Dictionary = quests.quests.get(quests.tracked, {})
	print("LATESYNC joiner tracked ", quests.tracked, " have ", q.get("have", -1), " quests ", quests.quests.keys())
	var spot := player.global_position + Vector3(12, 0, 7)
	player.place(ground_below(spot) + Vector3(0, 0.3, 0), 1.0)
	inv.add("scrap", 7)
	await get_tree().create_timer(1.0).timeout
	var path := _char_path()
	var want := player.global_position
	print("LATESYNC joiner leaves at ", want, " scrap ", inv.count("scrap"))
	Net.leave()
	await Engine.get_main_loop().create_timer(3.0).timeout
	var d = Game.read_var_safe(path)
	var bag := Inventory.new(40)
	bag.from_data(d.get("inv", []))
	print("LATESYNC saved pos ", d.get("pos"), " scrap ", bag.count("scrap"), " level ", d.get("skills", {}).get("level", "?"))
	Engine.get_main_loop().quit()


## Test: the far reaches, and something met on the road.
func debug_far() -> void:
	await get_tree().create_timer(2.0).timeout
	var far_ruins := ruins.filter(func(ru): return maxf(absf(ru.pos.x), absf(ru.pos.z)) > 1000.0).size()
	var far_nodes := nodes.filter(func(nd): return maxf(absf(nd.pos.x), absf(nd.pos.z)) > 1000.0).size()
	print("FAR ruins ", ruins.size(), " far ", far_ruins, " nodes ", nodes.size(), " far ", far_nodes)
	for k in WPlaces.SETTLEMENTS:
		print("FAR town ", k, " at ", WPlaces.spos(k), " h ", snappedf(terrain.height_at(WPlaces.spos(k).x, WPlaces.spos(k).y), 0.1))
	print("FAR start ", WPlaces.start, " cinderwick ", WPlaces.spos("cinderwick"), " beacon0 ", WPlaces.bpos(0))
	print("FAR roads ", WPlaces.roads.map(func(rd): return "%s-%s %d" % [rd[0], rd[1], rd[2].size()]))
	for kind in ["camp", "fallen", "pack", "attack", "cairn"]:
		_road_event(player.global_position + Vector3(60, 0, 0), player.global_position)
	await get_tree().create_timer(1.0).timeout
	print("FAR satchels ", satchels.size(), " alive ", alive_count())
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Test: beasts graze and run, one is brought down and leaves meat; a cooking station burns wood and cooks.
func debug_hunt() -> void:
	await get_tree().create_timer(2.0).timeout
	var b := _w_beast(900, "goat", player.global_position + Vector3(10, 1, 0))
	var t := _w_beast(901, "tusker", player.global_position + Vector3(-12, 1, 0))
	await get_tree().create_timer(3.0).timeout
	print("HUNT goat fled to ", snappedf(b.global_position.distance_to(player.global_position), 0.1), " tusker at ", snappedf(t.global_position.distance_to(player.global_position), 0.1))
	var sat := satchels.size()
	b.hurt(60.0, Vector3.FORWARD)
	t.hurt(10.0, Vector3.FORWARD)
	var hp0 := player.health
	await get_tree().create_timer(4.0).timeout
	print("HUNT goat dead ", not b.is_alive(), " satchels +", satchels.size() - sat, " tusker charged hp ", hp0, " -> ", player.health)
	var c := player.global_position + Vector3(3, 0, 3)
	inv.add("wood", 5)
	inv.add("raw_meat", 2)
	builder._rq_build(1, "cookpot", c, 0.0)
	builder._rq_build(1, "campfire", c + Vector3(6, 0, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var pot := builder.near_pid(c, "cookpot", 2.0)
	var fire := builder.near_pid(c + Vector3(6, 0, 0), "campfire", 2.0)
	print("HUNT pot burning ", burning(pot), " left ", fuel_left(pot), " base ", base_at(c + Vector3(6, 0, 0)) >= 0)
	add_wood(pot, 2)
	await get_tree().create_timer(0.3).timeout
	print("HUNT after wood left ", fuel_left(pot), " wood ", inv.count("wood"))
	clock += 0.0
	day += 6
	await get_tree().create_timer(0.3).timeout
	print("HUNT six days on: pot burning ", burning(pot), " fire burning ", burning(fire), " base ", base_at(c + Vector3(6, 0, 0)) >= 0)
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


func debug_beastshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_beast_t = 9999.0
	var f := -player.global_transform.basis.z
	var side := f.cross(Vector3.UP)
	var base := player.global_position + f * 7.0
	var i := 0
	for k in ["hare", "goat", "tusker"]:
		var q := base + side * (i - 1) * 2.6
		q.y = terrain.height_at(q.x, q.z) + 0.3
		var b := _w_beast(950 + i, k, q)
		b.set_physics_process(false)
		b.global_position = Vector3(q.x, terrain.height_at(q.x, q.z), q.z)
		b.rotation.y = atan2(side.x, side.z)
		i += 1
	var c := base + side * 5.5
	builder._rq_build(1, "cookpot", Vector3(c.x, terrain.height_at(c.x, c.z), c.z), 0.0)
	clock = 12.0 if OS.get_environment("SHOT_OUT") != "" else 19.5
	if OS.get_environment("HITS") != "":
		for b in beasts.values():
			if is_instance_valid(b):
				debug_show_hits(b)
	if OS.get_environment("SHOT_OUT") != "":
		_debug_aim(base + Vector3(0, 0.4, 0))
		for k in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
		get_tree().quit()


## Testing aid: the beasts drawn in code (WBeast.FORMS): each is built with a form, one hunts in to bite with
## its feet on the ground, and one slain holds its pose as it rolls (BEASTFORM, BEASTBITE, BEASTDEAD).
func debug_sculptbeast() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_beast_t = 9999.0
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var made := []
	var i := 0
	for k in WBeast.FORMS:
		var q := player.global_position + f * 11.0 + side * (0.0 if i == 0 else (i - 6.5) * 2.2)   # (the first ahead, in view: posed)
		q.y = terrain.height_at(q.x, q.z) + 0.3
		made.append(_w_beast(960 + i, k, q))
		i += 1
	await get_tree().create_timer(0.5).timeout
	var built := made.filter(func(b): return is_instance_valid(b) and b._form != null and b._form.mesh.mesh != null).size()
	# one comes in: its feet stay on the ground as it goes, and it strikes when it bites
	var b0: WBeast = made[0]
	var worst := 0.0
	var gaits := {}
	var struck := false
	var samples := 0
	var hp0 := player.health
	for t in 200:
		await get_tree().physics_frame
		if not is_instance_valid(b0):
			break
		var sf: SculptForm = b0._form
		gaits[sf.gait] = true
		struck = struck or sf.gait == "strike"
		if sf.far or sf.gait == "strike" or not b0.is_on_floor():
			continue
		samples += 1
		for tt in sf.toes:
			if tt[1]:
				var wp: Vector3 = sf.global_transform * (tt[0] as Vector3)
				worst = maxf(worst, absf(wp.y - terrain.height_at(wp.x, wp.z)))
	print("BEASTFORM built=%d/%d gaits=%s ground=%.3f samples=%d" % [built, made.size(), ",".join(gaits.keys()), worst, samples])
	print("BEASTBITE struck=%s bitten=%s" % [struck, player.health < hp0])
	var b1: WBeast = made[1]
	b1.take(99999.0, 0)
	await get_tree().create_timer(1.0).timeout
	print("BEASTDEAD dead=%s shown=%s" % [is_instance_valid(b1) and b1._form.dead, is_instance_valid(b1) and b1._form.visible])
	get_tree().quit()


## Picture aid: forms (FOES=a,b,c) standing still side-on, then head-on, their hit shapes drawn over them.
func debug_hitshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var kinds := OS.get_environment("FOES").split(",", false)
	var dist := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 9.0
	var gap := float(OS.get_environment("GAP")) if OS.get_environment("GAP") != "" else 4.0
	var made := []
	for i in kinds.size():
		var q := player.global_position + f * dist + side * (i - (kinds.size() - 1) * 0.5) * gap
		var e := spawn_at(kinds[i], Vector3(q.x, terrain.height_at(q.x, q.z) + 1.5, q.z))
		e.set_meta("raid", true)
		e._buried = 0.0   # not still climbing out of the ground
		made.append(e)
	await get_tree().create_timer(1.5).timeout
	for i in made.size():
		if not is_instance_valid(made[i]):
			print("HITSHOT %s gone" % kinds[i])
			continue
		var e: LesserSpeeb = made[i]
		e.set_physics_process(false)
		# Back where it was set, standing on the ground, whatever it did in the meantime
		var q := player.global_position + f * dist + side * (i - (made.size() - 1) * 0.5) * gap
		e.global_position = Vector3(q.x, terrain.height_at(q.x, q.z) + float(e.spec.radius), q.z)
		e.visible = true
		debug_show_hits(e)
	made = made.filter(func(e): return is_instance_valid(e))
	for view in ["side", "front"]:
		for e in made:
			var to := side if view == "side" else -f
			e.rotation.y = atan2(to.x, to.z)
			var gp: Vector3 = e.global_position
			print("HITSHOT %s %s at %s hits=%d ground=%.2f hidden=%s" % [view, e.variant if e.variant != "" else e.kind, gp, e.find_children("*", "CollisionShape3D", true, false).size(), terrain.height_at(gp.x, gp.z), e.hidden])
		_debug_aim(player.global_position + f * dist + Vector3(0, float(OS.get_environment("AIM_Y")) if OS.get_environment("AIM_Y") != "" else 0.5, 0))
		for k in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_" + view + ".png")
	get_tree().quit()


## Picture aid: forms walking past, side on, pictured three times a little apart: do their bodies move?
func debug_animshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var kinds := OS.get_environment("FOES").split(",", false)
	var dist := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 12.0
	var gap := float(OS.get_environment("GAP")) if OS.get_environment("GAP") != "" else 7.0
	var made := []
	for i in kinds.size():
		var q := player.global_position + f * dist + side * (i - (kinds.size() - 1) * 0.5) * gap
		var e := spawn_at(kinds[i], Vector3(q.x, terrain.height_at(q.x, q.z) + 1.5, q.z))
		e.set_meta("raid", true)
		e._buried = 0.0
		made.append(e)
	await get_tree().create_timer(1.0).timeout
	_debug_aim(player.global_position + f * dist + Vector3(0, 1.0, 0))
	for k in 3:
		# Each held side on to the eye and set walking along its own line, back where it began
		for i in made.size():
			var e = made[i]
			if not is_instance_valid(e):
				continue
			var q := player.global_position + f * dist + side * (i - (made.size() - 1) * 0.5) * gap
			e.global_position = Vector3(q.x, terrain.height_at(q.x, q.z) + float(e.spec.radius), q.z)
			e.rotation.y = atan2(side.x, side.z)
			print("ANIMSHOT %d %s clip=%s at=%.2f" % [k, e.variant if e.variant != "" else e.kind, e._scan_anim.current_animation if e._scan_anim else "-", e._scan_anim.current_animation_position if e._scan_anim else -1.0])
		for j in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_%d.png" % k)
		await get_tree().create_timer(0.5).timeout
	get_tree().quit()


## Picture aid: the build strip, at the largest words setting, to see that all its lines show.
func debug_buildshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	builder.toggle()
	for k in 6:
		await get_tree().process_frame
	print("BUILDSHOT title=%s hint=%s lines=%d" % [ui._build_title.get_global_rect(), ui._build_hint.get_global_rect(), ui._build_hint.get_line_count()])
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_build.png")
	get_tree().quit()


## Testing aid: scanned bodies set down on their feet. Env FOES (comma list). Prints SEAT kind seat= low= after
## their first steps (low: the lowest point of the skin above the ground under them, which should be near 0).
func debug_seat() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var kinds := OS.get_environment("FOES").split(",", false)
	var made := []
	for i in kinds.size():
		var q := player.global_position + Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * 22.0
		var e
		if kinds[i].begins_with("boss_"):
			e = LesserSpeeb.new().setup(Game.lesser.keys()[3], kinds[i], self)
			add_child(e)
			e.global_position = Vector3(q.x, terrain.height_at(q.x, q.z) + 0.5, q.z)
		else:
			e = spawn_at(kinds[i], Vector3(q.x, terrain.height_at(q.x, q.z) + 2.0, q.z))
		if e:
			e.set_meta("raid", true)
			e._buried = 0.0
			made.append(e)
	# The lowest point of each skin over the ground under it, now and then as they come on
	var lows := {}
	for k in 20:
		await get_tree().create_timer(0.2).timeout
		for e in made:
			if is_instance_valid(e) and e._scan and e.is_on_floor():
				var pts0 := LesserSpeeb._sole_points(e._scan)
				var gy: float = terrain.height_at(e.global_position.x, e.global_position.z)
				if not pts0.is_empty():
					lows.get_or_add(e, []).append(snappedf(LesserSpeeb._sole_low(pts0) - gy, 0.01))
	for e in made:
		if is_instance_valid(e) and lows.has(e):
			var l: Array = lows[e]
			l.sort()
			print("SEATLOWS %s med=%.2f %s" % [e.kind if e.boss == "" else e.boss, l[l.size() / 2], l])
	for e in made:
		if not is_instance_valid(e):
			continue
		var ground: float = terrain.height_at(e.global_position.x, e.global_position.z)
		var pts: Array = e._seat_pts if not e._seat_pts.is_empty() else (LesserSpeeb._sole_points(e._scan) if e._scan else [])
		var low: float = LesserSpeeb._sole_low(pts) - ground if not pts.is_empty() else 99.0
		for cs in e.get_children():
			if cs is CollisionShape3D and cs.shape:
				var ab: AABB = cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
				print("SEATSHAPE ", cs.name, " ", cs.shape.get_class(), " low=", snappedf(ab.position.y - ground, 0.01), " dis=", cs.disabled)
		var dq := PhysicsRayQueryParameters3D.create(e.global_position, e.global_position - Vector3(0, 8, 0), 1)
		dq.exclude = [e.get_rid()]
		var dh := get_world_3d().direct_space_state.intersect_ray(dq)
		if not dh.is_empty():
			print("SEATRAY hit=", snappedf(dh.position.y - ground, 0.01), " by=", dh.collider, " ", (dh.collider as Node).get_path() if dh.collider is Node else "", " mode=", e.motion_mode, " r=", e.spec.radius)
		print("SEAT %s seat=%.2f low=%.2f t=%.2f floor=%s buried=%.2f bones=%d sk=%s up=%.2f air=%.2f vy=%.2f" % [e.kind if e.boss == "" else e.boss, e._seat, low, e._seat_t, e.is_on_floor(), e._buried, e._seat_pts.size(), e._sk, e.global_position.y - ground, e._air_t, e.velocity.y])
	get_tree().quit()


## Testing aid: the man in the coat at night. He speaks as you come near, warns you nearer, and draws and
## fires when you come too close. Prints STRANGER spoke= warned= drew= gun= fired=.
func debug_stranger() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 23.0
	night = true
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var q := player.global_position + f * 22.0
	var e = spawn_at("stranger", Vector3(q.x, terrain.height_at(q.x, q.z) + 1.5, q.z))
	var spoke := false
	var warned := false
	var drew := false
	var gun := false
	var fired := false
	var hp0 := player.health
	for i in 60:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(e):
			break
		spoke = spoke or e._talk >= 1
		warned = warned or e._talk >= 2
		# Up to twelve metres once he has spoken, then to five once he has warned
		var want := 12.0 if e._talk == 1 else (5.0 if e._talk == 2 else -1.0)
		if want > 0.0:
			var at: Vector3 = e.global_position + (player.global_position - e.global_position).normalized() * want
			player.global_position = Vector3(at.x, terrain.height_at(at.x, at.z) + 1.0, at.z)
		if e._talk == 3:
			if not drew:
				hp0 = player.health
			drew = true
			gun = e._fb != null and e._fb.muzzle != null and e._fb.muzzle.get_parent().visible and not (e._fb.form and e._fb.form.stowed)
		player.health = maxf(player.health, 1000.0) if not drew else player.health
		fired = fired or (drew and player.health < hp0)
		if i % 4 == 0:
			print("STRANGER t=%.2f talk=%d d=%.1f said=%s" % [i * 0.25, e._talk, e.global_position.distance_to(player.global_position), hud.narration.text.left(60)])
		if fired:
			break
	print("STRANGER spoke=%s warned=%s drew=%s gun=%s fired=%s" % [spoke, warned, drew, gun, fired])
	get_tree().quit()


## Testing aid: a Kulshedra far off takes wing, glides in low on her flying clip, and comes down near.
func debug_wings() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var q := player.global_position + f * 34.0
	var e = spawn_at("kulshedra", Vector3(q.x, terrain.height_at(q.x, q.z) + 2.0, q.z))
	e.set_meta("raid", true)
	e._buried = 0.0
	e._wing_cd = 0.5
	var took := false
	var flew := false
	var landed := false
	var high := 0.0
	var shot := false
	for i in 80:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(e):
			break
		var gp: Vector3 = e.global_position
		var h: float = gp.y - terrain.height_at(gp.x, gp.z)
		var clip: String = e._scan_anim.current_animation if e._scan_anim else ("Fly" if e._sculpt and e._sculpt.gait == "glide" else "-")   # (drawn: her glide)
		var d := Vector2(gp.x - player.global_position.x, gp.z - player.global_position.z).length()
		took = took or e._wing > 0.0
		high = maxf(high, h)
		if clip == "Fly":
			flew = true
			if not shot and OS.get_environment("SHOT_OUT") != "":
				shot = true
				_debug_aim(gp + Vector3(0, 1.0, 0))
				for k in 3:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_fly.png")
		if flew and e._wing <= 0.0 and e._air_t == 0.0:
			landed = true
		if i % 4 == 0 or clip == "Fly":
			print("WING t=%.2f d=%.1f h=%.2f wing=%.2f air=%.2f clip=%s" % [i * 0.25, d, h, e._wing, e._air_t, clip])
		if landed and d < 12.0:
			break
	print("WINGS took=%s flew=%s landed=%s high<6=%s" % [took, flew, landed, high < 6.0])
	get_tree().quit()


## Picture aid: a form struck from the side three times, pictured as the blood flies and again once it has landed.
func debug_bloodshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	Game.blood = true
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var q := player.global_position + f * 5.0
	var e := spawn_at("rusher", Vector3(q.x, terrain.height_at(q.x, q.z) + 1.0, q.z))
	await get_tree().create_timer(0.8).timeout
	e.set_physics_process(false)
	e.global_position = Vector3(q.x, terrain.height_at(q.x, q.z) + float(e.spec.radius), q.z)
	_debug_aim(q + Vector3(0, 0.3, 0))
	for k in 10:
		await get_tree().process_frame
	# Slowed right down: drawn here a frame takes about half a second, longer than the spray lives
	Engine.time_scale = 0.03
	for k in 3:
		e.bleed(side.rotated(Vector3.UP, (k - 1) * 0.3), 22.0)
	# A gunman's shot at the eye from ahead and a round going away, seen end on: lines, no squares
	_w_tracer(q + Vector3(0, 1.2, 0) + f * 10.0, player.global_position + Vector3(0, 1.5, 0))
	for k in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_fly.png")
	Engine.time_scale = 1.0
	await get_tree().create_timer(1.5).timeout
	e.queue_free()
	for k in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + "_land.png")
	print("BLOODSHOT shown=%d" % LesserSpeeb.blood_shown)
	await _debug_find_bright(Vector2i(int(OS.get_environment("PX_X") if OS.get_environment("PX_X") != "" else "1000"), int(OS.get_environment("PX_Y") if OS.get_environment("PX_Y") != "" else "560")))
	for n in get_tree().root.find_children("*", "CanvasItem", true, false):
		var ci := n as CanvasItem
		if not ci.is_visible_in_tree():
			continue
		var r := Rect2()
		if ci is Control:
			r = (ci as Control).get_global_rect()
		elif ci is Node2D:
			r = Rect2((ci as Node2D).global_position, Vector2(1, 1))
		if r.has_point(Vector2(1000, 560)) and r.size.x < 1200:
			print("CANVAS %s %s rect=%s mod=%s path=%s" % [ci.name, ci.get_class(), r, ci.modulate, str(ci.get_path()).right(120)])
	get_tree().quit()


## Picture aid: a broken tower and a shrine (RUINS=tower,shrine) set before the eye, their solid shapes drawn red.
func debug_ruinshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var kinds := OS.get_environment("RUINS").split(",", false)
	for i in kinds.size():
		var c := player.global_position + f * 24.0 + side * (i - (kinds.size() - 1) * 0.5) * 22.0
		c.y = terrain.height_at(c.x, c.z)
		var n := Node3D.new()
		n.position = c
		n.rotation.y = atan2(f.x, f.z)
		add_child(n)
		var rd := RandomNumberGenerator.new()
		rd.seed = 77 + i
		WDress.ruin(self, kinds[i], n, rd, land_at(c))
		if OS.get_environment("HITS") != "":
			for b in n.find_children("*", "StaticBody3D", true, false):
				debug_show_hits(b)
	_debug_aim(player.global_position + f * 24.0 + Vector3(0, 1.0, 0))
	for k in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()


## Picture aid: a body's hit shapes drawn over it, see-through red, to check them against the model.
func debug_show_hits(body: Node) -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.1, 0.1, 0.35)
	mat.no_depth_test = true
	for cs in body.find_children("*", "CollisionShape3D", true, false):
		var sh: Shape3D = (cs as CollisionShape3D).shape
		var mi := MeshInstance3D.new()
		if sh is CapsuleShape3D:
			var m := CapsuleMesh.new()
			m.radius = (sh as CapsuleShape3D).radius
			m.height = (sh as CapsuleShape3D).height
			mi.mesh = m
		elif sh is SphereShape3D:
			var m := SphereMesh.new()
			m.radius = (sh as SphereShape3D).radius
			m.height = m.radius * 2.0
			mi.mesh = m
		elif sh is BoxShape3D:
			var m := BoxMesh.new()
			m.size = (sh as BoxShape3D).size
			mi.mesh = m
		elif sh is ConcavePolygonShape3D:
			var am := ArrayMesh.new()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = (sh as ConcavePolygonShape3D).get_faces()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mi.mesh = am
		elif sh is CylinderShape3D:
			var m := CylinderMesh.new()
			m.top_radius = (sh as CylinderShape3D).radius
			m.bottom_radius = m.top_radius
			m.height = (sh as CylinderShape3D).height
			mi.mesh = m
		else:
			continue
		mi.material_override = mat
		cs.add_child(mi)


## Picture aid: the land's scanned leavings in two rows before the eye.
func debug_propshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 11.0
	var f := -player.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var keys := ["barrel_03", "old_military_crate", "cement_bag", "metal_jerrycan", "old_tyre", "barrel_stove", "wooden_crate_02", "wooden_bucket_01",
		"tree_stump_01", "root_cluster_01", "namaqualand_boulder_02", "namaqualand_boulder_05", "dry_branches_medium_01", "rusted_wheel_rim_02", "wicker_basket_01", "wooden_lantern_01"]
	var n := Node3D.new()
	add_child(n)
	n.global_position = player.global_position
	for i in keys.size():
		var row := i / 8
		var off := f * (5.0 + row * 4.5) + side * ((i % 8) - 3.5) * 1.6 * (1.0 + row * 0.6)
		var at := n.global_position + off
		WDress.kp(n, "scan", keys[i], Vector3(off.x, terrain.height_at(at.x, at.z) - n.global_position.y, off.z), 0.4, 1.0 if row == 0 else 0.8)
	_debug_aim(n.global_position + f * 7.0 + Vector3(0, -0.3, 0))
	for k in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/props.png")
	print("PROPS placed ", n.get_child_count())
	get_tree().quit()


## Picture aid: the farmsteads outside the towns named in TOWNS (default Cinderwick and Saint Hesk's), at noon,
## one picture each from in front of its door, saved as SHOT_OUT_<town>.png.
func debug_farmshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var towns: Array = Array(OS.get_environment("TOWNS").split(" ", false)) if OS.get_environment("TOWNS") != "" else ["cinderwick", town_build.city_key()]
	for k in towns:
		var f = null
		for fa in WShells.farm_at:
			if fa[0] == k:
				f = fa
				break
		if f == null:
			print("FARMSHOT none at ", k)
			continue
		var at: Vector3 = f[1]
		var front := Vector3(sin(f[2]), 0, cos(f[2]))
		var eye: Vector3 = at + front * 13.0 + front.cross(Vector3.UP) * 6.0
		eye.y = terrain.height_at(eye.x, eye.z) + 2.2
		player.place(eye, 0.0)
		player.input_locked = true
		WTownKit.stream(Vector2(at.x, at.z))
		for i in 40:
			await get_tree().process_frame
		var cam := get_viewport().get_camera_3d()
		cam.global_position = eye
		cam.look_at(at + Vector3(0, 2.0, 0))
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [OS.get_environment("SHOT_OUT"), k])
		print("FARMSHOT ", k)
	get_tree().quit()


## Testing aid: every town's plan and wall, for drawing; and that each keeps its houses and is unlike the others.
func debug_townplans() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var shapes := {}
	for k in WPlaces.SETTLEMENTS:
		var plan := town_build._town_plan(k)
		var houses := 0
		var wall := []
		for i in 48:
			wall.append(snappedf(town_build.town_wall_r(k, TAU * i / 48.0), 0.1))
		var parts := []
		for b in plan:
			if b.kind == "house":
				houses += 1
			parts.append([b.kind, snappedf(b.off.x, 0.1), snappedf(b.off.y, 0.1), snappedf(float(b.yaw), 0.01), b.w, b.d])
		print("TOWNPLAN ", JSON.stringify({"k": k, "style": town_build.town_style(k), "r": WPlaces.SETTLEMENTS[k].radius, "wall": wall, "parts": parts}))
		shapes[town_build.town_style(k)] = shapes.get(town_build.town_style(k), 0) + 1
		if houses < 6:
			print("TOWNPLANS few houses at ", k, " ", houses)
	var outs: int = get_meta("shells_out", 0)
	var barns: int = get_meta("shells_barns", 0)
	var kinds := 0
	for pk in WShells.PACKS:
		kinds += WShells.kinds(pk).size()
	var farms: int = WShells.farmsteads.values().reduce(func(a, b): return a + b, 0)
	print("TOWNPLANS towns=%d styles=%d shells=%d barns=%d kinds=%d farms=%d hesk_farms=%s" % [WPlaces.SETTLEMENTS.size(), shapes.size(), outs, barns, kinds, farms,
		str(int(WShells.farmsteads.get(town_build.city_key(), 0)) > 0 or int(WShells.farmsteads.get("hesk", 0)) > 0)])
	get_tree().quit()


## Picture aid: each town from high above, to see how it is laid out.
## Testing aid: what stands to be drawn near a town, by what holds it (no renderer needed).


func debug_townparts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k: String = OS.get_environment("TOWNS") if OS.get_environment("TOWNS") != "" else "cinderwick"
	var c := gpos(WPlaces.spos(k))
	var r: float = WPlaces.SETTLEMENTS[k].radius
	var eye := c + Vector3(0, 2, r * 0.8)
	player.place(eye, 0.0)
	for i in 120:
		await get_tree().process_frame
	var by := {}
	var shadow := 0
	var total := 0
	for g in find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var d := gi.global_position.distance_to(eye)
		if gi.visibility_range_end > 0.0 and d > gi.visibility_range_end + gi.visibility_range_end_margin:
			continue
		if d > 400.0 and not gi is MultiMeshInstance3D:
			continue
		var surf := 1
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			surf = (gi as MeshInstance3D).mesh.get_surface_count()
		var top: Node = gi
		while top.get_parent() and top.get_parent() != self:
			top = top.get_parent()
		var key := "%s:%s" % [top.get_class(), str(top.name).rstrip("0123456789@")]
		if OS.get_environment("DEEP") != "":
			var mname := str((gi as MeshInstance3D).mesh.resource_name) if gi is MeshInstance3D and (gi as MeshInstance3D).mesh else gi.get_class()
			var par := str(gi.get_parent().name).rstrip("0123456789@")
			key = "%s / %s / %s" % [key, par, mname.left(30)]
		if gi.get_script() != null or top.get_script() != null:
			key += "*" + str((top.get_script() as Script).resource_path.get_file() if top.get_script() else "")
		if OS.get_environment("DEEP") == "2" and key.ends_with("/ ") and randf() < 0.03:
			var chain := ""
			var q: Node = gi
			while q and q != self:
				chain = "%s(%s)<" % [str(q.name), q.get_class()] + chain
				q = q.get_parent()
			print("PARTS eg %s mesh=%s meta=%s" % [chain, (gi as MeshInstance3D).mesh.get_class() if gi is MeshInstance3D and (gi as MeshInstance3D).mesh else "-", top.get_meta_list()])
		by[key] = int(by.get(key, 0)) + surf
		if OS.get_environment("DEEP") == "3" and key.ends_with("/ "):
			var tk := "%s|%s" % [str(top.name), str(gi.get_parent().name)]
			_tops[tk] = int(_tops.get(tk, 0)) + 1
		total += surf
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			shadow += surf
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for kk in keys.slice(0, 30):
		print("PARTS %6d %s" % [by[kk], kk])
	print("PARTS total=%d shadow=%d" % [total, shadow])
	var tks := _tops.keys()
	tks.sort_custom(func(a, b): return _tops[a] > _tops[b])
	for tk in tks.slice(0, 25):
		var nm: String = str(tk).split("|")[0]
		var tn: Node = get_node_or_null(NodePath(nm))
		var info := ""
		if tn:
			info = "pos=%s metas=%s kids=%d script=%s" % [tn.get("global_position"), tn.get_meta_list(), tn.get_child_count(), tn.get_child(0).get_class() if tn.get_child_count() > 0 else "-"]
		print("TOP %d %s %s" % [_tops[tk], tk, info])
	get_tree().quit()


## Testing aid: draw calls and objects drawn, standing in each town looking across it at eye height.
func debug_towndraw() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var tot := 0
	var ks: Array = Array(OS.get_environment("TOWNS").split(",")) if OS.get_environment("TOWNS") != "" else WPlaces.SETTLEMENTS.keys()
	for k in ks:
		var c := gpos(WPlaces.spos(k))
		var r: float = WPlaces.SETTLEMENTS[k].radius
		player.place(c + Vector3(0, 2, r * 0.8), 0.0)
		for i in 60:
			await get_tree().process_frame
		var dc := 0
		var ob := 0
		for i in 10:
			await get_tree().process_frame
			dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			ob += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		print("TOWNDRAW %s draws=%d objects=%d" % [k, dc / 10, ob / 10])
		tot += dc / 10
	print("TOWNDRAW mean=%d" % (tot / maxi(1, ks.size())))
	get_tree().quit()


func debug_townsky() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 600.0
	var ks: Array = Array(OS.get_environment("TOWNS").split(",")) if OS.get_environment("TOWNS") != "" else ["cinderwick", "lanternwell", "kiln"]
	if OS.get_environment("BARN") != "":
		var bp: Vector2 = get_meta("barn_spots")[int(OS.get_environment("BARN"))]
		var bc := gpos(bp)
		player.place(bc + Vector3(0, 2, 30), 0.0)
		for i in 40:
			await get_tree().process_frame
		cam.global_position = bc + Vector3(14, 6, 22)
		cam.look_at(bc + Vector3(0, 3, 0), Vector3.UP)
		cam.make_current()
		for i in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/sky_barn.png")
		ks = []
	for k in ks:
		var c := gpos(WPlaces.spos(k))
		player.place(c + Vector3(0, 2, 0), 0.0)
		for i in 40:
			await get_tree().process_frame
		cam.global_position = c + Vector3(0, 70, 95)
		cam.look_at(c, Vector3.UP)
		cam.make_current()
		for i in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/sky_%s.png" % k)
		print("TOWNSKY ", k, " ", town_build.town_style(k))
	get_tree().quit()


func debug_townshot() -> void:
	await get_tree().create_timer(1.0).timeout
	var c := gpos(WPlaces.spos("cinderwick"))
	var at := c + Vector3(0, 0, 22)
	at.y = terrain.height_at(at.x, at.z) + 0.3
	player.place(at, 0.0)
	player.face(c + Vector3(0, 1.5, 0))
	clock = 11.0


## Test (co-op): beasts the host keeps are seen by a joiner, and a joiner's shot reaches the host's beast.
func debug_coopbeasts() -> void:
	await get_tree().create_timer(10.0).timeout
	if Net.authority():
		for k in 40:
			await get_tree().create_timer(1.0).timeout
			if k % 10 == 0:
				var g := _w_beast(_beast_next, "goat", player.global_position + Vector3(14, 1, 0))
				_beast_next += 1
		print("COOPB host beasts ", beasts.size(), " satchels ", satchels.size())
		return
	for k in 40:
		await get_tree().create_timer(1.0).timeout
		for id in beasts:
			var b = beasts[id]
			if is_instance_valid(b) and b.is_alive() and b.kind == "goat":
				print("COOPB joiner sees ", beasts.size(), " beasts; shoots goat ", id)
				var before := satchels.size()
				b.hurt(80.0, Vector3.FORWARD)
				await get_tree().create_timer(3.0).timeout
				print("COOPB joiner goat dead ", not b.is_alive(), " satchels +", satchels.size() - before)
				return
	print("COOPB joiner saw no goat; beasts ", beasts.size())


func debug_askshot() -> void:
	await get_tree().create_timer(1.0).timeout
	hud.ask("Leave the game?", "Leave", func(): pass)
	await get_tree().create_timer(1.0).timeout
	print("ASK root vis ", hud.root.visible, " kids ", hud.root.get_child_count(), " last ", hud.root.get_child(hud.root.get_child_count() - 1))


func debug_loadshot() -> void:
	hud.show_loading("The Ashen Waste", "The waste is raised")


func debug_deathshot() -> void:
	damage_player(9999.0, player.global_position + Vector3(1, 0, 0))


func debug_downed_join() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(4.0).timeout
	damage_player(9999.0, player.global_position + Vector3(1, 0, 0))
	print("DOWN downed=%s bleed=%.0f" % [downed, _bleed_t])
	await get_tree().create_timer(5.0).timeout
	print("DOWN bleed now %.0f" % _bleed_t)
	print("DOWN after raise: downed=%s health=%.0f" % [downed, player.health])


func debug_downed_host() -> void:
	inv.add("salts", 1)
	for t in 60:
		await get_tree().create_timer(1.0).timeout
		var any := false
		for id in avatars:
			any = any or avatars[id].downed
		if any:
			break
	for id in avatars:
		var a = avatars[id]
		print("HOST sees %s downed=%s hold=%.1f" % [Net.name_of(id), a.downed, a._area.get_meta("hold")])
		if a.downed:
			# Walk up beside them and press the revive key
			player.global_position = a.global_position + Vector3(1.2, 0.2, 0)
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_press("revive")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("revive")
	await get_tree().create_timer(1.0).timeout
	print("HOST salts left %d" % inv.count("salts"))


func debug_bannershot() -> void:
	hud.set_fx("desat", 0.85)
	hud.set_fx("dark", 0.35)
	hud.set_banner("Unconscious   34", "A companion can raise you.   Hold [Space] to wake at camp")


func debug_basestock() -> void:
	var p := player.global_position + Vector3(3, 0, 0)
	builder._rq_build(1, "campfire", gpos(Vector2(p.x, p.z)), 0.0)
	var c := player.global_position + Vector3(0, 0, 4)
	builder._rq_build(1, "chest", gpos(Vector2(c.x, c.z)), 0.0)
	await get_tree().create_timer(1.0).timeout
	var cid: String = base_chests()[0] if not base_chests().is_empty() else ""
	print("STOCK chests ", base_chests())
	inv.take("scrap", inv.count("scrap"))
	inv.add("scrap", 2)
	if cid != "":
		_rq_put(1, cid, "scrap", 10)
	print("STOCK scrap pack %d total %d" % [inv.count("scrap"), stock_count("scrap")])
	var ok := stock_pay({"scrap": 7})
	print("STOCK paid %s: pack %d chest %d" % [ok, inv.count("scrap"), _cont_count(cid, "scrap")])
	get_tree().quit()


func debug_floors() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var o := player.global_position + Vector3(30, 0, 30)
	var ci0 := floori(o.x / WBuilder.GRID)
	var cj0 := floori(o.z / WBuilder.GRID)
	var hs := {}
	for i in 4:
		for j in 4:
			var b: float = builder._cell_base(ci0 + i, cj0 + j)
			var p := Vector3((ci0 + i + 0.5) * WBuilder.GRID, b, (cj0 + j + 0.5) * WBuilder.GRID)
			builder._rq_build(1, "floor", p, 0.0)
			hs[snappedf(b, 0.01)] = true
	print("FLOORS distinct heights %d: %s slope %.2f" % [hs.size(), hs.keys(), builder._slope(ci0, cj0)])
	if DisplayServer.get_name() == "headless":
		get_tree().quit()
		return
	var c := Vector3((ci0 + 2) * WBuilder.GRID, 0, (cj0 + 2) * WBuilder.GRID)
	player.place(c + Vector3(-9, terrain.height_at(c.x - 9, c.z - 9) + 2.0 - c.y, -9), 0.0)
	player.face(c + Vector3(0, 6, 0))


## Testing aid: fills the pack and opens the pack, the making screen and a satchel in turn, for screenshots.
func debug_packshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in [["wood", 34], ["stone", 20], ["roast", 3], ["bandage", 4], ["salts", 1], ["shells", 40], ["herb", 9], ["cloth", 7],
			["coin", 5], ["hatchet", 1], ["tuber_seed", 6], ["scrap", 12], ["wood", 50], ["salt", 60], ["bone", 4]]:
		inv.add(it[0], it[1])
	ui.open_inventory("pack")
	ui._sel = 2
	ui._redraw()
	await get_tree().create_timer(6.0).timeout
	ui.open_inventory("craft")
	await get_tree().create_timer(6.0).timeout
	ui.close_all()
	shared("_rq_satchel", [Net.me(), player.global_position + Vector3(0, 0, -2), [["hide", 3], ["raw_meat", 2], ["bone", 6]], false])
	await get_tree().create_timer(1.0).timeout
	var sid: String = satchels.keys()[-1]
	ui.open_container(sid)


## Testing aid: holding interact on a satchel takes everything that fits; tidy merges stacks.
func debug_takeall() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	_debug_room(6)
	await get_tree().create_timer(1.0).timeout
	var had := [inv.count("hide"), inv.count("raw_meat"), inv.count("bone")]   # what the pack held before, picked up about the start
	shared("_rq_satchel", [Net.me(), player.global_position + Vector3(0, 0, -2), [["hide", 3], ["raw_meat", 2], ["bone", 6]], false])
	await get_tree().create_timer(1.0).timeout
	var sid: String = satchels.keys()[-1]
	var n0 := satchels.size()
	var asked := take_all(sid)
	await get_tree().create_timer(1.0).timeout
	print("TAKEALL asked=%d hide=%d meat=%d bone=%d satchel_gone=%s" % [asked, inv.count("hide") - had[0], inv.count("raw_meat") - had[1], inv.count("bone") - had[2], satchels.size() < n0])
	# A full pack takes only what fits
	for i in inv.slots.size():
		if inv.slots[i] == null:
			inv.slots[i] = {"id": "stone", "n": 60}
	inv.add("bone", 100)
	shared("_rq_satchel", [Net.me(), player.global_position + Vector3(0, 0, -2), [["hide", 2], ["oil", 1]], false])
	await get_tree().create_timer(1.0).timeout
	sid = satchels.keys()[-1]
	asked = take_all(sid)
	await get_tree().create_timer(1.0).timeout
	print("TAKEALL full asked=%d still_there=%s" % [asked, satchels.has(sid)])
	inv.slots[0] = {"id": "wood", "n": 5}
	inv.slots[5] = {"id": "wood", "n": 7}
	ui._tidy(inv)
	print("TIDY wood=%d first=%s" % [inv.count("wood"), inv.slots[0]])
	get_tree().quit()


## Testing aid (co-op): reports the join notice, the closed and opened fellowship list.
func debug_feed_host() -> void:
	for t in 12:
		await get_tree().create_timer(4.0).timeout
		var seen: Array = []
		if hud._feed:
			for l in hud._feed.get_children():
				seen.append(l.text)
		print("FEED t=%d lines=%s" % [(t + 1) * 4, seen])
	await get_tree().create_timer(9.0).timeout
	var lines: Array = []
	if hud._feed:
		for l in hud._feed.get_children():
			lines.append(l.text)
	print("FEED host lines=", lines, " rows_closed=", hud._fellowship.get_child_count() - 1)
	hud.fellowship_open = true
	await get_tree().create_timer(1.0).timeout
	var rows: Array = []
	for i in range(1, hud._fellowship.get_child_count()):
		var h = hud._fellowship.get_child(i)
		rows.append([h.get_child(1).text, h.get_child(0).text])
	print("FEED host open rows=", rows)
	get_tree().quit()


func debug_feed_join() -> void:
	await get_tree().create_timer(15.0).timeout
	get_tree().quit()


## Testing aid: marks two spots, opens the map zoomed in on the player.
func debug_markshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	reveal_place(WPlaces.spos("cinderwick"), 300.0)
	visited["cinderwick"] = true
	map_marks.clear()
	toggle_mark(player.global_position + Vector3(120, 0, -80))
	toggle_mark(player.global_position + Vector3(-200, 0, 150))
	toggle_mark(player.global_position + Vector3(-210, 0, 150))   # close to the last: takes it away
	toggle_mark(player.global_position + Vector3(-60, 0, 260))
	print("MARKS ", map_marks.size())
	ui._map_zoom = 3.0
	ui.open_map()


## Testing aid: drops three satchels before the player and looks at them.
func debug_lootshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var f: Vector3 = -player.global_transform.basis.z
	var r := Vector3(f.z, 0, -f.x)
	shared("_rq_satchel", [Net.me(), player.global_position + f * 6.0 - r * 2.5, [["wood", 3]], false])
	shared("_rq_satchel", [Net.me(), player.global_position + f * 8.0, [["t_ash", 1]], false])
	shared("_rq_satchel", [Net.me(), player.global_position + f * 6.0 + r * 2.5, [["bone", 3]], true])


## Testing aid: walks the guide through its steps by doing each thing, and shows it on screen.
## Testing aid: a new pilgrim's first hour, walked for real (at four times speed) and timed. Says what is
## near the start, how long each first step takes, what is said on screen and how long each word stays
## before the next replaces it, and when the first night falls.
func debug_firsthour() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 4.0
	var game_s := func() -> float: return (Time.get_ticks_msec() - t0) / 1000.0 * 4.0
	var start := player.global_position
	var near := {}
	for nd in nodes:
		var d := Vector2(nd.pos.x - start.x, nd.pos.z - start.z).length()
		if d < 150.0:
			near[nd.kind] = int(near.get(nd.kind, 0)) + 1
	var town := gpos(WPlaces.spos("cinderwick"))
	print("FIRST start=%s clock=%.1f to_town=%.0fm near150=%s pack=%s" % [str(start), clock, Vector2(town.x - start.x, town.z - start.z).length(), near, inv.to_data().filter(func(x): return x != null)])
	var steps := []
	var last_step := guide.step
	var mark := func(what: String): steps.append("%s@%.0fs" % [what, game_s.call()])
	# Walk, dodge
	Input.action_press("move_forward")
	await get_tree().create_timer(1.5).timeout
	Input.action_release("move_forward")
	Input.action_press("dash")
	await get_tree().physics_frame
	Input.action_release("dash")
	await get_tree().create_timer(1.0).timeout
	mark.call("walked step=%d" % guide.step)
	# Gather from the nearest tree and rock, holding the key as a player would (1.6 s each)
	var got := 0
	for kind in ["tree", "rock", "scrap"]:
		var best := -1
		var bd := INF
		for nd in nodes:
			if nd.kind == kind and nd.charges > 0:
				var d := Vector2(nd.pos.x - player.global_position.x, nd.pos.z - player.global_position.z).length()
				if d < bd:
					bd = d
					best = nd.id
		if best < 0:
			mark.call("no %s anywhere" % kind)
			continue
		var walk_s: float = bd / player.walk_speed
		mark.call("nearest %s %.0fm (%.0fs on foot)" % [kind, bd, walk_s])
		for k in 2:
			_gather(best)
			await get_tree().create_timer(1.6 / 4.0 + 0.3).timeout
		got += 1
	mark.call("gathered step=%d wood=%d stone=%d cloth=%d" % [guide.step, inv.count("wood"), inv.count("stone"), inv.count("cloth")])
	ui.open_inventory("pack")
	await get_tree().create_timer(0.6).timeout
	var can_bandage := inv.count("cloth") >= 2
	mark.call("pack step=%d can_make_bandage=%s" % [guide.step, can_bandage])
	ui.close_all()
	print("FIRST steps %s" % [steps])
	# The walk to Cinderwick, on foot at walking pace, never stopping; foes met are counted and the
	# pilgrim kept alive so the whole road is seen
	var met := {}
	var hurt := 0.0
	var walk_t0: float = game_s.call()
	Input.action_press("move_forward")
	while game_s.call() - walk_t0 < 1200.0:
		var to := town - player.global_position
		to.y = 0.0
		if to.length() < 40.0:
			break
		player.yaw = atan2(-to.x, -to.z)
		player.rotation.y = player.yaw
		if player.health < player.max_health:
			hurt += player.max_health - player.health
			player.health = player.max_health
		for e in enemies:
			if is_instance_valid(e) and e.global_position.distance_to(player.global_position) < 25.0:
				met[e.get_instance_id()] = e.kind
		await get_tree().create_timer(0.25).timeout
	Input.action_release("move_forward")
	var kinds := {}
	for k in met.values():
		kinds[k] = int(kinds.get(k, 0)) + 1
	print("FIRST town arrived=%s walk=%.0fs clock=%.1f foes_met=%s damage_taken=%.0f step=%d visited=%s" % [(town - player.global_position).length() < 60.0, game_s.call() - walk_t0, clock, kinds, hurt, guide.step, visited.has("cinderwick")])
	print("FIRST dusk_at=%.1f minutes_to_dusk=%.1f" % [weather.dusk(), (weather.dusk() - clock) * DAY_SECONDS / 24.0 / 60.0])
	# What was said, and how long each stayed before the next took its place
	var short := 0
	var lines := []
	for i in hud.text_log.size():
		var e: Array = hud.text_log[i]
		if e[1] == "note":
			continue   # asked for; what was shown is what counts
		var stay := -1.0
		var grew := false   # the next line shown is this one with more picked up added: not cut short
		for j in range(i + 1, hud.text_log.size()):
			if hud.text_log[j][1] == e[1]:
				stay = (hud.text_log[j][0] - e[0]) / 1000.0 * 4.0
				# picked-up lines merge: "+3 Deadwood" becomes "+8 Deadwood,  +4 Stone", the same kinds counted up
				var kinds_of := func(t: String) -> Array: return Array(t.split(",")).map(func(x): return x.strip_edges().trim_prefix("+").lstrip("0123456789 "))
				var a: Array = kinds_of.call(str(e[2]))
				var b: Array = kinds_of.call(str(hud.text_log[j][2]))
				grew = str(e[2]).begins_with("+") and a.all(func(k): return k in b)
				break
		if stay >= 0.0 and stay < 2.5 and not grew:
			short += 1
		lines.append("[%s %.0fs stay=%s] %s" % [e[1], (e[0] - t0) / 1000.0 * 4.0, ("%.1f" % stay) if stay >= 0.0 else "-", str(e[2]).replace("\n", " / ").left(140)])
	for l in lines:
		print("FIRST said ", l)
	print("FIRST summary lines=%d cut_short=%d" % [lines.size(), short])
	Engine.time_scale = 1.0
	get_tree().quit()


## Testing aid: lines under the compass that come together each get their turn; things picked up
## together share one line, counted up by kind.
func debug_toasts() -> void:
	await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(8.0).timeout   # the start's own words have passed
	hud.text_log.clear()
	hud.notify("+3 Deadwood")
	hud.notify("+2 Stone")
	hud.notify("+4 Deadwood")
	hud.notify("First line")
	hud.notify("Second line")
	hud.notify("Third line")
	var seen := {}
	var t := 0.0
	while t < 14.0:
		seen[hud.toast.text] = true
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var merged: bool = seen.has("+7 Deadwood,  +2 Stone")
	print("TOASTS merged=%s all_seen=%s" % [merged, seen.has("First line") and seen.has("Second line") and seen.has("Third line")])
	get_tree().quit()


func debug_guide() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	guide.begin(0)
	await get_tree().create_timer(1.5).timeout
	print("GUIDE start step=%d text=%s" % [guide.step, guide._text.text])
	player.global_position += Vector3(15, 0, 0)
	await get_tree().create_timer(1.5).timeout
	inv.add("wood", 6)
	await get_tree().create_timer(1.5).timeout
	ui.open_inventory("pack")
	await get_tree().create_timer(1.5).timeout
	award("make")
	await get_tree().create_timer(1.5).timeout
	ui.close_all()
	award("build")
	await get_tree().create_timer(1.5).timeout
	print("GUIDE after five step=%d text=%s" % [guide.step, guide._text.text])
	var d := char_data()
	print("GUIDE saved step=", d.guide)
	get_tree().quit()


## Testing aid: first steps done before the guide asks for them still count: dodge, gather, pack, make
## and a fire all done on the first step, the guide runs through to the town as soon as the walk is done.
func debug_guideearly() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	guide.begin(0)
	await get_tree().create_timer(1.0).timeout
	player.dodge_t = 0.3
	award("gather")
	award("gather")
	ui.open_inventory("pack")
	await get_tree().create_timer(0.5).timeout
	award("make")
	ui.close_all()
	award("build")
	await get_tree().create_timer(1.0).timeout
	var held := guide.step
	player.global_position += Vector3(15, 0, 0)
	await get_tree().create_timer(4.0).timeout
	print("GUIDEEARLY held=%d after_walk=%d town=%s" % [held, guide.step, guide.step >= 0 and WGuide.STEPS[guide.step][0] == "town"])
	get_tree().quit()


## Testing aid: with no foe about, the dodge step waits for one: it passes, and is said when a foe comes near.
func debug_guidedodge() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	guide.begin(1)
	await get_tree().create_timer(1.5).timeout
	var passed := guide.step > 1
	var said0: String = hud.narration.text
	var f := -player.global_transform.basis.z
	var foe := spawn_at("hollow", player.global_position + f * 12.0 + Vector3(0, 1.0, 0))
	foe.set_physics_process(false)
	await get_tree().create_timer(1.0).timeout
	var said: String = hud.narration.text
	print("GUIDEDODGE passed=%s later_said=%s" % [passed, said != said0 and said.contains("dodge")])
	get_tree().quit()


func debug_guideshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	guide.begin(1)


## Testing aid (combat): a stalker gathers before it bites; a dodge in that moment makes it miss;
## a heavy blow staggers it; a shot to the head does more.
func debug_combat() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.health = 100.0
	var e := spawn_at("rusher", player.global_position + Vector3(0, 0.5, -2.5))
	e._attack_cd = 0.0
	var winds := 0
	var hp0 := player.health
	for i in 40:
		await get_tree().physics_frame
		if e._wind > 0.0:
			winds += 1
	print("COMBAT wind frames=%d hp %.0f -> %.0f" % [winds, hp0, player.health])
	# Dodge through the next one
	e._attack_cd = 0.0
	while e._wind <= 0.0 and e.is_alive():
		await get_tree().physics_frame
	player.dodge_t = 0.5
	var hp1 := player.health
	while e._wind > 0.0:
		await get_tree().physics_frame
	print("COMBAT dodged hp %.0f -> %.0f" % [hp1, player.health])
	e._attack_cd = 0.0
	while e._wind <= 0.0 and e.is_alive():
		await get_tree().physics_frame
	e.hurt(e.max_hp * 0.45, Vector3(0, 0, -1))
	print("COMBAT staggered=%s wind_cancelled=%s" % [e._stagger > 0.0, e._wind <= 0.0])
	var wp: Array = e.weak_point()
	var o: Vector3 = wp[0] + Vector3(0, 0, 5)
	print("COMBAT head ray hits=%s body ray hits=%s" % [Arms._ray_near(o, Vector3(0, 0, -1), wp[0], wp[1]), Arms._ray_near(o + Vector3(0, -1.0, 0), Vector3(0, 0, -1), wp[0], wp[1])])
	get_tree().quit()


## Testing aid (polish pass, 3.1): springs and spits are gathered before they come. A hauler stops, roars and
## marks its lane before it charges; a rusher crouches before it leaps; a spitter hums before it spits. Each
## gap is measured in the game's own time; a pilgrim who steps out of the hauler's lane during it is not struck.
## A fellowship split across the waste: foes rising by two pilgrims are made for two, not for the whole
## fellowship; an event far from the others is sized for those near it; the night serves each in turn.
func debug_crowdnear() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(0.5).timeout
	var at: Vector3 = player.global_position
	var far := at + Vector3(900, 0, 0)
	WCrowd.fake_at = [at, at + Vector3(6, 0, 0), far, far + Vector3(4, 0, 0), far + Vector3(0, 0, 5), far + Vector3(3, 0, 3)]
	var all6: int = WCrowd.count(self)
	var e = spawn_at("rusher", at + Vector3(25, 1, 0))
	var got: float = e.max_hp / (float(LesserSpeeb.KINDS.rusher.hp) * Game.difficulty_scale("hp") * LesserSpeeb.HP_K)   # (every form a quarter more since 0.45)
	var land: float = TIER_HP[tier_at(at + Vector3(25, 1, 0)) - 1] * vow_mult(at + Vector3(25, 1, 0), 1.3)
	var two: bool = is_equal_approx(got / land, WCrowd.hp_near(self, at)) and is_equal_approx(WCrowd.hp_near(self, at), 1.0 + WCrowd.PER_HP)
	e.die(false)
	var ev_here: int = WCrowd.scale_near(self, at + Vector3(200, 0, 0), 10, WEvents.NEAR_EVENT)
	var ev_all: int = WCrowd.scale(self, 10)
	WCrowd.fake_at = []
	var order := []
	_wave_turn = 0
	for i in 3:
		order.append(_wave_order(["a", "b", "c"])[0])
	# A friend's tale takes over the compass only when it follows nothing live
	var was: String = quests.tracked
	quests.tracked = ""
	var empty_follows := follows_taken()
	var live: Array = quests.active()
	quests.tracked = str(live[0].id) if not live.is_empty() else ""
	var busy_keeps := not live.is_empty() and not follows_taken()
	quests.tracked = was
	print("CROWDNEAR all=%d two=%s event=%d/%d turns=%s compass=%s,%s" % [all6, two, ev_here, ev_all, ",".join(order), empty_follows, busy_keeps])
	get_tree().quit()


## A pilgrim away is paid on coming back what the told tales' steps and ends gave meanwhile, once; the
## people's daily errands are not paid to the absent; a new pilgrim is reckoned from now.
func debug_owed() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	var tale := {"id": "story_owed", "story": "owed", "title": "Owed", "state": "done", "stage": 2,
		"steps": [{"t": "talk", "give": [["salt", 3]]}, {"t": "choose", "opts": [{"give": [["salt", 4]]}, {"give": [["salt", 40]]}]}],
		"chose_1": 0, "reward": {"salt": 7, "items": [["bandage", 1]]}}
	var errand := {"id": "errand_owed", "title": "Errand", "state": "done", "stage": 1,
		"steps": [{"t": "talk", "give": [["salt", 50]]}], "reward": {"salt": 60}}
	quests.quests["story_owed"] = tale
	quests.quests["errand_owed"] = errand
	var new_one: Dictionary = quests.paid_now()
	var fresh: bool = int(new_one.get("story_owed", -1)) == 3 and not new_one.has("errand_owed")
	steps_paid = new_one.duplicate()
	steps_paid["story_owed"] = 0
	_paid_known = true
	var salt0: int = inv.count("salt")
	var band0: int = inv.count("bandage")
	await _settle_owed()
	var paid: int = inv.count("salt") - salt0
	var band: int = inv.count("bandage") - band0
	var salt1: int = inv.count("salt")
	await _settle_owed()
	var once: bool = inv.count("salt") == salt1
	var kept: bool = int(char_data().get("paid", {}).get("story_owed", -1)) == 3
	quests.quests.erase("story_owed")
	quests.quests.erase("errand_owed")
	print("OWED fresh=%s paid=%d band=%d once=%s kept=%s" % [fresh, paid, band, once, kept])
	get_tree().quit()


## A walled-off foe comes back behind the pilgrim it hunted, out of their sight; a hunting foe follows to
## 140 m before it is let go, a calm one only to 90 m.
func debug_rescue() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(1.0).timeout
	var pp: Vector3 = player.global_position
	var fwd := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	var e := spawn_at("rusher", pp + fwd * 6.0 + Vector3(0, 1, 0))
	await get_tree().physics_frame
	var behind := 0
	var near := 0
	for i in 10:
		var sp = e.rescue_spot(player)
		if sp == null:
			continue
		var off: Vector3 = sp - pp
		off.y = 0.0
		if off.dot(fwd) < -3.0:
			behind += 1
		if off.length() < 16.0:
			near += 1
	e.die(false)
	var side := fwd.cross(Vector3.UP).normalized()
	var hunt := spawn_at("rusher", pp + side * 120.0 + Vector3(0, 2, 0))
	var calm := spawn_at("rusher", pp - side * 120.0 + Vector3(0, 2, 0))
	hunt.mind = "hunt"
	calm.mind = "calm"
	var lost := [hunt.lost_at(), calm.lost_at()]
	for i in 10:
		await get_tree().physics_frame
		if is_instance_valid(hunt) and hunt.is_alive():
			hunt.mind = "hunt"
	var kept: bool = is_instance_valid(hunt) and hunt.is_alive()
	var gone: bool = not is_instance_valid(calm) or not calm.is_alive()
	print("RESCUE behind=%d near=%d lost=%d,%d kept=%s gone=%s" % [behind, near, int(lost[0]), int(lost[1]), kept, gone])
	get_tree().quit()


## A squatter given a meal tells of salvage at the nearest other ruin: it is flagged for the fellowship, shown in
## What Now, and its chest gives scrap once to the first who opens it.
func debug_salvage() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var r0 = null
	for r in ruins:
		if str(r.kind) in OLD_RUIN_KINDS and not WRuinEvents.is_far(r):
			r0 = r
			break
	var at: Vector3 = gpos(Vector2(r0.pos.x, r0.pos.z))
	player.place(at + Vector3(0, 1.0, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	_w_ruin_event(str(r0.id), "squatter", at + Vector3(6, 0, 0), 2, 5)
	var near = ruin_events.near_ruin(str(r0.id), at + Vector3(6, 0, 0))
	inv.add("meat", 1)
	ruin_events.use(str(r0.id))   # they ask
	ruin_events.use(str(r0.id))   # the meal is shared
	await get_tree().create_timer(0.3).timeout
	var rid := str(near.id)
	var told: bool = flags.has("salvtip_" + rid)
	var shown: bool = str(heaps.goal(player.global_position).get("title", "")).begins_with("Salvage")
	var cid := rid + "_0"
	var opened := crates.has(cid)
	var n0 := WHeaps.salvage_found
	_rq_open(Net.me(), cid)
	var bag := Inventory.new(14)
	bag.from_data(containers.get(cid, []))
	var scrap: int = bag.count("scrap")
	_rq_open(Net.me(), cid)
	var once: bool = WHeaps.salvage_found == n0 + 1 and flags.has("salvage_" + rid)
	var gone: bool = not str(heaps.goal(player.global_position).get("title", "")).begins_with("Salvage")
	print("SALVAGE told=%s shown=%s crate=%s scrap=%s once=%s gone=%s" % [told, shown, opened, scrap >= WHeaps.SALVAGE[0], once, gone])
	get_tree().quit()


## The quest bot (WQuestBot): every tale played step by step; fails on a stuck tale and on the feel budgets
## (docs/polish/LOG.md). Prints a QBOT line a tale and the totals.
func debug_questbot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	clock = 12.0
	dev.god = true
	player.max_health = 100000.0
	player.health = 100000.0
	if "coop" in OS.get_cmdline_user_args():
		# With a friend: wait for them, and the bot asks them after each tale what they see of it
		for i in 120:
			if Net.online and Net.players.size() > 1 and qbot_friend_ready:
				break
			await get_tree().create_timer(1.0).timeout
		print("QBOT coop players=%d" % Net.players.size())
	var bot := WQuestBot.new(self)
	var tot: Dictionary = await bot.run_all()
	var over: Array = []
	for k in QBOT_BUDGET:
		var b: Array = QBOT_BUDGET[k]
		if float(tot[k]) > float(b[0]):
			over.append("%s=%s>%s" % [k, str(tot[k]), str(b[0])])
	print("QBOT budgets=%s %s" % ["ok" if over.is_empty() else "over", " ".join(over)])
	get_tree().quit()


## (quest bot, co-op) What the friend sees of a tale: the host asks, the friend answers, the host compares.


## Testing aid (the quest bot's friend): joins, says it is here, and answers the bot's questions until the host goes.
func debug_qbotclient() -> void:
	var t := 0
	while not ready_world and t < 150:
		await get_tree().create_timer(1.0).timeout
		t += 1
	await get_tree().create_timer(3.0).timeout
	shared("_rq_qbot_seen", [Net.me(), "", -1, "here"])
	print("QBOTCLIENT ready=%s" % ready_world)
	while Net.online:
		await get_tree().create_timer(1.0).timeout
	print("QBOTCLIENT host gone")
	get_tree().quit()


## The quest bot's budgets: the most each total may reach (with why). Set from the first run on this branch.
## First run (2026-12-10, solo, 62 tales): stuck 0, p50 5 min, p90 20 min, walk p50 56%, walk max 97% (the
## herald tales' hand-in across the sea), gap p90 19 min, 43 tales sharing a step shape with another.


## "I'm stuck": refused with a foe hunting near and beside a kept flame, once a minute, and it takes the pilgrim
## off a boat seat.
func debug_unstickrules() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(1.0).timeout
	var first := ask_unstick() == ""
	var again := ask_unstick() != ""
	_unstick_at = -1000.0
	var e := spawn_at("rusher", player.global_position + Vector3(8, 1, 0))
	e.mind = "hunt"
	e.set_physics_process(false)
	var fight := ask_unstick() != ""
	e.die(false)
	await get_tree().physics_frame
	_unstick_at = -1000.0
	player.place(beacon_nodes[0].pos + Vector3(5, 1.5, 0), 0.0)
	vigils[0] = 60.0
	var flame := ask_unstick() != ""
	vigils.erase(0)
	print("UNSTICKRULES first=%s again=%s fight=%s flame=%s" % [first, again, fight, flame])
	get_tree().quit()


## Struck foes show it: a body-built foe (its head hidden) flashes over its body and lets go of the flash,
## plate throws sparks, a kin's tint comes back after the flash, and with blood off a blow raises dust.
func debug_struck() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var at: Vector3 = player.global_position + Vector3(0, 0.5, -8)
	var g := spawn_at("unlit_gun", at)
	for i in 5:
		await get_tree().physics_frame
	var hid: bool = not g.head.visible
	var s0 := LesserSpeeb.sparks_shown
	LesserSpeeb.harm_kind = "bullet"
	LesserSpeeb.harm_head = false
	g.hurt(5.0, Vector3(0, 0, -1))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lit: bool = g._body_glow != null and g._body_glow.albedo_color.a > 0.02 and not g._body_meshes.is_empty()   # a blow on plate flashes dimly (0.3)
	var sparks: bool = LesserSpeeb.sparks_shown > s0
	for i in 60:
		await get_tree().physics_frame
	var faded: bool = g._body_glow != null and g._body_glow.albedo_color.a == 0.0
	for m in g._body_meshes:
		if is_instance_valid(m) and m.material_overlay == g._body_glow:
			faded = false
	var h := spawn_at("hollow", at + Vector3(3, 0, 0))
	for i in 5:
		await get_tree().physics_frame
	h._tint(Color(0.8, 0.1, 0.1))
	Game.blood = false
	var d0 := LesserSpeeb.dust_shown
	LesserSpeeb.harm_kind = "bullet"
	h.hurt(3.0, Vector3(0, 0, -1))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lit2: bool = h._body_glow != null and h._body_glow.albedo_color.a > 0.1
	for i in 60:
		await get_tree().physics_frame
	var tint := lit2 and not h._body_meshes.is_empty()
	for m in h._body_meshes:
		if is_instance_valid(m) and (m.material_overlay == null or m.material_overlay == h._body_glow):
			tint = false
	var dust: bool = LesserSpeeb.dust_shown > d0
	Game.blood = true
	LesserSpeeb.harm_kind = ""
	print("STRUCK hidden=%s lit=%s faded=%s sparks=%s tint=%s dust=%s" % [hid, lit, faded, sparks, tint, dust])
	get_tree().quit()


## Kill voice and last cries: Brelm doesn't speak over every kill (never within 20 s, and inside a minute
## only every fifth kill; a lone kill after a quiet spell is spoken over), no line comes back within eight,
## and each kind falls with its own sound.
func debug_killvoice() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var said := []
	for t in [0.0, 5.0, 10.0, 15.0, 21.0, 22.0, 30.0, 100.0]:
		said.append(kill_line_due(t))
	var gate: bool = said == [true, false, false, false, false, true, false, true]
	Game.voice_lines = true
	var lines := []
	for i in 8:
		kill_line()
		lines.append(_last_line)
	var fresh := true
	for i in lines.size():
		if lines.count(lines[i]) > 1:
			fresh = false
	var at: Vector3 = player.global_position + Vector3(0, 0.5, -8)
	LesserSpeeb.last_cries.clear()
	for k in ["rusher", "brute", "hollow"]:
		var e := spawn_at(k, at)
		await get_tree().physics_frame
		e.die(true)
	var heard: Dictionary = LesserSpeeb.last_cries
	print("KILLVOICE gate=%s fresh=%s cries=%s" % [gate, fresh, ",".join(heard.keys())])
	get_tree().quit()


func debug_tells() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var at: Vector3 = player.global_position
	var fwd := Vector3(0, 0, -1)
	# The hauler
	var b := spawn_at("brute", at + fwd * 10.0 + Vector3(0, 0.5, 0))
	var lanes0 := int(marks_seen.get(1, 0))
	var t0 := -1.0
	var gap := -1.0
	var hp0 := player.health
	var moved := false
	# Timed in game time (physics steps), not by the wall clock: a slow headless machine drops frames, and the
	# wall clock then read the 0.7 s gather as 0.9 s and failed the check with nothing wrong in the game
	var step := 1.0 / float(Engine.physics_ticks_per_second)
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(b):
			break
		if t0 >= 0.0:
			t0 += step
		if t0 < 0.0 and b._pounce > 0.0:
			t0 = 0.0
		if t0 >= 0.0 and not moved:
			moved = true
			player.place(at + Vector3(9, 1.0, 0), 0.0)   # out of its lane while it gathers
		if t0 >= 0.0 and b._charge > 0.0:
			gap = t0
			break
	for i in 120:
		await get_tree().physics_frame
		if not is_instance_valid(b) or b._charge <= 0.0:
			break   # (only the charge itself: what it does after is its ordinary bite)
	var lane: bool = int(marks_seen.get(1, 0)) > lanes0
	var spared: bool = player.health >= hp0 - 1.0
	if is_instance_valid(b):
		b.queue_free()
	player.place(at, 0.0)
	await get_tree().create_timer(0.3).timeout
	# One who stands in the lane is struck
	var b2_at: Vector3 = at + fwd * 10.0
	b2_at.y = terrain.height_at(b2_at.x, b2_at.z) + 0.5   # on the ground (on a slope, at the pilgrim's height it fell)
	var b2 := spawn_at("brute", b2_at)
	var hp2 := player.health
	var charged := false
	# The charge is begun here, straight at the pilgrim (whether a brute chooses to charge is its own dice; what
	# is checked is that one standing in the lane is struck)
	for i in 10:
		await get_tree().physics_frame
	if is_instance_valid(b2) and b2._pounce <= 0.0 and b2._charge <= 0.0:
		var to2: Vector3 = player.global_position - b2.global_position
		to2.y = 0.0
		b2._begin_pounce("charge", to2.normalized())
	var closest := INF
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(b2):
			break
		if b2._charge > 0.0:
			charged = true
			closest = minf(closest, b2.global_position.distance_to(player.global_position))
		if charged and b2._charge <= 0.0:
			break
	var struck: bool = player.health < hp2 - 1.0
	if not struck:
		print("TELLS lane2 charged=%s closest=%.2f" % [charged, closest])
	if is_instance_valid(b2):
		b2.queue_free()
	player.place(at, 0.0)
	await get_tree().create_timer(0.3).timeout
	# The rusher
	var r := spawn_at("rusher", at + fwd * 6.0 + Vector3(0, 0.5, 0))
	r._attack_cd = 9.0
	var rt0 := -1.0
	var rgap := -1.0
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(r):
			break
		if rt0 >= 0.0:
			rt0 += step
		if rt0 < 0.0 and r._pounce > 0.0:
			rt0 = 0.0
		if rt0 >= 0.0 and r._pounce <= 0.0 and r.velocity.y > 3.0:
			rgap = rt0
			break
	if is_instance_valid(r):
		r.queue_free()
	# The spitter
	var sp := spawn_at("spitter", at + fwd * 14.0 + Vector3(0, 0.5, 0))
	var g0: int = LesserSpeeb.spits_gathered
	var st0 := -1.0
	var sgap := -1.0
	var shots0 := get_tree().get_nodes_in_group("foe_shot").size()
	for i in 900:
		await get_tree().physics_frame
		if not is_instance_valid(sp):
			break
		if st0 >= 0.0:
			st0 += step
		if st0 < 0.0 and sp._spit_wind > 0.0:
			st0 = 0.0
		if st0 >= 0.0 and sp._spit_wind <= 0.0:
			sgap = st0
			break
	print("TELLS charge=%.2f lane=%s spared=%s struck=%s leap=%.2f spit=%.2f gathered=%d" % [gap, lane, spared, struck, rgap, sgap, LesserSpeeb.spits_gathered - g0])
	get_tree().quit()


## Testing aid: practice with a gun grows by using it, gives its bonus, and is kept in the save.
func debug_practice() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	var g: String = wpn.gun()
	skills.use[g] = 0   # earlier checks in the same world may have practised it already
	var d0: float = wpn.spec().dmg
	var e := spawn_at("rusher", player.global_position + Vector3(0, 0.5, -3))
	e.hp = 10000.0
	e.set_meta("raid", true)
	var lv0: int = skills.use_level(g)
	for i in 200:
		wpn._practise(g, {e: 1})
	var lv1: int = skills.use_level(g)
	var d1: float = wpn.spec().dmg
	var back := WSkills.new()
	back.from_data(skills.to_data())
	# The gun in hand is a starter (0.40), known a little from the first: it starts at rank 1, not 0
	print("PRACTICE level %d -> %d dmg %.1f -> %.1f kept=%s rose=%s" % [lv0, lv1, d0, d1, back.use_level(g) == lv1, lv1 > lv0 and d1 > d0])
	get_tree().quit()


## Testing aid: the kick pattern repeats, the view settles back, and the sights hold tighter than the hip.
func debug_recoil() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	wpn.shells = 99
	# The gun's own kick, not a green hand's (0.40: a starter's kick is half again as strong and settles slower):
	# a Hardened hand, where mastery is neutral, as the alpha recoil checks measure it
	skills.use[wpn.gun()] = WSkills.use_need(5)
	wpn._spec_cache.clear()
	var runs: Array = []
	Arms.no_flinch = true   # the kick itself, not the hand's flinch (0.45)
	for run in 2:
		player.yaw = 0.0
		player.pitch = 0.0
		wpn._rec = Vector2.ZERO
		wpn._string = 0
		var ys: Array = []
		for i in 4:
			wpn._cool = 0.0
			var y0: float = player.yaw
			wpn._try_fire()
			ys.append(snappedf(player.yaw - y0, 0.0001))   # each shot's own pull to the side: the gun's fixed pattern
			await get_tree().create_timer(0.05).timeout
		var top: float = player.pitch
		await get_tree().create_timer(1.2).timeout
		runs.append([ys, top, player.pitch])
	var hip: float = wpn.shot_spread()
	wpn._aim = 1.0
	var ads: float = wpn.shot_spread()
	Arms.no_flinch = false
	print("RECOIL same=%s lifted=%.3f settled=%.3f hip=%.4f ads=%.4f" % [runs[0][0] == runs[1][0], runs[0][1], runs[0][2], hip, ads])
	get_tree().quit()


## Testing aid (polish pass, 4.2-4.3): the heavy guns hold the world still a frame or two when a round lands in
## a body, the light ones never; a held burst's climb stops growing (the minigun's whole belt), and each
## automatic climbs by its own kick.
## The code-made gunshots (Game.sim_shots, GunSim): every gun's takes are there and play at a sane level for its
## parts and place; a supersonic round cracks past the listener before its shot arrives, a subsonic one does not;
## the ears' dose follows the level at the eardrum (bare rifle shots ring them in a few, foam plugs never, a
## rifle through electronic muffs barely); loud shots duck the world.
func debug_simshots() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.sim_shots = true
	Game.apply_volume()
	var missing: Array = []
	var vols := {}
	for g in GunSim.GUNS:
		for t in ["", "_brake", "_supp", "_room", "_near", "_far"]:
			if takes_of("gs_" + g + t).is_empty():
				missing.append(g + t)
		var bare: Array = Arms.sim_own(g, [], false, false)
		var brake: Array = Arms.sim_own(g, ["muzzle_brake"], false, false)
		var can: Array = Arms.sim_own(g, ["suppressor"], true, false)
		var inside: Array = Arms.sim_own(g, ["long_barrel"], false, true)
		vols[g] = [snappedf(bare[1], 0.1), snappedf(brake[1], 0.1), snappedf(can[1], 0.1), str(inside[0]).ends_with("_room")]
	for c in ["a", "b", "c"]:
		if takes_of("gs_crack_" + c).is_empty():
			missing.append("crack_" + c)
	var sane := vols.values().all(func(v): return absf(v[0]) < 0.01 and v[1] > -1.0 and v[1] < 12.0 and v[2] > -12.0 and v[2] < 4.0 and v[3])
	# Heard off: louder near than far, and a 1 km shot still there
	var cam := get_viewport().get_camera_3d()
	var here := cam.global_position
	var near_l := GunSim.at("sniper", 15.0)
	var far_l := GunSim.at("sniper", 1000.0)
	# A crack: a Mosin round passing 2 m off at 200 m comes before its shot; a 9 mm from 200 m does not crack
	var is_crack := func(n): return n is AudioStreamPlayer3D and (n as AudioStreamPlayer3D).stream and \
			(n as AudioStreamPlayer3D).stream.resource_path.contains("gs_crack")
	var cracked := 0
	sim_crack("sniper", here + Vector3(0, 0, 200), Vector3(0, 0, -1), here + Vector3(2, 0, 0))
	for k in 30:
		await get_tree().create_timer(0.05).timeout
		cracked = maxi(cracked, get_children().filter(is_crack).size())
	var cracked2 := 0
	sim_crack("pistol", here + Vector3(0, 0, 200), Vector3(0, 0, -1), here + Vector3(2, 0, 0))
	for k in 30:
		await get_tree().create_timer(0.05).timeout
		cracked2 = maxi(cracked2, get_children().filter(is_crack).size())
	# The ears: a dozen or so bare Mosin shots ring them; with foam plugs or electronic muffs thirty do not
	var ears := WEars.of(self)
	Game.ear_ringing = true
	Game.hearing = 0
	var rings := {}
	for id in ["", "earplugs", "electronic_earmuffs"]:
		ears.dose = 0.0
		ears.ring = 0.0
		var wear: Dictionary = Game.arms_now().get("wear", {})
		if id == "":
			wear.erase("ears")
		else:
			wear["ears"] = id
		Game.arms_now()["wear"] = wear
		var n := 0
		for k in 30:
			ears.clock += 1.0
			WEars.shot(self, "sniper", false, null, GunSim.GUNS.sniper.ear)
			n += 1
			if ears.ring > 0.0:
				break
		rings[id if id != "" else "bare"] = n if ears.ring > 0.0 else 0
	Game.arms_now().get("wear", {}).erase("ears")
	ears.dose = 0.0
	ears.ring = 0.0
	Game.duck_world(12.0)
	var ducked := Game._duck_db
	await get_tree().create_timer(1.5).timeout
	print("SIMSHOTS missing=%s sane=%s vols=%s" % [missing, sane, vols])
	print("SIMSHOTS fall near=%.0f far=%.0f carries=%s crack=%s subsonic_quiet=%s" % [near_l, far_l, far_l > 80.0 and near_l > far_l + 30.0, cracked >= 1, cracked2 == 0])
	print("SIMSHOTS ears bare=%d foam=%d emuffs=%d ducked=%.0f back=%.1f" % [rings.bare, rings.earplugs, rings.electronic_earmuffs, ducked, Game._duck_db])
	# Impacts (0.45): every surface's takes are there; a rifle round hits a body harder than a 9 mm, steel rings
	# louder than earth, a far hit is quieter and duller, and a hit nearby plays (after its distance's delay)
	var hit_missing: Array = []
	for key in HitSim.HITS:
		if takes_of("gs_hit_" + key).is_empty() or takes_of("gs_hit_" + key + "_far").is_empty():
			hit_missing.append(key)
	if takes_of("gs_rico").is_empty():
		hit_missing.append("rico")
	var rifle_l: float = HitSim.at("flesh", "sniper", 800.0, 10.0)[1]
	var pistol_l: float = HitSim.at("flesh", "pistol", 350.0, 10.0)[1]
	var iron_l: float = HitSim.at("iron", "machine_gun", 800.0, 10.0)[1]
	var earth_l: float = HitSim.at("earth", "machine_gun", 800.0, 10.0)[1]
	var far_h: Array = HitSim.at("iron", "machine_gun", 800.0, 300.0)
	var before := get_children().size()
	sim_hit("stone", "machine_gun", 800.0, player.global_position + Vector3(4, 0, 0))
	await get_tree().create_timer(0.1).timeout
	var played := get_children().filter(func(c): return c is AudioStreamPlayer3D and c.stream != null and c.playing).size() > 0 and get_children().size() > before
	print("SIMHITS missing=%s order=%s far=%s played=%s" % [hit_missing, rifle_l > pistol_l + 3.0 and iron_l > earth_l + 6.0, str(far_h[0]).ends_with("_far") and float(far_h[1]) < iron_l - 30.0, played])
	get_tree().quit()


func debug_gunfeel() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var out := {}
	# Each gun's hit-stop when a round lands in a body: the heavy ones hold the world a moment (longer on a
	# kill), the light and automatic ones never do. (A real shot's spread makes a fired round a coin toss in a
	# headless run, so the stop is given the struck foe as the shot gives it.)
	var e := spawn_at("brute", player.global_position + Vector3(0, 0.5, -6))
	e.set_physics_process(false)
	for g in ["sniper", "revolver", "machine_gun", "smg"]:
		arms.owned.append(g)
		arms.primary = g
		rearm()
		await get_tree().create_timer(0.3).timeout
		var wpn = player.weapon
		var s0: int = Arms.gun_stops
		Arms.last_gun_stop = 0.0
		wpn._gun_stop({e: 10.0})
		var alive_stop: float = Arms.last_gun_stop
		await get_tree().create_timer(0.3, true, false, true).timeout
		out[g] = [Arms.gun_stops - s0, alive_stop]
	# A killing shot holds a little longer
	arms.primary = "sniper"
	rearm()
	await get_tree().create_timer(0.3).timeout
	e.die(true)
	player.weapon._gun_stop({e: 10.0})
	var kill_stop: float = Arms.last_gun_stop
	await get_tree().create_timer(0.3, true, false, true).timeout
	# A held burst: the climb stops growing, and the bare minigun climbs more a round than the Machine Gun, since its
	# heft (2.6 against 1.5) multiplies the climb until parts or a brace tame it (heavy guns kick hard, 0.40)
	var climbs := {}
	for g in ["machine_gun", "minigun"]:
		arms.owned.append(g)
		arms.primary = g
		rearm()
		await get_tree().create_timer(0.5).timeout
		var wpn = player.weapon
		wpn.shells = 999
		player.pitch = -0.6
		var last := 0.0
		for i in 150:
			wpn._cool = 0.0
			wpn._spin = 1.0
			player.pitch = -0.3
			var p0: float = player.pitch
			wpn._try_fire()
			last = player.pitch - p0
			await get_tree().physics_frame
		climbs[g] = [wpn._climb, last]
	print("GUNFEEL sniper=%d/%.3f revolver=%d/%.3f mg=%d smg=%d kill=%.3f capped=%s mg_round=%.4f mini_round=%.4f heavier=%s" % [out.sniper[0], out.sniper[1], out.revolver[0], out.revolver[1], out.machine_gun[0], out.smg[0], kill_stop,
		climbs.machine_gun[0] <= Arms.CLIMB_MAX + 0.001 and climbs.minigun[0] <= Arms.CLIMB_MAX + 0.001, climbs.machine_gun[1], climbs.minigun[1], climbs.minigun[1] > climbs.machine_gun[1]])
	get_tree().quit()


## Testing aid: the scans that came as one piece have their moving parts cut out (pump, slide, magazine).
func debug_gunparts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	var out: Array = []
	for g in Arms.CARVE:
		var n: Node3D = wpn._build(g, [])
		var parts := 0
		for role in ["pump", "mag"]:
			if n.has_meta(role):
				parts += (n.get_meta(role) as Node3D).find_children("*", "MeshInstance3D", true, false).size()
		out.append("%s=%d" % [g, parts])
		n.free()
	print("GUNPARTS ", " ".join(out))
	get_tree().quit()


## Testing aid: shots indoors ring, shots through a wall are dulled, suppressed ones carry less (docs/gunshot_acoustics.md).
func debug_gun_acoustics() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var me := player.global_position
	var out_at := me + Vector3(40, 0, 0)
	out_at.y = terrain.height_at(out_at.x, out_at.z)
	var roof := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(8, 0.3, 8)
	cs.shape = bx
	roof.add_child(cs)
	add_child(roof)
	roof.global_position = me + Vector3(0, 4.0, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var in_me: bool = enclosed(me)
	var in_out: bool = enclosed(out_at)
	set_room(true)
	var gi := AudioServer.get_bus_index("Guns")
	var ring_on := false
	for k in AudioServer.get_bus_effect_count(gi):
		if AudioServer.get_bus_effect(gi, k) is AudioEffectReverb:
			ring_on = AudioServer.is_bus_effect_enabled(gi, k)
	set_room(false)
	var cam := get_viewport().get_camera_3d()
	var walled_cut := 0.0
	var before := _voices.size()
	if cam and enclosed(cam.global_position):
		sfx("rifle", 0.0, out_at)
		if _voices.size() > before:
			walled_cut = (_voices.back() as AudioStreamPlayer3D).attenuation_filter_cutoff_hz
	var supp_r: Vector2 = _reach("supp_pistol")
	var rifle_r: Vector2 = _reach("supp_rifle")
	var ok: bool = in_me and not in_out and ring_on and walled_cut == 700.0 and supp_r.y < rifle_r.y and rifle_r.y < _reach("rifle").y
	print("GUNACOUSTICS in=%s out=%s ring=%s walled_cut=%.0f supp=%s supp_rifle=%s ok=%s" % [in_me, in_out, ring_on, walled_cut, supp_r, rifle_r, ok])
	get_tree().quit()


## Testing aid: the pistol's weapon light comes on down the sight in the dark, and not by day or from the hip.
func debug_pistol_light() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	var si: int = wpn.guns.find("pistol")
	if si < 0:
		print("PISTOLLIGHT has_pistol=false")
		get_tree().quit()
		return
	wpn.swap(si)
	await get_tree().create_timer(0.6).timeout
	var lens: bool = wpn._torch_lens != null
	var res := {}
	for c in [["day_aim", 12.0, true], ["night_hip", 0.5, false], ["night_aim", 0.5, true]]:
		clock = float(c[1])
		wpn.debug_aim = bool(c[2])
		await get_tree().create_timer(1.2).timeout
		res[c[0]] = wpn._torch.visible and wpn._torch.light_energy > 1.0
	var ok: bool = lens and not res.day_aim and not res.night_hip and res.night_aim
	print("PISTOLLIGHT lens=%s %s ok=%s" % [lens, res, ok])
	get_tree().quit()


## Testing aid: sway down the sights shrinks with practice, and moves the aim itself.
func debug_sway() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	var g: String = wpn.gun()
	skills.use[g] = 0
	wpn._spec_cache.clear()   # (the hand's rank is held with the gun's figures, 0.45)
	var raw: float = wpn.sway_amp(false)
	var sc: float = wpn.sway_amp(true)
	skills.use[g] = skills.use_need(WSkills.USE_MAX)
	wpn._spec_cache.clear()
	var pro: float = wpn.sway_amp(false)
	wpn.debug_aim = true
	player.yaw = 0.0
	var ys: Array = []
	for i in 6:
		await get_tree().create_timer(0.3).timeout
		ys.append(player.yaw)
	var moved: bool = float(ys.max()) - float(ys.min()) > 0.00005
	print("SWAY gun=%s raw=%.5f pro=%.5f scoped=%.5f less=%s moved=%s" % [g, raw, pro, sc, pro < raw * 0.6, moved])
	get_tree().quit()


## Testing aid: the blade in hand, heavy blows, the guard and stamina.
func debug_blade() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wpn = player.weapon
	wpn.draw_blade()
	await get_tree().create_timer(0.4).timeout
	var e := spawn_at("rusher", player.global_position - player.global_transform.basis.z * 2.0 + Vector3(0, 0.5, 0))
	e._attack_cd = 99.0
	e.hp = 1000.0
	e.set_meta("raid", true)
	await get_tree().create_timer(0.3).timeout
	var hp0: float = e.hp
	var st0: float = player.stamina
	wpn.strike(false)
	await get_tree().create_timer(0.8).timeout
	var light: float = hp0 - e.hp
	var st1: float = player.stamina
	wpn._melee_cool = 0.0
	e.die(false)
	e = spawn_at("rusher", player.global_position - player.global_transform.basis.z * 2.0 + Vector3(0, 0.5, 0))
	e._attack_cd = 99.0
	e.hp = 1000.0
	e.set_meta("raid", true)
	await get_tree().create_timer(0.3).timeout
	hp0 = e.hp
	wpn.strike(true)
	await get_tree().create_timer(0.9).timeout
	var heavy: float = hp0 - e.hp
	print("BLADE out=%s light=%.0f heavy=%.0f stamina %.0f -> %.0f stops=%d time=%.2f" % [wpn.blade_out, light, heavy, st0, st1, Arms.stops, Engine.time_scale])
	# A guarded blow from the front
	player.stamina = 100.0
	player.health = 100.0
	wpn.guarding = true
	var front: Vector3 = player.global_position - player.global_transform.basis.z * 2.0
	damage_player(20.0, front)
	var guarded: float = 100.0 - player.health
	wpn.guarding = false
	player.health = 100.0
	damage_player(20.0, front)
	var open_hit: float = 100.0 - player.health
	print("BLADE guarded=%.1f open=%.1f stamina_after_guard<100=%s" % [guarded, open_hit, player.stamina < 100.0])
	# Spending to empty leaves you winded
	player.stamina = 10.0
	player.spend(20.0)
	var w1: bool = player.winded
	var can: bool = player.spend(5.0)
	print("BLADE winded=%s refused=%s" % [w1, not can])
	wpn.draw_gun(0)
	print("BLADE sheathed=%s" % (not wpn.blade_out))
	get_tree().quit()


## Testing aid: shot at steadily, a gilded form keeps coming, slower; a rusher is pushed back a little.
## Testing aid: the new foes. A gunman fires on you from range; an Unlit Blade's blow is turned by
## a raised guard and it reels; its own guard turns shots from the front; the dead fall and are gone.
func debug_foes() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0   # midday, so that no dawn unmakes the test's foes and sight is at its full
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var g := spawn_at("unlit_gun", player.global_position + f * 16.0 + Vector3(0, 1.0, 0))
	g.set_meta("raid", true)
	var hp0 := player.health
	await get_tree().create_timer(9.0).timeout
	print("FOES gunman shot=%s alive=%s" % [player.health < hp0, g.is_alive()])
	g.die(false)
	var b := spawn_at("unlit_blade", player.global_position + f * 2.0 + Vector3(0, 1.0, 0))
	b.set_meta("raid", true)
	player.weapon.draw_blade()
	player.weapon.guarding = true
	player.stamina = 100.0
	var parried := false
	for i in 6 * 60:
		await get_tree().physics_frame
		player.weapon.guarding = true
		player.weapon.guard_age = 0.0   # raised just now, each time: a perfect guard
		player.stamina = 100.0
		if b._stagger > 0.5:
			parried = true
			break
	player.weapon.guarding = false
	b._guard = true
	b._stagger = 0.0
	b.rotation.y = atan2(-f.x, -f.z)
	var h1: float = b.hp
	LesserSpeeb.harm_kind = "bullet"
	b.hurt(20.0, f)
	LesserSpeeb.harm_kind = ""
	print("FOES parried=%s guarded_harm=%.1f" % [parried, h1 - b.hp])
	b.die(false)
	var n0 := enemies.filter(func(e): return is_instance_valid(e)).size()
	for k in ["hollow", "saltbone", "vigil", "warden", "unlit_brute"]:
		var e := spawn_at(k, player.global_position + f * 8.0 + Vector3(0, 1.5, 0))
		e.set_meta("raid", true)
		await get_tree().create_timer(0.5).timeout
		e.hurt(9999.0, f)
	await get_tree().create_timer(3.0).timeout
	print("FOES dead_gone=%s" % (enemies.filter(func(e): return is_instance_valid(e) and e.is_alive()).size() <= n0))
	get_tree().quit()


## Testing aid: each new foe comes to life with a body you can hit; fire burns, tar slows, the deacon drinks.
func debug_newfoes() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var made := 0
	var hit := 0
	for k in ["unlit_mark", "unlit_flame", "deacon", "drowned", "colossus", "wisp", "knight", "saltrifle"]:
		var e := spawn_at(k, player.global_position + f * 10.0 + Vector3(0, 1.5, 0))
		e.set_meta("raid", true)
		await get_tree().create_timer(0.4).timeout
		if e.is_alive() and e.find_children("*", "CollisionShape3D", true, false).size() > 0:
			made += 1
		var h0: float = e.hp
		LesserSpeeb.harm_pierce = 3.0
		e.hurt(10.0, f)
		LesserSpeeb.harm_pierce = 1.0
		if e.hp < h0:
			hit += 1
		if k == "unlit_flame":
			e._afflict(player)
		elif k == "drowned":
			e._afflict(player)
		elif k == "deacon":
			e.hp = 50.0
			e._afflict(player)
			print("NEWFOES drank=%s" % (e.hp > 50.0))
		e.die(false)
	var burning := _burn > 0.0
	var slowed := _slow > 0.0
	afflict("slow", 3.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var slow_speed := player.walk_speed < 3.0
	var h1 := player.health
	await get_tree().create_timer(1.0).timeout
	print("NEWFOES made=%d hit=%d burning=%s slowed=%s hurts=%s slow_speed=%s" % [made, hit, burning, slowed, player.health < h1, slow_speed])
	get_tree().quit()


## Testing aid: a clearing quest at a ruin keeps sending forms until the count is made, by day.
func debug_questfoes() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var q := quests._story_offer("caravans")
	q.state = "active"
	quests.quests[q.id] = q
	var c: Vector3 = quests.target_of(q)
	player.place(c + Vector3(0, 2.0, 20.0), 0.0)
	var killed := 0
	for i in 60:
		await get_tree().create_timer(1.0).timeout
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(c) < 70.0:
				e.hurt(99999.0, Vector3.FORWARD)
				killed += 1
		if q.stage > 0:
			break
	print("QUESTFOES cleared=%s killed=%d" % [int(q.stage) > 0, killed])
	get_tree().quit()


## Testing aid: a quest's find shows over its crate, two quests can share one, and a reload takes the marks away.
func debug_questmarks() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var cid: String = crates.keys()[0]
	var mk := func(qid: String) -> Dictionary:
		var q := {"id": qid, "title": "T", "state": "active", "stage": 0, "have": 0,
			"steps": [{"t": "recover", "crate": cid, "item": "keepsake", "text": "x"}, {"t": "reach", "text": "y"}]}
		quests.quests[qid] = q
		quests._place_things(qid)
		return q
	var a: Dictionary = mk.call("qa")
	var b: Dictionary = mk.call("qb")
	var shown: bool = crates[cid].has("mark")
	a.stage = 1
	quests._place_things("qa")
	var kept: bool = crates[cid].has("mark")
	b.stage = 1
	quests._place_things("qb")
	var gone: bool = not crates[cid].has("mark")
	mk.call("qc")
	quests.from_data(quests.to_data().duplicate(true).merged({"quests": {}}, true))
	var reload: bool = not crates[cid].has("mark") and quests.marks.is_empty()
	print("QUESTMARKS shown=%s kept=%s gone=%s reload=%s" % [shown, kept, gone, reload])
	get_tree().quit()


## Testing aid: the end of the road. The main road done opens Lena's crossing; the stair, the boat, the
## hall's answer and the page; the writer's ending is barred until the six leaves are read.
func debug_ending() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var sealed := 0
	for id in crates:
		if crates[id].sealed:
			sealed += 1
	quests.quests.main.stage = quests.quests.main.steps.size()
	quests.quests.main.state = "done"
	quests._finish(quests.quests.main)
	quests.refresh_offers()
	var k := quests._find_offer("gallowmere", "story_ferryway")
	var offered := k >= 0
	if offered:
		quests.rq_accept(Net.me(), "gallowmere", quests.offers.gallowmere[k].id)
	var q: Dictionary = quests.quests.get("story_ferryway", {})
	var barred := not hall.open()
	for o in quests.talk_options("ash_lena"):
		o[1].call()
	await get_tree().create_timer(0.3).timeout
	player.place(hall.stair_top + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.6).timeout
	quests.on_event("move", {"pos": player.global_position})
	await get_tree().create_timer(0.3).timeout
	var at_stair := int(q.stage) == 2
	hall.go_down()
	await get_tree().create_timer(0.8).timeout
	var down := hall.inside(player.global_position) and player.global_position.y > WHall.DEPTH - 1.0
	hall.cross(true)
	await get_tree().create_timer(0.8).timeout
	quests.on_event("move", {"pos": player.global_position})
	await get_tree().create_timer(0.3).timeout
	var crossed := int(q.stage) == 3
	var dark := sun.light_energy == 0.0
	var killed := 0
	for i in 90:
		await get_tree().create_timer(1.0).timeout
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.is_alive() and hall.inside(e.global_position):
				e.hurt(999999.0, Vector3.FORWARD)
				killed += 1
		if int(q.stage) >= 4:
			break
	var held := int(q.stage) == 4
	player.place(hall.page_pos + Vector3(0, 0.6, -2.0), 0.0)
	hall.touch_page()
	await get_tree().create_timer(0.3).timeout
	var leaf7 := flags.has("page_7")
	_rq_ending(Net.me(), "writer")
	var barred_writer := not flags.has("ending")
	ui.close_all()
	_rq_ending(Net.me(), "keeper")
	await get_tree().create_timer(0.5).timeout
	print("ENDING sealed=%d offered=%s barred=%s stair=%s down=%s crossed=%s dark=%s held=%s killed=%d leaf7=%s nowriter=%s ending=%s done=%s" % [sealed, offered, barred, at_stair, down, crossed, dark, held, killed, leaf7, barred_writer, flags.get("ending", ""), flags.has("done_ferryway")])
	hall.go_up()
	await get_tree().create_timer(0.5).timeout
	var tally := [end_tally({2: "writer", 3: "writer", 1: "keeper"}, 1), end_tally({2: "writer", 1: "keeper"}, 1), end_tally({2: "unlit", 3: "pilgrim"}, 3)]
	print("ENDING up=%s vote=%s" % [not hall.inside(player.global_position), ",".join(tally)])
	get_tree().quit()


## Testing aid: a far shot takes time to land, and still lands, and a moving foe would have walked on.
func debug_slug() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	player.place(spawn_pos, spawn_yaw)   # earlier checks in the same world leave the pilgrim anywhere, maybe behind trees
	await get_tree().physics_frame
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var at: Vector3 = player.global_position + f * 120.0
	# High in the air, the form and the shot both, so no dune, tree or rock of this world stands between
	# (a world with something tall about 40 m short of the form failed this check now and then)
	at.y = terrain.height_at(at.x, at.z) + 60.0
	var e := spawn_at("hollow", at)
	e.set_meta("raid", true)
	e.hp = 5000.0
	e.set_physics_process(false)
	await get_tree().create_timer(1.0).timeout
	var o: Vector3 = e.global_position + Vector3(0, 0.8, 0) - f * 90.0 + Vector3(0, 4.0, 0)
	var aim: Vector3 = (e.global_position + Vector3(0, 0.8, 0) - o).normalized()
	var b := Arms.Slug.new()
	b.arms = player.weapon
	b.gun_id = "pistol"
	b.origin = o
	b.dir = aim
	b.speed = 280.0
	b.left = 200.0
	b.dmg = 20.0
	b.shooter = player
	add_child(b)
	b.global_position = o + aim * Arms.NEAR
	var h0: float = e.hp
	await get_tree().physics_frame
	await get_tree().physics_frame
	var early: bool = e.hp < h0
	# Counted in physics steps: 65 m at 280 m/s is about fourteen of them
	var steps := 0
	while e.hp >= h0 and steps < 120:
		await get_tree().physics_frame
		steps += 1
	print("SLUG early=%s landed=%s flight_ms=%s" % [early, e.hp < h0, steps >= 8])
	get_tree().quit()


## Test: rounds fly as the real ones do (Calibres): their speed from the barrel, their drop and slowing in the
## air against the solver's figures, a glance off stone at a shallow angle and none at a steep one, and a rifle
## round through one foe and into the one behind it, while a pistol round does not get through a breaker.
func debug_ballistics() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	player.place(spawn_pos, spawn_yaw)
	await get_tree().physics_frame
	var out := []
	var mg := Calibres.speed("machine_gun")
	var sawn := Calibres.speed("machine_gun", ["sawn_barrel"])
	var can := Calibres.speed("machine_gun", ["suppressor"])
	out.append("speed=%d sawn=%d can=%d" % [int(mg), int(sawn), int(can)])
	var f300: Array = Calibres.flight("sniper", Calibres.speed("sniper"), 300.0)
	var f9: Array = Calibres.flight("pistol", Calibres.speed("pistol"), 100.0)
	out.append("drop300=%.2f v300=%d drop9=%.2f" % [float(f300[0]), int(f300[2]), float(f9[0])])
	# A live round fired level high in the air: where it is after a quarter of a second, against the solver
	var b := Arms.Slug.new()
	b.gun_id = "sniper"
	b.dir = Vector3(1, 0, 0)
	b.speed = Calibres.speed("sniper")
	b.grav = Arms.GRAVITY
	b.left = 10000.0
	b._carried = true
	var start: Vector3 = player.global_position + Vector3(0, 400, 0)
	b.origin = start
	add_child(b)
	b.global_position = start
	var ticks := Engine.physics_ticks_per_second / 4
	for i in ticks:
		await get_tree().physics_frame
	var flown: float = b.global_position.x - start.x
	var fell: float = start.y - b.global_position.y
	var want: Array = Calibres.flight("sniper", Calibres.speed("sniper"), flown)
	b.queue_free()
	out.append("live=%s" % [absf(fell - float(want[0])) < 0.02 + 0.1 * float(want[0]) and absf(float(want[1]) - 0.25) < 0.03])
	var shallow := Calibres.glance("stone", Vector3(1, -0.05, 0).normalized(), Vector3.UP, 800.0, 0.0)
	var steep := Calibres.glance("stone", Vector3(1, -0.6, 0).normalized(), Vector3.UP, 800.0, 0.0)
	out.append("glance=%s steep=%s up=%s" % [shallow != Vector3.ZERO, steep == Vector3.ZERO, shallow.y > 0.0 and shallow.y < 0.05])
	# Two foes in a line, high in the air: a rifle round through the first and into the second
	var fw := -player.global_transform.basis.z
	fw.y = 0.0
	fw = fw.normalized()
	var base: Vector3 = player.global_position + fw * 30.0 + Vector3(0, 60, 0)
	var foes := []
	for k in 2:
		var e := spawn_at("hollow", base + fw * (2.5 * k))
		e.set_meta("raid", true)
		e.hp = 5000.0
		e.set_physics_process(false)
		foes.append(e)
	var brute := spawn_at("unlit_brute", base + fw * 12.0 + Vector3(0, 30, 0))
	brute.set_meta("raid", true)
	brute.hp = 50000.0
	brute.set_physics_process(false)
	await get_tree().create_timer(1.0).timeout
	var o: Vector3 = (foes[0] as Node3D).global_position + Vector3(0, 0.8, 0) - fw * 40.0
	var through0: int = Arms.passed_through
	var sprays0: int = LesserSpeeb.exit_sprays
	var h := [foes[0].hp, foes[1].hp]
	_shoot_test("sniper", o, fw)
	for i in 30:
		await get_tree().physics_frame
	out.append("first=%s second=%s through=%d spray=%s" % [foes[0].hp < h[0], foes[1].hp < h[1], Arms.passed_through - through0, LesserSpeeb.exit_sprays > sprays0])
	# Harm follows the energy left (a 9 mm keeps about four fifths of it at 50 m); the quarter more health is met by
	# gunfire alone: a blade's blow is a quarter harder, a round's is as it was
	var p50: Array = Calibres.flight("pistol", Calibres.speed("pistol"), 50.0)
	out.append("e50=%.2f" % Calibres.energy_k("pistol", float(p50[2])))
	var hb0: float = foes[1].hp
	LesserSpeeb.harm_kind = "blade"
	foes[1].hurt(10.0, fw)
	var by_blade: float = hb0 - foes[1].hp
	LesserSpeeb.harm_kind = "bullet"
	hb0 = foes[1].hp
	foes[1].hurt(10.0, fw)
	var by_round: float = hb0 - foes[1].hp
	LesserSpeeb.harm_kind = ""
	out.append("blade=%.1f round=%.1f" % [by_blade, by_round])
	# A pistol round strikes the breaker; a buckshot pellet (about 0.4 m of flesh) stays in its trunk
	var bo: Vector3 = brute.global_position + Vector3(0, 1.0, 0) - fw * 40.0
	var hb: float = brute.hp
	_shoot_test("pistol", bo, fw)
	for i in 30:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(bo, bo + fw * 60.0, 2 | SculptForm.HIT_LAYER)
	var rh := space.intersect_ray(rq)
	var struck = SculptForm.foe_of(rh.collider) if not rh.is_empty() else null
	var thick: float = float(Arms.through_body(space, rh.position, fw, 5.0, struck).get("thick", -1.0)) if not rh.is_empty() else -1.0
	var pellet: bool = not rh.is_empty() and Arms.through_body(space, rh.position, fw, Calibres.flesh_m("shotgun", Calibres.speed("shotgun")), struck).is_empty()
	out.append("brute_hit=%s pellet_kept=%s trunk=%.2f" % [brute.hp < hb, pellet, thick])
	print("BALLISTICS " + " ".join(out))
	get_tree().quit()


## A round of this gun fired from `o` along `d`, as a shot past the near reach is (no head start counted).
func _shoot_test(g: String, o: Vector3, d: Vector3) -> void:
	var b := Arms.Slug.new()
	b.arms = player.weapon
	b.gun_id = g
	b.origin = o
	b.dir = d
	b.speed = Calibres.speed(g)
	b.vel = d * b.speed
	b.grav = Arms.GRAVITY
	b.left = 200.0
	b.dmg = 20.0
	b.flesh = Calibres.flesh_m(g, b.speed)
	b.shooter = player
	b._carried = true
	add_child(b)
	b.global_position = o


## Testing aid: the pack screen fits, whatever is chosen and however big the pack, so its tabs stay in reach.
func debug_packfit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in ["wood", "scrap", "cloth", "stone", "meat", "shells", "bandage", "coin", "herb", "bone", "roast", "stew", "veil", "bed", "tea", "pie"]:
		inv.add(it, 3)
	var worst := 0.0
	var top := 1e9
	var vp := get_viewport().get_visible_rect().size
	for grow in [0, 12, 24]:
		inv.grow(inv.general_size() + grow)
		for i in inv.slots.size():
			ui.close_all()
			ui._sel = i
			ui.open_inventory("pack")
			await get_tree().process_frame
			await get_tree().process_frame
			var r: Rect2 = ui._frame.get_global_rect()
			worst = maxf(worst, r.size.y)
			top = minf(top, r.position.y)
	print("PACKFIT fits=%s" % (worst <= 701.0))
	get_tree().quit()


## Testing aid: a picked-clean node far off comes back a share at a time; one beside you does not.
func debug_regrow() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 10.0   # well clear of dawn, which clears foes and refills the land
	var nd0: Dictionary = nodes[0]
	var np0: Vector3 = nd0.pos if nd0.pos is Vector3 else Vector3(nd0.pos.x, 0, nd0.pos.y)
	player.place(np0 + Vector3(5, 1.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var near_id := 0
	var far_id := -1
	for nd in nodes:
		var np: Vector3 = nd.pos if nd.pos is Vector3 else Vector3(nd.pos.x, 0, nd.pos.y)
		if Vector2(np.x, np.z).distance_to(Vector2(np0.x, np0.z)) > 200.0:
			far_id = nd.id
			break
	_w_node(far_id, 0, day + 5)
	_w_node(near_id, 0, day + 5)
	for i in 200:
		_regrow_t = 0.0
		_regrow_tick(0.0)
		await get_tree().process_frame
	print("REGROW far=%s near_kept=%s seen=%s" % [int(nodes[far_id].charges) > 0, int(nodes[near_id].charges) == 0, nodes[far_id].node.visible])
	get_tree().quit()


## Testing aid: the forms do not grow with the arms they face, only with the land.
func debug_power() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var e0 := spawn_at("rusher", player.global_position + Vector3(0, 1.5, -20))
	var h0: float = e0.max_hp
	e0.die(false)
	Game.warms["tier"] = {"shotgun": 3}
	var e1 := spawn_at("rusher", player.global_position + Vector3(0, 1.5, -20))
	var h1: float = e1.max_hp
	e1.die(false)
	Game.warms["tier"] = {}
	print("POWER flat=%s tiers=[%s]" % [is_equal_approx(h0, h1), ", ".join(TIER_HP.map(func(x): return str(x).trim_suffix(".0")))])
	get_tree().quit()


func debug_wear() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room()
	# Whatever earlier runs left: one veil in the pack, nothing at the neck
	arms.wear.erase("neck")
	inv.take("veil", inv.count("veil"))
	inv.add("veil", 1)
	var before := warded("dunes")
	ui.open_inventory("wear")
	ui._wear("veil")
	var on := warded("dunes") and inv.count("veil") == 0 and str(arms.wear.get("neck", "")) == "veil"
	ui._unwear("neck")
	var off := not warded("dunes") and inv.count("veil") == 1
	var moved := str(WArms.clean({"wear": {"head": "gas_mask"}}).wear.get("face", "")) == "gas_mask"
	ui.close_all()
	var told := WUI.made_from("A veil.", {"cloth": 2}) == "A veil. Made from 2 %s." % Items.iname("cloth")
	print("WEAR before=%s on=%s off=%s moved=%s told=%s" % [before, on, off, moved, told])
	get_tree().quit()


## Testing aid: holding Hasten out in the waste runs faster than walking, and spends breath.
func debug_sprint() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	ui.close_all()   # an earlier check may have left a screen open, which holds the pilgrim still
	player.stamina = 100.0
	rest = 100.0
	food = 100.0
	clock = 12.0
	await get_tree().create_timer(1.0).timeout
	Input.action_press("move_forward")
	await get_tree().create_timer(1.5).timeout
	var walk: float = player.cur_speed
	Input.action_press("run")
	await get_tree().create_timer(1.5).timeout
	var run: float = player.cur_speed
	var st: float = player.stamina
	Input.action_release("run")
	Input.action_release("move_forward")
	print("SPRINT faster=%s spends=%s" % [run > walk * 1.5, st < 100.0])
	get_tree().quit()


## Testing aid: crouching lowers the eye and shortens the body, a low roof keeps you down, foes see you from
## less far and not over a low wall, the aim steadies, and a friend's crouch shows with their feet on the ground.
func debug_crouch() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	ui.close_all()
	night = false
	clock = 12.0
	Game.toggles["soft"] = false
	# A floor of its own high over the land, so nothing else is in the way
	var at := player.global_position + Vector3(0, 300, 0)
	var floor_b := _debug_slab(at + Vector3(0, -0.25, 0), Vector3(80, 0.5, 80))
	player.place(at + Vector3(0, 0.05, 0), 0.0)
	await get_tree().create_timer(0.6).timeout
	var eye0: float = player.head.position.y
	var tall0: float = player._cap.height
	Input.action_press("soft")
	await get_tree().create_timer(0.5).timeout
	var eye1: float = player.head.position.y
	var tall1: float = player._cap.height
	# A low roof just over a crouched head: let go, and you stay down; take it away, and you stand
	var roof := _debug_slab(player.global_position + Vector3(0, 1.45, 0), Vector3(3, 0.2, 3))
	Input.action_release("soft")
	await get_tree().create_timer(0.5).timeout
	var kept: bool = player.crouched and player.head.position.y < eye0 - 0.4
	roof.free()
	await get_tree().create_timer(0.5).timeout
	var stood: bool = not player.crouched and absf(player.head.position.y - eye0) < 0.05
	# A form 25 m off, looking at you: it sees you standing, not crouched
	var e := spawn_at("rusher", player.global_position + Vector3(0, 0.3, -25))
	e.set_physics_process(false)
	e.set_process(false)
	await get_tree().create_timer(0.2).timeout
	e.global_position = player.global_position + Vector3(0, 0, -25)
	e.rotation.y = 0.0   # facing +Z, toward you
	var far_up: bool = e.sees(player)
	Input.action_press("soft")
	await get_tree().create_timer(0.5).timeout
	var far_down: bool = e.sees(player)
	# Nearer, behind a wall a metre high: over it standing, hidden by it crouched
	e.global_position = player.global_position + Vector3(0, 0, -10)
	var wall := _debug_slab(player.global_position + Vector3(0, 0.5, -1.2), Vector3(3, 1.0, 0.3))
	await get_tree().create_timer(0.1).timeout
	var wall_down: bool = e.sees(player)
	var sw_down: float = player.weapon.sway_amp(true) if player.weapon else 0.0
	Input.action_release("soft")
	await get_tree().create_timer(0.5).timeout
	var wall_up: bool = e.sees(player)
	var sw_up: float = player.weapon.sway_amp(true) if player.weapon else 0.0
	wall.free()
	e.die(false)
	# A friend crouching, as their pose says: lowered, with both feet on the ground
	var c := Companion.new().setup(1)
	add_child(c)
	var cat := player.global_position + Vector3(2, 0, -3)
	c.pose([cat, PI, 0.0, false, 1.0, "shotgun", true, false, "shotgun", [], "", false, true])
	await get_tree().create_timer(0.6).timeout
	var low: float = c.crouch_drop
	var feet := []
	for a in c._fig._ankles:
		feet.append(snappedf((a as Node3D).global_position.y - cat.y, 0.01))
	# Walking crouched, the foot on the ground stays put while the body goes on
	var slips := 0.0
	var planted := 0
	var trod0: float = c._fig.trod
	var was: Array = []
	for i in 40:
		cat += Vector3(0, 0, 1.3 / 30.0)
		c.pose([cat, PI, 0.0, false, 1.0, "shotgun", true, false, "shotgun", [], "", false, true])
		await get_tree().process_frame
		await get_tree().process_frame
		var now: Array = c._fig._ankles.map(func(a): return (a as Node3D).global_position)
		for k in was.size():
			if i >= 3 and now[k].y - cat.y < 0.1005 and was[k].y - cat.y < 0.1005:   # the first steps out of a stand settle the feet
				slips = maxf(slips, Vector2(now[k].x - was[k].x, now[k].z - was[k].z).length())
				planted += 1
		was = now
	floor_b.free()
	print("CROUCH eye=%.2f>%.2f tall=%.2f>%.2f kept=%s stood=%s far=%s>%s wall=%s>%s steadier=%s friend=%.2f feet=%s" % [eye0, eye1, tall0, tall1,
		kept, stood, far_up, far_down, wall_up, wall_down, sw_down < sw_up * 0.8, low, feet])
	print("CROUCH walked=%.2f planted=%d slip=%.3f" % [c._fig.trod - trod0, planted, slips])
	c.queue_free()
	get_tree().quit()


## Testing aid: two long guns, a side arm and a blade are carried; what is carried changes only at camp,
## in a town or at a workbench; the bar's keys take up each gun; the second long gun is saved.
func debug_carry() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	for g in ["machine_gun", "sniper", "revolver"]:
		if not g in arms.owned:
			arms.owned.append(g)
	var l: Dictionary = lairs[0]
	player.place(gpos(Vector2(l.pos.x, l.pos.z)) + Vector3(0, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var road: bool = not ui.can_rearm()
	player.place(gpos(WPlaces.spos("cinderwick")) + Vector3(0, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var town: bool = ui.can_rearm()
	ui._carry("sniper", "primary2")
	var wp: Arms = player.weapon
	var three: bool = wp.guns == ["shotgun", "sniper", "pistol"]
	var keys := []
	for i in 3:
		var ev := InputEventAction.new()
		ev.action = "slot_%d" % (i + 1)
		ev.pressed = true
		player.relics._unhandled_input(ev)
		wp._switch = 0.0
		keys.append(wp.gun())
	ui._carry("machine_gun", "primary")
	var traded: bool = arms.primary == "machine_gun" and arms.primary2 == "sniper"
	var kept: bool = WArms.clean(arms.duplicate(true)).primary2 == "sniper"
	WArms.put_away(arms, "sniper")
	rearm()
	print("CARRY road=%s town=%s three=%s keys=%s traded=%s kept=%s down=%d" % [road, town, three, ",".join(keys), traded, kept, wp.guns.size()])
	get_tree().quit()


## Testing aid: every tab of the pack fits its frame, whatever is chosen.
func debug_tabsfit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in ["wood", "scrap", "cloth", "stone", "herb", "bone", "hide", "salt", "red_iron", "heartwood"]:
		inv.add(it, 30)
	ui.debug_bench = true
	var worst := {}
	for tab in ["craft", "arms", "wear", "build"]:
		for i in 40:
			ui.close_all()
			ui._rsel = i
			ui.open_inventory(tab)
			await get_tree().process_frame
			await get_tree().process_frame
			var hgt: float = ui._frame.get_global_rect().size.y
			if hgt > float(worst.get(tab, 0.0)):
				worst[tab] = hgt
				if hgt > 701.0:
					print("TALL %s rail=%d sub=%s" % [tab, i, ui._body.get_children().map(func(c): return [c.get_class(), c.get_combined_minimum_size().y])])
	for tab in worst:   # whole pixels, written the same by every engine (4.4 and after write 700.0 for 700)
		worst[tab] = roundi(float(worst[tab]))
	print("TABSFIT %s" % [worst])
	get_tree().quit()


## Testing aid: from every tab of the pack, a click on each other tab goes there.
func debug_tabclick() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in ["wood", "scrap", "cloth", "stone", "herb", "bone", "hide", "salt"]:
		inv.add(it, 30)
	ui.debug_bench = true
	var names := {"pack": "Carried", "wear": "Wear", "craft": "Make", "arms": "Arms", "build": "Build"}
	var bad: Array = []
	for from in names:
		for to in names:
			if to == from:
				continue
			ui.close_all()
			ui.open_inventory(from)
			for i in 3:
				await get_tree().process_frame
			var btn: Button = null
			for b in ui._body.get_child(0).get_children():
				if b is Button and (b as Button).text == names[to]:
					btn = b
			if btn == null:
				bad.append("%s>%s nobutton" % [from, to])
				continue
			var at: Vector2 = get_viewport().get_final_transform() * btn.get_global_rect().get_center()
			var mv := InputEventMouseMotion.new()
			mv.position = at
			mv.global_position = at
			Input.parse_input_event(mv)
			await get_tree().process_frame
			await get_tree().process_frame
			var hov = get_viewport().gui_get_hovered_control()
			for pressed in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = pressed
				ev.position = at
				ev.global_position = at
				Input.parse_input_event(ev)
				await get_tree().process_frame
			await get_tree().process_frame
			if ui._tab != to:
				bad.append("%s>%s" % [from, to])
	print("TABCLICK bad=%s" % [bad])
	get_tree().quit()


## Testing aid: plate on both sides. A body shot on a Breaker is mostly soaked, a head shot and a
## piercing round are not, the plate breaks in the end; the survivor's own plate wears and is mended.
func debug_armour() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var e := spawn_at("unlit_brute", player.global_position + Vector3(0, 1.0, -8))
	e.set_meta("raid", true)
	e.hp = 5000.0
	var p0: float = e.plate
	LesserSpeeb.harm_kind = "bullet"
	var h := e.hp
	e.hurt(40.0, Vector3(0, 0, -1))
	var body := h - e.hp
	h = e.hp
	LesserSpeeb.harm_head = true
	e.hurt(40.0, Vector3(0, 0, -1))
	LesserSpeeb.harm_head = false
	var head := h - e.hp
	h = e.hp
	LesserSpeeb.harm_pierce = 2.0
	e.hurt(40.0, Vector3(0, 0, -1))
	LesserSpeeb.harm_pierce = 1.0
	var pierce := h - e.hp
	for i in 20:
		e.hurt(40.0, Vector3(0, 0, -1))
	LesserSpeeb.harm_kind = ""
	print("ARMOUR foe plate=%d body=%.0f head=%.0f pierce=%.0f broken=%s" % [int(p0), body, head, pierce, e.plate <= 0.0])
	e.die(false)
	# The survivor's own
	arms.wear["body"] = "scrap_plate"
	player.max_health = 1000.0
	player.health = 1000.0
	var hp0 := player.health
	for i in 12:
		damage_player(30.0, player.global_position + Vector3(0, 0, -3))
		player.dodge_t = 0.0
	var left := WArms.plate_left(arms, "body")
	var cost := WArms.mend_cost(arms, "body")
	WArms.mend(arms, "body")
	var back := WArms.clean(JSON.parse_string(JSON.stringify(arms)))
	arms.plate = {"scrap_plate": 7.0}
	var kept := WArms.clean(JSON.parse_string(JSON.stringify(arms)))
	print("ARMOUR worn left=%d took=%d mend=%s whole=%d kept=%d" % [int(left), int(hp0 - player.health), cost, int(WArms.plate_left(back, "body")), int(WArms.plate_left(kept, "body"))])
	get_tree().quit()


## Testing aid: foes of the waste keep calm until they see or hear you. A suppressed shot is not heard
## from afar; a bare one is. One that sees you calls its band. A badly hurt Unlit runs, then returns.
func debug_minds() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0   # midday, so that no dawn unmakes the test's foes and sight is at its full
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var at := player.global_position - f * 60.0 + Vector3(0, 1.0, 0)
	var a := spawn_at("unlit_gun", at)
	a.rotation.y = atan2(-f.x, -f.z)   # looking away
	var b := spawn_at("unlit_blade", at + player.global_transform.basis.x * 3.0)
	b.rotation.y = a.rotation.y
	await get_tree().create_timer(1.0).timeout
	var calm: String = a.mind
	noise(player.global_position, 20.0)
	await get_tree().create_timer(0.5).timeout
	var after_quiet: String = a.mind
	noise(player.global_position, 110.0)
	await get_tree().create_timer(0.5).timeout
	var after_loud: String = a.mind
	var band: String = b.mind
	a.die(false)
	b.die(false)
	# Somewhere about the pilgrim out of any town's or camp's bounds (where foes are unmade)
	var spot := player.global_position + f * 20.0
	var found := false
	for rr in [20.0, 30.0, 40.0]:
		for i in 16:
			var a2 := i * TAU / 16.0
			var q: Vector3 = player.global_position + Vector3(cos(a2), 0, sin(a2)) * rr
			if not found and settlement_at(q, TOWN_SAFE + 4.0) == "" and base_at(q, 6.0) < 0 and absf(gpos(Vector2(q.x, q.z)).y - player.global_position.y) < 3.0:
				spot = q
				found = true
	var c := spawn_at("unlit_gun", Vector3(spot.x, gpos(Vector2(spot.x, spot.z)).y + 1.0, spot.z))
	var back_to := player.global_position - c.global_position
	c.rotation.y = atan2(back_to.x, back_to.z)   # facing the pilgrim
	c.max_hp = 3000.0   # so that a town's watch, if one is near, cannot end it before the test does
	c.hp = 3000.0
	await get_tree().create_timer(1.5).timeout
	var saw: String = c.mind
	c.hp = c.max_hp * 0.25
	for i in 4:
		await get_tree().physics_frame
	var ran: String = c.mind
	c._flee_t = minf(c._flee_t, 0.2)   # a short run, so the test stays clear of any town's bounds
	var back := ""
	for i in 30:
		await get_tree().create_timer(0.25).timeout
		if not is_instance_valid(c):
			back = "gone"
			break
		back = c.mind
		if back == "hunt":
			break
	print("MINDS calm=%s quiet=%s loud=%s band=%s saw=%s hurt=%s back=%s" % [calm, after_quiet, after_loud, band, saw, ran, back])
	get_tree().quit()


## Testing aid: a sniper from an old save keeps its glass as a fitted scope; a new one has iron sights.
func debug_glass() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var old := WArms.clean({"owned": ["shotgun", "pistol", "sniper"], "primary": "sniper"})
	var fresh := WArms.clean(null)
	fresh.owned.append("sniper")
	var again := WArms.clean(JSON.parse_string(JSON.stringify(fresh)))
	print("GLASS old=%s new=%s" % ["scope" in old.mounts.get("sniper", []), "scope" in again.mounts.get("sniper", [])])
	get_tree().quit()


## Testing aid: a stray is won over with three meals, carries you faster, sprints on its breath,
## shares the harm, gets down, and comes back from a save.
func debug_quickheal() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(6)
	for id in Items.DB:
		if str(Items.DB[id].get("kind", "")) == "medicine":
			inv.take(id, inv.count(id))
	inv.add("bandage", 2)
	inv.add("salve", 1)
	inv.add("elixir", 1)
	player.health = 10.0
	quick_heal()
	var first := inv.count("salve") == 0 and inv.count("elixir") == 1
	_burn = 3.0
	player.health = 10.0
	quick_heal()
	var cure := inv.count("elixir") == 0 and _burn == 0.0
	player.health = 10.0
	quick_heal()
	var last := inv.count("bandage") == 1
	player.health = player.max_health
	quick_heal()
	var kept := inv.count("bandage") == 1
	print("QUICKHEAL first=%s cure=%s last=%s kept=%s key=%s" % [first, cure, last, kept, Game.key_text("quick_heal")])
	# One key for each action, and the controller's wheel reaches what has no button
	var shared_keys := 0
	for c in Game.CONTROLS:
		for d in Game.CONTROLS:
			if c[0] < d[0] and c[0] != "pause" and Game.keys_of(c[0]).any(func(k): return k in Game.keys_of(d[0])):
				shared_keys += 1
	var wheel: bool = InputMap.has_action("pad_wheel") and PadWheel.pick(Vector2(0, -1)) == 0 and PadWheel.pick(Vector2.UP.rotated(TAU * 3 / PadWheel.ENTRIES.size())) == 3 and hud.root.find_children("*", "PadWheel", true, false).size() == 1
	print("WHEEL shared_keys=%d wheel=%s" % [shared_keys, wheel])
	get_tree().quit()


func debug_cat() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	inv.add("raw_meat", 3)
	var c := WCat.new().setup(self, "floofspeeb", true)
	add_child(c)
	c.global_position = gpos(Vector2(player.global_position.x + 3.0, player.global_position.z))
	for i in 3:
		cat_used(c)
	var tamed := cat == c and not c.wild
	cat_used(c)
	var riding: bool = player.mount == c
	var walk: float = c.pace(false, 0.016)
	var sprint: float = c.pace(true, 0.016)
	var b0 := c.breath
	for i in 60:
		c.pace(true, 0.1)
	var spent := c.breath < b0
	# Sprinting slowly (a heavy gun, the tar) must still spend breath, not refill it
	var b1 := c.breath
	for i in 10:
		c.pace(true, 0.1)
		c._process(0.1)
	var drains := c.breath < b1
	# A foe running at the cat is stopped by its body
	c.global_position = player.global_position
	var ax := c.global_basis.z.normalized()
	var e := spawn_at("rusher", player.global_position + ax * 4.0 + Vector3(0, 0.5, 0))
	e.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in 40:
		e.velocity = -ax * 6.0
		e.move_and_slide()
		await get_tree().physics_frame
	var blocked: bool = (e.global_position - player.global_position).dot(ax) > 1.0
	e.queue_free()
	player.max_health = 1000.0
	player.health = 1000.0
	var h0 := player.health
	var c0 := c.hp
	damage_player(40.0, player.global_position + Vector3(0, 0, -3))
	var shared := c.hp < c0 and h0 - player.health < 40.0
	await get_tree().create_timer(0.3).timeout
	var followed := c.global_position.distance_to(player.global_position) < 0.5
	dismount()
	var off: bool = player.mount == null and not c.ridden
	# Stood behind it and to the side: it looks round only as far as a neck goes, and the right way
	c.rotation.y = 0.0
	player.global_position = c.global_position + Vector3(-2.5, 0, -2.0)
	await get_tree().create_timer(2.5).timeout
	var hy: float = c._head.rotation.y
	var neck := absf(hy) <= 1.11 and hy < -0.5
	var saved := c.to_data()
	saved.name = "Biscuit"
	c.queue_free()
	cat = null
	_cat_saved = saved
	await get_tree().create_timer(0.5).timeout
	print("CAT drains=%s blocked=%s tamed=%s riding=%s faster=%s sprint=%s spent=%s shared=%s followed=%s off=%s back=%s" % [drains, blocked, tamed, riding, walk > player.walk_speed, sprint > walk * 1.5, spent, shared, followed, off, cat != null and cat.cat_name == "Biscuit"])
	print("CAT neck=%s head=%.2f" % [neck, hy])
	get_tree().quit()


## Testing aid: a struck form bleeds, and does not when blood is turned off.
func debug_blood() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var e := spawn_at("rusher", player.global_position + Vector3(0, 0.5, -4))
	e.hp = 1000.0
	e.set_meta("raid", true)
	Game.blood = true
	var b0 := LesserSpeeb.blood_shown
	e.hurt(20.0, Vector3(0, 0, -1))
	var on := LesserSpeeb.blood_shown - b0
	Game.blood = false
	e.hurt(20.0, Vector3(0, 0, -1))
	var off := LesserSpeeb.blood_shown - b0 - on
	Game.blood = true
	print("BLOOD on=%d off=%d" % [on, off])
	get_tree().quit()


func debug_knock() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 10.0   # well clear of dawn, which clears foes and refills the land
	for k in ["idol", "rusher"]:
		var fwd: Vector3 = -player.global_transform.basis.z
		var at := player.global_position + fwd * 12.0
		at.y = terrain.height_at(at.x, at.z) + 0.5
		var e := spawn_at(k, at)
		e.set_meta("raid", true)
		e.hp = 5000.0
		e._attack_cd = 99.0
		await get_tree().create_timer(0.5).timeout
		var d0: float = e.global_position.distance_to(player.global_position)
		var far := 0.0
		for i in 12:
			LesserSpeeb.harm_kind = "bullet"
			e.hurt(24.0, fwd)
			LesserSpeeb.harm_kind = ""
			await get_tree().create_timer(0.16).timeout
			far = maxf(far, e.global_position.distance_to(player.global_position))
		var d1: float = e.global_position.distance_to(player.global_position)
		print("KNOCK %s start=%.1f furthest=%.1f end=%.1f player=%s foe=%s" % [k, d0, far, d1, player.global_position, e.global_position])
		e.die(false)
	get_tree().quit()


## Testing aid: parts change a gun, grades add traits, and saved arms come back the same.
func debug_parts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var base: Dictionary = Arms.spec_of("shotgun")
	arms.parts["shotgun"] = ["long_barrel", "padded_stock", "heavy_receiver"]
	arms.mounts["shotgun"] = ["long_barrel", "padded_stock", "heavy_receiver"]
	arms.grade["shotgun/long_barrel"] = WArms.roll_grade(3)
	rearm()
	var now: Dictionary = Arms.spec_of("shotgun")
	print("PARTS range %.0f -> %.0f dmg %.1f -> %.1f kick %.2f -> %.2f" % [base.range, now.range, base.dmg, now.dmg, base.kick, now.kick])
	print("PARTS grade traits=%d name=%s text=%s" % [arms.grade["shotgun/long_barrel"].t.size(), WArms.part_name(arms, "shotgun", "long_barrel"), WArms.mods_text(WArms.mods(arms, "shotgun"))])
	var back := WArms.clean(JSON.parse_string(JSON.stringify(arms)))
	print("PARTS saved same=%s" % [back.mounts.get("shotgun", []) == arms.mounts["shotgun"] and back.grade.get("shotgun/long_barrel", {}).get("t", []) == arms.grade["shotgun/long_barrel"].t])
	get_tree().quit()


## Testing aid: the blade held, for a picture.
func debug_bladeshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.weapon.draw_blade()
	player.stamina = 55.0
	player._breath = 99.0


## Testing aid: the world's settings take hold, are saved, and show in their dialog.
func debug_rules() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	set_rules({"difficulty": 2, "enemies": 0, "death": 1, "air": 0, "ammo": 1, "skill": 0})
	await get_tree().create_timer(0.5).timeout
	var e = _spawn_near("rusher", player.global_position, 10.0, 14.0, true)
	print("RULES diff_scale=%.2f spawn_none=%s unlimited=%s windup=%.2f saved=%s" % [Game.difficulty_scale("damage"), e == null, Net.unlimited_ammo(), WRules.windup(), world_data().rules])
	inv.add("wood", 5)
	var before := inv.count("wood")
	_perish("Test.")
	await get_tree().create_timer(0.5).timeout
	print("RULES kept wood=%d of %d" % [inv.count("wood"), before])
	get_tree().quit()


func debug_rulesshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	hud.show_rules(rules, true, func(_r): pass)


## Testing aid: opens talk, trade, journal and skills in turn for screenshots.
func debug_menushot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("coin", 6)
	inv.add("bell", 1)
	skills.points = 2
	var pid: String = WPlaces.PEOPLE.keys()[0]
	for k in WPlaces.PEOPLE:
		if Items.STOCK.has(WPlaces.PEOPLE[k].role):
			pid = k
			break
	ui.open_dialogue(pid)
	await get_tree().create_timer(5.0).timeout
	ui._tsel = "bandage"
	ui._tside = "buy"
	ui._trade()
	await get_tree().create_timer(5.0).timeout
	ui.close_all()
	ui.open_journal()
	await get_tree().create_timer(5.0).timeout
	ui.close_all()
	ui.open_skills()


func debug_menushot2() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	skills.points = 2
	ui.open_journal()
	await get_tree().create_timer(4.0).timeout
	ui.close_all()
	ui.open_skills()


## Testing aid: every screen in turn, four seconds each, for pictures.
## pack, making, arms, chest, talk, trade, journal, skills, map, rest
func debug_tour() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in [["wood", 30], ["scrap", 20], ["cloth", 8], ["stone", 20], ["meat", 3], ["shells", 30], ["bandage", 2], ["coin", 6], ["herb", 5], ["fittings_fine", 1]]:
		inv.add(it[0], it[1])
	skills.points = 2
	ui.debug_bench = true
	var steps := [
		func(): ui.open_inventory("pack"),
		func(): ui.open_inventory("craft"),
		func(): ui.open_inventory("arms"),
		func():
			builder._rq_build(1, "chest", player.global_position + Vector3(3, 0, 0), 0.0)
			await get_tree().create_timer(0.3).timeout
			_rq_open(1, "p%d" % pieces.keys()[0]),
		func():
			var pid: String = WPlaces.PEOPLE.keys()[0]
			for k in WPlaces.PEOPLE:
				if Items.STOCK.has(WPlaces.PEOPLE[k].role):
					pid = k
					break
			ui.open_dialogue(pid),
		func():
			ui._tsel = "bandage"
			ui._tside = "buy"
			ui._trade(),
		func(): ui.open_journal(),
		func(): ui.open_skills(),
		func(): ui.open_map(),
		func(): ui.ask_rest("bed"),
	]
	for f in steps:
		ui.close_all()
		await get_tree().process_frame
		await f.call()
		await get_tree().create_timer(4.0).timeout


## Testing aid: the making screen at a bench, then the pack.
func debug_craftshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for it in [["wood", 30], ["scrap", 20], ["cloth", 8], ["stone", 20], ["meat", 3], ["shells", 30], ["bandage", 2], ["coin", 6], ["herb", 5], ["bone", 6]]:
		inv.add(it[0], it[1])
	ui.debug_bench = true
	ui.open_inventory("craft" if not "pack" in OS.get_cmdline_user_args() else "pack")


## Testing aid: one screen, named by screen=NAME, for a picture.
func debug_screen() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var which := "pack"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("screen="):
			which = a.substr(7)
	for it in [["wood", 30], ["scrap", 20], ["cloth", 8], ["stone", 20], ["meat", 3], ["shells", 30], ["bandage", 2], ["coin", 6], ["herb", 5], ["bone", 6]]:
		inv.add(it[0], it[1])
	skills.points = 2
	ui.debug_bench = true
	if which == "wear":
		arms.wear["neck"] = "veil"
		arms.wear["eyes"] = "goggles"
		arms.wear["cloak"] = "ember_cloak"
		arms.wear["hands"] = "hide_gloves"
		inv.add("spore_mask", 1)
		ui._wslot = "face"
		rearm()
	if which == "arms":
		inv.add("fittings_rare", 2)
		var g: String = arms.primary if arms.primary != "" else arms.owned[0]
		arms.parts[g] = WArms.mounts_for(g).slice(0, 3)
		arms.grade["%s/%s" % [g, arms.parts[g][0]]] = WArms.roll_grade(3)
		arms.grade["%s/%s" % [g, arms.parts[g][1]]] = WArms.roll_grade(1)
		arms.mounts[g] = [arms.parts[g][0], arms.parts[g][1]]
		rearm()
		ui._acat = "guns"
		ui._asel = g
	if which == "fires":
		# A camp at dusk: campfire, cooking station and torches, and the hearth of the start town beyond
		var f := -player.global_transform.basis.z
		f.y = 0.0
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		var base := player.global_position + f * 30.0
		for it in [["campfire", Vector3.ZERO], ["cookpot", r * 3.5], ["torch", -r * 3.0 + f * 1.5], ["torch", r * 2.0 + f * 3.0]]:
			var p: Vector3 = base + it[1]
			p.y = terrain.height_at(p.x, p.z)
			builder._rq_build(1, it[0], p, 0.0)
		var eye: Vector3 = base - f * 6.0 + r * 1.0
		eye.y = terrain.height_at(eye.x, eye.z) + 1.7
		player.place(eye, 0.0)
		var to: Vector3 = base + Vector3(0, terrain.height_at(base.x, base.z) - base.y + 0.6, 0) - eye
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		player.rotation.y = player.yaw
		player.head.rotation.x = player.pitch
		player.set_physics_process(false)
		clock = 19.6
		hud.visible = false
	if which == "kraken":
		# The whirlpool and the drowned tower, from a boat at its edge
		clock = 16.0
		var at: Vector3 = kraken.spot + Vector3(38, 0, 12)
		_w_boat(77, "sloop", at, 0.0, 420.0)
		player.place(at + Vector3(0, 1.5, 0), 0.0)
		await get_tree().create_timer(4.0).timeout
		player.place(at + Vector3(0, 1.5, 0), 0.0)
		var to: Vector3 = kraken.spot + Vector3(0, 2, 0) - (at + Vector3(0, 2.5, 0))
		player.yaw = atan2(-to.x, -to.z)
		player.rotation.y = player.yaw
		player.pitch = -0.05
		player.head.rotation.x = player.pitch
		player.set_physics_process(false)
		hud.visible = false
	if which == "kin":
		# The kin of the common forms, in a row at noon, standing still
		clock = 12.0
		var f := -player.global_transform.basis.z
		f.y = 0.0
		f = f.normalized()
		var r := f.cross(Vector3.UP)
		var vs: Array = LesserSpeeb.VARIANTS.keys().slice(0, 7)
		for i in vs.size():
			var at: Vector3 = player.global_position + f * 9.0 + r * (i - 3) * 2.6
			at.y = terrain.height_at(at.x, at.z) + 1.0
			var e := spawn_at(vs[i], at)
			e.set_meta("raid", true)
			e.set_physics_process(false)
			e.look_at(player.global_position, Vector3.UP, true)
		player.set_physics_process(false)
		hud.visible = false
	if which == "vault":
		# The first room of a deep vault, looking on toward its gate
		var b8: Vector2 = WPlaces.bpos(8)
		for r in ruins:
			if r.kind == "vault" and not r.has("isle") and Vector2(r.pos.x, r.pos.z).distance_to(b8) >= 200.0:
				vaults.build(r.id)
				var rm: Array = vaults.built[r.id].rooms[1]
				var eye: Vector3 = vaults.at(r.id, -4.0, 1.7, rm[0] - rm[2] + 1.0)
				var look: Vector3 = vaults.at(r.id, 2.0, 1.2, rm[0] + rm[2])
				player.place(eye, 0.0)
				var to := look - eye
				player.yaw = atan2(-to.x, -to.z)
				player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
				player.rotation.y = player.yaw
				player.head.rotation.x = player.pitch
				player.set_physics_process(false)
				clock = 15.0
				hud.visible = false
				break
	if which == "vault_quiet":
		# A deep vault just gone quiet: from the keeper's doorway, the white candles and the light at the altar
		var b8q: Vector2 = WPlaces.bpos(8)
		for r in ruins:
			if r.kind == "vault" and not r.has("isle") and Vector2(r.pos.x, r.pos.z).distance_to(b8q) >= 200.0:
				vaults.build(r.id)
				var rms: Array = vaults.built[r.id].rooms
				var rm: Array = rms[rms.size() - 1]
				var eye: Vector3 = vaults.at(r.id, 3.0, 1.7, rm[0] - rm[2] + 1.0)
				var look: Vector3 = vaults.at(r.id, 0.0, 1.6, rm[0] + rm[2] - 6.5)
				player.place(eye, 0.0)
				var to := look - eye
				player.yaw = atan2(-to.x, -to.z)
				player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
				player.rotation.y = player.yaw
				player.head.rotation.x = player.pitch
				player.set_physics_process(false)
				clock = 15.0
				_w_vault_done(r.id, day, [Net.me()])
				break

		# Far out on open water: the grey ship, or the pale thing risen beside a sloop
		var spot := Vector3.INF
		for k in 72:
			var a := TAU * k / 72.0
			var d := Vector2(cos(a), sin(a))
			d /= maxf(absf(d.x), absf(d.y))
			var q := d * 2700.0
			if terrain.is_water(q.x, q.y, 6.0) and sea.open_water(Vector3(q.x, 0, q.y), 240.0) >= 160.0:
				spot = Vector3(q.x, WIsles.SEA_Y, q.y)
				break
		var look := spot
		deep.paused = true
		if which == "fleet":
			_w_fleet(spot, 0.6, day)
			look = deep.fleet_deck
		else:
			_w_boat(79, "sloop", spot + Vector3(-6, 0, 3), 0.4, 420.0)
			var e = spawn_at("lampeater", spot + Vector3(0, 1.5, 0))
			if e:
				e.set_physics_process(false)
			look = spot + Vector3(0, 1.5, 0)
		var eye := look + Vector3(26, 6, 18) if which == "fleet" else look + Vector3(12, 3.5, 9)
		player.place(eye, 0.0)
		var to := look - eye
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		player.rotation.y = player.yaw
		player.head.rotation.x = player.pitch
		player.set_physics_process(false)
		clock = 17.0
		hud.visible = false
	if which in ["hall", "hall_shore", "stair"]:
		# The Tenth Hall from where Lena sets you down, its far shore, or the stair-head up in the waste
		var eye: Vector3 = {"hall": hall.at(2.5, 1.7, 16), "hall_shore": hall.at(-6, 1.7, -50), "stair": hall.stair_top + (hall.stair_top - hall.at(0, 0, 0)) * Vector3(1, 0, 1).normalized() * 0.0}[which]
		var look: Vector3 = {"hall": hall.at(0, 1.2, 44), "hall_shore": hall.at(3, 0.5, -30), "stair": hall.stair_top}[which]
		if which == "stair":
			var away := Vector3(look.x - hall.at(0, 0, 0).x, 0, look.z - hall.at(0, 0, 0).z).normalized()
			eye = look + away * 12.0 + Vector3(4, 0, 0)
			eye.y = terrain.height_at(eye.x, eye.z) + 2.5
			look.y += 2.0
		player.place(eye, 0.0)
		var to := look - eye
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		player.rotation.y = player.yaw
		player.head.rotation.x = player.pitch
		player.set_physics_process(false)
		clock = 15.0
		hud.visible = false
	if which.begins_with("ruin_") or which.begins_with("square_") or which.begins_with("land_"):
		# A close look at a ruin of a kind, a town's square, or a land's own ground cover
		var eye := Vector3.ZERO
		var look := Vector3.ZERO
		if which.begins_with("ruin_"):
			for r in ruins:
				if r.kind == which.substr(5):
					look = r.pos + Vector3(0, 2.0, 0)
					eye = r.pos + Vector3(13, 0, 9)
					break
		elif which.begins_with("square_"):
			var c := gpos(WPlaces.spos(which.substr(7)))
			look = c + Vector3(0, 1.0, 0)
			eye = c + Vector3(7, 0, 12)
		else:
			var rr := RandomNumberGenerator.new()
			rr.seed = 5
			for t in 4000:
				var q := Vector2(rr.randf_range(-900, 900), rr.randf_range(-900, 900))
				if terrain.biome_name(q.x, q.y) == which.substr(5) and terrain.weights(q.x, q.y)[WTerrain.BIOMES.find(which.substr(5))] > 0.9 and _clear_of_places(q, 80.0, 30.0):
					eye = gpos(q)
					look = gpos(q + Vector2(30, 20)) + Vector3(0, 1.0, 0)
					break
		eye.y = terrain.height_at(eye.x, eye.z) + (6.0 if which.begins_with("ruin_") else 3.0)
		player.place(eye, 0.0)
		var to := look - eye
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		player.rotation.y = player.yaw
		player.head.rotation.x = player.pitch
		player.set_physics_process(false)
		clock = 15.0
		hud.visible = false
	match which:
		"pack", "craft", "arms", "build", "wear":
			ui.open_inventory(which)
		"chest":
			builder._rq_build(1, "chest", player.global_position + Vector3(3, 0, 0), 0.0)
			await get_tree().create_timer(0.3).timeout
			_rq_open(1, "p%d" % pieces.keys()[0])
		"talk", "trade":
			var pid: String = WPlaces.PEOPLE.keys()[0]
			for k in WPlaces.PEOPLE:
				if Items.STOCK.has(WPlaces.PEOPLE[k].role):
					pid = k
					break
			ui.open_dialogue(pid)
			if which == "trade":
				await get_tree().create_timer(1.0).timeout
				ui._tsel = "bandage"
				ui._tside = "buy"
				ui._trade()
		"journal":
			ui.open_journal()
		"skills":
			ui.open_skills()
		"map":
			ui.open_map()
		"rest":
			ui.ask_rest("bed")
		"blood":
			var f := -player.global_transform.basis.z
			f.y = 0.0
			var e := spawn_at("rusher", player.global_position + f.normalized() * 4.0 + Vector3(0, 0.5, 0))
			e.hp = 5000.0
			e.set_meta("raid", true)
			e._attack_cd = 999.0
			for i in 150:
				e.hurt(25.0, f.normalized())
				e.hp = 5000.0
				await get_tree().create_timer(0.15).timeout
		"foes":
			var f := -player.global_transform.basis.z
			f.y = 0.0
			f = f.normalized()
			var x := player.global_transform.basis.x
			var ks := ["unlit_gun", "unlit_blade", "unlit_brute", "hollow", "saltbone", "vigil", "warden"]
			for i in ks.size():
				var e := spawn_at(ks[i], player.global_position + f * (5.0 + (i % 2) * 2.5) + x * (i - 3) * 1.6 + Vector3(0, 1.0, 0))
				e.set_meta("raid", true)
				e._attack_cd = 999.0
				e.spec = e.spec.duplicate()
				e.spec.speed = 0.0
				e.rotation.y = atan2(-f.x, -f.z)
				if ks[i] == "unlit_gun":
					e._fb.play("holding-both")
				if ks[i] == "unlit_blade":
					e._fb.act("attack-melee-right", 0.3)
		"scope":
			if not "sniper" in arms.owned:
				arms.owned.append("sniper")
			arms.primary = "sniper"
			arms.parts["sniper"] = ["scope"]
			arms.mounts["sniper"] = ["scope"]
			rearm()
			player.weapon.debug_aim = true
			var f := -player.global_transform.basis.z
			f.y = 0.0
			var e := spawn_at("unlit_gun", player.global_position + f.normalized() * 30.0 + Vector3(0, 1.0, 0))
			e.set_meta("raid", true)
			e._attack_cd = 999.0
		"say":
			hud.say("There is smoke to the east. Find shelter before nightfall.", 60.0)
			player.weapon.debug_aim = true
		"town", "inn":
			var tk := "cinderwick"
			var c := gpos(WPlaces.spos(tk))
			var inn_b: Dictionary = town_build._town_plan(tk)[0]
			var ib := c + Vector3(inn_b.off.x, 0, inn_b.off.y)
			var eye := c + (ib - c) * (-0.25) if which == "town" else ib + (c - ib).normalized() * 1.5
			if which == "inn":
				eye = ib + (c - ib).normalized() * 0.8
			eye.y = terrain.height_at(eye.x, eye.z) + 0.5
			var to := ib - eye
			if which == "inn":
				to = -to
				eye = ib + (c - ib).normalized() * 1.6
				eye.y = terrain.height_at(eye.x, eye.z) + 0.5
				to = ib - eye
			player.place(eye, atan2(-to.x, -to.z))
		"coast", "hrafn", "fen", "kala", "cog":
			var il: Dictionary = terrain.isles[0]
			for i2 in terrain.isles:
				if i2.key == which:
					il = i2
			var c2: Vector2 = il.c
			var eye: Vector3
			var look: Vector3
			if which == "coast":
				# Walk out from the middle toward the isle until the ground meets the sea
				var dir2 := c2 / maxf(absf(c2.x), absf(c2.y))
				var at2 := dir2 * 1700.0
				for k2 in 400:
					at2 = dir2 * (1700.0 + k2 * 2.0)
					if terrain.height_at(at2.x, at2.y) < WIsles.SEA_Y + 2.0:
						break
				eye = Vector3(at2.x, terrain.height_at(at2.x, at2.y) + 6.0, at2.y) - Vector3(dir2.x, 0, dir2.y) * 30.0
				look = Vector3(c2.x, WIsles.SEA_Y + 20.0, c2.y)
			else:
				var hp2: Vector2 = terrain.isle_heart(il)
				var out2 := (hp2 - c2).normalized() if hp2 != c2 else Vector2(1, 0)
				var at3: Vector2 = c2 + out2 * float(il.r) * 1.6
				eye = Vector3(at3.x, WIsles.SEA_Y + 45.0, at3.y)
				look = Vector3(c2.x, terrain.height_at(c2.x, c2.y), c2.y)
			player.place(eye, 0.0)
			var to3 := look - eye
			player.yaw = atan2(-to3.x, -to3.z)
			player.pitch = atan2(to3.y, Vector2(to3.x, to3.z).length())
			player.rotation.y = player.yaw
			player.head.rotation.x = player.pitch
			player.set_physics_process(false)
		"hrafn_in", "fen_in", "kala_in", "cog_in", "pier_in":
			# Close over an isle, from its landing side, without the HUD
			var key2 := which.substr(0, which.length() - 3)
			var il: Dictionary = terrain.isles[0]
			for i2 in terrain.isles:
				if i2.key == key2:
					il = i2
			var hp2: Vector2 = terrain.isle_heart(il)
			var toward2: Vector2 = -Vector2(il.c).normalized()
			var at4: Vector2 = hp2 + toward2 * 80.0 + Vector2(toward2.y, -toward2.x) * 30.0
			var look2 := Vector3(hp2.x, terrain.height_at(hp2.x, hp2.y) + 4.0, hp2.y)
			if key2 == "pier":
				var s2: Vector2 = Vector2(il.c)
				for k2 in 400:
					s2 = Vector2(il.c) + toward2 * k2 * 2.0
					if terrain.height_at(s2.x, s2.y) < WIsles.SEA_Y - 0.3:
						break
				at4 = s2 + toward2 * 30.0 + Vector2(toward2.y, -toward2.x) * 25.0
				look2 = Vector3(s2.x, WIsles.SEA_Y + 2.0, s2.y) + Vector3(toward2.x, 0, toward2.y) * 8.0
			var eye2 := Vector3(at4.x, maxf(terrain.height_at(at4.x, at4.y), WIsles.SEA_Y) + (8.0 if key2 == "pier" else 28.0), at4.y)
			player.place(eye2, 0.0)
			var to4 := look2 - eye2
			player.yaw = atan2(-to4.x, -to4.z)
			player.pitch = atan2(to4.y, Vector2(to4.x, to4.z).length())
			player.rotation.y = player.yaw
			player.head.rotation.x = player.pitch
			player.set_physics_process(false)
			clock = 16.5
			hud.visible = false
		"over_cinderwick", "over_hesk", "over_kiln", "over_lanternwell":
			var c := gpos(WPlaces.spos(which.substr(5)))
			var eye := c + Vector3(34, 0, 34)
			eye.y = terrain.height_at(eye.x, eye.z) + 22.0
			player.place(eye, atan2(-(c.x - eye.x), -(c.z - eye.z)))
			player.pitch = -0.5
			player.head.rotation.x = -0.5
			player.rotation.y = player.yaw
			player.set_physics_process(false)
		"house", "house_in":
			_debug_house(which == "house_in")
		"cat", "ride":
			var c := WCat.new().setup(self, "floofspeeb", false)
			c.cat_name = "Biscuit"
			c.barding = "bone_barding"
			cat = c
			add_child(c)
			var f := -player.global_transform.basis.z
			f.y = 0.0
			var at := player.global_position + f.normalized() * 4.0
			c.global_position = gpos(Vector2(at.x, at.z))
			c.rotation.y = player.yaw + PI * 0.6
			c._refresh()
			if which == "ride":
				ride()
		"rider":
			# A friend astride their cat, as others see them
			var c := WCat.new().setup(null, "floofspeeb", false)
			c.barding = "bone_barding"
			c.ridden = true
			c.puppet = true
			var holder := Node3D.new()
			add_child(holder)
			holder.add_child(c)
			var fig := Figure.new().setup(Figure.seeded(7))
			fig.seated = true
			fig.position.y = 0.38
			holder.add_child(fig)
			var f := -player.global_transform.basis.z
			f.y = 0.0
			var at := player.global_position + f.normalized() * 3.5
			holder.global_position = gpos(Vector2(at.x, at.z))
			holder.rotation.y = player.yaw + PI * 0.55
			c._refresh()
		"reload":
			# A reload held still at one moment (k=0..1), on the gun named by gun=
			var g := "machine_gun"
			var k := 0.3
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("gun="):
					g = a2.substr(4)
				if a2.begins_with("k="):
					k = float(a2.substr(2))
			if not g in arms.owned:
				arms.owned.append(g)
			arms[ArmsDB.GUNS[g].slot] = g
			rearm()
			var w = player.weapon
			if w.gun() != g and w.guns.has(g):
				w.cur = w.guns.find(g)
				w._show_model()
			inv.add(Items.AMMO[g], 99)
			w.shells = 0
			w._start_reload()
			w._reload_len = 10000.0
			w._reload_t = 10000.0 * (1.0 - k)
			w._ui()
		"warn":
			var f := -player.global_transform.basis.z
			f.y = 0.0
			f = f.normalized()
			_w_warn(player.global_position + f * 9.0, 7.0, 18.0, 0)
			_w_warn(player.global_position + f * 14.0 + player.global_transform.basis.x * 6.0, 2.6, 18.0, 2)
			_w_warn(player.global_position + f * 12.0 - player.global_transform.basis.x * 7.0, 8.0, 18.0, 1, atan2(f.x, f.z), 2.2)


func debug_restshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	ui.ask_rest("bed")


## Shoots each foe of the waste with a body at its feet, chest and head: every shot should strike it and
## harm it, and the one at the head should count as a head shot.
func debug_hitbox() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var all := true
	var heads := true
	for k in ["unlit_gun", "unlit_blade", "unlit_brute", "hollow", "saltbone", "vigil", "warden"]:
		var e = spawn_at(k, player.global_position + f * 8.0 + Vector3(0, 1.0, 0))
		e.set_meta("raid", true)
		e.set_physics_process(false)
		e.set_process(false)
		for i in 40:
			await get_tree().physics_frame
		var base: Vector3 = e.global_position
		# From its feet to the top of what it shows (a skinned part's room box, turned into the world, is
		# far larger than the body and is no measure of it)
		var lo: float = e._fb.global_position.y
		var hi: float = lo + e._fb.top() * e._fb.global_basis.get_scale().y
		var line := ""
		var space := get_world_3d().direct_space_state
		for frac in [0.2, 0.5, 0.85]:
			var o := Vector3(base.x, lerpf(lo, hi, frac), base.z) - f * 3.0
			var q := PhysicsRayQueryParameters3D.create(o, o + f * 6.0, 2)
			var r := space.intersect_ray(q)
			var struck: bool = not r.is_empty() and r.collider == e
			line += "X" if struck else "."
			all = all and struck
			if frac == 0.85 and k != "vigil":
				# A shot at the head, wherever the body's pose holds it, strikes the foe and finds the head
				var wp: Array = e.weak_point()
				var head_hit := not wp.is_empty() and (wp[0] as Vector3).y > lerpf(lo, hi, 0.45)
				if head_hit:
					# Aimed at the head itself: a pose can hold it a hand off the body's middle (Godot 4.6 poses
					# the hollow's and the warden's a little differently from 4.3 before their first step)
					var ho := (wp[0] as Vector3) - f * 3.0
					var hr := space.intersect_ray(PhysicsRayQueryParameters3D.create(ho, ho + f * 6.0, 2))
					head_hit = not hr.is_empty() and hr.collider == e and Arms._ray_near(ho, f, wp[0], wp[1])
				heads = heads and head_hit
				if not head_hit:
					print("HIT %s head missed: rel=%s r=%s" % [k, (wp[0] as Vector3) - base if not wp.is_empty() else Vector3.ZERO, wp[1] if not wp.is_empty() else 0.0])
		var hp0: float = e.hp
		e.hurt(10.0, f)
		all = all and e.hp < hp0
		print("HIT %s %.2f..%.2f %s" % [k, lo - base.y, hi - base.y, line])
		e.queue_free()
	print("HITBOX all=%s heads=%s" % [all, heads])
	get_tree().quit()


## Meals and rest: three meals add health and breath, a fourth waits, they wear off; a snug sleep rests you.
func debug_meals() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	inv.from_data([])
	meals.clear()
	_meal_stats()
	food = 30.0
	var hp0 := player.max_health
	var st0: float = player.stamina_max
	for id in ["roast", "tea", "stew", "broth", "pie"]:
		inv.add(id, 2)
	eat("roast")
	var hp_up := player.max_health >= hp0 + 19.0
	eat("tea")
	var st_up: bool = player.stamina_max >= st0 + 29.0
	eat("stew")
	var three := meals.size() == 3
	food = 30.0
	eat("pie")
	var held := meals.size() == 3 and not meals.has("pie")
	meals["tea"][0] = 10.0
	eat("pie")
	var swapped := meals.has("pie") and not meals.has("tea") and meals.size() == 3
	for k in meals:
		meals[k][0] = 0.5
	await get_tree().create_timer(1.5).timeout
	var worn := meals.is_empty() and absf(player.max_health - hp0) < 0.5 and absf(player.stamina_max - st0) < 0.5
	var c_open := comfort(player.global_position + Vector3(400, 0, 400))
	rested = 0.0
	var xp0 := skills.xp + skills.level * 100000
	award("kill")
	var plain := skills.xp + skills.level * 100000 - xp0
	nap()
	await get_tree().create_timer(5.0).timeout
	var rest_on := rested > 0.0
	xp0 = skills.xp + skills.level * 100000
	award("kill")
	var more := skills.xp + skills.level * 100000 - xp0 > plain
	var d := char_data()
	rested = 0.0
	apply_char(d)
	print("MEALS hp=%s stam=%s three=%s held=%s swapped=%s worn=%s comfort=%d rested=%s xp=%s saved=%s" % [hp_up, st_up, three, held, swapped, worn, c_open, rest_on, more, rested > 0.0])
	get_tree().quit()


## Lands that ask for gear: foes are stronger in harder lands, a land's hardship bites until its ward is
## carried, and its own stuff comes from its nodes.
func debug_lands() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	inv.from_data([])
	var home := player.global_position
	var spot := {}
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 6000:
		var p := Vector3(r.randf_range(-1800, 1800), 0, r.randf_range(-1800, 1800))
		var bn := land_at(p)
		if not spot.has(bn) and not gentle_at(p) and Vector2(p.x, p.z).distance_to(WPlaces.start) > 1300.0 and settlement_at(p, 30.0) == "" and base_at(p, 0.0, true) < 0 and terrain.biome_name(p.x + 30, p.z + 30) == bn:
			spot[bn] = gpos(Vector2(p.x, p.z))
	var a = spawn_at("rusher", gpos(WPlaces.start) + Vector3(0, 2, 0))
	var b = spawn_at("rusher", spot["basalt"] + Vector3(0, 2, 0))
	var harder: bool = b.max_hp > a.max_hp * 2.0
	a.die(false)
	b.die(false)
	player.place(spot["forest"] + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	arms.wear.erase("face")
	var h0 := player.health
	await get_tree().create_timer(6.0).timeout
	var bites := player.health < h0
	arms.wear["face"] = "spore_mask"
	h0 = player.health
	await get_tree().create_timer(6.0).timeout
	var warded_ok := player.health >= h0
	var stuff := 0
	for nd in nodes:
		if nd.kind == "scrap" and land_at(nd.pos) == "dunes":
			var before := inv.count("red_ore")
			for k in 30:
				nodes[nd.id].charges = 3
				_rq_gather(Net.me(), nd.id)
			await get_tree().create_timer(0.5).timeout
			stuff = inv.count("red_ore") - before
			break
	player.place(home, 0.0)
	await get_tree().create_timer(1.0).timeout
	autosave_soon(0.1)
	await get_tree().create_timer(1.0).timeout
	print("LANDS tiers=%d harder=%s bites=%s warded=%s stuff=%s" % [spot.size(), harder, bites, warded_ok, stuff > 0])
	get_tree().quit()


## Building up and furniture: a wall goes timber to stone to iron and keeps it through a save; a bed is a
## bedroll, a stove a cooking station that burns, a shelf a chest; a furnished house is snug.
func debug_build() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var ids := _debug_house(true)
	await get_tree().create_timer(0.5).timeout
	var wp: int = ids.wall
	var hp0: float = pieces[wp].hp
	var t0 := int(pieces[wp].get("tier", 0))
	builder._rq_tier(1, wp, t0 + 1)
	await get_tree().create_timer(0.3).timeout
	var up := int(pieces[wp].get("tier", 0)) == t0 + 1 and float(pieces[wp].hp) > hp0
	var d := world_data()
	builder._w_piece_gone(wp)
	builder._w_piece(wp, d.pieces[wp][0], d.pieces[wp][1], d.pieces[wp][2], d.pieces[wp][3])
	if int(d.pieces[wp][5].get("tier", 0)) > 0:
		builder._w_tier(wp, int(d.pieces[wp][5].tier), float(d.pieces[wp][3]))
	var kept := int(pieces[wp].get("tier", 0)) == t0 + 1
	var bed := builder.near_kind(player.global_position, "bedroll", 8.0)
	var pot := builder.near_pid(player.global_position, "cookpot", 8.0)
	var stove: bool = pot >= 0 and pieces[pot].kind == "stove" and burning(pot)
	var shelf := false
	for pid in pieces:
		if pieces[pid].kind == "shelf" and containers.has("p%d" % pid):
			shelf = true
	var snug := comfort(player.global_position)
	print("BUILD up=%s kept=%s bed=%s stove=%s shelf=%s snug=%s" % [up, kept, bed, stove, shelf, snug >= 4])
	get_tree().quit()


## Testing aid: the camp pieces stand as real models, and the new ones do their work (tent rests, barrel
## keeps, anvil works).
func debug_campkit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var kinds := ["tent", "barrel", "anvil", "chest", "bench", "bedroll", "campfire"]
	var at := {}
	for i in kinds.size():
		var p := player.global_position + f * 30.0 + side * (i - 3) * 4.0
		p.y = terrain.height_at(p.x, p.z)
		at[kinds[i]] = p
		builder._rq_build(1, kinds[i], p, 0.0)
	await get_tree().create_timer(0.5).timeout
	var modelled := 0
	var barrel_keeps := false
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in kinds and pc.pos.distance_to(at[pc.kind]) < 0.6:
			var mis := (pc.node as Node3D).find_children("*", "MeshInstance3D", true, false)
			for mi in mis:
				if (mi as MeshInstance3D).mesh is ArrayMesh:
					modelled += 1
					break
			if pc.kind == "barrel" and containers.has("p%d" % pid):
				barrel_keeps = true
	var tent_rests := builder.near_kind(at.tent, "bedroll", 1.0)
	var anvil_works := builder.near_kind(at.anvil, "bench", 1.0)
	print("CAMPKIT modelled=%d/%d tent=%s barrel=%s anvil=%s" % [modelled, kinds.size(), tent_rests, barrel_keeps, anvil_works])
	get_tree().quit()


## Towns: every town has an inn and houses; the inn sells a meal, tells of a ruin, and rents its snug beds;
## a house's wall stops you, and its doorway lets you in.
func debug_inn() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	inv.from_data([])
	var inns := 0
	var houses := 0
	for k in WPlaces.SETTLEMENTS:
		for b in town_build._town_plan(k):
			if b.kind == "inn":
				inns += 1
			else:
				houses += 1
	var all_inns := inns == WPlaces.SETTLEMENTS.size() and houses >= WPlaces.SETTLEMENTS.size() * 3
	inv.add("salt", 20)
	town_people.inn_meal()
	var meal := false
	for id in WTownBuild.INN_MEALS:
		if inv.count(id) > 0:
			meal = true
	meal = meal and inv.count("salt") == 14
	var known0 := known_ruins.size()
	town_people.inn_talk("cinderwick")
	var talk := known_ruins.size() == known0 + 1
	var snug := false
	for ib in town_build.inn_beds:
		if comfort(ib) == 8:
			snug = true
	# A ray across a house from its front, at chest height: it meets the wall, unless through the doorway
	var c := gpos(WPlaces.spos("cinderwick"))
	var plan := town_build._town_plan("cinderwick")
	var walls := false
	var space := get_world_3d().direct_space_state
	var G := WBuilder.GRID
	# A house's open door lets a ray through and its wall does not (any house whose front is clear): the doors
	# opened first (WTownDoors)
	WTownDoors._place_pending()
	for d in WTownDoors.all:
		if d.locked == "" and not d.knock and (d.at as Vector3).distance_to(c) < 150.0:
			doors.set_open(str(d.id), true)
	await get_tree().create_timer(1.2).timeout
	for hb in plan:
		if hb.kind != "house" or walls:
			continue
		var hc := c + Vector3(hb.off.x, 0, hb.off.y)
		var bas := Basis(Vector3.UP, float(hb.yaw))
		var front := bas * Vector3(0, 0, 1)
		var side := bas * Vector3(1, 0, 0)
		var W := float(hb.w) * G
		var door_x := -W * 0.5 + (int(hb.w) / 2 + 0.5) * G
		var wall_x := -W * 0.5 + 0.5 * G
		var y := terrain.height_at(hc.x, hc.z) + 1.2
		var hc2 := Vector3(hc.x, y, hc.z)
		var door_r := PhysicsRayQueryParameters3D.create(hc2 + front * 8.0 + side * door_x, hc2 + side * door_x, 1)
		var wall_r := PhysicsRayQueryParameters3D.create(hc2 + Vector3(0, 1.5, 0) + front * 8.0 + side * wall_x, hc2 + Vector3(0, 1.5, 0) + side * wall_x, 1)
		var dh := space.intersect_ray(door_r)
		var wh := space.intersect_ray(wall_r)
		walls = dh.is_empty() and not wh.is_empty()
	print("INN towns=%s meal=%s talk=%s snug=%s walls=%s" % [all_inns, meal, talk, snug, walls])
	get_tree().quit()


## Playtest fixes: the map's picture is ready before the map is first opened; a great one does not rise
## when a pilgrim walks into its ring, only when called out at its stone.
func debug_fixes() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var t0 := Time.get_ticks_msec()
	while ui._map_img == null and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().create_timer(0.2).timeout
	var t1 := Time.get_ticks_msec()
	ui.open_map()
	var open_ms := Time.get_ticks_msec() - t1
	ui.close_all()
	var l: Dictionary = lairs[0]
	flags.erase("lair_" + str(l.id))
	player.place(l.pos + Vector3(8, 1.0, 0), 0.0)
	for i in 6:
		_lair_tick()
		await get_tree().create_timer(0.3).timeout
	var slept: bool = _lair_boss.get(l.id) == null
	_rq_lair_call(l.id)
	_lair_tick()
	var waits: bool = _lair_boss.get(l.id) == null   # it shakes a while first
	_lair_called[l.id] = 0
	_lair_tick()
	var woke: bool = waits and _lair_boss.get(l.id) != null
	print("FIXES map_ready=%s map_open_fast=%s slept=%s woke=%s" % [ui._map_tex != null, open_ms < 400, slept, woke])
	get_tree().quit()


## Test: the far sea (0.16). Five far places stand clear of each other and of the near isles, each
## dry in the middle; every far shore has its own hardship, and something worth walking to lies
## within 150 m of nearly every dry spot (the gameplay bible's "something every 200 to 300 m").
func debug_farsea() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var far: Array = terrain.isles.filter(func(il): return WIsles.far(il))
	var clear := true
	for a in terrain.isles:
		for b in terrain.isles:
			if a != b and Vector2(a.c).distance_to(b.c) < float(a.r) + float(b.r) + 200.0:
				clear = false
	var dry := 0
	var lands := []
	var worst := 1.0
	for il in far:
		var hc: Vector2 = terrain.isle_heart(il)
		if not terrain.is_water(hc.x, hc.y):
			dry += 1
		lands.append(land_at(gpos(hc)))
		# How full it is: dry spots with a ruin, a heart, a lair or a town within 150 m
		var pois: Array = []
		for ru in ruins:
			if Vector2(ru.pos.x, ru.pos.z).distance_to(il.c) < float(il.r) * 1.2:
				pois.append(Vector2(ru.pos.x, ru.pos.z))
		for l in lairs:
			pois.append(Vector2(l.pos.x, l.pos.z))
		for k in WPlaces.SETTLEMENTS:
			pois.append(WPlaces.spos(k))
		var r := RandomNumberGenerator.new()
		r.seed = 77
		var n := 0
		var near := 0
		for k in 400:
			var a := r.randf() * TAU
			var q: Vector2 = il.c + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * float(il.r) * 0.8
			if terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 1.0:
				continue
			n += 1
			if pois.any(func(pp): return pp.distance_to(q) < 150.0):
				near += 1
		var share := float(near) / maxf(1.0, float(n))
		worst = minf(worst, share)
		print("FARSEA %s at %d r=%d pois=%d full=%.2f" % [il.key, int(Vector2(il.c).length()), int(il.r), pois.size(), share])
	if OS.get_environment("FARMAP") != "":
		terrain.map_image(1024).save_png(OS.get_environment("FARMAP"))
	print("FARSEA far=%d clear=%s dry=%d lands=%s" % [far.size(), clear, dry, ",".join(lands)])
	print("FARSEA full=%s" % (worst >= 0.6))
	var towns := 0
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.on_shore(k):
			var c := WPlaces.spos(k)
			var ok := terrain.height_at(c.x, c.y) > WIsles.SEA_Y + 2.0 and terrain.normal_at(c.x + 20.0, c.y).y > 0.97 and terrain.normal_at(c.x, c.y - 20.0).y > 0.97
			ok = ok and not WPlaces.roads.any(func(rd): return rd[0] == k or rd[1] == k)
			if ok:
				towns += 1
	print("FARSEA towns=%d" % towns)
	get_tree().quit()


## Test: the turn (the fifth beacon) and the Far Shores' hardships. The turn marks the world once,
## shows the whirlpool, and the seventh night comes from the sea. On the Frostmark the cold bites
## until the sheepskin is worn; on the Pale Steppe a pilgrim is lost until the compass is carried.
## Testing aid: after the turn the dark bowls are fouled; each takes oil only with its key, a failed vigil gives
## the key back, a lit bowl stays clean, and the ninth wants a coal from each Far Shore.
func debug_fouled() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	lit = [0, 1, 2, 3, 4]
	flags["turned"] = true
	for i in 5:
		flags["clean_%d" % i] = true
	flags["most_lit"] = 5
	var b: Vector3 = beacon_nodes[5].pos
	player.max_health = 100000.0
	player.health = 100000.0
	player.place(b + Vector3(4, 1, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var want6: bool = key_for(5) == [["deep_oil", 1]] and fouled(5)
	inv.add("beacon_oil", 2)
	_beacon_touched(5)
	var barred := not vigils.has(5)
	inv.add("deep_oil", 1)
	_beacon_touched(5)
	var took: bool = vigils.has(5) and inv.count("deep_oil") == 0
	# Leave the bowl and let it gutter: the key and the oil come back
	player.place(b + Vector3(300, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	vigils[5] = 0.01
	_vigil_tick(0.1)
	var back: bool = not vigils.has(5) and inv.count("deep_oil") == 1 and inv.count("beacon_oil") == 2
	player.place(b + Vector3(4, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	_beacon_touched(5)
	vigils[5] = 0.01
	_vigil_tick(0.1)
	var lit6: bool = 5 in lit and flags.has("clean_5") and most_lit() == 6
	var want7: bool = key_for(6) == [["fleet_log", 1]]
	lit.erase(5)
	var stays_clean: bool = not fouled(5) and key_for(5).is_empty()
	var ninth: bool = key_for(8).size() == 3
	inv.add("heart_frost", 1)
	var heart_ok: bool = _key_fits(6, [["heart_frost", 1]]) == false and _has_key([["heart", 1]])
	print("FOULED want6=%s barred=%s took=%s back=%s lit6=%s want7=%s clean=%s ninth=%s heart=%s bowls=%d" % [want6, barred, took, back, lit6, want7, stays_clean, ninth, heart_ok, shrine_bowls.size()])
	get_tree().quit()


## Testing aid: a far land's places add up: every one of a kind found is surveyed (coin, a title, the journal);
## every place of the land, the whole land; a delve's chest keeps one named find, once; kept in the save.
func debug_surveys() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	known_ruins = {}
	surveys = {}
	var land := "frost"
	var springs: Array = ruins.filter(func(x): return str(x.get("far", "")) == land and x.kind == "hotspring")
	for x in springs.slice(0, springs.size() - 1):
		known_ruins[x.id] = true
		_survey_check(x)
	var not_yet: bool = not surveys.has("frost:hotspring")
	var coin0 := inv.count("coin")
	var last: Dictionary = springs[springs.size() - 1]
	known_ruins[last.id] = true
	_survey_check(last)
	var kind_done: bool = surveys.has("frost:hotspring") and inv.count("coin") == coin0 + SURVEY_COIN * springs.size()
	var line: String = survey_journal()
	var journal: bool = "Frostmark" in line and "1/" in line
	var rep0 := int(rep.get("rimefold", 0))
	var ice0 := inv.count("ice_iron")
	for x in ruins:
		if str(x.get("far", "")) == land:
			known_ruins[x.id] = true
	for x in ruins:
		if str(x.get("far", "")) == land:
			_survey_check(x)
	var whole: bool = surveys.has("frost") and inv.count("fittings_storied") >= 1
	# On the way, the land's steps: a quarter, half, three quarters known; its towns think better of you
	var steps: bool = surveys.has("frost@1") and surveys.has("frost@2") and surveys.has("frost@3") \
		and int(rep.get("rimefold", 0)) == rep0 + 3 * LAND_STEP_REP and inv.count("ice_iron") >= ice0 + 12
	# A barrow's chest: its named find, once
	var bar: Array = ruins.filter(func(x): return str(x.get("far", "")) == land and x.kind == "barrow")
	var cid: String = str(bar[0].id) + "_0"
	var fid: String = delve_find(cid)
	_rq_open(Net.me(), cid)
	var bag := Inventory.new(14)
	bag.from_data(containers.get(cid, []))
	var found: bool = fid == "find_barrow_0" and bag.count(fid) == 1 and flags.has("delvefind_" + cid)
	crates[cid].day = day - 10
	_rq_open(Net.me(), cid)
	bag.from_data(containers.get(cid, []))
	var once: bool = bag.count(fid) == 1
	var second: bool = delve_find(str(bar[1].id) + "_0") == "find_barrow_1" and delve_find(str(ruins[0].id) + "_0") == ""
	var fj: bool = finds_journal() != ""
	# The waste's own lands add up the same way: the Ash Plains' ruins found, its towns think better of you
	var ash: Array = ruins.filter(func(x): return not x.has("far") and not x.has("isle") and land_at(x.pos) == "ash")
	var ash_towns: Array = WPlaces.SETTLEMENTS.keys().filter(func(k): return not WPlaces.SETTLEMENTS[k].has("shore") and land_at(gpos(WPlaces.spos(k))) == "ash")
	var arep0 := int(rep.get(ash_towns[0], 0)) if not ash_towns.is_empty() else 0
	var oil0 := inv.count("oil")
	for x in ash:
		known_ruins[x.id] = true
	_survey_check(ash[0])
	var home: bool = ash.size() >= 4 and surveys.has("home:ash@3") and inv.count("oil") >= oil0 + 12 \
		and not ash_towns.is_empty() and int(rep.get(ash_towns[0], 0)) == arep0 + 3 * LAND_STEP_REP
	var kept: bool = (char_data().surveys as Dictionary).has("frost")
	print("SURVEYS not_yet=%s kind=%s journal=%s whole=%s found=%s once=%s second=%s finds_journal=%s kept=%s steps=%s home=%s" % [not_yet, kind_done, journal, whole, found, once, second, fj, kept, steps, home])
	get_tree().quit()


## Testing aid: the third and fifth fires are warded: a great one's trophy goes in first (one of the waste's
## six, a different great one each time); the What now hint points to a great one; a failed vigil gives it back.
func debug_warded() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	lit = [0, 1]
	flags.erase("turned")
	flags["clean_0"] = true
	flags["clean_1"] = true
	flags["most_lit"] = 2
	var i := 2
	var b: Vector3 = beacon_nodes[i].pos
	player.max_health = 100000.0
	player.health = 100000.0
	player.place(b + Vector3(4, 1, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var third: bool = bowl_warded(i) and key_for(i) == [["token", 1]]
	var hint: bool = key_hint(i)[1] is Vector3 and "great one" in str(key_hint(i)[0])
	inv.add("beacon_oil", 3)
	_beacon_touched(i)
	var barred := not vigils.has(i)
	inv.add("t_kraken", 1)   # not one of the waste's own
	_beacon_touched(i)
	var not_kraken := not vigils.has(i)
	inv.add("t_ash", 1)
	_beacon_touched(i)
	var took: bool = vigils.has(i) and inv.count("t_ash") == 0
	# Left to gutter, the trophy comes back
	player.place(b + Vector3(300, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	vigils[i] = 0.01
	_vigil_tick(0.1)
	var back: bool = not vigils.has(i) and inv.count("t_ash") == 1 and not flags.has("token_ash")
	player.place(b + Vector3(4, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	_beacon_touched(i)
	vigils[i] = 0.01
	_vigil_tick(0.1)
	var lit3: bool = i in lit and flags.has("token_ash") and inv.count("t_ash") == 0
	# The fourth is not warded; the fifth is, and the Matron's fire is spent: another great one's trophy
	var fourth: bool = key_for(3).is_empty()
	lit.append(3)
	flags["clean_3"] = true
	flags["most_lit"] = 4
	var fifth: bool = bowl_warded(4) and key_for(4) == [["token", 1]]
	inv.add("t_ash", 1)
	var same_refused: bool = not _has_key(key_for(4)) and not _key_fits(4, [["t_ash", 1]])
	inv.add("t_marsh", 1)
	var other_ok: bool = _has_key(key_for(4)) and _key_fits(4, [["t_marsh", 1]])
	# After the turn the old keys hold again (no ward on the sixth)
	lit.append(4)
	flags["most_lit"] = 5
	flags["turned"] = true
	var sixth: bool = not bowl_warded(5) and key_for(5) == [["deep_oil", 1]]
	print("WARDED third=%s hint=%s barred=%s not_kraken=%s took=%s back=%s lit3=%s fourth=%s fifth=%s same_refused=%s other=%s sixth=%s" % [
		third, hint, barred, not_kraken, took, back, lit3, fourth, fifth, same_refused, other_ok, sixth])
	get_tree().quit()


## Testing aid: danger 5 lies on the Far Shores only after the turn, nowhere in the waste; foes there take
## the fifth tier but their great one does not; kills there teach more.
func debug_danger5() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var shore: Vector3 = Vector3.INF
	for il in terrain.isles:
		if il.key == "frost":
			var h: Vector2 = terrain.isle_heart(il)
			shore = gpos(h)
	flags.erase("turned")
	var before := tier_at(shore)
	flags["turned"] = true
	var after := tier_at(shore)
	var waste_max := 0
	for k in 400:
		var a := k * 0.7
		var q := Vector3(cos(a), 0, sin(a)) * (k * 9.0)
		waste_max = maxi(waste_max, tier_at(q))
	var e := spawn_at("rusher", shore + Vector3(0, 2, 0))
	var foe_ok: bool = e != null and is_equal_approx(e.max_hp, float(LesserSpeeb.KINDS.rusher.hp) * TIER_HP[4] * WCrowd.hp(self))
	var b := spawn_at("boss_frost", shore + Vector3(5, 2, 0))
	var boss_ok: bool = b != null and b.max_hp < float(LesserSpeeb.BOSSES.boss_frost.get("hp", b.max_hp)) * TIER_HP[4] * 0.99
	print("DANGER5 before=%d after=%d waste_max=%d foe=%s boss=%s lists=%s" % [before, after, waste_max, foe_ok, boss_ok, TIER_HP.size() == 5 and TIER_HARM.size() == 5 and WDread.TIER_RATE.size() == 5 and WSpirits.TIER_BITE.size() == 5])
	get_tree().quit()


## Testing aid: the Second Vow's rules, the world after an ending (roaming great ones, feast days), completion.
func debug_keeping() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var vow0 := flags.has("second_vow")
	var lit0 := lit.duplicate()
	if not 0 in lit:
		lit.append(0)
	flags["second_vow"] = true
	flags["vow_at"] = world_hours() - TEND_HOURS * 2.0
	var low := flame_of(0)
	inv.add("oil", 1)
	tend_beacon(0)
	await get_tree().create_timer(0.2).timeout
	var high := flame_of(0)
	var shore := Vector3.INF
	for il in terrain.isles:
		if il.key == "sun":
			shore = gpos(terrain.isle_heart(il))
	var mults: bool = is_equal_approx(vow_mult(shore, 1.3), 1.15) and is_equal_approx(vow_mult(Vector3(300, 0, 300), 1.3), 1.3)
	var host := great_host()
	var far_in_waste := false
	for k in 60:
		var q := Vector3(cos(k * 0.5), 0, sin(k * 0.5)) * (900.0 + k * 20.0)
		if tier_at(q) >= 3 and land_at(q) != "sea" and terrain.isle_at(q.x, q.z, 1.3).is_empty():
			far_in_waste = forms_at(q).any(func(f): return f in far_forms())
			if far_in_waste:
				break
	# Roaming great ones, once the world is in the keeping
	flags["ending"] = "keeper"
	for k in 30:
		_roam_great()
		if not _lair_boss.is_empty():
			break
	var roamed: bool = not _lair_boss.is_empty()
	for id in _lair_boss.keys():
		if is_instance_valid(_lair_boss[id]):
			_lair_boss[id].die(false)
	_lair_boss.clear()
	# Feast days
	var ft := feast_town(7)
	var d0 := day
	day = 7
	var cheaper: bool = ft != "" and town_roads.price_mult_at(ft) < town_roads.price_mult_at("__none__") and feast_town(8) == ""
	day = d0
	# Completion
	var slain0 := slain_kinds.duplicate()
	for b in BIOME_FORMS:
		for k in BIOME_FORMS[b]:
			slain_kinds[k] = true
	for il in WIsles.THEMES:
		for k in WIsles.THEMES[il].get("forms", []):
			slain_kinds[k] = true
	rewards_had.clear()
	var st0 := inv.count("fittings_storied")
	_completion_check()
	var done: bool = rewards_had.has("beast_100") and inv.count("fittings_storied") > st0
	slain_kinds = slain0
	flags.erase("ending")
	if not vow0:
		flags.erase("second_vow")
	lit = lit0
	print("KEEPING low=%.2f high=%.2f mults=%s host=%s far_in_waste=%s roamed=%s feast=%s total=%d done=%s writer=%s" % [low, high, mults, host, far_in_waste, roamed, cheaper, bestiary_total(), done, ENDINGS.writer[1].contains("goes on")])
	get_tree().quit()


## Testing aid: the trophy hall (a third of a power at the base, never summed with the shrine's) and renown.
func debug_hall() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at := player.global_position + Vector3(5, 0, 0)
	builder._rq_build(1, "trophy_hall", at, 0.0)
	await get_tree().create_timer(0.3).timeout
	var hp := -1
	for pid in pieces:
		if pieces[pid].kind == "trophy_hall":
			hp = pid
	for t in ["t_forest", "t_basalt", "t_salt", "t_dunes"]:
		inv.add(t, 2)
	power = ""
	power_left = 0.0
	hang_trophy(hp, "t_forest", true)
	hang_trophy(hp, "t_forest", true)   # one of each
	hang_trophy(hp, "t_basalt", true)
	hang_trophy(hp, "t_salt", true)
	hang_trophy(hp, "t_dunes", true)    # a fourth: no place for it
	await get_tree().create_timer(0.3).timeout
	var hung: Array = pieces[hp].get("hung", [])
	_hall_keys = halls_here(player.global_position)
	var eye_hall := power_k("eye")
	var saved: bool = world_data().pieces[hp][5].hung.size() == 3
	flags["shrine_t_forest"] = true
	take_power("t_forest")
	var eye_full := power_k("eye")
	power = ""
	power_left = 0.0
	var far_off := halls_here(player.global_position + Vector3(500, 0, 0)).is_empty()
	var back_in_pack: int = inv.count("t_forest")
	hang_trophy(hp, "t_salt", false)
	await get_tree().create_timer(0.3).timeout
	var down: bool = not "t_salt" in pieces[hp].hung and inv.count("t_salt") == 2
	# Renown
	var sk := WSkills.new()
	sk.level = WSkills.MAX_LEVEL
	sk.ranks = {"hardy": 2}
	sk.gain(9500)
	var step: bool = sk.renown == 1 and sk.renown_picks == 1
	var placed: bool = sk.take_reward("hall") and sk.hall_places() == 4 and not sk.take_reward("hall")
	sk.gain(9000)
	var points0 := sk.points
	var respec: bool = sk.take_reward("respec") and sk.ranks.is_empty() and sk.points == points0 + 2
	var back := WSkills.new()
	back.from_data(sk.to_data())
	var kept: bool = back.renown == 2 and back.rewards.size() == 2
	print("HALL hung=%d eye_hall=%.2f eye_full=%.2f far=%s saved=%s kept_one=%d down=%s" % [hung.size(), eye_hall, eye_full, far_off, saved, back_in_pack, down])
	print("RENOWN step=%s placed=%s respec=%s kept=%s" % [step, placed, respec, kept])
	get_tree().quit()


## Testing aid: the fires' verbs (by the world's most lit) and the boons that are verbs.
func debug_verbs() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var was_lit := lit.duplicate()
	lit = []
	flags.erase("most_lit")
	for b in ["book_ship", "book_longboat"]:
		flags.erase(b)
	var none: bool = not has_verb(1) and not has_verb(4)
	flags["most_lit"] = 6
	_verb_books()
	var books: bool = flags.has("book_ship") and flags.has("book_longboat") and _recipe_shown("longboat")
	var travel: bool = has_verb(4) and not has_verb(7)
	flags["most_lit"] = 9
	lit = was_lit
	# Bulwark: the first blow of the night is taken
	night = true
	bulwark_spent = false
	player.max_health = 1000.0
	player.health = 1000.0
	var foe_at := player.global_position + Vector3(3, 0, 0)
	damage_player(20.0, foe_at)
	var first_taken: bool = is_equal_approx(player.health, 1000.0) and bulwark_spent
	damage_player(20.0, foe_at)
	var second_lands: bool = player.health < 1000.0
	# Rallying Cry
	skills.boons.append("rally")
	player.stamina = 0.0
	var w0: float = player.walk_speed
	_w_rally(Net.me(), player.global_position)
	var rallied: bool = player.stamina >= player.stamina_max - 0.1 and player.walk_speed > w0
	# Lantern-bearer
	_w_bearer(Net.me(), true)
	var bearer: bool = near_bearer(player.global_position) and dread.rate(player.global_position + Vector3(0, 0, 5)) <= 0.0
	_w_bearer(Net.me(), false)
	# Second Relic: two spirits at once
	skills.boons.append("second_relic")
	skills.boons.append("deep_diver")
	var away := gpos(WPlaces.bpos(3))
	player.global_position = away + Vector3(0, 1, 0)
	await get_tree().create_timer(0.3).timeout
	spirits.spent.clear()
	var s1: bool = spirits.summon("spirit_ember")
	var s2: bool = spirits.summon("spirit_ash")
	await get_tree().create_timer(0.3).timeout
	var two: int = spirits.running()
	var diver: bool = player._boon("deep_diver")
	# Survey: there is a high place to survey from
	var high := false
	for k in 600:
		var a := k * 0.9
		var q := Vector3(cos(a), 0, sin(a)) * (200.0 + k * 4.0)
		if high_point(q):
			high = true
			break
	# Waystones: one end in a town; the waste and an isle do not link; cargo and riding are refused
	var town_p := gpos(WPlaces.spos("cinderwick")) + Vector3(4, 0, 4)
	var isle_p := Vector3.INF
	for il in terrain.isles:
		if not lights.houses.any(func(h): return h.lane == il.key):
			isle_p = gpos(terrain.isle_heart(il))
			break
	builder._rq_build(1, "portal", town_p, 0.0)
	builder._rq_build(1, "portal", town_p + Vector3(220, 0, 90), 0.0)
	builder._rq_build(1, "portal", town_p + Vector3(300, 0, -300), 0.0)
	builder._rq_build(1, "portal", isle_p, 0.0)
	await get_tree().create_timer(0.3).timeout
	var ws: Array = []
	for pid in pieces:
		if pieces[pid].kind == "portal":
			ws.append(pid)
	var n := ws.size()
	var linked: bool = waystone_why(ws[n - 4], ws[n - 3]) == ""
	var unanchored: bool = waystone_why(ws[n - 3], ws[n - 2]) != ""
	var cross: bool = waystone_why(ws[n - 4], ws[n - 1]) != ""
	inv.add("red_iron", 1)
	var ore: bool = waystone_carry_why() != ""
	inv.take("red_iron", inv.count("red_iron"))
	for f in WArms.FAR_STUFF + WAY_CARGO:
		inv.take(f, inv.count(f))
	var free: bool = waystone_carry_why() == ""
	print("VERBS none=%s books=%s travel=%s bulwark=%s second=%s rally=%s bearer=%s relics=%s/%s/%d diver=%s high=%s" % [none, books, travel, first_taken, second_lands, rallied, bearer, s1, s2, two, diver, high])
	for b in ["rally", "second_relic", "deep_diver"]:
		skills.boons.erase(b)   # leave the character as it was for the checks after
	spirits.spent.clear()
	print("WAYSTONES linked=%s unanchored=%s cross=%s ore=%s free=%s" % [linked, unanchored, cross, ore, free])
	get_tree().quit()


## Testing aid: a great one leaves something lasting: its named fittings every time, a book the first time only,
## and the Bell-Wound's trophy now has a power.
func debug_greatdrops() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at := player.global_position + Vector3(4, 0, 0)
	var got := func() -> Dictionary:
		var out := {}
		for sid in containers:
			if str(sid).begins_with("s"):
				var bag := Inventory.new(30)
				bag.from_data(containers[sid])
				for it in ["fit_frost", "book_frost", "t_frost", "heart_frost"]:
					out[it] = int(out.get(it, 0)) + bag.count(it)
		return out
	flags.erase("felled_frost")
	_w_boss_down("boss_frost", at)
	await get_tree().create_timer(0.3).timeout
	var one: Dictionary = got.call()
	_w_boss_down("boss_frost", at)
	await get_tree().create_timer(0.3).timeout
	var two: Dictionary = got.call()
	var waste_book := great_book("ash")
	var g := WArms.roll_grade(1, null, "salt")
	var named: bool = int(g.r) == 3 and str(g.n) == "White Disc's" and "far" in g.t and g.t.size() == 3
	var gated: bool = not ui._arm_known("carbine") and ui._arm_known("shotgun") and not ui._tier_known(4) and ui._tier_known(3)
	flags["book_sun"] = true
	flags["book_quiet"] = true
	gated = gated and ui._arm_known("carbine") and ui._tier_known(4)
	# The Bell's Toll: the eighth blow that lands strikes twice as hard
	var e := spawn_at("rusher", player.global_position + Vector3(0, 1, 6))
	power = "t_kraken"
	power_left = 120.0
	Arms._toll = 0
	var drops: Array = []
	for i in 8:
		var h0: float = e.hp
		Arms.deal({e: 2.0}, Vector3.FORWARD)
		drops.append(h0 - e.hp)
	power = ""
	var toll: bool = is_equal_approx(float(drops[7]), float(drops[0]) * 2.0) and is_equal_approx(float(drops[6]), float(drops[0]))
	print("GREATDROPS fit=%d book=%d trophy=%d books_after_two=%d waste_book=%s named=%s gated=%s toll=%s power=%s" % [int(one.get("fit_frost", 0)), int(one.get("book_frost", 0)), int(one.get("t_frost", 0)), int(two.get("book_frost", 0)), waste_book.begins_with("book_"), named, gated, toll, Items.POWERS.has("t_kraken")])
	get_tree().quit()


## Testing aid: the far lands' stuff, Far-forged work, far plate and the three far arms.
func debug_farforged() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var shore: Vector3 = Vector3.INF
	for il in terrain.isles:
		if il.key == "steppe":
			shore = gpos(terrain.isle_heart(il))
	var finds: bool = far_find(shore) == "steppe_horn" and far_find(Vector3(40, 0, 40)) == "" and far_find_id("fs_frost_3") == "ice_iron" and far_find_id("isle_quiet") == "lens_glass" and far_find_id("vault_2") == ""
	var forged: bool = is_equal_approx(WArms.tier_mult(4), 1.6) and WArms.TIERS[4] == "Far-forged"
	var gc := WArms.tier_cost(4, "shotgun")
	var bc := WArms.tier_cost(4, "hatchet")
	var costs: bool = int(gc.get("dome_steel", 0)) == 3 and int(gc.get("lens_glass", 0)) == 2 and int(bc.get("ice_iron", 0)) == 3 and not gc.has("obsidian") and not WArms.tier_cost(3, "shotgun").has("dome_steel")
	var kept: int = int(WArms.clean({"tier": {"shotgun": 4, "pistol": 9}}).tier.get("shotgun", 0))
	var capped: int = int(WArms.clean({"tier": {"pistol": 9}}).tier.get("pistol", 0))
	var plate := WArms.worn({"wear": {"body": "far_plate"}})
	var plate_ok: bool = plate.speed == 1.0 and plate.weary == 1.0 and plate.warm >= 1.5 and float(WArms.WEAR.far_plate.plate) > float(WArms.WEAR.obsidian_plate.plate)
	var arms_ok := true
	for id in ["carbine", "hand_cannon", "war_pick"]:
		arms_ok = arms_ok and ArmsDB.far(id) and WArms.MAKE.has(id) and WArms.craft_k(id) == 2.5
		for kind in ["primary", "secondary", "melee"]:
			arms_ok = arms_ok and not id in ArmsDB.choices(kind)
	arms_ok = arms_ok and ArmsDB.look("carbine") == "carbine" and ArmsDB.look("hand_cannon") == "hand_cannon" and ArmsDB.look("shotgun") == "shotgun" and Items.AMMO.carbine == "rifle" and Items.AMMO.hand_cannon == "shells"
	var w: Arms = player.weapon
	var models := 0
	for g in ["carbine", "hand_cannon"]:
		var m := w._build(g, [])
		models += 1 if m.get_child_count() > 0 else 0
		m.free()
	var pick := w._build_melee("war_pick")
	models += 1 if pick != null else 0
	if pick:
		pick.free()
	var glyphs := 0
	for it in WArms.FAR_STUFF:
		glyphs += 1 if Items.DB.has(it) and int(Items.DB[it].stack) == 40 else 0
	print("FARFORGED finds=%s forged=%s costs=%s kept=%d capped=%d plate=%s arms=%s models=%d glyphs=%d" % [finds, forged, costs, kept, capped, plate_ok, arms_ok, models, glyphs])
	get_tree().quit()


func debug_turn() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var was_lit: Array = lit.duplicate()
	lit = range(5)
	flags.erase("turned")
	var before := turned()
	_the_turn()
	var col := _turn_col != null or kraken.spot == Vector3.INF
	var host := great_host()
	lit = was_lit
	print("TURN before=%s after=%s col=%s host=%s" % [before, turned(), col, host])
	var home := player.global_position
	var out := {}
	for il in terrain.isles:
		if not WIsles.THEMES[il.key].has("land"):
			continue
		var land: String = WIsles.THEMES[il.key].land
		var hc: Vector2 = terrain.isle_heart(il)
		player.place(gpos(hc + Vector2(60, 0)) + Vector3(0, 0.5, 0), 0.0)
		await get_tree().create_timer(1.0).timeout
		var at := land_at(player.global_position)
		arms.wear.erase("cloak")
		arms.wear.erase("hands")
		var h0 := player.health
		await get_tree().create_timer(6.0).timeout
		var bites := player.health < h0
		var was_lost := lost
		arms.wear[WARMS_SLOT.get(land, "cloak")] = LAND_WARD[land][0]
		h0 = player.health
		await get_tree().create_timer(6.0).timeout
		out[land] = [at == land, bites if land == "frost" else was_lost if land == "steppe" else true, player.health >= h0 and not lost]
		arms.wear.erase(WARMS_SLOT.get(land, "cloak"))
	player.place(home, 0.0)
	print("TURN lands frost=%s steppe=%s" % [out.get("frost", []), out.get("steppe", [])])
	get_tree().quit()


## Test: the Lighthouse chain. Two lights on each lane to a far place, on open water; a pilgrim can
## stand on the rock; oil poured and the hold kept lights one; both on a lane make it safe from the
## deep; the Kelp Forest slows a boat's way.
func debug_lights() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var wet := lights.houses.filter(func(h): return terrain.is_water(h.pos.x, h.pos.z, 6.0)).size()
	print("LIGHTS houses=%d lanes=%d wet=%d kelp=%s" % [lights.houses.size(), lights.lanes.size(), wet, lights.kelp != Vector3.INF])
	var h0: Dictionary = lights.houses[0]
	player.place(h0.pos + Vector3(0, 2.0, 3.5), 0.0)
	await get_tree().create_timer(2.0).timeout
	var stands: bool = player.global_position.y > WIsles.SEA_Y + 0.2
	inv.add("oil", WLights.OIL)
	lights._touched(0)
	await get_tree().create_timer(0.5).timeout
	var poured := inv.count("oil") == 0 and lights._holding.has(0)
	lights._holding[0] = 1.0
	lights.host_tick()
	await get_tree().create_timer(0.5).timeout
	var one := lights.lit(0)
	var lane: String = h0.lane
	var mid: Vector2 = lights.lanes[lane][0].lerp(lights.lanes[lane][1], 0.5)
	var half_safe := lights.lane_safe(Vector3(mid.x, 0, mid.y))
	for i in lights.houses.size():
		if lights.houses[i].lane == lane and i != 0:
			_w_house(i, true)
	await get_tree().create_timer(0.3).timeout
	var safe := lights.lane_safe(Vector3(mid.x, 0, mid.y))
	var kelp_in := lights.in_kelp(lights.kelp)
	for i in lights.houses.size():
		flags.erase("house_%d" % i)
	print("LIGHTS stands=%s poured=%s one=%s half_safe=%s safe=%s kelp_in=%s" % [stands, poured, one, half_safe, safe, kelp_in])
	get_tree().quit()


## Test: the five great ones of the far lands. Each has a lair on its own isle, on level dry ground;
## each wakes with its own name and a learnable loop, and leaves its trophy, whose power is known.
func debug_farlairs() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var far := lairs.filter(func(l): return not WTerrain.BIOMES.has(str(l.land)))
	var level_ok := 0
	for l in far:
		if l.pos.y > WIsles.SEA_Y + 1.0 and terrain.normal_at(l.pos.x + 12.0, l.pos.z).y > 0.97 and terrain.normal_at(l.pos.x, l.pos.z - 12.0).y > 0.97:
			level_ok += 1
	var named := 0
	var trophies := 0
	for l in far:
		var b: String = l.boss
		var e := spawn_at(b, player.global_position + Vector3(0, 2, -20))
		if e and e.spec.name == LesserSpeeb.BOSSES[b].name and LesserSpeeb.PATTERNS.has(b):
			named += 1
		var t0 := inv.count("t_" + str(l.land))
		if e:
			e.die(false)
			_w_boss_down(b, player.global_position)
		await get_tree().create_timer(0.6).timeout
		if Items.POWERS.has("t_" + str(l.land)) and Items.DB.has("t_" + str(l.land)):
			trophies += 1
	print("FARLAIRS lairs=%d level=%d named=%d trophies=%d" % [far.size(), level_ok, named, trophies])
	get_tree().quit()


## Testing aid: the Grey Sea and its isles are there, the sea holds a swimmer up and tires them,
## and nothing rises out of open water.
func debug_sea() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var dry := 0
	for il in terrain.isles:
		var hp: Vector2 = terrain.isle_heart(il)
		if terrain.height_at(hp.x, hp.y) > WIsles.SEA_Y + 1.0:
			dry += 1
	var isle_nodes := nodes.filter(func(nd): return maxf(absf(nd.node.position.x), absf(nd.node.position.z)) > WPlaces.HALF).size()
	var isle_ruins := ruins.filter(func(r): return r.has("isle")).size()
	# Out between the coast and the first isle
	var il0: Dictionary = terrain.isles[0]
	var c0: Vector2 = il0.c
	var mid := c0 / maxf(absf(c0.x), absf(c0.y)) * (WPlaces.HALF + 60.0)
	var open := terrain.is_water(mid.x, mid.y, 5.0)
	print("SEA isles=%d dry=%d nodes=%d ruins=%d open=%s name=%s isle_name=%s" % [terrain.isles.size(), dry, isle_nodes, isle_ruins, open, terrain.region_name(mid.x, mid.y), terrain.region_name(terrain.isle_heart(il0).x, terrain.isle_heart(il0).y)])
	player.place(Vector3(mid.x, WIsles.SEA_Y + 0.5, mid.y), 0.0)
	await get_tree().create_timer(4.0).timeout
	var y: float = player.global_position.y
	var st0: float = player.stamina
	print("SEA swimming=%s afloat=%s y=%.1f" % [player.swimming, absf(y - (WIsles.SEA_Y - 1.3)) < 1.2, y])
	await get_tree().create_timer(3.0).timeout
	print("SEA tires=%s" % [player.stamina < st0])
	var e := _spawn_one("rusher", player.global_position, 4.0, 20.0)
	print("SEA spawn_in_water=%s" % [e != null])
	get_tree().quit()


## Testing aid: a raft is launched from the shore, boarded, paddled out and stepped off; a sloop
## with the book runs under sail; a wrecked boat throws its crew in the water.
func debug_boat() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var il0: Dictionary = terrain.isles[0]
	var c0: Vector2 = il0.c
	var dir2 := c0 / maxf(absf(c0.x), absf(c0.y))
	# The coast is ragged, with bays: walk in from the open sea to the first dry ground
	var shore := dir2 * 1700.0
	for k in 1400:
		var q := dir2 * (1000.0 + k * 1.0)
		var wet := true
		for j in 6:
			var r := q + dir2 * j * 6.0
			if terrain.height_at(r.x, r.y) >= WIsles.SEA_Y + 0.6:
				wet = false
				break
		if wet:
			shore = q
			break
	# An earlier check in the same world may have left us riding or aboard
	if player.mount:
		dismount()
	if player.vessel != null and is_instance_valid(player.vessel):
		_leave_boat(player.vessel)
	_debug_room()
	player.place(gpos(shore - dir2 * 3.0) + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	inv.add("raft", 1)
	var launched := launch_boat("raft")
	await get_tree().create_timer(0.5).timeout
	var b: WBoat = boats.values()[0] if not boats.is_empty() else null
	print("BOAT launched=%s boats=%d left_pack=%d" % [launched, boats.size(), inv.count("raft")])
	if b == null:
		get_tree().quit()
		return
	boat_used(b)
	await get_tree().create_timer(0.5).timeout
	print("BOAT aboard=%s helm=%s" % [player.vessel == b, b.pilot() == Net.me()])
	# Face out to sea and paddle
	b.yaw = atan2(dir2.x, dir2.y)
	var p0 := b.global_position
	Input.action_press("move_forward")
	await get_tree().create_timer(4.0).timeout
	Input.action_release("move_forward")
	var moved := b.global_position.distance_to(p0)
	print("BOAT moved=%.1f carried=%s" % [moved, player.global_position.distance_to(b.global_position) < 3.0])
	boat_used(b)
	await get_tree().create_timer(0.5).timeout
	print("BOAT off=%s riders=%d" % [player.vessel == null, b.riders.size()])
	# A sloop wants its book; under full sail before the wind it runs fast
	var known_before := flags.has("book_ship")
	flags["book_ship"] = true
	_w_boat(99, "sloop", b.global_position + Vector3(dir2.x, 0, dir2.y) * 12.0, atan2(dir2.x, dir2.y), 420.0)
	var s: WBoat = boats[99]
	boat_used(s)
	await get_tree().create_timer(0.3).timeout
	sea.wind = 1.0
	sea.wind_ang = atan2(dir2.y, dir2.x)
	Input.action_press("move_forward")
	await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().physics_frame
	Input.action_press("move_forward")
	await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().create_timer(6.0).timeout
	print("BOAT sail=%d sloop_speed=%.1f book_gated=%s" % [s.sail, s.speed, not known_before])
	hurt_boat(s, 9999.0)
	await get_tree().create_timer(0.5).timeout
	print("BOAT wrecked=%s thrown=%s" % [not boats.has(99), player.vessel == null])
	get_tree().quit()


## Testing aid: the seasons set the length of the night; salt frost bites the thinly dressed by
## night away from a fire, and an ash storm chokes one with an uncovered face.
## Testing aid: the systems are shown as their land needs them. A new world has none; the clock hides
## the season until the seasons are reached; a stage is shown once and kept; an older world catches up.
func debug_stages() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for k in STAGES:
		flags.erase("stage_" + k)
	var none := true
	for k in STAGES:
		none = none and not staged(k)
	var hid := weather.label(false).find(str(weather.season().name)) < 0 and weather.label(true).find(str(weather.season().name)) >= 0
	reach_stage("trades")
	await get_tree().create_timer(0.3).timeout
	var once := staged("trades") and not staged("seasons")
	_w_stage("trades")
	var d0 := day
	day = WWeather.SEASON_DAYS + 1
	_stages_catch_up()
	var caught := staged("seasons") and staged("dread")
	day = d0
	for k in STAGES:
		flags.erase("stage_" + k)
	print("STAGES none=%s hid=%s once=%s caught=%s" % [none, hid, once, caught])
	get_tree().quit()


## Testing aid: one music director in the waste, on its own Music line. Night asks for the night
## piece, a town for the town's, a great one near for its loop; a beacon's swell plays over all.
func debug_music() -> void:
	while not ready_world or music == null:
		await get_tree().create_timer(1.0).timeout
	var all := true
	for k in WMusic.PIECES:
		all = all and WMusic.stream_of(k) != null
	var bus := AudioServer.get_bus_index("Music") >= 0
	player.global_position = gpos(WPlaces.spos("cinderwick")) + Vector3(150, 1, 0)
	await get_tree().create_timer(0.2).timeout
	var n0 := night
	night = true
	var at_night := music.want()
	_w_raid(player.global_position + Vector3(20, 0, 0))
	var raid_m := music.want()
	raid_t = 0.0
	night = n0
	player.global_position = gpos(WPlaces.spos("cinderwick")) + Vector3(0, 1, 0)
	await get_tree().create_timer(0.2).timeout
	var in_town := music.want()
	# A town the night has come to: its own piece, until the bell stops
	night = true
	towns.wall_at["cinderwick"] = nights
	var wall_m := music.want()
	towns.on_shared("wall_quiet", ["cinderwick"])
	var wall_after := music.want()
	night = n0
	var e := spawn_at("rusher", player.global_position + Vector3(6, 0.5, 0))
	e.boss = "test"
	var great := music.want()
	e.boss = ""
	e.die(false)
	music.beacon_swell()
	await get_tree().create_timer(1.5).timeout
	print("MUSIC all=%s bus=%s night=%s town=%s great=%s swell=%s old_loop=%s raid=%s wall=%s after=%s" % [all, bus, at_night, in_town, great, music.now == "swell", _music == null, raid_m, wall_m, wall_after])
	get_tree().quit()


## Testing aid: a friend's guard, raised just now and facing the foe, turns its blow on the host's side;
## facing away, or raised long ago, it does not.
func debug_friendparry() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var c := Companion.new()
	c.peer_id = 77
	add_child(c)
	c.global_position = player.global_position + Vector3(30, 0, 0)
	c.set("_yaw", 0.0)   # looking toward -z
	var foe := c.global_position + Vector3(0, 0, -2)
	_w_guard_up(77)
	var turned_ok := friend_guarded(c, foe)
	var behind := not friend_guarded(c, c.global_position + Vector3(0, 0, 2))
	guard_up[77] = Time.get_ticks_msec() - 2000
	var stale := not friend_guarded(c, foe)
	c.queue_free()
	print("FRIENDPARRY turned=%s behind=%s stale=%s" % [turned_ok, behind, stale])
	get_tree().quit()


## Testing aid: two spend the same chest at once; the host finds it short and the late one pays from the pack.
func debug_spendshort() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var had := inv.count("scrap")
	inv.take("scrap", had)
	inv.add("scrap", 3)
	containers["test_short"] = [["scrap", 2], null, null]
	_rq_spend(Net.me(), ["test_short"], "scrap", 5)
	var emptied: bool = containers["test_short"][0] == null
	var paid := inv.count("scrap") == 0
	containers.erase("test_short")
	inv.add("scrap", had)
	print("SPENDSHORT emptied=%s paid=%s" % [emptied, paid])
	get_tree().quit()


func debug_weather() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var frost_day := 1 + WWeather.SEASON_DAYS * 3
	day = frost_day
	var long_night := weather.dusk() < 19.0 and weather.dawn() > 6.0
	day = 1
	var thaw := weather.dusk() == 20.0
	day = frost_day
	clock = 23.0
	night = true
	# Out in the open, well past the gentle lands about the start
	for r in ruins:
		if Vector2(r.pos.x, r.pos.z).distance_to(WPlaces.start) > 700.0 and not r.has("isle") and settlement_at(r.pos, 60.0) == "":
			player.global_position = r.pos + Vector3(20, 0.5, 0)
			player.global_position.y = terrain.height_at(player.global_position.x, player.global_position.z) + 0.5
			break
	await get_tree().create_timer(0.5).timeout
	arms.wear = {}
	_w_weather("frost", 600.0, 0.0)
	weather.k = 1.0
	var cold := weather.hardship(player.global_position) != ""
	arms.wear = {"body": "fur_coat"}
	var warm := weather.hardship(player.global_position) == ""
	arms.wear = {}
	_w_weather("ashstorm", 600.0, 0.0)
	weather.k = 1.0
	var choke := weather.hardship(player.global_position) != ""
	arms.wear = {"neck": "scarf"}
	var covered := weather.hardship(player.global_position) == ""
	arms.wear = {}
	player.health = 100.0
	weather._hurt_t = 0.0
	await get_tree().create_timer(0.3).timeout
	var hurt := player.health < 100.0
	var swell := sea.swell
	print("WEATHER long_night=%s thaw=%s cold=%s warm=%s choke=%s covered=%s hurt=%s label=%s" % [long_night, thaw, cold, warm, choke, covered, hurt, weather.label()])
	_w_weather("gale", 600.0, 0.0)
	weather.k = 1.0
	await get_tree().create_timer(0.2).timeout
	print("WEATHER gale_swell=%s" % [sea.swell > swell])
	get_tree().quit()


## Testing aid: an isle's heart keeps its book; the waste's ruins turn up the Shipwright's Folio
## first; reading teaches a recipe; a known book cannot be read twice.
func debug_books() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(8)
	# Start from a fellowship that has read nothing (earlier checks may have read some)
	for bk in Items.LAND_BOOKS + Items.ISLE_BOOKS.values() + ["book_ship", "book_longboat"]:
		flags.erase(bk)
		flags.erase("found_" + bk)
	var cid := "isle_hrafn_0"
	containers.erase(cid)
	_rq_open(Net.me(), cid)
	await get_tree().create_timer(0.3).timeout
	var bag := Inventory.new(14)
	bag.from_data(containers.get(cid, {}))
	var isle_book := bag.count("book_saga") == 1
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	var first := ""
	for i in 200:
		first = _book_for("r3_0", rr)
		if first != "":
			break
	var hidden := not _recipe_shown("sloop")
	inv.add("book_ship", 1)
	var read := read_book("book_ship")
	await get_tree().create_timer(0.2).timeout
	var shown := _recipe_shown("sloop")
	inv.add("book_ship", 1)
	var again := read_book("book_ship")
	print("BOOKS isle=%s first=%s hidden=%s read=%s shown=%s again=%s" % [isle_book, first, hidden, read, shown, again])
	get_tree().quit()


## Testing aid: far out on open water a Grey Wyrm comes up after a boat, and its bites hurt the boat.
## Testing aid: the deep. A lit sloop far out at night draws the Lamp-Eater; a doused one does not;
## the grey ship comes, can be boarded, its watch stands up, and it is gone at dawn.
func debug_deep() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var spot := Vector3.INF
	for k in 72:
		var a := TAU * k / 72.0
		var d := Vector2(cos(a), sin(a))
		d /= maxf(absf(d.x), absf(d.y))
		var q := d * 2700.0
		var p := Vector3(q.x, WIsles.SEA_Y, q.y)
		if terrain.is_water(p.x, p.z, 6.0) and sea.open_water(p, 240.0) >= 160.0:
			spot = p
			break
	if spot == Vector3.INF:
		print("DEEP no open water")
		get_tree().quit()
		return
	_w_boat(78, "sloop", spot, 0.0, 420.0)
	var b: WBoat = boats[78]
	player.place(spot + Vector3(0, 1, 0), 0.0)
	boat_used(b)
	await get_tree().create_timer(0.5).timeout
	night = true
	nights = 3
	weather.kind = "clear"
	# Doused: nothing comes
	_w_boat_lamp(78, false)
	for i in 40:
		deep._lamp_watch()
	var dark_safe := not enemies.any(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "lampeater")
	_w_boat_lamp(78, true)
	var rose := false
	for i in 80:
		deep._lamp_watch()
		if enemies.any(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "lampeater"):
			rose = true
			break
	for i in 200:
		deep._fleet_watch()
		if is_instance_valid(deep.fleet):
			break
		deep._fleet_night = -1
	await get_tree().create_timer(1.0).timeout
	var sailed := is_instance_valid(deep.fleet)
	var crate := sailed and crates.has(deep.fleet_crate)
	if sailed:
		deep.board()
	await get_tree().create_timer(1.0).timeout
	var aboard := sailed and player.global_position.distance_to(deep.fleet_deck) < 3.0 and player.vessel == null
	deep._crew_watch()
	var crew := enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and x.kind in ["vigil", "saltbone", "warden"] and x.global_position.distance_to(deep.fleet_deck) < 15.0).size()
	await get_tree().create_timer(2.0).timeout
	var stood := player.global_position.y > deep.fleet_deck.y - 2.0 if sailed else false
	night = false
	deep._t = 0.0
	deep.host_tick(0.1)
	await get_tree().create_timer(0.5).timeout
	var gone := not is_instance_valid(deep.fleet) and not crates.has("fleet_%d" % day)
	var eater_gone := not enemies.any(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "lampeater")
	print("DEEP dark_safe=%s rose=%s sailed=%s crate=%s aboard=%s crew=%d stood=%s gone=%s eater_gone=%s" % [dark_safe, rose, sailed, crate, aboard, crew, stood, gone, eater_gone])
	get_tree().quit()


## Testing aid: the Drowned Fleet's ships. Grey sails come by name, the first not yet found first; the hold
## gives up that ship's keepsake once (flagged, told, in the journal), the next night the next ship sails, and
## once all are found any of them may come, with nothing more in its hold.
func debug_fleet() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var spot := Vector3.INF
	for k in 72:
		var a := TAU * k / 72.0
		var d := Vector2(cos(a), sin(a))
		d /= maxf(absf(d.x), absf(d.y))
		var q := d * 2700.0
		var p := Vector3(q.x, WIsles.SEA_Y, q.y)
		if terrain.is_water(p.x, p.z, 6.0) and sea.open_water(p, 240.0) >= 160.0 and not lights.lane_safe(p):
			spot = p
			break
	if spot == Vector3.INF:
		print("FLEET no open water")
		get_tree().quit()
		return
	_w_boat(79, "sloop", spot, 0.0, 420.0)
	player.place(spot + Vector3(0, 1, 0), 0.0)
	boat_used(boats[79])
	await get_tree().create_timer(0.5).timeout
	night = true
	nights = 3
	weather.kind = "clear"
	var sail := func() -> bool:
		for i in 400:
			deep._fleet_watch()
			if is_instance_valid(deep.fleet):
				return true
			deep._fleet_night = -1
		return false
	var first: bool = sail.call() and deep.ship == 0
	var crate := deep.fleet_crate
	var named := first and str(deep.fleet.find_children("*", "Label3D", true, false)[0].text).begins_with(WDeep.SHIPS[0][0])
	_rq_open(Net.me(), crate)
	await get_tree().create_timer(0.3).timeout
	var bag := Inventory.new(14)
	bag.from_data(containers.get(crate, {}))
	var kept: bool = bag.count("fleetfind_0") == 1 and flags.has("found_fleetfind_0")
	_rq_open(Net.me(), crate)
	await get_tree().create_timer(0.3).timeout
	bag.from_data(containers.get(crate, {}))
	var once: bool = bag.count("fleetfind_0") == 1 and deep.ship_find(crate) == ""
	var journal := finds_journal().contains("Ships of the Drowned Fleet:  1 of %d" % WDeep.SHIPS.size())
	# Dawn: gone; the next night the next ship sails
	night = false
	deep._t = 0.0
	deep.host_tick(0.1)
	await get_tree().create_timer(0.3).timeout
	var gone := not is_instance_valid(deep.fleet)
	night = true
	nights = 4
	var second: bool = sail.call() and deep.ship == 1 and deep.ship_find(deep.fleet_crate) == "fleetfind_1"
	# All found: any ship may come, and its hold has no keepsake
	for sh in WDeep.SHIPS:
		flags["found_" + str(sh[1])] = true
	deep.clear_fleet()
	nights = 5
	var any: bool = sail.call() and deep.ship >= 0 and deep.ship < WDeep.SHIPS.size() and deep.ship_find(deep.fleet_crate) == ""
	var whole := deep.ships_found() == WDeep.SHIPS.size()
	var items_ok := WDeep.SHIPS.all(func(sh): return Items.DB.has(sh[1]) and Items.DB[sh[1]].kind == "trinket")
	var all := first and named and kept and once and journal and gone and second and any and whole and items_ok
	print("FLEET all=%s first=%s named=%s kept=%s once=%s journal=%s gone=%s second=%s any=%s whole=%s items=%s" % [all, first, named, kept, once, journal, gone, second, any, whole, items_ok])
	get_tree().quit()


## Testing aid: a deep vault. Down the stair, each room wakes and its gate opens when quiet; the keeper's
## fall gives a share where you stand and the vault goes quiet around you (card, white candles, light at the
## altar); the light brings you up, the rooms are let go, and the vault sleeps for days.
func debug_vault() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room()
	var id := ""
	var count := 0
	var b8: Vector2 = WPlaces.bpos(8)
	for r in ruins:
		if r.kind == "vault" and not r.has("isle") and Vector2(r.pos.x, r.pos.z).distance_to(b8) >= 200.0:
			count += 1
			if id == "":
				id = r.id
	vaults.go_down(id)
	await get_tree().create_timer(1.0).timeout
	var down := vaults.inside(id, player.global_position)
	var rooms: int = vaults.built[id].rooms.size() if vaults.built.has(id) else 0
	var coins := inv.count("coin")
	var gates := 0
	var wound := false
	for i in 240:
		await get_tree().create_timer(0.5).timeout
		var st: Dictionary = vaults.state.get(id, {})
		if vaults.built.has(id) and not st.is_empty():
			# Walk on to the next room once its gate is open
			var rm: Array = vaults.built[id].rooms[mini(int(st.room), rooms - 1)]
			if st.has("wind"):
				# Alone at one winch: the keeper's gate rises, slowly
				wound = true
				var wp: Vector3 = vaults.origin(id) + vaults.built[id].winches[0]
				if player.global_position.distance_to(wp + Vector3(0, 1.0, 0)) > 1.5:
					player.place(wp + Vector3(0.8, 1.0, 0), 0.0)
			elif player.global_position.distance_to(vaults.at(id, 0, 1.0, rm[0])) > 4.0:
				player.place(vaults.at(id, 0, 1.0, rm[0]), 0.0)
			gates = int(flags.get("vault_open_" + id, gates))
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.is_alive() and vaults.inside(id, e.global_position) and i % 4 == 3:
				e.hurt(999999.0, Vector3.FORWARD)
		if flags.has("vault_done_" + id):
			break
	await get_tree().create_timer(1.5).timeout
	var cleared := flags.has("vault_done_" + id)
	var share := inv.count("coin") > coins
	# The vault goes quiet around those below: no one is lifted out, the card is up, the candles burn white,
	# the gates are gone and light falls before the altar with the way out in it
	var stayed: bool = vaults.inside(id, player.global_position) and vaults.built.has(id)
	var card: bool = hud.card_box.modulate.a > 0.05 and hud.card_num.text == "The vault is quiet"
	var holder: Node3D = vaults.built[id].holder if vaults.built.has(id) else null
	var beam: Node = holder.find_child("QuietLight", false, false) if holder else null
	var white := false
	var shut := 0
	if holder:
		await get_tree().create_timer(3.0).timeout
		for l in holder.find_children("*", "OmniLight3D", false, false):
			white = white or (l as OmniLight3D).light_color.b > 0.8
		shut = vaults.built[id].gates.filter(func(g): return g != null and is_instance_valid(g)).size()
	var way := false
	for a in get_children():
		if a is Area3D and str(a.get_meta("prompt", "")) == "Climb out into the light" and holder \
				and a.global_position.distance_to(beam.global_position) < 5.0:
			way = true
	# Nothing wakes in it again while it is quiet
	await get_tree().create_timer(2.5).timeout
	var still: bool = vaults.state.is_empty() and enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and vaults.inside(id, e.global_position)).is_empty()
	var lit: bool = beam != null
	var quiet: bool = stayed and card and lit and white and shut == 0 and way and still
	# Up by the light: out on the waste, and the rooms let go once no one is below
	await vaults.go_up(id)
	await get_tree().create_timer(2.5).timeout
	var up: bool = not vaults.inside(id, player.global_position) and player.global_position.y > vaults.DEPTH + 60.0
	var let_go: bool = not vaults.built.has(id) and not is_instance_valid(holder)
	vaults.go_down(id)
	await get_tree().create_timer(0.5).timeout
	var sleeps: bool = player.global_position.y > vaults.DEPTH + 60.0
	print("VAULT quiet=%s stayed=%s card=%s beam=%s white=%s shut=%d way=%s still=%s let_go=%s" % [quiet, stayed, card, lit, white, shut, way, still, let_go])
	print("VAULT count=%d down=%s rooms=%d gates=%d cleared=%s share=%s up=%s sleeps=%s wound=%s" % [count, down, rooms, gates, cleared, share, up, sleeps and let_go, wound])
	get_tree().quit()


## Testing aid: where the cast-out wake is always the Ash Plains and the gentlest, and it grows harder going out.
func debug_home() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var st: Vector2 = WPlaces.start
	var ash := 0
	var n := 0
	for k in 64:
		var a := k * TAU / 64.0
		for rd in [0.0, 120.0, 250.0, 330.0]:
			var q: Vector2 = st + Vector2(cos(a), sin(a)) * rd
			n += 1
			if terrain.biome_name(q.x, q.y) == "ash":
				ash += 1
	var forms_ok := true
	for k in 20:
		var q := st + Vector2(randf_range(-300, 300), randf_range(-300, 300))
		for f in forms_at(Vector3(q.x, 0, q.y)):
			if not f in GENTLE_FORMS:
				forms_ok = false
	var tiers := []
	for rd in [100.0, 700.0, 1300.0, 1900.0]:
		var q: Vector2 = st + (Vector2.ZERO - st).normalized() * rd if st.length() > 1.0 else Vector2(rd, 0)
		tiers.append(tier_at(Vector3(q.x, 0, q.y)))
	var kinds := {}
	for k in 400:
		var q := Vector2(randf_range(-1700, 1700), randf_range(-1700, 1700))
		kinds[terrain.biome_name(q.x, q.y)] = true
	# No land sends a form beyond its danger; the worst only far out
	var tiered := true
	var worst := {}
	for k in 600:
		var q := Vector3(randf_range(-2600, 2600), 0, randf_range(-2600, 2600))
		var t := tier_at(q)
		for f in forms_at(q):
			if int(LesserSpeeb.FORM_TIER.get(f, 1)) > t:
				tiered = false
			worst[f] = mini(int(worst.get(f, 9)), t)
	print("HOME gen=%d ash=%d/%d gentle_forms=%s tiers=%s lands=%d tiered=%s knight_from=%d" % [world_gen, ash, n, forms_ok, tiers, kinds.size(), tiered, int(worst.get("knight", 0))])
	get_tree().quit()


## Testing aid: the new blades strike as they should, and the flamethrower burns a crowd.
func debug_newarms() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var wpn: Arms = player.weapon
	var out := {}
	for id in ["knife", "sword", "battle_axe", "glaive"]:
		arms.blades.append(id)
		arms.melee = id
		rearm()
		wpn.draw_blade()
		await get_tree().create_timer(0.3).timeout
		# Three in a row before the pilgrim: the wide swing takes them all, the narrow one fewer
		var foes := []
		var f: Vector3 = -player.global_transform.basis.z
		var side: Vector3 = player.global_transform.basis.x
		for k in 3:
			var e := spawn_at("rusher", player.global_position + f * 2.0 + side * (k - 1) * 1.3 + Vector3(0, 0.5, 0))
			e._attack_cd = 99.0
			e.hp = 2000.0
			e.set_meta("raid", true)
			foes.append(e)
		await get_tree().create_timer(0.3).timeout
		player.stamina = 100.0
		wpn._melee_cool = 0.0
		wpn._swing = 0.0
		wpn.strike(false)
		await get_tree().create_timer(0.8).timeout
		var hit := 0
		var most := 0.0
		for e in foes:
			if not is_instance_valid(e):
				continue
			if 2000.0 - e.hp > 0.5:
				hit += 1
			most = maxf(most, 2000.0 - e.hp)
			e.die(false)
		out[id] = [hit, int(most)]
	# The flamethrower: a crowd before it burns, and the ground is left alight
	arms.owned.append("flamer")
	arms.primary = "flamer"
	rearm()
	wpn.draw_gun(0)
	await get_tree().create_timer(0.6).timeout
	var crowd := []
	var fw: Vector3 = -player.global_transform.basis.z
	for k in 4:
		var e := spawn_at("rusher", player.global_position + fw * (4.0 + k * 1.2) + player.global_transform.basis.x * (k % 2 - 0.5) + Vector3(0, 0.5, 0))
		e._attack_cd = 99.0
		e.hp = 2000.0
		e.set_meta("raid", true)
		crowd.append(e)
	await get_tree().create_timer(0.3).timeout
	player.pitch = -0.05
	for k in 30:
		wpn._cool = 0.0
		wpn._try_fire()
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	var burnt := 0
	for e in crowd:
		if is_instance_valid(e) and 2000.0 - e.hp > 20.0:
			burnt += 1
	var jets := 0
	for c in get_children():
		if c is CPUParticles3D and c.one_shot:
			jets += 1
	var fuel_ok: bool = Items.AMMO.get("flamer", "") == "fuel" and Items.DB.has("fuel")
	print("NEWARMS knife=%s sword=%s axe=%s glaive=%s flamer_burnt=%d/4 jets=%s fuel=%s" % [out.knife, out.sword, out.battle_axe, out.glaive, burnt, jets > 0, fuel_ok])
	get_tree().quit()


## Testing aid: the playtest menu opens, jumps to each land, and its tools work.
func debug_dev() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	ui.open_dev()
	await get_tree().process_frame
	var opened: bool = ui._panel_name == "dev"
	var buttons: int = ui._body.find_children("*", "Button", true, false).size()
	ui.close_all()
	var reached := 0
	for l in WDev.LANDS:
		var at: Vector3 = dev.spot_in(l[0])
		if at == Vector3.INF:
			continue
		dev.go(at)
		await get_tree().create_timer(0.3).timeout
		if land_at(player.global_position) == l[0]:
			reached += 1
	dev.god = true
	var hp: float = player.health
	damage_player(50.0, player.global_position + Vector3(2, 0, 0))
	var unharmed: bool = player.health >= hp
	dev.god = false
	var spawned := dev.spawn_tier(4)
	await get_tree().create_timer(0.5).timeout
	var killed := dev.kill_near()
	dev.give_arms()
	var all_arms: bool = arms.owned.size() == ArmsDB.GUNS.size() and arms.blades.size() == ArmsDB.MELEE.size()
	dev.toggle_fast()
	_needs_tick(0.01)
	var fast: bool = player.run_speed > 9.0
	dev.toggle_fast()
	dev.set_hour(0.5)
	print("DEV opened=%s buttons=%d lands=%d/6 unharmed=%s spawned=%d killed=%d all_arms=%s fast=%s where=%s" % [opened, buttons, reached, unharmed, spawned, killed, all_arms, fast, dev.where()])
	get_tree().quit()


## Testing aid: tasting, brewing and drinking, and the draughts' effects.
func debug_brew() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(14)
	for id in WAlchemy.INGREDIENTS:
		inv.add(id, 4)
	inv.add("salt", 20)
	var first := alchemy.taste("herb")
	var again := alchemy.taste("herb")
	var third := alchemy.taste("herb")
	var sour := alchemy.brew("herb", "bone")
	var got := alchemy.brew("bone", "tar")
	var have: int = inv.count("brew_keen")
	var learned: bool = alchemy.knows("tar", "keen") and alchemy.knows("bone", "keen")
	var dm0: float = player.weapon.damage_mult
	alchemy.drink("brew_keen")
	var dm1: float = player.weapon.damage_mult
	alchemy.brew("salt_crystal", "bone")
	alchemy.drink("brew_ward")
	player.health = player.max_health
	var h0: float = player.health
	damage_player(40.0, player.global_position + Vector3(3, 0, 0))
	var warded: float = h0 - player.health
	alchemy.active.erase("ward")
	player.health = player.max_health
	damage_player(40.0, player.global_position + Vector3(3, 0, 0))
	var bare: float = player.max_health - player.health
	alchemy.brew("tar", "heartwood")
	alchemy.drink("brew_fireskin")
	_burn = 0.0
	afflict("burn", 5.0)
	var fireproof: bool = _burn <= 0.0
	var kept: Dictionary = char_data().brews
	alchemy.from_data(JSON.parse_string(JSON.stringify(kept)))
	ui.open_brew()
	await get_tree().process_frame
	var panel_ok: bool = ui._panel_name == "brew"
	ui.close_all()
	print("BREW first=%s again=%s third=%s sour=%s got=%s have=%d learned=%s keener=%s ward=%s fireproof=%s kept=%s panel=%s" % [first, again, third, sour == "", got, have, learned, dm1 > dm0 * 1.1, warded < bare * 0.85, fireproof, alchemy.knows("tar", "keen") and alchemy.on("keen"), panel_ok])
	get_tree().quit()


## Testing aid: ale brewed at a fire, drunk from the pack; the blood takes it in slowly and burns it off; the stages
## sway the view and the aim, numb a blow, ease the dread; too much and one stumbles, is sick, passes out; a hangover
## after; and it all keeps with the character.
func debug_ale() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(14)
	inv.add("grain", 30)
	inv.add("herb", 6)
	inv.add("tuber", 4)
	inv.add("salt", 10)
	inv.add("heartwood", 2)
	var brewed := 0
	for id in WAlchemy.ALES:
		if alchemy.brew_ale(id):
			brewed += 1
	var bottles: int = inv.count("ale_bloom") + inv.count("ale_dark") + inv.count("ale_shore") + inv.count("ale_heartwood")
	inv.take("grain", inv.count("grain"))
	var cant: bool = not alchemy.can_brew_ale("ale_bloom") and not alchemy.brew_ale("ale_bloom")
	alchemy.drink("ale_bloom")
	var slow: bool = alchemy.drunk < 0.02 and alchemy.belly > 0.1   # in the belly first
	alchemy.tick(30.0)
	var tipsy: String = alchemy.stage()
	var kick0: float = alchemy.kick_mult()
	var h0 := alchemy.harm_mult()
	alchemy.belly += 0.4
	for i in 60:
		alchemy.tick(1.0)
	var drunk_st: String = alchemy.stage()
	var swayed: bool = player.drunk > 0.1 and alchemy.kick_mult() > kick0 + 0.1
	var numb: bool = alchemy.harm_mult() < h0
	var dm: float = alchemy.dread_mult()
	alchemy.drunk = 0.8
	alchemy._stumble_t = 0.0
	alchemy._sick_t = 0.0
	var s0: int = alchemy.stumbles + alchemy.sicks
	for i in 40:
		alchemy.tick(0.5)
	var rough: bool = alchemy.stumbles + alchemy.sicks > s0
	alchemy.drunk = 1.05
	alchemy.tick(0.1)
	var out: bool = player.input_locked
	for i in 20:
		alchemy.tick(0.5)
	var woke: bool = not player.input_locked and alchemy.drunk < 1.0
	var kept: Dictionary = char_data().brews
	alchemy.from_data(JSON.parse_string(JSON.stringify(kept)))
	var kept_ok: bool = absf(alchemy.drunk - float(kept.drunk)) < 0.001
	alchemy.belly = 0.0
	for i in 130:
		alchemy.tick(5.0)
	var hung: bool = alchemy.hangover > 0.0 and alchemy.drunk == 0.0
	var sober: bool = player.drunk == 0.0
	ui.open_brew("ale")
	await get_tree().process_frame
	var panel_ok: bool = ui._panel_name == "brew"
	ui.close_all()
	print("ALE brewed=%d bottles=%d cant=%s slow=%s tipsy=%s drunk=%s swayed=%s numb=%s dread=%.2f rough=%s out=%s woke=%s kept=%s hung=%s sober=%s panel=%s" % [brewed, bottles, cant, slow, tipsy, drunk_st, swayed, numb, dm, rough, out, woke, kept_ok, hung, sober, panel_ok])
	get_tree().quit()


## Testing aid: dread rises in the open dark, slower by lantern, falls by a fire, and draws things.
func debug_dread() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var spot: Vector3 = dev.spot_in("salt")
	dev.go(spot)
	await get_tree().create_timer(0.5).timeout
	dev.set_hour(0.5)
	await get_tree().create_timer(2.0).timeout
	dread.level = 0.0
	dread.local_tick(30.0)
	var dark: float = dread.level
	player.relics.lantern_lit = true
	dread.level = 0.0
	dread.local_tick(30.0)
	var lamp: float = dread.level
	player.relics.lantern_lit = false
	var before := enemies.size()
	dread.level = 90.0
	dread._t = 0.0
	dread.local_tick(0.1)
	await get_tree().create_timer(0.5).timeout
	var drawn: bool = enemies.size() > before
	builder._rq_build(1, "campfire", gpos(Vector2(player.global_position.x + 2.0, player.global_position.z)), 0.0)
	await get_tree().create_timer(0.3).timeout
	for pid in pieces:
		if pieces[pid].kind == "campfire":
			add_wood(pid)
	dread.level = 80.0
	dread.local_tick(10.0)
	var fire: float = dread.level
	night = false
	dread.local_tick(30.0)
	print("DREAD dark=%.0f lamp=%.0f drawn=%s by_fire=%.0f day=%.0f" % [dark, lamp, drawn, fire, dread.level])
	get_tree().quit()


## Testing aid: a snug base with spare beds draws settlers, who bring goods and keep fires.
## Testing aid: the frame meter shows numbers.
func debug_meter() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.toggle_meter()
	await get_tree().create_timer(2.0).timeout
	print("METER shown=%s text=%s" % [dev._meter.visible, dev._meter.text.replace("\n", " | ")])
	get_tree().quit()


## Testing aid: the thirteen forms of the far lands. Each stands up with its name and way; then the ways
## themselves: a band comes with its singer, a Flicker goes and comes back, a vent wakes when near, a husk
## splits, a thief robs and gives back, ravens blind, rime freezes, a heavy blow breaks glass, the hidden
## cannot be struck, and a stampede fades.
func debug_newforms() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(0.5).timeout
	var pp: Vector3 = player.global_position
	var made := 0
	var named := 0
	for i in WDev.NEW_FORMS.size():
		var k: String = WDev.NEW_FORMS[i]
		var a := TAU * i / WDev.NEW_FORMS.size()
		var e = spawn_at(k, gpos(Vector2(pp.x + cos(a) * 60.0, pp.z + sin(a) * 60.0)) + Vector3(0, 1, 0))
		if e and is_instance_valid(e) and e.is_alive():
			made += 1
			if e._name_l == null or e._name_l.text.contains(str(LesserSpeeb.VARIANTS[k].name)):
				named += 1
	await get_tree().create_timer(0.6).timeout
	var choirs := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.variant == "dust_choir":
			choirs += 1
	dev.kill_near()
	await get_tree().create_timer(0.3).timeout
	# The Flicker: hunting, it goes out of the world and comes back
	var f = spawn_at("flicker", pp + Vector3(6, 1, 0))
	await get_tree().create_timer(0.2).timeout
	f.mind = "hunt"
	f.set_meta("trait_t", 0.05)
	await get_tree().create_timer(0.3).timeout
	var went: bool = f.hidden
	var struck_hidden: bool = f.hurt(10.0, Vector3.FORWARD)
	await get_tree().create_timer(2.6).timeout
	var back: bool = not f.hidden and f.is_alive()
	f.die(false)
	# The Geyser Wight: in the ground until you are near, then steam
	var g = spawn_at("geyser_wight", pp + Vector3(20, 1, 0))
	await get_tree().create_timer(0.3).timeout
	var vent_hid: bool = g.hidden
	g.global_position = pp + Vector3(5, 1, 0)
	await get_tree().create_timer(0.3).timeout
	var vent_up: bool = not g.hidden
	g.die(false)
	# The Glass Husk: slain, two more; a blunt blow bites harder than a blade
	var h = spawn_at("glass_husk", pp + Vector3(0, 1, 12))
	await get_tree().create_timer(0.2).timeout
	h.max_hp = 100000.0
	h.hp = h.max_hp
	LesserSpeeb.harm_kind = "blade"
	h.hurt(100.0, Vector3.FORWARD)
	var by_blade: float = h.max_hp - h.hp
	h.hp = h.max_hp
	LesserSpeeb.harm_kind = "blunt"
	h.hurt(100.0, Vector3.FORWARD)
	var by_blunt: float = h.max_hp - h.hp
	LesserSpeeb.harm_kind = ""
	var before := enemies.filter(func(o): return is_instance_valid(o) and o.is_alive() and o.variant == "glass_husk").size()
	h.die(true)
	await get_tree().create_timer(0.5).timeout
	var shards := enemies.filter(func(o): return is_instance_valid(o) and o.is_alive() and o.variant == "glass_husk" and o.has_meta("shard")).size()
	dev.kill_near()
	# The Archivist's Hand: a quarter of the rounds, back when it falls
	var gun: String = player.weapon.gun()
	var ammo_id: String = Items.AMMO.get(gun, "")
	var robbed := 0
	var returned := false
	if ammo_id != "":
		inv.add(ammo_id, 40)
		var had := inv.count(ammo_id)
		var t = spawn_at("archivist_hand", pp + Vector3(3, 1, 0))
		await get_tree().create_timer(0.2).timeout
		FoeTraits.on_bite(t, player)
		robbed = had - inv.count(ammo_id)
		var fled: bool = t.mind == "flee"
		t.die(true)
		returned = fled and inv.count(ammo_id) == had
	# Ravens and rime
	_w_afflict("blind", 1.0)
	_w_afflict("freeze", 1.0)
	var blinded := _blind > 0.0
	var frozen := _freeze > 0.0
	# The Herd Ghost: it fades when its time is out
	var hg = spawn_at("herd_ghost", pp + Vector3(30, 1, 0))
	await get_tree().create_timer(0.3).timeout
	hg.mind = "hunt"
	hg.set_meta("life", 0.1)
	await get_tree().create_timer(0.5).timeout
	var faded: bool = not is_instance_valid(hg) or not hg.is_alive()
	dev.kill_near()
	print("NEWFORMS made=%d/13 named=%d choir_band=%d" % [made, named, choirs])
	print("NEWFORMS flicker went=%s struck_hidden=%s back=%s vent_hid=%s vent_up=%s" % [went, struck_hidden, back, vent_hid, vent_up])
	print("NEWFORMS husk blunt>blade=%s shards=%d before=%d robbed=%d returned=%s blinded=%s frozen=%s faded=%s" % [by_blunt > by_blade * 1.5, shards, before, robbed, returned, blinded, frozen, faded])
	get_tree().quit()


## Testing aid: a fellowship of one to eight. The waste sends more and harder forms for more pilgrims,
## and never more than it can carry; a bed is given, kept and freed; the longboat seats eight.
func debug_crowd() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	WCrowd.fake = 1
	var one := WCrowd.scale(self, 10)
	var hp1 := WCrowd.hp(self)
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(0.5).timeout
	var a = spawn_at("rusher", player.global_position + Vector3(25, 1, 0))
	var a_hp: float = a.max_hp
	a.die(false)
	WCrowd.fake = 4
	var four := WCrowd.scale(self, 10)
	WCrowd.fake = 8
	var eight := WCrowd.scale(self, 10)
	var b = spawn_at("rusher", player.global_position + Vector3(25, 1, 0))
	var b_hp: float = b.max_hp
	b.die(false)
	var boss8 := WCrowd.boss(self)
	# The cap: past it, nothing more is woken
	for k in WCrowd.ALIVE_CAP + 5:
		var e = spawn_at("mite", player.global_position + Vector3(randf_range(30, 50), 1, randf_range(30, 50)))
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var capped := _spawn_near("rusher", player.global_position, 30.0, 40.0, true) == null
	dev.kill_near()
	WCrowd.fake = 0
	await get_tree().create_timer(0.3).timeout
	# A bed: given to me, then to another, then freed
	var bp := player.global_position + Vector3(4, 0, 0)
	builder._w_piece(900, "bed", bp, 0.0, 160.0)
	var me := bed_name()
	_rq_bed_owner(Net.me(), 900, me)
	var mine := bed_owner(900) == me and bedroll is Vector3 and respawn_point().distance_to(bp) < 3.0
	var saved: bool = str(world_data().pieces[900][5].get("owner", "")) == me
	_rq_bed_owner(Net.me(), 900, "Wren")
	var given := bed_owner(900) == "Wren" and not bed_mine_or_free(900) and respawn_point().distance_to(bp) > 5.0
	pieces[900].owner = "Wren"
	_rq_bed_owner(99, 900, "")   # not Wren's, and not the host's own call: refused when online, so try as host
	_rq_bed_owner(Net.me(), 900, "")
	var freed := bed_owner(900) == ""
	var label: String = (pieces[900].node.get_meta("bed_label") as Label3D).text if pieces[900].node.has_meta("bed_label") else "?"
	# The longboat
	var lb_seats := int(WBoat.KINDS.longboat.seats) == 8 and WBoat.SEATS.longboat.size() == 8
	var recipe := Items.RECIPES.any(func(r): return r.id == "longboat")
	print("CROWD one=%d four=%d eight=%d hp1=%.2f hp_up=%s boss8=%.2f capped=%s" % [one, four, eight, hp1, b_hp > a_hp * 1.3, boss8, capped])
	print("CROWD bed mine=%s saved=%s given=%s freed=%s label='%s'" % [mine, saved, given, freed, label])
	print("CROWD longboat seats=%s recipe=%s max=%d trials=%d" % [lb_seats, recipe, Net.MAX_PLAYERS, Net.MAX_TRIALS])
	get_tree().quit()


## Testing aid: the last two endings. Ruth found and talked to, a beacon put out for her; the journal's
## leaves; the Second Vow's harder forms; and no night wave after the Unlit ending.
func debug_endings() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	var found := endings.ruth != null and is_instance_valid(endings.ruth)
	var biome: String = terrain.biome_name(endings.ruth_at.x, endings.ruth_at.z) if found else ""
	var early := endings.talk()
	var asked_early := flags.has("ruth_met")
	if not 0 in lit:
		lit.append(0)
	_light_beacon(0, true)
	endings.talk()
	var met := flags.has("ruth_met")
	player.place(beacon_nodes[0].pos + Vector3(0, 2, 6), 0.0)
	await get_tree().create_timer(0.5).timeout
	var out := endings.put_out_near()
	var pact := flags.has("unlit_pact") and not 0 in lit
	var first := endings.next_leaf()
	for k in 9:
		flags["jpage_%d" % (k + 1)] = true
	for k in 6:
		flags["page_%d" % (k + 1)] = true
	var pilgrim_open := endings.can_pilgrim()
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(0.5).timeout
	var a = spawn_at("rusher", player.global_position + Vector3(20, 0, 0))
	var hp_a: float = a.max_hp
	a.die(false)
	_w_ending("pilgrim", Net.me())
	var b = spawn_at("rusher", player.global_position + Vector3(20, 0, 0))
	var ratio: float = b.max_hp / hp_a
	b.die(false)
	flags["ending"] = "unlit"
	dev.kill_near()
	await get_tree().create_timer(0.5).timeout
	night = true
	var n0 := alive_count()
	for i in 5:
		_night_wave()
	var quiet := alive_count() == n0
	print("ENDINGS ruth=%s forest=%s early_refused=%s met=%s out=%d pact=%s first=%s pilgrim_open=%s vow=%s harder=%.2f unlit_quiet=%s" % [found, biome == "forest", not asked_early and early != "", met, out, pact, first, pilgrim_open, flags.has("second_vow"), ratio, quiet])
	get_tree().quit()


## Testing aid: trades. Only a smith makes tempered steel; changing trade wants a town and coin;
## the cook's extra, the tinker's ammunition, the alchemist's double draught and the smith's cheaper arms.
func debug_trades() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(10)
	for it in [["scrap", 40], ["bar_iron", 10], ["charcoal", 6], ["red_iron", 6], ["coin", 40], ["salt", 30], ["herb", 4], ["heartwood", 4]]:
		inv.add(it[0], it[1])
	var rec := func(id: String) -> Dictionary:
		for r in Items.RECIPES:
			if r.id == id and r.has("trade"):
				return r
		return {}
	var tm: Dictionary = rec.call("tempered")
	var before := inv.count("tempered")
	ui._make(tm)
	var untrained := inv.count("tempered") - before
	var first := trades.choose("smith")
	ui._make(tm)
	var smithed := inv.count("tempered") - before
	var sword_full: int = int(WArms.MAKE.sword.bar_iron)
	var sword_smith: int = int(ui._acost(WArms.MAKE.sword).bar_iron)
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(0.5).timeout
	var away := trades.refusal("tinker") != ""
	var sk: String = WPlaces.SETTLEMENTS.keys()[0]
	dev.go(Vector3(WPlaces.spos(sk).x, 0, WPlaces.spos(sk).y))
	await get_tree().create_timer(0.5).timeout
	var coin0 := inv.count("coin")
	var changed := trades.choose("tinker")
	var paid := coin0 - inv.count("coin")
	var r0 := inv.count("rounds")
	for r in Items.RECIPES:
		if r.id == "rounds" and not r.bench:
			ui._make(r)
	var tink := inv.count("rounds") - r0
	trades.trade = "alchemist"
	var m0 := inv.count("brew_mend")
	alchemy.brew("herb", "heartwood")
	var two := inv.count("brew_mend") - m0
	var kept = char_data().trade
	trades.from_data(kept)
	print("TRADES untrained=%d first=%s smithed=%d sword=%d/%d away_refused=%s changed=%s paid=%d tinker_rounds=%d alch_brews=%d kept=%s" % [untrained, first, smithed, sword_smith, sword_full, away, changed, paid, tink, two, trades.trade])
	get_tree().quit()


## Testing aid: calling a spirit-cat, its bites, the relic going cold and kindling again.
func debug_spirit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	dev.set_hour(12.0)
	dev.go(dev.spot_in("ash"))
	await get_tree().create_timer(1.0).timeout
	inv.add("spirit_ember", 1)
	spirits.spent.clear()
	var came := spirits.summon("spirit_ember")
	var again := spirits.refusal("spirit_ember") != ""
	var e = _spawn_near("rusher", player.global_position, 8.0, 10.0, true)
	await get_tree().process_frame
	var hp0: float = e.hp if e and is_instance_valid(e) else 0.0
	await get_tree().create_timer(6.0).timeout
	var bitten: bool = hp0 > 0.0 and (not is_instance_valid(e) or not e.is_alive() or e.hp < hp0)
	var left := spirits.time_left()
	spirits.cat.life = 0.0
	await get_tree().create_timer(2.0).timeout
	var faded := spirits.cat == null or not is_instance_valid(spirits.cat)
	var kept: Dictionary = char_data().spirits
	spirits.from_data(JSON.parse_string(JSON.stringify(kept)))
	var cold := spirits.is_spent("spirit_ember")
	spirits.rekindle()
	var warm := not spirits.is_spent("spirit_ember")
	var sk: String = WPlaces.SETTLEMENTS.keys()[0]
	dev.go(Vector3(WPlaces.spos(sk).x, 0, WPlaces.spos(sk).y))
	await get_tree().create_timer(0.5).timeout
	var town := spirits.refusal("spirit_ember") != ""
	print("SPIRIT came=%s again_refused=%s bitten=%s left=%d faded=%s cold=%s warm=%s town_refused=%s" % [came, again, bitten, int(left), faded, cold, warm, town])
	get_tree().quit()


func debug_settlers() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var c: Vector3 = player.global_position + Vector3(12, 0, 0)
	var put := func(kind: String, off: Vector3):
		builder._rq_build(1, kind, gpos(Vector2(c.x + off.x, c.z + off.z)), 0.0)
	put.call("campfire", Vector3.ZERO)
	put.call("bedroll", Vector3(2.5, 0, 0))
	put.call("bedroll", Vector3(-2.5, 0, 0))
	put.call("bedroll", Vector3(0, 0, 2.5))
	put.call("torch", Vector3(0, 0, -3))
	put.call("chest", Vector3(3, 0, 3))
	await get_tree().create_timer(0.5).timeout
	var fire := -1
	for pid in pieces:
		if pieces[pid].kind == "campfire":
			fire = pid
	inv.add("wood", 10)
	add_wood(fire)
	var snug := comfort(pieces[fire].pos)
	var room := settlers.room_at(fire)
	seed(2026)   # who comes at dawn is chance: the same chance every run
	settlers.host_dawn(1.0)
	settlers.host_dawn(1.0)
	settlers.host_dawn(1.0)
	var n := settlers.at_fire(fire).size()
	var shown := settlers._nodes.size()
	# Make sure one brings goods, then a dawn of work
	for st in settlers.list:
		st.job = "keeper"   # only the one below brings salt (another may have been a salter too)
		st.want = ["tar", 999]   # and none takes salt for a want
	settlers.list[0].job = "salter"
	var cid: String = settlers.chests_at(fire)[0]
	var before := _cont_count(cid, "salt")
	settlers.host_dawn(0.0)
	var brought := _cont_count(cid, "salt") - before
	# A want left in the chest is taken at dawn and paid for
	var taught := WSettlers.TEACHES.values().any(func(b): return flags.has(b))
	settlers.list[0].want = ["wood", 5]
	settlers._put([cid], "wood", 5)
	var wood0 := _cont_count(cid, "wood")
	settlers.host_dawn(0.0)
	var paid: bool = _cont_count(cid, "wood") == wood0 - 5 and settlers.list[0].want != ["wood", 5]
	var kept: Array = world_data().settlers
	settlers.from_data(JSON.parse_string(JSON.stringify(kept)))
	var reloaded := settlers.list.size() == n and settlers._nodes.size() == n
	pieces[fire].fuel = world_hours() - 1.0
	settlers.host_dawn(0.0)
	print("SETTLERS snug=%d room=%s came=%d shown=%d brought=%d reloaded=%s gone=%s taught=%s paid=%s" % [snug, room, n, shown, brought, reloaded, settlers.list.is_empty(), taught, paid])
	get_tree().quit()


## Testing aid: every kin of the common forms rises with its own name, numbers and colour, and
## a joiner's copy of it is the same kin.
func debug_kin() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var ok := 0
	var bad := []
	var copies := 0
	for v in LesserSpeeb.VARIANTS.keys().filter(func(x): return LesserSpeeb.VARIANTS[x].base != "serpent"):
		var at := player.global_position + Vector3(randf_range(-15, 15), 0, randf_range(20, 30))
		at.y = terrain.height_at(at.x, at.z) + 1.0
		var e := spawn_at(v, at)
		await get_tree().process_frame
		var spec_ok: bool = e.variant == v and e.spec.name == LesserSpeeb.VARIANTS[v].name and e.kind == LesserSpeeb.VARIANTS[v].base
		var tinted := false
		for g in e.find_children("*", "GeometryInstance3D", true, false):
			if (g as GeometryInstance3D).material_overlay != null:
				tinted = true
		var st: Array = e.net_state()
		var copy := LesserSpeeb.new().setup(st[2], st[1], self)
		if copy.variant == v:
			copies += 1
		copy.free()
		if spec_ok and (tinted or not LesserSpeeb.VARIANTS[v].has("tint")) and int(LesserSpeeb.FORM_TIER.get(v, 0)) > 0:
			ok += 1
		else:
			bad.append(v)
		e.die(false)
	var in_lands := 0
	for v in LesserSpeeb.VARIANTS.keys().filter(func(x): return LesserSpeeb.VARIANTS[x].base != "serpent"):
		for b in BIOME_FORMS:
			if v in BIOME_FORMS[b]:
				in_lands += 1
				break
	print("KIN made=%d/%d copies=%d in_lands=%d bad=%s kinds=%d" % [ok, LesserSpeeb.VARIANTS.keys().filter(func(x): return LesserSpeeb.VARIANTS[x].base != "serpent").size(), copies, in_lands, bad, LesserSpeeb.KINDS.size() - 2 + LesserSpeeb.VARIANTS.size()])
	get_tree().quit()


## Testing aid: the Kraken-Bell's whirlpool draws a boat in, the Bell-Wound rises, and its fall
## leaves the tower's chest and a trophy.
func debug_kraken() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var found := kraken.spot != Vector3.INF
	if not found:
		print("KRAKEN found=false")
		get_tree().quit()
		return
	var start: Vector3 = kraken.spot + Vector3(70, 0, 0)
	_w_boat(79, "sloop", start, 0.0, 420.0)
	var b: WBoat = boats[79]
	player.place(start + Vector3(0, 1, 0), 0.0)
	boat_used(b)
	await get_tree().create_timer(0.5).timeout
	var d0: float = Vector2(b.global_position.x, b.global_position.z).distance_to(Vector2(kraken.spot.x, kraken.spot.z))
	for i in 60:
		kraken.local_tick(0.1)
	var d1: float = Vector2(b.global_position.x, b.global_position.z).distance_to(Vector2(kraken.spot.x, kraken.spot.z))
	b.global_position = kraken.spot + Vector3(25, 0, 0)
	await get_tree().create_timer(0.3).timeout
	kraken.host_tick()
	var rose: bool = kraken.beast != null and is_instance_valid(kraken.beast) and kraken.beast.variant == "bellwound"
	var hp: float = kraken.beast.max_hp if rose else 0.0
	if rose:
		var e = kraken.beast
		e.hurt(99999.0, Vector3.FORWARD)
	await get_tree().create_timer(0.5).timeout
	var chest: bool = crates.has("kraken_%d" % day)
	var trophy: int = inv.count("t_kraken")
	kraken.host_tick()
	var again: bool = kraken.beast != null
	print("KRAKEN found=%s pulled=%s rose=%s hp=%d chest=%s trophy=%d stays_down=%s" % [found, d1 < d0 - 5.0, rose, int(hp), chest, trophy, not again])
	get_tree().quit()


func debug_serpent() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var spot := Vector3.INF
	for k in 72:
		var a := TAU * k / 72.0
		var d := Vector2(cos(a), sin(a))
		d /= maxf(absf(d.x), absf(d.y))
		var q := d * 2700.0
		var p := Vector3(q.x, WIsles.SEA_Y, q.y)
		if terrain.is_water(p.x, p.z, 6.0) and sea.open_water(p, 240.0) >= 160.0:
			spot = p
			break
	print("SERPENT open_water_found=%s" % [spot != Vector3.INF])
	if spot == Vector3.INF:
		get_tree().quit()
		return
	_w_boat(77, "sloop", spot, 0.0, 420.0)
	var b: WBoat = boats[77]
	player.place(spot + Vector3(0, 1, 0), 0.0)
	boat_used(b)
	await get_tree().create_timer(0.5).timeout
	var e = null
	for i in 80:
		_serpent_watch()
		var found := enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and x.kind == "serpent")
		if not found.is_empty():
			e = found[0]
			break
	print("SERPENT rose=%s" % [e != null])
	var t0 := Time.get_ticks_msec()
	while b.hp >= 420.0 and Time.get_ticks_msec() - t0 < 25000 and is_instance_valid(b):
		await get_tree().create_timer(0.5).timeout
	print("SERPENT boat_hurt=%s" % [not is_instance_valid(b) or b.hp < 420.0])
	get_tree().quit()


## Testing aid (two machines): the host launches a raft and takes the helm, a friend climbs aboard,
## and the friend is carried as the host paddles.
func debug_boat_host() -> void:
	while not ready_world or avatars.is_empty():
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var il0: Dictionary = terrain.isles[0]
	var c0: Vector2 = il0.c
	var dir2 := c0 / maxf(absf(c0.x), absf(c0.y))
	var shore := dir2 * 1700.0
	for k in 600:
		shore = dir2 * (1700.0 + k * 1.0)
		if terrain.height_at(shore.x, shore.y) < WIsles.SEA_Y + 0.6:
			break
	player.place(gpos(shore - dir2 * 3.0) + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	inv.add("raft", 1)
	launch_boat("raft")
	await get_tree().create_timer(0.5).timeout
	var b: WBoat = boats.values()[0]
	b.yaw = atan2(dir2.x, dir2.y)
	boat_used(b)
	var t0 := Time.get_ticks_msec()
	while b.riders.size() < 2 and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().create_timer(0.5).timeout
	print("HOSTBOAT riders=%d" % b.riders.size())
	await get_tree().create_timer(1.0).timeout
	Input.action_press("move_forward")
	await get_tree().create_timer(5.0).timeout
	Input.action_release("move_forward")
	await get_tree().create_timer(10.0).timeout
	print("HOSTBOAT done")
	get_tree().quit()


func debug_boat_join() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	while boats.is_empty() and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().create_timer(0.5).timeout
	if boats.is_empty():
		print("JOINBOAT no boat")
		get_tree().quit()
		return
	var b: WBoat = boats.values()[0]
	await get_tree().create_timer(1.5).timeout
	player.global_position = b.global_position + Vector3(0, 1.0, 0)
	boat_used(b)
	var t1 := Time.get_ticks_msec()
	while player.vessel != b and Time.get_ticks_msec() - t1 < 10000:
		await get_tree().create_timer(0.25).timeout
	var p0 := b.global_position
	print("JOINBOAT aboard=%s seat=%s same=%s vessel=%s riders=%s me=%s" % [player.vessel == b, b.riders.get(Net.me(), -1), boats.values()[0] == b, player.vessel, b.riders, Net.me()])
	await get_tree().create_timer(5.0).timeout
	print("JOINBOAT carried=%s moved=%.1f" % [player.global_position.distance_to(b.global_position) < 3.0, b.global_position.distance_to(p0)])
	get_tree().quit()


func debug_great() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	nights = 5
	var warn2 := nights_to_great()
	nights = 6
	print("GREAT seventh=%s warn=%d tonight=%d" % [great_night(7) and not great_night(6), warn2, nights_to_great()])
	var was_lit := lit.duplicate()
	var hosts := []
	for n in [0, 4, 5, 7]:
		lit = range(n)
		hosts.append(great_host())
	lit = was_lit
	print("GREAT hosts=%s" % ",".join(hosts))
	clock = 22.0
	night = true
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(300, 0)), 0.0)
	await get_tree().create_timer(1.0).timeout
	_great_raid()
	await get_tree().create_timer(30.0).timeout
	var n := enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("great")).size()
	print("GREAT spawned=%d alive=%d" % [int(great.get("spawned", 0)), n])
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_meta("great"):
			e.die(false)
	await get_tree().create_timer(0.5).timeout
	var salt0 := inv.count("salt")
	_great_dawn()
	await get_tree().create_timer(0.5).timeout
	print("GREAT spoils=%s" % [inv.count("salt") > salt0])
	get_tree().quit()


func debug_powers() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(8)
	flags.erase("shrine_t_basalt")
	power = ""
	power_left = 0.0
	var at := player.global_position + Vector3(4, 0, 0)
	builder._rq_build(1, "shrine", at, 0.0)
	await get_tree().create_timer(0.5).timeout
	var built := false
	var spid := -1
	for pid in pieces:
		if pieces[pid].kind == "shrine":
			built = true
			spid = pid
	inv.add("t_basalt", 1)
	ui.open_shrine(spid)
	await get_tree().create_timer(0.3).timeout
	ui.close_all()
	take_power("t_basalt")
	var refused := not power_is("gilt")
	lay_trophy("t_basalt")
	await get_tree().create_timer(0.3).timeout
	take_power("t_basalt")
	ui.open_shrine(spid)
	await get_tree().create_timer(0.3).timeout
	ui.close_all()
	var hp0 := player.health
	damage_player(20.0, player.global_position + Vector3(8, 0, 0))
	var with := hp0 - player.health
	player.health = hp0
	power_left = 0.01
	await get_tree().create_timer(0.3).timeout
	damage_player(20.0, player.global_position + Vector3(8, 0, 0))
	var without := hp0 - player.health
	player.health = player.max_health
	print("POWERS built=%s refused=%s laid=%s lighter=%s ended=%s" % [built, refused, flags.has("shrine_t_basalt"), with < without - 0.1, power == ""])
	get_tree().quit()


## Testing aid: the open sea toward the Bell-Wound (WOpenSea). Its rare places and the Grey Ferry stand on open water
## of the stretch, each with its find; sea events come to a crewed boat out there after a while, by the water's danger
## (a ghost-light only by night), and each is won its own way and pays; Ronja's tale is offered, walked and paid.
func debug_sea4() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	for i in inv.general_size():
		inv.take_slot(i)
	var ops := open_sea
	# 1. Where they stand: the ferry and three rare places, on open water of the stretch, with their finds and chests
	var placed_ok: bool = ops.placed() and ops.spots.size() == WOpenSea.RARES.size() + 1
	for id in ops.spots:
		var g := ops._at3(id)
		placed_ok = placed_ok and terrain.is_water(g.x, g.z, 8.0) and terrain.isle_at(g.x, g.z, 1.3).is_empty() and ops.near_sea(Vector2(g.x, g.z))
	for id in WOpenSea.RARES:
		placed_ok = placed_ok and Items.DB.has(str(WOpenSea.RARES[id].find))
	placed_ok = placed_ok and crates.has("sea4_eyrie_0") and crates.has("sea4_chapel_0") and people.has("ronja") and ops.tale_ready()
	print("SEA4 placed=%s spots=%s ronja=%s" % [placed_ok, ops.spots.keys(), people.has("ronja")])
	# 2. By danger: a ghost-light comes only by night, and only on the harder water
	var rr := RandomNumberGenerator.new()
	rr.seed = 7
	var buoy := ops._at3("sea4_buoy")
	var seen_day := {}
	var seen_night := {}
	for k in 300:
		seen_day[ops.roll_kind(buoy, false, rr)] = true
		seen_night[ops.roll_kind(buoy, true, rr)] = true
	var t0 := clampi(tier_at(buoy), 3, 4)
	var by_tier: bool = not seen_day.has("ghostlight") and seen_night.has("ghostlight") == (t0 == 4) and seen_day.size() == 3
	var three := Vector3.INF
	for k in 400:
		var a := TAU * k / 400.0
		for d in [1900.0, 2100.0, 2400.0]:
			var q := Vector3(WPlaces.start.x + cos(a) * d, WIsles.SEA_Y, WPlaces.start.y + sin(a) * d)
			if three == Vector3.INF and ops.in_stretch(q) and tier_at(q) == 3:
				three = q
	if three != Vector3.INF:
		for k in 200:
			by_tier = by_tier and ops.roll_kind(three, true, rr) != "ghostlight"
	print("SEA4 tiers buoy=%d day=%s night=%s tier3_water=%s by_tier=%s" % [t0, seen_day.keys(), seen_night.keys(), three != Vector3.INF, by_tier])
	# 3. The watch: a crewed boat out on this water, long enough, and something comes (not before the fifth fire)
	flags["most_lit"] = 0
	var spot := buoy + Vector3(40, 0, 0)
	for k in 36:
		var q := buoy + Vector3(cos(TAU * k / 36.0), 0, sin(TAU * k / 36.0)) * 50.0
		if ops.in_stretch(q):
			spot = q
			break
	_w_boat(93, "sloop", spot, 0.0, 420.0)
	player.place(spot + Vector3(0, 1, 0), 0.0)
	boat_used(boats[93])
	for k in 25:
		await get_tree().create_timer(0.2).timeout
		if player.vessel != null:
			break
	var aboard: bool = player.vessel != null
	ops._sea_t = 0.0
	ops._next = 3.0
	for k in 5:
		ops.host_tick(1.0)
	var early: bool = ops.ev.is_empty()
	flags["most_lit"] = 5
	for k in 4:
		ops.host_tick(1.0)
	var came: bool = not ops.ev.is_empty() and ops._next >= WOpenSea.EVERY.x
	if not ops.ev.is_empty():
		_w_sea4("end", [int(ops.ev.id), false, -1])
	print("SEA4 watch aboard=%s early_none=%s came=%s" % [aboard, early, came])
	var watch_ok: bool = aboard and early and came
	# 4. Each kind, won its own way, pays those near; the first of each is a milestone (a count kept)
	var paid := {}
	night = true
	# A ghost-light: run it down before dawn
	ops.start_near(spot, "ghostlight")
	var w0 := inv.count("ghost_wick")
	var gl: bool = not ops.ev.is_empty()
	if gl:
		var gp: Vector3 = ops.ev.pos
		ops._ev_host(1.0)
		var ran: bool = (ops.ev.pos as Vector3).distance_to(gp) > 3.0
		boats[93].global_position = Vector3(ops.ev.pos.x, WIsles.SEA_Y, ops.ev.pos.z)
		player.global_position = boats[93].global_position + Vector3(0, 1, 0)
		ops._ev_host(1.0)
		paid["ghostlight"] = ran and ops.ev.is_empty() and inv.count("ghost_wick") > w0 and int(flags.get("sea4_won_ghostlight", 0)) == 1
	night = false
	# A whale pod: follow it a minute
	ops.start_near(spot, "whales")
	var a0 := inv.count("ambergris")
	for k in 70:
		if ops.ev.is_empty():
			break
		player.global_position = ops.ev.pos + Vector3(10, 1, 0)
		ops._ev_host(1.0)
	paid["whales"] = ops.ev.is_empty() and inv.count("ambergris") > a0 and int(flags.get("sea4_won_whales", 0)) == 1
	# A sinking boat: pull the folk aboard, and bring them to land (here, the Grey Ferry)
	boats[93].global_position = spot
	player.global_position = spot + Vector3(0, 1, 0)
	ops.start_near(spot, "sinking")
	var c0 := inv.count("coin")
	var pulled := false
	if not ops.ev.is_empty():
		boats[93].global_position = Vector3(ops.ev.pos.x, WIsles.SEA_Y, ops.ev.pos.z)
		ops.host_rq(Net.me(), "pull", [int(ops.ev.id)])
		pulled = int(ops.ev.get("bid", -1)) == 93
		ops._ev_host(1.0)
		var held: bool = not ops.ev.is_empty()
		var fp: Vector2 = ops.spots.ferry
		boats[93].global_position = Vector3(fp.x + 20.0, WIsles.SEA_Y, fp.y)
		player.global_position = boats[93].global_position + Vector3(0, 1, 0)
		ops._ev_host(1.0)
		paid["sinking"] = pulled and held and ops.ev.is_empty() and inv.count("coin") > c0 and int(flags.get("sea4_castaways", 0)) == 1
	# They may settle: at dawn, a fire with room takes them in (shown here by the word the host sends)
	_w_sea4("settle", [str(flags.get("sea4_castaway_name", "Hild"))])
	var settles: bool = int(flags.get("sea4_castaways", 0)) == 0
	# A storm-wreck's flotsam: haul it all in while the eels come for it
	boats[93].global_position = spot
	player.global_position = spot + Vector3(0, 1, 0)
	ops.start_near(spot, "flotsam")
	var s0 := inv.count("scrap")
	if not ops.ev.is_empty():
		var eels: int = (ops.ev.foes as Array).size()
		boats[93].global_position = Vector3(ops.ev.pos.x, WIsles.SEA_Y, ops.ev.pos.z)
		player.global_position = boats[93].global_position + Vector3(0, 1, 0)
		for k in WOpenSea.FLOTSAM_N:
			ops.host_rq(Net.me(), "haul", [int(ops.ev.id), k])
		ops._ev_host(1.0)
		paid["flotsam"] = eels > 0 and ops.ev.is_empty() and inv.count("scrap") > s0
		if not paid.flotsam:
			print("SEA4 flotsam eels=%d left=%s scrap %d -> %d" % [eels, ops.ev.is_empty(), s0, inv.count("scrap")])
	var events_ok: bool = paid.size() == 4 and paid.values().all(func(x): return x) and settles
	print("SEA4 events paid=%s pulled=%s settles=%s" % [paid, pulled, settles])
	_leave_boat(boats[93])
	# 5. The rare places: the buoy rung only by night, the chapel only at low water and with oil, the eyrie's keepers
	player.global_position = buoy + Vector3(0, 1, 0)
	ops.rite("sea4_buoy")
	var day_refused: bool = not flags.has("seadone_sea4_buoy")
	night = true
	ops.rite("sea4_buoy")
	night = false
	var rung: bool = flags.has("seadone_sea4_buoy") and inv.count("sea_bell_tongue") == 1
	var ch := ops._at3("sea4_chapel")
	player.global_position = ch + Vector3(0, 1, 0)
	clock = 14.0
	inv.add("oil", 1)
	var oil0 := inv.count("oil")
	ops.rite("sea4_chapel")
	var tide_refused: bool = not flags.has("seadone_sea4_chapel") and inv.count("oil") == oil0
	clock = 9.0
	ops.rite("sea4_chapel")
	var lit_ok: bool = flags.has("seadone_sea4_chapel") and inv.count("sea_ebb_censer") == 1 and inv.count("oil") == oil0 - 1
	var ey := ops._at3("sea4_eyrie")
	player.global_position = ey + Vector3(0, 1.5, 0)
	ops._guard_host()
	var risen: Array = ops._risen.get("sea4_eyrie", [])
	var rose: bool = risen.size() >= 2
	for e in risen:
		if is_instance_valid(e):
			e.die(true)
	await get_tree().create_timer(0.3).timeout
	ops._guard_host()
	var beaten: bool = flags.has("seadone_sea4_eyrie") and ops.chest_find("sea4_eyrie_0") == "sea_eagle_hood"
	_rq_open(Net.me(), "sea4_eyrie_0")
	var cb := Inventory.new(14)
	cb.from_data(containers.get("sea4_eyrie_0", {}))
	var in_chest: bool = cb.count("sea_eagle_hood") == 1 and flags.has("seafind_sea4_eyrie") and ops.chest_find("sea4_eyrie_0") == ""
	var rares_ok: bool = day_refused and rung and tide_refused and lit_ok and rose and beaten and in_chest
	print("SEA4 rares day_refused=%s rung=%s tide_refused=%s lit=%s rose=%s beaten=%s in_chest=%s" % [day_refused, rung, tide_refused, lit_ok, rose, beaten, in_chest])
	# 6. Ronja's tale: offered on her barge, the buoy reached, Ansel's horn from the chapel at low water, the vane and chart
	quests._offer_stories()
	var offered: bool = (quests.offers.get("ferry", []) as Array).any(func(o): return o.get("story", "") == "ronja1")
	var o: Dictionary = quests._story_offer("ronja1")
	o.state = "active"
	quests.quests[o.id] = o
	quests._place_things(o.id)
	player.global_position = buoy + Vector3(0, 1, 0)
	quests.on_event("move", {"pos": buoy})
	await get_tree().create_timer(0.4).timeout
	var reached: bool = int(quests.quests[o.id].stage) == 1
	clock = 9.0
	player.global_position = ch + Vector3(0, 1, 0)
	ops._cong_t = 0.0
	ops._tale_host(1.0)
	var crew: int = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("ebb")).size()
	_rq_open(Net.me(), "sea4_chapel_0")
	var hb := Inventory.new(14)
	hb.from_data(containers.get("sea4_chapel_0", {}))
	var horn_in: bool = hb.count("ansel_horn") == 1
	inv.add("ansel_horn", 1)
	quests._check_recover()
	await get_tree().create_timer(0.4).timeout
	var recovered: bool = int(quests.quests[o.id].stage) == 2
	var mult0 := boat_speed_mult()
	var opts: Array = quests.talk_options("ronja")
	if not opts.is_empty():
		opts[0][1].call()
	await get_tree().create_timer(0.4).timeout
	var paid_tale: bool = quests.quests[o.id].state == "done" and flags.has("sea4_vane") and inv.count("ronja_chart") == 1 and boat_speed_mult() > mult0 and inv.count("ansel_horn") == 0
	ops.local_tick(0.1)
	var charted: bool = ops.marks().size() == ops.spots.size()
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.has_meta("ebb"):
			e.die(false)
	var tale_ok: bool = offered and reached and crew > 0 and horn_in and recovered and paid_tale and charted
	print("SEA4 tale offered=%s reached=%s crew=%d horn=%s recovered=%s paid=%s charted=%s" % [offered, reached, crew, horn_in, recovered, paid_tale, charted])
	var journal_ok: bool = finds_journal().contains("At sea:")
	print("SEA4 all=%s" % (placed_ok and by_tier and watch_ok and events_ok and rares_ok and tale_ok and journal_ok))
	get_tree().quit()


## Every tale's places, chests, people and rewards are real, and its words read cleanly.
func debug_tales() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bad: Array = []
	var ruin_ids := {}
	for r in ruins:
		ruin_ids[r.id] = true
	var far_told := 0
	for sid in WQuests.STORIES:
		var st: Dictionary = quests.story(sid)
		if st.is_empty() and WQuests.STORIES[sid].get("way", false):
			# A tale of the way to a second fire in hard ground (early9): read on whatever camp this world would have
			var was = flags.get("most_lit")
			flags["most_lit"] = 1
			var subs: Dictionary = quests.way_pick(1)
			if was == null:
				flags.erase("most_lit")
			else:
				flags["most_lit"] = was
			if not subs.is_empty():
				st = quests._filled(WQuests.STORIES[sid].duplicate(true), subs)
				st.erase("way")
		if st.is_empty():
			bad.append("%s unplaced" % sid)
			continue
		if WQuests.STORIES[sid].has("pick"):
			far_told += 1
		var said: String = var_to_str(st.steps) + str(st.pitch)
		if "{A" in said or "{B" in said:
			bad.append("%s unfilled" % sid)
		if not WPlaces.PEOPLE.has(st.giver):
			bad.append("%s giver" % sid)
		if "<dir" in WPlaces.words(st.pitch):
			bad.append("%s pitch" % sid)
		if st.has("after") and not (str(st.after).begins_with("done_") or str(st.after) in ["oilcraft", "ending"]):
			bad.append("%s after" % sid)
		if str(st.get("after", "")).begins_with("done_") and str(st.after) != "done_main" and not WQuests.STORIES.has(str(st.after).substr(5)):
			bad.append("%s after-tale" % sid)
		for s in st.steps:
			if "<dir" in WPlaces.words(s.text) or (s.has("say") and "<dir" in WPlaces.words(s.say)):
				bad.append("%s words" % sid)
			if s.has("crate") and not crates.has(s.crate):
				bad.append("%s crate %s" % [sid, s.crate])
			if s.has("ruin") and not ruin_ids.has(s.ruin) and not WPlaces.ruin_at.has(str(s.ruin)) and not str(s.ruin) in ["lake_stair", "tenth_shore", "tenth_hall", "tenth_page"] \
					and not str(s.ruin).begins_with("herald_"):   # (a herald walks its shore: its spot moves with it)
				bad.append("%s ruin %s" % [sid, s.ruin])   # (a wreck, a pier or a spot of the isles' own is a place too)
			for o in s.get("opts", []):
				if not WPlaces.PEOPLE.has(str(o.who)) or not (o.get("give", []) as Array).all(func(it): return Items.DB.has(it[0]) or WArms.WEAR.has(it[0])):
					bad.append("%s choice %s" % [sid, o.who])
			if s.has("who") and not WPlaces.PEOPLE.has(s.who):
				bad.append("%s who %s" % [sid, s.who])
			if s.has("item") and str(s.item) != "" and not (Items.DB.has(s.item) or WArms.WEAR.has(s.item)):   # (a choice may hand over nothing)
				bad.append("%s item %s" % [sid, s.item])
		for it in st.reward.get("items", []):
			if not (Items.DB.has(it[0]) or WArms.WEAR.has(it[0])):
				bad.append("%s reward %s" % [sid, it[0]])
	var told := 0
	for r in ruins:
		if WPlaces.ruin_story(str(r.id), str(r.kind)) != "":
			told += 1
	print("TALES bad=%s told=%d/%d far=%d" % [bad, told, ruins.size(), far_told])
	get_tree().quit()


## Testing aid: the far lands' tales. Each land's first tale is offered in its town, taken, walked (its place
## reached, its find searched out, the teller answered) and paid; then the second opens and is walked too.
## Testing aid (polish pass, 2.2): a tale's find is lost before it is handed in (a satchel gone to dust).
## The giver hears "I've lost it", the place it was found is lit again, and its chest gives it once more
## (once a day), so the tale can still be finished. Then it is handed in and paid.
func debug_lostfind() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var st: Dictionary = WQuests.STORIES["wagon"]
	quests.refresh_offers()
	var k := quests._find_offer(st.at, "story_wagon")
	if k < 0:
		print("LOSTFIND offered=false")
	quests.rq_accept(Net.me(), st.at, "story_wagon")
	var q: Dictionary = quests.quests.get("story_wagon", {})
	if q.is_empty():
		print("LOSTFIND offered=false")
		get_tree().quit()
		return
	quests.advance(q.id, 0)   # (at the wagon)
	await get_tree().create_timer(0.3).timeout
	var first: Array = quests.cache_items("tobin_wagon_0")
	for it in first:
		inv.add(it[0], it[1])
	quests._check_recover()
	await get_tree().create_timer(0.4).timeout
	var at_talk: bool = quests.step_of(q).get("t", "") == "talk"
	inv.take("keepsake", inv.count("keepsake"))   # lost
	var opts: Array = quests.talk_options("tobin")
	var asked := opts.any(func(o): return str(o[0]) == WQuests.LOST_ASK)
	for o in opts:
		if str(o[0]) == WQuests.LOST_ASK:
			o[1].call()
	var lit_again: bool = crates.has("tobin_wagon_0") and crates["tobin_wagon_0"].has("mark")
	var again: Array = quests.cache_items("tobin_wagon_0")
	var twice: Array = quests.cache_items("tobin_wagon_0")
	for it in again:
		inv.add(it[0], it[1])
	var salt0 := inv.count("salt")
	for o in quests.talk_options("tobin"):
		if str(o[0]) != WQuests.LOST_ASK:
			o[1].call()
	await get_tree().create_timer(0.6).timeout
	var unlit: bool = not crates["tobin_wagon_0"].has("mark")
	print("LOSTFIND first=%d at_talk=%s asked=%s lit_again=%s again=%d twice=%d done=%s paid=%s unlit=%s" % [first.size(), at_talk, asked, lit_again, again.size(), twice.size(), flags.has("done_wagon"), inv.count("salt") > salt0, unlit])
	get_tree().quit()


func debug_fartales() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var out: Array = []
	var all_ok := true
	for land in ["frost", "quiet", "domes", "sun", "steppe"]:
		var bits: Array = []
		for n in [1, 2]:
			var sid := "%s%d" % [land, n]
			var st: Dictionary = WQuests.STORIES[sid]
			quests.refresh_offers()
			var k := quests._find_offer(st.at, "story_" + sid)
			if k < 0:
				bits.append("%s:unoffered" % sid)
				all_ok = false
				break
			quests.rq_accept(Net.me(), st.at, "story_" + sid)
			var q: Dictionary = quests.quests.get("story_" + sid, {})
			var own := true
			for s in q.steps:
				if s.has("ruin"):
					var r = ruins.filter(func(x): return x.id == s.ruin)
					own = own and r.size() == 1 and str(r[0].get("far", "")) == land
			var coin0 := inv.count("coin")
			var salt0 := inv.count("salt")
			for guard in 8:
				var s := quests.step_of(q)
				if s.is_empty() or q.state != "active":
					break
				var stage := int(q.stage)
				match s.t:
					"reach":
						var c = quests.target_of(q)
						player.place(c + Vector3(3, 1.0, 3), 0.0)
						await get_tree().create_timer(0.3).timeout
						quests.on_event("move", {"pos": player.global_position})
					"nest":
						quests.advance(q.id, stage)   # (burning it is the nest's own check)
					"recover":
						for it in quests.cache_items(s.crate):
							inv.add(it[0], it[1])
						quests._check_recover()
					"talk":
						for o in quests.talk_options(s.who):
							o[1].call()
				await get_tree().create_timer(0.4).timeout
				if int(q.stage) == stage and q.state == "active":
					bits.append("%s:stuck@%d(%s)" % [sid, stage, s.t])
					all_ok = false
					break
			var paid: bool = inv.count("salt") > salt0 and (n == 1 or inv.count("coin") > coin0)
			var done: bool = flags.has("done_" + sid)
			all_ok = all_ok and done and paid and own
			bits.append("%s:done=%s paid=%s own=%s" % [sid, done, paid, own])
			if not done:
				break
		out.append(" ".join(bits))
	for l in out:
		print("FARTALES ", l)
	print("FARTALES all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the far lands' variety (0.35). Every far kind of place has eight lines or more, and its pointers fill
## in; the far ruins' chests roll their land's own table; each far land has its rare places, each with its find (a
## rite gives its find once, a guard rises and its chest keeps the find once); the Far Shores' beasts graze there and
## drop what they should; far errands ask for the land's goods and pay more than the waste's; events pay by danger.
func debug_farvar() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var bits: Array = []
	# Lines: eight or more for every far kind, and every pointer filled in where it is told
	var short: Array = []
	var far_kinds := {}
	for land in FAR_KINDS:
		for k in FAR_KINDS[land]:
			far_kinds[k] = true
		far_kinds[FAR_DELVES[land][0]] = true
	for k in far_kinds:
		if (WPlaces.RUIN_STORIES.get(k, []) as Array).size() < 8:
			short.append(k)
	var unfilled := 0
	var pointers := 0
	for r in ruins:
		if r.has("far"):
			var raw := WPlaces.ruin_story(str(r.id), str(r.kind))
			var told := ruin_tale(r)
			if "<" in raw:
				pointers += 1
			if "<" in told:
				unfilled += 1
	var lines_ok: bool = short.is_empty() and unfilled == 0 and pointers > 0
	bits.append("lines=%s short=%s pointers=%d unfilled=%d" % [lines_ok, short, pointers, unfilled])
	# Far crates: every far chest rolls its land's table, and what it rolls is that land's
	var wrong_table := 0
	var far_crates := 0
	for r in ruins:
		if not r.has("far"):
			continue
		for cid in crates:
			if str(cid).begins_with(str(r.id) + "_"):
				far_crates += 1
				if str(crates[cid].table) != "far_" + str(r.far):
					wrong_table += 1
	var rolled_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for land in FAR_KINDS:
		var t: Array = Items.LOOT["far_" + land].map(func(x): return x[0])
		for it in Items.roll("far_" + land, 60, rng):
			rolled_ok = rolled_ok and it[0] in t and Items.DB.has(it[0])
		rolled_ok = rolled_ok and FAR_FINDS[land] in t
	var some_far: Array = ruins.filter(func(x): return str(x.get("far", "")) == "frost" and not x.has("rare") and not DELVE_KEEPERS.has(x.kind))
	var opened_ok := false
	if not some_far.is_empty():
		var cid: String = str(some_far[0].id) + "_0"
		containers.erase(cid)
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var t2: Array = Items.LOOT.far_frost.map(func(x): return x[0])
		opened_ok = bag.count("ice_iron") > 0 and bag.slots.any(func(sl): return sl != null and str(sl.id) in t2 and str(sl.id) != "ice_iron")
	var crates_ok: bool = wrong_table == 0 and far_crates > 100 and rolled_ok and opened_ok
	bits.append("crates=%s far_crates=%d wrong=%d rolled=%s opened=%s" % [crates_ok, far_crates, wrong_table, rolled_ok, opened_ok])
	# Rare places: in every far land, apart from all else, each with its find
	var rare_ok := true
	var per := {}
	for land in FAR_KINDS:
		var mine: Array = ruins.filter(func(x): return x.has("rare") and str(x.get("far", "")) == land)
		per[land] = mine.map(func(x): return str(x.name))
		rare_ok = rare_ok and mine.size() >= 1 and mine.size() == WRares.in_land(land).size()
		for x in mine:
			var gap := INF
			for o in ruins:
				if o.id != x.id:
					gap = minf(gap, Vector2(o.pos.x, o.pos.z).distance_to(Vector2(x.pos.x, x.pos.z)))
			var rd := WRares.of(str(x.id))
			var good: bool = gap >= 90.0 and Items.DB.has(str(rd.find)) and Items.DB[rd.find].kind == "trinket" and crates.has(str(x.id) + "_0") \
				and land_at(x.pos) == str(WIsles.THEMES[land].get("land", land_at(x.pos))) and ruin_tale(x) != ""
			if not good:
				print("FARVAR rare bad %s gap=%d" % [x.id, int(gap)])
			rare_ok = rare_ok and good
	# The Domes have three kinds of place, not two
	var dome_kinds := {}
	for r in ruins:
		if str(r.get("far", "")) == "domes" and not r.has("rare") and r.kind != "bunker":
			dome_kinds[r.kind] = true
	rare_ok = rare_ok and dome_kinds.size() >= 3
	bits.append("rares=%s per=%s dome_kinds=%s" % [rare_ok, per, dome_kinds.keys()])
	# A rite: the gardener's lamp, lit with oil, gives the glass rose once
	var rite_ok := false
	var gard: Array = ruins.filter(func(x): return x.id == "rare_garden")
	if not gard.is_empty():
		flags.erase("rite_rare_garden")
		inv.add("oil", 2)
		var oil0 := inv.count("oil")
		rare_rite("rare_garden")
		await get_tree().create_timer(0.3).timeout
		var got := inv.count("rare_glass_rose")
		rare_rite("rare_garden")
		await get_tree().create_timer(0.3).timeout
		rite_ok = flags.has("rite_rare_garden") and got == 1 and inv.count("rare_glass_rose") == 1 and inv.count("oil") == oil0 - 1
	# The day rite will not go by night
	var night_ok := false
	if ruins.any(func(x): return x.id == "rare_mirror"):
		flags.erase("rite_rare_mirror")
		clock = 23.0
		rare_rite("rare_mirror")
		await get_tree().create_timer(0.2).timeout
		var by_night := flags.has("rite_rare_mirror")
		clock = 12.0
		rare_rite("rare_mirror")
		await get_tree().create_timer(0.2).timeout
		night_ok = not by_night and flags.has("rite_rare_mirror") and inv.count("rare_mirror") == 1
	# A guard: the longship's crew rise as you come, and its chest keeps the sun-stone, once
	var guard_ok := false
	var ship: Array = ruins.filter(func(x): return x.has("rare") and WRares.of(str(x.id)).has("guard"))
	if not ship.is_empty():
		var g: Dictionary = ship[0]
		for e in enemies:
			if is_instance_valid(e):
				e.queue_free()
		await get_tree().process_frame
		g.guard_day = -1
		player.place(g.pos + Vector3(0, 1.0, 20.0), 0.0)
		dev.god = true
		var risen := 0
		for t in 30:
			_day_t = 0.0
			await get_tree().create_timer(0.5).timeout
			risen = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(g.pos) < 30.0).size()
			if risen > 0:
				break
		var cid: String = str(g.id) + "_0"
		flags.erase("rarefind_" + str(g.id))
		containers.erase(cid)
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var found := bag.count(str(WRares.of(str(g.id)).find)) == 1
		crates[cid].day = day - 10
		_rq_open(Net.me(), cid)
		bag.from_data(containers.get(cid, []))
		guard_ok = risen > 0 and found and bag.count(str(WRares.of(str(g.id)).find)) == 1
		print("FARVAR guard %s risen=%d found=%s" % [g.id, risen, found])
		for e in enemies:
			if is_instance_valid(e):
				e.queue_free()
	bits.append("rite=%s night=%s guard=%s" % [rite_ok, night_ok, guard_ok])
	# Fauna: on each Far Shore the beasts that graze are its own, and they drop what they should
	var fauna_ok := true
	var seen := {}
	for land in WBeast.FAR_FAUNA:
		var spots: Array = ruins.filter(func(x): return str(x.get("far", "")) == land and not x.has("rare"))
		var got := {}
		for sp in spots.slice(0, 8):
			for id in beasts.keys():
				_w_beast_gone(id)
			player.place(sp.pos + Vector3(0, 1.0, 0), 0.0)
			await get_tree().process_frame
			for t in 12:
				_beast_t = 0.0
				_beast_tick(0.1)
			for id in beasts:
				if is_instance_valid(beasts[id]):
					got[beasts[id].kind] = true
			if got.size() >= 2:
				break
		seen[land] = got.keys()
		fauna_ok = fauna_ok and not got.is_empty() and got.keys().all(func(k): return k in WBeast.FAR_FAUNA[land] or k == "fowl")
	# Each far kind is made, with its body, and its drops are things there are
	var built := 0
	for land in WBeast.FAR_FAUNA:
		for k in WBeast.FAR_FAUNA[land]:
			var b := _w_beast(900000 + built, k, player.global_position + Vector3(4.0 + built, 0.5, 0))
			await get_tree().process_frame
			if is_instance_valid(b) and b._body != null and b._body.get_child_count() > 0 and (b.spec.drops as Array).all(func(dd): return Items.DB.has(dd[0])):
				built += 1
			_w_beast_gone(b.id)
	var n_far := 0
	for land in WBeast.FAR_FAUNA:
		n_far += (WBeast.FAR_FAUNA[land] as Array).size()
	fauna_ok = fauna_ok and built == n_far
	bits.append("fauna=%s seen=%s built=%d" % [fauna_ok, seen, built])
	# Far errands: ask for the land's goods, pay more than the waste's
	var asks_ok := true
	var far_salt := 0.0
	var far_n := 0
	var home_salt := 0.0
	var home_n := 0
	var fitted := 0
	var r2 := RandomNumberGenerator.new()
	r2.seed = 4242
	for k in WPlaces.SETTLEMENTS:
		for t in 30:
			var o: Dictionary = quests._make_offer(k, r2)
			var land := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
			if land != "":
				far_salt += float(o.reward.salt)
				far_n += 1
				if o.kind == "gather":
					asks_ok = asks_ok and (WQuests.FAR_GOODS[land] as Array).any(func(g): return g[0] == o.steps[0].item)
				if o.kind == "deliver":
					asks_ok = asks_ok and WPlaces.on_shore(str(WPlaces.PEOPLE[o.steps[0].who].at))
				if (o.reward.items as Array).any(func(it): return str(it[0]).begins_with("fittings_") or it[0] == FAR_FINDS.get(land, "")):
					fitted += 1
			else:
				home_salt += float(o.reward.salt)
				home_n += 1
	var pay_far := far_salt / maxf(1.0, far_n)
	var pay_home := home_salt / maxf(1.0, home_n)
	var errands_ok: bool = asks_ok and pay_far > pay_home * 2.0 and fitted > far_n / 4
	bits.append("errands=%s asks=%s far_pay=%d home_pay=%d far_goods=%d/%d" % [errands_ok, asks_ok, int(pay_far), int(pay_home), fitted, far_n])
	# Events: pay by danger
	var r3 := RandomNumberGenerator.new()
	r3.seed = 9
	var low := WEvents.gives_for("caravan", 1, "", r3)
	r3.seed = 9
	var high := WEvents.gives_for("caravan", 5, "ice_iron", r3)
	var salt_of := func(a: Array) -> int:
		var n := 0
		for it in a:
			if it[0] == "salt":
				n += int(it[1])
		return n
	var events_ok: bool = int(salt_of.call(high)) >= int(salt_of.call(low)) * 2 and high.any(func(it): return it[0] == "ice_iron") \
		and not low.any(func(it): return it[0] == "ice_iron")
	bits.append("events=%s low=%s high=%s" % [events_ok, low, high])
	for b in bits:
		print("FARVAR ", b)
	var all_ok: bool = lines_ok and crates_ok and rare_ok and rite_ok and night_ok and guard_ok and fauna_ok and errands_ok and events_ok
	print("FARVAR all=%s" % all_ok)
	get_tree().quit()


## Testing aid (0.36): the near isles' own few and their tales, the Sunk Fen's own forms, the Lamp-Mother's
## captain and the Fleet Log, and the eighth bowl's Far Shore heart.
func debug_isles2() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	for i in inv.general_size():
		inv.take_slot(i)
	var take := func(sid: String, stage: int) -> Dictionary:
		var o: Dictionary = quests._story_offer(sid)
		o.state = "active"
		o.stage = stage
		o.have = 0
		quests.quests[o.id] = o
		quests._place_things(o.id)
		return o
	# The dwellings: each found room, with its named folk, who speak and trade
	var folk := 0
	var trades := 0
	var homes := true
	for hk in WIsleFolk.HAMLETS:
		if not isle_folk.placed(hk):
			homes = false
			continue
		var c: Vector2 = isle_folk.at[hk]
		var here: Dictionary = terrain.isle_at(c.x, c.y, 1.0)
		homes = homes and not here.is_empty() and str(here.key) == str(WIsleFolk.HAMLETS[hk].isle) and settlement_at(gpos(c), 200.0) == ""
		for pid in WPlaces.PEOPLE:
			if str(WPlaces.PEOPLE[pid].at) == hk and people.has(pid):
				folk += 1
				ui.open_dialogue(pid)
				await get_tree().process_frame
				ui.close_all()
				if Items.STOCK.has(str(WPlaces.PEOPLE[pid].role)):
					trades += 1
	print("ISLES2 hamlets=%d/%d folk=%d trades=%d homes=%s" % [isle_folk.at.size(), WIsleFolk.HAMLETS.size(), folk, trades, homes])
	var hamlets_ok: bool = isle_folk.at.size() == WIsleFolk.HAMLETS.size() and folk >= 5 and trades >= 3 and homes
	# The far late-comers, each with a tale
	var late_ok := true
	for pid in ["corra", "brynja", "sabri"]:
		late_ok = late_ok and people.has(pid) and WQuests.STORIES.values().any(func(st): return st.giver == pid)
	# The tales are offered at their dwellings
	quests._offer_stories()
	var offered := true
	for sid in ["croft1", "cove1", "stilts1"]:
		offered = offered and (quests.offers.get(WQuests.STORIES[sid].at, []) as Array).any(func(o): return o.get("story", "") == sid)
	# 1. Brought by boat: Ketil follows, takes a seat aboard, and the pier counts only with him beside you
	var esc: Dictionary = take.call("croft1", 0)
	var pier: Vector3 = gpos(WPlaces.ruin_at.pier_hrafn)
	isle_folk.local_tick(0.1)
	var came: bool = isle_folk.passengers.has("ketil") and is_instance_valid(isle_folk.passengers.ketil)
	var spot := Vector3.INF
	for rad in [40.0, 60.0, 30.0, 90.0]:
		for k in 72:
			var a := TAU * k / 72.0
			var q: Vector3 = pier + Vector3(cos(a), 0, sin(a)) * rad
			if terrain.is_water(q.x, q.z, 2.0):
				spot = Vector3(q.x, WIsles.SEA_Y, q.z)
				break
		if spot != Vector3.INF:
			break
	var seated := false
	if spot == Vector3.INF:
		print("ISLES2 escort no water by the pier")
	if spot != Vector3.INF:
		isle_folk.passengers.ketil.global_position = spot + Vector3(2, 0, 0)
		_w_boat(78, "sloop", spot, 0.0, 420.0)
		player.place(spot + Vector3(0, 1, 0), 0.0)
		boat_used(boats[78])
		var seats: Array = WBoat.SEATS.sloop
		for k in 25:
			await get_tree().create_timer(0.2).timeout
			if player.vessel == null:
				continue
			isle_folk.passengers.ketil.global_position = player.global_position + Vector3(2, 0, 0)
			isle_folk.local_tick(0.1)
			seated = isle_folk.passengers.ketil.global_position.distance_to(boats[78]._deck.to_global(seats[seats.size() - 1])) < 1.5
			break
		if not seated:
			print("ISLES2 escort vessel=%s ketil=%s player=%s" % [player.vessel != null, isle_folk.passengers.ketil.global_position, player.global_position])
		_leave_boat(boats[78])
		isle_folk.passengers.ketil.set_meta("aboard", false)   # (else he steps ashore beside whoever left the boat)
	player.place(pier + Vector3(0, 1, 0), 0.0)
	isle_folk.passengers.ketil.global_position = pier + Vector3(200, 0, 0)
	quests.on_event("move", {"pos": pier})
	await get_tree().create_timer(0.4).timeout
	var waited: bool = int(esc.stage) == 0
	quests._sent.clear()
	if isle_folk.passengers.has("ketil"):
		isle_folk.passengers.ketil.global_position = pier + Vector3(3, 0, 0)
	quests.on_event("move", {"pos": pier})
	await get_tree().create_timer(0.4).timeout
	isle_folk.local_tick(0.1)
	var escorted: bool = int(quests.quests[esc.id].stage) == 1 and flags.has("ketil_left") and not isle_folk.passengers.has("ketil") and not people.ketil.node.visible
	print("ISLES2 escort came=%s seated=%s waited=%s brought=%s" % [came, seated, waited, escorted])
	var escort_ok: bool = came and seated and waited and escorted
	# 2. A night's hold at a wreck: her crew come up in waves; held till dawn, it moves on
	var hold: Dictionary = take.call("cove1", 1)
	var wreck: Vector3 = quests.target_of(quests.quests[hold.id])
	player.place(wreck + Vector3(0, 1, 0), 0.0)
	night = true
	isle_folk._wave_t = 0.0
	isle_folk.host_tick(1.0)
	var waves: int = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and e.has_meta("hold")).size()
	for k in 8:
		quests.on_event("kill", {"pos": wreck + Vector3(3, 0, 0), "kind": "drowned"})
	var counted: bool = int(quests.quests[hold.id].have) == 8 and int(quests.quests[hold.id].stage) == 1
	night = false
	quests.on_event("dawn", {})
	await get_tree().create_timer(0.3).timeout
	var held: bool = int(quests.quests[hold.id].stage) == 2
	for e in enemies.duplicate():
		if is_instance_valid(e) and e.has_meta("hold"):
			e.die(false)
	print("ISLES2 hold waves=%d counted=%s held=%s" % [waves, counted, held])
	var hold_ok: bool = waves > 0 and counted and held
	# 3. A choice: the olive ship's book to Gaffer (burnt: coin) or to Nell, both at the cove, who sends it to Solveig
	# (told: her letter and her father's beacon oil come at the next dawn, once); each pays its own
	var ch: Dictionary = take.call("cove2", 1)
	inv.add("olive_manifest", 1)
	var to_nell: Array = quests.talk_options("nell").filter(func(o): return "Solveig" in str(o[0]))   # (Nell may have the night's hold to hear of too)
	var both: bool = quests.talk_options("gaffer").size() == 1 and to_nell.size() == 1 and quests.talk_options("solveig").is_empty()
	var oil0 := inv.count("beacon_oil")
	var coin0 := inv.count("coin")
	flags.erase("cove_letter")
	var said: String = to_nell[0][1].call() if to_nell.size() == 1 else ""
	await get_tree().create_timer(0.4).timeout
	var not_yet: bool = inv.count("beacon_oil") == oil0 and flags.has("cove_told")
	quests.on_event("dawn", {})
	await get_tree().create_timer(0.2).timeout
	var oil1 := inv.count("beacon_oil")
	quests.on_event("dawn", {})
	await get_tree().create_timer(0.2).timeout
	var told: bool = not_yet and flags.has("cove_letter") and not flags.has("cove_burned") and oil1 == oil0 + 1 and inv.count("beacon_oil") == oil1 \
		and inv.count("coin") == coin0 and quests.quests[ch.id].state == "done" and said.contains("Solveig")
	quests.quests.erase(ch.id)
	quests._sent.clear()
	ch = take.call("cove2", 1)
	inv.add("olive_manifest", 1)
	coin0 = inv.count("coin")
	oil0 = inv.count("beacon_oil")
	quests.talk_options("gaffer")[0][1].call()
	await get_tree().create_timer(0.4).timeout
	var burned: bool = flags.has("cove_burned") and inv.count("coin") == coin0 + 10 and inv.count("beacon_oil") == oil0 and inv.count("olive_manifest") == 0
	print("ISLES2 choice both=%s told=%s burned=%s" % [both, told, burned])
	var choice_ok: bool = both and told and burned
	# 4. A hunt at sea: Old Mossback rises only for its tale, out over the deep channel, and its fall moves it on
	var ch2: Vector2 = WPlaces.ruin_at.get("fen_channel", Vector2.INF)
	var hunt_ok := false
	var rose_untold := false
	if ch2 != Vector2.INF:
		player.place(Vector3(ch2.x, WIsles.SEA_Y + 0.5, ch2.y + 10.0), 0.0)
		isle_folk.host_tick(1.0)
		rose_untold = isle_folk.beasts.has("mossback")
		var hu: Dictionary = take.call("stilts1", 0)
		isle_folk.host_tick(1.0)
		var mb = isle_folk.beasts.get("mossback")
		var risen: bool = mb != null and is_instance_valid(mb) and mb.variant == "mossback" and terrain.is_water(mb.global_position.x, mb.global_position.z, 1.0)
		if mb:
			mb.die(true)
		isle_folk.host_tick(1.0)
		await get_tree().create_timer(0.4).timeout
		hunt_ok = risen and not rose_untold and int(quests.quests[hu.id].stage) == 1 and flags.has("tale_felled_mossback")
		print("ISLES2 hunt untold=%s risen=%s hunted=%s" % [rose_untold, risen, hunt_ok])
	# The Sunk Fen's own forms: in its roster, and they keep their ways
	var fen_c: Vector2 = Vector2.ZERO
	for il in terrain.isles:
		if il.key == "fen":
			fen_c = terrain.isle_heart(il)
	var fen_forms: Array = forms_at(gpos(fen_c))
	var listed: bool = "mire_grabber" in fen_forms and "bog_light" in fen_forms
	var fp: Vector3 = gpos(fen_c)
	player.health = player.max_health
	player.place(fp + Vector3(0, 1, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var mg = _spawn_near("mire_grabber", fp, 8.0, 14.0, true)
	var bl = _spawn_near("bog_light", fp, 10.0, 16.0, true)
	await get_tree().create_timer(0.3).timeout
	var on_fen: bool = mg != null and bl != null and str(terrain.isle_at(mg.global_position.x, mg.global_position.z, 1.3).get("key", "")) == "fen"
	var under: bool = mg != null and mg.hidden
	var rooted := false
	var lured := false
	for k in 40:
		if mg and is_instance_valid(mg):
			mg.mind = "hunt"
		if bl and is_instance_valid(bl):
			bl.mind = "hunt"
			var away: Vector3 = bl.global_position - player.global_position
			away.y = 0.0
			if away.length() < 8.0:
				bl.global_position = player.global_position + (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * 12.0 + Vector3(0, 1.5, 0)
			player.yaw = yaw_to(player.global_position, bl.global_position)
			player.rotation.y = player.yaw
		rooted = rooted or _root > 0.0
		lured = lured or _lure_t > 0.0
		if rooted and lured:
			break
		await get_tree().create_timer(0.25).timeout
	for e in [mg, bl]:
		if e and is_instance_valid(e):
			e.die(false)
	print("ISLES2 fen listed=%s on_fen=%s under=%s rooted=%s lured=%s" % [listed, on_fen, under, rooted, lured])
	var fen_ok: bool = listed and on_fen and under and rooted and lured
	# 5. The Fleet Log: the Lamp-Mother's chest holds it only once her captain is beaten; Quietglass's ruins no more
	for i in lights.houses.size():
		if lights.houses[i].lane == "quiet":
			flags["house_%d" % i] = true
	var ship: Vector2 = isle_folk.flagship
	var fleet_ok := false
	if ship != Vector2.INF:
		var cid := "fleet_flagship_0"
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var none_yet: bool = bag.count("fleet_log") == 0
		var ruin_none := true
		for r in ruins:
			if str(r.get("far", "")) == "quiet" and crates.has(str(r.id) + "_0"):
				_rq_open(Net.me(), str(r.id) + "_0")
				bag.from_data(containers.get(str(r.id) + "_0", []))
				ruin_none = ruin_none and bag.count("fleet_log") == 0
				break
		player.health = player.max_health
		_lure_t = 0.0
		_root = 0.0
		player.place(gpos(ship) + Vector3(0, 1, 0), 0.0)
		isle_folk.host_tick(1.0)
		var cap = isle_folk.beasts.get("drowned_captain")
		var rose: bool = cap != null and is_instance_valid(cap) and cap.variant == "drowned_captain"
		if not rose:
			print("ISLES2 fleet downed=%s lane=%s dist=%.1f beasts=%s cd=%s felled=%s" % [downed, lights.lane_lit("quiet"), Vector2(player.global_position.x, player.global_position.z).distance_to(ship), isle_folk.beasts.keys(), isle_folk._rise_cd, flags.has("tale_felled_drowned_captain")])
		if cap:
			cap.die(true)
		isle_folk.host_tick(1.0)
		await get_tree().create_timer(0.3).timeout
		crates[cid].day = day - 10
		_rq_open(Net.me(), cid)
		bag.from_data(containers.get(cid, []))
		var log_in: bool = bag.count("fleet_log") == 1 and flags.has("tale_felled_drowned_captain")
		isle_folk.host_tick(1.0)
		var stays_down: bool = not isle_folk.beasts.has("drowned_captain")
		fleet_ok = none_yet and ruin_none and rose and log_in and stays_down
		print("ISLES2 fleet none_yet=%s ruin_none=%s rose=%s log=%s stays=%s" % [none_yet, ruin_none, rose, log_in, stays_down])
	# Corra's tale opens once the lane is lit
	quests._offer_stories()
	var corra_offered: bool = (quests.offers.get("lenscamp", []) as Array).any(func(o): return o.get("story", "") == "corra1")
	# 6. The eighth bowl: a far isle's heart will not do; a Far Shore's will. An older world keeps the key it won.
	flags["turned"] = true
	flags["most_lit"] = 7
	var b8 := -1
	for i in 8:
		if not i in lit:
			b8 = i
			break
	var want8: bool = key_for(b8) == [["heart", 1]]
	inv.add("heart_quiet", 1)
	var near_refused: bool = not _has_key(key_for(b8)) and not _key_fits(b8, [["heart_quiet", 1]])
	inv.add("heart_frost", 1)
	var paid: Array = _pay_key(key_for(b8))
	var far_taken: bool = _key_fits(b8, [["heart_frost", 1]]) and paid == [["heart_frost", 1]] and inv.count("heart_quiet") == 1
	flags.erase("hearts2")
	flags["lair_quiet"] = day
	_hearts_kept()
	var kept_old: bool = flags.has("near_heart_ok") and _has_key(key_for(b8)) and _key_fits(b8, [["heart_quiet", 1]])
	flags.erase("near_heart_ok")
	flags.erase("lair_quiet")
	_hearts_kept()
	var new_strict: bool = not flags.has("near_heart_ok") and not _has_key(key_for(b8))
	print("ISLES2 heart want=%s near_refused=%s far_taken=%s kept_old=%s new_strict=%s" % [want8, near_refused, far_taken, kept_old, new_strict])
	var heart_ok: bool = want8 and near_refused and far_taken and kept_old and new_strict
	var all_ok: bool = hamlets_ok and late_ok and offered and escort_ok and hold_ok and choice_ok and hunt_ok and fen_ok and fleet_ok and corra_offered and heart_ok
	print("ISLES2 hamlets=%s late=%s offered=%s escort=%s hold=%s choice=%s hunt=%s fen=%s fleet=%s corra=%s heart=%s" % [hamlets_ok, late_ok, offered, escort_ok, hold_ok, choice_ok, hunt_ok, fen_ok, fleet_ok, corra_offered, heart_ok])
	print("ISLES2 all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the Order's keeps and Ione's day-books. Each hard land has its keep, at danger 3 or more, clear of
## every other ruin; Ione sends for the books (and marks the keeps), each keep's chest keeps its book once, they
## are handed in one by one, and her reveal follows, then Corvin. An older save past the books keeps its place,
## and a world with no keeps lets the step pass.
func debug_keeps() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var bits: Array = []
	var placed := true
	for land in WPlaces.KEEPS:
		var kd: Dictionary = WPlaces.KEEPS[land]
		var rs: Array = ruins.filter(func(x): return x.id == kd.id)
		if rs.size() != 1:
			bits.append("%s=none" % land)
			placed = false
			continue
		var r: Dictionary = rs[0]
		var gap := INF
		for o in ruins:
			if o.id != r.id:
				gap = minf(gap, Vector2(o.pos.x, o.pos.z).distance_to(Vector2(r.pos.x, r.pos.z)))
		var good: bool = r.kind == "keep" and land_at(r.pos) == land and tier_at(r.pos) >= 3 and crates.has(kd.id + "_0") and gap >= 100.0
		placed = placed and good
		bits.append("%s=%s(tier %d, %d m out, %d m clear)" % [land, good, tier_at(r.pos), int(Vector2(r.pos.x, r.pos.z).distance_to(WPlaces.start)), int(gap)])
	print("KEEPS ", " ".join(bits))
	var ks: Array = quests.keeps()
	var books_i: int = WQuests.MAIN.map(func(x): return x.t).find("books")
	var q: Dictionary = quests.quests.main
	q.stage = books_i - 1
	q.state = "active"
	q.have = 0
	for k in ks:
		known_ruins.erase(k.id)
	quests._place_things("main")
	# Ione sends for the books, and marks the keeps
	for o in quests.talk_options("ione"):
		o[1].call()
	await get_tree().create_timer(0.4).timeout
	var asked: bool = int(q.stage) == books_i and quests.step_text(q).ends_with("0 / %d" % ks.size())
	var marked: bool = ks.all(func(k): return known_ruins.has(k.id)) and quests.marks.size() >= ks.size()
	# Each keep's way done (the keeper, the riddle, the night fire: debug_early9 plays them)
	for k in ks:
		q["open_" + str(k.land)] = true
	var points: bool = quests.target_of(q) is Vector3 and ks.any(func(k): return (k.pos as Vector3).distance_to(quests.target_of(q)) < 1.0)
	# Each keep's chest keeps its book, once (room is made for them in a full pack)
	for i in inv.general_size():
		if not inv.room_for("salt_daybook", ks.size()):
			inv.take_slot(i)
	var found := true
	var once := true
	for k in ks:
		var cid: String = str(k.id) + "_0"
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		found = found and bag.count(k.book) == 1
		bag.take(k.book, 1)
		containers[cid] = bag.to_data()
		inv.add(k.book, 1)
		crates[cid].day = day - 10
		_rq_open(Net.me(), cid)
		bag.from_data(containers.get(cid, []))
		once = once and bag.count(k.book) == 0
	var to_ione: bool = quests.target_of(q) is Vector3 and (quests.target_of(q) as Vector3).distance_to(people.ione.pos) < 1.0
	# Handed in one at a time; the last brings her reading
	var opts: Array = quests.talk_options("ione")
	var each: bool = opts.size() == ks.size()
	var said := ""
	for o in opts:
		said = str(o[1].call())
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(0.3).timeout
	var handed: bool = int(q.stage) == books_i + 1 and ks.all(func(k): return inv.count(k.book) == 0) and "the last of them" in said
	var unmarked: bool = not quests.marks.keys().any(func(mk): return str(mk).begins_with("main#"))
	for o in quests.talk_options("ione"):
		o[1].call()
	await get_tree().create_timer(0.4).timeout
	var reveal: bool = quests.step_of(q).get("who", "") == "corvin"
	# An older save: past the books it moves on by two (and only once); at Ione's old step it comes to her request
	var old_save := func(stage: int, state: String) -> Dictionary:
		return {"quests": {"main": {"id": "main", "title": "The Dead Beacons", "giver": "maud", "main": true, "steps": [], "stage": stage, "have": 0, "state": state, "reward": {}}}, "offers": {}, "next": 1}
	quests.from_data(old_save.call(7, "active"))
	var moved: bool = int(quests.quests.main.stage) == 9 and quests.step_of(quests.quests.main).get("who", "") == "corvin"
	quests.from_data(quests.to_data().duplicate(true))
	moved = moved and int(quests.quests.main.stage) == 9
	quests.from_data(old_save.call(6, "active"))
	moved = moved and int(quests.quests.main.stage) == 6 and str(quests.step_of(quests.quests.main).get("reveal", "")) == "keeps"
	quests.from_data(old_save.call(18, "done"))
	moved = moved and int(quests.quests.main.stage) == WQuests.MAIN.size()
	flags.erase("done_main")
	# A world with no room for keeps: the step passes by itself
	quests.start_new()
	var all_ruins := ruins
	ruins = ruins.filter(func(x): return x.kind != "keep")
	quests.quests.main.stage = books_i
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var skipped: bool = int(quests.quests.main.stage) == books_i + 1
	ruins = all_ruins
	var all_ok: bool = placed and asked and marked and points and found and once and to_ione and each and handed and unmarked and reveal and moved and skipped
	print("KEEPS asked=%s marked=%s points=%s found=%s once=%s to_ione=%s each=%s handed=%s unmarked=%s reveal=%s moved=%s skipped=%s" % [asked, marked, points, found, once, to_ione, each, handed, unmarked, reveal, moved, skipped])
	print("KEEPS all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the early road (early9). "Sell all trinkets" sells only plain trinkets (never a keepsake, a named
## find, Order Coin, or what a task asks); Old Hal's measure is a tale with a step for each piece shown (plate, ward,
## then salt-crust plate); a second fire in hard ground puts a camp on the way (its tale played through); each keep
## gives up its day-book its own way (the Salt Keep's keeper put down, the Marsh Keep's riddle answered, the Basalt
## Keep's fire kept by night), an older save mid-step still finishes, and a wanted notice never stands in front of
## a tale's step in What Now.
func debug_early9() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(12)
	# 1. Selling the trinkets
	for id in ["coin", "fleetfind_0", "home_hook", "icon", "bell", "arm_ring"]:
		inv.take(id, inv.count(id))
	inv.add("coin", 10)
	inv.add("fleetfind_0", 1)
	inv.add("home_hook", 1)
	inv.add("icon", 3)
	inv.add("bell", 2)
	inv.add("arm_ring", 2)
	quests.quests["early9_ask"] = {"id": "early9_ask", "title": "A Ring", "giver": "maud", "at": "cinderwick", "stage": 0, "have": 0, "state": "active", "reward": {},
		"steps": [{"t": "gather", "item": "arm_ring", "n": 2, "who": "maud", "text": "Bring Maud two arm-rings.", "ask": "Rings.", "say": "Rings."}]}
	var plain: int = ui.sell_price("icon") * 3 + ui.sell_price("bell") * 2
	var valued: bool = ui._junk_value() == plain
	var salt0 := inv.count("salt")
	ui._talking = "hesk_marro"   # (as from the trade screen)
	ui._sell_junk()
	var sold: bool = inv.count("icon") == 0 and inv.count("bell") == 0 and inv.count("salt") == salt0 + plain
	var kept: bool = inv.count("coin") == 10 and inv.count("fleetfind_0") == 1 and inv.count("home_hook") == 1 and inv.count("arm_ring") == 2
	quests.quests.erase("early9_ask")
	ui.close_all()
	print("EARLY9 sell valued=%s sold=%s kept=%s" % [valued, sold, kept])
	# 2. Old Hal's measure: a piece shown, a step done
	for id in ["scrap_plate", "salt_plate", "obsidian_plate", "far_plate", "veil", "spore_mask", "gas_mask", "goggles", "tar_boots", "ember_cloak"]:
		inv.take(id, inv.count(id))
	for slot in ["body", "neck", "face", "eyes", "feet", "cloak"]:
		arms.wear.erase(slot)
	var hal_opts := func(qid: String) -> Array:
		return quests.talk_options("hal").filter(func(o): return (o[1] as Callable).get_bound_arguments().size() > 0 and str((o[1] as Callable).get_bound_arguments()[0]) == qid)
	flags["most_lit"] = 1
	flags.erase("done_smith1")
	quests.quests.erase("story_smith1")
	quests.quests.erase("story_smith2")
	quests.offers["kiln"] = []
	quests._offer_stories()
	var offered: bool = (quests.offers.get("kiln", []) as Array).any(func(o): return o.get("story", "") == "smith1")
	var no_second: bool = not (quests.offers.get("kiln", []) as Array).any(func(o): return o.get("story", "") == "smith2")
	var o1: Dictionary = quests._story_offer("smith1")
	o1.state = "active"
	quests.quests[o1.id] = o1
	var none_yet: bool = hal_opts.call(o1.id).is_empty()
	inv.add("scrap_plate", 1)
	var shows1: bool = hal_opts.call(o1.id).size() == 1
	var said1 := str(hal_opts.call(o1.id)[0][1].call()) if shows1 else ""
	await get_tree().create_timer(0.3).timeout
	var step1: bool = int(quests.quests[o1.id].stage) == 1 and "ward" in said1 and hal_opts.call(o1.id).is_empty()
	arms.wear["neck"] = "veil"
	var shows2: bool = hal_opts.call(o1.id).size() == 1
	if shows2:
		hal_opts.call(o1.id)[0][1].call()
	await get_tree().create_timer(0.3).timeout
	var done1: bool = quests.quests[o1.id].state == "done" and flags.has("done_smith1")
	flags["most_lit"] = 2
	quests._offer_stories()
	var next_up: bool = (quests.offers.get("kiln", []) as Array).any(func(o): return o.get("story", "") == "smith2")
	var o2: Dictionary = quests._story_offer("smith2")
	o2.state = "active"
	quests.quests[o2.id] = o2
	var scrap_not: bool = hal_opts.call(o2.id).is_empty()
	inv.add("salt_plate", 1)
	if hal_opts.call(o2.id).size() == 1:
		hal_opts.call(o2.id)[0][1].call()
	await get_tree().create_timer(0.3).timeout
	var done2: bool = quests.quests[o2.id].state == "done" and flags.has("done_smith2")
	var smith_ok: bool = offered and no_second and none_yet and shows1 and step1 and shows2 and done1 and next_up and scrap_not and done2
	print("EARLY9 smith offered=%s no_second=%s none_yet=%s plate=%s ward=%s done=%s salt=%s done2=%s" % [offered, no_second, none_yet, step1, shows2, done1, scrap_not, done2])
	# 3. A camp on the way to a second fire in hard ground (or none, where the second fire is in easy ground)
	lit.clear()
	lit.append(0)
	flags["most_lit"] = 1
	var bi := next_dark_beacon(gpos(WPlaces.spos("cinderwick")))
	var hard: bool = tier_at(gpos(WPlaces.bpos(bi))) >= 3
	var picked: Dictionary = quests.way_pick()
	var as_world: bool = (not picked.is_empty()) == hard or (hard and picked.is_empty())   # (a hard world with no ruin by the way has none)
	var way_ok: bool = as_world and (picked.is_empty() or quests.story("way2").pitch.contains(str(picked["{A.n}"])))
	flags["most_lit"] = 3
	var not_late: bool = quests.way_pick().is_empty()
	flags["most_lit"] = 1
	# Played through on a camp picked as if the second fire stood in hard ground
	var subs: Dictionary = picked if not picked.is_empty() else quests.way_pick(1)
	if subs.is_empty():
		# (no plain ruin by the way in this world: any plain ruin of the near waste stands in for the camp)
		var home := WPlaces.spos("cinderwick")
		var near_r: Array = ruins.filter(func(r): return str(r.get("far", "")) == "" and not r.has("rare") and r.kind != "keep" and not WPlaces.NAMED_RUINS.has(r.id) and tier_at(r.pos) <= 2)
		near_r.sort_custom(func(a, b): return Vector2(a.pos.x, a.pos.z).distance_to(home) < Vector2(b.pos.x, b.pos.z).distance_to(home))
		if not near_r.is_empty():
			var r0: Dictionary = near_r[0]
			subs = {"{A}": str(r0.id), "{A.n}": str(r0.name), "{A.dir}": WPlaces.dir_word(home, Vector2(r0.pos.x, r0.pos.z)), "{B.n}": str(WPlaces.BEACONS[bi].name), "{T}": "3"}
	var camp_ok := false
	if not subs.is_empty():
		var st: Dictionary = quests._filled(WQuests.STORIES.way2.duplicate(true), subs)
		var o3 := {"id": "story_way2", "story": "way2", "title": st.title, "giver": st.giver, "at": st.at, "pitch": st.pitch, "steps": st.steps, "reward": st.reward, "stage": 0, "have": 0, "state": "active"}
		quests.quests[o3.id] = o3
		var rp: Vector3 = quests.target_of(o3)
		var between: bool = rp != null and tier_at(rp) <= 2
		quests.on_event("move", {"pos": rp})
		await get_tree().create_timer(0.3).timeout
		var reached: bool = int(quests.quests.story_way2.stage) == 1
		for i in 8:
			quests.on_event("kill", {"pos": rp + Vector3(3, 0, 0)})
		await get_tree().create_timer(0.3).timeout
		var broke: bool = int(quests.quests.story_way2.stage) == 2
		var wo: Array = quests.talk_options("wren").filter(func(x): return str(x[0]).contains(str(subs["{A.n}"])))
		if wo.size() == 1:
			wo[0][1].call()
		await get_tree().create_timer(0.3).timeout
		camp_ok = between and reached and broke and quests.quests.story_way2.state == "done"
		print("EARLY9 way hard=%s camp=%s between=%s reached=%s broke=%s" % [hard, subs["{A.n}"], between, reached, broke])
	quests.quests.erase("story_way2")
	print("EARLY9 way picked=%s as_world=%s not_late=%s done=%s" % [not picked.is_empty(), way_ok, not_late, camp_ok])
	# 4. The keeps, each its own way
	var ks: Array = quests.keeps()
	var books_i: int = WQuests.MAIN.map(func(x): return x.t).find("books")
	var q: Dictionary = quests.quests.main
	q.stage = books_i
	q.state = "active"
	q.have = 0
	for key in q.keys():
		if str(key).begins_with("open_") or str(key).begins_with("cached_") or str(key).begins_with("held_") or key == "gave":
			q.erase(key)
	quests._place_things("main")
	for k in ks:
		inv.take(k.book, inv.count(k.book))
	var by_land := {}
	for k in ks:
		by_land[k.land] = k
	var chest_has := func(k: Dictionary) -> bool:
		var cid: String = str(k.id) + "_0"
		crates[cid].day = day - 10
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var got: bool = bag.count(k.book) > 0
		if got:
			bag.take(k.book, bag.count(k.book))
			containers[cid] = bag.to_data()
			inv.add(k.book, 1)
		return got
	var ways: bool = ks.all(func(k): return str(k.way) in ["delve", "riddle", "hold"])
	var shut: bool = ks.all(func(k): return quests.keep_why(str(k.id) + "_0") != "" and not chest_has.call(k))
	var salt_ok := true
	var marsh_ok := true
	var basalt_ok := true
	if by_land.has("salt"):
		var k: Dictionary = by_land.salt
		player.global_position = k.pos + Vector3(8, 1, 0)
		var hint: bool = quests._keep_hint(q, k).contains("keeper")
		quests._keep_t.erase("salt")
		quests.keep_tick()
		var e = quests._keeper.get("salt")
		var rose: bool = e != null and is_instance_valid(e) and e.is_alive() and e.champion == "plated" and str(e.get_meta("wanted_name", "")) == WPlaces.KEEPS.salt.keeper
		if rose:
			e.die(false)   # only gone (as at dawn): still shut, and it rises again
		await get_tree().create_timer(0.2).timeout
		var gone_shut: bool = not q.get("open_salt", false)
		quests._keep_t.erase("salt")
		quests.keep_tick()
		var e2 = quests._keeper.get("salt")
		var again: bool = e2 != null and is_instance_valid(e2) and e2.is_alive() and e2 != e
		if again:
			e2.hp = 0.0
			e2.die(true)
		await get_tree().create_timer(0.3).timeout
		var opened: bool = q.get("open_salt", false) and quests.keep_why(str(k.id) + "_0") == ""
		var book: bool = chest_has.call(k)
		salt_ok = hint and rose and gone_shut and again and opened and book
		print("EARLY9 salt hint=%s rose=%s gone_shut=%s again=%s opened=%s book=%s" % [hint, rose, gone_shut, again, opened, book])
	if by_land.has("marsh"):
		var k: Dictionary = by_land.marsh
		quests._riddle_heard = false
		# Not answered, it points to Ione, never to the keep itself
		player.global_position = k.pos + Vector3(8, 1, 0)
		var nx = quests._books_next(q)[0]
		var to_ione: bool = nx is Vector3 and (nx as Vector3).distance_to(k.pos) > 1.0 and quests._keep_hint(q, k).contains("Ione")
		var ask: Array = quests.talk_options("ione").filter(func(x): return str(x[0]) == WQuests.RIDDLE_ASK)
		var told: String = str(ask[0][1].call()) if ask.size() == 1 else ""
		var answers: Array = quests.talk_options("ione").filter(func(x): return WQuests.RIDDLE_ANSWERS.any(func(a): return str(a[0]) == str(x[0])))
		var wrong := ""
		var right := ""
		for a in answers:
			var good := false
			for ra in WQuests.RIDDLE_ANSWERS:
				if str(ra[0]) == str(a[0]):
					good = bool(ra[1])
			if not good and wrong == "":
				wrong = str(a[1].call())
		await get_tree().create_timer(0.2).timeout
		var still_shut: bool = not q.get("open_marsh", false) and wrong == WQuests.RIDDLE_WRONG
		for a in quests.talk_options("ione"):
			for ra in WQuests.RIDDLE_ANSWERS:
				if bool(ra[1]) and str(ra[0]) == str(a[0]):
					right = str(a[1].call())
		await get_tree().create_timer(0.3).timeout
		var opened: bool = q.get("open_marsh", false) and right == WQuests.RIDDLE_RIGHT
		var book: bool = chest_has.call(k)
		marsh_ok = to_ione and told == WQuests.RIDDLE and answers.size() == 3 and still_shut and opened and book
		print("EARLY9 marsh to_ione=%s told=%s answers=%d still_shut=%s opened=%s book=%s" % [to_ione, told == WQuests.RIDDLE, answers.size(), still_shut, opened, book])
	if by_land.has("basalt"):
		var k: Dictionary = by_land.basalt
		player.global_position = k.pos + Vector3(8, 1, 0)
		var at: Vector3 = k.pos
		var count_near := func() -> int:
			return enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and Vector2(x.global_position.x, x.global_position.z).distance_to(Vector2(at.x, at.z)) < WQuests.HOLD_R).size()
		for x in enemies.duplicate():
			if is_instance_valid(x) and x.is_alive() and Vector2(x.global_position.x, x.global_position.z).distance_to(Vector2(at.x, at.z)) < 80.0:
				x.die(false)
		await get_tree().create_timer(0.2).timeout
		night = false
		quests._keep_t.erase("basalt")
		quests.keep_tick()
		var day_quiet: bool = count_near.call() == 0
		night = true
		clock = 23.0
		quests._keep_t.erase("basalt")
		quests.keep_tick()
		await get_tree().create_timer(0.2).timeout
		var came: bool = count_near.call() >= 1
		for i in WQuests.HOLD_N - 1:
			quests.on_event("kill", {"pos": at + Vector3(10, 0, 0)})
		var counting: bool = int(q.get("held_basalt", 0)) == WQuests.HOLD_N - 1 and not q.get("open_basalt", false) and quests._keep_hint(q, k).contains("%d / %d" % [WQuests.HOLD_N - 1, WQuests.HOLD_N])
		quests.on_event("dawn", {})
		var reset: bool = int(q.get("held_basalt", 0)) == 0
		for i in WQuests.HOLD_N:
			quests.on_event("kill", {"pos": at + Vector3(10, 0, 0)})
		await get_tree().create_timer(0.3).timeout
		var opened: bool = q.get("open_basalt", false)
		night = false
		clock = 12.0
		var book: bool = chest_has.call(k)
		basalt_ok = day_quiet and came and counting and reset and opened and book
		print("EARLY9 basalt day_quiet=%s came=%s counting=%s reset=%s opened=%s book=%s" % [day_quiet, came, counting, reset, opened, book])
	# Handed in, the step is done
	for o in quests.talk_options("ione"):
		o[1].call()
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(0.3).timeout
	var handed: bool = int(q.stage) == books_i + 1
	# An older save mid-step: a book already taken from its chest is not asked again, the rest go their ways, and
	# what is done is kept through a save
	var old := {"quests": {"main": {"id": "main", "title": "The Dead Beacons", "giver": "maud", "main": true, "steps": [], "stage": books_i, "have": 1, "state": "active", "reward": {},
		"gave": ["salt_daybook"], "cached_marsh_daybook": true, "mv": WQuests.MAIN_V}}, "offers": {}, "next": 1}
	quests.from_data(old)
	q = quests.quests.main
	var old_ok: bool = int(q.stage) == books_i and quests.books_left(q).size() == ks.size() - 1
	if by_land.has("marsh"):
		old_ok = old_ok and quests.keep_why(str(by_land.marsh.id) + "_0") == ""   # its book was had already
	if by_land.has("basalt"):
		old_ok = old_ok and quests.keep_why(str(by_land.basalt.id) + "_0") != ""
		quests._open_keep("basalt")
		quests.from_data(quests.to_data().duplicate(true))
		q = quests.quests.main
		old_ok = old_ok and q.get("open_basalt", false) and chest_has.call(by_land.basalt)
	if by_land.has("marsh"):
		inv.add("marsh_daybook", 1)
	quests._sent.clear()   # (the same books were handed in a moment ago, above)
	for o in quests.talk_options("ione"):
		o[1].call()
		await get_tree().create_timer(0.3).timeout
	await get_tree().create_timer(0.3).timeout
	old_ok = old_ok and int(quests.quests.main.stage) == books_i + 1
	var keeps_ok: bool = ways and shut and salt_ok and marsh_ok and basalt_ok and handed and old_ok
	print("EARLY9 keeps ways=%s shut=%s salt=%s marsh=%s basalt=%s handed=%s old=%s" % [ways, shut, salt_ok, marsh_ok, basalt_ok, handed, old_ok])
	# 5. A wanted notice never stands in front of a tale's step
	var k5 := "cinderwick"
	wanted.from_data({})
	for i in WWanted.HOME_FROM:
		if not i in lit:
			lit.append(i)
	wanted.post_due()
	var c: Dictionary = wanted.cur(k5)
	var wn_ok := false
	if not c.is_empty():
		var wopts: Array = wanted.talk_options(k5)
		if wopts.size() == 1:
			wopts[0][1].call()
		await get_tree().create_timer(0.2).timeout
		player.global_position = (c.pos as Vector3) + Vector3(5, 1, 0)
		for qid in quests.quests.keys():
			if not quests.quests[qid].get("main", false) and quests.quests[qid].state == "active":
				quests.quests[qid].state = "done"
		var alone: bool = str(what_now()[1].title).begins_with("Wanted")
		var o4: Dictionary = quests._story_offer("smith1")
		o4.state = "active"
		quests.quests["early9_tale"] = o4
		var tale_first: bool = not str(what_now()[1].title).begins_with("Wanted")   # (the tale, or a great one close by)
		quests.quests.erase("early9_tale")
		wn_ok = alone and tale_first
		print("EARLY9 wanted alone=%s tale_first=%s" % [alone, tale_first])
	var all_ok: bool = valued and sold and kept and smith_ok and way_ok and not_late and camp_ok and keeps_ok and wn_ok
	print("EARLY9 all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the fourth road's filling (0.37). Dren's last order is on the beacon road between the eighth fire
## and Corvin's talk (found already, or no Command Dome, it passes by itself; an older save keeps its place); a
## rare place stands in each home land, in danger 1 to 3, with its find and its small lasting use, and the waste's
## ruins nearest it point the way; Hob the Round-Walker tells his three tales across the six lands and walks on with
## each; renown is paced to the first far trip and the late game; and the olive ship's book goes to Nell, at the cove
## itself, with Solveig's answer by letter at the next dawn.
func debug_road4() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	for i in inv.general_size():
		inv.take_slot(i)
	var bits: Array = []
	var take_out := func(cid: String, item: String) -> int:
		# Opens a chest, and moves what it holds of one thing into the pack; how many there were
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var n := bag.count(item)
		if n > 0:
			bag.take(item, n)
			containers[cid] = bag.to_data()
			inv.add(item, n)
		return n
	# 1. The Last Order on the beacon road
	var lo_i: int = WQuests.MAIN.map(func(x): return str(x.get("item", ""))).find(WQuests.LAST_ORDER)
	var coals_i: int = WQuests.MAIN.map(func(x): return str(x.get("key", ""))).find("coals")
	var placed_ok: bool = lo_i > 0 and WQuests.MAIN[lo_i - 1].t == "count" and int(WQuests.MAIN[lo_i - 1].n) == 8 \
		and str(WQuests.MAIN[lo_i + 1].get("who", "")) == "sigrun" and str(WQuests.MAIN[lo_i + 2].get("who", "")) == "corvin" and coals_i == lo_i + 3
	var dome: bool = crates.has("rare_command_0")
	var q: Dictionary = quests.quests.main
	flags.erase("rarefind_rare_command")
	q.stage = lo_i
	q.state = "active"
	q.have = 0
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var waits: bool = int(q.stage) == lo_i if dome else int(q.stage) == lo_i + 1
	var points: bool = not dome or (quests.target_of(q) is Vector3 and (quests.target_of(q) as Vector3).distance_to(crates.rare_command_0.pos) < 1.0)
	var found := true
	if dome:
		# The order-safe gives the order once (no second one for the road), and the road moves on with it in the pack
		var n_got: int = take_out.call("rare_command_0", WQuests.LAST_ORDER)
		quests.refresh_hud()
		await get_tree().create_timer(0.5).timeout
		found = n_got == 1 and inv.count(WQuests.LAST_ORDER) == 1 and int(q.stage) == lo_i + 1
	var opts: Array = quests.talk_options("sigrun")
	var said: String = str(opts[0][1].call()) if opts.size() == 1 else ""
	await get_tree().create_timer(0.4).timeout
	var read: bool = said.contains("breathes") and int(q.stage) == lo_i + 2 and quests.step_of(q).get("who", "") == "corvin"
	# Found already in this world (an older save): the step passes by itself; and a world with no Command Dome too
	flags["rarefind_rare_command"] = true
	q.stage = lo_i
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var by_itself: bool = int(q.stage) == lo_i + 1
	flags.erase("rarefind_rare_command")
	var cd = crates.get("rare_command_0")
	crates.erase("rare_command_0")
	q.stage = lo_i
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	by_itself = by_itself and int(q.stage) == lo_i + 1
	if cd != null:
		crates["rare_command_0"] = cd
	# Older saves: one at the eighth count stays (and comes to the order when the eighth burns); one already at
	# Corvin's (the old seventeenth) keeps its place there, on by two; a v1 save at its coals step comes to the coals
	# step; the road done stays done
	var old_save := func(stage: int, state: String, mv: int) -> Dictionary:
		return {"quests": {"main": {"id": "main", "title": "The Dead Beacons", "giver": "maud", "main": true, "steps": [], "stage": stage, "have": 0, "state": state, "reward": {}, "mv": mv}}, "offers": {}, "next": 1}
	quests.from_data(old_save.call(16, "active", 2))
	var moved: bool = int(quests.quests.main.stage) == lo_i - 1 and int(quests.step_of(quests.quests.main).get("n", 0)) == 8
	quests.from_data(old_save.call(17, "active", 2))
	moved = moved and int(quests.quests.main.stage) == lo_i + 2 and str(quests.step_of(quests.quests.main).get("who", "")) == "corvin"
	quests.from_data(old_save.call(18, "active", 2))
	moved = moved and int(quests.quests.main.stage) == coals_i
	quests.from_data(old_save.call(16, "active", 1))
	moved = moved and int(quests.quests.main.stage) == coals_i
	quests.from_data(old_save.call(20, "done", 2))
	moved = moved and int(quests.quests.main.stage) == WQuests.MAIN.size()
	quests.from_data(quests.to_data().duplicate(true))
	moved = moved and int(quests.quests.main.stage) == WQuests.MAIN.size()
	flags.erase("done_main")
	quests.start_new()
	var order_ok: bool = placed_ok and waits and points and found and read and by_itself and moved
	bits.append("order step=%d placed=%s dome=%s waits=%s points=%s found=%s read=%s by_itself=%s moved=%s" % [lo_i, placed_ok, dome, waits, points, found, read, by_itself, moved])
	# 2. The home lands' rare places: one in each, in danger 1 to 3, with its chest and find; the nearest plain
	# ruins point to it; its find does its small thing
	var homes := true
	var hinted := 0
	var lands: Array = []
	for id in WRares.home_ids():
		var rd := WRares.of(id)
		var rs: Array = ruins.filter(func(x): return x.id == id)
		if rs.size() != 1:
			homes = false
			lands.append("%s=none" % rd.land)
			continue
		var r: Dictionary = rs[0]
		var t := tier_at(r.pos)
		var gap := INF
		for o in ruins:
			if o.id != r.id:
				gap = minf(gap, Vector2(o.pos.x, o.pos.z).distance_to(Vector2(r.pos.x, r.pos.z)))
		var good: bool = land_at(r.pos) == str(rd.land) and t >= 1 and t <= 3 and crates.has(id + "_0") and Items.DB.has(str(rd.find)) and gap >= 100.0 \
			and r.has("home") and not r.has("far") and WPlaces.ruin_story(id, r.kind) != ""
		# The plain ruins near it: the nearest tells its way (or there are none within reach)
		var near: Array = ruins.filter(func(x): return WRares._hint_kind(x) and Vector2(x.pos.x, x.pos.z).distance_to(Vector2(r.pos.x, r.pos.z)) < WRares.HINT_REACH)
		var told: bool = near.is_empty() or near.any(func(x): return ruin_tale(x).contains(str(rd.name)))
		if not near.is_empty() and told:
			hinted += 1
		good = good and told
		homes = homes and good
		lands.append("%s=%s(danger %d, %d m out, %d m clear, %s)" % [rd.land, good, t, int(Vector2(r.pos.x, r.pos.z).distance_to(WPlaces.start)), int(gap), "guard" if rd.has("guard") else "rite"])
	bits.append("homes " + " ".join(lands) + " hinted=%d" % hinted)
	# Their finds: a guarded chest gives its find once; a rite wants its things (and the Oak the dark), then gives
	var finds := true
	var uses := true
	for id in WRares.home_ids():
		if not ruins.any(func(x): return x.id == id):
			continue
		var rd := WRares.of(id)
		var f := str(rd.find)
		inv.take(f, inv.count(f))
		if rd.has("guard"):
			var got: int = take_out.call(id + "_0", f)
			crates[id + "_0"].day = day - 10
			var again: int = take_out.call(id + "_0", f)
			finds = finds and got == 1 and again == 0 and inv.count(f) == 1
		else:
			var rt: Dictionary = rd.rite
			flags.erase("rite_" + id)
			var refused := true
			if rt.has("night"):
				night = false
				rare_rite(id)
				refused = not flags.has("rite_" + id)
				night = true
			if rt.has("item"):
				inv.take(str(rt.item), inv.count(str(rt.item)))
				rare_rite(id)
				refused = refused and not flags.has("rite_" + id)
				inv.add(str(rt.item), int(rt.n))
			rare_rite(id)
			await get_tree().create_timer(0.2).timeout
			night = false
			finds = finds and refused and flags.has("rite_" + id) and inv.count(f) == 1 and (not rt.has("item") or inv.count(str(rt.item)) == 0)
		# Its use: carried, the land's ward (the hook: more for each place first found)
		if WRares.HOME_WARDS.has(f):
			var land := str(WRares.HOME_WARDS[f])
			var with_it := home_find_use(land)
			inv.take(f, 1)
			uses = uses and with_it and not home_find_use(land) and str(rd.land) == land
			inv.add(f, 1)
		else:
			uses = uses and f == "home_hook" and WRares.HOOK_XP > 1.0
	bits.append("finds=%s uses=%s" % [finds, uses])
	var rares_ok: bool = homes and finds and uses
	# 3. Hob the Round-Walker: met by the first station; his tales go out across the six lands, and he walks on
	var hob_ok := people.has("hob") and wayfarer != null
	var steps_seen: Array = []
	if hob_ok:
		for sid in WWayfarer.TALES:
			flags.erase("done_" + sid)
			quests.quests.erase("story_" + sid)
		quests.offers.erase(WWayfarer.AT)
		wayfarer.local_tick(5.0)
		var at0: bool = (people.hob.pos as Vector3).distance_to(gpos(wayfarer.stop_pos(0))) < 1.0 and wayfarer.stop == 0
		var station0: bool = not WPlaces.ruin_at.has("rare_ash") or Vector2(people.hob.pos.x, people.hob.pos.z).distance_to(WPlaces.ruin_at.rare_ash) < 20.0
		flags["most_lit"] = 2
		quests.offer_stories()
		var early: bool = quests.offers_from("hob").is_empty()
		flags["most_lit"] = 3
		var walked := 0
		var tales_ok := true
		for ti in WWayfarer.TALES.size():
			var sid: String = WWayfarer.TALES[ti]
			flags["most_lit"] = maxi(3, int(WQuests.STORIES[sid].get("fires", 3)))   # (the second waits for five fires, 0.38)
			quests.offer_stories()
			var offered: bool = quests.offers_from("hob").any(func(o): return o.get("story", "") == sid)
			if not WIsleFolk.tale_ready(self, sid):
				steps_seen.append("%s=not_here" % sid)
				break
			var told_at: Vector3 = people.hob.pos
			quests.rq_accept(Net.me(), WWayfarer.AT, "story_" + sid)
			await get_tree().create_timer(0.3).timeout
			var tq: Dictionary = quests.quests.get("story_" + sid, {})
			var ok := offered and str(tq.get("state", "")) == "active"
			# He walks on ahead as soon as the tale is taken up, and hears its end at the next station
			wayfarer.local_tick(5.0)
			ok = ok and wayfarer.stop == ti + 1
			match sid:
				"round1":
					var got: int = take_out.call("rare_dunes_0", "round_bead")
					quests.refresh_hud()
					await get_tree().create_timer(0.5).timeout
					ok = ok and got == 1 and int(tq.stage) == 1
				"round2":
					var at: Vector3 = quests.target_of(tq)
					night = true
					for k in 8:
						quests.on_event("kill", {"pos": at + Vector3(4, 0, 0), "kind": "saltbone"})
					night = false
					quests.on_event("dawn", {})
					await get_tree().create_timer(0.3).timeout
					ok = ok and int(tq.stage) == 1
				"round3":
					var had := inv.count("round_string") == 1
					var at: Vector3 = quests.target_of(tq)
					quests.on_event("move", {"pos": at + Vector3(3, 0, 0)})
					await get_tree().create_timer(0.5).timeout
					ok = ok and had and int(tq.stage) == 1 and inv.count("round_string") == 0
			var to_hob: bool = quests.target_of(tq) is Vector3 and (quests.target_of(tq) as Vector3).distance_to(people.hob.pos) < 1.0
			var said_h := ""
			for o in quests.talk_options("hob"):
				said_h = str(o[1].call())
			await get_tree().create_timer(0.5).timeout
			ok = ok and to_hob and said_h.length() > 60 and flags.has("done_" + sid)
			var before: Vector3 = told_at
			wayfarer.local_tick(5.0)
			var gone_on: bool = wayfarer.stop == ti + 1 and (people.hob.pos as Vector3).distance_to(gpos(wayfarer.stop_pos(ti + 1))) < 1.0 \
				and (before.distance_to(people.hob.pos) > 30.0 or not WPlaces.ruin_at.has(WWayfarer.STOPS[ti + 1]))
			if gone_on:
				walked += 1
			ok = ok and gone_on
			tales_ok = tales_ok and ok
			steps_seen.append("%s=%s" % [sid, ok])
		# The lands his tales go out to: all six of the waste's
		var spanned := {}
		for sid in WWayfarer.TALES:
			for st in WQuests.STORIES[sid].steps:
				if WRares.RARES.has(str(st.get("ruin", st.get("crate", "")).trim_suffix("_0"))):
					spanned[WRares.RARES[str(st.get("ruin", st.get("crate", ""))).trim_suffix("_0")].land] = true
		for id in WWayfarer.STOPS:
			spanned[WRares.RARES[id].land] = true
		hob_ok = at0 and station0 and early and tales_ok and walked == 3 and spanned.size() == 6
		bits.append("hob at_first=%s station=%s early=%s tales=%s walked=%d lands=%d" % [at0, station0, early, " ".join(steps_seen), walked, spanned.size()])
	else:
		bits.append("hob none")
	# 4. Renown: the far name (2) near the first far trip, the mantle (8) late; the first far town gives two steps
	var title_at := int(WSkills.RENOWN_REWARDS.title.at)
	var mantle_at := int(WSkills.RENOWN_REWARDS.mantle.at)
	var sk0 := skills
	skills = WSkills.new()
	skills.level = 25
	var far_k := ""
	for k in WPlaces.SETTLEMENTS:
		if town_roads.far_town(k):
			far_k = k
			break
	var vis0 := visited.duplicate()
	for k in visited.keys():
		if town_roads.far_town(str(k)):
			visited.erase(k)
	var fp := gpos(WPlaces.spos(far_k))
	player.place(fp + Vector3(0, 1, 0), 0.0)
	_visit_check()
	var welcomed: bool = skills.renown == 2 and skills.reward_why("title") == ""
	var r0 := skills.renown
	for k in WPlaces.SETTLEMENTS:
		if town_roads.far_town(k) and k != far_k:
			player.place(gpos(WPlaces.spos(k)) + Vector3(0, 1, 0), 0.0)
			_visit_check()
			break
	var once: bool = skills.renown == r0
	skills = sk0
	visited = vis0
	var renown_ok: bool = title_at == 2 and mantle_at == 8 and WSkills.FAR_WELCOME >= 2 * WSkills.RENOWN_STEP and WSkills.FAR_RENOWN > 0.5 and welcomed and once
	bits.append("renown title_at=%d mantle_at=%d far=%.2f welcome=%d welcomed=%s once=%s" % [title_at, mantle_at, WSkills.FAR_RENOWN, WSkills.FAR_WELCOME, welcomed, once])
	# 5. The olive ship's book: burnt by Gaffer, or given to Nell at the cove itself, Solveig answering by letter
	var cs: Array = WQuests.STORIES.cove2.steps
	var ch: Dictionary = cs.filter(func(x): return x.t == "choose")[0]
	var whos: Array = (ch.opts as Array).map(func(o): return str(o.who))
	var same_place: bool = whos.all(func(pk): return str(WPlaces.PEOPLE[pk].at) == "cove")
	var letter: bool = "solveig" not in whos and WQuests.SOLVEIG_GIVE.size() > 0 and "Solveig" in WQuests.SOLVEIG_LETTER
	var short := INF
	if people.has("nell") and WPlaces.ruin_at.has("wreck_kala_0"):
		short = Vector2(people.nell.pos.x, people.nell.pos.z).distance_to(WPlaces.ruin_at.wreck_kala_0)
	var olive_ok: bool = whos.size() == 2 and "gaffer" in whos and "nell" in whos and same_place and letter
	bits.append("olive who=%s same_place=%s letter=%s leg=%s" % [whos, same_place, letter, str(int(short)) if short != INF else "none"])
	for b in bits:
		print("ROAD4 " + b)
	var all_ok: bool = order_ok and rares_ok and hob_ok and renown_ok and olive_ok
	print("ROAD4 order=%s rares=%s hob=%s renown=%s olive=%s" % [order_ok, rares_ok, hob_ok, renown_ok, olive_ok])
	print("ROAD4 all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the fifth beasts and the waste's ruins (0.41). Quietglass and the Thousand Domes have their own beasts
## (two prey, one hunter), with bodies and drops the far errands there want; each of the waste's six old ruin kinds
## has at least eight lines, and a waste ruin's line names the next ruin where it points; neighbouring ruins of a kind
## never share a look, and the looks are built differently; ruin happenings roll by danger, and each is done once.
func debug_beasts5() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	for i in inv.general_size():
		inv.take_slot(i)
	# 1. Fauna on the two isles: what grazes is the isle's own, each kind is built, and it drops what the isle wants
	var fauna_ok := true
	var seen := {}
	for land in ["quiet", "domes"]:
		var kinds: Array = WBeast.FAR_FAUNA.get(land, [])
		fauna_ok = fauna_ok and kinds.size() == 3 and kinds.filter(func(k): return WBeast.KINDS[k].has("bite")).size() == 1
		var spots: Array = ruins.filter(func(x): return str(x.get("far", "")) == land and not x.has("rare"))
		var isle: Array = terrain.isles.filter(func(il): return str(il.key) == land)
		if not isle.is_empty():
			# (and a few spots of open ground on the isle itself, should its ruins stand where nothing grazes)
			for k in 8:
				var q: Vector2 = isle[0].c + Vector2.from_angle(k * TAU / 8.0) * float(isle[0].r) * 0.45
				spots.append({"pos": Vector3(q.x, terrain.height_at(q.x, q.y), q.y)})
		var got := {}
		for sp in spots.slice(0, 16):
			for id in beasts.keys():
				_w_beast_gone(id)
			player.place(sp.pos + Vector3(0, 1.0, 0), 0.0)
			await get_tree().process_frame
			for t in 14:
				_beast_t = 0.0
				_beast_tick(0.1)
			for id in beasts:
				if is_instance_valid(beasts[id]):
					got[beasts[id].kind] = true
			if got.size() >= 2:
				break
		seen[land] = got.keys()
		fauna_ok = fauna_ok and not got.is_empty() and got.keys().all(func(k): return k in kinds)
		fauna_ok = fauna_ok and beast_land(Vector3(isle[0].c.x, 0, isle[0].c.y)) == land if not isle.is_empty() else false
	for id in beasts.keys():
		_w_beast_gone(id)
	var built := 0
	var drops_ok := true
	var wanted_ok := true
	for land in ["quiet", "domes"]:
		var goods: Array = (WQuests.FAR_GOODS[land] as Array).map(func(g): return str(g[0]))
		var own := 0
		for k in WBeast.FAR_FAUNA.get(land, []):
			var b := _w_beast(910000 + built, k, player.global_position + Vector3(4.0 + built, 0.5, 0))
			await get_tree().process_frame
			if is_instance_valid(b) and b._body != null and b._body.get_child_count() > 0:
				built += 1
			drops_ok = drops_ok and (b.spec.drops as Array).all(func(dd): return Items.DB.has(dd[0]))
			if (b.spec.drops as Array).any(func(dd): return str(dd[0]) in goods):
				own += 1
			b.take(99999.0, Net.me())
			await get_tree().process_frame
			drops_ok = drops_ok and not b.is_alive()
		wanted_ok = wanted_ok and own >= 2
	wanted_ok = wanted_ok and Items.RECIPES.any(func(rc): return rc.cost.has("pale_pelt")) and Items.RECIPES.any(func(rc): return rc.cost.has("crab_shell"))
	fauna_ok = fauna_ok and built == 6 and drops_ok and wanted_ok
	print("BEASTS5 fauna=%s seen=%s built=%d drops=%s wanted=%s" % [fauna_ok, seen, built, drops_ok, wanted_ok])
	# 2. Lines: eight or more for each old kind, and every waste ruin's line told whole (its pointer filled in)
	var lines_ok: bool = OLD_RUIN_KINDS.all(func(k): return (WPlaces.RUIN_STORIES.get(k, []) as Array).size() >= 8)
	var waste: Array = ruins.filter(func(x): return str(x.kind) in OLD_RUIN_KINDS and not x.has("far") and not x.has("isle"))
	var pointed := 0
	for r in waste:
		var raw := WPlaces.ruin_story(str(r.id), str(r.kind))
		var told := ruin_tale(r)
		if "<" in told or told == "":
			lines_ok = false
		if "<near>" in raw and WRares.home_hint(self, r) == "":
			pointed += 1
			lines_ok = lines_ok and not "the next place along" in told
	var per_kind := {}
	for k in OLD_RUIN_KINDS:
		per_kind[k] = (WPlaces.RUIN_STORIES[k] as Array).size()
	print("BEASTS5 lines=%s per_kind=%s waste=%d pointed=%d" % [lines_ok, per_kind, waste.size(), pointed])
	# 3. Looks: no two ruins of a kind within LOOK_APART share one; every kind shows more than one; old places kept
	var same := 0
	var pairs := 0
	var near_same := 0
	var used := {}
	for i in waste.size():
		var a: Dictionary = waste[i]
		var la := ruin_look(a)
		if not WPlaces.NAMED_RUINS.has(str(a.id)):
			used[str(a.kind) + str(la)] = true
		for j in range(i + 1, waste.size()):
			var b: Dictionary = waste[j]
			if b.kind != a.kind or WPlaces.NAMED_RUINS.has(str(a.id)) or WPlaces.NAMED_RUINS.has(str(b.id)):
				continue
			if Vector2(a.pos.x, a.pos.z).distance_to(Vector2(b.pos.x, b.pos.z)) < LOOK_APART:
				pairs += 1
				if ruin_look(b) == la:
					same += 1
	# The nearest of a kind (within LOOK_APART) never looks the same
	for a in waste:
		if not _looks_ruin(a):
			continue
		var nb = null
		for b in waste:
			if b.id == a.id or b.kind != a.kind or not _looks_ruin(b):
				continue
			var d := Vector2(a.pos.x, a.pos.z).distance_to(Vector2(b.pos.x, b.pos.z))
			if d < LOOK_APART and (nb == null or d < Vector2(a.pos.x, a.pos.z).distance_to(Vector2(nb.pos.x, nb.pos.z))):
				nb = b
		if nb != null and ruin_look(nb) == ruin_look(a):
			near_same += 1
	var varied := OLD_RUIN_KINDS.filter(func(k): return range(RUIN_LOOKS).filter(func(l): return used.has(k + str(l))).size() >= 2).size()
	# Each look is built differently (what stands there), with the same dice
	var differ := 0
	var at0: Vector3 = player.global_position + Vector3(40, 0, 40)
	for k in OLD_RUIN_KINDS:
		var sigs := {}
		for l in RUIN_LOOKS:
			var nd := Node3D.new()
			add_child(nd)
			nd.position = at0
			var rd := RandomNumberGenerator.new()
			rd.seed = 77
			WDress.ruin(self, k, nd, rd, "ash", l)
			var names: Array = []
			for c in nd.find_children("*", "Node3D", true, false):
				if c is MeshInstance3D and (c as MeshInstance3D).mesh:
					names.append(str((c as MeshInstance3D).mesh.resource_name if (c as MeshInstance3D).mesh.resource_name != "" else (c as MeshInstance3D).mesh.get_class()))
			names.sort()
			sigs[str(names.size()) + ":" + ",".join(names).md5_text()] = true
			nd.queue_free()
		if sigs.size() == RUIN_LOOKS:
			differ += 1
	# The old places stand where they did: the ruins' places and the vault chests are the dice's, as before
	var kept := true
	for r in waste:
		if str(r.kind) == "vault" and crates.has(str(r.id) + "_1"):
			var want: Vector3 = Vector3(r.pos.x, 0, r.pos.z) + Vector3(0, 0, 3.5).rotated(Vector3.UP, float(r.get("yaw", 0.0)))
			var c1: Vector3 = crates[str(r.id) + "_1"].pos
			kept = kept and Vector2(c1.x, c1.z).distance_to(Vector2(want.x, want.z)) < 0.05
	var looks_ok: bool = near_same == 0 and same * 10 <= pairs and varied == OLD_RUIN_KINDS.size() and differ == OLD_RUIN_KINDS.size() and kept
	print("BEASTS5 looks=%s pairs=%d same=%d nearest_same=%d varied=%d differ=%d kept=%s" % [looks_ok, pairs, same, near_same, varied, differ, kept])
	# 4. Happenings: rolled by danger (squatters only on the gentle ground, no nests at danger 1), each taken up once
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var by_tier := {}
	for t in range(1, 6):
		var c := {"squatter": 0, "cache": 0, "nest": 0}
		for i in 400:
			c[WRuinEvents.pick(t, false, rng)] += 1
		by_tier[t] = c
	var gentle_only := range(50).all(func(_i): return WRuinEvents.pick(3, true, rng) == "squatter")
	var roll_ok: bool = gentle_only and by_tier[1].nest == 0 and by_tier[1].squatter > by_tier[1].cache and by_tier[5].nest > by_tier[5].squatter \
		and by_tier[3].cache > 0 and by_tier[3].nest > 0 and by_tier[3].squatter > 0
	# A real roll at a ruin: some of many come up, and each sets a happening down where every machine sees it
	var rolled := 0
	var test_r: Dictionary = waste[waste.size() / 2]
	for i in 60:
		var kd: String = ruin_events.roll(test_r, 4, false, rng)
		if kd != "":
			rolled += 1
			ruin_events.end(str(test_r.id), false)
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	await get_tree().process_frame
	roll_ok = roll_ok and rolled >= 5 and rolled <= 40
	print("BEASTS5 rolls=%s tiers=%s gentle=%s rolled=%d/60" % [roll_ok, by_tier, gentle_only, rolled])
	var done := {}
	var spot: Vector3 = test_r.pos
	player.place(spot + Vector3(0, 1.0, 0), 0.0)
	await get_tree().process_frame
	for kd in ["squatter", "cache", "cache", "nest"]:
		var rid := "%s_test_%d" % [kd, done.size()]
		var at := spot + Vector3(8.0, 0, 0)
		at.y = terrain.height_at(at.x, at.z)
		_w_ruin_event(rid, kd, at, 3, 99 + done.size())
		var have_before := _pack_total()
		var hp0: float = player.health
		if kd == "squatter":
			ruin_events.use(rid)   # nothing to eat: no trade
			var refused: bool = ruin_events.active.has(rid) and _pack_total() == have_before
			inv.add("meat", 1)
			ruin_events.use(rid)   # the first word: they ask, and nothing is taken yet
			var asked: bool = ruin_events.active.has(rid) and _pack_total() == have_before + 1
			ruin_events.use(rid)
			# Fed, they trade once and stay by their fire (no vanishing); spoken to again, nothing more
			var have_fed := _pack_total()
			var stayed: bool = ruin_events.active.has(rid) and is_instance_valid(ruin_events.active[rid].node) and bool(ruin_events.active[rid].get("fed", false))
			inv.add("meat", 1)
			ruin_events.use(rid)
			var once: bool = _pack_total() == have_fed + 1
			ruin_events.host_tick(WRuinEvents.FED_STAY + 1.0)   # and in a while they move on
			done["squatter"] = refused and asked and stayed and once and have_fed > have_before and not ruin_events.active.has(rid)
		elif kd == "cache":
			player.crouch_k = 1.0 if not done.has("cache_low") else 0.0
			ruin_events.use(rid)
			var got: bool = not ruin_events.active.has(rid) and _pack_total() > have_before
			if not done.has("cache_low"):
				done["cache_low"] = got and player.health == hp0
			else:
				done["cache_sprung"] = got and player.health < hp0
			player.crouch_k = 0.0
		else:
			# Not while its makers are about it; then it is searched
			var f = _spawn_one("spider", at, 1.0, 3.0, true)
			await get_tree().process_frame
			ruin_events.use(rid)
			var held: bool = ruin_events.active.has(rid)
			for e in enemies:
				if is_instance_valid(e):
					e.queue_free()
			await get_tree().process_frame
			ruin_events.use(rid)
			done["nest"] = (held or f == null) and not ruin_events.active.has(rid) and _pack_total() > have_before
		player.health = player.max_health
	# One left alone goes
	_w_ruin_event("left_test", "cache", spot + Vector3(-8, 0, 0), 2, 7)
	ruin_events.host_tick(WRuinEvents.LAST + 1.0)
	done["fades"] = not ruin_events.active.has("left_test")
	done["flags"] = flags.has("ruinev_squatter") and flags.has("ruinev_cache") and flags.has("ruinev_nest")
	var events_ok: bool = roll_ok and done.values().all(func(v): return v) and done.size() == 6
	print("BEASTS5 events=%s done=%s" % [events_ok, done])
	var all_ok: bool = fauna_ok and lines_ok and looks_ok and events_ok
	print("BEASTS5 all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the shrine-bowl trials (WBowls). No teller speaks of a bowl before the eighth fire; then the coals
## step points to them, and on each shore the teller gives the tale, the helper the oil, and the bowl's vigil
## brings that shore's own forms and, at the last, its named warden; kept, it pays once (standing in both towns,
## experience, the journal), gives one coal and only one, the coal is trailed at night until it leaves the
## shore, and the teller pays. The record lives through a save, and an older save (bowls lit the old way, coals
## in the pack, or past the step) stays whole.
func debug_coals() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(8)
	for c in COALS:
		inv.take(c, inv.count(c))
	for land in WBowls.BOWLS:
		for f in ["shrine_", "bowlcoal_", "trial_"]:
			flags.erase(f + land)
		quests.quests.erase("story_" + str(WBowls.BOWLS[land].tale))
		flags.erase("done_" + str(WBowls.BOWLS[land].tale))
	var tales: Array = WBowls.BOWLS.values().map(func(b): return "story_" + str(b.tale))
	var offered_tale := func() -> int:
		var n := 0
		for k in quests.offers:
			for o in quests.offers[k]:
				if tales.has(str(o.get("id", ""))):
					n += 1
		return n
	# Before the eighth fire the tellers keep quiet about their bowls
	lit.clear()
	flags.erase("most_lit")
	for k in quests.offers:
		quests.offers[k] = (quests.offers[k] as Array).filter(func(o): return not tales.has(str(o.get("id", ""))))
	quests.refresh_offers()
	var quiet: bool = offered_tale.call() == 0
	# Eight fires, and the coals step: it points to the first shore's teller
	for i in 8:
		lit.append(i)
	flags["most_lit"] = 8
	flags["turned"] = true
	quests.offer_stories()
	var opened: bool = offered_tale.call() == 3
	var coals_i: int = WQuests.MAIN.map(func(x): return str(x.get("key", ""))).find("coals")
	var mq: Dictionary = quests.quests.main
	mq.stage = coals_i
	mq.state = "active"
	var hint0: String = quests.next_hint(mq)
	var t0 = quests.target_of(mq)
	var first_teller: Dictionary = WPlaces.PEOPLE[str(WBowls.BOWLS.frost.teller)]
	var pointed: bool = str(first_teller.name) in hint0 and t0 is Vector3 and (t0 as Vector3).distance_to(people[str(WBowls.BOWLS.frost.teller)].pos) < 1.0 \
		and "Halvard" in quests.step_text(mq)
	var wn: Dictionary = what_now()[0]
	pointed = pointed and str(first_teller.name) in str(wn.text)
	print("COALS quiet=%s opened=%s pointed=%s (%s)" % [quiet, opened, pointed, hint0])
	var all_ok: bool = quiet and opened and pointed
	for land in ["frost", "sun", "steppe"]:
		var bd: Dictionary = WBowls.of(land)
		var sb := shrine_bowl(land)
		var sid: String = str(bd.tale)
		var st: Dictionary = WQuests.STORIES[sid]
		if sb.is_empty():
			print("COALS %s nobowl" % land)
			all_ok = false
			continue
		# The teller's tale, then the helper's oil
		var told: bool = quests._find_offer(st.at, "story_" + sid) >= 0 and str(st.giver) == str(bd.teller) and str(st.pitch).length() > 200
		quests.rq_accept(Net.me(), st.at, "story_" + sid)
		await get_tree().create_timer(0.2).timeout
		var q: Dictionary = quests.quests.get("story_" + sid, {})
		inv.take("oil", inv.count("oil"))
		for o in quests.talk_options(str(bd.helper)):
			o[1].call()
		await get_tree().create_timer(0.4).timeout
		var oiled: bool = inv.count("oil") == 2 and quests.step_of(q).get("t", "") == "trial"
		var tq = quests.target_of(q)
		var to_bowl: bool = tq is Vector3 and (tq as Vector3).distance_to(sb.pos) < 1.0
		var hint_bowl: bool = str(bd.name).replace("The ", "the ") in str(coal_hint(sb)[0])
		# The vigil: the shore's own forms, then its warden; it holds once the warden is down
		player.place(sb.pos + Vector3(3, 0.6, 3), 0.0)
		await get_tree().create_timer(0.5).timeout
		_clear_near(sb.pos, 200.0)
		var rep0: Array = (bd.towns as Array).map(func(t): return int(rep.get(t, 0)))
		var xp0: int = skills.xp + skills.level * 100000
		_shrine_bowl_used(sb)
		await get_tree().create_timer(0.3).timeout
		var kind := WBowls.trial(land)
		var c_pre := inv.count(str(sb.coal))
		var began: bool = bowl_vigils.has(land) and inv.count("oil") == 1 and absf(float(bowl_vigils[land]) - WBowls.VIGIL) < 2.0
		if kind != "hold":
			began = trials.active(land) and inv.count("oil") == 1 and str(trials.runs[land].kind) == kind and not bowl_vigils.has(land)
		var seen := {}
		var wnm := {"w": ""}   # (a dictionary: the check below is a lambda, and keeps it by reference)
		var waves := 0
		var moved := false   # the warden's own move came (Hrimkell's breath, the Abbess's glare, Tarkhan's horn)
		var kill_near := func(at: Vector3, r: float) -> void:
			for e in enemies:
				if not is_instance_valid(e) or not e.is_alive() or e.global_position.distance_to(at) > r:
					continue
				if e.has_meta("bowl_warden"):
					wnm.w = "%s/%s/%s" % [e.get_meta("wanted_name", ""), e.variant if e.variant != "" else e.kind, e.champion]
				elif e.has_meta("rush") or e.has_meta("trial"):
					seen[e.variant if e.variant != "" else e.kind] = true
				for k in 40:
					if not e.is_alive():
						break
					e.hurt(e.max_hp + e.plate + 1000.0, Vector3.FORWARD)
		if kind == "hold":
			var spared := false
			for guard in 160:
				if not bowl_vigils.has(land):
					break
				# kept at the bowl: a blow from the waves can knock the keeper out of its light
				if player.global_position.distance_to(sb.pos) > 6.0:
					player.place(sb.pos + Vector3(3, 0.6, 3), 0.0)
				_bowl_tick(2.0)
				await get_tree().process_frame
				# The warden is spared a while, to see his breath: stepped out of the light it blows the flame back
				var wd = _bowl_warden.get(land)
				if not spared and wd != null and is_instance_valid(wd) and wd.is_alive():
					spared = true
					var v0 := float(bowl_vigils[land])
					player.place(sb.pos + Vector3(14, 0.6, 14), 0.0)   # out of the light (8 m), still keeping the bowl (50 m)
					await get_tree().create_timer(0.2).timeout
					_bowl_breath[land] = 0.5
					_bowl_tick(1.0)
					moved = float(bowl_vigils[land]) > v0 + WBowls.BREATH_COST - 2.0
					player.place(sb.pos + Vector3(3, 0.6, 3), 0.0)
					await get_tree().create_timer(0.2).timeout
					var v1 := float(bowl_vigils[land])
					_bowl_breath[land] = 0.5
					_bowl_tick(1.0)
					moved = moved and float(bowl_vigils[land]) <= v1
				kill_near.call(sb.pos, 140.0)
				waves += 1
		elif kind == "carry":
			# Carried toward the shade: the wall comes on behind, the Abbess stands in the road and glares, the
			# shore's forms come at the coal; broken, the coal settles in the shade
			var goal: Vector3 = trials.runs[land].goal
			var wall0 := 0.0
			for guard in 60:
				if not trials.active(land):
					break
				var r: Dictionary = trials.runs[land]
				var f := clampf(float(guard + 1) / 10.0, 0.0, 1.0)
				var at: Vector3 = sb.pos.lerp(goal, f)
				player.place(Vector3(at.x, terrain.height_at(at.x, at.z) + 0.6, at.z), 0.0)
				await get_tree().process_frame
				trials.host_tick(2.5)
				var ab = r.get("warden")
				if ab != null and is_instance_valid(ab) and ab.is_alive() and not moved:
					wall0 = float(r.get("wall", 0.0))
					r.t = maxf(float(r.t), WBowls.CARRY_HEAD + 1.0)
					r.glare_t = 0.1
					trials.host_tick(0.2)
					moved = float(r.get("wall", 0.0)) >= wall0 + WBowls.GLARE_SURGE
				kill_near.call(player.global_position, 160.0)
				waves += 1
		else:
			# The herd runs; the horn turns it; a rider kept close cuts the mare out; Tarkhan stands and falls
			var r: Dictionary = trials.runs[land]
			var dir0 := float(r.dir)
			for guard in 80:
				if not trials.active(land):
					break
				if str(r.get("phase", "herd")) == "herd":
					var hp := trials.herd_pos(land)
					player.place(hp + Vector3(2, 1.0, 0), 0.0)
					await get_tree().process_frame
					if guard == 2:
						r.horn_t = 0.05
					trials.host_tick(1.0)
					if float(r.dir) != dir0:
						moved = true
				else:
					var wd = r.get("warden")
					if wd != null and is_instance_valid(wd):
						player.place(wd.global_position + Vector3(4, 1.0, 0), 0.0)
					await get_tree().process_frame
					kill_near.call(player.global_position, 160.0)
					trials.host_tick(1.0)
				waves += 1
		await get_tree().create_timer(0.5).timeout
		var own: bool = not seen.is_empty() and seen.keys().all(func(k): return k in bd.forms)
		var warden: String = wnm.w
		var warden_ok: bool = warden.begins_with(str(bd.warden_name) + "/" + str(bd.warden) + "/" + str(bd.trait)) and moved
		var carried := true
		if kind == "carry":
			# The coal went straight into the bearer's pack: nothing waits in the bowl
			carried = inv.count(str(sb.coal)) == c_pre + 1 and not flags.has("bowlcoal_" + land)
			if carried:
				flags["bowlcoal_" + land] = true   # (for the checks below, which take it from the bowl)
				inv.take(str(sb.coal), 1)
			_clear_near(player.global_position, 200.0)
			player.place(sb.pos + Vector3(3, 0.6, 3), 0.0)
			await get_tree().create_timer(0.3).timeout
		var kept: bool = not bowl_vigils.has(land) and flags.has("trial_" + land) and flags.has("bowlcoal_" + land) and flags.has("shrine_" + land)
		var paid: bool = true
		for i in (bd.towns as Array).size():
			paid = paid and int(rep.get(bd.towns[i], 0)) >= int(rep0[i]) + WBowls.REP   # (the land's own steps may add to it)
		var paid_rep := paid
		var paid_xp: bool = skills.xp + skills.level * 100000 > xp0
		paid = paid and paid_xp and str(bd.name).replace("The ", "the ") in bowls_journal()
		if not paid:
			print("COALS %s unpaid rep=%s xp=%s (%d -> %d) journal=%s reps=%s" % [land, paid_rep, paid_xp, xp0, skills.xp + skills.level * 100000, bowls_journal(), (bd.towns as Array).map(func(t): return int(rep.get(t, 0)))])
		var stepped: bool = quests.step_of(q).get("t", "") == "choose" and (quests.step_of(q).opts as Array).any(func(o): return str(o.who) == str(bd.teller))
		# One coal, once; it is trailed at night on its shore, and let go off it
		var c0 := inv.count(str(sb.coal))
		_shrine_bowl_used(sb)
		await get_tree().create_timer(0.3).timeout
		var got: bool = inv.count(str(sb.coal)) == c0 + 1 and not flags.has("bowlcoal_" + land)
		_rq_bowl_take(Net.me(), land)
		inv.take("oil", inv.count("oil"))
		_shrine_bowl_used(sb)
		await get_tree().create_timer(0.3).timeout
		var once: bool = inv.count(str(sb.coal)) == c0 + 1 and not bowl_vigils.has(land) and "again" in str((sb.area as Area3D).get_meta("prompt", ""))
		var bearer: bool = int(coal_bearers.get(land, 0)) == Net.me()
		_clear_near(sb.pos, 200.0)
		night = true
		_pursue_t = 0.0
		_coal_pursuit_tick(1.0)
		night = false
		var trail: int = enemies.filter(func(e): return is_instance_valid(e) and e.is_alive() and str(e.get_meta("pursuit", "")) == land and (e.variant if e.variant != "" else e.kind) in bd.forms).size()
		_clear_near(sb.pos, 200.0)
		player.place(gpos(WPlaces.spos("cinderwick")) + Vector3(0, 0.6, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
		_coal_pursuit_tick(1.0)
		var let_go: bool = not coal_bearers.has(land)
		var pursued: bool = bearer and trail > 0 and let_go
		# The teller hears of it, and pays
		var fit0 := inv.count("fittings_storied")
		var mat0 := inv.count(str(bd.material))
		var trep0 := int(rep.get(str(st.at), 0))
		var said := ""
		for o in quests.talk_options(str(bd.teller)):
			said = str(o[1].call())
		await get_tree().create_timer(0.5).timeout
		var thanked: bool = said.length() > 80 and str(q.get("state", "")) == "done" and flags.has("done_" + sid) and inv.count("fittings_storied") == fit0 + 1 \
			and inv.count(str(bd.material)) == mat0 + 4 and int(rep.get(str(st.at), 0)) >= trep0 + int(st.reward.rep)
		var ok: bool = told and oiled and to_bowl and hint_bowl and began and own and warden_ok and kept and paid and stepped and got and once and pursued and thanked and carried
		all_ok = all_ok and ok
		print("COALS %s kind=%s carried=%s moved=%s told=%s oiled=%s to_bowl=%s hint=%s began=%s own=%s %s warden=%s(%s) kept=%s paid=%s stepped=%s got=%s once=%s pursued=%s(%d) thanked=%s ticks=%d" % [land, kind, carried, moved, told, oiled, to_bowl, hint_bowl, began, own, seen.keys(), warden_ok, warden, kept, paid, stepped, got, once, pursued, trail, thanked, waves])
	# With all three coals the ninth bowl's key is had, and nothing more is asked
	var keyed: bool = _has_key(key_for(8)) and quests.next_hint(mq) == ""
	# Through a save: the bowls' record, the tales done, nothing offered twice, no coal waiting
	var wd = str_to_var(var_to_str(world_data()))
	flags = wd.flags
	quests.from_data(wd.quests)
	for b in shrine_bowls:
		_shrine_bowl_show(b)
	var saved: bool = WBowls.BOWLS.keys().all(func(l): return flags.has("trial_" + l) and flags.has("shrine_" + l) and not flags.has("bowlcoal_" + l)) \
		and offered_tale.call() == 0 and WBowls.BOWLS.values().all(func(b): return str(quests.quests.get("story_" + str(b.tale), {}).get("state", "")) == "done") \
		and bowls_journal().begins_with("Shrine-bowls kept:  3 of 3")
	# An older save: bowls lit the old way (no trial kept), its coals in the pack, at the coals step
	for land in WBowls.BOWLS:
		flags.erase("trial_" + land)
		flags.erase("bowlcoal_" + land)
		flags["shrine_" + land] = true
		quests.quests.erase("story_" + str(WBowls.BOWLS[land].tale))
		flags.erase("done_" + str(WBowls.BOWLS[land].tale))
	var old_save := func(stage: int, state: String) -> Dictionary:
		return {"quests": {"main": {"id": "main", "title": "The Dead Beacons", "giver": "maud", "main": true, "steps": [], "stage": stage, "have": 0, "state": state, "reward": {}, "mv": WQuests.MAIN_V}}, "offers": {}, "next": 1}
	quests.from_data(old_save.call(coals_i, "active"))
	for b in shrine_bowls:
		_shrine_bowl_show(b)
	var old_kept: bool = int(quests.quests.main.stage) == coals_i and _has_key(key_for(8)) and quests.next_hint(quests.quests.main) == "" \
		and offered_tale.call() == 3 and bowls_journal() == ""
	# ... the same without its coals: the bowls want keeping (no free coal), and the hint goes to the bowl
	for c in COALS:
		inv.take(c, inv.count(c))
	var sbf := shrine_bowl("frost")
	_shrine_bowl_used(sbf)
	await get_tree().create_timer(0.3).timeout
	var no_free: bool = inv.count("coal_frost") == 0 and not bowl_vigils.has("frost") and "again" in str((sbf.area as Area3D).get_meta("prompt", "")) \
		and "Frost Bowl" in quests.next_hint(quests.quests.main)
	# ... and past the step, or the road done: it stays where it was
	quests.from_data(old_save.call(coals_i + 1, "active"))
	var past: bool = int(quests.quests.main.stage) == coals_i + 1 and quests.step_of(quests.quests.main).get("who", "") == "maud"
	quests.from_data(old_save.call(WQuests.MAIN.size(), "done"))
	past = past and int(quests.quests.main.stage) == WQuests.MAIN.size() and str(quests.quests.main.state) == "done"
	flags.erase("done_main")
	all_ok = all_ok and keyed and saved and old_kept and no_free and past
	print("COALS keyed=%s saved=%s old_kept=%s no_free=%s past=%s" % [keyed, saved, old_kept, no_free, past])
	print("COALS all=%s" % all_ok)
	get_tree().quit()


## Testing aid: Wanted (WWanted). No notice before the second fire; then a home town posts a named one of its own
## land 300-900 m out at danger 2 or worse (a Far Shore town waits to be reached); taken up, it shows on the compass
## and in What Now; it rises as a champion with its escort when one comes near (again if it was only gone), and
## slain it leaves its mark; the mark brought in pays coin and standing (and the third of a land a fitting), the name
## goes into the town's record and the next notice goes up after a day; the record lives through a save, an old
## save without one loads and posts afresh, and a town stops at its cap.
func debug_wanted() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(6)
	var k := "cinderwick"
	var land := wanted.land_of(k)
	wanted.from_data({})
	lit.clear()
	flags.erase("most_lit")
	wanted.post_due()
	var not_yet: bool = wanted.cur(k).is_empty()
	for i in WWanted.HOME_FROM:
		lit.append(i)
		_light_beacon(i, true)
	wanted.post_due()
	var c: Dictionary = wanted.cur(k)
	var posted := not c.is_empty()
	if not posted:
		print("WANTED posted=false")
		print("WANTED all=false")
		get_tree().quit()
		return
	var cpos: Vector3 = c.pos
	var dist := Vector2(cpos.x, cpos.z).distance_to(WPlaces.spos(k))
	var named: bool = str(c.name).length() > 6 and " the " in str(c.name)
	var native: bool = forms_at(cpos).has(str(c.form)) and not str(c.form) in WWanted.NOT_NAMED
	var in_land: bool = land_at(cpos) == land and str(c.land) == land
	var spot: bool = dist >= WWanted.RMIN and dist <= WWanted.RMAX and tier_at(cpos) >= 2 and int(c.tier) >= 2
	var same: bool = wanted.notice_for(k, 0).name == c.name and (wanted.notice_for(k, 0).pos as Vector3).distance_to(cpos) < 0.01
	var shore_waits: bool = wanted.cur("hearthholm").is_empty()
	print("WANTED notice %s: %s, a %s of %s, %d m out, danger %d, %d coin" % [k, c.name, c.form, c.land, int(dist), int(c.tier), int(c.coin)])
	# Seen in the town, taken up: the compass and What Now show where
	var shown: bool = wanted.panel_lines(k).size() == 1 and str(wanted.panel_lines(k)[0][0]).begins_with("Wanted: ")
	var opts: Array = wanted.talk_options(k)
	var said: String = str(opts[0][1].call()) if opts.size() == 1 else ""
	await get_tree().create_timer(0.2).timeout
	var taken: bool = c.taken and said != "" and wanted.talk_options(k).is_empty()
	var marked: bool = wanted.marks().any(func(m): return (m[0] as Vector3).distance_to(cpos) < 0.01)
	# The town's people show it (and the map draws it)
	ui.open_dialogue("maud")
	await get_tree().process_frame
	var screens: bool = ui._panel_name == "talk"
	ui._open("map")
	await get_tree().process_frame
	await get_tree().process_frame
	screens = screens and ui._panel_name == "map"
	ui.close_all()
	player.place(gpos(WPlaces.spos(k)) + Vector3(0, 0.5, 0), 0.0)
	var wn: Dictionary = what_now()[1]
	var whatnow: bool = str(wn.title).begins_with("Wanted") or wanted.goal(player.global_position).get("title", "") == "Wanted: %s" % c.name
	# It rises when one comes near: a champion with its escort
	var near_at := cpos + Vector3(30, 0, 0)
	near_at.y = terrain.height_at(near_at.x, near_at.z) + 1.0
	player.place(near_at, 0.0)
	await get_tree().create_timer(0.5).timeout
	wanted.host_tick(1.0)
	await get_tree().create_timer(0.3).timeout
	var e = wanted._foe.get(k)
	var rose: bool = e != null and is_instance_valid(e) and e.is_alive() and e.champion != "" and str(e.get_meta("wanted_name", "")) == c.name and str(c.form) in [e.kind, e.variant]
	var escort: int = enemies.filter(func(x): return is_instance_valid(x) and x.is_alive() and x != e and x.global_position.distance_to(cpos) < 16.0).size()
	# Only gone (as at dawn): it rises again
	if rose:
		e.die(false)
	await get_tree().create_timer(0.3).timeout
	var still: bool = not c.slain
	wanted._spawn_t[k] = 0.0
	wanted.host_tick(1.0)
	e = wanted._foe.get(k)
	var again: bool = still and e != null and is_instance_valid(e) and e.is_alive()
	# Slain, it leaves its mark
	var tok := WWanted.token_of(k, int(c.n))
	for t in 50:
		if e == null or not is_instance_valid(e) or not e.is_alive():
			break
		e.hurt(e.max_hp + e.plate + 1000.0, Vector3.FORWARD)
	await get_tree().create_timer(0.5).timeout
	var bag := ""
	for sid in satchels:
		for it in containers.get(sid, []):
			if it != null and str(it[0]) == tok:
				bag = sid
	var dropped: bool = c.slain and bag != ""
	if bag != "":
		var b := Inventory.new(14)
		b.from_data(containers[bag])
		b.take(tok, 1)
		containers[bag] = b.to_data()
	inv.add(tok, 1)
	var token_named: bool = Items.iname(tok) == "Mark of %s" % c.name
	var back: bool = wanted.goal(player.global_position).get("title", "") == "The price on %s" % c.name
	# Brought in: the price, standing, a fitting (this is the third of the land), the record, and the next later
	var lk := wanted.land_key(k)
	wanted.lands[lk] = WWanted.FITTING_EVERY - 1
	var coin0 := inv.count("coin")
	var fit0 := inv.count("fittings_fine") + inv.count("fittings_rare")
	var rep0 := int(rep.get(k, 0))
	var price := int(c.coin)
	var first_name := str(c.name)
	var copts: Array = wanted.talk_options(k)
	if copts.size() == 1:
		copts[0][1].call()
	await get_tree().create_timer(0.3).timeout
	var paid: bool = inv.count("coin") == coin0 + price and inv.count(tok) == 0
	var fitting: bool = inv.count("fittings_fine") + inv.count("fittings_rare") == fit0 + 1
	var standing: bool = int(rep.get(k, 0)) == rep0 + WWanted.REP
	var record: bool = wanted.hunted(k) == [first_name] and wanted.cur(k).is_empty() and wanted.panel_lines(k).any(func(l): return str(l[0]) == "Hunted for %s: %s" % [WPlaces.SETTLEMENTS[k].name, first_name])
	wanted.post_due()
	var waits: bool = wanted.cur(k).is_empty()
	day += WWanted.WAIT_DAYS
	wanted.post_due()
	var nxt: Dictionary = wanted.cur(k)
	var next_ok: bool = not nxt.is_empty() and int(nxt.n) == 1 and str(nxt.name) != first_name
	# Kept in the world's save; an old save without notices loads and the towns post afresh
	var wd: Dictionary = str_to_var(var_to_str(world_data()))
	wanted.from_data({})
	wanted.from_data(wd.get("wanted", {}))
	var kept: bool = wanted.hunted(k) == [first_name] and str(wanted.cur(k).get("name", "")) == str(nxt.name) and int(wanted.lands.get(lk, 0)) == WWanted.FITTING_EVERY
	var old_wd := wd.duplicate(true)
	old_wd.erase("wanted")
	wanted.from_data(old_wd.get("wanted", {}))
	wanted.post_due()
	var old: bool = str(wanted.cur(k).get("name", "")) == first_name
	# A town stops at its cap
	wanted.from_data(wd.get("wanted", {}))
	wanted.rec(k).hunted = ["a", "b", "c", "d"].slice(0, WWanted.CAP)
	wanted.rec(k).cur = {}
	wanted.post_due()
	var capped: bool = wanted.cur(k).is_empty()
	wanted.from_data(wd.get("wanted", {}))
	var all_ok: bool = not_yet and posted and named and native and in_land and spot and same and shore_waits and shown and taken and marked and screens and whatnow \
		and rose and escort >= 1 and again and dropped and token_named and back and paid and fitting and standing and record and waits and next_ok and kept and old and capped
	print("WANTED not_yet=%s posted=%s named=%s native=%s in_land=%s spot=%s same=%s shore_waits=%s shown=%s taken=%s marked=%s screens=%s whatnow=%s" % [not_yet, posted, named, native, in_land, spot, same, shore_waits, shown, taken, marked, screens, whatnow])
	print("WANTED rose=%s escort=%d again=%s dropped=%s token=%s back=%s paid=%s fitting=%s standing=%s record=%s waits=%s next=%s kept=%s old=%s capped=%s" % [rose, escort, again, dropped, token_named, back, paid, fitting, standing, record, waits, next_ok, kept, old, capped])
	print("WANTED all=%s" % all_ok)
	get_tree().quit()


## Testing aid: festivals (WFestivals). With two towns known and Safe, stepping the days to each season's turn: the
## festival is named the day before (in the season's word, What Now and the compass) at one of them, never the same
## town twice running; on the day the town is dressed and its folk gather, and it is all taken down at dusk; each
## festival's one thing (the games' run, a lantern, the feast, the Naming Day gift) can be done once and pays; the
## town's record and the journal count it; the record lives through a save, and an old save without one loads.
func debug_festivals() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(10)
	festivals.from_data({})
	wanted.from_data({})
	var keep := ["cinderwick", "lanternwell"]
	for k in visited.keys():
		if WPlaces.SETTLEMENTS.has(k) and not k in keep:
			visited.erase(k)
	for k in keep:
		visited[k] = true
		town_roads.safety[k] = 80
		rep[k] = 0
	# Nothing to eat or plant in the pack but what the test gives (a dawn may give some: strip it each time)
	var strip := func():
		for i in inv.slots.size():
			var sl = inv.slots[i]
			if sl != null and str(Items.info(str(sl.id)).get("kind", "")) in ["food", "seed"]:
				inv.take_slot(i)
	var me_n: String = bed_name()
	var hosts: Array = []
	var bits: Array = []
	# The days step on toward the first turn of a season: nothing is named before its eve
	day = WWeather.SEASON_DAYS - 1
	_w_dawn(day)
	festivals.host_tick(1.0)
	var not_yet: bool = festivals.cur.is_empty()
	var ok := {"announced": true, "valid": true, "whatnow": true, "marked": true, "scene": true, "folk": true, "cleared": true, "rotation": true, "paid": true, "once": true, "card": true, "keeper": true}
	var rewards := {}
	for turn in 4:
		var eve: int = WWeather.SEASON_DAYS * (turn + 1)
		day = eve
		clock = 12.0
		_w_dawn(eve)
		var c: Dictionary = festivals.cur
		var kind: int = WWeather.season_of(eve + 1)
		var said: String = season_ahead(eve)
		var host: String = str(c.get("town", ""))
		var fname: String = str(WFestivals.FESTS[kind].the)
		var ann: bool = int(c.get("day", 0)) == eve + 1 and int(c.get("kind", -1)) == kind and said.ends_with("%s keeps %s tomorrow." % [WFestivals.town_name(host), fname])
		ok.announced = ok.announced and ann
		ok.valid = ok.valid and host in keep
		if not hosts.is_empty() and hosts.back() == host:
			ok.rotation = false
		hosts.append(host)
		player.place(gpos(WPlaces.spos(host)) + Vector3(0, 0.5, 14), 0.0)
		var g: Dictionary = festivals.goal(player.global_position)
		ok.whatnow = ok.whatnow and str(g.get("title", "")) == WFestivals.card_of(kind, host) and str(what_now()[1].title) == WFestivals.card_of(kind, host)
		ok.marked = ok.marked and festivals.marks().size() == 1
		if turn == 0:   # the map and the talk screen draw it
			ui._open("map")
			await get_tree().process_frame
			await get_tree().process_frame
			ok.marked = ok.marked and ui._panel_name == "map"
			ui.close_all()
		# The day itself: the town dressed, its folk round the fire
		day = eve + 1
		_w_dawn(day)
		festivals.local_tick(0.6)
		await get_tree().process_frame
		var sc: Node3D = festivals._scene
		var dressed: bool = festivals.active() and sc != null and is_instance_valid(sc) and sc.get_children().filter(func(n): return n is MultiMeshInstance3D).size() == 2 \
			and sc.get_children().any(func(n): return n is WFire)
		ok.scene = ok.scene and dressed
		if turn == 0:
			ui.open_dialogue(WFestivals.giver(host))
			await get_tree().process_frame
			ok.scene = ok.scene and ui._panel_name == "talk"
			ui.close_all()
			ui._open("journal")
			await get_tree().process_frame
			ui.close_all()
		ok.folk = ok.folk and sc != null and sc.get_children().filter(func(n): return n is WTownsfolk).size() == 4
		strip.call()
		var gp: String = WFestivals.giver(host)
		var kp0: Vector3 = festivals._moved.get("pos", people[gp].pos)
		# The keeper stands by the fire for the day, and the gathered folk send one to them by name
		var kp: Vector3 = people[gp].pos
		ok.keeper = ok.keeper and Vector2(kp.x, kp.z).distance_to(WPlaces.spos(host)) < 6.0 and festivals.goal(player.global_position).at == kp
		var fk: Array = sc.get_children().filter(func(n): return n is WTownsfolk) if sc != null else []
		ok.keeper = ok.keeper and not fk.is_empty() and (fk[0] as WTownsfolk).on_talk.is_valid() and str((fk[0] as WTownsfolk).on_talk.call()).contains(str(WPlaces.PEOPLE[gp].name))
		# The day's one thing is pinned at the top of the keeper's talk, never folded away
		if kind == 1:
			ui.open_dialogue(gp)
			await get_tree().process_frame
			ok.keeper = ok.keeper and ui.talk_lines().any(func(l): return str(l[0]) == "I will run the posts.")
			ui.close_all()
		var rep0 := int(rep.get(host, 0))
		var reps0 := {}
		for k in keep:
			reps0[k] = int(rep.get(k, 0))
		var xp0: int = skills.xp
		var lvl0: int = skills.level
		var reward := false
		var words := ""
		match kind:
			1:   # the Long Day games: a run round the four posts, then back to the fire
				var r0 := inv.count("fittings_rare")
				var opts: Array = festivals.talk_options(gp)
				words = str(opts[0][1].call()) if opts.size() == 1 and str(opts[0][0]) == "I will run the posts." else ""
				var ps: Array = festivals.posts()
				for p in ps:
					player.place((p as Vector3) + Vector3(0, 0.5, 0), 0.0)
					festivals.local_tick(9.0)
				player.place(festivals.centre() + Vector3(2, 0.5, 2), 0.0)
				festivals.local_tick(9.0)
				await get_tree().create_timer(0.2).timeout
				reward = words != "" and inv.count("fittings_rare") == r0 + 1 and int(rep.get(host, 0)) == rep0 + 1 and bool(festivals.cur.paid)
			2:   # Lantern Night: a lantern lit, standing in every town known, a word from the dead of each beacon lit
				lit.clear()
				lit.append_array([0, 4])
				var opts: Array = festivals.talk_options(gp)
				words = str(opts[0][1].call()) if opts.size() == 1 else ""
				await get_tree().create_timer(0.2).timeout
				reward = words.count("From the Beacon of") == 2 and keep.all(func(k): return int(rep.get(k, 0)) == int(reps0[k]) + 1)
			3:   # the Hearth Feast: three cooked dishes, and the fellowship fed and rested
				rested = 0.0
				meals.clear()
				inv.add("roast", 3)
				var opts: Array = festivals.talk_options(gp)
				words = str(opts[0][1].call()) if opts.size() == 1 and str(opts[0][0]).contains("Hearth Feast") else ""
				await get_tree().create_timer(0.2).timeout
				reward = words != "" and inv.count("roast") == 0 and rested >= DAY_SECONDS - 1.0 and meals.has("feast") and int(rep.get(host, 0)) == rep0 + 2
			0:   # Naming Day: the town's new child named aloud, a gift to the table, seed back
				births.rec(host).kids.append({"id": 900, "town": host, "name": "Ember", "by": "", "born": world_hours() - 1.0, "seed": 5})
				var asks_first: bool = festivals.talk_options(gp).size() == 1 and str(festivals.talk_options(gp)[0][0]).begins_with("What is")
				inv.add("tuber", 2)
				var s0 := inv.count("tuber_seed")
				var opts: Array = festivals.talk_options(gp)
				words = str(opts[0][1].call()) if opts.size() == 1 and str(opts[0][0]).contains("Naming Day") else ""
				await get_tree().create_timer(0.2).timeout
				reward = asks_first and words.contains("Ember") and inv.count("tuber") == 0 and inv.count("tuber_seed") >= s0 + 3 and int(rep.get(host, 0)) == rep0 + 2
		rewards[kind] = reward
		ok.paid = ok.paid and reward
		# Once each: done, it is not offered again
		ok.once = ok.once and festivals.did(me_n) and not festivals.talk_options(gp).any(func(o): return not str(o[0]).begins_with("What is"))
		ok.card = ok.card and (skills.xp > xp0 or skills.level > lvl0) and festivals.kept_count() == turn + 1
		bits.append("%s@%s:%s" % [WFestivals.FESTS[kind].card, host, reward])
		# Dusk: taken down (on Lantern Night the lanterns go up as it is)
		var parts0 := get_children().filter(func(n): return n is CPUParticles3D).size()
		clock = weather.dusk() + 0.2
		_w_nightfall(day)
		festivals.host_tick(1.0)
		festivals.local_tick(0.6)
		await get_tree().process_frame
		var gone: bool = festivals._scene == null and bool(festivals.cur.over) and not festivals.active()
		gone = gone and people[gp].pos == kp0 and festivals._moved.is_empty()
		if kind == 2:
			gone = gone and get_children().filter(func(n): return n is CPUParticles3D).size() > parts0
		ok.cleared = ok.cleared and gone
	# Every town: its keeper comes to the fire on the day, offers the games there, and goes back at dusk
	var save_fest: Dictionary = festivals.to_data()
	var towns_ok: Array = []
	var towns_bad: Array = []
	day = WWeather.SEASON_DAYS * 6 + 1
	clock = 12.0
	_w_dawn(day)
	for k in WPlaces.SETTLEMENTS:
		var gp: String = WFestivals.giver(k)
		if gp == "" or not people.has(gp):
			towns_bad.append(k + ":none")
			continue
		var home: Vector3 = people[gp].pos
		festivals.cur = {"day": day, "town": k, "kind": 1, "done": [], "runs": {}, "paid": false, "over": false, "lanterns": 0}
		player.place(gpos(WPlaces.spos(k)) + Vector3(0, 0.5, 14), 0.0)
		festivals._scene_t = 0.0
		festivals.local_tick(0.6)
		var kp: Vector3 = people[gp].pos
		var near: bool = Vector2(kp.x, kp.z).distance_to(WPlaces.spos(k)) < 6.0
		var offers: bool = festivals.talk_options(gp).any(func(o): return str(o[0]) == "I will run the posts.")
		festivals.cur.over = true
		festivals._scene_t = 0.0
		festivals.local_tick(0.6)
		var back: bool = people[gp].pos == home
		if near and offers and back:
			towns_ok.append(k)
		else:
			towns_bad.append("%s:near=%s,offers=%s,back=%s" % [k, near, offers, back])
	festivals.from_data(save_fest)
	clock = weather.dusk() + 0.2
	_w_nightfall(day)
	ok.towns = towns_bad.is_empty()
	print("FESTIVALS towns ok=%d/%d bad=%s" % [towns_ok.size(), WPlaces.SETTLEMENTS.size(), towns_bad])
	day = WWeather.SEASON_DAYS * 4 + 1
	# The record and the journal
	var kept_n: int = festivals.kept_count()
	var record: bool = festivals.record(hosts[0]).begins_with("Kept here: ") and festivals.panel_lines(hosts[0]).any(func(l): return str(l[0]).begins_with("Kept here: "))
	var journal: bool = festivals.journal().begins_with("Festivals kept: 4 (") and festivals.journal().contains(WFestivals.card_of(2, hosts[1]))
	# Kept in the world's save; an old save without festivals loads, and the next turn names one
	var wd: Dictionary = str_to_var(var_to_str(world_data()))
	festivals.from_data({})
	festivals.from_data(wd.get("festivals", {}))
	var kept: bool = festivals.kept_count() == 4 and str(festivals.cur.town) == hosts.back() and bool(festivals.cur.over) and festivals.record(hosts[0]).begins_with("Kept here: ")
	var old_wd := wd.duplicate(true)
	old_wd.erase("festivals")
	festivals.from_data(old_wd.get("festivals", {}))
	var old: bool = festivals.cur.is_empty() and festivals.kept_count() == 0
	day = WWeather.SEASON_DAYS * 5
	clock = 12.0
	_w_dawn(day)
	old = old and int(festivals.cur.get("day", 0)) == day + 1
	festivals.from_data(wd.get("festivals", {}))
	# None known: Cinderwick keeps it; known towns but none Safe: the safest
	var vis0 := visited.duplicate()
	var wd0: Dictionary = wanted.to_data()
	wanted.from_data({})
	for k in keep:
		visited.erase(k)
	var fallback: bool = festivals.choose(99, "") == "cinderwick" and festivals.choose(99, "cinderwick") != "cinderwick"
	visited = vis0
	wanted.from_data(wd0)
	town_roads.safety["cinderwick"] = 30
	town_roads.safety["lanternwell"] = 40
	fallback = fallback and festivals.choose(99, "") == "lanternwell"
	town_roads.safety["cinderwick"] = 80
	town_roads.safety["lanternwell"] = 80
	var all_ok: bool = not_yet and kept_n == 4 and record and journal and kept and old and fallback
	for kk in ok:
		all_ok = all_ok and ok[kk]
	print("FESTIVALS %s" % " ".join(bits))
	print("FESTIVALS not_yet=%s announced=%s valid=%s rotation=%s hosts=%s whatnow=%s marked=%s scene=%s folk=%s cleared=%s" % [not_yet, ok.announced, ok.valid, ok.rotation, ",".join(hosts), ok.whatnow, ok.marked, ok.scene, ok.folk, ok.cleared])
	print("FESTIVALS paid=%s once=%s card=%s kept_n=%d record=%s journal=%s kept=%s old=%s fallback=%s" % [ok.paid, ok.once, ok.card, kept_n, record, journal, kept, old, fallback])
	print("FESTIVALS keeper=%s towns=%s" % [ok.keeper, ok.towns])
	print("FESTIVALS all=%s" % all_ok)
	get_tree().quit()


## Testing aid: walks the whole world and works every system a while, so script errors show up.
## Run it twice on one save to check loading what it saved.
func debug_soak() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	var step := func(name: String): print("SOAK %s %.0fs" % [name, (Time.get_ticks_msec() - t0) / 1000.0])
	for it in [["wood", 60], ["scrap", 40], ["cloth", 20], ["stone", 40], ["shells", 60], ["bandage", 4], ["raft", 1], ["sloop", 1], ["t_ash", 1], ["t_salt", 1]]:
		inv.add(it[0], it[1])
	flags["book_ship"] = true
	ui.debug_bench = true
	# Every panel, here at the start
	for tab in ["pack", "wear", "craft", "arms", "build"]:
		ui.open_inventory(tab)
		await get_tree().process_frame
	for f in [ui.open_map, ui.open_journal, ui.open_skills, ui.open_travel]:
		ui.close_all()
		f.call()
		await get_tree().create_timer(0.3).timeout
	ui.close_all()
	step.call("panels")
	# Talk to everyone, and take what work is offered
	quests.refresh_offers()
	await get_tree().create_timer(0.5).timeout
	for pid in WPlaces.PEOPLE:
		ui.open_dialogue(pid)
		await get_tree().process_frame
		ui.close_all()
	for k in quests.offers:
		for o in quests.offers[k]:
			if quests.active().size() < WQuests.MAX_ACTIVE:
				quests.accept(o)
	await get_tree().create_timer(0.5).timeout
	step.call("people active=%d" % quests.active().size())
	# Every town, every isle, the coast and the open sea, a little while each, by day
	clock = 11.0
	var spots: Array = []
	for k in WPlaces.SETTLEMENTS:
		spots.append(WPlaces.spos(k) + Vector2(50, 0))
	for r in ruins.slice(0, 12):
		spots.append(Vector2(r.pos.x, r.pos.z) + Vector2(6, 0))
	for il in terrain.isles:
		spots.append(terrain.isle_heart(il) + Vector2(20, 0))
		spots.append(Vector2(il.c) * 0.92)
	for q in spots:
		player.place(gpos(q) + Vector3(0, 0.4, 0), randf() * TAU)
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(2.5).timeout
	step.call("walked %d places" % spots.size())
	# The weather, all of it
	for kk in WWeather.KINDS:
		shared("_w_weather", [kk, 60.0, randf() * TAU])
		weather.k = 1.0
		await get_tree().create_timer(5.5).timeout
	shared("_w_weather", ["clear", 600.0, 0.0])
	step.call("weather")
	# Boats: launch, board, row, sail, wreck
	var il0: Dictionary = terrain.isles[0]
	var dir2: Vector2 = Vector2(il0.c) / maxf(absf(il0.c.x), absf(il0.c.y))
	var shore := dir2 * 1700.0
	for k in 600:
		shore = dir2 * (1700.0 + k)
		if terrain.height_at(shore.x, shore.y) < WIsles.SEA_Y + 0.6:
			break
	player.place(gpos(shore - dir2 * 3.0) + Vector3(0, 0.3, 0), atan2(-dir2.x, -dir2.y))
	await get_tree().create_timer(1.0).timeout
	for bk in ["raft", "sloop"]:
		launch_boat(bk)
		await get_tree().create_timer(0.6).timeout
		if boats.is_empty():
			break   # no shore found here (this world's land lies otherwise)
		var b: WBoat = boats.values()[boats.size() - 1]
		b.yaw = atan2(dir2.x, dir2.y)
		boat_used(b)
		await get_tree().create_timer(0.5).timeout
		Input.action_press("move_forward")
		await get_tree().create_timer(4.0).timeout
		Input.action_release("move_forward")
		Input.action_press("move_left")
		await get_tree().create_timer(2.0).timeout
		Input.action_release("move_left")
		boat_used(b)
		await get_tree().create_timer(0.5).timeout
	if not boats.is_empty():
		hurt_boat(boats.values()[0], 9999.0)
	await get_tree().create_timer(1.0).timeout
	step.call("boats left=%d" % boats.size())
	# A swim far out, until the deep finds you
	player.place(Vector3(dir2.x * 2700.0, WIsles.SEA_Y, dir2.y * 2700.0), 0.0)
	await get_tree().create_timer(12.0).timeout
	if downed or player.health <= 0.0:
		await get_tree().create_timer(1.0).timeout
	player.health = player.max_health
	player.stamina = 100.0
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(60, 0)), 0.0)
	step.call("swim")
	# A shrine and its powers
	builder._rq_build(1, "shrine", player.global_position + Vector3(3, 0, 0), 0.0)
	builder._rq_build(1, "campfire", player.global_position + Vector3(-4, 0, 2), 0.0)
	await get_tree().create_timer(0.5).timeout
	for t in ["t_ash", "t_salt"]:
		lay_trophy(t)
		take_power(t)
		await get_tree().create_timer(2.0).timeout
	step.call("powers")
	# Night: the seventh, with its raid, and every foe there is
	nights = 6
	clock = weather.dusk() - 0.01
	await get_tree().create_timer(30.0).timeout
	for kk in LesserSpeeb.KINDS:
		var at := player.global_position + Vector3(randf_range(-20, 20), 0, randf_range(15, 25))
		at.y = terrain.height_at(at.x, at.z) + 0.5
		var e = spawn_at(kk, at)
		if e:
			e.hurt(9999.0, Vector3.FORWARD)
		await get_tree().process_frame
	await get_tree().create_timer(20.0).timeout
	player.health = player.max_health
	step.call("night foes=%d great=%s" % [enemies.size(), not great.is_empty()])
	clock = weather.dawn() - 0.01
	await get_tree().create_timer(5.0).timeout
	step.call("dawn day=%d nights=%d" % [day, nights])
	# Through a whole season in a hurry
	for d in 6:
		day += 1
		_w_dawn(day)
		await get_tree().create_timer(0.5).timeout
	step.call("days season=%s" % weather.season().name)
	save_all()
	await get_tree().create_timer(2.0).timeout
	print("SOAK done %.0fs" % [(Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


## Testing aid: a second pilgrim who joins, follows the host about and opens things, for the co-op soak.
func debug_soak_join() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:
		var host = avatars.get(1)
		if host and is_instance_valid(host):
			player.place(host.global_position + Vector3(3, 1.0, 3), 0.0)
		for tab in ["pack", "craft"]:
			ui.open_inventory(tab)
			await get_tree().process_frame
		ui.close_all()
		await get_tree().create_timer(4.0).timeout
	print("SOAKJOIN done day=%d boats=%d quests=%d weather=%s" % [day, boats.size(), quests.active().size(), weather.kind])
	get_tree().quit()


## Testing aid: how many things are drawn about a town, and of what kind (for draw calls).
func debug_drawcount() -> void:
	await get_tree().create_timer(2.0).timeout
	for k in ["cinderwick", WPlaces.SETTLEMENTS.keys()[3]]:
		var c := gpos(WPlaces.spos(k))
		var by := {}
		var total := 0
		var surf := 0
		for g in find_children("*", "GeometryInstance3D", true, false):
			var gi := g as GeometryInstance3D
			if not gi.is_visible_in_tree() or gi.global_position.distance_to(c) > 150.0:
				continue
			if gi.visibility_range_end > 0.0 and gi.global_position.distance_to(c) > gi.visibility_range_end:
				continue
			var top: Node = gi
			while top.get_parent() != self and top.get_parent() != null:
				top = top.get_parent()
			var key := "%s/%s" % [top.get_class(), str(top.name).left(14)]
			if gi is MultiMeshInstance3D:
				key = "MULTI " + key
			by[key] = by.get(key, 0) + 1
			total += 1
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				surf += (gi as MeshInstance3D).mesh.get_surface_count()
			else:
				surf += 1
		if OS.get_environment("WHY") != "":
			var why := {}
			for g in find_children("*", "GeometryInstance3D", true, false):
				var gi := g as GeometryInstance3D
				if gi.get_parent() == self or not gi.is_visible_in_tree() or gi.global_position.distance_to(c) > 150.0:
					continue
				var rs := []
				if gi is MeshInstance3D:
					var mm := gi as MeshInstance3D
					if mm.get_child_count() > 0: rs.append("kids")
					if mm.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: rs.append("shadowonly")
					if mm.transparency != 0.0: rs.append("transp")
					if mm.mesh is ImmediateMesh: rs.append("immediate")
				else:
					rs.append(gi.get_class())
				var q: Node = gi
				while q != self and q != null:
					if q.get_script() != null: rs.append("script:" + q.get_script().resource_path.get_file())
					for mk in q.get_meta_list():
						if mk == "body":
							var b = q.get_meta("body")
							if b is Object and is_instance_valid(b) and (b as Object).has_meta("on_interact"): rs.append("body_interact")
						else:
							rs.append("meta:" + str(mk))
					if q is Node3D and not (q as Node3D).visible: rs.append("hidden")
					q = q.get_parent()
				var kk := ",".join(rs)
				why[kk] = why.get(kk, 0) + 1
			for kk in why:
				print("DRAWWHY %s %d" % [kk, why[kk]])
		var keys := by.keys()
		keys.sort_custom(func(a, b): return by[a] > by[b])
		print("DRAW %s instances=%d surfaces=%d" % [k, total, surf])
		for kk in keys.slice(0, 14):
			print("DRAW   %s %d" % [kk, by[kk]])
		for t in get_children():
			if t is Node3D and t.get_class() == "Node3D" and t.global_position.distance_to(c) < 150.0 and t.get_child_count() > 20:
				var kinds := {}
				for ch in t.get_children():
					var kk2 := "%s %s %s" % [ch.get_class(), ch.get_script().resource_path.get_file() if ch.get_script() else "", ch.get_meta_list()]
					kinds[kk2] = kinds.get(kk2, 0) + 1
				print("DRAW  sample %s script=%s meta=%s kids=%s" % [t.name, t.get_script(), t.get_meta_list(), kinds])
				for mi in t.find_children("*", "MeshInstance3D", true, false).slice(0, 4):
					var chain := []
					var q: Node = mi
					while q != t:
						chain.append("%s%s%s" % [q.get_class(), q.get_meta_list(), "S" if q.get_script() else ""])
						q = q.get_parent()
					print("DRAW   mesh vr=%s tr=%s vis=%s chain=%s" % [mi.visibility_range_end, mi.transparency, mi.visible, chain])
				break
	get_tree().quit()


## Testing aid: spilled rounds lie about the waste and can be gathered; a fired gun throws its cases.
func debug_ammo() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var piles: Array = nodes.filter(func(nd): return nd.kind == "ammo")
	var shown := 0
	for nd in piles:
		if (nd.node as Node3D).find_children("*", "MeshInstance3D", true, false).size() > 10:
			shown += 1
	var id: int = piles[0].id
	var item: String = AMMO_PILE_KINDS[id % AMMO_PILE_KINDS.size()]
	var before: int = inv.count(item)
	_rq_gather(Net.me(), id)
	await get_tree().create_timer(0.5).timeout
	var wpn = player.weapon
	wpn.shells = 99
	for i in 5:
		wpn._cool = 0.0
		wpn._try_fire()
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(0.6).timeout
	var cases: int = wpn._cases.filter(func(c): return is_instance_valid(c)).size()
	# A friend's shots throw their cases too
	for i in 3:
		net_fx(2, "gun:pistol9", player.global_position + Vector3(2, 1.5, 0), Vector3(0, 0, -1))
	await get_tree().create_timer(0.2).timeout
	var theirs: int = wpn._cases.filter(func(c): return is_instance_valid(c)).size() - cases
	print("AMMO piles=%d shown=%d gathered=%s cases=%d theirs=%d gun=%s" % [piles.size(), shown, inv.count(item) > before, cases, theirs, wpn.gun()])
	get_tree().quit()


## Testing aid: a pack of box cats comes at the pilgrim, screaming, and dies to a few pellets.
func debug_boxcat() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_open()
	await get_tree().create_timer(0.5).timeout
	var cats: Array = []
	for i in 6:
		var c = _spawn_near("box_cat", player.global_position + Vector3(0, 0, -20), 1.0, 4.0, true)
		if c:
			cats.append(c)
	var d0: float = cats[0].global_position.distance_to(player.global_position)
	await get_tree().create_timer(2.0).timeout
	var d1: float = cats[0].global_position.distance_to(player.global_position) if is_instance_valid(cats[0]) else 0.0
	# Seen at its size: about a metre tall, not shrunk away to nothing
	var tall := 0.0
	if is_instance_valid(cats[0]) and cats[0]._box != null:
		for mi in cats[0]._box.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			tall = maxf(tall, ab.size.y)
	print("BOXCAT made=%d name=%s boxed=%s closed=%s hp=%.0f tall=%.2f" % [cats.size(), cats[0].spec.name, cats[0]._box != null, d1 < d0, cats[0].hp, tall])
	get_tree().quit()


## Testing aid: at a workbench, the Arms tab opens and the Make tab can be entered from it.
func debug_benchtabs() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	ui.debug_bench = true
	var start_tab := "arms"
	var click := "Make"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tab="):
			start_tab = a.substr(4)
		if a.begins_with("click="):
			click = a.substr(6)
	if "busy" in OS.get_cmdline_user_args():
		# The screen as in play: a long quest line, a word said, news, a banner, others in company
		hud.set_objective("Hunt the raiders who have been hosting in the Salt-Pan Caravans, north-west of Cinderwick.   3 / 10")
		hud.say("A long line of words said by someone nearby, to fill the middle of the screen for a while.", 20.0)
		hud.notify("Someone joined the fellowship.")
		hud.set_banner("A banner", "and its small line")
		hud.revelation("A deed", "Remembered, and then faded")
		await get_tree().create_timer(5.5).timeout
	ui.open_inventory(start_tab)
	for f in 5:
		await get_tree().process_frame
	var arms_n: int = ui._body.get_child_count() if ui._body else -1
	var r0: int = ui.redraws
	await get_tree().create_timer(3.0).timeout
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/bench_shot.png")
	print("BENCHREDRAW in3s=%d" % (ui.redraws - r0))
	# Click the Make tab as a mouse would
	var btn: Button = null
	for b in ui.find_children("*", "Button", true, false):
		if (b as Button).text == click and b.is_visible_in_tree():
			btn = b
			break
	var at := btn.get_global_rect().get_center() if btn else Vector2.ZERO
	var over: Array = []
	for c in get_tree().root.find_children("*", "Control", true, false):
		var cc := c as Control
		if cc.is_visible_in_tree() and cc.mouse_filter != Control.MOUSE_FILTER_IGNORE and cc.get_global_rect().has_point(at) and cc != btn:
			over.append("%s(%s)" % [cc.get_class(), cc.name])
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv, true)
	await get_tree().process_frame
	var hov = get_viewport().gui_get_hovered_control()
	var fr: Rect2 = ui._frame.get_global_rect()
	print("BENCHFRAME ", fr)
	var band := Rect2(fr.position.x, 90, fr.size.x, 90)   # where the tab row sits in play (the frame centred on a 900-high screen)
	var blockers := 0
	for c in get_tree().root.find_children("*", "Control", true, false):
		var cc := c as Control
		if cc.is_visible_in_tree() and cc.mouse_filter != Control.MOUSE_FILTER_IGNORE and cc.get_global_rect().intersects(band) and not ui._frame.is_ancestor_of(cc) and cc != ui._frame:
			blockers += 1
			var cl = cc.get_canvas_layer_node()
			print("BENCHBAND %s %s rect=%s layer=%s filter=%d idx=%d texts=%s" % [cc.get_class(), cc.get_path(), cc.get_global_rect(), str(cl.layer) if cl else "none", cc.mouse_filter, cc.get_parent().get_index(), cc.find_children("*", "Label", true, false).map(func(l): return l.text.left(30))])
	print("BENCHBLOCKERS n=%d" % blockers)
	print("BENCHCLICK button=%s at=%s over=%s hovered=%s" % [btn != null, at, over, (hov.get_class() + "(" + str(hov.get_path()) + ")") if hov else "none"])
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		get_viewport().push_input(ev, true)
		await get_tree().process_frame
	await get_tree().process_frame
	var craft_n: int = ui._body.get_child_count() if ui._body else -1
	print("BENCHTABS arms=%d craft=%d tab=%s open=%s" % [arms_n, craft_n, ui._tab, ui._panel_name])
	get_tree().quit()


## Testing aid: a kindled beacon gives its gift, offers three boons, one is taken and works, and it is kept.
func debug_boons() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var t0: int = inv.count("tempered")
	var sp0: float = skills.speed_mult()
	var pk0: int = skills.pack_size()
	player.place(gpos(Vector2(beacon_nodes[0].pos.x + 4.0, beacon_nodes[0].pos.z)) + Vector3(0, 1.0, 0), 0.0)   # stood there when it caught
	await get_tree().physics_frame
	_w_vigil(0, 1.0)
	_w_vigil_end(0, true)
	var gift: bool = inv.count("tempered") > t0
	var offered: int = skills.boon_offer.size()
	var next_shown: bool = is_revealed(gpos(WPlaces.bpos(next_dark_beacon(beacon_nodes[0].pos))))
	await get_tree().create_timer(4.0).timeout
	var opened: bool = ui._panel_name == "boons"
	# Choose Fleet Foot and Packrat by force, to see them work
	skills.boon_offer = ["fleet"]
	var took := skills.take_boon("fleet")
	if cat == null:
		cat = WCat.new().setup(self, WCat.FACES[0], false)
		add_child(cat)
	skills.boon_offer = ["pack_cat"]
	skills.take_boon("pack_cat")
	var faster: bool = skills.speed_mult() > sp0
	var bigger: bool = skills.pack_size() == pk0 + 8
	var back := WSkills.new()
	back.from_data(skills.to_data())
	ui.close_all()
	print("BOONS gift=%s offered=%d opened=%s took=%s faster=%s bigger=%s kept=%s next=%s" % [gift, offered, opened, took, faster, bigger, back.boons.size() == skills.boons.size() and "pack_cat" in back.boons, next_shown])
	get_tree().quit()


## Testing aid: from Cinderwick, looking toward the first dark beacon; saves what is seen.
func debug_horizonshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var c := gpos(WPlaces.spos("cinderwick"))
	var at := c + Vector3(0, 0, 0)
	at.y = terrain.height_at(at.x, at.z) + 0.3
	player.place(at, 0.0)
	var b: Vector3 = beacon_nodes[0].pos
	player.face(b + Vector3(0, 30, 0))
	clock = 15.0
	for k in 40:
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/horizon.png")
	print("HORIZON dist=%d" % int(at.distance_to(b)))
	get_tree().quit()


## Testing aid: What now always has three goals, the road first with a place to go, and shows in the journal.
func debug_whatnow() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var g := what_now()
	var kinds: Array = g.map(func(x): return x.kind)
	ui.open_journal() if ui.has_method("open_journal") else ui._open("journal")
	await get_tree().process_frame
	var shown: bool = ui._panel_name == "journal"
	skills.boon_offer = ["fleet", "pack_cat", "salvager"]
	var boon_first: bool = what_now()[2].title == "A beacon boon waits"
	print("WHATNOW n=%d kinds=%s road_at=%s shown=%s boon=%s first=%s" % [g.size(), ",".join(kinds), g[0].at is Vector3, shown, boon_first, g[0].text.left(40)])
	get_tree().quit()


## Testing aid: a long beacon step names the small next thing, and points the way to it.
func debug_subgoal() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_room(8)
	var q: Dictionary = quests.quests["main"]
	q.stage = 5
	for id in ["beacon_oil", "oil", "herb", "salt"]:
		inv.take(id, inv.count(id))
	var a: String = quests.next_hint(q)
	var to_well: bool = quests.target_of(q).distance_to(gpos(WPlaces.spos("lanternwell"))) < 1.0
	inv.add("oil", 2)
	inv.add("herb", 4)
	inv.add("salt", 10)
	var b: String = quests.next_hint(q)
	inv.add("beacon_oil", 1)
	var c: String = quests.next_hint(q)
	print("SUBGOAL well=%s to_well=%s make=%s carry=%s" % ["Lantern Well" in a, to_well, "workbench" in b, "carry" in c and "Beacon" in c])
	get_tree().quit()


## Testing aid: a roaming event starts near, shows on What now, ends when its foes fall, and gives.
func debug_events() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	clock = 12.0
	events._t = 0.0
	events.host_tick(0.1)
	var started := events.active.size()
	var id: int = events.active.keys()[0] if started > 0 else -1
	var kind: String = events.active[id].kind if id >= 0 else ""
	var wn: Dictionary = what_now()[1]
	var shown: bool = wn.title == WEvents.KINDS.get(kind, {}).get("name", "?")
	if not shown and id >= 0 and wn.get("at") is Vector3:   # a plea or a lair nearer than the event rightly comes first
		var me := player.global_position
		shown = (wn.at as Vector3).distance_to(me) < (events.active[id].pos as Vector3).distance_to(me)
		print("EVENTS nearer: %s" % wn.title)
	var salt0 := inv.count("salt")
	var have0 := 0
	for g in WEvents.GIVES.get(kind, []):
		have0 += inv.count(g[0])
	player.place(events.active[id].pos + Vector3(3, 1, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	if kind in ["star", "cache"]:
		_w_event_end(id, true, Net.me())
	else:
		for f in events.active[id].foes:
			if is_instance_valid(f):
				f.die(false)
		events.host_tick(0.1)
	await get_tree().create_timer(0.5).timeout
	var have1 := 0
	for g in WEvents.GIVES.get(kind, []):
		have1 += inv.count(g[0])
	# Every kind can be made
	var made := 0
	for k in WEvents.KINDS:
		_w_event_start(900 + made, k, player.global_position + Vector3(30 + made * 10, 0, 0))
		made += 1
	await get_tree().process_frame
	print("EVENTS started=%d kind=%s shown=%s ended=%s gave=%s made=%d" % [started, kind, shown, not events.active.has(id), have1 > have0, events.active.size()])
	get_tree().quit()


## Testing aid: walk in at the doors of houses near the start, from a step outside.
func debug_doorwalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var me: Vector3 = player.global_position
	if OS.get_environment("DOOR_TOWN") != "":
		me = gpos(WPlaces.spos(OS.get_environment("DOOR_TOWN")))   # (the doors of another town: DOOR_TOWN=hesk)
	var tdoors := town_build.town_doors.duplicate()
	tdoors.sort_custom(func(a, b): return (a[0] as Vector3).distance_to(me) < (b[0] as Vector3).distance_to(me))
	var tried := 0
	var inside := 0
	for d in tdoors.slice(0, 8):
		var from: Vector3 = d[0]
		var to: Vector3 = d[1]
		player.place(Vector3(from.x, terrain.height_at(from.x, from.z) + 1.0, from.z), 0.0)
		var dir := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
		player.yaw = atan2(-dir.x, -dir.z)
		player.rotation.y = player.yaw
		await get_tree().create_timer(0.4).timeout
		# (its door is shut: opened first, as a pilgrim would)
		var dr: Dictionary = WTownDoors.near((from + to) * 0.5, 2.5)
		if not dr.is_empty() and not WTownDoors.is_open(dr):
			doors.use(dr)
			await get_tree().create_timer(0.9).timeout
		Input.action_press("move_forward")
		var t := 0.0
		var ok := false
		while t < 4.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p: Vector3 = player.global_position
			if Vector2(p.x - to.x, p.z - to.z).length() < 1.2:
				ok = true
				break
		Input.action_release("move_forward")
		tried += 1
		if ok:
			inside += 1
	print("DOORWALK tried=%d inside=%d" % [tried, inside])
	get_tree().quit()


## Testing aid: the towns' doors (WTownDoors). How many hang, of which kinds; a shut one stops a pilgrim's ray and
## an opened one lets it through, and shuts again; a townsperson going through opens it and it shuts behind them;
## none stand open at night or in rain; some stand open on a fair afternoon, and the inns' do.
func debug_towndoors() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(0.5).timeout
	WTownDoors._place_pending()
	var kinds := {}
	for d in WTownDoors.all:
		var kk: String = "knock" if d.knock else ("locked" if d.locked != "" else str(d.kind))
		kinds[kk] = int(kinds.get(kk, 0)) + 1
	var me: Vector3 = player.global_position
	var best := {}
	var bd := INF
	for d in WTownDoors.all:
		if d.knock or d.locked != "" or d.day_open or d.hinges.size() > 1:
			continue
		var dd := (d.at as Vector3).distance_to(me)
		if dd < bd:
			bd = dd
			best = d
	var d: Dictionary = best
	clock = 21.5
	night = true
	var at: Vector3 = d.at
	var out: Vector3 = d.out
	player.place(at + out * 3.0 + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.6).timeout
	var space := get_world_3d().direct_space_state
	var ray := func() -> bool:
		var q := PhysicsRayQueryParameters3D.create(at + out * 1.5 + Vector3(0, 1.0, 0), at - out * 1.5 + Vector3(0, 1.0, 0))
		q.collision_mask = 1
		return not space.intersect_ray(q).is_empty()
	var shut_blocks: bool = ray.call()
	doors.use(d)
	await get_tree().create_timer(1.0).timeout
	var opened := WTownDoors.is_open(d)
	var open_clear: bool = not ray.call()
	var prompt := str((d.body as Node).get_meta("prompt"))
	doors.use(d)
	player.place(at + out * 4.0 + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.4).timeout
	var reshut: bool = not WTownDoors.is_open(d) and ray.call()
	# A townsperson goes in at it
	var folk: WTownsfolk = null
	for f in get_tree().get_nodes_in_group("townsfolk"):
		if f is WTownsfolk and not f._hidden and f.visible:
			folk = f
			break
	var folk_open := false
	var folk_shut := false
	if folk:
		folk.set_process(false)
		folk._enter_cell()
		folk.global_position = at + out * 1.5
		folk._enter_cell()
		folk._way = [at - out * 1.8]
		folk._probe_way = [false]
		for i in 10:
			await get_tree().create_timer(0.1).timeout
			if WTownDoors.is_open(d):
				folk_open = true
				break
		folk.global_position = at - out * 2.5
		folk._way = []
		folk._enter_cell()
		await get_tree().create_timer(2.6).timeout
		folk_shut = not WTownDoors.is_open(d)
		folk.set_process(true)
	# By the hour and the weather
	var open_at := func(h: float, wk: String) -> Array:
		clock = h
		night = h < weather.dawn() or h >= weather.dusk()
		weather.kind = wk
		weather.k = 1.0
		var n := 0
		var inns := 0
		var homes := 0
		for dd in WTownDoors.all:
			if dd.knock or dd.locked != "":
				continue
			homes += 1
			if doors.ambient(dd):
				n += 1
				if dd.day_open:
					inns += 1
		return [n, homes, inns]
	var noon: Array = open_at.call(14.0, "clear")
	var morning: Array = open_at.call(weather.dawn() + 1.5, "clear")
	var later: Array = open_at.call(16.0, "clear")
	var rain: Array = open_at.call(14.0, "rain")
	var late: Array = open_at.call(23.0, "clear")
	var changed := 0
	night = false
	for dd in WTownDoors.all:
		clock = 10.0
		var a0: bool = doors.ambient(dd)
		clock = 13.0
		if a0 != doors.ambient(dd):
			changed += 1
	print("TOWNDOORS kinds=%s near=%.0f shut_blocks=%s opened=%s clear=%s prompt=%s reshut=%s folk_open=%s folk_shut=%s" % [kinds, bd, shut_blocks, opened, open_clear, prompt, reshut, folk_open, folk_shut])
	print("TOWNDOORS noon=%d/%d inns=%d morning=%d later=%d rain=%d night=%d changed=%d" % [noon[0], noon[1], noon[2], morning[0], later[0], rain[0], late[0], changed])
	get_tree().quit()


## Testing aid: a pilgrim walks straight over a house's rug and is not stopped by it.
func debug_rugwalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var base: Vector3 = player.global_position + Vector3(0, 60, 0)
	var n := Node3D.new()
	add_child(n)
	n.global_position = base
	var fb := StaticBody3D.new()
	n.add_child(fb)
	builder._part(n, fb, Vector3(12, 1.0, 12), Vector3(0, -0.5, 0), _m.stone, false)
	town_build._furnish(n, "rug", Vector3(0, 0.02, 0), 0.0)
	player.place(base + Vector3(0, 0.3, 4.0), 0.0)
	player.yaw = 0.0
	player.rotation.y = 0.0
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_forward")
	var t := 0.0
	var crossed := false
	while t < 4.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if player.global_position.z < base.z - 2.5:
			crossed = true
			break
	Input.action_release("move_forward")
	print("RUGWALK crossed=%s z=%.1f" % [crossed, player.global_position.z - base.z])
	get_tree().quit()


## Testing aid: trees and rocks of the cover are solid now; fallen branches are not.
func debug_treebody() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bodies := 0
	var shapes := 0
	var probe := Vector3.INF
	for c in get_children():
		if c is StaticBody3D and c.get_child_count() > 0 and c.get_child(0) is CollisionShape3D and (c.get_child(0) as CollisionShape3D).shape is CylinderShape3D:
			bodies += 1
			shapes += c.get_child_count()
			if probe == Vector3.INF:
				probe = (c.get_child(0) as CollisionShape3D).global_position
	await get_tree().physics_frame
	await get_tree().physics_frame
	var q := PhysicsPointQueryParameters3D.new()
	q.position = probe
	q.collision_mask = 1
	var hit: bool = probe != Vector3.INF and not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()
	print("TREEBODY bodies=%d shapes=%d solid=%s" % [bodies, shapes, hit])
	get_tree().quit()


## Testing aid: Escape closes the topmost layer only: a dialog over the menu, then the menu.
func debug_escape() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	hud.toggle_pause()
	await get_tree().process_frame
	hud.show_rules(rules, true, func(_r): pass)
	await get_tree().process_frame
	var dlg: Array = get_tree().get_nodes_in_group("hud_dialog")
	# A button in the dialog has the focus, as after a click
	for b in (dlg[0] as Node).find_children("*", "Button", true, false):
		(b as Button).grab_focus()
		break
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	Input.parse_input_event(up)
	await get_tree().process_frame
	await get_tree().process_frame
	var left: int = get_tree().get_nodes_in_group("hud_dialog").filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion()).size()
	var menu_after_one: bool = hud.pause_panel.visible
	Input.parse_input_event(esc)
	await get_tree().process_frame
	Input.parse_input_event(up)
	await get_tree().process_frame
	print("ESCAPE dialogs=%d->%d menu_kept=%s menu_closed=%s" % [dlg.size(), left, menu_after_one, not hud.pause_panel.visible])
	get_tree().quit()


func debug_escape_all() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(1.0).timeout
	var out := []
	ui.open_inventory("pack")
	await get_tree().process_frame
	await _esc_once()
	out.append("pack=%s" % [ui._panel == null and not hud.pause_panel.visible])
	ui.open_map()
	await get_tree().process_frame
	await _esc_once()
	out.append("map=%s" % [ui._panel == null and not hud.pause_panel.visible])
	builder.toggle()
	await get_tree().process_frame
	await _esc_once()
	out.append("build=%s" % [not builder.active and not hud.pause_panel.visible])
	await _esc_once()
	var menu: bool = hud.pause_panel.visible
	hud.show_options()
	await get_tree().process_frame
	await _esc_once()
	out.append("menu=%s options=%s" % [menu, not hud.options_panel.visible and hud.pause_panel.visible])
	await _esc_once()
	out.append("closed=%s" % [not hud.pause_panel.visible and not get_tree().paused])
	print("ESCAPEALL " + " ".join(out))
	get_tree().quit()


## Testing aid: a rocket falls as it flies, and points along its path.
func debug_rocketdrop() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var r := Arms.Rocket.new()
	r.shown_only = true
	r.vel = Vector3(BlastSim.V_OUT, 0, 0)
	var start := player.global_position + Vector3(0, 300, 0)
	r.position = start
	add_child(r)
	var top := 0.0
	for i in Engine.physics_ticks_per_second:   # one second of its flight, however slow the machine
		await get_tree().physics_frame
		top = maxf(top, r.vel.length())
	var fell: float = start.y - r.global_position.y if is_instance_valid(r) else -1.0
	var nose: float = (-r.global_transform.basis.z).y if is_instance_valid(r) else 0.0
	var gone: float = r.flown
	print("ROCKETDROP fell=%.2f nose_down=%s fast=%s far=%s" % [fell, nose < -0.02, top > 285.0 and top < 300.0, gone > 205.0 and gone < 245.0])
	r.queue_free()
	# Fired level down the sights: on the line again at its zero, and it bursts by itself after four and a half seconds
	var z := Arms.Rocket.new()
	z.shown_only = true
	z.vel = Arms.Rocket.fired(Vector3(1, 0, 0))
	z.position = start
	add_child(z)
	var off := 99.0
	var ticks := 0
	while is_instance_valid(z) and not z.is_queued_for_deletion() and ticks < 1000:
		await get_tree().physics_frame
		ticks += 1
		if is_instance_valid(z) and off > 90.0 and z.global_position.x - start.x >= Arms.Rocket.ZERO:
			off = absf(z.global_position.y - start.y)
	print("ROCKETDROP zeroed=%s ends=%s" % [off < 0.15, absf(ticks / float(Engine.physics_ticks_per_second) - BlastSim.LIFE_S) < 0.1])
	get_tree().quit()


## Test (the audio profiles): by default the chain stands idle; each of the others lays its own on the world's lines
## and not on the menus or the music, and the choice is kept by name.
func debug_audioprofile() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var was := Game.audio_profile
	Game.audio_profile = 0
	Game.sim_shots = true
	Game.apply_volume()
	var f := AudioServer.get_bus_index("Field")
	var on := func() -> int: return range(AudioServer.get_bus_effect_count(f)).filter(func(k): return AudioServer.is_bus_effect_enabled(f, k)).size()
	var idle: bool = AudioServer.get_bus_effect_count(f) == 7 and on.call() == 0
	var lines := Game.BUSES.all(func(b):
		var i := AudioServer.get_bus_index(b)
		return i > f and AudioServer.get_bus_send(i) == ("Field" if b in Game.FIELD else "Master"))
	var laid := 0
	var kept := 0
	for i in range(1, AudioProfiles.LIST.size()):
		var p: Dictionary = AudioProfiles.LIST[i]
		Game.audio_profile = i
		Game.apply_volume()
		var want := ["lo", "eq", "hi", "clip", "fast", "slow", "out"].filter(func(k): return p.has(k)).size()
		if on.call() == want and want >= 3 and p.get("eq", []).size() == 10:
			laid += 1
		Game.save()
		Game.audio_profile = 0
		Game.load_save()
		if Game.audio_profile == i:
			kept += 1
	Game.audio_profile = 0
	Game.apply_volume()
	var back: bool = on.call() == 0
	Game.audio_profile = was
	Game.save()
	print("AUDIOPROFILE idle=%s lines=%s back=%s laid=%d kept=%d of=%d" % [idle, lines, back, laid, kept, AudioProfiles.LIST.size() - 1])
	get_tree().quit()


## Test (the blasts of a grenade, a rocket and the gunship): every take is there; a wall stops a grenade's fragments
## and most of its blast, in the open it reaches past its old six metres; the thrower behind the same wall is spared;
## a rocket harms what it strikes most; a burst is quieter far off and through foam plugs does not ring the ears,
## bare and near it does; the helicopter is heard, later than it is seen.
func debug_blasts() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.sim_shots = true
	combat_frozen = true
	var missing: Array = []
	for t in BlastSim.REF:
		if takes_of(t).is_empty():
			missing.append(t)
	for t in BlastSim.LOOPS:
		if takes_of("gs_loop_" + t).is_empty():
			missing.append(t)
	var at := player.global_position + Vector3(0, 200, 0)
	var space := get_world_3d().direct_space_state
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.set_meta("hard", true)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.4, 6, 6)
	cs.shape = bx
	wall.add_child(cs)
	add_child(wall)
	wall.global_position = at + Vector3(2, 0, 0)
	var made: Array = []
	for x in [4.0, -4.0, -10.0]:   # behind the wall, as far in the open, and past the blast
		var e = spawn_at("rusher", at + Vector3(x, -0.6, 0))
		e.set_physics_process(false)
		e.global_position = at + Vector3(x, -0.6, 0)
		e.max_hp = 100000.0
		e.hp = 100000.0
		made.append(e)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var took := [0.0, 0.0, 0.0]
	for k in 12:
		var hits := Arms.blast(self, at, 6.0, 150.0, null, "blast", "frag")
		for i in 3:
			took[i] += float(hits.get(made[i], 0.0)) / 12.0
	var direct := Arms.blast(self, at + Vector3(-3.6, 0, 0), 5.5, 170.0, null, "blast", "rocket", made[1])
	var jet: float = direct.get(made[1], 0.0)
	print("BLASTS missing=%s covered=%s reaches=%s near=%s jet=%s took=%s" % [missing, took[0] < took[1] * 0.35, took[2] > 2.0 and took[2] < 40.0,
		took[1] > 55.0 and took[1] < 130.0, absf(jet - 221.0) < 1.0, took.map(func(v): return snappedf(v, 0.1))])
	# One's own grenade: behind the wall one is spared
	player.global_position = at + Vector3(4.0, -0.6, 0)
	var spared := Arms.open_to(space, at, player)
	player.global_position = at + Vector3(-4.0, -0.6, 0)
	var bared := Arms.open_to(space, at, player)
	var ears := WEars.of(self)
	Game.ear_ringing = true
	Game.hearing = 0
	var rings := {}
	for id in ["", "earplugs"]:
		var wear: Dictionary = Game.arms_now().get("wear", {})
		if id == "":
			wear.erase("ears")
		else:
			wear["ears"] = id
		Game.arms_now()["wear"] = wear
		for what in [["blast_frag", BlastSim.at("frag", 10.0), at], ["rocket", BlastSim.LAUNCH_OWN, null]]:
			ears.clear()
			ears.clock += 10.0
			WEars.shot(self, what[0], false, what[2], what[1])
			rings["%s%s" % [what[0], "_foam" if id != "" else ""]] = ears.ring > 0.0
	Game.arms_now().get("wear", {}).erase("ears")
	var kept := ears.dose
	ears.dose = 0.0
	ears.ring = 0.0
	print("BLASTS spared=%s ring=%s foam=%s kept=%s falls=%s" % [spared < 0.1 and bared > 0.9, rings.blast_frag and rings.rocket,
		rings.blast_frag_foam or rings.rocket_foam, kept <= WEars.DOSE_MAX, BlastSim.at("frag", 10.0) > BlastSim.at("frag", 1000.0) + 40.0])
	# The helicopter's voice: nothing till its sound has come (343 m: a second), then heard, and gone after it is
	var h := Node3D.new()
	add_child(h)
	var cam := get_viewport().get_camera_3d()
	h.global_position = cam.global_position + Vector3(0, 60, -340)
	h.look_at(cam.global_position, Vector3.UP)
	var v := FlightVoice.helicopter(self, h)
	await get_tree().create_timer(0.5).timeout
	var early := v.heard_db
	await get_tree().create_timer(1.2).timeout
	var later := v.heard_db
	h.queue_free()
	await get_tree().create_timer(2.0).timeout
	print("BLASTS late=%s heard=%s ends=%s level=%.0f" % [early <= -79.0, later > -50.0, not is_instance_valid(v), later])
	get_tree().quit()


## Test: rounds past the near reach fall, a light pistol round more than a heavy rifle one; and the rocket
## launcher's rear hole and front hood sit on the eye's line down the sights.
func debug_bulletdrop() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var fell := {}
	for g in ["pistol", "sniper"]:
		var b := Arms.Slug.new()
		b.gun_id = g
		b.dir = Vector3(1, 0, 0)
		b.speed = Calibres.speed(g)
		b.grav = Arms.GRAVITY
		b.left = 10000.0
		var start: Vector3 = player.global_position + Vector3(0, 400, 0)
		b.origin = start
		add_child(b)
		b.global_position = start
		for i in 30:
			await get_tree().physics_frame
		fell[g] = start.y - b.global_position.y
		b.queue_free()
	var n: Node3D = player.weapon._build("rocket", [])
	var tr := Transform3D(Basis.from_euler(n.get_meta("eye_rot")), Vector3(float(n.get_meta("eye_x")), -float(n.get_meta("eye")), float(n.get_meta("eye_z"))))
	var lined := true
	for pt in Arms.SIGHT_LINE["rocket"].slice(0, 2):
		var c: Vector3 = tr * (pt as Vector3)
		lined = lined and absf(c.x) < 0.0005 and absf(c.y) < 0.0005 and c.z < -0.05
	n.free()
	print("BULLETDROP pistol=%.2f sniper=%.2f heavier_holds=%s sights=%s" % [fell.pistol, fell.sniper, fell.pistol > fell.sniper and fell.sniper > 0.05, lined])
	get_tree().quit()


## Testing aid: a pilgrim fallen through the ground is set back on top, and never kept below it.
func debug_stuck() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(8.0).timeout   # a few good spots to fall back on
	var spots := _safe_spots.size()
	var p: Vector3 = player.global_position
	var g: float = terrain.height_at(p.x, p.z)
	player.global_position = Vector3(p.x, g - 12.0, p.z)
	player.set_physics_process(false)
	var kept: Vector3 = char_data().pos
	var kept_ok: bool = kept.y > g - 3.0
	player.set_physics_process(true)
	await get_tree().create_timer(2.5).timeout
	var back: bool = player.global_position.y > terrain.height_at(player.global_position.x, player.global_position.z) - 1.0
	player.place(p + Vector3(40, 0, 0), 0.0)
	unstick(false)
	var to_spot: bool = player.global_position.distance_to(p) < 30.0
	print("STUCK spots=%d kept_ok=%s back=%s menu=%s" % [spots, kept_ok, back, to_spot])
	get_tree().quit()


## Testing aid: a swarm left alone digs in as a raid camp, and breaking the camp pays.
func debug_raidcamp() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	clock = 12.0
	var p: Vector3 = player.global_position + Vector3(60, 0, 0)
	p.y = terrain.height_at(p.x, p.z)
	shared("_w_event_start", [50, "swarm", p])
	var e: Dictionary = events.active[50]
	var f0 = null
	for k in 6:
		f0 = _spawn_one("rusher", p, 3.0, 14.0, true)
		if f0:
			break
	e["foes"] = [f0]
	e.left = 0.05
	events.host_tick(0.1)
	var camp_id := -1
	for id in events.active:
		if events.active[id].kind == "camp":
			camp_id = id
	var dug: bool = camp_id >= 0 and not events.active.has(50)
	var foes: int = events._alive(events.active[camp_id]) if dug else 0
	var salt0 := inv.count("salt")
	player.place(p + Vector3(3, 1, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	for f in events.active[camp_id].foes:
		if is_instance_valid(f):
			f.die(false)
	events.host_tick(0.1)
	await get_tree().create_timer(0.5).timeout
	print("CAMP dug=%s foes=%d broken=%s paid=%s" % [dug, foes, not events.active.has(camp_id), inv.count("salt") > salt0])
	get_tree().quit()


## Testing aid: a great pine of the woods cut down, its wood, its stump, the fellowship's and the saved world (see WFell).
func debug_fell() -> void:
	await woodcut.debug_test()


func debug_fellshot() -> void:
	await woodcut.debug_shot(OS.get_environment("SHOTS") if OS.get_environment("SHOTS") != "" else "user://")


## Testing aid: a tree that can be cut beside the dead trees that cannot; saves what is seen.
func debug_treeshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var best = null
	var bd := INF
	for nd in nodes:
		if nd.kind == "tree" and nd.pos.distance_to(player.global_position) < bd:
			bd = nd.pos.distance_to(player.global_position)
			best = nd
	var at: Vector3 = best.pos + Vector3(6, 0, 6)
	at.y = terrain.height_at(at.x, at.z) + 0.3
	player.place(at, 0.0)
	player.face(best.pos + Vector3(0, 2.0, 0))
	for k in 30:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/tree.png")
	print("TREESHOT at=%s" % best.pos)
	get_tree().quit()


## Testing aid: a tomb's door lets you in, its walls do not, and it has a roof.
func debug_tomb() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var r: Dictionary = {}
	for x in ruins:
		if x.kind == "vault":
			r = x
			break
	player.place(r.pos + Vector3(0, 30, 30), 0.0)
	await get_tree().create_timer(2.0).timeout
	var n: Node3D = null
	for c in get_children():
		if c is Node3D and c.position.distance_to(r.pos) < 0.5 and c.get_child_count() > 3:
			n = c
	var space := get_world_3d().direct_space_state
	var gy: float = terrain.height_at(n.to_global(Vector3(0, 0, -4)).x, n.to_global(Vector3(0, 0, -4)).z)
	var mid := n.to_global(Vector3(0, 0, -4))
	mid.y = gy + 1.2
	var door := PhysicsRayQueryParameters3D.create(n.to_global(Vector3(0, 0, 3.0)) * Vector3(1, 0, 1) + Vector3(0, gy + 1.2, 0), mid, 1)
	door.exclude = [player.get_rid()]
	var side := PhysicsRayQueryParameters3D.create(n.to_global(Vector3(8, 0, -4)) * Vector3(1, 0, 1) + Vector3(0, gy + 1.2, 0), mid, 1)
	side.exclude = [player.get_rid()]
	var roof := PhysicsRayQueryParameters3D.create(mid + Vector3(0, 12, 0), mid, 1)
	roof.exclude = [player.get_rid()]
	print("TOMB door_open=%s wall=%s roof=%s" % [space.intersect_ray(door).is_empty(), not space.intersect_ray(side).is_empty(), not space.intersect_ray(roof).is_empty()])
	get_tree().quit()


## Testing aid: named nights come after the first few, are the same for everyone, and pay at dawn if held.
func debug_nights() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var seen := {}
	for n in range(1, 40):
		seen[night_theme_for(n)] = true
	var early := night_theme_for(1) == "" and night_theme_for(2) == ""
	var same := night_theme_for(9) == night_theme_for(9)
	var n0 := -1
	for n in range(3, 40):
		if night_theme_for(n) == "long":
			n0 = n
			break
	nights = n0 - 1
	_w_nightfall(day)
	var themed := night_theme == "long"
	var r0 := inv.count("fittings_rare")
	_w_dawn(day + 1)
	var paid := inv.count("fittings_rare") > r0
	print("NIGHTS kinds=%d early_plain=%s same=%s themed=%s paid=%s" % [seen.size(), early, same, themed, paid])
	get_tree().quit()


## Testing aid: foes of every body slain by blows from the front, the back and the side: each goes down by its
## bones (a Slump), by its own fall, or (lesser forms, ghosts) as before, and is gone a few seconds later.
func debug_falls() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	combat_frozen = true
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var kinds := ["unlit_gun", "unlit_blade", "unlit_brute", "knight", "warden", "hollow", "saltbone", "deacon", "stranger",
		"tunnel_unlit", "draugr", "harrow", "ash_weaver", "nykur", "rusher", "vigil", "spitter", "saucer", "wisp"]
	var out := []
	var bones := 0
	var own := 0
	var foes := []
	for i in kinds.size():
		var at: Vector3 = player.global_position + f * 9.0 + side * (i - kinds.size() * 0.5) * 2.2
		at.y = terrain.height_at(at.x, at.z) + 1.0
		var e: LesserSpeeb = spawn_at(kinds[i], at)
		if e == null:
			out.append(kinds[i] + "=none")
			continue
		foes.append(e)
	await get_tree().create_timer(1.2).timeout
	var dirs := [f, -f, side]
	for i in foes.size():
		var e: LesserSpeeb = foes[i]
		if not is_instance_valid(e):
			continue
		var d: Vector3 = dirs[i % 3]
		e.flinch(200.0, d)
		e.hurt(e.hp + 9999.0, d)
	await get_tree().create_timer(0.5).timeout
	for e in foes:
		if not is_instance_valid(e):
			out.append("gone")
			continue
		var how := "plain"
		if not e.find_children("*", "Slump", true, false).is_empty():
			how = "bones"
			bones += 1
		elif (e._fb and e._fb._now != "" and e._fb.anim and e._fb.anim.current_animation == e._fb.clips.get("die", "-")) or (e._scan_anim and e._scan_anim.current_animation.to_lower().contains("die") or e._scan_anim and e._scan_anim.current_animation.contains("Death")):
			how = "own"
			own += 1
		out.append("%s=%s" % [e.variant if e.variant != "" else e.kind, how])
	await get_tree().create_timer(6.0).timeout
	var left := foes.filter(func(x): return is_instance_valid(x)).size()
	print("FALLS bones=%d own=%d left=%d %s" % [bones, own, left, " ".join(out)])
	if not Array(OS.get_cmdline_user_args()).any(func(a): return str(a).begins_with("shots=")):
		get_tree().quit()


## Testing aid: a figure is drawn in a handful of meshes, not thirty.
func debug_figjoin() -> void:
	var most := 0
	for i in 12:
		var f := Figure.new().setup(Figure.townsman(i * 977 + 5, "cinderwick") if i % 2 == 0 else Figure.seeded(i * 31 + 2))
		add_child(f)
		most = maxi(most, f.find_children("*", "MeshInstance3D", true, false).size())
		f.free()
	print("FIGJOIN few=%s" % (most <= 14))
	get_tree().quit()


## Testing aid: the folk's code-drawn textures. Their joined meshes take the figure shader and say what
## each piece is made of (skin, cloth, leather, eyes, hair), and dressing one stays quick.
func debug_figlook() -> void:
	var kinds := {}
	var shader := true
	var t0 := Time.get_ticks_usec()
	for i in 40:
		var f := Figure.new().setup(Figure.townsman(i * 613 + 9, "cinderwick") if i % 2 == 0 else Figure.seeded(i * 17 + 1))
		add_child(f)
		var joined := 0
		for mi in f.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if not (m.material_override is ShaderMaterial):
				continue
			joined += 1
			var uv = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			for u in uv:
				kinds[int(round(u.x))] = true
		shader = shader and joined >= 6   # the body, the head, two legs and two arms
		f.free()
	var ms := (Time.get_ticks_usec() - t0) / 40000.0
	var need := [Figure.K_SKIN, Figure.K_CLOTH, Figure.K_LEATHER, Figure.K_HAIR, Figure.K_EYE, Figure.K_METAL]
	print("FIGLOOK shader=%s kinds=%s quick=%s" % [shader, need.all(func(k): return kinds.has(k)), ms < 6.0])
	get_tree().quit()


## Testing aid: the Low preset shortens the shadows and drops the glow; Standard puts them back.
func debug_gfx() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var q0: int = Game.quality
	Game.quality = 0
	apply_quality()
	var low: bool = not scrub_on() and sun.directional_shadow_max_distance <= 45.0 and not env.glow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	Game.quality = 1
	apply_quality()
	var back: bool = sun.directional_shadow_max_distance == 90.0 and env.glow_enabled and not env.ssao_enabled
	Game.quality = 2
	apply_quality()
	var high: bool = scrub_on() and env.ssao_enabled and sun.directional_shadow_max_distance == 90.0
	Game.quality = q0
	apply_quality()
	Game.render_scale = 2
	Game.apply_display()
	var scaled: bool = get_viewport().scaling_3d_scale < 0.75 and get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR
	Game.render_scale = 0
	Game.apply_display()
	print("GFX low=%s back=%s high=%s scaled=%s" % [low, back, high, scaled])
	get_tree().quit()


## Testing aid: at every common screen size and text size, no words on the HUD are drawn over others.
func debug_hudfit() -> void:
	await load("res://world/hud_check.gd").new().run(self)


## Testing aid: at the largest menu size, the pack and every tab still fit on the screen.
func debug_uiscale() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.ui_scale = Game.UI_SCALES.size() - 1
	Game.apply_display()
	await get_tree().process_frame
	# A 16:9 screen at this size (a headless window is square, so the height is taken from the width)
	var vr := get_viewport().get_visible_rect()
	var vp := Rect2(Vector2.ZERO, Vector2(vr.size.x, vr.size.x * 9.0 / 16.0))
	var bigger: bool = vr.size.x < 1599.0
	var fit := true
	for tab in ["pack", "body", "craft", "arms", "wear", "build"]:
		ui.close_all()
		ui.open_inventory(tab)
		await get_tree().process_frame
		await get_tree().process_frame
		var r: Rect2 = ui._frame.get_global_rect()
		if r.size.x > vp.size.x + 1.0 or r.size.y > vp.size.y + 1.0:
			fit = false
			print("UISCALE out %s %s in %s" % [tab, r, vp])
	ui.close_all()
	hud.show_options()
	await get_tree().process_frame
	Game.ui_scale = 1
	Game.apply_display()
	print("UISCALE bigger=%s fit=%s" % [bigger, fit])
	get_tree().quit()


## Testing aid (call=debug_character): the journal's character page draws, with what a pilgrim carries partway
## along, fits its frame at the largest menu size, and keeps to its tab. Saved to $SHOT_OUT.png when set.
func debug_character() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	skills.gain(900)
	skills.practise("pistol", 120)
	skills.practise("blade", 40)
	meals["stew"] = [300.0, 600.0]
	rested = 600.0
	food = 14.0
	player.health = player.max_health * 0.6
	for k in WPlaces.SETTLEMENTS.keys().slice(0, 2):
		visited[k] = true
		rep[k] = 6 if rep.is_empty() else 2
	scars.wounds["ribs"] = [21.5, 2]
	scars.rust["pistol"] = 12.0
	scars.dark_night = nights + 1
	scars._apply()
	ui.open_journal()
	ui._jtab = "character"
	ui._redraw()
	for i in 4:
		await get_tree().process_frame
	var texts: Array = ui._body.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	var has := func(t: String) -> bool: return texts.any(func(x): return str(x).begins_with(t) or str(x).contains(t))
	var ok := true
	for t in ["Body", "Growth", "The Road", "Health", "Hungry", "Rest", "Level", "Aim:", "Beacons", "Bestiary", "Standing", "Tuber Stew", "Since your fall", "Cracked ribs (badly): 30 less", "Rusty hands:", "The dark remembers", ", works as "]:
		if not has.call(t):
			ok = false
			print("CHARPAGE missing %s" % t)
	var r: Rect2 = ui._frame.get_global_rect()
	var vr := get_viewport().get_visible_rect()
	var fits := r.size.x <= vr.size.x + 1.0 and r.size.y <= vr.size.y + 1.0
	if OS.get_environment("SHOT_OUT") != "":
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT") + ".png")
	# Back to the tasks: its own page again
	ui._jtab = "tasks"
	ui._redraw()
	await get_tree().process_frame
	var back: bool = not ui._body.find_children("*", "Label", true, false).any(func(l): return (l as Label).text == "The Road")
	print("CHARPAGE labels=%d fits=%s back=%s ok=%s" % [texts.size(), fits, back, ok and fits and back])
	get_tree().quit()


## Testing aid: Settings for all: a press-to-switch sprint, subtitles for spoken lines, colour-blind safety colours.
func debug_access() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.toggles["run"] = true
	var ev := InputEventAction.new()
	ev.action = "run"
	ev.pressed = true
	Game._input(ev)
	var on: bool = Game.held("run")
	Game._input(ev)
	var off: bool = not Game.held("run")
	Game._input(ev)
	Game.untoggle("run")
	var ended: bool = not Game.held("run")
	Game.toggles["run"] = false
	Game.subtitles = true
	Game.voice_lines = true
	kill_line()
	var sub: bool = hud.subtitle_l.text.begins_with("Brelm: ") and hud.subtitle_l.modulate.a > 0.9
	Game.subtitles = false
	var plain: Color = Game.safety_tint(10.0)
	Game.colorblind = true
	var cb: Color = Game.safety_tint(10.0)
	var cb_safe: Color = Game.safety_tint(70.0)
	Game.colorblind = false
	print("ACCESS toggle=%s/%s/%s sub=%s cb=%s" % [on, off, ended, sub, plain != cb and cb_safe.b > cb_safe.g])
	get_tree().quit()


func debug_reports() -> void:
	var p := "user://test_report.log"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("Godot Engine v4.3\nSCRIPT ERROR: Invalid access to property 'x' on null.\n   at: _tick (res://scripts/enemy.gd:12)\nSCRIPT ERROR: Invalid access to property 'x' on null.\n   at: _tick (res://scripts/enemy.gd:12)\nERROR: Parameter \"m\" is null.\n   at: mesh_get (x.cpp:1)\nplayer Steve joined\nUSER ERROR: Attempt to disconnect a nonexistent connection.\n   at: _disconnect (core/object/object.cpp:1462)\n")
	f.close()
	var r := Game.ErrorReport.gather(p, false)
	var found: bool = r.get("kind", "") == "error" and "enemy.gd:12" in r.text
	var once: bool = r.text.count("enemy.gd:12") == 1 and "object.cpp:1462" in r.text   # a released game's "USER ERROR:" lines count too
	var clean: bool = not "Parameter" in r.text and not "Steve" in r.text
	var c := Game.ErrorReport.gather("", true)
	var crash: bool = c.get("kind", "") == "crash"
	var none: bool = Game.ErrorReport.gather("", false).is_empty()
	var quiet: bool = not FileAccess.file_exists(Game.ErrorReport.RUNNING) and Game.report.pending.is_empty()
	DirAccess.remove_absolute(p)
	var scrubbed: String = Game.ErrorReport.scrub("at C:\\Users\\Ann Smith\\AppData\\x.gd and /home/bob/.local/x and /Users/carl/Library")
	var named := scrubbed.contains("Ann") or scrubbed.contains("bob") or scrubbed.contains("carl")
	print("REPORTS found=%s once=%s clean=%s crash=%s none=%s quiet=%s private=%s" % [found, once, clean, crash, none, quiet, not named])
	get_tree().quit()


func debug_polish2() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	# A controller button moved: Y now jumps, and reload no longer has it
	Game.rebind_pad("jump", JOY_BUTTON_Y)
	var has := func(action: String, btn: int) -> bool:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton and ev.button_index == btn:
				return true
		return false
	var pad: bool = has.call("jump", JOY_BUTTON_Y) and not has.call("reload", JOY_BUTTON_Y) and not has.call("jump", JOY_BUTTON_A)
	Game.reset_binds()
	var reset: bool = has.call("jump", JOY_BUTTON_A) and has.call("reload", JOY_BUTTON_Y)
	Game.using_pad = true
	var words: bool = Game.key_text("jump") == "A" and Game.key_text("fire") == "RT"
	Game.using_pad = false
	words = words and Game.key_text("jump") == "Space"
	# A full gun, reload pressed: it is turned over in the hands, then back at rest
	player.weapon.shells = player.weapon.capacity()
	player.weapon.inspect()
	await get_tree().create_timer(1.2).timeout
	var turned: bool = absf(player.weapon._holder.rotation.y) > 0.05
	await get_tree().create_timer(2.0).timeout
	var rest: bool = player.weapon._inspect <= 0.0 and absf(player.weapon._holder.rotation.y) < 0.01
	# A slain form falls over rather than flattening
	var f := -player.global_transform.basis.z
	f.y = 0.0
	var e := spawn_at("unlit_blade", player.global_position + f.normalized() * 8.0 + Vector3(0, 1.0, 0))
	await get_tree().create_timer(0.5).timeout
	e.flinch(30.0, f)
	e.die(true)
	await get_tree().create_timer(0.9).timeout
	var fell: bool = is_instance_valid(e) and e.global_basis.y.normalized().angle_to(Vector3.UP) > 0.8 and e.scale.y > 0.9
	await get_tree().create_timer(3.0).timeout
	var gone: bool = not is_instance_valid(e)
	print("POLISH2 words=%s pad=%s reset=%s turned=%s rest=%s fell=%s gone=%s" % [words, pad, reset, turned, rest, fell, gone])
	get_tree().quit()


## Testing aid: a great one (BOSS, default boss_ash) at noon before the eye, the sky behind it, a few frames in
## a row (FOG=0 turns the fog off). Saves <SHOT_OUT>_fog<n>.png and prints FOGSHOT odd= (sky pixels gone strange).
func debug_fogshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	combat_frozen = true
	player.max_health = 100000.0
	player.health = 100000.0
	var env: Environment = get_viewport().get_camera_3d().get_world_3d().environment if get_viewport().get_camera_3d().get_world_3d().environment else null
	if env == null:
		for we in find_children("*", "WorldEnvironment", true, false):
			env = (we as WorldEnvironment).environment
	if env and OS.get_environment("FOG") == "0":
		env.volumetric_fog_enabled = false
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var b := OS.get_environment("BOSS") if OS.get_environment("BOSS") != "" else "boss_ash"
	var q := player.global_position + fwd * 16.0
	var e
	if b.begins_with("boss_"):
		e = LesserSpeeb.new().setup(Game.lesser.keys()[3], b, self)
		add_child(e)
		e.global_position = Vector3(q.x, terrain.height_at(q.x, q.z) + 2.0, q.z)
	elif b != "none":
		e = spawn_at(b, Vector3(q.x, terrain.height_at(q.x, q.z) + 2.0, q.z))
	player.weapon.visible = false
	await get_tree().create_timer(3.0).timeout
	_debug_aim(q + Vector3(0, 6.0, 0))
	for i in 4:
		await get_tree().create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(OS.get_environment("SHOT_OUT") + "_fog%d.png" % i)
		var odd := 0
		for y in range(0, img.get_height() / 3, 4):
			for x in range(0, img.get_width(), 4):
				var c := img.get_pixel(x, y)
				if c.v < 0.05 or (c.s > 0.6 and c.v > 0.3):
					odd += 1
		print("FOGSHOT %d odd=%d fog=%s" % [i, odd, env.volumetric_fog_enabled if env else "?"])
	get_tree().quit()


## Testing aid: every body that walks the waste, measured as it moves: how high its lowest bone stays over the
## ground (a body that floats stands off it, one that sinks goes under), and how fast that foot slides while it
## bears the weight, against how fast the body goes (a walk played too slow or too fast skates).
func debug_feet() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	if dev:
		dev.god = true
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side := f.cross(Vector3.UP)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("feet="):
			only = str(a).substr(5)
	var lines := []
	# The foes, a handful at a time, coming at the one who stands here
	var kinds: Array = LesserSpeeb.KINDS.keys() + LesserSpeeb.VARIANTS.keys()
	# feet=...,bosses: the great ones too (or name them one by one: feet=boss_marsh,boss_forest)
	var great: bool = "bosses" in only.split(",")
	kinds += LesserSpeeb.BOSSES.keys()
	if only != "":
		kinds = kinds.filter(func(k): return k in only.split(",") or (great and LesserSpeeb.BOSSES.has(k)))
	else:
		kinds = kinds.filter(func(k): return not LesserSpeeb.BOSSES.has(k))
	var i := 0
	while i < kinds.size():
		var batch := []
		# the great ones two at a time, well apart
		var big: bool = LesserSpeeb.BOSSES.has(kinds[i])
		for j in (2 if big else 6):
			if i >= kinds.size() or LesserSpeeb.BOSSES.has(kinds[i]) != big:
				break
			var k: String = kinds[i]
			i += 1
			var at: Vector3 = player.global_position - f * (24.0 if big else 14.0) + side * ((j - 0.5) * 16.0 if big else (j - 2.5) * 4.0)
			at.y = terrain.height_at(at.x, at.z) + 0.5
			var e: LesserSpeeb = spawn_at(k, at)
			if e == null:
				lines.append("%s none" % k)
				continue
			batch.append([k, e])
		await get_tree().create_timer(0.8).timeout
		_feet_lead = f * 3.2
		lines.append_array(await _feet_measure(batch, 5.0))
		_feet_lead = Vector3.ZERO
		await _debug_home()
		for b in batch:
			if is_instance_valid(b[1]):
				b[1].queue_free()
		await get_tree().create_timer(0.3).timeout
	if only == "" or "beast" in only:
		var batch := []
		var n := 0
		for k in WBeast.KINDS.keys():
			var at: Vector3 = player.global_position + f * 14.0 + side * (n - 2) * 5.0
			at.y = terrain.height_at(at.x, at.z)
			var b := _w_beast(991000 + n, k, at)
			n += 1
			batch.append(["beast:" + k, b])
		await get_tree().create_timer(1.0).timeout
		lines.append_array(await _feet_measure(batch, 8.0))
	var bad := 0
	for l in lines:
		if "BAD" in l:
			bad += 1
		print("FEET ", l)
	print("FEET done bad=%d of %d" % [bad, lines.size()])
	get_tree().quit()


## Watches these bodies for a while; one line each. The body's pace is taken over a quarter second (it moves in
## physics steps, its bones every frame); the foot that bears it moves in the body's own frame by its walk, so a
## walk in step carries that foot back exactly as fast as the body goes forward.


## Testing aid: a world takes the name its keeper gives it, keeps it, and gives it up when cleared.
func debug_worldname() -> void:
	var before := Wasteland.world_name("2")
	Wasteland.set_world_name("2", "  Ashfall Keep  ")
	var named := Wasteland.world_name("2")
	Wasteland.set_world_name("2", "")
	print("WORLDNAME before=%s named=%s cleared=%s" % [before, named, Wasteland.world_name("2")])
	get_tree().quit()


## Testing aid: tar pools lie along the ground they sit on: every edge within a hand of it, and every point the
## tar is laid on is the ground itself (so are the points between: it is laid on the ground's own triangles).
func debug_tarpools() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var worst := 0.0
	var bad := 0
	for t: Transform3D in _tar_at:
		var g := 0.0
		for k in 8:
			var a := TAU * k / 8.0
			var p: Vector3 = t * Vector3(cos(a), 0, sin(a))
			g = maxf(g, absf(p.y - terrain.height_at(p.x, p.z)))
		if g > 0.35:
			bad += 1
			if bad < 4:
				print("TARPOOLS off at ", t.origin, " gap ", snappedf(g, 0.01), " ground ", snappedf(terrain.height_at(t.origin.x, t.origin.z), 0.01))
		worst = maxf(worst, g)
	var lifted := 0.0
	for p in _tar_ground:
		lifted = maxf(lifted, absf(p.y - terrain.height_at(p.x, p.z)))
	print("TARPOOLS n=%d bad=%d worst_gap=%.2f ok=%s" % [_tar_pools, bad, worst, _tar_pools > 50 and bad == 0])
	print("TARGROUND cells=%d lifted=%.2f ok=%s" % [_tar_ground.size() / 4, lifted, _tar_ground.size() / 4 >= _tar_pools and lifted < 0.01])
	get_tree().quit()


## Testing aid: a gob of bile burns whoever stands within its round, no further, for as long as it always did, and
## its look lies there with it and dries up after; a gob of tar leaves its splash.
func debug_bile() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	player.set_physics_process(false)
	var harms := []
	for off in [0.0, LesserSpeeb.BilePool.RADIUS - 0.1, LesserSpeeb.BilePool.RADIUS + 0.1]:
		player.health = player.max_health
		var pool := LesserSpeeb.BilePool.new()
		pool.level = self
		add_child(pool)
		pool.global_position = player.global_position + Vector3(off, 0.3, 0)
		var n := 0
		var had: float = player.health
		var t0 := Time.get_ticks_msec()
		while is_instance_valid(pool):
			await get_tree().process_frame
			if player.health < had - 1.0:
				n += 1
			player.health = player.max_health
			had = player.health
		harms.append([n, (Time.get_ticks_msec() - t0) / 1000.0])
	var looks := get_children().filter(func(c): return c is BileSplash)
	var laid0: int = Stain.counts(self).laid
	var b := LesserSpeeb.Bolt.new()
	b.level = self
	b.look = "tar"
	b.velocity = Vector3(0, -12, 0)
	add_child(b)
	b.global_position = player.global_position + Vector3(4, 1.5, 0)
	await get_tree().create_timer(1.0).timeout
	print("BILE inside=%d edge=%d outside=%d secs=%.1f looks=%d tar=%d" % [harms[0][0], harms[1][0], harms[2][0], harms[0][1], looks.size(), int(Stain.counts(self).laid) - laid0])
	get_tree().quit()


## Testing aid: in the saddle a chest in reach is not opened: the key gets the rider down, then opens it.
func debug_saddle() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	inv.add("raw_meat", 3)
	var c := WCat.new().setup(self, "floofspeeb", true)
	add_child(c)
	c.global_position = gpos(Vector2(player.global_position.x + 3.0, player.global_position.z))
	for i in 4:
		cat_used(c)
	var riding: bool = player.mount == c
	var opened := [0]
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(4, 4, 0.4)
	body.add_child(cs)
	body.set_meta("prompt", "Open the chest")
	body.set_meta("on_interact", func(): opened[0] += 1)
	add_child(body)
	for i in 6:   # kept right ahead: the cat may still be turning under you
		body.global_transform = player.ray.global_transform.translated_local(Vector3(0, 0, -1.6))
		await get_tree().physics_frame
	var blocked: bool = player.target == null and hud.prompt.text.contains("Get down first")
	_on_interact_pressed()
	for i in 6:
		await get_tree().physics_frame
	body.global_transform = player.ray.global_transform.translated_local(Vector3(0, 0, -1.6))
	for i in 6:
		await get_tree().physics_frame
	print("SADDLE riding=%s blocked=%s down=%s target_after=%s" % [riding, blocked, player.mount == null, player.target == body])
	get_tree().quit()


## Testing aid: the knight and the gravewarden walk by their moves, not a long empty drift (their clips
## came on one 28-second timeline with the moves at the end).
func debug_knightwalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var out := []
	for kind in ["knight", "warden"]:
		var e := spawn_at(kind, player.global_position + Vector3(6, 1, 0))
		await get_tree().create_timer(0.5).timeout
		var aps: Array = e.find_children("*", "AnimationPlayer", true, false)
		var walk := 0.0
		if not aps.is_empty() and aps[0].has_animation("Walk"):
			walk = aps[0].get_animation("Walk").length
		out.append("%s=%.2f" % [kind, walk])
		e.queue_free()
	print("KNIGHTWALK %s" % " ".join(out))
	get_tree().quit()


## Testing aid: a sight fitted to the pistol rides on its slide.
func debug_slidesight() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wp: Arms = player.weapon
	var n: Node3D = wp._build("pistol", ["red_dot"])
	add_child(n)
	var slide: Node3D = n.get_meta("pump")
	var on := 0
	for c in slide.find_children("*", "MeshInstance3D", true, false):
		on += 1
	var plain: Node3D = wp._build("pistol", [])
	add_child(plain)
	var off := 0
	for c in (plain.get_meta("pump") as Node3D).find_children("*", "MeshInstance3D", true, false):
		off += 1
	print("SLIDESIGHT on_slide=%d bare_slide=%d rides=%s" % [on, off, on > off])
	get_tree().quit()


## Testing aid: in a town the gun is on safe and carried low; out of it, it fires again.
func debug_townsafe() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var wp: Arms = player.weapon
	var c := gpos(WPlaces.spos("cinderwick"))
	player.place(c + Vector3(0, 0.5, 4), 0.0)
	await get_tree().create_timer(1.5).timeout
	var low: bool = wp.in_town and wp._holder.rotation.x < -0.3
	var s0: int = wp.shells
	Input.action_press("fire")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("fire")
	var held: bool = wp.shells == s0
	player.place(c + Vector3(0, 0.5, float(WPlaces.SETTLEMENTS.cinderwick.radius) + 80.0), 0.0)
	await get_tree().create_timer(1.5).timeout
	print("TOWNSAFE low=%s held=%s out=%s raised=%s" % [low, held, not wp.in_town, wp._holder.rotation.x > -0.1])
	get_tree().quit()


## Test: the seventh night's great raid never comes down inside a town. A pilgrim within a town's watch (one in
## the Rust Dunes if there is one) with no camp near draws no spot and no foe rises in any town; one who walks out
## in the night is found by the next wave, out in the open; a night raider that ends up in a town is unmade, not
## left standing; what a check puts down on purpose ("raid" alone) is left be.
func debug_greattown() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	combat_frozen = true   # the forms stand and strike no one: only where they rise is looked at
	var tk := ""
	for k in WPlaces.SETTLEMENTS:
		if tk == "" or land_at(gpos(WPlaces.spos(k))) == "dunes":
			tk = k
			if land_at(gpos(WPlaces.spos(k))) == "dunes":
				break
	var tc := gpos(WPlaces.spos(tk))
	var tr := float(WPlaces.SETTLEMENTS[tk].radius)
	player.place(tc + Vector3(4, 0.5, 4), 0.0)
	for e in enemies:
		if is_instance_valid(e):
			e.die(false)
	await get_tree().create_timer(1.0).timeout
	var n := nights
	while not great_night(n + 1):
		n += 1
	nights = n
	clock = weather.dusk() + 0.5
	night = true
	var spot_in := great_spot(player.global_position)
	Engine.time_scale = 6.0
	_great_raid()
	var town_spots: int = great.get("spots", []).size()
	await get_tree().create_timer(40.0, false).timeout   # the first wave (and its stragglers)
	var in_town := 0
	for e in enemies:
		# (the great raid's own: on the great night the night also comes to the town's wall by design, WTowns 0.41,
		# and those foes are meant to come in)
		if is_instance_valid(e) and e.is_alive() and e.has_meta("great") and settlement_at(e.global_position, TOWN_SAFE) != "":
			in_town += 1
	var spawned_in := int(great.get("spawned", 0))
	# Out of the gates: the next wave finds the pilgrim in the open
	var inward := Vector3(-tc.x, 0, -tc.z).normalized()   # toward the heart of the waste: dry ground
	var out := Vector3.INF
	for k in 16:
		var q := tc + inward.rotated(Vector3.UP, k * 0.4) * (tr + TOWN_SAFE + 120.0)
		if not terrain.is_water(q.x, q.z, 0.5) and settlement_at(q, TOWN_SAFE + 60.0) == "" and not safe_at(q):
			out = gpos(Vector2(q.x, q.z))
			break
	player.place(out + Vector3(0, 0.5, 0), 0.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED   # held where it stands: at this pace it would fall through ground not yet laid
	var spot_out := great_spot(player.global_position)
	await get_tree().create_timer(96.0, false).timeout
	var spawned_out := int(great.get("spawned", 0)) - spawned_in
	var near_out := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_meta("great"):
			if settlement_at(e.global_position, TOWN_SAFE) != "":
				in_town += 1
			elif e.global_position.distance_to(out) < 70.0:
				near_out += 1
	Engine.time_scale = 1.0
	player.process_mode = Node.PROCESS_MODE_INHERIT
	# One that strayed in: unmade at the next look; one a check put down on purpose stays
	var stray = spawn_at("hollow", tc + Vector3(2, 1.5, -3))
	stray.set_meta("raid", true)
	stray.set_meta("night_raid", true)
	var kept = spawn_at("hollow", tc + Vector3(-3, 1.5, 2))
	kept.set_meta("raid", true)
	_keep_safe()
	var stray_gone: bool = not stray.is_alive()
	var kept_ok: bool = kept.is_alive()
	print("GREATTOWN town=%s inside_spot=%s town_spots=%d spawned_in=%d in_town=%d" % [tk, spot_in == Vector3.INF, town_spots, spawned_in, in_town])
	print("GREATTOWN out spot=%s spawned_out=%d near_out=%d stray_gone=%s kept=%s" % [spot_out != Vector3.INF, spawned_out, near_out, stray_gone, kept_ok])
	get_tree().quit()


## Testing aid: a cat's paws are heard as its paws come down, at every gait and pace: your own cat, and a friend's
## (as co-op draws it under them, with no world of its own). Each paw heard is at the ground (lift: how far up its
## swing that foot of the body shown was then, 0 at the ground, worst of all heard), and as many are heard as the clip sets down.
func debug_paws() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var out := []
	# (time slowed, so each frame here is as short as a frame in play: the headless run draws few a second)
	Engine.time_scale = 0.4
	for who in ["own", "friend"]:
		var holder := Node3D.new()
		add_child(holder)
		var c := WCat.new().setup(self if who == "own" else null, "floofspeeb", false)
		c.barding = "bone_barding"
		c.ridden = true
		c.puppet = true   # moved by hand here, as a friend's is by their news
		holder.add_child(c)
		var at := player.global_position + Vector3(6.0, 0, 6.0)
		holder.global_position = gpos(Vector2(at.x, at.z))
		await get_tree().process_frame
		var walk := Stride.of(c._skel, c._anim, "Cat_Walk")
		var trot := Stride.of(c._skel, c._anim, "Cat_Trot")
		for pace in [walk * 0.9, trot * 1.2, trot * 2.4]:
			var ft := Footfall.feet(c._skel)
			var lo := {}
			var hi := {}
			var heard := []   ## [foot, its height then]
			var n0 := c._paw_n
			var loops := 0.0
			var clip := ""
			var t := 0.0
			var frames := 0
			var flips := 0
			c._last = c.global_position   # (from where it stands, not from where it was put down)
			c._speed = pace
			while t < 2.5:
				await get_tree().process_frame
				frames += 1
				var dt := get_process_delta_time()
				t += dt
				var fwd := Vector3(sin(holder.rotation.y), 0, cos(holder.rotation.y))
				var p: Vector3 = holder.global_position + fwd * pace * dt
				holder.global_position = gpos(Vector2(p.x, p.z))
				if t < 1.0:
					continue   # into the gait (it changes over a quarter second), then measured
				if c._anim.current_animation != clip:
					if clip != "":
						flips += 1
					clip = c._anim.current_animation
					loops = 0.0
					n0 = c._paw_n
					heard.clear()
				loops += dt * c._anim.speed_scale / c._anim.get_animation(clip).length
				var hs := {}
				for l in ft:
					var h := 1e9
					for b in l[1]:
						h = minf(h, c._skel.get_bone_global_pose(b).origin.y)   # over the body's own ground
					hs[l[0]] = h
					lo[l[0]] = minf(lo.get(l[0], 1e9), h)
					hi[l[0]] = maxf(hi.get(l[0], -1e9), h)
				if c._paw_n > n0:
					heard.append([c._paw_bone, hs[c._paw_bone]])
					n0 = c._paw_n
			var worst := 0.0
			for e in heard:
				worst = maxf(worst, (float(e[1]) - lo[e[0]]) / maxf(hi[e[0]] - lo[e[0]], 1e-3))
			var want := loops * Footfall.plants(c._skel, c._anim, clip).size()
			out.append(("flips=%d " % flips) + "%s:%s:%.1f dt=%.3f legs=%d falls=%d heard=%d want=%.1f lift=%.2f" % [who, clip.trim_prefix("Cat_"), pace, t / frames, ft.size(),
				Footfall.plants(c._skel, c._anim, clip).size(), heard.size(), want, worst])
		holder.queue_free()
	var ok := true
	for o in out:
		var heard := int(o.get_slice("heard=", 1).get_slice(" ", 0))
		var want := float(o.get_slice("want=", 1).get_slice(" ", 0))
		var lift := float(o.get_slice("lift=", 1))
		ok = ok and heard > 0 and absf(heard - want) <= maxf(2.0, want * 0.15) and lift < 0.2 and o.contains("legs=4 falls=4")
	Engine.time_scale = 1.0
	print("PAWS " + " | ".join(out))
	print("PAWS all=%s" % ok)
	get_tree().quit()


## Testing aid: a cigarette burns quicker on a draw and in a gale, grows ash, and the rain puts it out.
func debug_cigrain() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("cigarettes", 2)
	inv.add("lighter", 1)   # something to light it with
	smoke("cigarettes")
	await get_tree().create_timer(3.0).timeout
	var c: WSmoke = smoking
	c._draw_t = 99.0   # no draws while measuring, so the two windows compare fairly
	c._drawing = 0.0
	var l0 := c.left
	await get_tree().create_timer(3.0).timeout
	var calm := l0 - c.left
	weather.kind = "gale"
	weather.k = 1.0
	weather.inside = 0.0
	l0 = c.left
	await get_tree().create_timer(3.0).timeout
	var windy := l0 - c.left
	var ash := c._ash_k > 0.0
	weather.kind = "rain"
	weather.sheltered = false
	await get_tree().create_timer(5.0).timeout
	print("CIGRAIN calm=%.1f windy=%.1f quicker=%s ash=%s out=%s" % [calm, windy, windy > calm * 1.2, ash, not c.lit])
	get_tree().quit()


## Testing aid: a smoke steadies the hands (less sway, quicker settle) and slows the breath's return;
## the calm fades after it is out; a smoke given by a friend lights one and steadies too.
func debug_calm() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var s0: float = player.steady()
	_w_smoke_shared(7, Net.me())
	await get_tree().create_timer(0.5).timeout
	var shared_ok: bool = smoking != null and smoking.lit and player.calm_k() > 0.99
	var s1: float = player.steady()
	smoking.put_out()
	player.calm_until = 0
	inv.add("cigarettes", 1)
	inv.add("lighter", 1)   # something to light it with
	smoke("cigarettes")
	await get_tree().create_timer(0.5).timeout
	var lit_k: float = player.calm_k()
	smoking.put_out()
	await get_tree().create_timer(9.0).timeout
	print("CALM steadier=%s shared=%s lit=%.2f faded=%s" % [s1 < s0 * 0.9, shared_ok, lit_k, player.calm_k() <= 0.0])
	get_tree().quit()


## Testing aid: a smoker in town asks for a cigarette, then takes it and gives something back, once a
## day; the man in the coat, held out one, takes it and goes his way without drawing.
func debug_barter() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("cigarettes", 3)
	var f := WTownsfolk.new().setup(self, player.global_position + Vector3(2, 0, 0), 4.0, 77)
	add_child(f)
	f.smoker = true
	var c0 := inv.count("cigarettes")
	f._chat()
	var asked: bool = f._asked and inv.count("cigarettes") == c0
	var n0 := 0
	for t in WTownsfolk.THANKS:
		n0 += inv.count(t[0])
	f._chat()
	var n1 := 0
	for t in WTownsfolk.THANKS:
		n1 += inv.count(t[0])
	var traded: bool = inv.count("cigarettes") == c0 - 1 and n1 > n0
	f._chat()
	var once: bool = inv.count("cigarettes") == c0 - 1 and not f._asked
	f.queue_free()
	var q := player.global_position + Vector3(15, 0, 0)
	var e = spawn_at("stranger", Vector3(q.x, terrain.height_at(q.x, q.z) + 1.5, q.z))
	await get_tree().create_timer(0.5).timeout
	e._talk = 1
	inv.add("lighter", 1)   # something to light it with
	var took := smoke("cigarettes")
	await get_tree().create_timer(1.0).timeout
	var gone_peace: bool = took and int(e._talk) == 4 and inv.count("cigarettes") == c0 - 2
	print("BARTER asked=%s traded=%s once=%s coat=%s" % [asked, traded, once, gone_peace])
	get_tree().quit()


## Testing aid: roll your own. Ash-leaf seed grows in a planter; the leaf rolls into cigarettes at a
## bench, with papers or with cloth; and the leaf gives seed back.
func debug_rollown() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var c := player.global_position - player.global_transform.basis.z * 5.0
	inv.add("ash_leaf_seed", 1)
	inv.add("wood", 30)
	builder._rq_build(1, "planter", Vector3(c.x, terrain.height_at(c.x, c.z), c.z), player.yaw)
	await get_tree().create_timer(0.5).timeout
	var planter := -1
	for pid in pieces:
		if pieces[pid].kind == "planter":
			planter = pid
	inv.take("ash_leaf_seed", 1)
	_rq_plant(1, planter, "ash_leaf_seed")
	pieces[planter].sown -= 21.0
	_crop_look(planter)
	_rq_harvest(1, planter)
	var leaf := inv.count("ash_leaf")
	inv.add("papers", 2)
	inv.add("cloth", 1)
	inv.add("ash_leaf", 4)
	var c0 := inv.count("cigarettes")
	var rolled := []
	for r in Items.RECIPES:
		if r.id == "cigarettes":
			rolled.append(r.bench)
			ui._make(r)
	var seed_back := Items.RECIPES.any(func(r): return r.id == "ash_leaf_seed")
	print("ROLLOWN grew=%s recipes=%s made=%d seed=%s" % [leaf >= 3, rolled, inv.count("cigarettes") - c0, seed_back])
	get_tree().quit()


## Testing aid (needs a real renderer): a patch that gives back "not a number" in front of the eye, seen
## with the scrub pass off and on; and a plain view with it on, to see it changes nothing else.
func debug_scrubshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.quality = 2
	apply_quality()
	hud.visible = false
	clock = 12.0
	await get_tree().create_timer(2.0).timeout
	var out := OS.get_environment("SHOT_DIR")
	get_viewport().get_texture().get_image().save_png(out + "/plain_on.png")
	_scrub_mi.visible = false
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(out + "/plain_off.png")
	var bad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 0.4)
	bad.mesh = q
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform float z = 0.0;\nvoid fragment() { ALBEDO = vec3(z / z, sqrt(z - 1.0), log(z)); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	bad.material_override = m
	bad.position = Vector3(0.3, 0.1, -2.0)
	player.cam.add_child(bad)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(out + "/nan_off.png")
	_scrub_mi.visible = true
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(out + "/nan_on.png")
	print("SCRUBSHOT saved")
	get_tree().quit()


## Testing aid: the smoke key. A tap lights one; held, the wheel offers what fits (put out, roll by hand,
## offer to a townsman) and does it; with none in the pack it says so.
func debug_smokekey() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var key := Game.key_text("smoke")
	inv.add("lighter", 1)
	inv.add("cigarettes", 3)
	inv.add("ash_leaf", 1)
	inv.add("papers", 1)
	var menu: WSmokeMenu = hud.root.find_children("*", "WSmokeMenu", true, false)[0] if hud.root.find_children("*", "WSmokeMenu", true, false).size() > 0 else null
	# A tap
	var n0 := inv.count("cigarettes")
	Input.action_press("smoke")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("smoke")
	await get_tree().create_timer(0.3).timeout
	var tapped: bool = smoking != null and smoking.lit and inv.count("cigarettes") == n0 - 1
	# Held: the wheel opens with what fits
	Input.action_press("smoke")
	await get_tree().create_timer(0.5).timeout
	var shown: bool = menu != null and menu.visible
	# Open centred on the screen, filling it, at any screen size and menu scale (it once opened in the top-left).
	# The window is that screen's size, and the view is drawn at it pixel for pixel (the stretch's base size
	# set to it, as a headless window's is not the screen's), then scaled by the menu-and-text size as Settings does.
	var centred := menu != null
	var sizes_seen: Array = []
	var win := get_window()
	var was_size := win.size
	var was_base := win.content_scale_size
	var was_scale := win.content_scale_factor
	for at in [[Vector2i(2560, 1440), 1.0], [Vector2i(1920, 1080), 1.0], [Vector2i(2560, 1440), 1.2], [Vector2i(1280, 720), 0.9]]:
		win.size = at[0]
		win.content_scale_size = at[0]
		win.content_scale_factor = at[1]
		await get_tree().process_frame
		await get_tree().process_frame
		if menu:
			var vr := menu.get_viewport_rect()
			var mr := menu.get_global_rect()
			sizes_seen.append("%dx%d" % [roundi(vr.size.x), roundi(vr.size.y)])
			if mr.get_center().distance_to(vr.get_center()) > 2.0 or mr.size.distance_to(vr.size) > 2.0:
				centred = false
				print("SMOKEKEY off-centre screen=%s scale=%s menu=%s view=%s" % [at[0], at[1], mr, vr])
	win.size = was_size
	win.content_scale_size = was_base
	win.content_scale_factor = was_scale
	await get_tree().process_frame
	print("SMOKEKEY centred=%s sizes=%s" % [centred, sizes_seen])
	var ids: Array = menu.entries.map(func(e): return e[0]) if menu else []
	menu.choice = ids.find("out") if menu else -1
	ids = ids.filter(func(i): return i != "break")
	Input.action_release("smoke")
	await get_tree().create_timer(0.3).timeout
	var out_ok: bool = smoking != null and not smoking.lit
	smoke_do("roll:cigarettes")
	await get_tree().create_timer(4.6).timeout   # three beats by hand, none pressed: a loose one
	var rolled := inv.count("cigarettes") + inv.count("loose:cigarettes") == n0 and inv.count("papers") == 0 and not player.input_locked
	# A townsman beside you
	var f := WTownsfolk.new().setup(self, player.global_position + Vector3(2, 0, 0), 2.0, 99)
	add_child(f)
	f.global_position = player.global_position + Vector3(2, 0, 0)
	await get_tree().create_timer(0.3).timeout
	var offers: bool = smoke_options().any(func(e): return e[0] == "folk")
	f.smoker = true
	var before := inv.count("cigarettes")
	smoke_do("folk")
	var took := inv.count("cigarettes") == before - 1
	smoke_do("folk")
	var once := inv.count("cigarettes") == before - 1
	# Held and let go with nothing chosen: the wheel waits; a click there lights the one pointed at
	f.queue_free()
	inv.add("cig_rust", 1)   # two kinds held, so the wheel has more than one thing on it
	await get_tree().create_timer(0.3).timeout
	Input.action_press("smoke")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("smoke")
	await get_tree().create_timer(0.2).timeout
	var waits: bool = menu.visible and menu.stay
	menu.choice = menu.entries.map(func(e): return str(e[0]).begins_with("light:")).find(true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await get_tree().create_timer(0.3).timeout
	var clicked: bool = not menu.visible and smoking != null and smoking.lit
	if smoking:
		smoking.put_out()
	for k in cigs_held():
		inv.take(k, inv.count(k))
	var none: bool = smoke_options()[0][0] == "none"
	print("SMOKEKEY key=%s tap=%s wheel=%s ids=%s out=%s rolled=%s offers=%s took=%s once=%s none=%s waits=%s/%s" % [key, tapped, shown, ids, out_ok, rolled, offers, took, once, none, waits, clicked])
	get_tree().quit()


## Testing aid: smoking's side paths. Kinds of leaf burn and steady their own ways; with nothing to light
## it with you are told so, and by a fire you need nothing; a curing rack cures ash-leaf in a day; a smoke
## by the fire gives breath back quicker; a smoke break sits you down and any move gets you up; a townsman
## given a smoke is a friend, and the town's traders go a little easier; traders take cigarettes at their
## worth; and the journal keeps count.
func debug_smokelife() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	# Out in the open, nothing to light it with
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(300, 260)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	inv.take("matches", inv.count("matches"))
	for l in LIGHTERS:
		inv.take(l, inv.count(l))
	inv.add("cig_salt", 2)
	inv.add("cig_ember", 2)
	var nolight := not smoke("cig_salt") and inv.count("cig_salt") == 2
	inv.add("lighter", 1)
	smoke("cig_salt")
	var salt_left: float = smoking.left
	smoking.put_out()
	smoke("cig_ember")
	await get_tree().create_timer(0.5).timeout
	var slow: bool = salt_left > smoking.left * 2.0
	var strong: bool = player.calm_power > 1.5
	smoking.put_out()
	inv.take("lighter", 1)
	# By a campfire: lit off the fire, and the breath comes back quicker
	var at := player.global_position + Vector3(2.5, 0, 0)
	builder._rq_build(1, "campfire", Vector3(at.x, terrain.height_at(at.x, at.z), at.z), 0.0)
	await get_tree().create_timer(1.0).timeout
	var src := light_source()
	var offfire := smoke("cig_ember")
	await get_tree().create_timer(1.2).timeout
	var fireside: bool = player.fireside_k > 0.9
	# A smoke break: sat, and a step gets you up
	smoke_do("break")
	await get_tree().create_timer(1.5).timeout
	var sat: bool = player.on_break and player.cam.position.z > 0.2
	Input.action_press("move_forward")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("move_forward")
	var up: bool = not player.on_break
	# A curing rack: four leaves hung, cured a day later
	var rp := player.global_position + Vector3(-4, 0, 3)
	builder._rq_build(1, "rack", Vector3(rp.x, terrain.height_at(rp.x, rp.z), rp.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	var rack := -1
	for pid in pieces:
		if pieces[pid].kind == "rack":
			rack = pid
	inv.add("ash_leaf", 4)
	inv.take("ash_leaf", 4)
	_rq_plant(1, rack, "ash_leaf")
	await get_tree().process_frame
	var curing: bool = rack >= 0 and pieces[rack].crop == "ash_leaf" and crop_left(rack) > 20.0
	pieces[rack].sown = world_hours() - 25.0
	var cured0 := inv.count("cured_leaf")
	_rq_harvest(Net.me(), rack)
	await get_tree().create_timer(0.5).timeout
	var cured := inv.count("cured_leaf") - cured0
	# A townsman given a smoke: a friend, and a little off at the town's traders
	var town := "cinderwick"
	var before: float = ui._discount(town)
	var f := WTownsfolk.new().setup(self, gpos(WPlaces.spos(town)), 2.0, 4242)
	add_child(f)
	f.smoker = true
	inv.add("cigarettes", 2)
	f.offer_smoke()
	await get_tree().create_timer(0.3).timeout
	var friend: bool = f.is_friend() and ui._discount(town) > before
	var coin: bool = ui.sell_price("cig_ember") > int(Items.info("cig_ember").value * 0.6 * skills.sell_mult())
	var journal: String = smoke_journal()
	print("SMOKELIFE nolight=%s slow=%s strong=%s src=%s offfire=%s fireside=%s sat=%s up=%s curing=%s cured=%d friend=%s coin=%s journal=%s" % [nolight, slow, strong, src, offfire, fireside, sat, up, curing, cured, friend, coin, journal.contains("Tried")])
	get_tree().quit()


## Testing aid: the pack's pouch. Smokes and lights go to it first, nothing else lies there, it saves and
## loads apart from the pack, and an older save's smokes settle into it.
func debug_pouch() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var gs := inv.general_size()
	# A new pilgrim's cotton, in the earpro place
	var cotton: bool = inv.slots[gs + 4] != null and inv.slots[gs + 4].id == "cotton_plugs"
	for i in inv.slots.size():
		inv.slots[i] = null
	inv.add("cigarettes", 5)
	inv.add("matches", 8)
	inv.add("lighter", 1)
	inv.add("wood", 5)
	var placed: bool = inv.slots[gs] != null and inv.slots[gs].id == "cigarettes" and inv.slots[gs + 2] != null and inv.slots[gs + 2].id == "matches" \
		and inv.slots[gs + 3] != null and inv.slots[gs + 3].id == "lighter" and inv.slots[0] != null and inv.slots[0].id == "wood"
	var kept_out: bool = not inv.fits(gs, "wood") and inv.fits(gs, "cig_salt") and inv.fits(gs + 2, "lighter_bone")
	# Saved and loaded
	var d := char_data()
	for i in inv.slots.size():
		inv.slots[i] = null
	apply_char(d)
	var loaded: bool = inv.count("cigarettes") == 5 and inv.slots[gs] != null and inv.slots[gs].id == "cigarettes" and inv.count("lighter") == 1
	# An older save: smokes in the pack, no pouch
	var old: Array = [["cig_ember", 3], ["wood", 2], ["matches", 4]]
	d["inv"] = old
	d.erase("pouch")
	apply_char(d)
	var settled: bool = inv.slots[gs] != null and inv.slots[gs].id == "cig_ember" and inv.slots[gs + 2] != null and inv.slots[gs + 2].id == "matches" and inv.count("wood") == 2
	# Grown pack: the pouch stays at the end
	inv.grow(gs + 4)
	var grown: bool = inv.general_size() == gs + 4 and inv.slots[gs + 4] != null and inv.slots[gs + 4].id == "cig_ember"
	# The earpro place (0.45): hearing protection goes there first, and the ears key puts it in and takes it out
	inv.add("earmuffs", 1)
	var ep: int = inv.general_size() + 4
	var ears_in: bool = inv.slots[ep] != null and inv.slots[ep].id == "earmuffs" and inv.place_kind(ep) == "ears" and not inv.fits(ep, "wood")
	arms.wear.erase("ears")
	toggle_ears()
	var worn_ok: bool = str(arms.wear.get("ears", "")) == "earmuffs" and inv.slots[ep] == null
	toggle_ears()
	var back_ok: bool = arms.wear.get("ears", "") == "" and inv.slots[ep] != null and inv.slots[ep].id == "earmuffs"
	print("POUCH placed=%s kept_out=%s loaded=%s settled=%s grown=%s earpro=%s cotton=%s" % [placed, kept_out, loaded, settled, grown, ears_in and worn_ok and back_ok, cotton])
	get_tree().quit()


## Chickens: a coop, birds let loose, fed birds laying and hungry ones not, eggs taken, a hen sitting and
## the chick hatching and growing, a bird crated and one butchered, the flock kept in the save, a light
## guarding the coop from raids, a wild ash-fowl caught low with grain, a feather bed's softer sleep.
func debug_signal() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.set_kind("clear", 600.0, 0.3)
	clock = 12.0
	inv.add("cig_ember", 1)
	inv.add("matches", 2)
	var offered_unlit := smoke_options().any(func(o): return o[0] == "signal")
	_light_kind("cig_ember")
	await get_tree().create_timer(1.0).timeout
	var offered := smoke_options().any(func(o): return o[0] == "signal")
	var kids := get_child_count()
	smoke_do("signal")
	await get_tree().create_timer(0.5).timeout
	var spent := not smoking_lit()
	var up := get_child_count() > kids
	var shown := signals_now().size() == 1
	var red: bool = signals_now()[0][1].r > signals_now()[0][1].b if shown else false
	signals[Net.me()][2] = Time.get_ticks_msec() - 1
	var gone := signals_now().is_empty()
	print("SIGNAL offered=%s not_unlit=%s spent=%s up=%s shown=%s red=%s gone=%s" % [offered, not offered_unlit, spent, up, shown, red, gone])
	get_tree().quit()


func debug_wind() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.set_kind("clear", 600.0, 0.7)
	weather.k = 0.0
	clock = 12.0
	# A fair day's wind differs from day to day, the same on every call
	var ks := {}
	for d in range(1, 40):
		day = d
		ks[snappedf(weather.still_k(), 0.01)] = true
	var varies := ks.size() >= 3
	var still_d := -1
	var brisk_d := -1
	for d in range(1, 80):
		day = d
		if weather._day_wind(d) <= 0.2 and weather._day_wind(d + 1) <= 0.2 and still_d < 0:
			still_d = d
		if weather._day_wind(d) >= 1.3 and weather._day_wind(d + 1) >= 1.3 and brisk_d < 0:
			brisk_d = d
	day = still_d
	await get_tree().create_timer(0.3).timeout
	var still: float = WFire.gust.length()
	var still_sail: float = sea.wind
	day = brisk_d
	await get_tree().create_timer(0.3).timeout
	var brisk: float = WFire.gust.length()
	var dir_ok := Vector2(WFire.gust.x, WFire.gust.z).normalized().dot(Vector2(cos(0.7), sin(0.7))) > 0.99
	weather.set_kind("gale", 600.0, -2.0)
	weather.k = 1.0
	await get_tree().create_timer(0.3).timeout
	var gale: float = WFire.gust.length()
	var turned := Vector2(WFire.gust.x, WFire.gust.z).normalized().dot(Vector2(cos(-2.0), sin(-2.0))) > 0.99
	# A camp fire's smoke and one's own cigarette lean the same way
	var f := WFire.make(1.0, true, true)
	add_child(f)
	f.global_position = player.global_position + Vector3(4, 0, 0)
	await get_tree().create_timer(0.5).timeout
	var fsm: CPUParticles3D = f._puffs.back()
	var fire_leans: bool = Vector2(fsm.gravity.x, fsm.gravity.z).normalized().dot(Vector2(cos(-2.0), sin(-2.0))) > 0.99
	inv.add("cigarettes", 1)
	inv.add("matches", 2)
	_light_cig("cigarettes")
	await get_tree().create_timer(2.5).timeout
	var cig_leans: bool = smoking != null and smoking._gust.distance_to(WFire.gust * (1.0 - float(weather.inside))) < 0.01 and smoking._gust.length() > 0.5
	var friend := WSmoke.new()
	add_child(friend)
	friend.light(null)
	await get_tree().create_timer(2.5).timeout
	var friend_leans: bool = friend._gust.distance_to(WFire.gust) < 0.01
	print("WIND varies=%s still=%s brisk=%s gale=%s dir=%s turned=%s fire=%s cig=%s friend=%s  (%.2f %.2f %.2f sail %.2f)" % [varies, still < 0.08, brisk > 0.25, gale > 0.8, dir_ok, turned, fire_leans, cig_leans, friend_leans, still, brisk, gale, still_sail])
	get_tree().quit()


## Testing aid: villages grow. A town counts good dawns only while safe, fed (not the lean Salt Frost) and
## with its hearth lit; enough of them and a child is due, born when a pilgrim comes (or unseen after some
## days), carried in a bundle, then a small child who grows; never more than WBirths.MAX_KIDS a town; kept.
func debug_births() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 12.0
	night = false
	var k := "cinderwick"
	births.from_data({})
	day = 3   # the Thaw, and no feast here
	town_roads.safety[k] = 10
	births.dawn()
	var held_unsafe: bool = int(births.rec(k).good) == 0
	town_roads.safety[k] = 80
	day = WWeather.SEASON_DAYS * WBirths.LEAN + 3   # the Salt Frost: lean
	births.dawn()
	var held_lean: bool = int(births.rec(k).good) == 0
	day = 3
	for i in WBirths.GOOD_DAWNS:
		births.dawn()
	var due: bool = int(births.rec(k).due) == day
	# No one near: it waits for a visitor
	player.place(gpos(WPlaces.spos(k) + Vector2(400, 0)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	births.host_tick(1.0)
	var waited: bool = births.kids_of(k).is_empty()
	player.place(gpos(WPlaces.spos(k) + Vector2(6, 6)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	births.host_tick(1.0)
	var born_now: bool = births.kids_of(k).size() == 1 and int(births.rec(k).due) == -1
	var c: Dictionary = births.kids_of(k)[0]
	births.answer(int(c.id), "Wick")
	ui.close_all()
	births.tick(1.0)
	var nd: Array = births._nodes.get(int(c.id), [])
	var bundle: bool = not nd.is_empty() and nd[1] == "babe" and nd[0].bundle and nd[0].has_node("Bundle")
	c.born = world_hours() - WBirths.BABE_H - 5.0
	births.tick(1.0)
	nd = births._nodes.get(int(c.id), [])
	var small: bool = not nd.is_empty() and str(nd[1]).begins_with("child") and nd[0].size < 0.6 and not nd[0].bundle
	c.born = world_hours() - WBirths.GROW_H - 1.0
	births.tick(1.0)
	nd = births._nodes.get(int(c.id), [])
	var grown: bool = not nd.is_empty() and absf(nd[0].size - 0.85) < 0.01
	# Due for days with no visitor: born unseen, and the town names it
	var u := "lanternwell"
	births.rec(u).due = day - WBirths.DUE_WAIT
	births.host_tick(1.0)
	var unseen: bool = births.kids_of(u).size() == 1 and str(births.kids_of(u)[0].name) != ""
	# Never more than MAX_KIDS a town, and no more drawn
	for i in 10:
		births.rec(k).due = day
		births.host_tick(1.0)
	var capped: bool = births.kids_of(k).size() == WBirths.MAX_KIDS
	births.tick(1.0)
	ui.close_all()
	var drawn := 0
	for f in get_tree().get_nodes_in_group("townsfolk"):
		if f.has_meta("child") and not f.is_queued_for_deletion():
			drawn += 1
	# A player's base: two settlers, a snug lit fire and food in its chest; each good dawn eats one
	var bc: Vector3 = gpos(WPlaces.spos(k) + Vector2(700, 300))
	player.place(bc + Vector3(-6, 0.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var put := func(kind: String, off: Vector3):
		builder._rq_build(1, kind, gpos(Vector2(bc.x + off.x, bc.z + off.z)), 0.0)
	put.call("campfire", Vector3.ZERO)
	put.call("bedroll", Vector3(2.5, 0, 0))
	put.call("bedroll", Vector3(-2.5, 0, 0))
	put.call("bedroll", Vector3(0, 0, 2.5))
	put.call("torch", Vector3(0, 0, -3))
	put.call("chest", Vector3(3, 0, 3))
	await get_tree().create_timer(0.5).timeout
	var fire := -1
	for pid in pieces:
		if pieces[pid].kind == "campfire" and pieces[pid].pos.distance_to(bc) < 5.0:
			fire = pid
	inv.add("wood", 10)
	add_wood(fire)
	var bk := WBirths.base_key(fire)
	var one_settler: bool
	settlers.add({"id": 901, "fire": fire, "job": "keeper", "name": "Oda", "seed": 1, "want": ["tar", 999]})
	births.dawn()
	one_settler = int(births.rec(bk).good) == 0
	settlers.add({"id": 902, "fire": fire, "job": "hunter", "name": "Ivo", "seed": 2, "want": ["tar", 999]})
	births.dawn()
	var no_food: bool = int(births.rec(bk).good) == 0
	var cid: String = settlers.chests_at(fire)[0]
	containers[cid][0] = ["meat", 10]
	for i in WBirths.GOOD_DAWNS:
		births.dawn()
	var ate: bool = containers[cid][0] != null and int(containers[cid][0][1]) == 10 - WBirths.GOOD_DAWNS
	var bdue: bool = int(births.rec(bk).due) == day
	births.host_tick(1.0)
	var bborn: bool = births.kids_of(bk).size() == 1 and births.asking == int(births.kids_of(bk)[0].id)
	births.answer(int(births.kids_of(bk)[0].id), "Ember")
	ui.close_all()
	births.tick(1.0)
	var bdrawn: bool = births._nodes.has(int(births.kids_of(bk)[0].id))
	for i in 5:
		births.rec(bk).due = day
		births.host_tick(1.0)
	ui.close_all()
	var bcap: bool = births.kids_of(bk).size() == WBirths.BASE_KIDS
	var base := "snug=%d settlers=%s food=%s ate=%s due=%s born=%s drawn=%s cap=%s" % [comfort(pieces[fire].pos), one_settler, no_food, ate, bdue, bborn, bdrawn, bcap]
	# Kept in the world's save
	births.from_data(JSON.parse_string(JSON.stringify(world_data().births)))
	var kept: bool = births.kids_of(k).size() == WBirths.MAX_KIDS and str(births.kids_of(k)[0].name) == "Wick" and births.kids_of(u).size() == 1 \
		and births.kids_of(bk).size() == WBirths.BASE_KIDS and str(births.kids_of(bk)[0].name) == "Ember"
	births.from_data(null)
	var old: bool = births.towns.is_empty()
	print("BIRTHS held_unsafe=%s held_lean=%s due=%s waited=%s born=%s bundle=%s small=%s grown=%s unseen=%s capped=%s drawn=%d kept=%s old=%s" % [
		held_unsafe, held_lean, due, waited, born_now, bundle, small, grown, unseen, capped, drawn, kept, old])
	print("BIRTHS base %s" % base)
	get_tree().quit()


## Testing aid: the naming rite. Those near are asked, with names from the land's own words or their own;
## a bad or long name is cleaned or refused; the first answer wins and closes everyone's prompt; the child
## is greeted by name, its town's folk speak of it, its town's record shows it; unanswered, the town names it.
func debug_namerite() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	clock = 12.0
	night = false
	var k := "cinderwick"
	births.from_data({})
	player.place(gpos(WPlaces.spos(k) + Vector2(6, 6)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	births.rec(k).due = day
	births.host_tick(1.0)
	var c: Dictionary = births.kids_of(k)[0]
	var asked: bool = births.asking == int(c.id) and str(c.name) == ""
	births.tick(1.0)
	var shown: bool = ui._panel_name == "child"
	var offer: Array = births.offer(k, int(c.seed))
	var land_words: Array = WBirths.LAND_NAMES.get(births.land_of(k), WBirths.LAND_NAMES.ash)
	var offered: bool = offer.size() == 3 and offer.all(func(n): return n in land_words)
	var refused: bool = WBirths.clean("x") == "" and WBirths.clean("Shitface") == "" and WBirths.clean("  ") == "" and not births.answer(int(c.id), "!!") \
		and WBirths.clean("big dick") == "" and WBirths.clean("Dickon") == "Dickon" and WBirths.clean("Killian") == "Killian"
	var cl := WBirths.clean("  anna-lise o'neil the third <b>")
	var short: bool = cl.length() <= WBirths.NAME_MAX and cl.begins_with("Anna-lise")
	births.ask_name(1, int(c.id), "tallow")
	births.ask_name(2, int(c.id), "Rust")
	var first: bool = str(c.name) == "Tallow"
	var closed: bool = ui._panel_name != "child" and births.asking == -1
	births.tick(1.0)
	var nd: Array = births._nodes.get(int(c.id), [])
	if not nd.is_empty():
		nd[0].global_position = player.global_position + Vector3(1, 0, 0)
	births._greeted.clear()
	births.tick(1.0)
	var greet: bool = births._greeted.has(int(c.id)) and births.talk_line(c).contains("Tallow")
	var mention: bool = births.folk_line(k).contains("Tallow")
	var ledger: bool = births.ledger(k) == "Born here: Tallow"
	# Nobody answers: the town names it
	births.rec(k).due = day
	births.host_tick(1.0)
	ui.close_all()
	var c2: Dictionary = births.kids_of(k)[1]
	births._asks[int(c2.id)] = 0.5
	births.host_tick(1.0)
	var town: bool = str(c2.name) != "" and str(c2.by) == "" and str(c2.name) in land_words and str(c2.name) != "Tallow"
	# Kept in the world's save, with who named it
	var wd := world_data()
	births.from_data({})
	births.from_data(JSON.parse_string(JSON.stringify(wd.births)))
	var kept: bool = births.ledger(k).contains("Tallow") and str(births.kids_of(k)[0].by) == bed_name()
	print("NAMERITE asked=%s shown=%s offered=%s refused=%s short=%s first=%s closed=%s greet=%s mention=%s ledger=%s town=%s kept=%s" % [
		asked, shown, offered, refused, short, first, closed, greet, mention, ledger, town, kept])
	get_tree().quit()


## Testing aid: kits and kids. Your cat, kept fed at home for three dawns, has a kit; it follows you, is too
## small to ride, grows, and is then ridden as your own, the other cat waiting; kept in your save. Goat
## herds have kids at their mothers' sides, most in the Thaw.
func debug_kits() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 12.0
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(300, 260)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	var fp := player.global_position + Vector3(5, 0, 0)
	builder._rq_build(1, "campfire", Vector3(fp.x, terrain.height_at(fp.x, fp.z), fp.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	for pid in pieces:
		if pieces[pid].kind == "campfire":
			_w_fuel(pid, world_hours() + 200.0)
	inv.add("raw_meat", 8)
	var c := WCat.new().setup(self, "floofspeeb", true)
	add_child(c)
	c.global_position = gpos(Vector2(player.global_position.x + 3.0, player.global_position.z))
	for i in 3:
		cat_used(c)
	var home := cat_home(cat) == "base"
	_kit_dawn()
	var unfed: bool = cat.home == 0 and kit == null
	for i in 3:
		feed_cat(cat)
	var fed: bool = cat.fed_left() > WCat.FEED_CAP - 1.0
	var capped: bool = not feed_cat(cat) and inv.count("raw_meat") == 2
	# Away from home: no dawn counts
	cat.global_position = gpos(Vector2(player.global_position.x + 120.0, player.global_position.z))
	_kit_dawn()
	var away: bool = cat.home == 0
	cat.global_position = gpos(Vector2(player.global_position.x + 3.0, player.global_position.z))
	for i in WCat.KIT_DAWNS:
		_kit_dawn()
	var born_ok: bool = kit != null and kit.young() and cat.home == 0
	await get_tree().create_timer(0.3).timeout
	var small: bool = kit != null and kit._body.scale.x < 0.5
	var norides: bool = kit != null and not kit.can_ride()
	# A friend sees it too: small and unsaddled at your heel
	var fc := Companion.new().setup(1)
	add_child(fc)
	fc.pose([player.global_position + Vector3(0, 0, 3), 0.0, 0.0, false, 1.0, "", false, false, "shotgun", [], "", false, false, _kit_pose()])
	var seen: bool = fc._kit != null and fc._kit.bare and fc._kit.scale.x < 0.5 and fc._kit.global_position.distance_to(kit.global_position) < 0.1
	fc.queue_free()
	var mine := cat
	if kit:
		cat_used(kit)
	var petted: bool = cat == mine and player.mount == null
	# It follows
	player.place(player.global_position + Vector3(0, 0.5, 14.0), 0.0)
	await get_tree().create_timer(4.0).timeout
	var follows: bool = kit != null and Vector2(kit.global_position.x, kit.global_position.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) < 7.0
	# Grown: big, and ridden as your own; the other cat waits
	kit.born = world_hours() - WCat.KIT_GROW_H - 1.0
	await get_tree().create_timer(0.3).timeout
	var grown: bool = absf(kit._body.scale.x - 1.0) < 0.01 and kit.can_ride()
	var k0 := kit
	cat_used(kit)
	var rides: bool = cat == k0 and player.mount == k0 and kit == mine
	dismount()
	# Kept in the save
	var d := char_data()
	var kd: Dictionary = d.get("kit", {})
	var mine_name := mine.cat_name
	var saved: bool = str(kd.get("name", "")) == mine_name and d.cat.has("born")
	kit.queue_free()
	kit = null
	_kit_saved = kd
	await get_tree().create_timer(0.5).timeout
	var back: bool = kit != null and kit.cat_name == mine_name
	# Goat herds: a kid keeps by its mother
	var gp := player.global_position + Vector3(70, 0, 0)
	gp.y = terrain.height_at(gp.x, gp.z) + 0.4
	var dam := _w_beast(990001, "goat", gp)
	var kp := gp + Vector3(9, 0, 0)
	kp.y = terrain.height_at(kp.x, kp.z) + 0.4
	var kidb := _w_beast(990002, "kid", kp)
	kidb.mother = dam
	await get_tree().create_timer(4.0).timeout
	var at_side: bool = kidb.global_position.distance_to(dam.global_position) < 5.0 and kidb.spec.size < dam.spec.size
	var n_thaw := 0
	var n_late := 0
	var d0 := day
	for i in 400:
		day = 1
		n_thaw += 1 if goat_kid_due() else 0
		day = WWeather.SEASON_DAYS + 1
		n_late += 1 if goat_kid_due() else 0
	day = d0
	var thaw: bool = n_thaw > 180 and n_late < 160 and n_late > 40
	print("KITS friend_sees=%s" % seen)
	print("KITS home=%s unfed=%s fed=%s capped=%s away=%s born=%s small=%s norides=%s petted=%s follows=%s grown=%s rides=%s saved=%s back=%s goatkid=%s thaw=%s" % [
		home, unfed, fed, capped, away, born_ok, small, norides, petted, follows, grown, rides, saved, back, at_side, thaw])
	get_tree().quit()


func debug_chickens() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 12.0
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(300, 260)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	var cp := player.global_position + Vector3(6, 0, 0)
	builder._rq_build(1, "coop", Vector3(cp.x, terrain.height_at(cp.x, cp.z), cp.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	var coop := -1
	for pid in pieces:
		if pieces[pid].kind == "coop":
			coop = pid
	inv.add("crate_hen", 2)
	inv.add("crate_rooster", 1)
	inv.add("grain", 10)
	for id in ["crate_hen", "crate_hen", "crate_rooster"]:
		inv.take(id, 1)
		_rq_coop(1, coop, "loose", id)
	var f: Dictionary = flock.of(coop)
	var loose: bool = f.birds.size() == 3 and inv.count("crate_hen") == 0
	# Unfed for a day: nothing
	f.t = world_hours() - 24.0
	flock.tick()
	f = flock.of(coop)
	var hungry: bool = int(f.eggs) == 0
	# Fed, a day passes: two hens, two eggs
	var need := flock.fill_need(f, inv.count("grain"), 0)
	inv.take("grain", int(need[0]))
	_rq_coop(1, coop, "feed", need)
	f = flock.of(coop)
	var filled: bool = int(need[0]) == 4 and absf(flock.feed_left(f) - WFlock.FEED_CAP) < 0.1
	f.t = world_hours() - 24.0
	f.fed = world_hours() + 24.0
	flock.tick()
	f = flock.of(coop)
	var laid: bool = int(f.eggs) == 2
	_rq_coop(1, coop, "sit", 0)
	f = flock.of(coop)
	var sat: bool = f.sit.size() == 1 and int(f.eggs) == 1
	_rq_coop(1, coop, "eggs", 0)
	var took: bool = inv.count("egg") == 1 and int(flock.of(coop).eggs) == 0
	f = flock.of(coop)
	f.sit[0] = float(f.sit[0]) - WFlock.HATCH_H - 1.0
	f.t = world_hours() - 0.5
	flock.tick()
	f = flock.of(coop)
	var hatched: bool = WFlock.count(f, "chick") == 1 and f.sit.is_empty()
	for b in f.birds:
		if b.s == "chick":
			b.born = float(b.born) - WFlock.GROW_H - 1.0
	f.t = world_hours() - 0.5
	flock.tick()
	f = flock.of(coop)
	var grew: bool = WFlock.count(f, "chick") == 0 and f.birds.size() == 4
	# Crate one, butcher one
	var meat0 := inv.count("raw_meat")
	_rq_coop(1, coop, "crate", int(f.birds[0].id))
	f = flock.of(coop)
	_rq_coop(1, coop, "butcher", int(f.birds[0].id))
	f = flock.of(coop)
	var crated: bool = inv.count("crate_hen") + inv.count("crate_rooster") == 1
	var butchered: bool = inv.count("raw_meat") == meat0 + 2 and inv.count("feather") >= 3 and f.birds.size() == 2
	# Kept in the save
	var wd := world_data()
	var saved: bool = (wd.pieces[coop][5].flock as Dictionary).birds.size() == 2
	# The birds are drawn by the coop
	await get_tree().create_timer(0.5).timeout
	var drawn: bool = flock._looks.has(coop) and flock._looks[coop].birds.size() == 2
	# Unguarded, a raid can take birds; a torch beside it guards it
	var open_coop: bool = not coop_guarded(pieces[coop].pos)
	builder._rq_build(1, "torch", pieces[coop].pos + Vector3(3, 0, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var guarded: bool = coop_guarded(pieces[coop].pos)
	var raid_took: bool = flock.take(coop, 5) == 2 and flock.of(coop).birds.is_empty()
	# A wild ash-fowl, caught low with grain
	var bid := _beast_next
	_beast_next += 1
	var fowl := _w_beast(bid, "fowl", player.global_position + Vector3(0, 0.4, 1.5))
	await get_tree().create_timer(0.3).timeout
	var crates0 := inv.count("crate_hen") + inv.count("crate_rooster")
	player.crouch_k = 0.0
	catch_fowl(fowl)
	var tall_fails: bool = inv.count("crate_hen") + inv.count("crate_rooster") == crates0
	player.crouch_k = 1.0
	catch_fowl(fowl)
	await get_tree().create_timer(0.3).timeout
	var caught: bool = inv.count("crate_hen") + inv.count("crate_rooster") == crates0 + 1 and not beasts.has(bid)
	# A feather bed: rested longer
	_wake_rested()
	var plain := rested
	builder._rq_build(1, "featherbed", player.global_position + Vector3(-1.5, 0, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	_wake_rested()
	var soft: bool = rested > plain
	var sold: bool = "crate_hen" in town_roads.stock_at("trader", "cinderwick") and Items.RECIPES.any(func(r): return r.id == "egg_pie")
	print("CHICKENS loose=%s hungry=%s filled=%s laid=%s sat=%s took=%s hatched=%s grew=%s crated=%s butchered=%s saved=%s drawn=%s open=%s guarded=%s raid=%s tall_fails=%s caught=%s soft=%s sold=%s" % [
		loose, hungry, filled, laid, sat, took, hatched, grew, crated, butchered, saved, drawn, open_coop, guarded, raid_took, tall_fails, caught, soft, sold])
	get_tree().quit()


## Pictures of a coop with its flock out, and of a town's birds (SHOT_DIR), to look over by eye.
func debug_coopshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	player.place(gpos(WPlaces.spos("cinderwick") + Vector2(300, 260)) + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.5).timeout
	var fw := -player.global_basis.z
	fw.y = 0.0
	fw = fw.normalized()
	var cp := player.global_position + fw * 6.0
	builder._rq_build(1, "coop", Vector3(cp.x, terrain.height_at(cp.x, cp.z), cp.z), atan2(fw.x, fw.z) + PI)
	await get_tree().create_timer(0.5).timeout
	for pid in pieces:
		if pieces[pid].kind == "coop":
			for id in ["crate_hen", "crate_hen", "crate_hen", "crate_rooster"]:
				_rq_coop(1, pid, "loose", id)
			var f: Dictionary = flock.of(pid)
			f.birds.append({"id": 99, "s": "chick", "born": world_hours()})
			_w_flock(pid, f.duplicate(true))
	if player.weapon:
		player.weapon.visible = false
	await get_tree().create_timer(6.0).timeout
	var out := OS.get_environment("SHOT_DIR")
	get_viewport().get_texture().get_image().save_png(out + "/coop.png")
	get_tree().quit()


## Testing aid for the road bot (tools/roadbot.py): the world's places, the beacon road's steps and a coarse map
## of land and sea, written as JSON to $DUMP. The bot plays the road on this, in simulated hours.
func debug_worlddump() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var v2 := func(p) -> Array:
		if p is Vector3:
			return [snappedf(p.x, 0.1), snappedf(p.z, 0.1)]
		if p is Vector2:
			return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
		return []
	var d := {"start": v2.call(WPlaces.start), "walk": player.walk_speed, "run": player.run_speed, "cat_mult": WCat.WALK,
		"boats": {}, "half": WPlaces.HALF, "event_every": [WEvents.EVERY.x, WEvents.EVERY.y]}
	for b in WBoat.KINDS:
		d.boats[b] = {"row": WBoat.KINDS[b].row, "sail": WBoat.KINDS[b].sail}
	d.settlements = []
	for k in WPlaces.SETTLEMENTS:
		var s: Dictionary = WPlaces.SETTLEMENTS[k]
		var p := gpos(WPlaces.spos(k))
		d.settlements.append({"k": k, "name": s.name, "pos": v2.call(p), "land": land_at(p), "isle": str(terrain.isle_at(p.x, p.z, 1.2).get("key", "")),
			"shore": str(s.get("shore", "")), "second": bool(s.get("second", false)), "camp": bool(s.get("camp", false)),
			"wanted": WWanted.rule_of(k)})
	# Wanted notices (WWanted): each town's first, as this world draws it (the Far Shores' after the turn, as they
	# are only reached then); "posts" in each settlement's rule says whether its land has room for one at all
	d.wanted_rules = {"cap": WWanted.CAP, "home_from": WWanted.HOME_FROM, "wait_days": WWanted.WAIT_DAYS, "coin_base": WWanted.COIN_BASE,
		"coin_tier": WWanted.COIN_TIER, "rep": WWanted.REP, "fitting_every": WWanted.FITTING_EVERY, "rise_near": WWanted.SPAWN_NEAR, "escort": WWanted.ESCORT}
	# Festivals (WFestivals): one town keeps each season's on its first day; about how long its one thing takes
	d.festival_rules = {"season_days": WWeather.SEASON_DAYS, "minutes": {}, "rewards": {}, "safe_at": WFestivals.SAFE_AT,
		"day_minutes": snappedf(DAY_SECONDS / 60.0, 0.1)}
	for fi in WFestivals.FESTS.size():
		var fs: Dictionary = WFestivals.FESTS[fi]
		d.festival_rules.minutes[str(fs.card)] = int(fs.mins)
		d.festival_rules.rewards[str(fs.card)] = str(fs.rewards)
	d.wanted = []
	d.wanted_all = []
	d.wanted_rules.late_fires = WWanted.LATE_FIRES
	d.wanted_rules.ways = WWanted.WAYS + ["ninth"]
	# Ruin happenings (WRuinEvents): the share of a ruin's guard rising that brings one, by danger, and how likely each is
	d.ruin_events = {"chance": WRuinEvents.CHANCE, "weights": WRuinEvents.WEIGHTS, "late_fires": WRuinEvents.LATE_FIRES,
		"far_lands": WRuinEvents.SQUATTER_LANDS.keys()}
	var was_turned := flags.has("turned")
	for st0 in d.settlements:
		var k: String = st0.k
		if WPlaces.SETTLEMENTS[k].has("shore"):
			flags["turned"] = true
		var nt: Dictionary = wanted.notice_for(k, 0)
		if not was_turned:
			flags.erase("turned")
		st0.wanted.posts = not nt.is_empty()
		if not nt.is_empty():
			d.wanted.append({"town": k, "name": nt.name, "form": nt.form, "pos": v2.call(nt.pos), "land": nt.land, "tier": nt.tier, "coin": nt.coin,
				"from_town": snappedf(Vector2(nt.pos.x, nt.pos.z).distance_to(WPlaces.spos(k)), 0.1)})
		# (0.41) Every notice the town will put up, with its way (WWanted.WAYS), so the bot names each one; a home
		# town's drawn again as from LATE_FIRES fires ("late"), when they go by the keeping's rules
		for n in WWanted.CAP + WWanted.KEEP_CAP:
			var nx: Dictionary = wanted.notice_for(k, n, 2)
			if nx.is_empty():
				continue
			var row := {"town": k, "n": n, "name": nx.name, "form": nx.form, "way": str(nx.get("way", "stands")), "pos": v2.call(nx.pos),
				"ring": v2.call(wanted.shown_at(nx)), "tier": nx.tier, "coin": nx.coin, "keeping": bool(nx.get("keeping", false))}
			if not WPlaces.SETTLEMENTS[k].has("shore") and n < WWanted.CAP:
				var nl: Dictionary = wanted.notice_for(k, n, WWanted.LATE_FIRES)
				if not nl.is_empty():
					row.late = {"pos": v2.call(nl.pos), "ring": v2.call(wanted.shown_at(nl)), "tier": nl.tier, "coin": nl.coin, "way": str(nl.get("way", "stands"))}
			d.wanted_all.append(row)
	d.beacons = []
	for i in WPlaces.BEACONS.size():
		var p := gpos(WPlaces.bpos(i))
		d.beacons.append({"i": i, "name": WPlaces.BEACONS[i].name, "pos": v2.call(p), "land": land_at(p)})
	var delve_kinds: Array = FAR_DELVES.values().map(func(x): return x[0])
	d.ruins = []
	for r in ruins:
		var rd := {"id": r.id, "kind": r.kind, "pos": v2.call(r.pos), "land": land_at(r.pos), "far": str(r.get("far", "")),
			"delve": r.kind in delve_kinds or DELVE_KEEPERS.has(r.kind), "story": WPlaces.ruin_story(r.id, r.kind) != "",
			"happen": WRuinEvents.fits(r) and not WPlaces.NAMED_RUINS.has(str(r.id))}
		if str(r.get("far", "")) == "":
			rd.tier = tier_at(r.pos)   # (early9: the camp on the way to a second fire is a plain ruin of danger 2 at most)
			rd.named = WPlaces.NAMED_RUINS.has(r.id)
		if r.has("rare"):
			# A far land's rare place (WRares): its name, and what it asks or who keeps it
			var rr0 := WRares.of(str(r.id))
			rd.rare = true
			rd.name = str(r.name)
			rd.find = str(rr0.find)
			rd.by = "rite" if rr0.has("rite") else "guard"
			rd.home = bool(rr0.get("home", false))   # a home land's (the Round's stations), danger 1 to 3
			if rr0.has("danger"):
				rd.danger = tier_at(r.pos)
		d.ruins.append(rd)
	# The far beasts (WBeast.FAR_FAUNA): which kinds graze each Far Shore, and whether its ground takes them there
	d.fauna = {}
	for land in WBeast.FAR_FAUNA:
		d.fauna[land] = (WBeast.FAR_FAUNA[land] as Array).filter(func(k): return land in WBeast.KINDS[k].lands)
	d.lairs = []
	for l in lairs:
		d.lairs.append({"id": l.id, "land": l.land, "boss": l.boss, "name": l.name, "pos": v2.call(l.pos)})
	d.shrines = []
	for sb in shrine_bowls:
		var bd := WBowls.of(str(sb.land))
		var tp = people[bd.teller].pos if people.has(str(bd.get("teller", ""))) else null
		var hp = people[bd.helper].pos if people.has(str(bd.get("helper", ""))) else null
		d.shrines.append({"land": sb.land, "coal": sb.coal, "name": sb.name, "pos": v2.call(sb.pos), "bowl": sb.bowl,
			"teller": str(bd.get("teller", "")), "teller_at": WPlaces.PEOPLE[bd.teller].at if WPlaces.PEOPLE.has(str(bd.get("teller", ""))) else "",
			"teller_pos": v2.call(tp) if tp != null else [], "helper": str(bd.get("helper", "")), "helper_pos": v2.call(hp) if hp != null else [],
			"tale": str(bd.get("tale", "")), "vigil": WBowls.VIGIL, "warden": str(bd.get("warden_name", "")), "warden_kind": str(bd.get("warden", "")),
			"forms": WBowls.kinds(str(sb.land)), "trial": WBowls.trial(str(sb.land)), "move": str(bd.get("move", "")),
			"goal_pos": v2.call(trials.carry_goal(str(sb.land))[1]) if trials and WBowls.trial(str(sb.land)) == "carry" and not trials.carry_goal(str(sb.land)).is_empty() else [],
			"choice": [str(bd.get("teller", "")), str(bd.get("helper", ""))]})
	d.trials = {"exist": true, "vigil": WBowls.VIGIL, "warden_at": WBowls.WARDEN_AT, "fires": WBowls.FIRES, "coal_once": true,
		"pursuit": {"night": true, "every": WBowls.PURSUE_EVERY, "until": "off the shore"},
		"carry": {"head": WBowls.CARRY_HEAD, "wall": WBowls.WALL_SPEED, "by_day": true}, "chase": {"speed": WBowls.HERD_SPEED, "catch": WBowls.HERD_CATCH_SECS, "most": WBowls.HERD_MAX},
		"breath": {"every": WBowls.BREATH_EVERY, "cost": WBowls.BREATH_COST}}
	# The near isles' own (WIsleFolk): their dwellings, where their tales go (the pier, the wrecks, the fen's channel),
	# the Lamp-Mother on Quietglass, and the late tales (isle folk and the far late-comers) with their steps and
	# whether this world can tell them. fleet_log: "captain" (beat him at the Lamp-Mother) or "chest" (the old drop).
	d.isle_folk = {"hamlets": {}, "places": {}, "tales": {}, "fleet_log": "chest"}
	if isle_folk:
		for k in WIsleFolk.HAMLETS:
			if isle_folk.placed(k):
				d.isle_folk.hamlets[k] = {"name": str(WIsleFolk.HAMLETS[k].name), "isle": str(WIsleFolk.HAMLETS[k].isle), "pos": v2.call(isle_folk.at[k])}
		for id in ["fleet_flagship", "fen_channel", "pier_hrafn", "wreck_kala_0", "wreck_kala_1"]:
			if WPlaces.ruin_at.has(id):
				d.isle_folk.places[id] = v2.call(WPlaces.ruin_at[id])
		if isle_folk.flagship != Vector2.INF and crates.has("fleet_flagship_0"):
			d.isle_folk.fleet_log = "captain"
	for sid in ["croft1", "cove1", "cove2", "stilts1", "corra1", "skald1", "sabri1", "round1", "round2", "round3",
			"star1", "star2", "star3", "keeper_frost", "keeper_sun", "keeper_steppe", "lay1"]:
		if not WQuests.STORIES.has(sid):
			continue
		var sto: Dictionary = WQuests.STORIES[sid]
		d.isle_folk.tales[sid] = {"title": str(sto.title), "giver": str(sto.giver), "at": str(sto.get("at", "")), "after": str(sto.get("after", "")),
			"after_all": sto.get("after_all", []),
			"lane": str(sto.get("lane", "")), "fires": int(sto.get("fires", 0)), "ready": isle_folk != null and WIsleFolk.tale_ready(self, sid),
			"pick": sto.get("pick", {}), "steps": (sto.steps as Array).map(func(s): return {"t": str(s.t), "who": str(s.get("who", "")),
				"ruin": str(s.get("ruin", "")), "crate": str(s.get("crate", "")), "at": str(s.get("at", "")), "beast": str(s.get("beast", "")),
				"n": int(s.get("n", 0)), "item": str(s.get("item", "")), "beacon": int(s.get("beacon", -1)), "opts": (s.get("opts", []) as Array).map(func(o): return str(o.get("who", "")))})}
	# The late road's own (0.39): the Still Star's spot by Lens Camp (WStillStar), and the Mouth's heralds (WHeralds):
	# the fires they walk from, how often they move on, how near they rise, and the places of each one's shore
	if still_star and still_star.placed():
		d.isle_folk.places[WStillStar.SITE] = v2.call(still_star.site)
	d.heralds = {"fires": WHeralds.FIRES, "roam_days": WHeralds.ROAM_DAYS, "near": WHeralds.NEAR, "lip_smothers": WMouth.LAY_SMOTHERS, "walk": {}}
	if heralds:
		d.heralds.south = v2.call(heralds.south_pos())   # where Brynja stands at Gallowmere once she has asked for their names
		for hb in WHeralds.HERALDS:
			if heralds.ready_for(hb):
				d.heralds.walk[hb] = {"land": str(WHeralds.HERALDS[hb].land), "name": str(WHeralds.HERALDS[hb].name), "tale": str(WHeralds.HERALDS[hb].tale),
					"places": heralds._places(str(WHeralds.HERALDS[hb].land)).map(func(q): return v2.call(q))}
	# The first hours (early9): Old Hal's measure (a tale step for each piece shown: [title, pieces]), and the camp on the
	# way to a second fire in hard ground (the fire's least danger, the camp's most, where along the way, how far off it)
	d.early9 = {"smith": [[str(WQuests.STORIES.smith1.title), ["plate 2", "ward"]], [str(WQuests.STORIES.smith2.title), ["plate 3"]]],
		"way": {"title": str(WQuests.STORIES.way2.title), "tier": 3, "camp_tier": 2, "along": [0.2, 0.8], "off": 260.0, "kills": 8}}
	# Hob the Round-Walker (WWayfarer): where he stands as 0 to 3 of his tales are told
	d.wayfarer = {"who": WWayfarer.WHO, "stops": [], "tales": WWayfarer.TALES, "ahead": WWayfarer.AHEAD}
	d.safety = {"decay": WTownRoads.SAFETY_DECAY, "held_decay": WTownRoads.SAFETY_HELD_DECAY, "hold": WTownRoads.BEACON_HOLD, "plea": WTownRoads.SAFETY_PLEA, "held_floor": true, "plea_week": WTownRoads.PLEA_WEEK, "plea_gap": WTownRoads.PLEA_GAP, "plea_out": WTownRoads.PLEA_OUT}
	if wayfarer:
		for i in WWayfarer.STOPS.size():
			d.wayfarer.stops.append(v2.call(gpos(wayfarer.stop_pos(i))))
	# The eighth bowl's heart: the lands whose great one's heart it takes (a Far Shore's only, since 0.36)
	d.heart_lands = SHORE_HEARTS.map(func(h): return str(h).trim_prefix("heart_"))
	# Growth (WSkills): the level cap, the late skills' level, renown's step and the far lands' share of it, and the
	# far rewards' renown
	var needs: Array = []
	for lv in range(1, WSkills.MAX_LEVEL):
		needs.append(WSkills.need(lv))
	d.growth = {"max_level": WSkills.MAX_LEVEL, "late_level": WSkills.LATE_LEVEL, "renown_step": WSkills.RENOWN_STEP, "need": needs,
		"far_renown": WSkills.FAR_RENOWN, "far_welcome": WSkills.FAR_WELCOME, "rewards": {}}
	for r in WSkills.RENOWN_REWARDS:
		if WSkills.RENOWN_REWARDS[r].has("at"):
			d.growth.rewards[r] = {"name": str(WSkills.RENOWN_REWARDS[r].name), "at": int(WSkills.RENOWN_REWARDS[r].at)}
	d.waysides = waysides.map(func(x): return v2.call(x.pos))
	d.isles = []
	for il in terrain.isles:
		d.isles.append({"key": il.key, "c": v2.call(il.c), "r": float(il.get("r", 0.0))})
	d.kraken = v2.call(kraken.spot) if kraken and kraken.spot != Vector3.INF else []
	# The far sea: the Lighthouse chain (two lights on each lane to a far place), the Kelp Forest, and the
	# Drowned Fleet's grey ships (how often they come to a crewed boat far out at night, and how many by name)
	d.lights = {"oil": WLights.OIL, "hold": WLights.HOLD_SECS, "safe": WLights.LANE_SAFE, "kelp_r": WLights.KELP_R,
		"kelp": v2.call(lights.kelp) if lights and lights.kelp != Vector3.INF else [], "houses": [], "lanes": {}}
	if lights:
		for h in lights.houses:
			var hi: int = lights.houses.find(h)
			d.lights.houses.append({"lane": h.lane, "name": h.name, "pos": v2.call(h.pos), "twist": str(lights.twist(hi).get("kind", "")),
				"hold": float(lights.twist(hi).get("hold", WLights.HOLD_SECS)), "cost": lights.cost(hi)})
		for k in lights.lanes:
			d.lights.lanes[k] = [v2.call(lights.lanes[k][0]), v2.call(lights.lanes[k][1])]
	d.fleet = {"ships": WDeep.SHIPS.size(), "chance": WDeep.SAIL_CHANCE, "tick": WDeep.TICK, "far_out": WDeep.FAR_OUT, "from_night": WDeep.FROM_NIGHT}
	# The open sea toward the Bell-Wound (WOpenSea): its rare places, the Grey Ferry and Ronja's tale, the sea events' rules
	d.open_sea = open_sea.dump(v2) if open_sea else {}
	if open_sea and WQuests.STORIES.has("ronja1"):
		var at1: Dictionary = WQuests.STORIES.ronja1
		d.open_sea.tale = {"title": str(at1.title), "giver": str(at1.giver), "ready": open_sea.placed() and open_sea.spots.has("sea4_buoy") and open_sea.spots.has("sea4_chapel"),
			"steps": (at1.steps as Array).map(func(s): return {"t": str(s.t), "who": str(s.get("who", "")), "ruin": str(s.get("ruin", "")), "crate": str(s.get("crate", ""))})}
	d.people = {}
	for who in people:
		d.people[who] = v2.call(people[who].pos)
	d.main = []
	for s in WQuests.MAIN:
		var st := {"t": s.t, "who": str(s.get("who", "")), "at": str(s.get("at", "")), "n": int(s.get("n", 0)), "beacon": int(s.get("beacon", -1)),
			"key": str(s.get("key", "")), "give": s.get("give", []), "text": WPlaces.words(str(s.text)).left(90),
			"item": str(s.get("item", "")), "crate": str(s.get("crate", ""))}
		if s.t == "recover" and crates.has(str(s.get("crate", ""))):
			st.pos = v2.call(crates[s.crate].pos)   # Dren's last order: the Command Dome's order-safe
		if s.has("at"):
			st.pos = v2.call(gpos(WPlaces.spos(s.at)))
		if s.t == "shores":
			# The Far Shores to set foot on, each with its teller's town (Sigrun's word goes there)
			st.lands = WQuests.SHORES.map(func(l): return {"land": l, "teller": str(WBowls.of(l).get("teller", "")),
				"pos": v2.call(gpos(WPlaces.spos(str(WPlaces.PEOPLE[WBowls.of(l).teller].at))))})
			st.sea_look = true   # (0.41) a shore counts once sailed in close under it; a heart in the pack passes the step
		if s.t == "books":
			# The keeps this world has, each with the day-book its chest keeps (n: how many are wanted)
			st.keeps = quests.keeps().map(func(k): return {"id": k.id, "land": k.land, "book": k.book, "crate": str(k.id) + "_0", "pos": v2.call(k.pos), "way": str(k.way)})
			st.hold_n = WQuests.HOLD_N
			st.n = st.keeps.size()
		d.main.append(st)
	# Land and sea, a cell every 32 m: "~" water, else the land's first letters
	const C := 64.0
	const EXT := 6144.0
	var rows: Array = []
	var lands := {}
	var z := -EXT + C * 0.5
	while z < EXT:
		var row := []
		var x := -EXT + C * 0.5
		while x < EXT:
			var ln := land_at(Vector3(x, 0, z))
			if absf(x) > WPlaces.HALF - 30.0 or absf(z) > WPlaces.HALF - 30.0:
				var il: Dictionary = terrain.isle_at(x, z, 1.0)
				ln = "sea" if il.is_empty() else str(il.key)
			if ln == "sea":
				row.append("~")
			else:
				if not lands.has(ln):
					lands[ln] = String.chr(97 + lands.size())
				row.append(lands[ln])
			x += C
		rows.append("".join(row))
		z += C
	d.grid = {"cell": C, "ext": EXT, "rows": rows, "lands": lands}
	# After the page (0.40, WAfter): the keepsake sets, Brynja's lines, the rebuilding, the fires, the epilogue tales
	d.after = afterward.dump(v2) if afterward else {}
	# The named nights (review 3): each night's theme (night_theme_for) by the land the camp is on, nights 1 to 400;
	# "home" stands for every home land, "sea" for any land with no nights of its own
	var nts := {"names": {}, "by_land": {}}
	for k in NIGHT_THEMES:
		nts.names[k] = str(NIGHT_THEMES[k].name)
	for lk in [["home", "ash"], ["frost", "frost"], ["sun", "sun"], ["steppe", "steppe"], ["sea", "sea"]]:
		var row: Array = []
		for n in range(1, 401):
			row.append(night_theme_for(n, str(lk[1])))
		nts.by_land[lk[0]] = row
	d.nights = nts
	var f := FileAccess.open(OS.get_environment("DUMP"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	print("WORLDDUMP settlements=%d beacons=%d ruins=%d lairs=%d shrines=%d isles=%d rows=%d lands=%d houses=%d fleet=%d hamlets=%d isle_places=%d fleet_log=%s" % [d.settlements.size(), d.beacons.size(), d.ruins.size(), d.lairs.size(), d.shrines.size(), d.isles.size(), rows.size(), lands.size(), d.lights.houses.size(), d.fleet.ships,
		d.isle_folk.hamlets.size(), d.isle_folk.places.size(), d.isle_folk.fleet_log])
	get_tree().quit()


## How far one is ever from something worth walking to (the gameplay bible's rule 4: something every
## 200 to 300 m): land is sampled every 50 m, and each sample's nearest town, beacon, ruin, lair, shrine
## bowl or isle trace is measured. Prints, per land, the share of land more than 150 m from anything
## (a gap wider than 300 m), the widest gap, and the worst spots.
## Testing aid: walks the beacon road as a player would (start, the first town, then each next dark
## beacon in turn) and measures each leg: its length, the minutes on foot, and the longest stretch with
## nothing worth noticing within sight of the way (bible: never 10 minutes without something new).
func debug_roadwalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var spots: Array = []
	for k in WPlaces.SETTLEMENTS:
		spots.append(WPlaces.spos(k))
	spots.append_array(WPlaces.beacon_points())
	for ru in ruins:
		spots.append(Vector2(ru.pos.x, ru.pos.z))
	for l in lairs:
		spots.append(Vector2(l.pos.x, l.pos.z))
	for sb in shrine_bowls:
		spots.append(Vector2(sb.pos.x, sb.pos.z))
	for wd in waysides:
		spots.append(Vector2(wd.pos.x, wd.pos.z))
	if life:
		for t in life.traces:
			spots.append(Vector2(t[1].x, t[1].z))
	const SIGHT := 80.0
	var walk: float = player.walk_speed
	var run: float = player.run_speed
	var at := WPlaces.start
	var stops: Array = [["start", at]]
	var town := ""
	var td := INF
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.spos(k).distance_to(at) < td:
			td = WPlaces.spos(k).distance_to(at)
			town = k
	stops.append([town, WPlaces.spos(town)])
	var was_lit: Array = lit.duplicate()
	lit = []
	var from := gpos(WPlaces.spos(town))
	for n in 9:
		var nb := next_dark_beacon(from)
		if nb < 0:
			break
		stops.append(["beacon%d" % nb, WPlaces.bpos(nb)])
		lit.append(nb)
		from = gpos(WPlaces.bpos(nb))
	lit = was_lit
	var total := 0.0
	var worst := 0.0
	for i in range(1, stops.size()):
		var a: Vector2 = stops[i - 1][1]
		var b: Vector2 = stops[i][1]
		var len := a.distance_to(b)
		total += len
		var blank := 0.0
		var longest := 0.0
		var step := 10.0
		var d := 0.0
		while d <= len:
			var q := a.lerp(b, d / maxf(len, 1.0))
			var seen := false
			for s2 in spots:
				if q.distance_to(s2) < SIGHT and s2.distance_to(a) > 30.0:
					seen = true
					break
			blank = 0.0 if seen else blank + step
			longest = maxf(longest, blank)
			d += step
		worst = maxf(worst, longest)
		print("ROADLEG %s -> %s length=%dm walk=%.1fmin run=%.1fmin longest_blank=%dm (%.1f min run)" % [stops[i - 1][0], stops[i][0], int(len), len / walk / 60.0, len / run / 60.0, int(longest), longest / run / 60.0])
	print("ROADWALK legs=%d total=%dm walk=%.0fmin run=%.0fmin worst_blank=%dm (%.1f min run) under10=%s" % [stops.size() - 1, int(total), total / walk / 60.0, total / run / 60.0, int(worst), worst / run / 60.0, worst / run / 60.0 < 10.0])
	get_tree().quit()


func debug_farstock() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var per := {}
	var add := func(kind: String, p: Vector2):
		if maxf(absf(p.x), absf(p.y)) <= 1950.0:
			return
		var land := land_at(Vector3(p.x, 0, p.y))
		if not per.has(land):
			per[land] = {}
		per[land][kind] = int(per[land].get(kind, 0)) + 1
	for k in WPlaces.SETTLEMENTS:
		add.call("town", WPlaces.spos(k))
	for ru in ruins:
		add.call("ruin:" + str(ru.get("kind", "?")), Vector2(ru.pos.x, ru.pos.z))
	for l in lairs:
		add.call("lair", Vector2(l.pos.x, l.pos.z))
	for sb in shrine_bowls:
		add.call("shrinebowl", Vector2(sb.pos.x, sb.pos.z))
	for wd in waysides:
		add.call("wayside", Vector2(wd.pos.x, wd.pos.z))
	if life:
		for t in life.traces:
			add.call("trace", Vector2(t[1].x, t[1].z))
	for nd in nodes:
		add.call("node:" + str(nd.kind), Vector2(nd.pos.x, nd.pos.z))
	for il in terrain.isles:
		var c: Vector2 = il.c
		if maxf(absf(c.x), absf(c.y)) > 1950.0:
			print("FARISLE key=%s r=%d at=%s land=%s" % [il.key, int(il.r), c, land_at(Vector3(c.x, 0, c.y))])
	for land in per:
		print("FARSTOCK %s %s" % [land, per[land]])
	get_tree().quit()


func debug_frostmark() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var kinds := {}
	var barrow = null
	var spring = null
	for r in ruins:
		if str(r.get("far", "")) == "frost" and not r.has("rare"):
			kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
			if r.kind == "barrow" and barrow == null:
				barrow = r
			if r.kind == "hotspring" and spring == null:
				spring = r
	var own: bool = not kinds.has("wreck") and not kinds.has("tower") and kinds.get("barrow", 0) == 3 and kinds.size() == 5
	var stories: bool = ["barrow", "hotspring", "longhouse", "raventree", "vent"].all(func(k): return WPlaces.ruin_story("fs_frost_x", k) != "")
	var chest: bool = barrow != null and crates.has(str(barrow.id) + "_0") and bool(crates[str(barrow.id) + "_0"].sealed) == false
	var chest_in := false
	if barrow != null:
		var cp: Vector3 = crates[str(barrow.id) + "_0"].pos
		var want: Vector3 = barrow.pos + Vector3(0, 0, -11.2).rotated(Vector3.UP, float(barrow.yaw))
		chest_in = Vector2(cp.x - want.x, cp.z - want.z).length() < 0.5
	var warm: bool = spring != null and in_hot_spring(spring.pos) and not in_hot_spring(spring.pos + Vector3(6, 0, 0))
	# Standing in the water mends quicker than the open
	dev.god = false
	player.place(spring.pos + Vector3(0, 0.5, 0), 0.0)
	await get_tree().create_timer(1.0).timeout
	player.health = player.max_health * 0.5
	_regen_wait = 0.0
	var h0: float = player.health
	await get_tree().create_timer(2.0).timeout
	var mended: float = player.health - h0
	var fast := mended > 4.0
	# The dead rise inside a barrow, not about the mound
	var outside: Vector3 = barrow.pos + Vector3(0, 0, 30).rotated(Vector3.UP, float(barrow.yaw))
	outside.y = terrain.height_at(outside.x, outside.z) + 1.0
	player.place(outside, 0.0)
	await get_tree().create_timer(0.5).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	barrow.guard_day = 0
	_day_t = 0.0
	for k in 20:
		await get_tree().create_timer(1.0).timeout
		if int(barrow.guard_day) == day:
			break
	await get_tree().create_timer(1.0).timeout
	var inside := 0
	var dead := 0
	for e in enemies:
		if is_instance_valid(e) and e.global_position.distance_to(barrow.pos) < 20.0:
			dead += 1
			var lp: Vector3 = (e.global_position - barrow.pos).rotated(Vector3.UP, -float(barrow.yaw))
			if absf(lp.x) < 3.4 and lp.z < 0.0 and lp.z > -13.6:
				inside += 1
	# Rimefold: a second place on the shore, on dry level ground, safe, with its smith and its keeper
	var rp := gpos(WPlaces.spos("rimefold"))
	var dry: bool = rp.y > WIsles.SEA_Y + 2.0 and land_at(rp) == "frost"
	var level := true
	for a in 8:
		var q := rp + Vector3(cos(TAU * a / 8.0), 0, sin(TAU * a / 8.0)) * 20.0
		if absf(terrain.height_at(q.x, q.z) - rp.y) > 1.2:
			level = false
	var apart: bool = WPlaces.spos("rimefold").distance_to(WPlaces.spos("hearthholm")) > 400.0
	var folk_there: bool = people.has("eydis") and people.has("orm") and (people.eydis.pos as Vector3).distance_to(rp) < 25.0 and (people.orm.pos as Vector3).distance_to(rp) < 25.0
	var town_safe: bool = safe_at(rp) and settlement_at(rp) == "rimefold"
	var no_ruin_in := not ruins.any(func(ru): return ru.has("far") and Vector2(ru.pos.x, ru.pos.z).distance_to(WPlaces.spos("rimefold")) < 90.0)
	# The vents wake: the Frostmark's own event, its wights, its plumes, and never elsewhere
	var woke := false
	var wights := 0
	var plumes := 0
	for tries in 20:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(spring.pos)
		for id in events.active:
			var ev: Dictionary = events.active[id]
			if ev.kind == "geysers":
				woke = true
				wights = ev.foes.size()
				for c in (ev.node as Node3D).get_children():
					if c is CPUParticles3D:
						plumes += 1
		if woke:
			break
	var only_frost := true
	for tries in 12:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(gpos(WPlaces.spos("cinderwick")))
		for id in events.active:
			if events.active[id].kind == "geysers":
				only_frost = false
	print("VENTS woke=%s wights=%d plumes=%d only_frost=%s" % [woke, wights, plumes, only_frost])
	print("RIMEFOLD dry=%s level=%s apart=%s folk=%s safe=%s clear=%s" % [dry, level, apart, folk_there, town_safe, no_ruin_in])
	print("FROSTMARK own=%s stories=%s chest=%s chest_in=%s warm=%s fast=%s dead=%d inside=%d rimefold=%s vents=%s kinds=%s mended=%.1f" % [own, stories, chest, chest_in, warm, fast, dead, inside, dry and level and apart and folk_there and town_safe and no_ruin_in, woke and wights > 0 and plumes >= 6 and only_frost, kinds, mended])
	get_tree().quit()


## Testing aid: the two far isles' own places, delves, camps and events (0.31).
func debug_farisles() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	var out := []
	for isle in [["quiet", "archive", 2, "lenscamp", ["wenna", "teodor"], "lightsout", ["sign", "lenswork", "sleepers"]],
			["domes", "bunker", 2, "hatchpost", ["brann", "mira"], "hatches", ["opendome", "trench"]]]:
		var key: String = isle[0]
		var dk: String = isle[1]
		var kinds := {}
		var delve = null
		for r in ruins:
			if str(r.get("far", "")) == key and not r.has("rare"):
				kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
				if r.kind == dk and delve == null:
					delve = r
		var own: bool = not kinds.has("wreck") and not kinds.has("tower") and not kinds.has("camp") and int(kinds.get(dk, 0)) == int(isle[2])
		var stories: bool = ([dk] + isle[6]).all(func(k): return WPlaces.ruin_story("fs_%s_x" % key, k) != "")
		var chest := false
		var chest_in := false
		var inside := 0
		var keepers := 0
		if delve != null:
			chest = crates.has(str(delve.id) + "_0")
			if chest:
				var cp: Vector3 = crates[str(delve.id) + "_0"].pos
				var want: Vector3 = delve.pos + Vector3(0, 0, -11.2).rotated(Vector3.UP, float(delve.yaw))
				chest_in = Vector2(cp.x - want.x, cp.z - want.z).length() < 0.5
			var outside: Vector3 = delve.pos + Vector3(0, 0, 30).rotated(Vector3.UP, float(delve.yaw))
			outside.y = terrain.height_at(outside.x, outside.z) + 1.0
			player.place(outside, 0.0)
			await get_tree().create_timer(0.5).timeout
			for e in enemies:
				if is_instance_valid(e):
					e.queue_free()
			delve.guard_day = 0
			_day_t = 0.0
			for k in 20:
				await get_tree().create_timer(1.0).timeout
				if int(delve.guard_day) == day:
					break
			await get_tree().create_timer(1.0).timeout
			for e in enemies:
				if is_instance_valid(e) and e.global_position.distance_to(delve.pos) < 20.0:
					keepers += 1
					var lp: Vector3 = (e.global_position - delve.pos).rotated(Vector3.UP, -float(delve.yaw))
					if absf(lp.x) < 3.4 and lp.z < 0.0 and lp.z > -13.6:
						inside += 1
			for e in enemies:
				if is_instance_valid(e):
					e.queue_free()
		# The camp: on the isle, dry, level, safe, its two folk at home, no ruin in it
		var ck: String = isle[3]
		var cp2 := gpos(WPlaces.spos(ck))
		var il := terrain.isle_at(cp2.x, cp2.z, 1.2)
		var dry: bool = cp2.y > WIsles.SEA_Y + 2.0 and str(il.get("key", "")) == key
		var level := true
		for a in 8:
			var q := cp2 + Vector3(cos(TAU * a / 8.0), 0, sin(TAU * a / 8.0)) * 18.0
			if absf(terrain.height_at(q.x, q.z) - cp2.y) > 1.2:
				level = false
		var folk: bool = (isle[4] as Array).all(func(pk): return people.has(pk) and (people[pk].pos as Vector3).distance_to(cp2) < 22.0)
		var safe: bool = safe_at(cp2) and settlement_at(cp2) == ck
		var clear := not ruins.any(func(ru): return ru.has("far") and Vector2(ru.pos.x, ru.pos.z).distance_to(WPlaces.spos(ck)) < 90.0)
		var apart: bool = WPlaces.spos(ck).distance_to(terrain.isle_heart(il)) > 150.0 and WPlaces.spos(ck).distance_to(WIsles.lair_spot(il)) > 200.0
		# Its own event: on the isle, with its foes, and never elsewhere
		var ek: String = isle[5]
		var came := false
		var foes := 0
		var start: Vector3 = delve.pos if delve != null else cp2
		for tries in 24:
			for id in events.active.keys():
				shared("_w_event_end", [id, false, -1])
			events._start_one(start)
			for id in events.active:
				var ev: Dictionary = events.active[id]
				if ev.kind == ek:
					came = true
					foes = ev.foes.size()
			if came:
				break
		var only := true
		for tries in 12:
			for id in events.active.keys():
				shared("_w_event_end", [id, false, -1])
			events._start_one(gpos(WPlaces.spos("cinderwick")))
			for id in events.active:
				if events.active[id].kind == ek:
					only = false
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		print("FARISLE %s kinds=%s chest=%s chest_in=%s keepers=%d inside=%d dry=%s level=%s folk=%s safe=%s clear=%s apart=%s event=%s foes=%d only=%s" % [key, kinds, chest, chest_in, keepers, inside, dry, level, folk, safe, clear, apart, came, foes, only])
		out.append("%s own=%s stories=%s delve=%s camp=%s event=%s" % [key, own, stories, chest and chest_in and inside > 0, dry and level and folk and safe and clear and apart, came and foes > 0 and only])
	print("FARISLES " + " ".join(out))
	# The waste and the far reaches keep their own six kinds: the far lands' kinds stand only on their isles (the
	# Round's stations, the home lands' rare places, are their own)
	var waste_ok := ruins.all(func(r): return str(r.get("far", "")) != "" or WPlaces.NAMED_RUINS.has(r.id) or r.kind in OLD_RUIN_KINDS or r.kind == "keep" or r.has("rare"))
	print("FARISLES waste_kinds=%s" % waste_ok)


func debug_steppe() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var kinds := {}
	var kurgan = null
	var ring = null
	var ford_ok := true
	for r in ruins:
		if str(r.get("far", "")) == "steppe" and not r.has("rare"):
			kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
			if r.kind == "kurgan" and kurgan == null:
				kurgan = r
			if r.kind == "singring" and ring == null:
				ring = r
			if r.kind == "ford":
				# A ford stands on its dry bank, with the water near
				var near_water := false
				for rad in [4.0, 8.0, 12.0, 16.0]:
					for a in 24:
						var o: Vector3 = r.pos + Vector3(cos(TAU * a / 24.0), 0, sin(TAU * a / 24.0)) * rad
						if terrain.is_water(o.x, o.z, 0.0):
							near_water = true
				print("FORD at=%s y=%.2f near_water=%s" % [r.pos, r.pos.y - WIsles.SEA_Y, near_water])
				if r.pos.y < WIsles.SEA_Y + 0.6 or not near_water:
					ford_ok = false
	var own: bool = not kinds.has("wreck") and not kinds.has("tower") and not kinds.has("camp") and kinds.get("kurgan", 0) == 3 \
		and kinds.has("singring") and kinds.has("lonetree") and kinds.has("bellpost")
	var stories: bool = ["kurgan", "singring", "lonetree", "ford", "bellpost"].all(func(k): return WPlaces.ruin_story("fs_steppe_x", k) != "")
	var chest: bool = kurgan != null and crates.has(str(kurgan.id) + "_0") and bool(crates[str(kurgan.id) + "_0"].sealed) == false
	var chest_in := false
	if kurgan != null:
		var cp: Vector3 = crates[str(kurgan.id) + "_0"].pos
		var want: Vector3 = kurgan.pos + Vector3(0, 0, -10.6).rotated(Vector3.UP, float(kurgan.yaw))
		chest_in = Vector2(cp.x - want.x, cp.z - want.z).length() < 0.5
	# Inside a ring at night the breath comes back fast; by day, and outside it, no quicker than anywhere
	var hums := ring != null and in_stone_ring(ring.pos) and not in_stone_ring(ring.pos + Vector3(9, 0, 0))
	dev.god = false
	player.place(ring.pos + Vector3(0.5, 0.5, -1.5), 0.0)
	clock = 23.0
	night = true
	await get_tree().create_timer(1.0).timeout
	player.stamina = 10.0
	await get_tree().create_timer(0.6).timeout
	var night_gain: float = player.stamina - 10.0
	var humming := false
	for sr in sing_rings:
		if (sr[1] as AudioStreamPlayer3D).playing:
			humming = true
	clock = 11.0
	night = false
	await get_tree().create_timer(0.5).timeout
	player.stamina = 10.0
	await get_tree().create_timer(0.6).timeout
	var day_gain: float = player.stamina - 10.0
	var breath := night_gain > day_gain + 10.0
	# The mound's guard rise inside it, not about the mound
	var outside: Vector3 = kurgan.pos + Vector3(0, 0, 30).rotated(Vector3.UP, float(kurgan.yaw))
	outside.y = terrain.height_at(outside.x, outside.z) + 1.0
	player.place(outside, 0.0)
	await get_tree().create_timer(0.5).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	kurgan.guard_day = 0
	_day_t = 0.0
	for k in 20:
		await get_tree().create_timer(1.0).timeout
		if int(kurgan.guard_day) == day:
			break
	await get_tree().create_timer(1.0).timeout
	var inside := 0
	var guard := 0
	for e in enemies:
		if is_instance_valid(e) and e.global_position.distance_to(kurgan.pos) < 22.0:
			guard += 1
			var lp: Vector3 = (e.global_position - kurgan.pos).rotated(Vector3.UP, -float(kurgan.yaw))
			if absf(lp.x) < 3.5 and lp.z < 2.6 and lp.z > -12.5:
				inside += 1
	# Hornring: a second place on the steppe, on dry level ground, safe, with its herd-mother and bell-keeper
	var hp := gpos(WPlaces.spos("hornring"))
	var dry: bool = hp.y > WIsles.SEA_Y + 2.0 and land_at(hp) == "steppe"
	var level := true
	for a in 12:
		for rad in [12.0, 20.0, 30.0]:
			var q: Vector3 = hp + Vector3(cos(TAU * a / 12.0), 0, sin(TAU * a / 12.0)) * rad
			if rad < 25.0 and absf(terrain.height_at(q.x, q.z) - hp.y) > 1.2:
				level = false
			if terrain.is_water(q.x, q.z, -0.5):
				dry = false   # no river runs through the camp
	var apart: bool = WPlaces.spos("hornring").distance_to(WPlaces.spos("stillwater")) > 400.0
	var folk_there: bool = people.has("yeva") and people.has("doran") and (people.yeva.pos as Vector3).distance_to(hp) < 25.0 and (people.doran.pos as Vector3).distance_to(hp) < 25.0
	var town_safe: bool = safe_at(hp) and settlement_at(hp) == "hornring"
	var no_ruin_in := not ruins.any(func(ru): return ru.has("far") and Vector2(ru.pos.x, ru.pos.z).distance_to(WPlaces.spos("hornring")) < 90.0)
	# The ghost herd: the Pale Steppe's own event, its ghosts and stalkers, and never elsewhere
	var crossed := false
	var ghosts := 0
	var runners := 0
	for tries in 20:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(ring.pos)
		for id in events.active:
			var ev: Dictionary = events.active[id]
			if ev.kind == "herd":
				crossed = true
				for f in ev.foes:
					if is_instance_valid(f):
						if str(f.variant) == "herd_ghost":
							ghosts += 1
						else:
							runners += 1
		if crossed:
			break
	var only_steppe := true
	for tries in 12:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(gpos(WPlaces.spos("cinderwick")))
		for id in events.active:
			if events.active[id].kind == "herd":
				only_steppe = false
	print("HERD crossed=%s ghosts=%d runners=%d only_steppe=%s pays=%s" % [crossed, ghosts, runners, only_steppe, WEvents.GIVES.herd[0][0]])
	print("HORNRING dry=%s level=%s apart=%s folk=%s safe=%s clear=%s at=%s" % [dry, level, apart, folk_there, town_safe, no_ruin_in, hp])
	print("STEPPE own=%s stories=%s chest=%s chest_in=%s hums=%s humming=%s breath=%s fords=%s guard=%d inside=%d hornring=%s herd=%s kinds=%s gain=%.1f/%.1f" % [own, stories, chest, chest_in, hums, humming, breath, ford_ok, guard, inside, dry and level and apart and folk_there and town_safe and no_ruin_in, crossed and ghosts > 0 and runners > 0 and only_steppe, kinds, night_gain, day_gain])
	get_tree().quit()


## Testing aid: a look at each of the Pale Steppe's own places, inside a kurgan, and Hornring. Renders only.
func debug_steppeshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	var shots: Array = []   # [kind, local eye, local look]
	shots.append(["kurgan", Vector3(7, 3, 20), Vector3(0, 2.0, -5)])
	shots.append(["kurgan_in", Vector3(0.4, 1.6, 0.8), Vector3(0, 0.8, -10)])
	shots.append(["singring", Vector3(10, 3, 10), Vector3(0, 1.2, 0)])
	shots.append(["lonetree", Vector3(9, 2.5, 9), Vector3(0, 3.5, 0)])
	shots.append(["ford", Vector3(6, 3.5, 7), Vector3(0, 0.0, -6)])
	shots.append(["bellpost", Vector3(5, 2.5, 5), Vector3(0, 3.0, 0)])
	shots.append(["hornring", Vector3(0, 14, 34), Vector3(0, 0, 0)])
	var only := OS.get_environment("STEPPE_ONLY").split(",", false)
	for sh in shots:
		if not only.is_empty() and not str(sh[0]) in only:
			continue
		var kind: String = str(sh[0]).trim_suffix("_in")
		var at := Vector3.ZERO
		var yaw := 0.0
		if kind == "hornring":
			at = gpos(WPlaces.spos("hornring"))
		else:
			var r = null
			for x in ruins:
				if x.kind == kind and str(x.get("far", "")) == "steppe":
					r = x
					break
			if r == null:
				continue
			at = r.pos
			yaw = float(r.get("yaw", 0.0))
		var eye: Vector3 = at + (sh[1] as Vector3).rotated(Vector3.UP, yaw)
		var look: Vector3 = at + (sh[2] as Vector3).rotated(Vector3.UP, yaw)
		var gy: float = terrain.height_at(eye.x, eye.z)
		if not str(sh[0]).ends_with("_in"):
			eye.y = maxf(eye.y, gy + (sh[1] as Vector3).y)
		else:
			eye.y = gy + 0.1
		look.y = terrain.height_at(look.x, look.z) + (sh[2] as Vector3).y
		var to: Vector3 = look - eye
		player.place(eye - Vector3(0, 1.6, 0), atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/steppe_%s.png" % sh[0])
	get_tree().quit()


func debug_density() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var spots: Array = []
	for k in WPlaces.SETTLEMENTS:
		spots.append(WPlaces.spos(k))
	spots.append_array(WPlaces.beacon_points())
	for ru in ruins:
		spots.append(Vector2(ru.pos.x, ru.pos.z))
	for l in lairs:
		spots.append(Vector2(l.pos.x, l.pos.z))
	for sb in shrine_bowls:
		spots.append(Vector2(sb.pos.x, sb.pos.z))
	for wd in waysides:
		spots.append(Vector2(wd.pos.x, wd.pos.z))
	if life:
		for t in life.traces:
			spots.append(Vector2(t[1].x, t[1].z))
	var per := {}   # land -> [samples, far, worst, worst spot]
	var bad: Array = []
	var pts: Array = []
	var x := -2000.0
	while x <= 2000.0:
		var z := -2000.0
		while z <= 2000.0:
			pts.append(Vector2(x, z))
			z += 50.0
		x += 50.0
	for il in terrain.isles:
		var c: Vector2 = il.c
		var rr: float = il.r
		var gx := c.x - rr
		while gx <= c.x + rr:
			var gz := c.y - rr
			while gz <= c.y + rr:
				var q := Vector2(gx, gz)
				if q.distance_to(c) < rr and maxf(absf(q.x), absf(q.y)) > 2000.0:
					pts.append(q)
				gz += 50.0
			gx += 50.0
	for q in pts:
		if terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 1.0:
			continue
		var land := land_at(Vector3(q.x, 0, q.y))
		var near := INF
		for s in spots:
			near = minf(near, q.distance_to(s))
		if not per.has(land):
			per[land] = [0, 0, 0.0, Vector2.ZERO]
		per[land][0] += 1
		if near > 150.0:
			per[land][1] += 1
			bad.append([near, q, land])
		if near > per[land][2]:
			per[land][2] = near
			per[land][3] = q
	for land in per:
		var p: Array = per[land]
		print("DENSITY land=%s samples=%d far=%d%% widest=%dm at=%s" % [land, p[0], int(100.0 * p[1] / maxf(p[0], 1)), int(p[2]) * 2, p[3]])
	bad.sort_custom(func(a, b): return a[0] > b[0])
	var all := 0
	var far := 0
	for land in per:
		all += per[land][0]
		far += per[land][1]
	print("DENSITY all samples=%d far=%d%% spots=%d" % [all, int(100.0 * far / maxf(all, 1)), spots.size()])
	var rings := {"in": [0, 0], "mid": [0, 0], "out": [0, 0], "edge": [0, 0]}
	for q in pts:
		if terrain.height_at(q.x, q.y) < WIsles.SEA_Y + 1.0 or maxf(absf(q.x), absf(q.y)) > 2000.0:
			continue
		var m := maxf(absf(q.x), absf(q.y))
		var rk := "in" if m < 880.0 else ("mid" if m < 1010.0 else ("out" if m < 1860.0 else "edge"))
		var near := INF
		for s in spots:
			near = minf(near, q.distance_to(s))
		rings[rk][0] += 1
		if near > 150.0:
			rings[rk][1] += 1
	var far_n := ruins.filter(func(o): return not o.has("isle") and not o.has("far") and maxf(absf(o.pos.x), absf(o.pos.z)) > 1010.0).size()
	print("DENSITY rings %s far_ruins=%d waysides=%d" % [rings, far_n, waysides.size()])
	get_tree().quit()


## Pictures of one wayside of each kind (SHOT_DIR), to look over by eye.
func debug_waysideshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	for kind in WAYSIDE_KINDS:
		var wd: Dictionary = {}
		for x in waysides:
			if x.kind == kind and maxf(absf(x.pos.x), absf(x.pos.z)) < 1500.0:
				wd = x
				break
		if wd.is_empty():
			continue
		var at: Vector3 = wd.pos + Vector3(5, 0, 4)
		at.y = terrain.height_at(at.x, at.z) + 0.5
		var to: Vector3 = wd.pos - at
		player.place(at, atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = -0.15
		await get_tree().create_timer(4.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/wayside_%s.png" % kind)
	get_tree().quit()


## Testing aid: a picture of each of the Order's keeps, from just outside its gate (to $SHOT_DIR).
func debug_keepshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	for k in quests.keeps():
		var r: Dictionary = ruins.filter(func(x): return x.id == k.id)[0]
		var at: Vector3 = r.pos + Vector3(0, 0, 17.0).rotated(Vector3.UP, float(r.get("yaw", 0.0)) + 0.5)
		at.y = terrain.height_at(at.x, at.z) + 2.5
		var to: Vector3 = r.pos - at
		player.place(at, atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = -0.25
		await get_tree().create_timer(4.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/keep_%s.png" % k.land)
	get_tree().quit()


func debug_sunward() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var kinds := {}
	var cis = null
	var look = null
	for r in ruins:
		if str(r.get("far", "")) == "sun" and not r.has("rare"):
			kinds[r.kind] = int(kinds.get(r.kind, 0)) + 1
			if r.kind == "cistern" and cis == null:
				cis = r
			if r.kind == "lookout" and look == null:
				look = r
	var own: bool = not kinds.has("wreck") and not kinds.has("tower") and not kinds.has("stones") and kinds.get("cistern", 0) == 3 and kinds.size() == 5
	var stories: bool = ["cistern", "lookout", "sundial", "bonearch", "drywell"].all(func(k): return WPlaces.ruin_story("fs_sun_x", k) != "")
	var chest: bool = cis != null and crates.has(str(cis.id) + "_0") and bool(crates[str(cis.id) + "_0"].sealed) == false
	var chest_in := false
	if cis != null:
		var cp: Vector3 = crates[str(cis.id) + "_0"].pos
		var want: Vector3 = cis.pos + Vector3(0, 0, -5.9).rotated(Vector3.UP, float(cis.yaw))
		# In the store at the back, on its floor (or the sand drifted into it), under its roof: on a slope the sand
		# there can stand a metre or more above the middle of the tank, so the roof is the bound, not the middle
		chest_in = Vector2(cp.x - want.x, cp.z - want.z).length() < 0.5 and cp.y < float(cis.get("top_y", cis.pos.y + 1.0)) - 1.2
	# The lookout's cache is up on top, well above the sand
	var up := false
	if look != null and crates.has(str(look.id) + "_0"):
		var lp: Vector3 = crates[str(look.id) + "_0"].pos
		up = lp.y > terrain.height_at(lp.x, lp.z) + 4.0
	# Foes rise inside a dry cistern, not about it
	dev.god = true
	var outside: Vector3 = cis.pos + Vector3(0, 0, 32).rotated(Vector3.UP, float(cis.yaw))
	outside.y = terrain.height_at(outside.x, outside.z) + 1.0
	player.place(outside, 0.0)
	await get_tree().create_timer(0.5).timeout
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	cis.guard_day = 0
	_day_t = 0.0
	for k in 20:
		await get_tree().create_timer(1.0).timeout
		if int(cis.guard_day) == day:
			break
	await get_tree().create_timer(1.0).timeout
	var foes := 0
	var inside := 0
	for e in enemies:
		if is_instance_valid(e) and e.global_position.distance_to(cis.pos) < 20.0:
			foes += 1
			var lp: Vector3 = (e.global_position - cis.pos).rotated(Vector3.UP, -float(cis.yaw))
			if absf(lp.x) < 4.6 and lp.z < 5.1 and lp.z > -7.1:
				inside += 1
	# Shadewell: a second place on the shore, on dry level ground, safe, with its trader and its keeper
	var sp := gpos(WPlaces.spos("shadewell"))
	var dry: bool = sp.y > WIsles.SEA_Y + 2.0 and land_at(sp) == "sun"
	var level := true
	for a in 8:
		var q := sp + Vector3(cos(TAU * a / 8.0), 0, sin(TAU * a / 8.0)) * 20.0
		if absf(terrain.height_at(q.x, q.z) - sp.y) > 1.2:
			level = false
	var apart: bool = WPlaces.spos("shadewell").distance_to(WPlaces.spos("hanging")) > 400.0
	var folk_there: bool = people.has("marah") and people.has("ennis") and (people.marah.pos as Vector3).distance_to(sp) < 25.0 and (people.ennis.pos as Vector3).distance_to(sp) < 25.0
	var town_safe: bool = safe_at(sp) and settlement_at(sp) == "shadewell"
	var no_ruin_in := not ruins.any(func(ru): return ru.has("far") and Vector2(ru.pos.x, ru.pos.z).distance_to(WPlaces.spos("shadewell")) < 90.0)
	# The dust wall: the Reach's own event, its foes, its red cloud, and never elsewhere
	var came := false
	var foes_out := 0
	var cloud := false
	for tries in 20:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(cis.pos)
		for id in events.active:
			var ev: Dictionary = events.active[id]
			if ev.kind == "dustwall":
				came = true
				foes_out = ev.foes.size()
				cloud = (ev.node as Node3D).get_node_or_null("DustWall") is CPUParticles3D
		if came:
			break
	var only_sun := true
	for tries in 12:
		for id in events.active.keys():
			shared("_w_event_end", [id, false, -1])
		events._start_one(gpos(WPlaces.spos("cinderwick")))
		for id in events.active:
			if events.active[id].kind == "dustwall":
				only_sun = false
	print("DUSTWALL came=%s foes=%d cloud=%s only_sun=%s" % [came, foes_out, cloud, only_sun])
	print("SHADEWELL dry=%s level=%s apart=%s folk=%s safe=%s clear=%s" % [dry, level, apart, folk_there, town_safe, no_ruin_in])
	print("SUNWARD own=%s stories=%s chest=%s chest_in=%s up=%s foes=%d inside=%d shadewell=%s dustwall=%s kinds=%s" % [own, stories, chest, chest_in, up, foes, inside, dry and level and apart and folk_there and town_safe and no_ruin_in, came and foes_out > 0 and cloud and only_sun, kinds])
	get_tree().quit()


## Testing aid: a look at each of the Sunward Reach's own places, inside a cistern, Shadewell and the dust wall.
## Renders only. SUN_ONLY picks some by name.
func debug_sunshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 10.5
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	var shots: Array = []   # [kind, local eye, local look]
	shots.append(["cistern", Vector3(-9, 6, 18), Vector3(0, 1.5, -2)])
	shots.append(["cistern_in", Vector3(3.5, 3.2, 4.0), Vector3(0, 0.6, -5.5)])
	shots.append(["lookout", Vector3(-12, 4, 20), Vector3(0, 3.0, 0)])
	shots.append(["sundial", Vector3(9, 5, 10), Vector3(0, 0.5, 0)])
	shots.append(["bonearch", Vector3(6, 3, 18), Vector3(0, 3.0, 0)])
	shots.append(["drywell", Vector3(6, 3, 7), Vector3(0, 0.8, 0)])
	shots.append(["shadewell", Vector3(18, 7, 30), Vector3(0, 1.5, 0)])
	shots.append(["dustwall", Vector3(14, 5, 22), Vector3(0, 1.5, 0)])
	var only := OS.get_environment("SUN_ONLY").split(",", false)
	for sh in shots:
		if not only.is_empty() and not str(sh[0]) in only:
			continue
		var kind: String = str(sh[0]).trim_suffix("_in")
		var at: Vector3
		var yaw := 0.0
		if kind == "shadewell":
			at = gpos(WPlaces.spos("shadewell"))
		elif kind == "dustwall":
			var cis = ruins.filter(func(x): return x.kind == "cistern")[0]
			for tries in 20:
				for id in events.active.keys():
					shared("_w_event_end", [id, false, -1])
				events._start_one(cis.pos)
				var found := false
				for id in events.active:
					if events.active[id].kind == "dustwall":
						at = events.active[id].pos
						found = true
						for f in events.active[id].foes:
							if is_instance_valid(f):
								f.set_physics_process(false)
				if found:
					break
		else:
			var r = null
			for x in ruins:
				if x.kind == kind and str(x.get("far", "")) == "sun":
					r = x
					break
			if r == null:
				continue
			at = r.pos
			yaw = float(r.get("yaw", 0.0))
		var eye: Vector3 = at + (sh[1] as Vector3).rotated(Vector3.UP, yaw)
		var look: Vector3 = at + (sh[2] as Vector3).rotated(Vector3.UP, yaw)
		if str(sh[0]).ends_with("_in"):
			eye.y = at.y + (sh[1] as Vector3).y
			look.y = at.y + (sh[2] as Vector3).y
		else:
			eye.y = maxf(at.y + (sh[1] as Vector3).y, terrain.height_at(eye.x, eye.z) + 1.6)
			look.y = at.y + (sh[2] as Vector3).y
		var to: Vector3 = look - eye
		player.place(eye - Vector3(0, 1.6, 0), atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/sun_%s.png" % sh[0])
	get_tree().quit()


## Testing aid: a look at each of the Frostmark's own places, and inside a barrow. Renders only.
func debug_frostshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	var shots: Array = []   # [kind, local eye, local look]
	shots.append(["barrow", Vector3(5, 3, 16), Vector3(0, 1.5, -5)])
	shots.append(["barrow_in", Vector3(0.4, 1.6, 0.5), Vector3(0, 1.0, -11)])
	shots.append(["hotspring", Vector3(6, 2.5, 7), Vector3(0, 0.3, 0)])
	shots.append(["longhouse", Vector3(-10, 5, 9), Vector3(0, 0.8, -1)])
	shots.append(["longhouse_in", Vector3(4, 6, -14), Vector3(0, 0.8, 1)])
	shots.append(["raventree", Vector3(7, 2.5, 7), Vector3(0, 3.5, 0)])
	shots.append(["vent", Vector3(10, 4, 10), Vector3(0, 0.5, 0)])
	var only := OS.get_environment("FROST_ONLY").split(",", false)
	for sh in shots:
		if not only.is_empty() and not str(sh[0]) in only:
			continue
		var kind: String = str(sh[0]).trim_suffix("_in")
		var r = null
		for x in ruins:
			if x.kind == kind and str(x.get("far", "")) == "frost":
				r = x
				break
		if r == null:
			continue
		var yaw: float = float(r.get("yaw", 0.0))
		var eye: Vector3 = r.pos + (sh[1] as Vector3).rotated(Vector3.UP, yaw)
		var look: Vector3 = r.pos + (sh[2] as Vector3).rotated(Vector3.UP, yaw)
		var gy: float = terrain.height_at(eye.x, eye.z)
		if kind != "barrow" or not str(sh[0]).ends_with("_in"):
			eye.y = maxf(eye.y, gy + (sh[1] as Vector3).y)
		else:
			eye.y = gy + 0.1
		look.y = terrain.height_at(look.x, look.z) + (sh[2] as Vector3).y
		var to: Vector3 = look - eye
		player.place(eye - Vector3(0, 1.6, 0), atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/frost_%s.png" % sh[0])
	get_tree().quit()


## Testing aid: views of the far isles' own places, saved under SHOT_DIR (ISLE_ONLY=archive,... for some).
func debug_farisleshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	weather.kind = "clear"
	clock = 11.0
	hud.visible = false
	if player.weapon:
		player.weapon.visible = false
	var out := OS.get_environment("SHOT_DIR")
	var shots: Array = [   # [isle, kind, local eye, local look]
		["quiet", "archive", Vector3(6, 4, 16), Vector3(0, 3.0, -6)],
		["quiet", "archive_in", Vector3(0.4, 1.6, 0.5), Vector3(0, 1.0, -11)],
		["quiet", "sign", Vector3(3, 2.5, 12), Vector3(0, 4.0, 0)],
		["quiet", "lenswork", Vector3(4, 3, 9), Vector3(0, 1.0, -2)],
		["quiet", "sleepers", Vector3(6, 3, 14), Vector3(0, 4.0, 0)],
		["domes", "bunker", Vector3(6, 4, 16), Vector3(0, 2.0, -6)],
		["domes", "opendome", Vector3(5, 3, 12), Vector3(0, 1.5, 0)],
		["domes", "trench", Vector3(4, 3, -12), Vector3(0, 0.8, 1)],
	]
	var only := OS.get_environment("ISLE_ONLY").split(",", false)
	for sh in shots:
		if not only.is_empty() and not str(sh[1]) in only:
			continue
		var kind: String = str(sh[1]).trim_suffix("_in")
		var r = null
		for x in ruins:
			if x.kind == kind and str(x.get("far", "")) == sh[0]:
				r = x
				break
		if r == null:
			continue
		var yaw: float = float(r.get("yaw", 0.0))
		var eye: Vector3 = r.pos + (sh[2] as Vector3).rotated(Vector3.UP, yaw)
		var look: Vector3 = r.pos + (sh[3] as Vector3).rotated(Vector3.UP, yaw)
		var gy: float = terrain.height_at(eye.x, eye.z)
		eye.y = gy + 0.1 if str(sh[1]).ends_with("_in") else maxf(eye.y, gy + (sh[2] as Vector3).y)
		look.y = terrain.height_at(look.x, look.z) + (sh[3] as Vector3).y
		var to: Vector3 = look - eye
		player.place(eye - Vector3(0, 1.6, 0), atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/%s_%s.png" % [sh[0], sh[1]])
	# And each camp of the living, from its edge
	for ck in ["lenscamp", "hatchpost"]:
		if not only.is_empty() and not ck in only:
			continue
		var c := gpos(WPlaces.spos(ck))
		var eye := c + Vector3(26, 0, 18)
		eye.y = terrain.height_at(eye.x, eye.z) + 5.0
		var to: Vector3 = c + Vector3(0, 2, 0) - eye
		player.place(eye - Vector3(0, 1.6, 0), atan2(-to.x, -to.z))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png(out + "/camp_%s.png" % ck)
	get_tree().quit()


## Testing aid: what smoke does beyond steadying the hands (see WSmokeWays). The smoke leans with the
## sails' wind, a friend's too; a smoke sign stands on the compass; a stub stays, and a friend's is told of;
## a roll by hand is fair or loose; a break by the fire tells the day and turns you to the next beacon; each
## land's wild leaf has its way; two leaves blend on a rack; a brand named, sold in a town, is stocked
## there and travels on; a round ring at a shrine is answered; the Nine show in the smoke; the man in the
## coat keeps count; one smoke goes round a circle; and all of it is kept.
func debug_smokeways() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	dev.god = true
	var sw := smokeways
	inv.add("lighter", 1)
	inv.add("cigarettes", 10)
	weather.kind = "clear"
	weather.k = 0.0   # clear weather is still air
	_light_kind("cigarettes")
	await get_tree().create_timer(0.3).timeout
	# 15: a smoke sign
	smoke_do("signal")
	var sign_ok := signals_now().size() == 1 and not smoking_lit()
	# 21: a stub where you pinch one out, and a friend's told of when you come by it
	var st0 := sw.stubs.size()
	_light_kind("cigarettes")
	smoke_do("out")
	var stub_mine := sw.stubs.size() == st0 + 1
	sw.add_stub(77, player.global_position + Vector3(1, 0, 0), "Shore Blend")
	sw.stubs[-1][1] = "Mara"
	sw._stubs_tick()
	var stub_told := sw._stubs_seen.has(WSmokeWays._stub_key(player.global_position + Vector3(1, 0, 0)))
	# 24: rolled by hand
	var s0 := inv.count("cig_salt")
	rolled("cig_salt", 3)
	rolled("cig_salt", 1)
	var roll_ok := inv.count("cig_salt") == s0 + 1 and inv.count("loose:cig_salt") == 1 and absf(float(sw.spec_of("loose:cig_salt").burn) - 1.6 * 0.7) < 0.01
	# 17: the day told back by the fire, and the way ahead
	sw.on_kill()
	sw.on_kill()
	sw.on_fell(Net.me())
	sw.on_found("The Salt Gate")
	var told: Array = sw.tell_day()
	var tell_ok: bool = told.size() >= 4 and str(told[-1]).contains("waits") and told.any(func(l): return str(l).contains("2 forms"))
	# 18: the wild leaf of each land, and its way
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	var found := 0
	for i in 100:
		found += 1 if not sw.land_leaf("herb", "marsh", rr).is_empty() else 0
	var none := sw.land_leaf("rock", "marsh", rr).is_empty()
	inv.take("lighter", 1)
	inv.add("matches", 30)
	weather.kind = "rain"
	weather.k = 1.0
	await get_tree().create_timer(0.3).timeout
	var dry_ok := true
	for i in 8:
		if _strike("cig_rust") != "match":
			dry_ok = false
	weather.kind = "clear"
	weather.k = 0.0
	inv.add("lighter", 1)
	var leaf_ok := found > 10 and none and dry_ok and CIGS.has("cig_tar") and sw.has_trait(sw.spec_of("cig_basalt"), "steady")
	# 19: two leaves blended on a rack
	var rp := player.global_position + Vector3(-4, 0, 3)
	builder._rq_build(1, "rack", Vector3(rp.x, terrain.height_at(rp.x, rp.z), rp.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	var rack := -1
	for pid in pieces:
		if pieces[pid].kind == "rack":
			rack = pid
	_rq_plant(1, rack, "blend:salt_leaf+tar_leaf")
	await get_tree().process_frame
	var hung: bool = rack >= 0 and str(pieces[rack].crop) == "blend:salt_leaf+tar_leaf"
	pieces[rack].sown = world_hours() - 25.0
	_rq_harvest(Net.me(), rack)
	await get_tree().create_timer(0.5).timeout
	ui.close_all()
	var bs: Dictionary = sw.spec_of("cig_house")
	var blend_ok: bool = hung and inv.count("blend_leaf") == RACK_N and (smoke_stats.get("blend", []) as Array) == ["salt_leaf", "tar_leaf"] \
		and absf(float(bs.burn) - 1.6) < 0.01 and sw.has_trait(bs, "thick")
	# 20: a brand name, sold in a town, stocked there, and carried on
	sw.set_brand("Shore Blend")
	await get_tree().process_frame
	var named: bool = Items.iname("cig_house") == "Shore Blend Cigarettes" and sw.brands.has(sw.my_key())
	inv.add("cig_house", 4)
	var town := "cinderwick"
	sw.on_spread("cig_house", WSmokeWays.SOLD_TO_STOCK, town)
	await get_tree().process_frame
	var stocked: bool = town_roads.stock_at("trader", town).has("brand:" + sw.my_key()) and not town_roads.stock_at("smith", town).has("brand:" + sw.my_key())
	for i in 40:
		sw.spread_at_dawn()
	await get_tree().process_frame
	var travelled: bool = (sw.brands[sw.my_key()].towns as Dictionary).size() >= 2
	var bought_name := Items.iname("brand:" + sw.my_key())
	# 14: a ring, round in still air, answered at a shrine
	_light_kind("cigarettes")
	var r_still := sw.ring_roundness(0.5, 0.0, false, false)
	var r_wind := sw.ring_roundness(0.5, 0.6, false, false)
	var r_thick := sw.ring_roundness(0.5, 0.6, false, true)
	pieces[99001] = {"kind": "shrine", "pos": player.global_position}
	smoking._drawing = 0.5
	var rk := sw.blow_ring()
	var answered: bool = rk >= 0.8 and (smoke_stats.get("shrines", {}) as Dictionary).has("piece:99001")
	pieces.erase(99001)
	var ring_ok := is_equal_approx(r_still, 1.0) and r_wind < 0.5 and r_thick > r_wind and answered
	# 22: the Nine in the smoke: their signs, and all nine at last
	for k in WSmokeWays.NINE_ORDER:
		if k != "chillspeeb":
			sw.show_nine(k)
	pieces[99002] = {"kind": "shrine", "pos": player.global_position}
	smoking._drawing = 0.5
	sw.blow_ring()
	pieces.erase(99002)
	var nine_ok: bool = sw.seen_nine().size() == 9
	# 23: the man in the coat keeps count, and leaves a lighter after the twelfth
	smoke_stats["coat"] = 11
	var c12 := sw.coat_given()
	sw.on_dawn(nights)
	var coat_ok: bool = c12 == 12 and WSmokeWays.COAT_WORDS.has(12) and inv.count("lighter_black") == 1
	# 16: one passed round: a friend passes it to you; in time it goes on to them
	var fake := Node3D.new()
	add_child(fake)
	avatars[999] = fake
	if smoking_lit():
		smoking.left = 0.0
		smoking.put_out()
	sw.passed(999, Net.me(), 50.0, [999, Net.me()], sw.spec_of("cigarettes"))
	var holding: bool = smoking_lit() and absf(smoking.left - 50.0) < 1.0 and not sw.holding.is_empty()
	sw.holding.t = 0.0
	sw._pass_tick(0.1)
	var passed_on: bool = not smoking_lit() and sw.holding.is_empty()
	avatars.erase(999)
	fake.queue_free()
	# 17 again, in play: a break by a fire, the lines said, then the view turned toward the next beacon
	var at := player.global_position + Vector3(2, 0, 0)
	builder._rq_build(1, "campfire", Vector3(at.x, terrain.height_at(at.x, at.z), at.z), 0.0)
	await get_tree().create_timer(0.5).timeout
	_light_kind("cigarettes")
	var yaw0: float = player.yaw
	smoke_do("break")
	await get_tree().create_timer(3.5).timeout
	var telling: bool = sw._told_break and hud.narration.text.begins_with("Day")
	sw._tell_lines = sw._tell_lines.slice(-1)
	sw._tell_t = 0.01
	await get_tree().create_timer(4.0).timeout
	var turned: bool = absf(wrapf(player.yaw - yaw0, -PI, PI)) > 0.05 or sw.tell_day().size() == 0
	# 24 again, in play: three beats pressed on the line make a neat one
	inv.add("ash_leaf", 1)
	inv.add("papers", 1)
	player.on_break = false
	var c0 := inv.count("cigarettes")
	smoke_do("roll:cigarettes")
	var act: WRollAct = hud.root.find_children("*", "WRollAct", true, false)[0] if not hud.root.find_children("*", "WRollAct", true, false).is_empty() else null
	var locked: bool = player.input_locked
	for b in 3:
		while act != null and is_instance_valid(act) and act.closing() < 0.99:
			await get_tree().process_frame
		if is_instance_valid(act):
			act.press()
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(0.6).timeout
	var neat: bool = locked and inv.count("cigarettes") == c0 + 1 and not player.input_locked
	# The blend's own screen opens and draws
	ui.open_brand()
	await get_tree().process_frame
	var brand_screen: bool = ui.is_open()
	ui.close_all()
	# Kept: the brand with you, the stubs and brands with the world
	var kept: bool = str(char_data().smokes.get("brand", "")) == "Shore Blend" and (world_data().smokeways.stubs as Array).size() >= 2 \
		and (world_data().smokeways.brands as Dictionary).has(sw.my_key())
	var journal := smoke_journal()
	print("SMOKEWAYS sign=%s stub=%s told=%s roll=%s tell=%s leaf=%s blend=%s named=%s stocked=%s travelled=%s bought=%s ring=%s nine=%s coat=%s pass=%s/%s kept=%s journal=%s break=%s/%s act=%s screen=%s" % [sign_ok, stub_mine, stub_told, roll_ok, tell_ok, leaf_ok, blend_ok, named, stocked, travelled, bought_name, ring_ok, nine_ok, coat_ok, holding, passed_on, kept, journal.contains("Your brand: Shore Blend"), telling, turned, neat, brand_screen])
	get_tree().quit()


## Testing aid: the cigarette's glow and ember sit on its lit end, first person and on a friend's figure,
## and it burns down from a whole one to a stub, the glow following the end (and a friend's burns alike).
func debug_cigtip() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	inv.add("cigarettes", 2)
	inv.add("lighter", 1)
	smoke("cigarettes")
	await get_tree().create_timer(0.5).timeout
	var c: WSmoke = smoking
	c._draw_t = 99.0
	var fp := _cig_measure(c)
	# Seen on a friend: the figure's eye, turned as theirs, and the burn they tell
	var fig := Node3D.new()
	add_child(fig)
	fig.global_position = player.global_position + Vector3(3, 0, 0)
	fig.rotation.y = 0.7
	var eye := Node3D.new()
	eye.position = Vector3(0, 1.742, 0.05)
	eye.rotation.y = PI
	fig.add_child(eye)
	var f := WSmoke.new()
	eye.add_child(f)
	f.light(null)
	await get_tree().process_frame
	var tp := _cig_measure(f)
	# Burning down: half gone, then nearly out
	var lens := []
	var worst: float = maxf(fp.off, tp.off)
	for k in [0.5, 0.02]:
		c.left = k * WSmoke.BURN
		c._ash_k = 0.8
		f.set_left_k(k)
		await get_tree().process_frame
		await get_tree().process_frame
		var m := _cig_measure(c)
		var mf := _cig_measure(f)
		lens.append(snappedf(m.len, 0.001))
		worst = maxf(worst, maxf(m.off, mf.off))
		if absf(mf.len - m.len) > 0.002:
			lens.append("friend_differs")
	var shrinks: bool = fp.len > lens[0] and lens[0] > lens[1] and lens[1] < fp.len * 0.4
	var ash_on: bool = c._ash.visible and c._ash.global_position.distance_to(c._glow.global_position) < 0.01
	print("CIGTIP fp=%.4f tp=%.4f thin=%s worst=%.4f full=%.3f lens=%s shrinks=%s ash=%s glow_on_cig=%s" % [fp.off, tp.off,
		fp.thin and tp.thin, worst, fp.len, lens, shrinks, ash_on, c._glow.get_parent() == c._cig])
	get_tree().quit()


## Testing aid: the belt shows each long gun as it is fitted: its picture is made from the gun's model,
## once (not again while nothing changes), and a part fitted makes a new one that the belt then shows.
func debug_gunicons() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var hb = hud.hotbar
	var g: String = player.weapon.gun()
	for i in 20:
		hb.queue_redraw()
		await get_tree().process_frame
	var gi: WGunIcons = hb.gun_icons
	var k0: String = hb.icon_keys.get(g, "")
	var t0 = WGunIcons.cache.get(k0)
	var n0: int = gi.made_n if gi else -1
	for i in 20:
		hb.queue_redraw()
		await get_tree().process_frame
	var once: bool = gi != null and gi.made_n == n0
	# Fit a part it has not got
	var part := ""
	for m in WArms.mounts_for(g):
		if not Game.has_mount(g, m) and str(m).ends_with("barrel"):
			part = m
			break
	if not Game.warms.has("mounts") or not Game.warms.mounts is Dictionary:
		Game.warms["mounts"] = {}
	var fitted: Array = Game.mounts_of(g).duplicate()
	fitted.append(part)
	Game.warms.mounts[g] = fitted
	for i in 20:
		hb.queue_redraw()
		await get_tree().process_frame
	var k1: String = hb.icon_keys.get(g, "")
	var t1 = WGunIcons.cache.get(k1)
	var tex_ok: bool = t0 is Texture2D and t1 is Texture2D and t1 != t0 and (t1 as Texture2D).get_width() == WGunIcons.SIZE.x
	print("GUNICONS gun=%s part=%s first=%s once=%s key_changed=%s new_texture=%s made=%d" % [g, part, t0 is Texture2D, once, k1 != k0 and part in k1, tex_ok, gi.made_n if gi else -1])
	get_tree().quit()


## Testing aid: the late game's gear and growth. Far parts exist for every far land, fit guns, show on
## them, are taught by a gun-book that drops in the land's ruins and is sold in its towns; the far build rungs
## open at their fires and their pieces work; the level cap and late skills; renown from the far lands and its
## far rewards; and an old character's skills and arms still load.
## Testing aid (0.40, WAfter): after the page. The keepsake shelf and its sets, the Fleet at the Still Star's foot,
## Brynja's verse, the three epilogue tales opened by the page, the rebuilding, the Night of the Fires, the keeping's
## wanted notices, the late renown picks, and what the road bot reads.
func debug_post9() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bits: Array = []
	var af := afterward
	# 1. The shelf: every named find is an item; a set laid out pays once; a find taken down comes back
	var known: bool = WAfter.named_finds().all(func(it): return Items.DB.has(str(it)))
	var n_finds: int = WAfter.named_finds().size()
	var coin0 := inv.count("coin")
	for it in WAfter.SETS.round.items:
		inv.add(str(it), 1)
	var refused: bool = af.why_not("home_hook", true) != "" and af.why_not("fleetfind_0", false) != ""
	for it in WAfter.SETS.round.items:
		af.lay(str(it))
	var laid_ok: bool = af.laid_count("round") == 6 and inv.count("home_hook") == 0 and af.set_done("round") and inv.count("coin") >= coin0 + 6
	af.lay("home_hook", false)
	var back: bool = inv.count("home_hook") == 1 and not af.laid("home_hook") and af.set_done("round")
	var coin1 := inv.count("coin")
	af.lay("home_hook")
	var once: bool = inv.count("coin") == coin1 and af.laid("home_hook")
	bits.append("shelf known=%s finds=%d refused=%s laid=%s back=%s once=%s" % [known, n_finds, refused, laid_ok, back, once])
	var shelf_ok: bool = known and n_finds >= 30 and refused and laid_ok and back and once
	# The piece: it opens with the third fire, and shows what is laid
	var opens: bool = WBuildTiers.rung_of("keepsake_shelf") >= 0 and Items.PIECES.has("keepsake_shelf")
	var sn: Node3D = builder._make("keepsake_shelf", false)
	add_child(sn)
	af.dress_shelf(sn)
	var shows: bool = (sn.get_meta("holder") as Node3D).get_child_count() == 6
	sn.queue_free()
	bits.append("piece opens=%s shows=%s" % [opens, shows])
	shelf_ok = shelf_ok and opens and shows
	# 2. The Fleet at the Still Star's foot: only once it has burned; all six call the ships in
	var star_ok := true
	if still_star and still_star.placed():
		inv.add("fleetfind_0", 1)
		var shut: bool = af.why_not("fleetfind_0", true) != ""
		flags["done_star3"] = true
		var open: bool = af.star_open() and af.why_not("fleetfind_0", true) == ""
		for it in WAfter.SETS.fleet.items:
			if inv.count(str(it)) == 0:
				inv.add(str(it), 1)
		af.lay_fleet()
		var fleet_in: bool = af.set_done("fleet") and af.laid_count("fleet") == 6
		var night0 := night
		night = true
		player.place(gpos(still_star.site) + Vector3(4, 2, 0), 0.0)
		af._ships_tick(true)
		var ships: bool = is_instance_valid(af._ships) and af._ships.get_child_count() >= 6
		af._star_tick()
		var spot: bool = is_instance_valid(af._star_area)
		night = night0
		af._ships_tick(true)
		star_ok = shut and open and fleet_in and ships and spot
		bits.append("star shut=%s open=%s fleet=%s ships=%s spot=%s" % [shut, open, fleet_in, ships, spot])
	else:
		bits.append("star none")
	# Every set laid: a step of renown
	var picks0: int = skills.renown_picks
	for k in WAfter.SETS:
		for it in WAfter.SETS[k].items:
			if not af.laid(str(it)):
				inv.add(str(it), 1)
				af.lay(str(it), true, bool(WAfter.SETS[k].get("star", false)))
	var all_ok: bool = af.set_done(WAfter.ALL) or not still_star.placed()
	var renowned: bool = skills.renown_picks == picks0 + 1 or not still_star.placed()
	bits.append("all set=%s renown=%s" % [all_ok, renowned])
	shelf_ok = shelf_ok and all_ok and renowned
	# 3. Brynja's verse: each delve find shown is a line, and kept; a land's all, a storied fitting
	var stor0 := inv.count("fittings_storied")
	for f in WAfter.DELVE.frost:
		inv.add(str(f), 1)
	var asks: Array = af.talk_options("brynja").filter(func(o): return str(o[0]).begins_with("Show Brynja"))
	var said := ""
	for o in asks:
		said = o[1].call()
	var told: bool = asks.size() == 3 and WAfter.DELVE.frost.all(func(f): return flags.has("told_" + str(f))) and "verse" in said
	var kept: bool = WAfter.DELVE.frost.all(func(f): return inv.count(str(f)) == 1) and inv.count("fittings_storied") == stor0 + 1
	var quiet: bool = af.talk_options("brynja").filter(func(o): return str(o[0]).begins_with("Show Brynja")).is_empty()
	bits.append("verse asks=%d told=%s kept=%s quiet=%s" % [asks.size(), told, kept, quiet])
	var verse_ok: bool = asks.size() == 3 and told and kept and quiet
	# 4. The epilogue tales: none before the page; after it, each where its world has the places
	var keys := ["lena_ferry", "ketil_home", "round4"]
	var offered := func(sid: String) -> bool:
		for k in quests.offers:
			for o in quests.offers[k]:
				if o.get("story", "") == sid:
					return true
		return false
	for f in ["done_croft1", "done_round3"]:
		flags[f] = true
	quests.offer_stories()
	var none_before: bool = keys.all(func(sid): return not offered.call(sid))
	flags["ending"] = "keeper"
	quests.offer_stories()
	var tales := {}
	var tales_ok := none_before
	for sid in keys:
		var ready: bool = WIsleFolk.tale_ready(self, sid)
		var got: bool = offered.call(sid)
		var aims := true
		if got:
			var st: Dictionary = quests._story_offer(sid)
			for i in (st.steps as Array).size():
				var t = quests.target_of({"steps": st.steps, "stage": i})
				aims = aims and t is Vector3
			var words: bool = not "<dir" in WPlaces.words(str(st.pitch)) and not "<dir" in str(quests.step_text({"steps": st.steps, "stage": 0, "have": 0}))
			aims = aims and words
		tales[sid] = "%s/%s/%s" % [ready, got, aims]
		tales_ok = tales_ok and got == ready and aims
	var lena_ready: bool = WIsleFolk.tale_ready(self, "lena_ferry")
	tales_ok = tales_ok and lena_ready
	bits.append("tales before=%s %s" % [none_before, tales])
	# 5. The rebuilding: the day after the page a town starts its new house; what it asks, brought, pays
	visited["cinderwick"] = true
	af._host_t = 0.0
	af.host_tick(1.0)
	var started: bool = int(flags.get("after_day", -1)) == day
	day += 1
	af._host_t = 0.0
	af.host_tick(1.0)
	var town := ""
	for k in WPlaces.SETTLEMENTS:
		if af.stage(k) == 1:
			town = k
	var turned: bool = town != "" and int(flags.get("after_next", 0)) == day + WAfter.REBUILD_DAYS
	var ask: int = af.ask_open(town) if town != "" else 0
	var asker := ""
	for pid in WPlaces.PEOPLE:
		if str(WPlaces.PEOPLE[pid].at) == town and people.has(pid):
			asker = pid
			break
	inv.add("wood", 20)
	var c2 := inv.count("coin")
	var r0 := int(rep.get(town, 0))
	var hopts: Array = af.talk_options(asker).filter(func(o): return "new house" in str(o[0])) if asker != "" else []
	if not hopts.is_empty():
		hopts[0][1].call()
	var helped: bool = hopts.size() == 1 and af.ask_open(town) == 0 and inv.count("coin") == c2 + WAfter.HELP_COIN and int(rep.get(town, 0)) == r0 + WAfter.HELP_REP
	var wn: Dictionary = {}
	day += WAfter.REBUILD_DAYS
	af._host_t = 0.0
	af.host_tick(1.0)
	var second := 0
	for k in WPlaces.SETTLEMENTS:
		second += af.stage(k)
	if town != "":
		player.place(gpos(WPlaces.spos(town)) + Vector3(0, 2, 0), 0.0)
	af._houses_tick()
	var house: bool = town != "" and af._houses.has(town) and is_instance_valid(af._houses[town][1])
	for k in WPlaces.SETTLEMENTS:
		if af.ask_open(k) > 0:
			wn = af.goal(player.global_position)
			break
	var whatnow: bool = str(wn.get("title", "")).begins_with("The new house")
	bits.append("rebuild started=%s town=%s turned=%s ask=%d helped=%s second=%d house=%s whatnow=%s" % [started, town, turned, ask, helped, second, house, whatnow])
	var rebuild_ok: bool = started and turned and ask == 1 and helped and second == 2 and house and whatnow
	# 6. The Night of the Fires: a gift at a lit beacon, once that night
	var fd := day
	while not WAfter.fire_day(fd, int(flags.after_day)):
		fd += 1
	day = fd
	var night1 := night
	night = true
	if not 0 in lit:
		lit.append(0)
	player.place(beacon_nodes[0].pos + Vector3(6, 2, 0), 0.0)
	var b0 := inv.count("beacon_oil")
	var c3 := inv.count("coin")
	af._t = 0.0
	af._fire_tick()
	af._fire_tick()
	var fire: bool = af.fire_night(day) and inv.count("beacon_oil") == b0 + 1 and inv.count("coin") == c3 + 2
	var not_fest: bool = not WFestivals.is_turn(fd)
	night = night1
	bits.append("fires night=%s gift=%s not_festival=%s" % [fd, fire, not_fest])
	# 7. The keeping's wanted notices: more of them, further out, harder and better paid
	var cap_ok: bool = wanted.cap() == WWanted.CAP + WWanted.KEEP_CAP
	var keep_n := {}
	for k in ["cinderwick", "gallowmere", "kiln", "hesk"]:
		if not WPlaces.SETTLEMENTS.has(k):
			continue
		var nt0: Dictionary = wanted.notice_for(k, 0)
		var nt: Dictionary = wanted.notice_for(k, WWanted.CAP)
		if not nt.is_empty():
			keep_n = {"keeping": nt.get("keeping", false), "tier": int(nt.tier), "coin": int(nt.coin), "first": int(nt0.get("coin", 0)),
				"far": Vector2(nt.pos.x, nt.pos.z).distance_to(WPlaces.spos(k)) >= WWanted.KEEP_RMIN - 1.0}
			break
	var wanted_ok: bool = cap_ok and bool(keep_n.get("keeping", false)) and int(keep_n.get("tier", 0)) >= WWanted.KEEP_TIER and int(keep_n.get("coin", 0)) > int(keep_n.get("first", 0)) and bool(keep_n.get("far", false))
	bits.append("wanted cap=%s %s" % [cap_ok, keep_n])
	# 8. Renown past the mantle: the base, the cat, a far trophy, and a gift for every step after
	var rk := WSkills.new()
	rk.level = WSkills.MAX_LEVEL
	rk.gain_renown(WSkills.RENOWN_STEP * 16)
	var early := WSkills.new()
	early.level = WSkills.MAX_LEVEL
	early.gain_renown(WSkills.RENOWN_STEP * 10)
	var waits: bool = early.reward_why("hearthstone") == "" and early.reward_why("cat_torc") != "" and early.reward_why("far_trophy") != ""
	var hp0 := rk.build_hp_mult()
	var places0 := rk.hall_places()
	var picks: bool = rk.take_reward("hearthstone") and rk.take_reward("cat_torc") and rk.take_reward("far_trophy") and not rk.take_reward("far_trophy")
	var gifts: bool = rk.take_reward("gift") and rk.take_reward("gift")
	var does: bool = is_equal_approx(rk.build_hp_mult(), hp0 * WSkills.HEARTH_BUILD) and rk.hall_places() == places0 + 1 and rk.regen_mult(true) > rk.regen_mult(false) * 1.3
	var keep_sk := skills
	skills = rk
	var c4 := inv.count("coin")
	town_roads.renown_taken("gift")
	var gave: bool = inv.count("coin") == c4 + 6
	_hall_keys["hush"] = true
	var half: bool = is_equal_approx(power_k("hush"), 0.5)
	_hall_keys.erase("hush")
	skills = keep_sk
	var rback := WSkills.new()
	rback.from_data(rk.to_data())
	var rkept: bool = rback.has_reward("cat_torc") and rback.rewards.count("gift") == 2
	bits.append("renown waits=%s picks=%s gifts=%s does=%s gave=%s half=%s kept=%s" % [waits, picks, gifts, does, gave, half, rkept])
	var renown_ok: bool = waits and picks and gifts and does and gave and half and rkept
	# 9. What the road bot reads
	var v2 := func(p) -> Array:
		if p is Vector3:
			return [p.x, p.z]
		if p is Vector2:
			return [p.x, p.y]
		return []
	var dd: Dictionary = af.dump(v2)
	var dump_ok: bool = dd.tales.size() == 3 and dd.sets.size() == WAfter.SETS.size() and dd.places.has(WAfter.JETTY) and int(dd.wanted.extra) == WWanted.KEEP_CAP
	var jn: bool = af.journal() != ""
	bits.append("dump tales=%d sets=%d places=%s journal=%s" % [dd.tales.size(), dd.sets.size(), dd.places.keys(), jn])
	var all: bool = shelf_ok and star_ok and verse_ok and tales_ok and rebuild_ok and fire and not_fest and wanted_ok and renown_ok and dump_ok and jn
	for bt in bits:
		print("POST9 " + bt)
	print("POST9 shelf=%s star=%s verse=%s tales=%s rebuild=%s fires=%s wanted=%s renown=%s dump=%s" % [shelf_ok, star_ok, verse_ok, tales_ok, rebuild_ok, fire and not_fest, wanted_ok, renown_ok, dump_ok])
	print("POST9 all=%s" % all)
	get_tree().quit()


func debug_fargear() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	var bits: Array = []
	var all := true
	# Far parts: 2 a land, each a real part with a cost, a look and a book, and each fits some gun
	var parts_ok := true
	var n_parts := 0
	for land in WArms.FAR_PARTS:
		var ps: Array = WArms.FAR_PARTS[land]
		parts_ok = parts_ok and ps.size() >= 2 and ps.size() <= 3
		for m in ps:
			n_parts += 1
			var at: Dictionary = ArmsDB.ATTACHMENTS.get(m, {})
			var fits := 0
			for g in ArmsDB.GUNS:
				if m in WArms.mounts_for(g):
					fits += 1
			parts_ok = parts_ok and not at.is_empty() and WArms.PARTS.has(m) and str(at.get("far", "")) == land and WArms.part_needs(m) == "book_fit_" + land \
				and Items.DB.has(WArms.part_needs(m)) and fits > 0 and not WArms.mods_text(at.get("mods", {})).is_empty()
			# A clear trade-off: something better and something worse
			var md: Dictionary = at.get("mods", {})
			var up := false
			var down := false
			for k in md:
				var better: bool = (float(md[k]) < 1.0) if k in ["rate", "reload", "kick", "spread"] else (float(md[k]) > 1.0)
				up = up or better
				down = down or not better
			parts_ok = parts_ok and (up or at.get("quiet", false)) and (down or at.get("glint", false))
	bits.append("parts=%s n=%d" % [parts_ok, n_parts])
	all = all and parts_ok
	# Drops: each land's ruins can give its gun-book, and its towns sell it
	var drop_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	for land in WArms.FAR_PARTS:
		var got := false
		for it in Items.roll("far_" + land, 400, rng):
			got = got or it[0] == "book_fit_" + land
		var sold := false
		for k in WPlaces.SETTLEMENTS:
			if str(WPlaces.SETTLEMENTS[k].get("shore", "")) == land:
				for role in ["smith", "trader"]:
					sold = sold or ("book_fit_" + land) in town_roads.stock_at(role, k)
		drop_ok = drop_ok and got and sold
		if not (got and sold):
			bits.append("%s_drop=%s sold=%s" % [land, got, sold])
	var not_waste: bool = not ("book_fit_frost" in town_roads.stock_at("smith", "kiln"))
	bits.append("drops=%s waste_clean=%s" % [drop_ok, not_waste])
	all = all and drop_ok and not_waste
	# Taught, made and fitted: barred before the book, made after it, and it changes the gun and shows on it
	for f in ["book_fit_frost", "book_fit_sun", "book_fit_steppe", "book_fit_quiet", "book_fit_domes"]:
		flags.erase(f)
	var barred: bool = WArms.part_needs("whalebone_stock") != "" and not flags.has(WArms.part_needs("whalebone_stock"))
	inv.add("book_fit_frost", 1)
	var read: bool = read_book("book_fit_frost")
	await get_tree().create_timer(0.3).timeout
	var taught: bool = read and flags.has("book_fit_frost")
	var g := "shotgun"
	var before: Dictionary = WArms.mods(arms, g)
	var want: Array = ["whalebone_stock", "ice_iron_barrel", "horn_grip", "lens_sight", "dome_receiver"]
	arms.parts[g] = want.duplicate()
	arms.mounts[g] = want.duplicate()
	# (what the parts themselves do, before the stock's grade: a grade's random traits may be Ready or Steady,
	# which push aim and kick on their own)
	var after: Dictionary = WArms.mods(arms, g)
	var changed: bool = after.kick < before.kick and after.range > before.range and after.aim < before.aim
	arms.grade[g + "/whalebone_stock"] = WArms.roll_grade(2)
	var model: Node3D = player.weapon._build(g, want)
	var shown := {}
	for c in model.get_children():
		if c.has_meta("far_part"):
			shown[str(c.get_meta("far_part"))] = true
	model.free()
	var shown_ok: bool = shown.size() == 5
	# Through a save: far parts and their grades come back
	var back: Dictionary = WArms.clean(arms.duplicate(true))
	var kept: bool = back.mounts.get(g, []).size() == 5 and back.grade.has(g + "/whalebone_stock")
	# The sunglass scope: sharper than the short scope, and it throws the sun by day
	var mg := "machine_gun"
	var glint_ok: bool = "sunglass_sight" in WArms.mounts_for(mg) and float(ArmsDB.SIGHTS.sunglass_sight.zoom) > float(ArmsDB.SIGHTS.combat_scope.zoom)
	if not mg in arms.owned:
		arms.owned.append(mg)
	arms.parts[mg] = ["sunglass_sight"]
	arms.mounts[mg] = ["sunglass_sight"]
	arms.primary = mg
	rearm()
	await get_tree().create_timer(0.3).timeout
	player.weapon._aim = 1.0
	var day_glint: bool = player.weapon.gun() == mg and player.weapon.glints()
	night = true
	var night_glint: bool = player.weapon.glints()
	night = false
	player.weapon._aim = 0.0
	glint_ok = glint_ok and day_glint and not night_glint
	bits.append("barred=%s taught=%s changed=%s shown=%d kept=%s glint=%s" % [barred, taught, changed, shown.size(), kept, glint_ok])
	all = all and barred and taught and changed and shown_ok and kept and glint_ok
	# Build: the far rungs open at the seventh and eighth fires, the far materials too
	var was_most = flags.get("most_lit", 0)
	var was_lit := lit.duplicate()
	lit = []
	flags["most_lit"] = 6
	var shut6: bool = not WBuildTiers.open(self, "lens_lamp") and not WBuildTiers.open(self, "far_hearth") and WBuildTiers.material_why(self, 4) != ""
	flags["most_lit"] = 7
	var at7: bool = WBuildTiers.open(self, "lens_lamp") and WBuildTiers.open(self, "dome_barricade") and not WBuildTiers.open(self, "far_hearth") \
		and WBuildTiers.material_why(self, 4) == "" and WBuildTiers.material_why(self, 5) != ""
	flags["most_lit"] = 8
	var at8: bool = WBuildTiers.open(self, "far_hearth") and WBuildTiers.open(self, "pelt_bed") and WBuildTiers.material_why(self, 5) == ""
	var tough: bool = float(Items.PIECES.dome_barricade.hp) > float(Items.PIECES.barricade.hp) * 1.5 \
		and float(WBuildTiers.MATERIALS[5].hp) > float(WBuildTiers.MATERIALS[4].hp) and float(WBuildTiers.MATERIALS[4].hp) > float(WBuildTiers.MATERIALS[3].hp)
	# A long-hearth makes a camp snugger by two
	var spot: Vector3 = player.global_position + Vector3(70, 0, -60)
	spot.y = terrain.height_at(spot.x, spot.z)
	var snug0 := comfort(spot)
	builder._rq_build(1, "far_hearth", spot + Vector3(2, 0, 0), 0.0)
	builder._rq_build(1, "dome_barricade", spot + Vector3(-4, 0, 0), 0.0)
	builder._rq_build(1, "lens_lamp", spot + Vector3(0, 0, 5), 0.0)
	await get_tree().create_timer(0.4).timeout
	var snug1 := comfort(spot)
	var kinds := {}
	for pid in pieces:
		kinds[str(pieces[pid].kind)] = true
	var built: bool = kinds.has("far_hearth") and kinds.has("dome_barricade") and kinds.has("lens_lamp")
	var warded: bool = base_at(spot + Vector3(0, 0, 25)) >= 0
	flags["most_lit"] = was_most
	lit = was_lit
	bits.append("build shut6=%s at7=%s at8=%s tough=%s built=%s snug=%d->%d warded=%s" % [shut6, at7, at8, tough, built, snug0, snug1, warded])
	all = all and shut6 and at7 and at8 and tough and built and snug1 >= snug0 + 2 and warded
	# Levels: the cap is higher, and the late skills open only from level 31
	var sk := WSkills.new()
	var to_cap := 0
	var to_old := 0
	for lv in range(1, WSkills.MAX_LEVEL):
		to_cap += WSkills.need(lv)
		if lv < 30:
			to_old += WSkills.need(lv)
	sk.level = 30
	sk.points = 5
	sk.ranks = {"hardy": 3, "mending": 3, "light_step": 1}
	var late_barred: bool = sk.blocked("far_walker").begins_with("Opens at level")
	var hp0 := sk.health_max()
	sk.gain(WSkills.need(30))
	var late_ok: bool = sk.level == 31 and sk.learn("far_walker") and sk.health_max() > hp0 and sk.wear_mult() < 1.0
	var lates := 0
	for t in WSkills.TREES:
		for id in WSkills.TREES[t].skills:
			if int(WSkills.SKILLS[id].get("level", 0)) >= WSkills.LATE_LEVEL:
				lates += 1
	var cap_ok: bool = WSkills.MAX_LEVEL >= 34 and late_barred and late_ok and lates == 4
	bits.append("cap=%d to_cap=%d (was %d) late=%d late_ok=%s" % [WSkills.MAX_LEVEL, to_cap, to_old, lates, cap_ok])
	all = all and cap_ok
	# Renown: the far lands fill it before the cap; the far rewards open at their steps
	var rk := WSkills.new()
	rk.level = 20
	rk.gain(4000, true)
	var far_share := int(round(4000 * WSkills.FAR_RENOWN))
	var half: bool = rk.renown_xp == far_share and rk.xp == 4000
	rk.gain(4000, false)
	var only_far: bool = rk.renown_xp == far_share
	rk.gain(int(WSkills.RENOWN_STEP * 2.0 * 8.0), true)   # eight steps of renown, earned far off
	var steps_ok: bool = rk.renown >= 8 and rk.renown_picks == rk.renown and rk.level < WSkills.MAX_LEVEL
	var n_far := 0
	for r in WSkills.RENOWN_REWARDS:
		if WSkills.RENOWN_REWARDS[r].has("at"):
			n_far += 1
	var rk2 := WSkills.new()
	rk2.level = WSkills.MAX_LEVEL
	rk2.gain(WSkills.RENOWN_STEP)
	var early_refused: bool = not rk2.take_reward("title") and rk2.renown_picks == 1
	var titled: bool = rk.take_reward("title") and rk.title() != "" and not rk.take_reward("title")
	var friend: bool = rk.take_reward("far_friend")
	var hearth: bool = rk.take_reward("hearth_right")
	var mantle: bool = rk.take_reward("mantle")
	# What they do, on this survivor
	var keep_sk := skills
	skills = rk
	var far_k := ""
	for k in WPlaces.SETTLEMENTS:
		if town_roads.far_town(k):
			far_k = k
			break
	var cheaper: bool = far_k != "" and town_roads.far_friend_mult(far_k) < 1.0 and town_roads.far_friend_mult("cinderwick") == 1.0
	var fp: Vector2 = WPlaces.spos(far_k)
	var inn_like: bool = comfort(Vector3(fp.x, terrain.height_at(fp.x, fp.y), fp.y)) == 8
	var m0: int = inv.count("far_mantle")
	town_roads.renown_taken("mantle")
	var given: bool = inv.count("far_mantle") == m0 + 1 and WArms.WEAR.far_mantle.has("ward")
	skills = keep_sk
	var rback := WSkills.new()
	rback.from_data(rk.to_data())
	var rkept: bool = rback.rewards.size() == 4 and rback.title() != "" and rback.renown == rk.renown
	var renown_ok: bool = half and only_far and steps_ok and n_far >= 3 and early_refused and titled and friend and hearth and mantle and cheaper and inn_like and given and rkept
	bits.append("renown half=%s far_only=%s steps=%s far_rewards=%d early_refused=%s title=%s friend=%s cheaper=%s hearth=%s inn=%s mantle=%s kept=%s" % [half, only_far, steps_ok, n_far, early_refused, titled, friend, cheaper, hearth, inn_like, given, rkept])
	all = all and renown_ok
	# An old character: capped at the old 30 with renown and a hall place, before any of this
	var old := WSkills.new()
	old.from_data({"xp": 0, "level": 30, "points": 2, "ranks": {"hardy": 3, "ward": 2}, "renown": 3, "rxp": 4000, "picks": 1, "rewards": ["hall", "barding"]})
	var old_ok: bool = old.level == 30 and old.renown == 3 and old.renown_picks == 1 and old.rewards.size() == 2 and old.blocked("far_walker") != ""
	old.gain(100)
	old_ok = old_ok and old.xp == 100 and old.renown_xp == 4000   # levelling again from 30, renown kept
	var old_arms: Dictionary = WArms.clean({"owned": ["shotgun", "pistol"], "parts": {"shotgun": ["long_barrel"]}, "mounts": {"shotgun": ["long_barrel"]}})
	old_ok = old_ok and old_arms.mounts.shotgun == ["long_barrel"]
	bits.append("old=%s" % old_ok)
	all = all and old_ok
	print("FARGEAR " + "  ".join(bits))
	print("FARGEAR all=%s" % all)
	get_tree().quit()


## Testing aid (pace5): what was done so that a normal road lands near its hours again, without cutting anything.
## 1. A lit beacon keeps the roads of a town near it: they slip SAFETY_HELD_DECAY a dawn, not SAFETY_DECAY.
## 2. Hob walks on ahead as each tale is taken up, and hears its end at the next station (the Round walked once
##    round); an older save's Hob tale under way gets the new words on load.
## 3. Sigrun, reading Dren's order, bids you sit with Halvard (the Frost Bowl's teller, in her own town) first.
func debug_pace5() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bits: Array = []
	# 1. Roads kept by a lit beacon
	var lit0: Array = lit.duplicate()
	lit.clear()
	var held := ""
	var free := ""
	var bi := -1
	for i in WPlaces.BEACONS.size():
		for k in WPlaces.SETTLEMENTS:
			if WPlaces.spos(k).distance_to(WPlaces.bpos(i)) < WTownRoads.BEACON_HOLD * 0.8:
				held = k
				bi = i
				break
		if held != "":
			break
	var camp_cost := func(k: String) -> int:
		var c := 0
		if events:
			for id in events.active:
				var e: Dictionary = events.active[id]
				if e.kind == "camp" and Vector2(e.pos.x, e.pos.z).distance_to(WPlaces.spos(k)) < WTownRoads.SAFETY_REACH + 100.0:
					c += WTownRoads.SAFETY_CAMP_DECAY
		return c
	var roads_ok := false
	if bi >= 0:
		lit.append(bi)
		for k in WPlaces.SETTLEMENTS:
			if not town_roads.beacon_keeps(k):
				free = k
				break
		var s0 := {}
		for k in WPlaces.SETTLEMENTS:
			s0[k] = town_roads.safety_of(k)
		town_roads.safety[held] = 50
		town_roads.safety[free] = 50
		var ch: int = camp_cost.call(held)
		var cf: int = camp_cost.call(free)
		town_roads._safety_dawn()
		var dh := 50 - town_roads.safety_of(held)
		var df := 50 - town_roads.safety_of(free)
		roads_ok = town_roads.beacon_keeps(held) and not town_roads.beacon_keeps(free) and dh == WTownRoads.SAFETY_HELD_DECAY + ch and df == WTownRoads.SAFETY_DECAY + cf and WTownRoads.SAFETY_HELD_DECAY < WTownRoads.SAFETY_DECAY
		lit.clear()
		var unlit_drop := 0
		town_roads.safety[held] = 50
		town_roads._safety_dawn()
		unlit_drop = 50 - town_roads.safety_of(held)
		roads_ok = roads_ok and unlit_drop == WTownRoads.SAFETY_DECAY + ch and not town_roads.beacon_keeps(held)
		for k in s0:
			town_roads.safety[k] = s0[k]
		bits.append("roads held=%s(-%d) free=%s(-%d) dark=-%d" % [held, dh, free, df, unlit_drop])
	else:
		bits.append("roads no_town_near_a_beacon")
	lit = lit0
	# 2. Hob walks on ahead
	var hob_ok := people.has("hob") and wayfarer != null and WWayfarer.AHEAD
	if hob_ok:
		for sid in WWayfarer.TALES:
			flags.erase("done_" + sid)
			quests.quests.erase("story_" + sid)
		quests.offers.erase(WWayfarer.AT)
		wayfarer.local_tick(5.0)
		var at0 := wayfarer.stop == 0
		var ml0 = flags.get("most_lit", null)
		flags["most_lit"] = 3
		quests.offer_stories()
		var offered: bool = quests.offers_from("hob").any(func(o): return o.get("story", "") == "round1")
		var told_at: Vector3 = people.hob.pos
		quests.rq_accept(Net.me(), WWayfarer.AT, "story_round1")
		await get_tree().create_timer(0.3).timeout
		wayfarer.local_tick(5.0)
		var tq: Dictionary = quests.quests.get("story_round1", {})
		var ahead: bool = str(tq.get("state", "")) == "active" and wayfarer.walked() == 1 and wayfarer.stop == 1 \
			and (people.hob.pos as Vector3).distance_to(gpos(wayfarer.stop_pos(1))) < 1.0 \
			and (told_at.distance_to(people.hob.pos) > 30.0 or not WPlaces.ruin_at.has(WWayfarer.STOPS[1]))
		# The tale's end is heard where he now stands
		tq.stage = 1
		var to_him: bool = quests.target_of(tq) is Vector3 and (quests.target_of(tq) as Vector3).distance_to(people.hob.pos) < 1.0
		var words: bool = "ahead" in str(tq.steps[1].text)
		# An older save's words, made new on load (its place in the tale kept)
		var data: Dictionary = quests.to_data().duplicate(true)
		data.quests["story_round1"].steps = [{"t": "recover", "crate": "rare_dunes_0", "item": "round_bead", "text": "old"},
			{"t": "talk", "who": "hob", "text": "Bring the bead to Hob, by the Lamplighter's Grave."}]
		data.quests["story_round1"].stage = 1
		var main0 := int(quests.main_stage())
		quests.from_data(data)
		var nq: Dictionary = quests.quests.get("story_round1", {})
		var loaded: bool = "ahead" in str(nq.steps[1].text) and int(nq.stage) == 1 and quests.main_stage() == main0
		# Abandoned, he would walk back; done, he stays on
		flags["done_round1"] = true
		nq.state = "done"
		wayfarer.local_tick(5.0)
		var stays := wayfarer.stop == 1
		hob_ok = at0 and offered and ahead and to_him and words and loaded and stays
		bits.append("hob at0=%s offered=%s ahead=%s to_him=%s words=%s loaded=%s stays=%s" % [at0, offered, ahead, to_him, words, loaded, stays])
		flags.erase("done_round1")
		quests.quests.erase("story_round1")
		if ml0 == null:
			flags.erase("most_lit")
		else:
			flags["most_lit"] = ml0
	else:
		bits.append("hob none")
	# 3. Sigrun sends you to Halvard, in her own hall, before you sail
	var sig: Dictionary = {}
	for st in WQuests.MAIN:
		if str(st.get("who", "")) == "sigrun" and "last order" in str(st.get("ask", "")):
			sig = st
	var halvard_here: bool = str(WQuests.STORIES.bowl_frost.at) == "hearthholm" and WPlaces.SETTLEMENTS.has("hearthholm") \
		and (not people.has("sigrun") or not people.has("halvard") or (people.sigrun.pos as Vector3).distance_to(people.halvard.pos) < 400.0)
	var sigrun_ok: bool = str(sig.get("who", "")) == "sigrun" and "Halvard" in str(sig.get("say", "")) and halvard_here
	bits.append("sigrun=%s" % sigrun_ok)
	var all_ok: bool = roads_ok and (hob_ok or not people.has("hob")) and sigrun_ok
	for b in bits:
		print("PACE5 " + b)
	print("PACE5 roads=%s hob=%s sigrun=%s" % [roads_ok, hob_ok, sigrun_ok])
	print("PACE5 all=%s" % all_ok)
	get_tree().quit()


## Testing aid (0.38, the pace of the fourth and fifth fires): 1. Hob's second tale waits for five fires, and he says so.
## 2. Pleas: a town kept by a lit beacon does not go dangerous by days alone; a land sends one plea at a time and no
## new one within PLEA_WEEK days; an answered plea pays coin, its tale's gift and standing; What Now shows only pleas
## sent; a town not come to sends none; they are saved.
func debug_pace6() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bits: Array = []
	# 1. Hob
	var hob_ok := true
	if people.has("hob") and wayfarer != null and WIsleFolk.tale_ready(self, "round2"):
		for sid in WWayfarer.TALES:
			flags.erase("done_" + sid)
			quests.quests.erase("story_" + sid)
		quests.offers.erase(WWayfarer.AT)
		var ml0 = flags.get("most_lit", null)
		var lit_h: Array = lit.duplicate()
		lit.clear()
		flags["done_round1"] = true
		flags["most_lit"] = 4
		quests.offer_stories()
		var waits: bool = not quests.offers_from("hob").any(func(o): return o.get("story", "") == "round2")
		flags["most_lit"] = 5
		quests.offer_stories()
		var opens: bool = quests.offers_from("hob").any(func(o): return o.get("story", "") == "round2")
		var says: bool = "five" in str(WQuests.STORIES.round1.steps[1].say)
		hob_ok = waits and opens and says
		bits.append("hob waits=%s opens=%s says=%s" % [waits, opens, says])
		flags.erase("done_round1")
		quests.offers.erase(WWayfarer.AT)
		lit = lit_h
		if ml0 == null:
			flags.erase("most_lit")
		else:
			flags["most_lit"] = ml0
	else:
		bits.append("hob none")
	# 2. Pleas
	var lit0: Array = lit.duplicate()
	var s0 := town_roads.safety.duplicate()
	var v0 := visited.duplicate()
	var day0 := day
	lit.clear()
	var held := ""
	for i in WPlaces.BEACONS.size():
		for k in WPlaces.SETTLEMENTS:
			if WPlaces.spos(k).distance_to(WPlaces.bpos(i)) < WTownRoads.BEACON_HOLD * 0.8:
				held = k
				lit.append(i)
				break
		if held != "":
			break
	var free := ""
	for k in WPlaces.SETTLEMENTS:
		if k != held and not town_roads.beacon_keeps(k):
			free = k
			break
	var camp_near := func(k: String) -> bool:
		if events:
			for id in events.active:
				var e: Dictionary = events.active[id]
				if e.kind == "camp" and Vector2(e.pos.x, e.pos.z).distance_to(WPlaces.spos(k)) < WTownRoads.SAFETY_REACH + 100.0:
					return true
		return false
	var floor_ok := true
	var pleas_ok := false
	if free != "":
		town_roads.pleas.clear()
		town_roads.plea_day.clear()
		for k in WPlaces.SETTLEMENTS:
			town_roads.safety[k] = 60
		visited[free] = true
		town_roads.safety[free] = WTownRoads.SAFETY_PLEA + 1
		if held != "":
			visited[held] = true
			town_roads.safety[held] = WTownRoads.SAFETY_PLEA + 1
		town_roads._safety_dawn()
		if held != "" and not camp_near.call(held):
			floor_ok = town_roads.safety_of(held) == WTownRoads.SAFETY_PLEA and not town_roads.pleas.has(held)
		var sent: bool = town_roads.pleas.has(free) and town_roads.plea_ask(free).length() > 40
		var land := land_at(gpos(WPlaces.spos(free)))
		var shown: Dictionary = town_plea(gpos(WPlaces.spos(free)) + Vector3(40, 0, 0))
		var what_now: bool = sent and not shown.is_empty() and town_roads.plea_ask(free) in str(shown.get("text", ""))
		var wd := world_data()
		var saved: bool = (wd.get("pleas", {}) as Dictionary).has(free) and (wd.get("plea_day", {}) as Dictionary).has(land)
		# Its trouble, out on the roads: a band rises there as the fellowship comes near; put down, the plea is answered
		var spot := town_roads.plea_at(free)
		var spot_ok: bool = Vector2(spot.x, spot.z).distance_to(WPlaces.spos(free)) > 150.0 and not terrain.is_water(spot.x, spot.z, 2.0) \
			and (shown.get("at", Vector3.ZERO) as Vector3).distance_to(spot) < 1.0
		var p0 := player.global_position
		player.place(spot + Vector3(25, 2, 0), 0.0)
		await get_tree().create_timer(0.5).timeout
		town_roads._pleas_tick()
		var risen: bool = town_roads._plea_bands.has(free) and not (town_roads._plea_bands[free].foes as Array).is_empty()
		var gift: Array = WTownRoads.PLEA_TALES[int(town_roads.pleas[free].tale)].gift if sent else [["coin", 0]]
		var coin0 := inv.count("coin")
		var g0 := inv.count(str(gift[0][0]))
		var rep0 := int(rep.get(free, 0))
		if risen:
			for f in town_roads._plea_bands[free].foes:
				if is_instance_valid(f) and f.is_alive():
					f.hurt(99999.0, Vector3.FORWARD)
			await get_tree().create_timer(0.5).timeout
			town_roads._pleas_tick()
		await get_tree().create_timer(0.3).timeout
		player.place(p0, 0.0)
		var paid: bool = sent and not town_roads.pleas.has(free) and inv.count("coin") >= coin0 + WTownRoads.PLEA_COIN and inv.count(str(gift[0][0])) > g0 \
			and int(rep.get(free, 0)) >= rep0 + WTownRoads.PLEA_REP
		# Dangerous again within the week: no new plea from that land till the week is out
		town_roads.safety[free] = 10
		town_roads._pleas_check()
		var capped: bool = not town_roads.pleas.has(free) and town_plea(gpos(WPlaces.spos(free))).is_empty()
		day += WTownRoads.PLEA_WEEK
		town_roads._pleas_check()
		var again: bool = town_roads.pleas.has(free)
		# Nor does another land, within PLEA_GAP days of that
		var other := ""
		for k in WPlaces.SETTLEMENTS:
			if land_at(gpos(WPlaces.spos(k))) != land and not town_roads.beacon_keeps(k):
				other = k
				break
		var gap_ok := true
		if other != "":
			visited[other] = true
			town_roads.safety[other] = 10
			town_roads._pleas_check()
			gap_ok = not town_roads.pleas.has(other)
			day += WTownRoads.PLEA_GAP
			town_roads._pleas_check()
			gap_ok = gap_ok and town_roads.pleas.has(other)
			visited.erase(other)
			town_roads.pleas.erase(other)
		day = day0
		# A town not come to sends none
		var unseen := ""
		for k in WPlaces.SETTLEMENTS:
			if not visited.has(k) and land_at(gpos(WPlaces.spos(k))) != land:
				unseen = k
				break
		var quiet := true
		if unseen != "":
			town_roads.safety[unseen] = 5
			town_roads.pleas.clear()
			town_roads.plea_day.clear()
			town_roads._pleas_check()
			quiet = not town_roads.pleas.has(unseen)
		pleas_ok = sent and what_now and saved and spot_ok and risen and paid and capped and again and gap_ok and quiet
		bits.append("pleas town=%s sent=%s what_now=%s saved=%s spot=%s risen=%s paid=%s capped=%s again=%s gap=%s quiet=%s" % [free, sent, what_now, saved, spot_ok, risen, paid, capped, again, gap_ok, quiet])
		bits.append("held town=%s floor=%s" % [held, floor_ok])
	else:
		bits.append("pleas no_free_town")
	town_roads.pleas.clear()
	town_roads.plea_day.clear()
	town_roads.safety = s0
	visited = v0
	lit = lit0
	var all_ok: bool = hob_ok and floor_ok and pleas_ok
	for b in bits:
		print("PACE6 " + b)
	print("PACE6 hob=%s floor=%s pleas=%s" % [hob_ok, floor_ok, pleas_ok])
	print("PACE6 all=%s" % all_ok)
	get_tree().quit()


## The late road's own (0.39): the Still Star raised by Lens Camp in three tales, the Mouth's three heralds on the
## Far Shores and Brynja's tales of their names, and the Lay of the Ninth at the lip.
func debug_late7() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var bits: Array = []
	var ml0 = flags.get("most_lit", null)
	var lit0: Array = lit.duplicate()
	var night0: bool = night
	# 1. The Still Star: its spot, its tales and how it rises
	var star_ok := false
	if still_star and still_star.placed():
		var c := WPlaces.spos("lenscamp")
		var d := still_star.site.distance_to(c)
		var spot_ok: bool = d >= WStillStar.FROM - 0.1 and d <= WStillStar.TO + 0.1 and not terrain.is_water(still_star.site.x, still_star.site.y, 0.0)
		var p0 := Vector2(still_star.site)
		still_star.plan()
		var same: bool = still_star.site == p0
		quests.offers.erase("lenscamp")
		flags["most_lit"] = 5
		quests.offer_stories()
		var waits: bool = not quests.offers_from("corra").any(func(o): return o.get("story", "") == "star1")
		flags["done_corra1"] = true
		flags["most_lit"] = 6
		quests.offer_stories()
		var s1: Array = quests.offers_from("corra").filter(func(o): return o.get("story", "") == "star1")
		var opens: bool = s1.size() == 1 and not "{A" in str(s1[0].pitch) and not "{A" in str(s1[0].steps)
		var gated: bool = not quests.offers_from("corra").any(func(o): return o.get("story", "") == "star3")
		# It rises with the tales
		var built := []
		for n in 4:
			for k in WStillStar.TALES.size():
				if k < n:
					flags["done_" + WStillStar.TALES[k]] = true
				else:
					flags.erase("done_" + WStillStar.TALES[k])
			still_star._t = 0.0
			still_star.local_tick(0.1)
			built.append(0 if not is_instance_valid(still_star._node) else still_star._node.get_child_count())
		var rises: bool = built[0] == 0 and built[1] > 0 and built[2] > built[1] - 6 and built[3] > built[2]
		# Its first night: the drowned come up for it, and ten held till dawn finish the watch
		flags["done_star2"] = true
		flags["most_lit"] = 8
		quests.quests["story_star3"] = quests._story_offer("star3")
		quests.quests.story_star3.state = "active"
		quests.quests.story_star3.stage = 1   # (the lamp's iron brought)
		var tq: Dictionary = quests.quests.story_star3
		var tgt = quests.target_of(tq)
		var aims: bool = tgt is Vector3 and Vector2(tgt.x, tgt.z).distance_to(still_star.site) < 1.0
		var pp := player.global_position
		player.place(gpos(still_star.site) + Vector3(6, 2, 0), 0.0)
		night = true
		isle_folk._wave_t = 0.0
		isle_folk.host_tick(1.0)
		var waves: bool = enemies.any(func(e): return is_instance_valid(e) and e.has_meta("hold") and e.global_position.distance_to(gpos(still_star.site)) < 30.0)
		for k in 10:
			quests.on_event("kill", {"pos": gpos(still_star.site) + Vector3(5, 0, 0)})
		quests.on_event("dawn", {})
		var held: bool = int(tq.stage) == 2
		night = night0
		player.place(pp, 0.0)
		for e in enemies:
			if is_instance_valid(e) and e.has_meta("hold"):
				e.die(false)
		quests.quests.erase("story_star3")
		for sid in WStillStar.TALES:
			flags.erase("done_" + sid)
		flags.erase("done_corra1")
		quests.offers.erase("lenscamp")
		star_ok = spot_ok and same and waits and opens and gated and rises and aims and waves and held
		bits.append("star spot=%s (%.0f m) same=%s waits=%s opens=%s gated=%s built=%s aims=%s waves=%s held=%s" % [spot_ok, d, same, waits, opens, gated, built, aims, waves, held])
	else:
		bits.append("star none")
		star_ok = not WPlaces.SETTLEMENTS.has("lenscamp") or not people.has("corra")
	# 2. The heralds: they walk from the seventh fire, move on, rise, fall, and leave their plates
	var her_ok := false
	if heralds and WHeralds.HERALDS.keys().all(func(b): return heralds.ready_for(b)):
		flags["most_lit"] = 6
		var not_yet: bool = not heralds.out()
		flags["most_lit"] = WHeralds.FIRES
		var walks: bool = heralds.out()
		var day0 := day
		var moves := false
		var on_shore := true
		for b in WHeralds.HERALDS:
			var s0: Vector2 = heralds.spot(b)
			on_shore = on_shore and str(terrain.isle_at(s0.x, s0.y, 1.0).get("key", "")) == str(WHeralds.HERALDS[b].land) and s0 == heralds.spot(b)
			for sb in shrine_bowls:
				if str(sb.land) == str(WHeralds.HERALDS[b].land) and heralds._places(str(sb.land)).size() >= WHeralds.ROUND_MIN:
					on_shore = on_shore and s0.distance_to(Vector2(sb.pos.x, sb.pos.z)) < WHeralds.ROUND + 12.0
			for k in 12:
				day = day0 + k * WHeralds.ROAM_DAYS
				if heralds.spot(b) != s0:
					moves = true
			day = day0
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var marked: bool = heralds._marks.size() == WHeralds.HERALDS.size()
		# Keeper tales: offered at the seventh fire, the lay only when all three plates hang
		quests.offers.erase("hearthholm")
		quests.offer_stories()
		var told: bool = ["keeper_frost", "keeper_sun", "keeper_steppe"].all(func(sid): return quests.offers_from("brynja").any(func(o): return o.get("story", "") == sid))
		var no_lay: bool = not quests.offers_from("brynja").any(func(o): return o.get("story", "") == "lay1")
		# The bell-keeper rises as one comes near, and falls
		var b := "herald_frost"
		quests.quests["story_keeper_frost"] = quests._story_offer("keeper_frost")
		quests.quests.story_keeper_frost.state = "active"
		var kq: Dictionary = quests.quests.story_keeper_frost
		var kt = quests.target_of(kq)
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var south: bool = heralds._south and Vector2(people.brynja.pos.x, people.brynja.pos.z).distance_to(WPlaces.spos(WHeralds.SOUTH)) < 60.0
		var aims: bool = kt is Vector3 and Vector2(kt.x, kt.z).distance_to(heralds.spot(b)) < 1.0
		var pp := player.global_position
		player.place(gpos(heralds.spot(b)) + Vector3(20, 2, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
		heralds.host_tick(1.0)
		var e = heralds.beasts.get(b)
		var rose: bool = e != null and is_instance_valid(e) and e.variant == b and str(e.get_meta("tale", "")) == b
		var sn0 := satchel_next
		var plate0 := inv.count("plate_ebbe")
		if rose:
			e.hurt(999999.0, Vector3.FORWARD)
			await get_tree().create_timer(0.6).timeout
			heralds.host_tick(1.0)
			await get_tree().create_timer(0.3).timeout
		var fell: bool = flags.has("tale_felled_" + b) and satchel_next > sn0 and int(kq.stage) == 1
		heralds.host_tick(1.0)
		var stays: bool = not heralds.beasts.has(b)
		heralds.local_tick(0.0)
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var unmarked: bool = not heralds._marks.has(b) and heralds._marks.size() == WHeralds.HERALDS.size() - 1
		inv.add("plate_ebbe", 1)
		var asks: bool = quests.talk_options("brynja").any(func(o): return "Ebbe" in str(o[0]))
		var talk_south = quests.target_of({"steps": kq.steps, "stage": 1})
		south = south and talk_south is Vector3 and Vector2(talk_south.x, talk_south.z).distance_to(WPlaces.spos(WHeralds.SOUTH)) < 60.0
		player.place(pp, 0.0)
		quests.quests.erase("story_keeper_frost")
		inv.take("plate_ebbe", inv.count("plate_ebbe") - plate0)
		# The lay, once all three hang; the flame bears a smother more with Brynja on the lip
		flags["done_keeper_frost"] = true
		flags["done_keeper_sun"] = true
		quests.offer_stories()
		var lay_waits: bool = not quests.offers_from("brynja").any(func(o): return o.get("story", "") == "lay1")
		flags["done_keeper_steppe"] = true
		quests.offer_stories()
		var lay_opens: bool = quests.offers_from("brynja").any(func(o): return o.get("story", "") == "lay1")
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var post: bool = is_instance_valid(heralds._post)
		var three: int = finale.most_smothers() if finale else -1
		flags[WHeralds.LIP_FLAG] = true
		var four: int = finale.most_smothers() if finale else -1
		# A tale's fire lit already: the lay's last step passes by itself
		quests.quests["story_lay1"] = quests._story_offer("lay1")
		quests.quests.story_lay1.state = "active"
		quests.quests.story_lay1.stage = (quests.quests.story_lay1.steps as Array).size() - 1   # (its fire)
		if not 8 in lit:
			lit.append(8)
		quests._place_things("story_lay1")
		var lay_done: bool = str(quests.quests.story_lay1.state) == "done"
		quests.quests.erase("story_lay1")
		for f in ["done_keeper_frost", "done_keeper_sun", "done_keeper_steppe", "tale_felled_" + b, WHeralds.LIP_FLAG]:
			flags.erase(f)
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var home: bool = not heralds._south and Vector2(people.brynja.pos.x, people.brynja.pos.z).distance_to(WPlaces.spos("hearthholm")) < 60.0
		quests.offers.erase("hearthholm")
		her_ok = not_yet and walks and moves and on_shore and marked and told and no_lay and aims and rose and fell and stays and unmarked and asks \
			and lay_waits and lay_opens and post and three == WMouth.SMOTHERS and four == WMouth.SMOTHERS + WMouth.LAY_SMOTHERS and lay_done and south and home
		bits.append("heralds not_yet=%s walks=%s moves=%s on_shore=%s marked=%s told=%s no_lay=%s aims=%s rose=%s fell=%s stays=%s unmarked=%s asks=%s" % [
			not_yet, walks, moves, on_shore, marked, told, no_lay, aims, rose, fell, stays, unmarked, asks])
		bits.append("lay waits=%s opens=%s post=%s smothers=%d->%d done=%s south=%s home=%s" % [lay_waits, lay_opens, post, three, four, lay_done, south, home])
	else:
		bits.append("heralds none")
	lit = lit0
	if ml0 == null:
		flags.erase("most_lit")
	else:
		flags["most_lit"] = ml0
	# 3. The world dump carries them (the road bot reads it)
	var dump_ok: bool = WIsleFolk.tale_ready(self, "keeper_frost") == (heralds != null and heralds.ready_for("herald_frost"))
	var all_ok: bool = star_ok and her_ok and dump_ok
	for bt in bits:
		print("LATE7 " + bt)
	print("LATE7 star=%s heralds=%s ready=%s" % [star_ok, her_ok, dump_ok])
	print("LATE7 all=%s" % all_ok)
	get_tree().quit()


## Testing aid: the late road's ninth part (0.40). 1. The three bowls are kept three ways: the Sun Bowl only by day,
## its carry lost when the dust wall comes over the coal, the Horn Bowl's herd gone into the mound if not ridden down;
## a lost trial gives its oil back and keeps nothing; an older world's bowls (flags) stay kept. 2. The bowl tale's
## choice: told to the helper, the bowl is fed (no oil to keep it again) and the helper's town remembers. 3. Sigrun's
## word: the three shores step stands before the eighth count, points at a shore not yet set foot on, passes once all
## three are known, and older saves come to it (or keep the count they were at). 4. The Lay's choice of where the
## keepers' names hang, and the post that shows it. 5. The lighthouses: five lanes, five twists, each pair alike.
func debug_late9() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(6)
	var bits: Array = []
	var flags0: Dictionary = flags.duplicate(true)
	var lit0: Array = lit.duplicate()
	var vis0: Dictionary = visited.duplicate(true)
	var pp := player.global_position
	# 1. The bowls' trials
	var kinds_ok: bool = WBowls.trial("frost") == "hold" and WBowls.trial("sun") == "carry" and WBowls.trial("steppe") == "chase" \
		and WBowls.BOWLS.values().all(func(b): return str(b.get("move", "")) != "" and str(b.get("move_text", "")) != "")
	var sun := shrine_bowl("sun")
	var stp := shrine_bowl("steppe")
	var bowls_ok := false
	if not sun.is_empty() and not stp.is_empty() and not trials.carry_goal("sun").is_empty():
		for land in ["sun", "steppe"]:
			for f in ["shrine_", "bowlcoal_", "trial_", "bowlfed_"]:
				flags.erase(f + land)
		for b in shrine_bowls:
			_shrine_bowl_show(b)
		var goal_d: float = Vector2(sun.pos.x, sun.pos.z).distance_to(Vector2(trials.carry_goal("sun")[1].x, trials.carry_goal("sun")[1].z))
		var prompts: bool = "carry its coal to" in str((sun.area as Area3D).get_meta("prompt", "")) and "ride down the herd" in str((stp.area as Area3D).get_meta("prompt", ""))
		# The Sun Bowl will not take oil at night (the oil stays in the pack)
		player.place(sun.pos + Vector3(3, 0.6, 3), 0.0)
		await get_tree().create_timer(0.4).timeout
		inv.take("oil", inv.count("oil"))
		inv.add("oil", 1)
		night = true
		_shrine_bowl_used(sun)
		await get_tree().create_timer(0.3).timeout
		var by_day: bool = not trials.active("sun") and inv.count("oil") == 1
		night = false
		# Begun and left to stand at the bowl: the wall comes over the coal, the oil comes back, nothing is kept
		_shrine_bowl_used(sun)
		await get_tree().create_timer(0.3).timeout
		var carried: bool = trials.active("sun") and inv.count("oil") == 0 and str(trials.runs.sun.kind) == "carry"
		var hint_goal: bool = trials.goal_name("sun") in str(coal_hint(sun)[0])
		var to_goal = trial_target("sun")
		var aims: bool = to_goal is Vector3 and (to_goal as Vector3).distance_to(trials.runs.sun.goal) < 1.0
		for k in 20:
			if not trials.active("sun"):
				break
			trials.host_tick(3.0)
			await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		var caught: bool = not trials.active("sun") and inv.count("oil") == 1 and not flags.has("trial_sun") and not flags.has("bowlcoal_sun")
		_clear_near(sun.pos, 200.0)
		# The Horn Bowl: the herd runs (faster than a runner), and goes into the mound if nobody rides it down
		player.place(stp.pos + Vector3(3, 0.6, 3), 0.0)
		await get_tree().create_timer(0.4).timeout
		_shrine_bowl_used(stp)
		await get_tree().create_timer(0.3).timeout
		var ran: bool = trials.active("steppe") and inv.count("oil") == 0 and WBowls.HERD_SPEED > player.run_speed
		var h0: Vector3 = trials.herd_pos("steppe")
		trials.host_tick(1.0)
		var moves: bool = trials.herd_pos("steppe").distance_to(h0) > 4.0 and trial_target("steppe") is Vector3
		var herd_hint: bool = "herd" in str(coal_hint(stp)[0])
		for k in 30:
			if not trials.active("steppe"):
				break
			trials.host_tick(10.0)
			await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		var lost: bool = not trials.active("steppe") and inv.count("oil") == 1 and not flags.has("trial_steppe")
		_clear_near(stp.pos, 300.0)
		# An older world: its bowls kept the old way (the flags) stay kept, and a bowl tale at its trial passes
		flags["trial_steppe"] = true
		flags["shrine_steppe"] = true
		_shrine_bowl_show(stp)
		var again: bool = "again" in str((stp.area as Area3D).get_meta("prompt", ""))
		quests.quests["story_bowl_steppe"] = quests._story_offer("bowl_steppe")
		quests.quests.story_bowl_steppe.state = "active"
		quests.quests.story_bowl_steppe.stage = 1
		quests._place_things("story_bowl_steppe")
		var old_ok: bool = again and int(quests.quests.story_bowl_steppe.stage) == 2
		# 2. The tale's choice: told to the helper, the bowl is fed and the helper's town remembers
		var q: Dictionary = quests.quests.story_bowl_steppe
		var yeva_rep := int(rep.get("hornring", 0))
		var oil0 := inv.count("oil")
		var helper_says := ""
		var teller_offers: bool = quests.talk_options("ileana").size() > 0
		for o in quests.talk_options("yeva"):
			helper_says = str(o[1].call())
		await get_tree().create_timer(0.5).timeout
		var fed: bool = flags.has("bowlfed_steppe") and not flags.has("bowlkeep_steppe") and int(rep.get("hornring", 0)) >= yeva_rep + 4 \
			and inv.count("oil") == oil0 + 2 and str(q.state) == "done" and helper_says.length() > 80 and teller_offers
		_shrine_bowl_show(stp)
		var fed_prompt: bool = "no oil wanted" in str((stp.area as Area3D).get_meta("prompt", ""))
		inv.take("oil", inv.count("oil"))
		_shrine_bowl_used(stp)
		await get_tree().create_timer(0.3).timeout
		var free: bool = trials.active("steppe") and fed_prompt
		trials._end("steppe", false, "x")
		await get_tree().create_timer(0.3).timeout
		var no_refund: bool = inv.count("oil") == 0
		_clear_near(stp.pos, 300.0)
		quests.quests.erase("story_bowl_steppe")
		bowls_ok = kinds_ok and prompts and by_day and carried and hint_goal and aims and caught and ran and moves and herd_hint and lost and old_ok and fed and free and no_refund
		bits.append("bowls kinds=%s prompts=%s by_day=%s carried=%s hint=%s aims=%s caught=%s goal=%s(%.0f m) ran=%s moves=%s herd_hint=%s lost=%s old=%s fed=%s free=%s no_refund=%s" % [
			kinds_ok, prompts, by_day, carried, hint_goal, aims, caught, trials.goal_name("sun"), goal_d, ran, moves, herd_hint, lost, old_ok, fed, free, no_refund])
	else:
		bits.append("bowls none")
		bowls_ok = kinds_ok
	player.place(pp, 0.0)
	await get_tree().create_timer(0.3).timeout
	# 3. Sigrun's word: the three shores before the eighth
	var steps: Array = WQuests.MAIN.map(func(x): return str(x.t))
	var si: int = steps.find("shores")
	var placed: bool = si > 0 and str(WQuests.MAIN[si - 1].get("who", "")) == "sigrun" and str(WQuests.MAIN[si + 1].t) == "count" and int(WQuests.MAIN[si + 1].n) == 8 \
		and "three shores" in str(WQuests.MAIN[si - 1].say) and WQuests.MAIN_V == 4
	var remap: bool = WQuests._main_moved(si - 1, 3) == si - 1 and WQuests._main_moved(si, 3) == si + 1 and WQuests._main_moved(si + 1, 4) == si + 1
	var mq: Dictionary = quests.quests.main
	var mq0: Dictionary = mq.duplicate(true)
	lit.clear()
	for i in 7:
		lit.append(i)
	for land in WQuests.SHORES:
		visited.erase("isle_" + land)
	visited["isle_frost"] = true
	mq.stage = si
	mq.state = "active"
	quests._place_things("main")
	var waits: bool = int(mq.stage) == si and "1 / 3" in quests.step_text(mq) and quests.next_hint(mq).begins_with("Next: ")
	var st = quests.target_of(mq)
	var near_shore: bool = st is Vector3 and str(terrain.isle_at(st.x, st.z, 1.2).get("key", "")) in ["sun", "steppe"]
	quests.on_event("move", {"pos": player.global_position})
	await get_tree().create_timer(0.3).timeout
	var stays: bool = int(mq.stage) == si
	visited["isle_sun"] = true
	visited["isle_steppe"] = true
	quests.on_event("move", {"pos": player.global_position})
	await get_tree().create_timer(0.5).timeout
	var passed: bool = int(mq.stage) == si + 1
	# Eight lit before the shores: the step has had its day, and the count it comes to passes too
	for land in WQuests.SHORES:
		visited.erase("isle_" + land)
	mq.stage = si
	lit.append(7)
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var eighth: bool = int(mq.stage) >= si + 2
	var words: bool = WQuests.SHORES.all(func(l): return str(WBowls.of(l).get("shore_word", "")).length() > 60)
	quests.quests.main = mq0
	lit = lit0.duplicate()
	visited = vis0
	var shores_ok: bool = placed and remap and waits and near_shore and stays and passed and eighth and words
	bits.append("shores step=%d placed=%s remap=%s waits=%s near=%s stays=%s passed=%s eighth=%s words=%s" % [si, placed, remap, waits, near_shore, stays, passed, eighth, words])
	# 4. The Lay's choice: the names at Corvin's gate, or home to Hearthholm
	var lay_ok := false
	if heralds and people.has("brynja") and people.has("corvin"):
		var ls: Array = WQuests.STORIES.lay1.steps
		var ci: int = ls.map(func(x): return str(x.t)).find("choose")
		var whos: Array = (ls[ci].opts as Array).map(func(o): return str(o.who)) if ci >= 0 else []
		var shaped: bool = ci == 1 and str(ls[ls.size() - 1].t) == "kindle" and whos == ["corvin", "brynja"]
		quests.quests["story_lay1"] = quests._story_offer("lay1")
		var lq: Dictionary = quests.quests.story_lay1
		lq.state = "active"
		lq.stage = ci
		var g0 := int(rep.get("gallowmere", 0))
		var bo0 := inv.count("beacon_oil")
		for o in quests.talk_options("corvin"):
			o[1].call()
		await get_tree().create_timer(0.5).timeout
		var at_gate: bool = flags.has("names_gallowmere") and int(rep.get("gallowmere", 0)) >= g0 + 4 and inv.count("beacon_oil") == bo0 + 1 and int(lq.stage) == ci + 1
		# The post stays at the gate once she has gone home (the road done); the other choice takes it home with her
		for f in ["done_keeper_frost", "done_keeper_sun", "done_keeper_steppe", "done_main"]:
			flags[f] = true
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var stays_post: bool = heralds.post_stays() and is_instance_valid(heralds._post) and Vector2(heralds._post.global_position.x, heralds._post.global_position.z).distance_to(WPlaces.spos(WHeralds.SOUTH)) < 60.0
		flags.erase("names_gallowmere")
		flags["names_hearthholm"] = true
		heralds._t = 0.0
		heralds.local_tick(0.1)
		var goes_home: bool = not heralds.post_stays() and is_instance_valid(heralds._post) and Vector2(heralds._post.global_position.x, heralds._post.global_position.z).distance_to(WPlaces.spos("hearthholm")) < 60.0
		quests.quests.erase("story_lay1")
		quests.offers.erase("hearthholm")
		lay_ok = shaped and at_gate and stays_post and goes_home
		bits.append("lay shaped=%s at_gate=%s stays=%s home=%s" % [shaped, at_gate, stays_post, goes_home])
	else:
		bits.append("lay none")
	flags = flags0.duplicate(true)
	heralds._t = 0.0
	heralds.local_tick(0.1)
	# 5. The lighthouses: five lanes, five twists, each pair alike
	var lights_ok := false
	if lights and not lights.houses.is_empty():
		var by_lane := {}
		for i in lights.houses.size():
			var lane: String = lights.houses[i].lane
			if not by_lane.has(lane):
				by_lane[lane] = []
			by_lane[lane].append(str(lights.twist(i).kind))
		var kinds := {}
		var pairs := true
		for lane in by_lane:
			pairs = pairs and (by_lane[lane] as Array).size() == 2 and by_lane[lane][0] == by_lane[lane][1]
			kinds[by_lane[lane][0]] = true
		var five: bool = by_lane.size() == 5 and kinds.size() == 5
		var find_kind := func(k: String, nth: int) -> int:
			for i in lights.houses.size():
				if str(lights.twist(i).kind) == k and lights.pair_index(i) == nth:
					return i
			return -1
		for i in lights.houses.size():
			flags.erase("house_%d" % i)
			flags.erase("wreck_%d" % i)
		lights.refresh()
		# Lens: one lamp of oil, one of glass
		var l0: int = find_kind.call("lens", 0)
		var l1: int = find_kind.call("lens", 1)
		var lens: bool = l0 >= 0 and l1 >= 0 and lights.cost(l0)[0][0] == "oil" and lights.cost(l1)[0][0] == "lens_glass"
		# Wreck: refused until the barge is stripped, then it takes one oil
		var wi: int = find_kind.call("wreck", 0)
		inv.take("oil", inv.count("oil"))
		inv.add("oil", 3)
		lights._touched(wi)
		await get_tree().create_timer(0.3).timeout
		var refused: bool = not lights._holding.has(wi) and "Strip" in str(lights.houses[wi].area.get_meta("prompt", ""))
		var steel0 := inv.count("dome_steel")
		_rq_house_wreck(Net.me(), wi)
		await get_tree().create_timer(0.4).timeout
		var stripped: bool = lights.stripped(wi) and inv.count("dome_steel") == steel0 + 2
		lights._touched(wi)
		await get_tree().create_timer(0.4).timeout
		var wreck: bool = refused and stripped and lights._holding.has(wi) and inv.count("oil") == 2
		lights._holding.erase(wi)
		# Fog: the lamp gutters; trimmed it holds, untrimmed it loses ground
		var fi: int = find_kind.call("fog", 0)
		lights.start(Net.me(), fi)
		await get_tree().create_timer(0.3).timeout
		var tw: Dictionary = lights.twist(fi)
		for k in int(tw.every):
			lights._fog_tick(fi)
		await get_tree().create_timer(0.2).timeout
		var gutters: bool = lights.guttering.has(fi) and "Trim" in str(lights.houses[fi].area.get_meta("prompt", ""))
		lights._touched(fi)
		await get_tree().create_timer(0.3).timeout
		var trimmed: bool = not lights.guttering.has(fi)
		var h0 := float(lights._holding[fi])
		for k in int(tw.every) + int(tw.trim) + 1:
			lights._fog_tick(fi)
		await get_tree().create_timer(0.2).timeout
		var lost_ground: bool = float(lights._holding[fi]) >= h0 + float(tw.lost) - 0.1
		var env := Environment.new()
		player.place(lights.houses[fi].pos + Vector3(0, 2.0, 3.5), 0.0)
		await get_tree().create_timer(0.3).timeout
		lights.apply_env(env)
		var foggy: bool = env.fog_density >= 0.02
		lights._holding.erase(fi)
		lights._trim.erase(fi)
		var fog: bool = gutters and trimmed and lost_ground and foggy
		# Eels by day, the drowned by night; the grey horses on the Steppe lane
		var ei: int = find_kind.call("eels", 0)
		night = false
		var day_w: Array = lights.wave_kinds(ei, 0)
		night = true
		var night_w: Array = lights.wave_kinds(ei, 0)
		night = false
		var eels: bool = day_w.filter(func(k): return k == "weed_eel").size() >= 3 and night_w.filter(func(k): return k == "weed_eel").size() <= 1
		var horses: bool = "nykur" in lights.wave_kinds(find_kind.call("horses", 0), 1)
		var lines: bool = WLights.TWISTS.values().all(func(t): return str(t.line).length() > 40)
		for i in lights.houses.size():
			flags.erase("house_%d" % i)
			flags.erase("wreck_%d" % i)
		lights.refresh()
		player.place(pp, 0.0)
		lights_ok = five and pairs and lens and wreck and fog and eels and horses and lines
		bits.append("lights lanes=%d kinds=%s pairs=%s lens=%s wreck=%s(refused=%s stripped=%s) fog=%s(gutters=%s trimmed=%s lost=%s foggy=%s) eels=%s horses=%s lines=%s" % [
			by_lane.size(), kinds.keys(), pairs, lens, wreck, refused, stripped, fog, gutters, trimmed, lost_ground, foggy, eels, horses, lines])
	else:
		bits.append("lights none")
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and (e.has_meta("house") or e.has_meta("trial")):
			e.die(false)
	flags = flags0
	lit = lit0
	for bt in bits:
		print("LATE9 " + bt)
	print("LATE9 bowls=%s shores=%s lay=%s lights=%s" % [bowls_ok, shores_ok, lay_ok, lights_ok])
	print("LATE9 all=%s" % (bowls_ok and shores_ok and lay_ok and lights_ok))
	get_tree().quit()


## Testing aid: the late road's pace (0.41). Sigrun's three shores no longer hold the eighth fire back: 1. a shore
## counts once sailed in close under it (seen from the deck), as well as once set foot on; 2. a fitting heart in the
## pack passes the step, and the shores not yet seen stay on the eighth's count as goals (and are still counted from
## the deck); 3. the step's words and Sigrun's say tell of both; the step list is as it was (MAIN_V 4: no remap, older
## saves as they were); 4. a respawn never picks a visited mark that is not a town.
func debug_pace10() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(6)
	var bits: Array = []
	var lit0: Array = lit.duplicate()
	var vis0: Dictionary = visited.duplicate(true)
	var pp := player.global_position
	var steps: Array = WQuests.MAIN.map(func(x): return str(x.t))
	var si: int = steps.find("shores")
	var say: String = str(WQuests.MAIN[si - 1].get("say", ""))
	var words: bool = si > 0 and WQuests.MAIN_V == 4 and WQuests.MAIN_INSERTS.size() == 3 and "from the deck" in say and "take it" in say \
		and "sail in close" in str(WQuests.MAIN[si].text) and "heart" in str(WQuests.MAIN[si].text) and str(WQuests.MAIN[si + 1].t) == "count"
	bits.append("words step=%d ok=%s" % [si, words])
	# 1. From the deck: a point at sea close in under the Sunward Reach
	var mq: Dictionary = quests.quests.main
	var mq0: Dictionary = mq.duplicate(true)
	lit.clear()
	for i in 7:
		lit.append(i)
	for land in WQuests.SHORES:
		visited.erase("isle_" + land)
		visited.erase("shore_seen_" + land)
	visited["isle_frost"] = true
	for h in HEARTS:
		inv.take(h, inv.count(h))
	mq.stage = si
	mq.state = "active"
	var sea_ok := false
	var sea_at := Vector3.INF
	var il: Dictionary = {}
	for x in terrain.isles:
		if str(x.key) == "sun":
			il = x
	if not il.is_empty():
		for a in 72:
			for k in [1.08, 1.15, 1.22]:
				var c: Vector2 = il.c + Vector2.from_angle(a * TAU / 72.0) * float(il.r) * k
				if sea_at == Vector3.INF and terrain.is_water(c.x, c.y, 0.5) and str(terrain.isle_at(c.x, c.y, WQuests.SHORE_SEA).get("key", "")) == "sun":
					sea_at = Vector3(c.x, WIsles.SEA_Y, c.y)
	var far_off := false
	var deck := false
	var stays := false
	if sea_at != Vector3.INF:
		# Out at sea far from any shore: nothing counts
		quests.on_event("move", {"pos": Vector3(il.c.x, WIsles.SEA_Y, il.c.y) + Vector3(float(il.r) * 3.0, 0, 0)})
		far_off = not visited.has("shore_seen_sun")
		quests.on_event("move", {"pos": sea_at})
		await get_tree().create_timer(0.5).timeout
		deck = visited.has("shore_seen_sun") and not visited.has("isle_sun") and not quests.shores_left().has("sun") and "2 / 3" in quests.step_text(mq)
		stays = int(mq.stage) == si   # the Pale Steppe not yet looked on
		sea_ok = far_off and deck and stays
		bits.append("deck at=(%.0f, %.0f) far_off=%s seen=%s stays=%s" % [sea_at.x, sea_at.z, far_off, deck, stays])
	else:
		bits.append("deck none")
		sea_ok = il.is_empty()
	# 2. A heart in the pack: the step passes, and the steppe stays as a goal on the count
	visited.erase("shore_seen_sun")
	inv.add("heart_steppe", 1)
	quests.on_event("move", {"pos": pp})
	await get_tree().create_timer(0.5).timeout
	var passed: bool = int(mq.stage) == si + 1
	var goals: bool = "Still to look on, for Sigrun" in quests.step_text(mq) and "the Pale Steppe" in quests.step_text(mq) and "the Sunward Reach" in quests.step_text(mq)
	var still_counts := true
	if sea_at != Vector3.INF:
		quests.on_event("move", {"pos": sea_at})
		await get_tree().create_timer(0.2).timeout
		still_counts = visited.has("shore_seen_sun") and not "the Sunward Reach" in quests.step_text(mq)
	# ... and on a load (the host's _place_things) too
	mq.stage = si
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var on_load: bool = int(mq.stage) == si + 1
	inv.take("heart_steppe", 1)
	# Without a heart and with a shore left, the step waits as before
	mq.stage = si
	visited.erase("shore_seen_sun")
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var waits: bool = int(mq.stage) == si
	# A near isle's heart does not fit the eighth bowl in a new world: it does not pass the step
	inv.add("heart_quiet", 1)
	quests._place_things("main")
	await get_tree().create_timer(0.3).timeout
	var near_no: bool = flags.has("near_heart_ok") or int(mq.stage) == si
	inv.take("heart_quiet", 1)
	var heart_ok: bool = passed and goals and still_counts and on_load and waits and near_no
	bits.append("heart passed=%s goals=%s still_counts=%s on_load=%s waits=%s near=%s" % [passed, goals, still_counts, on_load, waits, near_no])
	quests.quests.main = mq0
	lit = lit0.duplicate()
	# 4. A respawn picks towns only
	visited = {"isle_frost": true, "shore_seen_sun": true, "cinderwick": true}
	var bed0 = bedroll
	bedroll = null
	player.place(gpos(WPlaces.spos("cinderwick")) + Vector3(2000, 0, 2000), 0.0)
	var rp := respawn_point()
	var spawn_ok: bool = Vector2(rp.x, rp.z).distance_to(WPlaces.spos("cinderwick")) < 10.0
	bedroll = bed0
	visited = vis0
	player.place(pp, 0.0)
	bits.append("spawn=%s" % spawn_ok)
	for bt in bits:
		print("PACE10 " + bt)
	print("PACE10 all=%s" % (words and sea_ok and heart_ok and spawn_ok))
	get_tree().quit()


## Testing aid: content review 3 fixes. 1. Wanted notices go by a way (WWanted.WAYS): a town's first stands;
## the others are drawn from the seed; a Far Shore town with a bowl puts the Ninth's man up fourth (of the herald's
## crew); a walking one has two spots by two ruins and is at the second on odd days; a night one rises only after
## dark; a robber's cart stands while its notice is up; each way's take and claim lines are filled; from seven fires
## a home town's notice goes by the keeping's rules; an older notice with no way stands, and a way lives through a
## save. 2. Ruin happenings on the far ruins: a far ruin may have one, its nest is of the land's forms, its cache
## holds the land's stuff, its squatter speaks of the land; the waste's squatters talk of the road from eight fires.
## 3. Roaming events: three lines per kind and land; a second own event on each shore with a bowl (the crew follow
## once their foes are down, the mirror's striders come when one comes near, the thieves run a ring until caught).
func debug_wanted11() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	_debug_room(6)
	var bits: Array = []
	var pp := player.global_position
	var was_turned := flags.has("turned")
	flags["turned"] = true
	var lit0: Array = lit.duplicate()
	var flags0: Dictionary = flags.duplicate(true)
	# 1. The ways, over every town's notices
	var ways := {}
	var firsts := true
	var walks_ok := true
	var ninth_ok := true
	var walk_ex := {}
	var walk_town := ""
	var robber_ex := {}
	var robber_town := ""
	var night_ex := {}
	var night_town := ""
	for k in WPlaces.SETTLEMENTS:
		for n in WWanted.CAP + WWanted.KEEP_CAP:
			var nt: Dictionary = wanted.notice_for(k, n, 2)
			if nt.is_empty():
				continue
			var way := str(nt.get("way", ""))
			ways[way] = int(ways.get(way, 0)) + 1
			if n == 0 and way != "stands":
				firsts = false
			var shore := str(WPlaces.SETTLEMENTS[k].get("shore", ""))
			if n == WWanted.NINTH_N and shore != "" and not WBowls.of(shore).is_empty():
				ninth_ok = ninth_ok and way == "ninth" and str(nt.name).ends_with("the Ninth's Man") and str(nt.form) in WWanted.ninth_crew(shore) and bool(nt.get("keeping", false))
			if way == "walks":
				var a3: Vector3 = nt.pos
				var b3: Vector3 = nt.get("pos_b", Vector3.INF)
				var d := Vector2(a3.x, a3.z).distance_to(Vector2(b3.x, b3.z))
				walks_ok = walks_ok and d >= WWanted.WALK_APART.x and d <= WWanted.WALK_APART.y and str(nt.ruin_a) != str(nt.ruin_b)
				if walk_ex.is_empty():
					walk_ex = nt
					walk_town = k
			elif way == "robber" and robber_ex.is_empty() and shore == "":
				robber_ex = nt
				robber_town = k
			elif way == "night" and night_ex.is_empty() and shore == "":
				night_ex = nt
				night_town = k
	var all_ways: bool = ways.has("stands") and ways.has("walks") and ways.has("night") and ways.has("robber") and ways.has("ninth")
	bits.append("ways=%s firsts=%s walks=%s ninth=%s" % [ways, firsts, walks_ok, ninth_ok])
	# Where a walking one is, by the day
	var where_ok := false
	if not walk_ex.is_empty():
		var d0 := day
		day = 4
		var at_a: bool = wanted.where(walk_ex) == walk_ex.pos
		day = 5
		var at_b: bool = wanted.where(walk_ex) == walk_ex.pos_b
		day = d0
		var ring: Vector3 = wanted.shown_at(walk_ex)
		var mid := Vector2(walk_ex.pos.x + walk_ex.pos_b.x, walk_ex.pos.z + walk_ex.pos_b.z) * 0.5
		where_ok = at_a and at_b and Vector2(ring.x, ring.z).distance_to(mid) < 0.5
	bits.append("where=%s" % where_ok)
	# The lines: every way's take and claim filled, none left with a {word}
	var lines_ok := true
	for way: String in ["walks", "night", "robber", "ninth"]:
		lines_ok = lines_ok and (WWanted.TAKE[way] as Array).size() >= 2 and (WWanted.CLAIM[way] as Array).size() >= 2
	var ex_list: Array = [[walk_town, walk_ex], [robber_town, robber_ex], [night_town, night_ex]]
	var nk := "hearthholm"
	var nn: Dictionary = wanted.notice_for(nk, WWanted.NINTH_N, 2)
	ex_list.append([nk, nn])
	for pair: Array in ex_list:
		var c: Dictionary = pair[1]
		if c.is_empty():
			lines_ok = false
			continue
		for t: String in (WWanted.TAKE[str(c.way)] as Array) + (WWanted.CLAIM[str(c.way)] as Array):
			var f: String = wanted._fill(t, str(pair[0]), c)
			lines_ok = lines_ok and f != "" and not "{" in f and (str(c.name) in f or not "{name}" in t)
	var robber_said := ""
	if not robber_ex.is_empty():
		robber_said = wanted._fill(str(WWanted.TAKE.robber[0]), robber_town, robber_ex)
		lines_ok = lines_ok and str(robber_ex.thing) in robber_said and str(robber_ex.owner) in robber_said
	bits.append("lines=%s" % lines_ok)
	# A night one keeps to its hole by day, and rises after dark
	var night_rise := false
	if not night_ex.is_empty():
		wanted.from_data({})
		var nc: Dictionary = night_ex.duplicate(true)
		wanted.rec(night_town).cur = nc
		var np: Vector3 = nc.pos
		player.place(Vector3(np.x + 30, terrain.height_at(np.x + 30, np.z) + 1.0, np.z), 0.0)
		await get_tree().create_timer(0.3).timeout
		wanted._spawn_t.erase(night_town)
		wanted.host_tick(1.0)
		var by_day: bool = wanted._foe.get(night_town) == null
		night = true
		wanted._spawn_t.erase(night_town)
		wanted.host_tick(1.0)
		var e = wanted._foe.get(night_town)
		var by_night: bool = e != null and is_instance_valid(e)
		if by_night and e.is_alive():
			e.die(false)
		night = false
		night_rise = by_day and by_night
	bits.append("night=%s" % night_rise)
	# A robber's cart stands while its notice is up, and goes when it is slain
	var cart_ok := false
	if not robber_ex.is_empty():
		wanted.from_data({})
		wanted.rec(robber_town).cur = robber_ex.duplicate(true)
		wanted.sync()
		var up: bool = wanted._carts.has(robber_town) and is_instance_valid(wanted._carts[robber_town][0])
		var cart_node: Node3D = wanted._carts[robber_town][0] if up else null
		wanted._name_token(robber_town)
		var tok_text: bool = str(robber_ex.thing) in str(Items.dyn[WWanted.token_of(robber_town, int(robber_ex.n))].text)
		wanted.cur(robber_town).slain = true
		wanted.sync()
		await get_tree().process_frame
		cart_ok = up and tok_text and not wanted._carts.has(robber_town) and not is_instance_valid(cart_node)
	bits.append("cart=%s" % cart_ok)
	# From seven fires a home town's notice goes by the keeping's rules; a shore town's does not
	var late_ok := false
	var hk := "cinderwick"
	var early: Dictionary = wanted.notice_for(hk, 1, 2)
	var late: Dictionary = wanted.notice_for(hk, 1, WWanted.LATE_FIRES)
	var shore_late: Dictionary = wanted.notice_for(nk, 1, WWanted.LATE_FIRES)
	if not early.is_empty() and not late.is_empty():
		late_ok = not early.get("keeping", false) and late.get("keeping", false) and int(late.tier) >= WWanted.KEEP_TIER \
			and (shore_late.is_empty() or not shore_late.get("keeping", false) or str(shore_late.way) == "ninth")
	bits.append("late=%s" % late_ok)
	# An older notice (no way) stands; a way lives through a save
	var old_ok := false
	wanted.from_data({})
	if walk_town == hk:
		hk = "gallowmere"
	var oc: Dictionary = wanted.notice_for(hk, 0, 2).duplicate(true)
	for key: String in ["way", "pos_b", "ruin_a", "ruin_b", "thing", "owner"]:
		oc.erase(key)
	wanted.rec(hk).cur = oc
	var oldpanel: Array = wanted.panel_lines(hk)
	old_ok = wanted.where(oc) == oc.pos and WWanted.way_word(oc) == "" and oldpanel.size() == 1 and not ", " + "walks" in str(oldpanel[0][0])
	if not walk_ex.is_empty():
		wanted.rec(walk_town).cur = walk_ex.duplicate(true)
	var wd: Dictionary = str_to_var(var_to_str(world_data()))
	wanted.from_data({})
	wanted.from_data(wd.get("wanted", {}))
	var kept: bool = walk_ex.is_empty() or (str(wanted.cur(walk_town).get("way", "")) == "walks" and wanted.cur(walk_town).get("pos_b") is Vector3)
	old_ok = old_ok and kept and str(wanted.cur(hk).get("way", "stands")) == "stands"
	wanted.from_data({})
	bits.append("old=%s kept=%s" % [old_ok, kept])
	var wanted_ok: bool = all_ways and firsts and walks_ok and ninth_ok and where_ok and lines_ok and night_rise and cart_ok and late_ok and old_ok
	# 2. Ruin happenings on the far ruins
	var far_r: Array = ruins.filter(func(r): return str(r.get("far", "")) == "frost" and WRuinEvents.fits(r))
	var fits_ok: bool = not far_r.is_empty() and not WRuinEvents.fits({"kind": "keep", "id": "x", "pos": Vector3.ZERO}) \
		and ruins.filter(func(r): return r.has("rare")).all(func(r): return not WRuinEvents.fits(r))
	var rolled := 0
	var nest_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	if not far_r.is_empty():
		var fr: Dictionary = far_r[0]
		for i in 40:
			var kd: String = ruin_events.roll(fr, 5, false, rng)
			if kd != "":
				rolled += 1
				ruin_events.end(str(fr.id), false)
		for i in 20:
			var fk: String = ruin_events.far_nest_foe(fr.pos, 5, rng)
			nest_ok = nest_ok and (forms_at(fr.pos).has(fk) or fk in WRuinEvents.NEST_FOES) and not fk in WRuinEvents.NEST_NOT
	for e in enemies:
		if is_instance_valid(e) and e.is_alive():
			e.die(false)
	var stuff_ok: bool = WRuinEvents.gives("cache", 4, rng, "ice_iron").any(func(x): return x[0] == "ice_iron") \
		and not WRuinEvents.gives("squatter", 4, rng, "ice_iron").any(func(x): return x[0] == "ice_iron")
	var said_ok: bool = WRuinEvents.SQUATTER_LANDS.size() == 5 and WRuinEvents.SQUATTER_LANDS.values().all(func(l): return (l as Array).size() >= 6) \
		and ruin_events.squatter_lines("frost") == WRuinEvents.SQUATTER_LANDS.frost
	lit = [0]
	flags.erase("most_lit")
	var early_lines: Array = ruin_events.squatter_lines("")
	for i in WRuinEvents.LATE_FIRES:
		if not i in lit:
			lit.append(i)
	var late_lines: Array = ruin_events.squatter_lines("")
	said_ok = said_ok and early_lines == WRuinEvents.SQUATTER and WRuinEvents.SQUATTER_LATE.all(func(l): return l in late_lines)
	# A squatter set down on the Frostmark speaks of it
	var land_ok := false
	if not far_r.is_empty():
		var at: Vector3 = (far_r[0].pos as Vector3) + Vector3(8, 0, 0)
		at.y = terrain.height_at(at.x, at.z)
		_w_ruin_event("w11_sq", "squatter", at, 4, 5)
		land_ok = str(ruin_events.active.get("w11_sq", {}).get("land", "")) == "frost" and ruin_events.squatter_line("w11_sq") in WRuinEvents.SQUATTER_LANDS.frost
		ruin_events.end("w11_sq", false)
	lit = lit0.duplicate()
	var ruin_ok: bool = fits_ok and rolled >= 3 and rolled <= 30 and nest_ok and stuff_ok and said_ok and land_ok
	bits.append("ruins fits=%s rolled=%d/40 nest=%s stuff=%s said=%s land=%s" % [fits_ok, rolled, nest_ok, stuff_ok, said_ok, land_ok])
	# 3. Roaming events: lines, and the three new ones
	var says_ok := true
	for k in WEvents.KINDS:
		var by: Dictionary = WEvents.SAYS.get(k, {})
		if by.has("any"):
			says_ok = says_ok and (by.any as Array).size() >= 3
		else:
			for l: String in ["waste", "frost", "sun", "steppe", "quiet", "domes"]:
				says_ok = says_ok and (by.get(l, []) as Array).size() >= 3
	var own_ok: bool = ["frost", "sun", "steppe"].all(func(l): return (WEvents.OWN[l] as Array).size() == 2)
	for id in events.active.keys():
		shared("_w_event_end", [id, false, -1])
	var spot: Vector3 = player.global_position + Vector3(40, 0, 0)
	spot.y = terrain.height_at(spot.x, spot.z)
	# The crew: down until their foes are, then they follow
	_w_event_start(951, "crew", spot)
	var ce: Dictionary = events.active.get(951, {})
	var crew_ok := false
	if not ce.is_empty():
		ce.foes = []
		var g0 = _spawn_one("rime_walker", spot, 6.0, 10.0, true)
		if g0:
			g0.set_physics_process(false)
			ce.foes.append(g0)
		var f0: Node3D = ce.crew[0]
		var still0 := f0.global_position
		player.place(spot + Vector3(12, 1.0, 0), 0.0)
		await get_tree().create_timer(0.4).timeout
		var stayed: bool = ce.foes.is_empty() or f0.global_position.distance_to(still0) < 0.1
		for f in ce.foes:
			if is_instance_valid(f) and f.is_alive():
				f.die(false)
		events.host_tick(1.0)
		await get_tree().create_timer(1.0).timeout
		var walked: bool = ce.get("follow", false) and f0.global_position.distance_to(still0) > 2.0
		crew_ok = stayed and walked and (ce.crew as Array).size() == 2
	shared("_w_event_end", [951, false, -1])
	# The mirror: striders when one comes near
	_w_event_start(952, "mirror", spot)
	var me2: Dictionary = events.active.get(952, {})
	var mirror_ok := false
	if not me2.is_empty():
		me2.foes = []
		player.place(spot + Vector3(80, 1.0, 0), 0.0)
		await get_tree().process_frame
		events.host_tick(1.0)
		var quiet: bool = me2.foes.is_empty()
		player.place(spot + Vector3(10, 1.0, 0), 0.0)
		await get_tree().process_frame
		events.host_tick(1.0)
		mirror_ok = quiet and me2.get("sprung", false) and me2.foes.size() > 0 and me2.has("flash")
	shared("_w_event_end", [952, false, -1])
	for e in enemies:
		if is_instance_valid(e) and e.is_alive():
			e.die(false)
	# The thieves: they run their ring; ride close and they turn
	_w_event_start(953, "thieves", spot)
	var te: Dictionary = events.active.get(953, {})
	var thieves_ok := false
	if not te.is_empty():
		te.foes = []
		var p0: Vector3 = te.pos
		await get_tree().create_timer(0.5).timeout
		var ran: bool = (te.pos as Vector3).distance_to(p0) > 1.0 and absf(Vector2(te.pos.x, te.pos.z).distance_to(Vector2(spot.x, spot.z)) - WEvents.THIEF_RING) < 1.0
		for i in int(WBowls.HERD_CATCH_SECS) + 1:
			player.place((te.pos as Vector3) + Vector3(0, 1.0, 0), 0.0)
			await get_tree().process_frame
			events.host_tick(1.0)
		await get_tree().process_frame
		thieves_ok = ran and te.get("caught", false) and te.foes.size() > 0
	shared("_w_event_end", [953, false, -1])
	for e in enemies:
		if is_instance_valid(e) and e.is_alive():
			e.die(false)
	var ev_ok: bool = says_ok and own_ok and crew_ok and mirror_ok and thieves_ok
	bits.append("events says=%s own=%s crew=%s mirror=%s thieves=%s" % [says_ok, own_ok, crew_ok, mirror_ok, thieves_ok])
	flags = flags0
	if not was_turned:
		flags.erase("turned")
	player.place(pp, 0.0)
	for bt in bits:
		print("WANTED11 " + bt)
	print("WANTED11 wanted=%s ruins=%s events=%s" % [wanted_ok, ruin_ok, ev_ok])
	print("WANTED11 all=%s" % (wanted_ok and ruin_ok and ev_ok))
	get_tree().quit()


## Testing aid (review 3): night themes by land and the Far Host at eight fires; the waste stirs at eight fires;
## the rebuilding begins with the bowls; the plate grind's named heaps; the settlers' favours.
func debug_nights11() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	var bits: Array = []
	var lit0: Array = lit.duplicate()
	var flags0: Dictionary = flags.duplicate(true)
	# 3. Nights by land
	var own := true
	for k in NIGHT_THEMES:
		for f in NIGHT_THEMES[k].get("forms", []):
			if _form_spec(str(f)).is_empty():
				own = false
	var land_ok := true
	for land: String in FAR_SHORE_LANDS:
		var mine := ""
		for k in NIGHT_THEMES:
			if str(NIGHT_THEMES[k].get("land", "")) == land:
				mine = k
		var met := 0
		for n in range(3, 200):
			var th := night_theme_for(n, land)
			if th == mine:
				met += 1
			if th != mine and th != "" and not th in BASE_NIGHTS:
				land_ok = false
			if night_theme_for(n, "ash") == mine:
				land_ok = false
		if met == 0:
			land_ok = false
	var home_met := 0
	var home_ok := true
	var same_plain := true
	for n in range(3, 120):
		var th := night_theme_for(n, "ash")
		if th in HOME_NIGHTS:
			home_met += 1
			if n < HOME_FROM or n > HOME_TO:
				home_ok = false
		if night_theme_for(n, "frost") in HOME_NIGHTS or night_theme_for(n, "sea") in HOME_NIGHTS:
			home_ok = false
		if (th == "") != (night_theme_for(n, "sea") == "") or not night_theme_for(n, "sea") in BASE_NIGHTS + [""]:
			same_plain = false
	home_ok = home_ok and home_met > 0
	# Where they send their own: a shore's night on its shore only
	var frost_at := Vector3.INF
	for il in terrain.isles:
		if il.key == "frost":
			frost_at = gpos(terrain.isle_heart(il))
	night_theme = "rime"
	var on_shore: bool = frost_at == Vector3.INF or theme_forms_at(frost_at).has("rime_walker")
	var off_shore: bool = theme_forms_at(gpos(WPlaces.spos("gallowmere")) + Vector3(300, 0, 0)).is_empty()
	night_theme = "bell"
	var home_far: Vector3 = Vector3.INF
	for k in 80:
		var q := Vector3(cos(k * 0.7), 0, sin(k * 0.7)) * (500.0 + k * 10.0)
		if tier_at(q) >= 2 and BIOME_FORMS.has(land_at(q)) and not gentle_at(q):
			home_far = q
			break
	var bell_home: bool = home_far != Vector3.INF and theme_forms_at(home_far).has("dirge_howler") and theme_forms_at(gpos(WPlaces.start)).is_empty()
	night_theme = ""
	var themes_ok: bool = own and land_ok and home_ok and same_plain and on_shore and off_shore and bell_home
	bits.append("themes own=%s land=%s home=%s/%d plain=%s shore=%s/%s bell=%s" % [own, land_ok, home_ok, home_met, same_plain, on_shore, off_shore, bell_home])
	# The Far Host at eight fires, the Iron Host at seven
	lit = range(7)
	var h7 := great_host()
	lit = range(8)
	var h8 := great_host()
	var host_ok: bool = h7 == "iron" and h8 == "far"
	bits.append("host seven=%s eight=%s" % [h7, h8])
	# 5. The waste stirs at eight fires: by night only, each dark bowl's shore's forms; a burnt bowl's go home
	var waste_at := Vector3.INF
	for k in 120:
		var q := Vector3(cos(k * 0.5), 0, sin(k * 0.5)) * (700.0 + k * 8.0)
		if tier_at(q) >= 3 and land_at(q) != "sea" and terrain.isle_at(q.x, q.z, 1.3).is_empty() and settlement_at(q, 40.0) == "" and not gentle_at(q):
			waste_at = q
			break
	for land: String in FAR_SHORE_LANDS:
		flags.erase("shrine_" + land)
	flags.erase("second_vow")
	flags.erase("ending")
	night = true
	var stirs: bool = forms_at(waste_at).has("geyser_wight") and forms_at(waste_at).has("herd_ghost")
	flags["shrine_frost"] = true
	var home_goes: bool = not forms_at(waste_at).has("geyser_wight") and forms_at(waste_at).has("herd_ghost")
	night = false
	var by_day: bool = not forms_at(waste_at).has("herd_ghost")
	night = true
	lit = range(7)
	var seven: bool = not forms_at(waste_at).has("herd_ghost")
	var roam7 := roam_chance()
	lit = range(8)
	var roam8 := roam_chance()
	night = false
	var stir_ok: bool = waste_at != Vector3.INF and stirs and home_goes and by_day and seven and roam7 == 0.0 and is_equal_approx(roam8, ROAM_STIR)
	bits.append("stir at=%s stirs=%s home=%s day=%s seven=%s roam=%.2f/%.2f" % [waste_at != Vector3.INF, stirs, home_goes, by_day, seven, roam7, roam8])
	# 6. The rebuilding begins with the bowls: a burnt bowl's towns raise a house before the page, its walls of the
	# shore's goods; no other town builds yet
	var vis0: Dictionary = visited.duplicate(true)
	for k in WPlaces.SETTLEMENTS:
		flags.erase("rebuilt_" + k)
	flags.erase("bowl_next")
	flags.erase("after_day")
	for land: String in FAR_SHORE_LANDS:
		flags.erase("shrine_" + land)
	for k in WPlaces.SETTLEMENTS:
		visited[k] = true
	afterward._host_t = 0.0
	afterward.host_tick(1.0)
	var none_yet: bool = WPlaces.SETTLEMENTS.keys().all(func(k): return afterward.stage(k) == 0)
	flags["shrine_frost"] = true
	afterward._host_t = 0.0
	afterward.host_tick(1.0)
	var fb: Array = WBowls.of("frost").towns
	var first: String = fb.filter(func(k): return afterward.stage(k) == 1).front() if fb.any(func(k): return afterward.stage(k) == 1) else ""
	var only_shore: bool = WPlaces.SETTLEMENTS.keys().all(func(k): return afterward.stage(k) == 0 or k in fb)
	var waits: bool = int(flags.get("bowl_next", 0)) == day + WAfter.REBUILD_DAYS and not flags.has("after_day")
	afterward._host_t = 0.0
	afterward.host_tick(1.0)
	var waited: bool = WPlaces.SETTLEMENTS.keys().filter(func(k): return afterward.stage(k) > 0).size() == 1
	var goods: bool = first != "" and str(afterward.stage_def(first, 2).item) == "ice_iron" and str(afterward.stage_def("cinderwick", 2).item) == "stone"
	var goal_ok := false
	if first != "":
		var ag: Dictionary = afterward.goal(gpos(WPlaces.spos(first)))
		goal_ok = str(ag.get("title", "")).contains(WPlaces.place_name(first))
	var rebuild_ok: bool = none_yet and first != "" and only_shore and waits and waited and goods and goal_ok
	bits.append("rebuild none=%s first=%s shore=%s waits=%s/%s goods=%s goal=%s" % [none_yet, first, only_shore, waits, waited, goods, goal_ok])
	visited = vis0
	# 2. The plate grind's heaps: named in Hal's words, a guard of their own, the heap given once, a goal while wanted
	var both: bool = heaps.at.has("salt") and heaps.at.has("obsidian")
	var hr: Dictionary = heaps.ruin("salt")
	var o2: Dictionary = quests._story_offer("smith2")
	var named: bool = not hr.is_empty() and str(hr.name) in str(o2.pitch) and str(hr.name) in str(o2.steps[0].text) and not "{heap_" in str(o2) \
		and not "{heap_" in str(quests._story_offer("smith1"))
	var guarded := false
	var given := false
	var once := false
	var goal_on := false
	var goal_off := false
	if not hr.is_empty():
		var cid: String = str(hr.id) + "_0"
		flags.erase("heap_salt")
		var q0 = quests.quests.get("story_smith2")
		var qa: Dictionary = o2.duplicate(true)
		qa.state = "active"
		quests.quests["story_smith2"] = qa
		goal_on = str(heaps.goal(hr.pos).get("title", "")).begins_with("The salt heap")
		var a0 := alive_count()
		guarded = heaps.guard(hr, 1) and alive_count() > a0
		containers.erase(cid)
		_rq_open(Net.me(), cid)
		var bag := Inventory.new(14)
		bag.from_data(containers.get(cid, []))
		var n1 := bag.count("salt_crystal")
		given = n1 >= 6 and flags.has("heap_salt")
		_rq_open(Net.me(), cid)
		bag.from_data(containers.get(cid, []))
		once = bag.count("salt_crystal") == n1 and not heaps.guard(hr, 1)
		goal_off = heaps.goal(hr.pos).is_empty() or not str(heaps.goal(hr.pos).get("title", "")).begins_with("The salt heap")
		if q0 == null:
			quests.quests.erase("story_smith2")
		else:
			quests.quests["story_smith2"] = q0
		for e in enemies:
			if is_instance_valid(e) and e.is_alive():
				e.die(false)
	var heaps_ok: bool = both and named and guarded and given and once and goal_on and goal_off
	bits.append("heaps both=%s at=%s named=%s guard=%s given=%s once=%s goal=%s/%s" % [both, hr.get("name", "-"), named, guarded, given, once, goal_on, goal_off])
	# 7. Settlers' favours: asked at the first dawn, once a world; the salt-digger's pick at the salt heap, a frame in a
	# caravan wreck; brought to the chest, paid at dawn; kept in a save
	var c: Vector3 = player.global_position + Vector3(14, 0, 6)
	for kind_off in [["campfire", Vector3.ZERO], ["chest", Vector3(3, 0, 3)]]:
		builder._rq_build(1, kind_off[0], gpos(Vector2(c.x + kind_off[1].x, c.z + kind_off[1].z)), 0.0)
	await get_tree().create_timer(0.5).timeout
	var fire := -1
	for pid in pieces:
		if pieces[pid].kind == "campfire" and pieces[pid].pos.distance_to(c) < 3.0:
			fire = pid
	var fav_ok := false
	if fire >= 0:
		inv.add("wood", 10)
		add_wood(fire)
		var list0: Array = settlers.list.duplicate(true)
		for j in WSettlers.JOBS:
			flags.erase("favour_" + j)
			flags.erase("favour_done_" + j)
		flags.erase("favour_found_salter_pick")
		flags.erase("favour_found_revolver_frame")
		flags.erase("heap_salt")
		settlers.add({"id": 951, "fire": fire, "job": "salter", "name": "Oda", "seed": 1, "want": ["tar", 999]})
		settlers.add({"id": 952, "fire": fire, "job": "scavenger", "name": "Ivo", "seed": 2, "want": ["tar", 999]})
		var none_before: bool = not settlers.favour_open("salter")
		settlers.host_dawn(0.0)
		var asked: bool = settlers.favour_open("salter") and settlers.favour_open("scavenger") and flags.has("favour_salter")
		var told: bool = "{" not in settler_ask() and "<dir" not in settler_ask() and settler_ask().contains("asks a favour")
		var points: bool = heaps.wanted_now("salt")
		var pick := false
		if not hr.is_empty():
			var hc: String = str(hr.id) + "_0"
			containers.erase(hc)
			_rq_open(Net.me(), hc)
			var hb := Inventory.new(14)
			hb.from_data(containers.get(hc, []))
			pick = hb.count("salter_pick") == 1
		var frame := false
		for cid in crates:
			if str(crates[cid].table) == "caravan":
				containers.erase(cid)
				_rq_open(Net.me(), cid)
				var fb2 := Inventory.new(14)
				fb2.from_data(containers.get(cid, []))
				frame = fb2.count("revolver_frame") == 1
				break
		var kept_data: Array = JSON.parse_string(JSON.stringify(settlers.to_data()))
		var kept: bool = kept_data.any(func(x): return int(x.id) == 951 and x.get("favour") is Array)
		var ch: String = settlers.chests_at(fire)[0] if not settlers.chests_at(fire).is_empty() else ""
		var paid := false
		var once_only := false
		if ch != "":
			var f0 := _cont_count(ch, "fittings_fine")
			settlers._put([ch], "salter_pick", 1)
			settlers.host_dawn(0.0)
			paid = _cont_count(ch, "salter_pick") == 0 and _cont_count(ch, "fittings_fine") == f0 + 1 and flags.has("favour_done_salter") and not settlers.favour_open("salter")
			settlers.host_dawn(0.0)
			once_only = not settlers.favour_open("salter")
		var old_save: bool = true
		settlers.from_data([{"id": 953, "fire": fire, "job": "hunter", "name": "Rook", "seed": 3}])
		old_save = not settlers.favour_open("hunter") and settlers.list.size() == 1
		settlers.from_data(list0)
		fav_ok = none_before and asked and told and points and pick and frame and kept and paid and once_only and old_save
		bits.append("favours asked=%s told=%s points=%s pick=%s frame=%s kept=%s paid=%s once=%s old=%s" % [asked, told, points, pick, frame, kept, paid, once_only, old_save])
	else:
		bits.append("favours no fire")
	lit = lit0.duplicate()
	flags = flags0
	for bt in bits:
		print("NIGHTS11 " + bt)
	print("NIGHTS11 all=%s" % (themes_ok and host_ok and stir_ok and rebuild_ok and heaps_ok and fav_ok))
	get_tree().quit()


## Testing aid (call=debug_worldmap): writes the waste's ground (height, land, water on a 16 m grid) and where
## its towns, beacons, ruins, keeps and roads stand, as JSON to $MAP_OUT, for drawing a map outside the game.
func debug_worldmap() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var n := 256
	var step := WPlaces.SIZE / n
	var hs := PackedFloat32Array()
	var bs := PackedStringArray()
	var ws := PackedByteArray()
	for j in n:
		for i in n:
			var x := -WPlaces.HALF + (i + 0.5) * step
			var z := -WPlaces.HALF + (j + 0.5) * step
			hs.append(terrain.height_at(x, z))
			bs.append(land_at(Vector3(x, 0, z)))
			ws.append(1 if terrain.is_water(x, z) else 0)
	var towns := {}
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.on_shore(k):
			continue
		var p := WPlaces.spos(k)
		towns[k] = [p.x, p.y, WPlaces.SETTLEMENTS[k].radius, WPlaces.SETTLEMENTS[k].name]
	var bea: Array = []
	for i in 9:
		bea.append([WPlaces.bpos(i).x, WPlaces.bpos(i).y])
	var ru: Array = []
	for r in ruins:
		if not r.has("isle"):
			ru.append([r.pos.x, r.pos.z, str(r.kind)])
	var rd: Array = []
	for road in WPlaces.roads:
		var pts: Array = []
		for q in road[2]:
			pts.append([q.x, q.y])
		rd.append(pts)
	var out := {"n": n, "half": WPlaces.HALF, "h": Array(hs), "land": Array(bs), "water": Array(ws), "towns": towns,
		"beacons": bea, "ruins": ru, "roads": rd, "start": [WPlaces.start.x, WPlaces.start.y], "seed": world_seed}
	var f := FileAccess.open(OS.get_environment("MAP_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("WORLDMAP written")
	get_tree().quit()


## Testing aid (call=debug_balance): how thick on the ground the waste's stores, ruins, crates and waysides are per
## square km of dry mainland, near the start and out past it, and how far apart the towns lie, to weigh a wide world
## against one of the old size (BRELM_GEN=4).
func debug_balance() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k: float = WPlaces.K
	var inner: float = 1000.0 * k
	var half: float = WPlaces.HALF
	var cells := [0, 0]
	var dry := [0, 0]
	var step := half / 60.0
	for j in 120:
		for i in 120:
			var x: float = -half + (i + 0.5) * step
			var z: float = -half + (j + 0.5) * step
			var b: int = 0 if maxf(absf(x), absf(z)) < inner else 1
			cells[b] += 1
			if terrain.height_at(x, z) > WIsles.SEA_Y + 1.0 and terrain.isle_at(x, z, 1.0).is_empty():
				dry[b] += 1
	var km2 := [float(dry[0]) * step * step / 1e6, float(dry[1]) * step * step / 1e6]
	var tally := {}
	var add := func(key: String, p: Vector3) -> void:
		if maxf(absf(p.x), absf(p.z)) > half or not terrain.isle_at(p.x, p.z, 1.0).is_empty():
			return
		if not tally.has(key):
			tally[key] = [0, 0]
		tally[key][0 if maxf(absf(p.x), absf(p.z)) < inner else 1] += 1
	for nd in nodes:
		add.call("nodes", nd.pos)
		add.call("node_" + str(nd.get("kind", "?")), nd.pos)
	for r in ruins:
		add.call("ruins", r.pos)
	for id in crates:
		var cp = crates[id].get("pos")
		if cp is Vector3:
			add.call("crates", cp)
	for ws in waysides:
		add.call("waysides", ws.pos)
	for l in lairs:
		add.call("lairs", l.pos)
	print("BALANCE gen=%d K=%.2f dry_km2 near=%.2f far=%.2f" % [world_gen, k, km2[0], km2[1]])
	var keys: Array = tally.keys()
	keys.sort()
	for key in keys:
		var t: Array = tally[key]
		print("BALANCE %s near=%d (%.1f/km2) far=%d (%.1f/km2)" % [key, t[0], t[0] / maxf(km2[0], 0.01), t[1], t[1] / maxf(km2[1], 0.01)])
	var towns: Array = []
	for key in WPlaces.SETTLEMENTS:
		towns.append(WPlaces.spos(key))
	var gaps: Array = []
	for t in towns:
		var best := INF
		for u in towns:
			if u != t:
				best = minf(best, (t as Vector2).distance_to(u))
		gaps.append(best)
	gaps.sort()
	print("BALANCE towns=%d nearest_gap median=%d min=%d" % [towns.size(), int(gaps[gaps.size() / 2]), int(gaps[0])])
	get_tree().quit()


## Testing aid (call=debug_city_view): looks over the city and along its streets, saved to $SHOT_OUT_<n>.png.
## $CITY_LOOKS picks some of them ("0,3,5"); the last is at dusk.
func debug_city_view() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k := town_build.city_key()
	var c := gpos(WPlaces.spos(k))
	clock = 10.5
	var at := func(p: Vector2, h: float) -> Vector3: return c + Vector3(p.x, terrain.height_at(c.x + p.x, c.z + p.y) - c.y + h, p.y)
	var ring := func(r: float, deg: float, h: float) -> Vector3: return at.call(Vector2.from_angle(deg_to_rad(deg)) * r, h)
	# [eye, look at, hour]
	var looks := [
		[c + Vector3(150, 120, 170), c + Vector3(0, 0, 10), 10.5],
		[ring.call(82.0, 20.0, 1.7), ring.call(82.0, 45.0, 2.5), 10.5],
		[at.call(Vector2(58, 2), 1.7), at.call(Vector2(76, -4), 1.5), 11.0],
		[ring.call(58.0, 150.0, 1.7), ring.call(58.0, 120.0, 3.0), 15.0],
		[ring.call(70.0, 100.0, 1.7), ring.call(70.0, 85.0, 2.0), 9.5],
		[at.call(Vector2(-12, -76), 1.7), at.call(Vector2(-26, -91), 6.0), 12.0],
		[at.call(Vector2(0, 75), 1.7), at.call(Vector2(0, 40), 6.0), 13.0],
		[c + Vector3(-60, 22, 130), c + Vector3(-30, 0, 50), 14.0],
		[ring.call(82.0, -60.0, 1.7), ring.call(82.0, -30.0, 2.5), 20.6],
	]
	var pick := OS.get_environment("CITY_LOOKS")
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000.0
	cam.fov = 70.0
	for i in looks.size():
		if pick != "" and not str(i) in pick.split(","):
			continue
		clock = float(looks[i][2])
		player.place(c + Vector3(0, 1.0, -300), 0.0)   # out of the picture
		cam.global_position = looks[i][0]
		cam.look_at(looks[i][1], Vector3.UP)
		cam.current = true
		await get_tree().create_timer(5.0).timeout
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("SHOT_OUT"), i])
		print("CITYVIEW %d" % i)
	get_tree().quit()


## Test: the talk menu (overhaul Phase 1). Every named person's menu fits the number keys at the top and in each
## group; a long menu folds its groups with what a tale waits on pinned first; Escape's way back leaves a group.
func debug_talkmenu() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var worst := 0
	var worst_who := ""
	var people_n := 0
	var bad := 0
	for pid in WPlaces.PEOPLE:
		ui.open_dialogue(pid)
		await get_tree().process_frame
		people_n += 1
		var top: int = ui._talk_keys.get_child_count() - 1
		if top > worst:
			worst = top
			worst_who = pid
		if top > ui.TALK_FLAT:
			bad += 1
		var m: Dictionary = ui.talk_menu()
		for g in ui.TALK_GROUPS:
			if m[g].size() > ui.TALK_FLAT:
				bad += 1
		ui.close_all()
	print("TALKMENU people=%d worst=%d (%s) over=%d" % [people_n, worst, worst_who, bad])
	# A crowded menu, made up: three tale asks, five works, four services, two talks, a trade
	ui.open_dialogue("maud")
	await get_tree().process_frame
	var f := func(): pass
	var fake := {"pinned": [["p1", f, ui.GOLD], ["p2", f, ui.GOLD], ["p3", f, ui.GOLD]],
		"work": [["w1", f, ui.PALE], ["w2", f, ui.PALE], ["w3", f, ui.PALE], ["w4", f, ui.PALE], ["w5", f, ui.PALE]],
		"services": [["s1", f, ui.GOLD], ["s2", f, ui.GOLD], ["s3", f, ui.GOLD], ["s4", f, ui.GOLD]],
		"talk": [["t1", f, ui.PALE], ["t2", f, ui.PALE]], "trade": [["Let us trade.", f, ui.PALE]]}
	var lines: Array = ui.talk_lines(fake)
	var words: Array = lines.map(func(l): return str(l[0]))
	var pinned_first: bool = words.slice(0, 3) == ["p1", "p2", "p3"]
	var folded: bool = words.size() == 7 and str(words[3]).begins_with("Work and notices  (5)") and str(words[5]).begins_with("Talk  (2)") and words[6] == "Let us trade."
	ui._talk_group = "work"
	var inside: int = ui.talk_lines(fake).size()
	ui._talk_group = ""
	# A short menu stays whole: Maud's own
	var maud_flat: bool = ui._talk_keys.get_child(ui._talk_keys.get_child_count() - 1).text == "Farewell."
	# Into a group and back out
	ui._talk_open("talk")
	await get_tree().process_frame
	var in_group: bool = ui._talk_head.visible and ui._talk_keys.get_child(ui._talk_keys.get_child_count() - 1).text == "Back."
	var back: bool = ui.talk_back() and ui._talk_group == "" and ui._panel_name == "talk"
	var not_again: bool = not ui.talk_back()
	print("TALKMENU fake pinned_first=%s folded=%s inside=%d flat=%s group=%s back=%s" % [pinned_first, folded, inside, maud_flat, in_group, back and not_again])
	ui.close_all()
	get_tree().quit()



## Test: towns are heard as they work (overhaul Phase 1). A little town by day has its own bed, the city its
## crowd, and a smith's forge is heard by them by day and falls quiet at night.
func debug_townsound() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	var vol := func(k: String) -> float: return float(_beds[k].volume_db)
	player.place(gpos(WPlaces.spos("cinderwick")) + Vector3(0, 0.5, 4), 0.0)
	await get_tree().create_timer(3.0).timeout
	var village_town: float = vol.call("village")
	var crowd_town: float = vol.call("crowd")
	player.place(gpos(WPlaces.spos("hesk")) + Vector3(0, 0.5, 40), 0.0)
	await get_tree().create_timer(3.0).timeout
	var crowd_city: float = vol.call("crowd")
	var village_city: float = vol.call("village")
	var smith_pid := ""
	for pid in people:
		if str(WPlaces.PEOPLE[pid].get("role", "")) == "smith" and not WPlaces.PEOPLE[pid].get("city", false):
			smith_pid = pid
			break
	player.place(people[smith_pid].pos + Vector3(3, 0.5, 3), 0.0)
	await get_tree().create_timer(2.0).timeout
	var forge_day: bool = _smithies.any(func(sm): return is_instance_valid(sm) and sm.playing)
	clock = 22.0
	night = true
	await get_tree().create_timer(2.0).timeout
	var forge_night: bool = _smithies.any(func(sm): return is_instance_valid(sm) and sm.playing)
	print("TOWNSOUND village town=%d city=%d crowd town=%d city=%d" % [village_town, village_city, crowd_town, crowd_city])
	print("TOWNSOUND smiths=%d forge day=%s night=%s (%s)" % [_smithies.size(), forge_day, forge_night, smith_pid])
	get_tree().quit()


## Testing aid (call=debug_uirule): the art bible's rule for the screens, checked on each one at the
## largest text size on a 16:9 screen. Each fits the screen, has a way out that says Close (or Back, or the
## player's own words in a talk or a story), and puts no more than nine choices on one list. The type
## sizes off the bible's five are counted too, for the type pass.
func debug_uirule() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	Game.ui_scale = Game.UI_SCALES.size() - 1
	Game.apply_display()
	await get_tree().process_frame
	var vr := get_viewport().get_visible_rect()
	var vp := Rect2(Vector2.ZERO, Vector2(vr.size.x, vr.size.x * 9.0 / 16.0))
	var scale_ok := [UiKit.TITLE, UiKit.HEAD, UiKit.BODY, UiKit.LABEL, UiKit.SMALL]
	var ways_out := ["Close", "✕  Close", "Back.", "Farewell.", "Back"]
	var screens := {
		"pack": func(): ui.open_inventory("pack"),
		"wear": func(): ui.open_inventory("wear"),
		"body": func():
			wounds.open = {"heavy:arm": 0.0, "break:leg": 0.0, "chest:trunk": 0.0, "knock:head": 60.0}
			inv.add("first_aid_kit", 1)
			for id in Inventory.KIT_ITEMS:
				inv.add(id, 2)
			ui.open_inventory("body"),
		"craft": func(): ui.open_inventory("craft"),
		"arms": func(): ui.open_inventory("arms"),
		"build": func(): ui.open_inventory("build"),
		"journal": func(): ui.open_journal(),
		"character": func(): ui.open_journal(); ui._jtab = "character"; ui._redraw(),
		"map": func(): ui.open_map(),
		"skills": func(): ui.open_skills(),
		"trade": func(): ui.open_trade(),
		"brew": func(): ui.open_brew(),
		"travel": func(): ui.open_travel(),
		"shelf": func(): ui.open_shelf(),
		"talk": func(): ui.open_dialogue("maud"),
	}
	var all_ok := true
	var off_total := 0
	for nm in screens:
		ui.close_all()
		screens[nm].call()
		for i in 3:
			await get_tree().process_frame
		if not ui.is_open():
			print("UIRULE %s did not open" % nm)
			continue
		var r: Rect2 = ui._frame.get_global_rect()
		var fits := r.size.x <= vp.size.x + 1.0 and r.size.y <= vp.size.y + 1.0
		var out := false
		var most := 0
		var lists: Dictionary = {}
		var off: Dictionary = {}
		for c in ui._frame.find_children("*", "Control", true, false):
			if not (c as Control).is_visible_in_tree():
				continue
			if c is Button and str((c as Button).text) in ways_out:
				out = true
			if c is Button and c.has_meta("action") and not str((c as Button).text) in ways_out:
				# A list counts its choices; a table (a grid) counts each row's, as each row is read on its own
				var par: Node = c.get_parent()
				var at: Variant = par
				if par is GridContainer:
					at = [par, c.get_index() / maxi((par as GridContainer).columns, 1)]
				lists[at] = int(lists.get(at, 0)) + 1
				most = maxi(most, lists[at])
			if c is Label or c is Button:
				var fs: int = (c as Control).get_theme_font_size("font_size")
				if not fs in scale_ok:
					off[fs] = int(off.get(fs, 0)) + 1
		var ok := fits and out and most <= 9
		all_ok = all_ok and ok
		off_total += off.size()
		var keys := off.keys()
		keys.sort()
		print("UIRULE %s fits=%s out=%s most=%d ok=%s off_scale=%s" % [nm, fits, out, most, ok, keys])
	ui.close_all()
	Game.ui_scale = 1
	Game.apply_display()
	print("UIRULE all=%s off_sizes=%d" % [all_ok, off_total])
	get_tree().quit()


## Test: the lost one of a "Finding <name>" quest is alive (WLost). Sat hunched where they hid, they get up and
## call out when the pilgrim comes near, and turn to face them; spoken to, the meeting goes three beats (a bandage
## binds a hurt ankle on the way); the last reply sends them home: the step passes, they say goodbye and walk off
## toward the giver's town, and pass from sight. Then they are home, near the one who asked, with words of their
## own. Every sort of being lost is had, and every line is filled in.
func debug_lostsoul() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var o: Dictionary = {}
	for t in 400:
		var k: String = WPlaces.SETTLEMENTS.keys()[t % WPlaces.SETTLEMENTS.size()]
		if WPlaces.on_shore(k):
			continue
		var c: Dictionary = quests._make_offer(k, r)
		if c.kind == "find":
			o = c
			break
	# The quest's id picks the sort: take one that is hurt, to see the bandage too
	var qid := ""
	for i in range(900, 1200):
		if WLost.sort_of("q%d" % i) == "hurt":
			qid = "q%d" % i
			break
	o.id = qid
	o.state = "active"
	quests.quests[qid] = o
	quests._place_things(qid)
	var lost = quests.finds.get(qid)
	var made: bool = lost is WLost and is_instance_valid(lost)
	await get_tree().create_timer(0.3).timeout
	var sat: bool = made and lost.fig.sit > 0.9 and not lost.seen
	# Far off: nothing. Near: they hear you, get up and turn to you
	var at: Vector3 = lost.global_position
	player.global_position = at + Vector3(10, 1, 0)
	await get_tree().create_timer(2.0).timeout
	var to: Vector3 = player.global_position - lost.global_position
	var facing: bool = absf(angle_difference(lost.rotation.y, atan2(to.x, to.z))) < 0.3
	var stood: bool = lost.seen and lost.fig.sit < 0.05 and is_instance_valid(lost._bubble)
	# Spoken to: three beats, the bandage on the second
	inv.add("bandage", 1)
	var band0 := inv.count("bandage")
	lost.talk()
	var open1: bool = ui._panel_name == "meet" and str(ui._meet.say).contains("breathing")
	(ui._meet.replies[0][1] as Callable).call()
	var two: Array = ui._meet.replies
	var offered_bind: bool = two.size() == 2 and str(two[1][0]).contains("bandage")
	(two[1][1] as Callable).call()
	var bound: bool = lost.bound and inv.count("bandage") == band0 - 1 and str(ui._meet.say).contains("Tighter") and lost.beat == 2
	var stage0 := int(quests.quests[qid].stage)
	(ui._meet.replies[0][1] as Callable).call()
	await get_tree().create_timer(0.5).timeout
	var passed: bool = int(quests.quests[qid].stage) == stage0 + 1 and ui._panel_name == "" and not quests.finds.has(qid)
	var going: bool = is_instance_valid(lost) and lost.leaving and lost.body.collision_layer == 0
	var bye_said: bool = is_instance_valid(lost) and is_instance_valid(lost._bubble) and lost._bubble.text.contains("Tell")
	var p0: Vector3 = lost.global_position
	await get_tree().create_timer(3.0).timeout
	var tp: Vector3 = lost.town_pos
	var walked: bool = is_instance_valid(lost) and Vector2(lost.global_position.x - tp.x, lost.global_position.z - tp.z).length() < Vector2(p0.x - tp.x, p0.z - tp.z).length() - 1.5 \
			and lost.fig.stride > 0.5
	# Out of sight, they are gone from the road
	player.global_position = at + Vector3(120, 1, 0)
	await get_tree().create_timer(0.5).timeout
	var gone: bool = not is_instance_valid(lost)
	# Home: near the one who asked, with their own words
	var home = quests.homes.get(qid)
	var giver_at: Vector3 = people[o.giver].pos if people.has(o.giver) else Vector3.INF
	var at_home: bool = home is WTownsfolk and is_instance_valid(home) and home.global_position.distance_to(giver_at) < 6.0 \
			and (home.lines as Array).size() == 4 and (home.lines as Array).all(func(l): return not str(l).contains("{"))
	# Every sort, every line filled
	var unfilled := 0
	var sorts := {}
	for i in 200:
		var id := "q%d" % i
		sorts[WLost.sort_of(id)] = true
		var f := WLost.fills_for(self, {"id": id, "giver": o.giver, "at": o.at}, {"name": "Coll"}, at)
		var wd: Dictionary = WLost.WORDS[WLost.sort_of(id)]
		var all: Array = [wd.hail, wd.bye] + wd.home
		for b in wd.beats:
			all += b
		for l in all:
			if WLost.fill(str(l), f).contains("{"):
				unfilled += 1
	print("LOSTSOUL made=%s sat=%s stood=%s facing=%s open=%s bind=%s/%s passed=%s going=%s bye=%s walked=%s gone=%s home=%s sorts=%d unfilled=%d" %
			[made, sat, stood, facing, open1, offered_bind, bound, passed, going, bye_said, walked, gone, at_home, sorts.size(), unfilled])
	get_tree().quit()


## Testing aid (under Xvfb, tools/shoot.sh): a portrait of everyone who speaks, each from three metres in front of
## them at midday, saved as user://shot_<i>.png, and their names in order (NPCSHOTS i name). The named people,
## a lost one of a "Finding" quest sat and stood, a squatter and the townsfolk of the first town.
func debug_npcshots() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 50.0
	cam.current = true
	player.visible = false
	hud.root.visible = false   # (the picture is of them, not of the screen's words)
	if hud.has_method("hide"):
		hud.hide()
	var subjects: Array = []
	for pid in people:
		var e: Dictionary = people[pid]
		if is_instance_valid(e.node):
			subjects.append([pid, e.node])
	# A lost one, sat and then stood
	var o := {"id": "q901", "kind": "find", "giver": "maud", "at": "cinderwick", "state": "active", "stage": 0, "have": 0,
		"title": "Finding Coll", "steps": [{"t": "find", "ruin": "", "name": "Coll", "text": "Find Coll at the test."}, {"t": "talk", "who": "maud", "text": "Return."}]}
	quests.quests[o.id] = o
	var lost := make_lost(o.id, people.maud.pos + Vector3(30, 0, 30), "Coll")
	quests.finds[o.id] = lost
	subjects.append(["lost_sat", lost])
	var folk: Array = get_tree().get_nodes_in_group("townsfolk")
	for i in mini(4, folk.size()):
		subjects.append(["townsfolk%d" % i, folk[i]])
	var i := 0
	for s in subjects:
		var n: Node3D = s[1]
		if not is_instance_valid(n):
			continue
		if n is WTownsfolk:
			n.set_process(false)
		var p := n.global_position
		var fwd := n.global_transform.basis.z.normalized()
		fwd.y = 0
		if fwd.length() < 0.1:
			fwd = Vector3(0, 0, 1)
		fwd = fwd.normalized()
		# From in front, or the nearest way round to it with nothing between the camera and their face
		for k in 8:
			var tf := fwd.rotated(Vector3.UP, [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI][k])
			if not WSteer.blocked(self, p + Vector3(0, 1.4, 0) + tf * 0.5, p + tf * 2.6 + Vector3(0, 1.4, 0)):
				fwd = tf
				break
		player.global_position = p + fwd * 12.0 + Vector3(0, 40, 0)   # (far enough that the lost one does not hear)
		cam.global_position = p + fwd * 2.6 + Vector3(0, 1.4, 0)
		cam.look_at(p + Vector3(0, 0.95, 0), Vector3.UP)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shot_%d.png" % i)
		print("NPCSHOTS %d %s" % [i, s[0]])
		i += 1
	# The lost one stood, having heard the pilgrim
	if is_instance_valid(lost):
		lost.seen = true
		await get_tree().create_timer(1.5).timeout
		var p2 := lost.global_position
		var f2 := lost.global_transform.basis.z.normalized()
		cam.global_position = p2 + f2 * 3.2 + Vector3(0, 1.4, 0)
		cam.look_at(p2 + Vector3(0, 0.95, 0), Vector3.UP)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://shot_%d.png" % i)
		print("NPCSHOTS %d lost_stood" % i)
	get_tree().quit()


## Test: the folk keep out of walls and each other (WSteer). A wall stood up in open ground: the way through it is
## shut and the way beside it open; a townsperson sent to the far side never walks into it; two walking at one
## another keep apart; the pilgrim cannot walk through one; a lost one walking home goes round it.
func debug_npcsteer() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var c: Vector3 = gpos(WPlaces.spos("cinderwick")) + Vector3(260, 0, 0)
	c.y = terrain.height_at(c.x, c.z)
	player.global_position = c + Vector3(0, 1, -12)
	# A wall 8 m long, 3 high, across the x axis at c
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.0, 3.0, 0.4)
	cs.shape = bs
	wall.add_child(cs)
	add_child(wall)
	wall.global_position = c + Vector3(0, 1.5, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var a := c + Vector3(0, 0, -5)
	var b := c + Vector3(0, 0, 5)
	var shut: bool = not WSteer.way_clear(self, a, b)
	var open: bool = WSteer.way_clear(self, a + Vector3(6, 0, 0), b + Vector3(6, 0, 0))
	var inside: bool = not WSteer.open_spot(self, c)
	# A townsperson told to go to the far side, again and again: never in the wall
	var f := WTownsfolk.new().setup(self, a, 0.5, 31)
	add_child(f)
	f.global_position = a
	var crossed := 0
	var t := 0.0
	while t < 12.0:
		if f._wait <= 0.0 and f._to.distance_to(b) > 1.0:
			f._to = b   # (as if it had chosen the far side, the way _pick does)
			f._probe_t = 0.0
		await get_tree().process_frame
		t += get_process_delta_time()
		var lp := f.global_position - c
		if absf(lp.x) < 4.0 and absf(lp.z) < 0.3:
			crossed += 1
	# Two walking at one another
	var g1 := WTownsfolk.new().setup(self, c + Vector3(12, 0, -4), 0.5, 41)
	var g2 := WTownsfolk.new().setup(self, c + Vector3(12, 0, 4), 0.5, 42)
	add_child(g1)
	add_child(g2)
	g1.global_position = c + Vector3(12, 0, -4)
	g2.global_position = c + Vector3(12.2, 0, 4)
	var closest := INF
	t = 0.0
	while t < 8.0:
		g1._wait = 0.0
		g2._wait = 0.0
		g1._to = c + Vector3(12.2, 0, 6)
		g2._to = c + Vector3(12, 0, -6)
		await get_tree().process_frame
		t += get_process_delta_time()
		closest = minf(closest, Vector2(g1.global_position.x - g2.global_position.x, g1.global_position.z - g2.global_position.z).length())
	var solid: bool = (g1._body.collision_layer & 1) == 1
	# A lost one sent home through the wall
	var o := {"id": "q902", "kind": "find", "giver": "maud", "at": "cinderwick", "state": "active", "stage": 0, "have": 0,
		"title": "Finding Coll", "steps": [{"t": "find", "ruin": "", "name": "Coll", "text": "Find Coll at the test."}, {"t": "talk", "who": "maud", "text": "Return."}]}
	quests.quests[o.id] = o
	var lost: WLost = make_lost(o.id, a, "Coll")
	lost.town_pos = b + Vector3(0, 0, 40)
	lost.sort = "hiding"
	await get_tree().process_frame
	lost.leave()
	var in_wall := 0
	t = 0.0
	player.global_position = c + Vector3(-12, 1, 0)
	while t < 14.0 and is_instance_valid(lost):
		await get_tree().process_frame
		t += get_process_delta_time()
		var lp2 := lost.global_position - c
		if absf(lp2.x) < 4.0 and absf(lp2.z) < 0.3:
			in_wall += 1
	var round_ok: bool = is_instance_valid(lost) and lost.global_position.z > c.z + 1.0
	print("NPCSTEER shut=%s open=%s inside=%s crossed=%d closest=%.2f solid=%s lost_in_wall=%d round=%s" % [shut, open, inside, crossed, closest, solid, in_wall, round_ok])
	get_tree().quit()


## Picture aid: Cinderwick's houses from its own kit (WTownKit). VIEW=far (from 50 m, a little raised),
## near (before the boiling house's door), street (from the fire), night (near, after dark), back (the chimney).
## SHOT_OUT is the picture. Prints how many houses came from the kit and how many draws they cost.
func debug_townkitshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k := "cinderwick"
	var c := gpos(WPlaces.spos(k))
	var view := OS.get_environment("VIEW") if OS.get_environment("VIEW") != "" else "near"
	clock = 21.5 if view == "night" else (float(OS.get_environment("HOUR")) if OS.get_environment("HOUR") != "" else 10.0)
	var bh: Dictionary = {}
	var houses := 0
	for b in town_build._town_plan(k):
		if WTownKit.is_boil(town_build, k, b):
			bh = b
		if b.kind in ["house", "inn"]:   # (the inn from the kit too)
			houses += 1
	var at := c + Vector3(bh.off.x, 0, bh.off.y)
	at.y = terrain.height_at(at.x, at.z)
	var front := Vector3(0, 0, 1).rotated(Vector3.UP, float(bh.yaw))
	var side := front.cross(Vector3.UP)
	var eye := at
	var aim := at + Vector3(0, 3.0, 0)
	match view:
		"far":
			eye = at + front * 46.0 + side * 18.0 + Vector3(0, 7.0, 0)
			aim = at + Vector3(0, 4.0, 0)
		"street":
			eye = c + (at - c).normalized() * 3.0 + Vector3(0, 1.7, 0)
			aim = at + Vector3(0, 3.5, 0)
		"back":
			eye = at - front * 14.0 + side * 6.0 + Vector3(0, 1.7, 0)
			aim = at + Vector3(0, 7.0, 0) - front * 3.0
		_:
			eye = at + front * 9.0 + side * 3.5 + Vector3(0, 1.7, 0)
			aim = at + Vector3(0, 2.2, 0)
	if view != "far":
		eye.y = maxf(eye.y, terrain.height_at(eye.x, eye.z) + 1.7)
	player.place(eye, 0.0)
	if view == "far":
		player.set_physics_process(false)
	_debug_aim(aim)
	for i in 90:
		await get_tree().process_frame
	_debug_aim(aim)
	# The town's still pieces are gathered into a mesh per material (WBatch), so the houses are counted as
	# built, and the kit's wall drawn if some gathered mesh carries its material
	var wall_m: Material = WTownKit.mats(k).wall
	var drawn := false
	for mi in find_children("*", "MeshInstance3D", true, false):
		var am: Mesh = (mi as MeshInstance3D).mesh
		if am == null:
			continue
		for si in am.get_surface_count():
			if am.surface_get_material(si) == wall_m or (mi as MeshInstance3D).get_surface_override_material(si) == wall_m or (mi as MeshInstance3D).material_override == wall_m:
				drawn = true
	var kit_n: Dictionary = WTownKit.count
	# Saint Hesk's: the inner ward's houses and inn, and the quarters' (the archive, the inn), each from Hesk's kit
	var hk := town_build.city_key()
	var hesk_houses := 0
	for b in town_build._town_plan(hk) + town_build._city_plan(hk):
		if b.kind in ["house", "inn"]:
			hesk_houses += 1
	# the one-storey towns' and the tent towns' houses and inns, each from its own kit
	var plain_ok := func(t: String) -> bool:
		var n := 0
		for b in town_build._town_plan(t):
			if b.kind in ["house", "inn"]:
				n += 1
		return n > 0 and int(kit_n.get(t, 0)) == n
	print("TOWNKIT houses=%d kit_houses=%d drawn=%s boil=%s hesk=%s lantern=%s kiln=%s mourners=%s gallowmere=%s emberhollow=%s lastlight=%s hearthholm=%s rimefold=%s shadewell=%s saltreach=%s lenscamp=%s hornring=%s hanging=%s stillwater=%s" % [houses, int(kit_n.get(k, 0)), str(drawn), str(not bh.is_empty()),
		str(hesk_houses > 0 and int(kit_n.get(hk, 0)) == hesk_houses), str(plain_ok.call("lanternwell")), str(plain_ok.call("kiln")), str(plain_ok.call("mourners")), str(plain_ok.call("gallowmere")), str(plain_ok.call("emberhollow")), str(plain_ok.call("lastlight")), str(plain_ok.call("hearthholm")), str(plain_ok.call("rimefold")), str(plain_ok.call("shadewell")), str(plain_ok.call("saltreach")), str(plain_ok.call("lenscamp")), str(plain_ok.call("hornring")), str(plain_ok.call("hanging")), str(plain_ok.call("stillwater"))])
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT_OUT"))
	get_tree().quit()


## Test: the home tales (0.42). Each is offered with the fire that opens what it teaches, and each "home" step
## passes when the thing is done at the camp: a snug camp, a bed and chest, a meal, a rest; a second bed, comfort,
## a settler; a planter sown and taken in, grain grown; a coop, birds loosed, fed, guarded, eggs, a sitting, a
## chick; a cat tamed and ridden; two waystones of a name and a walk through them.
func debug_hometales() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	night = false
	player.max_health = 100000.0
	player.health = 100000.0
	var c: Vector3 = player.global_position + Vector3(14, 0, 0)
	var put := func(kind: String, off: Vector3) -> int:
		builder._rq_build(1, kind, gpos(Vector2(c.x + off.x, c.z + off.z)), 0.0)
		var best := -1
		for pid in pieces:
			if pieces[pid].kind == kind and (best < 0 or pid > best):
				best = pid
		return best
	var take_up := func(sid: String) -> Dictionary:
		var o: Dictionary = quests._story_offer(sid)
		o.state = "active"
		quests.quests[o.id] = o
		if o.has("hands"):
			give(o.hands)
		return o
	var stage_of := func(o: Dictionary) -> int:
		return int(quests.quests[o.id].stage)
	var settle := func() -> void:
		for i in 3:
			quests._sent.clear()
			quests.refresh_hud()
			await get_tree().create_timer(0.15).timeout
	var talk_to := func(who: String, o: Dictionary) -> bool:
		for op in quests.talk_options(who):
			var b: Array = (op[1] as Callable).get_bound_arguments()
			if b.size() > 0 and str(b[0]) == str(o.id):
				op[1].call()
				await get_tree().create_timer(0.3).timeout
				return true
		return false
	# 1. Offered by fire, in order
	for sid in ["home1", "home2", "farm1", "farm2", "cat1", "way1"]:
		quests.quests.erase("story_" + sid)
		flags.erase("done_" + sid)
	quests.offers["cinderwick"] = []
	quests.offers["hesk"] = []
	quests.offers["lanternwell"] = []
	var offered := func(town: String, sid: String) -> bool:
		return (quests.offers.get(town, []) as Array).any(func(o): return o.get("story", "") == sid)
	flags["most_lit"] = 0
	quests._offer_stories()
	var none0: bool = not offered.call("cinderwick", "home1") and not offered.call("hesk", "cat1")
	flags["most_lit"] = 1
	quests._offer_stories()
	var at1: bool = offered.call("cinderwick", "home1") and offered.call("hesk", "cat1") and not offered.call("cinderwick", "home2") and not offered.call("cinderwick", "farm1")
	flags["most_lit"] = 4
	quests._offer_stories()
	var at4: bool = offered.call("cinderwick", "farm1") and offered.call("lanternwell", "way1") and not offered.call("cinderwick", "farm2") and not offered.call("cinderwick", "home2")
	print("HOMETALES offers none0=%s at1=%s at4=%s" % [none0, at1, at4])
	# 2. Walls Against the Night
	var h1: Dictionary = take_up.call("home1")
	await settle.call()
	var wait0: bool = stage_of.call(h1) == 0
	var fire: int = put.call("campfire", Vector3.ZERO)
	inv.add("wood", 10)
	add_wood(fire)
	put.call("roof", Vector3(0, 0, 0.5))
	put.call("wall", Vector3(3, 0, 0))
	put.call("wall", Vector3(-3, 0, 0))
	put.call("doorway", Vector3(0, 0, 3))
	_snug.clear()
	await settle.call()
	var snug_ok: bool = stage_of.call(h1) == 1
	put.call("bedroll", Vector3(1.5, 0, 1.5))
	put.call("chest", Vector3(-1.5, 0, 1.5))
	await settle.call()
	var bed_ok: bool = stage_of.call(h1) == 2
	put.call("cookpot", Vector3(1.5, 0, -1.5))
	inv.add("tuber", 4)
	inv.add("raw_meat", 2)
	inv.add("salt", 4)
	var stew: Dictionary = {}
	for r in Items.RECIPES:
		if r.id == "stew" and r.get("fire", false):
			stew = r
			break
	ui._make(stew)
	await get_tree().create_timer(0.3).timeout
	var cook_ok: bool = stage_of.call(h1) == 3
	rested = 60.0
	await settle.call()
	var rest_ok: bool = stage_of.call(h1) == 4
	var h1_done: bool = await talk_to.call("wren", h1)
	h1_done = h1_done and quests.quests[h1.id].state == "done" and flags.has("done_home1")
	print("HOMETALES home1 wait=%s snug=%s bed=%s cook=%s rest=%s done=%s" % [wait0, snug_ok, bed_ok, cook_ok, rest_ok, h1_done])
	# 3. Room at the Fire
	quests._offer_stories()
	var h2_up: bool = offered.call("cinderwick", "home2")
	var h2: Dictionary = take_up.call("home2")
	put.call("bed", Vector3(-1.5, 0, -1.5))
	put.call("table", Vector3(2.2, 0, 0))
	await settle.call()
	var beds_ok: bool = stage_of.call(h2) >= 1
	await settle.call()
	var comfort_ok: bool = stage_of.call(h2) >= 2
	var had: int = settlers.list.size()
	seed(2026)
	for i in 4:
		if settlers.list.size() > had:
			break
		settlers.host_dawn(1.0)
	await settle.call()
	var settler_ok: bool = stage_of.call(h2) == 3
	var h2_done: bool = await talk_to.call("maud", h2)
	h2_done = h2_done and quests.quests[h2.id].state == "done"
	print("HOMETALES home2 up=%s beds=%s comfort=%s(%d) settler=%s done=%s" % [h2_up, beds_ok, comfort_ok, comfort(pieces[fire].pos), settler_ok, h2_done])
	# 4. Poor Ground
	var f1: Dictionary = take_up.call("farm1")
	var handed: bool = inv.count("tuber_seed") >= 2 and inv.count("grain_seed") >= 2
	var planter: int = put.call("planter", Vector3(5, 0, 2))
	await settle.call()
	var box_ok: bool = stage_of.call(f1) == 1
	inv.take("tuber_seed", 1)
	_rq_plant(1, planter, "tuber_seed")
	await settle.call()
	var sown_ok: bool = stage_of.call(f1) == 2
	pieces[planter].sown = float(pieces[planter].sown) - 20.0
	_rq_harvest(1, planter)
	await get_tree().create_timer(0.2).timeout
	var crop_ok: bool = stage_of.call(f1) == 3
	inv.take("tuber_seed", 1)
	_rq_plant(1, planter, "tuber_seed")
	pieces[planter].sown = float(pieces[planter].sown) - 20.0
	_rq_harvest(1, planter)
	await get_tree().create_timer(0.2).timeout
	var not_grain: bool = stage_of.call(f1) == 3
	inv.take("grain_seed", 1)
	_rq_plant(1, planter, "grain_seed")
	pieces[planter].sown = float(pieces[planter].sown) - 20.0
	_rq_harvest(1, planter)
	await get_tree().create_timer(0.2).timeout
	var grain_ok: bool = stage_of.call(f1) == 4 and inv.count("grain") > 0
	var f1_done: bool = await talk_to.call("tobin", f1)
	f1_done = f1_done and quests.quests[f1.id].state == "done" and flags.has("done_farm1")
	print("HOMETALES farm1 hands=%s box=%s sown=%s crop=%s not_grain=%s grain=%s done=%s" % [handed, box_ok, sown_ok, crop_ok, not_grain, grain_ok, f1_done])
	# 5. Hens at the Fire
	quests._offer_stories()
	var f2_up: bool = offered.call("cinderwick", "farm2")
	var f2: Dictionary = take_up.call("farm2")
	var crates: bool = inv.count("crate_hen") >= 2 and inv.count("crate_rooster") >= 1
	var coop: int = put.call("coop", Vector3(-8, 0, 6))
	await settle.call()
	var coop_ok: bool = stage_of.call(f2) == 1
	for k in ["crate_hen", "crate_hen", "crate_rooster"]:
		inv.take(k, 1)
		flock.rq(1, coop, "loose", k)
	await settle.call()
	var loose_ok: bool = stage_of.call(f2) == 2
	inv.add("grain", 2)
	flock.rq(1, coop, "feed", [2, 0])
	await settle.call()
	var fed_ok: bool = stage_of.call(f2) == 3
	var dark_wait: bool = not coop_guarded(pieces[coop].pos)
	put.call("torch", Vector3(-8, 0, 4))
	await settle.call()
	var guard_ok: bool = dark_wait and stage_of.call(f2) == 4
	flock.of(coop).eggs = 3
	flock.rq(1, coop, "eggs", 0)
	await get_tree().create_timer(0.2).timeout
	var eggs_ok: bool = stage_of.call(f2) == 5
	flock.of(coop).eggs = 1
	flock.rq(1, coop, "sit", 0)
	await get_tree().create_timer(0.2).timeout
	var sit_ok: bool = stage_of.call(f2) == 6
	var fl: Dictionary = flock.of(coop)
	fl.sit[0] = float(fl.sit[0]) - WFlock.HATCH_H - 1.0
	fl.t = float(fl.t) - 1.0   # (an hour gone by since the flock was last moved on)
	flock.tick()
	await settle.call()
	var chick_ok: bool = WFlock.count(flock.of(coop), "chick") > 0 and stage_of.call(f2) == 7
	inv.add("egg", 3 - mini(inv.count("egg"), 3))
	var f2_done: bool = await talk_to.call("tobin", f2)
	f2_done = f2_done and quests.quests[f2.id].state == "done"
	print("HOMETALES farm2 up=%s crates=%s coop=%s loose=%s fed=%s guard=%s eggs=%s sit=%s chick=%s done=%s" % [f2_up, crates, coop_ok, loose_ok, fed_ok, guard_ok, eggs_ok, sit_ok, chick_ok, f2_done])
	# 6. A Cat for the Road
	var k1: Dictionary = take_up.call("cat1")
	var was_cat = cat
	var cat_wait := true
	if cat == null:
		await settle.call()
		cat_wait = stage_of.call(k1) == 0
		cat = _cat_from({"face": "_speeb", "name": "Test"}, 3.0)
	await settle.call()
	var cat_ok: bool = cat_wait and stage_of.call(k1) == 1
	ride()
	await settle.call()
	var ride_ok: bool = stage_of.call(k1) == 2
	dismount()
	var k1_done: bool = await talk_to.call("orla", k1)
	k1_done = k1_done and quests.quests[k1.id].state == "done"
	print("HOMETALES cat1 cat=%s ride=%s done=%s" % [cat_ok, ride_ok, k1_done])
	# 7. Two Stones of One Name
	var w1: Dictionary = take_up.call("way1")
	var p1: int = put.call("portal", Vector3(6, 0, -6))
	var p2: int = put.call("portal", Vector3(60, 0, 30))
	_rq_portal_name(p1, "Hearth")
	await settle.call()
	var one_wait: bool = stage_of.call(w1) == 0 and "1 / 2" in quests.step_text(quests.quests[w1.id])
	_rq_portal_name(p2, "hearth")
	await settle.call()
	var pair_ok: bool = stage_of.call(w1) == 1
	for id in WAY_CARGO:
		inv.take(id, inv.count(id))
	quests.home_deed("travel")
	await get_tree().create_timer(0.3).timeout
	var walk_ok: bool = stage_of.call(w1) == 2
	var w1_done: bool = await talk_to.call("benedek", w1)
	w1_done = w1_done and quests.quests[w1.id].state == "done"
	var keyed: bool = not "{interact}" in quests.shown_text(WQuests.STORIES.farm1.steps[1].text) and "[" in quests.shown_text(WQuests.STORIES.farm1.steps[1].text)
	print("HOMETALES way1 one_wait=%s pair=%s walk=%s done=%s keys=%s" % [one_wait, pair_ok, walk_ok, w1_done, keyed])
	var all_ok: bool = none0 and at1 and at4 and wait0 and snug_ok and bed_ok and cook_ok and rest_ok and h1_done and h2_up and beds_ok and comfort_ok and settler_ok and h2_done \
		and handed and box_ok and sown_ok and crop_ok and not_grain and grain_ok and f1_done and f2_up and crates and coop_ok and loose_ok and fed_ok and guard_ok and eggs_ok and sit_ok and chick_ok and f2_done \
		and cat_ok and ride_ok and k1_done and one_wait and pair_ok and walk_ok and w1_done and keyed
	print("HOMETALES all=%s" % all_ok)


## Voices come from the speaker's head, never as flat sound: a recorded line plays from a 3D player on the
## head of their figure, quieter and duller when they face away; a line with no recording is murmured from the
## same place; with spoken voices off in Settings it is the murmur too.
func debug_spoken() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var pid := "maud"
	var vid := WVoices.of_person(pid)
	var pd: Dictionary = WPlaces.PEOPLE[pid]
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(22050 * 2 * 2)
	for i in 22050 * 2:
		pcm.encode_s16(i * 2, int(8000.0 * sin(i * 0.05)))
	tone.data = pcm
	WVoices.test_clips[WVoices.clip_id(vid, WPlaces.words(str(pd.greet)))] = tone
	Game.spoken_voices = true
	ui.open_dialogue(pid)
	await get_tree().process_frame
	var v: WVoices = ui._voice
	var e: Dictionary = people[pid]
	var on_head: bool = v != null and is_instance_valid(e.fig) and v.get_parent() == (e.fig as Figure).head_node
	var spoken: bool = v != null and v.spoken and v.playing and v.stream == tone
	var flat := false
	for n in ui.find_children("*", "AudioStreamPlayer", true, false):
		if (n as AudioStreamPlayer).playing:
			flat = true
	# Facing: the same voice from in front and from behind
	var node: Node3D = e.node
	var cam := get_viewport().get_camera_3d()
	var to := cam.global_position - node.global_position
	node.rotation.y = atan2(to.x, to.z)
	for i in 30:
		v._place(1.0)
	var front := v.volume_db
	node.rotation.y += PI
	for i in 30:
		v._place(1.0)
	var back := v.volume_db
	var dull := v.attenuation_filter_cutoff_hz
	# A line with no recording: murmured, from the head
	ui._talk(str(pd.about))
	await get_tree().process_frame
	var murmur3d: bool = not v.spoken and v.playing and v.stream is AudioStreamWAV and v.stream != tone
	# Spoken voices off: the greeting too is murmured
	Game.spoken_voices = false
	ui._talk(str(pd.greet))
	await get_tree().process_frame
	var off: bool = not v.spoken and v.playing
	Game.spoken_voices = true
	WVoices.test_clips.clear()
	ui.close_all()
	print("SPOKEN vid=%s head=%s spoken=%s flat=%s facing=%.1f dull=%d murmur3d=%s off=%s pieces=%s" % [vid, on_head, spoken,
		flat, front - back, int(dull), murmur3d, off, WVoices.pieces("\"One.\"\n\nTwo\nlines.\n\n(Marked on your map.)")])
	get_tree().quit()



## Testing aid: a great one falls with its last words in the voice of who it was, from where it fell, once that
## line is recorded; with no recording, or with spoken voices off, it falls with its old cry.
func debug_lastword() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var lw: Array = LesserSpeeb.LAST_WORDS["boss_ash"]
	var at := player.global_position + Vector3(0, 0, -10)
	# No recording yet: the cry, no words
	var cries0: int = LesserSpeeb.last_cries.values().reduce(func(a, b): return a + b, 0)
	var a := spawn_at("boss_ash", at)
	await get_tree().process_frame
	a.die(true)
	var cries1: int = LesserSpeeb.last_cries.values().reduce(func(a2, b): return a2 + b, 0)
	var unrecorded: bool = LesserSpeeb.last_words_said == 0 and cries1 == cries0 + 1
	# Recorded: the words, from a 3D voice where its head was, with a subtitle; and no cry
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(22050 * 2)
	for i in 22050:
		pcm.encode_s16(i * 2, int(8000.0 * sin(i * 0.05)))
	tone.data = pcm
	WVoices.test_clips[WVoices.clip_id(lw[0], lw[1])] = tone
	Game.spoken_voices = true
	Game.subtitles = true
	var b := spawn_at("boss_ash", at)
	await get_tree().process_frame
	var head_y: float = b.head.global_position.y
	b.die(true)
	var cries2: int = LesserSpeeb.last_cries.values().reduce(func(a2, b2): return a2 + b2, 0)
	var v: WVoices = null
	for n in find_children("*", "WVoices", true, false):
		if (n as WVoices).voice == lw[0]:
			v = n
	var said: bool = LesserSpeeb.last_words_said == 1 and cries2 == cries1 and v != null and v.spoken and v.playing
	var placed: bool = v != null and absf(v.global_position.y - head_y) < 0.5
	var sub: bool = hud.subtitle_l != null and str(hud.subtitle_l.text).contains(lw[1])
	# Off: the cry again
	Game.spoken_voices = false
	var c := spawn_at("boss_ash", at)
	await get_tree().process_frame
	c.die(true)
	var off: bool = LesserSpeeb.last_words_said == 1
	Game.spoken_voices = true
	# A great one with no last words written keeps its cry
	var d := spawn_at("boss_frost", at)
	await get_tree().process_frame
	d.die(true)
	var none: bool = LesserSpeeb.last_words_said == 1
	await get_tree().create_timer(2.5).timeout
	var gone: bool = v == null or not is_instance_valid(v)
	print("LASTWORD unrecorded=%s said=%s placed=%s sub=%s off=%s none=%s gone=%s six=%d" % [unrecorded, said, placed, sub, off, none, gone, LesserSpeeb.LAST_WORDS.size()])
	get_tree().quit()


## Testing aid: townsfolk get a crowd voice of their own town for life (a child a child's, a hawker a trader's),
## and two near the pilgrim fall into talk: they stop, face each other and take turns, each from their own head,
## with their own recorded lines, not repeating, and never more than two talks at once.
func debug_chatter() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var at := gpos(WPlaces.spos("cinderwick"))
	player.global_position = at + Vector3(0, 1, 6)
	await get_tree().create_timer(0.5).timeout
	var folk: Array = []
	for i in 6:
		var f := WTownsfolk.new().setup(self, at + Vector3((i % 3) * 1.5, 0, (i / 3) * 1.5), 1.0, 5000 + i * 17)
		if i == 5:
			f.size = 0.72
		add_child(f)
		f.global_position = f.home
		folk.append(f)
	var man0: bool = int(Figure.townsman(folk[0].who.hash(), "cinderwick").get("face", 0)) in [2, 3]
	var same: bool = WChatter.voice_for("cinderwick", folk[0].who.hash(), false, false, man0).get("id") == folk[0].crowd.get("id")
	var town_ok: bool = folk.all(func(f): return str(f.crowd.get("id", "")).begins_with("cinderwick.crowd."))
	var child_ok: bool = bool(folk[5].crowd.get("child"))
	var hawk: Dictionary = WChatter.voice_for("hesk", 3, false, true)
	var hawker_ok: bool = hawk.get("role") in ["trader", "baker"] and not WChatter.cries(hawk).is_empty()
	var on_head: bool = folk.all(func(f): return f._voice.get_parent() == f.fig.head_node and f._voice.voice == f.crowd.id)
	# Every line of every voice here recorded (a tone), so what they say is heard as a recording
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(22050)
	tone.data = pcm
	# (and the town's written residents, who fall into talk with them in their own voices: WResidents)
	for f in folk + day_book.residents.filter(func(r): return is_instance_valid(r) and r.town == "cinderwick"):
		for l in f.crowd.lines:
			WVoices.test_clips[WVoices.clip_id(f.crowd.id, l[0])] = tone
	Game.spoken_voices = true
	var ch: WChatter = WChatter.ensure(self)
	ch._t = 0.0
	var spoke := false
	var faced := false
	var most := 0
	for k in 120:
		await get_tree().create_timer(0.1).timeout
		most = maxi(most, ch.talks.size())
		for t in ch.talks:
			if t.a._voice.playing and t.a._voice.spoken or t.b._voice.playing and t.b._voice.spoken:
				spoke = true
			var ab: Vector3 = (t.b.global_position - t.a.global_position)
			ab.y = 0
			if ab.length() > 0.1 and (t.a.global_basis.z as Vector3).dot(ab.normalized()) > 0.5:
				faced = true
		if ch.started >= 1 and ch.said >= 3 and spoke:
			ch._t = 0.0
	# Not the same line twice in a row in this town
	var heard: Dictionary = ch._heard.get("cinderwick", {})
	print("CHATTER same=%s town=%s child=%s hawker=%s head=%s started=%s said=%s spoke=%s faced=%s most=%d heard=%d" % [
		same, town_ok, child_ok, hawker_ok, on_head, ch.started >= 1, ch.said >= 3, spoke, faced, most, heard.size()])
	get_tree().quit()


## Testing aid: every way the found can speak has its recording named in the voices' manifest: for many "find"
## quests (every sort, many givers and places), each piece of each line, filled in as WLost fills it, is a line of
## that sort's voice. And at home they keep the voice they spoke in out in the waste.
func debug_lostvoice() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var have := {}
	var m = JSON.parse_string(FileAccess.get_file_as_string("res://tools/voices/manifest.json"))
	for l in m.lines:
		have[str(l.id)] = true
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var checked := 0
	var missing: Array = []
	var sorts := {}
	for t in 300:
		var k: String = WPlaces.SETTLEMENTS.keys()[t % WPlaces.SETTLEMENTS.size()]
		var o: Dictionary = quests._make_offer(k, r)
		if o.kind != "find":
			continue
		var qid := "q%d" % (2000 + t)
		var sort := WLost.sort_of(qid)
		sorts[sort] = true
		var s: Dictionary = {}
		for st in o.steps:
			if str(st.get("t", "")) == "find":
				s = st
		var at := Vector3(r.randf_range(-900, 900), 0, r.randf_range(-900, 900))
		var q2: Dictionary = o.duplicate()
		q2.id = qid
		var f := WLost.fills_for(self, q2, s, at)
		var w: Dictionary = WLost.WORDS[sort]
		var texts: Array = [w.hail, w.bye] + w.home + WLost.HOME_ALL
		for b in w.beats:
			texts.append(b[0])
		if w.has("bind"):
			texts.append(w.bind)
		for tx in texts:
			for p in WVoices.pieces(WLost.fill(str(tx), f)):
				checked += 1
				if not have.has(WVoices.clip_id("lost." + sort, p)):
					missing.append(p)
	var tf := WTownsfolk.new().setup(self, player.global_position + Vector3(3, 0, 0), 2.0, 99)
	tf.voice_id = "lost.hiding"
	tf.lines = ["You walked straight in. I still think about that."]
	add_child(tf)
	var home_voice: bool = tf._voice.voice == "lost.hiding" and tf.crowd.is_empty()
	print("LOSTVOICE sorts=%d checked=%s missing=%d home_voice=%s %s" % [sorts.size(), checked > 100, missing.size(), home_voice, str(missing.slice(0, 3))])


## Test: a Saint Hesk's townhouse (WTownKit.hesk_house), built in the air over the pilgrim: walked up its stair
## from the ground floor, the pilgrim stands on the upper floor; walked at the stair's side, it is stopped.
func debug_heskstair() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	player.max_health = 100000.0
	player.health = 100000.0
	var results := []
	# (the last: the city's inn, furnished as it is, its beds upstairs)
	for spec in [[6.0, 6.0, 11], [9.0, 6.0, 12], [6.0, 9.0, 15], [9.0, 6.0, 21, true]]:
		var W: float = spec[0]
		var D: float = spec[1]
		var base: Vector3 = player.global_position + Vector3(0, 80, 0)
		var n := Node3D.new()
		add_child(n)
		n.global_position = base
		var fb := StaticBody3D.new()
		n.add_child(fb)
		builder._part(n, fb, Vector3(W + 0.4, 1.0, D + 0.4), Vector3(0, -0.52, 0), _m.stone, false)
		var rr := RandomNumberGenerator.new()
		rr.seed = int(spec[2])
		var is_inn: bool = spec.size() > 3
		WTownKit.hesk_house(town_build, "hesk", n, fb, W, D, 0.0, rr, is_inn)
		if is_inn:
			town_build._inn_inside("hesk", n, W, D)
		else:
			WTownKit.hesk_inside(town_build, n, W, D, rr)
		var s: float = n.get_meta("hesk_stair")
		var st := WTownKit._hesk_stair(W, D, s)
		var zc: float = (float(st[2]) + float(st[3])) * 0.5
		await get_tree().physics_frame
		# Up the stair
		player.place(base + Vector3(float(st[0]) - s * 0.7, 0.3, zc), 0.0)
		player.yaw = atan2(-s, 0.0)
		player.rotation.y = player.yaw
		await get_tree().create_timer(0.4).timeout
		Input.action_press("move_forward")
		var t := 0.0
		var up := false
		while t < 6.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var lp: Vector3 = player.global_position - base
			if lp.y > WTownKit.HK_FLOOR - 0.1 and s * lp.x > s * float(st[1]) + 0.2:
				up = true
				break
		Input.action_release("move_forward")
		await get_tree().create_timer(0.5).timeout
		var lp2: Vector3 = player.global_position - base
		var stays: bool = lp2.y > WTownKit.HK_FLOOR - 0.1
		# Into the stair's side from the room: stopped by it
		player.place(base + Vector3((float(st[0]) + float(st[1])) * 0.5, 0.3, float(st[3]) + 1.2), 0.0)
		player.yaw = 0.0
		player.rotation.y = 0.0
		await get_tree().create_timer(0.4).timeout
		Input.action_press("move_forward")
		await get_tree().create_timer(1.5).timeout
		Input.action_release("move_forward")
		var lp3: Vector3 = player.global_position - base
		var blocked: bool = lp3.z > float(st[3]) - 0.05 or lp3.y > 0.5
		results.append("%s/%s/%s" % [str(up), str(stays), str(blocked)])
		print("HESKSTAIR_ONE W=%.0f D=%.0f s=%.0f end=%s side_end=%s" % [W, D, s, str(lp2), str(lp3)])
		n.queue_free()
		await get_tree().physics_frame
	print("HESKSTAIR %s" % " ".join(results))

## Testing aid: the arms screen with a fitted machine gun, saved as <SHOT_OUT>_<step>.png: as it opens, with a part
## chosen to try, and at the largest text size.
func debug_armsview() -> void:
	# The world behind the screen is not drawn while it is raised (a software renderer takes an age over it)
	get_viewport().disable_3d = true
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	get_viewport().disable_3d = "world" not in OS.get_cmdline_user_args()
	for it in [["scrap", 60], ["wood", 30], ["oil", 6], ["cloth", 8], ["salt", 120], ["coin", 12], ["bone", 14], ["fittings_fine", 2]]:
		inv.add(it[0], it[1])
	ui.debug_bench = true
	arms.owned.append("machine_gun")
	arms.primary = "machine_gun"
	arms.parts["machine_gun"] = ["red_dot", "foregrip"]
	arms.mounts["machine_gun"] = ["red_dot", "foregrip"]
	arms.tier["machine_gun"] = 1
	rearm()
	_save_t = 9999.0
	var out := OS.get_environment("SHOT_OUT")
	var steps := [["open", func(): ui.open_inventory("arms"); ui._acat = "guns"; ui._asel = "machine_gun"; ui._pslot = "sight"; ui._psel = ""; ui._redraw()],
		["try", func(): ui._psel = "scope"; ui._redraw()],
		["owned", func(): ui._pslot = "grip"; ui._psel = "foregrip"; ui._redraw()],
		["bare", func(): ui._psel = ui.BARE; ui._redraw()],
		["make", func(): ui._pslot = "barrel"; ui._psel = "long_barrel"; ui._redraw()],
		["far", func(): ui._pslot = "stock"; ui._psel = "whalebone_stock"; ui._redraw()],
		["big", func(): Game.ui_scale = Game.UI_SCALES.size() - 1; Game.apply_display(); ui._pslot = "sight"; ui._psel = "scope"; ui._redraw()],
		["armoury", func():
			Game.ui_scale = 1
			Game.apply_display()
			ui.close_all()
			get_viewport().disable_3d = false
			var fwd: Vector3 = -player.cam.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			builder._rq_build(1, "armoury", player.global_position + fwd * 3.2, atan2(fwd.x, fwd.z) + PI)
			player.pitch = -0.25]]
	for st in steps:
		st[1].call()
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		if out != "":
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, st[0]])
	print("ARMSVIEW done")
	get_tree().quit()


## Test: the arms screen's gunsmith bench. Choosing a part only tries it (the picture and the measures show it
## on, nothing is fitted); the button names what it does and does it; the bare choice takes a part off; every
## part has a picture of its own; and no place offers more than nine choices.
func debug_armsbench() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	ui.debug_bench = true
	arms.owned.append("machine_gun")
	arms.primary = "machine_gun"
	arms.parts["machine_gun"] = ["red_dot", "foregrip", "scope"]
	arms.mounts["machine_gun"] = ["red_dot", "foregrip"]
	rearm()
	_save_t = 9999.0
	ui.open_inventory("arms")
	ui._acat = "guns"
	ui._asel = "machine_gun"
	ui._pslot = "sight"
	ui._psel = "scope"
	ui._redraw_now()
	await get_tree().process_frame
	var tiles := ui._frame.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("action") and str(b.get_meta("action")) in ArmsDB.SLOT_NAMES)
	var texts: Array = ui._frame.find_children("*", "Button", true, false).map(func(b): return str(b.text))
	var fit_btn := "Fit the Scope in place of the Red Dot" in texts
	var tried_only: bool = arms.mounts.machine_gun == ["red_dot", "foregrip"]
	var zoom_up := false
	for l in ui._frame.find_children("*", "Label", true, false):
		if str(l.text) == "×8.0" and (l as Label).get_theme_color("font_color").is_equal_approx(UiKit.GAIN):
			zoom_up = true
	# Press it
	for b in ui._frame.find_children("*", "Button", true, false):
		if str(b.text) == "Fit the Scope in place of the Red Dot":
			b.pressed.emit()
	ui._redraw_now()
	await get_tree().process_frame
	var fitted: bool = "scope" in arms.mounts.machine_gun and not "red_dot" in arms.mounts.machine_gun
	# The bare choice on the grip: the button takes the foregrip off
	ui._pslot = "grip"
	ui._psel = ui.BARE
	ui._redraw_now()
	await get_tree().process_frame
	var off_named := false
	for b in ui._frame.find_children("*", "Button", true, false):
		if str(b.text) == "Take off the Foregrip":
			off_named = true
			b.pressed.emit()
	var off: bool = not "foregrip" in arms.mounts.machine_gun
	# Every part's picture is its own (none falls to the plain box), and no place has more than nine choices
	var most := 0
	for g in ArmsDB.GUNS:
		var by := {}
		for m in WArms.mounts_for(g):
			by[ArmsDB.ATTACHMENTS[m].slot] = int(by.get(ArmsDB.ATTACHMENTS[m].slot, 0)) + 1
		for k in by:
			most = maxi(most, by[k] + 1)
	var src: String = FileAccess.get_file_as_string("res://world/glyph.gd")
	var drawn := 0
	for m in ArmsDB.ATTACHMENTS:
		var look := ArmsDB.part_look(m)
		if src.contains('"%s"' % m) or (look != m and src.contains('"%s"' % look)):
			drawn += 1
	print("ARMSBENCH slots=%d fit_named=%s tried_only=%s zoom_shown=%s fitted=%s off_named=%s off=%s most=%d pictures=%d/%d" % [tiles.size(), fit_btn, tried_only, zoom_up, fitted, off_named, off, most, drawn, ArmsDB.ATTACHMENTS.size()])
	# No word on the screen is cut short or runs past its box: every place of the gun, every part tried, at the
	# largest text size
	Game.ui_scale = Game.UI_SCALES.size() - 1
	Game.apply_display()
	var clipped: Array = []
	for sl in ui.SLOT_ORDER:
		for m in [""] + WArms.mounts_for("machine_gun").filter(func(x): return ArmsDB.ATTACHMENTS[x].slot == sl):
			ui._pslot = sl
			ui._psel = m
			ui._redraw_now()
			await get_tree().process_frame
			await get_tree().process_frame
			for l in ui._frame.find_children("*", "Label", true, false):
				var lb := l as Label
				if not lb.is_visible_in_tree() or lb.text == "" or lb.is_queued_for_deletion():
					continue
				var cut := false
				if lb.autowrap_mode == TextServer.AUTOWRAP_OFF:
					var fw: float = lb.get_theme_font("font").get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lb.get_theme_font_size("font_size")).x
					cut = fw > lb.size.x + 1.0
				else:
					cut = lb.get_visible_line_count() < lb.get_line_count()
				# Nor does a word sit past the edge of the tile or button it is on
				var holder: Node = lb.get_parent()
				while holder != null and not holder is Button and holder != ui._frame:
					holder = holder.get_parent()
				if holder is Button and not (holder as Button).get_global_rect().grow(1.0).encloses(lb.get_global_rect()):
					cut = true
				if cut and not lb.text in clipped:
					clipped.append(lb.text)
	Game.ui_scale = 1
	Game.apply_display()
	# The armoury: guns, blades and parts are made only there; some wait for the beacons
	ui.debug_bench = false
	var at_none: bool = ui.at_armoury()
	builder._rq_build(1, "armoury", player.global_position + Vector3(2.5, 0, 0), 0.0)
	await get_tree().create_timer(0.5).timeout
	var at_one: bool = ui.at_armoury() and ui.at_bench()
	# The rack's guns stand side-on to the bench's front: in the piece's frame each is tall, wide and thin
	var faces := []
	for pid in pieces:
		if pieces[pid].kind == "armoury" and pieces[pid].has("node") and is_instance_valid(pieces[pid].node):
			var root: Node3D = pieces[pid].node
			for hold in root.get_children():
				if hold is Node3D and hold.get_child_count() == 1 and hold.get_child(0) is Node3D and not hold.get_child(0) is MeshInstance3D:
					var bb := AABB()
					var first := true
					for mi in hold.find_children("*", "MeshInstance3D", true, false):
						var b: AABB = (root.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb()
						bb = b if first else bb.merge(b)
						first = false
					faces.append("%.2f/%.2f/%.2f" % [bb.size.x, bb.size.y, bb.size.z])
	print("ARMSBENCH rack ", faces)
	var shut: Array = ["revolver", "knife", "red_dot", "foregrip", "machine_gun", "scope", "minigun"].map(func(id): return ui._arm_open(id))
	var built_open: bool = WBuildTiers.open(self, "armoury")
	print("ARMSBENCH clipped=%d %s armoury none=%s near=%s buildable=%s open=%s" % [clipped.size(), clipped, at_none, at_one, built_open, shut])
	get_tree().quit()


## Testing aid: the one who speaks for a town tells of its safety, what would help and its roads, from the world as it
## is; every piece they say aloud is one of WElderWord.SAY (so it can be recorded), the rest is narration.
func debug_elderword() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var ew: WElderWord = towns.word
	var who := [WElderWord.speaker("cinderwick"), WElderWord.speaker("hesk"), WElderWord.speaker("gallowmere"), WElderWord.speaker("stillwater")]
	var asks: Array = towns.talk_options("maud").map(func(o): return str(o[0]))
	var asked: bool = WElderWord.ASK_SAFE in asks and WElderWord.ASK_BETTER in asks and WElderWord.ASK_ROADS in asks
	var not_tobin: bool = not towns.talk_options("tobin").any(func(o): return str(o[0]) == WElderWord.ASK_SAFE)
	var said: Array = []
	var t := "cinderwick"
	town_roads.safety[t] = 10
	var low := ew.status(t)
	said.append(low)
	var low_ok := low.contains(WElderWord.SAY["Dangerous"])
	var low_do := ew.better(t)
	said.append(low_do)
	var wall_ok := low_do.contains(WElderWord.SAY["do_wall"]) or low_do.split("\n\n").size() >= 3
	town_roads.safety[t] = 95
	for o in WPlaces.SETTLEMENTS:
		town_roads.safety[o] = 95
	var high := ew.status(t)
	said.append(high)
	var keep := ew.better(t)
	said.append(keep)
	var high_ok := high.contains(WElderWord.SAY["Peaceful"]) and keep == "\"%s\"" % WElderWord.SAY["do_keep"]
	var rs := ew.roads_of(t)
	var ends := WPlaces.roads.filter(func(r): return str(r[0]) == t or str(r[1]) == t).size()
	var all_safe := ew.roads(t)
	said.append(all_safe)
	var safe_ok := all_safe.contains(WElderWord.SAY["roads_safe"])
	# A raid camp on the first road in: the town and the road both know it
	var road: Array = WPlaces.roads.filter(func(r): return str(r[0]) == t or str(r[1]) == t)[0]
	var mid: Vector2 = PackedVector2Array(road[2])[PackedVector2Array(road[2]).size() / 2]
	var fake_id := 987654
	events.active[fake_id] = {"kind": "camp", "pos": gpos(mid), "left": 999.0, "node": null, "done": false, "t": 0.0}
	var other := str(road[1]) if str(road[0]) == t else str(road[0])
	var camp_road := ew.roads(other)
	said.append(camp_road)
	var camp_ok := camp_road.contains(WElderWord.SAY["roads_camp"]) and camp_road.contains("a raid camp on it")
	var near_camp := ew.camps_near(other).size() > 0
	var camp_do := ew.better(other) if near_camp else ""
	said.append(camp_do)
	var do_camp := (not near_camp) or camp_do.contains(WElderWord.SAY["do_camp"])
	events.active.erase(fake_id)
	town_roads.safety[other] = 10
	var some := ew.roads(t)
	said.append(some)
	var some_ok := some.contains(WElderWord.SAY["roads_some"]) or some.contains(WElderWord.SAY["roads_bad"])
	var shore := ew.roads("hearthholm")
	said.append(shore)
	var shore_ok := shore.contains(WElderWord.SAY["roads_none"])
	# Every piece said aloud is fixed words
	var says: Array = WElderWord.SAY.values()
	var loose := 0
	for text in said:
		for p in WVoices.pieces(text):
			if not p in says:
				loose += 1
				print("ELDERWORD loose: ", p)
	# In the talk window the three asks fold into one line, so a short menu stays short
	ui.open_dialogue("maud")
	await get_tree().process_frame
	var top: Array = ui.talk_lines().map(func(l): return str(l[0]))
	var folded: bool = top.filter(func(x): return x.begins_with("The town's safety  (3)")).size() == 1 and not WElderWord.ASK_SAFE in top
	ui._talk_open("safety")
	var inside: Array = ui.talk_lines().map(func(l): return str(l[0]))
	ui.close_all()
	print("ELDERWORD menu folded=%s inside=%s" % [folded, inside == [WElderWord.ASK_SAFE, WElderWord.ASK_BETTER, WElderWord.ASK_ROADS]])
	print(all_safe)
	print(some)
	print("ELDERWORD who=%s asked=%s not_tobin=%s low=%s wall=%s high=%s roads=%d/%d safe=%s camp=%s do_camp=%s some=%s shore=%s loose=%d" % [
		",".join(who), asked, not_tobin, low_ok, wall_ok, high_ok, rs.size(), ends, safe_ok, camp_ok, do_camp, some_ok, shore_ok, loose])
	get_tree().quit()


## Testing aid: windows tell the hour. House lamps are lit at dusk, dim by day, dark once each house is abed
## and some lit again before dawn; they fade out past 30 m. Chimneys smoke at meal times, in every town.
func debug_townlights() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var states := {}
	for h in [12.0, 19.2, 23.8, 3.0]:
		clock = h
		town_build.lights_tick()
		var lit := 0
		var dim := 0
		var dark := 0
		for e in town_build._lamps:
			var l: OmniLight3D = e[0]
			if not l.visible:
				dark += 1
			elif l.light_energy < float(e[1]) - 0.01:
				dim += 1
			else:
				lit += 1
		states[h] = [lit, dim, dark]
	var panes := 0
	var panes_lit := 0
	clock = 19.2
	town_build.lights_tick()
	for e in town_build._lamps:
		if e[6] != null and is_instance_valid(e[6]):
			panes += 1
			panes_lit += 1 if (e[6] as MeshInstance3D).material_override == WTownBuild._glass_lit else 0
	var n: int = town_build._lamps.size()
	var day_dim: bool = states[12.0][1] == n
	var dusk_lit: bool = states[19.2][0] > n * 0.6
	var late_dark: bool = states[23.8][2] > n * 0.5 and states[23.8][0] > 0   # the inns still lit
	var faded: bool = n > 0 and (town_build._lamps[0][0] as OmniLight3D).distance_fade_enabled
	var smokes: int = town_build._smokes.size()
	clock = 12.4
	town_build.lights_tick()
	var noon := 0
	for sm in town_build._smokes:
		noon += 1 if (sm[0] as GPUParticles3D).emitting else 0
	clock = 15.0
	town_build.lights_tick()
	var afternoon := 0
	for sm in town_build._smokes:
		afternoon += 1 if (sm[0] as GPUParticles3D).emitting and not bool(sm[1]) else 0
	# Each plume drawn with the soft, see-through puff (not the bare white card the GPU conversion leaves)
	var soft := not town_build._smokes.is_empty()
	for sm in town_build._smokes:
		var sm_m := (sm[0] as GPUParticles3D).material_override as StandardMaterial3D
		soft = soft and sm_m != null and sm_m.albedo_texture != null and sm_m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	# The glass clear up close and seen from both sides
	var clear := true
	for g in [WTownBuild._glass_lit, WTownBuild._glass_dark]:
		clear = clear and g != null and g.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA \
			and g.distance_fade_min_distance > 1.0 and g.distance_fade_max_distance > g.distance_fade_min_distance and g.cull_mode == BaseMaterial3D.CULL_DISABLED
	print("TOWNLIGHTS lamps=%s day_dim=%s dusk_lit=%s late_dark=%s faded=%s smokes_many=%s noon=%s afternoon_home=%d soft=%s windows=%s clear=%s" % [
		n > 10, day_dim, dusk_lit, late_dark, faded, smokes > 3, noon > smokes / 2, afternoon, soft, panes > 5 and panes_lit == panes, clear])
	get_tree().quit()


## The town kits' pictures held only near their towns: far off, Cinderwick's let go (its mean colour worn), Saint
## Hesk's kept where the player stands by it; back at Cinderwick, its pictures come back from the loader's threads.
func debug_kitstream() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	set_process(false)   # (the waste's own once-a-second stream would undo the spots tried here)
	var cw := WPlaces.spos("cinderwick")
	var hk := WPlaces.spos("hesk")
	var all := WTownKit._mats.size()
	WTownKit.stream(hk)
	var wall: ORMMaterial3D = WTownKit.mats("cinderwick").wall
	var far_off := wall.albedo_texture == null and wall.albedo_color.is_equal_approx(WTownKit.MEAN.cinderwick.wall)
	var hesk_on := false
	for i in 40:   # (read on the loader's threads: a kit far from where the world began comes on a moment later)
		if WTownKit.mats("hesk").stone.albedo_texture != null:
			hesk_on = true
			break
		await get_tree().create_timer(0.25).timeout
		WTownKit.stream(hk)
	var held := 0
	for k in WTownKit._mats:
		if WTownKit._tex_on.get(k, false):
			held += 1
	var back := false
	for i in 40:
		WTownKit.stream(cw)
		if wall.albedo_texture != null:
			back = true
			break
		await get_tree().create_timer(0.25).timeout
	set_process(true)
	print("KITSTREAM far_off=%s hesk_on=%s fewer=%s back=%s white=%s" % [far_off, hesk_on, held < all, back, wall.albedo_color == Color.WHITE])
	get_tree().quit()


## Testing aid (call=debug_skillfit): the skills page at every menu size. All five trees sit inside the frame
## and the frame on a 16:9 screen; every word of a skill lies within its card, every line is as tall and as wide
## as its words need (nothing cut or clipped), and the words of one card never run into the next.
func debug_skillfit() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	award("beacon", 6.0)
	for id in ["hardy", "hardy", "steady_hand", "scattergun", "sidearm"]:
		skills.learn(id)
	var all_ok := true
	for sc in Game.UI_SCALES.size():
		Game.ui_scale = sc
		Game.apply_display()
		ui.close_all()
		ui.open_skills()
		for i in 4:
			await get_tree().process_frame
		var vr := get_viewport().get_visible_rect()
		var vp := Rect2(Vector2.ZERO, Vector2(vr.size.x, vr.size.x * 9.0 / 16.0))
		var fr: Rect2 = ui._frame.get_global_rect()
		var fits := fr.size.x <= vp.size.x + 1.0 and fr.size.y <= vp.size.y + 1.0
		var cut := 0
		var spill := 0
		var trees := 0
		var cards := 0
		var body: Rect2 = ui._body.get_global_rect()
		for c in ui._frame.find_children("*", "Control", true, false):
			if c.has_meta("tree"):
				trees += 1
				var tr: Rect2 = (c as Control).get_global_rect()
				if tr.position.x < body.position.x - 1.0 or tr.end.x > body.end.x + 1.0:
					spill += 1
					print("SKILLFIT tree out %s %s in %s" % [c.get_meta("tree"), tr, body])
			if not c.has_meta("skill"):
				continue
			cards += 1
			var hr: Rect2 = (c as Control).get_global_rect()
			for l in (c as Node).find_children("*", "Label", true, false):
				var lr: Rect2 = (l as Label).get_global_rect()
				var need: Vector2 = (l as Label).get_minimum_size()
				var wraps: bool = (l as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
				var short := need.y > lr.size.y + 1.0 or (not wraps and need.x > lr.size.x + 1.0)
				var outside := not hr.grow(1.0).encloses(lr)
				if short or outside:
					cut += 1
					print("SKILLFIT cut %s \"%s\" %s need %s in %s" % [c.get_meta("skill"), (l as Label).text, lr, need, hr])
		var ok := fits and cut == 0 and spill == 0 and trees == WSkills.TREES.size() and cards > 20
		all_ok = all_ok and ok
		print("SKILLFIT scale=%s fits=%s trees=%d cards=%d cut=%d spill=%d ok=%s" % [Game.UI_SCALES[sc], fits, trees, cards, cut, spill, ok])
	ui.close_all()
	Game.ui_scale = 1
	Game.apply_display()
	print("SKILLFIT all=%s" % all_ok)
	get_tree().quit()


## Testing aid: trade signs hang behind the named people with a trade, away from the town's middle, on
## open ground (not in a house), with a solid post.
func debug_tradesigns() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var tob: Dictionary = people.get("tobin", {})
	var c := gpos(WPlaces.spos("cinderwick"))
	var near_tobin := false
	var behind := false
	for sg in town_people.signs:
		var n := sg as Node3D
		if not is_instance_valid(n) or tob.is_empty():
			continue
		if n.global_position.distance_to(tob.pos) < 2.5:
			near_tobin = true
			var a := Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length()
			var b := Vector2(tob.pos.x - c.x, tob.pos.z - c.z).length()
			behind = a > b
	var clear := true
	for b in town_build._town_plan("cinderwick"):
		if not b.kind in ["house", "inn"]:
			continue
		var bp := c + Vector3(b.off.x, 0, b.off.y)
		for sg in town_people.signs:
			var n := sg as Node3D
			if is_instance_valid(n) and n.global_position.distance_to(c) < 60.0 and Vector2(n.global_position.x - bp.x, n.global_position.z - bp.z).length() < float(b.fr) * 0.6:
				clear = false
	print("TRADESIGNS some=%s tobin=%s behind=%s clear=%s" % [town_people.signs.size() >= 3, near_tobin, behind, clear])

## Testing aid (call=debug_caravanwalk): the day's caravan seen on its road. Its wheels turn as far as it goes,
## its carters walk with their feet on the ground beside it, and the cart sits on the ground under its wheels.
func debug_caravanwalk() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	for tk in WPlaces.SETTLEMENTS:
		town_roads.safety[tk] = 100
	night = false
	var c := towns.caravan_today()
	if c.is_empty():
		print("CARAVANWALK none")
		get_tree().quit()
		return
	var h: float = float(c.len) * 0.3 / WTowns.CARAVAN_SPEED / DAY_SECONDS * 24.0
	clock = float(c.out) + h
	var at := towns.caravan_pos(c, towns.caravan_along(c))
	player.place(at + Vector3(6, 1.0, 0), 0.0)
	await get_tree().create_timer(2.0).timeout
	var a0 := towns.caravan_along(c)
	var spin0: float = (towns._wheels[0] as Node3D).rotation.x
	var walk0: float = (towns._carters[0] as Figure).walk
	await get_tree().create_timer(3.0).timeout
	var a1 := towns.caravan_along(c)
	var spin: float = (towns._wheels[0] as Node3D).rotation.x - spin0
	var walk: float = (towns._carters[0] as Figure).walk - walk0
	var stride: float = (towns._carters[0] as Figure).stride
	# The wheels roll the road's distance: turned (in radians) by what it went over the wheel's radius
	var rolled := absf(spin * WTowns.WHEEL_R - (a1 - a0)) < 0.5
	var feet := 0.0
	for f in towns._carters:
		var gp: Vector3 = (f as Node3D).global_position
		feet = maxf(feet, absf(gp.y - terrain.height_at(gp.x, gp.z)))
	var wheels := 0.0
	for wh in towns._wheels:
		var wp: Vector3 = (wh as Node3D).global_position
		wheels = maxf(wheels, absf(wp.y - WTowns.WHEEL_R - terrain.height_at(wp.x, wp.z)))
	print("CARAVANWALK went=%.1f spin=%.2f rolled=%s walk=%.2f stride=%.2f feet=%.3f wheels=%.3f" % [a1 - a0, spin, rolled, walk, stride, feet, wheels])

## Smelting (0.43): the dunes' scrap gives red ore, not red iron; a furnace (open from the first rung) burns
## deadwood to charcoal and smelts ore with it; nothing is smelted away from a furnace; the Kiln's forge serves
## too; a smith gets one more iron each smelt; and red iron already carried (an older save) still spends.
func debug_smelt() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var r_ore := -1
	var r_char := -1
	var r_ice := -1
	for i in Items.RECIPES.size():
		var rc: Dictionary = Items.RECIPES[i]
		if rc.get("furnace", false):
			match str(rc.id):
				"red_iron": r_ore = i
				"charcoal": r_char = i
				"ice_iron": r_ice = i
	var open_first: bool = "furnace" in WBuildTiers.RUNGS[0].pieces
	# The ground gives ore
	var rr := RandomNumberGenerator.new()
	rr.seed = 7
	var dunes_at := Vector3.ZERO
	for nd in nodes:
		if nd.kind == "scrap" and land_at(nd.pos) == "dunes":
			dunes_at = nd.pos
			break
	var got := {}
	for k in 200:
		for it in _land_finds("scrap", dunes_at, rr):
			got[it[0]] = true
	var ore_ok: bool = got.has("red_ore") and not got.has("red_iron")
	# Away from any furnace: shown, but not made here
	inv.add("wood", 6)
	inv.add("red_ore", 2)
	inv.add("ice_ore", 1)
	ui.debug_bench = false
	var away: bool = not ui.at_furnace() and not WUI.made_here(Items.RECIPES[r_ore], false, false, false)
	var where: String = WUI.made_at(Items.RECIPES[r_ore])
	# A furnace beside the pilgrim
	var p := player.global_position + Vector3(3, 0, 0)
	builder._rq_build(1, "furnace", gpos(Vector2(p.x, p.z)), 0.0)
	await get_tree().create_timer(1.0).timeout
	var built := false
	for pid in pieces:
		if pieces[pid].kind == "furnace":
			built = true
	var near: bool = ui.at_furnace()
	ui.open_inventory("craft")
	await get_tree().process_frame
	var iron0 := inv.count("red_iron")
	trades.trade = ""
	ui._make(Items.RECIPES[r_char])
	var charcoal := inv.count("charcoal")
	ui._make(Items.RECIPES[r_ore])
	var one: bool = inv.count("red_iron") == iron0 + 1 and inv.count("red_ore") == 1 and inv.count("charcoal") == charcoal - 1
	trades.trade = "smith"
	ui._make(Items.RECIPES[r_ore])
	var smith: bool = inv.count("red_iron") == iron0 + 3 and inv.count("red_ore") == 0
	trades.trade = ""
	ui.close_all()
	# A chest beside the furnace, with no campfire about, is drawn on as a bench's is
	var cp := player.global_position + Vector3(-3, 0, 1.5)
	builder._rq_build(1, "chest", gpos(Vector2(cp.x, cp.z)), 0.0)
	await get_tree().create_timer(1.0).timeout
	var cid := ""
	for pid in pieces:
		if pieces[pid].kind == "chest" and pieces[pid].pos.distance_to(cp) < 4.0:
			cid = "p%d" % pid
	var no_fire: bool = base_at(player.global_position, 0.0, true) < 0
	inv.take("scrap", inv.count("scrap"))
	inv.add("scrap", 3)
	if cid != "":
		_rq_put(1, cid, "scrap", 3)
		inv.take("scrap", 3)
	inv.take("wood", inv.count("wood"))
	inv.add("wood", 3)
	var chest_ok: bool = no_fire and cid in base_chests() and stock_count("scrap") == 3 and inv.count("scrap") == 0
	# The furnace's own screen: charcoal burned, then scrap from the chest drawn into bar iron, each taking time
	ui.open_furnace()
	await get_tree().process_frame
	var panel_ok: bool = ui._panel_name == "furnace" and is_instance_valid(ui._fart) and ui._fpid >= 0
	var fp: int = ui._fpid
	inv.take("charcoal", inv.count("charcoal"))
	ui._fsel = "bar_iron"
	ui._redraw()
	var short_ok: bool = ui._smelt_most(ui._furnace_recipe()) == 0
	ui._fsel = "charcoal"
	ui._smelt(1)
	await get_tree().process_frame
	var started: bool = not smelt_job(fp).is_empty() and smelt_done(fp) == 0 and inv.count("wood") == 0 and ui._fart.lit
	_rq_smelt_take(1, fp)   # nothing is ready yet: nothing comes out
	var early_ok: bool = inv.count("charcoal") == 0
	clock += 1.05
	var ready_ok: bool = smelt_done(fp) == 1 and smelt_left(fp) == 0.0
	_rq_smelt_take(1, fp)
	await get_tree().process_frame
	var took_ok: bool = inv.count("charcoal") == 2 and smelt_job(fp).is_empty()
	ui._fsel = "bar_iron"
	var bars0 := stock_count("bar_iron")
	ui._smelt(1)
	var busy_ok: bool = not smelt_job(fp).is_empty()
	ui._smelt(1)   # a furnace at work takes nothing more
	clock += 0.55
	_rq_smelt_take(1, fp)
	await get_tree().process_frame
	var bar_ok: bool = stock_count("bar_iron") == bars0 + 2 and stock_count("scrap") == 0 and inv.count("charcoal") == 1 and ui.furnace_smelts == 2
	# Raked out before it is done: the makings come back
	inv.add("wood", 3)
	ui._fsel = "charcoal"
	ui._smelt(1)
	_rq_smelt_stop(1, fp)
	var stop_ok: bool = inv.count("wood") == 3 and smelt_job(fp).is_empty()
	ui.close_all()
	print("SMELT ui chest=%s panel=%s short=%s started=%s early=%s ready=%s took=%s busy=%s bar=%s stop=%s rows=%d" % [chest_ok, panel_ok, short_ok, started, early_ok, ready_ok, took_ok, busy_ok, bar_ok, stop_ok, WUI.furnace_recipes().size()])
	# An older save's red iron still spends on Hal's first piece, with no furnace in it
	var spends: bool = stock_has_all({"red_iron": 3})
	# The Kiln's forge smelts for anyone
	var kiln_ok := false
	if WPlaces.SETTLEMENTS.has("kiln"):
		var kp: Vector2 = WPlaces.spos("kiln")
		player.place(gpos(kp) + Vector3(0, 0.5, 0), 0.0)
		await get_tree().create_timer(0.5).timeout
		kiln_ok = not ui.at_furnace()   # the Kiln has no furnace of the pilgrim's: smelting wants one
	print("SMELT open_first=%s recipes=%s ore=%s away=%s where=%s built=%s near=%s charcoal=%d one=%s smith=%s spends=%s kiln=%s ice=%s" % [
		open_first, r_ore >= 0 and r_char >= 0 and r_ice >= 0, ore_ok, away, where, built, near, charcoal, one, smith, spends, kiln_ok,
		str(Items.RECIPES[r_ice].cost) if r_ice >= 0 else "-"])
	get_tree().quit()


## Footfalls: every ground the pilgrim can stand on has takes (ash, marsh mud and shallow water among them), the
## ground under the feet is read as such, and each step also moves the gear the pilgrim carries.
func debug_footfalls() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var takes := true
	for g in ["sand", "grass", "gravel", "snow", "stone", "wood", "ash", "mud", "wade"]:
		takes = takes and not Level.takes_of("step_" + g).is_empty()
	var gear := Level.takes_of("gear").size()
	# Find a spot of ash and one of marsh, and stand on each
	var found := {}
	for i in 4000:
		var p := Vector2(randf_range(-2500, 2500), randf_range(-2500, 2500))
		var b: String = terrain.biome_name(p.x, p.y)
		if b in ["ash", "marsh"] and not found.has(b) and terrain.weights(p.x, p.y)[terrain.BIOMES.find(b)] > 0.8:
			found[b] = p
		if found.size() == 2:
			break
	var read := {}
	for b in found:
		var p: Vector2 = found[b]
		player.place(gpos(p) + Vector3(0, 0.1, 0), 0.0)
		for i in 20:
			await get_tree().physics_frame
		read[b] = player._ground()
	player.water_y = player.global_position.y + 0.4
	var wading: String = player._ground()
	player.water_y = -INF
	player._footfall(false)
	var gear_on: bool = player._gear.playing and player._gear.stream != null
	print("FOOTFALLS takes=%s gear=%d ash=%s marsh=%s wade=%s gear_on=%s" % [takes, gear, read.get("ash", "?"), read.get("marsh", "?"), wading, gear_on])
	get_tree().quit()


## Foes' feet: a beast running in on the open ground is heard stepping (soft pads and claws), and a great one
## treads heavily; a pack's footfalls are held to a few a frame.
## Testing aid: the far forms and the sea's things speak in their own voices (LesserSpeeb.VOICE): every sound
## they name has takes, a borrowed cry is turned into its own, each falls with its own last cry, and the idle
## sounds come on their own near a pilgrim.
func debug_farvoices() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var missing: Array = []
	for k in LesserSpeeb.VOICE:
		var v: Dictionary = LesserSpeeb.VOICE[k]
		var names: Array = v.get("swap", {}).values()
		for key in ["last", "rise", "gather", "moan"]:
			if v.has(key):
				names.append(v[key])
		if v.has("idle"):
			names.append(v.idle[0])
		for n in names:
			if n != "" and Level.takes_of(n).size() < 2 and not missing.has(n):
				missing.append(n)
	var at: Vector3 = player.global_position + Vector3(0, 0.5, -8)
	var nyk := spawn_at("nykur", at)
	await get_tree().physics_frame
	var swapped: bool = nyk._voiced("shriek_2") == "nykur_scream" and nyk._voiced("bite") == "bite"
	var plain := spawn_at("rusher", at + Vector3(3, 0, 0))
	await get_tree().physics_frame
	swapped = swapped and plain._voiced("shriek_2") == "shriek_2"
	var wyrm_silent_pain: bool = spawn_at("serpent", at + Vector3(-3, 0, 0))._voiced("pain_beast") == ""
	LesserSpeeb.voices_heard.clear()
	var foes := []
	for k in ["gaunt", "draugr", "bloater", "weed_eel", "lampeater"]:
		foes.append(spawn_at(k, at + Vector3(randf_range(-4, 4), 0, randf_range(-2, 2))))
	for i in 600:   # ten seconds near a pilgrim
		await get_tree().physics_frame
	var idle := ["gaunt_click", "draugr_moan", "sack_slosh", "eel_hiss", "lampeater_bellow"].filter(func(n): return LesserSpeeb.voices_heard.has(n) or (n == "sack_slosh" and LesserSpeeb.voices_heard.has("sack_moan")))
	LesserSpeeb.last_cries.clear()
	for k in ["gaunt", "draugr", "nykur", "kulshedra", "serpent"]:   # (the Bell-Wound keeps to its drowned tower)
		var e := spawn_at(k, at + Vector3(0, 0, 4))
		await get_tree().physics_frame
		e.die(true)
	var lasts: Array = LesserSpeeb.last_cries.keys()
	lasts.sort()
	for e in foes:
		if is_instance_valid(e):
			e.die(false)
	print("FARVOICES takes=%s swapped=%s wyrm_pain=%s idle=%d/5 last=%s %s" % [missing.is_empty(), swapped, wyrm_silent_pain, idle.size(), ",".join(lasts), missing])
	get_tree().quit()


## Testing aid: every foe's cries are heard. Each last cry and tell names a sound that has takes (a family name
## like "growl" plays its members); the foes' code-made voices come in several takes.
func debug_cries() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var silent: Array = []
	for k in LesserSpeeb.LAST_CRY:
		if Level.takes_of(LesserSpeeb.LAST_CRY[k]).is_empty():
			silent.append(LesserSpeeb.LAST_CRY[k])
	for k in LesserSpeeb.TELL_SOUND:
		if Level.takes_of(LesserSpeeb.TELL_SOUND[k][0]).is_empty():
			silent.append(LesserSpeeb.TELL_SOUND[k][0])
	var fam := Level.takes_of("growl").size() >= 3 and Level.takes_of("shriek").size() >= 4 and Level.takes_of("critter").size() >= 6
	var takes := ["spider_hiss", "spit", "hiss", "critter_1", "critter_2", "unseen_scream"].all(func(n): return Level.takes_of(n).size() >= 3)
	# The remade voices (tools/make_mob_voices.py): every hurt cry has takes; the Howler's scream rings about as
	# long as its act (1.4 s, before its room's tail); a struck stalker yelps, a struck Unlit only breathes out.
	for k in LesserSpeeb.PAIN_CRY:
		if Level.takes_of(LesserSpeeb.PAIN_CRY[k]).is_empty():
			silent.append(LesserSpeeb.PAIN_CRY[k])
	var voices := ["howl", "death_shriek", "pain_beast", "pain_brute", "pain_human", "unlit_death", "hollow_death", "roar", "troll", "screech"].all(
		func(n): return Level.takes_of(n).size() >= 3)
	var howl_s: float = Level.takes_of("howl")[0].get_length()
	var at: Vector3 = player.global_position + Vector3(0, 0.5, -8)
	var e := spawn_at("rusher", at)
	await get_tree().physics_frame
	var was := LesserSpeeb.pains_heard
	for i in 6:   # several blows at once: no more than one yelp
		e.hurt(5.0, Vector3(0, 0, -1))
	var yelps := LesserSpeeb.pains_heard - was
	e.die(false)
	print("CRIES heard=%s family=%s takes=%s voices=%s howl=%s yelps=%d %s" % [silent.is_empty(), fam, takes, voices,
		howl_s > 1.6 and howl_s < 2.8, yelps, silent])
	get_tree().quit()


func debug_foesteps() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	LesserSpeeb.steps_played = {}
	var at := player.global_position
	var a := spawn_at("rusher", at + Vector3(8, 0, 0))
	var b := spawn_at("cinder_hauler", at + Vector3(-8, 0, 3))
	for e in [a, b]:
		e.set_physics_process(false)   # (its own mind left out: its feet are walked here)
	for i in 30:
		await get_tree().physics_frame
	for e in [a, b]:
		e.global_position = gpos(Vector2(e.global_position.x, e.global_position.z)) + Vector3(0, 0.05, 0)
		e.velocity = Vector3(0, -1, 0)
		e.move_and_slide()
	for i in 12:
		for e in [a, b]:
			e.velocity = Vector3(4.0, 0.0, 0.0)
			e._strides(0.25)
		await get_tree().physics_frame
	var soft := int(LesserSpeeb.steps_played.get("foe_step", 0))
	var heavy := int(LesserSpeeb.steps_played.get("heavy_step", 0))
	# A pack in one frame: no more than three footfalls
	LesserSpeeb.steps_played = {}
	var pack: Array = []
	for i in 8:
		var e := spawn_at("rusher", at + Vector3(6, 0, -6 + i * 1.5))
		e.set_physics_process(false)
		pack.append(e)
	await get_tree().physics_frame
	for e in pack:
		e.global_position = gpos(Vector2(e.global_position.x, e.global_position.z)) + Vector3(0, 0.05, 0)
		e.velocity = Vector3(0, -1, 0)
		e.move_and_slide()
	await get_tree().physics_frame
	for e in pack:
		e._stride = 5.0
		e.velocity = Vector3(4.0, 0.0, 0.0)
		e._strides(0.1)
	var one_frame := int(LesserSpeeb.steps_played.get("foe_step", 0))
	print("FOESTEPS soft=%s heavy=%s capped=%s" % [soft > 3, heavy > 1, one_frame == 3])
	for e in pack + [a, b]:
		if is_instance_valid(e):
			e.queue_free()
	get_tree().quit()


## Testing aid (with a window, SHOT_OUT set to a folder): pictures of the screens of the UI pass, with the
## world's 3D switched off so a software renderer draws them quickly: the pack's tabs, the journal's pages,
## the map, the trade and the small screens.
func debug_uishots() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var out := OS.get_environment("SHOT_OUT")
	for it in [["wood", 34], ["stone", 20], ["roast", 3], ["bandage", 4], ["salts", 1], ["shells", 40], ["herb", 9], ["cloth", 7],
			["coin", 5], ["hatchet", 1], ["tuber_seed", 6], ["scrap", 12], ["salt", 60], ["bone", 4]]:
		inv.add(it[0], it[1])
	get_viewport().disable_3d = true
	var shots := [["pack", func(): ui.open_inventory("pack"); ui._sel = 2; ui._redraw()],
		["wear", func(): ui.open_inventory("wear")], ["craft", func(): ui.open_inventory("craft")],
		["journal", func(): ui._jtab = "tasks"; ui.open_journal()], ["character", func(): ui._jtab = "character"; ui.open_journal()],
		["map", func(): ui.open_map()], ["trade", func(): ui.open_trade()], ["travel", func(): ui.open_travel()],
		["brew", func(): ui.open_brew()], ["shelf", func(): ui.open_shelf()],
		["boons", func(): skills.boon_offer = WSkills.BOONS.keys().slice(0, 3); ui.open_boons("The Ash Beacon")],
		["rest", func(): ui.ask_rest("bed")], ["brand", func(): ui.open_brand()],
		["cat", func(): if cat != null: ui.open_cat()]]
	var only := OS.get_environment("SHOT_ONLY").split(" ", false)
	for s in shots:
		if not only.is_empty() and not s[0] in only:
			continue
		ui.close_all()
		await get_tree().process_frame
		s[1].call()
		for i in 4:
			await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s/ui_%s.jpg" % [out, s[0]], 0.85)
		print("UISHOT ", s[0])
	get_tree().quit()


## Testing aid: a form drawn in code (SculptForm; the Ash Stalker, or foe=brute / foe=spider). Near, it wears its sculpted skin and its feet hold
## still on the ground while down; far, the crowd draws it in one MultiMesh; its hidden head still rides its skull.
func debug_sculptform() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_open()
	await get_tree().create_timer(0.5).timeout
	var foe := "rusher"   # foe=brute (the Bone Hauler) or foe=spider (the Tar Crawler)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foe="):
			foe = a.substr(4)
	var near: Array = []
	var far: Array = []
	for i in 3:
		var e = _spawn_near(foe, player.global_position + Vector3(0, 0, -14), 1.0, 3.0, true)
		if e:
			near.append(e)
	for i in 5:
		var e = _spawn_near(foe, player.global_position + Vector3(0, 0, -70), 1.0, 6.0, true)
		if e:
			far.append(e)
	if foe == "stranger":
		for e in near + far:
			e._talk = 3   # (the man in the coat, already drawn: by day he would only walk off)
	if foe in ["unseen", "harrow"]:
		player.yaw += PI   # (it comes only when you look away)
		player.rotation.y = player.yaw
	var built := near.all(func(e): return _form_of(e) != null and _form_of(e).mesh.mesh != null and _form_of(e).mesh.skin != null)
	# Watch one walk in: each foot that stays down stays put in the world, and is on the ground
	var e0: LesserSpeeb = near[0]
	if e0._fb or foe in ["unseen", "harrow"]:
		e0.mind = "hunt"   # (the Unlit keep calm until they see you; this one comes on)
	var drift := 0.0
	var worst_h := 0.0
	var down_was := {}
	var moved := 0.0
	var start := e0.global_position
	var gaits := {}
	var held := 0
	var slips := 0
	var posed_was := -1
	for f in 150:
		await get_tree().physics_frame
		if not is_instance_valid(e0) or _form_of(e0) == null:
			break
		var sf: SculptForm = _form_of(e0)
		gaits[sf.gait] = true
		if sf.posed == posed_was:
			continue   # (not posed this frame: off screen, or its other frame further off)
		posed_was = sf.posed
		# (not while it is up on another of its pack, or on a rock: its feet are measured against the ground)
		var stand := e0.global_position.y - float(e0.spec.radius) - terrain.height_at(e0.global_position.x, e0.global_position.z)
		if f < 30 or sf.far or sf.gait == "strike" or not e0.is_on_floor() or absf(stand) > 0.25 or e0._buried > 0.0:
			down_was.clear()
			continue
		for li in sf.toes.size():
			var t: Array = sf.toes[li]
			var w: Vector3 = sf.global_transform * (t[0] as Vector3)
			if t[1]:
				if down_was.has(li):
					var dd := Vector2(w.x - down_was[li].x, w.z - down_was[li].z).length()
					held += 1
					if dd > 0.03:
						slips += 1   # (a foot stretched too far is set down again: a shuffle, not a slide)
					else:
						drift = maxf(drift, dd)
				down_was[li] = w
				worst_h = maxf(worst_h, absf(w.y - terrain.height_at(w.x, w.z)))
			else:
				down_was.erase(li)
	moved = start.distance_to(e0.global_position) if is_instance_valid(e0) else 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	var far_hidden := far.filter(func(e): return is_instance_valid(e) and _form_of(e) and _form_of(e).far and not _form_of(e).visible).size()
	var head_ok := is_instance_valid(e0) and not e0.head.visible and (e0._fb.head_node if e0._fb else e0.head).global_position.distance_to(_form_of(e0).head_at()) < 0.3
	var loads := near.filter(func(e): return is_instance_valid(e) and e._load != null and e._load.visible).size()
	var rope_ok := near.all(func(e): return not is_instance_valid(e) or e._rope == null or not e._rope.visible or e._rope.global_position.distance_to(e._load.global_transform * Vector3(0, 0.15, 0.9)) < 0.05)
	print("SCULPTLOAD loads=%d rope=%s" % [loads, rope_ok])
	print("SCULPTFORM built=%s near=%d far=%d far_hidden=%d crowd=%d head=%s moved=%.1f gaits=%s drift=%.3f slips=%d/%d ground=%.3f" % [built, near.size(), far.size(),
		far_hidden, FormCrowd.drawn, head_ok, moved, ",".join(gaits.keys()), drift, slips, held, worst_h])
	# A far one slain falls as itself (still, shown), and the crowd lets it go
	var crowd_was := FormCrowd.drawn
	var slain = far.filter(func(e): return is_instance_valid(e) and _form_of(e) and _form_of(e).far)[0] if far_hidden > 0 else null
	if slain:
		slain.die(true)
		for i in 4:
			await get_tree().process_frame
	var fell: bool = slain != null and is_instance_valid(slain) and _form_of(slain).dead and _form_of(slain).visible
	if slain != null and is_instance_valid(slain) and slain._fb and slain._fb._float:
		# (a ghost or a coal burns out instead: it rises, thins and is gone)
		await get_tree().create_timer(1.5).timeout
		await get_tree().process_frame
		fell = not is_instance_valid(slain)
	print("SCULPTFALL fell=%s crowd=%d->%d" % [fell, crowd_was, FormCrowd.drawn])
	get_tree().quit()



## (testing aid) the form drawn in code that a foe walks in: its own, or its FoeBody's (the Unlit).
func _form_of(e) -> SculptForm:
	if not is_instance_valid(e):
		return null
	if e._sculpt:
		return e._sculpt
	return e._fb.form if e._fb else null

## Testing aid: the Ash Stalker drawn in code, seen near (posed here) and then the same pack drawn by its crowd
## (near_m let down so the crowd takes them), saved to SHOT_OUT_near.png and SHOT_OUT_crowd.png.
func debug_sculptshot() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	_debug_open()
	player.pitch = -0.12
	await get_tree().create_timer(1.0).timeout
	var ahead := -player.global_transform.basis.z
	ahead.y = 0
	ahead = ahead.normalized()
	for i in 4:
		var e = _spawn_near("rusher", player.global_position + ahead * (5.0 + i * 1.6) + ahead.cross(Vector3.UP) * (i - 1.5) * 1.4, 0.0, 0.5, true)
		if e:
			e.set_physics_process(i > 0)   # the first stands where it is, side on
			e.rotation.y = atan2(ahead.x, ahead.z) + PI / 2
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("SHOT_OUT")
	get_viewport().get_texture().get_image().save_png(out + "_near.png")
	SculptForm.near_m = 2.0
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "_crowd.png")
	print("SCULPTSHOT crowd=%d" % FormCrowd.drawn)
	get_tree().quit()


## Test: the day books at work (WDayBook). Every inn has its keeper behind the counter, every stall its keeper
## behind it, the merchants stand behind tables of their wares, Margery serves inside the Lamplit Inn, the folk
## are at the hour's work, the stalls are empty after dusk, and the cost of a busy town's day is small.
func debug_daybook() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 10.0
	night = false
	var db: WDayBook = day_book
	var inns := 0
	var kept_inns := 0
	var stalls := 0
	var kept_stalls := 0
	for k in db.spots:
		for inn in db.spots[k].inns:
			inns += 1
			kept_inns += int(inn.taken)
		for st in db.spots[k].stalls:
			stalls += 1
			kept_stalls += int(st.taken)
	# Margery behind the Lamplit Inn's counter, not in its yard
	var hk := town_build.city_key()
	var lamplit: Dictionary = db.spots[hk].inns.reduce(func(a, b): return b if a.is_empty() or (b.stand as Vector3).distance_to(db.spots[hk].c) > (a.stand as Vector3).distance_to(db.spots[hk].c) else a, {})
	var marg_in: bool = (people.margery.node as Node3D).global_position.distance_to(lamplit.stand) < 0.3
	# The merchants' tables: one before each who sells, between them and the town
	var sellers := 0
	for pid in people:
		var pd: Dictionary = WPlaces.PEOPLE[pid]
		if WDayBook.TABLE_ROLES.has(str(pd.get("role", ""))) and not WDayBook.NO_TABLE.has(pid) and not WDayBook.INNKEEPERS.has(pid):
			sellers += 1
	var tables_n := town_people.tables.size()
	# Facing their buyers: the named merchant's front (+Z) toward their table
	var facing := 0
	for t in town_people.tables:
		var best = null
		for pid in people:
			if (people[pid].node as Node3D).global_position.distance_to(t.global_position) < 1.0:
				best = people[pid].node
		if best != null:
			var to: Vector3 = (t.global_position - best.global_position)
			to.y = 0.0
			facing += int((best as Node3D).global_basis.z.normalized().dot(to.normalized()) > 0.7)
	# Cinderwick at ten in the morning: who is at what
	var k := "cinderwick"
	var c := gpos(WPlaces.spos(k))
	player.place(c + Vector3(0, 0.5, 4), 0.0)
	var here: Array = get_tree().get_nodes_in_group("townsfolk").filter(func(f): return f.town == k and f.book != "")
	for f in here:
		f._book_t = 0.0
	await get_tree().create_timer(14.0).timeout
	var busy := 0
	var acts := {}
	var keeper_in := false
	for f in here:
		if f._hidden:
			continue
		if f.fig.act != "" or f.fig.stride > 0.3:
			busy += 1
		acts[f.fig.act if f.fig.act != "" else ("walking" if f.fig.stride > 0.3 else "idle")] = true
		if f.book == "innkeeper":
			keeper_in = f.global_position.distance_to(f.post.stand) < 0.6 and f.fig.act in ["serve", "stir"]
	# What is in their hands: the act's own tool, and nothing that belongs to something else
	var tools_ok := true
	var tools_seen := {}
	for f in here:
		var fg: Figure = f.fig
		if f._hidden or fg.act == "" or fg.stride > 0.3:
			continue
		var want: String = Figure.ACT_TOOLS.get(fg.act, "")
		if is_instance_valid(fg._held_node) and fg._held_node.visible and want != "keep":
			tools_ok = false
			print("DAYBOOK held %s act=%s book=%s" % [f.who, fg.act, f.book])
		if want != "" and want != "keep":
			if not (fg._props.has(want) and fg._props[want].visible):
				tools_ok = false
				print("DAYBOOK no %s %s act=%s book=%s" % [want, f.who, fg.act, f.book])
			tools_seen[want] = true
	var tob_fig: Figure = people.tobin.fig
	print("DAYBOOK hands ok=%s tools=%s tobin=%s" % [tools_ok, ",".join(tools_seen.keys()), tob_fig.act])
	# After dusk: the stalls are shut, their keepers at the inn or gone home
	clock = weather.dusk() + 1.0
	night = true
	for f in here:
		f._book_t = 0.0
	await get_tree().create_timer(3.0).timeout
	var stall_empty := true
	for f in here:
		if f.book == "stallkeeper" and not f._hidden and f.global_position.distance_to(f.post.stand) < 0.6:
			stall_empty = false
	# Asleep: at two in the morning all are indoors, unseen (walked home from the inn and the fire)
	clock = 2.0
	for f in here:
		f._book_t = 0.0
	await get_tree().create_timer(45.0).timeout
	# (all but the night's own trades: the night watch is on the gate, as its day book says)
	var sleepers := here.filter(func(f): return str(db.block(f.book, 2.0)[0]) == "home")
	# (a digger called home straight from the pans outside the wall at two may still be on the last of the way,
	# not stuck: that counts; in play they come in an hour before dusk)
	var asleep := sleepers.filter(func(f): return f._hidden or (f.place == "home" and not f._way.is_empty() and f._stuck < 1.0)).size()
	for f in sleepers:
		if not f._hidden:
			print("DAYBOOK awake %s book=%s place=%s way=%d stuck=%.1f d=%.1f" % [f.who, f.book, f.place, f._way.size(), f._stuck, f.global_position.distance_to(c)])
	# The cost: the hour's plan for every keeper and walker in the waste, a hundred times
	var all: Array = get_tree().get_nodes_in_group("townsfolk").filter(func(f): return f.book != "")
	var t0 := Time.get_ticks_usec()
	for i in 100:
		for f in all:
			db.block(f.book, float(i % 24), "clear")
	var per_us := float(Time.get_ticks_usec() - t0) / (100.0 * maxf(1.0, all.size()))
	var rain: Array = db.block("stallkeeper", 10.0, "rain")
	print("DAYBOOK inns=%d kept=%d stalls=%d kept=%d margery_in=%s" % [inns, kept_inns, stalls, kept_stalls, marg_in])
	print("DAYBOOK tables=%d sellers=%d facing=%d" % [tables_n, sellers, facing])
	print("DAYBOOK cinderwick folk=%d busy=%d acts=%s keeper_in=%s" % [here.size(), busy, ",".join(acts.keys()), keeper_in])
	print("DAYBOOK dusk stalls_empty=%s night asleep=%d/%d rain=%s" % [stall_empty, asleep, sleepers.size(), rain])
	var hesk_keepers: int = db.keepers.filter(func(f): return f.town == hk).size()
	print("DAYBOOK cost block_us=%.2f folk=%d keepers=%d hesk_keepers=%d fps=%d" % [per_us, all.size(), db.keepers.size(), hesk_keepers, Engine.get_frames_per_second()])
	get_tree().quit()


## Test: every town's written residents (WResidents, from assets/voice/roll.json) are in their town with their own
## voice and lines, those with a post at it (Joss behind Cinderwick's counter, Hugh at its forge), the rest about
## their trade's day: the diggers out past the wall at the pans, the watch at the gates, the boilers at their work by
## the gate road; women without beards; lines that wait for the rain said in the rain; and the new places found in
## every town.
func debug_residents() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 10.0
	night = false
	var db: WDayBook = day_book
	# Every town but the city: all of its written residents put in it, each in their own voice
	var towns := 0
	var placed := 0
	var written := 0
	var short: Array = []
	var voiced := 0
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.SETTLEMENTS[k].get("city", false):
			continue
		var want: int = WResidents.for_town(k).size()
		var got: int = db.residents_in(k)
		written += want
		placed += got
		if want > 0:
			towns += 1
		if got != want:
			short.append("%s %d/%d" % [k, got, want])
	for f in db.residents:
		if is_instance_valid(f) and f._voice != null and f._voice.voice == str(f.crowd.get("id", "")) and not (f.crowd.lines as Array).is_empty():
			voiced += 1
		elif is_instance_valid(f):
			print("RESIDENTS unvoiced %s %s" % [f.crowd.get("id", ""), f._voice.voice if f._voice != null else "-"])
	var hk := town_build.city_key()
	print("RESIDENTS towns=%d placed=%d written=%d short=%s voiced=%d hesk=%d" % [towns, placed, written, short, voiced, db.residents_in(hk)])
	# The posts: Joss keeps Cinderwick's inn, Hugh its forge
	var joss_inn := false
	var hugh_forge := false
	for f in db.keepers:
		if str(f.crowd.get("id", "")) == "cinderwick.joss":
			joss_inn = f.book == "innkeeper"
		if str(f.crowd.get("id", "")) == "cinderwick.hugh":
			hugh_forge = f.book == "smith"
	# Bearded women: none
	var beards := 0
	for f in db.residents:
		if is_instance_valid(f) and str(f.crowd.get("sex", "")) == "f" and int(f.fig.look.get("face", 0)) in [1, 2, 3]:
			beards += 1
	# Every place the new days name is found in every town (and the edge is never in the sea)
	var missing: Array = []
	var wet := 0
	for k in db.spots:
		if WPlaces.SETTLEMENTS[k].get("city", false):
			continue
		for pl in ["gate", "edge", "craft"]:
			for who in ["a", "b", "c", "d"]:
				var sp: Dictionary = db.place_spot(k, pl, k + who)
				if sp.is_empty():
					missing.append(k + ":" + pl)
				elif (sp.stand as Vector3).y < WIsles.SEA_Y + 1.0:
					wet += 1
	# Every trade's day names a place for every hour, in fair weather and foul
	var bad_days: Array = []
	for tr in WDayBook.TRADES:
		for hh in 24:
			for kind in ["clear", "rain", "ashstorm"]:
				var b: Array = db.block(tr, float(hh) + 0.5, kind)
				if not str(b[0]) in ["work", "fire", "inn", "yard", "well", "home", "about", "stall", "gate", "edge", "craft"]:
					bad_days.append(tr)
	print("RESIDENTS joss_inn=%s hugh_forge=%s beards=%d missing=%s wet=%d bad_days=%s" % [joss_inn, hugh_forge, beards, missing, wet, bad_days])
	# Lines that wait for the rain, said only when it rains; a stranger's line for one the town does not know
	var joss: Dictionary = WResidents.for_town("cinderwick").filter(func(r): return str(r.id) == "cinderwick.joss")[0]
	var dry: Array = WChatter.lines_now(joss, 10.0, [])
	var wet_l: Array = WChatter.lines_now(joss, 10.0, ["rain"])
	var rain_line := wet_l.size() > dry.size() and wet_l.any(func(t): return t.contains("Rain"))
	weather.kind = "rain"
	var moods_rain: Array = WResidents.moods(self, "cinderwick")
	weather.kind = "clear"
	print("RESIDENTS rain_line=%s moods=%s" % [rain_line, moods_rain])
	# Cinderwick at ten in the morning: where its people are
	var k := "cinderwick"
	var c := gpos(WPlaces.spos(k))
	var r: float = ward_r(k)
	player.place(c + Vector3(0, 0.5, 4), 0.0)
	var here: Array = db.residents.filter(func(f): return is_instance_valid(f) and f.town == k)
	for f in here:
		f._book_t = 0.0
	await get_tree().create_timer(50.0).timeout
	var busy := 0
	var seen := 0
	var out_pans := 0
	var at_gate := 0
	var diggers := 0
	for f in here:
		if f._hidden:
			continue
		seen += 1
		# (at work, on the way, or walking about and stopping as the folk do, or turned to talk)
		if f.fig.act != "" or f.fig.stride > 0.3 or f.place == "about" or f._wait > 0.0 or f.talking_to != null:
			busy += 1
		else:
			print("RESIDENTS idle %s book=%s place=%s way=%d wait=%.1f" % [f.crowd.get("id", ""), f.book, f.place, f._way.size(), f._wait])
		var off: Vector3 = f.global_position - c
		off.y = 0.0
		if f.book == "digger":
			diggers += 1
			out_pans += int(off.length() > r + 1.0)
			if off.length() <= r + 1.0:
				print("RESIDENTS digger in %s at %.1f place=%s way=%d stuck=%.1f" % [f.crowd.get("id", ""), off.length(), f.place, f._way.size(), f._stuck])
		if f.book == "watch" and absf(off.z) > r - 4.0 and absf(off.x) < 3.0:
			at_gate += 1
	print("RESIDENTS cinderwick here=%d seen=%d busy=%d diggers=%d out=%d watch_at_gate=%d" % [here.size(), seen, busy, diggers, out_pans, at_gate])
	var all: int = get_tree().get_nodes_in_group("townsfolk").size()
	print("RESIDENTS townsfolk=%d fps=%d" % [all, Engine.get_frames_per_second()])
	get_tree().quit()


## Pictures of the day books at work (needs a renderer): a merchant at their table, an innkeeper at the counter,
## stall keepers, Margery, the folk at their acts. Saved as user://daybook_<n>.png.
func debug_daybookshots() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 10.5
	night = false
	if hud.has_method("hide"):
		hud.hide()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 55.0
	cam.current = true
	var shots: Array = []   # [name, the spot looked at, the way the camera looks from]
	var tob: Node3D = people.tobin.node
	shots.append(["tobin", tob.global_position, tob.global_basis.z])
	var seen := {}
	for f in day_book.keepers:
		if f.town == "cinderwick" and not seen.has(f.book):
			seen[f.book] = true
			shots.append([f.book, f.post.stand, Vector3(sin(float(f.post.face)), 0, cos(float(f.post.face)))])
	var hk := town_build.city_key()
	var mk: Vector2 = WCity.SQUARES["market"][0]
	shots.append(["hesk_market", gpos(WPlaces.spos(hk) + mk), Vector3(0.3, 0, 1).normalized()])
	shots.append(["cinder_fire", gpos(WPlaces.spos("cinderwick")), Vector3(0.6, 0, 0.8).normalized()])
	var i := 0
	for s in shots:
		var p: Vector3 = s[1]
		var fwd: Vector3 = s[2]
		fwd.y = 0.0
		fwd = fwd.normalized()
		var far := 9.0 if str(s[0]) in ["hesk_market", "cinder_fire"] else (2.2 if str(s[0]) == "innkeeper" else 3.2)
		player.global_position = p + fwd * 6.0 + Vector3(0, 0.5, 0)
		await get_tree().create_timer(4.0).timeout
		player.global_position = p + fwd * far * 3.0 + Vector3(0, 30, 0)
		cam.global_position = p + fwd * far + Vector3(0, 1.7 + far * 0.15, 0)
		cam.look_at(p + Vector3(0, 0.9, 0), Vector3.UP)
		await get_tree().create_timer(1.0).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://daybook_%d.png" % i)
		print("DAYBOOKSHOT %d %s" % [i, s[0]])
		i += 1

## Darker nights (0.44): moon and sky give almost nothing, and out past any light a foe shows no name or mark;
## a lit lantern, a flare or standing close still shows it.
func debug_darknight() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var away: Vector3 = player.global_position + Vector3(260.0, 0.0, 180.0)
	for i in 12:
		if settlement_at(away, 0.0) == "" and not near_fire(away, 40.0):
			break
		away += Vector3(90.0, 0.0, -40.0)
	away.y = terrain.height_at(away.x, away.z) + 1.0
	player.global_position = away
	clock = 23.0
	night = true
	_apply_time(true)
	await get_tree().create_timer(0.5).timeout
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var at: Vector3 = away + f * 9.0
	at.y = terrain.height_at(at.x, at.z) + 1.0
	var e := spawn_at("rusher", at)
	if e == null:
		print("DARKNIGHT none")
		return
	e.set_physics_process(false)
	await get_tree().create_timer(0.3).timeout
	for i in 72:
		e._bar_tick(1.0 / 60.0)
		await get_tree().physics_frame
	var dark: bool = e.in_dark() and e._dark and e._name_l.modulate.a < 0.05
	e._show_mark("!")
	var mark_hid: bool = e._mark == null or not e._mark.visible
	var rl = player.get("relics")
	var lamp_ok := true
	if rl != null:
		rl.lantern_lit = true
		for i in 72:
			e._bar_tick(1.0 / 60.0)
			await get_tree().physics_frame
		lamp_ok = not e.in_dark() and e._name_l.modulate.a > 0.3
		rl.lantern_lit = false
	e.reveal(3.0)
	var flare: bool = not e.in_dark()
	print("DARKNIGHT moon=%.3f ambient=%.3f dark=%s mark_hid=%s lamp=%s flare=%s" % [sun.light_energy, env.ambient_light_energy, dark, mark_hid, lamp_ok, flare])
	get_tree().quit()


## Testing aid: every foe drawn in code is struck where it is drawn: a ray at its chest and one at its head (from
## its drawn shape's bounds) meet the foe, not only the round at its feet (FORMHITS).
func debug_formhits() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	_debug_open()
	await get_tree().create_timer(0.5).timeout
	var kinds := ["rusher", "brute", "howler", "lurker", "elite", "idol", "spider", "unlit_gun", "unlit_brute", "deacon", "warden",
		"knight", "hollow", "colossus", "saltbone", "stranger", "tunnel_unlit", "ash_weaver", "harrow", "unseen", "gaunt", "draugr", "nykur", "kulshedra", "bloater"]   # (not the sea's: set down on land, they sink back at the sea's next look)
	var missed := []
	var n := 0
	for k in kinds:
		var e = _spawn_near(k, player.global_position + Vector3(0, 0, -12), 1.0, 0.5, true)
		if e == null:
			missed.append(k + ":none")
			continue
		await get_tree().create_timer(0.85).timeout   # (it rises from nothing as it comes: its hit parts are its full size once it has)
		e.set_physics_process(false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var f: SculptForm = _form_of(e)
		if f == null:
			missed.append(k + ":noform")
			e.queue_free()
			continue
		var bb: AABB = f.global_transform * f.mesh.get_aabb()
		var c := bb.get_center()
		# (posed where it stands, in the world, as the next frames of play would: a form some way off is posed every
		# other frame or so, and the Harrow only now and then, so it is stepped on until it has been)
		var was_posed := f.posed
		for _i in 240:
			f.tick(1.0 / 60.0)
			if f.posed != was_posed:
				break
		f.set_process(false)
		await get_tree().physics_frame   # (its hit parts are moving bodies of their own: the world sees them moved
		await get_tree().physics_frame   # once its next step is done)
		var hd: Vector3 = f.head_at()   # (its head, and its trunk: its mesh's bounds are its rest pose's, not its own)
		var tr := hd
		for bn in ["chest", "spine", "body"]:
			var bi := f.skel.find_bone(bn)
			if bi >= 0:
				tr = f.skel.global_transform * f.skel.get_bone_global_pose(bi).origin
				break
		for at in [tr, hd]:
			var from: Vector3 = at + (player.global_position - at).normalized() * 6.0
			from.y = at.y
			var q := PhysicsRayQueryParameters3D.create(from, at + (at - from).normalized() * 0.5, 2 | SculptForm.HIT_LAYER)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			n += 1
			if hit.is_empty() or SculptForm.foe_of(hit.collider) != e:
				missed.append("%s@%.1f" % [k, hd.y - at.y])
		e.queue_free()
		await get_tree().physics_frame
	print("FORMHITS tried=%d missed=%s" % [n, ",".join(missed) if missed.size() > 0 else "none"])
	if DisplayServer.get_name() == "headless":
		get_tree().quit()


## Testing aid: words over people's heads. A line heard in a recorded voice is not written over the speaker
## unless "Words over people's heads" is on (off by default); a murmured line always is.
func debug_speechtext() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	var was: bool = Game.speech_text
	var v := WVoices.new()
	v.spoken = true
	Game.speech_text = false
	var heard_hidden := not WVoices.text_over_head(v)
	Game.speech_text = true
	var heard_shown := WVoices.text_over_head(v)
	Game.speech_text = false
	v.spoken = false
	var murmur_shown := WVoices.text_over_head(v) and WVoices.text_over_head(null)
	v.free()
	Game.speech_text = was
	print("SPEECHTEXT default_off=%s heard_hidden=%s heard_shown=%s murmur_shown=%s" % [Game.speech_text == false, heard_hidden, heard_shown, murmur_shown])
	get_tree().quit()


## Old gear (0.43): broken down at a workbench for half its makings (smelted iron back as scrap), melted down at
## a furnace (the iron back as it went in), and anything but an errand thrown away for good, on a second click.
func debug_recycle() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	ui.debug_bench = false
	# What breaks down, and what does not
	var kinds_ok: bool = not Items.makings("pick").is_empty() and not Items.makings("iron_helm").is_empty() \
		and Items.makings("stew").is_empty() and Items.makings("bar_iron").is_empty() and Items.makings("red_ore").is_empty()
	# Half the makings, rounded down: never more than went in
	var fair := true
	for id in ["pick", "hatchet", "prybar", "hood", "iron_helm", "salt_plate", "clockwork", "lighter"]:
		var m := Items.makings(id)
		if m.is_empty():
			continue
		var put := 0
		for k in m.cost:
			put += int(m.cost[k])
		for fz in [false, true]:
			var back := 0
			for b in Items.break_yield(id, 1, fz):
				back += int(b[1])
			if back <= 0 or back > put:
				fair = false
	var bench_pick: Array = Items.break_yield("pick", 1, false)    # wood 4, bar iron 2 -> 2 wood, 1 scrap
	var furn_pick: Array = Items.break_yield("pick", 1, true)      # -> 2 wood, 1 bar iron
	var bench_ok: bool = bench_pick == [["wood", 2], ["scrap", 1]]
	var furn_ok: bool = furn_pick == [["wood", 2], ["bar_iron", 1]]
	# Away from a bench and a furnace: the pack says where, and breaking does nothing
	for i in inv.slots.size():
		inv.slots[i] = null
	inv.add("pick", 1)
	inv.add("iron_helm", 1)
	inv.add("scrap", 5)
	ui.open_inventory("pack")
	await get_tree().create_timer(0.3).timeout
	var at := func(id: String) -> int:
		for i in inv.slots.size():
			if inv.slots[i] != null and inv.slots[i].id == id:
				return i
		return -1
	ui._break_down(at.call("pick"), 1)
	var away_ok: bool = inv.count("pick") == 1 and inv.count("wood") == 0
	# At the playtest bench (a bench and a furnace both): the pick melts down, its iron back as bar iron
	ui.debug_bench = true
	var wood0 := inv.count("wood")
	var bar0 := inv.count("bar_iron")
	ui._break_down(at.call("pick"), 1)
	var broke: bool = inv.count("pick") == 0 and inv.count("wood") == wood0 + 2 and inv.count("bar_iron") == bar0 + 1
	# The pack screen offers it, and throwing away waits for the second click
	ui._sel = at.call("iron_helm")
	ui._redraw_now()
	var offered := false
	var toss_btn: Button = null
	for b in ui._panel.find_children("*", "Button", true, false):
		if str(b.text).begins_with("Melt down") or str(b.text).begins_with("Break down"):
			offered = true
		if str(b.text) == "Throw away":
			toss_btn = b
	var helm_i: int = at.call("iron_helm")
	var tossed := false
	if toss_btn != null:
		toss_btn.pressed.emit()
		await get_tree().create_timer(0.1).timeout
		var still: bool = inv.count("iron_helm") == 1
		ui._toss(helm_i, 1)
		tossed = still and inv.count("iron_helm") == 0
	# Errands cannot be thrown away
	inv.add("ketil_letter", 1)
	ui._toss(at.call("ketil_letter"), 1)
	var errand_kept: bool = inv.count("ketil_letter") == 1
	print("RECYCLE kinds=%s fair=%s bench=%s furnace=%s away=%s broke=%s offered=%s tossed=%s errand=%s" % [kinds_ok, fair, bench_ok, furn_ok, away_ok, broke, offered, tossed, errand_kept])
	ui.debug_bench = false


## Built ground (0.45): no deadwood, stone or tree stands under a base, nothing rises on its floors, and what was
## under it comes back when it is taken down.
func debug_builtground() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	var me: Vector3 = player.global_position
	var nd: Dictionary = {}
	var bd := INF
	for n in nodes:
		var np: Vector3 = n.pos if n.pos is Vector3 else Vector3(n.pos.x, 0, n.pos.y)
		if n.kind == "tree" and int(n.charges) > 0 and is_instance_valid(n.node) and n.node.visible and np.distance_to(me) < bd:
			bd = np.distance_to(me)
			nd = n
	var tk := ""
	var ti := -1
	var td := INF
	for key in woodcut.stands:
		var trees: Array = woodcut.stands[key].trees
		for i in trees.size():
			var d: float = (trees[i][3] as Vector3).distance_to(me)
			if d < td and not woodcut.felled(key, i):
				td = d
				tk = key
				ti = i
	var made: Array = []
	var g := WBuilder.GRID
	for at in [nd.pos, woodcut.tree(tk, ti)[3]]:
		var ci := floori(at.x / g)
		var cj := floori(at.z / g)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var c := Vector3((ci + dx + 0.5) * g, 0, (cj + dz + 0.5) * g)
				c.y = terrain.height_at(c.x, c.z)
				var pid: int = piece_next
				builder._w_piece(pid, "floor", c, 0.0, 300.0, "camp")
				made.append(pid)
	await get_tree().process_frame
	await get_tree().process_frame
	var node_gone: bool = not nd.node.visible and nd.body.collision_layer == 0
	var tree_gone: bool = woodcut.cleared(tk, ti)
	# Ask for walkers on the floor itself, as a raid would: each must rise past the floor's edge
	var c0: Vector3 = nd.pos
	var rose := 0
	var on_floor := 0
	for k in 8:
		var roster: Array = forms_at(c0)
		var e = _spawn_one(roster[k % roster.size()], c0, 0.0, 3.0, true)
		if e:
			rose += 1
			if built_over(e.global_position):
				on_floor += 1
			e.queue_free()
	for pid in made:
		builder._w_piece_gone(pid)
	await get_tree().process_frame
	await get_tree().process_frame
	var back: bool = nd.node.visible and not woodcut.cleared(tk, ti)
	print("BUILTGROUND node_gone=%s tree_gone=%s rose=%d on_floor=%d back=%s" % [node_gone, tree_gone, rose, on_floor, back])
	get_tree().quit()


## Storeys (0.45): a house three storeys high on one square, with a balcony and a porch roof, built as a pilgrim
## would aim; what is drawn for it (for its cost in draw calls); and through a save. Then a piece moved.
func debug_storeys() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	flags["most_lit"] = 4
	var g := WBuilder.GRID
	var b: WBuilder = builder
	var f: Vector3 = -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var c0: Vector3 = player.global_position + f * 14.0
	var ci := floori(c0.x / g)
	var cj := floori(c0.z / g)
	var base: float = b._cell_base(ci, cj)
	var mid := func(i: int, j: int, y: float) -> Vector3: return Vector3((i + 0.5) * g, y, (j + 0.5) * g)
	var n0: int = pieces.size()
	# Three floors, each a storey over the last, as the aim on each finds it
	var heights: Array = []
	for s in 3:
		var y: float = b._deck_height("floor", ci, cj, base, base + s * 3.0 + 0.2)
		heights.append(y)
		b._rq_build(1, "floor", mid.call(ci, cj, y), 0.0)
		await get_tree().process_frame
	var stacked: bool = heights == [base, base + 3.0, base + 6.0] and b._floor_tops(ci, cj).size() == 3
	var capped: bool = b._deck_height("floor", ci, cj, base, base + 9.0) == INF   # three is the most
	# Walls about each storey: the aim on that storey's floor picks it
	var edges := [[Vector3((ci + 0.5) * g, 0, cj * g), 0.0], [Vector3((ci + 0.5) * g, 0, (cj + 1) * g), 0.0],
		[Vector3(ci * g, 0, (cj + 0.5) * g), PI * 0.5], [Vector3((ci + 1) * g, 0, (cj + 0.5) * g), PI * 0.5]]
	var walls := 0
	for s in 3:
		for e in edges:
			var at: float = b._edge_base(e[0], base + s * 3.0 + 1.0)
			var before: int = pieces.size()
			b._rq_build(1, "doorway" if s == 0 and e == edges[0] else ("window" if s > 0 and e == edges[1] else "wall"), Vector3(e[0].x, at, e[0].z), e[1])
			await get_tree().process_frame
			if pieces.size() == before + 1 and absf(at - (base + s * 3.0)) < 0.01:
				walls += 1
	# A pitched roof over the top storey: the deck aimed at a storey already held is passed over
	var ry: float = b._deck_height("slope", ci, cj, base, base + 3.0)
	b._rq_build(1, "slope", mid.call(ci, cj, base + 9.0), 0.0)
	await get_tree().process_frame
	var roofed: bool = ry == base + 9.0 and b._occupied("roof:%d:%d" % [ci, cj], base + 9.0)
	# A balcony one square out from the second storey, with a railing, and a porch roof over the door
	var by: float = b._deck_height("floor", ci + 1, cj, b._cell_base(ci + 1, cj), base + 3.2)
	b._rq_build(1, "floor", mid.call(ci + 1, cj, by), 0.0)
	b._rq_build(1, "railing", Vector3((ci + 2) * g, by, (cj + 0.5) * g), PI * 0.5)
	var py: float = b._deck_height("roof", ci, cj - 1, b._cell_base(ci, cj - 1), base + 3.0)
	b._rq_build(1, "roof", mid.call(ci, cj - 1, py), 0.0)
	await get_tree().process_frame
	var balcony: bool = absf(by - (base + 3.0)) < 0.01 and absf(py - (base + 3.0)) < 0.01
	# The upper storeys stand on what is under them: no footings, no posts
	var footed := 0
	var upper_ok := 0
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in ["floor", "wall", "window", "doorway"] and float(pc.pos.y) > base + 2.0 and floori(pc.pos.x / g) <= ci:   # (the balcony stands on posts)
			upper_ok += 1
			if pc.node.get_meta("footed", true):
				footed += 1
	# A fire on the ground floor, the floor above for its roof, is snug
	b._rq_build(1, "campfire", mid.call(ci, cj, base + 0.15), 0.0)
	await get_tree().process_frame
	var fire := -1
	for pid in pieces:
		if pieces[pid].kind == "campfire":
			fire = pid
	_w_fuel(fire, world_hours() + 10.0)
	_snug.clear()
	var snug: bool = snug_fire(fire)
	# What it costs to draw: each mesh surface is a draw call (before shadows)
	var draws := 0
	var meshes := 0
	for pid in pieces:
		for mi in pieces[pid].node.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh and (mi as MeshInstance3D).is_visible_in_tree():
				meshes += 1
				draws += (mi as MeshInstance3D).mesh.get_surface_count()
	var built: int = pieces.size() - n0
	# Through a save
	var d: Dictionary = world_data()
	var before_s := {}
	for pid in pieces:
		before_s[pid] = [pieces[pid].kind, snappedf(float(pieces[pid].pos.y), 0.01), pieces[pid].key]
	for pid in pieces.keys():
		b._w_piece_gone(pid)
	await get_tree().process_frame
	for pid in d.pieces:
		var p: Array = d.pieces[pid]
		b._w_piece(int(pid), p[0], p[1], p[2], p[3], str(p[5].get("style", "camp")))
	var saved := pieces.size() == before_s.size()
	for pid in before_s:
		saved = saved and pieces.has(pid) and [pieces[pid].kind, snappedf(float(pieces[pid].pos.y), 0.01), pieces[pid].key] == before_s[pid]
	# Move: take up the railing and set it on the balcony's far side; a chest moved keeps what is in it
	var rail := -1
	for pid in pieces:
		if pieces[pid].kind == "railing":
			rail = pid
	b._rq_build(1, "chest", mid.call(ci + 3, cj + 3, terrain.height_at((ci + 3.5) * g, (cj + 3.5) * g)), 0.0)
	await get_tree().process_frame
	var chest := -1
	for pid in pieces:
		if pieces[pid].kind == "chest":
			chest = pid
	containers["p%d" % chest] = [["wood", 7]]
	b._rq_move(1, rail, Vector3((ci + 1.5) * g, by, (cj + 1) * g), 0.0)
	var to: Vector3 = mid.call(ci + 5, cj + 3, terrain.height_at((ci + 5.5) * g, (cj + 3.5) * g))
	b._rq_move(1, chest, to, 1.0)
	await get_tree().process_frame
	var moved: bool = pieces[rail].pos.distance_to(Vector3((ci + 1.5) * g, by, (cj + 1) * g)) < 0.01 and pieces[rail].key == b.key_of("railing", pieces[rail].pos, 0.0) \
		and pieces[chest].pos.distance_to(to) < 0.01 and pieces[chest].node.global_position.distance_to(to) < 0.01 and containers.has("p%d" % chest)
	# and not onto a place already held: a wall onto the storey's other wall
	var w0 := -1
	var w1 := -1
	for pid in pieces:
		if pieces[pid].kind == "wall" and absf(float(pieces[pid].pos.y) - base) < 0.01:
			if w0 < 0:
				w0 = pid
			elif w1 < 0:
				w1 = pid
	var keep: Vector3 = pieces[w0].pos
	b._rq_move(1, w0, pieces[w1].pos, float(pieces[w1].yaw))
	await get_tree().process_frame
	var held: bool = pieces[w0].pos == keep
	print("STOREYS stacked=%s capped=%s walls=%d/12 roofed=%s balcony=%s upper=%d footed=%d snug=%s saved=%s moved=%s held=%s" % [stacked, capped, walls, roofed, balcony, upper_ok, footed, snug, saved, moved, held])
	print("STOREYS draw: %d pieces, %d meshes, %d surfaces" % [built, meshes, draws])
	get_tree().quit()


## Test: Saint Hesk's crowd (overhaul Phase 2, folk in three tiers; bible: Day books, Saint Hesk's Crossing).
## The drawn roll is out of doors by the bible's hours (many by day, few at night); in the market at mid-morning
## the near ones are full townspeople within 48 m and the rest a crowd drawn from afar, none beyond 150 m; the
## near figure stands where the crowd's did, and has the same look; the crowd's own work a frame stays small for
## each person; and all of it sleeps when no pilgrim is by the city.
func debug_heskcrowd() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k := town_build.city_key()
	var cr: WCityCrowd = city.crowd
	var c := gpos(WPlaces.spos(k))
	var hours := [3.0, 6.5, 10.0, 12.5, 15.0, 19.0, 20.5, 0.0]
	var by_h: Array = hours.map(func(h): return cr.out_at(h))
	weather.kind = "clear"
	clock = 10.0
	player.place(gpos(WPlaces.spos(k) + Vector2(70, 6)) + Vector3(0, 0.5, 0), 0.0)
	for i in 300:
		await get_tree().process_frame
	var pp: Vector3 = player.global_position
	var near_bad := 0
	var far_shown := 0
	var in_view := 0
	var agree := 0
	var agree_of := 0
	var same_look := true
	var named_near := 0   # written residents drawn near, with their name and own voice
	for p in cr.roll:
		var d: float = (p.pos as Vector3).distance_to(pp)
		if p.node != null:
			in_view += 1
			if d > WCityCrowd.NEAR_OUT + 2.0:
				near_bad += 1
			var f: WTownsfolk = p.node
			var lk := Figure.townsman(str(p.who).hash(), k)
			lk.merge(p.look_fix, true)
			if f.fig and str(f.fig.look) != str(Figure.clean(lk)):
				same_look = false
			if not (p.res as Dictionary).is_empty() and f.who == str(p.res.id) and str(f.crowd.get("name", "")) == str(p.res.name):
				named_near += 1
			if p.state == "at" and not f._goal.is_empty():
				agree_of += 1
				if (f._goal.stand as Vector3).distance_to((p.spot as Dictionary).stand) < 0.6:
					agree += 1
		elif p.mi != null and (p.mi as Node3D).visible:
			in_view += 1
			if d > WCityCrowd.MID + 5.0:
				far_shown += 1
	var near_day := cr.near_n
	var mid_day := cr.mid_n
	# The crowd's own work, over a while: µs a frame for each person it draws from afar
	var us := 0
	var per := 0
	for i in 120:
		await get_tree().process_frame
		us += cr.cost_us
		per += cr.mid_n + cr.near_n
	var per_us := float(us) / maxf(float(per), 1.0)
	# A promotion's cost: a person made near, timed
	var lone := {}
	for p in cr.roll:
		if p.node == null and p.state != "hidden":
			lone = p
			break
	var t0 := Time.get_ticks_usec()
	cr._promote(lone)
	var promote_ms := (Time.get_ticks_usec() - t0) / 1000.0
	cr._demote(lone)
	var t1 := Time.get_ticks_usec()
	Figure._baked.clear()
	Figure.baked(Figure.townsman(12345, k))
	var bake_ms := (Time.get_ticks_usec() - t1) / 1000.0
	# The evening: fewer about
	clock = 20.5
	for i in 200:
		await get_tree().process_frame
	var eve := 0
	for p in cr.roll:
		if (p.node != null and (p.node as Node3D).visible) or (p.mi != null and (p.mi as Node3D).visible):
			eve += 1
	# Away from the city: all of it put away
	player.place(gpos(WPlaces.spos(k) + Vector2(0, 600)) + Vector3(0, 0.5, 0), 0.0)
	for i in 10:
		await get_tree().process_frame
	var left := 0
	for p in cr.roll:
		if (p.node != null) or (p.mi != null and (p.mi as Node3D).visible):
			left += 1
	print("HESKCROWD roll=%d byhour=%s day=%d near=%d mid=%d near_bad=%d far_shown=%d agree=%d/%d same_look=%s" % [
		cr.roll.size(), str(by_h), in_view, near_day, mid_day, near_bad, far_shown, agree, agree_of, same_look])
	print("HESKCROWD written=%d of=%d named_near=%d" % [cr.written_n, WResidents.for_town(k).size(), named_near])
	print("HESKCROWD cost per_us=%.1f promote_ms=%.1f bake_ms=%.1f baked=%d evening=%d asleep=%s left=%d" % [
		per_us, promote_ms, bake_ms, cr.baked_n, eve, cr.asleep, left])
	get_tree().quit()


## Testing aid: pictures of Saint Hesk's crowd (SHOT_OUT=<path prefix>): a townsperson's full figure beside the
## same look baked for the crowd from afar (folk_far.gdshader), and the market and a ring street at mid-morning.
func debug_heskcrowdshot() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var k := town_build.city_key()
	var c := gpos(WPlaces.spos(k))
	weather.kind = "clear"
	clock = 10.0
	var out := OS.get_environment("SHOT_OUT")
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 3000.0
	cam.fov = 50.0
	# Side by side, on open ground outside the city: near figures (left) and the same looks baked (right)
	var at := gpos(WPlaces.spos(k) + Vector2(0, 160))
	player.place(at + Vector3(0, 0.5, -30), 0.0)
	for i in 3:
		var look := Figure.townsman(("folk%d" % (hash(k) + 20000 + i * 131)).hash(), k)
		var f := Figure.new().setup(look)
		f.arms_forward = false
		add_child(f)
		f.global_position = at + Vector3(-2.6 + i * 0.8, 0, 0)
		var mi := MeshInstance3D.new()
		mi.mesh = Figure.baked(look)
		mi.material_override = WCityCrowd.far_material()
		add_child(mi)
		mi.global_position = at + Vector3(0.6 + i * 0.8, 0, 0)
	cam.global_position = at + Vector3(0, 1.3, 4.2)
	cam.look_at(at + Vector3(0, 0.95, 0), Vector3.UP)
	cam.current = true
	await get_tree().create_timer(4.0).timeout
	get_viewport().get_texture().get_image().save_png("%s_side.png" % out)
	# The market and a ring street, with the crowd about
	var views := [[Vector2(58, 4), Vector2(76, -2), 1.7], [Vector2(70, -14), Vector2(70, 10), 1.7],
		[Vector2.from_angle(0.5) * 82.0, Vector2.from_angle(0.9) * 82.0, 1.7], [Vector2(150, 40), Vector2(40, 0), 40.0]]
	for i in views.size():
		var v: Array = views[i]
		player.place(gpos(WPlaces.spos(k) + v[0]) + Vector3(0, 0.5, 0), 0.0)
		cam.global_position = gpos(WPlaces.spos(k) + v[0]) + Vector3(0, v[2], 0)
		cam.look_at(gpos(WPlaces.spos(k) + v[1]) + Vector3(0, 1.4, 0), Vector3.UP)
		cam.fov = 70.0
		await get_tree().create_timer(6.0).timeout
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, i])
		print("HESKSHOT %d near=%d mid=%d" % [i, city.crowd.near_n, city.crowd.mid_n])


## Testing aid (call=debug_landshots): the Ash Plains, the Rust Dunes and the Dead Forest seen from the eye at
## noon and at dusk, saved to /tmp/claude-0/land_<land>_<hour>.png (each land its own world, Phase 2).
func debug_landshots() -> void:
	# No frames drawn while the world is made and settles (run with --fixed-fps 60, so waits in frames keep
	# their game time); drawn again for the last frames before each picture
	RenderingServer.render_loop_enabled = false
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	DirAccess.make_dir_recursive_absolute("/tmp/claude-0")
	var spot := _land_spots()
	var hours: Array = Array(OS.get_environment("HOURS").split(",")) if OS.get_environment("HOURS") != "" else ["12", "18.6"]
	for bn in ["ash", "dunes", "forest"]:
		if not spot.has(bn):
			print("LANDSHOT no spot for ", bn)
			continue
		var at: Vector3 = spot[bn]
		player.place(at + Vector3(0, 0.3, 0), 0.0)
		for hr in hours:
			clock = float(hr)
			_apply_time(true)
			player.face(at + Vector3(40, 0, -30))
			for i in 240:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for i in 6:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = false
			get_viewport().get_texture().get_image().save_png("/tmp/claude-0/" + OS.get_environment("SHOTDIR") + "/land_%s_%s.png" % [bn, hr])
			print("LANDSHOT ", bn, " ", hr)
	get_tree().quit()


## One open spot well inside each land of the waste, away from towns and home's gentle ground.
func _land_spots() -> Dictionary:
	var spot := {}
	var r := RandomNumberGenerator.new()
	r.seed = 11
	for i in 8000:
		var p := Vector3(r.randf_range(-1800, 1800), 0, r.randf_range(-1800, 1800))
		var bn := land_at(p)
		if spot.has(bn) or not bn in WTerrain.BIOMES:
			continue
		var wt: PackedFloat32Array = terrain.weights(p.x, p.z)
		if wt[WTerrain.BIOMES.find(bn)] < 0.85 or (bn != "ash" and gentle_at(p)) or settlement_at(p, 60.0) != "" or base_at(p, 0.0, true) >= 0 or terrain.road_at(p.x, p.z) > 0.0:
			continue
		if terrain.normal_at(p.x, p.z).y < 0.93:
			continue
		spot[bn] = gpos(Vector2(p.x, p.z))
	return spot


## Test (call=debug_landways): each land its own world (WLands). The sky, sun and wind follow the land underfoot;
## the dunes' soft sand slows a walker off the road but not a rider; the forest hushes a shot; ash devils are the
## same from the clock alone and give once to one who stands in them; an ash storm in the dunes is a sand storm;
## the dunes' crests and troughs are painted apart; the dunes have their own sound bed.
func debug_landways() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	weather.set_kind("clear", 900.0, 0.0)
	weather.k = 0.0
	var spot := _land_spots()
	var skies := {}
	for bn in ["ash", "dunes", "forest"]:
		player.place(spot[bn] + Vector3(0, 0.3, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
		lands._survey(player.global_position)
		var want: Color = lands._want.top
		skies[bn] = want.is_equal_approx(want) and Vector3(want.r - WLands.SKY[bn].top.r, want.g - WLands.SKY[bn].top.g, want.b - WLands.SKY[bn].top.b).length() < 0.03
	var sky_ok: bool = skies.values().all(func(v): return v)
	# The sun and the wind, eased to the forest's own
	player.place(spot["forest"] + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	lands._survey(player.global_position)
	for i in 200:
		lands._process(0.1)
	_apply_time(true)
	var dim: bool = sun.light_energy < 1.45 * 0.9 and lands.wind_k < 0.6
	var hush := lands.hush_at(player.global_position)
	var open_hush := lands.hush_at(spot["ash"])
	# A shot 40 m off sounds about 6 dB softer in the trees than on the open plain (sim_shot, the ear's side)
	await get_tree().process_frame
	var db_forest := sim_shot("pistol", false, gpos(Vector2(player.global_position.x + 40.0, player.global_position.z)))
	player.place(spot["ash"] + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var db_open := sim_shot("pistol", false, gpos(Vector2(player.global_position.x + 40.0, player.global_position.z)))
	var sim_hush := db_open - db_forest > 4.0 and db_forest > 0.0
	# Soft sand: off the road on foot, slowed; on a cat, not
	player.place(spot["dunes"] + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	player.velocity = Vector3.ZERO
	lands._survey(player.global_position)
	var slowed := player.land_slow
	var n: Vector3 = terrain.normal_at(player.global_position.x, player.global_position.z)
	player.velocity = -Vector3(n.x, 0, n.z).normalized() * 3.4   # straight up the slope
	var up := lands._soft_here(player.global_position)
	player.mount = Node3D.new()
	var riding := lands._soft_here(player.global_position)
	player.mount.free()
	player.mount = null
	# A sand storm in the dunes
	weather.set_kind("ashstorm", 900.0, 0.0)
	weather.k = 1.0
	lands._survey(player.global_position)
	var sand_storm := weather.label(false) == "Sand storm" and weather.hardship(player.global_position).begins_with("The sand")
	weather.set_kind("clear", 900.0, 0.0)
	weather.k = 0.0
	# The ground: a dune's crest brighter than its trough
	var hi := -1.0
	var lo := 9.0
	for i in 64:
		var q: Vector3 = spot["dunes"] + Vector3(i * 2.0, 0, 0)
		var wq: PackedFloat32Array = terrain.weights(q.x, q.z)
		if wq[1] < 0.8:
			continue
		var c: Color = terrain._vcolor(q.x, q.z, 0.0, Vector3.UP, wq)
		hi = maxf(hi, c.get_luminance())
		lo = minf(lo, c.get_luminance())
	var ridged := hi - lo > 0.08
	# Ash devils: found from the clock alone, the same twice, and one stood in gives once
	player.place(spot["ash"] + Vector3(0, 0.3, 0), 0.0)
	await get_tree().create_timer(0.3).timeout
	var p := player.global_position
	var found := {}
	var same := true
	for k in 120:
		clock = 10.0 + k * 0.05
		lands._devils_near(p)
		var ids: Array = lands.devils.map(func(d): return d.id)
		lands._devils_near(p)
		same = same and ids == lands.devils.map(func(d): return d.id)
		for d in lands.devils:
			found[d.id] = d
		if found.size() >= 1 and not lands.devils.is_empty():
			break
	var gave := false
	var once := false
	if not lands.devils.is_empty():
		var d: Dictionary = lands.devils[0]
		# Walk to where it stands at its height (well into its life) and wait in it
		var mid := float(d.t0) + float(d.life) * 0.5
		clock = fposmod(mid * 24.0 / DAY_SECONDS, 24.0)
		day = int(floor(mid * 24.0 / DAY_SECONDS / 24.0))
		var at := lands._devil_pos(d, lands.clock_s())
		inv.from_data([])
		player.place(gpos(at) + Vector3(0, 0.3, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
		lands._survey(player.global_position)
		lands._devils_tick(player.global_position, 0.1)
		gave = inv.count("scrap") + inv.count("coin") + inv.count("matches") > 0
		var had := inv.count("scrap") + inv.count("coin") + inv.count("matches")
		lands._devils_tick(player.global_position, 0.1)
		once = inv.count("scrap") + inv.count("coin") + inv.count("matches") == had
	print("LANDWAYS sky=%s dim=%s hush=%.2f open=%.2f soft=%.2f up=%.2f riding=%.2f sand_storm=%s ridged=%s devils=%d same=%s gave=%s once=%s bed=%s simhush=%s" % [sky_ok, dim, hush, open_hush, slowed, up, riding, sand_storm, ridged, found.size(), same, gave, once, _beds.has("sand"), sim_hush])

## Testing aid: the cigarette's own physics and what it does to you. The coal flares under a draw and dulls
## after; the ash sags toward the ground as it grows and falls as a piece that lands and crumbles; a flicked
## end flies forward, strikes and comes to rest on the ground, and its stub is laid there; rain dims the coal
## before it puts it out. Nicotine: a draw reaches the blood some seconds later with a head rush (strong with
## no habit, faint with one); one after another sickens someone new to it (shakier hands, the head swims);
## days of smoking build a habit that fades without, and with a habit a long while without one brings a craving;
## a habit coughs less; it is kept.
func debug_cigphys() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	weather.kind = "clear"
	weather.k = 0.0
	weather.left = 99999.0   # it holds, so no shower puts the cigarette out midway
	inv.add("cigarettes", 6)
	inv.add("lighter", 1)
	smoke("cigarettes")
	await get_tree().create_timer(0.5).timeout
	var c: WSmoke = smoking
	var nic: WNicotine = smokeways.nic
	c._draw_t = 99.0
	await get_tree().create_timer(1.5).timeout
	var heat0 := c._heat
	# A draw: the coal flares, the blood rises after it, with a rush
	var b0 := nic.blood
	c.drew.disconnect(nic.on_draw)   # (no cough to cut this draw short)
	c._draw_t = 0.0
	await get_tree().process_frame
	c._puff = 1.0
	nic.lungs += WNicotine.PER_DRAW
	await get_tree().create_timer(1.1).timeout
	c._draw_t = 99.0
	c.drew.connect(nic.on_draw)
	var heat1 := c._heat
	var col_hot: Color = c._ember_mat.emission
	var rush := 0.0   # its peak, as the habit's is taken below
	for i in 50:
		await get_tree().create_timer(0.1).timeout
		rush = maxf(rush, nic.rush)
	var rose := nic.blood > b0 + 0.3
	await get_tree().create_timer(4.0).timeout
	var dulled := c._heat < heat1 * 0.6
	var flare := heat1 > 0.5 and heat0 < 0.2 and col_hot.g > WSmoke.COAL_IDLE.g + 0.15
	# The ash sags toward the ground (in the cigarette's own space, its end bends down off the line)
	c._ash_k = 0.9
	c._ash_hold = 1.0
	c._place_tip()
	var ash_dir: Vector3 = (c._ash.global_transform.basis.y).normalized()
	var line: Vector3 = -c._cig.global_transform.basis.z.normalized()
	var sags := ash_dir.dot(Vector3.DOWN) > line.dot(Vector3.DOWN) + 0.05
	var char_behind: bool = c._char.position.z > c.tip_local().z
	# It falls: a piece of ash drops and is gone once it lands
	c._shed_ash()
	await get_tree().process_frame
	var piece: Node = null
	for ch in get_children():
		if ch is WSmoke.Flown and (ch as WSmoke.Flown).what == "ash":
			piece = ch
	var ash_flies := piece != null and c._ash_k == 0.0
	await get_tree().create_timer(4.0).timeout
	var ash_gone := ash_flies and not is_instance_valid(piece)   # landed and crumbled
	# Flicked: it flies off before you, strikes, and its stub lies on the ground where it rests
	var got: Array = []   # (a lambda cannot set a local of this function)
	var grab := func(at: Vector3): got.append(at)
	c.stubbed.connect(grab)
	var me: Vector3 = player.global_position
	c.put_out("pinch")
	c.stubbed.disconnect(grab)
	var stub_at: Vector3 = got[0] if not got.is_empty() else Vector3.INF
	var gy: float = terrain.height_at(stub_at.x, stub_at.z) if stub_at != Vector3.INF else -999.0
	var flew: float = Vector2(stub_at.x - me.x, stub_at.z - me.z).length() if stub_at != Vector3.INF else 0.0
	var on_ground := absf(stub_at.y - gy) < 0.08
	var butt_out := false
	for ch in get_children():
		if ch is WSmoke.Flown and (ch as WSmoke.Flown).what == "butt":
			butt_out = true
	# Rain on the coal dims it before it puts it out
	smoke("cigarettes")
	await get_tree().create_timer(0.3).timeout
	c._draw_t = 99.0
	var dry_e: float = c._ember_mat.emission_energy_multiplier
	weather.kind = "rain"
	weather.k = 1.0
	weather.sheltered = false
	await get_tree().create_timer(3.0).timeout
	var wet_e: float = c._ember_mat.emission_energy_multiplier
	await get_tree().create_timer(2.0).timeout
	var rained_out := not c.lit
	weather.kind = "clear"
	weather.k = 0.0
	# Nicotine, someone new to it: three back to back sickens them. What follows only waits on the clock,
	# so it runs at triple speed (the check must finish well inside the runner's 150 s)
	Engine.time_scale = 3.0
	nic.blood = 0.0
	nic.habit = 0.0
	nic.sick = 0.0
	var s_calm: float = player.steady()
	for i in 34:
		nic.lungs += WNicotine.PER_DRAW
		await get_tree().create_timer(0.25).timeout
	await get_tree().create_timer(14.0).timeout
	var sick_k := nic.sick
	var shakier: bool = player.steady() > s_calm * 1.02 and player.nic_sway.length() > 0.0
	# A habit: days of it build one, days without let it fade
	nic.sick = 0.0
	nic.blood = 15.0
	nic.habit = 0.0
	nic._last_h = world_hours() - 0.0
	var h0 := world_hours()
	for d in 5:
		for hr in 16:
			nic._last_h = world_hours() - 1.0
			nic.blood = 15.0
			await get_tree().process_frame
	var built := nic.habit
	# With a habit, a draw barely goes to the head, and the sickness comes much later
	var rush_habit := 0.0
	nic.blood = 2.0
	nic.lungs = 0.0
	nic.rush = 0.0
	nic.lungs += WNicotine.PER_DRAW
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		rush_habit = maxf(rush_habit, nic.rush)
	var bears_more := nic.sick_at() > WNicotine.SICK_AT * 2.0
	# And without one lit, a craving, felt in the hands
	nic.blood = 0.5
	nic.lungs = 0.0
	nic.crave = 0.0
	for i in 20:
		await get_tree().create_timer(0.5).timeout
	var craves := nic.crave > 0.05 and player.nic_shake > 0.0
	# With drink in you, the craving comes sooner and harder
	var crave_sober := nic.crave
	alchemy.drunk = 0.75   # well in drink (kept up: it wears off as it goes)
	nic.crave = 0.0
	var drink_read := false
	for i in 20:
		alchemy.drunk = 0.75
		await get_tree().create_timer(0.5).timeout
		drink_read = drink_read or nic.drunk() > 0.2
	var drink_craves := drink_read and nic.crave > crave_sober
	alchemy.drunk = 0.0
	# Kept
	var kept: Dictionary = smokeways.to_data()
	var k_habit := built
	smokeways.from_data(kept)
	var kept_ok := absf(nic.habit - k_habit) < 0.01
	# Days without: it fades
	nic.blood = 0.0
	for d in 4:
		nic._last_h = world_hours() - 24.0
		await get_tree().process_frame
	var faded := nic.habit < built * 0.6
	Engine.time_scale = 1.0
	print("CIGPHYS flare=%s dulled=%s sags=%s char=%s ash_flies=%s ash_gone=%s flew=%.2f on_ground=%s butt=%s damp=%s out=%s" % [flare, dulled, sags, char_behind, ash_flies, ash_gone, flew, on_ground, butt_out, wet_e < dry_e * 0.7, rained_out])
	print("CIGPHYS nic rose=%s rush=%.2f sick=%.2f shakier=%s habit=%.2f rush_habit=%.2f faint=%s bears=%s craves=%s drink=%s kept=%s faded=%s" % [rose, rush, sick_k, shakier, built, rush_habit, rush_habit < rush * 0.5, bears_more, craves, drink_craves, kept_ok, faded])


## Testing aid: the Lamp-Horse (WHorse). Wendel's Shed is planned on the salt; its strongbox is shut before four
## fires and gives the ledger and the block after. The frame is set down, the parts go on in order, the tank takes
## lamp oil, it carries its rider fast on hard ground and slowly on soft, burns oil by the ground it covers, foes
## hear it, it stops dry, and it is kept in the save.
func debug_lamphorse() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	var shed_planned := false
	for r in ruins:
		if r.id == "rare_shed":
			shed_planned = r.land == "salt" and land_at(r.pos) == "salt"
	var keep_most = flags.get("most_lit", null)
	flags.erase("most_lit")
	var shut: bool = WHorse.shed_finds(self, "rare_shed_0").is_empty() and WRares.chest_find("rare_shed_0") == ""
	flags["most_lit"] = 4
	var opened: Array = WHorse.shed_finds(self, "rare_shed_0")
	var finds: bool = opened == ["book_ironhorse", "wendel_block"]
	if keep_most == null:
		flags.erase("most_lit")
	else:
		flags["most_lit"] = keep_most
	# The ledger teaches the five parts
	var had_book := flags.has("book_ironhorse")
	flags["book_ironhorse"] = true
	var taught := true
	for p in WHorse.PART_ITEM.values():
		taught = taught and _recipe_shown(p)
	# Set down and fitted, in order
	if horse != null:
		horse.queue_free()
		horse = null
	inv.add("horse_frame", 1)
	var down: bool = WHorse.set_down(self, "horse_frame") and horse != null and horse.parts == ["frame"]
	var h: WHorse = horse
	inv.add("horse_tank", 1)
	h.used()   # the wheels come before the tank: nothing fits
	var order: bool = h.parts == ["frame"]
	inv.add("horse_wheel", 2)
	inv.add("horse_engine", 1)
	inv.add("horse_seat", 1)
	h.used()
	var whole: bool = h.complete() and h.parts == WHorse.PARTS and inv.count("horse_wheel") == 0
	await get_tree().process_frame
	var drawn: bool = h._wheels.size() == 2
	# Dry, it will not go; filled, it rides
	var dry: bool = h.fuel == 0.0 and h.pace(false, 0.1) == 0.0
	var oil0: int = inv.count("oil")
	inv.add("oil", 5)
	h.fill()
	var filled: bool = is_equal_approx(h.fuel, WHorse.TANK) and inv.count("oil") == oil0 + 2
	# Hard ground against soft
	var hard_at := Vector3.INF
	var soft_at := Vector3.INF
	var rr := RandomNumberGenerator.new()
	rr.seed = 77
	for i in 4000:
		var q := Vector3(rr.randf_range(-3000, 3000), 0, rr.randf_range(-3000, 3000))
		if hard_at == Vector3.INF and terrain.road_at(q.x, q.z) > 0.5:
			hard_at = q
		if soft_at == Vector3.INF and land_at(q) in ["dunes", "marsh", "forest"] and terrain.road_at(q.x, q.z) < 0.1 and settlement_at(q, 0.0) == "":
			soft_at = q
		if hard_at != Vector3.INF and soft_at != Vector3.INF:
			break
	var speeds: bool = h.ground_k(hard_at) == WHorse.HARD and h.ground_k(soft_at) == WHorse.SOFT
	# Ridden along: it burns by the ground covered, and foes hear it
	ride_horse()
	var rides: bool = player.mount == h and h.ridden
	var fast: bool = h.pace(false, 0.1) > player.walk_speed * 1.05
	var start: Vector3 = player.global_position
	var f0 := h.fuel
	var heard0 := h.heard_n
	for k in 30:
		var at := start + Vector3(k * 6.0, 0, 0)
		at.y = terrain.height_at(at.x, at.z) + 0.2
		player.global_position = at
		player.velocity = Vector3(12.0, 0, 0)
		await get_tree().process_frame
		if player.mount == null:
			break
	await get_tree().create_timer(1.2).timeout
	var burned: bool = h.fuel < f0 and h.fuel > f0 - 0.2
	var heard: bool = h.heard_n > heard0
	var engine: bool = h._engine.playing and h._engine.stream != null
	# Run dry, it stops where it stands
	h.fuel = 0.00001
	player.global_position += Vector3(5, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	var stopped: bool = player.mount == null and not h.ridden and h.fuel == 0.0
	# Kept in the save, and placed again
	h.fuel = 1.5
	var d: Dictionary = char_data()
	var kept: bool = d.has("horse") and d.horse.parts == WHorse.PARTS and is_equal_approx(float(d.horse.fuel), 1.5)
	horse.queue_free()
	horse = null
	await get_tree().process_frame
	_horse_saved = d.horse
	await get_tree().create_timer(0.3).timeout
	var back: bool = horse != null and horse.complete() and is_equal_approx(horse.fuel, 1.5)
	if horse:
		horse.queue_free()
		horse = null
	if not had_book:
		flags.erase("book_ironhorse")
	print("LAMPHORSE shed=%s shut=%s finds=%s taught=%s down=%s order=%s whole=%s drawn=%s dry=%s filled=%s speeds=%s rides=%s fast=%s burned=%s heard=%s engine=%s stopped=%s kept=%s back=%s" % [
		shed_planned, shut, finds, taught, down, order, whole, drawn, dry, filled, speeds, rides, fast, burned, heard, engine, stopped, kept, back])
	get_tree().quit()


## Testing aid (0.45, Marksman): real hands. The hand's error runs about twelve times from never fired to Olympic,
## a handgun's about 2.3 times a long gun's; down the sights a Sure hand's Machine Gun hits a man at 100 m far more
## often than its Pistol; kneeling and a rest steady it, walking and running spoil it; a foe close sets the nerves
## going (a green hand's more than a practised one's); the kick comes back off the sights, more of it in a
## practised hand; a green hand flinches now and then and a master almost never; and the sights sway down them.
func debug_marksman() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	clock = 12.0
	player.max_health = 100000.0
	player.health = 100000.0
	var hold := func(g: String, lv: int):
		if not g in arms.owned:
			arms.owned.append(g)
		arms[ArmsDB.GUNS[g].slot] = g
		rearm()
		await get_tree().process_frame
		var w = player.weapon
		w._switch = 0.0
		w.draw_named(g)
		w._switch = 0.0
		await get_tree().process_frame
		skills.use = {g: WSkills.shot_need(lv)}
		w._spec_cache.clear()
		w._aim = 1.0
		w._aim_t = 3.0
		w._string = 0
		w._since_beat = 0.5
		w.nerves = 0.0
		w.heart = 70.0
		w.braced = 0.0
		player.cur_speed = 0.0
		player.crouch_k = 0.0
		return w
	# The whole of the hand down the sights (the cone and the sway together), in mrad
	var total := func(w) -> float:
		var c: float = w.shot_cone()
		var a: float = w.sway_amp(false)
		return sqrt(c * c + a * a) * 1000.0
	var ladder: float = Marksman.LONG[0] / Marksman.LONG[20]
	var hands: float = Marksman.HAND[10] / Marksman.LONG[10]
	var w = await hold.call("machine_gun", 8)
	await get_tree().create_timer(0.2).timeout
	w = await hold.call("machine_gun", 8)
	var mg: float = total.call(w)
	var mg_hit := Marksman.hit_chance(mg, 100.0)
	# Kneeling, a rest, walking, running
	player.crouch_k = 1.0
	var kneel: float = total.call(w)
	player.crouch_k = 0.0
	w.braced = 1.0
	var rest: float = total.call(w)
	w.braced = 0.0
	player.cur_speed = float(player.walk_speed)
	var walk: float = total.call(w)
	player.cur_speed = float(player.run_speed)
	var run: float = total.call(w)
	player.cur_speed = 0.0
	# From the hip: a cone of its own, far wider than down the sights
	w._aim = 0.0
	var hip: float = w.shot_cone() * 1000.0
	w._aim = 1.0
	# The nerves: a foe close, green and practised
	var green_calm: float = w.shot_cone()
	w = await hold.call("machine_gun", 0)
	var g_calm: float = w.shot_cone()
	w.nerves = 1.0
	var g_scared: float = w.shot_cone() / g_calm
	w = await hold.call("machine_gun", 18)
	var p_calm: float = w.shot_cone()
	w.nerves = 1.0
	var p_scared: float = w.shot_cone() / p_calm
	w.nerves = 0.0
	var e := spawn_at("rusher", player.global_position + Vector3(0, 0.5, -8))
	e.set_physics_process(false)
	w._nerve_t = 0.0
	await get_tree().create_timer(0.5).timeout
	var felt: float = player.weapon.nerves
	e.die(false)
	# The Pistol at the same rank
	w = await hold.call("pistol", 8)
	var ps: float = total.call(w)
	var ps_hit := Marksman.hit_chance(ps, 100.0)
	var ps_near := Marksman.hit_chance(ps, 7.0)
	# A shot does not spoil itself; the next, too soon, pays; and the sights come back, more so for a practised hand
	Arms.no_flinch = true
	var back := {}
	for lv in [0, 20]:
		w = await hold.call("pistol", lv)
		w._aim = 0.0
		await get_tree().create_timer(0.2).timeout
		w._rec = Vector2.ZERO
		w.shells = 10
		w._cool = 0.0
		player.pitch = 0.0
		w._try_fire()
		var up: float = player.pitch
		await get_tree().create_timer(1.5).timeout
		back[lv] = [up, player.pitch]
	Arms.no_flinch = false
	# Flinches: a green hand's and a master's over many shots (the chance alone, not a fired round)
	var fl := {}
	for lv in [0, 20]:
		w = await hold.call("revolver", lv)
		Arms.flinches = 0
		for i in 400:
			w._hand_error(lv)
		fl[lv] = Arms.flinches
	# The sights sway down them, the green hand's far more
	w = await hold.call("pistol", 0)
	var raw: float = w.sway_amp(false)
	w.debug_aim = true
	await get_tree().create_timer(0.6).timeout
	var ys: Array = []
	for i in 8:
		await get_tree().create_timer(0.15).timeout
		ys.append(player.pitch)
	w.debug_aim = false
	var moved: float = (float(ys.max()) - float(ys.min())) * 1000.0
	w = await hold.call("pistol", 20)
	var pro: float = w.sway_amp(false)
	# Fire modes and technique: ten rounds down the string, full auto scatters more than burst, single not at all,
	# and a green hand far more than a practised one; kneeling helps a practised hand more; a practised grip kicks less
	var scat := {}
	for lv in [0, 20]:
		for fm in ["auto", "burst", "semi"]:
			w = await hold.call("machine_gun", lv)
			arms["fmode"] = {"machine_gun": fm}
			var c0: float = w.shot_cone()
			w._string = 10
			scat["%s%d" % [fm, lv]] = w.shot_cone() / c0
			if w.gun() != "machine_gun" or w.rank() != lv:
				print("MARKSMAN wrong gun ", w.gun(), " ", w.rank())
	arms["fmode"] = {}
	var kn := {}
	var gk := {}
	for lv in [0, 20]:
		w = await hold.call("machine_gun", lv)
		var stand: float = w.pos_k("long")
		player.crouch_k = 1.0
		kn[lv] = w.pos_k("long") / stand
		player.crouch_k = 0.0
		gk[lv] = Marksman.grip(lv, "hand")
	# A full-auto string of 15 from the shoulder, standing, with no hand on the mouse: run once with the kick's
	# randomness off (what a perfect pull-down could cancel) and once with it on. What is left between them, with
	# the cone, is the miss no mouse can take back, in mrad: a green hand's is wide, a master's small
	var wild := {}
	for lv in [0, 20]:
		var paths := []
		for steady_run in [true, false]:
			w = await hold.call("machine_gun", lv)
			arms["fmode"] = {"machine_gun": "auto"}
			w._aim = 1.0
			w.shells = 99
			w._rec = Vector2.ZERO
			Arms.no_flinch = steady_run
			seed(7)
			player.yaw = 0.0
			player.pitch = 0.0
			var pts := []
			for k in 15:
				var cone: float = w.shot_cone() if k > 0 else 0.0
				pts.append([player.yaw, player.pitch, cone])
				w._cool = 0.0
				w._try_fire()
				w._recover(0.095, 1.0)
			paths.append(pts)
		Arms.no_flinch = false
		var sum := 0.0
		for k in 15:
			var dy: float = paths[1][k][0] - paths[0][k][0]
			var dp: float = paths[1][k][1] - paths[0][k][1]
			var cn: float = paths[1][k][2]
			sum += dy * dy + dp * dp + 2.0 * cn * cn
		wild[lv] = sqrt(sum / 15.0) * 1000.0
	arms["fmode"] = {}
	print("MARKSMAN wild_green=%.1f wild_master=%.1f green_100yd=%d%%" % [wild[0], wild[20], int(100.0 * Marksman.hit_chance(wild[0] / sqrt(2.0), 91.0, 0.15))])
	print("MARKSMAN auto=%.2f/%.2f burst=%.2f semi=%.2f kneel_green=%.2f kneel_pro=%.2f grip=%.2f/%.2f" % [scat.auto0, scat.auto20,
		scat.burst0, scat.semi0, kn[0], kn[20], gk[0], gk[20]])
	print("MARKSMAN ladder=%.1f hands=%.2f mg=%.2f pistol=%.2f mg100=%d pistol100=%d pistol7=%d" % [ladder, hands, mg, ps,
		int(mg_hit * 100.0), int(ps_hit * 100.0), int(ps_near * 100.0)])
	print("MARKSMAN kneel=%s rest=%s walk=%s run=%s hip=%s green_scared=%.2f pro_scared=%.2f felt=%.1f" % [kneel < mg * 0.85, rest < kneel,
		walk > mg * 2.0, run > walk * 1.5, hip > green_calm * 1000.0 * 5.0, g_scared, p_scared, felt])
	print("MARKSMAN kicked=%s came_back=%s left=%s flinch_green=%d flinch_master=%d sway=%s moved=%s" % [back[0][0] > 0.01,
		back[0][1] < back[0][0] * 0.6 and back[20][1] < back[20][0] * 0.2, back[0][1] > back[20][1], fl[0], fl[20], raw > pro * 8.0, moved > 1.0])
	get_tree().quit()


## Testing aid: what in each town (and the city) cuts into what else. Each settlement is built again, unbatched, and
## every solid shape of it is tested against the other solid things put up with it (shrunk a few centimetres, so
## things that only touch are not counted); and the loose things with no body of their own (a stool, wares, a
## washing line) by their drawn box. Prints the count for each town and the worst of them. TOWNS=a,b for some.
func debug_townclip() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var only: Array = Array(OS.get_environment("TOWNS").split(",", false))
	var total := 0
	var loose_total := 0
	var worst := {}
	for k in WPlaces.SETTLEMENTS:
		if not only.is_empty() and not only.has(k):
			continue
		var s0 := get_child_count()
		town_build._build_settlement(k)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var roots: Array = []
		for i in range(s0, get_child_count()):
			roots.append(get_child(i))
		_clip_tags = {}
		var c := gpos(WPlaces.spos(k))
		var plan := town_build._town_plan(k)
		for r in roots:
			if not r is Node3D:
				continue
			var off := Vector2((r as Node3D).global_position.x - c.x, (r as Node3D).global_position.z - c.z)
			var tag := "%s@(%.0f,%.0f)" % [str(r.get_class()), off.x, off.y]
			for b in plan:
				if (b.off as Vector2).distance_to(off) < 0.5:
					tag = "%s@(%.0f,%.0f)" % [b.kind, off.x, off.y]
			_clip_tags[r] = tag
		var res: Array = clip_audit(roots)
		total += res[0].size()
		loose_total += res[1].size()
		print("TOWNCLIP %s solid=%d loose=%d" % [k, res[0].size(), res[1].size()])
		for e in (res[0] + res[1]).slice(0, int(OS.get_environment("SHOW")) if OS.get_environment("SHOW") != "" else 12):
			print("TOWNCLIP   ", e)
		worst[k] = res[0].size() + res[1].size()
	print("TOWNCLIP all solid=%d loose=%d" % [total, loose_total])
	get_tree().quit()


## Which solid things under roots cut into one another, and which loose things cut into a solid one:
## [[descriptions of solid pairs], [descriptions of loose ones]]. Things are told apart by their bodies.
func clip_audit(roots: Array) -> Array:
	var bodies: Array = []
	for r in roots:
		for b in (r as Node).find_children("*", "CollisionObject3D", true, false) + ([r] if r is CollisionObject3D else []):
			# (the folk who walk the town are asked about as they walk: debug_folkclip)
			if (b as CollisionObject3D).collision_layer & 1 and not b is Area3D and not (b.get_parent() is WTownsfolk):
				bodies.append(b)
	var mine := {}
	for b in bodies:
		mine[(b as CollisionObject3D).get_rid()] = b
	var space := get_world_3d().direct_space_state
	var seen := {}
	var solid: Array = []
	for b in bodies:
		for cs in (b as Node).get_children():
			if not cs is CollisionShape3D or (cs as CollisionShape3D).disabled:
				continue
			var sh := _shrunk((cs as CollisionShape3D).shape, 0.06)
			if sh == null or (sh is BoxShape3D and (sh as BoxShape3D).size[(sh as BoxShape3D).size.min_axis_index()] < 0.03):
				continue   # (a rug's sheet lies under what stands on it)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = sh
			q.transform = (cs as CollisionShape3D).global_transform
			q.collision_mask = 1
			q.exclude = [(b as CollisionObject3D).get_rid()]
			for hit in space.intersect_shape(q, 16):
				var o = mine.get(hit.rid)
				if o == null or o == b:
					continue
				if _clip_joined(b, o):
					continue
				var key := [mini(b.get_instance_id(), o.get_instance_id()), maxi(b.get_instance_id(), o.get_instance_id())]
				if seen.has(key):
					continue
				seen[key] = true
				# how deep: the furthest apart of the pairs of points where the two meet
				var q2 := PhysicsShapeQueryParameters3D.new()
				q2.shape = (cs as CollisionShape3D).shape
				q2.transform = q.transform
				q2.collision_mask = 1
				q2.exclude = [(b as CollisionObject3D).get_rid()]
				var depth := 0.0
				var pts: Array = space.collide_shape(q2, 32)
				var dp := Vector3.ZERO
				for i in range(0, pts.size() - 1, 2):
					if ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).length() > depth:
						depth = ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).length()
						dp = (pts[i] as Vector3)
				solid.append("%.2fm %s  x  %s  at %s" % [depth, _clip_name(b), _clip_name(o), str(dp.snapped(Vector3.ONE * 0.1))])
	# The loose things: a node whose meshes have no body anywhere above or below them
	var loose: Array = []
	for r in roots:
		for mi in (r as Node).find_children("*", "MeshInstance3D", true, false):
			var top: Node = mi
			# the prop as placed (WIsleLife.put): the scene's root, a child of what it was put on
			while top.get_parent() and not roots.has(top.get_parent()) and top.get_parent().scene_file_path == "" and top.scene_file_path == "":
				top = top.get_parent()
			if top.scene_file_path == "" or top.has_meta("_clip_seen"):
				continue
			top.set_meta("_clip_seen", true)
			if not top.find_children("*", "CollisionObject3D", true, false).is_empty():
				continue
			var bb := _local_box(top as Node3D)
			if bb.size.length() < 0.15:
				continue
			var bs := BoxShape3D.new()
			bs.size = (bb.size * (top as Node3D).global_basis.get_scale() * 0.8).max(Vector3.ONE * 0.02)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = bs
			var gx := (top as Node3D).global_transform
			q.transform = Transform3D(gx.basis.orthonormalized(), gx * bb.get_center())
			q.collision_mask = 1
			for hit in space.intersect_shape(q, 4):
				var o = mine.get(hit.rid)
				if o == null:
					continue
				loose.append("%s (loose)  in  %s  at %s" % [_clip_name(top), _clip_name(o), str(q.transform.origin.snapped(Vector3.ONE * 0.1))])
				break
	return [solid, loose]


## Whether two bodies are meant to run into one another: the frame of one building (its floor slab, its kit walls
## meeting at the corners and standing in the slab), or the pieces of one wall built to close its seams ("joined":
## the city wall's stretches and its towers).
func _clip_joined(a: Node, b: Node) -> bool:
	if _clip_meta(a, "joined") and _clip_meta(b, "joined"):
		return true
	for x in [a, b]:
		for cs in (x as Node).get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D and ((cs as CollisionShape3D).shape as BoxShape3D).size.y < 0.05:
				return true   # (a rug: what stands on it stands in its sheet)
	if _clip_root(a) == _clip_root(b):
		for pr in [[a, b], [b, a]]:
			if _clip_frame(pr[0]) and not _clip_frame(pr[1]) and pr[0].get_parent() == _clip_root(a):
				# the house's floor and what stands on it, inside its walls
				var root := _clip_root(a) as Node3D
				var lp: Vector3 = root.global_transform.affine_inverse() * (pr[1] as Node3D).global_position
				var foot := _clip_floor(pr[0])
				if foot != Vector2.ZERO and absf(lp.x) < foot.x * 0.5 - 0.1 and absf(lp.z) < foot.y * 0.5 - 0.1:
					return true
	return _clip_root(a) == _clip_root(b) and _clip_frame(a) and _clip_frame(b)


## The plinth a house stands on (its own body's widest box, flat and under its floor), as its width and depth.
func _clip_floor(fb: Node) -> Vector2:
	var best := Vector2.ZERO
	for cs in fb.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D and (cs as CollisionShape3D).position.y < 0.0:
			var sz := ((cs as CollisionShape3D).shape as BoxShape3D).size
			if sz.x * sz.z > best.x * best.y:
				best = Vector2(sz.x, sz.z)
	return best


func _clip_frame(b: Node) -> bool:
	var p := b.get_parent()
	if p != null and p.get_parent() == self:
		return true   # (the house's own body: its floor, ramp, porch posts and chimney)
	return _clip_meta(b, "footed")


func _clip_meta(n: Node, m: String) -> bool:
	for i in 3:
		if n == null or n == self:
			return false
		if n.has_meta(m):
			return true
		n = n.get_parent()
	return false


func _clip_root(n: Node) -> Node:
	while n != null and n.get_parent() != self:
		n = n.get_parent()
	return n


## A shape a little smaller all round (so a touch is not a cut), or null for one that cannot be asked about.
func _shrunk(s: Shape3D, by: float) -> Shape3D:
	if s is BoxShape3D:
		var b := BoxShape3D.new()
		b.size = ((s as BoxShape3D).size - Vector3.ONE * by * 2.0).max(Vector3.ONE * 0.01)
		return b
	if s is CapsuleShape3D:
		var c := CapsuleShape3D.new()
		c.radius = maxf(0.01, (s as CapsuleShape3D).radius - by)
		c.height = maxf(c.radius * 2.0, (s as CapsuleShape3D).height - by * 2.0)
		return c
	if s is CylinderShape3D:
		var y := CylinderShape3D.new()
		y.radius = maxf(0.01, (s as CylinderShape3D).radius - by)
		y.height = maxf(0.02, (s as CylinderShape3D).height - by * 2.0)
		return y
	if s is SphereShape3D:
		var p := SphereShape3D.new()
		p.radius = maxf(0.01, (s as SphereShape3D).radius - by)
		return p
	return null   # (a building's drawn faces: the others are asked against it)


func _local_box(n: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	var inv := n.global_transform.affine_inverse()
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var xf: Transform3D = inv * (mi as Node3D).global_transform
		var a: AABB = xf * m.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return bb


## What a thing is, for the clip list: the placed thing it is part of (a plan's kind where it is one), and the
## model or node it is within that.
var _clip_tags := {}


func _clip_name(n: Node) -> String:
	var q: Node = n
	var model := ""
	while q != null and q.get_parent() != self:
		if model == "" and q.scene_file_path != "":
			model = q.scene_file_path.get_file().get_basename()
		q = q.get_parent()
	var tag: String = _clip_tags.get(q, str(q.name) if q else "?")
	if model == "" and n is CollisionObject3D:
		for cs in n.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape:
				var sh: Shape3D = (cs as CollisionShape3D).shape
				model = sh.get_class().replace("Shape3D", "") + (str((sh as BoxShape3D).size.snapped(Vector3.ONE * 0.01)) if sh is BoxShape3D else "")
				break
	var lp := Vector3.ZERO
	if q is Node3D and n is Node3D:
		lp = (q as Node3D).global_transform.affine_inverse() * (n as Node3D).global_position
	if OS.get_environment("WHERE") != "":
		var chain := str(n.name)
		var up: Node = n.get_parent()
		while up != null and up != q:
			chain = str(up.name) + "/" + chain
			up = up.get_parent()
		model += " " + chain
	return "%s[%s (%.1f,%.1f,%.1f)]" % [tag, model, lp.x, lp.y, lp.z]


## Testing aid: whether the townsfolk (and the city's crowd, near and far) walk into what stands in a town or
## into one another. Stands a pilgrim at each town's fire by day and watches its folk for a while: each frame,
## who stands inside something solid (a knee-to-head shape at their place, not the floor they stand on), and
## which two stand closer than 0.45 m. Prints a count for each town of person-frames and of people.
## TOWNS=a,b for some (default: cinderwick, kiln, the city); FRAMES=n (default 900).
func debug_folkclip() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var want: Array = Array(OS.get_environment("TOWNS").split(",", false))
	if want.is_empty():
		want = ["cinderwick", "kiln", town_build.city_key()]
	var frames := int(OS.get_environment("FRAMES")) if OS.get_environment("FRAMES") != "" else 720
	weather.kind = "clear"
	var all_in := 0
	var all_close := 0
	for k in want:
		clock = 10.0
		var c := gpos(WPlaces.spos(k))
		var stand := c + Vector3(0, 0, 4.0)
		stand.y = terrain.height_at(stand.x, stand.z) + 0.5
		player.place(stand, 0.0)
		for i in 240:
			await get_tree().process_frame
		var space := get_world_3d().direct_space_state
		var probe := CapsuleShape3D.new()
		probe.radius = 0.2
		probe.height = 1.1
		var in_frames := 0
		var close_frames := 0
		var in_who := {}
		var close_who := {}
		var mid_in := 0
		var eg: Array = []
		var t0 := Time.get_ticks_msec()
		for fr in frames:
			await get_tree().physics_frame
			if OS.get_environment("WHO") != "" and fr % 60 == 0:
				for f in get_tree().get_nodes_in_group("townsfolk"):
					if (f as WTownsfolk).who in OS.get_environment("WHO").split(","):
						var tf := f as WTownsfolk
						print("WHO %s to=%s place=%s pos=%s way=%s probe=%s stuck=%.1f wait=%.1f leg=%.1f routed=%s known=%s open=%s proc=%s" % [tf.who, str((tf._to - c).snapped(Vector3.ONE * 0.1)), tf.place, str((tf.global_position - c).snapped(Vector3.ONE * 0.1)),
							str(tf._way.map(func(q): return (q - c).snapped(Vector3.ONE * 0.1))), str(tf._probe_way), tf._stuck, tf._wait, tf._leg_t, tf._leg_routed,
							WWalkGrid.known(tf._grid, tf.global_position) if not tf._grid.is_empty() else false, WWalkGrid.open_at(tf._grid, tf.global_position) if not tf._grid.is_empty() else true, tf.is_processing()])
			# Who is here: the townsfolk drawn near, the named, and the city's crowd from afar
			var folk: Array = []
			var skip: Array = [player.get_rid()]
			for f in get_tree().get_nodes_in_group("townsfolk"):
				var tf := f as WTownsfolk
				if tf == null or not tf.is_visible_in_tree() or tf._hidden or tf.global_position.distance_to(stand) > 60.0:
					continue
				folk.append([tf.who + "(" + tf.place + ("" if tf._way.is_empty() else ",walking") + ")", tf.global_position, true])
				if is_instance_valid(tf._body):
					skip.append(tf._body.get_rid())
			for pid in people:
				var pn = people[pid].get("node")
				if pn is Node3D and is_instance_valid(pn) and (pn as Node3D).is_visible_in_tree() and (pn as Node3D).global_position.distance_to(stand) < 60.0:
					folk.append([pid, (pn as Node3D).global_position, false])
					var bd = (pn as Node).get_meta("body", null)
					if bd is CollisionObject3D:
						skip.append((bd as CollisionObject3D).get_rid())
			if k == town_build.city_key() and city != null and city.crowd != null:
				for p in city.crowd.roll:
					if p.node == null and p.mi != null and (p.mi as Node3D).visible and (p.mi as Node3D).global_position.distance_to(stand) < 150.0:
						folk.append(["crowd%d" % int(p.i), (p.mi as Node3D).global_position, false])
			for e in folk:
				var at: Vector3 = e[1]
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = probe
				q.transform = Transform3D(Basis(), at + Vector3(0, 0.35 + 0.55 + 0.2, 0))
				q.collision_mask = 1
				q.exclude = skip
				var hits := space.intersect_shape(q, 1)
				if not hits.is_empty():
					in_frames += 1
					in_who[e[0]] = true
					if str(e[0]).begins_with("crowd"):
						mid_in += 1
					if eg.size() < 14 and not eg.any(func(x): return x[0] == e[0]):
						var col: Object = hits[0].collider
						eg.append([e[0], "%s in %s at %s" % [str(e[0]), _clip_name(col as Node) if col is Node else "?", str((at - c).snapped(Vector3.ONE * 0.1))]])
			for i in folk.size():
				for j in range(i + 1, folk.size()):
					var a: Vector3 = folk[i][1]
					var b: Vector3 = folk[j][1]
					if absf(a.y - b.y) < 1.0 and Vector2(a.x - b.x, a.z - b.z).length() < 0.45:
						close_frames += 1
						var pk := str(folk[i][0]) + "+" + str(folk[j][0])
						if not close_who.has(pk) and close_who.size() < 6:
							eg.append([pk, "close: %s at %s" % [pk, str((a - c).snapped(Vector3.ONE * 0.1))]])
						close_who[pk] = true
		print("FOLKCLIP %s frames=%d secs=%.0f in_solid=%d people=%d (crowd_far=%d) close=%d pairs=%d" % [k, frames,
			(Time.get_ticks_msec() - t0) / 1000.0, in_frames, in_who.size(), mid_in, close_frames, close_who.size()])
		for e in eg:
			print("FOLKCLIP   ", e[1])
		all_in += in_frames
		all_close += close_frames
	print("FOLKCLIP all in_solid=%d close=%d tiles=%d tile_ms=%.1f" % [all_in, all_close, WWalkGrid.built_tiles, WWalkGrid.last_tile_us / 1000.0])
	get_tree().quit()


## The thicker forest: the undergrowth lies thick in the trees and thin on the plain, and each tile of
## woods keeps to a few kinds of tree (a batch, so a draw, each) however many trees it holds.
func debug_growth() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var spot := _land_spots()
	var n := {}
	for bn in ["forest", "ash"]:
		player.place(spot[bn] + Vector3(0, 0.3, 0), 0.0)
		await get_tree().create_timer(0.3).timeout
		growth.relay(player.global_position)
		n[bn] = growth.multimesh.visible_instance_count
	var again := growth.cell(Vector2i(3, -7)) == growth.cell(Vector2i(3, -7))
	var tiles := 0
	var most := 0
	var trees := 0
	var batches := 0
	for c in get_children():
		if not (c is Node3D) or c.get_child_count() < 2 or not (c.get_child(0) is StaticBody3D) or not (c.get_child(1) is MultiMeshInstance3D):
			continue
		var g: Vector3 = c.global_position
		if terrain.biome_name(g.x, g.z) != "forest":
			continue
		var kinds := 0
		for m in c.get_children():
			if m is MultiMeshInstance3D:
				kinds += 1
				batches += 1
				trees += m.multimesh.instance_count
		tiles += 1
		most = maxi(most, kinds)
	print("GROWTH forest=%d ash=%d thick=%s same=%s tiles=%d kinds=%d trees=%d batches=%d capped=%s" % [n.forest, n.ash,
		n.forest > 1500 and n.forest > n.ash * 4, again, tiles, most, trees, batches, most <= WTrees.TILE_KINDS])
	get_tree().quit()


## The sounds that replaced code-made ones or filled silences (0.46): the doors' takes, the tossed pack item, the
## whistle's takes (and that it still plays), and the Lamp-Horse's engine as a seamless forward loop.
func debug_newsounds() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	var counts := []
	for n in ["door_open", "door_close", "door_iron_open", "door_iron_close", "door_locked", "door_knock", "drop", "whistle"]:
		counts.append("%s=%d" % [n, Level.takes_of(n).size()])
	var eng = Level.takes_of("horse_engine")
	var looped: bool = eng.size() == 1 and eng[0] is AudioStreamWAV and (eng[0] as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	var p: AudioStreamPlayer = WWhistle.play(self)
	var whistled: bool = p != null and p.playing and p.stream is AudioStreamOggVorbis
	sfx("door_open", 0.0, player.global_position + Vector3(2, 0, 0))
	sfx("drop", -8)
	print("NEWSOUNDS %s" % " ".join(counts))
	print("NEWSOUNDS engine_loop=%s whistled=%s" % [looped, whistled])
	get_tree().quit()


## Testing aid: a settings save with empty or wrong-kind values (a NaN written to JSON comes back as null)
## still loads whole: what follows them is kept, not left at defaults for the next save to write over.
func debug_settingsnull() -> void:
	await get_tree().create_timer(1.0).timeout
	var keep := FileAccess.get_file_as_string(Game.SAVE_PATH)
	var d = JSON.parse_string(keep) if keep != "" else null
	if not d is Dictionary:
		Game.save()
		d = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE_PATH))
	d["pxp"] = 4321
	d["milk"] = null
	d["sensitivity"] = null
	d["blood"] = null
	d["found"] = null
	d["toggles"] = {"aim": null}
	d["stats"] = {"kills": 77, "saucers": null, "odd": [1]}
	d["binds"] = {"jump": [null, 32.0]}
	d["pad_binds"] = {"jump": [[]]}
	d["ui_scale"] = 2
	d["player_name"] = "Nullwalker"
	Game.write_safe(Game.SAVE_PATH, JSON.stringify(d))
	Game.player_name = ""
	Game.stats["kills"] = 0
	Game.load_save()
	var later: bool = Game.player_name == "Nullwalker" and Game.ui_scale == clampi(2, 0, Game.UI_SCALES.size() - 1)
	var kept: bool = Game.pxp == 4321 and int(Game.stats.get("kills", 0)) == 77 and int(Game.stats.get("saucers", -1)) == 0
	var json_nan: bool = JSON.parse_string(JSON.stringify({"x": NAN})).x == null   # why it matters
	print("SETTINGSNULL later=%s kept=%s json_nan_null=%s" % [later, kept, json_nan])
	if keep != "":
		Game.write_safe(Game.SAVE_PATH, keep)
	get_tree().quit()


## Testing aid: what is kept in a Pack-Cat's 8 places is still there after the pilgrim is loaded again
## (the cat is placed after the pack is filled, so those places were cut off on every load).
func debug_packcatload() -> void:
	await get_tree().create_timer(2.0).timeout
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	if cat == null:
		cat = WCat.new().setup(self, WCat.FACES[0], false)
		add_child(cat)
	if not skills.boons.has("pack_cat"):
		skills.boons.append("pack_cat")
	_apply_skills()
	var n := inv.general_size()
	inv.slots[n - 1] = {"id": "scrap", "n": 7}
	inv.slots[n - 9] = {"id": "cloth", "n": 3}
	var d := char_data().duplicate(true)
	# As a load at the start does: no cat is here yet while the pack is filled (it is placed a moment later),
	# and the pack is as small as a new pilgrim's
	dismount()
	cat.queue_free()
	cat = null
	inv.slots.resize(24 + inv.pouch)
	for i in inv.slots.size():
		inv.slots[i] = null
	apply_char(d)
	var last = inv.slots[inv.general_size() - 1] if inv.general_size() >= n else null
	var kept: bool = last != null and last.id == "scrap" and int(last.n) == 7
	for i in 20:
		await get_tree().process_frame
	var placed: bool = cat != null
	var size_kept: bool = inv.general_size() == n
	print("PACKCATLOAD size=%d kept_size=%s last_kept=%s scrap=%d cat_back=%s" % [n, size_kept, kept, inv.count("scrap"), placed])


## (testing aid) a foe of this kind set at this place, grown and standing, held from thinking.
func _fall_foe(kind: String, at: Vector3) -> LesserSpeeb:
	at.y = terrain.height_at(at.x, at.z)
	var e: LesserSpeeb = spawn_at(kind, at + Vector3(0, 1.0, 0))
	if e == null:
		return null
	e.global_position = Vector3(at.x, at.y + float(e.spec.radius), at.z)
	if e._grow_tw:
		e._grow_tw.kill()
	e.scale = Vector3.ONE
	return e


## (testing aid) the flattest and the steepest bit of open land (short of a cliff) near the player: {flat, slope}, each
## [how steep, where].
func _fall_spots() -> Dictionary:
	var me: Vector3 = player.global_position
	# the flattest and the steepest bit of land (short of a cliff) within sight
	var spots := {"flat": [INF, me], "slope": [0.0, me]}
	for i in 220:
		var a := i * 2.4
		var p := me + Vector3(cos(a), 0, sin(a)) * (5.0 + i * 0.09)
		var h: float = terrain.height_at(p.x, p.z)
		var gx: float = absf(terrain.height_at(p.x + 1.0, p.z) - terrain.height_at(p.x - 1.0, p.z)) * 0.5
		var gz: float = absf(terrain.height_at(p.x, p.z + 1.0) - terrain.height_at(p.x, p.z - 1.0)) * 0.5
		var s := gx + gz
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, h - p.y + 6.0, 0), Vector3(p.x, h - 1.0, p.z), 1))
		if hit.is_empty() or absf((hit.position as Vector3).y - h) > 0.08:
			continue   # (something stands there)
		if s < spots.flat[0]:
			spots.flat = [s, p]
		if s > spots.slope[0] and s < 0.6:
			spots.slope = [s, p]
	return spots


## Testing aid: a nerve death (Limp). For each kind, on the flat and on a slope: how long its head (its trunk, of the
## many-legged) takes to the ground against sqrt(2h/g), how it lies there, and what it costs. The upright and the
## four-legged must be within 15% on the flat; a slope makes the way longer or shorter, by which way they fall.
func debug_limp() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	combat_frozen = true
	player.set_physics_process(false)
	var spots := _fall_spots()
	var kinds := ["unlit_gun", "unlit_blade", "hollow", "howler", "brute", "idol", "elite", "warden", "colossus", "bloater", "spider", "ash_weaver"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("foe="):
			kinds = [a.substr(4)]
	var bad := 0
	var off := {"flat": 0.0, "slope": 0.0, "many": 0.0}
	var lo := 0.0
	var hi := -1.0
	var us := 0.0
	var n := 0
	Limp.worst_us = 0
	for at in range(0, kinds.size(), 3):
		var batch := []
		for j in range(at, mini(at + 3, kinds.size())):
			for where in spots:
				var e := _fall_foe(kinds[j], spots[where][1] + Vector3((j - at - 1) * 2.0, 0, 0))
				if e:
					batch.append([kinds[j], where, e])
		for i in 5:
			await get_tree().process_frame
		for f in batch:
			var e: LesserSpeeb = f[2]
			e.velocity = Vector3.ZERO
			e._buried = 0.0
			if e._body_node:
				e._body_node.position.y = e._lift
				e._body_node.visible = true
			e.hidden = false
			e.visible = true
			e.global_position.y = terrain.height_at(e.global_position.x, e.global_position.z) + float(e.spec.radius)
			e.cns_drop = true
			e.flinch(30.0, (e.global_position - player.global_position).normalized())
			e.die(true)
			if e._limp == null:
				print("LIMPNONE %s %s" % [f[0], f[1]])
				bad += 1
		for f in batch:
			var l: Limp = f[2]._limp
			if l == null:
				continue
			while not l.resting:
				await get_tree().process_frame
			var m := l.measure()
			var tm := l.timing()
			var r: float = tm[0] / tm[1]
			print("LIMPONE %s %s h=%.2f %.2fs of %.2fs (%.2f) rest=%.2fs low=%.3f %s trunk=%.3f us=%d" % [f[0], f[1], tm[2], tm[0], tm[1], r, l.t, m[0], l._low_at, m[1], l.used_us / maxi(l.frames, 1)])
			if m[2]:
				bad += 1
			var sort: String = "many" if l._props else f[1]
			off[sort] = maxf(off[sort], absf(r - 1.0))
			lo = minf(lo, m[1])
			hi = maxf(hi, m[1])
			us += l.used_us / float(maxi(l.frames, 1))
			n += 1
		for f in batch:
			f[2].queue_free()
		await get_tree().process_frame
	print("LIMP n=%d slope=%.2f in_time=%s flat_off=%.2f slope_off=%.2f many_off=%.2f rests=%s trunk=%.2f..%.2f bad=%d us=%d worst_us=%d" % [n, spots.slope[0], off.flat <= 0.15, off.flat, off.slope, off.many, lo > -0.25 and hi < 0.12, lo, hi, bad, us / maxi(n, 1), Limp.worst_us])
	get_tree().quit()


## Testing aid: what goes with the nerve death: the cap and the plain fall past it, the Ash Stalker's last strides,
## one knocked out that gets up again, how the wounded carry themselves, and the beasts.
func debug_limpmore() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	await _debug_home()
	combat_frozen = true
	player.set_physics_process(false)
	var spots := _fall_spots()
	# Ten at once: six by their joints, the rest by the plain fall, which lies on the ground as well
	var many := []
	for i in 10:
		var p: Vector3 = spots.flat[1] + Vector3((i % 5 - 2) * 1.6, 0, (i / 5) * 2.0)
		many.append(_fall_foe("hollow", p))
	for i in 5:
		await get_tree().process_frame
	for e in many:
		e.cns_drop = true
		e.die(true)
	var at_once := Limp.live
	await get_tree().create_timer(1.2).timeout
	var lies := 0
	for e in many:
		if e._limp == null:
			var h: Vector3 = e._fb.form.skel.global_transform * e._fb.form.skel.get_bone_global_pose(e._fb.form._d.names.find("head")).origin
			var hips: Vector3 = e._fb.form.skel.global_transform * e._fb.form.skel.get_bone_global_pose(1).origin
			if h.y - terrain.height_at(h.x, h.z) < 0.4 and hips.y - terrain.height_at(hips.x, hips.z) < 0.4 and h.y - terrain.height_at(h.x, h.z) > -0.1:
				lies += 1
			else:
				print("PLAIN head %.2f hips %.2f" % [h.y - terrain.height_at(h.x, h.z), hips.y - terrain.height_at(hips.x, hips.z)])
	await get_tree().create_timer(1.0).timeout
	print("LIMPCAP at_once=%d plain_lie=%d left=%d" % [at_once, lies, Limp.live])
	for e in many:
		e.queue_free()
	# The Ash Stalker runs on two or three strides, then drops; a head shot is what does it
	var st := _fall_foe("rusher", spots.flat[1])
	for i in 5:
		await get_tree().process_frame
	st.velocity = Vector3(5.0, 0, 0)
	var was: Vector3 = st.global_position
	LesserSpeeb.harm_kind = "bullet"
	LesserSpeeb.harm_head = true
	st.hurt(9999.0, Vector3(1, 0, 0))
	LesserSpeeb.harm_kind = ""
	LesserSpeeb.harm_head = false
	var ran := st._run_on
	while st._run_on > 0.0:
		await get_tree().physics_frame
	var went := Vector2(st.global_position.x - was.x, st.global_position.z - was.z).length()
	await get_tree().create_timer(2.4).timeout
	print("LIMPRUN secs=%s went=%s dropped=%s %.2f %.2f" % [ran > 0.4 and ran < 1.3, went > 1.0 and went < 8.0, st._limp != null and st._limp.resting, ran, went])
	st.queue_free()
	# Knocked out: down, held there alive, struck where it lies, and up again to its own pose
	for k in ["unlit_blade", "howler"]:
		var e := _fall_foe(k, spots.flat[1])
		for i in 20:
			await get_tree().process_frame
		var f := _form_of(e)
		var stood := f.head_at().y - terrain.height_at(e.global_position.x, e.global_position.z)
		e.faint_pose(true)
		await get_tree().create_timer(2.2).timeout
		var down := f.head_at().y - terrain.height_at(e.global_position.x, e.global_position.z)
		var hits_low := true
		for hs in f._hit_shapes:
			if (hs[0] as Node3D).global_position.y - terrain.height_at((hs[0] as Node3D).global_position.x, (hs[0] as Node3D).global_position.z) > 0.7 * float(e.spec.size):
				hits_low = false
		e.faint_pose(false)
		await get_tree().create_timer(1.4).timeout
		var off := 0.0
		for b in f._loc.size():
			off = maxf(off, f.skel.get_bone_pose_position(b).distance_to((f._loc[b] as Transform3D).origin) + f.skel.get_bone_pose_rotation(b).angle_to((f._loc[b] as Transform3D).basis.get_rotation_quaternion()))
		var up := f.head_at().y - terrain.height_at(e.global_position.x, e.global_position.z)
		# down again, and slain where it lies: it stays there
		e.faint_pose(true)
		await get_tree().create_timer(2.2).timeout
		e.die(true)
		await get_tree().create_timer(0.8).timeout
		var stays: bool = f.skel.get_bone_global_pose(f._d.names.find("head")).is_finite() and absf(e.rotation.x) < 0.01
		print("FAINT %s down=%s hits=%s up=%s same=%s stays=%s %.2f %.2f %.2f %.3f" % [k, down < stood * 0.35, hits_low, up > stood * 0.85, off < 0.02, stays, stood, down, up, off])
		e.queue_free()
	# How the wounded carry themselves: nothing, for one unhurt; for the rest, no bone lost and the shape told
	for k in ["unlit_gun", "rusher", "spider"]:
		var e := _fall_foe(k, spots.flat[1])
		var out := []
		var f := _form_of(e)
		for w in [[0, 0, 0, 0], [1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1], [0, 0, 0, 0]]:
			e.wound_pose(w[0], w[1], w[2], w[3])
			f.gait = "walk"
			var low := INF
			var fine := true
			for i in 12:
				f.posed = 0
				f.pace = 1.0
				f.tick(0.08)
				low = minf(low, f.head_at().y - f.global_position.y)
				for g in f._glob:
					fine = fine and (g as Transform3D).is_finite()
			out.append("%.2f%s" % [low, "" if fine else "BAD"])
		print("WOUNDPOSE %s lower=%s back=%s %s" % [k, float(out[2]) < float(out[0]), absf(float(out[5]) - float(out[0])) < 0.12, " ".join(out)])
		e.queue_free()
	# The beasts, with bones drawn in code, with an imported skeleton, and with none
	var got := []
	var herd := []
	for k in ["goat", "wild_horse", "steppe_wolf", "tusker", "hare", "grey_crab"]:
		var b := WBeast.new().setup(self, 990000 + herd.size(), k)
		add_child(b)
		var p: Vector3 = spots.flat[1] + Vector3((herd.size() - 2.5) * 1.5, 0, 0)
		b.global_position = Vector3(p.x, terrain.height_at(p.x, p.z), p.z)
		herd.append(b)
	for i in 4:
		await get_tree().process_frame
	for b in herd:
		b.wound_pose(0.8, 0.5)
	for i in 4:
		await get_tree().process_frame
	for b in herd:
		b.wound_pose(0.0, 0.0)
		b.cns_drop = true
		b.die()
	await get_tree().create_timer(2.6).timeout
	for b in herd:
		if b._limp:
			var m: Array = b._limp.measure()
			var tm: Array = b._limp.timing()
			got.append("%s=limp" % b.kind)
			print("LIMPBEAST %s head=%.2f of %.2f low=%.3f trunk=%.3f points=%d bad=%s" % [b.kind, tm[0], tm[1], m[0], m[1], b._limp._P.size(), m[2]])
		else:
			got.append("%s=plain%s" % [b.kind, "" if absf(b.rotation.z) > 1.0 else "?"])
		b.queue_free()
	print("LIMPBEASTS " + " ".join(got))


## The pilgrim's wounds (WWounds): what each hit leaves, what each wound does, that the right thing treats it and the
## wrong one does not, that a blow breaks the care off with nothing used, that a small bleed clots and a deep one
## kills, that it is all saved, that a friend can treat one (here the friend's part is played by a stand-in), and that
## another's wound (the group "wounded") is treated with the same key.
func debug_wounds() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	combat_frozen = true
	clock = 12.0
	Engine.time_scale = 4.0   # the held cares take their time; this waits less for them
	if ui:
		ui.close_all()
	player.input_locked = false
	for id in Inventory.KIT_ITEMS:
		inv.take(id, inv.count(id))
	_debug_room(8)
	var wo := wounds
	wo.clear()
	var p := player
	var frames := func(n: int) -> void:
		for i in n:
			await get_tree().process_frame
	# Holds the treat key until the care is done or gone, at most this many seconds
	var hold := func(secs: float) -> void:
		Input.action_press("treat")
		await frames.call(3)
		var t := 0.0
		while t < secs and not wo.doing.is_empty():
			await get_tree().process_frame
			t += get_process_delta_time()
		Input.action_release("treat")
		await frames.call(3)
	# What each hit leaves: by what struck and how hard. Small ones, fire and unnamed harm leave none
	var table: bool = WWounds.wound_for("bite", 5.0, [0.0, 0.0, 0.0]) == "" and WWounds.wound_for("fire", 60.0, [0.0, 0.0, 0.0]) == "" \
		and WWounds.wound_for("", 60.0, [0.0, 0.0, 0.0]) == "" and WWounds.wound_for("bite", 12.0, [0.0, 0.0, 0.0]) == "light:leg" \
		and WWounds.wound_for("bite", 30.0, [0.0, 0.0, 0.9]) == "heavy:arm" and WWounds.wound_for("shot", 20.0, [0.0, 0.0, 0.5]) == "chest:trunk" \
		and WWounds.wound_for("shot", 20.0, [0.0, 0.0, 0.0]) == "heavy:leg" and WWounds.wound_for("blunt", 30.0, [0.0, 0.0, 0.0]) == "break:leg" \
		and WWounds.wound_for("blunt", 30.0, [0.0, 0.9, 0.0]) == "knock:head" and WWounds.wound_for("blast", 30.0, [0.0, 0.5, 0.0]) == "knock:head" \
		and WWounds.wound_for("bite", 30.0, [0.99, 0.0, 0.0]) == ""
	# A plain fight: forty bites of an Ash Stalker's weight over ten minutes, then in one rush of eight
	wo.rng.seed = 5
	var rush := 0.0
	for n in 200:
		wo.open.clear()
		wo._grace = 0.0
		for i in 8:
			wo._grace = maxf(0.0, wo._grace - 3.0)
			var n0 := wo.open.size()
			wo.struck(15.0, "bite")
			rush += wo.open.size() - n0
	rush /= 200.0
	wo.clear()
	# What struck is told from the foe that stands there
	var e = spawn_at("brute", p.global_position + Vector3(30, 1, 0))
	var how: bool = WWounds.how_of(enemies, e.global_position) == "blunt" and WWounds.how_of(enemies, Vector3(9e3, 0, 0)) == "bite"
	e.die(false)
	# The land teaches one at a time
	var nights0 := nights
	nights = 0
	var lit0: Array = lit.duplicate()
	lit.clear()
	var eased: bool = wo.ease_in("heavy:arm") == "light:arm" and wo.ease_in("break:leg") == "knock:head" and wo.ease_in("chest:trunk") == "light:trunk"
	nights = 3
	lit.append(0)
	eased = eased and wo.ease_in("heavy:arm") == "heavy:arm" and wo.ease_in("break:leg") == "break:leg"
	print("WOUNDS hits=%s how=%s eased=%s rush=%.2f few=%s" % [table, how, eased, rush, rush > 0.3 and rush < 2.5])

	# A small bleed: a little health, no mending; it clots, and not at a sprint
	p.max_health = 100.0
	p.health = 60.0
	wo.add("light:arm")
	var t0: float = wo.open["light:arm"]
	wo._wounds_tick(3.0)
	var small: bool = absf(p.health - 59.0) < 0.05 and _regen_wait >= 2.0 and wo.open["light:arm"] < t0
	p.cur_speed = 6.0
	t0 = wo.open["light:arm"]
	wo._wounds_tick(3.0)
	var runs: bool = wo.open["light:arm"] == t0
	p.cur_speed = 0.0
	for i in 15:
		wo._wounds_tick(3.0)
	var clots: bool = wo.open.is_empty()
	p.health = 1.0
	wo.add("light:leg")
	wo._wounds_tick(5.0)
	var spares: bool = p.health == 1.0
	wo.clear()
	# The first deep bleed: two bandages and a line. It drains, greys the sight, races the heart and does not clot
	p.health = 90.0
	wo.taught = {}
	wo.add("heavy:leg")
	var gift: bool = inv.count("bandage") == 2 and wo.taught.has("heavy")
	for i in 10:
		wo._wounds_tick(1.0)
	var deep: bool = absf(p.health - 70.0) < 0.1 and wo.open.has("heavy:leg") and p.weapon.heart >= 95.0 and wo.lost > 19.0
	await frames.call(40)
	deep = deep and wo.grey > 0.05
	print("WOUNDS small=%s runs=%s clots=%s spares=%s gift=%s deep=%s" % [small, runs, clots, spares, gift, deep])

	# The key: the wrong thing does nothing, the right one ties it off, and a bandage closes it
	inv.take("bandage", 2)
	inv.add("splint", 1)
	p.health = 90.0
	await hold.call(1.0)
	var wrong: bool = wo.open.has("heavy:leg") and inv.count("splint") == 1 and wo.line().contains("ourniquet")
	inv.add("tourniquet", 1)
	inv.add("bandage", 2)
	# A blow breaks it off, and nothing is used up
	Input.action_press("treat")
	await frames.call(4)
	var began: bool = not wo.doing.is_empty() and wo.doing.item == "tourniquet" and p.run_speed < 3.4
	p.health = 90.0
	wo._grace = 99.0
	damage_player(5.0, p.global_position + Vector3(0, 0, -3), "bite")
	var broke: bool = began and wo.doing.is_empty() and inv.count("tourniquet") == 1 and wo.open.has("heavy:leg")
	Input.action_release("treat")
	await frames.call(3)
	# Let go early: nothing used either
	await hold.call(0.5)
	broke = broke and inv.count("tourniquet") == 1 and wo.open.has("heavy:leg")
	await hold.call(8.0)
	var tied: bool = inv.count("tourniquet") == 0 and wo.open.has("light:leg") and not wo.open.has("heavy:leg")
	p.health = 40.0
	await hold.call(6.0)
	var bound: bool = wo.open.is_empty() and inv.count("bandage") == 1 and p.health > 70.0
	# A bandage is kept for the wound, not eaten up
	wo.add("light:arm")
	p.health = 40.0
	quick_heal()
	var saved_up: bool = inv.count("bandage") == 1 and best_heal() != "bandage"
	wo.clear()
	print("WOUNDS wrong=%s broke=%s tied=%s bound=%s kept=%s" % [wrong, broke, tied, bound, saved_up])

	# A broken leg and arm, a chest wound, a knock
	var stam: float = p.stamina_max
	var rl: float = p.weapon.reload_mult
	wo.add("break:leg")
	await frames.call(2)
	var leg: bool = not p.can_run and p.walk_speed < 3.4 * 0.8
	await hold.call(8.0)
	leg = leg and p.can_run and inv.count("splint") == 0 and float(wo.open["break:leg"]) > 0.0 and wo.wanting().is_empty()
	clock = fmod(clock + WWounds.SPLINT_H + 0.5, 24.0)
	await frames.call(3)
	leg = leg and wo.open.is_empty()
	wo.add("break:arm")
	var arm: bool = scars.kick_mult() > 1.5 and p.weapon.reload_mult > rl * 1.3
	wo.clear()
	arm = arm and scars.kick_mult() < 1.01 and absf(p.weapon.reload_mult - rl) < 0.001
	wo.add("chest:trunk")
	await frames.call(3)
	var chest: bool = absf(p.stamina_max - stam * 0.6) < 0.1 and p.weapon._breath < 0.1
	inv.add("bandage", 1)
	await hold.call(1.0)
	chest = chest and wo.open.has("chest:trunk") and inv.count("bandage") == 2
	inv.add("wax_patch", 1)
	await hold.call(6.0)
	chest = chest and wo.open.is_empty() and absf(p.stamina_max - stam) < 0.1
	wo.add("knock:head")
	var knock: bool = scars.blur_k() > 0.3 and wo.wanting().is_empty()
	for i in 21:
		wo._wounds_tick(3.0)
	knock = knock and wo.open.is_empty() and scars.blur_k() == 0.0
	wo.landed(20.0)
	var fell: bool = wo.open.has("break:leg")
	wo.clear()
	inv.add("ash_moss", 1)
	wo.add("heavy:trunk")
	await hold.call(6.0)
	var packed: bool = inv.count("ash_moss") == 0 and wo.open.has("light:trunk")
	wo.clear()
	print("WOUNDS leg=%s arm=%s chest=%s knock=%s fell=%s packed=%s" % [leg, arm, chest, knock, fell, packed])

	# The kit: twelve things in one place, carried as any other, taken from last
	inv.add("cloth", 1)
	var used := func() -> int: return inv.slots.filter(func(s): return s != null).size()
	inv.add("first_aid_kit", 1)
	var kit_ok: bool = inv.count("bandage") == 2 and int(inv.kit.get("bandage", 0)) == 2
	var s0: int = used.call()
	for id in Inventory.KIT_ITEMS:
		inv.add(id, 2)
	kit_ok = kit_ok and used.call() == s0 and inv.kit_count() == 12 and inv.count("bandage") == 4
	inv.add("splint", 3)
	kit_ok = kit_ok and used.call() == s0 + 1 and inv.count("splint") == 5 and inv.take("splint", 4) == 4 and int(inv.kit.splint) == 1
	# Kept with the character; an older save has neither, and loads
	wo.add("heavy:arm")
	wo.add("break:leg")
	wo.open["break:leg"] = 3.0
	var d: Dictionary = str_to_var(var_to_str(char_data()))
	wo.clear()
	inv.kit = {}
	apply_char(d)
	var kept: bool = wo.open.has("heavy:arm") and absf(float(wo.open["break:leg"]) - 3.0) < 0.1 and inv.kit_count() == 11 and wo.taught.has("heavy")
	d.erase("wounds")
	d.erase("aid_kit")
	apply_char(d)
	var old: bool = wo.open.is_empty() and inv.kit.is_empty() and p.can_run
	print("WOUNDS kit=%s kept=%s old=%s" % [kit_ok, kept, old])

	# Simple wounds: all of them bleeds, and one bandage closes any
	Game.simple_wounds = true
	inv.take("bandage", inv.count("bandage"))
	inv.add("bandage", 2)
	await frames.call(2)
	wo.add("break:leg")
	var simple_ok: bool = wo.open.keys() == ["light:leg"]
	wo.add("heavy:arm")
	await hold.call(6.0)
	simple_ok = simple_ok and not wo.open.has("heavy:arm") and not wo.open.has("light:arm") and inv.count("bandage") == 3   # (two of them the first deep bleed's gift, an old save not having had it)
	if not simple_ok:
		print("WOUNDS simple open=%s bandages=%d doing=%s" % [wo.open, inv.count("bandage"), wo.doing])
	Game.simple_wounds = false
	wo.clear()
	await frames.call(2)

	# A friend: seen by their pose, treated in two thirds of the time. The host says no from too far, to the wrong
	# thing, and to a wound they do not have
	p.pitch = 0.0
	var a := Companion.new().setup(77)
	add_child(a)
	avatars[77] = a
	var ahead: Vector3 = p.global_position - p.global_transform.basis.z * 1.8
	var pose := [ahead, 0.0, 0.0, false, 0.6, "", false, false, "shotgun", [], [], false, false, [], 0.0, false, ["heavy:arm", "light:leg"]]
	a.pose(pose)
	wo.open = {"heavy:arm": 0.0}   # (alone, what is sent to a friend comes back here: this pilgrim stands in for them)
	inv.add("tourniquet", 1)
	_rq_treat(1, 77, "heavy:arm", "splint")
	_rq_treat(1, 77, "chest:trunk", "wax_patch")
	a.global_position = ahead + Vector3(20, 0, 0)
	_rq_treat(1, 77, "heavy:arm", "tourniquet")
	var refused: bool = wo.open.has("heavy:arm") and inv.count("tourniquet") == 1
	a.pose(pose)
	a.global_position = ahead
	await get_tree().create_timer(0.3).timeout
	var seen: bool = wo._seen == a and wo._offer(a).contains("Tourniquet")
	Input.action_press("treat")
	await frames.call(4)
	var quick: bool = not wo.doing.is_empty() and str(wo.doing.who) == "friend" and absf(float(wo.doing.get("secs", 0.0)) - 4.0 * 2.0 / 3.0) < 0.01
	var tt := 0.0
	while not wo.doing.is_empty() and tt < 6.0:
		await get_tree().process_frame
		tt += get_process_delta_time()
	Input.action_release("treat")
	var helped: bool = inv.count("tourniquet") == 0 and wo.open.has("light:arm") and a.hurts == ["light:leg"]
	# Fallen and bleeding out: a friend stops it, and the count with it
	pose[3] = true
	pose[16] = ["out:trunk"]
	a.pose(pose)
	downed = true
	var tells: bool = wo.codes() == ["out:trunk"]
	inv.add("tourniquet", 1)
	_rq_treat(1, 77, "out:trunk", "tourniquet")
	var stops: bool = tells and wo.stanched and wo.codes().is_empty() and inv.count("tourniquet") == 0
	downed = false
	wo.clear()
	avatars.erase(77)
	a.queue_free()
	print("WOUNDS simple=%s refused=%s seen=%s quick=%s helped=%s stops=%s" % [simple_ok, refused, seen, quick, helped, stops])

	# Anyone else who is hurt (the group "wounded")
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar kind := \"belly\"\nvar by := 0\nfunc wound_kind() -> String:\n\treturn kind\nfunc treated(b: int) -> void:\n\tby = b\n\tkind = \"\"\n"
	gs.reload()
	var n: Node3D = gs.new()
	add_child(n)
	n.global_position = ahead
	n.add_to_group("wounded")
	inv.take("bandage", inv.count("bandage"))
	await get_tree().create_timer(0.3).timeout
	await hold.call(0.5)
	var lacks: bool = n.by == 0 and wo._offer(n).contains("needs ash-moss or a bandage")
	inv.add("ash_moss", 1)
	await hold.call(5.0)
	var other: bool = lacks and n.by == Net.me() and inv.count("ash_moss") == 0
	var care: bool = true
	for k in ["leg", "bleed", "chest", "arm", "belly", "head"]:
		var ids := WWounds.care_for(k)
		care = care and not ids.is_empty() and ids.all(func(id): return Items.DB.has(id) and WWounds.SECS.has(id))
	n.queue_free()
	# The body's page: every wound on it, and one chosen is treated by itself, hands free
	wo.add("heavy:arm")
	wo.add("light:leg")
	inv.add("bandage", 1)
	ui.open_inventory("body")
	await frames.call(3)
	var texts: Array = ui._body.find_children("*", "Label", true, false).map(func(l): return (l as Label).text)
	var page: bool = texts.has("Bleeding badly (arm)") and texts.has("Bleeding (leg)")
	WBodyView._treat(ui, "light:leg")
	for i in 400:
		await get_tree().process_frame
		if wo.doing.is_empty():
			break
	page = page and not ui.is_open() and not wo.open.has("light:leg") and wo.open.has("heavy:arm") and inv.count("bandage") == 0
	print("WOUNDS other=%s care=%s page=%s" % [other, care, page])

	# A deep bleed left alone kills, and one wakes without it
	p.health = 3.0
	for i in 600:
		await get_tree().process_frame
		if _pfail:
			break
	var dies: bool = _pfail
	while _pfail:
		await get_tree().process_frame
	print("WOUNDS dies=%s woke=%s" % [dies, wo.open.is_empty() and p.health > 0.0 and scars.wound_count() == 1])
	nights = nights0
	lit.assign(lit0)
	get_tree().quit()


## Testing aid (host): stands by the first who joins, binds their arm with the treat key, stops their bleeding out once
## they fall, and is then treated by them (tools/wound_coop.sh).
func debug_woundhost() -> void:
	while not ready_world:
		await get_tree().create_timer(1.0).timeout
	combat_frozen = true
	dev.god = true
	clock = 12.0
	inv.add("tourniquet", 2)
	print("WOUNDHOST ready")
	var a: Companion = null
	for t in 1200:
		await get_tree().create_timer(0.1).timeout
		for id in avatars:
			if is_instance_valid(avatars[id]) and avatars[id].visible and not avatars[id].hurts.is_empty():
				a = avatars[id]
		if a != null:
			break
	if a == null:
		print("WOUNDHOST nobody")
		get_tree().quit()
		return
	var by_them := func() -> void:
		player.global_position = a.global_position + Vector3(0, 0.2, 1.6)
		player.face(a.global_position + Vector3(0, 0.3 if a.downed else 1.1, 0))
	var hold := func() -> void:
		by_them.call()
		await get_tree().create_timer(0.5).timeout
		by_them.call()
		Input.action_press("treat")
		await get_tree().create_timer(5.0).timeout
		Input.action_release("treat")
		await get_tree().create_timer(0.5).timeout
	var saw: bool = a.hurts.has("heavy:arm")
	await hold.call()
	print("WOUNDHOST saw=%s bound=%s left=%d" % [saw, not a.hurts.has("heavy:arm"), inv.count("tourniquet")])
	for t in 300:
		await get_tree().create_timer(0.1).timeout
		if a.downed and a.hurts.has("out:trunk"):
			break
	await hold.call()
	print("WOUNDHOST stopped=%s left=%d" % [a.downed and a.hurts.is_empty(), inv.count("tourniquet")])
	Net.revive(a.peer_id, 0.5)
	await get_tree().create_timer(1.0).timeout
	dev.god = false
	wounds.clear()
	wounds.open = {"break:leg": 0.0}
	for t in 300:
		await get_tree().create_timer(0.1).timeout
		if float(wounds.open.get("break:leg", 0.0)) > 0.0:
			break
	print("WOUNDHOST helped=%s" % (float(wounds.open.get("break:leg", 0.0)) > 0.0))
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()


## Testing aid (joiner): the other half of debug_woundhost.
func debug_woundclient() -> void:
	while not ready_world:
		await get_tree().create_timer(0.5).timeout
	combat_frozen = true
	player.max_health = 100.0
	player.health = 100.0
	inv.add("splint", 1)
	wounds.clear()
	wounds.open = {"heavy:arm": 0.0}
	for t in 400:
		await get_tree().create_timer(0.1).timeout
		player.health = 80.0
		if wounds.open.has("light:arm"):
			break
	var bound: bool = wounds.open.has("light:arm")
	_bleed_t = 60.0
	_go_down()
	for t in 400:
		await get_tree().create_timer(0.1).timeout
		if wounds.stanched:
			break
	var was := _bleed_t
	await get_tree().create_timer(1.0).timeout
	var stopped: bool = wounds.stanched and absf(_bleed_t - was) < 0.01
	for t in 100:
		await get_tree().create_timer(0.1).timeout
		if not downed:
			break
	var up: bool = not downed
	# And the other way: this one treats the host
	var a = avatars.get(1)
	for t in 100:
		await get_tree().create_timer(0.1).timeout
		if a != null and a.hurts.has("break:leg"):
			break
	player.global_position = a.global_position + Vector3(0, 0.2, 1.6)
	player.face(a.global_position + Vector3(0, 1.1, 0))
	await get_tree().create_timer(0.5).timeout
	player.face(a.global_position + Vector3(0, 1.1, 0))
	Input.action_press("treat")
	await get_tree().create_timer(4.5).timeout
	Input.action_release("treat")
	await get_tree().create_timer(0.5).timeout
	print("WOUNDCLIENT bound=%s stopped=%s up=%s helps=%s" % [bound, stopped, up, inv.count("splint") == 0 and not a.hurts.has("break:leg")])
	get_tree().quit()
