// A form's near skin, bent by its bones (SculptForm). The paint is in form_paint.gdshaderinc.
shader_type spatial;
#include "res://scripts/form_paint.gdshaderinc"

void vertex() {
	v_rest = CUSTOM0.xyz; SET_MAT(CUSTOM0.w)
	v_rest_n = CUSTOM1.xyz; v_occ = CUSTOM1.w;
}

void fragment() {
	paint_fragment(ALBEDO, ROUGHNESS, METALLIC, EMISSION, NORMAL, VERTEX, FRONT_FACING);
}
