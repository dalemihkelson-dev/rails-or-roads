extends Node3D
const KitMesh := preload("res://map/kit_mesh.gd")
const Harbour := preload("res://map/harbour.gd")
const VehicleMeshes := preload("res://map/vehicle_meshes.gd")
const JS := preload("res://sim/js.gd")
const GameSim := preload("res://sim/sim.gd")
const Region := preload("res://ui/region.gd")
## Every car, boat and walker you see is a person with a home, a job or school,
## and a plan for the day. They leave home, walk, cycle, drive, catch a bus or a
## train, go to work, shops, schools, clinics, parks and marinas, take boats out
## on the lakes and the Trent-Severn Waterway, and come home again.
##
## Trips follow the real road network (OpenStreetMap) using A* routing. Buses
## and trains are scheduled services; riders wait at the stop and board the
## next vehicle going their way.

const World := preload("res://map/world.gd")
const WW := preload("res://map/waterway.gd")

signal said(i: int, text: String)

var city: Node
var sim: GameSim
var rng = RandomNumberGenerator.new()

# ---------------------------------------------------------------- road graph
var astar = AStar2D.new()
var gpos = PackedVector2Array()        # graph point positions
var gcls = PackedInt32Array()          # road class of each point (0 highway .. 3 street)
var grid = {}                          # Vector2i cell -> Array of point ids
const CELL := 3.0
var comp = PackedInt32Array()          # connected piece of the network each point is in
var main_comp = 0

# ---------------------------------------------------------------- places
var places = {}                        # kind -> Array of {p: Vector2, node: int, name: String, z: int}
var marinas: Array = []                # {name, p, node, path: PackedVector2Array (boat route), locks: Array of [s, kind, h, name]}
var routes: Array = []                 # bus routes: {pts, cum, len, n, speed, z}
var ferries: Array = []                # island and airport ferries: {pts, cum, len, n, speed, name}
var ferry_mm: MultiMesh
var term_node = -1                     # Jack Layton Ferry Terminal on the street network
var tun_node = -1                      # the mainland end of the airport tunnel
var fests: Array = []                  # festivals on today: {f (Festivals.LIST row), node, p}
var rails: Array = []                  # rail lines from the 3D city: {name, pts, cum, len, trains: [indices]}

# ---------------------------------------------------------------- people
var people: Array = []
var person_mm: MultiMesh
var car_mm: MultiMesh
var van_mm: MultiMesh                  # delivery drivers
var van_slot := {}                     # person index -> van instance (only drivers get one)
var van_base := 0                      # van instances used by the region-wide drivers
const LOCAL_VANS := 120                # spare vans for drivers in the zoomed-in neighbourhood
var boat_mm: MultiMesh
var bus_mm: MultiMesh
var route_q: Array = []                # citizens waiting for a route to be computed
var day_n = -1
var base_n = 0                         # people who live across the region; the rest live near the camera
const LOCAL_MAX := 900
const LOCAL_R := 9.0
var local_c = Vector2(INF, INF)
var local_queue: Array = []
var zp: Array = []
var zj: Array = []
var tp = 0.0
var tj = 0.0
var stats = {}                         # trips taken by mode chain
var riders = {}                        # rail line name -> boardings today
var riders_prev = {}                   # yesterday's boardings
var pol_note = ""                      # why the last driver changed their mind (for speech)

# Downtown charge zone: Bathurst to Parliament, the lake to Bloor
const CORDON := [-79.411, 43.637, -79.360, 43.670]
const SHOW_DIST := 260.0
var HIDDEN = Transform3D(Basis().scaled(Vector3(.001, .001, .001)), Vector3(0, -20, 0))

const JOBS := ["nurse", "teacher", "software developer", "electrician", "barista", "accountant", "construction worker", "retail clerk", "chef", "paramedic", "lawyer", "plumber", "graphic designer", "bus driver", "engineer", "pharmacist", "carpenter", "dental hygienist", "warehouse associate", "real estate agent", "line cook", "mechanic", "student", "bank teller", "social worker"]
const ICON := {"fest": "🎉", "island": "🏖", "airport": "✈", "home": "🏠", "work": "💼", "school": "🎓", "uni": "🎓", "shop": "🛒", "grocer": "🥖", "cafe": "☕", "gym": "🏋", "cinema": "🎬", "restaurant": "🍜", "clinic": "➕", "park": "🌳", "library": "📚", "marina": "⚓", "boat": "⛵", "deliver": "📦"}
const VERB := {"fest": "a festival", "island": "Toronto Island", "airport": "Billy Bishop Airport", "home": "home", "work": "work", "school": "school", "uni": "class", "shop": "the shops", "grocer": "the grocery store", "cafe": "a café", "gym": "the gym", "cinema": "the movies", "restaurant": "dinner out", "clinic": "a clinic appointment", "park": "the park", "library": "the library", "marina": "the marina", "deliver": "a delivery"}
const MODE_ICON := {"ferry": "⛴", "tunnel": "🚶", "walk": "🚶", "bike": "🚲", "car": "🚗", "bus": "🚌", "train": "🚆", "boat": "⛵", "van": "🚚"}


func setup(c: Node) -> void:
	city = c
	sim = c.sim
	rng.seed = 4242
	_build_graph()
	_build_places()
	_build_marinas()
	_build_bus_routes()
	if Region.has("island"):
		_build_harbour()
	_make_meshes()


# ================================================================ graph
func _key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x * 10), roundi(p.y * 10))


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


func _build_graph() -> void:
	var ids = {}
	var roads: Array = city.world.osm.roads.r
	var ends = []
	var weights = [0.35, 0.45, 0.7, 1.0]
	for c in roads.size():
		for a in roads[c]:
			var pts: PackedVector2Array = city.world._dec(a, 1, 10)
			var prev = -1
			for k in pts.size():
				var key = _key(pts[k])
				var id: int
				if ids.has(key):
					id = ids[key]
					if c < gcls[id]:
						gcls[id] = c
						astar.set_point_weight_scale(id, weights[c])
				else:
					id = gpos.size()
					ids[key] = id
					gpos.append(pts[k])
					gcls.append(c)
					astar.add_point(id, pts[k], weights[c])
					var cl = _cell(pts[k])
					if not grid.has(cl):
						grid[cl] = []
					grid[cl].append(id)
				if prev >= 0 and prev != id:
					astar.connect_points(prev, id, true)
				prev = id
			if pts.size():
				ends.append(ids[_key(pts[0])])
				ends.append(ids[_key(pts[-1])])
	# OpenStreetMap ways don't always share a point where they meet: join loose ends
	for e in ends:
		if astar.get_point_connections(e).size() > 1:
			continue
		var best = -1
		var bd = 0.9
		var p: Vector2 = gpos[e]
		var c0 = _cell(p)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for j in grid.get(c0 + Vector2i(dx, dy), []):
					if j == e or astar.are_points_connected(e, j):
						continue
					var d = p.distance_to(gpos[j])
					if d < bd:
						bd = d
						best = j
		if best >= 0:
			astar.connect_points(e, best, true)
	# find the connected pieces; people live and go only where the main network reaches
	comp.resize(gpos.size())
	comp.fill(-1)
	var sizes = []
	for s0 in gpos.size():
		if comp[s0] >= 0:
			continue
		var cid = sizes.size()
		var stack = [s0]
		comp[s0] = cid
		var n = 0
		while stack.size():
			var u: int = stack.pop_back()
			n += 1
			for v in astar.get_point_connections(u):
				if comp[v] < 0:
					comp[v] = cid
					stack.append(v)
		sizes.append(n)
	var big = 0
	for k in sizes.size():
		if sizes[k] > sizes[big]:
			big = k
	main_comp = big
	print("citizens: road network ", gpos.size(), " points, main piece ", sizes[big] if sizes.size() else 0)


func nearest_node(p: Vector2, max_d := 12.0, min_cls := 3) -> int:
	var best = -1
	var bd = max_d
	var c0 = _cell(p)
	var r = int(ceil(max_d / CELL))
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			for j in grid.get(c0 + Vector2i(dx, dy), []):
				if gcls[j] > min_cls or comp[j] != main_comp:
					continue
				var d = p.distance_to(gpos[j])
				if d < bd:
					bd = d
					best = j
	return best


func path(a: int, b: int) -> PackedVector2Array:
	if a < 0 or b < 0:
		return PackedVector2Array()
	if a == b:
		return PackedVector2Array([gpos[a], gpos[a]])
	return astar.get_point_path(a, b)


# ================================================================ places
func _add_place(kind: String, p: Vector2, name: String, z: int) -> void:
	var n = nearest_node(p, 6.0)
	if n < 0:
		return
	if not places.has(kind):
		places[kind] = []
	places[kind].append({"p": gpos[n], "node": n, "name": name, "z": z})


func _zone_point(i: int, spread: float) -> Vector2:
	var d = sim.ZD[i]
	var c = World.P(d.lo, d.la)
	var rad = sqrt(float(d.pop)) * 42.0 * spread
	var a = rng.randf() * TAU
	return c + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * rad


func _build_places() -> void:
	var T: Dictionary = sim.T
	for c in T.CAMPUS:
		_add_place("uni", World.P(c[1], c[2]), c[0], -1)
	for h in T.HOSP:
		_add_place("clinic", World.P(h[1], h[2]), h[0], -1)
	for j in T.JOBSITE:
		for k in 6:
			_add_place("work", World.P(j[1], j[2]) + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5)), j[0], -1)
	var names = {"shop": ["Plaza", "Mall", "Market", "Shops"], "grocer": ["FreshCo", "Grocer", "Market", "Foods"], "cafe": ["Café", "Coffee", "Bakery"], "gym": ["Gym", "Rec Centre", "Arena"], "cinema": ["Cinema", "Theatre"], "restaurant": ["Diner", "Grill", "Kitchen", "Noodle Bar"], "school": ["Public School", "Secondary School", "Elementary"], "library": ["Public Library"], "park": ["Park"], "work": ["Offices", "Business Park", "Plant", "Office Tower"]}
	for i in sim.N:
		var d = sim.ZD[i]
		var town: String = sim.zname(i)
		var counts = {"shop": 6, "grocer": 4, "cafe": 5, "gym": 3, "cinema": 2, "restaurant": 5, "school": 5, "library": 2, "park": 4, "work": 10}
		for kind in counts:
			var n = maxi(1, int(counts[kind] * sqrt(float(d.pop)) * 2.0))
			if kind == "work":
				n = maxi(2, int(counts.work * sqrt(float(d.jobs)) * 3.0))
			for k in n:
				var nm: Array = names[kind]
				_add_place(kind, _zone_point(i, .5 if kind != "work" else .35), "%s %s" % [town, nm[rng.randi() % nm.size()]], i)


func _build_marinas() -> void:
	var route = PackedVector2Array()
	var ww_on := Region.has("waterway")
	for q in (WW.ROUTE if ww_on else [[-80.0, 44.0], [-79.99, 44.0]]):
		route.append(World.P(q[0], q[1]))
	var cum = _cum(route)
	var locks = []
	for l in (WW.LOCKS if ww_on else []):
		var p = World.P(l[1][0], l[1][1])
		locks.append([_s_on(route, cum, p), l[2], l[3], l[0]])
	# marinas along the waterway: boats cruise a stretch of it and come back
	for l in (WW.LOCKS if ww_on else []):
		var p = World.P(l[1][0], l[1][1]) + Vector2(.6, .4)
		var s = _s_on(route, cum, p)
		marinas.append({"name": "%s Marina" % String(l[0]).split(",")[0].replace("Lock 1 ", "").replace(" Lift Lock", "").replace(" Marine Railway", ""), "p": p, "node": nearest_node(p, 25.0, 2), "ww": true, "s": s})
	# lake marinas: boats head out into the lake and loop back
	var lake = [["Toronto Harbourfront Marina", -79.378, 43.637, Vector2(0, 1)], ["Port Credit Marina", -79.584, 43.551, Vector2(.4, 1)], ["Hamilton Harbour Marina", -79.862, 43.277, Vector2(1, -.2)],
		["Whitby Marina", -78.948, 43.857, Vector2(0, 1)], ["Cobourg Marina", -78.165, 43.957, Vector2(0, 1)], ["Barrie Marina, Kempenfelt Bay", -79.675, 44.386, Vector2(1, 0)], ["Orillia Marina", -79.412, 44.607, Vector2(.5, -.6)], ["Beaverton Harbour", -79.155, 44.43, Vector2(-1, 0)]]
	# another region lists its own: region.json "marinas" [[name, lon, lat, [out x, out y]], ...]
	if Region.data().has("marinas"):
		lake = []
		for m in Region.data().marinas:
			lake.append([m[0], m[1], m[2], Vector2(m[3][0], m[3][1])])
	for m in lake:
		var p = World.P(m[1], m[2])
		var out: Vector2 = m[3].normalized()
		var side = Vector2(-out.y, out.x)
		var loop = PackedVector2Array([p, p + out * 4, p + out * 9 + side * 6, p + out * 12 + side * 14, p + out * 8 + side * 18, p + out * 3 + side * 10, p + out * 1.5])
		marinas.append({"name": m[0], "p": p, "node": nearest_node(p, 25.0, 2), "ww": false, "loop": loop})
	set_meta("ww_route", route)
	set_meta("ww_cum", cum)
	set_meta("ww_locks", locks)


static func _rect(pts: PackedVector2Array, grow: float) -> Rect2:
	var r = Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r.grow(grow)


static func _cum(pts: PackedVector2Array) -> PackedFloat32Array:
	var out = PackedFloat32Array()
	var L = 0.0
	for i in pts.size():
		if i > 0:
			L += pts[i].distance_to(pts[i - 1])
		out.append(L)
	return out


## Arc length along a polyline of the point closest to p.
static func _s_on(pts: PackedVector2Array, cum: PackedFloat32Array, p: Vector2) -> float:
	var best = 0.0
	var bd = 1e18
	for i in range(1, pts.size()):
		var q = Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
		var d = q.distance_to(p)
		if d < bd:
			bd = d
			best = cum[i - 1] + q.distance_to(pts[i - 1])
	return best


static func _at(pts, cum: PackedFloat32Array, s: float) -> Array:
	var k = 1
	var n = cum.size()
	# binary search for the segment
	var lo = 1
	var hi = n - 1
	while lo < hi:
		var mid = (lo + hi) / 2
		if cum[mid] < s:
			lo = mid + 1
		else:
			hi = mid
	k = clampi(lo, 1, n - 1)
	var a = pts[k - 1]
	var b = pts[k]
	var seg = maxf(cum[k] - cum[k - 1], 1e-6)
	var t = clampf((s - cum[k - 1]) / seg, 0, 1)
	return [a.lerp(b, t), (b - a).normalized()]


func _build_bus_routes() -> void:
	var arts = []
	for id in gpos.size():
		if gcls[id] == 2:
			arts.append(id)
	if arts.is_empty():
		return
	var tries = 0
	while routes.size() < 70 and tries < 400:
		tries += 1
		var a: int = arts[rng.randi() % arts.size()]
		var z = city.world._nearest_xy(gpos[a])
		if rng.randf() > clampf(float(sim.ZD[z].pop) * 2.0, .15, 1):
			continue
		var b = -1
		for k in 12:
			var c: int = arts[rng.randi() % arts.size()]
			var d = gpos[a].distance_to(gpos[c])
			if d > 14 and d < 55:
				b = c
				break
		if b < 0:
			continue
		var pts = path(a, b)
		if pts.size() < 3:
			continue
		var cum = _cum(pts)
		var L: float = cum[-1]
		routes.append({"pts": pts, "cum": cum, "len": L, "n": clampi(int(L / 9.0), 2, 10), "z": z, "speed": 26.0, "u0": rng.randf() * 2.0, "rect": _rect(pts, 6.0)})


# ================================================================ Toronto Island and Billy Bishop
func _P(q: Array) -> Vector2:
	return World.P(q[0], q[1])


func _build_harbour() -> void:
	var t = _P(Harbour.FERRY_TERMINAL)
	term_node = nearest_node(t, 8.0)
	tun_node = nearest_node(_P(Harbour.TUNNEL[0]), 8.0)
	for d in Harbour.DOCKS:
		var b = _P(d[1])
		var mid = (t + b) * .5 + (b - t).orthogonal().normalized() * .6
		var pts = PackedVector2Array([t, mid, b])
		ferries.append({"pts": pts, "cum": _cum(pts), "len": _cum(pts)[-1], "n": 2, "speed": 13.0, "name": "%s ferry" % d[0], "u0": rng.randf() * 2.0})
	var a0 = _P(Harbour.AIR_FERRY[0])
	var a1 = _P(Harbour.AIR_FERRY[1])
	var ap = PackedVector2Array([a0, a1])
	ferries.append({"pts": ap, "cum": _cum(ap), "len": _cum(ap)[-1], "n": 1, "speed": 6.0, "name": "airport ferry", "u0": 0.0})


func ferry_s(r: int, k: int) -> Array:
	var R = ferries[r]
	var v: float = R.speed * city.SPU
	var u: float = R.u0 + float(k) / R.n * 2.0 + city.ct * v / R.len
	var f = fposmod(u, 2.0)
	return [f * R.len, 1.0] if f <= 1.0 else [(2.0 - f) * R.len, -1.0]


func _update_ferries() -> void:
	var k2 = 0
	for r in ferries.size():
		var R = ferries[r]
		for j in int(R.n):
			var sd = ferry_s(r, j)
			var at = _at(R.pts, R.cum, sd[0])
			var d: Vector2 = at[1] * sd[1]
			var bs = Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP) if d.length() > .1 else Basis()
			ferry_mm.set_instance_transform(k2, Transform3D(bs, Vector3(at[0].x, .012, at[0].y)))
			k2 += 1


## The legs that take someone from the street network out to the island or the airport.
func _harbour_out(kind: String, p: Dictionary) -> Array:
	if kind == "island":
		var r: int = p.get("dock", 0)
		var D = Harbour.DOCKS[r]
		var R = ferries[r]
		var dock = _P(D[1])
		var ride = {"type": "ferry", "route": r, "s_on": 0.0, "s_off": R.len, "dir": 1.0, "len": 0.0, "stop": R.pts[0]}
		return [ride, _leg("walk", PackedVector2Array([dock, (dock + _P(D[2])) * .5, _P(D[2])]), 4.0, .045)]
	# the airport: most walk the tunnel under the Western Gap, some take the little ferry
	var term = _P(Harbour.AIR_TERMINAL)
	if rng.randf() < .3:
		var fr = ferries.size() - 1
		var R2 = ferries[fr]
		var w0 = _leg("walk", PackedVector2Array([gpos[tun_node], R2.pts[0]]), 5.0, .052)
		return [w0, {"type": "ferry", "route": fr, "s_on": 0.0, "s_off": R2.len, "dir": 1.0, "len": 0.0, "stop": R2.pts[0]}, _leg("walk", PackedVector2Array([R2.pts[1], term]), 5.0, .052)]
	var pts = PackedVector2Array([gpos[tun_node], _P(Harbour.TUNNEL[0]), _P(Harbour.TUNNEL[1]), term])
	return [_leg("tunnel", pts, 5.0, -.08)]


## And the way back to the street network.
func _harbour_back(p: Dictionary) -> Array:
	var out = _harbour_out(p.away, p)
	out.reverse()
	var back = []
	for L in out:
		if L.type == "ferry":
			var M = L.duplicate()
			M.s_on = L.s_off
			M.s_off = L.s_on
			M.dir = -1.0
			M.stop = ferries[L.route].pts[-1]
			back.append(M)
		else:
			var rp = PackedVector2Array()
			for q in L.pts:
				rp.append(Vector2(q.x, q.z))
			rp.reverse()
			back.append(_leg(L.type, rp, L.v / city.SPU, L.pts[0].y))
	return back


func _make_meshes() -> void:
	var pm = CapsuleMesh.new()
	pm.radius = .0045
	pm.height = .016
	pm.radial_segments = 6
	pm.rings = 2
	person_mm = _mm(pm)
	# cars and delivery vans from Kenney's CC0 car kit when the build fetched it (the paint
	# takes each car's colour, lamps glow at night); otherwise our own simple shapes
	var sedan = KitMesh.bake("res://assets/ext/cars/sedan.glb", {"length": .05, "paint": true, "lamps": true, "tris": 200})
	car_mm = _mm(sedan if sedan else VehicleMeshes.car())
	var truck = KitMesh.bake("res://assets/ext/cars/delivery.glb", {"length": .06, "lamps": true, "tris": 260})
	var baked = truck != null
	if truck == null:
		truck = VehicleMeshes.from_glb("res://assets/ext/racing/vehicle-truck-yellow.glb", .06)
	van_mm = _mm(truck if truck else VehicleMeshes.van(), baked or truck == null)
	boat_mm = _mm(VehicleMeshes.boat())
	bus_mm = _mm(VehicleMeshes.bus())
	ferry_mm = _mm(VehicleMeshes.ferry())


func _mm(mesh: Mesh, own_mat := true) -> MultiMesh:
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	var mi = MultiMeshInstance3D.new()
	mi.multimesh = mm
	if own_mat:
		mi.material_override = city.veh_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


# ================================================================ rail lines (from the 3D city's trains)
var rails_gen = 0                      # bumps whenever lines are rebuilt; older train legs are dropped


func set_rails() -> void:
	rails_gen += 1
	rails = []
	var by = {}
	for k in city.trains.size():
		var t = city.trains[k]
		if not by.has(t.name):
			var pts2 = PackedVector2Array()
			for q in t.pts:
				pts2.append(Vector2(q.x, q.z))
			by[t.name] = rails.size()
			rails.append({"name": t.name, "pts": pts2, "cum": _cum(pts2), "len": t.len, "trains": [], "kind": t.kind, "rect": _rect(pts2, 14.0)})
		rails[by[t.name]].trains.append(k)


## Where train k is along its line, and which way it is going.
func train_s(k: int) -> Array:
	if k < 0 or k >= city.trains.size():
		return [0.0, 0.0]
	var t = city.trains[k]
	var u: float = t.u + city.ct * (t.speed * city.SPU) / t.len
	var f = fposmod(u, 2.0)
	return [f * t.len, 1.0] if f <= 1.0 else [(2.0 - f) * t.len, -1.0]


func bus_s(r: int, k: int) -> Array:
	var R = routes[r]
	var tti: float = sim.st.tti[R.z]
	var v: float = R.speed * city.SPU / pow(maxf(1.0, tti), 1.5)
	var u: float = R.u0 + float(k) / R.n * 2.0 + city.ct * v / R.len
	var f = fposmod(u, 2.0)
	return [f * R.len, 1.0] if f <= 1.0 else [(2.0 - f) * R.len, -1.0]


# ================================================================ citizens
## Create the population: homes spread by where people live, jobs by where the jobs are.
func populate(n: int) -> void:
	people = []
	zp = []
	zj = []
	tp = 0.0
	tj = 0.0
	for i in sim.N:
		tp += float(sim.st.z[i].pop)
		tj += float(sim.st.z[i].jobs)
		zp.append(tp)
		zj.append(tj)
	for k in n:
		var hz = _pick_cum(zp, tp)
		var p = _new_person(hz, func(): return _zone_point(hz, .55))
		if p.size():
			people.append(p)
	base_n = people.size()
	var total = base_n + LOCAL_MAX
	person_mm.instance_count = total
	car_mm.instance_count = total
	boat_mm.instance_count = total
	# every instance is drawn even when hidden, so vans (about 1 person in 30) get their own short list
	van_slot = {}
	for i in base_n:
		if people[i].role == "driver":
			van_slot[i] = van_slot.size()
	van_base = van_slot.size()
	van_mm.instance_count = van_base + LOCAL_VANS
	for i in van_mm.instance_count:
		van_mm.set_instance_transform(i, HIDDEN)
	for i in total:
		person_mm.set_instance_transform(i, HIDDEN)
		car_mm.set_instance_transform(i, HIDDEN)
		boat_mm.set_instance_transform(i, HIDDEN)
	for i in base_n:
		_dress(i)
	bus_mm.instance_count = 0
	var nb = 0
	for r in routes:
		nb += int(r.n)
	bus_mm.instance_count = nb
	var k2 = 0
	for r in routes:
		for j in int(r.n):
			bus_mm.set_instance_color(k2, [Color("#d92b2b"), Color("#2b8a3e"), Color("#1d5fb8"), Color("#f0b429")][rng.randi() % 4])
			bus_mm.set_instance_custom_data(k2, Color(0, 0, 0, 0))
			k2 += 1
	var nf = 0
	for r in ferries:
		nf += int(r.n)
	ferry_mm.instance_count = nf
	for k in nf:
		ferry_mm.set_instance_color(k, Color("#1d5fb8") if k < nf - 1 else Color("#c9302c"))
		ferry_mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
	day_n = -1
	local_c = Vector2(INF, INF)


## One person living in zone hz, with a home near where(), a job or school, and maybe a car, bike or boat.
func _new_person(hz: int, where: Callable) -> Dictionary:
	var home = -1
	for t in 6:
		home = nearest_node(where.call(), 4.0)
		if home >= 0 and gcls[home] >= 2:
			break
	if home < 0:
		return {}
	var age = rng.randi_range(6, 88)
	var role = "worker"
	if age < 18:
		role = "student"
	elif age < 23 and rng.randf() < .55:
		role = "uni"
	elif age >= 67:
		role = "retiree"
	elif rng.randf() < .05:
		role = "driver"
	var share: float = sim.st.last.m.share[hz] if sim.st.get("last") else .1
	var car_p = clampf(.92 - share * 1.6, .25, .95)
	var FN: Array = sim.FN
	var p = {
		"name": "%s %s." % [FN[rng.randi() % FN.size()], char(65 + rng.randi() % 26)],
		"age": age, "role": role, "job": "student" if role in ["student", "uni"] else ("retired" if role == "retiree" else ("delivery driver" if role == "driver" else JOBS[rng.randi() % (JOBS.size() - 2)])),
		"hz": hz, "home": home, "car": age >= 18 and rng.randf() < car_p, "bike": rng.randf() < .25, "boat": age >= 25 and rng.randf() < .06,
		"work": -1, "plan": [], "step": 0, "state": "home", "legs": [], "leg": 0, "s": 0.0, "until": 0.0, "where": "home", "dest_name": "",
		"car_at": Vector2(gpos[home]) + Vector2(.02, .02), "veh": -1, "wait": 0.0, "col": city.CAR_COLS[rng.randi() % city.CAR_COLS.size()], "shirt": rng.randf(), "trips": 0, "log": [],
	}
	if role == "worker" or role == "driver":
		# most people work close to home; some commute across the region
		if rng.randf() < .45:
			p.work = _nearest_place("work", gpos[home], 40).node
		else:
			p.work = _place_in("work", _pick_cum(zj, tj)).node
	elif role == "student":
		p.work = _nearest_place("school", gpos[home]).node
	elif role == "uni":
		p.work = _nearest_place("uni", gpos[home]).node
	if p.boat:
		var bm = -1
		var bd = 1e9
		for mi in marinas.size():
			var d = gpos[home].distance_to(marinas[mi].p)
			if d < bd and marinas[mi].node >= 0:
				bd = d
				bm = mi
		p.boat = bm >= 0 and bd < 140
		p.marina = bm
	return p


## Colour person i's clothes, car and boat, and park the car and boat.
func _dress(i: int) -> void:
	var p = people[i]
	person_mm.set_instance_color(i, Color.from_hsv(p.shirt, .55, .85))
	person_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	person_mm.set_instance_transform(i, HIDDEN)
	car_mm.set_instance_color(i, p.col)
	car_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	if p.role == "driver" and not van_slot.has(i):
		var used = van_slot.size()
		if used < van_mm.instance_count:
			van_slot[i] = used
	if van_slot.has(i):
		van_mm.set_instance_color(van_slot[i], Color("#f3f3f3"))
		van_mm.set_instance_custom_data(van_slot[i], Color(0, 0, 0, 0))
	boat_mm.set_instance_color(i, [Color("#1f4f8f"), Color("#b3262b"), Color("#2b8a3e"), Color("#222831"), Color("#c9a227")][i % 5])
	boat_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	_park_car(i)
	_moor_boat(i)


# ---------------------------------------------------------------- the neighbourhood you are looking at
## When you zoom in, the streets around you fill with more of the people who live
## there, each with a home, a plan for the day, and somewhere they are going right now.
func _spawn_local(c: Vector2) -> void:
	local_c = c
	people.resize(base_n)
	local_queue = []
	for j in LOCAL_MAX:
		person_mm.set_instance_transform(base_n + j, HIDDEN)
		car_mm.set_instance_transform(base_n + j, HIDDEN)
		boat_mm.set_instance_transform(base_n + j, HIDDEN)
	for v in LOCAL_VANS:
		van_mm.set_instance_transform(van_base + v, HIDDEN)
	for i in van_slot.keys():
		if i >= base_n:
			van_slot.erase(i)
	var hz: int = city.world._nearest_xy(c)
	for k in LOCAL_MAX:
		var p = _new_person(hz, func(): return c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * LOCAL_R)
		if p.is_empty():
			continue
		p.local = true
		people.append(p)
		var i = people.size() - 1
		_dress(i)
		_plan_day(i)
		local_queue.append(i)


## Put a local person somewhere along the trip they would be on right now.
func _kick(i: int) -> void:
	var p = people[i]
	var h: float = city.tod
	if p.plan.is_empty():
		return
	var k = 0
	for j in p.plan.size():
		if p.plan[j][0] <= h:
			k = j
	var from: int = p.home if k == 0 else int(p.plan[k - 1][2])
	if from < 0:
		from = p.home
	p.at_node = from
	p.car_at = Vector2(gpos[from]) + Vector2(.02, .02)
	if p.car or p.role == "driver":
		_park_car(i)
	p.step = k
	_depart(i)
	if p.state != "move":
		return
	var tries = 0
	p.leg = rng.randi() % p.legs.size()
	while p.legs[p.leg].type in ["train", "bus"] and tries < 4:
		p.leg = rng.randi() % p.legs.size()
		tries += 1
	if p.legs[p.leg].type in ["train", "bus"]:
		p.leg = 0
	p.s = rng.randf() * float(p.legs[p.leg].get("len", 0.0))
	if p.legs[p.leg].type in ["car", "van"]:
		person_mm.set_instance_transform(i, HIDDEN)


func _pick_cum(cum: Array, tot: float) -> int:
	var x = rng.randf() * tot
	for i in cum.size():
		if x <= cum[i]:
			return i
	return cum.size() - 1


func _place_in(kind: String, z: int) -> Dictionary:
	var L: Array = places.get(kind, [])
	var opts = L.filter(func(q): return q.z == z)
	if opts.is_empty():
		opts = L
	return opts[rng.randi() % opts.size()] if opts.size() else {"node": -1, "name": "", "p": Vector2.ZERO}


func _nearest_place(kind: String, p: Vector2, skip := 0) -> Dictionary:
	var L: Array = places.get(kind, [])
	var best = {}
	var bd = 1e18
	for q in L:
		var d = q.p.distance_to(p) + rng.randf() * skip
		if d < bd:
			bd = d
			best = q
	return best if best.size() else {"node": -1, "name": "", "p": p}


func place_name(node: int) -> String:
	for kind in places:
		for q in places[kind]:
			if q.node == node:
				return q.name
	return ""


# ---------------------------------------------------------------- daily plans
## Each morning everybody plans their day: [hour, kind, node, stay hours].
func _plan_day(i: int) -> void:
	var p = people[i]
	var plan = []
	var home_p: Vector2 = gpos[p.home]
	var doy = int(sim.st.clock.day)
	var summer = doy >= WW.SEASON[0] and doy <= WW.SEASON[1]
	match p.role:
		"worker":
			if rng.randf() < .85:
				plan.append([rng.randf_range(6.5, 9.0), "work", p.work, 0.0])
				var back = rng.randf_range(15.5, 18.0)
				if rng.randf() < .45:
					var k = ["shop", "grocer", "gym", "cafe", "restaurant", "cinema", "library", "clinic"][rng.randi() % 8]
					plan.append([back, k, _nearest_place(k, home_p, 12).node, 0.0])
					plan.append([back + rng.randf_range(.8, 2.2), "home", p.home, 0.0])
				else:
					plan.append([back, "home", p.home, 0.0])
			if rng.randf() < .2:
				var k2 = ["restaurant", "cinema", "gym", "park"][rng.randi() % 4]
				plan.append([rng.randf_range(19.0, 20.5), k2, _nearest_place(k2, home_p, 20).node, 0.0])
				plan.append([rng.randf_range(21.5, 23.0), "home", p.home, 0.0])
		"student", "uni":
			plan.append([rng.randf_range(7.4, 8.4) if p.role == "student" else rng.randf_range(8.0, 11.0), p.role if p.role == "uni" else "school", p.work, 0.0])
			if rng.randf() < .4:
				var k3 = ["park", "library", "cafe", "shop", "gym"][rng.randi() % 5]
				plan.append([rng.randf_range(15.0, 16.5), k3, _nearest_place(k3, home_p, 10).node, 0.0])
			plan.append([rng.randf_range(17.0, 18.5), "home", p.home, 0.0])
		"retiree":
			var k4 = ["grocer", "shop", "park", "clinic", "library", "cafe"][rng.randi() % 6]
			plan.append([rng.randf_range(9.0, 11.0), k4, _nearest_place(k4, home_p, 10).node, 0.0])
			plan.append([rng.randf_range(12.0, 14.0), "home", p.home, 0.0])
			if rng.randf() < .3:
				plan.append([rng.randf_range(17.0, 18.5), "restaurant", _nearest_place("restaurant", home_p, 15).node, 0.0])
				plan.append([rng.randf_range(20.0, 21.0), "home", p.home, 0.0])
		"driver":
			var h = 8.0
			var at = home_p
			for k5 in 6:
				var q = _nearest_place(["shop", "grocer", "restaurant", "cafe"][rng.randi() % 4], at + Vector2(rng.randf_range(-25, 25), rng.randf_range(-25, 25)), 5)
				plan.append([h, "deliver", q.node, 0.0])
				at = q.p
				h += rng.randf_range(1.0, 1.4)
			plan.append([h, "home", p.home, 0.0])
	# a day on Toronto Island, or a flight from Billy Bishop
	var dterm = home_p.distance_to(_P(Harbour.FERRY_TERMINAL))
	if term_node >= 0 and summer and p.role != "driver" and rng.randf() < (.12 if dterm < 60 else (.03 if dterm < 200 else 0.0)):
		var t1 = rng.randf_range(10.0, 13.5)
		plan = plan.filter(func(a): return a[0] < t1 - 1.0 or a[0] > t1 + 7.0)
		p.dock = rng.randi() % Harbour.DOCKS.size()
		plan.append([t1, "island", term_node, 0.0])
		plan.append([t1 + rng.randf_range(3.5, 6.0), "home", p.home, 0.0])
	elif tun_node >= 0 and p.role in ["worker", "retiree", "uni"] and rng.randf() < (.02 if dterm < 120 else 0.0):
		var t2 = rng.randf_range(6.0, 11.0)
		plan = plan.filter(func(a): return a[0] < t2 - 1.0 or a[0] > t2 + 9.0)
		plan.append([t2, "airport", tun_node, 0.0])
		plan.append([t2 + rng.randf_range(6.0, 9.0), "home", p.home, 0.0])
	# a festival nearby: lots of people go, mostly in the afternoon and evening
	for fe in fests:
		var dfe = home_p.distance_to(fe.p)
		var pull = .22 if dfe < 25 else (.08 if dfe < 80 else (.015 if dfe < 200 else 0.0))
		if p.role != "driver" and rng.randf() < pull:
			var tf = rng.randf_range(11.0, 19.0) if p.role != "worker" else rng.randf_range(17.5, 19.5)
			plan = plan.filter(func(a): return a[0] < tf - 1.0 or a[0] > tf + 5.0)
			p.fest = fe.f[1]
			p.fest_line = fe.f[7][rng.randi() % fe.f[7].size()]
			plan.append([tf, "fest", fe.node, 0.0])
			plan.append([tf + rng.randf_range(2.0, 4.5), "home", p.home, 0.0])
			break
	# a day out on the water
	if p.get("boat") and summer and rng.randf() < .35 and p.role != "driver":
		var m = marinas[p.marina]
		var t0 = rng.randf_range(9.0, 12.0)
		plan = plan.filter(func(a): return a[0] < t0 - 1.0 or a[0] > t0 + 6.0)
		plan.append([t0, "marina", m.node, 0.0])
		plan.append([t0 + rng.randf_range(4.0, 6.0), "home", p.home, 0.0])
	plan.sort_custom(func(a, b): return a[0] < b[0])
	p.plan = plan
	p.step = 0


# ---------------------------------------------------------------- trips
func _leg(type: String, pts2: PackedVector2Array, kmh: float, y: float) -> Dictionary:
	if pts2.size() < 2:
		pts2 = PackedVector2Array([pts2[0] if pts2.size() else Vector2.ZERO, pts2[0] if pts2.size() else Vector2.ZERO])
	var p3 = PackedVector3Array()
	for q in pts2:
		p3.append(Vector3(q.x, y, q.y))
	var cum = _cum(pts2)
	return {"type": type, "pts": p3, "cum": cum, "len": cum[-1] if cum.size() else 0.0, "v": kmh * city.SPU}


## Find the best way from a to b for person i, as a list of legs.
func _trip(i: int, a: int, b: int, kind: String) -> Array:
	var p = people[i]
	var pa: Vector2 = gpos[a]
	var pb: Vector2 = gpos[b]
	var d = pa.distance_to(pb)
	var legs = []
	# the island and the airport: get to the ferry terminal or the tunnel, then cross
	if kind == "island" or kind == "airport":
		var hub: int = term_node if kind == "island" else tun_node
		legs = _trip(i, a, hub, "work") if a != hub else []
		legs.append_array(_harbour_out(kind, p))
		return legs
	# going boating: get to the marina first, then sail
	if kind == "marina":
		legs = _trip(i, a, b, "work")
		var m = marinas[p.marina]
		legs.append_array(_boat_legs(m))
		return legs
	if d < 4.0 and not (p.role == "driver"):
		return [_leg("walk", path(a, b), 5.0, .052)]
	if d < 16.0 and p.bike and rng.randf() < .5 and p.role != "driver":
		return [_leg("bike", path(a, b), 16.0, .055)]
	var share: float = sim.st.last.m.share[p.hz] if sim.st.get("last") else .1
	var lean = share * 1.8 + _policy_push(pa, pb, d)
	var want_transit = (not p.car) or rng.randf() < lean or Vector2(p.car_at).distance_to(pa) >= 1.5
	if p.role == "driver":
		want_transit = false
	if want_transit:
		var t = _transit_legs(a, b)
		if t.size():
			if p.car and pol_note != "" and rng.randf() < .25:
				_say(i, pol_note)
			return t
	var car_here = (p.car or p.role == "driver") and Vector2(p.car_at).distance_to(pa) < 1.5
	if car_here:
		var tti: float = sim.st.tti[p.hz]
		var kmh = (70.0 if d > 40 else 42.0) / pow(maxf(1.0, tti), 1.6)
		var car_leg = _leg("van" if p.role == "driver" else "car", path(a, b), kmh, .048)
		# walk from where the car is parked
		return [car_leg]
	var t2 = _transit_legs(a, b)
	if t2.size():
		return t2
	return [_leg("walk", path(a, b), 5.0, .052)]


## How much this year's policies push a car owner towards transit for this trip.
## Sets pol_note to a line they might say about it.
func _policy_push(pa: Vector2, pb: Vector2, d: float) -> float:
	pol_note = ""
	var pol: Dictionary = sim.st.get("pol", {})
	var bans: Dictionary = sim.st.get("prov", {}).get("bans", {})
	var push = 0.0
	var cordon = 0.0 if bans.get("cordon") else float(pol.get("cordon", 0.0))
	if cordon > 0 and (in_cordon(pa) != in_cordon(pb)):
		push += clampf(cordon / 15.0, .1, .45)
		pol_note = ["Not paying the downtown charge, taking transit.", "Leaving the car at home. The downtown charge adds up.", "Cheaper to ride in than pay to drive downtown now."][rng.randi() % 3]
	var toll = 0.0 if bans.get("toll") else float(pol.get("toll", 0.0))
	if toll > 0 and d > 40:
		push += clampf(toll * 1.5, .05, .3)
		if pol_note == "":
			pol_note = ["Highway tolls went up. Taking %s instead." % Region.n("commuter"), "Skipping the tolls today, the train is easier."][rng.randi() % 2]
	var fare = float(pol.get("fare", 3.3))
	if fare < 3.0:
		push += clampf((3.3 - fare) * .12, 0, .3)
		if pol_note == "":
			pol_note = "Fares are cheap now, why drive?"
	elif fare > 4.0:
		push -= clampf((fare - 3.3) * .06, 0, .2)
	return push


func in_cordon(p: Vector2) -> bool:
	var c: Array = Region.data().get("cordon", CORDON)  # [west lon, south lat, east lon, north lat]
	var a = World.P(c[0], c[3])
	var b = World.P(c[2], c[1])
	return p.x >= a.x and p.x <= b.x and p.y >= a.y and p.y <= b.y


## Today's festivals (called when the day changes).
func set_festivals(list: Array) -> void:
	fests = []
	for f in list:
		var pt = World.P(f[3][0], f[3][1])
		var nd = nearest_node(pt, 30.0)
		if nd >= 0:
			# the festival sits on the nearest street, so it never lands in the lake
			fests.append({"f": f, "node": nd, "p": gpos[nd]})
	# people who are home right now rethink their day so they can go
	for i in people.size():
		if people[i].state != "move":
			_plan_day(i)


func fest_spot(id: String) -> Vector2:
	for fe in fests:
		if fe.f[0] == id:
			return fe.p
	return Vector2.INF


## Someone at or heading to this festival, or -1.
func festgoer(fname: String) -> int:
	var best = -1
	for i in people.size():
		var p = people[i]
		if p.get("fest", "") == fname and p.get("goal", "") == "fest":
			if p.state == "move":
				return i
			best = i
	return best


## Someone riding (or waiting for) a train on this line, or -1.
func rider_on(line_name: String) -> int:
	var waiting = -1
	for i in people.size():
		var p = people[i]
		if p.state != "move" or p.leg >= p.legs.size():
			continue
		var L = p.legs[p.leg]
		if L.type == "train" and int(L.get("gen", -1)) == rails_gen and rails[L.route].name == line_name:
			if p.veh >= 0:
				return i
			waiting = i
	return waiting


func _transit_legs(a: int, b: int) -> Array:
	var pa: Vector2 = gpos[a]
	var pb: Vector2 = gpos[b]
	var best = []
	var best_cost = 1e18
	# trains (subway, LRT, GO, UP, high speed): walk to a station, ride, walk on
	for ri in rails.size():
		var R = rails[ri]
		if not (R.rect.has_point(pa) and R.rect.has_point(pb)):
			continue
		var sa = _s_on(R.pts, R.cum, pa)
		var sb = _s_on(R.pts, R.cum, pb)
		var qa = _at(R.pts, R.cum, sa)[0]
		var qb = _at(R.pts, R.cum, sb)[0]
		var wa = qa.distance_to(pa)
		var wb = qb.distance_to(pb)
		var reach = 14.0 if R.kind == "go" else 8.0
		if wa > reach or wb > reach or absf(sb - sa) < 6.0:
			continue
		var cost = (wa + wb) * 6.0 + absf(sb - sa) * .5
		if cost < best_cost:
			best_cost = cost
			best = [["train", ri, sa, sb, qa, qb]]
	for ri in routes.size():
		var R = routes[ri]
		if not (R.rect.has_point(pa) and R.rect.has_point(pb)):
			continue
		var sa = _s_on(R.pts, R.cum, pa)
		var sb = _s_on(R.pts, R.cum, pb)
		var qa = _at(R.pts, R.cum, sa)[0]
		var qb = _at(R.pts, R.cum, sb)[0]
		var wa = qa.distance_to(pa)
		var wb = qb.distance_to(pb)
		if wa > 6.0 or wb > 6.0 or absf(sb - sa) < 5.0:
			continue
		var cost = (wa + wb) * 6.0 + absf(sb - sa) * 1.0
		if cost < best_cost:
			best_cost = cost
			best = [["bus", ri, sa, sb, qa, qb]]
	if best.is_empty():
		return []
	var t = best[0]
	var na = nearest_node(t[4], 6.0)
	var nb = nearest_node(t[5], 6.0)
	var legs = []
	var w1 = path(a, na) if na >= 0 else PackedVector2Array([pa, t[4]])
	w1.append(t[4])
	legs.append(_leg("walk", w1, 5.0, .052))
	legs.append({"type": t[0], "route": t[1], "s_on": t[2], "s_off": t[3], "dir": signf(t[3] - t[2]), "len": 0.0, "stop": t[4], "gen": rails_gen})
	var w2 = PackedVector2Array([t[5]])
	w2.append_array(path(nb, b) if nb >= 0 else PackedVector2Array([pb]))
	legs.append(_leg("walk", w2, 5.0, .052))
	return legs


func _boat_legs(m: Dictionary) -> Array:
	var out = []
	if m.ww:
		var route: PackedVector2Array = get_meta("ww_route")
		var cum: PackedFloat32Array = get_meta("ww_cum")
		var L: float = cum[-1]
		var dir = 1.0 if rng.randf() < .5 else -1.0
		var s0: float = m.s
		var s1 = clampf(s0 + dir * rng.randf_range(25, 60), 0, L)
		var pts = PackedVector2Array([m.p])
		var n = 24
		for k in n + 1:
			pts.append(_at(route, cum, lerpf(s0, s1, float(k) / n))[0])
		var back = pts.duplicate()
		back.reverse()
		var l1 = _leg("boat", pts, 14.0, .012)
		l1.ww = [s0, s1]
		var l2 = _leg("boat", back, 14.0, .012)
		l2.ww = [s1, s0]
		out = [l1, l2]
	else:
		out = [_leg("boat", m.loop, 18.0, .012)]
	return out


## Start person i's next activity.
func _depart(i: int) -> void:
	var p = people[i]
	var a = p.plan[p.step]
	var from: int = p.get("at_node", p.home)
	var to: int = a[2]
	p.step += 1
	if to < 0 or (to == from and p.get("away", "") == ""):
		return
	var legs = []
	if p.get("away", "") != "":
		# coming back from the island or the airport first
		legs = _harbour_back(p)
		p.away = ""
		if to != from:
			legs.append_array(_trip(i, from, to, a[1]))
	else:
		legs = _trip(i, from, to, a[1])
	if legs.is_empty():
		return
	if a[1] == "island" or a[1] == "airport":
		p.away = a[1]
	# a car stays where it was parked: walk back to it if needed
	if legs[0].type in ["car", "van"]:
		pass
	var key = "+".join(legs.map(func(l): return l.type))
	stats[key] = stats.get(key, 0) + 1
	p.legs = legs
	p.leg = 0
	p.s = 0.0
	p.state = "move"
	p.goal = a[1]
	p.goal_node = to
	p.dest_name = place_name(to) if a[1] != "home" else "home"
	if a[1] == "fest":
		p.dest_name = p.get("fest", "the festival")
		_say(i, p.get("fest_line", "Off to the festival!"))
	if a[1] == "island":
		p.dest_name = Harbour.DOCKS[p.get("dock", 0)][3]
		_say(i, ["Catching the ferry to the Island!", "Beach day on Toronto Island.", "Taking the kids to Centreville."][rng.randi() % 3])
	elif a[1] == "airport":
		p.dest_name = "Billy Bishop Airport"
		_say(i, ["Off to Billy Bishop. Flight to Ottawa at noon.", "Walking the airport tunnel, love how close it is.", "Quick flight to Montreal today."][rng.randi() % 3])
	p.trips += 1
	if legs[-1].type == "boat" or a[1] == "marina":
		_say(i, ["Heading out on the water today!", "Off to the marina. Perfect boating weather.", "Taking the boat through the locks this afternoon."][rng.randi() % 3])


func _arrive(i: int) -> void:
	var p = people[i]
	p.state = "in"
	p.at_node = p.goal_node
	p.where = p.goal
	person_mm.set_instance_transform(i, HIDDEN)


# ---------------------------------------------------------------- per-frame
func update(delta: float, cam_target: Vector3, cam_dist: float) -> void:
	if people.is_empty():
		return
	var h: float = city.tod
	# new day at 4 AM: everybody makes a plan
	var dn = int(floor((city.ct / city.DAY_SECONDS) + (24.0 - 4.0) / 24.0 + city.tod0 / 24.0))
	if dn != day_n:
		day_n = dn
		riders_prev = riders
		riders = {}
		for i in people.size():
			_plan_day(i)
	var dt = delta * city.clock_mul
	var near = cam_dist < SHOW_DIST
	visible = near
	# fill the neighbourhood you are looking at with the people who live there
	var c2 = Vector2(cam_target.x, cam_target.z)
	if cam_dist < 40 and c2.distance_to(local_c) > LOCAL_R * .8 and int(city.follow_p) < base_n:
		_spawn_local(c2)
	var kicks = 30
	while local_queue.size() and kicks > 0:
		var li: int = local_queue.pop_back()
		if li < people.size():
			_kick(li)
		kicks -= 1
	var budget = 12
	for i in people.size():
		var p = people[i]
		if p.state != "move":
			if p.step < p.plan.size() and h >= p.plan[p.step][0] and budget > 0:
				if h < p.plan[p.step][0] + 3.0:
					budget -= 1
					_depart(i)
				else:
					p.step += 1
			continue
		_advance(i, p, dt)
	_update_buses()
	_update_ferries()


func _advance(i: int, p: Dictionary, dt: float) -> void:
	var L = p.legs[p.leg]
	match L.type:
		"walk", "bike", "car", "van", "boat", "tunnel":
			var speed: float = L.v
			if L.type == "boat":
				speed = _boat_speed(p, L, speed)
			p.s += speed * dt
			if p.s >= L.len:
				_next_leg(i, p)
				return
			var at = _at(L.pts, L.cum, p.s)
			var pos: Vector3 = at[0]
			var d: Vector3 = at[1]
			var bs = Basis.looking_at(d, Vector3.UP) if d.length() > .1 else Basis()
			if L.type in ["car", "van"]:
				var side = Vector3(-d.z, 0, d.x) * .03
				_place_vehicle(i, p, Transform3D(bs, pos + side))
				p.car_at = Vector2(pos.x + side.x, pos.z + side.z)
				p.pos = pos
			elif L.type == "boat":
				var lift = p.get("lift", 0.0)
				boat_mm.set_instance_transform(i, Transform3D(bs, pos + Vector3(0, lift, 0)))
				p.pos = pos
			else:
				person_mm.set_instance_transform(i, Transform3D(bs, pos + Vector3(0, .008, 0)))
				p.pos = pos
		"train", "bus", "ferry":
			if L.type == "train" and int(L.get("gen", rails_gen)) != rails_gen:
				# the lines were rebuilt (a new one opened): this ride no longer exists, walk on
				p.veh = -1
				p.wait = 0.0
				_next_leg(i, p)
				return
			if p.veh < 0:
				# waiting at the stop
				p.wait += dt
				var stop: Vector2 = L.stop
				p.pos = Vector3(stop.x, .06, stop.y)
				person_mm.set_instance_transform(i, Transform3D(Basis(), p.pos + Vector3(.03, .008, .03)))
				var list = rails[L.route].trains if L.type == "train" else range(int((routes if L.type == "bus" else ferries)[L.route].n))
				for k in list:
					var sd = _veh_s(L, k)
					if sd[1] == L.dir and absf(sd[0] - L.s_on) < (2.5 if L.type == "train" else (0.6 if L.type == "ferry" else 1.2)):
						p.veh = k
						person_mm.set_instance_transform(i, HIDDEN)
						if L.type == "train":
							var nm: String = rails[L.route].name
							riders[nm] = riders.get(nm, 0) + 1
						break
				if p.wait > 240.0:
					_next_leg(i, p)
			else:
				var sd2 = _veh_s(L, p.veh)
				var R = rails[L.route] if L.type == "train" else (routes[L.route] if L.type == "bus" else ferries[L.route])
				var at2 = _at(R.pts, R.cum, sd2[0])
				p.pos = Vector3(at2[0].x, .1, at2[0].y)
				if sd2[1] != L.dir or (sd2[0] - L.s_off) * L.dir >= -0.3:
					p.veh = -1
					p.wait = 0.0
					_next_leg(i, p)


func _veh_s(L: Dictionary, k: int) -> Array:
	match L.type:
		"train": return train_s(k)
		"bus": return bus_s(L.route, k)
	return ferry_s(L.route, k)


func _boat_speed(p: Dictionary, L: Dictionary, v: float) -> float:
	# slow down and wait at locks; lift locks raise the boat
	if not L.has("ww"):
		return v
	var locks: Array = get_meta("ww_locks")
	var s_ww = lerpf(L.ww[0], L.ww[1], p.s / maxf(L.len, 1e-6))
	p.lift = 0.0
	for lk in locks:
		var d = absf(s_ww - lk[0])
		if d < 1.2:
			var hgt: float = lk[2] / 140.1 * 1.5
			p.lift = hgt * clampf(1.0 - d / 1.2, 0, 1) if lk[1] == "lift" else 0.0
			return v * .25
	return v


func _next_leg(i: int, p: Dictionary) -> void:
	var L = p.legs[p.leg]
	if L.type in ["car", "van"]:
		_park_car(i)
	if L.type == "boat":
		_moor_boat(i)
	p.leg += 1
	p.s = 0.0
	if p.leg >= p.legs.size():
		_arrive(i)
		return
	var N2 = p.legs[p.leg]
	if not (N2.type in ["walk", "bike"]):
		person_mm.set_instance_transform(i, HIDDEN)


func _park_car(i: int) -> void:
	var p = people[i]
	if not p.car and p.role != "driver":
		car_mm.set_instance_transform(i, HIDDEN)
		return
	var c: Vector2 = p.car_at
	_place_vehicle(i, p, Transform3D(Basis(Vector3.UP, float(i % 7)), Vector3(c.x, .046, c.y)))


## Move person i's car, or their delivery van (drivers without a free van slot just aren't drawn).
func _place_vehicle(i: int, p: Dictionary, xf: Transform3D) -> void:
	if p.role != "driver":
		car_mm.set_instance_transform(i, xf)
	elif van_slot.has(i):
		van_mm.set_instance_transform(van_slot[i], xf)


func _moor_boat(i: int) -> void:
	var p = people[i]
	if not p.get("boat"):
		boat_mm.set_instance_transform(i, HIDDEN)
		return
	var m = marinas[p.marina]
	var off = Vector2(float(i % 5) * .07, float(i % 3) * .1)
	boat_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(m.p.x + off.x, .012, m.p.y + off.y)))


func _update_buses() -> void:
	var k2 = 0
	for r in routes.size():
		var R = routes[r]
		for j in int(R.n):
			var sd = bus_s(r, j)
			var at = _at(R.pts, R.cum, sd[0])
			var d: Vector2 = at[1] * sd[1]
			var bs = Basis.looking_at(Vector3(d.x, 0, d.y), Vector3.UP) if d.length() > .1 else Basis()
			var side = Vector3(-d.y, 0, d.x) * .035
			bus_mm.set_instance_transform(k2, Transform3D(bs, Vector3(at[0].x, .048, at[0].y) + side))
			k2 += 1


func _say(i: int, text: String) -> void:
	var p = people[i]
	p.log.push_front(text)
	if p.log.size() > 4:
		p.log.pop_back()
	said.emit(i, text)


# ================================================================ picking and info
func pos_of(i: int) -> Vector3:
	var p = people[i]
	if p.state == "move" and p.has("pos"):
		return p.pos
	var n: int = p.get("at_node", p.home)
	return Vector3(gpos[n].x, .05, gpos[n].y)


## The person nearest a screen point (moving people, their cars and boats).
func pick(cam: Camera3D, sp: Vector2) -> int:
	var best = -1
	var bd = 20.0
	for i in people.size():
		var p = people[i]
		if p.state != "move" or not p.has("pos"):
			continue
		var w: Vector3 = p.pos
		if cam.is_position_behind(w):
			continue
		var d = cam.unproject_position(w).distance_to(sp)
		if d < bd:
			bd = d
			best = i
	return best


func describe(i: int) -> String:
	var p = people[i]
	var who = "%s, %d · %s" % [p.name, p.age, p.job]
	var home_z: String = sim.zname(p.hz)
	var now = ""
	if p.state == "move":
		var L = p.legs[p.leg]
		var verb = {"ferry": "On the ferry", "tunnel": "Walking the tunnel under the Western Gap", "walk": "Walking", "bike": "Cycling", "car": "Driving", "van": "Delivering by van", "boat": "Boating", "train": "On the train", "bus": "On the bus"}.get(L.type, "Travelling")
		if L.type in ["train", "bus", "ferry"] and p.veh < 0:
			verb = "Waiting for the %s" % L.type
		var to = p.dest_name if p.dest_name != "" else VERB.get(p.goal, p.goal)
		if p.goal == "home":
			to = "home"
		if p.goal == "marina" and L.type == "boat":
			now = "%s on %s" % [verb, "the Trent-Severn Waterway" if marinas[p.marina].ww else Region.data().get("lake_name", "the lake")]
		else:
			now = "%s to %s" % [verb, to]
		var modes = []
		for l in p.legs:
			modes.append(MODE_ICON.get(l.type, ""))
		now += "  " + " → ".join(modes)
	elif p.where == "home":
		now = "At home in %s" % home_z
	else:
		now = "At %s" % (place_name(p.get("at_node", -1)) if place_name(p.get("at_node", -1)) != "" else VERB.get(p.where, p.where))
	var day = []
	day.append("🏠")
	for a in p.plan:
		day.append(ICON.get(a[1], "📍") + " " + "%d:%02d" % [int(a[0]), int(fposmod(a[0], 1.0) * 60)])
	var lines = [who, "Lives in %s%s%s" % [home_z, " · owns a car" if p.car else " · no car", " and a boat" if p.get("boat") else ""], now, "Today: " + "  ".join(day)]
	if p.log.size():
		lines.append("“%s”" % p.log[0])
	return "\n".join(lines)
