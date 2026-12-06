extends RefCounted
## Read-only check of a drawn line's saved rider forecast against later ridership.
## drawing.gd stores riders/day in st.v6.fc when the player finishes a line. Nothing
## else used to read it. This builds the card text from that number and from the
## yearly model. It does not change the sim, the economy, or the save.
##
## The card waits until the line has been open for one simulated year. The sim has
## no months: ridership is resolved once a year, and a custom line opens in capital()
## after that year's model is already saved in st.last. The next completed year is
## the first one whose model includes the line.


const DAYS := 300          # same day count the draw tool uses for value per rider
const CLOSE_PTS := 10      # within 10 points of 100% the forecast counts as holding
const CROWD := 1.05        # sim_core slows downtown transit above this load
const GROWTH := 0.03       # population change large enough to mention

const TIP := "Compared with the rider forecast saved when you drew this line. Shown after one full year open, because the yearly model is saved before a new line opens. Fare revenue is an estimate: riders times today's fare times 300 days. It is not the region's total fare income."


static func riders_text(n: int) -> String:
	if n >= 10000:
		return "%sk/day" % JS.fixed_str(n / 1000.0, 0)
	if n >= 1000:
		return "%sk/day" % JS.fixed_str(n / 1000.0, 1)
	return "%d/day" % n


static func money_year(dollars: float) -> String:
	var a := absf(dollars)
	var sign := "−" if dollars < 0.0 else ""
	if a >= 1e9:
		return sign + "$" + JS.fixed_str(a / 1e9, 2) + "B/yr"
	if a >= 1e5:
		return sign + "$" + JS.fixed_str(a / 1e6, 0 if a >= 10e6 else 1) + "M/yr"
	return sign + "$" + JS.fixed_str(a, 0) + "/yr"


static func tone(pct: int) -> Color:
	if pct >= 90:
		return UI.GOOD
	if pct >= 70:
		return UI.WARN
	return UI.BAD


## Year encoded in a drawn line's id ("gu12_2031"). -1 when the id is not one of those.
static func drawn_year(id: String) -> int:
	if not id.begins_with("gu"):
		return -1
	var us := id.rfind("_")
	if us < 0:
		return -1
	var y := id.substr(us + 1)
	if not y.is_valid_int():
		return -1
	return int(y)


static func _opened_year(proj: Dictionary) -> int:
	var op = proj.get("opened", 0)
	if op == null:
		return 0
	return int(op)


static func _bucket(kind: String) -> String:
	if kind == "go" or kind == "up":
		return "go"
	if kind == "hsr":
		return "hsr"
	return "rt"


## One sentence, or "" when the forecast and the result are within 10%.
## ctx keys, all optional: rival (String), crowd (float), same_area ("shared" or "dup"),
## pop_growth (float, negative when unknown).
static func reason_text(forecast: int, actual: int, ctx: Dictionary) -> String:
	if forecast <= 0:
		return ""
	# the same rounded percent the card prints, so "90%" never also gets a reason
	var pct := int(roundi(float(actual) * 100.0 / float(forecast)))
	if absi(pct - 100) <= CLOSE_PTS:
		return ""
	if actual < forecast:
		var rival := str(ctx.get("rival", ""))
		if rival != "":
			return "Competing line: %s opened in the same area, so riders are split." % rival
		if float(ctx.get("crowd", 1.0)) > CROWD:
			return "Trains are crowded (%d%% of a comfortable load), so some trips stay in cars." % roundi(float(ctx.crowd) * 100.0)
		var area := str(ctx.get("same_area", ""))
		if area == "shared":
			return "The same area was already served, so this line splits the riders."
		if area == "dup":
			return "Several stations sit in the same area, so extra stations do not add riders."
		return "Ridership came in lower than the forecast. Cause not isolated."
	var grew := float(ctx.get("pop_growth", -1.0))
	if grew >= GROWTH:
		return "The region grew %s%% since the forecast, so more people are riding." % JS.fixed_str(grew * 100.0, 0)
	return "Ridership came in higher than the forecast. Cause not isolated."


static func _later_rival(sim, id: String, line: Dictionary, zones: Array, drawn: int) -> String:
	if drawn < 0 or zones.is_empty():
		return ""
	var bucket := _bucket(str(line.get("kind", "")))
	if bucket == "hsr":
		return ""
	var best_y := 99999
	var best_name := ""
	for other in sim.LINES:
		if str(other.get("id", "")) == id or str(other.get("proj", "")) == id:
			continue
		if _bucket(str(other.get("kind", ""))) != bucket:
			continue
		if not sim.isOpen(other):
			continue
		var share := false
		for z in other.get("zs", []):
			if zones.has(z):
				share = true
				break
		if not share:
			continue
		var oy := _opened_year(sim.st.proj.get(str(other.get("proj", "")), {}))
		if oy <= drawn:
			continue
		var nm := str(other.get("name", ""))
		if nm == "":
			continue
		if oy < best_y or (oy == best_y and (best_name == "" or nm < best_name)):
			best_y = oy
			best_name = nm
	return best_name


static func _zone_shared(sim, id: String, zone, bucket: String, drawn: int) -> bool:
	for other in sim.LINES:
		if str(other.get("id", "")) == id or str(other.get("proj", "")) == id:
			continue
		if _bucket(str(other.get("kind", ""))) != bucket:
			continue
		if not sim.isOpen(other):
			continue
		if not other.get("zs", []).has(zone):
			continue
		var oy := _opened_year(sim.st.proj.get(str(other.get("proj", "")), {}))
		# opened year 0 means the line was already running in 2026
		if oy <= 0 or (drawn >= 0 and oy < drawn):
			return true
	return false


static func _duplicates(sim, line: Dictionary) -> bool:
	var seen := {}
	for p in line.get("pts", []):
		if not (p is Array):
			continue
		var z: int = int(sim.nearest(p))
		if seen.has(z):
			return true
		seen[z] = true
	return false


static func _same_area(sim, id: String, line: Dictionary, zones: Array, drawn: int) -> String:
	var bucket := _bucket(str(line.get("kind", "")))
	var shared := 0
	for z in zones:
		if _zone_shared(sim, id, z, bucket, drawn):
			shared += 1
	if zones.size() > 0 and shared * 2 >= zones.size():
		return "shared"
	if _duplicates(sim, line):
		return "dup"
	return ""


static func _pop_growth(st: Dictionary, drawn: int) -> float:
	if drawn < 0:
		return -1.0
	var h = st.get("hist", [])
	if not (h is Array) or h.is_empty():
		return -1.0
	var then := -1.0
	for rec in h:
		if int(rec.get("y", 0)) <= drawn and rec.has("pop"):
			then = float(rec.pop)
	if then <= 0.0:
		return -1.0
	var now := float(h[-1].get("pop", 0.0))
	if now <= 0.0:
		return -1.0
	return (now - then) / then


static func context(sim, id: String) -> Dictionary:
	var line: Dictionary = sim.LINE_BY_PROJ.get(id, {})
	var zones: Array = line.get("zs", [])
	var drawn := drawn_year(id)
	return {
		"rival": _later_rival(sim, id, line, zones, drawn),
		"crowd": float(sim.st.get("crowd", 1.0)),
		"same_area": _same_area(sim, id, line, zones, drawn),
		"pop_growth": _pop_growth(sim.st, drawn),
	}


## Empty ready=false when there is no saved forecast, the line is not open, or it
## has not yet completed a year. Otherwise head, money, reason, text and toast.
static func report(sim, id: String) -> Dictionary:
	var empty := {"ready": false, "text": "", "reason": "", "toast": "", "head": "", "money": "", "forecast": 0, "actual": 0, "pct": 0, "name": ""}
	var st: Dictionary = sim.st
	var v6 = st.get("v6", {})
	if not (v6 is Dictionary):
		return empty
	var fcmap = v6.get("fc", {})
	if not (fcmap is Dictionary) or not fcmap.has(id):
		return empty
	var forecast := int(fcmap[id])
	if forecast <= 0:
		return empty
	var proj: Dictionary = st.proj.get(id, {})
	if proj.get("status") != "open":
		return empty
	var opened := _opened_year(proj)
	if opened <= 0 or int(st.year) < opened + 1:
		return empty
	if not st.get("last"):
		return empty
	var actual := int(sim.lineRidersNow(id))
	var fare := 3.3
	if st.get("pol") is Dictionary and st.pol.has("fare"):
		fare = float(st.pol.fare)
	var rev_fc := float(forecast) * fare * float(DAYS)
	var rev_ac := float(actual) * fare * float(DAYS)
	var pct := int(roundi(float(actual) * 100.0 / float(forecast)))
	var why := reason_text(forecast, actual, context(sim, id))
	var line: Dictionary = sim.LINE_BY_PROJ.get(id, {})
	var name := str(line.get("name", ""))
	if name == "":
		name = str(sim.PI.get(id, {}).get("name", id))
	var head := "Forecast %s → %s now (%d%%)." % [riders_text(forecast), riders_text(actual), pct]
	var money := "Fare revenue about %s → %s at today's $%s fare." % [money_year(rev_fc), money_year(rev_ac), JS.fixed_str(fare, 2)]
	var text := head + " " + money
	if why != "":
		text += " " + why
	var toast := "%s: forecast %s → %s now (%d%%)." % [name, riders_text(forecast), riders_text(actual), pct]
	if why != "":
		toast += " " + why
	return {
		"ready": true,
		"name": name,
		"forecast": forecast,
		"actual": actual,
		"pct": pct,
		"reason": why,
		"head": head,
		"money": money,
		"text": text,
		"toast": toast,
	}
