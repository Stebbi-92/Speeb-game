class_name Arms
extends Node3D
## What the pilgrim carries into each trial: a primary and a secondary gun, a melee weapon,
## grenades and a gadget, as chosen on the loadout screen (ArmsDB holds the numbers).
##
##   Left mouse   fire                    Right mouse   aim down the sight
##   R            reload                  1 or X        switch primary and secondary
##   Z            strike with the melee   G             throw a grenade
##   T            use the gadget
##
## Ammunition never runs dry for long: a gun left quiet for a few seconds draws its reserve back
## up to two magazines by itself. A host may also choose that reserves are never spent at all.

const SHELL_RESERVE := 48.0   ## the shotgun's reserve that "reserve_max" is measured against

var player: Player
var enabled := true
var in_town := false   ## on safe and carried low: in a town nothing is fired or swung
var _low := 0.0
var tending := false   ## both hands are at a wound (WWounds): what is held is down out of the way
var _tend_k := 0.0
var _town_t := 0.0
var reserve_max := 48          ## raised in the waste and by Bandolier; scales every gun's reserve
var damage_mult := 1.0         ## raised by skills in the waste
var reload_mult := 1.0

var guns: Array = ["shotgun", "pistol"]
var cur := 0
var melee := "hatchet"
var grenade := "frag"
var gadget := "bandages"
## In a trial, grenades come back on their own (see _recharge). In the waste they are things in the pack, one
## of each kind to an item of the same name ("frag", "incendiary"): made, bought or found, and lost with the pack.
var grenades: int:
	get:
		if pack:
			return pack.count(grenade)
		return _grenades
	set(v):
		if pack:
			var have := pack.count(grenade)
			if v < have:
				pack.take(grenade, have - v)
			elif v > have:
				pack.add(grenade, v - have)
			return
		_grenades = v
var _grenades := 2
var charges := 2
var _st := {}                  ## gun id -> {mag, reserve}

var shells: int:
	get:
		return int(_st[gun()].mag)
	set(v):
		_st[gun()].mag = v
var reserve: int:
	get:
		if pack:
			return pack.count(ammo_id())
		return int(_st[gun()].reserve)
	set(v):
		if pack:
			var id: String = ammo_id()
			var have := pack.count(id)
			if v < have:
				pack.take(id, have - v)
			elif v > have:
				pack.add(id, v - have)
			return
		_st[gun()].reserve = v
var pack: Inventory            ## in the waste, rounds are carried in the pack, each kind to its own guns


## The pack's item id of the rounds a gun is set to load (its chosen load, ArmsDB.LOADS, or its plain rounds).
func ammo_id(g := "") -> String:
	if g == "":
		g = gun()
	var ls: Array = ArmsDB.LOADS.get(g, [])
	var lo = Game.arms_now().get("loads", {})
	var id := str(lo.get(g, "")) if lo is Dictionary else ""
	return id if id in ls else str(Items.AMMO.get(g, ""))


## What is in a gun's tube or magazine now, by its pack id (a gun with loads keeps it; others, their plain rounds).
func loaded_id(g := "") -> String:
	if g == "":
		g = gun()
	var id := str(_st.get(g, {}).get("loaded", ""))
	return id if id in ArmsDB.LOADS.get(g, []) else str(Items.AMMO.get(g, ""))

var _cool := 0.0
var _bolt_due := false   ## a bolt gun fired and not yet worked: the spent case is still in the chamber
var _working := 0.0      ## seconds left of working the bolt
var _work_len := 1.0     ## how long this working of the bolt takes, for its motion
var _reloading := false
var _reload_t := 0.0
var _reload_len := 1.0   ## how long this reload (or this one shell) takes, for the hands' motion
var _rl_out := false     ## the old magazine is out (its sound played)
var _rl_in := false      ## the fresh one is in
var _rl_spent := false   ## a break action's spent shells are thrown out
var _shell_mesh: Node3D
var _kick := 0.0
var _spin := 0.0
var _quiet := 0.0              ## seconds since the last shot, for the reserve's slow return
var _trickle := 0.0
var _gren_t := 0.0
var _gadget_t := 0.0
var _melee_cool := 0.0
var _spec_cache := {}
var blade_out := false       ## the blade is in hand: fire swings it, a long hold swings hard, aim guards
var guarding := false
var guard_age := 99.0   ## how long the guard has been up: raised just as a blow lands, it is a perfect guard
const PERFECT_GUARD := 0.25
var _charge := -1.0          ## seconds the fire button has been held with the blade out; -1 when not held
var _heavy := false          ## the swing under way is a heavy one
var _swing := 0.0
var _switch := 0.0
var _tuck := 0.0   ## 0..1: how far the gun is drawn back from a wall or anything else right ahead
var _aim := 0.0
var _climb := 0.0
var _string := 0      ## shots in the current string, for the gun's kick pattern
static var _jet_m: StandardMaterial3D
static var _rod_m: StandardMaterial3D
var spread_now := 0.0 ## the spread a shot would have right now, for the crosshair
var _heal_left := 0.0
var _sway := Vector2.ZERO
var debug_aim := false
var hold_fire := false       ## set when a panel closes on a click, so that click does not also fire
var _models := {}
var _melee_models := {}
var _model: Node3D
var _pump: Node3D
var _dots: Array = []   ## the red-dot reticles on the gun in hand: shown only down the sight
var _flash: OmniLight3D
var _flash_mesh: Node3D   ## the muzzle flash: a burst seen from behind, and flames along the barrel seen from the side
var _flash_sides: Array = []
var _holder: Node3D
var hands: FPHands
var _hand_k := 0.0
var _cyl_turn := 0.0
var _last_quiet := 0.0   ## how far through the reload under way, for the hands
var _melee_holder: Node3D
var _torch: SpotLight3D          ## a gun's own weapon light (the pistol's), lit down the sight in the dark
var _clearing := false     ## clearing a jam: the action worked by hand, the stuck round thrown out
var _clear_t := 0.0
var _burst_left := 0       ## rounds still to go in a burst under way
var braced := 0.0          ## 0..1: the gun rested on a ledge, a rock or a crate (a grip-pod's legs out: steadier still)
var _brace_t := 0.0
var _r_held := -1.0        ## how long reload has been held (-1: not held)
var _r_stage := 0          ## what the hold has done: 1 the rounds felt for, 2 the gun unloaded
var _peek := 0.0           ## the ammo counter shown a while, when it is set to show only on a check
var _rl_tac := false       ## the reload under way began with a round still in the chamber
var _shot_n := 0           ## shots fired, to know the pellets of one shot when they land apart (Slug.shot)
var _practised_n := -1     ## the last shot whose landing was counted toward practice and the hit tally
static var jams := 0       ## (for the tests)
static var pierced := 0    ## shots that went through cover (for the tests)
static var glanced := 0    ## shots that glanced off what they struck (for the tests)
static var passed_through := 0   ## shots that went through a body and out of its back (for the tests)
## The round that struck last, as it struck: where, how fast, how far it flew, from which gun, and when (msec).
## The shooting range reads it to tell what each hit did (levels/range.gd).
static var hit_info := {}
var _torch_lens: MeshInstance3D  ## where it shines from on the gun in hand (null: this gun has none)
var _torch_fitted := false       ## the light in hand is a fitted Gun Light (lit only by its key), not the pistol's own
var light_on := false            ## the gun light's key has turned it on (it stays on through a change of gun)


func _ready() -> void:
	_holder = Node3D.new()
	add_child(_holder)
	_melee_holder = Node3D.new()
	_melee_holder.position = Vector3(-0.05, 0.0, 0.1)
	add_child(_melee_holder)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(1.0, 0.8, 0.5)
	_flash.light_energy = 0.0
	_flash.omni_range = 7
	_holder.add_child(_flash)
	_flash_mesh = _make_flash()
	_flash_mesh.visible = false
	_holder.add_child(_flash_mesh)
	_torch = SpotLight3D.new()
	_torch.light_color = Color(0.95, 0.97, 1.0)
	_torch.light_energy = 0.0
	_torch.spot_range = 38.0
	_torch.spot_angle = 20.0
	_torch.spot_angle_attenuation = 1.6
	_torch.shadow_enabled = true
	_torch.visible = false
	add_child(_torch)
	position = Vector3(0.16, -0.19, -0.5)
	rotation = Vector3(0.02, 0.05, 0)
	equip_loadout()
	# One's own two arms, on whatever is in hand
	hands = FPHands.new()
	hands.arms = self
	get_parent().add_child.call_deferred(hands)


## Takes up whatever the loadout says, full of ammunition.
func equip_loadout() -> void:
	_spec_cache.clear()
	var lo: Dictionary = Game.arms_now()
	for k in _models:
		_models[k].queue_free()
	_models.clear()
	guns = [str(lo.get("primary", "shotgun")), str(lo.get("secondary", "pistol"))]
	# In the waste a second long gun may be carried too: long gun, second long gun, side arm
	var g2 := str(lo.get("primary2", ""))
	if Game.waste_bar() and ArmsDB.GUNS.has(g2) and g2 != guns[0]:
		guns.insert(1, g2)
	for g in guns:
		if not ArmsDB.GUNS.has(g):
			guns = ["shotgun", "pistol"]
			break
	melee = str(lo.get("melee", "hatchet")) if ArmsDB.MELEE.has(lo.get("melee", "")) else "hatchet"
	grenade = str(lo.get("grenade", "frag")) if ArmsDB.GRENADES.has(lo.get("grenade", "")) else "frag"
	gadget = str(lo.get("gadget", "bandages")) if ArmsDB.GADGETS.has(lo.get("gadget", "")) else "bandages"
	for g in guns:
		if not _st.has(g):
			_st[g] = {"mag": Arms.mag_of(g), "reserve": Arms.mag_of(g) * 4}
	cur = 0
	if not pack:
		grenades = int(ArmsDB.GRENADES[grenade].carry)
	charges = int(ArmsDB.GADGETS[gadget].charges)
	_show_model()
	_warm_guns()


func gun() -> String:
	return guns[cur]


## The gun in hand, as its parts and their traits have made it.
func spec() -> Dictionary:
	var g := gun()
	if not _spec_cache.has(g):
		var sp := spec_of(g)
		var sk = _skills()
		if sk:
			var b: Dictionary = sk.use_bonus(g)
			var gw: Dictionary = sk.gunwork(g)   # the Gun-work skill for this kind of gun (0.43)
			var kg: Dictionary = sk.kind_gifts(g)   # every fifth rank with its kind (0.44)
			sp.dmg = float(sp.dmg) * b.dmg * gw.dmg * kg.dmg
			sp.kick = float(sp.kick) * b.kick * float(sk.kick_mult()) * _shaking() * gw.kick * kg.kick
			sp.reload_t = float(sp.reload_t) * b.reload * gw.reload * kg.reload
			sp.aim = float(sp.aim) * b.aim * gw.aim * kg.aim
			sp.spread = float(sp.spread) * b.spread * gw.spread   # (the hand's rank is in Marksman, by kind: shot_cone)
			# Mastery (0.40): a green hand cannot recover between shots as fast as the gun can fire; a held
			# burst climbs faster in green hands; and the first shot after a pause flinches
			if str(sp.mode) in ["semi", "pump", "bolt"]:
				sp["rate0"] = float(sp.rate)   # as the gun was made, for the techniques that beat it
				sp.rate = float(sp.rate) * float(b.get("rate", 1.0))
			sp["burst_k"] = float(b.get("burst", 1.0))
			sp["flinch"] = float(b.get("flinch", 1.0))
			sp["tech"] = sk.techs(g)
			sp["rank"] = sk.shot_level(g)   # the hand with this kind of gun (Marksman)
			_learnt(sp, g, int(sp.tech))
		# At the shooting range a round flies until the air or the ground stops it (its targets stand to 1000 m)
		var lv = player.get_parent() if is_instance_valid(player) else null
		var reach = lv.get("reach") if lv != null else null
		if sk == null and lv != null and lv.get("hand") is int:
			sp["rank"] = int(lv.get("hand"))   # (P2) the range desk's hand
		if reach is float and reach > float(sp.range) and not str(sp.mode) in ["flame", "rocket"]:
			sp.range = reach
		_spec_cache[g] = sp
	return _spec_cache[g]


## Whether the hand has learnt technique n (1 to 3) of the gun in hand (WSkills.TECHNIQUES).
func _tech(n: int) -> bool:
	return int(spec().get("tech", 0)) >= n


## The techniques that change the gun's own figures, t of them learnt. (The rest act where they are asked for.)
static func _learnt(sp: Dictionary, g: String, t: int) -> void:
	if t < 1:
		return
	match g:
		"lmg":
			sp.reload_t = float(sp.reload_t) * (0.7 if t >= 2 else 1.0)
		"minigun":
			sp.spin = float(sp.spin) * 0.7
			if t >= 2:
				sp.slow = 1.0 - (1.0 - float(sp.slow)) * 0.5
		"shotgun":
			sp.rate = float(sp.rate0) * 0.75 if t >= 3 else float(sp.rate) * 0.9
			sp.reload_t = float(sp.reload_t) * (0.7 if t >= 2 else 1.0)
		"autoshotgun":
			sp.reload_t = float(sp.reload_t) * 0.75
		"hand_cannon":
			sp.kick = float(sp.kick) * 0.8
			sp.reload_t = float(sp.reload_t) * (0.65 if t >= 2 else 1.0)
		"carbine":
			sp.aim = float(sp.aim) * (1.25 if t >= 2 else 1.0)
			if t >= 3:
				sp.rate = float(sp.rate0) * 0.85
		"sniper":
			sp.rate = float(sp.rate) * (0.75 if t >= 3 else 1.0)
		"pistol":
			sp.reload_t = float(sp.reload_t) * (0.7 if t >= 2 else 1.0)
		"revolver":
			sp.reload_t = float(sp.reload_t) * 0.7
		"rocket":
			sp.reload_t = float(sp.reload_t) * (0.5 if t >= 3 else 0.75)
		"flamer":
			sp["cone"] = cos(acos(float(sp.get("cone", 0.88))) * 1.15)
			sp.range = float(sp.range) * (1.3 if t >= 3 else 1.0)


## The survivor's skills, in the waste only.
func _skills():
	var lvl = player.get_parent() if is_instance_valid(player) else null
	return lvl.get("skills") if lvl != null and lvl.get("skills") is WSkills else null


## Shaking hands after a fall (0.42, WFalls): guns kick and sway more. 1 when steady.
func _shaking() -> float:
	var lvl = player.get_parent() if is_instance_valid(player) else null
	var f = lvl.get("scars") if lvl != null else null
	var al = lvl.get("alchemy") if lvl != null else null   # and drink in the blood (WAlchemy.kick_mult)
	return (float(f.kick_mult()) if f is WFalls else 1.0) * (float(al.kick_mult()) if al is WAlchemy else 1.0)


## Shots heard striking home: a wet thud in flesh, a ring off the gilded faces.
static var heard_matter := {}
## A hit is heard over the tail of the shot (bible, Feel: "a wet or hard thud, louder than the gun's tail");
## it was 15 to 20 dB under the shot itself. Polish pass, 4.1: a feel value, in PLAYTEST.md.
const IMPACT_DB := -4.0
const IMPACT_DB_METAL := -2.0


func _impact_sounds(hits: Dictionary) -> void:
	var n := 0
	for t in hits:
		if n >= 2 or not is_instance_valid(t):
			break
		n += 1
		# Each thing struck sounds of what it is made of: flesh, iron, glass, bone, a ghost's cold air, a shell
		var mt: String = t.matter() if t.has_method("matter") else "flesh"
		heard_matter[mt] = int(heard_matter.get(mt, 0)) + 1
		var lvl0 = player.get_parent()
		if Game.sim_shots and mt != "ghost" and ArmsDB.GUNS.has(gun()) and lvl0.has_method("sim_hit"):
			# the round as it lands there: its speed after the flight (Calibres)
			var dist: float = player.global_position.distance_to(t.global_position)
			var fl: Array = Calibres.flight(gun(), Calibres.speed(gun(), Game.mounts_of(gun())), dist)
			lvl0.sim_hit(mt, gun(), float(fl[2]) if fl.size() > 2 else 400.0, t.global_position + Vector3(0, 0.8, 0))
			continue
		var snd: Array = LesserSpeeb.MATTER.get(mt, ["hit_flesh", 1.0])
		player.get_parent().sfx(snd[0], IMPACT_DB_METAL if mt == "metal" else IMPACT_DB, t.global_position + Vector3(0, 0.8, 0), float(snd[1]))


## Practice with the weapon in hand from what a blow or a shot did.
func _practise(id: String, hits: Dictionary) -> void:
	var sk = _skills()
	if sk == null or hits.is_empty():
		return
	var n := 0
	for t in hits:
		n += 1
		if is_instance_valid(t) and t.has_method("is_alive") and not t.is_alive():
			n += 4
	# The hand with this kind of gun (0.43): only guns have a kind; the blade keeps its own practice alone
	var kind := WSkills.kind_of(id)
	var shot_was: int = sk.shot_level(kind) if kind != "" else 0
	var tech_was: int = sk.techs(id)
	var ranked: bool = sk.practise(id, n)
	var shot_lv: int = sk.shot_level(kind) if kind != "" else 0
	if shot_lv > shot_was:
		_spec_cache.clear()
		Game.main.hud.notify("%s: %s. %s" % [WSkills.KINDS[kind].name, WSkills.SHOT_RANKS[shot_lv], WSkills.shot_text(shot_lv, kind)])
		for r in range(shot_was + 1, shot_lv + 1):
			var gf: Array = WSkills.kind_gift_at(r)
			if not gf.is_empty():
				Game.main.hud.notify("Learnt: %s. %s %s." % [gf[1], WSkills.KINDS[kind].name, gf[2]])
		if not ranked:
			player.get_parent().sfx("choir", -10, null, 1.3)
	if ranked:
		_spec_cache.clear()
		var lv: int = sk.use_level(id)
		var nm: String = ArmsDB.GUNS[id].name if ArmsDB.GUNS.has(id) else "the blade"
		Game.main.hud.notify("%s with %s. %s." % [WSkills.USE_RANKS[lv], nm, WSkills.use_text(lv, id)])
		for i in range(tech_was, sk.techs(id)):
			var tq: Array = WSkills.TECHNIQUES[id][i]
			Game.main.hud.notify("Learnt: %s. With the %s, %s." % [tq[0], nm, tq[1]])
		player.get_parent().sfx("choir", -10, null, 1.3)


static func spec_of(g: String) -> Dictionary:
	return spec_with(g, Game.gun_mods(g))


## A gun's measures with a given set of mods (what its parts do): the arms screen uses it to show what a
## part would change before it is fitted.
static func spec_with(g: String, md: Dictionary) -> Dictionary:
	var s: Dictionary = ArmsDB.GUNS[g].duplicate()
	s.dmg = float(s.dmg) * md.dmg
	s.rate = float(s.rate) * md.rate
	s.spread = float(s.spread) * md.spread
	s.range = float(s.range) * md.range
	s.falloff = float(s.falloff) * md.range
	s.reload_t = float(s.reload_t) * md.reload
	s.kick = float(s.kick) * md.kick
	s["aim"] = md.aim
	s["crit"] = md.crit
	s["pierce"] = float(md.get("pierce", 1.0))
	return s


func capacity() -> int:
	return Arms.mag_of(gun())


## How many rounds a gun holds: more with a longer magazine, and more again as it is worked on in the waste.
static func mag_of(g: String) -> int:
	return mag_with(g, Game.mounts_of(g), Game.gun_mods(g))


## How many rounds a gun would hold with these parts and their mods.
static func mag_with(g: String, parts: Array, md: Dictionary) -> int:
	var m := float(ArmsDB.GUNS[g].mag)
	if "ext_mag" in parts:
		m *= 1.5
	m *= float(md.get("mag", 1.0))
	return maxi(1, int(round(m * (1.0 + 0.15 * Game.tier_of(g)))))


## The sight on the gun in hand ("" is iron sights).
func mount() -> String:
	return Game.mount_of(gun())


func fitted(id: String) -> bool:
	return Game.has_mount(gun(), id)


## Whether the sight on this gun is throwing the sun about: a sunglass scope raised by day (foes see farther).
func glints() -> bool:
	if _aim < 0.5 or blade_out or not bool(ArmsDB.ATTACHMENTS.get(mount(), {}).get("glint", false)):
		return false
	var lvl = player.get_parent() if player else null
	return lvl == null or not bool(lvl.get("night"))


## What the work done on this gun adds to each shot.
## At a boat's swivel the gunner's shots strike harder.
func station_mult() -> float:
	var v = player.get("vessel") if player else null
	if v != null and is_instance_valid(v) and v.has_method("station_of") and v.station_of(Net.me()) == "gun":
		return WBoat.GUN_MULT
	return 1.0


func tier_mult() -> float:
	return WArms.tier_mult(Game.tier_of(gun()))


## The most reserve a gun can carry: eight magazines, or more where the waste allows.
func reserve_cap(g := "") -> int:
	if g == "":
		g = gun()
	var m: int = Arms.mag_of(g)
	return maxi(m * 2, int(round(m * 8 * reserve_max / SHELL_RESERVE)))


func low_ammo() -> bool:
	return reserve < capacity() * 2


## Fills every carried gun to the brim, as at the start of a trial.
func refill() -> void:
	for g in guns:
		_st[g] = {"mag": Arms.mag_of(g), "reserve": Arms.mag_of(g) * 4}
	if not pack:
		grenades = int(ArmsDB.GRENADES[grenade].carry)
	charges = int(ArmsDB.GADGETS[gadget].charges)
	_ui()


## Ammunition found or bought: n is counted in shotgun shells, and each gun takes its share.
func add_shells(n: int) -> void:
	if pack:
		pack.add(Items.AMMO[gun()], n if Items.AMMO[gun()] != "rockets" else maxi(1, n / 6))
		_ui()
		return
	for g in guns:
		var m: int = Arms.mag_of(g)
		var add := maxi(1, int(ceil(n * m / 6.0))) if g == gun() else maxi(1, int(ceil(n * m / 12.0)))
		_st[g].reserve = mini(int(_st[g].reserve) + add, reserve_cap(g))
	_ui()


## What the waste keeps of the guns between sessions.
func ammo_state() -> Dictionary:
	if pack:
		return {"st": _st.duplicate(true), "gad": charges, "gren_items": true}   # the grenades are kept with the pack
	return {"st": _st.duplicate(true), "gren": grenades, "gad": charges}


func set_ammo_state(d) -> void:
	if not d is Dictionary:
		return
	var st = d.get("st", {})
	if st is Dictionary:
		for g in st:
			if ArmsDB.GUNS.has(g) and st[g] is Dictionary:
				_st[g] = {"mag": clampi(int(st[g].get("mag", 0)), 0, Arms.mag_of(g) + (1 if g in CHAMBERED else 0)), "reserve": maxi(0, int(st[g].get("reserve", 0)))}
				if str(st[g].get("loaded", "")) in ArmsDB.LOADS.get(g, []):
					_st[g].loaded = str(st[g].loaded)
	if not pack:
		grenades = clampi(int(d.get("gren", grenades)), 0, int(ArmsDB.GRENADES[grenade].carry))
	elif not d.get("gren_items", false):
		# A save from before grenades were carried (0.43): what came back on its own is put in the pack, once
		pack.add(grenade, int(ArmsDB.GRENADES[grenade].carry))
	charges = clampi(int(d.get("gad", charges)), 0, int(ArmsDB.GADGETS[gadget].charges))
	_ui()


# ------------------------------------------------------------------ input

func _unhandled_input(e: InputEvent) -> void:
	if not enabled or player.input_locked or get_tree().paused:
		return
	if e.is_action_pressed("reload"):
		# A tap reloads (or clears a jam); held, the hand feels how many rounds are left; held longer, it unloads
		_r_held = 0.0
		_r_stage = 0
	elif e.is_action_released("reload"):
		if _r_held >= 0.0 and _r_stage == 0:
			reload_tap()
		_r_held = -1.0
	elif e.is_action_pressed("fire_mode"):
		switch_fire_mode()
	elif e.is_action_pressed("gun_light"):
		toggle_light()
	elif e.is_action_pressed("swap_gun"):
		swap()
	elif e.is_action_pressed("melee") and not in_town:
		if _aim > 0.5 and not blade_out and spec().mode != "flame":
			butt_strike()   # the gun shouldered: the butt, not the blade
		else:
			strike()
	elif e.is_action_pressed("grenade") and _quick(3):
		pass   # a stack on the G quickslot: used or thrown (WWasteland.use_quick)
	elif e.is_action_pressed("grenade") and not in_town:
		throw_grenade()
	elif e.is_action_pressed("gadget"):
		use_gadget()
	elif e.is_action_pressed("streak"):
		player.get_parent().call_streak()


## Takes the long gun (0) or the side arm (1) in hand.
func draw_gun(i: int) -> void:
	if i < 0 or i >= guns.size():
		return
	if blade_out:
		_sheathe()
		if cur != i:
			cur = i
			_show_model()
		return
	if cur != i:
		swap(i)


## Takes up the carried gun named g, if it is carried.
func draw_named(g: String) -> void:
	draw_gun(guns.find(g))


## Takes the blade in hand. Fire swings it; held a moment longer, it swings hard.
func draw_blade() -> void:
	if blade_out or _switch > 0.0:
		return
	blade_out = true
	_reloading = false
	_clearing = false   # or the jam would clear itself with the blade in hand, or on the next gun drawn
	_burst_left = 0
	_spin = 0.0
	_switch = 0.25
	player.get_parent().sfx("draw", -10)
	_charge = -1.0
	_show_melee()
	_holder.visible = false
	player.get_parent().sfx("swing", -16, null, 1.4)
	_ui()


func _sheathe() -> void:
	blade_out = false
	guarding = false
	_charge = -1.0
	_switch = _draw_time(0.3)
	_holder.visible = true
	player.get_parent().sfx("shell", -12)
	_ui()


## How long a gun takes to come up: a gunslinger's pistol is there before the rest.
func _draw_time(t: float) -> float:
	return t / 1.5 if gun() == "pistol" and _tech(3) else t


## To the next gun carried, or to gun i.
func swap(to := -1) -> void:
	if _switch > 0.0:
		return
	if blade_out:
		_sheathe()
		return
	_reloading = false
	_clearing = false
	_burst_left = 0
	cur = to if to >= 0 and to < guns.size() else (cur + 1) % guns.size()
	_switch = _draw_time(0.35)
	_spin = 0.0
	_show_model()
	player.get_parent().sfx("shell", -12)
	_ui()


## Taken up again out of empty hands: what was put away comes back up as it was.
func drawn() -> void:
	_reloading = false
	_spin = 0.0
	_inspect = 0.0
	_switch = _draw_time(0.35)
	player.get_parent().sfx("draw" if blade_out else "shell", -12)
	_ui()


## Reload with a full gun: it is brought up and turned over in the hands, one side and then the other.
const INSPECT_LEN := 2.6
var _inspect := 0.0


func inspect() -> void:
	_inspect = INSPECT_LEN
	player.get_parent().sfx("mag_grab", -16, null, randf_range(0.9, 1.0))


func _inspect_pose(delta: float) -> void:
	var k := 1.0 - _inspect / INSPECT_LEN
	_inspect = maxf(0.0, _inspect - delta)
	var e := smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.82, 1.0, k))
	var turn := smoothstep(0.42, 0.66, k)
	_holder.position += Vector3(-0.1, 0.07, 0.1) * e
	_holder.rotation.x += 0.18 * e
	_holder.rotation.y = lerpf(-0.55, 0.75, turn) * e
	_holder.rotation.z = lerpf(0.85, -0.3, turn) * e
	if _inspect <= 0.0:
		_holder.rotation.y = 0.0


## Reload pressed and let go quickly: clears a jam, turns a full gun over in the hands, or reloads.
func reload_tap() -> void:
	if blade_out:
		return
	if jammed():
		_start_clear()
	elif not _reloading and shells >= capacity() and _inspect <= 0.0:
		inspect()
	else:
		_start_reload()


func _start_reload() -> void:
	_stop_inspect()
	if blade_out or shells >= capacity() or reserve <= 0 or _reloading or _clearing:
		return
	if jammed():
		_start_clear()
		return
	_reloading = true
	_bolt_due = false   # (the reload works the bolt as well)
	_working = 0.0
	_reload_t = float(spec().reload_t) * reload_mult
	# A round still in the chamber: only the magazine changes, a little quicker, and that round stays (30 + 1).
	# Run dry, the bolt must be worked too.
	_rl_tac = shells > 0 and gun() in CHAMBERED and spec().reload != "shell"
	if gun() in CHAMBERED and spec().reload != "shell":
		_reload_t *= TACTICAL_K if _rl_tac else EMPTY_K
		if _rl_tac and gun() == "machine_gun" and _tech(2):
			_reload_t *= 0.75
	_reload_len = _reload_t
	_rl_out = false
	_rl_spent = false
	_rl_in = false



## Throws one spent case out of the side of the gun in hand; it bounces, rolls, and lies a while.
static var _cases: Array = []
const CASES_MAX := 40

func _eject() -> void:
	if not is_instance_valid(_model) or not _model.is_inside_tree():
		return
	var gt := _model.global_transform
	Arms.throw_case(player.get_parent(), gun(), gt * SIDE.get(ArmsDB.look(gun()), Vector3(0.03, 0.01, 0.0)), gt.basis, player.velocity)


## When a gun throws its spent case after a shot: a pump or a bolt when worked; a revolver keeps them (-1).
static func case_delay(g: String) -> float:
	var s: Dictionary = ArmsDB.GUNS.get(g, {})
	g = ArmsDB.look(g)
	if g in ["revolver", "hand_cannon"] or AmmoLook.spent_of(g) == "":   # (the hand cannon's come out when it is broken open)
		return -1.0
	match str(s.get("mode", "")):
		"pump":
			return 0.32
		"bolt":
			return 0.5
	return 0.0


## Throws a spent case of gun g out of the side, from `at`, turned as `b` (the gun's own basis).
## Used for one's own shots and for those of the rest of the fellowship.
static func throw_case(lvl: Node, g: String, at: Vector3, b: Basis, carried := Vector3.ZERO) -> void:
	if lvl == null or not is_instance_valid(lvl) or not lvl.is_inside_tree():
		return
	var piece := AmmoLook.spent_of(g)
	if piece == "":
		return
	var look := AmmoLook.make(piece)
	if look == null:
		return
	var rb := RigidBody3D.new()
	rb.collision_layer = 0
	rb.collision_mask = 1
	rb.mass = 0.02
	rb.continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.8
	rb.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.012 if not g in ["shotgun", "autoshotgun", "hand_cannon"] else 0.022
	sh.height = 0.04 if not g in ["shotgun", "autoshotgun", "hand_cannon"] else 0.07
	cs.shape = sh
	rb.add_child(cs)
	rb.add_child(look)
	lvl.add_child(rb)
	rb.global_position = at
	rb.global_basis = b.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5)
	var right := b.x.normalized()
	var up := b.y.normalized()
	var back := b.z.normalized()
	rb.linear_velocity = carried + right * randf_range(2.2, 3.2) + up * randf_range(1.2, 2.0) + back * randf_range(0.0, 0.6)
	rb.angular_velocity = Vector3(randf_range(-25, 25), randf_range(-25, 25), randf_range(-25, 25))
	_cases.append(rb)
	while _cases.size() > CASES_MAX:
		var old = _cases.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	# Settled, it stops costing anything; long after, it is gone
	var tree := lvl.get_tree()
	tree.create_timer(3.0, false).timeout.connect(func():
		if is_instance_valid(rb):
			rb.freeze = true)
	tree.create_timer(45.0, false).timeout.connect(func():
		if is_instance_valid(rb):
			_cases.erase(rb)
			rb.queue_free())
	if randf() < 0.5:
		tree.create_timer(0.45, false).timeout.connect(func():
			if is_instance_valid(rb) and is_instance_valid(lvl) and lvl.has_method("sfx"):
				# A shotgun's hull lands at its own pitch, a brass case a little higher: the recorded click, not a ping
				var hull: bool = g in ["shotgun", "autoshotgun", "hand_cannon"]
				lvl.sfx("shell", -22 if hull else -24, rb.global_position, randf_range(0.95, 1.08) if hull else randf_range(1.2, 1.4)))


## How far a shot may wander right now (radians, one standard deviation each way; 0.45, Marksman): the gun's own
## spread and the hand's trigger, by how it is held, the nerves and the rank with this kind of gun. Down the sights
## the rest of the hand is the sway, which moves the sights themselves (_scope_drift); from the hip nothing is
## aimed, and the hand's whole error is in the cone. since: seconds since the shot before (unused since 0.45; the
## kick still on the sights, _rec, is what spoils a shot taken too soon).
func shot_spread(since := -1.0) -> float:
	return shot_cone()


## The share of the hand's error the body leaves (Marksman P): kneeling, rested, a grip-pod's legs, leaning, walking.
func pos_k(c: String) -> float:
	var still := clampf(1.0 - player.cur_speed / 0.6, 0.0, 1.0)
	var p := lerpf(1.0, float(Marksman.KNEEL[c]), player.crouch_k * still)
	p = lerpf(p, minf(p, float((Marksman.PODDED if fitted("bipod") else Marksman.RESTED)[c])), braced)
	# The hold is learnt: a green hand kneels or rests a gun badly and gets only half of what the position gives
	p = 1.0 - (1.0 - p) * Marksman.technique(rank())
	if absf(float(player.get("lean") if player.get("lean") != null else 0.0)) > 0.3:
		p *= Marksman.LEANING
	var v := player.cur_speed
	if v > 0.4:
		var walk := maxf(0.5, float(player.walk_speed))
		var mv := lerpf(1.0, Marksman.WALKING, clampf(v / walk, 0.0, 1.0))
		if v > walk:
			mv = lerpf(Marksman.WALKING, Marksman.RUNNING, clampf((v - walk) / maxf(0.5, float(player.run_speed) - walk), 0.0, 1.0))
		mv = 1.0 + (mv - 1.0) * lerpf(1.4, 1.0, float(rank()) / 20.0)   # a practised hand rolls its steps and keeps the gun level
		if gun() == "smg" and _tech(2):
			mv = minf(mv, 1.4)   # run and gun: walking does not spoil the SMG's aim
		p *= mv
	return p


## How much the nerves add (Marksman S): a green hand's error near trebles with a foe on top of them.
func nerve_k() -> float:
	return 1.0 + nerves * Marksman.nerves_k(rank())


## What the gun's parts and the Gun-work skill make of its spread (1 as made).
func parts_k() -> float:
	var base := float(ArmsDB.GUNS.get(gun(), {}).get("spread", 0.0))
	return float(spec().spread) / base if base > 0.0 else 1.0


## The hands themselves, today: a smoke steadies them; too much smoke, a craving, a fall's shaking or drink shakes them.
func hands_k() -> float:
	return (float(player.hands()) if player.has_method("hands") else 1.0) * _shaking()


func shot_cone() -> float:
	var g := gun()
	var s := spec()
	var c := Marksman.cls(g)
	var r := rank()
	var p := pos_k(c)
	var nv := nerve_k()
	var hands := hands_k()
	var mech := float(Marksman.MECH.get(ArmsDB.look(g), 0.5))
	# The trigger and the last instant: position helps it only by half; pressed while the aim is still being swung
	# (the mouse moving fast) it is jerked, more so in green hands
	var trig := Marksman.trigger_sigma(g, r) * (1.0 + p) * 0.5 * nv * hands
	trig *= 1.0 + clampf(_mouse_rate / 2500.0, 0.0, 1.0) * lerpf(1.0, 0.4, float(r) / 20.0)
	# A shot let go just after a heartbeat takes the beat's jolt with it
	var beat := 0.3 * Marksman.sway_sigma(g, r) * p * hands if _since_beat > 0.1 and _since_beat < 0.3 else 0.0
	var ads := sqrt(mech * mech + trig * trig + beat * beat)
	var hip := Marksman.hip_sigma(g, r) * float(Marksman.HANDLE.get(ArmsDB.look(g), 1.0)) * lerpf(1.0, p, 0.4) * hands * sqrt(nv)
	if g == "smg" and _tech(1):
		hip *= 0.8
	var sig := lerpf(hip, ads, smoothstep(0.0, 1.0, _aim))
	if s.mode in ["auto", "spin"] and fire_mode() != "semi" and _string > 1:
		# A string of automatic fire: beyond the climb the hand cannot hold, the shots scatter, and that levels off
		# in a few rounds. Far worse in green hands (they fight the gun, then let it ride); a short burst, braced for
		# and let go, scatters less than the same rounds held on full auto
		var b := Marksman.scatter(r) * (0.65 if fire_mode() == "burst" else 1.0)
		sig *= 1.0 + b * (1.0 - exp(-float(_string - 1) / 3.0))
	return sig * parts_k() * 0.001


# ------------------------------------------------------------------ the hand (0.45, Marksman)

const TRIAL_RANK := 12   ## out of the waste (the trials) there are no skills: a trained hand
var _rec := Vector2.ZERO      ## the kick still on the sights (yaw, pitch), coming back as the hand recovers
var nerves := 0.0             ## Marksman's L: 0 calm, 0.5 foes about, 1 one close, 1.5 hurt just now, to 3 under fire
var _fire_at: Array = []      ## (W5) when rounds last came past or struck near (msec)


## A foe's round came by within a couple of metres, or struck beside the pilgrim.
func shot_at_me() -> void:
	_fire_at.append(Time.get_ticks_msec())
	if _fire_at.size() > 6:
		_fire_at.pop_front()
var _nerve_t := 0.0
var _hurt_t := 99.0
var _hp_was := -1.0
var heart := 70.0             ## beats a minute: running and fear raise it, and each beat jolts the hold
var _beat := 0.0
var _since_beat := 1.0
var _aim_t := 0.0             ## how long the sights have been on the eye: the hold settles, then tires
var _breath_t := 0.0          ## through the breath, 4.5 s a cycle, the last 2.5 s the natural pause
var _mouse_px := 0.0
var _mouse_rate := 0.0        ## how fast the aim is being swung (px/s)
var _flinch_v := 0.0          ## the flinch seen on the gun: 1 as the shot goes, then gone
var _flinch_note := -999.0
static var flinches := 0      ## (for the tests)
static var no_flinch := false ## (for the tests: a check that measures the kick itself)


## The rank of the hand with the gun in hand's kind (WSkills.SHOT_RANKS, 0 to 20), less one if it is rusty.
func rank() -> int:
	return int(spec().get("rank", TRIAL_RANK))


## What frightens the hand (Marksman's nerves): a foe near, closer, a blow just taken.
func _nerve_tick(delta: float) -> void:
	if _hp_was >= 0.0 and float(player.health) < _hp_was - 0.5:
		_hurt_t = 0.0
	_hp_was = float(player.health)
	_hurt_t += delta
	_nerve_t -= delta
	if _nerve_t > 0.0:
		return
	_nerve_t = 0.3
	var lvl = player.get_parent()
	var near := 999.0
	var foes = lvl.get("enemies") if lvl != null else null
	if foes is Array:
		var me := player.global_position
		for e in foes:
			if is_instance_valid(e) and e is Node3D and (not e.has_method("is_alive") or e.is_alive()):
				near = minf(near, me.distance_to(e.global_position))
	var want := 0.0
	if near < 50.0:
		want = 0.5
	if near < 15.0:
		want = 1.0
	if _hurt_t < 3.0:
		want += 0.5
	# (0.52, the systems review W5) Rounds coming back: each crack past or strike beside in the last few seconds
	# adds half a step, up to Marksman's L of 3, a real gunfight's
	_fire_at = _fire_at.filter(func(t): return Time.get_ticks_msec() - int(t) < 3000)
	want += 0.5 * _fire_at.size()
	nerves = clampf(want, 0.0, 3.0)


## The heart: it races with running and fear and slows at rest; and the beat itself.
func _heart_tick(delta: float) -> void:
	var st := 1.0
	if player.get("stamina") != null and float(player.stamina_max) > 0.0:
		st = clampf(float(player.stamina) / float(player.stamina_max), 0.0, 1.0)
	var want := 70.0 + 80.0 * (1.0 - st) + 25.0 * nerves + (20.0 if player.cur_speed > float(player.walk_speed) + 0.2 else 0.0)
	heart = move_toward(heart, want, delta * (14.0 if want > heart else 4.0))
	_beat += delta * heart / 60.0
	_since_beat += delta
	if _beat >= 1.0:
		_beat -= 1.0
		_since_beat = 0.0


## How much more a heavy gun bucks than its kick alone (0.40): a belt gun or a minigun fired from the shoulder
## is a fight to hold. What tames the kick (a stock, a brake, a heavy barrel: the gun's kick mods) and a foregrip
## take the heft down with it, so the parts are what make it manageable. 1 for the guns that are not heavy.
func heft_now() -> float:
	var base := float(ArmsDB.GUNS.get(gun(), {}).get("heft", 1.0))
	if base <= 1.0:
		return 1.0
	var tame := float(spec().kick) / maxf(0.01, float(ArmsDB.GUNS[gun()].kick))   # the parts' kick mods, all together
	if fitted("foregrip"):
		tame *= 0.75
	var held := 1.0
	match gun():
		"lmg":
			if _tech(1):
				held *= lerpf(1.0, 0.6, player.crouch_k)
			if _tech(3) and player.cur_speed > 0.5:
				held *= 0.7
		"minigun":
			if _tech(3):
				held = 0.65
	return 1.0 + (base - 1.0) * clampf(tame, 0.2, 1.5) * held


## A gun's sideways kick, shot by shot: the same every time for that gun.
static func kick_pattern(g: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(g + "kick")
	var lean := rng.randf_range(-0.6, 0.6)
	var out: Array = []
	for i in 12:
		out.append(clampf(lean + sin(i * 0.9 + rng.randf() * 0.5) * 0.7 + rng.randf_range(-0.25, 0.25), -1.0, 1.0))
	return out

# ------------------------------------------------------------------ each frame

func _process(delta: float) -> void:
	visible = enabled and not (player.input_locked and player.get_parent().completed)
	_cool = maxf(0.0, _cool - delta)
	_working = maxf(0.0, _working - delta)
	if _flame_hold > 0.0:
		_flame_hold -= delta
		# Let go, or another arm taken up: the roar stops and its glow goes out with it
		if _flame_hold <= 0.0 or blade_out or not enabled or spec().mode != "flame":
			_flame_out()
	_melee_cool = maxf(0.0, _melee_cool - delta)
	_switch = maxf(0.0, _switch - delta)
	_torch_tick(delta)
	var settle := 1.0 + 0.35 * (player.calm_k() if player.has_method("calm_k") else 0.0)   # a smoke settles the hands
	var roll := 2.0 if enabled and gun() == "revolver" and _tech(2) else 1.0
	_kick = move_toward(_kick, 0.0, delta * 4.0 * settle * roll)
	_climb = move_toward(_climb, 0.0, delta * 1.5 * settle * (2.0 if _quiet > 0.12 and enabled and gun() == "machine_gun" and _tech(1) else 1.0))
	spread_now = 2.0 * shot_cone() if enabled and not blade_out and spec().mode != "rocket" else 0.0
	if Game.main and Game.main.hud:
		var glass := _aim > 0.85 and float(ArmsDB.SIGHTS.get(mount(), ArmsDB.SIGHTS[""]).zoom) >= 2.4
		Game.main.hud.set_spread(0.0 if glass else spread_now)
	if _quiet > 0.32:
		_string = 0
	_recover(delta, settle * roll)
	_nerve_tick(delta)
	_heart_tick(delta)
	_mouse_rate = lerpf(_mouse_rate, _mouse_px / maxf(delta, 0.001), 1.0 - exp(-delta * 12.0))
	_mouse_px = 0.0
	_flinch_v = move_toward(_flinch_v, 0.0, delta * 5.0)
	_quiet += delta
	_recharge(delta)
	_heal(delta)
	_hold_tick(delta)
	if _peek > 0.0:
		_peek -= delta
		if _peek <= 0.0:
			_ui()
	if not enabled:
		_set_aim(0.0, delta)
		_spin = 0.0
		_burst_left = 0   # put away mid-burst or mid-clear: neither goes on by itself
		_clearing = false
		braced = 0.0
		_both_t = -1.0
		player.carry_slow = 1.0
		return
	var s := spec()
	# The pump or bolt travels after a shot
	if _pump:
		var phase := 0.0
		if _cool > 0.0 and s.mode == "pump":
			phase = sin(clampf(1.0 - _cool / float(s.rate), 0.0, 1.0) * PI)
		elif _working > 0.0 and s.mode == "bolt":
			phase = sin(clampf(1.0 - _working / _work_len, 0.0, 1.0) * PI)
		elif s.mode in ["semi", "auto"] and _quiet < 0.08:
			phase = sin(_quiet / 0.08 * PI)   # the slide or bolt blown back by the shot, and home again
		_pump.position.z = phase * (0.1 if s.mode == "pump" else (0.06 if s.mode == "bolt" else 0.03))
		if s.mode == "rocket" and not _reloading:
			_pump.visible = shells > 0   # the rocket is gone once fired, till the next goes in
	# A revolver's cylinder turns one chamber on with each shot
	if _model and _model.has_meta("cyl"):
		if _quiet < _last_quiet:
			_cyl_turn += TAU / 6.0
		var cy: Node3D = _model.get_meta("cyl")
		cy.rotation.z = move_toward(cy.rotation.z, _cyl_turn, delta * 14.0)
	_last_quiet = _quiet
	var bob := sin(Time.get_ticks_msec() * 0.008) * 0.006 * clampf(player.cur_speed / 3.0, 0.0, 1.5)
	_sway = _sway.lerp(Vector2.ZERO, delta * 8.0)
	# In a town the weapon is on safe, carried low and pointed at the ground: no sights, no shot, no blow
	_town_t -= delta
	if _town_t <= 0.0:
		_town_t = 0.3
		var lvl = player.get_parent()
		var was := in_town
		in_town = lvl != null and lvl.has_method("on_safe") and lvl.on_safe(player.global_position)
		if in_town and not was and Game.main and Game.main.hud:
			Game.main.hud.notify("Weapon on safe in town.")
	_low = move_toward(_low, 1.0 if in_town else 0.0, delta * 3.0)
	var aiming := not in_town and not blade_out and (debug_aim or Game.held("aim") and not player.input_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _reloading and _swing <= 0.0)
	# A bolt gun stays on the sights after the shot while the aim is held; the bolt is worked on the next pull of
	# the trigger, or as soon as the aim is let go
	if s.mode == "bolt" and _bolt_due and _cool <= 0.0 and not aiming and not _reloading and not player.input_locked:
		_work_bolt()
	# Working a bolt takes the eye off the sights, till the hand has learnt to stay on the glass
	if s.mode == "bolt" and s.has("tech") and not _tech(1) and _working > 0.1:
		aiming = false
	_set_aim(1.0 if aiming else 0.0, delta)
	# the one the sights are on is posed as itself however many are about, so a shot lands on it as it is seen
	SculptForm.aim_from = player.cam.global_position if aiming and player.cam else Vector3.INF
	if aiming and player.cam:
		SculptForm.aim_dir = -player.cam.global_transform.basis.z
	if Game.main and Game.main.hud:
		Game.main.hud.ads = _aim > 0.35   # down the sights, the dot on the screen gives way to the gun's own
	# Aiming brings the sights onto the eye's own line
	var aim_off := Vector3.ZERO
	var ease_aim := smoothstep(0.0, 1.0, _aim)
	position = Vector3(0.16, -0.19, -0.5).lerp(Vector3(float(_model.get_meta("eye_x", 0.0)), -float(_model.get_meta("eye", 0.07)), float(_model.get_meta("eye_z", -0.6))), ease_aim)
	rotation = Vector3(0.02, 0.05, 0) * (1.0 - ease_aim) + (_model.get_meta("eye_rot", Vector3.ZERO) as Vector3) * ease_aim
	# Close to a wall (or a tree, a rock, a crate) the gun is drawn back and tipped up, so it does not
	# pass through it
	_tuck = move_toward(_tuck, _wall_tuck(), delta * 5.0)
	var tk := smoothstep(0.0, 1.0, _tuck)
	_holder.position = Vector3(_sway.x - tk * 0.05, bob - _kick * 0.04 + _sway.y - _switch * 0.5 - tk * 0.04, _kick * 0.12 * (1.0 - _aim * 0.6) + tk * 0.3) + aim_off
	_holder.rotation.x = _kick * 0.35 * (1.0 - _aim * 0.7) - _switch * 1.4 + tk * 0.75 - _flinch_v * 0.07   # a flinch dips the muzzle
	_holder.position.y -= _flinch_v * 0.012
	_holder.rotation.y = tk * 0.35
	_tend_k = move_toward(_tend_k, 1.0 if tending else 0.0, delta * (3.5 if tending else 5.0))
	var down := smoothstep(0.0, 1.0, _tend_k)
	_holder.position += Vector3(0.05, -0.42, 0.05) * down
	_holder.rotation.x -= 0.9 * down
	if _low > 0.0:   # low ready: the muzzle tipped down and in, the stock still at the shoulder
		var lk := smoothstep(0.0, 1.0, _low)
		_holder.position += Vector3(-0.03, -0.08, 0.04) * lk
		_holder.rotation.x -= 0.55 * lk
		_holder.rotation.y += 0.3 * lk
	if _swing > 0.0:
		_swing = maxf(0.0, _swing - delta)
		var len := 0.5 if _heavy else 0.35
		var k := 1.0 - _swing / len
		_melee_holder.visible = true
		# The arm carries the blow, the hand only turning with it as far as a wrist can: the blade sweeps on an
		# arc, from high on the right down across (a light one) or from over the shoulder down (a heavy one)
		var e := smoothstep(0.0, 1.0, k)
		if _heavy:
			_melee_holder.position = Vector3(0.02, 0.14, 0.14).lerp(Vector3(-0.06, -0.16, -0.1), e)
			_melee_holder.rotation = Vector3(0.3 - e * 0.9, 0.35 - e * 0.15, -0.2 - e * 0.1)
		else:
			_melee_holder.position = Vector3(0.08, 0.08, 0.1).lerp(Vector3(-0.16, -0.1, -0.06), e)
			_melee_holder.rotation = Vector3(-0.5 + e * 1.3, 0.4 - e * 0.9, 0.3)
		_holder.position.y -= 0.25
	elif blade_out:
		_melee_holder.visible = true
		var wind := clampf(_charge / HEAVY_HOLD, 0.0, 1.0) if _charge >= 0.0 else 0.0
		var g := 1.0 if guarding else 0.0
		var rest := Vector3(0.1, -0.12 + bob * 2.0 - _switch * 0.8 - down * 0.45, 0.12)   # near enough for the arm to hold it bent
		var guard_at := Vector3(-0.02, -0.02, 0.06)
		_melee_holder.position = rest.lerp(guard_at, g) + Vector3(0.04, 0.12, 0.14) * wind + Vector3(_sway.x, _sway.y, 0)
		_melee_holder.rotation = Vector3(-0.55 + wind * 1.0, 0.45, -0.3).lerp(Vector3(0.1, 0.15, 1.35), g)
	else:
		_melee_holder.visible = false
	# Minigun: it must spin before it speaks, and it weighs on the one who carries it
	if hold_fire and not Input.is_action_pressed("fire"):
		hold_fire = false
	var holding := not in_town and not hold_fire and Input.is_action_pressed("fire") and not player.input_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused
	if blade_out:
		_blade_tick(delta, holding)
		_trickle_back(delta)
		return
	if s.has("slow") and s.mode != "spin":
		player.carry_slow = float(s.slow)
	elif s.mode == "spin":
		_spin = move_toward(_spin, 1.0 if holding and shells > 0 and not _reloading else 0.0, delta / float(s.spin))
		if _pump:
			_pump.rotation.z += delta * 40.0 * _spin
		player.carry_slow = float(s.get("slow", 1.0))
	else:
		player.carry_slow = 1.0
	if _inspect > 0.0 and (holding or _aim > 0.05 or _reloading or _clearing or blade_out or _switch > 0.0 or _swing > 0.0):
		_stop_inspect()
	_brace_t -= delta
	if _brace_t <= 0.0:
		_brace_t = 0.12
		var was_b := braced > 0.5
		braced = _brace_check()
		if braced > 0.5 and not was_b:
			player.get_parent().sfx("shell", -18, null, 0.55)   # set down on the ledge
	if _inspect > 0.0:
		_inspect_pose(delta)
	elif _clearing:
		_clear_pose(delta)
	elif _reloading:
		_reload_pose(1.0 - _reload_t / maxf(_reload_len, 0.01), delta)
		_reload_t -= delta
		if _reload_t <= 0.0:
			_reload_step()
	else:
		_reload_rest(delta)
	if _holder.visible:
		_anim_sync()
	var fm := fire_mode()
	if _burst_left > 0 and (_switch > 0.0 or _reloading or shells <= 0 or _clearing or in_town or player.input_locked):
		_burst_left = 0
	var both := gun() == "hand_cannon" and _tech(3) and shells >= 2 and not _reloading and not _clearing and not jammed() and not hands_full and _switch <= 0.0 and _swing <= 0.0
	if not both:
		_both_t = -1.0
	if both:
		_both_tick(delta, holding)
	elif fm == "burst":
		if holding and Input.is_action_just_pressed("fire") and _burst_left <= 0 and _switch <= 0.0 and _swing <= 0.0:
			_burst_left = BURST
		if _burst_left > 0 and _cool <= 0.0:
			_burst_left -= 1
			_try_fire()
	elif holding and _switch <= 0.0 and _swing <= 0.0 and ((not s.mode in ["semi", "bolt"] and fm != "semi") or Input.is_action_just_pressed("fire")):
		_try_fire()
	_trickle_back(delta)


## The hands at work on a reload, k from 0 to 1: the gun tips toward you, the old magazine drops,
## a fresh one goes up and home with a slap, and the action is worked. A shotgun is fed shell by shell;
## a launcher takes a new rocket in at the front.
func _reload_pose(k: float, delta: float) -> void:
	_hand_k = k
	var s := spec()
	var lvl = player.get_parent() if player else null
	var tilt := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.86, 1.0, k))
	var mag: Node3D = _model.get_meta("mag") if _model and _model.has_meta("mag") else null
	if s.reload == "shell":
		# Rolled over to show the loading port, brought up before the eye
		_holder.rotation.z = lerpf(_holder.rotation.z, 0.9, delta * 10.0)
		_holder.rotation.x += 0.25
		_holder.position += Vector3(-0.03, -0.07, 0.04) + Vector3(0, sin(k * PI) * 0.01, 0)   # low enough that the hand feeding it does not cover the eye
		if not is_instance_valid(_shell_mesh):
			# The pack's own 12 gauge shell (see AmmoLook), crimp first into the tube; a plain one if it is missing
			_shell_mesh = AmmoLook.round_of("shell")
			if _shell_mesh != null:
				# Sized by the whole shell (its brass and its crimped body together) to a 12 gauge's length
				var bb := AABB()
				var first := true
				for mi in _shell_mesh.find_children("*", "MeshInstance3D", true, false):
					var a: AABB = Arms._chain(mi, _shell_mesh) * (mi as MeshInstance3D).mesh.get_aabb()
					bb = a if first else bb.merge(a)
					first = false
				_shell_mesh.scale = Vector3.ONE * (0.068 / maxf(bb.size.y, 0.001))
			else:
				var mi := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.009
				c.bottom_radius = 0.009
				c.height = 0.06
				mi.mesh = c
				mi.material_override = _mat(Color(0.7, 0.2, 0.15), 0.2, 0.5)
				_shell_mesh = mi
			_shell_mesh.rotation.x = PI / 2
		if _shell_mesh.get_parent() != _model:
			if _shell_mesh.get_parent():
				_shell_mesh.get_parent().remove_child(_shell_mesh)
			_model.add_child(_shell_mesh)
		_shell_mesh.visible = k < 0.85
		_shell_mesh.position = Vector3(0, -0.11, 0.06).lerp(Vector3(0, -0.035, -0.04), smoothstep(0.1, 0.8, k))
		return
	if _model and _model.has_meta("anim") and (_model.get_meta("anim_bones") as Dictionary).has("Rwrist"):
		# The gun's own motion does the work (see _anim_sync); only the sounds are ours
		tilt = 0.0
	# Brought up and rolled over, so the eye sees the magazine well
	# (A break action is only tipped a little: the barrels drop open toward the left hand)
	_holder.rotation.z = (0.25 if _model and _model.has_meta("brk") else 0.75) * tilt
	_holder.rotation.x += 0.32 * tilt
	_holder.position += Vector3(-0.09, 0.11, 0.06) * tilt
	if _model and _model.has_meta("brk"):
		_break_pose(k)
	elif s.mode == "rocket" and _pump:
		# A new rocket slides in at the front
		var in_k := smoothstep(0.5, 0.82, k)
		_pump.visible = k > 0.5
		_pump.position.z = -0.45 * (1.0 - in_k)
	elif mag and not _model.has_meta("anim"):
		var drop := Vector3(0, -0.32, 0.06)
		if k < 0.5:
			var d := smoothstep(0.12, 0.38, k)
			mag.position = drop * d
			mag.visible = d < 0.98
		else:
			var r := 1.0 - smoothstep(0.5, 0.78, k)
			mag.position = drop * r
			mag.visible = true
	if _model and _model.has_meta("rig"):
		# Back and up into the notch, the magazine changed, then the handle slapped home from above
		_handle_back = smoothstep(0.02, 0.1, k) * (1.0 - smoothstep(0.84, 0.87, k))
		_handle_up = smoothstep(0.08, 0.13, k) * (1.0 - smoothstep(0.81, 0.84, k))
		if k > 0.84 and k < 0.9 and _pump:
			_pump.position.z = 0.0
	if not _rl_out and k >= 0.14:
		_rl_out = true
		if lvl: lvl.sfx("mag_out", -8, null, randf_range(0.95, 1.08))
		if s.mode != "rocket":
			if lvl: lvl.sfx("mag_grab", -14)
	if not _rl_in and k >= 0.78:
		_rl_in = true
		if lvl: lvl.sfx("mag_in", -6, null, randf_range(0.95, 1.05))
		_kick = maxf(_kick, 0.25)
	# Working the action home after the fresh one is in
	if _pump and s.mode in ["auto", "semi", "bolt"] and k > 0.84 and not _model.has_meta("rig"):
		_pump.position.z = sin(clampf((k - 0.84) / 0.16, 0.0, 1.0) * PI) * (0.06 if s.mode == "bolt" else 0.04)


## A break action through its reload, k from 0 to 1: the barrels swing down on their hinge, the spent shells
## slide out of the chambers and are flicked out backwards, two fresh ones go in, and the barrels snap shut.
func _break_pose(k: float) -> void:
	var brk: Node3D = _model.get_meta("brk")
	var g := ArmsDB.look(gun())
	var open := smoothstep(0.03, 0.15, k) * (1.0 - smoothstep(0.84, 0.9, k))
	brk.rotation.x = -float(BREAK_OPEN.get(g, 0.6)) * open
	var out := smoothstep(0.16, 0.26, k)                  # the spent ones drawn back out of the chambers
	var home := 1.0 - smoothstep(0.5, 0.74, k)            # the fresh ones pushed in
	for sh in _model.get_meta("brk_shells") as Array:
		var m := sh as Node3D
		var rest: Transform3D = m.get_meta("rest")
		if k < 0.27:
			m.visible = true
			m.transform = Transform3D(rest.basis, rest.origin + Vector3(0, 0, SHELL_DRAW * out))
		elif k < 0.44:
			m.visible = false
		else:
			m.visible = true
			m.transform = Transform3D(rest.basis, rest.origin + Vector3(0, 0, SHELL_FEED * home))
	if not _rl_spent and k >= 0.26:
		_rl_spent = true
		# Both spent shells flicked out backwards and up, out of the open breech
		if is_instance_valid(_model) and _model.is_inside_tree() and player:
			for sh in _model.get_meta("brk_shells") as Array:
				var gt := (sh as Node3D).global_transform
				var b := _model.global_transform.basis
				# throw_case throws to its basis's right: given the gun's back for its right, and its own up
				var back_b := Basis(b.z, b.y, -b.x)
				Arms.throw_case(player.get_parent(), gun(), gt.origin + b.z.normalized() * 0.02, back_b, player.velocity)
	if not _rl_out and k >= 0.06:
		_rl_out = true
		var lvl = player.get_parent() if player else null
		if lvl: lvl.sfx("pump", -10, null, 1.35)   # the top lever thrown and the barrels dropped
	if not _rl_in and k >= 0.86:
		_rl_in = true
		_kick = maxf(_kick, 0.3)


## The hand cannon model's shells are one glossy red from end to end, so their heads, which face out of the
## open breech, read as rounded red noses. Painted here as a shell is: a brass head (its last quarter, mesh +z; the crimp is at -z)
## with a primer at its middle, the red hull kept from the model's own picture.
static var _shell_head_m: ShaderMaterial
static func _shell_head_mat(mesh: Mesh) -> Material:
	if _shell_head_m == null:
		var sh := Shader.new()
		sh.code = """shader_type spatial;
uniform sampler2D hull : source_color;
uniform float head_z = 0.3;
varying vec3 lp;
varying vec3 cap_n;
void vertex() {
	lp = VERTEX;
	cap_n = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
}
void fragment() {
	vec3 c = texture(hull, UV).rgb;
	float head = smoothstep(head_z - 0.02, head_z + 0.02, lp.z);
	float face = step(0.985, lp.z);              // the flat end, its smoothed normals put straight
	float r = length(lp.xy);
	float primer = (1.0 - smoothstep(0.17, 0.2, r)) * face;
	float ring = smoothstep(0.17, 0.2, r) * (1.0 - smoothstep(0.22, 0.25, r)) * face;
	vec3 brass = vec3(0.66, 0.48, 0.22) * (1.0 - 0.25 * smoothstep(0.85, 1.0, r) * face);
	ALBEDO = mix(mix(mix(c, brass, head), vec3(0.6, 0.58, 0.55), primer), vec3(0.12, 0.1, 0.08), ring);
	METALLIC = mix(0.0, 0.85, head);
	ROUGHNESS = mix(0.45, 0.4, head) + primer * 0.15;
	NORMAL = normalize(mix(NORMAL, cap_n, face));
}
"""
		_shell_head_m = ShaderMaterial.new()
		_shell_head_m.shader = sh
		var m := mesh.surface_get_material(0)
		if m is BaseMaterial3D:
			_shell_head_m.set_shader_parameter("hull", (m as BaseMaterial3D).albedo_texture)
	return _shell_head_m


## How far a break action's spent shells come back out of the chambers, and from how far behind the fresh ones go in.
const SHELL_DRAW := 0.05
const SHELL_FEED := 0.075


func _stop_inspect() -> void:
	if _inspect > 0.0:
		_inspect = 0.0
		_holder.rotation.y = 0.0


## Back to rest once a reload is over or broken off: the magazine in its place, the gun upright.
func _reload_rest(delta: float) -> void:
	_handle_back = 0.0
	_handle_up = 0.0
	_holder.rotation.z = lerpf(_holder.rotation.z, 0.0, delta * 8.0)
	if is_instance_valid(_shell_mesh):
		_shell_mesh.visible = false
	var mag: Node3D = _model.get_meta("mag") if _model and _model.has_meta("mag") else null
	if mag and mag.position != Vector3.ZERO:
		mag.position = Vector3.ZERO
		mag.visible = true
	if _pump and spec().mode == "rocket" and (_pump.position.z != 0.0 or not _pump.visible):
		_pump.position.z = 0.0
		_pump.visible = true
	if _model and _model.has_meta("brk") and (_model.get_meta("brk") as Node3D).rotation.x != 0.0:
		(_model.get_meta("brk") as Node3D).rotation.x = 0.0
		for sh in _model.get_meta("brk_shells") as Array:
			(sh as Node3D).transform = (sh as Node3D).get_meta("rest")
			(sh as Node3D).visible = true


func _reload_step() -> void:
	var s := spec()
	if reserve <= 0:
		_reloading = false
		return
	var lvl = player.get_parent()
	if s.reload == "shell":
		var two := 2 if gun() == "autoshotgun" and _tech(3) and capacity() - shells >= 2 and reserve >= 2 else 1
		shells += two
		if not Net.unlimited_ammo():
			reserve -= two
		lvl.sfx("shell", -6)
		_reload_t = float(s.reload_t) * reload_mult * (0.65 if Game.blessed("speebchef") else 1.0)
		_reload_len = _reload_t
		if shells >= capacity():
			_reloading = false
			lvl.sfx("pump", -4)
	else:
		var n := mini(capacity() + (1 if _rl_tac else 0) - shells, reserve)
		if ArmsDB.LOADS.has(gun()):
			_st[gun()].loaded = ammo_id()
		shells += n
		if not Net.unlimited_ammo():
			reserve -= n
		_reloading = false
		lvl.sfx("pump", -6, null, 1.3)
		if gun() in CHAMBERED and not _rl_tac:
			get_tree().create_timer(0.12, false).timeout.connect(func(): lvl.sfx("pump", -7, null, 1.12))   # the bolt let go
	_ui()


## A quiet gun draws its reserve back toward two magazines, so a pilgrim is never left with nothing.
func _trickle_back(delta: float) -> void:
	if _quiet < 4.0 or pack:
		return
	for g in guns:
		var m: int = Arms.mag_of(g)
		var floor_n := maxi(m * 2, 2)
		if int(_st[g].reserve) + int(_st[g].mag) >= floor_n:
			continue
		_trickle += delta * m / 10.0      # a magazine every ten seconds
		if _trickle >= 1.0:
			var n := int(_trickle)
			_trickle -= n
			_st[g].reserve = mini(int(_st[g].reserve) + n, floor_n)
			if g == gun():
				_ui()


func _recharge(delta: float) -> void:
	var gc: int = ArmsDB.GRENADES[grenade].carry
	if not pack and grenades < gc:
		_gren_t += delta
		if _gren_t >= 45.0:
			_gren_t = 0.0
			grenades += 1
			_ui()
	var gd: Dictionary = ArmsDB.GADGETS[gadget]
	if charges < int(gd.charges):
		_gadget_t += delta
		if _gadget_t >= float(gd.recharge):
			_gadget_t = 0.0
			charges += 1
			_ui()


func _heal(delta: float) -> void:
	if _heal_left <= 0.0:
		return
	var n := minf(_heal_left, 10.0 * delta)
	_heal_left -= n
	player.health = minf(player.max_health, player.health + n)
	Game.main.hud.set_health(player.health / player.max_health, true)


## The weapon light, from the light on the gun, where one looks. A fitted Gun Light shines while its key has it on;
## the pistol's own comes on by itself down the sight in the dark, or by the key.
func _torch_tick(delta: float) -> void:
	var lvl = player.get_parent()
	var env: Environment = lvl.get("env") if lvl else null
	var dark: bool = env != null and env.ambient_light_energy < 0.35
	var has: bool = visible and _torch_lens != null and is_instance_valid(_torch_lens) and _torch_lens.is_visible_in_tree() and not blade_out
	var on: bool = has and (light_on or (not _torch_fitted and _aim > 0.6 and dark))
	_torch.light_energy = move_toward(_torch.light_energy, (LIGHT_ENERGY if _torch_fitted else 6.0) if on else 0.0, delta * 40.0)
	_torch.visible = _torch.light_energy > 0.01
	if _torch_fitted and _torch_lens and is_instance_valid(_torch_lens):
		var gm := _torch_lens.material_override as StandardMaterial3D
		if gm:
			gm.emission_energy_multiplier = _torch.light_energy * 1.5
	if _torch.visible and _torch_lens and is_instance_valid(_torch_lens):
		var at: Vector3 = _torch_lens.global_transform * _torch_lens.get_aabb().get_center()
		_torch.global_transform = Transform3D(player.cam.global_transform.basis, at)


const LIGHT_ENERGY := 8.0   ## the fitted Gun Light: a little brighter and wider than the pistol's (LIGHT_CONE)
const LIGHT_CONE := 24.0
const LIGHT_RANGE := 45.0


## The gun light's key: turns the light on the gun in hand on or off.
func toggle_light() -> void:
	if blade_out or _torch_lens == null or not is_instance_valid(_torch_lens):
		if Game.main and Game.main.hud and not blade_out:
			Game.main.hud.notify_now("No light on the %s. A Gun Light fits the long guns." % spec().name)
		return
	light_on = not light_on
	player.get_parent().sfx("shell", -18, null, 2.1)
	if Game.main and Game.main.hud:
		Game.main.hud.notify_now("Gun light %s" % ("on" if light_on else "off"))


## Whether a light on the gun in hand is shining (foes see it by night: Enemy.sight_reach).
func lit() -> bool:
	return _torch != null and _torch.visible and _torch.light_energy > 1.0


## Looking down the sight narrows the view; a scope narrows it far, and darkens the edges.
func _set_aim(target: float, delta: float) -> void:
	_aim = move_toward(_aim, target, delta * 6.0 * (float(spec().aim) if enabled else 1.0))
	var zoom := float(ArmsDB.SIGHTS.get(mount(), ArmsDB.SIGHTS[""]).zoom) if enabled else 1.0
	if enabled and built_glass(gun(), Game.mounts_of(gun())):
		zoom = maxf(zoom, float(spec().zoom))
	elif enabled and mount() == "" and spec().has("iron_zoom"):
		zoom = float(spec().iron_zoom)   # a long gun's own iron sights draw the eye in a little
	var f: float = Game.fov / lerpf(1.0, zoom, _aim)
	if absf(player.cam.fov - f) > 0.01:
		player.cam.fov = f
	var scoped := enabled and _aim > 0.85 and zoom >= 2.4
	scoped_now = scoped
	_scope_drift(delta, scoped, enabled and _aim > 0.85)
	_holder.visible = not scoped and not blade_out
	_show_dots()


## Guns whose bolt closes on a round: reloaded before they run dry, one stays in the chamber (a magazine and one)
const CHAMBERED := ["pistol", "pistol9", "smg", "machine_gun", "carbine", "sniper", "autoshotgun"]
const TACTICAL_K := 0.85   ## a magazine changed with a round still in the chamber: nothing to work
const EMPTY_K := 1.1       ## run dry: the bolt must be worked as well

## The settings each automatic's selector has, in the order the switch goes round
const FIRE_MODES := {"smg": ["auto", "burst", "semi"], "machine_gun": ["auto", "burst", "semi"], "pistol9": ["auto", "semi"], "lmg": ["auto", "semi"]}
const FIRE_MODE_NAMES := {"auto": "Full auto", "burst": "Burst", "semi": "Single"}
const BURST := 3


## The fire mode the gun in hand is set to ("" if it has no selector).
func fire_mode() -> String:
	return fire_mode_of(gun())


## Turns a gun with loads (ArmsDB.LOADS) to the next one the pack holds. What is in the tube now goes back into
## the pack and the new load goes in, as a reload.
func switch_load() -> void:
	var ls: Array = ArmsDB.LOADS.get(gun(), [])
	if ls.size() < 2 or blade_out or _reloading:
		return
	var at := ls.find(ammo_id())
	var nxt := ""
	for i in range(1, ls.size()):
		var id := str(ls[(at + i) % ls.size()])
		if not pack or pack.count(id) > 0 or Net.unlimited_ammo():
			nxt = id
			break
	if nxt == "" or nxt == ammo_id():
		if Game.main and Game.main.hud:
			Game.main.hud.notify_now("No other rockets in the pack.")
		return
	var a: Dictionary = Game.arms_now()
	if not a.get("loads") is Dictionary:
		a["loads"] = {}
	a.loads[gun()] = nxt
	player.get_parent().sfx("shell", -16, null, 1.4)
	if Game.main and Game.main.hud:
		Game.main.hud.notify_now("%s: %s" % [spec().name, Items.iname(nxt)])
	if shells > 0 and loaded_id() != nxt:
		unload()
		reload_tap()
	_ui()


## The fire mode a gun's selector was left at ("" if it has no selector).
static func fire_mode_of(g: String) -> String:
	var ms: Array = FIRE_MODES.get(g, [])
	if ms.is_empty():
		return ""
	var fm = Game.arms_now().get("fmode", {})
	var m := str(fm.get(g, ms[0])) if fm is Dictionary else str(ms[0])
	return m if m in ms else str(ms[0])


## Turns the selector to the next setting.
func switch_fire_mode() -> void:
	if ArmsDB.LOADS.has(gun()):
		switch_load()
		return
	var ms: Array = FIRE_MODES.get(gun(), [])
	if ms.size() < 2 or blade_out:
		return
	var nxt := str(ms[(ms.find(fire_mode()) + 1) % ms.size()])
	var a: Dictionary = Game.arms_now()
	if not a.get("fmode") is Dictionary:
		a["fmode"] = {}
	a.fmode[gun()] = nxt
	_burst_left = 0
	player.get_parent().sfx("shell", -16, null, 1.7)
	if Game.main and Game.main.hud:
		Game.main.hud.notify_now("%s: %s" % [spec().name, FIRE_MODE_NAMES[nxt]])
	_ui()


## Shots from new to worn right out, by gun. Wear is kept only in the waste.
const LIFE := {"pistol": 1500, "pistol9": 2000, "revolver": 1500, "hand_cannon": 600, "smg": 2500, "machine_gun": 3000,
	"lmg": 4000, "minigun": 6000, "shotgun": 1200, "autoshotgun": 1200, "sniper": 800, "carbine": 1000}
const JAM_FROM := 60.0   ## below this condition a gun begins to jam
const JAM_MAX := 0.05    ## the chance a shot leaves the gun jammed when it is worn right out
const CLEAR_T := 1.2     ## seconds to clear a jam (quicker with practice)
const CLEAN_COST := {"oil": 1, "cloth": 1}   ## cleaned and oiled at a workbench: as good as new


## How a gun has worn, 100 new to 0 worn out.
static func cond_of(g: String) -> float:
	var c = Game.arms_now().get("cond", {})
	return clampf(float(c.get(g, 100.0)), 0.0, 100.0) if c is Dictionary else 100.0


static func jam_chance(c: float) -> float:
	if c >= JAM_FROM:
		return 0.0
	var k := (JAM_FROM - c) / JAM_FROM
	return JAM_MAX * k * k


func jammed() -> bool:
	return bool(_st.get(gun(), {}).get("jam", false))


func set_jammed(v: bool) -> void:
	if _st.has(gun()):
		_st[gun()]["jam"] = v
	_ui()


## Each shot wears the gun a little (better-worked guns slower); a worn one may stick on the next round.
func _wear_shot(g: String) -> void:
	if not Game.wasteland or not LIFE.has(g):
		return
	var a: Dictionary = Game.arms_now()
	if not a.get("cond") is Dictionary:
		a["cond"] = {}
	var c := maxf(0.0, cond_of(g) - 100.0 / float(LIFE[g]) * (1.0 - 0.12 * Game.tier_of(g)))
	a.cond[g] = c
	if randf() < jam_chance(c):
		jams += 1
		set_jammed(true)


func _start_clear() -> void:
	if _clearing or not jammed():
		return
	_stop_inspect()
	_reloading = false
	_clearing = true
	var b := 1.0
	var sk = _skills()
	if sk:
		b = float(sk.use_bonus(gun()).reload)
	_clear_t = CLEAR_T * b
	player.get_parent().sfx("mag_grab", -12, null, 0.9)


## The gun tipped over and the action worked hard: the stuck round flicked out.
func _clear_pose(delta: float) -> void:
	_clear_t -= delta
	var e := clampf(_clear_t * 4.0, 0.0, 1.0)
	_holder.rotation.z = lerpf(_holder.rotation.z, 0.7 * e, delta * 10.0)
	_holder.position += Vector3(-0.04, 0.03, 0.04) * e
	if _clear_t <= 0.0:
		_clearing = false
		if shells > 0:
			shells -= 1   # the stuck round is lost
		_eject()
		player.get_parent().sfx("pump", -5, null, 1.15)
		set_jammed(false)


## Reload held: past a moment the hand feels how many rounds are left; held on, the gun is unloaded into the pack.
const CHECK_HOLD := 0.45
const UNLOAD_HOLD := 1.5


func _hold_tick(delta: float) -> void:
	if _r_held < 0.0:
		return
	if not enabled or not Input.is_action_pressed("reload") or blade_out or player.input_locked:
		_r_held = -1.0
		return
	_r_held += delta
	if _r_stage == 0 and _r_held >= CHECK_HOLD:
		_r_stage = 1
		check_ammo()
	elif _r_stage == 1 and _r_held >= UNLOAD_HOLD:
		_r_stage = 2
		unload()


## Feels the magazine: a practised hand knows the count; a green one only roughly.
func check_ammo() -> String:
	if blade_out:
		return ""
	inspect()
	_peek = 2.5
	var cap := maxi(1, capacity())
	var k := float(shells) / float(cap)
	var sk = _skills()
	var lv: int = int(sk.use_level(gun())) if sk else 9
	var says := ""
	if shells <= 0:
		says = "Empty."
	elif lv >= 3 or cap <= 8:
		says = "%d in the gun." % shells
	elif k > 0.85:
		says = "It feels full."
	elif k > 0.6:
		says = "Most of a magazine."
	elif k > 0.35:
		says = "About half."
	else:
		says = "Only a few left."
	if jammed():
		says += " It is jammed."
	if Game.main and Game.main.hud:
		Game.main.hud.notify(says)
	_ui()
	return says


## Takes every round out of the gun and back into the pack.
func unload() -> void:
	if blade_out or _reloading or shells <= 0 or spec().mode == "flame":
		return
	_stop_inspect()
	_clearing = false
	var n := shells
	shells = 0
	if not Net.unlimited_ammo():
		if pack and ArmsDB.LOADS.has(gun()):
			pack.add(loaded_id(), n)   # back as what it was, whatever load is chosen now
		else:
			reserve += n
	set_jammed(false)
	player.get_parent().sfx("mag_grab", -10, null, 0.95)
	if Game.main and Game.main.hud:
		Game.main.hud.notify("Unloaded: %d back in the pack." % n)
	_ui()


## How deep a piece of timber a round from this gun goes through as it leaves: as deep as the real round goes
## into pine (Calibres), harder loads further, soft ones less.
func pen_depth(g: String, s: Dictionary) -> float:
	return pen_at(g, s, Calibres.speed(g, Game.mounts_of(g)))


static func pen_at(g: String, s: Dictionary, v: float) -> float:
	return Calibres.pine_m(g, v) * clampf(0.5 + 0.5 * float(s.get("pierce", 1.0)), 0.5, 2.0)


## Sends a round on its way from `from`, with `left` metres still to go, at the speed it has there.
## kept: the share of its force left (cover or bodies already passed); flesh: how much flesh it can still go
## through; passed: the bodies it has been through, not to be struck again.
func _loose(s: Dictionary, origin: Vector3, dir: Vector3, from: Vector3, left: float, dmg_m: float, pen: float,
		v := -1.0, flesh := -1.0, passed: Array = []) -> void:
	var b := Slug.new()
	b.arms = self
	b.gun_id = gun()
	b.origin = origin
	b.dir = dir
	var v0 := Calibres.speed(gun(), Game.mounts_of(gun()))
	b.speed = v0 if v < 0.0 else v
	b.lift = Calibres.zero_lift(gun(), v0)
	b.grav = GRAVITY
	b.left = left
	b.dmg = float(s.dmg) * dmg_m
	b.falloff = float(s.falloff)
	b.crit = float(s.crit)
	b.pierce = float(s.get("pierce", 1.0))
	b.pen = pen
	b.flesh = Calibres.flesh_m(gun(), b.speed) * load_depth(b.pierce) if flesh < 0.0 else flesh
	b.passed = passed.duplicate()
	b.harm = "shot" if int(s.pellets) > 1 else "bullet"
	b.shooter = player
	b.shot = _shot_n
	if v >= 0.0:
		b._carried = true   # already in flight from the near reach (out of cover or a body): no head start
		b.vel = dir * v
	player.get_parent().add_child(b)
	b.global_position = from


## Whether a round that struck cover at `at`, going along dir, comes out the far side within depth.
## Returns {"out": where it leaves, "k": the share of its energy kept, "thick": the timber it was worth}, or {}
## when it stays in. steel: the round's steel for its pine (Calibres.steel_k), for sheet iron.
const HOLLOW_REACH := 4.0   ## how far through a hollow thing (a cart, a drum, a shed) its far side is looked for

static func through(space: PhysicsDirectSpaceState3D, at: Vector3, dir: Vector3, depth: float, steel := 0.01, entered: Object = null) -> Dictionary:
	if depth <= 0.0:
		return {}
	if entered and entered.has_meta("hard"):
		return {}   # built of stone or iron, or stone and earth of the waste: no round goes through that
	# How far beyond to look for its far side: as deep as the round goes in timber; further in what is worth less
	# than timber a metre (straw, brush), and in a hollow thing (a cart, a drum) as far as it is drawn
	var reach := depth
	if entered:
		if entered.has_meta("crossed"):
			reach = HOLLOW_REACH
		else:
			var per := float(Calibres.PINE_PER_M.get(Calibres.mat_of(entered), 1.0))
			reach = minf(HOLLOW_REACH, depth / maxf(per, 0.05))
	# Looked for from beyond: the far face of the cover, back toward where it went in. What stands beyond it
	# (another piece, out past this one) is passed over: only the far side of what it went into counts.
	var q := PhysicsRayQueryParameters3D.create(at + dir * (reach + 0.02), at + dir * 0.005, 1)
	q.hit_back_faces = false
	q.hit_from_inside = false
	var r := space.intersect_ray(q)
	var skip: Array[RID] = []
	while entered and not r.is_empty() and r.collider != entered and skip.size() < 4:
		skip.append((r.collider as CollisionObject3D).get_rid())
		q.exclude = skip
		r = space.intersect_ray(q)
	if r.is_empty() or (r.collider as Object).has_meta("hard"):
		return {}   # out of reach, or built of stone or iron (WBuilder): no round goes through that
	# How much timber that is worth: as deep as it is drawn times what it is made of, or for a hollow thing
	# (a cart, a fence, a drum) the boards or sheet it really has (Calibres.STUFF)
	var thick := Calibres.pine_of(r.collider, at.distance_to(r.position), steel)
	if thick > depth:
		return {}
	# What it keeps of its energy, as through a body: none at the very edge of its reach
	return {"out": r.position + dir * 0.03, "k": 1.0 - thick / depth, "thick": thick}


## A round glancing off what it struck: on it goes along `off`, slower, and never glances again nor harms
## anyone but a foe (a glance does not come back on the one who fired, nor on a friend).
func _glance_on(s: Dictionary, origin: Vector3, off: Vector3, from: Vector3, left: float, dmg: float, v: float, passed: Array) -> void:
	if left <= 1.0 or v < 60.0:
		return
	var b := Slug.new()
	b.arms = self
	b.gun_id = gun()
	b.origin = origin
	b.dir = off
	b.speed = v
	b.vel = off * v
	b.grav = GRAVITY
	b.left = minf(left, 120.0)
	b.dmg = dmg
	b.falloff = float(s.falloff)
	b.crit = 1.0
	b.pierce = float(s.get("pierce", 1.0)) * 0.7   # flattened by the blow
	b.flesh = Calibres.flesh_m(gun(), v) * 0.6
	b.passed = passed.duplicate()
	b.harm = "shot" if int(s.pellets) > 1 else "bullet"
	b.shooter = player
	b.shot = _shot_n
	b.glanced = true
	b._carried = true
	player.get_parent().add_child(b)
	b.global_position = from


## How much deeper into flesh a load goes than a plain round: piercing rounds hold together, hollow points open.
static func load_depth(pierce: float) -> float:
	return 1.5 if pierce >= 1.5 else (0.6 if pierce < 0.8 else 1.0)


## How deep a round goes, for one the real tables do not know (the far arms): a pistol's.
static func _deep_enough(flesh: float) -> float:
	return flesh if flesh > 0.0 else 0.45


## The nearer of what a ray met and a leg in its way (Anatomy.leg_ray: legs have no shapes of their own).
static func _or_leg(lvl: Node, r: Dictionary, from: Vector3, to: Vector3, but: Array) -> Dictionary:
	if not "foes" in lvl:
		return r
	var among: Array = lvl.foes.values()
	if "beasts" in lvl and lvl.beasts is Dictionary:
		among.append_array(lvl.beasts.values())
	var end: Vector3 = r.position if not r.is_empty() else to
	var l := Anatomy.leg_ray(among, from, end, but)
	return l if not l.is_empty() else r


## Through a leg and on: there is little of it to stop a round.
static func through_leg(r: Dictionary, dir: Vector3, flesh: float) -> Dictionary:
	if flesh < 0.2:
		return {}
	return {"out": (r.position as Vector3) + dir * 0.15, "k": 1.0 - 0.12 / flesh, "thick": 0.12}


## Whether a round that struck a body at `at`, going along dir, comes out of its back within depth metres of
## flesh. Returns {"out": where it leaves, "k": the share of its energy kept, "thick": how much it went
## through}, or {} when it stays in. Only that body's own shapes count (its hit shapes, PR 149).
static func through_body(space: PhysicsDirectSpaceState3D, at: Vector3, dir: Vector3, depth: float, body: Object) -> Dictionary:
	if depth <= 0.0 or not (body is CollisionObject3D):
		return {}
	var co := body as CollisionObject3D
	var ex: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(at + dir * (depth + 0.02), at + dir * 0.005, maxi(co.collision_layer, 1) | SculptForm.HIT_LAYER)
		q.hit_back_faces = false
		q.hit_from_inside = false
		q.exclude = ex
		var r := space.intersect_ray(q)
		if r.is_empty():
			return {}   # its far side is beyond reach: the round stays in
		if SculptForm.foe_of(r.collider) == body:
			var thick := at.distance_to(r.position)
			if thick > depth:
				return {}
			return {"out": r.position + dir * 0.03, "k": 1.0 - thick / depth, "thick": thick}
		ex.append(r.rid)   # something else stands behind it: look past that
	return {}


## Rested: the gun is shouldered, still, and there is a ledge, a rock or a crate top just under it.
const BRACE_REST := 0.7   ## the kick left resting a gun on something
const BRACE_POD := 0.35   ## and with a grip-pod's legs out


func _brace_check() -> float:
	if _aim < 0.6 or blade_out or player.cur_speed > 0.6 or not player.is_inside_tree():
		return 0.0
	var cam := player.cam
	var fwd := -cam.global_transform.basis.z
	var flat := Vector3(fwd.x, 0.0, fwd.z)
	if flat.length() < 0.3:
		return 0.0
	flat = flat.normalized()
	var from := cam.global_position + flat * 0.55 + Vector3.UP * 0.05
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7, 1)
	q.exclude = [player.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty() or (r.normal as Vector3).y < 0.6:
		return 0.0
	var drop := from.y - (r.position as Vector3).y
	return 1.0 if drop > 0.15 and drop < 0.62 else 0.0


## Melee with the gun shouldered: the butt driven forward. Little harm, but it rocks what it meets back on its heels.
const BUTT_BLOW := {"dmg": 16.0, "reach": 2.1, "arc": 0.65, "harm": "blunt", "pierce": 1.0}
const BUTT_COST := 6.0
static var butts := 0   ## (for the tests)


func butt_strike() -> void:
	if _melee_cool > 0.0 or _swing > 0.0 or _clearing:
		return
	if not player.spend(BUTT_COST):
		return
	butts += 1
	_melee_cool = 0.6
	_reloading = false
	_burst_left = 0
	_kick = minf(1.0, _kick + 0.6)   # thrust forward and back
	var m: Dictionary = BUTT_BLOW.duplicate()
	m.dmg = float(m.dmg) * clampf(sqrt(heft_now()), 0.8, 1.6)
	player.get_parent().sfx("swing", -9, null, 0.75)
	get_tree().create_timer(0.1, false).timeout.connect(func(): _melee_hit(m, true, false))


func _ui() -> void:
	if not enabled:
		return
	var hud = Game.main.hud
	# The line under the rounds says only what the hotbar does not (0.51): the gun, its parts, the grenades and
	# the kit are all on the hotbar already. Left here: the fire mode, a jam, and a streak ready to call
	var bits: Array = []
	if blade_out:
		hud.set_ammo(-1, 0)
	else:
		hud.set_ammo(shells, capacity(), reserve if not Net.unlimited_ammo() else -2)
		if not Game.ammo_counter and _peek <= 0.0:
			hud.ammo_label.text = ""   # set to show only when the rounds are felt for (hold reload)
		if fire_mode() != "":
			bits.append(FIRE_MODE_NAMES[fire_mode()])
		if jammed():
			bits.append("JAMMED")
	var ready = player.get_parent().get("streaks_ready")
	if ready is Array and not ready.is_empty():
		bits.append("[H] " + Streaks.KINDS[ready[0]].name + (" +%d" % (ready.size() - 1) if ready.size() > 1 else ""))
	hud.set_kit("     ".join(bits))
	hud.hotbar.arms = self
	hud.hotbar.queue_redraw()


## How much a turn of the mouse moves the view now: slower as the view narrows, so the crosshair
## moves across the world at the same pace on screen, times the player's own aiming setting.
func look_scale() -> float:
	if _aim <= 0.0 or not enabled or blade_out:
		return 1.0
	var zoomed := player.cam.fov / maxf(1.0, Game.fov)
	return lerpf(1.0, zoomed * Game.aim_sens, _aim)


var scoped_now := false   ## looking through a scope (Hasten then holds the breath instead)
var _breath := 1.0     ## the held breath left (1 full): held down the sights it stills the rise and fall, then runs out
var _gasp := 0.0       ## out of breath: the hold shakes until it is drawn back
var _drift_t := 0.0
var _drift := Vector2.ZERO


## Down the sights the hand is seen (0.45, Marksman): the sights wander by the rank with this kind of gun, the
## body's hold, the nerves and the heart. Five parts, as trainers that trace the muzzle show it: a slow drift, a
## figure-of-eight loop, the rise and fall of the breath (with its natural pause), a jolt at each heartbeat and a
## fine tremor. The hold is wide as the gun comes up and settles in a second or two (a practised hand keeps
## settling for some seconds more; a green one never does), then tires after eight seconds with a handgun or
## eleven with a long gun. Hold Hasten, standing still, to hold the breath: the rise and fall stops and the hold
## steadies a little, for 3 s with a green hand up to 10 at the top. The sway moves the view itself, so it really
## is where the shot goes.
func _scope_drift(delta: float, scoped: bool, aiming := false) -> void:
	var on := scoped or aiming
	var r := rank()
	var c := Marksman.cls(gun())
	var limit := Marksman.at(Marksman.BREATH, r) * (1.5 if gun() == "sniper" and _tech(2) else 1.0)
	var holding := on and Input.is_action_pressed("run") and player.cur_speed < 0.6 and _gasp <= 0.0 and _breath > 0.0
	if holding:
		_breath = maxf(0.0, _breath - delta / limit)
		if _breath <= 0.0:
			_gasp = 2.0
			heart = minf(180.0, heart + 15.0)
	else:
		_breath = minf(1.0, _breath + delta / 3.0)
		_gasp = maxf(0.0, _gasp - delta)
	_aim_t = _aim_t + delta if on else 0.0
	_drift_t += delta
	if not holding:
		_breath_t += delta * heart / 70.0   # a racing heart breathes faster too
	var want := Vector2.ZERO
	if on:
		var amp := sway_amp(scoped) * _settle(r, c) * (1.0 if _gasp <= 0.0 else 2.0)
		var t := _drift_t
		var f := 0.7 if c == "long" else 1.5
		var drift := Vector2(sin(t * 1.9) * 0.6 + sin(t * 3.1 + 1.0) * 0.4, sin(t * 1.3 + 2.0) * 0.6 + sin(t * 2.7) * 0.4) * 0.55
		var eight := Vector2(sin(TAU * f * t), 0.5 * sin(2.0 * TAU * f * t + 0.6)) * 0.6
		var tremor := Vector2(sin(t * 57.0), sin(t * 63.0 + 1.0)) * 0.12 * (1.5 - float(r) / 20.0)
		var pulse := Vector2(0.15, 1.0) * 0.3 * exp(-_since_beat / 0.12) * heart / 70.0
		want = (drift + eight + tremor + pulse) * amp * (0.75 if holding else 1.0)
		# The breath: two seconds of rise and fall, then the natural pause, where the shot belongs
		var ph := fmod(_breath_t, 4.5)
		if ph < 2.0 and not holding:
			want.y += (1.0 - cos(TAU * ph / 2.0)) * 0.5 * lerpf(1.0, 0.4, float(r) / 20.0) * amp
	var step := want - _drift
	_drift = want
	player.yaw += step.x
	player.pitch += step.y
	Game.main.hud.set_scope(scoped, _breath)


## The hold as the sights come up, settle and tire: 1.8 times at first, down to 1 within a second or two (to 0.8
## between 2 and 6 s for a practised hand, rank 10 and up), then a third worse each second past the limit.
func _settle(r: int, c: String) -> float:
	var k := 1.0 + 0.8 * exp(-_aim_t / 0.8)
	if r >= 10:
		k *= lerpf(1.0, 0.8, smoothstep(2.0, 6.0, _aim_t) * float(r - 10) / 10.0)
	var tire := 8.0 if c == "hand" else 11.0
	if _aim_t > tire:
		k *= minf(2.5, 1.0 + 0.3 * (_aim_t - tire))
	return k


## How far the sights sway (radians, about one standard deviation each way): the hand's sway at this rank with
## this kind of gun, by the body's hold, the nerves, the hands today, the sight (a glass steadies the eye, a dot a
## little), the gun's own practice, and the heart (a practised hand barely minds a racing one).
func sway_amp(scoped: bool) -> float:
	var g := gun()
	var r := rank()
	var c := Marksman.cls(g)
	var amp := Marksman.sway_sigma(g, r) * pos_k(c) * nerve_k() * hands_k() * parts_k()
	var sg: Dictionary = ArmsDB.SIGHTS.get(mount(), ArmsDB.SIGHTS[""])
	var glass := 0.7 if scoped else lerpf(0.7, 1.0, clampf((float(sg.spread) - 0.15) / 0.45, 0.0, 1.0))
	amp *= glass
	var sk = _skills()
	if sk:
		amp *= 1.0 - 0.03 * sk.hand_level(g)
	if g == "rocket" and _tech(2):
		amp *= 0.6
	amp *= 1.0 + maxf(0.0, heart - 70.0) / 85.0 * lerpf(1.0, 0.1, float(r) / 20.0)
	return amp * 0.001


func sway(rel: Vector2) -> void:
	_sway += Vector2(-rel.x, rel.y) * 0.00012 * (1.0 - _aim * 0.7)
	_mouse_px += rel.length()


## The kick comes back off the sights as the hand recovers: in about a third of the rank's split time (1.5 s for
## a green hand down to 0.18 at the top), slower for a gun that bucks hard. Not all of it: a green hand brings back
## 60% and leaves the rest for you to pull down; a master brings back 95%.
func _recover(delta: float, settle: float) -> void:
	if _rec == Vector2.ZERO:
		return
	var r := rank()
	var kt: Array = Marksman.KICK.get(ArmsDB.look(gun()), [20.0, 4.0, 1.0]) if enabled else [0.0, 0.0, 1.0]
	var tau := maxf(0.03, Marksman.at(Marksman.RECOVER, r) / 3.0 * float(kt[2]) / maxf(0.5, settle))
	if enabled and gun() == "machine_gun" and _tech(1) and _quiet > 0.12:
		tau *= 0.5   # short bursts: the climb settles twice as fast between them
	var back := _rec * (1.0 - exp(-delta / tau))
	var share := lerpf(0.6, 0.95, float(r) / 20.0)
	player.yaw -= back.x * share
	player.pitch -= back.y * share
	_rec -= back
	if _rec.length() < 0.00002:
		_rec = Vector2.ZERO


# ------------------------------------------------------------------ firing

## One breath of the flamethrower: a cone of fire that burns all it reaches, and now and then
## leaves the ground alight where it falls.
func _flame(s: Dictionary, lvl) -> void:
	var cam := player.cam
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var tip: Vector3 = _model.to_global(_model.get_meta("tip")) if _model else origin + fwd
	var far := float(s.range) / float(ArmsDB.GUNS.flamer.range)
	var reach := float(s.range)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * reach, 1)
	q.exclude = [player.get_rid()]
	var wall := space.intersect_ray(q)
	if not wall.is_empty():
		reach = origin.distance_to(wall.position) + 0.8
	# The stream of lit fuel from the nozzle, thrown along where the eye looks and spent against what it meets
	Arms.flame_jet(lvl, tip, (origin + fwd * minf(reach, 8.0) - tip).normalized(), _string % 3 == 0, far,
			minf(reach, float(s.range)) if not wall.is_empty() else -1.0, float(s.rate))
	# The roar of it, held while the trigger is; and the gun's mouth lit orange
	if _flame_snd == null:
		_flame_snd = AudioStreamPlayer.new()
		_flame_snd.stream = Arms.flame_loop()
		_flame_snd.bus = Game.bus_of("flame")
		_flame_snd.volume_db = FLAME_DB
		add_child(_flame_snd)
	if not _flame_snd.playing:
		_flame_snd.play()
		lvl.sfx("whoosh", -5, null, 0.7)   # the fuel catching as it first comes
	_flame_hold = 0.16
	if _flash:
		_flash.light_color = Color(1.0, 0.55, 0.2)
		_flash.light_energy = randf_range(2.2, 3.4)
	if _string % 3 == 0:
		Net.fx("gun:flamer", origin, fwd)
	var hits := {}
	var dmg := float(s.dmg) * damage_mult * tier_mult()
	for e in lvl.get("enemies") if lvl.get("enemies") != null else []:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var to: Vector3 = e.global_position + Vector3(0, 0.6, 0) - origin
		if to.length() < reach + 0.5 and fwd.dot(to.normalized()) > float(s.get("cone", 0.88)):
			hits[e] = dmg
	if not hits.is_empty():
		Arms.deal(hits, fwd, "fire")
		_practise("flamer", hits)
	if _string % 7 == 0:
		var land: Vector3 = wall.position if not wall.is_empty() else origin + fwd * reach
		var dq := PhysicsRayQueryParameters3D.create(land + Vector3.UP, land + Vector3.DOWN * 6.0, 1)
		var g := space.intersect_ray(dq)
		if not g.is_empty():
			Thrown.burn(lvl, g.position, 1.6, dmg * 1.2, 3.0, true, true)


var _flame_snd: AudioStreamPlayer
var _flame_hold := 0.0


## The flamethrower stops: its roar cut off, and the orange glow at its mouth put out.
func _flame_out() -> void:
	_flame_hold = 0.0
	if _flame_snd and _flame_snd.playing:
		_flame_snd.stop()
		player.get_parent().sfx("whoosh", -12, null, 0.8)   # the last of it, cut off
	if _flash and not _flash_mesh.visible:
		_flash.light_energy = 0.0
## How loud one's own shot is played: the recordings are sharp cracks, quiet beside a growl, so they go in hot
## (the Guns line has a limiter). The flamer's roar never stops while held, so it sits well under them.
const CLIMB_MAX := 1.2    ## how far a held burst's climb builds (shots' worth / 10)
const AUTO_KICK := 0.22   ## the Machine Gun's kick: the automatics climb by their kick against it
const GUN_DB := 9.0
const FLAME_DB := -4.0
## Each gun as loud as its round: real loudness (peak dB SPL at the shooter) mapped into the game at
## 0.4 dB a dB about the pump shotgun, so a 9 mm sits about 1.5 dB under it and the Mosin about 3 dB over
## (as heard through the Guns limiter). The automatics sit 1 dB (the minigun 2) under their round, or a
## held burst buries all else. Rifle-class shots also carry their weight in the files
## (tools/make_calibre_audio.py). Played at dB, before the MIX; SHOTGUN_REPORT.md has the table.
const SHOT_DB := {
	"pistol": -0.5,        # .45 ACP, ~157 dB
	"smg": 8.5,            # 9x19 from a short SMG, ~158
	"pistol9": 0.5,        # 9x19 pistol, ~160
	"shotgun": 5.5,        # 12 gauge, 18.5 in, ~161.5: the heaviest low end, in its file
	"autoshotgun": 6.0,    # 12 gauge, 18.5 in, ~161.5
	"revolver": 10.0,      # .454 Casull (0.40: was a .357, ~164), ~165
	"hand_cannon": 9.5,    # sawed-off 12 gauge, ~165.5: louder and harsher (played a little higher)
	"machine_gun": 8.0,    # 5.56x45, 14.5 in, ~165.5
	"carbine": 12.0,       # 7.62x51, 22 in, ~167 (the rifle's take, deepened)
	"lmg": 8.5,            # 7.62x51 belt gun, ~167
	"minigun": 8.5,        # 7.62x51, ~167
	"sniper": 8.5,         # 7.62x54R bolt rifle, ~168.5: the loudest
	"rocket": -2.0,        # the launcher's whoosh was made full and loud already
}
## A suppressed shot, by the same rule: a 9 mm can about 130 dB, a rifle's about 137-140, so some 25-30 dB under
## the bare shot. Played about 20 dB under it for a pistol, SMG or shotgun: still a gunshot, loud close by, as a real
## one is. A rifle stays about 15 under, its bullet's crack untouched; a revolver's cylinder gap lets most of it out.
const SUPP_DB := {"pistol": -10.0, "smg": -10.5, "pistol9": -9.5, "revolver": -3.0, "shotgun": -5.0, "autoshotgun": -5.0,
	"hand_cannon": 0.0, "machine_gun": -2.0, "carbine": 0.0, "lmg": -1.0, "sniper": 0.0, "minigun": -1.0}
const HEAVY_SUPP_DB := -3.0   ## the heavy suppressor, quieter again
## Each gun's suppressed shot (tools/make_supp_audio.py): its own kind's slap through the can, its action
## cycling, and from a rifle the bullet's crack, which no suppressor takes away.
const SUPP_SOUND := {"pistol": "supp_pistol", "pistol9": "supp_pistol", "revolver": "supp_pistol", "smg": "supp_smg",
	"machine_gun": "supp_rifle", "carbine": "supp_rifle", "lmg": "supp_rifle", "sniper": "supp_rifle", "minigun": "supp_rifle",
	"shotgun": "supp_shotgun", "autoshotgun": "supp_shotgun", "hand_cannon": "supp_shotgun"}


static func supp_sound(g: String) -> String:
	return str(SUPP_SOUND.get(g, "supp"))
const SHOT_PITCH := {"hand_cannon": 1.06, "carbine": 0.93}
const REMOTE_DB := -2.0       ## another pilgrim's shot, beside one's own
const FOE_DB := -5.0          ## a foe's shot, beside one's own with the same round


## How loud a gun's shot is played (by the gun's name; a sound's name for anything else).
static func shot_db(g: String, quiet := false) -> float:
	if quiet:
		return float(SUPP_DB.get(g, -4.0))
	return float(SHOT_DB.get(g, GUN_DB))


## The code-made shot (Game.sim_shots) one fires: [take, volume dB, peak dB SPL at one's own ear]. The take and level
## follow what is on the gun: a brake or a can has its own takes, a compensator, flash hider, heavy can or barrel
## moves the level as the model gives (GunSim.GUNS), and under a roof the shot rings in a ruin's room.
static func sim_own(g: String, parts: Array, quiet: bool, indoors: bool) -> Array:
	if g == "rocket":
		var rt := "gs_rocket_room" if indoors else "gs_rocket"
		var rl := BlastSim.LAUNCH_OWN + (1.5 if indoors else 0.0)
		return [rt, BlastSim.vol(rt, rl), rl]
	var row: Dictionary = GunSim.GUNS.get(g, {})
	if row.is_empty():
		return []
	var look := func(p): return str(ArmsDB.ATTACHMENTS.get(p, {}).get("look", p))
	var has := func(id: String) -> bool: return parts.any(func(p): return look.call(p) == id)
	var take := "gs_" + g
	var l := float(row.ear)
	if quiet:
		take += "_supp"
		l = float(row.supp)
		if has.call("heavy_suppressor"):
			l = float(row.ear) + float(row.dev.heavy_suppressor)
	elif has.call("muzzle_brake"):
		take += "_brake"
		l = float(row.brake)
	else:
		for d in ["compensator", "flash_hider"]:
			if has.call(d):
				l += float(row.dev[d])
		if indoors:
			take += "_room"
			l += float(row.room) - float(row.ear)
	for b in ["long_barrel", "sawn_barrel"]:
		if has.call(b):
			l += float(row.barrel[b])
	return [take, GunSim.vol(take, l), l]


static func shot_pitch(g: String) -> float:
	return float(SHOT_PITCH.get(g, 1.0))
static var _flame_loop: AudioStreamWAV
static var _smoke_m: StandardMaterial3D


## The flamethrower's roar, made to loop.
static func flame_loop() -> AudioStreamWAV:
	if _flame_loop == null:
		_flame_loop = (load("res://assets/audio/flame_loop.wav") as AudioStreamWAV).duplicate()
		_flame_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_flame_loop.loop_begin = 0
		_flame_loop.loop_end = _flame_loop.data.size() / 2
	return _flame_loop


## Dark smoke rolling up off a tongue of fire.
static func flame_smoke(lvl: Node, at: Vector3, dir: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 5
	p.lifetime = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	p.mesh = q
	if _smoke_m == null:
		_smoke_m = StandardMaterial3D.new()
		_smoke_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_smoke_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_smoke_m.vertex_color_use_as_albedo = true
		_smoke_m.albedo_texture = Relics._soft_dot()
	p.material_override = _smoke_m
	p.local_coords = false
	p.direction = dir + Vector3(0, 0.6, 0)
	p.spread = 25.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, 1.6, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(1, 3.2))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.25, 0.2, 0.17, 0.0))
	g.add_point(0.2, Color(0.2, 0.17, 0.15, 0.45))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.28, 0.26, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	p.top_level = true
	p.position = at + dir * 5.0   # (placed before it is let in, as the jet is)
	lvl.add_child(p)
	p.emitting = true
	lvl.get_tree().create_timer(2.2, false).timeout.connect(p.queue_free)


## A tongue of fire, seen by everyone: thrown from `at` along `dir`. Each is one breath (`span` seconds) of a
## stream of lit fuel: a thin bright rod at the nozzle that sags as it flies and blooms into flame further out,
## breaths laid end to end so a held trigger throws an unbroken stream. Against a wall `stop` metres off it is
## spent there and spreads; with none it flies its reach (`far`, a share of the flamethrower's).
static func flame_jet(lvl: Node, at: Vector3, dir: Vector3, smoke := false, far := 1.0, stop := -1.0, span := 0.21) -> void:
	if Net.dedicated or lvl == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.lifetime = 0.7
	p.explosiveness = clampf(1.0 - span / p.lifetime, 0.0, 0.95)   # all of it let out over the breath
	p.amount = clampi(int(span * 450.0), 16, 120)
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	p.mesh = q
	if _jet_m == null:
		_jet_m = StandardMaterial3D.new()
		_jet_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_jet_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_jet_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_jet_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_jet_m.billboard_keep_scale = true   # (else each drop is drawn its full size, and the scale curve is lost)
		_jet_m.vertex_color_use_as_albedo = true
		_jet_m.albedo_texture = Relics._soft_dot()
	p.material_override = _jet_m
	p.local_coords = false
	p.direction = dir
	p.spread = 2.5
	var v := 20.0 * far
	p.initial_velocity_min = v * 0.95
	p.initial_velocity_max = v * 1.05
	# Slowed so it comes to rest where it is spent: at the wall it struck, or at the end of its reach
	var rest := stop if stop > 0.5 else 10.0 * far
	var d := clampf(v * v / (2.0 * maxf(rest, 0.5)), 4.0, 400.0)
	p.damping_min = d * 0.9
	p.damping_max = d * 1.1
	p.gravity = Vector3(0, -3.0, 0)   # the fuel sags a little as it flies
	p.angle_max = 180.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0.0, 0.15))
	c.add_point(Vector2(0.12, 0.35))
	c.add_point(Vector2(0.4, 1.8))
	c.add_point(Vector2(1.0, 3.6))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.6, 0.5))   # (a breath's first drops lie on one another at the nozzle)
	g.add_point(0.12, Color(1.0, 0.78, 0.32, 0.85))
	g.add_point(0.45, Color(1.0, 0.5, 0.12, 0.9))
	g.add_point(0.8, Color(0.85, 0.25, 0.05, 0.55))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.07, 0.02, 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Placed before it is let into the world: else its first drops are let out where the world's middle is
	p.emitting = false
	p.top_level = true
	p.position = at
	lvl.add_child(p)
	p.emitting = true
	lvl.get_tree().create_timer(p.lifetime + span + 0.2, false).timeout.connect(p.queue_free)
	# The rod of fuel itself, fresh out of the nozzle: held for the breath, so breath after breath it is unbroken
	var rod := MeshInstance3D.new()
	var len := clampf(rest * 0.3, 0.4, 2.6)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.045
	cm.height = len
	cm.radial_segments = 6
	cm.rings = 1
	rod.mesh = cm
	if _rod_m == null:
		_rod_m = StandardMaterial3D.new()
		_rod_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_rod_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_rod_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rod_m.albedo_color = Color(1.0, 0.68, 0.28, 0.6)
	rod.material_override = _rod_m
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rod.top_level = true
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	var side := dir.cross(up).normalized()
	rod.transform = Transform3D(Basis(side, -dir, side.cross(-dir)).orthonormalized(), at + dir * len * 0.5)   # its narrow end at the nozzle
	lvl.add_child(rod)
	lvl.get_tree().create_timer(span + 0.03, false).timeout.connect(rod.queue_free)
	if smoke:
		flame_smoke(lvl, at, dir)


var hands_full := false   ## carrying something in both hands (a beacon ember): no shooting


## The share of a shot's kick a practised hand takes, by how soon it follows the last (since, in seconds).
func _string_kick(since: float) -> float:
	match gun():
		"carbine":
			if _tech(1) and _string % 2 == 1 and since < 0.3:
				return 0.7
		"pistol":
			if _tech(1) and _string % 2 == 1 and since < 0.25:
				return 0.6
		"autoshotgun":
			if _tech(2) and _string > 0:
				return 0.7
	return 1.0


## The share of a held burst's climb a practised hand lets through.
func _held_climb() -> float:
	match gun():
		"smg":
			if _tech(3) and _string < 10:
				return 0.3
		"machine_gun":
			if _tech(3):
				return lerpf(1.0, 0.7, _aim)
		"pistol9":
			return (0.75 if _tech(1) and _string < 5 else 1.0) * (0.75 if _tech(2) else 1.0)
	return 1.0


## A bolt gun after its shot: how long till the trigger can be pulled again (to work the bolt, or let go of the aim).
const BOLT_LET_GO := 0.2


## Works the bolt of the gun in hand: the spent case out and a fresh round in. Takes the rest of the gun's rate.
func _work_bolt() -> void:
	var s := spec()
	_bolt_due = false
	_work_len = maxf(float(s.rate) - BOLT_LET_GO, 0.3)
	_working = _work_len
	_cool = _work_len
	var lvl = player.get_parent()
	var k := _work_k(s)
	get_tree().create_timer(0.08 * k, false).timeout.connect(func(): lvl.sfx("pump", -8, null, 1.25))
	if case_delay(gun()) > 0.0:
		get_tree().create_timer(0.14 * k, false).timeout.connect(_eject)


## A pump or bolt worked faster than it was made to be is heard, and throws its case, sooner.
func _work_k(s: Dictionary) -> float:
	return clampf(float(s.rate) / float(s.get("rate0", s.rate)), 0.6, 1.0)


## Both barrels: with the hand cannon mastered, fire let go quickly is one shot, and held a moment is both at once.
const BOTH_HOLD := 0.18
var _both_t := -1.0


func _both_tick(delta: float, holding: bool) -> void:
	if _both_t < 0.0:
		if holding and _cool <= 0.0 and Input.is_action_just_pressed("fire"):
			_both_t = 0.0
		return
	if not holding:
		_both_t = -1.0
		if not in_town and not player.input_locked:
			_try_fire()
		return
	_both_t += delta
	if _both_t >= BOTH_HOLD:
		_both_t = -1.0
		_try_fire()
		_cool = 0.0
		_try_fire()


## What a shot does to the sights (0.45, Marksman.KICK): each gun's real kick, up and to the side in its own fixed
## pattern, so the pull can be learned and held against. The muzzle rises only after the round has left, so a
## shot is never spoilt by its own kick: it is the next one, fired before the hand has brought the sights back
## (_recover), that pays. kick: the gun's kick as practice, parts, a fall or drink have made it (against the gun as
## made); steady: a foregrip, crouching, a rest; heft: a heavy gun from the shoulder. A held burst kicks hardest
## over its first rounds and then sways, and the practised hand leans against it (Marksman.COUNTER).
func _recoil(s: Dictionary, kick: float, steady: float, heft: float) -> void:
	var g := gun()
	var r := rank()
	var c := Marksman.cls(g)
	var kt: Array = Marksman.KICK.get(ArmsDB.look(g), [20.0, 4.0, 1.0])
	var made := maxf(0.01, float(ArmsDB.GUNS[g].kick))
	var view := float(Marksman.VIEW_SHARE[c]) * lerpf(1.3, 1.0, _aim)   # from the hip the gun is not held to the eye
	var hold := Marksman.grip(r, c) * steady * (kick / made)
	hold *= sqrt(heft)   # a heavy gun from the shoulder bucks more; what tames it (its parts, bracing it low) tames this
	var n := _string
	var up := float(kt[0]) * view * hold
	var side := float(kt[1]) * view * hold
	# On single, an automatic is fired as a rifle is: each shot its own, the sights brought back between
	if s.mode in ["auto", "spin"] and fire_mode() != "semi":
		var later := smoothstep(3.0, 8.0, float(n))
		var counter := Marksman.at(Marksman.COUNTER, r)
		if fire_mode() == "burst":
			counter = 1.0 - (1.0 - counter) * 0.85   # a burst is braced for before it starts
		# Only a practised hand gets the gun to settle into the shoulder after the first rounds; a green one never does
		up *= lerpf(1.0, lerpf(0.95, 0.45, float(r) / 20.0), later) * (1.0 - counter) * float(s.get("burst_k", 1.0)) * _held_climb()
		side *= lerpf(0.6, 1.2, later) * lerpf(1.6, 1.0, float(r) / 20.0)   # a loose grip lets it wander off sideways
		_climb = minf(_climb + 0.1, CLIMB_MAX)
		# ...and the gun bucks about in the hands, round by round, where no hand on a mouse can follow it: a walk of
		# its own that the shots go with. A green hand's burst ends a metre or more off at 100 m; a master's
		# stays on a man (Marksman.buck)
		if not no_flinch:
			var bk := float(kt[0]) * view * hold * Marksman.buck(r) * (0.7 if fire_mode() == "burst" else 1.0)
			var walk := Vector2(randfn(0.0, bk * 0.8), randfn(0.0, bk * 0.6) + bk * 0.3) * 0.001
			player.yaw += walk.x
			player.pitch = minf(player.pitch + walk.y, 1.45)
			_rec += walk * 0.5   # the hand brings half of it back; the rest you must drag back yourself
	var pat := kick_pattern(g)
	side *= float(pat[n % pat.size()]) * (0.5 if g == "pistol9" and _tech(3) else 1.0)
	# No two kicks are alike in green hands: up to 40% more or less, shot by shot
	if not no_flinch:
		up *= 1.0 + randf_range(-0.4, 0.4) * (1.0 - float(r) / 20.0)
	# A green grip on a handgun: the wrist gives (limp-wristing) and the gun kicks off line a little each shot
	if c == "hand" and not no_flinch:
		side += randf_range(-1.0, 1.0) * float(kt[1]) * view * hold * 0.8 * (1.0 - float(r) / 20.0)
	var add := Vector2(side, up) * 0.001
	var was := player.pitch
	player.pitch = minf(player.pitch + add.y, 1.45)
	add.y = player.pitch - was
	player.yaw += add.x
	_rec += add


## The trigger and the flinch, shot by shot (0.45): where the hand sends this shot off the sights. A green hand
## jerks the trigger and pulls the shot low and to the left (for a right hand); and now and then the body braces
## for the bang and shoves the muzzle down as it breaks (Marksman.FLINCH), the more for a loud, hard gun and the
## less behind ear muffs. A flinch is seen: the muzzle dips and the sights with it. Returns (left, up) radians.
## (0.52, the gun drill, quest drill1) A shot that struck something living this far off, told to the tale as the way it
## was held: standing still down the sights, kneeling, or rested. Only a tale that wants it hears it (home_deed).
const DRILL_FAR := 25.0

func drill_hit(dist: float) -> void:
	var lvl = player.get_parent() if player else null
	if dist < DRILL_FAR or _aim < 0.8 or player.cur_speed > 0.3 or lvl == null or lvl.get("quests") == null:
		return
	var how := "shot_stand"
	if braced > 0.5:
		how = "shot_rest"
	elif float(player.crouch_k) > 0.5:
		how = "shot_kneel"
	lvl.quests.home_deed(how)


func _hand_error(r: int) -> Vector2:
	var g := gun()
	var c := Marksman.cls(g)
	var e := Vector2.ZERO
	var jerk := Marksman.trigger_sigma(g, r) * 0.001 * (1.0 - float(r) / 20.0) * 0.5
	e += Vector2(0.35, -0.5) * jerk * smoothstep(0.0, 1.0, _aim)
	# (the gun's own practice, 0.40, a little: a new gun is braced for more than a known one)
	var chance := Marksman.at(Marksman.FLINCH, r) * sqrt(float(spec().get("flinch", 1.0))) * float(Marksman.LOUD.get(ArmsDB.look(g), 1.0))
	chance = minf(chance, 0.5)
	if not WEars.worn().is_empty():
		chance *= 0.8
	if not no_flinch and randf() < chance:
		var mag := (randf_range(8.0, 15.0) if c == "hand" else randf_range(3.0, 5.0)) * 0.001
		var fl := Vector2(randf_range(0.2, 0.5), -1.0).normalized() * mag
		e += fl
		flinches += 1
		_flinch_v = 1.0
		# The sights go with it, and come back as the kick does
		player.yaw += fl.x * 0.6
		player.pitch += fl.y * 0.6
		_rec += fl * 0.6
		var now := Time.get_ticks_msec() / 1000.0
		if r < 6 and now - _flinch_note > 120.0 and Game.main and Game.main.hud:
			_flinch_note = now
			Game.main.hud.notify("Flinched: you braced for the bang and the shot went low. Practice steadies it.")
	return e


func _try_fire() -> void:
	var s := spec()
	if _cool > 0.0 or hands_full or _clearing:
		return
	if jammed():
		# Stuck: the trigger falls on nothing
		_cool = 0.35
		_burst_left = 0
		player.get_parent().sfx("shell", -12, null, 0.6)
		if Game.main and Game.main.hud:
			Game.main.hud.notify("Jammed. Reload to clear it.")
		return
	if shells <= 0:
		if reserve <= 0:
			_cool = 0.5
			player.get_parent().sfx("shell", -14)
			return
		_start_reload()
		return
	if _reloading:
		if s.reload == "shell":
			_reloading = false
			_cool = 0.25
		return
	if s.mode == "spin" and _spin < 1.0:
		return
	if s.mode == "bolt" and _bolt_due:
		_work_bolt()   # this pull works the bolt; the next one fires
		return
	if not (s.mode == "flame" and _string % 5 == 4 and _tech(2)):   # (fuel discipline: every fifth lick is free)
		shells -= 1
	var since := _quiet   # how long since the shot before
	_quiet = 0.0
	_ui()
	_cool = float(s.rate)
	if s.mode == "bolt":
		_bolt_due = true
		_cool = BOLT_LET_GO   # the trigger let go; the rest of the gun's rate is spent working the bolt
	if gun() == "revolver" and _tech(3) and _aim < 0.5:
		_cool = float(s.rate0) * 0.7   # the hammer fanned
	var kick := float(s.kick) * _string_kick(since)
	var steady := 0.65 if fitted("foregrip") else 1.0
	steady *= 1.0 - 0.15 * player.crouch_k   # crouched, it kicks a little less
	steady *= lerpf(1.0, BRACE_POD if fitted("bipod") else BRACE_REST, braced)   # rested on something
	var heft := heft_now()
	if heft > 1.0:
		steady *= 1.0 - 0.25 * player.crouch_k   # a heavy gun is held best braced low
	_kick = minf(1.0, _kick + kick * (0.35 if s.mode in ["auto", "spin"] else 1.0) * sqrt(heft))
	player.shake(0.18 * kick * (1.0 - 0.5 * _aim) * steady * heft)
	_recoil(s, kick, steady, heft)
	# ...and a heavy one also bucks where it will, more than any pattern can be held against
	if heft > 1.0:
		player.yaw += randf_range(-1.0, 1.0) * 0.006 * (heft - 1.0) * (1.0 - 0.3 * _aim) * steady
		player.pitch = minf(player.pitch + randf_range(0.0, 1.0) * 0.004 * (heft - 1.0) * steady, 1.45)
	_string += 1
	var lvl = player.get_parent()
	var quiet := fitted("suppressor") or Game.mounts_of(gun()).any(func(m): return bool(ArmsDB.ATTACHMENTS.get(m, {}).get("quiet", false)))
	var sim: Array = sim_own(gun(), Game.mounts_of(gun()), quiet, bool(lvl.get("room"))) if Game.sim_shots and s.mode != "flame" else []
	if not sim.is_empty():
		lvl.sfx(str(sim[0]), float(sim[1]), null)
		Game.duck_world(clampf((float(sim[2]) - 130.0) * 0.6, 0.0, 20.0), 0.6)
	elif s.mode != "flame":
		lvl.sfx(supp_sound(gun()) if quiet else str(s.sound), shot_db(gun(), quiet) + (HEAVY_SUPP_DB if fitted("heavy_suppressor") else 0.0), null, shot_pitch(gun()))
	if not quiet and str(s.sound) in ["shotgun", "autoshotgun"]:
		player.shake(0.05)   # a 12-gauge's boom is felt as much as heard
	# Foes about hear it: a suppressed shot carries a short way, a bare one far across the waste
	if lvl.has_method("noise"):
		var heard := alert_range(gun(), quiet)
		LesserSpeeb.shot_past(lvl, player.cam.global_position, -player.cam.global_transform.basis.z, float(s.range))
		if lvl.has_method("enclosed") and lvl.enclosed(player.global_position):
			heard *= 0.6   # fired indoors: the walls hold much of it in
		lvl.noise(player.global_position, heard)
	if s.mode == "pump":
		get_tree().create_timer(0.3 * _work_k(s), false).timeout.connect(func(): lvl.sfx("pump_rack", -7))   # back at 0.35 s, home at 0.63
	if s.mode == "flame":
		_flame(s, lvl)
		return
	if not quiet and not fitted("flash_hider"):
		_flash.light_color = Color(1.0, 0.8, 0.5)
		_flash.light_energy = 4.0 if s.mode != "spin" else 2.5
		_flash_mesh.visible = true
		_flash_mesh.rotation.z = randf() * TAU
		_flash_mesh.scale = Vector3.ONE * float(FLASH_SIZE.get(ArmsDB.look(gun()), 0.18)) * randf_range(0.85, 1.15)
		if BORES.has(ArmsDB.look(gun())) and _model:
			# Two barrels: the flash from the one fired (the right first, then the left)
			var at: Vector3 = _model.transform * ((_model.get_meta("tip") as Vector3) + Vector3(float(BORES[ArmsDB.look(gun())]) * (1.0 if shells % 2 == 1 else -1.0), 0, 0))
			_flash_mesh.position = at
			_flash.position = at
		for q in _flash_sides:
			(q as MeshInstance3D).material_override = _flash_mats[randi() % _flash_mats.size()]
		get_tree().create_timer(0.04, false).timeout.connect(func():
			_flash.light_energy = 0.0
			_flash_mesh.visible = false)
	var cam := player.cam
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	if s.mode != "rocket":
		Net.fx("gun:%s%s" % [gun(), ":s" if quiet else ""], origin, fwd)   # (a rocket is sent below, as it leaves)
	WEars.shot(lvl, gun(), quiet, null, float(sim[2]) if not sim.is_empty() else -1.0)
	lvl.shots += 1
	_wear_shot(gun())
	# The spent case flies out of the side (a pump or a bolt throws it when worked; a revolver keeps them)
	var cd := case_delay(gun())
	if s.mode == "bolt":
		pass   # (its case comes out when the bolt is worked: _work_bolt)
	elif cd > 0.0:
		get_tree().create_timer(cd * _work_k(s), false).timeout.connect(_eject)
	elif cd == 0.0:
		_eject()
	# Where the hand sends it (0.45): the cone of gun, trigger and nerves, and the hand's own jerk and flinch
	var cb := cam.global_transform.basis
	var cone := shot_cone()
	var miss := Vector2(randfn(0.0, cone), randfn(0.0, cone)) + _hand_error(rank())
	fwd = fwd.rotated(cb.x, miss.y).rotated(cb.y, miss.x).normalized()
	if s.mode == "rocket":
		var r := Rocket.new()
		r.owner_player = player
		r.dmg = float(s.dmg) * damage_mult * tier_mult()
		var rk: Dictionary = ArmsDB.ROCKETS.get(loaded_id(), ArmsDB.ROCKETS.rockets)
		r.kind = str(rk.kind)
		r.radius = float(rk.radius)
		r.arm_at = randf_range(float(rk.arm[0]), float(rk.arm[1]))
		r.fly = rk.get("fly", ArmsDB.ROCKETS.rockets.fly)
		r.vel = Rocket.fired(fwd, r.fly)
		# The fellowship sees it go the way it went, and fly as this rocket flies: "gun:rocket:<its pack id>"
		Net.fx("gun:%s:%s" % [gun(), loaded_id()], origin, fwd)
		# Down the sights it leaves along the sight line; from the hip, from the tube on the shoulder
		var side := cam.global_transform.basis.x * 0.15 * (1.0 - _aim)
		r.position = origin + fwd * 0.9 + side - cam.global_transform.basis.y * lerpf(0.1, 0.05, _aim)
		lvl.add_child(r)
		back_blast(lvl, origin, fwd)
		return
	var space := get_world_3d().direct_space_state
	# Buckshot opens round where the hand sent it (Marksman.PELLETS: a plain bore's pattern)
	var spread := float(Marksman.PELLETS.get(ArmsDB.look(gun()), 0.0)) * 0.001 * parts_k() if int(s.pellets) > 1 else 0.0
	var hits := {}
	var crits := {}
	# (A can on the muzzle no longer costs force: it gives the round a touch more speed, Calibres.CAN_SPEED)
	var dmg_m := damage_mult * tier_mult() * (1.3 if Game.blessed("speebsnek") else 1.0) * station_mult()
	var v0 := Calibres.speed(gun(), Game.mounts_of(gun()))
	_shot_n += 1
	var ways := {}   # the way each round goes through each body (LesserSpeeb.harm_ways)
	var deep_k := load_depth(float(s.get("pierce", 1.0)))
	# (0.51.1) Buckshot is not cut off at the gun's listed range: each pellet flies on until the air has spent it
	# (Slug: under 40 m/s) or it comes down, its harm falling with the energy it has left (Calibres.energy_k)
	var fly := float(s.range) if int(s.pellets) <= 1 else maxf(float(s.range), PELLET_FLY)
	for i in int(s.pellets):
		var dir := fwd
		if spread > 0.0:
			dir = dir.rotated(cb.x, randfn(0.0, spread)).rotated(cb.y, randfn(0.0, spread)).normalized()
		# Close in, a shot lands at once; further out it flies, and a moving foe must be led. On the way it may go
		# through thin cover (timber, tin, straw) while it has the depth, glance off what it meets at a shallow angle, and go through bodies
		# while it has the force (Calibres: real rounds through pine and through flesh).
		var near := minf(fly, NEAR)
		var at := origin
		var kept := 1.0     # the share of its energy left
		var pen := pen_depth(gun(), s)
		var flesh := Calibres.flesh_m(gun(), v0) * deep_k
		var passed: Array = []
		var ex: Array[RID] = [player.get_rid()]
		for leg in 6:
			var gone := origin.distance_to(at)
			var v := Calibres.speed_after(gun(), v0, gone) * sqrt(kept)
			if gone >= near - 0.01:
				# Past the near reach already (out of cover or a body at its edge): on it flies
				if fly > gone:
					_loose(s, origin, dir, at, fly - gone, dmg_m, pen, v, flesh, passed)   # (its speed carries what it lost)
				break
			var q := PhysicsRayQueryParameters3D.create(at, origin + dir * near, 1 | 2 | SculptForm.HIT_LAYER)
			q.exclude = ex
			q.collide_with_areas = false
			var r := _or_leg(lvl, LesserSpeeb.past_posts(space, q), at, origin + dir * near, passed)
			if r.is_empty():
				if fly > near:
					if leg == 0:
						_loose(s, origin, dir, origin + dir * near, fly - near, dmg_m, pen)
					else:
						_loose(s, origin, dir, origin + dir * near, fly - near, dmg_m, pen, v, flesh, passed)
				break
			var target = SculptForm.foe_of(r.collider)   # (a drawn body's hit part is its foe)
			if not (target and target.has_method("hurt")):
				# Struck cover: at a shallow angle it may glance off; else a round with force enough goes
				# through thin timber once, and on, weaker
				var mat := Calibres.mat_of(target)
				var off := Calibres.glance(mat, dir, r.normal, v)
				lvl.puff(r.position, r.normal)
				if r.collider is Node and r.collider.has_meta("piece") and lvl.has_method("shot_piece"):
					lvl.shot_piece(int(r.collider.get_meta("piece")), r.position)
				if Game.sim_shots:
					lvl.sim_hit(mat, gun(), v, r.position)
					if off != Vector3.ZERO:
						lvl.sim_rico(v, r.position)
				if off != Vector3.ZERO:
					glanced += 1
					var keep := randf_range(Calibres.GLANCE_KEEP.x, Calibres.GLANCE_KEEP.y)
					_glance_on(s, origin, off, r.position + r.normal * 0.02, fly - origin.distance_to(r.position), dmg_m, v * keep, passed)
					break
				var thr := Arms.through(space, r.position, dir, pen, Calibres.steel_k(gun()), r.collider)
				if thr.is_empty():
					break
				pierced += 1
				kept *= float(thr.k)
				flesh *= float(thr.k)
				pen = maxf(0.0, pen - float(thr.thick))   # on through more thin cover while it has the depth
				at = thr.out
				continue
			var dist := origin.distance_to(r.position)
			hit_info = {"at": r.position, "v": v, "dist": dist, "gun": gun(), "frame": Engine.get_process_frames()}
			if target.has_method("struck"):
				target.struck(r.position, dir, v)
			var fall := 1.0
			if Calibres.has(gun()):
				# Its harm follows the energy it still has: what the air took on the way (cover and bodies passed
				# are in kept), against the round as it leaves a stock barrel (a long barrel's faster round more)
				fall = Calibres.energy_k(gun(), Calibres.speed_after(gun(), v0, dist))
			elif float(s.falloff) > 0.0:
				fall = clampf(1.4 - dist / float(s.falloff), 0.35, 1.0)
			var dmg := float(s.dmg) * fall * dmg_m * kept
			if target.has_method("weak_point"):
				# A shot to the head does more, and is marked so
				var wp: Array = target.weak_point()
				if not wp.is_empty() and _ray_near(origin, dir, wp[0], wp[1]):
					dmg *= HEAD_MULT * float(s.crit)
					crits[target] = true
			hits[target] = hits.get(target, 0.0) + dmg
			if not ways.has(target):
				ways[target] = []
			ways[target].append([r.position, dir, _deep_enough(flesh), dmg])
			# Through the body and out of its back, if it has the force, to strike what stands behind
			var tb := Arms.through_leg(r, dir, flesh) if r.has("leg") else Arms.through_body(space, r.position, dir, flesh, target)
			if tb.is_empty():
				break
			passed_through += 1
			if target.has_method("exit_spray"):
				target.exit_spray(tb.out, dir, v * sqrt(float(tb.k)))   # out of the exit wound, if it left fast
			flesh -= float(tb.thick)
			kept *= float(tb.k)
			at = tb.out
			ex.append_array(SculptForm.rids_of(target))
			passed.append(target)
	if not hits.is_empty():
		lvl.hits += 1
		_practised_n = _shot_n   # (pellets of this shot that fly on and land later count no more: see Slug._land)
		drill_hit(float(hit_info.get("dist", 0.0)))
	LesserSpeeb.harm_pierce = float(s.get("pierce", 1.0))
	LesserSpeeb.harm_arm = gun()
	LesserSpeeb.harm_ways = ways
	Arms.deal(hits, fwd, "shot" if int(s.pellets) > 1 else "bullet", crits)
	LesserSpeeb.harm_ways = {}
	LesserSpeeb.harm_pierce = 1.0
	LesserSpeeb.harm_arm = ""
	_impact_sounds(hits)
	_gun_stop(hits)
	_practise(gun(), hits)


## The heavy guns hold the world still for a frame or two when a round lands in a body (bible, Feel: "1 to 2
## frames of hit-stop on heavy guns"), a little longer on a kill. Light and automatic guns never do: a held
## burst would stutter. Polish pass, 4.2.
const HEAVY_STOP := {"sniper": 0.034, "hand_cannon": 0.034, "revolver": 0.025, "shotgun": 0.025, "autoshotgun": 0.017, "carbine": 0.025}
static var gun_stops := 0   ## (for the tests)
static var last_gun_stop := 0.0

func _gun_stop(hits: Dictionary) -> void:
	if hits.is_empty() or not HEAVY_STOP.has(gun()):
		return
	var killed := false
	var body := false
	for t in hits:
		if is_instance_valid(t) and t.has_method("is_alive"):
			body = true
			killed = killed or not t.is_alive()
	if not body:
		return
	gun_stops += 1
	last_gun_stop = float(HEAVY_STOP[gun()]) * (1.5 if killed else 1.0)
	_hit_stop(last_gun_stop, hits.keys())


## Applies harm to each struck thing and shows the hit marker once.


const HEAD_MULT := 1.6
const NEAR := 25.0           ## within this a shot lands at once; beyond it, it takes time to arrive
const PELLET_FLY := 400.0    ## how far a pellet may fly at most (0.51.1): far past where the air spends it
## How fast each gun's rounds fly, in metres a second: slow enough that a far runner must be led
## How long each gun's muzzle flame is, in metres.
## (0.52, the systems review F6) How far off a shot rouses foes: as far as the gun is still heard at ALERT_DB (its
## level out of doors, side-on, GunSim's acoustic table), within ALERT_NEAR to ALERT_FAR. A can takes what it takes
## at the ear off the whole way; a rifle's round still cracks past (ALERT_CRACK). Before, every bare gun carried a
## flat 110 m (140 for the loud ones) and every can 15 or 45. A gun the table has not got keeps the old figures.
const ALERT_DB := 112.0
const ALERT_NEAR := 15.0
const ALERT_FAR := 140.0
const ALERT_CRACK := 45.0
static var _alert := {}
static func alert_range(g: String, quiet: bool) -> float:
	var key := "%s/%s" % [g, quiet]
	if _alert.has(key):
		return float(_alert[key])
	var out := 140.0 if g in ["sniper", "revolver", "rocket"] else 110.0
	if quiet:
		out = 45.0 if g in ["carbine", "sniper", "machine_gun", "lmg", "minigun"] else 15.0
	if GunSim.GUNS.has(g):
		var row: Dictionary = GunSim.GUNS[g]
		var need := ALERT_DB + (float(row.ear) - float(row.supp) if quiet else 0.0)
		var d := ALERT_NEAR
		while d < ALERT_FAR and GunSim.at(g, d) > need:
			d += 1.0
		out = d
		if quiet and Calibres.has(g) and Calibres.speed(g, []) > 400.0:
			out = maxf(out, ALERT_CRACK)
	_alert[key] = out
	return out


const FLASH_SIZE := {"pistol": 0.1, "pistol9": 0.1, "pistol45": 0.11, "revolver": 0.13, "shotgun": 0.24, "autoshotgun": 0.24, "smg": 0.12, "machine_gun": 0.18, "carbine": 0.21,
	"rifle": 0.18, "lmg": 0.22, "minigun": 0.2, "sniper": 0.24}
static var _flash_mats: Array = []
static var _flash_star: StandardMaterial3D


static func _flash_mat(path: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_texture = load(path)
	m.albedo_color = Color(1.4, 1.05, 0.55)
	return m


## The flash, made one metre long (scaled to each gun as it fires): two crossed flames from Kenney's
## Particle Pack (CC0) along the barrel, their roots at the muzzle, and a burst facing the eye.
func _make_flash() -> Node3D:
	if _flash_mats.is_empty():
		for i in range(1, 6):
			_flash_mats.append(_flash_mat("res://assets/textures/fx/muzzle_0%d.png" % i))
		_flash_star = _flash_mat("res://assets/textures/fx/flash_star.png")
		_flash_star.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_flash_star.albedo_color = Color(1.6, 1.25, 0.75)
	var root := Node3D.new()
	_flash_sides.clear()
	for k in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.55, 1.0)
		q.mesh = qm
		q.material_override = _flash_mats[k]
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The picture's flame rises up its height; laid along -Z, its root (low in the picture) at the muzzle
		q.rotation = Vector3(-PI / 2, 0, 0)
		q.position = Vector3(0, 0, -0.36)
		if k == 1:
			var turn := Node3D.new()
			turn.rotation.z = PI / 2
			turn.add_child(q)
			root.add_child(turn)
		else:
			root.add_child(q)
		_flash_sides.append(q)
	var star := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(0.32, 0.32)
	star.mesh = sq
	star.material_override = _flash_star
	star.position = Vector3(0, 0, -0.04)
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(star)
	return root


## Each gun's round, its speed, its drag and how far it goes into things are in Calibres (the real figures).
const GRAVITY := Calibres.GRAVITY


## Whether a ray passes within r of a point (the head's middle).
static func _ray_near(o: Vector3, d: Vector3, c: Vector3, r: float) -> bool:
	var t := maxf(0.0, (c - o).dot(d))
	return (o + d * t).distance_to(c) < r


static var _toll := 0   ## blows landed toward the Bell's Toll

static func deal(hits: Dictionary, dir: Vector3, harm := "", crits := {}) -> void:
	# The Bell-Wound's power: every eighth blow or shot that lands rings, and strikes twice as hard
	var lv = Game.main.level if Game.main else null
	var bell_k: float = lv.power_k("bell") if lv and lv.has_method("power_k") else 0.0
	if not hits.is_empty() and bell_k > 0.0:
		_toll += 1
		if _toll >= int(round(8.0 / bell_k)):
			_toll = 0
			for t in hits:
				hits[t] = float(hits[t]) * 2.0
			lv.sfx("bell", -8, null, 1.6)
	LesserSpeeb.harm_kind = harm
	var marked := 0
	var crit := false
	var told = lv if lv and lv.has_method("range_hit") else null   # the shooting range, which tells what each did
	for t in hits:
		if is_instance_valid(t) and t.has_method("hurt"):
			LesserSpeeb.harm_head = crits.has(t)
			var hp0 = t.get("hp")
			var full: bool = t.hurt(hits[t], dir)
			if told:
				told.range_hit(t, float(hits[t]), full, crits.has(t), hp0, harm)
			LesserSpeeb.harm_head = false
			LesserSpeeb.harm_kind = harm
			if full and crits.has(t):
				crit = true
			var killed: bool = t.has_method("is_alive") and not t.is_alive()
			if killed:
				marked = 2
			elif full:
				marked = maxi(marked, 1)
			elif marked == 0:
				marked = -1
	LesserSpeeb.harm_kind = ""
	if marked > 0:
		Game.main.hud.hitmarker(marked == 2, false, crit)
		if Game.main.level:
			Game.main.level.sfx("tick", -6 if marked == 1 else -2, null, 1.0 if marked == 1 else 0.7)
			if crit:
				Game.main.level.sfx("tick", -3, null, 1.45)
	elif marked < 0:
		# Struck, but turned aside: a grey ring and a hard high note, so it is plain the shot did little
		Game.main.hud.hitmarker(false, true)
		if Game.main.level:
			Game.main.level.sfx("tick", -4, null, 1.9)


## What a burst throws, by its kind (tools/blastsynth.py; docs/gunshot_acoustics.md). push: the share of its force
## that is the blast itself, felt inside its radius; frags: how many fragments meet a standing body 1 m off (they
## thin out as the square of the distance: a real M67 wounds half of those standing in the open 15 m off); each: one
## fragment's harm, as a share of the burst's; most: the most that one body takes; reach: how far they are reckoned.
## sound: its code-made sound (BlastSim), "" for the recorded one. The order is sent to the fellowship: add at the end.
## A burst with "kg" is reckoned as the real thing (blast_harm), on the scale of a man of 100 health: kg, its charge
## as TNT, doubled near enough for lying on the ground (1.8: the ground throws the wave back up); base, the dmg it is
## made with, so work and blessings still scale it; hit, one fragment's harm 1 m off, which drag wears down over
## fade metres (twice as fast in harm as in speed). frag: an M67's 185 g of Composition B (x1.35 TNT) in a steel
## body; it kills in the open within 3 m, most at 5 m, and wounds out to 15. rocket: an RPG-style shaped charge,
## a PG-7VL's 0.73 kg of OKFOL (HMX, x1.6), with little of a fragment body; its jet is JET_K on what it strikes.
## og: an OG-7V's 210 g of A-IX-1 (x1.5) in a notched steel sleeve: heavy fragments, thrown far. tbg: a TBG-7V's
## 1.9 kg of fuel-air mix and its booster, some 3.8 kg of TNT in all; its wave lasts many times longer, so it kills
## at far less (l50, kPa, half dead), and its fireball burns heat harm out to fire metres.
const BURSTS := {
	"": {"push": 1.0, "frags": 0.0, "each": 0.0, "most": 0, "reach": 0.0, "sound": ""},
	"frag": {"push": 0.5, "frags": 156.0, "each": 0.047, "most": 14, "reach": 22.0, "sound": "frag",
		"kg": 0.45, "base": 150.0, "hit": 19.0, "fade": 40.0},
	"rocket": {"push": 0.56, "frags": 90.0, "each": 0.041, "most": 12, "reach": 16.0, "sound": "rocket",
		"kg": 2.1, "base": 170.0, "hit": 18.0, "fade": 30.0},
	"mine": {"push": 0.7, "frags": 60.0, "each": 0.05, "most": 7, "reach": 13.0, "sound": "frag"},
	"hellfire": {"push": 0.7, "frags": 260.0, "each": 0.04, "most": 9, "reach": 26.0, "sound": "hellfire"},
	"he30": {"push": 0.6, "frags": 16.0, "each": 0.1, "most": 5, "reach": 6.0, "sound": "he30"},
	"og": {"push": 0.5, "frags": 230.0, "each": 0.05, "most": 16, "reach": 30.0, "sound": "rocket",
		"kg": 0.57, "base": 170.0, "hit": 22.0, "fade": 45.0},
	"tbg": {"push": 0.8, "frags": 40.0, "each": 0.03, "most": 8, "reach": 12.0, "sound": "rocket",
		"kg": 6.8, "base": 170.0, "hit": 15.0, "fade": 30.0, "l50": 250.0, "fire": 6.0, "heat": 60.0},
}
const JET_K := 2.0        ## a rocket's warhead on the very thing it strikes: its jet, over the burst's own harm (340 at base)
const ROUND_COVER := 0.35 ## the share of a blast that comes round cover (it bends; the fragments do not)


## How much of a body stands open to a burst at `from`, 0 to 1: its legs, its chest and its head are each looked for,
## and thin timber (some 5 cm) stops half the fragments. crouched: a pilgrim down low.
static func open_to(space: PhysicsDirectSpaceState3D, from: Vector3, body: Node3D, crouched := 0.0) -> float:
	var tall := 1.0
	var sp = body.get("spec")
	if sp is Dictionary:
		tall = clampf(float(sp.get("size", 1.0)), 0.4, 4.0)
	var open := 0.0
	for h in [0.25, 0.8, 1.4]:
		var to: Vector3 = body.global_position + Vector3(0, float(h) * tall * lerpf(1.0, 0.6, crouched), 0)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		if body is CollisionObject3D:
			q.exclude = [(body as CollisionObject3D).get_rid()]
		var r := space.intersect_ray(q)
		if r.is_empty():
			open += 1.0
		elif not through(space, r.position, (to - from).normalized(), 0.05).is_empty():
			open += 0.5
	return open / 3.0


## What a burst of dmg does to a body d metres off that stands `open` to it: the blast, some of it round cover, and
## the fragments that meet it (as many as chance has it).
static func burst_harm(kind: String, dmg: float, radius: float, d: float, open: float) -> float:
	var b: Dictionary = BURSTS.get(kind, BURSTS[""])
	if b.has("kg"):
		return blast_harm(b, dmg / float(b.base), d, open)
	var harm := 0.0
	if d < radius:
		harm = dmg * float(b.push) * clampf(1.15 - d / radius, 0.25, 1.0) * lerpf(ROUND_COVER, 1.0, open)
	if d < float(b.reach) and open > 0.0:
		var mean := float(b.frags) * open / maxf(d * d, 1.0)
		var n := int(b.most)
		if mean < n * 2.0:
			# (Poisson: how many of a random spray meet it)
			n = 0
			var p := exp(-mean)
			var u := randf()
			var c := p
			while u > c and n < int(b.most):
				n += 1
				p *= mean / n
				c += p
		harm += n * dmg * float(b.each)
	return harm


## Peak overpressure (kPa, over the air's own) d metres from a burst of `kind`: Kinney and Graham's fit for TNT in
## free air, on the scaled distance d / kg^(1/3). 0 for a burst with no charge reckoned.
static func overpressure_kpa(kind: String, d: float) -> float:
	var b: Dictionary = BURSTS.get(kind, BURSTS[""])
	return kpa_at(float(b.kg), d) if b.has("kg") else 0.0


## Kinney and Graham's peak overpressure (kPa) d metres from kg of TNT.
static func kpa_at(kg: float, d: float) -> float:
	var z := maxf(d, 0.05) / pow(kg, 1.0 / 3.0)
	return 101.3 * 808.0 * (1.0 + pow(z / 4.5, 2.0)) / sqrt((1.0 + pow(z / 0.048, 2.0)) * (1.0 + pow(z / 0.32, 2.0)) * (1.0 + pow(z / 1.35, 2.0)))


## What a wave of kPa does to a body, on the 100-health scale. Lungs and gut: these bursts last well under a
## millisecond, so it takes far more than a long blast does (Bass, Rafaels and Salzar 2008, short durations): one
## in ten hurt badly near 250 kPa, half dead at 700. Eardrums: they begin to tear at 35 kPa and mostly have by 100.
static func pressure_harm(kpa: float, l50 := 700.0) -> float:
	if kpa < 35.0:
		return 0.0
	return 100.0 / (1.0 + exp(-(log(kpa) - log(l50)) / 0.42)) + minf(8.0, 2.0 + 6.0 * (kpa - 35.0) / 65.0)


## A real burst's harm (BURSTS with "kg") at d metres to a body `open` to it, times k: its wave, which bends round
## cover and is half as hard behind it, and its fragments, as many as chance has meet it, each worn by the air.
static var frags_last := {"n": 0, "each": 0.0}   ## the fragments that met the last body blast_harm reckoned
static func blast_harm(b: Dictionary, k: float, d: float, open: float) -> float:
	frags_last = {"n": 0, "each": 0.0}
	var harm := pressure_harm(kpa_at(float(b.kg), d), float(b.get("l50", 700.0))) * lerpf(0.5, 1.0, open)
	if d < float(b.get("fire", 0.0)):
		harm += float(b.heat) * (1.0 - d / float(b.fire)) * lerpf(0.3, 1.0, open)   # the fireball, which curls round cover a little
	if d < float(b.reach) and open > 0.0:
		var mean := float(b.frags) * open / maxf(d * d, 1.0)
		var n := int(b.most)
		if mean < n * 2.0:
			n = 0
			var p := exp(-mean)
			var u := randf()
			var c := p
			while u > c and n < int(b.most):
				n += 1
				p *= mean / n
				c += p
		var each := float(b.hit) * exp(-2.0 * d / float(b.fade))
		harm += n * each
		frags_last = {"n": n, "each": each * k}
	return harm * k


## Harms everything near a point: the blast inside its radius, less at the edge and behind cover, and its fragments
## beyond it, which cover stops (BURSTS). The thrower is hurt too if they stand in it. struck: what a rocket met.
## foe_k: what it does to foes only (LesserSpeeb) is multiplied by this (R3: a called-in strike grows with the land).
static func blast(lvl: Node, at: Vector3, radius: float, dmg: float, thrower: Node = null, harm := "blast", kind := "", struck: Object = null, foe_k := 1.0) -> Dictionary:
	if lvl.has_method("noise"):
		lvl.noise(at, 130.0 if kind == "" else 160.0)
	var space: PhysicsDirectSpaceState3D = lvl.get_world_3d().direct_space_state
	var hits := {}
	for reach in [radius, float(BURSTS.get(kind, BURSTS[""]).reach)]:
		if reach <= 0.0:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := SphereShape3D.new()
		sh.radius = reach
		q.shape = sh
		q.transform = Transform3D(Basis(), at)
		q.collision_mask = 1 | 2 if reach == radius else 2   # past the blast only forms are looked for: the world there is wide
		for r in space.intersect_shape(q, 64):
			var c = r.collider
			if c is Player or not (c is Node and c.has_method("hurt")) or hits.has(c):
				continue
			var d: float = (c.global_position + Vector3(0, 0.6, 0)).distance_to(at)
			if c == struck and kind == "rocket":
				hits[c] = dmg * JET_K
				if BURSTS.get(kind, BURSTS[""]).has("kg"):
					c.set_meta("blast_kpa", overpressure_kpa(kind, 0.3))
				continue
			var h := burst_harm(kind, dmg, radius, d, open_to(space, at, c))
			if h > 0.0:
				hits[c] = h * (foe_k if c is LesserSpeeb else 1.0)
				if BURSTS.get(kind, BURSTS[""]).has("kg"):
					# For the body's own wounds to read, in hurt(): the wave's peak, and each fragment that met it
					c.set_meta("blast_kpa", overpressure_kpa(kind, d))
					c.set_meta("blast_frags", frags_last.duplicate())
	deal(hits, Vector3.UP, harm)
	for c in hits:
		if is_instance_valid(c):
			for m in ["blast_kpa", "blast_frags"]:
				if c.has_meta(m):
					c.remove_meta(m)
	if thrower and is_instance_valid(thrower) and lvl.has_method("damage_player"):
		var d: float = (thrower.global_position + Vector3(0, 0.6, 0)).distance_to(at)
		if d < maxf(radius * 0.8, float(BURSTS.get(kind, BURSTS[""]).reach)):
			var down: float = thrower.crouch_k if thrower is Player else 0.0
			# A real burst (BURSTS with "kg") is as hard on its own thrower as on anyone; the rest are spared to 0.3
			var own := 1.0 if BURSTS.get(kind, BURSTS[""]).has("kg") else 0.3
			var h := own * burst_harm(kind, dmg, radius * 0.8, d, open_to(space, at, thrower, down))
			if h > 0.0:
				lvl.damage_player(h, at)
	blast_fx(lvl, at, radius, kind)
	Net.fx("blast", at, Vector3(radius, BURSTS.keys().find(kind), 0))
	return hits


## What a burst looks and sounds like, for everyone.
static func blast_fx(lvl: Node, at: Vector3, radius: float, kind := "") -> void:
	var snd := str(BURSTS.get(kind, BURSTS[""]).sound)
	if Game.sim_shots and snd != "" and lvl.has_method("sim_blast"):
		lvl.sim_blast(snd, at)
	else:
		lvl.sfx("boom", 0, at, randf_range(0.9, 1.1))
	var root := Node3D.new()
	lvl.add_child(root)
	root.global_position = at
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.3)
	l.light_energy = 9.0
	l.omni_range = radius * 3.0
	root.add_child(l)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	ball.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.7, 0.35, 0.9)
	ball.material_override = m
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ball)
	var smoke := CPUParticles3D.new()
	smoke.amount = 40
	smoke.one_shot = true
	smoke.explosiveness = 0.95
	smoke.lifetime = 2.2
	smoke.direction = Vector3.UP
	smoke.spread = 90.0
	smoke.initial_velocity_min = radius * 0.6
	smoke.initial_velocity_max = radius * 1.4
	smoke.gravity = Vector3(0, 1.2, 0)
	smoke.damping_min = 3.0
	smoke.damping_max = 5.0
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.4
	var pm := SphereMesh.new()
	pm.radius = 0.4
	pm.height = 0.8
	var sm2 := StandardMaterial3D.new()
	sm2.albedo_color = Color(0.22, 0.2, 0.18, 0.7)
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = sm2
	smoke.mesh = pm
	smoke.emitting = true
	root.add_child(smoke)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(ball, "scale", Vector3.ONE * radius * 1.6, 0.25)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.chain().tween_interval(2.0)
	tw.chain().tween_callback(root.queue_free)
	var pl = lvl.get("player")
	if pl and is_instance_valid(pl) and pl.global_position.distance_to(at) < radius * 6.0:
		pl.shake(clampf(1.2 - pl.global_position.distance_to(at) / (radius * 6.0), 0.1, 0.9))


# ------------------------------------------------------------------ melee, grenades, gadgets

const HEAVY_HOLD := 0.4       ## hold fire this long with the blade out, and the swing is a heavy one
const LIGHT_COST := 8.0
const HEAVY_COST := 24.0


## The blade in hand: a short press swings, a long hold winds up and swings hard on release.
## Aim raises the blade to guard: blows are turned aside for stamina.
func _blade_tick(delta: float, holding: bool) -> void:
	var was := guarding
	guarding = Game.held("aim") and not player.input_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _swing <= 0.0 and not player.get("winded")
	guard_age = (0.0 if not was else guard_age + delta) if guarding else 99.0
	if guarding and not was and Net.online and not Net.authority() and Game.main and Game.main.level:
		Game.main.level.shared("_w_guard_up", [Net.me()])   # the host's foes can be turned by a friend's guard too
	if guarding:
		_charge = -1.0
		return
	if holding and _switch <= 0.0:
		if _charge < 0.0:
			_charge = 0.0
		else:
			_charge += delta
		if _charge >= HEAVY_HOLD and _charge - delta < HEAVY_HOLD:
			player.get_parent().sfx("tick", -14, null, 0.6)
	elif _charge >= 0.0:
		strike(_charge >= HEAVY_HOLD)
		_charge = -1.0


func strike(heavy := false) -> void:
	if _melee_cool > 0.0 or _swing > 0.0:
		return
	if not player.spend(HEAVY_COST if heavy else LIGHT_COST):
		return
	var m: Dictionary = ArmsDB.MELEE[melee].duplicate()
	m.dmg = float(m.dmg) * WArms.tier_mult(Game.tier_of(melee))
	_heavy = heavy
	if heavy:
		m.dmg = float(m.dmg) * 2.2
		m.reach = float(m.reach) + 0.4
	_melee_cool = float(m.rate) * (1.5 if heavy else 1.0)
	_swing = 0.5 if heavy else 0.35
	_reloading = false
	_show_melee()
	var lvl = player.get_parent()
	lvl.sfx("swing", -4 if heavy else -6, null, randf_range(0.9, 1.1) * (0.8 if melee == "sledge" else 1.0) * (0.8 if heavy else 1.0))
	get_tree().create_timer(0.24 if heavy else 0.12, false).timeout.connect(func(): _melee_hit(m, heavy))


func _melee_hit(m: Dictionary, heavy := false, blade := true) -> void:
	if not is_instance_valid(player):
		return
	var lvl = player.get_parent()
	var cam := player.cam
	var origin := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var hits := {}
	var sk = _skills()
	if sk:
		m = m.duplicate()
		m.dmg = float(m.dmg) * float(sk.use_bonus("blade").dmg)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * float(m.reach), 1 | 2 | SculptForm.HIT_LAYER)
	q.exclude = [player.get_rid()]
	var r := LesserSpeeb.past_posts(get_world_3d().direct_space_state, q, true)
	var struck = SculptForm.foe_of(r.collider) if not r.is_empty() else null
	if struck is Node and struck.has_method("hurt"):
		hits[struck] = float(m.dmg) * damage_mult * _back_bonus(m, struck)
	# A wide swing sweeps more of what stands before you
	var arc := float(m.get("arc", 0.6)) - (0.1 if heavy else 0.0)
	for e in lvl.get("enemies") if lvl.get("enemies") != null else []:
		if not is_instance_valid(e) or hits.has(e) or not e.is_alive():
			continue
		var to: Vector3 = e.global_position + Vector3(0, 0.6, 0) - origin
		if to.length() < float(m.reach) + 0.6 and fwd.dot(to.normalized()) > arc:
			# ...but not through a wall, a door or the side of a cart: the blade must reach it
			var wq := PhysicsRayQueryParameters3D.create(origin, origin + to, 1)
			wq.exclude = [player.get_rid()]
			var wr := get_world_3d().direct_space_state.intersect_ray(wq)
			if not wr.is_empty() and SculptForm.foe_of(wr.collider) != e:
				continue
			hits[e] = float(m.dmg) * damage_mult * _back_bonus(m, e)
	if not hits.is_empty():
		lvl.sfx("chop", -1 if heavy else -4, null, randf_range(0.85, 1.1) * (0.8 if heavy else 1.0))
		player.shake(0.3 if heavy else 0.15)
		LesserSpeeb.harm_pierce = float(m.get("pierce", 1.0))
		LesserSpeeb.harm_heavy = heavy
		LesserSpeeb.harm_arm = melee if blade else ""   # the butt is only a butt: not the hand cannon's shot, which staggers anything
		Arms.deal(hits, fwd, str(m.get("harm", "blade")))
		LesserSpeeb.harm_pierce = 1.0
		LesserSpeeb.harm_heavy = false
		LesserSpeeb.harm_arm = ""
		if blade:
			_practise("blade", hits)
		_hit_stop(0.09 if heavy else 0.05, hits.keys())
	elif not r.is_empty():
		lvl.puff(r.position, r.normal)
		lvl.sfx("thud", -10)


## A blade that lands holds the world still for a blink, so the blow is felt. With others, time is shared
## and must not stop for one: then only what was struck holds still, on this screen, and the view jolts.
static var stops := 0   ## how many hit-stops have been held (for the tests)
static var held := 0    ## how many struck foes were held still in a fellowship (for the tests)
func _hit_stop(secs: float, struck: Array = []) -> void:
	if Net.online:
		for e in struck:
			if is_instance_valid(e) and e is Node:
				held += 1
				for ap in (e as Node).find_children("*", "AnimationPlayer", true, false):
					var a := ap as AnimationPlayer
					if a.is_playing():
						a.pause()
						get_tree().create_timer(secs, false).timeout.connect(func(): if is_instance_valid(a) and not a.is_playing(): a.play())
		player.shake(0.25 if secs > 0.07 else 0.12)
		return
	if Engine.time_scale < 1.0:
		return
	stops += 1
	Engine.time_scale = 0.05
	await get_tree().create_timer(secs, true, false, true).timeout
	if Engine.time_scale <= 0.05:
		Engine.time_scale = 1.0


## A knife in the back: the blow is worth more against a foe looking elsewhere.
func _back_bonus(m: Dictionary, e) -> float:
	if not m.has("back") or not is_instance_valid(e) or not e is Node3D or e.get("head") == null:
		return 1.0
	var h: Node3D = e.head
	var facing := Vector3(sin(h.global_rotation.y), 0, cos(h.global_rotation.y))
	var to_me: Vector3 = player.global_position - e.global_position
	to_me.y = 0
	return float(m.back) if facing.dot(to_me.normalized()) < 0.2 else 1.0


## Uses quickslot q, if the level has quickslots and something is on it.
func _quick(q: int) -> bool:
	var lv = player.get_parent()
	return pack != null and lv != null and lv.has_method("use_quick") and lv.use_quick(q)


## Throws one of this kind (from a quickslot), whatever kind the hand would choose.
func throw_kind(id: String) -> void:
	if not ArmsDB.GRENADES.has(id):
		return
	var was := grenade
	grenade = id
	throw_grenade()
	grenade = was
	_ui()


func throw_grenade() -> void:
	if pack and grenades <= 0:
		# None of the chosen kind left: the hand finds the other kind, if the pack has any
		for k in ArmsDB.GRENADES:
			if pack.count(k) > 0:
				if Game.main and Game.main.hud:
					Game.main.hud.notify("No %s left. You take a %s." % [ArmsDB.GRENADES[grenade].name, ArmsDB.GRENADES[k].name])
				grenade = k
				break
	if grenades <= 0:
		player.get_parent().sfx("deny", -14)
		if pack and Game.main and Game.main.hud:
			Game.main.hud.notify("You have no grenades. Make them at a workbench, or buy them from a smith.")
		return
	grenades -= 1
	_ui()
	var g: Dictionary = ArmsDB.GRENADES[grenade]
	var cam := player.cam
	var fwd := -cam.global_transform.basis.z
	var vel := (fwd + Vector3.UP * 0.25).normalized() * 16.0 + player.velocity * 0.5
	var at := cam.global_position + fwd * 0.6
	var b := Thrown.make(player.get_parent(), "grenade" if grenade == "frag" else "fire", at, vel)
	b.thrower = player
	b.fuse = float(g.fuse)
	var kind := grenade   # what was thrown: the hand may hold another kind by the time it bursts
	b.on_burst = func(p: Vector3):
		if kind == "incendiary":
			# Where it truly broke is told to the others, so their fire burns where the harm is
			var lv = player.get_parent()
			var hit := FirePool.settle(lv, p)
			Thrown.burn(lv, hit, float(g.radius), float(g.dmg) * damage_mult, float(g.burn), true)
			Net.fx("firepool", hit, Vector3(float(g.radius), float(g.burn), 0))
		else:
			Arms.blast(player.get_parent(), p + Vector3(0, 0.12, 0), float(g.radius), float(g.dmg) * damage_mult, player, "blast", "frag", null, WArms.tier_mult(Game.tier_of(kind)))   # (R5) its work
	Net.fx("throw:%s" % ("grenade" if grenade == "frag" else "fire"), at, vel)
	player.get_parent().sfx("swing", -10, null, 1.4)


func use_gadget() -> void:
	if charges <= 0:
		player.get_parent().sfx("deny", -14)
		return
	var lvl = player.get_parent()
	match gadget:
		"bandages":
			if player.health >= player.max_health - 0.5:
				Game.main.hud.notify("You are whole. The dressing can wait.")
				return
			_heal_left += 40.0
			lvl.sfx("carve", -10, null, 1.3)
		"flare":
			var cam := player.cam
			var fwd := -cam.global_transform.basis.z
			var vel := (fwd + Vector3.UP * 0.4).normalized() * 13.0
			var at := cam.global_position + fwd * 0.6
			var b := Thrown.make(lvl, "flare", at, vel)
			b.fuse = 45.0
			Net.fx("throw:flare", at, vel)
		"mine":
			var p: Vector3 = player.global_position - player.global_transform.basis.z * 1.4
			var b := Thrown.make(lvl, "mine", p + Vector3(0, 0.5, 0), Vector3.ZERO)
			b.thrower = player
			b.fuse = 600.0
			b.armed_after = 1.5
			var work := WArms.tier_mult(Game.tier_of("mine"))   # (R5) its work
			b.on_burst = func(at: Vector3): Arms.blast(lvl, at + Vector3(0, 0.12, 0), 4.5, 140.0 * damage_mult, null, "blast", "mine", null, work)
			Net.fx("throw:mine", p + Vector3(0, 0.5, 0), Vector3.ZERO)
	charges -= 1
	_ui()


# ------------------------------------------------------------------ the guns, made of plain parts

## Makes the guns again (a new finish): the one in hand shows at once.
func refinish() -> void:
	for k in _models:
		_models[k].queue_free()
	_models.clear()
	_show_model()
	_warm_guns()


func _show_model() -> void:
	for k in _models:
		_models[k].visible = false
	var g := gun()
	if not _models.has(g):
		_make_model(g)
	_model = _models[g]
	# Drawn over all else, the dot showed through the sight's body from the hip: it is seen only down the sight
	_dots = _model.find_children("*", "MeshInstance3D", true, false).filter(func(q): return q.has_meta("reticle"))
	_show_dots()
	_model.visible = true
	_pump = _model.get_meta("pump") if _model.has_meta("pump") else null
	var lens := _model.find_children("*", "MeshInstance3D", true, false).filter(func(q): return str(q.get_meta("src", q.name)).contains("light") and str(q.get_meta("src", q.name)).contains("lens"))
	_torch_lens = lens[0] if not lens.is_empty() else null
	_torch_fitted = _torch_lens != null and _torch_lens.name == "gun_light_lens"
	_torch.light_color = LIGHT_COLOR if _torch_fitted else Color(0.95, 0.97, 1.0)
	_torch.spot_angle = LIGHT_CONE if _torch_fitted else 20.0
	_torch.spot_range = LIGHT_RANGE if _torch_fitted else 38.0
	var tip: Vector3 = _model.transform * (_model.get_meta("tip") as Vector3)
	_flash.position = tip
	_flash_mesh.position = tip
	_ui()


func _make_model(g: String) -> Node3D:
	var t0 := Time.get_ticks_usec() if WPerf.on else 0
	var m := _build(g)
	_models[g] = m
	_holder.add_child(m)
	if WPerf.on:
		WPerf.took("gun:" + g, t0)
	# Only in one's own hands is the red dot drawn over all else (on the glass, past the sight's body);
	# on another's gun, or one set down, it hides behind what stands before it
	for q in m.find_children("*", "MeshInstance3D", true, false):
		if q.has_meta("reticle"):
			var rt: Array = q.get_meta("reticle")
			(q as MeshInstance3D).material_override = _reticle_mat(rt[0], rt[1], true)
	return m


## Makes every carried gun ahead of need and draws each once, too small to see, so its model, textures and
## shaders are ready: the first switch to a big gun no longer stalls the game.
var _warm_gen := 0
func _warm_guns() -> void:
	_warm_gen += 1
	var gen := _warm_gen
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	for g in guns:
		prefetch(g)
	# Every gun owned but not carried is read ahead too (only read, not made): taken up at the rack later, it
	# is made from what is already in memory (some 20 ms) and not read from disk then (150-385 ms, 0.44)
	for g in Game.arms_now().get("owned", []):
		if ArmsDB.GUNS.has(str(g)):
			prefetch(str(g))
	for g in guns.duplicate():
		await get_tree().process_frame
		if gen != _warm_gen or not is_inside_tree():
			return
		if _models.has(g):
			continue
		# Its model read on a background thread first: making it then costs no load on this frame
		var path := model_path(g)
		while path != "" and not _kept.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			if gen != _warm_gen or not is_inside_tree():
				return
		if _models.has(g):
			continue
		var m := _make_model(g)
		var was := m.scale
		m.scale = was * 0.001
		m.visible = true
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(m):
			return
		m.scale = was
		m.visible = m == _model


## How near something solid stands ahead of the gun: 0 clear, 1 right at the muzzle's root.
func _wall_tuck() -> float:
	if player == null or player.cam == null or not is_inside_tree() or blade_out:
		return 0.0
	var reach := 0.95 if _model == null else clampf(0.35 + float((_model.get_meta("bb") as AABB).size.z if _model.has_meta("bb") else 0.6), 0.6, 1.4)
	var cam: Camera3D = player.cam
	var from := cam.global_position
	var near := reach
	var space := get_world_3d().direct_space_state
	for off in [Vector3.ZERO, Vector3(0.16, -0.19, 0.0)]:
		var a: Vector3 = from + cam.global_transform.basis * off
		var q := PhysicsRayQueryParameters3D.create(a, a - cam.global_transform.basis.z * reach, 1)
		q.exclude = [player.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			near = minf(near, a.distance_to(hit.position))
	return clampf((reach - near) / (reach * 0.65), 0.0, 1.0)


func _show_dots() -> void:
	for q in _dots:
		if is_instance_valid(q):
			q.visible = _aim > 0.7


func _show_melee() -> void:
	for k in _melee_models:
		_melee_models[k].visible = false
	if not _melee_models.has(melee):
		_melee_models[melee] = _build_melee(melee)
		_melee_holder.add_child(_melee_models[melee])
	_melee_models[melee].visible = true


func _mat(c: Color, metal := 0.0, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


func _metal() -> StandardMaterial3D:
	if Game.gilded:
		return _mat(Color(0.85, 0.66, 0.3), 1.0, 0.22)
	return _mat(Color(0.12, 0.12, 0.13), 0.8, 0.35)


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _tube(r: float, length: float, pos: Vector3, m: Material, parent: Node3D, r2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r2 < 0.0 else r2
	cm.height = length
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation.x = PI / 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A node for the magazine, so a reload can pull it out and put a fresh one in.
func _mag_node(n: Node3D) -> Node3D:
	var m := Node3D.new()
	n.add_child(m)
	n.set_meta("mag", m)
	return m


## The sniper's own long glass. In the trials it always has it; in the waste it is a part to make and fit.
static func built_glass(g: String, fit: Array) -> bool:
	return g == "sniper" and (not Game.waste_bar() or "scope" in fit)


## Builds a gun from plain shapes: barrel along -Z, the hand at the origin, the stock behind.
## mnts: what is fitted to it; null means whatever this pilgrim has chosen for the gun.
func _build(g: String, mnts = null) -> Node3D:
	var n := Node3D.new()
	var fit: Array = Game.mounts_of(g) if mnts == null else mnts
	var far_tint: Color = FAR_TINT.get(g, Color(0, 0, 0, 0))
	g = ArmsDB.look(g)   # a far arm wears the body of the gun it borrows
	# A far part is drawn as the waste's part it grows from, then dressed in its own stuff's colour (_far_dress)
	var far_of := {}
	for m in fit:
		if ArmsDB.part_look(m) != m:
			far_of[ArmsDB.part_look(m)] = m
	fit = fit.map(func(m): return ArmsDB.part_look(m))
	var ext: bool = "ext_mag" in fit
	var metal := _metal()
	var dark := _mat(Color(0.07, 0.07, 0.075), 0.5, 0.5)
	var wood := _mat(Color(0.34, 0.2, 0.11), 0.0, 0.55)
	var wood2 := _mat(Color(0.25, 0.14, 0.08), 0.0, 0.6)
	var brass := _mat(Color(0.7, 0.55, 0.3), 0.9, 0.3)
	var olive := _mat(Color(0.2, 0.22, 0.16), 0.2, 0.7)
	var pump := Node3D.new()
	n.add_child(pump)
	n.set_meta("pump", pump)
	var top := 0.05                       # where a sight sits
	var tip := Vector3(0, 0.03, -0.8)     # the muzzle
	var rear_z := 0.08                    # where the rear sight sits
	var front := Vector3(0, 0.03, -0.7)   # the top of the barrel, near the muzzle
	var fore := Vector3(0, -0.04, -0.3)   # under the fore-end, where a grip hangs
	match g:
		"shotgun", "autoshotgun":
			_box(Vector3(0.05, 0.076, 0.27), Vector3(0, 0, 0.03), metal, n)
			_box(Vector3(0.052, 0.02, 0.2), Vector3(0, -0.03, 0.02), dark, n)
			_box(Vector3(0.004, 0.024, 0.075), Vector3(0.026, 0.012, 0.0), brass, n)
			_tube(0.0145, 0.64, Vector3(0, 0.02, -0.42), metal, n)
			_tube(0.0165, 0.012, Vector3(0, 0.02, -0.735), dark, n)
			var tube_len := 0.6 if ext else 0.47
			_tube(0.0125, tube_len, Vector3(0, -0.014, -0.105 - tube_len * 0.5), metal, n)
			_tube(0.015, 0.02, Vector3(0, -0.014, -0.105 - tube_len), dark, n)
			_box(Vector3(0.012, 0.05, 0.014), Vector3(0, 0.003, -0.52), dark, n)
			# The stock: wrist, comb and butt
			_box(Vector3(0.036, 0.05, 0.13), Vector3(0, -0.035, 0.215), wood, n, Vector3(-0.4, 0, 0))
			_box(Vector3(0.04, 0.085, 0.22), Vector3(0, -0.062, 0.385), wood, n, Vector3(-0.1, 0, 0))
			_box(Vector3(0.042, 0.1, 0.016), Vector3(0, -0.073, 0.5), dark, n, Vector3(-0.1, 0, 0))
			# Trigger and its guard
			_box(Vector3(0.008, 0.006, 0.075), Vector3(0, -0.07, 0.085), dark, n)
			_box(Vector3(0.008, 0.03, 0.006), Vector3(0, -0.055, 0.047), dark, n)
			_box(Vector3(0.005, 0.022, 0.005), Vector3(0, -0.052, 0.09), brass, n, Vector3(0.3, 0, 0))
			# The slide under the barrel, ribbed
			_box(Vector3(0.046, 0.048, 0.18), Vector3(0, -0.016, -0.3), wood, pump)
			for i in 5:
				_box(Vector3(0.049, 0.05, 0.008), Vector3(0, -0.016, -0.36 + i * 0.03), wood2, pump)
			_box(Vector3(0.006, 0.008, 0.2), Vector3(0.021, -0.005, -0.14), dark, pump)
			tip = Vector3(0, 0.02, -0.75)
			top = 0.038
			rear_z = 0.1
			front = Vector3(0, 0.0345, -0.7)
			fore = Vector3(0, -0.04, -0.3)
		"machine_gun", "lmg", "smg", "carbine":
			_box(Vector3(0.048, 0.06, 0.36), Vector3(0, 0.012, 0.0), metal, n)
			_box(Vector3(0.044, 0.04, 0.2), Vector3(0, -0.036, 0.04), dark, n)
			_box(Vector3(0.02, 0.008, 0.34), Vector3(0, 0.046, -0.01), dark, n)
			_box(Vector3(0.004, 0.02, 0.06), Vector3(0.025, 0.018, -0.02), brass, n)
			# Hand guard with its vents
			_box(Vector3(0.052, 0.058, 0.25), Vector3(0, 0.008, -0.3), olive, n)
			for i in 4:
				_box(Vector3(0.054, 0.012, 0.03), Vector3(0, 0.014, -0.39 + i * 0.055), dark, n)
			_tube(0.011, 0.26, Vector3(0, 0.012, -0.54), dark, n)
			_box(Vector3(0.02, 0.036, 0.022), Vector3(0, 0.024, -0.5), dark, n)
			_tube(0.016, 0.055, Vector3(0, 0.012, -0.665), metal, n)
			# Magazine, curved; longer when extended
			var magn := _mag_node(n)
			_box(Vector3(0.03, 0.1, 0.062), Vector3(0, -0.095, -0.055), dark, magn, Vector3(0.12, 0, 0))
			_box(Vector3(0.03, 0.09 if not ext else 0.16, 0.06), Vector3(0, -0.175 if not ext else -0.2, -0.078 if not ext else -0.09), dark, magn, Vector3(0.34, 0, 0))
			# Grip, trigger, stock
			_box(Vector3(0.034, 0.1, 0.044), Vector3(0, -0.09, 0.125), olive, n, Vector3(-0.3, 0, 0))
			_box(Vector3(0.008, 0.006, 0.07), Vector3(0, -0.066, 0.06), dark, n)
			_box(Vector3(0.005, 0.02, 0.005), Vector3(0, -0.055, 0.075), dark, n, Vector3(0.3, 0, 0))
			_tube(0.014, 0.16, Vector3(0, 0.012, 0.25), dark, n)
			_box(Vector3(0.042, 0.1, 0.13), Vector3(0, -0.012, 0.36), olive, n)
			_box(Vector3(0.044, 0.11, 0.014), Vector3(0, -0.014, 0.432), dark, n)
			_box(Vector3(0.012, 0.014, 0.04), Vector3(0.03, 0.03, 0.06), dark, pump)
			tip = Vector3(0, 0.012, -0.695)
			top = 0.05
			rear_z = 0.12
			front = Vector3(0, 0.042, -0.5)
			fore = Vector3(0, -0.022, -0.3)
			if g == "smg":   # short, its own body put in over all this (see RIGGED_GUNS)
				tip = Vector3(0, 0.042, -0.43)
				front = Vector3(0, 0.088, -0.378)
				fore = Vector3(0, 0.0, -0.25)
			if g == "lmg":   # longer, with a heavy barrel
				tip = Vector3(0, 0.012, -0.82)
				front = Vector3(0, 0.042, -0.62)
				fore = Vector3(0, -0.03, -0.36)
			if g == "carbine":   # long, with a wooden stock; its own body put in over all this (see SCANNED_GUNS)
				tip = Vector3(0, 0.0265, -0.86)
				front = Vector3(0, 0.05, -0.76)
				fore = Vector3(0, -0.03, -0.33)
		"sniper":
			_box(Vector3(0.044, 0.056, 0.3), Vector3(0, 0.006, 0.02), metal, n)
			_tube(0.0135, 0.8, Vector3(0, 0.014, -0.53), dark, n, 0.0095)
			_tube(0.014, 0.05, Vector3(0, 0.014, -0.95), metal, n)
			# One long stock of wood: fore-end, wrist, butt and cheek rest
			_box(Vector3(0.05, 0.044, 0.46), Vector3(0, -0.028, -0.17), wood, n)
			_box(Vector3(0.046, 0.03, 0.1), Vector3(0, -0.02, -0.43), wood2, n)
			_box(Vector3(0.036, 0.05, 0.13), Vector3(0, -0.04, 0.2), wood, n, Vector3(-0.42, 0, 0))
			_box(Vector3(0.042, 0.1, 0.24), Vector3(0, -0.06, 0.37), wood, n, Vector3(-0.08, 0, 0))
			_box(Vector3(0.036, 0.03, 0.14), Vector3(0, 0.0, 0.35), wood2, n)
			_box(Vector3(0.044, 0.115, 0.016), Vector3(0, -0.068, 0.495), dark, n)
			_box(Vector3(0.03, 0.05 if not ext else 0.1, 0.07), Vector3(0, -0.07 if not ext else -0.095, -0.02), dark, _mag_node(n))
			_box(Vector3(0.008, 0.006, 0.07), Vector3(0, -0.07, 0.085), dark, n)
			top = 0.034
			rear_z = 0.1
			front = Vector3(0, 0.026, -0.9)
			# The glass it was made to carry: always in the trials; in the waste, only once a scope is fitted
			if built_glass(g, fit):
				_tube(0.02, 0.26, Vector3(0, 0.082, 0.0), dark, n)
				_tube(0.028, 0.07, Vector3(0, 0.082, -0.16), dark, n, 0.021)
				_box(Vector3(0.014, 0.03, 0.016), Vector3(0, 0.055, -0.07), metal, n)
				_box(Vector3(0.014, 0.03, 0.016), Vector3(0, 0.055, 0.07), metal, n)
			_tube(0.021, 0.05, Vector3(0, 0.082, 0.15), dark, n, 0.025)
			_box(Vector3(0.016, 0.04, 0.02), Vector3(0, 0.05, -0.07), metal, n)
			_box(Vector3(0.016, 0.04, 0.02), Vector3(0, 0.05, 0.08), metal, n)
			_box(Vector3(0.016, 0.02, 0.016), Vector3(0, 0.108, 0.01), metal, n)
			# The bolt
			_box(Vector3(0.05, 0.01, 0.01), Vector3(0.045, 0.012, 0.13), metal, pump)
			_box(Vector3(0.018, 0.018, 0.018), Vector3(0.072, 0.008, 0.13), dark, pump)
			tip = Vector3(0, 0.014, -0.975)
			top = 0.108
			front = Vector3(0, 0.024, -0.9)
			fore = Vector3(0, -0.05, -0.28)
		"rocket":
			_tube(0.058, 0.95, Vector3(0, 0.0, -0.1), olive, n)
			_tube(0.068, 0.07, Vector3(0, 0.0, -0.56), dark, n)
			_tube(0.062, 0.03, Vector3(0, 0.0, -0.3), dark, n)
			_tube(0.062, 0.03, Vector3(0, 0.0, 0.12), dark, n)
			_tube(0.062, 0.16, Vector3(0, 0.0, 0.44), dark, n, 0.085)
			_box(Vector3(0.036, 0.11, 0.05), Vector3(0, -0.105, 0.0), dark, n, Vector3(0.2, 0, 0))
			_box(Vector3(0.036, 0.1, 0.045), Vector3(0, -0.1, -0.22), dark, n)
			_box(Vector3(0.008, 0.006, 0.08), Vector3(0, -0.075, -0.045), dark, n)
			_box(Vector3(0.07, 0.03, 0.12), Vector3(0, -0.065, 0.24), _mat(Color(0.25, 0.2, 0.15), 0.0, 0.9), n)
			var head := _tube(0.045, 0.14, Vector3(0, 0, -0.6), _mat(Color(0.35, 0.33, 0.28), 0.4, 0.5), pump, 0.02)
			head.rotation.x = -PI / 2
			_tube(0.046, 0.03, Vector3(0, 0, -0.535), brass, pump)
			tip = Vector3(0, 0.0, -0.66)
			top = 0.06
			rear_z = 0.05
			front = Vector3(0, 0.068, -0.5)
			fore = Vector3(0, -0.06, -0.38)
		"minigun":
			_box(Vector3(0.13, 0.13, 0.26), Vector3(0, -0.02, 0.12), dark, n)
			_box(Vector3(0.1, 0.1, 0.06), Vector3(0, -0.02, -0.03), metal, n)
			_box(Vector3(0.09, 0.14, 0.16), Vector3(-0.11, -0.07, 0.1), olive, _mag_node(n))
			_box(Vector3(0.03, 0.02, 0.1), Vector3(-0.07, 0.02, 0.02), brass, n, Vector3(0, 0, 0.5))
			# Carried by a handle above and a grip behind
			_box(Vector3(0.02, 0.05, 0.02), Vector3(0, 0.07, 0.03), metal, n)
			_box(Vector3(0.02, 0.05, 0.02), Vector3(0, 0.07, 0.2), metal, n)
			_box(Vector3(0.024, 0.02, 0.2), Vector3(0, 0.1, 0.115), dark, n)
			_box(Vector3(0.036, 0.1, 0.045), Vector3(0, -0.1, 0.28), dark, n, Vector3(-0.3, 0, 0))
			for i in 6:
				var a := i * TAU / 6.0
				_tube(0.012, 0.62, Vector3(cos(a) * 0.035, sin(a) * 0.035, -0.34), metal, pump)
			_tube(0.052, 0.03, Vector3(0, 0, -0.2), dark, pump)
			_tube(0.052, 0.03, Vector3(0, 0, -0.42), dark, pump)
			_tube(0.052, 0.03, Vector3(0, 0, -0.62), dark, pump)
			pump.position = Vector3(0, -0.02, 0)
			tip = Vector3(0, -0.02, -0.68)
		"flamer":
			# A fuel tank slung under, a long nozzle, and a pilot light at the mouth
			_tube(0.03, 0.62, Vector3(0, 0.0, -0.18), metal, n)
			_tube(0.04, 0.08, Vector3(0, 0.0, -0.5), dark, n)
			_tube(0.036, 0.04, Vector3(0, 0.0, 0.08), dark, n)
			_box(Vector3(0.05, 0.06, 0.24), Vector3(0, -0.02, 0.2), dark, n)
			_tube(0.06, 0.26, Vector3(0, -0.1, -0.02), _mat(Color(0.45, 0.2, 0.12), 0.4, 0.6), _mag_node(n))
			_box(Vector3(0.036, 0.1, 0.045), Vector3(0, -0.08, 0.18), dark, n, Vector3(-0.3, 0, 0))
			_box(Vector3(0.036, 0.1, 0.045), Vector3(0, -0.07, -0.3), dark, n)
			_tube(0.008, 0.06, Vector3(0, -0.045, -0.53), brass, n)
			var pilot := OmniLight3D.new()
			pilot.light_color = Color(0.5, 0.7, 1.0)
			pilot.light_energy = 0.4
			pilot.omni_range = 0.6
			pilot.position = Vector3(0, -0.04, -0.57)
			n.add_child(pilot)
			tip = Vector3(0, 0.0, -0.56)
			top = 0.04
			front = Vector3(0, 0.035, -0.45)
			fore = Vector3(0, -0.07, -0.3)
			top = 0.11
			rear_z = 0.2
			front = Vector3(0, 0.11, 0.03)
		"pistol", "pistol9":
			_box(Vector3(0.028, 0.026, 0.17), Vector3(0, 0.01, -0.065), metal, n)
			_box(Vector3(0.03, 0.105, 0.046), Vector3(0, -0.05, 0.005), dark, n, Vector3(-0.2, 0, 0))
			_box(Vector3(0.033, 0.07, 0.03), Vector3(0, -0.05, 0.007), wood2, n, Vector3(-0.2, 0, 0))
			# The magazine sits up in the grip; only its base shows, or all of it while it is changed
			var pm := _mag_node(n)
			_box(Vector3(0.024, 0.09, 0.032), Vector3(0, -0.06, 0.006), metal, pm, Vector3(-0.2, 0, 0))
			if ext:
				_box(Vector3(0.024, 0.06, 0.036), Vector3(0, -0.125, 0.022), metal, pm, Vector3(-0.2, 0, 0))
			_box(Vector3(0.007, 0.005, 0.06), Vector3(0, -0.035, -0.05), dark, n)
			_box(Vector3(0.007, 0.03, 0.005), Vector3(0, -0.02, -0.08), dark, n)
			_box(Vector3(0.004, 0.018, 0.004), Vector3(0, -0.018, -0.04), brass, n, Vector3(0.3, 0, 0))
			# The slide, with its grooves and port
			_box(Vector3(0.031, 0.032, 0.2), Vector3(0, 0.038, -0.07), dark, pump)
			for i in 4:
				_box(Vector3(0.033, 0.024, 0.005), Vector3(0, 0.038, 0.0 + i * 0.009), metal, pump)
			_box(Vector3(0.004, 0.012, 0.04), Vector3(0.016, 0.044, -0.07), brass, pump)
			_tube(0.008, 0.02, Vector3(0, 0.036, -0.175), metal, n)
			_box(Vector3(0.008, 0.016, 0.012), Vector3(0, 0.035, 0.036), metal, n, Vector3(-0.5, 0, 0))
			tip = Vector3(0, 0.036, -0.185)
			top = 0.054
			rear_z = 0.02
			front = Vector3(0, 0.054, -0.16)
		"hand_cannon":
			# Two short barrels side by side over a fore-end, broken open to load (see SCANNED_GUNS)
			for sx in [-1, 1]:
				_tube(0.015, 0.27, Vector3(sx * BORES.hand_cannon, 0.035, -0.225), metal, n)
			_box(Vector3(0.044, 0.07, 0.12), Vector3(0, 0.0, -0.03), metal, n)
			_box(Vector3(0.034, 0.1, 0.05), Vector3(0, -0.06, 0.07), wood, n, Vector3(-0.5, 0, 0))
			tip = Vector3(0, 0.035, -0.36)
			top = 0.07
			rear_z = 0.0
			front = Vector3(0, 0.05, -0.34)
			fore = Vector3(0, -0.01, -0.2)
		"revolver":
			_tube(0.0115, 0.2, Vector3(0, 0.032, -0.16), metal, n)
			_box(Vector3(0.012, 0.014, 0.17), Vector3(0, 0.012, -0.145), metal, n)
			_box(Vector3(0.03, 0.062, 0.1), Vector3(0, 0.014, -0.01), metal, n)
			_tube(0.027, 0.058, Vector3(0, 0.02, -0.02), dark, n)
			for i in 6:
				var a := i * TAU / 6.0 + 0.5
				_tube(0.006, 0.06, Vector3(cos(a) * 0.024, 0.02 + sin(a) * 0.024, -0.02), metal, n)
			_box(Vector3(0.032, 0.07, 0.04), Vector3(0, -0.045, 0.04), wood, n, Vector3(-0.35, 0, 0))
			_box(Vector3(0.032, 0.05, 0.045), Vector3(0, -0.09, 0.062), wood, n, Vector3(-0.1, 0, 0))
			_box(Vector3(0.007, 0.005, 0.05), Vector3(0, -0.045, -0.02), metal, n)
			_box(Vector3(0.007, 0.028, 0.005), Vector3(0, -0.032, -0.045), metal, n)
			_box(Vector3(0.008, 0.022, 0.014), Vector3(0, 0.052, 0.04), dark, n, Vector3(-0.6, 0, 0))
			tip = Vector3(0, 0.032, -0.265)
			top = 0.046
			rear_z = 0.03
			front = Vector3(0, 0.0435, -0.24)
	var scan_top := _scan_gun(g, n, fit)
	if scan_top > -1.0:
		top = scan_top   # its own sights are on it; a fitted sight sits on its top
		# Its mouth and the underside of its fore-end, as the scanned body has them
		tip = SCAN_TIP.get(g, tip)
		if has_muzzle(fit):
			tip.z += float(BRAKE_LEN.get(g, 0.0))
		rear_z = SCAN_REAR_Z.get(g, rear_z)   # a fitted sight goes on its own rail
		var under := _cut_line(n, g, 1, 0.0, fore.z)
		if under.x < 8.0:
			fore.y = under.x
	_frame_parts(g, fit, n, tip, far_of)
	tip = n.get_meta("tip_after", tip)
	if scan_top <= -1.0:
		# A plain-shape gun: the sights sit on what is really its top, so the eye never looks through it
		top = maxf(top, _geo_top(n))
	var eye := top + 0.012
	var sight := ""
	for m in fit:
		if ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot == "sight":
			sight = m
	var before_sight := n.get_children()
	# The pack's own sight, on a rail, where it has one
	var scan_eye := -1.0
	if sight != "" and scan_top > -1.0:
		# A scanned body's top is its tallest part (a hammer, a rear sight): the sight sits on the
		# metal right under it instead, so it does not float above the gun
		var sz := rear_z - (0.12 if sight in ["scope", "combat_scope"] else 0.08)
		var tops: Array = []
		for k in 5:
			var h := _cut_line(n, g, 1, 0.0, sz - 0.03 + k * 0.015).y
			if h > -8.0:
				tops.append(h)
		tops.sort()
		if tops.size() >= 2:
			# On a rail, the tops of its ridges; on a slide or a frame, its surface (a rear sight or a
			# hammer standing up in the way is not counted)
			top = minf(top, tops[-1] if g in RAILED else tops[1])
			eye = top + 0.012
	var sight_from := n.get_child_count()
	var sight_far: String = far_of.get(sight, "")
	if sight != "" and not (sight == "scope" and built_glass(g, fit)):
		scan_eye = _put_sight(n, g, sight, top, rear_z)
	if scan_eye > -1.0:
		eye = scan_eye
		sight = "-"
	match ACC_FAMILY.get(sight, sight):
		"-":
			pass
		"red_dot":
			_box(Vector3(0.026, 0.008, 0.06), Vector3(0, top + 0.004, rear_z - 0.08), dark, n)
			for sx in [-1, 1]:
				_box(Vector3(0.004, 0.034, 0.012), Vector3(0.016 * sx, top + 0.024, rear_z - 0.1), dark, n)
			_box(Vector3(0.036, 0.004, 0.012), Vector3(0, top + 0.042, rear_z - 0.1), dark, n)
			var glass := _mat(Color(0.5, 0.75, 0.8, 0.12))
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_box(Vector3(0.028, 0.03, 0.002), Vector3(0, top + 0.024, rear_z - 0.1), glass, n)
			var dot := _mat(Color(1, 0.15, 0.1))
			dot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_box(Vector3(0.003, 0.003, 0.001), Vector3(0, top + 0.024, rear_z - 0.099), dot, n)
			eye = top + 0.024
		"scope":
			if g != "sniper" or not built_glass(g, fit):
				_tube(0.018, 0.2, Vector3(0, top + 0.034, rear_z - 0.1), dark, n)
				_tube(0.025, 0.05, Vector3(0, top + 0.034, rear_z - 0.22), dark, n, 0.019)
				_tube(0.019, 0.04, Vector3(0, top + 0.034, rear_z + 0.015), dark, n, 0.022)
				_box(Vector3(0.014, 0.022, 0.016), Vector3(0, top + 0.01, rear_z - 0.15), metal, n)
				_box(Vector3(0.014, 0.022, 0.016), Vector3(0, top + 0.01, rear_z - 0.04), metal, n)
			eye = float(n.get_meta("glass_y", 0.082)) if built_glass(g, fit) else top + 0.034
		_:
			if built_glass(g, fit):
				eye = float(n.get_meta("glass_y", 0.082))
			else:
				# Iron sights: a notch behind and a post before (a scanned gun has its own)
				for sx in ([] if scan_top > -1.0 else [-1, 1]):
					_box(Vector3(0.005, 0.012, 0.008), Vector3(0.0075 * sx, top + 0.006, rear_z), dark, n)
				if scan_top <= -1.0:
					_box(Vector3(0.022, 0.004, 0.01), Vector3(0, top + 0.001, rear_z), dark, n)
					var h := maxf(0.008, eye - front.y)
					_box(Vector3(0.004, h, 0.006), Vector3(0, front.y + h * 0.5, front.z), dark, n)
					_box(Vector3(0.012, 0.003, 0.01), Vector3(0, front.y + 0.001, front.z), dark, n)
	if sight_far != "":
		_far_dress(n, sight_from, sight_far)
	# A sight on a pistol's slide rides on the slide: it goes back with it on each shot and reload
	if g in SLIDE_SIGHT and n.has_meta("pump") and n.get_meta("pump") is Node3D:
		var slide: Node3D = n.get_meta("pump")
		var to_slide := Transform3D.IDENTITY
		var at: Node = slide
		while at != null and at != n:
			to_slide = (at as Node3D).transform * to_slide
			at = at.get_parent()
		if at == n:
			for c in n.get_children():
				if c is Node3D and not c in before_sight and c != slide:
					var xf: Transform3D = to_slide.affine_inverse() * (c as Node3D).transform
					n.remove_child(c)
					slide.add_child(c)
					(c as Node3D).transform = xf
	for m in fit:
		var acc_from := n.get_child_count()
		if ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot == "light":
			_put_light(n, g, fore, tip)
			continue
		if ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot in ["muzzle", "grip"]:
			var put: Variant = _put_acc(n, g, m, tip, fore)
			if put != null:
				if ArmsDB.ATTACHMENTS[m].slot == "muzzle":
					tip = put
				if far_of.has(m):
					_far_dress(n, acc_from, far_of[m])
				continue
		match ACC_FAMILY.get(m, m):
			"suppressor":
				_tube(0.022, 0.19, tip + Vector3(0, 0, -0.085), dark, n)
				_tube(0.0235, 0.012, tip + Vector3(0, 0, -0.02), metal, n)
				tip += Vector3(0, 0, -0.18)
			"foregrip":
				_box(Vector3(0.03, 0.012, 0.05), fore, dark, n)
				_box(Vector3(0.026, 0.085, 0.03), fore + Vector3(0, -0.045, 0.004), dark, n, Vector3(0.12, 0, 0))
		if far_of.has(m):
			_far_dress(n, acc_from, far_of[m])
	n.set_meta("tip", tip)
	if sight == "" and not built_glass(g, fit):
		eye -= float(IRON_DROP.get(g, 0.0))   # the scanned body's top is a hammer or slide: its own sights sit lower
		n.set_meta("eye_x", float(IRON_SIDE.get(g, 0.0)))
		if SIGHT_LINE.has(g):
			# Turned so the rear's middle and the front's middle sit on the eye's line, the rear on the eye
			var rear: Vector3 = SIGHT_LINE[g][0]
			var tb := Basis.looking_at(SIGHT_LINE[g][1] - rear).inverse()
			var at: Vector3 = tb * rear
			eye = at.y
			n.set_meta("eye_x", -at.x)
			n.set_meta("eye_rot", tb.get_euler())
			n.set_meta("eye_z", -float(SIGHT_LINE[g][2]) - at.z)
	n.set_meta("eye", eye)
	n.set_meta("fore", fore)
	if n.has_meta("brk"):
		# What is fitted ahead of the hinge (a sight on the rib, a muzzle part) swings down with the barrels
		var bk: Node3D = n.get_meta("brk")
		for c in n.get_children():
			if c is Node3D and c != bk and not c.has_meta("src") and c != n.get_meta("pump") and (c as Node3D).position.z < float(BREAK_REAR.get(g, bk.position.z)):
				var t: Transform3D = bk.transform.affine_inverse() * (c as Node3D).transform
				n.remove_child(c)
				bk.add_child(c)
				(c as Node3D).transform = t
	if Game.gilded:
		gild(n)
	elif far_tint.a > 0.0:
		gild(n, far_tint)
	return n


## The gilded finish: the gun keeps its own model and is washed over in gold.
## The sheen of the far lands' stuff on the arms made of it.
const FAR_TINT := {"carbine": Color(1.0, 0.72, 0.3, 0.3), "hand_cannon": Color(0.55, 0.52, 0.5, 0.45), "war_pick": Color(0.62, 0.8, 0.95, 0.45)}


static func gild(n: Node, tint := Color(0.95, 0.72, 0.28, 0.6)) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = tint
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.metallic = 1.0
	gold.roughness = 0.25
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = gold


## Sights, muzzles and grips from "Free weapon accessories" (Rotten Design, CC-BY 4.0): each part's piece of the
## pack, or {gun: piece} where it differs by gun ("" for the rest). A sight clamps onto the rail (SIGHT_CUT).
const ACC_PATH := "res://assets/models/arms/accessories/accessories.glb"
const ACC := {
	"red_dot": "Sight 1", "reflex": "Sight 2", "holo": "Sight 3", "scope": "Scope 3_001", "combat_scope": "Scope 1",
	"suppressor": {"pistol": "Silencer Mini", "pistol9": "Silencer Mini", "shotgun": "Silencer Shotgun", "sniper": "Silencer 2", "lmg": "Silencer 3", "": "Silencer 1"},
	"heavy_suppressor": "Silencer 4",
	"compensator": {"pistol": "Compensator 1", "pistol9": "Compensator 1", "revolver": "Compensator 1", "shotgun": "Compensator 1", "sniper": "Compensator 3", "lmg": "Compensator 3", "": "Compensator 4"},
	"muzzle_brake": "Compensator 2",
	"flash_hider": {"pistol": "Flashhider", "pistol9": "Flashhider", "revolver": "Flashhider", "": "Flashhider 2"},
	"foregrip": "Cube_001", "angled_grip": "Cube", "slim_grip": "Plane", "bipod": "Plane",
}
## How deep the cut in each sight's foot is (the rail's height it takes in), measured from the pack.
const SIGHT_CUT := {"red_dot": 0.008, "reflex": 0.0072, "holo": 0.008, "scope": 0.0068, "combat_scope": 0.0092}
## The guns with a rail along their top.
## (The carbine's is its scope mount, put on only with a sight: so it is railed whenever a sight is there to sit on it.)
const RAILED := ["machine_gun", "carbine", "autoshotgun"]
## How long a scanned gun's own brake or flash hider is: a fitted muzzle part goes on in its place.
const BRAKE_LEN := {"lmg": 0.0935, "machine_gun": 0.049, "carbine": 0.093}


static func has_muzzle(fit: Array) -> bool:
	return fit.any(func(m): return ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot == "muzzle")


## Where a scanned gun's rail puts a fitted sight (as rear_z: a sight sits 0.08 before it, a scope 0.12)
const SCAN_REAR_Z := {"carbine": 0.01, "hand_cannon": -0.08, "autoshotgun": -0.03, "pistol9": 0.055, "pistol": 0.045, "lmg": 0.05, "smg": 0.075}
## How far a fitted sight's foot sits down round the top of a gun with no rail (its clamp closing on the slide)
const SIGHT_SINK := {"pistol9": 0.006, "pistol": 0.006}
## A gun whose top the cut lines cannot read (a rigged body): [its metal's height, where the sight's foot sits]
## under a fitted sight. The SMG's sight sits on a claw mount over the bumps on its receiver.
const SIGHT_SEAT := {"smg": [0.095, 0.104], "lmg": [0.046, 0.055, -0.075]}
## The pack's pieces are not all to one scale: most are a tenth, the grips and rails larger
const ACC_SCALE := {"Cube": 0.25, "Cube_001": 0.26, "Plane": 0.25, "Rail 1": 0.17, "Rail 2": 0.17, "Rail 3": 0.17}
## The pack's grips are cut thin (a hand's grip is near 3 cm across): widened to that.
const ACC_FAT := {"Cube": 2.0, "Cube_001": 1.8, "Plane": 2.0}
## The height of the highest visible piece of a gun, in its own space.
func _geo_top(n: Node3D) -> float:
	var best := -1.0
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		for c in (it[0] as Node).get_children():
			if not (c is Node3D) or not (c as Node3D).visible:
				continue
			var t: Transform3D = it[1] * (c as Node3D).transform
			if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
				best = maxf(best, (t * (c as MeshInstance3D).mesh.get_aabb()).end.y)
			stack.append([c, t])
	return best


static var _tops := {}
static var _cuts := {}


## Where a straight line through a built gun meets its metal: the line runs across (axis 0) at (y, z), up
## (axis 1) at (x, z), or along the barrel (axis 2) at (x, y). Gives back the nearest and furthest meetings along it, or (9, -9) if none.
## Cached per gun.
func _cut_line(n: Node3D, g: String, axis: int, u: float, w: float) -> Vector2:
	var key := "%s:%d:%.4f:%.4f:%s" % [g, axis, u, w, Game.gilded]
	if _cuts.has(key):
		return _cuts[key]
	var out := Vector2(9.0, -9.0)
	if DisplayServer.get_name() == "headless":
		return out   # no mesh data without a renderer (tests, a server): the drawn guns are not seen there
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		for c in (it[0] as Node).get_children():
			if not (c is Node3D) or not (c as Node3D).visible:
				continue
			var t: Transform3D = it[1] * (c as Node3D).transform
			stack.append([c, t])
			if not (c is MeshInstance3D) or not ((c as MeshInstance3D).mesh is ArrayMesh):
				continue
			var m: ArrayMesh = (c as MeshInstance3D).mesh
			for si in m.get_surface_count():
				var arr: Array = m.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var count := ids.size() if ids.size() > 0 else vs.size()
				for i in range(0, count - 2, 3):
					var a := t * vs[ids[i] if ids.size() > 0 else i]
					var b := t * vs[ids[i + 1] if ids.size() > 0 else i + 1]
					var d := t * vs[ids[i + 2] if ids.size() > 0 else i + 2]
					# Into the plane across the line: (p, q) are the two coordinates the line is fixed at
					var pa := _across(a, axis)
					var pb := _across(b, axis)
					var pd := _across(d, axis)
					var q := Vector2(u, w)
					var den := (pb.y - pd.y) * (pa.x - pd.x) + (pd.x - pb.x) * (pa.y - pd.y)
					if absf(den) < 1e-12:
						continue
					var l1 := ((pb.y - pd.y) * (q.x - pd.x) + (pd.x - pb.x) * (q.y - pd.y)) / den
					var l2 := ((pd.y - pa.y) * (q.x - pd.x) + (pa.x - pd.x) * (q.y - pd.y)) / den
					var l3 := 1.0 - l1 - l2
					if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
						continue
					var h := l1 * a[axis] + l2 * b[axis] + l3 * d[axis]
					out = Vector2(minf(out.x, h), maxf(out.y, h))
	_cuts[key] = out
	return out


static func _across(v: Vector3, axis: int) -> Vector2:
	match axis:
		0:
			return Vector2(v.y, v.z)
		1:
			return Vector2(v.x, v.z)
	return Vector2(v.x, v.y)

## The highest metal of a built gun along its middle between two depths (cached per gun); -1 if none.
func _top_near(n: Node3D, g: String, z0: float, z1: float) -> float:
	var key := "%s:%.3f:%s" % [g, z0, Game.gilded]
	if _tops.has(key):
		return _tops[key]
	var best := -1.0
	var stack: Array = [[n, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		for c in (it[0] as Node).get_children():
			if not (c is Node3D) or not (c as Node3D).visible:
				continue
			var t: Transform3D = it[1] * (c as Node3D).transform
			if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
				var m: ArrayMesh = (c as MeshInstance3D).mesh
				for si in m.get_surface_count():
					var vs: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
					for v in vs:
						var w := t * v
						if w.z >= z0 and w.z <= z1 and absf(w.x) < 0.012 and w.y > best:
							best = w.y
			stack.append([c, t])
	_tops[key] = best
	return best


## What a new part looks like when it is drawn in plain shapes (the gilded arms)
const ACC_FAMILY := {"reflex": "red_dot", "holo": "red_dot", "combat_scope": "scope", "heavy_suppressor": "suppressor",
	"compensator": "suppressor", "muzzle_brake": "suppressor", "flash_hider": "suppressor", "angled_grip": "foregrip", "slim_grip": "foregrip", "bipod": "foregrip"}
static var _acc_inst: Node3D = null


## One piece of the accessories pack, copied into a holder of its own; the holder carries "bb" (its extent)
## and "aim_y" (the height of its reticle or lens, if it has one). Null if the pack is missing.
func _acc_piece(piece: String) -> Node3D:
	if _acc_inst == null:
		if not ResourceLoader.exists(ACC_PATH):
			return null
		_acc_inst = (load(ACC_PATH) as PackedScene).instantiate()
	var src := _acc_inst.find_child(piece, true, false)
	if src == null:
		return null
	var sc: float = ACC_SCALE.get(piece, 0.1)
	var h := Node3D.new()
	var bb := AABB()
	var aim := AABB()
	var first := true
	var has_aim := false
	var plain: StandardMaterial3D = null
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var tr: Transform3D = _chain(mi, _acc_inst)
		var fat: float = ACC_FAT.get(piece, 1.0)
		tr = Transform3D(Basis.from_scale(Vector3(fat, 1, 1)) * tr.basis.scaled(Vector3.ONE * sc), tr.origin * sc * Vector3(fat, 1, 1))
		var copy := MeshInstance3D.new()
		copy.mesh = (mi as MeshInstance3D).mesh
		copy.transform = tr
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The grips and rails come with no paint; they are given the dark of the gun
		var m0 = copy.mesh.surface_get_material(0)
		if m0 is BaseMaterial3D and (m0 as BaseMaterial3D).albedo_texture == null:
			if plain == null:
				plain = _mat(Color(0.09, 0.09, 0.095), 0.4, 0.55)
			copy.material_override = plain
		h.add_child(copy)
		var a: AABB = tr * copy.mesh.get_aabb()
		if String(mi.name).contains("_Aim_") or String(mi.name).contains("_Material_"):
			aim = a if not has_aim else aim.merge(a)
			has_aim = true
			# A red-dot sight's own reticle is a broad blot: drawn instead as a small, bright dot
			# (a ring round a dot in the holo sight)
			if RETICLE.has(piece):
				copy.visible = false
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				var across: float = maxf(a.size.x, float(RETICLE[piece][1]) * 1.3)
				qm.size = Vector2(across, across)
				q.mesh = qm
				q.position = a.get_center()
				q.material_override = _reticle_mat(piece, across)
				q.set_meta("reticle", [piece, across])
				q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				h.add_child(q)
		bb = a if first else bb.merge(a)
		first = false
	if first:
		h.free()
		return null
	# Its middle at the holder's origin
	for c in h.get_children():
		(c as Node3D).position -= bb.get_center()
	h.set_meta("bb", AABB(bb.position - bb.get_center(), bb.size))
	h.set_meta("aim_y", aim.get_center().y - bb.get_center().y if has_aim else 0.0)
	return h


## Each red-dot sight's reticle: [dot across, ring across (0 for none)], in metres on the glass.
## (Sized for the eye where it sits when aiming, about a forearm behind the glass: a dot a few pixels across.)
const RETICLE := {"Sight 1": [0.0026, 0.0], "Sight 2": [0.0024, 0.0], "Sight 3": [0.0013, 0.012]}
static var _reticles := {}


static func _reticle_mat(piece: String, across: float, over := false) -> StandardMaterial3D:
	var key := "%s:%.5f:%s" % [piece, across, over]
	if _reticles.has(key):
		return _reticles[key]
	var size := 256
	var px := across / size   # metres to a pixel
	var dot_r: float = RETICLE[piece][0] * 0.5 / px
	var ring_r: float = RETICLE[piece][1] * 0.5 / px
	var line := (0.0003 if ring_r > 0.0 else 0.0007) / px
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length()
			var a := clampf(dot_r + 0.6 - d, 0.0, 1.0)                    # the hard dot
			a = maxf(a, 0.3 * clampf(1.0 - (d - dot_r) / (dot_r * 0.8), 0.0, 1.0))   # a tight glow round it
			if ring_r > 0.0:
				a = maxf(a, clampf(line * 0.5 + 0.6 - absf(d - ring_r), 0.0, 1.0))
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = over   # in one's own hands it is lit on the glass: nothing of the sight's own body covers it
	m.render_priority = 10 if over else 0
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(2.4, 0.12, 0.06)
	_reticles[key] = m
	return m


func _acc_name(g: String, m: String) -> String:
	var v = ACC.get(m, "")
	if v is Dictionary:
		return str(v.get(g, v.get("", "")))
	return str(v)


## How far below the top of each scanned gun its own iron sights sit, found by looking down them.
const IRON_DROP := {"pistol": 0.012, "pistol9": 0.012, "revolver": 0.007, "minigun": -0.1}
## How far each gun sits to the side when aimed, so its sights (not its body) are on the eye's line.
const IRON_SIDE := {}
## Guns whose own rear and front sights do not sit on one line along the barrel: [the rear aperture's middle,
## the front hood's middle, how far the eye sits behind the rear], measured on the built model. Down the sights the
## gun is turned so the two line up, and brought close enough that the front shows through the rear's hole.
const SIGHT_LINE := {
	"rocket": [Vector3(0.006, 0.0876, 0.081), Vector3(0.0, 0.078, -0.144), 0.07],
	# The belt gun's sights: the ring on its feed cover, and the front post's tip
	"lmg": [Vector3(0.0, 0.0737, 0.0594), Vector3(0.0, 0.0795, -0.489), 0.28],
	# The rifle's tangent sight: the notch's shoulders level with the top of the front post's bead
	"sniper": [Vector3(-0.0113, 0.0415, -0.2117), Vector3(-0.0112, 0.0389, -0.9428), 0.45],
	# The SMG's drum aperture and the post in its front hood
	"smg": [Vector3(0.0, 0.1145, 0.085), Vector3(0.0, 0.113, -0.418), 0.06],
	# The Autoshotgun's ghost ring on the back of its receiver, and the tip of its front post
	"autoshotgun": [Vector3(0.0, 0.0805, -0.015), Vector3(0.0, 0.0816, -0.685), 0.08],
	# The Sunglass Carbine's aperture on the back of its receiver, and the tip of the post on its flash hider
	"carbine": [Vector3(0.0, 0.0653, 0.0306), Vector3(0.0, 0.0667, -0.761), 0.55],
	# The hand cannon has no sights: the eye looks along the rib between its barrels, just over the top lever
	"hand_cannon": [Vector3(0.0, 0.054, -0.075), Vector3(0.0, 0.0505, -0.355), 0.52],
}


## Sets a sight from the pack on its rail on top of the gun; gives back the height of the eye, or -1.
func _put_sight(n: Node3D, g: String, m: String, top: float, rear_z: float) -> float:
	if not ACC.has(m):
		return -1.0
	var p := _acc_piece(_acc_name(g, m))
	if p == null:
		return -1.0
	var z := rear_z - (0.12 if m in ["scope", "combat_scope"] else 0.08)
	if SIGHT_SEAT.has(g) and SIGHT_SEAT[g].size() > 2:
		z = float(SIGHT_SEAT[g][2])   # its top is open there: moved onto solid metal
	var bb: AABB = p.get_meta("bb")
	n.add_child(p)
	# Its clamp's jaws close round the gun's rail: the cut in its foot takes the rail, so the foot
	# sits down over it (no riser). A gun with no rail has the foot flat on its top.
	var sink: float = SIGHT_CUT.get(m, 0.008) if g in RAILED else float(SIGHT_SINK.get(g, 0.0))
	if not g in RAILED:
		# With no rail, the gun's metal under the sight's whole foot is read: the foot rests on the
		# highest of it (never down through a rear sight or a hump), and a mount block fills the rest
		# down to the gun, so the sight is held on and not floating.
		var hi := -9.0
		var lo := 9.0
		var k := 0.0
		while k <= 1.0:
			var zz := z + bb.size.z * (k - 0.5) * 0.9
			for xx in [-0.004, 0.0, 0.004]:
				var h := _cut_line(n, g, 1, xx, zz).y
				if h > top - 0.04 and h < top + 0.02:
					hi = maxf(hi, h)
					lo = minf(lo, h)
			k += 0.125
		if SIGHT_SEAT.has(g):
			lo = SIGHT_SEAT[g][0]
			hi = SIGHT_SEAT[g][1]
		if hi > -8.0:
			top = hi
			lo = maxf(lo, hi - 0.03)   # not down past an edge into what is below
			var gap := hi - sink - lo
			if gap > 0.003:
				var block := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(minf(bb.size.x * 0.62, 0.024), gap + 0.004, bb.size.z * 0.8)
				block.mesh = bm
				block.material_override = _mat(Color(0.07, 0.07, 0.075), 0.45, 0.6)
				block.position = Vector3(0, lo - 0.004 + bm.size.y * 0.5, z)
				block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(block)
	p.position = Vector3(0, top - sink + bb.size.y * 0.5, z)
	return p.position.y + float(p.get_meta("aim_y"))


## Guns made with a front grip of their own (the belt gun's wooden one)
const OWN_FRONT_GRIP := ["lmg"]


## Fits a muzzle or a grip from the pack; for a muzzle gives back the new mouth of the gun. Null if not.
func _put_acc(n: Node3D, g: String, m: String, tip: Vector3, fore: Vector3):
	if not ACC.has(m):
		return null
	if g in OWN_FRONT_GRIP and ArmsDB.ATTACHMENTS[m].slot == "grip":
		return fore   # its own front grip stands for it: the part's worth is had, nothing more hung under it
	var p := _acc_piece(_acc_name(g, m))
	if p == null:
		return null
	var bb: AABB = p.get_meta("bb")
	n.add_child(p)
	if ArmsDB.ATTACHMENTS[m].slot == "muzzle":
		p.position = Vector3(0, tip.y, tip.z - bb.size.z * 0.5 + 0.02)
		if BORES.has(g):
			# Two barrels: one on each
			p.position.x = float(BORES[g])
			var p2 := _acc_piece(_acc_name(g, m))
			if p2:
				n.add_child(p2)
				p2.position = p.position * Vector3(-1, 1, 1)
		return tip + Vector3(0, 0, -bb.size.z + 0.02)
	p.position = Vector3(0, fore.y - bb.size.y * 0.5 + 0.004, fore.z)
	return fore


## The Gun Light: "Surefire M952V Weapon Light" (RedRogueXIII, CC-BY 4.0), clamped to the left of the fore-end, where
## the one holding it sees it, its lens forward. In the model the lens looks down -Z and the clamp's foot is under it.
const LIGHT_PATH := "res://assets/models/arms/accessories/gun_light.glb"
const LIGHT_LEN := 0.14   ## tail cap to bezel, metres (the real light is some 14 cm long)
const LIGHT_AXIS := 0.2296   ## from the clamp's foot in to the light's axis, a share of its length (118 of the model's 514)
const LIGHT_HEAD_R := 0.1166   ## the bezel's radius, a share of its length (60 of 514)
const LIGHT_COLOR := Color(1.0, 0.92, 0.78)   ## an old bulb's light: warm, as every kept light is (art bible)
## Where each gun carries it: [height of the light's middle, depth of its lens, and the side it clamps to (x)], in
## the built gun's metres. Else it sits beside the fore-end at the bore's height, its tail clear of the hand that
## holds the fore-end (fore), so the hand does not close over it. The Belt Gun's fore-end is its own grip, so it clamps round the barrel ahead of it.
const LIGHT_AT := {"lmg": [0.0, -0.53, -0.014]}
## How far from the gun's middle its side is where the light clamps on, for when the side cannot be read (no
## renderer, where no one sees it): about a barrel's half-width.
const LIGHT_SIDE := 0.012
static var _light_inst: Node3D = null


## Fits the gun light beside the fore-end. Its lens is a disc named for it ("gun_light_lens"): the weapon light
## shines from there (_torch_tick), and the disc glows while it is lit.
func _put_light(n: Node3D, g: String, fore: Vector3, tip: Vector3) -> void:
	if _light_inst == null:
		if not ResourceLoader.exists(LIGHT_PATH):
			return
		_light_inst = (load(LIGHT_PATH) as PackedScene).instantiate()
	var h := Node3D.new()
	h.name = "gun_light"
	var bb := AABB()
	var first := true
	for mi in _light_inst.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (mi as MeshInstance3D).mesh
		copy.transform = _chain(mi, _light_inst)
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(copy)
		var a: AABB = copy.transform * copy.mesh.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	if first:
		h.free()
		return
	var sc := LIGHT_LEN / maxf(bb.size.z, 0.0001)
	# Turned a quarter about its length so the clamp's foot faces the gun (+X) and the lens still looks ahead
	var turn := Basis(Vector3(0, 0, 1), PI / 2).scaled(Vector3.ONE * sc)
	var rb := AABB()
	first = true
	for c in h.get_children():
		var mc := c as MeshInstance3D
		mc.transform = Transform3D(turn, Vector3.ZERO) * mc.transform
		var a: AABB = mc.transform * mc.mesh.get_aabb()
		rb = a if first else rb.merge(a)
		first = false
	# The lens: a thin disc on the bezel's face. The head is round about the light's axis, which runs LIGHT_AXIS in from
	# the clamp's foot (measured on the model, in its own length's share); its radius is LIGHT_HEAD_R of its length
	var head_r := LIGHT_LEN * LIGHT_HEAD_R
	var lens := MeshInstance3D.new()
	lens.name = "gun_light_lens"
	var cm := CylinderMesh.new()
	cm.top_radius = head_r * 0.8
	cm.bottom_radius = head_r * 0.8
	cm.height = 0.0015
	cm.radial_segments = 20
	cm.rings = 1
	lens.mesh = cm
	lens.rotation.x = PI / 2
	var axis := Vector3(rb.end.x - LIGHT_LEN * LIGHT_AXIS, 0.0, rb.position.z + 0.002)
	lens.position = axis
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.82, 0.72)
	glass.metallic = 0.2
	glass.roughness = 0.1
	glass.emission_enabled = true
	glass.emission = LIGHT_COLOR
	glass.emission_energy_multiplier = 0.0
	lens.material_override = glass
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(lens)
	# Its foot (+X face) on the gun's left side, the light's middle at the height and depth it is carried
	var at: Array = LIGHT_AT.get(g, [tip.y - 0.004, fore.z - 0.07 - LIGHT_LEN])
	var y := float(at[0])
	var lens_z := float(at[1])
	var side := _cut_line(n, g, 0, y, lens_z + LIGHT_LEN * 0.5) if at.size() < 3 else Vector2(float(at[2]), 0.0)
	var left := side.x if side.x < 8.0 else -LIGHT_SIDE
	n.add_child(h)
	h.set_meta("bb", rb)
	h.position = Vector3(left - rb.end.x, y - axis.y, lens_z - rb.position.z)


## The guns that have a photo-scanned body (Poly Haven, CC0), in assets/models/arms/<name>/:
## [model, turn (degrees), muzzle z, butt z, height of its middle, {part: what it is}]. A part is "pump"
## (the bolt or slide, which works), "mag" (taken out on a reload), "glass" (shown only when a scope is
## fitted), "rail" (a mount shown only when a sight is fitted, for it to clamp onto; see SCAN_RAIL), "irons" (an iron
## sight's leaf, folded away under a fitted sight so it does not stand in the glass), "brk" and "shell" (a break action's
## barrels and the rounds in them; see BREAK_HINGE) or "off" (left off). The plain-shape gun is built first for where its sights and parts sit.
## How far a scanned gun is set over to the side after it is centred, for one whose middle is not its bore: the
## Autoshotgun's bolt handle stands out to the right, so centring its extent put its sights and rail off the eye's line.
const SCAN_X := {"autoshotgun": 0.0092, "carbine": 0.0093}
## A break-action gun's hinge pin, in the built gun's metres, and how far its barrels swing down (radians) to load.
const BREAK_HINGE := {"hand_cannon": Vector3(0, 0.007, -0.155)}
const BREAK_OPEN := {"hand_cannon": 0.62}
## Where the barrels' breech ends: what is fitted ahead of it rides on them.
const BREAK_REAR := {"hand_cannon": -0.075}
## Guns with two barrels side by side: how far each bore is out from the middle (a shot flashes from the one fired,
## and a muzzle part is fitted to each).
const BORES := {"hand_cannon": 0.0153}
## Guns whose fitted sight sits on the slide, and so goes back with it.
const SLIDE_SIGHT := ["pistol"]
## A "rail" part that the model has set aside from the gun (in the model's own metres): moved onto the receiver.
const SCAN_RAIL := {"carbine": Vector3(0.1, 0.0, 0.0)}
const SCANNED_GUNS := {
	"sniper": ["bolt_action_rifle_7_62", Vector3(0, 90, 0), -0.975, 0.503, -0.068, {
		"bolt_action_rifle_7_62_bolt_a": "pump", "bolt_action_rifle_7_62_bolt_b": "pump",
		"bolt_action_rifle_7_62_scope": "glass", "bolt_action_rifle_7_62_bullet_54mm": "off"}],
	"pistol": ["g17", Vector3(0, 180, 0), -0.19, 0.022, -0.01, {
		"g17_gen5_g17_gen5_slide_0": "pump", "mag_full_g17_gen5_mag_fde_0": "mag",
		"mag_full_001_g17_gen5_mag_fde_0": "off", "mag_empty_g17_gen5_mag_fde_0": "off"}],
	"pistol9": ["pistol9", Vector3(0, -90, 0), -0.19, 0.04, -0.01, {}],
	"machine_gun": ["hk416", Vector3(0, 90, 0), -0.695, 0.432, -0.05, {}],
	"lmg": ["m60", Vector3(0, 90, 0), -0.82, 0.45, -0.03, {
		"Object_4": "off", "Object_5": "off", "Object_7": "off", "Object_9": "off", "Object_11": "off", "Object_12": "off",
		"Object_13": "off", "Object_15": "off", "Object_16": "off", "Object_17": "off", "Object_18": "off",
		"Object_44": "off", "Object_46": "off", "Object_48": "off", "Object_22": "pump", "Object_28": "pump", "Object_32": "brake"}],
	"flamer": ["flamer", Vector3(0, 180, 0), -0.5, 0.36, 0.03, {}],
	"rocket": ["rpg", Vector3(0, -90, 0), -0.66, 0.52, 0.0, {}],
	"minigun": ["minigun", Vector3(0, 180, 0), -0.68, 0.3, -0.02, {
		"barrels_minigun_0": "spin", "mag_minigun_0": "mag", "bullet_minigun_0": "off", "Object_70": "off", "arms_arms_0": "off"}],
	"shotgun": ["mossberg500", Vector3(0, -90, 0), -0.75, 0.5, -0.02, {}],
	"autoshotgun": ["m4super90", Vector3(0, 0, 0), -0.735, 0.415, -0.03, {"bolt_TTI_Benelli_M4_0": "pump", "12g_12gauge_0": "off"}],
	"revolver": ["colt_saa", Vector3(0, 90, 0), -0.26, 0.09, -0.01, {}],
	# The Sunglass Carbine: a long wooden-stocked rifle. Its operating rod and bolt work; its box magazine comes out;
	# its scope mount goes on only under a fitted sight (its rear aperture then folded away); the loose round beside it is left off.
	# The Dome-steel Hand Cannon: two short barrels side by side, broken open to load: the barrels, their rib,
	# bead and fore-end latch swing down about the hinge ("brk"); the two shells ride in them and are drawn on a reload.
	"hand_cannon": ["sawedoff", Vector3(0, 180, 0), -0.36, 0.14, 0.0, {
		"Cylinder__0": "brk", "Sphere__0": "off", "Cube__0": "brk", "Cube_008__0": "brk", "Cylinder_001__0": "brk",
		"Cube_028__0": "brk", "Cylinder_002__0": "shell", "Cylinder_003__0": "shell"}],
	"carbine": ["m14", Vector3(0, 0, 0), -0.86, 0.45, -0.046, {
		"Object_34": "pump", "Object_87": "pump", "Object_42": "mag", "Object_40": "mag",
		"Object_93": "rail", "Object_94": "rail", "Object_95": "rail", "Object_30": "irons", "Object_26": "irons",
		"Object_77": "off", "Object_78": "off", "Object_79": "off"}],
}


## Guns whose model comes with bones for its moving parts, kept whole and worked by those bones:
## [model, size, height of the trigger, {bone: role}]. Roles: "bolt" (blown back by each shot), "handle" (the
## cocking handle, worked on a reload), "mag", "selector" (with its angle, for the setting it sits at).
## Pieces named in "off" are left out. The model's own origin is at its trigger.
const RIGGED_GUNS := {
	"smg": ["mp5", 1.2, -0.035, {"Bolt_02": "bolt", "Charging Handle_08": "handle", "MP5 Mag_03": "mag",
		"Firing Mode Selector_09": "selector"}, ["9mm Cartridge", "9mm Bullet", "9mm Shell"]],
}


static var _kept := {}   ## model path -> its scene, once a gun or blade of it has been made


## A gun's or blade's model, loaded once and kept for the session. load() alone let it go with the last
## gun made of it, and equip_loadout() frees and remakes every carried gun, so each change of arms read
## every carried gun from disk again (50-380 ms a gun). A model asked for ahead (prefetch) is taken from
## the background load.
static func kept(path: String) -> Resource:
	var r = _kept.get(path)
	if r == null:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			r = ResourceLoader.load_threaded_get(path)
		if r == null:
			r = load(path)
		_kept[path] = r
	return r


## The model file a gun is made from (as _scan_gun picks it), or "" for one drawn of plain parts.
static func model_path(g: String) -> String:
	g = ArmsDB.look(g)
	var key := ""
	if ANIM_GUNS.has(g):
		key = ANIM_GUNS[g][0]
	elif RIGGED_GUNS.has(g):
		key = RIGGED_GUNS[g][0]
	elif SCANNED_GUNS.has(g):
		var p := "res://assets/models/arms/%s/%s.gltf" % [SCANNED_GUNS[g][0], SCANNED_GUNS[g][0]]
		return p if ResourceLoader.exists(p) else (p.get_basename() + ".glb" if ResourceLoader.exists(p.get_basename() + ".glb") else "")
	else:
		return ""
	var path := "res://assets/models/arms/%s/%s.glb" % [key, key]
	return path if ResourceLoader.exists(path) else ""


## Starts loading a gun's model on a background thread, so making it later costs no load. Gives back its
## path, "" when there is nothing to load.
static func prefetch(g: String) -> String:
	var path := model_path(g)
	if path == "" or _kept.has(path):
		return ""
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path)
	return path


## Puts in a rigged gun's whole model (see RIGGED_GUNS). Gives back the height of its top.
func _rig_gun(g: String, n: Node3D) -> float:
	var rg: Array = RIGGED_GUNS[g]
	var path := "res://assets/models/arms/%s/%s.glb" % [rg[0], rg[0]]
	if not ResourceLoader.exists(path):
		return -1.0
	for holder in [n, n.get_meta("pump"), n.get_meta("mag") if n.has_meta("mag") else null]:
		if holder == null:
			continue
		for c in (holder as Node).get_children():
			if c is MeshInstance3D:
				c.free()
	var inst: Node3D = (kept(path) as PackedScene).instantiate()
	for nm in rg[4]:
		var off := inst.find_child(nm, true, false)
		if off:
			off.free()
	inst.scale = Vector3.ONE * float(rg[1])
	inst.position = Vector3(0, float(rg[2]), 0)
	n.add_child(inst)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).extra_cull_margin = 0.5
	var bones := {}
	for b in rg[3]:
		var i := sk.find_bone(b)
		if i >= 0:
			bones[rg[3][b]] = i
	n.set_meta("rig", sk)
	n.set_meta("rig_bones", bones)
	# The selector at the setting it was left at, as the arm is made
	if bones.has("selector"):
		var i: int = bones.selector
		var turn := _selector_turn(g, fire_mode_of(g))
		n.set_meta("rig_selector", turn)
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, turn))
	return float(RIG_TOP.get(g, 0.1))


## Guns that come with their own motions, held by our own arms as the motions' arms hold them:
## [model, size, the point of the gun (in its own centimetres) put at our model's origin, top, {motion: [first
## frame, last frame]}]. The motions run at 30 frames a second.
const ANIM_GUNS := {
	"lmg": ["lmg_anim", 0.97, Vector3(0, 10, 6.3), 0.09, {"fire": [0, 10], "reload": [11, 164], "ready": [331, 377],
		"idle": [378, 425]}],
	# A big-bore revolver (fired as a .454) with its own crane, cylinder, hammer and rounds; no arms of its own, so ours hold it as any pistol.
	# Its point is its trigger, in the model's own space (it is made four times life size, barrel along +Z).
	"revolver": ["python", 0.29, Vector3(0.01, 0.116, -0.462), 0.053, {"proc": true}, ["Reload Bones", "SpeedLoader", "Shell1", "Shell2", "Shell3", "Shell4", "Shell5", "Shell6",
		"SL_Bullet1", "SL_Bullet2", "SL_Bullet3", "SL_Bullet4", "SL_Bullet5", "SL_Bullet6"]],
}


## Puts in a gun that comes with its own motions (see ANIM_GUNS): the gun and its parts move as made; its
## own arms are left unseen, for ours follow them. Gives back the height of its top.
func _anim_gun(g: String, n: Node3D) -> float:
	var ag: Array = ANIM_GUNS[g]
	var path := "res://assets/models/arms/%s/%s.glb" % [ag[0], ag[0]]
	if not ResourceLoader.exists(path):
		return -1.0
	for holder in [n, n.get_meta("pump"), n.get_meta("mag") if n.has_meta("mag") else null]:
		if holder == null:
			continue
		for c in (holder as Node).get_children():
			if c is MeshInstance3D:
				c.free()
	var pivot := Node3D.new()
	pivot.rotation.y = PI   # made pointing along +Z
	pivot.scale = Vector3.ONE * float(ag[1])
	if g == "revolver":   # its bore runs a little down and aside of +Z: turned so the barrel points where we look
		pivot.basis = Basis(Vector3.UP, PI) * Basis(Quaternion(RV_BARREL.normalized(), Vector3.BACK)) * Basis.from_scale(Vector3.ONE * float(ag[1]))
	n.add_child(pivot)
	var inst: Node3D = (kept(path) as PackedScene).instantiate()
	pivot.add_child(inst)
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var an: String = ap.get_animation_list()[0]
	if not (ag[4] as Dictionary).has("proc"):
		ap.play(an)
		ap.pause()
		ap.seek(float(ag[4].idle[0]) / 30.0, true)
	if ag.size() > 5:
		for nm in ag[5]:
			var off := inst.find_child(nm, true, false)
			if off:
				off.free()
	var gun: Node3D = inst.find_child(g.to_upper(), true, false)
	if gun:
		var at: Vector3 = Arms._chain(gun, inst) * (ag[2] as Vector3)
		inst.position = -at
	else:
		inst.position = -(ag[2] as Vector3)
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var has_arms := false
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).begins_with("R_wrist"):
			has_arms = true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))   # its skinned parts are not where the mesh's own bounds say
		if has_arms and m.skin != null and m.mesh.resource_name.contains("arms"):
			m.visible = false   # its own arms: ours take their place
	var bones := {}
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		for key in ["arm", "elbow", "wrist", "thumb1", "thumb2", "thumb3", "thumb", "point1", "point2", "point3", "point",
				"middle1", "middle2", "middle3", "middle", "ring1", "ring2", "ring3", "ring", "pink1", "pink2", "pink3", "pink"]:
			if nm.begins_with("R_" + key + "_") or nm.begins_with("L_" + key + "_"):
				bones[nm.substr(0, 1) + key] = i
	if sk.find_bone("Cylinder_04") >= 0:
		n.set_meta("anim_part", sk.find_bone("Cylinder_04"))
		sk.set_meta("cyl_rest", sk.get_bone_global_rest(sk.find_bone("Cylinder_04")))
		sk.set_meta("barrel", (Arms._chain(sk, inst).basis.inverse() * RV_BARREL).normalized())
		var rounds := []
		var rests := []
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			if nm.begins_with("Bullet") and not nm.contains("end"):
				rounds.append(i)
				rests.append(sk.get_bone_global_rest(i))
		sk.set_meta("rounds", rounds)
		sk.set_meta("rounds_rest", rests)
	n.set_meta("anim", ap)
	n.set_meta("anim_name", an)
	n.set_meta("anim_sk", sk)
	n.set_meta("anim_bones", bones)
	n.set_meta("anim_moves", ag[4])
	return float(ag[3])


## Runs a moving gun's motion for this moment: the reload through its length, a shot's kick just after
## firing, and its idle breathing the rest of the time.
var _anim_frame := -1

func _anim_sync() -> void:
	if _model == null or not _model.has_meta("anim"):
		return
	# Once a frame, whether the arms asked for it or not: a gun's own motion (the belt gun's reload) ran only
	# when our arms were being posed, so with them not drawn it stood still on its first idle frame (0.40)
	if Engine.get_process_frames() == _anim_frame:
		return
	_anim_frame = Engine.get_process_frames()
	var ap: AnimationPlayer = _model.get_meta("anim")
	var mv: Dictionary = _model.get_meta("anim_moves")
	if mv.has("proc"):
		_revolver_sync()
		return
	var fr := 0.0
	if _reloading:
		fr = lerpf(float(mv.reload[0]), float(mv.reload[1]), clampf(_hand_k, 0.0, 1.0))
	elif _quiet < (float(mv.fire[1]) - float(mv.fire[0])) / 30.0 and _quiet < _cool + 0.4:
		fr = float(mv.fire[0]) + _quiet * 30.0
	else:
		var n := float(mv.idle[1]) - float(mv.idle[0])
		fr = float(mv.idle[0]) + (fmod(Time.get_ticks_msec() / 1000.0 * 30.0, n) if n > 0.0 else 0.0)
	ap.seek(fr / 30.0, true)


var _rv_turn := 0.0      ## the cylinder's turn, chamber by chamber
var _rv_shown := 0.0
var _rv_shells := -1


## A revolver worked bone by bone: each shot turns the cylinder a chamber on and drops the hammer; a reload
## swings the cylinder out on its crane, the spent rounds slide out the back and fresh ones in, and it swings
## home.
func _revolver_sync() -> void:
	var sk: Skeleton3D = _model.get_meta("anim_sk")
	var cyl := sk.find_bone("Cylinder_04")
	var crane := sk.find_bone("Extractor_03")
	var hammer := sk.find_bone("Hammer_02")
	if cyl < 0 or crane < 0:
		return
	var now := int((_st.get(gun(), {}) as Dictionary).get("mag", 0))
	if _rv_shells >= 0 and now < _rv_shells and not _reloading:
		_rv_turn += TAU / 6.0
	_rv_shells = now
	_rv_shown = move_toward(_rv_shown, _rv_turn, get_process_delta_time() * 14.0)
	var k := _hand_k if _reloading else 0.0
	var out := smoothstep(0.06, 0.18, k) * (1.0 - smoothstep(0.8, 0.92, k))

	# The crane turns about the barrel's line, out to the left
	var cr_rest: Transform3D = sk.get_bone_rest(crane)
	var par := sk.get_bone_parent(crane)
	var pg: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	var barrel: Vector3 = (pg.inverse() * (sk.get_meta("barrel") as Vector3)).normalized()
	sk.set_bone_pose_rotation(crane, Quaternion(barrel, out * RV_CRANE) * cr_rest.basis.get_rotation_quaternion())
	sk.set_bone_pose_rotation(cyl, sk.get_bone_rest(cyl).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, _rv_shown))
	if hammer >= 0:
		var cock := 1.0 - clampf(_quiet / 0.12, 0.0, 1.0) if not _reloading else 0.0
		sk.set_bone_pose_rotation(hammer, sk.get_bone_rest(hammer).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -0.5 * cock))
	# The rounds ride in the cylinder; on a reload they slide out the back and fresh ones in
	var cg_rest: Transform3D = sk.get_meta("cyl_rest")
	var cg_now: Transform3D = sk.get_bone_global_pose(cyl)
	var delta_t: Transform3D = cg_now * cg_rest.affine_inverse()
	var slide := smoothstep(0.24, 0.36, k) * (1.0 - smoothstep(0.5, 0.68, k))
	var back: Vector3 = (cg_now.basis.y as Vector3).normalized() * 0.6 * slide   # the bone runs back from the cylinder's face
	for i in 6:
		if i >= (sk.get_meta("rounds") as Array).size():
			break
		var b: int = (sk.get_meta("rounds") as Array)[i]
		var rest_g: Transform3D = (sk.get_meta("rounds_rest") as Array)[i]
		var g: Transform3D = delta_t * rest_g
		g.origin += back
		var bp := sk.get_bone_parent(b)
		var pgt: Transform3D = sk.get_bone_global_pose(bp) if bp >= 0 else Transform3D()
		var loc := pgt.affine_inverse() * g
		sk.set_bone_pose_position(b, loc.origin)
		sk.set_bone_pose_rotation(b, loc.basis.get_rotation_quaternion())
		sk.set_bone_pose_scale(b, Vector3.ONE * (0.001 if slide > 0.97 else 1.0))


## The barrel's line in the revolver's own space (along its chambers), and how far the crane swings out.
const RV_BARREL := Vector3(0.0065, -0.028, 0.105)
const RV_CRANE := -1.3


## Our hands as a moving gun's own arms have them this moment: where each palm is and how it lies, how
## each finger bends, and where the shoulder and elbow are.
func _anim_hands() -> Dictionary:
	var sk: Skeleton3D = _model.get_meta("anim_sk")
	var b: Dictionary = _model.get_meta("anim_bones")
	var out := {}
	for sd in ["R", "L"]:
		var g := func(k: String) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(b[sd + k]).origin
		var w: Vector3 = g.call("wrist")
		var mid: Vector3 = g.call("middle1")
		var f := mid - w
		var a: Vector3 = (g.call("point1") as Vector3) - (g.call("pink1") as Vector3)
		var H := FPHands._frame(f, a, sd)
		var Hi := H.inverse()
		var shape := {}
		for fn in ["thumb", "point", "middle", "ring", "pink"]:
			shape[fn] = [Hi * ((g.call(fn + "1") as Vector3) - w), Hi * ((g.call(fn + "2") as Vector3) - w),
				Hi * ((g.call(fn + "3") as Vector3) - w), Hi * ((g.call(fn) as Vector3) - w)]
		var S: Vector3 = g.call("arm")
		var E: Vector3 = g.call("elbow")
		out[sd] = {"at": w.lerp(mid, 0.55) + H.z * 0.022, "f": f, "a": a, "shape_pts": shape, "S": S,
			"pole": E - (S + w) * 0.5}
	return out


## Hands where a scan's own (left off) arms held it: as _anim_hands, from points kept in the gun's space.
func _held_hands() -> Dictionary:
	var held: Dictionary = _model.get_meta("held")
	var mt := _model.global_transform
	var out := {}
	for sd in ["R", "L"]:
		var g := func(k: String) -> Vector3: return mt * (held[sd + k] as Vector3)
		var w: Vector3 = g.call("wrist")
		var mid: Vector3 = g.call("middle1")
		var f := mid - w
		var a: Vector3 = (g.call("point1") as Vector3) - (g.call("pink1") as Vector3)
		var H := FPHands._frame(f, a, sd)
		var Hi := H.inverse()
		var shape := {}
		for fn in ["thumb", "point", "middle", "ring", "pink"]:
			if held.has(sd + fn + "1") and held.has(sd + fn):
				shape[fn] = [Hi * ((g.call(fn + "1") as Vector3) - w), Hi * ((g.call(fn + "2") as Vector3) - w),
					Hi * ((g.call(fn + "3") as Vector3) - w), Hi * ((g.call(fn) as Vector3) - w)]
		var S: Vector3 = g.call("arm")
		var E: Vector3 = g.call("elbow")
		out[sd] = {"at": w.lerp(mid, 0.55) + H.z * 0.022, "f": f, "a": a, "shape_pts": shape, "S": S,
			"pole": E - (S + w) * 0.5}
	return out


## How far each rigged gun's selector turns from where the model has it (safe), to sit at each setting.
## The MP5's lever points at the pictograms: the long row of rounds (full auto), the three (burst), the one.
const RIG_SELECTOR := {"smg": {"auto": 3.85, "burst": 4.65, "semi": 5.45}}
const RIG_SELECTOR_SPEED := 14.0   ## how fast a thumb flicks the lever round, radians a second


## How far a rigged gun's selector is turned to sit at a setting.
static func _selector_turn(g: String, mode: String) -> float:
	var at: Dictionary = RIG_SELECTOR.get(g, {})
	return float(at.get(mode, at.get("auto", 0.0)))
## The top of each rigged gun, where its sights sit.
const RIG_TOP := {"smg": 0.12}


## Works a rigged gun's bones from where its parts are this frame: the bolt from the pump's travel, the
## magazine from the magazine holder's, and the cocking handle from the reload (back, up into its notch,
## and slapped home).
func _rig_sync() -> void:
	if _model == null or not _model.has_meta("rig"):
		return
	var sk: Skeleton3D = _model.get_meta("rig")
	var bones: Dictionary = _model.get_meta("rig_bones")
	var to_sk := sk.global_transform.basis.orthonormalized().inverse() * _model.global_transform.basis.orthonormalized()
	var sc := sk.global_transform.basis.get_scale().x / maxf(_model.global_transform.basis.get_scale().x, 0.0001)
	var move := func(role: String, by: Vector3) -> void:
		if not bones.has(role):
			return
		var i: int = bones[role]
		var par := sk.get_bone_parent(i)
		var pb: Basis = sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
		sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin + pb.inverse() * (to_sk * by) / maxf(sc, 0.0001))
	var mag: Node3D = _model.get_meta("mag") if _model.has_meta("mag") else null
	move.call("mag", mag.position if mag else Vector3.ZERO)
	if bones.has("mag"):
		sk.set_bone_pose_scale(bones.mag, Vector3.ONE if mag == null or mag.visible else Vector3.ONE * 0.001)
	move.call("bolt", Vector3(0, 0, _pump.position.z if _pump else 0.0))
	move.call("handle", Vector3(0, 0, _handle_back * 0.075))
	if bones.has("handle"):
		var i: int = bones.handle
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, _handle_up * RIG_HANDLE_TURN))
	# The selector follows the fire mode, flicked round to it
	if bones.has("selector"):
		var i: int = bones.selector
		var want := _selector_turn(gun(), fire_mode())
		var turn := move_toward(float(_model.get_meta("rig_selector", want)), want, RIG_SELECTOR_SPEED * get_process_delta_time())
		_model.set_meta("rig_selector", turn)
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, turn))


## How far the cocking handle turns up into its notch.
const RIG_HANDLE_TURN := 0.6
var _handle_back := 0.0   ## the cocking handle drawn back, 0..1
var _handle_up := 0.0     ## and turned up into its notch, 0..1


## A part's place within the model it came from, through every node between.
static func _chain(mi: Node, top: Node) -> Transform3D:
	var tr: Transform3D = (mi as Node3D).transform
	var p: Node = mi.get_parent()
	while p and p != top:
		tr = (p as Node3D).transform * tr
		p = p.get_parent()
	return (top as Node3D).transform * tr if top is Node3D else tr


## Swaps the plain shapes of a gun for its scanned body, keeping its working parts working.
## Gives back the height of its top (where a fitted sight sits), or -1 if it has no scanned body.
func _scan_gun(g: String, n: Node3D, fit: Array) -> float:
	if ANIM_GUNS.has(g):
		return _anim_gun(g, n)
	if RIGGED_GUNS.has(g):
		return _rig_gun(g, n)
	if not SCANNED_GUNS.has(g):
		return -1.0
	var sg: Array = SCANNED_GUNS[g]
	var path := "res://assets/models/arms/%s/%s.gltf" % [sg[0], sg[0]]
	if not ResourceLoader.exists(path):
		path = path.get_basename() + ".glb"
	if not ResourceLoader.exists(path):
		return -1.0
	var pump: Node3D = n.get_meta("pump")
	var mag: Node3D = n.get_meta("mag") if n.has_meta("mag") else null
	for holder in [n, pump, mag]:
		if holder == null:
			continue
		for c in holder.get_children():
			if c is MeshInstance3D:
				c.free()
	var inst: Node3D = (kept(path) as PackedScene).instantiate()
	var roles: Dictionary = sg[5]
	var pivot := Node3D.new()
	pivot.rotation_degrees = sg[1]
	pivot.add_child(inst)
	# Its extent as the gun sees it, the glass and what is left off not counted
	var bb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var role: String = roles.get(mi.name, "")
		if role == "off":
			continue
		if role == "glass" or role == "rail":
			continue
		var a: AABB = pivot.transform * _chain(mi, inst) * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	var sc := (float(sg[3]) - float(sg[2])) / maxf(bb.size.z, 0.001)
	var off := Vector3(-bb.get_center().x * sc + float(SCAN_X.get(g, 0.0)), float(sg[4]) - bb.get_center().y * sc, float(sg[2]) - bb.position.z * sc)
	var glass: bool = built_glass(g, fit)
	# A fitted muzzle part takes the place of the gun's own brake or flash hider, screwed on where it was
	var muzzled := has_muzzle(fit)
	# A gun with no rail of its own takes its mount only under a fitted sight
	var sighted := fit.any(func(m): return ArmsDB.ATTACHMENTS.has(m) and ArmsDB.ATTACHMENTS[m].slot == "sight")
	var copy_mat := {}
	# A break action: the barrels' holder, at the hinge pin
	var brk: Node3D = null
	if BREAK_HINGE.has(g):
		brk = Node3D.new()
		brk.position = BREAK_HINGE[g]
		n.add_child(brk)
		n.set_meta("brk", brk)
		n.set_meta("brk_shells", [])
	# The glass is lifted to where the eye looks through it
	var gbb := AABB()
	var gfirst := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if roles.get(mi.name, "") == "glass":
			var a: AABB = pivot.transform * _chain(mi, inst) * (mi as MeshInstance3D).get_aabb()
			gbb = a if gfirst else gbb.merge(a)
			gfirst = false
	if not gfirst:
		n.set_meta("glass_y", gbb.get_center().y * sc + off.y)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var role: String = roles.get(mi.name, "")
		if role == "off" or (role == "glass" and not glass) or (role == "brake" and muzzled) or (role == "rail" and not sighted) or (role == "irons" and sighted):
			continue
		var tr: Transform3D = pivot.transform * _chain(mi, inst)
		if role == "rail":
			tr = Transform3D(Basis(), pivot.transform.basis * (SCAN_RAIL.get(g, Vector3.ZERO) as Vector3)) * tr
		tr = Transform3D(tr.basis.scaled(Vector3.ONE * sc), tr.origin * sc + off)
		if (mi as MeshInstance3D).material_override:
			copy_mat[mi] = (mi as MeshInstance3D).material_override
		var holder: Node3D = n
		if role == "pump" or role == "spin":
			holder = pump
		elif role == "mag" and mag != null:
			holder = mag
		elif (role == "brk" or role == "shell") and brk != null:
			holder = brk
			tr = brk.transform.affine_inverse() * tr
		var copy := MeshInstance3D.new()
		copy.mesh = (mi as MeshInstance3D).mesh
		copy.material_override = copy_mat.get(mi)
		copy.transform = tr
		if role == "shell":
			copy.material_override = _shell_head_mat(copy.mesh)
		if role == "shell" and brk != null:
			copy.set_meta("rest", tr)
			(n.get_meta("brk_shells") as Array).append(copy)
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.set_meta("src", String(mi.name))
		holder.add_child(copy)
	var cyl: Node3D = null
	if CARVE.has(g) and CARVE[g].any(func(c): return c[0] == "cyl"):
		cyl = Node3D.new()
		n.add_child(cyl)
	var brake: Node3D = null
	if muzzled:
		brake = Node3D.new()
		brake.visible = false
		n.add_child(brake)
	_carve_parts(g, n, {"pump": pump, "mag": mag, "cyl": cyl, "brake": brake, "brk": brk})
	if cyl:
		# The cylinder turns about its own middle
		var cb := AABB()
		var cf := true
		for c in cyl.get_children():
			var a: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).mesh.get_aabb()
			cb = a if cf else cb.merge(a)
			cf = false
		var axis := Vector3(cb.get_center().x, cb.get_center().y, 0.0)
		cyl.position = axis
		for c in cyl.get_children():
			(c as Node3D).position -= axis
		n.set_meta("cyl", cyl)
	# What spins (a minigun's barrels) turns about its own middle: the pump is moved there
	var spun: Array = pump.get_children().filter(func(c): return c is MeshInstance3D)
	var spin_bb := AABB()
	var sfirst := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if roles.get(mi.name, "") == "spin":
			var a: AABB = pivot.transform * _chain(mi, inst) * (mi as MeshInstance3D).get_aabb()
			spin_bb = a if sfirst else spin_bb.merge(a)
			sfirst = false
	if not sfirst:
		var axis := Vector3(spin_bb.get_center().x * sc + off.x, spin_bb.get_center().y * sc + off.y, 0.0)
		pump.position = axis
		for c in spun:
			(c as Node3D).position -= axis
	# A scan made with arms holding it (its arms left off): where those hands are, so ours hold it the same
	var sks := inst.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		var sk: Skeleton3D = sks[0]
		var held := {}
		var to_n: Transform3D = pivot.transform * _chain(sk, inst)
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i)
			if nm.substr(1, 1) == "_" and nm.substr(0, 1) in ["R", "L"]:
				var key := nm.substr(2).get_slice("_", 0)
				held[nm.substr(0, 1) + key] = (to_n * sk.get_bone_global_pose(i).origin) * sc + off
		if held.has("Rwrist") and held.has("Lwrist"):
			n.set_meta("held", held)
	inst.free()
	if "ext_mag" in fit and mag != null:
		_ext_mag(g, n, mag)
	return bb.end.y * sc + off.y


## The scanned guns whose own magazine is drawn out for a longer one: [how much longer, its slope (down)].
const EXT_MAG := {"pistol": [1.2, Vector3(0, -1, 0.3)], "pistol9": [1.22, Vector3(0, -1, 0.3)], "carbine": [1.3, Vector3(0, -1, -0.1)]}


## A longer magazine on a scanned gun: its own magazine drawn out downward from where it seats, so it shows
## longer below the gun, in its own paint, and still drops out whole on a reload.
func _ext_mag(g: String, n: Node3D, mag: Node3D) -> void:
	var mb := AABB()
	var first := true
	for c in mag.get_children():
		if c is MeshInstance3D:
			var a: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).mesh.get_aabb()
			mb = a if first else mb.merge(a)
			first = false
	if first:
		return
	if not EXT_MAG.has(g):
		return
	var k: float = EXT_MAG[g][0]
	var u: Vector3 = (EXT_MAG[g][1] as Vector3).normalized()
	var top := Vector3(0, mb.end.y, mb.get_center().z)
	# Drawn out along the magazine's own slope (a pistol's leans back with its grip)
	var b := Basis()
	b.x = Vector3(1, 0, 0) + u * u.x * (k - 1.0)
	b.y = Vector3(0, 1, 0) + u * u.y * (k - 1.0)
	b.z = Vector3(0, 0, 1) + u * u.z * (k - 1.0)
	var stretch := Transform3D(b, Vector3.ZERO)
	for c in mag.get_children():
		if c is Node3D:
			(c as Node3D).transform = Transform3D(Basis(), top) * stretch * Transform3D(Basis(), -top) * (c as Node3D).transform


## Parts cut out of a scan that came as one piece, so they can move: [role, min corner, max corner, from
## which piece ("" any)], in the built gun's own metres (z toward the butt, y up). A triangle goes with the
## part when its middle is in a box. A pump's forend is cut around its tube, so the tube stays whole.
const CARVE := {
	"shotgun": [["pump", Vector3(0.017, 0.0, -0.49), Vector3(0.045, 0.068, -0.24), ""],
		["pump", Vector3(-0.045, 0.0, -0.49), Vector3(-0.017, 0.068, -0.24), ""],
		["pump", Vector3(-0.017, 0.052, -0.49), Vector3(0.017, 0.066, -0.24), ""],
		["pump", Vector3(-0.017, -0.005, -0.49), Vector3(0.017, 0.018, -0.24), ""]],
	"machine_gun": [["mag", Vector3(-0.05, -0.22, -0.125), Vector3(0.05, -0.042, 0.005), ""],
		["brake", Vector3(-0.016, 0.038, -0.71), Vector3(0.016, 0.074, -0.646), ""]],
	"pistol9": [["pump", Vector3(-0.05, 0.032, -0.21), Vector3(0.05, 0.08, 0.04), "Cube_005_9m2_0"],
		["mag", Vector3(-0.05, -0.1, -0.05), Vector3(0.05, 0.031, 0.06), "Cube_005_9m2_0"]],
	"rocket": [["pump", Vector3(-0.08, -0.03, -0.72), Vector3(0.08, 0.1, -0.175), ""]],
	# The rifle's box magazine under the action, and the flamethrower's fuel bottle
	"sniper": [["mag", Vector3(-0.04, -0.1, -0.065), Vector3(0.04, -0.046, 0.03), ""]],
	"flamer": [["mag", Vector3(-0.16, 0.02, 0.17), Vector3(0.16, 0.45, 0.5), ""]],
	# The carbine's flash hider ahead of its barrel (the front sight on it stays)
	"carbine": [["brake", Vector3(-0.03, -0.03, -0.9), Vector3(0.03, 0.06, -0.767), "Object_67"]],
	# The hand cannon's fore-end, under its barrels ahead of the hinge: it swings down with them
	"hand_cannon": [["brk", Vector3(-0.05, -0.08, -0.4), Vector3(0.05, 0.08, -0.158), "Cube_001__0"]],
}
static var _carved := {}


## Cuts a scan's moving parts out of its one piece and hands them to the pump or the magazine.
func _carve_parts(g: String, n: Node3D, holders: Dictionary) -> void:
	if not CARVE.has(g):
		return
	var by_role := {}
	for c in CARVE[g]:
		if not by_role.has(c[0]):
			by_role[c[0]] = []
		by_role[c[0]].append(c)
	for role in by_role:
		var holder: Node3D = holders.get(role)
		if holder == null:
			continue
		for c in n.get_children():
			if not (c is MeshInstance3D) or not c.has_meta("src"):
				continue
			var mi := c as MeshInstance3D
			var boxes: Array = by_role[role].filter(func(b): return b[3] == "" or b[3] == mi.get_meta("src"))
			if boxes.is_empty():
				continue
			var key := "%s:%s:%d" % [g, role, mi.mesh.get_instance_id()]
			if not _carved.has(key):
				_carved[key] = _split_mesh(mi.mesh, mi.transform, boxes)
			var pair: Array = _carved[key]
			if pair[0] == null:
				continue
			mi.mesh = pair[1]
			var part := MeshInstance3D.new()
			part.mesh = pair[0]
			part.transform = holder.transform.affine_inverse() * mi.transform
			part.material_override = mi.material_override
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(part)
		if role == "mag" and g in MAG_FILL:
			_mag_fill(holder)


## Scans whose magazine is only its two side walls (the grip hid the rest): filled in, so it is not hollow when it drops.
const MAG_FILL := ["pistol9"]

## A dark body between a carved magazine's side walls, leaning with them.
func _mag_fill(holder: Node3D) -> void:
	var pts := PackedVector3Array()
	for c in holder.get_children():
		if not (c is MeshInstance3D):
			continue
		var mi := c as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			for i in idx:
				pts.append(mi.transform * vs[i])
	if pts.size() < 6:
		return
	var wide := 0.0
	for v in pts:
		wide = maxf(wide, absf(v.x))
	# The walls are what stands furthest out to each side
	var wall := PackedVector3Array()
	for v in pts:
		if absf(v.x) > wide * 0.8:
			wall.append(v)
	# Their lean: z against y, fitted
	var my := 0.0
	var mz := 0.0
	for v in wall:
		my += v.y
		mz += v.z
	my /= wall.size()
	mz /= wall.size()
	var syy := 0.0
	var syz := 0.0
	for v in wall:
		syy += (v.y - my) * (v.y - my)
		syz += (v.y - my) * (v.z - mz)
	var lean := syz / maxf(syy, 0.000001)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var zs: Array = []
	for v in wall:
		var u := Vector3(absf(v.x), v.y, v.z - lean * v.y)
		lo = lo.min(u)
		hi = hi.max(u)
		zs.append(u.z)
	# The walls curve: the body keeps to their middle, so no corner shows through the grip
	zs.sort()
	lo.z = zs[int(zs.size() * 0.2)]
	hi.z = zs[int(zs.size() * 0.8)]
	var x := lo.x - 0.0004   # just inside the walls
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corner := func(sx: float, y: float, z: float) -> Vector3: return Vector3(sx * x, y, z + lean * y)
	var c8: Array = []
	for sx in [-1.0, 1.0]:
		for y in [lo.y, hi.y]:
			for z in [lo.z, hi.z]:
				c8.append(corner.call(sx, y, z))
	# (index = sx*4 + y*2 + z)
	for q in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			for i in t:
				st.add_vertex(c8[i])
	st.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	var m := _mat(Color(0.035, 0.035, 0.04), 0.2, 0.55)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.material_override = m
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(body)


## A mesh split in two by boxes (seen through tr): [what is inside or null, what is left].
static func _split_mesh(mesh: Mesh, tr: Transform3D, boxes: Array) -> Array:
	var inside := ArrayMesh.new()
	var outside := ArrayMesh.new()
	var any := false
	for si in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(vs.size())
			for i in vs.size():
				idx[i] = i
		var a_in := PackedInt32Array()
		var a_out := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var mid: Vector3 = tr * ((vs[idx[t]] + vs[idx[t + 1]] + vs[idx[t + 2]]) / 3.0)
			var hit := false
			for b in boxes:
				var lo: Vector3 = b[1]
				var hi: Vector3 = b[2]
				if mid.x >= lo.x and mid.x <= hi.x and mid.y >= lo.y and mid.y <= hi.y and mid.z >= lo.z and mid.z <= hi.z:
					hit = true
					break
			if hit:
				a_in.append_array([idx[t], idx[t + 1], idx[t + 2]])
			else:
				a_out.append_array([idx[t], idx[t + 1], idx[t + 2]])
		var mat := mesh.surface_get_material(si)
		for pr in [[inside, a_in], [outside, a_out]]:
			if (pr[1] as PackedInt32Array).is_empty():
				continue
			var a2 := arr.duplicate()
			a2[Mesh.ARRAY_INDEX] = pr[1]
			for ci in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				a2[ci] = null   # what a gun scan does not use, and what will not go back in without its format
			(pr[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			(pr[0] as ArrayMesh).surface_set_material((pr[0] as ArrayMesh).get_surface_count() - 1, mat)
		if not a_in.is_empty():
			any = true
	return [inside if any else null, outside]


## Where the stock ends and where the side of the action is, per gun, for the waste's own parts.
## The middle of each gun's butt plate, and how tall it is (measured off the scanned bodies).
const BUTT := {"carbine": Vector3(0, -0.088, 0.448), "shotgun": Vector3(0, -0.054, 0.5), "autoshotgun": Vector3(0, -0.05, 0.415), "machine_gun": Vector3(0, -0.003, 0.432), "lmg": Vector3(0, -0.029, 0.45), "sniper": Vector3(0, -0.109, 0.503)}
const BUTT_H := {"carbine": 0.148, "shotgun": 0.16, "autoshotgun": 0.15, "machine_gun": 0.16, "lmg": 0.17, "sniper": 0.13}
## The middle of each scanned gun's mouth, read off side views of it.
const SCAN_TIP := {"carbine": Vector3(0, 0.0265, -0.86), "shotgun": Vector3(0, 0.0725, -0.743), "autoshotgun": Vector3(0, 0.03, -0.735), "smg": Vector3(0, 0.042, -0.43), "machine_gun": Vector3(0, 0.056, -0.695), "lmg": Vector3(0, 0.0, -0.82),
	"sniper": Vector3(0, 0.0145, -0.975), "rocket": Vector3(0, 0.026, -0.66), "minigun": Vector3(0, -0.1, -0.68),
	"flamer": Vector3(0.009, -0.0125, -0.483), "pistol": Vector3(0, 0.04, -0.18), "pistol9": Vector3(0, 0.047, -0.19),
	"revolver": Vector3(0, 0.04, -0.163)}
## Where a receiver's side plates go (x is found from the gun's own side).
const SIDE := {"carbine": Vector3(0.025, 0.044, -0.088), "hand_cannon": Vector3(0.025, 0.02, -0.058), "shotgun": Vector3(0.027, 0.055, -0.02), "autoshotgun": Vector3(0.027, 0.05, -0.02), "smg": Vector3(0.022, 0.08, -0.05), "machine_gun": Vector3(0.026, 0.05, 0.03), "lmg": Vector3(0.03, 0.02, 0.0), "sniper": Vector3(0.024, 0.006, 0.02),
	"rocket": Vector3(0.045, 0.026, -0.05), "minigun": Vector3(0.066, -0.09, 0.12), "pistol": Vector3(0.014, 0.036, -0.07), "pistol9": Vector3(0.016, 0.05, -0.08),
	"revolver": Vector3(0.02, 0.045, -0.035)}


## Barrels, stocks and receivers, each shown on the gun; a graded part carries a band of its grade's colour.
func _frame_parts(g: String, fit: Array, n: Node3D, tip: Vector3, far_of := {}) -> void:
	var dark := _mat(Color(0.07, 0.07, 0.075), 0.5, 0.5)
	var metal := _metal()
	var a: Dictionary = Game.arms_now()
	for m in fit:
		if not ArmsDB.ATTACHMENTS.has(m) or not ArmsDB.ATTACHMENTS[m].slot in ["barrel", "stock", "receiver"]:
			continue
		var at := Vector3.ZERO
		var part_from := n.get_child_count()
		match m:
			"long_barrel":
				_tube(0.011, 0.16, tip + Vector3(0, 0, -0.08), metal, n)
				_tube(0.014, 0.02, tip + Vector3(0, 0, -0.16), dark, n)
				tip += Vector3(0, 0, -0.16)
				at = tip + Vector3(0, 0, 0.05)
			"sawn_barrel":
				for bx in ([-float(BORES[g]), float(BORES[g])] if BORES.has(g) else [0.0]):
					_tube(0.019 if not BORES.has(g) else 0.0165, 0.035, tip + Vector3(bx, 0, -0.01), dark, n)
				for i in 3:
					_box(Vector3(0.042 if not BORES.has(g) else 0.066, 0.004, 0.006), tip + Vector3(0, 0.006 if not BORES.has(g) else 0.02, -0.002 - i * 0.01), metal, n)
				tip += Vector3(0, 0, -0.03)
				at = tip + Vector3(0, 0, 0.02)
			"heavy_barrel":
				if ArmsDB.GUNS[g].slot == "secondary":
					# A side arm's heavy barrel: a thick stub out past the slide
					_tube(0.0125, 0.05, tip + Vector3(0, 0, -0.022), dark, n)
					for i in 2:
						_tube(0.0135, 0.005, tip + Vector3(0, 0, -0.012 - i * 0.022), metal, n)
					tip += Vector3(0, 0, -0.045)
					at = tip + Vector3(0, 0.012, 0.03)
				else:
					var r := 0.06 if g == "minigun" else 0.021
					_tube(r, 0.22, tip + Vector3(0, 0, 0.12), dark, n)
					for i in 4:
						_tube(r + 0.002, 0.008, tip + Vector3(0, 0, 0.05 + i * 0.045), metal, n)
					at = tip + Vector3(0, r, 0.22)
			"padded_stock", "light_stock", "heavy_stock":
				var b: Vector3 = BUTT.get(g, Vector3(0, -0.04, 0.45))
				var bh: float = BUTT_H.get(g, 0.12)
				# The butt as the gun's own body has it: its last metal or wood going back, and how tall it is
				# just before that, so a pad or heel covers the butt plate and no more
				var zb := b.z + 0.06
				while zb > b.z - 0.12:
					var hit := _cut_line(n, g, 1, 0.0, zb)
					if hit.x < 8.0:
						var ub := _cut_line(n, g, 1, 0.0, zb - 0.01)
						if ub.x < 8.0 and ub.y - ub.x > 0.03:
							b = Vector3(0, (ub.x + ub.y) * 0.5, zb)
							bh = ub.y - ub.x
						break
					zb -= 0.004
				# The stock a hand's width before the butt: its top, its bottom and its sides
				var sz := b.z - 0.05
				var ud := _cut_line(n, g, 1, 0.0, sz)
				if ud.x > 8.0:
					ud = Vector2(b.y - bh * 0.4, b.y + bh * 0.4)
				var sd := _cut_line(n, g, 0, (ud.x + ud.y) * 0.5, sz)
				var half := sd.y if sd.y > -8.0 else 0.022
				match m:
					"padded_stock":
						# A pad over the butt plate, pressed onto it
						_box(Vector3(half * 2.0 + 0.006, bh * 0.92, 0.026), b + Vector3(0, 0, 0.01), _mat(Color(0.32, 0.16, 0.1), 0.0, 0.9), n)
					"light_stock":
						# Bent rod along both sides of the stock, round a thin plate on the butt
						for sx in [-1, 1]:
							for ry in [0.25, 0.75]:
								_box(Vector3(0.006, 0.006, 0.09), Vector3(sx * (half + 0.003), lerpf(ud.x, ud.y, ry), b.z - 0.04), metal, n)
						_box(Vector3(half * 2.0 + 0.012, bh * 0.85, 0.008), b + Vector3(0, 0, 0.003), metal, n)
					"heavy_stock":
						# Solid wood: cheeks on both sides of the stock and a thick wooden heel
						var wood := _mat(Color(0.22, 0.12, 0.07), 0.0, 0.6)
						for sx in [-1, 1]:
							_box(Vector3(0.006, (ud.y - ud.x) * 0.7, 0.09), Vector3(sx * (half + 0.003), (ud.x + ud.y) * 0.5, b.z - 0.04), wood, n)
						_box(Vector3(half * 2.0 + 0.012, bh * 0.95, 0.03), b + Vector3(0, 0, 0.012), wood, n)
				at = Vector3(half + 0.002, (ud.x + ud.y) * 0.5, sz)
			"rapid_receiver", "heavy_receiver", "smooth_receiver":
				var sd: Vector3 = SIDE.get(g, Vector3(0.026, 0, 0.03))
				var c: Color = {"rapid_receiver": Color(0.12, 0.16, 0.28), "heavy_receiver": Color(0.7, 0.55, 0.3), "smooth_receiver": Color(0.8, 0.8, 0.82)}[m]
				var size := Vector3(0.003, 0.014, 0.045) if ArmsDB.GUNS[g].slot == "secondary" else Vector3(0.003, 0.026, 0.09)
				# Laid flat on the receiver's own side
				for sx in [-1, 1]:
					var w := _cut_line(n, g, 0, sd.y, sd.z)
					var x := (w.y if sx > 0 else -w.x) if w.y > -8.0 else sd.x
					_box(size, Vector3(sx * (x + 0.0015), sd.y, sd.z), _mat(c, 0.85, 0.3), n)
				at = sd + Vector3(0.003, size.y * 0.5 + 0.003, 0)
		if far_of.has(m):
			_far_dress(n, part_from, far_of[m])
		var gr := WArms.grade_of(a, g, far_of.get(m, m)) if Game.wasteland else {}
		var r := int(gr.get("r", 0))
		if r > 0:
			var glow := _mat(WArms.GRADES[r].color)
			glow.emission_enabled = true
			glow.emission = WArms.GRADES[r].color
			glow.emission_energy_multiplier = 0.6 + r * 0.3
			_box(Vector3(0.012, 0.006, 0.03), at, glow, n)
	n.set_meta("tip_after", tip)


## A far part on the gun: what was just drawn for the waste's part it grows from (the children of n from index
## "from" on), washed in the colour of its own stuff (bone, sunglass, horn, lens glass, dome steel) and grown a little.
func _far_dress(n: Node3D, from: int, far_id: String) -> void:
	var at: Dictionary = ArmsDB.ATTACHMENTS.get(far_id, {})
	var tint: Color = at.get("tint", Color(0, 0, 0, 0))
	var grow: Vector3 = at.get("grow", Vector3.ONE)
	var ov: StandardMaterial3D = null
	if tint.a > 0.0:
		ov = StandardMaterial3D.new()
		ov.albedo_color = tint
		ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ov.roughness = 0.45
		ov.metallic = 0.3
	for i in range(from, n.get_child_count()):
		var c := n.get_child(i)
		if not c is Node3D:
			continue
		(c as Node3D).scale *= grow
		if ov == null:
			continue
		var meshes: Array = c.find_children("*", "MeshInstance3D", true, false)
		if c is MeshInstance3D:
			meshes.append(c)
		for mi in meshes:
			if not (mi as Node).has_meta("reticle"):
				(mi as MeshInstance3D).material_overlay = ov
		c.set_meta("far_part", far_id)


## The melee arms as photo-scanned models (Poly Haven, CC0), in assets/models/arms/<name>/:
## [model, turn (degrees), where the grip ends, whole length, parts to leave off, haft off the middle
## (an axe's head hangs to one side, so its haft is not the middle of it)]. Handle at the
## hand (the origin), the head up along +Y, the edge to -Z, as the plain-shape arms are built.
## Thrown things whose model lies on its side: turned upright first
const THROWN_TURN := {"flare": Vector3(90, 0, 0), "molotov": Vector3.ZERO}
const SCANNED_MELEE := {
	"hatchet": ["hatchet", Vector3(0, 180, 0), -0.09, 0.44, [], -0.04],
	"machete": ["machete", Vector3(0, 180, 0), -0.08, 0.64, [], 0.0],
	"sledge": ["sledgehammer_01", Vector3(0, 90, 0), -0.1, 0.66, [], 0.0],
	"knife": ["ornate_medieval_dagger", Vector3(0, 90, 0), -0.06, 0.3, ["ornate_medieval_dagger_scabbard"], 0.0],
	"sword": ["wooden_handle_saber", Vector3(0, 180, 0), -0.1, 0.92, [], 0.0],
	"battle_axe": ["wooden_axe", Vector3(0, 180, 0), -0.14, 0.8, [], -0.1],
	"glaive": ["glaive", Vector3(0, 180, 0), -0.75, 2.0, ["Circle_003"], 0.0],
}


## A scanned model fitted to the hand: turned, then grown or shrunk to the length, its grip end at grip_y.
static func scanned(key: String, turn: Vector3, grip_y: float, length: float, leave := [], haft_z := 0.0) -> Node3D:
	var path := "res://assets/models/arms/%s/%s.gltf" % [key, key]
	if not ResourceLoader.exists(path):
		path = path.get_basename() + ".glb"
	if not ResourceLoader.exists(path):
		return null
	var inst: Node3D = (kept(path) as PackedScene).instantiate()
	for nm in leave:
		var off := inst.find_child(nm, true, false)
		if off:
			off.free()
	var pivot := Node3D.new()
	pivot.rotation_degrees = turn
	pivot.add_child(inst)
	# Its extent, as the pivot sees it
	var bb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var tr: Transform3D = (mi as Node3D).transform
		var p: Node = mi.get_parent()
		while p and p != pivot:
			tr = (p as Node3D).transform * tr
			p = p.get_parent()
		var a: AABB = pivot.transform * (tr * (mi as MeshInstance3D).get_aabb())
		bb = a if first else bb.merge(a)
		first = false
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := Node3D.new()
	n.add_child(pivot)
	var sc := length / maxf(bb.size.y, 0.001)
	pivot.scale = Vector3.ONE * sc
	pivot.rotation_degrees = turn
	var c := bb.get_center()
	pivot.position = Vector3(-c.x * sc, grip_y - bb.position.y * sc, -c.z * sc + haft_z)
	return n


func _build_melee(id: String) -> Node3D:
	var far_tint: Color = FAR_TINT.get(id, Color(0, 0, 0, 0))
	id = ArmsDB.look(id)
	if SCANNED_MELEE.has(id):
		var sm: Array = SCANNED_MELEE[id]
		var sn := scanned(sm[0], sm[1], sm[2], sm[3], sm[4], sm[5])
		if sn:
			if far_tint.a > 0.0:
				gild(sn, far_tint)
			return sn
	var n := Node3D.new()
	var wood := _mat(Color(0.3, 0.19, 0.11))
	var steel := _mat(Color(0.45, 0.45, 0.47), 0.85, 0.35)
	match id:
		"hatchet":
			_box(Vector3(0.03, 0.42, 0.035), Vector3(0, 0.12, 0), wood, n)
			_box(Vector3(0.012, 0.09, 0.14), Vector3(0, 0.3, -0.05), steel, n)
		"machete":
			_box(Vector3(0.03, 0.12, 0.035), Vector3(0, 0.0, 0), wood, n)
			_box(Vector3(0.006, 0.5, 0.05), Vector3(0, 0.3, -0.01), steel, n)
		"sledge":
			_box(Vector3(0.035, 0.6, 0.035), Vector3(0, 0.2, 0), wood, n)
			_box(Vector3(0.09, 0.09, 0.2), Vector3(0, 0.5, 0), steel, n)
		"knife":
			_box(Vector3(0.026, 0.1, 0.03), Vector3(0, 0.0, 0), wood, n)
			_box(Vector3(0.04, 0.012, 0.05), Vector3(0, 0.055, 0), steel, n)
			_box(Vector3(0.005, 0.18, 0.03), Vector3(0, 0.15, -0.004), steel, n)
		"sword":
			_box(Vector3(0.028, 0.14, 0.032), Vector3(0, 0.0, 0), _mat(Color(0.22, 0.15, 0.1)), n)
			_box(Vector3(0.034, 0.03, 0.034), Vector3(0, -0.08, 0), steel, n)
			_box(Vector3(0.03, 0.02, 0.17), Vector3(0, 0.08, 0), steel, n)
			_box(Vector3(0.007, 0.72, 0.042), Vector3(0, 0.45, 0), steel, n)
		"glaive":
			var glass := _mat(Color(0.06, 0.05, 0.08), 0.6, 0.15)
			_box(Vector3(0.032, 0.95, 0.032), Vector3(0, 0.3, 0), wood, n)
			_box(Vector3(0.04, 0.03, 0.04), Vector3(0, 0.78, 0), steel, n)
			_box(Vector3(0.012, 0.32, 0.07), Vector3(0, 0.95, -0.015), glass, n)
		"battle_axe":
			_box(Vector3(0.035, 0.78, 0.035), Vector3(0, 0.25, 0), wood, n)
			_box(Vector3(0.014, 0.2, 0.2), Vector3(0, 0.55, -0.1), steel, n)
			_box(Vector3(0.014, 0.12, 0.06), Vector3(0, 0.55, 0.05), steel, n)
	return n


# ================================================================== things that fly

## The booster's gas thrown out behind the launcher: a grey cloud and the dust it lifts.
static func back_blast(lvl: Node, at: Vector3, fwd: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 26
	p.lifetime = 1.6
	p.direction = -fwd
	p.spread = 16.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 15.0
	p.damping_min = 9.0
	p.damping_max = 14.0
	p.gravity = Vector3(0, 0.5, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.8
	var pm := SphereMesh.new()
	pm.radius = 0.25
	pm.height = 0.5
	pm.radial_segments = 10
	pm.rings = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.62, 0.64, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.material = m
	p.mesh = pm
	p.position = at - fwd * 0.9
	lvl.add_child(p)
	p.emitting = true
	lvl.get_tree().create_timer(2.0, false).timeout.connect(p.queue_free)


## A rocket, as an RPG-7's flies (BlastSim, docs/gunshot_acoustics.md): the booster throws it out at 117 m/s, its
## motor lights 11 m on and takes it to some 294 m/s in half a second, then it coasts, slowing, and falls as anything
## does. It bursts on what it meets, or by itself after four and a half seconds, some 900 m out. The sights are set
## for ZERO metres: nearer it lands a hand's breadth high, further low.
## Only the shooter's rocket does harm; the copies the fellowship sees are only shown.
class Rocket extends Node3D:
	const ZERO := 100.0
	const FALL := 9.81
	const DUD_HARM := 60.0   ## 2.2 kg at 120 m/s or so, on a body, unburst
	const STEPS := 4         ## flight is reckoned this finely within a step
	static var _ups := {}    ## how far up the sights throw each kind (the slope that brings it back to the line at ZERO)
	var vel := Vector3.ZERO
	var dmg := 0.0
	var radius := 5.0
	var kind := "rocket"     ## its burst (BURSTS): rocket (PG-7VL), og (OG-7V) or tbg (TBG-7V)
	var arm_at := 0.0        ## metres of flight before its fuze is armed: short of that it strikes as a dud
	var fly: Dictionary = ArmsDB.ROCKETS.rockets.fly   ## how it flies (ArmsDB.ROCKETS)
	var owner_player: Node = null
	var shown_only := false
	var flown := 0.0
	var _t := 0.0
	var _lit := -1.0         ## when the motor lit
	var _light: OmniLight3D
	var _trail: CPUParticles3D

	## Its speed and the way it goes as it leaves a tube pointed along fwd. f: how it flies (the PG-7VL's if none).
	## The sights are set for each rocket's own ZERO, as the PGO-7's marks are for each round.
	static func fired(fwd: Vector3, f: Dictionary = {}) -> Vector3:
		if f.is_empty():
			f = ArmsDB.ROCKETS.rockets.fly
		var out := float(f.out)
		var key := "%s" % [f]
		if not _ups.has(key):
			# Flown once level, to see how far it falls by ZERO
			var v := Vector2(out, 0.0)
			var p := Vector2.ZERO
			var lit := -1.0
			var t := 0.0
			while p.x < ZERO and t < 10.0:
				if lit < 0.0 and float(f.burn) > 0.0 and p.x >= float(f.light):
					lit = t
				v += (v.normalized() * pull(v.length(), lit >= 0.0 and t - lit < float(f.burn), f) + Vector2(0, -FALL)) * 0.002
				p += v * 0.002
				t += 0.002
			_ups[key] = -p.y / ZERO
		var side := fwd.cross(Vector3.UP)
		if side.length() < 0.05:
			return fwd * out
		return fwd.rotated(side.normalized(), atan(float(_ups[key]))) * out

	## The push along its way at a speed: the motor's while it burns, less the air's.
	static func pull(speed: float, burning: bool, f: Dictionary = {}) -> float:
		if f.is_empty():
			f = ArmsDB.ROCKETS.rockets.fly
		return (float(f.acc) if burning else 0.0) - float(f.drag) * speed * speed

	## 1 while the motor burns (FlightVoice asks).
	func power() -> float:
		return 1.0 if _lit >= 0.0 and _t - _lit < float(fly.burn) else 0.0

	func _ready() -> void:
		var body := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = 0.045
		cm.height = 0.35
		body.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.3, 0.27)
		body.material_override = m
		body.rotation.x = -PI / 2
		add_child(body)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.3)
		l.light_energy = 0.0   # (till the motor lights)
		l.omni_range = 12.0
		l.position = Vector3(0, 0, 0.25)
		add_child(l)
		_light = l
		var trail := CPUParticles3D.new()
		_trail = trail
		trail.emitting = false
		trail.amount = 320
		trail.lifetime = 1.4
		# At 300 m/s it goes 5 m between two pictures: the smoke is laid along all of that, not in lumps
		trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		trail.emission_box_extents = Vector3(0.05, 0.05, 2.5)
		trail.local_coords = false
		trail.position = Vector3(0, 0, 2.7)
		trail.direction = Vector3(0, 0, 1)
		trail.spread = 25.0
		trail.initial_velocity_min = 0.5
		trail.initial_velocity_max = 1.0
		trail.gravity = Vector3(0, 0.6, 0)
		trail.scale_amount_min = 0.8
		trail.scale_amount_max = 2.0
		var pm := SphereMesh.new()
		pm.radius = 0.12
		pm.height = 0.24
		pm.radial_segments = 8
		pm.rings = 4
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.55, 0.52, 0.48, 0.5)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.material = sm
		trail.mesh = pm
		add_child(trail)
		_nose()
		if Game.sim_shots:
			FlightVoice.rocket(get_parent(), self)

	func _nose() -> void:
		if vel.length() > 0.01:
			look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.99 else Vector3.RIGHT)

	func _physics_process(delta: float) -> void:
		var from := global_position
		var to := from
		var dt := delta / STEPS
		for i in STEPS:
			if _lit < 0.0 and float(fly.burn) > 0.0 and flown >= float(fly.light):
				_lit = _t
				_ignite(to)
			vel += (vel.normalized() * pull(vel.length(), power() > 0.0, fly) + Vector3.DOWN * FALL) * dt
			to += vel * dt
			flown += vel.length() * dt
			_t += dt
		if _lit >= 0.0 and power() <= 0.0 and _trail.emitting:
			_trail.emitting = false   # burnt out: on it goes, dark
			_light.light_energy = 0.0
		var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
		if owner_player and is_instance_valid(owner_player) and owner_player is CollisionObject3D:
			q.exclude = [owner_player.get_rid()]
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() or (float(fly.life) > 0.0 and _t >= float(fly.life)) or _t >= 30.0:
			# (a little short of what it met, so the burst is on this side of it)
			var at: Vector3 = r.position - vel.normalized() * 0.2 if not r.is_empty() else to
			if not shown_only and not r.is_empty() and flown < arm_at:
				_dud(r)
				queue_free()
				return
			if not shown_only:
				var hits := Arms.blast(get_parent(), at, radius, dmg, owner_player, "blast", kind, SculptForm.foe_of(r.collider) if not r.is_empty() else null)
				if owner_player is Player and is_instance_valid(owner_player) and owner_player.weapon:
					owner_player.weapon._practise("rocket", hits)
			queue_free()
			return
		global_position = to
		_nose()

	## Struck before its fuze armed: no burst, only a 2 kg body at its speed, which breaks what it hits and is spent.
	func _dud(r: Dictionary) -> void:
		var lvl = get_parent()
		var foe = SculptForm.foe_of(r.collider)
		if foe and is_instance_valid(foe) and foe.has_method("hurt"):
			# Its way through the body, for the body's own wounds to read in hurt()
			LesserSpeeb.harm_ways = {foe: [[r.position, vel.normalized(), clampf(vel.length() / 120.0, 0.1, 1.0) * 0.6, 1.0]]}
			Arms.deal({foe: DUD_HARM * dmg / 170.0}, vel.normalized(), "dud")
			LesserSpeeb.harm_ways = {}
		if lvl and lvl.has_method("sfx"):
			lvl.sfx("tick", -2, r.position, 0.6)
		if lvl and lvl.has_method("puff"):
			lvl.puff(r.position, r.normal)

	func _ignite(at: Vector3) -> void:
		_trail.emitting = true
		_light.light_energy = 5.0
		var lvl = get_parent()
		if Game.sim_shots and lvl.has_method("_sim_play"):
			var cam := get_viewport().get_camera_3d()
			if cam:
				var d := maxf(cam.global_position.distance_to(at), 1.0)
				lvl._sim_play("gs_rocket_light", BlastSim.vol("gs_rocket_light", 158.0 - 20.0 * log(d) / log(10.0)), at, d / Calibres.SOUND)


## A round in flight: beyond close range a shot is not instant. It flies straight at its gun's speed,
## shown by a faint streak, and does its harm where it lands, with the same falloff and head shots.
## A line of light (a round's tracer), lying along its -Z and centred: two thin crossed blades of soft light, not
## a box. Seen end on (a round coming at the eye, or going straight away) a box showed as a flat pale square;
## blades seen end on are nothing. It fades out close to the eye.
static var _line_mats := {}
static func light_line(length: float, c: Color, width := 0.03) -> Node3D:
	if not _line_mats.has(c):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.5, Color(1, 1, 1, 1))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 16
		gt.height = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = c
		m.albedo_texture = gt
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 2.0
		m.distance_fade_max_distance = 7.0
		_line_mats[c] = m
	var n := Node3D.new()
	for k in 2:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, length)
		mi.mesh = qm
		mi.material_override = _line_mats[c]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.basis = Basis(Vector3.BACK, k * PI / 2) * Basis(Vector3.RIGHT, -PI / 2)
		n.add_child(mi)
	return n


class Slug extends Node3D:
	var arms: Node = null
	var shooter: Node = null
	var gun_id := ""
	var origin := Vector3.ZERO
	var dir := Vector3.FORWARD
	var speed := 340.0
	var left := 100.0
	var dmg := 10.0
	var falloff := 0.0
	var crit := 1.0
	var pierce := 1.0
	var pen := 0.0    ## how much timber it can still go through (Arms.through takes off what each piece is worth)
	var flesh := 0.0  ## how deep into flesh it can still go: past that it stays in what it strikes
	var passed: Array = []   ## the bodies it has already gone through
	var glanced := false     ## it has glanced off something: it will not again, and harms only foes
	var harm := "bullet"
	var shot := 0     ## which of its gun's shots it is (a shotgun's pellets each fly as a round of their own)
	var grav := 0.0   ## the earth's pull on it (m/s each second); the shot's first NEAR metres are counted as flown
	var lift := 0.0   ## how far the sights tip the barrel up (radians), so it meets the line at the gun's zero
	var vel := Vector3.ZERO

	var _carried := false   ## already in flight (out of cover or a body, or glanced): no head start to count

	func _ready() -> void:
		if _carried:
			if vel == Vector3.ZERO:
				vel = dir * speed
			look_at(global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
			return
		# The first NEAR metres were flown at once: count what the air and the earth did to it meanwhile, and the
		# little the sights tipped it up
		var t0 := Arms.NEAR / maxf(speed, 1.0)
		var v := maxf(Calibres.speed_after(gun_id, speed, Arms.NEAR), 1.0)
		vel = dir * v + Vector3.UP * speed * sin(lift) + Vector3.DOWN * grav * t0
		global_position += Vector3.UP * Arms.NEAR * sin(lift) + Vector3.DOWN * 0.5 * grav * t0 * t0
		var streak := Arms.light_line(1.6, Color(1.0, 0.8, 0.5, 0.6))
		streak.position = Vector3(0, 0, 0.8)
		add_child(streak)
		dir = vel.normalized()
		look_at(global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)

	func _physics_process(delta: float) -> void:
		# The air slows it (Calibres: the round's own drag) and the earth pulls it down
		var was := vel
		if Calibres.has(gun_id):
			vel = Calibres.step(gun_id, vel, delta)
			if grav <= 0.0:
				vel.y += Calibres.GRAVITY * delta   # (a round with no pull, as the tests send: the air alone slows it)
		else:
			vel += Vector3.DOWN * grav * delta
		dir = vel.normalized()
		look_at(global_position + dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
		var step := minf((was + vel).length() * 0.5 * delta, left)
		left -= step
		var from := global_position
		if vel.length() < 40.0:
			queue_free()   # spent
			return
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * step, 1 | 2 | SculptForm.HIT_LAYER)
		var ex: Array[RID] = []
		if shooter and is_instance_valid(shooter) and shooter is CollisionObject3D:
			ex.append((shooter as CollisionObject3D).get_rid())
		for p in passed:
			if is_instance_valid(p) and p is CollisionObject3D:
				ex.append_array(SculptForm.rids_of(p))
		q.exclude = ex
		var r := Arms._or_leg(get_parent(), LesserSpeeb.past_posts(get_world_3d().direct_space_state, q), from, from + dir * step, passed)
		if r.is_empty():
			global_position = from + dir * step
			if left <= 0.0:
				queue_free()
			return
		_land(r)
		queue_free()

	## A copy of it, going on from `at` along `d` at velocity `v`
	func _onward(at: Vector3, d: Vector3, v: Vector3, k: float) -> Slug:
		var on := Slug.new()
		on.arms = arms
		on.shooter = shooter
		on.gun_id = gun_id
		on.origin = origin
		on.dir = d
		on.speed = v.length()
		on.grav = grav
		on.vel = v
		on.left = left
		on.dmg = dmg * k
		on.falloff = falloff
		on.crit = crit
		on.pierce = pierce
		on.pen = pen
		on.flesh = flesh
		on.passed = passed.duplicate()
		on.glanced = glanced
		on.harm = harm
		on.shot = shot
		on._carried = true
		get_parent().add_child(on)
		on.global_position = at
		return on

	func _land(r: Dictionary) -> void:
		var target = SculptForm.foe_of(r.collider)
		var lvl := get_parent()
		var v := vel.length()
		var foe: bool = target is LesserSpeeb
		if not (target and target.has_method("hurt")) or (glanced and not foe):
			if lvl.has_method("puff"):
				lvl.puff(r.position, r.normal)
			if Game.sim_shots and lvl.has_method("sim_hit") and not (target and target.has_method("hurt")):
				lvl.sim_hit(Calibres.mat_of(target), gun_id, v, r.position)
			if target and target.has_method("hurt"):
				return   # a glancing round spent on a friend: it does them no harm
			if not glanced:
				var off := Calibres.glance(Calibres.mat_of(target), dir, r.normal, v)
				if off != Vector3.ZERO:
					if Game.sim_shots and lvl.has_method("sim_rico"):
						lvl.sim_rico(v, r.position)
					Arms.glanced += 1
					var keep := randf_range(Calibres.GLANCE_KEEP.x, Calibres.GLANCE_KEEP.y)
					var g := _onward(r.position + r.normal * 0.02, off, off * v * keep, 1.0)   # (its speed carries the loss)
					g.glanced = true
					g.pen = 0.0
					g.flesh *= 0.6 * keep * keep
					g.left = minf(g.left, 120.0)
					return
			var thr := Arms.through(get_world_3d().direct_space_state, r.position, dir, pen, Calibres.steel_k(gun_id), r.collider)
			if not thr.is_empty():
				# Through: on it goes from the far side, weaker, with what depth it has left for more thin cover
				Arms.pierced += 1
				var k := float(thr.k)
				var on := _onward(thr.out, dir, vel * sqrt(k), 1.0)
				on.pen = maxf(0.0, pen - float(thr.thick))
				on.flesh = flesh * k
			return
		var fall := 1.0
		if Calibres.has(gun_id):
			fall = Calibres.energy_k(gun_id, v)   # its harm follows the energy it still has (Calibres)
		elif falloff > 0.0:
			fall = clampf(1.4 - origin.distance_to(r.position) / falloff, 0.35, 1.0)
		var d := dmg * fall
		Arms.hit_info = {"at": r.position, "v": v, "dist": origin.distance_to(r.position), "gun": gun_id, "frame": Engine.get_process_frames()}
		if target.has_method("struck"):
			target.struck(r.position, dir, v)
		var crits := {}
		if target.has_method("weak_point"):
			var wp: Array = target.weak_point()
			if not wp.is_empty() and Arms._ray_near(global_position, dir, wp[0], wp[1] * 1.15):
				d *= Arms.HEAD_MULT * crit
				crits[target] = true
		var hits := {target: d}
		# A shotgun's pellets land one by one out here: the shot is one shot to the tally and to practice, as it is
		# close in, not one for every pellet (only a pellet that slays counts again)
		var own := arms != null and is_instance_valid(arms)
		var first: bool = not own or harm != "shot" or int(arms.get("_practised_n")) != shot
		if "hits" in lvl and first:
			lvl.hits += 1
			if own and arms.has_method("drill_hit"):
				arms.drill_hit(origin.distance_to(r.position))
		LesserSpeeb.harm_pierce = pierce
		LesserSpeeb.harm_arm = gun_id   # (the hand cannon's stagger, as close in)
		var was_alive: bool = target.has_method("is_alive") and target.is_alive()
		LesserSpeeb.harm_ways = {target: [[r.position, dir, Arms._deep_enough(flesh), d]]}
		Arms.deal(hits, dir, harm, crits)
		LesserSpeeb.harm_ways = {}
		LesserSpeeb.harm_pierce = 1.0
		LesserSpeeb.harm_arm = ""
		if own:
			arms._impact_sounds(hits)
			if first or (was_alive and is_instance_valid(target) and not target.is_alive()):
				if harm == "shot":
					arms.set("_practised_n", shot)
				arms._practise(gun_id, hits)
		# Through the body and out of its back, with what force it has left, to strike what stands behind
		if is_instance_valid(target):
			var tb := Arms.through_leg(r, dir, flesh) if r.has("leg") else Arms.through_body(get_world_3d().direct_space_state, r.position, dir, flesh, target)
			if not tb.is_empty():
				Arms.passed_through += 1
				var k := float(tb.k)
				if target.has_method("exit_spray"):
					target.exit_spray(tb.out, dir, v * sqrt(k))   # out of the exit wound, if it left fast
				var on := _onward(tb.out, dir, vel * sqrt(k), 1.0)
				on.flesh = flesh - float(tb.thick)
				on.passed.append(target)


## A grenade, a flare or a mine: a small body that bounces and settles, and bursts when its time
## comes (or, for a mine, when a form steps near).
class Thrown extends RigidBody3D:
	## The grenades in the air or on the ground just now, a friend's shown ones too (the foes see them: FoeTactics.clear_want)
	static var live: Array = []
	var kind := "grenade"
	var fuse := 2.0
	var thrower: Node = null
	var shown_only := false
	var armed_after := -1.0
	var on_burst: Callable
	var _light: OmniLight3D
	var _flown := 0.0

	static func make(lvl: Node, k: String, at: Vector3, v: Vector3, only_shown := false) -> Thrown:
		var t := Thrown.new()
		t.kind = k
		t.shown_only = only_shown
		t.linear_velocity = v
		t.collision_layer = 0
		t.collision_mask = 1
		t.mass = 0.4
		t.continuous_cd = true
		t.angular_damp = 2.0
		var pm := PhysicsMaterial.new()
		pm.bounce = 0.3
		pm.friction = 0.9
		t.physics_material_override = pm
		if k == "mine":
			t.freeze = false
			t.lock_rotation = true
		if k == "fire":
			# A fire bottle breaks on what it strikes
			t.contact_monitor = true
			t.max_contacts_reported = 2
			t.body_entered.connect(t._struck)
		lvl.add_child(t)
		t.global_position = at
		return t

	func _ready() -> void:
		if kind == "grenade":
			live.append(self)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 0.08 if kind != "mine" else 0.14
		cs.shape = sh
		add_child(cs)
		var mi := MeshInstance3D.new()
		var m := StandardMaterial3D.new()
		match kind:
			"grenade":
				var s := SphereMesh.new()
				s.radius = 0.06
				s.height = 0.12
				mi.mesh = s
				m.albedo_color = Color(0.2, 0.24, 0.16)
			"fire":
				var c := CylinderMesh.new()
				c.top_radius = 0.04
				c.bottom_radius = 0.04
				c.height = 0.16
				mi.mesh = c
				m.albedo_color = Color(0.45, 0.12, 0.08)
			"flare":
				var c := CylinderMesh.new()
				c.top_radius = 0.025
				c.bottom_radius = 0.025
				c.height = 0.2
				mi.mesh = c
				m.albedo_color = Color(0.9, 0.2, 0.15)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.15, 0.1)
				m.emission_energy_multiplier = 3.0
				_light = OmniLight3D.new()
				_light.light_color = Color(1.0, 0.25, 0.15)
				_light.light_energy = 3.5
				_light.omni_range = 22.0
				_light.shadow_enabled = false
				add_child(_light)
			"mine":
				var c := CylinderMesh.new()
				c.top_radius = 0.16
				c.bottom_radius = 0.18
				c.height = 0.06
				mi.mesh = c
				m.albedo_color = Color(0.85, 0.83, 0.78)
		mi.material_override = m
		# Scanned bodies: the stick grenade (Poly Haven, CC0); the molotov, flare and mine (CC-BY, see CREDITS.md)
		var look: Array = {"grenade": ["stick_grenade", -0.13, 0.26], "fire": ["molotov", -0.13, 0.26],
			"flare": ["flare", -0.1, 0.2], "mine": ["landmine", -0.035, 0.07]}.get(kind, [])
		if not look.is_empty():
			var sg := Arms.scanned(look[0], Arms.THROWN_TURN.get(look[0], Vector3.ZERO), look[1], look[2])
			if sg:
				add_child(sg)
				if kind == "flare":
					# Its burning end still glows
					var tipm := MeshInstance3D.new()
					var sp := SphereMesh.new()
					sp.radius = 0.02
					sp.height = 0.04
					tipm.mesh = sp
					tipm.material_override = m
					tipm.position.y = -0.1
					add_child(tipm)
				return
		add_child(mi)

	func _exit_tree() -> void:
		live.erase(self)

	## Seconds it has flown (the foes see one that has come down, or nearly).
	func flown() -> float:
		return _flown

	func _struck(b: Node) -> void:
		if _flown > 0.06 and not b is CharacterBody3D:
			fuse = minf(fuse, 0.0)

	func _physics_process(delta: float) -> void:
		fuse -= delta
		_flown += delta
		if _light:
			_light.light_energy = 3.0 + randf() * 1.2
			# A flare's light shows every form that moves near it
			if kind == "flare" and not shown_only and Engine.get_physics_frames() % 20 == 0:
				var lv = get_parent()
				for e in lv.get("enemies") if lv.get("enemies") != null else []:
					if is_instance_valid(e) and e.is_alive() and e.has_method("reveal") and e.global_position.distance_to(global_position) < 22.0:
						e.reveal(1.5)
		if kind == "mine" and not shown_only:
			armed_after -= delta
			if armed_after <= 0.0:
				var lvl = get_parent()
				for e in lvl.get("enemies") if lvl.get("enemies") != null else []:
					if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(global_position) < 2.6:
						fuse = 0.0
						break
		if fuse <= 0.0:
			var at := global_position + Vector3(0, 0.2, 0)
			if not shown_only and on_burst.is_valid():
				on_burst.call(at)
			elif shown_only and kind == "fire":
				FirePool.shown_burst(get_parent(), FirePool.settle(get_parent(), at))
			queue_free()

	## Ground that burns for a while: harms the forms that stand in it, and sets them burning. What it
	## looks like is FirePool's: on the ground out to the radius, so the harm is plain to see.
	static func burn(lvl: Node, at: Vector3, radius: float, dps: float, secs: float, real: bool, quiet := false) -> void:
		at = FirePool.settle(lvl, at)
		var ln = lvl.get("lands")
		if ln != null and ln.has_method("tar_at"):
			var tk: Vector2 = ln.tar_at(at)   # the Tar Marsh: the tar takes fire, wider and longer (WLands)
			radius *= tk.x
			secs *= tk.y
		if real and lvl.get("builder") != null and lvl.builder.has_method("fire_reached"):
			lvl.builder.fire_reached(at, radius)   # an oil trench takes light
		if not quiet:
			lvl.sfx("boom", -8, at, 1.4)
		var fp := FirePool.make(lvl, at, radius, secs, not quiet, not quiet)
		var t := 0.0
		while t < secs and is_instance_valid(lvl) and lvl.is_inside_tree():
			await lvl.get_tree().create_timer(0.5, false).timeout
			t += 0.5
			if not is_instance_valid(lvl):
				return
			var hits := {}
			for e in lvl.get("enemies") if lvl.get("enemies") != null else []:
				if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(at) < radius:
					hits[e] = dps
			if fp:
				for e in hits:
					FirePool.ignite(e)
			if real and not hits.is_empty():
				Arms.deal(hits, Vector3.UP, "fire")


## Where each hand goes this frame, in the world: {R: {at, f, a, pole, curl}, L: {...}}, or {} with no
## hands to show (the gun put away, or looking through a scope). "at" is the palm's middle; f is where
## the fingers point from the wrist and a the knuckle line (little finger to first), each as the hand would
## lie open: the fingers then curl (curl, in degrees for each joint) about the grip.
const GRIP_CURL := {"thumb": [5, 25, 20], "point": [20, 30, 20], "middle": [70, 85, 55], "ring": [72, 85, 55], "pink": [75, 85, 55]}
const FORE_CURL := {"thumb": [5, 15, 10], "point": [45, 50, 30], "middle": [50, 55, 35], "ring": [52, 55, 35], "pink": [55, 55, 35]}
const CUP_CURL := {"thumb": [0, 10, 10], "point": [55, 60, 40], "middle": [60, 65, 40], "ring": [62, 65, 40], "pink": [65, 65, 40]}
const FIST_CURL := {"thumb": [15, 40, 30], "point": [75, 85, 60], "middle": [78, 85, 60], "ring": [80, 85, 60], "pink": [82, 85, 60]}
const SUPPORT_CURL := {"thumb": [20, 0, 0], "point": [62, 75, 45], "middle": [66, 78, 48], "ring": [68, 80, 50], "pink": [70, 80, 50]}
## Where the right palm's middle sits on a blade's haft (its own space, the haft up +y): beside it, on its right
const MELEE_PALM := Vector3(0.015, 0.035, 0.004)
const OPEN_CURL := {"thumb": [5, 10, 10], "point": [20, 25, 15], "middle": [22, 25, 15], "ring": [24, 25, 15], "pink": [26, 25, 15]}
## Each grip: where the middle of the right hand's hold is, and the grip's line from the little finger up to
## the first (a pistol grip rakes back at the foot; a straight stock's wrist slopes up to the action), in the
## gun's own metres. "L" is where the left palm goes where the fore-end's underside will not do.
## "L_axis" is a second upright grip for the left hand (a launcher's, a minigun's handle). Read off side
## views of each gun over a grid.
const GRIP := {"": {"R": Vector3(0.0, -0.03, 0.012), "axis": Vector3(0, 1, -0.3)},
	"shotgun": {"R": Vector3(0.0, 0.0, 0.08), "axis": Vector3(0, 0.45, -1)},
	"autoshotgun": {"R": Vector3(0.0, -0.083, 0.062), "axis": Vector3(0, 1, -0.45)},
	"machine_gun": {"R": Vector3(0.0, -0.08, 0.1), "axis": Vector3(0, 1, -0.48)},
	# The carbine has no pistol grip: the right hand round the wrist of its stock, behind the trigger guard
	"carbine": {"R": Vector3(0.0, -0.046, 0.132), "axis": Vector3(0, 1, -0.35)},
	"lmg": {"R": Vector3(0.0, -0.11, 0.09), "axis": Vector3(0, 1, -0.4)},
	"sniper": {"R": Vector3(0.0, -0.035, 0.13), "axis": Vector3(0, 0.6, -1)},
	"rocket": {"R": Vector3(0.0, -0.06, -0.02), "axis": Vector3(0, 1, -0.15), "L": Vector3(0.0, -0.055, 0.08), "L_axis": Vector3(0, 1, -0.1)},
	"minigun": {"R": Vector3(0.0, 0.064, 0.256), "axis": Vector3(0, 1, 0), "L": Vector3(0.0, 0.016, 0.024), "L_axis": Vector3(0, 1, 0)},
	"smg": {"R": Vector3(0.0, -0.088, 0.054), "axis": Vector3(0, 1, -0.47), "L": Vector3(-0.01, -0.045, -0.23)},
	"flamer": {"R": Vector3(0.0, -0.056, -0.032), "axis": Vector3(0, 1, -0.33)},
	"pistol": {"R": Vector3(0.0, -0.038, -0.004), "axis": Vector3(0, 1, -0.41)},
	"pistol9": {"R": Vector3(0.0, -0.04, 0.002), "axis": Vector3(0, 1, -0.45)},
	"revolver": {"R": Vector3(0.0, -0.042, 0.05), "axis": Vector3(0, 1, -0.79)},
	# A sawn-off: the right on its short bird's-head grip, the left under the fore-end (both hands, as it kicks)
	"hand_cannon": {"R": Vector3(0.0, -0.012, 0.045), "axis": Vector3(0, 1, -0.35), "L": Vector3(0.0, -0.012, -0.19)}}


func hand_pose(force := "") -> Dictionary:
	return _hand_pose(force)


func _hand_pose(force := "") -> Dictionary:
	if not is_visible_in_tree() or player == null and force == "":
		return {}
	var cam_b: Basis = get_parent().global_transform.basis.orthonormalized() if get_parent() is Node3D else Basis()
	var down_l: Dictionary = {"at": get_parent().global_transform * Vector3(-0.22, -0.55, -0.25), "f": cam_b * Vector3(0, 0.2, -1),
		"a": cam_b * Vector3(1, 0, 0), "pole": cam_b * Vector3(-0.6, -1, 0.3), "curl": OPEN_CURL}
	if blade_out or _swing > 0.0:
		var mm: Node3D = _melee_models.get(melee)
		if mm == null or not _melee_holder.visible:
			return {}
		var mt := mm.global_transform
		var mb := mt.basis.orthonormalized()
		return {"R": {"at": mt * MELEE_PALM, "f": mb * Vector3(-0.15, 0.0, -1.0), "a": mb * Vector3(0, 1, 0),
			"pole": cam_b * Vector3(0.7, -1, 0.3), "curl": FIST_CURL, "shape": "grip"}, "L": down_l}
	if _model == null or not _holder.visible:
		return {}
	if _model.has_meta("anim"):
		_anim_sync()
		if (_model.get_meta("anim_bones") as Dictionary).has("Rwrist"):
			return _anim_hands()
	# A scan's own arms hold it; through a reload the left hand leaves that hold for the magazine and back
	var held := {}
	if _model.has_meta("held"):
		held = _held_hands()
		if not _reloading:
			return held
	var g := ArmsDB.look(gun())
	var s := spec()
	var mt := _model.global_transform
	var mb := mt.basis.orthonormalized()
	var grip: Dictionary = GRIP.get(g, GRIP[""])
	var at_r: Vector3 = grip.get("R", GRIP[""].R)
	var axis: Vector3 = (grip.get("axis", GRIP[""].axis) as Vector3).normalized()
	# The hand on the grip as a real one takes it (and as the reference arms, whose finger shapes these are):
	# the knuckles all but upright whatever the grip's rake, the back of the hand in line with the forearm,
	# the fingers forward and curled round
	var fwd := Vector3(-0.12, 0.0, -1.0)
	var a_r := (Vector3(0.14, 1.0, 0.0) + (axis - Vector3(0, 1, 0)) * GRIP_RAKE).normalized()
	var f_r := (fwd - a_r * fwd.dot(a_r)).normalized()
	var R := {"at": mt * (at_r + Vector3(0.012, 0, 0)), "f": mb * f_r, "a": mb * a_r,
		"pole": cam_b * Vector3(0.7, -1, 0.3), "curl": GRIP_CURL, "shape": "grip", "gb": mb}
	var L: Dictionary
	if s.slot == "secondary":
		R.shape = "pistol"
	if s.slot == "secondary" and not grip.has("L"):
		# Thumbs forward: the left palm on the grip's open side, its fingers wrapped over the right's at the
		# front of the grip, and its thumb laid along the frame toward the mark
		var f_l := Vector3(0.55, 0.2, -0.8)
		L = {"at": mt * (at_r + Vector3(-0.034, 0.008, -0.012)), "f": mb * f_l, "a": mb * axis,
			"pole": cam_b * Vector3(-0.7, -1, 0.3), "curl": SUPPORT_CURL, "shape": "support", "reach": "fore", "gb": mb,
			"thumb_dir": mb * Vector3(-0.15, 0.4, -1.0)}
	else:
		var fore: Vector3 = grip.get("L", (_model.get_meta("fore", Vector3(0, -0.04, -0.3)) as Vector3) + Vector3(0, 0.004, 0.0))
		var ft := mt
		if s.mode == "pump" and _pump:
			ft = _pump.global_transform   # the hand works the pump
		elif _model.has_meta("brk"):
			# Under the fore-end of a break action: the hand goes down with the barrels as they are broken open
			var bk: Node3D = _model.get_meta("brk")
			ft = bk.global_transform
			fore -= bk.position
		# (the carbine and the hand cannon keep their own fitters' support hand)
		var sup_f := Vector3(1.0, 0.3, -0.45) if g in ["carbine", "hand_cannon"] else SUPPORT_F
		L = {"at": ft * fore, "f": mb * sup_f, "a": mb * Vector3(0, 0, -1),
			"pole": cam_b * Vector3(-0.8, -1, 0.2), "curl": FORE_CURL, "shape": "fore", "gb": mb}
		if grip.has("L_axis"):
			# A second upright grip: held in a fist, as the right holds its own
			var ax2: Vector3 = (grip.L_axis as Vector3).normalized()
			var f_l := (fwd * Vector3(-1, 1, 1) - ax2 * (fwd * Vector3(-1, 1, 1)).dot(ax2)).normalized()
			L = {"at": mt * (fore + Vector3(-0.012, 0, 0)), "f": mb * f_l, "a": mb * ax2,
				"pole": cam_b * Vector3(-0.8, -1, 0.2), "curl": FIST_CURL, "shape": "fore", "gb": mb}
	if not held.is_empty():
		R = held.R
		L = held.L
	if _reloading:
		var k := _hand_k
		var w := 0.0
		var to := {}
		var pre := []
		if _model.has_meta("rig"):
			# The cocking handle (back and up, and the slap home from above), and the magazine between
			var sk: Skeleton3D = _model.get_meta("rig")
			var bones: Dictionary = _model.get_meta("rig_bones")
			var wh := smoothstep(0.0, 0.03, k) * (1.0 - smoothstep(0.12, 0.16, k)) + smoothstep(0.77, 0.8, k) * (1.0 - smoothstep(0.88, 0.93, k))
			var wm := smoothstep(0.13, 0.17, k) * (1.0 - smoothstep(0.75, 0.79, k))
			if wh > 0.0 and bones.has("handle"):
				w = wh
				if wm > 0.0 and bones.has("mag"):
					# (handle and magazine overlap: the hand goes from the one straight to the other)
					pre = [wh, {"at": sk.global_transform * sk.get_bone_global_pose(bones.handle).origin + mb * Vector3(-0.025, 0.03, 0.0),
						"f": mb * Vector3(0.2, -0.3, -1.0), "a": mb * Vector3(1, 0, 0), "curl": CUP_CURL, "shape": "top"}]
					w = wm
					to = {"at": sk.global_transform * sk.get_bone_global_pose(bones.mag).origin + mb * Vector3(0, -0.07, 0.0),
						"f": mb * Vector3(0.4, 1.0, -0.4), "a": mb * Vector3(0, 0, -1), "curl": CUP_CURL, "shape": "mag"}
				else:
					to = {"at": sk.global_transform * sk.get_bone_global_pose(bones.handle).origin + mb * Vector3(-0.025, 0.03, 0.0),
						"f": mb * Vector3(0.2, -0.3, -1.0), "a": mb * Vector3(1, 0, 0), "curl": CUP_CURL, "shape": "top"}
			elif wm > 0.0 and bones.has("mag"):
				w = wm
				to = {"at": sk.global_transform * sk.get_bone_global_pose(bones.mag).origin + mb * Vector3(0, -0.07, 0.0),
					"f": mb * Vector3(0.4, 1.0, -0.4), "a": mb * Vector3(0, 0, -1), "curl": CUP_CURL, "shape": "mag"}
		elif _model.has_meta("anim") and _model.has_meta("anim_part"):
			# The left hand at the swung-out cylinder, rounds out and in
			var ask: Skeleton3D = _model.get_meta("anim_sk")
			w = smoothstep(0.08, 0.18, k) * (1.0 - smoothstep(0.82, 0.92, k))
			to = {"at": ask.global_transform * ask.get_bone_global_pose(_model.get_meta("anim_part")).origin + mb * Vector3(-0.01, -0.03, 0.0),
				"f": mb * Vector3(0.4, 1.0, -0.4), "a": mb * Vector3(0, 0, -1), "curl": CUP_CURL, "shape": "mag"}
		elif _model.has_meta("brk"):
			# The barrels held open, then the hand away to the fresh shells and pushing them home
			var shs: Array = _model.get_meta("brk_shells")
			if not shs.is_empty():
				w = smoothstep(0.34, 0.46, k) * (1.0 - smoothstep(0.74, 0.84, k))
				var mid: Vector3 = ((shs[0] as Node3D).global_position + (shs[shs.size() - 1] as Node3D).global_position) * 0.5
				# Palm up under the open breech, as under the fore-end, the fingers round the fresh shells
				to = {"at": mid + mb * Vector3(-0.012, -0.035, 0.02), "f": mb * Vector3(1.0, 0.3, -0.45), "a": mb * Vector3(0, 0, -1), "curl": FORE_CURL, "shape": "fore"}
		elif s.reload == "shell" and is_instance_valid(_shell_mesh) and _shell_mesh.is_inside_tree():
			# To the shell, which it carries up into the port, and back to the fore-end (no leap either way)
			w = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.8, 0.95, k))
			to = {"at": _shell_mesh.global_position + mb * Vector3(0, -0.018, 0.02), "f": mb * Vector3(0.3, 1.0, -0.3),
				"a": mb * Vector3(0, 0, -1), "curl": CUP_CURL, "shape": "mag"}
		else:
			var src: Node3D = _pump if s.mode == "rocket" else (_model.get_meta("mag") if _model.has_meta("mag") else null)
			if src and src.find_children("*", "MeshInstance3D", true, false).size() > 0:
				w = smoothstep(0.06, 0.14, k) * (1.0 - smoothstep(0.78, 0.88, k))
				if s.mode == "rocket":
					# A rocket is pushed home from below the tube, the hand only part way out, so the arm stays whole
					w *= 0.6
					to = {"at": src.global_transform * _part_mid(src) + mb * Vector3(-0.02, -0.08, 0.24), "f": mb * Vector3(0.4, 1.0, -0.4),
						"a": mb * Vector3(0, 0, -1), "curl": CUP_CURL, "shape": "mag"}
				else:
					# The magazine taken by its lower half: the palm flat on its left face, the first finger
					# uppermost and the fingers round its front edge, the thumb behind
					var bx := _part_box(src)
					var grab := Vector3(bx.position.x - MAG_PALM, bx.position.y + minf(0.04, bx.size.y * 0.35), bx.get_center().z)
					to = {"at": src.global_transform * grab, "f": mb * Vector3(0.0, -0.3, -1.0),
						"a": mb * Vector3(0, 1, 0), "curl": FORE_CURL, "shape": "fore"}
				if MAG_PALM_UP.has(g):
					to.a = mb * Vector3(0, 0, -1)
					to.curl = CUP_CURL
					to.shape = "mag"
					# Palm up under the magazine's foot, the wrist as it is under the fore-end
					to.at = src.global_transform * _part_mid(src) + mb * (MAG_PALM_UP[g] as Vector3)
					to.f = mb * Vector3(1.0, 0.3, -0.45)
		if not pre.is_empty():
			L = _toward(L, pre[1], pre[0])
		if w > 0.0:
			L = _toward(L, to, w)
	return {"R": R, "L": L}


## A hand part way (w) to another hold: its place along the line, its turn the shortest way round (the
## frames' axes lerped apart can pass near opposite, and then the hand spins half round in a frame)
static func _toward(h: Dictionary, to: Dictionary, w: float) -> Dictionary:
	var o := h.duplicate()
	o.at = (h.at as Vector3).lerp(to.at, w)
	var q0 := _hold_q(h.f, h.a)
	var q1 := _hold_q(to.f, to.a)
	var bq := Basis(q0.slerp(q1, w))
	o.f = bq.x * (h.f as Vector3).length()
	o.a = bq.y * (h.a as Vector3).length()
	if w > 0.5:
		o.curl = to.curl
		o.shape = to.shape
		o.erase("shape_pts")
		o.erase("thumb_dir")
	return o


static func _hold_q(f: Vector3, a: Vector3) -> Quaternion:
	var x := f.normalized()
	var y := (a - x * a.dot(x)).normalized()
	return Basis(x, y, x.cross(y)).get_rotation_quaternion()


## Where the support hand's fingers point under a fore-end (the gun's space): across to the right and a little
## forward, the hand rolled a little onto its thumb side, so the forearm below it need not turn palm-up so far
const SUPPORT_F := Vector3(0.85, 0.5, -0.45)
## How much of a grip's rake the knuckles follow
const GRIP_RAKE := 0.35
## How far out from a magazine's side the palm's middle is held (the palm's own flesh).
const MAG_PALM := 0.012


## The extent of a moving part (a magazine, a rocket), in its own space.
func _part_box(n: Node3D) -> AABB:
	if n.has_meta("box"):
		return n.get_meta("box")
	var bb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = n.transform.affine_inverse() * _chain(mi, n) * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	n.set_meta("box", bb)
	return bb


## Guns whose magazine the left hand takes palm up from under its foot (where the palm goes from the magazine's middle).
const MAG_PALM_UP := {"carbine": Vector3(-0.01, -0.085, 0.0)}


## The middle of a moving part (a magazine, a rocket), in its own space.
func _part_mid(n: Node3D) -> Vector3:
	if n.has_meta("mid"):
		return n.get_meta("mid")
	var bb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = n.transform.affine_inverse() * _chain(mi, n) * (mi as MeshInstance3D).get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	var mid := bb.get_center() if not first else Vector3.ZERO
	n.set_meta("mid", mid)
	return mid
