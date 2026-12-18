class_name KitMesh
## Turns a glTF model from a free kit (Kenney's CC0 kits, fetched by tools/fetch_assets.sh)
## into one vertex-coloured mesh that the city's own shaders can draw in a MultiMesh:
## every part of the model is merged, the palette texture (or the material colour) is
## baked into vertex colours (sRGB, like the rest of the city), and the model is scaled,
## turned to face -Z and stood on y = 0.
##
## Options (all optional):
##   length: longest horizontal side in map units; height: total height instead
##   paint: the model's most used saturated colour turns white, so the instance colour paints it
##   lamps: near-white parts at the front become headlights and red parts at the back tail lights (UV2.x 1 and 2)
##   trunk: parts whose material name says wood or bark get UV2.x = 1, the rest 0.25 (for the tree shader)
##   tris: simplify to at most about this many triangles (for models drawn thousands of times);
##         uses Godot's mesh simplifier and keeps the most detailed level that fits
## Returns null when the file is missing (the game then uses its own simple shapes).

static var _cache := {}


static func bake(path: String, opts: Dictionary) -> ArrayMesh:
	var key = path + JSON.stringify(opts)
	if _cache.has(key):
		return _cache[key]
	if not ResourceLoader.exists(path):
		return null
	var ps = load(path)
	if not (ps is PackedScene):
		return null
	var root: Node = ps.instantiate()
	var parts: Array = []
	_collect(root, Transform3D(), parts)
	if parts.is_empty():
		root.free()
		return null
	# gather triangles: position, normal, sRGB colour, and whether it's bark
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var wood := PackedByteArray()
	var images := {}
	for part in parts:
		var mi: MeshInstance3D = part[0]
		var xf: Transform3D = part[1]
		var mesh: Mesh = mi.mesh
		for si in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			var mat = mi.get_active_material(si)
			var tint := Color.WHITE
			var img: Image = null
			var is_wood := false
			if mat is BaseMaterial3D:
				tint = mat.albedo_color
				var n: String = (mat.resource_name + " " + mi.name).to_lower()
				is_wood = n.contains("wood") or n.contains("bark") or n.contains("trunk")
				if mat.albedo_texture:
					var t: Texture2D = mat.albedo_texture
					if not images.has(t):
						var im: Image = t.get_image()
						if im and im.is_compressed():
							im.decompress()
						images[t] = im
					img = images[t]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nn = arr[Mesh.ARRAY_NORMAL]
			var uv = arr[Mesh.ARRAY_TEX_UV]
			var vc = arr[Mesh.ARRAY_COLOR]
			var idx = arr[Mesh.ARRAY_INDEX]
			var order: PackedInt32Array = idx if idx is PackedInt32Array and idx.size() else PackedInt32Array(range(v.size()))
			for i in order:
				pos.append(xf * v[i])
				nrm.append((xf.basis * (nn[i] if nn is PackedVector3Array and nn.size() > i else Vector3.UP)).normalized())
				var c := tint
				if img and uv is PackedVector2Array and uv.size() > i:
					var u: Vector2 = uv[i]
					var px := Vector2i(clampi(int(fposmod(u.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(u.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
					c = img.get_pixelv(px) * tint
				if vc is PackedColorArray and vc.size() > i:
					c *= vc[i]
				col.append(c)
				wood.append(1 if is_wood else 0)
	root.free()
	# scale, turn and stand on the ground
	var bb := AABB(pos[0], Vector3.ZERO)
	for p in pos:
		bb = bb.expand(p)
	var k: float
	if opts.has("height"):
		k = float(opts.height) / maxf(bb.size.y, 1e-4)
	else:
		k = float(opts.get("length", 1.0)) / maxf(maxf(bb.size.x, bb.size.z), 1e-4)
	var turn := Basis(Vector3.UP, PI) if opts.get("turn", true) else Basis()
	var xf := Transform3D(turn.scaled(Vector3(k, k, k)), Vector3.ZERO)
	xf.origin = -(xf.basis * Vector3(bb.get_center().x, bb.position.y, bb.get_center().z))
	# the paint colour: the most used clearly coloured shade, by triangle area
	var paint := Color(-1, -1, -1)
	if opts.get("paint", false):
		var area := {}
		var t := 0
		while t + 2 < pos.size():
			var c: Color = col[t]
			if c.s > 0.25 and c.v > 0.25:
				var q := Color(snappedf(c.r, .02), snappedf(c.g, .02), snappedf(c.b, .02))
				area[q] = area.get(q, 0.0) + (pos[t + 1] - pos[t]).cross(pos[t + 2] - pos[t]).length()
			t += 3
		var best := 0.0
		for q in area:
			if area[q] > best:
				best = area[q]
				paint = q
	var lamps: bool = opts.get("lamps", false)
	var trunk: bool = opts.get("trunk", false)
	var zmin := INF
	var zmax := -INF
	for p in pos:
		var q: Vector3 = xf * p
		zmin = minf(zmin, q.z)
		zmax = maxf(zmax, q.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pos.size():
		var q: Vector3 = xf * pos[i]
		var c: Color = col[i]
		# every shade of the paint colour (the palette bakes in light and shadow) turns grey,
		# keeping its brightness relative to the main shade
		if paint.r >= 0 and c.s > 0.25 and absf(wrapf(c.h - paint.h, -0.5, 0.5)) < 0.05:
			var g := clampf(c.v / maxf(paint.v, 0.01), 0.0, 1.0)
			c = Color(g, g, g)
		var lamp := 0.0
		if lamps:
			var front := q.z < zmin + (zmax - zmin) * .12   # faces -Z after the turn
			var back := q.z > zmax - (zmax - zmin) * .12
			if front and c.v > .85 and c.s < .35:
				lamp = 1.0
			elif back and c.r > .55 and c.g < .35 and c.b < .35:
				lamp = 2.0
		if trunk:
			# the tree shader colours leaves itself (instance colour, seasons); bark stays brown
			lamp = 1.0 if wood[i] else 0.25
			c = Color(0.42, 0.31, 0.22) if wood[i] else Color(1, 1, 1)
		st.set_color(c)
		st.set_uv2(Vector2(lamp, 0))
		st.set_normal((xf.basis * nrm[i]).normalized())
		st.add_vertex(q)
	var out := st.commit()
	if opts.has("tris"):
		out = _simplify(st, out, int(opts.tris))
	_cache[key] = out
	return out


## The most detailed automatic level of detail with at most `target` triangles
## (the coarsest one when none is that small).
static func _simplify(st: SurfaceTool, full: ArrayMesh, target: int) -> ArrayMesh:
	var arr := full.surface_get_arrays(0)
	if arr[Mesh.ARRAY_VERTEX].size() / 3 <= target:
		return full
	st.index()
	arr = st.commit_to_arrays()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(25, 60, [])
	var pick := PackedInt32Array()
	for l in im.get_surface_lod_count(0):
		pick = im.get_surface_lod_indices(0, l)
		if pick.size() / 3 <= target:
			break
	if pick.is_empty():
		return full
	arr[Mesh.ARRAY_INDEX] = pick
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


static func _collect(n: Node, xf: Transform3D, out: Array) -> void:
	var x := xf
	if n is Node3D:
		x = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([n, x])
	for c in n.get_children():
		_collect(c, x, out)
