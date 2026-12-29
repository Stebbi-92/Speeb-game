class_name WRoadshow
extends RefCounted
## The Sweetwater Mariachi (docs/bible/14-road-ledger.md, band 25; the Gameplay bible, after the Guild Post): six
## players from the Sunward Reach who walk the old roads from one town to its neighbour each day and play at its
## hearth from dusk until near midnight. Every song is new, made by code from the world's seed, the day and the
## town (WBandSong), and none is played twice. Like the day's caravan, where they are is worked out from the clock,
## never simulated, so every machine sees them in the same place and hears the same song at the same moment.
## Hearing a song through by the fire lifts the dread and steadies the nerves. Nothing of theirs is saved.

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


func on_road(pts: PackedVector2Array, along: float) -> Vector3:
	var left := along
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if left <= seg:
			return w.gpos(pts[i].lerp(pts[i + 1], left / maxf(seg, 0.01)))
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
	var key := "%d:%d" % [day, i]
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
		if _sounds.size() > 3:
			for k in _sounds.keys():
				if k != key and _sounds.size() > 3:
					_sounds.erase(k)
		return got
	if not _jobs.has(key):
		var s := song(day, i)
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


func _music(n: Dictionary, delta: float, me: Vector3) -> void:
	var playing: bool = n.doing == "playing"
	var fire := fire_at(n.town) if playing else Vector3.ZERO
	var near := playing and fire.distance_to(me) < HEAR + 60.0
	# Ready the next song before it is wanted: from the evening's waiting, or the one after the one playing
	var day := int(w.day)
	if n.doing in ["waiting", "between", "playing"] and n.has("town") and n.town == town_on(day) and fire_at(n.town).distance_to(me) < HEAR + 160.0:
		var nxt := int(n.get("song", -1)) + (1 if n.doing != "waiting" else 0)
		if n.doing == "waiting":
			nxt = 0
		if nxt < songs_tonight():
			sound(day, nxt)
	if not near:
		_stop()
		return
	var i: int = n.song
	var key := "%d:%d" % [day, i]
	var snd := sound(day, i)
	if snd == null:
		return
	if _audio == null or not is_instance_valid(_audio):
		_audio = AudioStreamPlayer3D.new()
		_audio.bus = "Music"
		_audio.unit_size = 14.0
		_audio.max_distance = HEAR
		_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		_audio.volume_db = 2.0
		w.add_child(_audio)
	_audio.global_position = fire + Vector3(0, 1.6, 0)
	var into: float = n.into
	if _playing != key:
		_playing = key
		_near_s = 0.0
		_audio.stream = snd
		_audio.play(into)
		var s := song(day, i)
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
	if fire.distance_to(me) < LISTEN:
		_near_s += delta
	var s2 := song(day, i)
	if float(s2.length) - into < 0.6 and _near_s >= float(s2.length) * 0.8:
		_near_s = -9999.0   # (once a song)
		w.dread.level = 0.0
		w.player.calm_for(CALM)
		w.hud.notify(HEARD)


func _stop() -> void:
	if _audio and is_instance_valid(_audio) and _audio.playing:
		_audio.stop()
	_playing = ""


## Whether the band is heard where the pilgrim is: the music keeps quiet for them.
func heard() -> bool:
	return _audio != null and is_instance_valid(_audio) and _audio.playing and w.player != null and \
		_audio.global_position.distance_to(w.player.global_position) < HEAR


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
	var doing: String = n.doing
	var t := Time.get_ticks_msec() / 1000.0
	var day := int(w.day)
	var bpm := 120.0
	if doing == "playing":
		bpm = float(song(day, int(n.song)).bpm)
	for i in _figs.size():
		var f: Dictionary = _figs[i]
		var fig: Figure = f.fig
		var p: Vector3
		var yaw: float
		var walking := doing == "walking"
		if walking:
			var along: float = maxf(0.0, float(n.along) - i * 2.4)
			p = on_road(n.road.pts, along)
			var ahead := on_road(n.road.pts, along + 2.0)
			var to := ahead - p
			yaw = atan2(to.x, to.z) if Vector2(to.x, to.z).length() > 0.05 else fig.rotation.y
			p += Vector3(cos(yaw), 0, -sin(yaw)) * (0.5 if i % 2 == 0 else -0.5)
			p.y = w.terrain.height_at(p.x, p.z)
		else:
			p = stand_at(n.town, i)
			var c := fire_at(n.town)
			yaw = atan2(c.x - p.x, c.z - p.z)
		var moved := fig.global_position.distance_to(p) if fig.is_inside_tree() else 0.0
		fig.global_position = p
		fig.rotation = Vector3(0, yaw, 0)
		fig.stride = move_toward(fig.stride, 1.0 if walking and moved > 0.0005 else 0.0, delta * 4.0)
		fig.walk += minf(moved, 1.0) * 5.5
		var playing := doing == "playing"
		var held := doing in ["playing", "between"]
		_hold(f, held, playing, t, bpm, i)


## An instrument in the hands, or slung on the back; and the hands at it, bowing, strumming or fingering.
func _hold(f: Dictionary, held: bool, playing: bool, t: float, bpm: float, i: int) -> void:
	var fig: Figure = f.fig
	var inst: Node3D = f.inst
	var kind: String = f.kind
	var beat := t * bpm / 60.0 * TAU * 0.5
	if not held:
		inst.position = Vector3(0, 1.15, -0.26)
		inst.rotation = Vector3(0, 0, 0.5 if kind in ["vih", "gtn"] else 0.2)
		if kind == "tpt":
			inst.position = Vector3(0.24, 0.98, 0.05)
			inst.rotation = Vector3(PI * 0.5, 0, 0)
		fig.hands_at = []
		return
	var go := 1.0 if playing else 0.0
	match kind:
		"vln":
			inst.position = Vector3(-0.12, 1.42, 0.2)
			inst.rotation = Vector3(-0.25, -0.55, 0.35)
			var bow := sin(beat * 0.5 + i) * 0.13 * go
			fig.hands_at = [Vector3(-0.3, 1.42, 0.5), Vector3(0.1 + bow, 1.32 - bow * 0.3, 0.26)]
		"tpt":
			var up := 0.05 * sin(beat * 0.25 + i) * go
			inst.position = Vector3(0, 1.55 + up, 0.32)
			inst.rotation = Vector3(-0.12 - up, 0, 0)
			fig.hands_at = [Vector3(-0.05, 1.47 + up, 0.34), Vector3(0.05, 1.5 + up, 0.4)]
		"vih", "gtn":
			var big := kind == "gtn"
			inst.position = Vector3(0.02, 1.05 if big else 1.15, 0.2 if big else 0.16)
			inst.rotation = Vector3(0, 0, 0.9)
			var strum := (absf(sin(beat * (0.5 if big else 1.0) + i)) * (0.08 if big else 0.12)) * go
			fig.hands_at = [Vector3(-0.42 if big else -0.36, 1.38 if big else 1.4, 0.24), Vector3(0.1, (1.05 if big else 1.13) + strum, 0.3)]


func _make() -> void:
	_node = Node3D.new()
	w.add_child(_node)
	_figs.clear()
	for m in MEMBERS:
		var look := Figure.townsman(str(m[0]).hash(), "")
		look.head = 0         # (bare: the Reach's broad hat goes on over the hair, _dress)
		look.coat = 1         # a long coat, black as a charro's
		look.dye = 7
		look.pack = 0
		look.trinket = 0
		look.held = 0
		look.apron = 0
		look.cloak = 0
		look.mask = 0
		look.eyes = 0
		look.neck = 0
		look.trim = 4         # bone-white at the cuffs and collar
		for k in m[3]:
			look[k] = m[3][k]
		var fig := Figure.new().setup(look)
		fig.arms_forward = false
		_node.add_child(fig)
		_dress(fig)
		var inst := _instrument(str(m[2]))
		fig.add_child(inst)
		_figs.append({"fig": fig, "inst": inst, "kind": str(m[2]), "id": m[0]})


func _box(parent: Node3D, size: Vector3, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, at: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = m
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## The Reach's dress over the figure: a broad crowned hat, a turquoise bow at the throat, and silver down the legs.
func _dress(fig: Figure) -> void:
	var felt: Material = w.mat(Color(0.12, 0.1, 0.09), 0.95)
	var silver: Material = w.mat(Color(0.82, 0.82, 0.8), 0.35, 0.1, 0.25, 0.7)
	var turq: Material = w.mat(Color(0.19, 0.66, 0.66), 0.8)
	var hat := Node3D.new()
	hat.position = Vector3(0, 0.09, -0.01)
	(fig.head_node if fig.head_node else fig).add_child(hat)
	if fig.head_node == null:
		hat.position = Vector3(0, 1.75, 0)
	_cyl(hat, 0.38, 0.38, 0.02, Vector3.ZERO, felt)
	_cyl(hat, 0.4, 0.38, 0.05, Vector3(0, 0.02, 0), silver).scale = Vector3(1, 0.4, 1)   # (the stitched rim, turned up)
	_cyl(hat, 0.085, 0.125, 0.22, Vector3(0, 0.12, 0), felt)
	_cyl(hat, 0.128, 0.128, 0.035, Vector3(0, 0.035, 0), silver)
	_box(fig, Vector3(0.16, 0.06, 0.04), Vector3(0, 1.5, 0.15), turq)
	for side in [-1.0, 1.0]:
		for k in 6:
			_box(fig, Vector3(0.025, 0.025, 0.025), Vector3(side * 0.165, 0.2 + k * 0.12, 0.0), silver)


func _instrument(kind: String) -> Node3D:
	var n := Node3D.new()
	var wood: Material = w.mat(Color(0.55, 0.3, 0.14), 0.6)
	var dark: Material = w.mat(Color(0.18, 0.11, 0.07), 0.7)
	var brass: Material = w.mat(Color(0.85, 0.66, 0.28), 0.3, 0.1, 0.25, 0.8)
	match kind:
		"vln":
			_box(n, Vector3(0.2, 0.06, 0.34), Vector3(0, 0, 0), wood)
			_box(n, Vector3(0.04, 0.03, 0.26), Vector3(0, 0.02, 0.28), dark)
			# the bow, in the other hand's reach
			_box(n, Vector3(0.012, 0.012, 0.66), Vector3(0.16, 0.05, -0.02), dark, Vector3(0, 1.2, 0))
		"tpt":
			_cyl(n, 0.012, 0.012, 0.42, Vector3(0, 0, 0.05), brass, Vector3(PI * 0.5, 0, 0))
			_cyl(n, 0.075, 0.015, 0.16, Vector3(0, 0, 0.32), brass, Vector3(PI * 0.5, 0, 0))
			_box(n, Vector3(0.05, 0.09, 0.14), Vector3(0, -0.05, 0.0), brass)
		"vih":
			_box(n, Vector3(0.34, 0.1, 0.4), Vector3(0, 0, 0), wood, Vector3(PI * 0.5, 0, 0))
			_box(n, Vector3(0.36, 0.05, 0.05), Vector3(-0.34, 0, 0), dark)
		"gtn":
			_box(n, Vector3(0.52, 0.22, 0.62), Vector3(0, 0, 0), wood, Vector3(PI * 0.5, 0, 0))
			_box(n, Vector3(0.46, 0.06, 0.06), Vector3(-0.48, 0, 0), dark)
	return n
