// Far ghost forms: the same, seen through (form_crowd.gdshaderinc).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
#define GHOST
#include "res://scripts/form_crowd.gdshaderinc"
