class_name WEars
extends Node
## The pilgrim's ears in the waste (docs/gunshot_acoustics.md, "Hearing"). Guns that are extremely loud in real
## life (about 161 dB peak and up) give the ears a dose with each shot: one's own, or another pilgrim's close by.
## Past a point the ears ring for a while, and the world comes through dulled until it fades. What is worn in the
## Ears slot stops most of the dose, and shapes all else as the real thing does as long as it is worn (_mix).
## Each pilgrim's ears are their own: worked out here from the shots already heard, nothing is sent.
## With "Ears ring after loud guns" off in Settings (Game.ear_ringing) the ears never ring; what is worn still works.

## The dose one shot gives, by gun. Guns left out (pistols, SMGs, the flamer) are too quiet to count, as is
## anything suppressed. The automatics give less a round: they fire so many.
const DOSE := {
	"rocket": 3.0,        # the back blast, about 180 dB
	"sniper": 1.3,        # 7.62x54R, about 168.5
	"carbine": 1.2,       # 7.62x51, about 167
	"hand_cannon": 1.2,   # sawed-off 12 gauge, about 165.5
	"revolver": 1.2,      # .454 Casull, about 165
	"shotgun": 1.0,       # 12 gauge, about 161.5
	"autoshotgun": 1.0,
	"lmg": 0.35,          # 7.62x51 belt gun, about 167
	"minigun": 0.35,
	"machine_gun": 0.35,  # 5.56x45 short barrel, about 165.5
}
const RING_AT := 4.0       ## the dose at which the ears start to ring
const DRAIN := 0.5         ## dose the ears shed each second
const NEAR := 4.0          ## another's shot this close counts in full ...
const FAR := 12.0          ## ... and not at all from this far
const ROOM := 1.5          ## indoors the walls throw it back
const RING_MIN := 6.0      ## seconds of ringing when it starts ...
const RING_PER := 4.0      ## ... and more for each point of dose past RING_AT
const RING_MAX := 40.0
const BUSES := ["World", "Creatures", "Guns", "Voices", "Music"]
const TAG := "ears"        ## the name of the effects this puts on the buses

var level: Node
var dose := 0.0
var ring := 0.0            ## seconds of ringing left
var ring_len := 0.0        ## how long this ringing was at its longest (the fade is measured on it)
var _tone: AudioStreamPlayer
var _hiss_p: AudioStreamPlayer
var duck := 0.0            ## how far the electronic pair's microphones are shut down now, 1 fully, 0 not
var _duck_hold := 0.0
const CUT_NEAR := 30.0     ## a shot this close shuts the microphones fully ...
const CUT_FAR := 300.0     ## ... and from this far not at all (a suppressed one from a third as far)
const CUT_DB := -24.0      ## shut down, the world comes through the cups alone
const CUT_HOLD := 0.06     ## held shut this long after the shot ...
const CUT_BACK := 0.3      ## ... then back up over this long


## The ears of the level's pilgrim, made on first need.
static func of(lvl: Node) -> WEars:
	var e := lvl.get_node_or_null("Ears") as WEars
	if e == null:
		e = WEars.new()
		e.name = "Ears"
		e.level = lvl
		lvl.add_child(e)
	return e


## A shot was heard: gun g, suppressed or not, from `at` (null: one's own). l_ear: with the code-made shots
## (Game.sim_shots), its peak dB SPL at the ear before anything worn (GunSim): the dose then follows the real level.
static func shot(lvl: Node, g: String, quiet: bool, at, l_ear := -1.0) -> void:
	if not Game.wasteland or lvl == null or not is_instance_valid(lvl):
		return
	of(lvl).cut_out(quiet, at)
	if Game.sim_shots and l_ear > 0.0:
		of(lvl).heard_db(g, l_ear, at == null)
		return
	if quiet or not DOSE.has(g):
		return
	of(lvl).heard(float(DOSE[g]), at)


## The dose of one shot by the level that reaches the eardrum (the equal-energy rule: 3 dB more is twice the
## dose): a bare 160 dB shot gives DOSE_AT_160, so a few unprotected rifle shots, or one .454 or a burst, ring the
## ears; what is worn takes off what the model gives for that gun (GunSim.GUNS[g].prot: muffs against a shot
## give little in the lows, and a long gun's stock under the cheek lifts the right cup, so a rifle through
## electronic muffs still reaches some 145 dB); foam plugs bring it under any count. Under 130 dB nothing counts.
const DOSE_AT_160 := 1.5
const DOSE_MAX := 16.0     ## a rocket's launch (180 dB) or a burst beside one is far past the worst ringing: no more than this is kept, or the ears would not be themselves again for minutes


func heard_db(g: String, l: float, own: bool) -> void:
	var id := str(Game.arms_now().get("wear", {}).get("ears", ""))
	if id != "":
		# another's shot comes at the cups from off the cheek: no stock lifting them (a handgun's figures)
		var prot: Dictionary = BlastSim.PROT[g] if BlastSim.PROT.has(g) else (GunSim.GUNS.get(g if own else "pistol", GunSim.GUNS.pistol) as Dictionary).prot
		l += float(prot.get(id, 0.0))
	if l < 130.0:
		return
	dose = minf(dose + DOSE_AT_160 * pow(10.0, (l - 160.0) / 10.0), maxf(dose, DOSE_MAX))
	_ring_check()


## The electronic pair's microphones shut down at any shot loud enough at the ear (real ones clamp anything over
## about 82 dB, which even a far or suppressed shot is), and come back up a moment later (_mix).
func cut_out(quiet: bool, at) -> void:
	if not worn().has("mic"):
		return
	var depth := 1.0
	if at != null:
		var p = level.get("player")
		if p == null or not is_instance_valid(p):
			return
		var far := (CUT_FAR * (0.3 if quiet else 1.0))
		depth = 1.0 - smoothstep(CUT_NEAR, far, (p as Node3D).global_position.distance_to(at))
	elif quiet:
		depth = 0.7
	if depth > duck:
		duck = depth
		_duck_hold = CUT_HOLD


func heard(weight: float, at) -> void:
	var near := 1.0
	if at != null:
		var p = level.get("player")
		if p == null or not is_instance_valid(p):
			return
		near = 1.0 - smoothstep(NEAR, FAR, (p as Node3D).global_position.distance_to(at))
		if near <= 0.0:
			return
	var room := ROOM if bool(level.get("room")) else 1.0
	dose += weight * near * room * (1.0 - float(worn().get("protect", 0.0)))
	_ring_check()


func _ring_check() -> void:
	if dose >= RING_AT and Game.ear_ringing:
		var t := minf(RING_MAX, RING_MIN + (dose - RING_AT) * RING_PER)
		if ring <= 0.0 and Game.main and Game.main.hud:
			Game.main.hud.notify("Your ears ring." + _carried_hint())
		if t > ring:
			ring = t
			ring_len = t   # a fresh ringing, or one made worse: it starts over from its loudest


## When the ears are bare but hearing protection is carried (a new pilgrim's cotton, in the pouch): what to press.
static func _carried_hint() -> String:
	var w = Game.wasteland
	if w == null or not is_instance_valid(w) or w.get("arms") == null or str(w.arms.get("wear", {}).get("ears", "")) != "":
		return ""
	var id := WArms.ears_pick(w.arms, func(i): return w.inv.count(i))
	if id == "":
		return ""
	return " Press %s to put in your %s." % [Game.key_text("ears"), WArms.WEAR[id].name]


## What is worn in the Ears slot does there: {} for bare ears.
static func worn() -> Dictionary:
	if not Game.wasteland:
		return {}
	return WArms.worn(Game.arms_now()).get("ears", {})


## How hard the ringing is now, 1 at its start down to 0.
func ringing() -> float:
	if ring <= 0.0 or ring_len <= 0.0:
		return 0.0
	return clampf(ring / ring_len, 0.0, 1.0)


func _process(delta: float) -> void:
	dose = maxf(0.0, dose - DRAIN * delta)
	ring = maxf(0.0, ring - delta) if Game.ear_ringing else 0.0   # turned off in Settings: any ringing stops now
	if ring <= 0.0:
		ring_len = 0.0
	var k := ringing()
	var w := worn()
	if _duck_hold > 0.0:
		_duck_hold -= delta
	else:
		duck = maxf(0.0, duck - delta / CUT_BACK)
	if not w.has("mic"):
		duck = 0.0
	_mix(w, k)
	_hiss(w.has("mic"))
	_ring_tone(k)


## The buses as the ears hear them: what is worn, and the ringing over it.
## Passive protection (plugs and muffs) takes off each band as its makers measured it: little at the lows, most at
## the highs, so the world goes dull and boomy (ATT_HZ, the piece's "att"). The electronic pair hears the world
## through its own microphones instead: a narrow band (about 150 Hz to 6 kHz), brought up by its gain, and shut
## down for a moment by each shot (cut_out); the shot itself comes through the cups, as with plain muffs. Music is not heard through the ears, but plugs and muffs
## dull it a little so it sits with the rest.
func _mix(w: Dictionary, k: float) -> void:
	var ring_hz := lerpf(20000.0, 1200.0, k)
	var ring_db := -10.0 * k
	var mic: Dictionary = w.get("mic", {})
	var att: Array = w.get("att", [])
	for b in BUSES:
		var eq: Array = []
		var lo := 0.0
		var hi := ring_hz
		var db := ring_db
		if not att.is_empty():
			var depth := DEPTH * (MUSIC_DEPTH if b == "Music" else 1.0)
			if not mic.is_empty() and b in MIC_BUSES:
				# Through the microphones: the band they pass, their gain, and the duck after a shot
				lo = float(mic.lo)
				hi = minf(hi, float(mic.hi))
				db += float(mic.gain_db) + CUT_DB * self.duck
			elif not mic.is_empty() and b == "Music":
				pass   # the microphones do not hear the music, and the cups do not shut it out
			else:
				eq = att.map(func(x): return -float(x) * depth)
		set_bus(b, hi, db, eq, lo)


## The octave bands the protection's attenuation is given at, and the EQ10 band each lands on (31 Hz to 16 kHz).
const ATT_HZ := [125, 250, 500, 1000, 2000, 4000, 8000]
const EQ_BAND := [2, 3, 4, 5, 6, 7, 8]
## The game's sound is already squeezed into a narrow range (a 165 dB shot and a quiet step both play near full),
## so the measured attenuation is applied at this share of its dB: the shape is as measured, the depth playable.
const DEPTH := 0.5
const MUSIC_DEPTH := 0.3
const MIC_BUSES := ["World", "Creatures", "Voices"]


## Puts the ears' effects on a bus, adding them the first time; each is off when it would do nothing.
## hz: the low pass (ringing, or the microphones' top); db: the level; eq: the dB taken off at ATT_HZ;
## lo: the high pass (the microphones' bottom, 0 for none).
static func set_bus(bus: String, hz: float, db: float, eq: Array = [], lo := 0.0) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var fx := {}
	for j in AudioServer.get_bus_effect_count(i):
		var e := AudioServer.get_bus_effect(i, j)
		if e.resource_name == TAG:
			fx[e.get_class()] = j
	if not fx.has("AudioEffectEQ10"):
		if hz >= 19000.0 and absf(db) < 0.05 and eq.is_empty() and lo <= 0.0:
			return   # bare ears and quiet: nothing to add yet
		# Added in this order, after what the bus already has: the cups, the microphones' band, the level
		for e in [AudioEffectEQ10.new(), AudioEffectHighPassFilter.new(), AudioEffectLowPassFilter.new(), AudioEffectAmplify.new()]:
			e.resource_name = TAG
			AudioServer.add_bus_effect(i, e)
			fx[e.get_class()] = AudioServer.get_bus_effect_count(i) - 1
	var q: AudioEffectEQ10 = AudioServer.get_bus_effect(i, fx.AudioEffectEQ10)
	for n in q.get_band_count():
		q.set_band_gain_db(n, 0.0)
	if not eq.is_empty():
		for n in EQ_BAND.size():
			q.set_band_gain_db(EQ_BAND[n], float(eq[n]))
		q.set_band_gain_db(0, float(eq[0]) * 0.8)   # below 125 Hz the cups hold back less still
		q.set_band_gain_db(1, float(eq[0]) * 0.9)
		q.set_band_gain_db(9, float(eq[-1]))
	AudioServer.set_bus_effect_enabled(i, fx.AudioEffectEQ10, not eq.is_empty())
	var hp: AudioEffectHighPassFilter = AudioServer.get_bus_effect(i, fx.AudioEffectHighPassFilter)
	hp.cutoff_hz = maxf(lo, 20.0)
	AudioServer.set_bus_effect_enabled(i, fx.AudioEffectHighPassFilter, lo > 0.0)
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(i, fx.AudioEffectLowPassFilter)
	lp.cutoff_hz = hz
	AudioServer.set_bus_effect_enabled(i, fx.AudioEffectLowPassFilter, hz < 19000.0)
	var amp: AudioEffectAmplify = AudioServer.get_bus_effect(i, fx.AudioEffectAmplify)
	amp.volume_db = db
	AudioServer.set_bus_effect_enabled(i, fx.AudioEffectAmplify, absf(db) >= 0.05)


## The microphones' own faint hiss while the electronic pair is on, as a cheap circuit has in a quiet place.
func _hiss(on: bool) -> void:
	if not on:
		if _hiss_p and _hiss_p.playing:
			_hiss_p.stop()
		return
	if _hiss_p == null:
		_hiss_p = AudioStreamPlayer.new()
		_hiss_p.stream = hiss()
		_hiss_p.bus = "World"   # on the microphones' line, so it ducks with them after a shot
		_hiss_p.volume_db = HISS_DB
		add_child(_hiss_p)
	if not _hiss_p.playing:
		_hiss_p.play()


const HISS_DB := -40.0
static var _hiss_wav: AudioStreamWAV

## Two seconds of soft noise, the highs and lows taken off (a circuit's hiss, not wind), looping without a seam.
static func hiss() -> AudioStreamWAV:
	if _hiss_wav:
		return _hiss_wav
	var rate := 22050
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var a := 0.0
	var b := 0.0
	for i in n:
		a = lerpf(a, rng.randf_range(-1.0, 1.0), 0.55)   # off the very top
		b = lerpf(b, a, 0.02)                              # and the low rumble out
		data.encode_s16(i * 2, int(clampf(a - b, -1.0, 1.0) * 9000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_hiss_wav = w
	return w


## The ringing itself: a thin tone near 5 kHz that wavers a little, loudest as it starts, gone in the last third.
func _ring_tone(k: float) -> void:
	if k <= 0.0:
		if _tone and _tone.playing:
			_tone.stop()
		return
	if _tone == null:
		_tone = AudioStreamPlayer.new()
		_tone.stream = tone()
		_tone.bus = "Master"
		add_child(_tone)
	var v := smoothstep(0.0, 0.66, k)
	_tone.volume_db = linear_to_db(maxf(v, 0.0001)) - 18.0
	if not _tone.playing:
		_tone.play()


static var _tone_wav: AudioStreamWAV

## Two seconds of the tone that loop without a seam: 5 kHz with a slow swell, a faint second tone over it.
static func tone() -> AudioStreamWAV:
	if _tone_wav:
		return _tone_wav
	var rate := 44100
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var swell := 0.85 + 0.15 * sin(TAU * 0.5 * t)
		var v := (sin(TAU * 5000.0 * t) * 0.8 + sin(TAU * 5300.0 * t) * 0.06) * swell
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_tone_wav = w
	return w


func _exit_tree() -> void:
	# The next place begins with clear ears
	for b in BUSES:
		set_bus(b, 20000.0, 0.0)
