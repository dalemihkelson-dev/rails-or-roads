extends RefCounted
## Original standalone infrastructure art. Local units; ground at y=0.
const Base = preload("res://map/vehicle_meshes.gd")
const STONE := Color(0.62, 0.67, 0.69)
const ROOF := Color(0.22, 0.31, 0.35)
const BRICK := Color(0.55, 0.32, 0.23)

static func station() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Base._box(st, Vector3(0, 0.008, 0), Vector3(0.15, 0.016, 0.34), STONE)
	Base._box(st, Vector3(0, 0.055, 0.04), Vector3(0.10, 0.078, 0.12), BRICK)
	Base._box(st, Vector3(0, 0.098, 0.04), Vector3(0.12, 0.012, 0.14), ROOF)
	Base._box(st, Vector3(0, 0.055, -0.022), Vector3(0.07, 0.032, 0.005), Base.GLASS, 3.0)
	for z in [-0.12, -0.05]:
		Base._box(st, Vector3(-0.05, 0.045, z), Vector3(0.009, 0.058, 0.009), ROOF)
		Base._box(st, Vector3(0.05, 0.045, z), Vector3(0.009, 0.058, 0.009), ROOF)
	Base._box(st, Vector3(0, 0.079, -0.085), Vector3(0.13, 0.008, 0.12), Color.WHITE)
	return st.commit()

static func industrial_warehouse() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Base._box(st, Vector3(0, 0.008, 0), Vector3(0.30, 0.016, 0.23), STONE)
	Base._box(st, Vector3(0, 0.063, 0), Vector3(0.26, 0.094, 0.19), BRICK)
	Base._box(st, Vector3(0, 0.115, 0), Vector3(0.27, 0.012, 0.20), ROOF)
	for x in [-0.08, 0.0, 0.08]:
		Base._box(st, Vector3(x, 0.047, -0.098), Vector3(0.052, 0.055, 0.006), Base.TRIM)
		Base._box(st, Vector3(x, 0.091, -0.098), Vector3(0.044, 0.013, 0.006), Base.GLASS, 3.0)
	Base._box(st, Vector3(0.09, 0.15, 0.055), Vector3(0.028, 0.07, 0.028), ROOF)
	return st.commit()
