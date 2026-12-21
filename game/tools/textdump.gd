extends SceneTree
## Dumps every visible UI text and tooltip (tabs, stats, welcome, new game, paper, glossary) for a
## fixed game, so a refactor can prove the player sees the same words:
## godot --headless --path game -s res://tools/textdump.gd -- /tmp/a.txt  (run on both versions, then diff)
var out: Array = []
func _walk(n: Node) -> void:
	if n is Label or n is Button or n is RichTextLabel:
		out.append("%s|%s" % [n.text, n.tooltip_text])
	elif n is Control and n.tooltip_text != "":
		out.append("tip|" + n.tooltip_text)
	for c in n.get_children():
		_walk(c)
func _initialize():
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 30: await process_frame
	m._close_modal()
	m.tutorial.idx = -1
	m.sim.newGame(5, 2050, {"role": {"kind": "chief", "stakes": true}})
	for y in 4: m.sim.step()
	m.render()
	for t in m.panes.keys().size():
		m.tabs.current_tab = t
		m.render_pane()
		await process_frame
		_walk(m.panes[m.panes.keys()[t]])
	_walk(m.kpi_box); _walk(m.money_box) if m.money_box else null
	m._welcome(); await process_frame; _walk(m.modal_layer); m._close_modal(); await process_frame
	m._new_game_dialog(); await process_frame; _walk(m.modal_layer); m._close_modal(); await process_frame
	m._paper(); await process_frame; _walk(m.modal_layer); m._close_modal(); await process_frame
	_walk(m.loading) if m.loading else null
	for g in ["Horseshoe Rail", "Horseshoe Transit", "HST", "cordon charge", "levy"]:
		out.append("gloss|" + UI.gloss("the " + g + " thing"))
	var f = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
	quit()
