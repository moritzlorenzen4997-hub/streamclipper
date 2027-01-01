extends SceneTree
# Jeden Zaun der Dörfer senkrecht anlaufen, dann Bäche, dann Sprungangriff
func _initialize() -> void: lauf.call_deferred()
var h; var leer := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "renn": true, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false, "pause": false, "karte": false, "zauber": -1}
func lauf() -> void:
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var W_ = root.get_node("W"); h.auto_qual = false; h.beginne(true); for i in 5: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h.set_process(false); var hd = h.held; RenderingServer.render_loop_enabled = false; seed(4)
	var l: Array = W_.info.koll.filter(func(k): return k.size() > 6 and k[3] > 0 and k[5] < 1.6 and ("fence" in W_.info.obj[k[6]][0] or "palisade" in W_.info.obj[k[6]][0] or "bench" in W_.info.obj[k[6]][0])); l.shuffle()
	var sp := 0; var ueber := 0; var fest := 0; var n := 0; var hoch := 0.0
	for k in l.slice(0, 260):
		var c := cos(k[4]); var s := sin(k[4]); var nv := Vector3(s, 0, c); if k[2] < k[3]: nv = Vector3(c, 0, -s)
		var st: Vector3 = Vector3(k[0], 0, k[1]) - nv * 3.2; if not W_.frei(st.x, st.z, 0.45): continue
		n += 1; hd.setz(st, atan2(nv.x, nv.z)); hd.st = "frei"; hd.tempo = 0.0; var ge := false; var e := leer.duplicate(); e.lauf = Vector2(0, 1); hd.kyaw = hd.yaw + PI; e.lauf = Vector2(0, 1)
		for i in 75:
			hd.schritt(1.0 / 30, e); if hd.st == "sprung": ge = true; hoch = maxf(hoch, hd.luft)
		sp += int(ge); var d: float = (hd.position - Vector3(k[0], 0, k[1])).dot(nv); ueber += int(d > 0.3); if not hd.fliegt() and not W_.frei(hd.position.x, hd.position.z, 0.3): fest += 1; print(">> fest ", W_.info.obj[k[6]], " ", hd.position, " ", hd.st)
	print(">> Zäune ", n, " gesprungen ", sp, " drüben ", ueber, " im Hindernis ", fest, " höchster ", snappedf(hoch, 0.01))
	# schräg entlang: nicht springen
	var falsch := 0; n = 0
	for k in l.slice(0, 160):
		if k[2] < 0.8: continue
		var c := cos(k[4]); var s := sin(k[4]); var ne := Vector3(s, 0, c); var ta := Vector3(c, 0, -s); var st: Vector3 = Vector3(k[0], 0, k[1]) - ne * (k[3] + 0.55) - ta * (k[2] + 1.0); if not W_.frei(st.x, st.z, 0.4): continue
		n += 1; hd.setz(st, atan2(ta.x, ta.z)); hd.st = "frei"; hd.tempo = 0.0; hd.kyaw = hd.yaw + PI; var e := leer.duplicate(); e.lauf = Vector2(0, 1); for i in 14: hd.schritt(1.0 / 30, e); if hd.st == "sprung": falsch += int((hd._sp.nach - Vector3(k[0], 0, k[1])).dot(ne) > 0.0); break
	print(">> entlang ", n, " davon gesprungen ", falsch)
	# Sprungangriff
	for d in [3.5, 5.0, 7.0]:
		G.d.stufe = 8; G.rechne(); G.d.hp = G.max_hp(); var o = h._platz(Vector3(-380, 0, 480)); hd.setz(o, 0.0); var w = h.setze("gauner", o + Vector3(0, 0, d)); w.setz_stufe(8); w.tak.aus_cd = 99.0; var hp: float = w.hp; hd.st = "frei"; hd.tempo = 6.8; hd.kyaw = PI; hd.satz_cd = 0.0; hd.sperre = 0.0; var e := leer.duplicate(); e.lauf = Vector2(0, 1); e.schlag = true; hd.schritt(1.0 / 30, e); e.schlag = false; e.lauf = Vector2.ZERO; var art: String = hd.st; var dau := 0
		while hd.st != "frei" and dau < 90: hd.schritt(1.0 / 30, e); dau += 1
		print(">> Satz aus ", d, " m: ", art, " Schaden ", roundi(hp - w.hp), " Hieb ", roundi(G.schaden()), " Dauer ", dau / 30.0, " Abstand ", snappedf(hd.position.distance_to(w.position), 0.1), " Höhe ", hd.fig.position.y); w.queue_free(); h.wesen.erase(w)
	quit()
