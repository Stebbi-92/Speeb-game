// An ash devil on the Ash Plains (world/lands.gd): a tall whirl of ash, narrow at its foot and flaring above,
// its grain spinning up and round. Drawn on an open cone; dense at the foot, thinning to nothing at the top,
// and gone near the eye, so one walked into never fills the view.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 ash : source_color = vec4(0.8, 0.74, 0.66, 1.0);
uniform float strength = 1.0;  // it rises and falls apart
uniform float lit = 1.0;       // the day's light on it
uniform float spin = 1.0;
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying float v_up;

void vertex() {
	// CylinderMesh: y runs -15 to 15; the whirl's top sways about its foot
	v_up = clamp(VERTEX.y / 30.0 + 0.5, 0.0, 1.0);
	float sway = v_up * v_up * 1.6;
	VERTEX.x += sin(TIME * 0.7 + v_up * 3.0) * sway;
	VERTEX.z += cos(TIME * 0.55 + v_up * 2.4) * sway;
}

void fragment() {
	vec2 uv = vec2(UV.x * 2.0 + TIME * 0.35 * spin + v_up * 1.4, v_up * 1.6 - TIME * 0.25 * spin);
	float g = texture(noise, uv).r;
	float g2 = texture(noise, uv * 2.3 + vec2(0.37, 0.11)).r;
	float body = smoothstep(0.35, 0.75, g * 0.7 + g2 * 0.4);
	float rim = pow(abs(dot(NORMAL, VIEW)), 0.7);
	float env = smoothstep(0.0, 0.05, v_up) * (1.0 - smoothstep(0.35, 1.0, v_up));
	float a = body * rim * env * strength * mix(0.95, 0.4, v_up) * smoothstep(3.0, 12.0, length(VERTEX));
	ALBEDO = ash.rgb * lit * mix(0.8, 1.1, g2);
	ALPHA = clamp(a, 0.0, 1.0);
}
