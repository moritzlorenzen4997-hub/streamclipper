class_name Ereignisse extends Node3D
# Große Ereignisse unter freiem Himmel: Steinschlag, Lawine, durchgehende Herde, angesägter Baum, Sternfall, einstürzende Ruine, Geysire,
# Erdfall, Geisterzug, Überfall auf ein Dorf, Blitz in den Baum, Nebelwand mit Wölfen. Immer nur eines, mit Vorwarnung und einem Ausweg.
# z Täler, zeit 1 nur nachts / -1 nur tags, hang braucht einen Hang, regen braucht Regen, st ab Stufe, film kurzer Blick darauf beim ersten Mal
const ART := {
	"steinschlag": {"z": "ESF", "g": 3.0, "hang": 9.0, "st": 3},
	"lawine": {"z": "F", "g": 5.0, "hang": 8.0, "st": 1},
	"herde": {"z": "EBSF", "g": 3.0, "zeit": -1, "st": 2},
	"baum": {"z": "EBD", "g": 2.5, "st": 3},
	"stern": {"z": "EBDSF", "g": 3.5, "zeit": 1, "st": 4},
	"ruine": {"z": "EBDSF", "g": 6.0, "st": 1},
	"geysir": {"z": "S", "g": 3.5, "st": 1},
	"erdfall": {"z": "BDS", "g": 2.5, "st": 8},
	"geisterzug": {"z": "D", "g": 5.0, "zeit": 1, "st": 1},
	"ueberfall": {"z": "EBDSF", "g": 5.0, "st": 4, "dorf": 1},
	"blitzbaum": {"z": "EBDS", "g": 4.0, "regen": 1, "st": 2},
	"nebel": {"z": "EDF", "g": 2.5, "st": 5}}
const HERDE := {"E": ["schaf", "kuh", "schaf", "pferd"], "B": ["kuh", "schaf", "reh", "pferd"], "S": ["eber", "reh"], "F": ["reh", "reh"], "D": ["reh"]}
var h: Haupt
var an := true
var pause := 110.0           # Sekunden in Bewegung bis zum nächsten Ereignis
var id := ""                 # läuft gerade
var p := Vector3.ZERO
var t := 0.0
var s := 0                   # Abschnitt
var x := {}
var n: Array = []            # eigene Knoten
var w: Array = []            # eigene Gegner
var letzte := ""
var chronik := []
var _tk := 0.0
var _v := Vector3.FORWARD    # Laufrichtung des Unheils
var _schnee: Array = []
var _staub: Array = []
var _dampf: Array = []

func _init(haupt: Haupt) -> void: h = haupt; name = "Ereignisse"
# Schon beim Laden bauen, damit später nichts hakt
func vorbereiten() -> void:
	for i in 9: _schnee.append(h.wetter._wolke(20, 2.1, Color(0.93, 0.96, 1.0, 0.62), 5.6, 1.5, 8.0, -1.5, 70.0, 1.0))
	for i in 5: _staub.append(h.wetter._wolke(12, 1.7, Color(0.46, 0.38, 0.28, 0.42), 2.6, 0.4, 2.6, 0.3, 80.0, 1.0))
	for i in 4: _dampf.append(h.wetter._wolke(46, 1.7, Color(0.92, 0.96, 1.0, 0.7), 2.4, 3.0, 23.0, -11.0, 7.0, 1.0))
	for c in _schnee + _staub: c.emission_sphere_radius = 2.2; c.reparent(self)
	for c in _schnee + _dampf: (c.mesh as QuadMesh).material.shading_mode = 0
	for c in _dampf: c.emission_sphere_radius = 0.35; c.reparent(self)
	for k in ["schaf", "kuh", "pferd", "eber", "reh", "wolf"]: if not Figur.lager.has("tiere/" + k): Figur.lager["tiere/" + k] = load("res://assets/tiere/%s.gltf" % k)
	for k in ["lawine", "herde", "geysir", "sternfall"]: Ton.lade(k)
func musik() -> String: return "J" if id in ["lawine", "steinschlag", "herde", "geysir"] and s >= 1 and s < 3 else "G" if id in ["geisterzug", "nebel"] and s < 9 else ""
func leeren() -> void:
	h.u.zusatznebel = 0.0
	for k in n: if is_instance_valid(k): k.queue_free()
	for k in w: if is_instance_valid(k) and not k.is_queued_for_deletion() and not k.tot: h.wesen.erase(k); k.queue_free()
	if x.has("d"): h._weg(x.d)
	n.clear(); w.clear(); x = {}; id = ""; s = 0; pause = maxf(pause, 60.0)
func schritt(dt: float) -> void:
	if h.kerker: return
	if id != "":
		t += dt; if s < 9: call("_" + id, dt)
		if id != "" and (s >= 9 or p.distance_to(h.held.position) > 190.0): letzte = id; leeren(); pause = randf_range(150.0, 270.0); h.beg.pause = maxf(h.beg.pause, 25.0)
		return
	if not an or h.zustand != "spiel": return
	if h.held.tempo > 1.5 and h.ruhig: pause -= dt
	_tk += dt; if _tk < 0.7: return
	_tk = 0.0; if pause > 0.0 or not h.ruhig or h.spuk != null or h.held.st != "frei": return
	if h.beg.faelle.any(func(f): return not f.fertig and not f.frei): return
	var k := _waehle(); if k == "": pause = 6.0; return
	starte(k)
func _waehle() -> String:
	var hp := h.held.position; var l := []; var su := 0.0; var ort := h.beg.im_ort(hp, 26.0); var nacht: bool = h.u.nacht(); var l3 := chronik.slice(-3).map(func(c): return c[1])
	for k in ART:
		var a: Dictionary = ART[k]; if k in l3 or not h.gebiet in a.z or int(S.d.stufe) < int(a.st) or a.has("dorf") != ort: continue
		if a.has("zeit") and (int(a.zeit) == 1) != nacht or a.has("regen") and h.u.regen < 0.3: continue
		if a.has("hang") and _hang(float(a.hang)) == Vector3.ZERO: continue
		if k == "ruine" and _ruine_nah() < 0 or k == "baum" and _baumstelle().is_empty() or k == "blitzbaum" and _stamm(9.0, 24.0) < 0 or k == "ueberfall" and (int(S.d.get("weg", {}).get("ueberfall", 0)) > int(S.d.tag) or S.sterne(h.gebiet) > 0): continue
		if k in ["geysir", "erdfall"] and _frei_vor(9.0) == Vector3.ZERO: continue
		var g: float = a.g * (1.6 if chronik.all(func(c): return c[1] != k) else 1.0); l.append([k, g]); su += g
	var r := randf() * su; for q in l: r -= q[1]; if r <= 0.0: return q[0]
	return ""
func starte(k: String) -> void:
	id = k; t = 0.0; s = 0; x = {}; p = h.held.position; chronik.append([h.zeit, k]); h.beg.pause = maxf(h.beg.pause, 40.0); call("_an_" + k)

# ── Hilfen ──
func _vor(m := 1.0) -> Vector3: return Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * m
func _bod(q: Vector3) -> Vector3: q.y = W.H(q.x, q.z); return q
# Richtung hangaufwärts, wenn der Hang über dem Helden hoch genug ist
func _hang(hoch: float) -> Vector3:
	var hp := h.held.position; var best := Vector3.ZERO; var bh := hoch
	for i in 12: var v := Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)); var d := W.HL(hp.x + v.x * 46.0, hp.z + v.z * 46.0) - hp.y; if d > bh and W.HL(hp.x + v.x * 23.0, hp.z + v.z * 23.0) > hp.y + d * 0.2 and W.HL(hp.x - v.x * 14.0, hp.z - v.z * 14.0) < hp.y + 1.5: bh = d; best = v
	return best
func _frei_vor(d: float) -> Vector3:
	for i in 14: var q := h.held.position + _vor(d + i * 0.5).rotated(Vector3.UP, sin(i * 2.4) * 0.9); if W.frei(q.x, q.z, 3.0) and W.steil(q.x, q.z) > 0.9 and W.HL(q.x, q.z) > W.wasser(q.x, q.z) + 0.3 and W.mask(q.x, q.z, 1) < 0.3: return _bod(q)
	return Vector3.ZERO
func _stamm(von: float, bis: float) -> int:
	var hp := h.held.position; var c := Vector2i(floori(hp.x / 8.0), floori(hp.z / 8.0)); var l := []
	for j in range(-3, 4): for i in range(-3, 4):
		var f := W._feld(c + Vector2i(i, j)); if f < 0: continue
		for q in range(W.stamm_ab[f], W.stamm_ab[f + 1]):
			if W.stamm[q * 3 + 2] < 0.14: continue
			var v := Vector3(W.stamm[q * 3] - hp.x, 0, W.stamm[q * 3 + 1] - hp.z); if v.length() > von and v.length() < bis and v.normalized().dot(_vor()) > 0.55: l.append(q)
	l.shuffle(); for q in l.slice(0, 5): if h.zerst._baum_typ(q) != null: return q
	return -1
func _ruine_nah() -> int:
	var hp := h.held.position; var f := Vector2i(floori(hp.x / 8.0), floori(hp.z / 8.0))
	for j in range(-5, 6): for i in range(-5, 6): for nr in h.zerst.raster.get(f + Vector2i(i, j), []):
		var na := String(W.info.obj[nr][0]).get_file(); if not (na.begins_with("ruine_") or na == "holzturm") or h.u.weg.has(nr) or h.zerst.bau.has(nr): continue
		var d: float = h.zerst._abstand(nr, hp); if d > 5.0 and d < 26.0: return nr
	return -1
func _baumstelle() -> Array:
	var q := _stamm(8.0, 17.0); return [] if q < 0 else [q]
func _wolke(l: Array, q: Vector3) -> void: var c: CPUParticles3D = l[int(x.get("wk", 0)) % l.size()]; x["wk"] = int(x.get("wk", 0)) + 1; c.position = q; c.restart()
# Schnee und Dampf sind unbeleuchtet: Helligkeit nach Tageszeit
func _weiss(l: Array) -> void: var f: float = lerpf(0.22, 0.95, h.u.tag()); for c in l: (c.mesh as QuadMesh).material.albedo_color = Color(1.22 * f, 1.27 * f, 1.34 * f, 0.62)
func _ruck(q: Vector3, k: float, weit: float) -> void: h.held.wackel = maxf(h.held.wackel, clampf(k - q.distance_to(h.held.position) / weit, 0.0, k))
func _treffer(anteil: float, von: Vector3, wucht: float, v := Vector3.ZERO) -> void:
	var hd := h.held; if hd.schutz > 0.0 or hd.st in ["rolle", "tod"]: return
	hd.schaden(S.max_hp() * anteil / maxf(0.2, 1.0 - S.abwehr()), von, "", 1); hd.stoss = (v if v != Vector3.ZERO else (hd.position - von)).normalized() * wucht; h.fx("staub", hd.position + Vector3(0, 0.6, 0)); Ton.spiel("fall_schwer", 0.9); Input.vibrate_handheld(200)
func _feind(k: String, q: Vector3, jagd := true) -> Wesen:
	var e := h.setze(k, h._platz(q)); w.append(e)
	if jagd: e.st = "jagd"; e.zorn = 40.0
	return e
func _satz(a: String, gross := "") -> void:
	if gross != "": S.sag(gross, "gross")
	S.sag(a, "auftrag")
func _lohn(xp: int, gold := 0) -> void: S.erfahrung(xp); if gold > 0: S.fund(gold)
func _blick(q: Vector3, dauer: float, text: String, hoch := 3.0) -> void:
	if h.gast or Gilde.menschen().size() > 1 or "blick_" + id in S.d.get_or_add("auftritt", []): return
	S.d.auftritt.append("blick_" + id); Blickfilm.new(h).zeig(q, dauer, text, hoch)
func _lebend() -> int: return w.filter(func(k): return is_instance_valid(k) and k.lebt()).size()

# ── Steinschlag ──
func _an_steinschlag() -> void:
	_v = -_hang(5.0); if _v == Vector3.ZERO: s = 9; return
	var o := _bod(p - _v * 40.0); x.o = o; Ton.bei("steinschlag", o, 1.3); h.held.wackel = 0.4; _satz("Über dir löst sich Gestein. Weg da!", "Steinschlag!"); _blick(o, 2.0, "Oben am Hang kommt etwas ins Rollen.")
	x.b = []; x.nach = 0.0; x.z = 0
func _stein(q: Vector3) -> void:
	var m := MeshInstance3D.new(); m.mesh = h.u.modell(["baeume/fels3", "baeume/fels5", "baeume/fels"].pick_random()); var a: AABB = m.mesh.get_aabb(); var r := randf_range(0.6, 1.5) if x.z % 4 else 2.1; m.scale = Vector3.ONE * r * 2.0 / maxf(0.1, a.size.length() * 0.62); add_child(m); n.append(m)
	x.b.append({"n": m, "r": r, "p": _bod(q) + Vector3(0, r, 0), "v": _v * randf_range(5.0, 8.0) + Vector3(0, 1.5, 0), "m": a.get_center(), "q": Basis(Vector3.UP, randf() * TAU), "t": 0.0, "traf": false})
func _steinschlag(dt: float) -> void:
	if s == 0: s = 1
	x.nach -= dt
	if x.z < 17 and x.nach <= 0.0 and t > 0.4: x.nach = randf_range(0.22, 0.6); x.z += 1; var quer := Vector3(_v.z, 0, -_v.x); _stein(h.held.position - _v * 42.0 + quer * randf_range(-15.0, 15.0)); if x.z % 5 == 0: Ton.bei("steinschlag", h.held.position - _v * 25.0, 1.0)
	var ruhe := 0
	for b in x.b:
		b.t += dt; if b.has("aus"): ruhe += 1; continue
		var g := Vector3(W.HL(b.p.x - 0.6, b.p.z) - W.HL(b.p.x + 0.6, b.p.z), 0, W.HL(b.p.x, b.p.z - 0.6) - W.HL(b.p.x, b.p.z + 0.6)) / 1.2; var am: bool = b.p.y <= W.H(b.p.x, b.p.z) + b.r + 0.05
		b.v.y -= 9.81 * dt; var fl := Vector3(b.v.x, 0, b.v.z) + (g * 7.5 * dt if am else Vector3.ZERO); fl = fl.limit_length(15.0) * (1.0 - 0.32 * dt); b.v.x = fl.x; b.v.z = fl.z
		var neu: Vector3 = b.p + b.v * dt
		if not W.frei(neu.x, neu.z, b.r * 0.5):
			h.zerst.rempel(neu, b.r + 0.6); var ba := h.zerst._baum_bei(neu, b.r + 0.3); if ba >= 0 and b.r > 0.8: h.zerst._hacke(ba, 9.0, b.p)
			var no := (W.schieb(neu, b.r * 0.5) - neu); no.y = 0; b.v = b.v.bounce(no.normalized()) * 0.45 if no.length() > 0.01 else -b.v * 0.3; neu = b.p; Ton.bei("bruch_stein", b.p, 0.9); h.fx("splitter", b.p)
		var bo: float = W.H(neu.x, neu.z) + b.r
		if neu.y < bo:
			if b.v.y < -3.0: Ton.bei("klapper_stein", neu, clampf(b.r, 0.4, 1.1)); _wolke(_staub, neu - Vector3(0, b.r, 0)); _ruck(neu, 0.4 * b.r, 30.0)
			neu.y = bo; b.v.y = absf(b.v.y) * 0.34 if b.v.y < -2.0 else (fl.dot(g) * -0.9)
		b.p = neu; var ax := Vector3(b.v.z, 0, -b.v.x); if ax.length() > 0.1: b.q = Basis(ax.normalized(), fl.length() * dt / b.r) * b.q
		b.n.global_transform = Transform3D(b.q.orthonormalized().scaled(b.n.scale), b.p) * Transform3D(Basis(), -b.m)
		if not b.traf and fl.length() > 3.0 and b.p.distance_to(h.held.position + Vector3(0, 0.8, 0)) < b.r + 0.55: b.traf = true; _treffer(0.10 + 0.13 * b.r, b.p, 9.0, b.v); if h.held.st != "rolle": x["getroffen"] = 1
		if am and fl.length() < 1.1 and b.t > 2.0 or b.t > 15.0 or W.wasser(b.p.x, b.p.z) > b.p.y: b["aus"] = t
	if x.z >= 17 and ruhe == x.b.size() and s == 1:
		s = 3; x.t = t; _lohn(45); S.sag("Der Hang ist wieder still." if x.has("getroffen") else "Kein einziger Stein hat dich getroffen.", "auftrag"); if not x.has("getroffen"): _lohn(35); Ton.stinger("fund")
		if randf() < 0.45: var b: Dictionary = x.b.pick_random(); S.sag("Zwischen den Brocken glänzt etwas.", "fund"); S.nimm("eisen", 2); h.fx("funken", b.p)
	if s == 3: for b in x.b: b.n.position.y -= dt * 0.12
	if s == 3 and t > x.t + 14.0: s = 9

# ── Lawine ──
func _an_lawine() -> void:
	_weiss(_schnee)
	_v = -_hang(5.0); if _v == Vector3.ZERO: s = 9; return
	x.w = -58.0; x.b = 15.0; x.m = p; x.traf = false; x.nach = 0.0; Ton.bei("lawine", _bod(p - _v * 45.0), 1.3); Ton.spiel("lawine", 0.8); h.held.wackel = 0.5; _satz("Lauf quer zum Hang, nicht bergab!", "Lawine!"); _blick(_bod(p - _v * 50.0), 2.4, "Der ganze Hang setzt sich in Bewegung.", 5.0)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = h.wetter._stein(); mm.instance_count = 170; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.93, 0.96, 1.0); m.roughness = 0.85; m.albedo_texture = load("res://assets/boden/schnee.webp"); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.4; mm.mesh.surface_set_material(0, m)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = 0; mi.custom_aabb = AABB(Vector3(-90, -60, -90), Vector3(180, 120, 180)); add_child(mi); mi.position = p; n.append(mi); x.mm = mm; x.k = []; for i in 170: x.k.append([randf_range(-1, 1), randf_range(-9.0, 1.0), 0.18 + 0.75 * pow(randf(), 2.6), randf() * TAU])
func _lawine(dt: float) -> void:
	if s == 0: s = 1
	var tempo := 10.5 if x.w < 12.0 else maxf(0.0, 10.5 - (x.w - 12.0) * 0.38); x.w += tempo * dt; var q := Vector3(_v.z, 0, -_v.x); var o: Vector3 = x.m; x.nach -= dt
	if tempo > 1.0 and x.nach <= 0.0: x.nach = 0.075; var c: Vector3 = o + _v * (x.w + randf_range(-4, 1)) + q * randf_range(-x.b, x.b); _wolke(_schnee, _bod(c) + Vector3(0, 1.4, 0))
	for i in 170:
		var k: Array = x.k[i]; var a: Vector3 = o + _v * (x.w + k[1]) + q * k[0] * x.b; var y := W.HL(a.x, a.z); var hp_: float = absf(sin(x.w * 0.5 + k[3])) * 1.6 * minf(1.0, tempo / 6.0); x.mm.set_instance_transform(i, Transform3D(Basis(q, -x.w / k[2] + k[3]).rotated(Vector3.UP, k[3] * 0.2).scaled(Vector3.ONE * k[2]), Vector3(a.x, y + k[2] * 0.45 + hp_, a.z) - o))
	if fmod(t, 0.35) < dt and tempo > 2.0: var c: Vector3 = o + _v * x.w + q * randf_range(-x.b, x.b); h.zerst.rempel(_bod(c), 2.0); var ba := h.zerst._baum_bei(c, 1.6); if ba >= 0 and randf() < 0.5: h.zerst._hacke(ba, 9.0, c - _v * 3.0)
	var d: Vector3 = h.held.position - o; var lae := d.dot(_v); var se := absf(d.dot(q)); _ruck(_bod(o + _v * x.w), 0.8, 45.0)
	if tempo > 1.5 and lae < x.w + 0.8 and lae > x.w - 9.0 and se < x.b:
		if not x.traf: x.traf = true; h.held.schutz = 0.0; if h.held.st == "rolle": h.held.st = "frei"
		if x.has("tr") and t < x.tr: h.held.position = W.geh(h.held.position, _v * tempo * 0.8 * dt, 0.4); h.held.position.y = W.H(h.held.position.x, h.held.position.z)
		elif not x.has("tr"): x.tr = t + 1.6; _treffer(0.34, h.held.position - _v, 8.0, _v); S.sag("Der Schnee reißt dich mit.", "boese"); h.held.fluch = maxf(h.held.fluch, 2.0)
	if tempo <= 0.4 and s == 1:
		s = 3; x.t = t; if not x.traf: _lohn(90); S.sag("Die Lawine donnert an dir vorbei. Danach ist es sehr still.", "auftrag"); Ton.stinger("fund")
		else: S.sag("Du gräbst dich aus dem Schnee. Deine Stiefel sind voll davon.", "auftrag"); _lohn(30)
		var fund := _bod(o + _v * (x.w - 4.0)); if randf() < 0.6: x.d = h.ding({"p": fund, "art": "truhe", "id": "lawine_%d" % int(S.d.tag), "txt": "Verschüttete Kiste öffnen", "gold": 1})
	if s == 3 and t > x.t + 35.0 and p.distance_to(h.held.position) > 30.0: s = 9

# ── Durchgehende Herde, dahinter Wölfe ──
func _an_herde() -> void:
	var a := h.held.yaw + (PI * 0.5 if randf() < 0.5 else -PI * 0.5) + randf_range(-0.4, 0.4); _v = Vector3(sin(a), 0, cos(a)); x.t = []; var l: Array = HERDE.get(h.gebiet, ["schaf"]); var art: String = l.pick_random()
	for i in 13:
		var q := p + _vor(4.0) - _v * (46.0 + (i / 3) * 2.8 + randf()) + Vector3(_v.z, 0, -_v.x) * ((i % 3 - 1) * 2.3 + randf_range(-0.7, 0.7)); q = h._platz(q, 0.6); var f := Figur.neu("tiere/" + art, randf_range(0.9, 1.08)); add_child(f); n.append(f); f.position = q; f.rotation.y = a; f.spiel("lauf", 1.25); f.set_meta("_z", 1); x.t.append({"f": f, "yaw": a, "v": randf_range(7.4, 8.8), "traf": 0.0})
	x.art = art; Ton.bei("herde", p - _v * 30.0, 1.2); h.held.wackel = 0.2; _satz("Der Boden bebt. Hufe, viele Hufe.", ""); x.nach = 0.0
func _herde(dt: float) -> void:
	if s == 0: s = 1
	var hp := h.held.position; x.nach -= dt; var fern := 0
	for e in x.t:
		var f: Figur = e.f; var ziel := atan2(_v.x, _v.z); var vor: Vector3 = f.position + Vector3(sin(e.yaw), 0, cos(e.yaw)) * 2.6; if not W.frei(vor.x, vor.z, 0.6) or W.wasser(vor.x, vor.z) > W.HL(vor.x, vor.z) + 0.4: ziel += 0.9 if int(f.get_instance_id()) % 2 else -0.9
		var zu := hp - f.position; zu.y = 0; if zu.length() < 5.0 and zu.normalized().dot(_v) > 0.5: ziel += -0.35 if Vector3(_v.z, 0, -_v.x).dot(zu) > 0 else 0.35
		e.yaw = lerp_angle(e.yaw, ziel, minf(1.0, dt * 4.0)); f.position = W.geh(f.position, Vector3(sin(e.yaw), 0, cos(e.yaw)) * e.v * dt, 0.45); f.position.y = W.H(f.position.x, f.position.z); f.rotation.y = e.yaw; var d := f.position.distance_to(hp); f.schritt(dt, d); f.visible = d < 95.0; e.traf -= dt
		if d < 1.35 and e.traf <= 0.0: e.traf = 2.0; if h.held.st != "rolle": x["getroffen"] = 1
		if d < 1.35 and e.traf == 2.0: _treffer(0.07, f.position, 8.0, Vector3(sin(e.yaw), 0, cos(e.yaw)))
		if (f.position - p).dot(_v) > 58.0: fern += 1
	if x.nach <= 0.0: x.nach = 0.16; _wolke(_staub, x.t.pick_random().f.position); _ruck(x.t[6].f.position, 0.28, 45.0)
	if fern == 0 and t > 1.5 and fmod(t, 1.4) < dt: Ton.bei({"schaf": "baa", "kuh": "moo"}.get(x.art, "growl" if x.art == "eber" else "baa"), x.t.pick_random().f.position, 1.0)
	if s == 1 and t > 3.4:
		s = 2; for i in 2 + int(int(S.d.stufe) > 8): _feind("wolf", p - _v * 40.0 + Vector3(i * 2.0 - 2.0, 0, i), true)
		Ton.bei("howl", p - _v * 30.0, 1.0); S.sag("Dahinter jagen Wölfe!", "boese")
	if fern >= 12 or t > 17.0: for e in x.t: e.f.visible = false
	if s == 2 and _lebend() == 0 and t > 4.0:
		s = 3; x.zu = t; _lohn(50, 0 if x.art in ["reh", "eber"] else randi_range(15, 30) + int(S.d.stufe) * 2); S.sag("Die Herde ist gerettet." + ("" if x.art in ["reh", "eber"] else " Ein Hirte winkt dir von weitem und wirft einen Beutel."), "auftrag")
	if s == 3 and t > maxf(x.zu + 3.0, 17.0): s = 9
	if s == 2 and t > 90.0: s = 9

# ── Angesägter Baum, dahinter Wegelagerer ──
func _an_baum() -> void:
	var l := _baumstelle(); if l.is_empty(): s = 9; return
	x.s = l[0]; x.q = Vector3(W.stamm[x.s * 3], 0, W.stamm[x.s * 3 + 1]); x.q = _bod(x.q); Ton.bei("knarren", x.q, 1.4); Ton.bei("ast", x.q, 1.2); S.sag("Holz knarrt. Sehr laut, sehr nah.", "auftrag")
func _baum(_dt: float) -> void:
	if s == 0 and t > 1.1:
		s = 1; var ziel: Vector3 = h.held.position + _vor(2.2); var v: Vector3 = ziel - x.q; h.zerst._hacke(x.s, 99.0, x.q - v.normalized() * 2.0); x.hinter = h.gebiet != "D" and int(S.d.stufe) >= 4 and randf() < 0.55
	if s == 1 and t > 4.2:
		if not x.hinter: _lohn(25); S.sag("Der Baum hat nur knapp verfehlt. Er war wohl schon länger müde.", "auftrag"); s = 9; return
		s = 2; for i in 2 + int(int(S.d.stufe) > 10): _feind(["gauner", "jaeger", "gauner"][i], x.q + Vector3(i * 2.2 - 2.0, 0, 2.0).rotated(Vector3.UP, h.held.yaw))
		h.ui.ruf(w[0], "Angesägt! Und er steht noch? Los, von Hand!"); Ton.stinger("gefahr")
	if s == 2 and _lebend() == 0: _lohn(50, randi_range(12, 24)); S.sag("An der Schnittstelle steckt noch die Säge.", "auftrag"); S.nimm("eisen", 1); s = 9
	if t > 120.0: s = 9

# ── Sternfall ──
func _an_stern() -> void:
	var q := _frei_vor(24.0); if q == Vector3.ZERO: q = _frei_vor(16.0)
	if q == Vector3.ZERO: s = 9; return
	x.q = q; x.a = q + Vector3(randf_range(-60, 60), 125.0, 0) + _vor(95.0); Ton.spiel("sternfall", 1.1); var k := MeshInstance3D.new(); k.mesh = h.wetter._stein(); var em := StandardMaterial3D.new(); em.albedo_color = Color(0.5, 0.75, 1.0); em.emission_enabled = true; em.emission = Color(0.55, 0.85, 1.0); em.emission_energy_multiplier = 2.6; em.roughness = 0.25; k.material_override = em; k.cast_shadow = 0; add_child(k); n.append(k); x.k = k
	for i in 9: var l: MeshInstance3D = h.u.leuchtpunkt(Color(0.65, 0.85, 1.0, 0.95 - i * 0.09) if i > 0 else Color(1, 1, 1, 1), 9.0 - i * 0.75); add_child(l); n.append(l); x["l%d" % i] = l
	S.sag("Ein Stern fällt vom Himmel.", "auftrag"); if not "blick_stern" in S.d.get_or_add("auftritt", []): _blick(q, 3.35, "Wünsch dir etwas. Schnell.", 9.0)
func _stern(dt: float) -> void:
	if s == 0:
		var u := clampf(t / 3.15, 0.0, 1.0); var q: Vector3 = x.a.lerp(x.q, u * u * 0.4 + u * 0.6); x.k.position = q; x.k.rotation += Vector3(4, 3, 0) * dt; var r: Vector3 = (x.a - x.q).normalized()
		for i in 9: x["l%d" % i].position = q + r * i * i * 0.75
		h.glanz.glueh(q, Color(0.6, 0.8, 1.0), 10.0, 0.12, 30.0)
		if u >= 1.0:
			s = 1; for i in 9: x["l%d" % i].visible = false
			x.k.visible = false; h.wetter.explosion(x.q, 4.2, 16.0); _ruck(x.q, 1.2, 60.0); _strahl(x.q); var g: MeshInstance3D = h.u.leuchtpunkt(Color(0.55, 0.85, 1.0, 0.9), 5.0); g.position = x.q + Vector3(0, 0.7, 0); add_child(g); n.append(g); x.g = g; x.k.visible = true; x.k.scale = Vector3.ONE * 0.42; x.k.position = x.q + Vector3(0, 0.1, 0)
			x.d = h.ding({"p": x.q, "art": "ereig", "txt": "Sternsplitter aufheben", "r": 3.4, "f": func(): _nimm_stern()}); x.wache = randf() < 0.5
	if s == 1: x.g.scale = Vector3.ONE * (1.0 + 0.2 * sin(t * 3.0)); h.glanz.glueh(x.q + Vector3(0, 1, 0), Color(0.5, 0.8, 1.0), 3.0, 0.3, 9.0); if fmod(t, 0.8) < dt: h.fx("seele", x.q)
	if s == 2 and _lebend() == 0: s = 9
	if t > 240.0: s = 9
# Lichtsäule über dem Fund, von weitem zu sehen
func _strahl(q: Vector3) -> void:
	var st := MeshInstance3D.new(); var c := QuadMesh.new(); c.size = Vector2(2.6, 26.0); st.mesh = c; st.cast_shadow = 0; var m := StandardMaterial3D.new(); m.shading_mode = 0; m.blend_mode = 1; m.transparency = 1; m.disable_fog = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; m.albedo_color = Color(0.35, 0.62, 1.0, 0.75); m.cull_mode = 2
	var im := Image.create(32, 64, false, Image.FORMAT_RGBA8); for j in 64: for i in 32: im.set_pixel(i, j, Color(1, 1, 1, pow(maxf(0.0, 1.0 - absf(i - 15.5) / 15.5), 2.2) * pow(j / 63.0, 1.6)))
	m.albedo_texture = ImageTexture.create_from_image(im); c.material = m; add_child(st); st.position = q + Vector3(0, 12.6, 0); n.append(st); x.st = st
func _nimm_stern() -> void:
	h._weg(x.d); x.erase("d"); x.g.visible = false; x.k.visible = false; x.st.visible = false; h.fx("seele", x.q + Vector3(0, 1, 0)); Ton.stinger("fund"); S.sag("Sternsplitter", "gross"); _lohn(70); if not S.finde_relikt(int(S.d.stufe)): S.nimm("silber" if int(S.d.stufe) >= 9 else "eisen", 3)
	S.d["sterne_n"] = int(S.d.get("sterne_n", 0)) + 1
	if x.wache: s = 2; _satz("Du warst nicht als Einziger schnell.", ""); for i in 2 + int(int(S.d.stufe) > 14): _feind({"D": "skelett", "S": "golem", "F": "wolf"}.get(h.gebiet, "gauner") if i == 0 else {"S": "brand", "F": "skelett"}.get(h.gebiet, "wolf"), x.q + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 13.0)
	else: s = 9

# ── Eine Ruine gibt nach ──
func _an_ruine() -> void:
	x.nr = _ruine_nah(); if x.nr < 0: s = 9; return
	var o: Array = W.info.obj[x.nr]; x.q = Vector3(o[1], o[2], o[3]); x.g = h.zerst.maass(x.nr); Ton.bei("knarren", x.q, 1.4); Ton.bei("klapper_stein", x.q, 1.2); S.sag("In der Ruine rieselt Mörtel. Komm nicht näher.", "auftrag"); h.zerst.zerlege(o[0], true, func(_t): pass)
func _ruine(dt: float) -> void:
	if s == 0 and t > 1.0:
		s = 1; Ton.bei("steinschlag", x.q, 1.2); _blick(x.q + Vector3(0, x.g.y * 0.4, 0), 3.4, "Vierhundert Jahre hat sie gehalten. Und jetzt kommst du.", 1.0)
	if s == 1 and fmod(t, 0.3) < dt: h.fx("staub", x.q + Vector3(randf_range(-2, 2), x.g.y * randf_range(0.3, 0.9), randf_range(-2, 2))); _ruck(x.q, 0.45, 40.0)
	if s == 1 and t > 2.1: s = 2; for i in 4: h.zerst._haus_treffer(x.nr, x.q + Vector3(cos(i * PI / 2) * x.g.x * 0.35, 1.0 + i * 0.4, sin(i * PI / 2) * x.g.z * 0.35), 0.9, false)
	if s == 2 and t > 4.0 and not x.has("zu"):
		x.zu = 1; if h.zerst.bau.has(x.nr) and not h.zerst.bau[x.nr].aus: h.zerst._einsturz(x.nr, h.zerst.bau[x.nr])
	if s == 2 and t > 8.0:
		s = 3; _lohn(35); x.d = h.ding({"p": h._platz(x.q + Vector3(x.g.x * 0.6 + 1.0, 0, 0)), "art": "ereig", "txt": "In den Trümmern graben", "r": 3.0, "f": func(): h._weg(x.d); x.erase("d"); Ton.spiel("dig"); S.fund(randi_range(10, 25) + int(S.d.stufe) * 2); S.nimm(["eisen", "silber" if int(S.d.stufe) >= 9 else "kohle", "holz"].pick_random(), 2); s = 9}); S.sag("Der Staub legt sich. Zwischen den Steinen liegt etwas.", "auftrag")
	if t > 150.0: s = 9

# ── Geysire ──
func _an_geysir() -> void: _weiss(_dampf); x.l = []; x.nach = 0.6; x.z = 0; Ton.spiel("beben", 0.5); h.held.wackel = 0.35; _satz("Unter deinen Füßen gluckert es. Bleib nicht stehen!", "Geysire!")
func _geysir(dt: float) -> void:
	if s == 0: s = 1
	x.nach -= dt
	if x.z < 11 and x.nach <= 0.0:
		x.nach = randf_range(0.7, 1.3); var hd := h.held; var q := _bod(hd.position + _vor(hd.tempo * 0.95) + (Vector3.ZERO if x.z % 3 == 0 else Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)))); x.z += 1
		if W.frei(q.x, q.z, 0.4): x.l.append({"q": q, "t": 0.0, "x": false}); Ton.bei("klapper_stein", q, 0.6)
	for g in x.l:
		g.t += dt; if g.t < 1.0: if fmod(g.t, 0.14) < dt: h.fx("platsch", g.q + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)))
		if g.t < 1.0: continue
		if not g.x: g.x = true; g.c = _dampf[int(x.get("dk", 0)) % _dampf.size()]; x["dk"] = int(x.get("dk", 0)) + 1; g.c.position = g.q; g.c.restart(); Ton.bei("geysir", g.q, 1.1); h.wetter.krater(g.q, 1.2, 0.35, 0.0); _ruck(g.q, 0.5, 28.0); h.zerst.rempel(g.q, 1.4)
		if g.t < 2.0 and Vector2(h.held.position.x - g.q.x, h.held.position.z - g.q.z).length() < 1.5 and not g.has("tr"): g.tr = 1; x["getroffen"] = 1; _treffer(0.14, g.q, 10.0)
	if s == 1 and x.z >= 11 and x.l.all(func(g): return g.t > 4.0): s = 9; _lohn(75 if not x.has("getroffen") else 35); S.sag("Der Boden beruhigt sich. Deine Socken sind jetzt sauber." if x.has("getroffen") else "Nicht einmal nasse Stiefel. Der Boden beruhigt sich.", "auftrag")

# ── Der Boden gibt nach ──
func _an_erdfall() -> void:
	x.q = _frei_vor(9.0); if x.q == Vector3.ZERO: s = 9; return
	Ton.spiel("beben", 0.9); Input.vibrate_handheld(400); h.held.wackel = 0.6; S.sag("Die Erde vor dir sackt weg!", "auftrag"); h.wetter.riss(x.q)
func _erdfall(dt: float) -> void:
	if s == 0:
		h.held.wackel = maxf(h.held.wackel, 0.3); if fmod(t, 0.25) < dt: h.fx("staub", x.q + Vector3(randf_range(-3, 3), 0.2, randf_range(-3, 3)))
		if t > 1.7: s = 1; h.wetter.krater(x.q, 4.6, 2.3, 0.0); h.wetter.truemmer(x.q, 0.0, Color(0.20, 0.17, 0.14)); Ton.bei("einsturz", x.q, 1.1); for i in 4: _wolke(_staub, x.q + Vector3(cos(i * 1.6), 0, sin(i * 1.6)) * 3.0)
	if s == 1 and t > 3.2:
		s = 2; Ton.stinger("gefahr"); var l: Array = {"B": ["ranke", "ranke", "ranke"], "D": ["skelett", "skelett", "skelett", "skelett"], "S": ["golem", "golem"]}.get(h.gebiet, ["ranke", "ranke"])
		for i in l.size(): var e := _feind(l[i], x.q + Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * 2.4); h.fx("staub", e.position)
		S.sag("Etwas hat darunter geschlafen.", "boese")
	if s == 2 and _lebend() == 0: s = 3; x.d = h.ding({"p": _bod(x.q), "art": "truhe", "id": "erdfall_%d_%d" % [int(S.d.tag), int(x.q.x)], "txt": "Verschüttete Truhe öffnen", "gold": 1}); _lohn(60); S.sag("Unten im Loch steht eine alte Truhe.", "fund")
	if t > 100.0: s = 9

# ── Geisterzug ──
func _an_geisterzug() -> void:
	var l: Array = h.beg.wegpunkte(p, 18.0, 34.0); var vl := l.filter(func(g): var q := h.beg.punkt(g[0], g[1]); return (q - p).normalized().dot(_vor()) > 0.3); if vl.size(): l = vl; if l.is_empty(): s = 9; pause = 20.0; return
	var g: Array = l.pick_random(); x.wi = g[0]; x.f = []; var a := h.beg.punkt(g[0], g[1]); var b := h.beg.punkt(g[0], clampi(g[1] + 3, 0, h.beg._ende[g[0]])); x.r = 1 if b.distance_to(p) < a.distance_to(p) else -1; x.i = g[1]; x.l = 0.0
	for i in 8:
		var f := Figur.neu("menschen/" + ["m_priester", "f_3", "m_ritter", "k_4", "m_alter", "f_7", "m_adel", "k_1"][i]); f.geist(Color(0.50, 0.80, 1.0)); add_child(f); n.append(f); f.spiel("geh", 0.7); f.geist_a(0.0); var li: Node3D = h.u.leuchtpunkt(Color(0.55, 0.9, 1.0, 0.7), 1.1); li.position = Vector3(0.45, 1.1, 0.35); f.add_child(li); f.set_meta("li", li); x.f.append(f)
	Ton.bei("glocke_dorf", a, 0.6, -0.4); Ton.stinger("gefahr"); S.sag("Eine Glocke, wo keine Kirche ist. Bleib still, bis sie vorüber sind.", "auftrag")
func _pfad(m: float) -> Vector3:
	var i: int = x.i; var a := h.beg.punkt(x.wi, i)
	while m > 0.0:
		var k: int = i + x.r; if k < 0 or k > h.beg._ende[x.wi]: break
		var b := h.beg.punkt(x.wi, k); var l := a.distance_to(b); if l >= m: return a.lerp(b, m / l)
		m -= l; a = b; i = k
	return a
func _geisterzug(dt: float) -> void:
	if s == 0: s = 1
	x.l += dt * 1.45; var hp := h.held.position; var nah := 99.0
	for i in 8:
		var f: Figur = x.f[i]; var m: float = x.l - i * 2.3; f.visible = m > 0.0; if m <= 0.0: continue
		var q := _pfad(m); var v := _pfad(m + 1.0) - q; q.y = W.H(q.x, q.z) + 0.12 + sin(t * 1.6 + i) * 0.08; f.position = q; f.schritt(dt); if v.length() > 0.1: f.rotation.y = lerp_angle(f.rotation.y, atan2(v.x, v.z), minf(1.0, dt * 3.0)); var ga: float = smoothstep(0.0, 4.0, m) * smoothstep(46.0, 38.0, x.l) * (1.0 if s == 1 else 1.0 - smoothstep(0.0, 1.4, t - float(x.get("zu", 0.0)))); f.geist_a(0.95 * ga); f.visible = ga > 0.01; (f.get_meta("li") as Node3D).scale = Vector3.ONE * maxf(0.01, ga); nah = minf(nah, q.distance_to(hp))
	if fmod(t, 5.0) < dt: Ton.bei("fluester", x.f[3].position, 0.8); if t > 1.0: Ton.bei("glocke_dorf", x.f[0].position, 0.35, -0.4)
	if s == 1 and nah < 9.0: x["sah"] = 1; h.u.blitz = maxf(h.u.blitz, 0.0)
	if s == 1 and (nah < 1.5 or h.held.st == "hieb" and nah < 7.0):
		s = 2; x.zu = t; Ton.spiel("schrei", 0.8); _treffer(0.12, x.f[0].position, 5.0); h.held.fluch = 6.0; S.sag("Du hast den Zug gestört. Alle acht drehen sich um.", "boese"); if int(S.d.stufe) > 14: for i in 3: _feind("skelett", hp + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 8.0)
	if s == 1 and x.l > 46.0:
		s = 9; if x.has("sah"): _lohn(80); S.nimm("essenz", 1); S.ruf(2); S.sag("Der letzte Geist hat dir zugenickt. Auf dem Weg liegt eine Münze, die es nicht mehr gibt.", "auftrag"); Ton.stinger("fund")
	if s == 2 and t > x.zu + 3.0 and _lebend() == 0 or t > 90.0: s = 9

# ── Überfall auf ein Dorf ──
func _an_ueberfall() -> void:
	var o := {}; for z in W.orte_(): if Vector2(p.x - z.v[0], p.z - z.v[1]).length() < float(z.r) + 34.0: o = z
	if o.is_empty(): s = 9; return
	x.o = o; var m := Vector3(o.v[0], 0, o.v[1]); m = p + (m - Vector3(p.x, 0, p.z)).limit_length(24.0); x.m = m; S.d.get_or_add("weg", {})["ueberfall"] = int(S.d.tag) + 1; Ton.bei("glocke_dorf", _bod(m) + Vector3(0, 6, 0), 1.3); Ton.stinger("gefahr"); _satz("Vertreib die Räuber, bevor sie alles anzünden.", "Überfall auf %s!" % o.get("dorf", o.get("name", "das Dorf")))
	var st := int(S.d.stufe); var l := ["gauner", "brand", "gauner", "jaeger"]; if st > 9: l.append("gauner"); if st > 18: l.append("brand")
	if h.gebiet == "D": l = ["skelett", "skelett", "skelett", "skelett"] + (["skelett"] if st > 24 else [])
	var a := randf() * TAU; for i in l.size(): var e := _feind(l[i], h.held.position.lerp(m, 0.3) + Vector3(cos(a + i * 0.28), 0, sin(a + i * 0.28)) * 17.0, i < 3)
	h.ui.ruf(w[0], "Nehmt alles! Auch die Hühner!" if h.gebiet != "D" else "*Knochen klappern im Takt.*"); for b in h.leute.values(): if b.lebt() and not b.wache and b.position.distance_to(h.held.position) < 40.0: b.angst()
	x.f = []; for i in 3: var q := h._platz(m + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 11.0, 0.9); _feuer(q)
	x.n = l.size()
	# zwei Häuser haben es ihnen angetan; Schmiede, Schenke und Halle bleiben verschont
	x.hs = []; var f := Vector2i(floori(m.x / 8.0), floori(m.z / 8.0)); var c := []
	for j in range(-5, 6): for i in range(-5, 6): for nr in h.zerst.raster.get(f + Vector2i(i, j), []):
		var na := String(W.info.obj[nr][0]); if h.zerst.art(nr) != "h" or not ("haus_" in na or "langhaus" in na) or h.zerst.siedlung(nr) == "" or h.u.weg.has(nr) and not h.zerst.bau.has(nr): continue
		var d: float = h.zerst._abstand(nr, m); if d < 32.0 and not c.any(func(q): return q[1] == nr): c.append([d, nr])
	c.sort_custom(func(q, r): return q[0] < r[0]); for q in c.slice(0, 2): x.hs.append(q[1])
# Ein Räuber schlägt zu oder wirft eine Fackel. Wer trödelt, sieht das erste Haus einstürzen
func _pluendern() -> void:
	for i in x.hs.size():
		var nr: int = x.hs[i]; var bw = h.zerst.bau.get(nr); if bw != null and (bw.aus or bw.st.size() < bw.max * (0.0 if i == 0 and t > 70.0 else 0.72)): continue
		if randf() < 0.4 and i < x.hs.size() - 1: continue
		var o: Array = W.info.obj[nr]; var g: Vector3 = h.zerst.maass(nr); var a := randf() * TAU; var q := Vector3(cos(a) * g.x * 0.46, g.y * randf_range(0.2, 0.55), sin(a) * g.z * 0.46).rotated(Vector3.UP, o[4]) + Vector3(o[1], o[2], o[3])
		if q.distance_to(h.held.position) < 3.5: continue
		h.zerst._haus_treffer(nr, q, 0.34 if t < 70.0 else 0.6, false); h.glanz.glueh(q, Color(1.0, 0.55, 0.2), 5.0, 0.5, 9.0); x["schaden"] = true; return
func _feuer(q: Vector3) -> void:
	var c: CPUParticles3D = h.wetter._wolke(26, 0.9, Color(1.5, 0.62, 0.22, 0.8), 1.0, 1.2, 2.8, 1.5, 14.0, 0.0, true); c.one_shot = false; c.preprocess = 1.0; c.reparent(self); c.position = q + Vector3(0, 0.3, 0); c.emitting = true; n.append(c); var r: CPUParticles3D = h.wetter._wolke(14, 2.8, Color(0.10, 0.09, 0.08, 0.5), 2.2, 1.0, 2.2, 0.8, 16.0, 0.0); r.one_shot = false; r.preprocess = 3.0; r.reparent(self); r.position = q + Vector3(0, 1.3, 0); r.emitting = true; n.append(r)
	var g: MeshInstance3D = h.u.leuchtpunkt(Color(1.0, 0.55, 0.2, 0.55), 4.5); g.position = q + Vector3(0, 1, 0); add_child(g); n.append(g); var m := MeshInstance3D.new(); m.mesh = h.u.modell("dinge/hay_small"); m.position = q; add_child(m); n.append(m); x.f.append(q)
func _ueberfall(dt: float) -> void:
	if s == 0: s = 1
	for q in x.f: if q.distance_to(h.held.position) < 45.0: h.glanz.glueh(q + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.2), 4.0 + sin(t * 9.0 + q.x), 0.2, 9.0)
	if fmod(t, 3.5) < dt and s == 1: Ton.bei("feuer", x.f[0], 0.8); if t < 20.0: Ton.bei(["schrei_f", "schrei_m"].pick_random(), x.f.pick_random(), 0.7)
	if s == 1 and t > 8.0 and fmod(t, 6.0) < dt: _pluendern()
	for e in w: if is_instance_valid(e) and e.lebt() and e.st == "ruhe" and t > 5.0: e.st = "jagd"; e.zorn = 60.0
	if s == 1 and _lebend() == 0:
		s = 2; x.zu = t; _lohn(120, 25 + int(S.d.stufe) * 5); S.ruf(8); _satz("Die Räuber sind besiegt. Jetzt bauen die Leute ihre Häuser wieder auf." if x.has("schaden") else "Die Räuber sind besiegt. Das Dorf wird das nicht vergessen.", "Dorf gerettet!"); Ton.stinger("fund"); h.checkpoint(); var z := 0
		for b in h.leute.values(): if z < 3 and b.lebt() and not b.geist and b.position.distance_to(h.held.position) < 45.0: z += 1; b.st = "frei"; h.ui.ruf(b, ["Du hast uns gerettet!", "Die Hühner leben! Alle neun!", "Einen Krug auf unseren Helden!"][z - 1])
	if s == 2: for k in n: if k is CPUParticles3D: k.emitting = false
	if s == 2 and t > x.zu + 6.0: s = 9
	if s == 1 and (t > 200.0 or x.o.has("v") and Vector2(x.m.x - h.held.position.x, x.m.z - h.held.position.z).length() > 85.0): S.sag("Der Rauch über dem Dorf ist noch lange zu sehen.", "boese"); S.ruf(-3); s = 9

# ── Blitz in den Baum ──
func _an_blitzbaum() -> void:
	x.s = _stamm(9.0, 24.0); if x.s < 0: s = 9; return
	x.q = _bod(Vector3(W.stamm[x.s * 3], 0, W.stamm[x.s * 3 + 1])); S.sag("Die Luft knistert.", "auftrag"); Ton.spiel("donner_fern2", 0.8); x.f = []
func _blitzbaum(_dt: float) -> void:
	if s == 0 and t > 1.2: s = 1; h.wetter.einschlag(x.q + Vector3(0.8, 0, 0)); h.zerst._hacke(x.s, 99.0, x.q + (x.q - h.held.position).rotated(Vector3.UP, 1.3)); _feuer(x.q)
	if s == 1: h.glanz.glueh(x.q + Vector3(0, 1.4, 0), Color(1.0, 0.55, 0.2), 5.0 + sin(t * 11.0), 0.2, 11.0)
	if s == 1 and t > 4.0 and not x.has("zu"): x.zu = 1; _lohn(25); S.sag("Der Blitz hat den Baum gespalten. Neben dir. Knapp neben dir.", "auftrag"); if randf() < 0.5: S.nimm("kohle", 2)
	if t > 26.0: s = 9

# ── Nebelwand: das Rudel kommt näher ──
func _an_nebel() -> void: x.dicht = 0.0; Ton.stinger("gefahr"); Ton.bei("wolf_fern", p + _vor(30.0), 1.0); S.sag("Nebel zieht auf. Schnell. Zu schnell.", "auftrag"); x.nach = 3.0; x.z = 0
func _nebel(dt: float) -> void:
	if s == 0: s = 1
	x.dicht = move_toward(x.dicht, 0.075 if s < 3 else 0.0, dt * 0.016); h.u.zusatznebel = x.dicht; x.nach -= dt
	if s == 1 and x.nach <= 0.0:
		x.z += 1; x.nach = 2.6; var a := randf() * TAU; Ton.bei(["growl", "atmen", "schritte_hinter", "howl"][x.z % 4], h.held.position + Vector3(cos(a), 0.3, sin(a)) * (13.0 - x.z * 1.8), 0.8)
		if x.z == 5: s = 2; for i in 3 + int(int(S.d.stufe) > 15): _feind("wolf", h.held.position + Vector3(cos(a + i * 1.7), 0, sin(a + i * 1.7)) * 9.0)
	if s == 2 and _lebend() == 0: s = 3; x.zu = t; _lohn(70); S.nimm("leder", 1); S.sag("Der Nebel verzieht sich, als hätte er nur zugesehen.", "auftrag")
	if s == 3 and x.dicht <= 0.0 or t > 150.0: h.u.zusatznebel = 0.0; s = 9
