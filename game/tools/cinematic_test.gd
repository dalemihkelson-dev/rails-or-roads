extends SceneTree
## Headless test for the Cinematic tier's save/restore rules (no GPU needed).
## Run: godot --headless --path game -s res://tools/cinematic_test.gd

const C := preload("res://map/gfx_cinematic.gd")
var bad := 0


func expect(ok: bool, what: String) -> void:
	print(("ok      " if ok else "FAILED  ") + what)
	if not ok:
		bad += 1


func _initialize() -> void:
	# High -> Cinematic -> High restores everything
	var env := Environment.new()
	env.tonemap_exposure = 1.0
	env.ssil_enabled = true
	env.ssil_intensity = 0.8
	env.volumetric_fog_enabled = false
	var sun := DirectionalLight3D.new()
	sun.shadow_blur = 1.5
	C._push(env, C._env_values())
	C._push(sun, C._sun_values())
	expect(is_equal_approx(env.tonemap_exposure, 1.08) and env.volumetric_fog_enabled, "tier values applied")
	C._push(env, C._env_values())  # applying twice must not overwrite the saved originals
	C._pop(env, C._env_values())
	C._pop(sun, C._sun_values())
	expect(is_equal_approx(env.tonemap_exposure, 1.0), "exposure restored")
	expect(not env.volumetric_fog_enabled, "fog restored off")
	expect(env.ssil_enabled and is_equal_approx(env.ssil_intensity, 0.8), "SSIL restored")
	expect(is_equal_approx(sun.shadow_blur, 1.5), "sun blur restored")
	expect(not env.has_meta(C._META) and not sun.has_meta(C._META), "saved values cleared")

	# Cinematic -> Low: values the game changed meanwhile (quality, weather) are not overwritten
	C._push(env, C._env_values())
	env.ssil_enabled = false        # set_quality(0)
	env.ssil_intensity = 0.8
	env.tonemap_exposure = 0.9      # e.g. a weather change
	C._pop(env, C._env_values())
	expect(not env.ssil_enabled, "Low keeps SSIL off")
	expect(is_equal_approx(env.tonemap_exposure, 0.9), "newer exposure kept")
	expect(not env.volumetric_fog_enabled, "untouched fog still restored")

	# sun created after the tier was turned on still gets saved and restored
	C._push(env, C._env_values())
	var sun2 := DirectionalLight3D.new()
	sun2.light_angular_distance = 0.0
	C._push(sun2, C._sun_values())
	C._pop(env, C._env_values())
	C._pop(sun2, C._sun_values())
	expect(is_equal_approx(sun2.light_angular_distance, 0.0), "late sun restored")
	C._pop(null, C._sun_values())  # no sun: must not crash
	sun.free()
	sun2.free()

	# repeated apply after a dynamic (weather) change keeps the newer value
	var env3 := Environment.new()
	env3.tonemap_exposure = 1.0
	env3.ssil_intensity = 0.8
	C._push(env3, C._env_values())
	env3.tonemap_exposure = 0.9     # weather while Cinematic is on
	env3.ssil_intensity = 0.8       # set_quality(3) again resets this to its base first
	C._push(env3, C._env_values())  # ...then re-applies the tier
	expect(is_equal_approx(env3.tonemap_exposure, 0.9), "repeat apply keeps weather exposure")
	expect(is_equal_approx(env3.ssil_intensity, 1.0), "repeat apply re-applies reset value")
	C._pop(env3, C._env_values())
	expect(is_equal_approx(env3.tonemap_exposure, 0.9) and is_equal_approx(env3.ssil_intensity, 0.8), "pop after repeat")

	# real city3d.set_quality transitions (tier forced on, since headless has no Forward+)
	var c = load("res://map/city3d.gd").new()
	c.env = Environment.new()
	c.sun = DirectionalLight3D.new()
	c.cam = Camera3D.new()
	c.vp = SubViewport.new()
	var mat := ShaderMaterial.new()
	c.night_mats = [mat]
	c.env.tonemap_exposure = 1.0
	c.sun.shadow_blur = 1.5
	C.force_supported = true
	c.set_quality(2)
	c.set_quality(3)
	expect(c.cam.compositor != null and c.cam.compositor.compositor_effects.size() == 1, "city3d q3 adds the effect")
	expect(is_equal_approx(c.env.tonemap_exposure, 1.08) and c.env.volumetric_fog_enabled, "city3d q3 applies the tier")
	c.set_quality(3)
	expect(c.cam.compositor.compositor_effects.size() == 1, "city3d q3 twice adds no second effect")
	c.set_quality(0)
	expect(not c.env.ssil_enabled and not c.env.volumetric_fog_enabled, "city3d q3 -> q0: SSIL and fog off")
	expect(is_equal_approx(c.env.tonemap_exposure, 1.0) and is_equal_approx(c.sun.shadow_blur, 1.5), "city3d q3 -> q0 restores")
	expect(c.cam.compositor.compositor_effects.is_empty(), "city3d q0 removes the effect")
	C.force_supported = false
	c.set_quality(3)  # unsupported: behaves like High
	expect(c.cam.compositor.compositor_effects.is_empty() and not c.env.volumetric_fog_enabled, "unsupported q3 = High")
	expect(is_equal_approx(float(mat.get_shader_parameter("detail")), 0.0), "unsupported q3 keeps detail off")
	c.sun.free(); c.cam.free(); c.vp.free(); c.free()

	# headless has no RenderingDevice: tier must refuse cleanly
	expect(not C.supported() or RenderingServer.get_current_rendering_method() == "forward_plus", "supported() needs Forward+")
	print("CINEMATIC TEST DONE, failures: ", bad)
	quit(1 if bad else 0)
