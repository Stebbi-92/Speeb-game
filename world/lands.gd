class_name WLands
extends Node3D
## Each land its own world (overhaul Phase 2, Stefan, 25 December: "the player should be in a completely
## different environment when he enters another biome"). WAir gives each land its haze; this gives it its sky
## and light (the art bible's palette by land), its signature sight, the character of its wind, and the one way
## it changes how it is played. The lands a new player meets before the third beacon come first:
##   The Ash Plains: clear blue sky over warm grey ash; ash devils walk the plain on fair days, and one stepped
##     into drops what the wind carried.
##   The Rust Dunes: a pale hard sky and a white sun; sand smokes off the crests in the wind; the sand is soft off
##     the roads, slowest uphill, so a pilgrim keeps to the roads or rides; an ash storm here is a sand storm.
##   The Dead Forest: a hazy teal sky and a dim green sun; light falls in shafts between the trees; the trees
##     swallow sound, so a shot here wakes foes half as far off, and the wind is hushed.
## Each has its own sound, under the wind (WLands' spot sounds; the beds are in Wasteland._place_sounds; the sounds
## are made by tools/make_land_sounds.py):
##   The Ash Plains: an open breath of wind with dry ash whispering in it and a cinder crust ticking; a devil roars
##     as it turns, heard from where it walks.
##   The Rust Dunes: sand hissing over sand as hard as the wind blows; a trickle down a slip face now and then, and
##     on a windy day a far dune's face sliding with a long low boom.
##   The Dead Forest: the leaves and, after dark, the insects; dead trunks creak as they lean in the wind, and now
##     and then a dead limb gives way somewhere off in the trees and falls.
##   The Salt Flats: a thin high wind over nothing at all, the crust ticking in the sun; far off, the crust splits
##     with a bright ringing crack, the more as it cools at dusk and through the night.
##   The Tar Marsh: under the water and the insects, the tar's slow murmur and gulp; near by, a big bubble heaves up
##     and bursts.
##   The Basalt Heights: the ground's low rumble from far under, a vent hissing; a vent lets go a long hiss of steam,
##     and stones come loose and clatter down a scree, the more in a wind.
## The Far Shores (the audit of 31 December) are lands of their own, whole wherever their ground is:
##   The Frostmark: a huge pale sky and a long low sun, every shadow blue; green-violet lights hang in the night sky;
##     its bed is a cold wind and far steam, its spot sounds a geyser and the glacier groaning up a valley.
##   The Sunward Reach: the most saturated sky in the game; a glare shimmers on the canyon floors at noon; a hot thin
##     wind and the insects by day, the rock ticking as it cools after dark, pebbles down the canyon walls.
##   The Pale Steppe: wide and pale; the wind runs over the tall grass in waves (WGrowth); the grass's bed, gusts
##     through it, and its bell posts heard far off in the wind (Wasteland._steppe_tick).
## Their weather is their own too (WWeather.snowing, sand), and each has its way, told on landing (WAY).
## Frame cost: everything that searches the land runs twice a second; each frame only eases a few numbers, moves
## at most three ash devils and turns at most fourteen flat cards.

## The day sky and light of each land: overhead, the horizon, the sun's colour, its strength, the sky's light on
## the ground, and the exposure (the Salt Flats set down, as the bible asks). Dawn, dusk and night lay over this.
## The overhead colours keep the 0.41 sky's depth: each is the bible's sky hue scaled as the Ash Plains' is.
const SKY := {
	"ash": {"top": Color(0.27, 0.44, 0.72), "hor": Color(0.8, 0.7, 0.57), "sun": Color(1.0, 0.86, 0.68), "sun_k": 1.0, "amb": 1.0, "exp": 1.0},
	"dunes": {"top": Color(0.34, 0.5, 0.76), "hor": Color(0.9, 0.7, 0.52), "sun": Color(1.0, 0.94, 0.82), "sun_k": 1.12, "amb": 1.06, "exp": 0.96},
	"forest": {"top": Color(0.31, 0.45, 0.55), "hor": Color(0.56, 0.64, 0.58), "sun": Color(0.93, 0.93, 0.74), "sun_k": 0.8, "amb": 0.72, "exp": 1.05},
	"salt": {"top": Color(0.16, 0.3, 0.68), "hor": Color(0.86, 0.88, 0.9), "sun": Color(1.0, 0.97, 0.9), "sun_k": 1.05, "amb": 1.1, "exp": 0.72},
	"marsh": {"top": Color(0.44, 0.44, 0.36), "hor": Color(0.64, 0.62, 0.5), "sun": Color(0.95, 0.9, 0.66), "sun_k": 0.8, "amb": 0.9, "exp": 1.0},
	"basalt": {"top": Color(0.3, 0.35, 0.66), "hor": Color(0.58, 0.52, 0.6), "sun": Color(1.0, 0.84, 0.66), "sun_k": 1.0, "amb": 0.9, "exp": 1.0},
	# The Far Shores (the art bible's table): the Frostmark's huge pale sky and long low sun, every shadow blue; the
	# Sunward Reach's enormous saturated blue, the most saturated land in the game; the Pale Steppe wide and pale
	"frost": {"top": Color(0.33, 0.48, 0.7), "hor": Color(0.8, 0.85, 0.9), "sun": Color(1.0, 0.86, 0.68), "sun_k": 0.86, "amb": 1.08, "exp": 0.96},
	"sun": {"top": Color(0.17, 0.38, 0.78), "hor": Color(0.7, 0.76, 0.86), "sun": Color(1.0, 0.93, 0.78), "sun_k": 1.15, "amb": 1.04, "exp": 0.92},
	"steppe": {"top": Color(0.4, 0.52, 0.7), "hor": Color(0.86, 0.84, 0.76), "sun": Color(1.0, 0.94, 0.82), "sun_k": 1.0, "amb": 1.04, "exp": 0.98},
}
## Each land's own dawn and dusk, laid over its day sky by the hour (Wasteland._apply_time; the art bible's hour
## table: dawn peach and pale gold with low mist, dusk rose, coral and violet, then the blue hour and the night):
## the sky overhead and at the horizon at dawn and at dusk, the low sun's colour at each, how thick the dawn mist
## lies, and the land's own grade by day (a tint over the picture: the dunes warm, the forest green and cool).
## Ash Plains: the 0.41 sky, rose and coral. Rust Dunes: a pale gold dawn, a red dusk over red sand. Dead Forest:
## a grey-green dawn in thick mist, a dusk of muted gold through the teal.
const HOURS := {
	"ash": {"dawn_top": Color(0.4, 0.42, 0.62), "dawn_hor": Color(1.0, 0.72, 0.52), "dusk_top": Color(0.36, 0.3, 0.5), "dusk_hor": Color(0.98, 0.42, 0.26),
		"dawn_sun": Color(1.0, 0.74, 0.5), "dusk_sun": Color(1.0, 0.55, 0.3), "mist": 0.006, "grade": Color(1.0, 1.0, 1.0)},
	"dunes": {"dawn_top": Color(0.46, 0.54, 0.76), "dawn_hor": Color(1.0, 0.8, 0.5), "dusk_top": Color(0.42, 0.26, 0.42), "dusk_hor": Color(1.0, 0.32, 0.14),
		"dawn_sun": Color(1.0, 0.84, 0.56), "dusk_sun": Color(1.0, 0.46, 0.22), "mist": 0.002, "grade": Color(1.03, 1.0, 0.95)},
	"forest": {"dawn_top": Color(0.38, 0.47, 0.54), "dawn_hor": Color(0.84, 0.82, 0.64), "dusk_top": Color(0.3, 0.33, 0.44), "dusk_hor": Color(0.86, 0.58, 0.36),
		"dawn_sun": Color(0.98, 0.88, 0.62), "dusk_sun": Color(0.96, 0.66, 0.38), "mist": 0.014, "grade": Color(0.97, 1.02, 0.99)},
	"salt": {"dawn_top": Color(0.3, 0.38, 0.7), "dawn_hor": Color(1.0, 0.84, 0.72), "dusk_top": Color(0.34, 0.28, 0.56), "dusk_hor": Color(0.98, 0.5, 0.4),
		"dawn_sun": Color(1.0, 0.8, 0.6), "dusk_sun": Color(1.0, 0.58, 0.36), "mist": 0.004, "grade": Color(1.0, 1.0, 1.0)},
	"marsh": {"dawn_top": Color(0.44, 0.44, 0.4), "dawn_hor": Color(0.8, 0.74, 0.54), "dusk_top": Color(0.36, 0.32, 0.36), "dusk_hor": Color(0.86, 0.5, 0.26),
		"dawn_sun": Color(1.0, 0.8, 0.5), "dusk_sun": Color(1.0, 0.56, 0.28), "mist": 0.014, "grade": Color(1.0, 1.0, 1.0)},
	"basalt": {"dawn_top": Color(0.38, 0.38, 0.64), "dawn_hor": Color(0.96, 0.7, 0.6), "dusk_top": Color(0.34, 0.26, 0.52), "dusk_hor": Color(0.96, 0.38, 0.3),
		"dawn_sun": Color(1.0, 0.74, 0.52), "dusk_sun": Color(1.0, 0.5, 0.3), "mist": 0.004, "grade": Color(1.0, 1.0, 1.0)},
	# The Frostmark: a long gold dawn over steam, a cold rose dusk, the picture cool (shadows go blue). The Reach: a
	# hot copper dawn, a blood-red dusk over the canyons, warm and rich. The Steppe: a pale straw dawn with mist on the
	# rivers, a long amber dusk over the grass.
	"frost": {"dawn_top": Color(0.4, 0.46, 0.66), "dawn_hor": Color(1.0, 0.82, 0.6), "dusk_top": Color(0.34, 0.34, 0.56), "dusk_hor": Color(0.96, 0.6, 0.5),
		"dawn_sun": Color(1.0, 0.82, 0.58), "dusk_sun": Color(1.0, 0.62, 0.42), "mist": 0.01, "grade": Color(0.96, 0.99, 1.04)},
	"sun": {"dawn_top": Color(0.34, 0.42, 0.72), "dawn_hor": Color(1.0, 0.66, 0.4), "dusk_top": Color(0.4, 0.24, 0.42), "dusk_hor": Color(1.0, 0.3, 0.16),
		"dawn_sun": Color(1.0, 0.72, 0.44), "dusk_sun": Color(1.0, 0.42, 0.2), "mist": 0.0, "grade": Color(1.04, 0.99, 0.93)},
	"steppe": {"dawn_top": Color(0.44, 0.5, 0.68), "dawn_hor": Color(0.98, 0.86, 0.64), "dusk_top": Color(0.4, 0.32, 0.5), "dusk_hor": Color(0.98, 0.62, 0.34),
		"dawn_sun": Color(1.0, 0.84, 0.6), "dusk_sun": Color(1.0, 0.6, 0.32), "mist": 0.012, "grade": Color(1.0, 1.0, 0.98)},
}
## How the wind sounds in each land: [loudness, pitch]. Open and hissing on the dunes, hushed under the trees.
const WIND := {"ash": [1.0, 1.0], "dunes": [1.35, 1.06], "forest": [0.45, 0.82], "salt": [1.1, 1.0], "marsh": [0.8, 0.92], "basalt": [1.2, 0.96],
	"frost": [1.15, 0.88], "sun": [0.9, 1.08], "steppe": [1.3, 1.0]}
## The Far Shores: each a land of its own, its sky, light and wind whole wherever its ground is (never blended
## with the waste's lands, whose noise runs on under the sea and means nothing out there).
const SHORES := ["frost", "sun", "steppe"]
## The land's way, told once when a pilgrim first comes into it (after the land's own words, see Wasteland).
const WAY := {
	"ash": "On fair days ash devils walk the plain. Step into one, and the wind drops what it carried.",
	"dunes": "Off the roads the sand is soft and slow, worst uphill. Keep to the roads, or ride.",
	"forest": "The trees swallow sound. A shot here carries half as far.",
	"salt": "Nothing stands between you and anything out here. A shot carries half again as far.",
	"marsh": "The tar takes fire. Flame out here burns wider, and longer.",
	"basalt": "The black stone hides you after dark. At night they see you from less far off.",
	"frost": "Rain falls as snow here, and a storm is a blizzard that cuts through thin clothes. Keep near a fire.",
	"sun": "Rain barely reaches the ground. When the sky goes red at the edge, a dust storm is coming: cover your face.",
	"steppe": "The grass hides the land. Listen for the bell posts: the wind rings them, and the lost can walk to the sound.",
}
const TAR_WIDE := 1.4      ## how much wider a fire burns on the Tar Marsh
const TAR_LONG := 1.6      ## and how much longer
const DARK_HIDE := 0.65    ## how far a foe makes a pilgrim out at night on the Basalt Heights, against elsewhere
const CARRY := 1.5         ## how far a loud thing carries out on the Salt Flats, against the open
## The other three lands' sights (Phase 3 and 4): each a few cards laid about the pilgrim, as the forest's shafts are
const MIRAGES := 6         ## the salt's water on the horizon, by day
const WISPS := 6           ## the marsh lights, after dark
const EMBERS := 14         ## sparks rising from the basalt's cracks
const HUSH := 0.5          ## how far a loud thing carries in the Dead Forest, against the open
const SOFT := 0.84         ## a walker's pace off the road in the Rust Dunes, on the flat
const SOFT_UP := 0.62      ## and straight up a dune's face
const DEVIL_CELL := 260.0  ## the plain is cut in squares; each may raise an ash devil in each turn of the wind
const DEVIL_TURN := 100.0  ## seconds of the day's clock in each turn
const DEVIL_MAX := 3
const DEVIL_R := 3.2       ## a pilgrim this near a devil's foot is in it
const SHAFTS := 14
## The land's spot sounds: seconds between one and the next [least, most], and how far off they are heard [near, far].
const SPOT_EVERY := {"forest": Vector2(8.0, 20.0), "dunes": Vector2(12.0, 28.0), "salt": Vector2(14.0, 32.0),
	"marsh": Vector2(6.0, 16.0), "basalt": Vector2(9.0, 22.0), "frost": Vector2(12.0, 30.0), "sun": Vector2(10.0, 24.0),
	"steppe": Vector2(7.0, 18.0)}
const SPOT_AT := {"land_creak": Vector2(18.0, 45.0), "land_crack": Vector2(45.0, 110.0), "land_slide": Vector2(16.0, 40.0),
	"land_dunesong": Vector2(90.0, 220.0), "land_saltcrack": Vector2(60.0, 200.0), "land_tarpop": Vector2(8.0, 26.0),
	"land_vent": Vector2(35.0, 110.0), "land_rockfall": Vector2(40.0, 120.0), "land_icegroan": Vector2(120.0, 260.0),
	"land_geyser": Vector2(60.0, 160.0), "land_rockping": Vector2(15.0, 45.0), "land_canyonfall": Vector2(40.0, 110.0),
	"land_grassrun": Vector2(10.0, 30.0)}
const SPOT_DB := {"land_creak": -8.0, "land_crack": -4.0, "land_slide": -10.0, "land_dunesong": -2.0, "land_saltcrack": -4.0,
	"land_tarpop": -9.0, "land_vent": -5.0, "land_rockfall": -6.0, "land_icegroan": -4.0, "land_geyser": -5.0,
	"land_rockping": -8.0, "land_canyonfall": -6.0, "land_grassrun": -9.0}
const PLUMES := 6
const AURORAS := 2         ## the Frostmark's curtains of light at night
const AURORA_OFF := Vector3(0.0, 300.0, -560.0)   ## where they hang from the pilgrim: high, and off to the north
## Each sight's colour by land: the salt's mirage is pale sky lying on the flat, the Reach's is glass glare
const MIRAGE_TINT := {"salt": Color(0.78, 0.86, 1.0), "sun": Color(1.0, 0.91, 0.66)}

var w
var land := ""                ## the land underfoot ("" in a hall, at sea or on a far shore)
var top := Color(0.27, 0.44, 0.72)
var hor := Color(0.8, 0.7, 0.57)
var sun_col := Color(1.0, 0.86, 0.68)
var sun_k := 1.0
var amb := 1.0
var expo := 1.0
var wind_k := 1.0
var hour := HOURS.ash.duplicate()   ## the land's dawn, dusk, mist and grade just now (HOURS), eased like the sky
var wind_pitch := 1.0
var soft := 1.0               ## the dunes' drag on a walker's pace just now (1 = none)
var forest_k := 0.0           ## how far into the Dead Forest the pilgrim stands, 0 to 1
var dunes_k := 0.0
var ash_k := 0.0
var devils: Array = []        ## the ash devils near: {id, a (start), d (way), v (speed), t0, life}
var _want := {}
var _t := 0.0
var _devil_mesh: Array = []   ## MeshInstance3D, one for each devil shown
var _devil_mat: ShaderMaterial
var _shafts: MultiMeshInstance3D
var _shaft_at := Vector3.INF  ## where the shafts were last laid about
var _shaft_a := PackedFloat32Array()
var _plumes: MultiMeshInstance3D
var _plume_at := Vector3.INF
var _plume_a := PackedFloat32Array()
var _plume_want := 0.0
var _met := {}                ## devils this pilgrim has stood in (each gives once)
var _devil_snd: Array = []    ## AudioStreamPlayer3D, one on each devil shown: its roar as it turns
var _spot_t := 6.0            ## until the land's next spot sound
var spots_heard := {}
var salt_k := 0.0
var marsh_k := 0.0
var basalt_k := 0.0
var shore_k := 0.0            ## 1 on a Far Shore's own ground (land is then "frost", "sun" or "steppe")
var _mirage: MultiMeshInstance3D
var _wisps: MultiMeshInstance3D
var _embers: MultiMeshInstance3D
var _sight_at := {}           ## each sight's centre when last laid, so it is laid again only as the pilgrim walks on
var _sight_a := {}            ## each sight's strength just now, eased
var _wisp_at: Array = []      ## each marsh light's home, and where it has drifted to
var _ember_at: Array = []     ## each ember's crack, and when it rose (seconds of play)
var _aurora: Array = []       ## MeshInstance3D, the Frostmark's curtains of light
var _mirage_land := "salt"    ## whose mirage the cards are tinted for just now         ## (testing aid) name -> how many of the land's spot sounds were played


func setup(world) -> WLands:
	w = world
	return self


## The waste's six lands' sway at a place: none at all past the waste's rim, where the isles and the Far Shores
## have their own ground (the waste's noise runs on out there under the sea, and would give a Frostmark slope the
## forest's hush or a Steppe ford the salt's carry).
func waste_wts(x: float, z: float) -> PackedFloat32Array:
	if maxf(absf(x), absf(z)) > WTerrain.N * WTerrain.CELL * 0.5:
		var none := PackedFloat32Array()
		none.resize(6)
		none.fill(0.0)
		return none
	return w.terrain.weights(x, z)


func _ready() -> void:
	_want = SKY.ash.duplicate()
	if Net.dedicated:
		return
	var noise := NoiseTexture2D.new()
	noise.width = 128
	noise.height = 128
	noise.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.035
	fn.fractal_octaves = 3
	noise.noise = fn
	_devil_mat = ShaderMaterial.new()
	_devil_mat.shader = load("res://world/ash_devil.gdshader")
	_devil_mat.set_shader_parameter("noise", noise)
	var cyl := CylinderMesh.new()
	cyl.top_radius = 6.0
	cyl.bottom_radius = 1.2
	cyl.height = 30.0
	cyl.radial_segments = 14
	cyl.rings = 6
	cyl.cap_top = false
	cyl.cap_bottom = false
	for i in DEVIL_MAX:
		var mi := MeshInstance3D.new()
		mi.mesh = cyl
		mi.material_override = _devil_mat.duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_devil_mesh.append(mi)
		# Its roar, from itself, heard as it walks the plain (the cylinder is 30 m tall: low on it, by the ground)
		var snd := AudioStreamPlayer3D.new()
		var st = load("res://assets/audio/land_whirl.ogg").duplicate()
		st.loop = true
		snd.stream = st
		snd.bus = "World"
		snd.unit_size = 9.0
		snd.max_distance = 140.0
		snd.volume_db = -60.0
		snd.position = Vector3(0, -12.0, 0)
		mi.add_child(snd)
		_devil_snd.append(snd)
	_shafts = _cards(SHAFTS, Color(1.0, 0.95, 0.78), 0.0, 0.0, 0.2, noise)
	(_shafts.material_override as ShaderMaterial).set_shader_parameter("sky_fade", 1.0)
	_shaft_a.resize(SHAFTS)
	_shaft_a.fill(0.0)
	_plumes = _cards(PLUMES, Color(0.84, 0.6, 0.42), 0.9, 1.0, 0.45, noise)
	_plume_a.resize(PLUMES)
	_plume_a.fill(0.0)
	# The salt's mirage: pale sky lying on the ground far off, shimmering; gone as one walks up to it
	_mirage = _cards(MIRAGES, Color(0.78, 0.86, 1.0), 0.35, 0.6, 0.5, noise)
	(_mirage.material_override as ShaderMaterial).set_shader_parameter("near", 55.0)
	(_mirage.material_override as ShaderMaterial).set_shader_parameter("clear", 95.0)
	# The marsh lights: the art bible's sick green, glowing; the basalt's embers: its molten red
	_wisps = _cards(WISPS, Color(0.56, 0.8, 0.23), 0.0, 0.0, 1.6, noise)
	(_wisps.material_override as ShaderMaterial).set_shader_parameter("near", 1.0)
	(_wisps.material_override as ShaderMaterial).set_shader_parameter("clear", 4.0)
	_embers = _cards(EMBERS, Color(1.0, 0.42, 0.2), 0.0, 0.0, 1.8, noise)
	(_embers.material_override as ShaderMaterial).set_shader_parameter("near", 1.0)
	(_embers.material_override as ShaderMaterial).set_shader_parameter("clear", 3.0)
	for s in ["mirage", "wisps", "embers", "aurora"]:
		_sight_a[s] = 0.0
	# The Frostmark's lights in the night sky: two long curtains hung high off to the north, one behind the other
	for i in AURORAS:
		var pm := PlaneMesh.new()
		pm.orientation = PlaneMesh.FACE_Z
		pm.size = Vector2(1300.0 - i * 300.0, 230.0 - i * 50.0)
		pm.subdivide_width = 48
		var am := ShaderMaterial.new()
		am.shader = load("res://world/aurora.gdshader")
		am.set_shader_parameter("noise", noise)
		am.set_shader_parameter("seed", 3.1 * i)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-900, -300, -400), Vector3(1800, 600, 800))
		mi.visible = false
		add_child(mi)
		_aurora.append(mi)


## A set of flat cards that turn about their own length to face the eye (world/land_veil.gdshader).
func _cards(n: int, c: Color, scroll: float, grain: float, thick: float, noise: Texture2D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0, -1000, 0)))
		mm.set_instance_color(i, Color(1, 1, 1, 0))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/land_veil.gdshader")
	mat.set_shader_parameter("tint", c)
	mat.set_shader_parameter("scroll", scroll)
	mat.set_shader_parameter("grain", grain)
	mat.set_shader_parameter("thick", thick)
	mat.set_shader_parameter("noise", noise)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The cards are laid about the pilgrim: never let the engine cull them by a box drawn before they moved
	mi.custom_aabb = AABB(Vector3(-4000, -500, -4000), Vector3(8000, 1500, 8000))
	mi.visible = false
	add_child(mi)
	return mi


## Seconds of the day's clock since the world began: the same on every machine, so a friend sees the same devils.
func clock_s() -> float:
	return (float(w.day) * 24.0 + float(w.clock)) * float(Wasteland.DAY_SECONDS) / 24.0


func _process(delta: float) -> void:
	if w == null or w.player == null or w.terrain == null:
		return
	var p: Vector3 = w.player.global_position
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_survey(p)
	var e := minf(1.0, delta * 0.6)
	top = top.lerp(_want.top, e)
	hor = hor.lerp(_want.hor, e)
	sun_col = sun_col.lerp(_want.sun, e)
	sun_k = lerpf(sun_k, float(_want.sun_k), e)
	amb = lerpf(amb, float(_want.amb), e)
	expo = lerpf(expo, float(_want.exp), e)
	wind_k = lerpf(wind_k, float(_want.wind[0]), e)
	wind_pitch = lerpf(wind_pitch, float(_want.wind[1]), e)
	for key in hour:
		var v = _want.hour[key]
		hour[key] = (hour[key] as Color).lerp(v, e) if v is Color else lerpf(float(hour[key]), float(v), e)
	if Net.dedicated:
		return
	_devils_tick(p, delta)
	_shafts_tick(delta)
	_plumes_tick(delta)
	_sights_tick(delta)


## Twice a second: which land holds sway here, and the sky, light and wind it wants; the dunes' drag; the devils near.
func _survey(p: Vector3) -> void:
	var under: bool = w.hall != null and w.hall.inside(p)
	var bn: String = "" if under else str(w.land_at(p))
	land = bn if SKY.has(bn) else ""
	var wts: PackedFloat32Array = waste_wts(p.x, p.z)
	var want := {"top": Color(0, 0, 0), "hor": Color(0, 0, 0), "sun": Color(0, 0, 0), "sun_k": 0.0, "amb": 0.0, "exp": 0.0, "wind": [0.0, 0.0]}
	shore_k = 1.0 if land in SHORES else 0.0
	if land == "" or land in SHORES:
		var own: String = land if land != "" else "ash"
		want = SKY[own].duplicate()
		want.wind = (WIND[own] as Array).duplicate() if land != "" else [1.0 if not under else 0.2, 1.0]
		want.hour = HOURS[own].duplicate()
		forest_k = 0.0
		dunes_k = 0.0
		ash_k = 0.0
		salt_k = 0.0
		basalt_k = 0.0
		marsh_k = 0.0
	else:
		var hr := {}
		for key in HOURS.ash:
			hr[key] = Color(0, 0, 0) if HOURS.ash[key] is Color else 0.0
		want.hour = hr
		var tot := 0.0
		for i in 6:
			tot += wts[i]
		for i in 6:
			var b: String = WTerrain.BIOMES[i]
			for key in hr:
				hr[key] += HOURS[b][key] * wts[i] / maxf(tot, 0.001)
			var s: Dictionary = SKY[b]
			var k := wts[i]
			want.top += s.top * k
			want.hor += s.hor * k
			want.sun += s.sun * k
			want.sun_k += float(s.sun_k) * k
			want.amb += float(s.amb) * k
			want.exp += float(s.exp) * k
			want.wind[0] += float(WIND[b][0]) * k
			want.wind[1] += float(WIND[b][1]) * k
		forest_k = wts[3]
		dunes_k = wts[1]
		ash_k = wts[0]
		salt_k = wts[2]
		basalt_k = wts[4]
		marsh_k = wts[5]
	# A town's walls and roofs keep the wind off whatever the land
	if w.settlement_at(p, 0.0) != "":
		want.wind[0] = minf(float(want.wind[0]), 1.0)
		forest_k *= 0.5
	_want = want
	soft = _soft_here(p)
	w.player.land_slow = soft
	_devils_near(p)
	if not Net.dedicated:
		_lay_shafts(p)
		_lay_plumes(p)
		_lay_sights(p)
		_spot_sounds(p, 0.5)


# ------------------------------------------------------------------ the land's own sounds

## Twice a second: now and then a sound of the land, somewhere off about the pilgrim. Out on the open land only:
## not in a town, a hall or a camp, nor at sea.
func _spot_sounds(p: Vector3, dt: float) -> void:
	var lk := float({"forest": forest_k, "dunes": dunes_k, "salt": salt_k, "marsh": marsh_k, "basalt": basalt_k,
		"frost": shore_k, "sun": shore_k, "steppe": shore_k}.get(land, 0.0))
	if lk < 0.55 or not SPOT_EVERY.has(land) or w.player.vessel != null or w.settlement_at(p, 20.0) != "" or w.base_at(p, 0.0) >= 0:
		return
	_spot_t -= dt
	if _spot_t > 0.0:
		return
	var wind: float = w._wind_here() if w.has_method("_wind_here") else 0.4
	var ev: Vector2 = SPOT_EVERY[land]
	_spot_t = randf_range(ev.x, ev.y) * lerpf(1.2, 0.6, wind)   # more of them as the wind rises
	var nm := spot_for(land, wind, bool(w.night), randf())
	if nm == "":
		return
	var at: Vector2 = SPOT_AT[nm]
	var ang := randf() * TAU
	var r := randf_range(at.x, at.y)
	var x := p.x + cos(ang) * r
	var z := p.z + sin(ang) * r
	var y: float = w.terrain.height_at(x, z) + (3.0 if nm == "land_creak" else 1.0)
	var db := float(SPOT_DB[nm])
	w.sfx(nm, db + wind * 3.0, Vector3(x, y, z), randf_range(0.92, 1.06))
	spots_heard[nm] = int(spots_heard.get(nm, 0)) + 1


## Which of the land's sounds is heard next ("" for none this time): roll is 0 to 1.
## The forest: mostly a trunk creaking, the more in a wind; now and then a limb giving way. The dunes: a trickle of
## sand down a slip face; on a windy day, and never at night when the sand is cold and still, a dune booms. The
## Far Shores: the Frostmark's geysers and glacier, the Reach's rock ticking as it cools at night and pebbles down
## its canyons by day, the Steppe's gusts running through the grass.
static func spot_for(land_: String, wind: float, at_night: bool, roll: float) -> String:
	match land_:
		"forest":
			if roll < 0.14:
				return "land_crack"
			return "land_creak" if roll < 0.55 + wind * 0.4 else ""
		"dunes":
			if not at_night and wind > 0.3 and roll < 0.12 + wind * 0.1:
				return "land_dunesong"
			return "land_slide" if roll < (0.25 if at_night else 0.6) else ""
		"salt":
			return "land_saltcrack" if roll < (0.7 if at_night else 0.35) else ""   # the crust splits as it cools
		"marsh":
			return "land_tarpop" if roll < 0.7 else ""
		"basalt":
			if roll < 0.4:
				return "land_vent"
			return "land_rockfall" if roll < 0.5 + wind * 0.25 else ""
		"frost":
			# The ground breathes: a geyser throws its water now and then; far up a valley the glacier groans
			if roll < 0.35:
				return "land_geyser"
			return "land_icegroan" if roll < 0.6 else ""
		"sun":
			# After dark the rock gives up the day's heat, ticking all about; by day pebbles run down the canyon walls
			if at_night:
				return "land_rockping" if roll < 0.75 else ""
			return "land_canyonfall" if roll < 0.3 + wind * 0.2 else ""
		"steppe":
			# A gust runs through the grass near by, the more as the wind rises (the bell posts ring of themselves)
			return "land_grassrun" if roll < 0.3 + wind * 0.5 else ""
	return ""


# ------------------------------------------------------------------ the dunes: soft sand

## A walker's pace off the road in the Rust Dunes: soft sand drags, and a dune's face drags hardest going up.
## Roads, towns, camps, a cat's broad paws and home's gentle ground are spared.
func _soft_here(p: Vector3) -> float:
	var pl = w.player
	if land != "dunes" or pl.mount != null or pl.vessel != null or w.gentle_at(p) or w.settlement_at(p, 4.0) != "" or w.base_at(p, 0.0) >= 0:
		return 1.0
	var road: float = w.terrain.road_at(p.x, p.z)
	if road > 0.5:
		return 1.0
	var k := SOFT
	var v := Vector2(pl.velocity.x, pl.velocity.z)
	if v.length() > 0.5:
		var n: Vector3 = w.terrain.normal_at(p.x, p.z)
		# How steeply the way goes up: the ground's slope along the step, 0 on the flat or downhill
		var up := clampf(-(n.x * v.x + n.z * v.y) / v.length() / maxf(n.y, 0.2) / 0.45, 0.0, 1.0)
		k = lerpf(SOFT, SOFT_UP, up)
	return lerpf(k, 1.0, road * 2.0)


# ------------------------------------------------------------------ the forest: hushed

## How far a loud thing carries from here, against the open: the Dead Forest swallows sound.
func hush_at(at: Vector3) -> float:
	if w.terrain == null:
		return 1.0
	var wts: PackedFloat32Array = waste_wts(at.x, at.z)
	return lerpf(1.0, HUSH, smoothstep(0.4, 0.85, wts[3]))


# ------------------------------------------------------------------ the plains: ash devils

## Whether the hour and the weather raise ash devils at all: fair days only, from mid-morning to late afternoon.
func devil_weather() -> bool:
	var hr := float(w.clock)
	if hr < float(w.weather.dawn()) + 3.0 or hr > float(w.weather.dusk()) - 3.0:
		return false
	return w.weather.kind in ["clear", "gale"] or float(w.weather.k) < 0.3


## The devils near p, worked out from the world and the clock alone: each square of the plain may raise one in each
## turn of the wind. The same on every machine.
func _devils_near(p: Vector3) -> void:
	devils.clear()
	if not devil_weather():
		return
	var now := clock_s()
	var turn := int(floor(now / DEVIL_TURN))
	var ci := int(floor(p.x / DEVIL_CELL))
	var cj := int(floor(p.z / DEVIL_CELL))
	var found: Array = []
	for t in [turn - 1, turn]:
		for j in range(cj - 2, cj + 3):
			for i in range(ci - 2, ci + 3):
				var d := devil_of(i, j, t, now)
				if not d.is_empty():
					found.append(d)
	found.sort_custom(func(a, b): return _devil_pos(a, now).distance_squared_to(Vector2(p.x, p.z)) < _devil_pos(b, now).distance_squared_to(Vector2(p.x, p.z)))
	devils = found.slice(0, DEVIL_MAX)


## The devil a square raises in a turn, if any and if it walks now: {} otherwise.
func devil_of(i: int, j: int, t: int, now: float) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(w.world_seed), i, j, t, "devil"])
	if r.randf() > 0.32:
		return {}
	var t0 := t * DEVIL_TURN + r.randf() * DEVIL_TURN * 0.4
	var life := r.randf_range(45.0, 75.0)
	if now < t0 or now > t0 + life:
		return {}
	var a := Vector2((i + r.randf()) * DEVIL_CELL, (j + r.randf()) * DEVIL_CELL)
	var ang := r.randf() * TAU
	var d := {"id": "%d_%d_%d" % [i, j, t], "a": a, "d": Vector2(cos(ang), sin(ang)), "v": r.randf_range(2.5, 5.0), "t0": t0, "life": life}
	# Only where the plain is open: well inside the Ash Plains, on dry level ground, clear of towns and camps
	var at := _devil_pos(d, now)
	var wts: PackedFloat32Array = waste_wts(at.x, at.y)
	if wts[0] < 0.7 or w.terrain.is_water(at.x, at.y, 2.0) or w.terrain.road_at(at.x, at.y) > 0.3:
		return {}
	var g := Vector3(at.x, 0, at.y)
	if w.settlement_at(g, 40.0) != "" or w.base_at(g, 20.0) >= 0:
		return {}
	return d


func _devil_pos(d: Dictionary, now: float) -> Vector2:
	return d.a + d.d * float(d.v) * (now - float(d.t0))


## How strong a devil stands at a moment: it rises, walks, and falls apart.
func _devil_k(d: Dictionary, now: float) -> float:
	var age := now - float(d.t0)
	return clampf(age / 8.0, 0.0, 1.0) * clampf((float(d.life) - age) / 8.0, 0.0, 1.0)


func _devils_tick(p: Vector3, _delta: float) -> void:
	var now := clock_s()
	var lit: float = clampf(float(w.sun.light_energy) / 1.45, 0.15, 1.0) if w.get("sun") else 1.0
	for k in DEVIL_MAX:
		var mi: MeshInstance3D = _devil_mesh[k]
		var snd: AudioStreamPlayer3D = _devil_snd[k] if k < _devil_snd.size() else null
		if k >= devils.size():
			mi.visible = false
			if snd and snd.playing:
				snd.stop()
			continue
		var d: Dictionary = devils[k]
		var at := _devil_pos(d, now)
		var s := _devil_k(d, now)
		mi.visible = s > 0.01
		if snd:
			if mi.visible and not snd.playing:
				snd.play(randf() * 7.0)
			elif not mi.visible and snd.playing:
				snd.stop()
			snd.volume_db = linear_to_db(maxf(s, 0.001)) - 4.0
		if not mi.visible:
			continue
		mi.global_position = Vector3(at.x, w.terrain.height_at(at.x, at.y) + 14.0, at.y)
		if s > 0.5 and Vector2(p.x, p.z).distance_to(at) < 120.0 and not w.flags.has("devil_told_" + str(Net.me())):
			w.flags["devil_told_" + str(Net.me())] = true
			w.hud.notify("An ash devil walks the plain. " + str(WAY.ash).get_slice(". ", 1))
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("strength", s)
		m.set_shader_parameter("lit", lit)
		m.set_shader_parameter("spin", 0.7 + float(d.v) * 0.12)
		# Stood in: the ash stings, and the wind drops what it carried (once for each devil)
		if s > 0.4 and Vector2(p.x, p.z).distance_to(at) < DEVIL_R and not _met.has(d.id) and not w.downed:
			_met[d.id] = true
			_caught(d)


## A pilgrim caught in an ash devil: a sting of ash, a stagger of breath, and a little of what the wind had picked up.
func _caught(d: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([str(d.id), Net.me()])
	var roll := r.randf()
	var got: Array = [["scrap", r.randi_range(1, 2)]] if roll < 0.55 else ([["coin", r.randi_range(1, 3)]] if roll < 0.8 else [["matches", 1]])
	w.give(got)
	w.player.stamina = maxf(0.0, w.player.stamina - 12.0)
	w.player.shake(0.15)
	w.sfx("whoosh", -6)
	w.hud.notify("The ash devil whirls about you, and drops what it carried: %s." % _named(got))
	if _met.size() > 200:
		_met.clear()


static func _named(got: Array) -> String:
	var it: Array = got[0]
	return "%d %s" % [int(it[1]), Items.iname(str(it[0])).to_lower()] if int(it[1]) > 1 else Items.iname(str(it[0])).to_lower()


# ------------------------------------------------------------------ the forest: shafts of light

## Lays the shafts of light about the pilgrim in the Dead Forest: re-laid as one walks on, the far ones first.
func _lay_shafts(p: Vector3) -> void:
	var on := forest_k > 0.5 and land == "forest"
	_shafts.visible = on or _shaft_a[0] > 0.01
	if not on:
		return
	if _shaft_at != Vector3.INF and Vector2(p.x, p.z).distance_to(Vector2(_shaft_at.x, _shaft_at.z)) < 14.0:
		return
	_shaft_at = p
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(p.x / 14.0), int(p.z / 14.0), "shafts"])
	var mm := _shafts.multimesh
	# The way the light comes from: down from the sun, leaning as it leans
	var to_sun: Vector3 = w.sun.global_transform.basis.z if w.get("sun") else Vector3.UP
	if to_sun.y < 0.25:
		to_sun = (to_sun + Vector3(0, 0.25 - to_sun.y, 0)).normalized()
	for i in SHAFTS:
		var ang := r.randf() * TAU
		var dist := r.randf_range(5.0, 24.0)
		var at := Vector3(p.x + cos(ang) * dist, 0, p.z + sin(ang) * dist)
		at.y = w.terrain.height_at(at.x, at.z)
		var length := r.randf_range(7.0, 12.0)
		var width := r.randf_range(0.4, 1.2)
		var mid := at + to_sun * length * 0.5
		var b := Basis(Vector3.RIGHT * width, to_sun * length, Vector3.FORWARD)
		mm.set_instance_transform(i, Transform3D(b, mid))
		_shaft_a[i] = 0.0   # each new shaft fades in where it now falls


func _shafts_tick(delta: float) -> void:
	if not _shafts.visible:
		return
	# Strongest at midday on a fair day; gone at night, in rain and storm, and indoors
	var day: float = clampf(float(w.sun.light_energy) / 1.45, 0.0, 1.0) if w.get("sun") else 0.0
	var fair: float = 1.0 - float(w.weather.k) * (0.0 if w.weather.kind == "clear" else 0.9)
	# A low sun lays its light along the ground, not down through the trees: the shafts are a high sun's
	var high: float = smoothstep(0.45, 0.75, (w.sun.global_transform.basis.z as Vector3).y) if w.get("sun") else 0.0
	var want := smoothstep(0.5, 0.9, forest_k) * day * high * fair * (1.0 - float(w.weather.inside)) * (1.0 if land == "forest" else 0.0)
	var mm := _shafts.multimesh
	for i in SHAFTS:
		_shaft_a[i] = move_toward(_shaft_a[i], want * (0.55 + 0.45 * float((i * 7) % 5) / 4.0), delta * 0.35)
		mm.set_instance_color(i, Color(1, 1, 1, _shaft_a[i]))
	if _shaft_a[0] <= 0.0 and want <= 0.0:
		_shafts.visible = false


# ------------------------------------------------------------------ the dunes: sand off the crests

## Finds the crests up-wind and about the pilgrim in the Rust Dunes, and lays a plume of blown sand on each.
func _lay_plumes(p: Vector3) -> void:
	var wind: float = w.sea.wind if w.get("sea") and w.sea else 0.5
	_plume_want = smoothstep(0.25, 0.7, dunes_k) * smoothstep(0.3, 0.8, wind) * (1.0 if land == "dunes" else 0.0)
	_plumes.visible = _plume_want > 0.01 or _plume_a[0] > 0.01
	if _plume_want <= 0.01:
		return
	if _plume_at != Vector3.INF and Vector2(p.x, p.z).distance_to(Vector2(_plume_at.x, _plume_at.z)) < 30.0:
		return
	_plume_at = p
	var wa: float = w.sea.wind_ang if w.get("sea") and w.sea else 0.0
	var way := Vector3(cos(wa), 0, sin(wa))
	var mm := _plumes.multimesh
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(p.x / 30.0), int(p.z / 30.0), "plumes"])
	var n := 0
	for tries in 40:
		if n >= PLUMES:
			break
		var ang := r.randf() * TAU
		var dist := r.randf_range(25.0, 110.0)
		var x := p.x + cos(ang) * dist
		var z := p.z + sin(ang) * dist
		var y: float = w.terrain.height_at(x, z)
		# A crest: higher than the ground a few paces up-wind and down-wind of it
		if y < w.terrain.height_at(x - way.x * 9.0, z - way.z * 9.0) + 0.8 or y < w.terrain.height_at(x + way.x * 9.0, z + way.z * 9.0) + 0.4:
			continue
		if w.terrain.biome_name(x, z) != "dunes":
			continue
		var length := r.randf_range(12.0, 22.0)
		var height := r.randf_range(2.0, 3.6)
		# Laid along the wind, a little above the crest, lifting as it goes
		var along := (way + Vector3(0, 0.12, 0)).normalized()
		var b := Basis(Vector3.UP * height, along * length, way.cross(Vector3.UP))
		mm.set_instance_transform(n, Transform3D(b, Vector3(x, y + height * 0.4, z) + along * length * 0.45))
		_plume_a[n] = 0.0
		n += 1
	for i in range(n, PLUMES):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0, -1000, 0)))
		_plume_a[i] = 0.0


func _plumes_tick(delta: float) -> void:
	if not _plumes.visible:
		return
	var day: float = clampf(float(w.sun.light_energy) / 1.45, 0.25, 1.0) if w.get("sun") else 1.0
	var mm := _plumes.multimesh
	for i in PLUMES:
		_plume_a[i] = move_toward(_plume_a[i], _plume_want * (0.6 + 0.4 * float((i * 3) % 4) / 3.0), delta * 0.3)
		mm.set_instance_color(i, Color(day, day, day, _plume_a[i]))
	if _plume_a[0] <= 0.0 and _plume_want <= 0.0:
		_plumes.visible = false


# ------------------------------------------------------------------ the salt, the marsh, the basalt: their sights

## How far a loud thing carries from here for the foes that hear it (Wasteland.noise): the Salt Flats hide nothing.
func carry_at(at: Vector3) -> float:
	if w.terrain == null:
		return 1.0
	var wts: PackedFloat32Array = waste_wts(at.x, at.z)
	return lerpf(1.0, CARRY, smoothstep(0.4, 0.85, wts[2]))


## The Tar Marsh: a fire here takes in the tar. [how much wider, how much longer] at this place.
func tar_at(at: Vector3) -> Vector2:
	if w == null or w.terrain == null:
		return Vector2.ONE
	var k := smoothstep(0.4, 0.85, waste_wts(at.x, at.z)[5])
	return Vector2(lerpf(1.0, TAR_WIDE, k), lerpf(1.0, TAR_LONG, k))


## The Basalt Heights: how far a foe makes out a pilgrim standing here, against elsewhere (1 by day).
func hide_at(at: Vector3) -> float:
	if w == null or w.terrain == null or not bool(w.get("night")):
		return 1.0
	return lerpf(1.0, DARK_HIDE, smoothstep(0.4, 0.85, waste_wts(at.x, at.z)[4]))


## How strong each sight wants to be now: [mirage, wisps, embers, aurora], 0 to 1. The mirage is a high sun's on a
## fair day (the salt's pale water, the Reach's glare); the marsh lights come out after dark; the embers show by day
## and burn bright at night; the Frostmark's lights hang in the sky on a clear night, seen from towns too.
func sights_want() -> Array:
	var day: float = clampf(float(w.sun.light_energy) / 1.45, 0.0, 1.0) if w.get("sun") else 0.0
	var fair: float = 1.0 - float(w.weather.k) * (0.0 if w.weather.kind == "clear" else 0.9) if w.get("weather") else 1.0
	var high: float = smoothstep(0.4, 0.7, (w.sun.global_transform.basis.z as Vector3).y) if w.get("sun") else 0.0
	var inside: float = float(w.weather.inside) if w.get("weather") else 0.0
	var open := 1.0 - inside
	var calm: float = 0.0 if w.settlement_at(w.player.global_position, 10.0) != "" else 1.0
	var night_k := 1.0 - smoothstep(0.0, 0.25, day)
	return [maxf(smoothstep(0.55, 0.9, salt_k) * (1.0 if land == "salt" else 0.0), shore_k * (1.0 if land == "sun" else 0.0)) * day * high * fair * open * calm,
		smoothstep(0.5, 0.85, marsh_k) * (1.0 - day) * open * calm * (1.0 if land == "marsh" else 0.0),
		smoothstep(0.5, 0.85, basalt_k) * lerpf(1.0, 0.45, day) * open * calm * (1.0 if land == "basalt" else 0.0),
		shore_k * night_k * fair * (1.0 if land == "frost" else 0.0)]


## Twice a second: each sight laid about the pilgrim again once they have walked on from where it was laid.
func _lay_sights(p: Vector3) -> void:
	var want := sights_want()
	_mirage.visible = want[0] > 0.01 or float(_sight_a.mirage) > 0.01
	_wisps.visible = want[1] > 0.01 or float(_sight_a.wisps) > 0.01
	_embers.visible = want[2] > 0.01 or float(_sight_a.embers) > 0.01
	var on_a: bool = want[3] > 0.01 or float(_sight_a.aurora) > 0.01
	for mi in _aurora:
		(mi as MeshInstance3D).visible = on_a
	if want[0] > 0.01 and MIRAGE_TINT.has(land) and land != _mirage_land:
		_mirage_land = land
		(_mirage.material_override as ShaderMaterial).set_shader_parameter("tint", MIRAGE_TINT[land])
	if want[0] > 0.01 and _moved("mirage", p, 40.0):
		# Strips of shimmering water lying on the flat, 110 to 190 m out: as one walks on, they keep their distance
		var r := RandomNumberGenerator.new()
		r.seed = hash([int(p.x / 40.0), int(p.z / 40.0), "mirage"])
		var mm := _mirage.multimesh
		for i in MIRAGES:
			var ang := r.randf() * TAU
			var dist := r.randf_range(110.0, 190.0)
			var at := Vector3(p.x + cos(ang) * dist, 0, p.z + sin(ang) * dist)
			at.y = w.terrain.height_at(at.x, at.z) + 0.6
			var along := Vector3(-sin(ang), 0, cos(ang)) * r.randf_range(26.0, 48.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP * r.randf_range(1.2, 2.2), along, Vector3(cos(ang), 0, sin(ang))), at))
	if want[1] > 0.01 and _moved("wisps", p, 40.0):
		var r2 := RandomNumberGenerator.new()
		r2.seed = hash([int(p.x / 40.0), int(p.z / 40.0), "wisps"])
		_wisp_at = []
		for i in WISPS:
			var ang := r2.randf() * TAU
			var dist := r2.randf_range(18.0, 60.0)
			var at := Vector3(p.x + cos(ang) * dist, 0, p.z + sin(ang) * dist)
			at.y = w.terrain.height_at(at.x, at.z) + r2.randf_range(0.6, 1.4)
			_wisp_at.append([at, at, r2.randf() * TAU])
	if want[2] > 0.01 and _moved("embers", p, 25.0):
		var r3 := RandomNumberGenerator.new()
		r3.seed = hash([int(p.x / 25.0), int(p.z / 25.0), "embers"])
		_ember_at = []
		var cracks: Array = []
		for c in 5:
			var ang := r3.randf() * TAU
			var dist := r3.randf_range(8.0, 40.0)
			var at := Vector3(p.x + cos(ang) * dist, 0, p.z + sin(ang) * dist)
			at.y = w.terrain.height_at(at.x, at.z)
			cracks.append(at)
		for i in EMBERS:
			var cr: Vector3 = cracks[i % cracks.size()] + Vector3(r3.randf_range(-1.2, 1.2), 0, r3.randf_range(-1.2, 1.2))
			_ember_at.append([cr, r3.randf() * 4.0, r3.randf_range(2.5, 4.5)])


func _moved(s: String, p: Vector3, step: float) -> bool:
	var was: Vector3 = _sight_at.get(s, Vector3.INF)
	if was != Vector3.INF and Vector2(p.x, p.z).distance_to(Vector2(was.x, was.z)) < step:
		return false
	_sight_at[s] = p
	return true


## Each frame: the sights eased in and out; the marsh lights bob, and drift off from a pilgrim who walks up to one;
## the embers rise from their cracks and go out.
func _sights_tick(delta: float) -> void:
	var aur: bool = not _aurora.is_empty() and (_aurora[0] as MeshInstance3D).visible
	if not (_mirage.visible or _wisps.visible or _embers.visible or aur):
		return
	var want := sights_want()
	var names := ["mirage", "wisps", "embers", "aurora"]
	if aur:
		var me: Vector3 = w.player.global_position
		for i in _aurora.size():
			var mi: MeshInstance3D = _aurora[i]
			mi.global_position = Vector3(me.x, me.y, me.z) + AURORA_OFF + Vector3(i * 140.0, i * 60.0, -i * 180.0)
			(mi.material_override as ShaderMaterial).set_shader_parameter("strength", float(_sight_a.aurora) * (1.0 - 0.35 * i))
	for k in 4:
		_sight_a[names[k]] = move_toward(float(_sight_a[names[k]]), float(want[k]), delta * (0.08 if k == 3 else 0.3))
	var now := Time.get_ticks_msec() * 0.001
	if _mirage.visible:
		var mm := _mirage.multimesh
		for i in MIRAGES:
			mm.set_instance_color(i, Color(1, 1, 1, float(_sight_a.mirage) * (0.55 + 0.45 * float((i * 5) % 4) / 3.0)))
	if _wisps.visible and _wisp_at.size() == WISPS:
		var mm2 := _wisps.multimesh
		var me: Vector3 = w.player.global_position
		for i in WISPS:
			var e: Array = _wisp_at[i]
			var home: Vector3 = e[0]
			var at: Vector3 = e[1]
			# Drift back home, or away from one who comes near: never caught up with
			var to: Vector3 = home
			var off := Vector3(at.x - me.x, 0, at.z - me.z)
			if off.length() < 14.0:
				to = at + off.normalized() * 6.0
			at = at.move_toward(to, delta * (3.0 if off.length() < 14.0 else 0.6))
			at.y = w.terrain.height_at(at.x, at.z) + 0.9 + sin(now * 0.9 + float(e[2])) * 0.35
			e[1] = at
			var glow := 0.75 + 0.25 * sin(now * 2.3 + float(e[2]) * 3.0)
			mm2.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT * 0.45, Vector3.UP * 0.55, Vector3.FORWARD), at))
			mm2.set_instance_color(i, Color(1, 1, 1, float(_sight_a.wisps) * glow))
	if _embers.visible and _ember_at.size() == EMBERS:
		var mm3 := _embers.multimesh
		for i in EMBERS:
			var e3: Array = _ember_at[i]
			var life: float = e3[2]
			var t := fmod(now + float(e3[1]), life) / life
			var at3: Vector3 = (e3[0] as Vector3) + Vector3(sin(now * 1.7 + i) * 0.25 * t, 0.2 + t * 3.2, cos(now * 1.3 + i) * 0.25 * t)
			mm3.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT * 0.09, Vector3.UP * 0.32, Vector3.FORWARD), at3))
			mm3.set_instance_color(i, Color(1, 1, 1, float(_sight_a.embers) * sin(t * PI)))
	if float(_sight_a.mirage) <= 0.0 and want[0] <= 0.0:
		_mirage.visible = false
	if float(_sight_a.wisps) <= 0.0 and want[1] <= 0.0:
		_wisps.visible = false
	if float(_sight_a.embers) <= 0.0 and want[2] <= 0.0:
		_embers.visible = false
	if float(_sight_a.aurora) <= 0.0 and want[3] <= 0.0:
		for mi in _aurora:
			(mi as MeshInstance3D).visible = false


# ------------------------------------------------------------------ laid over the hour

## The land's day sky and light, before dawn, dusk and night are laid over them (Wasteland._apply_time).
func sky_day() -> Array:
	return [top, hor]


## The exposure for the land and the hour: the land's own by day, plain by night.
func exposure(day_k: float) -> float:
	return lerpf(1.0, expo, day_k)
