class_name Raumbau extends RefCounted
# Plan eines Innenraums: Grundriss, Wände, Dach, Möbelstellplätze. Rechnet nur; das Netz baut Innen daraus in kleinen Schritten.
# Örtlich: x quer, z tief, die Haustür liegt in der Südwand (z = +t/2), y = 0 ist der Boden.
const D := Moebel.DIELEN
var typ := ""
var r := RandomNumberGenerator.new()
var b := 8.0                 # Breite
var t := 6.5                 # Tiefe
var h := 2.8                 # Wandhöhe
var rund := false
var dach := "stuhl"          # stuhl, balken, kegel
var first := true            # First längs x?
var wb := Moebel.PUTZ
var wf := Color(0.98, 0.94, 0.86)
var bb := Moebel.DIELEN
var bf := Color(0.80, 0.75, 0.69)
var ton := "mittel"
var fach := true             # Fachwerk an den Wänden
var verfall := false
var reich := false
var stuecke := []            # [Name, Ton, Spielart, Lage]
var waende := []             # {o, d, l, n, h, loch: [[u0, u1, v0, v1, art]], innen}
var boxen := []              # Hindernisse [x, z, hb, ht, cos, sin]
var belegt: Array[Rect2] = []
var frei_: Array[Rect2] = []   # muss frei bleiben (Türen, Vorderseiten)
var haengt := []             # [Wand, u0, u1] schon behängt
var tueren := []             # Durchgänge [Mitte, Achse, Breite]
var aussen := []             # Außenwände für Fenster
var plaetze := []            # {p, yaw, art, b}
var dinge := []              # {p, was, txt, ...}
var fenster := []            # {p, n, b, y0, y1}
var feuer := []              # Orte der Feuer
var extra := []              # Weltmodelle [Name, Lage]
var start := Vector3.ZERO
var geheim := {}             # wackliges Regal
var sperr: PackedByteArray
var nx := 0
var nz := 0
var tischort := Vector3.ZERO  # letzter Tisch, für Zettel darauf
var fehlt := []              # was keinen Platz fand (für die Prüfung)

func _init(art: String, saat: int, zone: String, tot := false) -> void:
	typ = art; r.seed = saat; verfall = tot
	ton = ["mittel", "hell", "dunkel", "rot"][r.randi() % 4]
	match zone:
		"B": wf = Color(1.0, 0.95, 0.84); if r.randf() < 0.4: wf = Color(0.96, 0.90, 0.92)
		"S": wb = Moebel.BRUCH; wf = Color(0.96, 0.94, 0.92); fach = false; ton = ["dunkel", "grau", "mittel"][r.randi() % 3]
		"D": wb = [Moebel.PUTZ, Moebel.BRUCH][r.randi() % 2]; wf = Color(0.84, 0.86, 0.88); ton = ["dunkel", "grau"][r.randi() % 2]
	if verfall: ton = "grau"; wf = Color(0.78, 0.80, 0.80); bf = Color(0.66, 0.66, 0.65)
	call("_p_" + art); var f_ := fehlt.duplicate(); _fuelle(); fehlt = f_; _raster()

# ── Grundriss ──
func mass(bb_: float, tt: float, hh: float) -> void: b = bb_; t = tt; h = hh
func ecken(p: Array) -> void:
	# Umriss im Uhrzeigersinn von oben gesehen (x rechts, z nach unten): Innenseite liegt rechts der Laufrichtung
	for i in p.size():
		var o: Vector2 = p[i]; var e: Vector2 = p[(i + 1) % p.size()]; var v := e - o; var w := {"o": o, "d": v.normalized(), "l": v.length(), "n": Vector2(-v.y, v.x).normalized(), "h": h, "loch": [], "innen": false}; waende.append(w); aussen.append(w)
func huelle() -> void: var x := b * 0.5; var z := t * 0.5; ecken([Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-x, z)])
func ring() -> void:
	rund = true; t = b; var n := 20
	for i in n:
		var a := (i - 0.5) * TAU / n + PI / 2; var e := a + TAU / n; var o := Vector2(cos(a), sin(a)) * b * 0.5; var q := Vector2(cos(e), sin(e)) * b * 0.5; var v := q - o; var w := {"o": o, "d": v.normalized(), "l": v.length(), "n": -((o + q) * 0.5).normalized(), "h": h, "loch": [], "innen": false}; waende.append(w); aussen.append(w)
func haustuer(x := 0.0) -> void:
	var w: Dictionary = aussen[0]
	if rund: x = 0.0
	else: for q in aussen: if q.n.y < -0.9 and absf(q.o.y - t * 0.5) < 0.01 and x < q.o.x and x > q.o.x - q.l: w = q
	var u: float = w.l * 0.5 if rund else w.o.x - x; var hb := 0.62 if not reich else 0.85; var hh := 2.15 if not reich else 2.7
	w.loch.append([u - hb, u + hb, 0.0, hh, "tuer"]); var z: float = (w.o + w.d * u).y; start = Vector3(x, 0, z - 1.15); frei_.append(Rect2(x - 1.1, z - 2.4, 2.2, 2.6)); dinge.append({"p": Vector3(x, 0, z - 0.1), "was": "tuer", "txt": "Hinausgehen", "r": 0.5})
func fenster_an(i: int, u: float, bb_ := 0.95, y0 := 0.95, y1 := 2.05) -> void:
	var w: Dictionary = aussen[i]
	for q in w.loch: if u + bb_ * 0.5 > q[0] - 0.25 and u - bb_ * 0.5 < q[1] + 0.25: return
	if u < bb_ * 0.5 + 0.2 or u > w.l - bb_ * 0.5 - 0.2: return
	for q in tueren:
		var m: Vector2 = w.o + w.d * u; if absf((q[0] - m).dot(w.d)) < bb_ and absf((q[0] - m).dot(w.n)) < 0.5: return
	for q in waende: if q.innen: var m: Vector2 = w.o + w.d * u; if q.get("quer", false) and absf((q.o - m).dot(w.d)) < bb_ * 0.5 + 0.2 and minf(absf((q.o - m).dot(w.n)), absf((q.o + q.d * q.l - m).dot(w.n))) < 0.3: return
	w.loch.append([u - bb_ * 0.5, u + bb_ * 0.5, y0, y1, "fenster"]); var p: Vector2 = w.o + w.d * u; fenster.append({"p": Vector3(p.x, (y0 + y1) * 0.5, p.y), "n": w.n, "b": bb_, "y0": y0, "y1": y1})
# Zwischenwand: achse "x" läuft längs x bei z = lage, von..bis; Durchgänge an den Stellen in tl
func trenn(achse: String, lage: float, von: float, bis: float, tl: Array, br := 1.3, hoch := -1.0) -> void:
	var hh := hoch if hoch > 0.0 else hoehe_max(); var dk := 0.12; var l := bis - von; var x := achse == "x"; var th := minf(2.15, hh - 0.1)
	for s in [-1.0, 1.0]:
		var o := Vector2(von, lage + s * dk) if x else Vector2(lage + s * dk, von); var d := Vector2(1, 0) if x else Vector2(0, 1); var w := {"o": o, "d": d, "l": l, "n": Vector2(0, s) if x else Vector2(s, 0), "h": hh, "loch": [], "innen": true, "quer": true}
		for m in tl: w.loch.append([m - von - br * 0.5, m - von + br * 0.5, 0.0, th, "gang"])
		waende.append(w)
	var a := von
	for m in tl + [bis + br * 0.5]:
		var e: float = m - br * 0.5
		if e > a + 0.02: _box((a + e) * 0.5 if x else lage, lage if x else (a + e) * 0.5, (e - a) * 0.5 if x else dk, dk if x else (e - a) * 0.5); belegt.append(Rect2(Vector2(a, lage - dk) if x else Vector2(lage - dk, a), Vector2(e - a, dk * 2) if x else Vector2(dk * 2, e - a)))
		a = e + br
	for m in tl:
		var c := Vector2(m, lage) if x else Vector2(lage, m); tueren.append([c, achse, br, th]); frei_.append(Rect2(c - Vector2(br * 0.5, 1.25), Vector2(br, 2.5)) if x else Rect2(c - Vector2(1.25, br * 0.5), Vector2(2.5, br)))
func _box(x: float, z: float, hb: float, ht: float, yaw := 0.0) -> void: boxen.append([x, z, hb, ht, cos(yaw), sin(yaw)])
# höchster Punkt über einer Stelle
func decke(x: float, z: float) -> float:
	if dach == "balken": return h
	if dach == "kegel": return h + (b * 0.5 - Vector2(x, z).length()) * 0.85
	return h + ((t * 0.5 - absf(z)) if first else (b * 0.5 - absf(x))) * 0.78
func hoehe_max() -> float: return h if dach == "balken" else h + (t if first else b) * 0.5 * 0.78
# Wandstück eines Zimmers als Stellfläche
func seite(o: Vector2, e: Vector2, n: Vector2) -> Dictionary: var v := e - o; return {"o": o, "d": v.normalized(), "l": v.length(), "n": n, "yaw": atan2(n.x, n.y)}
var raeume := []             # alle Zimmer mit Fläche, für das Auffüllen
func zimmer(x0: float, z0: float, x1: float, z1: float) -> Dictionary:
	raeume.append([x0, z0, x1, z1, null]); raeume[-1][4] = _zimmer(x0, z0, x1, z1); return raeume[-1][4]
func _zimmer(x0: float, z0: float, x1: float, z1: float) -> Dictionary:
	return {"n": seite(Vector2(x0, z0), Vector2(x1, z0), Vector2(0, 1)), "s": seite(Vector2(x0, z1), Vector2(x1, z1), Vector2(0, -1)), "w": seite(Vector2(x0, z0), Vector2(x0, z1), Vector2(1, 0)), "o": seite(Vector2(x1, z0), Vector2(x1, z1), Vector2(-1, 0)), "m": Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)}
func bogen(w: float) -> Dictionary: var n := -Vector2(cos(w), sin(w)); var d := Vector2(n.y, -n.x); var m := -n * b * 0.5; return {"o": m - d * 1.4, "d": d, "l": 2.8, "n": n, "yaw": atan2(n.x, n.y), "bogen": true}

# ── Möbel stellen ──
func _rechteck(p: Vector2, yaw: float, hb: float, z0: float, z1: float) -> Rect2:
	var a := Vector2(cos(yaw), -sin(yaw)); var n := Vector2(sin(yaw), cos(yaw)); var q := Rect2(p + a * hb + n * z0, Vector2.ZERO)
	for v in [p - a * hb + n * z0, p + a * hb + n * z1, p - a * hb + n * z1]: q = q.expand(v)
	return q
func _drin(q: Rect2) -> bool:
	if rund:
		for v in [q.position, q.end, Vector2(q.position.x, q.end.y), Vector2(q.end.x, q.position.y)]: if v.length() > b * 0.5 + 0.25: return false
		return true
	return q.position.x > -b * 0.5 - 0.06 and q.position.y > -t * 0.5 - 0.06 and q.end.x < b * 0.5 + 0.06 and q.end.y < t * 0.5 + 0.06
# liegt ein Punkt außerhalb des Raums oder in einem Klotz (fehlende Ecke)?
func innen_fern(p: Vector2) -> bool:
	if not _drin(Rect2(p - Vector2.ONE * 0.4, Vector2.ONE * 0.8)): return true
	for q in boxen: if q.size() > 6 and absf(p.x - q[0]) < q[2] and absf(p.y - q[1]) < q[3]: return true
	return false
func _geht(voll: Rect2, vorn: Rect2) -> bool:
	if not _drin(voll): return false
	for q in belegt: if q.intersects(voll) or q.intersects(vorn): return false
	for q in frei_: if q.intersects(voll): return false
	return true
func leg(name: String, p: Vector3, yaw := 0.0, spiel := -1, g := 1.0) -> void: stuecke.append([name, ton, r.randi() % 3 if spiel < 0 else spiel, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * g), p)])
# Stück mit dem Rücken an die Wand; u = Stelle längs der Wand oder -1 (irgendwo)
func an(s: Dictionary, name: String, u := -1.0, vor := 0.65) -> Dictionary:
	var m: Array = Moebelmasse.M[name]; var hb: float = m[0]; var tf: float = m[1]; var hoch: bool = m[2] > 1.05; var hang: bool = m[3] == 0 and m[2] > 1.5; var rand := hb + 0.05; var l := []
	if s.l < rand * 2: fehlt.append(name); return {}
	if u >= 0.0: for i in 9: l.append(clampf(u + [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.2, -1.2][i], rand, s.l - rand))
	var k := maxi(1, int((s.l - rand * 2) / 0.28)); var v := r.randi() % (k + 1); var w := 1 + r.randi() % 2 * (k if k % 2 == 0 else 0)
	if u < 0.0 or not s.has("bogen"): for i in k + 1: l.append(lerpf(rand, s.l - rand, float((v + i * w) % (k + 1)) / k))
	var ab := 0.0 if not s.has("bogen") else b * 0.5 - sqrt(maxf(0.1, b * b * 0.25 - hb * hb)) + 0.03
	for q in l:
		var p: Vector2 = s.o + s.d * q + s.n * (0.02 + ab); var weg := false
		if hoch or hang:
			for f in fenster: if absf((Vector2(f.p.x, f.p.z) - p).dot(s.d)) < f.b * 0.5 + hb + 0.03 and absf((Vector2(f.p.x, f.p.z) - p).dot(s.n)) < 0.4: weg = true; break
			for f in haengt: if absf((f[0] - p).dot(s.d)) < f[1] + hb + 0.05 and absf((f[0] - p).dot(s.n)) < 0.4: weg = true; break
		if weg: continue
		var voll := _rechteck(p, s.yaw, hb + 0.03, 0.0, tf + 0.02)
		if hang:
			var bl := false
			for f in belegt: if f.intersects(voll) and not name in ["wandkerze", "fackel", "bild", "instrument", "schildwand", "kelle", "wandteppich", "banner", "bannerblau"]: bl = true
			for d in tueren: if voll.grow(d[2] * 0.5 + 0.1).has_point(d[0]): bl = true
			if voll.grow(0.75).has_point(Vector2(start.x, start.z + 1.15)): bl = true
			if bl: continue
		elif not _geht(voll, _rechteck(p, s.yaw, hb, tf, tf + vor)): continue
		haengt.append([p, hb]); leg(name, Vector3(p.x, 0, p.y), s.yaw)
		if not hang:
			belegt.append(voll); if vor > 0.0: frei_.append(_rechteck(p, s.yaw, hb * 0.8, tf, tf + vor))
			if m[3] == 1: var c: Vector2 = p + s.n * (tf * 0.5 - 0.2); _box(c.x, c.y, hb, tf * 0.5 + 0.2, s.yaw)
		return {"p": Vector3(p.x, 0, p.y), "yaw": s.yaw, "n": s.n, "d": s.d, "tf": tf, "hb": hb, "vorn": Vector3(p.x + s.n.x * (tf + 0.15), 0, p.y + s.n.y * (tf + 0.15)), "ho": m[2], "u": q}
	fehlt.append(name); return {}
func einer(s: Dictionary, l: Array, u := -1.0) -> Dictionary: return an(s, l[r.randi() % l.size()], u)
# freistehend: Mitte, Drehung
func mitte(name: String, x: float, z: float, yaw := 0.0, zwang := false) -> bool:
	var m: Array = Moebelmasse.M[name]; var n := Vector2(sin(yaw), cos(yaw)); var p: Vector2 = Vector2(x, z) - n * m[1] * 0.5; var voll := _rechteck(p, yaw, m[0], 0.0, m[1])
	if m[2] > 0.05:
		if not zwang and not _geht(voll, voll): fehlt.append(name); return false
		belegt.append(voll); if m[3] == 1: _box(x, z, m[0], m[1] * 0.5, yaw)
	leg(name, Vector3(p.x, 0, p.y), yaw); return true
func ablage(name: String, x: float, y: float, z: float, yaw := 0.0) -> void: leg(name, Vector3(x, y, z) - Vector3(sin(yaw), 0, cos(yaw)) * Moebelmasse.M[name][1] * 0.5, yaw)
# Tisch mit Bänken oder Stühlen; liefert Sitzplätze
func tisch(name: String, x: float, z: float, quer := false, sitz := "bank", zwang := false) -> bool:
	var m: Array = Moebelmasse.M[name]; var yaw := PI / 2 if quer else 0.0; var hb: float = m[0]; var ht: float = m[1] * 0.5; var tief := ht + (0.52 if sitz != "" else 0.05); var a := Vector2(cos(yaw), -sin(yaw)); var n := Vector2(sin(yaw), cos(yaw)); var c := Vector2(x, z); var voll := _rechteck(c, yaw, hb, -tief, tief)
	if not zwang and not _geht(voll, voll.grow(0.3)):
		var gut := false
		for i in range(1, 70):
			var a_ := i * 2.4; var c2 := Vector2(x, z) + Vector2(cos(a_), sin(a_)) * sqrt(float(i)) * 0.27; voll = _rechteck(c2, yaw, hb, -tief, tief); if _geht(voll, voll.grow(0.3 if i < 45 else 0.12)): c = c2; gut = true; break
		if not gut:
			if name == "langtisch": return tisch("tisch", x, z, quer, sitz)
			fehlt.append(name); return false
	x = c.x; z = c.y; tischort = Vector3(x, 0, z); belegt.append(voll); frei_.append(voll.grow(0.55)); mitte_ohne(name, c - n * ht, yaw); _box(x, z, hb, tief - 0.06, yaw)
	if sitz == "": return true
	for s in [-1.0, 1.0]:
		var q: Vector2 = c + n * s * (ht + 0.24); var hin := yaw if s < 0.0 else yaw + PI
		if sitz == "bank":
			var bn := "langbank" if hb > 1.2 else "bank"; mitte_ohne(bn, q - Vector2(sin(hin), cos(hin)) * 0.17, hin)
			if verfall: continue
			for i in ([-0.9, 0.0, 0.9] if hb > 1.2 else [-0.42, 0.42]): plaetze.append({"p": Vector3(q.x + a.x * i, 0.46, q.y + a.y * i), "yaw": hin, "art": "sitz"})
		else:
			for i in ([-0.42, 0.42] if hb < 1.2 else [-1.05, -0.35, 0.35, 1.05] if hb < 1.6 else [-1.6, -0.8, 0.0, 0.8, 1.6]):
				if verfall and r.randf() < 0.6: continue
				var e: Vector2 = q + a * i; mitte_ohne("stuhl", e - Vector2(sin(hin), cos(hin)) * 0.25, hin + r.randf_range(-0.12, 0.12)); plaetze.append({"p": Vector3(e.x, 0.46, e.y), "yaw": hin, "art": "sitz"})
	return true
func mitte_ohne(name: String, p: Vector2, yaw: float) -> void: leg(name, Vector3(p.x, 0, p.y), yaw)
func rundtisch(x: float, z: float) -> bool:
	var voll := Rect2(x - 1.1, z - 1.1, 2.2, 2.2); var c := Vector2(x, z)
	for i in range(1, 60): if not _geht(voll, voll): var a_ := i * 2.4; c = Vector2(x, z) + Vector2(cos(a_), sin(a_)) * sqrt(float(i)) * 0.27; voll = Rect2(c - Vector2.ONE * 1.1, Vector2.ONE * 2.2)
	if not _geht(voll, voll): fehlt.append("rundtisch"); return false
	x = c.x; z = c.y
	belegt.append(voll); mitte_ohne("rundtisch", Vector2(x, z - 0.62), 0.0); _box(x, z, 0.6, 0.6); var w := r.randf() * TAU
	for i in 3: var a := w + i * TAU / 3; var p := Vector2(x + cos(a) * 0.92, z + sin(a) * 0.92); var y := atan2(-cos(a), -sin(a)); mitte_ohne("hocker", p - Vector2(sin(y), cos(y)) * 0.2, y); plaetze.append({"p": Vector3(p.x, 0.46, p.y), "yaw": y, "art": "sitz"})
	return true
func bett(s: Dictionary, name := "bett", u := -1.0) -> Dictionary:
	if verfall and name == "bett": name = "kaputtbett"
	var e := an(s, name, u, 0.0); if e.is_empty(): return e
	# neben dem Bett muss eine Seite frei bleiben
	if not verfall: var y := 0.52 if name != "strohbett" else 0.28; for i in ([0.0] if name != "himmelbett" else [-0.42, 0.42]): plaetze.append({"p": e.p + Vector3(e.n.x, 0, e.n.y) * 0.18 + Vector3(e.d.x, 0, e.d.y) * i + Vector3(0, y, 0), "yaw": e.yaw, "art": "schlaf", "decke": name == "bett" or name == "pritsche"})
	return e
func herdfeuer(s: Dictionary, name := "kamin", u := -1.0) -> Dictionary:
	# Schornstein geht vor Fenster
	var fu: Vector2 = s.o + s.d * (u if u >= 0.0 else s.l * 0.5)
	for f in fenster.duplicate():
		var fp := Vector2(f.p.x, f.p.z); if absf((fp - fu).dot(s.d)) > f.b * 0.5 + Moebelmasse.M[name][0] + 0.1 or absf((fp - fu).dot(s.n)) > 0.4: continue
		fenster.erase(f)
		for w in aussen: w.loch = w.loch.filter(func(q): return q[4] != "fenster" or (w.o + w.d * (q[0] + q[1]) * 0.5).distance_to(fp) > 0.2)
	var e := an(s, name, u if u >= 0.0 else s.l * 0.5, 1.0); if e.is_empty(): return e
	var vo: float = {"kamin": 0.32, "prunkkamin": 0.42, "herd": 0.95, "esse": 0.55}[name]; var hoch: float = {"kamin": 0.35, "prunkkamin": 0.5, "herd": 1.05, "esse": 1.1}[name]; var seit: float = {"herd": -0.42, "esse": -0.3}.get(name, 0.0); var a := Vector3(cos(s.yaw), 0, -sin(s.yaw)); feuer.append({"p": e.p + Vector3(e.n.x, 0, e.n.y) * vo + a * seit + Vector3(0, hoch, 0), "n": e.n, "st": 1.25 if name == "prunkkamin" else 1.0})
	dinge.append({"p": e.vorn, "was": "feuer", "txt": "Am Feuer wärmen" if name in ["kamin", "prunkkamin"] else "Im Kessel rühren" if name == "herd" else "Ein Stück schmieden", "r": 0.4})
	if name != "esse": plaetze.append({"p": e.p + Vector3(e.n.x, 0, e.n.y) * (e.tf + 0.75) + a * 0.35, "yaw": s.yaw + PI, "art": "feuer"})
	return e
# Behälter zum Durchsuchen
func kram(s: Dictionary, name: String, u := -1.0) -> Dictionary:
	var e := an(s, name, u); if e.is_empty(): return e
	dinge.append({"p": e.vorn, "was": "such", "art2": name, "txt": {"truhe": "Truhe durchsuchen", "kommode": "Schubladen durchsuchen", "schrank": "Schrank durchsuchen", "regal": "Regal durchstöbern", "kiste": "Kiste durchsuchen", "warenregal": "Waren begutachten", "faesser": "Fass anzapfen", "sack": "Säcke abtasten"}.get(name, "Durchsuchen"), "r": 0.35}); return e
func lesen(p: Vector3, wo: String, auf := "brief", yaw := 0.0) -> void: ablage(auf, p.x, p.y, p.z, yaw); dinge.append({"p": Vector3(p.x, 0, p.z), "was": "lies", "txt": wo, "r": 1.0})
func buecher(s: Dictionary, u := -1.0) -> Dictionary:
	var e := an(s, "buchregal", u); if e.is_empty(): return e
	dinge.append({"p": e.vorn, "was": "lies", "txt": "In den Büchern blättern", "r": 0.35}); return e
# freie Stelle für ein Fundstück (gleich für jedes Haus)
func fundplatz(saat: int) -> Vector3:
	var q := RandomNumberGenerator.new(); q.seed = saat
	for i in 200:
		var p := Vector2(q.randf_range(-b, b), q.randf_range(-t, t)) * 0.47; var w := Rect2(p - Vector2.ONE * 0.35, Vector2.ONE * 0.7); var gut := _drin(w)
		for f in belegt + frei_: if f.intersects(w): gut = false; break
		if gut: belegt.append(w); return Vector3(p.x, 0, p.y)
	return start + Vector3(-0.9, 0, -0.6)
# Regal, das zur Seite schwingt; dahinter eine Nische in der Außenwand i
func geheimfach(i: int, mitte_u: float) -> void:
	var w: Dictionary = aussen[i]; var s := {"o": w.o, "d": w.d, "l": w.l, "n": w.n, "yaw": atan2(w.n.x, w.n.y)}
	for v in 12:
		var u: float = clampf(mitte_u + [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, 2.8, -2.8, 3.5, -3.5, 4.2][v], 1.0, w.l - 1.0); var c: Vector2 = w.o + w.d * u + w.n * 0.02
		if w.loch.any(func(q): return absf((q[0] + q[1]) * 0.5 - u) < 1.6 and q[4] != "fenster"): continue
		# auch die Stelle daneben, wohin das Regal schwingt, muss frei sein
		var breit := _rechteck(c + w.d * 0.69, s.yaw, 1.40, 0.0, 0.42); if not _geht(breit, _rechteck(c, s.yaw, 0.6, 0.42, 1.2)): continue
		for f in fenster.duplicate(): if absf((Vector2(f.p.x, f.p.z) - c).dot(w.d) - 0.69) < 1.4 + f.b * 0.5 and absf((Vector2(f.p.x, f.p.z) - c).dot(w.n)) < 0.4: fenster.erase(f); w.loch = w.loch.filter(func(q): return q[4] != "fenster" or (w.o + w.d * (q[0] + q[1]) * 0.5).distance_to(Vector2(f.p.x, f.p.z)) > 0.2)
		var name := "buchregal" if reich or r.randf() < 0.5 else "regal"; var m: Array = Moebelmasse.M[name]; belegt.append(breit); frei_.append(_rechteck(c, s.yaw, 0.6, 0.42, 1.1)); haengt.append([c + w.d * 0.69, 1.4])
		var mi: Vector2 = c + w.n * (m[1] * 0.5 - 0.2); _box(mi.x, mi.y, m[0], m[1] * 0.5 + 0.2, s.yaw); w.loch.append([u - 0.5, u + 0.5, 0.0, 1.72, "nische"]); var p := Vector3(c.x, 0, c.y)
		geheim = {"stueck": [name, ton, 0, Transform3D(Basis(Vector3.UP, s.yaw), p)], "box": boxen.size() - 1, "p": p, "n": w.n, "d": w.d, "yaw": s.yaw}; dinge.append({"p": p + Vector3(w.n.x, 0, w.n.y) * (m[1] + 0.15), "was": "geheim", "txt": "Am wackligen Regal rütteln", "r": 0.3}); return
func licht_an(s: Dictionary, name := "wandkerze", u := -1.0) -> void: an(s, name, u)
func leuchter(x: float, z: float) -> void: leg("kronleuchter", Vector3(x, minf(decke(x, z) - 0.9, 3.6) if h > 3.0 or dach != "balken" else h - 0.75, z))
func haengen(name: String, x: float, z: float, yaw := 0.0) -> void: leg(name, Vector3(x, (h - 0.12) if dach != "kegel" else h, z), yaw)
func teppich(x: float, z: float, name := "teppich", yaw := 0.0) -> void: var m: Array = Moebelmasse.M[name]; mitte_ohne(name, Vector2(x, z) - Vector2(sin(yaw), cos(yaw)) * m[1] * 0.5, yaw)
func schutt(x0: float, z0: float, x1: float, z1: float) -> void:
	if not verfall: return
	for i in 6: if mitte("truemmer" if i < 2 else ["kaputtstuhl", "kipptisch", "truemmer"][r.randi() % 3], r.randf_range(x0 + 0.9, x1 - 0.9), r.randf_range(z0 + 0.8, z1 - 0.8), r.randf() * TAU) and i > 2: return
func _raster() -> void:
	# grobe Sperrkarte für Kamera und Geschosse: nur Zwischenwände
	nx = int(ceil(b / 0.25)); nz = int(ceil(t / 0.25)); sperr.resize(nx * nz)
	for q in boxen:
		if absf(minf(q[2], q[3]) - 0.12) > 0.001 and not q.size() > 6: continue
		for j in range(maxi(0, int((q[1] - q[3] + t * 0.5) / 0.25)), mini(nz, int(ceil((q[1] + q[3] + t * 0.5) / 0.25)))): for i in range(maxi(0, int((q[0] - q[2] + b * 0.5) / 0.25)), mini(nx, int(ceil((q[0] + q[2] + b * 0.5) / 0.25)))): sperr[j * nx + i] = 1

# ── Grundrisse ──
func _fenster_streu(je := 0.75) -> void:
	for i in aussen.size():
		var w: Dictionary = aussen[i]; var n := int(w.l / 2.9)
		for k in n: if r.randf() < je: fenster_an(i, (k + 0.5) * w.l / n + r.randf_range(-0.3, 0.3), r.randf_range(0.8, 1.05))
func _wohnen(z: Dictionary, viel := true) -> void:
	# übliche Kleinigkeiten einer Stube
	kram(z[["n", "w", "o"][r.randi() % 3]], ["regal", "schrank", "kommode"][r.randi() % 3])
	if viel: einer(z[["w", "o", "s"][r.randi() % 3]], ["korb", "eimer", "fass", "spinnrad", "sack"])
	an(z[["w", "o", "n"][r.randi() % 3]], ["bild", "bild", "schildwand", "garderobe"][r.randi() % 4]); an(z.s, "garderobe"); an(z[["w", "o"][r.randi() % 2]], "wandkerze")
func _p_kate() -> void:
	mass(r.randf_range(7.6, 8.6), r.randf_range(6.3, 7.0), 2.5); bb = Moebel.LEHM if r.randf() < 0.45 else D; huelle(); var li := r.randf() < 0.5; haustuer(r.randf_range(0.6, 1.6) * (1 if li else -1)); _fenster_streu(0.8); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2)
	herdfeuer(z.n, "kamin", b * r.randf_range(0.42, 0.58)); bett(z["w" if li else "o"], "bett" if r.randf() < 0.6 else "strohbett", 0.65); if r.randf() < 0.5: bett(z["w" if li else "o"], "strohbett", 1.9)
	tisch("tisch", b * (0.22 if li else -0.22), t * -0.02, r.randf() < 0.4); an(z.n, "brennholz", b * 0.5 + 1.9); kram(z["o" if li else "w"], "truhe"); teppich(0, -t / 2 + 1.75, "fellteppich", r.randf_range(-0.3, 0.3)); _wohnen(z); haengen("braten", b * 0.1, -t * 0.25); schutt(-b / 2, -t / 2, b / 2, t / 2)
	lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen")
func _p_kammer() -> void:
	mass(r.randf_range(9.8, 10.9), r.randf_range(6.9, 7.6), 2.6); huelle(); var s := 1.0 if r.randf() < 0.5 else -1.0; var g := s * b * 0.17; trenn("z", g, -t / 2, t / 2, [r.randf_range(-0.6, 1.2)]); haustuer(-s * b * 0.18); _fenster_streu(0.8)
	var x0 := -b / 2 if s > 0 else g + 0.12; var x1 := g - 0.12 if s > 0 else b / 2; var a := zimmer(x0, -t / 2, x1, t / 2); var k := zimmer(g + 0.12 if s > 0 else -b / 2, -t / 2, b / 2 if s > 0 else g - 0.12, t / 2)
	herdfeuer(a.n, "herd" if r.randf() < 0.45 else "kamin"); tisch("tisch", a.m.x - s * 0.9, 0.3, r.randf() < 0.5); kram(a["w" if s > 0 else "o"], "regal"); an(a.n, "brennholz"); _wohnen(a, false)
	bett(k.n, "bett", 0.62 if s < 0 else k.n.l - 0.62); bett(k["o" if s > 0 else "w"], "bett", t - 0.7); kram(k.s, "truhe"); kram(k["o" if s > 0 else "w"], "kommode"); an(k.n, "bild"); an(k["w" if s > 0 else "o"], "wandkerze"); teppich(k.m.x, k.m.y, "fellteppich", 0.4); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen"); schutt(x0, -t / 2, x1, t / 2)
func _p_diele() -> void:
	mass(r.randf_range(10.4, 11.4), r.randf_range(9.6, 10.4), 2.75); dach = "balken"; huelle(); var q := -r.randf_range(0.2, 0.9); var m := r.randf_range(-0.5, 0.5); trenn("x", q, -b / 2, b / 2, [-b * 0.27, b * 0.27]); trenn("z", m, -t / 2, q - 0.12, []); haustuer(r.randf_range(-1.2, 1.2)); _fenster_streu(0.8)
	var v := zimmer(-b / 2, q + 0.12, b / 2, t / 2); var l := zimmer(-b / 2, -t / 2, m - 0.12, q - 0.12); var re := zimmer(m + 0.12, -t / 2, b / 2, q - 0.12); var s := r.randf() < 0.5; var kue := l if s else re; var ka := re if s else l
	herdfeuer(v["w" if s else "o"], "kamin"); tisch("langtisch", b * (0.12 if s else -0.12), v.m.y + 0.2); if r.randf() < 0.3: geheimfach(1 if s else 3, t * 0.7 if s else t * 0.3)
	_wohnen(v); einer(v["o" if s else "w"], ["webstuhl", "spinnrad", "schrank"])
	herdfeuer(kue.n, "herd"); kram(kue["w" if s else "o"], "regal"); einer(kue.n, ["fass", "sack", "eimer"]); haengen("braten", kue.m.x, kue.m.y + 0.3)
	bett(ka.n, "bett", 0.7); bett(ka.n, "bett", ka.n.l - 0.7); einer(ka["o" if s else "w"], ["wiege", "schaukelpferd", "kommode"]); kram(ka["o" if s else "w"], "truhe"); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen"); schutt(-b / 2, q, b / 2, t / 2)
func _p_winkel() -> void:
	mass(r.randf_range(11.2, 12.4), r.randf_range(9.6, 10.6), 2.75); dach = "balken"; var s := 1.0 if r.randf() < 0.5 else -1.0; var x := b / 2; var z := t / 2; var ex := b * 0.08; var ez := t * 0.02
	if s > 0: ecken([Vector2(-x, -z), Vector2(x, -z), Vector2(x, ez), Vector2(ex, ez), Vector2(ex, z), Vector2(-x, z)])
	else: ecken([Vector2(-x, -z), Vector2(x, -z), Vector2(x, z), Vector2(-ex, z), Vector2(-ex, ez), Vector2(-x, ez)])
	var cb := (x - ex) * 0.5; var ct := (z - ez) * 0.5; boxen.append([s * (ex + cb + 0.3), ez + ct + 0.3, cb + 0.3, ct + 0.3, 1.0, 0.0, 1]); belegt.append(Rect2(ex if s > 0 else -x, ez, x - ex, z - ez)); haustuer(-s * (x + ex) * 0.5 + s * ex); _fenster_streu(0.85)
	var a := zimmer(-x if s > 0 else -ex, -z, ex if s > 0 else x, z); var c := zimmer(ex if s > 0 else -x, -z, x if s > 0 else -ex, ez)
	herdfeuer(a["w" if s > 0 else "o"], "kamin", t * 0.42); tisch("tisch", a.m.x + s * 0.3, z * 0.12, r.randf() < 0.5); kram(a["w" if s > 0 else "o"], "schrank"); _wohnen(a); an(a.n, "brennholz")
	bett(c["o" if s > 0 else "w"], "bett", 0.7); bett(c["o" if s > 0 else "w"], "bett", c.o.l - 0.7); kram(c.n, "truhe"); einer(c.s, ["kommode", "wiege", "buchregal"]); an(c.n, "bild"); teppich(c.m.x - s * 0.6, c.m.y, "fellteppich", 1.2); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen"); schutt(-x if s > 0 else -ex, -z, ex if s > 0 else x, z)
func _p_wohnstall() -> void:
	mass(r.randf_range(13.0, 14.2), r.randf_range(7.8, 8.6), 2.8); bb = Moebel.LEHM; huelle(); var g := r.randf_range(1.2, 1.8); trenn("z", g, -t / 2, t / 2, [r.randf_range(0.2, 1.0)], 1.9); haustuer(-b * 0.2); _fenster_streu(0.7); var a := zimmer(-b / 2, -t / 2, g - 0.12, t / 2); var k := zimmer(g + 0.12, -t / 2, b / 2, t / 2)
	herdfeuer(a.n, "kamin", a.n.l * 0.5); tisch("tisch", a.m.x + 0.4, 0.4); bett(a.w, "bett", 0.7); kram(a.w, "truhe"); kram(a.n, "regal"); _wohnen(a); haengen("braten", a.m.x, -t * 0.22)
	an(k.o, "strohhaufen", 1.2); an(k.n, "futterkrippe"); an(k.n, "futterkrippe"); an(k.s, "leiter"); einer(k.o, ["strohhaufen", "kiste", "sack"]); kram(k.o, "kiste"); an(k.s, "fass"); einer(k.s, ["eimer", "korb"]); mitte("pfosten", k.m.x, k.m.y + 0.3); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen"); plaetze.append({"p": Vector3(k.m.x + 1.0, 0, 1.2), "yaw": PI, "art": "steh"}); schutt(-b / 2, -t / 2, g, t / 2)
func _p_rund() -> void:
	b = r.randf_range(9.2, 10.4); h = 2.0; dach = "kegel"; bb = Moebel.LEHM if r.randf() < 0.6 else D; ring(); haustuer(); fach = false; var teil := r.randf() < 0.35
	for i in [5, 10, 15]: if r.randf() < 0.7: fenster_an(i, aussen[i].l * 0.5, 0.7, 0.95, 1.65)
	mitte("feuerstelle", 0, -0.2, r.randf()); feuer.append({"p": Vector3(0, 0.5, -0.2), "n": Vector2(0, 1), "st": 1.15}); dinge.append({"p": Vector3(0, 0, 0.8), "was": "feuer", "txt": "Im Kessel rühren", "r": 0.7}); var dreh := -1.0 if r.randf() < 0.5 else 1.0
	for i in 3: var a := PI / 2 + PI + (i - 1) * 1.3 + r.randf_range(-0.2, 0.2); var p := Vector2(cos(a), sin(a)) * 1.75 + Vector2(0, -0.2); var y := atan2(-cos(a), -sin(a)); mitte_ohne("hocker", p - Vector2(sin(y), cos(y)) * 0.2, y); plaetze.append({"p": Vector3(p.x, 0.46, p.y), "yaw": y, "art": "sitz"})
	var o := func(w: float) -> Dictionary: return bogen(PI / 2 + dreh * w)
	bett(o.call(2.35), "bett" if teil else "strohbett", 1.4); bett(o.call(3.05), "strohbett", 1.4); kram(o.call(1.75), "truhe", 1.4); kram(o.call(-1.75), "regal", 1.4); einer(o.call(-2.35), ["webstuhl", "spinnrad", "werkbank"], 1.4); einer(o.call(1.15), ["fass", "sack", "korb"], 1.4); einer(o.call(-1.15), ["brennholz", "kiste", "wasserfass"], 1.4); einer(o.call(-2.85), ["korb", "eimer"], 1.4); an(o.call(-0.75), "wandkerze", 1.4); an(o.call(0.75), "garderobe", 1.4)
	var kl := Vector2(cos(PI / 2 - dreh * 1.75), sin(PI / 2 - dreh * 1.75)) * (b * 0.5 - 0.75); ablage("offenbuch", 0.05, 0.47, -1.95); dinge.append({"p": Vector3(kl.x, 0, kl.y), "was": "lies", "txt": "Eingeritzte Worte lesen", "r": 0.0}); schutt(-3, -3, 3, 3)
func _p_buerger() -> void:
	mass(r.randf_range(11.8, 12.8), r.randf_range(10.0, 10.8), 2.95); dach = "balken"; reich = true; huelle(); var q := -r.randf_range(0.7, 1.2); var m := r.randf_range(-0.6, 0.8); trenn("x", q, -b / 2, b / 2, [-b * 0.25, b * 0.28]); trenn("z", m, -t / 2, q - 0.12, []); haustuer(r.randf_range(-0.6, 0.6)); _fenster_streu(0.95)
	var v := zimmer(-b / 2, q + 0.12, b / 2, t / 2); var l := zimmer(-b / 2, -t / 2, m - 0.12, q - 0.12); var re := zimmer(m + 0.12, -t / 2, b / 2, q - 0.12); var s := r.randf() < 0.5; var kue := l if s else re; var ka := re if s else l; var sx := 1.0 if s else -1.0
	herdfeuer(v["w" if s else "o"], "kamin"); if r.randf() < 0.4: geheimfach(1 if s else 3, t * 0.72 if s else t * 0.28)
	teppich(-sx * b * 0.27, v.m.y + 0.1, "teppich", PI / 2); tisch("tisch" if r.randf() < 0.5 else "langtisch", sx * b * 0.24, v.m.y + 0.2, false, "stuhl");
	buecher(v["o" if s else "w"]); kram(v.n, "kommode"); kram(v.s, "schrank"); an(v.n, "bild"); an(v.n, "bild"); an(v.s, "wandkerze"); an(v["o" if s else "w"], "wandkerze"); an(v["w" if s else "o"], "instrument"); an(v.s, "garderobe"); leuchter(sx * b * 0.24, v.m.y + 0.2)
	herdfeuer(kue.n, "herd"); kram(kue["w" if s else "o"], "regal"); an(kue.n, "wasserfass"); einer(kue["w" if s else "o"], ["fass", "sack"]); haengen("braten", kue.m.x, kue.m.y + 0.4)
	bett(ka.n, "himmelbett"); kram(ka["o" if s else "w"], "truhe"); einer(ka.n, ["kommode", "wiege", "schrank"]); an(ka["o" if s else "w"], "bild"); an(ka["w" if s else "o"], "wandkerze"); teppich(ka.m.x, ka.m.y + 0.9, "fellteppich", PI / 2); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Brief lesen", "offenbuch"); schutt(-b / 2, q, b / 2, t / 2)
func _p_stein() -> void:
	mass(r.randf_range(10.2, 11.4), r.randf_range(8.2, 9.0), 2.9); dach = "balken"; wb = Moebel.BRUCH; fach = false; bb = Moebel.PLATTEN; huelle(); var s := 1.0 if r.randf() < 0.5 else -1.0; trenn("x", -t * 0.06, s * 0.6 if s > 0 else -b / 2, b / 2 if s > 0 else -0.6, [s * b * 0.27]); trenn("z", s * 0.6 + s * 0.12, -t / 2, -t * 0.06 + 0.12, []); haustuer(-s * r.randf_range(0.6, 1.6)); _fenster_streu(0.7)
	var a := zimmer(-b / 2, -t / 2, b / 2, t / 2); var k := zimmer(0.85 if s > 0 else -b / 2, -t / 2, b / 2 if s > 0 else -0.85, -t * 0.06 - 0.12); herdfeuer(a["w" if s > 0 else "o"], "kamin", t * 0.4); tisch("tisch", -s * b * 0.17, -t * 0.12, true); bett(k.n, "bett", 0.62 if s < 0 else k.n.l - 0.62); kram(k.n, "truhe"); an(k["o" if s > 0 else "w"], "bild"); if r.randf() < 0.3: geheimfach(3 if s > 0 else 1, t * 0.5)
	_wohnen(a); einer(a["o" if s > 0 else "w"], ["webstuhl", "werkbank", "buchregal"]); an(a.s, "brennholz"); teppich(-s * b * 0.36, -t * 0.12, "fellteppich", 1.4); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Zettel lesen"); an(a.n, "schildwand"); schutt(-b / 2, 0, b / 2, t / 2)
func _p_ruine() -> void: verfall = true; call("_p_" + ["kate", "kammer", "diele", "winkel", "buerger", "stein"][r.randi() % 6]); plaetze = [{"p": Vector3(r.randf_range(-1.5, 1.5), 0, -t * 0.18), "yaw": 0.0, "art": "geist"}]
func _p_schenke() -> void:
	reich = true
	if r.randf() < 0.5:
		mass(r.randf_range(15.0, 16.0), r.randf_range(11.6, 12.4), 3.3); huelle(); var s := 1.0 if r.randf() < 0.5 else -1.0; haustuer(-s * 2.0); _fenster_streu(0.9); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); var bx := s * (b / 2 - 3.6)
		_tresen_aufbau(bx, -t / 2 + 2.0, 0.0, z.n, b / 2 + bx); herdfeuer(z["w" if s > 0 else "o"], "kamin", t * 0.42); an(z["o" if s > 0 else "w"], "treppe", t - 1.4, 0.6); _oben(stuecke[-1]); tisch("langtisch", -s * b * 0.20, -t * 0.22); tisch("langtisch", -s * b * 0.22, t * 0.14); rundtisch(s * b * 0.17, t * 0.06); rundtisch(s * b * 0.10, t * 0.36); rundtisch(-s * b * 0.40, t * 0.38); an(z.s, "instrument"); dinge.append({"p": _letzte(), "was": "laute", "txt": "Laute zupfen", "r": 0.6}); _gaststube(z)
	else:
		mass(r.randf_range(12.6, 13.4), r.randf_range(13.2, 14.2), 3.2); dach = "balken"; huelle(); var s := 1.0 if r.randf() < 0.5 else -1.0; haustuer(s * 1.8); _fenster_streu(0.9); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2)
		_tresen_aufbau(-s * (b / 2 - 2.0), -1.6, s * PI / 2, z["w" if s > 0 else "o"], t / 2 - 1.6); herdfeuer(z.n, "kamin", b * (0.62 if s > 0 else 0.38)); an(z["o" if s > 0 else "w"], "treppe", 1.3, 0.6); _oben(stuecke[-1]); tisch("langtisch", s * b * 0.20, -t * 0.02, true); tisch("langtisch", s * b * 0.22, t * 0.30, true); rundtisch(-s * b * 0.18, t * 0.35); rundtisch(s * 0.2, t * 0.12); an(z.s, "instrument"); dinge.append({"p": _letzte(), "was": "laute", "txt": "Laute zupfen", "r": 0.6}); _gaststube(z)
func _letzte() -> Vector3:
	if stuecke.is_empty(): return Vector3.ZERO
	var s: Transform3D = stuecke[-1][3]; return s.origin + s.basis.z * 0.4
func _oben(s: Array) -> void: if s[0] in ["treppe", "steintreppe"]: var l: Transform3D = s[3]; dinge.append({"p": l.origin + l.basis.z * (Moebelmasse.M[s[0]][1] + 0.3), "was": "hoch", "txt": "Nach oben gehen", "r": 0.5})
func _tresen_aufbau(x: float, z: float, yaw: float, wand: Dictionary, u: float) -> void:
	mitte("tresen", x, z, yaw, true); var n := Vector2(sin(yaw), cos(yaw)); var a := Vector2(cos(yaw), -sin(yaw)); frei_.append(_rechteck(Vector2(x, z), yaw, 1.7, -1.35, 0.0)); frei_.append(_rechteck(Vector2(x, z), yaw, 1.7, 0.3, 1.4)); plaetze.append({"p": Vector3(x - n.x * 0.85 + a.x * 0.2, 0, z - n.y * 0.85 + a.y * 0.2), "yaw": yaw, "art": "wirt"}); frei_.pop_at(frei_.size() - 2); an(wand, "faesser", u - 0.85, 0.3); an(wand, "regal", u + 0.75, 0.3); frei_.append(_rechteck(Vector2(x, z), yaw, 1.7, -1.2, 0.0)); an(wand, "regal", -1.0, 0.3)
	for i in 3: var p := Vector2(x, z) + n * 0.85 + a * (i - 1) * 0.95; mitte_ohne("hocker", p - n * 0.2, yaw); if i != 1: plaetze.append({"p": Vector3(p.x, 0.46, p.y), "yaw": yaw + PI, "art": "sitz"})
	dinge.append({"p": Vector3(x + n.x * 0.6, 0, z + n.y * 0.6), "was": "tresen", "txt": "Am Tresen klopfen", "r": 0.3})
func _gaststube(z: Dictionary) -> void:
	for s in ["n", "w", "o", "s"]: an(z[s], "wandkerze"); an(z[s], ["bild", "schildwand", "bild"][r.randi() % 3])
	an(z.s, "garderobe"); an(z.w, "brennholz"); einer(z.o, ["fass", "kiste"]); kram(z.s, "kommode"); leuchter(-b * 0.18, -t * 0.1); leuchter(b * 0.18, t * 0.16); an(z.n, "kelle"); lesen(Vector3(start.x + 1.6, 0.0, start.z + 0.4), "Aushang des Wirts lesen"); haengen("braten", b * 0.05, -t * 0.34)
func _p_schenkeoben() -> void:
	mass(11.4, 8.2, 2.5); huelle(); trenn("z", -1.0, -t / 2, t / 2, [1.6]); start = Vector3(-4.2, 0, 2.6); reich = false; _fenster_streu(0.8); var a := zimmer(-b / 2, -t / 2, -1.12, t / 2); var k := zimmer(-0.88, -t / 2, b / 2, t / 2); mitte("luke", -b / 2 + 0.8, -t / 2 + 1.1, 0.0, true); dinge.append({"p": Vector3(-b / 2 + 0.8, 0, -t / 2 + 2.4), "was": "runter", "txt": "Nach unten gehen", "r": 0.6}); start = Vector3(-b / 2 + 0.9, 0, -t / 2 + 3.1); frei_.append(Rect2(-b / 2, -t / 2 + 2.0, 1.8, 1.9)); bett(k.n, "bett", 0.8); bett(k.n, "bett", 3.0); bett(k.n, "bett", 5.2); kram(k.o, "kommode"); kram(k.s, "truhe"); tisch("tisch", k.m.x + 0.6, 2.2, false, "stuhl"); bett(a.s, "bett", 0.8); kram(a.o, "schrank"); an(k.w, "wandkerze"); an(a.o, "bild"); teppich(k.m.x, 0.6, "fellteppich", 0.3); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Gästebuch lesen", "offenbuch"); dinge.append({"p": Vector3(k.m.x - 2.1, 0, -t / 2 + 2.4), "was": "bettruhe", "txt": "Hinlegen", "r": 0.4})
func _p_schmiede() -> void:
	mass(r.randf_range(11.4, 12.6), r.randf_range(9.6, 10.4), 3.1); bb = Moebel.LEHM if r.randf() < 0.5 else Moebel.PLATTEN; if wb == Moebel.PUTZ and r.randf() < 0.5: wb = Moebel.BRUCH; fach = false
	reich = true; huelle(); haustuer(r.randf_range(-1.5, 1.5)); _fenster_streu(0.6); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); var s := r.randf() < 0.5; var e := herdfeuer(z.n, "esse", b * (0.36 if s else 0.60)); var am := Vector2(e.p.x - 0.3 + (0.9 if s else -0.9), -t / 2 + 2.7); mitte("amboss", am.x, am.y, 0.3, true); frei_.append(Rect2(am.x - 1, am.y - 1, 2, 2)); plaetze.append({"p": Vector3(am.x, 0, am.y + 0.85), "yaw": PI, "art": "schmied"})
	an(z.n, "wasserfass"); an(z.w, "werkbank"); an(z.w, "werkzeugwand"); an(z.o, "werkzeugwand"); an(z.o, "waffenstaender"); an(z.o, "waffenstaender"); an(z.n, "sack"); an(z.s, "brennholz"); kram(z.w, "truhe"); an(z.s, "ruestung"); an(z.s, "schildwand"); an(z.o, "schildwand"); kram(z.s, "kiste"); an(z.n, "fackel"); an(z.w, "fackel"); einer(z.o, ["fass", "eimer"]); dinge.append({"p": Vector3(am.x, 0, am.y + 0.5), "was": "amboss", "txt": "Am Amboss arbeiten", "r": 0.3}); lesen(Vector3(-b / 2 + 0.35, 0.91, 0.0), "Auftragszettel lesen"); _brieflage("werkbank")
func _brieflage(auf: String) -> void:
	# den zuletzt gelegten Zettel auf ein bestimmtes Möbel schieben
	for s in stuecke: if s[0] == auf: var l: Transform3D = s[3]; var q := l * Vector3(0.2, Moebelmasse.M[auf][2] + 0.0, 0.35); var z: Array = stuecke[-1]; z[3] = Transform3D(l.basis, q - l.basis.z * 0.1); dinge[-1].p = l * Vector3(0.2, 0, Moebelmasse.M[auf][1] + 0.1); dinge[-1].r = 0.4; return
	stuecke.pop_back(); dinge.pop_back()
func _p_laden() -> void:
	mass(r.randf_range(10.6, 11.8), r.randf_range(9.4, 10.2), 3.0); dach = "balken" if r.randf() < 0.6 else "stuhl"; reich = true; huelle(); haustuer(r.randf_range(-1.0, 1.0)); _fenster_streu(0.8); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); var x := r.randf_range(-1.0, 1.0); mitte("ladentisch", x, -t * 0.10, 0.0, true); frei_.append(Rect2(x - 1.3, -t * 0.10 - 1.4, 2.6, 2.7)); plaetze.append({"p": Vector3(x, 0, -t * 0.10 - 0.85), "yaw": 0.0, "art": "haendler"}); dinge.append({"p": Vector3(x, 0, -t * 0.10 + 0.5), "was": "ladentisch", "txt": "Ins Kassenbuch schielen", "r": 0.3})
	kram(z.n, "warenregal"); an(z.n, "warenregal"); an(z.w, "warenregal"); kram(z.o, "warenregal"); an(z.o, "faesser"); kram(z.w, "kiste"); an(z.w, "sack"); an(z.s, "kiste"); an(z.s, "korb"); an(z.o, "korb"); an(z.s, "wandkerze"); an(z.w, "wandkerze"); an(z.s, "garderobe"); haengen("braten", x + 1.2, -t * 0.3); leuchter(x, 0.8); mitte("korb", b * 0.27, t * 0.16); mitte("korb", b * 0.30, t * 0.08); mitte("fass", -b * 0.28, t * 0.16); teppich(x, t * 0.14); lesen(Vector3(x + 0.35, 1.01, -t * 0.10 + 0.1), "Preisliste lesen")
func _saal(w: int, wfarb: Color, boden: int) -> void: wb = w; wf = wfarb; bb = boden; bf = Color(0.95, 0.92, 0.88) if not verfall else Color(0.72, 0.72, 0.72); fach = false; reich = true; first = false; if verfall: wf = Color(0.74, 0.76, 0.78)
func _p_tempel() -> void:
	mass(r.randf_range(11.6, 12.6), r.randf_range(18.0, 19.5), 4.6); _saal(Moebel.QUADER, Color(0.98, 0.95, 0.90), Moebel.PLATTEN); huelle(); haustuer(0.0); for i in [1, 3]: for k in 4: fenster_an(i, (k + 0.5) * t / 4, 0.9, 1.7, 3.5)
	teppich(0, t / 2 - 5.0, "laeufer"); teppich(0, t / 2 - 11.0, "laeufer"); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); mitte("altar", 0, -t / 2 + 2.3, 0.0, true); frei_.append(Rect2(-1.4, -t / 2 + 2.8, 2.8, 1.6)); dinge.append({"p": Vector3(0, 0, -t / 2 + 3.0), "was": "beten", "txt": "Am Altar beten", "r": 0.7}); plaetze.append({"p": Vector3(1.5, 0, -t / 2 + 3.4), "yaw": PI, "art": "priester"})
	for s in [-1.0, 1.0]:
		for k in 4: mitte("saeule", s * b * 0.29, -t / 2 + 3.4 + k * (t - 6.0) / 3.0, 0.0, true)
		for k in 3: var q := Vector2(s * 1.85, -t / 2 + 6.0 + k * 2.2); mitte("bank", q.x, q.y, PI, true); boxen.append([q.x, q.y, 0.8, 0.17, 1.0, 0.0]); plaetze.append({"p": Vector3(q.x, 0.46, q.y), "yaw": PI, "art": "sitz"})
		mitte("kerzenstaender", s * 1.9, -t / 2 + 2.3, 0.0, true); an(z["w" if s < 0 else "o"], "banner" if r.randf() < 0.5 else "bannerblau", t * 0.12); an(z["w" if s < 0 else "o"], "fackel"); an(z["w" if s < 0 else "o"], "fackel")
	an(z.n, "wandteppich", b * 0.5); buecher(z.w); kram(z.o, "truhe"); an(z.s, "opferstock", b * 0.5 - 1.6); dinge.append({"p": _letzte() + Vector3(0, 0, -0.2), "was": "opfer", "txt": "Opferstock", "r": 0.4}); an(z.o, "kerzenstaender"); lesen(Vector3(-0.5, 1.0, -t / 2 + 2.6), "Gebetbuch lesen", "offenbuch")
func _p_kapelle() -> void:
	mass(r.randf_range(8.2, 9.0), r.randf_range(10.6, 11.6), 3.3); _saal(Moebel.BRUCH if r.randf() < 0.5 else Moebel.PUTZ, Color(0.95, 0.93, 0.90), Moebel.PLATTEN); huelle(); haustuer(0.0); for i in [1, 3]: for k in 3: fenster_an(i, (k + 0.5) * t / 3, 0.75, 1.4, 2.8)
	var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); teppich(0, t / 2 - 4.0, "laeufer"); mitte("altar", 0, -t / 2 + 1.3, 0.0, true); frei_.append(Rect2(-1.4, -t / 2 + 1.8, 2.8, 1.5)); dinge.append({"p": Vector3(0, 0, -t / 2 + 2.0), "was": "beten", "txt": "Am Altar beten", "r": 0.7}); plaetze.append({"p": Vector3(1.4, 0, -t / 2 + 2.5), "yaw": PI, "art": "priester"})
	for s in [-1.0, 1.0]:
		for k in 2: var q := Vector2(s * 1.95, -t / 2 + 4.6 + k * 2.0); mitte("bank", q.x, q.y, PI, true); boxen.append([q.x, q.y, 0.8, 0.17, 1.0, 0.0]); plaetze.append({"p": Vector3(q.x, 0.46, q.y), "yaw": PI, "art": "sitz"})
		mitte("kerzenstaender", s * 1.9, -t / 2 + 0.9, 0.0, true); an(z["w" if s < 0 else "o"], "wandkerze")
	an(z.n, "bannerblau", 1.0); an(z.n, "bannerblau", b - 1.0); kram(z.w, "truhe"); an(z.s, "opferstock"); dinge.append({"p": _letzte() + Vector3(0, 0, -0.2), "was": "opfer", "txt": "Opferstock", "r": 0.4}); buecher(z.o); lesen(Vector3(-0.5, 1.0, -t / 2 + 1.6), "Gebetbuch lesen", "offenbuch")
func _p_gruft() -> void:
	mass(8.6, 10.2, 3.4); _saal(Moebel.QUADER, Color(0.80, 0.82, 0.86), Moebel.PLATTEN); dach = "balken"; huelle(); haustuer(0.0); for i in [1, 3]: fenster_an(i, t * 0.35, 0.6, 2.0, 2.9)
	var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); mitte("altar", 0, -t / 2 + 2.2, 0.0, true); for s in [-1.0, 1.0]: for k in 2: mitte("saeule", s * 2.3, -1.6 + k * 3.4, 0.0, true)
	for s in ["w", "o"]: an(z[s], "fackel", t * 0.6); an(z[s], "banner")
	kram(z.n, "truhe", 0.8); mitte("kerzenstaender", 1.9, -t / 2 + 2.2, 0.0, true); mitte("kerzenstaender", -1.9, -t / 2 + 2.2, 0.0, true); extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, 2.4), Vector3(b / 2 - 0.7, 0, 0.6))]); lesen(Vector3(-0.4, 1.0, -t / 2 + 2.5), "Grabinschrift lesen", "offenbuch"); plaetze.append({"p": Vector3(0, 0, -0.3), "yaw": 0.0, "art": "geist"}); schutt(-b / 2, 0, b / 2, t / 2)
func _p_kaserne() -> void:
	mass(r.randf_range(14.6, 15.8), r.randf_range(9.6, 10.4), 3.0); bb = D; dach = "balken" if r.randf() < 0.5 else "stuhl"; reich = true; huelle(); var s := 1.0 if r.randf() < 0.5 else -1.0; haustuer(s * r.randf_range(1.0, 2.5)); _fenster_streu(0.8); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2)
	for i in 5: bett(z.n, "pritsche", 0.8 + i * 1.75 if s > 0 else b - 0.8 - i * 1.75)
	herdfeuer(z["o" if s > 0 else "w"], "kamin", t * 0.5); tisch("langtisch", -s * b * 0.18, t * 0.14); kram(z.n, "truhe"); an(z["w" if s > 0 else "o"], "waffenstaender"); an(z["w" if s > 0 else "o"], "waffenstaender"); an(z.s, "ruestung"); an(z.s, "ruestung"); an(z.s, "schildwand"); an(z.s, "banner"); an(z["w" if s > 0 else "o"], "schildwand"); an(z["o" if s > 0 else "w"], "fackel"); an(z.s, "fackel"); kram(z.s, "kiste"); an(z.s, "kelle"); leuchter(-s * b * 0.18, t * 0.14); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Dienstplan lesen"); plaetze.append({"p": Vector3(s * b * 0.2, 0, 0.6), "yaw": PI, "art": "wache"})
func _p_turm() -> void:
	mass(8.0, 8.0, 3.6); dach = "balken"; wb = Moebel.BRUCH if wb == Moebel.PUTZ and r.randf() < 0.5 else wb; fach = false; bb = Moebel.PLATTEN; huelle(); haustuer(0.8); _fenster_streu(0.5); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); if not an(z.n, "leiter").is_empty() or not an(z.s, "leiter").is_empty(): dinge.append({"p": _letzte() + (stuecke[-1][3] as Transform3D).basis.z * 0.5, "was": "leiter", "txt": "Aus der Luke spähen", "r": 0.4})
	bett(z.w, "pritsche", 0.7); tisch("tisch", 0.9, -0.4, true); an(z.o, "waffenstaender"); kram(z.o, "truhe"); an(z.w, "faesser"); an(z.n, "kiste"); an(z.w, "schildwand"); an(z.o, "fackel"); an(z.s, "fackel"); an(z.n, "sack"); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Wachbuch lesen", "offenbuch"); plaetze.append({"p": Vector3(-1.4, 0, 1.4), "yaw": 0.6, "art": "wache"}); schutt(-4, 0, 4, 4)
func _p_halle() -> void:
	mass(r.randf_range(15.6, 17.0), r.randf_range(13.6, 14.8), 4.4); reich = true; dach = "stuhl"; huelle(); haustuer(0.0); for i in aussen.size(): var w: Dictionary = aussen[i]; var n := int(w.l / 3.4); for k in n: fenster_an(i, (k + 0.5) * w.l / n, 1.1, 1.1, 2.8)
	var z := zimmer(-b / 2, -t / 2, b / 2, t / 2); herdfeuer(z.n, "prunkkamin", b * 0.5); tisch("tafel", 0, -0.6, false, "stuhl", true); teppich(0, t / 2 - 3.2, "laeufer"); for s in [-1.0, 1.0]: for k in 2: mitte("pfosten", s * b * 0.30, -t * 0.22 + k * t * 0.42, 0.0, true)
	if r.randf() < 0.7: geheimfach(1, t * 0.5)
	buecher(z.w); buecher(z.w); kram(z.o, "schrank"); kram(z.o, "kommode"); tisch("tisch", -b * 0.36, t * 0.27, false, "stuhl"); an(z.n, "banner", 1.6); an(z.n, "banner", b - 1.6); an(z.s, "wandteppich"); an(z.o, "bild"); an(z.w, "bild"); an(z.o, "wandteppich"); leuchter(-1.6, -0.6); leuchter(1.6, -0.6); for s in ["w", "o", "s"]: an(z[s], "wandkerze"); an(z[s], "wandkerze")
	kram(z.o, "truhe"); mitte("kerzenstaender", b * 0.36, t * 0.30); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Sitzungsprotokoll lesen", "offenbuch"); plaetze.append({"p": Vector3(2.0, 0, 2.2), "yaw": 0.3, "art": "amt"})
func _p_lager() -> void:
	mass(r.randf_range(12.4, 13.6), r.randf_range(9.6, 10.6), 3.1); bb = D if r.randf() < 0.5 else Moebel.LEHM; huelle(); haustuer(r.randf_range(-1.5, 1.5)); _fenster_streu(0.35); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2)
	for s in [-1.0, 1.0]: mitte("pfosten", s * b * 0.22, -0.4, 0.0, true); mitte("kiste", s * b * 0.22 + 0.7, -0.6, 0.2 * s); mitte("sack", s * b * 0.22 - 0.8, -0.4, 0.5)
	an(z.n, "faesser"); an(z.n, "warenregal"); an(z.n, "faesser"); kram(z.w, "warenregal"); an(z.w, "sack"); kram(z.o, "kiste"); an(z.o, "kiste"); an(z.o, "sack"); an(z.o, "faesser"); kram(z.s, "kiste"); an(z.s, "leiter"); an(z.w, "fass"); an(z.n, "brennholz"); an(z.s, "wandkerze"); an(z.o, "wandkerze"); an(z.n, "korb"); tisch("tisch", b * 0.02, -t * 0.22, false, ""); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Lieferschein lesen"); plaetze.append({"p": Vector3(1.4, 0, 1.6), "yaw": PI, "art": "steh"}); schutt(-4, 1, 4, 4)
func _p_stallung() -> void:
	mass(r.randf_range(12.6, 14.0), r.randf_range(9.6, 10.6), 3.2); bb = Moebel.LEHM; huelle(); reich = true; haustuer(0.0); _fenster_streu(0.4); var z := zimmer(-b / 2, -t / 2, b / 2, t / 2)
	for s in [-1.0, 1.0]: for k in 2: mitte("pfosten", s * b * 0.20, -t * 0.22 + k * t * 0.4, 0.0, true)
	an(z.w, "strohhaufen"); an(z.w, "strohhaufen"); an(z.n, "futterkrippe"); an(z.n, "futterkrippe"); an(z.o, "strohhaufen"); an(z.n, "leiter"); kram(z.o, "kiste"); an(z.o, "fass"); an(z.s, "werkzeugwand"); an(z.s, "eimer"); an(z.w, "sack"); an(z.o, "wasserfass"); an(z.s, "wandkerze"); mitte("strohhaufen", b * 0.02, -t * 0.12, 0.7); kram(z.s, "truhe"); lesen(Vector3(-b / 2 + 0.4, 0.55, 1.0), "Zettel an der Kiste lesen"); _brieflage("kiste"); plaetze.append({"p": Vector3(1.6, 0, 1.4), "yaw": -2.4, "art": "steh"}); plaetze.append({"p": Vector3(b * 0.02, 0.45, -t * 0.12), "yaw": 0.7, "art": "tier"}); schutt(-4, 1, 4, 4)
func _p_burg() -> void:
	mass(19.0, 25.0, 6.0); _saal(Moebel.QUADER, Color(0.93, 0.90, 0.86), Moebel.PLATTEN); dach = "balken"; huelle(); var g := 4.6; trenn("z", g, -t / 2, t / 2, [-8.0, 0.0, 8.2], 1.6); trenn("x", -3.6, g + 0.12, b / 2, []); trenn("x", 4.2, g + 0.12, b / 2, []); haustuer(-2.4); for k in 5: fenster_an(3, (k + 0.5) * t / 5, 1.0, 2.4, 4.6)
	fenster_an(1, 3.6, 0.8, 1.9, 3.2); fenster_an(1, 12.4, 0.8, 1.9, 3.2); fenster_an(1, 21.0, 0.6, 2.4, 3.0); var m := (-b / 2 + g) * 0.5; var z := zimmer(-b / 2, -t / 2, g - 0.12, t / 2); var ru := zimmer(g + 0.12, -t / 2, b / 2, -3.72); var tr := zimmer(g + 0.12, -3.48, b / 2, 4.08); var ze := zimmer(g + 0.12, 4.32, b / 2, t / 2)
	mitte("thron", m, -t / 2 + 1.6, 0.0, true); frei_.append(Rect2(m - 1.2, -t / 2 + 2.1, 2.4, 2.4)); dinge.append({"p": Vector3(m, 0, -t / 2 + 2.3), "was": "thron", "txt": "Auf den Thron setzen", "r": 0.4}); plaetze.append({"p": Vector3(m, 0.62, -t / 2 + 1.55), "yaw": 0.0, "art": "herr"}); for k in 3: teppich(m, -t / 2 + 5.6 + k * 6.0, "laeufer")
	for s in [-1.0, 1.0]:
		for k in 4: mitte("saeule", m + s * 4.0, -t / 2 + 4.2 + k * 5.4, 0.0, true)
		mitte("kerzenstaender", m + s * 1.6, -t / 2 + 1.7, 0.0, true); an(z.n, "banner", z.n.l * 0.5 + s * 2.4); plaetze.append({"p": Vector3(m + s * 2.5, 0, -t / 2 + 3.0), "yaw": 0.0, "art": "wache"}); plaetze.append({"p": Vector3(m + s * 1.9, 0, t / 2 - 2.2), "yaw": PI - s * 0.8, "art": "wache"})
	tisch("tafel", m - 1.0 - 1.3, -1.6, true, "stuhl"); herdfeuer(z.w, "prunkkamin", t * 0.42); for k in 3: an(z.w, "fackel", 3.0 + k * 9.0)
	for u in [2.0, 9.6, 15.6, 22.6]: an(z.o, "bannerblau" if u > 9 else "banner", u); an(z.o, "fackel", u + 1.6)
	leuchter(m, -5.0); leuchter(m, 5.0); an(z.w, "wandteppich"); an(z.w, "schildwand"); kram(z.w, "schrank"); buecher(z.w); an(z.s, "ruestung"); an(z.s, "ruestung"); an(z.o, "ruestung")
	for w in ["n", "o"]: an(ru[w], "waffenstaender"); an(ru[w], "waffenstaender"); an(ru[w], "schildwand")
	an(ru.s, "ruestung"); an(ru.s, "ruestung"); an(ru.o, "ruestung"); kram(ru.n, "truhe"); kram(ru.s, "kiste"); an(ru.w, "fackel"); an(ru.n, "fackel"); plaetze.append({"p": Vector3(ru.m.x, 0, ru.m.y), "yaw": -PI / 2, "art": "wache"})
	an(tr.o, "steintreppe", 3.6, 0.8); _oben(stuecke[-1]); an(tr.n, "fackel"); an(tr.s, "bild"); kram(tr.s, "kommode"); an(tr.n, "fass")
	# Kerkerzelle: Gitter quer durch den Südraum
	var gz := 8.0 + 1.2; mitte_ohne("gitter", Vector2(b / 2 - 1.5, gz - 0.05), 0.0); boxen.append([b / 2 - 1.5, gz, 1.5, 0.08, 1.0, 0.0]); belegt.append(Rect2(b / 2 - 3.0, gz - 0.1, 3.0, 0.2)); leg("gitter", Vector3(g + 0.12 + 0.66, 0, gz - 0.05), 0.0, 0, 0.44); boxen.append([g + 0.12 + 0.66, gz, 0.66, 0.08, 1.0, 0.0]); belegt.append(Rect2(g, gz - 0.1, 1.45, 0.2)); an(ze.s, "strohbett", 3.4, 0.0); an(ze.o, "ketten", ze.o.l - 1.6); an(ze.s, "eimer"); extra.append(["dinge/skeleton_propped", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(b / 2 - 0.5, 0, t / 2 - 1.0))]); dinge.append({"p": Vector3(b / 2 - 1.1, 0, gz), "was": "zelle", "txt": "Durch das Gitter sprechen", "r": 0.4}); plaetze.append({"p": Vector3(b / 2 - 1.6, 0, gz + 1.0), "yaw": PI, "art": "gefangen"}); an(ze.n, "fackel"); an(ze.o, "kiste", 1.0); an(ze.w, "fackel")
	lesen(tischort + Vector3(0.45, 0.79, 0.08), "Gästeliste lesen"); schutt(-b / 2, 0, g, t / 2); if verfall: plaetze = [{"p": Vector3(m, 0, -t / 2 + 4.4), "yaw": 0.0, "art": "geist"}]
func _p_burgoben() -> void:
	mass(15.0, 12.0, 3.5); _saal(Moebel.QUADER, Color(0.96, 0.92, 0.88), D); bf = Color(0.80, 0.75, 0.69); dach = "balken"; huelle(); trenn("z", 1.8, -t / 2, t / 2, [1.4], 1.5); _fenster_streu(0.9); var a := zimmer(-b / 2, -t / 2, 1.68, t / 2); var k := zimmer(1.92, -t / 2, b / 2, t / 2)
	mitte("luke", b / 2 - 0.85, t / 2 - 1.1, PI, true); dinge.append({"p": Vector3(b / 2 - 0.85, 0, t / 2 - 2.5), "was": "runter", "txt": "Hinuntergehen", "r": 0.6}); start = Vector3(b / 2 - 1.0, 0, t / 2 - 3.2); frei_.append(Rect2(b / 2 - 2.0, t / 2 - 4.0, 2.0, 2.0))
	bett(a.n, "himmelbett", a.n.l * 0.5); herdfeuer(a.w, "prunkkamin", t * 0.62); teppich(-2.4, 1.4); teppich(-2.4, 3.2); kram(a.n, "kommode"); kram(a.n, "schrank"); kram(a.s, "truhe"); tisch("tisch", a.m.x + 1.6, 3.6, false, "stuhl"); an(a.s, "bild"); an(a.o, "wandteppich"); an(a.n, "banner"); an(a.n, "banner"); an(a.s, "wandkerze"); an(a.o, "wandkerze"); leuchter(a.m.x, 1.0)
	geheimfach(0, b - 2.6); buecher(k.n); buecher(k.o); buecher(k.o); tisch("tisch", k.m.x - 0.2, -2.8, false, "stuhl"); an(k.n, "wandkerze"); an(k.w, "bild"); kram(k.s, "truhe"); mitte("kerzenstaender", k.m.x + 1.8, -4.4); an(k.s, "ruestung"); an(k.w, "wandkerze"); lesen(tischort + Vector3(0.45, 0.79, 0.08), "Brief des Burgherrn lesen", "offenbuch")

# ── Auffüllen: was nach dem Grundriss noch leer ist, bekommt Kleinmöbel, Wandschmuck, Teppiche und Laternen ──
const FUELL := {
	"wohn": [["krugreihe", "korb", "besen", "beistelltisch", "blumentopf", "waschzuber", "kistenstapel", "sack", "sessel", "eimer", "kommode", "fass", "bank"], ["wandbord", "kraeuter", "pfannen", "wandbord", "geweih", "bild"], []],
	"lager": [["kistenstapel", "faesser", "kistenstapel", "sack", "seilrolle", "wagenrad", "kiste", "besen", "krugreihe", "fass", "warenregal", "heugabel"], ["werkzeugwand", "wandbord"], ["kistenstapel", "sack", "faesser", "kiste", "kistenstapel", "fass"]],
	"stallung": [["heuballen", "boxwand", "sattelbock", "heuballen", "heugabel", "eimer", "wagenrad", "futterkrippe", "boxwand", "kistenstapel", "sack", "besen", "waschzuber"], ["werkzeugwand", "kraeuter", "geweih", "schildwand"], ["heuballen", "kistenstapel", "sattelbock", "heuballen", "sack"]],
	"schmiede": [["kistenstapel", "wagenrad", "brennholz", "eimer", "fass", "besen", "sack", "seilrolle", "krugreihe"], ["werkzeugwand", "schildwand", "wandbord"], ["kistenstapel", "fass"]],
	"laden": [["kistenstapel", "krugreihe", "korb", "sack", "seilrolle", "blumentopf", "fass", "besen", "faesser"], ["wandbord", "kraeuter", "pfannen", "bild"], ["korb", "kistenstapel", "sack"]],
	"schenke": [["fass", "beistelltisch", "blumentopf", "faesser", "krugreihe", "besen", "sessel", "kistenstapel", "korb"], ["wandbord", "geweih", "bild", "schildwand", "pfannen", "wandteppich"], []],
	"kirche": [["kerzenstaender", "blumentopf", "bank", "beistelltisch", "krugreihe", "buchregal"], ["bild", "bannerblau", "wandkerze"], []],
	"saal": [["sessel", "blumentopf", "kommode", "ruestung", "beistelltisch", "kerzenstaender", "truhe", "waffenstaender", "buchregal", "bank", "krugreihe"], ["wandteppich", "geweih", "banner", "bild", "schildwand"], []],
	"wache": [["kistenstapel", "waffenstaender", "fass", "sack", "besen", "ruestung", "beistelltisch", "krugreihe", "bank", "seilrolle"], ["schildwand", "geweih", "wandbord", "banner"], []],
	"gruft": [["kerzenstaender", "krugreihe", "truemmer", "kistenstapel"], ["banner"], []]}
const KLASSE := {"lager": "lager", "stallung": "stallung", "schmiede": "schmiede", "laden": "laden", "schenke": "schenke", "tempel": "kirche", "kapelle": "kirche", "halle": "saal", "burg": "saal", "burgoben": "saal", "kaserne": "wache", "turm": "wache", "gruft": "gruft"}
func _fuelle() -> void:
	var fu: Array = FUELL[KLASSE.get(typ, "wohn")]; var am := r.randi() % 5; var hm := r.randi() % 3; var alt := stuecke.size(); var ziel := alt + (46 if typ == "burg" else 32); var rm := raeume
	if rund: rm = [[-b * 0.35, -b * 0.35, b * 0.35, b * 0.35, null]]
	# große Räume zuerst in der Mitte: Gruppen, um die man herumgehen kann
	for q in rm:
		var fl: float = (q[2] - q[0]) * (q[3] - q[1]); var n: int = int(fl / 12.0) if fu[2].size() else 0
		for i in n * 6:
			if n <= 0: break
			var name: String = fu[2][(am + i) % fu[2].size()]; var m: Array = Moebelmasse.M[name]; var x := r.randf_range(q[0] + 1.6, q[2] - 1.6); var z := r.randf_range(q[1] + 1.6, q[3] - 1.6); var yaw := r.randi() % 4 * PI / 2 + r.randf_range(-0.15, 0.15); var voll := _rechteck(Vector2(x, z), yaw, m[0], -m[1] * 0.5, m[1] * 0.5).grow(0.80)
			if _geht(voll, voll) and mitte(name, x, z, yaw): n -= 1; frei_.append(voll)
	for q in rm:
		var se := []; var um := 0.0; var weit := 1.9 if rund else 1.45
		if rund: um = TAU * b * 0.5; for i in 12: se.append(bogen(i * TAU / 12))
		else: for k in ["n", "w", "o", "s"]: se.append(q[4][k]); um += float(q[4][k].l)
		for i in int(um / weit): if stuecke.size() < ziel: am += 1; an(se[(i * 5 + am) % se.size()], fu[0][am % fu[0].size()], 1.4 if rund else -1.0, 0.7)
		for i in int(um / 2.7): hm += 1; an(se[(i * 3 + hm) % se.size()], fu[1][hm % fu[1].size()], 1.4 if rund else -1.0)
		if verfall: continue
		# Teppich, wo noch keiner liegt, und Laternen im Abstand von gut vier Metern
		var mx: float = (q[0] + q[2]) * 0.5; var mz: float = (q[1] + q[3]) * 0.5
		if KLASSE.get(typ, "wohn") in ["wohn", "schenke", "wache", "saal"] and not stuecke.any(func(s): return s[0] in ["teppich", "laeufer", "fellteppich"] and absf(s[3].origin.x - mx) < (q[2] - q[0]) * 0.5 and absf(s[3].origin.z - mz) < (q[3] - q[1]) * 0.5): teppich(mx, mz, ["teppich", "fellteppich"][r.randi() % 2], r.randf_range(-0.1, 0.1))
		var nx_ := maxi(1, roundi((q[2] - q[0]) / 4.6)); var nz_ := maxi(1, roundi((q[3] - q[1]) / 4.6))
		for i in nx_: for j in nz_:
			var x: float = lerpf(q[0], q[2], (i + 0.5) / nx_); var z: float = lerpf(q[1], q[3], (j + 0.5) / nz_); if stuecke.any(func(s): return s[0] in ["haengelaterne", "kronleuchter"] and Vector2(s[3].origin.x - x, s[3].origin.z - z).length() < 2.6): continue
			leg("haengelaterne", Vector3(x, clampf(decke(x, z) - 0.55, 2.12, 2.75 if h < 4.0 else 3.6), z))
	if not verfall: for s in stuecke.duplicate(): if s[0] in ["tisch", "langtisch", "tafel"] and typ in ["lager", "kaserne", "halle", "burg", "turm"]: var l: Transform3D = s[3]; leg("tischlaterne", l * Vector3(Moebelmasse.M[s[0]][0] * 0.55, 0.79, Moebelmasse.M[s[0]][1] * 0.5 - 0.1), 0.0)
