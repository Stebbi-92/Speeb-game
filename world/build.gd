class_name WBuilder
extends Node3D
## Shelter against the night. Floors and roofs sit on a grid of three paces; walls stand on its edges.
## [B] takes up the work. Click to set a piece, [R] or the wheel to turn or choose it. Right click turns to taking
## pieces down (a mode of its own, so no stray click pulls down a wall), where a click takes down the piece marked red.

const GRID := 3.0
const REACH := 9.0
const KIT := "res://assets/models/build/"
## Walls from Kenney's Fantasy Town Kit: [timber, stone]. Iron is the stone wall bound in iron.
const KIT_WALLS := {"wall": ["wall-wood", "wall"], "window": ["wall-wood-window-shutters", "wall-window-shutters"],
	"doorway": ["wall-wood-doorway-square", "wall-doorway-square"]}
## Furniture from Kenney's Furniture Kit: [model, scale]
const KIT_HOME := {"bed": ["fu-bedSingle", 1.3], "table": ["fu-table", 2.3], "chair": ["fu-chair", 2.1], "shelf": ["fu-bookcaseOpen", 2.3],
	"stove": ["fu-kitchenStove", 2.2], "rug": ["fu-rugRectangle", 1.9], "floorlamp": ["fu-lampRoundFloor", 2.1],
	# Camp pieces from Kenney's Survival Kit ("sv-" is that kit's folder)
	"chest": ["sv-chest", 3.1], "bench": ["sv-workbench", 4.5], "armoury": ["sv-workbench", 4.5], "bedroll": ["sv-bedroll", 3.3],
	"tent": ["sv-tent-canvas", 5.4], "barrel": ["sv-barrel", 3.5], "anvil": ["sv-workbench-anvil", 4.0],
	# Later pieces: the Survival Kit's iron-bound box, the Castle Kit's long banner, the Pirate Kit's lookout ("is-" is isles/)
	"strongbox": ["sv-box-large", 3.2], "banner": ["is-castle/flag-banner-long", 1.5], "watchtower": ["is-pirate/tower-watch", 1.5],
	"pelt_bed": ["fu-bedSingle", 1.3], "post_crate": ["sv-box-large", 2.6], "post_box": ["sv-chest", 2.6]}
## The home pieces drawn as the towns' own painted furniture (WFurniture) when the town art is on: piece -> its kind there.
const FURNISHED := {"bed": "bed", "table": "table", "chair": "chair", "shelf": "shelf", "stove": "stove", "rug": "rug", "floorlamp": "floorlamp", "pelt_bed": "bed"}
const KIT_SV := "res://assets/models/survival/"
const KIT_IS := "res://assets/models/isles/"
## Building up: timber, then stone, iron and blackglass (see WBuildTiers.MATERIALS for costs and what opens each).
const UPGRADES := ["wall", "window", "doorway", "floor"]
## Furniture that does the work of a camp piece
const ACTS := {"armoury": "bench", "bed": "bedroll", "stove": "cookpot", "shelf": "chest", "floorlamp": "lamp", "tent": "bedroll", "barrel": "chest", "anvil": "bench",
	"strongbox": "chest", "post_crate": "chest", "post_box": "postbox", "brazier": "lamp", "lamppost": "lamp", "banner": "table", "featherbed": "bedroll",
	"lens_lamp": "lamp", "far_hearth": "cookpot", "pelt_bed": "bedroll", "grill": "cookpot", "oven": "cookpot",
	"slope": "roof", "gable": "wall", "half_wall": "wall", "spire": "roof", "dome": "roof", "archway": "wall", "battlement": "half_wall",
	"column": "pillar", "high_seat": "chair", "runner": "rug", "chandelier": "lamp", "flower_bed": "table", "lantern": "lamp", "candles": "lamp", "paw_stone": "table", "fountain": "table", "gate": "door"}
## The pieces that stand on a floor's edge, as walls do (one to an edge)
const EDGE_KINDS := ["wall", "stonewall", "doorway", "window", "palisade", "barricade", "dome_barricade", "half_wall", "railing", "iron_fence", "gate", "archway", "battlement", "hedge"]
## The pieces _fitting draws
const FITTINGS := ["candles", "lantern", "chimney", "bell", "gargoyle", "fountain", "paw_stone", "awning", "iron_fence", "gate"]
## A bell frame rings when foes come this near it at night, for anyone this near the bell
const BELL_REACH := 40.0
const BELL_HEAR := 150.0
const BELL_AGAIN := 45.0
## A chimney smokes while a fire or a stove this near it burns
const CHIMNEY_FIRE := 10.0
## A watchtower marks the foes within this reach of it for anyone near its foot; a barricade cuts what presses on it.
const WATCH_REACH := 60.0
const WATCH_NEAR := 40.0
const BARRICADE_BITE := 30.0
## A tripwire flare (0.50): a foe this near its wire at night sets it off; the flare burns and shows foes this far for
## so long, and the wire is set again after a while.
const TRIP_NEAR := 1.3
const TRIP_SHOW := 40.0
const TRIP_BURN := 20.0
const TRIP_AGAIN := 60.0
## A cat within this reach of its basket is at its basket (WCat)
const BASKET_NEAR := 3.0
## A cat set in a wheel stands this near its middle (WCat): further off, it has stepped out
const WHEEL_NEAR := 0.8
## The cat wheel's drum: its radius, and the height of its axle
const WHEEL_R := 1.5
const WHEEL_AXLE := 1.68
var _trip_t := {}     ## tripwire piece -> seconds until it may go off again
## Mending (0.50): mending a piece from nothing to whole costs this share of its makings (and of its step's, if
## built up), in proportion to the harm; a Mallet in the pack halves it.
const MEND_SHARE := 0.25
const MALLET_CUT := 0.5


static func acts(k: String) -> String:
	return ACTS.get(k, k)

var w
var active := false
var sel := 0
var rot := 0
var ghost: Node3D
var ghost_kind := ""
var _plan := {}
var _ok_m: StandardMaterial3D
var _bad_m: StandardMaterial3D
var _hp_send := {}
var style := "camp"   ## the look new pieces are built in (WBuildStyles), chosen while building
var _bell_t := {}     ## bell piece -> seconds until it may ring again
## Moving (0.45): a built piece taken up to be set down elsewhere, for nothing. [G] while building takes up the
## piece in sight (or puts it back); the build guide's Move button readies the next click to take one up.
var moving := -1          ## the piece carried, or -1
var pick_to_move := false ## the next click takes up the piece aimed at
var _ignore := -1         ## the piece left out of where-things-stand while it is carried
## Taking down (0.52): a mode of its own, so no stray click pulls down a piece. Right click (or the build guide's
## Take down button) turns to it; the piece in sight is marked red, and a click takes it down. A piece that holds
## something (goods, a furnace's work, the bedroll you wake at) asks a second click on it to be sure.
var taking := false
var _sure := -1           ## the piece clicked once in taking-down mode, that a second click takes down
var _sure_t := 0          ## when that first click was, in ticks
const SURE_MS := 3000
var _mark: Node3D         ## the red mark over the piece in sight while taking down
var _mark_pid := -1
## Rows, balance and plans (0.53): the tools for a great house or a village
var tools: WBuildTools


func _ready() -> void:
	_ok_m = StandardMaterial3D.new()
	_ok_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ok_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ok_m.albedo_color = Color(0.75, 0.9, 0.7, 0.35)
	_bad_m = _ok_m.duplicate()
	_bad_m.albedo_color = Color(1.0, 0.35, 0.3, 0.35)
	tools = WBuildTools.new()
	tools.b = self
	add_child(tools)


func kind() -> String:
	if moving >= 0 and w.pieces.has(moving):
		return w.pieces[moving].kind
	return Items.PIECE_ORDER[sel]


## [G] while building: take up the piece in sight to move it, or, carrying one, put it back where it was.
func move_key() -> void:
	if moving >= 0:
		cancel_move()
		return
	var pid := aimed()
	if pid < 0:
		w.hud.notify("Aim at a piece you have built to move it.")
		w.sfx("deny", -10)
		return
	take_up(pid)


func take_up(pid: int) -> void:
	if not w.pieces.has(pid):
		return
	pick_to_move = false
	set_taking(false)
	moving = pid
	_ignore = pid
	rot = 0
	var pc: Dictionary = w.pieces[pid]
	if is_instance_valid(pc.node):
		pc.node.visible = false
	w.sfx("carve", -12, pc.pos, 1.3)
	_hint()


func cancel_move() -> void:
	if moving >= 0 and w.pieces.has(moving) and is_instance_valid(w.pieces[moving].node):
		w.pieces[moving].node.visible = true
	moving = -1
	_ignore = -1
	pick_to_move = false
	_hint()


func toggle() -> void:
	active = not active
	if not active:
		cancel_move()
		set_taking(false)
		tools.reset()
	if not active and ghost:
		ghost.queue_free()
		ghost = null
		ghost_kind = ""
	if not active and w.ui:
		w.ui.set_upgrade_tip("", 0)
	_hint()


func choose(d: int) -> void:
	sel = step(sel, d)
	set_taking(false)   # choosing a piece means building again
	tools.cancel()      # and a row begun or a plan in hand is put away
	_hint()


## Turns taking-down mode on or off.
func set_taking(on: bool) -> void:
	if on:
		cancel_move()
	if taking == on:
		return
	taking = on
	_sure = -1
	_set_mark(-1)
	if w and w.ui:
		w.ui.set_upgrade_tip("", 0)
	_hint()


## Marks the piece `pid` red (or none, at -1).
func _set_mark(pid: int) -> void:
	if pid == _mark_pid and (pid < 0 or is_instance_valid(_mark)):
		if pid >= 0:
			_mark.global_position = w.pieces[pid].pos
		return
	if is_instance_valid(_mark):
		_mark.queue_free()
	_mark = null
	_mark_pid = pid
	if pid < 0 or not w.pieces.has(pid):
		_mark_pid = -1
		return
	var pc: Dictionary = w.pieces[pid]
	_mark = _make(pc.kind, true, 0, true, str(pc.get("style", "camp")))
	add_child(_mark)
	_mark.global_position = pc.pos
	_mark.rotation.y = pc.yaw
	_mark.scale = Vector3.ONE * 1.03
	for mi in _mark.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _bad_m


## What taking down `pid` would cost beyond its makings, in words, or "" if nothing: what it holds or does.
func holds(pid: int) -> String:
	if not w.pieces.has(pid):
		return ""
	var pc: Dictionary = w.pieces[pid]
	var cid := "p%d" % pid
	if w.containers.has(cid):
		for s in w.containers[cid]:
			if s != null:
				return "What is in it spills out on the ground."
	if pc.kind == "furnace" and not w.smelt_job(pid).is_empty():
		return "Its fire is raked out: the work comes back half done."
	if acts(pc.kind) == "bedroll" and w.bedroll is Vector3 and (w.bedroll as Vector3).distance_to(pc.pos) < 0.5:
		return "You will no longer wake here if you fall."
	for other in w.pieces.keys():
		if w.pieces[other].key == "door:%d" % pid:
			return "Its door comes down with it."
	return ""


## A click in taking-down mode: takes down the piece in sight (or `pid`, for the checks), or, if it holds something, asks a second click.
func take_down(pid := -2) -> void:
	if pid == -2:
		pid = aimed()
	if pid < 0:
		w.sfx("deny", -10)
		return
	var why := holds(pid)
	if why != "" and not (_sure == pid and Time.get_ticks_msec() - _sure_t <= SURE_MS):
		_sure = pid
		_sure_t = Time.get_ticks_msec()
		w.hud.notify("Take down the %s? %s Click again to be sure." % [Items.PIECES[w.pieces[pid].kind].name, why])
		w.sfx("deny", -14)
		return
	_sure = -1
	w.sfx("carve", -6, w.pieces[pid].pos, 0.8)
	w.shared("_rq_unbuild", [Net.me(), pid])


## The next piece along that this world may build (the wheel passes over what is still barred).
func step(from: int, d: int) -> int:
	var n: int = Items.PIECE_ORDER.size()
	var i := from
	for _k in n:
		i = posmod(i + (1 if d >= 0 else -1), n)
		if WBuildTiers.open(w, Items.PIECE_ORDER[i]):
			return i
	return from


func turn() -> void:
	rot = (rot + 1) % 4


## The next way of building this world has learned (the camp's timber, then each town's), for what is built next.
func next_style(d := 1) -> void:
	var ks: Array = WBuildStyles.known(w)
	var i := ks.find(style)
	style = ks[posmod(i + d, ks.size())] if not ks.is_empty() else "camp"
	if w.hud and ks.size() <= 1:
		w.hud.notify("You build only in the camp's timber yet. Make a town's roads safe and its builders show you their way.")
	_hint()


## The look the piece in hand would be built in: the chosen way for a piece that takes one, else the camp's.
func style_for(k: String) -> String:
	return style if WBuildStyles.takes(k) and WBuildStyles.learned(w, style) else "camp"


func _hint() -> void:
	if not w.ui:
		return
	if active:
		w.ui.set_build_bar(kind(), sel)
	else:
		w.ui.set_build_bar("", -1)


func _process(_delta: float) -> void:
	if not active or w.player == null:
		return
	var ap := aimed()
	if taking:
		# Taking down: no ghost, the piece in sight marked red, and what it gives back under the crosshair
		if ghost:
			ghost.visible = false
		_set_mark(ap)
		if ap >= 0:
			w.ui.set_take_tip(w.pieces[ap].kind, int(w.pieces[ap].get("tier", 0)), holds(ap), _sure == ap and Time.get_ticks_msec() - _sure_t <= SURE_MS)
		else:
			w.ui.set_upgrade_tip("", 0)
		return
	# Aimed at a wall or floor: what building it up gives and costs, under the crosshair
	if ap >= 0 and hurt(ap):
		w.ui.set_mend_tip(w.pieces[ap].kind, w.pieces[ap].hp, max_hp(ap), w.skills.cost(mend_cost(ap)))
	elif ap >= 0 and _restyles(ap):
		w.ui.set_restyle_tip(w.pieces[ap].kind, style)
	elif ap >= 0 and w.pieces[ap].kind in UPGRADES:
		w.ui.set_upgrade_tip(w.pieces[ap].kind, int(w.pieces[ap].get("tier", 0)))
	else:
		w.ui.set_upgrade_tip("", 0)
	if moving >= 0 and not w.pieces.has(moving):
		cancel_move()   # it was broken or taken down while carried
	if tools.plan_active() or tools.copying:
		if ghost:
			ghost.visible = false
		tools.show_extra("", {})
		if tools.plan_active():
			tools.show_plan()
		return
	var k := kind()
	var sty: String = str(w.pieces[moving].get("style", "camp")) if moving >= 0 else style_for(k)
	var gk := k + "|" + sty
	if ghost_kind != gk:
		if ghost:
			ghost.queue_free()
		ghost = _make(k, true, 0, true, sty)
		add_child(ghost)
		ghost_kind = gk
	_plan = _placement(k)
	ghost.visible = not _plan.is_empty() and not tools.anchored(k)
	tools.show_extra(k, _plan)
	if _plan.is_empty():
		return
	ghost.global_position = _plan.pos
	ghost.rotation.y = _plan.yaw
	WBuildGrand.settle(w, ghost, k, _plan.pos)
	var ok: bool = _plan.ok and (moving >= 0 or w.stock_has_all(piece_cost(k)))
	for mi in ghost.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _ok_m if ok else _bad_m


## The later pieces at work, twice a second: a watchtower marks the foes about it for anyone near its
## foot (each player's own sight), and the host's barricades cut what presses on them.
var _work_t := 0.0

func _physics_process(delta: float) -> void:
	_work_t -= delta
	if _work_t > 0.0 or w == null or w.get("pieces") == null:
		return
	_work_t = 0.5
	if w.get("settlers") != null:
		w.settlers.guard_tick(0.5)   # (host) a village's guards at night
	var me: Vector3 = w.player.global_position if w.player and not Net.dedicated else Vector3.INF
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind == "watchtower" and me != Vector3.INF and me.distance_to(pc.pos) < WATCH_NEAR:
			for e in w.enemies:
				if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(pc.pos) < WATCH_REACH:
					e.reveal(0.8)
		elif pc.kind == "bell":
			_bell_work(pid, pc, me)
		elif pc.kind == "tripwire":
			_trip_work(pid, pc)
		elif pc.kind == "sentry" and Net.authority():
			sentry_work(pid, pc, 0.5)
		elif pc.kind == "oil_trench" and Net.authority() and float(_trench_till.get(pid, 0.0)) > w.world_hours() * 3600.0:
			# Lit: whatever stands in the ditch burns
			var along := Vector3(cos(pc.yaw), 0, -sin(pc.yaw))
			for e in w.enemies:
				if not is_instance_valid(e) or not e.is_alive():
					continue
				var d: Vector3 = e.global_position - pc.pos
				d.y = 0.0
				if absf(d.dot(along)) < GRID * 0.5 + 0.4 and (d - along * d.dot(along)).length() < TRENCH_NEAR:
					e.hurt(TRENCH_BITE * 0.5, Vector3.ZERO)
					FirePool.ignite(e)
		elif pc.kind == "chimney":
			_chimney_work(pc)
		elif pc.kind in ["barricade", "dome_barricade"] and Net.authority():
			var along := Vector3(cos(pc.yaw), 0, -sin(pc.yaw))
			for e in w.enemies:
				if not is_instance_valid(e) or not e.is_alive():
					continue
				var d: Vector3 = e.global_position - pc.pos
				d.y = 0.0
				if absf(d.dot(along)) < GRID * 0.5 + 0.4 and (d - along * d.dot(along)).length() < 1.6:
					e.hurt(BARRICADE_BITE * 0.5, Vector3.ZERO)


# ------------------------------------------------------------------ the Clockwork Sentry and the Oil Trench (0.50)

const SENTRY_MAX := 2          ## sentries a base takes
const SENTRY_REACH := 30.0
const SENTRY_CHESTS := 12.0    ## the chests it draws its rounds from
const SENTRY_SHOT := 14.0      ## harm a shot: weak, it will not hold a raid alone
const SENTRY_EVERY := 1.2      ## seconds between shots
const SENTRY_GUN := "pistol9"  ## the round it fires, and flies as (Calibres)
const SENTRY_SCATTER := 0.004  ## its scatter (radians, one sigma): a wound spring is no match rifle
const TRENCH_SECS := 30.0
const TRENCH_NEAR := 1.3       ## how near the ditch's line a foe burns
const TRENCH_BITE := 18.0      ## harm a second while it burns
const TRENCH_FILL := {"oil": 2}
var _sentry_t := {}            ## (host) pid -> seconds to its next shot
var _sentry_dry := {}          ## (host) pid -> told it has no rounds tonight
var _trench_till := {}         ## pid -> when (world seconds) its burning ends


## The base chests within reach of p.
func chests_near(p: Vector3, reach: float) -> Array:
	var out: Array = []
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if acts(pc.kind) == "chest" and w.containers.has("p%d" % pid) and Vector2(pc.pos.x - p.x, pc.pos.z - p.z).length() < reach:
			out.append("p%d" % pid)
	return out


## (host) A sentry at night: the nearest foe within reach, a round from the chests about it, a shot.
func sentry_work(pid: int, pc: Dictionary, dt: float) -> void:
	_sentry_t[pid] = float(_sentry_t.get(pid, 0.0)) - dt
	if not w.night:
		_sentry_dry.erase(pid)
		return
	if float(_sentry_t[pid]) > 0.0:
		return
	var head: Vector3 = pc.pos + Vector3(0, 1.6, 0)
	var best = null
	var bd := SENTRY_REACH
	var space: PhysicsDirectSpaceState3D = w.get_world_3d().direct_space_state
	var own: Array[RID] = []
	if pc.get("node") != null and is_instance_valid(pc.node) and pc.node.has_meta("body"):
		own.append((pc.node.get_meta("body") as CollisionObject3D).get_rid())
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive():
			var d: float = e.global_position.distance_to(head)
			if d < bd:
				# (0.53) only one it can see: its rounds fly now, and one fired into a bank of earth is wasted
				var q := PhysicsRayQueryParameters3D.create(head, e.global_position + Vector3(0, 0.9 * float(e.spec.get("size", 1.0)), 0), 1)
				q.exclude = own
				if not space.intersect_ray(q).is_empty():
					continue
				bd = d
				best = e
	if best == null:
		return
	var cids := chests_near(pc.pos, SENTRY_CHESTS)
	var have := 0
	for cid in cids:
		have += w._cont_count(cid, "rounds")
	if have <= 0:
		if not _sentry_dry.has(pid):
			_sentry_dry[pid] = true
			w.shared("_w_note", ["A Clockwork Sentry clicks on an empty chamber: it has no rounds in the chests by it."])
		return
	_sentry_t[pid] = SENTRY_EVERY
	w._rq_spend(Net.me(), cids, "rounds", 1)
	# (0.53 playtest) A real round, as every gun's is (Calibres: its speed, drag and drop), not a sure hit: aimed
	# at the foe's middle, led for how it moves and held over for the drop, with the spring gun's own small scatter;
	# it flies, goes through thin cover, and may miss or strike a wall in the way
	var at: Vector3 = best.global_position + Vector3(0, 0.9 * float(best.spec.get("size", 1.0)), 0)
	var v0 := Calibres.speed(SENTRY_GUN, [])
	var d := head.distance_to(at)
	var f: Array = Calibres.flight(SENTRY_GUN, v0, d)
	var mv: Vector3 = best.velocity if best is CharacterBody3D else Vector3.ZERO
	at += Vector3(mv.x, 0, mv.z) * float(f[1]) + Vector3(0, float(f[0]), 0)
	var dir := (at - head).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	dir = (dir + side * randfn(0.0, SENTRY_SCATTER) + Vector3.UP * randfn(0.0, SENTRY_SCATTER)).normalized()
	var b := LesserSpeeb.Bolt.new()
	b.level = w
	b.look = "round"
	b.gun = SENTRY_GUN
	b.at_foes = true
	b.damage = SENTRY_SHOT
	b.life = 2.0
	b.velocity = dir * v0
	for t in w.targets():
		if t is CollisionObject3D:
			b.skip.append((t as CollisionObject3D).get_rid())
	if pc.get("node") != null and is_instance_valid(pc.node) and pc.node.has_meta("body"):
		b.skip.append((pc.node.get_meta("body") as CollisionObject3D).get_rid())
	w.add_child(b)
	b.global_position = head + dir * 0.6
	w.shared("_w_sentry_shot", [pid, at])


## Everyone's own: the sentry's head turns on its foe, a flash and a crack.
func _w_sentry_shot(pid: int, to: Vector3) -> void:
	if Net.dedicated or not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	if is_instance_valid(pc.node) and pc.node.has_meta("head"):
		var head: Node3D = pc.node.get_meta("head")
		var d: Vector3 = to - head.global_position
		head.global_rotation.y = atan2(-d.x, -d.z)
	if w.player and w.player.global_position.distance_to(pc.pos) < 160.0:
		w.folk_shot("pistol9", pc.pos + Vector3(0, 1.6, 0), to, "pistol9", -10)
		w.burst(pc.pos + Vector3(0, 1.6, 0), Color(1.0, 0.8, 0.45))


## The trench's state: "full", "burning" or "empty".
func trench_state(pid: int) -> String:
	if float(_trench_till.get(pid, 0.0)) > w.world_hours() * 3600.0:
		return "burning"
	return "full" if str(w.pieces[pid].get("crop", "")) == "oil" else "empty"


## E at a trench: light it with a torch from the pack, or fill it again with oil.
func trench_tend(pid: int) -> void:
	if not w.pieces.has(pid):
		return
	match trench_state(pid):
		"burning":
			w.hud.notify("The trench is burning.")
		"full":
			if w.inv.count("torch") < 1:
				w.hud.notify("Light it with a torch, a shot or a fire bottle.")
				return
			w.shared("_rq_trench", [pid, "light"])
		"empty":
			var cost: Dictionary = w.skills.cost(TRENCH_FILL)
			if not w.stock_pay(cost):
				w.hud.notify("Filling the trench takes %s." % Items.cost_text(cost))
				w.sfx("deny", -10)
				return
			w.shared("_rq_trench", [pid, "fill"])


## (host) A trench lit or filled.
func _rq_trench(pid: int, what: String) -> void:
	if not Net.authority() or not w.pieces.has(pid):
		return
	if what == "light" and trench_state(pid) == "full":
		w.shared("_w_plant", [pid, "", w.world_hours()])
		w.shared("_w_trench_lit", [pid, w.world_hours() * 3600.0 + TRENCH_SECS])
	elif what == "fill" and trench_state(pid) == "empty":
		w.shared("_w_plant", [pid, "oil", w.world_hours()])


## Everyone: the ditch takes fire along its length.
func _w_trench_lit(pid: int, till: float) -> void:
	if not w.pieces.has(pid):
		return
	_trench_till[pid] = till
	var pc: Dictionary = w.pieces[pid]
	var along := Vector3(cos(pc.yaw), 0, -sin(pc.yaw))
	for i in [-1, 1]:
		var at: Vector3 = pc.pos + along * (GRID * 0.25 * i) + Vector3(0, 0.1, 0)
		var fp := FirePool.make(w, at, GRID * 0.35, TRENCH_SECS, i < 0, i < 0)
		if fp == null:
			continue
	if w.player and w.player.global_position.distance_to(pc.pos) < 150.0:
		w.sfx("boom", -8, pc.pos, 1.4)


## (host) Fire or a shot reaches a piece: an oil trench full of oil takes light.
func fire_reached(at: Vector3, radius: float) -> void:
	if not Net.authority():
		return
	for pid in w.pieces.keys():
		if w.pieces[pid].kind == "oil_trench" and w.pieces[pid].pos.distance_to(at) < radius + GRID * 0.5 and trench_state(pid) == "full":
			_rq_trench(pid, "light")


## A tripwire flare at night (each player's own: nothing need be sent): a foe at its wire, and the flare goes up.
func _trip_work(pid: int, pc: Dictionary) -> void:
	_trip_t[pid] = float(_trip_t.get(pid, 0.0)) - 0.5
	if float(_trip_t[pid]) > 0.0 or not w.night:
		return
	var along := Vector3(cos(pc.yaw), 0, -sin(pc.yaw))
	for e in w.enemies:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var d: Vector3 = e.global_position - pc.pos
		d.y = 0.0
		if absf(d.dot(along)) < GRID * 0.5 + 0.3 and (d - along * d.dot(along)).length() < TRIP_NEAR:
			trip(pid)
			return


## The flare goes up: it lights the ground and shows the foes about it a while.
func trip(pid: int) -> void:
	if not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	_trip_t[pid] = TRIP_AGAIN
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(pc.pos) < TRIP_SHOW:
			e.reveal(TRIP_BURN)
	w.sfx("flare", -2, pc.pos)
	if is_instance_valid(pc.node):
		var fl := OmniLight3D.new()
		fl.light_color = Color(1.0, 0.45, 0.35)
		fl.light_energy = 5.0
		fl.omni_range = 26.0
		fl.position = Vector3(0, 9.0, 0)
		pc.node.add_child(fl)
		var spark := _part(pc.node, null, Vector3(0.3, 0.3, 0.3), Vector3(0, 9.0, 0), w._m.flame, false)
		var tw := fl.create_tween()
		tw.tween_property(fl, "position:y", 4.0, TRIP_BURN)
		tw.parallel().tween_property(fl, "light_energy", 0.5, TRIP_BURN)
		if spark:
			tw.parallel().tween_property(spark, "position:y", 4.0, TRIP_BURN)
		tw.tween_callback(func():
			fl.queue_free()
			if is_instance_valid(spark):
				spark.queue_free())
	if w.player and w.player.global_position.distance_to(pc.pos) < 150.0:
		w.hud.notify("A tripwire flare goes up!")


## A bell frame at night: foes within its reach, and it rings for anyone who can hear it (each player's own ears,
## so nothing need be sent). Then it is still a while.
func _bell_work(pid: int, pc: Dictionary, me: Vector3) -> void:
	_bell_t[pid] = float(_bell_t.get(pid, 0.0)) - 0.5
	if me == Vector3.INF or float(_bell_t[pid]) > 0.0 or not w.night or me.distance_to(pc.pos) > BELL_HEAR:
		return
	for e in w.enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(pc.pos) < BELL_REACH:
			_bell_t[pid] = BELL_AGAIN
			w.sfx("bell", -4, pc.pos, 0.8)
			var sw = pc.node.get_meta("swing", null)
			if sw is Node3D:
				var tw := create_tween()
				for i in 3:
					tw.tween_property(sw, "rotation:x", 0.5, 0.35).set_trans(Tween.TRANS_SINE)
					tw.tween_property(sw, "rotation:x", -0.5, 0.7).set_trans(Tween.TRANS_SINE)
				tw.tween_property(sw, "rotation:x", 0.0, 0.35)
			w.hud.notify("The bell rings: foes at the walls.")
			return


## A chimney smokes while a fire or a stove burns near it (under it, in the room below).
func _chimney_work(pc: Dictionary) -> void:
	var sm = pc.node.get_meta("smoke", null)
	if not sm is CPUParticles3D:
		return
	var lit := false
	for q in w.pieces:
		var o: Dictionary = w.pieces[q]
		if o.kind in Wasteland.FIRE_KINDS or o.kind == "far_hearth":
			if Vector2(o.pos.x - pc.pos.x, o.pos.z - pc.pos.z).length() < CHIMNEY_FIRE and absf(o.pos.y - pc.pos.y) < 8.0 and (o.kind == "far_hearth" or w.burning(q)):
				lit = true
				break
	(sm as CPUParticles3D).emitting = lit


## Whether a station of one of these kinds stands within a few steps (measured flat, as a bench is).
func at_station(p: Vector3, kinds: Array) -> bool:
	for pid in w.pieces:
		var q: Vector3 = w.pieces[pid].pos
		if w.pieces[pid].kind in kinds and Vector2(q.x - p.x, q.z - p.z).length() < 6.5 and absf(q.y - p.y) < 4.0:
			return true
	return false


## Where a piece would go, if set now.
func _placement(k: String) -> Dictionary:
	var cam: Camera3D = w.player.cam
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [w.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = to if hit.is_empty() else hit.position
	if hit.is_empty():
		at.y = w.terrain.height_at(at.x, at.z)
	return place_at(k, at, hit)


## Where a piece would go with the aim falling at `at` (on what `hit` struck, if anything): the rows, the mirror
## and the plans of WBuildTools ask it of squares and edges away from the aim, so `reach` may be longer.
func place_at(k: String, at: Vector3, hit: Dictionary, reach := REACH + 2.0) -> Dictionary:
	var ci := floori(at.x / GRID)
	var cj := floori(at.z / GRID)
	var cell_c := Vector3((ci + 0.5) * GRID, 0, (cj + 0.5) * GRID)
	var out := {"ok": true, "kind": k}
	match k:
		"floor", "roof", "slope", "spire", "dome":
			var base := _cell_base(ci, cj)
			if base == INF:
				return {}
			# Which storey: of the heights this square may take, the one nearest where the aim fell (STOREYS)
			var y := _deck_height(k, ci, cj, base, at.y)
			out.pos = Vector3(cell_c.x, y if y != INF else base + (0.0 if k == "floor" else STOREY), cell_c.z)
			if y == INF:
				out.ok = false
			# a pitched roof rises away from the pilgrim, then as [R] turns it
			out.yaw = snappedf(w.player.yaw + PI, PI * 0.5) + rot * PI * 0.5 if k == "slope" else 0.0
			out.key = key_of(k, out.pos, out.yaw)
			if k == "floor" and _floor_top(ci, cj) == INF and absf(out.pos.y - base) < 0.01:
				var hs: Array = []
				for c in [[0, 0], [1, 0], [0, 1], [1, 1]]:
					hs.append(w.terrain.height_at((ci + c[0]) * GRID, (cj + c[1]) * GRID))
				if base < hs.max() - 0.3 or base - hs.min() > 3.0:
					out.ok = false
		"gable":
			# on top of the wall aimed at, its high end as [R] turns it
			var on := _piece_from(hit)
			if on >= 0 and w.pieces[on].kind in ["wall", "window", "doorway", "stonewall"]:
				var wp: Dictionary = w.pieces[on]
				out.pos = wp.pos + Vector3(0, 3.0, 0)
				out.yaw = float(wp.yaw) + (PI if rot % 2 == 1 else 0.0)
				out.key = "gable:" + str(wp.key)
			else:
				out.pos = at
				out.yaw = 0.0
				out.ok = false
				out.key = ""
		"paving":
			# Flagstones on the ground over a square, laid to its slope (WBuildGrand.settle): never on a storey
			var hs: Array = WBuildGrand.corners(w, at)
			var avg := (float(hs[0]) + float(hs[1]) + float(hs[2]) + float(hs[3])) * 0.25
			out.pos = Vector3(cell_c.x, avg, cell_c.z)
			out.yaw = 0.0
			out.key = key_of(k, out.pos, 0.0)
			if hs.max() - hs.min() > 1.6 or _floor_top(ci, cj) != INF:
				out.ok = false   # too steep, or a floor stands over it
		"pillar", "column":
			var gi := roundi(at.x / GRID)
			var gj := roundi(at.z / GRID)
			var c := Vector3(gi * GRID, 0, gj * GRID)
			# on the ground or on any floor at this corner, the one nearest the aim
			var hs: Array = []
			for d in [Vector3(0.75, 0, 0.75), Vector3(-0.75, 0, 0.75), Vector3(0.75, 0, -0.75), Vector3(-0.75, 0, -0.75)]:
				hs.append_array(_floor_tops(floori((c.x + d.x) / GRID), floori((c.z + d.z) / GRID)))
			if hs.is_empty() or hs.min() > w.terrain.height_at(c.x, c.z) + 1.5:
				hs.append(w.terrain.height_at(c.x, c.z))
			out.pos = Vector3(c.x, _nearest(hs, at.y), c.z)
			out.yaw = 0.0
			out.key = key_of(k, out.pos, 0.0)
		"wall", "stonewall", "doorway", "window", "palisade", "barricade", "dome_barricade", "half_wall", "railing", "iron_fence", "gate", "archway", "battlement", "hedge":
			var lx := at.x - cell_c.x
			var lz := at.z - cell_c.z
			var e := Vector3.ZERO
			var yaw := 0.0
			var ek := ""
			if absf(lx) > absf(lz):
				e = cell_c + Vector3(signf(lx) * GRID * 0.5, 0, 0)
				yaw = PI * 0.5
				ek = "v:%d:%d" % [ci + (1 if lx > 0 else 0), cj]
			else:
				e = cell_c + Vector3(0, 0, signf(lz) * GRID * 0.5)
				ek = "h:%d:%d" % [ci, cj + (1 if lz > 0 else 0)]
			var base := _edge_base(e, at.y)
			out.pos = Vector3(e.x, base, e.z)
			out.yaw = yaw
			out.key = key_of(k, out.pos, yaw)
		"door":
			var pid := _piece_from(hit)
			if pid < 0 or w.pieces[pid].kind != "doorway":
				out.pos = at
				out.yaw = 0.0
				out.ok = false
				out.key = ""
			else:
				out.pos = w.pieces[pid].pos
				out.yaw = w.pieces[pid].yaw
				out.key = "door:%d" % pid
		_:
			if k == "stairs" and _stair_to_floor(hit, at, out):
				pass   # set against a raised floor's edge
			else:
				var base := at.y
				# On a timber floor, on its planks: they stand a few centimetres proud of the floor's box, and a rug
				# laid on the box lay under them
				var on := _piece_from(hit)
				if on >= 0 and w.pieces[on].kind == "floor" and int(w.pieces[on].get("tier", 0)) == 0 and str(w.pieces[on].get("style", "camp")) == "camp":
					base = maxf(base, float(w.pieces[on].pos.y) + PLANK_TOP)
				out.pos = Vector3(snappedf(at.x, 0.5), base, snappedf(at.z, 0.5))
				out.yaw = w.player.yaw + rot * PI * 0.5
				out.key = "free:%d:%d:%s" % [roundi(at.x * 2.0), roundi(at.z * 2.0), k]
				if k == "chandelier" and not _occupied("floor:%d:%d" % [ci, cj], out.pos.y + STOREY):
					out.ok = false   # it hangs from a ceiling: a roof or a floor a storey over it
	if out.key != "" and _occupied(out.key, out.pos.y):
		out.ok = false
	if w.player.global_position.distance_to(out.pos) > reach:
		out.ok = false
	if not spot_ok(out.pos):
		out.ok = false
	return out


## Whether anything may be built here at all: not in a town, nor by a beacon.
func spot_ok(p: Vector3) -> bool:
	if w.settlement_at(p, 6.0) != "":
		return false
	for bp in WPlaces.beacon_points():
		if Vector2(p.x, p.z).distance_to(bp) < 14.0:
			return false
	return true


## Stairs aimed at a floor that stands above the pilgrim (one on posts over falling ground) go up to it: their top
## meets the floor's near edge, facing in, and their foot goes down into the ground as far as it must. They were
## set where the aim fell, a full storey high, and so never met a floor raised a metre or two. Aimed at a floor
## one stands on, they go up from it as before (to a roof or a floor above).
func _stair_to_floor(hit: Dictionary, at: Vector3, out: Dictionary) -> bool:
	var on := _piece_from(hit)
	var fc := Vector2i(floori(at.x / GRID), floori(at.z / GRID))
	var top := _floor_top(fc.x, fc.y)
	if on >= 0 and w.pieces[on].kind == "floor":
		var fp: Vector3 = w.pieces[on].pos
		fc = Vector2i(floori(fp.x / GRID), floori(fp.z / GRID))
		top = fp.y   # the floor aimed at, whatever storey it is on
	if top == INF:
		return false
	var me: Vector3 = w.player.global_position
	if me.y > top + FLOOR_WALK - 0.4:
		return false   # standing on it, or as high: up from it, as stairs always went
	# The edge that faces the pilgrim
	var c := Vector3((fc.x + 0.5) * GRID, 0, (fc.y + 0.5) * GRID)
	var to := Vector2(me.x - c.x, me.z - c.z)
	var d := Vector3(signf(to.x), 0, 0) if absf(to.x) > absf(to.y) else Vector3(0, 0, signf(to.y))
	if d == Vector3.ZERO:
		d = Vector3(0, 0, 1)
	var mid: Vector3 = c + d * (GRID * 0.5 + STAIR_RUN * 0.5)
	out.pos = Vector3(mid.x, top + FLOOR_WALK - STAIR_RISE, mid.z)
	out.yaw = atan2(d.x, d.z)   # its top (its own -Z) toward the floor
	out.key = key_of("stairs", out.pos, out.yaw)
	return true


const FLOOR_WALK := 0.15   ## a floor's walking face, over its piece's height (the top of its box)
const STAIR_RISE := 3.0    ## how high a flight goes
const STAIR_RUN := 3.6     ## and how far it runs, foot to top


## Whether a piece stands on an upper storey (0.45): a floor over another floor of its square, or a wall over a
## floor or a wall a storey down. It has no footing below its line and no posts down to the ground.
func upper(k: String, p: Vector3, yaw: float) -> bool:
	if k == "floor":
		for f in _floor_tops(floori(p.x / GRID), floori(p.z / GRID)):
			if float(f) < p.y - 1.0:
				return true
		return false
	if not (k in EDGE_KINDS or k == "gable" or k == "column"):
		return false
	var side := Vector3(sin(yaw), 0, cos(yaw)) * 0.75   # across the wall's line
	for q in [p + side, p - side]:
		for f in _floor_tops(floori(q.x / GRID), floori(q.z / GRID)):
			if float(f) < p.y - 1.0:
				return true
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.kind in EDGE_KINDS and Vector2(pc.pos.x - p.x, pc.pos.z - p.z).length() < 0.2 and float(pc.pos.y) < p.y - 1.0:
			return true
	return false


## Something went up under pieces already standing (a ground floor under a balcony, a wall under one): those over
## it are made again, without their footings and posts.
func _settle_above(p: Vector3, yaw: float, k: String) -> void:
	for pid in w.pieces.keys():
		var pc: Dictionary = w.pieces[pid]
		if float(pc.pos.y) < p.y + 1.0 or not is_instance_valid(pc.node):
			continue
		var near: bool = Vector2(pc.pos.x - p.x, pc.pos.z - p.z).length() < GRID * 0.9
		if near and pc.kind in ["floor", "wall", "window", "doorway", "stonewall", "half_wall", "railing", "iron_fence", "palisade", "gable", "archway", "battlement", "hedge", "column"] and upper(pc.kind, pc.pos, pc.yaw) and pc.node.get_meta("footed", true):
			_rebuild(pid)


## A floor held level above falling ground stands on posts down to it.
func _stilts(n: Node3D, p: Vector3) -> void:
	var under := p.y - 1.05
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var x: float = p.x + c.x * (GRID * 0.5 - 0.2)
		var z: float = p.z + c.y * (GRID * 0.5 - 0.2)
		var g: float = w.terrain.height_at(x, z)
		var h := under - g
		if h > 0.05:
			_part(n, null, Vector3(0.22, h + 0.1, 0.22), Vector3(c.x * (GRID * 0.5 - 0.2), -1.05 - h * 0.5, c.y * (GRID * 0.5 - 0.2)), w._m.darkwood, false)


func _cell_base(ci: int, cj: int) -> float:
	var hs: Array = []
	for c in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		hs.append(w.terrain.height_at((ci + c[0]) * GRID, (cj + c[1]) * GRID))
	var fl := _floor_top(ci, cj)
	if fl != INF:
		return fl
	# A floor beside another lies level with it when the ground lets it: it may stand on posts up to
	# three metres over falling ground, and the ground may rise a little above it before it shows
	var top: float = hs.max()
	var low: float = hs.min()
	var best := INF
	for d in [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]]:
		var nb := _floor_top(ci + d[0], cj + d[1])
		if nb != INF and top <= nb + 0.3 and nb - low <= 3.0 and (best == INF or absf(nb - top) < absf(best - top)):
			best = nb
	if best != INF:
		return best
	# Alone, it is raised to the next quarter metre, so floors laid apart still tend to meet level
	return ceilf(top * 4.0) / 4.0


func _slope(ci: int, cj: int) -> float:
	var hs: Array = []
	for c in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		hs.append(w.terrain.height_at((ci + c[0]) * GRID, (cj + c[1]) * GRID))
	return hs.max() - hs.min()


## The lowest floor of a square (its ground storey), or INF if it has none.
func _floor_top(ci: int, cj: int) -> float:
	var tops := _floor_tops(ci, cj)
	return float(tops[0]) if not tops.is_empty() else INF


## Every floor of a square, lowest first: one to a storey.
func _floor_tops(ci: int, cj: int) -> Array:
	var key := "floor:%d:%d" % [ci, cj]
	var out: Array = []
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pc.key == key and pid != _ignore:
			out.append(float(pc.pos.y))
	out.sort()
	return out


## Of these heights, the one nearest y (the lower on a near tie), or INF if there are none.
static func _nearest(hs: Array, y: float) -> float:
	var best := INF
	for h in hs:
		if best == INF or absf(float(h) - y) < absf(best - y) - 0.01:
			best = float(h)
	return best


## Storeys (0.45): floors, walls and roofs stack a storey apart, up to STOREYS floors to a square. Where a floor,
## roof or pitched roof may go in a square, the one nearest the aim of: the ground (base) for a first floor; a
## storey over each floor of the square; level with an upper floor beside it, one square out, for a balcony; and
## for a roof, a storey over the square's floors or over a floor beside it (a porch roof, on posts). A storey a
## floor or a roof holds already is passed over. INF if none is free.
const STOREY := 3.0
const STOREYS := 5   ## (0.53: five, for towers and halls; three before)

func _deck_height(k: String, ci: int, cj: int, base: float, aim: float) -> float:
	var tops := _floor_tops(ci, cj)
	var hs: Array = []
	if k == "floor":
		if tops.is_empty():
			hs.append(base)
		if tops.size() < STOREYS:
			for f in tops:
				hs.append(float(f) + STOREY)
			for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nb := _floor_tops(ci + d[0], cj + d[1])
				for i in range(1, nb.size()):
					hs.append(float(nb[i]))   # an upper floor beside it, held by the floor under it: a balcony
	else:
		if tops.is_empty():
			hs.append(base + STOREY)
		for f in tops:
			hs.append(float(f) + STOREY)
		for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			for f in _floor_tops(ci + d[0], cj + d[1]):
				hs.append(float(f) + STOREY)
	var free: Array = []
	for h in hs:
		if not _occupied("floor:%d:%d" % [ci, cj], float(h)) and not free.has(h):
			free.append(h)
	return _nearest(free, aim)


## A wall stands on a floor beside it, or on the ground, or on the wall under it. Given the aim, the one of those
## nearest it, so a pilgrim on an upper floor builds that storey's walls; without, the highest floor beside it.
func _edge_base(e: Vector3, aim := -INF) -> float:
	var hs: Array = []
	for off in [Vector3(0.75, 0, 0), Vector3(-0.75, 0, 0), Vector3(0, 0, 0.75), Vector3(0, 0, -0.75)]:
		var p: Vector3 = e + off
		hs.append_array(_floor_tops(floori(p.x / GRID), floori(p.z / GRID)))
	if aim == -INF:
		return float(hs.max()) if not hs.is_empty() else w.terrain.height_at(e.x, e.z)
	if hs.is_empty():
		hs.append(w.terrain.height_at(e.x, e.z))
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if pid != _ignore and pc.kind in ["wall", "window", "doorway", "stonewall", "archway"] and Vector2(pc.pos.x - e.x, pc.pos.z - e.z).length() < 0.2:
			var top := float(pc.pos.y) + STOREY   # on top of the wall below
			if not hs.any(func(h): return absf(float(h) - top) < 0.5):
				hs.append(top)
	return _nearest(hs, aim)


## Whether this place is held. A key names a square, an edge or a spot; storeys (0.45) stack a storey apart, so
## a piece holds its key only near its own height, and a floor and a roof hold one square's storey alike.
func _occupied(key: String, y := INF) -> bool:
	var deck := key.begins_with("floor:") or key.begins_with("roof:")
	var sq := key.substr(key.find(":")) if deck else ""
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		var same: bool = pid != _ignore and (pc.key == key or (deck and (pc.key == "floor" + sq or pc.key == "roof" + sq)))
		if same and (y == INF or absf(float(pc.pos.y) - y) < STOREY - 0.5):
			return true
	return false


func _piece_from(hit: Dictionary) -> int:
	if hit.is_empty():
		return -1
	var c = hit.collider
	if c is Node and c.has_meta("piece"):
		return int(c.get_meta("piece"))
	return -1


func place() -> void:
	if taking:
		take_down()
		return
	if pick_to_move and moving < 0:
		move_key()
		return
	if moving >= 0:
		if _plan.is_empty() or not _plan.ok:
			w.sfx("deny", -10)
			return
		w.shared("_rq_move", [Net.me(), moving, _plan.pos, _plan.yaw])
		w.sfx("carve", -4, _plan.pos)
		var pid := moving
		moving = -1
		_ignore = -1
		# shown again where it now stands once the host says so; if the host says no, where it was
		get_tree().create_timer(1.5, false).timeout.connect(func():
			if w.pieces.has(pid) and is_instance_valid(w.pieces[pid].node) and moving != pid:
				w.pieces[pid].node.visible = true)
		_hint()
		return
	if tools.plan_active():
		tools.place_plan()
		return
	if tools.copying:
		tools.copy_aimed()
		return
	if tools.place_rows(_plan):
		return
	if _plan.is_empty() or not _plan.ok:
		w.sfx("deny", -10)
		return
	var k: String = _plan.kind
	var barred := WBuildTiers.why(w, k)
	if barred != "":
		w.hud.notify("The %s is not yet yours to build. %s." % [Items.PIECES[k].name, barred])
		w.sfx("deny", -10)
		return
	if k == "sentry" and sentries_near(_plan.pos) >= SENTRY_MAX:
		w.hud.notify("A base takes two Clockwork Sentries at most.")
		w.sfx("deny", -10)
		return
	var cost: Dictionary = piece_cost(k)
	# Quick Camp: once a night a campfire is laid for nothing
	if acts(k) == "campfire" and w.skills.has_boon("quick_camp") and not w.quick_camp_spent:
		cost = {}
		w.quick_camp_spent = true
		w.hud.notify("Quick Camp: a fire laid in a breath. Again tomorrow night.")
	if not w.stock_pay(cost):
		w.hud.notify("You lack the makings: %s." % Items.cost_text(cost))
		w.sfx("deny", -10)
		return
	w.sfx("carve", -4, _plan.pos)
	_hint.call_deferred()
	w.shared("_rq_build", [Net.me(), k, _plan.pos, _plan.yaw, w.skills.build_hp_mult(), cost, style_for(k)])
	w.award("build")
	tools.after_place(k, _plan)
	if acts(k) == "bedroll":
		w.bedroll = _plan.pos
		w.hud.notify("You will wake at this bedroll if you fall.")
		w.autosave_soon(2.0)


## Right click while building: puts back a piece being moved, else turns taking-down mode on or off. It never
## takes a piece down by itself (a click in the mode does).
func dismantle() -> void:
	if tools.cancel():
		return
	if moving >= 0 or pick_to_move:
		cancel_move()
		return
	set_taking(not taking)
	w.sfx("carve", -16, w.player.global_position, 1.6 if taking else 1.2)


## Where the aim falls now: on what it strikes within reach, else on the ground under its end.
func aim_point() -> Vector3:
	var cam: Camera3D = w.player.cam
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * REACH
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = [w.player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return Vector3(to.x, w.terrain.height_at(to.x, to.z), to.z)
	return hit.position


## The built piece in sight and within reach, or -1.
func aimed() -> int:
	var cam: Camera3D = w.player.cam
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_transform.basis.z * REACH, 1 | 16)
	q.exclude = [w.player.get_rid()]
	var pid := _piece_from(get_world_3d().direct_space_state.intersect_ray(q))
	return pid if w.pieces.has(pid) else -1


## Builds the wall or floor in sight up a tier: timber to stone, stone to iron. False if nothing is in sight.
func upgrade() -> bool:
	if taking:
		return false
	var pid := aimed()
	if pid < 0:
		return false
	if hurt(pid):
		mend_pid(pid)   # a hurt piece is mended first; built up or restyled once whole
	elif _restyles(pid):
		restyle_pid(pid, style)
	else:
		upgrade_pid(pid)
	return true


## Whether [E] on this piece gives it the chosen look (it takes a look, and wears another) rather than building it up.
func _restyles(pid: int) -> bool:
	var pc: Dictionary = w.pieces[pid]
	return WBuildStyles.takes(pc.kind) and style_for(pc.kind) != str(pc.get("style", "camp"))


## Gives a built piece another look, for a quarter of its makings. True if it was paid for.
func restyle_pid(pid: int, s: String) -> bool:
	var pc: Dictionary = w.pieces[pid]
	if not WBuildStyles.takes(pc.kind) or not WBuildStyles.learned(w, s) or str(pc.get("style", "camp")) == s:
		return false
	var cost: Dictionary = w.skills.cost(WBuildStyles.restyle_cost(pc.kind))
	if not w.stock_pay(cost):
		w.hud.notify("To build it in the %s way: %s." % [WBuildStyles.name_of(s), Items.cost_text(cost)])
		w.sfx("deny", -10)
		return false
	w.sfx("carve", -4, pc.pos)
	w.shared("_rq_style", [Net.me(), pid, s, cost])
	w.award("build")
	return true


## How near a pilgrim must stand to a piece for the host to build, move, restyle, raise or take it down at their
## word: the build reach, with room for a piece's own size, a storey or two up, and a pose a moment old. A row or
## a plan (WBuildTools, 0.53) sets pieces further off, so a new piece may be asked for up to BUILD_ASK_REACH away.
const ASK_REACH := 14.0
const BUILD_ASK_REACH := 70.0

## Whether the pilgrim who asks stands near enough to `p` (the host's own asks always are). A joiner far off,
## or not yet seen, is refused, so no one can pull down another's camp from across the waste.
func within_ask(by: int, p: Vector3, reach := ASK_REACH) -> bool:
	if by == Net.me() or not Net.online:
		return true
	var a = w.avatars.get(by)
	if a == null or not is_instance_valid(a) or not bool(a.get("_has_pose")):
		return false
	return (a.get("_to") as Vector3).distance_to(p) <= reach


func _rq_style(by: int, pid: int, s: String, paid = null) -> void:
	if not Net.authority():
		return
	if not w.pieces.has(pid) or not within_ask(by, w.pieces[pid].pos) or not WBuildStyles.STYLES.has(s) or not WBuildStyles.takes(w.pieces[pid].kind) \
			or str(w.pieces[pid].get("style", "camp")) == s:
		# Turned down (torn down meanwhile, or already in that look): what was paid goes back
		if w.pieces.has(pid):
			Net.call_peer(by, "_w_give", [_refund(WBuildStyles.restyle_cost(w.pieces[pid].kind), paid)])
		elif paid is Dictionary:
			Net.call_peer(by, "_w_give", [_refund(paid, paid)])
		return
	w.shared("_w_style", [pid, s])


## A piece rebuilt in another look, where it stood, as strong as it was.
func _w_style(pid: int, s: String) -> void:
	if not w.pieces.has(pid):
		return
	w.pieces[pid].style = s
	_rebuild(pid)


## Builds one piece up a step, if the world has opened that step and the makings are carried. True if it was paid for.
func upgrade_pid(pid: int) -> bool:
	var pc: Dictionary = w.pieces[pid]
	var mats: Array = WBuildTiers.MATERIALS
	if not pc.kind in UPGRADES:
		w.hud.notify("Only walls, windows, doorways and floors can be built up.")
		return false
	var t := int(pc.get("tier", 0))
	if t >= mats.size() - 1:
		w.hud.notify("It is %s already: it can be built up no further." % str(mats[t].name).to_lower())
		return false
	var barred := WBuildTiers.material_why(w, t + 1)
	if barred != "":
		w.hud.notify("%s comes later. %s." % [mats[t + 1].name, barred])
		w.sfx("deny", -10)
		return false
	var cost: Dictionary = w.skills.cost(mats[t + 1].cost)
	if not w.stock_pay(cost):
		w.hud.notify("To build it up to %s: %s." % [str(mats[t + 1].name).to_lower(), Items.cost_text(cost)])
		w.sfx("deny", -10)
		return false
	w.sfx("crumble" if t == 0 else "mag_in", -4, pc.pos)
	w.shared("_rq_tier", [Net.me(), pid, t + 1, cost, w.skills.build_hp_mult()])
	w.award("build")
	return true


func _rq_tier(by: int, pid: int, t: int, paid = null, hm := 1.0) -> void:
	if not Net.authority():
		return
	var mats: Array = WBuildTiers.MATERIALS
	if not w.pieces.has(pid) or not within_ask(by, w.pieces[pid].pos) or int(w.pieces[pid].get("tier", 0)) != t - 1 or t >= mats.size():
		Net.call_peer(by, "_w_give", [_refund(mats[clampi(t, 1, mats.size() - 1)].cost, paid)])
		return
	var k: String = w.pieces[pid].kind
	w.shared("_w_tier", [pid, t, float(Items.PIECES[k].hp) * float(mats[t].hp) * clampf(hm, 1.0, 2.1)])   # Mason counts as it does for a new piece


## A piece rebuilt in its new tier, where it stood.
func _w_tier(pid: int, t: int, hp: float) -> void:
	if not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	pc.tier = t
	pc.hp = hp
	pc.max = hp   # built up: whole, at its new strength
	_rebuild(pid)


## A built piece's node made again from what it is now (its step and its look), the old one let go.
func _rebuild(pid: int) -> void:
	var pc: Dictionary = w.pieces[pid]
	var old: Node3D = pc.node
	var up := upper(pc.kind, pc.pos, pc.yaw)
	var n := _make(pc.kind, false, int(pc.get("tier", 0)), not up, str(pc.get("style", "camp")))
	add_child(n)
	n.global_position = pc.pos
	n.rotation.y = pc.yaw
	pc.node = n
	WBuildGrand.settle(w, n, pc.kind, pc.pos)
	if pc.kind == "floor" and not up:
		_stilts(n, pc.pos)
	for b in n.find_children("*", "StaticBody3D", true, false):
		b.set_meta("piece", pid)
	if acts(pc.kind) == "door":
		var body: StaticBody3D = n.get_meta("body")
		w.personal_interactable(body, "Open the " + _door_word(pc.kind), func(): w.shared("_rq_door", [pid]))
		if pc.get("open", false):
			(n.get_meta("hinge") as Node3D).rotation.y = 1.7
			body.collision_layer = 16
			body.set_meta("prompt", "Close the " + _door_word(pc.kind))
	old.queue_free()


# ------------------------------------------------------------------ the host decides what stands

func key_of(k: String, p: Vector3, yaw: float) -> String:
	var ci := floori(p.x / GRID)
	var cj := floori(p.z / GRID)
	match k:
		"floor", "roof":
			return "%s:%d:%d" % [k, ci, cj]
		"slope", "spire", "dome":
			return "roof:%d:%d" % [ci, cj]
		"paving":
			return "pave:%d:%d" % [ci, cj]
		"pillar", "column":
			return "post:%d:%d" % [roundi(p.x / GRID), roundi(p.z / GRID)]
		"gable":
			return "gable:" + _edge_key(p, yaw)
	if k in EDGE_KINDS:
		return _edge_key(p, yaw)
	match k:
		"door":
			for pid in w.pieces:
				var pc: Dictionary = w.pieces[pid]
				if pc.kind == "doorway" and pc.pos.distance_to(p) < 0.1:
					return "door:%d" % pid
			return "door:?"
	return "free:%d:%d:%s" % [roundi(p.x * 2.0), roundi(p.z * 2.0), k]


func _edge_key(p: Vector3, yaw: float) -> String:
	if absf(sin(yaw)) > 0.5:
		return "edge:v:%d:%d" % [roundi(p.x / GRID), floori(p.z / GRID)]
	return "edge:h:%d:%d" % [floori(p.x / GRID), roundi(p.z / GRID)]


func _rq_build(by: int, k: String, p: Vector3, yaw: float, hm := 1.0, paid = null, sty := "camp") -> void:
	if not Net.authority():
		return
	var key := key_of(k, p, yaw)
	if _occupied(key, p.y) or key == "door:?" or not Items.PIECES.has(k) or not within_ask(by, p, BUILD_ASK_REACH):
		if Items.PIECES.has(k):
			Net.call_peer(by, "_w_give", [_refund(_dearest(k), paid)])
		return
	var pid: int = w.piece_next
	w.piece_next += 1
	w.shared("_w_piece", [pid, k, p, yaw, float(Items.PIECES[k].hp) * clampf(hm, 1.0, 2.1), sty if WBuildStyles.takes(k) and WBuildStyles.STYLES.has(sty) else "camp"])
	if k in Wasteland.FIRE_KINDS:
		w.shared("_w_fuel", [pid, w.world_hours() + Wasteland.FUEL_START])
	if acts(k) in ["chest", "postbox"]:
		w.shared("_w_cont", ["p%d" % pid, Inventory.new(int(Items.PIECES[k].get("slots", 16))).to_data()])
	if k == "oil_trench":
		w.shared("_w_plant", [pid, "oil", w.world_hours()])   # built full


## What a piece costs this pilgrim (0.50): their skills first, then three times over for a trade's piece (the
## tinker's sentry, the cook's long table) in other hands, as a trade good is.
func piece_cost(k: String) -> Dictionary:
	var c: Dictionary = w.skills.cost(Items.PIECES[k].cost)
	if not Items.PIECES[k].has("trade") or w.trades.is_(str(Items.PIECES[k].trade)):
		return c
	var out := {}
	for it in c:
		out[it] = int(c[it]) * WTrades.OPEN_MULT
	return out


## The most a piece can cost anyone (a trade's piece, three times over): what a refund is held to.
func _dearest(k: String) -> Dictionary:
	var c: Dictionary = (Items.PIECES[k].cost as Dictionary).duplicate()
	if Items.PIECES[k].has("trade"):
		for it in c:
			c[it] = int(c[it]) * WTrades.OPEN_MULT
	return c


## How many Clockwork Sentries stand within a base's ground of p (a base takes two).
func sentries_near(p: Vector3) -> int:
	var n := 0
	for pid in w.pieces:
		if w.pieces[pid].kind == "sentry" and Vector2(w.pieces[pid].pos.x - p.x, w.pieces[pid].pos.z - p.z).length() < Wasteland.BASE_SAFE:
			n += 1
	return n


## What goes back for a build the host turned down: what was paid (a skill may have made it less), never more than it costs.
func _refund(cost: Dictionary, paid) -> Array:
	var out: Array = []
	for it in cost:
		var n := int(cost[it])
		if paid is Dictionary:
			n = mini(n, int((paid as Dictionary).get(it, 0)))
		if n > 0:
			out.append([it, n])
	return out


## (Crafting R3) What a piece built up to step t gives back when it comes down: half of each step's stuff, as its
## first cost gives back half. An ice-iron wall gives back its ice iron, horn and stone, not only 3 wood.
static func tier_back(t: int) -> Array:
	var sums := {}
	var mats: Array = WBuildTiers.MATERIALS
	for i in range(1, clampi(t, 0, mats.size() - 1) + 1):
		for it in mats[i].cost:
			sums[it] = int(sums.get(it, 0)) + int(mats[i].cost[it])
	var out: Array = []
	for it in sums:
		var n := int(floor(float(sums[it]) * 0.5))
		if n > 0:
			out.append([it, n])
	return out


func _cost_items(k: String, frac: float) -> Array:
	var out: Array = []
	var cost: Dictionary = Items.PIECES[k].cost
	for it in cost:
		var n := int(floor(cost[it] * frac))
		if n > 0:
			out.append([it, n])
	return out


## Moving a piece (0.45): the host sees the place is free (the piece itself left out), and everyone moves it. A
## doorway takes its door with it. Nothing is paid and nothing is lost: a chest keeps what is in it.
func _rq_move(by: int, pid: int, p: Vector3, yaw: float) -> void:
	if not Net.authority() or not w.pieces.has(pid):
		return
	var k: String = w.pieces[pid].kind
	var key := key_of(k, p, yaw)
	_ignore = pid
	var taken := _occupied(key, p.y) or key == "door:?" or not within_ask(by, p) or not within_ask(by, w.pieces[pid].pos)
	_ignore = moving if by == Net.me() else -1
	if taken or w.settlement_at(p, 6.0) != "":
		Net.call_peer(by, "_w_move_denied", [pid])
		return
	w.shared("_w_move", [pid, p, yaw])
	for other in w.pieces.keys():
		if w.pieces[other].key == "door:%d" % pid:
			var dp: Dictionary = w.pieces[other]
			var rel: Vector3 = (dp.pos - w.pieces[pid].pos).rotated(Vector3.UP, yaw - float(w.pieces[pid].yaw))
			w.shared("_w_move", [other, p + rel, float(dp.yaw) + yaw - float(w.pieces[pid].yaw)])


func _w_move(pid: int, p: Vector3, yaw: float) -> void:
	if not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	var was: Vector3 = pc.pos
	pc.pos = p
	pc.yaw = yaw
	pc.key = key_of(pc.kind, p, yaw)
	if pc.kind in ["floor", "wall", "window", "doorway", "stonewall", "half_wall", "railing", "palisade", "gable", "door", "gate", "iron_fence", "roof", "slope", "pillar", "archway", "battlement", "hedge", "column", "paving"]:
		_rebuild(pid)   # its footing and posts are made again for where it now stands
	elif is_instance_valid(pc.node):
		pc.node.global_position = p
		pc.node.rotation.y = yaw
		pc.node.visible = true
	if acts(pc.kind) == "bedroll" and w.bedroll is Vector3 and (w.bedroll as Vector3).distance_to(was) < 0.5:
		w.bedroll = p
	w.ground_changed()
	if pc.kind in ["floor", "wall", "window", "doorway", "stonewall"]:
		_settle_above(p, yaw, pc.kind)
	if moving == pid:
		moving = -1


func _w_move_denied(pid: int) -> void:
	if w.pieces.has(pid) and is_instance_valid(w.pieces[pid].node):
		w.pieces[pid].node.visible = true
	w.hud.notify("That place is taken.")
	w.sfx("deny", -10)


func _rq_unbuild(by: int, pid: int) -> void:
	if not Net.authority() or not w.pieces.has(pid) or not within_ask(by, w.pieces[pid].pos):
		return
	var k: String = w.pieces[pid].kind
	var back := _cost_items(k, 0.5)
	back.append_array(tier_back(int(w.pieces[pid].get("tier", 0))))
	# A doorway's door comes down with it, and gives back its own half
	for other in w.pieces.keys():
		if w.pieces[other].key == "door:%d" % pid and Items.PIECES.has(w.pieces[other].kind):
			back.append_array(_cost_items(w.pieces[other].kind, 0.5))
	# A furnace at work: what is done comes out, and the makings of the rest go back, as when its fire is raked out
	if k == "furnace":
		back.append_array(_furnace_left(pid))
		w.pieces[pid].crop = ""   # (given back here, so not left on the ground as well)
	_gone(pid)
	Net.call_peer(by, "_w_give", [back])


func hit_piece(pid: int, dmg: float) -> void:
	if not Net.authority() or not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	pc.hp -= dmg
	if pc.hp <= 0.0:
		_gone(pid)
	elif Net.online and Time.get_ticks_msec() - int(_hp_send.get(pid, 0)) > 1000:
		_hp_send[pid] = Time.get_ticks_msec()
		w.shared("_w_piece_hp", [pid, pc.hp])


func _gone(pid: int) -> void:
	var pc: Dictionary = w.pieces[pid]
	var cid := "p%d" % pid
	if w.containers.has(cid):
		var items: Array = []
		for s in w.containers[cid]:
			if s != null:
				items.append(s)
		if not items.is_empty():
			w._rq_satchel(0, pc.pos + Vector3(0, 0.3, 0), items, false, "", true)   # a chest's goods are never blown away
		w.shared("_w_satchel_gone", [cid])
	# Nor is a furnace's work: what is done, and the makings of the rest, are left where it stood
	var left := _furnace_left(pid) if pc.kind == "furnace" else []
	if not left.is_empty():
		w._rq_satchel(0, pc.pos + Vector3(0, 0.3, 0), left, false, "", true)
	# A door goes with its doorway
	for other in w.pieces.keys():
		if w.pieces[other].key == "door:%d" % pid:
			w.shared("_w_piece_gone", [other])
	w.shared("_w_piece_gone", [pid])


## A furnace's work in hand, as [id, n]: what is done, and the makings of the rest as they were paid.
func _furnace_left(pid: int) -> Array:
	var job: Dictionary = w.smelt_job(pid)
	if job.is_empty():
		return []
	var done: int = w.smelt_done(pid)
	var left: Array = w._smelt_makings(Wasteland.smelt_recipe(str(job.id)), int(job.times) - done, job.paid)
	if done > 0:
		left.append([str(job.id), done * int(job.per)])
	return left


# ------------------------------------------------------------------ what everyone sees

func _w_piece(pid: int, k: String, p: Vector3, yaw: float, hp: float, sty := "camp") -> void:
	if w.pieces.has(pid):
		return
	if not WBuildStyles.STYLES.has(sty) or not WBuildStyles.takes(k):
		sty = "camp"
	var up := upper(k, p, yaw)
	var n := _make(k, false, 0, not up, sty)
	add_child(n)
	n.global_position = p
	n.rotation.y = yaw
	w.pieces[pid] = {"kind": k, "pos": p, "yaw": yaw, "hp": hp, "max": hp, "node": n, "key": key_of(k, p, yaw), "open": false, "name": "", "crop": "", "sown": 0.0, "style": sty}
	w.piece_next = maxi(w.piece_next, pid + 1)
	w.ground_changed()   # nothing grows or rises under it (see Wasteland.built_over)
	if k == "floor" and not up:
		_stilts(n, p)
	if k in ["floor", "wall", "window", "doorway", "stonewall", "archway"]:
		_settle_above(p, yaw, k)
	WBuildGrand.settle(w, n, k, p)
	for b in n.find_children("*", "StaticBody3D", true, false):
		b.set_meta("piece", pid)
	var body: StaticBody3D = n.get_meta("body")
	if k == "high_seat":
		w.personal_interactable(body, "Sit in the high seat", func():
			var fire := WBuildGrand.fire_of(w, p)
			w.hud.notify(WBuildGrand.reckoning(w, fire).replace("\n", " ") if fire >= 0 else "A high seat wants a hall about it: build it within a campfire's ground.")
			w.sfx("carve", -18, p, 0.7))
	match acts(k):
		"door":
			w.personal_interactable(body, "Open the " + _door_word(k), func(): w.shared("_rq_door", [pid]))
		"chest":
			w.personal_interactable(body, "Open the shelf" if k == "shelf" else "Open the chest", func(): w.shared("_rq_open", [Net.me(), "p%d" % pid]))
			# Held: put away every stack of a kind it already holds, without opening it
			body.set_meta("on_hold", func(): w.store_matching("p%d" % pid))
			body.set_meta("hold_prompt", "Store what's already here")
		"postbox":
			w.personal_interactable(body, "Use the post box", func(): w.ui.open_postbox(pid))
		"bedroll":
			w.personal_interactable(body, "Lie down in the bed" if k == "bed" else "Lie down", func():
				# One owned by another may be rested in, but it is not yours to wake in
				if w.bed_mine_or_free(pid):
					w.bedroll = p
				w.ui.ask_rest("bed", pid))
		"bench":
			w.personal_interactable(body, "Work at the armoury" if k == "armoury" else "Work at the bench", func(): w.ui.open_inventory("arms"))
		"campfire":
			w.personal_interactable(body, "Sit by the fire", func(): w.ui.ask_rest("fire", pid))
		"cookpot":
			w.personal_interactable(body, {"grill": "Cook at the grill", "oven": "Bake at the oven", "stove": "Cook at the stove"}.get(k, "Cook"), func(): w.ui.open_kitchen())
		"furnace":
			w.personal_interactable(body, "Work the furnace", func(): w.ui.open_furnace())
		"torch":
			w.personal_interactable(body, "Add wood to the torch", func(): w.add_wood(pid))
		"planter":
			w.personal_interactable(body, "Tend the planter", func(): w.ui.open_planter(pid))
		"rack":
			w.personal_interactable(body, "Tend the curing rack", func(): w.ui.open_planter(pid))
		"coop":
			w.personal_interactable(body, "Tend the coop", func(): w.ui.open_coop(pid))
		"portal":
			w.personal_interactable(body, "Use the waystone", func(): w.ui.open_portal(pid))
		"shrine":
			w.personal_interactable(body, "Kneel at the shrine", func(): w.ui.open_shrine(pid))
		"trophy_hall":
			w.personal_interactable(body, "Look at the trophies", func(): w.ui.open_hall(pid))
		"keepsake_shelf":
			w.personal_interactable(body, "Look at the keepsakes", func(): w.ui.open_shelf())
		"smokehouse":
			w.personal_interactable(body, "Tend the smokehouse", func(): w.ui.open_planter(pid))
		"well":
			w.personal_interactable(body, "Drink from the well", func(): w.drink_well())
		"ledger_board":
			w.personal_interactable(body, "Read the ledger", func(): w.ui.open_ledger())
		"chart_table":
			w.personal_interactable(body, "Ink in your road and read the chart", func(): w.chart.use())
			body.set_meta("on_hold", func(): w.chart.who())
			body.set_meta("hold_prompt", "See who has inked the chart")
		"cat_basket":
			w.personal_interactable(body, "Send your cat to its basket", func(): w.cat_to_basket(pid))
		"cat_wheel":
			w.personal_interactable(body, "Set your cat running in the wheel", func(): w.cat_to_wheel(pid))
		"long_table":
			w.personal_interactable(body, "Sit down at the long table", func(): w.long_table(pid))
		"oil_trench":
			w.personal_interactable(body, "Tend the oil trench", func(): trench_tend(pid))


func _w_piece_hp(pid: int, hp: float) -> void:
	if w.pieces.has(pid):
		w.pieces[pid].hp = hp


# ------------------------------------------------------------------ mending (0.50)

## A piece's strength when whole. Kept with it since 0.50; a piece from an older save is reckoned from its kind
## and its step (never less than it has now).
func max_hp(pid: int) -> float:
	var pc: Dictionary = w.pieces[pid]
	return maxf(float(pc.get("max", -1.0)), float(pc.hp)) if float(pc.get("max", -1.0)) > 0.0 else whole_hp(pid)


func whole_hp(pid: int) -> float:
	var pc: Dictionary = w.pieces[pid]
	var t := int(pc.get("tier", 0))
	var mats: Array = WBuildTiers.MATERIALS
	var mult := float(mats[clampi(t, 0, mats.size() - 1)].hp) if t > 0 else 1.0
	return maxf(float(Items.PIECES.get(pc.kind, {}).get("hp", 1.0)) * mult, float(pc.hp))


## Loading: a piece's whole strength as it was saved (an older save has none, so it is reckoned).
func set_max(pid: int, m: float) -> void:
	if w.pieces.has(pid):
		w.pieces[pid].max = maxf(m, float(w.pieces[pid].hp)) if m > 0.0 else whole_hp(pid)


## Whether a piece has taken harm worth mending (a scratch of under 1% is let be).
func hurt(pid: int) -> bool:
	if not w.pieces.has(pid) or not Items.PIECES.has(w.pieces[pid].kind) or (Items.PIECES[w.pieces[pid].kind].cost as Dictionary).is_empty():
		return false   # (a post-crate is set down by a rider, not built, and folds away)
	var m := max_hp(pid)
	return float(w.pieces[pid].hp) < m * 0.99 - 0.5


## What mending a piece whole costs before skills: MEND_SHARE of its makings (and its step's) for each part of its
## strength it has lost, halved with a Mallet in the pack; at least one of its dearest making.
func mend_cost(pid: int, mallet := -1) -> Dictionary:
	var pc: Dictionary = w.pieces[pid]
	var full: Dictionary = (Items.PIECES[pc.kind].cost as Dictionary).duplicate()
	var t := int(pc.get("tier", 0))
	if t > 0 and t < WBuildTiers.MATERIALS.size():
		for it in WBuildTiers.MATERIALS[t].cost:
			full[it] = int(full.get(it, 0)) + int(WBuildTiers.MATERIALS[t].cost[it])
	var lost := clampf(1.0 - float(pc.hp) / maxf(max_hp(pid), 1.0), 0.0, 1.0)
	var has_mallet: bool = (w.inv.count("mallet") > 0) if mallet < 0 else mallet > 0
	var frac := lost * MEND_SHARE * (MALLET_CUT if has_mallet else 1.0)
	var out := {}
	var dear := ""
	for it in full:
		var n := int(round(float(full[it]) * frac))
		if n > 0:
			out[it] = n
		if dear == "" or int(full[it]) > int(full[dear]):
			dear = it
	if out.is_empty() and dear != "":
		out[dear] = 1
	return out


## [E] on a hurt piece while building: pay, and the host makes it whole. True if it was paid for.
func mend_pid(pid: int) -> bool:
	if not hurt(pid):
		return false
	var pc: Dictionary = w.pieces[pid]
	var cost: Dictionary = w.skills.cost(mend_cost(pid))
	if not w.stock_pay(cost):
		w.hud.notify("To mend the %s: %s." % [str(Items.PIECES[pc.kind].name).to_lower(), Items.cost_text(cost)])
		w.sfx("deny", -10)
		return false
	w.sfx("carve", -4, pc.pos, 0.9)
	w.shared("_rq_mend", [Net.me(), pid, cost])
	w.award("build")
	return true


func _rq_mend(by: int, pid: int, paid = null) -> void:
	if not Net.authority():
		return
	if not w.pieces.has(pid) or not within_ask(by, w.pieces[pid].pos) or not hurt(pid):
		if paid is Dictionary:
			Net.call_peer(by, "_w_give", [_refund(paid, paid)])   # torn down or mended meanwhile: it goes back
		return
	w.shared("_w_piece_hp", [pid, max_hp(pid)])


## The host mends a piece by a share of its whole strength, for nothing (a fire-keeper's dawn work). True if it mended.
func mend_by(pid: int, share: float) -> bool:
	if not Net.authority() or not hurt(pid):
		return false
	var m := max_hp(pid)
	w.shared("_w_piece_hp", [pid, minf(m, float(w.pieces[pid].hp) + m * share)])
	return true


func _w_piece_gone(pid: int) -> void:
	if not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	w.burst(pc.pos + Vector3(0, 1.0, 0), Color(0.45, 0.35, 0.25))
	w.sfx("crumble", -4, pc.pos)
	pc.node.queue_free()
	w.pieces.erase(pid)
	w.ground_changed()


static func _door_word(k: String) -> String:
	return "gate" if k == "gate" else "door"


func _rq_door(pid: int) -> void:
	if Net.authority() and w.pieces.has(pid):
		w.shared("_w_door", [pid, not w.pieces[pid].open])


func _w_door(pid: int, open: bool) -> void:
	if not w.pieces.has(pid):
		return
	var pc: Dictionary = w.pieces[pid]
	pc.open = open
	var hinge: Node3D = pc.node.get_meta("hinge")
	create_tween().tween_property(hinge, "rotation:y", 1.7 if open else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	var body: StaticBody3D = pc.node.get_meta("body")
	body.collision_layer = 16 if open else (1 | 16)
	body.set_meta("prompt", ("Close the " if open else "Open the ") + _door_word(pc.kind))
	w.sfx("carve", -10, pc.pos, 0.7)


## The nearest piece of a kind within reach, or -1.
func near_pid(p: Vector3, k: String, r: float) -> int:
	var best := -1
	var bd := r
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if acts(pc.kind) == k and pc.pos.distance_to(p) < bd:
			bd = pc.pos.distance_to(p)
			best = pid
	return best


func near_kind(p, k: String, r: float) -> bool:
	if not p is Vector3:
		return false
	for pid in w.pieces:
		var pc: Dictionary = w.pieces[pid]
		if (pc.kind == k or acts(pc.kind) == k) and pc.pos.distance_to(p) < r:
			return true
	return false


# ------------------------------------------------------------------ the pieces themselves

## footing: walls carry a footing below their line, for the ground; an upper storey's walls stand on a floor and have none.
func _make(k: String, is_ghost: bool, tier := 0, footing := true, sty := "camp") -> Node3D:
	var made := _make_piece(k, is_ghost, tier, footing, sty)
	made.set_meta("footed", footing)
	return made


func _make_piece(k: String, is_ghost: bool, tier := 0, footing := true, sty := "camp") -> Node3D:
	var n := Node3D.new()
	var body := StaticBody3D.new()
	body.collision_layer = 0 if is_ghost else (1 | 16)
	body.collision_mask = 0
	n.add_child(body)
	n.set_meta("body", body)
	if k in ["stonewall", "iron_fence", "chimney", "paw_stone", "gargoyle", "fountain"] or tier > 0:
		body.set_meta("hard", true)   # stone, iron and better stop every round; timber does not (Arms.through)
		if k == "iron_fence":
			body.set_meta("mat", "iron")   # (a round glances off iron at a steeper angle than off stone: Calibres)
	if WBuildStyles.drawn_here(k, sty):
		_styled(n, body, k, tier, is_ghost, footing, sty)
		return n
	var m: Dictionary = w._m
	if KIT_WALLS.has(k):
		_kit_wall(n, body, k, tier, is_ghost, footing)
		return n
	if KIT_HOME.has(k):
		_kit_home(n, body, k, is_ghost)
		return n
	if k in FITTINGS:
		_fitting(n, body, k, is_ghost)
		return n
	if WBuildGrand.draws(k):
		WBuildGrand.draw(self, n, body, k, is_ghost, footing)
		return n
	match k:
		"floor":
			body.set_meta("floor", true)   # folk walking by step up onto it (WTownsfolk._ground_y)
			var fm: Material = [m.wood, m.stone, m.iron][tier] if tier < 3 else _bound(tier)
			_part(n, body, Vector3(GRID, 1.2, GRID), Vector3(0, -0.45, 0), fm if tier > 0 or is_ghost else m.darkwood, is_ghost)
			if tier == 0 and not is_ghost:
				_kit(n, "planks", Vector3(GRID, 1.0, GRID), Vector3(0, PLANK_TOP - 0.06, 0), 0.0)
		"roof":
			_part(n, body, Vector3(GRID + 0.2, 0.25, GRID + 0.2), Vector3(0, 0.12, 0), m.thatch, is_ghost)
		"wall":
			_part(n, body, Vector3(GRID, 4.0, 0.3), Vector3(0, 1.0, 0), m.wood, is_ghost)
			for x in [-1.3, 0.0, 1.3]:
				_part(n, null, Vector3(0.18, 4.0, 0.36), Vector3(x, 1.0, 0), m.darkwood, is_ghost)
		"stonewall":
			_part(n, body, Vector3(GRID, 4.0, 0.5), Vector3(0, 1.0, 0), m.stone, is_ghost)
		"doorway":
			_part(n, body, Vector3(0.9, 4.0, 0.3), Vector3(-1.05, 1.0, 0), m.wood, is_ghost)
			_part(n, body, Vector3(0.9, 4.0, 0.3), Vector3(1.05, 1.0, 0), m.wood, is_ghost)
			_part(n, body, Vector3(1.2, 0.8, 0.3), Vector3(0, 2.6, 0), m.wood, is_ghost)
		"door":
			var hinge := Node3D.new()
			# Sized to the kit doorway's own opening (1.2 wide, 2.25 high), with a finger's gap round it
			hinge.position = Vector3(-0.59, 0, 0)
			n.add_child(hinge)
			n.set_meta("hinge", hinge)
			body.reparent(hinge, false)
			_part(hinge, body, Vector3(1.18, 2.23, 0.12), Vector3(0.59, 1.115, 0), m.darkwood, is_ghost)
			_part(hinge, null, Vector3(0.1, 0.1, 0.2), Vector3(1.03, 1.05, 0.08), m.iron, is_ghost)
		"spikes":
			_part(n, body, Vector3(2.8, 1.4, 0.8), Vector3(0, 0.7, 0), null, is_ghost)
			for i in 6:
				var s := _part(n, null, Vector3(0.12, 2.0, 0.12), Vector3(-1.25 + i * 0.5, 0.7, 0), m.wood, is_ghost)
				s.rotation.x = 0.7 if i % 2 == 0 else -0.7
		"campfire":
			_part(n, body, Vector3(1.2, 0.3, 1.2), Vector3(0, 0.15, 0), null if not is_ghost else m.stone, is_ghost)
			if not is_ghost:
				var pit := _kit(n, "sv-campfire-pit", Vector3.ONE * 4.3, Vector3.ZERO, 0.0)
				var pab := _local_aabb(pit)
				pit.position = Vector3(-pab.get_center().x, -pab.position.y, -pab.get_center().z)
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.6, 0.3)
				l.light_energy = 2.2
				l.omni_range = 14.0
				l.shadow_enabled = true
				l.position.y = 1.3
				n.add_child(l)
				var e := WFire.make(1.1, true, true).with_light(l)
				e.position.y = 0.25
				n.add_child(e)
				n.set_meta("fire", [e, l])
		"grill":
			# A low hearth of dressed stone blocks in two courses, a bed of coals in it and an iron grate laid over
			# them, a board shelf on a bracket at the side and the tongs on it
			var st := paint("stone")
			_part(n, body, Vector3(1.6, 0.8, 1.0), Vector3(0, 0.4, 0), m.darkstone, is_ghost)
			for c in 2:
				var off := 0.0 if c == 0 else 0.27
				for i in 3:
					var x := -0.54 + i * 0.54 + off
					var wdt := 0.52
					if c == 1 and i == 2:
						x = 0.67
						wdt = 0.26
					_part(n, null, Vector3(wdt, 0.37, 1.04), Vector3(x, 0.2 + c * 0.39, 0), st, is_ghost)
				if c == 1:
					_part(n, null, Vector3(0.24, 0.37, 1.04), Vector3(-0.68, 0.59, 0), st, is_ghost)
			_part(n, null, Vector3(1.66, 0.06, 1.08), Vector3(0, 0.8, 0), st, is_ghost)
			_part(n, null, Vector3(1.3, 0.06, 0.7), Vector3(0, 0.83, 0), m.ember, is_ghost)
			# a curb of stone round the coals, that the grate rests on
			for z in [-0.47, 0.47]:
				_part(n, null, Vector3(1.66, 0.14, 0.14), Vector3(0, 0.9, z), st, is_ghost)
			for x in [-0.76, 0.76]:
				_part(n, null, Vector3(0.14, 0.14, 0.8), Vector3(x, 0.9, 0), st, is_ghost)
			for gi in 7:
				_part(n, null, Vector3(0.04, 0.04, 0.8), Vector3(-0.6 + gi * 0.2, 0.98, 0), m.iron, is_ghost)
			_part(n, null, Vector3(1.4, 0.05, 0.05), Vector3(0, 0.98, 0.4), m.iron, is_ghost)
			_part(n, null, Vector3(1.4, 0.05, 0.05), Vector3(0, 0.98, -0.4), m.iron, is_ghost)
			_part(n, null, Vector3(0.3, 0.05, 0.05), Vector3(0.95, 0.98, 0), paint("plank_dk"), is_ghost)
			_part(n, null, Vector3(0.42, 0.05, 0.7), Vector3(1.01, 0.78, 0), paint("plank"), is_ghost)
			_beam(n, Vector3(0.82, 0.45, 0), Vector3(1.16, 0.76, 0), 0.05, 0.06, paint("plank_dk"), is_ghost)
			for dz in [-0.03, 0.03]:
				_part(n, null, Vector3(0.36, 0.02, 0.02), Vector3(1.02, 0.815, 0.15 + dz), m.iron, is_ghost)
			if not is_ghost:
				var gl := OmniLight3D.new()
				gl.light_color = Color(1.0, 0.55, 0.25)
				gl.light_energy = 1.1
				gl.omni_range = 7.0
				gl.position.y = 1.2
				n.add_child(gl)
				var ge := WFire.make(0.45, true, false).with_light(gl)
				ge.position.y = 0.86
				n.add_child(ge)
				n.set_meta("fire", [ge, gl])
		"oven":
			# A beehive oven of stone on a plinth: a dark arched mouth, a fire glowing in it, a stub of flue
			_part(n, body, Vector3(1.8, 0.7, 1.8), Vector3(0, 0.35, 0), m.stone, is_ghost)
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.8
			sm.height = 1.6
			sm.is_hemisphere = true
			sm.radial_segments = 12
			sm.rings = 6
			dome.mesh = sm
			dome.material_override = m.stone if not is_ghost else _ok_m
			dome.position.y = 0.7
			n.add_child(dome)
			_part(n, body, Vector3(1.2, 0.7, 1.2), Vector3(0, 1.05, 0), null, is_ghost)
			# the mouth: a stone porch out from the dome, a dark hollow going in, the fire low at its far end
			_part(n, null, Vector3(0.9, 0.7, 0.24), Vector3(0, 0.35, 0.98), m.stone, is_ghost)
			for x in [-0.33, 0.33]:
				_part(n, null, Vector3(0.2, 0.52, 0.5), Vector3(x, 0.96, 0.85), m.stone, is_ghost)
			_part(n, null, Vector3(0.86, 0.16, 0.5), Vector3(0, 1.3, 0.85), m.stone, is_ghost)
			_part(n, null, Vector3(0.88, 0.04, 0.54), Vector3(0, 1.4, 0.85), m.darkstone, is_ghost)
			_part(n, null, Vector3(0.46, 0.5, 0.02), Vector3(0, 0.96, 0.61), m.cold, is_ghost)
			for x in [-0.225, 0.225]:
				_part(n, null, Vector3(0.02, 0.5, 0.46), Vector3(x, 0.96, 0.84), m.cold, is_ghost)
			_part(n, null, Vector3(0.46, 0.02, 0.46), Vector3(0, 1.2, 0.84), m.cold, is_ghost)
			_part(n, null, Vector3(0.46, 0.03, 0.46), Vector3(0, 0.715, 0.84), m.cold, is_ghost)
			_part(n, null, Vector3(0.36, 0.04, 0.16), Vector3(0, 0.74, 0.7), m.ember, is_ghost)
			_cyl(n, 0.14, 0.5, Vector3(0, 1.6, -0.2), m.stone, is_ghost)
			if not is_ghost:
				var ol := OmniLight3D.new()
				ol.light_color = Color(1.0, 0.55, 0.25)
				ol.light_energy = 0.9
				ol.omni_range = 6.0
				ol.position = Vector3(0, 0.9, 1.2)
				n.add_child(ol)
				var oe := WFire.make(0.3, true, false).with_light(ol)
				oe.position = Vector3(0, 0.74, 0.72)
				n.add_child(oe)
				n.set_meta("fire", [oe, ol])
		"cookpot":
			# A ring of stones about a bed of ash and crossed logs; over it a tripod of poles lashed at the head,
			# and the iron pot hung from it on a chain, round-bellied with a lip and a bail
			_part(n, body, Vector3(1.4, 0.3, 1.4), Vector3(0, 0.15, 0), null, false)
			_cyl(n, 0.58, 0.04, Vector3(0, 0.02, 0), m.cold, is_ghost)
			_stone_ring(n, 0.64, 9, 0.28, is_ghost)
			for li in 3:
				var a := li * TAU / 3.0 + 0.4
				_pole(n, Vector3(cos(a) * 0.45, 0.07, sin(a) * 0.45), Vector3(-cos(a) * 0.12, 0.14, -sin(a) * 0.12), 0.06, paint("plank_dk"), is_ghost)
			var apex := Vector3(0, 2.25, 0)
			for li in 3:
				var a := li * TAU / 3.0
				_pole(n, Vector3(cos(a) * 1.05, 0.0, sin(a) * 1.05), apex + Vector3(-cos(a), 0.4, -sin(a)) * 0.12, 0.04, paint("plank_dk"), is_ghost)
			_cyl(n, 0.07, 0.12, apex, paint("cloth"), is_ghost)
			_part(n, null, Vector3(0.025, 1.0, 0.025), Vector3(0, 1.72, 0), m.iron, is_ghost)
			var pot := _cyl(n, 0.34, 0.42, Vector3(0, 0.93, 0), m.iron, is_ghost)
			(pot.mesh as CylinderMesh).bottom_radius = 0.27
			(pot.mesh as CylinderMesh).radial_segments = 14
			var lip := _cyl(n, 0.37, 0.05, Vector3(0, 1.15, 0), m.iron, is_ghost)
			(lip.mesh as CylinderMesh).radial_segments = 14
			_cyl(n, 0.31, 0.02, Vector3(0, 1.12, 0), m.soil, is_ghost)
			for sx in [-1.0, 1.0]:
				_beam(n, Vector3(sx * 0.36, 1.15, 0), Vector3(0, 1.22, 0), 0.02, 0.02, m.iron, is_ghost)
			if not is_ghost:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.6, 0.3)
				l.light_energy = 1.6
				l.omni_range = 9.0
				l.position.y = 1.0
				n.add_child(l)
				var e := WFire.make(0.6, true, false).with_light(l)
				e.position.y = 0.28
				n.add_child(e)
				n.set_meta("fire", [e, l])
		"bedroll":
			_part(n, body, Vector3(0.9, 0.18, 2.0), Vector3(0, 0.09, 0), m.cloth, is_ghost)
			_part(n, null, Vector3(0.6, 0.2, 0.35), Vector3(0, 0.2, -0.75), m.cloth, is_ghost)
		"chest":
			_part(n, body, Vector3(1.2, 0.75, 0.75), Vector3(0, 0.38, 0), m.wood, is_ghost)
			_part(n, null, Vector3(1.25, 0.1, 0.8), Vector3(0, 0.78, 0), m.darkwood, is_ghost)
		"bench":
			_part(n, body, Vector3(2.0, 0.15, 1.0), Vector3(0, 0.95, 0), m.wood, is_ghost)
			for x in [-0.85, 0.85]:
				for z in [-0.4, 0.4]:
					_part(n, null, Vector3(0.12, 0.9, 0.12), Vector3(x, 0.45, z), m.darkwood, is_ghost)
			_part(n, null, Vector3(0.4, 0.25, 0.3), Vector3(0.5, 1.15, 0), m.iron, is_ghost)
		"window":
			_part(n, body, Vector3(GRID, 1.3, 0.3), Vector3(0, -0.35, 0), m.wood, is_ghost)
			_part(n, body, Vector3(GRID, 1.3, 0.3), Vector3(0, 2.35, 0), m.wood, is_ghost)
			_part(n, body, Vector3(0.7, 1.4, 0.3), Vector3(-1.15, 1.0, 0), m.wood, is_ghost)
			_part(n, body, Vector3(0.7, 1.4, 0.3), Vector3(1.15, 1.0, 0), m.wood, is_ghost)
			for x in [-1.3, 1.3]:
				_part(n, null, Vector3(0.18, 4.0, 0.36), Vector3(x, 1.0, 0), m.darkwood, is_ghost)
			_part(n, null, Vector3(1.6, 0.1, 0.4), Vector3(0, 0.32, 0), m.darkwood, is_ghost)
		"palisade":
			_part(n, body, Vector3(GRID, 3.6, 0.45), Vector3(0, 1.8, 0), null, is_ghost)
			for i in 7:
				var x := -1.29 + i * 0.43
				var h := 3.6 + (0.25 if i % 2 == 0 else 0.0)
				var post := _cyl(n, 0.2, h, Vector3(x, h * 0.5, 0), m.darkwood if i % 2 else m.wood, is_ghost)
				var tip := _cone(n, 0.2, 0.45, Vector3(x, h + 0.22, 0), m.wood, is_ghost)
				post.rotation.y = i
				tip.rotation.y = i
			_part(n, null, Vector3(GRID, 0.16, 0.12), Vector3(0, 2.6, 0.2), m.iron, is_ghost)
		"stairs":
			var ramp := _part(n, null, Vector3(1.4, 0.2, 4.2), Vector3(0, 1.5, 0), null, is_ghost)
			# The walking slope: its top end as before, at the landing; its foot run on under the ground, so
			# the slope comes up out of it with no lip to stop a walker (it used to end a hand above the ground,
			# its end face leaning out over the boots like a ledge, and only a jump got you on)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			var ang := atan2(3.0, 3.6)
			bs.size = Vector3(1.4, 0.2, 5.0)
			cs.shape = bs
			cs.position = Vector3(0, 1.45 - 0.3 * sin(ang), 0.3 * cos(ang))
			cs.rotation.x = ang
			if not is_ghost:
				body.add_child(cs)
			if ramp:
				ramp.rotation.x = atan2(3.0, 3.6)
				ramp.visible = is_ghost
			for i in 10:
				_part(n, null, Vector3(1.4, 0.3, 0.38), Vector3(0, 0.15 + i * 0.3, 1.62 - i * 0.36), m.wood, is_ghost)
			for x in [-0.72, 0.72]:
				var rail := _part(n, null, Vector3(0.1, 0.25, 4.6), Vector3(x, 1.6, 0), m.darkwood, is_ghost)
				if rail:
					rail.rotation.x = atan2(3.0, 3.6)
		"torch":
			# A stake of dark wood set in a cairn of stones, bound with iron, an iron cup at its head holding a
			# wrap of pitch-soaked cloth
			_part(n, body, Vector3(0.12, 1.7, 0.12), Vector3(0, 0.85, 0), null, false)
			var stake := _cyl(n, 0.055, 1.72, Vector3(0, 0.86, 0), paint("plank_dk"), is_ghost)
			(stake.mesh as CylinderMesh).bottom_radius = 0.075
			_stone_ring(n, 0.16, 5, 0.2, is_ghost)
			for y in [0.55, 1.35]:
				_cyl(n, 0.068, 0.04, Vector3(0, y, 0), m.iron, is_ghost)
			var cup := _cyl(n, 0.13, 0.14, Vector3(0, 1.67, 0), m.iron, is_ghost)
			(cup.mesh as CylinderMesh).bottom_radius = 0.07
			_cyl(n, 0.1, 0.16, Vector3(0, 1.79, 0), m.cold, is_ghost)
			if not is_ghost:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.62, 0.32)
				l.light_energy = 1.5
				l.omni_range = 9.0
				l.position.y = 2.1
				n.add_child(l)
				var e := WFire.make(0.55, true, false).with_light(l)
				e.position.y = 1.82
				n.add_child(e)
				n.set_meta("fire", [e, l])
		"planter":
			var box_c := StandardMaterial3D.new()
			box_c.albedo_color = Color(0.5, 0.33, 0.22)
			var planks: Material = kit_paint(box_c, 1.0)   # (a box of grained planks)
			_part(n, body, Vector3(2.0, 0.5, 1.2), Vector3(0, 0.25, 0), planks, is_ghost)
			for z in [-0.58, 0.58]:   # its rim
				_part(n, null, Vector3(2.1, 0.08, 0.1), Vector3(0, 0.52, z), m.darkwood, is_ghost)
			for x in [-0.98, 0.98]:
				_part(n, null, Vector3(0.1, 0.08, 1.26), Vector3(x, 0.52, 0), m.darkwood, is_ghost)
			_part(n, null, Vector3(1.8, 0.08, 1.0), Vector3(0, 0.5, 0), m.soil if m.has("soil") else m.darkwood, is_ghost)
			if not is_ghost:
				var crop := Node3D.new()
				crop.position.y = 0.52
				n.add_child(crop)
				n.set_meta("crop", crop)
		"coop":
			# A little hen-house on braced legs: a boarded box framed at its corners, a pitched board roof, a pop
			# hole with its slide and a ramp of cleats down to the ground, a barred window, a nest box with a
			# lid on the side, and a trough at the front
			var pl := paint("plank")
			var dk := paint("plank_dk")
			_part(n, body, Vector3(1.8, 1.0, 1.2), Vector3(0, 1.0, 0), null, false)
			for x in [-0.78, 0.78]:
				for z in [-0.48, 0.48]:
					_part(n, null, Vector3(0.12, 0.56, 0.12), Vector3(x, 0.28, z), dk, is_ghost)
				_beam(n, Vector3(x, 0.06, -0.48), Vector3(x, 0.5, 0.48), 0.05, 0.04, dk, is_ghost)
			_part(n, null, Vector3(1.84, 0.08, 1.24), Vector3(0, 0.56, 0), dk, is_ghost)
			_part(n, null, Vector3(1.7, 0.92, 1.1), Vector3(0, 1.05, 0), pl, is_ghost)
			for x in [-0.86, 0.86]:
				for z in [-0.56, 0.56]:
					_part(n, null, Vector3(0.1, 0.98, 0.1), Vector3(x, 1.06, z), dk, is_ghost)
			for z in [-0.57, 0.57]:
				_part(n, null, Vector3(1.78, 0.07, 0.05), Vector3(0, 1.49, z), dk, is_ghost)
				_part(n, null, Vector3(1.78, 0.07, 0.05), Vector3(0, 0.64, z), dk, is_ghost)
			_gable(n, 1.7, 0.5, 1.1, 1.51, pl, is_ghost)
			_pitch(n, 2.03, 0.95, 0.52, 1.44, paint("plank_old"), is_ghost)
			# the pop hole, its slide drawn up in two runners
			_part(n, null, Vector3(0.3, 0.34, 0.02), Vector3(0.45, 0.86, 0.556), m.cold, is_ghost)
			_part(n, null, Vector3(0.34, 0.3, 0.03), Vector3(0.45, 1.2, 0.57), dk, is_ghost)
			for x in [0.26, 0.64]:
				_part(n, null, Vector3(0.04, 0.78, 0.04), Vector3(x, 1.06, 0.58), dk, is_ghost)
			# the window, barred with iron
			_part(n, null, Vector3(0.46, 0.3, 0.02), Vector3(-0.38, 1.14, 0.556), m.cold, is_ghost)
			for y in [0.97, 1.31]:
				_part(n, null, Vector3(0.56, 0.05, 0.05), Vector3(-0.38, y, 0.575), dk, is_ghost)
			for x in [-0.63, -0.13]:
				_part(n, null, Vector3(0.05, 0.39, 0.05), Vector3(x, 1.14, 0.575), dk, is_ghost)
			for i in 4:
				_part(n, null, Vector3(0.02, 0.3, 0.02), Vector3(-0.53 + i * 0.1, 1.14, 0.566), m.iron, is_ghost)
			# the nest box on its bracket, its lid sloping off the wall, straw under it
			_part(n, null, Vector3(0.42, 0.38, 0.62), Vector3(1.1, 0.96, 0), pl, is_ghost)
			_part(n, null, Vector3(0.36, 0.05, 0.56), Vector3(1.1, 1.13, 0), m.thatch, is_ghost)
			var lid := _part(n, null, Vector3(0.52, 0.05, 0.7), Vector3(1.12, 1.2, 0), dk, is_ghost)
			if lid:
				lid.rotation.z = -0.32
			for z in [-0.22, 0.22]:
				_beam(n, Vector3(0.9, 0.6, z), Vector3(1.24, 0.78, z), 0.05, 0.05, dk, is_ghost)
			# the ramp, cleated, from the pop hole to the ground
			var top_ := Vector3(0.45, 0.6, 0.6)
			var foot := Vector3(0.45, 0.03, 1.42)
			_beam(n, top_, foot, 0.34, 0.04, dk, is_ghost)
			for i in 4:
				var q := top_.lerp(foot, 0.15 + i * 0.22)
				_part(n, null, Vector3(0.34, 0.03, 0.04), q + Vector3(0, 0.035, 0), pl, is_ghost)
			# the trough of boards, with ends
			_part(n, null, Vector3(0.9, 0.04, 0.26), Vector3(-0.42, 0.03, 1.02), dk, is_ghost)
			for z in [0.9, 1.14]:
				_part(n, null, Vector3(0.9, 0.16, 0.04), Vector3(-0.42, 0.1, z), pl, is_ghost)
			for x in [-0.86, 0.02]:
				_part(n, null, Vector3(0.04, 0.2, 0.32), Vector3(x, 0.1, 1.02), dk, is_ghost)
		"featherbed":
			# A low bedstead of boards, head and foot, a deep tick of feathers, a bolster and a folded wool blanket
			var dk := paint("plank_dk")
			_part(n, body, Vector3(1.0, 0.26, 2.0), Vector3(0, 0.13, 0), null, false)
			for x in [-0.55, 0.55]:
				_part(n, null, Vector3(0.08, 0.18, 2.12), Vector3(x, 0.1, 0), dk, is_ghost)
			_part(n, null, Vector3(1.18, 0.62, 0.08), Vector3(0, 0.31, -1.06), dk, is_ghost)
			_part(n, null, Vector3(1.0, 0.07, 0.1), Vector3(0, 0.63, -1.06), paint("plank"), is_ghost)
			_part(n, null, Vector3(1.18, 0.34, 0.08), Vector3(0, 0.17, 1.06), dk, is_ghost)
			_part(n, null, Vector3(1.0, 0.24, 2.0), Vector3(0, 0.17, 0), paint("cloth"), is_ghost)
			_part(n, null, Vector3(0.82, 0.16, 0.36), Vector3(0, 0.36, -0.76), paint("cloth"), is_ghost)
			_part(n, null, Vector3(1.06, 0.08, 1.15), Vector3(0, 0.32, 0.38), paint("canvas"), is_ghost)
			_part(n, null, Vector3(1.08, 0.12, 0.22), Vector3(0, 0.34, -0.2), paint("canvas"), is_ghost)
		"rack":
			# A drying frame: an A of poles at each end on flat stones, a ridge pole, two hanging bars with their
			# ties, stretchers low down
			var dk := paint("plank_dk")
			for x in [-0.9, 0.9]:
				_part(n, body, Vector3(0.12, 1.8, 0.12), Vector3(x, 0.9, 0), null, false)
				for z in [-0.38, 0.38]:
					_pole(n, Vector3(x, 0.0, z), Vector3(x, 1.9, 0.0), 0.05, dk, is_ghost)
					_part(n, null, Vector3(0.24, 0.08, 0.22), Vector3(x, 0.03, z), paint("stone"), is_ghost)
				_part(n, null, Vector3(0.14, 0.1, 0.14), Vector3(x, 1.86, 0), paint("cloth"), is_ghost)
			_pole(n, Vector3(-1.0, 1.86, 0), Vector3(1.0, 1.86, 0), 0.04, dk, is_ghost)
			for y in [1.1, 1.65]:
				_pole(n, Vector3(-0.96, y, 0), Vector3(0.96, y, 0), 0.03, paint("plank"), is_ghost)
				for i in 4:
					_part(n, null, Vector3(0.03, 0.07, 0.03), Vector3(-0.7 + i * 0.46, y - 0.05, 0), paint("cloth"), is_ghost)
			for z in [-0.3, 0.3]:
				_pole(n, Vector3(-0.92, 0.38, z), Vector3(0.92, 0.38, z), 0.03, dk, is_ghost)
			if not is_ghost:
				var crop := Node3D.new()
				n.add_child(crop)
				n.set_meta("crop", crop)
		"smokehouse":
			# A plank shed on a stone footing, framed at its corners, its doors swung open on iron straps to show the
			# meat on its hooks; a board roof, a stone chimney at the back with its cap, embers in a stone firebed,
			# a stack of split wood by the side
			var pl := paint("plank")
			var dk := paint("plank_dk")
			var st := paint("stone")
			_part(n, null, Vector3(2.1, 0.3, 1.7), Vector3(0, 0.15, 0), st, is_ghost)
			_part(n, null, Vector3(2.16, 0.06, 1.76), Vector3(0, 0.29, 0), st, is_ghost)
			for x in [-0.95, 0.95]:
				_part(n, body, Vector3(0.1, 2.0, 1.5), Vector3(x, 1.3, 0), pl, is_ghost)
			_part(n, null, Vector3(2.0, 2.0, 0.1), Vector3(0, 1.3, -0.72), pl, is_ghost)
			for x in [-0.99, 0.99]:
				for z in [-0.76, 0.76]:
					_part(n, null, Vector3(0.14, 2.06, 0.14), Vector3(x, 1.33, z), dk, is_ghost)
			_part(n, null, Vector3(2.12, 0.14, 0.14), Vector3(0, 2.3, 0.76), dk, is_ghost)
			_part(n, null, Vector3(2.12, 0.14, 0.14), Vector3(0, 2.3, -0.76), dk, is_ghost)
			_gable(n, 2.0, 0.55, 1.46, 2.37, pl, is_ghost)
			_pitch(n, 2.93, 1.05, 0.56, 1.9, paint("plank_old"), is_ghost)
			# the doors, open
			for sx in [-1.0, 1.0]:
				var hinge := Node3D.new()
				hinge.position = Vector3(sx * 0.92, 0, 0.8)
				hinge.rotation.y = sx * 1.9
				n.add_child(hinge)
				_part(hinge, null, Vector3(0.9, 1.86, 0.06), Vector3(-sx * 0.45, 1.27, 0), dk, is_ghost)
				for y in [0.6, 1.9]:
					_part(hinge, null, Vector3(0.6, 0.06, 0.02), Vector3(-sx * 0.3, y, 0.04), m.iron, is_ghost)
			# the chimney, up the back wall and past the eave
			_part(n, null, Vector3(0.44, 3.5, 0.42), Vector3(0.55, 1.75, -0.99), st, is_ghost)
			_part(n, null, Vector3(0.54, 0.08, 0.52), Vector3(0.55, 3.54, -0.99), st, is_ghost)
			_part(n, null, Vector3(0.3, 0.02, 0.3), Vector3(0.55, 3.585, -0.99), m.cold, is_ghost)
			# the firebed, banked low
			_part(n, null, Vector3(0.6, 0.14, 0.5), Vector3(-0.1, 0.39, -0.2), st, is_ghost)
			_part(n, null, Vector3(0.46, 0.02, 0.36), Vector3(-0.1, 0.465, -0.2), m.ember, is_ghost)
			# the hanging bar and its hooks
			_pole(n, Vector3(-0.92, 2.0, 0), Vector3(0.92, 2.0, 0), 0.035, dk, is_ghost)
			for i in 4:
				_part(n, null, Vector3(0.02, 0.1, 0.02), Vector3(-0.6 + i * 0.4, 1.94, 0), m.iron, is_ghost)
			# split wood by the wall
			for i in 5:
				var lx := 1.22 + (i % 3) * 0.17 if i < 3 else 1.3 + (i - 3) * 0.17
				var ly := 0.09 if i < 3 else 0.25
				_pole(n, Vector3(lx, ly, -0.45), Vector3(lx, ly, 0.35), 0.085, dk, is_ghost)
			if not is_ghost:
				var crop := Node3D.new()
				n.add_child(crop)
				n.set_meta("crop", crop)
				var sm := WFire._smoke(0.5)
				sm.position = Vector3(0.55, 3.75, -0.99)
				n.add_child(sm)
		"watch_fire":
			# a stone column, an iron bowl of burning oil at its head, an iron band about it
			_part(n, body, Vector3(1.4, 0.5, 1.4), Vector3(0, 0.25, 0), m.darkstone, is_ghost)
			_part(n, body, Vector3(0.9, 3.4, 0.9), Vector3(0, 2.2, 0), m.stone, is_ghost)
			for y in [1.2, 2.6]:
				_part(n, null, Vector3(0.96, 0.12, 0.96), Vector3(0, y, 0), m.iron, is_ghost)
			_cyl(n, 0.85, 0.35, Vector3(0, 4.05, 0), m.iron, is_ghost)
			if not is_ghost:
				_fire(n, Vector3(0, 4.3, 0), 3.5, 30.0)
		"well":
			# a round stone curb, two posts, a little roof and the windlass with its bucket
			_cyl(n, 0.85, 0.9, Vector3(0, 0.45, 0), m.stone, is_ghost)
			_cyl(n, 0.62, 0.06, Vector3(0, 0.88, 0), m.cold, is_ghost)
			_part(n, body, Vector3(1.7, 0.9, 1.7), Vector3(0, 0.45, 0), null, false)
			for x in [-0.8, 0.8]:
				_part(n, null, Vector3(0.12, 2.1, 0.12), Vector3(x, 1.05, 0), m.wood, is_ghost)
			_cyl(n, 0.07, 1.7, Vector3(0, 1.55, 0), m.darkwood, is_ghost).rotation.z = PI * 0.5
			for sgn in [-1.0, 1.0]:
				var rf := _part(n, null, Vector3(1.2, 0.06, 2.0), Vector3(0.45 * sgn, 2.25, 0), m.thatch, is_ghost)
				if rf:
					rf.rotation.z = -0.6 * sgn
			_part(n, null, Vector3(0.01, 0.5, 0.01), Vector3(0, 1.3, 0), m.cloth, is_ghost)
			_cyl(n, 0.13, 0.22, Vector3(0, 1.0, 0), m.wood, is_ghost)
		"ledger_board":
			# a board on two legs, sheets pinned to it
			for x in [-0.55, 0.55]:
				_part(n, body, Vector3(0.1, 1.7, 0.1), Vector3(x, 0.85, 0), m.darkwood, is_ghost)
			# the board is solid too: up close the look falls on it, not on the thin legs, and the prompt must show
			_part(n, body, Vector3(1.3, 0.9, 0.06), Vector3(0, 1.35, 0), m.wood, is_ghost)
			var paper := StandardMaterial3D.new()
			paper.albedo_color = Color(0.86, 0.82, 0.7)
			for q in [[-0.33, 1.45, 0.05], [0.05, 1.38, -0.06], [0.38, 1.5, 0.08], [-0.1, 1.1, 0.03]]:
				var sh := _part(n, null, Vector3(0.28, 0.36, 0.01), Vector3(q[0], q[1], 0.04), paper, is_ghost)
				if sh:
					sh.rotation.z = q[2]
		"chart_table":
			# a broad table on four legs, the fellowship's chart spread on it (WChart draws the sheet), an ink pot
			# and a ruler laid at its edge
			_part(n, null, Vector3(2.2, 0.08, 1.5), Vector3(0, 0.9, 0), m.wood, is_ghost)
			_part(n, body, Vector3(2.2, 0.94, 1.5), Vector3(0, 0.47, 0), null, false)
			for x in [-0.98, 0.98]:
				for z in [-0.62, 0.62]:
					_part(n, null, Vector3(0.1, 0.86, 0.1), Vector3(x, 0.43, z), m.darkwood, is_ghost)
			_part(n, null, Vector3(2.0, 0.06, 0.06), Vector3(0, 0.3, 0), m.darkwood, is_ghost)
			if is_ghost:
				_part(n, null, Vector3(1.3, 0.01, 1.3), Vector3(0, 0.95, 0), null, true)
			else:
				var sheet := MeshInstance3D.new()
				var pm := PlaneMesh.new()
				pm.size = Vector2(1.3, 1.3)
				sheet.mesh = pm
				sheet.material_override = w.chart.sheet_material()
				sheet.position = Vector3(-0.2, 0.945, 0)
				n.add_child(sheet)
				_cyl(n, 0.05, 0.09, Vector3(0.75, 0.985, -0.4), m.iron, false)
				_part(n, null, Vector3(0.05, 0.015, 1.1), Vector3(0.68, 0.948, 0.1), m.darkwood, false)
		"cat_basket":
			# a low round basket lined with cloth
			_cyl(n, 0.55, 0.28, Vector3(0, 0.14, 0), m.thatch, is_ghost)
			_cyl(n, 0.48, 0.05, Vector3(0, 0.24, 0), m.cloth, is_ghost)
			_part(n, body, Vector3(1.1, 0.3, 1.1), Vector3(0, 0.15, 0), null, false)
		"cat_wheel":
			# A great slatted drum on its axle between two timber A-frames, spoked on one side and open on
			# the other for the cat to step in; the drum turns as the cat runs (WCat._wheel turns "wheel")
			_part(n, body, Vector3(2.3, 0.12, 0.5), Vector3(0, 0.06, -1.1), m.darkwood, is_ghost)
			_part(n, body, Vector3(2.3, 0.12, 0.5), Vector3(0, 0.06, 1.1), m.darkwood, is_ghost)
			for x in [-0.95, 0.95]:
				for z in [-1.0, 1.0]:
					var leg := _part(n, body if z < 0.0 else null, Vector3(0.14, 1.98, 0.14), Vector3(x, 0.84, z * 0.5), m.wood, is_ghost)
					if leg:
						leg.rotation.x = -z * 0.54
				_part(n, null, Vector3(0.2, 0.22, 0.22), Vector3(x, WHEEL_AXLE, 0), m.darkwood, is_ghost)
			_part(n, null, Vector3(1.9, 0.09, 0.09), Vector3(0, WHEEL_AXLE, 0), m.iron, is_ghost)
			var drum := Node3D.new()
			drum.position = Vector3(0, WHEEL_AXLE, 0)
			n.add_child(drum)
			n.set_meta("wheel", drum)
			var slats := 20
			for i in slats:
				var a := TAU * i / slats
				var at := Vector3(0, -cos(a), -sin(a)) * WHEEL_R   # (round with its turn: each slat lies along the rim)
				var arc := TAU * WHEEL_R / slats
				# the slats the cat runs on, and the two rims that hold them
				var sl := _part(drum, null, Vector3(1.5, 0.05, arc * 0.62), at, m.wood, is_ghost)
				if sl:
					sl.rotation.x = a
				for x in [-0.74, 0.74]:
					var rim := _part(drum, null, Vector3(0.07, 0.1, arc * 1.04), at * 1.02 + Vector3(x, 0, 0), m.darkwood, is_ghost)
					if rim:
						rim.rotation.x = a
			for i in 3:
				var a := PI * i / 3.0
				var sp := _part(drum, null, Vector3(0.06, WHEEL_R * 2.0, 0.07), Vector3(0.74, 0, 0), m.iron, is_ghost)
				if sp:
					sp.rotation.x = a
			_cyl(drum, 0.16, 0.12, Vector3(0.74, 0, 0), m.iron, is_ghost).rotation.z = PI / 2.0
		"sentry":
			_sentry_model(n, body, m, is_ghost)
		"long_table":
			# a long board on trestles, a bench either side; plates show when a meal is laid
			_part(n, body, Vector3(3.4, 0.1, 1.0), Vector3(0, 0.82, 0), m.wood, is_ghost)
			for x in [-1.4, 1.4]:
				_part(n, null, Vector3(0.12, 0.78, 0.8), Vector3(x, 0.39, 0), m.darkwood, is_ghost)
			for z in [-0.85, 0.85]:
				_part(n, null, Vector3(3.2, 0.08, 0.35), Vector3(0, 0.45, z), m.wood, is_ghost)
				for x in [-1.3, 1.3]:
					_part(n, null, Vector3(0.08, 0.42, 0.3), Vector3(x, 0.21, z), m.darkwood, is_ghost)
			if not is_ghost:
				var laid := Node3D.new()
				laid.visible = false
				n.add_child(laid)
				n.set_meta("crop", laid)
				for i in 6:
					_cyl(laid, 0.16, 0.03, Vector3(-1.2 + (i % 3) * 1.2, 0.885, -0.25 if i < 3 else 0.25), m.stone, false)
				_cyl(laid, 0.28, 0.22, Vector3(0, 0.98, 0), m.iron, false)
		"oil_trench":
			# a stone-lined ditch a square long; a dark sheen of oil when it is full
			for z in [-0.42, 0.42]:
				_part(n, body if z < 0.0 else null, Vector3(GRID, 0.12, 0.18), Vector3(0, 0.06, z), m.stone, is_ghost)
			_part(n, null, Vector3(GRID, 0.04, 0.7), Vector3(0, 0.01, 0), m.darkstone, is_ghost)
			if not is_ghost:
				var oil := Node3D.new()
				n.add_child(oil)
				n.set_meta("crop", oil)
				var om := StandardMaterial3D.new()
				om.albedo_color = Color(0.06, 0.05, 0.04)
				om.metallic = 0.6
				om.roughness = 0.08
				_part(oil, null, Vector3(GRID - 0.1, 0.02, 0.62), Vector3(0, 0.05, 0), om, false)
		"tripwire":
			# two stakes a square apart, a wire between them, a flare tube on one
			for x in [-GRID * 0.5, GRID * 0.5]:
				_part(n, body if x < 0.0 else null, Vector3(0.08, 0.6, 0.08), Vector3(x, 0.3, 0), m.wood, is_ghost)
			_part(n, null, Vector3(GRID, 0.015, 0.015), Vector3(0, 0.25, 0), m.iron, is_ghost)
			_part(n, null, Vector3(0.09, 0.32, 0.09), Vector3(-GRID * 0.5, 0.72, 0), m.rust, is_ghost)
		"portal":
			# A waystone gate: a round stepped dais of dark stone ringed with gold glyphs; two standing stones
			# leaning in a little, cut with runes that glow faintly gold; an arch of wedge stones over them, a
			# keystone with a crystal; three shards of stone hanging still in the air about the arch
			for x in [-1.1, 1.1]:
				_part(n, body, Vector3(0.6, 3.6, 0.6), Vector3(x, 1.8, 0), null, false)
			_part(n, body, Vector3(3.0, 0.6, 0.7), Vector3(0, 3.9, 0), null, false)
			var st := paint("stone")
			var dais := _cyl(n, 1.75, 0.16, Vector3(0, 0.08, 0), m.darkstone, is_ghost)
			(dais.mesh as CylinderMesh).radial_segments = 20
			var step := _cyl(n, 1.35, 0.14, Vector3(0, 0.23, 0), st, is_ghost)
			(step.mesh as CylinderMesh).radial_segments = 20
			for i in 16:
				var a := i * TAU / 16.0
				var g := _part(n, null, Vector3(0.16, 0.02, 0.08), Vector3(cos(a) * 1.55, 0.165, sin(a) * 1.55), paint("gold"), is_ghost)
				if g:
					g.rotation.y = -a
			for sx in [-1.0, 1.0]:
				var pil := _part(n, null, Vector3(0.58, 3.3, 0.6), Vector3(sx * 1.12, 1.95, 0), st, is_ghost)
				if pil:
					pil.rotation.z = sx * 0.035
				_part(n, null, Vector3(0.76, 0.24, 0.78), Vector3(sx * 1.12, 0.42, 0), m.darkstone, is_ghost)
				_part(n, null, Vector3(0.72, 0.16, 0.74), Vector3(sx * 1.14, 3.58, 0), m.darkstone, is_ghost)
				for r in 4:
					_part(n, null, Vector3(0.14 if r % 2 else 0.22, 0.18, 0.02), Vector3(sx * (1.12 - 0.02 * r), 1.0 + r * 0.55, 0.305), paint("rune"), is_ghost)
			# the arch, of wedge stones round the opening, the keystone proud of them
			for i in 7:
				var a := PI * (i + 0.5) / 7.0
				var v := _part(n, null, Vector3(0.52, 0.42 if i != 3 else 0.6, 0.66 if i != 3 else 0.74), Vector3(cos(a) * 1.12, 3.65 + sin(a) * 1.12, 0), st, is_ghost)
				if v:
					v.rotation.z = a - PI * 0.5
			var gem := MeshInstance3D.new()
			var gm := SphereMesh.new()
			gm.radius = 0.16
			gm.height = 0.42
			gm.radial_segments = 4
			gm.rings = 2
			gem.mesh = gm
			gem.material_override = _ok_m if is_ghost else paint("rune")
			gem.position = Vector3(0, 4.77, 0.42)
			n.add_child(gem)
			for q in [[-1.9, 4.2, 0.2, 0.7], [1.85, 4.5, -0.15, -0.5], [0.0, 5.45, 0.1, 1.1]]:
				var sh := _part(n, null, Vector3(0.2, 0.34, 0.18), Vector3(q[0], q[1], q[2]), st, is_ghost)
				if sh:
					sh.rotation = Vector3(0.4, q[3], 0.6)
			if not is_ghost:
				var veil := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(1.6, 3.3)
				veil.mesh = qm
				var vm := StandardMaterial3D.new()
				vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				vm.cull_mode = BaseMaterial3D.CULL_DISABLED
				vm.albedo_color = Color(0.55, 0.75, 1.0, 0.0)
				veil.material_override = vm
				veil.position.y = 1.95
				n.add_child(veil)
				n.set_meta("veil", vm)
				var lab := Label3D.new()
				lab.font = load("res://assets/fonts/Marcellus-Regular.ttf")
				lab.font_size = 40
				lab.pixel_size = 0.006
				lab.position = Vector3(0, 5.0, 0)
				lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				lab.modulate = Color(0.85, 0.9, 1.0)
				lab.outline_size = 6
				lab.visibility_range_end = 24.0
				n.add_child(lab)
				n.set_meta("label", lab)
				var l := OmniLight3D.new()
				l.light_color = Color(0.6, 0.75, 1.0)
				l.light_energy = 0.0
				l.omni_range = 7.0
				l.position.y = 2.0
				n.add_child(l)
				n.set_meta("light", l)
		"lamp":
			# An iron post on a stone foot, an arm braced out from its head, and a lantern hung from the arm: a cap,
			# a frame of four bars about the glowing glass, and a base
			var ir: Material = m.iron
			_part(n, body, Vector3(0.2, 3.0, 0.2), Vector3(0, 1.5, 0), null, false)
			_part(n, null, Vector3(0.5, 0.22, 0.5), Vector3(0, 0.11, 0), paint("stone"), is_ghost)
			_cyl(n, 0.055, 3.0, Vector3(0, 1.6, 0), ir, is_ghost)
			for y in [0.3, 3.08]:
				_cyl(n, 0.09, 0.07, Vector3(0, y, 0), ir, is_ghost)
			_part(n, null, Vector3(0.66, 0.05, 0.05), Vector3(0.3, 3.0, 0), ir, is_ghost)
			_beam(n, Vector3(0.0, 2.65, 0), Vector3(0.45, 2.99, 0), 0.03, 0.03, ir, is_ghost)
			_part(n, null, Vector3(0.02, 0.12, 0.02), Vector3(0.52, 2.92, 0), ir, is_ghost)
			_cone(n, 0.17, 0.14, Vector3(0.52, 2.82, 0), ir, is_ghost)
			_part(n, null, Vector3(0.2, 0.28, 0.2), Vector3(0.52, 2.6, 0), m.ember, is_ghost)
			for c in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
				_part(n, null, Vector3(0.025, 0.32, 0.025), Vector3(0.52 + c.x * 0.11, 2.6, c.y * 0.11), ir, is_ghost)
			_part(n, null, Vector3(0.27, 0.04, 0.27), Vector3(0.52, 2.44, 0), ir, is_ghost)
			if not is_ghost:
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.75, 0.45)
				l.light_energy = 2.0
				l.omni_range = 16.0
				l.position = Vector3(0.52, 2.6, 0)
				n.add_child(l)
		"trophy_hall":
			# A boarded back wall between two posts on a stone plinth, under a pent roof of boards on brackets, a
			# name board along its head and five shield plaques; the hung trophies glow on them
			var pl := paint("plank")
			var dk := paint("plank_dk")
			_part(n, body, Vector3(4.2, 3.0, 0.4), Vector3(0, 1.5, -0.6), null, false)
			_part(n, null, Vector3(4.4, 0.3, 1.2), Vector3(0, 0.15, -0.2), paint("stone"), is_ghost)
			_part(n, null, Vector3(4.0, 2.8, 0.25), Vector3(0, 1.6, -0.62), pl, is_ghost)
			for x in [-2.05, 2.05]:
				_part(n, null, Vector3(0.24, 3.0, 0.3), Vector3(x, 1.65, -0.6), dk, is_ghost)
				_beam(n, Vector3(x, 2.5, -0.45), Vector3(x, 3.0, 0.3), 0.1, 0.1, dk, is_ghost)
			_part(n, null, Vector3(4.3, 0.14, 0.32), Vector3(0, 3.05, -0.6), dk, is_ghost)
			var roof := _part(n, null, Vector3(4.7, 0.1, 1.5), Vector3(0, 3.18, -0.12), paint("plank_old"), is_ghost)
			if roof:
				roof.rotation.x = 0.22
			_part(n, null, Vector3(3.7, 0.3, 0.06), Vector3(0, 2.62, -0.47), dk, is_ghost)
			if not is_ghost:
				var marks: Array = []
				for i in 5:
					var x := -1.6 + i * 0.8
					_part(n, null, Vector3(0.6, 0.55, 0.08), Vector3(x, 1.88, -0.45), dk, false)
					var tip := _part(n, null, Vector3(0.42, 0.42, 0.08), Vector3(x, 1.6, -0.45), dk, false)
					tip.rotation.z = PI * 0.25
					_part(n, null, Vector3(0.5, 0.45, 0.02), Vector3(x, 1.88, -0.4), pl, false)
					var gem := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = 0.16
					sm.height = 0.32
					gem.mesh = sm
					gem.position = Vector3(x, 1.8, -0.28)
					gem.visible = false
					n.add_child(gem)
					marks.append(gem)
				n.set_meta("marks", marks)
				var hl := OmniLight3D.new()
				hl.light_color = Color(0.95, 0.75, 0.45)
				hl.light_energy = 0.0
				hl.omni_range = 5.0
				hl.position = Vector3(0, 2.4, 0.4)
				n.add_child(hl)
				n.set_meta("light", hl)
		"keepsake_shelf":
			# A tall open shelf of four boards against a back, for the named finds (WAfter dresses it with what is laid)
			_part(n, body, Vector3(2.4, 2.5, 0.5), Vector3(0, 1.25, 0), null, is_ghost)
			if not is_ghost:
				_part(n, null, Vector3(2.4, 2.5, 0.06), Vector3(0, 1.25, -0.24), m.darkwood, false)
				for x in [-1.17, 1.17]:
					_part(n, null, Vector3(0.08, 2.5, 0.5), Vector3(x, 1.25, 0), m.wood, false)
				for i in 4:
					_part(n, null, Vector3(2.3, 0.06, 0.46), Vector3(0, 0.4 + i * 0.55, 0), m.darkwood, false)
				var holder := Node3D.new()
				holder.position = Vector3(0, 0, 0.05)
				n.add_child(holder)
				n.set_meta("holder", holder)
				n.set_meta("kept_n", -1)
		"furnace":
			# A squat stone furnace: a wide footing, the shaft narrowing up to an iron-rimmed mouth, a short
			# chimney, coals glowing in the hearth at its foot and a leather bellows beside it
			_part(n, body, Vector3(1.9, 0.4, 1.9), Vector3(0, 0.2, 0), m.stone, is_ghost)
			_part(n, body, Vector3(1.5, 1.2, 1.5), Vector3(0, 1.0, 0), m.stone, is_ghost)
			_part(n, null, Vector3(1.1, 0.7, 1.1), Vector3(0, 1.95, 0), m.stone, is_ghost)
			_part(n, null, Vector3(0.5, 0.9, 0.5), Vector3(0, 2.75, 0), m.stone, is_ghost)
			_part(n, null, Vector3(0.6, 0.1, 0.6), Vector3(0, 3.25, 0), m.iron, is_ghost)
			_part(n, null, Vector3(0.7, 0.08, 0.1), Vector3(0, 1.22, 0.76), m.iron, is_ghost)
			_part(n, null, Vector3(0.56, 0.4, 0.06), Vector3(0, 0.95, 0.74), m.ember, is_ghost)
			_part(n, null, Vector3(0.5, 0.3, 0.7), Vector3(1.1, 0.55, 0.3), m.darkwood, is_ghost).rotation.z = 0.25
			_part(n, null, Vector3(0.06, 0.06, 0.5), Vector3(1.1, 0.75, 0.85), m.wood, is_ghost)
			if not is_ghost:
				var gl := OmniLight3D.new()
				gl.light_color = Color(1.0, 0.55, 0.25)
				gl.light_energy = 0.35
				gl.omni_range = 5.0
				gl.position = Vector3(0, 0.9, 1.2)
				n.add_child(gl)
				n.set_meta("glow", gl)
		"brazier":
			# Coals in an iron basket on a stone plinth: no wood wanted, and a ward like a torch's
			_part(n, body, Vector3(0.9, 1.0, 0.9), Vector3(0, 0.5, 0), m.stone, is_ghost)
			if not is_ghost:
				_kit(n, "is-grave/fire-basket", Vector3.ONE * 2.6, Vector3(0, 1.0, 0), 0.0)
				_fire(n, Vector3(0, 1.3, 0), 1.8, 12.0)
		"lamppost":
			_part(n, body, Vector3(0.3, 3.0, 0.3), Vector3(0, 1.5, 0), null, is_ghost)
			if is_ghost:
				_part(n, null, Vector3(0.2, 3.0, 0.2), Vector3(0, 1.5, 0), m.iron, true)
			else:
				_kit(n, "is-grave/lightpost-single", Vector3.ONE * 2.4, Vector3.ZERO, 0.0)
				var l := OmniLight3D.new()
				l.light_color = Color(1.0, 0.78, 0.5)
				l.light_energy = 2.2
				l.omni_range = 18.0
				l.position = Vector3(0, 2.7, 0.55)
				n.add_child(l)
		"barricade", "dome_barricade":
			# Kenney's fortified fence: three paces of stakes bound in iron, on a floor's edge (dome steel: the
			# same, clad in curved grey plate)
			_part(n, body, Vector3(GRID, 3.0, 0.45), Vector3(0, 1.5, 0), null, is_ghost)
			if is_ghost:
				_part(n, null, Vector3(GRID, 3.0, 0.3), Vector3(0, 1.5, 0), m.wood, true)
			else:
				_kit(n, "sv-fence-fortified", Vector3(GRID / 0.5, 5.8, 6.0), Vector3.ZERO, 0.0, 4 if k == "dome_barricade" else 0)
				_part(n, null, Vector3(GRID, 1.0, 0.4), Vector3(0, -0.5, 0), m.darkwood if k == "barricade" else _bound(4), false)
				if k == "dome_barricade":
					for y in [0.7, 1.9]:
						_part(n, null, Vector3(GRID * 0.96, 0.9, 0.12), Vector3(0, y, 0.24), _bound(4), false)
		"lens_lamp":
			# A lamp-post of dome steel with a Quietglass lens for a head: stored light, cold and white
			_part(n, body, Vector3(0.3, 3.0, 0.3), Vector3(0, 1.5, 0), null, is_ghost)
			if is_ghost:
				_part(n, null, Vector3(0.2, 3.0, 0.2), Vector3(0, 1.5, 0), m.iron, true)
			else:
				_kit(n, "is-grave/lightpost-single", Vector3.ONE * 2.4, Vector3.ZERO, 0.0, 4)
				var lens := StandardMaterial3D.new()
				lens.albedo_color = Color(0.8, 0.9, 1.0, 0.55)
				lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				lens.emission_enabled = true
				lens.emission = Color(0.75, 0.88, 1.0)
				lens.emission_energy_multiplier = 1.6
				_part(n, null, Vector3(0.34, 0.34, 0.34), Vector3(0, 2.75, 0.55), lens, false)
				var l := OmniLight3D.new()
				l.light_color = Color(0.82, 0.9, 1.0)
				l.light_energy = 2.4
				l.omni_range = 22.0
				l.position = Vector3(0, 2.7, 0.55)
				n.add_child(l)
		"far_hearth":
			# A Frostmark long-fire: a long stone kerb bound in ice iron, banked coals along it that never go out
			_part(n, body, Vector3(3.0, 0.5, 1.2), Vector3(0, 0.25, 0), null if not is_ghost else m.stone, is_ghost)
			if not is_ghost:
				_part(n, null, Vector3(3.0, 0.45, 1.2), Vector3(0, 0.22, 0), m.stone, false)
				for sx in [-1, 1]:
					_part(n, null, Vector3(3.04, 0.1, 0.12), Vector3(0, 0.42, sx * 0.56), _bound(5), false)
				var coal := StandardMaterial3D.new()
				coal.albedo_color = Color(0.2, 0.08, 0.04)
				coal.emission_enabled = true
				coal.emission = Color(1.0, 0.4, 0.12)
				coal.emission_energy_multiplier = 1.2
				_part(n, null, Vector3(2.6, 0.08, 0.8), Vector3(0, 0.47, 0), coal, false)
				for i in 2:
					_fire(n, Vector3(-0.7 + i * 1.4, 0.55, 0), 1.6, 12.0)
		"shrine":
			_part(n, body, Vector3(2.2, 1.2, 1.4), Vector3(0, 0.6, 0), null, is_ghost)
			if is_ghost:
				_part(n, null, Vector3(2.2, 1.0, 1.4), Vector3(0, 0.5, 0), m.stone, true)
				_part(n, null, Vector3(0.6, 2.6, 0.6), Vector3(0, 1.3, -0.9), m.stone, true)
			else:
				var sh := MeshInstance3D.new()
				sh.mesh = shrine_mesh()
				n.add_child(sh)
				var l := OmniLight3D.new()
				l.light_color = Color(0.95, 0.7, 0.4)
				l.light_energy = 1.2
				l.omni_range = 6.0
				l.position.y = 1.6
				n.add_child(l)
	return n


static var _shrine: ArrayMesh


## The shrine, drawn once: a stone altar on a step, its slab's edges worn round, Speeb's pawprint cut in its face and
## gilded (art bible: the glyphs are white or gold, and never worn off), candles burnt down on it; behind it an
## obelisk tapering to a point, the pawprint on it too.
static func shrine_mesh() -> ArrayMesh:
	if _shrine != null:
		return _shrine
	var b := WProps.Builder.new()
	var stone := WProps.mat("stone", Color(0.92, 0.9, 0.86))
	var worn := WProps.mat("stone", Color(0.78, 0.76, 0.72))
	var gold := WProps.plain(Color(0.92, 0.74, 0.34), 0.35, 0.6)
	var wax := WProps.plain(Color(0.9, 0.86, 0.74), 0.7)
	b.box(worn, Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0.05)), Vector3(2.3, 0.16, 1.45), 0.03)
	b.box(stone, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0.05)), Vector3(1.9, 0.7, 1.1), 0.04)
	b.box(stone, Transform3D(Basis.IDENTITY, Vector3(0, 0.93, 0.05)), Vector3(2.15, 0.16, 1.32), 0.06)
	_pawprint(b, gold, Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0.605)), 0.5)
	for c in [Vector3(-0.75, 1.01, 0.35), Vector3(-0.55, 1.01, 0.5), Vector3(0.7, 1.01, 0.4)]:
		b.lathe(wax, Transform3D(Basis.IDENTITY, c), [Vector2(0.06, 0.0), Vector2(0.05, 0.02), Vector2(0.035, 0.03), Vector2(0.035, 0.12), Vector2(0.03, 0.13), Vector2(0.0, 0.135)], 10, 1.0, 0.5, true)
	# the obelisk: a base block, a tapering shaft of four faces, a pyramid at its top
	var oz := -1.0
	b.box(worn, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, oz)), Vector3(0.9, 0.3, 0.9), 0.03)
	var lo := 0.32
	var hi := 0.21
	var y0 := 0.3
	var y1 := 2.3
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in 4:
		var c0: Vector2 = corners[k]
		var c1: Vector2 = corners[(k + 1) % 4]
		var p := [Vector3(c0.x * lo, y0, oz + c0.y * lo), Vector3(c1.x * lo, y0, oz + c1.y * lo), Vector3(c1.x * hi, y1, oz + c1.y * hi), Vector3(c0.x * hi, y1, oz + c0.y * hi)]
		var out := Vector3((c0.x + c1.x) * 0.5, 0.05, (c0.y + c1.y) * 0.5)
		var uv := [Vector2(0, 0), Vector2(lo * 2.0, 0), Vector2(lo + hi, -(y1 - y0)), Vector2(lo - hi, -(y1 - y0))]
		b.quad(stone, p, uv, out)
		b.ftri(stone, Vector3(c0.x * hi, y1, oz + c0.y * hi), Vector3(c1.x * hi, y1, oz + c1.y * hi), Vector3(0, y1 + 0.3, oz), Vector3(out.x, 0.6, out.z))
	_pawprint(b, gold, Transform3D(Basis(Vector3.RIGHT, -atan2(lo - hi, y1 - y0)), Vector3(0, 1.75, oz + 0.258)), 0.28)
	_shrine = b.commit()
	return _shrine


## Speeb's pawprint, gilded, standing a hair proud of a face (xf: its middle, the face's outward normal along +z), s
## across.
static func _pawprint(b: WProps.Builder, m: Material, xf: Transform3D, s: float) -> void:
	var face := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)   # the lathe's y becomes the face's normal
	b.lathe(m, face.translated_local(Vector3(0, 0, s * 0.12)).scaled_local(Vector3(1.0, 1.0, 0.85)), [Vector2(s * 0.3, 0.0), Vector2(s * 0.3, 0.006), Vector2(0.0, 0.008)], 14)
	for k in 4:
		var a := lerpf(-0.95, 0.95, float(k) / 3.0)
		var at := Vector3(sin(a) * s * 0.42, 0, -cos(a) * s * 0.36 - s * 0.05)
		b.lathe(m, face.translated_local(at), [Vector2(s * 0.11, 0.0), Vector2(s * 0.11, 0.006), Vector2(0.0, 0.008)], 10)


## A kit model set into a piece: scaled, turned and placed. From iron up (tier 2 and over), the
## material it is built up in binds it all over.
## A piece in a way of building (WBuildStyles): one shared mesh for its look, kind and step, and its boxes.
func _styled(n: Node3D, body: StaticBody3D, k: String, tier: int, is_ghost: bool, footing: bool, sty: String) -> void:
	var m: Dictionary = w._m
	var step_m: Material = null
	if tier > 0:
		step_m = [m.darkwood, m.stone, m.iron][tier] if tier < 3 else _bound(tier)
	var holder: Node3D = n
	if k == "door":
		# hung at its hinge, as the camp's door is, sized to the doorway's opening
		var hinge := Node3D.new()
		hinge.position = Vector3(-0.59, 0, 0)
		n.add_child(hinge)
		n.set_meta("hinge", hinge)
		body.reparent(hinge, false)
		holder = hinge
		if not is_ghost:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.18, 2.23, 0.12)
			cs.shape = bs
			cs.position = Vector3(0.59, 1.115, 0)
			body.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = WBuildStyles.mesh(w, sty, k, tier, footing, step_m)
	if is_ghost:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	if is_ghost:
		return
	for b in WBuildStyles.boxes(k, footing):
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = b[0]
		cs.shape = bs
		cs.position = b[1]
		cs.rotation.x = b[2]
		body.add_child(cs)
	if k in ["floor", "slope", "roof"]:
		body.set_meta("floor", true)


## A fitting that is a light: a warm omni light where its flame is.
func _glow(n: Node3D, at: Vector3, energy: float, reach: float, col := Color(1.0, 0.72, 0.42)) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	n.add_child(l)


## A kit model for a fitting, set on the ground at the node's origin, scaled so its height is h, with a box to bump
## into. Returns its bounds as set.
func _fit_kit(n: Node3D, body: StaticBody3D, model: String, h: float, is_ghost: bool, box := true, paint := 0) -> AABB:
	var inst := _kit(n, model, Vector3.ONE, Vector3.ZERO, 0.0)
	var ab := _local_aabb(inst)
	var sc := h / maxf(ab.size.y, 0.01)
	inst.scale = Vector3.ONE * sc
	inst.position = Vector3(-ab.get_center().x * sc, -ab.position.y * sc, -ab.get_center().z * sc)
	_paint_kit(inst, sc, paint)   # (painted again at the size it now stands)
	var sab := AABB(Vector3(-ab.size.x * sc * 0.5, 0, -ab.size.z * sc * 0.5), ab.size * sc)
	if box and not is_ghost:
		_part(n, body, Vector3(maxf(sab.size.x, 0.3), maxf(sab.size.y, 0.2), maxf(sab.size.z, 0.3)), Vector3(0, sab.size.y * 0.5, 0), null, false)
	return sab


## The fittings: what makes a house look lived in. Some carry a kit model, some are drawn here.
func _fitting(n: Node3D, body: StaticBody3D, k: String, is_ghost: bool) -> void:
	var m: Dictionary = w._m
	match k:
		"candles":
			var ab := _fit_kit(n, body, "is-grave/candle-multiple", 0.9, is_ghost, true, -1)
			if not is_ghost:
				_glow(n, Vector3(0, ab.size.y * 0.95, 0), 0.9, 6.0)
		"lantern":
			# a post with an arm, the lantern hung from it
			_part(n, body, Vector3(0.14, 2.6, 0.14), Vector3(0, 1.3, 0), m.darkwood, is_ghost)
			_part(n, null, Vector3(0.08, 0.08, 0.8), Vector3(0, 2.5, 0.36), m.iron, is_ghost)
			var lt := _kit(n, "is-town/lantern", Vector3.ONE, Vector3.ZERO, 0.0)
			var ab := _local_aabb(lt)
			var sc := 0.55 / maxf(ab.size.y, 0.01)
			lt.scale = Vector3.ONE * sc
			lt.position = Vector3(-ab.get_center().x * sc, 2.46 - ab.end.y * sc, 0.7 - ab.get_center().z * sc)
			if not is_ghost:
				_glow(n, Vector3(0, 2.2, 0.7), 1.5, 11.0)
		"chimney":
			# a stone stack a hand over three metres, its cap of slab, the smoke from its top
			var st: Material = m.stone
			_part(n, body, Vector3(1.0, 3.2, 1.0), Vector3(0, 1.6, 0), st, is_ghost)
			_part(n, null, Vector3(1.2, 0.16, 1.2), Vector3(0, 3.28, 0), m.darkstone, is_ghost)
			_part(n, null, Vector3(0.6, 0.06, 0.6), Vector3(0, 3.37, 0), m.cold, is_ghost)
			for i in 4:
				_part(n, null, Vector3(1.04, 0.05, 1.04), Vector3(0, 0.7 + i * 0.7, 0), m.darkstone, is_ghost)
			if not is_ghost:
				var sm := WFire._smoke(0.9)
				sm.position = Vector3(0, 3.4, 0)
				sm.emitting = false
				n.add_child(sm)
				n.set_meta("smoke", sm)
		"bell":
			# two posts and a beam, the bell hung under it to swing
			for x in [-0.8, 0.8]:
				_part(n, body, Vector3(0.18, 2.6, 0.18), Vector3(x, 1.3, 0), m.darkwood, is_ghost)
			_part(n, null, Vector3(1.9, 0.2, 0.22), Vector3(0, 2.6, 0), m.wood, is_ghost)
			_part(n, null, Vector3(1.4, 0.12, 0.6), Vector3(0, 0.06, 0), m.darkwood, is_ghost)
			var sw := Node3D.new()
			sw.position = Vector3(0, 2.5, 0)
			n.add_child(sw)
			n.set_meta("swing", sw)
			var brass := StandardMaterial3D.new()
			brass.albedo_color = Color(0.62, 0.45, 0.2)
			brass.metallic = 0.85
			brass.roughness = 0.35
			var bell := _cone(sw, 0.36, 0.6, Vector3(0, -0.4, 0), brass, is_ghost)
			bell.rotation.x = 0.0
			_cyl(sw, 0.38, 0.06, Vector3(0, -0.7, 0), brass, is_ghost)
			_cyl(sw, 0.05, 0.25, Vector3(0, -0.8, 0), m.iron, is_ghost)
		"gargoyle":
			_fit_kit(n, body, "is-ruin/gargoyle", 1.2, is_ghost)
		"fountain":
			# the round kit basin, 2.8 m across with its rim at the knee, and its water (WFountain)
			var bs := _kit(n, "is-town/fountain-round", Vector3(1.4, 2.0, 1.4), Vector3.ZERO, 0.0)
			if is_ghost:
				for mi in bs.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).material_override = _ok_m
			if not is_ghost:
				_part(n, body, Vector3(2.6, 0.56, 2.6), Vector3(0, 0.28, 0), null, false)
			WFountain.dress(n, 1.4, 0.56, is_ghost, _ok_m, body)
		"paw_stone":
			# a smooth pale stone, a little leaning, Speeb's pawprint painted on its face in gold (art bible: never worn off)
			var pale_c := StandardMaterial3D.new()
			pale_c.albedo_color = Color(0.9, 0.88, 0.85)
			var pale: Material = kit_paint(pale_c, 0.6, 2)   # (pale stone with grit in it, not a white egg)
			var stone := _part(n, body, Vector3(0.9, 1.5, 0.4), Vector3(0, 0.75, 0), pale, is_ghost)
			if stone:
				var sm := SphereMesh.new()
				sm.radius = 0.5
				sm.height = 1.6
				stone.mesh = sm
				stone.scale = Vector3(0.95, 1.0, 0.42)
				stone.rotation.z = 0.06   # (a little leaning, as the bible has it)
			var gold := StandardMaterial3D.new()
			gold.albedo_color = Color(0.86, 0.68, 0.3)
			gold.metallic = 0.6
			gold.roughness = 0.4
			gold.emission_enabled = true
			gold.emission = Color(0.4, 0.3, 0.1)
			gold.emission_energy_multiplier = 0.2
			_cyl(n, 0.16, 0.03, Vector3(0, 0.78, 0.215), gold, is_ghost).rotation.x = PI * 0.5
			for t in 4:
				var a := -0.9 + t * 0.6
				_cyl(n, 0.065, 0.03, Vector3(sin(a) * 0.24, 0.78 + cos(a) * 0.24, 0.212), gold, is_ghost).rotation.x = PI * 0.5
		"awning":
			# two poles at the front, the cloth sloping back to the wall, in stripes
			for x in [-1.3, 1.3]:
				_cyl(n, 0.05, 2.3, Vector3(x, 1.15, 1.2), m.darkwood, is_ghost)
			var c1 := StandardMaterial3D.new()
			c1.albedo_color = Color(0.18, 0.62, 0.6)
			c1.roughness = 1.0
			var c2 := StandardMaterial3D.new()
			c2.albedo_color = Color(0.9, 0.88, 0.8)
			c2.roughness = 1.0
			for i in 6:
				var strip := _part(n, null, Vector3(0.45, 0.04, 1.5), Vector3(-1.125 + i * 0.45, 2.55, 0.5), c1 if i % 2 == 0 else c2, is_ghost)
				if strip:
					strip.rotation.x = -0.32
			_part(n, body, Vector3(2.7, 0.06, 1.5), Vector3(0, 2.55, 0.5), null, is_ghost)
		"gate":
			# A yard gate: two posts on the edge and a braced timber leaf between, swinging on the left post
			for x in [-1.42, 1.42]:
				_part(n, null, Vector3(0.16, 1.7, 0.16), Vector3(x, 0.85, 0), m.darkwood, is_ghost)
			var hinge := Node3D.new()
			hinge.position = Vector3(-1.32, 0, 0)
			n.add_child(hinge)
			n.set_meta("hinge", hinge)
			body.reparent(hinge, false)
			_part(hinge, body, Vector3(2.62, 1.3, 0.1), Vector3(1.31, 0.75, 0), null, is_ghost)
			for i in 7:
				_part(hinge, null, Vector3(0.3, 1.25, 0.06), Vector3(0.2 + i * 0.37, 0.72, 0), m.wood, is_ghost)
			for y in [0.3, 1.2]:
				_part(hinge, null, Vector3(2.62, 0.1, 0.08), Vector3(1.31, y, 0.05), m.darkwood, is_ghost)
			var brace := _part(hinge, null, Vector3(2.7, 0.09, 0.07), Vector3(1.31, 0.75, 0.06), m.darkwood, is_ghost)
			if brace:
				brace.rotation.z = 0.33
			_part(hinge, null, Vector3(0.12, 0.12, 0.14), Vector3(2.45, 0.75, 0.1), _bound(2), is_ghost)
		"iron_fence":
			_part(n, body, Vector3(GRID, 0.3, 0.4), Vector3(0, 0.0, 0), m.stone, is_ghost)
			_part(n, body, Vector3(GRID, 1.6, 0.12), Vector3(0, 0.95, 0), null, is_ghost)
			var iron: Material = _bound(2)
			for i in 13:
				var x := -1.44 + i * 0.24
				_part(n, null, Vector3(0.04, 1.45, 0.04), Vector3(x, 0.87, 0), iron, is_ghost)
				_cone(n, 0.04, 0.12, Vector3(x, 1.65, 0), iron, is_ghost)
			for y in [0.4, 1.4]:
				_part(n, null, Vector3(GRID, 0.05, 0.06), Vector3(0, y, 0), iron, is_ghost)
			for x in [-1.45, 1.45]:
				_part(n, null, Vector3(0.14, 1.8, 0.14), Vector3(x, 0.9, 0), m.stone, is_ghost)


const PLANK_TOP := 0.18   ## a timber floor's planks, over its footing (the planks model is 0.06 deep)

func _kit(n: Node3D, model: String, scale: Vector3, pos: Vector3, yaw: float, tier := 0) -> Node3D:
	var path := KIT + model
	if model.begins_with("sv-"):
		path = KIT_SV + model.substr(3)
	elif model.begins_with("is-"):
		path = KIT_IS + model.substr(3)
	var sc: PackedScene = load(path + ".glb")
	var inst: Node3D = sc.instantiate()
	inst.scale = scale
	inst.rotation.y = yaw
	inst.position = pos
	n.add_child(inst)
	if tier < 2:
		_paint_kit(inst, scale.x, 1 if model in ["sv-tent-canvas", "sv-bedroll"] else (3 if "lightpost" in model or "fire-basket" in model else 0))
	if tier >= 2:
		var im := _bound(tier)
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = im
	return inst


## One shared material for each binding (iron, blackglass), so every piece built up draws with it.
var _bound_m := {}
func _bound(tier: int) -> Material:
	if not _bound_m.has(tier):
		var im: StandardMaterial3D = (w._m.iron as StandardMaterial3D).duplicate()
		im.metallic = 0.7
		im.roughness = 0.45
		if tier == 3:
			# Blackglass: basalt glass set in the stone, dark and glossy, with a faint ember in it
			im.albedo_color = Color(0.09, 0.08, 0.1)
			im.metallic = 0.35
			im.roughness = 0.12
			im.emission_enabled = true
			im.emission = Color(0.35, 0.12, 0.05)
			im.emission_energy_multiplier = 0.15
		elif tier == 4:
			# Dome steel: dull grey plate from the Thousand Domes
			im.albedo_color = Color(0.44, 0.43, 0.41)
			im.metallic = 0.85
			im.roughness = 0.38
		elif tier >= 5:
			# Ice iron: pale blue Frostmark iron, cold to look at, with a faint glow of the glacier in it
			im.albedo_color = Color(0.6, 0.74, 0.86)
			im.metallic = 0.8
			im.roughness = 0.22
			im.emission_enabled = true
			im.emission = Color(0.3, 0.5, 0.7)
			im.emission_energy_multiplier = 0.08
		_bound_m[tier] = im
	return _bound_m[tier]

## The kit's flat colours painted over (art bible, section 4: "a simple shape with a flat surface is a fail"),
## each by what it is made of, from the painted kit the boats and the Lamp-Horse wear (WVessels): its timber as
## grained planks, its iron as hammered iron, its canvas as cloth, its paint as worn paint, each in the kit's own
## shade but pulled toward the waste's muted woods. Laid on in the piece's own space, so the grain keeps its size
## whatever the piece is scaled to. Stone and what is neither keeps its colour, weathered.
static var _painted := {}
static func _paint_kit(inst: Node3D, s: float, mode := 0) -> void:
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for si in mesh.get_surface_count():
			if mode < 0:   # (left in the kit's own colours: wax, say)
				(mi as MeshInstance3D).set_surface_override_material(si, null)
				continue
			var m := mesh.surface_get_material(si)
			if not m is StandardMaterial3D:
				continue
			var key := "%d|%.2f|%d" % [m.get_instance_id(), s, mode]
			if not _painted.has(key):
				_painted[key] = kit_paint(m as StandardMaterial3D, s, mode)
			(mi as MeshInstance3D).set_surface_override_material(si, _painted[key])


## What one of the kit's materials is painted as (see _paint_kit and kit_paint.gdshader).
static func kit_paint(m: StandardMaterial3D, s: float, mode := 0) -> Material:
	var sm := ShaderMaterial.new()
	sm.set_shader_parameter("mode", mode)
	sm.shader = preload("res://world/kit_paint.gdshader")
	sm.set_shader_parameter("use_map", m.albedo_texture != null)
	if m.albedo_texture != null:
		sm.set_shader_parameter("colormap", m.albedo_texture)
	sm.set_shader_parameter("base_col", m.albedo_color)
	sm.set_shader_parameter("tile", maxf(s, 0.1))
	for pair in [["planks", "planks"], ["iron", "iron"], ["cloth", "sailcloth"], ["paint", "painted"]]:
		for ch in [["a", "albedo"], ["n", "normal"], ["o", "orm"]]:
			sm.set_shader_parameter("%s_%s" % [pair[0], ch[0]], load(WVessels.TEX % [pair[1], ch[1]]))
	return sm


## A wall, window or doorway of the kit: three paces wide and three high on its footing, timber or stone.
## The kit's wall stands along the edge of its square, so it is turned to lie along x and drawn in to the middle.
func _kit_wall(n: Node3D, body: StaticBody3D, k: String, tier: int, is_ghost: bool, footing := true) -> void:
	var m: Dictionary = w._m
	var model: String = KIT_WALLS[k][0 if tier == 0 else 1]
	_kit(n, model, Vector3.ONE * GRID, Vector3(0, 0, GRID * 0.45), PI * 0.5, tier)
	# A footing below the ground line, for walls on a slope
	var foot: Material = [m.darkwood, m.stone, m.iron][tier] if tier < 3 else _bound(tier)
	if not is_ghost:
		if footing:
			_part(n, null, Vector3(GRID, 1.0, 0.34), Vector3(0, -0.5, 0), foot, false)
		match k:
			"wall":
				_part(n, body, Vector3(GRID, 4.0, 0.3), Vector3(0, 1.0, 0), null, false)
			# The openings match the kit's: a door 1.05 wide and 2.05 high, a window at chest height
			"doorway":
				_part(n, body, Vector3(0.975, 4.0, 0.3), Vector3(-1.0125, 1.0, 0), null, false)
				_part(n, body, Vector3(0.975, 4.0, 0.3), Vector3(1.0125, 1.0, 0), null, false)
				_part(n, body, Vector3(1.05, 0.95, 0.3), Vector3(0, 2.525, 0), null, false)
			"window":
				_part(n, body, Vector3(GRID, 1.84, 0.3), Vector3(0, -0.08, 0), null, false)
				_part(n, body, Vector3(GRID, 0.96, 0.3), Vector3(0, 2.52, 0), null, false)
				_part(n, body, Vector3(1.12, 1.2, 0.3), Vector3(-0.94, 1.44, 0), null, false)
				_part(n, body, Vector3(1.12, 1.2, 0.3), Vector3(0.94, 1.44, 0), null, false)


## Furniture of the kit, set in the middle of where it is placed, with a box to bump into.
func _kit_home(n: Node3D, body: StaticBody3D, k: String, is_ghost: bool) -> void:
	var ab: AABB
	if FURNISHED.has(k) and Game.town_art:
		# The towns' own painted furniture (WFurniture), as their homes and inns are furnished
		var f := WFurniture.make(FURNISHED[k], 0)
		var fb: StaticBody3D = f.get_meta("body")
		f.remove_child(fb)
		fb.free()
		for l in f.find_children("*", "OmniLight3D", true, false):
			l.free()   # (the piece lights itself below, as the kit's did)
		n.add_child(f)
		ab = _local_aabb(f)
		f.position = Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z)
	else:
		var s: float = KIT_HOME[k][1]
		var inst := _kit(n, KIT_HOME[k][0], Vector3.ONE * s, Vector3.ZERO, 0.0)
		ab = _local_aabb(inst)
		inst.position = Vector3(-ab.get_center().x, -ab.position.y, -ab.get_center().z)
	if not is_ghost:
		# A rug's box stays flat: a ledge a hand high in the middle of a floor stops a pilgrim dead
		var tall := 0.02 if k == "rug" else maxf(ab.size.y, 0.12)
		_part(n, body, Vector3(maxf(ab.size.x, 0.3), tall, maxf(ab.size.z, 0.3)), Vector3(0, tall * 0.5, 0), null, false)
		if k == "stove":
			_fire(n, Vector3(0, ab.size.y * 0.75, 0), 1.3, 8.0)
		elif k == "armoury":
			_armoury_rack(n, ab)
		elif k == "post_box":
			# A post box (WPost.BOX): a chest under a dune-blue cloth, and a short pole with a blue pennant, so a
			# rider sees it from the road
			var blue := StandardMaterial3D.new()
			blue.albedo_color = WPost.BAG
			blue.roughness = 0.9
			_part(n, null, Vector3(ab.size.x * 1.02, 0.05, ab.size.z * 1.02), Vector3(0, ab.size.y + 0.02, 0), blue, false)
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.36, 0.26, 0.18)
			_part(n, null, Vector3(0.06, 1.6, 0.06), Vector3(ab.size.x * 0.5 + 0.1, 0.8, 0), wood, false)
			_part(n, null, Vector3(0.03, 0.3, 0.45), Vector3(ab.size.x * 0.5 + 0.1, 1.42, 0.24), blue, false)
		elif k == "post_crate":
			# The Guild Post's crate (WPost): a dune-blue cloth strapped over its lid, under a brass buckle
			var blue := StandardMaterial3D.new()
			blue.albedo_color = WPost.BAG
			blue.roughness = 0.9
			_part(n, null, Vector3(ab.size.x * 1.02, 0.05, ab.size.z * 1.02), Vector3(0, ab.size.y + 0.02, 0), blue, false)
			_part(n, null, Vector3(ab.size.x * 1.03, ab.size.y * 0.5, 0.05), Vector3(0, ab.size.y * 0.75, ab.size.z * 0.5), blue, false)
			var brass := StandardMaterial3D.new()
			brass.albedo_color = Color(0.72, 0.56, 0.3)
			brass.metallic = 0.7
			brass.roughness = 0.4
			_part(n, null, Vector3(0.1, 0.08, 0.02), Vector3(0, ab.size.y * 0.8, ab.size.z * 0.5 + 0.035), brass, false)
		elif k == "pelt_bed":
			# Far pelts heaped on it, white and grey
			var pelt := StandardMaterial3D.new()
			pelt.albedo_color = Color(0.9, 0.9, 0.88)
			pelt.roughness = 1.0
			_part(n, null, Vector3(ab.size.x * 0.9, 0.08, ab.size.z * 0.55), Vector3(0, ab.size.y * 0.55, ab.size.z * 0.12), pelt, false)
		elif k == "floorlamp":
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.78, 0.5)
			l.light_energy = 1.6
			l.omni_range = 10.0
			l.position.y = ab.size.y * 0.9
			n.add_child(l)


## The armoury's rack behind its bench: two posts and two rails of dark wood, with a long gun and a shotgun
## standing in it (the guns' own models) and a vice on the bench.
func _armoury_rack(n: Node3D, ab: AABB) -> void:
	var m: Dictionary = w._m
	var back := -ab.size.z * 0.5 - 0.18
	var wide := ab.size.x * 0.9
	for x in [-wide * 0.5, wide * 0.5]:
		_part(n, null, Vector3(0.1, 1.9, 0.1), Vector3(x, 0.95, back), m.darkwood, false)
	_part(n, null, Vector3(wide, 0.08, 0.16), Vector3(0, 0.3, back + 0.04), m.darkwood, false)
	_part(n, null, Vector3(wide, 0.08, 0.1), Vector3(0, 1.55, back), m.darkwood, false)
	_part(n, null, Vector3(0.22, 0.16, 0.18), Vector3(ab.size.x * 0.3, ab.size.y + 0.08, 0.0), m.iron, false)
	if w.player == null or w.player.weapon == null:
		return
	var i := 0
	for g in ["machine_gun", "shotgun", "sniper"]:
		var gun: Node3D = w.player.weapon._build(g, [])
		if gun == null:
			continue
		# Standing on its butt, muzzle up, its side to the front (turned in a holder of its own, so nothing the
		# gun does to its own transform undoes it)
		var hold := Node3D.new()
		hold.position = Vector3(-wide * 0.3 + i * wide * 0.3, 0.85, back + 0.12)
		hold.basis = Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5)
		n.add_child(hold)
		hold.add_child(gun)
		i += 1


## The glow of a stove: an ember and a light, lit while wood burns (see Wasteland.burning).
func _fire(n: Node3D, at: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = energy
	l.omni_range = reach
	l.position = at + Vector3(0, 0.3, 0)
	n.add_child(l)
	var e := WFire.make(0.3, false, false).with_light(l)
	e.position = at - Vector3(0, 0.1, 0)
	n.add_child(e)
	n.set_meta("fire", [e, l])


## The bounds of a model's meshes, in its parent's space.
func _local_aabb(inst: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var nd: Node = mi
		while nd != inst.get_parent() and nd is Node3D:
			t = (nd as Node3D).transform * t
			nd = nd.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## The Clockwork Sentry (0.53 playtest: "needs more detail"): a dressed stone foot, an iron post braced by three
## legs, a brass collar it turns on; the head a yoke holding the receiver, a finned barrel with a brass muzzle, the
## wound spring-drum at its side with its teeth and winding key, a hopper for the rounds and a little amber eye that
## watches. The head (meta "head") faces -z, where the barrel points.
static var _sentry_mats := {}

func _sentry_model(n: Node3D, body: StaticBody3D, m, is_ghost: bool) -> void:
	if _sentry_mats.is_empty():
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color(0.66, 0.48, 0.22)
		brass.metallic = 0.85
		brass.roughness = 0.35
		var blued := StandardMaterial3D.new()
		blued.albedo_color = Color(0.13, 0.14, 0.16)
		blued.metallic = 0.7
		blued.roughness = 0.45
		var eye := StandardMaterial3D.new()
		eye.albedo_color = Color(1.0, 0.62, 0.2)
		eye.emission_enabled = true
		eye.emission = Color(1.0, 0.5, 0.15)
		eye.emission_energy_multiplier = 1.6
		_sentry_mats = {"brass": brass, "blued": blued, "eye": eye}
	var brass: Material = _sentry_mats.brass
	var blued: Material = _sentry_mats.blued
	# the foot: a dressed stone, a smaller cap on it
	var foot := _cyl(n, 0.5, 0.24, Vector3(0, 0.12, 0), m.stone, is_ghost)
	(foot.mesh as CylinderMesh).top_radius = 0.42
	if not is_ghost:
		_part(n, body, Vector3(0.8, 0.3, 0.8), Vector3(0, 0.15, 0), null, false)   # (its body: the foot and the post)
		_part(n, body, Vector3(0.16, 1.2, 0.16), Vector3(0, 0.88, 0), null, false)
	_cyl(n, 0.3, 0.08, Vector3(0, 0.28, 0), m.stone, is_ghost)
	# the post, and three legs bracing it to the foot
	_cyl(n, 0.075, 1.2, Vector3(0, 0.88, 0), m.iron, is_ghost)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var lo := Vector3(sin(a) * 0.33, 0.3, cos(a) * 0.33)
		var hi := Vector3(sin(a) * 0.07, 1.0, cos(a) * 0.07)
		var leg := _part(n, null, Vector3(0.05, lo.distance_to(hi), 0.05), (lo + hi) * 0.5, m.iron, is_ghost)
		leg.basis = Basis(Quaternion(Vector3.UP, (hi - lo).normalized()))
		_cyl(n, 0.04, 0.04, Vector3(sin(a) * 0.33, 0.3, cos(a) * 0.33), brass, is_ghost)   # (its bolt into the stone)
	# the collar it turns on
	_cyl(n, 0.14, 0.08, Vector3(0, 1.44, 0), brass, is_ghost)
	_cyl(n, 0.11, 0.06, Vector3(0, 1.51, 0), m.iron, is_ghost)
	var head := Node3D.new()
	head.position = Vector3(0, 1.66, 0)
	n.add_child(head)
	n.set_meta("head", head)
	# the yoke's two cheeks, and the receiver between them
	for sx in [-1.0, 1.0]:
		_part(head, null, Vector3(0.04, 0.3, 0.3), Vector3(sx * 0.2, -0.04, 0.02), m.iron, is_ghost)
	_part(head, null, Vector3(0.3, 0.24, 0.5), Vector3(0, 0.0, 0.02), blued, is_ghost)
	_part(head, null, Vector3(0.24, 0.05, 0.42), Vector3(0, 0.145, 0.04), m.rust, is_ghost)   # its top cover
	# the barrel: a finned jacket and a brass muzzle
	var bar := _cyl(head, 0.03, 0.78, Vector3(0, 0.02, -0.58), blued, is_ghost)
	bar.rotation.x = PI * 0.5
	for k in 4:
		var fin := _cyl(head, 0.065, 0.018, Vector3(0, 0.02, -0.3 - k * 0.07), m.iron, is_ghost)
		fin.rotation.x = PI * 0.5
	var muz := _cyl(head, 0.045, 0.06, Vector3(0, 0.02, -0.98), brass, is_ghost)
	muz.rotation.x = PI * 0.5
	# the wound spring-drum at its right side: its rim's teeth and the winding key
	var drum := _cyl(head, 0.17, 0.12, Vector3(0.28, 0.0, 0.08), brass, is_ghost)
	drum.rotation.z = PI * 0.5
	var drum_face := _cyl(head, 0.12, 0.02, Vector3(0.345, 0.0, 0.08), m.iron, is_ghost)
	drum_face.rotation.z = PI * 0.5
	for k in 10:
		var a := TAU * k / 10.0
		var tooth := _part(head, null, Vector3(0.1, 0.035, 0.035), Vector3(0.28, sin(a) * 0.185, 0.08 + cos(a) * 0.185), brass, is_ghost)
		tooth.rotation.x = -a
	_part(head, null, Vector3(0.05, 0.03, 0.03), Vector3(0.38, 0.0, 0.08), m.iron, is_ghost)
	_part(head, null, Vector3(0.02, 0.14, 0.03), Vector3(0.405, 0.0, 0.08), m.iron, is_ghost)
	# the hopper the rounds feed from, behind and above
	_part(head, null, Vector3(0.16, 0.16, 0.14), Vector3(-0.02, 0.24, 0.16), m.iron, is_ghost)
	_part(head, null, Vector3(0.18, 0.03, 0.16), Vector3(-0.02, 0.33, 0.16), brass, is_ghost)
	# its sights, and the amber eye that watches
	_part(head, null, Vector3(0.015, 0.06, 0.015), Vector3(0, 0.08, -0.9), brass, is_ghost)
	_part(head, null, Vector3(0.06, 0.04, 0.015), Vector3(0, 0.19, -0.1), brass, is_ghost)
	var eye := _cyl(head, 0.045, 0.03, Vector3(-0.1, 0.07, -0.23), _sentry_mats.eye if not is_ghost else null, is_ghost)
	eye.rotation.x = PI * 0.5


func _cyl(n: Node3D, r: float, h: float, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = m if not is_ghost else _ok_m
	mi.position = pos
	n.add_child(mi)
	return mi


func _cone(n: Node3D, r: float, h: float, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
	var mi := _cyl(n, r, h, pos, m, is_ghost)
	(mi.mesh as CylinderMesh).top_radius = 0.0
	return mi


func _part(n: Node3D, body: StaticBody3D, size: Vector3, pos: Vector3, m: Material, is_ghost: bool) -> MeshInstance3D:
	var mi: MeshInstance3D = null
	if m != null or is_ghost:
		mi = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m if not is_ghost else _ok_m
		mi.position = pos
		if is_ghost:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	if body != null and not is_ghost:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		body.add_child(cs)
	return mi


## The camp's own painted looks (art bible 4: no flat colour on anything bigger than a hand), laid on by the
## build kit's paint (kit_paint): grained planks fresh, dark and weathered, woven cloth, a warm
## canvas and worn stone. One of each for every piece, so the pieces of a camp still join into a few meshes (WBatch).
static var _paints := {}
static func paint(which: String) -> Material:
	if not _paints.has(which):
		var c := StandardMaterial3D.new()
		var mode := 0
		match which:
			"plank":
				c.albedo_color = Color(0.56, 0.38, 0.25)
			"plank_dk":
				c.albedo_color = Color(0.38, 0.25, 0.17)
			"plank_old":   # sun and rain have greyed it: roofs
				c.albedo_color = Color(0.4, 0.31, 0.26)
			"cloth":
				c.albedo_color = Color(0.8, 0.76, 0.68)
			"canvas":   # a warm undyed wool
				c.albedo_color = Color(0.62, 0.34, 0.26)
				mode = 1
			"stone":
				c.albedo_color = Color(0.3, 0.29, 0.28)
				mode = 2
			"gold":   # Speeb's glyphs are white or gold, and never worn off (art bible 3)
				c.albedo_color = Color(0.85, 0.66, 0.24)
				c.metallic = 0.8
				c.roughness = 0.35
				_paints[which] = c
				return c
			"rune":   # a glyph that holds the waystone's light: a faint warm glow
				c.albedo_color = Color(1.0, 0.82, 0.45)
				c.emission_enabled = true
				c.emission = Color(1.0, 0.78, 0.4)
				c.emission_energy_multiplier = 1.6
				_paints[which] = c
				return c
		_paints[which] = kit_paint(c, 1.0, mode)
	return _paints[which]


## A board or beam of the given cross-section (w across, t through) laid from a to b.
func _beam(n: Node3D, a: Vector3, b: Vector3, w_: float, t: float, m: Material, is_ghost: bool) -> MeshInstance3D:
	var d := b - a
	var mi := _part(n, null, Vector3(w_, d.length(), t), (a + b) * 0.5, m, is_ghost)
	if mi:
		var y := d.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		mi.basis = Basis(x, y, x.cross(y))
	return mi


## A round pole or log of radius r from a to b.
func _pole(n: Node3D, a: Vector3, b: Vector3, r: float, m: Material, is_ghost: bool) -> MeshInstance3D:
	var d := b - a
	var mi := _cyl(n, r, d.length(), (a + b) * 0.5, m, is_ghost)
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## A pitched roof of boards over a ridge running along z: each side a slab from the ridge (at height top) down
## past the eave at half-width hw by the overhang, in courses (battens) so it reads as laid boards, a ridge cap on it.
func _pitch(n: Node3D, top: float, hw: float, rise: float, depth: float, m: Material, is_ghost: bool) -> void:
	var a := atan2(rise, hw)
	var run := sqrt(hw * hw + rise * rise) + 0.18
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * cos(a) * run * 0.5 + sx * sin(a) * 0.04, top - sin(a) * run * 0.5 + cos(a) * 0.04, 0)
		var s := _part(n, null, Vector3(run, 0.07, depth), c, m, is_ghost)
		if s:
			s.rotation.z = -sx * a
		for i in 3:
			var d := run * (0.3 + i * 0.25)
			var b := _part(n, null, Vector3(0.06, 0.035, depth + 0.02), Vector3(sx * (cos(a) * d + sin(a) * 0.09), top - sin(a) * d + cos(a) * 0.09, 0), m, is_ghost)
			if b:
				b.rotation.z = -sx * a
	_part(n, null, Vector3(0.16, 0.1, depth + 0.06), Vector3(0, top + 0.07, 0), paint("plank_dk"), is_ghost)


## A gable end closing a pitched roof: a triangle of boards across x, rising from y0 by rise, d deep along z.
func _gable(n: Node3D, w_: float, rise: float, d: float, y0: float, m: Material, is_ghost: bool) -> void:
	var g := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w_, rise, d)
	g.mesh = pm
	g.material_override = _ok_m if is_ghost else m
	g.position.y = y0 + rise * 0.5
	n.add_child(g)


## A ring of rough stones about a point on the ground.
func _stone_ring(n: Node3D, r: float, count: int, size: float, is_ghost: bool) -> void:
	for i in count:
		var a := i * TAU / count
		var k := 0.8 + 0.4 * absf(sin(i * 2.3))
		var s := _part(n, null, Vector3(size * k, size * 0.7 * k, size * 0.8), Vector3(cos(a) * r, size * 0.3 * k, sin(a) * r), paint("stone"), is_ghost)
		if s:
			s.rotation = Vector3(0.15 * sin(i * 1.7), -a + 0.3 * sin(i), 0.12 * cos(i * 2.1))


# ------------------------------------------------------------------ testing aid

## Testing aid (call=builder.debug_tiers): a new world builds only the first rung; each rung opens with its
## fire or great ones; costs are paid; barred pieces and steps are refused and cost nothing; the new pieces
## stand, do their work and come back through a save.
func debug_tiers() -> void:
	while not w.ready_world:
		await get_tree().create_timer(1.0).timeout
	w.clock = 12.0
	w.lit = []
	w.flags.erase("most_lit")
	for f in w.flags.keys():
		if str(f).begins_with("lair_"):
			w.flags.erase(f)
	w.inv.from_data([])
	var first: Array = WBuildTiers.open_pieces(w)
	var start_ok: bool = first.size() == WBuildTiers.RUNGS[0].pieces.size() and first.all(func(k): return k in WBuildTiers.RUNGS[0].pieces)
	var f: Vector3 = -w.player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side: Vector3 = f.cross(Vector3.UP)
	var spot := func(i: int, j := 0.0) -> Vector3:
		var p: Vector3 = w.player.global_position + f * (5.0 + j) + side * (i - 4) * 4.2
		p.y = w.terrain.height_at(p.x, p.z)
		return p
	var try := func(k: String, p: Vector3) -> bool:
		var before: int = w.pieces.size()
		_plan = {"ok": true, "kind": k, "pos": p, "yaw": 0.0, "key": key_of(k, p, 0.0)}
		place()
		await get_tree().create_timer(0.2).timeout
		return w.pieces.size() == before + 1
	var pid_of := func(k: String) -> int:   # the newest of a kind
		var best := -1
		for pid in w.pieces:
			if w.pieces[pid].kind == k:
				best = maxi(best, int(pid))
		return best
	# Barred: an anvil on a new world, with all its makings carried, is refused and nothing is taken
	w.give([["scrap", 40], ["bar_iron", 30], ["red_iron", 20], ["stone", 120], ["wood", 120], ["oil", 6], ["cloth", 20], ["tar", 6], ["salt_crystal", 4], ["obsidian", 8]])
	var scrap0: int = w.inv.count("scrap")
	var refused: bool = not await try.call("anvil", spot.call(0)) and w.inv.count("scrap") == scrap0
	# Open: a chest is built and paid for
	var wood0: int = w.inv.count("wood")
	var built: bool = await try.call("chest", spot.call(1))
	var paid: bool = wood0 - w.inv.count("wood") == int(w.skills.cost(Items.PIECES.chest.cost).wood)
	# A timber wall cannot go up to stone before the first fire
	var ws: Vector3 = spot.call(2, 8.0)
	_rq_build(1, "wall", Vector3(ws.x, ws.y, roundf(ws.z / GRID) * GRID), 0.0)
	await get_tree().create_timer(0.2).timeout
	var wp: int = pid_of.call("wall")
	var stone0: int = w.inv.count("stone")
	var stone_barred: bool = not upgrade_pid(wp) and w.inv.count("stone") == stone0
	# Each fire opens its rung, and with it the next step of building up
	var opened := []
	var made := []
	for fire in [1, 2, 3, 4]:
		w.flags["most_lit"] = fire
		var r: int = fire
		var rung_ok: bool = WBuildTiers.RUNGS[r].pieces.all(func(k): return WBuildTiers.open(w, k))
		var next_shut: bool = r + 1 >= 5 or not WBuildTiers.open(w, WBuildTiers.RUNGS[r + 1].pieces[0])
		opened.append(rung_ok and next_shut)
	w.flags["most_lit"] = 1
	var stone_up: bool = upgrade_pid(wp)
	await get_tree().create_timer(0.2).timeout
	stone_up = stone_up and int(w.pieces[wp].get("tier", 0)) == 1 and w.inv.count("stone") < stone0
	var iron_barred: bool = not upgrade_pid(wp)
	w.flags["most_lit"] = 3
	var iron_up: bool = upgrade_pid(wp)
	await get_tree().create_timer(0.2).timeout
	iron_up = iron_up and int(w.pieces[wp].get("tier", 0)) == 2
	var glass_barred: bool = not upgrade_pid(wp)
	w.flags["most_lit"] = 5
	var obs0: int = w.inv.count("obsidian")
	var glass_up: bool = upgrade_pid(wp)
	await get_tree().create_timer(0.2).timeout
	glass_up = glass_up and int(w.pieces[wp].get("tier", 0)) == 3 and w.inv.count("obsidian") < obs0 and float(w.pieces[wp].hp) > float(Items.PIECES.wall.hp) * 4.0
	# The new pieces, built the way a player builds them
	var news := ["brazier", "strongbox", "watchtower", "banner", "lamppost", "anvil"]
	for i in news.size():
		if await try.call(news[i], spot.call(i, 16.0)):
			made.append(news[i])
	var bs: Vector3 = spot.call(7, 8.0)
	_rq_build(1, "barricade", Vector3(bs.x, bs.y, roundf(bs.z / GRID) * GRID), 0.0)
	await get_tree().create_timer(0.3).timeout
	if pid_of.call("barricade") >= 0:
		made.append("barricade")
	# Their work: a brazier wards spawns, a strongbox holds twenty, an anvil works as a bench
	var bz: int = pid_of.call("brazier")
	var ward: bool = bz >= 0 and w.base_at(w.pieces[bz].pos + Vector3(10, 0, 0)) == bz and w.base_at(w.pieces[bz].pos + Vector3(20, 0, 0)) != bz
	var sb: int = pid_of.call("strongbox")
	var strong: int = w.containers["p%d" % sb].size() if sb >= 0 and w.containers.has("p%d" % sb) else 0
	var anvil: bool = near_kind(w.pieces[pid_of.call("anvil")].pos, "bench", 0.5) if pid_of.call("anvil") >= 0 else false
	# Great ones open the shrine, then the hall
	var great_shut: bool = not WBuildTiers.open(w, "shrine")
	w.flags["lair_ash"] = 1
	var shrine: bool = WBuildTiers.open(w, "shrine") and not WBuildTiers.open(w, "trophy_hall")
	w.flags["lair_dunes"] = 1
	w.flags["lair_salt"] = 1
	var hall: bool = WBuildTiers.open(w, "trophy_hall")
	# Through a save: each new piece comes back where it was, the wall still blackglass
	var d: Dictionary = w.world_data()
	var kinds_before := {}
	for pid in w.pieces:
		kinds_before[pid] = w.pieces[pid].kind
	for pid in w.pieces.keys():
		_w_piece_gone(pid)
	await get_tree().create_timer(0.3).timeout
	for pid in d.pieces:
		var p: Array = d.pieces[pid]
		_w_piece(int(pid), p[0], p[1], p[2], p[3])
		if int(p[5].get("tier", 0)) > 0:
			_w_tier(int(pid), int(p[5].tier), float(p[3]))
	var saved: bool = w.pieces.size() == kinds_before.size() and int(w.pieces[wp].get("tier", 0)) == 3
	for pid in kinds_before:
		saved = saved and w.pieces.has(pid) and w.pieces[pid].kind == kinds_before[pid]
	print("TIERS start=%s first=%d refused=%s built=%s paid=%s stone_barred=%s rungs=%s stone=%s iron_barred=%s iron=%s glass_barred=%s glass=%s made=%d/7 ward=%s strong=%d anvil=%s great=%s shrine=%s hall=%s saved=%s" % [
		start_ok, first.size(), refused, built, paid, stone_barred, opened, stone_up, iron_barred, iron_up, glass_barred, glass_up, made.size(), ward, strong, anvil, great_shut, shrine, hall, saved])
	get_tree().quit()


## Testing aid for screenshots: call=builder.debug_view_menu (a new world's build menu, later rungs greyed),
## builder.debug_view_open (the same after five fires and three great ones), builder.debug_view_pieces (the
## later pieces built in a row before you, with a wall built up in each material).
func debug_view_menu(fires := 0, cat := "Defence") -> void:
	while not w.ready_world:
		await get_tree().create_timer(0.5).timeout
	w.clock = 12.0
	w.flags["most_lit"] = fires
	if fires >= 5:
		for l in ["lair_ash", "lair_dunes", "lair_salt"]:
			w.flags[l] = 1
	w.give([["wood", 60], ["stone", 40], ["scrap", 12], ["cloth", 8]])
	sel = Items.PIECE_ORDER.find("watchtower")
	await get_tree().create_timer(8.0).timeout
	w.ui.open_inventory("build")
	w.ui._bcat = cat
	w.ui._redraw()
	await _snap(0)
	w.ui._bcat = "Camp" if cat != "Camp" else "Defence"
	w.ui._redraw()
	await _snap(1)
	get_tree().quit()


## Testing aid: saves what is on screen as user://shot_<i>.png, after a moment to settle.
func _snap(i: int) -> void:
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shot_%d.png" % i)
	print("snap %d" % i)


func debug_view_open() -> void:
	debug_view_menu(5, "Camp")


func debug_view_pieces() -> void:
	while not w.ready_world:
		await get_tree().create_timer(0.5).timeout
	w.clock = 10.0
	w.flags["most_lit"] = 5
	var f: Vector3 = -w.player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var side: Vector3 = f.cross(Vector3.UP)
	var at := func(a: float, b: float) -> Vector3:
		var p: Vector3 = w.player.global_position + f * b + side * a
		p.y = w.terrain.height_at(p.x, p.z)
		return p
	var row := [["brazier", -6.0, 9.0], ["lamppost", -3.5, 10.0], ["strongbox", -1.0, 8.5], ["banner", 1.0, 9.5], ["anvil", 3.0, 8.5], ["watchtower", 8.0, 15.0]]
	for r in row:
		_rq_build(1, r[0], at.call(r[1], r[2]), atan2(f.x, f.z) + PI)
	# Four timber walls along a line, built up to stone, iron and blackglass, with a barricade beside them
	var yaw := 0.0 if absf(f.z) > absf(f.x) else PI * 0.5
	var wc: Vector3 = at.call(-6.0, 17.0)
	var along := Vector3(1, 0, 0) if yaw == 0.0 else Vector3(0, 0, 1)
	var ci := floori(wc.x / GRID)
	var cj := floori(wc.z / GRID)
	for i in 5:
		var p := Vector3((ci + 0.5) * GRID, 0, cj * GRID) + along * GRID * i if yaw == 0.0 else Vector3(ci * GRID, 0, (cj + 0.5) * GRID) + along * GRID * i
		p.y = w.terrain.height_at(p.x, p.z)
		_rq_build(1, "barricade" if i == 4 else "wall", p, yaw)
	await get_tree().create_timer(0.3).timeout
	var t := 0
	var ids: Array = w.pieces.keys()
	ids.sort()
	for pid in ids:
		if w.pieces[pid].kind == "wall":
			if t > 0:
				_w_tier(pid, t, 900.0)
			t += 1
	for e in w.enemies:
		if is_instance_valid(e):
			e.queue_free()
	await get_tree().create_timer(8.0).timeout
	var c: Vector3 = at.call(0.0, 11.0)
	w.player.place(w.player.global_position - f * 3.0 + Vector3(0, 0.0, 0), atan2(f.x, f.z) + PI)
	w.player.pitch = -0.12
	await _snap(0)
	var eye: Vector3 = c + side * 13.0 - f * 3.0
	eye.y = w.terrain.height_at(eye.x, eye.z) + 0.3
	w.player.place(eye, atan2(-(c - eye).x, -(c - eye).z))
	w.player.pitch = -0.1
	await _snap(1)
	get_tree().quit()
