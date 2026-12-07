extends SceneTree
## Checks the stats-row change text. No city, no simulation.


func _initialize() -> void:
	var bad := 0
	var cases := [
		[0.0, "0.00M", ""],
		[1e-9, "0.00M", ""],
		[-1e-9, "0.00M", ""],
		[2e-9, "0.00M", "▲ +0.00M since 2026"],
		[-2e-9, "0.00M", "▼ −0.00M since 2026"],
		[0.2, "0.20M", "▲ +0.20M since 2026"],
		[-3.0, "3.0", "▼ −3.0 since 2026"],
	]
	for c in cases:
		var got: String = UI.kpi_since(c[0], c[1])
		if got != c[2]:
			print("FAIL got '", got, "' expected '", c[2], "'")
			bad += 1
		elif c[2] != "" and not ("▲" in got or "▼" in got):
			print("FAIL missing direction arrow: ", got)
			bad += 1
		else:
			print("ok ", got)
	if UI.kpi_since(1.0, "1") == UI.kpi_since(-1.0, "1"):
		print("FAIL up and down read the same")
		bad += 1
	var population_cases := [
		[0.0, ""],
		[1e-9, ""],
		[-1e-9, ""],
		[2e-9, "▲ Slight rise since 2026"],
		[-2e-9, "▼ Slight fall since 2026"],
		[0.004, "▲ Slight rise since 2026"],
		[-0.004, "▼ Slight fall since 2026"],
		[0.006, "▲ +0.01M since 2026"],
		[-0.006, "▼ −0.01M since 2026"],
	]
	for c in population_cases:
		var got := UI.population_kpi_since(c[0])
		if got != c[1]:
			print("FAIL population delta ", c[0], ": got '", got, "' expected '", c[1], "'")
			bad += 1
	print("KPI DELTA ", "FAIL" if bad else "OK", " failures: ", bad)
	quit(1 if bad else 0)
