// The body of a form's near skin (form_skin.gdshader, and form_skin_ghost.gdshader with GHOST).
#include "res://scripts/form_paint.gdshaderinc"
#ifdef GHOST
instance uniform float seen = 0.0;   // (the Unseen) how plainly it shows: 0 a ghost, 1 wholly there
#endif

instance uniform vec4 own = vec4(0.0);   // (people) its own look: see v_own (FoeBody sets it)

void vertex() {
	v_own = own;
	VERTEX += own_girth(CUSTOM0.xyz, NORMAL, own.z);
	float mm = own_piece(CUSTOM0.w, own, VERTEX);
	v_rest = CUSTOM0.xyz; SET_MAT(mm)
	v_rest_n = CUSTOM1.xyz; v_occ = CUSTOM1.w;
}

void fragment() {
	paint_fragment(ALBEDO, ROUGHNESS, METALLIC, EMISSION, NORMAL, VERTEX, FRONT_FACING);
#ifdef GHOST
	// a ghost: pale, lit from within, seen through where it is seen edge-on, and gone to nothing below the knee
	vec3 vn = normalize(NORMAL);
	float rim = pow(1.0 - clamp(abs(dot(vn, normalize(-VERTEX))), 0.0, 1.0), 2.0);
	float g = dot(ALBEDO, vec3(0.3, 0.5, 0.2));
	vec3 alb0 = ALBEDO, em0 = EMISSION;
	ALBEDO = mix(vec3(g), warn.rgb, 0.25) * 0.6;
	EMISSION += warn.rgb * (0.25 + 0.9 * rim) + EMISSION * 0.5;
	ALPHA = clamp((0.32 + 0.6 * rim) * smoothstep(0.08, 0.75, v_rest.y), 0.0, 1.0);
	ALBEDO = mix(ALBEDO, alb0, seen);
	EMISSION = mix(EMISSION, em0 + warn.rgb * 0.15 * rim, seen);
	ALPHA = mix(ALPHA, 1.0, seen);
#endif
}
