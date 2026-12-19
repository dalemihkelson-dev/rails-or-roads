extends SceneTree
## Before/after "look" shots of the 3D city for art reviews: the same camera spots
## every run, the tutorial and advisor cards hidden, the HUD kept so it reads as the game.
## Run with a throwaway profile so saved games don't change the scene:
## XDG_DATA_HOME=$(mktemp -d) xvfb-run godot --path game --rendering-method forward_plus -s res://tools/look.gd -- <out dir> [only]


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


func _out() -> String:
	var a = OS.get_cmdline_user_args()
	return a[0] if a.size() else "/tmp"


func _only() -> String:
	var a = OS.get_cmdline_user_args()
	return a[1] if a.size() > 1 else ""


func _shot(m, name: String) -> void:
	if m.tutorial:
		m.tutorial.visible = false
	await _wait(10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out() + "/" + name + ".png")
	print("look ", name)


func _place(m, lo: float, la: float, d: float, yaw_deg: float, pitch_deg: float, tod: float) -> void:
	var c = m.city3d
	var p: Vector2 = m.map.world.P(lo, la)
	if c.follow_p >= 0:
		c.stop_follow()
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
	root.size = Vector2i(1600, 900)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(30)
	m._close_modal()
	if m.tutorial:
		m.tutorial.visible = false
	m._advance(12)
	await _wait(5)
	m._close_modal()
	if not m.city3d.visible:
		await m._toggle_3d()
	await _wait(20)
	m.tabs.visible = false
	m.sim.st.clock.day = 190
	m.city3d.set_weather("clear", 1)
	m.city3d.ground_snow = 0.0
	var views = [
		["a_region", -79.60, 43.75, 420, -20, 52, 13.0],
		["b_downtown", -79.385, 43.645, 30, -25, 40, 15.0],
		["c_close_golden", -79.385, 43.648, 6, -40, 30, 18.6],
		["d_night", -79.385, 43.648, 22, -30, 38, 22.0],
		["e_street", -79.39, 43.652, 1.2, -10, 22, 12.0],
		["f_suburb", -79.398, 43.706, 4, -30, 40, 10.0],
		["g_waterfront", -79.384, 43.631, 9, 15, 38, 16.0],
		["h_countryside", -79.69, 44.38, 25, 10, 45, 11.0],
		["i_union_close", -79.3806, 43.6453, 2.2, -60, 28, 16.5],
	]
	for v in views:
		if _only() != "" and not String(v[0]).begins_with(_only()):
			continue
		_place(m, v[1], v[2], v[3], v[4], v[5], v[6])
		await _wait(4)
		await _shot(m, v[0])
	quit()
