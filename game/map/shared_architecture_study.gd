extends RefCounted
## Opt-in original architecture study. Converts studio metre/Y-up box descriptors
## into a single vertex-coloured ArrayMesh, with map scale supplied by caller.
## Not connected to the live map. Cache returned meshes by key in future adapter.
const Base = preload("res://map/vehicle_meshes.gd")
const CATALOG = preload("res://map/art/architecture_catalog.json")
const PALETTE := {
	"wood": Color(0.63, 0.50, 0.34),
	"brick": Color(0.56, 0.30, 0.21),
	"stone": Color(0.68, 0.67, 0.61),
	"roof": Color(0.23, 0.29, 0.32),
	"foundation": Color(0.45, 0.47, 0.48),
	"glass": Color(0.20, 0.33, 0.43),
	"door": Color(0.22, 0.17, 0.12),
}

static func _vec(raw: Variant) -> Vector3:
	if not raw is Array or raw.size() != 3:
		return Vector3(INF, INF, INF)
	for x in raw:
		if not (x is int or x is float) or not is_finite(float(x)):
			return Vector3(INF, INF, INF)
	return Vector3(float(raw[0]), float(raw[1]), float(raw[2]))

static func from_scene(scene: Dictionary, units_per_metre: float) -> ArrayMesh:
	if not is_finite(units_per_metre) or units_per_metre <= 0.0 or units_per_metre > 1.0:
		return null
	if scene.get("version") != 1 or scene.get("units") != "metres" or scene.get("up") != "Y":
		return null
	var parts: Variant = scene.get("parts")
	if not parts is Array or parts.size() < 2 or parts.size() > 160:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts:
		if not part is Dictionary or part.get("kind") != "box":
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
