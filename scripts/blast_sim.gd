class_name BlastSim
extends RefCounted
## The code-made blasts', rocket's and helicopter's table, written by tools/bake_blastsynth.py from the models
## (tools/blastsynth.py, tools/helisynth.py; docs/gunshot_acoustics.md): do not edit by hand, run the tool.
## REF: what a take stands for at 0 dB, on the shots' scale (GunSim.heard, FS). FALL: peak dB SPL by distance, on
## open ground. PROT: what each piece worn in the Ears slot takes off. WALL: dB a wall takes off that blast.

const LOUDEST := 159.0      ## (dB SPL, heard) past this the ear hears no louder
const REF := {
	"gs_blast_frag_far": -1.00,
	"gs_blast_frag_mid": -1.00,
	"gs_blast_frag_near": 6.00,
	"gs_blast_frag_room": 6.00,
	"gs_blast_frag_wall": -1.00,
	"gs_blast_he30_far": -1.00,
	"gs_blast_he30_mid": -1.00,
	"gs_blast_he30_near": 6.00,
	"gs_blast_he30_wall": -1.00,
	"gs_blast_hellfire_far": -1.00,
	"gs_blast_hellfire_mid": 5.34,
	"gs_blast_hellfire_near": 6.00,
	"gs_blast_hellfire_wall": 0.59,
	"gs_blast_rocket_far": -1.00,
	"gs_blast_rocket_mid": 0.84,
	"gs_blast_rocket_near": 6.00,
	"gs_blast_rocket_room": 6.00,
	"gs_blast_rocket_wall": -1.00,
	"gs_m230_far": -1.00,
	"gs_m230_near": -1.00,
	"gs_rocket": 6.00,
	"gs_rocket_far": -1.00,
	"gs_rocket_light": -1.00,
	"gs_rocket_near": -1.00,
	"gs_rocket_room": 6.00,
}
const FALL := {
	"frag": [[2, 190.1], [5, 176.1], [10, 169.1], [20, 162.5], [40, 155.2], [80, 148.4], [150, 142.2], [300, 134.9], [600, 127.5], [1000, 121.2], [2000, 112.3]],
	"he30": [[2, 178.9], [5, 168.6], [10, 162.8], [20, 156.3], [40, 148.7], [80, 139.5], [150, 133.0], [300, 125.9], [600, 117.8], [1000, 111.7], [2000, 103.0]],
	"hellfire": [[2, 209.2], [5, 192.1], [10, 180.4], [20, 171.6], [40, 164.5], [80, 158.0], [150, 152.0], [300, 145.4], [600, 137.7], [1000, 131.6], [2000, 122.8]],
	"launch": [[2, 169.3], [5, 161.1], [10, 155.1], [20, 148.5], [40, 142.4], [80, 136.2], [150, 128.0], [300, 117.4], [600, 109.7], [1000, 103.3], [2000, 94.9]],
	"m230": [[10, 148.5], [20, 141.7], [40, 135.3], [80, 127.9], [150, 123.3], [300, 116.7], [600, 109.6], [1000, 102.8], [2000, 91.5]],
	"rocket": [[2, 198.0], [5, 182.2], [10, 173.5], [20, 166.0], [40, 159.2], [80, 152.5], [150, 146.5], [300, 139.5], [600, 132.0], [1000, 125.6], [2000, 116.8]],
}
const PROT := {
	"blast_frag": {"cotton_plugs": -3.8, "earplugs": -24.6, "earmuffs": -11.5, "electronic_earmuffs": -9.9},
	"blast_he30": {"cotton_plugs": -6.5, "earplugs": -27.9, "earmuffs": -15.7, "electronic_earmuffs": -13.6},
	"blast_hellfire": {"cotton_plugs": -3.2, "earplugs": -23.3, "earmuffs": -9.6, "electronic_earmuffs": -8.4},
	"blast_rocket": {"cotton_plugs": -3.4, "earplugs": -23.8, "earmuffs": -10.4, "electronic_earmuffs": -9.0},
	"rocket": {"cotton_plugs": -8.4, "earplugs": -31.1, "earmuffs": -14.2, "electronic_earmuffs": -14.2},
}
const WALL := {"frag": 20.0, "he30": 20.1, "hellfire": 20.2, "rocket": 20.1}
const LOOPS := {"coast": -20.00, "heli_slap": -20.00, "heli_tail": -20.00, "heli_wash": -20.00, "hellfire": -20.00, "motor": -20.00}   ## each loop's RMS, dBFS

## The RPG-7: out of the tube, the motor lighting and its burn, the drag, its self-destruct
const V_OUT := 117.0
const LIGHT_M := 11.0
const BURN_S := 0.50
const BURN_ACC := 391.3
const DRAG := 0.0008
const LIFE_S := 4.5
const MOTOR_1M := 144.0    ## dB RMS 1 m from the motor's jet
const COAST_1M := 104.0    ## and from the coasting grenade at 250 m/s
const LAUNCH_OWN := 180.0  ## peak dB SPL at the ear of whoever fires it
const HF_ACC := 180.0
const HF_1M := 154.7

## The AH-64D's layers: dBA at REF_M, the air's loss (dB a km), dB its RMS is over its dBA
const REF_M := 30.5
const STEADY_DBFS := -25.0    ## a steady sound of STEADY_AT dBA is played at this
const STEADY_AT := 98.0
const HELI := {"slap": {"dba": 92.5, "air": 1.5, "over": 7.79}, "tail": {"dba": 92.5, "air": 3.0, "over": 6.08}, "wash": {"dba": 91.5, "air": 9.0, "over": 2.99}}
const RATE_S := 0.096


## Peak dB SPL of a kind (a FALL key) heard d metres off, on open ground (between the reckoned distances by log).
static func at(kind: String, d: float) -> float:
	var f: Array = FALL.get(kind, FALL.frag)
	if d <= float(f[0][0]):
		return float(f[0][1]) - 20.0 * log(maxf(d, 0.5) / float(f[0][0])) / log(10.0)
	for i in f.size() - 1:
		var b: Array = f[i + 1]
		if d <= float(b[0]):
			var a: Array = f[i]
			return lerpf(float(a[1]), float(b[1]), log(d / float(a[0])) / log(float(b[0]) / float(a[0])))
	var z: Array = f[-1]
	return float(z[1]) - 26.0 * log(d / float(z[0])) / log(10.0)


## The volume (dB) to play a take at so it is heard as a peak of l dB SPL at the ear.
static func vol(take: String, l: float) -> float:
	return minf(GunSim.heard(l), LOUDEST) - GunSim.FS - float(REF.get(take, -1.0))


## The volume to play a jet's loop at so it is heard as l dB (RMS) at the ear.
static func loop_vol(name: String, l: float) -> float:
	return minf(GunSim.heard(l) - GunSim.FS, -6.0) - float(LOOPS.get(name, -20.0))


## The volume of one of the helicopter's layers d metres off: fwd how far toward its nose the listener is (1 ahead,
## -1 behind), down how far below it (1 straight under).
static func heli_vol(layer: String, d: float, fwd: float, down: float) -> float:
	var h: Dictionary = HELI[layer]
	var l := float(h.dba) - 20.0 * log(maxf(d, 3.0) / REF_M) / log(10.0) - float(h.air) * (d - REF_M) / 1000.0
	match layer:
		"slap":
			l += 3.5 * fwd + 1.5 * down
		"tail":
			l += 3.0 - 6.5 * absf(fwd) - 2.0 * maxf(down, 0.0)
		_:
			l -= 2.5 * fwd
	return STEADY_DBFS + GunSim.KEEP * (l - STEADY_AT) + float(h.over) - float(LOOPS["heli_" + layer])


## How much louder a jet is toward the listener: cosb is 1 straight ahead of it, -1 straight behind (loudest some 40
## degrees off its tail).
static func jet_dir(cosb: float) -> float:
	var b := rad_to_deg(acos(clampf(cosb, -1.0, 1.0)))
	return 5.0 - 17.0 * pow(clampf((140.0 - b) / 140.0, 0.0, 1.0), 0.9) - 5.0 * clampf((b - 140.0) / 40.0, 0.0, 1.0)
