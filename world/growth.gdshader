// What grows low on the land (world/growth.gd): a tuft of fern, grass or bracken on two crossed cards, its
// shape from the code-painted atlas (one column a kind), its colour its own. It sways from the foot up with
// the wind, shrinks away toward the edge of its reach so none pops in, and takes the light as foliage does:
// lit through as much as on its face, never black on its back.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float reach = 46.0;
uniform float kinds = 3.0;

varying float v_kind;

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
	v_kind = INSTANCE_CUSTOM.x;
	// Light it as a mass of leaves: the normal leans up, so both faces of a card take the sky
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.7));
}

void fragment() {
	vec2 uv = vec2((UV.x + floor(v_kind + 0.5)) / kinds, UV.y);
	vec4 t = texture(atlas, uv);
	// Darker at the foot, where the tuft shades itself
	float shade = mix(0.4, 1.0, 1.0 - UV.y * 0.85);
	ALBEDO = COLOR.rgb * t.r * shade;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.9;
	BACKLIGHT = COLOR.rgb * 0.25;
}
