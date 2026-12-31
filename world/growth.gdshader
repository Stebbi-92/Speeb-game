// What grows low on the land (world/growth.gd): a tuft of fern, grass or bracken on two crossed cards, its
// shape from the code-painted atlas (one column a kind), its colour its own. It sways from the foot up with
// the wind, shrinks away toward the edge of its reach so none pops in, and takes the light as foliage does:
// lit through as much as on its face, never black on its back.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float reach = 46.0;
uniform float kinds = 7.0;
uniform float wave = 0.3;           // how strongly the wind runs over the grass in long waves (the Pale Steppe's most)
uniform vec2 wind_dir = vec2(1.0, 0.0);
uniform vec3 accents[7];   // each kind's accent colour, where the atlas's green marks it (the land's own growth)

varying float v_kind;
varying float v_glow;
varying float v_sheen;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float d = length(foot - CAMERA_POSITION_WORLD);
	// Gone at the edge of its reach, grown full well inside it
	float grow = 1.0 - smoothstep(reach - 12.0, reach - 1.0, d);
	VERTEX *= grow;
	float ph = INSTANCE_CUSTOM.y * 6.283 + foot.x * 0.07 + foot.z * 0.05;
	float sway = (sin(TIME * 1.3 + ph) * 0.6 + sin(TIME * 2.9 + ph * 1.7) * 0.25) * 0.09;
	VERTEX.x += sway * VERTEX.y;
	VERTEX.z += sway * 0.6 * VERTEX.y;
	// A wave of wind passing over: the blades lean down-wind under its crest, and their pale backs catch the light
	float crest = 0.5 + 0.5 * sin(dot(foot.xz, wind_dir) * 0.09 - TIME * 1.7 + sin(dot(foot.xz, vec2(-wind_dir.y, wind_dir.x)) * 0.02) * 2.0);
	int kd = int(floor(INSTANCE_CUSTOM.x + 0.5));
	// (only what has blades and fronds: the caps, the rosettes and the cushions sit still)
	crest = crest * crest * wave * ((kd == 3 || kd == 5 || kd == 6) ? 0.0 : 1.0);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 lean = inverse(mat3(MODEL_MATRIX)) * vec3(wind_dir.x, 0.0, wind_dir.y);
	VERTEX += lean * crest * 0.28 * tall * VERTEX.y * VERTEX.y;
	v_sheen = crest * (1.0 - UV.y);
	v_kind = INSTANCE_CUSTOM.x;
	v_glow = INSTANCE_CUSTOM.z;
	// Light it as a mass of leaves: the normal leans up, so both faces of a card take the sky
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));
}

void fragment() {
	vec2 uv = vec2((UV.x + floor(v_kind + 0.5)) / kinds, UV.y);
	vec4 t = texture(atlas, uv);
	// Darker at the foot, where the tuft shades itself
	float shade = mix(0.4, 1.0, 1.0 - UV.y * 0.85);
	int k = int(floor(v_kind + 0.5));
	vec3 acc = accents[clamp(k, 0, 6)];
	ALBEDO = mix(COLOR.rgb * t.r * shade, acc * t.r, t.g) * (1.0 + v_sheen * 0.35);
	EMISSION = acc * t.g * v_glow * 0.6;   // spore-caps' gills and the cinderwort's heart glow faintly, plain by day, seen at night
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.9;
	BACKLIGHT = COLOR.rgb * 0.25;
}
