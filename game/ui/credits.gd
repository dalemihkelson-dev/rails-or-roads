extends RefCounted
## OpenStreetMap credit. Wording follows the OpenStreetMap Foundation
## attribution guidelines (osmfoundation.org/wiki/Licence/Attribution_Guidelines):
## attribute OpenStreetMap, and point at openstreetmap.org/copyright so it is
## clear the data is available under the Open Database License.
## "© OpenStreetMap contributors" is the historical form those guidelines accept.
## "Map data from OpenStreetMap" is their example when the map is drawn to our own design.

const SHORT := "Map data © OpenStreetMap contributors"
const LONG := "Map data from OpenStreetMap, © OpenStreetMap contributors."
const ODBL := "The data is available under the Open Database License."
const URL := "https://www.openstreetmap.org/copyright"
const SCOPE := "The Greater Golden Horseshoe roads, rail, water, parks, rivers, buildings and stations are drawn from this data. Kestrel Bay is made up and does not use it."


static func uses_osm() -> bool:
	return Region.uses_osm()


## One line for the startup screen: the credit, and the licence in words.
static func startup_line() -> String:
	return LONG + " " + ODBL


static func corner() -> Control:
	var p := PanelContainer.new()
	p.name = "OsmCredit"
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.focus_mode = Control.FOCUS_NONE
	p.tooltip_text = LONG + "\n" + ODBL + "\n" + URL
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.06, 0.08, 0.88)
	s.set_content_margin_all(6)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.set_corner_radius_all(4)
	p.add_theme_stylebox_override("panel", s)
	p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	p.grow_horizontal = Control.GROW_DIRECTION_END
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.position = Vector2(8, -8)
	var rtl := RichTextLabel.new()
	rtl.name = "Text"
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.selection_enabled = false
	rtl.context_menu_enabled = false
	rtl.shortcut_keys_enabled = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_OFF
	rtl.mouse_filter = Control.MOUSE_FILTER_STOP
	rtl.focus_mode = Control.FOCUS_NONE
	rtl.add_theme_font_size_override("normal_font_size", 14)
	rtl.add_theme_color_override("default_color", Color("#f2f5f7"))
	rtl.custom_minimum_size = Vector2(320, 22)
	rtl.text = "[url=%s][color=#f2f5f7][u]%s[/u][/color][/url]" % [URL, SHORT]
	rtl.meta_clicked.connect(func(meta): OS.shell_open(str(meta)))
	p.add_child(rtl)
	return p


static func show_dialog(app) -> void:
	var v := VBoxContainer.new()
	v.name = "OsmLicenceDialog"
	v.add_theme_constant_override("separation", 10)
	v.add_child(UI.heading("Data licences", 24))
	v.add_child(UI.label(LONG, 16, UI.INK, true))
	v.add_child(UI.label(ODBL, 16, UI.INK, true))
	v.add_child(UI.label(URL, 15, UI.BLUE, true))
	v.add_child(UI.label(SCOPE, 14, UI.INK, true))
	v.add_child(UI.note("Other credits are in the game's licences file (assets/LICENSES.md)."))
	var row := HBoxContainer.new()
	row.add_child(UI.button("Open the copyright page", func(): OS.shell_open(URL)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(UI.button("Done", app._close_modal))
	v.add_child(row)
	app._modal(v, 560)
