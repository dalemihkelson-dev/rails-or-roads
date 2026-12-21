extends SceneTree
## Frame budget: sweeps the 3D city camera, reports frame time, draw calls and primitives.
## xvfb-run godot --path game --rendering-method forward_plus -s res://tools/perf.gd -- <out dir> [region]
## Gate: draw calls and primitives against perf_budget.json (deterministic); frame time only
## fails past time_factor x baseline since CI is software-rendered. "calibrate": true = report only.
## Every region is held to the same budget. Region 1 (gtha, the default) opens as before.
## Another region (e.g. kestrel) needs a start save in user://autosave.json, so it only runs in a
## DISPOSABLE profile, with the same rule as savecompat.gd:
##   XDG_DATA_HOME=$(mktemp -d) RR_TEST_PROFILE=1 xvfb-run -a godot --path game -s res://tools/perf.gd -- <out dir> kestrel
## Otherwise it refuses before writing anything ("PERF REFUSED", exit 2).

const Region = preload("res://ui/region.gd")
const GameSim = preload("res://sim/sim.gd")
const SaveCompat = preload("res://tools/savecompat.gd")
const SAVE_PATH := "user://autosave.json"  # the save main.tscn opens (main.gd SAVE_PATH)
const FRAMES_PER_VIEW := 8  # CI renders in software (~1 s a frame): keep the sweep short
# lo, la, dist, yaw, pitch, tod: an overview, downtown from 30 / 6 / 22 (night), a second dense spot
const VIEWS := {
	"gtha": [
		[-79.60, 43.75, 420, -20, 52, 13.0],
		[-79.385, 43.645, 30, -25, 40, 15.0],
		[-79.385, 43.648, 6, -40, 30, 17.5],
		[-79.385, 43.648, 22, -30, 38, 22.0],
		[-79.398, 43.706, 5, -30, 40, 7.0],
	],
	# Kestrel Bay: region overview and town view from its region.json, downtown at the city hall
	# landmark, the second spot at the dome landmark (both inside the downtown cordon)
	"kestrel": [
		[-79.33781, 43.88489, 300, -20, 52, 13.0],
		[-79.396, 43.834, 30, -25, 40, 15.0],
		[-79.396, 43.836, 6, -40, 30, 17.5],
		[-79.396, 43.836, 22, -30, 38, 22.0],
		[-79.405, 43.852, 5, -30, 40, 7.0],
	],
}


func _initialize() -> void:
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _place(m, v: Array) -> void:
	var c = m.city3d
	var p: Vector2 = m.map.world.P(v[0], v[1])
	c.follow = -1
	c.t_target = Vector3(p.x, 0, p.y)
	c.target = c.t_target
	c.t_dist = v[2]
	c.dist = v[2]
	c.t_yaw = deg_to_rad(v[3])
	c.yaw = c.t_yaw
	c.pitch = deg_to_rad(v[4])
	c.tod = v[5]
	c.daynight = false
	c._apply_daylight()


## Plants a fresh start save for region rid, so main.tscn opens in that region.
## Returns why the profile is unsafe (nothing written), or "" once the save is written.
func _plant_start(rid: String) -> String:
	var why: String = SaveCompat.unsafe_profile()
	if why != "":
		return why
	Region.use(rid)
	var s := GameSim.new()
	s.newGame(2026, 2050, {"role": {"kind": "chief", "stakes": true}})
	s.save_to(SAVE_PATH)
	return ""


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() else "/tmp"
	var rid: String = args[1] if args.size() > 1 else Region.DEFAULT
	if not VIEWS.has(rid):
		print("PERF FAIL: no camera views for region '%s' (add them to VIEWS)" % rid)
		quit(1)
		return
	if rid != Region.DEFAULT:
		var why := _plant_start(rid)
		if why != "":
			print("PERF REFUSED: %s. Run it in a disposable profile (see the header); nothing was written." % why)
			quit(2)
			return
	root.size = Vector2i(1600, 900)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await _wait(30)
	m._close_modal()
	m._advance(12)
	await _wait(5)
	m._close_modal()
	if not m.city3d.visible:
		await m._toggle_3d()
	await _wait(20)
	m.tabs.visible = false
	m.sim.st.clock.day = 190
	m.city3d.set_weather("clear", 1)
	m.city3d.ground_snow = 0.0
	var times: Array = []
	var calls := 0.0
	var prims := 0.0
	if Region.id != rid:
		print("PERF FAIL: the game opened region %s, not %s" % [Region.id, rid])
		quit(1)
		return
	for v in VIEWS[rid]:
		_place(m, v)
		await _wait(4)  # let streaming and shaders settle
		for i in FRAMES_PER_VIEW:
			var t0 := Time.get_ticks_usec()
			await process_frame
			await RenderingServer.frame_post_draw
			times.append((Time.get_ticks_usec() - t0) / 1000.0)
			calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	times.sort()
	var n := times.size()
	var sum := 0.0
	for t in times:
		sum += t
	var res := {
		"avg_ms": snappedf(sum / n, 0.01),
		"p95_ms": snappedf(times[int(n * 0.95)], 0.01),
		"draw_calls": int(calls / n),
		"prims": int(prims / n),
	}
	print("PERF avg_ms=%s p95_ms=%s draw_calls=%s prims=%s region=%s" % [res.avg_ms, res.p95_ms, res.draw_calls, res.prims, rid])
	var fname := "perf.json" if rid == Region.DEFAULT else "perf-%s.json" % rid
	var f := FileAccess.open(out + "/" + fname, FileAccess.WRITE)
	f.store_string(JSON.stringify(res, "\t"))
	f.close()
	quit(_gate(res))


func _gate(res: Dictionary) -> int:
	var b = JSON.parse_string(FileAccess.get_file_as_string("res://tools/perf_budget.json"))
	if b == null:
		print("PERF FAIL: cannot read perf_budget.json")
		return 1
	if b.get("calibrate", false):
		print("PERF calibrate mode: report only. Put these numbers in perf_budget.json and clear calibrate.")
		return 0
	var bad: Array = []
	for k in ["draw_calls", "prims"]:
		if res[k] > b[k] * (1.0 + b.headroom):
			bad.append("%s %s > budget %s (+%d%%)" % [k, res[k], b[k], int(b.headroom * 100)])
	if res.avg_ms > b.avg_ms * b.time_factor:
		bad.append("avg_ms %s > %sx baseline %s" % [res.avg_ms, b.time_factor, b.avg_ms])
	for s in bad:
		print("PERF FAIL: ", s)
	return 1 if bad.size() else 0
