extends Control
const UI := preload("res://ui/ui.gd")
## A short, guided first year for new players. UI only: it reads the game
## state and never changes the simulation. Each step is a small advisor card
## that points at one control and moves on when the player does the thing.
## `app` is the main node.

const ADV := preload("res://ui/advisors.gd")
const PREF := "tutorial_done"

## [advisor, title, text, target, manual button label ("" = advances by itself)]
const STEPS := [
	["people", "Your goal", "Welcome! Your job is to grow transit use and keep people happy by 2050. You win by leaving the region better off. You lose if approval or money runs out.", "year", "Got it"],
	["money", "Read the budget", "These boxes track how the region is doing. Transit share is the share of trips made by bus or train. Rush-hour delay is extra time stuck in traffic. Debt is what the authority owes. Approval is how much people like you. Hover over any box to learn more.", "kpi", "Got it"],
	["transit", "Open Projects", "Ideas for new lines and roads live in the Projects tab. Click it to see what you could build.", "projtab", ""],
	["money", "Fund a project", "Pick a project in the list and press Fund it. Money is spent a little each year as it gets built.", "tabs", ""],
	["transit", "Draw a line", "Press Draw a line. Pick a cheaper type such as LRT or BRT busway (Subway costs the most), click the map to place stops, then press Start building. Or skip this step.", "draw", "Skip step"],
	["roads", "Next year", "Ready? Press Next year. The city moves forward one year.", "next", ""],
	["planet", "Read the report", "That was your first year. Press Advisors to hear how it went. Come back to the advisors every year. Good luck!", "advisors", "Finish"],
]

var app
var idx := -1
var card: PanelContainer
var glow: Panel
var lbl_who: Label
var lbl_step: Label
var lbl_text: Label
var btn_next: Button
var base := {}
var _t := 0.0


func _init(main) -> void:
	app = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 50
	visible = false


## True when the player has finished or skipped the tutorial before.
func done() -> bool:
	return bool(app.settings._prefs().get(PREF, false))


## Start on a brand-new game, unless done before or running headless.
func maybe_start() -> void:
	if DisplayServer.get_name() == "headless" or app.has_meta("no_tutorial") or done():
		return
	start()


## True when maybe_start() would show the tutorial.
func would_start() -> bool:
	return not (DisplayServer.get_name() == "headless" or app.has_meta("no_tutorial") or done())


func start() -> void:
	if DisplayServer.get_name() == "headless" or app.has_meta("no_tutorial"):
		return
	if card == null:
		_build()
	idx = -1
	visible = true
	_go(0)


func _build() -> void:
	glow = Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(1, 1, 1, 0)
	gs.border_color = Color("#f5c542")
	gs.set_border_width_all(3)
	gs.set_corner_radius_all(8)
	glow.add_theme_stylebox_override("panel", gs)
	add_child(glow)
	card = PanelContainer.new()
	var s := UI.card_style()
	s.set_content_margin_all(14)
	s.border_color = Color("#f5c542")
	s.set_border_width_all(2)
	s.shadow_color = Color(0, 0, 0, .3)
	s.shadow_size = 10
	card.add_theme_stylebox_override("panel", s)
	card.custom_minimum_size.x = 380
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	var hb := HBoxContainer.new()
	lbl_who = UI.label("", 15, UI.INK)
	lbl_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl_who)
	lbl_step = UI.label("", 13, UI.MUT)
	hb.add_child(lbl_step)
	v.add_child(hb)
	lbl_text = UI.label("", 15, UI.INK, true)
	v.add_child(lbl_text)
	var row := HBoxContainer.new()
	btn_next = UI.button("Got it", _manual_next)
	row.add_child(btn_next)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UI.button("Skip tutorial", finish))
	v.add_child(row)
	add_child(card)


func _go(i: int) -> void:
	idx = i
	if idx >= STEPS.size():
		finish()
		return
	var st: Array = STEPS[idx]
	var who: Array = ADV.CAST[st[0]]
	lbl_who.text = "%s  %s" % [who[0], who[1]]
	lbl_step.text = "%d of %d" % [idx + 1, STEPS.size()]
	lbl_text.text = st[2] + (_next_goal() if idx == STEPS.size() - 1 else "") + (_fits_hint() if st[3] == "tabs" else "")
	btn_next.visible = st[4] != ""
	btn_next.text = st[4]
	base = _snapshot()
	card.reset_size()


## The fund step names a proposed project that fits this year's money, so a new player's
## first fund doesn't overbook the budget (playtest: the first listed were 7-11x too big).
func _fits_hint() -> String:
	var CQ = load("res://app/capital_queue.gd")
	var best = null
	for p in app.sim.PJ:
		if app.sim.st.proj[p.id].status != "proposed" or app.sim.fund_sources(p.id).size() == 0:
			continue
		var by: String = app.sim.fund_sources(p.id)[0][0]
		var pot: float = CQ.pot(app.sim, by, p.side)
		if pot <= 0.0 or CQ.booked(app.sim, by, p.side, {"id": p.id, "cost": float(p.cost), "yrs": int(p.yrs)}) > pot:
			continue
		if best == null or float(p.cost) > float(best.cost):
			best = p  # the biggest one that still fits feels like a real first project
	if best == null:
		return " Big projects take many years of money, so start small."
	return " %s (%s) fits this year's money." % [best.name, UI.money(float(best.cost))]


## The last card ends on one concrete goal, taken from the role's plan (or the
## player's challenge, if they picked one). Read-only.
func _next_goal() -> String:
	var goal := ""
	var chal = app.sim.st.get("v6", {}).get("chal")
	if chal:
		var d = app.sim.chalById(chal.id)
		if d:
			goal = "finish your challenge, %s: %s" % [d[2], d[3]]
	if goal == "":
		for g in app.sim.goals():
			if not g.met:
				goal = g.text[0].to_lower() + g.text.substr(1)
				break
	if goal == "":
		return ""
	var fc := "\n\nThe do-nothing forecast is this same game played without you. The Plan tab shows how far ahead of it you are." if goal.contains("do-nothing forecast") else ""
	return "\n\nYour next goal: %s. Also keep approval above 38%%.%s" % [goal, fc]


func _manual_next() -> void:
	_go(idx + 1)


func finish() -> void:
	app.settings._pref_set(PREF, true)
	visible = false
	idx = -1


## Reads the game state for "did the player do it?" checks.
func _snapshot() -> Dictionary:
	var custom := 0
	var building := 0
	for pid in app.sim.st.proj:
		var p = app.sim.PI.get(pid)
		if p and p.get("custom"):
			custom += 1
		if app.sim.st.proj[pid].status == "building":
			building += 1
	return {"custom": custom, "building": building, "year": int(app.sim.st.year)}


func _done_now() -> bool:
	var now := _snapshot()
	match idx:
		2: return app.tabs.current_tab == 1
		3: return now.building > base.building
		4: return now.custom > base.custom
		5: return now.year > base.year
	return false


func _process(dt: float) -> void:
	if idx < 0 or card == null:
		return
	# hide while a dialog is up, so the card never sits on top of it
	var show_it: bool = not app._modal_open()
	card.visible = show_it
	glow.visible = show_it
	if not show_it:
		return
	_t += dt
	glow.modulate.a = 0.6 + 0.4 * sin(_t * 5.0)
	if idx in [2, 3, 4, 5] and _done_now():
		_go(idx + 1)
		return
	var tgt := _target(STEPS[idx][3])
	if tgt and tgt.is_visible_in_tree():
		var r := _rect(tgt)
		glow.position = r.position - Vector2(4, 4)
		glow.size = r.size + Vector2(8, 8)
		glow.visible = true
	else:
		glow.visible = false
	card.size.y = 0.0
	card.position = _card_pos(tgt)


## Sits next to the control it points at, never on top of it. Controls on the
## right (the tabs) get the card on their left; the rest get it just below.
func _card_pos(tgt: Control) -> Vector2:
	var vp: Vector2 = app.get_viewport_rect().size
	var cs := card.size
	var pad := 14.0
	if tgt == null or not tgt.is_visible_in_tree():
		return Vector2(pad, vp.y - cs.y - pad)
	var r := _rect(tgt)
	var p := Vector2.ZERO
	if STEPS[idx][3] == "projtab":
		# right under the Projects tab itself, so the card and the tab read as one
		p = Vector2(r.position.x, r.end.y + pad)
	elif r.end.y < 90.0 and r.size.x < vp.x * 0.5:
		# a button in the top bar: sit just under the stats row, over the map
		var mr: Rect2 = app.mapwrap.get_global_rect()
		p = Vector2(minf(r.get_center().x - cs.x * 0.5, mr.end.x - cs.x - pad), app.kpi_box.get_global_rect().end.y + pad + 6)
	elif r.position.x > vp.x * 0.55:
		p = Vector2(r.position.x - cs.x - pad, r.position.y + 56)
	else:
		p = Vector2(r.position.x, r.end.y + pad)
		if r.size.x > vp.x * 0.5:
			p.x = pad
	# keep clear of the milestone banner in the top-left of the map
	if app.banner.visible and Rect2(p, cs).intersects(app.banner.get_global_rect()):
		p.y = app.banner.get_global_rect().end.y + pad
	if p.y + cs.y > vp.y - pad:
		p.y = r.position.y - cs.y - pad
	return Vector2(clampf(p.x, pad, maxf(pad, vp.x - cs.x - pad)), clampf(p.y, pad, maxf(pad, vp.y - cs.y - pad)))


## The target's screen rect. For "projtab" that is just the Projects tab, not the whole tab strip.
func _rect(tgt: Control) -> Rect2:
	if STEPS[idx][3] == "projtab" and tgt is TabBar:
		var tr: Rect2 = (tgt as TabBar).get_tab_rect(1)
		return Rect2(tgt.get_global_rect().position + tr.position, tr.size)
	return tgt.get_global_rect()


func _target(key: String) -> Control:
	match key:
		"year": return app.lbl_year
		"kpi": return app.kpi_box
		"tabs": return app.tabs
		"projtab": return app.tabs.get_tab_bar()
		"draw": return app.draw_btn
		"next": return _find_button(app.layout_root, "Next year")
		"advisors": return _find_button(app.layout_root, "Advisors")
	return null


func _find_button(n: Node, prefix: String) -> Control:
	if n is Button and n.text.contains(prefix):
		return n
	for c in n.get_children():
		var r := _find_button(c, prefix)
		if r:
			return r
	return null
