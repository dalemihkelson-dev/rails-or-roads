extends SceneTree
## Round 6 scripted playtest: years 1-15 as a plain new player (tutorial skipped after year 1).
## Funds the first affordable proposal each year, closes popups, logs everything shown.
## xvfb-run godot --path game -s res://tools/playtest6.gd -- <out dir> [years] [region]

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run()

var out := "/tmp"

func _shot(name: String) -> void:
	await _wait(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _texts(n: Node, acc: Array) -> void:
	if n is Label or n is RichTextLabel or n is Button:
		var t = n.text.strip_edges()
		if t != "" and n.is_visible_in_tree():
			acc.append(t.replace("\n", " / "))
	for c in n.get_children():
		_texts(c, acc)

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var last_year := int(a[1]) if a.size() > 1 else 15
	if a.size() > 2:
		# e.g. kestrel: start a fresh game in another region (the game picks the region from the autosave)
		Region.use(a[2])
		var s0 = GameSim.new()
		s0.newGame(2026, 2050, {"role": {"kind": "chief", "stakes": true}})
		s0.save_to("user://autosave.json")
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(40)
	m._close_modal()
	m.dialogs._seen_welcome()
	if m.tutorial.idx >= 0:
		m.tutorial.idx = -1
		m.tutorial.visible = false
	await _wait(5)
	for y in range(1, last_year + 1):
		var st = m.sim.st
		# fund the first affordable proposal (a new player clicking "Fund")
		var funded = ""
		for pid in st.proj:
			if st.proj[pid].status == "proposed" and m.sim.fund_sources(pid).size():
				m._fund(pid, m.sim.fund_sources(pid)[0][0])
				funded = m.sim.PI[pid].name
				break
		var t0 = Time.get_ticks_msec()
		m._advance(1)
		var dt = Time.get_ticks_msec() - t0
		await _wait(4)
		st = m.sim.st
		print("=== year %d -> %d (%d ms) funded=[%s] appr=%.1f debt=%.2f over=%s" % [y, st.year, dt, funded, st.approval, st.debt, st.over])
		var props = 0
		var building = 0
		for pid in st.proj:
			if st.proj[pid].status == "proposed": props += 1
			if st.proj[pid].status == "building": building += 1
		print("  projects proposed=%d building=%d fundable=%d" % [props, building, st.proj.keys().filter(func(p): return st.proj[p].status == "proposed" and m.sim.fund_sources(p).size()).size()])
		var guard = 0
		while m._modal_open() and guard < 5:
			var acc = []
			_texts(m.modal_layer, acc)
			print("  MODAL: ", " | ".join(acc).substr(0, 900))
			if y in [3, 5, 8, 12, 15] or guard > 0:
				await _shot("y%02d_modal%d" % [y, guard])
			m._close_modal()
			await _wait(3)
			guard += 1
		var ts = []
		_texts(m.toast_box, ts)
		for t in ts: print("  TOAST: ", t)
		var k = []
		_texts(m.kpi_box, k)
		print("  KPI: ", " | ".join(k))
		if m.why_lbl and m.why_lbl.visible: print("  WHY: ", m.why_lbl.text)
		if m.banner.visible: print("  BANNER: ", m.banner.text)
		if y in [3, 5, 8, 12, 15]:
			m.tabs.current_tab = 0
			await _shot("y%02d_main" % y)
			m.tabs.current_tab = m.panes.keys().find("proj")
			await _wait(4)
			var sc = m.panes["proj"].get_parent()
			while sc and not (sc is ScrollContainer):
				sc = sc.get_parent()
			if sc:
				# scroll to "New projects in progress"
				for c in m.panes["proj"].get_children():
					if c is Label and c.text == "New projects in progress":
						sc.scroll_vertical = int(c.position.y) - 10
			await _shot("y%02d_projects" % y)
			m.tabs.current_tab = 0
		if st.over:
			print("GAME OVER at ", st.year)
			break
	# save compatibility: save, reload into a fresh sim, compare
	m.sim.save_to("user://pt6.json")
	var before = JSON.stringify(m.sim.save_data())
	m.sim.load_from("user://pt6.json")
	var after = JSON.stringify(m.sim.save_data())
	print("SAVE ROUNDTRIP equal=", before == after, " len=", before.length())
	# advance once more after reload to prove it still runs
	m._advance(1)
	print("after reload year ", m.sim.st.year)
	quit()
