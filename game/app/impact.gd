extends RefCounted
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")
## "What you changed" (your game against the do-nothing forecast, sim_v8.gd) and funding
## deals (sim_v9.gd): the Plan cards, the offer dialog and the lines other screens borrow.
## `app` is the main node (state lives there).

const FORECAST := Color("#d9941e")
const FORECAST_HELP := "The do-nothing forecast is this same game (same seed, weather, elections and shocks) played without you: no levers moved, nothing funded, the advisors' default on every decision. The difference is what you changed."

## label, history key, decimals shown, multiplier, unit after the difference, +1 if more is better
const ROWS := [
	["Transit share", "share", 1, 100.0, " pts", 1],
	["Rush-hour delay", "tti", 1, 100.0, " pts", -1],
	["Average commute", "avgT", 1, 1.0, " min", -1],
	["Transport CO₂", "co2", 2, 1.0, " Mt", -1],
	["Household transport cost", "hhCost", 0, 1.0, "", -1],
	["Approval", "appr", 0, 1.0, " pts", 1],
	["Authority debt", "debt", 1, 1.0, "B", -1],
]

var app
var offer_shown := -1     # year of the offer already put in front of the player


func _init(main) -> void:
	app = main


static func signed(v: float, dec: int) -> String:
	var s := JS.fixed_str(absf(v), dec)
	if float(s) == 0.0:
		return s
	return ("+" if v > 0 else "−") + s


## One row of "what you changed" as plain values: {label, you, base, diff, good} (good: 1, 0, -1).
static func row(sim, r: Array) -> Dictionary:
	var I: Dictionary = sim.impact()
	if not I.ok:
		return {}
	var h: Dictionary = sim.st.hist[-1]
	var key: String = r[1]
	var d: float = float(I.get(key, 0.0)) * float(r[3])
	var you: float = float(h.get(key, 0.0))
	var base: float = float(I.base.get(key, 0.0))
	var fmt := func(v: float) -> String:
		match key:
			"share": return JS.fixed_str(v * 100, 1) + "%"
			"tti": return "+%d%%" % roundi((v - 1) * 100)
			"avgT": return JS.fixed_str(v, 1) + " min"
			"co2": return JS.fixed_str(v, 1) + " Mt"
			"hhCost": return UI.dollars(v)
			"appr": return "%d%%" % roundi(v)
			"debt": return UI.money(v)
		return str(v)
	var ds := signed(d, int(r[2])) + str(r[4])
	if key == "hhCost":
		ds = ("+" if d > 0 else "−") + UI.dollars(absf(d)) if roundi(absf(d)) > 0 else "$0"
	elif key == "debt":
		ds = ("+" if d > 0 else "−") + UI.money(absf(d)) if absf(d) >= .005 else "$0"
	var zero: bool = float(JS.fixed_str(absf(d), int(r[2]))) == 0.0
	return {"label": r[0], "you": fmt.call(you), "base": fmt.call(base), "diff": ds, "good": 0 if zero else (1 if (d > 0) == (int(r[5]) > 0) else -1)}


## One sentence for the role card and the end-of-game screen. "" when there is no forecast.
static func summary(sim) -> String:
	var I: Dictionary = sim.impact()
	if not I.ok:
		return ""
	var parts := []
	for r in ROWS.slice(0, 2) + [ROWS[5]]:
		var x := row(sim, r)
		parts.append("%s %s" % [str(x.label).to_lower(), x.diff])
	return "What you changed, against the do-nothing forecast: %s." % ", ".join(PackedStringArray(parts))


## The Plan tab cards: the offer on the table, deals you hold, and what you changed.
func cards(v: VBoxContainer) -> void:
	_deals_card(v)
	_impact_card(v)


func _impact_card(v: VBoxContainer) -> void:
	var sim = app.sim
	if sim.st.hist.size() < 2 or not sim.impact().ok:
		return
	var sec = UI.section("📊 What you changed")
	var n = UI.note("Your region now, beside the do-nothing forecast for %d." % int(sim.st.year))
	n.tooltip_text = FORECAST_HELP
	n.mouse_filter = Control.MOUSE_FILTER_PASS
	sec.add_child(n)
	var g = GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 3)
	for t in ["", "You", "Do nothing", "Difference"]:
		g.add_child(UI.label(t, 12, UI.MUT))
	for r in ROWS:
		var x := row(sim, r)
		if x.is_empty():
			continue
		var nm = UI.label(x.label, 14, UI.INK)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(nm)
		g.add_child(UI.label(x.you, 14, UI.INK))
		g.add_child(UI.label(x.base, 14, UI.MUT))
		g.add_child(UI.label(x.diff, 14, [UI.BAD, UI.MUT, UI.GOOD][int(x.good) + 1]))
	sec.add_child(g)
	var c = UI.card(sec)
	c.tooltip_text = FORECAST_HELP
	v.add_child(c)


func _deal_progress(d: Dictionary) -> Control:
	var sim = app.sim
	var t: Array = sim.dealById(d.id)
	var s: Dictionary = sim.deal_status(d)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(UI.label("%s · %s" % [sim.deal_title(d), sim.deal_Who(d)], 15, UI.INK, true))
	box.add_child(UI.label(sim.deal_ask(d), 14, UI.INK, true))
	var kind: String = t[4]
	var line := ""
	var col: Color = UI.MUT
	if kind == "pledge":
		line = ("✅ Kept so far" if s.ok else "⚠ Breaks at year-end: " + s.text) + " · %s a year · %s paid" % [UI.money(float(d.pay)), UI.money(float(d.get("paid", 0.0)))]
		col = UI.GOOD if s.ok else UI.BAD
	elif kind == "result":
		line = "%s %s · %d year%s left · %s paid, %s at risk" % ["✅ On target:" if s.ok else "⬜ Not there yet:", s.text, maxi(0, int(d.by) - int(sim.st.year)), "" if int(d.by) - int(sim.st.year) == 1 else "s",
			UI.money(float(d.get("paid", 0.0))), UI.money(float(d.get("paid", 0.0)) * sim.DEAL_CLAWBACK)]
		col = UI.GOOD if s.ok else UI.WARN
	elif d.get("proj"):
		line = "✅ Paying %s a year towards %s until %d" % [UI.money(float(d.pay)), sim.PI[d.proj].name if sim.PI.has(d.proj) else "the project", int(d.until)]
		col = UI.GOOD
	else:
		line = "⬜ Start a transit project there by %d (Projects tab, or draw a line)" % int(d.by)
		col = UI.WARN
	box.add_child(UI.label(line, 13, col, true))
	return box


func _deals_card(v: VBoxContainer) -> void:
	var sim = app.sim
	if not sim._deals_on():
		return
	var offer = sim.deal_offer()
	var held: Array = sim.deals_active()
	var D: Dictionary = sim._deals()
	var sec = UI.section("🤝 Funding deals")
	var income: float = sim.deal_income("t") + sim.deal_income("r") + sim.deal_income("t", "mx")
	sec.add_child(UI.note("Others will put money into your capital for a promise or a result. You can hold %d at a time.%s%s" % [sim.DEAL_SLOTS,
		(" Deals pay you %s this year." % UI.money(income)) if income > 0 else "",
		(" Kept %d, broken or missed %d." % [int(D.kept), int(D.broken)]) if int(D.kept) + int(D.broken) > 0 else ""]))
	if offer:
		var ob = VBoxContainer.new()
		ob.add_theme_constant_override("separation", 4)
		ob.add_child(UI.label("Offer from %s: %s" % [sim.deal_who(offer), sim.deal_title(offer)], 15, UI.HEAD_INK, true))
		ob.add_child(UI.label(sim.deal_ask(offer), 14, UI.INK, true))
		ob.add_child(UI.label(sim.deal_gives(offer), 14, UI.INK, true))
		var h = HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var full: bool = held.size() >= sim.DEAL_SLOTS
		var yes = UI.button("Sign the deal", func(): accept())
		yes.disabled = full
		if full:
			yes.tooltip_text = "You already hold %d deals." % sim.DEAL_SLOTS
		h.add_child(yes)
		h.add_child(UI.button("Turn it down", func(): decline()))
		ob.add_child(h)
		ob.add_child(UI.note("The offer is withdrawn at the end of the year."))
		sec.add_child(UI.card(ob, UI.SOFT))
	for d in held:
		sec.add_child(UI.card(_deal_progress(d), UI.SOFT))
	if offer == null and held.is_empty():
		sec.add_child(UI.note("No offer this year. New ones arrive as the years pass."))
	v.add_child(UI.card(sec))


func accept() -> void:
	app._undo_push("Sign deal")
	if app.sim.deal_accept():
		var d: Dictionary = app.sim.deals_active()[-1]
		app.audio.play("chime")
		app._toast("🤝 Deal signed with %s. %s" % [app.sim.deal_who(d), app.sim.deal_gives(d)], true)
	app._close_modal()
	app._save()
	app.render()


func decline() -> void:
	app._undo_push("Turn down deal")
	app.sim.deal_decline()
	app._close_modal()
	app._save()
	app.render()


## True once per offer: the year it arrives, if nothing else is on screen.
func offer_fresh() -> bool:
	var o = app.sim.deal_offer()
	if o == null or int(o.y) == offer_shown or int(o.y) != int(app.sim.st.year):
		return false
	return not app._modal_open() and not (app.tutorial != null and app.tutorial.idx >= 0)


func offer_dialog() -> void:
	var sim = app.sim
	var o = sim.deal_offer()
	if o == null:
		return
	offer_shown = int(o.y)
	var t: Array = sim.dealById(o.id)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var h = HBoxContainer.new()
	h.add_child(UI.label(t[1], 40))
	var tv = VBoxContainer.new()
	tv.add_child(UI.label("%d · an offer from %s" % [int(sim.st.year), sim.deal_who(o)], 14, UI.MUT))
	tv.add_child(UI.heading(t[3], 24))
	h.add_child(tv)
	v.add_child(h)
	v.add_child(UI.label("They ask: " + sim.deal_ask(o), 15, UI.INK, true))
	v.add_child(UI.label("You get: " + sim.deal_gives(o), 15, UI.INK, true))
	var held: int = sim.deals_active().size()
	var hint: String = {"result": "The target is judged once, in %d, against the do-nothing forecast for that year." % int(o.by),
		"pledge": "Your word is checked at the end of every year. The Plan tab warns you before it breaks.",
		"start": "Any transit project of yours in that city counts, including a line you draw."}[t[4]]
	v.add_child(UI.note(hint + " You hold %d of %d deals." % [held, sim.DEAL_SLOTS]))
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var yes = UI.button("Sign the deal", func(): accept())
	yes.disabled = held >= sim.DEAL_SLOTS
	hb.add_child(yes)
	hb.add_child(UI.button("Turn it down", func(): decline()))
	hb.add_child(UI.button("Decide later this year", app._close_modal))
	v.add_child(hb)
	app.audio.play("bell")
	app._modal(v, 620)
