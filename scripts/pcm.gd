class_name Pcm
extends RefCounted
## Short sounds that are heard again and again, kept unpacked. Starting an Ogg sets up its whole decoder, some 0.4 ms
## each time, and a raid starts seventy sounds a second (the test of forty foes, 27 December); an unpacked one starts
## for next to nothing. A sound is unpacked on a worker thread the second time it is asked for, and plays from its Ogg
## until that is done.

const LONGEST := 3.0          ## seconds: a longer one is played seldom, and would take room
const ROOM := 48 << 20        ## bytes, for them all

static var on := true
static var held := 0          ## bytes kept
static var _asked := {}       ## path -> how often
static var _done := {}        ## path -> AudioStreamWAV, or null while it is made
static var _lock := Mutex.new()
static var _busy := false     ## one at a time: the workers have the ground to raise as well


## The unpacked twin of a one-shot, or the sound itself while there is none.
static func of(s: AudioStream) -> AudioStream:
	if not on or not s is AudioStreamOggVorbis or s.resource_path == "":
		return s
	var k := s.resource_path
	_lock.lock()
	var known := _done.has(k)
	var got = _done.get(k)
	_lock.unlock()
	if got != null:
		return got
	if known:
		return s
	_asked[k] = int(_asked.get(k, 0)) + 1
	if _asked[k] < 2 or _busy or held >= ROOM or s.get_length() > LONGEST:
		return s
	_busy = true
	_lock.lock()
	_done[k] = null
	_lock.unlock()
	WorkerThreadPool.add_task(_unpack.bind(s, k), false, "unpack a sound")
	return s


static func _unpack(s: AudioStreamOggVorbis, k: String) -> void:
	var w := unpacked(s)
	_lock.lock()
	if w != null:   # (else it stays an Ogg)
		_done[k] = w
		held += w.data.size()
	_busy = false
	_lock.unlock()


static func unpacked(s: AudioStreamOggVorbis) -> AudioStreamWAV:
	var pb := s.instantiate_playback()
	if pb == null:
		return null
	pb.start(0.0)
	var rate := int(AudioServer.get_mix_rate())
	var left := int(ceil(s.get_length() * rate)) + 32
	var got: PackedVector2Array = pb.mix_audio(1.0, left)
	if got.is_empty():
		return null
	var n := got.size()
	var both := false
	for i in range(0, n, 7):
		if absf(got[i].x - got[i].y) > 0.0005:
			both = true
			break
	var d := PackedByteArray()
	d.resize(n * (4 if both else 2))
	if both:
		for i in n:
			d.encode_s16(i * 4, int(clampf(got[i].x, -1.0, 1.0) * 32767.0))
			d.encode_s16(i * 4 + 2, int(clampf(got[i].y, -1.0, 1.0) * 32767.0))
	else:
		for i in n:
			d.encode_s16(i * 2, int(clampf(got[i].x, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = both
	w.mix_rate = rate
	w.data = d
	w.resource_name = s.resource_path.get_file()
	return w
