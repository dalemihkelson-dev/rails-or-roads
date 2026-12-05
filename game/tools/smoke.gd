extends SceneTree
## Headless smoke test: opens the app, plays a few years and pokes every screen.
## godot --headless --path game -s res://tools/smoke.gd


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
	# capital queue (playtest 6): a project funded behind a big one gets no money; the UI must say so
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
	var CQ = load("res://app/capital_queue.gd")
	m._fund(big, "you")
	var hypo: Dictionary = CQ.forecast(m.sim, "you", "t", {"id": small, "cost": m.sim.PI[small].cost, "yrs": m.sim.PI[small].yrs})[small]
	m._fund(small, "you")
	var reply: String = m.toast_box.get_child(m.toast_box.get_child_count() - 1).text
	var fq = CQ.forecast(m.sim, "you", "t")
	# review of PR #20: the "if funded now" forecast must agree with the funded one (same queue place)
	if hypo.pos != fq[small].pos or hypo.paid_now != fq[small].paid_now:
		print("SMOKE FAIL capital queue: proposal forecast ", hypo, " differs from funded ", fq[small])
		quit(1)
		return
	# a fully paid older project takes no money, so it must not count as ahead
	var keep_spent: float = m.sim.st.proj[big].spent
	m.sim.st.proj[big].spent = m.sim.st.proj[big]["true"]
	var paid_ahead: Dictionary = CQ.forecast(m.sim, "you", "t")[small]
	m.sim.st.proj[big].spent = keep_spent
	# no capital at all is a different reason than a queue
	var keep_pots = m.sim.st.pots
	m.sim.st.pots = {"you": {"t": 0.0, "r": 0.0}}
	var broke: Dictionary = CQ.forecast(m.sim, "you", "t")[big]
	m.sim.st.pots = keep_pots
	print("smoke: queue edge cases paid_ahead ", paid_ahead, " broke ", CQ.wait_reason(broke))
	if paid_ahead.pos != 0 or not paid_ahead.paid_now or broke.paid_now or not CQ.wait_reason(broke).contains("no capital"):
		print("SMOKE FAIL capital queue: paid-ahead or no-capital case wrong")
		quit(1)
		return
	m.sim.step()
	m._after_year()
	m.render()
	var card_txt := []
	var card = m.pane_views._proj_card(m.sim.PI[small])
	var stack = [card]
	while stack.size():
		var n = stack.pop_back()
		if n is Label:
			card_txt.append(n.text)
		stack.append_array(n.get_children())
	card.free()
	print("smoke: queue reply '", reply, "' forecast ", fq[small], " spent ", m.sim.st.proj[small].spent, " card ", card_txt)
	if fq[small].pos != 1 or fq[small].paid_now or m.sim.st.proj[small].spent > 0.0 or not reply.contains("1 older project is paid first") or not " ".join(card_txt).contains("Waiting for money"):
		print("SMOKE FAIL capital queue: waiting project not explained")
		quit(1)
		return
	# reverse funding order in the same year: the sim breaks the tie by project list order, so must the forecast
	m.sim.newGame(7, 2050, {})
	m.render()
	m._fund(small, "you")
	var hyp_big: Dictionary = CQ.forecast(m.sim, "you", "t", {"id": big, "cost": m.sim.PI[big].cost, "yrs": m.sim.PI[big].yrs})[big]
	m._fund(big, "you")
	var rq: Dictionary = CQ.forecast(m.sim, "you", "t")
	m.sim.step()
	var got := {big: m.sim.st.proj[big].spent > 0.0, small: m.sim.st.proj[small].spent > 0.0}
	print("smoke: reverse order forecast ", rq, " hypothetical big ", hyp_big, " paid after a year ", got)
	if hyp_big.pos != rq[big].pos or got[big] != rq[big].paid_now or got[small] != rq[small].paid_now:
		print("SMOKE FAIL capital queue: reverse funding order forecast does not match the sim")
		quit(1)
		return
	m.sim.newGame(11, 2126, {})
	m.render()
	print("SMOKE OK ", m.sim.st.year)
	quit()
