extends SceneTree
# reit4: durch Türen reiten, wieder heraus, Rufen drinnen, alter Stand mit erledigtem Blumenmeer
func _initialize() -> void: lauf.call_deferred()
func w(n): for i in n: await process_frame
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var W = root.get_node("W"); var hd = h.held; h.auto_qual = false; h.beginne(true); await w(5); while h.zustand == "rede": h.ui.waehle(0); await w(1)
	G.d.hund = true; h._hund(hd.position); h.u.stunde = 12.0; G.d["pferd"] = {"n": "K", "x": 0.0, "z": 0.0}; G.d["tipp_reit"] = 1; var P = load("res://skripte/pferd.gd"); await w(60); var n := 0; var rein := 0
	for d in h.dinge.filter(func(x): return x.art == "tuer").slice(0, 8):
		if not is_instance_valid(h.pferd): P.neu(h)
		var v := Vector3(sin(d.yaw), 0, cos(d.yaw)); var p: Vector3 = Vector3(d.vor.x, 0, d.vor.z) + v * 4.0; if not W.frei(p.x, p.z, 0.6): continue
		hd.setz(p, d.yaw + PI); h.oben = hd.position; h.pferd.position = hd.position; h.pferd.yaw = hd.yaw; h.pferd.st = "steht"; await w(3); h.pferd.auf(); await w(28); hd.kyaw = hd.yaw + PI; h.ui.stick = 5; h.ui.stick0 = Vector2(200, 400); h.ui.stickp = Vector2(200, 310); n += 1
		for i in 160: await w(1); if h.kerker or h.zustand != "spiel": break
		h.ui.stick = -1; var dr: bool = h.kerker != null; rein += int(dr); await w(20); if h.zustand == "rede": h.ui.waehle(0)
		P.ruf(h); print(">> Tür ", d.get("txt", ""), " drin ", dr, " reitet ", hd.reitet != null, " Pferd sichtbar ", h.pferd.visible, " ", hd.st)
		if h.kerker: h._raus(); await w(20); print(">>   draußen, Pferd ", h.pferd.visible, " ", snappedf(h.pferd.position.distance_to(hd.position), 0.1), " m, Hund ", h.hund.visible)
		elif hd.reitet: h.pferd.ab(0)
	print(">> Türen ", rein, " von ", n)
	# Reise, Speicherplatz neu laden
	h.pferd.position = hd.position; h.pferd.st = "steht"; h.pferd.auf(); await w(30); h.ruhig = true; h.reise({"name": "Test", "x": 300.0, "z": 300.0}); await w(10); print(">> Reise: reitet ", hd.reitet != null, " fig ", hd.fig.position); h.sichern(); h.beginne(false); await w(40); print(">> geladen ", h.pferd != null, " ", G.d.pferd, " ", hd.st)
	quit()
