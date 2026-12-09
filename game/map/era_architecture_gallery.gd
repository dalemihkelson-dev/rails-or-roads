extends SceneTree
## Standalone visual review. Run: godot --path game --script res://map/era_architecture_gallery.gd
## Press 1/2/3 to view near/medium/far geometry; Escape quits.
const Art = preload("res://map/shared_architecture_study.gd")
const PROFILES = ["cottage", "terrace", "apartments", "office", "warehouse", "station"]
const ERAS = ["heritage", "midcentury", "modern"]
var stage: Node3D
var buildings: Node3D
var info: Label
var material: StandardMaterial3D
var current_lod := 0

func _initialize() -> void:
	_build.call_deferred()

func _build() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.13, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.96)
	env.ambient_light_energy = 0.5
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	stage.add_child(sun)
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(300, 0.4, 170)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.position = Vector3(0, -0.2, 0)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.25, 0.29, 0.28)
	floor_node.material_override = floor_mat
	stage.add_child(floor_node)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 225.0
	camera.far = 1500.0
	camera.position = Vector3(100, 180, 260)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 8, 0), Vector3.UP)
	camera.make_current()
	material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.82
	buildings = Node3D.new()
	stage.add_child(buildings)
	var ui := CanvasLayer.new()
	stage.add_child(ui)
	info = Label.new()
	info.position = Vector2(16, 12)
	info.add_theme_font_size_override("font_size", 20)
	ui.add_child(info)
	_refresh()

func _refresh() -> void:
	for child in buildings.get_children():
		buildings.remove_child(child)
		child.queue_free()
	var vertices := 0
	for y in range(ERAS.size()):
		for x in range(PROFILES.size()):
			var key := "%s_%s_%d" % [ERAS[y], PROFILES[x], current_lod]
			var mesh := Art.era_model(key, 1.0)
			if mesh == null:
				printerr("Missing gallery model ", key)
				continue
			var instance := MeshInstance3D.new()
			instance.mesh = mesh
			instance.material_override = material
			instance.position = Vector3((x - 2.5) * 46.0, 0, (y - 1.0) * 53.0)
			buildings.add_child(instance)
			vertices += mesh.surface_get_array_len(0)
	info.text = "Architecture study | LOD %d | %d triangles | 1/2/3 switch detail | Esc exit\nRows: heritage / midcentury / modern. Columns: cottage / terrace / apartments / office / warehouse / station." % [current_lod, vertices / 3]

func _process(_delta: float) -> bool:
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		quit()
		return true
	var selected := current_lod
	if Input.is_physical_key_pressed(KEY_1):
		selected = 0
	elif Input.is_physical_key_pressed(KEY_2):
		selected = 1
	elif Input.is_physical_key_pressed(KEY_3):
		selected = 2
	if selected != current_lod and is_instance_valid(buildings):
		current_lod = selected
		_refresh()
	return false
