extends "res://sim/sim_v4.gd"
## v6 layer: lines you draw yourself, challenges with stars, five more events.

## Line types for the drawing tool.
const LKIND := {
	"subway": {"n": "Subway (tunnel)", "k": "subway", "rate": 1.1, "yrs": 11, "w": 1.0, "col": "#00838f"},
	"elev": {"n": "Elevated metro", "k": "subway", "rate": .45, "yrs": 7, "w": .95, "col": "#6a3d9a"},
	"lrt": {"n": "LRT", "k": "lrt", "rate": .28, "yrs": 8, "w": 1.0, "col": "#2b8a86"},
	"brt": {"n": "BRT busway", "k": "brt", "rate": .045, "yrs": 4, "w": 1.0, "col": "#b5651d"},
	"rail": {"n": "Regional rail", "k": "go", "rate": .06, "yrs": 6, "w": 1.0, "col": "#5b6e7a"},
}
const LCOLS := ["#00838f", "#6a3d9a", "#d81b60", "#2e7d32", "#ef6c00", "#1565c0", "#8d6e63", "#c62828"]

## Challenges: id, icon, title, goal, deadline year.
const CHAL := [
	["relief", "🚇", "Downtown relief", "Get downtown trains under 92% full", 2040],
	["tame", "🛣️", "Tame the traffic", "Bring rush-hour delay under +25%", 2045],
	["barrie", "🏞️", "Barrie on board", "Get Barrie & South Simcoe to a 10% transit share", 2050],
	["carbon", "🌿", "Half the carbon", "Cut transport CO₂ in half", 2060],
	["builder", "🏗️", "Build, build, build", "Open 8 new rapid transit projects with debt under $25B", 2045],
	["mine", "✏️", "Your own line", "Open a line you drew yourself, carrying 50,000 riders a day", 2045],
]

const EVT6 := [
	["raccoon", "🦝", "Raccoons in the signal room", [["Raccoon-proof every signal room", "$0.05B. No more furry outages, and a viral thank-you video."], ["Patch it and hope", "Free today. Expect more delays and more raccoons."]], 0],
	["gardiner", "🚧", "The expressway is closed again", [["Run free trains during closures", "$0.06B. Some drivers try the train and like it."], ["Let drivers find their own way", "Free, but the traffic jams are legendary."]], 0],
	["cell", "📶", "No cell service underground", [["Pay for full coverage", "$0.1B. Riders feel safer and happier."], ["Leave it to the phone companies", "Free. Coverage arrives slowly, if at all."]], 0],
	["bunch", "🚌", "Buses arriving in packs", [["Signal priority and headway control", "$0.08B. Buses spread out and trips get faster."], ["Add more buses", "$0.12B. Shorter waits, though the packs remain."]], 0],
	["parade", "🏆", "A championship parade", [["Run every train and bus", "A little overtime and an unforgettable day."], ["Normal service", "Packed platforms and angry fans."]], 0],
]


func evt_list() -> Array:
	return EVT + EVT6


func evCond(id: String, y: int) -> bool:
	if id == "cell":
		return y > 2026
	return super(id, y)


func evText(id: String, c: Dictionary) -> String:
	match id:
		"raccoon": return "A family of raccoons has moved into a signal room and chewed through cables. Trains are running on manual control and the internet is in love with them."
		"gardiner": return "Emergency repairs close the downtown expressway for three weekends in a row. Talk radio is melting down."
		"cell": return "Riders still lose signal between stations, and safety advocates say it is dangerous."
		"bunch": return "Riders wait 25 minutes, then three buses show up at once. The photos are everywhere."
		"parade": return "A local team finally won it all. A million fans are heading downtown tomorrow."
	return super(id, c)


func evApply(id: String, k: int, c: Dictionary) -> void:
	var v4 = st.get("v4")
	match [id, k]:
		["raccoon", 0]: st.debt += .05; st.buzz += .5
		["raccoon", 1]:
			if v4: v4.backlog += .5
			st.shareShock -= .05
		["gardiner", 0]: st.debt += .06; st.shareShock += .1; st.buzz += .5
		["gardiner", 1]: st.buzz -= 1.5
		["cell", 0]:
			st.debt += .1
			if v4: v4.safe += 3
			st.buzz += 1
		["cell", 1]: pass
		["bunch", 0]:
			st.debt += .08
			for i in N: st.asc[i] += .006
		["bunch", 1]: st.debt += .12; st.buzz += 1
		["parade", 0]: st.debt += .02; st.buzz += 2; st.shareShock += .05
		["parade", 1]:
			st.buzz -= 1
			if v4: v4.safe -= 2
		_: super(id, k, c)


static func uniq(a: Array) -> Array:
	var out = []
	for x in a:
		if not out.has(x):
			out.append(x)
	return out


func lineLenKm(pts: Array) -> float:
	var L = 0.0
	for i in range(1, pts.size()):
		L += km(pts[i - 1], pts[i])
	return L


func customCost(type: String, pts: Array) -> Dictionary:
	var t: Dictionary = LKIND[type]
	var L = lineLenKm(pts)
	var per = .12 if type == "subway" else .06 if type == "elev" else .03 if type == "lrt" else .005
	return {"L": L, "cost": R.fixed(L * t.rate + pts.size() * per, 2), "yrs": int(t.yrs) + (2 if L > 25 else 0), "opex": R.fixed(L * t.rate * .012 + .01, 3)}


func ridersOn(l: Dictionary, net: Dictionary, m: Dictionary) -> int:
	var w: float = KW[l.kind] * float(l.get("w", 1.0) if l.get("w") else 1.0)
	var r = 0.0
	for i in l.zs:
		var tot: float = net.GO[i] if l.kind == "go" or l.kind == "up" else net.RT[i]
		if tot > 0:
			r += m.ridesZ[i] * minf(1, w / tot) * (.45 if l.kind == "go" else 1.0)
	return R.jround(r * 2e6)


## Rider forecast for a draft line: riders/day, new transit trips, zones served, share change per zone.
func forecastLine(type: String, pts: Array) -> Dictionary:
	if not st.get("last") or pts.size() < 2:
		return {}
	var t: Dictionary = LKIND[type]
	var m0 = travel(network())
	var zs = []
	for p in pts:
		zs.append(nearest(p))
	var l = {"id": "__fc", "name": "", "kind": t.k, "color": "#000", "status": "open", "pts": pts, "zs": uniq(zs), "w": t.w}
	LINES.append(l)
	var n1 = network()
	var m1 = travel(n1)
	LINES.pop_back()
	var d = maxf(0, m1.rides - m0.rides)
	var sh = []
	for i in N:
		sh.append(m1.share[i] - m0.share[i])
	return {"perDay": ridersOn(l, n1, m1), "newTrips": R.jround(d * 2e6), "zones": l.zs, "share": sh}


## Cost per yearly rider, same bands as the draw tool: A great value … D very expensive.
static func value_grade(cost_b: float, riders: int) -> Array:
	var cpk: float = cost_b * 1e9 / maxf(1.0, float(riders) * 300.0 * 30.0)
	if cpk < 4:
		return ["A", "Great value"]
	if cpk < 9:
		return ["B", "Solid"]
	if cpk < 18:
		return ["C", "Pricey"]
	return ["D", "Very expensive per rider"]


## Rider forecast for a built-in (or custom) project that is not open yet.
## Temporarily marks the project open, reads the model, then restores status.
## Does not call settle() or record(), so yearly results stay the same.
func forecastProject(id: String, m0: Dictionary = {}) -> Dictionary:
	var l = LINE_BY_PROJ.get(id)
	if not l or not st.get("last") or not st.proj.has(id):
		return {}
	var s: Dictionary = st.proj[id]
	if s.status == "open" or s.status == "cancelled":
		return {}
	var zs: Array = l.get("zs", [])
	if zs.is_empty() and l.get("pts"):
		var built = []
		for p in l.pts:
			built.append(nearest(p))
		zs = uniq(built)
	var probe = l.duplicate()
	probe.zs = zs
	var keep: String = s.status
	s.status = "open"
	var n1 = network()
	var m1 = travel(n1)
	s.status = keep
	if m0.is_empty():
		m0 = travel(network())
	var d = maxf(0.0, float(m1.rides) - float(m0.rides))
	var riders: int = ridersOn(probe, n1, m1)
	var p: Dictionary = PI.get(id, {})
	var grade: Array = value_grade(float(p.get("cost", 0.0)), riders)
	return {"perDay": riders, "newTrips": R.jround(d * 2e6), "zones": zs, "grade": grade[0], "gradeText": grade[1]}


func lineRidersNow(id: String) -> int:
	var l = LINE_BY_PROJ.get(id)
	if not l or not st.get("last") or not st.last.get("net") or st.proj[id].status != "open":
		return 0
	return ridersOn(l, st.last.net, st.last.m)


func registerGen(g: Dictionary) -> void:
	super(g)
	if g.get("line") and g.line.get("custom"):
		var l = LINE_BY_PROJ.get(g.p.id)
		if l:
			l.zs = uniq(l.zs)


func addCustomLine(type: String, pts: Array, name: String, color: String, build: bool) -> String:
	var t: Dictionary = LKIND[type]
	var c = customCost(type, pts)
	var y: int = st.year
	var id = "gu%d_%d" % [st.gen.size(), y]
	var g = {"p": {"id": id, "name": name, "side": "t", "by": "you", "cost": c.cost, "yrs": c.yrs, "opex": c.opex, "risk": 1.1 if type == "subway" else .8, "line": id,
			"desc": "Your own %s: %d km, %d stations." % [String(t.n).to_lower(), R.jround(c.L), pts.size()], "gen": 1, "custom": 1},
		"line": {"id": id, "name": name, "kind": t.k, "color": color, "status": "proposed", "pts": pts, "proj": id, "custom": 1, "w": t.w, "stns": pts.size()}}
	st.gen.append(g)
	registerGen(g)
	st.proj[id] = {"status": "proposed", "spent": 0.0, "by": null}
	if build:
		startProject(id, "you")
	return id


func v6Ensure() -> void:
	if not st.get("v6"):
		st.v6 = {"chal": null, "stars": 0, "fc": {}, "paperY": null}


## The challenge list for this region: the outer-town challenge names a town of the region
## (region.json "outer_challenge": {"zone", "title", "goal"}); region 1 keeps Barrie.
func challenges() -> Array:
	var oc: Dictionary = Region.data().get("outer_challenge", {})
	if oc.is_empty():
		return CHAL
	var out = []
	for c in CHAL:
		out.append([c[0], c[1], oc.title, oc.goal, c[4]] if c[0] == "barrie" else c)
	return out


func chalById(id: String) -> Array:
	for c in challenges():
		if c[0] == id:
			return c
	return []


func chalTest(id: String) -> bool:
	var h: Array = st.hist
	match id:
		"relief":
			var cr: float = st.get("crowd", 0.0)
			return (cr if cr else 1.0) < .92
		"tame": return st.get("tti") != null and h.size() > 0 and h[-1].tti < 1.25
		"barrie": return st.get("last") != null and st.last.m.share[ZI[Region.data().get("outer_challenge", {}).get("zone", "ba")]] >= .10
		"carbon": return h.size() > 0 and h[-1].co2 <= h[0].co2 * .5
		"builder":
			var n = 0
			for pid in st.proj:
				var s: Dictionary = st.proj[pid]
				var p = PI.get(pid)
				if s.status == "open" and s.get("opened", 0) > 2026 and p and p.side == "t" and (p.get("line") or p.get("custom")):
					n += 1
			return n >= 8 and st.debt < 25
		"mine":
			for pid in st.proj:
				var p = PI.get(pid)
				if st.proj[pid].status == "open" and p and p.get("custom") and lineRidersNow(pid) >= 50000:
					return true
	return false


func chalYear() -> void:
	v6Ensure()
	var C = st.v6.chal
	if not C or C.get("done"):
		return
	var d = chalById(C.id)
	if d.is_empty():
		return
	if chalTest(C.id):
		var s = 1
		if st.year <= d[4] - 5:
			s = 2
		if s == 2 and st.approval >= 55:
			s = 3
		C.done = st.year
		C.stars = s
		st.buzz += 2
		news("Challenge complete: %s in %d, %d star%s." % [d[2], st.year, s, "s" if s > 1 else ""])
		if st.get("v5"):
			st.v5.chron.push_front({"y": st.year, "ic": "⭐", "t": "Challenge complete: " + d[2], "c": "★".repeat(s)})
		C.toast = 1
	elif st.year > d[4]:
		C.done = st.year
		C.stars = 0
		news("Challenge failed: %s was not done by %d." % [d[2], d[4]])


func pickChallenge(id: String) -> void:
	v6Ensure()
	st.v6.chal = {"id": id, "from": st.year}


func v6Year() -> void:
	v6Ensure()
	chalYear()


## v6Year runs right after v5Year in the yearly step.
func v5Year() -> void:
	super()
	v6Year()
