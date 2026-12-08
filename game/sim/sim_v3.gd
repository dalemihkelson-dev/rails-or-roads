extends "res://sim/sim_core.gd"
## v3 layer: education, hospitals and paramedics, the power grid, water and
## sewer, broadband, parking, freight, big job sites, Island ferries and Billy
## Bishop, and upper-tier regions.

var CAMPUS: Array
var HOSP: Array = []
var PLANT: Array
var REG: Array
var WS0: Dictionary
var EMS0: Dictionary
var BB0: Dictionary
var PMIN0: Dictionary


func _init() -> void:
	super()
	CAMPUS = T.CAMPUS
	PLANT = T.PLANT
	REG = T.REG
	WS0 = T.WS0
	EMS0 = T.EMS0
	BB0 = T.BB0
	PMIN0 = T.PMIN0


func _reset_tables() -> void:
	super()
	HOSP = T.HOSP.duplicate(true)


func zix(id: String) -> int:
	return ZI[id]


func reg_of(i: int) -> int:
	for g in REG.size():
		if REG[g].zones.has(ZD[i].id):
			return g
	return -1


func kidShare() -> float:
	return maxf(.12, .155 - .0004 * (st.year - 2026))


func v3Init() -> void:
	var r = Rg([st.seed, "v3init"])
	var y: int = st.year
	var V = {}
	st.v3 = V
	V.campus = []
	for c in CAMPUS:
		V.campus.append({"k": c[4]})
	V.intl = .6
	V.seats = []
	for i in N:
		var kids: float = st.z[i].pop * .155
		var grow: bool = ["br", "mi", "du", "ba", "mk", "va"].has(ZD[i].id)
		V.seats.append(kids * (.94 if grow else 1.02))
	V.schPipe = []
	V.beds = []
	for z in ZD:
		var b = 0.0
		for h in HOSP:
			if h[3] == z.id and not h[5]:
				b += h[4]
		V.beds.append(b)
	V.hospOpen = []
	for h in HOSP:
		V.hospOpen.append(int(h[5]) + R.jround(r.n() * 2.2) if h[5] else 0)
	V.beds0 = V.beds.duplicate()
	V.pop0 = []
	for z in st.z:
		V.pop0.append(z.pop)
	V.ws = []
	for i in N:
		V.ws.append(st.z[i].pop * WS0[ZD[i].id])
	V.wsB = [{"z": "va", "add": .12, "y": 2031, "zs": ["va", "mk", "rh"], "name": "Duffin Creek expansion for York Region"}]
	V.bb = []
	for z in ZD:
		V.bb.append(BB0[z.id])
	V.bb0 = V.bb.duplicate()
	V.remoteOff = 0.0
	V.pmin = []
	for c in CITIES:
		var pm = PMIN0.get(c.id)
		V.pmin.append(pm if pm else .3)
	V.goPark = "free"
	V.plants = []
	for p in PLANT:
		V.plants.append({"id": p[0], "gw": p[5], "on": int(p[6]), "off": int(p[7]), "st": "on" if p[6] <= y else "plan"})
	var pk = _plant(V, "pick")
	pk.refurb = [2027, 2035 + R.jround(r.n() * 2.5)]
	var smr = _plant(V, "smr")
	smr.st = "building"
	smr.on = 2030 + R.jround(r.n() * 2)
	V.newGen = []
	V.capex = 0.0
	V.bill = 1.0
	V.outages = 0
	V.outTot = 0
	V.margin = .18
	V.fr = {"rail": .30, "port": 12.0, "idx": 1.0, "ind0": st.secT[1] if st.get("secT") else 1.0, "reliability": .70, "investYears": 0, "corridor": FreightModel.corridor_initial()}
	V.ems = []
	for z in ZD:
		V.ems.append(EMS0[z.id])
	V.ems0 = V.ems.duplicate()
	V.ferry = {"cap": 30.0, "lineDays": 0, "order": [{"y": 2027 + R.jround(r.n()), "add": 4}, {"y": 2028 + R.jround(r.n() * 1.5), "add": 4}], "retire": [{"y": 2029, "sub": 3}]}
	V.bb2033 = null
	V.bbPax = 2.9
	V.bbLobby = null
	V.jobs = {"stellantis": "idle", "honda": "paused", "dofasco": "eaf"}
	V.reg = []
	for g in REG:
		V.reg.append({"form": "two", "levy": 0.0, "flex": g.budget * .15, "trS0": 0.0, "trStock": 0.0, "roads0": 0.0, "ems0": 0.0, "chairApp": true, "last": "", "busM": 1.0, "emsF": 1.0})
	V.pl = {"upass": 0, "frInc": 0, "emLanes": 0}
	V.lastProp = 0
	V.log = []
	V.prop = null
	V.edA0 = null
	v3EdA()
	V.edA0 = V.edA.duplicate()
	V.stu0 = V.stuZ.duplicate()
	V.jobs0 = []
	for z in st.z:
		V.jobs0.append(z.jobs)
	regionBudgets(true)


func _plant(V: Dictionary, id: String) -> Dictionary:
	for p in V.plants:
		if p.id == id:
			return p
	return {}


func v3log(t: String) -> void:
	var V: Dictionary = st.v3
	V.log.push_front({"y": st.year, "t": t})
	if V.log.size() > 60:
		V.log.resize(60)


# ---------------------------------------------------------------- hooks used by the core model
func v3wsF(i: int) -> float:
	var V = st.get("v3")
	if not V:
		return 1.0
	var z: Dictionary = st.z[i]
	return clamp_((V.ws[i] - z.pop) / (.02 * z.pop), 0, 1)


func v3busM(i: int) -> float:
	var V = st.get("v3")
	if not V:
		return 1.0
	var g = reg_of(i)
	return 1.0 if g < 0 else V.reg[g].busM


func v3asc(i: int) -> float:
	var V = st.get("v3")
	if not V or not V.get("edA0"):
		return 0.0
	var a: float = V.edA[i] - V.edA0[i]
	if V.pl.upass:
		a += .04 * V.stuZ[i] / maxf(.01, st.z[i].pop) * 6
	if V.goPark == "garage" and i > 3:
		a += .02
	if V.goPark == "paid" and i > 3:
		a -= .015
	return a


func v3truck() -> float:
	var V = st.get("v3")
	return V.fr.idx if V else 1.0


func v3prod(i: int) -> float:
	var V = st.get("v3")
	if not V or not V.get("stu0"):
		return 1.0
	var d: float = V.stuZ[i] / maxf(.02, st.z[i].jobs) - V.stu0[i] / maxf(.02, V.jobs0[i])
	return clamp_(1 + .25 * d, .97, 1.04) * ((1 - .003 * mini(10, V.outages)) if V.outages > 0 else 1.0)


func v3goRel(id: String) -> float:
	var V = st.get("v3")
	if not V:
		return 1.0
	var shared = {"go_mil": "p_mil", "go_rh": null, "go_kit": "p_kit", "go_nia": null}
	if not shared.has(id):
		return 1.0
	var fixed: bool = shared[id] != null and st.proj.has(shared[id]) and st.proj[shared[id]].status == "open"
	return 1.0 if fixed else clamp_(1 - .12 * maxf(0, V.fr.idx - 1), .8, 1)


func v3attr(i: int) -> float:
	var V = st.get("v3")
	if not V:
		return 1.0
	var kids: float = st.z[i].pop * kidShare()
	var cr: float = kids / V.seats[i]
	var a: float = clamp_(1 - (cr - 1.05) * 1.5, .8, 1) if cr > 1.05 else 1.0
	var bb: float = V.bb[i]
	if i > 8:
		a *= 1 + .15 * maxf(0, (bb - V.bb0[i]) / 15.0) * (1.05 - st.tripRate)
	a *= .7 if v3wsF(i) < .3 else 1.0
	return a


# wrappers on core functions
func intCap(i: int) -> float:
	var V = st.get("v3")
	var f = 1.0
	if V:
		var ci: int = CITY_OF[i]
		f = 1 + .04 * V.pmin[ci]
		if V.goPark == "tod" and i > 3:
			f += .02
		var g = reg_of(i)
		if g >= 0 and V.reg[g].form == "single":
			f += .01
	return super(i) * f


func deaths(m: Dictionary) -> float:
	var V = st.get("v3")
	var f = 1.0
	if V:
		var a = 0.0
		for i in N:
			a += V.ems[i] * st.z[i].pop
		a /= totals().pop
		var a0 = 0.0
		var p0 = 0.0
		for i in N:
			a0 += V.ems0[i] * ZD[i].pop
			p0 += ZD[i].pop
		a0 /= p0
		f = 1 + .03 * (a - a0)
	return super(m) * f


# ---------------------------------------------------------------- yearly update
func plantGW(V: Dictionary, p: Dictionary, Y: int) -> float:
	if p.id == "gas":
		var ext = 8 if st.prov.party == "PC" else 0
		return 9.0 if Y <= 2045 + ext else 9 * clamp_((2065 + ext - Y) / 20.0, 0, 1)
	if p.id == "stor":
		return minf(2.5, .8 * (Y - 2025))
	if p.st == "retired" or Y > p.off:
		return 0.0
	if (p.st == "building" or p.st == "plan") and Y < p.on:
		return 0.0
	if p.id == "pick" and p.get("refurb") and Y >= p.refurb[0] and Y < p.refurb[1]:
		return 0.0
	if p.id == "bruce" and Y <= 2033:
		return 5.6
	if p.id == "beck":
		return p.gw * (1 - .0015 * maxf(0, Y - 2040))
	return p.gw


func capAt(V: Dictionary, Y: int) -> float:
	var c = 0.0
	for p in V.plants:
		c += plantGW(V, p, Y)
	for n in V.newGen:
		c += n.gw if (Y >= n.on and Y <= n.off) else 0.0
	return c


func v3Year(m: Dictionary) -> void:
	if not st.get("v3"):
		v3Init()
	var V: Dictionary = st.v3
	var y: int = st.year
	var r = Rg([st.seed, "v3", y])
	var t = totals()
	# ---- education ----
	var fedI: float = {"LIB": .6, "CPC": .5, "NDP": .8}.get(st.fed.party, .6)
	V.intl += (fedI - V.intl) * .15
	for k in V.campus.size():
		var C: Array = CAMPUS[k]
		var z: Dictionary = st.z[zix(C[3])]
		var base: float = C[4] * pow(z.pop / V.pop0[zix(C[3])], .45) * pow(kidShare() / .155, .6)
		var intlShare = .45 if C[5] == "c" else .2
		V.campus[k].k = base * (1 - intlShare * (1 - V.intl / .6) * .8)
	v3EdA()
	var gap = 0.0
	for i in N:
		gap += maxf(0, st.z[i].pop * kidShare() - V.seats[i])
	var provSch: float = {"PC": 1.4, "LIB": 1.9, "NDP": 2.1}.get(st.prov.party, 1.5) * clamp_(gap / .03, 0, 1.3)
	var seatsAdd: float = provSch * (1 - st.get("aust", 0.0) * .5) / .055 / 1000.0
	V.schPipe.append({"y": y + 3, "n": seatsAdd})
	var ready: Array = V.schPipe.filter(func(p): return p.y <= y)
	V.schPipe = V.schPipe.filter(func(p): return p.y > y)
	var nAdd = 0.0
	for p in ready:
		nAdd += p.n
	var ex = []
	for i in N:
		ex.append(maxf(0, st.z[i].pop * kidShare() - V.seats[i] * .97))
	var exT = R.asum(ex)
	for i in N:
		if exT > 0:
			V.seats[i] += minf(ex[i] * 1.1, nAdd * ex[i] / exT)
		var c: float = st.z[i].pop * kidShare() / V.seats[i]
		if c < .85:
			V.seats[i] *= .99
	var wl = []
	for i in N:
		wl.append([st.z[i].pop * kidShare() / V.seats[i], i])
	var worst: Array = R.sort_by(wl, func(a, b): return b[0] - a[0])[0]
	if worst[0] > 1.12 and r.n() < .25:
		news("Schools in %s are %d%% over capacity. Portables fill the parking lots and some families look elsewhere." % [zname(worst[1]), R.jround((worst[0] - 1) * 100)])
	# ---- hospitals and emergency response ----
	for k in HOSP.size():
		var h: Array = HOSP[k]
		if h[5] and V.hospOpen[k] == y:
			V.beds[zix(h[3])] += h[4]
			news("%s opens with %d beds." % [h[0], int(h[4])])
	if y % 6 == 0:
		var gp = []
		for i in N:
			gp.append(st.z[i].pop / V.pop0[i] / (V.beds[i] / V.beds0[i]))
		var k: int = gp.find(R.amax(gp))
		if gp[k] > 1.25:
			var add = R.jround(300 + r.n() * 200)
			HOSP.append(["New " + zname(k) + " hospital", ZD[k].lo + .04, ZD[k].la + .02, ZD[k].id, add, y + 8])
			V.hospOpen.append(y + 8 + R.jround(r.n() * 3))
			news(Region.f("{province} approves a new %d-bed hospital in %s. Expected around %d.") % [add, zname(k), y + 8])
	for i in N:
		var z: Dictionary = st.z[i]
		var bedsI: float = (V.beds[i] / V.beds0[i]) / (z.pop / V.pop0[i])
		var off = pow(clamp_(bedsI, .5, 1.5), -.5)
		var g = reg_of(i)
		var ef: float = V.reg[g].emsF if g >= 0 else (.97 if st.city[CITY_OF[i]].levy > 8 else 1.0)
		V.ems[i] = V.ems0[i] * pow(st.tti[i] / ZD[i].tti, .6) * off * ef * (1 + st.get("aust", 0.0) * .3) * (.95 if V.pl.emLanes else 1.0)
	# ---- power grid (Ontario-wide) ----
	var ev = evShare(y)
	var cars: float = (st.hh.avg.cars if st.get("hh") else 1.5) * t.pop / 2.6
	var evGW = ev * cars * 2 * .35 / 1000.0 * 1000 / 1000.0
	var nOpen = 0
	for p in PJ:
		if p.side == "t" and p.get("line") and st.proj[p.id].status == "open" and not st.proj[p.id].get("official"):
			nOpen += 1
	var elecT = .25 + nOpen * .01  # (st.proj.goex never exists in the browser build)
	var heat = minf(3.5, .08 * (y - 2026) * (1 + st.fed.get("carbon", 0.0) / 100.0))
	var indus = minf(3, .1 * (y - 2026)) + (.2 if V.jobs.dofasco == "eaf" and y >= 2029 else 0.0)
	var dem: float = 24.5 * pow(t.pop / st.base.pop, .6) * pow(t.jobs / st.base.jobs, .3) + evGW + elecT + heat + indus
	var cap = 0.0
	for p in V.plants:
		var nm = ""
		for q in PLANT:
			if q[0] == p.id:
				nm = q[1]
				break
		if p.st == "building" and y >= p.on:
			p.st = "on"
			news("%s comes online (%s GW)." % [nm, R.fixed_str(p.gw, 1)])
		if p.id == "pick" and p.get("refurb"):
			if y == p.refurb[0]:
				news("Pickering units 5-8 shut down for refurbishment.")
			if y == p.refurb[1]:
				news("Refurbished Pickering units return to service.")
		if p.st == "on" and y == p.off + 1:
			p.st = "retired"
			news("%s retires." % nm)
		p.cur = plantGW(V, p, y)
		cap += p.cur
	for n in V.newGen:
		if n.st == "building" and y >= n.on:
			n.st = "on"
			news("%s comes online (%s GW)." % [n.name, R.fixed_str(n.gw, 1)])
		if n.st == "on" and y > n.off:
			n.st = "retired"
			news("%s retires." % n.name)
		if n.st == "on":
			cap += n.gw
	var dg: float = clamp_(dem / V.dem - 1, -.01, .03) if V.get("dem") else .02
	V.dem = dem
	V.cap = cap
	V.margin = cap / dem - 1
	var pc: bool = st.prov.party == "PC"
	var need10 = dem * pow(1 + dg, 10) * 1.15 - capAt(V, y + 10)
	var need4 = dem * pow(1 + dg, 4) * 1.08 - capAt(V, y + 4)
	if need4 > 0:
		var g = minf(3, ceil(need4))
		_build(V, r, y, ["New gas plants", g, 4, 1.3 * g, 35] if pc else ["Battery storage and solar procurement", g, 3, 2.2 * g, 25])
	elif need10 > 0:
		var bigb = false
		if need10 > 3.5:
			bigb = true
			for n in V.newGen:
				if n.gw > 4 and n.st == "building":
					bigb = false
		var o: Array
		if bigb:
			if pc or r.n() < .5:
				var wes = false
				for n in V.newGen:
					if "Wesleyville" in n.name:
						wes = true
				o = ["Bruce C large nuclear" if wes else "Wesleyville large nuclear (Port Hope)", 4.8, 13, 55, 60]
			else:
				o = ["Bruce C large nuclear", 4.8, 14, 58, 60]
		else:
			o = ["SMR fleet expansion (4 × 300 MW)", 1.2, 8, 9, 60] if pc else ["Wind, solar and storage procurement", 2, 4, 6, 25]
		_build(V, r, y, o)
	V.bill = 1 + V.capex / (dem * 40) + maxf(0, -V.margin) * .8
	V.capex *= .97
	var gas = 0.0
	for n in V.newGen:
		if n.gas and n.st == "on":
			gas += n.gw
	V.gasGW = _plant(V, "gas").cur + gas
	V.outages = 0
	if V.margin < .06:
		V.outages = R.poisson((.06 - V.margin) * 60 * (maxf(.5, climate(y).heat / 20.0) if st.get("life") else 1.0), r)
		if V.outages > 0:
			V.outTot += V.outages
			st.shareShock -= .08 * mini(5, V.outages)
			st.buzz -= mini(6, V.outages)
			news("Rolling blackouts on %d hot day%s: subways and electric GO trains stall, factories lose shifts." % [V.outages, "s" if V.outages > 1 else ""])
	# ---- water and sewer ----
	for i in N:
		var z: Dictionary = st.z[i]
		var id: String = ZD[i].id
		var head: float = V.ws[i] / z.pop - 1
		var has = false
		for b in V.wsB:
			if b.zs.has(id):
				has = true
		if head < .06 and not has:
			var big = id == "kw" or id == "gu"
			var g = reg_of(i)
			var slow = 2 if (g >= 0 and V.reg[g].form == "dissolved") else 0
			var yrs = (10 if big else 6) - (1 if st.pol.dc >= 10 else 0) + slow
			var zs: Array = REG[g].zones if g >= 0 else [id]
			var nm: String
			if big:
				nm = "Lake Erie pipeline for Waterloo Region" if id == "kw" else "Lake Erie pipeline for Guelph"
			else:
				nm = "water and wastewater expansion for %s" % (REG[g].name if g >= 0 else zname(i))
			V.wsB.append({"zs": zs, "add": .4 if big else .15, "y": y + yrs, "name": nm, "cost": 3.0 if big else .8})
			news("%sWork starts on a %s%s. Ready around %d." % ["With groundwater maxed out, " if big else "", "$3B " if big else "", nm, y + yrs])
		if head < .01 and r.n() < .3:
			news("%s pauses new housing approvals: water and sewer plants are at capacity." % zname(i))
	for b in V.wsB.filter(func(b): return b.y == y):
		for id in b.zs:
			var i = zix(id)
			V.ws[i] += st.z[i].pop * b.add
		news("%s is finished. New homes can connect again." % (b.name[0].to_upper() + b.name.substr(1)))
	V.wsB = V.wsB.filter(func(b): return b.y > y)
	# ---- broadband and remote work ----
	var bbRate: float = (1.6 if st.fed.get("cib") else 1.0) * (1.0 if st.prov.party == "PC" else 1.2)
	for i in V.bb.size():
		V.bb[i] = minf(100, V.bb[i] + (100 - V.bb[i]) * .12 * bbRate)
	var covGain = 0.0
	for i in N:
		covGain += (V.bb[i] - V.bb0[i]) * st.z[i].pop
	covGain /= t.pop
	var offr = covGain * .004
	st.remote = clamp_(st.remote - (offr - V.remoteOff), .8, 1.05)
	V.remoteOff = offr
	# ---- parking ----
	for ci in V.pmin.size():
		var s: Dictionary = st.city[ci]
		V.pmin[ci] = clamp_(V.pmin[ci] + (.08 if s.lean > .55 else (-.01 if s.lean < .35 else .03)), .3, 1)
	# ---- freight and ports ----
	var ind: float = st.secT[1] / V.fr.ind0 if st.get("secT") else 1.0
	var railT: float = .30 + (.06 if V.pl.frInc else 0.0) + (.03 if pstatus("p_mil") == "open" else 0.0) + st.pol.toll * .05 + (.02 * tanh((y - 2026) / 20.0) if V.pl.frInc else 0.0)
	var investment: float = float(st.pol.get("freight", 0.0))
	if investment > 0:
		V.fr.investYears = int(V.fr.get("investYears", 0)) + 1
	else:
		V.fr.investYears = 0
	railT = FreightModel.rail_target(railT, investment, int(V.fr.investYears))
	V.fr.rail += (railT - V.fr.rail) * .1
	V.fr.port = 12 * pow(ind, .8) * (1 + .3 * (st.glob.us - 1)) * (1 + (.15 if V.pl.frInc else 0.0))
	V.fr.idx = pow(ind, .5) * (1 - (V.fr.rail - .30) * 1.4) * (1 - (V.fr.port / 12.0 - 1) * .05)
	V.fr.port = FreightModel.port_capacity(V.fr.port, ind, investment)
	var corridor_state: Dictionary = FreightModel.corridor_initial()
	if V.fr.get("corridor") is Dictionary:
		corridor_state = V.fr.corridor
	var preliminary_reliability: float = FreightModel.reliability(V.fr.rail, V.fr.port, ind, 0.0)
	corridor_state = FreightModel.corridor_step(corridor_state, ind, investment, preliminary_reliability)
	V.fr.corridor = corridor_state
	V.fr.reliability = FreightModel.reliability(V.fr.rail, V.fr.port, ind, float(corridor_state.loaded))
	V.fr.idx = FreightModel.industrial_index(V.fr.idx, float(V.fr.reliability), investment)
	V.fr.idx *= (1.0 + float(corridor_state.industrial_growth) * .10)
	# ---- big job sites ----
	var g: Dictionary = st.glob
	if V.jobs.stellantis == "idle" and y >= 2027 and r.n() < .12:
		if g.tariff < .12 and g.us > .98:
			V.jobs.stellantis = "open"
			st.z[zix("br")].jobs += .003
			news("Stellantis brings a new model to its Brampton plant. 3,000 jobs return.")
		elif y > 2031:
			V.jobs.stellantis = "closed"
			news("Stellantis sells its idle Brampton plant. It becomes warehouses.")
	if V.jobs.honda == "paused" and y >= 2028 and r.n() < .1:
		if g.tariff < .12 and st.fed.get("evm", 0.0) > 0:
			V.jobs.honda = "ev"
			st.z[zix("ba")].jobs += .002
			news("Honda restarts its Alliston EV and battery plant plan: about 1,000 new jobs near Barrie.")
		elif y > 2034:
			V.jobs.honda = "no"
	if V.jobs.dofasco == "eaf" and y == 2029:
		news("Dofasco switches to electric arc furnaces: much cleaner steel, but a big new load on the grid.")
	# ---- Island ferries and Billy Bishop ----
	for o in V.ferry.order.filter(func(o): return o.y == y):
		V.ferry.cap += o.add
		news("A new electric Toronto Island ferry enters service.")
	for o in V.ferry.retire.filter(func(o): return o.y == y):
		V.ferry.cap -= o.sub
		news("The 1910-built Trillium paddle-wheeler retires from regular service.")
	var wfe = 1.12 if pstatus("c_wfe") == "open" else 1.0
	var fd: float = 30 * pow(t.pop / st.base.pop, .7) * wfe * (1 + climate(y).heat / 200.0)
	V.ferry.dem = fd
	V.ferry.lineDays = maxi(0, R.jround((fd - V.ferry.cap) / fd * 60))
	if V.ferry.lineDays > 8:
		if r.n() < .5:
			news("Two-hour lineups for the Island ferries on %d summer days." % V.ferry.lineDays)
		var future = false
		for o in V.ferry.order:
			if o.y > y:
				future = true
		if not future and st.city[0].lean > .4 and r.n() < .5:
			V.ferry.order.append({"y": y + 4, "add": 4})
			news("Toronto orders another electric ferry.")
	V.bbPax = 0.0 if V.bb2033 == "close" else minf(7.0 if V.bb2033 == "jets" else 4.0, 2.9 * pow(t.pop / st.base.pop, 1.1))
	if y == 2033 and not V.bb2033:
		var w = {"renew": .55, "jets": .2 + (.15 if st.fed.party == "CPC" else 0.0) + (.1 if st.prov.party == "PC" else 0.0), "close": .15 + st.city[0].lean * .15}
		if V.bbLobby:
			w[V.bbLobby] += .35
		var tot: float = w.renew + w.jets + w.close
		var x = r.n() * tot
		V.bb2033 = "renew" if x < w.renew else ("jets" if x < w.renew + w.jets else "close")
		news({"renew": "The Billy Bishop agreement is renewed as is: turboprops only, no runway extension.", "jets": "Ottawa, Toronto and PortsToronto agree to allow jets at Billy Bishop with a longer runway. Waterfront residents are furious.", "close": "Billy Bishop airport will close in 2035. The island lands become a waterfront park; flights move to Pearson."}[V.bb2033])
		if V.bb2033 == "jets":
			st.buzz -= 2
		if V.bb2033 == "close":
			st.buzz += 1
	# ---- regions ----
	regionYear(m, r)
	# ---- player items ----
	var cost: float = (.06 if V.pl.upass else 0.0) + (.25 if V.pl.frInc else 0.0) + (.3 if V.goPark == "garage" else 0.0)
	if cost:
		st.debt += cost
	V.plCost = cost


func _build(V: Dictionary, r: JS.Rng, y: int, o: Array) -> void:
	var d = R.jround(o[2] * (.15 + r.n() * .5) * (1.0 if o[1] > 4 else .4))
	V.newGen.append({"name": o[0], "gw": float(o[1]), "on": y + int(o[2]) + d, "off": y + int(o[2]) + d + int(o[4]), "st": "building", "cost": float(o[3]), "gas": "gas" in String(o[0]).to_lower()})
	V.capex += o[3]
	var later: String = (", though %d looks more likely" % (y + int(o[2]) + d)) if d else ""
	news(Region.f("{province} starts %s (%s GW, about $%sB), due around %d%s.") % [o[0], R.jstr(float(o[1])), R.jstr(float(o[3])), y + int(o[2]), later])


func v3EdA() -> void:
	var V: Dictionary = st.v3
	V.stuZ = R.filled(N, 0.0)
	for k in V.campus.size():
		V.stuZ[zix(CAMPUS[k][3])] += V.campus[k].k / 1000.0
	V.edA = []
	for i in N:
		V.edA.append(1.2 * V.stuZ[i] / maxf(.05, st.z[i].pop))


func v3Record() -> void:
	var V = st.get("v3")
	if not V:
		return
	var h: Dictionary = st.hist[-1]
	var m: Dictionary = st.last.m
	h.zp = []
	h.zs = []
	h.zt = []
	for i in N:
		h.zp.append(R.fixed(st.z[i].pop, 3))
		h.zs.append(R.fixed(m.share[i], 3))
		h.zt.append(R.fixed(st.tti[i], 3))
	h.margin = V.margin
	h.outages = V.outages
	h.bill = V.bill
	var e = 0.0
	for i in N:
		e += V.ems[i] * st.z[i].pop
	h.ems = e / totals().pop
	var kids = 0.0
	for z in st.z:
		kids += z.pop * kidShare()
	h.school = kids / R.asum(V.seats)
	var stu = 0.0
	for c in V.campus:
		stu += c.k
	h.students = stu
	h.trucks = V.fr.idx
	h.cargoDelivered = V.fr.corridor.delivered
	h.cargoDemand = V.fr.corridor.demand
	h.cargoSource = V.fr.corridor.source_inventory
	h.cargoDestination = V.fr.corridor.destination_inventory
	h.cargoCapacity = V.fr.corridor.capacity
	h.cargoCongestion = V.fr.corridor.congestion
	h.cargoRevenue = V.fr.corridor.revenue
	h.cargoOpex = V.fr.corridor.opex
	h.cargoProfit = V.fr.corridor.profit
	h.cargoIndustrialGrowth = V.fr.corridor.industrial_growth
	h.cargoTrains = V.fr.corridor.trains
	h.ferry = V.ferry.lineDays
	var wsLow = 0
	for i in N:
		if V.ws[i] / st.z[i].pop - 1 < .03:
			wsLow += 1
	h.wsLow = wsLow
	if V.bb2033 == "close" and st.year >= 2035:
		h.pearson *= 1.06
	if V.bb2033 == "jets":
		h.pearson *= .97


# ---------------------------------------------------------------- regions
func regLean(k: int) -> float:
	var g: Dictionary = REG[k]
	var cs = []
	for id in g.zones:
		var ci: int = CITY_OF[zix(id)]
		if not cs.has(ci):
			cs.append(ci)
	var local = 0.0
	for ci in cs:
		local += st.city[ci].lean
	local /= cs.size()
	var V: Dictionary = st.v3
	if V.reg[k].chairApp and V.reg[k].form != "dissolved":
		var pl: float = {"PC": .25, "LIB": .6, "NDP": .75}.get(st.prov.party, .4)
		return local * .6 + pl * .4
	return local


func regionBudgets(init: bool) -> void:
	var V: Dictionary = st.v3
	for k in REG.size():
		var g: Dictionary = REG[k]
		var R0: Dictionary = V.reg[k]
		var pop = 0.0
		var pop0 = 0.0
		for id in g.zones:
			pop += st.z[zix(id)].pop
			pop0 += ZD[zix(id)].pop
		var eI: float = st.get("eIdx", 1.0)
		if eI == 0: eI = 1.0
		var formF = 1.03 if R0.form == "single" else (.96 if R0.form == "dissolved" else 1.0)
		R0.flex = g.budget * .15 * pow(pop / pop0, .9) * eI * formF * (1 - (.06 if (st.get("fx") and st.fx.rec > 0) else 0.0))
		var L = regLean(k)
		var heads = []
		for id in g.zones:
			var i = zix(id)
			heads.append(V.ws[i] / st.z[i].pop - 1)
		var head = R.amin(heads)
		var tr: float = (.15 + .35 * L) if g.transit else (.05 + .1 * L)
		var rd = .38 - .22 * L
		var wa = .22 + (.25 if head < .06 else 0.0)
		var em = .18
		var s = tr + rd + wa + em
		R0.split = {"transit": tr / s, "roads": rd / s, "water": wa / s, "ems": em / s}
		R0.lean = L
		if init:
			R0.trS0 = R0.flex * R0.split.transit
			R0.roads0 = R0.flex * R0.split.roads
			R0.ems0 = R0.flex * R0.split.ems


func regionYear(_m: Dictionary, r: JS.Rng) -> void:
	var V: Dictionary = st.v3
	var y: int = st.year
	regionBudgets(false)
	for k in REG.size():
		var g: Dictionary = REG[k]
		var R0: Dictionary = V.reg[k]
		var S: Dictionary = R0.split
		var tr: float = R0.flex * S.transit
		var rd: float = R0.flex * S.roads
		var em: float = R0.flex * S.ems
		var target: float = 1 + .3 * (tr / maxf(.01, R0.trS0) - 1) + (.05 if R0.form == "single" and g.transit else 0.0) - (.05 if R0.form == "dissolved" and g.transit else 0.0)
		R0.busM = clamp_(R0.busM + (target - R0.busM) * .3, .85, 1.3)
		var extra: float = maxf(0, rd - R0.roads0 * 1.02)
		if extra > 0:
			for id in g.zones:
				st.z[zix(id)].artAdd += extra / g.zones.size() * .012
		R0.emsF = clamp_(1 - .12 * (em / maxf(.01, R0.ems0) - 1), .85, 1.15)
		R0.last = "%d%% transit, %d%% roads, %d%% water & sewer, %d%% paramedics" % [R.jround(S.transit * 100), R.jround(S.roads * 100), R.jround(S.water * 100), R.jround(S.ems * 100)]
	# the province may restructure regions
	var pc: bool = st.prov.party == "PC"
	if r.n() < (.05 if pc else .015) and y > 2027:
		var cands = []
		for k in REG.size():
			if V.reg[k].form == "two":
				cands.append(k)
		if cands.size():
			var k: int = cands[int(floor(r.n() * cands.size()))]
			var opt = "dissolved" if (REG[k].id == "peel" or r.n() < .3) else "single"
			restructure(k, opt, Region.n("province"))
	if V.get("prop") and V.prop.y == y:
		var p: Dictionary = V.prop
		V.prop = null
		var ok = r.n() < p.p
		if ok:
			if p.k == "toronto":
				toDeamalg()
			else:
				restructure(p.k, p.opt, "your proposal")
		else:
			news(Region.f("{state} turns down the proposal to %s.") % p.label)
			v3log("Proposal rejected: %s" % p.label)
	if y == 2030 and r.n() < .4:
		st.z[zix("ba")].green += 12
		news("Barrie annexes more land from neighbouring Innisfil for new neighbourhoods and jobs.")
		v3log("Barrie annexes land from Innisfil")


func restructure(k: int, opt: String, by: String) -> void:
	var V: Dictionary = st.v3
	var g: Dictionary = REG[k]
	var R0: Dictionary = V.reg[k]
	R0.form = opt
	var txt: String
	if opt == "single":
		txt = "%s becomes a single-tier city: the region and its local towns merge into one government" % g.name
	elif opt == "dissolved":
		txt = "%s is dissolved: its cities take over water, roads and paramedics themselves" % g.name
	else:
		txt = "%s is restored as a two-tier region" % g.name
	news("%s (%s)." % [txt, by])
	v3log(txt)
	st.toasts.append({"t": "Local government shake-up", "d": txt})
	st.buzz -= 0.0 if opt == "two" else 1.5
	st.debt += .15
	if opt == "single":
		var cs = []
		for id in g.zones:
			var ci: int = CITY_OF[zix(id)]
			if not cs.has(ci):
				cs.append(ci)
		var L = 0.0
		for ci in cs:
			L += st.city[ci].lean
		L /= cs.size()
		for ci in cs:
			st.city[ci].lean = st.city[ci].lean * .5 + L * .5


func toDeamalg() -> void:
	var V: Dictionary = st.v3
	V.toronto4 = true
	news("Toronto votes to de-amalgamate into the old cities (Toronto, North York, Scarborough, Etobicoke, York, East York). Councils get closer to residents, but citywide transit decisions get harder.")
	v3log("Toronto de-amalgamates")
	st.city[0].lean = maxf(.3, st.city[0].lean - .08)
	st.debt += .4


## Returns "" on success or a reason the proposal was refused.
func proposeChange(k, opt: String) -> String:
	var V: Dictionary = st.v3
	var y: int = st.year
	if y - V.lastProp < 4:
		return Region.f("{state} only takes one restructuring proposal from you every 4 years.")
	V.lastProp = y
	var pc: bool = st.prov.party == "PC"
	var p: float
	var label: String
	if k is String and k == "toronto":
		p = .12
		label = "de-amalgamate Toronto"
	else:
		var g: Dictionary = REG[k]
		if opt == "single":
			label = "merge %s into one city" % g.name
		elif opt == "dissolved":
			label = "dissolve %s" % g.name
		else:
			label = "restore %s as a two-tier region" % g.name
		p = .3 + (.2 if pc and opt != "two" else 0.0) + (.1 if opt == "single" and regLean(k) > .5 else 0.0)
	V.prop = {"k": k, "opt": opt, "y": y + 1, "p": p, "label": label}
	news(Region.f("The authority asks {state} to %s. A decision is due next year.") % label)
	return ""
