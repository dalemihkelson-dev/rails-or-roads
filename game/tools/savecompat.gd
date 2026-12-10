extends SceneTree
## Save-compatibility regression: every fixture in res://tools/fixtures/ (saves written by older
## commits of the game) must still load, keep playing, round-trip, and open in the full UI.
## godot --headless --path game -s res://tools/savecompat.gd
## Prints one line per fixture, then "SAVECOMPAT OK" or "SAVECOMPAT FAIL <reasons>" (exit 0/1).
## Regenerate a fixture only from the OLD commit (git worktree) so it stays genuinely old.
## Safe on a real profile: every file in user:// is snapshotted first and put back byte for byte
## at the end (files the run created are removed). A sentinel autosave is planted when there is
## none, and the run fails if any snapshotted file did not come back unchanged.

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


const SENTINEL := "{\"savecompat_sentinel\": 1}"
var _snap := {}


func _user_files() -> Array:
	var out := []
	for f in DirAccess.get_files_at("user://"):
		out.append("user://" + f)
	return out


func _snapshot() -> void:
	if not FileAccess.file_exists("user://autosave.json"):
		var w = FileAccess.open("user://autosave.json", FileAccess.WRITE)
		w.store_string(SENTINEL)
		w.close()
	for f in _user_files():
		_snap[f] = FileAccess.get_file_as_bytes(f)


## Puts user:// back as it was; returns files that could not be restored exactly.
func _restore() -> Array:
	var bad := []
	for f in _user_files():
		if not _snap.has(f):
			DirAccess.remove_absolute(f)
	for f in _snap:
		var w = FileAccess.open(f, FileAccess.WRITE)
		if w == null:
			bad.append(f)
			continue
		w.store_buffer(_snap[f])
		w.close()
		if FileAccess.get_file_as_bytes(f) != _snap[f]:
			bad.append(f)
	if FileAccess.get_file_as_string("user://autosave.json") == SENTINEL:
		DirAccess.remove_absolute("user://autosave.json")
	return bad


func _run() -> void:
	_snapshot()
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
	var bad := _restore()
	if bad.size():
		fails.append("user files not restored exactly: " + ", ".join(bad))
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
