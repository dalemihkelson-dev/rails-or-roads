extends Control
## Rails or Roads GTA, desktop edition: window layout, clock, panels and dialogs.

const MapView := preload("res://map/map_view.gd")
const Chart := preload("res://ui/chart.gd")
const City3D := preload("res://map/city3d.gd")
const Audio := preload("res://ui/audio.gd")
const ADV := preload("res://ui/advisors.gd")
const SAVES_DIR := "user://saves"
const ROLLBACK_DIR := "user://autosaves"
const KEEP_ROLLBACK := 15
const SAVE_PATH := "user://autosave.json"
const RUNS_PATH := "user://runs.json"

const Places := preload("res://ui/places.gd")
const SPEEDS := [0.0, 1.0 / 86400.0, 1.0, 7.0, 30.0, 365.0]   # simulated days per real second
const SPEED_NAMES := ["Pause", "Live", "Day/s", "Week/s", "Month/s", "Year/s"]
const LIVE := 1                                               # real time: one second is one second
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

const METRICS := [["time", "Commute time"], ["tti", "Road congestion"], ["share", "Transit share"], ["growth", "Population growth"], ["price", "Home prices"], ["active", "Walking & cycling"], ["cars", "Cars per household"], ["flows", "Demand flows"]]

const SERIES := [["pop", "Population (M)", 2, 1.0], ["avgT", "Average commute (min)", 1, 1.0], ["share", "Transit share (%)", 1, 100.0], ["tti", "Rush-hour delay (% over free flow)", 0, -1.0],
	["co2", "Transport CO₂ (Mt/yr)", 1, 1.0], ["farm", "Farmland paved (km²)", 0, 1.0], ["rides", "Transit trips (M/yr)", 0, 1.0], ["delayCost", "Congestion cost ($B/yr)", 1, 1.0],
	["debt", "Authority debt ($B)", 1, 1.0], ["appr", "Approval (%)", 0, 1.0], ["act", "Walking & cycling share (%)", 1, 100.0], ["ev", "EVs on the road (%)", 0, 100.0],
	["hhCost", "Household transport cost ($/yr)", 0, 1.0], ["homePrice", "Average home price ($M)", 2, 1.0], ["deaths", "Road deaths per year", 0, 1.0], ["carFreeT", "Car-free commute time (min)", 1, 1.0],
	["freightCost", "Freight delay cost ($B/yr)", 1, 1.0], ["bikeKm", "Bike lanes (km)", 0, 1.0], ["gdp", "Regional GDP ($B/yr)", 0, 1.0], ["imm", "Newcomers per year (k)", 0, 1.0]]

var sim: GameSim
var map: SubViewportContainer
var tabs: TabContainer
var panes = {}
var lbl_year: Label
var lbl_clock: Label
var kpi_box: HFlowContainer
var speed_btns: Array = []
var speed = 0
var day_acc = 0.0
var stepping = false
var money_box: VBoxContainer
var tip: PanelContainer
var tip_label: Label
var banner: Label
var toast_box: VBoxContainer
var modal_layer: Control
var metric_btn: OptionButton
var sel_zone = -1
var debounce = 0.0
var loading: Label
var mapwrap: Control
var city3d: SubViewportContainer
var ride_btn: Button
var follow_btn: Button
var clock_btn: Button
var person_card: PanelContainer
var person_lbl: Label
var person_i = -1
var person_t = 0.0
var audio: Node
var chat_t = 3.0
var last_urgent = {}
var tabs_wrap: Control
var draft_line = null            # draft line: {type, pts, names, name, color, fc}
var draw_panel: PanelContainer
var draw_btn: Button
const PREFS_PATH := "user://prefs.json"


func _ready() -> void:
	theme = UI.make_theme()
	audio = Audio.new()
	add_child(audio)
	_apply_settings()
	var bg = ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	loading = UI.label("Loading the Golden Horseshoe…", 28, UI.INK)
	loading.set_anchors_preset(Control.PRESET_CENTER)
	add_child(loading)
	await get_tree().process_frame
	await get_tree().process_frame
	sim = GameSim.new()
	if not sim.load_from(SAVE_PATH):
		sim.newGame(2026, 2050, {"role": {"kind": "chief", "stakes": true}})
	_build_layout()
	map.setup(sim)
	loading.queue_free()
	render()
	if _settings().get("start_3d", true):
		await _toggle_3d()
	if not FileAccess.file_exists("user://seen-welcome"):
		_welcome()


# ================================================================ layout
func _build_layout() -> void:
	var root = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	layout_root = root
	root.add_child(_top_bar())
	var kp = PanelContainer.new()
	var ks = StyleBoxFlat.new()
	ks.bg_color = UI.SOFT
	ks.set_content_margin_all(8)
	ks.border_width_bottom = 1
	ks.border_color = UI.RULE
	kp.add_theme_stylebox_override("panel", ks)
	kpi_box = HFlowContainer.new()
	kpi_box.add_theme_constant_override("h_separation", 8)
	kpi_box.add_theme_constant_override("v_separation", 8)
	kp.add_child(kpi_box)
	root.add_child(kp)
	var split = HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)
	mapwrap = Control.new()
	mapwrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mapwrap.size_flags_stretch_ratio = 1.45
	mapwrap.clip_contents = true
	split.add_child(mapwrap)
	map = MapView.new()
	map.set_anchors_preset(Control.PRESET_FULL_RECT)
	mapwrap.add_child(map)
	map.zone_hovered.connect(_on_hover)
	map.zone_clicked.connect(_on_zone_click)
	map.map_clicked.connect(_on_map_click)
	city3d = City3D.new()
	city3d.set_anchors_preset(Control.PRESET_FULL_RECT)
	city3d.visible = false
	mapwrap.add_child(city3d)
	city3d.train_followed.connect(_on_ride)
	city3d.zone_hovered.connect(_on_hover)
	city3d.zone_clicked.connect(_on_zone_click)
	city3d.ground_clicked.connect(_on_map_click)
	city3d.citizen_clicked.connect(_on_citizen)
	mapwrap.add_child(_map_tools())
	banner = UI.label("", 16, UI.HEAD_INK)
	var bs = StyleBoxFlat.new()
	bs.bg_color = Color(0.09, 0.13, 0.16, .9)
	bs.set_content_margin_all(10)
	bs.set_corner_radius_all(8)
	banner.add_theme_stylebox_override("normal", bs)
	banner.position = Vector2(12, 60)
	banner.visible = false
	mapwrap.add_child(banner)
	tip = PanelContainer.new()
	tip.add_theme_stylebox_override("panel", UI.card_style())
	tip_label = UI.label("", 13)
	tip.add_child(tip_label)
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mapwrap.add_child(tip)
	person_card = PanelContainer.new()
	person_card.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .92)))
	person_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	person_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	person_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	person_card.position = Vector2(-12, -12)
	person_card.custom_minimum_size.x = 380
	var pv = VBoxContainer.new()
	person_card.add_child(pv)
	var ph = HBoxContainer.new()
	pv.add_child(ph)
	var pt = UI.label("👤 Following", 13, UI.MUT)
	pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(pt)
	ph.add_child(UI.button("Someone else", func(): city3d.follow_random_citizen()))
	ph.add_child(UI.button("✕", func(): city3d.stop_follow(); person_card.visible = false; person_i = -1))
	person_lbl = UI.label("", 14)
	person_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	person_lbl.custom_minimum_size.x = 360
	pv.add_child(person_lbl)
	person_card.visible = false
	mapwrap.add_child(person_card)
	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	toast_box.position = Vector2(12, -12)
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	mapwrap.add_child(toast_box)
	tabs = TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size.x = 460
	split.add_child(tabs)
	for t in [["plan", "Your plan"], ["proj", "Projects"], ["players", "Players"], ["trends", "Trends"], ["news", "News"], ["ledger", "Ledger"], ["zone", "Place"]]:
		var sc = ScrollContainer.new()
		sc.name = t[1]
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var m = MarginContainer.new()
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for side in ["left", "right", "top", "bottom"]:
			m.add_theme_constant_override("margin_" + side, 14)
		var v = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 12)
		m.add_child(v)
		sc.add_child(m)
		tabs.add_child(sc)
		panes[t[0]] = v
	tabs.tab_changed.connect(func(_i): render_pane())
	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal_layer)


func _top_bar() -> Control:
	var p = PanelContainer.new()
	var s = StyleBoxFlat.new()
	s.bg_color = UI.HEAD
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	var title = RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.custom_minimum_size = Vector2(250, 36)
	title.add_theme_font_size_override("normal_font_size", 28)
	title.add_theme_color_override("default_color", UI.HEAD_INK)
	title.text = "Rails [color=#ff5a4f]or[/color] Roads GTA"
	h.add_child(title)
	lbl_year = UI.label("2026", 34, UI.HEAD_INK)
	h.add_child(lbl_year)
	lbl_clock = UI.label("", 14, Color("#c9d3da"))
	lbl_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(lbl_clock)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	var sp = HBoxContainer.new()
	sp.add_theme_constant_override("separation", 2)
	for i in SPEEDS.size():
		var b = UI.button(SPEED_NAMES[i], set_speed.bind(i))
		b.toggle_mode = true
		b.tooltip_text = "Space pauses and resumes"
		if i == LIVE:
			b.tooltip_text = "Live: real time, one second is one second. Best in the 3D street view."
			b.add_theme_color_override("font_pressed_color", Color("#f5c542"))
			b.add_theme_color_override("font_color", Color("#f5c542"))
		speed_btns.append(b)
		sp.add_child(b)
	h.add_child(sp)
	undo_btn = UI.button("↶ Undo", _undo)
	undo_btn.disabled = true
	undo_btn.tooltip_text = "Undo your last choice this year (Ctrl+Z). To go back further, use Load or go back in time."
	h.add_child(undo_btn)
	h.add_child(UI.button("Next year ▸", func(): _advance(1)))
	h.add_child(UI.button("+10 years", func(): _advance(10)))
	var ab = UI.button("🧑‍💼 Advisors", _advisors_dialog)
	ab.tooltip_text = "What your advisors think (A)"
	h.add_child(ab)
	var hp = UI.button("☰", func(): tabs.visible = not tabs.visible)
	hp.tooltip_text = "Show or hide the side panel (Tab)"
	h.add_child(hp)
	var pb = UI.button("📰", func(): _paper())
	pb.tooltip_text = "This year's newspaper"
	h.add_child(pb)
	var menu = MenuButton.new()
	menu.text = "Game ▾"
	menu.flat = false
	menu.add_theme_color_override("font_color", UI.HEAD_INK)
	var pm = menu.get_popup()
	pm.add_item("New game…", 0)
	pm.add_item("Save now", 1)
	pm.add_item("Save as…", 5)
	pm.add_item("Load or go back in time…", 6)
	pm.add_separator()
	pm.add_item("End-of-game summary", 2)
	pm.add_item("Advisors", 8)
	pm.add_item("Settings…", 7)
	pm.add_item("Help", 3)
	pm.add_item("💬 Send feedback…", 9)
	pm.add_separator()
	pm.add_item("Quit", 4)
	pm.id_pressed.connect(_menu)
	h.add_child(menu)
	return p


func _map_tools() -> Control:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .88)))
	p.position = Vector2(12, 12)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(UI.label("Map shows", 13, UI.MUT))
	metric_btn = OptionButton.new()
	for i in METRICS.size():
		metric_btn.add_item(METRICS[i][1], i)
	metric_btn.item_selected.connect(func(i): map.world.metric = METRICS[i][0]; _refresh_maps())
	var ov = CheckBox.new()
	ov.text = "Colours"
	ov.tooltip_text = "Colour each area by what the map shows (3D view)"
	ov.button_pressed = true
	ov.toggled.connect(func(on): city3d.metric_on = on; _refresh_maps())
	h.add_child(ov)
	h.add_child(metric_btn)
	var cp = CheckBox.new()
	cp.text = "Proposed"
	cp.button_pressed = true
	cp.toggled.connect(func(on): map.world.show_proposed = on; _refresh_maps())
	h.add_child(cp)
	var cb = CheckBox.new()
	cb.text = "Buses"
	cb.toggled.connect(func(on): map.world.show_buses = on; _refresh_maps())
	h.add_child(cb)
	draw_btn = UI.button("✏️ Draw a line", _draw_toggle)
	draw_btn.toggle_mode = true
	draw_btn.tooltip_text = "Draw your own transit line: click the map to place stations"
	h.add_child(draw_btn)
	h.add_child(UI.button("+", func(): map.zoom_by(1.5)))
	h.add_child(UI.button("−", func(): map.zoom_by(1 / 1.5)))
	h.add_child(UI.button("Region", func(): _goto(-79.6, 43.75, 0, 520)))
	h.add_child(UI.button("Toronto", func(): _goto(-79.385, 43.65, 40, 22)))
	h.add_child(UI.button("Barrie", func(): _goto(-79.69, 44.38, 30, 30)))
	var b3 = UI.button("🏙️ 3D", _toggle_3d)
	b3.toggle_mode = true
	b3.tooltip_text = "3D city view: drag to move, right-drag to turn, wheel to zoom, Q/E to rotate"
	h.add_child(b3)
	ride_btn = UI.button("🚆 Ride a train", func(): city3d.follow_next())
	ride_btn.tooltip_text = "Follow a train in 3D (or click one)"
	ride_btn.visible = false
	h.add_child(ride_btn)
	follow_btn = UI.button("👤 Follow someone", func(): city3d.follow_random_citizen())
	follow_btn.tooltip_text = "Everyone you see is a real person with a home and plans. Follow one through their day (or click a person, car or boat)"
	follow_btn.visible = false
	h.add_child(follow_btn)
	clock_btn = UI.button("🕒", _cycle_city_clock)
	clock_btn.tooltip_text = "Time of day in the city. Click to change the street clock: real time (one second is one second), then 15 seconds, 1, 4 and 16 minutes of city time per second"
	clock_btn.visible = false
	h.add_child(clock_btn)
	return p


## Street clock speeds. 1/60 is real time (one second is one second); 1.0 is a city minute a second.
const CLOCK_STEPS := [1.0 / 60.0, 0.25, 1.0, 4.0, 16.0]


func _clock_name(mul: float) -> String:
	if mul < .02:
		return "real time"
	var s = mul * 60.0
	return ("1 s = %d s" % roundi(s)) if s < 60 else ("1 s = %d min" % roundi(s / 60.0))


func _cycle_city_clock() -> void:
	var cur = float(city3d.clock_mul)
	var m = CLOCK_STEPS[0]
	for k in CLOCK_STEPS.size():
		if absf(CLOCK_STEPS[k] - cur) < 1e-4:
			m = CLOCK_STEPS[(k + 1) % CLOCK_STEPS.size()]
			break
	city3d.set_clock(m)
	_update_city_clock()


func _update_city_clock() -> void:
	if clock_btn == null:
		return
	var h = float(city3d.tod)
	var hh = int(h) % 12
	var mul = float(city3d.clock_mul)
	clock_btn.text = "🕒 %d:%02d %s  %s" % [12 if hh == 0 else hh, int(fposmod(h, 1.0) * 60), "AM" if h < 12 else "PM", _clock_name(mul)]


func _on_citizen(i: int) -> void:
	person_i = i
	person_t = 0.0
	person_card.visible = true
	person_lbl.text = city3d.citizens.describe(i)


# ================================================================ clock
var last_speed = 2


func set_speed(i: int) -> void:
	if i > 0:
		last_speed = i
	# Live runs the street clock in real time too; leaving Live puts it back to a city minute a second
	if i == LIVE and city3d:
		city3d.set_clock(CLOCK_STEPS[0])
	elif speed == LIVE and i != LIVE and city3d and float(city3d.clock_mul) < .02:
		city3d.set_clock(1.0)
	speed = i
	for k in speed_btns.size():
		speed_btns[k].button_pressed = k == i


# ---------------------------------------------------------------- place intros
const PLACES_SEEN := "user://seen-places.json"
var place_seen = null
var place_z = -1
var place_t = 0.0


## The first time the camera settles over a part of the region, introduce it.
func _place_intro_tick(dt: float) -> void:
	if _modal_open() or city3d.dist > 60.0:
		place_t = 0.0
		return
	var z = map.world._nearest_xy(Vector2(city3d.target.x, city3d.target.z))
	if z != place_z:
		place_z = z
		place_t = 0.0
		return
	place_t += dt
	if place_t < 2.0:
		return
	if place_seen == null:
		place_seen = {}
		if FileAccess.file_exists(PLACES_SEEN):
			var j = JSON.parse_string(FileAccess.get_file_as_string(PLACES_SEEN))
			if j is Dictionary:
				place_seen = j
	var id = String(sim.ZD[z].id)
	if place_seen.has(id):
		return
	var t = Places.intro(id)
	if t == "":
		return
	place_seen[id] = true
	var f = FileAccess.open(PLACES_SEEN, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(place_seen))
	_toast("📍 %s\n%s" % [sim.ZD[z].name, t])


func _process(delta: float) -> void:
	if sim == null or lbl_clock == null:
		return
	if city3d.visible and city3d.built:
		person_t -= delta
		if person_t <= 0:
			person_t = .5
			_update_city_clock()
			_place_intro_tick(.5)
			if person_i >= 0 and city3d.follow_p == person_i:
				person_lbl.text = city3d.citizens.describe(person_i)
			elif person_card.visible:
				person_card.visible = false
				person_i = -1
	_feedback_tick(delta)
	if debounce > 0:
		debounce -= delta
		if debounce <= 0:
			_refresh_money()
	if speed > 0 and not stepping and not _modal_open():
		day_acc += delta * SPEEDS[speed]
		if city3d.visible:
			chat_t -= delta
			if chat_t <= 0:
				chat_t = randf_range(3.5, 7.0)
				_chatter()
		while day_acc >= 1:
			day_acc -= 1
			sim.st.clock.day += 1
			_day_weather()
			_festival_day()
			if sim.st.clock.day >= 365:
				sim.st.clock.day = 0
				_year_tick()
				break
		_update_clock()


func _update_clock() -> void:
	var d = JS.date_of(int(sim.st.year), int(sim.st.clock.day))
	lbl_clock.text = "%s %d · %s · %s" % [MONTHS[d.m], d.dt, "playing" if speed > 0 else "paused", sim.role_title()]
	if speed == LIVE and city3d and city3d.built:
		var h = float(city3d.tod)
		var hh = int(h) % 12
		var secs = int(fposmod(h * 3600.0, 60.0))
		lbl_clock.text = "%s %d · 🔴 live %d:%02d:%02d %s · %s" % [MONTHS[d.m], d.dt, 12 if hh == 0 else hh, int(fposmod(h, 1.0) * 60), secs, "AM" if h < 12 else "PM", sim.role_title()]
	if sim.stakes():
		lbl_clock.text += " · ⭐ %d · %d years left" % [sim.score().total, maxi(0, int(sim.st.horizon) - int(sim.st.year))]


func _advance(n: int) -> void:
	if stepping:
		return
	for k in n:
		if sim.st.over:
			break
		sim.st.clock.day = 0
		if not _do_step(k == n - 1):
			break
	render()


func _year_tick() -> void:
	_do_step(true)
	render()


## Runs one simulated year. Returns false if play should stop (event, alert or end).
func _do_step(last: bool) -> bool:
	if sim.st.over:
		return false
	_undo_clear()
	stepping = true
	sim.st.alert = null
	sim.step()
	stepping = false
	_save()
	if _settings().get("rollback", true):
		_rollback_save()
	if last:
		audio.play("tick")
	for id in sim.st.get("justOpened", []):
		if sim.PI.has(id) and sim.PI[id].get("line"):
			audio.play("fanfare")
			break
	var go_on = true
	_after_year()
	var lost_vote = false
	if sim.st.get("role", {}).get("pending"):
		set_speed(0)
		lost_vote = sim.st.over
		_election_popup()
		go_on = false
	var v5 = sim.st.get("v5")
	if v5 and v5.ev:
		set_speed(0)
		audio.play("bell")
		if v5.ev.id == "storm":
			city3d.set_weather("snow", 60)
		elif v5.ev.id in ["heat", "gardiner", "bridge"]:
			city3d.set_weather("rain" if v5.ev.id != "heat" else "clear", 30)
		_event_dialog()
		go_on = false
	elif sim.st.alert and sim.st.autoPause and speed > 0:
		set_speed(0)
		_banner("Paused: " + str(sim.st.alert))
		go_on = false
	if sim.st.over:
		set_speed(0)
		_save_run()
		if not lost_vote:
			_report()
		go_on = false
	if last or not go_on:
		_flash_toasts()
		_chal_notify()
		if go_on:
			_paper_auto()
	return go_on


func _save() -> void:
	sim.save_to(SAVE_PATH)


## Keeps a copy of each year so you can go back in time.
func _rollback_save() -> void:
	DirAccess.make_dir_recursive_absolute(ROLLBACK_DIR)
	var y: int = sim.st.year
	var files = _rollback_files()
	for f in files:
		if f.y >= y:
			DirAccess.remove_absolute(f.path)
	sim.save_to("%s/y%d.json" % [ROLLBACK_DIR, y])
	files = _rollback_files()
	while files.size() > KEEP_ROLLBACK:
		DirAccess.remove_absolute(files[0].path)
		files.remove_at(0)


func _rollback_files() -> Array:
	var out = []
	var d = DirAccess.open(ROLLBACK_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with("y") and f.ends_with(".json"):
			out.append({"y": int(f.substr(1, f.length() - 6)), "path": ROLLBACK_DIR + "/" + f})
	out.sort_custom(func(a, b): return a.y < b.y)
	return out


func _clear_rollback() -> void:
	for f in _rollback_files():
		DirAccess.remove_absolute(f.path)


func _modal_open() -> bool:
	return modal_layer.get_child_count() > 0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if _modal_open():
			return
		match e.keycode:
			KEY_P:
				_photo_mode(not photo)
			KEY_BRACKETLEFT:
				if photo:
					city3d.tod0 = fposmod(city3d.tod0 - .5, 24.0)
			KEY_BRACKETRIGHT:
				if photo:
					city3d.tod0 = fposmod(city3d.tod0 + .5, 24.0)
			KEY_T:
				if photo:
					city3d.tilt_shift = not city3d.tilt_shift
					city3d._tilt_shift()
			KEY_F12:
				_save_screenshot()
			KEY_Z:
				if e.ctrl_pressed:
					if draft_line != null:
						_draw_undo()
					else:
						_undo()
			KEY_SPACE:
				set_speed(0 if speed > 0 else last_speed)
			KEY_N:
				_advance(1)
			KEY_L:
				tabs.current_tab = 5
			KEY_A:
				if not city3d.has_focus():
					_advisors_dialog()
			KEY_TAB:
				tabs.visible = not tabs.visible
			KEY_F11:
				_set_setting("fullscreen", not _settings().fullscreen)
			KEY_ESCAPE:
				if draft_line != null:
					_draw_cancel()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				var i: int = e.keycode - KEY_1
				metric_btn.select(i)
				map.world.metric = METRICS[i][0]
				_refresh_maps()


# ================================================================ render
func render() -> void:
	lbl_year.text = str(sim.st.year)
	_apply_unlocks()
	if city3d.visible:
		city3d.refresh()
	_update_clock()
	_kpis()
	_refresh_maps()
	render_pane()


var unlock_seen = {}


## Career games open the deeper tabs as you go, with a note when each one appears.
func _apply_unlocks() -> void:
	var names = panes.keys()
	for k in ["players", "trends", "ledger"]:
		var idx = names.find(k)
		if idx < 0:
			continue
		var open: bool = sim.unlocked(k)
		var was = unlock_seen.get(k, open)
		tabs.set_tab_hidden(idx, not open)
		if open and not was:
			_toast({"players": "🔓 New: the Players tab. See what the cities, Queen's Park and Ottawa want, and win them over.", "trends": "🔓 New: the Trends tab. Charts of how the region is changing.", "ledger": "🔓 New: the Ledger. Every promise and deal you've made."}[k])
		unlock_seen[k] = open
	if tabs.is_tab_hidden(tabs.current_tab):
		tabs.current_tab = 0


func render_pane() -> void:
	var k: String = panes.keys()[tabs.current_tab]
	var v: VBoxContainer = panes[k]
	for c in v.get_children():
		c.queue_free()
	match k:
		"plan": _plan_pane(v)
		"proj": _proj_pane(v)
		"players": _players_pane(v)
		"trends": _trends_pane(v)
		"news": _news_pane(v)
		"ledger": _ledger_pane(v)
		"zone": _zone_pane(v)


func _kpis() -> void:
	for c in kpi_box.get_children():
		c.queue_free()
	var h: Dictionary = sim.st.hist[-1]
	var h0: Dictionary = sim.st.hist[0]
	var it = [
		["Population", "%sM" % JS.fixed_str(h.pop, 2), h.pop - h0.pop, true, "%sM" % JS.fixed_str(absf(h.pop - h0.pop), 2)],
		["Avg commute", "%s min" % JS.fixed_str(h.avgT, 1), h.avgT - h0.avgT, false, JS.fixed_str(absf(h.avgT - h0.avgT), 1)],
		["Transit share", "%s%%" % JS.fixed_str(h.share * 100, 1), h.share - h0.share, true, "%s pts" % JS.fixed_str(absf(h.share - h0.share) * 100, 1)],
		["Rush-hour delay", "+%d%%" % roundi((h.tti - 1) * 100), h.tti - h0.tti, false, "%d pts" % roundi(absf(h.tti - h0.tti) * 100)],
		["Transport CO₂", "%s Mt" % JS.fixed_str(h.co2, 1), h.co2 - h0.co2, false, JS.fixed_str(absf(h.co2 - h0.co2), 1)],
		["Walk & bike", "%s%%" % JS.fixed_str(h.act * 100, 1), h.act - h0.act, true, "%s pts" % JS.fixed_str(absf(h.act - h0.act) * 100, 1)],
		["Household transport", "$%sk/yr" % JS.fixed_str(h.hhCost / 1000.0, 1), h.hhCost - h0.hhCost, false, "$%sk" % JS.fixed_str(absf(h.hhCost - h0.hhCost) / 1000.0, 1)],
		["Avg home price", "$%sM" % JS.fixed_str(h.homePrice, 2), h.homePrice - h0.homePrice, false, "$%sM" % JS.fixed_str(absf(h.homePrice - h0.homePrice), 2)],
		["Farmland paved", "%d km²" % roundi(h.farm), 0.0, true, ""],
		["Road deaths", "%d/yr" % roundi(h.deaths), h.deaths - h0.deaths, false, str(roundi(absf(h.deaths - h0.deaths)))],
		["Authority debt", UI.money(h.debt), 0.0, true, ""],
		["Approval", "%d%%" % roundi(h.appr), h.appr - h0.appr, true, str(roundi(absf(h.appr - h0.appr)))],
	]
	for row in it:
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.custom_minimum_size.x = 112
		v.add_child(UI.label(row[0], 12, UI.MUT))
		v.add_child(UI.label(row[1], 21, UI.INK))
		var d: float = row[2]
		var dl = UI.label(" ", 12, UI.MUT)
		if absf(d) > 1e-9 and row[4] != "":
			var good: bool = (d > 0) == row[3]
			dl.text = ("+" if d > 0 else "−") + row[4] + " since 2026"
			dl.add_theme_color_override("font_color", UI.GOOD if good else UI.BAD)
		v.add_child(dl)
		var pc = PanelContainer.new()
		var s = UI.card_style()
		s.set_content_margin_all(8)
		pc.add_theme_stylebox_override("panel", s)
		pc.add_child(v)
		kpi_box.add_child(pc)


# ================================================================ plan
func _slider(parent: Control, key: String, label: String, lo: float, hi: float, stp: float, fmt: Callable, help: String, blocked := false) -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var top = HBoxContainer.new()
	var l = UI.label(label, 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(l)
	var val = UI.label(fmt.call(sim.st.pol[key]), 15)
	top.add_child(val)
	v.add_child(top)
	var s = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = stp
	s.value = sim.st.pol[key]
	s.editable = not blocked
	s.drag_started.connect(func(): _undo_push(label))
	s.value_changed.connect(func(x):
		sim.st.pol[key] = x
		val.text = fmt.call(x)
		debounce = .25)
	v.add_child(s)
	var hl = UI.note(("Blocked by Queen's Park. " if blocked else "") + help)
	v.add_child(hl)
	parent.add_child(v)


func _plan_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	if st.over:
		var s0 = UI.section("The game is over")
		s0.add_child(UI.note("You reached %d. See what it meant for an average household." % st.year))
		s0.add_child(UI.button("End-of-game summary", _report))
		v.add_child(UI.card(s0))
	_role_card(v)
	_whats_on(v)
	_chal_card(v)
	# ambition
	sim.v5Ensure()
	var V5: Dictionary = st.v5
	var amb = UI.section("")
	if V5.amb:
		var d = sim.ambById(V5.amb.id)
		amb.add_child(UI.heading("%s Ambition: %s" % [d[1], d[2]], 18))
		var h: Dictionary = st.hist[-1]
		var h_from: Dictionary = st.hist[0]
		for x in st.hist:
			if x.y == V5.amb.from:
				h_from = x
		var v0 = sim.ambValue(V5.amb.id, h_from)
		var vv = sim.ambValue(V5.amb.id, h)
		var den: float = V5.amb.goal - v0
		var prog = clampf((vv - v0) / (den if absf(den) > 1e-9 else 1e-9), 0, 1)
		amb.add_child(UI.note("%s by %d. %d%% of the way, %d years left." % [d[3], V5.amb.by, roundi(prog * 100), V5.amb.by - st.year]))
		var pb = ProgressBar.new()
		pb.value = prog * 100
		pb.show_percentage = false
		amb.add_child(pb)
	else:
		amb.add_child(UI.heading("Choose an ambition", 18))
		amb.add_child(UI.note("Pick one long-term goal for the next 20 years. Achieving it gives a big approval boost."))
		var fl = HFlowContainer.new()
		for a in sim.AMB:
			var done = false
			for dd in V5.ambDone:
				if dd.id == a[0] and dd.ok:
					done = true
			if done:
				continue
			var b = UI.button("%s %s" % [a[1], a[2]], func(): sim.pickAmbition(a[0]); render())
			b.tooltip_text = a[3]
			fl.add_child(b)
		amb.add_child(fl)
	v.add_child(UI.card(amb))
	if sim.role_kind() == "mayor":
		_mayor_levers(v)
		return
	if sim.role_kind() == "premier":
		_premier_levers(v)
	# quick plans
	var qp = UI.section("Quick plans")
	qp.add_child(UI.note("Each sets your levers and starts a project list. Same seed = same weather, elections and shocks, so plans compare fairly."))
	var fl2 = HFlowContainer.new()
	for k in sim.PRESETS:
		fl2.add_child(UI.button(sim.PRESETS[k].label, func(): sim.applyPreset(k); sim.st.last.fin = sim.finance(sim.st.last.m, sim.st.last.net, sim.st.life, true); render()))
	qp.add_child(fl2)
	v.add_child(UI.card(qp))
	# money
	money_box = VBoxContainer.new()
	v.add_child(UI.card(money_box))
	_refresh_money()
	var p: Dictionary = st.pol
	var bans: Dictionary = {} if st.sandbox else st.prov.bans
	var cap = UI.section("Where your capital goes")
	_slider(cap, "split", "Roads ↔ Transit", 0, 100, 1, func(x): return "%d%% transit" % roundi(x), "Money left after your projects goes to bus lanes or road widening.")
	v.add_child(UI.card(cap))
	var bk = UI.section("Walking & cycling")
	var bikeKm = 0.0
	for z in st.z:
		bikeKm += z.bike
	_slider(bk, "bike", "Share of transit capital for bike lanes & sidewalks", 0, 30, 1, func(x): return "%d%%" % roundi(x), "Region now has %d km of bike lanes." % roundi(bikeKm))
	v.add_child(UI.card(bk))
	var fs = UI.section("Fares & service")
	_slider(fs, "fare", "Base fare", 0, 6, .1, func(x): return "$" + JS.fixed_str(x, 2), "Lower fares win riders and votes but cost fare revenue. $0 = free transit.")
	_slider(fs, "go", "GO train frequency", 60, 160, 5, func(x): return "%d%%" % roundi(x), "Of 2026 GO service. Each 10% costs about $0.1B a year to run.")
	var integ = CheckBox.new()
	integ.text = "Full fare integration (one fare across TTC, GO and 905 systems)"
	integ.button_pressed = JS.truthy(p.integ)
	integ.toggled.connect(func(on): _undo_push("Fare integration"); sim.st.pol.integ = 1 if on else 0; debounce = .1)
	fs.add_child(integ)
	v.add_child(UI.card(fs))
	var evs = UI.section("Electric vehicles")
	_slider(evs, "ev", "EV incentives & public chargers", 0, 2, .1, func(x): return "$%sB/yr" % JS.fixed_str(x, 1), "EVs are %d%% of cars on the road." % roundi(sim.evShare(st.year) * 100))
	v.add_child(UI.card(evs))
	var rt = UI.section("Revenue tools")
	rt.add_child(UI.note(("The %s government blocks some tools." % sim.PROV_PARTIES[st.prov.party].name) if bans.size() and not st.sandbox else "Queen's Park allows all tools."))
	var tl = [["fuel", "Regional fuel tax", 0, 30, 1, func(x): return "%d¢/L" % roundi(x)], ["toll", "Tolls on 400-series highways", 0, .2, .01, func(x): return "$%s/km" % JS.fixed_str(x, 2)],
		["cordon", "Downtown congestion charge", 0, 25, 1, func(x): return "$%d/day" % roundi(x)], ["park", "Commercial parking levy", 0, 1500, 50, func(x): return "$%d/space/yr" % roundi(x)],
		["hst", "Regional sales tax", 0, 2, .25, func(x): return "%s pts" % JS.fixed_str(x, 2)], ["reg", "Vehicle registration tax", 0, 300, 10, func(x): return "$%d/yr" % roundi(x)],
		["dc", "Transit development charge", 0, 40, 1, func(x): return "$%dk/home" % roundi(x)], ["lvc", "Land value capture near stations", 0, 50, 5, func(x): return "%d%%" % roundi(x)]]
	var f: Dictionary = st.last.fin
	var pain = sim.painOf()
	for t in tl:
		_slider(rt, t[0], t[1], t[2], t[3], t[4], t[5], "≈ %s/yr · approval −%s" % [UI.money(f.tools.get(t[0], 0.0)), JS.fixed_str(pain.get(t[0], 0.0), 1)], JS.truthy(bans.get(t[0])) and not st.sandbox)
	v.add_child(UI.card(rt))
	var bo = UI.section("Borrowing")
	_slider(bo, "borrow", "New borrowing", 0, 8, .25, func(x): return "$%sB/yr" % JS.fixed_str(x, 2), "Debt %s at %s%%. Rates rise above 4× revenue; lenders stop at 7×." % [UI.money(st.debt), JS.fixed_str(f.rate * 100, 1)])
	v.add_child(UI.card(bo))
	var gs = UI.section("Game settings")
	var ap = CheckBox.new()
	ap.text = "Pause automatically for elections, openings and big news"
	ap.button_pressed = JS.truthy(st.autoPause)
	ap.toggled.connect(func(on): sim.st.autoPause = on)
	gs.add_child(ap)
	gs.add_child(UI.note("Seed %d · scenario: %s · ends in %d" % [st.seed, sim.SCN[st.get("scn", "free")].label, st.horizon]))
	v.add_child(UI.card(gs))


# ================================================================ roles
## A slider bound to any dictionary value (city or province levers).
func _dslider(parent: Control, d: Dictionary, key: String, label: String, lo: float, hi: float, stp: float, fmt: Callable, help: String) -> void:
	var top = HBoxContainer.new()
	var l = UI.label(label, 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	var val = UI.label(fmt.call(float(d[key])), 15)
	top.add_child(val)
	parent.add_child(top)
	var sl = HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = stp
	sl.value = float(d[key])
	sl.drag_started.connect(func(): _undo_push(label))
	sl.value_changed.connect(func(x):
		d[key] = x
		val.text = fmt.call(x)
		debounce = .25)
	parent.add_child(sl)
	parent.add_child(UI.note(help))


func _role_card(v: VBoxContainer) -> void:
	var sec = UI.section("")
	sec.add_child(UI.heading({"chief": "🚦", "premier": "🏛️", "mayor": "🏙️"}[sim.role_kind()] + " You are " + sim.role_title(), 19))
	var goals = {
		"chief": "Run the region's transit and roads money, fund any project, and keep the cities and Queen's Park on side.",
		"premier": "You run Metrolinx and the provincial highway program as well as the regional authority. Your choices decide what gets built across Ontario, and the voters decide whether you stay.",
		"mayor": "Your city's money and your city's projects are yours. Queen's Park and the regional authority are run by others; win them over with results, and win your elections every four years.",
	}
	sec.add_child(UI.note(goals[sim.role_kind()]))
	if sim.stakes():
		var sc = sim.score()
		sec.add_child(UI.label("⭐ Score %d / 1000   ·   riders %d · commutes %d · money %d · approval %d" % [sc.total, sc.riders, sc.commute, sc.money, sc.votes], 15, UI.HEAD_INK, true))
		for gl in sim.goals():
			sec.add_child(UI.label("%s %s  (now %s)" % ["✅" if gl.met else "⬜", gl.text, gl.now], 14, UI.GOOD if gl.met else UI.INK, true))
		sec.add_child(UI.note({"chief": "You lose your job if approval drops below 38%% at the Premier's review every four years, or if debt passes $%dB." % roundi(sim.BROKE_DEBT),
			"premier": "You need %d%% approval on election night to stay. Debt over $%dB also ends your time in office." % [roundi(sim.WIN_APPR), roundi(sim.BROKE_DEBT)],
			"mayor": "You need %d%% approval on election night to stay. Debt over $%dB also ends your time in office." % [roundi(sim.WIN_APPR), roundi(sim.BROKE_DEBT)]}[sim.role_kind()]))
	var res: Array = sim.st.get("role", {}).get("results", [])
	if res.size():
		var w = res.filter(func(r): return r.won).size()
		sec.add_child(UI.label("Elections: won %d of %d" % [w, res.size()], 14, UI.GOOD if w == res.size() else UI.WARN))
	v.add_child(UI.card(sec))


func _mayor_levers(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	var ci = sim.role_city()
	var p: Dictionary = st.role.pol
	var pot: Dictionary = st.get("pots", {}).get("city:" + sim.CITIES[ci].id, {"t": 0.0, "r": 0.0})
	var sec = UI.section("Your city's plan")
	sec.add_child(UI.note("This year your city has %s for transit and %s for roads after running costs." % [UI.money(pot.t), UI.money(pot.r)]))
	_dslider(sec, p, "levy", "Transit levy on property tax", 0, 15, 1, func(x): return "%d%%" % roundi(x), "Pays for buses and city projects. Every point costs a little approval.")
	_dslider(sec, p, "bus", "Local bus service", 70, 200, 5, func(x): return "%d%%" % roundi(x), "Of 2026 service. More buses win riders, but cost money every year.")
	_dslider(sec, p, "roadShare", "Roads ↔ Transit", 0, 1, .05, func(x): return "%d%% transit" % roundi((1 - x) * 100), "How your city's building money splits between roads and transit.")
	var up = CheckBox.new()
	up.text = "Allow taller homes near stations (upzoning)"
	up.button_pressed = JS.truthy(p.upzone)
	up.toggled.connect(func(on): p.upzone = on)
	sec.add_child(up)
	v.add_child(UI.card(sec))
	var ideas = UI.section("New ideas for your city")
	var h = HBoxContainer.new()
	h.add_child(UI.button("💡 Propose a transit project", func(): _undo_push("Proposal"); sim.propose_own("t"); render(); tabs.current_tab = 1))
	h.add_child(UI.button("💡 Propose a road project", func(): _undo_push("Proposal"); sim.propose_own("r"); render(); tabs.current_tab = 1))
	ideas.add_child(h)
	ideas.add_child(UI.note("Fund your city's projects from the Projects tab. Regional lines are up to the Transportation Authority."))
	v.add_child(UI.card(ideas))


func _premier_levers(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	var sec = UI.section("Queen's Park")
	_dslider(sec, st.prov, "split", "Provincial capital: highways ↔ transit", 0, 1, .05, func(x): return "%d%% transit" % roundi(x * 100), "Each year %s goes to Metrolinx transit and provincial highways in this split." % UI.money(st.last.fin.get("provCap", 0.0)))
	sec.add_child(UI.label("Tools you allow the region to use", 14))
	var fl = HFlowContainer.new()
	for t in [["fuel", "Fuel tax"], ["toll", "Highway tolls"], ["cordon", "Congestion charge"], ["park", "Parking levy"], ["hst", "Sales tax"], ["reg", "Registration tax"]]:
		var cb = CheckBox.new()
		cb.text = t[1]
		cb.button_pressed = not JS.truthy(st.prov.bans.get(t[0]))
		cb.toggled.connect(func(on):
			_undo_push(t[1])
			if on:
				st.prov.bans.erase(t[0])
			else:
				st.prov.bans[t[0]] = 1
			debounce = .25)
		fl.add_child(cb)
	sec.add_child(fl)
	sec.add_child(UI.note("Allowing a tool doesn't switch it on. It lets the Revenue tools below be used. Voters notice either way."))
	var h = HBoxContainer.new()
	h.add_child(UI.button("💡 New Metrolinx project", func(): _undo_push("Proposal"); sim.propose_own("t"); render(); tabs.current_tab = 1))
	h.add_child(UI.button("💡 New highway project", func(): _undo_push("Proposal"); sim.propose_own("r"); render(); tabs.current_tab = 1))
	sec.add_child(h)
	v.add_child(UI.card(sec))


## Election night: a big moment, win or lose.
func _election_popup() -> void:
	var r = sim.st.get("role", {}).get("pending")
	if not r:
		return
	sim.st.role.erase("pending")
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.heading(("🎉 You won in %s!" if r.won else "😬 You lost in %s") % r.where, 26))
	if sim.st.over:
		v.add_child(UI.note("Only %d%% approved of you, and you needed %d%%. Your time in office is over. Let's see what you left behind." % [roundi(r.appr), roundi(sim.WIN_APPR)]))
		v.add_child(UI.button("See how it went", func():
			_close_modal()
			_report()))
	else:
		v.add_child(UI.note(("Voters gave you another four years with %d%% approval. Make them count." if r.won else "Only %d%% approved of you. Your party holds on in a minority, so you keep governing, but the next four years have to be better.") % roundi(r.appr)))
		v.add_child(UI.button("Back to work", func(): _close_modal()))
	audio.play("fanfare" if r.won else "bell")
	_modal(v)


func _refresh_money() -> void:
	if money_box == null or not is_instance_valid(money_box):
		return
	var st: Dictionary = sim.st
	st.last.fin = sim.finance(st.last.m, st.last.net, st.life, true)
	for c in money_box.get_children():
		c.queue_free()
	var f: Dictionary = st.last.fin
	money_box.add_child(UI.heading("This year's money", 19))
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	var rows = [["City property-tax contributions", f.R.muni], ["Fares", f.R.fares], ["Provincial and federal operating grants", f.R.prov + f.R.fed], ["Your revenue tools", JS.dsum(f.tools)], ["Operating revenue", f.own, true],
		["Bus & streetcar service", -f.X.bus], ["Subway, LRT & GO operations", -f.X.rail], ["Transit repair (always funded)", -f.X.trSOGR], ["Road operations & repair (always funded)", -f.X.rdOps - f.X.rdSOGR], ["Weather damage", -f.X.weather], ["Debt payments", -f.X.debt],
		["Left for new building" + ((" (emergency borrowing %s)" % UI.money(f.emergency)) if f.emergency > 0 else ""), f.free - f.borrow, true]]
	for r in rows:
		var bold: bool = r.size() > 2
		var a = UI.label(r[0], 14 if not bold else 15, UI.INK if bold else UI.MUT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(a)
		var b = UI.label(UI.money(r[1]), 15, UI.INK)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(b)
	money_box.add_child(g)
	var sp: float = st.pol.split / 100.0
	money_box.add_child(UI.note("Plus borrowing %s, federal transit %s and federal roads %s. Your capital this year: transit %s, roads %s. Queen's Park separately spends %s through Metrolinx and its highway program." % [UI.money(f.borrow), UI.money(f.fedT), UI.money(f.fedR), UI.money(f.free * sp + f.fedT), UI.money(f.free * (1 - sp) + f.fedR), UI.money(f.provCap)]))


# ================================================================ projects
func _proj_card(p: Dictionary) -> Control:
	var st: Dictionary = sim.st
	var s: Dictionary = st.proj[p.id]
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var top = HBoxContainer.new()
	var l = sim.LINE_BY_PROJ.get(p.id)
	top.add_child(UI.swatch(Color(l.color) if l else (Color("#8a8f94") if p.side == "r" else Color("#5b6e7a")), 14))
	var nm = UI.label(p.name, 15, UI.INK, true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	if s.get("official") and s.open > s.official:
		top.add_child(UI.label("+%d yrs" % (s.open - s.official), 12, UI.BAD))
	v.add_child(top)
	var meta = []
	var btn: Button = null
	if s.status == "building" and s.get("official"):
		v.add_child(UI.note(p.desc))
		var pb = ProgressBar.new()
		pb.value = sim.projProgress(p.id) * 100
		pb.show_percentage = false
		v.add_child(pb)
		meta.append("Official %d" % s.official)
		meta.append("Target %d" % s.open)
	elif s.status == "building":
		var exp_y: int = int(s.start) + int(p.yrs)
		var pb = ProgressBar.new()
		pb.value = s.spent / s["true"] * 100
		pb.show_percentage = false
		v.add_child(pb)
		meta.append(sim.byName(s.by))
		meta.append("Spent %s of %s" % [UI.money(s.spent), UI.money(s["true"])])
		meta.append("Planned %d%s" % [exp_y, (" → now ~%d" % (exp_y + int(s.extra))) if s.get("lateNews") else ""])
		if s.by == "you":
			btn = UI.button("Cancel", func(): _cancel(p.id))
	elif s.status == "proposed":
		v.add_child(UI.note(p.desc))
		meta.append("Budget %s" % UI.money(p.cost))
		meta.append("%d yrs planned" % int(p.yrs))
		if p.get("opex"):
			meta.append("Runs %s/yr" % UI.money(p.opex))
		var srcs = sim.fund_sources(p.id)
		if srcs.size():
			var hb = HBoxContainer.new()
			for src in srcs:
				hb.add_child(UI.button("Fund it" if srcs.size() == 1 else "Fund from " + src[1], func(): _undo_push("Fund " + p.name); sim.startProject(p.id, src[0]); render()))
			v.add_child(hb)
		else:
			meta.append("Not your call: %s decides" % sim.byName(p.by))
	elif s.status == "open":
		var op = s.get("opened")
		meta.append("Opened %s%s" % [str(op) if op else "before 2026", (" · %d yrs late" % (op - s.official)) if (s.get("official") and op and op > s.official) else ""])
	else:
		meta.append("Cancelled")
	v.add_child(UI.label(" · ".join(PackedStringArray(meta)), 13, UI.MUT, true))
	if btn:
		btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(btn)
	var c = UI.card(v)
	if l:
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				var mid: Array = l.pts[int(l.pts.size() / 2.0)]
				map.fly_to(map.world.P(mid[0], mid[1]), 12))
		c.tooltip_text = "Click to show it on the map"
	return c


func _cancel(id: String) -> void:
	var s: Dictionary = sim.st.proj[id]
	s.status = "cancelled" if s.get("official") else "proposed"
	sim.news("%s is cancelled%s." % [sim.PI[id].name, ("; %s already spent is lost" % UI.money(s.spent)) if s.spent else ""])
	s.spent = 0.0
	render()


func _proj_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	var groups = [
		["Under construction", "Paid for by Ontario, Canada and Toronto. Each opens on its official date at the earliest and usually slips. Metrolinx delivery reform: %d%%." % roundi(st.reform * 100), func(p): return st.proj[p.id].get("official") and st.proj[p.id].status == "building" and p.by != "fed"],
		["New projects in progress", "Projects started by you, Metrolinx, Ontario and the cities.", func(p): return st.proj[p.id].status == "building" and not st.proj[p.id].get("official")],
		["Alto high-speed rail", "Federal project, $60–90B in total. Toronto–Peterborough–Ottawa–Montréal.", func(p): return p.by == "fed"],
		["Transit you can fund", "", func(p): return p.side == "t" and st.proj[p.id].status == "proposed" and p.by != "fed"],
		["Roads you can fund", "", func(p): return p.side == "r" and st.proj[p.id].status == "proposed"],
		["Open or cancelled", "", func(p): return st.proj[p.id].status == "open" or st.proj[p.id].status == "cancelled"],
	]
	var seen = {}
	for g in groups:
		v.add_child(UI.heading(g[0], 19))
		if g[1] != "":
			v.add_child(UI.note(g[1]))
		var n = 0
		for p in sim.PJ:
			if seen.has(p.id + g[0]):
				continue
			if g[2].call(p):
				seen[p.id + g[0]] = true
				v.add_child(_proj_card(p))
				n += 1
		if n == 0:
			v.add_child(UI.note("None right now."))


# ================================================================ players
func _players_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	var f: Dictionary = st.last.fin
	v.add_child(UI.heading("Who's playing", 19))
	v.add_child(UI.note("Built-in personalities run the cities, Queen's Park, Ottawa and Metrolinx. Each sets its policy at the start of its term and reacts to how things are going."))
	var bl = []
	for k in st.prov.bans:
		if st.prov.bans[k]:
			bl.append(k)
	var P: Dictionary = sim.PROV_PARTIES[st.prov.party]
	var F: Dictionary = sim.FED_PARTIES[st.fed.party]
	v.add_child(_agent("Government of Ontario", "%s · %s" % [st.prov.leader, P.name], st.prov.statement,
		"Capital %s/yr · %d%% transit · blocks: %s · next election by %d" % [UI.money(f.provCap), roundi(st.prov.split * 100), ", ".join(PackedStringArray(bl)) if bl.size() else "nothing", st.prov.next]))
	v.add_child(_agent("Government of Canada", "%s · %s" % [st.fed.leader, F.name], st.fed.statement,
		"Immigration %d%% of today's level · transit fund %s/yr · roads %s/yr · EV mandate %d%% · Alto %s · next election %d" % [roundi(st.fed.get("imm", 1.0) * 100), UI.money(f.fedT), UI.money(f.fedR), roundi(st.fed.get("evm", 0.0) * 100), st.proj.f_alto2.status, st.fed.next]))
	var pri = []
	for id in st.mx.priorities.slice(0, 4):
		pri.append(sim.PI[id].name if sim.PI.has(id) else id)
	v.add_child(_agent("Metrolinx", "Provincial transit agency", st.mx.statement, "Priorities: %s · reform effort %d/3 · reform index %d%%" % [", ".join(PackedStringArray(pri)), st.mx.reformInvest, roundi(st.reform * 100)]))
	for ci in sim.CITIES.size():
		var c: Dictionary = sim.CITIES[ci]
		var s: Dictionary = st.city[ci]
		var lean = "transit" if s.lean > .55 else ("roads" if s.lean < .4 else "centre")
		v.add_child(_agent(c.name, s.leader, s.statement if s.statement != "" else c.blurb,
			"Approval ~%d%% · levy +%d%% · bus service %d%% · upzoning %s · local capital %d%% transit%s · leans %s" % [roundi(s.appr if s.get("appr") else 55.0), s.levy, s.bus, "on" if s.upzone else "off", roundi((1 - s.roadShare) * 100), (" · deficit %s" % UI.money(s.deficit)) if s.deficit > 0 else "", lean]))


func _agent(name: String, who: String, stmt: String, rows: String) -> Control:
	var v = VBoxContainer.new()
	v.add_child(UI.label(name, 16, UI.INK))
	v.add_child(UI.label(who, 13, UI.MUT, true))
	if stmt != "":
		v.add_child(UI.label("“%s”" % stmt, 14, UI.INK, true))
	v.add_child(UI.label(rows, 13, UI.MUT, true))
	return UI.card(v)


# ================================================================ trends
func _runs() -> Array:
	if not FileAccess.file_exists(RUNS_PATH):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(RUNS_PATH))
	return d if d is Array else []


func _trends_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	var runs = _runs()
	v.add_child(UI.heading("Trends", 19))
	v.add_child(UI.note("Red is this game. Grey and purple lines are your last finished games, so you can compare a roads-heavy run with a transit-heavy one." if runs.size() else "Finish a game and it will show here as a grey line, so you can compare plans."))
	if runs.size():
		var lg = HFlowContainer.new()
		var pal = [Color("#8f9aa3"), Color("#b58bd6"), Color("#7fb3d5")]
		for i in mini(3, runs.size()):
			var hb = HBoxContainer.new()
			hb.add_child(UI.swatch(pal[i]))
			hb.add_child(UI.label(runs[i].label, 12, UI.MUT))
			lg.add_child(hb)
		v.add_child(lg)
	var ys = []
	for h in st.hist:
		ys.append(h.y)
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for s in SERIES:
		var key: String = s[0]
		var mul: float = s[3]
		var vals = []
		for h in st.hist:
			vals.append(_sval(h, key, mul))
		var cmp = []
		for i in mini(3, runs.size()):
			var ov = []
			for h in runs[i].hist:
				if h.has(key):
					ov.append(_sval(h, key, mul))
			cmp.append({"label": runs[i].label, "values": ov})
		var ch: Control = Chart.new()
		ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dec: int = s[2]
		ch.set_data(s[1], ys, vals, func(x): return JS.fixed_str(x, dec), cmp)
		g.add_child(ch)
	v.add_child(g)


func _sval(h: Dictionary, key: String, mul: float) -> float:
	var x: float = h.get(key, 0.0)
	if mul < 0:
		return (x - 1) * 100
	return x * mul


# ================================================================ news & ledger
func _news_pane(v: VBoxContainer) -> void:
	v.add_child(UI.heading("News", 19))
	var n = 0
	for item in sim.st.news:
		if n >= 150:
			break
		var h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var y = UI.label(str(item.y), 14, UI.RED)
		y.custom_minimum_size.x = 44
		y.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(y)
		var t = UI.label(item.txt, 14, UI.INK, true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		v.add_child(h)
		n += 1


func _ledger_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	sim.v5Ensure()
	v.add_child(UI.heading("Ledger", 19))
	v.add_child(UI.note("Your decisions, ambitions and the big moments of this game."))
	var ach = UI.section("Achievements")
	var got = []
	for a in sim.ACH:
		if st.ach.has(a[0]):
			got.append("%s (%d)" % [a[1], st.ach[a[0]]])
	ach.add_child(UI.label(", ".join(PackedStringArray(got)) if got.size() else "None yet.", 14, UI.INK, true))
	v.add_child(UI.card(ach))
	var ch = UI.section("Chronicle")
	if st.v5.chron.is_empty():
		ch.add_child(UI.note("Nothing yet. Decisions you make will be recorded here."))
	for c in st.v5.chron:
		ch.add_child(UI.label("%d  %s %s: %s%s" % [c.y, c.ic, c.t, c.c, " (advisors chose)" if c.get("auto") else ""], 14, UI.INK, true))
	v.add_child(UI.card(ch))


# ================================================================ places
func _on_hover(i: int) -> void:
	if i < 0:
		tip.visible = false
		return
	var st: Dictionary = sim.st
	var m: Dictionary = st.last.m
	var z: Dictionary = st.z[i]
	tip_label.text = "%s\n%s people · %s jobs\nCommute %d min · transit %d%% · walk/bike %d%%\nRush-hour delay +%d%% · homes $%sM" % [sim.ZD[i].name, JS.fixed_str(z.pop, 2) + "M", JS.fixed_str(z.jobs, 2) + "M", roundi(m.avgT[i]), roundi(m.share[i] * 100), roundi(m.act[i] * 100), roundi((st.tti[i] - 1) * 100), JS.fixed_str(sim.homePrice(i), 2)]
	tip.visible = true
	tip.position = mapwrap.get_local_mouse_position() + Vector2(16, 16)


func _on_zone_click(i: int) -> void:
	if draft_line != null:
		return
	sel_zone = i
	map.world.sel_zone = i
	_refresh_maps()
	if i >= 0:
		tabs.current_tab = 6
		render_pane()


func _zone_pane(v: VBoxContainer) -> void:
	var st: Dictionary = sim.st
	if sel_zone < 0:
		v.add_child(UI.heading("Places", 19))
		v.add_child(UI.note("Click a circle on the map to see how that part of the region is doing."))
		return
	var i = sel_zone
	var m: Dictionary = st.last.m
	var z: Dictionary = st.z[i]
	var d = sim.ZD[i]
	v.add_child(UI.heading(d.name, 22))
	var intro = Places.intro(String(d.id))
	if intro != "":
		v.add_child(UI.note("📍 " + intro))
	var g = GridContainer.new()
	g.columns = 2
	var hh: Dictionary = st.hh.zones[i] if st.get("hh") else {}
	var rows = [["People", "%sM (was %sM in 2026)" % [JS.fixed_str(z.pop, 2), JS.fixed_str(d.pop, 2)]], ["Jobs", "%sM" % JS.fixed_str(z.jobs, 2)],
		["Average commute", "%s min" % JS.fixed_str(m.avgT[i], 1)], ["Transit share", "%s%%" % JS.fixed_str(m.share[i] * 100, 1)], ["Walking & cycling", "%s%%" % JS.fixed_str(m.act[i] * 100, 1)],
		["Rush-hour delay", "+%d%%" % roundi((st.tti[i] - 1) * 100)], ["Average home price", "$%sM" % JS.fixed_str(sim.homePrice(i), 2)], ["Bike lanes", "%d km" % roundi(z.bike)],
		["Greenfield left", "%d km²" % roundi(z.green)]]
	if hh.size():
		rows.append(["Cars per household", JS.fixed_str(hh.cars, 2)])
		rows.append(["Household transport cost", UI.dollars(hh.total) + "/yr"])
	for r in rows:
		var a = UI.label(r[0], 14, UI.MUT)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(a)
		g.add_child(UI.label(r[1], 15))
	v.add_child(UI.card(g))
	var people = UI.section("People who live here")
	var n = 0
	for a in st.agents:
		if a.h != i or n >= 8:
			continue
		var mode: String = {"car": "drives", "transit": "takes transit", "walk": "walks", "bike": "cycles", "wfh": "works from home", "none": "retired"}.get(a.mode, a.mode)
		var line = "%s, %d, %s" % [a.n, a.age, mode]
		if a.log.size():
			line += " · “%s”" % a.log[0].txt
		people.add_child(UI.label(line, 13, UI.INK, true))
		n += 1
	if n == 0:
		people.add_child(UI.note("No sampled residents here right now."))
	v.add_child(UI.card(people))
	v.add_child(UI.button("Zoom to it", func(): map.fly_to(map.world.P(d.lo, d.la), 14)))


# ================================================================ dialogs
func _modal(content: Control, width := 620.0) -> PanelContainer:
	for c in modal_layer.get_children():
		c.queue_free()
	var dim = ColorRect.new()
	dim.color = Color(0.05, 0.08, 0.1, .45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(center)
	var p = PanelContainer.new()
	var s = UI.card_style()
	s.set_content_margin_all(22)
	s.shadow_color = Color(0, 0, 0, .25)
	s.shadow_size = 18
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = width
	p.add_child(content)
	center.add_child(p)
	return p


func _close_modal() -> void:
	for c in modal_layer.get_children():
		c.queue_free()


func _event_dialog() -> void:
	var E: Dictionary = sim.st.v5.ev
	var e = sim.evtById(E.id)
	if e.is_empty():
		return
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var h = HBoxContainer.new()
	h.add_child(UI.label(e[1], 40))
	var tv = VBoxContainer.new()
	tv.add_child(UI.label(str(E.y), 14, UI.MUT))
	tv.add_child(UI.heading(e[2], 24))
	h.add_child(tv)
	v.add_child(h)
	v.add_child(UI.label(sim.evText(E.id, E.ctx), 15, UI.INK, true))
	for k in e[3].size():
		var o: Array = e[3][k]
		var b = Button.new()
		b.text = "%s\n%s" % [o[0], o[1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 56
		b.pressed.connect(func():
			sim.resolveEv(k, false)
			_close_modal()
			_toast("%s: %s" % [e[2], o[0]])
			_save()
			render())
		v.add_child(b)
	v.add_child(UI.note("Your advisors lean towards \"%s\". The game is paused until you choose." % e[3][E.def][0]))
	_modal(v, 640)


func _banner(t: String) -> void:
	banner.text = t
	banner.visible = true
	var tw = create_tween()
	tw.tween_interval(4.0)
	tw.tween_callback(func(): banner.visible = false)


func _toast(t: String) -> void:
	var l = UI.label(t, 14, UI.HEAD_INK, true)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.13, 0.16, .92)
	s.set_content_margin_all(10)
	s.set_corner_radius_all(8)
	l.add_theme_stylebox_override("normal", s)
	l.custom_minimum_size.x = 320
	toast_box.add_child(l)
	var tw = create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(l, "modulate:a", 0.0, .6)
	tw.tween_callback(l.queue_free)


func _flash_toasts() -> void:
	for t in sim.st.get("toasts", []):
		_toast("%s — %s" % [t.t, t.d])
	sim.st.toasts = []


func _menu(id: int) -> void:
	match id:
		0: _new_game_dialog()
		1:
			_save()
			_toast("Game saved.")
		2: _report()
		3: _welcome()
		4: get_tree().quit()
		5: _save_as_dialog()
		6: _load_dialog()
		7: _settings_dialog()
		8: _advisors_dialog()
		9: _feedback_dialog()


func _welcome() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Rails or Roads GTA", 28))
	if sim.stakes():
		v.add_child(UI.label("You run transit and roads for the Toronto region, starting in 2026. You have %d years. Every car, bus and person you see is a real resident with a home, a job and a daily routine." % (int(sim.st.horizon) - 2026), 15, UI.INK, true))
		v.add_child(UI.heading("Your first five minutes", 19))
		v.add_child(UI.label("1. Draw a busway: pick a few stops along a busy street.\n2. Press Build. Your first line is a pilot, so it opens next year.\n3. Press Next year, cut the ribbon, and ride along with the first people to use it.", 15, UI.INK, true))
		v.add_child(UI.note("Drag to pan, scroll to zoom. Space pauses. Press Live to watch the city in real time."))
		var hb = HBoxContainer.new()
		hb.add_child(UI.button("✏️ Draw my first line", func():
			_seen_welcome()
			_close_modal()
			_first_line()))
		hb.add_child(UI.button("Just let me play", func():
			_seen_welcome()
			_close_modal()))
		v.add_child(hb)
		_modal(v, 600)
		return
	v.add_child(UI.label("You chair a new GTHA Transportation Authority in 2026. You set regional taxes, fares, borrowing and the split of capital between roads and transit. Cities, Queen's Park, Ottawa and Metrolinx are run by AI players with their own goals, and projects open late the way they do in Toronto.", 15, UI.INK, true))
	v.add_child(UI.label("There's no winning. Play 100 years and see what your choices meant for an average household, then try the same seed with a different plan.", 15, UI.INK, true))
	v.add_child(UI.note("Controls: drag to pan, scroll to zoom, click a circle for details. Space pauses, N plays the next year, keys 1–7 change what the map shows. The game saves automatically every year."))
	v.add_child(UI.button("Start playing", func():
		var f = FileAccess.open("user://seen-welcome", FileAccess.WRITE)
		f.store_string("1")
		_close_modal()))
	_modal(v, 600)


# ---------------------------------------------------------------- playtest feedback
## Where feedback goes: the game's itch.io page once it exists (empty until then).
const FEEDBACK_URL := ""
var asked_feedback = false
var play_secs = 0.0


func _feedback_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("💬 How is it going?", 24))
	v.add_child(UI.label("This game is being playtested. Honest feedback helps the most: what was fun, what was confusing, and where you got bored.", 15, UI.INK, true))
	var fun = {"v": 0}
	var hb = HBoxContainer.new()
	hb.add_child(UI.label("Fun so far:", 14))
	var stars = []
	for k in 5:
		var b = UI.button("☆", func():
			fun.v = k + 1
			for j in stars.size():
				stars[j].text = "★" if j <= k else "☆")
		stars.append(b)
		hb.add_child(b)
	v.add_child(hb)
	var te = TextEdit.new()
	te.custom_minimum_size = Vector2(520, 160)
	te.placeholder_text = "What was fun? What was confusing? What would you change?"
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(te)
	var note = UI.note("When you press Send, your note and a short summary of your game (year, role, score, seed) are copied. %s" % ("The game's page opens so you can paste it into the comments." if FEEDBACK_URL != "" else "Paste it into the comments on the game's page."))
	v.add_child(note)
	var row = HBoxContainer.new()
	row.add_child(UI.button("Send", func():
		var st: Dictionary = sim.st
		var sc = sim.score() if sim.stakes() else {"total": "-"}
		var txt = "Fun: %s/5\n%s\n\n[%s, year %d, score %s, seed %d, %s]" % [str(fun.v) if fun.v > 0 else "?", te.text.strip_edges(), sim.role_title(), int(st.year), str(sc.total), int(st.seed), "web" if OS.has_feature("web") else OS.get_name()]
		DisplayServer.clipboard_set(txt)
		var f = FileAccess.open("user://feedback.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://feedback.txt") else FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_string(txt + "\n\n----\n\n")
		if FEEDBACK_URL != "":
			OS.shell_open(FEEDBACK_URL)
		_close_modal()
		_toast("Thanks! Your feedback is copied, ready to paste.")))
	row.add_child(UI.button("Not now", _close_modal))
	v.add_child(row)
	_modal(v, 600)


## Ask once, gently, after 20 minutes of play (only in the browser playtest build).
func _feedback_tick(dt: float) -> void:
	if asked_feedback or not OS.has_feature("web"):
		return
	play_secs += dt
	if play_secs > 1200.0 and not _modal_open():
		asked_feedback = true
		_feedback_dialog()


# ---------------------------------------------------------------- undo
## Cheap undo for choices made this year: lines, funding, sliders, allowed tools.
## Each step is a snapshot of the game; the stack clears when a year is played.
var undo_stack = []
var undo_btn: Button


func _undo_push(label: String) -> void:
	undo_stack.append({"label": label, "s": JSON.stringify(sim.save_data())})
	if undo_stack.size() > 15:
		undo_stack.pop_front()
	_undo_ui()


func _undo() -> void:
	if undo_stack.is_empty() or stepping:
		return
	var u = undo_stack.pop_back()
	sim.load_data(JSON.parse_string(u.s))
	_save()
	render()
	_toast("↶ Undid: %s" % u.label)
	_undo_ui()


func _undo_clear() -> void:
	undo_stack.clear()
	_undo_ui()


func _undo_ui() -> void:
	if undo_btn == null:
		return
	undo_btn.disabled = undo_stack.is_empty()
	undo_btn.text = "↶ Undo" if undo_stack.is_empty() else "↶ Undo: %s" % String(undo_stack[-1].label).left(24)


# ---------------------------------------------------------------- photo mode
## P hides the interface so the city fills the screen. [ and ] move the sun,
## T toggles the miniature blur, F12 saves a picture.
var photo = false
var layout_root: Control
var photo_hidden = []
var photo_hint: Label


func _photo_mode(on: bool) -> void:
	if on == photo:
		return
	if on and not city3d.visible:
		await _toggle_3d()
	photo = on
	if on:
		photo_hidden = [layout_root.get_child(0), layout_root.get_child(1), tabs]
		for c in mapwrap.get_children():
			if c != city3d and c != map and c is Control and c.visible:
				photo_hidden.append(c)
		for c in photo_hidden:
			c.visible = false
		city3d.daynight = true
		photo_hint = UI.label("📷 Photo mode · drag and scroll to frame · [ ] time of day · T blur · F12 save · P to leave", 13, Color(1, 1, 1, .75))
		photo_hint.position = Vector2(14, 10)
		mapwrap.add_child(photo_hint)
		var tw = create_tween()
		tw.tween_interval(4.0)
		tw.tween_property(photo_hint, "modulate:a", 0.0, 1.0)
	else:
		for c in photo_hidden:
			if is_instance_valid(c):
				c.visible = true
		photo_hidden = []
		if photo_hint and is_instance_valid(photo_hint):
			photo_hint.queue_free()
		city3d.daynight = _settings().daynight


func _save_screenshot() -> void:
	if OS.has_feature("web"):
		_toast("Use your browser's screenshot tool to save a picture.")
		return
	var img = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var name = "user://screenshots/rails-or-roads-%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(name)
	_toast("📷 Saved %s" % ProjectSettings.globalize_path(name))


func _seen_welcome() -> void:
	var f = FileAccess.open("user://seen-welcome", FileAccess.WRITE)
	if f:
		f.store_string("1")


## Start the draw tool on a busway, with a short hint, for the first win.
func _first_line() -> void:
	if draft_line == null:
		_draw_toggle()
	if draft_line != null:
		draft_line.type = "brt"
		_draw_panel()
	_banner("Click 3 to 6 stops along a busy street, then press Build.")


func _new_game_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("New game", 24))
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_child(UI.label("Play as", 14, UI.INK, true))
	var roles = [[{"kind": "chief"}, "🚦 Chief of the Transportation Authority (classic)"], [{"kind": "premier"}, "🏛️ Premier of Ontario"]]
	for id in sim.MAIN_CITIES:
		for ci in sim.CITIES.size():
			if sim.CITIES[ci].id == id:
				roles.append([{"kind": "mayor", "city": ci}, "🏙️ Mayor of " + sim.CITIES[ci].name.replace("City of ", "")])
	for ci in sim.CITIES.size():
		if not (sim.CITIES[ci].id in sim.MAIN_CITIES):
			roles.append([{"kind": "mayor", "city": ci}, "⭐ Challenge: Mayor of " + sim.CITIES[ci].name])
	var role_btn = OptionButton.new()
	for r in roles:
		role_btn.add_item(r[1])
	g.add_child(role_btn)
	g.add_child(UI.label("Seed (same seed = same weather, events and elections)", 14, UI.INK, true))
	var seed_box = SpinBox.new()
	seed_box.min_value = 1
	seed_box.max_value = 99999
	seed_box.value = randi_range(1, 9999)
	g.add_child(seed_box)
	g.add_child(UI.label("Scenario", 14))
	var scn = OptionButton.new()
	var scn_keys = sim.SCN.keys()
	for k in scn_keys:
		scn.add_item(sim.SCN[k].label)
	g.add_child(scn)
	g.add_child(UI.label("Starting point", 14))
	var wi = OptionButton.new()
	var wi_keys: Array = sim.WHATIF.keys()
	for k in wi_keys:
		wi.add_item(sim.WHATIF[k].label)
	g.add_child(wi)
	g.add_child(UI.label("Game length", 14))
	var yrs = OptionButton.new()
	var lens = [[24, true, "One career: 24 years, to 2050 (you can lose)"], [50, true, "Long career: 50 years (you can lose)"], [100, false, "Sandbox: 100 years, no goals, can't lose"]]
	for ln in lens:
		yrs.add_item(ln[2])
	g.add_child(yrs)
	v.add_child(g)
	var desc = UI.note(sim.SCN[scn_keys[0]].desc)
	v.add_child(desc)
	scn.item_selected.connect(func(i): desc.text = sim.SCN[scn_keys[i]].desc)
	var h = HBoxContainer.new()
	h.add_child(UI.button("Same seed as now", func(): seed_box.value = sim.st.seed))
	h.add_child(UI.button("Start", func():
		var rl: Dictionary = roles[role_btn.selected][0].duplicate()
		rl.stakes = lens[yrs.selected][1]
		sim.newGame(int(seed_box.value), 2026 + int(lens[yrs.selected][0]), {"scn": scn_keys[scn.selected], "wi": wi_keys[wi.selected], "role": rl})
		_clear_rollback()
		_undo_clear()
		_close_modal()
		_save()
		set_speed(0)
		render()
		if rl.stakes:
			_welcome()))
	h.add_child(UI.button("Cancel", _close_modal))
	v.add_child(h)
	_modal(v, 600)


# ================================================================ end of game
func _save_run() -> void:
	var st: Dictionary = sim.st
	var runs = _runs()
	var avg: float = st.get("splitSum", 0.0) / maxf(1, st.get("splitN", 0))
	var kind = "Transit-heavy" if avg >= 65 else ("Roads-heavy" if avg <= 35 else "Mixed")
	var label = "%s (%d%% transit) · seed %d · %d–%d" % [kind, roundi(avg), st.seed, st.hist[0].y, st.year]
	var keep = ["y", "gdp", "gdpPC", "pop", "avgT", "share", "tti", "co2", "farm", "debt", "appr", "rides", "delayCost", "act", "ev", "hhCost", "homePrice", "deaths", "carFreeT", "freightCost", "bikeKm", "hhCar", "hhTransit", "hhTax", "hhHours", "cars", "carFreeCost", "lowCarCost", "crashHH", "unmet", "leavers", "wetland", "pearson", "polDeaths", "actLives", "displaced", "imm"]
	var hist = []
	for h in st.hist:
		var o = {}
		for k in keep:
			if h.has(k):
				o[k] = h[k]
		hist.append(o)
	runs.push_front({"label": label, "seed": st.seed, "hist": hist})
	runs = runs.slice(0, 6)
	var f = FileAccess.open(RUNS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(runs))


const OUTCOME := [
	["Daily life"], ["Average one-way commute", "avgT", -1, "min1"], ["Hours commuting per household per year", "hhHours", -1, "int"], ["Rush-hour delay on roads", "tti", -1, "tti"],
	["Commute by transit only (car-free)", "carFreeT", -1, "min1"], ["Trips by transit", "share", 1, "pct1"], ["Trips on foot or by bike", "act", 1, "pct1"],
	["Money (2026 dollars, per household per year)"], ["Cars owned", "cars", -1, "dec2"], ["Car costs: buying, insurance, fuel, parking, tolls", "hhCar", -1, "usd"], ["Transit fares", "hhTransit", -1, "usd"],
	["Transportation taxes", "hhTax", -1, "usd"], ["Total transportation cost", "hhCost", -1, "usd"], ["Average home price", "homePrice", -1, "musd"],
	["Equity (household earning $45k)"], ["Car-free: transit passes + bike", "carFreeCost", -1, "usdinc"], ["One cheap used car", "lowCarCost", -1, "usdinc"],
	["Health"], ["Early deaths from traffic air pollution", "polDeaths", -1, "peryr"], ["Lives saved by more walking and cycling", "actLives", 1, "peryr"], ["People priced out near new stations", "displaced", -1, "kppl"],
	["Region"], ["Population", "pop", 1, "mppl"], ["Road deaths per year", "deaths", -1, "int"], ["Crash cost per household", "crashHH", -1, "usd"], ["Transport CO₂", "co2", -1, "mt"],
	["Farmland paved", "farm", -1, "km2"], ["Wetlands lost", "wetland", -1, "km2"], ["Pearson passengers", "pearson", 1, "pax"], ["Congestion cost (people)", "delayCost", -1, "bn"],
	["Freight delay cost", "freightCost", -1, "bn"], ["Authority debt", "debt", -1, "bn"], ["People who moved away", "leavers", -1, "kppl"]]


func _fmt(kind: String, v: float) -> String:
	match kind:
		"min1": return JS.fixed_str(v, 1) + " min"
		"int": return UI.thousands(v)
		"tti": return "+%d%%" % roundi((v - 1) * 100)
		"pct1": return JS.fixed_str(v * 100, 1) + "%"
		"dec2": return JS.fixed_str(v, 2)
		"usd": return UI.dollars(v)
		"musd": return "$%sM" % JS.fixed_str(v, 2)
		"usdinc": return "%s (%d%% of income)" % [UI.dollars(v), roundi(v / 450.0)]
		"peryr": return "%d/yr" % roundi(v)
		"kppl": return "%dk" % roundi(v * 1000)
		"mppl": return JS.fixed_str(v, 2) + "M"
		"mt": return JS.fixed_str(v, 1) + " Mt"
		"km2": return "%d km²" % roundi(v)
		"pax": return "%dM/yr" % roundi(v)
		"bn": return "$%sB" % JS.fixed_str(v, 1)
	return str(v)


func _report() -> void:
	var st: Dictionary = sim.st
	var h: Dictionary = st.hist[-1]
	var h0: Dictionary = st.hist[0]
	var runs = _runs()
	# compare with the most recent finished game of a different kind, else the previous one
	var other = null
	var mine_label = ""
	if runs.size() and st.over:
		mine_label = runs[0].label
	var start = 1 if st.over else 0
	for i in range(start, runs.size()):
		if runs[i].label.split(" ")[0] != mine_label.split(" ")[0] and runs[i].hist.size() == st.hist.size():
			other = runs[i]
			break
	if other == null and runs.size() > start:
		other = runs[start]
	var oh = other.hist[-1] if other else null
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	if sim.stakes() and st.over:
		var sc = sim.score()
		var why = {"lost": "The voters sent you home in %d." % st.year, "broke": "The books collapsed in %d and the province took over." % st.year, "fired": "The Premier let you go in %d." % st.year}.get(st.get("overWhy", ""), "You served your full term, to %d." % st.year)
		var met = sim.goals().filter(func(gl): return gl.met).size()
		v.add_child(UI.heading("⭐ Final score %d / 1000 · %s" % [sc.total, "★".repeat(met) + "☆".repeat(3 - met)], 28))
		v.add_child(UI.label("%s Goals met: %d of 3." % [why, met], 16, UI.INK, true))
	v.add_child(UI.heading("%d: what it meant for the average person" % st.year, 26))
	var avg: float = st.get("splitSum", 0.0) / maxf(1, st.get("splitN", 0))
	var lines = ["On average you sent %d%% of regional capital to transit." % roundi(avg)]
	lines.append(("The average commute fell by %s minutes." % JS.fixed_str(h0.avgT - h.avgT, 1)) if h.avgT < h0.avgT else ("The average commute grew by %s minutes." % JS.fixed_str(h.avgT - h0.avgT, 1)))
	lines.append(("A typical household spends %s less a year on getting around." % UI.dollars(h0.hhCost - h.hhCost)) if h.hhCost < h0.hhCost else ("A typical household spends %s more a year on getting around." % UI.dollars(h.hhCost - h0.hhCost)))
	if oh:
		lines.append("Compared with \"%s\": commute %s by %s min, household cost %s by %s, %d %s road deaths a year." % [other.label, "shorter" if h.avgT < oh.avgT else "longer", JS.fixed_str(absf(h.avgT - oh.avgT), 1), "lower" if h.hhCost < oh.hhCost else "higher", UI.dollars(absf(h.hhCost - oh.hhCost)), roundi(absf(h.deaths - oh.deaths)), "fewer" if h.deaths < oh.deaths else "more"])
	v.add_child(UI.label(" ".join(PackedStringArray(lines)), 15, UI.INK, true))
	var sc = ScrollContainer.new()
	sc.custom_minimum_size.y = 420
	var g = GridContainer.new()
	g.columns = 4 if oh else 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	g.add_child(UI.label("", 13))
	g.add_child(UI.label("2026", 13, UI.MUT))
	g.add_child(UI.label(str(st.year), 13, UI.MUT))
	if oh:
		g.add_child(UI.label(other.label.split(" ·")[0], 13, UI.MUT))
	for r in OUTCOME:
		if r.size() == 1:
			var t = UI.label(r[0], 15, UI.INK)
			g.add_child(t)
			for k in g.columns - 1:
				g.add_child(UI.label("", 13))
			continue
		var key: String = r[1]
		var nm = UI.label(r[0], 14, UI.MUT, true)
		nm.custom_minimum_size.x = 260
		g.add_child(nm)
		g.add_child(UI.label(_fmt(r[3], h0[key]) if h0.has(key) else "", 14))
		var cur = UI.label(_fmt(r[3], h[key]) if h.has(key) else "", 14)
		if oh and h.has(key) and oh.has(key):
			var diff: float = h[key] - oh[key]
			if absf(diff) / (absf(oh[key]) + 1e-9) >= .02:
				cur.add_theme_color_override("font_color", UI.GOOD if diff * r[2] > 0 else UI.BAD)
		g.add_child(cur)
		if oh:
			g.add_child(UI.label(_fmt(r[3], oh[key]) if oh.has(key) else "", 14))
	sc.add_child(g)
	v.add_child(sc)
	v.add_child(UI.note(("Green and red compare this game with the other one." if oh else "Play the same seed again with a different plan to see the two side by side.") + " Every finished game is kept in Trends."))
	var hb = HBoxContainer.new()
	hb.add_child(UI.button("Replay same seed", func():
		sim.newGame(int(st.seed), int(st.horizon), {"scn": st.get("scn", "free"), "wi": st.get("whatIf", "today")})
		_close_modal()
		_save()
		render()))
	hb.add_child(UI.button("New game…", _new_game_dialog))
	hb.add_child(UI.button("Look around", _close_modal))
	v.add_child(hb)
	_modal(v, 820)


# ================================================================ v6: prefs
func _prefs() -> Dictionary:
	if not FileAccess.file_exists(PREFS_PATH):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(PREFS_PATH))
	return d if d is Dictionary else {}


func _pref_set(k: String, v) -> void:
	var d = _prefs()
	d[k] = v
	var f = FileAccess.open(PREFS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


# ================================================================ v6: draw your own line
func _draw_toggle() -> void:
	if draft_line != null:
		_draw_cancel()
		return
	var n = 0
	for g in sim.st.gen:
		if g.p.get("custom"):
			n += 1
	draft_line = {"type": "subway", "pts": [], "names": [], "name": "", "color": sim.LCOLS[n % sim.LCOLS.size()], "fc": null}
	draw_btn.set_pressed_no_signal(true)
	set_speed(0)
	map.world.draft = draft_line
	_draw_panel()
	_refresh_maps()


func _draw_cancel() -> void:
	draft_line = null
	map.world.draft = null
	if draw_panel:
		draw_panel.queue_free()
		draw_panel = null
	draw_btn.set_pressed_no_signal(false)
	_refresh_maps()


func _on_map_click(w: Vector2, _sp: Vector2) -> void:
	if draft_line == null or sim.st.over:
		return
	var s: Dictionary = city3d.snap(w) if city3d.visible else map.world.snap(w)
	draft_line.pts.append(s.ll)
	draft_line.names.append(s.n)
	_draw_update()


func _draw_undo() -> void:
	if draft_line.pts.size():
		draft_line.pts.pop_back()
		draft_line.names.pop_back()
	_draw_update()


func _draw_update() -> void:
	draft_line.fc = sim.forecastLine(draft_line.type, draft_line.pts) if draft_line.pts.size() >= 2 else null
	_draw_panel()
	_refresh_maps()


func _auto_name() -> String:
	if draft_line.pts.size() < 2:
		return ""
	var a: String = sim.ZD[sim.nearest(draft_line.pts[0])].name.split(" ")[0].split(",")[0].split("&")[0]
	var b: String = sim.ZD[sim.nearest(draft_line.pts[-1])].name.split(" ")[0].split(",")[0].split("&")[0]
	var n = 7
	for g in sim.st.gen:
		if g.p.get("custom"):
			n += 1
	return "Line %d %s" % [n, a] if a == b else "Line %d %s–%s" % [n, a, b]


func _draw_panel() -> void:
	if draw_panel:
		draw_panel.queue_free()
	draw_panel = PanelContainer.new()
	draw_panel.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .95)))
	draw_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	draw_panel.position = Vector2(mapwrap.size.x - 372, 60)
	draw_panel.custom_minimum_size.x = 360
	mapwrap.add_child(draw_panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	draw_panel.add_child(v)
	var hd = HBoxContainer.new()
	var t = UI.heading("✏️ Draw a line", 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(t)
	hd.add_child(UI.button("✕", _draw_cancel))
	v.add_child(hd)
	var types = HFlowContainer.new()
	for k in sim.LKIND:
		var b = UI.button(sim.LKIND[k].n, func(): draft_line.type = k; _draw_update())
		b.toggle_mode = true
		b.set_pressed_no_signal(draft_line.type == k)
		types.add_child(b)
	v.add_child(types)
	if draft_line.pts.size() < 2:
		v.add_child(UI.note("Click the map to place stations, in order. Clicking near an existing station makes it a transfer point. Zoom in for precision. Esc cancels, Ctrl+Z undoes."))
	else:
		var c = sim.customCost(draft_line.type, draft_line.pts)
		var f = draft_line.fc
		var g = GridContainer.new()
		g.columns = 2
		var riders: int = f.perDay if f else 0
		var rows = [["Length", "%s km" % JS.fixed_str(c.L, 1)], ["Stations", str(draft_line.pts.size())], ["Cost", sim.B(c.cost)], ["Build time", "%d+ years" % c.yrs], ["Riders", "%sk a day" % JS.fixed_str(riders / 1000.0, 0 if riders >= 10000 else 1)]]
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
		var txt = ""
		if f and f.newTrips:
			txt += "About %sk of those are new transit trips. " % JS.fixed_str(f.newTrips / 1000.0, 1 if f.newTrips < 10000 else 0)
		if f:
			var zs = []
			for i in f.zones:
				zs.append(sim.zn(i))
			txt += "Serves %s. " % ", ".join(zs)
		var tr = []
		for n in draft_line.names:
			if n != "" and not tr.has(n):
				tr.append(n)
		if tr.size():
			txt += "Transfers at %s." % ", ".join(tr.slice(0, 4))
		v.add_child(UI.note(txt))
		var name_box = LineEdit.new()
		name_box.placeholder_text = _auto_name()
		name_box.text = draft_line.name
		name_box.max_length = 40
		name_box.text_changed.connect(func(tx): draft_line.name = tx)
		v.add_child(name_box)
	var cols = HBoxContainer.new()
	for cl in sim.LCOLS:
		var sw = Button.new()
		sw.custom_minimum_size = Vector2(26, 26)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(cl)
		sb.set_corner_radius_all(13)
		if draft_line.color == cl:
			sb.border_color = UI.INK
			sb.set_border_width_all(3)
		for st_name in ["normal", "hover", "pressed"]:
			sw.add_theme_stylebox_override(st_name, sb)
		sw.pressed.connect(func(): draft_line.color = cl; _draw_panel(); _refresh_maps())
		cols.add_child(sw)
	v.add_child(cols)
	var btns = HBoxContainer.new()
	var u = UI.button("Undo", _draw_undo)
	u.disabled = draft_line.pts.is_empty()
	btns.add_child(u)
	var pr = UI.button("Save as proposal", func(): _draw_finish(false))
	pr.disabled = draft_line.pts.size() < 2
	btns.add_child(pr)
	var bd = UI.button("Start building", func(): _draw_finish(true))
	bd.disabled = draft_line.pts.size() < 2
	btns.add_child(bd)
	v.add_child(btns)


func _draw_finish(build: bool) -> void:
	var name: String = (draft_line.name if draft_line.name != "" else _auto_name()).strip_edges()
	_undo_push(name)
	var id = sim.addCustomLine(draft_line.type, draft_line.pts, name, draft_line.color, build)
	sim.v6Ensure()
	if draft_line.fc:
		sim.st.v6.fc[id] = draft_line.fc.perDay
	var ok: bool = build and sim.st.proj[id].status != "proposed"
	_draw_cancel()
	_toast("%s — %s" % [name, "Construction starts." if ok else "Saved to Projects as a proposal."])
	_save()
	render()


# ================================================================ v6: challenges
func _chal_card(v: VBoxContainer) -> void:
	sim.v6Ensure()
	var C = sim.st.v6.chal
	var stars: Dictionary = _prefs().get("stars", {})
	if C:
		var d = sim.chalById(C.id)
		var sec = UI.section("%s Challenge: %s" % [d[1], d[2]])
		sec.add_child(UI.label(d[3], 14, UI.INK, true))
		var s: String
		if C.get("done"):
			s = ("★".repeat(C.stars) + "☆".repeat(3 - C.stars) + " · done in %d" % C.done) if C.stars else "Failed"
		else:
			s = "%d years left · 2 stars if done by %d, 3 stars with approval of 55%% or more" % [d[4] - sim.st.year, d[4] - 5]
		sec.add_child(UI.note(s))
		v.add_child(UI.card(sec))
		return
	if sim.st.year > 2027:
		return
	var sec = UI.section("⭐ Take a challenge")
	sec.add_child(UI.note("Optional. Pick one now and earn up to three stars. Your best stars are kept on this computer."))
	var g = HFlowContainer.new()
	for x in sim.CHAL:
		var best: int = int(stars.get(x[0], 0))
		var b = UI.button("%s %s%s" % [x[1], x[2], (" " + "★".repeat(best)) if best else ""], func(): sim.pickChallenge(x[0]); _save(); render_pane())
		b.tooltip_text = "%s by %d" % [x[3], x[4]]
		g.add_child(b)
	sec.add_child(g)
	v.add_child(UI.card(sec))


func _chal_notify() -> void:
	sim.v6Ensure()
	var C = sim.st.v6.chal
	if C and C.get("toast"):
		C.toast = 0
		var d = sim.chalById(C.id)
		var stars: Dictionary = _prefs().get("stars", {})
		if int(stars.get(C.id, 0)) < C.stars:
			stars[C.id] = C.stars
			_pref_set("stars", stars)
		_toast("%s Challenge complete — %s" % ["⭐".repeat(C.stars), d[2]])
		audio.play("chime")


# ================================================================ v6: newspaper
const TEAMS := [["Leafs", "lose in the first round again, and fans say next year is the year"], ["Raptors", "win a thriller at the buzzer"], ["Blue Jays", "sell out the dome for a playoff run"], ["TFC", "draw at home in the rain"], ["Argos", "win the Grey Cup and hold a parade"], ["Leafs", "actually win a playoff round, and the city loses its mind"]]
const CLASSIFIEDS := ["FOR RENT: parking spot near Union. $450/month. Serious inquiries only.", "LOST: one Presto card, sentimental value.", "WANTED: roommate who does not mind the streetcar bell at 5 AM.", "FOR SALE: winter tires, used once (the city plowed that year).", "FREE: couch on the curb. You will need a truck. Good luck.", "SEEKING: anyone who has seen the 501 on time."]


func _paper_auto() -> void:
	sim.v6Ensure()
	var y: int = sim.st.year
	if sim.st.v6.paperY == y or _prefs().get("paper_off", false) or sim.st.over or _modal_open():
		return
	var op = false
	for id in sim.st.get("justOpened", []):
		if sim.PI.has(id) and sim.PI[id].get("line"):
			op = true
	if y > 2026 and (y % 5 == 0 or op):
		set_speed(0)
		_paper()


static func _split_lead(s: String) -> Array:
	var re = RegEx.create_from_string("^(.+?[.!?])\\s+(.*)$")
	var m = re.search(s)
	return [m.get_string(1), m.get_string(2)] if m else [s, ""]


static func _news_pri(t: String) -> int:
	var tl = t.to_lower()
	for pr in [[5, "(opens|open\\b|ribbon)"], [4, "(strike|blackout|flood|derail|stabbing|failure)"], [3, "(elect|premier|mayor|wins)"], [2, "(challenge|ambition|chose)"]]:
		if RegEx.create_from_string(pr[1]).search(tl):
			return pr[0]
	return 1


func _paper() -> void:
	var st: Dictionary = sim.st
	if st.hist.is_empty():
		return
	sim.v6Ensure()
	var y: int = st.year
	var r = sim.Rg([st.seed, "paper", y])
	var h: Dictionary = st.hist[-1]
	var p: Dictionary = st.hist[-2] if st.hist.size() > 1 else h
	var ny = []
	for n in st.news:
		if n.y == y:
			ny.append(n.txt)
	var sorted = JS.sort_by(ny, func(a, b): return _news_pri(b) - _news_pri(a))
	var lead: String = sorted[0] if sorted.size() else "A quiet year on the roads and rails"
	var hl = _split_lead(lead)
	var ag = null
	for a in st.agents:
		if a.log.size() and a.log[0].y == y:
			ag = a
			break
	if ag == null and st.agents.size():
		ag = st.agents[int(floor(r.n() * st.agents.size()))]
	var tm: Array = TEAMS[int(floor(r.n() * TEAMS.size()))]
	var cl: String = CLASSIFIEDS[int(floor(r.n() * CLASSIFIEDS.size()))]
	var paper_bg = Color("#f4efe1")
	var ink = Color("#1d1a16")
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var mt = HBoxContainer.new()
	for s in ["Vol. %d" % (y - 2025), str(y), "$" + JS.fixed_str(2.5 + (y - 2026) * .06, 2)]:
		var l = UI.label(s, 12, ink)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mt.add_child(l)
	v.add_child(mt)
	var mast = UI.label("The Horseshoe Herald", 40, ink)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mast)
	var sub = UI.label("Toronto · Hamilton · Barrie · Waterloo · Niagara · Durham · Peterborough", 12, ink)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(UI.hsep())
	v.add_child(UI.label(String(hl[0]).trim_suffix("."), 28, ink, true))
	if hl[1] != "":
		v.add_child(UI.label(hl[1], 15, Color("#4a443b"), true))
	v.add_child(UI.hsep())
	var cols = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	var c1 = VBoxContainer.new()
	c1.add_child(UI.label("ALSO THIS YEAR", 12, ink))
	var also = sorted.slice(1, 5)
	if also.is_empty():
		c1.add_child(UI.label("Commuters commuted. Nothing else of note.", 13, ink, true))
	for t in also:
		c1.add_child(UI.label(_split_lead(t)[0], 13, ink, true))
	var c2 = VBoxContainer.new()
	c2.add_child(UI.label("BY THE NUMBERS", 12, ink))
	var dd = func(a: float, b: float, f: Callable, good_up: bool) -> Array:
		var x = a - b
		return ["%s %s%s" % [f.call(a), "▲" if x >= 0 else "▼", f.call(absf(x))], UI.GOOD if (x > 0) == good_up else UI.BAD]
	var nums = [["People", dd.call(h.pop, p.pop, func(q): return JS.fixed_str(q, 2) + "M", true)], ["Transit share", dd.call(h.share * 100, p.share * 100, func(q): return JS.fixed_str(q, 1) + "%", true)],
		["Rush-hour delay", dd.call((h.tti - 1) * 100, (p.tti - 1) * 100, func(q): return str(JS.jround(q)) + "%", false)], ["Commute", dd.call(h.avgT, p.avgT, func(q): return JS.fixed_str(q, 1) + "m", false)],
		["Debt", [sim.B(h.debt), ink]], ["Approval", ["%d%%" % JS.jround(h.appr), ink]]]
	var g = GridContainer.new()
	g.columns = 2
	for nrow in nums:
		var a = UI.label(nrow[0], 13, ink)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(a)
		g.add_child(UI.label(nrow[1][0], 13, nrow[1][1]))
	c2.add_child(g)
	var c3 = VBoxContainer.new()
	c3.add_child(UI.label("LETTERS", 12, ink))
	var letter = "I just want my bus to come on time."
	var who = "A reader, Toronto"
	if ag:
		if ag.log.size():
			letter = ag.log[0].txt
		who = "%s, %s" % [ag.n, sim.zn(ag.h) if ag.get("h") != null else "Toronto"]
	c3.add_child(UI.label("“%s”" % letter, 13, ink, true))
	c3.add_child(UI.label("— " + who, 12, Color("#4a443b"), true))
	c3.add_child(UI.label("SPORTS", 12, ink))
	c3.add_child(UI.label("The %s %s." % [tm[0], tm[1]], 13, ink, true))
	c3.add_child(UI.label("CLASSIFIEDS", 12, ink))
	c3.add_child(UI.label(cl, 12, ink, true))
	for c in [c1, c2, c3]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = 1.0
		cols.add_child(c)
	v.add_child(cols)
	v.add_child(UI.hsep())
	var foot = HBoxContainer.new()
	var auto = CheckBox.new()
	auto.text = "Deliver every five years and when lines open"
	auto.add_theme_color_override("font_color", ink)
	auto.button_pressed = not _prefs().get("paper_off", false)
	auto.toggled.connect(func(on): _pref_set("paper_off", not on))
	auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(auto)
	foot.add_child(UI.button("Back to work", _close_modal))
	v.add_child(foot)
	audio.play("paper")
	var panel = _modal(v, 820)
	var ps = UI.card_style(paper_bg)
	ps.set_content_margin_all(26)
	ps.shadow_color = Color(0, 0, 0, .3)
	ps.shadow_size = 20
	panel.add_theme_stylebox_override("panel", ps)
	st.v6.paperY = y


# ================================================================ 3D city view
func _toggle_3d() -> void:
	var on = not city3d.visible
	if on:
		if city3d.sim == null:
			city3d.setup(sim, map.world)
		if not city3d.built:
			_banner("Building the 3D city…")
		await get_tree().process_frame
		await get_tree().process_frame
		city3d.ensure_built()
		city3d.refresh()
		city3d.festival_update(int(sim.st.clock.day))
		# start over the spot the 2D map was showing
		var c: Vector2 = map.cam.position
		city3d.focus(c, clampf(700.0 / map.cam.zoom.x, 3, 900))
		city3d.grab_focus()
	city3d.visible = on
	map.visible = not on
	ride_btn.visible = on
	follow_btn.visible = on
	clock_btn.visible = on
	if not on:
		person_card.visible = false
	if on:
		city3d.set_quality(int(_settings().quality))
		city3d.daynight = _settings().daynight
		for k in sim.st.get("v7", {}).get("lm", []):
			city3d.add_landmark(k, false)
		city3d.set_draft(draft_line)


func _goto(lo: float, la: float, z2d: float, d3d: float) -> void:
	if city3d.visible:
		city3d.focus(map.world.P(lo, la), d3d)
	elif z2d <= 0:
		map.fit_region()
	else:
		map.fly_to(map.world.P(lo, la), z2d)


func _on_ride(n: String) -> void:
	if n != "":
		_banner("Riding along on %s. Click empty ground to stop." % n)


# ================================================================ settings
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const DEFAULTS := {"fullscreen": false, "window": 1, "ui_scale": 1.0, "master": .8, "music": .5, "effects": .8, "rollback": true, "quality": 2, "daynight": true, "start_3d": true}


func _settings() -> Dictionary:
	var s: Dictionary = DEFAULTS.duplicate()
	if OS.has_feature("web"):
		# browsers get one thread and a simpler renderer: start light
		s.quality = 0
		s.fullscreen = false
	s.merge(_prefs().get("settings", {}), true)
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
	get_tree().root.content_scale_factor = float(s.ui_scale)
	if OS.has_feature("web") and not _prefs().get("settings", {}).has("ui_scale"):
		# in a browser tab, shrink the interface to fit until the player picks a size
		var w = float(DisplayServer.window_get_size().x)
		if w > 100:
			get_tree().root.content_scale_factor = clampf(w / 1650.0, 0.66, 1.0)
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
		city3d.set_quality(i))
	qr.add_child(qo)
	v.add_child(qr)
	var dn = CheckBox.new()
	dn.text = "Day and night cycle in the 3D city"
	dn.button_pressed = s.daynight
	dn.toggled.connect(func(on):
		_set_setting("daynight", on)
		city3d.daynight = on)
	v.add_child(dn)
	var s3 = CheckBox.new()
	s3.text = "Start in the 3D city"
	s3.button_pressed = s.start_3d
	s3.toggled.connect(func(on): _set_setting("start_3d", on))
	v.add_child(s3)
	_setting_slider(v, "Text and panel size", "ui_scale", .75, 1.6, .05, func(x): return "%d%%" % roundi(x * 100))
	v.add_child(UI.hsep())
	v.add_child(UI.label("Sound", 16, UI.MUT))
	_setting_slider(v, "Overall volume", "master", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	_setting_slider(v, "Music", "music", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	_setting_slider(v, "Sound effects", "effects", 0, 1, .05, func(x): return "%d%%" % roundi(x * 100))
	v.add_child(UI.hsep())
	v.add_child(UI.label("Saving", 16, UI.MUT))
	var rb = CheckBox.new()
	rb.text = "Keep a copy of each of the last %d years so I can go back in time" % KEEP_ROLLBACK
	rb.button_pressed = s.rollback
	rb.toggled.connect(func(on): _set_setting("rollback", on))
	v.add_child(rb)
	var paper = CheckBox.new()
	paper.text = "Deliver the newspaper every five years and when lines open"
	paper.button_pressed = not _prefs().get("paper_off", false)
	paper.toggled.connect(func(on): _pref_set("paper_off", not on))
	v.add_child(paper)
	var row = HBoxContainer.new()
	row.add_child(UI.button("Open save folder", func(): OS.shell_open(ProjectSettings.globalize_path("user://"))))
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UI.button("Done", _close_modal))
	v.add_child(row)
	_modal(v, 560)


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


# ================================================================ save slots
func _slot_files() -> Array:
	var out = []
	var d = DirAccess.open(SAVES_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			var path: String = SAVES_DIR + "/" + f
			out.append({"name": f.trim_suffix(".json"), "path": path, "t": FileAccess.get_modified_time(path)})
	out.sort_custom(func(a, b): return a.t > b.t)
	return out


func _save_as_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Save game as", 22))
	var box = LineEdit.new()
	box.text = "%s %d" % [sim.SCN[sim.st.scn].label if sim.st.get("scn") and sim.SCN.has(sim.st.scn) else "Game", sim.st.year]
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
		DirAccess.make_dir_recursive_absolute(SAVES_DIR)
		sim.save_to("%s/%s.json" % [SAVES_DIR, n])
		_close_modal()
		_toast("Saved as “%s”." % n)
		audio.play("click")
	box.text_submitted.connect(func(_t): go.call())
	h.add_child(UI.button("Save", go))
	h.add_child(UI.button("Cancel", _close_modal))
	v.add_child(h)
	_modal(v, 480)
	box.grab_focus()
	box.select_all()


func _peek(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY or not d.has("st"):
		return {}
	var st: Dictionary = d.st
	var h: Dictionary = st.hist[-1] if st.get("hist", []).size() else {}
	return {"year": int(st.get("year", 0)), "seed": int(st.get("seed", 0)), "share": h.get("share", 0.0), "appr": h.get("appr", 0.0)}


func _load_path(path: String) -> void:
	if not sim.load_from(path):
		_toast("That save could not be read.")
		return
	_close_modal()
	set_speed(0)
	sel_zone = -1
	map.world.sel_zone = -1
	_save()
	render()
	_toast("Loaded %d." % sim.st.year)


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
		if f.y >= int(sim.st.year):
			continue
		var info = _peek(f.path)
		var row = HBoxContainer.new()
		var l = UI.label("Start of %d · %d%% transit · approval %d%%" % [f.y, roundi(info.get("share", 0.0) * 100), roundi(info.get("appr", 0.0))], 14)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UI.button("Go back", func(): _load_path(f.path)))
		list.add_child(row)
	v.add_child(UI.button("Close", _close_modal))
	_modal(v, 600)


func _refresh_maps() -> void:
	map.world.refresh()
	if city3d and city3d.built:
		city3d.refresh_overlay()
		city3d.set_draft(draft_line)


# ================================================================ city-builder loop
## Runs after every simulated year: ribbon cuttings, milestones, advisors, growth.
func _after_year() -> void:
	var st: Dictionary = sim.st
	if not st.has("v7"):
		st.v7 = {"ms": {}, "tier": 0, "lm": []}
	var opened = []
	for id in st.get("justOpened", []):
		if sim.LINE_BY_PROJ.has(id):
			opened.append(id)
	var before: Dictionary = city3d.pol_seen.duplicate()
	city3d.policy_update()
	_street_news(before, city3d.pol_seen)
	if city3d.visible:
		city3d.growth_update(true)
		if opened.size():
			var l: Dictionary = sim.LINE_BY_PROJ[opened[0]]
			city3d.celebrate_line(l)
			_banner("🎉 %s opens! Riders are lining up." % l.name)
			# a few seconds later, ride along with one of the first riders
			var tw = create_tween()
			tw.tween_interval(6.0)
			tw.tween_callback(_meet_rider.bind(l.name))
	_check_milestones()
	_advisor_alerts()


func _meet_rider(line_name: String) -> void:
	if city3d.visible and city3d.meet_first_rider(line_name):
		_toast("👤 Meet one of the first riders on %s." % line_name)


## Tell the player what this year's decisions look like on the street, in plain words.
func _street_news(a: Dictionary, b: Dictionary) -> void:
	if a.is_empty() or b.is_empty():
		return
	var lines = []
	if b.cordon > 0 and a.cordon <= 0:
		lines.append("🚦 The downtown charge starts: orange gantries at the edge of downtown, and fewer people drive in.")
	elif b.cordon <= 0 and a.cordon > 0:
		lines.append("🚦 The downtown charge is gone: the gantries came down and more people drive downtown again.")
	elif absf(b.cordon - a.cordon) >= 1:
		lines.append("🚦 Downtown charge now $%d a day: %s cars in the core." % [roundi(b.cordon), "fewer" if b.cordon > a.cordon else "more"])
	if b.toll > 0 and a.toll <= 0:
		lines.append("🛣 Highway tolls start: blue gantries over the 400-series highways. Long trips shift to GO trains.")
	elif b.toll <= 0 and a.toll > 0:
		lines.append("🛣 Highway tolls are gone: the gantries came down and the highways fill up again.")
	if b.lanes > a.lanes:
		lines.append("🚌 New red bus lanes on %d routes: buses there run faster." % (b.lanes - a.lanes))
	var h: Array = sim.st.get("hist", [])
	if h.size() >= 2:
		var s0 = float(h[-2].get("share", 0.0))
		var s1 = float(h[-1].get("share", 0.0))
		if absf(s1 - s0) >= .01:
			lines.append("🚆 %s of trips are on transit now (was %s): you'll see %s on platforms and buses." % [_pct(s1), _pct(s0), "more people" if s1 > s0 else "fewer people"])
	for t in lines:
		_toast(t)


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _check_milestones() -> void:
	var st: Dictionary = sim.st
	var V7: Dictionary = st.v7
	for m in ADV.MILESTONES:
		if V7.ms.has(m[0]):
			continue
		if ADV.ms_met(sim, m):
			V7.ms[m[0]] = st.year
			st.debt = maxf(0, st.debt - m[4])
			_toast("🏅 Milestone: %s. Ottawa sends a $%sB grant." % [m[1], JS.fixed_str(m[4], 1)])
			sim.news("Milestone reached: %s. A $%sB federal grant follows." % [m[1], JS.fixed_str(m[4], 1)])
			audio.play("chime")
	var t = ADV.tier_of(st.hist[-1].share)
	while int(V7.tier) < t:
		V7.tier = int(V7.tier) + 1
		var T: Array = ADV.TIERS[V7.tier]
		st.debt = maxf(0, st.debt - T[3])
		if T[2] != "" and not V7.lm.has(T[2]):
			V7.lm.append(T[2])
			if city3d.built:
				city3d.add_landmark(T[2], city3d.visible)
				if city3d.visible:
					city3d.focus(map.world.P(city3d.LANDMARK_SPOTS[T[2]].x, city3d.LANDMARK_SPOTS[T[2]].y), 14)
		sim.news("The region is now a %s! A new landmark rises downtown." % T[1])
		_banner("🏙️ Your region is now a %s! A new landmark is going up, and a $%sB grant arrives." % [T[1], JS.fixed_str(T[3], 1)])
		audio.play("fanfare")


func _advisor_alerts() -> void:
	for a in ADV.advise(sim):
		if a[2] >= 3 and not last_urgent.has(a[0]):
			var c: Array = ADV.CAST[a[0]]
			_toast("%s %s: %s" % [c[0], c[1].split(",")[0], a[1]])
		if a[2] >= 3:
			last_urgent[a[0]] = true
		else:
			last_urgent.erase(a[0])


func _advisors_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.heading("Your advisors", 24))
	var st: Dictionary = sim.st
	var V7: Dictionary = st.get("v7", {"tier": 0, "ms": {}})
	var T: Array = ADV.TIERS[int(V7.get("tier", 0))]
	var nxt = ADV.TIERS[mini(int(V7.get("tier", 0)) + 1, ADV.TIERS.size() - 1)]
	v.add_child(UI.label("Region rank: %s%s" % [T[1], "" if nxt == T else " · next: %s at %d%% transit share (now %s%%)" % [nxt[1], roundi(nxt[0] * 100), JS.fixed_str(st.hist[-1].share * 100, 1)]], 15, UI.BLUE, true))
	for a in ADV.advise(sim):
		var c: Array = ADV.CAST[a[0]]
		var h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var face = UI.label(c[0], 34)
		h.add_child(face)
		var tv = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm = UI.label(c[1], 13, [UI.MUT, UI.MUT, UI.WARN, UI.BAD][int(a[2])])
		tv.add_child(nm)
		tv.add_child(UI.label(a[1], 15, UI.INK, true))
		h.add_child(tv)
		v.add_child(UI.card(h, UI.SOFT))
	var ms = UI.section("Milestones")
	var g = GridContainer.new()
	g.columns = 2
	for m in ADV.MILESTONES:
		var done = V7.get("ms", {}).has(m[0])
		g.add_child(UI.label(("✅ " if done else "⬜ ") + m[1], 14, UI.INK if done else UI.MUT))
		g.add_child(UI.label(("reached %d" % int(V7.ms[m[0]])) if done else "+$%sB grant" % JS.fixed_str(m[4], 1), 13, UI.MUT))
	ms.add_child(g)
	v.add_child(ms)
	v.add_child(UI.button("Back to the city", _close_modal))
	_modal(v, 640)


const CHATTER := {
	"car": ["Stuck on the 401 again. Forty minutes to go six kilometres.", "Gas went up again. Thinking about the train.", "Found parking downtown! Only $28.", "Highway's moving today, for once."],
	"transit": ["The new line saves me 15 minutes each way!", "Packed train again this morning.", "Reading a whole book a week on the GO.", "Bus came on time. Small miracles."],
	"walk": ["Walked to the bakery and the library this morning.", "The new sidewalks are great.", "Love being able to walk to school."],
	"bike": ["Protected bike lanes all the way to work now!", "Biked past a two-kilometre traffic jam.", "Need more bike parking at the station."],
	"wfh": ["Working from home, the café downstairs knows my order.", "Three days at home, two downtown."],
	"none": ["Took the grandkids to the museum on the subway.", "Wheel-Trans was right on time today."],
}


func _chatter() -> void:
	var ag: Array = sim.st.agents
	if ag.is_empty():
		return
	var a = ag[randi() % ag.size()]
	var txt: String
	if a.log.size() and randf() < .5:
		txt = a.log[0].txt
	else:
		var opts: Array = CHATTER.get(a.mode, CHATTER.car)
		txt = opts[randi() % opts.size()]
	city3d.say(int(a.h), "%s: %s" % [a.n.split(" ")[0], txt])


## Festivals: put them up in 3D, send people, and say when one starts.
func _festival_day() -> void:
	if not city3d.built:
		return
	var started = city3d.festival_update(int(sim.st.clock.day))
	if speed <= 3:
		for f in started:
			_toast("%s %s starts today: %s, %s." % [Festivals.ICON.get(f[6], "🎉"), f[1], f[2], Festivals.date_text(f)])


## The next few weeks of festivals, with a button to go and look.
func _whats_on(v: VBoxContainer) -> void:
	var sec = UI.section("📅 What's on")
	var list = Festivals.upcoming(int(sim.st.clock.day), 45)
	if list.is_empty():
		sec.add_child(UI.note("Nothing big in the next few weeks."))
	for e in list.slice(0, 5):
		var f: Array = e[1]
		var row = HBoxContainer.new()
		var txt = "%s %s · %s · %s" % [Festivals.ICON.get(f[6], "🎉"), f[1], f[2], "on now" if e[0] == 0 else Festivals.date_text(f)]
		var lb = UI.label(txt, 14, UI.GOOD if e[0] == 0 else UI.INK, true)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lb)
		row.add_child(UI.button("Go", _go_festival.bind(f)))
		sec.add_child(row)
	sec.add_child(UI.note("Dates are approximate. Festivals change where people go, not the yearly numbers."))
	v.add_child(UI.card(sec))


func _go_festival(f: Array) -> void:
	if not city3d.visible:
		await _toggle_3d()
	city3d.focus(map.world.P(f[3][0], f[3][1]), 7.0)
	var i = city3d.citizens.festgoer(f[1])
	if i >= 0:
		city3d.follow_citizen(i)


func _day_weather() -> void:
	if not city3d.visible or city3d.weather != "clear":
		return
	var d = int(sim.st.clock.day)
	var winter = d < 60 or d > 335
	if randf() < (.012 if winter else .006):
		city3d.set_weather("snow" if winter else "rain", randf_range(25, 60))
