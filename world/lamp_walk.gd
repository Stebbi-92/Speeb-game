class_name WLampWalk
extends RefCounted
## The Lamp-Walk (the road ledger, 4): Sister Hanne's pilgrims, seven in undyed robes, who walk from lit beacon to lit
## beacon, slowly, by day, and sleep at the beacon they reach, a ring of small lamps set round them. They set out the
## night the first fire caught; every beacon lit adds to their road. Their want: to pray at every lit beacon before
## Old Galt dies.
##
## Met: "Speeb sees you. So do we. Walk with us a while?" The turn: once met, a lamp of their ring goes out every night
## they camp, and one of them stands by it in the dark, apart from the rest: the Unlit among them (who, of the six, is
## the world's own). The ends, at Hanne: name the one, and send them away (the walk goes on, and Hanne's blessing
## takes the first blow of that night); or take them to Sister Agna, who sits with them until dawn and talks them out
## (the walk goes on whole); or let them be (the lamps keep going out, and one of the pilgrims is lost).
##
## Where they are comes from the day and the lit beacons alone; what is settled is in the flags.

const ID := "lamp_walk"
const MEMBERS := ["Old Galt", "Pia", "Jonas", "Brother Wim", "Ida", "Seth"]
const SHOW := 160.0
const MEET := 10.0
const SEE_OUT := 30.0       ## near enough their camp at night to see the lamp go out
const RING := 6             ## small lamps round their camp
const RING_R := 5.5

const SAY_MEET := "Speeb sees you. So do we. Walk with us a while?"
const SAY_OUT := "One of the little lamps round their camp is out again. Hanne relights it, and says nothing."
const SAY_ASK := "\"Every night, one goes out. Not the wind. One of us.\" Hanne looks at her people. \"Who?\""
const SAY_WRONG := "\"Not %s. I'd stake my life on it.\""
const SAY_RIGHT := "%s does not look up. \"I only wanted you to rest,\" they say. \"All of you.\""
const SAY_SENT := "\"Go, then. Go back to her.\" %s walks off into the ash. Hanne lays a hand on your brow. \"For tonight.\""
const SAY_TO_AGNA := "\"Sister Agna at the Lantern Well. She'll hear it.\" %s goes on ahead of you, to the Well."
const SAY_AGNA := "Agna sits with %s until dawn. In the morning they walk back to the Lamp-Walk, and no lamp goes out again."
const SAY_LET := "\"Then we walk on, and keep relighting.\""
const SAY_LOST := "\"We lost %s in the night. Nobody saw them go.\""
const SAY_BLESS := "Hanne's blessing takes the blow."

var w
var said: Array = []          ## (testing aid)
var _nodes := {}              ## {root, figs, ring: [lamp nodes]} while drawn
var _met_day := -1
var _out_seen := -1           ## the night a lamp was last seen go out, on this machine
var _bless_spent := -1        ## the night Hanne's blessing took a blow


func _init(world) -> void:
	w = world


## The Unlit among them, by the world: an index into MEMBERS.
func unlit() -> int:
	return posmod(hash("lampwalk:%d" % int(w.world_seed)), MEMBERS.size())


func ended() -> String:
	for e in ["sent", "agna", "let"]:
		if w.flags.has("bandend_%s_%s" % [ID, e]):
			return e
	return ""


## Who walks today: Hanne and the rest (the one sent away gone; one lost if they were let be; the one with Agna
## away until the morning after).
func walking() -> Array:
	var out: Array = ["Sister Hanne"]
	var e := ended()
	for i in MEMBERS.size():
		if i == unlit() and (e == "sent" or (w.flags.has("lampwalk_to_agna") and e != "agna")):
			continue
		if e == "let" and i == lost():
			continue
		out.append(MEMBERS[i])
	return out


## Let be, one of them is lost: the first who is not the Unlit, after Galt (who must see the beacons).
func lost() -> int:
	return 4 if unlit() != 4 else 3


## Today's leg: from one lit beacon to the next in the order they were lit, by day; at night at the one reached.
## [from, to] as beacon indices, or [] with no fire lit.
func leg() -> Array:
	var lit: Array = w.lit.filter(func(i): return int(i) != 8)
	if lit.is_empty():
		return []
	var d := int(w.day) - (1 if float(w.clock) < float(w.weather.dawn()) else 0)
	var a := int(lit[posmod(d, lit.size())])
	var b := int(lit[posmod(d + 1, lit.size())])
	return [a, b]


func night_now() -> bool:
	var h := float(w.clock)
	return h >= float(w.weather.dusk()) or h < float(w.weather.dawn())


## Where they are now: their middle, and whether they walk.
func centre() -> Array:
	var lg := leg()
	if lg.is_empty():
		return []
	var a: Vector3 = w.beacon_nodes[int(lg[0])].pos
	var b: Vector3 = w.beacon_nodes[int(lg[1])].pos
	if night_now():
		var c := b + (a - b).normalized() * 14.0 if a.distance_to(b) > 1.0 else b + Vector3(14, 0, 0)
		return [w.gpos(Vector2(c.x, c.z)), false]
	var t := clampf((float(w.clock) - float(w.weather.dawn())) / maxf(1.0, float(w.weather.dusk()) - float(w.weather.dawn())), 0.0, 1.0)
	var at := a.lerp(b, t) if a.distance_to(b) > 1.0 else a + Vector3(14, 0, 0)
	return [w.gpos(Vector2(at.x, at.z)), a.distance_to(b) > 1.0]


## The lamp out tonight, by its place in the ring, or -1: once they have been met, every night they camp, until the
## Unlit is sent away or talked out.
func lamp_out() -> int:
	if not night_now() or not w.flags.has("bandmet_" + ID) or ended() in ["sent", "agna"] or w.flags.has("lampwalk_to_agna"):
		return -1
	return posmod(int(w.nights), RING)


func local_tick(_delta: float) -> void:
	if Net.dedicated or w.player == null or w.get("weather") == null or w.get("beacon_nodes") == null:
		return
	var c := centre()
	var pp: Vector3 = w.player.global_position
	if c.is_empty() or (c[0] as Vector3).distance_to(pp) > SHOW:
		_free()
		return
	_draw(c[0], bool(c[1]), pp)
	var d := (c[0] as Vector3).distance_to(pp)
	if not night_now() and d < MEET and _met_day != int(w.day) and w.player.vessel == null and not w.ui.is_open():
		_met_day = int(w.day)
		meet()
	var lo := lamp_out()
	if lo >= 0 and d < SEE_OUT and _out_seen != int(w.nights):
		_out_seen = int(w.nights)
		if not w.flags.has("lampwalk_turn"):
			w.shared("_w_flag", ["lampwalk_turn"])
		_tell(SAY_OUT)


func _draw(c: Vector3, moving: bool, pp: Vector3) -> void:
	var who := walking()
	if _nodes.is_empty() or not is_instance_valid(_nodes.root) or (_nodes.figs as Array).size() != who.size():
		_free()
		var root := Node3D.new()
		root.name = "LampWalk"
		w.add_child(root)
		var figs: Array = []
		for i in who.size():
			var look := Figure.seeded(hash("lampwalk:" + str(who[i])))
			look.coat = 0    # pilgrims' robes
			look.dye = 6     # undyed: bone
			look.head = 1 if i == 0 else [0, 1, 3][i % 3]
			look.pack = 3
			look.trinket = 3 if str(who[i]) == "Ida" else 2   # Ida carries her husband's lamp; the rest their beads
			var f := Figure.new().setup(look)
			f.arms_forward = false
			root.add_child(f)
			figs.append(f)
		var lbl := Label3D.new()
		lbl.text = "The Lamp-Walk"
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.pixel_size = 0.006
		lbl.modulate = Color(0.9, 0.86, 0.76)
		lbl.position = Vector3(0, 2.3, 0)
		lbl.visibility_range_end = 40.0
		figs[0].add_child(lbl)
		var ring: Array = []
		for k in RING:
			ring.append(_small_lamp(root))
		_nodes = {"root": root, "figs": figs, "ring": ring, "who": who}
	var night := night_now()
	var lo := lamp_out()
	var guilty: String = MEMBERS[unlit()] if lo >= 0 else ""
	for k in RING:
		var lp: Node3D = _nodes.ring[k]
		lp.visible = night
		if night:
			var th := TAU * float(k) / RING
			var at := c + Vector3(sin(th), 0, cos(th)) * RING_R
			lp.global_position = Vector3(at.x, w.terrain.height_at(at.x, at.z), at.z)
			(lp.get_meta("light") as OmniLight3D).visible = k != lo
	var figs: Array = _nodes.figs
	for i in figs.size():
		var f: Figure = figs[i]
		var at: Vector3
		if night and str(_nodes.who[i]) == guilty:
			# The one who put it out stands by the dark lamp, apart, facing away
			var th := TAU * float(lo) / RING
			at = c + Vector3(sin(th), 0, cos(th)) * (RING_R + 1.0)
			f.rotation.y = th
		elif night:
			var th := TAU * float(i) / figs.size() + 0.3
			at = c + Vector3(sin(th), 0, cos(th)) * 1.6
			f.rotation.y = atan2(c.x - at.x, c.z - at.z)
		else:
			# In a file behind Hanne, slowly
			var side := Vector3(1, 0, 0)
			at = c + Vector3(0, 0, -2.2 * i) + side * (0.6 if i % 2 else -0.6)
			f.rotation.y = 0.0
		at.y = w.terrain.height_at(at.x, at.z)
		var was := f.global_position
		f.global_position = at
		f.sit = 1.0 if night and str(_nodes.who[i]) != guilty else 0.0
		if f.sit > 0.5:
			f.global_position.y -= Figure.SIT_DROP
		var mv := Vector2(at.x - was.x, at.z - was.z).length()
		f.stride = 1.0 if moving and not night and mv > 0.0005 and mv < 2.0 else 0.0
		f.walk += clampf(mv, 0.0, 1.0) * 1.4


func _small_lamp(root: Node3D) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 0.18, 0.12)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.8, 0.5)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.35)
	mi.material_override = m
	mi.position.y = 0.1
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 0.6
	l.omni_range = 4.0
	l.position.y = 0.3
	n.add_child(l)
	n.set_meta("light", l)
	n.visible = false
	return n


func _free() -> void:
	if not _nodes.is_empty() and is_instance_valid(_nodes.root):
		(_nodes.root as Node3D).queue_free()
	_nodes = {}


func _tell(line: String) -> void:
	said.append(line)
	if w.get("hud") != null:
		w.hud.notify(line)


# ------------------------------------------------------------------ meeting Hanne

func meet() -> void:
	var e := ended()
	if not w.flags.has("bandmet_" + ID):
		w.shared("_w_flag", ["bandmet_" + ID])
		_tell("Sister Hanne: \"%s\"" % SAY_MEET)
		return
	if e == "let":
		_tell("Sister Hanne: " + SAY_LOST % MEMBERS[lost()])
		return
	if e != "" or not w.flags.has("lampwalk_turn") or w.flags.has("lampwalk_to_agna"):
		_tell("Sister Hanne: \"%s\"" % SAY_MEET)
		return
	var replies: Array = []
	for i in MEMBERS.size():
		var k := i
		replies.append(["It's %s." % MEMBERS[i], func(): w.ui.close_all(); point_at(k)])
	replies.append(["Let them be.", func(): w.ui.close_all(); let_be()])
	w.ui.open_meeting({"name": "Sister Hanne", "title": "Of the Lamp-Walk, who prays aloud", "say": SAY_ASK, "replies": replies})


## The pilgrim names one of them: the wrong one is defended; the right one owns it, and the pilgrim says what is done.
func point_at(i: int) -> void:
	if i != unlit():
		_tell("Sister Hanne: " + SAY_WRONG % MEMBERS[i])
		return
	var who: String = MEMBERS[i]
	said.append(SAY_RIGHT % who)
	w.ui.open_meeting({"name": "Sister Hanne", "title": "Of the Lamp-Walk, who prays aloud", "say": SAY_RIGHT % who,
		"replies": [["Send them away.", func(): w.ui.close_all(); send_away()],
			["Take them to Sister Agna.", func(): w.ui.close_all(); to_agna()]]})


func send_away() -> void:
	w.shared("_w_flag", ["bandend_%s_sent" % ID])
	w.shared("_w_flag", ["hanne_bless_%d" % (int(w.nights) + 1)])
	_tell(SAY_SENT % MEMBERS[unlit()])


func to_agna() -> void:
	w.shared("_w_flag", ["lampwalk_to_agna"])
	_tell(SAY_TO_AGNA % MEMBERS[unlit()])


func let_be() -> void:
	w.shared("_w_flag", ["bandend_%s_let" % ID])
	_tell("Sister Hanne: " + SAY_LET)


## Sister Agna's word, when the pilgrim has sent the Unlit to her.
func agna_options() -> Array:
	if not w.flags.has("lampwalk_to_agna") or ended() != "":
		return []
	return [["Sit with %s." % MEMBERS[unlit()], func(): return agna()]]


func agna() -> String:
	w.shared("_w_flag", ["bandend_%s_agna" % ID])
	return SAY_AGNA % MEMBERS[unlit()]


## Hanne's blessing: tonight's first blow, taken. True if it took this one.
func bless_takes() -> bool:
	if not w.flags.has("hanne_bless_%d" % int(w.nights)) or _bless_spent == int(w.nights) or not bool(w.night):
		return false
	_bless_spent = int(w.nights)
	_tell(SAY_BLESS)
	return true
