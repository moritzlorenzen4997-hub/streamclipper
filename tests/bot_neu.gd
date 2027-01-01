extends SceneTree
# automatischer Testspieler: steuert über Stick und Knöpfe wie eine Hand am Handy
var h; var G; var W_; var L := []; var tode := 0; var hing := 0
func _initialize() -> void: lauf.call_deferred()
func ruest(st: int) -> void:
	G.d.stufe = st; G.d.att = {"kraft": 3 + int(st * 0.6), "geschick": 3, "zaeh": 3 + int(st * 0.6), "geist": 3, "glueck": 3}; G.d.koennen = {"bolzen": 1, "wucht": mini(5, 1 + st / 6), "feuersturm": mini(5, 1 + st / 8)}
	for a in ["waffe", "brust", "helm", "haende", "stiefel"]: var i := Rpg.neu(a, "schwert" if a == "waffe" else a, st, 1); G.d.inv.append(i); G.d.an[a] = i.u
	G.rechne(); G.d.hp = G.max_hp(); h.held.ruest(); sagt("ausgerüstet für Stufe %d, Schaden %d, Leben %d" % [st, G.schaden(), G.max_hp()])
func sagt(t: String) -> void: print("BOT ", t)
func warte(n := 1) -> void:
	for i in n: await process_frame
func stick(an: bool, zu := Vector3.ZERO) -> void:
	h.ui.stick = 0 if an else -1; h.ui.stick0 = Vector2(100, 100); h.ui.stickp = Vector2(100, 28)
	if an: h.held.kyaw = atan2(zu.x - h.held.position.x, zu.z - h.held.position.z) + PI
	if an and h.kerker and "parkour" in h.kerker and h.held.st == "frei" and h.kerker.am_rand(h.held.position, Vector3(zu.x - h.held.position.x, 0, zu.z - h.held.position.z).normalized(), h.held.tempo): h.ui.gedrueckt["sprung"] = true
func fl(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func rede(wahl := 0) -> void:
	var n := 0
	while h.zustand == "rede" and n < 60: h.ui.waehle(wahl); n += 1; await warte(2)
	if n >= 60: sagt("FEHLER Rede endet nicht")
func tot() -> bool:
	if G.d.hp <= 0 or h.zustand == "tot":
		tode += 1; sagt("gestorben an Stufe %d" % G.d.stufe); stick(false); var n := 0
		while h.zustand == "tot" or G.d.hp <= 0:
			await warte(10); n += 1
			if n == 12 and h.ui.has_method("waehle"): sagt("Zustand nach Tod: " + h.zustand)
			if n > 60: sagt("FEHLER kein Wiederaufstehen"); return true
		return true
	return false
func gegner(r: float):
	var b = null; var bd := r
	for w in h.wesen:
		if w.lebt() and not w.a.has("tier") and (w.st == "jagd" or w.boss()) and fl(w.position, h.held.position) < bd: bd = fl(w.position, h.held.position); b = w
	return b
func kampf(w, zeit := 90.0) -> bool:
	var t := 0.0; var trank := 0
	while is_instance_valid(w) and w.lebt() and t < zeit:
		if w.get("knie"): break
		if h.zustand == "rede": break
		if await tot(): return false
		var d := fl(w.position, h.held.position); if d > 45: stick(false); return false
		if int(t * 30) % 300 == 299: sagt("  dbg held %s wesen %s d %.1f st %s hp %s tor %s kn %s" % [h.held.position, w.position, d, w.st, w.hp, h.kerker.tor if h.kerker else 0, h.kerker._o(int(w.position.x / h.kerker.C), int(w.position.z / h.kerker.C)) if h.kerker else 0])
		if d > 1.9: stick(true, w.position)
		else: stick(false); h.held.kyaw = atan2(w.position.x - h.held.position.x, w.position.z - h.held.position.z) + PI
		if d < 2.6: h.ui.gedrueckt["schlag"] = true
		if w.st in ["ausholen", "hol", "angriff"] and d < 3.0 and randf() < 0.05: h.ui.gedrueckt["rolle"] = true
		if G.d.hp < G.max_hp() * 0.4 and G.hab("trank") > 0: h.ui.gedrueckt["trank"] = true
		if d > 4 and G.d.mp > 30 and randf() < 0.03: h.ui.gedrueckt["magie"] = true
		t += 1 / 30.0; await warte()
	stick(false); await warte(3); return not is_instance_valid(w) or not w.lebt() or w.get("knie")
func raeume(r := 14.0) -> void:
	for i in 12:
		var w = gegner(r); if w == null: return
		await kampf(w, 40.0)
func geh(z: Vector3, r := 1.4, weit := 14.0) -> bool:
	if h.kerker == null and fl(z, h.held.position) > weit + 4.0:
		h.held.setz(h._platz(z + Vector3(sin(randf() * 6), 0, cos(randf() * 6)) * weit)); h.oben = h.held.position; await warte(40)
	var t := 0.0; var alt: Vector3 = h.held.position; var s := 0.0
	while fl(z, h.held.position) > r and t < 40:
		if await tot(): return false
		if h.zustand == "rede": await rede()
		var w = gegner(7.0); if w: await kampf(w, 40)
		stick(true, z); t += 1 / 30.0; s += 1 / 30.0; await warte()
		if s > 2.0:
			if fl(alt, h.held.position) < 0.6: hing += 1; h.held.setz(h._platz(z + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))) ; await warte(5)
			alt = h.held.position; s = 0.0
	stick(false); await warte(4); return fl(z, h.held.position) <= r + 0.5
func nutze(art: String, id := "") -> bool:
	for i in 90:
		if h.aktion and h.aktion.art == art and (id == "" or (h.aktion.b.id if art == "mensch" else h.aktion.get("id", "")) == id): h.ui.gedrueckt["aktion"] = true; await warte(3); return true
		if i % 30 == 29: await raeume()
		await warte()
	sagt("FEHLER Aktion fehlt: %s %s (da: %s, Zustand %s) Abstand %s dinge %s jagd %s" % [art, id, h.aktion.get("txt") if h.aktion else "-", h.zustand, str(h.fest.filter(func(x): return x.get("id") == id).map(func(x): return fl(x.p, h.held.position))), str(h.dinge.filter(func(x): return x.get("id") == id).size()), str(h.wesen.filter(func(w): return w.lebt() and w.st == "jagd").map(func(w): return [w.art, fl(w.position, h.held.position)]))]); return false
func zu_mensch(id: String, wahl := 0) -> bool:
	for v in 10:
		if h.kerker: h._raus(); await warte(30)
		if not h.leute.has(id):
			var z = null; for q in load("res://skripte/leute.gd").L: if q.id == id: z = q
			if z == null: sagt("FEHLER unbekannt " + id); return false
			var dd = h._dorfdaten(z.z); h.held.setz(h._platz(Vector3(dd.v[0], 0, dd.v[1]))); h.oben = h.held.position; await warte(60)
		if not h.leute.has(id): continue
		for i in 40:
			if not h.leute.has(id): break
			if fl(h.leute[id].position, h.held.position) < 1.9: break
			await geh(h.leute[id].position, 1.5)
		if await nutze("mensch", id): await rede(wahl); return true
	return false
func stelle(art: String, id := "") -> Dictionary:
	for d in h.fest: if d.art == art and (id == "" or d.id == id): return d
	return {}
func lauf() -> void:
	seed(5); h = load("res://haupt.tscn").instantiate(); root.add_child(h); G = root.get_node("S"); W_ = root.get_node("W")
	while not h.bereit: await process_frame
	h.auto_qual = false; h.u.setz_qual(0); h.beginne(true); await warte(5); await rede(); h.u.stunde = 10.0
	sagt("Ereignisse %s" % [h.ereig.chronik.map(func(c): return "%s@%d" % [c[1], int(c[0])])])
	for a in OS.get_cmdline_user_args(): var t0 := Time.get_ticks_msec(); await teil(a); sagt("== %s fertig nach %d s, Tode %d, gehangen %d, Stufe %d, Gold %d, HP %d" % [a, (Time.get_ticks_msec() - t0) / 1000, tode, hing, G.d.stufe, G.d.gold, G.d.hp])
	quit()
func boss(z: String) -> void:
	var o = null; for q in W_.info.poi: if q.get("boss", "") == G.g.auftrag[z].boss[0]: o = q
	for v in 6:
		if int(G.d.q[z]) != 2: break
		G.d.stoff.trank = maxi(3, G.hab("trank")); await geh(Vector3(o.x, 0, o.z), 6.0, 22.0); var w = null
		for i in 60:
			for q in h.wesen: if q.art == G.g.auftrag[z].boss[0] and q.lebt(): w = q
			if w: break
			await warte()
		if w == null: await warte(60); await rede(); sagt("Boss %s nicht da, Schritt %d" % [z, G.d.q[z]]); continue
		var t := h.zeit as float; var ok: bool = await kampf(w, 150); sagt("Boss %s: %s nach %.0f s, HP %d, Rest %d/%d" % [z, ok, h.zeit - t, G.d.hp, w.hp if is_instance_valid(w) else 0, w.mhp if is_instance_valid(w) else 0]); await warte(60); await rede()
func teil(a: String) -> void:
	var d = G.d
	match a:
		"E", "B", "D", "S", "F":
			if a == "F": for z in ["E", "B", "D", "S"]: d.q[z] = 4
			if a != "E": ruest({"B": 15, "D": 24, "S": 33, "F": 46}[a])
			var q = G.g.auftrag[a]; await zu_mensch(q.giver); if int(d.q[a]) != 1: sagt("FEHLER %s nicht angenommen" % a); return
			for v in 14:
				if int(d.q[a]) != 1: break
				match a:
					"E": await geh(Vector3(W_.ort("rolf").x, 0, W_.ort("rolf").z), 5.0, 24.0); await warte(60); await raeume(30); h.setze("gauner", h._platz(h.held.position + Vector3(8, 0, 0))).st = "jagd"; await raeume(30)
					_:
						var art: String = {"B": "mond", "D": "laterne", "S": "sturm", "F": "feuer"}[a]; var z := {}
						for x in h.fest: if x.art == art and h._da(x) and not x.id in d.lampen and not x.id in d.steine and not x.id in d.feuer: z = x; break
						if z.is_empty(): sagt("FEHLER keine Stelle mehr"); break
						await geh(z.p, 2.0); await nutze(art, z.id); await warte(10); await raeume(20)
			sagt("%s Zählerstand %d, Schritt %d" % [a, d.n[a], d.q[a]]); await boss(a); if int(d.q[a]) != 3: sagt("FEHLER Boss %s nicht geschafft" % a); return
			await zu_mensch(q.giver); sagt("%s %s" % [a, "OK" if int(d.q[a]) == 4 else "FEHLER Abgabe"])
		"ende1", "ende2":
			for z in ["E", "B", "D", "S", "F"]: d.q[z] = 4
			d.ende = 0; await geh(Vector3.ZERO, 3.0); await nutze("altar"); var n := 0
			while h.zustand == "rede" and int(d.ende) == 0 and n < 20: h.ui.waehle(0 if a == "ende1" else 1); n += 1; await warte(2)
			await warte(120); sagt("%s: ende=%d Zustand %s" % [a, d.ende, h.zustand]); await rede(); await warte(20); sagt("danach " + h.zustand)
		"hoehle", "grab", "krypta", "mine", "keller", "stock", "beinhaus", "schmelze", "wolfsbau", "glashaus", "eisgruft", "thron", "suhle", "baerenhoehle", "pilz", "bad", "bibliothek", "verlies", "kristall", "kathedrale": await dungeon(a)
		"moosdom", "nebelgrund", "himmelsbruch": await riese(a)
		"wE", "wB", "wD", "wS", "wF": await wander(a.right(1))
		"neben": d.tore = ["D", "S", "F"]; await neben()
		"unrecht": await unrecht()
		"handel": await handel()
		"stand":
			d.gold = 777; await geh(Vector3(-300, 0, 300), 2.0); h.sichern(); G.warte(); var p: Vector3 = h.held.position; G.d.gold = 1; G.laden(); h.beginne(false); await warte(10); sagt("Stand: Gold %d, Abstand %.1f, %s" % [G.d.gold, fl(p, h.held.position), "OK" if absi(int(G.d.gold) - 777) < 60 and fl(p, h.held.position) < 6 else "FEHLER"])
		"welt": await wandern()
func weg_k(z: Vector3) -> Array:
	var k = h.kerker; var a := AStarGrid2D.new(); a.region = Rect2i(0, 0, k.N, k.N); a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER; a.update()
	for j in k.N: for i in k.N: if not k._o(i, j): a.set_point_solid(Vector2i(i, j))
	var err := [{}]; var f0 := Vector2i.ZERO; var b0 := 1e9
	for j in k.N: for i in k.N: if k._o(i, j) and fl(k.welt(i, j), h.held.position) < b0: b0 = fl(k.welt(i, j), h.held.position); f0 = Vector2i(i, j)
	var st := [f0]; err[0][f0] = 1
	while st.size():
		var q: Vector2i = st.pop_back()
		for x in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if k._o(q.x + x.x, q.y + x.y) and not err[0].has(q + x): err[0][q + x] = 1; st.append(q + x)
	var f := func(p: Vector3) -> Vector2i:
		var b := Vector2i.ZERO; var bd := 1e9
		for j in k.N: for i in k.N: if k._o(i, j) and err[0].has(Vector2i(i, j)) and fl(k.welt(i, j), p) < bd: bd = fl(k.welt(i, j), p); b = Vector2i(i, j)
		return b
	return Array(a.get_id_path(f.call(h.held.position), f.call(z))).map(func(q): return k.welt(q.x, q.y))
# feiner Weg auf einem 0,3-m-Raster um die Einrichtung herum, wie ein Mensch ihn sieht
func fein_k(z: Vector3) -> Array:
	var e := 0.3; var a := Vector2i(roundi(h.held.position.x / e), roundi(h.held.position.z / e)); var da := {a: a}; var l := [a]; var i := 0; var y: float = h.held.position.y; var best := a; var bd := 1e9
	while i < l.size():
		var q: Vector2i = l[i]; i += 1; var d := Vector2(q.x * e - z.x, q.y * e - z.z).length(); if d < bd: bd = d; best = q
		if d < 0.5: break
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var n: Vector2i = q + v; if da.has(n): continue
			var p := Vector3(n.x * e, y, n.y * e); if q != a and W_.schieb(p, 0.38).distance_squared_to(p) > 1e-4: continue
			da[n] = q; l.append(n)
	if bd > 3.0: return []
	var w := []; while best != a: w.push_front(Vector3(best.x * e, y, best.y * e)); best = da[best]
	return w
func lauf_k(z: Vector3, r := 1.6) -> bool:
	for v in 10:
		var wg: Array = weg_k(z); if wg.is_empty(): return false
		if not "parkour" in h.kerker: var fein: Array = fein_k(z); if not fein.is_empty(): wg = fein
		var gut := true
		for p in wg:
			var t := 0
			while fl(p, h.held.position) > 0.8 and t < 150:
				if await tot(): return false
				var w = gegner(6.0); if w: await kampf(w, 60); gut = false; break
				stick(true, p); t += 1; await warte()
			if not gut: break
		stick(false)
		if gut: return true
	return fl(z, h.held.position) < 3
func dungeon(k: String) -> void:
	ruest(int(load("res://skripte/kerker.gd").get_script_constant_map().THEMA[k].st)); G.d.stoff.trank = 8
	await geh(stelle("eingang", k).p, 3.0); if not await nutze("eingang", k): return
	await warte(10)
	for d in h.dinge.filter(func(x): return x.art == "truhe" and not x.has("gross") and x.get("geheim", 0) == 0):
		if h.kerker == null: break
		var ok: bool = await lauf_k(d.p); if ok: await nutze("truhe", d.id)
	if h.kerker == null: sagt("FEHLER %s: vorher gestorben" % k); return
	sagt("%s Schlüssel: %s" % [k, h.kerker.schluessel])
	if h.kerker.riss.x >= 0:
		var q = h.kerker.get_meta("rissw")[0]; await lauf_k(h.kerker.welt(q.x, q.y)); h.held.kyaw = atan2(h.kerker.welt(q.x, q.y).x - h.held.position.x, h.kerker.welt(q.x, q.y).z - h.held.position.z) + PI
		for i in 60: h.ui.gedrueckt["schlag"] = true; await warte()
		sagt("Geheimraum offen: %s" % (h.kerker.riss.x < 0))
	else: sagt("kein Geheimraum")
	if h.kerker.tor.size(): var q = h.kerker.tor[0]; await lauf_k(h.kerker.welt(q.x, q.y)); await warte(10)
	if h.kerker.tor.size(): var q2 = h.kerker.tor[0]; stick(true, h.kerker.welt(q2.x, q2.y)); await warte(20); stick(false)
	sagt("Tor offen: %s" % h.kerker.tor.is_empty()); var b = h.kerker.boss_da; var t := h.zeit as float
	if is_instance_valid(b): await lauf_k(b.position); if is_instance_valid(b) and b.lebt(): await kampf(b, 150)
	if h.kerker == null: sagt("FEHLER %s: am Boss gestorben" % k); return
	sagt("Boss tot: %s nach %.0f s, HP %d" % [k in G.d.kerker, h.zeit - t, G.d.hp]); for x in h.dinge.duplicate(): if x.has("gross"): await lauf_k(x.p); await nutze("truhe", x.id)
	sagt("Waffen: %s" % str(G.d.inv.map(func(i): return "%s q%d st%d" % [i.n, i.q, i.st]))); await lauf_k(h.kerker.start - Vector3(1.6, 0, 0)); await nutze("ausgang"); await warte(5); sagt("%s %s" % [k, "OK" if h.kerker == null and k in G.d.kerker else "FEHLER"])
func neben() -> void:
	var d = G.d
	for k in ["funke", "grau", "strauss", "wache", "blitz"]:
		var q = G.g.neben[k]; await zu_mensch(q.giver, 0); if G.neben(k) != 1: await zu_mensch(q.giver, 1)
		if G.neben(k) != 1: sagt("FEHLER %s nicht angenommen" % k); continue
		match k:
			"funke", "strauss": await geh(stelle(k).p, 2.0); await nutze(k)
			"grau":
				d.stufe = 9; await geh(h.GRAU, 6.0, 22.0)
				await warte(30); for w in h.wesen: if w.art == "graumaul": await kampf(w, 120)
			"wache": for i in 9: if G.neben(k) == 1: var w = h.setze("skelett", h._platz(h.held.position + Vector3(5, 0, 2))); w.st = "jagd"; await kampf(w, 40)
			"blitz":
				h.held.setz(h._platz(Vector3(430, 0, -430))); var n0 := 0
				for i in 9000:
					if G.neben(k) != 1: break
					if h.ringe.size():
						for r in h.ringe: if fl(r.n.position, h.held.position) < 3.6: h.held.kyaw = atan2(h.held.position.x - r.n.position.x, h.held.position.z - r.n.position.z + 0.01) + PI; h.ui.stick = 0; h.ui.stick0 = Vector2(100, 100); h.ui.stickp = Vector2(100, 28)
					else: stick(false)
					if h.zustand != "spiel": await tot(); await rede()
					G.d.hp = G.max_hp(); await warte()
				stick(false)
		if G.neben(k) != 2: sagt("FEHLER %s nicht erfüllt (%s)" % [k, str(d.sn.get(k))]); continue
		await zu_mensch(q.giver); sagt("%s %s" % [k, "OK" if G.neben(k) == 3 else "FEHLER Abgabe"])
	sagt("Hund %s, Talismane %s" % [h.hund != null, str(d.tal)])
func unrecht() -> void:
	var d = G.d; var v = W_.dorf("E").v; h.held.setz(h._platz(Vector3(v[0], 0, v[1] + 6))); await warte(300); var opfer = null
	for b in h.leute.values(): if b.get("lei") == null and not b.wache and b.b.beruf != "kind" and b.id != "alma": opfer = b; break
	sagt("Opfer " + opfer.b.n); var oid = opfer.id
	for i in 400:
		if not is_instance_valid(opfer) or not opfer.lebt(): break
		stick(true, opfer.position); if fl(opfer.position, h.held.position) < 2.2: h.ui.gedrueckt["schlag"] = true
		if h.zustand == "rede": await rede(2)
		await warte()
	stick(false); sagt("tot: %s, Kopfgeld %d, Sterne %d, Ruf %d, getötet %d" % [d.tot.has(oid), d.kopfgeld.E, G.sterne("E"), d.ruf, d.getoetet])
	var fl2 := 0; for b in h.leute.values(): if b.st == "flucht": fl2 += 1
	sagt("Leute auf der Flucht: %d" % fl2); d.gold = 500; var hp: float = d.hp; var gefasst := false
	for i in 2400:
		if h.zustand == "rede": gefasst = true; break
		if await tot(): break
		await warte()
	sagt("Wache spricht an: %s, HP %d -> %d" % [gefasst, hp, d.hp]); if gefasst: h.ui.waehle(0); await warte(3); await rede()
	sagt("nach Zahlung Kopfgeld %d, Gold %d %s" % [d.kopfgeld.E, d.gold, "OK" if int(d.kopfgeld.E) == 0 else "FEHLER"])
	h.held.setz(h._platz(Vector3(300, 0, 300))); await warte(60); h.held.setz(h._platz(Vector3(v[0], 0, v[1] + 6))); await warte(60); sagt("Opfer wieder da: %s" % h.leute.has(oid))
	var ks := []; for b in h.leute.values(): if b.b.beruf == "kind": ks.append(b)
	if ks.size(): var kh: float = ks[0].hp; h.held.setz(ks[0].position + Vector3(1.2, 0, 0)); for i in 40: h.ui.gedrueckt["schlag"] = true; h.held.kyaw = atan2(ks[0].position.x - h.held.position.x, ks[0].position.z - h.held.position.z) + PI; await warte()
	if ks.size(): sagt("Kind unverletzt: %s" % (is_instance_valid(ks[0]) and ks[0].lebt()))
	G.verbrechen("E", 200, "Test"); d.gold = 1000; for q in load("res://skripte/leute.gd").L: if q.has("suehne"): await zu_mensch(q.id, 0)
	sagt("nach Buße Kopfgeld %d" % d.kopfgeld.E)
func alle(n: Node, k: String) -> Array:
	var o := []
	for c in n.get_children():
		if c.is_queued_for_deletion(): continue
		if c is Button and k in c.text and not c.disabled: o.append(c)
		o += alle(c, k)
	return o
func handel() -> void:
	var d = G.d; d.gold = 400; var id := ""; for q in load("res://skripte/leute.gd").L: if q.has("laden") and id == "": id = q.id
	h.ui.laden("Test", id); await warte(3); var kb := alle(h.ui, "Gold"); sagt("Ladenknöpfe %d" % kb.size()); var g0: int = d.gold
	if kb.size(): kb[0].pressed.emit(); await warte(3); sagt("Gold %d -> %d" % [g0, d.gold]); var vk := alle(h.ui, "Gold"); if vk.size(): vk[-1].pressed.emit(); await warte(2); sagt("Verkauf Gold %d" % d.gold)
	h.ui.zu(); for k in ["eisen", "holz", "leder", "kohle", "ranke", "essenz", "glut", "silber"]: d.stoff[k] = 40
	h.ui.schmiede(); await warte(3); var s := alle(h.ui, "Schmieden"); sagt("Schmiedbar %d" % s.size())
	if s.size():
		s[0].pressed.emit(); await warte(5)
		for i in 6: var sl := alle(h.ui, "Hämmern"); if sl.size(): sl[0].button_down.emit(); await warte(25)
		await warte(60); sagt("Inventar %d, letztes %s, Zustand %s" % [d.inv.size(), str(d.inv[-1]), h.zustand])
	h.ui.zu(); await warte(3); h.ui.tasche(); await warte(3); var an := alle(h.ui, "nlegen"); sagt("Anlegen möglich %d" % an.size()); if an.size(): an[0].pressed.emit(); await warte(2)
	sagt("Waffe " + str(G.waffending().n)); h.ui.zu(); h.ui.brett("E"); await warte(3); var br := alle(h.ui, "nnehmen"); sagt("Aushänge %d" % br.size()); if br.size(): br[0].pressed.emit(); await warte(2)
	sagt("angenommen %d" % d.aushang.size()); h.ui.zu(); h.ui.kartenbild(); await warte(3); h.ui.zu(); h.ui.buch(); await warte(2); h.ui.zu(); h.ui.pause(); await warte(2); h.ui.zu(); await warte(3); sagt("Zustand " + h.zustand)
	var t0: float = h.u.stunde; h.u.stunde = 22.0; h._schlafen(); await warte(150); sagt("Schlaf: Stunde %.1f Tag %s" % [h.u.stunde, str(d.tag)])
	for e in h.fest.filter(func(x): return x.art in ["ei", "angel"]): await geh(e.p, 1.6); var kk: int = d.eier.size(); await nutze(e.art, e.id); await warte(20); await rede(); h.ui.zu(); sagt("%s %s: %s" % [e.art, e.id, "neu" if d.eier.size() > kk else "-"])
func wandern() -> void:
	var n := {}; var st := 0; var gz := 0
	for k in [[-300, 300], [300, 300], [-300, -300], [300, -300]]:
		h.held.setz(h._platz(Vector3(k[0], 0, k[1]))); G.d.hp = 9999.0
		for a in 5:
			var ri := randf() * TAU; var al: Vector3 = h.held.position
			for i in 300: stick(true, h.held.position + Vector3(sin(ri), 0, cos(ri)) * 10); await warte(); if h.zustand == "rede": await rede()
			if fl(al, h.held.position) < 15: st += 1
			for w in h.wesen: n[w.art] = n.get(w.art, 0) + 1
		G.d.hp = 9999.0
	stick(false); sagt("begegnet %s, Richtung blockiert %d von 20" % [str(n), st])

func riese(k: String) -> void:
	var R = load("res://skripte/riesenhoehle.gd"); var st := int(R.HOEHLEN[k].st); ruest(st); G.d.stoff.trank = 12; G.d.tore = []
	if h.kerker: h._raus(); await warte(10)
	h.held.setz(R.ort(k)); await warte(10); R.betrete(h, k); await warte(10); var t0: float = h.zeit; var z := 8.0; var fest := 0.0; var alt := 0.0; var tote := 0; var anf := 0; var kid: String = h.kerker.id
	while h.kerker and h.zeit - t0 < 1100:
		if h.zustand == "rede": await rede()
		if h.zustand == "film": await warte(); continue
		if h.kerker.id != kid: sagt("  jetzt in %s z %.0f nach %.0f s" % [h.kerker.id, h.held.position.z, h.zeit - t0]); kid = h.kerker.id; alt = h.held.position.z; fest = 0.0
		if kid == "moosgrund" and h.held.position.z > 290.0:
			var se = h.dinge.filter(func(x): return x.has("seil") and x.seil > 550)
			if se.size(): await geh(se[0].p, 1.5); h.handle(se[0]); await warte(40); continue
		if await tot():
			tote += 1; sagt("  gestorben bei z %.0f" % z); await warte(40); if h.kerker == null: sagt("draußen aufgewacht"); R.betrete(h, k); await warte(10)
			z = h.held.position.z; if tote > 5: sagt("FEHLER zu oft gestorben"); break
			continue
		var p: Vector3 = h.held.position; var w = gegner(9.0); var b = h.kerker.boss_da
		if b and is_instance_valid(b) and b.lebt() and fl(b.position, p) < 26: var tt: float = h.zeit; await kampf(b, 200); sagt("  Boss %s nach %.0f s HP %d" % [not is_instance_valid(b) or not b.lebt(), h.zeit - tt, G.d.hp]); continue
		if w and h.held.st != "sprung" and h.kerker._fz < 0.0: anf += 1; await kampf(w, 30); continue
		if p.z > 640: break
		z = maxf(alt, p.z); stick(true, h.kerker.weg_(p.z + 5.0)); await warte(); fest += 1 / 30.0
		if fest > 4.0:
			if p.z < alt + 1.0: hing += 1; sagt("  hängt bei %s" % p); h.held.setz(h.kerker.schieb(h.kerker.weg_(p.z + 6.0), 0.4)); await warte(5)
			alt = p.z; fest = 0.0
	stick(false); await raeume(20); if h.kerker == null: sagt("FEHLER raus"); return
	sagt("%s: Weg %.0f s, Kämpfe %d, Tode %d, HP %d, Tränke %d, Boss besiegt %s" % [k, h.zeit - t0, anf, tote, G.d.hp, G.hab("trank"), k in G.d.kerker]); for x in h.dinge: if x.art == "ausgang" and int(x.get("ende", 0)) == 1: await geh(x.p, 1.5)
	sagt("  Held %s Dinge %s" % [h.held.position, h.dinge.map(func(x): return [x.art, x.p])])
	await nutze("ausgang"); await warte(20); sagt("%s %s tore %s" % [k, "OK" if h.kerker == null and G.d.tore.size() > 0 else "FEHLER", G.d.tore])

# Straße entlanglaufen, bis fünf Ereignisse geschehen sind; Leben wird aufgefüllt
func wander(g: String) -> void:
	ruest({"E": 8, "B": 14, "D": 24, "S": 32, "F": 42}[g]); var WW = root.get_node("W"); var best = null; var bl := 0
	for w in WW.info.wege:
		var z := 0; for q in w: z += int(WW.ORD[WW.zone(q[0], q[1])] == g)
		if z > bl and z > w.size() * 0.7: bl = z; best = w
	h.held.setz(Vector3(best[0][0], WW.H(best[0][0], best[0][1]), best[0][1])); await warte(30); var i := 1; var r := 1; var t0: float = h.zeit; var steht := 0.0; var log := []; var lid := ""; var e0 := 0; var mind := 1.0
	while h.zeit - t0 < 2400 and h.ereig.chronik.size() < 6:
		if h.zustand == "rede": await rede()
		if h.zustand != "spiel": await warte(); if await tot(): sagt("  gestorben bei %s" % h.ereig.id); await warte(40); h.held.setz(Vector3(best[i][0], 0, best[i][1]))
		if h.ereig.id != lid: log.append("%s %.0f HP %d" % [h.ereig.id if h.ereig.id != "" else "- aus", h.zeit - t0, G.d.hp]); lid = h.ereig.id; if lid != "" and h.ereig.pause > 0: pass
		if h.ereig.id == "": G.d.hp = G.max_hp(); h.ereig.pause = minf(h.ereig.pause, 40.0)
		var w = gegner(11.0); if w and h.held.st == "frei": await kampf(w, 25); continue
		var q := Vector3(best[i][0], 0, best[i][1]); var p: Vector3 = h.held.position; if Vector2(q.x - p.x, q.z - p.z).length() < 4.0:
			i += r; if i < 0 or i >= best.size(): r = -r; i += 2 * r
			steht = 0.0
		stick(true, Vector3(q.x, p.y, q.z)); await warte(); steht += 1 / 30.0
		if steht > 25.0: h.held.setz(Vector3(q.x, WW.H(q.x, q.z), q.z)); steht = 0.0; hing += 1
	stick(false); sagt("wander %s: %s" % [g, log])
