extends RefCounted
## Opt-in original architecture study. Converts studio metre/Y-up box descriptors
## into a single vertex-coloured ArrayMesh, with map scale supplied by caller.
## Not connected to the live map. Cache returned meshes by key in future adapter.
const Base = preload("res://map/vehicle_meshes.gd")
const CATALOG = preload("res://map/art/architecture_catalog.json")
const ERA_CATALOG = preload("res://map/art/era_architecture_catalog.json")
const PALETTE := {
	"wood": Color(0.63, 0.50, 0.34),
	"brick": Color(0.56, 0.30, 0.21),
	"stone": Color(0.68, 0.67, 0.61),
	"roof": Color(0.23, 0.29, 0.32),
	"foundation": Color(0.45, 0.47, 0.48),
	"glass": Color(0.20, 0.33, 0.43),
	"door": Color(0.22, 0.17, 0.12),
	"slate": Color(0.24, 0.29, 0.37),
	"steel": Color(0.33, 0.43, 0.48),
	"concrete": Color(0.70, 0.68, 0.64),
}

static func _vec(raw: Variant) -> Vector3:
	if not raw is Array or raw.size() != 3:
		return Vector3(INF, INF, INF)
	for x in raw:
		if not (x is int or x is float) or not is_finite(float(x)):
			return Vector3(INF, INF, INF)
	return Vector3(float(raw[0]), float(raw[1]), float(raw[2]))

## Godot uses clockwise front faces. Reverse a triangle if its geometric
## cross product points along the intended outward normal.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, colour: Color) -> void:
	var points: Array[Vector3] = [a, b, c]
	if (b - a).cross(c - a).dot(normal) > 0.0:
		points = [a, c, b]
	for p in points:
		st.set_normal(normal.normalized())
		st.set_color(colour)
		st.set_uv(Vector2.ZERO)
		st.set_uv2(Vector2.ZERO)
		st.add_vertex(p)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, colour: Color) -> void:
	_tri(st, a, b, c, n, colour)
	_tri(st, a, c, d, n, colour)

static func _gable(st: SurfaceTool, pos: Vector3, size: Vector3, colour: Color) -> void:
	var half := size * 0.5
	var a := pos + Vector3(-half.x, -half.y, -half.z)
	var b := pos + Vector3(half.x, -half.y, -half.z)
	var c := pos + Vector3(0, half.y, -half.z)
	var d := pos + Vector3(-half.x, -half.y, half.z)
	var e := pos + Vector3(half.x, -half.y, half.z)
	var f := pos + Vector3(0, half.y, half.z)
	_tri(st, a, b, c, Vector3.FORWARD, colour)
	_tri(st, d, e, f, Vector3.BACK, colour)
	_quad(st, a, d, e, b, Vector3.DOWN, colour)
	_quad(st, a, c, f, d, Vector3(-size.y, half.x, 0), colour)
	_quad(st, b, e, f, c, Vector3(size.y, half.x, 0), colour)

static func from_scene(scene: Dictionary, units_per_metre: float) -> ArrayMesh:
	if not is_finite(units_per_metre) or units_per_metre <= 0.0 or units_per_metre > 1.0:
		return null
	if (scene.get("version") != 1 and scene.get("version") != 2) or scene.get("units") != "metres" or scene.get("up") != "Y":
		return null
	var parts: Variant = scene.get("parts")
	if not parts is Array or parts.size() < 2 or parts.size() > 180:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		if not part is Dictionary or part.get("kind") not in ["box", "gable"]:
			return null
		if part.get("kind") == "gable" and scene.get("version") != 2:
			return null
		var material: String = str(part.get("material", ""))
		if not PALETTE.has(material):
			return null
		var pos := _vec(part.get("position"))
		var size := _vec(part.get("size"))
		if not pos.is_finite() or not size.is_finite():
			return null
		if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0 or pos.y - size.y * 0.5 < -0.0001:
			return null
		if pos.abs().length() > 10000.0 or size.length() > 10000.0:
			return null
		var colour: Color = PALETTE[material]
		if part.get("kind") == "gable":
			_gable(st, pos * units_per_metre, size * units_per_metre, colour)
		else:
			Base._box(st, pos * units_per_metre, size * units_per_metre, colour, 3.0 if material == "glass" else 0.0)
	return st.commit()

static func model(key: String, units_per_metre: float) -> ArrayMesh:
	var data: Variant = CATALOG.data
	if not data is Dictionary or data.get("version") != 1:
		return null
	var models: Variant = data.get("models")
	if not models is Dictionary or not models.has(key) or not models[key] is Dictionary:
		return null
	return from_scene(models[key], units_per_metre)

static func era_model(key: String, units_per_metre: float) -> ArrayMesh:
	var data: Variant = ERA_CATALOG.data
	if not data is Dictionary or data.get("version") != 2:
		return null
	var models: Variant = data.get("models")
	if not models is Dictionary or not models.has(key) or not models[key] is Dictionary:
		return null
	return from_scene(models[key], units_per_metre)
