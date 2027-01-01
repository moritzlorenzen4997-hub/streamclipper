extends SceneTree
# rein <bild> : läuft im Schmugglerstollen aus 8 Richtungen gegen jedes Fassregal/Möbel und misst, ob der Held je in einem Kasten steht
func _initialize() -> void: l.call_deferred()
func l() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var W = root.get_node("W"); var S = root.get_node("S"); h.auto_qual = false; h.beginne(true); await process_frame; while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h._rein("keller"); await process_frame; var k = h.kerker; for w in h.wesen.duplicate(): h.wesen.erase(w); w.queue_free()
	var gross := []; for b in k.sp.alle(): if b[2] * b[3] > 0.25: gross.append(b)
	var innen := 0; var gesamt := 0; var ziel = null
	for b in gross:
		for i in 8:
			var v := Vector3(sin(i * PI / 4), 0, cos(i * PI / 4)); var p: Vector3 = Vector3(b[0], k.Y, b[1]) - v * 2.2; var q: Vector3 = W.schieb(p, 0.38); if q.distance_to(p) > 0.02 or k.wand(p + Vector3(0, 1, 0)) or W.strahl(p + Vector3(0, 1.5, 0), -v, 4.0) < 3.5: continue
			for s in 60: p = W.geh(p, v * 0.1, 0.38)
			gesamt += 1; if ziel == null and b[2] * b[3] > 0.4: ziel = [p, atan2(v.x, v.z)]
			for c in k.sp.in_feld(p.x, p.z): var dx: float = p.x - c[0]; var dz: float = p.z - c[1]; if absf(dx * c[4] - dz * c[5]) < c[2] + 0.2 and absf(dx * c[5] + dz * c[4]) < c[3] + 0.2: innen += 1; break
	print(">> Läufe ", gesamt, " im Hindernis ", innen)
	var a := OS.get_cmdline_user_args(); if a.is_empty() or ziel == null: quit(); return
	h.held.position = ziel[0]; h.held.yaw = ziel[1]; h.held.kyaw = ziel[1] + PI + float(a[1]); for i in 200: await process_frame
	RenderingServer.render_loop_enabled = true; for i in 12: await process_frame
	root.get_texture().get_image().save_jpg(a[0], 0.9); quit()
