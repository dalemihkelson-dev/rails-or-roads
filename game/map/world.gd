extends Node2D
const Harbour := preload("res://map/harbour.gd")
const UI := preload("res://ui/ui.gd")
const JS := preload("res://sim/js.gd")
const Region := preload("res://ui/region.gd")
const GameSim := preload("res://sim/sim.gd")
## The map: real OpenStreetMap roads, buildings, parks and water around the
## Golden Horseshoe, plus the simulation's zones, highways, transit lines and
## moving vehicles. Coordinates are the browser game's map units.

const LineLayer := preload("res://map/line_layer.gd")

const LON0 := -80.62
const LAT1 := 44.50
const K := 793.6
const KX := 0.723 * 793.6
const KM_PER_UNIT := 111.2 / 793.6

const PAL := {
	"land": Color("#ece7db"), "lake": Color("#a9d4ea"), "lakeEdge": Color("#86bcd9"), "park": Color("#cfe4bd"),
	"river": Color("#93c6e2"), "minor": Color("#ffffff"), "minorC": Color("#cfc5b1"), "art": Color("#ffd970"), "artC": Color("#b5964a"),
	"hwC": Color("#39414a"), "ink": Color("#22303b"), "ink2": Color("#5b6873"), "halo": Color(0.965, 0.953, 0.92, .92),
	"bldRoof": Color("#e7e1d4"), "bldWall": Color("#c9c0ae"), "bldTall": Color("#a9bfd2"), "bldTallW": Color("#7f99b1"),
	"gb": Color(0.247, 0.56, 0.247, .16), "shadow": Color(0.12, 0.16, 0.2, .12)}
const TRKC := ["#98002e", "#555e66", "#f37021", "#da251d", "#f8c300", "#00923f", "#a21a68", "#f37021", "#8f8f8f", "#1e90ff", "#00a3e0", "#6cbe45"]
const LINE_W := {"subway": 4.2, "lrt": 3.4, "go": 2.8, "up": 2.2, "brt": 2.4, "streetcar": 1.7, "bus": 1.1, "hsr": 3.2}

var sim: GameSim
var zoom = 1.0
var zl = 0.0
var metric = "time"
var sel_zone = -1
var show_proposed = true
var show_buses = false
var draft = null          # line being drawn: {pts: [[lon, lat]], color: String, fc}
var v6_layer: Node2D

var osm = {}
var line_layers: Array = []
var hw_layer: Node2D
var zone_layer: Node2D
var transit_layer: Node2D
var label_layer: Node2D
var dyn_layer: Node2D
var bld_mesh: MeshInstance2D
var park_mesh: MeshInstance2D
var font: Font

var osm_hw: Array = []     # [{pts: PackedVector2Array, z: int}]
var stations: Array = []   # [{p: Vector2, n: String, t: int}]
var vehicles: Array = []
var t_anim = 0.0


static func P(lo: float, la: float) -> Vector2:
	return Vector2((lo - LON0) * KX, (LAT1 - la) * K)


func setup(s: GameSim) -> void:
	sim = s
	font = ThemeDB.fallback_font
	_build_base()
	_build_overlays()
	refresh()


# ---------------------------------------------------------------- data
func _dec(a: Array, o: int, sc: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	if a.size() < o + 2:
		return pts
	var x: float = a[o]
	var y: float = a[o + 1]
	pts.append(Vector2(x / sc, y / sc))
	var k = o + 2
	while k + 1 < a.size():
		x += a[k]
		y += a[k + 1]
		pts.append(Vector2(x / sc, y / sc))
		k += 2
	return pts


## Precomputed triangles for water polygons (tools/triangulate_osm.py). The Lake
## Ontario outline touches itself in a few places, which Godot's triangulator rejects.
var water_tris: Array = []


func tris_for(pts: PackedVector2Array, pre) -> PackedInt32Array:
	var tri = Geometry2D.triangulate_polygon(pts)
	if tri.is_empty() and pre is Array and pre.size() > 0:
		return PackedInt32Array(pre)
	return tri


func _poly_mesh(polys: Array, colors: Array, pre: Array = []) -> ArrayMesh:
	var verts = PackedVector2Array()
	var cols = PackedColorArray()
	var idx = PackedInt32Array()
	for n in polys.size():
		var pts: PackedVector2Array = polys[n]
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var tri = tris_for(pts, pre[n] if n < pre.size() else null)
		if tri.is_empty():
			continue
		var base = verts.size()
		verts.append_array(pts)
		var c: Color = colors[n]
		for i in pts.size():
			cols.append(c)
		for t in tri:
			idx.append(base + t)
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m = ArrayMesh.new()
	if verts.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _mesh_node(m: ArrayMesh) -> MeshInstance2D:
	var mi = MeshInstance2D.new()
	mi.mesh = m
	add_child(mi)
	return mi


func _layer(fade_from := -99.0, fade_to := -99.0) -> Node2D:
	var l: Node2D = LineLayer.new()
	l.fade_from = fade_from
	l.fade_to = fade_to
	add_child(l)
	line_layers.append(l)
	return l


func _build_base() -> void:
	var f = FileAccess.open(Region.file("osm.json"), FileAccess.READ)
	osm = JSON.parse_string(f.get_as_text())
	if FileAccess.file_exists(Region.file("osm_tris.json")):
		var tj = JSON.parse_string(FileAccess.open(Region.file("osm_tris.json"), FileAccess.READ).get_as_text())
		if tj is Dictionary and tj.has("water"):
			water_tris = tj.water
	# land
	var land = Polygon2D.new()
	land.polygon = PackedVector2Array([Vector2(-3000, -3000), Vector2(4000, -3000), Vector2(4000, 4000), Vector2(-3000, 4000)])
	land.color = PAL.land
	add_child(land)
	# water (Lake Ontario, Lake Simcoe, rivers and ponds); w=0 marks islands of land
	var wp = []
	var wc = []
	for a in osm.water:
		wp.append(_dec(a, 1, 10))
		wc.append(PAL.lake if a[0] else PAL.land)
	if wp.is_empty():
		var shore = PackedVector2Array()
		for q in sim.T.SHORE:
			shore.append(P(q[0], q[1]))
		wp.append(shore)
		wc.append(PAL.lake)
	_mesh_node(_poly_mesh(wp, wc, water_tris if wp.size() == water_tris.size() else []))
	var edge = _layer()
	var es = PackedVector2Array()
	for n in wp.size():
		if wc[n] == PAL.lake:
			var pts: PackedVector2Array = wp[n]
			es.append_array(LineLayer.to_segs(pts))
	edge.add_group(es, PAL.lakeEdge, 1.0, true)
	# parks
	var pp = []
	var pc = []
	for a in osm.parks:
		pp.append(_dec(a, 1, 10))
		pc.append(PAL.park)
	park_mesh = _mesh_node(_poly_mesh(pp, pc))
	# greenbelt
	var gbp = []
	var gbc = []
	for g in sim.T.GB:
		var poly = PackedVector2Array()
		for q in g:
			poly.append(P(q[0], q[1]))
		gbp.append(poly)
		gbc.append(PAL.gb)
	_mesh_node(_poly_mesh(gbp, gbc))
	# rivers
	var riv = _layer()
	var rs = PackedVector2Array()
	for a in osm.rivers:
		rs.append_array(LineLayer.to_segs(_dec(a, 0, 10)))
	riv.add_group(rs, PAL.river, [[1, .6], [4, 1.6], [6, 3]], true)
	# zones (bubbles) sit under the roads
	zone_layer = DrawLayer.new(_draw_zones)
	add_child(zone_layer)
	# roads: class 3 minor streets, class 2 arterials, 0-1 highways
	var roads: Array = osm.roads.r
	var minor = PackedVector2Array()
	var art = PackedVector2Array()
	for c in roads.size():
		for a in roads[c]:
			var pts = _dec(a, 1, 10)
			if c <= 1:
				var mp: Vector2 = pts[int(pts.size() / 2.0)]
				osm_hw.append({"pts": pts, "z": _nearest_xy(mp)})
			elif c == 2:
				art.append_array(LineLayer.to_segs(pts))
			else:
				minor.append_array(LineLayer.to_segs(pts))
	var l3 = _layer(2, 3)
	l3.add_group(minor, PAL.minorC, [[2, .5], [3.5, 1.1], [5, 2.6], [6, 4.2], [7, 7]], true, 1.4)
	l3.add_group(minor, PAL.minor, [[2, .5], [3.5, 1.1], [5, 2.6], [6, 4.2], [7, 7]], true)
	var l2 = _layer(.6, 1.4)
	l2.add_group(art, PAL.artC, [[.6, .5], [2, 1.3], [3.5, 2.3], [5, 4], [6, 6], [7, 10]], true, 1.4)
	l2.add_group(art, PAL.art, [[.6, .5], [2, 1.3], [3.5, 2.3], [5, 4], [6, 6], [7, 10]], true)
	hw_layer = DrawLayer.new(_draw_highways)
	add_child(hw_layer)
	# real rail tracks (faint, under the schematic lines)
	var trk = _layer(2.5, 3.5)
	for a in osm.get("trk", []):
		var pts = _dec(a, 2, 10)
		var col = Color(TRKC[int(a[1]) % TRKC.size()])
		col.a = .55
		trk.add_group(LineLayer.to_segs(pts), col, [[2.5, 1], [5, 2.2], [7, 4]], true)
	# buildings, drawn as 2.5D blocks
	_build_buildings()
	# stations
	var stn = osm.get("stn")
	if stn:
		for a in stn.s:
			stations.append({"p": Vector2(a[2] / 10.0, a[3] / 10.0), "n": stn.n[int(a[4])], "t": int(a[0])})


func _nearest_xy(p: Vector2) -> int:
	var b = 0
	var bd = 1e18
	for i in sim.N:
		var z = sim.ZD[i]
		var d = p.distance_squared_to(P(z.lo, z.la))
		if d < bd:
			bd = d
			b = i
	return b


func _build_buildings() -> void:
	var list = []
	for a in osm.bld.b:
		var pts = _dec(a, 2, 100)
		if pts.size() > 2 and pts[0].is_equal_approx(pts[-1]):
			pts = pts.slice(0, pts.size() - 1)
		if pts.size() < 3:
			continue
		var bb = Rect2(pts[0], Vector2.ZERO)
		for q in pts:
			bb = bb.expand(q)
		list.append({"h": float(a[0]), "pts": pts, "y": bb.end.y})
	list.sort_custom(func(a, b): return a.y < b.y)
	var verts = PackedVector2Array()
	var cols = PackedColorArray()
	var idx = PackedInt32Array()
	for b in list:
		var L: float = b.h / KM_PER_UNIT / 1000.0 * 1.6
		var tall: bool = b.h >= 90
		var pts: PackedVector2Array = b.pts
		var tri = Geometry2D.triangulate_polygon(pts)
		if tri.is_empty():
			continue
		# shadow
		var base = verts.size()
		for q in pts:
			verts.append(q + Vector2(L * .35, L * .12))
			cols.append(PAL.shadow)
		for t in tri:
			idx.append(base + t)
		# walls
		var wall: Color = PAL.bldTallW if tall else PAL.bldWall
		for i in pts.size():
			var a2: Vector2 = pts[i]
			var d2: Vector2 = pts[(i + 1) % pts.size()]
			var w0 = verts.size()
			verts.append_array(PackedVector2Array([a2, d2, d2 - Vector2(0, L), a2 - Vector2(0, L)]))
			var shade = wall.darkened(.08 if d2.x < a2.x else 0.0)
			cols.append_array(PackedColorArray([shade, shade, shade, shade]))
			idx.append_array(PackedInt32Array([w0, w0 + 1, w0 + 2, w0, w0 + 2, w0 + 3]))
		# roof
		base = verts.size()
		var roof: Color = PAL.bldTall if tall else PAL.bldRoof
		for q in pts:
			verts.append(q - Vector2(0, L))
			cols.append(roof)
		for t in tri:
			idx.append(base + t)
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m = ArrayMesh.new()
	if verts.size():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	bld_mesh = _mesh_node(m)


func _build_overlays() -> void:
	transit_layer = DrawLayer.new(_draw_transit)
	add_child(transit_layer)
	label_layer = DrawLayer.new(_draw_labels)
	add_child(label_layer)
	v6_layer = DrawLayer.new(_draw_v6)
	add_child(v6_layer)
	dyn_layer = DrawLayer.new(_draw_vehicles)
	add_child(dyn_layer)


# ---------------------------------------------------------------- view
func set_view(cam_zoom: float, view_w: float) -> void:
	zoom = cam_zoom
	zl = log(1400.0 * cam_zoom / maxf(1, view_w)) / log(2.0)
	for l in line_layers:
		l.set_view(zoom, zl)
	park_mesh.modulate.a = clampf((zl + .5) / 1.0, .35, 1)
	bld_mesh.visible = zl >= 3.5
	bld_mesh.modulate.a = clampf((zl - 3.5) / .6, 0, 1)
	for n in [zone_layer, hw_layer, transit_layer, label_layer, v6_layer, dyn_layer]:
		n.queue_redraw()


func px(v: float) -> float:
	return v / zoom


func refresh() -> void:
	_make_vehicles()
	for n in [zone_layer, hw_layer, transit_layer, label_layer, v6_layer]:
		n.queue_redraw()


func _process(delta: float) -> void:
	t_anim += delta
	if dyn_layer and zl > .8:
		dyn_layer.queue_redraw()


# ---------------------------------------------------------------- metrics
func zone_metric(i: int) -> Dictionary:
	var st: Dictionary = sim.st
	var m: Dictionary = st.last.m
	var z: Dictionary = st.z[i]
	match metric:
		"tti":
			return {"t": (st.tti[i] - 1.1) / .7, "label": "+%d%% delay" % roundi((st.tti[i] - 1) * 100)}
		"share", "flows":
			return {"t": 1 - m.share[i] / .55, "label": "%d%% transit" % roundi(m.share[i] * 100)}
		"growth":
			var g: float = z.pop / sim.ZD[i].pop - 1
			return {"t": 1 - g / 1.2, "label": "%s%d%% people" % ["+" if g >= 0 else "", roundi(g * 100)]}
		"price":
			var p = sim.homePrice(i)
			return {"t": (p - .6) / 1.2, "label": "$%sM homes" % JS.fixed_str(p, 2)}
		"active":
			return {"t": 1 - m.act[i] / .35, "label": "%d%% walk/bike" % roundi(m.act[i] * 100)}
		"cars":
			var c: float = st.hh.zones[i].cars if st.get("hh") else 1.0
			return {"t": (c - .5) / 1.4, "label": "%s cars/household" % JS.fixed_str(c, 1)}
	return {"t": (m.avgT[i] - 25) / 30.0, "label": "%d min commute" % roundi(m.avgT[i])}


# ---------------------------------------------------------------- drawing
func _draw_zones(c: Node2D) -> void:
	var za = clampf((1.6 if metric == "tti" else 2.8) - zl * .55, 0, 1)
	if za < .02:
		return
	for i in sim.N:
		var d = sim.ZD[i]
		var p = P(d.lo, d.la)
		var r: float = sqrt(sim.st.z[i].pop) * 42
		var col = UI.scale(zone_metric(i).t)
		var fill = col
		fill.a = (.13 if metric == "tti" else .24) * za
		c.draw_circle(p, r, fill)
		var ring = col
		ring.a = .55 * za
		c.draw_arc(p, r, 0, TAU, 64, ring, px(3.0 if i == sel_zone else 1.6), true)


func _draw_highways(c: Node2D) -> void:
	var w = LineLayer.interp([[0, 1.4], [1.5, 2.2], [3, 3.4], [4.5, 5], [6, 8], [7, 12]], zl)
	var cols = []
	for i in sim.N:
		cols.append(UI.scale((sim.st.tti[i] - 1.1) / .7))
	for h in osm_hw:
		c.draw_polyline(h.pts, PAL.hwC, px(w + 2.2), true)
	for h in osm_hw:
		c.draw_polyline(h.pts, cols[h.z], px(w), true)
	# highways the simulation adds (new expressways, widenings under construction)
	for h in sim.HW:
		var pr = h.get("proj")
		if not pr:
			continue
		var s: String = sim.pstatus(pr)
		if s == "" or s == "cancelled" or (s == "proposed" and not show_proposed):
			continue
		var pts = PackedVector2Array()
		for q in h.pts:
			pts.append(P(q[0], q[1]))
		var col: Color = cols[h.seg[0][0]] if s == "open" else Color("#8a8f94")
		if s != "open":
			col.a = .8 if s == "building" else .45
		_dashed(c, pts, col, px(w + (1.0 if s == "open" else 0.0)), s != "open", 7 if s == "building" else 3)


func line_status(l: Dictionary) -> String:
	if not l.get("proj"):
		return l.status
	var s: String = sim.pstatus(l.proj)
	return s if s != "" else l.status


## The Trent-Severn Waterway: channel, lakes, locks and lift locks.
func _draw_waterway(c: Node2D) -> void:
	var WW = load("res://map/waterway.gd")
	if not Region.has("waterway"):
		WW = null
	for lk in (WW.LAKES if WW else []):
		var ctr = P(lk[1][0], lk[1][1])
		var hx: float = lk[2][0] / KM_PER_UNIT
		var hy: float = lk[2][1] / KM_PER_UNIT
		var ring = PackedVector2Array()
		for k in 32:
			var a = TAU * k / 32.0
			ring.append(ctr + Vector2(cos(a) * hx, sin(a) * hy).rotated(deg_to_rad(lk[3])))
		c.draw_colored_polygon(ring, PAL.lake)
	var pts = PackedVector2Array()
	for q in (WW.ROUTE if WW else []):
		pts.append(P(q[0], q[1]))
	if pts.size() > 1:
		c.draw_polyline(pts, PAL.lakeEdge, px(3.2), true)
	if pts.size() > 1:
		c.draw_polyline(pts, PAL.river, px(2), true)
	if WW and zl >= 1.5:
		for lk in WW.LOCKS:
			var p = P(lk[1][0], lk[1][1])
			var big = lk[2] != "lock"
			c.draw_circle(p, px(4.5 if big else 3), Color("#1d5fb8") if big else Color("#3f7fb0"))
			c.draw_arc(p, px(4.5 if big else 3), 0, TAU, 12, Color.WHITE, px(1.2), true)
			if big or zl >= 3.2:
				_text(c, p - Vector2(0, px(11)), String(lk[0]), 11 if big else 10, Color("#1d4f7a"))
	if WW and zl < 3:
		_text(c, P(-78.6, 44.62), "Trent-Severn Waterway", 12, Color("#1d4f7a"))
	# Toronto Island ferries and the Billy Bishop airport ferry
	if Region.has("island") and zl >= 3:
		var t = P(Harbour.FERRY_TERMINAL[0], Harbour.FERRY_TERMINAL[1])
		for d in Harbour.DOCKS:
			_dashed(c, PackedVector2Array([t, P(d[1][0], d[1][1])]), Color("#1d5fb8"), px(1.6), true, 4)
			if zl >= 4:
				_text(c, P(d[1][0], d[1][1]) + Vector2(0, px(10)), d[0], 10, Color("#1d4f7a"))
		_dashed(c, PackedVector2Array([P(Harbour.TUNNEL[0][0], Harbour.TUNNEL[0][1]), P(Harbour.TUNNEL[1][0], Harbour.TUNNEL[1][1])]), Color("#5b6873"), px(2), true, 2)


func _draw_transit(c: Node2D) -> void:
	_draw_waterway(c)
	var zk = LineLayer.interp([[0, .8], [2, 1], [4, 1.5], [6, 2.4], [7, 3.2]], zl)
	var order = ["bus", "go", "up", "brt", "streetcar", "lrt", "subway", "hsr"]
	var lines = sim.LINES.duplicate()
	lines.sort_custom(func(a, b): return order.find(a.kind) < order.find(b.kind))
	for l in lines:
		var s = line_status(l)
		if s == "cancelled" or (s == "proposed" and not show_proposed):
			continue
		if l.kind == "bus" and (not show_buses or zl > 3.3):
			continue
		var w: float = LINE_W.get(l.kind, 2.0) * zk
		var vis: Dictionary = sim.line_vis(l) if sim.has_method("line_vis") else {}
		if vis.get("draw", "") == "elev":
			w *= 1.18
		if vis.get("upgraded", false):
			w *= 1.12
		var pts = PackedVector2Array()
		for q in l.pts:
			pts.append(P(q[0], q[1]))
		var col = Color(l.color)
		if s == "open" and l.kind != "bus":
			c.draw_polyline(pts, PAL.land, px(w + 2.6), true)
		if s != "open":
			col.a = .85 if s == "building" else .55
		_dashed(c, pts, col, px(w), s != "open" or l.kind == "hsr", 7 if s == "building" else (10 if l.kind == "hsr" else 2))
		if vis.get("draw", "") == "elev" and s == "open":
			c.draw_polyline(pts, Color(col.r, col.g, col.b, .45), px(w + 3.4), true)
		if vis.get("upgraded", false) and s == "open":
			c.draw_polyline(pts, Color(1, 1, 1, .35), px(maxf(1.2, w * .35)), true)
		if (l.kind == "subway" or l.kind == "lrt") and s == "open" and zl >= 1.2:
			var r = px(3.0 if zl > 2 else 2.2)
			for q in pts:
				c.draw_circle(q, r, PAL.land)
				c.draw_arc(q, r, 0, TAU, 16, col, px(1.6), true)


func _dashed(c: Node2D, pts: PackedVector2Array, col: Color, width: float, dashed: bool, dash_px: float) -> void:
	if not dashed:
		c.draw_polyline(pts, col, width, true)
		return
	var on = px(dash_px)
	var off = px(4)
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var L = a.distance_to(b)
		var t = 0.0
		while t < L:
			var e = minf(L, t + on)
			c.draw_line(a.lerp(b, t / L), a.lerp(b, e / L), col, width, true)
			t = e + off


func _text(c: Node2D, p: Vector2, s: String, size: float, col: Color, halo := true) -> void:
	var fs = maxi(1, roundi(size))
	var sc = 1.0 / zoom
	var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_set_transform(p, 0, Vector2(sc, sc))
	var o = Vector2(-w / 2.0, fs * .35)
	if halo:
		c.draw_string_outline(font, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, PAL.halo)
	c.draw_string(font, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _draw_labels(c: Node2D) -> void:
	# zone names with the current metric
	if zl < 3.2:
		for i in sim.N:
			var d = sim.ZD[i]
			var p = P(d.lo, d.la)
			_text(c, p - Vector2(0, px(8)), sim.zname(i), 14 if zl > 1 else 12, PAL.ink)
			_text(c, p + Vector2(0, px(8)), zone_metric(i).label, 12, PAL.ink2)
	# stations when zoomed in
	if zl >= 4:
		for s in stations:
			c.draw_circle(s.p, px(3), Color.WHITE)
			c.draw_arc(s.p, px(3), 0, TAU, 12, PAL.ink, px(1.2), true)
			if zl >= 4.8:
				_text(c, s.p + Vector2(0, px(11)), s.n, 11, PAL.ink)
	# landmarks
	if zl >= 2.2:
		for lm in sim.T.LM:
			var p = P(lm[1], lm[2])
			c.draw_circle(p, px(3.5), UI.RED)
			if zl >= 3:
				_text(c, p - Vector2(0, px(10)), lm[0], 11, PAL.ink)
	# Dale's neighbourhood label from the map data
	for lb in osm.get("labels", []):
		if zl >= 3.5:
			_text(c, Vector2(lb[0] / 10.0, lb[1] / 10.0), lb[2], 12, Color("#2f6d2f"))


# ---------------------------------------------------------------- moving vehicles
func _make_vehicles() -> void:
	vehicles = []
	var rng = RandomNumberGenerator.new()
	rng.seed = int(sim.st.seed) * 31 + int(sim.st.year)
	for l in sim.LINES:
		if line_status(l) != "open" or l.kind == "bus":
			continue
		var pts = PackedVector2Array()
		for q in l.pts:
			pts.append(P(q[0], q[1]))
		var vis: Dictionary = sim.line_vis(l) if sim.has_method("line_vis") else {"trains": 1.0, "cars": 1.0}
		var n = maxi(2, roundi((3 if l.kind == "subway" else 2) * float(vis.get("trains", 1.0))))
		var rad: float = 2.6 * float(vis.get("cars", 1.0))
		for k in n:
			vehicles.append({"pts": pts, "len": _len(pts), "u": rng.randf(), "v": (.010 if l.kind == "go" else .016) * (1 if k % 2 == 0 else -1), "col": Color(l.color), "r": rad})
	var share = 0.0
	if sim.st.hist.size():
		share = sim.st.hist[-1].share
	for h in osm_hw:
		if h.pts.size() < 2 or rng.randf() > .55:
			continue
		var tti: float = sim.st.tti[h.z]
		vehicles.append({"pts": h.pts, "len": _len(h.pts), "u": rng.randf(), "v": .03 / tti * (1 if rng.randf() < .5 else -1), "col": Color("#eef2f5"), "r": 1.6})


func _len(pts: PackedVector2Array) -> float:
	var L = 0.0
	for i in range(1, pts.size()):
		L += pts[i - 1].distance_to(pts[i])
	return L


func _along(pts: PackedVector2Array, total: float, u: float) -> Vector2:
	var target = fposmod(u, 1.0) * total
	for i in range(1, pts.size()):
		var d = pts[i - 1].distance_to(pts[i])
		if target <= d:
			return pts[i - 1].lerp(pts[i], target / maxf(d, 1e-6))
		target -= d
	return pts[-1]


func _draw_vehicles(c: Node2D) -> void:
	if zl <= .8:
		return
	for v in vehicles:
		var speed: float = v.v * 60.0 / maxf(10.0, v.len)
		var p = _along(v.pts, v.len, v.u + t_anim * speed)
		c.draw_circle(p, px(v.r + .8), Color(0.1, 0.13, 0.16, .7))
		c.draw_circle(p, px(v.r), v.col)


static func to_lonlat(w: Vector2) -> Array:
	return [w.x / KX + LON0, LAT1 - w.y / K]


## A clicked point for the line tool, snapped to a nearby real station when zoomed in.
func snap(w: Vector2) -> Dictionary:
	if zl >= 2.4:
		for s in stations:
			if s.p.distance_to(w) < px(10):
				return {"ll": to_lonlat(s.p), "n": s.n}
	return {"ll": to_lonlat(w), "n": ""}


## Demand flows, stations on your own lines, and the line being drawn.
func _draw_v6(c: Node2D) -> void:
	var st: Dictionary = sim.st
	if metric == "flows" and st.get("last"):
		var m: Dictionary = st.last.m
		var F = []
		for i in sim.N:
			for j in sim.N:
				if i != j:
					F.append([st.z[i].pop * st.z[j].jobs * exp(-sim.DIST[i][j] / 22.0), i, j])
		F.sort_custom(func(a, b): return a[0] > b[0])
		var top = F.slice(0, 46)
		var mx: float = top[0][0]
		top.reverse()
		for f in top:
			var a = P(sim.ZD[f[1]].lo, sim.ZD[f[1]].la)
			var b = P(sim.ZD[f[2]].lo, sim.ZD[f[2]].la)
			var mid = (a + b) / 2.0 + Vector2(b.y - a.y, -(b.x - a.x)) * .18
			var col = UI.scale(1 - m.share[f[1]] / .5)
			col.a = .75
			var pts = PackedVector2Array()
			for k in 17:
				var t = k / 16.0
				pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
			c.draw_polyline(pts, col, px(1 + 5 * f[0] / mx), true)
			c.draw_circle(pts[12], px(1.5 + 2 * f[0] / mx), col)
	# stations on lines you drew
	for g in st.get("gen", []):
		if not g.p.get("custom"):
			continue
		var l = sim.LINE_BY_PROJ.get(g.p.id)
		var s: String = sim.pstatus(g.p.id)
		if not l or s == "cancelled" or (s == "proposed" and not show_proposed):
			continue
		var r = px(5 if zl > 2 else 3.5)
		for q in l.pts:
			var p = P(q[0], q[1])
			c.draw_circle(p, r, Color.WHITE if s == "open" else PAL.land)
			c.draw_arc(p, r, 0, TAU, 16, Color(l.color), px(2.4), true)
		if zl >= 1:
			var q: Array = l.pts[int(l.pts.size() / 2)]
			var lab: String = l.name + (" · %dk riders/day" % roundi(sim.lineRidersNow(g.p.id) / 1000.0) if s == "open" else " (building)" if s == "building" else " (proposed)")
			_text(c, P(q[0], q[1]) - Vector2(0, px(12)), lab, 12, PAL.ink)
	# the draft
	if draft and draft.pts.size():
		var col = Color(draft.color)
		var pts = PackedVector2Array()
		for q in draft.pts:
			pts.append(P(q[0], q[1]))
		if pts.size() > 1:
			c.draw_polyline(pts, Color.WHITE, px(9), true)
			c.draw_polyline(pts, col, px(5), true)
		for k in pts.size():
			var r = px(7 if k == 0 or k == pts.size() - 1 else 5.5)
			c.draw_circle(pts[k], r, Color.WHITE)
			c.draw_arc(pts[k], r, 0, TAU, 20, col, px(3), true)
		if draft.get("fc"):
			var fc: Dictionary = draft.fc
			for i in fc.zones.slice(0, 6):
				var d: float = fc.share[i] * 100
				_text(c, P(sim.ZD[i].lo, sim.ZD[i].la) + Vector2(0, px(22)), "%s%s pts transit" % ["+" if d >= 0 else "", JS.fixed_str(d, 1)], 11, Color("#1f6fb2"))


class DrawLayer:
	extends Node2D
	var fn: Callable

	func _init(f: Callable) -> void:
		fn = f

	func _draw() -> void:
		fn.call(self)
