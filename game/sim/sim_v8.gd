extends "res://sim/sim_v7.gd"
## v8 layer: what you changed.
##
## 1. The do-nothing forecast. The same game (seed, region, role, starting point) is played
##    again by a hidden copy that never touches a lever, funds nothing and takes the advisors'
##    default on every decision. Same weather, elections, recessions. The difference between
##    your game and that copy is what YOU changed: impact().
## 2. Career rules 2 (new career games only; older saves keep the goals they started with):
##    goals and score are measured against the do-nothing forecast instead of against 2026,
##    so sitting still no longer scores like governing.
##
## Nothing here runs in a game without a role (the browser-parity runs), and the copy never
## feeds back into your game, so the simulation itself is unchanged.

const BASE_KEYS := ["y", "pop", "jobs", "avgT", "share", "tti", "co2", "farm", "debt", "appr", "rides", "delayCost", "act", "ev", "hhCost", "homePrice", "deaths", "carFreeT",
	"freightCost", "bikeKm", "gdp", "imm", "hhCar", "hhTransit", "hhTax", "hhHours", "cars", "carFreeCost", "lowCarCost", "crashHH", "unmet", "leavers", "wetland", "pearson",
	"polDeaths", "actLives", "displaced", "crowd"]

var _shadow = null          # the hidden do-nothing game (never saved; rebuilt from the seed)
var _shadow_key := ""
var _shadow_recs: Array = []


func _v8() -> Dictionary:
	if not (st.get("v8") is Dictionary):
		st.v8 = {"rules": 1}
	return st.v8


## 1 = goals against 2026 (games started before this layer), 2 = goals against the forecast.
func rules() -> int:
	var V = st.get("v8")
	return int(V.get("rules", 1)) if V is Dictionary else 1


func is_shadow() -> bool:
	return JS.truthy(role().get("shadow", false))


func newGame(seed: int, horizon: int, opt: Dictionary = {}) -> void:
	super(seed, horizon, opt)
	if is_shadow():
		return
	st.v8 = {"rules": 2 if stakes() else 1}


## Your own approval. Before the first year has run, a premier or mayor has no rating of
## their own yet, so the region's stands in.
func my_appr() -> float:
	match role_kind():
		"premier": return float(st.prov.get("appr", st.approval))
		"mayor": return float(st.city[role_city()].get("appr", st.approval))
	return float(st.approval)


# ================================================================ the do-nothing forecast
func _base_key() -> String:
	var r: Dictionary = role()
	return "%s|%d|%d|%s|%s|%s|%d|%s" % [Region.id, int(st.seed), int(st.horizon), str(st.get("scn", "free")), str(st.get("whatIf", "today")), role_kind(), role_city(), str(JS.truthy(r.get("stakes", false)))]


func _shadow_rec(sh) -> Dictionary:
	var h: Dictionary = sh.st.hist[-1]
	var o := {}
	for k in BASE_KEYS:
		if h.has(k):
			o[k] = h[k]
	o.my = sh.my_share()
	o.myAppr = sh.my_appr()
	return o


## The do-nothing forecast for one year (default: this year). {} when there is none
## (the copy itself, or a year outside the game).
func handsoff(y := -1) -> Dictionary:
	if st.is_empty() or is_shadow():
		return {}
	if y < 0:
		y = int(st.year)
	y = mini(y, int(st.horizon))
	var idx: int = y - 2026
	if idx < 0:
		return {}
	var V := _v8()
	var key := _base_key()
	if V.get("bkey") != key or not (V.get("base") is Array):
		V.bkey = key
		V.base = []
	var base: Array = V.base
	if base.size() > idx:
		return base[idx]
	if _shadow == null or _shadow_key != key:
		_shadow = get_script().new()
		var r: Dictionary = {"kind": role_kind(), "stakes": stakes(), "shadow": true}
		if role_city() >= 0:
			r.city = role_city()
		_shadow.newGame(int(st.seed), int(st.horizon), {"scn": st.get("scn", "free"), "wi": st.get("whatIf", "today"), "role": r})
		_shadow_key = key
		_shadow_recs = [_shadow_rec(_shadow)]
	while int(_shadow.st.year) < y and not _shadow.st.over:
		_shadow.step()
		# decisions are taken at once, as a player would, on the advisors' default
		var v5 = _shadow.st.get("v5")
		if v5 and v5.ev:
			_shadow.resolveEv(int(v5.ev.def), true)
		_shadow_recs.append(_shadow_rec(_shadow))
	while base.size() < _shadow_recs.size():
		base.append(_shadow_recs[base.size()])
	return base[mini(idx, base.size() - 1)]


## What you changed: this year's numbers minus the do-nothing forecast for the same year.
## {"ok": false} when there is no forecast.
func impact() -> Dictionary:
	var b := handsoff()
	if b.is_empty() or st.hist.is_empty():
		return {"ok": false}
	var h: Dictionary = st.hist[-1]
	var o := {"ok": true, "base": b, "my": my_share() - float(b.my), "myAppr": my_appr() - float(b.myAppr)}
	for k in ["share", "avgT", "tti", "co2", "appr", "debt", "rides", "hhCost", "act", "deaths", "pop", "bikeKm", "delayCost"]:
		o[k] = float(h.get(k, 0.0)) - float(b.get(k, 0.0))
	return o


func step() -> void:
	super()
	# the forecast runs to the end even where a do-nothing chief would have been let go
	if is_shadow() and st.over and int(st.year) < int(st.horizon):
		st.over = false
		st.erase("overWhy")


# ================================================================ career rules 2: goals and score
const GOAL_SHARE := .03      # transit share above the forecast
const GOAL_TTI := .03        # rush-hour delay below the forecast (3 points)


func goals() -> Array:
	if rules() < 2:
		return super()
	var I := impact()
	if not I.ok:
		return super()
	var by: int = st.horizon
	var k := role_kind()
	var b: Dictionary = I.base
	var out = []
	out.append({"id": "riders", "text": "Get transit's share of trips%s %d points above the do-nothing forecast by %d" % [" in your city" if k == "mayor" else "", roundi(GOAL_SHARE * 100), by],
		"now": "%s pts (%s%%, forecast %s%%)" % [_signed(I.my * 100, 1), JS.fixed_str(my_share() * 100, 1), JS.fixed_str(float(b.my) * 100, 1)], "p": clampf(I.my / GOAL_SHARE, 0, 1)})
	out.append({"id": "traffic", "text": "Get rush-hour delay %d points below the do-nothing forecast by %d" % [roundi(GOAL_TTI * 100), by],
		"now": "%s pts (+%d%%, forecast +%d%%)" % [_signed(I.tti * 100, 1), roundi((float(st.hist[-1].tti) - 1) * 100), roundi((float(b.tti) - 1) * 100)], "p": clampf(-I.tti / GOAL_TTI, 0, 1)})
	if k == "chief":
		out.append({"id": "money", "text": "Keep the authority's debt under $25B", "now": "$%sB" % JS.fixed_str(st.debt, 1), "p": 1.0 if st.debt < 25 else 0.0})
	else:
		out.append({"id": "votes", "text": "Stay above 50%% approval", "now": "%d%%" % roundi(my_appr()), "p": clampf((my_appr() - 40.0) / 10.0, 0, 1)})
	for g in out:
		g.met = g.p >= 1.0
	return out


## One number out of 1000. Rules 2: riders 300 and traffic 200 are what you changed against
## the forecast (doing nothing earns 100 and 70); money and approval are 250 each as before.
func score() -> Dictionary:
	if rules() < 2:
		return super()
	var I := impact()
	if not I.ok:
		return super()
	var riders := clampf(100.0 + 4000.0 * float(I.my), 0, 300)
	var traffic := clampf(70.0 - 2600.0 * float(I.tti), 0, 200)
	var money := clampf(1.0 - float(st.debt) / BROKE_DEBT, 0, 1) * 250
	var votes := clampf((my_appr() - 30.0) / 40.0, 0, 1) * 250
	return {"total": roundi(riders + traffic + money + votes), "riders": roundi(riders), "traffic": roundi(traffic), "commute": roundi(traffic), "money": roundi(money), "votes": roundi(votes)}


func _signed(v: float, dec: int) -> String:
	var s := JS.fixed_str(absf(v), dec)
	if float(s) == 0.0:
		return s
	return ("+" if v > 0 else "−") + s
