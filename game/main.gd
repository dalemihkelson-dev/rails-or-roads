extends Control
## Right of Way, desktop edition: window layout, clock, panels and dialogs.

const JS := preload("res://sim/js.gd")
const UI := preload("res://ui/ui.gd")
const Region := preload("res://ui/region.gd")
const GameSim := preload("res://sim/sim.gd")
const MapView := preload("res://map/map_view.gd")
const Chart := preload("res://ui/chart.gd")
const City3D := preload("res://map/city3d.gd")
const Audio := preload("res://ui/audio.gd")
const ADV := preload("res://ui/advisors.gd")
const Tutorial := preload("res://ui/tutorial.gd")
const Festivals := preload("res://map/festivals.gd")
const Harbour := preload("res://map/harbour.gd")
const Shaders := preload("res://map/shaders.gd")
const VehicleMeshes := preload("res://map/vehicle_meshes.gd")
const SAVES_DIR := "user://saves"
const ROLLBACK_DIR := "user://autosaves"
const KEEP_ROLLBACK := 15
const SAVE_PATH := "user://autosave.json"
const NEW_GAME_FLAG := "user://new-game-started"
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

const Saves := preload("res://app/saves.gd")
const Paper := preload("res://app/paper.gd")
const Drawing := preload("res://app/drawing.gd")
const Settings := preload("res://app/settings.gd")
const Dialogs := preload("res://app/dialogs.gd")
const Panes := preload("res://app/panes.gd")
const CapitalQueue := preload("res://app/capital_queue.gd")
const Credits := preload("res://ui/credits.gd")
const ImpactView := preload("res://app/impact.gd")
var saves = Saves.new(self)
var paper = Paper.new(self)
var drawing = Drawing.new(self)
var settings = Settings.new(self)
var dialogs = Dialogs.new(self)
var pane_views = Panes.new(self)
var impact_view = ImpactView.new(self)
var sim: GameSim
var tutorial: Control
var map: SubViewportContainer
var tabs: TabContainer
var panes = {}
var lbl_year: Label
var lbl_clock: Label
var kpi_box: HFlowContainer
var why_lbl: Label
var speed_btns: Array = []
var speed = 0
var day_acc = 0.0
var stepping = false
var money_box: VBoxContainer
var tip: PanelContainer
var tip_label: Label
var banner: Label
var obj_panel: PanelContainer
var obj_box: VBoxContainer
var toast_box: VBoxContainer
var map_credit: Control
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
	loading = UI.label(Region.f("Loading the {region_long}…"), 28, UI.INK)
	loading.set_anchors_preset(Control.PRESET_CENTER)
	add_child(loading)
	await get_tree().process_frame
	await get_tree().process_frame
	Region.use(GameSim.region_of(SAVE_PATH))
	sim = GameSim.new()
	var fresh := not sim.load_from(SAVE_PATH)
	if fresh:
		sim.newGame(2026, 2050, {"role": {"kind": "chief", "stakes": true}})
	# New game in another region saves and reloads: treat that start like a fresh game (2D, tutorial)
	var started_new := FileAccess.file_exists(NEW_GAME_FLAG)
	if started_new:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(NEW_GAME_FLAG))
	_build_layout()
	map.setup(sim)
	loading.queue_free()
	render()
	tutorial = Tutorial.new(self)
	add_child(tutorial)
	# a first-time player stays on the 2D map through the tutorial; the view
	# never flips by itself while they are learning (the 3D button is one click away)
	if _settings().get("start_3d", true) and not ((fresh or started_new) and tutorial.would_start()):
		await _toggle_3d()
	if not FileAccess.file_exists("user://seen-welcome"):
		_welcome()
	if fresh or started_new:
		tutorial.maybe_start()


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
	var kvb := VBoxContainer.new()
	kvb.add_theme_constant_override("separation", 6)
	kvb.add_child(kpi_box)
	why_lbl = UI.label("", 13, UI.MUT, true)
	why_lbl.visible = false
	kvb.add_child(why_lbl)
	kp.add_child(kvb)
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
	obj_panel = PanelContainer.new()
	obj_panel.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .88)))
	obj_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	obj_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	obj_panel.position = Vector2(12, -12)
	obj_panel.custom_minimum_size.x = 260
	obj_box = VBoxContainer.new()
	obj_box.add_theme_constant_override("separation", 4)
	obj_panel.add_child(obj_box)
	obj_panel.visible = false
	obj_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	obj_panel.resized.connect(_place_corner_hud)
	mapwrap.add_child(obj_panel)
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
	toast_box.position = Vector2(12, -44)  # above the map credit, so notices never cover it
	toast_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_box.resized.connect(_place_corner_hud)
	mapwrap.add_child(toast_box)
	map_credit = Credits.corner()
	mapwrap.add_child(map_credit)
	_update_map_credit()
	tabs = TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size.x = 460
	split.add_child(tabs)
	for t in [["plan", "Plan"], ["proj", "Projects"], ["players", "Players"], ["trends", "Trends"], ["news", "News"], ["ledger", "Ledger"], ["zone", "Place"]]:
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
	title.text = "Right [color=#ff5a4f]of[/color] Way"
	h.add_child(title)
	lbl_year = UI.label("2026", 34, UI.HEAD_INK)
	h.add_child(lbl_year)
	lbl_clock = UI.label("", 14, Color("#c9d3da"))
	lbl_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# the clock soaks up spare width and clips instead of pushing the buttons off-screen
	lbl_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_clock.clip_text = true
	lbl_clock.custom_minimum_size.x = 0
	h.add_child(lbl_clock)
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
	pm.add_item("Data licences…", 10)
	pm.add_item("💬 Send feedback…", 9)
	pm.add_separator()
	pm.add_item("Quit", 4)
	pm.id_pressed.connect(_menu)
	h.add_child(menu)
	# narrow windows: drop the day/week/month speed buttons so nothing is pushed off-screen
	var fit := func():
		var narrow: bool = get_viewport().get_visible_rect().size.x < 1560
		h.add_theme_constant_override("separation", 8 if narrow else 16)
		for i in [2, 3, 4]:
			if i < speed_btns.size():
				speed_btns[i].visible = not narrow
	p.tree_entered.connect(func():
		get_viewport().size_changed.connect(fit)
		fit.call())
	return p


func _map_tools() -> Control:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.card_style(Color(0.07, 0.1, 0.13, .88)))
	p.set_anchors_preset(Control.PRESET_TOP_WIDE)
	p.offset_left = 12
	p.offset_right = -12
	p.offset_top = 12
	var h = HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 6)
	p.add_child(h)
	# wrap to a second row instead of running off the map edge (3D and Draw were clipped)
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
	for vw in Region.views():   # [label, lon, lat, 2D zoom (0 = whole region), 3D distance]
		h.add_child(UI.button(vw[0], func(): _goto(vw[1], vw[2], vw[3], vw[4])))
	var b3 = UI.button("🏙️ 3D", _toggle_3d)
	b3.toggle_mode = true
	b3.tooltip_text = "3D city view: drag to move, right-drag to turn, wheel to zoom, Q/E to rotate"
	if not Region.has("3d"):
		b3.disabled = true
		b3.tooltip_text = "The 3D view isn't ready for this region yet. The 2D map has everything you need."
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
		if not city3d.built:
			pass  # the 3D city has not been opened yet; nothing to animate
		elif v5.ev.id == "storm":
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
	# a funding offer that arrived this year (it waits in the Plan tab if something else is up)
	if go_on and impact_view.offer_fresh():
		set_speed(0)
		impact_view.offer_dialog()
		go_on = false
	if last or not go_on:
		_flash_toasts()
		_chal_notify()
		if go_on:
			_paper_auto()
	return go_on


func _save() -> void:
	saves._save()


func _rollback_save() -> void:
	saves._rollback_save()


func _clear_rollback() -> void:
	saves._clear_rollback()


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
## The OpenStreetMap credit shows only for regions drawn from its data (the region can change on load or New game).
func _update_map_credit() -> void:
	map_credit.visible = Credits.uses_osm()
	_place_corner_hud()


var _placing_corner := false


## Keep a bottom-left control's bottom edge `gap` pixels above the map bottom.
## Setting `position` after layout moves the control to the top instead.
func _pin_bottom_left(c: Control, x: float, gap: float) -> void:
	if c == null:
		return
	var fitted: Vector2 = c.get_combined_minimum_size()
	if fitted.y < 1.0:
		return
	c.offset_left = x
	c.offset_right = x + maxf(c.size.x, fitted.x)
	c.offset_bottom = -gap
	c.offset_top = -gap - fitted.y


## Bottom-left stack: map credit, then goals, then notices. Each stays clickable.
func _place_corner_hud() -> void:
	if _placing_corner:
		return
	_placing_corner = true
	var gap := 44.0 if map_credit != null and map_credit.visible else 12.0
	_pin_bottom_left(obj_panel, 12.0, gap)
	var lift := gap
	if obj_panel != null and obj_panel.visible and obj_panel.get_combined_minimum_size().y >= 24.0:
		lift = gap + obj_panel.get_combined_minimum_size().y + 8.0
	_pin_bottom_left(toast_box, 12.0, lift)
	_placing_corner = false


func render() -> void:
	_update_map_credit()
	lbl_year.text = str(int(sim.st.year))
	_apply_unlocks()
	if city3d.visible:
		city3d.refresh()
	_update_clock()
	_kpis()
	_objectives()
	_refresh_maps()
	render_pane()


## Up to three active goals on the map, so the player can see what they are playing for.
func _objectives() -> void:
	if obj_box == null:
		return
	for c in obj_box.get_children():
		obj_box.remove_child(c)
		c.queue_free()
	var rows: Array = []
	if sim.stakes():
		for g in sim.goals():
			rows.append({"t": String(g.text), "p": float(g.p), "met": bool(g.met)})
	sim.v6Ensure()
	var C = sim.st.get("v6", {}).get("chal")
	if C and not C.get("done"):
		var d: Array = sim.chalById(C.id)
		if d.size():
			rows.append({"t": "%s: %s (by %d)" % [d[2], d[3], d[4]], "p": 1.0 if sim.chalTest(C.id) else 0.15, "met": sim.chalTest(C.id)})
	sim.v5Ensure()
	var amb = sim.st.get("v5", {}).get("amb")
	if amb:
		var ad = sim.ambById(amb.id)
		var h: Dictionary = sim.st.hist[-1]
		var h_from: Dictionary = sim.st.hist[0]
		for x in sim.st.hist:
			if x.y == amb.from:
				h_from = x
		var v0: float = sim.ambValue(amb.id, h_from)
		var vv: float = sim.ambValue(amb.id, h)
		var den: float = float(amb.goal) - v0
		var prog: float = clampf((vv - v0) / (den if absf(den) > 1e-9 else 1e-9), 0, 1)
		rows.append({"t": "Ambition: %s (by %d)" % [ad[2], amb.by], "p": prog, "met": prog >= 1.0})
	if rows.is_empty():
		obj_panel.visible = false
		_place_corner_hud()
		return
	obj_panel.visible = not photo
	_place_corner_hud()
	call_deferred("_place_corner_hud")
	var collapsed: bool = bool(settings._prefs().get("goals_collapsed", false))
	var hd = HBoxContainer.new()
	var title = UI.label("Your goals", 13, UI.MUT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(title)
	hd.add_child(UI.button("▸" if collapsed else "▾", func():
		settings._pref_set("goals_collapsed", not collapsed)
		_objectives()))
	obj_box.add_child(hd)
	if collapsed:
		return
	for i in mini(3, rows.size()):
		var row: Dictionary = rows[i]
		obj_box.add_child(UI.label(("✓ " if row.met else "• ") + row.t, 12, UI.GOOD if row.met else UI.INK, true))
		var pb = ProgressBar.new()
		pb.max_value = 100
		pb.value = clampf(row.p, 0, 1) * 100.0
		pb.show_percentage = false
		pb.custom_minimum_size.y = 8
		obj_box.add_child(pb)


var unlock_seen = {}


## Career games open the deeper tabs as you go, with a note when each one appears.
func _apply_unlocks() -> void:
	var names = panes.keys()
	var fresh: Array = []
	for k in ["players", "trends", "ledger"]:
		var idx = names.find(k)
		if idx < 0:
			continue
		var open: bool = sim.unlocked(k)
		var was = unlock_seen.get(k, open)
		tabs.set_tab_hidden(idx, not open)
		if open and not was:
			fresh.append({"players": Region.f("Players (what the cities, {state} and {nation} want)"), "trends": "Trends (charts of how the region is changing)", "ledger": "Ledger (every promise and deal)"}[k])
		unlock_seen[k] = open
	# one toast for everything that opened at once, so the map stays clear
	if fresh.size():
		_toast("🔓 New tab%s: %s." % ["s" if fresh.size() > 1 else "", ", ".join(fresh)])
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
	pane_views._kpis()


func _plan_pane(v: VBoxContainer) -> void:
	pane_views._plan_pane(v)


func _whats_on(v: VBoxContainer) -> void:
	pane_views._whats_on(v)


func _election_popup() -> void:
	dialogs._election_popup()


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
	var rows = [["City property-tax contributions", f.R.muni], ["Fares", f.R.fares], [Region.f("{sub_adj} and federal operating grants"), f.R.prov + f.R.fed], ["Your revenue tools", JS.dsum(f.tools)], ["Operating revenue", f.own, true],
		["Bus & streetcar service", -f.X.bus], [Region.f("Subway, LRT & {commuter} operations"), -f.X.rail], ["Transit repair (always funded)", -f.X.trSOGR], ["Road operations & repair (always funded)", -f.X.rdOps - f.X.rdSOGR], ["Weather damage", -f.X.weather], ["Debt payments", -f.X.debt],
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
	money_box.add_child(UI.note(Region.f("Plus borrowing %s, federal transit %s and federal roads %s. Your capital this year: transit %s, roads %s. {state} separately spends %s through {agency} and its highway program.") % [UI.money(f.borrow), UI.money(f.fedT), UI.money(f.fedR), UI.money(f.free * sp + f.fedT), UI.money(f.free * (1 - sp) + f.fedR), UI.money(f.provCap)]))


## Fund a project from the Projects tab, and say what it cost and when it should open.
## extra_borrow: more yearly borrowing taken on together with the project (one undo step).
func _fund(id: String, by: String, extra_borrow := 0.0) -> void:
	_undo_push("Fund " + sim.PI[id].name)
	if extra_borrow > 0.0:
		sim.st.pol.borrow = minf(8.0, sim.st.pol.borrow + extra_borrow)
		_refresh_money()
	sim.startProject(id, by)
	var p: Dictionary = sim.PI[id]
	var fc: Dictionary = CapitalQueue.forecast(sim, by, p.side).get(id, {})
	var when := "opens " + CapitalQueue.when_text(sim, fc.get("open", -1)) if fc.get("open", -1) > 0 else "has no opening date at this year's capital"
	var lend := (" Borrowing is now %s/yr." % UI.money(sim.st.pol.borrow)) if extra_borrow > 0.0 else ""
	if not fc.get("paid_now", true):
		# older projects take this budget first, so say so instead of promising the planned year
		_toast("Funded %s (%s). It waits for money (%s): %s%s.%s" % [p.name, UI.money(p.cost), CapitalQueue.wait_reason(fc), ("money from about %d, it " % fc.first) if fc.first > 0 else "it ", when, lend], true)
	elif fc.get("share", 1.0) < 1.0:
		_toast("Funded %s (%s). Your capital is overbooked: every project gets %d%% of what it needs, so all of them slow down. It %s.%s" % [p.name, UI.money(p.cost), roundi(fc.share * 100), when, lend], true)
	else:
		_toast("Funded %s (%s), %s. Progress is in Projects.%s" % [p.name, UI.money(p.cost), when, lend], true)
	render()


## The Fund button. If your own budget is already fully booked, ask first: borrow to cover it,
## fund anyway (every project slows), or not now. Skipped during the tutorial to keep it short.
func _fund_click(id: String, by: String) -> void:
	var p: Dictionary = sim.PI[id]
	var extra := {"id": id, "cost": p.cost, "yrs": p.yrs}
	var have: float = CapitalQueue.pot(sim, by, p.side)
	var want: float = CapitalQueue.booked(sim, by, p.side, extra)
	if by != "you" or want <= have + 1e-6 or (tutorial != null and tutorial.idx >= 0):
		_fund(id, by)
		return
	var before := CapitalQueue.forecast(sim, by, p.side)
	var after := CapitalQueue.forecast(sim, by, p.side, extra)
	var share: float = after[id].share
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Your capital is fully booked", 22))
	v.add_child(UI.label("Your %s projects get %s a year (your capital after the Plan split and bike lanes). With %s they would ask for %s a year. Every project would get %d%% of what it needs, so each runs slower and costs a bit more." % ["transit" if p.side == "t" else "road", UI.money(have), p.name, UI.money(want), roundi(share * 100)], 15, UI.INK, true))
	var opening := CapitalQueue.when_text(sim, after[id].open)
	v.add_child(UI.note("Fund anyway · Estimated opening for %s: %s." % [p.name, opening]))
	var delays := CapitalQueue.delay_lines(sim, before, after)
	if not delays.is_empty():
		v.add_child(UI.label("Delayed without more funding (%d)" % delays.size(), 15, UI.WARN))
		var details := UI.label("\n".join(delays), 14, UI.INK, true)
		if delays.size() > 2:
			var scroll := ScrollContainer.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.custom_minimum_size.y = 90
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(details)
			v.add_child(scroll)
		else:
			v.add_child(details)
	var sp: float = sim.st.pol.split / 100.0
	var part: float = sp if p.side == "t" else 1.0 - sp
	var f: Dictionary = sim.st.last.get("fin", {}) if sim.st.get("last") else {}
	var lenders_ok: bool = f.has("own") and sim.st.debt <= 3.0 * f.own
	var need_b: float = ceilf((want - have) / maxf(part, .05) / .25) * .25
	var can_borrow: bool = lenders_ok and sim.st.pol.borrow + need_b <= 8.0
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	if can_borrow:
		var bb = UI.button("Borrow %s/yr more and fund" % UI.money(need_b), func():
			_close_modal()
			_fund(id, by, need_b))
		bb.tooltip_text = "Only %d%% of new borrowing goes to %s (your split in Plan). Debt costs interest and voters notice above 4x revenue." % [roundi(part * 100), "transit" if p.side == "t" else "roads"]
		h.add_child(bb)
	h.add_child(UI.button("Fund anyway", func():
		_close_modal()
		_fund(id, by)))
	h.add_child(UI.button("Not now", _close_modal))
	v.add_child(h)
	if not can_borrow:
		v.add_child(UI.note("Lenders will not lend more right now." if not lenders_ok else "Covering it would need more than the $8B/yr borrowing limit."))
	_modal(v, 560.0)


func _cancel(id: String) -> void:
	var s: Dictionary = sim.st.proj[id]
	s.status = "cancelled" if s.get("official") else "proposed"
	sim.news("%s is cancelled%s." % [sim.PI[id].name, ("; %s already spent is lost" % UI.money(s.spent)) if s.spent else ""])
	s.spent = 0.0
	render()


func _proj_pane(v: VBoxContainer) -> void:
	pane_views._proj_pane(v)


func _players_pane(v: VBoxContainer) -> void:
	pane_views._players_pane(v)


func _runs() -> Array:
	return pane_views._runs()


func _trends_pane(v: VBoxContainer) -> void:
	pane_views._trends_pane(v)


func _news_pane(v: VBoxContainer) -> void:
	paper._news_pane(v)


func _ledger_pane(v: VBoxContainer) -> void:
	pane_views._ledger_pane(v)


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
	pane_views._zone_pane(v)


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
	var vw: Vector2 = get_viewport().get_visible_rect().size
	p.custom_minimum_size.x = minf(width, maxf(280.0, vw.x - 32.0))
	p.add_child(content)
	center.add_child(p)
	return p


func _close_modal() -> void:
	for c in modal_layer.get_children():
		c.queue_free()


func _event_dialog() -> void:
	dialogs._event_dialog()


func _banner(t: String) -> void:
	banner.text = t
	banner.visible = true
	var tw = create_tween()
	tw.tween_interval(4.0)
	tw.tween_callback(func(): banner.visible = false)


## Notices that did not get a toast (the box was full); the News tab lists them.
var toast_backlog: Array = []


func _backlog(t: String) -> void:
	toast_backlog.push_front({"y": int(sim.st.year), "txt": t.replace("\n", " ")})
	if toast_backlog.size() > 40:
		toast_backlog.pop_back()


## important: the reply to something the player just did (fund, undo, save). It always shows;
## if the box is full, the oldest notice moves to News instead.
func _toast(t: String, important := false) -> void:
	var cap := 2 if tutorial != null and tutorial.idx >= 0 else 3
	if toast_box.get_child_count() >= cap:
		if not important:
			_backlog(t)
			return
		var old = toast_box.get_child(0)
		_backlog(old.text)
		toast_box.remove_child(old)
		old.queue_free()
	var l = UI.label(t, 14, UI.HEAD_INK, true)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.13, 0.16, .92)
	s.set_content_margin_all(10)
	s.set_corner_radius_all(8)
	l.add_theme_stylebox_override("normal", s)
	l.custom_minimum_size.x = 320
	toast_box.add_child(l)
	var tw = l.create_tween()  # bound to the label, so it stops if the label is pushed out early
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
			_toast("Game saved.", true)
		2: _report()
		3: _welcome()
		4: get_tree().quit()
		5: _save_as_dialog()
		6: _load_dialog()
		7: _settings_dialog()
		8: _advisors_dialog()
		9: _feedback_dialog()
		10: Credits.show_dialog(self)


func _welcome() -> void:
	dialogs._welcome()


# ---------------------------------------------------------------- playtest feedback
## Where feedback goes: the game's itch.io page once it exists (empty until then).
const FEEDBACK_URL := ""
var asked_feedback = false
var play_secs = 0.0


func _feedback_dialog() -> void:
	dialogs._feedback_dialog()


func _feedback_tick(dt: float) -> void:
	dialogs._feedback_tick(dt)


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
	_toast("↶ Undid: %s" % u.label, true)
	_undo_ui()


func _undo_clear() -> void:
	undo_stack.clear()
	_undo_ui()


func _undo_ui() -> void:
	if undo_btn == null:
		return
	undo_btn.disabled = undo_stack.is_empty()
	undo_btn.text = "↶ Undo"
	undo_btn.tooltip_text = "Undo your last choice this year (Ctrl+Z)" if undo_stack.is_empty() else "Undo: %s (Ctrl+Z)" % undo_stack[-1].label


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
		photo_hidden = [layout_root.get_child(0), layout_root.get_child(1), tabs, person_card]
		for c in mapwrap.get_children():
			# the OpenStreetMap credit stays on screen, so it is in saved pictures too
			if c != city3d and c != map and c != map_credit and c is Control and c.visible:
				photo_hidden.append(c)
		for c in photo_hidden:
			c.visible = false
		# no labels or speech bubbles in pictures
		city3d.labels_off = true
		for n in [city3d.label_root, city3d.rider_root, city3d.fx_root]:
			n.visible = false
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
		city3d.labels_off = false
		for n in [city3d.label_root, city3d.fx_root]:
			n.visible = true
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
	var name = "user://screenshots/right-of-way-%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(name)
	_toast("📷 Saved %s" % ProjectSettings.globalize_path(name))


## Start the draw tool on a busway, with a short hint, for the first win.
func _first_line() -> void:
	if draft_line == null:
		_draw_toggle()
	if draft_line != null:
		draft_line.type = "brt"
		_draw_panel()
	_banner("Click 3 to 6 stops along a busy street, then press Build.")


func _new_game_dialog() -> void:
	dialogs._new_game_dialog()


func _save_run() -> void:
	dialogs._save_run()


func _report() -> void:
	dialogs._report()


func _prefs() -> Dictionary:
	return settings._prefs()


func _pref_set(k: String, v) -> void:
	settings._pref_set(k, v)


func _draw_toggle() -> void:
	drawing._draw_toggle()


func _draw_cancel() -> void:
	drawing._draw_cancel()


func _on_map_click(w: Vector2, _sp: Vector2) -> void:
	drawing._on_map_click(w, _sp)


func _draw_undo() -> void:
	drawing._draw_undo()


func _draw_panel() -> void:
	drawing._draw_panel()


func _draw_finish(build: bool) -> void:
	drawing._draw_finish(build)


func _chal_notify() -> void:
	pane_views._chal_notify()


func _paper_auto() -> void:
	paper._paper_auto()


func _paper() -> void:
	paper._paper()


# ================================================================ 3D city view
func _toggle_3d() -> void:
	var on = not city3d.visible
	if on and not Region.has("3d"):
		return  # this region's 3D city isn't built yet (docs/region-packs.md)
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


func _settings() -> Dictionary:
	return settings._settings()


func _set_setting(k: String, v) -> void:
	settings._set_setting(k, v)


func _apply_settings() -> void:
	settings._apply_settings()


func _settings_dialog() -> void:
	settings._settings_dialog()


func _save_as_dialog() -> void:
	saves._save_as_dialog()


func _load_dialog() -> void:
	saves._load_dialog()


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


func _street_news(a: Dictionary, b: Dictionary) -> void:
	paper._street_news(a, b)


func _pct(x: float) -> String:
	return "%d%%" % roundi(x * 100.0)


func _check_milestones() -> void:
	dialogs._check_milestones()


func _advisor_alerts() -> void:
	dialogs._advisor_alerts()


func _advisors_dialog() -> void:
	dialogs._advisors_dialog()


func _chatter() -> void:
	paper._chatter()


## Festivals: put them up in 3D, send people, and say when one starts.
func _festival_day() -> void:
	if not city3d.built:
		return
	var started = city3d.festival_update(int(sim.st.clock.day))
	if speed <= 3:
		for f in started:
			_toast("%s %s starts today: %s, %s." % [Festivals.ICON.get(f[6], "🎉"), f[1], f[2], Festivals.date_text(f)])


func _go_festival(f: Array) -> void:
	if not city3d.visible:
		await _toggle_3d()
	city3d.focus(map.world.P(f[3][0], f[3][1]), 7.0)
	var i = city3d.citizens.festgoer(f[1])
	if i >= 0:
		city3d.follow_citizen(i)


func _day_weather() -> void:
	paper._day_weather()


