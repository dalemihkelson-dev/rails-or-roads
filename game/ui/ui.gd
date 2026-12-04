class_name UI
## Colours and small builders for the interface (same palette as the browser game:
## cream land, lake blue, TTC red accent, charcoal sign-band header).

const INK := Color("#e8eef3")
const MUT := Color("#93a3b0")
const PANEL := Color(0.098, 0.13, 0.16, 0.96)
const SOFT := Color(0.13, 0.17, 0.21, 1.0)
const RULE := Color(0.22, 0.28, 0.33, 1.0)
const BG := Color("#0b1014")
const HEAD := Color(0.04, 0.06, 0.08, 0.97)
const HEAD_INK := Color("#f2f5f7")
const RED := Color("#da251d")
const GOOD := Color("#2e9e5b")
const WARN := Color("#d9941e")
const BAD := Color("#d63a2a")
const BLUE := Color("#5aa9e6")


static func make_theme() -> Theme:
	var t = Theme.new()
	t.default_font_size = 15
	# Inter (SIL Open Font Licence), fetched by the build; the built-in font otherwise
	if ResourceLoader.exists("res://assets/ext/font/Inter.ttf"):
		var f = load("res://assets/ext/font/Inter.ttf")
		if f is FontFile:
			var fv = FontVariation.new()
			fv.base_font = f
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 460}
			t.default_font = fv
			ThemeDB.fallback_font = fv
	# emoji (Noto Color Emoji, SIL Open Font Licence): browsers and some PCs have none built in
	if ResourceLoader.exists("res://assets/ext/font/NotoColorEmoji.ttf"):
		var em = load("res://assets/ext/font/NotoColorEmoji.ttf")
		if em is FontFile:
			var base = t.default_font if t.default_font else ThemeDB.fallback_font
			if base is FontVariation:
				base.fallbacks = [em]
			elif base is FontFile:
				base.fallbacks = base.fallbacks + [em]
	var panel = StyleBoxFlat.new()
	panel.bg_color = PANEL
	t.set_stylebox("panel", "PanelContainer", panel)
	var btn = _box(SOFT, RULE, 8, 1)
	btn.content_margin_left = 12
	btn.content_margin_right = 12
	btn.content_margin_top = 6
	btn.content_margin_bottom = 6
	var hov = btn.duplicate()
	hov.border_color = BLUE
	hov.bg_color = Color(0.16, 0.21, 0.26)
	var prs = btn.duplicate()
	prs.bg_color = Color(0.12, 0.30, 0.45)
	prs.border_color = BLUE
	var dis = btn.duplicate()
	dis.bg_color = SOFT
	t.set_stylebox("normal", "Button", btn)
	t.set_stylebox("hover", "Button", hov)
	t.set_stylebox("pressed", "Button", prs)
	t.set_stylebox("disabled", "Button", dis)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", MUT)
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("normal", "OptionButton", btn)
	t.set_stylebox("hover", "OptionButton", hov)
	t.set_stylebox("pressed", "OptionButton", prs)
	t.set_color("font_color", "OptionButton", INK)
	var tab_sel = _box(PANEL, RULE, 0, 0)
	tab_sel.border_width_bottom = 3
	tab_sel.border_color = RED
	tab_sel.content_margin_left = 12
	tab_sel.content_margin_right = 12
	tab_sel.content_margin_top = 8
	tab_sel.content_margin_bottom = 8
	var tab_un = tab_sel.duplicate()
	tab_un.border_width_bottom = 0
	tab_un.bg_color = SOFT
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	t.set_stylebox("tab_hovered", "TabContainer", tab_un)
	t.set_stylebox("panel", "TabContainer", _box(PANEL, RULE, 0, 0))
	t.set_color("font_selected_color", "TabContainer", INK)
	t.set_color("font_unselected_color", "TabContainer", MUT)
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_stylebox("panel", "PopupPanel", _box(PANEL, RULE, 10, 1))
	t.set_stylebox("panel", "TooltipPanel", _box(SOFT, RULE, 6, 1))
	t.set_color("font_color", "TooltipLabel", INK)
	var sb = StyleBoxFlat.new()
	sb.bg_color = RULE
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.corner_radius_bottom_left = 3
	sb.corner_radius_bottom_right = 3
	t.set_stylebox("slider", "HSlider", sb)
	var fill = sb.duplicate()
	fill.bg_color = RED
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	return t


static func _box(bg: Color, border: Color, radius: int, bw: int) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	return s


static func card_style(bg := PANEL, border := RULE) -> StyleBoxFlat:
	var s = _box(bg, border, 10, 1)
	s.set_content_margin_all(12)
	return s


static func label(text: String, size := 15, color := INK, wrap := false) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 120
	_explain(l, text)
	return l


## Plain-language meanings of the jargon the game uses. Any label or button that
## mentions one gets a tooltip; short ones also get a small ⓘ so people know to hover.
const GLOSSARY := [
	["levy", "levy", "A tax added on top of something, here usually property tax, set aside to pay for transit or roads."],
	["BRT", "BRT", "Bus rapid transit: buses in their own lanes or busway, with stations and few stops, so they run fast like a train but cost much less."],
	["LRT", "LRT", "Light rail transit: modern streetcars on their own tracks, faster than a bus, cheaper than a subway."],
	["modal split", "modal split", "How trips are divided between ways of travelling: car, transit, walking and cycling."],
	["transit share", "transit share", "The share of all trips taken by bus, streetcar or train."],
	["GO", "GO", "GO Transit: the regional trains and buses run by Metrolinx, linking the GTA's cities and towns."],
	["UP Express", "UP Express", "The airport train between Union Station and Pearson Airport."],
	["Metrolinx", "Metrolinx", "The Ontario government agency that plans and runs regional transit, including GO and the new LRT and subway projects."],
	["Queen's Park", "Queen's Park", "Ontario's government (named after the park its legislature sits in)."],
	["rush-hour delay", "rush-hour delay", "How much longer a drive takes at rush hour than on an empty road. +30% means a 30-minute trip takes 39."],
	["opex", "opex", "Operating cost: the yearly bill to run something (drivers, power, repairs), on top of the cost to build it."],
	["state of good repair", "state of good repair", "Fixing and replacing what already exists (tracks, bridges, buses) so it doesn't fall apart."],
	["upzon", "upzoning", "Allowing taller or denser buildings than the old rules did, usually near stations."],
	["development charge", "development charges", "Fees builders pay the city for each new home or office, to help pay for the roads, pipes and transit it will need."],
	["land value capture", "land value capture", "Taxing some of the jump in land value near a new station to help pay for the line."],
	["congestion charge", "congestion charge", "A daily fee to drive into the busiest part of downtown, like London and Stockholm charge."],
	["cordon", "cordon charge", "A daily fee to drive into the busiest part of downtown."],
	["HST", "HST", "Harmonized sales tax: the 13% sales tax in Ontario."],
	["Greenbelt", "Greenbelt", "Protected farmland, forest and wetland around the GTA where most building is not allowed."],
	["Wheel-Trans", "Wheel-Trans", "Door-to-door transit for people who can't use regular buses and trains."],
	["fare integration", "fare integration", "One fare across the region: no paying twice when you switch from a local bus to GO or the subway."],
	["induced demand", "induced demand", "When you add road space, more people choose to drive, so traffic fills it up again within a few years."],
	["400-series", "400-series highways", "Ontario's big freeways: the 400, 401, 404, 407, 427 and so on."],
	["VKT", "VKT", "Vehicle kilometres travelled: the total distance driven by all vehicles."],
	["TBM", "TBM", "Tunnel boring machine: the giant drill that digs subway tunnels."],
	["NIMBY", "NIMBY", "\"Not in my back yard\": neighbours who oppose new housing or transit near them."],
	["P3", "P3", "Public-private partnership: a company builds and often runs a project, and the government pays it over many years."],
	["elevated metro", "elevated metro", "A subway-style train on a raised track above the street: cheaper than a tunnel, faster than LRT."],
]
static var _gloss_re = []


static func gloss(text: String) -> String:
	if _gloss_re.is_empty():
		for g in GLOSSARY:
			var r = RegEx.new()
			r.compile("(?i)\\b" + String(g[0]).replace("-", "\\-") + ("" if String(g[0]).ends_with("upzon") else "\\b"))
			_gloss_re.append(r)
	var out = []
	for k in GLOSSARY.size():
		if _gloss_re[k].search(text):
			out.append("%s: %s" % [GLOSSARY[k][1], GLOSSARY[k][2]])
	return "\n\n".join(out)


static func _explain(c: Control, text: String) -> void:
	var g = gloss(text)
	if g == "":
		return
	c.tooltip_text = g
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	if c is Label and text.length() <= 48 and not text.contains("ⓘ"):
		c.text = text + " ⓘ"


static func heading(text: String, size := 20) -> Label:
	var l = label(text, size, INK)
	return l


static func note(text: String) -> Label:
	return label(text, 13, MUT, true)


static func button(text: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.pressed.connect(cb)
	var g = gloss(text)
	if g != "":
		b.tooltip_text = g
	return b


static func section(title: String) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	if title != "":
		v.add_child(heading(title, 19))
	return v


static func card(content: Control, bg := PANEL) -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style(bg))
	p.add_child(content)
	return p


static func hsep() -> HSeparator:
	var s = HSeparator.new()
	s.add_theme_constant_override("separation", 10)
	return s


static func swatch(c: Color, size := 12) -> ColorRect:
	var r = ColorRect.new()
	r.color = c
	r.custom_minimum_size = Vector2(size, size)
	return r


static func money(v: float) -> String:
	return ("−" if v < 0 else "") + "$" + JS.fixed_str(absf(v), 1 if absf(v) >= 10 else 2) + "B"


static func thousands(v: float) -> String:
	var n = int(round(absf(v)))
	var s = str(n)
	var out = ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out


static func dollars(v: float) -> String:
	return "$" + thousands(v)


## Green → amber → red for t in 0..1.
static func scale(t: float) -> Color:
	t = clampf(t, 0, 1)
	var a = Color(46 / 255.0, 158 / 255.0, 91 / 255.0)
	var b = Color(217 / 255.0, 148 / 255.0, 30 / 255.0)
	var c = Color(214 / 255.0, 58 / 255.0, 42 / 255.0)
	return a.lerp(b, t * 2) if t < .5 else b.lerp(c, (t - .5) * 2)
