class_name WScrubPass
extends CompositorEffect
## The bad-pixel scrub, done properly: after everything see-through is drawn and before the glow, each pixel
## that is "not a number" or endless is put back to the haze's colour, and every other is kept between black
## and a bright cap. Written straight into the picture by a small compute pass, so nothing can carry a bad
## pixel past it.
##
## Why not the old screen-wide card (scrub.gdshader): a card is blended over what is there, and a blend still
## multiplies what is there by its share (none, for a card fully over it), and nothing times "not a number" is
## still not a number. So on a real card the bad pixel stayed bad, and the glow spread it over the sky in a flat
## disc (magenta on a 3070, cyan before it). The card also ran before the rain, the smoke and the other
## see-through things, which can make bad pixels of their own. The test here reads the number's bits, so no
## driver may fold it away as it may fold isnan().

const CODE := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D color_image;
layout(push_constant, std430) uniform Params {
	vec4 fallback;   // rgb: what a bad pixel becomes; a: the brightest a pixel may be
	vec2 size;
	vec2 grade;      // x: saturation, y: contrast (1, 1 leaves the picture as it is)
	vec4 tint;       // rgb: the hour's warmth or cold laid over the picture (1, 1, 1 leaves it)
} params;

// Every exponent bit set: not a number, or endless (read from the bits: nothing may assume it away)
bool bad(float v) {
	return (floatBitsToUint(v) & 0x7F800000u) == 0x7F800000u;
}

void main() {
	ivec2 uv = ivec2(gl_GlobalInvocationID.xy);
	if (uv.x >= int(params.size.x) || uv.y >= int(params.size.y)) {
		return;
	}
	vec4 c = imageLoad(color_image, uv);
	if (bad(c.r) || bad(c.g) || bad(c.b) || bad(c.a)) {
		imageStore(color_image, uv, vec4(params.fallback.rgb, 1.0));
		return;
	}
	vec3 k = min(max(c.rgb, vec3(0.0)), vec3(params.fallback.a));
	if (params.grade != vec2(1.0) || params.tint.rgb != vec3(1.0)) {
		// The grade, on light that is already clean: colour pushed away from its own brightness, then
		// contrast about middle grey (0.18 of white, in linear light), and clamped again
		float l = dot(k, vec3(0.2126, 0.7152, 0.0722));
		k = max(vec3(l) + (k - vec3(l)) * params.grade.x, vec3(0.0)) * params.tint.rgb;
		k = 0.18 * pow(k / 0.18, vec3(params.grade.y));
		k = min(k, vec3(params.fallback.a));
	}
	if (any(notEqual(k, c.rgb))) {
		imageStore(color_image, uv, vec4(k, c.a));
	}
}
"""

## What a bad pixel becomes: the haze's colour, so one that was bad reads as a little more haze.
var fallback := Color(0.62, 0.55, 0.46)
## The brightest a good pixel may be (as the old card had it).
var cap := 64.0
## The colour grade (see Level.apply_quality): saturation and contrast; 1 and 1 leave the picture alone.
var saturation := 1.0
var contrast := 1.0
## The hour's tint, multiplied into the picture with the grade: warm at dawn, cold in the blue hour and the night.
var tint := Color(1, 1, 1)
## Set once the pass is built on the render thread: false where it cannot be (no compute, or it failed).
var ready := false
var failed := false

var _rd: RenderingDevice
var _shader: RID
var _pipeline: RID


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true   # with MSAA on, the resolved picture (the one the glow reads)
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		failed = true
		return
	RenderingServer.call_on_render_thread(_build)


## Whether this renderer can run a compute pass at all (Forward+ and Mobile; not Compatibility, not headless).
static func supported() -> bool:
	return RenderingServer.get_rendering_device() != null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd != null and _shader.is_valid():
		_rd.free_rid(_shader)   # (its pipeline goes with it)


func _build() -> void:
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = CODE
	var spirv := _rd.shader_compile_spirv_from_source(src)
	if spirv == null or spirv.compile_error_compute != "":
		push_warning("scrub pass: %s" % (spirv.compile_error_compute if spirv else "no compiler"))
		failed = true
		return
	_shader = _rd.shader_create_from_spirv(spirv, "Scrub")
	if not _shader.is_valid():
		failed = true
		return
	_pipeline = _rd.compute_pipeline_create(_shader)
	if not _pipeline.is_valid():
		failed = true
		return
	ready = true


func _render_callback(type: int, render_data: RenderData) -> void:
	if not ready or type != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT:
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null:
		return
	var size: Vector2i = buffers.get_internal_size()
	if size.x <= 0 or size.y <= 0:
		return
	var f := fallback
	var push := PackedFloat32Array([f.r, f.g, f.b, cap, float(size.x), float(size.y), saturation, contrast,
		tint.r, tint.g, tint.b, 1.0]).to_byte_array()
	for view in buffers.get_view_count():
		var img: RID = buffers.get_color_layer(view)
		# The picture must be the half-float one this pass is written for; anything else is left alone
		if not img.is_valid() or _rd.texture_get_format(img).format != RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT:
			continue
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u.binding = 0
		u.add_id(img)
		var uset := UniformSetCacheRD.get_cache(_shader, 0, [u])
		var cl := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(cl, _pipeline)
		_rd.compute_list_bind_uniform_set(cl, uset, 0)
		_rd.compute_list_set_push_constant(cl, push, push.size())
		_rd.compute_list_dispatch(cl, (size.x + 7) / 8, (size.y + 7) / 8, 1)
		_rd.compute_list_end()
