extends SceneTree
## Fast graphics lab (about 10 s): boxes on a plane, renders High vs Cinematic for tuning map/gfx_cinematic.gd.
## xvfb-run godot --path game --rendering-method forward_plus -s res://tools/gfx_lab.gd -- <out dir>
const G := preload("res://map/gfx_cinematic.gd")
func _initialize() -> void:
	_run()
func _run() -> void:
	root.size = Vector2i(960, 540)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.65, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; sun.rotation_degrees = Vector3(-40, 30, 0); root.add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#7d9163"); ground.material_override = gm; root.add_child(ground)
	var rng := RandomNumberGenerator.new(); rng.seed = 3
	for i in 120:
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); var h := rng.randf_range(1, 9); bm.size = Vector3(rng.randf_range(1, 2.5), h, rng.randf_range(1, 2.5)); b.mesh = bm
		b.position = Vector3(rng.randf_range(-15, 15), h / 2, rng.randf_range(-15, 15))
		var m := StandardMaterial3D.new(); m.albedo_color = Color.from_hsv(0.58, 0.15, rng.randf_range(0.5, 0.85)); b.material_override = m; root.add_child(b)
	var cam := Camera3D.new(); var cp := Vector3(18, 16, 22); cam.transform = Transform3D(Basis.looking_at(-cp), cp); root.add_child(cam)
	for f in 5: await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/lab_q2.png")
	G.apply(cam, env, sun, true)
	print("LAB effects=", cam.compositor.compositor_effects.size())
	for f in 5: await process_frame
	await RenderingServer.frame_post_draw
	print("LAB ok=", cam.compositor.compositor_effects[0].ok)
	root.get_texture().get_image().save_png(out + "/lab_q3.png")
	quit(0)
