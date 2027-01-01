class_name WEars
extends Node
## The pilgrim's ears in the waste (docs/gunshot_acoustics.md, "Hearing"). Every loud shot or burst tires the ears by
## the level that reaches the eardrum (`dose`). As it mounts the highs go dull, a little at first (dulling); past
## RING_AT the ears ring too, but the ringing is only heard in a lull, or at once after one great bang. In quiet it all
## clears. How soon and how long is the player's choice (Game.hearing, MODES); with Game.ear_tone off the ears are
## dulled but no tone is played, and with Game.ear_ringing off neither happens. What is worn in the Ears slot stops
## most of the dose, and shapes all else as the real thing does as long as it is worn (_mix).
## Each pilgrim's ears are their own: worked out here from the shots already heard, nothing is sent.

## The three ways it can go. ring: seconds until it has cleared, for ears only just ringing and for the worst (ten
## times the dose); rest: how fast a dose too small to ring fades in quiet (seconds to a third); grow: seconds after
## the last shot in which the dulling still deepens (measured on soldiers: worst an hour after, and an hour of the
## waste's day is 100 s); few: only blasts, muzzle brakes and shots indoors can ring them.
const MODES := [
	{"name": "Balanced (default)", "ring": [20.0, 90.0], "rest": 8.0, "grow": 0.0, "few": false,
		"text": "Bare ears ring after some twenty rifle shots, or one blast close by, and clear in 20 to 90 seconds."},
	{"name": "Gentle", "ring": [8.0, 30.0], "rest": 3.0, "grow": 0.0, "few": true,
		"text": "Only blasts, muzzle brakes and shooting indoors ring your ears. Other guns dull the highs for a few seconds. The one for long evenings with friends."},
	{"name": "Full realism", "ring": [180.0, 360.0], "rest": 40.0, "grow": 100.0, "few": false,
		"text": "Rings as soon as Balanced, but takes 3 to 6 minutes to clear, and gets a little worse before it gets better. Hard on a long evening: Gentle suits a fellowship better."},
]
const RING_AT := 18.0      ## the dose at which the ears start to ring: 18 pulls of a bare 160 dB gun
const DOSE_MAX := 180.0    ## as bad as it gets
const PULL_S := 0.25       ## a burst tires the ears about as one shot does: within this long only the loudest counts
const SURPRISE := 7.0      ## a shot not one's own, out of the quiet, or any blast: the ear has not braced for it
const BRACED_S := 1.0      ## a loud sound this lately has the ear braced
const ROOM := 2.0          ## under a roof the walls throw it back, and it lasts longer
const LULL := 4.0          ## this long without a loud sound, and the ears begin to clear (and any ringing is heard)
const LEFT := 0.08         ## the share of RING_AT left as the ringing ends
const BRAKE_DB := 5.0      ## a gun this much louder at the ear than it is bare has a muzzle brake
const BUSES := ["World", "Creatures", "Guns", "Voices", "Music"]
const TAG := "ears"        ## the name of the effects this puts on the buses

var level: Node
var dose := 0.0
var ring := 0.0            ## seconds until the ringing has cleared
var ring_len := 0.0        ## how long this ringing was at its longest (the fade is measured on it)
var ring_dose := 0.0       ## the dose it began with
var clock := 0.0           ## seconds these ears have been here (the tests set it on)
var _told_carried := false   ## the pilgrim has been told once that the protection they carry is not in
var _loud_at := -100.0     ## when the last loud sound reached them ...
var _pull_at := -100.0     ## ... when the last that counted did, and what it gave
var _pull := 0.0
var _swell := 0.0          ## the tone coming in, 0 to 1
var _tone: AudioStreamPlayer
var _hiss_p: AudioStreamPlayer
## The electronic pair (docs/gunshot_acoustics.md, "Electronic muffs"): level-dependent muffs such as Peltor's and
## Howard Leight's pass the world through their microphones as it is (a little raised by the knob), and a fast
## compressor holds what they put out to LIMIT dB SPL. A sound under it is not touched, however far off it is; a shot
## over it is squeezed down to it within a millisecond or so, and the gain comes back over RELEASE. The cups keep
## their own passive damping all the while, so at the ear each band is the sum of the two (_through): a shot close
## by is mostly what leaks through the cups, a far one mostly the microphones' clean copy, held down.
const LIMIT := 82.0        ## the microphones' output is held to this (dB SPL), as all Peltor level-dependent pairs
const HOLD := 0.02         ## the compressor holds its squeeze this long after the loud sound ...
const RELEASE := 0.09      ## ... then lets go with this time constant (good muffs recover in 50 to 150 ms)
var comp := 0.0            ## dB the microphones' compressor is squeezing now (0: it passes the world as it is)
var _comp_hold := 0.0


## Whether the ears are kept here: in the waste, and at the shooting range (which sets `ears_kept`).
static func kept() -> bool:
	if Game.wasteland:
		return true
	var lv = Game.main.level if Game.main else null
	return lv != null and is_instance_valid(lv) and lv.get("ears_kept") == true


## The ears of the level's pilgrim, made on first need.
static func of(lvl: Node) -> WEars:
	var e := lvl.get_node_or_null("Ears") as WEars
	if e == null:
		e = WEars.new()
		e.name = "Ears"
		e.level = lvl
		lvl.add_child(e)
	return e


## A shot was heard: gun g, suppressed or not, from `at` (null: one's own). l_ear: its peak dB SPL at the ear before
## anything worn, where the code-made shots have worked it out; else it comes from the same table here.
static func shot(lvl: Node, g: String, quiet: bool, at, l_ear := -1.0) -> void:
	if not kept() or lvl == null or not is_instance_valid(lvl):
		return
	var e := of(lvl)
	var l := l_ear if l_ear > 0.0 else e._level_of(g, quiet, at)
	if l > 0.0:
		e.squeeze(l)
		e.heard_db(g, l, at == null)


## The peak dB SPL at the ear of gun g's shot (0: it is nothing to the ears), for when the recordings are played.
func _level_of(g: String, quiet: bool, at) -> float:
	var row: Dictionary = GunSim.GUNS.get(g, {})
	if row.is_empty() and g != "rocket":
		return 0.0
	if at == null:
		return BlastSim.LAUNCH_OWN if g == "rocket" else float(row.supp if quiet else row.ear)
	var p = level.get("player")
	if p == null or not is_instance_valid(p):
		return 0.0
	var d: float = (p as Node3D).global_position.distance_to(at)
	if g == "rocket":
		return BlastSim.at("launch", d)
	return GunSim.at(g, d) - (float(row.ear) - float(row.supp) if quiet else 0.0)


## The dose of one shot by the level that reaches the eardrum (the equal-energy rule: 3 dB more is twice the dose): a
## bare 160 dB shot gives 1. What is worn takes off what the model gives for that gun (GunSim.GUNS[g].prot: muffs
## against a shot give little in the lows, and a long gun's stock under the cheek lifts the right cup, so a rifle
## through electronic muffs still reaches some 145 dB). Under 130 dB nothing counts.
func heard_db(g: String, l: float, own: bool) -> void:
	if not Game.ear_ringing:
		return
	var blast := BlastSim.PROT.has(g)
	var indoors := bool(level.get("room"))
	var brake: bool = own and GunSim.GUNS.has(g) and l >= float(GunSim.GUNS[g].ear) + BRAKE_DB
	var id := str(Game.arms_now().get("wear", {}).get("ears", ""))
	if id != "":
		# another's shot comes at the cups from off the cheek: no stock lifting them (a handgun's figures)
		var prot: Dictionary = BlastSim.PROT[g] if blast else (GunSim.GUNS.get(g if own else "pistol", GunSim.GUNS.pistol) as Dictionary).prot
		l += float(prot.get(id, 0.0))
	if l < 130.0:
		return
	if id == "" and not _told_carried and Game.main and Game.main.hud:
		# (0.52) Protection carried in the pack's Ears place is not worn until it is put in: said at the first loud
		# shot, as the HUD's mark shows, so carried muffs are not taken for worn ones (Stefan's sniper rang his ears)
		var hint := _carried_hint()
		if hint.contains("Press"):
			_told_carried = true
			Game.main.hud.notify("Your ears are bare." + hint)
	var braced := clock - _loud_at < BRACED_S
	_loud_at = clock
	var d := pow(10.0, (l - 160.0) / 10.0) * (ROOM if indoors else 1.0)
	if own and blast:
		d *= 2.0   # one's own launcher: braced for, but its jet roars on long after the bang
	elif blast or (not own and not braced):
		d *= SURPRISE
	var add := d
	if clock - _pull_at < PULL_S:
		add = maxf(0.0, d - _pull)
		_pull = maxf(_pull, d)
	else:
		_pull_at = clock
		_pull = d
	if mode().few and not (blast or brake or indoors):
		dose = maxf(dose, minf(dose + add, RING_AT * 0.5))
		return
	dose = minf(dose + add, DOSE_MAX)
	_ring_check(add)


static func mode() -> Dictionary:
	return MODES[clampi(Game.hearing, 0, MODES.size() - 1)]


## The ears are themselves again (a healer's draught, a night's sleep).
func clear() -> void:
	dose = 0.0
	ring = 0.0
	ring_len = 0.0
	ring_dose = 0.0
	_swell = 0.0


## A loud sound of l dB SPL reaches the electronic pair's microphones: the compressor squeezes by as much as it is
## over LIMIT (their gain counted), at once; quieter sounds leave it be. The buses follow now, not next frame, so
## the shot played this frame is already held down (a real pair's attack is a millisecond or two).
func squeeze(l: float) -> void:
	var mic: Dictionary = worn().get("mic", {})
	if mic.is_empty():
		return
	var over := l + float(mic.get("gain_db", 0.0)) - LIMIT
	if over > comp:
		comp = over
		_comp_hold = HOLD
		_mix(worn(), dulling())
	elif over > 0.0:
		_comp_hold = HOLD


## Whether the ears ring now, and for how long. add: what the last sound gave; one great bang is heard to ring at
## once, while ringing that a run of shots brought on waits for a lull.
func _ring_check(add: float) -> void:
	if dose < RING_AT:
		return
	var span: Array = mode().ring
	ring_len = lerpf(float(span[0]), float(span[1]), clampf(log(dose / RING_AT) / log(10.0), 0.0, 1.0))
	ring = ring_len
	ring_dose = dose
	if add >= RING_AT:
		_begin_tone()
		_swell = 1.0


func _begin_tone() -> void:
	if _swell > 0.0:
		return
	_swell = 0.01
	if Game.main and Game.main.hud:
		Game.main.hud.notify(("Your ears ring." if Game.ear_tone else "Your hearing is dulled.") + _carried_hint())


## When the ears are bare but hearing protection is carried (a new pilgrim's cotton, in the pouch): what to press.
## (0.52: it read Game.wasteland, which is only whether this is the waste, so it never said anything)
func _carried_hint() -> String:
	var w = level
	if not Game.wasteland or w == null or not is_instance_valid(w) or w.get("arms") == null or w.get("inv") == null or str(w.arms.get("wear", {}).get("ears", "")) != "":
		return ""
	var id := WArms.ears_pick(w.arms, func(i): return w.inv.count(i))
	if id == "":
		# (0.52, the systems review B4) nothing to put in: say what helps, so dull sound is not taken for a fault
		return " Cotton, plugs or muffs in the Ears slot stop most of it; it clears in quiet."
	return " Press %s to put in your %s." % [Game.key_text("ears"), WArms.WEAR[id].name]


## What is worn in the Ears slot does there: {} for bare ears.
static func worn() -> Dictionary:
	if not kept():
		return {}
	return WArms.worn(Game.arms_now()).get("ears", {})


## How hard the ringing is now, 1 at its start down to 0.
func ringing() -> float:
	if ring <= 0.0 or ring_len <= 0.0:
		return 0.0
	return clampf(ring / ring_len, 0.0, 1.0)


## How many dB the highs are down now: it comes on bit by bit, 10 dB as the ears begin to ring, 22 at the worst
## (what conscripts were measured to lose for a while, mostly 10 to 20 dB about 6 kHz).
## (B4) Dull enough to notice, for the mark over the food and rest bars ("Ears dulled").
const MARK_DB := 6.0
static func mark(lvl: Node) -> bool:
	var e := lvl.get_node_or_null("Ears") as WEars
	return e != null and e.dulling() >= MARK_DB


func dulling() -> float:
	if not Game.ear_ringing:
		return 0.0
	var x := dose / RING_AT
	var db := 10.0 * x if x < 1.0 else 10.0 + 12.0 * log(x) / log(10.0)
	var grow: float = mode().grow
	if grow > 0.0 and ring > 0.0:
		db *= lerpf(0.75, 1.0, clampf((clock - _loud_at) / grow, 0.0, 1.0))   # it deepens for a while yet
	return db


func _process(delta: float) -> void:
	clock += delta
	if not Game.ear_ringing:   # turned off in Settings: it all stops now
		clear()
	var still := clock - _loud_at
	if still >= LULL:
		if ring > 0.0:
			_begin_tone()
			ring = maxf(0.0, ring - delta)
			var grow: float = mode().grow
			if still > grow:
				# down to LEFT as the ringing ends (what is left after that goes as a small dose does)
				dose *= exp(-delta * log(maxf(ring_dose / RING_AT, 1.0) / LEFT) / maxf(ring_len - maxf(grow - LULL, 0.0), 1.0))
		else:
			dose *= exp(-delta / float(mode().rest))
			if dose < 0.05:
				dose = 0.0
	if ring <= 0.0:
		ring_len = 0.0
		_swell = 0.0
	elif _swell > 0.0:
		_swell = minf(1.0, _swell + delta / 2.5)
	var k := ringing()
	var w := worn()
	if _comp_hold > 0.0:
		_comp_hold -= delta
	else:
		comp *= exp(-delta / RELEASE)
		if comp < 0.1:
			comp = 0.0
	if not w.has("mic"):
		comp = 0.0
	_mix(w, dulling())
	_hiss(w.has("mic"))
	_ring_tone(k)


## The share of the dulling each of ATT_HZ takes: tired ears lose the highs, about 4 to 8 kHz most, and keep the lows.
const DULL := [0.0, 0.0, 0.15, 0.35, 0.65, 1.0, 1.0]

## The buses as the ears hear them: what is worn, and how dull the ears are over it (dull: dB off the highs).
## Passive protection (plugs and muffs) takes off each band as its makers measured it: little at the lows, most at
## the highs, so the world goes dull and boomy (ATT_HZ, the piece's "att"). The electronic pair hears the world
## through its own microphones, wide open (their band, about 50 Hz to 12 kHz) and raised by their gain; only while
## its compressor squeezes (squeeze) does what leaks through the cups show, band by band (_through). The shots come
## the same way: through the microphones, held down, with the cups' leak under them. Music is not heard through the
## ears, but plugs and muffs dull it a little so it sits with the rest; the microphones do not hear it.
func _mix(w: Dictionary, dull: float) -> void:
	var mic: Dictionary = w.get("mic", {})
	var att: Array = w.get("att", [])
	for b in BUSES:
		var eq: Array = []
		var lo := 0.0
		var hi := 20000.0
		var db := -0.15 * dull if dull >= 0.2 else 0.0
		if not att.is_empty():
			var depth := DEPTH * (MUSIC_DEPTH if b == "Music" else 1.0)
			if not mic.is_empty() and b != "Music":
				lo = float(mic.lo)
				hi = minf(hi, float(mic.hi))
				var m := float(mic.gain_db) - comp
				if comp > 0.0:
					eq = _through(m, att, DEPTH)
				else:
					db += m * DEPTH
			elif not mic.is_empty():
				pass   # the microphones do not hear the music, and the cups do not shut it out
			else:
				eq = att.map(func(x): return -float(x) * depth)
		if dull >= 0.2:
			if eq.is_empty():
				eq = ATT_HZ.map(func(_x): return 0.0)
			for n in eq.size():
				eq[n] -= dull * float(DULL[n]) * (0.5 if b == "Music" else 1.0)
		set_bus(b, hi, db, eq, lo)


## Each band at the ear through an electronic pair, as dB on the bare sound: the microphones' copy (m dB: their gain
## less the squeeze) and what leaks through the cups (the band's passive attenuation) add as powers. Played at the
## share `depth` of it, as the passive damping is.
static func _through(m: float, att: Array, depth: float) -> Array:
	return att.map(func(x): return depth * 10.0 * log(pow(10.0, m / 10.0) + pow(10.0, -float(x) / 10.0)) / log(10.0))


## The octave bands the protection's attenuation is given at, and the EQ10 band each lands on (31 Hz to 16 kHz).
const ATT_HZ := [125, 250, 500, 1000, 2000, 4000, 8000]
const EQ_BAND := [2, 3, 4, 5, 6, 7, 8]
## The game's sound is already squeezed into a narrow range (a 165 dB shot and a quiet step both play near full),
## so the measured attenuation is applied at this share of its dB: the shape is as measured, the depth playable.
const DEPTH := 0.5
const MUSIC_DEPTH := 0.3


## Puts the ears' effects on a bus, adding them the first time; each is off when it would do nothing.
## hz: the low pass (the microphones' top); db: the level; eq: the dB taken off at ATT_HZ;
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
		_hiss_p.bus = "World"   # on the microphones' line, so it is squeezed with them by a shot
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


## The ringing itself: a thin tone near 5 kHz that wavers a little, loudest as it starts, gone in the last third;
## fainter for ears only just ringing than after a blast.
func _ring_tone(k: float) -> void:
	if k <= 0.0 or _swell <= 0.0 or not Game.ear_tone:
		if _tone and _tone.playing:
			_tone.stop()
		return
	if _tone == null:
		_tone = AudioStreamPlayer.new()
		_tone.stream = tone()
		_tone.bus = "Master"
		add_child(_tone)
	var v := smoothstep(0.0, 0.66, k) * _swell
	var hard := clampf(log(maxf(ring_dose / RING_AT, 1.0)) / log(10.0), 0.0, 1.0)
	_tone.volume_db = linear_to_db(maxf(v, 0.0001)) + lerpf(-28.0, -19.0, hard)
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
