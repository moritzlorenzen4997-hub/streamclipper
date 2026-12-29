class_name KerkerTeile extends KerkerStil
# Bauteile der Dungeons. Örtlich: x quer, y hoch, z von der Wand in den Raum; Wandflächen sind 3 m breit.
const H := Moebel.HOLZ
const Q := Moebel.QUADER
const E := Moebel.EISEN
const G := Moebel.GLATT
const LE := Moebel.LEINEN
const GL := Moebel.GLAS
const W := Color.WHITE
const BRAUN := Color(0.78, 0.70, 0.60)
const KNOCHEN := Color(1.18, 1.10, 0.92)
const EIS := Color(0.78, 0.98, 1.18)
const WURZEL := Color(0.90, 0.80, 0.62)
func z_(a: float, b: float) -> float: return r.randf_range(a, b)
func gl(h: float) -> void: m.hell = h
# ── Grundformen ──
# Kasten; Fasen kosten viele Ecken und lohnen nur an großen Steinen
func kl(gr: Vector3, p: Vector3, dr := Vector3.ZERO, bild := H, farbe = null, fase := 0.0) -> void: m.k(gr, p, dr, bild, farbe, fase if fase >= 0.05 else 0.0)
func kristallbuschel(p: Vector3, g: float, f: Color, n: int, hell: float, neig := 0.55) -> void:
	gl(hell)
	for i in n:
		var a := i * 2.4 + z_(0, 0.6); var w := 0.0 if i == 0 else z_(0.25, neig); var l := g * (1.0 if i == 0 else z_(0.45, 0.8)); var d := l * z_(0.13, 0.18)
		m.dreh([[d * 0.8, -0.1], [d, l * 0.12], [d * 0.92, l * 0.72], [0.0, l]], p + Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else g * 0.16), 6, G, f * z_(0.85, 1.15), Vector3(sin(a) * w, 0, -cos(a) * w), false)
	gl(0)
func pilz(p: Vector3, g: float, hut: Color, stiel: Color, hell: float, seg := 9) -> void:
	var ne := Vector3(z_(-0.15, 0.15), z_(0, 6), z_(-0.15, 0.15)); m.dreh([[0.16 * g, -0.05], [0.10 * g, 0.3 * g], [0.09 * g, 0.85 * g]], p, seg - 2, G, stiel, ne); gl(hell)
	m.dreh([[0.06 * g, 0.72 * g], [0.50 * g, 0.74 * g], [0.56 * g, 0.80 * g], [0.44 * g, 1.0 * g], [0.20 * g, 1.13 * g], [0.0, 1.16 * g]], p, seg, G, hut, ne); gl(0)
func stein(p: Vector3, g: float, f = null) -> void: var c: Color = s.wf * 0.7 if f == null else f; m.dreh([[g * 0.9, -0.1 * g], [g, g * 0.3], [g * 0.6, g * 0.85], [0.0, g]], p, 6, Moebel.LEHM, c, Vector3(z_(-0.3, 0.3), z_(0, 6), z_(-0.3, 0.3)), false)
func schaedel(p: Vector3, g: float, rot := 0.0) -> void:
	var b := Basis(Vector3.UP, rot); m.dreh([[0.05 * g, -0.09 * g], [0.105 * g, 0.0], [0.08 * g, 0.09 * g], [0.0, 0.125 * g]], p, 6, G, KNOCHEN * z_(0.85, 1.05)); kl(Vector3(0.11, 0.08, 0.10) * g, p + b * Vector3(0, -0.09, 0.05) * g, Vector3(0, rot, 0), G, KNOCHEN * 0.9)
	for x in [-0.042, 0.042]: tafel(p + b * Vector3(x, 0.005, 0.108) * g, 0.05 * g, 0.05 * g, rot, Color(0.10, 0.08, 0.07))
# stehendes Rechteck, nach vorn gerichtet
func tafel(p: Vector3, b: float, h: float, rot: float, f: Color, bild := G) -> void:
	var x := Basis(Vector3.UP, rot) * Vector3(b * 0.5, 0, 0); var y := Vector3(0, h * 0.5, 0); m.q4(p - x - y, p + x - y, p + x + y, p - x + y, Basis(Vector3.UP, rot) * Vector3(0, 0, 1), [Vector2(0, h), Vector2(b, h), Vector2(b, 0), Vector2.ZERO], bild, f, [1, 1, 1, 1])
func knochen_(p: Vector3, l: float, dr: Vector3) -> void: m.dreh([[0.0, -0.02], [0.035, 0.0], [0.018, 0.05], [0.016, l - 0.05], [0.035, l], [0.0, l + 0.02]], p, 5, G, KNOCHEN * z_(0.8, 1.0), dr)
func zapfen_(p: Vector3, l: float, d: float, f: Color, bild := Moebel.LEHM, seg := 7) -> void: m.dreh([[0.0, -l], [d * 0.45, -l * 0.42], [d * 1.4, 0.3]], p, seg, bild, f)
func stehend(p: Vector3, l: float, d: float, f: Color, bild := Moebel.LEHM) -> void: m.dreh([[d * 1.3, -0.1], [d * 0.6, l * 0.4], [0.0, l]], p, 7, bild, f, Vector3(z_(-0.08, 0.08), z_(0, 6), z_(-0.08, 0.08)))
func bogenrippe(b: float, h: float, spitz: float, d: float, bild: int, f: Color, n := 9) -> void:
	# Bogen aus Klötzen: halbe Breite b, Kämpferhöhe h, Stich spitz
	var alt := Vector3(-b, h, 0)
	for i in range(1, n + 1):
		var t := float(i) / n; var x := -b + 2.0 * b * t; var q := absf(2.0 * t - 1.0); var y := h + spitz * (sqrt(maxf(0.0, 1.0 - q * q)) if s.bogen != "spitzbogen" else 1.0 - pow(q, 1.6)); var p := Vector3(x, y, 0); var l := alt.distance_to(p); kl(Vector3(l + 0.06, d, d * 1.1), (alt + p) * 0.5, Vector3(0, 0, atan2(p.y - alt.y, p.x - alt.x)), bild, f, 0.02); alt = p
func ranke(p: Array, r0: float, r1: float, f := WURZEL, seg := 5) -> void: m.rohr(p, r0, r1, Moebel.LEHM, f * z_(0.8, 1.15), seg)
func wand_ranke(h0: float, h1: float, x: float, dicke: float, f := WURZEL) -> void:
	var l := []; var n := 6; var a := z_(0, 6)
	for i in n + 1: var t := float(i) / n; l.append(Vector3(x + sin(a + t * 4.0) * 0.35, lerpf(h1, h0, t), 0.10 + 0.22 * sin(t * 3.0 + a) * sin(t * 3.0 + a) + t * 0.12))
	ranke(l, dicke, dicke * 0.35, f)
func schaft(prof: Array, seg: int, bild: int, f: Color, weich := true) -> void: m.dreh(prof, Vector3.ZERO, seg, bild, f, Vector3.ZERO, weich)

# ── Lampen ──
func _fackel() -> void:
	kl(Vector3(0.16, 0.34, 0.07), Vector3(0, 1.75, 0.10), Vector3.ZERO, E, W, 0.01); m.dreh([[0.026, 0.0], [0.04, 0.55], [0.062, 0.62], [0.05, 0.74], [0.0, 0.76]], Vector3(0, 1.72, 0.16), 7, H, BRAUN, Vector3(0.38, 0, 0)); m.flamme(Vector3(0, 2.42, 0.45), 0.42, 1.0); hof(Vector3(0, 2.6, 0.5), 2.0, Color(1.0, 0.42, 0.12, 0.45)); licht(Vector3(0, 2.6, 0.75))
func _laterne() -> void:
	m.rohr([Vector3(0, 2.75, 0.02), Vector3(0, 2.85, 0.35), Vector3(0, 2.7, 0.62)], 0.022, 0.018, E, W, 6); moebel("haengelaterne", Vector3(0, 2.42, 0.62), 0.0, 1.5); m.flamme(Vector3(0, 2.28, 0.62), 0.14, 0.0); hof(Vector3(0, 2.42, 0.62), 1.5, Color(1.0, 0.66, 0.25, 0.6)); licht(Vector3(0, 2.35, 0.95))
func _grubenlampe() -> void:
	kl(Vector3(0.22, 2.6, 0.2), Vector3(0, 1.3, 0.35), Vector3.ZERO, H, BRAUN * 0.9); kl(Vector3(0.10, 0.10, 0.6), Vector3(0, 2.5, 0.6), Vector3.ZERO, H, BRAUN * 0.8); gl(4.0); m.dreh([[0.0, 0.0], [0.09, 0.02], [0.10, 0.20], [0.0, 0.22]], Vector3(0, 2.12, 0.82), 8, G, Color(1.0, 0.86, 0.46)); gl(0); m.dreh([[0.12, 0.0], [0.13, 0.04], [0.03, 0.12], [0.0, 0.16]], Vector3(0, 2.32, 0.82), 8, E, W); m.dreh([[0.12, 0.0], [0.12, 0.05], [0.0, 0.05]], Vector3(0, 2.08, 0.82), 8, E, W); hof(Vector3(0, 2.22, 0.82), 1.7, Color(1.0, 0.75, 0.34, 0.65)); licht(Vector3(0, 2.2, 1.1))
func _glutschale() -> void:
	m.dreh([[0.42, 0.0], [0.30, 0.25], [0.26, 0.55], [0.55, 0.85], [0.62, 1.0], [0.52, 1.0], [0.0, 0.86]], Vector3(0, 0, 0.75), 9, Moebel.LEHM, Color(0.8, 0.70, 0.58), Vector3.ZERO, false); gl(5.0); for i in 6: stein(Vector3(cos(i * 1.05) * 0.25, 0.90, 0.75 + sin(i * 1.05) * 0.25), 0.13, Color(1.0, 0.34, 0.10)); 
	gl(0); m.flamme(Vector3(0, 0.95, 0.75), 0.85, 1.0); m.flamme(Vector3(0.12, 0.95, 0.70), 0.6, 0.9); hof(Vector3(0, 1.4, 0.75), 3.0, Color(1.0, 0.40, 0.10, 0.45)); licht(Vector3(0, 1.9, 1.0), 1.1); k._saeule(ort(Vector3(0, 0, 0.6)), 0.4)
func _blaufeuer() -> void:
	kl(Vector3(0.7, 0.25, 0.5), Vector3(0, 1.45, 0.25), Vector3.ZERO, Q, Color(0.9, 0.92, 1.0)); m.dreh([[0.10, 0.0], [0.16, 0.06], [0.34, 0.26], [0.36, 0.32], [0.28, 0.32], [0.0, 0.22]], Vector3(0, 1.57, 0.36), 10, E, W); m.flamme(Vector3(0, 1.80, 0.36), 0.62, 1.0); hof(Vector3(0, 2.1, 0.4), 2.4, Color(0.20, 0.45, 1.0, 0.55)); licht(Vector3(0, 2.4, 0.8))
func _kerzen() -> void:
	kl(Vector3(1.4, 0.14, 0.45), Vector3(0, 1.25, 0.23), Vector3.ZERO, Q, KNOCHEN * 0.85); for i in 7: m.kerze(Vector3(-0.54 + i * 0.18, 1.32, 0.22 + 0.08 * sin(i * 2.3)), z_(0.10, 0.34), false)
	schaedel(Vector3(-0.35, 1.05, 0.32), 1.2); schaedel(Vector3(0.35, 1.05, 0.32), 1.2); hof(Vector3(0, 1.65, 0.25), 1.9, Color(1.0, 0.62, 0.26, 0.55)); licht(Vector3(0, 1.95, 0.8))
func _leselampe() -> void:
	kl(Vector3(0.9, 0.08, 0.55), Vector3(0, 0.96, 0.30), Vector3.ZERO, H, BRAUN); kl(Vector3(0.8, 0.9, 0.08), Vector3(0, 0.48, 0.08), Vector3.ZERO, H, BRAUN * 0.8)
	gl(3.0); m.dreh([[0.30, 0.0], [0.26, 0.10], [0.10, 0.22], [0.0, 0.23]], Vector3(0, 1.55, 0.32), 12, G, Color(0.30, 1.0, 0.46)); gl(0); m.rohr([Vector3(0, 1.0, 0.15), Vector3(0, 1.75, 0.15), Vector3(0, 1.78, 0.32)], 0.02, 0.02, E, Color(1.2, 1.0, 0.6), 6); hof(Vector3(0, 1.55, 0.32), 2.0, Color(0.40, 1.0, 0.5, 0.42)); licht(Vector3(0, 1.9, 0.9))
func _mondloch() -> void:
	var y := 4.4; gl(3.2); m.dreh([[0.0, 0.0], [0.62, 0.02], [0.75, 0.16]], Vector3(0, y, 1.3), 10, G, Color(0.72, 0.86, 1.0), Vector3(PI, 0, 0)); gl(0); bahn(Vector3(0, y, 1.3), Vector3(0.7, 0.05, 2.1), 0.5, 1.15, Color(0.45, 0.62, 1.0, 0.34)); hof(Vector3(0.7, 0.08, 2.1), 2.6, Color(0.40, 0.55, 0.9, 0.16)); licht(Vector3(0.4, 2.6, 1.7), 1.1)
	for i in 5: ranke([Vector3(cos(i * 1.3) * 0.7, y + 0.1, 1.3 + sin(i * 1.3) * 0.7), Vector3(cos(i * 1.3) * 0.62, y - 0.4, 1.3 + sin(i * 1.3) * 0.6), Vector3(cos(i * 1.3 + 0.3) * 0.7, y - 0.9 - 0.3 * (i % 2), 1.3 + sin(i * 1.3) * 0.7)], 0.05, 0.012)
func _tageslicht() -> void:
	bahn(Vector3(0, 6.2, 0.4), Vector3(0, 0.05, 3.0), 0.9, 1.4, Color(0.85, 1.0, 0.62, 0.30)); licht(Vector3(0, 3.8, 1.6), 1.25); gl(2.4); m.q4(Vector3(-1.4, 0.95, 0.10), Vector3(1.4, 0.95, 0.10), Vector3(1.4, 5.9, 0.10), Vector3(-1.4, 5.9, 0.10), Vector3(0, 0, 1), [Vector2(0, 3), Vector2(2, 3), Vector2(2, 0), Vector2(0, 0)], GL, Color(0.80, 0.98, 0.78), [1, 1, 1, 1]); gl(0); _sprossen()
func _irrlicht() -> void:
	var p := Vector3(0, 2.1, 1.1); gl(6.0); m.dreh([[0.0, -0.09], [0.09, 0.0], [0.0, 0.11]], p, 8, G, Color(0.86, 1.0, 0.5)); gl(0); hof(p, 1.5, Color(0.72, 1.0, 0.30, 0.95)); hof(p, 3.4, Color(0.45, 0.75, 0.15, 0.30)); licht(p + Vector3(0, 0.2, 0.3)); _schilfb()
func _leuchtbluete() -> void:
	var a := z_(-0.4, 0.4); ranke([Vector3(a, -0.1, 0.3), Vector3(a - 0.2, 0.9, 0.4), Vector3(0, 1.8, 0.6), Vector3(0.1, 2.35, 1.0), Vector3(0.1, 2.15, 1.3)], 0.07, 0.03, Color(0.45, 0.72, 0.32)); var p := Vector3(0.1, 2.1, 1.32); gl(2.6)
	for i in 6: var w := i * TAU / 6; m.dreh([[0.0, 0.0], [0.13, 0.16], [0.10, 0.36], [0.0, 0.50]], p, 5, G, Color(1.0, 0.45, 0.62), Vector3(PI + 0.75 * sin(w), 0, 0.75 * cos(w)))
	m.dreh([[0.0, -0.22], [0.08, -0.12], [0.0, 0.0]], p, 7, G, Color(1.0, 0.92, 0.55)); gl(0); hof(p + Vector3(0, -0.2, 0), 2.0, Color(1.0, 0.45, 0.55, 0.55)); licht(p + Vector3(0, 0.1, 0.4))
func _honigwabe() -> void: _waben(); hof(Vector3(0, 1.7, 0.35), 3.4, Color(1.0, 0.60, 0.12, 0.42)); licht(Vector3(0, 1.9, 1.1))
func _leuchtpilz() -> void:
	for q in [[Vector3(0, 0, 0.85), 2.0], [Vector3(-0.75, 0, 0.7), 1.25], [Vector3(0.65, 0, 1.15), 0.85], [Vector3(0.95, 0, 0.55), 1.4]]: pilz(q[0], q[1], Color(0.25, 0.92, 0.86).lerp(Color(0.55, 0.45, 1.0), r.randf() * 0.5), Color(0.86, 0.92, 1.0), 1.5)
	hof(Vector3(0, 1.7, 0.9), 3.4, Color(0.15, 0.80, 0.80, 0.42)); licht(Vector3(0, 1.7, 1.5)); k._saeule(ort(Vector3(0, 0, 0.6)), 0.45)
func _wasserlicht() -> void:
	kl(Vector3(1.5, 0.2, 0.2), Vector3(0, 3.1, 0.1), Vector3.ZERO, Q, Color(0.9, 1.1, 1.05)); gl(2.8); m.dreh([[0.0, 0.0], [0.55, 0.0], [0.6, 0.06]], Vector3(0, 2.3, 0.10), 14, G, Color(0.36, 0.95, 1.0), Vector3(PI / 2, 0, 0)); gl(0); m.dreh([[0.58, 0.0], [0.62, 0.16], [0.76, 0.16], [0.80, 0.0]], Vector3(0, 2.3, 0.06), 14, Q, Color(1.0, 1.1, 1.05), Vector3(PI / 2, 0, 0)); bahn(Vector3(0, 2.6, 0.15), Vector3(0, 0.05, 2.8), 0.5, 1.1, Color(0.22, 0.75, 0.80, 0.34)); hof(Vector3(0, 2.3, 0.3), 2.8, Color(0.15, 0.70, 0.78, 0.42)); licht(Vector3(0, 2.6, 1.1))
func _ofenglut() -> void: _esse(); licht(Vector3(0, 1.7, 1.2), 1.1)
func _kristall() -> void: kristallbuschel(Vector3(0, 0, 0.8), 2.2, Color(0.80, 0.42, 1.0), 6, 1.5); hof(Vector3(0, 1.2, 0.8), 3.6, Color(0.65, 0.28, 1.0, 0.42)); licht(Vector3(0, 1.8, 1.4), 1.0, [Color(0.86, 0.50, 1.0), Color(0.52, 0.62, 1.0), Color(1.0, 0.52, 0.78)][r.randi() % 3]); k._saeule(ort(Vector3(0, 0, 0.55)), 0.45)
func _eisglut() -> void: kristallbuschel(Vector3(0, 0, 0.7), 1.9, Color(0.50, 0.86, 1.0), 5, 1.1, 0.4); hof(Vector3(0, 1.1, 0.7), 3.2, Color(0.20, 0.58, 1.0, 0.40)); licht(Vector3(0, 1.8, 1.3)); k._saeule(ort(Vector3(0, 0, 0.5)), 0.42)
func _eisleuchter() -> void:
	kl(Vector3(0.5, 0.35, 0.4), Vector3(0, 2.0, 0.2), Vector3.ZERO, Q, EIS); for x in [-0.45, 0.0, 0.45]: m.rohr([Vector3(0, 2.0, 0.35), Vector3(x * 0.7, 1.95, 0.55), Vector3(x, 2.15, 0.6)], 0.035, 0.03, E, EIS, 6); m.dreh([[0.05, 0.0], [0.12, 0.08], [0.10, 0.1], [0.0, 0.08]], Vector3(x, 2.13, 0.6), 8, E, EIS); m.flamme(Vector3(x, 2.2, 0.6), 0.26, 0.8)
	hof(Vector3(0, 2.4, 0.6), 2.6, Color(0.25, 0.48, 1.0, 0.45)); licht(Vector3(0, 2.6, 1.0))
func _buntglas() -> void:
	var f := _buntfenster(); bahn(Vector3(0, 5.0, 0.3), Vector3(0, 0.05, 4.2), 0.9, 1.5, Color(f.r, f.g, f.b, 0.36)); hof(Vector3(0, 0.1, 4.0), 3.2, Color(f.r, f.g, f.b, 0.16)); licht(Vector3(0, 3.0, 2.0), 1.15, f.lerp(W, 0.35))

# ── Torbögen (Öffnung 6 m breit, 4,2 m hoch) ──
func _stollen() -> void:
	for x in [-2.78, 2.78]: kl(Vector3(0.36, 4.2, 0.40), Vector3(x, 2.1, 0), Vector3(0, 0, -x * 0.012), H, BRAUN); kl(Vector3(0.2, 1.5, 0.22), Vector3(x * 0.80, 3.45, 0), Vector3(0, 0, signf(x) * -0.80), H, BRAUN * 0.85)
	kl(Vector3(6.0, 0.40, 0.44), Vector3(0, 3.95, 0), Vector3(0, 0, z_(-0.01, 0.01)), H, BRAUN)
func _holzbogen() -> void: _stollen(); kl(Vector3(1.3, 0.5, 0.07), Vector3(0.6, 3.45, 0.26), Vector3(0, 0, 0.08), Moebel.DIELEN, BRAUN * 1.2)
func _ziegelbogen() -> void:
	for x in [-2.75, 2.75]: kl(Vector3(0.55, 3.0, 0.7), Vector3(x, 1.5, 0), Vector3.ZERO, Moebel.ZIEGEL, Color(0.86, 0.78, 0.72), 0.02)
	bogenrippe(2.6, 2.95, 1.05, 0.5, Moebel.ZIEGEL, Color(0.86, 0.78, 0.72))
func _steinbogen() -> void:
	var f: Color = Color(s.wf.r, s.wf.g, s.wf.b) * 0.95
	for x in [-2.72, 2.72]: kl(Vector3(0.6, 2.75, 0.8), Vector3(x, 1.45, 0), Vector3.ZERO, Q, f, 0.03); kl(Vector3(0.8, 0.3, 1.0), Vector3(x, 0.15, 0), Vector3.ZERO, Q, f * 0.9, 0.03); kl(Vector3(0.8, 0.22, 1.0), Vector3(x, 2.9, 0), Vector3.ZERO, Q, f * 1.05, 0.03)
	bogenrippe(2.6, 2.98, 1.0, 0.55, Q, f); kl(Vector3(0.55, 0.75, 0.75), Vector3(0, 3.92, 0), Vector3.ZERO, Q, f * 1.1, 0.04)
func _spitzbogen() -> void:
	var f := Color(0.94, 0.98, 1.10); for x in [-2.8, -2.45, 2.45, 2.8]: m.dreh([[0.24, 0.0], [0.24, 0.3], [0.14, 0.4], [0.14, 2.5], [0.22, 2.65], [0.22, 2.8]], Vector3(x, 0, 0.0), 9, Q, f)
	bogenrippe(2.6, 2.75, 1.3, 0.34, Q, f, 10)
func _knochenbogen() -> void:
	for x in [-2.72, 2.72]: kl(Vector3(0.5, 3.0, 0.5), Vector3(x, 1.5, 0), Vector3.ZERO, Q, KNOCHEN * 0.8); for i in 6: schaedel(Vector3(x, 0.4 + i * 0.45, 0.28), 1.5); schaedel(Vector3(x, 0.4 + i * 0.45, -0.28), 1.5, PI)
	for i in 11: var a := PI * i / 10.0; schaedel(Vector3(-cos(a) * 2.6, 3.0 + sin(a) * 0.95, 0.12), 1.9); schaedel(Vector3(-cos(a) * 2.6, 3.0 + sin(a) * 0.95, -0.12), 1.9, PI)
func _wurzelbogen() -> void:
	for i in 5: var o := z_(-0.5, 0.5); var h := z_(3.4, 4.0); ranke([Vector3(-2.9 + 0.12 * i, -0.1, o), Vector3(-2.75, 1.6, o * 0.4), Vector3(-1.9, h - 0.7, -o * 0.5), Vector3(0, h, o * 0.6), Vector3(1.9, h - 0.6, -o * 0.3), Vector3(2.75, 1.7, o * 0.5), Vector3(2.9 - 0.1 * i, -0.1, -o)], z_(0.13, 0.22), z_(0.09, 0.16), WURZEL, 6)
func _wachsbogen() -> void:
	gl(0.25); for i in 13: var a := PI * i / 12.0; m.dreh([[0.0, -0.45], [0.34, -0.2], [0.42, 0.1], [0.0, 0.5]], Vector3(-cos(a) * 2.75, 0.6 + sin(a) * 3.3, z_(-0.1, 0.1)), 6, G, Color(1.0, 0.66, 0.20) * z_(0.8, 1.1), Vector3(0, 0, z_(-0.4, 0.4)), false)
	for x in [-1.6, -0.6, 0.5, 1.5]: m.dreh([[0.0, -z_(0.5, 1.1)], [0.05, -0.4], [0.03, -0.15], [0.12, 0.0]], Vector3(x, 3.75 - absf(x) * 0.25, 0), 6, G, Color(1.1, 0.62, 0.10))
	gl(0)
func _hauerbogen() -> void:
	for x in [-1, 1]: m.rohr([Vector3(x * 2.85, -0.1, 0), Vector3(x * 2.95, 1.6, 0.1), Vector3(x * 2.4, 3.0, 0.1), Vector3(x * 1.2, 3.8, 0)], 0.26, 0.05, G, KNOCHEN * 0.95, 8); kl(Vector3(0.7, 0.3, 0.7), Vector3(x * 2.85, 0.1, 0), Vector3(0, 0.3, 0), Moebel.LEHM, WURZEL)
	m.rohr([Vector3(-2.6, 2.7, 0), Vector3(0, 2.95, 0), Vector3(2.6, 2.7, 0)], 0.04, 0.04, Moebel.STROH, W, 5); for i in 5: schaedel(Vector3(-1.6 + i * 0.8, 2.66 + 0.18 * (1.0 - absf(i - 2) * 0.5), 0.05), 1.5)
func _felsbogen() -> void: for x in [-2.7, 2.7]: m.dreh([[0.55, -0.1], [0.62, 0.8], [0.46, 2.0], [0.58, 3.2], [0.9, 4.3]], Vector3(x, 0, 0), 7, Moebel.LEHM, Color(1.0, 0.88, 0.72), Vector3.ZERO, false)
func _eisenbogen() -> void:
	var f := Color(0.62, 0.86, 0.72); for x in [-2.8, 2.8]: kl(Vector3(0.14, 3.2, 0.14), Vector3(x, 1.6, 0), Vector3.ZERO, E, f)
	bogenrippe(2.8, 3.1, 0.95, 0.12, E, f, 10); for x in [-1.9, -0.95, 0.0, 0.95, 1.9]: kl(Vector3(0.05, 0.95, 0.05), Vector3(x, 3.65, 0), Vector3.ZERO, E, f)
	kl(Vector3(5.6, 0.10, 0.10), Vector3(0, 3.12, 0), Vector3.ZERO, E, f); for i in 4: _blattranke(Vector3(-2.6 + i * 1.7, 3.2, 0.05), 0.9)
func _pilzbogen() -> void: for x in [-2.75, 2.75]: pilz(Vector3(x, 0, 0), 2.9, Color(0.72, 0.50, 1.0), Color(0.80, 0.84, 1.0), 0.55, 10); pilz(Vector3(x * 0.88, 0, 0.6), 1.0, Color(0.25, 0.9, 0.85), Color(0.85, 0.9, 1.0), 1.4)
func _kristallbogen() -> void:
	for x in [-1, 1]: gl(0.7); m.dreh([[0.32, -0.2], [0.42, 0.8], [0.32, 3.4], [0.0, 4.6]], Vector3(x * 2.85, 0, 0), 6, G, Color(0.62, 0.44, 1.0), Vector3(0, 0, x * 0.30), false); gl(0); kristallbuschel(Vector3(x * 2.6, 0, 0.35), 1.2, Color(0.95, 0.5, 0.95), 4, 1.0)
func _eisbogen() -> void:
	for x in [-1, 1]: m.dreh([[0.50, -0.1], [0.42, 1.0], [0.30, 2.6], [0.55, 4.2]], Vector3(x * 2.75, 0, 0), 8, G, EIS, Vector3.ZERO)
	for i in 11: var x := -2.5 + i * 0.5; zapfen_(Vector3(x, 4.15, z_(-0.15, 0.15)), z_(0.4, 1.0) * (0.6 + absf(x) * 0.3), 0.10, EIS, G, 6)
func _eisentor() -> void:
	for x in [-2.75, 2.75]: kl(Vector3(0.5, 4.2, 0.6), Vector3(x, 2.1, 0), Vector3.ZERO, E, Color(0.9, 0.78, 0.70), 0.03); for i in 6: m.dreh([[0.05, 0.0], [0.03, 0.05], [0.0, 0.06]], Vector3(x, 0.4 + i * 0.65, 0.30), 6, E, Color(1.2, 1.0, 0.9), Vector3(PI / 2, 0, 0))
	kl(Vector3(6.0, 0.55, 0.66), Vector3(0, 3.92, 0), Vector3.ZERO, E, Color(0.9, 0.78, 0.70), 0.03); gl(3.0); kl(Vector3(3.6, 0.10, 0.68), Vector3(0, 3.92, 0), Vector3.ZERO, G, Color(1.0, 0.40, 0.10), 0.0); gl(0)
func _fallgitter() -> void:
	_steinbogen_schlicht(); for i in 13: m.rohr([Vector3(-2.4 + i * 0.4, 4.2, 0), Vector3(-2.4 + i * 0.4, 3.25, 0), Vector3(-2.4 + i * 0.4, 3.0, 0)], 0.035, 0.012, E, W, 5)
	for y in [3.5, 3.95]: kl(Vector3(5.2, 0.07, 0.07), Vector3(0, y, 0), Vector3.ZERO, E, W, 0.0)
func _steinbogen_schlicht() -> void: for x in [-2.75, 2.75]: kl(Vector3(0.55, 4.2, 0.8), Vector3(x, 2.1, 0), Vector3.ZERO, Moebel.BRUCH, Color(0.85, 0.82, 0.78), 0.03)

# ── Säulen (stehen auf Rasterecken, Radius 0,55) ──
func _tropfsaeule() -> void: var h := _hh(); schaft([[0.75, -0.1], [0.52, 0.5], [0.34, h * 0.32], [0.26, h * 0.48], [0.36, h * 0.66], [0.60, h * 0.88], [1.1, h + 0.3]], 9, Moebel.LEHM, Color(s.wf.r, s.wf.g, s.wf.b)); stehend(Vector3(0.6, 0, 0.3), 0.8, 0.2, Color(s.wf.r, s.wf.g, s.wf.b))
func _stempel() -> void: var h := _hh(); kl(Vector3(0.42, h, 0.42), Vector3(0, h / 2, 0), Vector3.ZERO, H, BRAUN); kl(Vector3(2.8, 0.34, 0.4), Vector3(0, minf(h, 4.6) - 0.3, 0), Vector3.ZERO, H, BRAUN * 0.9); for x in [-1, 1]: kl(Vector3(0.2, 1.4, 0.2), Vector3(x * 0.6, minf(h, 4.6) - 0.95, 0), Vector3(0, 0, -x * 0.75), H, BRAUN * 0.85)
func _ziegelpfeiler() -> void: var h := _hh(); kl(Vector3(0.95, h, 0.95), Vector3(0, h / 2, 0), Vector3.ZERO, Moebel.ZIEGEL, Color(0.86, 0.78, 0.72), 0.02); kl(Vector3(1.15, 0.3, 1.15), Vector3(0, 0.15, 0), Vector3.ZERO, Q, W, 0.03); kl(Vector3(1.2, 0.25, 1.2), Vector3(0, h - 0.6, 0), Vector3.ZERO, Q, W, 0.03)
func _pfeiler() -> void: var h := _hh(); kl(Vector3(0.95, h, 0.95), Vector3(0, h / 2, 0), Vector3.ZERO, Moebel.BRUCH, Color(0.82, 0.80, 0.76), 0.04); kl(Vector3(1.15, 0.25, 1.15), Vector3(0, 0.12, 0), Vector3.ZERO, Q, Color(0.8, 0.8, 0.78)); m.rohr([Vector3(0.5, 2.3, 0), Vector3(0.62, 2.25, 0), Vector3(0.62, 1.2, 0.05)], 0.025, 0.02, E, W, 5)
func _wurzelstamm() -> void:
	var h := _hh(); for i in 5: var a := i * TAU / 5; var b := a + 1.3; ranke([Vector3(cos(a) * 0.85, -0.15, sin(a) * 0.85), Vector3(cos(a) * 0.36, 0.7, sin(a) * 0.36), Vector3(cos(b) * 0.22, h * 0.5, sin(b) * 0.22), Vector3(cos(b + 0.6) * 0.45, h * 0.82, sin(b + 0.6) * 0.45), Vector3(cos(b + 0.8) * 1.2, h + 0.1, sin(b + 0.8) * 1.2)], 0.24, 0.20, WURZEL, 7)
func _wachssaeule() -> void:
	var h := _hh(); gl(0.22); var p := []; var n := 7; for i in n + 1: p.append([0.42 + 0.17 * (i % 2) + 0.3 * pow(absf(i * 2.0 / n - 1.0), 3.0), h * i / n])
	schaft(p, 8, G, Color(1.0, 0.68, 0.24)); gl(1.6); for i in 5: m.dreh([[0.0, 0.0], [0.13, 0.0], [0.15, 0.05]], Vector3(0, 1.0 + i * 0.35, 0) + Vector3(cos(i * 2.0), 0, sin(i * 2.0)) * 0.50, 6, G, Color(1.0, 0.62, 0.10), Vector3(PI / 2, -i * 2.0 + PI / 2, 0), false)
	gl(0)
func _eisensaeule() -> void:
	var h := _hh(); schaft([[0.36, 0.0], [0.36, 0.12], [0.22, 0.25], [0.13, 0.5], [0.11, h - 1.3], [0.2, h - 1.1], [0.12, h - 1.0], [0.12, h]], 9, E, Color(0.62, 0.86, 0.72)); for i in 4: var a := i * PI / 2; m.rohr([Vector3(cos(a) * 0.1, h - 1.4, sin(a) * 0.1), Vector3(cos(a) * 0.6, h - 0.7, sin(a) * 0.6), Vector3(cos(a) * 1.3, h - 0.1, sin(a) * 1.3)], 0.04, 0.03, E, Color(0.62, 0.86, 0.72), 5)
	for i in 3: _blattranke(Vector3(cos(i * 2.1) * 0.16, 0.8 + i * 1.0, sin(i * 2.1) * 0.16), 1.0)
func _riesenpilz() -> void: pilz(Vector3.ZERO, 3.9 + z_(-0.4, 0.4), [Color(0.72, 0.42, 0.95), Color(0.25, 0.75, 0.82), Color(0.92, 0.45, 0.62)][r.randi() % 3], Color(0.82, 0.84, 0.98), 0.45, 13); for i in 3: pilz(Vector3(cos(i * 2.1) * 0.6, 0, sin(i * 2.1) * 0.6), 0.6, Color(0.3, 0.95, 0.88), W, 1.3, 7)
func _marmorsaeule() -> void:
	var h := _hh(); var f := Color(1.05, 1.15, 1.12) if k.id == "bad" else Color(0.86, 0.96, 1.18)
	kl(Vector3(1.25, 0.9 if k.tiefe.size() else 0.28, 1.25), Vector3(0, 0.45 if k.tiefe.size() else 0.14, 0), Vector3.ZERO, Q, f, 0.03); schaft([[0.55, 0.28], [0.58, 0.4], [0.46, 0.5], [0.44, 1.2], [0.37, h - 0.9], [0.44, h - 0.85], [0.40, h - 0.75], [0.62, h - 0.4], [0.66, h - 0.3]], 14, G, f); kl(Vector3(1.4, 0.3, 1.4), Vector3(0, h - 0.15, 0), Vector3.ZERO, Q, f, 0.03)
func _gotiksaeule() -> void:
	var h := _hh(); var f := Color(0.92, 0.96, 1.08); m.dreh([[0.75, 0.0], [0.75, 0.25], [0.6, 0.45]], Vector3.ZERO, 8, Q, f, Vector3.ZERO, false); schaft([[0.36, 0.4], [0.34, h - 1.6], [0.5, h - 1.4], [0.5, h - 1.25], [0.62, h]], 10, Q, f)
	for i in 4: var a := i * PI / 2 + PI / 4; m.rohr([Vector3(cos(a) * 0.38, 0.4, sin(a) * 0.38), Vector3(cos(a) * 0.38, h - 1.35, sin(a) * 0.38), Vector3(cos(a) * 0.8, h - 0.5, sin(a) * 0.8), Vector3(cos(a) * 1.7, h, sin(a) * 1.7)], 0.12, 0.09, Q, f, 6)
func _knochensaeule() -> void:
	var h := _hh(); m.dreh([[0.42, 0.0], [0.38, h]], Vector3.ZERO, 8, Q, KNOCHEN * 0.75); for j in int((minf(h, 3.4) - 0.6) / 0.62): for i in 4: var a := i * TAU / 4 + j * 0.8; schaedel(Vector3(cos(a) * 0.42, 0.35 + j * 0.62, sin(a) * 0.42), 1.9, PI / 2 - a)
	for i in 8: var a := i * TAU / 8; knochen_(Vector3(cos(a) * 0.5, h - 0.9, sin(a) * 0.5), 0.8, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
func _buecherturm() -> void:
	var y := 0.0; while y < _hh() - 1.4: var h := z_(0.10, 0.22); kl(Vector3(z_(0.7, 0.95), h, z_(0.6, 0.85)), Vector3(z_(-0.06, 0.06), y + h / 2, z_(-0.06, 0.06)), Vector3(0, z_(0, 3), 0), LE, [Color(0.75, 0.30, 0.25), Color(0.30, 0.45, 0.65), Color(0.35, 0.58, 0.38), Color(0.85, 0.66, 0.35), Color(0.55, 0.35, 0.60)][r.randi() % 5]); y += h
func _schlot() -> void:
	var h := _hh(); var f := Color(0.95, 0.80, 0.72); schaft([[0.62, 0.0], [0.62, 0.3], [0.46, 0.4], [0.42, 2.0], [0.50, 2.05], [0.50, 2.25], [0.42, 2.3], [0.40, h - 1.0], [0.5, h - 0.95], [0.5, h - 0.75], [0.42, h - 0.7], [0.42, h]], 12, E, f); gl(5.0); for i in 3: kl(Vector3(0.34, 0.16, 0.05), Vector3(0, 0.75 + i * 0.26, 0.45), Vector3.ZERO, G, Color(1.0, 0.36, 0.08), 0.0)
	gl(0); hof(Vector3(0, 1.0, 0.55), 1.8, Color(1.0, 0.34, 0.06, 0.45))
func _kristallsaeule() -> void: var h := _hh(); gl(0.45); schaft([[0.40, -0.2], [0.52, 0.6], [0.44, h * 0.7], [0.56, h + 0.2]], 6, G, Color(0.72, 0.60, 1.0), false); gl(0); kristallbuschel(Vector3(0.35, 0, 0.35), 1.5, Color(0.95, 0.5, 0.95), 5, 1.0)
func _eissaeule() -> void: var h := _hh(); schaft([[0.70, -0.1], [0.46, 0.7], [0.30, h * 0.5], [0.46, h * 0.8], [0.95, h + 0.2]], 9, G, EIS); gl(0.35); schaft([[0.18, 0.2], [0.33, h * 0.5]], 6, G, Color(0.4, 0.8, 1.0)); gl(0)

# ── Wandstücke ──
func _fels() -> void: for i in 3: stein(Vector3(z_(-1.1, 1.1), 0, z_(0.2, 0.5)), z_(0.3, 0.75))
func _beute() -> void:
	moebel(["kistenstapel", "fass", "waffenstaender", "sack"][r.randi() % 4], Vector3(-0.5, 0, 0.35), z_(-0.2, 0.2)); moebel(["kiste", "sack", "korb"][r.randi() % 3], Vector3(0.75, 0, 0.45), z_(-0.6, 0.6))
func _steckbrief() -> void:
	for i in 3: var x := -0.6 + i * 0.6; kl(Vector3(0.42, 0.56, 0.02), Vector3(x, 1.7 + 0.12 * sin(i * 3.0), 0.42), Vector3(0.05, 0, z_(-0.12, 0.12)), LE, Color(1.15, 1.02, 0.74), 0.0); kl(Vector3(0.18, 0.2, 0.01), Vector3(x, 1.75 + 0.12 * sin(i * 3.0), 0.435), Vector3.ZERO, G, Color(0.35, 0.25, 0.2), 0.0)
	kl(Vector3(2.1, 0.9, 0.06), Vector3(0, 1.7, 0.38), Vector3.ZERO, Moebel.DIELEN, BRAUN)
func _fassregal() -> void:
	for y in [0.62, 1.78, 2.94]:
		for x in [-0.75, 0.75]:
			m.dreh([[0.44, 0.0], [0.53, 0.42], [0.42, 0.80], [0.0, 0.76]], Vector3(x, y, 0.05), 9, H, Color(0.90, 0.80, 0.66), Vector3(PI / 2, 0, 0)); for z in [0.70]: m.dreh([[0.49, -0.03], [0.50, 0.03]], Vector3(x, y, 0.05 + z), 10, E, W, Vector3(PI / 2, 0, 0))
			kl(Vector3(0.06, 0.10, 0.14), Vector3(x, y - 0.22, 0.9), Vector3.ZERO, H, BRAUN)
		kl(Vector3(3.0, 0.12, 0.7), Vector3(0, y - 0.56, 0.45), Vector3.ZERO, H, BRAUN * 0.8)
	for x in [-1.45, 0.0, 1.45]: kl(Vector3(0.12, 3.6, 0.12), Vector3(x, 1.8, 0.78), Vector3.ZERO, H, BRAUN * 0.8)
func _flaschen() -> void:
	for y in 5: kl(Vector3(2.4, 0.05, 0.36), Vector3(0, 0.35 + y * 0.42, 0.2), Vector3.ZERO, H, BRAUN * 0.8); for i in 9: if r.randf() < 0.8: m.dreh([[0.05, 0.0], [0.05, 0.2], [0.02, 0.34]], Vector3(-1.08 + i * 0.27, 0.45 + y * 0.42, 0.06), 5, G, [Color(0.25, 0.52, 0.30), Color(0.55, 0.22, 0.18), Color(0.35, 0.30, 0.22)][r.randi() % 3], Vector3(PI / 2, 0, 0))
	for x in [-1.2, 1.2]: kl(Vector3(0.08, 2.3, 0.38), Vector3(x, 1.15, 0.2), Vector3.ZERO, H, BRAUN * 0.8)
func _preisliste() -> void: kl(Vector3(1.4, 1.7, 0.06), Vector3(0, 1.9, 0.06), Vector3.ZERO, G, Color(0.22, 0.26, 0.24)); for i in 7: kl(Vector3(z_(0.6, 1.0), 0.05, 0.01), Vector3(-0.1, 2.5 - i * 0.2, 0.095), Vector3.ZERO, G, W * 1.1, 0.0)
func _wurzeln() -> void: for i in 4: wand_ranke(-0.1, z_(3.2, 4.4), z_(-1.2, 1.2), z_(0.06, 0.14))
func _kratzer() -> void:
	for i in 4: kl(Vector3(0.05, 1.3, 0.05), Vector3(-0.35 + i * 0.22, 1.5 + 0.1 * i, 0.30), Vector3(0, 0, 0.35), G, Color(0.18, 0.12, 0.08), 0.0)
	_fels()
func _schilf() -> void:
	for i in 11: var x := z_(-1.3, 1.3); var z := z_(0.3, 0.9); var h := z_(1.2, 2.4); var ne := z_(-0.12, 0.12); m.rohr([Vector3(x, -0.1, z), Vector3(x + ne * h, h, z + ne * 0.6)], 0.022, 0.010, G, Color(0.52, 0.72, 0.30), 4); if i % 3 == 0: m.dreh([[0.0, 0.0], [0.05, 0.03], [0.05, 0.3], [0.0, 0.33]], Vector3(x + ne * h, h, z + ne * 0.6), 6, G, Color(0.50, 0.32, 0.20))
func _malerei() -> void:
	# Höhlenmalerei: Bären und Hände in Ocker, leicht vor der Wand
	var f := Color(0.95, 0.30, 0.14); var z := 0.42; var y := z_(1.6, 2.1); kl(Vector3(2.8, 2.2, 0.04), Vector3(0, y, z - 0.05), Vector3.ZERO, Moebel.PUTZ, Color(1.05, 0.90, 0.70), 0.0); m.dreh([[0.0, 0.0], [0.48, 0.0]], Vector3(-0.25, y, z), 9, G, f, Vector3(PI / 2, 0, 0)); m.dreh([[0.0, 0.0], [0.26, 0.0]], Vector3(0.42, y + 0.32, z), 8, G, f, Vector3(PI / 2, 0, 0))
	for x in [-0.55, -0.25, 0.05, 0.25]: kl(Vector3(0.12, 0.45, 0.01), Vector3(x, y - 0.55, z), Vector3.ZERO, G, f, 0.0)
	for x in [0.32, 0.55]: m.dreh([[0.0, 0.0], [0.07, 0.0]], Vector3(x, y + 0.58, z), 6, G, f, Vector3(PI / 2, 0, 0))
	for i in 5: kl(Vector3(0.03, 0.34, 0.01), Vector3(0.88 + i * 0.09, y - 0.4 + 0.05 * (i % 3), z), Vector3(0, 0, 0.1), G, Color(0.25, 0.16, 0.12), 0.0)
func _namensstein() -> void: kl(Vector3(1.1, 1.7, 0.35), Vector3(0, 0.8, 0.5), Vector3(-0.08, 0, 0.05), Q, Color(0.8, 0.95, 0.72), 0.05); for i in 4: kl(Vector3(0.7, 0.04, 0.02), Vector3(0, 1.25 - i * 0.2, 0.71 - i * 0.015), Vector3.ZERO, G, Color(0.25, 0.3, 0.22), 0.0)
func _waben() -> void:
	for j in 4:
		for i in 4:
			if r.randf() < 0.08: continue
			var p := Vector3(-1.22 + i * 0.74 + 0.37 * (j % 2), 0.55 + j * 0.66, 0.36); var voll := r.randf() < 0.5; m.dreh([[0.32, 0.16], [0.42, 0.16], [0.43, -0.25]], p, 6, G, Color(1.0, 0.70, 0.26) * z_(0.8, 1.1), Vector3(PI / 2, 0, 0), false); gl(1.7 if voll else 0.12)
			m.dreh([[0.33, 0.08 if voll else -0.05], [0.0, 0.10 if voll else -0.05]], p, 6, G, Color(1.0, 0.60, 0.10) if voll else Color(0.62, 0.36, 0.12), Vector3(PI / 2, 0, 0), false); gl(0)
func _sprossen() -> void:
	var f := Color(0.62, 0.86, 0.72); for x in [-1.45, -0.48, 0.48, 1.45]: kl(Vector3(0.07, 5.9, 0.12), Vector3(x, 2.95, 0.12), Vector3.ZERO, E, f, 0.0)
	for y in [0.95, 2.6, 4.25, 5.85]: kl(Vector3(3.0, 0.08, 0.13), Vector3(0, y, 0.12), Vector3.ZERO, E, f, 0.0)
	kl(Vector3(3.0, 0.9, 0.24), Vector3(0, 0.45, 0.12), Vector3.ZERO, Moebel.ZIEGEL, Color(0.86, 0.80, 0.74), 0.0)
func _glasfeld() -> void:
	gl(0.85); m.q4(Vector3(-1.5, 0.95, 0.08), Vector3(1.5, 0.95, 0.08), Vector3(1.5, 6.0, 0.08), Vector3(-1.5, 6.0, 0.08), Vector3(0, 0, 1), [Vector2(0, 3), Vector2(2, 3), Vector2(2, 0), Vector2(0, 0)], GL, Color(0.62, 0.90, 0.68), [1, 1, 1, 1]); gl(0); _sprossen(); if r.randf() < 0.45: for i in 3: _blattranke(Vector3(z_(-1.2, 1.2), z_(0.9, 3.5), 0.22), z_(1.0, 1.7))
func _blattranke(p: Vector3, l: float) -> void:
	# kurze Ranke mit Blättern
	var alt := p; for i in 5: var q := p + Vector3(sin(i * 1.7 + p.x) * 0.16, l * (i + 1) / 5.0 * -1.0, 0.05 + 0.04 * sin(i * 2.0)); m.rohr([alt, q], 0.016, 0.012, G, Color(0.40, 0.62, 0.28), 3); alt = q; for e in [-1, 1]: var a := q; var b := q + Vector3(e * 0.17, -0.05, 0.08); m.q4(a, a + Vector3(e * 0.08, 0.07, 0.06), b, a + Vector3(e * 0.08, -0.09, 0.06), Vector3(0, 0.3, 1), [Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2)], G, Color(0.42, 0.86, 0.34) * z_(0.8, 1.15), [1, 1, 1, 1])
func _porlinge() -> void:
	for i in 6: var p := Vector3(z_(-1.2, 1.2), 0.5 + i * 0.55, 0.12); var g := z_(0.35, 0.75); gl(0.9 if i % 2 else 0.15); m.dreh([[0.0, -0.10 * g], [g, 0.0], [g * 0.95, 0.10 * g], [0.0, 0.32 * g]], p, 10, G, [Color(0.25, 0.85, 0.85), Color(0.85, 0.55, 0.40), Color(0.60, 0.45, 0.95)][i % 3]); gl(0)
func _mosaik() -> void:
	# Fries mit Wellenband und Rahmen
	var a := Color(0.20, 0.55, 0.70); var b := Color(1.15, 0.92, 0.45); kl(Vector3(3.0, 1.1, 0.05), Vector3(0, 1.6, 0.03), Vector3.ZERO, G, Color(0.95, 1.02, 0.98), 0.0)
	for i in 15: for j in 5: var x := -1.4 + i * 0.2; var t := sin(i * TAU / 7.5 + j * 0.9); tafel(Vector3(x, 1.2 + j * 0.2, 0.075), 0.17, 0.17, 0.0, a * (1.0 + 0.5 * t) if t > -0.2 else (b if j == 2 else Color(0.45, 0.82, 0.78)))
	for y in [1.0, 2.2]: kl(Vector3(3.0, 0.10, 0.10), Vector3(0, y, 0.05), Vector3.ZERO, Q, Color(1.0, 1.1, 1.05), 0.01)
func _wasserspeier() -> void:
	kl(Vector3(1.0, 1.2, 0.25), Vector3(0, 2.0, 0.12), Vector3.ZERO, Q, Color(1.0, 1.1, 1.05), 0.04); m.dreh([[0.0, 0.0], [0.30, 0.05], [0.34, 0.25], [0.22, 0.42], [0.08, 0.46]], Vector3(0, 2.05, 0.2), 9, G, Color(0.95, 1.05, 1.0), Vector3(PI / 2, 0, 0)); for x in [-0.13, 0.13]: m.dreh([[0.0, 0.0], [0.05, 0.02], [0.0, 0.05]], Vector3(x, 2.22, 0.50), 6, G, Color(0.1, 0.15, 0.15), Vector3(PI / 2, 0, 0))
	gl(0.5); m.rohr([Vector3(0, 1.98, 0.62), Vector3(0, 1.7, 0.85), Vector3(0, 0.9, 0.98), Vector3(0, 0.1, 1.02)], 0.05, 0.10, G, Color(0.45, 0.92, 0.95), 6); gl(0); m.dreh([[0.6, 0.0], [0.7, 0.35], [0.6, 0.36], [0.5, 0.25], [0.0, 0.24]], Vector3(0, 0, 0.95), 12, Q, Color(0.9, 1.05, 1.0)); hof(Vector3(0, 0.35, 1.0), 1.2, Color(0.4, 0.9, 0.95, 0.3))
func _grabplatte() -> void:
	for y in [0.75, 1.95]: kl(Vector3(2.5, 1.0, 0.14), Vector3(0, y, 0.07), Vector3.ZERO, Q, Color(0.98, 1.0, 1.08), 0.05); kl(Vector3(1.0, 0.36, 0.03), Vector3(0, y + 0.12, 0.155), Vector3.ZERO, E, Color(1.15, 1.0, 0.7), 0.0); for x in [-1.0, 1.0]: m.dreh([[0.10, -0.02], [0.13, 0.0], [0.10, 0.02]], Vector3(x, y - 0.1, 0.17), 8, E, W, Vector3(PI / 2, 0, 0))
	kl(Vector3(2.8, 0.14, 0.3), Vector3(0, 2.6, 0.12), Vector3.ZERO, Q, W, 0.02); if r.randf() < 0.5: m.kerze(Vector3(z_(-0.9, 0.9), 2.67, 0.16), 0.18, false)
func _trauerbanner() -> void: _tuchbanner(Color(0.32, 0.30, 0.48), Color(0.85, 0.86, 0.95), 3.8)
func _reifbanner() -> void: _tuchbanner(Color(0.36, 0.52, 0.90), Color(1.1, 1.15, 1.25), 5.4)
func _tuchbanner(a: Color, b: Color, h: float) -> void:
	m.rohr([Vector3(-0.75, h, 0.18), Vector3(0.75, h, 0.18)], 0.035, 0.035, E, Color(1.2, 1.05, 0.7), 6); m.tuch(func(u, t): return Vector3((u - 0.5) * 1.3, h - t * (h * 0.62 + 0.3 * (1.0 - absf(u - 0.5) * 2.0)), 0.18 + 0.04 * sin(u * 11.0) * t), 8, 8, LE, a, Vector2(3, 6)); m.dreh([[0.0, 0.0], [0.30, 0.0]], Vector3(0, h * 0.70, 0.245), 10, G, b, Vector3(PI / 2, 0, 0)); m.dreh([[0.0, 0.0], [0.2, 0.0]], Vector3(0, h * 0.70, 0.255), 6, G, a, Vector3(PI / 2, 0, 0), false)
func _schaedelwand() -> void:
	for y in 4:
		kl(Vector3(3.0, 0.07, 0.42), Vector3(0, 0.32 + y * 0.66, 0.21), Vector3.ZERO, Q, KNOCHEN * 0.75, 0.0); for i in 7: if r.randf() < 0.94: schaedel(Vector3(-1.26 + i * 0.42, 0.56 + y * 0.66, 0.26), 1.75, z_(-0.25, 0.25))
func _knochenfach() -> void:
	for j in 7: for i in 11: m.dreh([[0.0, 0.0], [0.115, -0.05]], Vector3(-1.38 + i * 0.27 + 0.13 * (j % 2), 0.35 + j * 0.25, 0.30), 5, G, KNOCHEN * z_(0.7, 1.0), Vector3(PI / 2, 0, 0))
	kl(Vector3(3.0, 0.12, 0.4), Vector3(0, 2.05, 0.2), Vector3.ZERO, Q, KNOCHEN * 0.8, 0.02); for i in 4: schaedel(Vector3(-1.1 + i * 0.73, 2.32, 0.24), 1.9)
func _regalwand() -> void:
	# Bücherwand in voller Höhe mit Leiter
	var h := 5.4; m.q4(Vector3(-1.45, 0.25, 0.22), Vector3(1.45, 0.25, 0.22), Vector3(1.45, h, 0.22), Vector3(-1.45, h, 0.22), Vector3(0, 0, 1), [Vector2(0, h - 0.25) / 1.9, Vector2(2.9, h - 0.25) / 1.9, Vector2(2.9, 0) / 1.9, Vector2.ZERO], Moebel.BUCH, W, [0.75, 0.75, 1, 1])
	for x in [-1.45, 0.0, 1.45]: kl(Vector3(0.10, h, 0.42), Vector3(x, h / 2, 0.21), Vector3.ZERO, H, BRAUN)
	for y in 12: kl(Vector3(2.9, 0.05, 0.40), Vector3(0, 0.25 + y * 0.475, 0.20), Vector3.ZERO, H, BRAUN, 0.0)
	kl(Vector3(3.0, 0.24, 0.55), Vector3(0, h + 0.05, 0.27), Vector3.ZERO, H, BRAUN * 1.05); if r.randf() < 0.14: for x in [-0.25, 0.25]: kl(Vector3(0.06, 4.6, 0.06), Vector3(0.7 + x, 2.2, 0.85), Vector3(-0.18, 0, 0), H, BRAUN * 1.2); 
func _ketten() -> void:
	for x in [-0.5, 0.5]: m.dreh([[0.09, -0.02], [0.12, 0.0], [0.09, 0.02]], Vector3(x, 2.2, 0.1), 8, E, W, Vector3(PI / 2, 0, 0)); m.rohr([Vector3(x, 2.15, 0.1), Vector3(x * 1.1, 1.5, 0.14), Vector3(x * 0.9, 1.15, 0.2)], 0.028, 0.028, E, Color(0.95, 0.8, 0.7), 4); m.dreh([[0.08, 0.0], [0.09, 0.08], [0.07, 0.08]], Vector3(x * 0.9, 1.06, 0.2), 8, E, W)
	if r.randf() < 0.4: schaedel(Vector3(0, 0.2, 0.5), 1.8, 0.4); for i in 4: knochen_(Vector3(z_(-0.4, 0.4), 0.05, z_(0.3, 0.7)), 0.4, Vector3(PI / 2, z_(0, 6), 0))
func _strichliste() -> void:
	for i in 22: kl(Vector3(0.025, 0.24, 0.02), Vector3(-0.9 + (i % 11) * 0.16, 1.9 - (i / 11) * 0.36, 0.02), Vector3(0, 0, 1.0 if i % 6 == 5 else 0.0), G, W * 1.2, 0.0)
	moebel("pritsche" if r.randf() < 0.3 else "eimer", Vector3(0.9, 0, 0.1), 0.0)
func _erzader() -> void:
	var f: Color = [Color(1.2, 0.85, 0.35), Color(0.95, 0.55, 0.35), Color(0.55, 0.85, 1.1)][r.randi() % 3]; gl(0.45); for i in 8: var t := i / 7.0; m.dreh([[0.0, -0.16], [0.18, 0.0], [0.0, 0.2]], Vector3(-1.2 + t * 2.4, 0.9 + t * 1.6 + 0.2 * sin(i * 2.0), 0.30), 5, G, f * z_(0.7, 1.1), Vector3(z_(0, 3), z_(0, 3), 0), false)
	gl(0)
func _spitzhacke() -> void: kl(Vector3(0.05, 1.1, 0.05), Vector3(0, 0.55, 0.5), Vector3(-0.3, 0, 0.12), H, BRAUN * 1.2); kl(Vector3(0.8, 0.07, 0.06), Vector3(-0.06, 1.07, 0.34), Vector3(0, 0, 0.15), E, W); moebel("fass", Vector3(0.8, 0, 0.4))
func _rohre() -> void:
	for i in 3: var y := 1.6 + i * 0.75; var d := 0.17 - i * 0.03; m.rohr([Vector3(-1.5, y, 0.25), Vector3(1.5, y, 0.25)], d, d, E, [Color(1.2, 0.80, 0.58), Color(0.95, 0.85, 0.8), Color(1.15, 0.9, 0.6)][i], 9); for x in [-0.9, 0.9]: m.dreh([[d + 0.05, -0.05], [d + 0.05, 0.05]], Vector3(x, y, 0.25), 9, E, Color(0.8, 0.7, 0.65), Vector3(0, 0, PI / 2))
	if r.randf() < 0.4: m.dreh([[0.0, 0.0], [0.2, 0.0], [0.22, 0.08], [0.0, 0.09]], Vector3(0, 2.35, 0.38), 12, G, W * 1.1, Vector3(PI / 2, 0, 0)); m.dreh([[0.20, -0.02], [0.25, 0.0], [0.20, 0.02]], Vector3(0.0, 1.6, 0.50), 9, E, Color(1.4, 0.35, 0.25), Vector3(PI / 2, 0, 0))
func _esse() -> void:
	kl(Vector3(2.2, 2.7, 0.5), Vector3(0, 1.35, 0.25), Vector3.ZERO, Moebel.ZIEGEL, Color(0.72, 0.56, 0.50), 0.03); kl(Vector3(2.5, 0.25, 0.7), Vector3(0, 2.8, 0.3), Vector3.ZERO, E, W); gl(4.5); m.dreh([[0.0, 0.0], [0.62, 0.0]], Vector3(0, 1.25, 0.515), 12, G, Color(1.0, 0.33, 0.06), Vector3(PI / 2, 0, 0)); m.dreh([[0.0, 0.0], [0.38, 0.0]], Vector3(0, 1.15, 0.525), 10, G, Color(1.0, 0.68, 0.22), Vector3(PI / 2, 0, 0)); gl(0)
	m.dreh([[0.62, 0.0], [0.64, 0.12], [0.80, 0.12], [0.82, 0.0]], Vector3(0, 1.25, 0.5), 12, E, Color(0.95, 0.82, 0.76), Vector3(PI / 2, 0, 0)); for i in 5: kl(Vector3(0.05, 1.2, 0.05), Vector3(-0.44 + i * 0.22, 1.25, 0.60), Vector3.ZERO, E, W, 0.0)
	m.flamme(Vector3(0, 0.75, 0.62), 0.8, 0.9); hof(Vector3(0, 1.25, 0.8), 3.2, Color(1.0, 0.36, 0.08, 0.5))
func _drusen() -> void:
	for i in 4: gl(1.0 if i % 2 == 0 else 0.35); var p := Vector3(z_(-1.2, 1.2), z_(0.4, 3.6), 0.12); for e in 4: var l := z_(0.4, 1.0); m.dreh([[0.13, -0.1], [0.11, l * 0.75], [0.0, l]], p, 5, G, Color(0.78, 0.48, 1.0).lerp(Color(0.45, 0.65, 1.0), r.randf()), Vector3(PI / 2 + z_(-0.6, 0.6), z_(-0.6, 0.6), 0), false)
	gl(0)
func _eingefroren() -> void:
	# Gestalt im Eisblock
	for q in [Vector3(-0.2, 0, 0)]: m.dreh([[0.0, 0.0], [0.17, 0.05], [0.20, 0.9], [0.26, 1.35], [0.10, 1.5], [0.0, 1.52]], Vector3(0, 0.1, 0.35), 8, G, Color(0.16, 0.22, 0.32)); m.dreh([[0.0, 0.0], [0.13, 0.08], [0.12, 0.2], [0.0, 0.28]], Vector3(0, 1.55, 0.35), 7, G, Color(0.30, 0.36, 0.44))
	gl(0.25); for x in [-0.85, -0.55, 0.55, 0.85]: m.dreh([[0.34, -0.1], [0.30, 1.4], [0.16, 2.3], [0.0, 2.7 + z_(-0.5, 0.5)]], Vector3(x, 0, 0.42), 6, G, EIS * Color(0.75, 0.9, 1.05), Vector3(0, x, -x * 0.12), false)
	gl(0.6); kl(Vector3(1.2, 2.1, 0.03), Vector3(0, 1.05, 0.16), Vector3.ZERO, G, Color(0.30, 0.62, 0.90), 0.0); gl(0)
func _eiszapfwand() -> void: for i in 7: var x := -1.3 + i * 0.43; zapfen_(Vector3(x, z_(3.4, 4.2), 0.25), z_(1.0, 2.6), 0.16, EIS, G); stehend(Vector3(x, 0, 0.4), z_(0.2, 0.7), 0.14, EIS, G)
func _gast() -> void:
	# erstarrter Gast auf seinem Stuhl
	moebel("stuhl", Vector3(0, 0, 0.55), 0.0, 1.15); m.dreh([[0.20, 0.0], [0.24, 0.3], [0.20, 0.62], [0.08, 0.70]], Vector3(0, 0.52, 0.85), 8, G, Color(0.55, 0.70, 0.95)); schaedel(Vector3(0, 1.38, 0.9), 1.5, z_(-0.4, 0.4)); kl(Vector3(0.42, 0.14, 0.5), Vector3(0, 0.58, 1.05), Vector3.ZERO, G, Color(0.50, 0.64, 0.9), 0.04); for i in 3: zapfen_(Vector3(-0.15 + i * 0.15, 0.50, 1.25), 0.3, 0.03, EIS, G, 5)
func _buntfenster() -> Color:
	var fa := [Color(1.0, 0.36, 0.52), Color(0.42, 0.55, 1.0), Color(1.0, 0.78, 0.36), Color(0.62, 0.42, 1.0), Color(0.36, 0.90, 0.88)]; var h: Color = fa[r.randi() % 5]; var st := Color(0.90, 0.95, 1.08)
	for j in 7: for i in 4:
		var x := -0.72 + i * 0.48; var y := 1.55 + j * 0.62; if j == 6 and i in [0, 3]: continue
		gl(1.9); kl(Vector3(0.43, 0.57, 0.03), Vector3(x, y, 0.10), Vector3.ZERO, G, h if (i + j) % 3 == 0 else fa[r.randi() % 5] * 0.85, 0.0); gl(0)
	for x in [-1.05, 1.05]: m.dreh([[0.16, 0.0], [0.12, 0.2], [0.12, 4.3], [0.18, 4.5]], Vector3(x, 1.1, 0.12), 7, Q, st); kl(Vector3(0.22, 1.7, 0.22), Vector3(x * 0.55, 6.15, 0.12), Vector3(0, 0, signf(x) * 0.80), Q, st, 0.02)
	for x in [-0.48, 0.0, 0.48]: kl(Vector3(0.06, 4.4, 0.10), Vector3(x, 3.4, 0.10), Vector3.ZERO, E, W, 0.0)
	kl(Vector3(2.5, 0.22, 0.45), Vector3(0, 1.1, 0.2), Vector3.ZERO, Q, st, 0.03); hof(Vector3(0, 3.4, 0.4), 4.0, Color(h.r, h.g, h.b, 0.16)); return h
func _heiliger() -> void:
	var f := Color(0.88, 0.98, 1.18); kl(Vector3(1.0, 1.1, 0.9), Vector3(0, 0.55, 0.5), Vector3.ZERO, Q, f, 0.04); m.dreh([[0.40, 0.0], [0.30, 0.5], [0.24, 1.2], [0.33, 1.6], [0.12, 1.85], [0.0, 1.86]], Vector3(0, 1.1, 0.5), 9, G, f); m.dreh([[0.0, 0.0], [0.14, 0.1], [0.12, 0.26], [0.0, 0.34]], Vector3(0, 2.92, 0.5), 8, G, f); m.dreh([[0.26, -0.015], [0.32, 0.0], [0.26, 0.015]], Vector3(0, 3.12, 0.38), 14, E, Color(1.5, 1.25, 0.6), Vector3(PI / 2, 0, 0)); kl(Vector3(0.07, 2.0, 0.07), Vector3(0.45, 2.1, 0.75), Vector3.ZERO, E, Color(1.3, 1.1, 0.6))

# ── Hängendes ──
func _zapfen() -> void: for i in 3: zapfen_(Vector3(z_(-0.7, 0.7), 0.25, z_(-0.7, 0.7)), z_(0.5, 1.4), z_(0.12, 0.22), Color(s.wf.r, s.wf.g, s.wf.b))
func _eiszapf() -> void: for i in 4: zapfen_(Vector3(z_(-0.9, 0.9), 0.2, z_(-0.9, 0.9)), z_(0.5, 1.6), z_(0.07, 0.16), EIS, G, 6)
func _wurzelh() -> void: for i in 3: var x := z_(-0.9, 0.9); var z := z_(-0.9, 0.9); ranke([Vector3(x, 0.25, z), Vector3(x + z_(-0.2, 0.2), -0.5, z), Vector3(x + z_(-0.3, 0.3), -z_(0.8, 1.6), z + z_(-0.2, 0.2))], 0.05, 0.012, WURZEL, 4)
func _leine() -> void: _wurzelh()
func _schinken() -> void: for i in 3: var x := -0.5 + i * 0.5; m.rohr([Vector3(x, 0.3, 0), Vector3(x, -0.55, 0)], 0.008, 0.008, Moebel.STROH, W, 3); m.dreh([[0.0, -0.62], [0.13, -0.5], [0.14, -0.28], [0.05, -0.05], [0.03, 0.05]], Vector3(x, -0.6, 0), 8, G, Color(0.85, 0.45, 0.36))
func _honigtropf() -> void:
	gl(0.7); for i in 3: var l := z_(0.4, 1.5); m.dreh([[0.0, -l - 0.1], [0.09, -l], [0.03, -l * 0.7], [0.06, -l * 0.2], [0.28, 0.2]], Vector3(z_(-0.8, 0.8), 0.05, z_(-0.8, 0.8)), 7, G, Color(1.05, 0.60, 0.10))
	gl(0)
func _ampel() -> void: m.rohr([Vector3(0, 0.6, 0), Vector3(0, -1.6, 0)], 0.012, 0.012, E, W, 3); m.dreh([[0.0, 0.0], [0.25, 0.08], [0.34, 0.3], [0.0, 0.28]], Vector3(0, -1.95, 0), 9, Moebel.LEHM, Color(1.1, 0.72, 0.52)); for i in 6: var a := i * 1.05; m.t0 = m.t0 * Transform3D(Basis(Vector3.UP, 1.05), Vector3.ZERO); _blattranke(Vector3(0, -1.65, 0.3), z_(0.6, 1.3))
func _leuchtfaeden() -> void:
	gl(1.6); for i in 5: var x := z_(-1, 1); var z := z_(-1, 1); var l := z_(0.5, 1.7); m.rohr([Vector3(x, 0.2, z), Vector3(x + 0.03, -l, z)], 0.010, 0.006, G, Color(0.20, 0.80, 0.80), 3); m.dreh([[0.0, -0.05], [0.045, 0.0], [0.0, 0.06]], Vector3(x + 0.03, -l, z), 5, G, Color(0.4, 1.0, 0.92))
	gl(0)
func _knochenkette() -> void: m.rohr([Vector3(0, 0.3, 0), Vector3(0, -1.3, 0)], 0.012, 0.012, E, W, 3); for i in 4: schaedel(Vector3(0, -0.3 - i * 0.33, 0), 1.3, i * 1.3)
func _schwebebuch() -> void:
	# Bücher, die nicht ins Regal zurückwollen
	var y := -z_(1.8, 3.2); m.t0 = m.t0 * Transform3D(Basis.from_euler(Vector3(z_(-0.4, 0.4), z_(0, 6), z_(-0.3, 0.3))), Vector3(0, y, 0)); for x in [-1, 1]: kl(Vector3(0.34, 0.035, 0.46), Vector3(x * 0.16, 0.05, 0), Vector3(0, 0, x * 0.42), LE, [Color(0.75, 0.30, 0.25), Color(0.30, 0.45, 0.70), Color(0.30, 0.60, 0.40)][r.randi() % 3], 0.0); kl(Vector3(0.30, 0.04, 0.42), Vector3(x * 0.155, 0.085, 0), Vector3(0, 0, x * 0.42), G, Color(1.12, 1.05, 0.88), 0.0)
	hof(Vector3(0, 0.1, 0), 1.0, Color(0.45, 1.0, 0.55, 0.20))
func _ketteh() -> void: var l := z_(0.8, 2.0); m.rohr([Vector3(0, 0.3, 0), Vector3(0, -l, 0)], 0.03, 0.03, E, Color(0.9, 0.78, 0.7), 4); m.rohr([Vector3(0, -l, 0), Vector3(0.14, -l - 0.12, 0), Vector3(0.10, -l - 0.30, 0), Vector3(-0.08, -l - 0.28, 0)], 0.03, 0.012, E, W, 5)
func _kristallh() -> void:
	gl(0.9); for i in 4: var l := z_(0.5, 1.5); m.dreh([[0.12, -0.2], [0.14, 0.1], [0.11, l * 0.75], [0.0, l]], Vector3(z_(-0.8, 0.8), 0.15, z_(-0.8, 0.8)), 6, G, Color(0.70, 0.46, 1.0).lerp(Color(0.5, 0.75, 1.0), r.randf()), Vector3(PI + z_(-0.35, 0.35), 0, z_(-0.35, 0.35)), false)
	gl(0)
func _balkenh() -> void: pass

# ── Streu am Boden ──
func _steine() -> void: for i in 3: stein(Vector3(z_(-0.7, 0.7), 0, z_(-0.7, 0.7)), z_(0.10, 0.28), Color(s.bf.r, s.bf.g, s.bf.b) * 0.9)
func _kiste() -> void: moebel(["kiste", "fass", "sack"][r.randi() % 3])
func _krug() -> void: moebel("krugreihe" if r.randf() < 0.3 else "eimer")
func _knochen() -> void:
	for i in 4: knochen_(Vector3(z_(-0.5, 0.5), 0.05, z_(-0.5, 0.5)), z_(0.25, 0.5), Vector3(PI / 2, z_(0, 6), 0))
	if r.randf() < 0.45: schaedel(Vector3(z_(-0.3, 0.3), 0.16, z_(-0.3, 0.3)), 1.5, z_(0, 6))
func _laub() -> void: for i in 9: var p := Vector3(z_(-1, 1), 0.03, z_(-1, 1)); var a := z_(0, 6); var u := Vector3(cos(a), 0, sin(a)) * 0.12; var w := Vector3(-u.z, 0.2, u.x) * 0.6; m.q4(p - u, p + w, p + u, p - w, Vector3.UP, [Vector2.ZERO, Vector2(0.2, 0), Vector2(0.2, 0.2), Vector2(0, 0.2)], G, [Color(0.95, 0.55, 0.22), Color(0.85, 0.35, 0.2), Color(0.8, 0.68, 0.3)][i % 3], [1, 1, 1, 1])
func _schilfb() -> void: for i in 7: var x := z_(-0.4, 0.4); var z := z_(0.2, 0.8); var h := z_(0.6, 1.5); m.rohr([Vector3(x, -0.1, z), Vector3(x * 1.5, h, z * 1.2)], 0.022, 0.006, G, Color(0.55, 0.76, 0.32), 4)
func _felle() -> void: moebel("fellteppich")
func _blumen() -> void: for i in 5: var p := Vector3(z_(-0.7, 0.7), 0, z_(-0.7, 0.7)); var h := z_(0.25, 0.55); m.rohr([p, p + Vector3(0.04, h, 0)], 0.012, 0.008, G, Color(0.4, 0.72, 0.3), 3); gl(0.5); m.dreh([[0.0, 0.0], [0.09, 0.05], [0.05, 0.10], [0.0, 0.07]], p + Vector3(0.04, h, 0), 6, G, [Color(1.0, 0.5, 0.65), Color(1.0, 0.85, 0.4), Color(0.75, 0.6, 1.0)][r.randi() % 3]); gl(0)
func _farne() -> void:
	for i in 7: var a := i * 0.9; var d := Vector3(cos(a), 0, sin(a)); var q := Vector3(-d.z, 0, d.x) * 0.11; m.q4(-q * 0.4, d * 0.45 + Vector3(0, 0.55, 0) - q, d * 0.95 + Vector3(0, 0.38, 0), d * 0.45 + Vector3(0, 0.55, 0) + q, Vector3.UP, [Vector2.ZERO, Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0, 0.3)], G, Color(0.40, 0.82, 0.34) * z_(0.8, 1.1), [0.6, 1, 1, 1])
func _beet() -> void:
	kl(Vector3(1.4, 0.45, 0.7), Vector3(0, 0.22, 0), Vector3.ZERO, Moebel.ZIEGEL, Color(0.9, 0.82, 0.75), 0.02); var a := m.t0; for x in [-0.4, 0.4]: m.t0 = a * Transform3D(Basis(), Vector3(x, 0.42, 0)); _farne()
	m.t0 = a
func _pfropfen() -> void: gl(1.0); m.dreh([[0.55, 0.0], [0.45, 0.10], [0.0, 0.13]], Vector3.ZERO, 10, G, Color(1.0, 0.62, 0.12)); gl(0)
func _pilzchen() -> void: for i in 4: pilz(Vector3(z_(-0.7, 0.7), 0, z_(-0.7, 0.7)), z_(0.18, 0.62), Color(0.25, 0.95, 0.88).lerp(Color(0.95, 0.45, 0.9), r.randf()), Color(0.9, 0.95, 1.0), 1.2, 7)
func _muscheln() -> void: for i in 4: m.dreh([[0.0, 0.0], [0.12, 0.03], [0.05, 0.12], [0.0, 0.15]], Vector3(z_(-0.5, 0.5), 0, z_(-0.5, 0.5)), 7, G, Color(1.1, 0.88, 0.85), Vector3(0.5, z_(0, 6), 0))
func _kerzenrest() -> void:
	for i in 5: m.kerze(Vector3(z_(-0.4, 0.4), 0, z_(-0.4, 0.4)), z_(0.08, 0.3), false)
	hof(Vector3(0, 0.3, 0), 1.3, Color(0.25, 0.45, 1.0, 0.45))
func _buecher() -> void: for i in 5: kl(Vector3(0.28, 0.07, 0.38), Vector3(z_(-0.5, 0.5), 0.04 + 0.07 * (i % 3), z_(-0.5, 0.5)), Vector3(0, z_(0, 6), 0), LE, [Color(0.75, 0.30, 0.25), Color(0.30, 0.45, 0.65), Color(0.35, 0.58, 0.38), Color(0.85, 0.66, 0.35)][r.randi() % 4], 0.005)
func _pult() -> void: moebel("beistelltisch"); moebel("offenbuch", Vector3(0, 0.62, 0.1))
func _strohb() -> void: moebel("strohhaufen", Vector3(0, -0.12, -0.6), 0.0, 0.75)
func _kugel() -> void: m.dreh([[0.0, 0.0], [0.17, 0.08], [0.2, 0.2], [0.12, 0.36], [0.0, 0.4]], Vector3.ZERO, 9, E, W); m.rohr([Vector3(0.1, 0.3, 0), Vector3(0.4, 0.05, 0.1), Vector3(0.8, 0.04, 0.3)], 0.025, 0.025, E, W, 4)
func _erzbrocken() -> void:
	_steine(); gl(0.4); for i in 3: m.dreh([[0.0, -0.05], [0.12, 0.05], [0.0, 0.18]], Vector3(z_(-0.4, 0.4), 0.05, z_(-0.4, 0.4)), 5, G, Color(1.2, 0.8, 0.35), Vector3(0, z_(0, 3), 0), false)
	gl(0)
func _schlacke() -> void: for i in 4: stein(Vector3(z_(-0.6, 0.6), 0, z_(-0.6, 0.6)), z_(0.12, 0.3), Color(0.32, 0.28, 0.28)); gl(4.0); stein(Vector3(z_(-0.5, 0.5), 0, z_(-0.5, 0.5)), 0.10, Color(1.0, 0.36, 0.08)); gl(0)
func _splitter() -> void: kristallbuschel(Vector3.ZERO, z_(0.35, 0.8), Color(0.8, 0.5, 1.0).lerp(Color(0.5, 0.7, 1.0), r.randf()), 4, 0.9)
func _eisbrocken() -> void: kristallbuschel(Vector3.ZERO, z_(0.35, 0.8), EIS, 3, 0.12)
func _bank() -> void: moebel("bank", Vector3(0, 0, 0), 0.0, 1.0, "grau")

# ── Nischen: sichtbare, aber geschlossene Zellen; Öffnung bei z = 0, Tiefe nach -z ──
func rand_(bild: int, f: Color, h := 0.55) -> void: kl(Vector3(3.0, h, 0.3), Vector3(0, h / 2, -0.12), Vector3.ZERO, bild, f, 0.03)
func _n_zelle() -> void:
	for i in 13: m.rohr([Vector3(-1.44 + i * 0.24, 0, -0.08), Vector3(-1.44 + i * 0.24, 4.2, -0.08)], 0.026, 0.026, E, Color(0.95, 0.85, 0.78), 5)
	for y in [0.1, 1.2, 2.4, 3.6]: kl(Vector3(3.0, 0.08, 0.06), Vector3(0, y, -0.08), Vector3.ZERO, E, W, 0.0)
	var t := r.randi() % 4; moebel("strohhaufen", Vector3(0.6, -0.1, -2.7), 0.0, 0.9); if t == 0: schaedel(Vector3(0.5, 0.55, -2.0), 1.7); for i in 5: knochen_(Vector3(0.3 + z_(-0.4, 0.4), 0.5, -2.0 + z_(-0.3, 0.3)), 0.4, Vector3(PI / 2, z_(0, 6), 0))
	if t == 1: moebel("pritsche", Vector3(-0.8, 0, -2.6))
	if t >= 2: hof(Vector3(0, 1.6, -2.7), 1.2, Color(1.0, 0.2, 0.1, 0.18))
	for x in [-0.09, 0.09]: if t == 3: gl(6.0); m.dreh([[0.0, 0.0], [0.03, 0.0]], Vector3(x, 1.5, -2.55), 6, G, Color(1.0, 0.75, 0.2), Vector3(PI / 2, 0, 0)); gl(0)   # hier wohnt noch jemand
func _n_faesser() -> void: rand_(H, BRAUN, 0.7); m.t0 = m.t0 * Transform3D(Basis(), Vector3(0, 0, -1.6)); _fassregal()
func _n_beet() -> void:
	rand_(Moebel.ZIEGEL, Color(0.9, 0.82, 0.75)); var a := m.t0; for i in 7: m.t0 = a * Transform3D(Basis(Vector3.UP, i).scaled(Vector3.ONE * z_(1.2, 2.2)), Vector3(z_(-1.0, 1.0), 0.1, -0.8 - z_(0, 1.6))); _farne()
	m.t0 = a; for i in 3: pflanze(Vector3(-0.9 + i * 0.9, 0, -1.6), z_(1.8, 2.8))
func pflanze(p: Vector3, h: float) -> void:
	# Fangpflanze mit Schlund
	ranke([p, p + Vector3(0.2, h * 0.4, 0.1), p + Vector3(-0.1, h * 0.8, 0.2), p + Vector3(0, h, 0.5)], 0.09, 0.05, Color(0.45, 0.8, 0.35), 6); for e in [-1, 1]: m.dreh([[0.0, 0.0], [0.24, 0.12], [0.26, 0.34], [0.0, 0.52]], p + Vector3(0, h, 0.5), 8, G, Color(0.95, 0.30, 0.42) if e > 0 else Color(0.5, 0.85, 0.35), Vector3(PI / 2 + e * 0.42, 0, 0))
func _n_sarg() -> void:
	rand_(Q, Color(0.92, 0.95, 1.05), 0.35); kl(Vector3(1.2, 0.8, 2.2), Vector3(0, 0.42, -1.6), Vector3.ZERO, Q, Color(0.95, 0.98, 1.1), 0.05); kl(Vector3(1.35, 0.2, 2.35), Vector3(z_(-0.25, 0.25), 0.93, -1.6), Vector3(0, z_(-0.12, 0.12), 0), Q, W, 0.06); m.flamme(Vector3(-1.1, 1.05, -2.5), 0.3, 0.8); m.dreh([[0.2, 0.0], [0.08, 0.2], [0.07, 0.85], [0.18, 1.0], [0.0, 0.98]], Vector3(-1.1, 0, -2.5), 8, E, W); hof(Vector3(-1.1, 1.3, -2.5), 2.6, Color(0.2, 0.45, 1.0, 0.5))
func _n_lava() -> void: rand_(E, Color(0.9, 0.75, 0.68), 0.7); hof(Vector3(0, 0.8, -1.4), 5.0, Color(1.0, 0.32, 0.05, 0.45)); m.rohr([Vector3(0, 4.0, -2.9), Vector3(0, 3.6, -2.2), Vector3(0, 3.4, -1.8)], 0.34, 0.34, E, W, 10); gl(3.5); m.rohr([Vector3(0, 3.45, -1.75), Vector3(0, 2.8, -1.55), Vector3(0, 0.1, -1.5)], 0.22, 0.16, G, Color(1.0, 0.40, 0.08), 8); gl(0)

# ── Prunkstücke der Endgegner (an der Wand, höchstens 4 m tief) ──
func stufen(b: float, n: int, bild: int, f: Color) -> void:
	for i in n: kl(Vector3(b - i * 0.9, 0.24, 3.4 - i * 0.7), Vector3(0, 0.12 + i * 0.24, (3.4 - i * 0.7) / 2), Vector3.ZERO, bild, f, 0.03)
	k._saeule(ort(Vector3(-b * 0.27, 0, 1.3)), b * 0.24); k._saeule(ort(Vector3(b * 0.27, 0, 1.3)), b * 0.24); k._saeule(ort(Vector3(0, 0, 1.2)), 1.2)
func sessel(g: float, bild: int, f: Color, polster: Color, y: float) -> void:
	kl(Vector3(1.4, 0.7, 1.2) * g, Vector3(0, y + 0.35 * g, 0.9), Vector3.ZERO, bild, f, 0.05); kl(Vector3(1.4, 2.6, 0.3) * g, Vector3(0, y + 1.3 * g, 0.35), Vector3.ZERO, bild, f, 0.05); for x in [-0.65, 0.65]: kl(Vector3(0.22, 0.5, 1.1) * g, Vector3(x * g, y + 0.9 * g, 0.9), Vector3.ZERO, bild, f * 0.9, 0.04)
	kl(Vector3(1.0, 0.12, 0.9) * g, Vector3(0, y + 0.74 * g, 0.95), Vector3.ZERO, LE, polster, 0.04); kl(Vector3(0.9, 1.3, 0.06) * g, Vector3(0, y + 1.6 * g, 0.36 + 0.16 * g), Vector3.ZERO, LE, polster, 0.03)
func _raeuberthron() -> void:
	stufen(5.0, 2, Moebel.DIELEN, BRAUN); sessel(1.1, H, BRAUN, Color(0.75, 0.22, 0.18), 0.48); for x in [-3.4, 3.4]: moebel("kistenstapel", Vector3(x, 0, 0.8), 0.0, 1.4); _tuch_(Vector3(x * 0.6, 4.2, 0.4), Color(0.70, 0.20, 0.16))
	for i in 14: m.dreh([[0.0, 0.0], [0.07, 0.0], [0.07, 0.015], [0.0, 0.015]], Vector3(z_(-2, 2), 0.02, z_(3.5, 4.4)), 8, E, Color(1.7, 1.35, 0.5))
	licht(Vector3(0, 3.0, 2.5), 1.0)
func _tuch_(p: Vector3, f: Color) -> void: m.tuch(func(u, t): return p + Vector3((u - 0.5) * 1.4, -t * 2.9, 0.05 * sin(u * 12.0) * t), 8, 6, LE, f, Vector2(3, 6))
func _riesenfass() -> void:
	m.dreh([[0.0, 0.0], [1.75, 0.0], [1.8, 0.05], [2.1, 1.3], [1.85, 2.6], [1.7, 2.62], [1.7, 2.45], [0.0, 2.45]], Vector3(0, 2.25, 0.1), 22, H, Color(0.86, 0.64, 0.46), Vector3(PI / 2, 0, 0)); for z in [0.35, 1.0, 1.75, 2.4]: m.dreh([[2.0 + 0.10 * (1.0 - absf(z - 1.35)), -0.09], [2.0 + 0.10 * (1.0 - absf(z - 1.35)), 0.09]], Vector3(0, 2.25, 0.1 + z), 22, E, W, Vector3(PI / 2, 0, 0))
	m.dreh([[0.12, 0.0], [0.10, 0.4], [0.0, 0.42]], Vector3(0, 0.95, 2.5), 8, E, Color(1.5, 1.2, 0.6), Vector3(PI / 2, 0, 0)); for x in [-1.5, 1.5]: kl(Vector3(0.5, 0.9, 2.6), Vector3(x, 0.45, 1.4), Vector3(0, 0, 0), H, BRAUN * 0.8); k._saeule(ort(Vector3(x * 0.7, 0, 1.3)), 1.3)
	for x in [-3.6, 3.6]: moebel("faesser", Vector3(x, 0, 0.3), 0.0, 1.5)
	licht(Vector3(0, 3.6, 3.4), 1.1)
func _grossmutterbett() -> void:
	# das Himmelbett der Großmutter, etwas zu klein für die Bewohnerin
	moebel("himmelbett", Vector3(0, 0, 0.5), 0.0, 1.45, "dunkel"); k._saeule(ort(Vector3(0, 0, 1.3)), 1.4); k._saeule(ort(Vector3(0, 0, 2.7)), 1.3); moebel("beistelltisch", Vector3(2.0, 0, 0.6)); m.kerze(Vector3(2.0, 0.65, 0.85), 0.2); moebel("bild", Vector3(-2.2, 1.6, 0.35), 0.0, 1.4); moebel("fellteppich", Vector3(0, 0.02, 4.0), 0.0, 1.5); licht(Vector3(0, 3.4, 2.6), 1.1, Color(1.0, 0.75, 0.5)); for x in [-3.4, 3.4]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x, 0, 1.0)); _knochen(); _wurzeln(); m.t0 = a
func _hauerthron() -> void:
	stufen(5.0, 2, Moebel.LEHM, Color(0.75, 0.66, 0.42)); for i in 6: var x := -1.9 + i * 0.76; m.rohr([Vector3(x, 0.3, 0.6), Vector3(x * 1.25, 1.8, 0.7), Vector3(x * 1.1, 3.0, 1.0)], 0.17, 0.03, G, KNOCHEN, 8)
	m.dreh([[1.1, 0.0], [1.2, 0.5], [0.9, 0.7], [0.0, 0.6]], Vector3(0, 0.45, 1.5), 12, Moebel.LEHM, Color(0.62, 0.48, 0.30)); licht(Vector3(0, 3.0, 2.8), 1.1); for x in [-3.6, 3.6]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x, 0, 0.6)); _schilf(); m.t0 = a
func _baerenaltar() -> void:
	# gemalter Riesenbär über einem Steinkreis mit Honigtöpfen
	var f := Color(0.95, 0.30, 0.14); kl(Vector3(6.4, 4.4, 0.05), Vector3(0, 2.7, 0.45), Vector3.ZERO, Moebel.PUTZ, Color(1.05, 0.90, 0.70), 0.0); for q in [[Vector3(-0.4, 2.4, 0.5), 1.15], [Vector3(1.15, 3.3, 0.5), 0.62], [Vector3(0.8, 3.95, 0.5), 0.2], [Vector3(1.6, 3.9, 0.5), 0.2]]: m.dreh([[0.0, 0.0], [q[1], 0.0]], q[0], 14, G, f, Vector3(PI / 2, 0, 0))
	for x in [-1.2, -0.5, 0.2, 0.7]: kl(Vector3(0.32, 1.1, 0.01), Vector3(x, 1.1, 0.5), Vector3.ZERO, G, f, 0.0)
	for i in 7: var a := -1.2 + i * 0.4; kl(Vector3(0.7, z_(1.0, 1.7), 0.5), Vector3(sin(a) * 3.8, 0.6, 1.2 + cos(a) * 1.6 - 0.6), Vector3(0, a, z_(-0.1, 0.1)), Moebel.LEHM, Color(1.0, 0.88, 0.7), 0.12); k._saeule(ort(Vector3(sin(a) * 3.8, 0, 0.6 + cos(a) * 1.6)), 0.42)
	for i in 3: m.dreh([[0.2, 0.0], [0.34, 0.3], [0.24, 0.6], [0.28, 0.66], [0.0, 0.55]], Vector3(-0.8 + i * 0.8, 0, 1.1), 10, Moebel.LEHM, Color(1.0, 0.7, 0.4)); gl(1.5); m.dreh([[0.0, 0.0], [0.24, 0.0]], Vector3(-0.8 + i * 0.8, 0.60, 1.1), 10, G, Color(1.0, 0.62, 0.10)); gl(0)
	licht(Vector3(0, 3.0, 2.8), 1.2)
func _wurzelthron() -> void:
	for i in 14: var x := -3.2 + i * 0.49; ranke([Vector3(x * 1.2, -0.1, 1.6 + 0.6 * sin(i)), Vector3(x * 0.7, 1.4, 0.9), Vector3(x * 0.8, 3.0, 0.5), Vector3(x * 1.4, 5.2, 0.3)], z_(0.16, 0.3), 0.06, WURZEL, 7)
	var p := Vector3(0, 2.7, 1.2); gl(2.2); for i in 8: var w := i * TAU / 8; m.dreh([[0.0, 0.0], [0.35, 0.4], [0.28, 1.0], [0.0, 1.4]], p, 6, G, Color(1.0, 0.42, 0.60), Vector3(1.15 * sin(w), 0, -1.15 * cos(w)) + Vector3(0.6, 0, 0))
	m.dreh([[0.0, -0.3], [0.45, 0.0], [0.0, 0.5]], p + Vector3(0, 0.1, 0.4), 10, G, Color(1.0, 0.86, 0.45)); gl(0); hof(p, 6.0, Color(1.0, 0.45, 0.55, 0.35)); licht(p + Vector3(0, 0.6, 1.8), 1.2); for x in [-1.8, 0.0, 1.8]: k._saeule(ort(Vector3(x, 0, 1.0)), 1.1)
func _koeniginwabe() -> void:
	for j in 5: for i in 6:
		var p := Vector3(-2.9 + i * 1.12 + 0.56 * (j % 2), 0.7 + j * 0.96, 0.55 + 0.25 * sin(i * 1.1 + j)); m.dreh([[0.46, 0.0], [0.50, 0.35], [0.64, 0.35], [0.64, -0.6]], p, 6, G, Color(1.0, 0.68, 0.24) * z_(0.85, 1.1), Vector3(PI / 2, 0, 0), false); gl(2.0 if (i * 3 + j) % 4 else 0.3); m.dreh([[0.0, 0.16], [0.5, 0.12]], p, 6, G, Color(1.0, 0.56, 0.08), Vector3(PI / 2, 0, 0), false); gl(0)
	hof(Vector3(0, 2.6, 1.0), 8.0, Color(1.0, 0.55, 0.10, 0.34)); licht(Vector3(0, 3.0, 2.8), 1.2); gl(0.8); m.dreh([[2.6, 0.0], [2.2, 0.16], [0.0, 0.2]], Vector3(0, 0, 1.4), 18, G, Color(1.0, 0.60, 0.10)); gl(0)
func _springbrunnen() -> void:
	var f := Color(0.95, 1.05, 0.92); m.dreh([[2.0, 0.0], [2.1, 0.6], [1.9, 0.65], [1.8, 0.35], [0.0, 0.3]], Vector3(0, 0, 2.2), 18, Q, f); m.dreh([[0.3, 0.3], [0.2, 1.2], [1.0, 1.5], [1.05, 1.6], [0.2, 1.5], [0.15, 2.3], [0.5, 2.5], [0.0, 2.45]], Vector3(0, 0, 2.2), 14, Q, f); gl(0.5); m.dreh([[0.0, 0.52], [1.85, 0.5]], Vector3(0, 0, 2.2), 18, G, Color(0.35, 0.80, 0.62)); for i in 8: var a := i * TAU / 8; m.rohr([Vector3(cos(a) * 0.9, 1.58, 2.2 + sin(a) * 0.9), Vector3(cos(a) * 1.2, 1.4, 2.2 + sin(a) * 1.2), Vector3(cos(a) * 1.35, 0.5, 2.2 + sin(a) * 1.35)], 0.04, 0.07, G, Color(0.55, 0.95, 0.82), 4)
	gl(0); k._saeule(ort(Vector3(0, 0, 2.0)), 2.0); for x in [-3.8, -2.6, 2.6, 3.8]: pflanze(Vector3(x, 0, 0.9), z_(2.6, 3.8))
	licht(Vector3(0, 3.6, 3.6), 1.3); bahn(Vector3(0, 6.6, 1.6), Vector3(0, 0.6, 2.6), 1.6, 2.4, Color(0.9, 1.0, 0.65, 0.34))
func _sporenthron() -> void:
	pilz(Vector3(0, 0, 1.5), 5.2, Color(0.85, 0.40, 0.95), Color(0.85, 0.86, 1.0), 0.8, 18); k._saeule(ort(Vector3(0, 0, 1.4)), 1.0); for q in [[-3.2, 2.8], [3.1, 3.2], [-1.9, 1.6], [2.0, 1.4], [-4.2, 1.8], [4.3, 1.5]]: pilz(Vector3(q[0], 0, 0.9 + absf(q[0]) * 0.1), q[1], Color(0.25, 0.85, 0.88), Color(0.85, 0.9, 1.0), 1.2, 12)
	hof(Vector3(0, 4.6, 1.8), 7.0, Color(0.7, 0.3, 1.0, 0.35)); licht(Vector3(0, 3.4, 3.4), 1.3, Color(0.75, 0.5, 1.0))
func _nixenbecken() -> void:
	var f := Color(1.0, 1.1, 1.06); m.dreh([[2.6, 0.0], [2.7, 0.7], [2.45, 0.75], [2.4, 0.4], [0.0, 0.4]], Vector3(0, 0, 1.9), 20, Q, f); gl(1.0); m.dreh([[0.0, 0.62], [2.42, 0.60]], Vector3(0, 0, 1.9), 20, G, Color(0.25, 0.85, 0.90)); gl(0); m.dreh([[0.55, 0.4], [0.40, 1.2], [0.30, 1.9], [0.42, 2.4], [0.16, 2.75], [0.0, 2.76]], Vector3(0, 0, 1.4), 12, G, f); m.dreh([[0.0, 0.0], [0.2, 0.15], [0.18, 0.4], [0.0, 0.52]], Vector3(0, 2.72, 1.4), 10, G, f)
	m.dreh([[0.18, 0.0], [0.34, 0.5], [0.24, 0.8], [0.30, 0.86]], Vector3(0.55, 2.2, 1.7), 9, G, f, Vector3(0.9, 0, -0.6)); gl(0.6); m.rohr([Vector3(1.0, 2.75, 2.2), Vector3(1.2, 2.3, 2.5), Vector3(1.25, 0.6, 2.7)], 0.08, 0.14, G, Color(0.45, 0.95, 0.95), 6); gl(0)
	k._saeule(ort(Vector3(-0.9, 0, 1.7)), 2.0); k._saeule(ort(Vector3(0.9, 0, 1.7)), 2.0); hof(Vector3(0, 1.0, 1.9), 7.0, Color(0.15, 0.75, 0.82, 0.38)); licht(Vector3(0, 3.2, 3.6), 1.3)
func _grafengruft() -> void:
	stufen(6.0, 3, Q, Color(0.95, 0.98, 1.1)); kl(Vector3(2.4, 0.9, 1.2), Vector3(0, 1.15, 0.9), Vector3.ZERO, Q, W * 1.05, 0.06); kl(Vector3(2.6, 0.22, 1.4), Vector3(0.3, 1.70, 0.95), Vector3(0, 0.10, 0.05), Q, W, 0.06); m.dreh([[0.24, 0.0], [0.28, 0.9], [0.16, 1.4], [0.0, 1.42]], Vector3(-0.9, 1.85, 0.95), 8, G, Color(0.9, 0.95, 1.1), Vector3(0, 0, -PI / 2))
	for x in [-2.3, 2.3]: m.dreh([[0.34, 0.0], [0.14, 0.3], [0.12, 1.5], [0.42, 1.85], [0.0, 1.8]], Vector3(x, 0.5, 1.4), 10, E, W); m.flamme(Vector3(x, 2.35, 1.4), 0.9, 1.0); hof(Vector3(x, 2.8, 1.4), 3.4, Color(0.2, 0.45, 1.0, 0.5))
	for x in [-1, 1]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x * 3.9, 0, 0)); _trauerbanner(); m.t0 = a
	m.dreh([[1.3, -0.05], [1.5, 0.0], [1.3, 0.05]], Vector3(0, 3.8, 0.2), 20, Q, W, Vector3(PI / 2, 0, 0)); gl(1.6); for i in 6: var w := i * TAU / 6; kl(Vector3(0.14, 1.1, 0.03), Vector3(cos(w) * 0.7, 3.8 + sin(w) * 0.7, 0.15), Vector3(0, 0, w + PI / 2), G, Color(0.35, 0.55, 1.0), 0.0)
	gl(0); licht(Vector3(0, 3.6, 3.0), 1.3)
func _knochenaltar() -> void:
	stufen(5.4, 2, Q, KNOCHEN * 0.8); moebel("altar", Vector3(0, 0.48, 0.4), 0.0, 1.1, "grau"); for i in 13: var a := PI * i / 12.0; schaedel(Vector3(-cos(a) * 2.6, 1.4 + sin(a) * 2.6, 0.35), 2.8); if i % 2: schaedel(Vector3(-cos(a) * 3.4, 1.2 + sin(a) * 3.1, 0.25), 2.2)
	for i in 12: var w := PI * (i + 0.5) / 12.0; knochen_(Vector3(-cos(w) * 1.0, 1.6 + sin(w) * 1.0, 0.25), 1.1, Vector3(0, 0, w - PI / 2)); 
	m.dreh([[0.0, 0.0], [0.5, 0.0]], Vector3(0, 2.6, 0.2), 14, E, Color(1.5, 1.25, 0.6), Vector3(PI / 2, 0, 0)); for x in [-3.6, 3.6]: moebel("kerzenstaender", Vector3(x, 0, 0.8), 0.0, 1.3); hof(Vector3(x, 2.2, 1.1), 2.0, Color(1.0, 0.62, 0.26, 0.5))
	licht(Vector3(0, 3.2, 2.8), 1.3)
func _lesepult() -> void:
	stufen(6.0, 2, Moebel.DIELEN, BRAUN); m.dreh([[0.6, 0.0], [0.4, 0.3], [0.3, 1.0], [0.55, 1.3], [0.0, 1.3]], Vector3(0, 0.48, 1.6), 10, H, BRAUN); for x in [-1, 1]: kl(Vector3(1.05, 0.10, 1.5), Vector3(x * 0.5, 1.95, 1.6), Vector3(0.25, 0, x * 0.18), LE, Color(0.55, 0.24, 0.30), 0.02); kl(Vector3(0.95, 0.14, 1.4), Vector3(x * 0.49, 2.05, 1.62), Vector3(0.25, 0, x * 0.18), G, Color(1.2, 1.12, 0.94), 0.02)
	hof(Vector3(0, 2.4, 1.6), 3.8, Color(0.45, 1.0, 0.55, 0.45)); licht(Vector3(0, 3.6, 2.8), 1.3); bahn(Vector3(0, 6.6, 1.6), Vector3(0, 2.0, 1.6), 0.5, 1.1, Color(0.6, 1.0, 0.6, 0.4))
	for x in [-3.6, 3.6]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x, 0, 1.0)); m.set_meta("h", 4.6); _buecherturm(); m.t0 = a; k._saeule(ort(Vector3(x, 0, 1.0)), 0.5)
	for i in 9: var w := i * 0.7; kl(Vector3(0.3, 0.05, 0.42), Vector3(sin(w) * 2.0, 3.0 + i * 0.22, 1.6 + cos(w) * 1.0), Vector3(z_(-0.5, 0.5), w, z_(-0.5, 0.5)), LE, [Color(0.75, 0.30, 0.25), Color(0.30, 0.45, 0.70), Color(0.30, 0.60, 0.40)][i % 3], 0.0)
func _richtstuhl() -> void:
	stufen(5.4, 2, Q, Color(0.82, 0.80, 0.76)); sessel(1.2, E, Color(0.95, 0.80, 0.74), Color(0.55, 0.14, 0.12), 0.48); for x in [-3.3, 3.3]: m.rohr([Vector3(x, 5.0, 1.4), Vector3(x, 3.3, 1.4)], 0.03, 0.03, E, W, 4); for i in 8: var a := i * TAU / 8; m.rohr([Vector3(x, 3.3, 1.4), Vector3(x + cos(a) * 0.45, 3.0, 1.4 + sin(a) * 0.45), Vector3(x + cos(a) * 0.45, 1.7, 1.4 + sin(a) * 0.45)], 0.022, 0.022, E, W, 4)
	for x in [-3.3, 3.3]: m.dreh([[0.0, 0.0], [0.48, 0.0], [0.48, 0.06], [0.0, 0.06]], Vector3(x, 1.65, 1.4), 10, E, W); schaedel(Vector3(x, 1.9, 1.45), 1.8); _tuch_(Vector3(x * 0.55, 4.2, 0.2), Color(0.55, 0.14, 0.12))
	for x in [-1.9, 1.9]: m.dreh([[0.34, 0.0], [0.14, 0.3], [0.12, 1.1], [0.42, 1.4], [0.0, 1.35]], Vector3(x, 0, 3.4), 9, E, W); m.flamme(Vector3(x, 1.4, 3.4), 0.9, 1.0); hof(Vector3(x, 1.9, 3.4), 3.2, Color(1.0, 0.42, 0.12, 0.45)); k._saeule(ort(Vector3(x, 0, 3.4)), 0.35)
	licht(Vector3(0, 3.0, 3.4), 1.4)
func _bohrturm() -> void:
	for x in [-1, 1]: for z in [0.4, 2.6]: kl(Vector3(0.28, 5.2, 0.28), Vector3(x * 1.7, 2.6, z), Vector3(0, 0, x * 0.12), H, BRAUN)
	for y in [1.2, 2.8, 4.3]: kl(Vector3(3.6 - y * 0.3, 0.2, 0.2), Vector3(0, y, 0.4), Vector3.ZERO, H, BRAUN * 0.85); kl(Vector3(3.6 - y * 0.3, 0.2, 0.2), Vector3(0, y, 2.6), Vector3.ZERO, H, BRAUN * 0.85)
	m.dreh([[0.75, -0.12], [0.8, 0.0], [0.75, 0.12]], Vector3(0, 4.3, 1.5), 14, H, BRAUN * 1.1, Vector3(0, 0, PI / 2)); m.rohr([Vector3(0, 3.6, 1.5), Vector3(0, 0.5, 1.5)], 0.03, 0.03, Moebel.STROH, W, 4); gl(1.2); kristallbuschel(Vector3(0, 0, 1.5), 1.5, Color(1.2, 0.80, 0.30), 6, 1.2); hof(Vector3(0, 0.8, 1.5), 4.0, Color(1.0, 0.65, 0.2, 0.4)); licht(Vector3(0, 2.8, 3.2), 1.3)
	for x in [-1.3, 0, 1.3]: k._saeule(ort(Vector3(x, 0, 1.5)), 1.1)
	for x in [-3.8, 3.8]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x, 0, 0.8)); _spitzhacke(); _erzbrocken(); m.t0 = a
func _hochofen() -> void:
	m.dreh([[2.2, 0.0], [2.3, 0.4], [2.0, 0.6], [2.1, 2.2], [1.7, 3.4], [1.0, 4.6], [0.9, 6.8]], Vector3(0, 0, 1.2), 18, Moebel.ZIEGEL, Color(0.72, 0.56, 0.50)); for y in [0.9, 2.3, 3.5]: m.dreh([[2.16 - y * 0.10, -0.12], [2.18 - y * 0.10, 0.12]], Vector3(0, y, 1.2), 18, E, W)
	gl(5.0); m.dreh([[0.0, 0.0], [0.85, 0.0]], Vector3(0, 1.45, 3.28), 14, G, Color(1.0, 0.34, 0.06), Vector3(PI / 2, 0, 0)); m.dreh([[0.0, 0.0], [0.5, 0.0]], Vector3(0, 1.3, 3.30), 12, G, Color(1.0, 0.75, 0.3), Vector3(PI / 2, 0, 0)); gl(0); m.dreh([[0.85, -0.2], [0.88, 0.06], [1.1, 0.06], [1.14, -0.3]], Vector3(0, 1.45, 3.26), 14, E, W, Vector3(PI / 2, 0, 0)); for x in [-0.25, 0.25]: m.flamme(Vector3(x, 0.8, 3.45), 1.2, 1.0)
	hof(Vector3(0, 1.6, 3.6), 7.0, Color(1.0, 0.36, 0.08, 0.5)); licht(Vector3(0, 2.4, 4.4), 1.5); k._saeule(ort(Vector3(0, 0, 1.1)), 2.3); for x in [-1, 1]: m.rohr([Vector3(x * 1.9, 2.8, 1.2), Vector3(x * 3.4, 2.8, 0.8), Vector3(x * 3.8, 1.0, 0.6), Vector3(x * 3.8, 0.0, 0.6)], 0.24, 0.24, E, Color(1.2, 0.82, 0.6), 9)
func _kristallherz() -> void:
	kristallbuschel(Vector3(0, 0, 1.6), 5.0, Color(0.95, 0.42, 0.95), 9, 1.4, 0.7); for x in [-3.2, 3.2]: kristallbuschel(Vector3(x, 0, 1.0), 2.8, Color(0.50, 0.55, 1.0), 6, 1.2); k._saeule(ort(Vector3(x, 0, 0.8)), 0.8)
	k._saeule(ort(Vector3(0, 0, 1.4)), 1.6); hof(Vector3(0, 2.4, 1.6), 8.0, Color(0.85, 0.3, 1.0, 0.4)); licht(Vector3(0, 3.2, 3.4), 1.4)
func _eissarg() -> void:
	stufen(5.0, 2, G, EIS); gl(0.5); m.dreh([[0.85, -1.3], [0.95, -0.4], [0.9, 1.0], [0.6, 1.4]], Vector3(0, 1.2, 1.3), 6, G, Color(0.40, 0.78, 1.0), Vector3(0, 0, PI / 2), false); gl(0); m.dreh([[0.0, -0.9], [0.24, -0.8], [0.3, 0.3], [0.0, 0.9]], Vector3(0, 2.1, 1.3), 8, G, Color(0.25, 0.32, 0.45), Vector3(0, 0, PI / 2)); for i in 9: var x := -3.6 + i * 0.9; m.dreh([[0.42, -0.1], [0.36, 2.0], [0.0, 3.4 + 1.2 * cos(x * 0.6)]], Vector3(x, 0, 0.5), 6, G, EIS, Vector3(-0.05, i, 0), false)
	hof(Vector3(0, 1.8, 1.6), 5.5, Color(0.2, 0.6, 1.0, 0.45)); licht(Vector3(0, 3.0, 3.0), 1.4)
func _frostthron() -> void:
	stufen(6.6, 3, Q, Color(0.86, 0.96, 1.18)); sessel(1.35, G, EIS, Color(0.24, 0.36, 0.72), 0.72); gl(0.5); for i in 11: var x := -2.6 + i * 0.52; m.dreh([[0.20, -0.2], [0.24, 1.0], [0.0, 5.6 - absf(x) * 1.1]], Vector3(x, 0.4, 0.3), 6, G, Color(0.55, 0.84, 1.1), Vector3(0, 0, -x * 0.10), false)
	gl(0); hof(Vector3(0, 3.0, 0.9), 7.0, Color(0.25, 0.5, 1.0, 0.4)); licht(Vector3(0, 3.8, 3.4), 1.4); for x in [-1, 1]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x * 4.2, 0, 0)); _reifbanner(); m.t0 = a
	moebel("tafel", Vector3(4.6, 0, 2.6), PI / 2, 1.0, "grau"); k._saeule(ort(Vector3(5.0, 0, 2.6)), 1.0)
func _eisorgel() -> void:
	stufen(7.0, 2, Q, Color(0.92, 0.98, 1.12)); kl(Vector3(4.6, 1.8, 1.2), Vector3(0, 1.3, 0.8), Vector3.ZERO, Q, Color(0.95, 1.0, 1.15), 0.05); kl(Vector3(2.6, 0.12, 0.6), Vector3(0, 1.5, 1.6), Vector3.ZERO, H, Color(0.6, 0.65, 0.8)); kl(Vector3(2.4, 0.06, 0.4), Vector3(0, 1.59, 1.65), Vector3.ZERO, G, W * 1.2, 0.0)
	gl(0.45); for i in 17: var x := -2.8 + i * 0.35; var h := 2.4 + 3.2 * absf(cos(x * 0.95)); m.dreh([[0.05, 0.0], [0.15, 0.35], [0.15, h], [0.10, h + 0.02], [0.10, h - 0.3]], Vector3(x, 1.8, 0.55 + 0.12 * (i % 2)), 8, G, Color(0.62, 0.86, 1.15))
	gl(0); for x in [-1, 1]: var a := m.t0; m.t0 = a * Transform3D(Basis(), Vector3(x * 4.6, 0, 0)); _heiliger(); m.t0 = a; k._saeule(ort(Vector3(x * 4.6, 0, 0.5)), 0.6)
	hof(Vector3(0, 4.4, 1.2), 8.0, Color(0.62, 0.55, 1.0, 0.36)); licht(Vector3(0, 4.0, 3.8), 1.5); bahn(Vector3(0, 9.8, 0.8), Vector3(0, 1.6, 2.4), 1.2, 2.6, Color(0.70, 0.70, 1.0, 0.36))
