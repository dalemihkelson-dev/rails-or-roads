extends SceneTree
## Renders screenshots of the 3D city from a few camera spots (needs a display).
## xvfb-run godot --path game -s res://tools/shots.gd -- <out dir>


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


func _shot(m, name: String) -> void:
	await _wait(8)
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "/tmp"
	img.save_png(out + "/" + name + ".png")
	print("shot ", name)


func _place(m, lo: float, la: float, d: float, yaw_deg: float, pitch_deg: float, tod: float) -> void:
	var c = m.city3d
	var p: Vector2 = m.map.world.P(lo, la)
	c.follow = -1
	c.t_target = Vector3(p.x, 0, p.y)
	c.target = c.t_target
	c.t_dist = d
	c.dist = d
	c.t_yaw = deg_to_rad(yaw_deg)
	c.yaw = c.t_yaw
	c.pitch = deg_to_rad(pitch_deg)
	# hold the clock at this time of day (with the day/night cycle on, so night looks like night)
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
	m._advance(12)
	await _wait(5)
	m._close_modal()
	if not m.city3d.visible:
		await m._toggle_3d()
	await _wait(20)
	m.tabs.visible = false
	var c = m.city3d
	m.sim.st.clock.day = 190
	c.set_weather("clear", 1)
	c.ground_snow = 0.0
	_place(m, -79.60, 43.75, 420, -20, 52, 13.0)
	await _wait(3)
	await _shot(m, "1_region_day")
	_place(m, -79.385, 43.645, 30, -25, 40, 15.0)
	await _shot(m, "2_downtown_day")
	_place(m, -79.385, 43.648, 6, -40, 30, 17.5)
	await _shot(m, "3_downtown_close_dusk")
	_place(m, -79.385, 43.648, 22, -30, 38, 22.0)
	await _shot(m, "4_downtown_night")
	_place(m, -79.39, 43.652, 1.2, -10, 22, 12.0)
	await _wait(30)
	await _shot(m, "5_street_level")
	_place(m, -79.69, 44.38, 25, 10, 45, 11.0)
	await _shot(m, "6_barrie")
	c.set_weather("snow", 30)
	_place(m, -79.385, 43.648, 10, -25, 35, 10.0)
	await _wait(40)
	await _shot(m, "7_snow")
	c.set_weather("clear", 1)
	# seasons: a residential street in October, then in January
	m.sim.st.clock.day = 290
	c.ground_snow = 0.0
	_place(m, -79.352, 43.662, 5, 20, 38, 14.0)
	await _wait(20)
	await _shot(m, "7b_autumn")
	m.sim.st.clock.day = 20
	_place(m, -79.352, 43.662, 5, 20, 38, 14.0)
	await _wait(20)
	c.ground_snow = 0.7
	await _wait(5)
	await _shot(m, "7c_winter")
	m.sim.st.clock.day = 190
	c.ground_snow = 0.0
	# a summer morning rush hour, with everybody out and about
	m.sim.st.clock.day = 190
	_place(m, -79.398, 43.706, 5, -30, 40, 7.0)
	c.citizens.day_n = -1
	for k in 120:
		c.ct += 0.5
		c.tod = 7.0 + (k + 1) * 0.5 * 24.0 / c.DAY_SECONDS
		c.citizens.update(0.5, c.target, c.dist)
	c.tod0 = c.tod - c.ct * 24.0 / c.DAY_SECONDS
	c.daynight = true
	c.clock_mul = 1.0
	await _shot(m, "10_rush_hour")
	c.t_dist = 1.4
	c.dist = 1.4
	c.pitch = deg_to_rad(28)
	await _shot(m, "10b_traffic_close")
	c.tod = 21.5
	c._apply_daylight()
	await _shot(m, "10c_traffic_night")
	c.tod = 8.0
	c._apply_daylight()
	c.daynight = true
	c.tod0 = c.tod - c.ct * 24.0 / c.DAY_SECONDS
	c.follow_random_citizen()
	c.t_dist = 2.5
	c.dist = 2.5
	await _wait(30)
	await _shot(m, "11_follow_person")
	c.stop_follow()
	_place(m, -79.384, 43.631, 9, 15, 38, 12.0)
	for k in 160:
		c.ct += 0.5
		c.citizens.update(0.5, c.target, c.dist)
	await _wait(10)
	await _shot(m, "14_toronto_island")
	var st = {}
	for p in c.citizens.people:
		if p.state == "move":
			for L in p.legs:
				if L.type in ["ferry", "tunnel"]:
					st[L.type] = st.get(L.type, 0) + 1
	print("shot island riders ", st)
	# this year's policies on the street: downtown charge, highway tolls, bus lanes
	m.sim.st.pol.cordon = 12.0
	m.sim.st.pol.toll = 0.08
	m.sim.st.z[0].brt = 1.0
	m.sim.st.prov.bans.erase("toll")
	m.sim.st.prov.bans.erase("cordon")
	c.policy_update()
	print("shot policy ", c.pol_seen)
	_place(m, -79.411, 43.652, 6, 60, 40, 15.0)
	for k in 40:
		c.ct += 0.5
		c.citizens.update(0.5, c.target, c.dist)
	await _wait(10)
	await _shot(m, "15_downtown_charge")
	c.ct += 1.0
	c._update_rider_labels()
	_place(m, -79.40, 43.66, 30, 0, 50, 15.0)
	c._update_rider_labels()
	await _wait(5)
	await _shot(m, "16_rider_counts")
	c.fest_day = -1
	c.festival_update(244)
	_place(m, -79.795, 43.322, 4, 30, 38, 19.5)
	c.daynight = true
	c.tod0 = 20.5
	c.ct = 0.0
	c.tod = 20.5
	await _wait(10)
	await _shot(m, "17_ribfest_night")
	_place(m, -78.3005, 44.308, 5, 20, 35, 11.0)
	await _shot(m, "12_peterborough_lift_lock")
	_place(m, -78.4, 44.45, 120, 0, 55, 11.0)
	await _shot(m, "13_kawarthas")
	m.tabs.visible = true
	_place(m, -79.385, 43.66, 40, -20, 50, 14.0)
	await _shot(m, "8_ui")
	m._advisors_dialog()
	await _shot(m, "9_advisors")
	quit()
