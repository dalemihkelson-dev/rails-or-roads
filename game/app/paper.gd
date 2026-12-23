extends RefCounted
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")
## The city newspaper, street news and ambient chatter.
## Pure code move out of main.gd; `app` is the main node (state lives there).


var app


func _init(main) -> void:
	app = main

# ================================================================ news & ledger
func _news_pane(v: VBoxContainer) -> void:
	v.add_child(UI.heading("News", 19))
	var n = 0
	var rows: Array = []
	for b in app.toast_backlog:
		rows.append({"y": b.y, "txt": b.txt})
	rows.append_array(app.sim.st.news)
	for item in rows:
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


# ================================================================ v6: newspaper




func _paper_auto() -> void:
	app.sim.v6Ensure()
	var y: int = app.sim.st.year
	if app.sim.st.v6.paperY == y or app._prefs().get("paper_off", false) or app.sim.st.over or app._modal_open():
		return
	var op = false
	for id in app.sim.st.get("justOpened", []):
		if app.sim.PI.has(id) and app.sim.PI[id].get("line"):
			op = true
	if y > 2026 and (y % 5 == 0 or op):
		app.set_speed(0)
		_paper()


static func _split_lead(s: String) -> Array:
	var re = RegEx.create_from_string("^(.+?[.!?])\\s+(.*)$")
	var m = re.search(s)
	return [m.get_string(1), m.get_string(2)] if m else [s, ""]


## One ALSO THIS YEAR line. A resident quote keeps its speaker ("…” · Name, 34, Zone), so it
## doesn't read as an unattributed fragment (playtest 7).
static func _also_line(t: String) -> String:
	var at := t.rfind("” · ")
	if not t.begins_with("“") or at < 0:
		return _split_lead(t)[0]
	var q: String = t.substr(1, at - 1)
	var first: String = _split_lead(q)[0]
	return "“%s%s” · %s" % [first, "…" if first.length() < q.length() else "", t.substr(at + 4)]


static func _news_pri(t: String) -> int:
	var tl = t.to_lower()
	for pr in [[5, "(opens|open\\b|ribbon)"], [4, "(strike|blackout|flood|derail|stabbing|failure)"], [3, "(elect|premier|mayor|wins)"], [2, "(challenge|ambition|chose)"]]:
		if RegEx.create_from_string(pr[1]).search(tl):
			return pr[0]
	return 1


func _paper() -> void:
	var st: Dictionary = app.sim.st
	if st.hist.is_empty():
		return
	app.sim.v6Ensure()
	var y: int = st.year
	var r = app.sim.Rg([st.seed, "paper", y])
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
	var tm: Array = Region.paper("teams")[int(floor(r.n() * Region.paper("teams").size()))]
	var cl: String = Region.paper("classifieds")[int(floor(r.n() * Region.paper("classifieds").size()))]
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
	var mast = UI.label(Region.paper("masthead"), 40, ink)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mast)
	var sub = UI.label(Region.paper("towns"), 12, ink)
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
		c1.add_child(UI.label(_also_line(t), 13, ink, true))
	var c2 = VBoxContainer.new()
	c2.add_child(UI.label("BY THE NUMBERS", 12, ink))
	var dd = func(a: float, b: float, f: Callable, good_up: bool) -> Array:
		var x = a - b
		return ["%s %s%s" % [f.call(a), "▲" if x >= 0 else "▼", f.call(absf(x))], UI.GOOD if (x > 0) == good_up else UI.BAD]
	var nums = [["People", dd.call(h.pop, p.pop, func(q): return JS.fixed_str(q, 2) + "M", true)], ["Transit share", dd.call(h.share * 100, p.share * 100, func(q): return JS.fixed_str(q, 1) + "%", true)],
		["Rush-hour delay", dd.call((h.tti - 1) * 100, (p.tti - 1) * 100, func(q): return str(JS.jround(q)) + "%", false)], ["Commute", dd.call(h.avgT, p.avgT, func(q): return JS.fixed_str(q, 1) + "m", false)],
		["Debt", [app.sim.B(h.debt), ink]], ["Approval", ["%d%%" % JS.jround(h.appr), ink]]]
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
	var who = "A reader, " + Region.paper("reader_town")
	if ag:
		if ag.log.size():
			letter = ag.log[0].txt
		who = "%s, %s" % [ag.n, app.sim.zn(ag.h) if ag.get("h") != null else Region.paper("reader_town")]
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
	auto.button_pressed = not app._prefs().get("paper_off", false)
	auto.toggled.connect(func(on): app._pref_set("paper_off", not on))
	auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(auto)
	foot.add_child(UI.button("Back to work", app._close_modal))
	v.add_child(foot)
	app.audio.play("paper")
	var panel = app._modal(v, 820)
	var ps = UI.card_style(paper_bg)
	ps.set_content_margin_all(26)
	ps.shadow_color = Color(0, 0, 0, .3)
	ps.shadow_size = 20
	panel.add_theme_stylebox_override("panel", ps)
	st.v6.paperY = y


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
		lines.append("🛣 Highway tolls start: blue gantries over %s. Long trips shift to %s trains." % [Region.n("hwy_tolls"), Region.n("commuter")])
	elif b.toll <= 0 and a.toll > 0:
		lines.append("🛣 Highway tolls are gone: the gantries came down and the highways fill up again.")
	if b.lanes > a.lanes:
		lines.append("🚌 New red bus lanes on %d routes: buses there run faster." % (b.lanes - a.lanes))
	var h: Array = app.sim.st.get("hist", [])
	if h.size() >= 2:
		var s0 = float(h[-2].get("share", 0.0))
		var s1 = float(h[-1].get("share", 0.0))
		if absf(s1 - s0) >= .01:
			lines.append("🚆 %s of trips are on transit now (was %s): you'll see %s on platforms and buses." % [app._pct(s1), app._pct(s0), "more people" if s1 > s0 else "fewer people"])
	for t in lines:
		app._toast(t)


func _chatter_lines() -> Dictionary:
	return {
	"car": ["Stuck on %s again. Forty minutes to go six kilometres." % Region.n("main_hwy"), "Gas went up again. Thinking about the train.", "Found parking downtown! Only $28.", "Highway's moving today, for once."],
	"transit": ["The new line saves me 15 minutes each way!", "Packed train again this morning.", "Reading a whole book a week on %s." % Region.n("commuter"), "Bus came on time. Small miracles."],
	"walk": ["Walked to the bakery and the library this morning.", "The new sidewalks are great.", "Love being able to walk to school."],
	"bike": ["Protected bike lanes all the way to work now!", "Biked past a two-kilometre traffic jam.", "Need more bike parking at the station."],
	"wfh": ["Working from home, the café downstairs knows my order.", "Three days at home, two downtown."],
	"none": ["Took the grandkids to the museum on the subway.", "Wheel-Trans was right on time today."],
}


func _chatter() -> void:
	var ag: Array = app.sim.st.agents
	if ag.is_empty():
		return
	var a = ag[randi() % ag.size()]
	var txt: String
	if a.log.size() and randf() < .5:
		txt = a.log[0].txt
	else:
		var chatter: Dictionary = _chatter_lines()
		var opts: Array = chatter.get(a.mode, chatter.car)
		txt = opts[randi() % opts.size()]
	app.city3d.say(int(a.h), "%s: %s" % [a.n.split(" ")[0], txt])


func _day_weather() -> void:
	if not app.city3d.visible or app.city3d.weather != "clear":
		return
	var d = int(app.sim.st.clock.day)
	var winter = d < 60 or d > 335
	if randf() < (.012 if winter else .006):
		app.city3d.set_weather("snow" if winter else "rain", randf_range(25, 60))
