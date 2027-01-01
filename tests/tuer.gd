extends SceneTree
var h; var S_; var W_
func _initialize() -> void: lauf.call_deferred()
func warte(n: int) -> void: for i in n: await process_frame
func vor(a: bool) -> void: h.ui.stick = 0 if a else -1; h.ui.stick0 = Vector2(100, 300); h.ui.stickp = Vector2(100, 228)
func still() -> void: while h.zustand == "rede": h.ui.waehle(0); await process_frame
func lauf() -> void:
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	W_ = root.get_node("W"); S_ = root.get_node("S"); h.auto_qual = false; h.beginne(true); await warte(3); await still(); h.u.stunde = 11.0
	var alle: Array = load("res://skripte/innen.gd").alle; var gut := 0; var raus := 0; var n := 0; var schl := []; var pend := 0
	for i in range(int(OS.get_cmdline_user_args()[0]), alle.size(), int(OS.get_cmdline_user_args()[1])):
		var d: Dictionary = alle[i]; if OS.get_environment("NUR") != "" and not d.id in OS.get_environment("NUR").split(","): continue
		n += 1; S_.d.hp = 9999; h.u.stunde = 11.0; h.held.setz(W_.befreie(d.vor + Vector3(sin(d.yaw), 0, cos(d.yaw)) * 1.5, 2.0), d.yaw + PI); h.oben = h.held.position; h._leere(); h.held.kyaw = h.held.yaw + PI; h._tuer_sperre = 0.0; await warte(6); await still(); for w in h.wesen: w.queue_free()
		h.wesen.clear(); h._plan.clear(); var z := 0
		while h.kerker == null and z < 90: h.held.kyaw = d.yaw; vor(true); await process_frame; z += 1; if OS.get_environment("NUR") != "" and z % 12 == 1: print(">> ", d.id, " ", h.held.position - d.vor, " st ", h.held.st, " tempo ", h.held.tempo, " ziel ", h.dinge.size(), " sperre ", h._tuer_sperre - h.zeit, " stick ", h.ui.eingabe().lauf)
		vor(false)
		if h.kerker == null: print(">> FEHLT ", d.id, " da_ ", d.has("da_"), " _da ", h._da(d), " n3 ", d.has("n3"), " in fest ", h.fest.any(func(q): return is_same(q, d)), " nr ", d.nr, " evort ", h._evort.distance_to(h.held.position), " dist ", d.p.distance_to(h.held.position), " weg ", h.u.weg.has(int(d.nr))); schl.append([d.id, (h.held.position - Vector3(d.t.x, 0, d.t.y)), d.yaw, d.vor, h.ruhig, h.zustand, h.dinge.filter(func(q): return q.art == "tuer").map(func(q): return [q.id, snappedf(q.p.distance_to(h.held.position), 0.1)]).slice(0,3), h._tuer_sperre]); continue
		gut += 1
		# weiter geradeaus drücken: darf nicht gleich wieder hinaus
		vor(true); await warte(100); vor(false); if h.kerker == null: pend += 1; continue
		h.held.setz(h.kerker.start, 0.0); h.held.kyaw = PI; z = 0
		while h.kerker != null and z < 150: vor(true); await process_frame; z += 1; await still()
		vor(false); if h.kerker == null: raus += 1
		else: schl.append(["raus", d.id, h.held.position - h.kerker.start]); h._raus()
	print(">> Türen %d: hinein %d, gleich wieder draußen %d, hinaus %d; Probleme %s" % [n, gut, pend, raus, schl.slice(0, 8)]); quit()
