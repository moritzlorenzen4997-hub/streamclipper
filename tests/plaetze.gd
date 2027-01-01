extends SceneTree
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); h.auto_qual = false; var U = load("res://skripte/ui_neu.gd").new(h.ui)
	print(">> leer: ", G.gibt(), " ", [1, 2, 3, 4].map(func(n): return G.info(n)))
	for n in [1, 3, 4]:
		G.neu(); G.d.figur.n = "Test%d" % n; G.d.stufe = n * 5; G.loesche(n); G.setz_platz(n); h.beginne(true); for i in 5: await process_frame
		while h.zustand == "rede": h.ui.waehle(0); await process_frame
		if true: G.d.figur.n = "Test%d" % n; G.d.stufe = n * 5; h.held.setz(Vector3(392 + n * 5, 0, 392), 0)
		for i in 40: await process_frame
		h.sichern(); G.punkt(); G.warte(); h.hauptmenue(); for i in 5: await process_frame
	print(">> ", [1, 2, 3, 4].map(func(n): var i: Dictionary = G.info(n); return [i.get("name"), i.get("stufe"), i.get("zeit")]), " Platz ", G.platz)
	G.d.opt.musik = 0.11; G.setz_platz(1); G.laden(); h.beginne(false); for i in 20: await process_frame
	print(">> geladen ", G.d.figur.n, " ", G.d.stufe, " ", h.held.position, " Musik ", G.d.opt.musik, " ", h.zustand); G.d.stufe = 6; h.punkt_laden(); for i in 9: await process_frame
	print(">> Checkpoint ", G.d.figur.n, " ", G.d.stufe); h.hauptmenue(); G.loesche(1); print(">> gelöscht ", G.gibt(1), G.gibt(3)); G.zuletzt(); print(">> zuletzt ", G.platz)
	var t = Control.new(); h.ui.add_child(t); for neu in [true, false]: U._plaetze(t, neu); print(">> Zeilen ", t.get_child_count())
	U._titeltasten(t); print(">> Titel ", t.get_children().map(func(c): return c.get("text"))); quit()
