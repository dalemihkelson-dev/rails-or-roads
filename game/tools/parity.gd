extends SceneTree
const GameSim := preload("res://sim/sim.gd")
## Headless reference run, for comparing with the browser game.
## godot --headless --path game -s res://tools/parity.gd -- <seed> <years> <out.json>

func _init() -> void:
	var args = OS.get_cmdline_user_args()
	var seed = int(args[0]) if args.size() > 0 else 2026
	var years = int(args[1]) if args.size() > 1 else 100
	var out = args[2] if args.size() > 2 else "user://parity.json"
	var t0 = Time.get_ticks_msec()
	var sim = GameSim.new()
	sim.newGame(seed, 2026 + years)
	for i in years:
		sim.step()
	var f = FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": seed, "year": sim.st.year, "hist": sim.st.hist, "news": sim.st.news}))
	f.close()
	print("parity run: seed %d, %d years in %d ms -> %s" % [seed, years, Time.get_ticks_msec() - t0, out])
	quit(0)
