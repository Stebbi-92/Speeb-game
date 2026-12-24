// The cloth, leather, skin and hair of a Figure, drawn in code. A figure's pieces are joined into one
// mesh per moving part (Figure._join); each vertex keeps its piece's colour, and UV says what the piece
// is made of (UV.x, a Figure.K_* kind) and whose it is (UV.y, a number of the figure's own, so no two
// coats fade alike). UV2.x is how high the piece stands on the figure at rest, so dust gathers low.
// The shapes and colours are the figure's own; this only gives them a weave, a grain and some wear.
// Fine patterns fade out as they shrink below a pixel, so a crowd far off stays clean and painted.
shader_type spatial;

uniform vec3 dust : source_color = vec3(0.46, 0.4, 0.32);   // the land's dust, on boots and hems
uniform float dust_k = 0.38;
uniform vec3 salt : source_color = vec3(0.86, 0.85, 0.8);   // Cinderwick's and Saltreach's crust (UV2.y 1)
uniform vec3 mud : source_color = vec3(0.24, 0.2, 0.15);    // the wet lands' (UV2.y 2)

varying vec3 lp;      // the piece's own place, so the pattern rides with the limb
varying vec3 ln;
varying float kind;
varying float seed;
varying float rest_h;
varying float land;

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

// Two coordinates across the face the pixel lies on (boxes have flat faces; balls take the nearest)
vec2 face_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.x > a.y && a.x > a.z) return p.zy;
	if (a.z > a.y) return p.xy;
	return p.xz;
}

// How much of a pattern of this many cycles a metre survives at this pixel's size
float keep(vec2 uv, float freq) {
	float w = length(fwidth(uv)) * freq;
	return clamp(1.5 - w * 1.6, 0.0, 1.0);
}

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	kind = floor(UV.x + 0.5);
	seed = UV.y;
	rest_h = UV2.x;
	land = UV2.y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 sp = lp + vec3(seed * 37.0, seed * 11.0, seed * 23.0);
	vec2 uv = face_uv(lp, ln);
	float big = vnoise(sp * 3.5);           // a hand's breadth: fading, sweat, a patch of sun
	float bump = 0.0;
	if (kind > 0.5 && kind < 1.5) {
		// Skin: a little warmth and mottling, a little shine
		c *= 0.95 + 0.1 * big;
		c = mix(c, c * vec3(1.06, 0.95, 0.92), vnoise(sp * 9.0) * 0.35);
		rough = 0.62;
		spec = 0.4;
	} else if (kind > 1.5 && kind < 2.5) {
		// Woven cloth: threads across and along, sun-faded in patches
		float f = 520.0;
		float k = keep(uv, f);
		float warp = sin(uv.x * f) * 0.5 + 0.5;
		float weft = sin(uv.y * f) * 0.5 + 0.5;
		float over = step(0.5, fract((floor(uv.x * f / 6.2832) + floor(uv.y * f / 6.2832)) * 0.5));
		float weave = mix(warp, weft, over);
		float slub = vnoise(vec3(uv * vec2(18.0, 140.0), seed * 5.0));
		c *= 1.0 + k * (weave - 0.5) * 0.07 + (slub - 0.5) * 0.07 * k;
		c *= 0.9 + 0.18 * big;
		c = mix(c, c * 1.12 + vec3(0.02), smoothstep(0.6, 0.9, vnoise(sp * 1.7)) * 0.4);   // bleached
		bump = k * (weave - 0.5) * 0.3;
		rough = 0.94;
		spec = 0.2;
	} else if (kind > 2.5 && kind < 3.5) {
		// Leather: a fine grain, worn paler where it rubs, darker in the creases
		float g = vnoise(sp * 140.0);
		float k = keep(uv, 140.0);
		float crease = smoothstep(0.42, 0.5, vnoise(sp * vec3(30.0, 6.0, 30.0))) * (1.0 - smoothstep(0.5, 0.58, vnoise(sp * vec3(30.0, 6.0, 30.0))));
		c *= 0.92 + 0.16 * mix(0.5, g, k);
		c = mix(c, c * 1.35 + vec3(0.03, 0.02, 0.0), smoothstep(0.55, 0.85, big) * 0.6);
		c *= 1.0 - crease * 0.14 * k;
		bump = (g - 0.5) * 0.5 * k;
		rough = mix(0.5, 0.75, big);
		spec = 0.45;
	} else if (kind > 3.5 && kind < 4.5) {
		// Hair: strands that run down the head
		float s = vnoise(vec3(lp.x * 160.0, lp.y * 14.0, lp.z * 160.0) + seed * 9.0);
		float k = keep(uv, 160.0);
		c *= 0.85 + 0.3 * mix(0.5, s, k);
		rough = 0.7;
		spec = 0.45;
	} else if (kind > 4.5 && kind < 5.5) {
		// An eye: dark, with a glint, and now and then a blink (the lid takes the skin, the vertex colour)
		float t = fract(TIME * 0.21 + seed * 7.31);
		float shut = step(t, 0.025);
		c = mix(vec3(0.025, 0.022, 0.02), c * 0.9, shut);
		rough = mix(0.12, 0.6, shut);
		spec = mix(0.7, 0.3, shut);
	} else if (kind > 5.5 && kind < 6.5) {
		// Worked metal at the belt: a buckle, a ring
		c *= 0.85 + 0.3 * big;
		metal = 0.75;
		rough = 0.38;
		spec = 0.5;
	} else if (kind > 6.5 && kind < 7.5) {
		// Felt and knit: soft and fuzzy, no weave to see
		float fz = vnoise(sp * 60.0) * 0.6 + vnoise(sp * 17.0) * 0.4;
		float k = keep(uv, 60.0);
		c *= 0.95 + 0.09 * mix(0.5, fz, k) + 0.08 * (big - 0.5);
		bump = (fz - 0.5) * 0.25 * k;
		rough = 0.98;
		spec = 0.15;
	} else {
		c *= 0.94 + 0.12 * big;
	}
	// Dust and wear low on the body, a little shade toward the ground (as paint would put it)
	if (kind < 4.5 || kind > 6.5) {
		float low = 1.0 - smoothstep(0.08, 0.55, rest_h);
		float spot = vnoise(sp * 7.0);
		vec3 d = land > 1.5 ? mud : (land > 0.5 ? salt : dust);
		c = mix(c, d * (0.85 + 0.3 * spot), clamp(low * dust_k * (0.6 + 0.8 * spot), 0.0, 1.0));
		c *= mix(0.86, 1.03, smoothstep(0.0, 1.7, rest_h));
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	ALBEDO *= 1.0 + bump * 0.12;   // the weave and grain catch the light a little
}
