// A land's long soft veil (world/lands.gd): a shaft of light between the Dead Forest's trees, or a plume of sand
// blown off a crest of the Rust Dunes. A flat card that turns about its own length to face the eye, soft at
// its edges and ends, faded where it meets the ground and near the eye. Light is laid thin over what is behind;
// sand is laid thicker, as dust.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform float scroll = 0.0;    // how fast the grain runs along the card (blown sand); 0 for still light
uniform float grain = 0.0;     // how much the grain breaks it up (0: smooth light)
uniform float sky_fade = 0.0;  // 1: gone where only the far sky is behind it (light between trees)
uniform float thick = 0.25;    // how much it hides what is behind it at full strength
uniform float near = 2.0;      // fully gone this close to the eye, metres
uniform float clear = 9.0;     // fully shown from here out
uniform sampler2D noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;

varying float v_len;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 along = MODEL_MATRIX[1].xyz;
	v_len = length(along);
	vec3 ax = v_len > 1e-5 ? along / v_len : vec3(0.0, 1.0, 0.0);
	float wide = length(MODEL_MATRIX[0].xyz);
	vec3 to_eye = INV_VIEW_MATRIX[3].xyz - pos;
	// (a card seen end on has no side of its own: it takes the eye's, never a zero length)
	vec3 across = cross(ax, to_eye);
	vec3 side = dot(across, across) > 1e-8 ? normalize(across) : INV_VIEW_MATRIX[0].xyz;
	vec3 fwd = cross(side, ax);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * wide, 0.0), vec4(ax * v_len, 0.0), vec4(fwd, 0.0), vec4(pos, 1.0));
}

void fragment() {
	vec2 c = UV - vec2(0.5);
	// Soft across its width, and soft at both ends (the light thins as it nears the canopy and the ground)
	float side = 1.0 - smoothstep(0.1, 0.5, abs(c.x));
	float ends = smoothstep(0.0, 0.22, UV.y) * (1.0 - smoothstep(0.62, 1.0, UV.y));
	float g = texture(noise, vec2(UV.x * 0.6, UV.y * v_len * 0.05 + TIME * scroll * 0.12)).r;
	float body = mix(1.0, smoothstep(0.3, 0.8, g) * 1.6, grain);
	// Faded where it meets what stands behind it, so no hard line shows on the ground or a trunk
	float scene = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene, 1.0);
	float behind = -sv.z / sv.w;
	float meet = smoothstep(0.0, 2.5, behind + VERTEX.z);
	// Seen only against what stands near (trunks, the ground): never as a pillar against the open sky
	meet *= 1.0 - smoothstep(60.0, 160.0, behind) * sky_fade;
	float a = COLOR.a * side * ends * body * meet * smoothstep(near, clear, length(VERTEX)) * tint.a;
	ALBEDO = clamp(tint.rgb * COLOR.rgb, 0.0, 1.0);
	ALPHA = clamp(a * thick, 0.0, 1.0);
}
