class_name Neben
# Weitere Nebenaufträge aus daten/neben2.json. Stand in S.d.n2[id] = {s: Schritt (-1 fertig), n: Anzahl, hat: [], w: Wahl, f: Begleitung läuft}
const St := preload("res://skripte/ui_stil.gd")
const G2 := Color(1.0, 0.82, 0.32)
static var q := {}
static var _ort := {}       # id -> je Schritt {"p": [Punkte], "c": Mitte des Suchkreises, "r": Radius}
static var _da := {}        # id -> gerade aufgebaute Dinge und Figuren des Schritts
static var _nein := {}      # id des Gebers -> Zeit, bis zu der er nicht wieder fragt
static var _ab := []        # verabschiedete Begleiter: [Knoten, Zeit]
static var _t := 0.0

# ── Orte ──
static func bereite(h: Haupt) -> void:
	q = JSON.parse_string(FileAccess.get_file_as_string("res://daten/neben2.json")); _ort.clear(); _jo.clear(); _da.clear(); _ab.clear(); _nein.clear()
	for id in q:
		var l := []; for i in q[id].schritte.size(): l.append(_stelle(h, id, i))
		_ort[id] = l
static func _stelle(h: Haupt, id: String, i: int) -> Dictionary:
	var s: Dictionary = q[id].schritte[i]; if s.a == "person": return {}
	var r := RandomNumberGenerator.new(); r.seed = hash(id) + i * 77
	if s.a == "kerker": var e = W.ort(s.id); var ep := h._platz(Vector3(e.x, 0, e.z + 3)); return {"p": [ep], "c": ep, "r": 8.0}
	var o = W.ort(s.ort); var m := Vector3(o.x + s.d[0], 0, o.z + s.d[1]); var pp := []
	if s.a == "sammel":
		var n := int(s.n); var a0 := r.randf() * TAU
		for k in n:
			var o2 := m
			for v in 12:
				var a := a0 + TAU * (k + r.randf_range(-0.25, 0.25) * (1 + v)) / n; o2 = h._platz(m + Vector3(cos(a), 0, sin(a)) * float(s.weit) * r.randf_range(0.45, 1.0))
				if W.HL(o2.x, o2.z) > 0.8 and W.steil(o2.x, o2.z) > 0.8 and W.frei(o2.x, o2.z, 0.6) and pp.all(func(x): return x.distance_to(o2) > 4.0): break
			pp.append(o2)
	else: pp.append(h._platz(m, 1.0)); m = pp[0]
	# Die Mitte liegt neben der Stelle, aber alle Stellen bleiben sicher im Kreis
	var rad: float = s.r; var weit := 0.0; for p in pp: weit = maxf(weit, Vector2(p.x - m.x, p.z - m.z).length())
	rad = maxf(rad, weit + 6.0); var v := minf(rad - weit - 4.0, rad * 0.62) * r.randf_range(0.55, 1.0); var w := r.randf() * TAU; if s.a in ["welle", "schutz", "dieb", "lauf"]: v = 0.0
	var c := m + Vector3(cos(w), 0, sin(w)) * v; c.y = W.HL(c.x, c.z); return {"p": pp, "c": c, "r": rad}
static func _nach(s: Dictionary) -> Vector3:
	var n: Dictionary = s.nach; var x: float; var z: float
	if n.has("p"): x = n.p[0]; z = n.p[1]
	else: var o = W.ort(n.ort); x = o.x; z = o.z
	return Vector3(x, W.HL(x, z), z)

# ── Stand ──
static func st(id: String) -> Dictionary: return S.d.get_or_add("n2", {}).get(id, {})
static func aktiv(id: String) -> bool: var d := st(id); return not d.is_empty() and int(d.s) >= 0
static func fertig(id: String) -> bool: var d := st(id); return not d.is_empty() and int(d.s) == -1
static func bereit(id: String) -> bool: return aktiv(id) and int(st(id).s) >= q[id].schritte.size()     # alles getan, nur noch zurück zum Geber
static func _sch(id: String) -> Dictionary: return q[id].schritte[int(st(id).s)] if aktiv(id) and not bereit(id) else {}
static func text(id: String) -> String:
	if bereit(id): return q[id].get("r", "Hol dir deinen Lohn ab")
	var s := _sch(id); var d := st(id); if s.is_empty(): return ""
	var t: String = s.t2 if s.has("t2") and int(d.f) == 1 else s.t
	return "%s (%d/%d)" % [t, int(d.n), int(s.n)] if s.a == "sammel" else t
static func _mensch(id: String) -> Dictionary:
	for b in Leute.L: if b.id == id: return b
	return {}
static func gebraucht(id: String) -> bool:
	for k in S.g.neben: if S.g.neben[k].giver == id and S.neben(k) != 3: return true
	for k in q:
		if fertig(k): continue
		if q[k].g == id: return true
		if aktiv(k) and _sch(k).get("id", "") == id: return true
	return false
static func _tot(id: String) -> bool: return int(S.d.tot.get(id, 0)) < 0
static func _bei(h: Haupt, id: String) -> Dictionary:
	if h.kerker == null and h.leute.has(id) and is_instance_valid(h.leute[id]): return {"p": h.leute[id].position, "r": 8.0}
	var b := _mensch(id); var z := h._dorfdaten(b.z); return {"p": Vector3(z.v[0], W.HL(z.v[0], z.v[1]), z.v[1]), "r": 30.0}
static func _brett(h: Haupt, z: String) -> Dictionary:
	for d in h.fest: if d.art == "brett" and d.id == z: return {"p": d.p, "r": 8.0}
	var o := h._dorfdaten(z); return {} if o.is_empty() else {"p": Vector3(o.v[0], W.HL(o.v[0], o.v[1]), o.v[1]), "r": 25.0}
static func _kreis(p: Vector3, r: float, id: String) -> Dictionary:
	var g := RandomNumberGenerator.new(); g.seed = hash(id); var w := g.randf() * TAU; var c := p + Vector3(cos(w), 0, sin(w)) * r * g.randf_range(0.3, 0.6); c.y = W.HL(c.x, c.z); return {"p": c, "r": r}

# Alle laufenden Nebenaufgaben mit Text und Umkreis, für Karte und HUD
static func ziele(h: Haupt) -> Array[Dictionary]:
	var aus: Array[Dictionary] = []
	for k in S.g.neben:
		var s: int = S.neben(k); if not s in [1, 2]: continue
		var e: Dictionary = S.g.neben[k]; var z := {"id": k, "n": e.n, "t": e.r if s == 2 else e.t, "haupt": false}
		if s == 1 and e.has("need"): z.t = "%s (%d/%d)" % [e.t, int(S.d.sn.get(k, 0)), int(e.need)]
		if s == 2: z.merge(_bei(h, e.giver))
		else:
			match k:
				"funke", "strauss": for d in h.fest: if d.art == k: z.merge(_kreis(d.p, 45.0, k))
				"grau": z.merge(_kreis(h.GRAU, 50.0, k))
				"wache": var o = W.ort("gburg"); z.merge(_kreis(Vector3(o.x, 0, o.z), 50.0, k))
				"blitz": var o = W.ort("blitz"); z.merge(_kreis(Vector3(o.x, 0, o.z), 60.0, k))
		aus.append(z)
	for id in q:
		if not aktiv(id): continue
		var z := {"id": id, "n": q[id].n, "t": text(id), "haupt": false}; var s := _sch(id)
		if s.is_empty(): z.merge(_bei(h, q[id].g))
		elif s.a == "person": z.merge(_bei(h, s.id))
		elif s.a == "geleit" and int(st(id).f) == 1: z.merge({"p": _nach(s), "r": float(s.nach.r)})
		elif s.a == "kerker" and h.kerker and h.kerker.id == s.id: z.merge({"p": _kpunkt(h), "r": 12.0})
		else: var o: Dictionary = _ort[id][int(st(id).s)]; z.merge({"p": o.c, "r": o.r})
		aus.append(z)
	for a in S.d.aushang:
		var hat: int = S.hab(a.was) if a.art == "liefer" else int(a.n); var gut: bool = hat >= int(a.need)
		var z := {"id": "a_" + str(a.id), "n": "Aushang", "t": "%s (%d/%d)" % [a.t, hat, int(a.need)], "haupt": false}
		if gut and a.art != "brief": z.merge(_brett(h, a.z)); z.t = "Hol dir am Aushang den Lohn ab"
		elif a.art == "brief": z.merge(_brett(h, a.was if not gut else a.z))
		elif a.art == "jagd":
			z.merge(_kreis(_jagdort(h, a), 50.0, a.id))
		aus.append(z)
	return aus
# Leute in der Nähe, die noch einen neuen Auftrag haben
# Revier zu einem Jagdzettel: ein bekanntes Lager oder eine feste Stelle in der Wildnis vor dem Dorf
static var _jo := {}
static func _jagdort(h: Haupt, a: Dictionary) -> Vector3:
	if _jo.has(a.id): return _jo[a.id]
	var tal := Leute.tal(a.z); if tal == "H": tal = "E"
	var o = W.ort("rolf") if a.was in ["gauner", "brand"] and tal == "E" else null
	if o == null: for x in W.info.poi: if x.get("feind", "") == a.was and W.ORD[W.zone(x.x, x.z)] == tal: o = x; break
	if o != null: _jo[a.id] = Vector3(o.x, W.HL(o.x, o.z), o.z); return _jo[a.id]
	var d := h._dorfdaten(a.z); var c := Vector3(d.v[0], 0, d.v[1]); var r := RandomNumberGenerator.new(); r.seed = hash(str(a.z) + str(a.was)); var orte: Array = W.info.zonen + W.info.weiler + W.info.get("staedte", []); var best := h._platz(c + Vector3(110, 0, 0))
	for i in 80:
		var w := r.randf() * TAU; var q := c + Vector3(cos(w), 0, sin(w)) * r.randf_range(120.0, 230.0); if absf(q.x) > 1400.0 or absf(q.z) > 1400.0 or W.HL(q.x, q.z) < 1.2 or W.steil(q.x, q.z) < 0.85 or not W.frei(q.x, q.z, 2.0) or W.ORD[W.zone(q.x, q.z)] != tal: continue
		if orte.any(func(e): return e.has("v") and Vector2(e.v[0] - q.x, e.v[1] - q.z).length() < float(e.get("r", 40)) + 45.0): continue
		if Navi.weg(c, q).size() == 0: continue
		best = q; break
	best.y = W.HL(best.x, best.z); _jo[a.id] = best; return best
# Im Revier ist immer genug Wild für den Zettel
static func _jagd(h: Haupt) -> void:
	for a in S.d.aushang:
		if a.art != "jagd" or int(a.n) >= int(a.need): continue
		var o := _jagdort(h, a); var d := o.distance_to(h.held.position); if d > 85.0 or d < 24.0: continue
		var da := 0; for w in h.wesen: if w.art == a.was and w.lebt() and w.position.distance_squared_to(o) < 3600.0: da += 1
		for i in mini(int(a.need) - int(a.n) - da, 6): var p := h._platz(o + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (5.0 + i * 2.0)); if p.distance_to(h.held.position) > 18.0: h.setze(a.was, p)
static func offen(h: Haupt) -> Array:
	var aus := []; if h.kerker: return aus
	for b in h.leute.values(): if is_instance_valid(b) and _zeichen(b) == "!": aus.append({"n": b.b.n, "p": b.position})
	return aus
static func _zeichen(b: Buerger) -> String:
	var id := b.id; if not (b.lebt() or b.geist) or b.wache and S.sterne(b.b.z) > 0: return ""
	for z in S.ZID: if S.g.auftrag[z].giver == id: var s := int(S.d.q[z]); return "?" if s == 3 else ""
	for k in S.g.neben: if S.g.neben[k].giver == id and S.neben(k) != 3: return ["!", "", "?"][S.neben(k)]
	for k in q: if aktiv(k): var s := _sch(k); if s.get("a", "") == "person" and s.id == id or bereit(k) and q[k].g == id: return "?"
	for k in q: if q[k].g == id and st(k).is_empty(): return "!"
	return ""

# ── Gespräche ──
static func sprich(h: Haupt, b: Buerger, wer: Dictionary) -> bool:
	var id := b.id; var n: String = b.b.n
	for k in q:
		var s := _sch(k); if s.get("a", "") == "person" and s.id == id: h.ui.rede(n, s.rede.duplicate(true), _antwort.bind(h, k, int(st(k).s)), wer); return true
	for k in q:
		if q[k].g != id or fertig(k): continue
		if bereit(k): h.ui.rede(n, _schluss(k), func(_a): _lohn(h, k), wer); return true
		if float(_nein.get(id, -1.0)) > h.zeit: return false      # nach einem Nein oder einer Erinnerung wieder das übliche Gespräch
		_nein[id] = h.zeit + 25.0
		if aktiv(k): h.ui.rede(n, q[k].wait.duplicate(true), Callable(), wer)
		else: h.ui.rede(n, q[k].ask.duplicate(true), func(a): if a != null and int(a) == 1: _annahme(h, k), wer)
		return true
	return false
static func _schluss(k: String) -> Array:
	var e = q[k].end; return (e if e is Array else e.get(str(int(st(k).get("w", 1))), e.values()[0])).duplicate(true)
static func _annahme(h: Haupt, k: String) -> void:
	S.d.get_or_add("n2", {})[k] = {"s": 0, "n": 0, "hat": [], "w": 1, "f": 0}; S.d["folge"] = k; Ton.spiel("quest"); S.sag(q[k].n, "gross"); S.sag(text(k), "auftrag"); h.sichern()
static func _antwort(a, h: Haupt, k: String, nr: int) -> void:
	if not aktiv(k) or int(st(k).s) != nr: return
	var s := _sch(k)
	if s.has("folgen"):
		if a == null: return
		st(k)["w"] = int(a); var f: Dictionary = s.folgen.get(str(int(a)), {})
		if f.has("ruf"): S.ruf(int(f.ruf))
		if f.has("gold"): S.gold(maxi(int(f.gold), -int(S.d.gold)))
		if f.has("sag"): S.sag(f.sag)
	_weiter(h, k)
static func _weiter(h: Haupt, k: String) -> void:
	var s := _sch(k); var d := st(k); var hier := h.held.position
	for x in s.get("stoff", {}): S.nimm(x, int(s.stoff[x]))
	if s.has("spawn"): _gegner(h, s.spawn, hier, 9.0)
	_raeum(h, k); d.s = int(d.s) + 1; d.n = 0; d.hat = []; d.f = 0; Ton.spiel("quest")
	if bereit(k) and q[k].has("ohne"): h.ui.rede.call_deferred(_mensch(q[k].g).n, _schluss(k), func(_a): _lohn(h, k)); return
	S.sag(text(k), "auftrag"); S.geaendert.emit(); h.sichern_bald()
static func _lohn(h: Haupt, k: String) -> void:
	if fertig(k): return
	var l: Dictionary = q[k].lohn; var d := st(k); var stu := int(S.d.stufe); d.s = -1; d.hat = []; _raeum(h, k); if S.d.get("folge", "") == k: S.d["folge"] = ""
	S.fund(roundi(float(l.gold) * (1.0 + 0.05 * (stu - 1)) * (0.7 + 0.45 * float(d.get("rett", 0.67))))); S.ruf(int(l.get("ruf", 0))); S.erfahrung(45 + 15 * q[k].schritte.size()); Ton.spiel("level")
	for x in l.get("stoff", {}): S.nimm(x, int(l.stoff[x]))
	if l.has("relikt") and l.relikt in S.relikte(): S.nimm("silber", 2)
	elif l.has("relikt"): S.nimm(l.relikt, 1, true); S.sag("Magischer Fund: %s" % S.STOFF[l.relikt][0], "gross")
	if l.has("einzig") and not S.hat_einzig(l.einzig): S.gib_einzig(l.einzig, stu); S.sag("%s erhalten!" % Rpg.EINZIG[l.einzig].n, "gross")
	else: S.sag("%s: erledigt" % q[k].n, "gross")
	h.checkpoint()

# ── Aufbau in der Welt ──
static func _gegner(h: Haupt, liste: Array, p: Vector3, weit: float, marke := "") -> Array:
	var aus := []; var a := randf() * TAU
	for e in liste: for i in int(e[1]):
		a += 2.1; var o := p + Vector3(cos(a), 0, sin(a)) * weit; if h.kerker: o = p + Vector3(cos(a), 0, sin(a)) * 3.0; o = h.kerker.schieb(o, 0.6)
		else: o = h._platz(o)
		var w := h.setze(e[0], o, h.kerker != null); w.position.y = W.H(o.x, o.z); w.st = "jagd"; w.zorn = 40.0; if marke != "": w.set_meta("neben", marke)
		aus.append(w)
	return aus
static func leeren(h: Haupt) -> void:
	for k in _da.keys(): _raeum(h, k)
	for e in _ab: if is_instance_valid(e[0]): e[0].queue_free()
	_ab.clear()
static func _raeum(h: Haupt, k: String) -> void:
	var a: Dictionary = _da.get(k, {}); _da.erase(k)
	for d in a.get("dinge", []): if d.has("n3"): if is_instance_valid(d.n3): d.n3.queue_free()
	for d in a.get("dinge", []): d.erase("n3"); for i in range(h.dinge.size() - 1, -1, -1): if is_same(h.dinge[i], d): h.dinge.remove_at(i)
	if a.has("mit") and is_instance_valid(a.mit): a.mit.queue_free()
static func _knoten(h: Haupt, s: Dictionary, p: Vector3) -> Node3D:
	var n := Node3D.new(); h.add_child(n); n.position = p; n.rotation.y = float(hash(p) % 628) * 0.01; var gr: float = s.get("gr", 1.0)
	if s.has("fig"):
		var f := Figur.neu(s.fig, gr); n.add_child(f); f.spiel("steh"); n.set_meta("fig", f); if s.has("geist"): f.geist()
	else:
		var m := MeshInstance3D.new(); m.mesh = h.u.modell(s.bau); m.visibility_range_end = 95.0; n.add_child(m); var b := m.mesh.get_aabb()
		if s.has("steckt"):     # längste Achse aufrecht, ein Stück im Boden
			if b.size.x > b.size.y and b.size.x >= b.size.z: m.rotation.z = PI / 2
			elif b.size.z > b.size.y: m.rotation.x = PI / 2
			m.scale = Vector3.ONE * gr; b = m.transform * b; m.position.y = -b.position.y - b.size.y * 0.12; m.position.x = -b.get_center().x; m.position.z = -b.get_center().z
		else: m.scale = Vector3.ONE * gr
	var c: Array = s.get("licht", [1.0, 0.85, 0.45]); var l: MeshInstance3D = h.u.leuchtpunkt(Color(c[0], c[1], c[2], 0.75 if s.has("licht") else 0.32), 1.5); l.position.y = 1.5 if s.has("fig") else 0.8; n.add_child(l); return n
static func _kpunkt(h: Haupt) -> Vector3:
	var r: Array = h.kerker.raeume[4]; var p: Vector3 = h.kerker.welt(r[0] + r[2] * 0.5 - 0.5, r[1] + r[3] * 0.5 - 0.5) + Vector3(1.8, 0, 1.8); return h.kerker.schieb(p, 0.7)
static func _ding(h: Haupt, k: String, s: Dictionary, p: Vector3, i: int, mit_knoten := true) -> void:
	var d := {"art": "neben", "id": "%s_%d_%d" % [k, int(st(k).s), i], "k2": k, "i": i, "p": p, "txt": s.txt, "r": 2.8}
	d["n3"] = _knoten(h, s, p) if mit_knoten else _fahne(h, p)
	h.ding(d); _da[k].dinge.append(d); if mit_knoten and not s.has("fig"): h.fest_machen(d)
static func _fahne(h: Haupt, p: Vector3) -> Node3D: return _knoten(h, {"bau": "dinge/sword_rack", "gr": 1.0}, p)
static func _baue(h: Haupt, k: String) -> void:
	var s := _sch(k); var d := st(k); var a := {"dinge": [], "s": int(d.s), "wes": []}; _da[k] = a
	if s.a == "kerker": _ding(h, k, s, _kpunkt(h), 0); return
	var pp: Array = _ort[k][int(d.s)].p
	match s.a:
		"finde", "raetsel": _ding(h, k, s, pp[0], 0)
		"sammel":
			for i in pp.size():
				if not str(i) in d.hat: _ding(h, k, s, pp[i], i)
				elif s.has("bleibt"): a.dinge.append({"n3": _knoten(h, s, pp[i])})
		"geleit":
			if int(d.f) == 0: _ding(h, k, s, pp[0], 0)
			else: _begleiter(h, k, s, h._platz(h.held.position + Vector3(2, 0, 2)))
		"welle": _ding(h, k, s, pp[0], 0, false)
		"schutz":
			a["gut"] = []; var n := int(s.n)
			for i in n: var g := Gut.new(h, s, h._platz(pp[0] + Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)) * float(s.weit))); a.gut.append(g); a.dinge.append({"n3": g})
			if s.has("fig"): var sd: Dictionary = s.duplicate(); sd.erase("fig"); _ding(h, k, sd, pp[0], 0, false)
			else: _ding(h, k, s, pp[0], 0, false)
		"dieb", "lauf": _ding(h, k, s, pp[0], 0)
		"raeumen":
			a["ziel"] = _gegner(h, s.wer_da, pp[0], 7.0, k)
			for w in a.ziel: w.st = "ruhe"; w.zorn = 0.0; w.heim = w.position
			if s.has("bau"): a.dinge.append({"n3": _knoten(h, s, pp[0])})
		"kopf":
			var w: Wesen = h.setze(s.art, pp[0]); w.setz_stufe(clampi(W.stufe(pp[0].x, pp[0].z) + int(s.plus), 2, 60), true); w.a = w.a.duplicate(); w.a.n = s.name; w.name_ = s.name; w.fig.scale = Vector3.ONE * float(s.gr); w.set_meta("neben", k); a["kopf"] = w
			for e in s.helfer: for i in int(e[1]): var o := h._platz(pp[0] + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 5.0); h.setze(e[0], o)
static func _begleiter(h: Haupt, k: String, s: Dictionary, p: Vector3) -> void:
	var n := Node3D.new(); h.add_child(n); n.position = p; var f := Figur.neu(s.fig, s.get("gr", 1.0)); n.add_child(f); n.set_meta("fig", f); n.set_meta("hang", 0.0); _da[k]["mit"] = n
static func da(h: Haupt, d: Dictionary) -> bool:
	var a: Dictionary = _da.get(d.get("k2", ""), {}); if a.is_empty() or a.has("lauf"): return false
	return not _sch(d.k2).has("nacht") or h.u.nacht()

# ── Benutzen ──
static func nutze(h: Haupt, d: Dictionary) -> void:
	var k: String = d.k2; var s := _sch(k); var z := st(k); if s.is_empty(): return
	var wer := {"id": "q_" + k, "seed": absi(hash(k)), "hoehe": 1.0}; var name_: String = s.get("wer", s.get("name", q[k].n))
	match s.a:
		"finde", "kerker": h.ui.rede(name_, s.rede.duplicate(true), _antwort.bind(h, k, int(z.s)), wer)
		"sammel":
			z.hat.append(str(int(d.i))); z.n = int(z.n) + 1; h.fx("heil", d.p + Vector3(0, 0.5, 0)); Ton.spiel("dig", 0.5)
			for i in range(h.dinge.size() - 1, -1, -1): if is_same(h.dinge[i], d): h.dinge.remove_at(i)
			if s.has("bleibt"): var l: Node3D = h.u.leuchtpunkt(Color(1.0, 0.6, 0.25, 1.0), 3.2); l.position.y = 1.3; d.n3.add_child(l)
			else: d.n3.queue_free(); d.erase("n3")
			if int(z.n) >= int(s.n):
				if s.has("rede"): h.ui.rede(q[k].n, s.rede.duplicate(true), _antwort.bind(h, k, int(z.s)), wer)
				else: _weiter(h, k)
			else: S.sag(text(k), "auftrag"); S.geaendert.emit()
		"raetsel":
			h.ui.rede(name_, s.rede.duplicate(true), func(a):
				if a == null: return
				if int(a) == 1: S.sag("Richtig!"); _weiter(h, k)
				else: S.sag(s.falsch, "boese"); _gegner(h, s.strafe, h.held.position, 9.0), wer)
		"geleit":
			h.ui.rede(name_, s.rede.duplicate(true), func(_a):
				if int(z.f) == 1: return
				var p: Vector3 = d.p; z.f = 1; _raeum(h, k); _da[k] = {"dinge": [], "s": int(z.s), "wes": []}; _begleiter(h, k, s, p); S.sag(s.t2, "auftrag"); h.sichern(), wer)
		"dieb", "lauf":
			h.ui.rede(name_, s.rede.duplicate(true), func(_a): if _da.has(k) and not _da[k].has("lauf"): _renn(h, k, s, d), wer)
		"schutz", "welle": _da[k]["lauf"] = 0; _da[k]["pause"] = 1.5; S.sag(s.ansage, "boese"); Ton.spiel("growl", 0.6)
static func tot(h: Haupt, w: Wesen) -> void:
	var k: String = w.get_meta("neben", ""); if k == "" or not aktiv(k): return
	var a: Dictionary = _da.get(k, {})
	if a.has("ziel"):
		if a.ziel.all(func(x): return is_same(x, w) or not is_instance_valid(x) or not x.lebt()): S.sag(_sch(k).get("fertig", "Hier ist jetzt Ruhe"), "gross"); _weiter(h, k)
		return
	if a.has("kopf") and is_same(a.kopf, w): a.erase("kopf"); S.sag("%s ist besiegt" % w.name_, "gross"); _weiter(h, k)

# ── Takt ──
static func takt(h: Haupt, dt: float) -> void:
	for i in range(_ab.size() - 1, -1, -1):
		_ab[i][1] -= dt; var n = _ab[i][0]
		if not is_instance_valid(n): _ab.remove_at(i)
		elif _ab[i][1] <= 0.0: n.queue_free(); _ab.remove_at(i)
		else: n.get_meta("fig").schritt(dt, n.position.distance_to(h.held.position))
	for k in _da.keys():
		var a: Dictionary = _da.get(k, {})
		for d in a.get("dinge", []): if d.has("n3") and d.n3.has_meta("fig"):
			var f: Figur = d.n3.get_meta("fig"); var zu: Vector3 = h.held.position - d.n3.position; d.n3.visible = not _sch(k).has("nacht") or h.u.nacht(); f.schritt(dt, zu.length())
			if zu.length() < 7.0 and zu.length() > 0.5: d.n3.rotation.y = lerp_angle(d.n3.rotation.y, atan2(zu.x, zu.z), minf(1.0, dt * 3.0))
		if a.has("mit"): _geleit(h, k, a, dt)
		elif a.has("weg"): _renne(h, k, a, dt)
		elif a.has("lauf"): _welle(h, k, a, dt)
		if a.has("kopf") and _sch(k).has("duell") and is_instance_valid(a.kopf) and a.kopf.lebt() and a.kopf.hp < a.kopf.mhp * 0.22 and h.zustand == "spiel":
			var w: Wesen = a.kopf; a.erase("kopf"); w.knie = true; w.fig.spiel("bet"); w.set_meta("neben", ""); w.set_meta("fig", w.fig); h.ui.rede(w.name_, _sch(k).duell.duplicate(true), func(_x): _ab.append([w, 6.0]); h.wesen.erase(w); _weiter(h, k), {"id": "q_" + k, "seed": absi(hash(k)), "hoehe": 0.85})
	_t += dt; if _t < 0.4: return
	_t = 0.0; if h.zustand != "spiel": return
	if h.kerker == null: _marken(h); _jagd(h)
	for k in q: if aktiv(k): _pruef(h, k)
static func _marken(h: Haupt) -> void:
	for b in h.leute.values():
		if not is_instance_valid(b): continue
		var z := _zeichen(b) if b.position.distance_squared_to(h.held.position) < 2500.0 and b.visible else ""; var m: Label3D = b.get_node_or_null("Marke")
		if z == "": if m: m.queue_free(); b.remove_child(m)
		if z == "": continue
		if m == null:
			m = Label3D.new(); m.name = "Marke"; m.billboard = BaseMaterial3D.BILLBOARD_ENABLED; m.font = St.schrift("alegreya-700"); m.font_size = 96; m.outline_size = 22; m.pixel_size = 0.0055; m.modulate = G2; m.outline_modulate = Color(0.13, 0.07, 0.03); m.position.y = 2.0 if b.b.get("beruf", "") == "kind" else 2.5; b.add_child(m)
		if m.text != z: m.text = z
static func _pruef(h: Haupt, k: String) -> void:
	var s := _sch(k); var p := h.held.position; var a: Dictionary = _da.get(k, {})
	# Lebt der Mensch nicht mehr, soll niemand feststecken
	var id: String = q[k].g if s.is_empty() else s.get("id", "") if s.a == "person" else ""
	if id != "":
		if _tot(id) and h.kerker == null:
			var o: Vector3 = _bei(h, id).p; if Vector2(o.x - p.x, o.z - p.z).length() < 35.0:
				if s.is_empty(): S.sag("%s ist tot. Der Lohn lag bereit." % _mensch(id).n); _lohn(h, k)
				else: S.sag("%s ist tot. Den Rest findest du allein heraus." % _mensch(id).n); _weiter(h, k)
		elif s.is_empty() and q[k].has("ohne"): h.ui.rede(_mensch(id).n, _schluss(k), func(_a): _lohn(h, k))    # Schlusswort beim letzten Mal unterbrochen
		return
	if s.a == "kerker":
		var drin: bool = h.kerker != null and h.kerker.id == s.id; if drin and a.is_empty(): _baue(h, k)
		return
	if h.kerker: return
	if s.a == "geleit" and int(st(k).f) == 1: if a.is_empty(): _baue(h, k)
	if s.a == "geleit" and int(st(k).f) == 1: return
	var o: Dictionary = _ort[k][int(st(k).s)]; var l := Vector2(o.c.x - p.x, o.c.z - p.z).length()
	if a.is_empty(): if l < o.r + 30.0: _baue(h, k)
	elif l > o.r + 65.0 and not a.has("lauf"):
		if a.has("kopf") and is_instance_valid(a.kopf) and a.kopf.position.distance_to(p) < 60.0: return
		if a.has("kopf") and is_instance_valid(a.kopf): h.wesen.erase(a.kopf); a.kopf.queue_free()
		if a.has("ziel"): for w in a.ziel: if is_instance_valid(w) and w in h.wesen: h.wesen.erase(w); w.queue_free()
		_raeum(h, k); return
	elif a.has("ziel") and a.ziel.all(func(w): return not is_instance_valid(w) or not w in h.wesen and not w.tot): _raeum(h, k)
	elif a.has("kopf") and (not is_instance_valid(a.kopf) or not a.kopf in h.wesen): _raeum(h, k)       # verschwunden, ohne besiegt zu sein: kommt wieder
	if s.has("nacht") and not h.u.nacht() and l < o.r and not a.has("hinweis"): a["hinweis"] = 1; S.sag("Hier regt sich erst nachts etwas.")
static func _geleit(h: Haupt, k: String, a: Dictionary, dt: float) -> void:
	var n: Node3D = a.mit; if not is_instance_valid(n): a.erase("mit"); return
	n.visible = h.kerker == null; if h.kerker: return
	var s := _sch(k); var f: Figur = n.get_meta("fig"); var p := h.held.position; var ziel := _nach(s); var r := p - n.position; r.y = 0.0; var l := r.length(); var v := 0.0
	if l > 38.0: n.position = h._platz(p + Vector3(2, 0, 2)); return
	if l > 2.6:
		v = clampf((l - 1.6) * 1.5, 1.2, 6.8); var alt := n.position; n.position = W.geh(n.position, r / l * v * dt, 0.3); n.rotation.y = lerp_angle(n.rotation.y, atan2(r.x, r.z), minf(1.0, dt * 8.0))
		var hang: float = n.get_meta("hang"); hang = hang + dt if n.position.distance_to(alt) < v * dt * 0.3 else maxf(0.0, hang - dt * 2.0)
		if hang > 2.0: hang = 0.0; n.position = h._platz(n.position + r / l * 3.0)
		n.set_meta("hang", hang)
	var c := "steh" if v < 0.3 else "geh" if v < 2.6 or not f.hat("lauf") else "lauf"; f.spiel(c, 1.0 if v < 0.3 else clampf(v / (1.5 if c == "geh" else 4.6), 0.7, 1.9)); n.position.y = W.H(n.position.x, n.position.z); f.schritt(dt, l)
	if h.zustand != "spiel": return
	var o: Vector3 = _ort[k][int(st(k).s)].p[0]; var weit := Vector2(ziel.x - n.position.x, ziel.z - n.position.z).length()
	if s.has("ueberfall") and int(st(k).n) == 0 and weit < Vector2(ziel.x - o.x, ziel.z - o.z).length() * 0.6 and weit > float(s.nach.r) + 12.0:
		st(k).n = 1; _gegner(h, s.ueberfall, p, 13.0); S.sag("Überfall! Beschütze %s!" % s.name, "boese")
	if weit < float(s.nach.r): a.erase("mit"); f.spiel("steh"); _ab.append([n, 9.0]); S.sag(s.fertig); _weiter(h, k)
static func _welle(h: Haupt, k: String, a: Dictionary, dt: float) -> void:
	if h.zustand != "spiel": return
	var s := _sch(k); var o: Vector3 = _ort[k][int(st(k).s)].p[0]; var p := h.held.position
	if Vector2(o.x - p.x, o.z - p.z).length() > 45.0:
		for w in a.wes: if is_instance_valid(w) and w in h.wesen: h.wesen.erase(w); w.queue_free()
		S.sag("Du hast den Posten verlassen. Fang dort noch einmal an."); _raeum(h, k); return
	if a.has("gut"):
		var heil: Array = a.gut.filter(func(g): return g.lebt())
		if heil.is_empty():
			for w in a.wes: if is_instance_valid(w) and w in h.wesen: h.wesen.erase(w); w.queue_free()
			S.sag(s.verloren, "boese"); _raeum(h, k); return
		a["gz"] = float(a.get("gz", 0.0)) - dt
		if a.gz <= 0.0:
			a.gz = 0.3
			for w in a.wes:
				if not is_instance_valid(w) or not w.lebt(): continue
				# Wer getroffen wird, lässt von der Beute ab und geht auf den Helden los
				if w.hp < float(w.get_meta("hp0", w.hp)): w.opfer = null; w.set_meta("wut", 5.0)
				w.set_meta("hp0", w.hp); w.set_meta("wut", float(w.get_meta("wut", 0.0)) - 0.3); w.zorn = 20.0
				if float(w.get_meta("wut")) <= 0.0 and (w.opfer == null or not is_instance_valid(w.opfer) or not w.opfer.lebt()):
					var b = heil[0]; for g in heil: if g.position.distance_squared_to(w.position) < b.position.distance_squared_to(w.position): b = g
					w.opfer = b; if w.st in ["ruhe", "geh", "heim"]: w.st = "jagd"
	var lebt: Array = a.wes.filter(func(w): return is_instance_valid(w) and w.lebt())
	if lebt.size() > 0:
		a["zeit"] = float(a.get("zeit", 0.0)) + dt
		if a.zeit > 45.0: a.zeit = 20.0; for w in lebt: w.st = "jagd"; w.zorn = 40.0; if w.position.distance_to(p) > 12.0: w.position = h._platz(p + Vector3(6, 0, 4))     # hängt irgendwo fest
		return
	a.pause -= dt; if a.pause > 0.0: return
	if int(a.lauf) >= s.wellen.size(): S.sag("Die Stellung ist gehalten", "gross")
	if int(a.lauf) >= s.wellen.size():
		if a.has("gut"): var g: int = a.gut.filter(func(x): return x.lebt()).size(); S.sag("%d von %d %s gerettet" % [g, a.gut.size(), s.was]); st(k)["rett"] = float(g) / a.gut.size()
		_weiter(h, k); return
	a.wes = _gegner(h, s.wellen[int(a.lauf)], o, 15.0); a.lauf = int(a.lauf) + 1; a.pause = 2.5; a["zeit"] = 0.0; S.sag("Welle %d von %d" % [a.lauf, s.wellen.size()], "boese")

# ── Auftragsbuch ──
static func verfolgen(id: String) -> void: S.d["folge"] = "" if S.d.get("folge", "") == id else id; Ton.spiel("ui"); S.geaendert.emit()

# ── Verfolgung und Wettlauf ──
# Weg aus Teilstücken. Jedes Stück wird so lange gedreht oder gekürzt, bis nichts im Weg steht
static func _strecke(h: Haupt, von: Vector3, s: Dictionary, held: Vector3) -> Array:
	var o := []; var p := von; var v0 := Vector3.ZERO; var hin := held - von; var kehrt := 1.0 if s.a == "lauf" or hin.x * s.weg[0][0] + hin.z * s.weg[0][1] < 0.0 else -1.0   # nie dem Verfolger entgegen
	for x in s.weg:
		var v := (Vector3(x[0], 0, x[1]) - v0) * kehrt; v0 = Vector3(x[0], 0, x[1]); var best := p; var bw := -1.0
		for n in 26:
			var w := (0.16 * ((n % 13 + 1) / 2)) * (1 if n % 2 == 0 else -1); var z := p + v.rotated(Vector3.UP, w) * (1.0 if n < 13 else 0.6); var f := _freibahn(p, z)
			if f > bw + 0.02: bw = f; best = p.lerp(z, f)
			if f >= 1.0: break
		best.y = W.H(best.x, best.z); if best.distance_to(p) > 2.0: o.append(best); p = best
	return o
static func _freibahn(a: Vector3, b: Vector3) -> float:
	var n := maxi(2, int(a.distance_to(b) / 0.6))
	for i in range(1, n + 1):
		var q := a.lerp(b, float(i) / n); if not W.frei(q.x, q.z, 0.4) or W.HL(q.x, q.z) < 0.7 or W.steil(q.x, q.z) < 0.72: return float(maxi(0, i - 3)) / n
	return 1.0
static func _renn(h: Haupt, k: String, s: Dictionary, d: Dictionary) -> void:
	var a: Dictionary = _da[k]; var n: Node3D = d.n3; d.erase("n3"); a["wer"] = n; a["weg"] = _strecke(h, n.position, s, h.held.position); a["lauf"] = 0; a["zeit"] = 0.0; a["start"] = n.position; a["vor"] = 0.9 if s.a == "lauf" else 0.0; S.sag(s.ansage, "boese"); Ton.spiel("quest")
	if s.a == "lauf":
		var l := 0.0; var p: Vector3 = n.position; for q in a.weg: l += p.distance_to(q); p = q
		a["tor"] = h.u.leuchtpunkt(Color(1.0, 0.8, 0.3, 1.0), 4.5); h.add_child(a.tor); a.tor.position = p + Vector3(0, 1.6, 0); a.dinge.append({"n3": a.tor})
	a.dinge.append({"n3": n})
static func _renne(h: Haupt, k: String, a: Dictionary, dt: float) -> void:
	if h.zustand != "spiel" or not is_instance_valid(a.wer): return
	var s := _sch(k); var n: Node3D = a.wer; var p := h.held.position; var f: Figur = n.get_meta("fig"); a.zeit += dt; var ab := Vector2(p.x - n.position.x, p.z - n.position.z).length()
	if a.vor > 0.0: a.vor -= dt; f.schritt(dt, ab); return
	var v := float(s.v)
	# Der Dieb wird müde, der Wettläufer nicht. Beide bleiben fair in Reichweite
	if s.a == "dieb": v = maxf(4.8, v - a.zeit * 0.28) * (1.0 if ab < 10.0 else 0.72)
	var am: bool = int(a.lauf) >= a.weg.size()
	if not am:
		var z: Vector3 = a.weg[int(a.lauf)]; var r := z - n.position; r.y = 0.0; var l := r.length()
		if l < 0.5: a.lauf = int(a.lauf) + 1
		else: n.position += r / l * minf(l, v * dt); n.position.y = W.H(n.position.x, n.position.z); n.rotation.y = lerp_angle(n.rotation.y, atan2(r.x, r.z), minf(1.0, dt * 9.0))
	f.spiel("steh" if am else "lauf" if f.hat("lauf") else "geh", 1.0 if am else clampf(v / 4.6, 0.7, 1.6)); f.schritt(dt, ab)
	if s.a == "dieb":
		if ab < 1.9 and a.zeit > 2.5: a.erase("weg"); f.spiel("steh"); h.ui.rede(s.get("wer", "Dieb"), s.gefasst.duplicate(true), _antwort.bind(h, k, int(st(k).s)), {"id": "q_" + k, "seed": absi(hash(k)), "hoehe": 1.0})
		elif am or ab > 48.0: S.sag(s.weg_, "boese"); _raeum(h, k)
		return
	var zi: Vector3 = a.weg[-1]
	if Vector2(p.x - zi.x, p.z - zi.z).length() < 3.2: S.sag("Erster!" if not am else "", "gross"); _weiter(h, k)
	elif am: S.sag(s.weg_, "boese"); _raeum(h, k)

# Etwas, das beschützt werden will: Garben, Körbe, Vieh. Zählt Treffer statt Lebenspunkte
class Gut extends Node3D:
	var h: Haupt
	var hp := 5
	var fig: Figur = null
	var m: MeshInstance3D = null
	var balken: MeshInstance3D
	func _init(haupt: Haupt, s: Dictionary, p: Vector3) -> void:
		h = haupt; hp = int(s.get("halt", 5)); position = p; h.add_child(self); rotation.y = randf() * TAU
		if s.has("fig"): fig = Figur.neu(s.fig, s.get("gr", 1.0)); add_child(fig); fig.spiel("steh")
		else: m = MeshInstance3D.new(); m.mesh = h.u.modell(s.gut); m.scale = Vector3.ONE * float(s.get("gr", 1.0)); m.visibility_range_end = 110.0; add_child(m); Sperre.an(h.kerker.sp if h.kerker else W.dyn, self, W.H(p.x, p.z))
	func _process(dt: float) -> void: if fig: fig.schritt(dt, position.distance_to(h.held.position))
	func lebt() -> bool: return hp > 0
	func treffer(_n: float, von: Vector3, _vom_held := true, _wucht := 0.0) -> void:
		if hp <= 0: return
		hp -= 1; h.fx("staub", position + Vector3(0, 0.5, 0)); Ton.bei("hit" if fig else "bruch_holz", position, 0.7)
		var t := create_tween()
		if hp > 0: t.tween_property(self, "scale", Vector3(1.08, 0.9, 1.08), 0.06); t.tween_property(self, "scale", Vector3.ONE, 0.12); return
		var kipp := (position - von).normalized(); t.tween_property(self, "rotation:z", 1.45 if kipp.x > 0.0 else -1.45, 0.35).set_ease(Tween.EASE_IN)
		if m: t.parallel().tween_property(self, "scale", Vector3(1.1, 0.35, 1.1), 0.35)
