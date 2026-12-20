class_name WWhistle
extends RefCounted
## A two-fingered whistle, made in code (0.40): a short rising note, a breath, then a long one that climbs and
## falls away, the way one calls an animal home. A little breath under it, and a waver in the pitch, so it is
## a person whistling and not a tone.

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
	for nt in notes:
		var n := int(float(nt[2]) * RATE)
		for i in n:
			var t := float(i) / n
			# the pitch glides from start to end, with a quick waver
			var hz: float = lerpf(nt[0], nt[1], t * t * (3.0 - 2.0 * t)) * (1.0 + 0.008 * sin(float(i) / RATE * TAU * 11.0))
			phase += TAU * hz / RATE
			# soft attack and release on each note
			var env := minf(1.0, t / 0.08) * minf(1.0, (1.0 - t) / 0.12)
			noise = lerpf(noise, rng.randf_range(-1.0, 1.0), 0.35)
			var v := (sin(phase) * 0.8 + sin(phase * 2.0) * 0.06 + noise * 0.05) * env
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
	p.stream = stream()
	p.volume_db = vol_db
	p.pitch_scale = randf_range(0.96, 1.04)
	p.bus = "World" if AudioServer.get_bus_index("World") >= 0 else "Master"
	at.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p
