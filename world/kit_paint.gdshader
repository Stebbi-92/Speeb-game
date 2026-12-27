shader_type spatial;
// The build kit painted (art bible, section 4: "a simple shape with a flat surface is a fail"). The kit's models
// are coloured flat, from a palette picture (colormap) or one colour a surface; here each spot of them is painted
// by what it is made of, from the painted kit the boats and the Lamp-Horse wear (WVessels): its timber as grained
// planks, its iron as hammered iron, its canvas as cloth, its paint as worn paint, in the kit's own shade but
// pulled toward the waste's muted woods. Stone and greys keep their colour, weathered. Laid on in the piece's own
// space along the face's main axis, so the grain moves with the piece and keeps its size however it is scaled.

uniform sampler2D colormap : source_color, filter_nearest, repeat_enable;
uniform bool use_map = true;
uniform vec4 base_col : source_color = vec4(1.0);
uniform float tile = 1.0;   // the piece's own units in a metre of the world, over the look's tile
uniform int mode = 0;   // 0 as the colours say; 1 canvas (a tent, a bedroll: its "timber" is canvas); 2 stone (its pale greys are stone); 3 iron (all of it but glass)

uniform sampler2D planks_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planks_o : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D iron_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D iron_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D iron_o : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth_o : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint_o : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 l_pos;
varying vec3 l_nrm;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}

vec3 to_lin(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	l_pos = VERTEX;
	l_nrm = NORMAL;
}

void fragment() {
	vec3 lin = use_map ? texture(colormap, UV).rgb : base_col.rgb;
	vec3 sc = pow(max(lin, vec3(0.0)), vec3(1.0 / 2.2));   // the kit's colour as it was picked (sRGB)
	vec3 hsv = rgb2hsv(sc);
	float lum = dot(sc, vec3(0.2126, 0.7152, 0.0722));
	// The face's main axis picks the plane the look is laid on
	vec3 an = abs(l_nrm);
	vec2 uv = an.x > an.y && an.x > an.z ? l_pos.zy : (an.y > an.z ? l_pos.xz : l_pos.xy);
	// What it is made of
	int look = 4;   // 0 planks, 1 iron, 2 cloth, 3 paint, 4 as it is (stone, greys)
	if (hsv.x > 0.5 && hsv.x < 0.78 && hsv.y >= 0.4 && hsv.z < 0.75) {
		look = 1;
	} else if (hsv.x > 0.45 && hsv.x < 0.78 && hsv.y >= 0.4) {
		look = 5;   // water, glass: as the kit has it
	} else if (mode == 1 && hsv.y >= 0.18 && (hsv.x < 0.15 || hsv.x > 0.95)) {
		look = 2;
	} else if (hsv.y < 0.18 && lum > 0.55) {
		look = 2;
	} else if (hsv.y >= 0.18 && (hsv.x < 0.15 || hsv.x > 0.95)) {
		look = 0;
	} else if (hsv.y >= 0.18 && !(hsv.x > 0.5 && hsv.x < 0.78)) {
		look = 3;
	}   // (the kit's pale blue-greys are its stone: they stay stone)
	if (mode == 2 && hsv.y < 0.18) {
		look = 4;
	} else if (mode == 3 && look != 5) {
		look = 1;
	}
	vec3 alb;
	vec3 nm = vec3(0.5, 0.5, 1.0);
	float rough = 0.95;
	if (look == 0) {
		vec2 u = uv * tile / 3.5;
		float shade = clamp(lum / 0.6, 0.45, 0.85);
		vec3 hue = mix(sc, vec3(0.6, 0.5, 0.4), 0.75);
		alb = texture(planks_a, u).rgb * to_lin(mix(vec3(1.0), hue, 0.25) * shade);
		nm = texture(planks_n, u).rgb;
		rough = texture(planks_o, u).g;
	} else if (look == 1) {
		vec2 u = uv * tile;
		alb = texture(iron_a, u).rgb * to_lin(vec3(clamp(lum / 0.2, 0.7, 1.25)));
		nm = texture(iron_n, u).rgb;
		rough = texture(iron_o, u).g;
		METALLIC = texture(iron_o, u).b;
	} else if (look == 2) {
		vec2 u = uv * tile / (mode == 1 ? 5.0 : 2.0);
		vec3 cl = mode == 1 ? mix(vec3(0.74, 0.68, 0.57), sc, 0.12) : mix(vec3(1.0), sc, 0.4) * 0.92;
		alb = texture(cloth_a, u).rgb * to_lin(cl);
		nm = texture(cloth_n, u).rgb;
		rough = texture(cloth_o, u).g;
	} else if (look == 3) {
		vec2 u = uv * tile;
		vec3 dye = hsv2rgb(vec3(hsv.x, hsv.y * 0.7, clamp(hsv.z * 0.8, 0.2, 0.85)));
		// (the paint picture is red; its light and dark are kept and the kit's own colour laid in)
		float g = dot(texture(paint_a, u).rgb, vec3(0.2126, 0.7152, 0.0722)) / 0.089;
		alb = vec3(g) * to_lin(dye);
		nm = texture(paint_n, u).rgb;
		rough = texture(paint_o, u).g;
	} else if (look == 5) {
		alb = lin;
		rough = 0.15;
	} else {
		// Stone and greys: their own colour, given the grit and stains of the iron picture's light and dark
		vec2 u = uv * tile * 0.7;
		float g = dot(texture(iron_a, u).rgb, vec3(0.2126, 0.7152, 0.0722)) / 0.07;
		// (worn stone stays grey, art bible: the kit's blue cast taken out, warmed a little toward the ash)
		float gl = dot(lin, vec3(0.2126, 0.7152, 0.0722));
		alb = mix(lin, vec3(gl), 0.85) * vec3(0.62, 0.59, 0.55) * clamp(g, 0.55, 1.5);
		nm = texture(iron_n, u).rgb;
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	NORMAL_MAP = nm;
}
