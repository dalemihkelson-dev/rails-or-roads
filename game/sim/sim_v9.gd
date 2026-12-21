extends "res://sim/sim_v8.gd"
## v9 layer: funding deals (career rules 2 only, see sim_v8.gd).
## Other governments and groups offer the authority money for a promise or a result. Money
## arrives through the same one-off grant channel the core model already has (st.fx.grantT /
## grantR), so the yearly budget code is untouched. Games without a role, older saves and the
## do-nothing forecast never see a deal.


var _in_step := false

func newGame(seed: int, horizon: int, opt: Dictionary = {}) -> void:
	super(seed, horizon, opt)
	if _deals_on():
		_deals()


func step() -> void:
	if not _deals_on():
		super()
		return
	_deals_pay()
	_in_step = true
	super()
	_in_step = false
	_deals_year()


## Remember which projects the player started by hand (a premier can fund from the
## agency's budget, where the agency's own planners start projects too).
func startProject(id: String, by: String) -> void:
	var was: String = str(st.proj[id].status) if st.proj.has(id) else ""
	super(id, by)
	if not _in_step and _deals_on() and was == "proposed" and st.proj[id].status != "proposed":
		st.proj[id].me = true


# ================================================================ funding deals
const DEAL_SLOTS := 2          # deals you can hold at once
const DEAL_FIRST := 2027
const DEAL_EVERY := 1          # an offer can come every year while you have a free hand
const DEAL_REST := 6           # years before the same deal is offered again
const DEAL_CLAWBACK := .5      # share of the money paid back (as debt) when a result is missed

## id, icon, who (a region name key, or plain words), title, kind, years, $B a year, where the money goes.
## kind: "result" = judged once at the deadline against the do-nothing forecast, money comes
## every year and half is clawed back on a miss; "pledge" = money every year while you keep
## your word, it stops the year you break it; "start" = start a project in a city, it pays a share.
const DEALS := [
	["riders", "🚆", "{nation}", "Ridership compact", "result", 4, .8, "t"],
	["traffic", "🚗", "{state}", "Congestion compact", "result", 4, .8, "flex"],
	["air", "🌿", "{nation}", "Clean air fund", "result", 4, .6, "t"],
	["bike", "🚲", "the region's mayors", "Safe streets fund", "result", 3, .5, "t"],
	["fare", "🎟️", "the riders' alliance", "Fare freeze", "pledge", 4, .5, "t"],
	["price", "🏢", "the board of trade", "No new charges on drivers", "pledge", 4, .8, "flex"],
	["service", "🚉", "{state}", "Frequent trains", "pledge", 4, .6, "t"],
	["city", "🏙️", "", "City co-funding", "start", 2, 0.0, "t"],
]
const DEAL_RIDERS := .008      # transit share above the forecast
const DEAL_TRAFFIC := .012     # rush-hour delay below the forecast
const DEAL_AIR := .015         # CO2 below the forecast, as a share of it
const DEAL_BIKE := 120.0       # km of bike lanes more than the forecast
const DEAL_SERVICE := 120.0    # commuter train frequency, % of 2026
const DEAL_CITY_SHARE := .4    # of the project's budget
const PRICE_KEYS := ["fuel", "toll", "cordon", "park", "reg"]


func dealById(id: String) -> Array:
	for d in DEALS:
		if d[0] == id:
			return d
	return []


## Deals exist in rules-2 career games where you run the regional authority's money.
func _deals_on() -> bool:
	return rules() == 2 and stakes() and role_kind() != "mayor" and not is_shadow()


func _deals() -> Dictionary:
	var V := _v8()
	if not (V.get("deals") is Dictionary):
		V.deals = {"offer": null, "active": [], "done": [], "seen": {}, "inpots": {"t": 0.0, "r": 0.0}, "kept": 0, "broken": 0}
	return V.deals


## The offer on the table, or null.
func deal_offer():
	return _deals().offer if _deals_on() else null


func deals_active() -> Array:
	return _deals().active if _deals_on() else []


func deals_done() -> Array:
	return _deals().done if _deals_on() else []


## Who is offering, in the region's own words.
func deal_who(d: Dictionary) -> String:
	if d.id == "city":
		return CITIES[int(d.ctx.city)].name
	return Region.f(str(dealById(d.id)[2]))


## deal_who with a capital first letter, for the start of a sentence.
func deal_Who(d: Dictionary) -> String:
	var w := deal_who(d)
	return w.substr(0, 1).to_upper() + w.substr(1)


func deal_title(d: Dictionary) -> String:
	var t: Array = dealById(d.id)
	return "%s %s" % [t[1], t[3]]


## What they ask, in one sentence.
func deal_ask(d: Dictionary) -> String:
	var c: Dictionary = d.ctx
	var by: int = int(d.by)
	match d.id:
		"riders": return "Get transit's share of trips to %s points above the do-nothing forecast by %d (%s more than today)." % [JS.fixed_str((float(c.from) + DEAL_RIDERS) * 100, 1), by, JS.fixed_str(DEAL_RIDERS * 100, 1)]
		"traffic": return "Get rush-hour delay to %s points below the do-nothing forecast by %d (%s more than today)." % [JS.fixed_str((DEAL_TRAFFIC - float(c.from)) * 100, 1), by, JS.fixed_str(DEAL_TRAFFIC * 100, 1)]
		"air": return "Get transport CO₂ to %s%% below the do-nothing forecast by %d (%s more than today)." % [JS.fixed_str((DEAL_AIR - float(c.from)) * 100, 1), by, JS.fixed_str(DEAL_AIR * 100, 1)]
		"bike": return "Build %d km more bike lanes and sidewalks than the do-nothing forecast would by %d." % [roundi(DEAL_BIKE), by]
		"fare": return "Keep the base fare at $%s or less until %d." % [JS.fixed_str(float(c.fare), 2), by]
		"price": return "No increase in the fuel tax, tolls, the congestion charge, the parking levy or the registration tax until %d." % by
		"service": return Region.f("Run {commuter_trains}s at %d%% of 2026 service or more until %d.") % [roundi(float(c.go)), by]
		"city": return "Start building a transit project in %s by %d." % [CITIES[int(c.city)].name.replace("City of ", ""), by]
	return ""


## What you get, in one sentence.
func deal_gives(d: Dictionary) -> String:
	var t: Array = dealById(d.id)
	var side: String = {"t": "for transit", "r": "for roads", "flex": "split between transit and roads like your own capital"}[t[7]]
	match str(t[4]):
		"result": return "%s a year %s, until %d. Miss the target and half of it comes back out of your budget as debt." % [B(float(d.pay)), side, int(d.by)]
		"pledge": return "%s a year %s, while you keep your word. Break it and the money stops." % [B(float(d.pay)), side]
		"start": return "The city pays %d%% of that project's budget, spread over the years it takes to build." % roundi(DEAL_CITY_SHARE * 100)
	return ""


## Where a held deal stands right now: {"ok", "text"}. For a pledge, ok=false means it would
## break at the next year-end; for a result it means the target is not met yet.
func deal_status(d: Dictionary) -> Dictionary:
	var c: Dictionary = d.ctx
	var p: Dictionary = st.pol
	var I := impact()
	match d.id:
		"riders":
			var v: float = _deal_value("riders")
			var want: float = float(c.from) + DEAL_RIDERS
			return {"ok": v >= want - 1e-9, "text": "now %s pts, target %s" % [_signed(v * 100, 2), _signed(want * 100, 1)]}
		"traffic":
			var v: float = _deal_value("traffic")
			var want: float = float(c.from) - DEAL_TRAFFIC
			return {"ok": v <= want + 1e-9, "text": "now %s pts, target %s" % [_signed(v * 100, 2), _signed(want * 100, 1)]}
		"air":
			var v: float = _deal_value("air")
			var want: float = float(c.from) - DEAL_AIR
			return {"ok": v <= want + 1e-9, "text": "now %s%%, target %s%%" % [_signed(v * 100, 2), _signed(want * 100, 1)]}
		"bike":
			var v: float = _deal_value("bike") - float(c.from)
			return {"ok": v >= DEAL_BIKE - 1e-9, "text": "now %s km of +%d" % [_signed(v, 0), roundi(DEAL_BIKE)]}
		"fare":
			var ok: bool = float(p.fare) <= float(c.fare) + 1e-6
			return {"ok": ok, "text": "kept" if ok else "the fare is $%s: lower it before the year ends" % JS.fixed_str(float(p.fare), 2)}
		"price":
			var up: Array = []
			for k in PRICE_KEYS:
				if float(p[k]) > float(c.pol[k]) + 1e-6:
					up.append({"fuel": "fuel tax", "toll": "tolls", "cordon": "congestion charge", "park": "parking levy", "reg": "registration tax"}[k])
			return {"ok": up.is_empty(), "text": "kept" if up.is_empty() else "raised: %s. Put it back before the year ends" % ", ".join(PackedStringArray(up))}
		"service":
			var ok: bool = float(p.go) >= float(c.go) - 1e-6
			return {"ok": ok, "text": "kept" if ok else "service is at %d%%: raise it before the year ends" % roundi(float(p.go))}
		"city":
			return {"ok": _city_project(d) != "", "text": "waiting for you to start a project there"}
	return {"ok": true, "text": ""}


## Where a result deal's number stands now, as a gap to the do-nothing forecast: transit share
## (points as a fraction), rush-hour delay (same), CO2 (share of the forecast), bike lanes (km).
func _deal_value(id: String) -> float:
	var I := impact()
	if not I.ok:
		return 0.0
	match id:
		"riders": return float(I.share)
		"traffic": return float(I.tti)
		"air": return float(I.co2) / maxf(float(I.base.co2), 1e-6)
		"bike": return float(I.bikeKm)
	return 0.0


## A project you started in the deal's city since you signed, or "".
func _city_project(d: Dictionary) -> String:
	for p in PJ:
		var s: Dictionary = st.proj[p.id]
		if p.side == "t" and (s.get("by") == "you" or s.get("me", false)) and s.status != "proposed" and s.status != "cancelled" and int(s.get("start", 0)) >= int(d.y0) and projCity(p.id) == int(d.ctx.city):
			return p.id
	return ""


## Does this deal pay at the coming year-end? A pledge you are breaking right now
## pays nothing for the year it breaks in.
func _deal_pays(d: Dictionary) -> bool:
	if float(d.get("pay", 0.0)) <= 0.0 or int(st.year) + 1 > int(d.get("until", d.by)):
		return false
	var t: Array = dealById(d.id)
	return t.is_empty() or str(t[4]) != "pledge" or bool(deal_status(d).ok)


## Deal money due at the next year-end, for one side ("t" or "r").
func deal_income(side: String, by: String = "you") -> float:
	if not _deals_on():
		return 0.0
	var sp: float = float(st.pol.split) / 100.0
	var sum := 0.0
	for d in _deals().active:
		if str(d.get("to", "you")) != by or not _deal_pays(d):
			continue
		var where: String = str(d.get("side", "t"))
		if where == "flex":
			sum += float(d.pay) * (sp if side == "t" else 1.0 - sp)
		elif where == side:
			sum += float(d.pay)
	return sum


## Deal money for construction that will arrive this year but was not in last year's capital
## (so "what fits" is right in the same year you sign). `by` is the budget: "you", or "mx" for city
## co-funding of a project a premier builds from the agency's budget.
func deal_pot_delta(side: String, by: String = "you") -> float:
	if not _deals_on() or (by != "you" and by != "mx"):
		return 0.0
	var gap: float = deal_income(side, by) - float(_deals().inpots.get(side if by == "you" else by + ":" + side, 0.0))
	# the authority's transit pot is stored after the bike program took its share
	if by == "you" and side == "t":
		gap *= 1.0 - clampf(float(st.pol.bike) / 100.0, 0.0, 1.0)
	return gap


func _deals_pay() -> void:
	var D := _deals()
	var t := deal_income("t")
	var r := deal_income("r")
	var mx := deal_income("t", "mx")
	st.fx.grantT += t
	st.fx.grantR += r
	if mx > 0.0:
		st.fx.grantMx = float(st.fx.get("grantMx", 0.0)) + mx
	D.inpots = {"t": t, "r": r, "mx:t": mx}
	for d in D.active:
		if _deal_pays(d):
			d.paid = float(d.get("paid", 0.0)) + float(d.pay)


func _deal_close(d: Dictionary, how: String, line: String) -> void:
	var D := _deals()
	D.active.erase(d)
	d.end = int(st.year)
	d.how = how
	D.done.push_front(d)
	if D.done.size() > 30:
		D.done.resize(30)
	if how == "kept":
		D.kept = int(D.kept) + 1
	elif how == "broken" or how == "missed":
		D.broken = int(D.broken) + 1
	news(line)
	st.toasts.append({"k": "deal", "t": {"kept": "🤝 Deal kept", "paid": "🤝 Deal complete", "broken": "💔 Deal broken", "missed": "💔 Deal missed", "lapsed": "⌛ Deal lapsed", "ended": "⌛ Deal ended"}[how], "d": line})
	if st.get("v5"):
		st.v5.chron.push_front({"y": int(st.year), "ic": dealById(d.id)[1], "t": "%s: %s" % [dealById(d.id)[3], how], "c": deal_Who(d)})


## Year-end: judge the deals you hold, then maybe bring a new offer.
## The last year of a career (full term, or removed early) still settles what
## you hold; it only brings no new offer.
func _deals_year() -> void:
	var D := _deals()
	var y: int = st.year
	var debt0: float = st.debt
	for d in D.active.duplicate():
		var t: Array = dealById(d.id)
		if t.is_empty():
			D.active.erase(d)
			continue
		var who := deal_Who(d)
		match str(t[4]):
			"pledge":
				if not deal_status(d).ok:
					st.buzz -= 2
					_deal_close(d, "broken", "%s: you broke your word (%s). The money stops, and people noticed." % [who, t[3].to_lower()])
				elif y >= int(d.by):
					st.buzz += 2
					_deal_close(d, "kept", "%s: you kept your word on \"%s\" to the end. %s paid in all." % [who, t[3].to_lower(), B(float(d.paid))])
			"result":
				if y >= int(d.by):
					if deal_status(d).ok:
						st.buzz += 3
						_deal_close(d, "kept", "%s: target met on the %s. You keep all %s." % [who, t[3].to_lower(), B(float(d.paid))])
					else:
						var back: float = float(d.paid) * DEAL_CLAWBACK
						st.debt += back
						st.buzz -= 3
						_deal_close(d, "missed", "%s: target missed on the %s (%s). %s comes back out of your budget as debt." % [who, t[3].to_lower(), deal_status(d).text, B(back)])
			"start":
				if d.get("proj"):
					if y >= int(d.until):
						_deal_close(d, "paid", "%s has paid its full share of %s." % [who, PI[d.proj].name if PI.has(d.proj) else "the project"])
				else:
					var pid := _city_project(d)
					if pid != "":
						var p: Dictionary = PI[pid]
						d.proj = pid
						# the city pays into the budget that builds the project
						d.to = "mx" if st.proj[pid].get("by") == "mx" else "you"
						d.pay = float(p.cost) * DEAL_CITY_SHARE / maxf(1.0, float(p.yrs))
						d.until = y + int(p.yrs)
						st.buzz += 1
						news("%s keeps its word: it will pay %s a year towards %s until %d." % [who, B(float(d.pay)), p.name, int(d.until)])
					elif y >= int(d.by):
						_deal_close(d, "lapsed", "%s withdraws its co-funding offer: no project was started there in time." % who)
	# a clawback lands after the year was recorded: keep the record in step
	if st.debt != debt0 and not st.hist.is_empty() and int(st.hist[-1].y) == y:
		st.hist[-1].debt = st.debt
	# a clawback can push the debt over the limit after this year's check already ran
	if st.debt > debt0 and not st.over and stakes() and float(st.debt) > BROKE_DEBT:
		st.over = true
		st.overWhy = "broke"
		news(Region.f("The books have collapsed: the {sub_noun} takes over the authority's finances and replaces you."))
	if st.over:
		# nothing is left open in a finished career: deals not yet due just end
		for d in D.active.duplicate():
			_deal_close(d, "ended", "%s: your term is over, so the %s deal ends here. You keep the %s paid so far." % [deal_Who(d), str(dealById(d.id)[3]).to_lower(), B(float(d.paid))])
		D.offer = null
		return
	if D.offer and int(D.offer.y) < y:
		D.seen[D.offer.id] = int(D.offer.y)
		D.offer = null
	if D.offer == null and y >= DEAL_FIRST and (y - DEAL_FIRST) % DEAL_EVERY == 0 and D.active.size() < DEAL_SLOTS:
		D.offer = _deal_new(y)
		if D.offer:
			st.toasts.append({"k": "deal", "t": "🤝 Funding offer", "d": "%s: %s" % [deal_Who(D.offer), dealById(D.offer.id)[3]]})


func _deal_ok(id: String, y: int) -> bool:
	var D := _deals()
	if int(D.seen.get(id, 0)) > y - DEAL_REST:
		return false
	for d in D.active:
		if d.id == id:
			return false
	var p: Dictionary = st.pol
	match id:
		"fare": return float(p.fare) <= 4.0
		"city": return not _deal_cities().is_empty()
		"traffic", "riders", "air", "bike": return not handsoff(y).is_empty()
	return true


## Cities with a transit project you could start there today.
func _deal_cities() -> Array:
	var out := []
	for p in PJ:
		if p.side != "t" or st.proj[p.id].status != "proposed" or float(p.cost) > 6.0 or fund_sources(p.id).is_empty():
			continue
		var ci := projCity(p.id)
		if ci >= 0 and not out.has(ci):
			out.append(ci)
	out.sort()
	return out


func _deal_new(y: int):
	var r = Rg([st.seed, "deal", y])
	var ok := []
	for t in DEALS:
		if _deal_ok(t[0], y):
			ok.append(t)
	if ok.is_empty():
		return null
	var t: Array = ok[int(floor(r.n() * ok.size()))]
	var yrs: int = mini(int(t[5]), int(st.horizon) - y)
	if yrs < 2:
		return null
	var d := {"id": t[0], "y": y, "y0": y, "by": y + yrs, "until": y + yrs, "pay": float(t[6]), "paid": 0.0, "side": t[7], "ctx": {}}
	var p: Dictionary = st.pol
	match str(t[0]):
		"fare": d.ctx.fare = float(p.fare)
		"price":
			d.ctx.pol = {}
			for k in PRICE_KEYS:
				d.ctx.pol[k] = float(p[k])
		"service": d.ctx.go = maxf(DEAL_SERVICE, float(p.go))
		"riders", "traffic", "air", "bike": d.ctx.from = _deal_value(str(t[0]))
		"city":
			var cs := _deal_cities()
			d.ctx.city = cs[int(floor(r.n() * cs.size()))]
	return d


## Take the offer on the table. Returns false when there is none or your hands are full.
func deal_accept() -> bool:
	var D := _deals()
	if not _deals_on() or D.offer == null or D.active.size() >= DEAL_SLOTS:
		return false
	var d: Dictionary = D.offer
	D.offer = null
	d.y0 = int(st.year)
	if d.ctx.has("from"):
		d.ctx.from = _deal_value(d.id)   # the target counts from the day you sign
	D.seen[d.id] = int(st.year)
	D.active.append(d)
	news("Deal signed with %s: %s %s" % [deal_who(d), deal_ask(d), deal_gives(d)])
	return true


func deal_decline() -> void:
	var D := _deals()
	if D.offer == null:
		return
	D.seen[D.offer.id] = int(st.year)
	news("You turned down %s's offer (%s)." % [deal_who(D.offer), str(dealById(D.offer.id)[3]).to_lower()])
	D.offer = null
