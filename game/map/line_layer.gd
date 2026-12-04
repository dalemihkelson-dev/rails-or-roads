extends Node2D
## Draws groups of line segments whose width stays the same on screen at any
## zoom (widths are in screen pixels). Redrawn only when the zoom changes.

var groups: Array = []   # [{segs: PackedVector2Array, color: Color, px: float, aa: bool}]
var zoom := 1.0
var fade_from := -99.0   # map zoom level (ZL) where the layer starts to appear
var fade_to := -99.0     # ZL where it is fully visible
var zl := 0.0


## px is a fixed pixel width, or an array of [zoom level, width] stops.
func add_group(segs: PackedVector2Array, color: Color, px, aa := false, extra := 0.0) -> void:
	groups.append({"segs": segs, "color": color, "px": px, "aa": aa, "extra": extra})


static func interp(stops: Array, z: float) -> float:
	if z <= stops[0][0]:
		return stops[0][1]
	for i in range(1, stops.size()):
		if z <= stops[i][0]:
			var a: Array = stops[i - 1]
			var b: Array = stops[i]
			return a[1] + (b[1] - a[1]) * (z - a[0]) / (b[0] - a[0])
	return stops[-1][1]


func set_view(z: float, level: float) -> void:
	zoom = z
	zl = level
	var a := 1.0
	if fade_to > fade_from:
		a = clampf((level - fade_from) / (fade_to - fade_from), 0, 1)
	modulate.a = a
	visible = a > .01
	if visible:
		queue_redraw()


func _draw() -> void:
	for g in groups:
		if g.segs.size() < 2:
			continue
		var px: float = (interp(g.px, zl) if g.px is Array else float(g.px)) + g.extra
		draw_multiline(g.segs, g.color, maxf(.05, px / zoom), g.aa)


## Turn a polyline into pairs of points for draw_multiline.
static func to_segs(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(1, pts.size()):
		out.append(pts[i - 1])
		out.append(pts[i])
	return out
