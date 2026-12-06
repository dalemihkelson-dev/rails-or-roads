extends SceneTree
## Headless smoke test: opens the app, plays a few years and pokes every screen.
## godot --headless --path game -s res://tools/smoke.gd


func _wait(n: int) -> void:
	for i in n:
		await process_frame


## Three stations in one demand zone warn on the 2nd and 3rd. Distinct zones do not.
## Also checks the forecast: a repeat zone does not change riders, and it does cost more.
func _check_station_overlap(m) -> bool:
	var same: Array = [[-79.385, 43.665], [-79.370, 43.675], [-79.400, 43.657]]
	var distinct: Array = [[-79.385, 43.665], [-79.415, 43.765], [-79.650, 43.590]]
	var mixed: Array = [[-79.385, 43.665], [-79.370, 43.675], [-79.415, 43.765]]
	var info_s: Dictionary = m.drawing.station_areas(same)
	var info_d: Dictionary = m.drawing.station_areas(distinct)
	var info_m: Dictionary = m.drawing.station_areas(mixed)
	if info_s.areas != 1 or (info_s.overlaps as Array).size() != 2:
		print("SMOKE FAIL overlap: same-zone structure ", info_s)
		return false
	if int(info_s.overlaps[0].i) != 1 or int(info_s.overlaps[0].first) != 0:
		print("SMOKE FAIL overlap: station 2 should repeat station 1 ", info_s.overlaps[0])
		return false
	if int(info_s.overlaps[1].i) != 2 or int(info_s.overlaps[1].first) != 0:
		print("SMOKE FAIL overlap: station 3 should repeat station 1 ", info_s.overlaps[1])
		return false
	if info_d.areas != 3 or (info_d.overlaps as Array).size() != 0:
		print("SMOKE FAIL overlap: distinct zones warned ", info_d)
		return false
	if info_m.areas != 2 or (info_m.overlaps as Array).size() != 1 or int(info_m.overlaps[0].i) != 1:
		print("SMOKE FAIL overlap: mixed line ", info_m)
		return false
	var line2: String = m.drawing.overlap_line(info_s.overlaps[0])
	var line3: String = m.drawing.overlap_line(info_s.overlaps[1])
	if line2 != "Station 2: same area as station 1: adds cost, no new riders.":
		print("SMOKE FAIL overlap sentence 2: ", line2)
		return false
	if line3 != "Station 3: same area as station 1: adds cost, no new riders.":
		print("SMOKE FAIL overlap sentence 3: ", line3)
		return false
	if m.drawing.area_summary(info_s) != "1 · 2 stations add cost only":
		print("SMOKE FAIL overlap summary same: ", m.drawing.area_summary(info_s))
		return false
	if m.drawing.area_summary(info_d) != "3":
		print("SMOKE FAIL overlap summary distinct: ", m.drawing.area_summary(info_d))
		return false
	var hist_before: String = JSON.stringify(m.sim.st.hist)
	var lines_before: int = m.sim.LINES.size()
	var f2: Dictionary = m.sim.forecastLine("subway", same.slice(0, 2))
	var f3: Dictionary = m.sim.forecastLine("subway", same)
	var fd: Dictionary = m.sim.forecastLine("subway", distinct)
	var c2: Dictionary = m.sim.customCost("subway", same.slice(0, 2))
	var c3: Dictionary = m.sim.customCost("subway", same)
	if f2.is_empty() or f3.is_empty() or fd.is_empty():
		print("SMOKE FAIL overlap: forecast empty ", f2, f3, fd)
		return false
	if f2.perDay != f3.perDay or f2.newTrips != f3.newTrips or f2.zones != f3.zones:
		print("SMOKE FAIL overlap: same-zone riders changed ", f2.perDay, " ", f3.perDay, " zones ", f2.zones, " ", f3.zones)
		return false
	if (fd.zones as Array).size() != 3 or fd.perDay == f2.perDay:
		print("SMOKE FAIL overlap: distinct zones did not add riders ", fd.perDay, " ", fd.zones)
		return false
	if float(c3.cost) <= float(c2.cost):
		print("SMOKE FAIL overlap: third station did not add cost ", c2.cost, " ", c3.cost)
		return false
	if JSON.stringify(m.sim.st.hist) != hist_before or m.sim.LINES.size() != lines_before:
		print("SMOKE FAIL overlap: forecast mutated history or lines")
		return false
	var speed_was: int = m.speed
	# Clicks go to the 3D snap while the city is showing, which pulls a point onto a real station.
	var was_3d: bool = m.city3d.visible
	m.city3d.visible = false
	m._draw_toggle()
	m.map.world.zl = 0
	for p in same:
		m._on_map_click(m.map.world.P(p[0], p[1]), Vector2.ZERO)
	if m.drawing.station_areas(m.draft_line.pts).zones != info_s.zones:
		print("SMOKE FAIL overlap: draw tool stored different zones ", m.drawing.station_areas(m.draft_line.pts).zones)
		return false
	m.draft_line.names[0] = "Union"
	m._draw_panel()
	var panel := _control_text(m.draw_panel)
	print("smoke: overlap panel ", panel)
	if not panel.contains(line2) or not panel.contains(line3) or not panel.contains("Areas served") or not panel.contains("1 · 2 stations add cost only") or not panel.contains("Transfers at Union."):
		print("SMOKE FAIL overlap: draw panel missing warning, summary or transfers")
		return false
	m._draw_cancel()
	m._draw_toggle()
	m.map.world.zl = 0
	for p in distinct:
		m._on_map_click(m.map.world.P(p[0], p[1]), Vector2.ZERO)
	var plain := _control_text(m.draw_panel)
	print("smoke: distinct panel ", plain)
	if plain.contains("adds cost, no new riders") or plain.contains("cost only") or not plain.contains("Areas served"):
		print("SMOKE FAIL overlap: distinct zones showed a warning")
		return false
	m._draw_cancel()
	m.city3d.visible = was_3d
	m.set_speed(speed_was)
	if m.draft_line != null:
		print("SMOKE FAIL overlap: draft left open")
		return false
	print("smoke: station overlap OK riders ", f2.perDay, " unchanged with 3rd station, distinct ", fd.perDay, " cost ", c2.cost, " -> ", c3.cost)
	return true


func _control_text(n: Node) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if n == null:
		return ""
	_collect_text(n, parts)
	return " ".join(parts)


func _collect_text(n: Node, parts: PackedStringArray) -> void:
	if n is Label:
		parts.append((n as Label).text)
	for c in n.get_children():
		_collect_text(c, parts)


func _initialize() -> void:
	_run()


func _run() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(20)
	print("smoke: started in ", m.sim.st.year)
	m._close_modal()
	if not _check_station_overlap(m):
		quit(1)
		return
	m._advance(3)
	await _wait(5)
	print("smoke: year ", m.sim.st.year)
	m._paper()
	await _wait(3)
	m._close_modal()
	m._settings_dialog()
	await _wait(3)
	m._close_modal()
	m._save_as_dialog()
	await _wait(3)
	m._close_modal()
	m._load_dialog()
	await _wait(3)
	m._close_modal()
	for t in m.tabs.get_tab_count():
		m.tabs.current_tab = t
		await _wait(2)
	m._draw_toggle()
	m._on_map_click(m.map.world.P(-79.40, 43.70), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.30, 43.75), Vector2.ZERO)
	m._on_map_click(m.map.world.P(-79.20, 43.78), Vector2.ZERO)
	await _wait(3)
	m._draw_finish(true)
	m.sim.pickChallenge("relief")
	m._advance(2)
	await _wait(3)
	if not m.city3d.visible:
		await m._toggle_3d()
	await _wait(10)
	print("smoke: 3D built ", m.city3d.built, " trains ", m.city3d.trains.size())
	var tn = m.city3d.tree_nodes
	var tot = 0
	for t in tn:
		tot += t.multimesh.instance_count
	print("smoke: trees chunks ", tn.size(), " trees ", tot, " mesh verts ", (tn[0].multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() if tn.size() else -1), " first at ", (tn[0].position if tn.size() else Vector3.ZERO), " surfaces ", (tn[0].multimesh.mesh.get_surface_count() if tn.size() else -1))
	var cz = m.city3d.citizens
	print("smoke: citizens ", cz.people.size(), " graph ", cz.gpos.size(), " bus routes ", cz.routes.size(), " rails ", cz.rails.size(), " marinas ", cz.marinas.size())
	var t0 = Time.get_ticks_msec()
	for k in 300:
		m.city3d.ct += 6.0
		m.city3d.tod = fposmod(m.city3d.tod0 + m.city3d.ct * 24.0 / m.city3d.DAY_SECONDS, 24.0)
		cz.update(6.0, m.city3d.target, 100.0)
	var modes = {}
	var moving = 0
	for p in cz.people:
		if p.state == "move":
			moving += 1
			var t: String = p.legs[p.leg].type
			modes[t] = modes.get(t, 0) + 1
	print("smoke: citizens sim 300 steps ms ", Time.get_ticks_msec() - t0, " tod ", m.city3d.tod, " moving ", moving, " ", modes)
	var any = -1
	for i in cz.people.size():
		if cz.people[i].state == "move":
			any = i
			break
	if any >= 0:
		m.city3d.follow_citizen(any)
		await _wait(5)
		print("smoke: following\n", cz.describe(any))
	m.city3d.follow_random_citizen()
	m._cycle_city_clock()
	await _wait(5)
	m.set_speed(1)
	m._update_clock()
	print("smoke: live ", m.lbl_clock.text, " street ×", m.city3d.clock_mul)
	m.set_speed(0)
	print("smoke: clock ", m.clock_btn.text)
	var boaters = 0
	for p in cz.people:
		if p.get("boat"):
			boaters += 1
	print("smoke: boat owners ", boaters)
	print("smoke: trips by mode ", cz.stats)
	var tgt = Vector3(m.map.world.P(-79.398, 43.706).x, 0, m.map.world.P(-79.398, 43.706).y)
	var t1 = Time.get_ticks_msec()
	for k in 40:
		cz.update(0.5, tgt, 6.0)
	var lm = {}
	for i in range(cz.base_n, cz.people.size()):
		var p = cz.people[i]
		if p.state == "move":
			var t: String = p.legs[p.leg].type
			lm[t] = lm.get(t, 0) + 1
	print("smoke: local people ", cz.people.size() - cz.base_n, " moving ", lm, " ms ", Time.get_ticks_msec() - t1)
	m.city3d.follow_next()
	await _wait(10)
	m.city3d.stop_follow()
	m.city3d.focus(m.map.world.P(-79.385, 43.65), 2.0)
	m.city3d.dist = 2.0
	m.city3d.target = m.city3d.t_target
	await _wait(10)
	print("smoke: street people ", m.city3d.street.people.size(), " places ", m.city3d.street.pois.size())
	# policies on the street
	var before = m.city3d.pol_seen.duplicate()
	m.sim.st.pol.cordon = 12.0
	m.sim.st.pol.toll = 0.08
	m.sim.st.z[0].brt = 1.0
	m.sim.st.prov.bans.erase("toll")
	m.sim.st.prov.bans.erase("cordon")
	m.city3d.policy_update()
	print("smoke: street policy ", m.city3d.pol_seen, " riders ", cz.riders.size(), " ", cz.riders_prev.size())
	m._street_news(before, m.city3d.pol_seen)
	m.city3d._update_rider_labels()
	if m.city3d.trains.size():
		print("smoke: first rider ", m.city3d.meet_first_rider(m.city3d.trains[0].name))
	m.sim.st.pol.cordon = 0.0
	m.sim.st.pol.toll = 0.0
	m.sim.st.z[0].brt = 0.0
	m.city3d.policy_update()
	m.city3d.set_weather("snow", 5)
	await _wait(5)
	m.city3d.set_weather("rain", 5)
	await _wait(5)
	m.city3d.add_landmark("wheel", true)
	m.city3d.add_landmark("hall", false)
	m.city3d.celebrate_line(m.sim.LINES[0])
	m.city3d.say(0, "Smoke test says hi")
	m.city3d.tod = 22.0
	await _wait(10)
	m._advisors_dialog()
	await _wait(3)
	m._close_modal()
	m._chatter()
	m._check_milestones()
	m._advance(1)
	await _wait(5)
	await m._toggle_3d()
	await _wait(3)
	await m._toggle_3d()
	await _wait(3)
	m._new_game_dialog()
	m._close_modal()
	m._report()
	await _wait(3)
	for rl in [{"kind": "mayor", "city": 0}, {"kind": "premier"}, {"kind": "mayor", "city": 9}]:
		m.sim.newGame(11, 2045, {"role": rl})
		m.render()
		for y in 9:
			m._advance(1)
			m._close_modal()
		var pid = ""
		for p in m.sim.PJ:
			if m.sim.st.proj[p.id].status == "proposed" and m.sim.fund_sources(p.id).size():
				pid = p.id
				break
		if pid != "":
			m.sim.startProject(pid, m.sim.fund_sources(pid)[0][0])
		m.sim.propose_own("t")
		m._advance(1)
		m._close_modal()
		print("smoke: role ", m.sim.role_title(), " year ", m.sim.st.year, " results ", m.sim.st.role.results, " funded ", pid)
	for rk in [{"kind": "chief", "stakes": true}, {"kind": "premier", "stakes": true}, {"kind": "mayor", "city": 0, "stakes": true}]:
		m.sim.newGame(5, 2050, {"role": rk})
		while not m.sim.st.over:
			m.sim.step()
		print("smoke: career ", m.sim.role_title(), " ended ", m.sim.st.year, " why ", m.sim.st.get("overWhy", "term"), " score ", m.sim.score(), " goals ", m.sim.goals().map(func(g): return [g.id, g.now, g.met]))
		m._update_clock()
	# first five minutes: a career game, a pilot busway, opening next year
	m.sim.newGame(7, 2050, {"role": {"kind": "chief", "stakes": true}})
	m.render()
	print("smoke: unlocked at start ", ["players", "trends", "ledger"].map(func(k): return m.sim.unlocked(k)))
	var pid = m.sim.addCustomLine("brt", [[-79.43, 43.64], [-79.435, 43.66], [-79.44, 43.68], [-79.445, 43.70]], "Dufferin Busway", "#c62828", true)
	m.sim.step()
	m._after_year()
	m.render()
	print("smoke: pilot ", pid, " ", m.sim.st.proj[pid].status, " unlocked ", ["players", "trends", "ledger"].map(func(k): return m.sim.unlocked(k)))
	m._welcome()
	m._close_modal()
	m._first_line()
	m._draw_cancel()
	m.place_z = -1
	m.city3d.dist = 20.0
	for k in 8:
		m._place_intro_tick(.5)
	print("smoke: places seen ", m.place_seen)
	m._feedback_dialog()
	m._close_modal()
	# festivals: Kempenfest in Barrie
	m.city3d.fest_day = -1
	var started = m.city3d.festival_update(213)
	print("smoke: festivals on Aug 2 ", started.map(func(f): return f[1]), " goers planned ", m.city3d.citizens.people.filter(func(p): return p.get("fest", "") != "").size())
	m._whats_on(VBoxContainer.new())
	# undo: fund something, undo it
	var before_n = m.sim.st.proj.values().filter(func(x): return x.status == "building").size()
	m._undo_push("test")
	m.sim.st.pol.fare = 2.0
	m._undo()
	print("smoke: undo fare back to ", m.sim.st.pol.fare, " building ", before_n, " -> ", m.sim.st.proj.values().filter(func(x): return x.status == "building").size())
	# toasts: an action reply always shows, even when the box is full; the pushed-out notice goes to News
	for c in m.toast_box.get_children():
		m.toast_box.remove_child(c)
		c.queue_free()
	for k in 5:
		m._toast("filler %d" % k)
	var oldest = m.toast_box.get_child(0).text.replace("\n", " ")
	m._toast("ACTION reply", true)
	var texts = m.toast_box.get_children().map(func(c): return c.text)
	print("smoke: toasts ", texts, " pushed to News: ", m.toast_backlog[0].txt)
	if not texts.has("ACTION reply") or m.toast_backlog[0].txt != oldest or texts.size() > 3:
		print("SMOKE FAIL toast: action reply hidden or box overfull")
		quit(1)
		return
	# funding commitments (playtest 6, issue #21): your own capital is shared when overbooked
	var CQ = load("res://app/capital_queue.gd")
	m.sim.newGame(7, 2050, {})
	m.render()
	var big := ""
	var small := ""
	for p in m.sim.PJ:
		if p.side == "t" and m.sim.st.proj[p.id].status == "proposed" and m.sim.fund_sources(p.id).size():
			if big == "" and p.cost >= 8.0:
				big = p.id
			elif small == "" and p.cost < 5.0:
				small = p.id
	m._fund(big, "you")
	m._fund_click(small, "you")
	var dlg := []
	var stack = [m.modal_layer]
	while stack.size():
		var n = stack.pop_back()
		if n is Label or n is Button:
			dlg.append(n.text)
		stack.append_array(n.get_children())
	m._close_modal()
	var hypo: Dictionary = CQ.forecast(m.sim, "you", "t", {"id": small, "cost": m.sim.PI[small].cost, "yrs": m.sim.PI[small].yrs})[small]
	m._fund(small, "you")
	var reply: String = m.toast_box.get_child(m.toast_box.get_child_count() - 1).text
	var fq = CQ.forecast(m.sim, "you", "t")
	var need_small: float = minf(m.sim.st.proj[small]["true"], m.sim.st.proj[small]["true"] / m.sim.PI[small].yrs * 1.15)
	m.sim.step()
	m._after_year()
	m.render()
	var got_share: float = m.sim.st.proj[small].spent / need_small
	var card_txt := []
	var card = m.pane_views._proj_card(m.sim.PI[small])
	stack = [card]
	while stack.size():
		var n = stack.pop_back()
		if n is Label:
			card_txt.append(n.text)
		stack.append_array(n.get_children())
	card.free()
	print("smoke: commitments sim share ", m.sim.st.get("overbook"), " proposal forecast ", hypo.share, " dialog ", dlg.slice(0, 3), " reply '", reply, "' forecast share ", fq[small].share, " got ", got_share, " card ", card_txt)
	if not " ".join(dlg).contains("fully booked") or not reply.contains("overbooked") or fq[small].share >= 1.0 or absf(got_share - float(m.sim.st.overbook.t)) > .05 or absf(got_share - fq[small].share) > .1 or m.sim.st.proj[big].spent <= 0.0 or not " ".join(card_txt).contains("overbooked") or absf(hypo.share - fq[small].share) > .05:
		print("SMOKE FAIL commitments: overbooked capital not shared or not explained")
		quit(1)
		return
	# borrow-and-fund is one undo step
	m.sim.newGame(7, 2050, {})
	m.render()
	m._fund(big, "you")
	var b0: float = m.sim.st.pol.borrow
	m._fund(small, "you", 1.0)
	var b1: float = m.sim.st.pol.borrow
	m._undo()
	print("smoke: borrow ", b0, " -> ", b1, " undo -> ", m.sim.st.pol.borrow, " ", m.sim.st.proj[small].status)
	if absf(b1 - b0 - 1.0) > 1e-9 or absf(m.sim.st.pol.borrow - b0) > 1e-9 or m.sim.st.proj[small].status != "proposed":
		print("SMOKE FAIL commitments: borrow-and-fund or its undo is wrong")
		quit(1)
		return
	# other budgets (Metrolinx, cities) stay oldest first: the second waits, a fully paid one is not ahead
	m.sim.newGame(7, 2050, {})
	m.sim.startProject(big, "mx")
	m.sim.startProject(small, "mx")
	m.sim.st.pots = {"mx": {"t": 1.0, "r": 0.0}}
	var mq: Dictionary = CQ.forecast(m.sim, "mx", "t")
	m.sim.st.proj[big].spent = m.sim.st.proj[big]["true"]
	var paid_ahead: Dictionary = CQ.forecast(m.sim, "mx", "t")[small]
	m.sim.st.pots = {"mx": {"t": 0.0, "r": 0.0}, "you": {"t": 0.0, "r": 0.0}}
	var broke: Dictionary = CQ.forecast(m.sim, "mx", "t")[small]
	print("smoke: oldest-first mx ", mq[small], " paid_ahead ", paid_ahead, " broke ", CQ.wait_reason(broke))
	if mq[small].pos != 1 or mq[small].paid_now or paid_ahead.pos != 0 or not paid_ahead.paid_now or broke.paid_now or not CQ.wait_reason(broke).contains("no capital"):
		print("SMOKE FAIL capital queue: oldest-first forecast wrong for other budgets")
		quit(1)
		return
	# "What changed" line (docs/why-attribution-contract.md fixtures): observations from history only
	var P = load("res://app/panes.gd")
	var base := {"appr": 50.0, "avgT": 40.0, "tti": 1.30, "pop": 10.0}
	var mk = func(d: Dictionary) -> Array:
		var h2 := base.duplicate()
		h2.merge(d, true)
		return [base.duplicate(), h2]
	var fx := [
		["no history", [], ""],
		["one record", [base], ""],
		["stable", mk.call({"appr": 49.7, "tti": 1.31}), ""],
		["approval only", mk.call({"appr": 47.0}), "What changed: Approval fell 3 pts. Review Plan and network conditions; cause not isolated."],
		["commute 0.04", mk.call({"appr": 47.0, "avgT": 40.04}), "What changed: Approval fell 3 pts. Review Plan and network conditions; cause not isolated."],
		["commute 0.06", mk.call({"appr": 47.0, "avgT": 40.06}), "What changed: Approval fell 3 pts, while commutes got 0.1 min longer."],
		["delay, pop up", mk.call({"tti": 1.34, "pop": 10.15}), "What changed: Rush-hour delay rose 4 pts, while the region gained 0.15M people."],
		["delay, pop flat", mk.call({"tti": 1.34}), "What changed: Rush-hour delay rose 4 pts. Review Plan and network conditions; cause not isolated."],
		["delay, pop down", mk.call({"tti": 1.34, "pop": 9.9}), "What changed: Rush-hour delay rose 4 pts. Review Plan and network conditions; cause not isolated."],
		["one point", mk.call({"appr": 49.0}), "What changed: Approval fell 1 pt. Review Plan and network conditions; cause not isolated."],
		["both", mk.call({"appr": 48.0, "avgT": 40.3, "tti": 1.35, "pop": 10.1}), "What changed: Approval fell 2 pts, while commutes got 0.3 min longer. Rush-hour delay rose 5 pts, while the region gained 0.10M people."],
	]
	for f in fx:
		var got_t: String = P.why_text(f[1])
		var bad_words := ["voters dislike", "settles toward", "same roads", "still adjusting", "because"]
		var claims := bad_words.filter(func(w): return got_t.contains(w))
		if got_t != f[2] or claims.size():
			print("SMOKE FAIL why fixture '", f[0], "': got '", got_t, "' want '", f[2], "'")
			quit(1)
			return
	# policy edited after the tick, and a repeat render: same text, no state change
	m.sim.newGame(7, 2050, {})
	m.sim.step()
	m.sim.step()
	m.render()
	var w1: String = m.why_lbl.text
	var snap := JSON.stringify(m.sim.st.hist)
	m.sim.st.pol.fare = 6.0
	for c in m.sim.st.city:
		c.levy = 40
	m.render()
	m.render()
	if m.why_lbl.text != w1 or JSON.stringify(m.sim.st.hist) != snap:
		print("SMOKE FAIL why: text changed after editing policy or re-rendering: '", w1, "' -> '", m.why_lbl.text, "'")
		quit(1)
		return
	print("smoke: why fixtures ", fx.size(), " OK; live line '", w1, "'")
	# region data (docs/region-packs.md slice 1): names come from data/region.json
	var rf: String = Region.f("{state} and {nation} fund {agency}")
	print("smoke: region ", Region.data().id, " '", rf, "' views ", Region.views().size(), " glossary ", Region.glossary().size())
	if rf.contains("{") or Region.views().size() < 1 or Region.glossary().size() < 10 or str(Region.paper("masthead")) == "":
		print("SMOKE FAIL region: region.json missing names, views, glossary or masthead")
		quit(1)
		return
	# region folders (slice 3): data loads from data/regions/<id>/, saves record the region,
	# and an old save without the field still loads
	var sd: Dictionary = m.sim.save_data()
	var old_save := sd.duplicate()
	old_save.erase("region")
	m.sim.load_data(JSON.parse_string(JSON.stringify(old_save)))
	print("smoke: regions ", Region.available(), " save region ", sd.get("region"), " tables from ", Region.file("tables.json"))
	if sd.get("region") != "gtha" or not Region.available().has("gtha") or not FileAccess.file_exists(Region.file("osm.json")):
		print("SMOKE FAIL region folders: region not recorded or region files missing")
		quit(1)
		return
	m.sim.newGame(11, 2126, {})
	m.render()
	print("SMOKE OK ", m.sim.st.year)
	quit()
