extends RefCounted
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")
## The side-panel tabs: plan, projects, players, trends, ledger, zone, challenges and KPIs.
## Pure code move out of main.gd; `app` is the main node (state lives there).

const Chart := preload("res://ui/chart.gd")
const Places := preload("res://ui/places.gd")
const CapitalQueue := preload("res://app/capital_queue.gd")
const Festivals := preload("res://map/festivals.gd")
const ImpactView := preload("res://app/impact.gd")

var app


func _init(main) -> void:
	app = main

func _kpis() -> void:
	for c in app.kpi_box.get_children():
		c.queue_free()
	var h: Dictionary = app.sim.st.hist[-1]
	var h0: Dictionary = app.sim.st.hist[0]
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
	var fin: Dictionary = app.sim.st.last.get("fin", {}) if app.sim.st.get("last") else {}
	var building := 0
	for pid in app.sim.st.proj:
		if app.sim.st.proj[pid].status == "building" and app.sim.st.proj[pid].get("by") == "you":
			building += 1
	var wait_n := CapitalQueue.waiting(app.sim) if building else 0
	var share := 1.0
	if building:
		for side in ["t", "r"]:
			var b := CapitalQueue.booked(app.sim, "you", side)
			var have := CapitalQueue.pot(app.sim, "you", side)
			if b > have + 1e-6:
				share = minf(share, have / b)
	var cap_note := ("%d building" % building if building else "to spend on new lines") + ((", %d waiting" % wait_n) if wait_n else "") + ((", %d%% funded" % roundi(share * 100)) if share < 1.0 else "")
	if fin.has("free"):
		it.insert(4, ["Capital this year", UI.money(fin.free + fin.fedT + fin.fedR + app.sim.deal_income("t") + app.sim.deal_income("r")), 0.0, true, cap_note])
	var more: bool = bool(app.settings._prefs().get("kpi_more", false))
	var core := ["Population", "Avg commute", "Transit share", "Rush-hour delay", "Capital this year", "Authority debt", "Approval"]
	for row in it:
		if not more and not core.has(row[0]):
			continue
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
		elif row[0] == "Capital this year":
			dl.text = row[4]
		v.add_child(dl)
		var pc = PanelContainer.new()
		var s = UI.card_style()
		s.set_content_margin_all(8)
		pc.add_theme_stylebox_override("panel", s)
		if row[0] == "Capital this year":
			pc.tooltip_text = "Money you can put into new lines and roads this year: your free budget plus federal grants and any funding deals. If your projects need more than this, each gets the same share (\"70% funded\"), so all of them run slower and cost a bit more."
		else:
			pc.tooltip_text = _kpi_tip(row[0])
		pc.add_child(v)
		app.kpi_box.add_child(pc)
	_why_line()
	var tb := UI.button("Fewer ▴" if more else "More ▾", func():
		app.settings._pref_set("kpi_more", not more)
		_kpis())
	tb.tooltip_text = "Show %s numbers about the region" % ("only the key" if more else "all 12")
	tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	app.kpi_box.add_child(tb)


## Last years of one key stat, plus a five-year average. Observation only.
func _kpi_tip(name: String) -> String:
	var keys := {
		"Population": "pop", "Avg commute": "avgT", "Transit share": "share", "Rush-hour delay": "tti",
		"Transport CO₂": "co2", "Walk & bike": "act", "Household transport": "hhCost", "Avg home price": "homePrice",
		"Farmland paved": "farm", "Road deaths": "deaths", "Authority debt": "debt", "Approval": "appr",
	}
	var key: String = str(keys.get(name, ""))
	if key == "" or app.sim.st.hist.is_empty():
		return ""
	var hist: Array = app.sim.st.hist
	var start: int = maxi(0, hist.size() - 8)
	var bits: PackedStringArray = []
	var sum := 0.0
	var n5 := 0
	for i in range(start, hist.size()):
		var h: Dictionary = hist[i]
		var val: float = float(h.get(key, 0.0))
		if key == "share" or key == "act":
			bits.append("%d: %s%%" % [int(h.y), JS.fixed_str(val * 100.0, 1)])
		elif key == "tti":
			bits.append("%d: +%d%%" % [int(h.y), roundi((val - 1.0) * 100.0)])
		elif key == "debt":
			bits.append("%d: %s" % [int(h.y), UI.money(val)])
		elif key == "appr" or key == "deaths" or key == "farm":
			bits.append("%d: %s" % [int(h.y), str(roundi(val))])
		else:
			bits.append("%d: %s" % [int(h.y), JS.fixed_str(val, 1 if key != "pop" else 2)])
		if i >= hist.size() - 5:
			var add := val
			if key == "share" or key == "act":
				add = val * 100.0
			elif key == "tti":
				add = (val - 1.0) * 100.0
			sum += add
			n5 += 1
	var avg := ""
	if n5:
		avg = " · 5-year average %s" % JS.fixed_str(sum / n5, 1)
	return "%s over recent years: %s%s" % [name, ", ".join(bits), avg]


## "What changed" under the stats when approval or rush-hour delay gets worse. Reads only the two
## latest annual history records, never current sliders, so it reports observations rather than
## claimed causes (docs/why-attribution-contract.md, PR #18).
func _why_line() -> void:
	var st: Dictionary = app.sim.st
	var l: Label = app.why_lbl
	var t := why_text(st.hist)
	l.text = t
	l.visible = t != ""


## Pure text for _why_line: "" means hidden. Thresholds: approval down >0.5, delay (TTI) up >0.02,
## commute context when avgT rose >0.05 min, population context when it rose.
static func why_text(hist: Array) -> String:
	if hist.size() < 2:
		return ""
	var h: Dictionary = hist[-1]
	var p: Dictionary = hist[-2]
	var parts: Array = []
	var context := false
	if h.appr < p.appr - 0.5:
		var ad := maxi(1, roundi(p.appr - h.appr))
		var a := "Approval fell %d pt%s" % [ad, "" if ad == 1 else "s"]
		if h.avgT > p.avgT + 0.05:
			a += ", while commutes got %s min longer" % JS.fixed_str(h.avgT - p.avgT, 1)
			context = true
		parts.append(a + ".")
	if h.tti > p.tti + 0.02:
		var dd := maxi(1, roundi((h.tti - p.tti) * 100))
		var d := "Rush-hour delay rose %d pt%s" % [dd, "" if dd == 1 else "s"]
		if h.pop > p.pop:
			d += ", while the region gained %sM people" % JS.fixed_str(h.pop - p.pop, 2)
			context = true
		parts.append(d + ".")
	if parts.is_empty():
		return ""
	if not context:
		parts.append("Review Plan and network conditions; cause not isolated.")
	return "What changed: " + " ".join(PackedStringArray(parts))


# ================================================================ plan
func _slider(parent: Control, key: String, label: String, lo: float, hi: float, stp: float, fmt: Callable, help: String, blocked := false) -> void:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var top = HBoxContainer.new()
	var l = UI.label(label, 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(l)
	var val = UI.label(fmt.call(app.sim.st.pol[key]), 15)
	top.add_child(val)
	v.add_child(top)
	var s = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = stp
	s.value = app.sim.st.pol[key]
	s.editable = not blocked
	s.drag_started.connect(func(): app._undo_push(label))
	s.value_changed.connect(func(x):
		app.sim.st.pol[key] = x
		val.text = fmt.call(x)
		app.debounce = .25)
	v.add_child(s)
	var hl = UI.note((Region.f("Blocked by {state}. ") if blocked else "") + help)
	v.add_child(hl)
	parent.add_child(v)


func _plan_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	if st.over:
		var s0 = UI.section("The game is over")
		s0.add_child(UI.note("You reached %d. See what it meant for an average household." % st.year))
		s0.add_child(UI.button("End-of-game summary", app._report))
		v.add_child(UI.card(s0))
	_role_card(v)
	app.impact_view.cards(v)
	_whats_on(v)
	_chal_card(v)
	# ambition
	app.sim.v5Ensure()
	var V5: Dictionary = st.v5
	var amb = UI.section("")
	if V5.amb:
		var d = app.sim.ambById(V5.amb.id)
		amb.add_child(UI.heading("%s Ambition: %s" % [d[1], d[2]], 18))
		var h: Dictionary = st.hist[-1]
		var h_from: Dictionary = st.hist[0]
		for x in st.hist:
			if x.y == V5.amb.from:
				h_from = x
		var v0 = app.sim.ambValue(V5.amb.id, h_from)
		var vv = app.sim.ambValue(V5.amb.id, h)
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
		for a in app.sim.AMB:
			var done = false
			for dd in V5.ambDone:
				if dd.id == a[0] and dd.ok:
					done = true
			if done:
				continue
			var b = UI.button("%s %s" % [a[1], a[2]], func(): app.sim.pickAmbition(a[0]); app.render())
			b.tooltip_text = a[3]
			fl.add_child(b)
		amb.add_child(fl)
	v.add_child(UI.card(amb))
	if app.sim.role_kind() == "mayor":
		_mayor_levers(v)
		return
	if app.sim.role_kind() == "premier":
		_premier_levers(v)
	# quick plans
	var qp = UI.section("Quick plans")
	qp.add_child(UI.note("Each sets your levers and starts a project list. Same seed = same weather, elections and shocks, so plans compare fairly."))
	var fl2 = HFlowContainer.new()
	for k in app.sim.PRESETS:
		fl2.add_child(UI.button(app.sim.PRESETS[k].label, func(): app.sim.applyPreset(k); app.sim.st.last.fin = app.sim.finance(app.sim.st.last.m, app.sim.st.last.net, app.sim.st.life, true); app.render()))
	qp.add_child(fl2)
	v.add_child(UI.card(qp))
	# money
	app.money_box = VBoxContainer.new()
	v.add_child(UI.card(app.money_box))
	app._refresh_money()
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
	_slider(fs, "go", Region.f("{commuter_trains} frequency"), 60, 160, 5, func(x): return "%d%%" % roundi(x), Region.f("Of 2026 {commuter} service. Each 10% costs about $0.1B a year to run."))
	var integ = CheckBox.new()
	integ.text = Region.f("Full fare integration (one fare across {fare_systems})")
	integ.button_pressed = JS.truthy(p.integ)
	integ.toggled.connect(func(on): app._undo_push("Fare integration"); app.sim.st.pol.integ = 1 if on else 0; app.debounce = .1)
	fs.add_child(integ)
	v.add_child(UI.card(fs))
	var evs = UI.section("Electric vehicles")
	_slider(evs, "ev", "EV incentives & public chargers", 0, 2, .1, func(x): return "$%sB/yr" % JS.fixed_str(x, 1), "EVs are %d%% of cars on the road." % roundi(app.sim.evShare(st.year) * 100))
	v.add_child(UI.card(evs))
	var rt = UI.section("Revenue tools")
	rt.add_child(UI.note(("The %s government blocks some tools." % app.sim.PROV_PARTIES[st.prov.party].name) if bans.size() and not st.sandbox else Region.f("{state} allows all tools.")))
	var tl = [["fuel", "Regional fuel tax", 0, 30, 1, func(x): return "%d¢/L" % roundi(x)], ["toll", "Tolls on 400-series highways", 0, .2, .01, func(x): return "$%s/km" % JS.fixed_str(x, 2)],
		["cordon", "Downtown congestion charge", 0, 25, 1, func(x): return "$%d/day" % roundi(x)], ["park", "Commercial parking levy", 0, 1500, 50, func(x): return "$%d/space/yr" % roundi(x)],
		["hst", "Regional sales tax", 0, 2, .25, func(x): return "%s pts" % JS.fixed_str(x, 2)], ["reg", "Vehicle registration tax", 0, 300, 10, func(x): return "$%d/yr" % roundi(x)],
		["dc", "Transit development charge", 0, 40, 1, func(x): return "$%dk/home" % roundi(x)], ["lvc", "Land value capture near stations", 0, 50, 5, func(x): return "%d%%" % roundi(x)]]
	var f: Dictionary = st.last.fin
	var pain = app.sim.painOf()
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
	ap.toggled.connect(func(on): app.sim.st.autoPause = on)
	gs.add_child(ap)
	gs.add_child(UI.note("Seed %d · scenario: %s · ends in %d" % [st.seed, app.sim.scn(st.get("scn", "free")).label, st.horizon]))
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
	sl.drag_started.connect(func(): app._undo_push(label))
	sl.value_changed.connect(func(x):
		d[key] = x
		val.text = fmt.call(x)
		app.debounce = .25)
	parent.add_child(sl)
	parent.add_child(UI.note(help))


func _role_card(v: VBoxContainer) -> void:
	var sec = UI.section("")
	sec.add_child(UI.heading({"chief": "🚦", "premier": "🏛️", "mayor": "🏙️"}[app.sim.role_kind()] + " You are " + app.sim.role_title(), 19))
	var goals = {
		"chief": Region.f("Run the region's transit and roads money, fund any project, and keep the cities and {state} on side."),
		"premier": Region.f("You run {agency} and the {sub_adj_lc} highway program as well as the regional authority. Your choices decide what gets built across {province}, and the voters decide whether you stay."),
		"mayor": Region.f("Your city's money and your city's projects are yours. {state} and the regional authority are run by others; win them over with results, and win your elections every four years."),
	}
	sec.add_child(UI.note(goals[app.sim.role_kind()]))
	if app.sim.stakes():
		var sc = app.sim.score()
		var sl = UI.label("⭐ Score %d / 1000   ·   riders %d · %s %d · money %d · approval %d" % [sc.total, sc.riders, "traffic" if sc.has("traffic") else "commutes", sc.commute, sc.money, sc.votes], 15, UI.HEAD_INK, true)
		if sc.has("traffic"):
			sl.tooltip_text = "Riders (up to 300) and traffic (up to 200) score what you changed against the do-nothing forecast: doing nothing earns 100 and 70. Money and approval are up to 250 each."
			sl.mouse_filter = Control.MOUSE_FILTER_PASS
		sec.add_child(sl)
		for gl in app.sim.goals():
			sec.add_child(UI.label("%s %s  (now %s)" % ["✅" if gl.met else "⬜", gl.text, gl.now], 14, UI.GOOD if gl.met else UI.INK, true))
		sec.add_child(UI.note({"chief": Region.f("You lose your job if approval drops below 38%% at the {leader_title}'s review every four years, or if debt passes $%dB.") % roundi(app.sim.BROKE_DEBT),
			"premier": "You need %d%% approval on election night to stay. Debt over $%dB also ends your time in office." % [roundi(app.sim.WIN_APPR), roundi(app.sim.BROKE_DEBT)],
			"mayor": "You need %d%% approval on election night to stay. Debt over $%dB also ends your time in office." % [roundi(app.sim.WIN_APPR), roundi(app.sim.BROKE_DEBT)]}[app.sim.role_kind()]))
	var res: Array = app.sim.st.get("role", {}).get("results", [])
	if res.size():
		var w = res.filter(func(r): return r.won).size()
		sec.add_child(UI.label("Elections: won %d of %d" % [w, res.size()], 14, UI.GOOD if w == res.size() else UI.WARN))
	v.add_child(UI.card(sec))


func _mayor_levers(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	var ci = app.sim.role_city()
	var p: Dictionary = st.role.pol
	var pot: Dictionary = st.get("pots", {}).get("city:" + app.sim.CITIES[ci].id, {"t": 0.0, "r": 0.0})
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
	h.add_child(UI.button("💡 Propose a transit project", func(): app._undo_push("Proposal"); app.sim.propose_own("t"); app.render(); app.tabs.current_tab = 1))
	h.add_child(UI.button("💡 Propose a road project", func(): app._undo_push("Proposal"); app.sim.propose_own("r"); app.render(); app.tabs.current_tab = 1))
	ideas.add_child(h)
	ideas.add_child(UI.note("Fund your city's projects from the Projects tab. Regional lines are up to the Transportation Authority."))
	v.add_child(UI.card(ideas))


func _premier_levers(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	var sec = UI.section(Region.n("state"))
	_dslider(sec, st.prov, "split", Region.f("{sub_adj} capital: highways ↔ transit"), 0, 1, .05, func(x): return "%d%% transit" % roundi(x * 100), Region.f("Each year %s goes to {agency} transit and {sub_adj_lc} highways in this split.") % UI.money(st.last.fin.get("provCap", 0.0)))
	sec.add_child(UI.label("Tools you allow the region to use", 14))
	var fl = HFlowContainer.new()
	for t in [["fuel", "Fuel tax"], ["toll", "Highway tolls"], ["cordon", "Congestion charge"], ["park", "Parking levy"], ["hst", "Sales tax"], ["reg", "Registration tax"]]:
		var cb = CheckBox.new()
		cb.text = t[1]
		cb.button_pressed = not JS.truthy(st.prov.bans.get(t[0]))
		cb.toggled.connect(func(on):
			app._undo_push(t[1])
			if on:
				st.prov.bans.erase(t[0])
			else:
				st.prov.bans[t[0]] = 1
			app.debounce = .25)
		fl.add_child(cb)
	sec.add_child(fl)
	sec.add_child(UI.note("Allowing a tool doesn't switch it on. It lets the Revenue tools below be used. Voters notice either way."))
	var h = HBoxContainer.new()
	h.add_child(UI.button(Region.f("💡 New {agency} project"), func(): app._undo_push("Proposal"); app.sim.propose_own("t"); app.render(); app.tabs.current_tab = 1))
	h.add_child(UI.button("💡 New highway project", func(): app._undo_push("Proposal"); app.sim.propose_own("r"); app.render(); app.tabs.current_tab = 1))
	sec.add_child(h)
	v.add_child(UI.card(sec))


# ================================================================ projects
func _proj_card(p: Dictionary) -> Control:
	var st: Dictionary = app.sim.st
	var s: Dictionary = st.proj[p.id]
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var top = HBoxContainer.new()
	var l = app.sim.LINE_BY_PROJ.get(p.id)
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
		pb.value = app.sim.projProgress(p.id) * 100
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
		meta.append(app.sim.byName(s.by))
		meta.append("Spent %s of %s" % [UI.money(s.spent), UI.money(s["true"])])
		meta.append("Planned %d%s" % [exp_y, (" → now ~%d" % (exp_y + int(s.extra))) if s.get("lateNews") else ""])
		var fc: Dictionary = CapitalQueue.forecast(app.sim, s.by, p.side).get(p.id, {})
		if fc.size() and not fc.paid_now:
			# the budget is used up by older projects: say so, since the bar will not move
			var wl = UI.label("⏳ Waiting for money: %s. %s" % [CapitalQueue.wait_reason(fc), ("Expected %s." % CapitalQueue.when_text(app.sim, fc.open)) if fc.open > 0 else "No opening date at this year's capital."], 13, UI.BAD, true)
			if s.by == "you" and s.spent <= 0.0:
				wl.text += " Nothing is spent yet, so cancelling costs nothing."
			v.add_child(wl)
		elif fc.get("share", 1.0) < 1.0:
			v.add_child(UI.label("⚠ Your capital is overbooked: this project gets %d%% of what it needs this year, so it runs slower and costs a bit more. %s." % [roundi(fc.share * 100), CapitalQueue.opens_text(app.sim, fc.open, "Expected") if fc.open > 0 else "No opening date at this year's capital"], 13, UI.WARN, true))
		elif fc.get("open", -1) > 0 and fc.open != exp_y + (int(s.extra) if s.get("lateNews") else 0):
			meta.append("Expected " + CapitalQueue.when_text(app.sim, fc.open))
		if s.by == "you":
			btn = UI.button("Cancel", func(): app._cancel(p.id))
	elif s.status == "proposed":
		v.add_child(UI.note(p.desc))
		var ft: Dictionary = CapitalQueue.fit(app.sim, p)
		if ft.size():
			# yearly need against uncommitted money, never total cost (President review, playtest 7)
			if ft.fits:
				meta.append("✓ Fits: needs %s/yr, %s/yr uncommitted" % [UI.money(ft.need), UI.money(ft.free)])
			elif UI.money(ft.need) == UI.money(ft.free):
				meta.append("Needs a little more than the %s/yr uncommitted" % UI.money(ft.free))
			else:
				meta.append("Needs %s/yr, %s/yr uncommitted" % [UI.money(ft.need), UI.money(ft.free)])
		meta.append("Budget %s" % UI.money(p.cost))
		meta.append("%d yrs planned" % int(p.yrs))
		if p.get("opex"):
			meta.append("Runs %s/yr" % UI.money(p.opex))
		if p.side == "t" and l:
			var m0: Dictionary = app.get_meta("fc_m0", {})
			var fc: Dictionary = app.sim.forecastProject(p.id, m0)
			if fc.size():
				var riders: int = int(fc.perDay)
				var grade_col: Color = UI.GOOD if String(fc.grade) in ["A", "B"] else (UI.WARN if String(fc.grade) == "C" else UI.BAD)
				v.add_child(UI.label("Forecast ≈ %sk riders/day · %sk new trips · Value %s · %s" % [
					JS.fixed_str(riders / 1000.0, 0 if riders >= 10000 else 1),
					JS.fixed_str(float(fc.newTrips) / 1000.0, 1 if int(fc.newTrips) < 10000 else 0),
					fc.grade, fc.gradeText], 13, grade_col, true))
		var srcs = app.sim.fund_sources(p.id)
		if srcs.size():
			for src in srcs:
				var hy: Dictionary = CapitalQueue.forecast(app.sim, src[0], p.side, {"id": p.id, "cost": p.cost, "yrs": p.yrs}).get(p.id, {})
				if hy.size() and hy.paid_now and hy.share < 1.0:
					meta.append("If funded %snow: overbooks your capital (every project gets %d%%), %s" % [("from " + src[1] + " ") if srcs.size() > 1 else "", mini(99, roundi(hy.share * 100)), CapitalQueue.opens_text(app.sim, hy.open)])
				elif hy.size() and not hy.paid_now:
					meta.append("If funded %snow: waits (%s), %s" % [("from " + src[1] + " ") if srcs.size() > 1 else "", CapitalQueue.wait_reason(hy), CapitalQueue.opens_text(app.sim, hy.open)])
			var hb = HBoxContainer.new()
			for src in srcs:
				hb.add_child(UI.button("Fund it" if srcs.size() == 1 else "Fund from " + src[1], func(): app._fund_click(p.id, src[0])))
			v.add_child(hb)
		else:
			meta.append("Not your call: %s decides" % app.sim.byName(p.by))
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
				app.map.fly_to(app.map.world.P(mid[0], mid[1]), 12))
		c.tooltip_text = "Click to show it on the map"
	return c


func _proj_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	var by_line: bool = bool(app.settings._prefs().get("proj_by_line", false))
	var tog = HBoxContainer.new()
	tog.add_child(UI.button("By line" if not by_line else "By project", func():
		app.settings._pref_set("proj_by_line", not by_line)
		app.render_pane()))
	tog.get_child(0).tooltip_text = "Switch between project cards and a list of every transit line"
	v.add_child(tog)
	if by_line:
		_lines_overview(v)
		return
	if st.get("last"):
		app.set_meta("fc_m0", app.sim.travel(app.sim.network()))
	var groups = [
		["Transit you can fund", "", func(p): return p.side == "t" and st.proj[p.id].status == "proposed" and p.by != "fed"],
		["Roads you can fund", "", func(p): return p.side == "r" and st.proj[p.id].status == "proposed"],
		["New projects in progress", Region.f("Projects started by you, {agency}, {province} and the cities."), func(p): return st.proj[p.id].status == "building" and not st.proj[p.id].get("official")],
		["Under construction", Region.f("Paid for by {province}, {nation_long} and {core_city}. Each opens on its official date at the earliest and usually slips. {agency} delivery reform: %d%%.") % roundi(st.reform * 100), func(p): return st.proj[p.id].get("official") and st.proj[p.id].status == "building" and p.by != "fed"],
		[Region.n("hsr"), Region.n("hsr_desc"), func(p): return p.by == "fed"],
		["Open or cancelled", "", func(p): return st.proj[p.id].status == "open" or st.proj[p.id].status == "cancelled"],
	]
	var seen = {}
	var fundable := []
	for p in app.sim.PJ:
		if st.proj[p.id].status == "proposed" and p.by != "fed" and CapitalQueue.fit(app.sim, p).size():
			fundable.append(p)
	# proposals that fit this year's uncommitted money first, then smallest yearly need
	var order: Array = app.sim.PJ.filter(func(p): return not fundable.has(p))
	var fsort := fundable.duplicate()
	fsort.sort_custom(func(a, b):
		var fa: Dictionary = CapitalQueue.fit(app.sim, a)
		var fb: Dictionary = CapitalQueue.fit(app.sim, b)
		if fa.fits != fb.fits:
			return fa.fits
		return fa.need < fb.need)
	order = fsort + order
	var nfit := fundable.filter(func(p): return CapitalQueue.fit(app.sim, p).fits).size()
	if fundable.size() and nfit == 0:
		var fr: Dictionary = CapitalQueue.fit(app.sim, fundable[0])
		v.add_child(UI.label("Nothing fits this year: projects already building take your capital (%s/yr left uncommitted). New ones would wait or slow the others down. Money frees up as projects open. Meanwhile, the Plan tab's fares, service levels, tolls and taxes change results without capital." % UI.money(fr.free), 13, UI.WARN, true))
	for g in groups:
		v.add_child(UI.heading(g[0], 19))
		if g[1] != "":
			v.add_child(UI.note(g[1]))
		var n = 0
		for p in order:
			if seen.has(p.id + g[0]):
				continue
			if g[2].call(p):
				seen[p.id + g[0]] = true
				v.add_child(_proj_card(p))
				n += 1
		if n == 0:
			v.add_child(UI.note("None right now."))
	if app.has_meta("fc_m0"):
		app.remove_meta("fc_m0")


## Every transit line with riders, running cost and a downtown crowding flag.
func _lines_overview(v: VBoxContainer) -> void:
	v.add_child(UI.heading("By line", 19))
	v.add_child(UI.note("Open and building transit lines. Click a row to fly the map there. Crowded means the line serves downtown while downtown trains are over capacity."))
	var st: Dictionary = app.sim.st
	var rows: Array = []
	for l in app.sim.LINES:
		if l.kind == "bus":
			continue
		var s: String = app.sim.pstatus(l.proj) if l.get("proj") else String(l.get("status", ""))
		if s != "open" and s != "building":
			continue
		var riders := 0
		if s == "open" and st.get("last") and st.last.get("net"):
			riders = app.sim.ridersOn(l, st.last.net, st.last.m)
		var p: Dictionary = app.sim.PI.get(l.get("proj", ""), {})
		var opex: float = float(p.get("opex", 0.0))
		var cpr := 0.0
		if riders > 0 and opex > 0.0:
			cpr = opex * 1e9 / (float(riders) * 300.0)
		var crowded: bool = s == "open" and float(st.get("crowd", 1.0)) > 1.0 and l.get("zs", []).has(0)
		rows.append({"l": l, "s": s, "riders": riders, "opex": opex, "cpr": cpr, "crowded": crowded, "name": String(l.get("name", p.get("name", l.id)))})
	rows.sort_custom(func(a, b):
		if a.s != b.s:
			return a.s == "open"
		return a.riders > b.riders)
	if rows.is_empty():
		v.add_child(UI.note("No transit lines are open or building yet."))
		return
	for row in rows:
		var l: Dictionary = row.l
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		var top = HBoxContainer.new()
		top.add_child(UI.swatch(Color(l.color), 14))
		var nm = UI.label(row.name, 15, UI.INK, true)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_child(UI.label("Open" if row.s == "open" else "Building", 12, UI.GOOD if row.s == "open" else UI.WARN))
		box.add_child(top)
		var bits: Array = []
		if row.s == "open":
			bits.append("%sk riders/day" % JS.fixed_str(row.riders / 1000.0, 0 if row.riders >= 10000 else 1))
		if row.opex > 0.0:
			bits.append("runs %s/yr" % UI.money(row.opex))
		if row.cpr > 0.0:
			bits.append("$%s per rider" % JS.fixed_str(row.cpr, 2))
		if row.crowded:
			bits.append("crowded downtown")
		box.add_child(UI.label(" · ".join(PackedStringArray(bits)) if bits.size() else "No rider count yet", 13, UI.BAD if row.crowded else UI.MUT, true))
		var card = UI.card(box)
		card.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and l.get("pts") and l.pts.size():
				var mid: Array = l.pts[int(l.pts.size() / 2.0)]
				app.map.fly_to(app.map.world.P(mid[0], mid[1]), 12))
		card.tooltip_text = "Click to show it on the map"
		v.add_child(card)


# ================================================================ players
func _players_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	var f: Dictionary = st.last.fin
	v.add_child(UI.heading("Who's playing", 19))
	v.add_child(UI.note(Region.f("Built-in personalities run the cities, {state}, {nation} and {agency}. Each sets its policy at the start of its term and reacts to how things are going.")))
	var bl = []
	for k in st.prov.bans:
		if st.prov.bans[k]:
			bl.append(k)
	var P: Dictionary = app.sim.PROV_PARTIES[st.prov.party]
	var F: Dictionary = app.sim.FED_PARTIES[st.fed.party]
	v.add_child(_agent(Region.n("state_gov"), "%s · %s" % [st.prov.leader, P.name], st.prov.statement,
		"Capital %s/yr · %d%% transit · blocks: %s · next election by %d" % [UI.money(f.provCap), roundi(st.prov.split * 100), ", ".join(PackedStringArray(bl)) if bl.size() else "nothing", st.prov.next]))
	v.add_child(_agent(Region.n("nation_gov"), "%s · %s" % [st.fed.leader, F.name], st.fed.statement,
		"Immigration %d%% of today's level · transit fund %s/yr · roads %s/yr · EV mandate %d%% · Alto %s · next election %d" % [roundi(st.fed.get("imm", 1.0) * 100), UI.money(f.fedT), UI.money(f.fedR), roundi(st.fed.get("evm", 0.0) * 100), app.sim.pstatus("f_alto2"), st.fed.next]))
	var pri = []
	for id in st.mx.priorities.slice(0, 4):
		pri.append(app.sim.PI[id].name if app.sim.PI.has(id) else id)
	v.add_child(_agent(Region.n("agency"), Region.f("{sub_adj} transit agency"), st.mx.statement, "Priorities: %s · reform effort %d/3 · reform index %d%%" % [", ".join(PackedStringArray(pri)), st.mx.reformInvest, roundi(st.reform * 100)]))
	for ci in app.sim.CITIES.size():
		var c: Dictionary = app.sim.CITIES[ci]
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
	if not FileAccess.file_exists(app.RUNS_PATH):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(app.RUNS_PATH))
	return d if d is Array else []


func _trends_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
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
	# the do-nothing forecast, year by year, as an amber line
	var base: Array = []
	if app.sim.impact().ok:
		base = st.v8.base.slice(0, st.hist.size())
		var fl = HBoxContainer.new()
		fl.add_child(UI.swatch(ImpactView.FORECAST))
		fl.add_child(UI.label("Amber: the do-nothing forecast (this game without you)", 12, UI.MUT))
		v.add_child(fl)
	var g = GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for s in app.SERIES:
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
		if base.size() == st.hist.size() and base.size() > 1 and base[0].has(key):
			cmp.append({"label": "Do-nothing forecast", "values": base.map(func(b): return _sval(b, key, mul)), "color": ImpactView.FORECAST})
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


func _ledger_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	app.sim.v5Ensure()
	v.add_child(UI.heading("Ledger", 19))
	v.add_child(UI.note("Your decisions, ambitions and the big moments of this game."))
	var ach = UI.section("Achievements")
	var got = []
	for a in app.sim.ACH:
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


func _zone_pane(v: VBoxContainer) -> void:
	var st: Dictionary = app.sim.st
	if app.sel_zone < 0:
		v.add_child(UI.heading("Places", 19))
		v.add_child(UI.note("Click a circle on the map to see how that part of the region is doing."))
		return
	var i = app.sel_zone
	var m: Dictionary = st.last.m
	var z: Dictionary = st.z[i]
	var d = app.sim.ZD[i]
	v.add_child(UI.heading(d.name, 22))
	var intro = Places.intro(String(d.id))
	if intro != "":
		v.add_child(UI.note("📍 " + intro))
	var g = GridContainer.new()
	g.columns = 2
	var hh: Dictionary = st.hh.zones[i] if st.get("hh") else {}
	var rows = [["People", "%sM (was %sM in 2026)" % [JS.fixed_str(z.pop, 2), JS.fixed_str(d.pop, 2)]], ["Jobs", "%sM" % JS.fixed_str(z.jobs, 2)],
		["Average commute", "%s min" % JS.fixed_str(m.avgT[i], 1)], ["Transit share", "%s%%" % JS.fixed_str(m.share[i] * 100, 1)], ["Walking & cycling", "%s%%" % JS.fixed_str(m.act[i] * 100, 1)],
		["Rush-hour delay", "+%d%%" % roundi((st.tti[i] - 1) * 100)], ["Average home price", "$%sM" % JS.fixed_str(app.sim.homePrice(i), 2)], ["Bike lanes", "%d km" % roundi(z.bike)],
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
	v.add_child(UI.button("Zoom to it", func(): app.map.fly_to(app.map.world.P(d.lo, d.la), 14)))


# ================================================================ festivals
## The next few weeks of festivals, with a button to go and look.
func _whats_on(v: VBoxContainer) -> void:
	var sec = UI.section("📅 What's on")
	var list = Festivals.upcoming(int(app.sim.st.clock.day), 45)
	if list.is_empty():
		sec.add_child(UI.note("Nothing big in the next few weeks."))
	for e in list.slice(0, 5):
		var f: Array = e[1]
		var row = HBoxContainer.new()
		var txt = "%s %s · %s · %s" % [Festivals.ICON.get(f[6], "🎉"), f[1], f[2], "on now" if e[0] == 0 else Festivals.date_text(f)]
		var lb = UI.label(txt, 14, UI.GOOD if e[0] == 0 else UI.INK, true)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lb)
		row.add_child(UI.button("Go", app._go_festival.bind(f)))
		sec.add_child(row)
	sec.add_child(UI.note("Dates are approximate. Festivals change where people go, not the yearly numbers."))
	v.add_child(UI.card(sec))


# ================================================================ v6: challenges
func _chal_card(v: VBoxContainer) -> void:
	app.sim.v6Ensure()
	var C = app.sim.st.v6.chal
	var stars: Dictionary = app._prefs().get("stars", {})
	if C:
		var d = app.sim.chalById(C.id)
		var sec = UI.section("%s Challenge: %s" % [d[1], d[2]])
		sec.add_child(UI.label(d[3], 14, UI.INK, true))
		var s: String
		if C.get("done"):
			s = ("★".repeat(C.stars) + "☆".repeat(3 - C.stars) + " · done in %d" % C.done) if C.stars else "Failed"
		else:
			s = "%d years left · 2 stars if done by %d, 3 stars with approval of 55%% or more" % [d[4] - app.sim.st.year, d[4] - 5]
		sec.add_child(UI.note(s))
		v.add_child(UI.card(sec))
		return
	if app.sim.st.year > 2027:
		return
	var sec = UI.section("⭐ Take a challenge")
	sec.add_child(UI.note("Optional. Pick one now and earn up to three stars. Your best stars are kept on this computer."))
	var g = HFlowContainer.new()
	for x in app.sim.challenges():
		var best: int = int(stars.get(x[0], 0))
		var b = UI.button("%s %s%s" % [x[1], x[2], (" " + "★".repeat(best)) if best else ""], func(): app.sim.pickChallenge(x[0]); app._save(); app.render_pane())
		b.tooltip_text = "%s by %d" % [x[3], x[4]]
		g.add_child(b)
	sec.add_child(g)
	v.add_child(UI.card(sec))


func _chal_notify() -> void:
	app.sim.v6Ensure()
	var C = app.sim.st.v6.chal
	if C and C.get("toast"):
		C.toast = 0
		var d = app.sim.chalById(C.id)
		var stars: Dictionary = app._prefs().get("stars", {})
		if int(stars.get(C.id, 0)) < C.stars:
			stars[C.id] = C.stars
			app._pref_set("stars", stars)
		app._toast("%s Challenge complete — %s" % ["⭐".repeat(C.stars), d[2]])
		app.audio.play("chime")
