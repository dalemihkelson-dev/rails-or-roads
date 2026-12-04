class_name VehicleMeshes
## Simple low-poly vehicles built in code: cars, vans, buses, boats and train
## cars, with windows, wheels, and head-, tail- and cabin lights that glow at
## night. Vertex colour white takes the instance colour (the paint); darker
## parts keep their own shade. UV2.x marks lamps: 1 headlight, 2 tail light,
## 3 lit window. Every model faces -Z.

const GLASS := Color(0.16, 0.2, 0.26)
const TYRE := Color(0.06, 0.06, 0.07)
const TRIM := Color(0.35, 0.36, 0.38)


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, lamp := 0.0) -> void:
	var h = s * .5
	var faces = [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o = c + n * h
		var uu = u * h
		var vv = v * h
		var q = [o - uu - vv, o + uu - vv, o + uu + vv, o - uu + vv]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2(lamp, 0))
			st.add_vertex(q[k])


static func _finish(st: SurfaceTool) -> ArrayMesh:
	return st.commit()


static func _wheels(st: SurfaceTool, w: float, l: float, r: float, axles: Array) -> void:
	for z in axles:
		for sx in [-1.0, 1.0]:
			_box(st, Vector3(sx * w * .5, r, z * l * .5), Vector3(w * .12, r * 2, r * 2), TYRE)


## A car about 0.026 wide and 0.05 long (map units).
static func car(w := .026, l := .05, h := .02) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r = h * .22
	_box(st, Vector3(0, r + h * .28, 0), Vector3(w, h * .5, l), Color.WHITE)                     # body
	_box(st, Vector3(0, r + h * .72, l * .05), Vector3(w * .86, h * .42, l * .52), GLASS)       # cabin glass
	_box(st, Vector3(0, r + h * .95, l * .05), Vector3(w * .8, h * .06, l * .46), Color.WHITE)  # roof
	_box(st, Vector3(0, r + h * .3, -l * .5 - .0008), Vector3(w * .8, h * .14, .0016), Color(1, .97, .9), 1.0)
	_box(st, Vector3(0, r + h * .3, l * .5 + .0008), Vector3(w * .8, h * .12, .0016), Color(.8, .1, .08), 2.0)
	_wheels(st, w * 1.02, l * .62, r, [-1.0, 1.0])
	return _finish(st)


## A box van for deliveries.
static func van(w := .028, l := .056, h := .03) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r = h * .16
	_box(st, Vector3(0, r + h * .5, l * .1), Vector3(w, h * .85, l * .8), Color.WHITE)
	_box(st, Vector3(0, r + h * .32, -l * .36), Vector3(w, h * .5, l * .28), Color.WHITE)
	_box(st, Vector3(0, r + h * .62, -l * .36), Vector3(w * .9, h * .26, l * .2), GLASS)
	_box(st, Vector3(0, r + h * .25, -l * .5 - .0008), Vector3(w * .8, h * .1, .0016), Color(1, .97, .9), 1.0)
	_box(st, Vector3(0, r + h * .25, l * .5 + .0008), Vector3(w * .8, h * .1, .0016), Color(.8, .1, .08), 2.0)
	_wheels(st, w * 1.02, l * .66, r, [-1.0, 1.0])
	return _finish(st)


## A city bus with a band of lit windows.
static func bus(w := .032, l := .1, h := .034) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r = h * .13
	_box(st, Vector3(0, r + h * .45, 0), Vector3(w, h * .8, l), Color.WHITE)
	_box(st, Vector3(0, r + h * .62, 0), Vector3(w + .0012, h * .28, l * .9), GLASS, 3.0)
	_box(st, Vector3(0, r + h * .62, -l * .5 - .0006), Vector3(w * .9, h * .3, .0012), GLASS, 3.0)
	_box(st, Vector3(0, r + h * .89, 0), Vector3(w * .7, h * .08, l * .3), TRIM)
	_box(st, Vector3(0, r + h * .2, -l * .5 - .0012), Vector3(w * .85, h * .08, .0016), Color(1, .97, .9), 1.0)
	_box(st, Vector3(0, r + h * .2, l * .5 + .0012), Vector3(w * .85, h * .08, .0016), Color(.8, .1, .08), 2.0)
	_wheels(st, w * 1.02, l * .7, r, [-1.0, 1.0])
	return _finish(st)


## A cabin cruiser: pointed white hull, a cabin with windows, a coloured stripe.
static func boat(w := .05, l := .12, h := .03) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hull = [Vector2(0, -l * .5), Vector2(w * .5, -l * .15), Vector2(w * .5, l * .5), Vector2(-w * .5, l * .5), Vector2(-w * .5, -l * .15)]
	var lo = h * .05
	var hi = h * .45
	# hull sides
	for i in hull.size():
		var a: Vector2 = hull[i]
		var b: Vector2 = hull[(i + 1) % hull.size()]
		var n = Vector3(b.y - a.y, 0, -(b.x - a.x)).normalized()
		for p in [Vector3(a.x, lo, a.y), Vector3(b.x, lo, b.y), Vector3(b.x, hi, b.y), Vector3(a.x, lo, a.y), Vector3(b.x, hi, b.y), Vector3(a.x, hi, a.y)]:
			st.set_color(Color(.97, .97, .98))
			st.set_normal(n)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(p)
	# deck
	for t in [[0, 1, 2], [0, 2, 3], [0, 3, 4]]:
		for k in t:
			st.set_color(Color(.78, .66, .5))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(Vector3(hull[k].x, hi, hull[k].y))
	_box(st, Vector3(0, hi + h * .06, l * .05), Vector3(w * 1.01, h * .1, l * .62), Color.WHITE)   # stripe in the owner's colour
	_box(st, Vector3(0, hi + h * .3, l * .1), Vector3(w * .7, h * .4, l * .38), Color(.97, .97, .98))
	_box(st, Vector3(0, hi + h * .32, l * .1), Vector3(w * .72, h * .16, l * .34), GLASS, 3.0)
	return _finish(st)


## One train car with a window band (lit at night).
static func train_car(w := .09, l := .16, h := .07) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, 0, 0), Vector3(w, h, l * .96), Color.WHITE)
	_box(st, Vector3(0, h * .12, 0), Vector3(w + .002, h * .32, l * .86), GLASS, 3.0)
	_box(st, Vector3(0, h * .52, 0), Vector3(w * .8, h * .06, l * .9), TRIM)
	_box(st, Vector3(0, -h * .5, 0), Vector3(w * .7, h * .1, l * .8), Color(.12, .12, .13))
	return _finish(st)


## The first mesh in a glTF model (for example one of Kenney's CC0 models),
## scaled so its longest side is `length` and turned to face -Z. Null when missing.
static func from_glb(path: String, length: float) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if not (ps is PackedScene):
		return null
	var n = ps.instantiate()
	var mi = _first_mesh(n)
	if mi == null:
		n.free()
		return null
	var src: Mesh = mi.mesh
	var aabb = src.get_aabb()
	var k = length / maxf(maxf(aabb.size.x, aabb.size.z), 1e-4)
	var xf = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(k, k, k)), Vector3.ZERO)
	xf.origin = -(xf.basis * Vector3(aabb.get_center().x, aabb.position.y, aabb.get_center().z))
	var out = ArrayMesh.new()
	for si in src.get_surface_count():
		var st = SurfaceTool.new()
		st.append_from(src, si, xf)
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mi.get_active_material(si))
	n.free()
	return out


static func _first_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and n.mesh:
		return n
	for c in n.get_children():
		var r = _first_mesh(c)
		if r:
			return r
	return null


## An island ferry: a wide double-deck boat (paint takes the instance colour on the trim).
static func ferry(w := .1, l := .26, h := .05) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_box(st, Vector3(0, h * .2, 0), Vector3(w, h * .4, l), Color(.95, .95, .96))
	_box(st, Vector3(0, h * .42, 0), Vector3(w * 1.01, h * .06, l * 1.01), Color.WHITE)
	_box(st, Vector3(0, h * .62, 0), Vector3(w * .86, h * .34, l * .8), Color(.95, .95, .96))
	_box(st, Vector3(0, h * .64, 0), Vector3(w * .88, h * .14, l * .76), GLASS, 3.0)
	_box(st, Vector3(0, h * .86, -l * .2), Vector3(w * .4, h * .16, l * .16), Color.WHITE)
	return _finish(st)


## A small twin-turboprop airliner, about 0.24 long; faces -Z.
static func plane(l := .24) -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w = l * .11
	_box(st, Vector3(0, w * .5, 0), Vector3(w, w, l), Color(.96, .96, .97))                          # fuselage
	_box(st, Vector3(0, w * .5, -l * .5 - .004), Vector3(w * .7, w * .7, .008), Color(.96, .96, .97))
	_box(st, Vector3(0, w * .85, -l * .02), Vector3(l * .95, w * .12, l * .1), Color(.9, .9, .92))   # high wing
	_box(st, Vector3(0, w * 1.3, l * .44), Vector3(w * .12, w * 1.2, l * .12), Color.WHITE)          # tail fin (paint)
	_box(st, Vector3(0, w * 1.85, l * .47), Vector3(l * .34, w * .1, l * .08), Color.WHITE)          # T-tail
	for sx in [-1.0, 1.0]:
		_box(st, Vector3(sx * l * .2, w * .65, -l * .08), Vector3(w * .45, w * .45, l * .2), Color(.85, .85, .88))  # engines
	_box(st, Vector3(0, w * .55, -l * .3), Vector3(w * 1.02, w * .18, l * .18), GLASS, 3.0)
	_box(st, Vector3(0, w * .4, -l * .52), Vector3(w * .3, w * .1, .004), Color(1, .97, .9), 1.0)
	return _finish(st)
