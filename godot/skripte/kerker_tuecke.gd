class_name KerkerTuecke extends RefCounted
# Je Dungeon eine eigene Tücke: Fallen, Hindernisse und Dinge, die auf Schläge antworten
const C := Kerker.C
const MELD := {"alarm": "Klingeling. Jetzt wissen alle Bescheid.", "knacken": "Knack. Etwas hebt den Kopf.", "wurzelgriff": "Die Wurzeln greifen nach deinen Füßen!", "haende": "Aus dem Boden greifen Hände. Sie wollen nur mal halten.", "honig": "Deine Stiefel bleiben kleben.", "blasen": "Der Schlamm zieht an deinen Stiefeln.", "giftwolke": "Die Blüten husten dich an.", "stinkmorchel": "Der Pilz bläht sich auf!", "stroemung": "Eine Strömung zieht dich mit.", "pendel": "Etwas schwingt durch die Dunkelheit.", "bissbuch": "Ein Buch schnappt nach dir!", "pfeilplatte": "Klack. Eine Bodenplatte gibt nach.", "steinschlag": "Es rieselt von der Decke!", "eiszapfen": "Es knackt in der Decke!", "feuerstoss": "Die Ventile zischen.", "kaltstoss": "Kalter Atem dringt aus dem Boden.", "klang": "Der Kristall singt, wenn man ihn schlägt.", "fangeisen": "Schnapp! Ein altes Fangeisen.", "rollfass": "Da rollt ein Fass!", "winterhauch": "Der Winterhauch naht. Stell dich ins bunte Licht!"}
var k: Kerker
var h: Haupt
var art: String
var l := []                 # Stellen: {p, t, n, …}
var alt := Vector3.INF
var haft := 0.0             # Restzeit, in der die Füße gehalten werden
var brems := 0.0
var t := 0.0
var schad := 10.0
var gesagt := false
var r := RandomNumberGenerator.new()
var _kurz := 0.0

func _init(kerker: Kerker, kasten: Dictionary, pfad: Array, arten: Dictionary, tuer: Array) -> void:
	k = kerker; h = k.h; art = k.stil.s.tuecke; r.seed = hash(k.id) + 31; schad = 7.0 + 0.45 * float(k.th.st)
	# Mitten der Gänge zwischen den Räumen (ohne Tor und Geheimgang)
	var gang := []; var zu := {}; for c in tuer + k.geheim.keys(): zu[c] = 1
	for i in range(1, 6): var a: Vector2i = pfad[i - 1]; var b: Vector2i = pfad[i]; gang.append([Vector3((1 + (a.x + b.x) * 5.5 + 5) * C, Kerker.Y, (1 + (a.y + b.y) * 5.5 + 5) * C), a.x != b.x])
	var raum := []; for i in range(1, 6): if not arten.get(pfad[i], "") in ["schatz"]: var a: Array = kasten[pfad[i]]; raum.append([Vector3((a[0] + a[2] * 0.5) * C, Kerker.Y, (a[1] + a[3] * 0.5) * C), a])
	match art:
		"alarm", "knacken": for g in gang.slice(0, 4): _neu(g[0], {"quer": g[1]}, "schnur" if art == "alarm" else "aeste", 0.0 if not g[1] else PI / 2)
		"pendel": for g in [gang[0], gang[2], gang[4]]: _neu(g[0], {"quer": g[1], "t": r.randf() * 3.0}, "beil", 0.0 if not g[1] else PI / 2)
		"rollfass": for g in [gang[1], gang[3]]: _neu(g[0], {"quer": g[1], "t": r.randf() * 5.0, "bahn": 1.4}, "fass")
		"klang": for q in raum: for i in 2: _neu(_rand(q, i), {}, "klang")
		"stinkmorchel": for q in raum: for i in 2: _neu(_rand(q, i), {}, "morchel")
		"winterhauch", "stroemung": pass
		_:
			var form: String = {"wurzelgriff": "wurzel", "haende": "hand", "honig": "pfuetze", "blasen": "blase", "giftwolke": "bluete", "bissbuch": "nichts", "pfeilplatte": "platte", "steinschlag": "nichts", "eiszapfen": "nichts", "feuerstoss": "ventil", "kaltstoss": "ventil", "fangeisen": "eisen"}[art]
			for q in raum: for i in 2: _neu(_rand(q, i), {"t": r.randf() * 3.0}, form)
			if art in ["steinschlag", "eiszapfen", "bissbuch", "pfeilplatte"]: for g in gang.slice(0, 3): _neu(g[0] + (Vector3(0, 0, 1.2) if g[1] else Vector3(1.2, 0, 0)), {"t": 0.0}, form)
func _rand(q: Array, i: int) -> Vector3:
	# Stelle zwischen Raummitte und Wand, abseits der geraden Laufwege
	for v in 12:
		var a := r.randf() * TAU; var p: Vector3 = q[0] + Vector3(cos(a), 0, sin(a)) * r.randf_range(4.0, 7.5); var frei := k.schieb(p, 1.0).distance_to(p) < 0.01
		for x in l: frei = frei and x.p.distance_to(p) > 3.0
		if frei: return p
	return q[0] + Vector3(2.6 if i else -2.6, 0, 2.6)
func _neu(p: Vector3, d: Dictionary, form: String, rot := 0.0) -> void:
	d["p"] = Vector3(p.x, k.boden(p.x, p.z), p.z); d.get_or_add("t", 0.0); d["s"] = 0; l.append(d); if form == "nichts": return
	var n := MeshInstance3D.new(); n.mesh = _form(form); n.material_override = KerkerStil.stoff(); n.position = d.p; n.rotation.y = rot; n.visibility_range_end = 60.0; k.add_child(n); d["n"] = n
static var _netze := {}
func _form(f: String) -> Mesh:
	if _netze.has(f): return _netze[f]
	var m := Moebel.new(); m.ao = false; m.r.seed = 4; var G := Moebel.GLATT; var E := Moebel.EISEN; var W := Color.WHITE
	match f:
		"schnur":
			m.rohr([Vector3(-2.9, 0.55, 0), Vector3(0, 0.38, 0), Vector3(2.9, 0.55, 0)], 0.012, 0.012, Moebel.STROH, Color(1.2, 1.1, 0.8), 4); for i in 5: m.dreh([[0.07, 0.0], [0.055, 0.08], [0.0, 0.11]], Vector3(-2.0 + i, 0.32, 0), 8, E, Color(1.6, 1.25, 0.5))
			for x in [-2.8, 2.8]: m.k(Vector3(0.08, 0.7, 0.08), Vector3(x, 0.35, 0))
		"aeste": for i in 16: var a := i * 1.3; m.dreh([[0.03, 0.0], [0.02, 0.6]], Vector3(-2.7 + i * 0.36, 0.05, sin(a) * 0.35), 5, G if i % 3 == 0 else Moebel.HOLZ, Color(1.15, 1.08, 0.9) if i % 3 == 0 else Color(0.7, 0.58, 0.45), Vector3(PI / 2, a, 0))
		"beil":
			# hängt an y = 4,1 und dreht um diese Achse
			m.t0 = Transform3D(Basis(), Vector3(0, -4.1, 0)); m.k(Vector3(0.09, 3.0, 0.09), Vector3(0, 2.6, 0), Vector3.ZERO, E); m.dreh([[0.0, -0.03], [0.75, -0.012], [0.80, 0.0], [0.75, 0.012], [0.0, 0.03]], Vector3(0, 1.1, 0), 18, E, Color(1.5, 1.55, 1.7), Vector3(PI / 2, 0, 0)); m.k(Vector3(0.4, 0.3, 0.2), Vector3(0, 1.75, 0), Vector3.ZERO, E)
		"fass": m.dreh([[0.0, -0.55], [0.42, -0.55], [0.55, 0.0], [0.42, 0.55], [0.0, 0.55]], Vector3.ZERO, 14, Moebel.HOLZ, Color(0.86, 0.64, 0.46), Vector3(PI / 2, 0, 0)); for z in [-0.35, 0.35]: m.dreh([[0.50, -0.04], [0.50, 0.04]], Vector3(0, 0, z), 14, E, W, Vector3(PI / 2, 0, 0))
		"klang":
			m.hell = 1.6; for i in 5: var a := i * 1.26; var hh := 1.7 if i == 0 else 0.9; m.dreh([[0.13, -0.1], [0.16, 0.2], [0.13, hh * 0.75], [0.0, hh]], Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 0.22), 6, G, Color(0.45, 0.95, 1.0), Vector3(sin(a), 0, -cos(a)) * (0.0 if i == 0 else 0.5), false)
		"morchel": m.dreh([[0.25, 0.0], [0.18, 0.4], [0.16, 0.6]], Vector3.ZERO, 9, G, Color(1.0, 0.95, 0.85)); m.hell = 0.8; m.dreh([[0.1, 0.45], [0.55, 0.55], [0.62, 0.8], [0.4, 1.15], [0.0, 1.25]], Vector3.ZERO, 12, G, Color(1.0, 0.45, 0.30)); m.hell = 1.4; for i in 7: var a := i * 0.9; m.dreh([[0.0, 0.0], [0.09, 0.02], [0.0, 0.06]], Vector3(cos(a) * 0.5, 0.95 - 0.12 * (i % 2), sin(a) * 0.5), 6, G, Color(1.0, 0.95, 0.6))
		"wurzel": for i in 8: var a := i * TAU / 8; m.rohr([Vector3(cos(a) * 1.1, -0.1, sin(a) * 1.1), Vector3(cos(a) * 1.0, 0.5, sin(a) * 1.0), Vector3(cos(a + 0.3) * 0.5, 0.95, sin(a + 0.3) * 0.5), Vector3(cos(a + 0.8) * 0.35, 0.7, sin(a + 0.8) * 0.35)], 0.09, 0.02, Moebel.LEHM, Color(0.62, 0.72, 0.38), 5)
		"hand": for i in 6: var a := i * TAU / 6; var p := Vector3(cos(a), 0, sin(a)) * 0.85; m.rohr([p, p * 0.9 + Vector3(0, 0.6, 0)], 0.05, 0.04, G, Color(1.15, 1.08, 0.9), 5); for e in 4: m.rohr([p * 0.9 + Vector3(0, 0.6, 0), p * 0.75 + Vector3(sin(a) * (e - 1.5) * 0.09, 0.8, -cos(a) * (e - 1.5) * 0.09), p * 0.55 + Vector3(sin(a) * (e - 1.5) * 0.1, 0.78, -cos(a) * (e - 1.5) * 0.1)], 0.02, 0.012, G, Color(1.15, 1.08, 0.9), 4)
		"pfuetze": m.hell = 0.5; m.dreh([[1.7, 0.0], [1.45, 0.035], [0.0, 0.05]], Vector3.ZERO, 18, G, Color(1.0, 0.62, 0.10))
		"blase": for q in [Vector3(0, 0.4, 0), Vector3(0.6, 0.42, 0.3), Vector3(-0.4, 0.42, 0.5)]: m.dreh([[0.34, 0.0], [0.30, 0.14], [0.17, 0.27], [0.0, 0.32]], q, 10, G, Color(0.55, 0.50, 0.26))
		"bluete": m.rohr([Vector3.ZERO, Vector3(0.1, 0.5, 0), Vector3(0, 0.9, 0)], 0.07, 0.05, G, Color(0.4, 0.8, 0.35), 6); m.hell = 0.7; for i in 6: var a := i * TAU / 6; m.dreh([[0.0, 0.0], [0.13, 0.2], [0.09, 0.45], [0.0, 0.6]], Vector3(0, 0.85, 0), 6, G, Color(0.72, 0.95, 0.25), Vector3(0.95 * sin(a), 0, -0.95 * cos(a)))
		"ventil": m.dreh([[0.55, 0.0], [0.55, 0.06], [0.0, 0.06]], Vector3.ZERO, 14, E); for i in 5: m.k(Vector3(0.9 - 0.12 * absf(i - 2), 0.03, 0.06), Vector3(0, 0.075, -0.36 + i * 0.18), Vector3.ZERO, E, Color(0.4, 0.35, 0.33), 0.0)
		"platte": m.k(Vector3(1.5, 0.12, 1.5), Vector3(0, 0.02, 0), Vector3.ZERO, Moebel.PLATTEN, Color(1.05, 0.92, 0.80), 0.04)
		"eisen":
			m.dreh([[0.5, 0.0], [0.5, 0.05], [0.42, 0.05], [0.42, 0.0]], Vector3.ZERO, 14, E, Color(1.1, 0.85, 0.7), Vector3.ZERO, false); for i in 14: var a := i * TAU / 14; m.dreh([[0.045, 0.0], [0.0, 0.2]], Vector3(cos(a) * 0.46, 0.04, sin(a) * 0.46), 4, E, W, Vector3(0, 0, 0)); m.dreh([[0.2, 0.0], [0.2, 0.05], [0.0, 0.06]], Vector3.ZERO, 10, E)
	_netze[f] = m.netz(KerkerStil.stoff()); return _netze[f]
func _sag() -> void: if not gesagt: gesagt = true; S.sag(MELD[art])
func _weh(p: Vector3, f := 1.0, wirk := "") -> void: h.held.schaden(schad * f, p, wirk)
func _fern(p: Vector3) -> float: return Vector2(p.x - h.held.position.x, p.z - h.held.position.z).length()
func _wecke(p: Vector3, weit: float) -> void: for w in h.wesen: if w.lebt() and not w.boss() and w.st == "ruhe" and w.position.distance_to(p) < weit: w.st = "jagd"; w.zorn = 14.0

func schritt(dt: float) -> void:
	var hd = h.held; var p: Vector3 = hd.position; t += dt; brems = 0.0; _kurz -= dt; var rolle: bool = hd.st == "rolle"
	if p.y < Kerker.Y - 0.25 and k.stil.s.has("becken"):
		brems = 0.45 if k.stil.s.becken[0] == "schlamm" else 0.22; if alt != Vector3.INF and p.distance_to(alt) > dt * 2.0 and _kurz <= 0.0: _kurz = 0.42; h.fx("platsch", Vector3(p.x, Kerker.Y - 0.1, p.z)); Ton.schritt("wasser", false)
		if art == "blasen": _sag()
	call("_" + art, dt, p, rolle)
	haft = maxf(0.0, haft - dt); if haft > 0.0: brems = maxf(brems, 0.85)
	# Bremsen: ein Teil des letzten Wegs wird zurückgenommen, Rollen kommt immer frei
	if brems > 0.0 and alt != Vector3.INF and alt.distance_to(hd.position) < 1.5 and not rolle: var z: Vector3 = k.schieb(hd.position.lerp(Vector3(alt.x, hd.position.y, alt.z), brems), 0.35); hd.position = Vector3(z.x, k.boden(z.x, z.z), z.z)
	alt = hd.position
func hieb(p: Vector3) -> void:
	for x in l:
		if x.p.distance_to(p) > 2.6: continue
		if art == "klang" and x.t <= 0.0: x.t = 9.0; _klingt(x)
		elif art == "stinkmorchel" and x.s == 0: x.s = 1; x.t = 0.35
		elif art == "fangeisen" and x.s == 0: x.s = 1; x.t = 20.0; x.n.scale = Vector3(0.5, 1.6, 1.0); Ton.bei("klirr", x.p, 0.8)
		elif art == "alarm" and x.s == 0: x.s = 1; x.n.visible = false; Ton.bei("klirr", x.p, 0.3); S.sag("Durchgeschnitten. Ganz leise.")

func _quer(x: Dictionary, p: Vector3) -> bool: var a: float = p.x - x.p.x if x.quer else p.z - x.p.z; var b: float = p.z - x.p.z if x.quer else p.x - x.p.x; return absf(a) < 0.45 and absf(b) < 3.0
func _alarm(_dt: float, p: Vector3, rolle: bool) -> void:
	for x in l: if x.s == 0 and _quer(x, p) and not rolle: x.s = 1; x.n.visible = false; Ton.spiel("glocke_dorf", 0.35, 0.9); _sag(); _wecke(p, 26.0)
func _knacken(_dt: float, p: Vector3, rolle: bool) -> void:
	for x in l: if x.s == 0 and _quer(x, p) and not rolle: x.s = 1; x.n.scale.y = 0.35; Ton.spiel("ast", 1.0); _sag(); _wecke(p, 24.0)
func _pendel(dt: float, p: Vector3, _r: bool) -> void:
	for x in l:
		x.t += dt; if _fern(x.p) > 40.0: continue
		var w: float = sin(x.t * 2.1) * 0.78; x.n.position.y = Kerker.Y + 4.1; x.n.rotation = Vector3(0, PI / 2 if x.quer else 0.0, w); var q: Vector3 = x.p + (Vector3(0, 0, -1) if x.quer else Vector3(1, 0, 0)) * sin(w) * 3.0
		if _fern(q) < 0.85 and x.s == 0: x.s = 1; _weh(q, 1.2); Ton.spiel("swing", 1.0, -0.4); _sag()
		elif _fern(q) > 1.6: x.s = 0
func _rollfass(dt: float, _p: Vector3, _r: bool) -> void:
	for x in l:
		x.t = fmod(x.t + dt, 6.0); var a: Vector3 = Vector3(1, 0, 0) if x.quer else Vector3(0, 0, 1); var s: Vector3 = Vector3(0, 0, x.bahn) if x.quer else Vector3(x.bahn, 0, 0); var u: float = -7.5 + x.t * 4.2; x.n.visible = u < 7.5; if not x.n.visible: x.s = 0; continue
		var q: Vector3 = x.p + a * u + s; if k.wand(q + Vector3(0, 1, 0)): x.n.visible = false; continue
		x.n.position = q + Vector3(0, 0.55, 0); x.n.basis = Basis(Vector3.UP, 0.0 if x.quer else -PI / 2) * Basis(Vector3.BACK, -u / 0.55)
		if _fern(q) < 1.0 and x.s == 0: x.s = 1; _weh(q); Ton.spiel("holzstoss", 1.0); _sag()
		if _fern(q) < 14 and int(x.t * 2.0) != int((x.t - dt) * 2.0): Ton.bei("roll", q, 0.35, -0.3)
# Griff aus dem Boden: warnt kurz, hält dann fest
func _griff(dt: float, wirk: float) -> void:
	for x in l:
		x.t -= dt; var d := _fern(x.p); var ziel := -1.1
		match x.s:
			0: if d < 1.3 and x.t <= 0.0: x.s = 1; x.t = 0.45; Ton.bei("ast", x.p, 0.7, -0.3); h.fx("staub", x.p)
			1: ziel = -0.75; if x.t <= 0.0: x.s = 2; x.t = 1.1; if d < 1.35: haft = 0.9; _weh(x.p, wirk); _sag()
			2: ziel = 0.0; if x.t <= 0.0: x.s = 0; x.t = 5.0
		if d < 40.0: x.n.position.y = move_toward(x.n.position.y, x.p.y + ziel, dt * 7.0)
func _wurzelgriff(dt: float, _p: Vector3, _r: bool) -> void: _griff(dt, 0.7)
func _haende(dt: float, _p: Vector3, _r: bool) -> void: _griff(dt, 0.8)
func _honig(_dt: float, _p: Vector3, _r: bool) -> void:
	for x in l: if _fern(x.p) < 1.6: brems = maxf(brems, 0.55); _sag(); if _kurz <= 0.0: _kurz = 0.8; Ton.spiel("platsch", 0.25, -0.5)
func _blasen(dt: float, _p: Vector3, _r: bool) -> void:
	# Faulgasblasen blähen sich auf und platzen
	for x in l:
		x.t = fmod(x.t + dt, 4.6); if _fern(x.p) > 35: continue
		x.n.scale = Vector3.ONE * maxf(0.02, smoothstep(0.6, 3.2, x.t) * (1.35 if x.t > 2.8 else 1.0)) if x.t < 3.4 else Vector3.ONE * 0.02
		if x.t > 3.4 and x.t - dt <= 3.4: h.fx("saft", x.p + Vector3(0, 0.7, 0)); Ton.bei("platsch", x.p, 0.7, -0.4); if _fern(x.p) < 1.9: _weh(x.p, 0.7)
# Taktweise Stöße aus Ventilen und Blüten
func _stoss(dt: float, fxn: String, wirk: String, f: float, farbe: Color, halt := 0.0) -> void:
	for x in l:
		var v: float = x.t; x.t = fmod(x.t + dt, 4.4); var d := _fern(x.p); if d > 35: continue
		if x.t > 2.2 and v <= 2.2: Ton.bei("woosh_feuer" if wirk == "brand" else "eis" if halt > 0 else "pflanze_tod", x.p, 0.35, 0.3)
		x.n.position.y = x.p.y + (0.03 * sin(t * 60.0) if x.t > 2.2 and x.t < 3.0 else 0.0)
		if x.t > 3.0:
			if v <= 3.0: x.s = 0; h.glanz.glueh(x.p + Vector3(0, 1.0, 0), farbe, 3.0, 0.9); 
			if int(x.t * 6.0) != int(v * 6.0): h.fx(fxn, x.p + Vector3(0, 0.3 + (x.t - 3.0) * 1.2, 0))
			if d < 1.35 and x.s == 0: x.s = 1; _weh(x.p, f, wirk); haft = maxf(haft, halt); _sag()
func _feuerstoss(dt: float, _p: Vector3, _r: bool) -> void: _stoss(dt, "feuer", "brand", 0.9, Color(1.0, 0.45, 0.12))
func _kaltstoss(dt: float, _p: Vector3, _r: bool) -> void: _stoss(dt, "seele", "", 0.8, Color(0.4, 0.7, 1.0), 0.7)
func _giftwolke(dt: float, _p: Vector3, _r: bool) -> void: _stoss(dt, "saft", "", 0.8, Color(0.6, 1.0, 0.25))
func _stinkmorchel(dt: float, _p: Vector3, _r: bool) -> void:
	for x in l:
		x.t -= dt; var d := _fern(x.p)
		match x.s:
			0: if d < 2.0 and x.t <= 0.0: x.s = 1; x.t = 0.8; _sag(); Ton.bei("frosch", x.p, 0.8, -0.4)
			1:
				x.n.scale = Vector3.ONE * (1.0 + 0.5 * (0.8 - x.t) + 0.05 * sin(t * 40.0))
				if x.t <= 0.0:
					x.s = 2; x.t = 14.0; x.n.scale = Vector3.ONE * 0.35; for i in 3: h.fx(["saft", "staub", "heil"][i], x.p + Vector3(0, 0.8, 0))
					h.glanz.glueh(x.p + Vector3(0, 1, 0), Color(1.0, 0.5, 0.3), 4.0, 0.6); Ton.bei("boom", x.p, 0.6, 0.6); if d < 2.7: _weh(x.p)
					for w in h.wesen.duplicate(): if w.lebt() and w.position.distance_to(x.p) < 3.2: w.treffer(schad * 2.0, x.p, false)
			2: x.n.scale = Vector3.ONE * lerpf(1.0, 0.35, clampf(x.t / 14.0, 0, 1)); if x.t <= 0.0: x.s = 0
# Fallendes aus der Decke: Staub und Schatten warnen
var _falln: Array[MeshInstance3D] = []
func _sturz(dt: float, eis: bool) -> void:
	for x in l:
		x.t -= dt; var d := _fern(x.p)
		match x.s:
			0: if d < 2.6 and x.t <= 0.0: x.s = 1; x.t = 0.85; x["z"] = h.held.position; _sag(); Ton.bei("steinschlag" if not eis else "eis", x.p, 0.6); h.fx("staub", x.z + Vector3(0, 3.6, 0)); if not x.has("n"): x["n"] = _brocken(eis)
			1:
				x.n.visible = true; x.n.position = x.z + Vector3(sin(t * 50.0) * 0.03, 4.0, 0) if x.t > 0.3 else x.z + Vector3(0, 4.0 * maxf(0.0, x.t / 0.3), 0)
				if x.t <= 0.0: x.s = 2; x.t = 9.0; x.n.visible = false; h.fx("staub", x.z + Vector3(0, 0.4, 0)); h.fx("splitter" if not eis else "platsch", x.z + Vector3(0, 0.5, 0)); Ton.bei("stein_zerfall" if not eis else "klirr", x.z, 0.8); if _fern(x.z) < 1.25: _weh(x.z, 1.2)
			2: if x.t <= 0.0: x.s = 0
func _brocken(eis: bool) -> MeshInstance3D:
	var key := "zapf" if eis else "stein"
	if not _netze.has(key):
		var m := Moebel.new(); m.ao = false
		if eis: m.dreh([[0.0, 0.0], [0.12, 0.6], [0.26, 1.5], [0.0, 1.6]], Vector3.ZERO, 7, Moebel.GLATT, Color(0.75, 0.98, 1.2))
		else: m.dreh([[0.0, 0.0], [0.42, 0.2], [0.5, 0.55], [0.25, 0.85], [0.0, 0.9]], Vector3.ZERO, 7, Moebel.LEHM, Color(0.95, 0.88, 0.8), Vector3(0.2, 0, 0.1), false)
		_netze[key] = m.netz(KerkerStil.stoff())
	return _lose(_netze[key])
func _lose(ms: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = ms; n.material_override = KerkerStil.stoff(); n.visible = false; k.add_child(n); return n
func _steinschlag(dt: float, _p: Vector3, _r: bool) -> void: _sturz(dt, false)
func _eiszapfen(dt: float, _p: Vector3, _r: bool) -> void: _sturz(dt, true)
func _fangeisen(dt: float, _p: Vector3, _r: bool) -> void:
	for x in l:
		if x.s == 0 and _fern(x.p) < 0.55: x.s = 1; x.t = 20.0; x.n.scale = Vector3(0.5, 1.6, 1.0); haft = 1.1; _weh(x.p); Ton.spiel("klirr", 1.0, -0.2); _sag()
		elif x.s == 1: x.t -= dt; if x.t <= 0.0 and _fern(x.p) > 6.0: x.s = 0; x.n.scale = Vector3.ONE
func _pfeilplatte(dt: float, p: Vector3, _r: bool) -> void:
	for x in l:
		x.t -= dt; var d := _fern(x.p); x.n.position.y = move_toward(x.n.position.y, x.p.y - (0.07 if x.s == 1 else 0.0), dt * 0.5)
		if x.s == 0 and d < 0.85: x.s = 1; x.t = 0.45; Ton.spiel("ui", 0.8, -0.5); _sag()
		elif x.s == 1 and x.t <= 0.0:
			x.s = 2; x.t = 7.0; Ton.spiel("bogen", 0.9)
			for i in 3:
				var a := t * 3.0 + i * 0.35; var v := Vector3(sin(a), 0, cos(a)); var o := 0.0
				while o < 9.0 and not k.wand(p + v * (o + 0.5) + Vector3(0, 1.2, 0)): o += 0.5
				var n := Node3D.new(); var m := MeshInstance3D.new(); m.mesh = h.zauber.pfeilmesh; m.scale = Vector3.ONE * 1.25; m.rotation.x = -PI / 2; n.add_child(m); k.add_child(n); n.position = p + v * o + Vector3(0, 1.2, 0); n.look_at_from_position(n.position, n.position + v); flug.append({"n": n, "v": -v * 15.0, "t": 0.0, "f": 0.6})
		elif x.s == 2 and x.t <= 0.0 and d > 2.0: x.s = 0
	_fliegt(dt)
# Pfeile und Bücher: fliegen gerade, treffen einmal
var flug := []
func _fliegt(dt: float) -> void:
	for f in flug.duplicate():
		f.t += dt; f.n.position += f.v * dt; if f.has("dreh"): f.n.rotation += Vector3(5, 7, 0) * dt
		if f.t > 0.12 and _fern(f.n.position) < 0.55: _weh(f.n.position, f.f); f.t = 9.0
		if f.t > 1.6 or (f.t > 0.12 and k.wand(f.n.position)): f.n.queue_free(); flug.erase(f)
func _bissbuch(dt: float, p: Vector3, _r: bool) -> void:
	# ein Buch springt aus dem nächsten Regal
	for x in l:
		x.t -= dt; if _fern(x.p) > 2.6 or x.t > 0.0: continue
		x.t = 7.0; _sag(); Ton.spiel("schritte_hinter" if r.randf() < 0.2 else "ui", 0.8, -0.6); var b := 99.0; var v := Vector3.ZERO
		for i in 12:
			var a := i * TAU / 12; var w := Vector3(sin(a), 0, cos(a)); var o := 1.5
			while o < 9.0 and not k.wand(p + w * (o + 0.5) + Vector3(0, 1.4, 0)): o += 0.5
			if o < b: b = o; v = w
		if not _netze.has("buch"):
			var m := Moebel.new(); m.ao = false
			for z in [-1, 1]: m.k(Vector3(0.36, 0.05, 0.5), Vector3(z * 0.17, 0, 0), Vector3(0, 0, z * 0.5), Moebel.LEINEN, Color(0.8, 0.25, 0.22)); m.k(Vector3(0.32, 0.06, 0.45), Vector3(z * 0.165, 0.05, 0), Vector3(0, 0, z * 0.5), Moebel.GLATT, Color(1.15, 1.08, 0.9))
			_netze["buch"] = m.netz(KerkerStil.stoff())
		var n := _lose(_netze["buch"]); n.visible = true; n.position = p + v * b + Vector3(0, 1.5, 0); flug.append({"n": n, "v": (p + Vector3(0, 1.0, 0) - n.position).normalized() * 8.0, "t": 0.0, "f": 0.6, "dreh": 1})
	_fliegt(dt)
func _stroemung(dt: float, p: Vector3, _r: bool) -> void:
	# In den Rinnen der Gänge zieht das Wasser
	var i := int(floor(p.x / C)); var j := int(floor(p.z / C)); if not k.tiefe.has(Vector2i(i, j)) or k.zelle[j * Kerker.N + i] > 0: return
	var quer: bool = (j - 1) % 11 == 5; var v := (Vector3(1, 0, 0) if quer else Vector3(0, 0, 1)) * (1.0 if ((i / 11 if quer else j / 11) + 1) % 2 else -1.0)
	var z: Vector3 = k.schieb(p + v * 1.7 * dt, 0.35); h.held.position = Vector3(z.x, k.boden(z.x, z.z), z.z); _sag()
func _klang(dt: float, _p: Vector3, _r: bool) -> void:
	for x in l:
		if x.t > 0.0: x.t -= dt; x.n.scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 45.0) * maxf(0.0, x.t - 7.5)); if x.t <= 0.0: h.fx("seele", x.p + Vector3(0, 1, 0))
		if not gesagt and _fern(x.p) < 4.0: _sag()
func _klingt(x: Dictionary) -> void:
	# angeschlagener Kristall: Klangwelle trifft alle Gegner ringsum
	Ton.bei("bell", x.p, 1.0, 0.6); h.glanz.glueh(x.p + Vector3(0, 1.2, 0), Color(0.45, 0.95, 1.0), 6.0, 0.9); h.fx("seele", x.p + Vector3(0, 1.0, 0)); h.held.wackel = 0.3
	for w in h.wesen.duplicate(): if w.lebt() and w.position.distance_to(x.p) < 7.5: w.treffer(schad * 3.0, x.p, true); h.fx("funken", w.position + Vector3(0, 1.0, 0))
func _winterhauch(dt: float, p: Vector3, _r: bool) -> void:
	# alle 18 Sekunden fegt Kälte durch die Hallen; nur im Schein einer Lampe bleibt man warm
	var n: int = k.zelle[clampi(int(p.z / C), 0, Kerker.N - 1) * Kerker.N + clampi(int(p.x / C), 0, Kerker.N - 1)]; if n < 2 or n > 6: t = minf(t, 12.0); return
	var v := t - dt; if t >= 14.0 and v < 14.0: _sag(); Ton.spiel("wind", 0.8, 0.4)
	if t < 18.0:
		if t > 14.0 and int(t * 5.0) != int(v * 5.0): h.fx("seele", p + Vector3(r.randf_range(-3, 3), 1.6, r.randf_range(-3, 3)))
		return
	t = 0.0; Ton.spiel("eis", 1.0); var warm := false; for f in k.fackeln: warm = warm or _fern(f) < 4.6
	if warm: S.sag("Das Licht hält die Kälte fern.")
	else: _weh(p, 1.0); haft = 0.8
