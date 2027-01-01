extends SceneTree
# durch <dungeon...>: Anteil des sichtbaren Umrisses ohne Hindernis, Erreichbarkeit aller Ziele; durch innen <i> <n>
func _initialize() -> void: lauf.call_deferred()
func lauf() -> void:
	RenderingServer.render_loop_enabled = false; var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	var G = root.get_node("S"); var W = root.get_node("W"); var A := OS.get_cmdline_user_args(); h.auto_qual = false; h.beginne(true); await process_frame; while h.zustand == "rede": h.ui.waehle(0); await process_frame
	G.d.hp = 9999; var In = load("res://skripte/innen.gd"); var Sp = load("res://skripte/sperre.gd")
	if A[0] == "burg":
		var bad := 0; var n := 0
		for i in In.alle.size():
			var d: Dictionary = In.alle[i]
			if d.haus != "burg": continue
			n += 1; if n % int(A[2]) != int(A[1]): continue
			h.u.stunde = 11.0; h._rein("", d); await process_frame
			for et in ["-", "burgoben", "burgkeller"]:
				if et != "-": h.kerker.nach(et); for q in 30: await process_frame
				var k = h.kerker; k._genau(); var st: Vector3 = h.held.position; var z := _flut(k, W, st, func(p): return k.genau.schieb(k.schieb(p, 0.27), 0.27).distance_squared_to(p) < 1e-4, 0.3); var alt := _flut(k, W, st, func(p): return k.schieb(p, 0.27).distance_squared_to(p) < 1e-4, 0.3)
				for q in k.rb.dinge:
					var p: Vector3 = k.o + q.p; var r: float = q.get("r", 0.8) + 1.1; if _nah(z, p, 0.3) > r and _nah(alt, p, 0.3) <= r: bad += 1; print(">> zu: ", d.id, " ", k.typ, " ", q.was, " ", q.txt, " ", snappedf(_nah(z, p, 0.3), 0.1))
				print(">> ", d.id, " ", k.typ, " frei ", z.size(), " von ", alt.size(), " Dinge ", k.rb.dinge.size())
			h._raus(); await process_frame
		print(">> fertig, unerreichbar ", bad); quit(); return
	if A[0] == "innen":
		var bad := 0; var n := 0
		for i in range(int(A[1]), In.alle.size(), int(A[2])):
			var d: Dictionary = In.alle[i]; h.u.stunde = 11.0; h._rein("", d); await process_frame; var k = h.kerker; if k == null or not "rb" in k: continue
			n += 1; k._genau(); var z := _flut(k, W, k.start, func(p): return k.genau.schieb(k.schieb(p, 0.27), 0.27).distance_squared_to(p) < 1e-4, 0.15)
			var alt := _flut(k, W, k.start, func(p): return k.schieb(p, 0.27).distance_squared_to(p) < 1e-4, 0.15)
			for q in k.rb.dinge:
				var p: Vector3 = k.o + q.p; var r: float = q.get("r", 0.8) + 1.1; if _nah(z, p, 0.15) > r and _nah(alt, p, 0.15) <= r: bad += 1; print(">> zu: ", d.id, " ", k.typ, " ", q.was, " ", q.txt, " ", snappedf(_nah(z, p, 0.15), 0.1), " vorher ", snappedf(_nah(alt, p, 0.15), 0.1))
			if z.size() < alt.size() * 0.6: print(">> eng: ", d.id, " ", k.typ, " ", z.size(), " von ", alt.size())
			h._raus(); await process_frame
		print(">> innen ", n, " Häuser, unerreichbar ", bad); quit(); return
	for id in A:
		var t0 := Time.get_ticks_msec(); h._rein(id); var t1 := Time.get_ticks_msec(); await process_frame; await process_frame; var k = h.kerker
		for d in h.dinge: if not d.has("n3"): h._baue(d)
		if k.has_meta("rissw"): for q in k.get_meta("rissw"): k.offen[q.y * k.N + q.x] = 1
		for q in k.tor: k.offen[q.y * k.N + q.x] = 1
		var z := _flut(k, W, h.held.position, func(p): return W.schieb(p, 0.38).distance_squared_to(p) < 1e-4, 0.3); var zu := []
		for d in h.dinge: if d.get("txt", "") != "" and _nah(z, d.p, 0.3) > d.get("r", 2.6) + 1.0: zu.append([d.art, d.id if d.has("id") else "", snappedf(_nah(z, d.p, 0.3), 0.1)])
		for w in h.wesen: if _nah(z, w.position, 0.3) > 1.2: zu.append([w.art, snappedf(_nah(z, w.position, 0.3), 0.1)])
		if zu:
			var feld = k.sp.feld; k.sp.feld = {}; var z2 := _flut(k, W, h.held.position, func(p): return W.schieb(p, 0.38).distance_squared_to(p) < 1e-4, 0.3); 
			var zz := []; for d in h.dinge: if d.get("txt", "") != "" and _nah(z2, d.p, 0.3) > d.get("r", 2.6) + 1.0: zz.append(d.get("id", ""))
			print(">>   ohne Kästen frei ", z2.size(), " zu ", zz)
			var z3 := {}; var ge := {}; for q in z2: if not z.has(q) and zz.size() < zu.size(): z3[q] = 1
			k.sp.feld = feld; z3 = _flut(k, W, h.wesen.filter(func(w): return w.art == zu[-1][0])[0].position, func(p): return W.schieb(p, 0.38).distance_squared_to(p) < 1e-4, 0.3)
			# Kästen, die allein den Weg versperren: am Rand beider Mengen
			for b in feld.values(): for e in b: if _nah(z, Vector3(e[0], 0, e[1]), 0.3) < 1.2 + maxf(e[2], e[3]) and _nah(z3, Vector3(e[0], 0, e[1]), 0.3) < 1.2 + maxf(e[2], e[3]) and not ge.has(str(e.slice(0, 4))): ge[str(e.slice(0, 4))] = 1; print(">>   ", e.slice(0, 6).map(func(x): return snappedf(x, 0.01)), " Tor ", k.tor.map(func(q): return k.welt(q.x, q.y)))
			k.sp.feld = feld
		print(">> ", id, " Laden ", t1 - t0, " ms, Kästen ", k.sp.alle().size(), " frei ", z.size(), " zu ", zu); h._raus(); await process_frame
	quit()
func _nah(z: Dictionary, p: Vector3, e: float) -> float:
	var b := 1e9; for q in z: b = minf(b, Vector2(q.x * e - p.x, q.y * e - p.z).length())
	return b
func _flut(_k, _W, s: Vector3, f: Callable, e: float) -> Dictionary:
	var a := Vector2i(roundi(s.x / e), roundi(s.z / e)); var da := {}; var l := []
	for i in range(-5, 6): for j in range(-5, 6): var q := a + Vector2i(i, j); if f.call(Vector3(q.x * e, s.y, q.y * e)) and l.is_empty(): l = [q]; da[q] = 1
	while not l.is_empty():
		var q: Vector2i = l.pop_back(); for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: var n: Vector2i = q + d; if not da.has(n) and f.call(Vector3(n.x * e, s.y, n.y * e)): da[n] = 1; l.append(n)
	return da
