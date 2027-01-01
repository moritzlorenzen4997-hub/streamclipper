extends SceneTree
# riese <name> : Höhle ablaufen (Weg folgen, springen), Stürze zählen; Gegner werden entfernt
func _initialize() -> void: lauf.call_deferred()
var leer := {"lauf": Vector2.ZERO, "blick": Vector2.ZERO, "renn": true, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false, "pause": false, "karte": false, "zauber": -1}
func lauf() -> void:
	var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); h.auto_qual = false; h.beginne(true); for i in 5: await process_frame
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	h.set_process(false); RenderingServer.render_loop_enabled = false; var R = load("res://skripte/riesenhoehle.gd"); G.d.stufe = 45; G.rechne(); G.d.hp = G.max_hp(); G.d.opt.schreck = true
	var k: String = OS.get_cmdline_user_args()[0]; var hd = h.held; var t0 := Time.get_ticks_msec(); R.betrete(h, k); var K = h.kerker; print(">> ", k, " Aufbau ms ", Time.get_ticks_msec() - t0, " Dinge ", h.dinge.size(), " Trupps ", K.trupps.size(), " Boss ", K.boss_da != null)
	var spr := 0; var stuerze := 0; var fiel := false; var z0 := 0.0; var t := 0.0; var steht := 0.0; var best: float = hd.position.z; var ziel = null
	var fl_ := 0.0
	while t < 520.0 and hd.position.z < 646.0:
		if h.zustand == "film": h.film.takt(1.0 / 60); t += 1.0 / 60; fl_ += 1.0 / 60; continue
		if not is_instance_valid(K) or h.kerker != K: K = h.kerker; best = hd.position.z; ziel = null; print(">> jetzt ", K.id, " z ", hd.position.z)
		if K.id == "moosgrund" and hd.position.z > 290.0:
			var se = h.dinge.filter(func(x): return x.has("seil") and x.seil > 550)[0]; print(">> Seil ", hd.position.distance_to(se.p)); h.ruhig = true; h.handle(se); continue
		t += 1.0 / 60; h.zeit += 1.0 / 60; var p: Vector3 = hd.position
		for w in h.wesen.duplicate(): if w != K.boss_da: h.wesen.erase(w); w.free()
		if K.boss_da and p.z > 560: h.wesen.erase(K.boss_da); K.boss_da.free(); K.boss_da = null
		# Ziel: Weg in 5 m Entfernung; über Abgründen die nächste Säule weiter vorn
		if ziel == null or p.z > ziel.z - 0.3 or not hd.fliegt():
			var q: Vector3 = K.weg_(p.z + 4.0); var n = null
			for s in K.saeul: if s[7] < 1.0 and s[2] > p.z + 0.9 and s[2] < p.z + 9.0 and absf(s[0] - p.x) < 9.0 and (K.tief(q.x, q.z) or K.tief(p.x, p.z + 3.0) or K.tief(p.x, p.z)) and s[4] != 2.0: if n == null or s[2] < n.z: n = Vector3(s[0], 0, s[2])
			for s in K.teile: if s[7] < 0.1 and s[2] > p.z + 1.0 and s[2] < p.z + 6.0: n = Vector3(s[0], 0, s[2]); break
			ziel = n if n != null else q
		var v := Vector2(ziel.x - p.x, ziel.z - p.z).normalized(); var e := leer.duplicate(); hd.kyaw = atan2(v.x, v.y) + PI; e.lauf = Vector2(0, 1); e["sprung"] = hd.st == "frei" and K.am_rand(p, Vector3(v.x, 0, v.y), hd.tempo); if e.sprung: spr += 1
		hd.schritt(1.0 / 60, e); K.schritt(1.0 / 60)
		if K._st >= 0.0 and not fiel: stuerze += 1; if stuerze < 9: print(">> Sturz bei ", p.snapped(Vector3.ONE * 0.1), " Ziel ", ziel, " d ", snappedf(K.abst(p.x, p.z), 0.1))
		fiel = K._st >= 0.0
		if hd.position.z > best + 0.5: best = hd.position.z; steht = 0.0
		else: steht += 1.0 / 60
		if steht > 14.0: print(">> HÄNGT bei ", p.snapped(Vector3.ONE * 0.1), " st ", hd.st, " Ziel ", ziel, " abst ", K.abst(p.x, p.z)); var w: Vector3 = K.weg_(best + 12.0); hd.setz(w, 0); best = w.z; steht = 0.0
	print(">> fertig z ", hd.position.z, " Zeit ", int(t), " Sprünge ", spr, " Stürze ", stuerze, " Brücke ", K.teile.map(func(s): return s[7] > 50), " Leben ", G.d.hp)
	K.ausgang({"ende": 1}); print(">> Ausgang ohne Boss: tore ", G.d.tore); G.d.kerker.append(k); K.ausgang({"ende": 1}); print(">> draußen ", hd.position, " ", G.d.tore, " Höhe ", root.get_node("W").HL(hd.position.x, hd.position.z)); quit()
