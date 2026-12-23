extends "res://sim/sim_v9.gd"
## v10 layer (desktop only): open-line upgrades, drawn-line type, subway vs elevated niches.
##
## Browser-reference parity: the default yearly run never draws a line and never buys an
## upgrade, so histories stay aligned with `reference/`. Drawn-line costs and weights here
## apply only when the player uses the drawing tool. Older saves without `st.v10` load as
## un-upgraded lines.

## Desktop drawing costs. v6 LKIND stays the browser-parity table.
const LKIND_PLAY := {
	"subway": {"n": "Subway (tunnel)", "k": "subway", "rate": .78, "yrs": 10, "w": 1.22, "col": "#00838f", "station": .10, "risk": .60},
	"elev": {"n": "Elevated metro", "k": "subway", "rate": .45, "yrs": 7, "w": .95, "col": "#6a3d9a", "station": .06, "risk": .95},
	"lrt": {"n": "LRT", "k": "lrt", "rate": .28, "yrs": 8, "w": 1.0, "col": "#2b8a86", "station": .03, "risk": .80},
	"brt": {"n": "BRT busway", "k": "brt", "rate": .045, "yrs": 4, "w": 1.0, "col": "#b5651d", "station": .005, "risk": .80},
	"rail": {"n": "Regional rail", "k": "go", "rate": .06, "yrs": 6, "w": 1.0, "col": "#5b6e7a", "station": .005, "risk": .80},
}

## Small upgrade set for a line that is already open.
const UPGRADES := {
	"freq": {
		"n": "More frequent service",
		"blurb": "Shorter waits and more trains. Capacity rises, and so does the yearly bill.",
		"w": 1.16, "cost0": .18, "cost_km": .035, "opex0": .012, "opex_km": .006,
		"trains": 1.55, "cars": 1.0,
	},
	"capacity": {
		"n": "Longer trains & signalling",
		"blurb": "Longer trains and tighter headways. Crush loads ease; capital cost is higher than a frequency bump.",
		"w": 1.24, "cost0": .28, "cost_km": .055, "opex0": .008, "opex_km": .004,
		"trains": 1.12, "cars": 1.5,
	},
	"access": {
		"n": "Station access",
		"blurb": "Extra entrances, elevators and feeder stops. More people can reach the line; coverage stays the same.",
		"w": 1.10, "cost0": .12, "cost_km": .022, "opex0": .006, "opex_km": .002,
		"trains": 1.0, "cars": 1.0, "access": .10,
	},
}


var _v10_busy := false


func v10Ensure() -> void:
	if _v10_busy:
		return
	_v10_busy = true
	if not (st.get("v10") is Dictionary):
		st.v10 = {"upg": {}}
	if not (st.v10.get("upg") is Dictionary):
		st.v10.upg = {}
	_migrate_drawn_types()
	_apply_all_upgrades()
	_v10_busy = false


func newGame(seed: int, horizon: int, opt: Dictionary = {}) -> void:
	super(seed, horizon, opt)
	st.v10 = {"upg": {}}


func customCost(type: String, pts: Array) -> Dictionary:
	var t: Dictionary = LKIND_PLAY.get(type, LKIND[type])
	var L = lineLenKm(pts)
	var per: float = float(t.get("station", .12 if type == "subway" else .06 if type == "elev" else .03 if type == "lrt" else .005))
	return {"L": L, "cost": R.fixed(L * float(t.rate) + pts.size() * per, 2), "yrs": int(t.yrs) + (2 if L > 25 else 0), "opex": R.fixed(L * float(t.rate) * .012 + .01, 3)}


func forecastLine(type: String, pts: Array) -> Dictionary:
	if not st.get("last") or pts.size() < 2:
		return {}
	var t: Dictionary = LKIND_PLAY.get(type, LKIND[type])
	var m0 = travel(network())
	var zs = []
	for p in pts:
		zs.append(nearest(p))
	var l = {"id": "__fc", "name": "", "kind": t.k, "color": "#000", "status": "open", "pts": pts, "zs": uniq(zs), "w": t.w, "draw": type}
	LINES.append(l)
	var n1 = network()
	var m1 = travel(n1)
	LINES.pop_back()
	var d = maxf(0, m1.rides - m0.rides)
	var sh = []
	for i in N:
		sh.append(m1.share[i] - m0.share[i])
	return {"perDay": ridersOn(l, n1, m1), "newTrips": R.jround(d * 2e6), "zones": l.zs, "share": sh}


func drawnRisk(type: String) -> float:
	var t: Dictionary = LKIND_PLAY.get(type, LKIND[type])
	return float(t.get("risk", super(type)))


func prepareCustomLine(id: String, type: String) -> void:
	_stamp_drawn(id, type)


func addCustomLine(type: String, pts: Array, name: String, color: String, build: bool) -> String:
	# v6 stamps draw/weight/risk before startProject; v7 may then set the pilot risk to 0.
	return super(type, pts, name, color, build)


func network() -> Dictionary:
	v10Ensure()
	var net: Dictionary = super()
	for l in LINES:
		if not isOpen(l) or l.kind == "hsr":
			continue
		# Drawn tunnels add downtown capacity the elevated deck does not.
		if str(l.get("draw", "")) == "subway" and l.zs.has(0):
			net.RT[0] += .40
		var up: Array = line_upgrades_of(l)
		if up.has("access"):
			var bump: float = float(UPGRADES.access.access) * float(KW.get(l.kind, .3))
			for zi in l.zs:
				if l.kind == "go" or l.kind == "up":
					net.GO[zi] += bump
				else:
					net.RT[zi] += bump
	return net


func newOpex() -> float:
	var o: float = super()
	v10Ensure()
	for lid in st.v10.upg:
		var l = _line_by_id(str(lid))
		if l == null or not isOpen(l):
			continue
		for key in st.v10.upg[lid]:
			if UPGRADES.has(key):
				o += upgrade_opex(l, str(key))
	return o


func line_draw_type(l: Dictionary) -> String:
	if l.get("draw"):
		return str(l.draw)
	if l.get("custom") and absf(float(l.get("w0", l.get("w", 1.0))) - .95) < .001:
		return "elev"
	return str(l.get("kind", ""))


func line_upgrades_of(l: Dictionary) -> Array:
	if not (st.get("v10") is Dictionary) or not (st.v10.get("upg") is Dictionary):
		return []
	var lid: String = str(l.get("id", ""))
	var got = st.v10.upg.get(lid, [])
	return got if got is Array else []


func upgrade_cost(l: Dictionary, key: String) -> float:
	var u: Dictionary = UPGRADES[key]
	var km: float = lineLenKm(l.pts) if l.get("pts") else 8.0
	return R.fixed(float(u.cost0) + km * float(u.cost_km), 2)


func upgrade_opex(l: Dictionary, key: String) -> float:
	var u: Dictionary = UPGRADES[key]
	var km: float = lineLenKm(l.pts) if l.get("pts") else 8.0
	return R.fixed(float(u.opex0) + km * float(u.opex_km), 3)


func can_upgrade(pid: String, key: String) -> bool:
	if st.get("over") or not UPGRADES.has(key):
		return false
	var l = LINE_BY_PROJ.get(pid)
	if l == null or not isOpen(l) or l.kind == "bus" or l.kind == "hsr":
		return false
	return not line_upgrades_of(l).has(key)


func buy_upgrade(pid: String, key: String) -> bool:
	if not can_upgrade(pid, key):
		return false
	var l: Dictionary = LINE_BY_PROJ[pid]
	var cost: float = upgrade_cost(l, key)
	st.debt += cost
	var lid: String = str(l.id)
	var got: Array = line_upgrades_of(l).duplicate()
	got.append(key)
	st.v10.upg[lid] = got
	_apply_line_upgrades(l)
	_sync_gen_line(l)
	news("%s upgrade: %s. Paid %s up front; running cost rises by %s a year." % [l.name, UPGRADES[key].n, B(cost), B(upgrade_opex(l, key))])
	return true


func line_crowd(pid: String) -> Dictionary:
	var l = LINE_BY_PROJ.get(pid)
	if l == null or not st.get("last") or st.proj[pid].status != "open":
		return {}
	var riders: int = lineRidersNow(pid)
	var w: float = float(KW.get(l.kind, .3)) * float(l.get("w", 1.0) if l.get("w") else 1.0)
	var stations: int = maxi(2, l.pts.size() if l.get("pts") else 2)
	var cap: float = w * stations * 28000.0
	var load: float = float(riders) / maxf(cap, 1.0)
	var status := "Room to spare"
	if load >= 1.15:
		status = "Crush loads"
	elif load >= .95:
		status = "Crowded"
	elif load >= .75:
		status = "Busy"
	return {"riders": riders, "load": load, "status": status, "cap": cap}


func line_vis(l: Dictionary) -> Dictionary:
	var trains := 1.0
	var cars := 1.0
	for key in line_upgrades_of(l):
		if UPGRADES.has(key):
			trains *= float(UPGRADES[key].trains)
			cars *= float(UPGRADES[key].cars)
	return {"trains": trains, "cars": cars, "draw": line_draw_type(l), "upgraded": line_upgrades_of(l).size() > 0}


func _stamp_drawn(id: String, type: String) -> void:
	var t: Dictionary = LKIND_PLAY.get(type, LKIND[type])
	var l = LINE_BY_PROJ.get(id)
	if l:
		l.draw = type
		l.w = t.w
		l.w0 = t.w
	if PI.has(id):
		PI[id].risk = float(t.get("risk", PI[id].get("risk", .8)))
		PI[id].draw = type
	for g in st.get("gen", []):
		if g.p.id == id and g.get("line"):
			g.line.draw = type
			g.line.w = t.w
			g.line.w0 = t.w
			g.p.risk = float(t.get("risk", g.p.get("risk", .8)))
			g.p.draw = type


func _migrate_drawn_types() -> void:
	for l in LINES:
		if l.get("draw"):
			if not l.get("w0"):
				l.w0 = l.get("w", 1.0)
			continue
		if l.get("custom") and absf(float(l.get("w", 1.0)) - .95) < .001:
			l.draw = "elev"
			l.w0 = .95
	for g in st.get("gen", []):
		if not g.get("line"):
			continue
		var gl: Dictionary = g.line
		if gl.get("draw"):
			continue
		if gl.get("custom") and absf(float(gl.get("w", 1.0)) - .95) < .001:
			gl.draw = "elev"
			gl.w0 = .95


func _apply_all_upgrades() -> void:
	for l in LINES:
		_apply_line_upgrades(l)


func _apply_line_upgrades(l: Dictionary) -> void:
	if not l.get("w0"):
		l.w0 = float(l.get("w", 1.0) if l.get("w") else 1.0)
	var w: float = float(l.w0)
	for key in line_upgrades_of(l):
		if UPGRADES.has(key):
			w *= float(UPGRADES[key].w)
	l.w = w


func _sync_gen_line(l: Dictionary) -> void:
	for g in st.get("gen", []):
		if g.get("line") and str(g.line.get("id", "")) == str(l.id):
			g.line.w = l.w
			g.line.w0 = l.get("w0", l.w)
			if l.get("draw"):
				g.line.draw = l.draw


func _line_by_id(lid: String) -> Variant:
	for l in LINES:
		if str(l.get("id", "")) == lid:
			return l
	return null
