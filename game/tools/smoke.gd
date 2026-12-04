extends SceneTree
## Headless smoke test: opens the app, plays a few years and pokes every screen.
## godot --headless --path game -s res://tools/smoke.gd


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


func _run() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(20)
	print("smoke: started in ", m.sim.st.year)
	m._close_modal()
	m._advance(3)
	await _wait(5)
	print("smoke: year ", m.sim.st.year)
	m._paper()
	await _wait(3)
	m._close_modal()
	m._settings_dialog()
	await _wait(3)
	m._close_modal()
	m._save_as_dialog()
	await _wait(3)
	m._close_modal()
	m._load_dialog()
	await _wait(3)
	m._close_modal()
	for t in m.tabs.get_tab_count():
		m.tabs.current_tab = t
		await _wait(2)
	m._draw_toggle()
	m._on_map_click(m.map.world.P(-79.40, 43.70), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.30, 43.75), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.20, 43.78), Vector2.ZERO)
	await _wait(3)
	m._draw_finish(true)
	m.sim.pickChallenge("relief")
	m._advance(2)
	await _wait(3)
	await m._toggle_3d()
	await _wait(10)
	m.city3d.follow_next()
	await _wait(10)
	m._toggle_3d()
	await _wait(3)
	m._new_game_dialog()
	m._close_modal()
	m._report()
	await _wait(3)
	print("SMOKE OK ", m.sim.st.year)
	quit()
