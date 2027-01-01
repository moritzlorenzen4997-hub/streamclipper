extends SceneTree
var h; var G; var a
func _initialize() -> void: lauf.call_deferred()
func warte(n: int) -> void: for i in n: await process_frame
func foto(n: String) -> void:
	if a.is_empty(): return
	RenderingServer.render_loop_enabled = true; await warte(8); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [a[0], n], 0.88); RenderingServer.render_loop_enabled = false
func knopf(t: String) -> bool:
	for b in h.ui.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == t or b.find_children("*", "Label", true, false).any(func(l): return l.text == t)): b.pressed.emit(); return true
	print(">> KNOPF FEHLT ", t); return false
func lage(t: String) -> void: print(">> ", t, ": ", h.zustand, " Gold ", G.d.gold, " Wesen ", h.wesen.size(), " Leute ", h.leute.size(), " drin ", h.kerker != null, " Hund ", h.hund != null, " Ort ", h.held.position.round())
func lauf() -> void:
	a = OS.get_cmdline_user_args(); G = root.get_node("S"); h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	RenderingServer.render_loop_enabled = false; h.beginne(true); await warte(3); while h.zustand == "rede": h.ui.waehle(0); await process_frame
	G.d.gold = 777; G.d.hund = true; h._hund(h.held.position); h.held.setz(h._platz(h.held.position + Vector3(12, 0, 5))); await warte(120); lage("Spiel")
	h.ui.pause(); await warte(3); await foto("pause"); knopf("Hauptmenü"); await warte(60); lage("Titel"); await foto("titel")
	knopf("Weiterspielen"); await warte(90); lage("weiter")
	h._rein("hoehle"); await warte(60); lage("Höhle"); h.ui.pause(); await warte(2); knopf("Hauptmenü"); await warte(30); lage("Titel aus Höhle"); knopf("Weiterspielen"); await warte(60); lage("weiter")
	h.ui.pause(); await warte(2); knopf("Hauptmenü"); await warte(10); knopf("Neues Spiel"); await warte(3); knopf("Ja, neu beginnen"); await warte(3)
	for i in 3: knopf("Weiter" if i < 2 else "Aufbrechen"); await warte(3)
	await warte(60); lage("neues Spiel"); print(">> fertig"); quit()
