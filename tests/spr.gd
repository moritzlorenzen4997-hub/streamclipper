extends SceneTree
# spr <dir>: Sprungknopf: Bild an der Kante, Fehlsprung, Sprung mit Knopf, ohne Knopf
var h
func _initialize() -> void: lauf.call_deferred()
func knips(n: String) -> void:
	RenderingServer.render_loop_enabled = true; for j in 3: await process_frame
	RenderingServer.render_loop_enabled = false; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.9)
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); h.auto_qual = false; h.beginne(true); for i in 40: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	G.d.stufe = 20; G.rechne(); G.d.hp = G.max_hp(); var hd = h.held; load("res://skripte/riesenhoehle.gd").betrete(h, "moosdom"); h.ui.touch = true; await process_frame
	for fall in ["knopf", "ohne", "falsch"]:
		var K = h.kerker; var K0: float = K.saeul[0][2] - 14.0; hd.setz(K.weg_(K0), 0.0); G.d.hp = G.max_hp(); for i in 20: await process_frame
		print(">> ", fall, " Start ", hd.position, " parkour ", K.parkour); var z: String = ""
		for i in 160:
			for w in h.wesen.duplicate(): h.wesen.erase(w); w.free()
			if h.kerker == null or hd.st == "tod": break
			var p: Vector3 = hd.position; var q: Vector3 = K.weg_(p.z + 4.0); hd.kyaw = atan2(q.x - p.x, q.z - p.z) + PI; h.ui.stick = 0; h.ui.stick0 = Vector2(200, 400); h.ui.stickp = Vector2(200, 328)
			if fall == "knopf" and hd.st == "frei" and K.am_rand(p, (q - p).normalized() * Vector3(1, 0, 1), hd.tempo): h.ui.gedrueckt["sprung"] = true
			if fall == "falsch": hd.kyaw += 0.0 if i < 20 else 0.9; if i > 20 and i % 12 == 0: h.ui.gedrueckt["sprung"] = true
			await process_frame
			var y: String = "%s p%s" % [hd.st, K.parkour]; if y != z: z = y; print(">>   ", i, " ", y, " ", hd.position.snapped(Vector3.ONE * 0.1))
			if fall == "knopf" and i in [25, 45, 60, 75]: await knips("spr%d" % i)
		print(">>   Ende ", h.zustand, " ", hd.position); while h.zustand != "spiel": await process_frame
		for i in 30: await process_frame
		if h.kerker == null: load("res://skripte/riesenhoehle.gd").betrete(h, "moosdom")
	quit()
