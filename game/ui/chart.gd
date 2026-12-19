extends Control
const UI := preload("res://ui/ui.gd")
## A small line chart of one yearly series, with optional comparison runs.

var title = ""
var values: Array = []          # this game
var years: Array = []
var others: Array = []          # [{label, values}]
var fmt: Callable = func(v): return str(snappedf(v, .1))
var font: Font


func _init() -> void:
	custom_minimum_size = Vector2(300, 150)
	font = ThemeDB.fallback_font


func set_data(t: String, ys: Array, vs: Array, f: Callable, cmp: Array = []) -> void:
	title = t
	years = ys
	values = vs
	fmt = f
	others = cmp
	queue_redraw()


func _draw() -> void:
	var r = Rect2(Vector2.ZERO, size)
	draw_rect(r, UI.PANEL)
	draw_rect(r, UI.RULE, false, 1)
	draw_string(font, Vector2(10, 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UI.INK)
	if values.size() < 1:
		return
	var lo = INF
	var hi = -INF
	for v in values:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	for o in others:
		for v in o.values:
			lo = minf(lo, v)
			hi = maxf(hi, v)
	if hi - lo < 1e-9:
		hi = lo + 1
	var pad = (hi - lo) * .08
	lo -= pad
	hi += pad
	var plot = Rect2(44, 30, size.x - 56, size.y - 52)
	var n = maxi(values.size(), 2)
	for o in others:
		n = maxi(n, o.values.size())
	var X = func(i: int) -> float: return plot.position.x + plot.size.x * i / float(maxi(1, n - 1))
	var Y = func(v: float) -> float: return plot.position.y + plot.size.y * (1 - (v - lo) / (hi - lo))
	for k in 3:
		var v = lo + (hi - lo) * k / 2.0
		var y: float = Y.call(v)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), UI.RULE, 1)
		draw_string(font, Vector2(4, y + 4), fmt.call(v), HORIZONTAL_ALIGNMENT_LEFT, 40, 11, UI.MUT)
	if years.size():
		draw_string(font, Vector2(plot.position.x, size.y - 6), str(years[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUT)
		draw_string(font, Vector2(plot.end.x - 30, size.y - 6), str(int(years[0]) + n - 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UI.MUT)
	var palette = [Color("#8f9aa3"), Color("#b58bd6"), Color("#7fb3d5")]
	for oi in others.size():
		var pts = PackedVector2Array()
		var ov: Array = others[oi].values
		for i in ov.size():
			pts.append(Vector2(X.call(i), Y.call(ov[i])))
		if pts.size() > 1:
			draw_polyline(pts, others[oi].get("color", palette[oi % palette.size()]), 1.5, true)
	var pts2 = PackedVector2Array()
	for i in values.size():
		pts2.append(Vector2(X.call(i), Y.call(values[i])))
	if pts2.size() > 1:
		draw_polyline(pts2, UI.RED, 2.2, true)
	draw_circle(pts2[-1], 3.5, UI.RED)
	draw_string(font, Vector2(size.x - 120, 20), fmt.call(values[-1]), HORIZONTAL_ALIGNMENT_RIGHT, 110, 14, UI.INK)
