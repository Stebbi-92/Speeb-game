class_name WBuildTools
extends Node3D
## The builder's tools for a great house or a village (0.53), beside the one-piece-at-a-time of WBuilder:
##
## - **Rows** ([Z] while building): the first click marks where a row begins, the second lays the whole row to where
##   you aim: floors, roofs, spires, domes and paving over a block of squares (up to 8 by 8), walls, fences, hedges
##   and the like along an edge (up to 12), posts and columns along a line. Paid at once; what will not fit is skipped.
## - **Balance** ([T] while building): mirrors what you build about a line set where you aim, north to south or east
##   to west, whichever runs away from you. Every piece set is set again on the far side of the line, paid for again.
##   Speeb adores symmetry; a place in balance is grander (WBuildGrand).
## - **Plans** ([H] while building, or Copy a building in the build menu): a building is copied into a plan, every
##   piece that stands joined to the one aimed at, and the plan can be set down whole anywhere, turned with [R],
##   for the makings of all its pieces. Plans are kept with the world, for the whole fellowship to build from, and
##   in the pilgrim's own book (user://brelm_plans.json), so they go with them to every world.

const MAX_DECK := 8    ## squares on a side, for a block of floors or roofs
const MAX_LINE := 12   ## pieces in a row along an edge or a line
const ROW_REACH := 45.0
const PLAN_MAX := 300  ## pieces a plan may hold
const PLAN_REACH := 3.1    ## pieces this near one another stand joined (a square's width, a hair over)
const PLAN_SPREAD := 48.0  ## and none further than this from the piece aimed at
const PLANS_KEPT := 24     ## plans the world keeps
const NO_PLAN := ["portal", "post_box", "sentry", "watch_fire"]   ## pieces a plan leaves out: named, linked or one to a base
const PLANS_FILE := "user://brelm_plans.json"
## The order a plan or a row goes up in: what stands on the ground, then what stands on it, then what goes on top
const ORDER := {"floor": 0, "paving": 0, "stairs": 2, "roof": 3, "slope": 3, "spire": 3, "dome": 3, "gable": 4, "door": 5}

var b   ## the builder (WBuilder)
var rows := false
var mirror := false
var copying := false        ## the next click copies the building aimed at
var axis_x := true          ## mirroring x about a line that runs north to south (else z, east to west)
var axis_at := 0.0
var _anchor := {}           ## where a row begins (a placement), or empty
var plan := {}              ## the plan in hand, or empty
var _plan_ghost: Node3D
var _plan_ghost_key := ""
var _pool: Array = []       ## ghosts for a row's other pieces and the mirror's
var _pool_kind := ""
var _line: MeshInstance3D   ## the mirror's line on the ground
var _last: Array = []       ## (rows) the placements the ghosts show, for the click
var _plan_spots: Array = [] ## (plans) where each piece of the plan in hand would go, for the click
var local_plans: Array = [] ## the pilgrim's own book of plans
var _loaded := false


func _w():
	return b.w


func reset() -> void:
	_anchor = {}
	plan = {}
	copying = false
	_clear_pool()
	_free_plan_ghost()
	if is_instance_valid(_line):
		_line.visible = false


func plan_active() -> bool:
	return not plan.is_empty()


## Whether a row of this kind is begun (its first click made).
func anchored(k: String) -> bool:
	return rows and not _anchor.is_empty() and str(_anchor.kind) == k and row_kind(k)


func busy() -> bool:
	return plan_active() or copying or not _anchor.is_empty()


## Right click: puts away what a tool holds (a row begun, a plan in hand, a copy readied). True if it held anything.
func cancel() -> bool:
	if not busy():
		return false
	_anchor = {}
	plan = {}
	copying = false
	_clear_pool()
	_free_plan_ghost()
	b._hint()
	return true


func toggle_rows() -> void:
	rows = not rows
	_anchor = {}
	_clear_pool()
	_w().hud.notify("Rows: %s. %s" % ["on" if rows else "off", ("Click where a row begins, then where it ends." if rows else "")])
	_w().sfx("carve", -16, _w().player.global_position, 1.4 if rows else 1.1)
	b._hint()


## [T]: balance on, about a line where the aim falls (or off, if it was on).
func toggle_mirror() -> void:
	mirror = not mirror
	if mirror:
		var at: Vector3 = b.aim_point()
		var f: Vector3 = -_w().player.cam.global_transform.basis.z
		# The line runs away from the pilgrim, so what is built on the left is built again on the right
		axis_x = absf(f.z) >= absf(f.x)
		axis_at = snappedf(at.x if axis_x else at.z, WBuilder.GRID * 0.5)
		_show_line(at.y)
		_w().hud.notify("Balance: what you build here is built again across the line, mirrored, and paid for again. [%s] again to stop." % Game.key_text("gadget"))
	else:
		if is_instance_valid(_line):
			_line.visible = false
		_w().hud.notify("Balance: off.")
	_clear_pool()
	_w().sfx("carve", -16, _w().player.global_position, 1.5 if mirror else 1.0)
	b._hint()


func _show_line(y: float) -> void:
	if not is_instance_valid(_line):
		_line = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.04, 90.0)
		_line.mesh = bm
		var lm := StandardMaterial3D.new()
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lm.albedo_color = Color(0.95, 0.8, 0.4, 0.55)
		lm.no_depth_test = true
		_line.material_override = lm
		_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_line)
	var me: Vector3 = _w().player.global_position
	_line.visible = true
	_line.top_level = true
	if axis_x:
		_line.global_position = Vector3(axis_at, y + 0.05, me.z)
		_line.rotation = Vector3.ZERO
	else:
		_line.global_position = Vector3(me.x, y + 0.05, axis_at)
		_line.rotation = Vector3(0, PI * 0.5, 0)


## [H]: copy the building in sight into a plan (or, with nothing in sight, ready the next click to).
func copy_key() -> void:
	if b.aimed() >= 0:
		copy_aimed()
		return
	copying = true
	_w().hud.notify("Aim at any piece of a building and click to copy it into a plan.")
	b._hint()


# ------------------------------------------------------------------ what the ghosts show, each frame

## (from WBuilder._process) The row's other pieces and the mirror's, as ghosts, given the piece in hand at its spot.
func show_extra(k: String, at_plan: Dictionary) -> void:
	_last = []
	if at_plan.is_empty() or b.moving >= 0:
		_hide_pool()
		return
	var list: Array = [at_plan]
	var shown: Array = []
	if anchored(k):
		list = row_plans(k, at_plan)
		shown = list.duplicate()   # the whole row (the piece at the aim among them: WBuilder hides its own ghost)
	_last = list.duplicate()
	if mirror:
		for p in list:
			var mp := mirror_of(k, p)
			if not mp.is_empty():
				shown.append(mp)
	var sty: String = b.style_for(k)
	if _pool_kind != k + "|" + sty:
		_clear_pool()
		_pool_kind = k + "|" + sty
	var cost: Dictionary = _sum_cost(shown.map(func(_p): return k) + ([] if anchored(k) else [k]))
	var afford: bool = _w().stock_has_all(cost)
	for i in shown.size():
		if i >= 140:
			break
		if i >= _pool.size():
			var ng: Node3D = b._make(k, true, 0, true, sty)
			add_child(ng)
			_pool.append(ng)
		var g: Node3D = _pool[i]
		var p: Dictionary = shown[i]
		g.visible = true
		g.global_position = p.pos
		g.rotation = Vector3(0, p.yaw, 0)
		WBuildGrand.settle(_w(), g, k, p.pos)
		var good: bool = bool(p.ok) and afford
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = b._ok_m if good else b._bad_m
	for j in range(mini(shown.size(), 140), _pool.size()):
		_pool[j].visible = false
	if is_instance_valid(_line) and mirror:
		_line.visible = true


func _hide_pool() -> void:
	for g in _pool:
		if is_instance_valid(g):
			g.visible = false


func _clear_pool() -> void:
	for g in _pool:
		if is_instance_valid(g):
			g.queue_free()
	_pool = []
	_pool_kind = ""


## Whether a piece can be laid in a row.
static func row_kind(k: String) -> bool:
	return k in WBuildGrand.DECKS or k in WBuilder.EDGE_KINDS or k in WBuildGrand.POSTS


## A row from where it began to the placement at the aim: a block of squares, a run of edges, or a line of corners.
func row_plans(k: String, end: Dictionary) -> Array:
	var a: Dictionary = _anchor
	var out: Array = []
	var seen := {}
	if k in WBuildGrand.DECKS:
		var c0 := Vector2i(floori(a.pos.x / WBuilder.GRID), floori(a.pos.z / WBuilder.GRID))
		var c1 := Vector2i(floori(end.pos.x / WBuilder.GRID), floori(end.pos.z / WBuilder.GRID))
		c1.x = clampi(c1.x, c0.x - MAX_DECK + 1, c0.x + MAX_DECK - 1)
		c1.y = clampi(c1.y, c0.y - MAX_DECK + 1, c0.y + MAX_DECK - 1)
		for i in range(mini(c0.x, c1.x), maxi(c0.x, c1.x) + 1):
			for j in range(mini(c0.y, c1.y), maxi(c0.y, c1.y) + 1):
				var at := Vector3((i + 0.5) * WBuilder.GRID, a.pos.y, (j + 0.5) * WBuilder.GRID)
				var p: Dictionary = b.place_at(k, at, {}, ROW_REACH)
				if p.is_empty():
					continue
				if k != "paving":
					_level(k, p, a)
				_add_unique(out, seen, p)
		# nearest the first square first, so a row cut short by its makings grows out from where it began
		out.sort_custom(func(x, y): return Vector2(x.pos.x - a.pos.x, x.pos.z - a.pos.z).length_squared() < Vector2(y.pos.x - a.pos.x, y.pos.z - a.pos.z).length_squared())
		return out
	var dir := Vector3.ZERO
	if k in WBuildGrand.POSTS:
		var d: Vector3 = end.pos - a.pos
		dir = Vector3(signf(d.x), 0, 0) if absf(d.x) >= absf(d.z) else Vector3(0, 0, signf(d.z))
	else:
		dir = Vector3(0, 0, 1) if absf(sin(float(a.yaw))) > 0.5 else Vector3(1, 0, 0)
	var n := roundi((end.pos - a.pos).dot(dir) / WBuilder.GRID) if dir != Vector3.ZERO else 0
	if dir == Vector3.ZERO:
		dir = Vector3(1, 0, 0)
	n = clampi(n, -MAX_LINE + 1, MAX_LINE - 1)
	var step := 1 if n >= 0 else -1
	for i in range(0, n + step, step):
		var at: Vector3 = a.pos + dir * WBuilder.GRID * float(i)
		var p: Dictionary = b.place_at(k, at, {}, ROW_REACH)
		if not p.is_empty():
			_add_unique(out, seen, p)
	return out


## A row of floors or roofs is laid level with where it began, as a floor laid beside another is: each square at
## the first one's height, on posts where the ground falls away (up to three metres); where the ground rises above
## it, that square steps up onto the ground as a floor laid alone would, so a row on a hillside is terraced, not holed.
func _level(k: String, p: Dictionary, a: Dictionary) -> void:
	var own: Dictionary = p.duplicate()
	var y := float(a.pos.y)
	p.pos = Vector3(p.pos.x, y, p.pos.z)
	if k == "slope":
		p.yaw = a.yaw   # the whole run pitched one way
	p.key = b.key_of(k, p.pos, p.yaw)
	var ci := floori(p.pos.x / WBuilder.GRID)
	var cj := floori(p.pos.z / WBuilder.GRID)
	var ok: bool = not b._occupied(p.key, y) and b.spot_ok(p.pos) and _w().player.global_position.distance_to(p.pos) <= ROW_REACH
	if k == "floor":
		var tops: Array = b._floor_tops(ci, cj)
		if tops.is_empty():
			var hs: Array = WBuildGrand.corners(_w(), p.pos)
			if y < float(hs.max()) - 0.3 and bool(own.ok) and float(own.pos.y) > y and not b._occupied(str(own.key), float(own.pos.y)) and b.spot_ok(own.pos):
				# the ground rises above the row here: this square steps up onto it, as one laid alone would
				for f in own:
					p[f] = own[f]
				return
			ok = ok and y >= float(hs.max()) - 0.3 and y - float(hs.min()) <= 3.0
		else:
			ok = ok and tops.size() < WBuilder.STOREYS and tops.any(func(t): return absf(y - float(t) - WBuilder.STOREY) < 0.1 or absf(y - float(t)) < 0.1) and not tops.any(func(t): return absf(y - float(t)) < 0.1)
	p.ok = ok


static func _add_unique(out: Array, seen: Dictionary, p: Dictionary) -> void:
	var key := "%s@%d" % [p.key, roundi(float(p.pos.y))]
	if seen.has(key):
		return
	seen[key] = true
	out.append(p)


## A placement mirrored across the balance line ({} if it stands on the line itself).
func mirror_of(k: String, p: Dictionary) -> Dictionary:
	var q: Vector3 = p.pos
	var yaw := float(p.yaw)
	if axis_x:
		q.x = 2.0 * axis_at - q.x
		yaw = -yaw
	else:
		q.z = 2.0 * axis_at - q.z
		yaw = PI - yaw
	if Vector2(q.x - p.pos.x, q.z - p.pos.z).length() < 0.2:
		return {}
	var out := {"kind": k, "pos": q, "yaw": wrapf(yaw, -PI, PI), "ok": true}
	out.key = b.key_of(k, q, out.yaw)
	if out.key == "door:?" or b._occupied(out.key, q.y) or not b.spot_ok(q) or _w().player.global_position.distance_to(q) > ROW_REACH:
		out.ok = false
	if k == "floor" and b._floor_top(floori(q.x / WBuilder.GRID), floori(q.z / WBuilder.GRID)) == INF:
		var hs: Array = WBuildGrand.corners(_w(), q)
		if q.y < hs.max() - 0.3 or q.y - hs.min() > 3.2:
			out.ok = false   # the ground on the far side will not take it level
	if k == "paving":
		var hs2: Array = WBuildGrand.corners(_w(), q)
		out.pos = Vector3(q.x, (float(hs2[0]) + float(hs2[1]) + float(hs2[2]) + float(hs2[3])) * 0.25, q.z)
	return out


# ------------------------------------------------------------------ setting pieces down

## (from WBuilder.place) A click with rows on: the first marks where the row begins, the second lays it.
## True when it was the row's to handle.
func place_rows(at_plan: Dictionary) -> bool:
	if not rows or at_plan.is_empty() or not row_kind(str(at_plan.kind)) or b.moving >= 0:
		return false
	var k: String = at_plan.kind
	if _anchor.is_empty() or _anchor.kind != k:
		_anchor = at_plan.duplicate()
		_w().sfx("carve", -14, at_plan.pos, 1.3)
		_w().hud.notify("The row begins here. Aim where it ends and click to lay it. [%s] to start again." % Game.key_text("aim"))
		b._hint()
		return true
	var list: Array = row_plans(k, at_plan)
	if mirror:
		# each piece beside its mirror, so a row cut short by its makings is still in balance
		var both: Array = []
		for p in list:
			both.append(p)
			var mp := mirror_of(k, p)
			if not mp.is_empty():
				both.append(mp)
		list = both
	var n := build(k, list)
	if n > 0:
		_anchor = {}
		_clear_pool()
	b._hint()
	return true


## (from WBuilder.place) After a piece was set by hand: with balance on, its mirror is set too.
func after_place(k: String, at_plan: Dictionary) -> void:
	if not mirror or at_plan.is_empty():
		return
	var mp := mirror_of(k, at_plan)
	if mp.is_empty():
		return
	if not bool(mp.ok):
		_w().hud.notify("Its mirror across the line cannot stand there.")
		return
	build(k, [mp], true)


## Builds the placements of kind k that may stand, for all their makings at once. Returns how many were sent.
func build(k: String, list: Array, quiet := false) -> int:
	var why := WBuildTiers.why(_w(), k)
	if why != "":
		_w().hud.notify("The %s is not yet yours to build. %s." % [Items.PIECES[k].name, why])
		_w().sfx("deny", -10)
		return 0
	var good: Array = list.filter(func(p): return bool(p.ok))
	if good.is_empty():
		if not quiet:
			_w().hud.notify("Nothing in that row can stand where it would go.")
		_w().sfx("deny", -10)
		return 0
	var one: Dictionary = b.piece_cost(k)
	var wanted := good.size()
	var n := mini(wanted, affordable(one))
	if n <= 0:
		_w().hud.notify("You lack the makings for even one: %s." % Items.cost_text(one))
		_w().sfx("deny", -10)
		return 0
	good = good.slice(0, n)   # as many as the makings run to, nearest where the row began
	var total := {}
	for it in one:
		total[it] = int(one[it]) * n
	if not _w().stock_pay(total):
		_w().sfx("deny", -10)
		return 0
	var sty: String = b.style_for(k)
	for p in good:
		_w().shared("_rq_build", [Net.me(), k, p.pos, p.yaw, _w().skills.build_hp_mult(), one, sty])
	_w().award("build")
	_w().sfx("carve", -4, good[0].pos)
	if not quiet and (n > 1 or n < list.size()):
		var notes: Array = []
		if wanted < list.size():
			notes.append("%d could not stand" % (list.size() - wanted))
		if n < wanted:
			notes.append("the makings ran out %d short" % (wanted - n))
		_w().hud.notify("%d %s laid%s." % [n, _plural(Items.PIECES[k].name) if n != 1 else Items.PIECES[k].name.to_lower(), "" if notes.is_empty() else " (%s)" % ", ".join(notes)])
	return n


## How many of a piece the pack and the home's chests can pay for.
func affordable(one: Dictionary) -> int:
	var n := 1 << 30
	for it in one:
		if int(one[it]) > 0:
			n = mini(n, _w().stock_count(it) / int(one[it]))
	return 0 if n == 1 << 30 else n


static func _plural(nm: String) -> String:
	var low := nm.to_lower()
	if low.ends_with("y") and not low.ends_with("ay"):
		return low.substr(0, low.length() - 1) + "ies"
	if low.ends_with("s") or low.ends_with("ch") or low.ends_with("sh"):
		return low + "es"
	return low + "s"


func _sum_cost(kinds: Array) -> Dictionary:
	var out := {}
	for k in kinds:
		var c: Dictionary = b.piece_cost(str(k))
		for it in c:
			out[it] = int(out.get(it, 0)) + int(c[it])
	return out


## What laying the row now would cost and how many it holds ([count, cost]), for the build bar.
## [pieces that can stand, their whole cost, pieces in the row, how many the makings run to]
func row_info() -> Array:
	var good: Array = _last.filter(func(p): return bool(p.ok))
	var n := good.size()
	var all := _last.size()
	if mirror:
		for p in _last:
			var mp := mirror_of(str(_anchor.get("kind", b.kind())), p)
			if not mp.is_empty():
				all += 1
				if bool(mp.ok):
					n += 1
	var one: Dictionary = b.piece_cost(b.kind())
	var total := {}
	for it in one:
		total[it] = int(one[it]) * n
	return [n, total, all, mini(n, affordable(one))]


# ------------------------------------------------------------------ plans

func _load_local() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PLANS_FILE):
		return
	var f := FileAccess.open(PLANS_FILE, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Array:
		for p in d:
			var c := clean_plan(p)
			if not c.is_empty():
				local_plans.append(c)


func _save_local() -> void:
	var f := FileAccess.open(PLANS_FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(local_plans))


## Every plan this pilgrim may build from: the world's (the fellowship's), then their own book's not among them.
func all_plans() -> Array:
	_load_local()
	var out: Array = []
	var ids := {}
	var wp = _w().get("build_plans")
	if wp is Array:
		for p in wp:
			out.append(p)
			ids[str(p.id)] = true
	for p in local_plans:
		if not ids.has(str(p.id)):
			out.append(p)
	return out


func plan_by_id(id: String) -> Dictionary:
	for p in all_plans():
		if str(p.id) == id:
			return p
	return {}


## A plan as it may be kept: checked piece by piece, as one sent by another pilgrim may be anything.
static func clean_plan(p) -> Dictionary:
	if not p is Dictionary or not p.get("pieces") is Array:
		return {}
	var pcs: Array = []
	for e in p.pieces:
		if not e is Array or e.size() < 6 or not Items.PIECES.has(str(e[0])) or str(e[0]) in NO_PLAN:
			continue
		var v := [str(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]), str(e[5])]
		if absf(v[1]) > 120.0 or absf(v[2]) > 40.0 or absf(v[3]) > 120.0:
			continue
		pcs.append(v)
		if pcs.size() >= PLAN_MAX:
			break
	if pcs.is_empty():
		return {}
	return {"id": str(p.get("id", "")).left(24), "name": str(p.get("name", "A plan")).left(40), "by": str(p.get("by", "")).left(24), "pieces": pcs}


## The building joined to piece pid, as a plan: each piece where it stands from the building's corner of the grid
## and the foot of its lowest floor.
func make_plan(pid: int) -> Dictionary:
	var w = _w()
	var start: Vector3 = w.pieces[pid].pos
	var got := {pid: true}
	var todo: Array = [pid]
	while not todo.is_empty() and got.size() < PLAN_MAX:
		var cur: int = todo.pop_back()
		var cp: Vector3 = w.pieces[cur].pos
		for o in w.pieces:
			if got.has(o):
				continue
			var op: Vector3 = w.pieces[o].pos
			if Vector2(op.x - cp.x, op.z - cp.z).length() <= PLAN_REACH and absf(op.y - cp.y) <= 3.6 and Vector2(op.x - start.x, op.z - start.z).length() <= PLAN_SPREAD:
				got[o] = true
				todo.append(o)
				if got.size() >= PLAN_MAX:
					break
	var lo := Vector2(INF, INF)
	var foot := INF
	var any_floor := false
	for o in got:
		var pc: Dictionary = w.pieces[o]
		lo = Vector2(minf(lo.x, pc.pos.x), minf(lo.y, pc.pos.z))
		if pc.kind == "floor":
			if not any_floor or pc.pos.y < foot:
				foot = pc.pos.y
			any_floor = true
	if not any_floor:
		for o in got:
			foot = minf(foot, float(w.pieces[o].pos.y))
	var ox := floorf(lo.x / WBuilder.GRID) * WBuilder.GRID
	var oz := floorf(lo.y / WBuilder.GRID) * WBuilder.GRID
	var pcs: Array = []
	var kinds := {}
	for o in got:
		var pc: Dictionary = w.pieces[o]
		if pc.kind in NO_PLAN:
			continue
		pcs.append([pc.kind, snappedf(pc.pos.x - ox, 0.01), snappedf(pc.pos.y - foot, 0.01), snappedf(pc.pos.z - oz, 0.01), snappedf(float(pc.yaw), 0.0001), str(pc.get("style", "camp"))])
		kinds[pc.kind] = true
	var word := "hut" if pcs.size() < 12 else ("house" if pcs.size() < 40 else ("hall" if pcs.size() < 100 else "great hall"))
	var nm := "%s's %s" % [Net.my_name(), word]
	var same := 0
	for p in all_plans():
		if str(p.name).begins_with(nm):
			same += 1
	if same > 0:
		nm += " %d" % (same + 1)
	return {"id": "%d%d" % [Time.get_unix_time_from_system(), randi() % 100000], "name": nm, "by": Net.my_name(), "pieces": pcs}


func copy_aimed() -> void:
	copying = false
	var pid: int = b.aimed()
	if pid < 0:
		_w().hud.notify("Aim at a piece you have built to copy its building.")
		_w().sfx("deny", -10)
		b._hint()
		return
	var p := make_plan(pid)
	if p.pieces.is_empty():
		_w().sfx("deny", -10)
		return
	_load_local()
	local_plans.append(p)
	while local_plans.size() > 40:
		local_plans.pop_front()
	_save_local()
	_w().shared("_rq_plan_keep", [Net.me(), p])
	_w().sfx("jingle_up", -12)
	_w().hud.notify("Copied %d pieces into a plan, %s. Choose it under Plans in the build menu ([%s]) to set it down." % [p.pieces.size(), p.name, Game.key_text("pack")])
	b._hint()


## Takes up a plan to set down (from the build menu).
func take_plan(id: String) -> void:
	var p := plan_by_id(id)
	if p.is_empty():
		return
	_anchor = {}
	copying = false
	plan = p
	b.rot = 0
	_free_plan_ghost()
	b._hint()


func forget_plan(id: String) -> void:
	_load_local()
	local_plans = local_plans.filter(func(p): return str(p.id) != id)
	_save_local()
	_w().shared("_rq_plan_forget", [Net.me(), id])
	if str(plan.get("id", "")) == id:
		plan = {}
		_free_plan_ghost()


## Where each piece of the plan in hand would go with its corner at the square aimed at: [{kind, pos, yaw, key, ok,
## style}]. Turned by [R] a quarter at a time about that corner; raised so that no floor of its ground storey is
## under the ground (the rest stand on posts, as floors do over falling ground).
func plan_spots(at_over = null) -> Array:
	var at: Vector3 = at_over if at_over is Vector3 else b.aim_point()
	var ox := floorf(at.x / WBuilder.GRID) * WBuilder.GRID
	var oz := floorf(at.z / WBuilder.GRID) * WBuilder.GRID
	var th: float = PI * 0.5 * float(b.rot % 4)
	var c := cos(th)
	var s := sin(th)
	var rel: Array = []
	for e in plan.pieces:
		var x := float(e[1])
		var z := float(e[3])
		rel.append([str(e[0]), Vector3(x * c + z * s, float(e[2]), -x * s + z * c), float(e[4]) + th, str(e[5])])
	var foot := -INF
	for r in rel:
		if r[0] == "floor" and (r[1] as Vector3).y < 0.5:
			var hs: Array = WBuildGrand.corners(_w(), Vector3(ox, 0, oz) + r[1])
			foot = maxf(foot, float(hs.max()) - (r[1] as Vector3).y)
	if foot == -INF:
		foot = _w().terrain.height_at(at.x, at.z)
	foot = ceilf(foot * 4.0) / 4.0
	var out: Array = []
	var me: Vector3 = _w().player.global_position
	for r in rel:
		var pos := Vector3(ox, foot, oz) + (r[1] as Vector3)
		var yaw := wrapf(float(r[2]), -PI, PI)
		var k: String = r[0]
		var key: String = b.key_of(k, pos, yaw)
		var ok: bool = WBuildTiers.open(_w(), k) and b.spot_ok(pos) and not b._occupied(key, pos.y) and me.distance_to(pos) < 70.0
		var sty: String = r[3] if WBuildStyles.takes(k) and WBuildStyles.learned(_w(), r[3]) else "camp"
		out.append({"kind": k, "pos": pos, "yaw": yaw, "key": key, "ok": ok, "style": sty, "door": k == "door"})
	return out


## (from WBuilder._process) The plan in hand as one ghost where it would go.
func show_plan() -> void:
	_plan_spots = plan_spots()
	var gk := "%s|%d" % [plan.id, b.rot % 4]
	if _plan_ghost_key != gk or not is_instance_valid(_plan_ghost):
		_free_plan_ghost()
		_plan_ghost = Node3D.new()
		_plan_ghost.top_level = true
		add_child(_plan_ghost)
		_plan_ghost_key = gk
		for i in _plan_spots.size():
			var sp: Dictionary = _plan_spots[i]
			var g: Node3D = b._make(sp.kind, true, 0, true, sp.style)
			_plan_ghost.add_child(g)
	if _plan_spots.is_empty():
		return
	# the ghost's own frame is the first piece's spot: each child stands where it would, from there
	var o: Vector3 = _plan_spots[0].pos
	_plan_ghost.global_position = o
	var afford: bool = _w().stock_has_all(plan_cost())
	for i in mini(_plan_spots.size(), _plan_ghost.get_child_count()):
		var g: Node3D = _plan_ghost.get_child(i)
		var sp: Dictionary = _plan_spots[i]
		g.position = (sp.pos as Vector3) - o
		g.rotation = Vector3(0, sp.yaw, 0)
		WBuildGrand.settle(_w(), g, sp.kind, sp.pos)
		var good: bool = bool(sp.ok) and afford
		for mi in g.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = b._ok_m if good else b._bad_m


func _free_plan_ghost() -> void:
	if is_instance_valid(_plan_ghost):
		_plan_ghost.queue_free()
	_plan_ghost = null
	_plan_ghost_key = ""


## What setting down the plan in hand costs this pilgrim: every piece that may stand.
func plan_cost() -> Dictionary:
	var kinds: Array = []
	for sp in _plan_spots:
		if bool(sp.ok):
			kinds.append(sp.kind)
	return _sum_cost(kinds)


## [pieces of the plan in hand that can stand where it is aimed, pieces in it]
func plan_fit() -> Array:
	return [_plan_spots.filter(func(sp): return bool(sp.ok)).size(), _plan_spots.size()]


## (from WBuilder.place) Sets the plan in hand down, piece by piece in the order it goes up. What cannot stand
## (the ground or other building in its way, a piece not yet open) is left out; most of it must stand, or none.
func place_plan(at_over = null) -> void:
	if _plan_spots.is_empty() or at_over is Vector3:
		_plan_spots = plan_spots(at_over)
	var good: Array = _plan_spots.filter(func(sp): return bool(sp.ok))
	if good.size() * 2 < _plan_spots.size() or good.is_empty():
		_w().hud.notify("Too much of the plan cannot stand here: other building or a town is in its way.")
		_w().sfx("deny", -10)
		return
	var total := plan_cost()
	if not _w().stock_pay(total):
		_w().hud.notify("You lack the makings for the plan: %s." % Items.cost_text(total))
		_w().sfx("deny", -10)
		return
	good.sort_custom(func(a, c):
		var ra := int(ORDER.get(a.kind, 1 if a.kind in WBuilder.EDGE_KINDS or a.kind in WBuildGrand.POSTS else 6))
		var rc := int(ORDER.get(c.kind, 1 if c.kind in WBuilder.EDGE_KINDS or c.kind in WBuildGrand.POSTS else 6))
		if absf(float(a.pos.y) - float(c.pos.y)) > 1.0:
			return float(a.pos.y) < float(c.pos.y)
		return ra < rc)
	for sp in good:
		_w().shared("_rq_build", [Net.me(), sp.kind, sp.pos, sp.yaw, _w().skills.build_hp_mult(), b.piece_cost(sp.kind), sp.style])
	_w().award("build")
	_w().sfx("carve", -2, good[0].pos)
	_w().hud.notify("%s goes up: %d pieces%s." % [plan.name, good.size(), "" if good.size() == _plan_spots.size() else " (%d left out)" % (_plan_spots.size() - good.size())])
	plan = {}
	_free_plan_ghost()
	b._hint()
