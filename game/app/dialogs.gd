extends RefCounted
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")
## Welcome, feedback, new-game, event, election, report and advisor dialogs, plus milestones.
## Pure code move out of main.gd; `app` is the main node (state lives there).

const ADV := preload("res://ui/advisors.gd")
const Credits := preload("res://ui/credits.gd")
const ImpactView := preload("res://app/impact.gd")

var app


func _init(main) -> void:
	app = main

## Election night: a big moment, win or lose.
func _election_popup() -> void:
	var r = app.sim.st.get("role", {}).get("pending")
	if not r:
		return
	app.sim.st.role.erase("pending")
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.heading(("🎉 You won in %s!" if r.won else "😬 You lost in %s") % r.where, 26))
	if app.sim.st.over:
		v.add_child(UI.note("Only %d%% approved of you, and you needed %d%%. Your time in office is over. Let's see what you left behind." % [roundi(r.appr), roundi(app.sim.WIN_APPR)]))
		v.add_child(UI.button("See how it went", func():
			app._close_modal()
			_report()))
	else:
		v.add_child(UI.note(("Voters gave you another four years with %d%% approval. Make them count." if r.won else "Only %d%% approved of you. Your party holds on in a minority, so you keep governing, but the next four years have to be better.") % roundi(r.appr)))
		v.add_child(UI.button("Back to work", func(): app._close_modal()))
	app.audio.play("fanfare" if r.won else "bell")
	app._modal(v)


func _event_dialog() -> void:
	var E: Dictionary = app.sim.st.v5.ev
	var e = app.sim.evtById(E.id)
	if e.is_empty():
		return
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var h = HBoxContainer.new()
	h.add_child(UI.label(e[1], 40))
	var tv = VBoxContainer.new()
	tv.add_child(UI.label(str(E.y), 14, UI.MUT))
	tv.add_child(UI.heading(Region.f(e[2]), 24))
	h.add_child(tv)
	v.add_child(h)
	v.add_child(UI.label(app.sim.evText(E.id, E.ctx), 15, UI.INK, true))
	for k in e[3].size():
		var o: Array = e[3][k]
		var b = Button.new()
		b.text = "%s\n%s" % [o[0], o[1]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 56
		b.pressed.connect(func():
			app.sim.resolveEv(k, false)
			app._close_modal()
			app._toast("%s: %s" % [Region.f(e[2]), o[0]])
			app._save()
			app.render())
		v.add_child(b)
	v.add_child(UI.note("Your advisors lean towards \"%s\". The game is paused until you choose." % e[3][E.def][0]))
	app._modal(v, 640)


func _welcome() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Right of Way", 28))
	if app.sim.stakes():
		v.add_child(UI.label(Region.f("You run transit and roads for the {core_city} region, starting in 2026. You have %d years. Every car, bus and person you see is a real resident with a home, a job and a daily routine.") % (int(app.sim.st.horizon) - 2026), 15, UI.INK, true))
		v.add_child(UI.heading("Your first five minutes", 19))
		v.add_child(UI.label("1. Fund a project from the Projects tab, or draw your own busway with a few stops along a busy street.\n2. Press Next year. New lines open a year or so later.\n3. Read what the advisors say, then keep going. A short guide will walk you through it.", 15, UI.INK, true))
		v.add_child(UI.note("Drag to pan, scroll to zoom. Space pauses. Press Live to watch the city in real time."))
		if Credits.uses_osm():
			v.add_child(UI.label(Credits.startup_line(), 14, UI.INK, true))
		var hb = HBoxContainer.new()
		hb.add_child(UI.button("Show me around", func():
			_seen_welcome()
			app._close_modal()
			app.tutorial.start()))
		hb.add_child(UI.button("✏️ Draw my first line", func():
			_seen_welcome()
			app._close_modal()
			app._first_line()))
		hb.add_child(UI.button("Skip, I'll explore", func():
			_seen_welcome()
			app.settings._pref_set(app.tutorial.PREF, true)
			app._close_modal()))
		v.add_child(hb)
		app._modal(v, 600)
		return
	v.add_child(UI.label(Region.f("You chair a new {region_short} Transportation Authority in 2026. You set regional taxes, fares, borrowing and the split of capital between roads and transit. Cities, {state}, {nation} and {agency} are run by AI players with their own goals, and projects open late the way they do in {core_city}."), 15, UI.INK, true))
	v.add_child(UI.label("There's no winning. Play 100 years and see what your choices meant for an average household, then try the same seed with a different plan.", 15, UI.INK, true))
	v.add_child(UI.note("Controls: drag to pan, scroll to zoom, click a circle for details. Space pauses, N plays the next year, keys 1–7 change what the map shows. The game saves automatically every year."))
	if Credits.uses_osm():
		v.add_child(UI.label(Credits.startup_line(), 14, UI.INK, true))
	v.add_child(UI.button("Start playing", func():
		var f = FileAccess.open("user://seen-welcome", FileAccess.WRITE)
		f.store_string("1")
		app._close_modal()))
	app._modal(v, 600)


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
	var note = UI.note("When you press Send, your note and a short summary of your game (year, role, score, seed) are copied. %s" % ("The game's page opens so you can paste it into the comments." if app.FEEDBACK_URL != "" else "Paste it into the comments on the game's page."))
	v.add_child(note)
	var row = HBoxContainer.new()
	row.add_child(UI.button("Send", func():
		var st: Dictionary = app.sim.st
		var sc = app.sim.score() if app.sim.stakes() else {"total": "-"}
		var txt = "Fun: %s/5\n%s\n\n[%s, year %d, score %s, seed %d, %s]" % [str(fun.v) if fun.v > 0 else "?", te.text.strip_edges(), app.sim.role_title(), int(st.year), str(sc.total), int(st.seed), "web" if OS.has_feature("web") else OS.get_name()]
		DisplayServer.clipboard_set(txt)
		var f = FileAccess.open("user://feedback.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://feedback.txt") else FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_string(txt + "\n\n----\n\n")
		if app.FEEDBACK_URL != "":
			OS.shell_open(app.FEEDBACK_URL)
		app._close_modal()
		app._toast("Thanks! Your feedback is copied, ready to paste.")))
	row.add_child(UI.button("Not now", app._close_modal))
	v.add_child(row)
	app._modal(v, 600)


## Ask once, gently, after 20 minutes of play (only in the browser playtest build).
func _feedback_tick(dt: float) -> void:
	if app.asked_feedback or not OS.has_feature("web"):
		return
	app.play_secs += dt
	if app.play_secs > 1200.0 and not app._modal_open():
		app.asked_feedback = true
		_feedback_dialog()


func _seen_welcome() -> void:
	var f = FileAccess.open("user://seen-welcome", FileAccess.WRITE)
	if f:
		f.store_string("1")


func _new_game_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("New game", 24))
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	var regions: Array = Region.available()
	var region_btn = OptionButton.new()
	if regions.size() > 1:
		g.add_child(UI.label("Region", 14))
		for rid in regions:
			region_btn.add_item(Region.title(rid))
		region_btn.selected = maxi(0, regions.find(Region.id))
		g.add_child(region_btn)
	g.add_child(UI.label("Play as", 14, UI.INK, true))
	var roles = [[{"kind": "chief"}, "🚦 Chief of the Transportation Authority (classic)"], [{"kind": "premier"}, "🏛️ " + Region.n("premier")]]
	for id in app.sim.MAIN_CITIES:
		for ci in app.sim.CITIES.size():
			if app.sim.CITIES[ci].id == id:
				roles.append([{"kind": "mayor", "city": ci}, "🏙️ Mayor of " + app.sim.CITIES[ci].name.replace("City of ", "")])
	for ci in app.sim.CITIES.size():
		if not (app.sim.CITIES[ci].id in app.sim.MAIN_CITIES):
			roles.append([{"kind": "mayor", "city": ci}, "⭐ Challenge: Mayor of " + app.sim.CITIES[ci].name])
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
	var scn_keys = app.sim.SCN.keys()
	var pick := {"rid": Region.id, "desc": null}  # the region chosen in this dialog, for scenario text
	for k in scn_keys:
		scn.add_item(_scn_for(app.sim, pick.rid, k).label)
	g.add_child(scn)
	g.add_child(UI.label("Starting point", 14))
	var wi = OptionButton.new()
	var wi_keys: Array = app.sim.WHATIF.keys()
	for k in wi_keys:
		wi.add_item(app.sim.WHATIF[k].label)
	g.add_child(wi)
	if regions.size() > 1:
		# mayors belong to a region: in another region offer the region-wide roles (its starting points are listed below)
		region_btn.item_selected.connect(func(i):
			var other: bool = regions[i] != Region.id
			role_btn.set_item_text(1, "🏛️ " + str(Region.peek(regions[i]).get("names", {}).get("premier", Region.n("premier"))))
			for k in range(2, role_btn.item_count):
				role_btn.set_item_disabled(k, other)
			if other and role_btn.selected >= 2:
				role_btn.selected = 0
			# starting points belong to the region: list the chosen region's own
			var whatifs: Dictionary = app.sim.WHATIF if not other else _region_whatifs(regions[i])
			wi_keys.clear()
			wi.clear()
			for k in whatifs:
				wi_keys.append(k)
				wi.add_item(whatifs[k].label)
			wi.selected = 0
			# scenarios carry the region's own names and targets (Codex review, PR 29)
			pick.rid = regions[i]
			for j in scn_keys.size():
				scn.set_item_text(j, _scn_for(app.sim, pick.rid, scn_keys[j]).label)
			if pick.desc:
				pick.desc.text = _scn_for(app.sim, pick.rid, scn_keys[scn.selected]).desc)
	g.add_child(UI.label("Game length", 14))
	var yrs = OptionButton.new()
	var lens = [[24, true, "One career: 24 years, to 2050 (you can lose)"], [50, true, "Long career: 50 years (you can lose)"], [100, false, "Sandbox: 100 years, no goals, can't lose"]]
	for ln in lens:
		yrs.add_item(ln[2])
	g.add_child(yrs)
	v.add_child(g)
	var desc = UI.note(_scn_for(app.sim, pick.rid, scn_keys[0]).desc)
	pick.desc = desc
	v.add_child(desc)
	scn.item_selected.connect(func(i): desc.text = _scn_for(app.sim, pick.rid, scn_keys[i]).desc)
	var h = HBoxContainer.new()
	h.add_child(UI.button("Same seed as now", func(): seed_box.value = app.sim.st.seed))
	h.add_child(UI.button("Start", func():
		var rl: Dictionary = roles[role_btn.selected][0].duplicate()
		rl.stakes = lens[yrs.selected][1]
		var rid: String = regions[region_btn.selected] if regions.size() > 1 else Region.id
		if rid != Region.id:
			# another region: its tables load with a new sim, so start it, save it and reload the scene
			if rl.kind == "mayor":
				rl = {"kind": "chief", "stakes": rl.stakes}  # city numbers belong to the old region
			Region.use(rid)
			var s2 = GameSim.new()
			s2.newGame(int(seed_box.value), 2026 + int(lens[yrs.selected][0]), {"scn": scn_keys[scn.selected], "wi": wi_keys[wi.selected], "role": rl})
			s2.save_to(app.SAVE_PATH)
			app._clear_rollback()  # the old region's yearly checkpoints must not show in the new game (Codex, PR 29)
			var flag = FileAccess.open(app.NEW_GAME_FLAG, FileAccess.WRITE)
			if flag:
				flag.store_string("1")
			app.get_tree().reload_current_scene()
			return
		app.sim.newGame(int(seed_box.value), 2026 + int(lens[yrs.selected][0]), {"scn": scn_keys[scn.selected], "wi": wi_keys[wi.selected], "role": rl})
		app._clear_rollback()
		app._undo_clear()
		app._close_modal()
		app._save()
		app.set_speed(0)
		app.render()
		if rl.stakes:
			_welcome()
		app.tutorial.maybe_start()))
	h.add_child(UI.button("Cancel", app._close_modal))
	v.add_child(h)
	app._modal(v, 600)


## Another region's starting points (tables.json WHATIF), read without switching region.
## A scenario as region rid words it: the shared SCN entry plus that region's "scenarios"
## override, the same merge GameSim.scn() does for the current region.
static func _scn_for(sim, rid: String, k: String) -> Dictionary:
	var o = Region.peek(rid).get("scenarios", {}).get(k)
	return sim.SCN[k].merged(o, true) if o is Dictionary else sim.SCN[k]


static func _region_whatifs(rid: String) -> Dictionary:
	var f = FileAccess.open("res://data/regions/%s/tables.json" % rid, FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text()) if f else null
	var w = j.get("WHATIF") if j is Dictionary else null
	return w if w is Dictionary and not w.is_empty() else {"today": {"label": "2026, as it is"}}


# ================================================================ end of game
func _save_run() -> void:
	var st: Dictionary = app.sim.st
	var runs = app._runs()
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
	var f = FileAccess.open(app.RUNS_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(runs))


const OUTCOME := [
	["Daily life"], ["Average one-way commute", "avgT", -1, "min1"], ["Hours commuting per household per year", "hhHours", -1, "int"], ["Rush-hour delay on roads", "tti", -1, "tti"],
	["Commute by transit only (car-free)", "carFreeT", -1, "min1"], ["Trips by transit", "share", 1, "pct1"], ["Trips on foot or by bike", "act", 1, "pct1"],
	["Money (2026 dollars, per household per year)"], ["Cars owned", "cars", -1, "dec2"], ["Car costs: buying, insurance, fuel, parking, tolls", "hhCar", -1, "usd"], ["Transit fares", "hhTransit", -1, "usd"],
	["Transportation taxes", "hhTax", -1, "usd"], ["Total transportation cost", "hhCost", -1, "usd"], ["Average home price", "homePrice", -1, "musd"],
	["Equity (household earning $45k)"], ["Car-free: transit passes + bike", "carFreeCost", -1, "usdinc"], ["One cheap used car", "lowCarCost", -1, "usdinc"],
	["Health"], ["Early deaths from traffic air pollution", "polDeaths", -1, "peryr"], ["Lives saved by more walking and cycling", "actLives", 1, "peryr"], ["People priced out near new stations", "displaced", -1, "kppl"],
	["Region"], ["Population", "pop", 1, "mppl"], ["Road deaths per year", "deaths", -1, "int"], ["Crash cost per household", "crashHH", -1, "usd"], ["Transport CO₂", "co2", -1, "mt"],
	["Farmland paved", "farm", -1, "km2"], ["Wetlands lost", "wetland", -1, "km2"], ["{airport} passengers", "pearson", 1, "pax"], ["Congestion cost (people)", "delayCost", -1, "bn"],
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
	var st: Dictionary = app.sim.st
	var h: Dictionary = st.hist[-1]
	var h0: Dictionary = st.hist[0]
	var runs = app._runs()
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
	if app.sim.stakes() and st.over:
		var sc = app.sim.score()
		var why = {"lost": "The voters sent you home in %d." % st.year, "broke": Region.f("The books collapsed in %d and the {sub_noun} took over.") % st.year, "fired": Region.f("The {leader_title} let you go in %d.") % st.year}.get(st.get("overWhy", ""), "You served your full term, to %d." % st.year)
		var met = app.sim.goals().filter(func(gl): return gl.met).size()
		v.add_child(UI.heading("⭐ Final score %d / 1000 · %s" % [sc.total, "★".repeat(met) + "☆".repeat(3 - met)], 28))
		v.add_child(UI.label("%s Goals met: %d of 3." % [why, met], 16, UI.INK, true))
	var changed := ImpactView.summary(app.sim)
	if changed != "":
		var cl = UI.label(changed, 15, UI.HEAD_INK, true)
		cl.tooltip_text = ImpactView.FORECAST_HELP
		cl.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(cl)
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
	var fb: Dictionary = app.sim.handsoff()   # the do-nothing forecast for this year
	g.columns = (4 if oh else 3) + (1 if fb.size() else 0)
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	g.add_child(UI.label("", 13))
	g.add_child(UI.label("2026", 13, UI.MUT))
	g.add_child(UI.label(str(st.year), 13, UI.MUT))
	if fb.size():
		g.add_child(UI.label("Do nothing", 13, UI.MUT))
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
		var nm = UI.label(Region.f(r[0]), 14, UI.MUT, true)
		nm.custom_minimum_size.x = 215 if fb.size() else 260
		g.add_child(nm)
		g.add_child(UI.label(_fmt(r[3], h0[key]) if h0.has(key) else "", 14))
		var cur = UI.label(_fmt(r[3], h[key]) if h.has(key) else "", 14)
		if oh and h.has(key) and oh.has(key):
			var diff: float = h[key] - oh[key]
			if absf(diff) / (absf(oh[key]) + 1e-9) >= .02:
				cur.add_theme_color_override("font_color", UI.GOOD if diff * r[2] > 0 else UI.BAD)
		g.add_child(cur)
		if fb.size():
			g.add_child(UI.label(_fmt(r[3], fb[key]) if fb.has(key) else "", 14, UI.MUT))
			# without another game to compare, green and red compare you with the forecast
			if not oh and h.has(key) and fb.has(key) and absf(float(h[key]) - float(fb[key])) / (absf(float(fb[key])) + 1e-9) >= .005:
				cur.add_theme_color_override("font_color", UI.GOOD if (float(h[key]) - float(fb[key])) * r[2] > 0 else UI.BAD)
		if oh:
			g.add_child(UI.label(_fmt(r[3], oh[key]) if oh.has(key) else "", 14))
	sc.add_child(g)
	v.add_child(sc)
	v.add_child(UI.note(("Green and red compare this game with the other one." if oh else ("Green and red compare your game with the do-nothing forecast. " if fb.size() else "") + "Play the same seed again with a different plan to see the two side by side.") + " Every finished game is kept in Trends."))
	var hb = HBoxContainer.new()
	hb.add_child(UI.button("Replay same seed", func():
		# the same job again: role and stakes carry over (they used to be dropped, which silently
		# turned a career replay into a no-stakes game)
		var rl := {"kind": app.sim.role_kind(), "stakes": app.sim.stakes()}
		if app.sim.role_city() >= 0:
			rl.city = app.sim.role_city()
		app.sim.newGame(int(st.seed), int(st.horizon), {"scn": st.get("scn", "free"), "wi": st.get("whatIf", "today"), "role": rl})
		app._clear_rollback()
		app._undo_clear()
		app._close_modal()
		app._save()
		app.render()))
	hb.add_child(UI.button("New game…", _new_game_dialog))
	hb.add_child(UI.button("Look around", app._close_modal))
	v.add_child(hb)
	app._modal(v, 900 if fb.size() else 820)


func _check_milestones() -> void:
	var st: Dictionary = app.sim.st
	var V7: Dictionary = st.v7
	for m in ADV.MILESTONES:
		if V7.ms.has(m[0]):
			continue
		if ADV.ms_met(app.sim, m):
			V7.ms[m[0]] = st.year
			st.debt = maxf(0, st.debt - m[4])
			app._toast(Region.f("🏅 Milestone: %s. {nation} sends a $%sB grant.") % [m[1], JS.fixed_str(m[4], 1)])
			app.sim.news("Milestone reached: %s. A $%sB federal grant follows." % [m[1], JS.fixed_str(m[4], 1)])
			app.audio.play("chime")
	var t = ADV.tier_of(st.hist[-1].share)
	while int(V7.tier) < t:
		V7.tier = int(V7.tier) + 1
		var T: Array = ADV.TIERS[V7.tier]
		st.debt = maxf(0, st.debt - T[3])
		if T[2] != "" and not V7.lm.has(T[2]):
			V7.lm.append(T[2])
			if app.city3d.built:
				app.city3d.add_landmark(T[2], app.city3d.visible)
				if app.city3d.visible:
					app.city3d.focus(app.map.world.P(app.city3d.LANDMARK_SPOTS[T[2]].x, app.city3d.LANDMARK_SPOTS[T[2]].y), 14)
		app.sim.news("The region is now a %s! A new landmark rises downtown." % T[1])
		app._banner("🏙️ Your region is now a %s! A new landmark is going up, and a $%sB grant arrives." % [T[1], JS.fixed_str(T[3], 1)])
		app.audio.play("fanfare")


func _advisor_alerts() -> void:
	for a in ADV.advise(app.sim):
		if a[2] >= 3 and not app.last_urgent.has(a[0]):
			var c: Array = ADV.CAST[a[0]]
			app._toast("%s %s: %s" % [c[0], c[1].split(",")[0], a[1]])
		if a[2] >= 3:
			app.last_urgent[a[0]] = true
		else:
			app.last_urgent.erase(a[0])


func _advisors_dialog() -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.heading("Your advisors", 24))
	var st: Dictionary = app.sim.st
	var V7: Dictionary = st.get("v7", {"tier": 0, "ms": {}})
	var T: Array = ADV.TIERS[int(V7.get("tier", 0))]
	var nxt = ADV.TIERS[mini(int(V7.get("tier", 0)) + 1, ADV.TIERS.size() - 1)]
	v.add_child(UI.label("Region rank: %s%s" % [T[1], "" if nxt == T else " · next: %s at %d%% transit share (now %s%%)" % [nxt[1], roundi(nxt[0] * 100), JS.fixed_str(st.hist[-1].share * 100, 1)]], 15, UI.BLUE, true))
	for a in ADV.advise(app.sim):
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
	v.add_child(UI.button("Back to the city", app._close_modal))
	app._modal(v, 640)
