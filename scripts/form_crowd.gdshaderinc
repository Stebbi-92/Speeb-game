// The far forms of a kind, drawn as one MultiMesh (FormCrowd). Each vertex's place on every frame of each gait
// is in the moves texture (tools/make_forms.gd): row (gait * frames + frame) * rows + vertex / vw, column
// vertex % vw; a place, then its normal, side by side (vw columns each). INSTANCE_CUSTOM: phase, gait.
#include "res://scripts/form_paint.gdshaderinc"

uniform sampler2D moves : filter_nearest;
uniform int vw = 1024;
uniform int rows = 1;
uniform int frames = 20;

void vertex() {
	v_rest = CUSTOM0.xyz;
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
	// its own look (FormCrowd: INSTANCE_CUSTOM.b its seed, .a its pieces' mask + 1 and its girth, as mask + 1 + girth's 0..0.99)
	float pm = floor(INSTANCE_CUSTOM.a);
	v_own = vec4(INSTANCE_CUSTOM.b, pm, pm > 0.5 ? (INSTANCE_CUSTOM.a - pm) * 2.0 - 1.0 : 0.0, 0.0);
	VERTEX += own_girth(CUSTOM0.xyz, NORMAL, v_own.z);
	float mm = own_piece(CUSTOM0.w, v_own, VERTEX);
	SET_MAT(mm)
}

void fragment() {
	paint_fragment(ALBEDO, ROUGHNESS, METALLIC, EMISSION, NORMAL, VERTEX, FRONT_FACING);
#ifdef GHOST
	// a ghost: pale, lit from within, seen through where it is seen edge-on, and gone to nothing below the knee
	vec3 vn = normalize(NORMAL);
	float rim = pow(1.0 - clamp(abs(dot(vn, normalize(-VERTEX))), 0.0, 1.0), 2.0);
	float g = dot(ALBEDO, vec3(0.3, 0.5, 0.2));
	ALBEDO = mix(vec3(g), warn.rgb, 0.25) * 0.6;
	EMISSION += warn.rgb * (0.25 + 0.9 * rim) + EMISSION * 0.5;
	ALPHA = clamp((0.32 + 0.6 * rim) * smoothstep(0.08, 0.75, v_rest.y), 0.0, 1.0);
#endif
}
