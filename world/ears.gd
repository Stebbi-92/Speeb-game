class_name WEars
extends Node
## The pilgrim's ears in the waste (docs/gunshot_acoustics.md, "Hearing"). Guns that are extremely loud in real
## life (about 161 dB peak and up) give the ears a dose with each shot: one's own, or another pilgrim's close by.
## Past a point the ears ring for a while, and the world comes through dulled until it fades. What is worn in the
## Ears slot stops most of the dose, and dulls (or, the electronic pair, sharpens) all else as long as it is worn.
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


## The ears of the level's pilgrim, made on first need.
static func of(lvl: Node) -> WEars:
	var e := lvl.get_node_or_null("Ears") as WEars
	if e == null:
		e = WEars.new()
		e.name = "Ears"
		e.level = lvl
		lvl.add_child(e)
	return e


## A shot was heard: gun g, suppressed or not, from `at` (null: one's own).
static func shot(lvl: Node, g: String, quiet: bool, at) -> void:
	if not Game.wasteland or lvl == null or not is_instance_valid(lvl) or quiet or not DOSE.has(g):
		return
	of(lvl).heard(float(DOSE[g]), at)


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
	if dose >= RING_AT and Game.ear_ringing:
		var t := minf(RING_MAX, RING_MIN + (dose - RING_AT) * RING_PER)
		if ring <= 0.0 and Game.main and Game.main.hud:
			Game.main.hud.notify("Your ears ring.")
		if t > ring:
			ring = t
			ring_len = t   # a fresh ringing, or one made worse: it starts over from its loudest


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
	_mix(worn(), k)
	_ring_tone(k)


## The buses as the ears hear them: what is worn, and the ringing over it.
func _mix(w: Dictionary, k: float) -> void:
	var hz := minf(float(w.get("hz", 20000.0)), lerpf(20000.0, 1200.0, k))
	var db := float(w.get("db", 0.0)) - 10.0 * k
	for b in BUSES:
		var bdb := db
		if b == "Guns":
			bdb += float(w.get("guns_db", 0.0))
		elif b in ["World", "Creatures"]:
			bdb += float(w.get("boost_db", 0.0))
		set_bus(b, hz, bdb)


## Puts the ears' low pass and level on a bus, adding them the first time; off when they would do nothing.
static func set_bus(bus: String, hz: float, db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var lp: AudioEffectLowPassFilter = null
	var amp: AudioEffectAmplify = null
	var lpi := -1
	var ampi := -1
	for j in AudioServer.get_bus_effect_count(i):
		var fx := AudioServer.get_bus_effect(i, j)
		if fx.resource_name != TAG:
			continue
		if fx is AudioEffectLowPassFilter:
			lp = fx
			lpi = j
		elif fx is AudioEffectAmplify:
			amp = fx
			ampi = j
	if lp == null:
		if hz >= 19000.0 and absf(db) < 0.05:
			return   # bare ears and quiet: nothing to add yet
		lp = AudioEffectLowPassFilter.new()
		lp.resource_name = TAG
		AudioServer.add_bus_effect(i, lp)
		lpi = AudioServer.get_bus_effect_count(i) - 1
		amp = AudioEffectAmplify.new()
		amp.resource_name = TAG
		AudioServer.add_bus_effect(i, amp)
		ampi = lpi + 1
	lp.cutoff_hz = hz
	amp.volume_db = db
	AudioServer.set_bus_effect_enabled(i, lpi, hz < 19000.0)
	AudioServer.set_bus_effect_enabled(i, ampi, absf(db) >= 0.05)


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
