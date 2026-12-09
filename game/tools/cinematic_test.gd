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

	# headless has no RenderingDevice: tier must refuse cleanly
	expect(not C.supported() or RenderingServer.get_current_rendering_method() == "forward_plus", "supported() needs Forward+")
	print("CINEMATIC TEST DONE, failures: ", bad)
	quit(1 if bad else 0)
