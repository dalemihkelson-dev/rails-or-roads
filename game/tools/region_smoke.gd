extends SceneTree
## Plays a made-up region headless and checks the KPIs stay sane:
## godot --headless --path game -s res://tools/region_smoke.gd -- <region> <years> <seed>
## Region 1 (gtha) is covered by parity.gd and smoke.gd; this exists for the other regions.

func _init():
	var args = OS.get_cmdline_user_args()
	var rid = args[0] if args.size() > 0 else "kestrel"
	var years = int(args[1]) if args.size() > 1 else 30
	var seed = int(args[2]) if args.size() > 2 else 2026
	Region.use(rid)
	var sim = GameSim.new()
	sim.newGame(seed, 2026 + years)
	var st = sim.st
	var fails := []
	for y in years:
		sim.step()
		var l = st.hist[-1] if st.hist.size() else {}
		var bad = []
		for k in ["approval", "debt", "pop"]:
			var v = st.get(k, l.get(k, 0.0))
			if typeof(v) in [TYPE_FLOAT, TYPE_INT] and (is_nan(float(v)) or is_inf(float(v))):
				bad.append(k)
		if bad.size():
			fails.append("%d: %s not finite" % [st.year, bad])
		if y % 5 == 4 or y == years - 1:
			print("%s %d pop %.2fM jobs %.2fM appr %d debt %.1fB transit %.1f%% commute %.1f min open %d" % [rid, st.year, float(l.get("pop", 0)), float(l.get("jobs", 0)), roundi(float(st.approval)), float(st.debt), float(l.get("share", 0)) * 100, float(l.get("avgT", 0)), _open(st)])
	for h in st.hist:  # no NaN or inf in any yearly stat (a zone without a hospital once gave NaN safety stats)
		for k in h:
			if typeof(h[k]) == TYPE_FLOAT and (is_nan(h[k]) or is_inf(h[k])):
				fails.append("%d %s is not a number" % [h.y, k])
	var a = float(st.approval)
	if a < 0 or a > 100: fails.append("approval out of range %f" % a)
	var h0 = st.hist[0]
	var h1 = st.hist[-1]
	if float(h1.pop) <= float(h0.pop): fails.append("population did not grow (%.2f -> %.2f)" % [h0.pop, h1.pop])
	if a < 20 or a > 80: fails.append("approval %d outside 20-80" % roundi(a))
	if float(h1.avgT) < 10 or float(h1.avgT) > 80: fails.append("commute %.1f min outside 10-80" % h1.avgT)
	print("REGION SMOKE %s %s" % [rid, "OK" if fails.is_empty() else "FAIL " + str(fails)])
	quit(0 if fails.is_empty() else 1)


func _open(st) -> int:
	var n := 0
	for id in st.proj:
		if st.proj[id].status == "open": n += 1
	return n
