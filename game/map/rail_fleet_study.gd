extends RefCounted
## Original experimental rail fleet meshes. Not wired to production.
## Centered like VehicleMeshes.train_car; forward is -Z; UV2.x follows existing lamps.
const Base = preload("res://map/vehicle_meshes.gd")

static func commuter_emu() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Base._box(st, Vector3(0, 0, 0), Vector3(0.09, 0.07, 0.1536), Color.WHITE, 0.0)
	Base._box(st, Vector3(0, 0.0084, 0), Vector3(0.092, 0.0224, 0.125), Base.GLASS, 3.0)
	Base._box(st, Vector3(0, 0.0364, 0), Vector3(0.072, 0.0042, 0.144), Base.TRIM, 0.0)
	Base._box(st, Vector3(0, -0.035, 0), Vector3(0.063, 0.007, 0.128), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, 0.011, -0.0775), Vector3(0.065, 0.025, 0.004), Base.GLASS, 3.0)
	Base._box(st, Vector3(-0.026, -0.015, -0.079), Vector3(0.012, 0.009, 0.003), Color(1.0, 0.97, 0.9), 1.0)
	Base._box(st, Vector3(0.026, -0.015, -0.079), Vector3(0.012, 0.009, 0.003), Color(1.0, 0.97, 0.9), 1.0)
	Base._box(st, Vector3(-0.026, -0.015, 0.079), Vector3(0.009, 0.008, 0.003), Color(0.8, 0.1, 0.08), 2.0)
	Base._box(st, Vector3(0.026, -0.015, 0.079), Vector3(0.009, 0.008, 0.003), Color(0.8, 0.1, 0.08), 2.0)
	Base._box(st, Vector3(0, 0.041, 0), Vector3(0.035, 0.006, 0.045), Base.TRIM, 0.0)
	return st.commit()

static func freight_wagon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Base._box(st, Vector3(0, -0.026, 0), Vector3(0.09, 0.014, 0.154), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, 0.006, 0), Vector3(0.084, 0.047, 0.143), Color.WHITE, 0.0)
	Base._box(st, Vector3(0, 0.032, 0), Vector3(0.086, 0.005, 0.145), Base.TRIM, 0.0)
	Base._box(st, Vector3(-0.043, 0.005, -0.035), Vector3(0.004, 0.046, 0.006), Base.TRIM, 0.0)
	Base._box(st, Vector3(0.043, 0.005, -0.035), Vector3(0.004, 0.046, 0.006), Base.TRIM, 0.0)
	Base._box(st, Vector3(-0.043, 0.005, 0.035), Vector3(0.004, 0.046, 0.006), Base.TRIM, 0.0)
	Base._box(st, Vector3(0.043, 0.005, 0.035), Vector3(0.004, 0.046, 0.006), Base.TRIM, 0.0)
	Base._box(st, Vector3(0, -0.038, -0.047), Vector3(0.065, 0.012, 0.025), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, -0.038, 0.047), Vector3(0.065, 0.012, 0.025), Base.TYRE, 0.0)
	return st.commit()

static func heritage_locomotive() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Base._box(st, Vector3(0, -0.026, 0), Vector3(0.086, 0.018, 0.153), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, 0.003, -0.025), Vector3(0.062, 0.044, 0.09), Color.WHITE, 0.0)
	Base._box(st, Vector3(0, 0.033, -0.025), Vector3(0.049, 0.015, 0.084), Color.WHITE, 0.0)
	Base._box(st, Vector3(0, 0.019, 0.043), Vector3(0.08, 0.066, 0.053), Color.WHITE, 0.0)
	Base._box(st, Vector3(0, 0.055, 0.043), Vector3(0.086, 0.008, 0.059), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, 0.032, 0.014), Vector3(0.06, 0.022, 0.004), Base.GLASS, 3.0)
	Base._box(st, Vector3(0, 0.04, -0.059), Vector3(0.022, 0.025, 0.022), Base.TYRE, 0.0)
	Base._box(st, Vector3(0, 0.007, -0.074), Vector3(0.021, 0.02, 0.006), Color(1.0, 0.97, 0.9), 1.0)
	Base._box(st, Vector3(0, -0.015, -0.079), Vector3(0.088, 0.012, 0.006), Base.TRIM, 0.0)
	Base._box(st, Vector3(-0.044, -0.029, -0.049), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	Base._box(st, Vector3(0.044, -0.029, -0.049), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	Base._box(st, Vector3(-0.044, -0.029, 0), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	Base._box(st, Vector3(0.044, -0.029, 0), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	Base._box(st, Vector3(-0.044, -0.029, 0.049), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	Base._box(st, Vector3(0.044, -0.029, 0.049), Vector3(0.012, 0.03, 0.03), Base.TYRE, 0.0)
	return st.commit()

