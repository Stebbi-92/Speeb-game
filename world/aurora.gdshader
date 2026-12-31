// The Frostmark's green-violet light at night (world/lands.gd; the art bible: "huge pale sky, green-violet light
// at night"). A long curtain hung high and far off, folding slowly as it drifts; bright and green along its lower
// edge, thinning to violet as it rises, broken into rays that crawl along it. Added over the sky, never fogged,
// never seen by day.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform float seed = 0.0;
uniform vec3 low_col : source_color = vec3(0.3, 0.95, 0.55);
uniform vec3 high_col : source_color = vec3(0.62, 0.34, 0.9);
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;

void vertex() {
	float x = VERTEX.x;
	// The curtain folds: long slow waves along it, and a smaller ripple running through them
	VERTEX.z += sin(x * 0.004 + TIME * 0.05 + seed) * 110.0 + sin(x * 0.011 - TIME * 0.09 + seed * 2.0) * 35.0;
	VERTEX.y += sin(x * 0.006 + TIME * 0.03 + seed) * 25.0;
}

void fragment() {
	float h = 1.0 - UV.y;   // 0 at its lower edge, 1 at its top
	float rays = texture(noise, vec2(UV.x * 5.0 + TIME * 0.008 + seed, 0.3)).r;
	rays = 0.25 + smoothstep(0.35, 0.8, rays) * 0.9;
	float fine = texture(noise, vec2(UV.x * 34.0 - TIME * 0.025, h * 0.3 + seed)).r;
	float body = smoothstep(0.0, 0.07, h) * pow(1.0 - h, 1.6) * (0.55 + 0.45 * fine);
	float ends = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	vec3 c = mix(low_col, high_col, smoothstep(0.25, 0.85, h));
	ALBEDO = c;
	ALPHA = clamp(body * rays * ends * strength * 0.75, 0.0, 1.0);
}
