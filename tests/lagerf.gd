extends SceneTree
# lagerf <hoehle>: Feuer entzünden, sterben (Kampf, Sturz), Rand, Kleinbosse, Speichern/Laden
func _initialize() -> void: lauf.call_deferred()
var leer := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "renn": true, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false, "pause": false, "karte": false, "zauber": -1}
func warte(h, n): for i in n: await process_frame
func lauf() -> void:
	var a := OS.get_cmdline_user_args(); RenderingServer.render_loop_enabled = false; Engine.max_fps = 0
	var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); h.auto_qual = false; h.beginne(true); for i in 40: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	G.d.stufe = 45; G.rechne(); G.d.hp = G.max_hp(); G.d.gold = 1000
	var R = load("res://skripte/riesenhoehle.gd"); R.betrete(h, a[0]); var K = h.kerker; var hd = h.held; await warte(h, 10)
	print(">> klein ", h.wesen.filter(func(w): return w.has_meta("hoehlenboss")).map(func(w): return [w.a.n, w.stufe, int(w.mhp), snappedf(w.position.z, 1.0)]), " groß ", int(K.boss_da.mhp))
	for w in h.wesen.duplicate(): if not w.boss(): h.wesen.erase(w); w.free()
	K.trupps.clear()
	# 1) Tod ohne Feuer durch Sturz
	G.d.hp = 0.0; hd.st = "tod"; h.sturz(); await create_timer(3.0, true, false, true).timeout; print(">> Sturz ohne Feuer: z ", snappedf(hd.position.z, 0.1), " hp ", int(G.d.hp), " gold ", G.d.gold, " kerker ", h.kerker != null, " ", hd.st, h.zustand)
	for d in h.dinge.filter(func(x): return x.has("feuer")):
		var p: Vector3 = K.schieb(d.p + Vector3(0, 0, -1.6), 0.4); hd.setz(p, 0.0); await warte(h, 12); h.ruhig = true; print(">> Feuer z ", d.feuer, " Abstand Weg ", snappedf(absf(d.p.x - K.weg_(d.p.z).x), 0.1), " nah ", h.nah.get("id", "-") if h.get("nah") is Dictionary else h.get("nah")); K._entzuende(d); break
	print(">> gespeichert ", G.d.rastfeuer, G.d.rast)
	hd.setz(K.weg_(140.0), 0.0); await warte(h, 5); G.d.hp = 1.0; hd.schutz = 0.0; hd.schaden(9999.0, hd.position + Vector3(0, 0, 3)); print(">> tot? ", hd.st, G.d.hp); await create_timer(6.0, true, false, true).timeout; print(">> Kampftod mit Feuer: z ", snappedf(hd.position.z, 0.1), " hp ", int(G.d.hp), " kerker ", h.kerker != null, " ", hd.st, " ", h.zustand)
	# Kleinboss töten
	for w in h.wesen.duplicate(): if w.has_meta("hoehlenboss"): w.hp = 0.0; w.sterben(true, 0.4) ; break
	await warte(h, 60); print(">> hohl ", G.d.hohl)
	# Rand: 3 s gegen jeden schmalen Rand drücken
	h.set_process(false); var n := 0; var m := 0
	for g in K.plan.grat:
		m += 1; var z: float = (g[0] + g[1]) * 0.5; hd.st = "frei"; h.zustand = "spiel"; G.d.hp = G.max_hp(); K._st = -1.0; hd.setz(K.weg_(z), 0.0); var s := -1.0 if g[3] != "r" else 1.0; var e := leer.duplicate(); hd.kyaw = s * PI * 0.5 + PI; e.lauf = Vector2(0, 1); var y0: float = hd.position.y; var gef := false
		for i in 200: h.zeit += 1.0 / 60; hd.schritt(1.0 / 60, e); K.schritt(1.0 / 60); if hd.position.y < y0 - 5.0 or hd.st == "tod": gef = true; break
		n += int(gef); print(">> Rand ", g, " gefallen ", gef, " x ", snappedf(hd.position.x - K.weg_(z).x, 0.1))
	quit()
