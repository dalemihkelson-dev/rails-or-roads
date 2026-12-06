extends SceneTree
## Checks the stats-row change text. No city, no simulation.


func _initialize() -> void:
	var bad := 0
	var cases := [
		[0.2, "0.20M", "▲ +0.20M since 2026"],
		[-3.0, "3.0", "▼ −3.0 since 2026"],
	]
	for c in cases:
		var got: String = UI.kpi_since(c[0], c[1])
		if got != c[2]:
			print("FAIL got '", got, "' expected '", c[2], "'")
			bad += 1
		elif not ("▲" in got or "▼" in got):
			print("FAIL missing direction arrow: ", got)
			bad += 1
		else:
			print("ok ", got)
	if UI.kpi_since(1.0, "1") == UI.kpi_since(-1.0, "1"):
		print("FAIL up and down read the same")
		bad += 1
	print("KPI DELTA ", "FAIL" if bad else "OK", " failures: ", bad)
	quit(1 if bad else 0)
