extends "res://sim/sim_v6.gd"
## Desktop roles: who you play as. "chief" (the regional transportation
## authority, the classic game), "premier" (Ontario: you also run the regional agency's
## and the province's own projects and set the transit/highway split and which
## tools are allowed), or "mayor" of one city (your city's levy, buses, zoning,
## road vs transit spending and its projects; an AI runs the regional
## authority). With the chief role nothing here changes the simulation.

const ROLES := ["chief", "premier", "mayor"]
## Main mayor roles; the rest of the cities are offered as harder challenges.
const MAIN_CITIES := ["toronto", "mississauga", "brampton"]

var _in_capital = false


func role() -> Dictionary:
	return st.get("role", {"kind": "chief"})


func role_kind() -> String:
	return String(role().get("kind", "chief"))


func role_city() -> int:
	return int(role().get("city", -1))


func role_title() -> String:
	match role_kind():
		"premier": return Region.n("premier")
		"mayor": return "Mayor of %s" % CITIES[role_city()].name.replace("City of ", "")
	return "Chief of the Transportation Authority"


func newGame(seed: int, horizon: int, opt: Dictionary = {}) -> void:
	super(seed, horizon, opt)
	var r: Dictionary = opt.get("role", {"kind": "chief"})
	st.role = r.duplicate(true)
	if role_kind() == "mayor":
		var s: Dictionary = st.city[role_city()]
		st.role.pol = {"levy": s.levy, "bus": s.bus, "upzone": s.upzone, "roadShare": s.roadShare}
	st.role.results = []
	st.role.share0 = my_share()


func aiTurn(y: int) -> void:
	super(y)
	if role_kind() == "mayor" and st.role.has("pol"):
		var s: Dictionary = st.city[role_city()]
		var p: Dictionary = st.role.pol
		s.levy = int(p.levy)
		s.bus = int(p.bus)
		s.upzone = JS.truthy(p.upzone)
		s.roadShare = float(p.roadShare)
		s.statement = "Our plan, set by you."
		s.src = "player"


## While the yearly budget runs, the AI leaves your own government's projects to you.
func _active(by: String) -> int:
	if _in_capital:
		var k = role_kind()
		if k == "premier" and (by == "mx" or by == "prov"):
			return 99
		if k == "mayor" and by == "city:" + CITIES[role_city()].id:
			return 99
	return super(by)


func capital(fin: Dictionary) -> void:
	_in_capital = true
	super(fin)
	_in_capital = false
	# when you're a mayor, an AI runs the regional authority's money
	if role_kind() == "mayor" and st.pots.has("you") and st.pots.you.t > 1.5 and _active("you") < 2:
		for p in PJ:
			if p.side == "t" and (p.by == "mx" or p.by == "you") and st.proj[p.id].status == "proposed" and not p.get("gen"):
				startProject(p.id, "you")
				break


## Which money pots you can fund a project from, as [by, label].
func fund_sources(id: String) -> Array:
	var p: Dictionary = PI[id]
	match role_kind():
		"premier":
			var out = [["you", "Transportation Authority"]]
			if p.side == "t":
				out.push_front(["mx", Region.f("{agency} ({sub_adj_lc} transit)")])
			else:
				out.push_front(["prov", Region.f("{sub_adj} highways")])
			return out
		"mayor":
			var ci = role_city()
			var mine = projCity(id) == ci or p.by == "city:" + CITIES[ci].id
			return [["city:" + CITIES[ci].id, "City budget"]] if mine else []
	return [["you", "Transportation Authority"]]


## A new project idea for your own government.
func propose_own(side: String) -> String:
	match role_kind():
		"premier": return genProject("mx" if side == "t" else "prov", side)
		"mayor": return genProject("city:" + CITIES[role_city()].id, side)
	return genProject("you", side)


## Approval you need on election night to keep your job.
const WIN_APPR := 42.0


func elections(y: int) -> void:
	var k = role_kind()
	var prov_party: String = st.prov.party
	var prov_split: float = st.prov.split
	var prov_bans: Dictionary = st.prov.bans.duplicate()
	var prov_next: int = st.prov.next
	var ci = role_city()
	var lean_before = st.city[ci].lean if ci >= 0 else 0.0
	super(y)
	if k == "premier" and y == prov_next:
		# your own seat is decided by your approval, not by the AI's coin toss
		var won: bool = float(st.prov.appr) >= WIN_APPR
		if st.prov.party != prov_party:
			provApply(prov_party, Region.f("{leader_title} (you)"))
		st.prov.split = prov_split
		st.prov.bans = prov_bans
		st.prov.leader = Region.f("{leader_title} (you)")
		_result(y, won, Region.n("province"), st.prov.appr)
	elif k == "mayor" and (y - 2026) % 4 == 0 and y > 2026:
		var s: Dictionary = st.city[ci]
		var won2: bool = float(s.appr) >= WIN_APPR
		s.lean = lean_before
		s.leader = "Mayor (you)"
		_result(y, won2, CITIES[ci].name, s.appr)


func _result(y: int, won: bool, where: String, appr: float) -> void:
	st.role.results.append({"y": y, "won": won, "where": where, "appr": appr})
	st.role.pending = {"y": y, "won": won, "where": where, "appr": appr}
	if won:
		news("Election night in %s: voters give you another term (%d%% approval)." % [where, roundi(appr)])
	elif stakes():
		news("Election night in %s: you lose (%d%% approval). The voters have sent you home." % [where, roundi(appr)])
	else:
		news("Election night in %s: you lose (%d%% approval). This game has no stakes, so you stay in office." % [where, roundi(appr)])


# ================================================================ goals, score, and losing
## A "stakes" game (the default from the New game dialog) can be lost: voters throw
## you out, the books collapse, or (as chief) the Premier fires you. Sandbox runs
## and the browser-parity runs have no stakes, so the simulation is untouched.
const BROKE_DEBT := 60.0       # $ billions of authority debt
const FIRE_APPR := 38.0        # chief: below this at a four-year review, you're out


func stakes() -> bool:
	return JS.truthy(role().get("stakes", false))


func step() -> void:
	super()
	if not stakes() or st.over:
		return
	var y: int = st.year
	var why = ""
	var last = role().get("results", [])
	if last.size() and int(last[-1].y) == y and not last[-1].won:
		why = "lost"
	elif float(st.debt) > BROKE_DEBT:
		why = "broke"
	elif role_kind() == "chief" and (y - 2026) % 4 == 0 and y > 2026:
		var a = float(st.approval)
		st.role.results.append({"y": y, "won": a >= FIRE_APPR, "where": Region.f("the {leader_title}'s review"), "appr": a})
		if a < FIRE_APPR:
			why = "fired"
	if why != "":
		st.over = true
		st.overWhy = why
		news({"lost": "Election night: the voters have had enough. Your time in office is over.",
			"broke": Region.f("The books have collapsed: the {sub_noun} takes over the authority's finances and replaces you."),
			"fired": Region.f("The {leader_title} calls you in: with approval this low, your contract is not renewed.")}[why])


## Your own place's transit share (a mayor's city, otherwise the whole region).
func my_share(m = null) -> float:
	if m == null:
		m = st.last.m if st.get("last") else null
	if m == null:
		return float(st.hist[-1].share) if st.hist.size() else 0.0
	var ci = role_city()
	if role_kind() != "mayor" or ci < 0:
		return popAvg(m.share)
	var sp = 0.0
	var pp = 0.0
	for i in N:
		if CITY_OF[i] == ci:
			sp += float(m.share[i]) * float(st.z[i].pop)
			pp += float(st.z[i].pop)
	return sp / maxf(pp, 1e-6)


func my_appr() -> float:
	match role_kind():
		"premier": return float(st.prov.appr)
		"mayor": return float(st.city[role_city()].appr)
	return float(st.approval)


## The three goals for your role, measured against where you started.
func goals() -> Array:
	if st.hist.is_empty():
		return []
	var h0: Dictionary = st.hist[0]
	var h: Dictionary = st.hist[-1]
	if not st.role.has("share0"):
		st.role.share0 = my_share()
	var s0: float = st.role.share0
	var s1: float = my_share()
	var by: int = st.horizon
	var k = role_kind()
	var gain = {"chief": .05, "premier": .04, "mayor": .05}[k]
	var out = []
	out.append({"id": "riders", "text": "Raise transit's share of trips%s from %d%% to %d%% by %d" % [" in your city" if k == "mayor" else "", roundi(s0 * 100), roundi((s0 + gain) * 100), by],
		"now": "%d%%" % roundi(s1 * 100), "p": clampf((s1 - s0) / gain, 0, 1)})
	out.append({"id": "commute", "text": "Cut the average commute by 2 minutes (from %s min)" % JS.fixed_str(h0.avgT, 1),
		"now": "%s min" % JS.fixed_str(h.avgT, 1), "p": clampf((h0.avgT - h.avgT) / 2.0, 0, 1)})
	if k == "chief":
		out.append({"id": "money", "text": "Keep the authority's debt under $25B", "now": "$%sB" % JS.fixed_str(st.debt, 1), "p": 1.0 if st.debt < 25 else 0.0})
	else:
		out.append({"id": "votes", "text": "Stay above 50%% approval", "now": "%d%%" % roundi(my_appr()), "p": clampf((my_appr() - 40.0) / 10.0, 0, 1)})
	for g in out:
		g.met = g.p >= 1.0
	return out


## One number out of 1000: riders, commutes, money and approval, 250 each.
func score() -> Dictionary:
	if st.hist.is_empty():
		return {"total": 0}
	var h0: Dictionary = st.hist[0]
	var h: Dictionary = st.hist[-1]
	if not st.role.has("share0"):
		st.role.share0 = my_share()
	var riders = clampf(.5 + (my_share() - float(st.role.share0)) / .2, 0, 1) * 250
	var commute = clampf(.5 + (h0.avgT - h.avgT) / 10.0, 0, 1) * 250
	var money = clampf(1.0 - float(st.debt) / BROKE_DEBT, 0, 1) * 250
	var votes = clampf((my_appr() - 30.0) / 40.0, 0, 1) * 250
	return {"total": roundi(riders + commute + money + votes), "riders": roundi(riders), "commute": roundi(commute), "money": roundi(money), "votes": roundi(votes)}


# ================================================================ the first five minutes
## In a career game, the first line you draw is a pilot: paid from a start-up fund
## and opened the next year, so a new player sees a ribbon cutting and real riders
## within minutes instead of waiting a decade.
func addCustomLine(type: String, pts: Array, name: String, color: String, build: bool) -> String:
	var id = super(type, pts, name, color, build)
	if stakes() and build and not st.role.get("pilot") and st.proj[id].status == "building":
		var s: Dictionary = st.proj[id]
		s["true"] = float(PI[id].cost)
		s.spent = s["true"]
		s.extra = 0
		PI[id].yrs = 1
		PI[id].risk = 0.0
		st.role.pilot = id
		news("Fast-tracked: %s is a pilot project, paid from the authority's start-up fund. It opens next year." % PI[id].name)
	return id


## Which parts of the game are open yet. Career games start simple and open up.
func unlocked(what: String) -> bool:
	if not stakes():
		return true
	var pilot_open = st.role.get("pilot") and st.proj.has(st.role.pilot) and st.proj[st.role.pilot].status == "open"
	var yrs: int = int(st.year) - 2026
	match what:
		"players": return pilot_open or yrs >= 2
		"trends": return pilot_open or yrs >= 2
		"ledger": return yrs >= 3
	return true


# ================================================================ festivals in the numbers
## Regional festivals (desktop only, since the browser version is frozen) add
## weekend crowds: busier roads around them and fuller trains if transit serves them.
const FestivalsList := preload("res://map/festivals.gd")
const SIM_FEST_SKIP := ["cne", "caribana", "pride"]   # already in the core calendar


func dayFx(day: Dictionary) -> Dictionary:
	var k = super(day)
	if not stakes():
		return k
	for f in FestivalsList.active(int(day.get("d", 0))):
		if f[0] in SIM_FEST_SKIP:
			continue
		k.dem += .012
		k.tcap -= .01
	return k
