extends "res://sim/sim_v3.gd"
## v4 layer (ageing, school runs, deliveries, ride-hailing, safety, health,
## construction disruption, repair backlog, displacement, the 407 lease,
## holidays) and the v5 grand-strategy layer (decision events, ambitions,
## chronicle).


func v4Init() -> void:
	var V = {}
	st.v4 = V
	V.old = .175; V.wt = 4.08; V.wt0 = 4.08; V.access = .94; V.school = .12; V.ecom = .08; V.rh = .2; V.rh0 = .2; V.carShare = .02; V.safe = 62.0; V.safe0 = 62.0
	V.night = 1; V.backlog = 3.0; V.slowKm = 8.0; V.gent = R.filled(N, 0.0); V.displaced = R.filled(N, 0.0); V.dispTot = 0.0
	V.rtPrev = st.last.net.RT.duplicate() if st.get("last") else R.filled(N, 0.0)
	V.pl = {"fos": 0, "schoolSt": 0, "hubs": 0, "rhFee": .3, "ambass": 0, "night": 1, "fixit": 0, "incl": 0, "zone": 0, "toll407": "free"}
	V.changes = []
	V.polPrev = st.pol.duplicate()
	V.r407 = null
	V.cdis = R.filled(N, 0.0)
	V.health = {"pol": 700.0, "act": 0.0}
	V.prod = R.filled(N, 1.0)
	V.fosY = 0
	V.popP = 0.0
	V.zoneHit = 0


# ---------------------------------------------------------------- hooks
func v4load(i: int) -> float:
	var V = st.get("v4")
	if not V:
		return 1.0
	return 1 + (V.school - .12) * .8 - .3 * (V.old - .175) + (.04 if i < 2 else .015) * (V.ecom - .08) / .17 * (.5 if V.pl.hubs else 1.0) + (.03 if i < 3 else .008) * (V.rh - .2) / .8


func v4asc(i: int) -> float:
	var V = st.get("v4")
	if not V:
		return 0.0
	return ((V.safe - V.safe0) / 30.0) * .25 * (1.0 if i < 4 else .5) + (.01 * (V.pl.night - 1) if i == 0 else 0.0)


func v4bus(i: int) -> float:
	var V = st.get("v4")
	if not V:
		return 1.0
	return 1 - V.cdis[i] * 1.5


func v3prod(i: int) -> float:
	var V = st.get("v4")
	return super(i) * (V.prod[i] if V else 1.0)


func v3busM(i: int) -> float:
	return super(i) * v4bus(i)


func network() -> Dictionary:
	var o = super()
	var V = st.get("v4")
	if not V:
		return o
	for p in PJ:
		var s: Dictionary = st.proj[p.id]
		if s.status != "building" or not p.get("line"):
			continue
		var l = LINE_BY_PROJ.get(p.id)
		if not l or not l.get("zs"):
			continue
		var surf: bool = l.kind == "lrt" or l.kind == "streetcar" or l.kind == "brt"
		for zi in l.zs:
			o.CAP[zi] *= 1 - (.03 if surf else .01)
	var slow = minf(.25, V.slowKm / 300.0)
	for i in 4:
		o.RT[i] *= 1 - slow
	return o


func intCap(i: int) -> float:
	var V = st.get("v4")
	var f = 1.0
	if V:
		f = 1 + .035 * V.pl.zone - .03 * V.pl.incl / 10.0
	return super(i) * f


# ---------------------------------------------------------------- holidays
func holidayOf(day: int, y: int) -> Array:
	var d = JS.date_of(y, day)
	var m: int = d.m
	var dt: int = d.dt
	var wd: int = d.wd
	var mon = func(mo: int, n: int) -> int:
		var f = JS.date_of(y, _doy(y, mo, 1))
		var first: int = (8 - f.wd) % 7 + 1
		return first + 7 * (n - 1)
	if m == 0 and dt == 1: return ["New Year's Day", .5]
	if m == 11 and dt == 25: return ["Christmas Day", .35]
	if m == 11 and dt == 26: return ["Boxing Day sales", .9]
	if m == 6 and dt == 1: return ["Canada Day", .55]
	if m == 1 and dt == mon.call(1, 3): return ["Family Day", .6]
	if m == 7 and dt == mon.call(7, 1): return ["Civic Holiday", .6]
	if m == 8 and dt == mon.call(8, 1): return ["Labour Day", .6]
	if m == 9 and dt == mon.call(9, 2): return ["Thanksgiving", .6]
	if m == 4 and wd == 1 and dt >= 18 and dt <= 24: return ["Victoria Day", .6]
	if m == 11 and dt >= 20 and dt <= 31: return ["Holiday break", .82]
	if (m == 10 and dt >= 25) or (m == 11 and dt < 20):
		return ["Holiday shopping", 1.08] if (wd == 6 or wd == 0) else []
	if ((m >= 5 and m <= 7) or (m == 4 and dt > 20)) and (wd == 5 or wd == 0):
		return ["Cottage traffic", 1.0]
	return []


## Day of year (0-based) for month mo (0-11), date dt.
func _doy(y: int, mo: int, dt: int) -> int:
	var a = Time.get_unix_time_from_datetime_dict({"year": y, "month": 1, "day": 1, "hour": 12})
	var b = Time.get_unix_time_from_datetime_dict({"year": y, "month": mo + 1, "day": dt, "hour": 12})
	return int(round((b - a) / 86400.0))


## Holidays come from the day being simulated (v6.1); days without a number get none.
func dayFx(day: Dictionary) -> Dictionary:
	var k = super(day)
	if st.is_empty():
		return k
	var dd = day.get("d")
	if typeof(dd) != TYPE_INT and typeof(dd) != TYPE_FLOAT:
		return k
	var h = holidayOf(int(dd), st.year)
	if h and h[1] != 1:
		k = k.duplicate()
		k.dem = k.dem * h[1]
	return k


# ---------------------------------------------------------------- yearly
func v4Year(m: Dictionary) -> void:
	if not st.get("v4"):
		v4Init()
	var V: Dictionary = st.v4
	var y: int = st.year
	var r = Rg([st.seed, "v4", y])
	var t = totals()
	var P: Dictionary = V.pl
	# ageing and accessible transit
	var imm: float = st.fed.get("imm", 1.0) if st.get("fed") else 1.0
	if imm == 0: imm = 1.0
	V.old = clamp_(V.old + (.0024 if y < 2066 else .0008) * (1.25 - .5 * imm) - (.001 if st.fx.imm > 0 and st.fx.immSign > 0 else 0.0), .15, .32)
	V.access = minf(1, V.access + .012)
	var fosF = 1.0
	if P.fos:
		V.fosY = V.get("fosY", 0) + 1
		fosF = 1 - .18 * minf(1, V.fosY / 5.0)
	var wt: float = V.wt0 * pow(t.pop / st.base.pop, 1) * pow(V.old / .175, 1.3) * fosF * (1 - .3 * (V.access - .94))
	V.wt = wt
	var wtCost: float = (wt - V.wt0) * .058
	V.wtCost = wtCost
	# school runs
	var crowd = 1.0
	if st.get("v3"):
		var kids = 0.0
		for z in st.z:
			kids += z.pop * kidShare()
		crowd = kids / R.asum(st.v3.seats)
	var sr: float = .12 + (crowd - 1) * .1 - (.03 if P.schoolSt else 0.0) - (popAvg(m.act) - .049) * .3
	if r.n() < .12:
		sr += .015
		news("School bus driver shortage: dozens of routes cancelled for weeks, so more parents drive.")
	V.school = clamp_(sr, .05, .2)
	# deliveries
	V.ecom = .08 + .2 / (1 + exp(-(y - 2045) / 9.0))
	# ride-hailing and car sharing
	var rhG: float = (.08 if st.get("av") else .02) * (1 - P.rhFee * .08)
	var popP: float = V.get("popP", 0.0)
	if popP == 0: popP = t.pop
	V.rh = minf(1.6 if st.get("av") else .5, V.rh * (1 + rhG) * (t.pop / popP))
	V.popP = t.pop
	V.carShare = minf(.12, V.carShare + (.004 if st.get("av") else .0012))
	var rhRev: float = V.rh * 1e6 * 365 * P.rhFee / 1e9 * .9
	V.rhRev = rhRev
	# perceived transit safety
	var ds: float = (1.2 if P.ambass else 0.0) + (V.safe0 - V.safe) * .15 - ((st.crowd - 1) * 10 if st.crowd > 1.05 else 0.0) - st.get("aust", 0.0) * 8
	if r.n() < .15:
		ds -= 5
		news(["A violent incident on the subway rattles riders; ridership dips for weeks.", "Viral video of a fight on a streetcar sparks calls for more transit safety staff.", "A stabbing at a station leads to more police patrols and debate about mental health outreach."][int(floor(r.n() * 3))])
	V.safe = clamp_(V.safe + ds, 25, 90)
	# health
	var h0: Dictionary = st.hist[0]
	var act = popAvg(m.act)
	var co2: float = st.hist[-1].co2 if st.hist.size() else h0.co2
	V.health.pol = 700 * pow(maxf(.05, co2) / h0.co2, .9) * pow(t.pop / st.base.pop, .3)
	V.health.act = 2600 * (act - h0.act)
	# night service
	var nCost: float = (P.night - 1) * .08
	# construction disruption
	V.cdis = R.filled(N, 0.0)
	V.prod = R.filled(N, 1.0)
	for p in PJ:
		var s: Dictionary = st.proj[p.id]
		if s.status != "building" or not p.get("line"):
			continue
		var l = LINE_BY_PROJ.get(p.id)
		if not l or not l.get("zs"):
			continue
		var surf: bool = l.kind == "lrt" or l.kind == "streetcar" or l.kind == "brt"
		for zi in l.zs:
			V.cdis[zi] = minf(.12, V.cdis[zi] + (.04 if surf else .015))
			V.prod[zi] *= .995 if surf else .998
		if s.get("start") == y and surf:
			news("Construction starts on %s: years of lane closures and bus detours on the route, and nearby shops brace for a slow stretch." % p.name)
	# maintenance backlog and slow zones
	var aus: float = st.get("aust", 0.0)
	V.backlog = maxf(0, V.backlog * .94 + .25 + aus * 1.5 - (.6 if P.fixit else 0.0))
	V.slowKm = minf(60, V.backlog * 2.7)
	if V.backlog > 8 and r.n() < .3:
		news("Track and signal failures close part of %s for a weekend. The repair backlog is now %s." % [["Line 1", "Line 2", "Line 4", "the streetcar network"][int(floor(r.n() * 4))], B(V.backlog)])
	# neighbourhood change near new stations
	var RT: Array = st.last.net.RT
	var hp = []
	for i in N:
		hp.append(homePrice(i))
	var hpAvg = 0.0
	for i in N:
		hpAvg += hp[i] * st.z[i].pop
	hpAvg /= t.pop
	var disp = 0.0
	for i in N:
		var z: Dictionary = st.z[i]
		var jump: float = maxf(0, RT[i] - V.rtPrev[i])
		V.gent[i] = clamp_(V.gent[i] * .9 + jump * .04 + maxf(0, hp[i] / hpAvg - 1.15) * .05, 0, 1)
		var d: float = z.pop * V.gent[i] * .004 * (1 - P.incl / 40.0)
		V.displaced[i] += d
		disp += d
	V.rtPrev = RT.duplicate()
	V.dispTot += disp
	if disp > .004 and r.n() < .35:
		var i: int = V.gent.find(R.amax(V.gent))
		news("Rents jump near new stations in %s. Longtime tenants are being priced out to cheaper, car-dependent suburbs." % zname(i))
		var a = null
		for ag in st.agents:
			if ag.h == i and ag.w != null and ag.t.thrift > .5:
				a = ag
				break
		if a:
			var cands = []
			for j in N:
				if j != i:
					cands.append([hp[j], j])
			cands = R.sort_by(cands, func(p, q): return p[0] - q[0])
			var to: int = cands[0][1]
			a.h = to
			a.log.push_front({"y": y, "txt": "Our rent went up 30%% after the new line opened. We moved to %s." % zname(to)})
	# 407 ETR lease (99 years from 1999)
	var p407 = PI.get("r_407")
	if p407 and st.proj.r_407.status == "proposed":
		var yrs = maxi(0, 2098 - y)
		p407.cost = R.fixed(maxf(1, 48 * pow(yrs / 72.0, .9) * pow(st.glob.rate / .0225 if st.get("glob") else 1.0, .3)), 1)
		p407.costTxt = "≈" + B(p407.cost)
	if y == 2098 and p407 and st.proj.r_407.status != "open":
		var pc: bool = st.prov.party == "PC"
		V.r407 = P.get("toll407", "free")
		if pc and V.r407 != "market":
			V.r407 = "free"
		st.proj.r_407.status = "open"
		st.proj.r_407.opened = y
		if V.r407 == "free":
			st.flags.u407 = 1.0
			news("The 99-year 407 ETR lease ends. The highway returns to Ontario and tolls come off. Traffic floods off the 401.")
		else:
			st.flags.u407 = .85 if V.r407 == "low" else .7
			news("The 407 ETR lease ends and the highway returns to Ontario, which keeps %s tolls and puts the money into transit." % ("low" if V.r407 == "low" else "congestion-based"))
	if V.r407 and V.r407 != "free":
		st.debt = maxf(0, st.debt - (.4 if V.r407 == "low" else .9))
	# costs of your choices (borrowed by the authority) and new revenue
	var cost: float = (.05 if P.fos else 0.0) + (.12 if P.ambass else 0.0) + nCost + (.6 if P.fixit else 0.0) + (.04 if P.hubs else 0.0) + (.02 if P.schoolSt else 0.0) + maxf(0, wtCost) * .5
	V.cost = cost
	st.debt = maxf(0, st.debt + cost - rhRev)
	if P.zone and not V.get("zoneHit"):
		st.buzz -= 1.5 * P.zone
		V.zoneHit = 1


func v4Record() -> void:
	var V = st.get("v4")
	if not V:
		return
	var h: Dictionary = st.hist[-1]
	h.polDeaths = V.health.pol
	h.actLives = V.health.act
	h.old = V.old
	h.wt = V.wt
	h.safe = V.safe
	h.slowKm = V.slowKm
	h.displaced = V.dispTot
	h.rh = V.rh


# ================================================================ v5: grand strategy
func v5Ensure() -> void:
	if not st.get("v5"):
		st.v5 = {"ev": null, "seen": {}, "chron": [], "amb": null, "ambDone": [], "evN": 0}


func rnd(r: JS.Rng, a: Array):
	return a[int(floor(r.n() * a.size()))]


func zn(i: int) -> String:
	var s: String = ZD[i].name
	for k in s.length():
		if s[k] == "," or s[k] == "&":
			return s.substr(0, k).strip_edges()
	return s.strip_edges()


## Decision events: id, icon, title, options [label, effect text], default option.
const EVT := [
	["strike", "✊", "Transit strike looming", [["Settle generously", "Costs $0.6B over the contract. Labour peace and a small approval bump."], ["Offer a modest deal", "Half the time they take it. Otherwise a two-week strike: ridership drops this year and people are angry."], ["Legislate them back to work", "No strike, but trust drops: approval down and riders feel the system is on edge."]], 0],
	["bridge", "🌉", "Cracks found in a highway bridge", [["Close it and rebuild now", "$0.35B and a summer of detours, but the backlog shrinks and the new bridge carries more traffic."], ["Patch it and keep it open", "Cheap today. Adds to the repair backlog, which means slow zones later."]], 0],
	["dev", "🏗️", "A developer offers to pay for a station", [["Accept, with affordable units", "More homes and riders by the station. Some neighbours fight it, and rents nearby climb."], ["Decline", "Nothing changes. The neighbourhood stays as it is."]], 0],
	["heat", "🌡️", "Heat wave buckles the rails", [["Fund a rail-cooling program", "$0.2B for heat-proof track, rail paint and cooling systems. Fewer heat slowdowns from now on."], ["Ride it out", "Slower trips this year and some riders switch to driving."]], 0],
	["olympics", "🏅", "A bid for the Olympics", [["Back the bid", "$1.5B up front, a big approval boost, and transit gets a lasting boost downtown."], ["Stay out", "No cost. Some say the region lacks ambition."]], 1],
	["robotaxi", "🤖", "Robotaxis want the whole region", [["Allow them everywhere", "Cheap rides pull people off transit and add empty cars circling the roads."], ["Only as feeders to stations", "Robotaxis connect suburbs to rapid transit. Ridership up a little."], ["Ban them", "Nothing changes. Tech supporters grumble."]], 1],
	["cyber", "💻", "Ransomware hits the fare system", [["Free rides while it is rebuilt", "Costs fare revenue, but riders love it and some keep riding."], ["Pay the ransom", "Quick and cheap, and very unpopular. Delivery reform takes a hit."]], 0],
	["widen", "🛣️", "A suburb demands a wider highway", [["Promise a widening", "Roads get more capacity, which fills up again within a few years. $0.5B."], ["Offer express buses instead", "$0.1B. A smaller win for drivers but more people ride."], ["Say no", "Free, but the mayor will remember it."]], 1],
	["storm", "❄️", "Snow budget blown in January", [["Borrow to keep plowing", "$0.15B. Roads and bus routes stay clear."], ["Cut overnight service", "Saves money. Night workers are stuck, and approval dips."]], 0],
	["shelter", "🏚️", "People sheltering in stations", [["Fund outreach workers", "$0.3B over a few years. Riders feel safer and people get housed."], ["Send in police", "Cheaper. Safety improves a little, but it is controversial."]], 0],
	# titles may hold {region} names; the event dialog fills them with Region.f
	["audit", "🔍", "{nation} offers a delivery audit", [["Accept the audit", "Some embarrassment now, but future projects slip less."], ["Decline", "No change."]], 0],
	["bike", "🚲", "Bike lanes on a main street", [["Build them", "More people walk and cycle. A loud fight at council."], ["Keep the parking", "Drivers and shop owners are pleased."]], 0],
]


## Events in play (later layers add more).
func evt_list() -> Array:
	return EVT


func evtById(id: String) -> Array:
	for e in evt_list():
		if e[0] == id:
			return e
	return []


func _building_lines() -> Array:
	return LINES.filter(func(l): return l.get("proj") and st.proj.has(l.proj) and st.proj[l.proj].status == "building")


func evCond(id: String, y: int) -> bool:
	match id:
		"strike": return y > 2027
		"dev": return _building_lines().size() > 0
		"heat": return y > 2028
		"olympics": return y >= 2028 and y <= 2034
		"robotaxi": return y > 2032
		"cyber": return y > 2027
		"shelter": return st.get("v4") and st.v4.safe < 55
		"audit": return y > 2027
	return true


## Extra context some events pick (which zone or line).
func evCtx(id: String, r: JS.Rng) -> Dictionary:
	match id:
		"bridge": return {"i": int(floor(r.n() * mini(13, N)))}
		"dev":
			var l: Dictionary = rnd(r, _building_lines())
			return {"ln": l.name, "i": l.zs[int(floor(l.zs.size() / 2.0))] if l.get("zs") else 0}
		"widen": return {"i": 6 + int(floor(r.n() * (N - 6)))}
		"bike": return {"i": int(floor(r.n() * N))}
	return {}


func evText(id: String, c: Dictionary) -> String:
	match id:
		"strike": return "The transit unions' contract runs out at midnight. They want raises that keep up with rents in the region. Riders are already stocking up on bike-share passes."
		"bridge": return "Inspectors found serious cracking on a bridge carrying a highway through %s. It is safe for now, but not forever." % zn(c.i)
		"dev": return "A developer will cover part of a new station on %s if they can build three towers on top of it." % c.ln
		"heat": return "Day after day over 35°C. Rails are kinking, and trains are crawling through slow orders."
		"olympics": return "City council wants to bid for the Summer Olympics. Supporters say it would fast-track transit. Critics point to Montreal's 30-year stadium debt."
		"robotaxi": return "A robotaxi company wants permission to run driverless cars across the region. It offers cheap rides at first."
		"cyber": return "Fare gates and fare card readers are down across the region. The hackers want payment in crypto."
		"widen": return "%s council says gridlock is strangling local business and wants the highway widened." % zn(c.i)
		"storm": return "Three big storms in a row. The winter maintenance budget is gone before February."
		"shelter": return "With shelters full, more people are sleeping in stations. Riders are uneasy and outreach groups say they need help."
		"audit": return Region.f("The federal government will send its project experts to audit {agency}'s delivery, if {province} agrees.")
		"bike": return "Cyclists want protected lanes on a main street in %s. Some businesses fear losing parking." % zn(c.i)
	return ""


func evApply(id: String, k: int, c: Dictionary) -> void:
	var v4 = st.get("v4")
	match [id, k]:
		["strike", 0]: st.debt += .6; st.buzz += 1
		["strike", 1]:
			if c.r.n() < .5:
				st.shareShock -= .45; st.buzz -= 2.5
				news("The transit strike lasted two weeks before a deal was reached.")
			else:
				news("The unions narrowly accepted the modest offer.")
		["strike", 2]:
			st.buzz -= 3
			if v4: v4.safe -= 3
		["bridge", 0]:
			st.debt += .35; st.buzz -= 1.5; st.shareShock += .12; st.k[c.i] *= 1.01
			if v4: v4.backlog = maxf(0, v4.backlog - .5)
		["bridge", 1]:
			if v4: v4.backlog += 1.5
		["dev", 0]:
			st.asc[c.i] += .04; st.buzz -= .5
			if v4: v4.gent[c.i] = v4.gent[c.i] + .05
		["heat", 0]:
			st.debt += .2
			if v4: v4.backlog = maxf(0, v4.backlog - .6)
		["heat", 1]: st.shareShock -= .2
		["olympics", 0]: st.debt += 1.5; st.buzz += 3; st.asc[0] += .05; st.asc[1] += .03
		["olympics", 1]: st.buzz -= .5
		["robotaxi", 0]:
			if v4: v4.rh *= 1.25
			st.shareShock -= .15; st.buzz += 1
		["robotaxi", 1]:
			for i in range(4, N): st.asc[i] += .012
		["robotaxi", 2]: st.buzz -= 1
		["cyber", 0]: st.debt += .08; st.shareShock += .2; st.buzz += 1
		["cyber", 1]: st.debt += .03; st.buzz -= 2.5; st.reform = maxf(0, st.reform - .02)
		["widen", 0]: st.debt += .5; st.k[c.i] *= 1.03; st.buzz += 1.5
		["widen", 1]: st.debt += .1; st.asc[c.i] += .03
		["widen", 2]: st.buzz -= 1.5
		["storm", 0]: st.debt += .15
		["storm", 1]:
			st.buzz -= 1
			if v4: v4.safe -= 1
		["shelter", 0]:
			st.debt += .3
			if v4: v4.safe += 6
		["shelter", 1]:
			if v4: v4.safe += 3
			st.buzz -= 1
		["audit", 0]: st.reform = minf(1, st.reform + .06); st.buzz -= 1
		["bike", 0]:
			st.debt += .04; st.asc[c.i] += .01; st.z[c.i].bike += .006; st.buzz -= .5
		["bike", 1]: st.buzz += .5


func v5Year() -> void:
	v5Ensure()
	var V: Dictionary = st.v5
	var y: int = st.year
	var r = Rg([st.seed, "v5ev", y])
	if V.ev:
		resolveEv(V.ev.def, true)
	if r.n() < .55:
		var ok = []
		for e in evt_list():
			# condition is only checked for events not seen in the last 6 years (JS short-circuit)
			if V.seen.get(e[0], 0) < y - 6 and evCond(e[0], y):
				ok.append(e)
		if ok.size():
			var e: Array = rnd(r, ok)
			var ctx = evCtx(e[0], r)
			V.seen[e[0]] = y
			V.ev = {"id": e[0], "y": y, "ctx": ctx, "def": e[4]}
			V.evN += 1
			if batch_busy:
				resolveEv(e[4], true)
	ambitionYear()


func resolveEv(k: int, auto: bool) -> void:
	var V: Dictionary = st.v5
	var E = V.ev
	if not E:
		return
	var e = evtById(E.id)
	V.ev = null
	if e.is_empty():
		return
	var kk = k if k < e[3].size() else 0
	var o: Array = e[3][kk]
	var ctx: Dictionary = E.ctx.duplicate()
	ctx.r = Rg([st.seed, "v5o", E.y])
	evApply(E.id, kk, ctx)
	V.chron.push_front({"y": E.y, "ic": e[1], "t": Region.f(e[2]), "c": o[0], "auto": auto})
	if V.chron.size() > 80:
		V.chron.resize(80)
	if not auto:
		news("%s: you chose \"%s\"." % [Region.f(e[2]), o[0]])


## Ambitions: id, icon, title, description, higher-is-better
const AMB := [
	["commute", "⏱️", "Shorter commutes", "Cut the average commute by 3 minutes", false],
	["share", "🚆", "A transit region", "Reach a 25% transit share", true],
	["co2", "🌿", "Clean air", "Cut transport CO₂ by a third", false],
	["debt", "🏦", "Pay as you go", "Keep authority debt under $15B", false],
	["delay", "🚗", "Unjam the roads", "Bring rush-hour delay under +25%", false],
	["active", "🚲", "Walkable cities", "Get walking and cycling to 9% of trips", true],
]


func ambById(id: String) -> Array:
	for a in AMB:
		if a[0] == id:
			return a
	return []


func ambGoal(id: String) -> float:
	match id:
		"commute": return st.hist[0].avgT - 3
		"share": return .25
		"co2": return st.hist[0].co2 * .67
		"debt": return 15.0
		"delay": return 1.25
		"active": return .09
	return 0.0


func ambValue(id: String, h: Dictionary) -> float:
	match id:
		"commute": return h.avgT
		"share": return h.share
		"co2": return h.co2
		"debt": return h.debt
		"delay": return h.tti
		"active": return h.act
	return 0.0


func ambitionYear() -> void:
	var V: Dictionary = st.v5
	var a = V.amb
	if not a or st.hist.is_empty():
		return
	var h: Dictionary = st.hist[-1]
	var d = ambById(a.id)
	var v = ambValue(a.id, h)
	var ok: bool = v >= a.goal if d[4] else v <= a.goal
	if ok:
		V.ambDone.append({"id": a.id, "y": st.year, "ok": true})
		V.amb = null
		st.buzz += 4
		V.chron.push_front({"y": st.year, "ic": "🏆", "t": "Ambition achieved: " + d[2], "c": d[3]})
		news("Ambition achieved: %s! %s." % [d[2], d[3]])
		st.toasts.append({"k": "amb", "t": "🏆 Ambition achieved", "d": d[3]})
	elif st.year >= a.by:
		V.ambDone.append({"id": a.id, "y": st.year, "ok": false})
		V.amb = null
		st.buzz -= 2
		V.chron.push_front({"y": st.year, "ic": "⌛", "t": "Ambition missed: " + d[2], "c": d[3]})
		news("Ambition missed: %s. Voters noticed." % d[2])


func pickAmbition(id: String) -> void:
	v5Ensure()
	st.v5.amb = {"id": id, "goal": ambGoal(id), "by": st.year + 20, "from": st.year}
