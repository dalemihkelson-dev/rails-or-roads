extends SceneTree
## Simulates a brand-new player (no prefs) and screenshots the first-time flow.
## HOME=$(mktemp -d) XDG_DATA_HOME=$HOME xvfb-run -a -s "-screen 0 1920x1080x24" godot --path game -s res://tools/newplayer.gd -- <out dir> <width> <height>


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


var out := "/tmp"
var tag := ""


func _shot(name: String) -> void:
	await _wait(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, name])
	print("shot ", name)


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var w := int(a[1])
	var h := int(a[2])
	tag = "%d" % w
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(40)
	await _shot("00_welcome")
	print("tutorial idx after launch: ", m.tutorial.idx, " modal ", m._modal_open())
	m._close_modal()
	m.dialogs._seen_welcome()
	await _wait(10)
	await _shot("01_after_welcome_dismiss")
	print("tutorial idx after dismiss: ", m.tutorial.idx)
	if m.tutorial.idx < 0:
		m.tutorial.maybe_start()
		await _wait(5)
	var t = m.tutorial
	for i in t.STEPS.size():
		await _wait(10)
		await _shot("1%d_step%d" % [i, i + 1])
		match t.idx:
			2: m.tabs.current_tab = 1
			3:
				for pid in m.sim.st.proj:
					if m.sim.st.proj[pid].status == "proposed" and m.sim.fund_sources(pid).size():
						m.sim.startProject(pid, m.sim.fund_sources(pid)[0][0])
						break
			4: t._manual_next()
			5: m._advance(1)
			_: if t.btn_next.visible: t._manual_next()
		await _wait(5)
		if m._modal_open():
			await _shot("1%d_modal_step%d" % [i, i + 1])
			m._close_modal()
	await _wait(10)
	await _shot("20_after_year1")
	m._paper()
	await _wait(10)
	await _shot("21_report")
	m._close_modal()
	for y in range(2, 11):
		m._advance(1)
		await _wait(5)
		if m._modal_open():
			if y in [2, 5, 10]:
				await _shot("3%d_year%d_modal" % [y, y])
			m._close_modal()
		if y in [2, 5, 10]:
			await _shot("4%d_year%d_main" % [y, y])
	quit()
