extends RefCounted
## Right of Way: simulation core.
## A faithful port of the browser game's yearly model (v5). Function names match
## the JavaScript so the two can be compared side by side. Later layers
## (sim_v3.gd, sim_v4.gd) extend this class the same way the browser modules
## wrapped these functions.

const R := preload("res://sim/js.gd")
const FreightModel := preload("res://sim/freight_model.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")

# ---------------------------------------------------------------- static data
var T: Dictionary            # raw tables from data/regions/<region>/tables.json
var ZD: Array
var ZI: Dictionary = {}
var N: int
var CITIES: Array
var CITY_OF: Array = []
var DIST: Array
var MID: Array
var KW: Dictionary
var PROV_PARTIES: Dictionary
var FED_PARTIES: Dictionary
var FED_POL: Dictionary
var EXPO: Dictionary
var HUB: Dictionary
var SEC: Dictionary
var FN: Array
var LN: Array
var MOMENTS: Array
var PRESETS: Dictionary
var WHATIF: Dictionary
var GOEX: Array
const GDP0 := 650.0

# per-game copies (the browser mutates these while playing)
var PJ: Array = []
var LINES: Array = []
var HW: Array = []
var PI: Dictionary = {}
var LINE_BY_PROJ: Dictionary = {}
var HW_BY_PROJ: Dictionary = {}

# ---------------------------------------------------------------- state
var st: Dictionary = {}
var batch_busy = false


func _init() -> void:
	var f = FileAccess.open(Region.file("tables.json"), FileAccess.READ)
	T = JSON.parse_string(f.get_as_text())
	ZD = T.ZD
	N = ZD.size()
	for i in N:
		ZI[ZD[i].id] = i
	CITIES = T.CITIES
	CITY_OF = R.filled(N, 0)
	for ci in CITIES.size():
		for id in CITIES[ci].zones:
			CITY_OF[ZI[id]] = ci
	DIST = T.DIST
	MID = []
	for row in T.MID:
		var r2 = []
		for v in row:
			r2.append(int(v))
		MID.append(r2)
	KW = T.KW
	PROV_PARTIES = T.PROV_PARTIES
	FED_PARTIES = T.FED_PARTIES
	FED_POL = T.FED_POL
	EXPO = T.EXPO
	HUB = T.HUB
	SEC = T.SEC
	FN = T.FN
	LN = T.LN
	MOMENTS = T.MOMENTS
	PRESETS = T.PRESETS
	WHATIF = T.WHATIF
	GOEX = T.GOEX
	_reset_tables()


## Fresh copies of the project, line and highway tables (pruneGen(true) in JS).
func _reset_tables() -> void:
	PJ = T.PJ.duplicate(true)
	LINES = T.LINES.duplicate(true)
	HW = T.HW.duplicate(true)
	for l in LINES:
		var zs = []
		for v in l.zs:
			zs.append(int(v))
		l.zs = zs
	for h in HW:
		for s in h.seg:
			s[0] = int(s[0])
	_index_tables()


func _index_tables() -> void:
	PI = {}
	for p in PJ:
		PI[p.id] = p
	LINE_BY_PROJ = {}
	for l in LINES:
		if l.get("proj"):
			LINE_BY_PROJ[l.proj] = l
	HW_BY_PROJ = {}
	for h in HW:
		if h.get("proj"):
			HW_BY_PROJ[h.proj] = h


# ---------------------------------------------------------------- utilities
func clamp_(v: float, a: float, b: float) -> float:
	return maxf(a, minf(b, v))


func Rg(parts: Array):
	return R.R(parts)


func B(v: float) -> String:
	return ("−" if v < 0 else "") + "$" + R.fixed_str(absf(v), 1 if absf(v) >= 10 else 2) + "B"


func km(a: Array, b: Array) -> float:
	return Vector2((a[0] - b[0]) * 80.4, (a[1] - b[1]) * 111.1).length()


func hypot(x: float, y: float) -> float:
	return sqrt(x * x + y * y)


func nearest(p: Array) -> int:
	var b = 0
	var bd = 1e9
	for i in N:
		var z = ZD[i]
		var d = hypot((p[0] - z.lo) * .723, p[1] - z.la)
		if d < bd:
			bd = d
			b = i
	return b


func by_city(by: String) -> Dictionary:
	for c in CITIES:
		if "city:" + c.id == by:
			return c
	return {}


func city_zones(c: Dictionary) -> Array:
	var zs = []
	for id in c.zones:
		zs.append(ZI[id])
	return zs


func all_zones() -> Array:
	return range(N)


func pstatus(id: String) -> String:
	var s = st.proj.get(id)
	return s.status if s else ""


# ---------------------------------------------------------------- hooks the later layers override
func v3asc(_i: int) -> float: return 0.0
func v4asc(_i: int) -> float: return 0.0
func v3busM(_i: int) -> float: return 1.0
func v4load(_i: int) -> float: return 1.0
func v3truck() -> float: return 1.0
func v3prod(_i: int) -> float: return 1.0
func v3goRel(_id: String) -> float: return 1.0
func v3wsF(_i: int) -> float: return 1.0
func v3attr(_i: int) -> float: return 1.0
func v3Init() -> void: pass
func v4Init() -> void: pass
func v3Year(_m: Dictionary) -> void: pass
func v4Year(_m: Dictionary) -> void: pass
func v5Year() -> void: pass
func v3Record() -> void: pass
func v4Record() -> void: pass


# ---------------------------------------------------------------- state
func defaultPol() -> Dictionary:
	return {"split": 50.0, "fare": 3.3, "fuel": 0.0, "toll": 0.0, "cordon": 0.0, "park": 0.0, "hst": 0.0, "reg": 0.0, "dc": 0.0, "lvc": 0.0, "borrow": 0.0, "bike": 5.0, "ev": 0.0, "go": 100.0, "integ": 0.0, "freight": 0.0}


func evShare(y: float) -> float:
	var sh = 0.0
	if not st.is_empty():
		sh = st.pol.fuel * .05 + st.get("evShift", 0.0) + ((st.fed.get("evm", .5) - .3) * 3 if st.get("fed") else 0.0) + ((st.glob.oil - 1) * 4 if st.get("glob") else 0.0)
	return .95 / (1 + exp(-(y - 2045 + sh) / 7.0))


func newGame(seed: int, horizon: int, opt: Dictionary = {}) -> void:
	_reset_tables()
	var r = Rg([seed, "init"])
	st = {}
	var z = []
	for zd in ZD:
		z.append({"pop": zd.pop, "jobs": zd.jobs, "intPop": zd.pop, "greenPop": 0.0, "green": zd.green, "cap": zd.cap, "artSpent": 0.0, "artAdd": 0.0, "brtSpent": 0.0, "brt": 0.0, "upz": 0.0, "bike": zd.bike, "busX": 0.0, "lastDP": 0.0})
	var tti = []
	for zd in ZD:
		tti.append(zd.tti)
	var city = []
	for c in CITIES:
		city.append({"lean": c.lean, "tax": c.tax, "nimby": c.nimby, "levy": R.jround(c.tax * 4), "bus": 100, "upzone": c.nimby < .45, "roadShare": R.fixed(1 - c.lean, 2), "leader": c.leader, "statement": "", "src": "personality", "deficit": 0.0, "due": false, "appr": 0.0})
	st = {"v": 3, "scn": opt.get("scn", "free"), "whatIf": opt.get("wi", "today"), "ach": {}, "agents": [], "stories": [],
		"glob": {"us": 1.0, "oil": 1.0, "rate": .0225, "cad": .72, "mat": 1.0, "tariff": .12}, "gev": [], "seed": seed, "horizon": horizon, "year": 2026, "over": false,
		"pol": defaultPol(), "sandbox": false, "live": false, "z": z, "evShift": 0.0, "gen": [], "tripRate": 1.0, "remote": 1.0,
		"clock": {"day": 0, "hour": 7.0}, "autoPause": true, "tti": tti, "asc": R.filled(N, 0.0), "k": R.filled(N, 1.0),
		"proj": {}, "debt": 0.0, "approval": 52.0, "hist": [], "news": [], "crowd": 1.0, "crowdF": 1.0, "shareShock": 0.0, "carTimeMul": 1.0, "capMul": 1.0,
		"fx": {"rec": 0, "oil": 0, "imm": 0, "immSign": 0, "grantT": 0.0, "grantR": 0.0, "storm": 0.0},
		"farmland": 0.0, "unmet": 0.0, "lastDP": .13, "buzz": 0.0, "reform": 0.0, "flags": {"goex": [], "sc": 1.0, "u407": .55, "hsr": []},
		"city": city,
		"prov": {"party": "PC", "leader": "Premier Doug Ford", "split": .45, "cap": 1.1, "bans": PROV_PARTIES.PC.bans.duplicate(), "statement": "", "src": "personality", "next": 2029 + (0 if r.n() < .4 else 1), "due": false},
		"fed": {"party": "LIB", "leader": "Prime Minister Mark Carney", "transit": 1.0, "road": .35, "alto": 1, "statement": "", "src": "personality", "next": 2029, "due": false},
		"mx": {"priorities": PROV_PARTIES.PC.mx.duplicate(), "reformInvest": 1, "statement": "", "src": "personality", "due": false},
		"pots": {}, "life": null, "events": [], "aust": 0.0, "alert": null, "justOpened": [], "toasts": []}
	for p in PJ:
		var s = {"status": p.get("status", "proposed"), "spent": 0.0, "by": null}
		if p.get("status") == "building":
			var rr = Rg([seed, "delay", p.id])
			var lateMean: float = (1.3 if p.side == "r" else 2.2) * p.risk
			var d = R.jround(minf(lateMean * 2.6, -log(1 - rr.n() * .98) * lateMean))
			if p.id == "c_gard":
				d = 0
			s.official = int(p.open)
			s.open = int(p.open)
			s.actual = int(p.open) + d
			s.by = p.by
		st.proj[p.id] = s
	# macro event schedule (depends only on seed, not on choices)
	var er = Rg([seed, "events"])
	for y in range(2027, 2127):
		if er.n() < .07: st.events.append({"y": y, "t": "rec"})
		if er.n() < .04: st.events.append({"y": y, "t": "fedT"})
		if er.n() < .04: st.events.append({"y": y, "t": "provR"})
		if er.n() < .08: st.events.append({"y": y, "t": "tbm", "r": er.n()})
		if er.n() < .05: st.events.append({"y": y, "t": "infl"})
		if er.n() < .012: st.events.append({"y": y, "t": "pand"})
		if er.n() < .05: st.events.append({"y": y, "t": "oil"})
		if er.n() < .05: st.events.append({"y": y, "t": "immUp" if er.n() < .5 else "immDn"})
		if er.n() < .05: st.events.append({"y": y, "t": "reformWin", "r": er.n()})
		if er.n() < .04: st.events.append({"y": y, "t": "remoteUp" if er.n() < .5 else "remoteDn"})
		if er.n() < .06: st.events.append({"y": y, "t": "strike", "r": er.n()})
		if er.n() < .05: st.events.append({"y": y, "t": "labour"})
		if er.n() < .04 + (y - 2026) * .0006: st.events.append({"y": y, "t": "fail", "r": er.n()})
		if er.n() < .06: st.events.append({"y": y, "t": "land", "r": er.n()})
		if er.n() < .04: st.events.append({"y": y, "t": "greenbelt"})
	var gr2 = Rg([seed, "gev"])
	for y in range(2027, 2127):
		var x = gr2.n()
		if x < .04: st.gev.append({"y": y, "t": "tariffUp"})
		elif x < .075: st.gev.append({"y": y, "t": "tariffDn"})
		elif x < .12: st.gev.append({"y": y, "t": "rateUp"})
		elif x < .17: st.gev.append({"y": y, "t": "rateDn"})
		elif x < .2: st.gev.append({"y": y, "t": "boom"})
		elif x < .23: st.gev.append({"y": y, "t": "supply"})
	st.events.append({"y": 2040 + int(floor(er.n() * 16)), "t": "av"})
	if er.n() < .35:
		st.events.append({"y": 2070 + int(floor(er.n() * 35)), "t": "demo"})
	fedApply("LIB")
	initSocial()
	calibrate()
	applyWhatIf(st.whatIf)
	var net = network()
	var m = settle(net)
	rebaseSocial(m)
	st.life = lifeYear(m, net, 2026)
	economy(m)
	var fin = finance(m, net, st.life, true)
	st.last = {"m": m, "fin": fin, "net": net}
	initAgents()
	v3Init()
	v4Init()
	record(m, fin, net)
	v3Record()
	v4Record()
	news("Welcome to 2026. Line 5 Eglinton and Line 6 Finch West have just opened. Ontario Line, the Scarborough and Yonge North subway extensions, Eglinton West, the Hazel McCallion LRT, Highway 413 and the Bradford Bypass are under construction.")
	news(Region.f("Your role: chair of a new {region_short} Transportation Authority. You control regional taxes, borrowing and where regional capital goes. Cities, {state}, {nation} and {agency} are run by AI players with their own goals."))


# ---------------------------------------------------------------- network
func isOpen(l: Dictionary) -> bool:
	if not l.get("proj"):
		return l.status == "open"
	return st.proj.has(l.proj) and st.proj[l.proj].status == "open"


func hwOpen(h: Dictionary) -> bool:
	if not h.get("proj"):
		return true
	return st.proj[h.proj].status == "open"


func network() -> Dictionary:
	var RT = R.filled(N, 0.0)
	var GO = R.filled(N, 0.0)
	var CAP = []
	for i in N:
		CAP.append(ZD[i].art * (1 + st.z[i].artAdd))
	for l in LINES:
		if not isOpen(l) or l.kind == "hsr":
			continue
		var w: float = KW[l.kind]
		if l.get("w"): w *= l.w
		if l.kind == "go" and st.flags.goex.has(l.id): w *= 1.8
		if l.kind == "go": w *= st.pol.go / 100.0 * v3goRel(l.id)
		if l.kind == "streetcar": w *= st.flags.sc
		for zi in l.zs:
			if l.kind == "go" or l.kind == "up":
				GO[zi] += w
			else:
				RT[zi] += w
	var laneKm = 0.0
	for h in HW:
		if not hwOpen(h):
			continue
		var lanes: float = h.lanes
		if h.id == "hgard" and st.proj.c_gard.status != "open":
			lanes -= 2
		var util: float = st.flags.u407 if h.get("toll") else 1.0
		for sg in h.seg:
			CAP[sg[0]] += lanes * sg[1] * 3 * util
			laneKm += lanes * sg[1]
	var art = 0.0
	for i in N:
		art += ZD[i].art * (1 + st.z[i].artAdd) * .3
	var cap2 = []
	for c in CAP:
		cap2.append(c * st.capMul)
	return {"RT": RT, "GO": GO, "CAP": cap2, "laneKm": laneKm + art, "hsr": st.flags.hsr}


# ---------------------------------------------------------------- travel model
func travel(net: Dictionary) -> Dictionary:
	var Z: Array = st.z
	var TT_: Array = st.tti
	var RT: Array = net.RT
	var GO: Array = net.GO
	var pol: Dictionary = st.pol
	var y: float = st.year
	var ev = evShare(y)
	var oil: float = st.glob.oil if st.get("glob") else 1.0
	var cm: float = st.carTimeMul
	var carb: float = st.fed.get("carbon", 0.0) * .00018 if st.get("fed") else 0.0
	var nf = []
	for i in N:
		nf.append(Z[i].get("newc", 0.0) / Z[i].pop - st.nf0[i] if st.get("nf0") else 0.0)
	var bans: Dictionary = {} if st.sandbox else st.prov.bans
	var toll: float = 0.0 if bans.get("toll") else pol.toll
	var fuel: float = 0.0 if bans.get("fuel") else pol.fuel
	var cordon: float = 0.0 if bans.get("cordon") else pol.cordon
	var out = {"share": [], "avgT": [], "acc": [], "carAcc": [], "lab": R.filled(N, 0.0), "L": R.filled(N, 0.0), "rides": 0.0, "fareFlow": 0.0, "vkt": 0.0, "interVKT": 0.0, "delay": 0.0, "carTrips": 0.0, "carTEY": 0.0, "trTEY": 0.0, "tripsTot": 0.0}
	var park = []
	for zd in ZD:
		park.append(zd.park + pol.park / 250.0 * .6)
	var hsrPairs = {}
	for id in net.hsr:
		hsrPairs[ZI[id]] = true
	out.trOnly = R.filled(N, 0.0); out.act = R.filled(N, 0.0); out.ct = []; out.tt = []; out.sp = []; out.ac = []
	out.vktZ = R.filled(N, 0.0); out.ridesZ = R.filled(N, 0.0); out.actTrips = 0.0; out.bikeKm = 0.0
	out.share = R.filled(N, 0.0); out.avgT = R.filled(N, 0.0); out.acc = R.filled(N, 0.0); out.carAcc = R.filled(N, 0.0)
	var A = []
	for i in N:
		var zd = ZD[i]
		A.append(clamp_(zd.act * pow(Z[i].bike / zd.bike, .5) * pow(Z[i].pop / zd.pop, .25) * (1 + .25 * tanh((y - 2026) / 25.0)) * (1 + .15 * (Z[i].get("culture", 0.0) - (st.cul0[i] if st.get("cul0") else 0.0))), 0, .6))
	for i in N:
		var zi: Dictionary = Z[i]
		var c: Dictionary = st.city[CITY_OF[i]]
		var busEff: float = c.bus / 100.0 * (1 + zi.brt + zi.busX) * (1 - st.get("aust", 0.0)) * v3busM(i)
		var W = 0.0
		var CA = 0.0
		var rows = []
		var ct = []; var tt := []; var sp := []; var ac := []
		for j in N:
			var same = i == j
			var d: float = ZD[i].intra if same else DIST[i][j]
			var tti: float = TT_[i] if same else (TT_[i] + TT_[j]) / 2.0
			var ff: float = 5 + d / (28.0 if same else 55.0) * 60
			var carT: float = (5 + (ff - 5) * tti) * cm
			var vT: float
			if same:
				vT = 10 + 17 * tanh(RT[i] / 30.0)
			else:
				vT = 12 + 12 * tanh(RT[i] / 30.0) + 12 * tanh(RT[j] / 30.0) + (26 * tanh(GO[i] / 3.0) * tanh(GO[j] / 3.0) if d > 12 else 0.0)
			var trT: float = 5 + 11 / busEff + d / vT * 60
			var trC: float = pol.fare * (1.0 if same else 1 + (minf(.5, d / 70.0) if pol.integ else minf(1.3, d / 30.0)))
			if not same and ((i == 0 and hsrPairs.has(j)) or (j == 0 and hsrPairs.has(i))):
				if trT > 58:
					trT = 58
					trC = maxf(trC, 28)
			if j == 0:
				trT *= st.crowdF
			var carC: float = d * .16 * oil + fuel / 100.0 * .08 * d * (1 - ev) + carb * d * (1 - ev) + (0.0 if same else d * .45 * toll) + park[j] + ((cordon * (.5 if i == 0 else 1.0)) if j == 0 else 0.0)
			var sh: float = 1 / (1 + exp(-(.06 * (carT - trT) + .11 * (carC - trC) + st.asc[i] + v3asc(i) + v4asc(i) + st.shareShock + 1.0 * nf[i])))
			ct.append(carT); tt.append(trT); sp.append(sh)
			var act: float = A[i] if same else (A[i] * .25 if d < 14 else 0.0)
			ac.append(act)
			var t: float = act * (5 + d / 11.0 * 60) + (1 - act) * (sh * trT + (1 - sh) * carT)
			var w: float = Z[j].jobs * exp(-t / 20.0) * (1.8 if same else 1.0)
			W += w
			CA += Z[j].jobs * exp(-carT / 20.0)
			out.lab[j] += zi.pop * exp(-t / 20.0)
			rows.append([j, d, sh, t, w, trC, carT, (5 + (ff - 5)) * cm, act, trT])
		out.ct.append(ct); out.tt.append(tt); out.sp.append(sp); out.ac.append(ac)
		var S = 0.0
		var TT = 0.0
		var AC = 0.0
		var TO = 0.0
		for row in rows:
			var j: int = row[0]
			var d: float = row[1]
			var sh0: float = row[2]
			var t: float = row[3]
			var w: float = row[4]
			var trC: float = row[5]
			var carT: float = row[6]
			var ffT: float = row[7]
			var act: float = row[8]
			var trT: float = row[9]
			var f = w / W
			var p: float = zi.pop * f * st.tripRate
			var sh = sh0 * (1 - act)
			var cs = (1 - sh0) * (1 - act)
			S += f * sh; TT += f * t; AC += f * act; TO += f * trT
			out.rides += p * sh; out.ridesZ[i] += p * sh; out.fareFlow += p * sh * trC; out.tripsTot += p; out.actTrips += p * act
			var cv = p * cs * d
			out.vkt += cv; out.vktZ[i] += cv; out.carTrips += p * cs; out.delay += p * cs * maxf(0, carT - ffT)
			if i == j:
				out.L[i] += cv
			else:
				out.L[i] += cv * .35; out.L[j] += cv * .35; out.L[MID[i][j]] += cv * .3; out.interVKT += cv
			if j == 0:
				out.carTEY += p * cs; out.trTEY += p * sh
		out.act[i] = AC; out.trOnly[i] = TO; out.share[i] = S; out.avgT[i] = TT; out.acc[i] = W; out.carAcc[i] = CA
	return out


func settle(net: Dictionary) -> Dictionary:
	var gj: float = totals().jobs / st.base.jobs if st.get("base") else 1.0
	for k in 4:
		var m = travel(net)
		for i in N:
			var fr: float = st.base.L[i] * .16 * gj * v3truck() * (.92 if st.fx.rec > 0 else 1.0) if st.get("base") else 0.0
			var v: float = (m.L[i] * v4load(i) + fr) / (st.k[i] * net.CAP[i])
			st.tti[i] = st.tti[i] * .5 + clamp_(1 + .15 * pow(v, 4), 1, 3.2) * .5
	return travel(net)


func lg(p: float) -> float:
	return log(p / (1 - p))


func calibrate() -> void:
	var net = network()
	for it in 40:
		var m = travel(net)
		for i in N:
			st.asc[i] += lg(ZD[i].share) - lg(clamp_(m.share[i], .001, .999))
	var m = travel(net)
	st.k = []
	for i in N:
		var z = ZD[i]
		st.k.append(m.L[i] * 1.16 / (net.CAP[i] * pow((z.tti - 1) / .15, .25)))
	var g = totals()
	var occ = []
	for i in N:
		occ.append(st.z[i].pop / (st.z[i].cap + ZD[i].green * .0045))
	st.base = {"pop": g.pop, "jobs": g.jobs, "rides": m.rides, "fareFlow": m.fareFlow, "vkt": m.vkt, "interVKT": m.interVKT, "delay": m.delay, "carTEY": m.carTEY, "trTEY": m.trTEY, "carTrips": m.carTrips, "laneKm": net.laneKm, "assetT": 60.0,
		"acc": m.acc.duplicate(), "carAcc": m.carAcc.duplicate(), "lab": m.lab.duplicate(), "RT": net.RT.duplicate(), "avgT": popAvg(m.avgT), "share": popAvg(m.share), "tti": popAvg(st.tti), "act": popAvg(m.act),
		"avgTz": m.avgT.duplicate(), "L": m.L.duplicate(), "trOnly": popAvg(m.trOnly), "occ": occ, "actTrips": m.actTrips, "vktZ": m.vktZ.duplicate(), "ridesZ": m.ridesZ.duplicate()}


func totals() -> Dictionary:
	var pop = 0.0
	var jobs = 0.0
	for z in st.z:
		pop += z.pop
		jobs += z.jobs
	return {"pop": pop, "jobs": jobs}


func popAvg(a: Array) -> float:
	var s = 0.0
	var p = 0.0
	for i in st.z.size():
		s += a[i] * st.z[i].pop
		p += st.z[i].pop
	return s / p


# ---------------------------------------------------------------- daily life
func climate(y: float) -> Dictionary:
	var t = (y - 2026) / 74.0
	return {"snow": maxf(2, 6.5 - 3.5 * t), "frz": maxf(1.5, 3 - 1 * t), "rain": 8 + 9 * t, "heat": minf(48, 12 + 28 * t), "flood": .06 + .14 * t}


func _place(days: Array, r: JS.Rng, n: int, from: int, to: int, kind: String, val: String) -> void:
	for k in n:
		var dd = int(floor(from + r.n() * (to - from))) % 365
		var day: Dictionary = days[(dd + 365) % 365]
		if kind == "wx":
			if day.wx == null:
				day.wx = val
		else:
			day.ev.append(val)


func lifeYear(m: Dictionary, net: Dictionary, y: int) -> Dictionary:
	var r = Rg([st.seed, "life", y])
	var cl = climate(y)
	var days = []
	for d in 365:
		days.append({"d": d, "w": (d + 3) % 7 < 5, "wx": null, "ev": []})
	var wx = {"snow": R.poisson(cl.snow, r), "frz": R.poisson(cl.frz, r), "rain": R.poisson(cl.rain, r), "heat": R.poisson(cl.heat, r)}
	_place(days, r, wx.snow, -60, 80, "wx", "snow")
	_place(days, r, wx.frz, -45, 75, "wx", "frz")
	_place(days, r, wx.rain, 95, 300, "wx", "rain")
	_place(days, r, wx.heat, 152, 243, "wx", "heat")
	var flood: bool = r.n() < cl.flood * (1 + st.get("farmland", 0.0) / 1500.0)
	if flood:
		days[180 + int(floor(r.n() * 40))].wx = "flood"
	var cnt = {}
	cnt.leafs = 41 + R.poisson(4, r)
	cnt.raptors = 41 + (R.poisson(6, r) if r.n() < .4 else 0)
	cnt.jays = 81 + (R.poisson(7, r) if r.n() < .25 else 0)
	cnt.tfc = 17
	cnt.argos = 9
	cnt.concerts = 45 + R.poisson(10, r)
	_place(days, r, cnt.leafs, -90, 105, "ev", "Leafs")
	_place(days, r, cnt.raptors, -90, 105, "ev", "Raptors")
	_place(days, r, cnt.jays, 95, 272, "ev", "Jays")
	_place(days, r, cnt.tfc, 65, 300, "ev", "TFC")
	_place(days, r, cnt.argos, 160, 300, "ev", "Argos")
	_place(days, r, cnt.concerts, 120, 280, "ev", "Concert")
	for d in range(228, 246):
		days[d].ev.append("CNE")
	days[213].ev.append("Caribana")
	days[178].ev.append("Pride")
	var champ = null
	if r.n() < .03:
		champ = ["Leafs", "Raptors", "Jays"][int(floor(r.n() * 3))]
	if champ:
		days[170].ev.append(champ + " parade")
	var wsum = 0.0
	var vcA = 0.0
	for i in N:
		var v: float = m.L[i] / (st.k[i] * net.CAP[i])
		vcA += m.L[i] * v
		wsum += m.L[i]
	vcA /= wsum
	var rtTot: float = R.asum(net.RT) + R.asum(net.GO)
	var res = tanh(rtTot / 180.0)
	var base = 1 + .15 * pow(vcA, 4)
	var rd = 0.0
	var tr = 0.0
	var eventRiders = 0.0
	var worst = {"x": 0.0, "day": null}
	for day in days:
		var k = dayFx(day)
		var dem: float = (1.0 if day.w else .68) * k.dem * (1 + k.down * .25)
		var v: float = vcA * dem / k.cap
		var x: float = (1 + .15 * pow(v, 4)) / (base if day.w else (1 + .15 * pow(vcA * .68, 4))) - 1
		var tx: float = (1 - k.tcap) * (1 - .65 * res) + k.down * .12 * st.crowd
		rd += x
		tr += tx
		if k.down:
			eventRiders += k.down * 30000 * m.share[0]
		if x + tx > worst.x:
			worst = {"x": x + tx, "day": day}
	var dayList = []
	for d in days:
		dayList.append([d.wx if d.wx else "", "|".join(PackedStringArray(d.ev))])
	var wd = worst.day
	return {"dayList": dayList, "wx": wx, "cnt": cnt, "flood": flood, "champ": champ, "road": rd / 365.0, "transit": tr / 365.0, "eventRiders": eventRiders,
		"worst": {"d": wd.d if wd else 0, "wx": wd.wx if wd else null, "ev": wd.ev if wd else []}, "res": res, "vcA": vcA,
		"stormCost": (.35 if flood else 0.0) + wx.frz * .02 + wx.snow * .015}


## Base weather/event effects for one day (v4 adds holidays on top).
func dayFx(day: Dictionary) -> Dictionary:
	var cap = 1.0
	var dem = 1.0
	var tcap = 1.0
	var down = 0.0
	match day.get("wx"):
		"snow": cap = .66; dem = .88; tcap = .8
		"frz": cap = .55; dem = .85; tcap = .7
		"rain": cap = .86; tcap = .95
		"heat": cap = .97; tcap = .9
		"flood": cap = .7; tcap = .75
	for e in day.ev:
		if "parade" in e: down += 2.5
		elif e == "CNE" or e == "Caribana" or e == "Pride": down += .8
		elif e == "Jays" or e == "Concert": down += .45
		else: down += .35
	return {"cap": cap, "dem": dem, "tcap": tcap, "down": down}


# ---------------------------------------------------------------- finance
func cityShares() -> Array:
	var t = totals()
	var out = []
	for c in CITIES:
		var p = 0.0
		var j = 0.0
		for id in c.zones:
			p += st.z[ZI[id]].pop
			j += st.z[ZI[id]].jobs
		out.append({"p": p / t.pop, "a": (p / t.pop) * .6 + (j / t.jobs) * .4})
	return out


func newOpex() -> float:
	var o = 0.0
	for p in PJ:
		if p.get("opex") and st.proj[p.id].status == "open" and p.get("status") != "open":
			o += p.opex * (.5 if (p.by == "mx" or p.by == "fed") else 1.0)
	return o


func finance(m: Dictionary, net: Dictionary, life: Dictionary, preview := false) -> Dictionary:
	var pol: Dictionary = st.pol
	var b: Dictionary = st.base
	var y: float = st.year
	var t = totals()
	var g: float = t.pop / b.pop
	var gj: float = t.jobs / b.jobs
	var ev = evShare(y)
	var ev0 = evShare(2026)
	var rec = .93 if st.fx.rec > 0 else 1.0
	var eI: float = st.get("eIdx", 1.0)
	if eI == 0: eI = 1.0
	var assess = pow(g, .85) * pow(gj, .15) * rec * eI
	var bans: Dictionary = {} if st.sandbox else st.prov.bans
	var Rv = {}
	var X = {}
	var tools = {}
	Rv.muni = 4.3 * assess
	Rv.fares = 2.45 * (m.fareFlow / b.fareFlow) + life.eventRiders * pol.fare * 1e-9 * 0.7
	Rv.prov = 2.9 * sqrt(g) * eI
	Rv.fed = .4 * sqrt(g) * eI
	var freight_corridor: Dictionary = st.get("v3", {}).get("fr", {}).get("corridor", {})
	Rv.freight = float(freight_corridor.get("revenue", 0.0))
	tools.fuel = 0.0 if bans.get("fuel") else pol.fuel * .075 * (m.vkt / b.vkt) * (1 - ev) / (1 - ev0) * rec
	tools.toll = 0.0 if bans.get("toll") else pol.toll * 22 * (m.interVKT / b.interVKT)
	tools.cordon = 0.0 if bans.get("cordon") else pol.cordon * .075 * (m.carTEY / b.carTEY)
	tools.park = pol.park * .0015 * gj
	tools.hst = 0.0 if bans.get("hst") else pol.hst * 1.35 * g * rec
	tools.reg = pol.reg * .0047 * sqrt(m.carTrips / b.carTrips)
	tools.dc = pol.dc * st.lastDP * .385
	var lvcBase = 0.0
	for i in N:
		var z = st.z[i]
		lvcBase += z.get("lastDP", 0.0) * tanh(net.RT[i] / 15.0) * (1.0 if z.upz > 0 else .3)
	tools.lvc = pol.lvc / 100.0 * 25 * lvcBase
	var busBase = 3.0 * sqrt(g)
	var wage = pow(1.003, y - 2026)
	var aus: float = st.get("aust", 0.0)
	X.bus = busBase * wage * (1 - aus)
	X.rail = (1.9 + newOpex() + 1.0 * (pol.go - 100) / 100.0) * wage * (1 - aus * .5)
	var freight_investment: float = float(pol.get("freight", 0.0))
	var freight_years: int = int(st.get("v3", {}).get("fr", {}).get("investYears", 0))
	var freight_opex: float = float(freight_corridor.get("opex", 0.0))
	var freight_cost: Dictionary = FreightModel.annual_cost(freight_investment, freight_years, freight_opex)
	X.freightConstruction = float(freight_cost.construction)
	X.freightOperating = float(freight_cost.operating)
	var assetT: float = b.assetT
	for p in PJ:
		if p.side == "t" and p.get("status") != "open" and st.proj[p.id].status == "open" and p.by != "fed":
			var tc = st.proj[p.id].get("true")
			assetT += (tc if tc else p.cost) * (.4 if p.by == "mx" else 1.0)
	X.trSOGR = (2.1 + .018 * (assetT - b.assetT)) * (1 - aus * .6)
	var lk: float = net.laneKm / b.laneKm
	X.rdOps = 1.3 * pow(lk, .8)
	X.rdSOGR = 1.8 * pow(lk, .8) * (1 - aus * .6)
	X.weather = life.stormCost + st.fx.storm
	X.ev = pol.ev
	var rate: float = (st.glob.rate + .012 if st.get("glob") else .043) - (.008 if st.fed.get("cib") else 0.0) + (.015 if st.debt > 4 * R.dsum(Rv) else 0.0)
	X.debt = st.debt * rate + st.debt / 30.0
	var own = R.dsum(Rv) + R.dsum(tools)
	var need = R.dsum(X)
	var borrow: float = 0.0 if st.debt > (3.5 if st.fed.get("cib") else 3.0) * own else pol.borrow
	var free = own - need + borrow
	var emergency = 0.0
	if free < 0:
		emergency = -free
		free = 0.0
	var sh = cityShares()
	var city = []
	for ci in CITIES.size():
		var s: Dictionary = st.city[ci]
		var lev: float = s.levy * .145 * sh[ci].a * assess / eI * (st.cityE[ci] if st.get("cityE") else 1.0)
		var busX: float = busBase * sh[ci].p * (s.bus - 100) / 100.0
		city.append({"lev": lev, "busX": busX, "net": lev - busX})
	var provBase: float = (1.5 if y <= 2029 else minf(5, 1.5 + (y - 2029) * .7)) * sqrt(g) * rec
	var provCap: float = provBase * (1.0 if st.sandbox else st.prov.cap)
	var fp: Dictionary = {"transit": 1.0, "road": .35} if st.sandbox else st.fed
	var comp = compliance()
	var fedT: float = .9 * fp.transit * sqrt(g) * comp
	var fedR: float = .6 * fp.road * sqrt(g)
	return {"R": Rv, "tools": tools, "X": X, "own": own, "need": need, "borrow": borrow, "emergency": emergency, "free": free, "rate": rate, "city": city, "provCap": provCap, "fedT": fedT, "fedR": fedR, "comp": comp, "assetT": assetT, "preview": preview}


# ---------------------------------------------------------------- household costs
func household(m: Dictionary, fin: Dictionary) -> Dictionary:
	var y: float = st.year
	var ev = evShare(y)
	var pol: Dictionary = st.pol
	var b: Dictionary = st.base
	var bans: Dictionary = {} if st.sandbox else st.prov.bans
	var KKM: float = 18000 / (b.vkt / b.pop * 2.6)
	var KTR: float = 1100 / (3.3 * b.rides / b.pop * 2.6)
	var hhs: float = totals().pop / 2.6
	var cl = 0.0
	for ci in st.city.size():
		cl += fin.city[ci].lev
	var taxes: float = (fin.R.muni + R.dsum(fin.tools) + cl) / hhs * 1e3
	var agg = {"car": 0.0, "fuel": 0.0, "park": 0.0, "transit": 0.0, "bike": 0.0, "tax": 0.0, "total": 0.0, "hours": 0.0, "cars": 0.0}
	var P = 0.0
	var zones = []
	for i in N:
		var Zp: float = st.z[i].pop
		var sh: float = m.share[i]
		var ac: float = m.act[i]
		var cars = clamp_(.35 + 1.6 * pow(maxf(0, 1 - sh - ac), 1.3), .3, 2.2)
		var kmv: float = m.vktZ[i] / Zp * 2.6 * KKM
		var own: float = cars * (7800 + pol.reg)
		var run: float = kmv * ((1 - ev) * (.13 * (.7 + .3 * st.glob.oil if st.get("glob") else 1.0) + (0.0 if bans.get("fuel") else pol.fuel) / 100.0 * .08 + st.fed.get("carbon", 0.0) * .00018 * .1) + ev * .035 + .05) + kmv * .35 * (0.0 if bans.get("toll") else pol.toll)
		var park: float = kmv / 18000.0 * 380 + pol.park / 250.0 * .6 * 250 * cars * .45 + (((0.0 if bans.get("cordon") else pol.cordon) * 60 * cars) if i == 0 else 0.0)
		var transit: float = m.ridesZ[i] / Zp * 2.6 * KTR * pol.fare
		var bike = ac * 2.6 * 260
		var hours: float = m.avgT[i] * 2 * 240 / 60.0 * 1.3
		var total = own + run + park + transit + bike + taxes
		var o = {"cars": cars, "car": own, "fuel": run, "park": park, "transit": transit, "bike": bike, "tax": taxes, "total": total, "hours": hours}
		for k in agg:
			agg[k] += o[k] * Zp
		P += Zp
		zones.append(o)
	for k in agg:
		agg[k] /= P
	return {"zones": zones, "avg": agg}


func intCap(i: int) -> float:
	var z: Dictionary = st.z[i]
	var RT: float = st.last.net.RT[i] if st.get("last") else 0.0
	return z.cap * pow(1.003, st.year - 2026) + .022 * RT * z.upz * (1 + .25 * (st.fed.get("hcond", 0.0) if st.get("fed") else 0.0)) + .006 * maxf(0, RT - st.base.RT[i])


func homePrice(i: int) -> float:
	var z: Dictionary = st.z[i]
	var cap: float = intCap(i) + z.green * .0045 + z.greenPop
	var occ: float = z.pop / cap
	var o0: float = st.base.occ[i]
	var acc: float = st.last.m.acc[i] / st.base.acc[i] if st.get("last") else 1.0
	var prod: float = z.get("prod", 1.0)
	if prod == 0: prod = 1.0
	return ZD[i].price * pow(occ / o0, 1.2) * pow(acc, .3) * clamp_(1 + (.0225 - (st.glob.rate if st.get("glob") else .0225)) * 5, .75, 1.25) * pow(prod, .5)


func equity(m: Dictionary, _fin: Dictionary) -> Dictionary:
	var pol: Dictionary = st.pol
	var tOnly = popAvg(m.trOnly)
	var pass_: float = pol.fare * 47 * 12 * 1.6
	var carFree = pass_ + 260
	var e = evShare(st.year)
	var lowCar: float = 5200 + 12000 * ((1 - e) * (.13 + (pol.fuel / 100.0 * .08 if (st.sandbox or not st.prov.bans.get("fuel")) else 0.0)) + e * .035 + .05) + pol.reg
	return {"tOnly": tOnly, "carFree": carFree, "lowCar": lowCar, "carFreeShare": carFree / 45000.0, "lowCarShare": lowCar / 45000.0}


func deaths(m: Dictionary) -> float:
	var bk = 0.0
	for z in st.z:
		bk += z.bike
	var bk0 = 0.0
	for z in ZD:
		bk0 += z.bike
	return 230 * pow(m.vkt / st.base.vkt, .9) * (1 - .25 * tanh((bk - bk0) / 1500.0)) * (.75 if st.get("av") else 1.0)


# ---------------------------------------------------------------- politics
func news(txt: String, y = null) -> void:
	st.news.push_front({"y": y if y else st.year, "txt": txt})
	if st.news.size() > 400:
		st.news.resize(400)


func provApply(party: String, leader: String) -> void:
	var P: Dictionary = PROV_PARTIES[party]
	st.prov.party = party
	st.prov.leader = leader
	st.prov.split = P.split
	st.prov.cap = P.cap
	st.prov.bans = P.bans.duplicate()
	st.mx.priorities = P.mx.duplicate()
	for id in P.get("cancel", []):
		var s = st.proj.get(id)
		if not s:
			continue
		if s.status == "building":
			var prog = projProgress(id)
			if prog < .65:
				s.status = "cancelled"
				news("The new %s government cancels %s." % [P.name, PI[id].name])


func projProgress(id: String) -> float:
	var p: Dictionary = PI[id]
	var s: Dictionary = st.proj[id]
	if s.status == "open":
		return 1.0
	if s.get("official"):
		var span = maxf(1, s.official - 2022)
		return clamp_((st.year - 2022) / span, 0, 1)
	if s.status == "building":
		var tc = s.get("true")
		return clamp_(s.spent / (tc if tc else p.cost), 0, 1)
	return 0.0


func elections(y: int) -> void:
	var r = Rg([st.seed, "elect", y])
	var appr: float = st.approval
	# Ontario (no fixed date after 2025; must be held by early 2030)
	if y == st.prov.next:
		var late = 0
		for p in PJ:
			var sp: Dictionary = st.proj[p.id]
			if sp.get("official") and sp.open > sp.official + 1:
				late += 1
		st.prov.appr = clamp_(appr - late * 1.5, 5, 95)
		var inc: String = st.prov.party
		var hpI: float = st.hist[-1].homePrice / st.hist[0].homePrice if st.hist.size() else 1.0
		var hv = 0.0
		for ci in CITIES.size():
			hv += voters(ci).housing
		hv /= CITIES.size()
		var keep: bool = r.n() < clamp_(.42 + (st.prov.appr - 50) / 70.0 + (.08 if inc == "PC" and y < 2031 else 0.0) - maxf(0, hpI - 1.1) * hv * .8, .12, .85)
		var party = inc
		if not keep:
			var pool = []
			for p in PROV_PARTIES:
				if p != inc:
					pool.append(p)
			var w = {"PC": .48, "LIB": .34, "NDP": .26, "GRN": .06}
			var tot = 0.0
			for p in pool:
				tot += w[p]
			var x = r.n() * tot
			for p in pool:
				x -= w[p]
				if x <= 0:
					party = p
					break
		var leader: String = "Premier Doug Ford" if party == "PC" and inc == "PC" and y < 2031 else "%s Premier" % PROV_PARTIES[party].name
		if party != inc:
			provApply(party, leader)
			news(Region.f("{province} election: a %s government takes power. %s") % [PROV_PARTIES[party].name, PROV_PARTIES[party].blurb])
		else:
			st.prov.leader = leader
			news(Region.f("{province} election: the %s government is re-elected.") % PROV_PARTIES[party].name)
		st.prov.next = y + 4 + (-1 if r.n() < .25 else 0)
		st.prov.due = true
		st.alert = Region.f("{province} election")
	if y == st.fed.next:
		var inc: String = st.fed.party
		var hpI: float = st.hist[-1].homePrice / st.hist[0].homePrice if st.hist.size() else 1.0
		var debate: bool = hpI > 1.12 and st.fed.get("imm", 1.0) >= .95
		if debate:
			news("Housing costs and immigration levels dominate the federal campaign.")
		var keep = r.n() < (.4 if debate else .5)
		var party = inc
		if not keep:
			var pool = []
			for p in FED_PARTIES:
				if p != inc:
					pool.append(p)
			if r.n() < .7:
				party = "CPC" if pool.has("CPC") else pool[0]
			else:
				party = pool[-1]
		var F: Dictionary = FED_PARTIES[party]
		st.fed.party = party
		st.fed.transit = F.transit
		st.fed.road = F.road
		st.fed.alto = F.alto
		fedApply(party)
		if debate:
			st.fed.imm *= .9
		st.fed.leader = "Prime Minister Mark Carney" if party == "LIB" and inc == "LIB" and y < 2031 else "%s Prime Minister" % F.name
		news(("Federal election: a %s government wins. %s" % [F.name, F.blurb]) if party != inc else ("Federal election: the %s government is re-elected." % F.name))
		if not F.alto:
			for id in ["f_alto1", "f_alto2", "f_altow"]:
				var s: Dictionary = st.proj[id]
				if s.status == "building" and r.n() < .6:
					s.status = "cancelled"
					news(Region.f("{nation} cancels %s. Sunk design and early-works money is written off.") % PI[id].name)
		st.fed.next = y + 4
		st.fed.due = true
		st.alert = (st.alert + " · " if st.alert else "") + "Federal election"
	# municipal elections every 4 years from 2026
	if (y - 2026) % 4 == 0:
		for ci in CITIES.size():
			var c: Dictionary = CITIES[ci]
			var s: Dictionary = st.city[ci]
			var zs = city_zones(c)
			var h: Array = st.hist
			var prev = h[h.size() - 4] if h.size() > 4 else (h[0] if h.size() else null)
			var tNow = 0.0
			for i in zs:
				tNow += st.last.m.avgT[i] if st.get("last") else 0.0
			tNow /= zs.size()
			var tPrev: float = prev.cityT[ci] if prev else tNow
			s.appr = clamp_(55 - (tNow - tPrev) * 3 - s.levy * .8 + (s.bus - 100) * .05, 10, 90)
			var upset: bool = r.n() < clamp_(.25 + (50 - s.appr) / 80.0, .08, .75)
			var vt = voters(ci)
			if upset:
				var dir = 1 if (vt.housing + vt.transit) - (vt.roads + vt.cost) + (r.n() - .5) * .4 > 0 else -1
				s.nimby = clamp_(s.nimby - (vt.housing - .25) * .3, .1, .9)
				s.lean = clamp_(s.lean + dir * (.12 + r.n() * .18), .1, .95)
				s.tax = clamp_(s.tax + (r.n() - .55) * .2, .1, .9)
				s.nimby = clamp_(s.nimby + (r.n() - .5) * .2, .1, .9)
				s.leader = "New mayor/council (%d)" % y
				news("%s elects new leadership leaning %s." % [c.name, "toward transit" if s.lean > .55 else ("toward roads" if s.lean < .4 else "to the centre")])
			elif y > 2026:
				news("%s re-elects its council." % c.name)
			s.due = true


func ruleCity(ci: int, _y: int, term: bool) -> void:
	var c: Dictionary = CITIES[ci]
	var s: Dictionary = st.city[ci]
	var zs = city_zones(c)
	var m: Dictionary = st.last.m
	var tti = 0.0
	var share = 0.0
	var room = 0.0
	for i in zs:
		tti += st.tti[i]
		share += m.share[i]
		room += maxf(0, intCap(i) - st.z[i].intPop) + st.z[i].green * .0045
	tti /= zs.size()
	share /= zs.size()
	var fin = st.last.fin.city[ci]
	if term:
		s.levy = R.jround(clamp_(s.tax * 9 + (tti - 1.3) * 6 - (2.0 if st.approval < 40 else 0.0), 0, 15))
		s.bus = R.jround(clamp_(85 + s.lean * 70 + (10.0 if share > .3 else 0.0), 70, 200) / 5.0) * 5
		s.upzone = s.nimby < .5 or (room < .15 and s.lean > .4)
		s.roadShare = R.fixed(clamp_(1 - s.lean + (.1 if tti > 1.5 and s.lean < .5 else 0.0), 0, 1), 2)
		if s.lean > .6:
			s.statement = "We'll keep growing transit service and push buses into dedicated lanes."
		elif s.lean < .4:
			s.statement = "Our residents drive; we'll widen arterials and fix intersections first."
		else:
			s.statement = "A balanced approach: some road fixes, some bus priority."
		s.src = "personality"
	elif fin and fin.net < -.05:
		s.bus = maxi(70, s.bus - 5)
		s.levy = mini(15, s.levy + 1)


func ruleProv(term: bool) -> void:
	var P: Dictionary = PROV_PARTIES[st.prov.party]
	if term:
		st.prov.statement = "We are building highways and subways and we will not bring in road tolls or new taxes." if st.prov.party == "PC" else P.blurb
		st.prov.src = "personality"


func ruleFed(term: bool) -> void:
	if term:
		st.fed.statement = FED_PARTIES[st.fed.party].blurb
		st.fed.src = "personality"


func ruleMx(term: bool) -> void:
	var late = 0
	for id in st.proj:
		var s: Dictionary = st.proj[id]
		if s.get("official") and s.actual > s.official:
			late += 1
	if term:
		st.mx.reformInvest = 3 if late >= 4 else (2 if late >= 2 else 1)
		st.mx.statement = "Delivery reform is our priority: more in-house engineering, standard station designs and alliance contracts instead of risky P3s." if st.mx.reformInvest >= 2 else "We are focused on getting the current program open."
		st.mx.src = "personality"


func aiTurn(y: int) -> void:
	if y == 2027 or (y - 2027) % 4 == 0:
		st.mx.due = true
	if y == 2027:
		st.prov.due = true
		st.fed.due = true
		for s in st.city:
			s.due = true
	for ci in st.city.size():
		ruleCity(ci, y, JS.truthy(st.city[ci].due))
	ruleProv(JS.truthy(st.prov.due))
	ruleFed(JS.truthy(st.fed.due))
	ruleMx(JS.truthy(st.mx.due))
	# (Live Claude players are a browser-only feature; built-in personalities play here.)
	for s in st.city:
		s.due = false
	st.prov.due = false
	st.fed.due = false
	st.mx.due = false
	if st.sandbox:
		for s in st.city:
			s.levy = st.sbCity.levy
			s.bus = st.sbCity.bus
			s.upzone = st.sbCity.upzone
			s.roadShare = 1 - st.pol.split / 100.0
	for i in N:
		var z: Dictionary = st.z[i]
		z.upz = clamp_(z.upz + (.1 if st.city[CITY_OF[i]].upzone else -.05), 0, 1)


# ---------------------------------------------------------------- events
func macro(y: int) -> void:
	var fx: Dictionary = st.fx
	for k in ["rec", "oil", "imm"]:
		if fx[k] > 0:
			fx[k] -= 1
	st.shareShock *= .7
	for e in st.events.filter(func(e): return e.y == y):
		match e.t:
			"rec":
				fx.rec = 2
				news("Recession: tax revenue falls and growth slows for two years.")
			"fedT":
				fx.grantT += 3
				news(Region.f("{nation} announces a $3B one-time transit infrastructure top-up for the region."))
			"provR":
				fx.grantR += 2.5
				news(Region.f("{state} announces a $2.5B one-time \"Get It Built\" roads fund."))
			"tbm":
				var b = PJ.filter(func(p): return st.proj[p.id].status == "building" and p.side == "t" and p.get("line"))
				if b.size():
					var p: Dictionary = b[int(floor(e.r * b.size()))]
					var s: Dictionary = st.proj[p.id]
					if s.get("official"):
						s.actual += 1
					else:
						s.extra = s.get("extra", 0) + 1
						s["true"] *= 1.06
					news("Tunnelling and utility problems hit %s. Expect another year of delay." % p.name)
			"infl":
				for p in PJ:
					var s: Dictionary = st.proj[p.id]
					if s.status == "building" and not s.get("official"):
						s["true"] *= 1.12
				news("Construction cost spike: steel, labour and concrete push active project budgets up 12%.")
			"pand":
				st.shareShock = -1.3
				st.tripRate = .75
				news("A pandemic empties offices. Transit ridership collapses before slowly recovering.")
			"oil":
				fx.oil = 3
				news("Oil shock: gas prices jump for three years, pushing some drivers onto transit.")
			"immUp":
				fx.imm = 3
				fx.immSign = 1
				news("Immigration targets rise: faster population growth for three years.")
			"immDn":
				fx.imm = 3
				fx.immSign = -1
				news("Immigration targets are cut: slower population growth for three years.")
			"remoteUp":
				st.remote = clamp_(st.remote - .06, .8, 1.05)
				news("Remote work surges again: fewer people commute every day.")
			"remoteDn":
				st.remote = clamp_(st.remote + .05, .8, 1.05)
				news("Return-to-office mandates spread: more daily commuters.")
			"strike":
				var who: String = "TTC" if e.r < .5 else ("GO Transit" if e.r < .8 else "905 transit")
				st.shareShock -= .5
				st.strikes = st.get("strikes", 0) + 1
				st.buzz -= 4
				news("%s workers strike for several weeks. Riders scramble to drive or work from home." % who)
				st.alert = "%s strike" % who
			"labour":
				for p in PJ:
					var s: Dictionary = st.proj[p.id]
					if s.status == "building":
						if s.get("official"):
							s.actual += 1 if Rg([st.seed, "lab", p.id, y]).n() < .4 else 0
						else:
							s["true"] *= 1.06
				news("Skilled trades shortage: construction wages jump, projects slow down and cost more.")
			"fail":
				var opts = ["A Line 2 signal failure shuts the subway east of Yonge for days. The old system is past its life.", "A chunk of concrete falls from the Gardiner; emergency lane closures for a month.", "A water main break floods a major intersection and shuts a streetcar line for weeks.", "A bridge on the 401 collector lanes needs emergency repairs."]
				news(opts[int(floor(e.r * opts.size()))])
				fx.storm += .3
				st.buzz -= 2
			"land":
				var b = PJ.filter(func(p): return st.proj[p.id].status == "building" and (p.get("line") or p.get("hwy")))
				if b.size():
					var p: Dictionary = b[int(floor(e.r * b.size()))]
					var s: Dictionary = st.proj[p.id]
					if s.get("official"):
						s.actual += 1
					else:
						s.extra = s.get("extra", 0) + 1
						s["true"] *= 1.04
					news("Expropriation dispute: landowners take %s to the tribunal. One more year and higher land costs." % p.name)
			"greenbelt":
				if not st.sandbox and st.prov.party == "PC":
					var room = 0.0
					for z in st.z:
						room += z.green
					if room < 500:
						for k in ["br", "va", "du", "rh"]:
							st.z[ZI[k]].green += 40
						st.greenbelt = st.get("greenbelt", 0.0) + 160
						st.buzz -= 4
						news("Ontario removes 160 km² from the Greenbelt for housing, setting off a public backlash.")
			"demo":
				st.demo = -.004
				news("Birth rates keep falling and immigration slows for good. The region's population could start to shrink.")
			"av":
				st.av = true
				news("Self-driving cars go mainstream. Roads carry more cars per lane, but people tolerate longer drives, so they drive more.")
			"reformWin":
				if st.mx.reformInvest >= 2 and e.r < .7:
					st.reform = clamp_(st.reform + .15, 0, 1)
					news(Region.f("{agency} delivery reform pays off: a new project finishes on budget. Future delays should shrink."))
	st.tripRate += (st.remote - st.tripRate) * .35
	if st.get("av"):
		st.capMul = minf(1.15, st.capMul + .015)
		st.carTimeMul = maxf(.82, st.carTimeMul - .02)


# ---------------------------------------------------------------- construction
func construction(y: int) -> void:
	for p in PJ:
		var s: Dictionary = st.proj[p.id]
		if s.status != "building" or not s.get("official"):
			continue
		if y >= s.open - 1 and s.actual > s.open:
			var slip = maxi(1, int(ceil((s.actual - s.open) / 2.0)))
			s.open += slip
			var late_txt: String = (" (%d years late)" % (s.open - s.official)) if s.open - s.official >= 3 else ""
			news("%s is delayed again. New target: %d%s." % [p.name, s.open, late_txt])
		if y >= s.open and y >= s.actual:
			openProject(p, y)
	if st.reform > 0:
		for p in PJ:
			var s: Dictionary = st.proj[p.id]
			if s.status == "building" and s.get("official") and s.actual > s.open and Rg([st.seed, "rf", p.id, y]).n() < st.reform * .25:
				s.actual -= 1


func openProject(p: Dictionary, y: int) -> void:
	var s: Dictionary = st.proj[p.id]
	s.status = "open"
	s.opened = y
	st.buzz += 4 if p.side == "t" else 3
	var upg = p.get("upg")
	if upg:
		if upg.get("bus"):
			for i in upg.bus:
				st.z[int(i)].busX += .08
		if upg.get("go"):
			st.flags.goex.append_array(upg.go)
		if upg.get("sc"):
			st.flags.sc = 1.7
		if upg.get("u407"):
			st.flags.u407 = 1.0
	if p.get("green"):
		for zk in p.green:
			st.z[ZI[zk]].green += p.green[zk]
	if p.get("hsr"):
		st.flags.hsr.append_array(p.hsr)
	var late = ""
	if s.get("official") and y > s.official:
		var n: int = y - s.official
		late = " (%d year%s late)" % [n, "s" if n > 1 else ""]
	news("%s opens%s." % [p.name, late])
	st.alert = "%s opens%s" % [p.name, late]
	st.justOpened = st.get("justOpened", []) + [p.id]


func startProject(id: String, by: String) -> void:
	var p: Dictionary = PI[id]
	var s: Dictionary = st.proj[id]
	if s.status != "proposed":
		return
	var r = Rg([st.seed, "start", id, st.year])
	var rf: float = 1 - .6 * st.reform
	s.status = "building"
	s.by = by
	s.start = st.year
	s.spent = 0.0
	s["true"] = p.cost * (1 + (.32 if p.side == "t" else .18) * p.risk * (.2 + 1.6 * r.n()) * rf) * (st.glob.mat if st.get("glob") else 1.0)
	s.extra = R.jround(minf(p.yrs, p.yrs * .45 * p.risk * -log(1 - r.n() * .97) * rf))
	if p.get("appr"):
		st.buzz += p.appr
	if p.get("hit"):
		for zk in p.hit:
			st.z[ZI[zk]].cap -= p.hit[zk]
	news("%s starts %s. Budget %s, planned opening %d." % [byName(by), p.name, B(p.cost), st.year + int(p.yrs)])


func byName(by: String) -> String:
	if by == "you": return "The Transportation Authority"
	if by == "mx": return Region.n("agency")
	if by == "prov": return Region.n("province")
	if by == "fed": return Region.n("nation")
	var c = by_city(by)
	return c.name if c else by


# ---------------------------------------------------------------- AI players invent projects
func _segs(pts: Array) -> Array:
	var seg = []
	for i in pts.size() - 1:
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		var len_ = km(a, b)
		var n = maxi(1, int(ceil(len_ / 2.0)))
		for k in n:
			var t = (k + .5) / n
			seg.append([nearest([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]), len_ / n])
	return seg


func registerGen(g: Dictionary) -> void:
	var p: Dictionary = g.p
	PJ.append(p)
	PI[p.id] = p
	if g.get("line"):
		var l: Dictionary = g.line.duplicate(true)
		var zs = []
		for pt in l.pts:
			zs.append(nearest(pt))
		l.zs = zs
		LINES.append(l)
		LINE_BY_PROJ[p.id] = l
	if g.get("hw"):
		var h: Dictionary = g.hw.duplicate(true)
		h.seg = _segs(h.pts)
		HW.append(h)
		HW_BY_PROJ[p.id] = h


func genProject(by: String, side: String) -> String:
	var y: int = st.year
	var r = Rg([st.seed, "gen", by, side, y, st.gen.size()])
	var m: Dictionary = st.last.m
	var pool: Array = city_zones(by_city(by)) if by.begins_with("city:") else all_zones()
	var need = func(i: int) -> float:
		return st.z[i].pop * (1 - m.share[i]) * (st.tti[i] - .9) if side == "t" else st.z[i].pop * (st.tti[i] - 1)
	var sorted_pool = R.sort_by(pool, func(a, b): return need.call(b) - need.call(a))
	var i: int = sorted_pool[int(floor(r.n() * mini(2, pool.size())))]
	var others = []
	for j in N:
		if j != i:
			others.append(j)
	others = R.sort_by(others, func(a, b): return DIST[i][a] - DIST[i][b])
	var j: int = others[int(floor(r.n() * 2))]
	var a = [ZD[i].lo + (r.n() - .5) * .06, ZD[i].la + (r.n() - .5) * .04]
	var bb = [ZD[j].lo, ZD[j].la]
	var t = .55 + r.n() * .3
	var end = [a[0] + (bb[0] - a[0]) * t, a[1] + (bb[1] - a[1]) * t]
	var mid = [(a[0] + end[0]) / 2.0 + (r.n() - .5) * .03, (a[1] + end[1]) / 2.0 + (r.n() - .5) * .03]
	var pts = [[a[0] - (end[0] - a[0]) * .15, a[1] - (end[1] - a[1]) * .15], a, mid, end]
	var L = km(pts[0], pts[3]) * 1.1
	var id = "g%d_%d" % [st.gen.size(), y]
	var nm = func(n: int) -> String: return _first_word(ZD[n].name)
	var g: Dictionary
	if side == "t":
		var dense = i < 5
		if by.begins_with("city:") and r.n() < .5:
			g = {"p": {"id": id, "name": "%s frequent bus network expansion" % nm.call(i), "side": "t", "by": by, "cost": R.fixed(.15 + st.z[i].pop * .1, 2), "yrs": 2, "opex": R.fixed(.03 + st.z[i].pop * .03, 3), "risk": .2, "upg": {"bus": [i]}, "desc": "New all-day frequent bus routes with transit signal priority.", "gen": 1}}
		else:
			var kind: String
			if by == "mx":
				kind = "subway" if (dense and r.n() < .5) else ("lrt" if r.n() < .6 else "go")
			else:
				kind = "brt" if r.n() < .6 else "lrt"
			var rate: float = {"subway": 1.0, "lrt": .28, "brt": .045, "go": .06}[kind]
			var yrs: int = {"subway": 11, "lrt": 8, "brt": 4, "go": 6}[kind]
			var suffix: String = {"subway": "subway", "lrt": "LRT", "brt": "BRT", "go": "GO rail line"}[kind]
			var col: String = {"subway": "#00838f", "lrt": "#2b8a86", "brt": "#7a4b2a", "go": "#5b6e7a"}[kind]
			var nmx = "%s–%s %s" % [nm.call(i), nm.call(j), suffix]
			g = {"p": {"id": id, "name": nmx, "side": "t", "by": by, "cost": R.fixed(L * rate, 2), "yrs": yrs, "opex": R.fixed(L * rate * .012, 3), "risk": 1.1 if kind == "subway" else .8, "line": id, "desc": "A new %s idea from %s, about %d km." % [suffix, byName(by), R.jround(L)], "gen": 1},
				"line": {"id": id, "name": nmx, "kind": kind, "color": col, "status": "proposed", "pts": pts, "proj": id}}
	else:
		var widen = r.n() < .65
		var green = null if widen else {ZD[j].id: 25.0}
		g = {"p": {"id": id, "name": ("%s road widening & interchange package" % nm.call(i)) if widen else ("%s–%s expressway" % [nm.call(i), nm.call(j)]), "side": "r", "by": by, "cost": R.fixed(L * (.05 if widen else .16), 2), "yrs": 4 if widen else 9, "risk": .5 if widen else .9, "hwy": id,
			"desc": "More lanes and rebuilt interchanges where traffic is worst." if widen else "A new %d km expressway link." % R.jround(L), "gen": 1, "green": green},
			"hw": {"id": id, "name": ("%s widening" % nm.call(i)) if widen else ("%s–%s expressway" % [nm.call(i), nm.call(j)]), "lanes": 2 if widen else 4, "pts": pts, "status": "proposed", "proj": id, "add": widen}}
	st.gen.append(g)
	registerGen(g)
	st.proj[id] = {"status": "proposed", "spent": 0.0, "by": null}
	return id


## ZD[n].name.split(/[ ,&]/)[0]
func _first_word(s: String) -> String:
	for k in s.length():
		var ch = s[k]
		if ch == " " or ch == "," or ch == "&":
			return s.substr(0, k)
	return s


# ---------------------------------------------------------------- capital
func _active(by: String) -> int:
	var n = 0
	for p in PJ:
		var s: Dictionary = st.proj[p.id]
		if s.status == "building" and s.by == by and not s.get("official"):
			n += 1
	return n


## Extra cost per year for a project paid only part of its need, as a share of what is left to pay
## at a 0% share (contracts stretched, crews idle). At a 70% share that is 0.9% of the rest.
const STRETCH_COST := 0.03


func capital(fin: Dictionary) -> void:
	var y: int = st.year
	var pots = {}
	var sp: float = st.pol.split / 100.0
	pots.you = {"t": fin.free * sp + fin.fedT + st.fx.grantT, "r": fin.free * (1 - sp) + fin.fedR + st.fx.grantR}
	st.fx.grantT = 0.0
	st.fx.grantR = 0.0
	st.fx.storm = 0.0
	var bikeMoney: float = maxf(0, pots.you.t) * st.pol.bike / 100.0
	pots.you.t -= bikeMoney
	bikeProgram(all_zones(), bikeMoney)
	var ps: float = sp if st.sandbox else st.prov.split
	var reformCost: float = 0.0 if st.sandbox else st.mx.reformInvest * .1
	pots.mx = {"t": maxf(0, fin.provCap * ps - reformCost), "r": 0.0}
	pots.prov = {"t": 0.0, "r": fin.provCap * (1 - ps)}
	for ci in CITIES.size():
		var c: Dictionary = CITIES[ci]
		var n: float = fin.city[ci].net
		var s: Dictionary = st.city[ci]
		if n < 0:
			s.deficit = -n
			st.debt += -n
			pots["city:" + c.id] = {"t": 0.0, "r": 0.0}
		else:
			s.deficit = 0.0
			var bk: float = n * (1 - s.roadShare) * clamp_(s.lean * .25, 0, .3)
			bikeProgram(city_zones(c), bk)
			pots["city:" + c.id] = {"t": n * (1 - s.roadShare) - bk, "r": n * s.roadShare}
	if not st.sandbox:
		st.reform = clamp_(st.reform + st.mx.reformInvest * .018 - .006, 0, 1)
	# AI players start projects when they have money and capacity
	if not st.sandbox:
		if pots.mx.t > 1.2 and _active("mx") < 3:
			var id = null
			for pid in st.mx.priorities:
				if st.proj.has(pid) and st.proj[pid].status == "proposed":
					id = pid
					break
			if not id:
				for p in PJ:
					if p.by == "mx" and p.side == "t" and st.proj[p.id].status == "proposed" and not p.get("gen"):
						id = p.id
						break
			if not id and Rg([st.seed, "mxg", y]).n() < .5:
				id = genProject("mx", "t")
			if id:
				startProject(id, "mx")
		var hp: Array = st.prov.get("hwyPri", PROV_PARTIES[st.prov.party].hwy)
		if pots.prov.r > .8 and _active("prov") < 3:
			var id = null
			for pid in hp:
				if st.proj.has(pid) and st.proj[pid].status == "proposed":
					id = pid
					break
			if not id and Rg([st.seed, "pvg", y]).n() < .4:
				id = genProject("prov", "r")
			if id:
				startProject(id, "prov")
		for ci in CITIES.size():
			var c: Dictionary = CITIES[ci]
			var by: String = "city:" + c.id
			var pt: Dictionary = pots[by]
			var cr = Rg([st.seed, "cg", c.id, y]).n()
			if pt.t > .2 and _active(by) < 1 and st.city[ci].lean > .45:
				var found = null
				for p in PJ:
					if p.by == by and p.side == "t" and st.proj[p.id].status == "proposed" and p.cost < pt.t * 12:
						found = p
						break
				var id = found.id if found else (genProject(by, "t") if cr < .35 else null)
				if id and PI[id].cost < pt.t * 12:
					startProject(id, by)
			elif pt.r > .2 and _active(by) < 1 and st.city[ci].lean < .45 and cr < .3:
				var id = genProject(by, "r")
				if PI[id].cost < pt.r * 10:
					startProject(id, by)
	var spent = {"t": 0.0, "r": 0.0, "gen": {"t": 0.0, "r": 0.0}}
	for by in pots:
		var pot: Dictionary = pots[by]
		for side in ["t", "r"]:
			var money: float = pot[side]
			var list = PJ.filter(func(p): return p.side == side and st.proj[p.id].status == "building" and st.proj[p.id].by == by and not st.proj[p.id].get("official"))
			list = R.sort_by(list, func(a, b): return st.proj[a.id].start - st.proj[b.id].start)
			# your own budget is shared: when your projects need more than you have, each gets the
			# same share of its yearly need (slower, and a little dearer) instead of the newest getting
			# nothing. When everything fits, this pays exactly what oldest-first paid.
			var share: float = 1.0
			if by == "you":
				var total: float = 0.0
				for p in list:
					var s0: Dictionary = st.proj[p.id]
					total += minf(s0["true"] - s0.spent, s0["true"] / p.yrs * 1.15)
				var ob: Dictionary = st.get("overbook", {})
				var was: float = float(ob.get(side, 1.0))
				if total > money + 1e-9:
					share = maxf(0.0, money) / total
				ob[side] = share
				st.overbook = ob
				# a news line when it starts or the share moves by 10 points, not every year
				if share < 1.0 and absf(share - was) >= .1:
					news("Your %s capital is overbooked: projects get %d%% of what they need this year, so they run slower and cost a bit more." % ["transit" if side == "t" else "road", R.jround(share * 100)])
			for p in list:
				var s: Dictionary = st.proj[p.id]
				if share < 1.0:
					s["true"] += (1.0 - share) * STRETCH_COST * (s["true"] - s.spent)
				var need = minf(s["true"] - s.spent, s["true"] / p.yrs * 1.15)
				var pay = minf(need * share, money)
				s.spent += pay
				money -= pay
				spent[side] += pay
				if s.spent >= s["true"] - 1e-6 and y - s.start + 1 >= p.yrs + s.extra:
					openProject(p, y)
				elif not s.get("lateNews") and y - s.start + 1 >= p.yrs and s.extra > 0:
					s.lateNews = 1
					news("%s is running late. Now expected around %d." % [p.name, s.start + int(p.yrs) + s.extra])
			if money > 0:
				spent.gen[side] += money
				generic(by, side, money)
	st.pots = pots
	st.spent = spent


func bikeProgram(zs: Array, money: float) -> void:
	if money <= 0:
		return
	var tw = 0.0
	for i in zs:
		tw += st.z[i].pop
	for i in zs:
		var pc = .004 if (not st.sandbox and st.prov.party == "PC" and CITY_OF[i] == 0) else .0025
		st.z[i].bike += money * st.z[i].pop / tw / pc


func generic(by: String, side: String, money: float) -> void:
	var zs: Array = city_zones(by_city(by)) if by.begins_with("city:") else all_zones()
	var w = []
	for i in zs:
		w.append(st.z[i].pop if side == "t" else st.z[i].pop * maxf(.05, st.tti[i] - 1))
	var tw = R.asum(w)
	for k in zs.size():
		var i: int = zs[k]
		var z: Dictionary = st.z[i]
		var mm: float = money * w[k] / tw
		if side == "t":
			z.brtSpent += mm
			z.brt = .45 * (1 - exp(-z.brtSpent / (1.4 * z.pop)))
		else:
			z.artSpent += mm
			z.artAdd = .35 * (1 - exp(-z.artSpent / (2.2 * z.pop)))


# ---------------------------------------------------------------- growth & land use
func growth(m: Dictionary, _net: Dictionary) -> void:
	var y: float = st.year
	var t = totals()
	var gr: float = .017 - (y - 2026) * .0003 if y < 2056 else maxf(.003, .008 - (y - 2056) * .00007)
	if st.fx.rec > 0: gr -= .004
	if st.fx.imm > 0: gr += .005 * st.fx.immSign
	gr += st.get("demo", 0.0)
	gr += (st.fed.get("imm", 1.0) - 1) * .012
	gr += (st.get("eIdx", 1.0) - 1) * .02
	gr *= 1 - maxf(0, (st.glob.rate if st.get("glob") else .03) - .035) * 3
	var acc = 0.0
	for i in N:
		acc += st.z[i].pop * m.acc[i] / st.base.acc[i]
	acc /= t.pop
	gr *= (.8 + .2 * acc) * (1 - .004 * st.pol.dc / 10.0)
	# people leaving: long commutes, no housing, recessions
	var left = 0.0
	for i in N:
		var z: Dictionary = st.z[i]
		var stress: float = maxf(0, (m.avgT[i] - st.base.avgTz[i]) / 8.0) + maxf(0, z.intPop / intCap(i) - .97) * 20 + (.3 if st.fx.rec > 0 else 0.0)
		var out: float = z.pop * .0025 * stress
		var fi: float = z.intPop / z.pop
		z.intPop -= out * fi
		z.greenPop -= out * (1 - fi)
		z.pop = z.intPop + z.greenPop
		left += out
	st.leavers = st.get("leavers", 0.0) + left
	var dP: float = t.pop * gr
	if dP < 0:
		var tw = 0.0
		for z in st.z:
			tw += z.pop
		for z in st.z:
			var out: float = -dP * z.pop / tw
			var fi: float = z.intPop / z.pop
			z.intPop -= out * fi
			z.greenPop -= out * (1 - fi)
			z.pop = z.intPop + z.greenPop
			z.lastDP = -out
		st.lastDP = 0.0
		var t3 = totals()
		for z in st.z:
			z.jobs *= t3.pop / (t3.pop - dP)
		return
	var wI = []; var wG := []; var roomI := []; var roomG := []
	for i in N:
		var z: Dictionary = st.z[i]
		roomI.append(maxf(0, intCap(i) - z.intPop) * v3wsF(i))
		roomG.append(z.green * .0045 * v3wsF(i))
		var a = pow(m.acc[i] / st.base.acc[i], 2)
		var ca = pow(m.carAcc[i] / st.base.carAcc[i], 2)
		var pj = pow(ZD[i].prj / 1.4, 1.5)
		var at = v3attr(i)
		wI.append(a * roomI[i] * pj * at)
		wG.append(ca * roomG[i] * .45 * pj * at)
	var W = R.asum(wI) + R.asum(wG)
	var placed = 0.0
	for i in N:
		var z: Dictionary = st.z[i]
		var ai: float = minf(roomI[i], dP * wI[i] / W) if W > 0 else 0.0
		var ag: float = minf(roomG[i], dP * wG[i] / W) if W > 0 else 0.0
		z.intPop += ai
		z.greenPop += ag
		z.green -= ag / .0045
		st.farmland += ag / .0045
		z.lastDP = ai + ag
		z.pop = z.intPop + z.greenPop
		placed += ai + ag
	st.unmet += maxf(0, dP - placed)
	st.lastDP = placed
	# jobs follow labour access; downtown limited by transit crowding
	var t2 = totals()
	var dJ: float = .49 * placed + (.49 * t2.pop - t2.jobs) * .05
	var wj = []
	for i in N:
		var z: Dictionary = st.z[i]
		var prod: float = z.get("prod", 1.0)
		if prod == 0: prod = 1.0
		wj.append(pow(z.jobs, .7) * pow(m.lab[i] / st.base.lab[i], 2) * pow(prod, 3) * ((1 / pow(maxf(1, st.crowd), 3) * 1.1) if i == 0 else 1.0) * (1.15 if st.flags.hsr.has(ZD[i].id) else 1.0))
	var tw = R.asum(wj)
	for i in N:
		st.z[i].jobs = maxf(.01, st.z[i].jobs + dJ * wj[i] / tw)


# ---------------------------------------------------------------- approval
func painOf() -> Dictionary:
	var p: Dictionary = st.pol
	var b: Dictionary = {} if st.sandbox else st.prov.bans
	var cs = cityShares()
	var levy = 0.0
	var upz = 0.0
	for ci in st.city.size():
		levy += st.city[ci].levy * cs[ci].p
		upz += 3 * cs[ci].p if st.city[ci].upzone else 0.0
	return {"levy": levy * .55, "fuel": (0.0 if b.get("fuel") else p.fuel) * .22, "toll": (0.0 if b.get("toll") else p.toll) * 110, "cordon": (0.0 if b.get("cordon") else p.cordon) * .45, "park": p.park / 100.0 * .4, "hst": (0.0 if b.get("hst") else p.hst) * 6, "reg": p.reg / 50.0 * 1.2, "fare": clamp_((p.fare - 3.3) * 5, -8, 20), "dc": p.dc / 10.0 * .3, "lvc": p.lvc * .04, "upzone": upz}


func approval(m: Dictionary, life: Dictionary, fin: Dictionary) -> void:
	var h: Dictionary = st.hist[0]
	var avgT = popAvg(m.avgT)
	var pain = R.dsum(painOf())
	var building = 0
	for id in st.proj:
		if st.proj[id].status == "building":
			building += 1
	var target: float = 54 - pain + (h.avgT - avgT) * 1.4 + st.buzz - building * .3 - maxf(0, st.crowd - 1) * 25 - (life.road + life.transit) * 30 - (4.0 if st.fx.rec > 0 else 0.0) - (((st.debt / fin.own - 4) * 3) if st.debt > 4 * fin.own else 0.0) - (3.0 if fin.emergency > 0 else 0.0)
	st.buzz *= .6
	st.approval = clamp_(st.approval + (target - st.approval) * .35, 3, 97)


# ---------------------------------------------------------------- yearly step
func step() -> void:
	if st.over:
		return
	st.year += 1
	var y: int = st.year
	st.justOpened = []
	macro(y)
	globalYear(y)
	moments(y)
	st.evShift = minf(8, st.get("evShift", 0.0) + st.pol.ev * .4)
	elections(y)
	aiTurn(y)
	construction(y)
	var net = network()
	var m = settle(net)
	economy(m)
	var core = 1.0
	for p in PJ:
		if p.get("core") and st.proj[p.id].status == "open":
			core += p.core
	st.crowd = (m.trTEY / st.base.trTEY) / core
	st.crowdF = 1 + .6 * maxf(0, st.crowd - 1)
	var life = lifeYear(m, net, y)
	st.life = life
	var fin = finance(m, net, life)
	st.debt = maxf(0, st.debt + fin.borrow + fin.emergency - st.debt / 30.0)
	var a0: float = st.get("aust", 0.0)
	st.aust = minf(.4, a0 + .05) if fin.emergency > .2 else maxf(0, a0 - .02)
	if st.aust > a0 and a0 == 0:
		news("Budget crunch: the authority can't cover its bills, so it cuts bus and train service and puts off repairs until the books balance.")
	if st.aust == 0 and a0 > 0:
		news("Service cuts end as the budget balances again.")
	st.last = {"m": m, "fin": fin, "net": net}
	capital(fin)
	growth(m, net)
	immigration(m, net)
	v3Year(m)
	v4Year(m)
	v5Year()
	approval(m, life, fin)
	record(m, fin, net)
	v3Record()
	v4Record()
	agentsYear()
	checkAch()
	checkScn()
	st.splitSum = st.get("splitSum", 0.0) + st.pol.split
	st.splitN = st.get("splitN", 0) + 1
	if y % 10 == 0:
		decadeRecap()
	if life.champ:
		news("The %s win the championship! A million people pack downtown for the parade." % life.champ)
	if life.flood:
		news("A summer cloudburst floods the Don Valley Parkway and part of Union Station.")
	if y >= st.horizon:
		st.over = true


func record(m: Dictionary, fin: Dictionary, _net: Dictionary) -> void:
	var t = totals()
	var ev = evShare(st.year)
	var tev = .9 / (1 + exp(-(st.year - 2058 + st.get("evShift", 0.0) * .5) / 8.0))
	var co2: float = m.vkt / st.base.vkt * 60e9 * (.21 * (1 - ev) + .012 * ev) / 1e9 + 5 * (t.jobs / st.base.jobs) * (1 - tev)
	var hh = household(m, fin)
	st.hh = hh
	var eq = equity(m, fin)
	var dth = deaths(m)
	var hp = 0.0
	for i in N:
		hp += homePrice(i) * st.z[i].pop
	hp /= t.pop
	var crash: float = (dth * 10 + dth * 65 * .15) / (t.pop / 2.6) * 1e3
	var freight: float = m.delay / st.base.delay * 3.2
	var freight_reliability: float = float(st.get("v3", {}).get("fr", {}).get("reliability", 0.70))
	var freight_corridor: Dictionary = st.get("v3", {}).get("fr", {}).get("corridor", {})
	var gdp: float = st.get("gdp", GDP0)
	if gdp == 0: gdp = GDP0
	var cityT = []
	for c in CITIES:
		var zs = city_zones(c)
		var s = 0.0
		for i in zs:
			s += m.avgT[i]
		cityT.append(s / zs.size())
	var bikeKm = 0.0
	for z in st.z:
		bikeKm += z.bike
	var imm: float = st.get("immFlow", .115)
	if imm == 0: imm = .115
	st.hist.append({"y": st.year, "gdp": gdp, "gdpPC": gdp / t.pop * 1000, "imm": imm * 1000, "pop": t.pop, "jobs": t.jobs, "avgT": popAvg(m.avgT), "share": popAvg(m.share), "tti": popAvg(st.tti), "co2": co2, "farm": st.farmland, "debt": st.debt, "appr": st.approval,
		"rides": m.rides / st.base.rides * 720, "delayCost": m.delay / st.base.delay * 11 * (1 + (st.life.road if st.get("life") else 0.0)), "unmet": st.unmet, "crowd": st.crowd, "cityT": cityT, "own": fin.own, "free": fin.free, "act": popAvg(m.act), "ev": ev,
		"hhCost": hh.avg.total, "hhCar": hh.avg.car + hh.avg.fuel + hh.avg.park, "hhTransit": hh.avg.transit, "hhTax": hh.avg.tax, "hhHours": hh.avg.hours, "cars": hh.avg.cars, "deaths": dth, "injuries": dth * 65, "crashHH": crash, "homePrice": hp,
		"carFreeT": eq.tOnly, "carFreeCost": eq.carFree, "lowCarCost": eq.lowCar, "freightCost": freight, "freightReliability": freight_reliability,
		"cargoDelivered": float(freight_corridor.get("delivered", 0.0)), "cargoDemand": float(freight_corridor.get("demand", 0.0)),
		"cargoSource": float(freight_corridor.get("source_inventory", 0.0)), "cargoDestination": float(freight_corridor.get("destination_inventory", 0.0)),
		"cargoCapacity": float(freight_corridor.get("capacity", 0.0)), "cargoCongestion": float(freight_corridor.get("congestion", 0.0)),
		"cargoRevenue": float(freight_corridor.get("revenue", 0.0)), "cargoOpex": float(freight_corridor.get("opex", 0.0)),
		"cargoProfit": float(freight_corridor.get("profit", 0.0)), "cargoIndustrialGrowth": float(freight_corridor.get("industrial_growth", 0.0)),
		"cargoTrains": int(freight_corridor.get("trains", 0)), "tripRate": st.tripRate,
		"pearson": 46 * pow(t.pop / st.base.pop, 1.1) * (.93 if st.flags.hsr.has("pb") else 1.0) * (.97 if st.flags.hsr.has("kw") else 1.0),
		"wetland": st.farmland * .08 + (4.0 if st.proj.c_413.status == "open" else 0.0), "bikeKm": bikeKm, "leavers": st.get("leavers", 0.0), "reform": st.reform,
		"road": st.life.road if st.get("life") else 0.0, "transit": st.life.transit if st.get("life") else 0.0})


func decadeRecap() -> void:
	var h: Dictionary = st.hist[-1]
	var p: Dictionary = st.hist[maxi(0, st.hist.size() - 11)]
	news("Decade in review (%d–%d): population %sM → %sM, average commute %s → %s min, transit share %s%% → %s%%, household transport cost $%sk → $%sk, CO₂ %s → %s Mt." % [p.y, h.y, R.fixed_str(p.pop, 1), R.fixed_str(h.pop, 1), R.fixed_str(p.avgT, 0), R.fixed_str(h.avgT, 0), R.fixed_str(p.share * 100, 0), R.fixed_str(h.share * 100, 0), R.fixed_str(p.hhCost / 1000.0, 1), R.fixed_str(h.hhCost / 1000.0, 1), R.fixed_str(p.co2, 1), R.fixed_str(h.co2, 1)])
	st.alert = "Decade in review"


# ---------------------------------------------------------------- presets & local buy-in
func projCity(id: String) -> int:
	var l = LINE_BY_PROJ.get(id)
	var h = HW_BY_PROJ.get(id)
	var zs = []
	if l:
		zs = l.zs
	elif h:
		for s in h.seg:
			zs.append(s[0])
	if zs.is_empty():
		return -1
	var c = {}
	for z in zs:
		var ci: int = CITY_OF[z]
		c[ci] = c.get(ci, 0) + 1
	var keys = c.keys()
	keys.sort()  # JS lists integer keys in ascending order
	var entries = []
	for k in keys:
		entries.append([k, c[k]])
	entries = R.sort_by(entries, func(a, b): return b[1] - a[1])
	return entries[0][0]


func applyPreset(k: String) -> void:
	var p: Dictionary = PRESETS[k]
	for key in p.pol:
		st.pol[key] = p.pol[key]
	var dir = "t" if p.pol.split >= 60 else ("r" if p.pol.split <= 40 else null)
	var hold = {}
	if dir and not st.sandbox:
		var r = Rg([st.seed, "buyin", k, st.year])
		var sc = []
		for ci in CITIES.size():
			var s: Dictionary = st.city[ci]
			var v = voters(ci)
			var fit: float = (s.lean + v.transit + v.housing * .5 - s.nimby * .3) if dir == "t" else ((1 - s.lean) + v.roads + v.cost * .5)
			sc.append([ci, fit + (r.n() - .5) * .6])
		sc = R.sort_by(sc, func(a, b): return b[1] - a[1])
		var nIn = R.jround(CITIES.size() * (.62 + r.n() * .2))
		for idx in sc.size():
			var ci: int = sc[idx][0]
			var s: Dictionary = st.city[ci]
			if idx < nIn:
				s.lean = clamp_(s.lean + (.15 if dir == "t" else -.15), .05, .95)
				if dir == "t":
					s.upzone = true
				s.roadShare = R.fixed(clamp_(s.roadShare + (-.2 if dir == "t" else .2), 0, 1), 2)
			else:
				hold[ci] = true
				s.lean = clamp_(s.lean + (-.05 if dir == "t" else .05), .05, .95)
		var names = []
		for ci in hold:
			names.append(CITIES[ci].name)
		if names.size():
			news("Not everyone is on board: %s %s to back the \"%s\" plan and will keep doing things their own way." % [", ".join(PackedStringArray(names)), "refuse" if names.size() > 1 else "refuses", p.label])
		st.holdouts = hold.keys()
	var skipped = []
	for id in p.build:
		if st.proj[id].status != "proposed":
			continue
		var ci = projCity(id)
		if ci >= 0 and hold.has(ci) and PI[id].by != "prov":
			skipped.append(PI[id].name)
			continue
		startProject(id, "you")
	if skipped.size():
		news("Held up by local opposition: %s." % ", ".join(PackedStringArray(skipped)))
	news("You adopt the \"%s\" plan." % p.label)


# ---------------------------------------------------------------- federal levers, global economy
func fedApply(party: String) -> void:
	var fp: Dictionary = FED_POL[party]
	for k in fp:
		st.fed[k] = fp[k]


func compliance() -> float:
	if st.sandbox:
		return 1.0
	var sh = cityShares()
	var s = 0.0
	for ci in CITIES.size():
		s += sh[ci].p * (1.0 if st.city[ci].upzone else 1 - st.fed.get("hcond", 0.0) * .6)
	return s


func globalYear(y: int) -> void:
	var g: Dictionary = st.glob
	var r = Rg([st.seed, "glob", y])
	g.us = clamp_(g.us + (1 - g.us) * .35 + (r.n() - .5) * .04, .85, 1.15)
	g.oil = clamp_(g.oil + (1 - g.oil) * .3 + (r.n() - .5) * .18, .6, 2.2)
	g.rate = clamp_(g.rate + (.0275 - g.rate) * .25 + (r.n() - .5) * .008, .01, .09)
	g.cad = clamp_(g.cad + (.75 - g.cad) * .2 + (r.n() - .5) * .03, .62, .92)
	g.mat = clamp_(g.mat + (1 - g.mat) * .2 + (r.n() - .5) * .04, .85, 1.5)
	g.tariff = clamp_(g.tariff + (.05 - g.tariff) * .08, 0, .4)
	for e in st.gev.filter(func(e): return e.y == y):
		match e.t:
			"tariffUp":
				g.tariff = clamp_(g.tariff + .1, 0, .4); g.us -= .03
				news("Washington raises tariffs on Canadian goods. Factories in Brampton, Oshawa, Hamilton and Windsor-bound supply chains feel it first.")
			"tariffDn":
				g.tariff = maxf(0, g.tariff - .12); g.us += .02
				news("A new Canada–US trade deal cuts tariffs. Exporters across the 905 breathe again.")
			"rateUp":
				g.rate = minf(.09, g.rate + .02)
				news("The Bank of Canada hikes rates to %s%% to fight inflation. Borrowing and mortgages get pricier." % R.fixed_str(g.rate * 100, 2))
			"rateDn":
				g.rate = maxf(.01, g.rate - .015)
				news("The Bank of Canada cuts rates to %s%%. Housing starts pick up." % R.fixed_str(g.rate * 100, 2))
			"boom":
				g.us = minf(1.15, g.us + .06)
				news("A global tech and trade boom lifts demand for everything the region makes.")
			"supply":
				g.mat = minf(1.5, g.mat + .15)
				news("Global supply chains snarl again. Steel, cement and tunnel-boring parts cost more.")
	if st.fx.oil > 0: g.oil = maxf(g.oil, 1.5)
	if st.fx.rec > 0: g.us = minf(g.us, .93)


# ---------------------------------------------------------------- immigration, culture, voters
func initSocial() -> void:
	for i in N:
		var z: Dictionary = st.z[i]
		z.newc = z.pop * clamp_(.13 * HUB[ZD[i].id], .03, .25)
		z.culture = .3 + 2 * z.newc / z.pop
		z.prod = 1.0
	st.nf0 = []
	st.cul0 = []
	for z in st.z:
		st.nf0.append(z.newc / z.pop)
		st.cul0.append(z.culture)


func immW(m: Dictionary) -> Array:
	var w = []
	for i in N:
		var z: Dictionary = st.z[i]
		w.append(HUB[ZD[i].id] * maxf(.02, intCap(i) - z.intPop + z.green * .003) / maxf(.5, homePrice(i) / ZD[i].price) * sqrt(m.acc[i] / st.base.acc[i]))
	return w


func rebaseSocial(m: Dictionary) -> void:
	var w = immW(m)
	var W = R.asum(w)
	for i in N:
		var z: Dictionary = st.z[i]
		z.newc = minf(z.pop * .3, 1.15 * w[i] / W)
		z.culture = .3 + 2 * z.newc / z.pop
	st.nf0 = []
	st.cul0 = []
	for z in st.z:
		st.nf0.append(z.newc / z.pop)
		st.cul0.append(z.culture)


func immigration(m: Dictionary, net: Dictionary) -> void:
	var fx: Dictionary = st.fx
	var eI: float = st.get("eIdx", 1.0)
	if eI == 0: eI = 1.0
	var flow: float = .115 * st.fed.get("imm", 1.0) * ((1 + .3 * fx.immSign) if fx.imm > 0 else 1.0) * (.6 if st.get("demo") else 1.0) * clamp_(1 + (eI - 1) * 1.5, .6, 1.4)
	st.immFlow = flow
	var w = immW(m)
	var W = R.asum(w)
	for i in N:
		var z: Dictionary = st.z[i]
		z.newc = z.newc * .9 + flow * w[i] / W
		var nf: float = z.newc / z.pop
		z.culture = z.culture * .93 + .07 * (.3 + 2 * nf + .25 * tanh(net.RT[i] / 30.0))
	if Rg([st.seed, "cul", st.year]).n() < .35:
		var arr = []
		for i in N:
			arr.append([st.z[i].culture - st.cul0[i], i])
		arr = R.sort_by(arr, func(a, b): return b[0] - a[0])
		var i: int = arr[int(floor(Rg([st.seed, "cul2", st.year]).n() * 3))][1]
		var opts = ["a new night market draws crowds every summer weekend", "a food district of family restaurants turns a strip-mall stretch into a destination", "a community festival now fills the streets every August", "new community centres, places of worship and sports leagues open", "a cricket and soccer complex hosts regional finals", "small businesses fill empty storefronts along the main street"]
		news("In %s, %s. Evening and weekend trips rise." % [ZD[i].name, opts[int(floor(Rg([st.seed, "cul3", st.year]).n() * opts.size()))]])


func voters(ci: int) -> Dictionary:
	var zs = city_zones(CITIES[ci])
	var m: Dictionary = st.last.m
	var p = 0.0; var nf := 0.0; var pr := 0.0; var sh := 0.0; var car := 0.0
	for i in zs:
		var w: float = st.z[i].pop
		p += w
		nf += w * st.z[i].newc / st.z[i].pop
		pr += w * homePrice(i) / ZD[i].price
		sh += w * m.share[i]
		car += w * (1 - m.share[i] - m.act[i])
	nf /= p; pr /= p; sh /= p; car /= p
	var age: float = (st.year - 2026) / 100.0 * .3
	var cost: float = st.hh.avg.total / 15000.0 - 1 if st.get("hh") else 0.0
	var v = {"housing": .25 + 1.5 * nf + .6 * maxf(0, pr - 1), "transit": .2 + nf + sh, "cost": .25 + .5 * maxf(0, cost) + .5 * nf, "roads": .2 + .6 * car + age}
	var t = R.dsum(v)
	for k in v:
		v[k] /= t
	return v


# ---------------------------------------------------------------- regional economy
func economy(m: Dictionary) -> void:
	var g: Dictionary = st.glob
	var y: float = st.year
	var J = 0.0
	var JP = 0.0
	for i in N:
		var z: Dictionary = st.z[i]
		var id: String = ZD[i].id
		var agg = pow(m.lab[i] / st.base.lab[i], .06)
		var cong: float = 1 - .05 * maxf(0, st.tti[i] - ZD[i].tti)
		var cul: float = 1 + .08 * (z.culture - st.cul0[i])
		var trade: float = 1 + EXPO[id] * ((g.us - 1) * .7 - (g.tariff - .1) * .9 + (.74 - g.cad) * .4) + (((.75 - g.cad) * .25) if (id == "ni" or id == "tey") else 0.0)
		var cyc: float = (.97 if st.fx.rec > 0 else 1.0) * (1 - (g.oil - 1) * .03) * (.97 if st.shareShock < -1 else 1.0)
		var prod: float = z.get("prod", 1.0)
		if prod == 0: prod = 1.0
		z.prod = prod * .6 + agg * cong * cul * trade * cyc * v3prod(i) * .4
		J += z.jobs
		JP += z.jobs * z.prod
	st.eIdx = JP / J
	st.cityE = []
	for c in CITIES:
		var a = 0.0
		var b = 0.0
		for id in c.zones:
			var z: Dictionary = st.z[ZI[id]]
			a += z.jobs * z.prod
			b += z.jobs
		st.cityE.append(a / b)
	var tr = pow(1.009, y - 2026)
	st.gdpZ = []
	for z in st.z:
		st.gdpZ.append(GDP0 * z.jobs / st.base.jobs * z.prod * tr)
	st.gdp = R.asum(st.gdpZ)
	var farmLeft = clamp_(1 - st.farmland / 1800.0 - st.get("greenbelt", 0.0) / 3000.0, .3, 1)
	var heat: float = 1 - .002 * maxf(0, y - 2040) * (.5 if (st.get("fed") and st.fed.get("carbon", 0.0) > 50) else 1.0)
	st.sec = []
	for i in N:
		var sh: Array = SEC[ZD[i].id]
		var gz: float = st.gdpZ[i]
		var off: float = sh[0] * pow(st.last.m.lab[i] / st.base.lab[i] if st.get("last") else 1.0, .05) * ((1 / pow(maxf(1, st.crowd), .5)) if i == 0 else 1.0)
		var ind: float = sh[1] * (1 - .08 * maxf(0, st.tti[i] - ZD[i].tti)) * (1 + EXPO[ZD[i].id] * (st.glob.us - 1) * .5)
		var farm: float = sh[2] * farmLeft * heat
		var t = off + ind + farm
		st.sec.append([gz * off / t, gz * ind / t, gz * farm / t])
	st.secT = []
	for k in 3:
		var s = 0.0
		for v in st.sec:
			s += v[k]
		st.secT.append(s)


# ---------------------------------------------------------------- residents
func zname(i: int) -> String:
	return ZD[i].name.split(",")[0]


func pickW(r: JS.Rng, ws: Array) -> int:
	var t = R.asum(ws)
	var x = r.n() * t
	for i in ws.size():
		x -= ws[i]
		if x <= 0:
			return i
	return ws.size() - 1


func newAgent(r: JS.Rng, opt: Dictionary = {}) -> Dictionary:
	var h: int
	if opt.get("h") != null:
		h = opt.h
	else:
		var ws = []
		for z in st.z:
			ws.append(z.pop)
		h = pickW(r, ws)
	var age: int = opt.age if opt.get("age") else 20 + int(floor(r.n() * 58))
	var w = null
	if not (age >= 67 and r.n() < .85):
		var ws = []
		for j in N:
			ws.append(st.z[j].jobs * exp(-DIST[h][j] / 14.0) * (2.0 if h == j else 1.0))
		w = pickW(r, ws)
	var a = {"id": st.agN, "n": FN[int(floor(r.n() * FN.size()))] + " " + LN[int(floor(r.n() * LN.size()))], "age": age, "h": h, "w": w, "kids": age > 28 and age < 55 and r.n() < .45,
		"t": {"car": r.n(), "green": r.n(), "thrift": r.n(), "habit": .3 + r.n() * .7, "odd": r.n()}, "bad": {"car": 0, "transit": 0}, "mode": "car", "cars": 0, "log": [], "since": st.year, "newc": JS.truthy(opt.get("newc", false)), "bk0": st.z[h].bike, "ev": false}
	st.agN += 1
	a.mode = "none" if w == null else agentChoose(a, true)
	a.cars = (2 if a.kids else 1) if a.mode == "car" else (1 if a.t.car > .6 else 0)
	return a


func initAgents() -> void:
	st.agN = 0
	var r = Rg([st.seed, "agents"])
	st.agents = []
	for k in 260:
		st.agents.append(newAgent(r))


func agentTimes(a: Dictionary):
	var m: Dictionary = st.last.m
	if a.w == null:
		return null
	var i: int = a.h
	var j: int = a.w
	return {"ct": m.ct[i][j], "tt": m.tt[i][j], "d": ZD[i].intra * .6 if i == j else DIST[i][j]}


func agentChoose(a: Dictionary, init := false) -> String:
	var T_ = agentTimes(a)
	if not T_:
		return "none"
	if a.mode == "wfh" and not init:
		return "wfh"
	var m: Dictionary = st.last.m
	var i: int = a.h
	var j: int = a.w
	var sp: float = m.sp[i][j]
	var ac: float = m.ac[i][j]
	if not a.get("e"):
		var rr = Rg([st.seed, "eps", a.id])
		var gum = func() -> float: return -log(-log(minf(.999, maxf(.001, rr.n()))))
		a.e = {"car": gum.call(), "transit": gum.call(), "walk": gum.call(), "bike": gum.call()}
	var wf: float = .75 if T_.d < 2.5 else (.45 if T_.d < 5 else .1)
	var bk: float = tanh((st.z[i].bike - a.bk0) / 250.0) * .6
	var U = {"car": log(maxf(1e-4, (1 - sp) * (1 - ac))) + (a.t.car - .5) * 1.4 + (.4 if a.kids else 0.0) - a.bad.car * .8 + (.25 if a.cars > 0 else -.35) + a.e.car,
		"transit": log(maxf(1e-4, sp * (1 - ac))) + (a.t.green - .5) * .7 - a.bad.transit * .9 + (.35 if a.newc else 0.0) + a.e.transit,
		"walk": log(maxf(1e-5, ac * wf)) + (a.t.green - .5) * .4 + a.e.walk,
		"bike": log(maxf(1e-5, ac * (1 - wf))) + (a.t.green - .5) * .6 + bk - (.8 if a.age > 62 else 0.0) + a.e.bike}
	var best = "car"
	var bu = -1e9
	for k in U:
		if U[k] > bu:
			bu = U[k]
			best = k
	if not init and U.has(a.mode) and U[a.mode] > bu - a.t.habit * .8:
		return a.mode
	return best


func say(a: Dictionary, txt: String, big := false) -> void:
	a.log.push_front({"y": st.year, "txt": txt})
	if a.log.size() > 6:
		a.log.resize(6)
	st.stories.append({"a": a.id, "n": a.n, "age": a.age, "z": zname(a.h), "txt": txt, "big": big})


func agentsYear() -> void:
	var r = Rg([st.seed, "agy", st.year])
	st.stories = []
	var opened = []
	for id in st.get("justOpened", []):
		var l = LINE_BY_PROJ.get(id)
		if l and l.get("zs"):
			opened.append({"id": id, "l": l, "told": 0})
	var strike = false
	for k in mini(30, st.news.size()):
		var n: Dictionary = st.news[k]
		if n.y == st.year and "strike" in n.txt:
			strike = true
			break
	for a in st.agents:
		a.age += 1
		a.bad.car = maxi(0, a.bad.car - 1)
		a.bad.transit = maxi(0, a.bad.transit - 1)
		var T_ = agentTimes(a)
		var tti: float = st.tti[a.h]
		var x = r.n()
		var ev = false
		var old: String = a.mode
		if a.w != null and a.age >= 65 and x < .25:
			a.w = null
			a.mode = "none"
			if a.cars > 1:
				a.cars = 1
			say(a, "Retired! Sold the second car and got a seniors' Presto card.")
			continue
		if a.mode == "transit" and (st.crowd > 1.05 or strike) and x < .07:
			a.bad.transit = 3
			if a.cars == 0:
				a.cars = 1
			a.mode = "car"
			say(a, "The strike was the last straw. Bought a used Corolla." if strike else "Stuck between stations for 40 minutes, again. I bought a car. %s" % ("I named it \"Never Again\"." if a.t.odd > .7 else ""), true)
			ev = true
		elif a.mode == "car" and tti > 1.45 and x < .06:
			a.bad.car = 3
			a.mode = "transit"
			say(a, "I spent %d hours in traffic last year. I take the train now and read books." % R.jround(T_.ct * 2 * 230 / 60.0), true)
			ev = true
		elif a.mode != "bike" and T_ and T_.d < 12 and st.z[a.h].bike > a.bk0 + 150 and a.age < 58 and x < .06:
			a.mode = "bike"
			a.bk0 = st.z[a.h].bike
			say(a, "The new bike lane on my street changed everything. The e-bike paid for itself in a year.", true)
			ev = true
		elif not a.kids and a.age >= 26 and a.age <= 40 and x < .07:
			a.kids = true
			if a.t.car > .3 and a.cars == 0:
				a.cars = 1
				if a.mode != "wfh" and a.mode != "none":
					a.mode = "car"
			say(a, "Daycare drop-off, groceries, hockey practice... we got a minivan." if a.cars else "New baby! We're figuring out the stroller on the streetcar.")
			ev = true
		elif a.t.thrift > .6 and a.age < 70 and homePrice(a.h) > ZD[a.h].price * 1.2 and x < .06 and _any_cheaper(a.h):
			var hpa = homePrice(a.h)
			var opts = []
			for i in N:
				var hp = homePrice(i)
				if hp < hpa * .85:
					opts.append([hp, i])
			opts = R.sort_by(opts, func(p, q): return p[0] - q[0])
			var cheap: int = opts[int(floor(r.n() * mini(3, opts.size())))][1]
			var from = zname(a.h)
			var rural: bool = ZD[cheap].pop < ZD[a.h].pop
			a.h = cheap
			a.mode = agentChoose(a, true)
			say(a, ("We sold our place in %s and moved to %s. Longer commute, but a real backyard." % [from, zname(cheap)]) if rural else ("Prices in %s got silly. We found a cheaper place in %s." % [from, zname(cheap)]), true)
			ev = true
		elif T_ and a.mode != "wfh" and minf(T_.ct, T_.tt) > 60 and x < .08:
			var from = zname(a.h)
			a.h = a.w
			a.mode = agentChoose(a, true)
			say(a, "Moved from %s to be near work in %s. Got ten hours a week of my life back." % [from, zname(a.w)])
			ev = true
		elif a.mode == "car" and x < .004 * st.hist[-1].deaths / 200.0:
			if a.t.car < .5:
				a.cars = 0
				a.mode = agentChoose(a, true)
				say(a, "After the crash I sold the car. Turns out I don't miss it.", true)
			else:
				say(a, "Rear-ended on the 401. Insurance went up again.")
			ev = true
		elif a.w != null and a.mode != "wfh" and st.remote < 1 and x < .04:
			a.mode = "wfh"
			say(a, "My office is my kitchen table now. I go in on Tuesdays.")
			ev = true
		elif a.mode == "wfh" and st.remote >= 1 and x < .12:
			var tmp: Dictionary = a.duplicate()
			tmp.mode = "car"
			a.mode = agentChoose(tmp, true)
			say(a, "Back to the office five days a week. I miss my sweatpants.")
			ev = true
		if not ev:
			var o = null
			for oo in opened:
				if not oo.told and (oo.l.zs.has(a.h) or (a.w != null and oo.l.zs.has(a.w))):
					o = oo
					break
			if o and r.n() < .4:
				o.told = 1
				a.mode = "transit" if a.w != null else a.mode
				a.bad.transit = 0
				say(a, "Rode the %s on opening day with my grandma. She cried. %s" % [PI[o.id].name, "It's my commute now." if a.w != null else ""], true)
				ev = true
		if not ev and a.mode == "walk" and a.h < 2 and r.n() < .03:
			say(a, "Got a jaywalking ticket crossing Spadina. The light takes forever.")
			ev = true
		if not ev and a.mode == "car" and not a.ev and r.n() < evShare(st.year) * .12:
			a.ev = true
			say(a, "Bought an EV. Charging for $8 a week feels illegal.")
			ev = true
		if not ev and a.t.odd > .9 and r.n() < .05:
			var q = ["commute by canoe on the Humber every summer", "rollerblade the Martin Goodman Trail to work, even in October", "drive to the subway, then ride it exactly one stop", "ride the 501 Queen end to end on Sundays, just for fun", "walk 12 km to work to train for the Toronto Marathon", "take the UP Express \"for the Wi-Fi\" though they live nowhere near it", "still drive even with a station next door: \"it's my thinking time\""]
			say(a, "Neighbours say they " + q[int(floor(r.n() * q.size()))] + ".")
			ev = true
		if not ev and a.t.car > .85 and st.z[a.h].bike > a.bk0 + 250 and r.n() < .08:
			a.bk0 = st.z[a.h].bike
			say(a, "Spoke at council against the new bike lane. Lost. Honestly, traffic isn't worse.")
			ev = true
		if not ev and a.w != null:
			var nm = agentChoose(a)
			if nm != a.mode:
				a.mode = nm
				if nm == "car" and a.cars == 0:
					a.cars = 1
		if a.mode != old and a.mode != "car" and a.cars > 1 and a.t.thrift > .5:
			a.cars -= 1
	# ageing out and newcomers
	st.agents = st.agents.filter(func(a): return not (a.age > 80 and r.n() < .3))
	var work = 0
	for a in st.agents:
		if a.age < 65:
			work += 1
	while float(work) / st.agents.size() < .74 and st.agents.size() > 50:
		var kx = 0
		for ix in st.agents.size():
			if st.agents[ix].age > st.agents[kx].age:
				kx = ix
		st.agents.remove_at(kx)
		st.agents.append(newAgent(r, {"age": 20 + int(floor(r.n() * 12))}))
		work += 1
	var nNew = R.jround(260 * st.get("immFlow", .1) / totals().pop * 1.6 + (260 - st.agents.size()) * .5)
	for k in nNew:
		var nc = r.n() < .7
		var a = newAgent(r, {"newc": nc, "age": 22 + int(floor(r.n() * 18))})
		st.agents.append(a)
		if a.newc and k < 2:
			var trm: bool = a.mode == "transit" or a.mode == "walk"
			say(a, "Landed at Pearson in March. %s in %s. %s" % ["Took the UP Express and two buses to my cousin's place" if trm else "Moved in with family", zname(a.h), "I know the bus map by heart now." if trm else "Already looking for my own place."], true)
	while st.agents.size() > 300:
		st.agents.pop_front()
	# citizen voices
	var big: Array = st.stories.filter(func(s): return s.big)
	var pool: Array = big if big.size() >= 3 else st.stories
	for k in mini(3, pool.size()):
		var s: Dictionary = pool[int(floor(r.n() * pool.size()))]
		if s.get("used"):
			continue
		s.used = 1
		news("“%s” · %s, %d, %s" % [s.txt, s.n, s.age, s.z])


func _any_cheaper(h: int) -> bool:
	var hp = homePrice(h)
	for i in N:
		if homePrice(i) < hp * .85:
			return true
	return false


func agentMix() -> Dictionary:
	var c = {"car": 0.0, "transit": 0.0, "walk": 0.0, "bike": 0.0, "wfh": 0.0}
	var n = 0
	for a in st.agents:
		if a.mode == "none":
			continue
		c[a.mode] += 1
		n += 1
	for k in c:
		c[k] = c[k] / n if n else 0.0
	return c


# ---------------------------------------------------------------- moments, achievements, scenarios
func moments(y: int) -> void:
	var r = Rg([st.seed, "mom", y])
	var n = 1 if r.n() < .5 else 2
	for k in n:
		var mo: Array = MOMENTS[int(floor(r.n() * MOMENTS.size()))]
		news(Region.f("{core_city} moment: ") + mo[0])
		st.buzz += mo[1] * .5
		st.shareShock += mo[2]


const ACH := [
	["shovel", "First shovel", "Start a project yourself"],
	["ribbon5", "Ribbon cutter", "Open 5 projects"],
	["ontime", "On time for once", "Open a project on or before its official date"],
	["ol", "Ontario Line rider", "The Ontario Line opens"],
	["alto", "High-speed", "Alto reaches Toronto"],
	["share30", "Transit town", "Transit share reaches 30%"],
	["grid", "Gridlock", "Rush-hour delay hits +60%"],
	["bike", "Bike city", "Add 1,000 km of bike lanes"],
	["co2", "Clean air", "Transport CO₂ under 5 Mt"],
	["debt0", "Debt-free", "No authority debt after 2040"],
	["m15", "15 million", "Population reaches 15 million"],
	["shrink", "Shrinking", "Population falls in a year"],
	["toll", "Toll pioneer", "Charge a road toll or cordon fee"],
	["loved", "Beloved", "Approval above 75%"],
	["hated", "Everyone's a critic", "Approval below 25%"],
	["boom", "Boomtown", "GDP per person up 50%"],
	["century", "Century", "Play to 2126"],
]


func achTest(id: String, h: Dictionary) -> bool:
	match id:
		"shovel":
			for k in st.proj:
				if st.proj[k].by == "you": return true
			return false
		"ribbon5":
			var n = 0
			for k in st.proj:
				if st.proj[k].get("opened"): n += 1
			return n >= 5
		"ontime":
			for k in st.proj:
				var s: Dictionary = st.proj[k]
				if s.get("official") and s.get("opened") and s.opened <= s.official: return true
			return false
		"ol": return st.proj.c_ol.status == "open"
		"alto": return st.proj.f_alto2.status == "open"
		"share30": return h.share >= .3
		"grid": return h.tti >= 1.6
		"bike": return h.bikeKm - st.hist[0].bikeKm >= 1000
		"co2": return h.co2 < 5
		"debt0": return h.y > 2040 and h.debt < .01
		"m15": return h.pop >= 15
		"shrink": return st.hist.size() > 1 and h.pop < st.hist[-2].pop
		"toll": return (st.pol.toll > 0 and not st.prov.bans.get("toll")) or (st.pol.cordon > 0 and not st.prov.bans.get("cordon"))
		"loved": return h.appr > 75
		"hated": return h.appr < 25
		"boom": return h.get("gdpPC") and st.hist[0].get("gdpPC") and h.gdpPC >= st.hist[0].gdpPC * 1.5
		"century": return h.y >= 2126
	return false


func checkAch() -> void:
	var h: Dictionary = st.hist[-1]
	for a in ACH:
		if st.ach.has(a[0]):
			continue
		if achTest(a[0], h):
			st.ach[a[0]] = st.year
			st.toasts.append({"k": "ach", "t": a[1], "d": a[2]})
			news("Achievement unlocked: %s (%s)." % [a[1], a[2].to_lower()])


const SCN := {
	"free": {"label": "Free play", "desc": "No goal. See where your choices lead."},
	"netzero": {"label": "Clean air by 2050", "desc": "Get transport CO₂ under 4 Mt a year by 2050.", "by": 2050},
	"afford": {"label": "Affordable getting around", "desc": "Average household transport cost under $13,000 by 2060.", "by": 2060},
	"carfree": {"label": "Car-light Toronto", "desc": "Over 55% of trips in the City of Toronto by transit, foot or bike by 2076.", "by": 2076},
	"boom": {"label": "Golden Horseshoe boom", "desc": "17 million people by 2076 with average homes under $1.3M.", "by": 2076},
	"frugal": {"label": "Frugal chair", "desc": "Keep debt under $25B every year, and by 2076 commutes no longer than today.", "by": 2076},
}


func torontoGreen() -> float:
	var m: Dictionary = st.last.m
	var p = 0.0
	var s = 0.0
	for i in city_zones(CITIES[0]):
		p += st.z[i].pop
		s += st.z[i].pop * (m.share[i] + m.act[i])
	return s / p


func scnTest(k: String, h: Dictionary) -> bool:
	match k:
		"netzero": return h.co2 < 4
		"afford": return h.hhCost < 13000
		"carfree": return torontoGreen() >= .55
		"boom": return h.pop >= 17 and h.homePrice < 1.3
		"frugal": return not st.get("scnFail") and h.avgT <= st.hist[0].avgT
	return false


func scnProg(k: String, h: Dictionary) -> float:
	var h0: Dictionary = st.hist[0]
	match k:
		"netzero": return clamp_((h0.co2 - h.co2) / (h0.co2 - 4), 0, 1)
		"afford": return clamp_((h0.hhCost - h.hhCost) / (h0.hhCost - 13000), 0, 1)
		"carfree": return clamp_((torontoGreen() - .3) / .25, 0, 1)
		"boom": return clamp_((h.pop - h0.pop) / (17 - h0.pop), 0, 1) * (1.0 if h.homePrice < 1.3 else .5)
		"frugal": return 0.0 if st.get("scnFail") else clamp_(1 - (h.avgT - h0.avgT) / 5.0, 0, 1)
	return 0.0


func checkScn() -> void:
	var k: String = st.get("scn", "free")
	var S: Dictionary = SCN[k]
	if k == "free" or st.get("scnDone"):
		return
	var h: Dictionary = st.hist[-1]
	if k == "frugal" and h.debt > 25:
		st.scnFail = true
	if scnTest(k, h) and not st.get("scnFail") and h.y <= S.by:
		st.scnDone = "won"
		news("Scenario complete: %s! You did it in %d." % [S.label, h.y])
		st.toasts.append({"k": "scn", "t": "Scenario complete", "d": S.label})
	elif h.y >= S.by or st.get("scnFail"):
		st.scnDone = "lost"
		news("Scenario missed: %s. The game carries on." % S.label)


func applyWhatIf(k: String) -> void:
	var W = WHATIF.get(k)
	if not W or k == "today":
		return
	for id in W.get("open", []):
		var s = st.proj.get(id)
		if not s:
			continue
		openProject(PI[id], 2026)
		s.opened = null
		s.official = null
		s.hist = true
	if W.get("flag") == "u407":
		st.flags.u407 = 1.0
	st.alert = null
	st.justOpened = []
	st.news = st.news.filter(func(n): return not ("opens" in n.txt))
	news("What if: %s" % W.desc)
