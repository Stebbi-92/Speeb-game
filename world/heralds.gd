class_name WHeralds
extends RefCounted
## The Ninth's Keepers (0.39): when the seventh fire takes, the Mouth sends out its heralds. They are the three
## keepers of the ninth beacon that it swallowed with the tower, bowl and all, worn now with their own faces and
## a cold lamp of the Mouth's at the breast, walking the three Far Shores to call the forms up against the last
## bowls. Each walks one shore round its shrine-bowl, standing at one of the shore's places within ROUND of the bowl
## and moving on to another every ROAM_DAYS dawns (by the world's seed and the day, the same on every machine); a thin
## white light stands over where each is. Come near
## and it rises with a few of the shore's forms; put down, it drops its brass name-plate, and stays down
## (tale_felled_<id>, as the near isles' beasts).
## Brynja the skald of Hearthholm keeps names (WQuests "keeper_<land>"): each plate is brought to her at Hearthholm
## and hung on the name-post by her door (Stefan, 26 December: handed in where the tale was given). With all three in
## she goes south to Gallowmere, where their names were cut out of the books, and stands at the warden's gate (SOUTH)
## with the post beside her. There she tells the Lay of the Ninth,
## and stands on the lip of the Mouth to speak the keepers' names while the ninth flame is kept (WMouth: the flame
## bears one more smother). After the ninth she goes home.
## Nothing here is saved but the world's flags, so an older world gets them as it is.

const FIRES := 7          ## they walk once this many fires have burned
const ROAM_DAYS := 2      ## each moves on to another place of its shore this often
const NEAR := 70.0        ## it rises when one of the fellowship comes this near where it stands
const LEAVE := 180.0      ## up, with nobody this near it, it goes back to walking
const RISE_AGAIN := 25.0
const ROUND := 700.0      ## how far from its shore's shrine-bowl a herald walks
const ROUND_MIN := 4      ## fewer of the shore's places than this so near the bowl: it walks the whole shore
const LIP_FLAG := "brynja_lip"   ## Brynja has gone ahead to the lip (the Lay of the Ninth told)
const SKALD := "brynja"
const SOUTH := "gallowmere"      ## where she goes with the keepers' names
const KEEPER_TALES := ["keeper_frost", "keeper_sun", "keeper_steppe"]

## id -> the shore it walks, its name, the form it is made from (scripts/enemy.gd VARIANTS), its plate, the forms
## that walk with it, and what is told as it rises and as it falls
const HERALDS := {
	"herald_frost": {"land": "frost", "name": "Ebbe the Bell-Keeper", "plate": "plate_ebbe", "tale": "keeper_frost",
		"crew": ["rime_walker", "raven_mask"],
		"wake": "A man in an Order keeper's grey stands among the stones with a hand-bell, and rings it once. Every form on the lava lifts its head. He wears his own face, and a lamp of the Mouth's burns cold at his breast. He was the ninth beacon's bell-keeper. He does not know you.",
		"fell": "The bell drops out of his hand and does not ring. For a moment he looks at you the way a man looks at a stranger who has done him a kindness. Then there is only a brass name-plate on the stones."},
	"herald_sun": {"land": "sun", "name": "Mother Saltire the Oil-Keeper", "plate": "plate_saltire", "tale": "keeper_sun",
		"crew": ["dust_choir", "canyon_strider"],
		"wake": "An old woman in a keeper's apron walks the sand, pouring oil that is not there from a jar that is not there. A lamp of the Mouth's burns white at her breast. Where she pours, the dust stands up and sings. She was the ninth beacon's oil-keeper.",
		"fell": "The jar falls and breaks, and real oil runs out of it, yellow and smoky, into the sand. She sits down beside it as if she were tired. Then there is only a brass name-plate in the oil."},
	"herald_steppe": {"land": "steppe", "name": "Ottilie the Lamp-Keeper", "plate": "plate_ottilie", "tale": "keeper_steppe",
		"crew": ["grass_stalker", "herd_ghost"],
		"wake": "A keeper with a long lamp-hook walks the grass, lighting lamps that are not there. Each one she touches goes out black, and the grass lies down round it. A lamp of the Mouth's burns at her throat. She lit the ninth beacon every night for thirty years.",
		"fell": "The hook falls into the grass. She looks up at the sky the way a lamplighter does at dusk, to see if it is time. Then there is only a brass name-plate in the grass."},
}

var w
var beasts := {}        ## (host) id -> the one up now
var _rise_cd := {}
var _marks := {}        ## (every machine) id -> [the white light over it, where]
var _post: Node3D       ## (every machine) the name-post by Brynja's door, with the plates hung on it
var _hung := -1
var _t := 0.0
var _south := false
var _home := {}         ## (every machine) where she stood at Hearthholm: {pos, yaw}


func _init(world) -> void:
	w = world


static func of(id: String) -> Dictionary:
	return HERALDS.get(id, {})


## Whether the heralds walk yet.
func out() -> bool:
	return w.has_method("most_lit") and w.most_lit() >= FIRES


func felled(id: String) -> bool:
	return w.flags.has("tale_felled_" + id)


## The places of a shore a herald may stand at, in the world's order: those round its shrine-bowl (the whole shore
## where too few are near it).
func _places(land: String) -> Array:
	var out_: Array = []
	for r in w.ruins:
		if str(r.get("far", "")) == land and not r.has("rare"):
			out_.append(Vector2(r.pos.x, r.pos.z))
	var bowl := Vector2.INF
	for sb in w.shrine_bowls:
		if str(sb.land) == land:
			bowl = Vector2(sb.pos.x, sb.pos.z)
	if bowl != Vector2.INF:
		var near: Array = out_.filter(func(q): return (q as Vector2).distance_to(bowl) < ROUND)
		if near.size() >= ROUND_MIN:
			return near
	return out_


## Where it stands now (Vector2), or Vector2.INF on a world without its shore: one of its shore's places,
## by the world's seed and the day, the same on every machine.
func spot(id: String) -> Vector2:
	var hd := of(id)
	if hd.is_empty():
		return Vector2.INF
	var pl := _places(str(hd.land))
	if pl.is_empty():
		return Vector2.INF
	var k := absi(hash("%s:%d:%d" % [id, int(w.world_seed), int(w.day) / ROAM_DAYS]))
	var c: Vector2 = pl[k % pl.size()]
	# A little off the place's middle, on its side away from the shore's heart
	return c + Vector2.from_angle(float(k % 360) * PI / 180.0) * 9.0


## Whether this world has each one's shore.
func ready_for(id: String) -> bool:
	return spot(id) != Vector2.INF


# ------------------------------------------------------------------ the host

func host_tick(delta: float) -> void:
	if not Net.authority() or not out():
		return
	for b in _rise_cd.keys():
		_rise_cd[b] = float(_rise_cd[b]) - delta
	for b in HERALDS:
		var e = beasts.get(b)
		if e != null:
			if not is_instance_valid(e):
				beasts.erase(b)
				_rise_cd[b] = RISE_AGAIN
			elif not e.is_alive():
				beasts.erase(b)
				if bool(e.get_meta("fell_slain", false)):
					var at: Vector3 = e.global_position
					w.shared("_rq_satchel", [Net.me(), at + Vector3(-0.6, 0.2, 0), [[str(HERALDS[b].plate), 1], ["salt", 40], ["fittings_rare", 1]], false, "", true])   # kept: its name-plate is wanted, even before the tale is taken
					w.shared("_w_tale_felled", [b])
				else:
					_rise_cd[b] = RISE_AGAIN
			elif not w.targets().any(func(t): return (t as Node3D).global_position.distance_to(e.global_position) < LEAVE):
				e.die(false)   # nobody about: it goes back to walking its shore
			continue
		if felled(b) or float(_rise_cd.get(b, 0.0)) > 0.0:
			continue
		var c := spot(b)
		if c == Vector2.INF:
			continue
		if not w.targets().any(func(t): return Vector2((t as Node3D).global_position.x, (t as Node3D).global_position.z).distance_to(c) < NEAR):
			continue
		rise(b)


## The host: a herald comes up where it stands, with a few of its shore's forms.
func rise(b: String):
	var c := spot(b)
	if c == Vector2.INF:
		return null
	w._own_champion = true   # a herald is made for its shore already: never one of the land's chance champions as well
	var e = w.spawn_at(b, w.gpos(c) + Vector3(0, 0.8, 0))
	w._own_champion = false
	if e == null:
		return null
	w.crowd_great(e)
	e.set_meta("raid", true)
	e.set_meta("tale", b)
	beasts[b] = e
	for f in HERALDS[b].crew:
		var m = w._spawn_near(str(f), w.gpos(c), 4.0, 10.0, true)
		if m:
			m.set_meta("raid", true)
	w.shared("_w_tale_rise", [b])
	return e


# ------------------------------------------------------------------ every machine

## What is told as one rises, to those near.
func on_rise(b: String) -> void:
	if Net.dedicated or w.player == null or not HERALDS.has(b):
		return
	var c := spot(b)
	if c == Vector2.INF or Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(c) > 160.0:
		return
	w.hud.alert_banner(str(HERALDS[b].name), "A Keeper of the Ninth")
	w.sfx("bell", -4, w.gpos(c), 0.45)
	w.hud.say(str(HERALDS[b].wake), 9.0)


## What is told as one falls (the flag and the tale are moved on by WIsleFolk.on_felled).
func on_felled(b: String) -> void:
	if Net.dedicated or w.player == null or not HERALDS.has(b):
		return
	_refresh_marks()
	var c := spot(b)
	if c != Vector2.INF and Vector2(w.player.global_position.x, w.player.global_position.z).distance_to(c) < 200.0:
		w.hud.say(str(HERALDS[b].fell) + "\n\nBrynja the skald of Hearthholm keeps names.", 9.0)


## Now and then: the white light over each that still walks, where Brynja stands, and the plates on her post.
func local_tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.0
	_refresh_marks()
	var s := south()
	if s != _south:
		_move_skald(s)
	_refresh_post()


## Whether Brynja is at Gallowmere: every one of her tales of the keepers told (the plates all home), and the
## ninth not yet lit.
func south() -> bool:
	if w.flags.has("done_main") or w.quests == null:
		return false
	for sid in KEEPER_TALES:
		if not w.flags.has("done_" + sid):
			return false
	return true


## Whether the post stays at Gallowmere though she has gone home: the keepers' names left at Corvin's gate (the Lay of
## the Ninth's choice, "names_gallowmere"). Otherwise it stands by her, wherever she is.
func post_stays() -> bool:
	return w.flags.has("names_gallowmere") and not south()


## Where she stands at Gallowmere: by the warden's gate, on firm ground clear of its people.
func south_pos() -> Vector2:
	var c: Vector2 = WPlaces.spos(SOUTH)
	var corvin: Vector2 = c
	if w.people.has("corvin"):
		corvin = Vector2(w.people.corvin.pos.x, w.people.corvin.pos.z)
	for k in 16:
		var q := corvin + Vector2.from_angle(PI * 0.25 + k * TAU / 16.0) * 5.5
		if w.terrain.normal_at(q.x, q.y).y < 0.85:
			continue
		if w.people.keys().any(func(pid): return pid != SKALD and Vector2(w.people[pid].pos.x, w.people[pid].pos.z).distance_to(q) < 3.0):
			continue
		return q
	return corvin + Vector2(4.0, 4.0)


func _move_skald(s: bool) -> void:
	_south = s
	var e: Dictionary = w.people.get(SKALD, {})
	if e.is_empty() or not is_instance_valid(e.node):
		return
	if _home.is_empty():
		_home = {"pos": e.pos, "yaw": e.yaw}
	var p: Vector3 = _home.pos
	var yaw: float = _home.yaw
	if s:
		p = w.gpos(south_pos())
		yaw = w.yaw_to(p, w.gpos(WPlaces.spos(SOUTH)))
	e.node.global_position = p
	e.node.rotation.y = yaw
	e.pos = p
	e.yaw = yaw
	if e.has("label") and is_instance_valid(e.label):
		e.label.global_position = p + Vector3(0, 2.25, 0)
	_hung = -1   # her post goes with her
	w.quests.refresh_hud()


func _refresh_marks() -> void:
	if Net.dedicated:
		return
	for b in HERALDS:
		var want := out() and not felled(b)
		var c := spot(b) if want else Vector2.INF
		var m: Array = _marks.get(b, [])
		if not m.is_empty() and (c == Vector2.INF or (m[1] as Vector2) != c):
			if is_instance_valid(m[0]):
				m[0].queue_free()
			_marks.erase(b)
			m = []
		if c != Vector2.INF and m.is_empty():
			var col := Wasteland.landmark_column(Color(0.85, 0.92, 1.0, 0.2), 140.0, 0.5, true)
			w.add_child(col)
			col.global_position = w.gpos(c) + Vector3(0, 70.0, 0)
			_marks[b] = [col, c]


## The name-post by Brynja's door at Hearthholm, with a plate and a small lamp for each keeper named there.
func _refresh_post() -> void:
	if Net.dedicated or not w.people.has(SKALD):
		return
	var n := 0
	for b in HERALDS:
		if w.flags.has("done_" + str(HERALDS[b].tale)):
			n += 1
	var key := n * 2 + (1 if post_stays() else 0)
	if key == _hung:
		return
	_hung = key
	if is_instance_valid(_post):
		_post.queue_free()
	if n == 0:
		return
	var bp: Vector3 = w.people.brynja.pos
	var yaw := float(w.people.brynja.yaw)
	if post_stays():
		# Left at Corvin's gate when she went home (the Lay's choice): where she stood in Gallowmere
		bp = w.gpos(south_pos())
		yaw = w.yaw_to(bp, w.gpos(WPlaces.spos(SOUTH)))
	_post = Node3D.new()
	w.add_child(_post)
	var side := Vector3(1.0, 0, 0).rotated(Vector3.UP, yaw)
	_post.global_position = bp + side * 2.2
	_post.rotation.y = yaw
	var wood: StandardMaterial3D = w.mat(Color(0.3, 0.22, 0.16), 0.9)
	var brass: StandardMaterial3D = w.mat(Color(0.78, 0.62, 0.3), 0.35, 0.1, 0.25, 0.7)
	w._add(_post, w.cyl(Vector3.ZERO, 0.12, 2.6, wood, true), Vector3(0, 1.3, 0))
	w._add(_post, w.box(Vector3.ZERO, Vector3(1.2, 0.1, 0.1), wood, false), Vector3(0, 2.4, 0))
	for k in n:
		w._add(_post, w.box(Vector3.ZERO, Vector3(0.32, 0.22, 0.03), brass, false), Vector3(0, 0.9 + k * 0.42, 0.14))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.85, 0.92, 1.0)
	lamp.light_energy = 0.5 + 0.4 * n
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.2, 0.3)
	_post.add_child(lamp)
	var lbl: Label3D = w.label3d("The Keepers' Names (%d / 3)" % n, Vector3.ZERO, 0.22, Color(0.9, 0.85, 0.7), 0.0, true)
	w._add(_post, lbl, Vector3(0, 2.8, 0))
	lbl.visibility_range_end = 16.0
