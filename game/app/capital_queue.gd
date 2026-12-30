extends RefCounted
## Read-only forecast of when funded projects will open.
## The sim (sim_core.gd capital()) shares your own budget across your projects pro rata when
## they need more than you have; other budgets (the regional agency, cities) pay oldest first, so later
## projects there can wait with $0. This replays those rules on a copy, assuming this year's
## capital repeats, so the UI can show "overbooked" or "waiting" with an honest year.
## It never changes sim state, so parity with the browser reference is unaffected.

const HORIZON := 60
const STRETCH_COST := 0.03   # keep equal to sim_core.gd STRETCH_COST


## This year's capital for one budget ("you", "mx", "city:..."), per side.
static func pot(sim, by: String, side: String) -> float:
	var st: Dictionary = sim.st
	var p = st.get("pots", {}).get(by)
	# deal money signed this year is not in last year's pot yet
	var deal: float = sim.deal_pot_delta(side, by) if (by == "you" or by == "mx") and sim.has_method("deal_pot_delta") else 0.0
	if p is Dictionary and p.has(side):
		return maxf(0.0, float(p[side]) + deal)
	if by != "you":
		return 0.0
	# before the first year has run there are no pots yet: estimate from the finance preview
	var f: Dictionary = st.last.get("fin", {}) if st.get("last") else {}
	if not f.has("free"):
		return 0.0
	var sp: float = st.pol.split / 100.0
	return maxf(0.0, f.free * sp + f.fedT + deal) if side == "t" else maxf(0.0, f.free * (1 - sp) + f.fedR + deal)


## Forecast for every project that budget is building on that side, plus an optional
## hypothetical {id, cost, yrs} funded now. Returns id -> {"pos", "first", "open", "paid_now", "no_capital"}:
## pos = older projects that still need money (0 = paid first), first = year money first arrives,
## no_capital = this budget has nothing to spend this year, share = part of each project's yearly
## need paid this year (below 1 when your own budget is overbooked),
## open = expected opening year (-1 if beyond the horizon).
static func forecast(sim, by: String, side: String, extra := {}) -> Dictionary:
	var st: Dictionary = sim.st
	var rows: Array = []
	var i := 0
	for p in sim.PJ:
		i += 1
		if p.side != side:
			continue
		var s: Dictionary = st.proj[p.id]
		if s.status != "building" or s.get("by") != by or s.get("official"):
			continue
		var late: int = int(s.get("extra", 0)) if s.get("lateNews") else 0
		rows.append({"id": p.id, "start": int(s.start), "i": i, "true": float(s["true"]), "spent": float(s.spent), "yrs": int(p.yrs), "late": late})
	if extra.size():
		# same tie-break as the sim: equal start years go in PJ order
		var at: int = sim.PJ.find(sim.PI[extra.id]) + 1 if sim.PI.has(extra.id) else 1 << 30
		rows.append({"id": extra.id, "start": int(st.year), "i": at, "true": float(extra.cost), "spent": 0.0, "yrs": int(extra.yrs), "late": 0})
	rows.sort_custom(func(a, b): return a.start < b.start or (a.start == b.start and a.i < b.i))
	var out := {}
	var money_per_year := pot(sim, by, side)
	var ahead := 0
	for k in rows.size():
		# fully paid projects only wait for the build time; they take no money, so they do not count as ahead
		var done: bool = rows[k].spent >= rows[k]["true"] - 1e-6
		out[rows[k].id] = {"pos": ahead if by != "you" else 0, "first": -1, "open": -1, "paid_now": done, "no_capital": money_per_year <= 1e-6, "share": 1.0}
		if not done:
			ahead += 1
	var shared: bool = by == "you"
	var left := rows.duplicate(true)
	for k in HORIZON:
		var y: int = int(st.year) + k
		var money := money_per_year
		var still: Array = []
		# your own budget is shared pro rata when overbooked (same rule as sim_core capital())
		var share := 1.0
		if shared:
			var total := 0.0
			for r in left:
				total += minf(r["true"] - r.spent, r["true"] / r.yrs * 1.15)
			if total > money + 1e-9:
				share = maxf(0.0, money) / total
		for r in left:
			if share < 1.0:
				r["true"] += (1.0 - share) * STRETCH_COST * (r["true"] - r.spent)
			if k == 0:
				out[r.id].share = share
			var need := minf(r["true"] - r.spent, r["true"] / r.yrs * 1.15)
			var pay := minf(need * share, money)
			money -= pay
			r.spent += pay
			if pay > 1e-6 and out[r.id].first < 0:
				out[r.id].first = y + 1
				out[r.id].paid_now = k == 0
			if r.spent >= r["true"] - 1e-6 and y - r.start + 1 >= r.yrs + r.late:
				out[r.id].open = y + 1
			else:
				still.append(r)
		left = still
		if left.is_empty():
			break
	return out


## Projects of yours that got no money last year and will get none this year either.
static func waiting(sim, by := "you") -> int:
	var n := 0
	for side in ["t", "r"]:
		var f := forecast(sim, by, side)
		for id in f:
			if not f[id].paid_now:
				n += 1
	return n



## Why a project is not being paid, in one phrase.
static func wait_reason(f: Dictionary) -> String:
	if f.get("no_capital", false) or f.get("pos", 0) == 0:
		return "this budget has no capital to spend this year"
	return "%d older project%s paid first" % [f.pos, "s are" if f.pos > 1 else " is"]


## "about 2041", or a plain warning when that is after the game ends or too far to tell.
static func when_text(sim, open: int) -> String:
	if open <= 0:
		return "no opening date at this year's capital"
	if open > int(sim.st.horizon) + 1:
		return "about %d, after your game ends" % open
	return "about %d" % open


## when_text with its verb ("opens about 2034"), or the no-date phrase alone, so callers never
## print "opens no opening date" (playtest 7).
static func opens_text(sim, open: int, verb := "opens") -> String:
	if open <= 0:
		return "no opening date at this year's capital"
	return verb + " " + when_text(sim, open)


## Can this proposal start at full speed this year? Compares its yearly need (cost / years, with
## the usual 15% margin) with the money its first funding source has left after projects already
## building, never its total cost. Returns {"by", "need", "free", "fits"}; empty when nobody can fund it.
static func fit(sim, p: Dictionary) -> Dictionary:
	var srcs: Array = sim.fund_sources(p.id)
	if srcs.is_empty():
		return {}
	var by: String = srcs[0][0]
	var need: float = float(p.cost) / int(p.yrs) * 1.15
	var free: float = maxf(0.0, pot(sim, by, p.side) - booked(sim, by, p.side))
	return {"by": by, "need": need, "free": free, "fits": need <= free and free > 0.0}


## Yearly money your projects on one side would ask for (optionally with one more project).
static func booked(sim, by: String, side: String, extra := {}) -> float:
	var st: Dictionary = sim.st
	var total := 0.0
	for p in sim.PJ:
		if p.side != side:
			continue
		var s: Dictionary = st.proj[p.id]
		if s.status == "building" and s.get("by") == by and not s.get("official"):
			total += minf(s["true"] - s.spent, s["true"] / p.yrs * 1.15)
	if extra.size():
		total += extra.cost / extra.yrs * 1.15
	return total


## Compare the two forecasts already calculated for the funding decision.
## An unknown opening (-1) matters when a previously dated project loses its date.
static func delay_lines(sim, before: Dictionary, after: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	for id in before:
		var old_year: int = before[id].open
		if old_year <= 0 or not after.has(id):
			continue
		var new_year: int = after[id].open
		if new_year > 0 and new_year <= old_year:
			continue
		var change := "no forecast date within %d years" % HORIZON
		if new_year > 0:
			var years := new_year - old_year
			change = "%d (+%d %s)" % [new_year, years, "year" if years == 1 else "years"]
			if new_year > int(sim.st.horizon) + 1:
				change += " · after game end"
		lines.append("%s · %d → %s" % [sim.PI[id].name, old_year, change])
	return lines
