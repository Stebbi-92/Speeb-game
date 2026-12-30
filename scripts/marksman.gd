class_name Marksman
extends RefCounted
## How true a shot goes (0.45): what the gun itself can do, what the hands can do, and how the body holds it. The
## figures come from the research of 2026-12-26 (docs/firearm_accuracy.md; how it plays is in docs/wiki/Combat.md,
## "Hands and aim"). Every angle here is in milliradians (1 mrad is 10 cm at
## 100 m) and is one standard deviation on each axis; Arms turns them into radians.
##
##   the cone   = sqrt( gun^2 + (trigger hand * the trigger * how it is held * nerves)^2 )
##   the sway   = the rest of the hand, shown: it moves the sights themselves, so the shot goes where it is seen
##
## The gun's own spread is small next to the hand's until the very top ranks: a pistol from a vice groups about
## thirty times wider than a sniper rifle, but a green hand wanders twelve times wider than an Olympic one. A
## stock keeps a hand's error about 2.5 times smaller than a pistol's at every rank, so long guns reach far
## further than handguns, as they do in life.

## The hand with a kind of gun, rank by rank (WSkills.SHOT_RANKS, 0 Unsteady to 20 Unerring): a shouldered gun
## stood up and aimed, and a handgun in two hands. Rank 0 has never fired; 7 is an Army Marksman or a patrol
## officer; 11 an Army Expert; 15 a sniper-school graduate or junior national biathlete; 17 a tier-one operator
## or a national-team biathlete; 20 Olympic. (Ranks 15 to 17 match the biathletes' measured hold; 20 sits just
## above an elite air pistol shooter's 0.53 mrad.)
const LONG := [4.0, 3.4, 2.9, 2.5, 2.2, 1.95, 1.75, 1.55, 1.4, 1.25, 1.1, 1.0, 0.9, 0.8, 0.72, 0.64, 0.57, 0.5, 0.44, 0.38, 0.32]
const HAND := [10.0, 8.5, 7.2, 6.2, 5.4, 4.7, 4.1, 3.6, 3.2, 2.85, 2.5, 2.2, 1.95, 1.75, 1.55, 1.38, 1.22, 1.08, 0.95, 0.82, 0.7]
## Seconds to bring the sights back after a shot: a pistol's split, from about 1.5 s never fired down to the 0.2
## of a USPSA Grandmaster (C class 0.8, B 0.5, A 0.4, M 0.3).
const RECOVER := [1.5, 1.4, 1.3, 1.2, 1.1, 1.05, 1.0, 0.95, 0.9, 0.85, 0.8, 0.55, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.22, 0.2, 0.18]
## How much of a held burst's climb the hand leans against (an automatic cycles faster than anyone can react, so it
## is held against, not corrected shot by shot).
const COUNTER := [0.0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, 0.64, 0.68, 0.72, 0.75, 0.78, 0.81, 0.83, 0.85]
## The chance a shot is flinched: the body braces for the bang and pushes the muzzle down as the trigger breaks.
## (In a 1956 Army study flinching was about a third of what separated trainees' scores.)
const FLINCH := [0.35, 0.3, 0.26, 0.22, 0.19, 0.16, 0.13, 0.11, 0.09, 0.075, 0.06, 0.05, 0.04, 0.03, 0.025, 0.02, 0.015, 0.01, 0.007, 0.005, 0.003]
## How long a breath can be held behind the sights (s): 3 for the green, the ten of the Marine Corps' manual at the top.
const BREATH := [3.0, 3.4, 3.7, 4.1, 4.4, 4.8, 5.1, 5.5, 5.8, 6.2, 6.5, 6.9, 7.2, 7.6, 7.9, 8.3, 8.6, 9.0, 9.3, 9.7, 10.0]

## What a gun can do from a vice, with the rounds it is given: a bolt rifle under a third of a minute of angle, a
## service carbine two or three, a 9mm pistol near twenty (Ransom Rest, 25 yd). A shotgun's is where its
## pattern goes; PELLETS is how the pattern opens round that.
const MECH := {"sniper": 0.06, "carbine": 0.13, "machine_gun": 0.25, "lmg": 0.35, "smg": 0.35, "minigun": 0.6,
	"pistol": 0.8, "revolver": 0.9, "pistol9": 1.3, "hand_cannon": 1.0, "shotgun": 0.6, "autoshotgun": 0.6,
	"rocket": 1.5, "flamer": 0.0}
## Buckshot opens about 21 to 33 mrad across from a plain bore at 25 yd: a pellet's own wander about it.
const PELLETS := {"shotgun": 7.0, "autoshotgun": 8.0, "hand_cannon": 11.0}
## How a gun holds in the hands next to a service rifle (or a service pistol): weight, balance, stock, sights.
const HANDLE := {"sniper": 0.95, "carbine": 1.0, "machine_gun": 1.0, "smg": 1.05, "shotgun": 1.1, "autoshotgun": 1.1,
	"lmg": 1.25, "minigun": 1.5, "rocket": 1.3, "flamer": 1.0, "pistol": 1.0, "revolver": 1.1, "pistol9": 1.15, "hand_cannon": 1.2}
## The trigger: a light match trigger spoils less than a long heavy pull (a revolver's double action, 8 to 12 lb).
const TRIGGER := {"sniper": 0.6, "carbine": 0.8, "machine_gun": 0.8, "lmg": 0.8, "smg": 0.85, "minigun": 0.5, "rocket": 1.0,
	"shotgun": 0.9, "autoshotgun": 0.9, "flamer": 1.0, "pistol": 1.0, "pistol9": 1.0, "revolver": 1.5, "hand_cannon": 1.3}
## How loud and hard a gun is to the one firing it: more makes the body brace for it (flinch).
const LOUD := {"revolver": 1.6, "hand_cannon": 1.6, "shotgun": 1.5, "autoshotgun": 1.4, "sniper": 1.5, "rocket": 1.2,
	"pistol": 1.0, "pistol9": 0.9, "lmg": 0.9, "machine_gun": 0.6, "carbine": 0.7, "smg": 0.5, "minigun": 0.3, "flamer": 0.0}
## What a shot does to the sights, in mrad: [up, to the side, how slowly a hand brings it back]. A .454 leaps
## five times higher than a 9mm, a 12-gauge kicks with 30 joules against an assault rifle's 6 or 7, and a stocked
## 9mm carbine barely moves. Raw muzzle figures; VIEW_SHARE is how much of it the eye behind the sights sees.
## (0.52, the systems review W2: the Pistol is the Glock 17 its calibre row, its model and its rounds say, so it
## kicks as a 9 mm does, a fifth of the .454, and not as the .45 it had been given.) (The minigun's and the belt
## gun's are guesses: no one fires a rotary gun from the arms, and a belt gun's figure is for its bipod; from the shoulder both are set to be a fight, as the bible has it.)
const KICK := {"shotgun": [70.0, 10.0, 1.3], "autoshotgun": [55.0, 8.0, 1.0], "smg": [8.0, 3.0, 0.5],
	"machine_gun": [12.0, 3.0, 0.6], "lmg": [20.0, 5.0, 0.8], "sniper": [45.0, 5.0, 1.2], "carbine": [25.0, 4.0, 0.8],
	"pistol": [50.0, 8.0, 1.0], "pistol9": [18.0, 8.0, 1.0], "revolver": [250.0, 20.0, 1.8], "hand_cannon": [160.0, 18.0, 1.6],
	"minigun": [12.0, 4.0, 0.3], "rocket": [10.0, 4.0, 1.0], "flamer": [0.0, 0.0, 1.0]}
const VIEW_SHARE := {"long": 0.6, "hand": 0.35}

## Of the hand's error, how much is in the trigger and the last instant (the rest is the sway that is seen).
const TRIGGER_SHARE := {"long": 0.45, "hand": 0.6}
## From the hip nothing is aimed: a cone of its own, 30 mrad for a green hand down to 10 (a handgun 40 to 12).
const HIP := {"long": [30.0, 10.0], "hand": [40.0, 12.0]}

## The body (P): how much of the hand's error each way of holding leaves. Standing is 1; kneeling 0.7; a gun rested
## on a wall or a crate 0.6 down to a bench's 0.2, a grip-pod's legs 0.3; walking 2.5 and running 6. (The order is
## the Army's; the sizes are our estimates, since no study measures them.)
const KNEEL := {"long": 0.7, "hand": 0.8}
const RESTED := {"long": 0.4, "hand": 0.55}
const PODDED := {"long": 0.3, "hand": 0.45}
const LEANING := 1.1
const WALKING := 2.5
const RUNNING := 6.0

## Technique (0.45): what a practised hand does with the same gun and the same ground. The share of a steadier
## position's help a hand gets (a green hand half, kneeling on the wrong knee and resting the barrel, not the
## fore-end); how much of the kick the grip and stance soak (a green hand's loose grip and upright stance take
## none; a practised one, thumbs forward or a stock pulled in and leaning into the gun, takes up to 40%, a
## handgun's grip a little more since there it is everything); and how far a string of automatic fire scatters past
## the climb (2 times at first for a green hand who fights the gun, 0.6 for a master).
static func technique(rank: int) -> float:
	return lerpf(0.5, 1.0, float(clampi(rank, 0, 20)) / 20.0)


static func grip(rank: int, c: String) -> float:
	return 1.0 - (0.45 if c == "hand" else 0.4) * float(clampi(rank, 0, 20)) / 20.0


static func scatter(rank: int) -> float:
	return lerpf(3.0, 0.6, float(clampi(rank, 0, 20)) / 20.0)


## On full auto the gun bucks about in the hands round by round, a random walk the shots go with, as a share of
## the gun's kick: 0.8 of it for a hand that has never fired, 0.1 at the top. A green hand cannot hold an
## automatic on a man past a few metres; the Army found most soldiers' automatic fire from the shoulder wasted
## beyond about 50 m, which is why its rifles fire bursts of three.
static func buck(rank: int) -> float:
	return lerpf(0.8, 0.1, float(clampi(rank, 0, 20)) / 20.0)


## Nerves: S = 1 + L * k(rank). L is 0 calm, 0.5 with foes about, 1 with one close, 1.5 hurt just now. (A real
## gunfight with rounds coming back is about 3; the forms of the waste are not shooting, so we stop at 1.5.)
## A green hand's error grows near three times with a foe on top of them; a tier-one hand's barely moves.
static func nerves_k(rank: int) -> float:
	return 1.6 * pow(1.0 - float(rank) / 20.0, 1.5) + 0.15


## Long gun or handgun: the hand's figures differ by about 2.5 times.
static func cls(g: String) -> String:
	return "hand" if str(ArmsDB.GUNS.get(g, {}).get("slot", "primary")) == "secondary" else "long"


static func at(table: Array, rank: int) -> float:
	return float(table[clampi(rank, 0, table.size() - 1)])


## The hand's whole error for this kind of gun at this rank, stood up (mrad).
static func hand_sigma(g: String, rank: int) -> float:
	return at(HAND if cls(g) == "hand" else LONG, rank) * float(HANDLE.get(ArmsDB.look(g), 1.0))


## The share of it in the trigger (the cone) and in the sway (seen).
static func trigger_sigma(g: String, rank: int) -> float:
	return hand_sigma(g, rank) * float(TRIGGER_SHARE[cls(g)]) * float(TRIGGER.get(ArmsDB.look(g), 1.0))


static func sway_sigma(g: String, rank: int) -> float:
	var t := float(TRIGGER_SHARE[cls(g)])
	return hand_sigma(g, rank) * sqrt(1.0 - t * t)


static func hip_sigma(g: String, rank: int) -> float:
	var h: Array = HIP[cls(g)]
	return lerpf(float(h[0]), float(h[1]), float(clampi(rank, 0, 20)) / 20.0)


## The chance a torso (a 25 cm circle) is struck at range d (m) with a cone of sigma mrad: the Rayleigh law.
## (For the tests and the wiki's table.)
static func hit_chance(sigma_mrad: float, d: float, radius := 0.25) -> float:
	var s := sigma_mrad * 0.001 * d
	if s <= 0.0:
		return 1.0
	return 1.0 - exp(-radius * radius / (2.0 * s * s))
