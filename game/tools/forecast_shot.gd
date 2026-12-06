extends SceneTree
## Screenshot of the forecast-check card (needs a display).
## xvfb-run godot --path game -s res://tools/forecast_shot.gd -- <out.png>


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(25)
	m._close_modal()
	if m.tutorial:
		m.tutorial.finish()
	m._close_modal()
	m.sim.newGame(2026, 2120, {})
	m.render()
	m._draw_toggle()
	m.draft_line.type = "brt"
	m._on_map_click(m.map.world.P(-79.40, 43.70), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.30, 43.75), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.20, 43.78), Vector2.ZERO)
	m._draw_finish(true)
	var lid := ""
	for g in m.sim.st.gen:
		if g.p.get("custom"):
			lid = g.p.id
	m.sim.openProject(m.sim.PI[lid], m.sim.st.year)
	m.sim.step()
	m._after_year()
	m.tabs.current_tab = 1
	m.render()
	await _wait(8)
	var sc = m.tabs.get_child(1)
	if sc is ScrollContainer:
		await _wait(2)
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	await _wait(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "/tmp/forecast-card.png"
	img.save_png(out)
	print("forecast shot ", out, " card ", m.forecast_card != null)
	quit()
