extends "res://sim/sim_v6.gd"
## Desktop roles: who you play as. "chief" (the regional transportation
## authority, the classic game), "premier" (Ontario: you also run Metrolinx's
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
		"premier": return "Premier of Ontario"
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
				out.push_front(["mx", "Metrolinx (provincial transit)"])
			else:
				out.push_front(["prov", "Provincial highways"])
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


func elections(y: int) -> void:
	var k = role_kind()
	var prov_party: String = st.prov.party
	var prov_split: float = st.prov.split
	var prov_bans: Dictionary = st.prov.bans.duplicate()
	var prov_next: int = st.prov.next
	var ci = role_city()
	var lean_before = st.city[ci].lean if ci >= 0 else 0.0
	var leader_before = st.city[ci].get("leader", "") if ci >= 0 else ""
	super(y)
	if k == "premier" and y == prov_next:
		var won: bool = st.prov.party == prov_party
		if not won:
			# you keep your seat in the game, but the voters have spoken
			provApply(prov_party, "Premier (you)")
		st.prov.split = prov_split
		st.prov.bans = prov_bans
		st.prov.leader = "Premier (you)"
		_result(y, won, "Ontario", st.prov.appr)
	elif k == "mayor" and (y - 2026) % 4 == 0 and y > 2026:
		var s: Dictionary = st.city[ci]
		var won2: bool = s.get("leader", "") == leader_before
		if not won2:
			s.lean = lean_before
			s.leader = "Mayor (you)"
		_result(y, won2, CITIES[ci].name, s.appr)


func _result(y: int, won: bool, where: String, appr: float) -> void:
	st.role.results.append({"y": y, "won": won, "where": where, "appr": appr})
	st.role.pending = {"y": y, "won": won, "where": where, "appr": appr}
	news(("Election night in %s: voters give you another term (%d%% approval)." if won else "Election night in %s: you lose (%d%% approval). Your party clings on in a minority, so you keep governing for now.") % [where, roundi(appr)])
