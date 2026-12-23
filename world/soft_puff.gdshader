// A puff of smoke, dust, steam or mist: turned to the eye, gone as the eye comes into it, and soft where it
// meets the ground or a wall. It is the engine's own material for this, line for line, but for the last fade.
//
// The engine works that fade out as smoothstep(behind + soft, behind, here), its first edge above its second,
// which the shader language leaves undefined: a card's driver may give any number for it. Against the far sky
// that number can be in the thousands; as the puff's thickness it then turns the picture inside out once for
// each puff, in black, white and pure colours (the rings in the sky on a 3070). Here the edges are in order
// and the thickness is held between none and all.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool own_color = true;   // the particle's own colour is laid over it
uniform float near = 0.4;        // gone this close to the eye, metres
uniform float clear = 2.5;       // fully there from here out
uniform float soft = 0.6;        // how deep the soft edge is where it meets something

void vertex() {
	mat4 at = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x;
	at = at * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * at;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 c = albedo * texture(puff, UV);
	if (own_color) {
		c *= COLOR;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
	float d = textureLod(depth_texture, SCREEN_UV, 0.0).r;
	if (OUTPUT_IS_SRGB) {
		d = d * 2.0 - 1.0;   // (the Compatibility renderer counts depth from -1)
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	// (how far this bit of puff stands before what is behind it, in metres)
	float gap = VERTEX.z - behind.z / behind.w;
	float edge = clamp(gap / soft, 0.0, 1.0);
	edge = edge * edge * (3.0 - 2.0 * edge);
	ALPHA = clamp(c.a * smoothstep(near, clear, length(VERTEX)) * edge, 0.0, 1.0);
}
