extends RefCounted
const UI := preload("res://ui/ui.gd")
## Autosave, rollback copies and named save slots (save/load dialogs).
## Pure code move out of main.gd; `app` is the main node (state lives there).


var app


func _init(main) -> void:
	app = main

func _save() -> void:
	app.sim.save_to(app.SAVE_PATH)


## Keeps a copy of each year so you can go back in time.
func _rollback_save() -> void:
	DirAccess.make_dir_recursive_absolute(app.ROLLBACK_DIR)
	var y: int = app.sim.st.year
	var files = _rollback_files()
	for f in files:
		if f.y >= y:
			DirAccess.remove_absolute(f.path)
	app.sim.save_to("%s/y%d.json" % [app.ROLLBACK_DIR, y])
	files = _rollback_files()
	while files.size() > app.KEEP_ROLLBACK:
		DirAccess.remove_absolute(files[0].path)
		files.remove_at(0)


func _rollback_files() -> Array:
	var out = []
	var d = DirAccess.open(app.ROLLBACK_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with("y") and f.ends_with(".json"):
			out.append({"y": int(f.substr(1, f.length() - 6)), "path": app.ROLLBACK_DIR + "/" + f})
	out.sort_custom(func(a, b): return a.y < b.y)
	return out


func _clear_rollback() -> void:
	for f in _rollback_files():
		DirAccess.remove_absolute(f.path)


# ================================================================ save slots
func _slot_files() -> Array:
	var out = []
	var d = DirAccess.open(app.SAVES_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			var path: String = app.SAVES_DIR + "/" + f
			out.append({"name": f.trim_suffix(".json"), "path": path, "t": FileAccess.get_modified_time(path)})
	out.sort_custom(func(a, b): return a.t > b.t)
	return out


func _save_as_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Save game as", 22))
	var box = LineEdit.new()
	box.text = "%s %d" % [app.sim.scn(app.sim.st.scn).label if app.sim.st.get("scn") and app.sim.SCN.has(app.sim.st.scn) else "Game", app.sim.st.year]
	box.max_length = 48
	v.add_child(box)
	var have = _slot_files()
	if have.size():
		v.add_child(UI.note("Existing saves: " + ", ".join(have.map(func(f): return f.name).slice(0, 8))))
	var h = HBoxContainer.new()
	var go = func():
		var n = box.text.strip_edges().replace("/", "-").replace("\\", "-").replace(":", "-")
		if n == "":
			return
		DirAccess.make_dir_recursive_absolute(app.SAVES_DIR)
		app.sim.save_to("%s/%s.json" % [app.SAVES_DIR, n])
		app._close_modal()
		app._toast("Saved as “%s”." % n)
		app.audio.play("click")
	box.text_submitted.connect(func(_t): go.call())
	h.add_child(UI.button("Save", go))
	h.add_child(UI.button("Cancel", app._close_modal))
	v.add_child(h)
	app._modal(v, 480)
	box.grab_focus()
	box.select_all()


func _peek(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get("st")) != TYPE_DICTIONARY:
		return {}
	var st: Dictionary = d.st
	if st.has("hist") and typeof(st.hist) != TYPE_ARRAY:
		return {}
	var hist: Array = st.get("hist", [])
	var h: Dictionary = {}
	if not hist.is_empty() and typeof(hist[-1]) == TYPE_DICTIONARY:
		h = hist[-1]
	return {"year": int(st.get("year", 0)), "seed": int(st.get("seed", 0)), "share": h.get("share", 0.0), "appr": h.get("appr", 0.0)}


func _load_path(path: String) -> void:
	var rid := GameSim.region_of(path)
	if rid != Region.id:
		# a save from another region: its tables only load with a new sim, so check it reads,
		# make it the autosave and reload the scene (main picks the region from the autosave).
		# The rollback checkpoints belong to the other region's game, so they go (Codex, PR 29).
		var old := Region.id
		Region.use(rid)
		var s2 = GameSim.new()
		if not s2.load_from(path):
			Region.use(old)
			app._toast("That save could not be read.")
			return
		s2.save_to(app.SAVE_PATH)
		_clear_rollback()
		app.get_tree().reload_current_scene()
		return
	if not app.sim.load_from(path):
		app._toast("That save could not be read.")
		return
	app._queued_event = false
	app._close_modal()
	app.set_speed(0)
	app.sel_zone = -1
	app.map.world.sel_zone = -1
	_save()
	app.render()
	app._toast("Loaded %d." % app.sim.st.year)


func _load_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(UI.heading("Load a game", 22))
	var sc = ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	v.add_child(sc)
	var slots = _slot_files()
	list.add_child(UI.label("Your saves", 15, UI.MUT))
	if slots.is_empty():
		list.add_child(UI.note("None yet. Use Game ▸ Save as… to keep a game you can come back to."))
	for f in slots:
		var info = _peek(f.path)
		var row = HBoxContainer.new()
		var l = UI.label("%s · %d · %d%% transit" % [f.name, info.get("year", 0), roundi(info.get("share", 0.0) * 100)], 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.button("Load", func(): _load_path(f.path)))
		row.add_child(UI.button("Delete", func():
			DirAccess.remove_absolute(f.path)
			_load_dialog()))
		list.add_child(row)
	list.add_child(UI.hsep())
	list.add_child(UI.label("Go back in time (this game)", 15, UI.MUT))
	var rb = _rollback_files()
	if rb.is_empty():
		list.add_child(UI.note("A copy of each year is kept as you play."))
	rb.reverse()
	for f in rb:
		if f.y >= int(app.sim.st.year):
			continue
		var info = _peek(f.path)
		var row = HBoxContainer.new()
		var l = UI.label("Start of %d · %d%% transit · approval %d%%" % [f.y, roundi(info.get("share", 0.0) * 100), roundi(info.get("appr", 0.0))], 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.button("Go back", func(): _load_path(f.path)))
		list.add_child(row)
	v.add_child(UI.button("Close", app._close_modal))
	app._modal(v, 600)
