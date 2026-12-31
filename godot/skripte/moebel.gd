class_name Moebel
# Möbel und Bauteile für Innenräume. Jedes Stück entsteht einmal als Punktfeld (Lager) und wird dann in das eine Raumnetz kopiert.
# Örtlich gilt: x quer, y hoch, z nach vorn; die Rückseite steht bei z = 0 an der Wand.
const DIELEN := 0
const HOLZ := 1
const PUTZ := 2
const BRUCH := 3
const QUADER := 4
const PLATTEN := 5
const LEINEN := 6
const STROH := 7
const TEPPICH := 8
const EISEN := 9
const FELL := 10
const ZIEGEL := 11
const GLAS := 12
const BUCH := 13
const LEHM := 14
const GLATT := 15
const W := Color.WHITE
const MASS := [2.0, 1.1, 2.4, 2.2, 2.2, 2.4, 0.55, 1.6, 1.0, 0.8, 0.9, 1.3, 0.75, 1.1, 2.2, 0.7]     # Meter je Kachel
static var lager := {}
static var _ecke: PackedInt32Array      # 132 Eckennummern des Kastens mit gebrochenen Kanten
static var _glattk: PackedInt32Array    # 36 Eckennummern ohne Fase

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var ex := PackedVector2Array()
var c := PackedColorArray()
var fl := []                 # Flammen: [Ort, Breite, Stärke]
var hw := 0.5                # halbe Breite
var tf := 0.5                # Tiefe
var ho := 1.0                # Höhe
var fest := true             # steht im Weg
var r := RandomNumberGenerator.new()
var t0 := Transform3D()      # Lage für verschachtelte Teile
var ao := true               # unten dunkler
var hz := Color(0.80, 0.73, 0.65)   # Holzton
var hell := 0.0              # Leuchten neuer Ecken

static func _index() -> void:
	# Ecke k (0..7), Achse a (0..2): Punkt k * 3 + a
	var f := []; var g := []
	var tri := func(l: Array, a: int, b: int, d: int) -> void:
		# Laufrichtung nach außen prüfen (Godot: im Uhrzeigersinn = vorn)
		var p := [a, b, d].map(func(i: int): var s := Vector3(1 if (i / 3) & 1 else -1, 1 if (i / 3) & 2 else -1, 1 if (i / 3) & 4 else -1); var q := s * 0.8; q[i % 3] = s[i % 3]; return q)
		var m: Vector3 = p[0] + p[1] + p[2]; if (p[2] - p[0]).cross(p[1] - p[0]).dot(m) < 0.0: var h := b; b = d; d = h
		l.append_array([a, b, d])
	for a in 3:
		var b1 := (a + 1) % 3; var b2 := (a + 2) % 3
		for s in 2:
			var k := func(i: int, j: int) -> int: return ((s << a) | (i << b1) | (j << b2)) * 3 + a
			for l in [f, g]: tri.call(l, k.call(0, 0), k.call(1, 0), k.call(1, 1)); tri.call(l, k.call(0, 0), k.call(1, 1), k.call(0, 1))
		for s1 in 2: for s2 in 2:
			# Kante längs a zwischen den Seiten b1 und b2
			var e0 := (s1 << b1) | (s2 << b2); var e1 := e0 | (1 << a); tri.call(f, e0 * 3 + b1, e1 * 3 + b1, e1 * 3 + b2); tri.call(f, e0 * 3 + b1, e1 * 3 + b2, e0 * 3 + b2)
	for k in 8: tri.call(f, k * 3, k * 3 + 1, k * 3 + 2)
	_ecke = PackedInt32Array(f); _glattk = PackedInt32Array(g)

func _dunkel(y: float) -> float: return lerpf(0.55, 1.0, smoothstep(-0.05, 0.40, y)) if ao else 1.0
func f(a: Color, streu := 0.10) -> Color: var q := 1.0 + r.randf_range(-streu, streu); return Color(clampf(a.r * q, 0, 1), clampf(a.g * q, 0, 1), clampf(a.b * q, 0, 1))
# Kasten: Größe, Mitte, Drehung, Bild, Farbe, Fase
func k(s: Vector3, p: Vector3, dr := Vector3.ZERO, bild := HOLZ, farbe = null, fase := 0.012) -> void:
	if _ecke.is_empty(): _index()
	var col: Color = f(hz) if farbe == null else f(farbe, 0.05); var ba := t0.basis * Basis.from_euler(dr); var o := t0 * p; var h := s * 0.5; fase = minf(fase, minf(s.x, minf(s.y, s.z)) * 0.32); var m: float = 1.0 / MASS[bild]; var holz := bild == HOLZ or bild == DIELEN
	var lang := 0 if s.x >= s.y and s.x >= s.z else 1 if s.y >= s.z else 2; var ov := Vector2(r.randf(), r.randf()) if bild != BUCH else Vector2.ZERO
	var pv := PackedVector3Array(); var pn := PackedVector3Array(); var pu := PackedVector2Array(); var pc := PackedColorArray(); var na := [ba.x, ba.y, ba.z]
	for i in 8:
		var sg := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		for a in 3:
			var q := Vector3(sg.x * (h.x - fase), sg.y * (h.y - fase), sg.z * (h.z - fase)); q[a] = sg[a] * h[a]; var w := o + ba * q; pv.append(w); pn.append(na[a] * sg[a]); var u: Vector2
			if holz and a != lang: u = Vector2(q[lang], q[3 - a - lang])
			elif a == 1: u = Vector2(q.x, q.z)
			else: u = Vector2(q.z if a == 0 else q.x, -q.y)
			pu.append(u * m + ov); col.a = _dunkel(w.y); pc.append(col)
	var e := Vector2(bild, hell)
	for i in (_ecke if fase > 0.001 else _glattk): v.append(pv[i]); n.append(pn[i]); uv.append(pu[i]); c.append(pc[i]); ex.append(e)
# Drehkörper: Profil [[Radius, Höhe], ...] von unten nach oben
func dreh(pr: Array, p := Vector3.ZERO, seg := 12, bild := GLATT, farbe := W, dr := Vector3.ZERO, weich := true) -> void:
	var ba := t0.basis * Basis.from_euler(dr); var o := t0 * p; var m: float = 1.0 / MASS[bild]; var e := Vector2(bild, hell); var no := []; var cs := []; var y0 := 0.0; var ov := r.randf()
	for i in pr.size() - 1: var d := Vector2(pr[i + 1][0] - pr[i][0], pr[i + 1][1] - pr[i][1]); no.append(Vector2(d.y, -d.x).normalized() if d.length() > 1e-6 else Vector2(1, 0))
	for j in seg + 1: var a := j * TAU / seg; cs.append(Vector2(cos(a), sin(a)))
	for i in pr.size() - 1:
		var n0: Vector2 = no[i]; var n1: Vector2 = no[i]; var l := Vector2(pr[i + 1][0] - pr[i][0], pr[i + 1][1] - pr[i][1]).length()
		if weich and i > 0 and no[i - 1].dot(no[i]) > 0.55: n0 = (no[i - 1] + no[i]).normalized()
		if weich and i < no.size() - 1 and no[i + 1].dot(no[i]) > 0.55: n1 = (no[i + 1] + no[i]).normalized()
		var flachs: bool = bild == HOLZ and absf(pr[i + 1][1] - pr[i][1]) < l * 0.35; var um: float = maxf(pr[i][0], pr[i + 1][0]) * TAU
		for j in seg:
			var q := []
			for z in [[i, j, n0], [i, j + 1, n0], [i + 1, j + 1, n1], [i + 1, j, n1]]:
				var x: Vector2 = cs[z[1]]; var w := o + ba * Vector3(x.x * pr[z[0]][0], pr[z[0]][1], x.y * pr[z[0]][0]); var u := Vector2(x.x, x.y) * float(pr[z[0]][0]) * m if flachs else Vector2(y0 + (l if z[0] > i else 0.0), float(z[1]) / seg * um) * m if bild == HOLZ else Vector2(float(z[1]) / seg * um, -(y0 + (l if z[0] > i else 0.0))) * m
				q.append([w, (ba * Vector3(x.x * z[2].x, z[2].y, x.y * z[2].x)).normalized(), u + Vector2(ov, ov), _dunkel(w.y)])
			for z in [0, 2, 3, 0, 1, 2]: var y: Array = q[z]; v.append(y[0]); n.append(y[1]); uv.append(y[2]); ex.append(e); c.append(Color(farbe, y[3]))
		y0 += l
# Fläche aus vier Ecken (im Kreis), Blick von der Seite no
func q4(a: Vector3, b: Vector3, d: Vector3, e_: Vector3, no: Vector3, u: Array, bild := GLATT, farbe := W, dun = null) -> void:
	var p := [t0 * a, t0 * b, t0 * d, t0 * e_]; var nn := (t0.basis * no).normalized(); var e := Vector2(bild, hell); var l := [0, 1, 2, 0, 2, 3]
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(nn) < 0.0: l = [0, 2, 1, 0, 3, 2]
	for i in l: v.append(p[i]); n.append(nn); uv.append(u[i]); ex.append(e); c.append(Color(farbe, _dunkel(p[i].y) if dun == null else dun[i]))
# Stoffbahn: Gitter nx mal nz, form(s, t) -> Ort; zeigt nach oben bzw. vorn
func tuch(form: Callable, nx: int, nz: int, bild := LEINEN, farbe := W, us := Vector2.ONE, streifen = null, umdrehen := false) -> void:
	var pt := []; var e := Vector2(bild, hell)
	for j in nz + 1: for i in nx + 1: pt.append(t0 * (form.call(float(i) / nx, float(j) / nz) as Vector3))
	var no := []; var g := nx + 1
	for j in nz + 1: for i in nx + 1:
		var a: Vector3 = pt[j * g + mini(i + 1, nx)] - pt[j * g + maxi(i - 1, 0)]; var b: Vector3 = pt[mini(j + 1, nz) * g + i] - pt[maxi(j - 1, 0) * g + i]; var m := b.cross(a).normalized(); no.append(-m if umdrehen else m)
	for j in nz: for i in nx:
		for z in ([[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] if not umdrehen else [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]):
			var k_: int = (j + z[1]) * g + i + z[0]; var s := float(i + z[0]) / nx; var t := float(j + z[1]) / nz; v.append(pt[k_]); n.append(no[k_]); uv.append(Vector2(s, t) * us); ex.append(e); var fa := farbe
			if streifen != null and int(floor((j + 0.5) * streifen[1])) % 2 == 1: fa = streifen[0]
			c.append(Color(fa, _dunkel(pt[k_].y)))
func rohr(pk: Array, r0: float, r1: float, bild := HOLZ, farbe := W, seg := 7) -> void:
	for i in pk.size() - 1:
		var a: Vector3 = pk[i]; var b: Vector3 = pk[i + 1]; var ra := lerpf(r0, r1, float(i) / (pk.size() - 1)); var rb := lerpf(r0, r1, float(i + 1) / (pk.size() - 1)); var l := a.distance_to(b); if l < 1e-4: continue
		dreh([[ra, -ra * 0.2], [rb, l + rb * 0.2]], a, seg, bild, farbe, Basis(Quaternion(Vector3.UP, (b - a) / l)).get_euler())
func fang(b0: float, l0: float, b1: float, l1: float, y0: float, y1: float, x: float, bild: int, farbe: Color) -> void:
	# Rauchfang, nach oben schmaler, hinten an der Wand
	var m: float = 1.0 / MASS[bild]; var h := y1 - y0; var a := [Vector3(x - b0, y0, 0.0), Vector3(x - b0, y0, l0), Vector3(x + b0, y0, l0), Vector3(x + b0, y0, 0.0)]; var b := [Vector3(x - b1, y1, 0.0), Vector3(x - b1, y1, l1), Vector3(x + b1, y1, l1), Vector3(x + b1, y1, 0.0)]
	for i in 3:
		var no: Vector3 = [Vector3(-1, 0.3, 0), Vector3(0, 0.3, 1), Vector3(1, 0.3, 0)][i]; var u0: float = l0 if i != 1 else b0 * 2; var u1: float = l1 if i != 1 else b1 * 2
		q4(a[i], a[i + 1], b[i + 1], b[i], no, [Vector2(-u0, 0) * 0.5 * m, Vector2(u0, 0) * 0.5 * m, Vector2(u1 * 0.5, -h) * m, Vector2(-u1 * 0.5, -h) * m], bild, farbe, [0.85, 0.85, 1, 1])
func unter(p: Vector3, rot := 0.0, g := 1.0) -> Transform3D: var a := t0; t0 = t0 * Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * g), p); return a
func flamme(p: Vector3, b: float, st := 1.0) -> void: fl.append([t0 * p, b, st])

# Einrichtung eines fremden Stücks in dieses Netz übernehmen (schnell, da ganze Felder)
func dazu(m: Moebel, t: Transform3D) -> void:
	v.append_array(t * m.v); n.append_array(Transform3D(t.basis, Vector3.ZERO) * m.n); uv.append_array(m.uv); ex.append_array(m.ex); c.append_array(m.c)
	for x in m.fl: fl.append([t * x[0], x[1], x[2]])
func netz(mat: Material) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = ex; a[Mesh.ARRAY_COLOR] = c; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, mat); return m

const TOENE := {"hell": Color(0.92, 0.86, 0.77), "mittel": Color(0.80, 0.73, 0.65), "dunkel": Color(0.63, 0.55, 0.49), "grau": Color(0.68, 0.67, 0.66), "rot": Color(0.80, 0.64, 0.54)}
static func hol(name: String, ton := "mittel", spiel := 0) -> Moebel:
	var key := "%s|%s|%d" % [name, ton, spiel]
	if not lager.has(key): var m := Moebel.new(); m.r.seed = hash(name) + spiel * 77; m.hz = TOENE[ton]; m.call("_" + name); lager[key] = m
	return lager[key]
static func kennt(name: String) -> bool: return Moebel.new().has_method("_" + name)

# ── Kleinteile ──
const KISSEN := [Color(0.92, 0.88, 0.80), Color(0.72, 0.30, 0.26), Color(0.40, 0.50, 0.66), Color(0.50, 0.60, 0.42), Color(0.80, 0.64, 0.36), Color(0.60, 0.44, 0.60)]
func _kr(p: Vector3, farbe := Color(0.72, 0.50, 0.38), g := 1.0) -> void: dreh([[0.0, 0.0], [0.055 * g, 0.0], [0.082 * g, 0.05 * g], [0.085 * g, 0.10 * g], [0.055 * g, 0.17 * g], [0.045 * g, 0.20 * g], [0.055 * g, 0.225 * g], [0.044 * g, 0.222 * g], [0.034 * g, 0.18 * g], [0.0, 0.16 * g]], p, 10, GLATT, f(farbe)); rohr([p + Vector3(0.05, 0.20, 0) * g, p + Vector3(0.115, 0.17, 0) * g, p + Vector3(0.11, 0.10, 0) * g, p + Vector3(0.08, 0.06, 0) * g], 0.011 * g, 0.009 * g, GLATT, farbe, 5)
func becher(p: Vector3, holz := true) -> void: dreh([[0.0, 0.0], [0.036, 0.0], [0.042, 0.10], [0.036, 0.10], [0.032, 0.03], [0.0, 0.03]], p, 9, HOLZ if holz else EISEN, f(Color(0.82, 0.66, 0.5) if holz else Color(0.95, 0.92, 0.86)), Vector3.ZERO, false)
func humpen(p: Vector3) -> void:
	dreh([[0.0, 0.0], [0.052, 0.0], [0.050, 0.13], [0.043, 0.13], [0.042, 0.115], [0.0, 0.118]], p, 10, HOLZ, f(Color(0.78, 0.60, 0.44)), Vector3.ZERO, false); dreh([[0.041, 0.112], [0.036, 0.135], [0.0, 0.142]], p, 8, GLATT, Color(1, 0.98, 0.9))
	for y in [0.03, 0.10]: dreh([[0.0535, y - 0.006], [0.0535, y + 0.006]], p, 10, EISEN, W)
	rohr([p + Vector3(0.05, 0.11, 0), p + Vector3(0.095, 0.10, 0), p + Vector3(0.095, 0.045, 0), p + Vector3(0.05, 0.03, 0)], 0.010, 0.010, HOLZ, hz, 5)
func teller(p: Vector3, essen := -1) -> void:
	dreh([[0.0, 0.004], [0.07, 0.004], [0.115, 0.022], [0.118, 0.028], [0.075, 0.012], [0.0, 0.010]], p, 12, GLATT if r.randf() < 0.6 else HOLZ, f(Color(0.80, 0.72, 0.60)))
	if essen < 0: essen = r.randi() % 4
	match essen:
		0: brot(p + Vector3(0.0, 0.01, 0), 0.55)
		1: dreh([[0.0, 0.0], [0.07, 0.0], [0.07, 0.045], [0.0, 0.05]], p + Vector3(0, 0.012, 0), 10, GLATT, Color(0.98, 0.80, 0.42))
		2: dreh([[0.0, 0.0], [0.035, 0.008], [0.05, 0.035], [0.03, 0.06], [0.0, 0.07]], p + Vector3(0.0, 0.012, 0), 8, GLATT, Color(0.62, 0.36, 0.22)); rohr([p + Vector3(0.03, 0.05, 0.0), p + Vector3(0.13, 0.06, 0.03)], 0.011, 0.014, GLATT, Color(0.95, 0.9, 0.8), 5)
func brot(p: Vector3, g := 1.0) -> void: dreh([[0.0, 0.0], [0.10 * g, 0.0], [0.135 * g, 0.035 * g], [0.12 * g, 0.075 * g], [0.06 * g, 0.105 * g], [0.0, 0.11 * g]], p, 10, GLATT, f(Color(0.80, 0.56, 0.34))); for i in 3: k(Vector3(0.012, 0.012, 0.13) * g, p + Vector3(-0.05 + i * 0.05, 0.104 - absf(i - 1) * 0.008, 0) * g, Vector3(0, 0.4, 0), GLATT, Color(0.95, 0.80, 0.58), 0.003)
func kaese(p: Vector3) -> void: dreh([[0.0, 0.0], [0.125, 0.0], [0.135, 0.02], [0.135, 0.07], [0.125, 0.09], [0.0, 0.092]], p, 14, GLATT, f(Color(0.96, 0.74, 0.36)))
func kerze(p: Vector3, h := 0.14, halter := true) -> void:
	if halter: dreh([[0.0, 0.0], [0.06, 0.0], [0.068, 0.014], [0.02, 0.016], [0.02, 0.035], [0.0, 0.035]], p, 10, EISEN, W)
	dreh([[0.017, 0.0], [0.018, h], [0.013, h + 0.004], [0.0, h - 0.004]], p + Vector3(0, 0.02, 0), 8, GLATT, Color(1.0, 0.95, 0.80)); flamme(p + Vector3(0, h + 0.022, 0), 0.075, 0.0)
func apfel(p: Vector3, farbe := Color(0.80, 0.28, 0.20)) -> void: dreh([[0.0, 0.0], [0.022, 0.003], [0.038, 0.03], [0.03, 0.058], [0.008, 0.062], [0.0, 0.056]], p, 8, GLATT, f(farbe, 0.2))
func schale(p: Vector3, was := "apfel") -> void:
	dreh([[0.0, 0.0], [0.06, 0.0], [0.13, 0.06], [0.14, 0.075], [0.125, 0.072], [0.055, 0.018], [0.0, 0.016]], p, 12, HOLZ, f(hz)); if was == "apfel": for i in 6: var a := i * 1.05; apfel(p + Vector3(cos(a) * 0.062, 0.03, sin(a) * 0.062), [Color(0.80, 0.28, 0.20), Color(0.72, 0.70, 0.30)][i % 2])
func buch(p: Vector3, rot := 0.0, auf := false) -> void:
	var a := unter(p, rot); var fa: Color = [Color(0.62, 0.30, 0.24), Color(0.36, 0.46, 0.34), Color(0.52, 0.40, 0.28), Color(0.34, 0.40, 0.54)][r.randi() % 4]
	if auf: for s in [-1, 1]: k(Vector3(0.15, 0.012, 0.22), Vector3(s * 0.076, 0.006, 0), Vector3.ZERO, FELL, fa, 0.003); tuch(func(x, z): return Vector3(s * (0.002 + x * 0.14), 0.014 + 0.026 * sin(x * PI) ** 0.7, -0.1 + z * 0.2), 5, 1, GLATT, Color(1, 0.95, 0.84), Vector2.ONE, null, s < 0)
	else: k(Vector3(0.16, 0.045, 0.22), Vector3(0, 0.024, 0), Vector3.ZERO, FELL, fa, 0.004); k(Vector3(0.152, 0.034, 0.212), Vector3(0.006, 0.024, 0.002), Vector3.ZERO, GLATT, Color(1, 0.95, 0.84), 0.001)
	t0 = a
func zettel(p: Vector3, rot := 0.0) -> void: tuch(func(x, z): return p + Basis(Vector3.UP, rot) * Vector3((x - 0.5) * 0.17, 0.004 + 0.02 * pow(absf(z - 0.45) * 2.0, 3.0), (z - 0.5) * 0.23), 2, 5, GLATT, Color(1, 0.94, 0.78), Vector2(0.3, 0.3)); for i in 5: k(Vector3(0.11 - 0.02 * (i % 3), 0.001, 0.004), p + Basis(Vector3.UP, rot) * Vector3(0, 0.0065, -0.06 + i * 0.022), Vector3(0, rot, 0), GLATT, Color(0.3, 0.24, 0.2), 0.0)
func gedeck(b: float, t: float, y: float, n_: int) -> void:
	# allerlei auf einer Tischplatte: b breit, t tief, Oberkante y
	var pl := []; for i in n_: pl.append(Vector3((i + 0.5) / n_ * b - b * 0.5 + r.randf_range(-0.04, 0.04), y, (0.28 if i % 2 else -0.28) * t + r.randf_range(-0.03, 0.03)))
	for p in pl:
		match r.randi() % 7:
			0: teller(p); becher(p + Vector3(0.17, 0, 0.04))
			1: _kr(p, [Color(0.72, 0.50, 0.38), Color(0.60, 0.58, 0.54), Color(0.50, 0.58, 0.50)][r.randi() % 3])
			2: brot(p, 1.0)
			3: teller(p, 2)
			4: humpen(p); humpen(p + Vector3(0.14, 0, 0.05))
			5: schale(p)
			6: kaese(p)
func eimer(p: Vector3, g := 1.0) -> void:
	dreh([[0.0, 0.01], [0.13 * g, 0.0], [0.165 * g, 0.28 * g], [0.150 * g, 0.28 * g], [0.13 * g, 0.18 * g], [0.0, 0.18 * g]], p, 12, HOLZ, f(hz), Vector3.ZERO, false); for y in [0.05, 0.22]: dreh([[0.136 * g + y * 0.13 * g, y * g - 0.012], [0.139 * g + y * 0.13 * g, y * g + 0.012]], p, 12, EISEN, W)
	var pk := []; for i in 9: var a := i / 8.0 * PI; pk.append(p + Vector3(cos(a) * 0.16 * g, (0.27 + sin(a) * 0.16) * g, 0.0)); 
	rohr(pk, 0.006, 0.006, EISEN, W, 5)
func fass_(p: Vector3, g := 1.0, liegt := false) -> void:
	var dr := Vector3(PI / 2, 0, 0) if liegt else Vector3.ZERO; var pr := [[0.0, 0.045], [0.235, 0.045], [0.24, 0.0], [0.262, 0.0], [0.305, 0.22], [0.322, 0.42], [0.305, 0.62], [0.262, 0.84], [0.24, 0.84], [0.235, 0.80], [0.0, 0.80]].map(func(x): return [x[0] * g, x[1] * g]); dreh(pr, p, 18, HOLZ, f(Color(0.74, 0.56, 0.42)), dr)
	for y in [0.09, 0.24, 0.60, 0.75]: var ra := (0.267 + 0.056 * sin(clampf((y - 0.0) / 0.84, 0, 1) * PI) ** 0.9) * g; dreh([[ra, (y - 0.022) * g], [ra + 0.006, (y - 0.018) * g], [ra + 0.006, (y + 0.018) * g], [ra, (y + 0.022) * g]], p, 18, EISEN, Color(0.75, 0.7, 0.66), dr)
func sack_(p: Vector3, g := 1.0, farbe := Color(0.82, 0.72, 0.56)) -> void: dreh([[0.0, 0.0], [0.17, 0.0], [0.235, 0.07], [0.245, 0.20], [0.215, 0.36], [0.14, 0.47], [0.07, 0.505], [0.055, 0.525], [0.105, 0.60], [0.085, 0.595], [0.0, 0.54]].map(func(x): return [x[0] * g * r.randf_range(0.95, 1.05), x[1] * g]), p, 11, LEINEN, f(farbe), Vector3(r.randf_range(-0.06, 0.06), r.randf() * 3, r.randf_range(-0.06, 0.06)))
func korb_(p: Vector3, was := 0, g := 1.0) -> void:
	dreh([[0.0, 0.01], [0.15, 0.0], [0.21, 0.13], [0.225, 0.24], [0.24, 0.25], [0.225, 0.262], [0.205, 0.24], [0.16, 0.14], [0.0, 0.14]].map(func(x): return [x[0] * g, x[1] * g]), p, 14, STROH, f(Color(0.92, 0.80, 0.60)), Vector3.ZERO, false)
	for i in 9:
		var a := i * 2.4; var q := p + Vector3(cos(a), 0, sin(a)) * 0.045 * sqrt(float(i)) * g * 1.15 + Vector3(0, 0.16 * g, 0)
		match was:
			0: apfel(q, [Color(0.80, 0.28, 0.20), Color(0.76, 0.68, 0.28)][i % 2])
			1: dreh([[0.0, 0.0], [0.045, 0.01], [0.058, 0.045], [0.04, 0.085], [0.0, 0.095]], q, 8, GLATT, f(Color(0.66, 0.50, 0.34), 0.15))
			2: tuch(func(s, t): return q + Vector3((s - 0.5) * 0.24, 0.05 * sin(s * 5 + i) + 0.05, (t - 0.5) * 0.22), 3, 3, LEINEN, KISSEN[(i / 3) % 6])
			3: dreh([[0.0, 0.0], [0.05, 0.02], [0.06, 0.06], [0.03, 0.10], [0.0, 0.105]], q, 8, LEINEN, f(KISSEN[i % 6]))

# ── Tische und Sitze ──
func _platte(b: float, t: float, y: float, mitte: float, dicke := 0.05) -> void:
	var m := maxi(2, roundi(t / 0.24)); for i in m: k(Vector3(b + r.randf_range(-0.02, 0.02), dicke, t / m - 0.004), Vector3(0, y - dicke * 0.5 + r.randf_range(-0.002, 0.002), mitte - t * 0.5 + (i + 0.5) * t / m))
func _tisch() -> void: _tischbau(1.7, 0.85, 4)
func _langtisch() -> void: _tischbau(2.8, 0.95, 7)
func _tafel() -> void:
	_tischbau(4.2, 1.15, 0); var a := KISSEN[1] * 0.8; tuch(func(s, t): return Vector3((s - 0.5) * 4.0, 0.785 - pow(maxf(0.0, absf(t - 0.5) * 2.0 - 0.72) / 0.28, 1.0) * 0.0, 0.575 + (t - 0.5) * 0.46), 4, 2, LEINEN, a, Vector2(6, 1)); for i in 5: teller(Vector3(-1.7 + i * 0.85, 0.785, 0.24)); becher(Vector3(-1.5 + i * 0.85, 0.785, 0.30), false); teller(Vector3(-1.7 + i * 0.85, 0.785, 0.92))
	for x in [-1.2, 0.1, 1.3]: kerze(Vector3(x, 0.787, 0.575), 0.22)
	schale(Vector3(0.6, 0.787, 0.575)); brot(Vector3(-0.5, 0.787, 0.6), 1.3)
func _tischbau(b: float, t: float, anz: int) -> void:
	hw = b * 0.5; tf = t; ho = 0.79; _platte(b, t, 0.78, t * 0.5)
	for x in [-1, 1]:
		var px: float = x * (b * 0.5 - 0.22); k(Vector3(0.09, 0.66, 0.11), Vector3(px, 0.38, t * 0.5 - t * 0.24), Vector3(0.10, 0, 0)); k(Vector3(0.09, 0.66, 0.11), Vector3(px, 0.38, t * 0.5 + t * 0.24), Vector3(-0.10, 0, 0)); k(Vector3(0.10, 0.07, t * 0.86), Vector3(px, 0.695, t * 0.5)); k(Vector3(0.11, 0.07, t * 0.80), Vector3(px, 0.035, t * 0.5))
	k(Vector3(b - 0.34, 0.09, 0.05), Vector3(0, 0.27, t * 0.5)); var a := unter(Vector3(0, 0, t * 0.5)); if anz > 0: gedeck(b * 0.92, t, 0.782, anz); kerze(Vector3(r.randf_range(-0.2, 0.2), 0.782, 0.0), 0.12)
	t0 = a
func _rundtisch() -> void:
	hw = 0.62; tf = 1.24; ho = 0.78; dreh([[0.0, 0.725], [0.58, 0.725], [0.62, 0.735], [0.62, 0.765], [0.605, 0.78], [0.0, 0.78]], Vector3(0, 0, 0.62), 20, HOLZ, hz); dreh([[0.085, 0.06], [0.06, 0.16], [0.075, 0.30], [0.045, 0.42], [0.075, 0.60], [0.12, 0.725]], Vector3(0, 0, 0.62), 10, HOLZ, hz * 0.9)
	for i in 3: var a := i * TAU / 3 + 0.3; k(Vector3(0.42, 0.07, 0.09), Vector3(cos(a) * 0.20, 0.05, 0.62 - sin(a) * 0.20), Vector3(0, a, 0))
	var o := unter(Vector3(0, 0.782, 0.62)); for i in 3: var a := i * TAU / 3 + r.randf(); humpen(Vector3(cos(a) * 0.40, 0, sin(a) * 0.40))
	teller(Vector3(0.05, 0, 0.16)); kerze(Vector3(-0.05, 0, -0.12), 0.10); t0 = o
func _bank() -> void:
	hw = 0.8; tf = 0.34; ho = 0.46; fest = false; k(Vector3(1.6, 0.05, 0.32), Vector3(0, 0.435, 0.17)); for x in [-0.62, 0.62]: k(Vector3(0.06, 0.42, 0.27), Vector3(x, 0.21, 0.17), Vector3(0, 0, x * -0.10))
	k(Vector3(1.2, 0.08, 0.035), Vector3(0, 0.33, 0.17))
func _langbank() -> void: _bank(); hw = 1.35; for a in [v]: for i in a.size(): v[i].x *= 1.69
func _hocker() -> void:
	hw = 0.2; tf = 0.4; ho = 0.46; fest = false; dreh([[0.0, 0.40], [0.17, 0.40], [0.185, 0.41], [0.185, 0.445], [0.17, 0.455], [0.0, 0.45]], Vector3(0, 0, 0.2), 14, HOLZ, f(hz)); for i in 3: var a := i * TAU / 3; rohr([Vector3(cos(a) * 0.17, 0, 0.2 + sin(a) * 0.17), Vector3(cos(a) * 0.09, 0.41, 0.2 + sin(a) * 0.09)], 0.020, 0.026, HOLZ, f(hz * 0.9), 7)
func _stuhl() -> void:
	hw = 0.23; tf = 0.48; ho = 0.98; fest = false; k(Vector3(0.44, 0.04, 0.42), Vector3(0, 0.44, 0.25)); for x in [-0.19, 0.19]: k(Vector3(0.045, 0.43, 0.045), Vector3(x, 0.215, 0.43)); k(Vector3(0.045, 1.0, 0.045), Vector3(x, 0.49, 0.055), Vector3(-0.05, 0, 0)); k(Vector3(0.03, 0.04, 0.36), Vector3(x, 0.17, 0.24))
	for y in [0.62, 0.77, 0.92]: k(Vector3(0.38, 0.075, 0.022), Vector3(0, y, 0.05 - (y - 0.5) * 0.05), Vector3(-0.05, 0, 0))
func _thron() -> void:
	hw = 0.62; tf = 1.0; ho = 2.4; var g := hz; k(Vector3(1.24, 0.16, 1.1), Vector3(0, 0.08, 0.55), Vector3.ZERO, QUADER, W, 0.02); var a := unter(Vector3(0, 0.16, 0)); k(Vector3(0.95, 0.12, 0.72), Vector3(0, 0.42, 0.48)); k(Vector3(0.90, 0.36, 0.60), Vector3(0, 0.20, 0.45)); k(Vector3(0.95, 1.55, 0.09), Vector3(0, 1.2, 0.10)); k(Vector3(0.62, 0.95, 0.04), Vector3(0, 1.15, 0.155), Vector3.ZERO, LEINEN, Color(0.72, 0.16, 0.16), 0.015); tuch(func(s, t): return Vector3((s - 0.5) * 0.74, 0.49 + 0.07 * (sin(s * PI) * sin(t * PI)) ** 0.5, 0.16 + t * 0.62), 6, 6, LEINEN, Color(0.72, 0.16, 0.16), Vector2(2, 2))
	for x in [-0.47, 0.47]: k(Vector3(0.12, 2.0, 0.13), Vector3(x, 1.0, 0.10)); dreh([[0.0, 0.0], [0.06, 0.0], [0.045, 0.04], [0.085, 0.10], [0.07, 0.17], [0.0, 0.22]], Vector3(x, 2.0, 0.10), 10, EISEN, Color(1, 0.80, 0.42)); k(Vector3(0.11, 0.07, 0.66), Vector3(x, 0.78, 0.47)); k(Vector3(0.09, 0.40, 0.09), Vector3(x, 0.56, 0.75)); dreh([[0.0, 0.0], [0.07, 0.01], [0.08, 0.06], [0.0, 0.11]], Vector3(x, 0.80, 0.78), 10, HOLZ, g)
	k(Vector3(0.8, 0.22, 0.10), Vector3(0, 2.02, 0.10)); dreh([[0.0, 0.0], [0.14, 0.0], [0.15, 0.03], [0.0, 0.04]], Vector3(0, 1.80, 0.16), 14, EISEN, Color(1, 0.78, 0.40), Vector3(PI / 2, 0, 0)); t0 = a

# ── Betten ──
func _laken(b: float, l: float, y: float, farbe: Color, streif = null) -> void:
	var hh := RandomNumberGenerator.new(); hh.seed = r.randi(); var p1 := hh.randf() * 6; var p2 := hh.randf() * 6
	tuch(func(s, t):
		var x: float = (s - 0.5) * (b + 0.10); var rand := maxf(0.0, absf(s - 0.5) * 2.0 - 0.84) / 0.16; return Vector3(x, y + 0.035 * sin(s * 7.0 + p1 + t * 3.0) * sin(t * 9.0 + p2) + 0.02 * sin(t * 23.0 + s * 4.0) + 0.05 * sin(s * PI) - rand * rand * 0.24, 0.62 + t * (l - 0.62) + 0.02), 12, 14, LEINEN, farbe, Vector2(3, 4), streif)
	k(Vector3(b * 0.98, 0.06, 0.18), Vector3(0, y + 0.045, 0.66), Vector3(0.12, 0, 0), LEINEN, Color(0.94, 0.90, 0.82), 0.025)
func _kissen(p: Vector3, b: float, farbe := Color(0.94, 0.90, 0.82)) -> void: tuch(func(s, t): var x: float = (s - 0.5) * 2; var z: float = (t - 0.5) * 2; return p + Vector3(x * b * 0.5, 0.13 * pow(maxf(0.0, (1 - pow(absf(x), 3.0)) * (1 - pow(absf(z), 3.0))), 0.5), z * 0.19), 9, 7, LEINEN, farbe, Vector2(1.2, 0.8))
func _bett() -> void:
	var b := 1.0; hw = 0.56; tf = 2.05; ho = 0.95; for x in [-0.52, 0.52]: k(Vector3(0.045, 0.24, 1.96), Vector3(x, 0.34, 1.02)); k(Vector3(0.08, 0.95, 0.08), Vector3(x, 0.475, 0.05)); k(Vector3(0.08, 0.62, 0.08), Vector3(x, 0.31, 2.0))
	for y in [0.50, 0.68, 0.85]: k(Vector3(1.0, 0.13, 0.03), Vector3(0, y, 0.05))
	k(Vector3(1.0, 0.24, 0.035), Vector3(0, 0.42, 2.0)); k(Vector3(0.99, 0.16, 1.90), Vector3(0, 0.43, 1.02), Vector3.ZERO, LEINEN, Color(0.86, 0.80, 0.66), 0.05); _kissen(Vector3(0, 0.50, 0.33), 0.72); var i := r.randi() % 5; _laken(b, 2.0, 0.53, KISSEN[1 + i], [KISSEN[1 + (i + 2) % 5] * 0.85, 0.5] if r.randf() < 0.6 else null)
func _strohbett() -> void:
	hw = 0.5; tf = 1.95; ho = 0.3; fest = true; tuch(func(s, t): var x: float = (s - 0.5) * 2; var z: float = (t - 0.5) * 2; return Vector3(x * 0.52, 0.24 * pow(maxf(0.0, (1 - x * x * x * x) * (1 - pow(z, 8.0))), 0.45) + 0.02 * sin(s * 17) * sin(t * 29), 0.98 + z * 0.98), 10, 18, STROH, Color(1, 0.92, 0.72), Vector2(1, 2)); _kissen(Vector3(0, 0.22, 0.3), 0.6, KISSEN[4]); _laken(0.86, 1.85, 0.25, Color(0.62, 0.52, 0.44))
func _himmelbett() -> void:
	hw = 0.95; tf = 2.3; ho = 2.45; var rt := Color(0.62, 0.15, 0.17); for x in [-0.9, 0.9]: for z in [0.06, 2.22]: k(Vector3(0.12, 2.35, 0.12), Vector3(x, 1.18, z)); dreh([[0.0, 0.0], [0.05, 0.0], [0.08, 0.05], [0.05, 0.11], [0.0, 0.13]], Vector3(x, 2.37, z), 9, HOLZ, hz)
	for x in [-0.9, 0.9]: k(Vector3(0.06, 0.32, 2.1), Vector3(x, 0.36, 1.14)); k(Vector3(0.09, 0.12, 2.2), Vector3(x, 2.28, 1.14))
	for z in [0.06, 2.22]: k(Vector3(1.8, 0.12, 0.09), Vector3(0, 2.28, z))
	k(Vector3(1.74, 0.9, 0.05), Vector3(0, 0.85, 0.06)); k(Vector3(1.74, 0.34, 0.05), Vector3(0, 0.38, 2.22)); k(Vector3(1.72, 0.22, 2.1), Vector3(0, 0.50, 1.14), Vector3.ZERO, LEINEN, Color(0.92, 0.87, 0.78), 0.06); for x in [-0.42, 0.42]: _kissen(Vector3(x, 0.60, 0.36), 0.74)
	_laken(1.74, 2.2, 0.64, rt, [Color(0.80, 0.62, 0.32), 0.25]); tuch(func(s, t): return Vector3((s - 0.5) * 1.8, 2.33 - 0.10 * sin(s * PI) * sin(t * PI), 0.06 + t * 2.16), 5, 5, LEINEN, rt * 0.8, Vector2(3, 3), null, true); tuch(func(s, t): return Vector3((s - 0.5) * 1.8, 2.36, 0.06 + t * 2.16), 1, 1, LEINEN, rt * 0.8, Vector2(3, 3))
	for x in [-0.9, 0.9]:
		for z in [[0.12, 0.62], [2.16, 1.80]]:
			for u in [false, true]: tuch(func(s, t): return Vector3(x + 0.045 * sin(s * 19.0) * (0.4 + t), 2.24 - t * 2.02, lerpf(z[0], z[1], s * (1.0 - 0.35 * sin(t * PI)))), 14, 5, LEINEN, rt, Vector2(1, 4), null, u)
	for u in [false, true]: tuch(func(s, t): return Vector3((s - 0.5) * 1.8, 2.26 - t * (0.20 + 0.05 * absf(sin(s * 18.8))), 2.28), 24, 1, LEINEN, rt, Vector2(4, 0.4), null, u)
func _pritsche() -> void:
	# zwei Betten übereinander
	hw = 0.48; tf = 2.0; ho = 1.75; for x in [-0.45, 0.45]: for z in [0.05, 1.95]: k(Vector3(0.08, 1.75, 0.08), Vector3(x, 0.875, z))
	for y in [0.35, 1.2]: for x in [-0.45, 0.45]: k(Vector3(0.04, 0.16, 1.9), Vector3(x, y, 1.0))
	for y in [0.40, 1.25]: k(Vector3(0.86, 0.13, 1.86), Vector3(0, y, 1.0), Vector3.ZERO, LEINEN, Color(0.80, 0.74, 0.60), 0.04); _kissen(Vector3(0, y + 0.05, 0.27), 0.55); k(Vector3(0.90, 0.09, 1.1), Vector3(0, y + 0.075, 1.36), Vector3.ZERO, LEINEN, Color(0.42, 0.48, 0.58) if y < 1 else Color(0.62, 0.34, 0.28), 0.035)
	for i in 4: k(Vector3(0.30, 0.035, 0.04), Vector3(0.0, 0.25 + i * 0.28, 1.99))
func _wiege() -> void:
	hw = 0.3; tf = 0.95; ho = 0.65; for x in [-1, 1]: k(Vector3(0.03, 0.34, 0.80), Vector3(x * 0.24, 0.36, 0.47), Vector3(0, 0, -x * 0.22))
	for z in [0.07, 0.87]: k(Vector3(0.50, 0.42, 0.035), Vector3(0, 0.38, z)); rohr([Vector3(-0.32, 0.12, z), Vector3(-0.17, 0.04, z), Vector3(0, 0.02, z), Vector3(0.17, 0.04, z), Vector3(0.32, 0.12, z)], 0.026, 0.026, HOLZ, hz, 6)
	k(Vector3(0.42, 0.14, 0.76), Vector3(0, 0.36, 0.47), Vector3.ZERO, LEINEN, Color(0.94, 0.90, 0.82), 0.05); k(Vector3(0.44, 0.07, 0.48), Vector3(0, 0.45, 0.60), Vector3.ZERO, LEINEN, KISSEN[2], 0.03); _kissen(Vector3(0, 0.42, 0.22), 0.34)

# ── Schränke, Regale, Truhen ──
func _tuerblatt(b: float, h: float, p: Vector3, band := true) -> void:
	var m := maxi(2, roundi(b / 0.19)); for i in m: k(Vector3(b / m - 0.004, h, 0.035), p + Vector3(-b * 0.5 + (i + 0.5) * b / m, h * 0.5, 0))
	if band: for y in [0.18, 0.82]: k(Vector3(b * 0.86, 0.045, 0.012), p + Vector3(-b * 0.04, h * y, 0.022), Vector3.ZERO, EISEN, Color(0.6, 0.56, 0.54), 0.003)
func _schrank() -> void:
	hw = 0.7; tf = 0.55; ho = 2.02; k(Vector3(1.34, 1.80, 0.48), Vector3(0, 1.0, 0.25)); k(Vector3(1.46, 0.10, 0.56), Vector3(0, 0.07, 0.27)); k(Vector3(1.46, 0.07, 0.56), Vector3(0, 1.93, 0.27)); k(Vector3(1.52, 0.05, 0.60), Vector3(0, 1.99, 0.28))
	for x in [-0.33, 0.33]: _tuerblatt(0.60, 1.66, Vector3(x, 0.15, 0.50)); k(Vector3(0.44, 0.60, 0.02), Vector3(x, 0.60, 0.522), Vector3.ZERO, HOLZ, hz * 0.86); k(Vector3(0.44, 0.60, 0.02), Vector3(x, 1.34, 0.522), Vector3.ZERO, HOLZ, hz * 0.86)
	for x in [-0.06, 0.06]: dreh([[0.0, 0.0], [0.012, 0.0], [0.012, 0.02], [0.024, 0.03], [0.02, 0.05], [0.0, 0.055]], Vector3(x, 0.98, 0.52), 8, EISEN, Color(0.95, 0.78, 0.45), Vector3(PI / 2, 0, 0))
func _kommode() -> void:
	hw = 0.55; tf = 0.5; ho = 0.95; k(Vector3(1.04, 0.80, 0.44), Vector3(0, 0.50, 0.23)); k(Vector3(1.14, 0.05, 0.50), Vector3(0, 0.925, 0.25)); for x in [-0.47, 0.47]: for z in [0.06, 0.40]: k(Vector3(0.08, 0.12, 0.08), Vector3(x, 0.06, z))
	for i in 3: k(Vector3(0.96, 0.225, 0.03), Vector3(0, 0.235 + i * 0.25, 0.455)); for x in [-0.25, 0.25]: rohr([Vector3(x - 0.05, 0.25 + i * 0.25, 0.468), Vector3(x - 0.04, 0.235 + i * 0.25, 0.50), Vector3(x + 0.04, 0.235 + i * 0.25, 0.50), Vector3(x + 0.05, 0.25 + i * 0.25, 0.468)], 0.007, 0.007, EISEN, Color(0.95, 0.78, 0.45), 5)
	match r.randi() % 3:
		0: _kr(Vector3(-0.3, 0.95, 0.24)); kerze(Vector3(0.3, 0.95, 0.24))
		1: buch(Vector3(-0.2, 0.95, 0.25), 0.3); buch(Vector3(-0.19, 0.995, 0.25), 0.5); schale(Vector3(0.28, 0.95, 0.25))
		2: kerze(Vector3(-0.35, 0.95, 0.24)); korb_(Vector3(0.2, 0.95, 0.25), 3, 0.7)
func _brettbau(b: float, h: float, t: float, boeden: Array) -> void:
	hw = b * 0.5; tf = t; ho = h; for x in [-1, 1]: k(Vector3(0.05, h, t), Vector3(x * (b * 0.5 - 0.025), h * 0.5, t * 0.5))
	k(Vector3(b - 0.08, h - 0.06, 0.02), Vector3(0, h * 0.5, 0.012), Vector3.ZERO, DIELEN, hz * 0.62, 0.0); for y in boeden: k(Vector3(b - 0.08, 0.035, t - 0.02), Vector3(0, y, t * 0.5))
	k(Vector3(b + 0.06, 0.05, t + 0.03), Vector3(0, h, t * 0.5 + 0.005))
func _regal() -> void:
	var y := [0.10, 0.55, 0.98, 1.38]; _brettbau(1.3, 1.78, 0.38, y)
	for i in 4:
		var x := -0.52
		while x < 0.32:
			var p := Vector3(x + 0.07, y[i] + 0.018, 0.20 + r.randf_range(-0.03, 0.03)); match r.randi() % (7 if i > 0 else 3):
				0: _kr(p, [Color(0.72, 0.50, 0.38), Color(0.55, 0.58, 0.60), Color(0.62, 0.56, 0.40)][r.randi() % 3], r.randf_range(0.9, 1.3)); x += 0.26
				1: korb_(p + Vector3(0.10, 0, 0), r.randi() % 4, 0.72); x += 0.40
				2: dreh([[0.0, 0.0], [0.07, 0.0], [0.08, 0.04], [0.08, 0.16], [0.06, 0.19], [0.066, 0.20], [0.066, 0.225], [0.0, 0.235]], p, 10, GLATT, f(Color(0.76, 0.70, 0.60), 0.2)); x += 0.20
				3: kaese(p + Vector3(0.07, 0, 0)); if r.randf() < 0.5: kaese(p + Vector3(0.075, 0.093, 0.01))
				4: for j in 3: teller(p + Vector3(0.05, j * 0.018, 0), 3)
				5: brot(p + Vector3(0.06, 0, 0), 1.1)
				6: becher(p); becher(p + Vector3(0.10, 0, 0.03))
			x += [0.0, 0.0, 0.0, 0.32, 0.28, 0.30, 0.24][0] + r.randf_range(0.10, 0.22)
func _buchregal() -> void:
	var y := [0.10, 0.50, 0.90, 1.30, 1.70]; _brettbau(1.35, 2.12, 0.36, y); ao = false
	for i in 5:
		var h := 0.31; var x0 := -0.62; var x1 := 0.62 - (r.randf_range(0.0, 0.4) if r.randf() < 0.6 else 0.0); var z := 0.27; var u := r.randf(); var rz := (r.randi() % 4) * 0.25; var br := (x1 - x0) / 1.15; var a := y[i] + 0.018 as float
		q4(Vector3(x0, a, z), Vector3(x1, a, z), Vector3(x1, a + h, z), Vector3(x0, a + h, z), Vector3(0, 0, 1), [Vector2(u, rz + 0.249), Vector2(u + br, rz + 0.249), Vector2(u + br, rz + 0.004), Vector2(u, rz + 0.004)], BUCH, W, [0.75, 0.75, 1, 1]); q4(Vector3(x0, a + h * 0.86, 0.03), Vector3(x1, a + h * 0.86, 0.03), Vector3(x1, a + h * 0.86, z), Vector3(x0, a + h * 0.86, z), Vector3.UP, [Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.3), Vector2(0, 0.3)], GLATT, Color(0.9, 0.84, 0.70), [0.4, 0.4, 0.9, 0.9])
		if x1 < 0.45:
			match r.randi() % 3:
				0: dreh([[0.0, 0.0], [0.05, 0.0], [0.055, 0.03], [0.075, 0.09], [0.07, 0.14], [0.04, 0.17], [0.0, 0.18]], Vector3(x1 + 0.12, a, 0.2), 10, GLATT, Color(0.94, 0.90, 0.80))
				1: buch(Vector3(x1 + 0.12, a, 0.2), 0.2)
				2: _kr(Vector3(x1 + 0.1, a, 0.2))
func _truhe() -> void:
	var b := 1.0; hw = 0.52; tf = 0.56; ho = 0.62; for i in 3: k(Vector3(b, 0.125, 0.03), Vector3(0, 0.105 + i * 0.127, 0.515)); k(Vector3(b, 0.125, 0.03), Vector3(0, 0.105 + i * 0.127, 0.045))
	for x in [-1, 1]: k(Vector3(0.035, 0.40, 0.46), Vector3(x * 0.49, 0.24, 0.28)); k(Vector3(0.05, 0.10, 0.52), Vector3(x * 0.42, 0.03, 0.28))
	for i in 7: var a := PI * (i + 0.5) / 7; k(Vector3(b + 0.03, 0.115, 0.03), Vector3(0, 0.43 + sin(a) * 0.19, 0.28 - cos(a) * 0.235), Vector3(a - PI / 2, 0, 0))
	for x in [-0.36, 0.0, 0.36]:
		k(Vector3(0.06, 0.40, 0.012), Vector3(x, 0.235, 0.535), Vector3.ZERO, EISEN, Color(0.72, 0.62, 0.50), 0.003); for i in 7: var a := PI * (i + 0.5) / 7; k(Vector3(0.06, 0.118, 0.012), Vector3(x, 0.43 + sin(a) * 0.212, 0.28 - cos(a) * 0.258), Vector3(a - PI / 2, 0, 0), EISEN, Color(0.72, 0.62, 0.50), 0.0)
	for x in [-1, 1]: tuch(func(s, t): var a: float = s * PI; return Vector3(x * 0.50, 0.43 + sin(a) * 0.185 * t, 0.28 - cos(a) * 0.23), 7, 1, HOLZ, hz * 0.8, Vector2(0.4, 0.2), null, x < 0)
	k(Vector3(0.13, 0.15, 0.03), Vector3(0, 0.40, 0.545), Vector3.ZERO, EISEN, Color(0.95, 0.76, 0.42), 0.006)
func _kiste() -> void:
	hw = 0.38; tf = 0.62; ho = 0.55; for i in 3: k(Vector3(0.72, 0.165, 0.025), Vector3(0, 0.10 + i * 0.17, 0.60)); k(Vector3(0.72, 0.165, 0.025), Vector3(0, 0.10 + i * 0.17, 0.02)); for x in [-1, 1]: k(Vector3(0.025, 0.165, 0.56), Vector3(x * 0.35, 0.10 + i * 0.17, 0.31))
	for x in [-1, 1]: for z in [0.0, 0.62]: k(Vector3(0.07, 0.54, 0.03), Vector3(x * 0.30, 0.27, z))
	for i in 4: k(Vector3(0.74, 0.025, 0.155), Vector3(0, 0.545, 0.07 + i * 0.16))
func _fass() -> void: hw = 0.33; tf = 0.66; ho = 0.86; fass_(Vector3(0, 0, 0.33))
func _faesser() -> void:
	hw = 0.8; tf = 0.95; ho = 1.3; for x in [-0.38, 0.38]: fass_(Vector3(x, 0.40, 0.06), 1.0, true); k(Vector3(0.08, 0.10, 0.70), Vector3(x - 0.2, 0.08, 0.45)); k(Vector3(0.08, 0.10, 0.70), Vector3(x + 0.2, 0.08, 0.45))
	fass_(Vector3(0, 0.96, 0.06), 1.0, true); for p in [Vector3(-0.38, 0.22, 0.88), Vector3(0.38, 0.22, 0.88)]: rohr([p, p + Vector3(0, -0.01, 0.10), p + Vector3(0, -0.05, 0.12)], 0.018, 0.014, HOLZ, hz, 6); k(Vector3(0.09, 0.02, 0.02), p + Vector3(0, 0.035, 0.07))
	eimer(Vector3(0.38, 0, 1.0), 0.5)
func _sack() -> void: hw = 0.45; tf = 0.7; ho = 0.55; sack_(Vector3(-0.2, 0, 0.28)); sack_(Vector3(0.24, 0, 0.32), 0.92, Color(0.72, 0.62, 0.48)); sack_(Vector3(0.0, 0.0, 0.62), 0.8)
func _korb() -> void: hw = 0.27; tf = 0.55; ho = 0.35; fest = false; korb_(Vector3(0, 0, 0.27), r.randi() % 4, 1.1)
func _eimer() -> void: hw = 0.2; tf = 0.4; ho = 0.35; fest = false; eimer(Vector3(0, 0, 0.2), 1.1)
func _brennholz() -> void:
	hw = 0.6; tf = 0.42; ho = 0.62; for j in 5: for i in 7 - j % 2: var ra := r.randf_range(0.052, 0.068); var p := Vector3(-0.50 + i * 0.15 + (j % 2) * 0.075, 0.065 + j * 0.112, 0.02 + r.randf_range(0, 0.03)); dreh([[0.0, 0.0], [ra, 0.0], [ra, 0.36], [ra * 0.98, 0.361], [0.0, 0.361]], p, 7, HOLZ, f(Color(0.70, 0.58, 0.48), 0.25), Vector3(PI / 2, 0, r.randf()), false)
	for x in [-0.58, 0.58]: k(Vector3(0.05, 0.75, 0.05), Vector3(x, 0.37, 0.2))
func _garderobe() -> void:
	hw = 0.55; tf = 0.16; ho = 1.85; fest = false; k(Vector3(1.1, 0.12, 0.03), Vector3(0, 1.75, 0.02)); for i in 4: rohr([Vector3(-0.42 + i * 0.28, 1.74, 0.03), Vector3(-0.42 + i * 0.28, 1.72, 0.10), Vector3(-0.42 + i * 0.28, 1.76, 0.12)], 0.012, 0.009, HOLZ, hz, 5)
	for i in [0, 2, 3]: if r.randf() < 0.85: var x: float = -0.42 + i * 0.28; tuch(func(s, t): var b: float = 0.05 + 0.15 * minf(1.0, t * 3.0); return Vector3(x + (s - 0.5) * 2 * b, 1.74 - t * (0.9 + 0.1 * i), 0.10 + 0.06 * sin(s * PI) * minf(1.0, t * 5.0) + 0.018 * sin(s * 16 + i)), 10, 6, LEINEN, KISSEN[(i * 2 + 1) % 6] * 0.8, Vector2(1, 2))

# ── Feuer und Küche ──
func scheit(p: Vector3, l: float, dr: Vector3) -> void: dreh([[0.0, 0.0], [0.05, 0.0], [0.055, l * 0.5], [0.045, l], [0.0, l]], p, 7, HOLZ, Color(0.34, 0.27, 0.23), dr)
func _glut(p: Vector3, b: float) -> void:
	hell = 1.6; for i in 9: k(Vector3(0.07, 0.05, 0.07) * r.randf_range(0.6, 1.3), p + Vector3(r.randf_range(-b, b), 0.02, r.randf_range(-b * 0.5, b * 0.5)), Vector3(r.randf(), r.randf(), r.randf()), GLATT, Color(1.0, 0.42, 0.10), 0.008)
	hell = 0.0; dreh([[b * 1.5, 0.0], [b, 0.025], [0.0, 0.04]], p, 12, LEHM, Color(0.42, 0.40, 0.40))
func _kamin() -> void:
	hw = 1.05; tf = 0.75; ho = 3.0; var st := Color(0.92, 0.89, 0.84); ao = true
	for x in [-0.82, 0.82]: k(Vector3(0.40, 1.15, 0.62), Vector3(x, 0.575, 0.31), Vector3.ZERO, BRUCH, st, 0.025)
	k(Vector3(2.1, 0.10, 0.95), Vector3(0, 0.05, 0.475), Vector3.ZERO, QUADER, st, 0.02); k(Vector3(1.26, 1.15, 0.06), Vector3(0, 0.6, 0.03), Vector3.ZERO, ZIEGEL, Color(0.34, 0.30, 0.28), 0.0)
	k(Vector3(2.16, 0.16, 0.74), Vector3(0, 1.23, 0.37), Vector3.ZERO, HOLZ, hz * 0.8, 0.02)
	# Rauchfang: nach oben schmaler
	fang(0.98, 0.64, 0.50, 0.38, 1.31, 3.1, 0.0, BRUCH, st)
	k(Vector3(1.0, 3.4, 0.38), Vector3(0, 4.8, 0.19), Vector3.ZERO, BRUCH, st, 0.02)
	for x in [-0.36, 0.36]: k(Vector3(0.03, 0.30, 0.03), Vector3(x, 0.24, 0.52), Vector3.ZERO, EISEN, W, 0.004); dreh([[0.0, 0.0], [0.03, 0.01], [0.03, 0.05], [0.0, 0.06]], Vector3(x, 0.38, 0.52), 8, EISEN, W)
	_glut(Vector3(0, 0.10, 0.30), 0.30); scheit(Vector3(-0.38, 0.17, 0.26), 0.78, Vector3(0, 0, -PI / 2 + 0.05)); scheit(Vector3(0.36, 0.20, 0.38), 0.72, Vector3(0, 0.12, PI / 2 - 0.05)); scheit(Vector3(-0.28, 0.24, 0.40), 0.62, Vector3(0.3, 0.3, -PI / 2 + 0.25))
	flamme(Vector3(0, 0.12, 0.32), 0.56, 1.0); flamme(Vector3(-0.17, 0.12, 0.30), 0.38, 1.0); flamme(Vector3(0.19, 0.12, 0.34), 0.42, 1.0)
	match r.randi() % 3:
		0: _kr(Vector3(-0.7, 1.31, 0.40)); kerze(Vector3(0.6, 1.31, 0.45))
		1: kerze(Vector3(-0.6, 1.31, 0.45)); for i in 3: teller(Vector3(0.45, 1.31 + i * 0.02, 0.40), 3)
		2: buch(Vector3(0.55, 1.31, 0.42), 0.2); becher(Vector3(-0.5, 1.31, 0.45), false); becher(Vector3(-0.62, 1.31, 0.38), false)
func _prunkkamin() -> void:
	hw = 1.6; tf = 1.0; ho = 4.2; var st := Color(0.98, 0.95, 0.90); for x in [-1.25, 1.25]: k(Vector3(0.5, 1.5, 0.85), Vector3(x, 0.75, 0.42), Vector3.ZERO, QUADER, st, 0.03); dreh([[0.17, 0.0], [0.17, 0.10], [0.11, 0.16], [0.10, 1.25], [0.17, 1.38], [0.18, 1.5]], Vector3(x, 0, 0.92), 12, QUADER, st)
	k(Vector3(3.2, 0.12, 1.3), Vector3(0, 0.06, 0.65), Vector3.ZERO, QUADER, st, 0.02); k(Vector3(2.0, 1.5, 0.06), Vector3(0, 0.75, 0.03), Vector3.ZERO, ZIEGEL, Color(0.34, 0.30, 0.28), 0.0); k(Vector3(3.3, 0.28, 1.12), Vector3(0, 1.64, 0.56), Vector3.ZERO, QUADER, st, 0.03)
	fang(1.5, 0.95, 0.85, 0.5, 1.78, 4.4, 0.0, QUADER, st); k(Vector3(1.7, 3.0, 0.5), Vector3(0, 5.9, 0.25), Vector3.ZERO, QUADER, st, 0.02)
	dreh([[0.0, 0.0], [0.36, 0.0], [0.38, 0.04], [0.30, 0.07], [0.0, 0.10]], Vector3(0, 2.5, 0.80), 18, EISEN, Color(0.95, 0.72, 0.38), Vector3(PI / 2 - 0.17, 0, 0)); _glut(Vector3(0, 0.12, 0.42), 0.5); for i in 5: scheit(Vector3(-0.62 + i * 0.05, 0.18 + (i % 3) * 0.09, 0.28 + i * 0.07), 1.25, Vector3(0, 0.1 * (i - 2), -PI / 2 + 0.04 * i))
	for x in [-0.42, -0.14, 0.14, 0.42]: flamme(Vector3(x, 0.14, 0.42 + absf(x) * 0.1), 0.72 - absf(x) * 0.5, 1.0)
	for x in [-1.2, 1.2]: kerze(Vector3(x, 1.78, 0.8), 0.26)
func kessel(p: Vector3, g := 1.0, suppe := Color(0.62, 0.42, 0.22)) -> void:
	dreh([[0.0, 0.0], [0.10, 0.01], [0.20, 0.08], [0.235, 0.18], [0.215, 0.29], [0.225, 0.32], [0.20, 0.32], [0.20, 0.27], [0.0, 0.27]].map(func(x): return [x[0] * g, x[1] * g]), p, 16, EISEN, Color(0.62, 0.60, 0.60)); dreh([[0.198 * g, 0.272 * g], [0.0, 0.276 * g]], p, 12, GLATT, suppe)
	var pk := []; for i in 9: var a := i / 8.0 * PI; pk.append(p + Vector3(cos(a) * 0.215, 0.30 + sin(a) * 0.20, 0) * g); 
	rohr(pk, 0.008, 0.008, EISEN, W, 5)
func _feuerstelle() -> void:
	# offenes Feuer in der Raummitte mit Kessel am Dreibein
	hw = 0.75; tf = 1.5; ho = 0.5; var a := unter(Vector3(0, 0, 0.75)); for i in 11: var w := i * TAU / 11; k(Vector3(0.30, 0.20, 0.22) * r.randf_range(0.85, 1.15), Vector3(cos(w) * 0.62, 0.08, sin(w) * 0.62), Vector3(r.randf_range(-0.2, 0.2), -w + r.randf_range(-0.3, 0.3), r.randf_range(-0.2, 0.2)), BRUCH, W, 0.05)
	_glut(Vector3.ZERO, 0.34); for i in 4: var w := i * TAU / 4 + 0.4; scheit(Vector3(cos(w) * 0.42, 0.06, sin(w) * 0.42), 0.52, Vector3(0.0, -w, 1.15))
	for i in 3: var w := i * TAU / 3 + 0.2; rohr([Vector3(cos(w) * 0.78, 0, sin(w) * 0.78), Vector3(cos(w) * -0.03, 1.72, sin(w) * -0.03)], 0.026, 0.020, HOLZ, hz * 0.7, 6)
	rohr([Vector3(0, 1.62, 0), Vector3(0, 0.93, 0)], 0.007, 0.007, EISEN, W, 5); kessel(Vector3(0, 0.44, 0)); flamme(Vector3(0, 0.05, 0), 0.60, 1.0); flamme(Vector3(0.17, 0.05, 0.08), 0.42, 1.0); flamme(Vector3(-0.15, 0.05, -0.06), 0.42, 1.0); t0 = a
func _herd() -> void:
	# gemauerter Backofen mit Kochstelle
	hw = 1.0; tf = 1.05; ho = 1.9; k(Vector3(2.0, 0.85, 1.0), Vector3(0, 0.425, 0.5), Vector3.ZERO, ZIEGEL, W, 0.02); k(Vector3(2.06, 0.07, 1.06), Vector3(0, 0.885, 0.53), Vector3.ZERO, QUADER, Color(0.85, 0.80, 0.74), 0.015)
	tuch(func(s, t): var w: float = s * PI; return Vector3(-0.42 - cos(w) * 0.55, 0.92 + sin(w) * 0.70 * (1.0 - t * t * 0.25), 0.04 + t * 0.86), 12, 5, PUTZ, Color(0.96, 0.88, 0.78), Vector2(1, 0.5)); tuch(func(s, t): var w: float = s * PI; return Vector3(-0.42 - cos(w) * lerpf(0.26, 0.55, t), 0.92 + sin(w) * lerpf(0.34, 0.525, t), 0.90), 12, 1, PUTZ, Color(0.90, 0.80, 0.70), Vector2(1, 0.2), null, true)
	var h := hell; k(Vector3(0.52, 0.36, 0.02), Vector3(-0.42, 1.10, 0.84), Vector3.ZERO, GLATT, Color(0.10, 0.07, 0.06), 0.0); hell = 1.4; for i in 6: k(Vector3(0.07, 0.05, 0.05), Vector3(-0.60 + i * 0.075, 0.95, 0.865), Vector3(r.randf(), r.randf(), 0), GLATT, Color(1, 0.4, 0.1), 0.008)
	hell = h; flamme(Vector3(-0.42, 0.93, 0.87), 0.26, 1.0); kessel(Vector3(0.55, 0.96, 0.5), 0.95); for z in [0.34, 0.66]: k(Vector3(0.5, 0.05, 0.05), Vector3(0.55, 0.945, z), Vector3.ZERO, EISEN, W, 0.005)
	k(Vector3(0.44, 0.34, 0.02), Vector3(0.5, 0.36, 1.0), Vector3.ZERO, GLATT, Color(0.09, 0.07, 0.06), 0.0); brot(Vector3(0.05, 0.92, 0.85), 1.1); k(Vector3(0.9, 2.2, 0.5), Vector3(-0.42, 2.72, 0.27), Vector3.ZERO, ZIEGEL, W, 0.02)
func _esse() -> void:
	# Schmiedefeuer mit Haube und Blasebalg
	hw = 1.3; tf = 1.25; ho = 2.4; k(Vector3(1.7, 0.82, 1.15), Vector3(-0.3, 0.41, 0.58), Vector3.ZERO, ZIEGEL, Color(0.90, 0.84, 0.80), 0.02); for s in [[Vector3(1.8, 0.14, 0.16), Vector3(-0.3, 0.88, 1.10)], [Vector3(0.16, 0.14, 1.0), Vector3(-1.12, 0.88, 0.55)], [Vector3(0.16, 0.14, 1.0), Vector3(0.52, 0.88, 0.55)]]: k(s[0], s[1], Vector3.ZERO, QUADER, Color(0.8, 0.76, 0.72), 0.02)
	k(Vector3(1.5, 0.06, 0.95), Vector3(-0.3, 0.84, 0.55), Vector3.ZERO, LEHM, Color(0.30, 0.28, 0.28), 0.0); hell = 2.4; for i in 34: var a := i * 2.4; var d := 0.07 * sqrt(float(i)); k(Vector3(0.09, 0.07, 0.08) * r.randf_range(0.7, 1.3), Vector3(-0.3 + cos(a) * d, 0.93 - d * 0.10, 0.52 + sin(a) * d), Vector3(r.randf() * 3, r.randf() * 3, 0), GLATT, Color(1, 0.40 - d * 0.55, 0.09 - d * 0.1) if d < 0.34 else Color(0.25, 0.10, 0.08), 0.01)
	hell = 0.0; flamme(Vector3(-0.3, 0.92, 0.52), 0.40, 1.0); flamme(Vector3(-0.12, 0.92, 0.48), 0.28, 1.0)
	k(Vector3(1.82, 0.12, 1.2), Vector3(-0.3, 1.94, 0.60), Vector3.ZERO, QUADER, Color(0.8, 0.76, 0.72), 0.02); fang(0.88, 1.15, 0.36, 0.55, 2.0, 3.3, -0.3, ZIEGEL, Color(0.82, 0.76, 0.72)); k(Vector3(0.72, 3.0, 0.55), Vector3(-0.3, 4.8, 0.275), Vector3.ZERO, ZIEGEL, Color(0.82, 0.76, 0.72), 0.02)
	for x in [-1.1, 0.5]: k(Vector3(0.08, 1.05, 0.08), Vector3(x, 1.38, 1.05), Vector3.ZERO, EISEN, W, 0.01)
	var o := unter(Vector3(0.95, 0.62, 0.55), PI / 2); for y in [-0.16, 0.16]: k(Vector3(0.62, 0.035, 0.42), Vector3(0.1, y, 0), Vector3(0, 0, y * 0.9)); 
	for i in 4: k(Vector3(0.52 - i * 0.01, 0.05, 0.37), Vector3(0.11, -0.105 + i * 0.07, 0), Vector3(0, 0, (-0.105 + i * 0.07) * 0.9), FELL, Color(0.55, 0.40, 0.30), 0.02)
	rohr([Vector3(-0.2, 0, 0), Vector3(-0.55, 0.05, 0)], 0.05, 0.03, EISEN, W, 8); t0 = o; for x in [0.75, 1.15]: k(Vector3(0.07, 0.45, 0.07), Vector3(x, 0.22, 0.45))
func _amboss() -> void:
	hw = 0.42; tf = 0.7; ho = 0.85; var a := unter(Vector3(0, 0, 0.35)); dreh([[0.0, 0.0], [0.29, 0.0], [0.27, 0.25], [0.25, 0.48], [0.24, 0.50], [0.0, 0.50]], Vector3.ZERO, 14, HOLZ, Color(0.62, 0.50, 0.42), Vector3.ZERO, false); dreh([[0.295, 0.10], [0.295, 0.15]], Vector3.ZERO, 14, EISEN, W)
	k(Vector3(0.34, 0.06, 0.22), Vector3(0, 0.53, 0), Vector3.ZERO, EISEN, W, 0.015); k(Vector3(0.18, 0.12, 0.11), Vector3(0, 0.61, 0), Vector3.ZERO, EISEN, W, 0.02); k(Vector3(0.46, 0.13, 0.15), Vector3(0.02, 0.725, 0), Vector3.ZERO, EISEN, Color(1, 1, 1), 0.012); dreh([[0.072, 0.0], [0.055, 0.12], [0.025, 0.22], [0.0, 0.26]], Vector3(-0.20, 0.735, 0), 10, EISEN, W, Vector3(0, 0, PI / 2 - 0.08))
	hell = 1.3; k(Vector3(0.30, 0.022, 0.03), Vector3(0.12, 0.802, 0.02), Vector3(0, 0.4, 0), EISEN, Color(1, 0.45, 0.12), 0.004); hell = 0.0; rohr([Vector3(-0.02, 0.81, 0.05), Vector3(0.14, 0.82, 0.30)], 0.014, 0.017, HOLZ, hz, 6); k(Vector3(0.10, 0.06, 0.06), Vector3(-0.03, 0.82, 0.04), Vector3(0, 0.55, 0), EISEN, W, 0.008); t0 = a
func _wasserfass() -> void:
	hw = 0.36; tf = 0.72; ho = 0.7; var p := Vector3(0, 0, 0.36); dreh([[0.0, 0.02], [0.29, 0.0], [0.335, 0.30], [0.33, 0.62], [0.30, 0.62], [0.30, 0.54], [0.0, 0.54]], p, 16, HOLZ, f(hz), Vector3.ZERO, false); for y in [0.10, 0.50]: dreh([[0.312 + y * 0.05, y - 0.02], [0.314 + y * 0.05, y + 0.02]], p, 16, EISEN, W)
	dreh([[0.30, 0.545], [0.0, 0.546]], p, 14, GLAS, Color(0.12, 0.16, 0.18)); k(Vector3(0.03, 0.5, 0.03), p + Vector3(0.1, 0.62, 0.1), Vector3(0.4, 0, -0.3), EISEN, W, 0.004)
func _werkbank() -> void:
	hw = 1.0; tf = 0.7; ho = 0.92; _platte(2.0, 0.66, 0.90, 0.35, 0.09); for x in [-0.86, 0.86]: for z in [0.08, 0.60]: k(Vector3(0.11, 0.82, 0.11), Vector3(x, 0.41, z))
	k(Vector3(1.8, 0.04, 0.5), Vector3(0, 0.22, 0.34)); k(Vector3(0.28, 0.22, 0.10), Vector3(0.75, 0.82, 0.74)); rohr([Vector3(0.75, 0.80, 0.78), Vector3(0.75, 0.80, 0.92)], 0.02, 0.02, EISEN, W, 7); k(Vector3(0.24, 0.02, 0.02), Vector3(0.75, 0.80, 0.91), Vector3.ZERO, HOLZ, null, 0.004)
	for i in 4: var x := -0.8 + i * 0.36; rohr([Vector3(x, 0.92, 0.2), Vector3(x + 0.1, 0.92, 0.48)], 0.013, 0.016, HOLZ, hz, 6); k([Vector3(0.10, 0.05, 0.05), Vector3(0.18, 0.012, 0.07), Vector3(0.03, 0.03, 0.16), Vector3(0.14, 0.03, 0.03)][i], Vector3(x, 0.925, 0.18), Vector3(0, 0.3, 0), EISEN, W, 0.004)
	korb_(Vector3(-0.5, 0.24, 0.34), 1, 0.8); kiste_klein(Vector3(0.3, 0.24, 0.34)); for i in 14: k(Vector3(0.05, 0.004, 0.02), Vector3(r.randf_range(-0.8, 0.8), 0.905, r.randf_range(0.1, 0.6)), Vector3(r.randf() * 0.5, r.randf() * 3, 0), HOLZ, Color(1, 0.9, 0.72), 0.0)
func kiste_klein(p: Vector3) -> void: k(Vector3(0.42, 0.22, 0.30), p + Vector3(0, 0.11, 0)); k(Vector3(0.45, 0.03, 0.33), p + Vector3(0, 0.235, 0)); k(Vector3(0.07, 0.08, 0.01), p + Vector3(0, 0.19, 0.155), Vector3.ZERO, EISEN, Color(0.95, 0.76, 0.42), 0.002)
func _werkzeugwand() -> void:
	hw = 0.85; tf = 0.12; ho = 1.9; fest = false; for y in [1.25, 1.75]: k(Vector3(1.7, 0.10, 0.03), Vector3(0, y, 0.02))
	for i in 7:
		var x := -0.72 + i * 0.24; var l := r.randf_range(0.35, 0.55); rohr([Vector3(x, 1.78, 0.06), Vector3(x + 0.01, 1.78 - l, 0.06)], 0.014, 0.017, HOLZ, hz, 6)
		match i % 5:
			0: k(Vector3(0.16, 0.07, 0.06), Vector3(x, 1.78, 0.06), Vector3.ZERO, EISEN, W, 0.01)
			1: k(Vector3(0.15, 0.10, 0.02), Vector3(x + 0.06, 1.74, 0.06), Vector3.ZERO, EISEN, W, 0.004)
			2: rohr([Vector3(x, 1.72, 0.06), Vector3(x - 0.03, 1.45, 0.07), Vector3(x + 0.03, 1.28, 0.07)], 0.013, 0.008, EISEN, W, 5); rohr([Vector3(x, 1.72, 0.06), Vector3(x + 0.05, 1.45, 0.07), Vector3(x - 0.02, 1.28, 0.07)], 0.013, 0.008, EISEN, W, 5)
			3: k(Vector3(0.012, 0.40, 0.09), Vector3(x, 1.42, 0.07), Vector3.ZERO, EISEN, W, 0.002)
			4: rohr([Vector3(x - 0.12, 1.72, 0.06), Vector3(x, 1.80, 0.06), Vector3(x + 0.12, 1.72, 0.06)], 0.018, 0.010, EISEN, W, 6)
func _braten() -> void:
	# Schinken, Würste und Kräuter am Balken; hängt von oben herab (y = 0 ist die Decke)
	hw = 0.6; tf = 0.2; ho = 0.1; fest = false; ao = false; k(Vector3(1.3, 0.05, 0.05), Vector3(0, -0.28, 0)); for x in [-0.55, 0.55]: rohr([Vector3(x, 0, 0), Vector3(x, -0.28, 0)], 0.007, 0.007, LEINEN, Color(0.7, 0.6, 0.45), 4)
	for i in 5:
		var x := -0.48 + i * 0.24; match (i + r.randi() % 2) % 3:
			0: dreh([[0.012, 0.0], [0.03, -0.05], [0.09, -0.18], [0.10, -0.28], [0.05, -0.37], [0.0, -0.39]].map(func(q): return [q[0], -q[1] - 0.39]), Vector3(x, -0.31, 0), 9, GLATT, f(Color(0.58, 0.32, 0.24)))
			1: for j in 3: rohr([Vector3(x - 0.03 + j * 0.03, -0.30, 0), Vector3(x - 0.07 + j * 0.05, -0.46, 0.02), Vector3(x - 0.02 + j * 0.03, -0.62, 0), Vector3(x + 0.05, -0.68, -0.01)], 0.017, 0.015, GLATT, Color(0.60, 0.28, 0.20), 6)
			2: for j in 9: var a := j * 2.4; rohr([Vector3(x, -0.32, 0), Vector3(x + cos(a) * 0.06, -0.62 - 0.05 * (j % 3), sin(a) * 0.06)], 0.004, 0.020, STROH, f(Color(0.60, 0.72, 0.42), 0.2), 4)

# ── Handwerk und Haus ──
func _spinnrad() -> void:
	hw = 0.55; tf = 0.6; ho = 1.05; var a := unter(Vector3(0, 0, 0.3)); k(Vector3(0.95, 0.06, 0.18), Vector3(0, 0.42, 0), Vector3(0, 0, 0.10)); for p in [Vector3(-0.38, 0.19, 0.14), Vector3(-0.38, 0.19, -0.14), Vector3(0.40, 0.22, 0)]: k(Vector3(0.04, 0.42, 0.04), p, Vector3(p.z * 1.2, 0, -p.x * 0.3))
	var m := Vector3(0.24, 0.74, 0); for z in [-0.09, 0.09]: k(Vector3(0.045, 0.38, 0.035), Vector3(0.24, 0.62, z))
	for i in 16: var w := i * TAU / 16; k(Vector3(0.125, 0.045, 0.035), m + Vector3(cos(w), sin(w), 0) * 0.30, Vector3(0, 0, w + PI / 2)); if i % 2 == 0: rohr([m, m + Vector3(cos(w), sin(w), 0) * 0.29], 0.010, 0.009, HOLZ, hz, 5)
	k(Vector3(0.04, 0.34, 0.04), Vector3(-0.34, 0.60, 0)); rohr([Vector3(-0.34, 0.76, 0), Vector3(-0.34, 1.05, 0)], 0.012, 0.010, HOLZ, hz, 5); dreh([[0.0, 0.0], [0.06, 0.03], [0.08, 0.10], [0.05, 0.20], [0.0, 0.24]], Vector3(-0.34, 0.86, 0), 9, LEINEN, Color(0.96, 0.93, 0.86)); t0 = a; hocker_an(Vector3(-0.25, 0, 0.75))
func hocker_an(p: Vector3) -> void:
	var a := unter(p); dreh([[0.0, 0.40], [0.17, 0.40], [0.185, 0.41], [0.185, 0.445], [0.0, 0.455]], Vector3.ZERO, 12, HOLZ, f(hz)); for i in 3: var w := i * TAU / 3; rohr([Vector3(cos(w) * 0.17, 0, sin(w) * 0.17), Vector3(cos(w) * 0.09, 0.41, sin(w) * 0.09)], 0.020, 0.026, HOLZ, hz * 0.9, 6)
	t0 = a
func _webstuhl() -> void:
	hw = 0.85; tf = 0.7; ho = 1.9; for x in [-0.78, 0.78]: k(Vector3(0.10, 1.9, 0.10), Vector3(x, 0.95, 0.12), Vector3(-0.08, 0, 0)); k(Vector3(0.09, 0.08, 0.6), Vector3(x, 0.05, 0.3))
	for y in [0.55, 1.12, 1.82]: rohr([Vector3(-0.85, y, 0.16 - y * 0.07), Vector3(0.85, y, 0.16 - y * 0.07)], 0.045, 0.045, HOLZ, hz, 8)
	tuch(func(s, t): return Vector3((s - 0.5) * 1.2, 1.80 - t * 0.72, 0.09 + t * 0.045), 2, 9, LEINEN, KISSEN[1], Vector2(3, 2), [KISSEN[4], 1.0]); for i in 26: k(Vector3(0.006, 0.80, 0.006), Vector3(-0.58 + i * 0.0465, 0.68, 0.15), Vector3(-0.05, 0, 0), LEINEN, Color(0.95, 0.9, 0.8), 0.0); if i % 2 == 0: dreh([[0.0, 0.0], [0.025, 0.0], [0.03, 0.05], [0.0, 0.08]], Vector3(-0.57 + i * 0.0465, 0.22, 0.17), 6, GLATT, Color(0.7, 0.5, 0.4))
	korb_(Vector3(0.5, 0, 0.55), 3, 0.9)
func _leiter() -> void:
	hw = 0.25; tf = 0.75; ho = 2.6; for x in [-0.22, 0.22]: k(Vector3(0.05, 2.85, 0.06), Vector3(x, 1.38, 0.38), Vector3(-0.24, 0, 0))
	for i in 8: var y := 0.28 + i * 0.32; rohr([Vector3(-0.24, y, 0.38 - (y - 1.38) * 0.245), Vector3(0.24, y, 0.38 - (y - 1.38) * 0.245)], 0.018, 0.018, HOLZ, hz, 6)
func _treppe() -> void:
	# steile Holztreppe, steigt nach hinten an
	hw = 0.55; tf = 2.6; ho = 2.9; for i in 12: var y := (i + 1) * 0.245; k(Vector3(0.98, 0.05, 0.28), Vector3(0, y, 2.5 - i * 0.215)); if i % 1 == 0: k(Vector3(0.94, 0.20, 0.02), Vector3(0, y - 0.12, 2.38 - i * 0.215), Vector3.ZERO, HOLZ, hz * 0.7, 0.0)
	for x in [-0.51, 0.51]: k(Vector3(0.06, 0.28, 3.85), Vector3(x, 1.50, 1.32), Vector3(0.85, 0, 0)); k(Vector3(0.08, 1.1, 0.08), Vector3(x, 0.55, 2.62)); k(Vector3(0.06, 0.07, 3.75), Vector3(x, 2.35, 1.36), Vector3(0.85, 0, 0))
	for i in 5: for x in [-0.51, 0.51]: k(Vector3(0.035, 0.85, 0.035), Vector3(x, 1.0 + i * 0.52, 2.25 - i * 0.455))
func _steintreppe() -> void:
	hw = 0.85; tf = 3.0; ho = 3.0; for i in 14: k(Vector3(1.5, 0.24 * (i + 1), 0.24), Vector3(0, 0.12 * (i + 1), 2.9 - i * 0.205), Vector3.ZERO, QUADER, Color(0.92, 0.89, 0.84), 0.02)
	for x in [-0.82, 0.82]: for i in 5: k(Vector3(0.16, 0.9 + i * 0.68, 0.60), Vector3(x, (0.9 + i * 0.68) * 0.5, 2.72 - i * 0.59), Vector3.ZERO, QUADER, W, 0.02)
func _luke() -> void:
	# Abgang nach unten: Geländer um ein dunkles Loch
	hw = 0.7; tf = 2.0; ho = 1.0; k(Vector3(1.24, 0.02, 1.9), Vector3(0, 0.012, 1.0), Vector3.ZERO, GLATT, Color(0.05, 0.04, 0.035), 0.0); for x in [-0.66, 0.66]: k(Vector3(0.08, 0.10, 1.95), Vector3(x, 0.05, 1.0)); k(Vector3(0.05, 0.06, 1.95), Vector3(x, 0.98, 1.0)); for i in 5: k(Vector3(0.05, 0.95, 0.05), Vector3(x, 0.5, 0.06 + i * 0.47))
	k(Vector3(1.3, 0.06, 0.05), Vector3(0, 0.98, 0.05)); for i in 3: k(Vector3(1.1, 0.03, 0.22), Vector3(0, 0.055 - i * 0.012, 1.84 - i * 0.26), Vector3.ZERO, HOLZ, hz * (0.8 - i * 0.25))

# ── Wirtshaus, Laden ──
func _tresen() -> void:
	hw = 1.7; tf = 0.75; ho = 1.12; k(Vector3(3.3, 0.98, 0.08), Vector3(0, 0.50, 0.62), Vector3.ZERO, DIELEN, hz * 0.95); for i in 5: k(Vector3(0.10, 1.0, 0.05), Vector3(-1.6 + i * 0.8, 0.5, 0.675))
	k(Vector3(3.3, 0.10, 0.06), Vector3(0, 0.06, 0.68))
	for x in [-1.62, 1.62]: k(Vector3(0.06, 1.0, 0.6), Vector3(x, 0.5, 0.33))
	k(Vector3(3.2, 0.04, 0.5), Vector3(0, 0.5, 0.33)); _platte(3.46, 0.80, 1.12, 0.40, 0.07)
	var a := unter(Vector3(0, 1.121, 0.40)); for i in 4: humpen(Vector3(-1.4 + i * 0.16, 0, r.randf_range(-0.15, 0.2)))
	_kr(Vector3(-0.4, 0, 0.0)); _kr(Vector3(-0.2, 0, -0.14), Color(0.55, 0.58, 0.60)); kerze(Vector3(0.45, 0, 0.1)); brot(Vector3(0.85, 0, 0.0), 1.2); kaese(Vector3(1.2, 0, 0.05)); k(Vector3(0.24, 0.02, 0.012), Vector3(1.02, 0.01, 0.2), Vector3(0, 0.5, 0), EISEN, W, 0.002); fass_(Vector3(1.5, 0.08, -0.25), 0.55, true); t0 = a
func _ladentisch() -> void:
	hw = 1.3; tf = 0.7; ho = 1.0; k(Vector3(2.5, 0.88, 0.06), Vector3(0, 0.45, 0.58), Vector3.ZERO, DIELEN, hz); _platte(2.6, 0.72, 1.0, 0.36, 0.06); for x in [-1.2, 1.2]: k(Vector3(0.07, 0.94, 0.62), Vector3(x, 0.47, 0.33))
	var a := unter(Vector3(0, 1.001, 0.36)); rohr([Vector3(0.7, 0.0, 0), Vector3(0.7, 0.42, 0)], 0.014, 0.012, EISEN, Color(1, 0.78, 0.42), 7); dreh([[0.0, 0.0], [0.09, 0.0], [0.08, 0.02], [0.0, 0.03]], Vector3(0.7, 0, 0), 12, EISEN, Color(1, 0.78, 0.42)); k(Vector3(0.46, 0.016, 0.02), Vector3(0.7, 0.42, 0), Vector3(0, 0, 0.08), EISEN, Color(1, 0.78, 0.42), 0.003)
	for s in [-1, 1]: dreh([[0.0, 0.0], [0.05, 0.006], [0.085, 0.03], [0.08, 0.032], [0.0, 0.01]], Vector3(0.7 + s * 0.22, 0.14 + s * 0.018, 0), 12, EISEN, Color(1, 0.78, 0.42)); for d in 3: var w := d * TAU / 3; rohr([Vector3(0.7 + s * 0.22 + cos(w) * 0.08, 0.17 + s * 0.018, sin(w) * 0.08), Vector3(0.7 + s * 0.22, 0.42 + s * 0.018, 0)], 0.003, 0.003, EISEN, W, 3)
	buch(Vector3(-0.05, 0, 0.05), 0.1, true); kerze(Vector3(0.28, 0, -0.12)); schale(Vector3(-0.55, 0, 0.0)); korb_(Vector3(-0.95, 0, 0.0), 2, 0.75); t0 = a
func _warenregal() -> void:
	var y := [0.10, 0.62, 1.10, 1.55]; _brettbau(1.9, 2.05, 0.46, y)
	for i in 4:
		var x := -0.76; while x < 0.55:
			var p := Vector3(x + 0.1, y[i] + 0.018, 0.25); var w := 0.30; match (r.randi() % 5 if i > 0 else r.randi() % 2):
				0: korb_(p + Vector3(0.06, 0, 0), r.randi() % 4, 0.85); w = 0.46
				1: kiste_klein(p + Vector3(0.08, 0, 0)); w = 0.50
				2: for j in 3: for q in 3 - j: rohr([p + Vector3(q * 0.10 + j * 0.05 - 0.02, 0.05 + j * 0.085, -0.17), p + Vector3(q * 0.10 + j * 0.05 - 0.02, 0.05 + j * 0.085, 0.17)], 0.048, 0.048, LEINEN, f(KISSEN[(q + j * 2 + i) % 6]), 9); w = 0.40
				3: for j in 2: _kr(p + Vector3(j * 0.20, 0, 0), [Color(0.72, 0.50, 0.38), Color(0.5, 0.56, 0.62)][j], 1.3); w = 0.44
				4: for j in 3: dreh([[0.0, 0.0], [0.045, 0.0], [0.05, 0.03], [0.05, 0.10], [0.02, 0.14], [0.02, 0.17], [0.026, 0.18], [0.0, 0.182]], p + Vector3(j * 0.12, 0, 0.03 * (j % 2)), 9, GLATT, [Color(0.75, 0.25, 0.22), Color(0.30, 0.55, 0.40), Color(0.35, 0.40, 0.70)][j]); w = 0.42
			x += w
func _instrument() -> void:
	# Laute an der Wand
	hw = 0.25; tf = 0.2; ho = 1.6; fest = false; ao = false; dreh([[0.0, 0.0], [0.10, 0.02], [0.155, 0.07], [0.15, 0.10], [0.0, 0.105]], Vector3(0, 1.10, 0.03), 14, HOLZ, Color(0.95, 0.72, 0.48), Vector3(PI / 2, 0, 0)); k(Vector3(0.045, 0.50, 0.03), Vector3(0, 1.48, 0.12)); k(Vector3(0.06, 0.12, 0.02), Vector3(0, 1.76, 0.10), Vector3(-0.5, 0, 0)); dreh([[0.045, 0.0], [0.0, 0.001]], Vector3(0, 1.14, 0.137), 10, GLATT, Color(0.08, 0.05, 0.04), Vector3(PI / 2, 0, 0))

# ── Tempel, Burg, Kaserne ──
func _altar() -> void:
	hw = 1.2; tf = 1.0; ho = 1.05; for s in [[2.5, 0.12, 1.1, 0.06], [2.2, 0.72, 0.8, 0.48], [2.45, 0.12, 1.0, 0.90]]: k(Vector3(s[0], s[1], s[2]), Vector3(0, s[3], 0.55), Vector3.ZERO, QUADER, W, 0.025)
	tuch(func(s, t): var z: float = lerpf(0.05, 1.45, t); return Vector3((s - 0.5) * 0.9, 0.972 if z < 1.06 else 0.972 - (z - 1.06), minf(z, 1.06) + 0.006), 6, 14, LEINEN, Color(0.92, 0.87, 0.76), Vector2(2, 3), null); for x in [-0.85, -0.68, 0.68, 0.85]: kerze(Vector3(x, 0.965, 0.5), 0.20 + 0.1 * absf(x) * r.randf())
	dreh([[0.0, 0.0], [0.09, 0.0], [0.08, 0.02], [0.02, 0.05], [0.022, 0.12], [0.085, 0.18], [0.10, 0.27], [0.088, 0.27], [0.0, 0.20]], Vector3(0, 0.975, 0.45), 14, EISEN, Color(1, 0.78, 0.40)); buch(Vector3(-0.32, 0.975, 0.6), 0.1, true)
func _opferstock() -> void: hw = 0.2; tf = 0.4; ho = 1.05; k(Vector3(0.10, 0.75, 0.10), Vector3(0, 0.40, 0.2)); k(Vector3(0.34, 0.05, 0.34), Vector3(0, 0.03, 0.2)); k(Vector3(0.30, 0.24, 0.24), Vector3(0, 0.88, 0.2)); k(Vector3(0.10, 0.008, 0.02), Vector3(0, 1.002, 0.2), Vector3.ZERO, GLATT, Color(0.05, 0.04, 0.04), 0.0); for y in [0.80, 0.96]: k(Vector3(0.31, 0.02, 0.25), Vector3(0, y, 0.2), Vector3.ZERO, EISEN, W, 0.003)
func _saeule() -> void: hw = 0.32; tf = 0.64; ho = 4.0; var p := Vector3(0, 0, 0.32); k(Vector3(0.64, 0.16, 0.64), p + Vector3(0, 0.08, 0), Vector3.ZERO, QUADER, W, 0.02); dreh([[0.29, 0.16], [0.30, 0.22], [0.25, 0.30], [0.235, 0.34], [0.225, 3.40], [0.24, 3.44], [0.30, 3.62], [0.31, 3.70]], p, 16, QUADER, Color(0.96, 0.93, 0.88)); k(Vector3(0.70, 0.16, 0.70), p + Vector3(0, 3.78, 0), Vector3.ZERO, QUADER, W, 0.02); k(Vector3(0.55, 2.4, 0.55), p + Vector3(0, 5.0, 0), Vector3.ZERO, QUADER, W, 0.02)
func _pfosten() -> void: hw = 0.13; tf = 0.26; ho = 3.0; var p := Vector3(0, 0, 0.13); k(Vector3(0.22, 3.4, 0.22), p + Vector3(0, 1.7, 0), Vector3.ZERO, HOLZ, null, 0.02); k(Vector3(0.34, 0.14, 0.34), p + Vector3(0, 0.07, 0), Vector3.ZERO, QUADER, W, 0.02); for w in 4: var a := w * PI / 2; k(Vector3(0.62, 0.10, 0.10), p + Vector3(cos(a) * 0.24, 2.62, -sin(a) * 0.24), Vector3(0, a, 0.80))
func _kerzenstaender() -> void:
	hw = 0.24; tf = 0.48; ho = 1.7; var p := Vector3(0, 0, 0.24); for i in 3: var a := i * TAU / 3; rohr([p + Vector3(cos(a) * 0.22, 0.01, sin(a) * 0.22), p + Vector3(cos(a) * 0.10, 0.10, sin(a) * 0.10), p + Vector3(0, 0.22, 0)], 0.016, 0.020, EISEN, W, 6)
	rohr([p + Vector3(0, 0.2, 0), p + Vector3(0, 1.45, 0)], 0.018, 0.016, EISEN, W, 7); for i in 3: var a := i * TAU / 3; rohr([p + Vector3(0, 1.20, 0), p + Vector3(cos(a) * 0.15, 1.22, sin(a) * 0.15), p + Vector3(cos(a) * 0.20, 1.36, sin(a) * 0.20)], 0.010, 0.010, EISEN, W, 5); kerze(p + Vector3(cos(a) * 0.20, 1.36, sin(a) * 0.20), 0.13)
	kerze(p + Vector3(0, 1.45, 0), 0.18)
func _wandkerze() -> void: hw = 0.12; tf = 0.2; ho = 1.9; fest = false; ao = false; k(Vector3(0.11, 0.22, 0.02), Vector3(0, 1.68, 0.012), Vector3.ZERO, EISEN, W, 0.004); rohr([Vector3(0, 1.64, 0.02), Vector3(0, 1.60, 0.10), Vector3(0, 1.67, 0.16)], 0.010, 0.010, EISEN, W, 5); kerze(Vector3(0, 1.67, 0.16), 0.12)
func _fackel() -> void: hw = 0.12; tf = 0.3; ho = 2.2; fest = false; ao = false; k(Vector3(0.10, 0.26, 0.03), Vector3(0, 1.80, 0.015), Vector3.ZERO, EISEN, W, 0.005); dreh([[0.045, 0.0], [0.055, 0.05]], Vector3(0, 1.88, 0.16), 9, EISEN, W, Vector3(0.35, 0, 0)); rohr([Vector3(0, 1.62, 0.07), Vector3(0, 2.05, 0.23)], 0.022, 0.034, HOLZ, hz * 0.7, 7); hell = 1.2; dreh([[0.034, 0.0], [0.05, 0.06], [0.04, 0.12], [0.0, 0.14]], Vector3(0, 2.02, 0.22), 8, GLATT, Color(0.9, 0.35, 0.08), Vector3(0.35, 0, 0)); hell = 0.0; flamme(Vector3(0, 2.06, 0.25), 0.27, 1.0)
func _kronleuchter() -> void:
	# hängt; y = 0 ist die Radebene
	hw = 0.8; tf = 0.1; ho = 0.1; fest = false; ao = false; for i in 18: var w := i * TAU / 18; k(Vector3(0.30, 0.08, 0.06), Vector3(cos(w), 0, sin(w)) * 0.78, Vector3(0, -w + PI / 2, 0)); if i % 3 == 0: kerze(Vector3(cos(w) * 0.78, 0.04, sin(w) * 0.78), 0.12)
	for a in [0.0, PI / 2]: k(Vector3(1.54, 0.06, 0.07), Vector3.ZERO, Vector3(0, a, 0))
	for i in 4: var w := i * PI / 2; rohr([Vector3(cos(w) * 0.7, 0.03, sin(w) * 0.7), Vector3(0, 0.85, 0)], 0.008, 0.008, EISEN, W, 4)
	rohr([Vector3(0, 0.82, 0), Vector3(0, 3.0, 0)], 0.012, 0.012, EISEN, W, 5)
func _banner() -> void: _bannerbau(Color(0.62, 0.15, 0.15), Color(0.86, 0.66, 0.32))
func _bannerblau() -> void: _bannerbau(Color(0.20, 0.30, 0.50), Color(0.90, 0.86, 0.74))
func _bannerbau(a: Color, b: Color) -> void:
	hw = 0.45; tf = 0.1; ho = 2.9; fest = false; ao = false; rohr([Vector3(-0.5, 2.85, 0.07), Vector3(0.5, 2.85, 0.07)], 0.018, 0.018, HOLZ, hz, 6); for u in [false, true]: tuch(func(s, t): return Vector3((s - 0.5) * 0.84, 2.84 - t * (1.72 + 0.28 * (1.0 - absf(s - 0.5) * 2.0)), 0.07 + 0.018 * sin(s * 11.0) * t), 12, 10, LEINEN, a, Vector2(1.6, 4), null, u)
	for e in [[0.26, b], [0.19, a], [0.11, b]]: var z: float = 0.094 + (0.30 - e[0]) * 0.05; q4(Vector3(-e[0], 1.95, z), Vector3(0, 1.95 + e[0] * 1.3, z), Vector3(e[0], 1.95, z), Vector3(0, 1.95 - e[0] * 1.3, z), Vector3(0, 0, 1), [Vector2(0, 0.5), Vector2(0.5, 0), Vector2(1, 0.5), Vector2(0.5, 1)], LEINEN, e[1])
func _wandteppich() -> void: hw = 1.1; tf = 0.08; ho = 2.7; fest = false; ao = false; rohr([Vector3(-1.1, 2.62, 0.05), Vector3(1.1, 2.62, 0.05)], 0.02, 0.02, HOLZ, hz, 6); tuch(func(s, t): return Vector3((s - 0.5) * 2.0, 2.60 - t * 1.6, 0.05 + 0.02 * sin(s * 14.0) * (0.3 + t)), 16, 4, TEPPICH, W, Vector2(1, 1))
func _teppich() -> void: hw = 1.0; tf = 1.4; ho = 0.01; fest = false; ao = false; tuch(func(s, t): return Vector3((s - 0.5) * 2.0, 0.012 + 0.006 * sin(s * 9) * sin(t * 7), t * 1.4), 6, 5, TEPPICH, Color(0.92, 0.90, 0.88), Vector2.ONE); for z in [-0.03, 1.43]: for i in 40: k(Vector3(0.012, 0.006, 0.07), Vector3(-0.98 + i * 0.0503, 0.008, z), Vector3(0, r.randf_range(-0.2, 0.2), 0), LEINEN, Color(0.92, 0.86, 0.70), 0.0)
func _laeufer() -> void: hw = 0.75; tf = 6.0; ho = 0.01; fest = false; ao = false; tuch(func(s, t): return Vector3((s - 0.5) * 1.5, 0.013, t * 6.0), 2, 8, TEPPICH, Color(0.95, 0.90, 0.88), Vector2(1, 4))
func _fellteppich() -> void:
	hw = 0.7; tf = 1.7; ho = 0.01; fest = false; ao = false; tuch(func(s, t): var w: float = 0.62 + 0.16 * cos(t * TAU * 1.5) + 0.10 * sin(t * 17); return Vector3((s - 0.5) * 2 * w, 0.012 + 0.035 * pow(sin(s * PI) * sin(t * PI), 0.6), t * 1.7), 8, 12, FELL, Color(0.86, 0.78, 0.68), Vector2(1.5, 1.8))
func _waffenstaender() -> void:
	hw = 0.8; tf = 0.45; ho = 1.6; for x in [-0.75, 0.75]: k(Vector3(0.08, 1.35, 0.08), Vector3(x, 0.67, 0.16)); k(Vector3(0.08, 0.08, 0.42), Vector3(x, 0.04, 0.2))
	k(Vector3(1.6, 0.09, 0.10), Vector3(0, 1.25, 0.16)); k(Vector3(1.6, 0.06, 0.30), Vector3(0, 0.16, 0.22))
	for i in 6:
		var x := -0.6 + i * 0.24; if i % 3 == 2: rohr([Vector3(x, 0.18, 0.28), Vector3(x, 1.95, 0.10)], 0.016, 0.014, HOLZ, hz, 6); dreh([[0.012, 0.0], [0.035, 0.05], [0.02, 0.16], [0.0, 0.26]], Vector3(x, 1.94, 0.10), 6, EISEN, W, Vector3(-0.1, 0, 0))
		else: k(Vector3(0.05, 0.86, 0.012), Vector3(x, 0.62, 0.24), Vector3(-0.10, 0, 0), EISEN, W, 0.004); k(Vector3(0.20, 0.03, 0.035), Vector3(x, 1.07, 0.195), Vector3(-0.1, 0, 0), EISEN, Color(1, 0.80, 0.45), 0.006); rohr([Vector3(x, 1.08, 0.195), Vector3(x, 1.24, 0.18)], 0.015, 0.014, FELL, Color(0.5, 0.36, 0.28), 6); dreh([[0.0, 0.0], [0.024, 0.01], [0.024, 0.035], [0.0, 0.045]], Vector3(x, 1.24, 0.18), 7, EISEN, Color(1, 0.80, 0.45))
func _schildwand() -> void:
	hw = 0.45; tf = 0.12; ho = 2.2; fest = false; ao = false; var a: Color = KISSEN[1 + r.randi() % 3]; for x in [-1, 1]: k(Vector3(0.05, 1.15, 0.012), Vector3(0, 1.75, 0.03), Vector3(0, 0, x * 0.75), EISEN, W, 0.004); k(Vector3(0.20, 0.03, 0.03), Vector3(x * 0.34, 1.39, 0.03), Vector3(0, 0, x * 0.75), EISEN, Color(1, 0.8, 0.45), 0.005)
	dreh([[0.40, 0.0], [0.42, 0.02], [0.40, 0.035], [0.22, 0.075], [0.0, 0.09]], Vector3(0, 1.75, 0.03), 20, HOLZ, a, Vector3(PI / 2, 0, 0)); dreh([[0.41, 0.028], [0.42, 0.03], [0.385, 0.045]], Vector3(0, 1.75, 0.03), 20, EISEN, W, Vector3(PI / 2, 0, 0)); dreh([[0.10, 0.08], [0.09, 0.12], [0.04, 0.15], [0.0, 0.155]], Vector3(0, 1.75, 0.03), 12, EISEN, W, Vector3(PI / 2, 0, 0))
func _ruestung() -> void:
	hw = 0.35; tf = 0.6; ho = 1.85; var p := Vector3(0, 0, 0.3); k(Vector3(0.5, 0.06, 0.4), p + Vector3(0, 0.03, 0)); rohr([p, p + Vector3(0, 1.6, 0)], 0.03, 0.03, HOLZ, hz, 7); k(Vector3(0.55, 0.05, 0.05), p + Vector3(0, 1.40, 0)); var e := Color(1, 1, 1)
	var a := unter(p, 0, 1.0); t0 = t0.scaled_local(Vector3(1.0, 1.0, 0.72)); dreh([[0.17, 0.92], [0.19, 1.05], [0.235, 1.22], [0.24, 1.36], [0.16, 1.46], [0.09, 1.50]], Vector3.ZERO, 14, EISEN, e); dreh([[0.27, 0.66], [0.24, 0.80], [0.175, 0.93]], Vector3.ZERO, 14, EISEN, e * 0.8); t0 = a * Transform3D(Basis(), p)
	for x in [-1, 1]: dreh([[0.0, 0.0], [0.09, 0.01], [0.13, 0.06], [0.11, 0.13], [0.0, 0.17]], Vector3(x * 0.27, 1.30, 0), 10, EISEN, e, Vector3(0, 0, -x * 0.4)); rohr([Vector3(x * 0.30, 1.32, 0), Vector3(x * 0.33, 1.05, 0.03), Vector3(x * 0.31, 0.82, 0.08)], 0.06, 0.05, EISEN, e * 0.85, 8)
	dreh([[0.10, 1.54], [0.125, 1.62], [0.125, 1.72], [0.09, 1.82], [0.0, 1.87]], Vector3.ZERO, 12, EISEN, e); k(Vector3(0.16, 0.018, 0.02), Vector3(0, 1.69, 0.115), Vector3.ZERO, GLATT, Color(0.04, 0.03, 0.03), 0.0); k(Vector3(0.02, 0.16, 0.02), Vector3(0, 1.66, 0.125), Vector3.ZERO, EISEN, Color(1, 0.8, 0.45), 0.004); t0 = a
func _gitter() -> void:
	# Zellengitter, 3 m breit, mit Tür
	hw = 1.5; tf = 0.1; ho = 2.6; for i in 25: var x := -1.5 + i * 0.125; rohr([Vector3(x, 0, 0.05), Vector3(x, 2.6, 0.05)], 0.014, 0.014, EISEN, Color(0.7, 0.66, 0.62), 5)
	for y in [0.08, 1.05, 2.10, 2.55]: k(Vector3(3.0, 0.06, 0.05), Vector3(0, y, 0.05), Vector3.ZERO, EISEN, Color(0.7, 0.66, 0.62), 0.006)
	k(Vector3(0.16, 0.20, 0.09), Vector3(0.42, 1.08, 0.06), Vector3.ZERO, EISEN, Color(0.9, 0.8, 0.6), 0.01)
func _ketten() -> void:
	hw = 0.4; tf = 0.15; ho = 1.8; fest = false
	for x in [-0.25, 0.25]:
		k(Vector3(0.10, 0.10, 0.03), Vector3(x, 1.7, 0.015), Vector3.ZERO, EISEN, W, 0.01)
		for i in 11: k(Vector3(0.045, 0.012, 0.02) if i % 2 else Vector3(0.02, 0.012, 0.045), Vector3(x + 0.02 * sin(i * 0.8), 1.62 - i * 0.055, 0.05), Vector3(0, 0, PI / 2), EISEN, Color(0.75, 0.65, 0.58), 0.003)
		dreh([[0.055, 0.0], [0.06, 0.02], [0.055, 0.04]], Vector3(x, 0.96, 0.06), 9, EISEN, W)
func _strohhaufen() -> void: hw = 1.0; tf = 1.2; ho = 0.6; tuch(func(s, t): var x: float = (s - 0.5) * 2; var z: float = (t - 0.5) * 2; return Vector3(x * 1.05, 0.75 * pow(maxf(0.0, 1.0 - (x * x + z * z) * 0.85), 0.8) * (0.9 + 0.15 * sin(s * 13) * sin(t * 11)), 0.6 + z * 0.65), 12, 10, STROH, Color(1.0, 0.92, 0.70), Vector2(1.6, 1.3)); for i in 40: var a := r.randf() * TAU; var d := r.randf_range(0.5, 1.15); k(Vector3(0.24, 0.008, 0.008), Vector3(cos(a) * d, 0.02 + 0.3 * maxf(0.0, 0.9 - d), 0.6 + sin(a) * d * 0.62), Vector3(0, r.randf() * 3, r.randf_range(-0.3, 0.3)), STROH, Color(1, 0.92, 0.7), 0.0)
func _futterkrippe() -> void:
	hw = 0.9; tf = 0.55; ho = 0.85; for x in [-0.8, 0.8]: k(Vector3(0.08, 0.8, 0.08), Vector3(x, 0.4, 0.12)); k(Vector3(0.08, 0.8, 0.08), Vector3(x, 0.4, 0.45)); k(Vector3(0.05, 0.36, 0.42), Vector3(x, 0.62, 0.28))
	k(Vector3(1.7, 0.36, 0.04), Vector3(0, 0.62, 0.50), Vector3(-0.15, 0, 0)); k(Vector3(1.7, 0.36, 0.04), Vector3(0, 0.62, 0.06), Vector3(0.15, 0, 0)); tuch(func(s, t): return Vector3((s - 0.5) * 1.56, 0.70 + 0.09 * sin(s * 11) * sin(t * PI), 0.08 + t * 0.4), 10, 4, STROH, Color(1, 0.92, 0.7), Vector2(1.5, 0.5))
func _bild() -> void:
	# gemaltes Bildnis: eine Landschaft in Rahmen
	hw = 0.42; tf = 0.06; ho = 2.1; fest = false; ao = false; for s in [[0.84, 0.07, 0, 1.42], [0.84, 0.07, 0, 2.02]]: k(Vector3(s[0], s[1], 0.05), Vector3(s[2], s[3], 0.03), Vector3.ZERO, HOLZ, Color(0.74, 0.62, 0.46))
	for x in [-0.40, 0.40]: k(Vector3(0.07, 0.66, 0.05), Vector3(x, 1.72, 0.03), Vector3.ZERO, HOLZ, Color(0.74, 0.62, 0.46))
	var fa := [[Color(0.62, 0.74, 0.86), Color(0.50, 0.60, 0.44)], [Color(0.86, 0.62, 0.42), Color(0.36, 0.36, 0.34)], [Color(0.34, 0.40, 0.56), Color(0.24, 0.30, 0.28)]][r.randi() % 3] as Array; k(Vector3(0.76, 0.56, 0.01), Vector3(0, 1.72, 0.018), Vector3.ZERO, GLATT, fa[0], 0.0); for i in 3: var p := r.randf() * 6; tuch(func(s, t): return Vector3((s - 0.5) * 0.76, 1.44 + (0.30 - i * 0.085 + 0.035 * sin(s * 7 + p)) * (1.0 - t), 0.025 + i * 0.001), 10, 1, GLATT, fa[1] * (1.15 + i * 0.3), Vector2(1, 0.4))

# ── Verfall ──
func _truemmer() -> void:
	hw = 0.9; tf = 1.3; ho = 0.45; for i in 26: var a := i * 2.4; var d := 0.18 * sqrt(float(i)); k(Vector3(r.randf_range(0.12, 0.38), r.randf_range(0.08, 0.22), r.randf_range(0.12, 0.30)) * (1.15 - d * 0.4), Vector3(cos(a) * d, maxf(0.05, 0.36 - d * 0.36), 0.65 + sin(a) * d * 0.75), Vector3(r.randf_range(-0.5, 0.5), r.randf() * 3, r.randf_range(-0.5, 0.5)), BRUCH if i % 4 else ZIEGEL, Color(0.80, 0.78, 0.76), 0.03)
	k(Vector3(1.9, 0.14, 0.16), Vector3(0.1, 0.42, 0.6), Vector3(0.1, 0.5, 0.28), HOLZ, hz * 0.7, 0.02); k(Vector3(1.3, 0.05, 0.18), Vector3(-0.3, 0.32, 0.8), Vector3(0.2, -0.7, -0.18), HOLZ, hz * 0.8)
func _kipptisch() -> void:
	hw = 0.9; tf = 0.9; ho = 0.9; var a := unter(Vector3(0, 0.44, 0.62)); t0 = t0 * Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.12), Vector3.ZERO); _platte(1.7, 0.86, 0.0, 0.0); for x in [-0.7, 0.7]: for z in [-0.26, 0.26]: k(Vector3(0.08, 0.62, 0.08), Vector3(x, -0.35, z)); 
	t0 = a; hw = 0.9; tf = 0.9; _kr(Vector3(0.5, 0.06, 0.85)); teller(Vector3(-0.4, 0.0, 0.95), 3)
func _kaputtstuhl() -> void: hw = 0.4; tf = 0.7; ho = 0.35; fest = false; var a := unter(Vector3(0, 0.05, 0.3), 0.5); k(Vector3(0.44, 0.04, 0.42), Vector3(0, 0.12, 0), Vector3(0.35, 0, 0.2)); k(Vector3(0.045, 0.95, 0.045), Vector3(0.25, 0.03, 0.1), Vector3(PI / 2, 0.4, 0)); k(Vector3(0.045, 0.43, 0.045), Vector3(-0.2, 0.0, 0.3), Vector3(0, 0.8, PI / 2)); k(Vector3(0.38, 0.075, 0.022), Vector3(-0.1, 0.0, -0.3), Vector3(PI / 2, 0.9, 0)); t0 = a
func _kaputtbett() -> void:
	_bett(); ho = 0.8
	for i in v.size(): if v[i].z > 1.2 and v[i].y > 0.1: v[i].y = maxf(0.03, v[i].y - (v[i].z - 1.2) * 0.42)
	for i in c.size(): var a := c[i]; var g := a.get_luminance(); c[i] = Color(a.r * 0.45 + g * 0.35, a.g * 0.45 + g * 0.35, a.b * 0.45 + g * 0.33, a.a)
func _puppe() -> void: hw = 0.15; tf = 0.3; ho = 0.35; fest = false; dreh([[0.0, 0.0], [0.09, 0.0], [0.05, 0.13], [0.03, 0.16], [0.0, 0.16]], Vector3(0, 0, 0.15), 8, LEINEN, Color(0.70, 0.24, 0.22)); dreh([[0.0, 0.0], [0.04, 0.015], [0.05, 0.05], [0.03, 0.09], [0.0, 0.10]], Vector3(0, 0.15, 0.15), 8, LEINEN, Color(0.94, 0.84, 0.70)); for x in [-1, 1]: rohr([Vector3(x * 0.03, 0.14, 0.15), Vector3(x * 0.10, 0.07, 0.18)], 0.014, 0.012, LEINEN, Color(0.94, 0.84, 0.70), 5); k(Vector3(0.012, 0.012, 0.004), Vector3(x * 0.018, 0.21, 0.198), Vector3.ZERO, GLATT, Color(0.05, 0.05, 0.05), 0.0)
func _schaukelpferd() -> void:
	hw = 0.25; tf = 0.95; ho = 0.75; for x in [-0.14, 0.14]: rohr([Vector3(x, 0.13, 0.05), Vector3(x, 0.04, 0.25), Vector3(x, 0.02, 0.47), Vector3(x, 0.04, 0.70), Vector3(x, 0.13, 0.90)], 0.022, 0.022, HOLZ, hz, 6); for z in [0.26, 0.66]: k(Vector3(0.04, 0.34, 0.05), Vector3(x * 0.8, 0.20, z), Vector3((z - 0.46) * 0.8, 0, -x * 0.8))
	k(Vector3(0.18, 0.20, 0.55), Vector3(0, 0.46, 0.46), Vector3.ZERO, HOLZ, null, 0.05); k(Vector3(0.10, 0.34, 0.15), Vector3(0, 0.63, 0.76), Vector3(0.4, 0, 0), HOLZ, null, 0.03); k(Vector3(0.09, 0.12, 0.25), Vector3(0, 0.75, 0.88), Vector3(0.35, 0, 0), HOLZ, null, 0.03); for i in 5: rohr([Vector3(0, 0.80 - i * 0.05, 0.74 - i * 0.03), Vector3(0.05 * (1 if i % 2 else -1), 0.74 - i * 0.05, 0.68 - i * 0.03)], 0.012, 0.004, LEINEN, Color(0.85, 0.7, 0.45), 4)
func _katze() -> void:
	# schläft zusammengerollt
	hw = 0.2; tf = 0.4; ho = 0.2; fest = false; var fa := [Color(0.80, 0.52, 0.32), Color(0.30, 0.28, 0.28), Color(0.86, 0.82, 0.76)][r.randi() % 3] as Color; tuch(func(s, t): var a: float = s * TAU; var b: float = t * PI * 0.5; return Vector3(cos(a) * cos(b) * 0.19, sin(b) * 0.13, 0.2 + sin(a) * cos(b) * 0.155), 14, 5, FELL, fa, Vector2(1.2, 0.4))
	dreh([[0.0, 0.0], [0.045, 0.01], [0.058, 0.045], [0.04, 0.08], [0.0, 0.09]], Vector3(0.13, 0.04, 0.30), 9, FELL, fa); for x in [-1, 1]: dreh([[0.016, 0.0], [0.0, 0.035]], Vector3(0.13 + x * 0.028, 0.115, 0.295), 4, FELL, fa * 0.8)
	var pk := []; for i in 9: var a := 0.4 + i * 0.32; pk.append(Vector3(cos(a) * 0.215, 0.03, 0.2 + sin(a) * 0.185)); 
	rohr(pk, 0.024, 0.014, FELL, fa * 0.9, 6)

# ── Kleine Stücke zum Ablegen auf Tischen ──
func _brief() -> void: hw = 0.1; tf = 0.2; ho = 0.02; fest = false; ao = false; zettel(Vector3(0, 0, 0.1), 0.3)
func _offenbuch() -> void: hw = 0.16; tf = 0.24; ho = 0.04; fest = false; ao = false; buch(Vector3(0, 0, 0.12), 0.0, true)
func _kelle() -> void: hw = 0.1; tf = 0.1; ho = 1.7; fest = false; ao = false; rohr([Vector3(0, 1.75, 0.05), Vector3(0, 1.30, 0.05)], 0.011, 0.014, EISEN, W, 7); dreh([[0.0, 0.0], [0.05, 0.012], [0.075, 0.05], [0.068, 0.05], [0.0, 0.02]], Vector3(0, 1.24, 0.09), 12, EISEN, W, Vector3(0.9, 0, 0))
func _hammer() -> void: hw = 0.2; tf = 0.3; ho = 0.1; fest = false; ao = false; rohr([Vector3(-0.18, 0.02, 0.1), Vector3(0.18, 0.03, 0.12)], 0.014, 0.017, HOLZ, hz, 7); k(Vector3(0.06, 0.06, 0.15), Vector3(-0.17, 0.035, 0.1), Vector3.ZERO, EISEN, W, 0.008)
func _ring() -> void: hw = 0.05; tf = 0.1; ho = 0.02; fest = false; ao = false; hell = 0.6; dreh([[0.014, 0.0], [0.019, 0.003], [0.014, 0.006]], Vector3(0, 0, 0.05), 14, EISEN, Color(1, 0.8, 0.4)); hell = 0.0
func _schlafdecke() -> void:
	# Decke über einem Schläfer; wird auf ein Bett gelegt
	hw = 0.5; tf = 2.0; ho = 0.8; fest = false; var i := r.randi() % 5; tuch(func(s, t):
		var x: float = (s - 0.5) * 2.0; var bauch: float = maxf(0.0, 1.0 - pow(absf(x) / 0.62, 2.4)); return Vector3(x * 0.54, 0.555 + bauch * (0.27 - 0.05 * t + 0.02 * sin(t * 21.0)) + 0.012 * sin(s * 19.0 + t * 7.0) - 0.20 * pow(maxf(0.0, absf(x) - 0.86) / 0.14, 2.0), 0.60 + t * 1.38), 14, 14, LEINEN, KISSEN[1 + i], Vector2(3, 4), [KISSEN[1 + (i + 2) % 5] * 0.85, 0.5])

# ── Kleinmöbel und Wandschmuck, mit denen Räume aufgefüllt werden (raumbau.gd: _fuelle) ──
func _kasten(p: Vector3, s: Vector3, dr := 0.0) -> void:
	var a := unter(p, dr); var hb := s.x * 0.5; var ht := s.z * 0.5; k(s - Vector3(0.03, 0.0, 0.03), Vector3(0, s.y * 0.5, 0), Vector3.ZERO, DIELEN)
	for y in [0.05, s.y - 0.05]:
		for z in [-ht, ht]: k(Vector3(s.x + 0.03, 0.07, 0.025), Vector3(0, y, z))
		for x in [-hb, hb]: k(Vector3(0.025, 0.07, s.z), Vector3(x, y, 0))
	for x in [-hb + 0.04, hb - 0.04]: for z in [-ht - 0.012, ht + 0.012]: k(Vector3(0.06, s.y, 0.02), Vector3(x, s.y * 0.5, z))
	t0 = a
func _kistenstapel() -> void:
	hw = 0.62; tf = 0.72; ho = 1.25; _kasten(Vector3(-0.30, 0, 0.34), Vector3(0.56, 0.48, 0.56), 0.05); _kasten(Vector3(0.32, 0, 0.32), Vector3(0.50, 0.42, 0.52), -0.08); _kasten(Vector3(-0.18, 0.49, 0.32), Vector3(0.50, 0.40, 0.46), r.randf_range(-0.2, 0.2))
	if r.randf() < 0.6: _kasten(Vector3(-0.15, 0.90, 0.30), Vector3(0.34, 0.26, 0.32), 0.3)
	korb_(Vector3(0.36, 0.43, 0.32), r.randi() % 4, 0.75)
func _krugreihe() -> void: hw = 0.42; tf = 0.34; ho = 0.45; fest = false; for i in 3: _kr(Vector3(-0.26 + i * 0.26, 0, 0.16 + 0.04 * (i % 2)), [Color(0.72, 0.50, 0.38), Color(0.62, 0.60, 0.56), Color(0.50, 0.56, 0.62)][(i + r.randi()) % 3], 1.45 + 0.35 * r.randf())
func _besen() -> void:
	hw = 0.16; tf = 0.36; ho = 1.4; fest = false; rohr([Vector3(0.0, 0.26, 0.28), Vector3(0.04, 1.45, 0.05)], 0.014, 0.012, HOLZ, f(hz)); dreh([[0.10, 0.0], [0.085, 0.12], [0.03, 0.30], [0.0, 0.30]], Vector3(0, 0.0, 0.29), 9, STROH, Color(0.92, 0.76, 0.48), Vector3(-0.12, 0, 0)); dreh([[0.05, 0.0], [0.05, 0.03]], Vector3(0, 0.22, 0.275), 9, EISEN)
func _heugabel() -> void:
	hw = 0.45; tf = 0.34; ho = 1.45; fest = false; rohr([Vector3(-0.15, 0.40, 0.24), Vector3(-0.10, 1.62, 0.04)], 0.016, 0.014, HOLZ, f(hz)); for x in [-0.09, 0.0, 0.09]: rohr([Vector3(-0.15, 0.42, 0.24), Vector3(-0.15 + x, 0.30, 0.26), Vector3(-0.155 + x, 0.01, 0.30)], 0.009, 0.005, EISEN, W, 5)
	rohr([Vector3(0.22, 0.32, 0.25), Vector3(0.17, 1.40, 0.04)], 0.017, 0.015, HOLZ, f(hz)); k(Vector3(0.22, 0.30, 0.012), Vector3(0.225, 0.17, 0.27), Vector3(0.18, 0, 0), EISEN, W, 0.004)
func _waschzuber() -> void:
	hw = 0.42; tf = 0.84; ho = 0.48; dreh([[0.0, 0.02], [0.33, 0.0], [0.40, 0.42], [0.375, 0.42], [0.34, 0.30], [0.0, 0.30]], Vector3(0, 0, 0.42), 18, HOLZ, f(hz), Vector3.ZERO, false); for y in [0.08, 0.33]: dreh([[0.337 + y * 0.166, y - 0.016], [0.342 + y * 0.166, y + 0.016]], Vector3(0, 0, 0.42), 18, EISEN, W)
	dreh([[0.0, 0.0], [0.345, 0.0]], Vector3(0, 0.31, 0.42), 16, GLATT, Color(0.60, 0.72, 0.76)); tuch(func(x, z): return Vector3(-0.38 + x * 0.30, 0.445 - 0.30 * pow(absf(z - 0.5) * 2.0, 2.0), 0.20 + z * 0.40), 3, 8, LEINEN, KISSEN[r.randi() % 6], Vector2(1, 1))
func _blumentopf() -> void:
	hw = 0.26; tf = 0.52; ho = 0.75; fest = false; var p := Vector3(0, 0, 0.26); dreh([[0.0, 0.0], [0.12, 0.0], [0.17, 0.24], [0.185, 0.24], [0.185, 0.28], [0.15, 0.28], [0.14, 0.23], [0.0, 0.23]], p, 14, GLATT, f(Color(0.72, 0.42, 0.28)))
	for i in 11:
		var a := i * 2.4; var l := r.randf_range(0.16, 0.30); var hh := r.randf_range(0.28, 0.48); var e := Vector3(cos(a) * l, 0.24 + hh, sin(a) * l); rohr([p + Vector3(0, 0.23, 0), p + Vector3(e.x * 0.35, 0.24 + hh * 0.6, e.z * 0.35), p + e], 0.007, 0.004, GLATT, Color(0.34, 0.50, 0.24), 4)
		tuch(func(x, z): var b := sin(z * PI) * 0.07; return p + e * (0.55 + 0.65 * z) + Vector3(-sin(a), 0, cos(a)) * (x - 0.5) * 2.0 * b + Vector3(0, 0.03 * sin(z * PI), 0), 2, 4, GLATT, f(Color(0.38, 0.58, 0.28), 0.2)); if i % 3 == 0: dreh([[0.0, 0.0], [0.035, 0.01], [0.045, 0.03], [0.0, 0.018]], p + e, 7, GLATT, [Color(0.92, 0.48, 0.44), Color(0.96, 0.84, 0.46), Color(0.78, 0.60, 0.92)][r.randi() % 3])
func _beistelltisch() -> void:
	hw = 0.36; tf = 0.52; ho = 0.95; k(Vector3(0.70, 0.045, 0.50), Vector3(0, 0.70, 0.26), Vector3.ZERO, DIELEN); for x in [-0.29, 0.29]: for z in [0.07, 0.45]: k(Vector3(0.055, 0.68, 0.055), Vector3(x, 0.34, z))
	k(Vector3(0.60, 0.03, 0.40), Vector3(0, 0.20, 0.26), Vector3.ZERO, DIELEN); k(Vector3(0.52, 0.12, 0.03), Vector3(0, 0.61, 0.49)); dreh([[0.0, 0.0], [0.018, 0.005], [0.012, 0.022], [0.0, 0.025]], Vector3(0, 0.61, 0.505), 8, EISEN, W, Vector3(PI / 2, 0, 0))
	kerze(Vector3(-0.20, 0.725, 0.20), 0.13); buch(Vector3(0.12, 0.725, 0.24), 0.4); buch(Vector3(0.13, 0.772, 0.24), 0.15); becher(Vector3(-0.04, 0.725, 0.36)); korb_(Vector3(0.0, 0.215, 0.26), r.randi() % 4, 0.75)
func _sessel() -> void:
	hw = 0.40; tf = 0.80; ho = 1.12; var fa: Color = KISSEN[1 + r.randi() % 5]; for x in [-0.34, 0.34]: k(Vector3(0.07, 0.62, 0.07), Vector3(x, 0.31, 0.72)); k(Vector3(0.07, 1.10, 0.07), Vector3(x, 0.55, 0.10), Vector3(-0.06, 0, 0)); k(Vector3(0.085, 0.05, 0.70), Vector3(x, 0.64, 0.42))
	k(Vector3(0.66, 0.08, 0.62), Vector3(0, 0.34, 0.42)); k(Vector3(0.62, 0.13, 0.60), Vector3(0, 0.43, 0.42), Vector3.ZERO, LEINEN, fa, 0.05); k(Vector3(0.62, 0.60, 0.10), Vector3(0, 0.78, 0.14), Vector3(-0.08, 0, 0), LEINEN, fa, 0.045); k(Vector3(0.72, 0.09, 0.07), Vector3(0, 1.10, 0.07))
func _heuballen() -> void:
	hw = 0.62; tf = 0.74; ho = 0.95; for q in [[Vector3(-0.31, 0.23, 0.36), 0.03], [Vector3(0.32, 0.23, 0.36), -0.04], [Vector3(-0.02, 0.69, 0.35), 0.10]]: k(Vector3(0.60, 0.45, 0.66) if q[0].y < 0.5 else Vector3(0.95, 0.44, 0.60), q[0], Vector3(0, q[1], 0), STROH, Color(1.0, 0.90, 0.64), 0.04); for x in [-0.17, 0.17]: k(Vector3(0.022, 0.462, 0.675), q[0] + Vector3(x, 0, 0), Vector3(0, q[1], 0), LEINEN, Color(0.72, 0.56, 0.36), 0.003)
	for i in 26: var a := r.randf() * TAU; k(Vector3(0.22, 0.007, 0.007), Vector3(cos(a) * r.randf_range(0.3, 0.75), 0.012, 0.4 + absf(sin(a)) * r.randf_range(0.3, 0.6)), Vector3(0, r.randf() * PI, 0.05), STROH, Color(1.0, 0.92, 0.7), 0.001)
func _boxwand() -> void:
	hw = 0.07; tf = 2.2; ho = 1.35; for z in [0.08, 1.12, 2.12]: k(Vector3(0.12, 1.42, 0.12), Vector3(0, 0.71, z)); 
	for i in 4: k(Vector3(0.035, 0.20, 2.10), Vector3(0.0, 0.32 + i * 0.29, 1.1), Vector3.ZERO, DIELEN)
	k(Vector3(0.13, 0.06, 2.2), Vector3(0, 1.36, 1.1)); rohr([Vector3(0.03, 1.36, 1.55), Vector3(0.09, 1.0, 1.55), Vector3(0.09, 0.62, 1.58)], 0.013, 0.013, LEINEN, Color(0.74, 0.58, 0.38), 5)
func _sattelbock() -> void:
	hw = 0.34; tf = 0.95; ho = 1.15; for z in [0.16, 0.80]: for x in [-1, 1]: k(Vector3(0.06, 0.92, 0.06), Vector3(x * 0.17, 0.44, z), Vector3(0, 0, x * 0.24))
	k(Vector3(0.12, 0.10, 0.90), Vector3(0, 0.88, 0.48)); var fa := Color(0.50, 0.29, 0.17); tuch(func(s, t): var x: float = (s - 0.5) * 2.0; return Vector3(x * 0.27, 1.02 - 0.48 * pow(absf(x), 1.7) + 0.13 * pow(absf(t - 0.45) * 2.0, 2.0) * (1.0 - absf(x)), 0.20 + t * 0.56), 12, 8, FELL, fa, Vector2(1, 1)); k(Vector3(0.05, 0.13, 0.05), Vector3(0, 1.12, 0.24), Vector3(-0.2, 0, 0), FELL, fa * 0.8, 0.02)
	for x in [-1, 1]: rohr([Vector3(x * 0.27, 0.58, 0.44), Vector3(x * 0.30, 0.34, 0.44)], 0.010, 0.010, FELL, fa * 0.7, 4); rohr([Vector3(x * 0.30, 0.34, 0.44), Vector3(x * 0.30, 0.24, 0.36), Vector3(x * 0.30, 0.24, 0.52), Vector3(x * 0.30, 0.34, 0.44)], 0.008, 0.008, EISEN, W, 4)
func _wagenrad() -> void:
	hw = 0.52; tf = 0.30; ho = 1.03; fest = false; var a := unter(Vector3(0, 0.51, 0.16)); t0 = t0 * Transform3D(Basis.from_euler(Vector3(-0.17, 0, 0)), Vector3.ZERO)
	for i in 14: var w := i * TAU / 14; k(Vector3(0.235, 0.075, 0.06), Vector3(cos(w), sin(w), 0) * 0.46, Vector3(0, 0, w + PI / 2)); k(Vector3(0.24, 0.014, 0.065), Vector3(cos(w), sin(w), 0) * 0.503, Vector3(0, 0, w + PI / 2), EISEN, W, 0.003)
	for i in 8: var w := i * TAU / 8; k(Vector3(0.40, 0.04, 0.035), Vector3(cos(w), sin(w), 0) * 0.24, Vector3(0, 0, w))
	dreh([[0.0, -0.09], [0.075, -0.09], [0.09, 0.0], [0.075, 0.09], [0.0, 0.09]], Vector3.ZERO, 12, HOLZ, f(hz), Vector3(PI / 2, 0, 0)); t0 = a
func _seilrolle() -> void: hw = 0.26; tf = 0.54; ho = 0.28; fest = false; for y in 4: var pk := []; for i in 15: var a := i * TAU / 14; pk.append(Vector3(cos(a) * (0.20 + 0.012 * (y % 2)), 0.035 + y * 0.055, 0.27 + sin(a) * (0.20 + 0.012 * (y % 2)))); if i == 14: rohr(pk, 0.028, 0.028, LEINEN, Color(0.80, 0.64, 0.42), 5)
func _wandbord() -> void:
	hw = 0.55; tf = 0.26; ho = 1.95; fest = false; ao = false
	for y in [1.35, 1.72]:
		k(Vector3(1.06, 0.035, 0.22), Vector3(0, y, 0.12), Vector3.ZERO, DIELEN); for x in [-0.42, 0.42]: k(Vector3(0.035, 0.15, 0.16), Vector3(x, y - 0.09, 0.09), Vector3(0.35, 0, 0))
		var x := -0.42
		while x < 0.44:
			match r.randi() % 5:
				0: _kr(Vector3(x, y + 0.018, 0.12), [Color(0.72, 0.50, 0.38), Color(0.55, 0.62, 0.66)][r.randi() % 2], 0.95)
				1: becher(Vector3(x, y + 0.018, 0.10)); becher(Vector3(x + 0.05, y + 0.018, 0.17))
				2: buch(Vector3(x, y + 0.018, 0.12), r.randf_range(-0.3, 0.3)); buch(Vector3(x, y + 0.064, 0.12), r.randf_range(-0.3, 0.3))
				3: dreh([[0.0, 0.0], [0.05, 0.0], [0.055, 0.10], [0.035, 0.13], [0.035, 0.15], [0.0, 0.15]], Vector3(x, y + 0.018, 0.12), 10, GLATT, f([Color(0.42, 0.60, 0.42), Color(0.80, 0.55, 0.28), Color(0.44, 0.50, 0.68)][r.randi() % 3]))
				4: dreh([[0.0, 0.0], [0.03, 0.01], [0.11, 0.015], [0.12, 0.02], [0.0, 0.03]], Vector3(x, y + 0.135, 0.05), 12, GLATT, f(Color(0.84, 0.80, 0.70)), Vector3(PI / 2 - 0.2, 0, 0))
			x += r.randf_range(0.17, 0.24)
func _kraeuter() -> void:
	hw = 0.55; tf = 0.20; ho = 1.95; fest = false; ao = false; rohr([Vector3(-0.54, 1.98, 0.10), Vector3(0.54, 1.98, 0.10)], 0.016, 0.016, HOLZ, f(hz)); for x in [-0.46, 0.46]: rohr([Vector3(x, 2.0, 0.0), Vector3(x, 1.98, 0.11)], 0.010, 0.010, EISEN, W, 4)
	for i in 6:
		var x := -0.42 + i * 0.168; var fa: Color = [Color(0.44, 0.56, 0.32), Color(0.62, 0.52, 0.72), Color(0.78, 0.62, 0.34), Color(0.94, 0.92, 0.84)][r.randi() % 4]
		if i % 3 == 2: for j in 4: dreh([[0.0, 0.0], [0.028, 0.012], [0.030, 0.035], [0.008, 0.058], [0.0, 0.06]], Vector3(x + (0.018 if j % 2 else -0.018), 1.87 - j * 0.055, 0.10), 7, GLATT, Color(0.94, 0.88, 0.76)); continue
		rohr([Vector3(x, 1.98, 0.10), Vector3(x, 1.88, 0.10)], 0.007, 0.012, STROH, Color(0.8, 0.7, 0.5), 4)
		for j in 9: var a := j * 2.4; var w := 0.03 + 0.045 * r.randf(); rohr([Vector3(x, 1.89, 0.10), Vector3(x + cos(a) * w * 0.7, 1.76, 0.10 + sin(a) * w * 0.7), Vector3(x + cos(a) * w, 1.58 + 0.08 * r.randf(), 0.10 + sin(a) * w)], 0.005, 0.013, GLATT, f(fa, 0.2), 4)
func _pfannen() -> void:
	hw = 0.50; tf = 0.14; ho = 1.90; fest = false; ao = false; k(Vector3(1.0, 0.07, 0.035), Vector3(0, 1.88, 0.02))
	for i in 4:
		var x := -0.36 + i * 0.24; var g := 0.075 + 0.02 * (i % 3); rohr([Vector3(x, 1.88, 0.03), Vector3(x, 1.86, 0.07), Vector3(x, 1.64, 0.05)], 0.008, 0.010, EISEN, W, 4); dreh([[0.0, 0.0], [g, 0.0], [g * 1.15, 0.05], [g * 1.08, 0.05], [g * 0.95, 0.012], [0.0, 0.012]], Vector3(x, 1.64 - g, 0.03), 13, EISEN, Color(1.0, 0.72, 0.50) if i % 2 else W, Vector3(PI / 2, 0, 0))
func _geweih() -> void:
	hw = 0.42; tf = 0.34; ho = 2.25; fest = false; ao = false; k(Vector3(0.26, 0.36, 0.03), Vector3(0, 1.86, 0.02), Vector3.ZERO, HOLZ, null, 0.03); dreh([[0.0, 0.0], [0.055, 0.01], [0.07, 0.08], [0.045, 0.20], [0.0, 0.23]], Vector3(0, 1.93, 0.04), 10, GLATT, Color(0.90, 0.85, 0.74), Vector3(PI / 2 + 0.7, 0, 0))
	for s in [-1.0, 1.0]:
		var p := [Vector3(s * 0.03, 1.96, 0.06), Vector3(s * 0.15, 2.06, 0.12), Vector3(s * 0.30, 2.18, 0.16), Vector3(s * 0.36, 2.42, 0.18)]; rohr(p, 0.022, 0.007, GLATT, Color(0.80, 0.70, 0.54), 6); for i in [1, 2]: rohr([p[i], p[i] + Vector3(s * 0.01, 0.15, 0.08)], 0.013, 0.004, GLATT, Color(0.86, 0.78, 0.62), 5)
func _haengelaterne() -> void:
	# hängt; y = 0 ist die Mitte der Laterne
	hw = 0.14; tf = 0.28; ho = 0.2; fest = false; ao = false; for y in [-0.15, 0.13]: k(Vector3(0.22, 0.025, 0.22), Vector3(0, y, 0), Vector3.ZERO, EISEN, W, 0.005)
	for x in [-1, 1]: for z in [-1, 1]: k(Vector3(0.018, 0.28, 0.018), Vector3(x * 0.095, -0.01, z * 0.095), Vector3.ZERO, EISEN, W, 0.003)
	dreh([[0.15, 0.0], [0.05, 0.09], [0.02, 0.11], [0.0, 0.11]], Vector3(0, 0.14, 0), 8, EISEN, W, Vector3.ZERO, false); rohr([Vector3(0, 0.24, 0), Vector3(0, 3.0, 0)], 0.008, 0.008, EISEN, W, 4); hell = 1.1; dreh([[0.0, 0.0], [0.03, 0.0], [0.035, 0.10], [0.0, 0.12]], Vector3(0, -0.13, 0), 8, GLATT, Color(1.0, 0.72, 0.38)); hell = 0.0; flamme(Vector3(0, 0.02, 0), 0.11, 0.0)
func _tischlaterne() -> void: hw = 0.1; tf = 0.2; ho = 0.3; fest = false; ao = false; var a := unter(Vector3(0, 0, 0.1)); kerze(Vector3.ZERO, 0.16); kerze(Vector3(0.09, 0, 0.03), 0.10); kerze(Vector3(-0.06, 0, 0.08), 0.07); t0 = a

# ── Schloss: Säle, Küche, Gemächer, Weinkeller, Kerker ──
const GOLD := Color(1, 0.80, 0.42)
func _hochsaeule() -> void:
	hw = 0.55; tf = 1.1; ho = 7.0; var p := Vector3(0, 0, 0.55); k(Vector3(1.10, 0.26, 1.10), p + Vector3(0, 0.13, 0), Vector3.ZERO, QUADER, W, 0.03); k(Vector3(0.94, 0.16, 0.94), p + Vector3(0, 0.34, 0), Vector3.ZERO, QUADER, W, 0.04)
	dreh([[0.46, 0.42], [0.48, 0.50], [0.40, 0.60], [0.36, 0.66], [0.34, 5.70], [0.38, 5.74], [0.38, 5.84], [0.35, 5.90], [0.52, 6.36], [0.54, 6.48]], p, 18, QUADER, Color(0.97, 0.94, 0.90)); k(Vector3(1.16, 0.20, 1.16), p + Vector3(0, 6.56, 0), Vector3.ZERO, QUADER, W, 0.03); k(Vector3(0.70, 0.40, 0.70), p + Vector3(0, 6.84, 0), Vector3.ZERO, QUADER, W, 0.02)
	for i in 4:
		var a := i * PI / 2
		k(Vector3(0.12, 0.05, 0.10), p + Vector3(cos(a) * 0.38, 2.45, sin(a) * 0.38), Vector3(0, -a, 0), EISEN, W, 0.004)
		kerze(p + Vector3(cos(a) * 0.47, 2.46, sin(a) * 0.47), 0.13)
func _tuchtafel(b: float, t: float, y: float, farbe: Color) -> void:
	for s in [false, true]:
		tuch(func(u, v_): var z: float = lerpf(-0.30, t + 0.30, v_); var ueb := maxf(0.0, maxf(-z, z - t)); return Vector3((u - 0.5) * (b + 0.02), y + 0.004 - ueb * 1.05, clampf(z, -0.02, t + 0.02) + 0.012 * sin(u * 40.0) * signf(z - t * 0.5) * float(ueb > 0.02)), 24, 10, LEINEN, farbe, Vector2(b * 1.6, 3), null, s)
func _armleuchter(p: Vector3) -> void:
	dreh([[0.0, 0.0], [0.09, 0.0], [0.08, 0.02], [0.02, 0.05], [0.018, 0.30], [0.03, 0.32], [0.0, 0.34]], p, 10, EISEN, GOLD)
	for i in 5:
		var a := i * TAU / 5
		var q := p + Vector3(cos(a) * 0.17, 0.34, sin(a) * 0.17)
		rohr([p + Vector3(0, 0.24, 0), p + Vector3(cos(a) * 0.12, 0.22, sin(a) * 0.12), q], 0.009, 0.009, EISEN, GOLD, 5)
		kerze(q, 0.12)
	kerze(p + Vector3(0, 0.33, 0), 0.15)
func _pokal(p: Vector3) -> void:
	dreh([[0.0, 0.0], [0.036, 0.0], [0.030, 0.008], [0.008, 0.03], [0.009, 0.07], [0.034, 0.10], [0.040, 0.15], [0.034, 0.15], [0.0, 0.11]], p, 9, EISEN, GOLD)
func _trauben(p: Vector3) -> void:
	for i in 14:
		var a := i * 2.4
		var q := 0.022 * sqrt(float(i))
		dreh([[0.0, 0.0], [0.016, 0.008], [0.017, 0.018], [0.0, 0.030]], p + Vector3(cos(a) * q, 0.045 - i * 0.002, sin(a) * q), 6, GLATT, f(Color(0.36, 0.14, 0.34), 0.2))
func _festtafel() -> void:
	# gedeckte Festtafel: weißes Tuch, Spanferkel, Leuchter, je Seite sechs Gedecke
	hw = 3.0
	tf = 1.3
	ho = 0.79
	_platte(6.0, 1.3, 0.78, 0.65)
	for x in [-2.6, 0.0, 2.6]:
		k(Vector3(0.10, 0.70, 1.0), Vector3(x, 0.38, 0.65))
		k(Vector3(0.16, 0.08, 1.16), Vector3(x, 0.04, 0.65))
	_tuchtafel(6.0, 1.3, 0.785, Color(0.95, 0.92, 0.86)); var y := 0.792
	for s in [0.22, 1.08]:
		for i in 6:
			var x := -2.5 + i
			teller(Vector3(x, y, s))
			_pokal(Vector3(x + 0.20, y, s + (0.10 if s < 0.6 else -0.10)))
			k(Vector3(0.012, 0.004, 0.17), Vector3(x + 0.15, y + 0.003, s), Vector3.ZERO, EISEN, W, 0.001)
			k(Vector3(0.012, 0.004, 0.17), Vector3(x - 0.15, y + 0.003, s), Vector3.ZERO, EISEN, W, 0.001)
	for x in [-1.85, 1.85]:
		_armleuchter(Vector3(x, y, 0.65))
	dreh([[0.0, 0.0], [0.30, 0.0], [0.33, 0.015], [0.0, 0.012]], Vector3(0, y, 0.65), 18, EISEN, Color(0.95, 0.93, 0.88)); var br := Color(0.62, 0.34, 0.18)
	dreh([[0.0, -0.27], [0.08, -0.25], [0.125, -0.12], [0.13, 0.06], [0.10, 0.20], [0.075, 0.28], [0.045, 0.37], [0.04, 0.40], [0.0, 0.40]], Vector3(0, y + 0.13, 0.65), 12, GLATT, br, Vector3(0, 0, -PI / 2))
	apfel(Vector3(0.43, y + 0.10, 0.65))
	for s in [-1, 1]:
		k(Vector3(0.02, 0.06, 0.05), Vector3(0.25, y + 0.21, 0.65 + s * 0.05), Vector3(0.3 * s, 0, 0.4), GLATT, br, 0.008)
		for x in [-0.14, 0.14]:
			k(Vector3(0.13, 0.05, 0.05), Vector3(x + 0.06, y + 0.04, 0.65 + s * 0.11), Vector3.ZERO, GLATT, br, 0.02)
	for x in [-2.55, 1.15]:
		schale(Vector3(x, y, 0.66))
		_trauben(Vector3(x + 0.06, y + 0.06, 0.66))
	for x in [-1.2, 2.5]:
		brot(Vector3(x, y, 0.62), 1.3)
		kaese(Vector3(x + 0.24, y, 0.74))
	for x in [-0.72, 0.78]:
		_kr(Vector3(x, y, 0.58), Color(0.66, 0.62, 0.56), 1.15)
func _buffet() -> void:
	hw = 2.0
	tf = 0.9
	ho = 0.95
	_platte(4.0, 0.9, 0.92, 0.45)
	for x in [-1.8, 1.8]:
		k(Vector3(0.10, 0.86, 0.76), Vector3(x, 0.45, 0.45))
	_tuchtafel(4.0, 0.9, 0.925, Color(0.62, 0.16, 0.18))
	var y := 0.934
	_armleuchter(Vector3(-0.9, y, 0.32))
	_armleuchter(Vector3(0.9, y, 0.32))
	for i in 9:
		_pokal(Vector3(-1.75 + (i % 3) * 0.11, y, 0.42 + (i / 3) * 0.12))
		teller(Vector3(1.5, y + i * 0.012, 0.35), 0)
	schale(Vector3(0.0, y, 0.45)); _trauben(Vector3(0.05, y + 0.06, 0.47)); kaese(Vector3(-0.45, y, 0.58)); brot(Vector3(0.45, y, 0.58)); _kr(Vector3(-1.3, y, 0.35), Color(0.70, 0.66, 0.58), 1.3); _kr(Vector3(1.15, y, 0.62), Color(0.60, 0.44, 0.34), 1.2)
	for i in 3:
		dreh([[0.0, 0.0], [0.16 - i * 0.045, 0.0], [0.16 - i * 0.045, 0.07], [0.0, 0.075]], Vector3(1.75, y + i * 0.072, 0.62), 14, GLATT, Color(0.98, 0.90, 0.80) if i % 2 == 0 else Color(0.86, 0.52, 0.52))
func _kuechentisch() -> void:
	# mitten in der Arbeit: Teig, Messer, Gemüse, gerupftes Huhn
	hw = 1.3
	tf = 1.0
	ho = 0.88
	_platte(2.6, 1.0, 0.86, 0.5, 0.08)
	for x in [-1.15, 1.15]:
		for z in [0.12, 0.88]:
			k(Vector3(0.12, 0.78, 0.12), Vector3(x, 0.39, z))
	k(Vector3(2.3, 0.04, 0.8), Vector3(0, 0.22, 0.5), Vector3.ZERO, DIELEN)
	for i in 3:
		_kr(Vector3(-0.8 + i * 0.35, 0.24, 0.45), f(Color(0.72, 0.50, 0.38), 0.2), 1.3)
	korb_(Vector3(0.6, 0.24, 0.5), 1, 0.9)
	var y := 0.862; k(Vector3(0.55, 0.03, 0.36), Vector3(-0.75, y + 0.015, 0.62), Vector3(0, 0.12, 0), HOLZ, hz * 1.15); k(Vector3(0.05, 0.006, 0.24), Vector3(-0.55, y + 0.036, 0.62), Vector3(0, 0.5, 0), EISEN, W, 0.001); k(Vector3(0.03, 0.03, 0.11), Vector3(-0.47, y + 0.042, 0.77), Vector3(0, 0.5, 0), HOLZ, hz * 0.5)
	for i in 7:
		var a := i * 0.9
		dreh([[0.0, 0.0], [0.020, 0.01], [0.014, 0.12], [0.0, 0.15]], Vector3(-0.92 + i * 0.05, y + 0.05, 0.52 + 0.03 * (i % 3)), 6, GLATT, f(Color(0.90, 0.46, 0.16)), Vector3(PI / 2, a * 0.3, 0))
	for i in 5:
		dreh([[0.0, 0.0], [0.04, 0.015], [0.045, 0.05], [0.0, 0.085]], Vector3(-0.25 + i * 0.085, y, 0.82 - 0.05 * (i % 2)), 8, GLATT, f(Color(0.62, 0.68, 0.34), 0.2))
	dreh([[0.0, 0.0], [0.15, 0.0], [0.17, 0.03], [0.13, 0.08], [0.0, 0.10]], Vector3(0.25, y, 0.35), 14, GLATT, Color(0.98, 0.92, 0.78)); rohr([Vector3(0.02, y + 0.03, 0.62), Vector3(0.50, y + 0.03, 0.68)], 0.028, 0.028, HOLZ, hz * 1.2, 8); dreh([[0.0, 0.0], [0.34, 0.0], [0.0, 0.004]], Vector3(0.28, y, 0.45), 14, GLATT, Color(1, 0.98, 0.94))
	dreh([[0.0, -0.13], [0.07, -0.10], [0.095, 0.0], [0.07, 0.10], [0.0, 0.14]], Vector3(0.90, y + 0.09, 0.50), 10, GLATT, Color(0.96, 0.78, 0.66), Vector3(0, 0.4, PI / 2))
	for s in [-1, 1]:
		rohr([Vector3(1.0, y + 0.08, 0.50 + s * 0.05), Vector3(1.10, y + 0.12, 0.50 + s * 0.09)], 0.026, 0.012, GLATT, Color(0.96, 0.78, 0.66), 6)
	dreh([[0.0, 0.0], [0.09, 0.0], [0.14, 0.09], [0.13, 0.09], [0.0, 0.03]], Vector3(1.05, y, 0.84), 12, HOLZ, f(hz)); kerze(Vector3(-1.15, y, 0.25), 0.12); becher(Vector3(0.65, y, 0.85))
func _schinken() -> void:
	# Stange unter der Decke mit Schinken, Würsten und Zwiebelzöpfen; y = 0 ist die Decke
	hw = 1.1
	tf = 0.3
	ho = 0.1
	fest = false
	ao = false
	rohr([Vector3(-1.1, -0.5, 0.15), Vector3(1.1, -0.5, 0.15)], 0.022, 0.022, HOLZ, hz, 7)
	for x in [-0.95, 0.95]:
		rohr([Vector3(x, 0, 0.15), Vector3(x, -0.5, 0.15)], 0.01, 0.01, EISEN, W, 5)
	for i in 6:
		var x := -0.8 + i * 0.32; rohr([Vector3(x, -0.5, 0.15), Vector3(x, -0.68, 0.15)], 0.006, 0.006, LEINEN, W, 4)
		if i % 3 == 0: dreh([[0.0, -0.44], [0.10, -0.38], [0.125, -0.22], [0.07, -0.06], [0.03, 0.0], [0.0, 0.0]], Vector3(x, -0.68, 0.15), 10, GLATT, f(Color(0.62, 0.32, 0.22)))
		elif i % 3 == 1:
			for j in 4:
				rohr([Vector3(x - 0.04 + j * 0.03, -0.68, 0.15), Vector3(x - 0.07 + j * 0.045, -0.86, 0.17), Vector3(x - 0.04 + j * 0.03, -1.02 - 0.03 * j, 0.15)], 0.017, 0.017, GLATT, f(Color(0.52, 0.24, 0.18)), 6)
		else: for j in 7: dreh([[0.0, 0.0], [0.035, 0.015], [0.038, 0.035], [0.0, 0.065]], Vector3(x + 0.035 * (1 if j % 2 else -1), -0.75 - j * 0.05, 0.15 + 0.02 * (j % 3)), 7, GLATT, f(Color(0.88, 0.62, 0.36)))
func _schreibtisch() -> void:
	hw = 0.95
	tf = 0.85
	ho = 0.95
	_platte(1.9, 0.8, 0.80, 0.42)
	for s in [-1, 1]:
		k(Vector3(0.50, 0.70, 0.66), Vector3(s * 0.66, 0.40, 0.40), Vector3.ZERO, DIELEN)
		for i in 3:
			k(Vector3(0.42, 0.18, 0.02), Vector3(s * 0.66, 0.18 + i * 0.22, 0.74), Vector3.ZERO, HOLZ, hz * 1.08)
			dreh([[0.0, 0.0], [0.016, 0.0], [0.0, 0.02]], Vector3(s * 0.66, 0.18 + i * 0.22, 0.752), 7, EISEN, GOLD, Vector3(PI / 2, 0, 0))
	var y := 0.803
	tuch(func(a, b): return Vector3(-0.42 + a * 0.70, y + 0.004 + 0.02 * pow(absf(a - 0.5) * 2.0, 6.0), 0.18 + b * 0.46), 10, 3, GLATT, Color(0.93, 0.84, 0.64), Vector2.ONE, null, true)
	for i in 5:
		k(Vector3(0.08 + 0.02 * i, 0.001, 0.006), Vector3(-0.28 + i * 0.09, y + 0.007, 0.30 + 0.05 * i), Vector3(0, i * 1.1, 0), GLATT, Color(0.34, 0.20, 0.12), 0.0)
	dreh([[0.0, 0.0], [0.032, 0.0], [0.030, 0.04], [0.014, 0.05], [0.014, 0.06], [0.0, 0.06]], Vector3(0.42, y, 0.28), 9, GLATT, Color(0.10, 0.12, 0.20)); rohr([Vector3(0.42, y + 0.05, 0.28), Vector3(0.52, y + 0.30, 0.20)], 0.004, 0.022, GLATT, Color(0.95, 0.95, 0.92), 5); buch(Vector3(0.66, y, 0.30), 0.2); buch(Vector3(0.65, y + 0.047, 0.30), -0.15); buch(Vector3(0.67, y + 0.094, 0.31), 0.4); buch(Vector3(0.45, y, 0.58), 0.1, true); _armleuchter(Vector3(-0.72, y, 0.26)); k(Vector3(0.05, 0.05, 0.05), Vector3(-0.60, y + 0.03, 0.62), Vector3(0, 0.4, 0), GLATT, Color(0.62, 0.10, 0.10))
func _globus() -> void:
	hw = 0.36
	tf = 0.72
	ho = 1.15
	var p := Vector3(0, 0, 0.36)
	for i in 3:
		var a := i * TAU / 3
		rohr([p + Vector3(cos(a) * 0.30, 0.0, sin(a) * 0.30), p + Vector3(cos(a) * 0.06, 0.42, sin(a) * 0.06)], 0.022, 0.026, HOLZ, hz, 7)
	dreh([[0.03, 0.40], [0.03, 0.50], [0.0, 0.52]], p, 8, HOLZ, hz)
	var pr := []
	for i in 11:
		var a := -PI / 2 + i * PI / 10
		pr.append([cos(a) * 0.29, sin(a) * 0.29])
	dreh(pr, p + Vector3(0, 0.82, 0), 20, GLATT, Color(0.42, 0.58, 0.62), Vector3(0.4, 0, 0))
	for i in 12:
		var a := i * TAU / 12
		k(Vector3(0.16, 0.035, 0.02), p + Vector3(cos(a) * 0.335, 0.82, sin(a) * 0.335), Vector3(0, -a + PI / 2, 0), EISEN, GOLD, 0.004)
	for i in 9:
		var v3 := Vector3(sin(i * 2.4) * 0.8, cos(i * 1.7) * 0.6, cos(i * 2.4) * 0.8).normalized()
		dreh([[0.0, 0.004], [0.06 + 0.03 * (i % 3), 0.0]], p + Vector3(0, 0.82, 0) + v3 * 0.287, 7, GLATT, Color(0.72, 0.62, 0.36), Basis(Quaternion(Vector3.UP, v3)).get_euler())
func _harfe() -> void:
	hw = 0.45; tf = 0.5; ho = 1.75; k(Vector3(0.80, 0.10, 0.36), Vector3(0.0, 0.05, 0.25), Vector3.ZERO, HOLZ, hz, 0.03); rohr([Vector3(0.36, 0.08, 0.25), Vector3(0.36, 1.62, 0.25), Vector3(0.30, 1.72, 0.25)], 0.032, 0.026, EISEN, GOLD, 9); rohr([Vector3(-0.30, 0.10, 0.25), Vector3(-0.36, 1.20, 0.25)], 0.085, 0.045, HOLZ, Color(0.95, 0.68, 0.42), 9)
	rohr([Vector3(-0.36, 1.20, 0.25), Vector3(-0.22, 1.38, 0.25), Vector3(0.02, 1.40, 0.25), Vector3(0.18, 1.58, 0.25), Vector3(0.32, 1.72, 0.25)], 0.036, 0.030, EISEN, GOLD, 8)
	for i in 14:
		var a := i / 13.0
		var oben := Vector3(lerpf(-0.30, 0.28, a), 1.34 + 0.30 * a * a, 0.25)
		rohr([Vector3(lerpf(-0.31, -0.20, 1.0 - a) + 0.04, lerpf(1.05, 0.18, a), 0.25), oben], 0.0025, 0.0025, EISEN, Color(1, 0.95, 0.8) if i % 7 else Color(0.8, 0.2, 0.2), 3)
func _trommel() -> void:
	hw = 0.34
	tf = 0.68
	ho = 0.72
	var p := Vector3(0, 0, 0.34)
	dreh([[0.0, 0.08], [0.32, 0.08], [0.32, 0.62], [0.0, 0.625]], p, 18, LEINEN, Color(0.62, 0.18, 0.18), Vector3.ZERO, false)
	for y in [0.10, 0.60]:
		dreh([[0.335, y - 0.03], [0.335, y + 0.03]], p, 18, HOLZ, hz)
	dreh([[0.0, 0.64], [0.325, 0.632]], p, 16, GLATT, Color(0.94, 0.88, 0.74))
	for i in 8:
		var a := i * TAU / 8
		rohr([p + Vector3(cos(a) * 0.34, 0.12, sin(a) * 0.34), p + Vector3(cos(a + 0.39) * 0.34, 0.60, sin(a + 0.39) * 0.34)], 0.005, 0.005, LEINEN, W, 4)
	for s in [-1, 1]:
		rohr([p + Vector3(0.05 * s, 0.66, -0.12), p + Vector3(0.12 * s, 0.68, 0.18)], 0.009, 0.012, HOLZ, hz * 1.2, 5)
func _diwan() -> void:
	hw = 1.0; tf = 0.85; ho = 0.98; var fa: Color = KISSEN[1 + r.randi() % 5]; k(Vector3(1.96, 0.16, 0.78), Vector3(0, 0.26, 0.42)); k(Vector3(1.84, 0.18, 0.72), Vector3(0, 0.40, 0.45), Vector3.ZERO, LEINEN, fa, 0.06); k(Vector3(1.90, 0.52, 0.14), Vector3(0, 0.70, 0.12), Vector3(-0.10, 0, 0), LEINEN, fa, 0.06); k(Vector3(2.0, 0.07, 0.09), Vector3(0, 0.96, 0.07), Vector3.ZERO, HOLZ, hz, 0.03)
	for s in [-1, 1]:
		dreh([[0.0, -0.36], [0.11, -0.35], [0.11, 0.35], [0.0, 0.36]], Vector3(s * 0.92, 0.60, 0.44), 10, LEINEN, fa, Vector3(PI / 2, 0, 0))
		for z in [0.08, 0.78]:
			k(Vector3(0.07, 0.20, 0.07), Vector3(s * 0.90, 0.10, z))
		k(Vector3(0.36, 0.34, 0.12), Vector3(s * 0.55, 0.64, 0.24), Vector3(-0.3, s * 0.3, 0.1), LEINEN, KISSEN[(1 + r.randi()) % 6], 0.05)
func _spiegel() -> void:
	hw = 0.42
	tf = 0.45
	ho = 1.95
	for s in [-1, 1]:
		k(Vector3(0.07, 1.80, 0.07), Vector3(s * 0.38, 0.95, 0.20), Vector3(-0.05, 0, 0))
		k(Vector3(0.09, 0.07, 0.44), Vector3(s * 0.38, 0.04, 0.22))
	k(Vector3(0.80, 0.10, 0.07), Vector3(0, 1.88, 0.15), Vector3.ZERO, EISEN, GOLD)
	k(Vector3(0.80, 0.06, 0.06), Vector3(0, 0.36, 0.22), Vector3.ZERO, EISEN, GOLD)
	k(Vector3(0.68, 1.46, 0.02), Vector3(0, 1.12, 0.19), Vector3(-0.05, 0, 0), EISEN, Color(1.25, 1.30, 1.36), 0.002)
func _schminktisch() -> void:
	hw = 0.60
	tf = 0.55
	ho = 1.60
	_platte(1.2, 0.5, 0.74, 0.27)
	for x in [-0.52, 0.52]:
		for z in [0.08, 0.46]:
			k(Vector3(0.06, 0.70, 0.06), Vector3(x, 0.35, z))
	k(Vector3(0.50, 0.70, 0.03), Vector3(0, 1.18, 0.09), Vector3(-0.06, 0, 0), EISEN, GOLD)
	k(Vector3(0.42, 0.62, 0.02), Vector3(0, 1.18, 0.112), Vector3(-0.06, 0, 0), EISEN, Color(1.25, 1.3, 1.36), 0.002)
	for i in 4:
		dreh([[0.0, 0.0], [0.022, 0.0], [0.026, 0.05], [0.008, 0.07], [0.012, 0.09], [0.0, 0.092]], Vector3(-0.45 + i * 0.08, 0.745, 0.18 + 0.05 * (i % 2)), 8, GLATT, [Color(0.7, 0.3, 0.4), Color(0.4, 0.6, 0.7), Color(0.8, 0.7, 0.4), Color(0.5, 0.7, 0.5)][i])
	k(Vector3(0.10, 0.012, 0.05), Vector3(0.25, 0.75, 0.34), Vector3(0, 0.4, 0), GLATT, Color(0.92, 0.86, 0.72))
	kerze(Vector3(0.45, 0.745, 0.18), 0.12)
	k(Vector3(0.18, 0.09, 0.13), Vector3(0.36, 0.79, 0.20), Vector3(0, -0.2, 0), HOLZ, Color(0.9, 0.55, 0.4))
	dreh([[0.0, 0.0], [0.19, 0.0], [0.20, 0.42], [0.0, 0.46]], Vector3(0, 0, 0.80), 12, LEINEN, KISSEN[1 + r.randi() % 5])
func _badewanne() -> void:
	hw = 0.98
	tf = 1.05
	ho = 0.70
	var a := t0
	t0 = t0 * Transform3D(Basis.from_scale(Vector3(1.7, 1, 1)), Vector3(0, 0, 0.52))
	dreh([[0.0, 0.03], [0.46, 0.0], [0.53, 0.62], [0.49, 0.64], [0.44, 0.46], [0.0, 0.46]], Vector3.ZERO, 22, HOLZ, f(hz), Vector3.ZERO, false)
	for y in [0.12, 0.50]:
		dreh([[0.478 + y * 0.11, y - 0.02], [0.480 + y * 0.11, y + 0.02]], Vector3.ZERO, 22, EISEN, W)
	dreh([[0.0, 0.49], [0.46, 0.49]], Vector3.ZERO, 18, GLATT, Color(0.72, 0.84, 0.88))
	t0 = a
	for i in 26:
		dreh([[0.0, 0.0], [0.05, 0.02], [0.0, 0.05]], Vector3(r.randf_range(-0.6, 0.6), 0.485, 0.52 + r.randf_range(-0.28, 0.28)), 6, GLATT, Color(1, 1, 1))
	tuch(func(x, z): return Vector3(0.45 + x * 0.34, 0.655 - 0.26 * pow(absf(z - 0.5) * 2.0, 2.0), 0.86 + z * 0.24), 3, 8, LEINEN, Color(0.95, 0.93, 0.88), Vector2(1, 1))
func _kleider() -> void:
	# abgelegte Kleider, ein Paar Stiefel
	hw = 0.45
	tf = 0.7
	ho = 0.12
	fest = false
	for i in 3:
		var p1 := r.randf() * 6
		var fa: Color = KISSEN[r.randi() % 6] * 0.9
		var ox := -0.2 + i * 0.18
		tuch(func(x, z): return Vector3(ox + (x - 0.5) * 0.55, 0.03 + 0.05 * absf(sin(x * 7.0 + p1) * cos(z * 6.0 + p1)) * sin(x * PI) * sin(z * PI) * 2.0 + i * 0.012, 0.14 + i * 0.06 + z * 0.42), 9, 8, LEINEN, fa, Vector2(1, 1), null, true)
	for s in [0, 1]:
		rohr([Vector3(0.36 + s * 0.10, 0.02, 0.52), Vector3(0.36 + s * 0.10, 0.26, 0.50 + s * 0.03)], 0.045, 0.055, FELL, Color(0.42, 0.28, 0.18), 8)
		k(Vector3(0.08, 0.06, 0.22), Vector3(0.36 + s * 0.10, 0.03, 0.59), Vector3.ZERO, FELL, Color(0.40, 0.26, 0.17), 0.025)
func _spielzeug() -> void:
	hw = 0.5
	tf = 0.8
	ho = 0.14
	fest = false
	for i in 7:
		k(Vector3.ONE * 0.09, Vector3(-0.3 + 0.10 * (i % 4), 0.045 + 0.09 * float(i > 3 and i < 6), 0.25 + 0.02 * (i % 3)), Vector3(0, i * 0.35, 0), HOLZ, KISSEN[1 + i % 5])
	for i in 4:
		rohr([Vector3(0.2 + i * 0.07, 0.0, 0.5), Vector3(0.2 + i * 0.07, 0.10, 0.5)], 0.018, 0.012, GLATT, KISSEN[1 + (i % 2) * 2], 7)
	dreh([[0.0, 0.0], [0.07, 0.04], [0.075, 0.075], [0.05, 0.13], [0.0, 0.15]], Vector3(-0.15, 0, 0.62), 10, LEINEN, Color(0.72, 0.30, 0.26))
func _schachtisch() -> void:
	hw = 0.40
	tf = 0.80
	ho = 0.95
	var p := Vector3(0, 0, 0.40)
	dreh([[0.0, 0.0], [0.24, 0.0], [0.22, 0.04], [0.05, 0.10], [0.05, 0.66], [0.16, 0.70], [0.0, 0.71]], p, 12, HOLZ, hz)
	k(Vector3(0.78, 0.05, 0.78), p + Vector3(0, 0.73, 0))
	for i in 64:
		if (i + i / 8) % 2 == 0:
			k(Vector3(0.068, 0.004, 0.068), p + Vector3(-0.238 + (i % 8) * 0.068, 0.757, -0.238 + (i / 8) * 0.068), Vector3.ZERO, GLATT, Color(0.94, 0.86, 0.68), 0.0)
	for i in 15:
		var q := r.randi() % 64
		dreh([[0.0, 0.0], [0.022, 0.0], [0.010, 0.02], [0.008, 0.05], [0.015, 0.065], [0.0, 0.085]], p + Vector3(-0.238 + (q % 8) * 0.068, 0.757, -0.238 + (q / 8) * 0.068), 7, GLATT, Color(0.95, 0.90, 0.78) if i % 2 else Color(0.22, 0.14, 0.10))
	_pokal(p + Vector3(0.33, 0.755, 0.30))
func _staffelei() -> void:
	hw = 0.45
	tf = 0.70
	ho = 1.75
	for x in [-0.36, 0.36]:
		rohr([Vector3(x, 0, 0.62), Vector3(x * 0.25, 1.75, 0.20)], 0.022, 0.018, HOLZ, hz, 6)
	rohr([Vector3(0, 0, 0.05), Vector3(0, 1.70, 0.20)], 0.022, 0.018, HOLZ, hz, 6)
	k(Vector3(0.80, 0.04, 0.10), Vector3(0, 0.72, 0.50))
	k(Vector3(0.74, 0.90, 0.03), Vector3(0, 1.18, 0.40), Vector3(-0.24, 0, 0), LEINEN, Color(0.92, 0.88, 0.78), 0.004)
	for i in 9:
		k(Vector3(0.10 + r.randf() * 0.22, 0.05 + r.randf() * 0.14, 0.004), Vector3(r.randf_range(-0.22, 0.22), 1.02 + i * 0.045, 0.418 - (i - 3.5) * 0.011 + 0.03), Vector3(-0.24, 0, r.randf_range(-0.4, 0.4)), GLATT, [Color(0.42, 0.52, 0.34), Color(0.56, 0.68, 0.80), Color(0.82, 0.62, 0.40)][i / 3], 0.001)
func _lesepult() -> void:
	hw = 0.32; tf = 0.55; ho = 1.25; k(Vector3(0.50, 0.08, 0.46), Vector3(0, 0.04, 0.27)); k(Vector3(0.11, 0.95, 0.11), Vector3(0, 0.52, 0.27)); k(Vector3(0.62, 0.05, 0.46), Vector3(0, 1.08, 0.30), Vector3(0.45, 0, 0)); var a := t0; t0 = t0 * Transform3D(Basis.from_euler(Vector3(0.45, 0, 0)), Vector3(0, 1.115, 0.30)); buch(Vector3.ZERO, 0.0, true); t0 = a; kerze(Vector3(0.26, 1.18, 0.10), 0.12)
func _grossteppich() -> void:
	hw = 1.9
	tf = 6.5
	ho = 0.01
	fest = false
	ao = false
	for q in [[3.8, 6.5, Color(0.46, 0.12, 0.13), 0.010], [3.5, 6.2, Color(0.80, 0.62, 0.34), 0.012], [3.3, 6.0, Color(0.58, 0.18, 0.18), 0.014], [2.1, 4.8, Color(0.24, 0.28, 0.42), 0.016], [1.9, 4.6, Color(0.62, 0.22, 0.20), 0.018]]:
		q4(Vector3(-q[0] * 0.5, q[3], 3.25 - q[1] * 0.5), Vector3(q[0] * 0.5, q[3], 3.25 - q[1] * 0.5), Vector3(q[0] * 0.5, q[3], 3.25 + q[1] * 0.5), Vector3(-q[0] * 0.5, q[3], 3.25 + q[1] * 0.5), Vector3.UP, [Vector2(0, 0), Vector2(q[0], 0), Vector2(q[0], q[1]), Vector2(0, q[1])], TEPPICH, q[2] * 1.5)
func _parkett() -> void:
	hw = 4.5; tf = 16.0; ho = 0.01; fest = false; ao = false; q4(Vector3(-4.5, 0.006, 0), Vector3(4.5, 0.006, 0), Vector3(4.5, 0.006, 16), Vector3(-4.5, 0.006, 16), Vector3.UP, [Vector2(0, 0), Vector2(5, 0), Vector2(5, 9), Vector2(0, 9)], DIELEN, Color(0.62, 0.44, 0.30))
	for i in 6:
		for j in 11:
			var c := Vector3(-3.6 + i * 1.44, 0.009, 0.8 + j * 1.44)
			var a := 0.70
			var fa := Color(1.0, 0.80, 0.56) if (i + j) % 2 else Color(0.80, 0.56, 0.38)
			q4(c + Vector3(-a, 0, 0), c + Vector3(0, 0, -a), c + Vector3(a, 0, 0), c + Vector3(0, 0, a), Vector3.UP, [Vector2(0, 0), Vector2(0.9, 0), Vector2(0.9, 0.9), Vector2(0, 0.9)], DIELEN, fa)
func _grossbanner() -> void:
	hw = 0.75; tf = 0.12; ho = 5.6; fest = false; ao = false; var a: Color = KISSEN[1 + r.randi() % 2]; rohr([Vector3(-0.85, 5.5, 0.09), Vector3(0.85, 5.5, 0.09)], 0.026, 0.026, EISEN, GOLD, 7)
	for q in [[1.5, 3.6, a * 0.95, 0.09], [1.16, 3.3, Color(0.90, 0.74, 0.42), 0.097], [1.06, 3.2, a * 0.85, 0.103]]:
		tuch(func(s, t): return Vector3((s - 0.5) * q[0], 5.49 - t * (q[1] + 0.45 * (1.0 - absf(s - 0.5) * 2.0)), q[3] + 0.03 * sin(s * 9.0 + 0.6) * t), 12, 12, LEINEN, q[2], Vector2(3, 7))
	dreh([[0.0, 0.0], [0.30, 0.0], [0.30, 0.012], [0.0, 0.014]], Vector3(0, 3.9, 0.125), 20, LEINEN, Color(0.95, 0.80, 0.48), Vector3(PI / 2, 0, 0)); k(Vector3(0.09, 0.80, 0.012), Vector3(0, 3.9, 0.155), Vector3(0, 0, 0.0), LEINEN, a * 0.8); k(Vector3(0.44, 0.08, 0.012), Vector3(0, 4.02, 0.156), Vector3.ZERO, LEINEN, a * 0.8)
func _gobelin() -> void:
	# großer Bildteppich: Jagd am Waldrand
	hw = 1.7; tf = 0.10; ho = 4.2; fest = false; ao = false; rohr([Vector3(-1.8, 4.3, 0.07), Vector3(1.8, 4.3, 0.07)], 0.022, 0.022, HOLZ, hz, 7); tuch(func(s, t): return Vector3((s - 0.5) * 3.4, 4.28 - t * 2.6, 0.06 + 0.02 * sin(s * 14.0) * t), 18, 8, TEPPICH, Color(0.66, 0.42, 0.30), Vector2(3.4, 2.6)); var z := 0.092
	for q in [[3.0, 2.2, Color(0.80, 0.72, 0.50)], [2.9, 2.1, Color(0.44, 0.54, 0.58)]]:
		k(Vector3(q[0], q[1], 0.008), Vector3(0, 2.98, z), Vector3.ZERO, LEINEN, q[2], 0.001)
	z += 0.006
	k(Vector3(2.9, 0.75, 0.008), Vector3(0, 2.31, z), Vector3.ZERO, LEINEN, Color(0.40, 0.50, 0.28), 0.001)
	for i in 7:
		var x := -1.3 + i * 0.43
		k(Vector3(0.06, 0.6, 0.008), Vector3(x, 2.85, z + 0.004), Vector3.ZERO, LEINEN, Color(0.34, 0.22, 0.14), 0.001)
		dreh([[0.0, 0.0], [0.26 + 0.05 * (i % 3), 0.0], [0.0, 0.006]], Vector3(x, 3.32 + 0.08 * (i % 2), z + 0.004), 10, LEINEN, Color(0.28, 0.42, 0.24), Vector3(PI / 2, 0, 0))
	for q in [[-0.5, Color(0.90, 0.86, 0.76)], [0.55, Color(0.52, 0.32, 0.20)]]:
		var x: float = q[0]
		k(Vector3(0.46, 0.20, 0.008), Vector3(x, 2.50, z + 0.012), Vector3.ZERO, LEINEN, q[1], 0.001)
		k(Vector3(0.09, 0.26, 0.008), Vector3(x + 0.25, 2.66, z + 0.012), Vector3(0, 0, -0.5), LEINEN, q[1], 0.001)
		for l in 4:
			k(Vector3(0.035, 0.24, 0.008), Vector3(x - 0.19 + l * 0.125, 2.31, z + 0.012), Vector3(0, 0, 0.2 * (l % 2) - 0.1), LEINEN, q[1], 0.001)
func _riesenfass() -> void:
	# liegendes Fass auf Böcken, Zapfhahn vorn; Achse nach vorn
	hw = 1.15; tf = 2.6; ho = 2.45; dreh([[0.0, 0.10], [0.92, 0.10], [0.95, 0.0], [1.04, 0.0], [1.10, 0.7], [1.13, 1.25], [1.10, 1.8], [1.04, 2.5], [0.95, 2.5], [0.92, 2.42], [0.0, 2.42]], Vector3(0, 1.32, 0.02), 24, DIELEN, Color(0.86, 0.64, 0.44) * f(W, 0.12), Vector3(PI / 2, 0, 0), true)
	for z in [0.12, 0.62, 1.88, 2.38]:
		dreh([[1.065 + 0.055 * sin(z / 2.5 * PI), -0.05], [1.075 + 0.055 * sin(z / 2.5 * PI), 0.05]], Vector3(0, 1.32, z), 24, EISEN, W, Vector3(PI / 2, 0, 0))
	for z in [0.45, 2.05]:
		k(Vector3(2.0, 0.26, 0.24), Vector3(0, 0.13, z))
		for s in [-1, 1]:
			k(Vector3(0.26, 0.42, 0.22), Vector3(s * 0.80, 0.42, z), Vector3(0, 0, s * 0.5))
	k(Vector3(1.5, 0.12, 0.05), Vector3(0, 1.36, 2.47)); k(Vector3(0.12, 1.4, 0.05), Vector3(0, 1.36, 2.465)); rohr([Vector3(0, 0.66, 2.42), Vector3(0, 0.64, 2.64)], 0.03, 0.026, EISEN, GOLD, 8); k(Vector3(0.10, 0.02, 0.02), Vector3(0, 0.72, 2.58), Vector3.ZERO, EISEN, GOLD, 0.004); dreh([[0.0, 0.0], [0.15, 0.0], [0.19, 0.24], [0.17, 0.24], [0.0, 0.06]], Vector3(0, 0, 2.60), 12, HOLZ, hz); k(Vector3(0.34, 0.20, 0.02), Vector3(0.42, 1.72, 2.475), Vector3.ZERO, GLATT, Color(0.92, 0.84, 0.66), 0.002)
func _flaschenregal() -> void:
	hw = 1.2
	tf = 0.45
	ho = 2.2
	for x in [-1.16, 1.16]:
		k(Vector3(0.08, 2.2, 0.42), Vector3(x, 1.1, 0.22))
	for y in [0.08, 0.62, 1.16, 1.70, 2.18]:
		k(Vector3(2.36, 0.05, 0.42), Vector3(0, y, 0.22), Vector3.ZERO, DIELEN)
	for y in 4:
		for i in 9:
			if r.randf() < 0.86:
				var fa: Color = [Color(0.16, 0.26, 0.14), Color(0.24, 0.14, 0.08), Color(0.12, 0.20, 0.22)][r.randi() % 3]
				for j in 2:
					dreh([[0.0, 0.0], [0.042, 0.0], [0.044, 0.02], [0.044, 0.20], [0.016, 0.26], [0.016, 0.33], [0.0, 0.33]], Vector3(-1.02 + i * 0.255 + j * 0.05, 0.15 + y * 0.54 + j * 0.09, 0.08), 7, GLATT, fa, Vector3(PI / 2, 0, 0))
func _probiertisch() -> void:
	_tischbau(1.3, 0.8, 0)
	for i in 4:
		_pokal(Vector3(-0.4 + i * 0.2, 0.782, 0.35 + 0.12 * (i % 2)))
	for i in 3:
		dreh([[0.0, 0.0], [0.042, 0.0], [0.044, 0.20], [0.016, 0.26], [0.016, 0.33], [0.0, 0.33]], Vector3(0.25 + i * 0.11, 0.782, 0.22 + 0.08 * (i % 2)), 8, GLATT, [Color(0.16, 0.26, 0.14), Color(0.3, 0.12, 0.10), Color(0.12, 0.20, 0.22)][i])
	kerze(Vector3(-0.5, 0.782, 0.2), 0.10)
	kaese(Vector3(-0.2, 0.782, 0.62))
func _gurtbogen() -> void:
	# Gurtbogen von Pfeiler zu Pfeiler (4,6 m); y = 0 ist der Boden
	hw = 2.3
	tf = 0.5
	ho = 3.95
	fest = false
	ao = false
	var n_ := 12
	for i in n_:
		var a := PI * i / n_
		var b := PI * (i + 1) / n_
		var p := Vector3(-cos(a) * 2.2, 2.55 + sin(a) * 1.18, 0.25)
		var q := Vector3(-cos(b) * 2.2, 2.55 + sin(b) * 1.18, 0.25)
		k(Vector3((q - p).length() + 0.05, 0.34, 0.46), (p + q) * 0.5, Vector3(0, 0, atan2(q.y - p.y, q.x - p.x)), QUADER, Color(0.94, 0.91, 0.87), 0.015)
	for i in 10:
		var x := -2.07 + i * 0.46
		var un := 2.55 + sqrt(maxf(0.0, 1.0 - pow(x / 2.2, 2.0))) * 1.18
		if 3.95 - un > 0.10:
			k(Vector3(0.46, 3.95 - un, 0.40), Vector3(x, (3.95 + un) * 0.5, 0.25), Vector3.ZERO, BRUCH, Color(0.90, 0.88, 0.85), 0.0)
func _kellerpfeiler() -> void:
	hw = 0.38; tf = 0.76; ho = 3.95; var p := Vector3(0, 0, 0.38); k(Vector3(0.76, 0.22, 0.76), p + Vector3(0, 0.11, 0), Vector3.ZERO, QUADER, W, 0.03); k(Vector3(0.58, 2.2, 0.58), p + Vector3(0, 1.3, 0), Vector3.ZERO, QUADER, Color(0.92, 0.89, 0.85), 0.04); k(Vector3(0.74, 0.20, 0.74), p + Vector3(0, 2.46, 0), Vector3.ZERO, QUADER, W, 0.04); k(Vector3(0.50, 1.4, 0.50), p + Vector3(0, 3.25, 0), Vector3.ZERO, QUADER, Color(0.90, 0.87, 0.83), 0.02)
func _mauerkopf() -> void:
	hw = 0.20; tf = 0.40; ho = 3.95; k(Vector3(0.38, 4.0, 0.38), Vector3(0, 2.0, 0.20), Vector3.ZERO, QUADER, Color(0.92, 0.90, 0.86), 0.02)
func _losewand() -> void:
	# Mauerstück, das nicht ganz passt: etwas heller, die Fuge ringsum zu tief, ein Stein steht vor
	hw = 0.9; tf = 0.30; ho = 2.2; ao = false; k(Vector3(1.86, 2.20, 0.20), Vector3(0, 1.10, 0.13), Vector3.ZERO, QUADER, Color(0.22, 0.20, 0.18), 0.0)
	for j in 6:
		var x := -0.88
		for br in ([0.44, 0.44, 0.44, 0.44] if j % 2 == 0 else [0.22, 0.44, 0.44, 0.44, 0.22]):
			k(Vector3(br - 0.012, 0.346, 0.285), Vector3(x + br * 0.5, 0.18 + j * 0.357, 0.15 + (0.045 if j == 3 and x > 0.0 and x < 0.4 else 0.0)), Vector3(0, 0, r.randf_range(-0.010, 0.010)), QUADER, f(Color(0.78, 0.74, 0.68), 0.06), 0.012)
			x += br
func _streckbank() -> void:
	hw = 0.55
	tf = 2.3
	ho = 0.95
	_tischlang()
	for z in [0.18, 2.12]:
		rohr([Vector3(-0.62, 0.86, z), Vector3(0.62, 0.86, z)], 0.085, 0.085, HOLZ, hz * 0.8, 10)
		for s in [-1, 1]:
			for i in 4:
				var a := i * PI / 4
				rohr([Vector3(s * 0.60, 0.86, z) + Vector3(0, cos(a), sin(a)) * 0.26, Vector3(s * 0.60, 0.86, z) - Vector3(0, cos(a), sin(a)) * 0.26], 0.016, 0.016, HOLZ, hz, 5)
			rohr([Vector3(s * 0.2, 0.94, z), Vector3(s * 0.2, 0.72, 1.15 + (z - 1.15) * 0.5)], 0.012, 0.012, EISEN, W, 5)
func _tischlang() -> void:
	for i in 4:
		k(Vector3(0.24, 0.05, 2.1), Vector3(-0.375 + i * 0.25, 0.70, 1.15), Vector3.ZERO, DIELEN)
	for x in [-0.45, 0.45]:
		for z in [0.2, 2.1]:
			k(Vector3(0.12, 0.72, 0.12), Vector3(x, 0.36, z))
func _schluesselbrett() -> void:
	hw = 0.5
	tf = 0.12
	ho = 1.9
	fest = false
	ao = false
	k(Vector3(1.0, 0.55, 0.04), Vector3(0, 1.62, 0.02), Vector3.ZERO, DIELEN)
	for i in 10:
		var x := -0.4 + (i % 5) * 0.2
		var y := 1.80 - (i / 5) * 0.26
		if i != 7:
			dreh([[0.026, -0.004], [0.034, -0.004], [0.034, 0.004], [0.026, 0.004]], Vector3(x, y - 0.03, 0.06), 9, EISEN, GOLD * 0.8, Vector3(PI / 2, 0, 0))
		k(Vector3(0.010, 0.13, 0.010), Vector3(x, y - 0.12, 0.06), Vector3.ZERO, EISEN, GOLD * 0.8, 0.002)
		k(Vector3(0.035, 0.03, 0.008), Vector3(x + 0.015, y - 0.17, 0.06), Vector3.ZERO, EISEN, GOLD * 0.8, 0.001)
func _seelenkerze() -> void:
	hw = 0.30; tf = 0.60; ho = 1.25; var p := Vector3(0, 0, 0.30); dreh([[0.0, 0.0], [0.30, 0.0], [0.27, 0.10], [0.14, 0.18], [0.12, 0.70], [0.24, 0.84], [0.26, 0.92], [0.0, 0.90]], p, 14, QUADER, Color(0.70, 0.74, 0.84)); hell = 1.6; dreh([[0.0, 0.0], [0.05, 0.04], [0.075, 0.12], [0.03, 0.26], [0.0, 0.34]], p + Vector3(0, 0.94, 0), 9, GLATT, Color(0.42, 0.70, 1.0)); hell = 0.0
func _goldhaufen() -> void:
	hw = 0.8
	tf = 1.5
	ho = 0.55
	dreh([[0.0, 0.50], [0.14, 0.46], [0.40, 0.24], [0.62, 0.08], [0.78, 0.0]].duplicate(), Vector3(0, 0, 0.75), 16, EISEN, Color(1, 0.76, 0.32))
	for i in 60:
		var a := r.randf() * TAU
		var q := sqrt(r.randf()) * 0.78
		dreh([[0.0, 0.0], [0.036, 0.0], [0.036, 0.009], [0.0, 0.010]], Vector3(cos(a) * q, maxf(0.01, 0.52 - q * 0.62), 0.75 + sin(a) * q), 8, EISEN, GOLD, Vector3(r.randf_range(-0.8, 0.8), 0, r.randf_range(-0.8, 0.8)))
	_pokal(Vector3(0.3, 0.30, 0.9))
	_pokal(Vector3(-0.35, 0.28, 0.7))
	for i in 5:
		dreh([[0.0, 0.0], [0.035, 0.02], [0.0, 0.05]], Vector3(r.randf_range(-0.4, 0.4), 0.34, 0.75 + r.randf_range(-0.3, 0.3)), 6, GLATT, [Color(0.8, 0.1, 0.2), Color(0.1, 0.4, 0.8), Color(0.1, 0.7, 0.3)][i % 3])

func _grossluester() -> void:
	# schwerer Lüster für hohe Säle; y = 0 ist die Decke, zwei Kerzenräder an Ketten
	hw = 1.5; tf = 0.1; ho = 0.1; fest = false; ao = false
	for q in [[1.45, -2.9, 16], [0.80, -2.2, 8]]:
		var n_: int = q[2]
		for i in n_:
			var w := i * TAU / n_
			k(Vector3(q[0] * TAU / n_ + 0.02, 0.10, 0.07), Vector3(cos(w) * q[0], q[1], sin(w) * q[0]), Vector3(0, -w + PI / 2, 0), EISEN, GOLD, 0.01)
			if i % 2 == 0:
				kerze(Vector3(cos(w) * q[0], q[1] + 0.05, sin(w) * q[0]), 0.15)
		for i in 4:
			var w := i * PI / 2 + 0.2
			rohr([Vector3(cos(w) * q[0], q[1], sin(w) * q[0]), Vector3(0, q[1] + q[0] * 0.95, 0)], 0.010, 0.010, EISEN, W, 4)
			rohr([Vector3(cos(w) * q[0], q[1], sin(w) * q[0]), Vector3(0, q[1] - 0.10, 0)], 0.018, 0.018, EISEN, GOLD, 5)
		dreh([[0.0, -0.16], [0.07, -0.08], [0.09, 0.0], [0.04, 0.08], [0.0, 0.10]], Vector3(0, q[1] - 0.10, 0), 10, EISEN, GOLD)
	rohr([Vector3(0, -2.4, 0), Vector3(0, 0.5, 0)], 0.018, 0.018, EISEN, W, 6)
