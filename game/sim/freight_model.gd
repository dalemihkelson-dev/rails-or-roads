class_name FreightModel
## Deterministic freight reliability model for the Right of Way desktop sim.
## The 0% investment case intentionally preserves the existing baseline formulas.

static func clamp01(v: float) -> float:
	return maxf(0.0, minf(1.0, v))


static func rail_target(base_target: float, investment_pct: float, years_active: int = 0) -> float:
	var invest: float = clamp01(investment_pct / 100.0)
	var ramp: float = 1.0 if years_active >= 3 else (years_active / 3.0)
	return clamp01(base_target + 0.24 * invest * ramp)


static func port_capacity(base_port: float, industrial_demand: float, investment_pct: float) -> float:
	var invest: float = clamp01(investment_pct / 100.0)
	if invest <= 0.0:
		return base_port
	var demand: float = maxf(0.25, industrial_demand)
	return maxf(0.0, base_port * (1.0 + 0.10 * invest) * pow(demand, 0.08))


static func reliability(rail_share: float, port_capacity: float, industrial_demand: float, flow: float = 0.0) -> float:
	var rail: float = clamp01(rail_share)
	var utilization: float = clamp01(flow / maxf(1.0, port_capacity))
	var demand: float = maxf(0.25, industrial_demand)
	var strain: float = maxf(0.0, demand - 1.0)
	return clamp01(0.53 + rail * 0.43 + (1.0 - utilization) * 0.10 - strain * 0.05)


static func industrial_index(base_index: float, reliability: float, investment_pct: float) -> float:
	var invest: float = clamp01(investment_pct / 100.0)
	var reliability_gain: float = maxf(0.0, reliability - 0.70)
	return base_index * (1.0 + invest * reliability_gain * 0.20)


static func corridor_initial() -> Dictionary:
	return {
		"production": 18.0,
		"demand": 16.0,
		"source_inventory": 2.0,
		"destination_inventory": 1.0,
		"loaded": 0.0,
		"unloaded": 0.0,
		"delivered": 0.0,
		"capacity": 14.0,
		"congestion": 0.0,
		"revenue": 0.0,
		"opex": 0.0,
		"profit": 0.0,
		"industrial_growth": 0.0,
		"trains": 2,
		"year_delivered": [],
	}


## One annual Brampton-to-Toronto industrial corridor step.
## Units are thousands of tonnes. The baseline remains deterministic and save-compatible.
static func corridor_step(state: Dictionary, industrial_demand: float, investment_pct: float, reliability: float) -> Dictionary:
	var out: Dictionary = state.duplicate(true)
	var demand: float = 16.0 * maxf(.25, industrial_demand)
	var production: float = 18.0 * maxf(.25, industrial_demand)
	var investment: float = clamp01(investment_pct / 100.0)
	var reliability_n: float = clamp01(reliability)
	var source: float = float(out.get("source_inventory", 2.0)) + production
	var destination: float = float(out.get("destination_inventory", 1.0))
	var capacity: float = 14.0 + investment * 16.0 * (.5 + reliability_n * .5)
	var loaded: float = minf(source, capacity)
	var congestion: float = clamp01(maxf(0.0, demand - capacity) / maxf(1.0, demand))
	var in_transit: float = loaded
	var unloaded: float = in_transit
	var consumed: float = minf(destination + unloaded, demand)
	var remaining_destination: float = maxf(0.0, destination + unloaded - consumed)
	var revenue: float = unloaded * .0065
	var opex: float = .04 + capacity * .0018 + congestion * .06
	var profit: float = revenue - opex
	var delivery_ratio: float = consumed / maxf(1.0, demand)
	var industrial_growth: float = maxf(0.0, delivery_ratio - .75) * .018

	out["production"] = production
	out["demand"] = demand
	out["source_inventory"] = maxf(0.0, source - loaded)
	out["destination_inventory"] = remaining_destination
	out["loaded"] = loaded
	out["in_transit"] = 0.0
	out["unloaded"] = unloaded
	out["delivered"] = consumed
	out["capacity"] = capacity
	out["congestion"] = congestion
	out["revenue"] = revenue
	out["opex"] = opex
	out["profit"] = profit
	out["industrial_growth"] = industrial_growth
	out["trains"] = maxi(2, roundi(2.0 + capacity / 8.0))
	var history: Array = out.get("year_delivered", []).duplicate()
	history.append(consumed)
	if history.size() > 20:
		history.pop_front()
	out["year_delivered"] = history
	return out


static func annual_cost(investment_pct: float, invested_years: int, corridor_opex: float) -> Dictionary:
	var investment: float = clamp01(investment_pct / 100.0)
	var construction: float = investment * .15 if invested_years > 0 and invested_years <= 3 else 0.0
	var operating: float = corridor_opex + investment * .04
	return {"construction": construction, "operating": operating, "annual": construction + operating}
