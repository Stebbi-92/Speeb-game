class_name WVoices
extends AudioStreamPlayer3D
## The people of the waste speak aloud, from inside their own heads. Every line has, where it has been
## recorded, a clip in the speaker's own voice (tools/voices, VoxCPM2): res://assets/voice/<voice>/<id>.ogg,
## where <id> is the first 16 hex of md5("<voice>\n<words>"). With no recording the old murmur plays instead,
## from the same place. Nothing a person says is played flat: it is a sound in the world, so it moves across the
## ears as the pilgrim turns, fades with distance, dulls when they speak facing away, and muffles through a wall.

const DIR := "res://assets/voice/"
const FACING_DB := 6.0         ## how much quieter a voice is from straight behind its speaker
const FACING_HZ := 4500.0      ## and how dull (the cutoff from behind; in front nothing is cut)
const WALL_DB := 7.0           ## through a wall
const WALL_HZ := 1400.0
const WALL_MASK := 1           ## what counts as a wall between the ears and a mouth (the world's own shapes)

static var _people := {}       ## talk-window person id -> voice id (assets/voice/people.json, from the exporter)
static var _loaded := false
static var test_clips := {}    ## clip id -> stream, laid in by the tests (debug_voices) before any file is looked for

var voice := ""                ## this speaker's voice id ("" for one not yet voiced: always the murmur)
var who := ""                  ## the name the murmur is drawn from
var _queue: Array = []         ## the clips still to come in this line, one per paragraph
var _base_db := 0.0
var _wall := 0.0               ## 0 clear, 1 behind a wall (eased, so it never clicks)
var _ray_t := 0.0
var spoken := false            ## whether the line now playing is a recording (not the murmur), for the tests


## A voice on a speaker's head: the head of their figure where it has one, else head height on the node.
static func on(speaker: Node3D, voice_id: String, murmur_name: String, height := 1.6) -> WVoices:
	var head: Node3D = speaker
	if speaker is Figure and is_instance_valid((speaker as Figure).head_node):
		head = (speaker as Figure).head_node
	else:
		for c in speaker.get_children():
			if c is Figure and is_instance_valid((c as Figure).head_node):
				head = (c as Figure).head_node
				break
	for c in head.get_children():
		if c is WVoices:
			(c as WVoices).voice = voice_id
			return c
	var v := WVoices.new()
	v.voice = voice_id
	v.who = murmur_name
	head.add_child(v)
	if head == speaker:
		v.position.y = height
	return v


## A talk-window person's voice id ("" if the exporter has not met them).
static func of_person(pid: String) -> String:
	if not _loaded:
		_loaded = true
		var path := DIR + "people.json"
		if FileAccess.file_exists(path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				_people = d
	return str(_people.get(pid, ""))


static func clip_id(voice_id: String, text: String) -> String:
	return ("%s\n%s" % [voice_id, text]).md5_text().substr(0, 16)


## The recording of these words in this voice, or null.
static func clip(voice_id: String, text: String) -> AudioStream:
	if voice_id == "" or text == "":
		return null
	var cid := clip_id(voice_id, text)
	if test_clips.has(cid):
		return test_clips[cid]
	var path := "%s%s/%s.ogg" % [DIR, voice_id, cid]
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if FileAccess.file_exists(path):   # dropped in, not yet imported by the editor
		return AudioStreamOggVorbis.load_from_file(path)
	return null


## The pieces a line is recorded in: its paragraphs as the talk window shows them, without the narration in
## brackets ("(The camp is marked on your map.)") and without the quotation marks around the words.
static func pieces(text: String) -> Array:
	var out: Array = []
	for p in text.split("\n\n"):
		var s := p.replace("\n", " ").strip_edges()
		if s.begins_with("(") and s.ends_with(")"):
			continue
		if s.length() >= 2 and s.begins_with("\"") and s.ends_with("\""):
			s = s.substr(1, s.length() - 2).strip_edges()
		if s != "":
			out.append(s)
	return out


## The pieces of a line as it is spoken: [piece (as pieces()), the words in its quotation marks when there is narration
## round them (else ""), whether it is narration (a paragraph with no quotation marks, in a line that has some)]. A
## piece is heard as its own recording, else as the recording of its quoted words; narration with no recording is
## passed over. The exporter (tools/voices/export_lines.py, said) records them the same way.
static func said(text: String) -> Array:
	var out: Array = []
	var quoted := text.count("\"") >= 2
	for p in text.split("\n\n"):
		var raw := p.replace("\n", " ").strip_edges()
		if raw.begins_with("(") and raw.ends_with(")"):
			continue
		var s := raw
		if s.length() >= 2 and s.begins_with("\"") and s.ends_with("\""):
			s = s.substr(1, s.length() - 2).strip_edges()
		if s == "":
			continue
		var whole := raw.count("\"") == 2 and s != raw   # in quotation marks from end to end, with nothing round them
		var words := "" if whole else quoted_words(raw)
		out.append([s, words, quoted and not whole and words == ""])
	return out


## The words inside a paragraph's quotation marks, one after another (a comma that ends one becomes a stop):
## '"I only wanted you to rest," they say. "All of you."' -> 'I only wanted you to rest. All of you.'
static func quoted_words(s: String) -> String:
	var parts := s.split("\"")
	var out: Array = []
	for i in range(1, parts.size() - 1, 2):   # (an odd quotation mark with no partner is left out)
		var x := parts[i].strip_edges()
		if x.ends_with(","):
			x = x.substr(0, x.length() - 1) + "."
		if x != "":
			out.append(x)
	return " ".join(out)


## The lines of the wounded (assets/voice/wounded.json: voice id -> kind -> lines): what hurts, a plea, thanks, and
## what one says who sees another fall. The recordings are found by the words, as any line's are (clip()).
const WOUND_KINDS := ["leg", "bleed", "chest", "arm", "belly", "head", "plea", "treated", "after", "fading", "witness"]
static var _wounded := {}
static var _wounded_read := false
static var _wounded_last := {}   ## voice and kind -> the line said last, so it is not said twice running


## What a voice may say of a wound. A voice with none of its own says those of one of its town's crowd (the words
## before the first dot are the town's); of an unknown town, none. "treated" and "after" stand in for each other.
static func wounded_lines(vid: String, kind: String) -> Array:
	if not _wounded_read:
		_wounded_read = true
		var path := DIR + "wounded.json"
		if FileAccess.file_exists(path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path))
			if d is Dictionary:
				_wounded = d
	var by: Dictionary = _wounded.get(vid, {})
	if by.is_empty() and vid.contains("."):
		var pre := vid.get_slice(".", 0) + "."
		var fit: Array = _wounded.keys().filter(func(v): return str(v).begins_with(pre))
		if not fit.is_empty():
			by = _wounded[fit[absi(vid.hash()) % fit.size()]]
	var out: Array = by.get(kind, [])
	if out.is_empty() and kind in ["treated", "after"]:
		out = by.get("after" if kind == "treated" else "treated", [])
	return out


## One of them, not the same twice running; "" when the voice has nothing to say.
static func wounded_line(vid: String, kind: String) -> String:
	var pool := wounded_lines(vid, kind)
	if pool.is_empty():
		return ""
	var key := vid + ":" + kind
	var line := str(pool[randi() % pool.size()])
	if pool.size() > 1 and line == str(_wounded_last.get(key, "")):
		line = str(pool[(pool.find(line) + 1) % pool.size()])
	_wounded_last[key] = line
	return line


func _ready() -> void:
	unit_size = 4.0
	max_distance = 40.0
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	attenuation_filter_db = -12.0
	panning_strength = 1.0
	doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	bus = &"Voices" if AudioServer.get_bus_index("Voices") >= 0 else &"Master"
	finished.connect(_next)


## Whether a line is written over the speaker's head: always when it was not heard in a recorded voice (the
## murmur says nothing), and for a recorded line only with "Words over people's heads" on (off by default).
static func text_over_head(v: WVoices) -> bool:
	return v == null or not v.spoken or Game.get("speech_text") == true


## Says a line. Returns how long it will take, in seconds, so the mouth can move for as long.
func say(text: String, murmur_secs := 0.0) -> float:
	_queue.clear()
	stop()
	var spoken_on: bool = Game.get("spoken_voices") != false
	var clips: Array = []
	if spoken_on:
		for p in said(text):
			var c := clip(voice, p[0])
			if c == null and p[1] != "":
				c = clip(voice, p[1])   # the words in its quotation marks, without the narration round them
			if c == null and p[2]:
				continue   # narration between the words ("Ione shuts her eyes."), read, not heard
			if c == null:
				clips.clear()   # a line half recorded is murmured whole, never half and half
				break
			clips.append(c)
	if not clips.is_empty():
		spoken = true
		_base_db = 0.0
		var secs := 0.0
		for c in clips:
			secs += (c as AudioStream).get_length()
		_queue = clips.slice(1)
		stream = clips[0]
		_place()
		play()
		set_process(true)
		return secs
	spoken = false
	_base_db = -6.0
	var secs := murmur_secs if murmur_secs > 0.0 else clampf(text.length() / 55.0, 0.5, 2.6)
	stream = WBabble.make(who if who != "" else voice, text, secs)
	_place()
	play()
	set_process(true)
	return secs


func hush() -> void:
	_queue.clear()
	stop()


func _next() -> void:
	if _queue.is_empty():
		return
	stream = _queue.pop_front()
	play()
	set_process(true)


func _process(delta: float) -> void:
	if not playing:
		set_process(false)   # (until it speaks again: see _next and say)
	else:
		_ray_t -= delta
		if _ray_t <= 0.0:
			_ray_t = 0.2
			_wall = _walled()
		_place(delta)


## Facing and walls, laid over the distance and direction the engine already gives a 3D sound.
func _place(delta := 1.0) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		volume_db = _base_db
		return
	var to := cam.global_position - global_position
	to.y = 0.0
	var fwd := global_basis.z
	fwd.y = 0.0
	var away := 0.0   # 0 facing the listener, 1 turned right away
	if to.length() > 0.01 and fwd.length() > 0.01:
		away = (1.0 - to.normalized().dot(fwd.normalized())) * 0.5
	var k := clampf(delta * 6.0, 0.0, 1.0)
	var db := _base_db - FACING_DB * away - WALL_DB * _wall
	var hz := lerpf(20500.0, FACING_HZ, away * away)
	hz = lerpf(hz, WALL_HZ, _wall)
	volume_db = lerpf(volume_db, db, k)
	attenuation_filter_cutoff_hz = lerpf(attenuation_filter_cutoff_hz, hz, k)


func _walled() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_inside_tree():
		return 0.0
	var space := get_world_3d().direct_space_state
	if space == null:
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, global_position, WALL_MASK)
	var hit := space.intersect_ray(q)
	# A hit on the speaker's own body, right at the mouth, is not a wall
	return 1.0 if not hit.is_empty() and (hit.position as Vector3).distance_to(global_position) > 0.6 else 0.0
