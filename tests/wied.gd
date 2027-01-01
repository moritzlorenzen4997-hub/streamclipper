extends SceneTree
# wied <dir> : Kopfgeld im Kampf, Überfallschaden, Wiederaufbau, Schmiede
var h; var G; var W_; var dir := ""; var kam
func _initialize() -> void: lauf.call_deferred()
func w(n: int) -> void: for i in n: await process_frame
func knips(n: String, a: Vector3, b: Vector3) -> void:
	if dir == "": return
	h.ui.visible = false; kam.position = a; kam.look_at(b); kam.make_current(); RenderingServer.render_loop_enabled = true; for i in 5: kam.make_current(); await process_frame
	root.get_texture().get_image().save_jpg(dir + "/" + n + ".jpg", 0.9); RenderingServer.render_loop_enabled = false
func lauf() -> void:
	var ar := OS.get_cmdline_user_args(); var was: String = ar[0]; if ar.size() > 1: dir = ar[1]
	RenderingServer.render_loop_enabled = false
	h = load("res://haupt.tscn").instantiate(); root.add_child(h); while not h.bereit: await process_frame
	G = root.get_node("S"); W_ = root.get_node("W"); h.auto_qual = false; h.beginne(true); await w(20)
	while h.zustand == "rede": h.ui.waehle(0); await process_frame
	kam = Camera3D.new(); kam.fov = 50; h.add_child(kam); G.d.stufe = 20; G.rechne(); G.d.hp = 9e6; h.beg.an = false; h.ereig.an = false; h.u.stunde = 9.0; h.beg.pause = 9999.0
	await call(was); print(">> fertig"); quit()
func hin(x: float, z: float) -> void:
	var p: Vector3 = h._platz(Vector3(x, 0, z)); h.held.setz(p, 0.0); h.oben = p; h.u.sofort(p); h.gebiet = W_.ORD[W_.zone(x, z)]; await w(90)
func haus(nr0 := 0) -> int:
	var c = W_.dorf("E").v; var l := []
	for i in W_.info.obj.size(): var o: Array = W_.info.obj[i]; if "haus_" in o[0]: l.append([Vector2(o[1] - c[0], o[3] - c[1]).length(), i])
	l.sort_custom(func(a, b): return a[0] < b[0]); return l[nr0][1]
func kopf() -> int:
	var k := 0
	for q in G.d.kopfgeld.values(): k += int(q)
	return k
func recht() -> void:
	var nr := haus(); var o: Array = W_.info.obj[nr]; await hin(o[1] + 7, o[3] + 7); var p := Vector3(o[1], o[2] + 1.5, o[3])
	var e = h.setze("gauner", h._platz(h.held.position + Vector3(4, 0, 0))); e.st = "jagd"; e.zorn = 99.0; await w(3)
	h.zerst._haus_treffer(nr, p, 0.5, true); await w(150); print(">> im Kampf: Kopfgeld ", kopf(), " soll 0, Haus beschädigt ", h.zerst.bau.has(nr))
	var b = null; for x in h.leute.values(): if x.lebt() and not x.wache and x.b.get("beruf","") != "kind": b = x; break
	b.position = e.position + Vector3(1, 0, 0); var hp: float = b.hp; b.treffer(20.0, h.held.position, true); print(">> Streifhieb Bürger: ", hp - b.hp, " soll 0, Kopfgeld ", kopf())
	var wa = null; for x in h.leute.values(): if x.lebt() and x.wache: wa = x; break
	wa.position = e.position + Vector3(-1, 0, 0); wa.treffer(20.0, h.held.position, true); print(">> Streifhieb Wache: ", wa.st, " Kopfgeld ", kopf())
	e.treffer(9999.0, h.held.position, true); for x in h.wesen.duplicate(): x.st = "ruhe"; x.position.y = -300
	for i in 1400:
		await process_frame
		for x in h.wesen: x.st = "ruhe"
	print(">> nach 13 s: Notlage ", h.notlage(h.held.position)); h.zerst._anz = 0.0; h.zerst._haus_treffer(nr, p, 0.5, true); await w(60); print(">> mutwillig: Kopfgeld ", kopf(), " soll > 0")
	var k0 := kopf(); b.position = h.held.position + Vector3(1.5, 0, 0); b.st = "frei"; wa.position = b.position + Vector3(4, 0, 0); b.treffer(999.0, h.held.position, true); print(">> Mord: +", kopf() - k0, " soll > 0")
func ritter() -> void:
	# Kiste beim Ritter zerschlagen, während die Skelette noch leben; danach mit altem Kopfgeld danebenstehen
	var nr := haus(2); var o: Array = W_.info.obj[nr]; await hin(o[1] + 9, o[3] + 9); var f = h.beg._start("ritter", h._platz(h.held.position + Vector3(5, 0, 3))); if not f in h.beg.faelle: h.beg.faelle.append(f)
	await w(60); var b = f.b[0]; print(">> Ritter ", b.st, " Skelette ", f.w.size())
	h.zerst._anz = 0.0; h.zerst._haus_treffer(nr, Vector3(o[1], o[2] + 1.5, o[3]), 0.5, true); b.treffer(25.0, h.held.position, true); await w(120); print(">> Schaden im Kampf: Kopfgeld ", kopf(), " Ritter ", b.st, " Ziel Held: ", b.st == "kampf" and b.opfer == null)
	for x in f.w: if is_instance_valid(x): x.treffer(1e9, h.held.position, true)
	G.d.kopfgeld["E"] = 60; for i in 900:
		await process_frame
		for x in h.wesen: if x.lebt(): x.st = "ruhe"
	print(">> danach mit Kopfgeld 60: Ritter ", b.st if is_instance_valid(b) else "fort", " greift Helden an: ", is_instance_valid(b) and b.st == "kampf")
func laden() -> void:
	var nr := haus(); var o: Array = W_.info.obj[nr]; await hin(o[1] + 16, o[3] + 12)
	for i in 3: h.zerst._haus_treffer(nr, Vector3(o[1] + sin(i * 2.0) * 3.0, o[2] + 1.5, o[3] + cos(i * 2.0) * 3.0), 0.8, false); await w(60)
	await w(300); print(">> vorher ", h.zerst.bau[nr].st.size(), " ", G.d.zerst.r); G.d.zerst = JSON.parse_string(JSON.stringify(G.d.zerst)); h.zerst.laden(); await w(400); print(">> geladen ", h.zerst.bau[nr].st.size() if h.zerst.bau.has(nr) else "fehlt", " ", G.d.zerst.r, " Gerüste ", h.zerst.geruest.size())
	await hin(-900, 600); h.vergeht(72.0); h.u.stunde = 10.0; await w(200); print(">> nach 3 Tagen fern: ", G.d.zerst.o, G.d.zerst.r, " Haus da ", not h.u.weg.has(nr))
func raub() -> void:
	await hin(-378, 380); h.ereig.starte("ueberfall"); await w(30); h.ereig.t = 40.0; print(">> Häuser ", h.ereig.x.get("hs")); var hs: Array = h.ereig.x.hs
	for i in 2900:
		await process_frame; for x in h.ereig.w: x.zorn = 60.0; if x.hp < 1000: x.hp = 90000.0
		G.d.hp = 9e6
		if i % 600 == 599: print(">> t ", snappedf(h.ereig.t, 0.1), " ", hs.map(func(n): return [h.zerst.bau[n].st.size(), h.zerst.bau[n].max, h.zerst.bau[n].aus] if h.zerst.bau.has(n) else null), " Kopfgeld ", kopf())
	for x in h.ereig.w.duplicate(): x.treffer(1e9, h.held.position, true)
	await w(240); print(">> Ereignis ", h.ereig.id, " ", h.ereig.s, " r ", G.d.zerst.get("r"), " Kopfgeld ", kopf()); h._alarm = -1.0; h.ereig.leeren()
	await bauen(hs)
func bauen(hs: Array) -> void:
	h.ereig.an = false; h.u.stunde = 7.5
	for s in 7:
		await w(700); var nr: int = hs[0]; var o: Array = W_.info.obj[nr]; var g: Vector3 = h.zerst.maass(nr); var m := Vector3(o[1], o[2], o[3])
		var he := 0; for b in h.leute.values(): if b.st == "frei" and b.zeugn != "" and b.position.distance_to(m) < g.length(): he += 1
		print(">> Tag ", G.d.tag, " ", snappedf(h.u.stunde, 0.1), " ", hs.map(func(n): return [h.zerst.bau[n].st.size(), h.zerst.bau[n].max] if h.zerst.bau.has(n) else "heil"), " r ", G.d.zerst.get("r"), " Gerüste ", h.zerst.geruest.size(), " Helfer ", he)
		var q := (Vector3(h.held.position.x, m.y, h.held.position.z) - m).normalized(); if s in [0, 1, 3, 5, 8]: await knips("bau%d" % s, m + q * (g.length() * 0.9 + 4.0) + Vector3(0, 5.0, 0), m + Vector3(0, 1.8, 0))
		if s == 2: G.speichern(); var c: String = JSON.stringify(G.d.zerst.r); print(">> gesichert ", c.length())
		h.vergeht(6.0 if h.u.stunde < 13.0 else 18.0); if h.u.stunde < 7.0 or h.u.stunde > 17.0: h.u.stunde = 8.0
func schmied() -> void:
	for id in OS.get_cmdline_user_args().slice(2):
		var v = W_.dorf(id).v if id != "H" else [0, 0]; var hs: Array = h._dorfdaten(id).haus; var t = null; for q in hs: if "schmiede" in q.n: t = q
		if t == null: t = hs[0]
		await hin(t.tx + (t.tx - t.x), t.tz + (t.tz - t.z)); await w(400); var n := 0; print(">> Leute ", h.leute.keys())
		for b in h.leute.values():
			if b.b.get("beruf", "") != "schmied": continue
			var a = load("res://skripte/schmiedekunst.gd").orte.get(b.id); print(">> ", id, " ", b.b.n, " clip ", b.clip, " st ", b.st, " Amboss ", a != null, " Abstand ", b.position.distance_to(a[0].position) if a else -1, " Tür ", Vector2(a[0].position.x - t.tx, a[0].position.z - t.tz).length() if a else -1)
			if a == null: continue
			for i in 2:
				h.held.position = b.position + (a[0].position - b.position).normalized() * 5.0 + Vector3(1, 0, 1); for j in 60: await process_frame; if (i == 0) == (a[0]._t > 0.60 and a[0]._t < 0.80) and (i == 0 or a[0]._t > 1.03 and a[0]._t < 1.10): break
				var vo: Vector3 = (a[0].position - b.position); vo.y = 0; vo = vo.normalized(); await knips("sm_%s_%d" % [id, i], a[0].position + vo * 2.0 + vo.cross(Vector3.UP) * (1.3 if i else -1.5) + Vector3(0, 1.6, 0), a[0].position + Vector3(0, 0.95, 0) - vo * 0.3)
			n += 1; if n > 1: break
func ganz() -> void:
	var nr := haus(); var o: Array = W_.info.obj[nr]; await hin(o[1] + 16, o[3] + 12); var hp: Vector3 = h.held.position
	for i in 14: h.zerst._haus_treffer(nr, Vector3(o[1] + sin(i * 1.0) * 3.0, o[2] + 1.0 + i % 3, o[3] + cos(i) * 3.0), 1.0, false); await w(20); if h.zerst.bau.has(nr) and h.zerst.bau[nr].aus: break
	await w(300); print(">> eingestürzt ", h.zerst.bau[nr].aus, " ", h.zerst.bau[nr].st.size(), "/", h.zerst.bau[nr].max, " Kopfgeld ", kopf()); await bauen([nr])
	print(">> Leute ", h.leute.size(), " frei ", h.leute.values().filter(func(b): return b.st == "frei").size())
func innenschmied() -> void:
	var d: Dictionary = load("res://skripte/innen.gd").alle.filter(func(q): return q.haus == "schmiede")[0]; await hin(d.vor.x, d.vor.z); h._rein("", d)
	while h.kerker == null or h.kerker.bau_.size(): await process_frame
	h.zustand = "spiel"; await w(90)
	for b in h.leute.values():
		if b.clip != "schmied": continue
		print(">> ", b.b.n, " Amboss ", b.amboss != null, " ", b.position); var a = b.amboss; if a == null: continue
		for i in 2:
			for j in 60: await process_frame; if (i == 0) == (a._t > 0.60 and a._t < 0.80) and (i == 0 or a._t > 1.03 and a._t < 1.10): break
			var vo: Vector3 = a.global_position - b.position; vo.y = 0; vo = vo.normalized(); var m: Vector3 = b.position + vo * 0.56; await knips("in%d" % i, m + vo * 0.9 + vo.cross(Vector3.UP) * (1.6 if i else -1.6) + Vector3(0, 1.55, 0), m + Vector3(0, 0.95, 0))
