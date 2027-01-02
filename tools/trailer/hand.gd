extends RefCounted
## A person's hands on the mouse and keys, for the trailer (tools/trailer/director.gd). It turns the view the way a
## player does, by sending the game mouse movement in whole counts through the player's own input, so the gun's sway,
## the sights' slower turn and the recoil all answer as they do in play. What makes it read as a hand:
##  - a turn is a quick swipe (minimum-jerk, longer for a further or finer one: Fitts's law) that lands a little
##    short or long, then one or two small corrections, not one smooth pan;
##  - between movements the mouse is still; on the walk it is nudged now and then;
##  - a wide turn is made in two or three swipes with the mouse lifted between;
##  - a moving thing is followed late and not quite fast enough, then caught up with;
##  - a swipe bows, since a wrist turns on an arc.
## The feet are keys: eight ways only, chosen from where the view points, held and let go.

const LAG := 0.11            ## how late the eye tells the hand of a thing's movement (s)
const SWIPE := 1.15          ## the furthest one swipe turns the view before the mouse is lifted (rad)

var p                        ## the player
var rng := RandomNumberGenerator.new()
var target: Callable         ## gives the point in the world to look at, or null for none
var pace := 1.0              ## how unhurried the hand is: 1 in play, 1.7 taking in a view, 0.65 in a fight
var fine := 0.03             ## how near is near enough (rad): a view 0.05, a head down the sights 0.004
var wander := 0.0            ## how far the gaze strays from the thing it rests on (rad)
var counts := 0              ## mouse counts sent (the log's proof that the hand moved)

var _sub := {}               ## the swipe under way: {t, len, amp, bow}
var _gap := 0.0
var _frac := Vector2.ZERO    ## the part of a count not yet sent
var _seen: Array = []        ## the last moments' wanted aims, for the lag
var _stray := Vector2.ZERO
var _stray_t := 0.0
var _noise := Vector2.ZERO

var path: PackedVector3Array = []
var run := false
var keys := Vector2.ZERO     ## keys held by themselves, right and forward, when there is no way to walk
var _leg := 0
var _keys := {}


func _init(player, sd: int) -> void:
	p = player
	rng.seed = sd


## The view's own yaw and pitch that would put the eye on a point.
func aim_of(at: Vector3) -> Vector2:
	var to: Vector3 = at - p.cam.global_position
	return Vector2(atan2(-to.x, -to.z), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4))


func error() -> float:
	var at = target.call() if target.is_valid() else null
	return INF if at == null else _off(aim_of(at)).length()


func _off(want: Vector2) -> Vector2:
	return Vector2(wrapf(want.x - p.yaw, -PI, PI), want.y - p.pitch)


func look(at: Callable, unhurried := 1.0, near := 0.03, stray := 0.0) -> void:
	target = at
	pace = unhurried
	fine = near
	wander = stray
	_seen.clear()
	_sub = {}
	_gap = rng.randf_range(0.02, 0.1) * unhurried


func tick(dt: float) -> void:
	_feet()
	var turn := Vector2.ZERO
	var at = target.call() if target.is_valid() else null
	if at != null:
		_stray_t -= dt
		if _stray_t <= 0.0:
			_stray_t = rng.randf_range(0.7, 2.2) * pace
			_stray = Vector2(rng.randfn(0.0, wander), rng.randfn(0.0, wander * 0.45))
		var want := aim_of(at) + _stray
		# Following what moves: by what was seen a moment ago, and a little under its speed
		_seen.append(want)
		var back := int(LAG / dt) + 4
		if _seen.size() > back:
			_seen = _seen.slice(_seen.size() - back)
		if _seen.size() == back:
			var v := (_seen[3] as Vector2) - (_seen[0] as Vector2)
			v.x = wrapf(v.x, -PI, PI)
			v /= 3.0 * dt
			if v.length() > 0.012 and v.length() < 3.0:
				turn += v * 0.86 * dt
		var off := _off(want)
		if _sub.is_empty():
			_gap -= dt
			if _gap <= 0.0 and off.length() > fine:
				_swipe(off)
	if not _sub.is_empty():
		var a := float(_sub.t) / float(_sub.len)
		_sub.t = float(_sub.t) + dt
		var b := minf(1.0, float(_sub.t) / float(_sub.len))
		var amp: Vector2 = _sub.amp
		var step := amp * (_ease(b) - _ease(a))
		step += amp.orthogonal() * float(_sub.bow) * (sin(PI * b) - sin(PI * a))
		_noise = _noise.lerp(Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)), 0.35)
		turn += step + _noise * step.length() * 0.07
		if b >= 1.0:
			_sub = {}
			_gap = rng.randf_range(0.05, 0.13) * pace
	_send(turn)


static func _ease(t: float) -> float:
	return t * t * t * (10.0 - 15.0 * t + 6.0 * t * t)


func _swipe(off: Vector2) -> void:
	var far := off.length()
	var amp := off
	if far > SWIPE:
		amp = off * (SWIPE * rng.randf_range(0.8, 1.0) / far)   # the mouse runs out of desk: lifted, and on
	elif far > 0.12:
		amp = off * rng.randfn(0.965, 0.035)
		amp += off.orthogonal() * rng.randfn(0.0, 0.02)
	else:
		amp = off * rng.randfn(0.97, 0.06)
	var secs := (0.07 + 0.085 * log(amp.length() / maxf(fine, 0.008) + 1.0) / log(2.0)) * pace
	_sub = {"t": 0.0, "len": clampf(secs * rng.randf_range(0.92, 1.1), 0.07, 1.6), "amp": amp, "bow": rng.randfn(0.0, 0.03)}


func _send(turn: Vector2) -> void:
	var sens: float = Game.sensitivity * (p.weapon.look_scale() if p.weapon else 1.0)
	_frac += Vector2(-turn.x, -turn.y) / sens
	var whole := Vector2(roundf(_frac.x), roundf(_frac.y))
	if whole == Vector2.ZERO:
		return
	_frac -= whole
	counts += int(absf(whole.x) + absf(whole.y))
	var e := InputEventMouseMotion.new()
	e.relative = whole
	e.screen_relative = whole
	p._unhandled_input(e)


# ------------------------------------------------------------------ the feet

func walk(points: PackedVector3Array, fast := false) -> void:
	keys = Vector2.ZERO
	path = points
	run = fast
	_leg = 0


func stop() -> void:
	path = PackedVector3Array()
	keys = Vector2.ZERO


## The point on the way ahead that a walker's eyes rest on.
func ahead(far := 11.0) -> Vector3:
	var from: Vector3 = p.global_position
	var left := far
	for i in range(_leg, path.size()):
		var to := path[i] - from
		to.y = 0.0
		if to.length() >= left or i == path.size() - 1:
			var q := from + to.normalized() * maxf(left, 3.0)
			return Vector3(q.x, path[i].y + 1.45, q.z)
		left -= to.length()
		from = path[i]
	return p.cam.global_position - p.cam.global_transform.basis.z * far


func _feet() -> void:
	var want := Vector2(keys.x, -keys.y)
	if _leg < path.size():
		var to: Vector3 = path[_leg] - p.global_position
		to.y = 0.0
		if to.length() < (0.9 if run else 0.55):
			_leg += 1
		else:
			var lo: Vector3 = Basis(Vector3.UP, p.yaw).inverse() * to.normalized()
			want = Vector2(lo.x, lo.z)
	# A key already down is let go later than it would be pressed, so the fingers do not flutter
	for k in [["move_forward", -want.y], ["move_back", want.y], ["move_right", want.x], ["move_left", -want.x]]:
		press(k[0], float(k[1]) > (0.2 if _keys.get(k[0], false) else 0.42))
	press("run", run and want != Vector2.ZERO)


func press(action: String, down: bool) -> void:
	if bool(_keys.get(action, false)) == down:
		return
	_keys[action] = down
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func let_go() -> void:
	stop()
	target = Callable()
	_sub = {}
	for k in _keys.keys():
		press(k, false)


## A key that the game hears as an event, pressed and let go at once (reload, a change of gun, the light).
func tap(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		p._unhandled_input(e)
		if p.weapon:
			p.weapon._unhandled_input(e)
