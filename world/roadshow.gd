class_name WRoadshow
extends RefCounted
## The Sweetwater Mariachi (docs/bible/14-road-ledger.md, band 25; the Gameplay bible, after the Guild Post): six
## players from the Sunward Reach who walk the old roads from one town to its neighbour each day and play at its
## hearth from dusk until near midnight. Every song is new, made by code from the world's seed, the day and the
## town (WBandSong), and none is played twice. Like the day's caravan, where they are is worked out from the clock,
## never simulated, so every machine sees them in the same place and hears the same song at the same moment.
## Hearing a song through by the fire lifts the dread and steadies the nerves. Nothing of theirs is saved but the
## world's flag that they were heard (bandmet_roadshow, for the journal's Bands page).

const OUT := 1.5            ## hours after dawn they leave, after the caravan
const SPEED := 1.4          ## paces a second on the road, an easy walk with a guitarrón on your back
const ARRIVE_SPARE := 1.0   ## hours before dusk they mean to be in: on a long road they walk faster
const PLAY_FROM := 0.3      ## hours after dusk the first song starts
const PLAY_END := 23.6      ## the last song is done by this hour
const SLOT := 1.25          ## hours from one song's start to the next (about two minutes of play)
const RING := 6.2           ## paces from the fire's middle they stand
const SHOW := 260.0         ## they are drawn within this of the pilgrim
const MARK := 600.0         ## and marked on the compass within this
const HEAR := 140.0         ## the song is heard within this (it fades with distance)
const LISTEN := 28.0        ## near enough the fire to have heard a song through
const CALM := 90.0          ## seconds of steady nerves for a song heard through
const START := "hesk"       ## where they came in, with Orla's caravan from the Far Shores
const TUNE_H := 0.3         ## hours before the first song they get up from the fire, take their places and tune
const RETUNE := 4.0         ## seconds after a song's end they check the tuning for the next (when there is time)
const CAMP_R := 5.4         ## paces from the fire's middle they sit, waiting for the evening
const CLAP_NEAR := 26.0     ## townsfolk this near the fire clap when a song ends
const STEP := 1.3           ## paces a second, getting up and going to their places
## How each waits at the fire before the evening (by MEMBERS), sat or stood at an act (WDayBook.ACTS): Chayo with a
## cup, Benito warming his hands, the rest sat down, their instruments beside them.
const CAMP := ["drink", "sit", "sit", "sit", "sit", "warm"]
## Where each sits or stands round the fire, waiting: [angle off the gate side (radians), paces further out].
const CAMP_AT := [[-1.25, 0.6], [-0.75, -0.3], [-0.2, 0.0], [0.35, -0.2], [0.85, 0.2], [1.35, 0.9]]

## The six, from left to right as they stand: [id, name, what they play, look overrides]
const MEMBERS := [
	["chayo", "Chayo Rubio", "tpt", {"build": 2, "skin": 3, "face": 5, "hair": 3}],
	["paloma", "Paloma Aranda", "tpt", {"build": 0, "skin": 3, "face": 0, "hair": 2}],
	["ramiro", "Ramiro Sol", "vln", {"build": 0, "skin": 4, "face": 2, "hair": 3}],
	["jacinto", "Jacinto Mora", "vln", {"build": 1, "skin": 2, "face": 1, "hair": 1}],
	["luz", "Luz Sol", "vih", {"build": 0, "skin": 4, "face": 0, "hair": 2}],
	["benito", "Benito Cruz", "gtn", {"build": 2, "skin": 4, "face": 2, "hair": 0}],
]

## What Ramiro says before a song (Road lines, section 13).
const INTROS := [
	"This one was made today. You will not hear it again.",
	"A song is water. You drink it once.",
	"We shared your fire. Here is ours.",
	"Quiet, please. The dark is listening too.",
	"Luz, write the name down. Only the name.",
	"For whoever kept this fire lit. Every night of it.",
	"The Church says Speeb hates noise. Speeb hates whining. This is not whining.",
	"One more. Then Benito wants his supper.",
]
## What they say on the road, to a pilgrim walking by.
const ROAD := [
	["Ramiro", "Walking our way? Walk. We play tonight."],
	["Benito", "Nobody shoots a band. Not twice."],
	["Luz", "Four hundred songs in my book. No tunes. Only names."],
	["Paloma", "I ran water on the Long Road. This is easier."],
	["Chayo", "Speak up. Thirty years of trumpet."],
	["Jacinto", "He makes them up as we walk. Then he forgets."],
	["Ramiro", "Where a fire is lit again, someone should play."],
	["Luz", "Grandfather says no song twice. I hum them anyway."],
]
const HEARD := "The last note goes up with the smoke. The night feels further off."
## What one of them says to a pilgrim who comes to the fire while they wait for the evening (once an evening).
const CAMP_LINES := [
	["Ramiro", "Water first. Then a song. Then talk."],
	["Benito", "Supper first. Then the song."],
	["Luz", "He has not made it yet. He is listening to the town."],
	["Paloma", "Sit. We play when it is dark."],
	["Chayo", "My lips need an hour. Come back after dusk."],
	["Jacinto", "He hums. We guess. Tonight we find out."],
]

var w
var _route: Array = []        ## the town each day's evening is played at, from day 0
var _route_seed := -1
var _songs := {}              ## "day:i" -> composed song
var _sounds := {}             ## "day:i" -> AudioStreamWAV, once rendered
var _jobs := {}               ## "day:i" -> WorkerThreadPool task id, while rendering
var _done := {}               ## "day:i" -> the sound, from the worker (read under the lock)
var _lock := Mutex.new()
var _node: Node3D
var _figs: Array = []         ## {fig, kit, inst}
var _audio: AudioStreamPlayer3D
var _playing := ""            ## the song the speaker is playing
var _told := ""               ## the song last told of
var _near_s := 0.0            ## seconds the pilgrim has stood by the fire through the song playing
var _road_said := -1          ## the day they last spoke to a pilgrim on the road
var _resync := 0.0
var _camp_said := -1          ## the day they last spoke to a pilgrim at the fire, waiting
var _clapped := ""            ## the song last clapped
var _clap_audio: AudioStreamPlayer3D
var _claps_asked := false
var clappers := 0             ## (for the checks) townsfolk who clapped the last song


func _init(world) -> void:
	w = world


# ------------------------------------------------------------------ where they are

## The towns joined to a town by an old road.
func _neighbours(k: String) -> Array:
	var out: Array = []
	for road in WPlaces.roads:
		if str(road[0]) == k:
			out.append(str(road[1]))
		elif str(road[1]) == k:
			out.append(str(road[0]))
	out.sort()
	return out


## The town whose fire they play at on this day's evening, or "" in a world with no roads.
func town_on(day: int) -> String:
	if WPlaces.roads.is_empty():
		return ""
	if _route_seed != w.world_seed:
		_route.clear()
		_route_seed = w.world_seed
	if _route.is_empty():
		var start := START if not _neighbours(START).is_empty() else str(WPlaces.roads[0][0])
		_route = [start, start]   # days 0 and 1: they are at the Crossing when the pilgrim wakes
	var d := maxi(day, 0)
	while _route.size() <= d:
		var i := _route.size()
		var here: String = _route[i - 1]
		var before: String = _route[i - 2]
		var next: Array = _neighbours(here)
		if next.size() > 1:
			next.erase(before)   # on, not back the way they came, unless the road ends here
		var r := RandomNumberGenerator.new()
		r.seed = hash("roadshow:%d:%d" % [w.world_seed, i])
		_route.append(next[r.randi() % next.size()] if not next.is_empty() else here)
	return _route[d]


## The road walked on a day, from the town of the evening before: {from, to, pts, len, out, speed}, or {}.
func road_on(day: int) -> Dictionary:
	var a := town_on(day - 1)
	var b := town_on(day)
	if a == "" or a == b:
		return {}
	for road in WPlaces.roads:
		var pts := PackedVector2Array(road[2])
		if str(road[0]) == a and str(road[1]) == b:
			pass
		elif str(road[0]) == b and str(road[1]) == a:
			pts.reverse()
		else:
			continue
		var length := 0.0
		for i in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
		var out: float = w.weather.dawn() + OUT
		var hours: float = maxf(1.0, w.weather.dusk() - ARRIVE_SPARE - out)
		var speed := maxf(SPEED, length / (hours / 24.0 * w.DAY_SECONDS))
		return {"from": a, "to": b, "pts": pts, "len": length, "out": out, "speed": speed}
	return {}


func play_start() -> float:
	return w.weather.dusk() + PLAY_FROM


func songs_tonight() -> int:
	return maxi(1, int(floor((PLAY_END - play_start()) / SLOT)))


## What they are doing now: {doing: "asleep" | "waiting" | "walking" | "playing", town, at (Vector3), yaw, song (i
## or -1), into (seconds into it)}. Waiting: stood at a town's fire, before they leave it or before they play.
func now() -> Dictionary:
	var day := int(w.day)
	var c: float = w.clock
	var town := town_on(day)
	if town == "":
		return {"doing": "asleep"}
	var rd := road_on(day)
	if c < w.weather.dawn():
		return {"doing": "asleep", "town": town_on(day - 1) if not rd.is_empty() else town}
	if not rd.is_empty():
		var secs: float = (c - float(rd.out)) / 24.0 * w.DAY_SECONDS
		if secs < 0.0:
			return {"doing": "waiting", "town": rd.from}
		var along: float = secs * float(rd.speed)
		if along < float(rd.len):
			return {"doing": "walking", "town": rd.to, "road": rd, "along": along}
	var start := play_start()
	if c < start:
		return {"doing": "waiting", "town": town}
	var i := int(floor((c - start) / SLOT))
	if i >= songs_tonight():
		return {"doing": "asleep", "town": town}
	var into: float = (c - start - i * SLOT) / 24.0 * w.DAY_SECONDS
	var song := song(day, i)
	if into > float(song.length):
		return {"doing": "between", "town": town, "song": i}
	return {"doing": "playing", "town": town, "song": i, "into": into}


## What the six are about, from now(): {mode: "walk" | "camp" | "tune" | "rest" | "bow" | "play" | "", t (seconds
## into the song, the tuning or the bow), tune ([day, i] of the song being tuned for)}. Camp: sat about the fire
## before the evening (or before they leave in the morning). Tune: up in their places, tuning for the next song.
## Rest: in their places, instruments ready, talking among themselves.
func phase(n: Dictionary) -> Dictionary:
	var day := int(w.day)
	match str(n.doing):
		"walking":
			return {"mode": "walk"}
		"playing":
			return {"mode": "play", "t": float(n.into)}
		"between":
			var i := int(n.song)
			var s := song(day, i)
			var since: float = (w.clock - play_start() - i * SLOT) / 24.0 * w.DAY_SECONDS - float(s.length)
			if since < 3.0:
				return {"mode": "bow", "t": since}
			if i + 1 < songs_tonight() and since >= RETUNE:
				var tn := tune(day, i + 1)
				var left: float = SLOT / 24.0 * w.DAY_SECONDS - float(s.length) - RETUNE   # from the check to the next song
				if float(tn.length) < left - 1.0 and since - RETUNE < float(tn.length):
					return {"mode": "tune", "t": since - RETUNE, "tune": [day, i + 1]}
			return {"mode": "rest"}
		"waiting":
			if n.town == town_on(day) and w.clock >= play_start() - TUNE_H:
				var t: float = (w.clock - (play_start() - TUNE_H)) / 24.0 * w.DAY_SECONDS
				if t < float(tune(day, 0).length):
					return {"mode": "tune", "t": t, "tune": [day, 0]}
				return {"mode": "rest"}
			return {"mode": "camp"}
	return {"mode": ""}


## Where one sits or stands round a town's fire, waiting for the evening.
func camp_at(k: String, i: int) -> Vector3:
	var c := fire_at(k)
	var a := _side(k).angle() + float(CAMP_AT[i][0])
	var r := CAMP_R + float(CAMP_AT[i][1])
	var p := Vector3(c.x + cos(a) * r, 0.0, c.z + sin(a) * r)
	p.y = w.terrain.height_at(p.x, p.z)
	return p


func on_road(pts: PackedVector2Array, along: float) -> Vector3:
	var left := along
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if left <= seg:
			return w.gpos(WRoadKeep.round(w, pts[i].lerp(pts[i + 1], left / maxf(seg, 0.01))))   # (round a base or a ruin on the road)
		left -= seg
	return w.gpos(pts[pts.size() - 1])


## The fire at a town's heart, where they stand.
func fire_at(k: String) -> Vector3:
	var sn = w.settle_nodes.get(k)
	if sn is Dictionary and sn.has("center"):
		return sn.center
	return w.gpos(WPlaces.spos(k))


## The way they face the fire from: towards the road they came in by (the town's gate side), else the south.
func _side(k: String) -> Vector2:
	var c := WPlaces.spos(k)
	for road in WPlaces.roads:
		if str(road[0]) == k or str(road[1]) == k:
			var other := str(road[1]) if str(road[0]) == k else str(road[0])
			var d := WPlaces.spos(other) - c
			if d.length() > 1.0:
				return d.normalized()
	return Vector2(0, 1)


## Where one of the six stands at a town's fire, in an arc facing it.
func stand_at(k: String, i: int) -> Vector3:
	var c := fire_at(k)
	var s := _side(k)
	var a := s.angle() + (i - (MEMBERS.size() - 1) * 0.5) * 0.24
	var p := Vector3(c.x + cos(a) * RING, 0.0, c.z + sin(a) * RING)
	p.y = w.terrain.height_at(p.x, p.z)
	return p


# ------------------------------------------------------------------ the songs

func song(day: int, i: int) -> Dictionary:
	var key := "%d:%d" % [day, i]
	if _songs.has(key):
		return _songs[key]
	var town := town_on(day)
	var folk: Array = []
	for pid in WPlaces.PEOPLE:
		if WPlaces.PEOPLE[pid].at == town:
			folk.append(str(WPlaces.PEOPLE[pid].name))
	var next := town_on(day + 1)
	var nm: String = WPlaces.SETTLEMENTS[town].name if WPlaces.SETTLEMENTS.has(town) else ""
	var nx: String = WPlaces.SETTLEMENTS[next].name if WPlaces.SETTLEMENTS.has(next) and next != town else ""
	var s := WBandSong.compose(hash("song:%d:%d:%d" % [w.world_seed, day, i]), nm, folk, nx)
	_songs[key] = s
	if _songs.size() > 12:
		_songs.erase(_songs.keys()[0])
	return s


## The song's sound, or null while it is still being played into one (asked for on a worker thread).
func sound(day: int, i: int) -> AudioStream:
	return _sound_for("%d:%d" % [day, i], func(): return song(day, i))


## The tuning before a song (WBandSong.tuning): the long one before the evening's first, a quick one between.
func tune(day: int, i: int) -> Dictionary:
	var key := "t%d:%d" % [day, i]
	if _songs.has(key):
		return _songs[key]
	var s := song(day, i)
	var t := WBandSong.tuning(hash("tune:%d:%d:%d" % [w.world_seed, day, i]), int(s.key), bool(s.minor), i == 0)
	_songs[key] = t
	if _songs.size() > 12:
		_songs.erase(_songs.keys()[0])
	return t


func tune_sound(day: int, i: int) -> AudioStream:
	return _sound_for("t%d:%d" % [day, i], func(): return tune(day, i))


func _sound_for(key: String, make: Callable) -> AudioStream:
	if _sounds.has(key):
		return _sounds[key]
	_lock.lock()
	var got = _done.get(key)
	if got != null:
		_done.erase(key)
	_lock.unlock()
	if got != null:
		_sounds[key] = got
		_jobs.erase(key)
		if _sounds.size() > 5:
			for k in _sounds.keys():
				if k != key and _sounds.size() > 5:
					_sounds.erase(k)
		return got
	if not _jobs.has(key):
		var s: Dictionary = make.call()
		_jobs[key] = WorkerThreadPool.add_task(_render.bind(key, s), false, "a mariachi song")
	return null


func _render(key: String, s: Dictionary) -> void:
	var snd := WBandSong.render(s)
	_lock.lock()
	_done[key] = snd
	_lock.unlock()


# ------------------------------------------------------------------ on every machine

## Every machine, each frame: the six drawn where they are, and the song played at the fire.
func local_tick(delta: float) -> void:
	if w.player == null or Net.dedicated or w.terrain == null:
		return
	var n := now()
	var doing: String = n.doing
	var me: Vector3 = w.player.global_position
	var centre := Vector3.ZERO
	if doing == "walking":
		centre = on_road(n.road.pts, n.along)
	elif doing != "asleep":
		centre = fire_at(n.town)
	var show := doing != "asleep" and centre.distance_to(me) < SHOW
	if not show:
		_clear()
	else:
		_draw(n, delta)
	_music(n, delta, me)
	# A word on the road, once a day, to one who walks by them
	if doing == "walking" and _road_said != w.day and centre.distance_to(me) < 14.0:
		_road_said = w.day
		var r := RandomNumberGenerator.new()
		r.seed = hash("road:%d:%d" % [w.world_seed, w.day])
		var ln: Array = ROAD[r.randi() % ROAD.size()]
		w.hud.notify("%s: “%s”" % [ln[0], ln[1]])
	# And a word at the fire, once an evening, to one who comes up while they wait for it
	if doing == "waiting" and n.town == town_on(int(w.day)) and _camp_said != int(w.day) and centre.distance_to(me) < 11.0:
		_camp_said = int(w.day)
		var r2 := RandomNumberGenerator.new()
		r2.seed = hash("camp:%d:%d" % [w.world_seed, w.day])
		var ln2: Array = CAMP_LINES[r2.randi() % CAMP_LINES.size()]
		w.hud.notify("%s: “%s”" % [ln2[0], ln2[1]])


func _music(n: Dictionary, delta: float, me: Vector3) -> void:
	var day := int(w.day)
	var at_fire: bool = n.doing in ["waiting", "between", "playing"] and n.has("town")
	var fire := fire_at(n.town) if at_fire else Vector3.ZERO
	var near := at_fire and fire.distance_to(me) < HEAR + 60.0
	var ph := phase(n) if at_fire else {"mode": ""}
	# Ready the next song (and its tuning) before it is wanted: from the evening's waiting, or the one after the one
	# playing; and the clapping, while one plays
	if at_fire and n.town == town_on(day) and fire.distance_to(me) < HEAR + 160.0:
		var nxt := int(n.get("song", -1)) + (1 if n.doing != "waiting" else 0)
		if n.doing == "waiting":
			nxt = 0
		if nxt < songs_tonight():
			if n.doing == "waiting" or ph.mode != "play":
				tune_sound(day, nxt)
			sound(day, nxt)
		if n.doing == "playing" and not _claps_asked:
			_claps_asked = true
			WorkerThreadPool.add_task(_warm_claps, false, "the clapping")
	# The song done: the town's folk by the fire clap, as the band bows
	if n.doing == "between" and ph.mode == "bow" and near:
		var ck := "%d:%d" % [day, int(n.song)]
		if _clapped != ck:
			_clapped = ck
			_applaud(fire)
	var playing: bool = n.doing == "playing" and near
	var tuning: bool = ph.mode == "tune" and near
	if not playing and not tuning:
		_stop()
		return
	var key: String
	var snd: AudioStream
	var into: float
	if playing:
		key = "%d:%d" % [day, int(n.song)]
		snd = sound(day, int(n.song))
		into = float(n.into)
	else:
		key = "t%d:%d" % [int(ph.tune[0]), int(ph.tune[1])]
		snd = tune_sound(int(ph.tune[0]), int(ph.tune[1]))
		into = float(ph.t)
	if snd == null:
		return
	if _audio == null or not is_instance_valid(_audio):
		_audio = AudioStreamPlayer3D.new()
		_audio.bus = "Music"
		_audio.unit_size = 14.0
		_audio.max_distance = HEAR
		_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		w.add_child(_audio)
	_audio.volume_db = 2.0 if playing else -5.0   # (tuning is quieter than playing)
	_audio.global_position = fire + Vector3(0, 1.6, 0)
	if _playing != key:
		_playing = key
		_audio.stream = snd
		_audio.play(into)
		if playing:
			_near_s = 0.0
			var s := song(day, int(n.song))
			if _told != key and fire.distance_to(me) < 70.0:
				_told = key
				var r := RandomNumberGenerator.new()
				r.seed = hash("intro:%d:%s" % [w.world_seed, key])
				if into < 6.0:
					w.hud.notify("Ramiro: “%s”" % INTROS[r.randi() % INTROS.size()])
				w.hud.notify("The Sweetwater Mariachi play “%s”, a %s." % [s.title, s.kind])
	else:
		_resync -= delta
		if _resync <= 0.0:
			_resync = 1.0
			if not _audio.playing or absf(_audio.get_playback_position() - into) > 0.6:
				_audio.play(into)
	if not playing:
		return
	if fire.distance_to(me) < LISTEN:
		_near_s += delta
	var s2 := song(day, int(n.song))
	if float(s2.length) - into < 0.6 and _near_s >= float(s2.length) * 0.8:
		_near_s = -9999.0   # (once a song)
		w.dread.level = 0.0
		w.player.calm_for(CALM)
		w.hud.notify(HEARD)
		if not w.flags.has("bandmet_roadshow"):
			w.shared("_w_flag", ["bandmet_roadshow"])   # (met: on the journal's Bands page from now on)


static func _warm_claps() -> void:
	for c in [1, 3, 8]:
		WBandSong.applause(c)


## The song done: the townsfolk near the fire clap (WTownsfolk.clap), and their clapping is heard from the fire.
func _applaud(fire: Vector3) -> void:
	var n := 0
	for f in w.get_tree().get_nodes_in_group("townsfolk"):
		var tf := f as WTownsfolk
		if tf == null or not is_instance_valid(tf) or tf.global_position.distance_to(fire) > CLAP_NEAR:
			continue
		if tf.clap(randf_range(0.05, 0.6), randf_range(2.2, 3.6)):
			n += 1
	clappers = n
	if n == 0:
		return
	var snd := WBandSong.applause(1 if n == 1 else (3 if n <= 4 else 8))
	if _clap_audio == null or not is_instance_valid(_clap_audio):
		_clap_audio = AudioStreamPlayer3D.new()
		_clap_audio.bus = "World"
		_clap_audio.unit_size = 10.0
		_clap_audio.max_distance = HEAR
		w.add_child(_clap_audio)
	_clap_audio.global_position = fire + Vector3(0, 1.3, 0)
	_clap_audio.volume_db = -4.0 + minf(6.0, float(n) * 0.6)
	_clap_audio.stream = snd
	_clap_audio.play()


func _stop() -> void:
	if _audio and is_instance_valid(_audio) and _audio.playing:
		_audio.stop()
	_playing = ""


## Whether the band is heard where the pilgrim is: the music keeps quiet for them.
func heard() -> bool:
	return _audio != null and is_instance_valid(_audio) and _audio.playing and w.player != null and \
		_audio.global_position.distance_to(w.player.global_position) < HEAR


## Where the band is now, as one of a town's folk would say it when asked (0.51.1: they are not on the compass, so
## this is how a pilgrim finds them). Here: at the fire, or soon to be. Elsewhere: the town, and its way from here.
func hint(here: String) -> String:
	var n := now()
	var k := str(n.get("town", ""))
	if k == "" or not WPlaces.SETTLEMENTS.has(k):
		return "The band? Haven't heard them in a while."
	var nm := WPlaces.place_name(k)
	var way := ""
	if k != here and WPlaces.SETTLEMENTS.has(here):
		way = WPlaces.dir_word(WPlaces.spos(here), WPlaces.spos(k))
	match str(n.doing):
		"playing", "between":
			if k == here:
				return "The band? By the fire. Can't you hear them?"
			return "Playing at %s tonight. That's %s of here." % [nm, way]
		"walking":
			var from := str(n.road.from)
			if k == here:
				return "On the road from %s. They play here tonight." % WPlaces.place_name(from)
			if from == here:
				return "They left this morning for %s. %s, on the old road." % [nm, _up(way)]
			return "On the road to %s, I heard. %s of here." % [nm, _up(way)]
		"waiting":
			if k == here:
				return "Here, by the fire. They play after dusk." if w.clock >= w.weather.dawn() + OUT else "Here. They go out on the road this morning."
			return "At %s, waiting to play. %s of here." % [nm, _up(way)]
	if k == here:
		return "Asleep at the inn, I'd think. They played here."
	return "At %s, last I heard. %s of here." % [nm, _up(way)]


func _up(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)


## Where they are, for a check (0.51.1: no longer drawn on the compass; see hint).
func mark() -> Array:
	if w.player == null:
		return []
	var n := now()
	if n.doing == "asleep":
		return []
	var at := on_road(n.road.pts, n.along) if n.doing == "walking" else fire_at(n.town)
	if at.distance_to(w.player.global_position) > MARK:
		return []
	if n.doing == "walking":
		return [at, "Mariachi, to %s" % WPlaces.SETTLEMENTS[n.town].name]
	return [at, "Mariachi playing" if n.doing in ["playing", "between"] else "Mariachi"]


# ------------------------------------------------------------------ the six, drawn

func _clear() -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_figs.clear()


func _draw(n: Dictionary, delta: float) -> void:
	if not is_instance_valid(_node):
		_make()
	var day := int(w.day)
	var wall := Time.get_ticks_msec() / 1000.0
	var ph := phase(n)
	var mode: String = ph.mode
	var t := float(ph.get("t", 0.0))
	var tl := {}
	var beat := 0.5
	match mode:
		"play":
			var s := song(day, int(n.song))
			tl = _timeline("%d:%d" % [day, int(n.song)], s)
			beat = float(s.step) * (3.0 if s.style == "son" else 2.0)
		"tune":
			var tk := "t%d:%d" % [int(ph.tune[0]), int(ph.tune[1])]
			tl = _timeline(tk, tune(int(ph.tune[0]), int(ph.tune[1])))
			beat = 0.7
	var camp := mode == "camp"
	# Waiting, they talk among themselves: one at a time (now and then nobody), the others turned to listen
	var talker := -1
	if camp or mode == "rest":
		talker = posmod(hash(int(floor(wall / 4.2)) * 7 + day), _figs.size() + 2)
		if talker >= _figs.size():
			talker = -1
	for i in _figs.size():
		var f: Dictionary = _figs[i]
		var fig: Figure = f.fig
		if mode == "walk":
			fig.sit = 0.0
			fig.act = ""
			var along: float = maxf(0.0, float(n.along) - i * 2.4)
			var p := on_road(n.road.pts, along)
			var ahead := on_road(n.road.pts, along + 2.0)
			var to := ahead - p
			var yaw: float = atan2(to.x, to.z) if Vector2(to.x, to.z).length() > 0.05 else float(f.yaw)
			p += Vector3(cos(yaw), 0, -sin(yaw)) * (0.5 if i % 2 == 0 else -0.5)
			p.y = w.terrain.height_at(p.x, p.z)
			var moved := fig.global_position.distance_to(p) if fig.is_inside_tree() else 0.0
			fig.global_position = p
			f.at = p
			f.yaw = yaw
			fig.stride = move_toward(fig.stride, 1.0 if moved > 0.0005 else 0.0, delta * 4.0)
			fig.walk += minf(moved, 1.0) * 5.5
			WBandLook.pose(f, "walk", t, tl, beat, delta, wall)
			continue
		# At the fire: to their place (sat about it, waiting, or stood in the arc), getting up first to go
		var want := camp_at(n.town, i) if camp else stand_at(n.town, i)
		var c := fire_at(n.town)
		var sits: bool = camp and CAMP[i] == "sit"
		var at: Vector3 = f.get("at", want)
		if at.distance_to(want) > 30.0:
			at = want   # (come into sight already there)
		var going := Vector2(want.x - at.x, want.z - at.z).length() > 0.08
		var face := atan2(c.x - at.x, c.z - at.z)
		if going and fig.sit > 0.0:
			fig.sit = move_toward(fig.sit, 0.0, delta * 1.5)
		elif going:
			var mv := Vector3(want.x - at.x, 0, want.z - at.z).limit_length(STEP * delta)
			at += mv
			at.y = w.terrain.height_at(at.x, at.z)
			face = atan2(mv.x, mv.z)
			fig.walk += mv.length() * 5.5
		else:
			at = want
			fig.sit = move_toward(fig.sit, 1.0 if sits else 0.0, delta * 1.5)
		f.at = at
		f.yaw = lerp_angle(float(f.yaw), face, minf(1.0, delta * 5.0)) if fig.is_inside_tree() else face
		fig.stride = move_toward(fig.stride, 1.0 if going and fig.sit <= 0.0 else 0.0, delta * 4.0)
		fig.global_position = at - Vector3(0, Figure.SIT_DROP * smoothstep(0.0, 1.0, fig.sit), 0)
		if camp or going:
			fig.act = CAMP[i] if camp and not going and not sits else ""
			WBandLook.camp(f, fig.sit > 0.3)
		else:
			fig.act = ""
			WBandLook.pose(f, "play" if mode == "tune" else mode, t, tl, beat, delta, wall)
		# Talking, or turned to whoever talks
		var head: Node3D = fig.head_node
		var turn := 0.0
		if talker == i:
			fig.talk_t = maxf(fig.talk_t, 0.2)
		elif talker >= 0 and head:
			var to2: Vector3 = (_figs[talker].at if _figs[talker].has("at") else at) - at
			turn = clampf(wrapf(atan2(to2.x, to2.z) - fig.rotation.y, -PI, PI), -1.0, 1.0)
		if head:
			head.rotation.y = lerp_angle(head.rotation.y, turn, minf(1.0, delta * 3.0))


var _tl_key := ""
var _tl := {}


func _timeline(key: String, s: Dictionary) -> Dictionary:
	if key != _tl_key:
		_tl_key = key
		_tl = WBandLook.timeline(s)
	return _tl


func _make() -> void:
	_node = Node3D.new()
	w.add_child(_node)
	_figs = make_band(_node)


## The six, made under a node: [{fig, inst, bow, kind, voice, up, yaw, seed, id}], left to right.
static func make_band(parent: Node3D) -> Array:
	var out: Array = []
	for m in MEMBERS:
		var fig := Figure.new().setup(WBandLook.look_of(str(m[0]), m[3]))
		fig.arms_forward = false
		parent.add_child(fig)
		WBandLook.dress(fig)
		var made: Array = WBandLook.make(str(m[2]))
		fig.add_child(made[0])
		if made[1]:
			fig.add_child(made[1])
		out.append({"fig": fig, "inst": made[0], "bow": made[1], "kind": str(m[2]), "voice": WBandLook.VOICES[str(m[0])],
			"up": 0.0, "yaw": 0.0, "seed": float(posmod(str(m[0]).hash(), 100)) * 0.07, "id": m[0]})
	return out
