extends SceneTree
## Headless smoke test: opens the app, plays a few years and pokes every screen.
## godot --headless --path game -s res://tools/smoke.gd

const Region = preload("res://ui/region.gd")


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_run()


func _run() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(20)
	print("smoke: started in ", m.sim.st.year)
	m._close_modal()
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
	await _wait(3)
	# playtest 7: the draw panel sat off-screen; it must lie inside the map area
	var dp: Rect2 = m.draw_panel.get_global_rect()
	var mw: Rect2 = m.mapwrap.get_global_rect()
	print("smoke: draw panel ", dp, " map ", mw)
	if dp.position.x < mw.position.x or dp.end.x > mw.end.x:  # headless windows are short, so check width only
		print("SMOKE FAIL draw panel is outside the map area")
		quit(1)
		return
	var CQ7 = load("res://app/capital_queue.gd")
	if CQ7.opens_text(m.sim, -1).begins_with("opens") or not CQ7.opens_text(m.sim, 2030).begins_with("opens about") or "marked Proposed" in str(m.tutorial.STEPS):
		print("SMOKE FAIL opening-date wording or tutorial text (playtest 7)")
		quit(1)
		return
	# affordability is yearly need against uncommitted money, never total cost (President review)
	var fp = m.sim.PJ.filter(func(q): return m.sim.st.proj[q.id].status == "proposed" and CQ7.fit(m.sim, q).size())
	if fp.size():
		var fx: Dictionary = CQ7.fit(m.sim, fp[0])
		if absf(fx.need - float(fp[0].cost) / int(fp[0].yrs) * 1.15) > 1e-6 or fx.fits != (fx.need <= fx.free and fx.free > 0.0):
			print("SMOKE FAIL CapitalQueue.fit")
			quit(1)
			return
	var PP = load("res://app/paper.gd")
	if PP._also_line("“Landed in March. Took two buses.” · Ana, 30, Vaughan") != "“Landed in March.…” · Ana, 30, Vaughan" or PP._also_line("A strike ends. Trains run.") != "A strike ends.":
		print("SMOKE FAIL paper ALSO THIS YEAR quote line (playtest 7): ", PP._also_line("“Landed in March. Took two buses.” · Ana, 30, Vaughan"))
		quit(1)
		return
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
	var original: Dictionary = CQ.forecast(m.sim, "you", "t")
	var state_before: Dictionary = m.sim.st.duplicate(true)
	m._fund_click(small, "you")
	var dlg := []
	var stack = [m.modal_layer]
	while stack.size():
		var n = stack.pop_back()
		if n is Label or n is Button:
			dlg.append(n.text)
		stack.append_array(n.get_children())
	m._close_modal()
	var proposed: Dictionary = CQ.forecast(m.sim, "you", "t", {"id": small, "cost": m.sim.PI[small].cost, "yrs": m.sim.PI[small].yrs})
	var hypo: Dictionary = proposed[small]
	var expected := "%s · %d → %d (+6 years)" % [m.sim.PI[big].name, original[big].open, proposed[big].open]
	if expected not in " ".join(dlg) or m.sim.st != state_before:
		print("SMOKE FAIL funding preview should show ", expected, " and leave state unchanged: ", dlg)
		quit(1)
		return
	# A project that loses its forecast date used to disappear from the average.
	var dates := {big: {"open": 2051}, small: {"open": -1}}
	var lost := {big: {"open": -1}, small: {"open": -1}}
	var late := {big: {"open": 2052}, small: {"open": -1}}
	var missing: PackedStringArray = CQ.delay_lines(m.sim, dates, lost)
	var crossing: PackedStringArray = CQ.delay_lines(m.sim, dates, late)
	if missing.size() != 1 or "no forecast date" not in missing[0] or crossing.size() != 1 or "(+1 year) · after game end" not in crossing[0] or not CQ.delay_lines(m.sim, dates, dates).is_empty():
		print("SMOKE FAIL forecast boundaries ", missing, crossing)
		quit(1)
		return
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
	# other budgets (the regional agency, cities) stay oldest first: the second waits, a fully paid one is not ahead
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
	# tutorial fund step names a project that fits this year's money (Kestrel playtest finding)
	m.sim.newGame(2026, 2050, {"role": {"kind": "chief", "stakes": true}})
	var hint: String = m.tutorial._fits_hint()
	print("smoke: tutorial fund hint '", hint.strip_edges(), "'")
	if not hint.contains("fits this year's money"):
		print("SMOKE FAIL tutorial: no affordable project named in the fund step")
		quit(1)
		return
	# second region (slice 4): Kestrel Bay loads and plays, a save remembers it, and region 1 text is untouched
	if Region.local("Landed at Pearson") != "Landed at Pearson" or not Region.has("island") or Region.n("leader_title") != "Premier":
		print("SMOKE FAIL region 1: local names, features or terms changed")
		quit(1)
		return
	Region.use("kestrel")
	var ks = GameSim.new()
	ks.newGame(5, 2040, {"role": {"kind": "chief", "stakes": true}})
	for i in 5:
		ks.step()
	var kpath := OS.get_user_data_dir() + "/kestrel-smoke.json"
	ks.save_to(kpath)
	var k_ok: bool = ks.st.year == 2031 and ks.st.proj.has("k_xb") and float(ks.st.hist[-1].pop) > 2.5 and Region.n("leader_title") == "Governor" and not Region.has("island") and Region.has("3d") and not Region.has("waterway") and Region.data().landmarks.size() >= 6 and Region.data().marinas.size() >= 1
	var kw = GameSim.new()
	kw.newGame(5, 2040, {"wi": "bb90"})
	k_ok = k_ok and kw.st.proj.k_bb.status == "open" and kw.WHATIF.size() >= 4
	k_ok = k_ok and is_equal_approx(ks.GDP0, 202.0)  # Kestrel's own GDP baseline (Codex review)
	# scenario list and report rows use Kestrel's own names and targets (QA on PR 29 found Toronto/Pearson here)
	var k_scn := ""
	for sk in ks.SCN:
		k_scn += ks.scn(sk).label + " " + ks.scn(sk).desc + " "
	k_ok = k_ok and not ("Toronto" in k_scn or "Golden Horseshoe" in k_scn or "17 million" in k_scn) and float(ks.scn("boom").pop) < 10 and Region.f("{airport} passengers") == "Kestrel Airport passengers" and float(ks.st.hist[-1].pearson) < 20
	Region.use("gtha")
	var k_reg := GameSim.region_of(kpath)
	var DLG = load("res://app/dialogs.gd")
	k_ok = k_ok and is_equal_approx(m.sim.GDP0, 650.0) and float(DLG._scn_for(m.sim, "kestrel", "boom").get("pop", 0)) == 5.3 and not DLG._scn_for(m.sim, "gtha", "boom").has("pop") and "8B" in DLG._scn_for(m.sim, "kestrel", "frugal").desc
	k_ok = k_ok and Region.f("{airport} passengers") == "Pearson passengers" and m.sim.scn("boom").label == "Golden Horseshoe boom" and not m.sim.scn("boom").has("pop")
	print("smoke: kestrel year ", ks.st.year, " pop ", snappedf(ks.st.hist[-1].pop, .01), "M, save region ", k_reg, ", titles ", Region.title("kestrel"), " / ", Region.title("gtha"))
	if not k_ok or k_reg != "kestrel" or GameSim.region_of("user://no-such-save.json") != "gtha" or Region.title("kestrel") == "kestrel":
		print("SMOKE FAIL second region: Kestrel didn't play 5 years, or its save region or title is wrong")
		quit(1)
		return
	# proposed transit cards forecast riders without changing the save state
	m.sim.newGame(7, 2050, {"role": {"kind": "chief", "stakes": true}})
	m.render()
	var snap_st := JSON.stringify(m.sim.st)
	var pid_fc := ""
	for p in m.sim.PJ:
		if p.side == "t" and m.sim.st.proj[p.id].status == "proposed" and m.sim.LINE_BY_PROJ.has(p.id):
			pid_fc = p.id
			break
	var fc: Dictionary = m.sim.forecastProject(pid_fc) if pid_fc != "" else {}
	var after := JSON.stringify(m.sim.st)
	print("smoke: forecast ", pid_fc, " ", fc, " state same ", snap_st == after)
	if pid_fc == "" or fc.is_empty() or int(fc.get("perDay", 0)) <= 0 or snap_st != after or m.sim.st.proj[pid_fc].status != "proposed":
		print("SMOKE FAIL forecastProject changed state or returned no riders")
		quit(1)
		return
	for _i in 3:
		m.sim.forecastProject(pid_fc)
	for p2 in m.sim.PJ:
		if p2.side == "t" and m.sim.st.proj[p2.id].status == "proposed" and m.sim.LINE_BY_PROJ.has(p2.id):
			m.sim.forecastProject(p2.id)
	if JSON.stringify(m.sim.st) != snap_st:
		print("SMOKE FAIL repeated forecasts changed the save state")
		quit(1)
		return
	m.tabs.current_tab = 1
	m.render_pane()
	var proj_txt := ""
	var walk = [m.panes["proj"]]
	while walk.size():
		var node = walk.pop_back()
		if node is Label:
			proj_txt += node.text + "\n"
		walk.append_array(node.get_children())
	if not ("riders/day" in proj_txt and "Value " in proj_txt):
		print("SMOKE FAIL projects pane missing rider forecast")
		quit(1)
		return
	m.settings._pref_set("proj_by_line", true)
	m.render_pane()
	var line_txt := ""
	walk = [m.panes["proj"]]
	while walk.size():
		var node2 = walk.pop_back()
		if node2 is Label:
			line_txt += node2.text + "\n"
		walk.append_array(node2.get_children())
	m.settings._pref_set("proj_by_line", false)
	if not ("By line" in line_txt and "riders/day" in line_txt):
		print("SMOKE FAIL lines overview: ", line_txt.substr(0, 240))
		quit(1)
		return
	m.settings._pref_set("goals_collapsed", false)
	m._objectives()
	if m.obj_panel == null or not m.obj_panel.visible or m.obj_box.get_child_count() < 2:
		print("SMOKE FAIL objectives panel missing on a career game")
		quit(1)
		return
	await _wait(3)
	m._place_corner_hud()
	if m.obj_panel.get_combined_minimum_size().y < 24.0 or m.obj_panel.offset_bottom > -36.0:
		print("SMOKE FAIL goals panel covers the map credit")
		quit(1)
		return
	if m.toast_box.offset_bottom > m.obj_panel.offset_top - 4.0:
		print("SMOKE FAIL notices still sit under the goals panel")
		quit(1)
		return
	m.settings._pref_set("goals_collapsed", true)
	m._objectives()
	if m.obj_box.get_child_count() != 1:
		print("SMOKE FAIL objectives panel did not collapse")
		quit(1)
		return
	m.settings._pref_set("goals_collapsed", false)
	m._objectives()
	if m.obj_panel == null or not m.obj_panel.visible or m.obj_box.get_child_count() < 2:
		print("SMOKE FAIL objectives panel missing on a career game")
		quit(1)
		return
	UI.apply_palette(false)
	var d0: Color = UI.scale(0.0)
	var d1: Color = UI.scale(1.0)
	UI.apply_palette(true)
	var c0: Color = UI.scale(0.0)
	var c1: Color = UI.scale(1.0)
	UI.apply_palette(false)
	if d0.is_equal_approx(c0) or c0.is_equal_approx(c1) or d0.is_equal_approx(d1):
		print("SMOKE FAIL colour-blind palette ends are not distinct")
		quit(1)
		return
	print("smoke: polish forecast, lines, goals, palette OK")
	m.sim.newGame(11, 2126, {})
	m.render()
	# OpenStreetMap credit: on the map, on the welcome screen, under Game > Data licences and in photo mode;
	# off in a made-up region. The licences file carries the same words.
	var CR = load("res://ui/credits.gd")
	var ctext = m.map_credit.get_node("Text")
	var lic := FileAccess.get_file_as_string("res://assets/LICENSES.md")
	var credit_ok: bool = m.map_credit.is_visible_in_tree() and ctext.get_parsed_text() == CR.SHORT and CR.URL in ctext.text \
			and CR.LONG in lic and CR.ODBL in lic and CR.URL in lic
	m._welcome()
	await _wait(2)
	var hello := _all_text(m.modal_layer)
	m._close_modal()
	await _wait(2)
	m._menu(10)
	await _wait(2)
	var notice := _all_text(m.modal_layer)
	m._close_modal()
	credit_ok = credit_ok and CR.LONG in hello and CR.ODBL in hello and CR.LONG in notice and CR.ODBL in notice and CR.URL in notice
	await m._photo_mode(true)
	await _wait(2)
	var in_photo: bool = m.map_credit.is_visible_in_tree()
	await m._photo_mode(false)
	Region.use("kestrel")
	m._update_map_credit()
	var off_kestrel: bool = not m.map_credit.visible
	Region.use("gtha")
	m._update_map_credit()
	print("smoke: osm credit map/welcome/licences ", credit_ok, ", photo mode ", in_photo, ", off in Kestrel ", off_kestrel, ", back on ", m.map_credit.visible)
	if not (credit_ok and in_photo and off_kestrel and m.map_credit.visible):
		print("SMOKE FAIL osm credit: missing, wrong or shown for a made-up region")
		quit(1)
		return
	print("SMOKE OK ", m.sim.st.year)
	quit()


func _all_text(n: Node) -> String:
	var s := ""
	if n is Label:
		s += n.text + "\n"
	elif n is RichTextLabel:
		s += n.get_parsed_text() + "\n"
	for c in n.get_children():
		s += _all_text(c)
	return s
