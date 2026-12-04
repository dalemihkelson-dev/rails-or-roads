extends SubViewportContainer
## A full 3D view of the region: real buildings extruded to their heights,
## roads, water and parks, the simulation's transit lines raised above the
## streets, and trains you can click to ride along with.
##
## 3D space uses the 2D map's units on the ground plane (x east, z south),
## with y up. One map unit is about 140 m.

signal train_followed(name: String)

const World := preload("res://map/world.gd")
const M_PER_UNIT := 140.1
const H_EXAG := 1.5          # buildings a little taller than life so the skyline reads

var sim: GameSim
var world: Node2D            # the 2D map, which already holds the decoded OSM data
var vp: SubViewport
var root: Node3D
var cam: Camera3D
var sun: DirectionalLight3D
var transit_root: Node3D
var train_root: Node3D
var label_root: Node3D
var trains: Array = []       # [{node, pts: PackedVector3Array, len, u, speed, name, color}]
var built := false

# orbit camera
var target := Vector3(724, 0, 590)
var yaw := deg_to_rad(-20.0)
var pitch := deg_to_rad(52.0)
var dist := 520.0
var t_target := Vector3(724, 0, 590)
var t_dist := 520.0
var follow := -1             # index into trains, or -1
var dragging := 0            # 0 none, 1 pan, 2 rotate
var t_anim := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.handle_input_locally = false
	add_child(vp)
	root = Node3D.new()
	vp.add_child(root)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000
	cam.fov = 50
	root.add_child(cam)
	cam.make_current()
	_environment()


func setup(s: GameSim, w: Node2D) -> void:
	sim = s
	world = w


## Build the static city the first time the 3D view is shown (it takes a moment).
func ensure_built() -> void:
	if built:
		return
	built = true
	_ground()
	_roads()
	_buildings()
	transit_root = Node3D.new()
	root.add_child(transit_root)
	train_root = Node3D.new()
	root.add_child(train_root)
	label_root = Node3D.new()
	root.add_child(label_root)
	refresh()


# ---------------------------------------------------------------- scene
func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#6f9fcf")
	sm.sky_horizon_color = Color("#d9e4ea")
	sm.ground_horizon_color = Color("#d9e4ea")
	sm.ground_bottom_color = Color("#b7b2a4")
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#d9e4ea")
	env.fog_density = 0.0009
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	root.add_child(sun)


static func _mat(col := Color.WHITE, vertex := true, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = vertex
	m.roughness = 0.95
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if col.a < 1:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func V(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _mesh(st: SurfaceTool, mat: Material, shadows := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## Flat polygons (water, parks) at height y.
func _flat_polys(st: SurfaceTool, polys: Array, cols: Array, y: float) -> void:
	for n in polys.size():
		var pts: PackedVector2Array = polys[n]
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var tri := Geometry2D.triangulate_polygon(pts)
		st.set_color(cols[n])
		st.set_normal(Vector3.UP)
		# triangulate_polygon winds like the input; draw both orders by flipping to face up
		var k := 0
		while k + 2 < tri.size():
			var a := V(pts[tri[k]], y)
			var b := V(pts[tri[k + 1]], y)
			var c := V(pts[tri[k + 2]], y)
			if (b - a).cross(c - a).y < 0:
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			else:
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
			k += 3


func _ground() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6000, 6000)
	g.mesh = pm
	g.position = Vector3(700, 0, 600)
	g.material_override = _mat(World.PAL.land, false)
	root.add_child(g)
	var osm: Dictionary = world.osm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wp := []
	var wc := []
	for a in osm.water:
		wp.append(world._dec(a, 1, 10))
		wc.append(World.PAL.lake if a[0] else World.PAL.land)
	_flat_polys(st, wp, wc, 0.02)
	var pp := []
	var pc := []
	for a in osm.parks:
		pp.append(world._dec(a, 1, 10))
		pc.append(World.PAL.park)
	_flat_polys(st, pp, pc, 0.035)
	_mesh(st, _mat())


## A flat strip along a polyline (mitred joins), for roads and lines.
static func ribbon(st: SurfaceTool, pts: PackedVector2Array, w: float, y: float, col: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	var off := PackedVector2Array()
	off.resize(n)
	for i in n:
		var d1 := (pts[i] - pts[i - 1]).normalized() if i > 0 else Vector2.ZERO
		var d2 := (pts[i + 1] - pts[i]).normalized() if i < n - 1 else Vector2.ZERO
		var d := (d1 + d2).normalized()
		if d == Vector2.ZERO:
			d = d1 if d1 != Vector2.ZERO else d2
		var nm := Vector2(-d.y, d.x)
		var ref := d2 if d2 != Vector2.ZERO else d1
		var cosa := absf(nm.dot(Vector2(-ref.y, ref.x)))
		off[i] = nm * (w / 2.0) / maxf(cosa, .35)
	st.set_color(col)
	st.set_normal(Vector3.UP)
	for i in range(1, n):
		var a0 := V(pts[i - 1] + off[i - 1], y)
		var a1 := V(pts[i - 1] - off[i - 1], y)
		var b0 := V(pts[i] + off[i], y)
		var b1 := V(pts[i] - off[i], y)
		for p in [a0, b0, b1, a0, b1, a1]:
			st.add_vertex(p)


func _roads() -> void:
	var roads: Array = world.osm.roads.r
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spec := [[.30, Color("#4b545d"), .09], [.24, Color("#56606a"), .085], [.12, Color("#f3d27a"), .07], [.055, Color("#fbf8f1"), .06]]
	for c in roads.size():
		for a in roads[c]:
			ribbon(st, world._dec(a, 1, 10), spec[c][0], spec[c][2], spec[c][1])
	for a in world.osm.rivers:
		ribbon(st, world._dec(a, 0, 10), .08, .03, World.PAL.river)
	_mesh(st, _mat())


func _buildings() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in world.osm.bld.b:
		var pts: PackedVector2Array = world._dec(a, 2, 100)
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var tri := Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			continue
		var hm := float(a[0])
		var h := maxf(4.0, hm) / M_PER_UNIT * H_EXAG
		var tall := hm >= 90
		var wall: Color = World.PAL.bldTallW if tall else World.PAL.bldWall
		var roof: Color = World.PAL.bldTall if tall else World.PAL.bldRoof
		# the outline's winding decides which side is outside
		var area := 0.0
		for i in pts.size():
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % pts.size()]
			area += p.x * q.y - q.x * p.y
		var ccw := area > 0
		for i in pts.size():
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % pts.size()]
			var e := q - p
			var nrm := Vector3(e.y, 0, -e.x).normalized() * (-1.0 if ccw else 1.0)
			# windows: slightly lighter bands on tall towers
			st.set_color(wall.lightened(.05) if tall and (i % 2 == 0) else wall)
			st.set_normal(nrm)
			var p0 := V(p, 0)
			var q0 := V(q, 0)
			var p1 := V(p, h)
			var q1 := V(q, h)
			if ccw:
				for v in [p0, q1, q0, p0, p1, q1]:
					st.add_vertex(v)
			else:
				for v in [p0, q0, q1, p0, q1, p1]:
					st.add_vertex(v)
		st.set_color(roof)
		st.set_normal(Vector3.UP)
		var k := 0
		while k + 2 < tri.size():
			var a3 := V(pts[tri[k]], h)
			var b3 := V(pts[tri[k + 1]], h)
			var c3 := V(pts[tri[k + 2]], h)
			if (b3 - a3).cross(c3 - a3).y > 0:
				st.add_vertex(a3); st.add_vertex(b3); st.add_vertex(c3)
			else:
				st.add_vertex(a3); st.add_vertex(c3); st.add_vertex(b3)
			k += 3
	_mesh(st, _mat(), true)


# ---------------------------------------------------------------- simulation layers
const LINE_Y := {"subway": .16, "lrt": .45, "go": .30, "up": .34, "brt": .12, "streetcar": .11, "hsr": .55}
const LINE_W3 := {"subway": .22, "lrt": .18, "go": .16, "up": .14, "brt": .14, "streetcar": .1, "hsr": .2}


## Rebuild transit lines, trains and labels from the current year.
func refresh() -> void:
	if not built:
		return
	for c in transit_root.get_children():
		c.queue_free()
	for c in train_root.get_children():
		c.queue_free()
	for c in label_root.get_children():
		c.queue_free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ghost := SurfaceTool.new()
	ghost.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pylons := SurfaceTool.new()
	pylons.begin(Mesh.PRIMITIVE_TRIANGLES)
	var followed_name := ""
	if follow >= 0 and follow < trains.size():
		followed_name = trains[follow].name
	trains = []
	follow = -1
	for l in sim.LINES:
		if l.kind == "bus":
			continue
		var s: String = world.line_status(l)
		if s == "cancelled" or s == "proposed":
			continue
		var pts := PackedVector2Array()
		for q in l.pts:
			pts.append(World.P(q[0], q[1]))
		var y: float = LINE_Y.get(l.kind, .2)
		var w: float = LINE_W3.get(l.kind, .16)
		var col := Color(l.color)
		if s == "open":
			ribbon(st, pts, w, y, col)
			if y > .25:
				for p in pts:
					_pylon(pylons, p, y)
			if l.kind in ["subway", "lrt", "go", "up", "hsr"]:
				_add_trains(l, pts, y, col)
		else:
			col.a = .45
			ribbon(ghost, pts, w, y, col)
		if s == "open" and (l.kind == "subway" or l.kind == "lrt"):
			for p in pts:
				_station(pylons, p, y, col)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(Color.WHITE, true, false)
	transit_root.add_child(mi)
	var gi := MeshInstance3D.new()
	gi.mesh = ghost.commit()
	gi.material_override = _mat(Color(1, 1, 1, .99))
	transit_root.add_child(gi)
	var pi := MeshInstance3D.new()
	pi.mesh = pylons.commit()
	pi.material_override = _mat()
	transit_root.add_child(pi)
	for i in sim.N:
		var d = sim.ZD[i]
		var lb := Label3D.new()
		lb.text = sim.zname(i)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.fixed_size = true
		lb.pixel_size = 0.0012
		lb.font_size = 22
		lb.outline_size = 8
		lb.modulate = World.PAL.ink
		lb.outline_modulate = Color(1, 1, 1, .85)
		lb.position = V(World.P(d.lo, d.la), 3.0)
		lb.no_depth_test = true
		label_root.add_child(lb)
	if followed_name != "":
		for k in trains.size():
			if trains[k].name == followed_name:
				follow = k
				break


func _pylon(st: SurfaceTool, p: Vector2, y: float) -> void:
	var c := Color("#9aa1a6")
	var r := .04
	st.set_color(c)
	for k in 4:
		var a := Vector2(r, 0).rotated(k * PI / 2)
		var b := Vector2(r, 0).rotated((k + 1) * PI / 2)
		st.set_normal(V((a + b).normalized()))
		for v in [V(p + a, 0), V(p + b, y), V(p + b, 0), V(p + a, 0), V(p + a, y), V(p + b, y)]:
			st.add_vertex(v)


func _station(st: SurfaceTool, p: Vector2, y: float, col: Color) -> void:
	# a small platform box
	var hx := .14
	var hz := .14
	st.set_color(Color.WHITE)
	st.set_normal(Vector3.UP)
	var t := y + .03
	for v in [Vector3(p.x - hx, t, p.y - hz), Vector3(p.x + hx, t, p.y - hz), Vector3(p.x + hx, t, p.y + hz), Vector3(p.x - hx, t, p.y - hz), Vector3(p.x + hx, t, p.y + hz), Vector3(p.x - hx, t, p.y + hz)]:
		st.add_vertex(v)
	st.set_color(col)
	for k in 4:
		var a := Vector2(hx, hz).rotated(k * PI / 2)
		var b := Vector2(hx, hz).rotated((k + 1) * PI / 2)
		st.set_normal(V((a + b).normalized()))
		for v in [V(p + a, y - .02), V(p + b, t), V(p + b, y - .02), V(p + a, y - .02), V(p + a, t), V(p + b, t)]:
			st.add_vertex(v)


func _add_trains(l: Dictionary, pts: PackedVector2Array, y: float, col: Color) -> void:
	var p3 := PackedVector3Array()
	for p in pts:
		p3.append(V(p, y + .07))
	var L := 0.0
	for i in range(1, p3.size()):
		L += p3[i - 1].distance_to(p3[i])
	if L < .5:
		return
	var n := clampi(int(L / 25.0), 1, 5)
	var box := BoxMesh.new()
	box.size = Vector3(.15, .13, .55 if l.kind != "go" else .8)
	var m := _mat(col, false)
	m.roughness = .4
	m.metallic = .2
	for k in n:
		var node := MeshInstance3D.new()
		node.mesh = box
		node.material_override = m
		train_root.add_child(node)
		# trains cruise at about 60 km/h (subway) to 110 km/h (GO, high speed)
		var kmh: float = {"subway": 60.0, "lrt": 40.0, "go": 90.0, "up": 80.0, "hsr": 200.0}.get(l.kind, 60.0)
		trains.append({"node": node, "pts": p3, "len": L, "u": float(k) / n * 2.0, "speed": kmh, "name": l.name, "kind": l.kind})


## Position along a polyline ping-ponging end to end; returns [pos, dir].
static func _along(pts: PackedVector3Array, L: float, u: float) -> Array:
	var f := fposmod(u, 2.0)
	var back := f > 1
	if back:
		f = 2 - f
	var d := f * L
	for i in range(1, pts.size()):
		var s := pts[i - 1].distance_to(pts[i])
		if d <= s or i == pts.size() - 1:
			var t := clampf(d / maxf(s, 1e-6), 0, 1)
			var dir := (pts[i] - pts[i - 1]).normalized() * (-1.0 if back else 1.0)
			return [pts[i - 1].lerp(pts[i], t), dir]
		d -= s
	return [pts[0], Vector3.RIGHT]


# ---------------------------------------------------------------- camera
func focus(p: Vector2, d: float) -> void:
	follow = -1
	t_target = V(p)
	t_dist = d


func follow_next() -> void:
	if trains.is_empty():
		return
	follow = (follow + 1) % trains.size()
	t_dist = minf(t_dist, 6.0)
	train_followed.emit(trains[follow].name)


func stop_follow() -> void:
	follow = -1
	train_followed.emit("")


func _process(delta: float) -> void:
	if not built or not is_visible_in_tree():
		return
	t_anim += delta
	# trains run at 10x real time so you can watch them move
	for tr in trains:
		var km_per_s: float = tr.speed / 360.0
		var u: float = tr.u + t_anim * (km_per_s * 1000.0 / M_PER_UNIT) / tr.len
		var r := _along(tr.pts, tr.len, u)
		tr.node.position = r[0]
		if r[1].length() > .1:
			tr.node.look_at(r[0] + r[1], Vector3.UP)
	if follow >= 0 and follow < trains.size():
		t_target = trains[follow].node.position
	# keyboard pan and rotate
	if has_focus():
		var mv := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		if Input.is_key_pressed(KEY_A): mv.x -= 1
		if Input.is_key_pressed(KEY_D): mv.x += 1
		if Input.is_key_pressed(KEY_W): mv.y -= 1
		if Input.is_key_pressed(KEY_S): mv.y += 1
		if mv != Vector2.ZERO:
			follow = -1
			var f := Vector3(sin(yaw), 0, cos(yaw)) * -1.0
			var r := Vector3(cos(yaw), 0, -sin(yaw))
			t_target += (r * mv.x - f * mv.y) * t_dist * delta * .8
		if Input.is_key_pressed(KEY_Q): yaw += delta * 1.4
		if Input.is_key_pressed(KEY_E): yaw -= delta * 1.4
	var k := minf(1, delta * 8)
	target = target.lerp(t_target, k)
	dist = lerpf(dist, t_dist, k)
	_place_cam()


func _place_cam() -> void:
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = target + off
	cam.look_at(target, Vector3.UP)
	sun.directional_shadow_max_distance = clampf(dist * 3, 20, 120)
	if label_root:
		label_root.visible = dist > 25


func _ground_at(sp: Vector2) -> Vector3:
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if absf(d.y) < 1e-4:
		return target
	var t := -o.y / d.y
	return o + d * t


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			t_dist = clampf(t_dist / 1.15, 1.5, 1200)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			t_dist = clampf(t_dist * 1.15, 1.5, 1200)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			if e.pressed:
				dragging = 1
				set_meta("down", e.position)
			else:
				dragging = 0
				if e.position.distance_to(get_meta("down", e.position)) < 4:
					_click(e.position)
			accept_event()
		elif e.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			grab_focus()
			dragging = 2 if e.pressed else 0
			accept_event()
	elif e is InputEventMouseMotion and dragging:
		if dragging == 1:
			if e.relative.length() > 0:
				follow = -1
			var a := _ground_at(e.position - e.relative)
			var b := _ground_at(e.position)
			t_target -= b - a
			target -= b - a
		else:
			yaw -= e.relative.x * .006
			pitch = clampf(pitch + e.relative.y * .004, deg_to_rad(12), deg_to_rad(88))
	elif e is InputEventMagnifyGesture:
		t_dist = clampf(t_dist / e.factor, 1.5, 1200)
	elif e is InputEventPanGesture:
		yaw -= e.delta.x * .03
		pitch = clampf(pitch + e.delta.y * .02, deg_to_rad(12), deg_to_rad(88))


## Click a train to ride along with it.
func _click(sp: Vector2) -> void:
	var best := -1
	var bd := 22.0
	for k in trains.size():
		var p: Vector3 = trains[k].node.position
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(sp)
		if d < bd:
			bd = d
			best = k
	if best >= 0:
		follow = best
		t_dist = minf(t_dist, 6.0)
		train_followed.emit(trains[best].name)
	elif follow >= 0:
		stop_follow()
