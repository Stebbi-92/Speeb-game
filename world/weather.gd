class_name WWeather
extends Node3D
## Seasons and weather over the waste and its sea. Four seasons turn every few days; each brings its
## own run of weather. Ash storms blind and choke, salt frost bites through thin clothes at night,
## rain and gales raise the sea. The host decides the weather and tells the fellowship.

const SEASON_DAYS := 5
## name, [dusk, dawn], weather odds {kind: weight}, a few words when it comes
const SEASONS := [
	{"name": "The Thaw", "dusk": 20.0, "dawn": 5.0, "odds": {"clear": 5, "rain": 4, "gale": 1},
		"text": "The Thaw. Rain comes in off the sea, and the ash turns to mud.",
		"ahead": "The air is softer tonight. The Thaw comes tomorrow: rain, and longer days."},
	{"name": "High Ember", "dusk": 21.0, "dawn": 4.5, "odds": {"clear": 6, "ashstorm": 2, "gale": 1},
		"text": "High Ember. Long days and short nights; the dunes are hotter, and the ash blows.",
		"ahead": "The wind is warm and dry. High Ember comes tomorrow: short nights, and the dunes burn."},
	{"name": "Ashfall", "dusk": 19.5, "dawn": 5.5, "odds": {"clear": 3, "ashstorm": 4, "rain": 2, "gale": 2},
		"text": "Ashfall. The great storms come. Cover your face and keep to shelter.",
		"ahead": "The sky is brown at the edges. Ashfall comes tomorrow: lay in veils, and keep near shelter."},
	{"name": "Salt Frost", "dusk": 18.0, "dawn": 7.0, "odds": {"clear": 3, "frost": 5, "gale": 2},
		"text": "Salt Frost. Long nights, and a cold that kills. Dress warm, and keep a fire.",
		"ahead": "There is rime on the salt this morning. Salt Frost comes tomorrow: dress warm, and stock the fire."},
]
const KINDS := {
	"clear": {"name": "Clear", "fog": 0.0, "swell": 0.4, "wind": 0.4},
	"rain": {"name": "Rain", "fog": 0.006, "swell": 0.8, "wind": 0.6},
	"ashstorm": {"name": "Ash storm", "fog": 0.035, "swell": 0.9, "wind": 0.9},
	"frost": {"name": "Salt frost", "fog": 0.01, "swell": 0.5, "wind": 0.5},
	"gale": {"name": "Gale", "fog": 0.004, "swell": 1.6, "wind": 1.0},
}
const COMING := {
	"clear": "The sky clears.",
	"rain": "Rain is coming in off the sea.",
	"ashstorm": "An ash storm is coming. Cover your face, or find shelter.",
	"frost": "The air turns bitter. Salt frost tonight: dress warm and keep near a fire.",
	"gale": "A gale is rising. The sea will run high.",
}

var w   ## the wasteland
var kind := "clear"
var left := 600.0          ## seconds this weather has left (host only)
var k := 0.0               ## how far it has set in, 0 to 1, eased on each machine
var _rain: GPUParticles3D
var _ash: GPUParticles3D
var _rain_snd: AudioStreamPlayer
var _storm_snd: AudioStreamPlayer
var _hurt_t := 5.0
var sheltered := false     ## under a roof just now: the weather does not reach
var inside := 0.0          ## eases to 1 under a roof: the storm's haze thins indoors
var _roof_t := 0.0
var _hf: GPUParticlesCollisionHeightField3D
var _wind_turn := 0.0
## How wet the ground is (each land its own weather, Phase 2): it soaks up in the rain and dries after, fast where
## the wind and sun reach (the plain's ash, the dunes' sand), slowly under the dead trees. The ground's shader takes
## both and shows each land its own way: the ash turns dark and slick as mud, the sand drinks it and barely darkens,
## the forest floor stays dark and wet longest, and while it does a low mist hangs between the trees.
var wet := 0.0             ## the open ground's, 0 to 1
var wet_slow := 0.0        ## the forest floor's
const SOAK := 60.0         ## seconds of rain to soak the ground through
const DRY := 240.0         ## seconds for the open ground to dry after
const DRY_SLOW := 900.0    ## ...and the forest floor


func setup(world) -> WWeather:
	w = world
	return self


func _ready() -> void:
	if Net.dedicated:
		return
	_rain = _particles(Color(0.7, 0.75, 0.8, 0.5), Vector2(0.03, 0.7), 900, 14.0, 1.0)
	_ash = _particles(Color(0.45, 0.4, 0.36, 0.7), Vector2(0.12, 0.12), 1200, 3.0, 2.5)
	_rain_snd = w.ambient("amb_rain", -60)
	# Drops and flakes stop on whatever is above the ground: a roof keeps them off those under it
	for ps in [_rain, _ash]:
		(ps.process_material as ParticleProcessMaterial).collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_hf = GPUParticlesCollisionHeightField3D.new()
	_hf.size = Vector3(48, 44, 48)
	_hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	_hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	add_child(_hf)
	_storm_snd = w.ambient("amb_storm", -60)


func _particles(c: Color, sz: Vector2, n: int, fall: float, life: float) -> GPUParticles3D:
	var ps := GPUParticles3D.new()
	ps.amount = n
	ps.lifetime = life
	ps.visibility_aabb = AABB(Vector3(-30, -20, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1, 22)
	pm.direction = Vector3(0.2, -1, 0)
	pm.spread = 8.0
	pm.initial_velocity_min = fall * 0.8
	pm.initial_velocity_max = fall * 1.2
	pm.gravity = Vector3(0, -2.0, 0)
	pm.color = c
	ps.process_material = pm
	var q := QuadMesh.new()
	q.size = sz
	# Round, soft, and faded out close to the eye (a shader of its own: see weather_fleck.gdshader)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/weather_fleck.gdshader")
	m.set_shader_parameter("streak", sz.y > sz.x * 2.0)
	q.material = m
	ps.draw_pass_1 = q
	ps.emitting = false
	add_child(ps)
	return ps


static func season_of(day: int) -> int:
	return int(floor((maxi(day, 1) - 1) / float(SEASON_DAYS))) % SEASONS.size()


func season() -> Dictionary:
	return SEASONS[season_of(w.day)]


func dusk() -> float:
	return float(season().dusk)


func dawn() -> float:
	return float(season().dawn)


## The host's turn of the weather: when one runs out, the season picks the next.
func host_tick(delta: float) -> void:
	left -= delta
	_wind_turn += delta
	if left <= 0.0:
		var odds: Dictionary = season().odds
		var total := 0
		for kk in odds:
			total += int(odds[kk])
		var roll := randi_range(1, total)
		var next := "clear"
		for kk in odds:
			roll -= int(odds[kk])
			if roll <= 0:
				next = kk
				break
		# Frost comes by night; by day it is only a cold clear sky
		var secs := randf_range(420.0, 900.0) if next != "clear" else randf_range(600.0, 1200.0)
		w.shared("_w_weather", [next, secs, randf() * TAU])
	elif _wind_turn > 90.0 and w.sea:
		_wind_turn = 0.0
		w.shared("_w_wind", [wrapf(w.sea.wind_ang + randf_range(-0.6, 0.6), -PI, PI)])


func set_kind(next: String, secs: float, wind_ang: float) -> void:
	var was := kind
	kind = next if KINDS.has(next) else "clear"
	left = secs
	if w.sea:
		w.sea.wind_ang = wind_ang
	if was != kind and w.ready_world and not Net.dedicated:
		w.hud.notify(coming_text())


## How a fair day's wind stands: some days near still, some brisk, easing at dawn and dusk. The same on
## every machine (from the world and the clock), so a friend's smoke and your sail tell one story.
func still_k() -> float:
	var t: float = float(w.day) + float(w.clock) / 24.0
	var d0 := int(floor(t))
	var f := t - d0
	var a := _day_wind(d0)
	var b := _day_wind(d0 + 1)
	var day_k := lerpf(a, b, f * f * (3.0 - 2.0 * f))
	var hour: float = float(w.clock)
	var lull := 0.55 if hour < 6.5 or hour > 19.5 else 1.0
	return day_k * lull


var _winds := {}   ## day -> its wind, worked out once (asked twice a frame)

func _day_wind(d: int) -> float:
	var key := Vector2i(int(w.world_seed), d)
	if _winds.has(key):
		return _winds[key]
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(w.world_seed), d, "wind"])
	var v: float = [0.2, 0.6, 1.0, 1.0, 1.3][r.randi() % 5]
	if _winds.size() > 8:
		_winds.clear()
	_winds[key] = v
	return v


## The push on smoke from the wind: a near straight column on a still day, laid over in a gale.
static func wind_push(ang: float, wind: float) -> Vector3:
	return Vector3(cos(ang), 0, sin(ang)) * (0.03 + pow(clampf(wind, 0.0, 1.0), 1.5) * 0.9)


## How the weather looks and sounds here, and what it does to one out in it.
func _process(delta: float) -> void:
	if w.player == null or not w.ready_world:
		return
	var target := 0.0 if kind == "clear" else 1.0
	k = move_toward(k, target, delta / 25.0)
	var spec: Dictionary = KINDS[kind]
	if w.sea:
		var calm: Dictionary = KINDS.clear
		w.sea.swell = lerpf(float(calm.swell), float(spec.swell), k)
		w.sea.wind = lerpf(float(calm.wind) * still_k(), float(spec.wind), k)
		WFire.gust = wind_push(w.sea.wind_ang, w.sea.wind)
	if Net.dedicated:
		return
	tick_wet(delta)
	var at: Vector3 = w.player.global_position
	for ps in [_rain, _ash]:
		ps.global_position = at + Vector3(0, 12, 0)
	if _hf:
		_hf.global_position = Vector3(snappedf(at.x, 4.0), at.y + 4.0, snappedf(at.z, 4.0))
	# In a hall, or under a roof of one's own (the rain would come through the boards), none falls
	var in_hall: bool = w.hall != null and w.hall.inside(at)
	var under: bool = in_hall or (sheltered and inside > 0.5)
	# On the Frostmark the rain comes as snow, and an ash storm as a blizzard (each land its own weather)
	var snow := snowing()
	_rain.emitting = k > 0.3 and kind in ["rain", "gale"] and not under and not snow
	# Over the Rust Dunes and the Sunward Reach the rain falls thin, most of it gone before it lands (WLands)
	_rain.amount_ratio = lerpf(1.0, 0.3, _dunes_k())
	_ash.emitting = k > 0.3 and (kind in ["ashstorm", "frost"] or snow) and not under
	# Dimmed with the daylight, so flakes do not glare white in the dark
	var lit: float = clampf(float(w.sun.light_energy) / 1.45, 0.12, 1.0) if w.get("sun") else 1.0
	var ac := Color(0.45, 0.4, 0.36, 0.7) if kind == "ashstorm" else Color(0.92, 0.94, 0.96, 0.8)
	if kind == "ashstorm" and sand():
		ac = Color(0.7, 0.42, 0.24, 0.75)   # in the Rust Dunes the storm is red sand, on the Reach red dust
	if snow:
		ac = Color(0.95, 0.97, 1.0, 0.85)
	_ash.process_material.color = Color(ac.r * lit, ac.g * lit, ac.b * lit, ac.a)
	_rain.process_material.color = Color(0.7 * lit, 0.75 * lit, 0.8 * lit, 0.5)
	var driven := kind in ["ashstorm", "gale"]
	_ash.process_material.initial_velocity_min = 2.0 if driven else 1.0
	var wa: float = w.sea.wind_ang if w.sea else 0.0
	_ash.process_material.direction = Vector3(cos(wa) * 2.0, -1.0, sin(wa) * 2.0) if driven else Vector3(0.1, -1, 0)
	_rain_snd.volume_db = move_toward(_rain_snd.volume_db, (-26.0 if sheltered else -14.0 - 8.0 * _dunes_k()) if kind == "rain" and k > 0.2 and not in_hall and not snow else -60.0, delta * 15.0)
	_storm_snd.volume_db = move_toward(_storm_snd.volume_db, (-18.0 if sheltered else -10.0) if kind in ["gale", "ashstorm"] and k > 0.2 and not in_hall else -60.0, delta * 15.0)
	_roof_t -= delta
	if _roof_t <= 0.0:
		_roof_t = 0.5
		sheltered = k > 0.0 and _roofed(at)
	# Indoors (a roof overhead, or in a settlement's hall) the storm's haze and dimming ease off
	inside = move_toward(inside, 1.0 if sheltered else 0.0, delta / 1.5)
	_hurt_t -= delta
	if _hurt_t <= 0.0:
		_hurt_t = 5.0
		_harm(at, w.base_at(at, 0.0) >= 0 or w.settlement_at(at, 0.0) != "" or sheltered)


## Fog and colour laid over the time of day: called after the sun is set for the hour.
func apply_env(env: Environment, night_k: float) -> void:
	if k <= 0.0:
		var ls = w.get("lands")
		if ls != null and ls.land == "forest" and mist_k() > 0.0:
			env.fog_density = maxf(env.fog_density, 0.012 * mist_k() * float(ls.forest_k) * (1.0 - 0.65 * inside))
		return
	var spec: Dictionary = KINDS[kind]
	var kk := k * (1.0 - 0.65 * inside)
	# The dead trees break a storm's wind: under them it is half the haze (WLands)
	var lands = w.get("lands")
	if kind in ["ashstorm", "gale"] and lands != null and lands.land == "forest":
		kk *= lerpf(1.0, 0.5, lands.forest_k)
	env.fog_density = lerpf(env.fog_density, maxf(env.fog_density, float(spec.fog)), kk)
	# After the rain the forest floor steams: a low mist while it is still wet (see tick_wet)
	if lands != null and lands.land == "forest":
		env.fog_density = maxf(env.fog_density, 0.012 * mist_k() * (1.0 - 0.65 * inside))
	var tint := (Color(0.55, 0.33, 0.2) if sand() else Color(0.42, 0.36, 0.3)) if kind == "ashstorm" else (Color(0.62, 0.66, 0.7) if kind in ["frost", "rain", "gale"] else env.fog_light_color)
	if snowing():
		tint = Color(0.78, 0.82, 0.88)   # a white-out on the Frostmark
	elif shore() == "steppe" and kind in ["rain", "gale", "ashstorm"]:
		tint = Color(0.46, 0.4, 0.58)    # the Steppe's storms are purple (the art bible)
	env.fog_light_color = env.fog_light_color.lerp(tint.lerp(Color(0.01, 0.01, 0.014), night_k), kk * 0.7)
	env.ambient_light_energy *= lerpf(1.0, 0.7 if kind == "ashstorm" else 0.85, kk)


## The ground soaks in the rain and dries after, and the ground's shader is told (see wet).
func tick_wet(delta: float) -> void:
	var raining := kind in ["rain", "gale"] and k > 0.3
	if raining:
		var up := delta / SOAK * k
		wet = minf(1.0, wet + up)
		wet_slow = minf(1.0, wet_slow + up)
	else:
		wet = maxf(0.0, wet - delta / DRY)
		wet_slow = maxf(0.0, wet_slow - delta / DRY_SLOW)
	var gm = w._m.get("ground") if w.get("_m") != null else null
	if gm is ShaderMaterial:
		gm.set_shader_parameter("wet", wet)
		gm.set_shader_parameter("wet_slow", wet_slow)


## How thick the forest's after-rain mist is: it rises as the rain stops and thins as the floor dries.
func mist_k() -> float:
	var raining := kind in ["rain", "gale"] and k > 0.3
	return 0.0 if raining else smoothstep(0.05, 0.6, wet_slow)


func _dunes_k() -> float:
	var lands = w.get("lands")
	if lands != null and lands.land == "sun":
		return float(lands.shore_k)   # the Sunward Reach is as dry
	return float(lands.dunes_k) if lands != null and lands.land == "dunes" else 0.0


## What is said when the weather turns, as it comes to the land underfoot.
func coming_text() -> String:
	match [shore(), kind]:
		["frost", "rain"]:
			return "Snow is coming down off the ice."
		["frost", "gale"]:
			return "A gale is rising off the ice, full of snow."
		["frost", "ashstorm"]:
			return "A blizzard is coming. Dress warm, or find shelter."
		["sun", "ashstorm"]:
			return "The sky goes red at the edge. A dust storm is coming. Cover your face, or find shelter."
		["sun", "rain"]:
			return "A thin rain comes over the mesas. Most of it will not reach the ground."
		["steppe", "gale"], ["steppe", "rain"]:
			return "The sky goes purple over the grass. A storm is coming."
	if kind == "ashstorm" and sand():
		return "A sand storm is coming. Cover your face, or find shelter."
	return str(COMING[kind])


## The Far Shore underfoot ("frost", "sun", "steppe"), or "".
func shore() -> String:
	var lands = w.get("lands")
	return str(lands.land) if lands != null and str(lands.land) in WLands.SHORES else ""


## Whether what falls here is snow: rain, a gale or an ash storm, on the Frostmark.
func snowing() -> bool:
	return shore() == "frost" and kind in ["rain", "gale", "ashstorm"]


## Whether the weather now asks something of one standing here.
func hardship(at: Vector3) -> String:
	if k < 0.6:
		return ""
	var wn: Dictionary = WArms.worn(w.arms)
	match kind:
		"ashstorm":
			if shore() == "frost":
				# A blizzard: not a choking but a cold that cuts, as the frost's
				if float(wn.warm) < (1.0 if w.power_k("ember") > 0.0 else 2.0) and not w.near_fire(at) and not w.power_is("ember"):
					return "The blizzard cuts through you.  Dress warm, or keep near a fire."
				return ""
			if not wn.covered and not w.power_is("ember"):
				return ("The dust" if shore() == "sun" else "The sand" if sand() else "The ash") + " chokes you.  Cover your face, or get under a roof."
		"frost":
			if w.night and float(wn.warm) < (1.0 if w.power_k("ember") > 0.0 else 2.0) and not w.near_fire(at) and not w.power_is("ember"):
				return "The frost bites.  Dress warm, or keep near a fire."
	return ""


func _harm(at: Vector3, under: bool) -> void:
	if w.downed or under or w.gentle_at(at):
		return
	var why := hardship(at)
	if why == "":
		return
	var pl = w.player
	# Drink makes the frost feel warmer and bite harder (WAlchemy.cold_mult)
	var cold: float = w.alchemy.cold_mult() if kind == "frost" and w.get("alchemy") != null else 1.0
	pl.health = maxf(1.0, pl.health - (2.5 if kind == "ashstorm" and shore() != "frost" else 3.0 * cold))
	w.hud.set_health(pl.health / pl.max_health, true)
	if kind == "frost":
		pl.stamina = maxf(0.0, pl.stamina - 15.0)


## What the fellowship sees on the clock: the season, and the weather if any.
func label(with_season := true) -> String:
	var t := str(season().name) if with_season else ""
	if kind != "clear" and k > 0.3:
		var wk := str(KINDS[kind].name)
		if kind == "ashstorm" and sand():
			wk = "Dust storm" if shore() == "sun" else "Sand storm"
		elif snowing():
			wk = "Blizzard" if kind == "ashstorm" else "Snow" if kind == "rain" else "Snow and gale"
		t = wk if t == "" else t + ",  " + wk.to_lower()
	return t


## Whether the storm here is of red sand: an ash storm, seen in the Rust Dunes or on the Sunward Reach (WLands).
func sand() -> bool:
	var lands = w.get("lands")
	return lands != null and lands.land in ["dunes", "sun"]


## Whether there is a roof (or anything solid) over this spot: a hut keeps the weather off.
## Something was built or taken down nearby: the rain's picture of what is overhead is drawn again.
func roofs_changed() -> void:
	if _hf == null:
		return
	_hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_ALWAYS
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_hf):
		_hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED


func _roofed(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at + Vector3(0, 20.0, 0), 1)
	if w.player is CollisionObject3D:
		q.exclude = [w.player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
