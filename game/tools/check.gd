extends SceneTree
## Compiles every script in dependency order so the first real error in each shows up.

const ORDER := ["res://sim/js.gd", "res://sim/sim_core.gd", "res://sim/sim_v3.gd", "res://sim/sim_v4.gd", "res://sim/sim_v6.gd", "res://sim/sim_v7.gd", "res://sim/sim.gd",
	"res://ui/region.gd", "res://ui/ui.gd", "res://ui/chart.gd", "res://ui/audio.gd", "res://ui/advisors.gd", "res://ui/tutorial.gd", "res://ui/places.gd", "res://map/shaders.gd", "res://map/waterway.gd", "res://map/harbour.gd", "res://map/festivals.gd", "res://map/vehicle_meshes.gd", "res://map/street_life.gd", "res://map/citizens.gd", "res://map/line_layer.gd", "res://map/world.gd", "res://map/map_view.gd", "res://map/city3d.gd", "res://app/saves.gd", "res://app/paper.gd", "res://app/drawing.gd", "res://app/settings.gd", "res://app/dialogs.gd", "res://app/capital_queue.gd", "res://app/line_forecast.gd", "res://app/panes.gd", "res://main.gd",
	"res://tools/parity.gd", "res://tools/smoke.gd", "res://tools/forecast_shot.gd", "res://tools/shots.gd"]


func _initialize() -> void:
	var bad := 0
	for p in ORDER:
		print("checking ", p)
		var s = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		if s == null or not s.can_instantiate():
			print("FAILED ", p)
			bad += 1
	print("CHECK DONE, failures: ", bad)
	quit(1 if bad else 0)
