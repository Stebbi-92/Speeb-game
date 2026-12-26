class_name GunSim
extends RefCounted
## The code-made gunshots' table, written by tools/bake_gunsynth.py from the acoustic model (tools/gunsynth.py,
## docs/gunshot_acoustics.md): do not edit by hand, run the tool. Levels are peak dB SPL; the ear's mapping of a level
## to how loud it is played is heard(L) = PIVOT + KEEP * (L - PIVOT), and a take played at 0 dB stands for REF[take]
## (dB on the own-shot scale, full scale at FS: own shots their own level, the rest -1, being normalised), so a shot
## is played at heard(level) - FS - REF[take].

const PIVOT := 145.0
const KEEP := 0.85
const FS := 153.0
const REF := {
	"gs_autoshotgun": 5.63,
	"gs_autoshotgun_brake": 13.55,
	"gs_autoshotgun_far": -1.00,
	"gs_autoshotgun_near": -1.00,
	"gs_autoshotgun_room": 6.28,
	"gs_autoshotgun_supp": -8.98,
	"gs_carbine": 5.46,
	"gs_carbine_brake": 13.25,
	"gs_carbine_far": -1.00,
	"gs_carbine_near": -1.00,
	"gs_carbine_room": 5.98,
	"gs_carbine_supp": -12.21,
	"gs_crack_a": -1.00,
	"gs_crack_b": -1.00,
	"gs_crack_c": -1.00,
	"gs_hand_cannon": 9.09,
	"gs_hand_cannon_brake": 16.10,
	"gs_hand_cannon_far": -1.00,
	"gs_hand_cannon_near": -1.00,
	"gs_hand_cannon_room": 10.44,
	"gs_hand_cannon_supp": -4.56,
	"gs_lmg": 5.57,
	"gs_lmg_brake": 13.29,
	"gs_lmg_far": -1.00,
	"gs_lmg_near": -1.00,
	"gs_lmg_room": 5.86,
	"gs_lmg_supp": -12.38,
	"gs_machine_gun": 4.64,
	"gs_machine_gun_brake": 11.00,
	"gs_machine_gun_far": -1.00,
	"gs_machine_gun_near": -1.00,
	"gs_machine_gun_room": 5.09,
	"gs_machine_gun_supp": -14.71,
	"gs_minigun": 6.31,
	"gs_minigun_brake": 13.97,
	"gs_minigun_far": -1.00,
	"gs_minigun_near": -1.00,
	"gs_minigun_room": 6.66,
	"gs_minigun_supp": -12.04,
	"gs_pistol": 4.35,
	"gs_pistol9": 4.35,
	"gs_pistol9_brake": 11.64,
	"gs_pistol9_far": -1.00,
	"gs_pistol9_near": -1.00,
	"gs_pistol9_room": 4.62,
	"gs_pistol9_supp": -15.48,
	"gs_pistol_brake": 11.64,
	"gs_pistol_far": -1.00,
	"gs_pistol_near": -1.00,
	"gs_pistol_room": 4.62,
	"gs_pistol_supp": -15.48,
	"gs_revolver": 7.30,
	"gs_revolver_brake": 12.87,
	"gs_revolver_far": -1.00,
	"gs_revolver_near": -1.00,
	"gs_revolver_room": 7.98,
	"gs_revolver_supp": 4.84,
	"gs_shotgun": 5.63,
	"gs_shotgun_brake": 13.55,
	"gs_shotgun_far": -1.00,
	"gs_shotgun_near": -1.00,
	"gs_shotgun_room": 6.28,
	"gs_shotgun_supp": -9.06,
	"gs_smg": 2.23,
	"gs_smg_brake": 8.91,
	"gs_smg_far": -1.00,
	"gs_smg_near": -1.00,
	"gs_smg_room": 3.26,
	"gs_smg_supp": -19.64,
	"gs_sniper": 6.79,
	"gs_sniper_brake": 13.76,
	"gs_sniper_far": -1.00,
	"gs_sniper_near": -1.00,
	"gs_sniper_room": 7.89,
	"gs_sniper_supp": -12.04,
}
## Each gun: ear = peak at the shooter's ear (stock barrel, bare muzzle, outdoors); brake/supp/room = the same with
## a muzzle brake, a suppressor, under a roof; dev and barrel = dB on the bare shot at the ear; prot = dB the piece
## worn in the Ears slot takes off the shot at the eardrum (impulse figures; a long gun's stock lifts the right
## cup); fall = [metres, peak dB] heard side-on outdoors, ground, air and wind's eddies included.
const GUNS := {
	"pistol": {"ear": 159.5, "brake": 168.1, "supp": 136.2, "room": 159.8,
		"dev": {"compensator": 3.4, "flash_hider": -0.8, "heavy_suppressor": -27.1}, "barrel": {"long_barrel": -0.2, "sawn_barrel": 1.0},
		"prot": {"cotton_plugs": -11.5, "earplugs": -35.7, "earmuffs": -30.8, "electronic_earmuffs": -27.2},
		"fall": [[1, 156.1], [3, 146.0], [7, 138.1], [15, 131.3], [30, 124.4], [60, 117.8], [120, 109.6], [250, 91.6], [500, 84.4], [1000, 77.3], [1500, 73.1], [2000, 69.5]]},
	"pistol9": {"ear": 159.5, "brake": 168.1, "supp": 136.2, "room": 159.8,
		"dev": {"compensator": 3.4, "flash_hider": -0.8, "heavy_suppressor": -27.1}, "barrel": {"long_barrel": -0.2, "sawn_barrel": 1.0},
		"prot": {"cotton_plugs": -11.5, "earplugs": -35.7, "earmuffs": -30.8, "electronic_earmuffs": -27.2},
		"fall": [[1, 156.1], [3, 146.0], [7, 138.1], [15, 131.3], [30, 124.4], [60, 117.8], [120, 109.6], [250, 91.6], [500, 84.4], [1000, 77.3], [1500, 73.1], [2000, 69.5]]},
	"smg": {"ear": 157.0, "brake": 164.9, "supp": 131.3, "room": 158.2,
		"dev": {"compensator": 3.9, "flash_hider": -0.4, "heavy_suppressor": -28.9}, "barrel": {"long_barrel": -0.3, "sawn_barrel": 2.6},
		"prot": {"cotton_plugs": -11.9, "earplugs": -36.6, "earmuffs": -14.5, "electronic_earmuffs": -14.5},
		"fall": [[1, 152.6], [3, 142.6], [7, 134.8], [15, 127.9], [30, 121.1], [60, 114.5], [120, 106.4], [250, 88.7], [500, 81.6], [1000, 74.5], [1500, 70.3], [2000, 66.7]]},
	"revolver": {"ear": 163.0, "brake": 169.6, "supp": 160.1, "room": 163.8,
		"dev": {"compensator": 4.3, "flash_hider": 0.8, "heavy_suppressor": -3.2}, "barrel": {"long_barrel": 0.5, "sawn_barrel": 1.5},
		"prot": {"cotton_plugs": -10.2, "earplugs": -34.0, "earmuffs": -28.9, "electronic_earmuffs": -24.4},
		"fall": [[1, 163.4], [3, 153.7], [7, 146.1], [15, 139.2], [30, 133.0], [60, 126.6], [120, 118.6], [250, 103.5], [500, 95.9], [1000, 87.6], [1500, 84.0], [2000, 81.0]]},
	"shotgun": {"ear": 161.0, "brake": 170.3, "supp": 143.8, "room": 161.8,
		"dev": {"compensator": 3.3, "flash_hider": -1.1, "heavy_suppressor": -20.9}, "barrel": {"long_barrel": -2.7, "sawn_barrel": 2.2},
		"prot": {"cotton_plugs": -8.0, "earplugs": -31.0, "earmuffs": -14.8, "electronic_earmuffs": -14.8},
		"fall": [[1, 154.6], [3, 144.7], [7, 137.3], [15, 130.4], [30, 124.0], [60, 117.6], [120, 109.9], [250, 97.2], [500, 91.2], [1000, 85.3], [1500, 81.6], [2000, 78.7]]},
	"autoshotgun": {"ear": 161.0, "brake": 170.3, "supp": 143.9, "room": 161.8,
		"dev": {"compensator": 3.3, "flash_hider": -1.1, "heavy_suppressor": -20.7}, "barrel": {"long_barrel": -2.6, "sawn_barrel": 2.2},
		"prot": {"cotton_plugs": -8.0, "earplugs": -31.0, "earmuffs": -14.8, "electronic_earmuffs": -14.8},
		"fall": [[1, 154.6], [3, 144.7], [7, 137.3], [15, 130.4], [30, 124.0], [60, 117.6], [120, 109.9], [250, 97.2], [500, 91.2], [1000, 85.3], [1500, 81.6], [2000, 78.7]]},
	"hand_cannon": {"ear": 165.1, "brake": 173.4, "supp": 149.1, "room": 166.7,
		"dev": {"compensator": 4.7, "flash_hider": -0.5, "heavy_suppressor": -16.2}, "barrel": {"long_barrel": -0.8, "sawn_barrel": 2.1},
		"prot": {"cotton_plugs": -10.2, "earplugs": -33.1, "earmuffs": -15.6, "electronic_earmuffs": -15.6},
		"fall": [[1, 158.8], [3, 148.8], [7, 141.5], [15, 134.5], [30, 128.2], [60, 121.7], [120, 114.0], [250, 100.3], [500, 94.8], [1000, 89.3], [1500, 85.5], [2000, 82.5]]},
	"machine_gun": {"ear": 159.9, "brake": 167.3, "supp": 137.1, "room": 160.4,
		"dev": {"compensator": 3.6, "flash_hider": -1.1, "heavy_suppressor": -23.4}, "barrel": {"long_barrel": -1.2, "sawn_barrel": 1.6},
		"prot": {"cotton_plugs": -10.5, "earplugs": -33.7, "earmuffs": -14.9, "electronic_earmuffs": -14.9},
		"fall": [[1, 156.7], [3, 146.6], [7, 139.1], [15, 132.2], [30, 125.6], [60, 119.0], [120, 111.2], [250, 97.4], [500, 92.0], [1000, 85.7], [1500, 81.5], [2000, 78.5]]},
	"carbine": {"ear": 160.8, "brake": 170.0, "supp": 140.1, "room": 161.4,
		"dev": {"compensator": 3.3, "flash_hider": -0.9, "heavy_suppressor": -25.3}, "barrel": {"long_barrel": -2.6, "sawn_barrel": 2.2},
		"prot": {"cotton_plugs": -8.3, "earplugs": -31.5, "earmuffs": -15.0, "electronic_earmuffs": -15.0},
		"fall": [[1, 159.7], [3, 149.7], [7, 142.3], [15, 135.4], [30, 129.0], [60, 122.4], [120, 114.7], [250, 101.5], [500, 95.7], [1000, 89.8], [1500, 86.1], [2000, 83.2]]},
	"lmg": {"ear": 161.0, "brake": 170.1, "supp": 139.9, "room": 161.3,
		"dev": {"compensator": 3.2, "flash_hider": -1.1, "heavy_suppressor": -25.1}, "barrel": {"long_barrel": -3.5, "sawn_barrel": 1.9},
		"prot": {"cotton_plugs": -8.7, "earplugs": -31.8, "earmuffs": -15.1, "electronic_earmuffs": -15.1},
		"fall": [[1, 159.7], [3, 149.7], [7, 142.3], [15, 135.4], [30, 129.0], [60, 122.4], [120, 114.8], [250, 101.5], [500, 95.7], [1000, 89.8], [1500, 86.1], [2000, 83.2]]},
	"minigun": {"ear": 161.8, "brake": 170.8, "supp": 140.2, "room": 162.2,
		"dev": {"compensator": 3.3, "flash_hider": -1.0, "heavy_suppressor": -25.2}, "barrel": {"long_barrel": -3.4, "sawn_barrel": 2.0},
		"prot": {"cotton_plugs": -8.6, "earplugs": -31.8, "earmuffs": -15.1, "electronic_earmuffs": -15.1},
		"fall": [[1, 159.8], [3, 149.7], [7, 142.4], [15, 135.4], [30, 129.0], [60, 122.5], [120, 114.8], [250, 101.5], [500, 95.7], [1000, 89.8], [1500, 86.1], [2000, 83.2]]},
	"sniper": {"ear": 162.4, "brake": 170.6, "supp": 140.2, "room": 163.7,
		"dev": {"compensator": 2.2, "flash_hider": -1.3, "heavy_suppressor": -24.1}, "barrel": {"long_barrel": -1.9, "sawn_barrel": 3.3},
		"prot": {"cotton_plugs": -9.2, "earplugs": -32.4, "earmuffs": -14.4, "electronic_earmuffs": -14.4},
		"fall": [[1, 161.3], [3, 151.3], [7, 143.9], [15, 137.0], [30, 130.6], [60, 124.1], [120, 116.4], [250, 107.5], [500, 102.5], [1000, 96.2], [1500, 92.0], [2000, 89.3]]},
}
## The crack takes by their N-wave's length (microseconds)
const CRACKS := {"a": 120, "b": 180, "c": 270}


static func heard(l: float) -> float:
	return PIVOT + KEEP * (l - PIVOT)


## The volume (dB) to play a take at so it is heard as a level l (peak dB SPL at the ear).
static func vol(take: String, l: float) -> float:
	return heard(l) - FS - float(REF.get(take, 0.0))


## A gun's shot heard d metres off, side-on, outdoors: its peak dB SPL (between the measured distances by log).
static func at(g: String, d: float) -> float:
	var f: Array = GUNS.get(g, GUNS.machine_gun).fall
	if d <= float(f[0][0]):
		return float(f[0][1]) - 20.0 * log(maxf(d, 0.3) / float(f[0][0])) / log(10.0)
	for i in f.size() - 1:
		var b: Array = f[i + 1]
		if d <= float(b[0]):
			var a: Array = f[i]
			var k := log(d / float(a[0])) / log(float(b[0]) / float(a[0]))
			return lerpf(float(a[1]), float(b[1]), k)
	var z: Array = f[-1]
	return float(z[1]) - 26.0 * log(d / float(z[0])) / log(10.0)
