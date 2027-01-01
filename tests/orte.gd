extends SceneTree
# Jedes Ding im Freien: gibt es einen freien Platz in Reichweite, der nicht eingeschlossen ist?
func _initialize() -> void: l.call_deferred()
func l() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var W = root.get_node("W"); h.auto_qual = false; h.beginne(true); await process_frame; while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h.set_process(false); var n := 0; var bad := []; var mit := 0; var t0 := Time.get_ticks_msec()
	for d in h.fest:
		if d.get("txt", "") == "" or d.art == "tuer": continue
		n += 1; var vor: float = d.get("r", 2.6); var da: bool = d.has("n3"); if not da: h._baue(d)
		if d.has("n3") and d.n3.has_meta("sperrt"): mit += 1
		var r: float = d.get("r", 2.6) - (0.0 if d.art in ["holz", "pflanze", "erz"] else -1.2); var y: float = W.H(d.p.x, d.p.z); var ok := false
		for i in 400:
			var a := i * 2.4; var w := sqrt(i) * r / 20.0; var p := Vector3(d.p.x + cos(a) * w, 0, d.p.z + sin(a) * w); p.y = W.H(p.x, p.z); if Vector2(d.p.x - p.x, d.p.z - p.z).length() > r or W.schieb(p, 0.38).distance_squared_to(p) > 1e-4 or W.gefangen(p): continue
			ok = true; break
		if not ok:
			var f = W.dyn.feld; W.dyn.feld = {}; var ohne: bool = range(400).any(func(i): var a: float = i * 2.4; var w: float = sqrt(i) * r / 20.0; var p := Vector3(d.p.x + cos(a) * w, 0, d.p.z + sin(a) * w); p.y = W.H(p.x, p.z); return W.schieb(p, 0.38).distance_squared_to(p) < 1e-4); W.dyn.feld = f
			bad.append([d.art, d.get("id", ""), vor, d.get("r"), "ohne dyn frei" if ohne else "auch ohne zu", d.p, snappedf(y, 0.1)])
		if not da and d.has("n3"): d.n3.free(); d.erase("n3")
	print(">> Dinge ", n, " mit Hindernis ", mit, " Reste ", W.dyn.alle().size(), " ms ", Time.get_ticks_msec() - t0, " nicht nutzbar ", bad.size(), " ", bad); quit()
