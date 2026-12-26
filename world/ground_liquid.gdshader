// Liquid standing on the open ground: the pools of the Tar Marsh, a hot spring (WLiquid). The mesh is the
// ground's own triangles under the pool; the pool is drawn on them here: a wandering shore, wet earth round it,
// the liquid's lip swelling up out of the ground, and a smooth surface over the ground's grain.
//   UV     metres from the pool's middle, along the world's x and z
//   COLOR  its radius / 8, how narrow it is one way, its turn / TAU, a number of its own
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx, skip_vertex_transform;

uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;   // make_stains.py: broad, fine, the fine one's slope
uniform vec3 deep : source_color = vec3(0.035, 0.03, 0.026);
uniform vec3 thin : source_color = vec3(0.13, 0.085, 0.045);    // where it is a film, at the shore
uniform vec3 mud : source_color = vec3(0.06, 0.055, 0.04);
uniform vec3 dust : source_color = vec3(0.17, 0.165, 0.13);
uniform vec3 glow : source_color = vec3(0.0);
uniform float body = 0.98;       // how much of the ground it hides
uniform float skin = 1.0;        // dull skinned-over patches and dust on it
uniform float stir = 0.035;      // how much its surface heaves
uniform float haste = 1.0;       // and how fast it moves
uniform float shine = 0.36;      // how much of the sky it throws back, seen low
uniform float seen = 430.0;

varying vec3 wn;
varying float far;
varying flat vec4 who;

void vertex() {
	who = COLOR;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	far = length(v.xyz);
	// Drawn toward the eye along the line of sight: the same place on the screen, always just over the ground
	// it shares (and over the coarser ground far off)
	VERTEX = v.xyz * 0.9965;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float r = who.r * 8.0;
	float turn = who.b * TAU;
	vec2 off = vec2(who.a * 37.0, who.a * 91.0);
	vec2 p = UV;
	vec2 q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p / vec2(r, r * who.g);
	float l = length(q);
	if (l > 1.33) discard;
	vec4 n1 = texture(noise, p / 12.0 + off);
	vec4 n2 = texture(noise, p / 3.2 + off.yx);
	// How far in from the shore, about in metres: bays and points, never past the ground laid for it
	float d = 0.84 - l + (n1.r - 0.5) * 0.85 + (n1.g - 0.5) * 0.12 + (n2.g - 0.5) * 0.07;
	d = min(d, (1.27 - l) * 1.4) * r * mix(who.g, 1.0, 0.5);
	float px = max(fwidth(d), 0.004);
	float in_it = smoothstep(-px * 0.5, 0.05 + px, d);
	float wet = smoothstep(-0.8, 0.0, d + (n2.r - 0.5) * 0.6);
	float gone = 1.0 - smoothstep(seen - 60.0, seen, far);
	float a = mix(wet * wet * 0.72, body, in_it) * gone;
	if (a < 0.004) discard;

	// Out from the middle, across the shore
	vec2 out_way = normalize(p + vec2(0.0001));
	out_way = normalize(out_way + (n1.ba - 0.5) * 1.2);
	// The lip: it stands a little proud of the ground and rounds over into it
	vec2 slope = out_way * exp(-pow((d - 0.05) / 0.07, 2.0)) * 0.75;
	// The surface heaves slowly, and wrinkles where it has skinned over
	float t = TIME * 0.02 * haste;
	vec4 h1 = texture(noise, p / 6.5 + off + vec2(t, t * 0.6));
	vec4 h2 = texture(noise, p / 4.1 - off + vec2(-t * 0.7, t));
	slope += ((h1.ba + h2.ba) - 1.0) * stir;
	float skinned = skin * smoothstep(0.52, 0.85, n1.g * 0.45 + n2.r * 0.55 + (1.0 - smoothstep(0.0, 0.9, d)) * 0.12) * in_it;
	slope += (n2.ba - 0.5) * 0.28 * skinned;

	// A slow bubble here and there, near the eye: it swells, bursts, and leaves a ring
	float near = 1.0 - smoothstep(14.0, 26.0, far);
	float ring = 0.0;
	if (near > 0.0 && d > 0.25) {
		vec2 g = (p + off * 10.0) / 1.1;
		vec2 cell = floor(g);
		float who_b = hash(cell);
		if (who_b < 0.4) {
			float beat = TIME * haste / mix(5.0, 11.0, hash(cell + 7.0)) + who_b * 20.0;
			float k = fract(beat);
			vec2 mid = vec2(0.32) + 0.36 * vec2(hash(cell + floor(beat)), hash(cell + floor(beat) + 3.0));
			vec2 e = (fract(g) - mid) * 1.1;
			float el = length(e) + 0.0001;
			float size = mix(0.07, 0.17, hash(cell + 11.0));
			if (k < 0.62) {
				float rr = size * sqrt(k / 0.62);
				float m = el / max(rr, 0.001);
				slope += e / el * smoothstep(0.0, 1.0, m) * (1.0 - smoothstep(0.96, 1.08, m)) * 1.5 * near;
				ring = (1.0 - smoothstep(0.9, 1.05, m)) * 0.4;
			} else {
				float w = (k - 0.62) / 0.38;
				float at = size * (0.8 + w * 1.4);
				slope += e / el * sin((el - at) * 60.0) * exp(-pow((el - at) / 0.05, 2.0)) * 0.5 * (1.0 - w) * near;
			}
		}
	}
	vec3 n = normalize(wn + vec3(slope.x, 0.0, slope.y) * in_it);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	vec3 c = mix(thin, deep, smoothstep(0.0, 0.3, d));
	float specks = skin * smoothstep(0.62, 0.8, n2.g) * smoothstep(0.45, 0.75, n1.g + (1.0 - smoothstep(0.0, 1.0, d)) * 0.25);
	c = mix(c, dust, clamp(skinned * 0.35 + specks * 0.55, 0.0, 0.8));
	ALBEDO = mix(mud, c, in_it);
	ROUGHNESS = mix(mix(0.8, 0.38, wet), mix(0.07, 0.34, clamp(skinned + specks * 0.7, 0.0, 1.0)), in_it);
	SPECULAR = mix(0.4, shine, in_it);
	EMISSION = glow * in_it * (1.0 + ring);
	ALPHA = a;
}
