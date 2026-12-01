// A screen-wide pass before the glow: a pixel some card has made "not a number" (or endless light) is put
// back to black, so the glow cannot spread it over the sky as flat cyan, blue, red or yellow.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);   // the quad covers the whole screen, whatever the camera
}

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	bool bad = any(isnan(c)) || any(isinf(c));
	ALBEDO = bad ? vec3(0.0) : min(c, vec3(64.0));
	ALPHA = 1.0;
}
