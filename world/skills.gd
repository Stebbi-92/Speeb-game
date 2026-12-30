class_name WSkills
extends RefCounted
## What a survivor learns in the waste: experience, levels, and five trees of skills.
##
## Experience comes from the work of the waste: forms slain, tasks done, beacons lit, places found,
## nights lived through. Each level brings one point to spend. A skill has ranks; the deeper skills
## of a tree open only once enough points are spent in that tree. Everything here belongs to the
## character, so in a fellowship each survivor grows on their own.

signal changed

## Raised from 30 so levelling still pays on the Far Shores, and from 42 (0.43) so it pays to the end of the road.
## At about 1,750 experience an hour at home (2,600 in the far lands, where kills teach most), level 30 comes near
## hour 61. From level 26 each level costs only a little more than the last (need), so the levels never drift more
## than about four and a half hours apart: level 42 near hour 100, and level 50 near hour 128, the end of the road.
## (Before 0.43 the curve rose to the cap at 42 and the last levels came five hours apart.)
const MAX_LEVEL := 50
## The late skills (one in each tree) open only from this level on, as well as by points in the tree.
const LATE_LEVEL := 31

## Each tree: its name, a line about it, and its skills in order. "tier" is how many points must
## already be spent in the tree before the skill can be learned.
const TREES := {
	"survival": {"name": "Survival", "text": "The body's stubbornness. To live another day.", "skills": ["hardy", "mending", "light_step", "deep_pockets", "second_wind", "far_walker"]},
	"arms": {"name": "Arms", "text": "The gun and the hand that holds it.", "skills": ["steady_hand", "quick_hands", "bandolier", "grim_harvest", "ward", "old_hand"]},
	"craft": {"name": "Craft", "text": "Hands that make something of the ruin.", "skills": ["scavenger", "thrift", "haggler", "mason", "tinker", "far_wright"]},
	"faith": {"name": "Faith", "text": "What the beacons ask of those who keep them.", "skills": ["vigil_keeper", "grace", "pilgrim", "witness", "last_light", "renowned"]},
	# 0.43: one skill for each kind of gun (KINDS), so a point spent on the gun-work is spent on the guns you carry
	"gunwork": {"name": "Gun-work", "text": "Each kind of gun asks its own hand.", "skills": ["sidearm", "scattergun", "marksman", "steady_bursts", "strong_back", "sapper"]},
}

const SKILLS := {
	# Survival
	"hardy": {"name": "Hardy", "ranks": 3, "tier": 0, "text": "+10 most health for each rank."},
	"mending": {"name": "Mending", "ranks": 3, "tier": 0, "text": "Wounds close 35% faster for each rank."},
	"light_step": {"name": "Light Step", "ranks": 2, "tier": 2, "text": "Walk and run 5% faster for each rank."},
	"deep_pockets": {"name": "Deep Pockets", "ranks": 2, "tier": 4, "text": "Four more places in your pack for each rank."},
	"second_wind": {"name": "Second Wind", "ranks": 1, "tier": 7, "text": "Once a day, a blow that would fell you leaves you standing with a third of your health."},
	# Arms
	"steady_hand": {"name": "Steady Hand", "ranks": 3, "tier": 0, "text": "Guns kick 10% less and your shots strike 4% harder for each rank."},
	"quick_hands": {"name": "Quick Hands", "ranks": 2, "tier": 0, "text": "Load shells 15% faster for each rank."},
	"bandolier": {"name": "Bandolier", "ranks": 2, "tier": 2, "text": "Carry 100 more shells for each rank."},
	"grim_harvest": {"name": "Grim Harvest", "ranks": 2, "tier": 4, "text": "The fallen leave something behind more often."},
	"ward": {"name": "Ward", "ranks": 3, "tier": 7, "text": "Take 6% less harm for each rank."},
	# Craft
	"scavenger": {"name": "Scavenger", "ranks": 3, "tier": 0, "text": "Take 20% more from every rock, tree and heap for each rank."},
	"thrift": {"name": "Thrift", "ranks": 3, "tier": 0, "text": "Making and building cost 12% less for each rank."},
	"haggler": {"name": "Haggler", "ranks": 3, "tier": 2, "text": "Buy 6% cheaper and sell 10% dearer for each rank."},
	"mason": {"name": "Mason", "ranks": 2, "tier": 4, "text": "What you build stands 30% stronger for each rank."},
	"tinker": {"name": "Tinker", "ranks": 1, "tier": 7, "text": "Bandages, shells and oil come out of the making one more at a time."},
	# Faith
	"vigil_keeper": {"name": "Vigil Keeper", "ranks": 2, "tier": 0, "text": "A new flame holds 15% sooner for each rank."},
	"grace": {"name": "Grace of the Flame", "ranks": 2, "tier": 0, "text": "By fires and in settlements, wounds close twice as fast again for each rank."},
	"pilgrim": {"name": "Pilgrim", "ranks": 2, "tier": 2, "text": "10% more experience from everything for each rank."},
	"witness": {"name": "Witness", "ranks": 1, "tier": 4, "text": "Enemies within 40 metres show on your compass at night."},
	"last_light": {"name": "Last Light", "ranks": 1, "tier": 7, "text": "Within sight of a burning beacon, enemy attacks do half harm."},
	# The late skills: open from level 31, for the Far Shores
	"far_walker": {"name": "Far Walker", "ranks": 2, "tier": 7, "level": LATE_LEVEL, "text": "+15 most health, and you hunger and tire 8% slower, for each rank."},
	"old_hand": {"name": "Old Hand", "ranks": 2, "tier": 7, "level": LATE_LEVEL, "text": "Your shots and blows strike 5% harder and you load 8% faster, for each rank."},
	"far_wright": {"name": "Far Wright", "ranks": 2, "tier": 7, "level": LATE_LEVEL, "text": "What you build stands 15% stronger, and making costs 6% less, for each rank."},
	"renowned": {"name": "Renowned", "ranks": 2, "tier": 5, "level": LATE_LEVEL, "text": "Renown comes 25% faster for each rank."},
	# Gun-work (0.43): each works only with its own kind of gun (KINDS), and all are open from the start, since which
	# guns a pilgrim carries is their own choice; what they do is in gunwork()
	"sidearm": {"name": "Sidearm", "ranks": 3, "tier": 0, "kind": "pistols", "text": "Pistols come up to the eye 15% quicker and strike 5% harder for each rank."},
	"scattergun": {"name": "Scattergun", "ranks": 3, "tier": 0, "kind": "shotguns", "text": "Shotgun pellets fly 8% tighter and shells go in 10% quicker for each rank."},
	"marksman": {"name": "Marksman", "ranks": 3, "tier": 0, "kind": "rifles", "text": "Rifles kick 8% less and strike 5% harder for each rank."},
	"steady_bursts": {"name": "Steady Bursts", "ranks": 3, "tier": 0, "kind": "automatics", "text": "The SMG and machine gun kick 10% less and load 8% quicker for each rank."},
	"strong_back": {"name": "Strong Back", "ranks": 3, "tier": 0, "kind": "heavy", "text": "The belt gun and minigun kick 12% less and load 10% quicker for each rank."},
	"sapper": {"name": "Sapper", "ranks": 3, "tier": 0, "kind": "launchers", "text": "Rockets and flame strike 6% harder and load 10% quicker for each rank."},
}

## Experience for each deed.
const XP := {
	"kill": 6, "kill_elite": 30, "kill_boss": 400, "assist": 2, "gather": 1, "make": 3, "build": 2,
	"step": 30, "step_main": 60, "quest": 80, "beacon": 250, "dawn": 60,
	"settlement": 50, "ruin": 25, "biome": 20, "rumour": 10, "survey": 60, "festival": 120,
}

var xp := 0
var level := 1
var points := 0
var ranks := {}
var second_wind_day := -1
## Beacon boons: one is chosen each time a beacon is kindled, and kept for good.
const BOONS := {
	"fleet": {"name": "Fleet Foot", "text": "You walk and run 8% faster."},
	"deep_breath": {"name": "Deep Breath", "text": "Your breath comes back 30% faster."},
	"iron_skin": {"name": "Iron Skin", "text": "You take 10% less harm."},
	"beacon_heart": {"name": "Beacon Heart", "text": "25 more health."},
	"sure_aim": {"name": "Sure Aim", "text": "Your guns and blades hit 10% harder."},
	"salvager": {"name": "Salvager", "text": "30% more from everything you gather."},
	# Boons that are new things to do, not numbers
	"rally": {"name": "Rallying Cry", "text": "Your whistle rallies the squad near you: breath back, and a burst of speed. Once a minute."},
	"second_relic": {"name": "Second Relic", "text": "Two spirit-cats may run with you at once."},
	"lantern": {"name": "Lantern-bearer", "text": "Your lit lantern keeps the dread off everyone near you."},
	"pack_cat": {"name": "Pack-Cat", "text": "With a cat of your own, it carries 8 places of your pack."},
	"quick_camp": {"name": "Quick Camp", "text": "Once a night, lay a campfire for nothing."},
	"deep_diver": {"name": "Deep Diver", "text": "Swimming costs half the breath: you stay under twice as long."},
}
var boons: Array = []        ## the boons chosen, kept for good
var boon_offer: Array = []   ## three boons offered by a kindled beacon, waiting to be chosen
var use := {}   ## practice with each gun and the blade: id -> points earned by using it
## Guns the hand has half forgotten after a fall (0.42, WFalls keeps the hours): each works one rank lower while here.
## The rank shown and the practice earned are not touched; only what the rank gives.
var rust := {}

## Names for how well a survivor knows a weapon, from first use to mastery.
const USE_RANKS := ["Green", "Used", "Practised", "Seasoned", "Skilled", "Hardened", "Veteran", "Expert", "Master", "Legend"]
const USE_MAX := 9


static func need(lv: int) -> int:
	## Experience to go from this level to the next: the old rising curve to level 26, then nearly level, so the late
	## levels come at an even pace rather than ever further apart (0.43).
	return int(round(90.0 * pow(mini(lv, LEVEL_EVEN), 1.35))) + LATE_STEP * maxi(0, lv - LEVEL_EVEN)


const LEVEL_EVEN := 26   ## from this level on, the curve rises only by LATE_STEP a level
const LATE_STEP := 100


func rank(id: String) -> int:
	return int(ranks.get(id, 0))


func spent_in(tree: String) -> int:
	var n := 0
	for s in TREES[tree].skills:
		n += rank(s)
	return n


func tree_of(id: String) -> String:
	for t in TREES:
		if id in TREES[t].skills:
			return t
	return ""


const MASTERED := "Mastered"
const NO_POINTS := "No points to spend"


## Why a skill cannot be learned now, or "" if it can.
func blocked(id: String) -> String:
	var s: Dictionary = SKILLS[id]
	if rank(id) >= int(s.ranks):
		return MASTERED
	var t := tree_of(id)
	if level < int(s.get("level", 0)):
		return "Opens at level %d" % int(s.level)
	if spent_in(t) < int(s.tier):
		return "Needs %d points in %s" % [int(s.tier), TREES[t].name]
	if points <= 0:
		return NO_POINTS
	return ""


func learn(id: String) -> bool:
	if not SKILLS.has(id) or blocked(id) != "":
		return false
	ranks[id] = rank(id) + 1
	points -= 1
	changed.emit()
	return true


## Adds experience. Returns how many levels were gained.
## Renown: past the last level, experience fills a bar of renown instead (about 9,000 a step). Out in the far
## lands (Quietglass, the Domes and the Far Shores) some of all experience fills it as well (FAR_RENOWN), at any
## level, and the first far town knows the name already (FAR_WELCOME), so the far towns know it long before the last level.
## Each step gives one reward to choose: a re-spec, a cosmetic, or a place in a trophy hall; from the second
## step on, the far rewards ("at": the renown they want) open one by one.
## Paced (0.37) so the far name (renown 2) comes with the first far trip, about hour 70, and the mantle (renown 8)
## about hour 110: the first far town gives two steps at once (FAR_WELCOME), and the far lands fill it faster.
const RENOWN_STEP := 9000
const FAR_RENOWN := 0.72   ## the share of experience earned in the far lands that also fills renown
const FAR_WELCOME := 18000   ## renown on first coming to a far town or camp: it has watched your fires
const RENOWN_REWARDS := {
	"respec": {"name": "A fresh start", "text": "Unlearn every skill and have all the points back to spend again."},
	"barding": {"name": "Barding of Renown", "text": "Red and gold barding for your cat."},
	"hall": {"name": "A trophy place", "text": "One more trophy may hang in the halls you tend (up to five)."},
	"title": {"name": "A far name", "at": 2, "once": true, "text": "The far towns call you Far-Walker, and their folk greet you by it. The name is yours to carry."},
	"far_friend": {"name": "Friend of the far towns", "at": 4, "once": true, "text": "Traders in the far towns sell to you a fifth cheaper."},
	"hearth_right": {"name": "Hearth-right", "at": 6, "once": true, "text": "In any far town you sleep as at an inn, and wake rested twice as long."},
	"mantle": {"name": "The Far-Walker's Mantle", "at": 8, "once": true, "text": "A cloak made for you in Hearthholm: warm as sheepskin, it turns a blow, keeps the cold off and tires you less."},
	# Past the mantle (0.40): for the base, the cat and the hall, and a gift for every step after
	"hearthstone": {"name": "The Keeper's Hearthstone", "at": 10, "once": true, "text": "Sigrun sends a stone from her own hearth for your base. What you build stands a fifth stronger, and by a fire you mend a third faster."},
	"cat_torc": {"name": "The Cat's Torc", "at": 12, "once": true, "text": "The riders of Stillwater send a torc of grey horn for your cat. It tires a third more slowly, and runs a tenth faster."},
	"far_trophy": {"name": "A Far Trophy", "at": 14, "once": true, "text": "The far towns send a trophy of their own for your hall: one more place in the halls you tend, and the powers hung there reach you at half strength, not a third."},
	"gift": {"name": "A gift from the towns", "text": "The towns that know your name send what they can spare: coin, and a storied fitting."},
}
const TITLE := "Far-Walker"
const HEARTH_BUILD := 1.2    ## the Keeper's Hearthstone: what you build stands a fifth stronger
const HEARTH_MEND := 1.33    ## ... and by a fire you mend a third faster
const TORC_BREATH := 0.67    ## the Cat's Torc: the cat tires a third more slowly
const TORC_PACE := 1.1       ## ... and sprints a tenth faster
var renown := 0
var renown_xp := 0
var renown_picks := 0      ## renown steps not yet turned into a reward
var rewards: Array = []    ## the rewards chosen ("hall" may be taken twice)


func has_reward(r: String) -> bool:
	return r in rewards


## How many trophies may hang in a hall this survivor tends: three, and up to five with renown.
func hall_places() -> int:
	return 3 + mini(2, rewards.count("hall")) + (1 if has_reward("far_trophy") else 0)


## Why a renown reward cannot be taken now, or "" if it can (renown steps aside).
func reward_why(r: String) -> String:
	if not RENOWN_REWARDS.has(r):
		return "Unknown"
	var rw: Dictionary = RENOWN_REWARDS[r]
	if (r == "barding" or rw.get("once", false)) and has_reward(r):
		return "Taken"
	if r == "hall" and rewards.count("hall") >= 2:
		return "Taken"
	if renown < int(rw.get("at", 0)):
		return "At renown %d" % int(rw.at)
	return ""


## The name the far towns give this survivor, or "".
func title() -> String:
	return TITLE if has_reward("title") else ""


func take_reward(r: String) -> bool:
	if renown_picks <= 0 or not RENOWN_REWARDS.has(r) or reward_why(r) != "":
		return false
	if r == "barding" and has_reward("barding"):
		return false
	if r == "hall" and rewards.count("hall") >= 2:
		return false
	renown_picks -= 1
	rewards.append(r)
	if r == "respec":
		respec()
	changed.emit()
	return true


## Every skill unlearned; the points come back.
func respec() -> void:
	var n := 0
	for k in ranks:
		n += int(ranks[k])
	ranks = {}
	points += n


## Fills the bar of renown; returns how many steps were made.
func gain_renown(amount: int) -> int:
	if amount <= 0:
		return 0
	renown_xp += int(round(amount * (1.0 + 0.1 * rank("pilgrim")) * (1.0 + 0.25 * rank("renowned"))))
	var steps := 0
	while renown_xp >= RENOWN_STEP:
		renown_xp -= RENOWN_STEP
		renown += 1
		renown_picks += 1
		steps += 1
	return steps


## far: earned in the far lands, where some of it fills renown as well (FAR_RENOWN).
func gain(amount: int, far := false) -> int:
	if amount <= 0:
		return 0
	if level >= MAX_LEVEL:
		gain_renown(amount)
		changed.emit()
		return 0
	if far:
		gain_renown(int(round(amount * FAR_RENOWN)))
	xp += int(round(amount * (1.0 + 0.1 * rank("pilgrim"))))
	var ups := 0
	while level < MAX_LEVEL and xp >= need(level):
		xp -= need(level)
		level += 1
		points += 1
		ups += 1
	if level >= MAX_LEVEL:
		xp = 0
	changed.emit()
	return ups


# ------------------------------------------------------------------ practice

## Points of practice to reach a rank with a weapon (a hit 1, a kill 5). Slowed in 0.43 so mastery is the long arc
## the bible asks for, not a few evenings: at about 270 points an hour with the gun you mostly carry, the first move
## (rank 3, about 360) comes in the first hour or two, the second (rank 6, about 2,700) near hour 10 of use, and
## Legend (rank 9, about 8,800) after some 30 hours with that one gun. Before 0.43 it was 25 x rank^1.7 (1,050 for
## Legend, three or four hours); practice saved under the old curve is moved onto this one at the same rank (PACE).
static func use_need(lv: int) -> int:
	return int(round(15.0 * pow(lv, 2.9)))


static func old_use_need(lv: int) -> int:
	return int(round(25.0 * pow(lv, 1.7)))


const PACE := 2   ## the practice curve a save was written with (none: before 0.43)


## Practice saved under an older curve, moved onto the new one at the same rank and the same way to the next.
static func repace(p: int, old: Callable, new: Callable, top: int) -> int:
	var lv := 0
	while lv < top and p >= int(old.call(lv + 1)):
		lv += 1
	if lv >= top:
		return int(new.call(top))
	var a: int = old.call(lv)
	var f := float(p - a) / float(int(old.call(lv + 1)) - a)
	var na: int = new.call(lv)
	return na + int(floor(f * float(int(new.call(lv + 1)) - na)))


func use_level(id: String) -> int:
	var p := int(use.get(id, 0))
	var lv := 0
	while lv < USE_MAX and p >= use_need(lv + 1):
		lv += 1
	return maxi(lv, 1) if id in STARTERS else lv


## How far to the next rank, 0 to 1.
func use_progress(id: String) -> float:
	var lv := use_level(id)
	if lv >= USE_MAX:
		return 1.0
	var a := use_need(lv)
	return clampf(float(int(use.get(id, 0)) - a) / float(use_need(lv + 1) - a), 0.0, 1.0)


## Practice from using a weapon. Returns true when it reaches a new rank.
func practise(id: String, n: int) -> bool:
	if n <= 0:
		return false
	var before := use_level(id)
	if WRules.sworn("vow_glass"):
		n *= 2   # the Vow of Glass: every weapon learns twice as fast
	use[id] = int(use.get(id, 0)) + n
	return use_level(id) > before


## Mastery of one weapon (0.40, docs: "weapon mastery and recoil map"): a Green hand has never fired one, and
## a Legend is a master of that one gun. By rank: the kick felt (climb, shake, pull, bloom and a heavy gun's heft),
## the fastest follow-up as a share of the gun's rate (semi, pump and bolt guns), the first shot's flinch (spread),
## the reload time, and how fast it comes up to the eye.
const MASTERY := {
	"kick":   [1.60, 1.45, 1.32, 1.20, 1.10, 1.00, 0.92, 0.85, 0.78, 0.72],
	"rate":   [1.80, 1.60, 1.45, 1.30, 1.20, 1.10, 1.05, 1.00, 1.00, 0.95],
	"flinch": [1.60, 1.45, 1.32, 1.20, 1.10, 1.00, 0.95, 0.90, 0.88, 0.85],
	"reload": [1.50, 1.40, 1.30, 1.20, 1.10, 1.00, 0.95, 0.90, 0.85, 0.80],
	"aim":    [0.70, 0.76, 0.82, 0.88, 0.94, 1.00, 1.06, 1.12, 1.18, 1.25],
	"burst":  [1.25, 1.20, 1.15, 1.10, 1.05, 1.00, 1.00, 1.00, 1.00, 1.00],   # a held burst's climb on top of the kick
}
## What each gun teaches the hand that keeps to it (0.41): three techniques, at ranks 3, 6 and 9, each [name, what
## it does]. What they do is in Arms (_learnt for those that change the gun's own figures; the rest where they act).
const TECHNIQUES := {
	"smg": [["Hip control", "shots from the hip go 20% truer"], ["Run and gun", "walking does not spoil your aim"],
		["Mag dump", "the first ten rounds of a burst barely climb"]],
	"machine_gun": [["Short bursts", "the climb settles twice as fast between bursts"], ["Tactical reload", "25% quicker with a round still in the chamber"],
		["Rock steady", "down the sights it climbs 30% less"]],
	"lmg": [["Brace", "crouched, its weight bucks 40% less"], ["Belt man", "a new belt goes in 30% quicker"],
		["Walking fire", "on the move, its weight bucks 30% less"]],
	"minigun": [["Spin control", "it spins up 30% quicker"], ["Lean into it", "it slows you half as much"], ["Sweep", "its weight bucks 35% less"]],
	"shotgun": [["Pump on the recoil", "10% quicker between shots"], ["Two at a time", "shells go in 30% quicker"],
		["Slam fire", "pumped as fast as the arm can go"]],
	"autoshotgun": [["Quad load", "shells go in 25% quicker"], ["Hold the line", "shots after the first kick 30% less"],
		["Double feed", "two shells go in at a time"]],
	"hand_cannon": [["Brace it", "20% less kick"], ["Snap reload", "35% quicker to load"], ["Both barrels", "hold fire to let both go at once"]],
	"carbine": [["Double tap", "a quick second shot kicks 30% less"], ["Natural point", "20% quicker to the eye"],
		["Rapid aimed fire", "15% quicker between shots than the gun was made for"]],
	"sniper": [["Stay on glass", "work the bolt without leaving the sights"], ["Breath control", "hold your breath half as long again"],
		["Fast bolt", "the bolt is worked 25% quicker"]],
	"pistol": [["Controlled pair", "a quick second shot kicks 40% less"], ["Speed reload", "30% quicker to load"], ["Gunslinger", "drawn half as quick again"]],
	"pistol9": [["Trigger control", "the first five rounds climb 25% less"], ["Two-hand grip", "it climbs 25% less"],
		["Ride the climb", "it wanders sideways half as much"]],
	"revolver": [["Speed loader", "30% quicker to load"], ["Roll with it", "the muzzle comes down twice as fast"],
		["Fan the hammer", "from the hip, 30% quicker between shots"]],
	"rocket": [["Quick load", "25% quicker to load"], ["Steady tube", "the sights sway 40% less"], ["Hot loader", "loaded in half the time"]],
	"flamer": [["Sweep", "the flame is 15% wider"], ["Fuel discipline", "a fifth less fuel"], ["Wall of fire", "it reaches 30% further"]],
}
const TECH_EVERY := 3


## How many of a gun's techniques this hand has learnt, 0 to 3.
func techs(id: String) -> int:
	return mini(hand_level(id) / TECH_EVERY, 3) if TECHNIQUES.has(id) else 0


## The rank the hand works at now: the rank earned, one lower while the gun is rusty after a fall (0.42).
func hand_level(id: String) -> int:
	return maxi(0, use_level(id) - (1 if rust.has(id) else 0))


## The two guns a pilgrim is cast out with: they have fired those before, a little.
const STARTERS := ["shotgun", "pistol"]


## What practice with a weapon gives (see MASTERY), and a little more harm as it is learned.
func use_bonus(id: String) -> Dictionary:
	var lv := hand_level(id)
	return {"dmg": 1.0 + 0.02 * lv, "kick": MASTERY.kick[lv], "reload": MASTERY.reload[lv], "aim": MASTERY.aim[lv],
		"spread": 1.0, "rate": MASTERY.rate[lv], "flinch": MASTERY.flinch[lv], "burst": MASTERY.burst[lv]}


# ------------------------------------------------------------------ the hand, kind by kind

## The hand with each kind of gun (0.43; before, one gun skill grew from every gun at once and was full within a few
## evenings). A new hand's shots wander wide and the sights sway; shooting a kind steadies it for every gun of that
## kind, and a quarter of all other shooting carries over (CARRY), since a steady hand is a steady hand.
## Twenty ranks since 0.44 (nine before), on a longer climb: each rank steadies the shots and sights a little, and
## every fifth rank gives that kind a small lasting gift (KIND_GIFTS), between the guns' own moves at 3, 6 and 9.
## Every gun is of one kind; the blade has its own practice.
const KINDS := {
	"pistols": {"name": "Pistols", "guns": ["pistol", "pistol9", "revolver"]},
	"shotguns": {"name": "Shotguns", "guns": ["shotgun", "autoshotgun", "hand_cannon"]},
	"rifles": {"name": "Rifles", "guns": ["carbine", "sniper"]},
	"automatics": {"name": "Automatics", "guns": ["smg", "machine_gun"]},
	"heavy": {"name": "Heavy guns", "guns": ["lmg", "minigun"]},
	"launchers": {"name": "Rockets and flame", "guns": ["rocket", "flamer"]},
}
const CARRY := 0.25
const SHOT_RANKS := ["Unsteady", "Raw", "Shaky", "Learning", "Fair", "Settling", "Steady", "Firm", "Sure", "Calm",
	"Keen", "Trained", "Sharp", "Honed", "Exact", "True", "Deadeye", "Cold-eyed", "Peerless", "Flawless", "Unerring"]
const SHOT_MAX := 20
## What every fifth rank with a kind gives every gun of that kind, for good: [rank, name, what it does, the figure
## it changes, by how much]. Small on purpose: the guns' own moves are the big steps.
const KIND_GIFTS := [
	[5, "Sure loader", "loads 5% quicker", "reload", 0.95],
	[10, "Quick to the eye", "comes up to the eye 8% quicker", "aim", 1.08],
	[15, "Soft shoulder", "kicks 6% less", "kick", 0.94],
	[20, "Last finger", "strikes 5% harder", "dmg", 1.05],
]
## (0.45) How far the hand wanders at each rank is real now, in Marksman: about twelve times as far for a hand that
## has never fired as for an Olympic one, with long guns and handguns apart.


## The kind a gun is, or "" (the blade, a thrown thing).
static func kind_of(gun: String) -> String:
	for k in KINDS:
		if gun in KINDS[k].guns:
			return k
	return ""


## Practice to reach a rank with a kind (0.44: twenty ranks, a longer climb). At about 300 points an hour (the gun
## mostly carried and a quarter of the rest), the first ranks come within the first hour, rank 5 after about 3 hours,
## rank 10 near 16, rank 15 near 42 and Unerring after some 80 hours with that kind: the whole road, not half of it.
static func shot_need(lv: int) -> int:
	return int(round(20.0 * pow(lv, 2.38)))

## A save from before 0.44 is ranked on this curve from the practice it has, as Stefan asked: its points are now a
## smaller share of a longer climb, so a hand may read lower than it did (a rank of 6 of 9 at about 3,600 points is
## now 8 of 20). Nothing is stored for a kind, so there is nothing to move.


## (0.52, the systems review P1) Every pilgrim has fired the guns they set out with: the kinds of the starting kit
## (the pump gun and the pistol) begin at Learning, rank 3, "a casual owner" in the research's ladder, and not at
## Unsteady. The climb to Unerring is as long as before; only its first hour is given.
const START_HANDS := {"pistols": 3, "shotguns": 3}

## Points toward a kind: its own guns' practice, and a quarter of every other gun's (never under the starting hand).
func shot_points(kind: String) -> int:
	var own := 0
	var other := 0
	for k in use:
		if not ArmsDB.GUNS.has(k):
			continue
		if kind_of(k) == kind:
			own += int(use[k])
		else:
			other += int(use[k])
	return maxi(own + int(round(other * CARRY)), shot_need(int(START_HANDS.get(kind, 0))))


## The rank with a kind of gun (or with the kind of the gun named).
func shot_level(kind: String) -> int:
	if not KINDS.has(kind):
		kind = kind_of(kind)
	if kind == "":
		return SHOT_MAX
	var p := shot_points(kind)
	var lv := 0
	while lv < SHOT_MAX and p >= shot_need(lv + 1):
		lv += 1
	return lv


func shot_progress(kind: String) -> float:
	if not KINDS.has(kind):
		kind = kind_of(kind)
	var lv := shot_level(kind)
	if lv >= SHOT_MAX:
		return 1.0
	var a := shot_need(lv)
	return clampf(float(shot_points(kind) - a) / float(shot_need(lv + 1) - a), 0.0, 1.0)


## The kinds this survivor has shot with (or carries as a starter), best known first.
func shot_kinds() -> Array:
	var out: Array = []
	for k in KINDS:
		var used := false
		for g in KINDS[k].guns:
			if int(use.get(g, 0)) > 0 or g in STARTERS:
				used = true
		if used:
			out.append(k)
	out.sort_custom(func(a, b): return shot_points(a) > shot_points(b))
	return out


## What the fifth-rank gifts give a gun (1 is unchanged): reload time, aim speed, kick and harm.
func kind_gifts(gun: String) -> Dictionary:
	var out := {"reload": 1.0, "aim": 1.0, "kick": 1.0, "dmg": 1.0}
	var kind := kind_of(gun)
	if kind == "":
		return out
	var lv := shot_level(kind)
	for gf in KIND_GIFTS:
		if lv >= int(gf[0]):
			out[gf[3]] = float(out[gf[3]]) * float(gf[4])
	return out


## The gift a kind's rank brings, or [] (every fifth rank has one).
static func kind_gift_at(lv: int) -> Array:
	for gf in KIND_GIFTS:
		if int(gf[0]) == lv:
			return gf
	return []


## How much wider than a master's the shots wander at this rank (1 at the top).
static func shot_spread(lv: int, kind := "") -> float:
	var t: Array = Marksman.HAND if kind == "pistols" else Marksman.LONG
	return Marksman.at(t, lv) / Marksman.at(t, SHOT_MAX)


static func shot_sway(lv: int, kind := "") -> float:
	return shot_spread(lv, kind)


static func shot_text(lv: int, kind := "") -> String:
	var nm: String = str(KINDS[kind].name).to_lower() if KINDS.has(kind) else "guns"
	if lv >= SHOT_MAX:
		return "With %s, your shots go where you aim." % nm
	return "With %s, your hand wanders %s times as far as it will. Shoot them to steady it." % [nm, String.num(snappedf(shot_spread(lv, kind), 0.1))]


## What the Gun-work skills give the gun named (1 is unchanged): harm, kick, reload time, spread and aim speed.
func gunwork(gun: String) -> Dictionary:
	var out := {"dmg": 1.0, "kick": 1.0, "reload": 1.0, "spread": 1.0, "aim": 1.0}
	match kind_of(gun):
		"pistols":
			out.aim = 1.0 + 0.15 * rank("sidearm")
			out.dmg = 1.0 + 0.05 * rank("sidearm")
		"shotguns":
			out.spread = 1.0 - 0.08 * rank("scattergun")
			out.reload = 1.0 - 0.1 * rank("scattergun")
		"rifles":
			out.kick = 1.0 - 0.08 * rank("marksman")
			out.dmg = 1.0 + 0.05 * rank("marksman")
		"automatics":
			out.kick = 1.0 - 0.1 * rank("steady_bursts")
			out.reload = 1.0 - 0.08 * rank("steady_bursts")
		"heavy":
			out.kick = 1.0 - 0.12 * rank("strong_back")
			out.reload = 1.0 - 0.1 * rank("strong_back")
		"launchers":
			out.dmg = 1.0 + 0.06 * rank("sapper")
			out.reload = 1.0 - 0.1 * rank("sapper")
	return out


static func use_text(lv: int, id := "") -> String:
	if id == "blade":
		return "+%d%% harm" % (2 * lv) if lv > 0 else "No bonus yet. Use it to get better with it."
	var k := int(round((float(MASTERY.kick[lv]) - 1.0) * 100.0))
	var r := int(round((float(MASTERY.reload[lv]) - 1.0) * 100.0))
	var says: Array = []
	if lv > 0:
		says.append("+%d%% harm" % (2 * lv))
	if k != 0:
		says.append("%d%% %s kick" % [absi(k), "more" if k > 0 else "less"])
	if r != 0:
		says.append("%d%% %s loading" % [absi(r), "slower" if r > 0 else "quicker"])
	return ", ".join(says)


# ------------------------------------------------------------------ what the skills do

func has_boon(id: String) -> bool:
	return id in boons


## Whether this survivor has a cat of their own (the Pack-Cat boon carries in it).
func _has_cat() -> bool:
	var lv = Game.main.level if Game.main else null
	return lv != null and lv.get("cat") != null


## Three boons not yet held, to be chosen from (fewer once nearly all are taken).
func roll_boons(rr: RandomNumberGenerator) -> Array:
	var left: Array = []
	for k in BOONS:
		if not k in boons:
			left.append(k)
	var out: Array = []
	while out.size() < 3 and not left.is_empty():
		out.append(left.pop_at(rr.randi_range(0, left.size() - 1)))
	return out


func take_boon(id: String) -> bool:
	if not id in boon_offer or id in boons:
		return false
	boons.append(id)
	boon_offer = []
	changed.emit()
	return true


func breath_mult() -> float:
	return 1.3 if has_boon("deep_breath") else 1.0


func health_max() -> float:
	return 100.0 + 10.0 * rank("hardy") + 15.0 * rank("far_walker") + (25.0 if has_boon("beacon_heart") else 0.0)


## What the Far Walker takes off hunger and weariness (1 is unchanged).
func wear_mult() -> float:
	return 1.0 - 0.08 * rank("far_walker")


func regen_mult(by_fire: bool) -> float:
	var m := 1.0 + 0.35 * rank("mending")
	if by_fire:
		m *= (1.0 + rank("grace")) * (HEARTH_MEND if has_reward("hearthstone") else 1.0)
	return m


func speed_mult() -> float:
	return (1.0 + 0.05 * rank("light_step")) * (1.08 if has_boon("fleet") else 1.0)


func pack_size() -> int:
	return 24 + 4 * rank("deep_pockets") + (8 if has_boon("pack_cat") and _has_cat() else 0)


func damage_mult() -> float:
	return (1.0 + 0.04 * rank("steady_hand")) * (1.0 + 0.05 * rank("old_hand")) * (1.1 if has_boon("sure_aim") else 1.0)


## Steady Hand (0.40): the kick a gun gives, held down by a practised grip; with every gun.
func kick_mult() -> float:
	return 1.0 - 0.1 * rank("steady_hand")


func reload_mult() -> float:
	return (1.0 - 0.15 * rank("quick_hands")) * (1.0 - 0.08 * rank("old_hand"))


func reserve_max() -> int:
	return 400 + 100 * rank("bandolier") + 0


func harm_mult() -> float:
	return (1.0 - 0.06 * rank("ward")) * (0.9 if has_boon("iron_skin") else 1.0)


func drop_bonus() -> float:
	return 0.08 * rank("grim_harvest")


func gather_mult() -> float:
	return (1.0 + 0.2 * rank("scavenger")) * (1.3 if has_boon("salvager") else 1.0)


## A recipe or building cost, lightened by Thrift. Nothing ever costs less than one of each.
func cost(c: Dictionary) -> Dictionary:
	var r := rank("thrift")
	var fw := rank("far_wright")
	if r == 0 and fw == 0:
		return c
	var out := {}
	for k in c:
		out[k] = maxi(1, int(ceil(int(c[k]) * (1.0 - 0.12 * r) * (1.0 - 0.06 * fw))))
	return out


func buy_mult() -> float:
	return (1.0 - 0.06 * rank("haggler")) * 1.0


func sell_mult() -> float:
	return (1.0 + 0.1 * rank("haggler")) * 1.0 * (0.5 if WRules.sworn("vow_tithe") else 1.0)


func build_hp_mult() -> float:
	return (1.0 + 0.3 * rank("mason")) * (1.0 + 0.15 * rank("far_wright")) * (HEARTH_BUILD if has_reward("hearthstone") else 1.0)


func make_bonus(id: String) -> int:
	return 1 if rank("tinker") > 0 and id in ["bandage", "shells", "rounds", "rifle", "beacon_oil"] else 0


func vigil_mult() -> float:
	return 1.0 - 0.15 * rank("vigil_keeper")


# ------------------------------------------------------------------ keeping

func to_data() -> Dictionary:
	return {"xp": xp, "level": level, "points": points, "ranks": ranks, "sw": second_wind_day, "use": use, "boons": boons, "offer": boon_offer,
		"renown": renown, "rxp": renown_xp, "picks": renown_picks, "rewards": rewards, "pace": PACE}


func from_data(d) -> void:
	if not d is Dictionary:
		return
	xp = int(d.get("xp", 0))
	level = clampi(int(d.get("level", 1)), 1, MAX_LEVEL)
	renown = maxi(0, int(d.get("renown", 0)))
	renown_xp = clampi(int(d.get("rxp", 0)), 0, RENOWN_STEP)
	renown_picks = clampi(int(d.get("picks", 0)), 0, renown)
	rewards = []
	for r in d.get("rewards", []):
		if RENOWN_REWARDS.has(str(r)):
			rewards.append(str(r))
	points = maxi(0, int(d.get("points", 0)))
	ranks = {}
	var r = d.get("ranks", {})
	if r is Dictionary:
		for k in r:
			if SKILLS.has(k):
				ranks[k] = clampi(int(r[k]), 0, int(SKILLS[k].ranks))
	second_wind_day = int(d.get("sw", -1))
	boons = []
	for b in d.get("boons", []):
		if BOONS.has(str(b)) and not str(b) in boons:
			boons.append(str(b))
	boon_offer = []
	for b in d.get("offer", []):
		if BOONS.has(str(b)):
			boon_offer.append(str(b))
	use = {}
	var u = d.get("use", {})
	var old := int(d.get("pace", 1)) < PACE   # written before 0.43: each weapon keeps the rank it had earned
	if u is Dictionary:
		for k in u:
			var p := maxi(0, int(u[k]))
			use[str(k)] = repace(p, old_use_need, use_need, USE_MAX) if old and p > 0 else p
	changed.emit()
