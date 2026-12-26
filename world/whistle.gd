class_name WWhistle
extends RefCounted
## A two-fingered whistle, made in code (0.40): a short rising note, a breath, then a long one that climbs and
## falls away, the way one calls an animal home. A little breath under it, and a waver in the pitch, so it is
## a person whistling and not a tone.
## The whistle (0.46) is now heard from three takes made with more detail (tools/make_sfx.py, whistle_1..3: the
## breath rung through the lips, louder as it climbs, the hills answering); the code-made one below is kept for
## a build without them.

const RATE := 22050
static var _stream: AudioStreamWAV


static func stream() -> AudioStreamWAV:
	if _stream:
		return _stream
	# [start Hz, end Hz, seconds, rest after]
	var notes := [[1900.0, 2500.0, 0.16, 0.07], [2200.0, 2900.0, 0.12, 0.0], [2900.0, 1750.0, 0.36, 0.0]]
	var data := PackedByteArray()
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise := 0.0
	# the air through the lips: noise rung through a narrow resonance that follows the note
	var y1 := 0.0
	var y2 := 0.0
	var wav := 0.0   # a slow wander in the pitch, as a mouth never holds it quite still
	for ni in notes.size():
		var nt: Array = notes[ni]
		var n := int(float(nt[2]) * RATE)
		for i in n:
			var t := float(i) / n
			wav = lerpf(wav, rng.randf_range(-1.0, 1.0), 0.0015)
			# the pitch glides from start to end, scooping up into the note, with a quick waver
			var hz: float = lerpf(nt[0], nt[1], t * t * (3.0 - 2.0 * t)) * (1.0 + 0.008 * sin(float(i) / RATE * TAU * 11.0) + 0.01 * wav)
			hz *= 1.0 - 0.03 * exp(-t * 25.0)
			phase += TAU * hz / RATE
			# soft attack and release on each note; the breath comes a moment before the tone and outlasts it
			var env := minf(1.0, t / 0.08) * minf(1.0, (1.0 - t) / 0.12)
			var air := minf(1.0, t / 0.02) * minf(1.0, (1.0 - t) / 0.05)
			noise = rng.randf_range(-1.0, 1.0)
			var rr := 0.985
			var y := 2.0 * rr * cos(TAU * hz / RATE) * y1 - rr * rr * y2 + (1.0 - rr) * noise
			y2 = y1
			y1 = y
			var v := (sin(phase) * 0.8 + sin(phase * 2.0) * 0.05 + sin(phase * 3.0) * 0.012) * env
			v += y * 2.2 * air + noise * 0.025 * air
			var s := int(clampf(v, -1.0, 1.0) * 26000.0)
			data.append(s & 0xff)
			data.append((s >> 8) & 0xff)
		for i in int(float(nt[3]) * RATE):
			data.append(0)
			data.append(0)
	_stream = AudioStreamWAV.new()
	_stream.format = AudioStreamWAV.FORMAT_16_BITS
	_stream.mix_rate = RATE
	_stream.stereo = false
	_stream.data = data
	return _stream


## Played from the pilgrim's own mouth, on the world bus.
static func play(at: Node, vol_db := -6.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var takes: Array = Level.takes_of("whistle")
	p.stream = takes[randi() % takes.size()] if not takes.is_empty() else stream()
	p.volume_db = vol_db
	p.pitch_scale = randf_range(0.96, 1.04)
	p.bus = "World" if AudioServer.get_bus_index("World") >= 0 else "Master"
	at.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p
