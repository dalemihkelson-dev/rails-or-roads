extends RefCounted
const UI := preload("res://ui/ui.gd")
## Preferences file and the settings dialog.
## Pure code move out of main.gd; `app` is the main node (state lives there).

const Audio := preload("res://ui/audio.gd")

var app


func _init(main) -> void:
	app = main

# ================================================================ v6: prefs
func _prefs() -> Dictionary:
	if not FileAccess.file_exists(app.PREFS_PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(app.PREFS_PATH))
	return d if d is Dictionary else {}


func _pref_set(k: String, v) -> void:
	var d = _prefs()
	d[k] = v
	var f = FileAccess.open(app.PREFS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


# ================================================================ settings
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]


const DEFAULTS := {"fullscreen": false, "window": 1, "ui_scale": 1.0, "master": .8, "music": .5, "effects": .8, "rollback": true, "quality": 2, "daynight": true, "start_3d": true, "cvd": false}


func _settings() -> Dictionary:
	var s: Dictionary = DEFAULTS.duplicate()
	if OS.has_feature("web"):
		# browsers get one thread and a simpler renderer: start light
		s.quality = 0
		s.fullscreen = false

	# Preferences are user-editable files. Ignore malformed values and unknown
	# keys so a partial/corrupt settings file cannot break the desktop startup.
	var saved = _prefs().get("settings", {})
	if saved is Dictionary:
		for key in DEFAULTS:
			if not saved.has(key):
				continue
			var value = saved[key]
			match typeof(DEFAULTS[key]):
				TYPE_BOOL:
					if typeof(value) == TYPE_BOOL:
						s[key] = value
				TYPE_INT:
					# JSON numbers load as floats in Godot, so accept whole floats too
					if typeof(value) == TYPE_INT or (typeof(value) == TYPE_FLOAT and is_equal_approx(value, roundf(value))):
						s[key] = int(value)
				TYPE_FLOAT:
					if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
						s[key] = float(value)

	# Keep persisted display/audio values inside the ranges exposed by Settings.
	s.window = clampi(int(s.window), 0, WINDOW_SIZES.size() - 1)
	s.quality = clampi(int(s.quality), 0, 2)
	s.ui_scale = clampf(float(s.ui_scale), .75, 1.6)
	for key in ["master", "music", "effects"]:
		s[key] = clampf(float(s[key]), 0.0, 1.0)
	return s


func _set_setting(k: String, v) -> void:
	var s = _settings()
	s[k] = v
	_pref_set("settings", s)
	_apply_settings()


func _apply_settings() -> void:
	var s = _settings()
	Audio.set_volume("Master", s.master)
	Audio.set_volume("Music", s.music)
	Audio.set_volume("Effects", s.effects)
	UI.apply_palette(bool(s.cvd))
	app.get_tree().root.content_scale_factor = float(s.ui_scale)
	if OS.has_feature("web") and not _prefs().get("settings", {}).has("ui_scale"):
		# in a browser tab, shrink the interface to fit until the player picks a size
		var w = float(DisplayServer.window_get_size().x)
		if w > 100:
			app.get_tree().root.content_scale_factor = clampf(w / 1650.0, 0.66, 1.0)
	if OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return
	if s.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_size_window(int(s.window))


func _size_window(i: int) -> void:
	var sz: Vector2i = WINDOW_SIZES[clampi(i, 0, WINDOW_SIZES.size() - 1)]
	var scr = DisplayServer.screen_get_usable_rect()
	sz = Vector2i(mini(sz.x, scr.size.x), mini(sz.y, scr.size.y))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)


func _settings_dialog() -> void:
	var s = _settings()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Settings", 24))
	v.add_child(UI.label("Display", 16, UI.MUT))
	var fs = CheckBox.new()
	fs.text = "Full screen (F11)"
	fs.button_pressed = s.fullscreen
	fs.toggled.connect(func(on): _set_setting("fullscreen", on))
	v.add_child(fs)
	var wr = HBoxContainer.new()
	wr.add_child(UI.label("Window size", 14))
	var ws = OptionButton.new()
	for sz in WINDOW_SIZES:
		ws.add_item("%d × %d" % [sz.x, sz.y])
	ws.select(int(s.window))
	ws.item_selected.connect(func(i):
		_set_setting("fullscreen", false)
		_set_setting("window", i)
		fs.set_pressed_no_signal(false)
		_size_window(i))
	wr.add_child(ws)
	v.add_child(wr)
	var qr = HBoxContainer.new()
	qr.add_child(UI.label("Graphics", 14))
	var qo = OptionButton.new()
	for q in ["Low (fast)", "Medium", "High (best looking)"]:
		qo.add_item(q)
	qo.select(int(s.quality))
	qo.item_selected.connect(func(i):
		_set_setting("quality", i)
		app.city3d.set_quality(i))
	qr.add_child(qo)
	v.add_child(qr)
	var dn = CheckBox.new()
	dn.text = "Day and night cycle in the 3D city"
	dn.button_pressed = s.daynight
	dn.toggled.connect(func(on):
		_set_setting("daynight", on)
		app.city3d.daynight = on)
	v.add_child(dn)
	var s3 = CheckBox.new()
	s3.text = "Start in the 3D city"
	s3.button_pressed = s.start_3d
	s3.toggled.connect(func(on): _set_setting("start_3d", on))
	v.add_child(s3)
	v.add_child(UI.hsep())
	v.add_child(UI.label("Accessibility", 16, UI.MUT))
	var cvd = CheckBox.new()
	cvd.text = "Colour-blind safe map and status colours"
	cvd.tooltip_text = "Uses a blue–yellow–vermillion scale instead of green–amber–red, so map colours and good/bad labels stay distinct."
	cvd.button_pressed = bool(s.cvd)
	cvd.toggled.connect(func(on):
		_set_setting("cvd", on)
		app.render())
	v.add_child(cvd)
	_setting_slider(v, "Text and panel size", "ui_scale", .75, 1.6, .05, func(x): return "%d%%" % roundi(x * 100))
	v.add_child(UI.hsep())
	v.add_child(UI.label("Sound", 16, UI.MUT))
	_setting_slider(v, "Overall volume", "master", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	_setting_slider(v, "Music", "music", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	_setting_slider(v, "Sound effects", "effects", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	v.add_child(UI.hsep())
	v.add_child(UI.label("Saving", 16, UI.MUT))
	var rb = CheckBox.new()
	rb.text = "Keep a copy of each of the last %d years so I can go back in time" % app.KEEP_ROLLBACK
	rb.button_pressed = s.rollback
	rb.toggled.connect(func(on): _set_setting("rollback", on))
	v.add_child(rb)
	var paper = CheckBox.new()
	paper.text = "Deliver the newspaper every five years and when lines open"
	paper.button_pressed = not _prefs().get("paper_off", false)
	paper.toggled.connect(func(on): _pref_set("paper_off", not on))
	v.add_child(paper)
	v.add_child(UI.button("Replay tutorial", func():
		app._close_modal()
		app.tutorial.start()))
	# the extra accessibility row made this taller than a 720-high window
	var sc = ScrollContainer.new()
	var vh: float = app.get_viewport().get_visible_rect().size.y
	sc.custom_minimum_size = Vector2(520, minf(420.0, maxf(240.0, vh - 200.0)))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var wrap = VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 10)
	wrap.add_child(sc)
	var row = HBoxContainer.new()
	row.add_child(UI.button("Open save folder", func(): OS.shell_open(ProjectSettings.globalize_path("user://"))))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UI.button("Done", app._close_modal))
	wrap.add_child(row)
	app._modal(wrap, 560)


func _setting_slider(v: VBoxContainer, label: String, key: String, lo: float, hi: float, stp: float, fmt: Callable) -> void:
	var h = HBoxContainer.new()
	var l = UI.label(label, 14)
	l.custom_minimum_size.x = 170
	h.add_child(l)
	var sl = HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = stp
	sl.value = float(_settings()[key])
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sl)
	var val = UI.label(fmt.call(sl.value), 14, UI.MUT)
	val.custom_minimum_size.x = 50
	h.add_child(val)
	sl.value_changed.connect(func(x):
		val.text = fmt.call(x)
		if key == "ui_scale":
			return
		_set_setting(key, x))
	# resizing the interface while dragging is jarring, so apply it on release
	sl.drag_ended.connect(func(_c): _set_setting(key, sl.value))
	v.add_child(h)
