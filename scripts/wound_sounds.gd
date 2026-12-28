class_name WoundSounds
extends RefCounted
## What a wounded body is heard to do: what a round breaks in it, the blood and air that leave it, and how it breathes,
## failing. One for each foe or beast (LesserSpeeb, WBeast), made at its first wound. The machine that decides the wounds
## hears each hit as it lands (struck); the others make it out from what they are told of the body (told). The takes are
## made by tools/make_wound_audio.py; Stefan passed all of them on 26 December.

const NEAR := 45.0   ## (m) past this none of it is heard

static var played := {}   ## (for the check) how often each was asked for

var who: Node3D
var level: Node
var human := false       ## an Unlit: it moans, chokes and gasps as a person does
var breathes := false
var big := false
var pitch := 1.0
var throat := false      ## its throat is open: it gurgles where a shot lung chokes
var down := false
var gasps := 0           ## how many since it went down: the wait grows with each
var wait := 0.0


func _init(b: Node3D, l: Node, plan: Dictionary, size: float, is_human: bool) -> void:
	who = b
	level = l
	human = is_human
	breathes = plan.get("breath", false)
	big = size >= 1.5
	pitch = clampf(1.0 / sqrt(maxf(size, 0.2)), 0.7, 1.35)


func _play(n: String, db: float, at = null, p := 1.0) -> void:
	if level == null or not who.is_inside_tree() or Net.dedicated:
		return
	played[n] = int(played.get(n, 0)) + 1
	level.sfx(n, db, who.global_position if at == null else at, p)


func _heard() -> bool:
	var p = level.get("player") if level else null
	return p != null and is_instance_valid(p) and who.is_inside_tree() and who.global_position.distance_squared_to(p.global_position) < NEAR * NEAR


## A shot's way through it (Anatomy.path): the hardest thing it met is heard at once, and what it opened over that.
func struck(p: Dictionary, at: Vector3) -> void:
	if "brain" in p.organs or "skull" in p.organs:
		_play("skull_hit", 0.0 if "brain" in p.organs else -4.0, at, pitch)
	elif p.bone or p.organs.any(func(o): return o in ["cord", "neck cord", "upper cord"]):
		_play("bone_snap", 0.0, at, pitch)
	if p.organs.any(func(o): return o in ["sac", "gland"]):
		_play("sac_burst", 0.0, at, pitch)
	if p.artery or p.organs.any(func(o): return o in ["neck", "vessel"]):
		_play("artery_spurt", -3.0, at)
	if p.organs.any(func(o): return o in ["neck", "windpipe"]):
		throat = true
		wait = minf(wait, 0.7)
	elif "lung" in p.organs:
		wait = minf(wait, 0.9)


## The same, made out from how the body was told to be before and now: [leg, back, arm, weak, down, how fast it bleeds,
## its tone] (LesserSpeeb._tell_wounds), or [].
func told(was: Array, now: Array) -> void:
	if now.size() < 7:
		return
	var had: Array = was if was.size() >= 7 else [0.0, 0.0, 0.0, 0.0, false, 0.0, ""]
	if float(now[0]) - float(had[0]) >= 0.3 or float(now[2]) - float(had[2]) >= 0.3 or float(now[1]) > float(had[1]):
		_play("bone_snap", 0.0, null, pitch)
	if str(now[6]) == "bright" and float(now[5]) - float(had[5]) > 0.008:
		_play("artery_spurt", -3.0)
		throat = throat or float(now[5]) - float(had[5]) > 0.026
		wait = minf(wait, 0.7)
	elif str(now[6]) == "froth" and str(had[6]) != "froth":
		wait = minf(wait, 0.9)


## How it breathes with what it has. st: as told. quiet: it is saying something.
func tick(delta: float, st: Array, quiet := false) -> void:
	if not breathes:
		return
	if bool(st[4]) != down:
		down = bool(st[4])
		gasps = 0
		wait = 1.8   # (past its fall)
	wait -= delta
	if wait > 0.0:
		return
	if not _heard():
		wait = 1.0
		return
	var tone := str(st[6])
	var weak := float(st[3])
	if not human:
		if not down and weak < 0.2 and float(st[5]) < 0.002:
			wait = 1.0
			return
		_play("great_labour" if big else "beast_labour", -2.0, null, 1.0 if big else pitch)
		wait = randf_range(3.5, 5.5) if down else randf_range(2.6, 4.0)
	elif down:
		# (agonal breathing: gasps with nothing between them, each further from the last)
		_play("agonal_gasp", 0.0)
		wait = minf(4.0 + 1.1 * gasps, 9.0) * randf_range(0.9, 1.1)
		gasps += 1
	elif throat:
		_play("throat_gurgle", -1.0)
		wait = randf_range(3.2, 4.6)
	elif quiet:
		wait = 1.0
	elif tone == "froth":
		_play("lung_choke", -2.0)
		wait = randf_range(4.0, 7.0)
	elif float(st[5]) > 0.0 or weak > 0.0:
		_play("stifled_moan", -4.0)
		wait = randf_range(6.0, 11.0)
	else:
		wait = 1.0


## Its last breath, of one that lay dying.
func last() -> void:
	if human and down:
		_play("death_rattle", -1.0)


## A limp body comes to the ground: heard when it does, from the height it falls.
static func drop(l: Node, b: Node3D, size: float) -> void:
	if size >= 1.5 or l == null or not b.is_inside_tree() or Net.dedicated:
		return   # (a great body has its own heavy fall)
	b.get_tree().create_timer(sqrt(1.6 * size / Limp.G), false).timeout.connect(func() -> void:
		if is_instance_valid(b) and b.is_inside_tree():
			played["limp_drop"] = int(played.get("limp_drop", 0)) + 1
			l.sfx("limp_drop", -4.0 + 3.0 * clampf(size - 1.0, -0.6, 0.5), b.global_position, clampf(1.0 / sqrt(size), 0.85, 1.3)))
