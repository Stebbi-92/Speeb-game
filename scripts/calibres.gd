class_name Calibres
extends RefCounted
## Each gun's round as it really is: the calibre, the barrel it is fired from, how fast it leaves, how the air
## slows it, and how deep it goes into wood, steel and flesh. One table for the flight of rounds (Arms.Slug,
## Arms.through) and for the sound of the shot. Made from the shared calibre table of 2026-12-26 (real factory
## and military figures for the barrel named; how it plays is in docs/wiki/Combat.md).
##
## Speed with barrel length: v = v_ref * (L / barrel_in) ^ v_exp. Drag: the standard G1 curve (G7 for the
## long boat-tailed rifle rounds), with the round's ballistic coefficient, in sea-level air. Penetration
## figures are at the muzzle and shrink with the round's energy as it slows (times (v / v_ref) squared).

const GUNS := {
	"pistol": {"round": "9x19 124 gr FMJ (G17)", "barrel_in": 4.5, "v_ref_ms": 360.0, "v_exp": 0.15, "mass_g": 8.0, "dia_mm": 9.01, "len_mm": 15.5, "bc_g1": 0.15, "pen_pine_mm": 200.0, "pen_steel_mm": 2.0, "pen_flesh_mm": 600.0, "p_exit_ref_psi": 6000.0, "spl_1m": 162.0, "spl_ear": 159.5},
	"pistol9": {"round": "9x19 124 gr FMJ", "barrel_in": 4.5, "v_ref_ms": 360.0, "v_exp": 0.15, "mass_g": 8.0, "dia_mm": 9.01, "len_mm": 15.5, "bc_g1": 0.15, "pen_pine_mm": 200.0, "pen_steel_mm": 2.0, "pen_flesh_mm": 600.0, "p_exit_ref_psi": 6000.0, "spl_1m": 162.0, "spl_ear": 159.5},
	"smg": {"round": "9x19 124 gr FMJ (MP5)", "barrel_in": 8.9, "v_ref_ms": 400.0, "v_exp": 0.15, "mass_g": 8.0, "dia_mm": 9.01, "len_mm": 15.5, "bc_g1": 0.15, "pen_pine_mm": 230.0, "pen_steel_mm": 2.5, "pen_flesh_mm": 650.0, "p_exit_ref_psi": 3000.0, "spl_1m": 159.0, "spl_ear": 157.5},
	"revolver": {"round": ".454 Casull 300 gr (Python body)", "barrel_in": 6.0, "v_ref_ms": 470.0, "v_exp": 0.18, "mass_g": 19.4, "dia_mm": 11.48, "len_mm": 20.0, "bc_g1": 0.18, "pen_pine_mm": 400.0, "pen_steel_mm": 4.0, "pen_flesh_mm": 1000.0, "p_exit_ref_psi": 11000.0, "spl_1m": 166.0, "spl_ear": 165.0},
	"shotgun": {"round": "12 ga 2.75 in 00 buck, 9 x 8.4 mm", "barrel_in": 18.5, "v_ref_ms": 400.0, "v_exp": 0.1, "mass_g": 3.5, "dia_mm": 8.38, "len_mm": 8.38, "bc_g1": 0.04, "pen_pine_mm": 70.0, "pen_steel_mm": 1.0, "pen_flesh_mm": 400.0, "p_exit_ref_psi": 1500.0, "spl_1m": 162.0, "spl_ear": 161.5},
	"autoshotgun": {"round": "12 ga 2.75 in 00 buck (M4 Super 90)", "barrel_in": 18.5, "v_ref_ms": 400.0, "v_exp": 0.1, "mass_g": 3.5, "dia_mm": 8.38, "len_mm": 8.38, "bc_g1": 0.04, "pen_pine_mm": 70.0, "pen_steel_mm": 1.0, "pen_flesh_mm": 400.0, "p_exit_ref_psi": 1500.0, "spl_1m": 162.0, "spl_ear": 161.5},
	"hand_cannon": {"round": "12 ga 00 buck, sawed-off double", "barrel_in": 12.0, "v_ref_ms": 360.0, "v_exp": 0.1, "mass_g": 3.5, "dia_mm": 8.38, "len_mm": 8.38, "bc_g1": 0.04, "pen_pine_mm": 65.0, "pen_steel_mm": 1.0, "pen_flesh_mm": 380.0, "p_exit_ref_psi": 2400.0, "spl_1m": 165.0, "spl_ear": 165.5},
	"machine_gun": {"round": "5.56x45 M855 62 gr (HK416)", "barrel_in": 14.5, "v_ref_ms": 885.0, "v_exp": 0.24, "mass_g": 4.0, "dia_mm": 5.7, "len_mm": 23.0, "bc_g1": 0.304, "bc_g7": 0.151, "pen_pine_mm": 350.0, "pen_steel_mm": 9.0, "pen_flesh_mm": 450.0, "p_exit_ref_psi": 8150.0, "spl_1m": 164.0, "spl_ear": 160.0},
	"carbine": {"round": "7.62x51 M80 147 gr (M14)", "barrel_in": 22.0, "v_ref_ms": 850.0, "v_exp": 0.2, "mass_g": 9.5, "dia_mm": 7.82, "len_mm": 28.5, "bc_g1": 0.4, "bc_g7": 0.2, "pen_pine_mm": 900.0, "pen_steel_mm": 8.0, "pen_flesh_mm": 650.0, "p_exit_ref_psi": 7000.0, "spl_1m": 167.0, "spl_ear": 161.0},
	"lmg": {"round": "7.62x51 M80 147 gr (M60)", "barrel_in": 22.0, "v_ref_ms": 850.0, "v_exp": 0.2, "mass_g": 9.5, "dia_mm": 7.82, "len_mm": 28.5, "bc_g1": 0.4, "bc_g7": 0.2, "pen_pine_mm": 900.0, "pen_steel_mm": 8.0, "pen_flesh_mm": 650.0, "p_exit_ref_psi": 7000.0, "spl_1m": 167.0, "spl_ear": 161.0},
	"minigun": {"round": "7.62x51 M80 147 gr (M134)", "barrel_in": 22.0, "v_ref_ms": 850.0, "v_exp": 0.2, "mass_g": 9.5, "dia_mm": 7.82, "len_mm": 28.5, "bc_g1": 0.4, "bc_g7": 0.2, "pen_pine_mm": 900.0, "pen_steel_mm": 8.0, "pen_flesh_mm": 650.0, "p_exit_ref_psi": 7000.0, "spl_1m": 167.0, "spl_ear": 162.0},
	"sniper": {"round": "7.62x54R 148 gr LPS (Mosin 91/30)", "barrel_in": 28.7, "v_ref_ms": 860.0, "v_exp": 0.2, "mass_g": 9.6, "dia_mm": 7.92, "len_mm": 32.0, "bc_g1": 0.411, "bc_g7": 0.191, "pen_pine_mm": 900.0, "pen_steel_mm": 10.0, "pen_flesh_mm": 700.0, "p_exit_ref_psi": 6000.0, "spl_1m": 168.5, "spl_ear": 162.0},
}

## What the barrel parts do to the length of the barrel
const BARREL_MODS := {"long_barrel": 1.25, "sawn_barrel": 0.65, "heavy_barrel": 1.0}
## A can on the muzzle gives the gas a little more barrel to push on: about 1.5% more speed
const CAN_SPEED := 1.015
const GRAVITY := 9.81
const SOUND := 343.0
const AIR := 1.225          ## kg per cubic metre
## Where each gun's sights meet its round (m): pistols and shotguns close, rifles at a hundred
const ZERO := {"pistol": 25.0, "pistol9": 25.0, "smg": 50.0, "revolver": 50.0, "shotgun": 25.0, "autoshotgun": 25.0,
	"hand_cannon": 15.0, "machine_gun": 100.0, "carbine": 100.0, "lmg": 100.0, "minigun": 100.0, "sniper": 100.0}

## Drag coefficient against Mach number, the standard G1 and G7 projectiles
const G1 := [[0.0, 0.2629], [0.5, 0.2032], [0.7, 0.1974], [0.8, 0.2032], [0.9, 0.2546], [0.95, 0.3010], [1.0, 0.4805],
	[1.05, 0.5427], [1.1, 0.5883], [1.2, 0.6036], [1.3, 0.5951], [1.5, 0.5714], [1.75, 0.5302], [2.0, 0.5006],
	[2.5, 0.4528], [3.0, 0.4240], [4.0, 0.4050]]
const G7 := [[0.0, 0.1198], [0.5, 0.1197], [0.7, 0.1196], [0.8, 0.1209], [0.9, 0.1300], [0.95, 0.1556], [1.0, 0.3803],
	[1.05, 0.4038], [1.1, 0.4015], [1.2, 0.3884], [1.3, 0.3732], [1.5, 0.3449], [1.75, 0.3133], [2.0, 0.2885],
	[2.5, 0.2557], [3.0, 0.2355], [4.0, 0.2100]]

## Ricochet: below this angle to a surface (degrees) a round may glance off it, and always does below half of it
## (forensic tests put it at 5 to 9 degrees for wood, wallboard, car steel and glass, about 7 for water)
const GLANCE_DEG := {"iron": 10.0, "stone": 9.0, "mud": 8.0, "water": 7.0, "wood": 6.0, "earth": 5.0, "straw": 0.0, "brush": 0.0, "cloth": 0.0}
## What a glancing round keeps of its speed
const GLANCE_KEEP := Vector2(0.65, 0.8)

static var _zero_lift := {}


## A gun's row (a far gun that borrows another's body fires that one's round)
static func row(g: String) -> Dictionary:
	if GUNS.has(g):
		return GUNS[g]
	return GUNS.get(ArmsDB.look(g), {})


static func has(g: String) -> bool:
	return not row(g).is_empty()


## How fast the gun's round leaves with these parts fitted (m/s)
static func speed(g: String, parts: Array = []) -> float:
	var r := row(g)
	if r.is_empty():
		return 340.0
	var k := 1.0
	var can := false
	for p in parts:
		var part := str(ArmsDB.ATTACHMENTS.get(p, {}).get("look", p))   # a far part works as the part it is drawn as
		k *= float(BARREL_MODS.get(p, BARREL_MODS.get(part, 1.0)))
		if p == "suppressor" or bool(ArmsDB.ATTACHMENTS.get(p, {}).get("quiet", false)):
			can = true
	var v := float(r.v_ref_ms) * pow(k, float(r.v_exp))
	return v * (CAN_SPEED if can else 1.0)


static func _cd(table: Array, mach: float) -> float:
	for i in table.size() - 1:
		var b: Array = table[i + 1]
		if float(b[0]) >= mach:
			var a: Array = table[i]
			return lerpf(float(a[1]), float(b[1]), (mach - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(table[-1][1])


## How fast the air slows the round at speed v (m/s each second)
static func drag(g: String, v: float) -> float:
	var r := row(g)
	if r.is_empty() or v <= 0.0:
		return 0.0
	var seven := r.has("bc_g7")
	var bc := float(r.bc_g7 if seven else r.bc_g1) * 703.07   # lb/in^2 to kg/m^2
	return AIR * v * v * _cd(G7 if seven else G1, v / SOUND) / (2.0 * bc)


## (0.52, the systems review W9) Its speed after `dist` metres flown from v0, near level: drag goes with the square
## of speed, so the speed falls away as an exponential of the distance (v = v0 e^(-k x), k = drag / v^2), taken at
## the half-way speed so the drag curve's bend with the Mach number is caught. Before, it was a straight line from
## the muzzle's drag, which ran buckshot down to under half its energy by 25 m and then jumped back as the flying
## round took over.
static func speed_after(g: String, v0: float, dist: float) -> float:
	if v0 <= 0.0 or dist <= 0.0 or not has(g):
		return v0
	var k1 := drag(g, v0) / (v0 * v0)
	var mid := v0 * exp(-k1 * dist * 0.5)
	var k2 := drag(g, mid) / (mid * mid)
	return v0 * exp(-k2 * dist)


## (0.52, the systems review W1) A round's harm comes from the round, not the gun: HARM_K times the square root
## of its energy as it leaves a stock barrel (the wound a round makes grows with its energy, but less than in step:
## a rifle round, six and a half times a 9 mm's energy, makes about two and a half times its wound). One round hurts
## alike from any gun; ArmsDB's "dmg" is this, and debug_roundharm holds it to it. The guns that fire many are paid
## for as real ones are: weight, kick, spin-up and the ammunition they eat.
const HARM_K := 0.791
static func harm(g: String) -> float:
	var r := row(g)
	if r.is_empty():
		return 0.0
	var e := 0.5 * float(r.mass_g) * 0.001 * pow(float(r.v_ref_ms), 2.0)
	return HARM_K * sqrt(e)


## Steps a round's velocity on by dt: the air against it, and the earth's pull
static func step(g: String, vel: Vector3, dt: float) -> Vector3:
	var v := vel.length()
	if v > 0.0:
		vel -= vel / v * minf(v, drag(g, v) * dt)
	vel.y -= GRAVITY * dt
	return vel


## Flown level from the muzzle at v0: [how far below the line it is after dist metres, when it gets there (s),
## its speed there (m/s)]
static func flight(g: String, v0: float, dist: float) -> Array:
	var vel := Vector3(v0, 0, 0)
	var at := Vector3.ZERO
	var t := 0.0
	var dt := 1.0 / 240.0
	while t < 8.0 and vel.x > 1.0:
		var nv := step(g, vel, dt)
		var nat := at + (vel + nv) * 0.5 * dt
		if nat.x >= dist:
			var f := (dist - at.x) / maxf(nat.x - at.x, 0.0001)
			return [-lerpf(at.y, nat.y, f), t + dt * f, vel.lerp(nv, f).length()]
		vel = nv
		at = nat
		t += dt
	return [-at.y, t, vel.length()]


## The angle (radians) the sights tip the barrel up, so the round comes back to the line at the gun's zero
static func zero_lift(g: String, v0: float) -> float:
	var key := "%s@%d" % [g, int(v0)]
	if _zero_lift.has(key):
		return _zero_lift[key]
	var z := float(ZERO.get(g, ZERO.get(ArmsDB.look(g), 0.0)))
	var lift := 0.0
	if z > 0.0 and has(g):
		lift = atan(float(flight(g, v0, z)[0]) / z)
	_zero_lift[key] = lift
	return lift


## The share of its starting energy a round still has at speed v
static func energy_k(g: String, v: float) -> float:
	var r := row(g)
	if r.is_empty():
		return 1.0
	return clampf(pow(v / float(r.v_ref_ms), 2.0), 0.0, 1.5)


## How deep a piece of timber the round goes through at speed v (m)
static func pine_m(g: String, v: float) -> float:
	return float(row(g).get("pen_pine_mm", 0.0)) * 0.001 * energy_k(g, v)


## How deep into flesh it goes at speed v (m): a man's trunk is about 0.25 to 0.3 m through
static func flesh_m(g: String, v: float) -> float:
	return float(row(g).get("pen_flesh_mm", 0.0)) * 0.001 * energy_k(g, v)


## How much timber one metre of each stuff is worth to a round (Arms.through): a round that goes through
## pen_pine_mm of pine goes through that much divided by this of the stuff. Iron is measured against each
## round's own pen_steel_mm instead (steel_k): the ratio is 100 for 9 mm but 39 for the 5.56 penetrator.
## Stone, earth and sand are "hard" and stop all.
const PINE_PER_M := {"wood": 1.0, "straw": 0.4, "brush": 0.1, "cloth": 0.1, "mud": 3.0}

## What the leavings of the waste are made of, by the name of their model: [mat, hard, the timber a round
## crosses going through it (m, for hollow things: a cart's two sides, a fence's boards; -1 = as deep as it is
## drawn, times PINE_PER_M)]. The first match wins; anything not named is solid timber.
const STUFF := [
	["hay-bale", "straw", false, -1.0], ["wicker", "brush", false, -1.0], ["dry_branches", "brush", false, -1.0],
	["hedge", "brush", false, -1.0], ["tent", "cloth", false, -1.0], ["banner", "cloth", false, -1.0],
	["iron-fence", "iron", false, 0.004], ["lightpost", "iron", false, 0.03], ["lantern", "iron", false, 0.002],
	["tower-watch", "wood", false, 0.06], ["cannon", "iron", true, -1.0], ["barrel_03", "iron", false, 0.0024], ["barrel_stove", "iron", false, 0.004],
	["jerrycan", "iron", false, 0.002], ["dumpster", "iron", false, 0.004], ["truck", "iron", false, 0.003],
	["barrier-strong", "stone", true, -1.0], ["roof-metal", "iron", false, 0.0015], ["scaffolding", "iron", false, 0.006],
	["tyre", "earth", false, 0.3], ["wheel_rim", "iron", false, 0.006],
	["cart", "wood", false, 0.08], ["wheel", "wood", false, 0.1], ["crate", "wood", false, 0.05], ["chest", "wood", false, 0.06],
	["coffin", "wood", false, 0.05], ["stall", "wood", false, 0.04], ["fence", "wood", false, 0.025], ["pallet", "wood", false, 0.05],
	["debris-wood", "wood", false, 0.06], ["bench", "stone", true, -1.0], ["barrel", "wood", false, 0.06], ["bucket", "wood", false, 0.03],
	["boat", "wood", false, 0.05], ["structure", "wood", false, 0.05], ["platform", "wood", false, 0.08], ["mast", "wood", false, -1.0],
	["cross-wood", "wood", false, -1.0], ["altar-wood", "wood", false, 0.08], ["siege", "wood", false, 0.15],
	["cement_bag", "stone", true, -1.0], ["sandbag", "earth", true, -1.0],
	["trunk", "wood", false, -1.0], ["tree", "wood", false, -1.0], ["stump", "wood", false, -1.0], ["root", "wood", false, -1.0],
	["log", "wood", false, -1.0], ["pine", "wood", false, -1.0],
	["rock", "stone", true, -1.0], ["boulder", "stone", true, -1.0], ["wall", "stone", true, -1.0], ["tower", "stone", true, -1.0],
	["column", "stone", true, -1.0], ["pillar", "stone", true, -1.0], ["grave", "stone", true, -1.0], ["altar", "stone", true, -1.0],
	["crypt", "stone", true, -1.0], ["gargoyle", "stone", true, -1.0], ["stairs-stone", "stone", true, -1.0], ["gate", "stone", true, -1.0],
	["fountain", "stone", true, -1.0], ["chimney", "stone", true, -1.0], ["urn", "stone", true, -1.0], ["debris", "stone", true, -1.0],
	["windmill", "wood", false, 0.1], ["watermill", "wood", false, 0.1],
]


## The stuff of a model of the kits: [mat, hard, crossed (m, -1 as drawn)].
static func stuff_of(model: String) -> Array:
	for st in STUFF:
		if model.contains(str(st[0])):
			return [st[1], st[2], st[3]]
	return ["wood", false, -1.0]


## Marks a still body with what it is made of, for rounds (Arms.through) and their glancing (glance).
static func mark(body: Object, model: String) -> void:
	var st := stuff_of(model)
	mark_as(body, str(st[0]), bool(st[1]), float(st[2]))


static func mark_as(body: Object, mat: String, hard: bool, crossed := -1.0) -> void:
	body.set_meta("mat", mat)
	if body is Node:
		(body as Node).add_to_group(WCoverSpots.GROUP)   # (somewhere to hide: WCoverSpots finds its sides)
	if hard:
		body.set_meta("hard", true)
	if crossed > 0.0:
		body.set_meta("crossed", crossed)


## How much steel a round goes through for each metre of pine it goes through (its own row; 1 in 100 if none).
static func steel_k(g: String) -> float:
	var r := row(g)
	var pine := float(r.get("pen_pine_mm", 0.0))
	var steel := float(r.get("pen_steel_mm", 0.0))
	return steel / pine if pine > 0.0 and steel > 0.0 else 0.01


## How much timber a round crosses going through `thick` metres of this body, as drawn (Arms.through): a hollow
## thing (a cart, a fence, a drum) counts only the boards or sheet it really has, and iron is reckoned by the
## round's own steel (steel: its steel_k).
static func pine_of(body: Object, thick: float, steel := 0.01) -> float:
	var t := float(body.get_meta("crossed")) if body.has_meta("crossed") else thick
	var mat := mat_of(body)
	if mat == "iron":
		return t / maxf(steel, 0.001)
	return t * float(PINE_PER_M.get(mat, 1.0))


## What a struck thing is made of, for ricochets: "mat" set on a body, the hard pieces stone, the ground
## earth, anything else wood
static func mat_of(o: Object) -> String:
	if o == null:
		return "wood"
	if o.has_meta("mat"):
		return str(o.get_meta("mat"))
	if o.has_meta("hard"):
		return "stone"
	if o.has_meta("ground"):
		return "earth"
	return "wood"


## Whether a round going along dir at speed v glances off a surface of this stuff with this normal; gives the
## way it goes on (ZERO when it does not). A rifle round that fast mostly breaks up on iron instead.
## rnd: the roll (0..1), for the tests; below 0, rolled here.
static func glance(mat: String, dir: Vector3, normal: Vector3, v: float, rnd := -1.0) -> Vector3:
	var crit := deg_to_rad(float(GLANCE_DEG.get(mat, 6.0)))
	var into := -dir.dot(normal)
	if into <= 0.0:
		return Vector3.ZERO
	var graze := asin(clampf(into, 0.0, 1.0))
	if graze >= crit:
		return Vector3.ZERO
	var chance := clampf((crit - graze) / (crit * 0.5), 0.0, 1.0)
	if mat == "iron" and v > 700.0:
		chance *= 0.5
	if (randf() if rnd < 0.0 else rnd) >= chance:
		return Vector3.ZERO
	# It leaves flatter than it came, and a little to one side
	var along := (dir + normal * into).normalized()
	var out_a := graze * randf_range(0.3, 0.8)
	var out := (along * cos(out_a) + normal * sin(out_a)).normalized()
	return out.rotated(normal, deg_to_rad(randf_range(-5.0, 5.0))).normalized()
