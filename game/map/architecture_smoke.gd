extends SceneTree
## Run with Godot headless: --path game --script res://map/architecture_smoke.gd
const Art = preload("res://map/shared_architecture_study.gd")
const PROFILES = ["cottage", "terrace", "apartments", "office", "warehouse", "station"]
func _initialize() -> void:
	var failed := false
	var checked := 0
	for profile in PROFILES:
		for variant in range(3):
			var previous := 10000000
			for lod in range(3):
				var key := "%s_%d_%d" % [profile, variant, lod]
				var mesh := Art.model(key, 0.001)
				if mesh == null or mesh.get_surface_count() != 1:
					printerr("Invalid mesh: ", key)
					failed = true
					continue
				var count := mesh.surface_get_array_len(0)
				var bounds := mesh.get_aabb()
				if count <= 0 or count >= previous or count % 36 != 0 or absf(bounds.position.y) > 0.00001:
					printerr("Invalid geometry or LOD: ", key)
					failed = true
				previous = count
				checked += 1
	if Art.model("missing", 0.001) != null or Art.model("cottage_0_0", -1.0) != null:
		failed = true
	print("Architecture mesh checks: ", checked, "/54; failed=", failed)
	quit(1 if failed or checked != 54 else 0)
