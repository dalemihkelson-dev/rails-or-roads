extends RefCounted
## Keeps the 3D map's labels from piling on top of each other, like a city builder's map:
## every few frames each visible Label3D is measured on screen, and a label that would
## overlap one with a higher priority fades out (it fades back in when there is room).
##
## Priority: a label's "prio" meta if set, else its font size. Ties go to the label nearer
## the camera. Only the label's transparency is touched, so code that shows, hides or fades
## labels (modulate) keeps working.

const PAD := 4.0          # pixels kept clear around each label
const FADE := 6.0         # fade speed (per second)

var _hidden := {}         # Label3D instance id -> true while it is being faded out
var _t := 0.0


## Call every frame. root: the 3D scene; cam: its camera; px_h: viewport height in pixels.
func update(delta: float, root: Node, cam: Camera3D, px_h: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		_place(root, cam, px_h)
	for lb in root.find_children("*", "Label3D", true, false):
		var want := 1.0 if _hidden.has(lb.get_instance_id()) else 0.0
		lb.transparency = move_toward(lb.transparency, want, delta * FADE)


func _place(root: Node, cam: Camera3D, px_h: float) -> void:
	_hidden.clear()
	var font: Font = ThemeDB.fallback_font
	# screen pixels per world unit at distance 1 (fixed-size labels are drawn as if at distance 1)
	var k := px_h / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	var cands := []
	for lb: Label3D in root.find_children("*", "Label3D", true, false):
		if not lb.is_visible_in_tree() or lb.text.is_empty() or lb.modulate.a < 0.05:
			continue
		var wp := lb.global_position
		if cam.is_position_behind(wp):
			continue
		var d := cam.global_position.distance_to(wp)
		var s := k * lb.pixel_size / (1.0 if lb.fixed_size else maxf(d, 1e-3))
		var f: Font = lb.font if lb.font else font
		var size: Vector2
		if lb.autowrap_mode != TextServer.AUTOWRAP_OFF and lb.width > 0:
			size = f.get_multiline_string_size(lb.text, HORIZONTAL_ALIGNMENT_CENTER, lb.width, lb.font_size)
		else:
			size = f.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_CENTER, -1, lb.font_size)
		size *= s
		var c := cam.unproject_position(wp) + Vector2(lb.offset.x, -lb.offset.y) * s
		var rect := Rect2(c - size * 0.5, size).grow(PAD)
		cands.append([float(lb.get_meta("prio", lb.font_size)), -d, rect, lb])
	# most important first, then nearest
	cands.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	var placed: Array[Rect2] = []
	for c in cands:
		var free := true
		for r in placed:
			if r.intersects(c[2]):
				free = false
				break
		if free:
			placed.append(c[2])
		else:
			_hidden[c[3].get_instance_id()] = true
