shader_type canvas_item;
// Full-screen veil: vignette, the Riftwalker's glitch, the drowsy dimming and the white of revelation.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float vignette = 0.0;
uniform float rush = 0.0;    // a head rush from a smoke: the edges dim and grey, a slow pulse
uniform float queasy = 0.0;  // one smoke too many: pale and a little green
uniform float glitch = 0.0;
uniform float desat = 0.0;
uniform float dark = 0.0;
uniform float flash = 0.0;
uniform float blur = 0.0;
uniform float hurt = 0.0;
uniform float drunk = 0.0;   // drink in the blood (WAlchemy): the world wavers and doubles

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = floor(TIME * 12.0);
	if (glitch > 0.0) {
		float band = floor(uv.y * 24.0);
		float r = hash(vec2(band, t));
		if (r < glitch * 0.5) uv.x += (hash(vec2(t, band)) - 0.5) * 0.12 * glitch;
	}
	vec2 ghost = vec2(0.0);
	if (drunk > 0.0) {
		// A slow waver, and a second image that drifts off and comes back, as the eyes fail to agree
		uv += vec2(sin(uv.y * 7.0 + TIME * 1.3), cos(uv.x * 6.0 + TIME * 1.1)) * 0.004 * drunk;
		ghost = vec2(sin(TIME * 0.7), sin(TIME * 0.45 + 1.0) * 0.4) * 0.018 * drunk * (0.6 + 0.4 * sin(TIME * 0.23));
	}
	vec3 col;
	if (glitch > 0.0) {
		float o = 0.006 * glitch;
		col = vec3(texture(screen_tex, uv + vec2(o, 0)).r, texture(screen_tex, uv).g, texture(screen_tex, uv - vec2(o, 0)).b);
	} else {
		col = texture(screen_tex, uv).rgb;
	}
	if (blur > 0.0) {
		vec3 acc = col;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			acc += texture(screen_tex, uv + vec2(cos(a), sin(a)) * 0.006 * blur).rgb;
		}
		col = acc / 9.0;
	}
	if (drunk > 0.0) {
		col = mix(col, texture(screen_tex, uv + ghost).rgb, 0.4 * min(1.0, drunk * 1.6));
		col *= mix(vec3(1.0), vec3(1.05, 1.0, 0.9), drunk);   // a warm flush
	}
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l), desat);
	if (rush > 0.0 || queasy > 0.0) {
		float edge = smoothstep(0.2, 0.8, length(SCREEN_UV - 0.5));
		float pulse = 0.85 + 0.15 * sin(TIME * 2.2);
		col = mix(col, vec3(l) * 0.55, rush * edge * 0.55 * pulse);
		col = mix(col, col * vec3(0.92, 1.03, 0.9) + vec3(0.04, 0.05, 0.03), queasy * 0.6);
	}
	vec2 d = SCREEN_UV - 0.5;
	float v = 1.0 - smoothstep(0.25, 0.85, length(d) * (1.0 + vignette));
	col *= mix(1.0, v, clamp(vignette, 0.0, 1.0));
	col *= 1.0 - dark;
	col = mix(col, vec3(0.55, 0.05, 0.03), hurt * 0.45 * smoothstep(0.2, 0.75, length(d)));
	col = mix(col, vec3(1.0), flash);
	if (glitch > 0.0 && hash(vec2(floor(uv.y * 200.0), t)) < 0.03 * glitch) col = vec3(hash(uv + t));
	COLOR = vec4(col, 1.0);
}
