// The townsfolk seen from the middle distance (WCityCrowd, 40 to 150 m): a Figure baked into one mesh
// (Figure.baked), its limbs swung here instead of by nodes, so a crowd costs one draw each and no script a
// frame. UV.x says which part a vertex moves with (0 body and head, 1 and 2 the legs, 3 and 4 the arms),
// UV.y what it is made of (a Figure.K_* kind); UV2 is its height at rest and its land's dust, as on the near
// figure (scripts/figure.gdshader), so the two read as one body: the same colours, the same dust on the hems.
// The weave and grain of the near figure are lost below a pixel at this range, so only the broad wear stays.
shader_type spatial;

uniform vec3 dust : source_color = vec3(0.46, 0.4, 0.32);
uniform float dust_k = 0.38;
uniform vec3 salt : source_color = vec3(0.86, 0.85, 0.8);
uniform vec3 mud : source_color = vec3(0.24, 0.2, 0.15);

// x: stride (0 standing, 1 walking); y: sat (0 to 1); z: the stride's rate (radians a second); w: their phase
instance uniform vec4 pose = vec4(0.0, 0.0, 7.0, 0.0);
// The arms at an act (WDayBook.ACTS): x the near arm's rest, y the far arm's, z how far they move, w how fast
instance uniform vec4 arm = vec4(0.0, 0.0, 0.0, 1.0);

const float HIP_Y = 0.92;
const float SHOULDER_Y = 1.45;
const float SIT_DROP = 0.62;

varying float kind;
varying float rest_h;
varying float land;
varying vec3 lp;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// A turn about the figure's side-to-side axis, through a pivot at height py
vec3 swing(vec3 v, float a, float py) {
	float c = cos(a);
	float s = sin(a);
	vec3 d = v - vec3(0.0, py, 0.0);
	return vec3(d.x, d.y * c - d.z * s, d.y * s + d.z * c) + vec3(0.0, py, 0.0);
}

vec3 swing_n(vec3 n, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(n.x, n.y * c - n.z * s, n.y * s + n.z * c);
}

void vertex() {
	float bone = floor(UV.x + 0.5);
	kind = floor(UV.y + 0.5);
	rest_h = UV2.x;
	land = UV2.y;
	lp = VERTEX;
	float ph = TIME * pose.z + pose.w;
	float s = sin(ph) * 0.55 * pose.x;    // as Figure: the stride's swing
	float sat = smoothstep(0.0, 1.0, pose.y);
	float a = 0.0;
	if (bone > 0.5 && bone < 2.5) {
		a = (bone < 1.5 ? s : -s);
		a = mix(a, -1.5, sat);            // sat: the legs straight out before them
		VERTEX = swing(VERTEX, a, HIP_Y);
		NORMAL = swing_n(NORMAL, a);
	} else if (bone > 2.5) {
		float u = TIME * arm.w + pose.w;
		if (bone < 3.5) {
			a = -s * 0.6 + arm.x - arm.z * 0.4 * sin(u);
		} else {
			a = s * 0.6 + arm.y + arm.z * sin(u);
		}
		a = mix(a, -0.75, sat);
		VERTEX = swing(VERTEX, a, SHOULDER_Y);
		NORMAL = swing_n(NORMAL, a);
	}
	VERTEX.y -= SIT_DROP * sat;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.88;
	float metal = 0.0;
	// A hand's breadth of fading and wear, as on the near figure (no two coats alike)
	float big = vnoise(lp * 3.5 + vec3(pose.w * 5.0));
	if (kind > 0.5 && kind < 1.5) {
		rough = 0.62;
		c *= 0.96 + 0.08 * big;
	} else if (kind > 5.5 && kind < 6.5) {
		rough = 0.45;
		metal = 0.6;
	} else {
		c *= 0.9 + 0.18 * big;
	}
	// Dust and wear low on the body and a little shade toward the ground, as the near figure has them
	if (kind < 4.5 || kind > 6.5) {
		float low = 1.0 - smoothstep(0.08, 0.55, rest_h);
		vec3 d = land > 1.5 ? mud : (land > 0.5 ? salt : dust);
		c = mix(c, d, clamp(low * dust_k, 0.0, 1.0));
		c *= mix(0.86, 1.03, smoothstep(0.0, 1.7, rest_h));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.3;
}
