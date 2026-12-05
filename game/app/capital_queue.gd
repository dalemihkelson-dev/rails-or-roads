extends RefCounted
## Read-only forecast of when projects you fund will open.
## The sim pays each budget's projects oldest first (sim_core.gd, the "pots" loop), so a big
## early project can leave later ones waiting with $0 spent. This replays that rule on a copy,
## assuming this year's capital repeats, so the UI can say "waiting" and give an honest year.
## It never changes sim state, so parity with the browser reference is unaffected.

const HORIZON := 60


## This year's capital for one budget ("you", "mx", "city:..."), per side.
static func pot(sim, by: String, side: String) -> float:
	var st: Dictionary = sim.st
	var p = st.get("pots", {}).get(by)
	if p is Dictionary and p.has(side):
		return maxf(0.0, float(p[side]))
	if by != "you":
		return 0.0
	# before the first year has run there are no pots yet: estimate from the finance preview
	var f: Dictionary = st.last.get("fin", {}) if st.get("last") else {}
	if not f.has("free"):
		return 0.0
	var sp: float = st.pol.split / 100.0
	return maxf(0.0, f.free * sp + f.fedT) if side == "t" else maxf(0.0, f.free * (1 - sp) + f.fedR)


## Forecast for every project that budget is building on that side, plus an optional
## hypothetical {id, cost, yrs} funded now. Returns id -> {"pos", "first", "open", "paid_now"}:
## pos = place in the queue (0 = paid first), first = year money first arrives,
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
		rows.append({"id": extra.id, "start": int(st.year), "i": 1 << 30, "true": float(extra.cost), "spent": 0.0, "yrs": int(extra.yrs), "late": 0})
	rows.sort_custom(func(a, b): return a.start < b.start or (a.start == b.start and a.i < b.i))
	var out := {}
	for k in rows.size():
		# fully paid projects only wait for the build time; they are not short of money
		var done: bool = rows[k].spent >= rows[k]["true"] - 1e-6
		out[rows[k].id] = {"pos": k, "first": -1, "open": -1, "paid_now": done}
	var money_per_year := pot(sim, by, side)
	var left := rows.duplicate(true)
	for k in HORIZON:
		var y: int = int(st.year) + k
		var money := money_per_year
		var still: Array = []
		for r in left:
			var need := minf(r["true"] - r.spent, r["true"] / r.yrs * 1.15)
			var pay := minf(need, money)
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


## "about 2041", or a plain warning when that is after the game ends or too far to tell.
static func when_text(sim, open: int) -> String:
	if open <= 0:
		return "no opening date at this year's capital"
	if open > int(sim.st.horizon) + 1:
		return "about %d, after your game ends" % open
	return "about %d" % open
