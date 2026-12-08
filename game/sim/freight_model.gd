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


static func reliability(rail_share: float, port_capacity: float, industrial_demand: float) -> float:
	var rail: float = clamp01(rail_share)
	var port_load: float = clamp01((port_capacity - 12.0) / 12.0)
	var demand: float = maxf(0.25, industrial_demand)
	var strain: float = maxf(0.0, demand - 1.0)
	return clamp01(0.53 + rail * 0.43 + (1.0 - port_load) * 0.10 - strain * 0.10)


static func industrial_index(base_index: float, reliability: float, investment_pct: float) -> float:
	var invest: float = clamp01(investment_pct / 100.0)
	var reliability_gain: float = maxf(0.0, reliability - 0.70)
	return base_index * (1.0 + invest * reliability_gain * 0.20)
