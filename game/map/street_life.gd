extends Node3D
const KitMesh := preload("res://map/kit_mesh.gd")
const VehicleMeshes := preload("res://map/vehicle_meshes.gd")
const GameSim := preload("res://sim/sim.gd")
## Street-level life around the camera: people walking the sidewalks between
## shops, cafés, schools, gyms and cinemas (going inside for a while, then
## heading somewhere else), plus cars parked along side streets (moving traffic is all real
## people from citizens.gd). Only the area near
## the camera is populated, so it costs nothing when zoomed out.

const World := preload("res://map/world.gd")

var city: Node                 # the 3D city (for ways, roads and the vehicle material)
var minor: Array = []          # side streets: [{pts: PackedVector2Array, mid: Vector2}]
var walks: Array = []          # sidewalks in use: [{pts: PackedVector3Array, cum, len}]
var pois: Array = []           # [{walk, s, kind, node}]
var people: Array = []
var lcars: Array = []
var ped_mm: MultiMesh
var car_mm: MultiMesh
var center = Vector2(INF, INF)
var poi_root: Node3D
var rng = RandomNumberGenerator.new()

const RADIUS := 2.6            # map units around the camera (about 360 m)
const MAX_PEOPLE := 900
const MAX_CARS := 260
const SHOW_DIST := 12.0
const KINDS := [
	["shop", "🛒", Color("#e8833a")], ["cafe", "☕", Color("#a0673d")], ["school", "🎓", Color("#3a7be8")],
	["cinema", "🎬", Color("#b04ad8")], ["gym", "🏋", Color("#2fa36b")], ["library", "📚", Color("#5a6fd0")],
	["restaurant", "🍜", Color("#d84a4a")], ["grocer", "🥖", Color("#c9a227")], ["bar", "🍺", Color("#d0902a")], ["clinic", "➕", Color("#e04848")]]
const CLOTHES := [Color("#2d3e50"), Color("#c0392b"), Color("#27ae60"), Color("#f1c40f"), Color("#8e44ad"), Color("#ecf0f1"), Color("#e67e22"), Color("#16a085"), Color("#34495e"), Color("#d35400"), Color("#7f8c8d"), Color("#2980b9")]


func setup(c: Node) -> void:
	city = c
	rng.seed = 99
	for a in city.world.osm.roads.r[3]:
		var pts: PackedVector2Array = city.world._dec(a, 1, 10)
		if pts.size() >= 2:
			minor.append({"pts": pts, "mid": pts[int(pts.size() / 2)]})
	for a in city.world.osm.roads.r[2]:
		var pts: PackedVector2Array = city.world._dec(a, 1, 10)
		if pts.size() >= 2:
			minor.append({"pts": pts, "mid": pts[int(pts.size() / 2)], "art": true})
	var person = CapsuleMesh.new()
	person.radius = .0035
	person.height = .014
	person.radial_segments = 6
	person.rings = 2
	ped_mm = MultiMesh.new()
	ped_mm.transform_format = MultiMesh.TRANSFORM_3D
	ped_mm.use_colors = true
	ped_mm.use_custom_data = true
	ped_mm.mesh = person
	ped_mm.instance_count = MAX_PEOPLE
	ped_mm.visible_instance_count = 0
	var pmi = MultiMeshInstance3D.new()
	pmi.multimesh = ped_mm
	pmi.material_override = city.veh_mat
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pmi)
	var cb = KitMesh.bake("res://assets/ext/cars/suv.glb", {"length": .032, "paint": true, "lamps": true, "tris": 600})
	if cb == null:
		cb = VehicleMeshes.car(.016, .032, .013)
	car_mm = MultiMesh.new()
	car_mm.transform_format = MultiMesh.TRANSFORM_3D
	car_mm.use_colors = true
	car_mm.use_custom_data = true
	car_mm.mesh = cb
	car_mm.instance_count = MAX_CARS
	car_mm.visible_instance_count = 0
	var cmi = MultiMeshInstance3D.new()
	cmi.multimesh = car_mm
	cmi.material_override = city.veh_mat
	add_child(cmi)
	poi_root = Node3D.new()
	add_child(poi_root)


static func _sidewalk(pts: PackedVector2Array, off: float, y: float) -> Dictionary:
	var p3 = PackedVector3Array()
	var cum = PackedFloat32Array()
	var L = 0.0
	for i in pts.size():
		var d1: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 else Vector2.ZERO
		var d2: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < pts.size() - 1 else Vector2.ZERO
		var d = (d1 + d2).normalized()
		if d == Vector2.ZERO:
			d = d1 if d1 != Vector2.ZERO else d2
		var q: Vector2 = pts[i] + Vector2(-d.y, d.x) * off
		if i > 0:
			L += Vector2(p3[i - 1].x, p3[i - 1].z).distance_to(q)
		p3.append(Vector3(q.x, y, q.y))
		cum.append(L)
	return {"pts": p3, "cum": cum, "len": L}


static func _at(w: Dictionary, s: float) -> Array:
	var cum: PackedFloat32Array = w.cum
	var k = 1
	while k < cum.size() - 1 and cum[k] < s:
		k += 1
	var a: Vector3 = w.pts[k - 1]
	var b: Vector3 = w.pts[k]
	var seg = maxf(cum[k] - cum[k - 1], 1e-5)
	return [a.lerp(b, clampf((s - cum[k - 1]) / seg, 0, 1)), (b - a).normalized()]


## Fill the streets around a new spot with shops and people.
func _populate(c: Vector2) -> void:
	center = c
	walks = []
	pois = []
	people = []
	lcars = []
	for n in poi_root.get_children():
		n.queue_free()
	var roads = []
	for m in minor:
		if m.mid.distance_to(c) < RADIUS:
			roads.append(m)
	if roads.is_empty():
		ped_mm.visible_instance_count = 0
		car_mm.visible_instance_count = 0
		return
	var drive = []
	for m in roads:
		var off = .05 if m.get("art") else .034
		for sgn in [1.0, -1.0]:
			var w = _sidewalk(m.pts, off * sgn, .052)
			if w.len > .05:
				walks.append(w)
				# places along this side of the street
				var s = rng.randf_range(.05, .25)
				while s < w.len - .03:
					if rng.randf() < .55:
						var kd = KINDS[rng.randi() % KINDS.size()]
						var at = _at(w, s)
						var out = Vector3(-at[1].z, 0, at[1].x) * sgn
						var poi = {"walk": walks.size() - 1, "s": s, "kind": kd[0]}
						_sign(at[0] + out * .022, at[1], kd)
						pois.append(poi)
					s += rng.randf_range(.12, .3)
		if not m.get("art"):
			drive.append(_sidewalk(m.pts, 0.0, .042))
	var tod: float = city.tod
	var busy = clampf(1.0 - absf(tod - 14.0) / 11.0, 0.15, 1.0)
	var np = mini(MAX_PEOPLE, int(walks.size() * 9 * busy))
	for i in np:
		var wi = rng.randi() % walks.size()
		var w = walks[wi]
		people.append({"w": wi, "s": rng.randf() * w.len, "dir": 1.0 if rng.randf() < .5 else -1.0, "v": rng.randf_range(.045, .09), "goal": -1, "inside": 0.0, "bob": rng.randf() * TAU})
		ped_mm.set_instance_color(i, CLOTHES[rng.randi() % CLOTHES.size()])
		ped_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
		_pick_goal(people[i])
	ped_mm.visible_instance_count = np
	var nc = 0
	if drive.size():
		nc = mini(MAX_CARS, int(drive.size() * 2.5))
	for i in nc:
		var w = drive[rng.randi() % drive.size()]
		var dir = 1.0 if rng.randf() < .5 else -1.0
		lcars.append({"w": w, "s": rng.randf() * w.len, "dir": dir, "v": 0.0, "park": true})
		car_mm.set_instance_color(i, city.CAR_COLS[rng.randi() % city.CAR_COLS.size()])
		car_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	car_mm.visible_instance_count = nc


func _sign(p: Vector3, dir: Vector3, kd: Array) -> void:
	# a little storefront awning in the place's colour, and an icon above it
	var aw = MeshInstance3D.new()
	var bm = BoxMesh.new()
	bm.size = Vector3(.03, .004, .012)
	aw.mesh = bm
	var m = StandardMaterial3D.new()
	m.albedo_color = kd[2]
	m.emission_enabled = true
	m.emission = kd[2]
	m.emission_energy_multiplier = 0.6
	aw.material_override = m
	aw.position = p + Vector3(0, .016, 0)
	if dir.length() > .1:
		aw.basis = Basis.looking_at(Vector3(-dir.z, 0, dir.x), Vector3.UP)
	poi_root.add_child(aw)
	var lb = Label3D.new()
	lb.text = kd[1]
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.fixed_size = true
	lb.pixel_size = 0.0008
	lb.font_size = 28
	lb.outline_size = 6
	lb.position = p + Vector3(0, .035, 0)
	poi_root.add_child(lb)


func _pick_goal(p: Dictionary) -> void:
	# head for a place on the same sidewalk if there is one, else just stroll
	var opts = []
	for k in pois.size():
		if pois[k].walk == p.w:
			opts.append(k)
	if opts.size() and rng.randf() < .8:
		p.goal = opts[rng.randi() % opts.size()]
		p.dir = 1.0 if pois[p.goal].s > p.s else -1.0
	else:
		p.goal = -1


func update(delta: float, target: Vector3, dist: float) -> void:
	if dist > SHOW_DIST:
		visible = false
		return
	visible = true
	var c = Vector2(target.x, target.z)
	if c.distance_to(center) > RADIUS * .55:
		_populate(c)
	if walks.is_empty():
		return
	for i in people.size():
		var p = people[i]
		var w = walks[p.w]
		if p.inside > 0:
			p.inside -= delta
			if p.inside <= 0:
				_pick_goal(p)
			ped_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(.001, .001, .001)), Vector3(0, -5, 0)))
			continue
		p.s += p.dir * p.v * delta
		if p.goal >= 0 and absf(p.s - pois[p.goal].s) < .006:
			# going in: shopping, class, a movie or a workout
			p.inside = rng.randf_range(4.0, 14.0)
			continue
		if p.s < 0 or p.s > w.len:
			p.dir = -p.dir
			p.s = clampf(p.s, 0, w.len)
			if rng.randf() < .5:
				p.w = rng.randi() % walks.size()
				p.s = rng.randf() * walks[p.w].len
				_pick_goal(p)
		var at = _at(w, p.s)
		p.bob += delta * 9.0
		var pos: Vector3 = at[0] + Vector3(0, .007 + absf(sin(p.bob)) * .0012, 0)
		var d: Vector3 = at[1] * p.dir
		var b = Basis.looking_at(d, Vector3.UP) if d.length() > .1 else Basis()
		ped_mm.set_instance_transform(i, Transform3D(b, pos))
	for i in lcars.size():
		var c2 = lcars[i]
		var w2 = c2.w
		if not c2.park:
			c2.s = fposmod(c2.s + c2.dir * c2.v * delta, w2.len)
		var at2 = _at(w2, c2.s)
		var d2: Vector3 = at2[1] * c2.dir
		var side = Vector3(-d2.z, 0, d2.x) * (.022 if c2.park else .011)
		var b2 = Basis.looking_at(d2, Vector3.UP) if d2.length() > .1 else Basis()
		car_mm.set_instance_transform(i, Transform3D(b2, at2[0] + side))
