class_name AudioProfiles
extends RefCounted
## What the world is heard through (Options, Sound, Audio profile). Everything in the world goes through one line,
## "Field", that carries the profile's chain; the menus and the music do not (Game.apply_volume, setup). The first is
## the game as it is made: one's own ears, the chain idle. tools/audio_profiles.py plays samples through this same
## chain in Godot, so what is heard there is what the game does.
##
## Each: lo, hi: the lowest and highest it lets by, Hz (0: all); eq: dB at 31, 62, 125, 250, 500 Hz, 1, 2, 4, 8 and
## 16 kHz; clip: [drive into a flat top, the top's level] dB; fast, slow: gain controls, [threshold dB, ratio, attack
## us, release ms, make-up dB]; out: dB at the end; guns, world: the guns' lines and the rest, dB; duck: how much of
## the ducking after a shot is kept (Game.duck_world). (Godot's compressor counts each dB over the threshold as 2.08,
## so its ratios here are gentler than they act: 1.32 takes half of what is over, 1.67 five sixths, 1.9 nearly all.)
const LIST := [
	{"id": "ears", "name": "Your own ears (default)", "text": "Shots tower over the world, as they do to an ear."},
	{"id": "camera", "name": "Action camera", "text": "A small microphone, overloaded: flat, crackling shots, the echo swelling up behind them.",
		"lo": 90.0, "hi": 15000.0, "eq": [0, 0, 0, 0, 0, 0, 2, 4, 2.5, 0], "clip": [13.0, -4.0],
		"fast": [-20.0, 1.67, 250.0, 200.0, 8.0], "slow": [-20.0, 1.32, 2000.0, 1100.0, 2.0], "duck": 0.0},
	{"id": "soft", "name": "Soft", "text": "Shots rounded off and closer to the rest. Easy on the ears, and at night.",
		"hi": 11000.0, "eq": [0, 0, 0, 0, 0, -1, -2.5, -4, -5, -6], "fast": [-22.0, 1.5, 60.0, 160.0, 3.0],
		"guns": -5.0, "world": 3.0, "duck": 0.4},
	{"id": "boomy", "name": "Boomy", "text": "Weight in the chest: deep, heavy shots and blasts.",
		"lo": 28.0, "eq": [4, 7, 6, 2.5, -1, -1.5, -1, -1, -1, -1], "fast": [-14.0, 1.15, 12000.0, 260.0, 2.0], "duck": 1.0},
	{"id": "loud", "name": "Loud", "text": "Everything pushed to the front. Dense, hard shots.",
		"lo": 32.0, "eq": [0, 2, 2, 0.5, 0, 0.5, 1.5, 2, 1, 0], "fast": [-18.0, 1.12, 6000.0, 120.0, 6.0], "clip": [8.0, -1.0], "world": 3.0, "duck": 0.8},
	{"id": "crisp", "name": "Crisp", "text": "Clear and bright: cracks, steps and echoes are easier to place.",
		"lo": 60.0, "eq": [-3, -3, -2, -2, -1, 0.5, 2.5, 4, 4, 3], "fast": [-12.0, 1.2, 4000.0, 90.0, 1.0], "world": 5.0, "duck": 0.6},
	{"id": "film", "name": "Film", "text": "Big and wide: deep lows, a hard edge, and long tails brought up.",
		"lo": 30.0, "eq": [2, 5, 4, 0, -2, -1.5, 0.5, 2.5, 2, 1], "fast": [-18.0, 1.15, 8000.0, 350.0, 5.0], "slow": [-16.0, 1.08, 12000.0, 900.0, 1.0], "world": 1.0, "duck": 1.0},
]


static func at(i: int) -> Dictionary:
	return LIST[clampi(i, 0, LIST.size() - 1)]


## A profile's place in the list by its id (the choice is saved by name, so the list can grow).
static func find(id: String) -> int:
	for i in LIST.size():
		if LIST[i].id == id:
			return i
	return 0


## Lays profile p on the bus named Field, making the bus the first time. It must stand before the lines that lead
## into it, so it is made before them, and does nothing until a profile asks.
static func lay(p: Dictionary) -> void:
	var i := AudioServer.get_bus_index("Field")
	if i < 0:
		AudioServer.add_bus(1)
		i = 1
		AudioServer.set_bus_name(i, "Field")
		AudioServer.set_bus_send(i, "Master")
		var clip := AudioEffectDistortion.new()
		clip.mode = AudioEffectDistortion.MODE_CLIP
		clip.drive = 0.0
		clip.keep_hf_hz = 20500.0
		for e in [AudioEffectHighPassFilter.new(), AudioEffectEQ10.new(), AudioEffectLowPassFilter.new(), clip,
				AudioEffectCompressor.new(), AudioEffectCompressor.new(), AudioEffectAmplify.new()]:
			AudioServer.add_bus_effect(i, e)
	var on := [float(p.get("lo", 0.0)) > 0.0, p.has("eq"), float(p.get("hi", 0.0)) > 0.0, p.has("clip"), p.has("fast"), p.has("slow"), p.has("out")]
	if on[0]:
		(AudioServer.get_bus_effect(i, 0) as AudioEffectFilter).cutoff_hz = float(p.lo)
	if on[1]:
		for b in 10:
			(AudioServer.get_bus_effect(i, 1) as AudioEffectEQ).set_band_gain_db(b, float(p.eq[b]))
	if on[2]:
		(AudioServer.get_bus_effect(i, 2) as AudioEffectFilter).cutoff_hz = float(p.hi)
	if on[3]:
		var d: AudioEffectDistortion = AudioServer.get_bus_effect(i, 3)
		d.pre_gain = float(p.clip[0])
		d.post_gain = float(p.clip[1])
	for k in 2:
		if on[4 + k]:
			var c: AudioEffectCompressor = AudioServer.get_bus_effect(i, 4 + k)
			var v: Array = p["fast" if k == 0 else "slow"]
			c.threshold = float(v[0])
			c.ratio = float(v[1])
			c.attack_us = float(v[2])
			c.release_ms = float(v[3])
			c.gain = float(v[4])
	if on[6]:
		(AudioServer.get_bus_effect(i, 6) as AudioEffectAmplify).volume_db = float(p.out)
	for k in on.size():
		AudioServer.set_bus_effect_enabled(i, k, on[k])
