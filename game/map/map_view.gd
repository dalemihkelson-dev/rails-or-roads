extends SubViewportContainer
const UI := preload("res://ui/ui.gd")
const GameSim := preload("res://sim/sim.gd")
## Hosts the map world in its own viewport and handles pan, zoom, hover and click.

signal zone_hovered(i: int)
signal zone_clicked(i: int)
signal map_clicked(world_pos: Vector2, screen_pos: Vector2)

const World := preload("res://map/world.gd")

var vp: SubViewport
var world: Node2D
var cam: Camera2D
var dragging = false
var drag_from = Vector2.ZERO
var moved = false
var target_zoom = 1.0
var hover_zone = -1
var follow = Vector2.INF   # fly-to target


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.msaa_2d = Viewport.MSAA_4X
	vp.handle_input_locally = false
	vp.transparent_bg = false
	add_child(vp)
	world = World.new()
	vp.add_child(world)
	cam = Camera2D.new()
	vp.add_child(cam)
	cam.make_current()


func setup(sim: GameSim) -> void:
	world.setup(sim)
	await get_tree().process_frame
	fit_region()


## Show the whole region (region.json "fit" is [x, y, w, h] in map units; region 1 keeps the browser game's view).
func fit_region() -> void:
	var fr = Region.data().get("fit", [370, 303, 720, 560])
	var r = Rect2(fr[0], fr[1], fr[2], fr[3])
	var sz = size if size.x > 10 else Vector2(1000, 700)
	cam.position = r.get_center()
	target_zoom = minf(sz.x / r.size.x, sz.y / r.size.y)
	cam.zoom = Vector2(target_zoom, target_zoom)
	_changed()


func fly_to(p: Vector2, z: float) -> void:
	follow = p
	target_zoom = z


func _process(delta: float) -> void:
	var zc = cam.zoom.x
	var changed = false
	if absf(zc - target_zoom) > zc * .002:
		var nz = lerpf(zc, target_zoom, minf(1, delta * 12))
		# keep the point under the mouse fixed while zooming
		var m = get_local_mouse_position()
		if follow == Vector2.INF and Rect2(Vector2.ZERO, size).has_point(m):
			var before = screen_to_world(m)
			cam.zoom = Vector2(nz, nz)
			cam.position += before - screen_to_world(m)
		else:
			cam.zoom = Vector2(nz, nz)
		changed = true
	if follow != Vector2.INF:
		cam.position = cam.position.lerp(follow, minf(1, delta * 6))
		if cam.position.distance_to(follow) < 1 / cam.zoom.x and absf(cam.zoom.x - target_zoom) < cam.zoom.x * .01:
			follow = Vector2.INF
		changed = true
	# keyboard pan
	var dir = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if dir != Vector2.ZERO and has_focus():
		cam.position += dir * 600 * delta / cam.zoom.x
	if changed:
		_changed()


func _changed() -> void:
	world.set_view(cam.zoom.x, size.x)


func screen_to_world(p: Vector2) -> Vector2:
	return cam.position + (p - size / 2.0) / cam.zoom.x


func world_to_screen(p: Vector2) -> Vector2:
	return (p - cam.position) * cam.zoom.x + size / 2.0


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			follow = Vector2.INF
			target_zoom = clampf(target_zoom * 1.18, .5, 220)
			accept_event()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			follow = Vector2.INF
			target_zoom = clampf(target_zoom / 1.18, .5, 220)
			accept_event()
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if e.pressed:
				grab_focus()
				dragging = true
				moved = false
				drag_from = e.position
				follow = Vector2.INF
			else:
				dragging = false
				if not moved and e.button_index == MOUSE_BUTTON_LEFT:
					map_clicked.emit(screen_to_world(e.position), e.position)
					zone_clicked.emit(_zone_at(e.position))
			accept_event()
	elif e is InputEventMouseMotion:
		if dragging:
			var d: Vector2 = e.position - drag_from
			if d.length() > 3:
				moved = true
			cam.position -= e.relative / cam.zoom.x
			drag_from = e.position if moved else drag_from
		else:
			var z = _zone_at(e.position)
			if z != hover_zone:
				hover_zone = z
				zone_hovered.emit(z)
	elif e is InputEventMagnifyGesture:
		target_zoom = clampf(target_zoom * e.factor, .5, 220)
	elif e is InputEventPanGesture:
		cam.position += e.delta * 8 / cam.zoom.x


## Nearest zone centre within its bubble (or -1).
func _zone_at(sp: Vector2) -> int:
	var w = screen_to_world(sp)
	var sim: GameSim = world.sim
	var best = -1
	var bd = 1e18
	for i in sim.N:
		var c = World.P(sim.ZD[i].lo, sim.ZD[i].la)
		var d = w.distance_to(c)
		var r: float = maxf(sqrt(sim.st.z[i].pop) * 42, 18 / cam.zoom.x)
		if d < r and d < bd:
			bd = d
			best = i
	return best


func zoom_by(f: float) -> void:
	follow = Vector2.INF
	target_zoom = clampf(target_zoom * f, .5, 220)
