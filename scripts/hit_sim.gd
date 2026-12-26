class_name HitSim
extends RefCounted
## The code-made bullet impacts' table, written by tools/bake_impacts.py from the model (tools/impactsynth.py,
## docs/gunshot_acoustics.md): do not edit by hand, run the tool. For each surface and class of round: L1, the
## hit's peak dB SPL at 1 m; far_extra, what the air and ground take beyond spreading at FAR m; E, the reference
## round's energy (J). Takes gs_hit_<surface>_<class>_1..2 (heard close) and _far are played by GunSim.vol.

const NEAR := 3.0
const FAR := 150.0
const RICO_L1 := 107.6
const HITS := {
	"armour_b": {"L1": 149.1, "far_extra": 9.6, "E": 233},
	"armour_l": {"L1": 149.5, "far_extra": 9.3, "E": 3305},
	"armour_m": {"L1": 144.7, "far_extra": 10.3, "E": 1406},
	"armour_s": {"L1": 147.4, "far_extra": 9.6, "E": 500},
	"bone_b": {"L1": 133.6, "far_extra": 5.8, "E": 233},
	"bone_l": {"L1": 140.3, "far_extra": 10.2, "E": 3305},
	"bone_m": {"L1": 136.2, "far_extra": 10.8, "E": 1406},
	"bone_s": {"L1": 129.8, "far_extra": 11.6, "E": 500},
	"earth_b": {"L1": 131.8, "far_extra": 9.3, "E": 233},
	"earth_l": {"L1": 128.7, "far_extra": 4.8, "E": 3305},
	"earth_m": {"L1": 126.2, "far_extra": 6.3, "E": 1406},
	"earth_s": {"L1": 125.3, "far_extra": 10.4, "E": 500},
	"flesh_b": {"L1": 135.0, "far_extra": 10.9, "E": 233},
	"flesh_l": {"L1": 138.2, "far_extra": 2.2, "E": 3305},
	"flesh_m": {"L1": 136.4, "far_extra": 5.1, "E": 1406},
	"flesh_s": {"L1": 125.5, "far_extra": 7.5, "E": 500},
	"glass_b": {"L1": 157.8, "far_extra": 9.2, "E": 233},
	"glass_l": {"L1": 145.6, "far_extra": 7.4, "E": 3305},
	"glass_m": {"L1": 140.5, "far_extra": 8.4, "E": 1406},
	"glass_s": {"L1": 148.8, "far_extra": 6.7, "E": 500},
	"iron_b": {"L1": 150.7, "far_extra": 7.4, "E": 233},
	"iron_l": {"L1": 147.9, "far_extra": 6.9, "E": 3305},
	"iron_m": {"L1": 143.0, "far_extra": 7.6, "E": 1406},
	"iron_s": {"L1": 144.9, "far_extra": 7.0, "E": 500},
	"shell_b": {"L1": 137.1, "far_extra": 10.2, "E": 233},
	"shell_l": {"L1": 140.3, "far_extra": 7.7, "E": 3305},
	"shell_m": {"L1": 136.2, "far_extra": 8.4, "E": 1406},
	"shell_s": {"L1": 130.1, "far_extra": 12.3, "E": 500},
	"stone_b": {"L1": 137.1, "far_extra": 6.3, "E": 233},
	"stone_l": {"L1": 142.7, "far_extra": 9.8, "E": 3305},
	"stone_m": {"L1": 138.7, "far_extra": 9.8, "E": 1406},
	"stone_s": {"L1": 133.4, "far_extra": 9.5, "E": 500},
	"water_b": {"L1": 137.1, "far_extra": 9.5, "E": 233},
	"water_l": {"L1": 136.6, "far_extra": 5.6, "E": 3305},
	"water_m": {"L1": 134.1, "far_extra": 7.3, "E": 1406},
	"water_s": {"L1": 134.3, "far_extra": 10.6, "E": 500},
	"wood_b": {"L1": 136.9, "far_extra": 4.7, "E": 233},
	"wood_l": {"L1": 138.3, "far_extra": 12.8, "E": 3305},
	"wood_m": {"L1": 134.5, "far_extra": 13.1, "E": 1406},
	"wood_s": {"L1": 130.1, "far_extra": 13.1, "E": 500},
}


## The class of round a gun fires: s a 9 mm (and the .45), b buckshot, m a 5.56, l a full-power rifle or magnum.
static func klass(g: String) -> String:
	if g in ["shotgun", "autoshotgun", "hand_cannon"]:
		return "b"
	if g in ["pistol", "pistol9", "smg"]:
		return "s"
	if g == "machine_gun":
		return "m"
	return "l"


## A hit on surface by gun's round landing at v m/s, heard d m off: [take, peak dB SPL at the ear]. "" if unknown.
static func at(surface: String, g: String, v: float, d: float) -> Array:
	var key := "%s_%s" % [surface, klass(g)]
	if not HITS.has(key):
		return ["", 0.0]
	var h: Dictionary = HITS[key]
	var row: Dictionary = Calibres.row(g)
	var e := 0.5 * float(row.get("mass_g", 8.0)) / 1000.0 * v * v
	# a stronger or weaker round than the class's own: its energy (cavities, craters) or momentum (plates) moves the level
	var l := float(h.L1) + 10.0 * log(maxf(e, 1.0) / float(h.E)) / log(10.0) - 20.0 * log(maxf(d, 0.5)) / log(10.0)
	var far := d > sqrt(NEAR * FAR)
	if far:
		l -= float(h.far_extra) + (d - FAR) * 0.01   # (beyond, the air takes about 10 dB a km of what is left)
	var take := "gs_hit_%s%s" % [key, "_far" if far else ""]
	return [take, l]


## The volume to play a hit or ricochet take at so it is heard at peak level l (the takes peak at -1 dBFS).
static func vol(l: float) -> float:
	return GunSim.heard(l) - GunSim.FS + 1.0
