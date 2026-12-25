// The body of a form's near skin (form_skin.gdshader, and form_skin_ghost.gdshader with GHOST).
#include "res://scripts/form_paint.gdshaderinc"

void vertex() {
	v_rest = CUSTOM0.xyz; SET_MAT(CUSTOM0.w)
	v_rest_n = CUSTOM1.xyz; v_occ = CUSTOM1.w;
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
