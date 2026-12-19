extends SceneTree
## Career harness: scripted players over several seeds and both regions, headless and deterministic.
## Guards the do-nothing forecast (sim_v8.gd), career rules 2 and funding deals (sim_v9.gd):
##   - an idle player changes nothing (impact exactly 0) and the forecast equals an idle game
##   - the forecast does not depend on what the player does
##   - a competent scripted player outscores an idle one, is not fired, and no number blows up
##   - saving and loading mid-career changes nothing
##   - each kind of deal pays, breaks, claws back and lapses as written
##   - older saves keep their old goals; games without a role get no deals
## godot --headless --path game -s res://tools/career.gd [-- seeds=2026,7,4242 regions=gtha,kestrel]
## The default five seeds were not picked for their results; any others can be passed.
## Prints a table, then "CAREER OK" or "CAREER FAIL <reasons>" (exit 0/1). Writes nothing.

const GameSim := preload("res://sim/sim.gd")
const Region := preload("res://ui/region.gd")
const CQ := preload("res://app/capital_queue.gd")
const FIXTURES := "res://tools/fixtures/"
const KEYS := ["pop", "avgT", "share", "tti", "co2", "debt", "appr", "rides", "hhCost", "bikeKm"]
const SKILLED := {"split": 90.0, "go": 130.0, "integ": 1.0, "park": 500.0, "dc": 20.0}

var fails: Array = []
var margins: Array = []      # skilled score minus idle score, one per game


func _initialize() -> void:
	var seeds := [2026, 7, 4242, 99, 31337]
	var regions: Array = Region.available()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.substr(6).split(",")).map(func(x): return int(x))
		elif a.begins_with("regions="):
			regions = Array(a.substr(8).split(","))
	var t0 := Time.get_ticks_msec()
	for rid in regions:
		Region.use(rid)
		for seed in seeds:
			_seed(rid, seed)
		_deal_rules(rid)
	# end-year numbers swing with what is still under construction, so the score test is on the
	# set: skilled play is clearly ahead on average and in at least three games out of four
	var mean := 0.0
	var clear := 0
	for x in margins:
		mean += float(x) / margins.size()
		if x >= 80:
			clear += 1
	print("career: skilled minus idle, mean %+d, clearly ahead (80 or more) in %d of %d" % [roundi(mean), clear, margins.size()])
	if margins.size() and (mean < 120 or clear * 4 < margins.size() * 3):
		_fail("skilled play is not clearly ahead of idle play (mean %+d, %d of %d)" % [roundi(mean), clear, margins.size()])
	Region.use(Region.DEFAULT)
	_old_saves()
	_no_role()
	print("career: %d regions x %d seeds in %d ms" % [regions.size(), seeds.size(), Time.get_ticks_msec() - t0])
	if fails.is_empty():
		print("CAREER OK")
		quit(0)
	else:
		print("CAREER FAIL " + "; ".join(PackedStringArray(fails)))
		quit(1)


func _fail(t: String) -> void:
	if fails.size() < 40:
		fails.append(t)


func _new(seed: int, role := {"kind": "chief", "stakes": true}) -> Object:
	var s = GameSim.new()
	s.newGame(seed, 2050, {"role": role})
	return s


## One year as the UI plays it: step, then take the advisors' default on any decision.
func _year(s) -> void:
	s.step()
	var v5 = s.st.get("v5")
	if v5 and v5.ev:
		s.resolveEv(int(v5.ev.def), true)


## Start every transit proposal that fits this year's money, biggest yearly need first.
func _fund_fit(s) -> void:
	while true:
		var best = null
		for p in s.PJ:
			if s.st.proj[p.id].status != "proposed" or p.side != "t" or s.fund_sources(p.id).is_empty():
				continue
			var f: Dictionary = CQ.fit(s, p)
			if f.size() and f.fits and (best == null or p.cost / p.yrs > best.cost / best.yrs):
				best = p
		if best == null:
			return
		s.startProject(best.id, "you")


## A competent player: steady service and pricing, funds what fits, signs pledges and city
## co-funding, and signs a result deal only with a lever in reserve, then pulls it.
func _skilled_year(s) -> void:
	var p: Dictionary = s.st.pol
	var o = s.deal_offer()
	if o:
		var kind: String = s.dealById(o.id)[4]
		var take := kind != "result"
		if o.id == "riders" and p.go <= 145:
			take = true
		elif o.id == "traffic" and p.park <= 1000 and float(s.st.approval) >= 50.0:
			take = true
		elif o.id == "bike":
			take = true
		if take and s.deal_accept():
			match o.id:
				"service": p.go = maxf(p.go, o.ctx.go)
				"riders": p.go = minf(160, p.go + 15)
				"traffic": p.park = minf(1500, p.park + 300)
		else:
			s.deal_decline()
	# ease off when voters turn (never below a pledge: pledges only forbid increases)
	if float(s.st.approval) < 42.0:
		p.park = maxf(0.0, p.park - 250.0)
	elif float(s.st.approval) > 50.0 and p.park < SKILLED.park:
		p.park += 250.0
		for d in s.deals_active():
			if d.id == "price" and not s.deal_status(d).ok:
				p.park -= 250.0
	p.bike = 5.0
	for d in s.deals_active():
		if d.id == "bike":
			p.bike = 20.0
		if d.id == "city" and not d.get("proj"):
			var best = null
			for pr in s.PJ:
				if pr.side == "t" and s.st.proj[pr.id].status == "proposed" and s.projCity(pr.id) == int(d.ctx.city) and s.fund_sources(pr.id).size() and (best == null or pr.cost < best.cost):
					best = pr
			if best:
				s.startProject(best.id, "you")
	_fund_fit(s)


func _finite(s, tag: String) -> void:
	for h in s.st.hist:
		for k in KEYS:
			var v: float = float(h.get(k, 0.0))
			if is_nan(v) or is_inf(v):
				_fail("%s: %s is not a number in %d" % [tag, k, int(h.y)])
				return
		if float(h.appr) < 3 or float(h.appr) > 97 or float(h.share) <= 0 or float(h.share) >= 1 or float(h.tti) < 1 or float(h.tti) > 3.2:
			_fail("%s: out of range in %d (appr %.1f share %.3f tti %.2f)" % [tag, int(h.y), float(h.appr), float(h.share), float(h.tti)])
			return


func _seed(rid: String, seed: int) -> void:
	var tag := "%s/%d" % [rid, seed]
	# --- idle player: nothing changes, and no deal is ever held
	var idle = _new(seed)
	if idle.rules() != 2:
		_fail(tag + ": a new career is not on rules 2")
	var worst := 0.0
	var offers := 0
	while not idle.st.over:
		_year(idle)
		var I: Dictionary = idle.impact()
		if not I.ok:
			_fail(tag + ": no forecast in %d" % int(idle.st.year))
			break
		for k in ["share", "avgT", "tti", "co2", "appr", "debt", "my", "myAppr", "rides", "hhCost"]:
			worst = maxf(worst, absf(float(I[k])))
		if idle.deal_offer():
			offers += 1
		if idle.deals_active().size():
			_fail(tag + ": idle player holds a deal")
	if worst > 0.0:
		_fail("%s: idle player differs from the forecast (max %.3g)" % [tag, worst])
	if idle.st.get("overWhy", "") != "" or int(idle.st.year) != 2050:
		print("  note %s: the idle chief was let go in %d (%s)" % [tag, int(idle.st.year), idle.st.get("overWhy", "")])
	if offers < 8:
		_fail("%s: only %d deal offers in a career" % [tag, offers])
	var si: Dictionary = idle.score()
	if si.riders != 100 or si.traffic != 70:
		_fail("%s: idle score parts %d/%d, expected 100/70" % [tag, si.riders, si.traffic])
	if idle.goals().filter(func(g): return g.met and g.id != "money").size():
		_fail(tag + ": idle player met a forecast goal")
	_finite(idle, tag + " idle")

	# --- skilled player, with a save and load in the middle
	var sk = _new(seed)
	for k in SKILLED:
		sk.st.pol[k] = SKILLED[k]
	var twin = null
	while not sk.st.over:
		_skilled_year(sk)
		_year(sk)
		sk.impact()   # the screens ask for this every year
		if int(sk.st.year) == 2037 and twin == null:
			twin = GameSim.new()
			twin.load_data(JSON.parse_string(JSON.stringify(sk.save_data())))
	_finite(sk, tag + " skilled")
	# the forecast the skilled player saw is the idle player's actual game
	var n: int = mini(idle.st.hist.size(), sk.st.hist.size())
	for i in n:
		var b: Dictionary = sk.handsoff(2026 + i)
		for k in KEYS:
			if absf(float(b.get(k, 0.0)) - float(idle.st.hist[i].get(k, 0.0))) > 1e-9:
				_fail("%s: forecast %s in %d depends on the player" % [tag, k, 2026 + i])
				i = n
				break
	# the loaded copy plays out the same
	if twin == null:
		print("  note %s: skilled game ended before 2037 (%s)" % [tag, sk.st.get("overWhy", "")])
	else:
		if twin.st.v8.base.size() < 12:
			_fail(tag + ": the forecast was not saved")
		while not twin.st.over:
			_skilled_year(twin)
			_year(twin)
		if twin.st.hist.size() != sk.st.hist.size():
			_fail(tag + ": loaded game ended in a different year")
		else:
			for k in KEYS:
				if absf(float(twin.st.hist[-1][k]) - float(sk.st.hist[-1][k])) > 1e-9:
					_fail("%s: loaded game differs in %s" % [tag, k])
			var brief := func(g) -> Array: return g.deals_done().map(func(x): return "%s %s %d %.6f" % [x.id, x.how, int(x.end), float(x.paid)])
			if twin.score().total != sk.score().total:
				_fail("%s: loaded game scores %d, not %d" % [tag, twin.score().total, sk.score().total])
			if brief.call(twin) != brief.call(sk):
				_fail(tag + ": loaded game ends with different deals")
	var ss: Dictionary = sk.score()
	var D: Dictionary = sk.st.v8.deals
	var I2: Dictionary = sk.impact()
	print("  %-14s idle %d (appr %d)  skilled %d ended %d %s  share %+.2f pts  delay %+.2f pts  appr %d (low %d)  debt %.1f  deals kept %d broken/missed %d  goals %d/3" % [tag, si.total, roundi(idle.st.approval), ss.total, int(sk.st.year),
		sk.st.get("overWhy", "full term"), float(I2.share) * 100, float(I2.tti) * 100, roundi(sk.st.approval), roundi(sk.st.hist.map(func(h): return h.appr).min()), float(sk.st.debt), int(D.kept), int(D.broken),
		sk.goals().filter(func(g): return g.met).size()])
	if sk.st.get("overWhy", "") != "":
		_fail("%s: the skilled player lost (%s in %d)" % [tag, sk.st.overWhy, int(sk.st.year)])
	margins.append(ss.total - si.total)
	if ss.total < si.total - 20:
		_fail("%s: skilled %d is below idle %d" % [tag, ss.total, si.total])
	if float(I2.share) < .015:
		_fail("%s: skilled player moved transit share only %+.2f pts" % [tag, float(I2.share) * 100])
	if int(D.kept) < 3:
		_fail("%s: skilled player kept only %d deals" % [tag, int(D.kept)])
	if float(sk.st.debt) > 25:
		_fail("%s: skilled player's debt %.1f" % [tag, float(sk.st.debt)])


## Puts one deal of a given kind into a fresh game's hand, as if just signed.
func _hold(s, id: String, ctx := {}) -> Dictionary:
	var t: Array = s.dealById(id)
	var y: int = s.st.year
	var d := {"id": id, "y": y, "y0": y, "by": y + int(t[5]), "until": y + int(t[5]), "pay": float(t[6]), "paid": 0.0, "side": t[7], "ctx": ctx}
	s._deals().active.append(d)
	return d


func _deal_rules(rid: String) -> void:
	var tag := rid + " deals"
	# pledge kept, paying into this year's capital; then broken
	var s = _new(11)
	_year(s)
	var base_t: float = s.st.pots.you.t
	var d := _hold(s, "fare", {"fare": float(s.st.pol.fare)})
	if absf(s.deal_income("t") - float(d.pay)) > 1e-9 or absf(s.deal_pot_delta("t") - float(d.pay) * (1.0 - float(s.st.pol.bike) / 100.0)) > 1e-9:
		_fail(tag + ": a signed pledge does not show in this year's capital")
	# the forecast is what reaches construction: the bike program takes its share first
	for bike in [float(s.st.pol.bike), 30.0]:
		var keep_bike: float = s.st.pol.bike
		s.st.pol.bike = bike
		if absf(CQ.pot(s, "you", "t") - (base_t + float(d.pay) * (1.0 - bike / 100.0))) > 1e-9:
			_fail(tag + ": capital forecast is off for a new deal at a %d%% bike share" % roundi(bike))
		s.st.pol.bike = keep_bike
	_year(s)
	if absf(float(d.paid) - float(d.pay)) > 1e-9 or s.deals_active().size() != 1:
		_fail(tag + ": pledge did not pay once")
	if absf(s.deal_pot_delta("t")) > 1e-9:
		_fail(tag + ": deal money counted twice in the capital forecast")
	s.st.pol.fare = float(d.ctx.fare) + .5
	if s.deal_status(d).ok:
		_fail(tag + ": no warning before a pledge breaks")
	_year(s)
	if s.deals_active().size() != 0 or s.deals_done()[0].how != "broken" or int(s._deals().broken) != 1:
		_fail(tag + ": broken pledge was not closed")
	if s.deal_income("t") != 0.0:
		_fail(tag + ": money still flows after a broken pledge")
	if absf(float(s.deals_done()[0].paid) - float(d.pay)) > 1e-9:
		_fail(tag + ": the year a pledge broke in still paid (%.2f in all)" % float(s.deals_done()[0].paid))
	# sign and break at once: no free first payment, and the preview says so
	s = _new(11)
	_year(s)
	d = _hold(s, "fare", {"fare": float(s.st.pol.fare)})
	s.st.pol.fare = float(d.ctx.fare) + .5
	if s.deal_income("t") != 0.0:
		_fail(tag + ": the capital preview counts a pledge that is being broken")
	_year(s)
	if s.deals_done().is_empty() or s.deals_done()[0].how != "broken" or float(s.deals_done()[0].paid) != 0.0:
		_fail(tag + ": a pledge broken in its first year was paid")
	# result missed: half comes back as debt
	s = _new(11)
	_year(s)
	d = _hold(s, "riders", {"from": 0.0})
	var idle = _new(11)
	_year(idle)
	var rec_gap := 0.0
	for k in 4:
		s.step()
		# straight after the step, before any event decision moves the debt again
		rec_gap = absf(float(s.st.hist[-1].debt) - float(s.st.debt))
		if s.st.v5.ev:
			s.resolveEv(int(s.st.v5.ev.def), true)
		_year(idle)
	var back: float = float(s.st.debt) - float(idle.st.debt)
	if s.deals_done().is_empty() or s.deals_done()[0].how != "missed":
		_fail(tag + ": missed result was not judged at the deadline")
	elif absf(float(s.deals_done()[0].paid) - 4 * float(d.pay)) > 1e-9:
		_fail(tag + ": result deal paid %.2f, expected %.2f" % [float(s.deals_done()[0].paid), 4 * float(d.pay)])
	elif back < float(d.pay) * 4 * s.DEAL_CLAWBACK * .5:
		_fail(tag + ": clawback of a missed result did not reach the debt (%.2f)" % back)
	if rec_gap > 1e-9:
		_fail(tag + ": the year's record misses the clawback by %.3f" % rec_gap)
	# a clawback that takes the debt over the limit ends the career that same year
	s = _new(11)
	_year(s)
	d = _hold(s, "riders", {"from": 0.0})
	d.by = int(s.st.year) + 1
	d.until = d.by
	d.paid = 2.0 * (s.BROKE_DEBT + 5.0)
	_year(s)
	if not s.st.over or s.st.get("overWhy") != "broke" or s.deals_active().size() != 0:
		_fail(tag + ": debt at %.1f after a clawback, but the career goes on (%s)" % [float(s.st.debt), str(s.st.get("overWhy", ""))])
	# a deal due in the last year of the career is still judged, and nothing stays open
	s = GameSim.new()
	s.newGame(11, 2032, {"role": {"kind": "chief", "stakes": true}})
	_year(s)
	d = _hold(s, "riders", {"from": 0.0})
	d.by = int(s.st.horizon)
	d.until = d.by
	var d2 := _hold(s, "fare", {"fare": float(s.st.pol.fare)})
	d2.by = int(s.st.horizon)
	d2.until = d2.by
	var d3 := _hold(s, "city", {"city": 0})
	d3.by = int(s.st.horizon) + 3
	d3.until = d3.by
	var guard := 0
	while not s.st.over and guard < 40:
		s.step()
		rec_gap = absf(float(s.st.hist[-1].debt) - float(s.st.debt))
		if s.st.v5.ev:
			s.resolveEv(int(s.st.v5.ev.def), true)
		guard += 1
	var hows := {}
	for x in s.deals_done():
		hows[x.id] = x.how
	if int(s.st.year) != int(s.st.horizon):
		_fail(tag + ": short career ended in %d (%s), not at its horizon" % [int(s.st.year), s.st.get("overWhy", "")])
	elif s.deals_active().size() != 0 or s._deals().offer != null:
		_fail(tag + ": %d deals or an offer left open in a finished career" % s.deals_active().size())
	elif hows.get("riders") != "missed" or hows.get("fare") != "kept" or hows.get("city") != "ended":
		_fail(tag + ": last-year judging gave %s" % str(hows))
	elif rec_gap > 1e-9:
		_fail(tag + ": the final record misses the clawback by %.3f" % rec_gap)
	# city co-funding: starting a project there turns the offer into yearly money
	s = _new(11)
	_year(s)
	var cities: Array = s._deal_cities()
	if cities.is_empty():
		_fail(tag + ": no city has a project to co-fund")
	else:
		d = _hold(s, "city", {"city": cities[0]})
		var pick = null
		for p in s.PJ:
			if p.side == "t" and s.st.proj[p.id].status == "proposed" and s.projCity(p.id) == cities[0] and (pick == null or p.cost < pick.cost):
				pick = p
		s.startProject(pick.id, "you")
		_year(s)
		if d.get("proj") != pick.id or absf(float(d.pay) - float(pick.cost) * s.DEAL_CITY_SHARE / float(pick.yrs)) > 1e-9:
			_fail(tag + ": city co-funding did not attach to the project")
		for k in int(pick.yrs) + 1:
			_year(s)
		if s.deals_done().is_empty() or s.deals_done()[0].how != "paid" or absf(float(s.deals_done()[0].paid) - float(pick.cost) * s.DEAL_CITY_SHARE) > 1e-6:
			_fail(tag + ": city co-funding did not pay its whole share")
		# and it lapses when nothing is started
		s = _new(11)
		_year(s)
		_hold(s, "city", {"city": cities[0]})
		for k in 3:
			_year(s)
		if s.deals_done().is_empty() or s.deals_done()[0].how != "lapsed":
			_fail(tag + ": unused city offer did not lapse")
	# a premier who starts the city's project from the agency budget has kept the deal;
	# a project the agency's planners start on their own has not
	var pr = _new(11, {"kind": "premier", "stakes": true})
	_year(pr)
	var pcs: Array = pr._deal_cities()
	if pcs.is_empty():
		_fail(tag + ": premier has no city project to co-fund")
	else:
		var pd := _hold(pr, "city", {"city": pcs[0]})
		var pp = null
		for p in pr.PJ:
			if p.side == "t" and pr.st.proj[p.id].status == "proposed" and pr.projCity(p.id) == pcs[0] and not pr.fund_sources(p.id).is_empty() and (pp == null or p.cost < pp.cost):
				pp = p
		var src: String = pr.fund_sources(pp.id)[0][0]
		if src != "mx":
			_fail(tag + ": premier's first funding source is %s, expected the agency" % src)
		pr.st.proj[pp.id].status = "building"
		pr.st.proj[pp.id].by = "mx"
		pr.st.proj[pp.id].start = int(pr.st.year)
		if pr._city_project(pd) != "":
			_fail(tag + ": a project the agency started by itself counted for the city deal")
		pr.st.proj[pp.id].status = "proposed"
		pr.startProject(pp.id, src)
		if pr._city_project(pd) != pp.id:
			_fail(tag + ": a premier's agency-funded project does not count for the city deal")
		_year(pr)
		if pd.get("proj") != pp.id or float(pd.get("pay", 0.0)) <= 0.0:
			_fail(tag + ": city co-funding did not attach to the premier's project")
		# the city's money lands in the agency budget that builds it, not the authority's
		var tw = _new(11, {"kind": "premier", "stakes": true})
		_year(tw)
		tw.startProject(pp.id, src)
		_year(tw)
		if pd.get("to") != "mx" or absf(pr.deal_pot_delta("t", "mx") - float(pd.pay)) > 1e-9 or absf(CQ.pot(pr, "mx", "t") - (CQ.pot(tw, "mx", "t") + float(pd.pay))) > 1e-9:
			_fail(tag + ": the capital forecast does not show city money in the agency budget")
		var before: float = float(pd.paid)
		_year(pr)
		_year(tw)
		if float(pd.paid) <= before and pr.deals_done().is_empty():
			_fail(tag + ": city co-funding did not pay the premier")
		var got: float = float(pr.st.pots.mx.t) - float(tw.st.pots.mx.t)
		var you_gap: float = absf(float(pr.st.pots.you.t) - float(tw.st.pots.you.t))
		if absf(got - float(pd.pay)) > 1e-6 or you_gap > 1e-6:
			_fail(tag + ": city money reached the agency budget as %.3f (authority gap %.3f), expected %.3f" % [got, you_gap, float(pd.pay)])
		if absf(pr.deal_pot_delta("t", "mx")) > 1e-9:
			_fail(tag + ": city money counted twice in the agency forecast")
	# an offer left alone is withdrawn; two held deals stop new offers; mayors get none
	s = _new(11)
	var seen_offer := false
	for k in 6:
		_year(s)
		var o = s.deal_offer()
		if o:
			seen_offer = true
			if int(o.y) != int(s.st.year):
				_fail(tag + ": a stale offer stayed on the table")
	if not seen_offer:
		_fail(tag + ": no offer in six years")
	# a premier runs the authority's money too, so gets offers from the first year on
	var pm = _new(11, {"kind": "premier", "stakes": true})
	var pm_offers := 0
	for k in 6:
		if pm.deal_offer():
			pm_offers += 1
			pm.deal_accept()
		_year(pm)
	if pm_offers == 0 or not pm.impact().ok or pm.goals().size() != 3:
		_fail(tag + ": premier career has no offers, forecast or goals")
	if rid == Region.DEFAULT:
		var m = _new(11, {"kind": "mayor", "city": 0, "stakes": true})
		for k in 4:
			_year(m)
		if m.deal_offer() != null or m._deals_on():
			_fail(tag + ": a mayor was offered an authority deal")
		if not m.impact().ok or m.goals()[0].id != "riders":
			_fail(tag + ": mayor has no forecast goals")


## Saves written before this layer: old goals, a forecast all the same, no deals.
func _old_saves() -> void:
	for f in DirAccess.get_files_at(FIXTURES):
		if not (f.begins_with("save_") and f.ends_with(".json")):
			continue
		Region.use(GameSim.region_of(FIXTURES + f))
		var s = GameSim.new()
		if not s.load_from(FIXTURES + f):
			_fail("old save %s does not load" % f)
			continue
		var raw = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + f))
		var newer: bool = raw.st.has("v8")   # written with this layer: keeps what it was saved with
		var g: Array = s.goals()
		if newer:
			if s.rules() != int(raw.st.v8.rules) or s.deals_active().size() != raw.st.v8.get("deals", {}).get("active", []).size():
				_fail("save %s lost its career rules or deals" % f)
			if s.rules() == 2 and s.st.v8.base.size() != raw.st.v8.base.size():
				_fail("save %s rebuilt a forecast it already had" % f)
		else:
			if s.rules() != 1 or s._deals_on():
				_fail("old save %s was moved to the new rules" % f)
			if s.stakes() and (g.is_empty() or not str(g[0].text).contains(" from ")):
				_fail("old save %s lost its original goals" % f)
		if not s.impact().ok:
			_fail("old save %s has no forecast" % f)
		var y0: int = s.st.year
		for k in 3:
			_year(s)
		if int(s.st.year) != y0 + 3 and not s.st.over:
			_fail("old save %s does not keep playing" % f)
		if not newer and s.st.v8.has("deals"):
			_fail("old save %s grew deals" % f)
		print("  save %s: rules %d, year %d, impact share %+.2f pts, deals held %d" % [f, s.rules(), int(s.st.year), float(s.impact().share) * 100, s.deals_active().size()])
	Region.use(Region.DEFAULT)


## The browser-parity game (no role): no rules change, no deals, no grant money.
func _no_role() -> void:
	var s = GameSim.new()
	s.newGame(2026, 2040)
	for k in 6:
		s.step()
	if s.rules() != 1 or s._deals_on() or s.st.v8.has("deals") or s.st.v8.has("base"):
		_fail("a game without a role got career rules or deals")
