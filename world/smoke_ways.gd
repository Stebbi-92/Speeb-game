class_name WSmokeWays
extends Node
## What smoke does beyond steadying the hands. A side path only: nothing on the road needs any of it.
## - Leaves of every land, each with its own way; two hung together on a rack make a blend, and a blend
##   rolled at a bench makes your house cigarettes under a brand name you choose. Sold or given in a town,
##   your brand is stocked there in time, and the caravans carry it on to other towns.
## - A smoke sign friends see from far off; rings blown in still air (Speeb loves a round one); stubs left
##   where you smoked, that friends come upon; one cigarette passed round a circle of friends.
## - A smoke break by a fire tells the day back to you, then turns you toward the next dark beacon.
## - Now and then a shape of the Nine shows in the smoke for a moment, each under its own signs.
## - The man in the coat keeps count of the smokes you gave him.

var w

# ------------------------------------------------------------------ leaves

## The leaf each kind is rolled from; the kinds of leaf a blend can be made of.
const LEAVES := {"ash_leaf": "cigarettes", "salt_leaf": "cig_salt", "ember_leaf": "cig_ember", "cured_leaf": "cig_fine",
	"rust_leaf": "cig_rust", "hollow_leaf": "cig_hollow", "basalt_leaf": "cig_basalt", "tar_leaf": "cig_tar"}
## The wild leaf of each land, found with a blow at one kind of node there: [node kind, leaf, chance]
const LAND_LEAF := {"dunes": ["scrap", "rust_leaf", 0.15], "salt": ["salt", "salt_leaf", 0.15], "forest": ["tree", "hollow_leaf", 0.12],
	"basalt": ["rock", "basalt_leaf", 0.15], "marsh": ["herb", "tar_leaf", 0.3]}
## What each way of a leaf means, for the journal and the blend's name card.
const TRAIT_WORDS := {"dry": "catches at the first strike", "kind": "shared, its calm goes twice as far",
	"steady": "holds in wind and rain", "thick": "thick smoke: rings hold, signs stand long"}

# ------------------------------------------------------------------ brands

const SOLD_TO_STOCK := 4       ## house cigarettes sold or given in a town before its trader stocks them
const SPREAD_CHANCE := 0.3     ## each dawn, a stocked brand's chance to travel on to one more town
var brands := {}               ## key -> {name, leaves: [a, b], towns: {town: true}, sold: {town: n}}

# ------------------------------------------------------------------ signs, stubs, rings

const SIGN_SECS := 60.0
const STUB_DAYS := 3
const STUBS_MAX := 160
var signs: Array = []          ## [pos, colour, until (ms), label, node]
var stubs: Array = []          ## [pos, who, label, day]
var _stub_nodes := {}          ## index key "x:z" -> mesh, the ones drawn near you
var _stubs_seen := {}          ## "x:z" -> true: a friend's stub already told of
var _stub_t := 0.0
var _stub_drawn_at := Vector3.INF
var ring_until := 0            ## a ring waiting to be blown, until this tick (ms)

const RING_VERSES := [
	"\"Speeb drew no line that was not closed.\" (Book of Speeb, Circles 1:4)",
	"\"What is round has no corner to hide in.\" (Book of Speeb, Circles 3:2)",
	"\"He blinked once, and the blink was a perfect ring.\" (Book of Speeb, Origins 1:9)",
	"\"Balance is a circle that does not wobble.\" (Book of Speeb, Scales 2:6)",
	"\"The careful breath is a prayer that asks for nothing.\" (Book of Speeb, Silence 4:1)",
	"\"Symmetry is the only gift He keeps.\" (Book of Speeb, Circles 5:5)",
]

# ------------------------------------------------------------------ the day, told back

var today := {}                ## kills, falls, found, lit, walked, held
var _last_pos := Vector3.INF
var _told_break := false
var _tell_t := -1.0
var _tell_lines: Array = []

# ------------------------------------------------------------------ the Nine in the smoke

const NINE_ORDER := ["speebbang", "emospeeb", "speebchef", "speebyeet", "glitchspeeb", "speebsnek", "floofspeeb", "runespeeb", "chillspeeb"]
var _nine_t := 8.0
var _lit_times: Array = []     ## world hours of the last few lights
var _last_kill := -100000      ## tick of your last kill (ms)
var _break_clock := -1.0       ## the clock when a break began (for the turn of midnight)
var _midnight_on_break := false

# ------------------------------------------------------------------ passed round

const PASS_HOLD := 12.0        ## seconds each holds it before it goes on
const PASS_CALM := 30.0
var holding := {}              ## while you hold a passed one: {ring, t, by}


func setup(world) -> WSmokeWays:
	w = world
	name = "SmokeWays"
	_new_day()
	return self


# ================================================================== the kinds of smoke

## What a kind of cigarette does: {burn, power, linger, traits, short, label}.
func spec_of(id: String) -> Dictionary:
	if id.begins_with("loose:"):
		var s := spec_of(id.substr(6)).duplicate()
		s.burn = float(s.get("burn", 1.0)) * 0.7
		s.short = "a loose one"
		return s
	if id == "cig_house":
		var mine: Array = w.smoke_stats.get("blend", [])
		var s2 := blend_spec(mine)
		s2.short = "a %s" % brand_name()
		s2.label = brand_name()
		return s2
	if id.begins_with("brand:"):
		var b: Dictionary = brands.get(id.substr(6), {})
		var s3 := blend_spec(b.get("leaves", []))
		s3.short = "a %s" % str(b.get("name", "branded one"))
		s3.label = str(b.get("name", "a branded one"))
		return s3
	var base: Dictionary = w.CIGS.get(id, w.CIGS.cigarettes).duplicate()
	if not base.has("traits"):
		base.traits = []
	base.label = Items.iname(id).trim_suffix(" Cigarettes").trim_suffix("s")
	return base


## Two leaves' ways at once: the longer burn of the two, the stronger calm, the longer linger, and both
## leaves' own ways.
func blend_spec(leaves: Array) -> Dictionary:
	if leaves.size() != 2:
		var plain: Dictionary = w.CIGS.cigarettes.duplicate()
		plain.traits = []
		return plain
	var a: Dictionary = w.CIGS.get(LEAVES.get(leaves[0], "cigarettes"), w.CIGS.cigarettes)
	var b: Dictionary = w.CIGS.get(LEAVES.get(leaves[1], "cigarettes"), w.CIGS.cigarettes)
	var tr: Array = (a.get("traits", []) as Array).duplicate()
	for t in b.get("traits", []):
		if not t in tr:
			tr.append(t)
	return {"burn": maxf(float(a.burn), float(b.burn)), "power": maxf(float(a.power), float(b.power)), "linger": maxf(float(a.linger), float(b.linger)), "traits": tr}


func has_trait(spec: Dictionary, t: String) -> bool:
	return t in spec.get("traits", [])


## The wild leaf of the land a node stands in, now and then (see LAND_LEAF).
func land_leaf(kind: String, land: String, rr: RandomNumberGenerator) -> Array:
	var ll: Array = LAND_LEAF.get(land, [])
	if not ll.is_empty() and ll[0] == kind and rr.randf() < float(ll[2]):
		return [ll[1], 1]
	return []


# ================================================================== your blend and its brand

func my_key() -> String:
	if not w.smoke_stats.has("brand_key"):
		w.smoke_stats["brand_key"] = "%08x" % (randi() & 0x7fffffff)
	return str(w.smoke_stats.brand_key)


func brand_name() -> String:
	var n := str(w.smoke_stats.get("brand", ""))
	return n if n != "" else "House Blend"


## A blend taken down from a rack becomes your house blend (the leaves it was made of).
func blend_made(a: String, b: String) -> void:
	w.smoke_stats["blend"] = [a, b]
	_house_item()
	announce()
	var ways: Array = blend_spec([a, b]).traits.map(func(t): return TRAIT_WORDS.get(t, t))
	w.hud.notify("Your own blend: %s and %s.%s" % [Items.iname(a), Items.iname(b), (" It " + ", and ".join(ways) + ".") if not ways.is_empty() else ""])
	if str(w.smoke_stats.get("brand", "")) == "" and is_instance_valid(w.ui):
		w.ui.open_brand()


## Gives your blend a brand name: it goes on your packs, and on the traders' shelves where it is sold.
func set_brand(n: String) -> void:
	n = n.strip_edges().replace("\n", " ").substr(0, 24)
	if n == "":
		return
	w.smoke_stats["brand"] = n
	_house_item()
	announce()


## Your house cigarettes show your brand's name in your pack.
func _house_item() -> void:
	var it: Dictionary = Items.DB.cig_house.duplicate()
	it.name = "%s Cigarettes" % brand_name()
	var bl: Array = w.smoke_stats.get("blend", [])
	if bl.size() == 2:
		it.text = "Your own blend of %s and %s, rolled under your own brand." % [Items.iname(bl[0]), Items.iname(bl[1])]
	Items.dyn["cig_house"] = it


## Tells the fellowship of your brand (on naming it, making a blend, and coming into a world).
func announce() -> void:
	if w.smoke_stats.get("blend", []).size() != 2:
		return
	w.shared("_w_brand", [Net.me(), my_key(), brand_name(), w.smoke_stats.blend])


func set_brand_entry(key: String, nm: String, leaves: Array) -> void:
	var b: Dictionary = brands.get(key, {"towns": {}, "sold": {}})
	b.name = nm
	b.leaves = leaves
	brands[key] = b
	_brand_item(key)


func _brand_item(key: String) -> void:
	var b: Dictionary = brands[key]
	var it: Dictionary = Items.DB.cig_house.duplicate()
	it.name = "%s Cigarettes" % str(b.name)
	var lv: Array = b.get("leaves", [])
	it.text = "A brand of the waste: %s and %s. Some pilgrim's own blend, carried from town to town." % [Items.iname(lv[0]), Items.iname(lv[1])] if lv.size() == 2 else "A brand of the waste."
	it.pack = Color.from_hsv(float(hash(key) % 1000) / 1000.0, 0.45, 0.45)
	Items.dyn["brand:" + key] = it


## Your own cigarettes (or your brand bought back) sold or given in a town: the town remembers.
func on_spread(id: String, n: int, town: String) -> void:
	if town == "" or n <= 0:
		return
	if id == "cig_house" or id == "brand:" + my_key():
		announce()
		w.shared("_rq_brand_sold", [Net.me(), my_key(), town, n])


## (host) A town took some of a brand; enough, and its trader stocks it.
func brand_sold(key: String, town: String, n: int) -> void:
	if not brands.has(key):
		return
	var b: Dictionary = brands[key]
	b.sold[town] = int(b.sold.get(town, 0)) + n
	if int(b.sold[town]) >= SOLD_TO_STOCK and not b.towns.has(town):
		b.towns[town] = true
		w.shared("_w_brand_towns", [key, b.towns, town])


## (host) At dawn, a stocked brand may travel on with the caravans to the nearest town without it.
func spread_at_dawn() -> void:
	for key in brands:
		var b: Dictionary = brands[key]
		if b.towns.is_empty() or randf() > SPREAD_CHANCE:
			continue
		var best := ""
		var bd := INF
		for k in WPlaces.SETTLEMENTS:
			if b.towns.has(k):
				continue
			for t in b.towns:
				if not WPlaces.SETTLEMENTS.has(t):
					continue
				var d := WPlaces.spos(k).distance_to(WPlaces.spos(t))
				if d < bd:
					bd = d
					best = k
		if best != "":
			var towns: Dictionary = b.towns.duplicate()
			towns[best] = true
			w.shared("_w_brand_towns", [key, towns, best])


func brand_towns(key: String, towns: Dictionary, newest: String) -> void:
	if not brands.has(key):
		return
	brands[key].towns = towns
	if key == my_key() and WPlaces.SETTLEMENTS.has(newest) and not Net.dedicated:
		var how := "The trader at %s stocks %s now." if towns.size() <= 1 else "Word from the road: the caravans have carried %s to %s."
		if towns.size() <= 1:
			w.hud.notify(how % [WPlaces.SETTLEMENTS[newest].name, brand_name()])
		else:
			w.hud.notify(how % [brand_name(), WPlaces.SETTLEMENTS[newest].name])


## The brands a town's trader carries.
func stocked_at(town: String) -> Array:
	var out: Array = []
	for key in brands:
		if brands[key].towns.has(town):
			out.append("brand:" + key)
	return out


# ================================================================== a smoke sign

func sign_colour(spec: Dictionary) -> Color:
	if has_trait(spec, "thick"):
		return Color(0.12, 0.11, 0.1, 0.5)
	if float(spec.get("power", 1.0)) >= 1.5:
		return Color(0.85, 0.32, 0.2, 0.45)
	if float(spec.get("burn", 1.0)) >= 1.5:
		return Color(0.6, 0.7, 0.8, 0.45)
	return Color(0.86, 0.85, 0.82, 0.42)


## Sends up the rest of the cigarette as a tall column friends see from far off.
func send_sign() -> bool:
	if not w.smoking_lit():
		return false
	var spec: Dictionary = w.smoking.spec
	var secs := SIGN_SECS * (2.0 if has_trait(spec, "thick") else 1.0)
	var p: Vector3 = w.player.global_position
	w.smoking.left = 0.0   # all of it goes up in the sign: no stub
	w.smoking.put_out()
	w.shared("_w_smoke_sign", [Net.me(), p, sign_colour(spec), secs])
	return true


func add_sign(by: int, at: Vector3, c: Color, secs: float) -> void:
	if Net.dedicated:
		return
	var col := Wasteland.landmark_column(c, 70.0, 1.1)
	w.add_child(col)
	col.global_position = at + Vector3(0, 35.0, 0)
	var label := "Your sign" if by == Net.me() else "%s's sign" % Net.name_of(by)
	signs.append([at, Color(c.r, c.g, c.b, 0.95).lightened(0.2), Time.get_ticks_msec() + int(secs * 1000.0), label, col])
	if by == Net.me():
		w.hud.notify("You send up a smoke sign. Your friends will see it a long way off.")
	elif is_instance_valid(w.player):
		var me: Vector3 = w.player.global_position
		w.hud.notify("%s sends up a smoke sign, %d m to the %s." % [Net.name_of(by), int(me.distance_to(at)), WPlaces.dir_word(Vector2(me.x, me.z), Vector2(at.x, at.z))])


## The signs standing now, for the compass: [pos, colour, size, label].
func compass_marks() -> Array:
	var out: Array = []
	for s in signs:
		out.append([s[0], s[1], 6.5, s[3]])
	return out


# ================================================================== stubs

## Your cigarette is done: the stub stays where it fell, a few days.
func drop_stub(at: Vector3, spec: Dictionary) -> void:
	w.shared("_w_stub", [Net.me(), at, str(spec.get("label", ""))])


func add_stub(by: int, at: Vector3, label: String) -> void:
	stubs.append([at, Net.name_of(by), label, int(w.day)])
	while stubs.size() > STUBS_MAX:
		stubs.pop_front()
	_stub_drawn_at = Vector3.INF


## Stubs older than a few days are gone (the wind, the ash).
func old_stubs() -> void:
	stubs = stubs.filter(func(s): return int(w.day) - int(s[3]) < STUB_DAYS)
	_stub_drawn_at = Vector3.INF


static func _stub_key(p: Vector3) -> String:
	return "%d:%d" % [int(p.x * 4.0), int(p.z * 4.0)]


func _stubs_tick() -> void:
	var me: Vector3 = w.player.global_position
	var my_name := Net.name_of(Net.me())
	# A friend's stub close by, told of once
	for s in stubs:
		var p: Vector3 = s[0]
		if str(s[1]) == my_name or Vector2(p.x - me.x, p.z - me.z).length() > 2.5:
			continue
		var k := _stub_key(p)
		if _stubs_seen.has(k):
			continue
		_stubs_seen[k] = true
		var age := int(w.day) - int(s[3])
		var when := "Fresh." if age <= 0 else ("A day old." if age == 1 else "%d days old." % age)
		var what := (", %s" % s[2]) if str(s[2]) != "" else ""
		w.hud.notify("A stub in the dust: %s's%s. %s" % [s[1], what, when])
	# The ones near enough to see are drawn, the rest not
	if _stub_drawn_at != Vector3.INF and _stub_drawn_at.distance_to(me) < 12.0:
		return
	_stub_drawn_at = me
	var want := {}
	for s in stubs:
		if (s[0] as Vector3).distance_to(me) < 70.0:
			want[_stub_key(s[0])] = s[0]
	for k in _stub_nodes.keys():
		if not want.has(k):
			if is_instance_valid(_stub_nodes[k]):
				_stub_nodes[k].queue_free()
			_stub_nodes.erase(k)
	for k in want:
		if _stub_nodes.has(k):
			continue
		var m := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.0045
		bm.bottom_radius = 0.0045
		bm.height = 0.025
		bm.radial_segments = 6
		bm.rings = 1
		m.mesh = bm
		m.material_override = _stub_mat()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(m)
		var p: Vector3 = want[k]
		m.global_position = p
		m.rotation = Vector3(PI * 0.5, float(hash(k) % 628) / 100.0, 0)
		_stub_nodes[k] = m


var _smat: StandardMaterial3D
func _stub_mat() -> StandardMaterial3D:
	if _smat == null:
		_smat = StandardMaterial3D.new()
		_smat.albedo_color = Color(0.8, 0.6, 0.38)
		_smat.roughness = 1.0
	return _smat


# ================================================================== rings

## Ready a ring: tap the smoke key as the end glows brightest on your next draw.
func ready_ring() -> void:
	if not w.smoking_lit():
		return
	ring_until = Time.get_ticks_msec() + 6000
	w.smoking._draw_t = minf(w.smoking._draw_t, 0.8)
	w.hud.notify("Draw, and tap %s as the end glows brightest." % Game.key_text("smoke"))


func ring_ready() -> bool:
	return Time.get_ticks_msec() < ring_until and w.smoking_lit()


## How round a ring comes out, 0..1: the timing of the breath against the draw, less the wind (thick smoke
## holds better), less walking.
func ring_roundness(drawing: float, wind: float, moving: bool, thick: bool) -> float:
	var timing := 0.0 if drawing <= 0.0 else 1.0 - absf(drawing - 0.5) * 2.0
	return clampf(timing - wind * (0.6 if thick else 1.2) - (0.35 if moving else 0.0), 0.0, 1.0)


## Blows it: a ring of smoke goes out before you; a round one in still air at a shrine of Speeb is
## answered, once at each shrine.
func blow_ring() -> float:
	ring_until = 0
	var c: WSmoke = w.smoking
	var round_k := ring_roundness(c._drawing, w._wind_here(), float(w.player.cur_speed) > 1.0, has_trait(c.spec, "thick"))
	_ring_fx(round_k)
	w.smoke_log("rings")
	if round_k >= 0.8:
		w.smoke_log("perfect")
		var sh := shrine_near()
		var seen: Dictionary = w.smoke_stats.get("shrines", {})
		if sh != "" and not seen.has(sh):
			seen[sh] = true
			w.smoke_stats["shrines"] = seen
			w.sfx("choir", -16, null, 1.3)
			w.hud.say("A ring, perfectly round. Somewhere close, something purrs.\n" + RING_VERSES[seen.size() % RING_VERSES.size()], 7.0)
			if seen_nine().size() >= 8:
				show_nine("chillspeeb")
		else:
			w.hud.notify("A perfect ring. It holds, and widens, and is gone.")
	elif round_k >= 0.45:
		w.hud.notify("A fair ring. The air takes it.")
	else:
		w.hud.notify("It comes out a wobbling cloud.")
	return round_k


func _ring_fx(round_k: float) -> void:
	if Net.dedicated:
		return
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.05
	tm.outer_radius = 0.08
	tm.rings = 24
	tm.ring_segments = 8
	m.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.85, 0.85, 0.88, 0.45)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(m)
	var cam: Camera3D = w.player.cam
	var fwd := -cam.global_transform.basis.z
	m.global_position = cam.global_position + fwd * 0.3 + Vector3(0, -0.08, 0)
	m.look_at(m.global_position + Vector3.UP, fwd)
	var wob := 1.0 - round_k
	m.scale = Vector3(1.0, 1.0, 1.0 + wob * 0.8)
	var drift: Vector3 = fwd * 1.4 + (w.smoking._gust if w.smoking else Vector3.ZERO) * 6.0 + Vector3(0, 0.25, 0)
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "global_position", m.global_position + drift * 2.5, 3.0)
	tw.tween_property(m, "scale", Vector3(5.0 + wob * 3.0, 5.0 - wob * 2.0, 5.0 + wob * 6.0), 3.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 3.0)
	tw.chain().tween_callback(m.queue_free)


## A shrine of Speeb near you: a shrine ruin, a trophy shrine you built, or a lit beacon. Its key, or "".
func shrine_near() -> String:
	var me: Vector3 = w.player.global_position
	for r in w.ruins:
		if str(r.kind) == "shrine" and (r.pos as Vector3).distance_to(me) < 22.0:
			return "ruin:" + str(r.id)
	for pid in w.pieces:
		if w.pieces[pid].kind == "shrine" and (w.pieces[pid].pos as Vector3).distance_to(me) < 10.0:
			return "piece:%d" % int(pid)
	for i in w.lit:
		if int(i) < w.beacon_nodes.size() and (w.beacon_nodes[int(i)].pos as Vector3).distance_to(me) < 14.0:
			return "beacon:%d" % int(i)
	return ""


# ================================================================== the day, told back

func _new_day() -> void:
	today = {"kills": 0, "falls": [], "found": [], "lit": [], "walked": 0.0, "held": 0}


func on_dawn(nights: int) -> void:
	_new_day()
	today.held = nights
	old_stubs()
	if Net.authority():
		spread_at_dawn()
	# The man in the coat's gift, once, at the first dawn after his twelfth smoke
	if int(w.smoke_stats.get("coat", 0)) >= 12 and not w.smoke_stats.get("coat_gift", false) and not Net.dedicated:
		w.smoke_stats["coat_gift"] = true
		w.inv.add("lighter_black", 1)
		w.hud.notify("By the cold ashes at dawn: a black lighter, still warm, and no tracks at all.")


func on_kill() -> void:
	today.kills = int(today.kills) + 1
	_last_kill = Time.get_ticks_msec()


func on_fell(by: int) -> void:
	var who := "You" if by == Net.me() else Net.name_of(by)
	if not who in today.falls:
		today.falls.append(who)


func on_found(what: String) -> void:
	if what != "" and not what in today.found:
		today.found.append(what)


func on_beacon(i: int) -> void:
	if i >= 0 and i < WPlaces.BEACONS.size():
		today.lit.append(str(WPlaces.BEACONS[i].name))


## The day so far, in a few short lines, then the way ahead.
func tell_day() -> Array:
	var out: Array = ["Day %d, by the fire." % int(w.day)]
	if int(today.held) > 0:
		out.append("You came through %s." % w._nth_night(int(today.held)))
	if float(today.walked) >= 300.0:
		out.append("You walked %.1f km." % (float(today.walked) / 1000.0))
	var k := int(today.kills)
	if k > 0:
		out.append("One form fell to you." if k == 1 else "%d forms fell to you." % k)
	if not (today.falls as Array).is_empty():
		var f: Array = today.falls
		out.append(("%s went down, and got up again." % " and ".join(f)) if f.size() <= 2 else "%d of you went down, and got up again." % f.size())
	if not (today.found as Array).is_empty():
		out.append("You found %s." % " and ".join((today.found as Array).slice(0, 2)))
	for b in today.lit:
		out.append("%s burns again." % b)
	if out.size() == 1:
		out.append("A quiet day. Those count too.")
	var nb: int = w.next_dark_beacon(w.player.global_position)
	if nb >= 0:
		var me: Vector3 = w.player.global_position
		var bp: Vector2 = WPlaces.bpos(nb)
		out.append("%s waits, %d m to the %s." % [WPlaces.BEACONS[nb].name, int(Vector2(me.x, me.z).distance_to(bp)), WPlaces.dir_word(Vector2(me.x, me.z), bp)])
	return out


## Eases your view round to face the next dark beacon.
func face_next() -> void:
	var nb: int = w.next_dark_beacon(w.player.global_position)
	if nb < 0:
		return
	var bp: Vector2 = WPlaces.bpos(nb)
	var me: Vector3 = w.player.global_position
	var want := atan2(-(bp.x - me.x), -(bp.y - me.z))
	var tw: Tween = w.player.create_tween()
	tw.tween_method(func(k: float): w.player.yaw = lerp_angle(w.player.yaw, want, k), 0.0, 1.0, 3.0)


func _break_tick(dt: float) -> void:
	var on: bool = w.player.get("on_break")
	if not on:
		_told_break = false
		_tell_t = -1.0
		_tell_lines.clear()
		_break_clock = -1.0
		return
	if _break_clock < 0.0:
		_break_clock = float(w.clock)
	elif float(w.clock) < _break_clock - 12.0:
		_midnight_on_break = true   # the clock went round past midnight while you sat
	if not _told_break and w.near_fire(w.player.global_position, 6.0):
		_told_break = true
		_tell_lines = tell_day()
		_tell_t = 2.5
	if _tell_t >= 0.0:
		_tell_t -= dt
		if _tell_t < 0.0 and not _tell_lines.is_empty():
			var line: String = _tell_lines.pop_front()
			w.hud.say(line, 4.5)
			if _tell_lines.is_empty():
				face_next()
			else:
				_tell_t = 4.5


# ================================================================== the Nine in the smoke

func seen_nine() -> Dictionary:
	return w.smoke_stats.get("nine", {})


## Which of the Nine the smoke could take the shape of now, by the signs about you ("" for none).
func nine_now() -> String:
	var me: Vector3 = w.player.global_position
	var seen := seen_nine()
	var spec: Dictionary = w.smoking.spec if w.smoking else {}
	var signs_now := {
		"speebbang": _lit_times.size() >= 3 and float(w.world_hours()) - float(_lit_times[-3]) < 2.0,
		"emospeeb": w.ruins.any(func(r): return str(r.kind) == "tower" and (r.pos as Vector3).distance_to(me) < 30.0),
		"speebchef": int(w.smoke_stats.get("gave_day", -1)) == int(w.day) and w.near_fire(me, 6.0),
		"speebyeet": w.night and Time.get_ticks_msec() - _last_kill < 60000,
		"glitchspeeb": _midnight_on_break,
		"speebsnek": float(spec.get("power", 1.0)) >= 1.5 and float(w.clock) >= 19.0 and float(w.clock) <= 21.0,
		"floofspeeb": w.player.get("on_break") and w.settlement_at(me, 4.0) != "",
		"runespeeb": w.night and shrine_near().begins_with("beacon:"),
	}
	for k in NINE_ORDER:
		if bool(signs_now.get(k, false)) and not seen.has(k):
			return k
	return ""


func _nine_tick(dt: float) -> void:
	_nine_t -= dt
	if _nine_t > 0.0:
		return
	_nine_t = 8.0
	if not w.smoking_lit() or seen_nine().size() >= NINE_ORDER.size():
		return
	var k := nine_now()
	var chance := 0.5 if float(w.smoking.spec.get("linger", 8.0)) >= 30.0 else 0.3
	if k != "" and randf() < chance:
		show_nine(k)


## One of the Nine, for a moment, in the smoke before you; kept in your journal with its decree.
func show_nine(k: String) -> void:
	var seen := seen_nine()
	if seen.has(k):
		return
	seen[k] = int(w.day)
	w.smoke_stats["nine"] = seen
	var info: Dictionary = Game.nine.get(k, {})
	if not Net.dedicated and is_instance_valid(w.player):
		var path := "res://assets/emoji/%s.png" % k
		if ResourceLoader.exists(path):
			var sp := Sprite3D.new()
			sp.texture = load(path)
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.shaded = false
			sp.modulate = Color(0.85, 0.85, 0.88, 0.0)
			sp.pixel_size = 1.3 / maxf(1.0, float(sp.texture.get_width()))
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.add_child(sp)
			var cam: Camera3D = w.player.cam
			sp.global_position = cam.global_position - cam.global_transform.basis.z * 2.6 + Vector3(0, 0.3, 0)
			var tw := sp.create_tween()
			tw.tween_property(sp, "modulate:a", 0.5, 1.5)
			tw.parallel().tween_property(sp, "global_position", sp.global_position + Vector3(0, 0.5, 0), 4.5)
			tw.tween_property(sp, "modulate:a", 0.0, 2.0)
			tw.tween_callback(sp.queue_free)
		w.sfx("choir", -20, null, 0.8)
		w.hud.say("In the smoke, for a moment: %s.\n%s" % [str(info.get("epithet", k)), str(info.get("decree", ""))], 7.0)
	if seen.size() >= NINE_ORDER.size():
		w.hud.title_card("", "Speeb stares back")
		w.hud.notify("\"Survive all... and Speeb stares back.\" (Brelm's last words, on the cave wall)")


# ================================================================== the man in the coat

const COAT_WORDS := {
	3: "Three now. You keep count too, I think. Good.",
	7: "Seven. Brelm gave me seven, once. Then he stopped counting anything.",
	12: "Twelve. Enough for a debt. Look by your fire, some morning.",
	20: "Twenty. The blank page has a margin, walker. I live in it.",
}

## You gave him one: he keeps count, and at some counts he says more than usual.
func coat_given() -> int:
	var n := int(w.smoke_stats.get("coat", 0)) + 1
	w.smoke_stats["coat"] = n
	return n


# ================================================================== passed round

## The friends standing round you who could take it next, yourself first.
func ring_round(reach := 5.0) -> Array:
	var out: Array = [Net.me()]
	for pid in w.avatars:
		var a = w.avatars[pid]
		if int(pid) != Net.me() and is_instance_valid(a) and a.visible and not a.downed and a.global_position.distance_to(w.player.global_position) < reach:
			out.append(int(pid))
	return out


## Hands your lit one to the next in the ring; it goes round, and comes back.
func pass_on(ring: Array) -> bool:
	if not w.smoking_lit() or ring.size() < 2:
		return false
	var at := ring.find(Net.me())
	var nxt := -1
	for i in range(1, ring.size()):
		var pid: int = int(ring[(at + i) % ring.size()])
		if pid == Net.me() or w.avatars.has(pid):
			nxt = pid
			break
	if nxt < 0 or nxt == Net.me():
		return false
	var left: float = w.smoking.left
	var kind: Dictionary = w.smoking.spec
	holding.clear()
	w.smoking.left = 0.0   # handed on, not dropped
	w.smoking.put_out()
	w.shared("_w_pass", [Net.me(), nxt, left, ring, kind])
	return true


func passed(by: int, to: int, left: float, ring: Array, kind: Dictionary) -> void:
	if Net.dedicated:
		return
	if Net.me() in ring and is_instance_valid(w.player):
		var a = w.avatars.get(to)
		var close: bool = to == Net.me() or (is_instance_valid(a) and a.global_position.distance_to(w.player.global_position) < 8.0)
		if close:
			w.player.calm_for(PASS_CALM)
	if to != Net.me():
		if by == Net.me():
			w.hud.notify("You pass it to %s." % Net.name_of(to))
		return
	w._light_spec(kind, left)
	holding = {"ring": ring, "t": PASS_HOLD, "by": by}
	w.hud.notify("%s passes it to you. Take a draw." % Net.name_of(by))


func _pass_tick(dt: float) -> void:
	if holding.is_empty():
		return
	if not w.smoking_lit():
		# It burnt down in your hand: the last draw was yours
		w.shared("_w_note_ring", [holding.ring, "The last draw falls to %s. %s" % [Net.name_of(Net.me()), ["Nobody says anything. Nobody needs to.", "Speeb counts the circle, and finds it whole.", "The fire settles."][randi() % 3]]])
		holding.clear()
		return
	holding.t = float(holding.t) - dt
	if float(holding.t) <= 0.0:
		var ring: Array = holding.ring
		if not pass_on(ring):
			holding.clear()


# ================================================================== every frame

func tick(dt: float) -> void:
	if Net.dedicated or not is_instance_valid(w.player):
		return
	var now := Time.get_ticks_msec()
	if not signs.is_empty():
		for s in signs.duplicate():
			if now > int(s[2]):
				if is_instance_valid(s[4]):
					s[4].queue_free()
				signs.erase(s)
	var me: Vector3 = w.player.global_position
	if _last_pos != Vector3.INF:
		var step := Vector2(me.x - _last_pos.x, me.z - _last_pos.z).length()
		if step < 20.0 * maxf(dt, 0.05) * 3.0:
			today.walked = float(today.walked) + step
	_last_pos = me
	_stub_t -= dt
	if _stub_t <= 0.0:
		_stub_t = 0.5
		_stubs_tick()
	_break_tick(dt)
	_nine_tick(dt)
	_pass_tick(dt)
	if not w.player.get("on_break"):
		_midnight_on_break = false


## A cigarette was lit: for the Nine's sign of hunger (three in a short while).
func on_lit() -> void:
	_lit_times.append(float(w.world_hours()))
	while _lit_times.size() > 3:
		_lit_times.pop_front()


# ================================================================== keeping

func to_data() -> Dictionary:
	var st: Array = []
	for s in stubs:
		st.append([s[0], s[1], s[2], s[3]])
	return {"brands": brands, "stubs": st}


func from_data(d) -> void:
	brands = {}
	stubs = []
	if not d is Dictionary:
		return
	var bd = d.get("brands", {})
	if bd is Dictionary:
		for key in bd:
			var b = bd[key]
			if b is Dictionary and b.get("leaves") is Array:
				brands[str(key)] = {"name": str(b.get("name", "")), "leaves": b.leaves, "towns": b.get("towns", {}) if b.get("towns") is Dictionary else {}, "sold": b.get("sold", {}) if b.get("sold") is Dictionary else {}}
				_brand_item(str(key))
	var sd = d.get("stubs", [])
	if sd is Array:
		for s in sd:
			if s is Array and s.size() >= 4 and s[0] is Vector3:
				stubs.append([s[0], str(s[1]), str(s[2]), int(s[3])])
	_stub_drawn_at = Vector3.INF
