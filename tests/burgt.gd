extends SceneTree
# begehbar? alles erreichbar? Gegner, Zauber, Geheimwand, Wechsel
func _initialize() -> void: l.call_deferred()
func w(n: int) -> void: for i in n: await process_frame
func flut(k, von: Vector3) -> Dictionary:
	var g := {}; var o: Vector3 = k.o; var st := [Vector2i(roundi((von.x - o.x) / .3), roundi((von.z - o.z) / .3))]; g[st[0]] = 1
	while st.size():
		var c: Vector2i = st.pop_back()
		for d in [Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
			var n: Vector2i = c + d; if g.has(n): continue
			var p := Vector3(o.x + n.x * .3, von.y, o.z + n.y * .3); var q: Vector3 = k.schieb(p, 0.3); if Vector2(p.x - q.x, p.z - q.z).length() > 0.12: continue
			g[n] = 1; st.append(n)
	return g
func nah(g: Dictionary, p: Vector3) -> float:
	var b := 99.0
	for c in g: b = minf(b, Vector2(c.x * .3 - p.x, c.y * .3 - p.z).length())
	return b
func l() -> void:
	var a := OS.get_cmdline_user_args(); var h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	h.auto_qual = false; h.beginne(true); await w(10); while h.zustand == "rede": h.ui.waehle(0); await process_frame
	var S = root.get_node("S"); var I = load("res://skripte/innen.gd"); S.d.stufe = 20; S.d.hp = 9999
	for d in I.alle:
		if d.haus != "burg" or absi(hash(d.id)) % 3 != int(a[0]): continue
		h.u.stunde = 12.0; h._rein("", d); await w(60); print(">> ", d.id, " ", d.get("schild"))
		for typ in ["burg", "burgoben", "burgkeller"]:
			var k = h.kerker; if typ != "burg": k.nach(typ); await w(60); k = h.kerker
			while h.zustand in ["rede", "film"]: h.ui.waehle(0) if h.zustand == "rede" else null; S.d.hp = 9999; await process_frame
			var g := flut(k, k.start); var f := []
			for q in k.rb.dinge: var e := nah(g, q.p); if e > 0.9: f.append([q.was, snappedf(e, .1), q.p])
			for q in k.rb.plaetze: var e := nah(g, q.p); if e > 1.3: f.append(["platz " + q.art, snappedf(e, .1), q.p])
			for b in h.leute.values(): if b.b.innen.has("runde"): for r in b.b.innen.runde: var e := nah(g, r); if e > 0.4: f.append(["runde", snappedf(e, .1), r])
			for q in h.wesen: var e := nah(g, q.position - k.o); if e > 0.6: f.append(["gegner", q.art, snappedf(e, .1)])
			print(">> ", typ, " Felder ", g.size(), " Leute ", h.leute.size(), " Gegner ", h.wesen.size(), " unerreichbar ", f)
			var rl = h.leute.values().filter(func(b): return b.b.innen.has("runde")); var ps = rl.map(func(b): return b.position); var weg0 := {}
			var t0 := Time.get_ticks_usec(); var mx := 0.0
			for i in 900: S.d.hp = 9999; await process_frame; for b in rl: if is_instance_valid(b): weg0[b.id] = maxf(weg0.get(b.id, 0.0), b.position.distance_to(ps[rl.find(b)]))
			print(">>   ms/Bild ", snappedf((Time.get_ticks_usec() - t0) / 900000.0, .01), " Runden ", weg0.values().map(func(x): return snappedf(x, .1)))
			if typ == "burgkeller":
				var zn = k.rb.wackel.truhe; print(">>   Schatz vorher ", snappedf(nah(g, zn), .1)); for q in k.rb.dinge: if q.was == "wand": k.leben.nutze(q)
				await w(200); var g2 := flut(k, k.start); print(">>   Schatz nach Wand ", snappedf(nah(g2, zn), .1)); var m = k.leben.meister
				if m: 
					var v: float = m.hp; h.schlag(m, 50, h.held.position, 1.0, true); var v2: float = m.hp; m.treffer(50, h.held.position, true, 1.0); print(">>   Meister ", v, " nach Klinge ", v2, " nach Zauber ", m.hp, " st ", m.stufe)
					h.held.setz(m.position + Vector3(0, 0, 4), PI); for i in 400: S.d.hp = 9999; await process_frame; print(">>   Film/Zustand ", h.zustand, " st ", m.st)
					while h.zustand in ["film", "rede"]: await process_frame
					m.treffer(99999, h.held.position, true, 1.0); await w(200); print(">>   besiegt ", k.gem.get("kmeister"))
			while h.zustand == "rede": h.ui.waehle(0); await process_frame
			if typ != "burg": k.leben.nutze({"was": "hinauf", "p": k.start}) if typ == "burgkeller" else k.nach(""); await w(60); print(">>   zurück in ", h.kerker.typ, " ", h.held.position - h.kerker.o)
		h._raus(); await w(60)
	quit()
