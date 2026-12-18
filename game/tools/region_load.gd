extends SceneTree
## Loading a named save from another region switches region and reloads the scene, and the old
## game's rollback checkpoints are cleared (Codex review on PR 29: it used to pair Kestrel state
## with GTHA tables and crash). Writes saves, so like savecompat.gd it only runs in a disposable
## profile:  XDG_DATA_HOME=$(mktemp -d) RR_TEST_PROFILE=1 godot --headless --path game -s res://tools/region_load.gd
func _w(n):
	for i in n: await process_frame
func _initialize() -> void: _run()
func _run() -> void:
	if OS.get_environment("RR_TEST_PROFILE") != "1" or FileAccess.file_exists("user://autosave.json"):
		print("XLOAD REFUSED: needs RR_TEST_PROFILE=1 and an empty profile; nothing was written.")
		quit(2)
		return
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await _w(20)
	m._close_modal()
	m._advance(2)
	await _w(5)
	var rb0 = m.saves._rollback_files().size()
	print("start region ", Region.id, " year ", m.sim.st.year, " rollback files ", rb0)
	# a Kestrel save on disk
	Region.use("kestrel")
	var ks = GameSim.new()
	ks.newGame(5, 2040, {})
	ks.step()
	ks.save_to("user://k_named.json")
	Region.use("gtha")
	m.saves._load_path("user://k_named.json")
	await _w(30)
	var m2 = current_scene
	print("after load: region ", Region.id, " scene sim region file ", GameSim.region_of(m2.SAVE_PATH), " year ", m2.sim.st.year, " k_xb in proj ", m2.sim.st.proj.has("k_xb"), " rollback files ", m2.saves._rollback_files().size(), " new scene ", m2 != m)
	var ok = Region.id == "kestrel" and m2.sim.st.proj.has("k_xb") and m2 != m and rb0 > 0
	print("XLOAD ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)
