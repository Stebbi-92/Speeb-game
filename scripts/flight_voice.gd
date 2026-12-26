class_name FlightVoice
extends Node3D
## The sound of something flying (a rocket's motor, a missile, the helicopter), heard as late as sound takes to
## come from where it was: its place, its Doppler shift and how loud it is toward the listener are those of the
## moment the sound left it (BlastSim, tools/blastsynth.py, tools/helisynth.py). It outlives its maker until the
## last of it has arrived.

const STEP := 0.02          ## how often its path is kept, seconds
const KEEP_S := 12.0        ## and for how long

## Each layer: its loop (gs_loop_<name>) and how loud: func(d, cosb, down, speed, power) -> dB, where cosb is 1
## when the listener is straight ahead of it, down is 1 when straight below, power what the maker says (0 or 1).
var layers := {}
var maker: Node3D = null
var steady := false         ## a helicopter's: loud shots push it down (it is raised beside them) and walls dull it
var level: Node = null
var _t := 0.0
var _path: Array = []       ## [time, place, nose, velocity, power], oldest first
var _players := {}
var _pitch := 1.0
var _wall := 0.0
var _wall_t := 0.0
var _keep_t := 0.0
var heard_db := -80.0       ## the loudest layer's volume now (for the tests)


static func of(lvl: Node, from: Node3D, names: Dictionary, bus := "Guns", steady_sound := false) -> FlightVoice:
	var v := FlightVoice.new()
	v.level = lvl
	v.maker = from
	v.layers = names
	v.steady = steady_sound
	for n in names:
		var all := Level.takes_of("gs_loop_" + str(n))
		if all.is_empty():
			continue
		var st: AudioStream = (all[0] as AudioStream).duplicate()   # a looping copy: the loaded file is shared
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		var p := AudioStreamPlayer3D.new()
		p.stream = st
		p.bus = bus
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.max_distance = 0.0
		p.max_db = 12.0
		p.volume_db = -80.0
		p.autoplay = true
		v.add_child(p)
		v._players[n] = p
	lvl.add_child(v)
	v._note()
	return v


## The sounds of the RPG's motor and of the grenade coasting on. Its maker says whether the motor burns ("power").
static func rocket(lvl: Node, r: Node3D) -> FlightVoice:
	return of(lvl, r, {
		"motor": func(d: float, cosb: float, _down: float, speed: float, power: float) -> float:
			if power <= 0.0:
				return -80.0
			return BlastSim.loop_vol("motor", BlastSim.MOTOR_1M + BlastSim.jet_dir(cosb) + _ahead(speed, cosb) - 20.0 * log(d) / log(10.0) - 0.02 * d),
		"coast": func(d: float, cosb: float, _down: float, speed: float, _power: float) -> float:
			return BlastSim.loop_vol("coast", BlastSim.COAST_1M + 60.0 * log(maxf(speed, 20.0) / 250.0) / log(10.0) + _ahead(speed, cosb) - 20.0 * log(d) / log(10.0) - 0.02 * d),
	})


static func missile(lvl: Node, r: Node3D) -> FlightVoice:
	return of(lvl, r, {"hellfire": func(d: float, cosb: float, _down: float, speed: float, _power: float) -> float:
		return BlastSim.loop_vol("hellfire", BlastSim.HF_1M + BlastSim.jet_dir(cosb) + _ahead(speed, cosb) - 20.0 * log(d) / log(10.0) - 0.01 * d)})


static func helicopter(lvl: Node, h: Node3D) -> FlightVoice:
	var names := {}
	for n in BlastSim.HELI:
		names["heli_" + str(n)] = func(d: float, cosb: float, down: float, _speed: float, _power: float) -> float:
			return BlastSim.heli_vol(str(n), d, cosb, down)
	return of(lvl, h, names, "Guns", true)


## A moving source is louder ahead of itself (convective amplification), dB.
static func _ahead(speed: float, cosb: float) -> float:
	return -20.0 * log(clampf(1.0 - speed / Calibres.SOUND * cosb, 0.33, 2.0)) / log(10.0)


func _note() -> void:
	var v: Vector3 = maker.get("vel") if maker.get("vel") is Vector3 else (maker.get_meta("vel") if maker.has_meta("vel") else Vector3.ZERO)
	var power := 1.0
	if maker.has_method("power"):
		power = maker.power()
	_path.append([_t, maker.global_position, -maker.global_transform.basis.z, v, power])


func _process(delta: float) -> void:
	_t += delta
	var alive := maker != null and is_instance_valid(maker) and maker.is_inside_tree() and not maker.is_queued_for_deletion()
	_keep_t -= delta
	if alive and _keep_t <= 0.0:
		_keep_t = STEP
		_note()
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if cam == null or _path.is_empty():
		if not alive:
			queue_free()
		return
	var ear := cam.global_position
	# The last moment whose sound has had time to come
	while _path.size() > 1 and float(_path[1][0]) + (_path[1][1] as Vector3).distance_to(ear) / Calibres.SOUND <= _t:
		_path.pop_front()
	var a: Array = _path[0]
	var ta := float(a[0]) + (a[1] as Vector3).distance_to(ear) / Calibres.SOUND
	if ta > _t:
		return   # nothing of it has come yet
	var at: Vector3 = a[1]
	if _path.size() > 1:
		var b: Array = _path[1]
		var tb := float(b[0]) + (b[1] as Vector3).distance_to(ear) / Calibres.SOUND
		at = at.lerp(b[1], clampf((_t - ta) / maxf(tb - ta, 0.001), 0.0, 1.0))
	elif not alive:
		queue_free()   # the last of it has come
		return
	if _t - float(a[0]) > KEEP_S:
		queue_free()
		return
	var to := ear - at
	var d := maxf(to.length(), 0.7)
	var u := to / d
	var v: Vector3 = a[3]
	_pitch = lerpf(_pitch, clampf(1.0 / maxf(1.0 - v.dot(u) / Calibres.SOUND, 0.3), 0.5, 2.5), 1.0 if not steady else minf(1.0, delta * 6.0))
	_wall_t -= delta
	if _wall_t <= 0.0:
		_wall_t = 0.25
		_wall = 1.0 if level.enclosed(at) != level.enclosed(ear) else 0.0
	heard_db = -80.0
	for n in _players:
		var p: AudioStreamPlayer3D = _players[n]
		var db: float = (layers[n] as Callable).call(d, (a[2] as Vector3).dot(u), -u.y, v.length(), float(a[4]))
		if _wall > 0.0:
			# through a wall the lows come and little else (its mass law)
			db -= {"heli_slap": 10.0, "heli_tail": 14.0, "heli_wash": 24.0}.get(n, 20.0)
		if steady:
			db -= 2.0 * Game._duck_db   # (it is raised beside the shots, so a loud one pushes it down harder than the rest)
		p.global_position = at
		p.pitch_scale = _pitch
		p.volume_db = clampf(db, -80.0, 6.0)
		heard_db = maxf(heard_db, p.volume_db)
