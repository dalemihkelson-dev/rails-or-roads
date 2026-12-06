extends SceneTree
## Validate all 54 era models, expected vertex count and decreasing LOD.
const Art = preload("res://map/shared_architecture_study.gd")
const DATA = preload("res://map/art/era_architecture_catalog.json")
const PROFILES = ["cottage", "terrace", "apartments", "office", "warehouse", "station"]
const ERAS = ["heritage", "midcentury", "modern"]
func _initialize() -> void:
	var failures := 0
	var checked := 0
	for era in ERAS:
		for profile in PROFILES:
			var previous := 10000000
			for lod in range(3):
				var key := "%s_%s_%d" % [era, profile, lod]
				var mesh := Art.era_model(key, 0.001)
				if mesh == null or mesh.get_surface_count() != 1:
					printerr("Missing mesh: ", key)
					failures += 1
					continue
				var expected := 0
				for part in DATA.data["models"][key]["parts"]:
					expected += 24 if part["kind"] == "gable" else 36
				var count := mesh.surface_get_array_len(0)
				if count != expected or count >= previous or absf(mesh.get_aabb().position.y) > 0.00001:
					printerr("Invalid mesh: ", key)
					failures += 1
				previous = count
				checked += 1
	print("Era mesh checks: ", checked, "/54, failures: ", failures)
	quit(1 if failures > 0 or checked != 54 else 0)
