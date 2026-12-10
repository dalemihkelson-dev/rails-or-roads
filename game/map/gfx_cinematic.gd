extends CompositorEffect
## "Cinematic" graphics tier (Settings > Graphics > Cinematic). Opt-in, desktop Forward+ only.
## A compositor effect (one compute pass on the HDR image, before tonemapping) that adds:
##  - soft ink outlines from depth creases and silhouettes, so buildings read clearly at any zoom,
##  - a gentle colour grade (warm highlights, cool shadows, contrast around mid-grey),
##  - a light vignette.
## apply() also adds sky-lit ambient, stronger SSAO, SSIL, softer sun penumbrae and
## volumetric fog for light shafts at dawn and dusk. Turning the tier off restores every value it
## changed, so High looks exactly as before. Reusable: any studio Godot 3D scene can call
## GfxCinematic.apply(camera, environment, sun, true).

const GLSL := """
#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D color_image;
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(push_constant, std430) uniform Params {
	mat4 inv_proj;
	vec4 a;   // size.xy, outline strength, vignette
	vec4 b;   // split-tone amount, contrast, outline fade start, outline fade end (view units)
	vec4 oc;  // outline colour
} p;

float lin_z(ivec2 px) {
	px = clamp(px, ivec2(0), ivec2(p.a.xy) - 1);
	vec2 uv = (vec2(px) + 0.5) / p.a.xy;
	float d = texelFetch(depth_tex, px, 0).r;
	// reverse-Z: 0 is the far plane / sky. Treat it (and any degenerate w) as "very far" so no
	// NaN or Inf reaches the outline or the colour.
	const float FAR = 1e6;
	if (d <= 0.0) return FAR;
	vec4 v = p.inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	if (abs(v.w) < 1e-6) return FAR;
	float z = abs(v.z / v.w);
	return (isnan(z) || isinf(z)) ? FAR : min(z, FAR);
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= int(p.a.x) || px.y >= int(p.a.y)) return;
	vec4 c = imageLoad(color_image, px);
	float z = lin_z(px);
	// second derivative of view depth, relative to distance: fires on silhouettes and roof/wall creases
	float zl = lin_z(px + ivec2(-1, 0)), zr = lin_z(px + ivec2(1, 0));
	float zu = lin_z(px + ivec2(0, -1)), zd = lin_z(px + ivec2(0, 1));
	float e = (abs(zl + zr - 2.0 * z) + abs(zu + zd - 2.0 * z)) / max(z, 1e-3);
	float edge = smoothstep(0.015, 0.06, e) * (1.0 - smoothstep(p.b.z, p.b.w, z));
	edge = (isnan(edge) || isinf(edge)) ? 0.0 : edge;
	c.rgb = mix(c.rgb, p.oc.rgb * c.rgb, edge * p.a.z);
	// grade: cool shadows, warm highlights, contrast around mid-grey (scene is linear HDR here)
	float l = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 tint = mix(vec3(0.96, 1.0, 1.07), vec3(1.06, 1.0, 0.93), smoothstep(0.03, 0.5, l));
	c.rgb *= mix(vec3(1.0), tint, p.b.x);
	c.rgb = pow(max(c.rgb, vec3(0.0)) / 0.18, vec3(p.b.y)) * 0.18;
	vec2 uv = (vec2(px) + 0.5) / p.a.xy - 0.5;
	c.rgb *= 1.0 - p.a.w * dot(uv, uv) * 2.0;
	imageStore(color_image, px, c);
}
"""

var outline_strength := 0.8
var outline_color := Color(0.1, 0.11, 0.15)
var split_tone := 0.6
var contrast := 1.05
var vignette := 0.2
var fade_start := 250.0
var fade_end := 2500.0

var rd: RenderingDevice
var shader: RID
var pipeline: RID
var sampler: RID
var ok := false


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	rd = RenderingServer.get_rendering_device()
	if rd:
		RenderingServer.call_on_render_thread(_build)


func _build() -> void:
	var src := RDShaderSource.new()
	src.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	src.source_compute = GLSL
	var spirv := rd.shader_compile_spirv_from_source(src)
	if spirv.compile_error_compute != "":
		push_warning("Cinematic graphics off: " + spirv.compile_error_compute)
		return
	shader = rd.shader_create_from_spirv(spirv)
	if not shader.is_valid():
		return
	pipeline = rd.compute_pipeline_create(shader)
	var ss := RDSamplerState.new()
	ss.min_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	ss.mag_filter = RenderingDevice.SAMPLER_FILTER_NEAREST
	sampler = rd.sampler_create(ss)
	ok = pipeline.is_valid()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and rd:
		if sampler.is_valid():
			rd.free_rid(sampler)
		if shader.is_valid():
			rd.free_rid(shader)  # also frees the pipeline


func _render_callback(type: int, render_data: RenderData) -> void:
	if not ok or type != EFFECT_CALLBACK_TYPE_POST_TRANSPARENT:
		return
	var buffers := render_data.get_render_scene_buffers() as RenderSceneBuffersRD
	var scene := render_data.get_render_scene_data()
	if buffers == null or scene == null:
		return
	var size := buffers.get_internal_size()
	if size.x == 0 or size.y == 0:
		return
	var groups := Vector3i((size.x - 1) / 8 + 1, (size.y - 1) / 8 + 1, 1)
	for view in buffers.get_view_count():
		var inv: Projection = scene.get_view_projection(view).inverse()
		var pc := PackedFloat32Array()
		for col in 4:
			var v: Vector4 = inv[col]
			pc.append_array([v.x, v.y, v.z, v.w])
		pc.append_array([size.x, size.y, outline_strength, vignette])
		pc.append_array([split_tone, contrast, fade_start, fade_end])
		pc.append_array([outline_color.r, outline_color.g, outline_color.b, 1.0])
		var u_color := RDUniform.new()
		u_color.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u_color.binding = 0
		u_color.add_id(buffers.get_color_layer(view))
		var u_depth := RDUniform.new()
		u_depth.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u_depth.binding = 1
		u_depth.add_id(sampler)
		u_depth.add_id(buffers.get_depth_layer(view))
		var uset := UniformSetCacheRD.get_cache(shader, 0, [u_color, u_depth])
		var cl := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(cl, pipeline)
		rd.compute_list_bind_uniform_set(cl, uset, 0)
		var bytes := pc.to_byte_array()
		rd.compute_list_set_push_constant(cl, bytes, bytes.size())
		rd.compute_list_dispatch(cl, groups.x, groups.y, groups.z)
		rd.compute_list_end()


## Environment and sun values the tier changes. Turning it off restores the value that was there
## before, but only where the value is still the one the tier set: anything the game changed in the
## meantime (quality level, weather, season) is left alone, so nothing stale comes back.
const _ENV_KEYS := ["tonemap_exposure", "tonemap_white", "ambient_light_source",
	"ambient_light_sky_contribution", "ssil_enabled", "ssil_intensity", "ssao_intensity",
	"volumetric_fog_enabled", "volumetric_fog_density", "volumetric_fog_length",
	"volumetric_fog_anisotropy", "volumetric_fog_albedo", "volumetric_fog_sky_affect",
	"volumetric_fog_detail_spread", "adjustment_saturation"]
const _META := "gfx_cinematic_saved"


static func _env_values() -> Dictionary:
	# ACES stays (the game's tuned look); a touch more exposure and a later white point for HDR glints
	return {
		"tonemap_exposure": 1.08, "tonemap_white": 8.0,
		"ambient_light_source": Environment.AMBIENT_SOURCE_SKY, "ambient_light_sky_contribution": 0.55,
		"ssao_intensity": 2.0, "ssil_enabled": true, "ssil_intensity": 1.0,
		"adjustment_saturation": 1.12, "volumetric_fog_enabled": true,
		"volumetric_fog_density": 0.0015, "volumetric_fog_length": 160.0,
		"volumetric_fog_detail_spread": 2.0, "volumetric_fog_anisotropy": 0.7,
		"volumetric_fog_albedo": Color(0.92, 0.94, 1.0), "volumetric_fog_sky_affect": 0.0,
	}


static func _sun_values() -> Dictionary:
	return {"shadow_blur": 1.0, "light_angular_distance": 0.6,  # soft PCSS penumbrae
		"light_volumetric_fog_energy": 1.4}


## True only on the Forward+ renderer (Mobile also has a RenderingDevice but no volumetric fog,
## and Compatibility has neither).
static var force_supported := false  # tests only: lets headless runs exercise apply()


static func supported() -> bool:
	if force_supported:
		return true
	return RenderingServer.get_rendering_device() != null \
		and RenderingServer.get_current_rendering_method() == "forward_plus"


static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
		return is_equal_approx(float(a), float(b))
	if a is Color and b is Color:
		return (a as Color).is_equal_approx(b)
	return a == b


## Each object (environment, sun) keeps its own saved values, so a sun added after the tier was
## turned on is still saved and restored correctly.
static func _push(obj: Object, values: Dictionary) -> void:
	if not obj.has_meta(_META):
		var saved := {}
		for k in values:
			saved[k] = obj.get(k)
		obj.set_meta(_META, saved)
		for k in values:
			obj.set(k, values[k])
		return
	# Already on (e.g. set_quality(3) again): re-apply a value only where it is back at the original
	# (the caller reset it); a value the game changed since (weather, season) is left alone.
	var saved: Dictionary = obj.get_meta(_META)
	for k in values:
		if not saved.has(k):
			saved[k] = obj.get(k)
			obj.set(k, values[k])
		elif _same(obj.get(k), saved[k]):
			obj.set(k, values[k])


static func _pop(obj: Object, values: Dictionary) -> void:
	if obj == null or not obj.has_meta(_META):
		return
	var saved: Dictionary = obj.get_meta(_META)
	for k in values:
		if saved.has(k) and _same(obj.get(k), values[k]):
			obj.set(k, saved[k])
	obj.remove_meta(_META)


## Turn the tier on or off for a camera, its environment and the sun.
static func apply(cam: Camera3D, env: Environment, sun: DirectionalLight3D, on: bool) -> void:
	if not cam or not env:
		return
	var script := load("res://map/gfx_cinematic.gd")
	if on:
		if not supported():
			return  # compositor effects and volumetric fog need Forward+
		_push(env, _env_values())
		if sun:
			_push(sun, _sun_values())
		if cam.compositor == null:
			cam.compositor = Compositor.new()
		var has := false
		for e in cam.compositor.compositor_effects:
			if e != null and e.get_script() == script:
				has = true
		if not has:
			var effects: Array[CompositorEffect] = cam.compositor.compositor_effects
			effects.append(script.new())
			cam.compositor.compositor_effects = effects
	else:
		_pop(env, _env_values())
		_pop(sun, _sun_values())
		if cam.compositor:
			var keep: Array[CompositorEffect] = []
			for e in cam.compositor.compositor_effects:
				if e != null and e.get_script() != script:
					keep.append(e)
			cam.compositor.compositor_effects = keep
