// The far forms of a kind, drawn as one MultiMesh (FormCrowd). Each vertex's place on every frame of each gait
// is in the moves texture (tools/make_forms.gd): row (gait * frames + frame) * rows + vertex / vw, column
// vertex % vw; a place, then its normal, side by side (vw columns each). INSTANCE_CUSTOM: phase, gait.
shader_type spatial;
#include "res://scripts/form_paint.gdshaderinc"

uniform sampler2D moves : filter_nearest;
uniform int vw = 1024;
uniform int rows = 1;
uniform int frames = 20;

void vertex() {
	v_rest = CUSTOM0.xyz; SET_MAT(CUSTOM0.w)
	v_rest_n = CUSTOM1.xyz; v_occ = CUSTOM1.w;
	float fr = fract(INSTANCE_CUSTOM.r) * float(frames);
	int f0 = int(floor(fr));
	int f1 = (f0 + 1) % frames;
	float w = fr - float(f0);
	int g = int(INSTANCE_CUSTOM.g + 0.5);
	int x = VERTEX_ID % vw;
	int y = VERTEX_ID / vw;
	ivec2 a = ivec2(x, y + (g * frames + f0) * rows);
	ivec2 b = ivec2(x, y + (g * frames + f1) * rows);
	VERTEX = mix(texelFetch(moves, a, 0).xyz, texelFetch(moves, b, 0).xyz, w);
	NORMAL = normalize(mix(texelFetch(moves, a + ivec2(vw, 0), 0).xyz, texelFetch(moves, b + ivec2(vw, 0), 0).xyz, w));
}

void fragment() {
	paint_fragment(ALBEDO, ROUGHNESS, METALLIC, EMISSION, NORMAL, VERTEX, FRONT_FACING);
}
