extends SceneTree
# Stimmen: Zuordnung je Figur, Wechsel, Lautstärke, Aus, Geist, Zurufe, Vorspann
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var T = root.get_node("Ton"); h.auto_qual = false; h.beginne(true); for i in 5: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	var L = load("res://skripte/leute.gd"); var Q = JSON.parse_string(FileAccess.get_file_as_string("res://daten/neben2.json")); var g = JSON.parse_string(FileAccess.get_file_as_string("res://daten/geschichte.json")); var I = load("res://skripte/innentexte.gd")
	var n := [0]; var fehlt := []; var falsch := []; var ms := 0
	var pr := func(id: String, t: String) -> void:
		if T._rein(t).length() < 3: return
		var a: Array = T.stimme_fuer(t, {"id": id, "seed": 1, "hoehe": 1.0}); n[0] += 1
		if a.is_empty(): fehlt.append([id, t.left(50)]); return
		if a[0][0] != id: falsch.append([id, a[0][0], t.left(40)])
		var s = T._aufnahme(a[0]); if s == null or s.get_length() < 0.2: falsch.append([id, "leer", t.left(40)])
	for k in Q: for e in ["ask", "wait", "end"]: for z in Q[k][e]: pr.call(Q[k].g, z if z is String else z[0])
	for k in g.rede: for z in g.rede[k]: if z is String: pr.call(k, z)
	for z in g.film: pr.call("erz", z)
	for e in I.GEIST: for z in e[1]: pr.call("geist", z)
	print(">> geprüft ", n[0], " ohne Aufnahme ", fehlt.size(), " falscher Sprecher ", falsch.size()); for x in (fehlt + falsch).slice(0, 12): print(">>   ", x)
	# Dialogwechsel
	var q: Dictionary = Q[Q.keys()[0]]; var zl: Array = Q[Q.keys()[0]].ask; h.ui.rede("Test", zl.duplicate(), Callable(), {"id": q.g, "seed": 1, "hoehe": 1.0}); await process_frame; var s1 = T.mund.stream; var sp1: bool = T.mund.playing; h.ui.weiter(); await process_frame; print(">> Wechsel: erst ", sp1, ", neue Aufnahme ", T.mund.stream != s1, " ", T.mund.playing); while h.zustand == "rede": h.ui.waehle(0); await process_frame
	print(">> nach Schließen still ", not T.mund.playing)
	for v in [1.0, 0.5, 0.0]: G.d.opt.stimml = v; T.sprich(I.GEIST[8][1][0], {"id": "geist"}); print(">> Lautstärke ", v, " -> ", snappedf(T.mund.volume_db, 0.1), " dB")
	G.d.opt.stimml = 1.0; T.still(); G.d.opt.stimme = false; T.sprich(I.GEIST[8][1][0], {"id": "geist"}); print(">> aus: still ", not T.mund.playing); G.d.opt.stimme = true
	for r in [["Mann", 0.85], ["Frau", 1.25], ["Kind", 1.6]]:
		var ar := {}; var tl := []; var sm := func(f: Callable, y) -> void:
			if y is String: tl.append(y)
			elif y is Array: for q_ in y: f.call(f, q_)
			elif y is Dictionary: for q_ in y.values(): f.call(f, q_)
		sm.call(sm, g.rufe)
		for i in 40: for t in tl: var a: Array = T.stimme_fuer(t, {"id": "x", "seed": i * 7, "hoehe": r[1]}); if a.size(): ar[a[0][0]] = ar.get(a[0][0], 0) + 1
		print(">> Zurufe ", r[0], " ", ar)
	quit()
