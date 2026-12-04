extends SceneTree
## Renders the itch.io page kit: a cover picture and frames for a short gameplay GIF.
## xvfb-run godot --path game -s res://tools/kit.gd -- <out dir>

var out = "/tmp"


func _initialize() -> void:
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")


func _place(m, lo: float, la: float, d: float, yaw_deg: float, pitch_deg: float, tod: float) -> void:
	var c = m.city3d
	var p: Vector2 = m.map.world.P(lo, la)
	c.follow = -1
	c.follow_p = -1
	c.t_target = Vector3(p.x, 0, p.y)
	c.target = c.t_target
	c.t_dist = d
	c.dist = d
	c.t_yaw = deg_to_rad(yaw_deg)
	c.yaw = c.t_yaw
	c.pitch = deg_to_rad(pitch_deg)
	c.daynight = true
	c.tod0 = fposmod(tod - c.ct * 24.0 / c.DAY_SECONDS, 24.0)
	c.tod = tod
	c._apply_daylight()


func _run() -> void:
	if OS.get_cmdline_user_args().size():
		out = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 720)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(30)
	m._close_modal()
	m._advance(6)
	await _wait(5)
	m._close_modal()
	if not m.city3d.visible:
		await m._toggle_3d()
	await _wait(20)
	m.sim.st.clock.day = 200
	var c = m.city3d
	c.set_weather("clear", 1)
	c.ground_snow = 0.0
	await m._photo_mode(true)
	if m.photo_hint and is_instance_valid(m.photo_hint):
		m.photo_hint.visible = false
	# let any opening-day ride-along start now, so it doesn't grab the camera later
	await _wait(60)
	c.stop_follow()
	# cover: downtown at golden hour
	_place(m, -79.383, 43.645, 9, -35, 30, 18.6)
	await _wait(30)
	c.stop_follow()
	_place(m, -79.383, 43.645, 9, -35, 30, 18.6)
	await _wait(10)
	await _grab("cover")
	# gif: sweep along the waterfront at dusk while trains and people move
	_place(m, -79.385, 43.646, 7, -60, 32, 18.9)
	await _wait(20)
	for k in 36:
		c.t_yaw += deg_to_rad(1.6)
		c.yaw = c.t_yaw
		c.ct += 2.0
		c.citizens.update(0.5, c.target, c.dist)
		await _wait(2)
		await _grab("gif_%02d" % k)
	print("KIT OK")
	quit()
