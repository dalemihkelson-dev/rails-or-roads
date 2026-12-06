extends SceneTree
## Save-compatibility regression: every fixture in res://tools/fixtures/ (saves written by older
## commits of the game) must still load, keep playing, round-trip, and open in the full UI.
## godot --headless --path game -s res://tools/savecompat.gd
## Prints one line per fixture, then "SAVECOMPAT OK" or "SAVECOMPAT FAIL <reasons>" (exit 0/1).
## Regenerate a fixture only from the OLD commit (git worktree) so it stays genuinely old.

const DIR := "res://tools/fixtures/"
const EXPECT_YEAR := 2029
const EXTRA_YEARS := 5


func _initialize() -> void:
	_run()


func _fixtures() -> Array:
	var out := []
	for f in DirAccess.get_files_at(DIR):
		if f.begins_with("save_") and f.ends_with(".json"):
			out.append(f)
	out.sort()
	return out


func _run() -> void:
	var fails := []
	var files := _fixtures()
	if files.is_empty():
		fails.append("no fixtures in " + DIR)
	for f in files:
		var path: String = DIR + f
		var errs := _check_sim(f, path)
		print("savecompat %s: %s" % [f, "ok" if errs.is_empty() else "FAIL " + ", ".join(errs)])
		fails.append_array(errs)
	# Full UI once per fixture: main.tscn reads user://autosave.json.
	for f in files:
		var errs := await _check_ui(f, DIR + f)
		print("savecompat ui %s: %s" % [f, "ok" if errs.is_empty() else "FAIL " + ", ".join(errs)])
		fails.append_array(errs)
	if fails.is_empty():
		print("SAVECOMPAT OK")
		quit(0)
	else:
		print("SAVECOMPAT FAIL ", "; ".join(fails))
		quit(1)


func _check_sim(name: String, path: String) -> Array:
	var errs := []
	Region.use(GameSim.region_of(path))
	var sim := GameSim.new()
	if not sim.load_from(path):
		return ["%s: load_from failed" % name]
	if int(sim.st.year) != EXPECT_YEAR:
		errs.append("%s: year %s != %d" % [name, str(sim.st.year), EXPECT_YEAR])
	var h0: int = sim.st.hist.size()
	for i in EXTRA_YEARS:
		sim.step()
	if sim.st.hist.size() != h0 + EXTRA_YEARS:
		errs.append("%s: hist %d -> %d, expected +%d" % [name, h0, sim.st.hist.size(), EXTRA_YEARS])
	var ap := float(sim.st.get("approval", -1.0))
	if is_nan(ap) or ap < 0.0 or ap > 100.0:
		errs.append("%s: approval %s out of range" % [name, str(ap)])
	var copy := "user://savecompat_roundtrip.json"
	sim.save_to(copy)
	Region.use(GameSim.region_of(copy))
	var sim2 := GameSim.new()
	if not sim2.load_from(copy):
		errs.append("%s: round-trip load failed" % name)
	elif int(sim2.st.year) != int(sim.st.year):
		errs.append("%s: round-trip year %s != %s" % [name, str(sim2.st.year), str(sim.st.year)])
	DirAccess.remove_absolute(copy)
	return errs


func _check_ui(name: String, path: String) -> Array:
	var errs := []
	DirAccess.copy_absolute(path, "user://autosave.json")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 40:
		await process_frame
	if m.sim == null or int(m.sim.st.year) != EXPECT_YEAR:
		errs.append("%s: UI year %s != %d" % [name, str(m.sim.st.year) if m.sim else "no sim", EXPECT_YEAR])
	m.queue_free()
	await process_frame
	DirAccess.remove_absolute("user://autosave.json")
	return errs
