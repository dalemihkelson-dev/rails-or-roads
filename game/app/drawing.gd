extends RefCounted
## The line-drawing tool: draft line, map clicks and the draw panel.
## Pure code move out of main.gd; `app` is the main node (state lives there).


var app


func _init(main) -> void:
	app = main

# ================================================================ v6: draw your own line
func _draw_toggle() -> void:
	if app.draft_line != null:
		_draw_cancel()
		return
	var n = 0
	for g in app.sim.st.gen:
		if g.p.get("custom"):
			n += 1
	app.draft_line = {"type": "subway", "pts": [], "names": [], "name": "", "color": app.sim.LCOLS[n % app.sim.LCOLS.size()], "fc": null}
	app.draw_btn.set_pressed_no_signal(true)
	app.set_speed(0)
	app.map.world.draft = app.draft_line
	_draw_panel()
	app._refresh_maps()


func _draw_cancel() -> void:
	app.draft_line = null
	app.map.world.draft = null
	if app.draw_panel:
		app.draw_panel.queue_free()
		app.draw_panel = null
	app.draw_btn.set_pressed_no_signal(false)
	app._refresh_maps()


func _on_map_click(w: Vector2, _sp: Vector2) -> void:
	if app.draft_line == null or app.sim.st.over:
		return
	var s: Dictionary = app.city3d.snap(w) if app.city3d.visible else app.map.world.snap(w)
	app.draft_line.pts.append(s.ll)
	app.draft_line.names.append(s.n)
	_draw_update()


func _draw_undo() -> void:
	if app.draft_line.pts.size():
		app.draft_line.pts.pop_back()
		app.draft_line.names.pop_back()
	_draw_update()


func _draw_update() -> void:
	# Presentation only. The sim is not asked to change; nearest() and forecastLine are read-only.
	app.draft_line.area = station_areas(app.draft_line.pts)
	app.draft_line.fc = app.sim.forecastLine(app.draft_line.type, app.draft_line.pts) if app.draft_line.pts.size() >= 2 else null
	_draw_panel()
	app._refresh_maps()


## Zones for a draft, using the same rule as the sim.
## forecastLine and registerGen send each station through nearest(), then keep
## unique zones. A later station in a zone an earlier station already covers
## adds construction cost and no riders.
func station_areas(pts: Array) -> Dictionary:
	var zones: Array = []
	var first_at: Dictionary = {}
	var overlaps: Array = []
	for i in pts.size():
		var z: int = app.sim.nearest(pts[i])
		zones.append(z)
		if first_at.has(z):
			overlaps.append({"i": i, "first": int(first_at[z]), "zone": z})
		else:
			first_at[z] = i
	return {"zones": zones, "areas": first_at.size(), "overlaps": overlaps}


## "X" or "X · Y stations add cost only" for the draw-panel row.
func area_summary(info: Dictionary) -> String:
	var areas: int = int(info.areas)
	var extra: int = (info.overlaps as Array).size()
	if extra <= 0:
		return str(areas)
	if extra == 1:
		return "%d · 1 station adds cost only" % areas
	return "%d · %d stations add cost only" % [areas, extra]


func overlap_line(o: Dictionary) -> String:
	return "Station %d: same area as station %d: adds cost, no new riders." % [int(o.i) + 1, int(o.first) + 1]


func _auto_name() -> String:
	if app.draft_line.pts.size() < 2:
		return ""
	var a: String = app.sim.ZD[app.sim.nearest(app.draft_line.pts[0])].name.split(" ")[0].split(",")[0].split("&")[0]
	var b: String = app.sim.ZD[app.sim.nearest(app.draft_line.pts[-1])].name.split(" ")[0].split(",")[0].split("&")[0]
	var n = 7
	for g in app.sim.st.gen:
		if g.p.get("custom"):
			n += 1
	return "Line %d %s" % [n, a] if a == b else "Line %d %s–%s" % [n, a, b]


func _draw_panel() -> void:
	if app.draw_panel:
		app.draw_panel.queue_free()
	app.draw_panel = PanelContainer.new()
	app.draw_panel.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .95)))
	app.draw_panel.custom_minimum_size.x = 360
	# Parent first, then place from the top-left. A top-right anchor set before
	# the panel is in the tree is measured from a zero-size parent, so the map
	# (which clips its children) hid the whole panel past its right edge.
	app.mapwrap.add_child(app.draw_panel)
	app.draw_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	app.draw_panel.position = Vector2(maxf(8.0, app.mapwrap.size.x - 372.0), 60)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	app.draw_panel.add_child(outer)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.custom_minimum_size.x = 336
	scroll.add_child(v)
	var hd = HBoxContainer.new()
	var t = UI.heading("✏️ Draw a line", 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(t)
	hd.add_child(UI.button("✕", _draw_cancel))
	v.add_child(hd)
	var types = HFlowContainer.new()
	for k in app.sim.LKIND:
		var b = UI.button(app.sim.LKIND[k].n, func(): app.draft_line.type = k; _draw_update())
		b.toggle_mode = true
		b.set_pressed_no_signal(app.draft_line.type == k)
		types.add_child(b)
	v.add_child(types)
	if app.draft_line.pts.size() < 2:
		v.add_child(UI.note("Click the map to place stations, in order. Clicking near an existing station makes it a transfer point. Zoom in for precision. Esc cancels, Ctrl+Z undoes."))
	else:
		var c = app.sim.customCost(app.draft_line.type, app.draft_line.pts)
		var f = app.draft_line.fc
		var g = GridContainer.new()
		g.columns = 2
		var riders: int = f.perDay if f else 0
		var rows = [["Length", "%s km" % JS.fixed_str(c.L, 1)], ["Stations", str(app.draft_line.pts.size())], ["Cost", app.sim.B(c.cost)], ["Build time", "%d+ years" % c.yrs], ["Riders", "%sk a day" % JS.fixed_str(riders / 1000.0, 0 if riders >= 10000 else 1)]]
		var cpk: float = c.cost * 1e9 / maxf(1, riders * 300 * 30)
		var grade = ["A", "Great value", UI.GOOD] if cpk < 4 else ["B", "Solid", UI.GOOD] if cpk < 9 else ["C", "Pricey", UI.WARN] if cpk < 18 else ["D", "Very expensive per rider", UI.BAD]
		for r in rows:
			var a = UI.label(r[0], 13, UI.MUT)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(a)
			g.add_child(UI.label(r[1], 14))
		var ga = UI.label("Value", 13, UI.MUT)
		g.add_child(ga)
		g.add_child(UI.label("%s · %s" % [grade[0], grade[1]], 14, grade[2]))
		v.add_child(g)
		var info: Dictionary = app.draft_line.get("area", {})
		if info.is_empty():
			info = station_areas(app.draft_line.pts)
		var extra: int = (info.overlaps as Array).size()
		var txt = ""
		if f and f.newTrips:
			txt += "About %sk of those are new transit trips. " % JS.fixed_str(f.newTrips / 1000.0, 1 if f.newTrips < 10000 else 0)
		if f:
			var zs = []
			for i in f.zones:
				zs.append(app.sim.zn(i))
			txt += "Serves %s. " % ", ".join(zs)
		var tr = []
		for n in app.draft_line.names:
			if n != "" and not tr.has(n):
				tr.append(n)
		if tr.size():
			txt += "Transfers at %s." % ", ".join(tr.slice(0, 4))
		# Kept out of the scroller: a short map must still show the warning.
		var sum_lbl := UI.label("Areas served: %s" % area_summary(info), 14, UI.WARN if extra else UI.INK, true)
		sum_lbl.custom_minimum_size.x = 336
		sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(sum_lbl)
		var served := UI.note(txt)
		served.custom_minimum_size.x = 336
		served.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(served)
		if extra:
			for o in info.overlaps:
				var wl := UI.label(overlap_line(o), 13, UI.WARN, true)
				wl.custom_minimum_size.x = 336
				wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				# Outside the scroller, so a short window cannot clip the warning.
				outer.add_child(wl)
		var name_box = LineEdit.new()
		name_box.placeholder_text = _auto_name()
		name_box.text = app.draft_line.name
		name_box.max_length = 40
		name_box.text_changed.connect(func(tx): app.draft_line.name = tx)
		outer.add_child(name_box)
	var cols = HBoxContainer.new()
	for cl in app.sim.LCOLS:
		var sw = Button.new()
		sw.custom_minimum_size = Vector2(26, 26)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(cl)
		sb.set_corner_radius_all(13)
		if app.draft_line.color == cl:
			sb.border_color = UI.INK
			sb.set_border_width_all(3)
		for st_name in ["normal", "hover", "pressed"]:
			sw.add_theme_stylebox_override(st_name, sb)
		sw.pressed.connect(func(): app.draft_line.color = cl; _draw_panel(); app._refresh_maps())
		cols.add_child(sw)
	outer.add_child(cols)
	var btns = HBoxContainer.new()
	var u = UI.button("Undo", _draw_undo)
	u.disabled = app.draft_line.pts.is_empty()
	btns.add_child(u)
	var pr = UI.button("Save as proposal", func(): _draw_finish(false))
	pr.disabled = app.draft_line.pts.size() < 2
	btns.add_child(pr)
	var bd = UI.button("Start building", func(): _draw_finish(true))
	bd.disabled = app.draft_line.pts.size() < 2
	btns.add_child(bd)
	outer.add_child(btns)
	# Leave room for the warning under the stats. The stats scroll if the map is short.
	var body_h: float = v.get_combined_minimum_size().y
	scroll.custom_minimum_size = Vector2(348, maxf(64.0, body_h))
	app.draw_panel.reset_size()


func _draw_finish(build: bool) -> void:
	var name: String = (app.draft_line.name if app.draft_line.name != "" else _auto_name()).strip_edges()
	app._undo_push(name)
	var id = app.sim.addCustomLine(app.draft_line.type, app.draft_line.pts, name, app.draft_line.color, build)
	app.sim.v6Ensure()
	if app.draft_line.fc:
		app.sim.st.v6.fc[id] = app.draft_line.fc.perDay
	var ok: bool = build and app.sim.st.proj[id].status != "proposed"
	_draw_cancel()
	app._toast("%s — %s" % [name, "Construction starts." if ok else "Saved to Projects as a proposal."])
	app._save()
	app.render()
