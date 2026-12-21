extends SceneTree
## Save-compatibility regression: every fixture in res://tools/fixtures/ (saves written by older
## commits of the game) must still load, keep playing, round-trip, and open in the full UI.
## godot --headless --path game -s res://tools/savecompat.gd
## Prints one line per fixture, then "SAVECOMPAT OK" or "SAVECOMPAT FAIL <reasons>" (exit 0/1).
## Regenerate a fixture only from the OLD commit (git worktree) so it stays genuinely old.
## It writes user://autosave.json, so it only runs in a DISPOSABLE profile: set RR_TEST_PROFILE=1
## and point the user dir at an empty temp folder, e.g.
##   XDG_DATA_HOME=$(mktemp -d) RR_TEST_PROFILE=1 godot --headless --path game -s res://tools/savecompat.gd
## Otherwise, or if user:// already holds any save/settings file, it refuses before writing
## anything ("SAVECOMPAT REFUSED", exit 2). CI checks that refusal against a planted autosave.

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


## Why this profile is not safe to write to, or "" when it is disposable.
## Static so perf.gd can use the same check before it plants a start save.
static func unsafe_profile() -> String:
	if OS.get_environment("RR_TEST_PROFILE") != "1":
		return "RR_TEST_PROFILE=1 is not set"
	for f in DirAccess.get_files_at("user://"):
		if f.get_extension() in ["json", "cfg", "save", "tres", "res"]:
			return "user:// already has " + f
	return ""


func _run() -> void:
	var why := unsafe_profile()
	if why != "":
		print("SAVECOMPAT REFUSED: %s. Run it in a disposable profile (see the header); nothing was written." % why)
		quit(2)
		return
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
	else:
		# more than the year, so a same-year fallback or a lossy save can't pass
		for k in ["year", "debt", "approval", "seed", "scn"]:
			if str(sim2.st.get(k)) != str(sim.st.get(k)):
				errs.append("%s: round-trip %s %s != %s" % [name, k, str(sim2.st.get(k)), str(sim.st.get(k))])
		if GameSim.region_of(copy) != GameSim.region_of(path):
			errs.append("%s: round-trip region %s != %s" % [name, GameSim.region_of(copy), GameSim.region_of(path)])
		# career rules and funding deals (saves from sim_v8/v9 on) survive too
		var deal_ids := func(g) -> Array: return g.deals_active().map(func(d): return "%s %d %.6f" % [d.id, int(d.by), float(d.paid)])
		if sim2.rules() != sim.rules() or deal_ids.call(sim2) != deal_ids.call(sim):
			errs.append("%s: round-trip career rules or deals changed" % name)
		for id in sim.st.proj:
			if sim2.st.proj.get(id, {}).get("status") != sim.st.proj[id].status:
				errs.append("%s: round-trip project %s status changed" % [name, id])
				break
	DirAccess.remove_absolute(copy)
	return errs


func _check_ui(name: String, path: String) -> Array:
	var errs := []
	if DirAccess.copy_absolute(path, "user://autosave.json") != OK or FileAccess.get_file_as_bytes("user://autosave.json") != FileAccess.get_file_as_bytes(path):
		return ["%s: could not copy fixture to user://autosave.json" % name]
	Region.use(GameSim.region_of(path))
	var ref := GameSim.new()
	ref.load_from(path)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 40:
		await process_frame
	if m.sim == null or int(m.sim.st.year) != EXPECT_YEAR:
		errs.append("%s: UI year %s != %d" % [name, str(m.sim.st.year) if m.sim else "no sim", EXPECT_YEAR])
	elif Region.id != GameSim.region_of(path) or str(m.sim.st.debt) != str(ref.st.debt) or str(m.sim.st.get("seed")) != str(ref.st.get("seed")):
		errs.append("%s: UI did not open the fixture itself (region %s, debt %s vs %s)" % [name, Region.id, str(m.sim.st.debt), str(ref.st.debt)])
	m.queue_free()
	await process_frame
	return errs
