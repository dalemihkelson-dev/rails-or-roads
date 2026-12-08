class_name Advisors
const FreightModel := preload("res://sim/freight_model.gd")
const JS := preload("res://sim/js.gd")
## Your advisors' yearly advice, and the region's milestones and rewards
## (in the spirit of classic city builders).

const CAST := {
	"transit": ["🚇", "Priya, Transit advisor"],
	"roads": ["🚗", "Marco, Roads advisor"],
	"money": ["💰", "Helen, Finance advisor"],
	"people": ["🗣️", "Sam, Community advisor"],
	"planet": ["🌿", "Aiyana, Environment advisor"],
}


## Advice for this year: [who, text, urgency 0..3], most urgent first.
static func advise(sim) -> Array:
	var st: Dictionary = sim.st
	var h: Dictionary = st.hist[-1]
	var h0: Dictionary = st.hist[0]
	var out = []
	var crowd: float = st.get("crowd", 1.0)
	if crowd > 1.05:
		out.append(["transit", "Downtown trains are %d%% full at rush hour. People are being left on platforms. A relief line or more frequent service would help." % roundi(crowd * 100), 3])
	elif crowd > .95:
		out.append(["transit", "Trains are getting crowded (%d%% full). Plan the next line before it becomes a crisis." % roundi(crowd * 100), 2])
	else:
		out.append(["transit", "Trains have room to spare. Riders say service is %s." % ("great" if crowd < .8 else "okay"), 0])
	var dly = (h.tti - 1) * 100
	if dly > 45:
		out.append(["roads", "Rush hour now takes %d%% longer than free-flowing traffic. Trucks are stuck too. Pricing roads or giving people a faster option would ease it." % roundi(dly), 3])
	elif dly > 30:
		out.append(["roads", "Traffic delays are up to +%d%%. New lanes fill up within a few years; better alternatives last longer." % roundi(dly), 2])
	else:
		out.append(["roads", "Traffic is moving (+%d%% at rush hour)." % roundi(dly), 0])
	if st.get("v3") and st.v3.get("fr"):
		var reliability: float = float(st.v3.fr.get("reliability", 0.70))
		if reliability < .62:
			out.append(["money", "Freight rail reliability is low (%d%%). Industrial delivery suffers; raise the Freight rail investment in Plan." % roundi(reliability * 100), 2])
		elif reliability >= .80:
			out.append(["money", "Freight rail reliability is strong (%d%%). Ports and rail yards are supporting industrial growth." % roundi(reliability * 100), 0])
	var rev: float = st.last.fin.get("rev", 1.0) if st.get("last") and st.last.get("fin") else 1.0
	if st.get("aust", 0.0) > 0:
		out.append(["money", "We are cutting service to pay the bills. Open the Plan tab: raise fares or taxes, or borrow a little, or riders will keep leaving.", 3])
	elif st.debt > 4 * maxf(rev, .5):
		out.append(["money", "Debt is %s, more than four years of revenue. Interest rates go up from here." % sim.B(st.debt), 2])
	else:
		out.append(["money", "The books are fine. Debt is %s." % sim.B(st.debt), 0])
	if h.appr < 40:
		out.append(["people", "Approval is down to %d%%. People are angry about %s." % [roundi(h.appr), "their commutes" if h.avgT > h0.avgT else "costs"], 3])
	elif h.appr < 50:
		out.append(["people", "Approval is %d%%. A ribbon cutting would cheer people up." % roundi(h.appr), 1])
	else:
		out.append(["people", "People are fairly happy (%d%% approval)." % roundi(h.appr), 0])
	if h.co2 > h0.co2 * 1.05:
		out.append(["planet", "Transport emissions are higher than in 2026 (%s Mt). Cleaner trips would help." % JS.fixed_str(h.co2, 1), 2])
	else:
		out.append(["planet", "Emissions are %s%% below 2026." % JS.fixed_str(maxf(0, (1 - h.co2 / h0.co2) * 100), 0), 0])
	out.sort_custom(func(a, b): return a[2] > b[2])
	return out


## Region size titles by transit share, with a landmark and a grant for each.
const TIERS := [
	[0.0, "Car Country", "", 0.0],
	[0.13, "Commuter Belt", "spire", 0.3],
	[0.16, "Transit Region", "hall", 0.6],
	[0.20, "Rail City", "wheel", 1.0],
	[0.24, "Transit Metropolis", "arena", 1.5],
	[0.28, "World-Class Transit", "tower", 2.0],
	[0.33, "Global Model Region", "dome", 3.0],
]

## Other milestones: id, title, test key, threshold, reward ($B off the debt).
const MILESTONES := [
	["riders10", "Ridership up 10%", "rides", 1.10, 0.2],
	["riders25", "Ridership up 25%", "rides", 1.25, 0.4],
	["riders50", "Ridership up 50%", "rides", 1.50, 0.7],
	["riders100", "Ridership doubled", "rides", 2.00, 1.2],
	["co2_20", "Emissions down 20%", "co2", 0.80, 0.3],
	["co2_50", "Emissions halved", "co2", 0.50, 0.8],
	["commute", "Average commute under 30 min", "avgT", 30.0, 0.5],
	["mine1", "Opened your first own line", "mine", 1.0, 0.3],
	["mine3", "Opened three of your own lines", "mine", 3.0, 0.6],
]


static func tier_of(share: float) -> int:
	var k = 0
	for i in TIERS.size():
		if share >= TIERS[i][0]:
			k = i
	return k


static func ms_value(sim, key: String) -> float:
	var st: Dictionary = sim.st
	var h: Dictionary = st.hist[-1]
	var h0: Dictionary = st.hist[0]
	match key:
		"rides": return h.rides / maxf(h0.rides, 1e-6)
		"co2": return h.co2 / maxf(h0.co2, 1e-6)
		"avgT": return h.avgT
		"mine":
			var n = 0
			for pid in st.proj:
				var p = sim.PI.get(pid)
				if p and p.get("custom") and st.proj[pid].status == "open":
					n += 1
			return n
	return 0.0


static func ms_met(sim, m: Array) -> bool:
	var v = ms_value(sim, m[2])
	if m[2] == "co2" or m[2] == "avgT":
		return v <= m[3]
	return v >= m[3]
