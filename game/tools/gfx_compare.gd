extends SceneTree
## Graphics tier comparison: renders the same camera views at High (2) and Cinematic (3),
## saves side-by-side screenshots and reports frame time and draw calls per tier.
## xvfb-run godot --path game --rendering-method forward_plus -s res://tools/gfx_compare.gd -- <out dir> [frames] [view name filter]
## CI renders in software (lavapipe), so frame times are only relative; draw calls are exact.

# name, lon, lat, dist, yaw, pitch, time of day
const VIEWS := [
	["downtown_day", -79.385, 43.645, 30, -25, 40, 15.0],
	["downtown_close_dusk", -79.385, 43.648, 6, -40, 30, 18.6],
	["street_morning", -79.39, 43.652, 1.6, -10, 24, 7.6],
	["harbour_afternoon", -79.375, 43.638, 7, 160, 32, 16.0],
	["countryside", -79.75, 43.95, 60, -10, 45, 12.0],
]


func _initialize() -> void:
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _place(m, v: Array) -> void:
	var c = m.city3d
	var p: Vector2 = m.map.world.P(v[1], v[2])
	c.follow = -1
	c.t_target = Vector3(p.x, 0, p.y)
	c.target = c.t_target
	c.t_dist = v[3]
	c.dist = v[3]
	c.t_yaw = deg_to_rad(v[4])
	c.yaw = c.t_yaw
	c.pitch = deg_to_rad(v[5])
	c.daynight = true
	c.tod0 = fposmod(v[6] - c.ct * 24.0 / c.DAY_SECONDS, 24.0)
	c.tod = v[6]
	c._apply_daylight()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() else "/tmp"
	var frames: int = int(args[1]) if args.size() > 1 else 6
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
	m._close_modal()
	m.tabs.visible = false
	for n in ["top", "kpis", "toolbar", "tutorial"]:
		var node = m.get(n) if n in m else null
		if node is CanvasItem:
			node.visible = false
	m.sim.st.clock.day = 190
	m.city3d.set_weather("clear", 1)
	m.city3d.ground_snow = 0.0
	var report := {}
	for q in [2, 3]:
		m.city3d.set_quality(q)
		var times: Array = []
		var calls := 0.0
		for v in VIEWS:
			if args.size() > 2 and not String(v[0]).contains(args[2]):
				continue
			_place(m, v)
			await _wait(6)
			for i in frames:
				var t0 := Time.get_ticks_usec()
				await process_frame
				await RenderingServer.frame_post_draw
				times.append((Time.get_ticks_usec() - t0) / 1000.0)
				calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var img = root.get_texture().get_image()
			img.save_png("%s/q%d_%s.png" % [out, q, v[0]])
			print("GFX shot q%d %s" % [q, v[0]])
		times.sort()
		var sum := 0.0
		for t in times:
			sum += t
		report["q%d" % q] = {"avg_ms": snappedf(sum / times.size(), 0.1), "p95_ms": snappedf(times[int(times.size() * 0.95)], 0.1), "draw_calls": int(calls / times.size())}
		print("GFX q%d %s" % [q, JSON.stringify(report["q%d" % q])])
	var f := FileAccess.open(out + "/gfx_compare.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "\t"))
	f.close()
	quit(0)
