shader_type spatial;
// The land's own stone (WDress.cover): the rocks keep their own grain and shape, and each land lays
// its own colour over them. The Ash Plains' stones are grey-brown with ash settled on their tops; the Rust Dunes'
// are red sandstone, banded where the wind has cut them, with red sand drifted on their tops; the Dead Forest's
// are grey-green, mossed on every face that looks up (the art bible's palette by land).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool has_normal = false;
uniform vec4 albedo_mul : source_color = vec4(1.0);
uniform vec3 tint : source_color = vec3(1.0);       // multiplied into the stone's own colour
uniform float keep = 1.0;                           // how much of the stone's own hue is kept (1 all, 0 grey)
uniform vec3 top_col : source_color = vec3(0.54, 0.5, 0.45);
uniform float top_k = 0.0;                          // how much of each upward face is covered
uniform vec3 band_col : source_color = vec3(0.6, 0.3, 0.16);
uniform float band_k = 0.0;                         // the sandstone's beds, by height in the world
uniform bool tri = false;                           // the stone's grain laid by the world, not the mesh (shapes drawn in code)
uniform float tri_scale = 0.18;

varying vec3 w_pos;
varying vec3 w_up;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c;
	if (tri) {
		vec3 bw = pow(abs(w_up), vec3(4.0));
		bw /= (bw.x + bw.y + bw.z);
		vec3 q = w_pos * tri_scale;
		c = (texture(albedo_tex, q.zy).rgb * bw.x + texture(albedo_tex, q.xz).rgb * bw.y + texture(albedo_tex, q.xy).rgb * bw.z) * albedo_mul.rgb;
	} else {
		c = texture(albedo_tex, UV).rgb * albedo_mul.rgb;
	}
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, keep) * tint;
	// The beds of the stone: thin bands by height, wavering a little, some lighter and some darker
	if (band_k > 0.0) {
		float wv = noise(w_pos * vec3(0.35, 0.0, 0.35)) * 1.6;
		float b = sin((w_pos.y + wv) * 3.1) * 0.5 + 0.5;
		float b2 = sin((w_pos.y + wv * 0.6) * 9.7) * 0.5 + 0.5;
		c = mix(c, c * band_col * 2.0, band_k * (0.55 * b + 0.25 * b2));
	}
	// What lies on the tops: patchy, thickest on the flattest faces, thinning down the sides
	if (top_k > 0.0) {
		float n = noise(w_pos * 1.7) * 0.6 + noise(w_pos * 6.3) * 0.4;
		float up = smoothstep(0.35, 0.85, w_up.y + (n - 0.5) * 0.5);
		float cover = clamp(up * top_k * (0.6 + 0.8 * n), 0.0, 1.0);
		c = mix(c, top_col * (0.8 + 0.4 * n), cover);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(texture(rough_tex, tri ? w_pos.xz * tri_scale : UV).g, 0.55, 1.0);
	METALLIC = 0.0;
	if (has_normal && !tri) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
}
