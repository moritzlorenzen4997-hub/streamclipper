extends SceneTree
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	var G = root.get_node("S"); var h = load("res://haupt.tscn").instantiate(); root.add_child(h); RenderingServer.render_loop_enabled = false; while not h.bereit: await process_frame
	h.beginne(true); for i in 5: await process_frame
	h.ui.zu(); var v := int(G.d.punkte); while int(G.d.stufe) < 17: G.erfahrung(50, true)
	print(">> Stufe 17: Punkte ", int(G.d.punkte) - v); var n := 0; while G.att_plus("kraft"): n += 1
	print(">> Kraft +", n, " -> ", G.d.att.kraft, " Rest ", G.d.punkte)
	RenderingServer.render_loop_enabled = true; h.ui.tasche(); for i in 12: await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9); quit()
