class_name Zuege extends Node3D
# Eigene Kampfkünste je Gegnerart: Schwertfolgen als Tabelle, dazu Fesselseil, Bodenflächen und Einschläge
# Schritt: t Dauer, h Trefferzeitpunkt (Anteil), c Bewegungen, r Reichweite dazu, f Schaden, e Blickwinkel, v Tempo nach vorn, s zur Seite, w Rückstoß, p Wurfgeschoss, b Beben
const SEQ := {
	"kreuz": [{"t": 0.62, "h": 0.48, "c": ["hieb"], "f": 0.6, "v": 3.4}, {"t": 0.5, "h": 0.42, "c": ["hieb2", "hieb3"], "f": 0.85, "v": 4.2, "w": 3.5}],
	"dreier": [{"t": 0.6, "h": 0.48, "c": ["hieb2", "hieb"], "f": 0.5, "v": 3.2}, {"t": 0.48, "h": 0.42, "c": ["hieb"], "f": 0.5, "v": 3.2}, {"t": 0.95, "h": 0.55, "c": ["zwei", "hieb3"], "r": 0.5, "f": 1.1, "e": 0.0, "v": 2.6, "w": 6.0}],
	"stiche": [{"t": 0.55, "h": 0.5, "c": ["stoss", "dolch", "hieb"], "r": 0.5, "f": 0.42, "e": 0.75, "v": 4.5}, {"t": 0.36, "h": 0.45, "c": ["stoss", "dolch", "hieb"], "r": 0.5, "f": 0.42, "e": 0.75, "v": 4.5}, {"t": 0.45, "h": 0.45, "c": ["stoss", "dolch", "hieb"], "r": 0.8, "f": 0.8, "e": 0.7, "v": 7.0, "w": 4.0}],
	"ueberkopf": [{"t": 1.5, "h": 0.6, "c": ["axthieb", "slam", "hieb3"], "r": 0.5, "f": 1.75, "e": 0.45, "v": 1.8, "w": 6.5, "b": 0.6}],
	"sichel": [{"t": 1.15, "h": 0.55, "c": ["zwei", "hieb3", "hieb"], "r": 0.9, "f": 1.05, "e": -0.25, "v": 2.2, "w": 4.5}],
	"finte": [{"t": 0.42, "h": 9.0, "c": ["hieb"], "s": 5.5}, {"t": 0.42, "h": 0.42, "c": ["stoss", "hieb2"], "r": 0.6, "f": 1.15, "e": 0.55, "v": 7.5, "w": 3.0}],
	"umlauf": [{"t": 0.6, "h": 9.0, "c": ["kampflauf", "lauf"], "s": 8.0, "v": 2.0}, {"t": 0.5, "h": 0.42, "c": ["hieb3", "dolch", "angriff", "hieb"], "r": 0.5, "f": 1.05, "v": 5.0, "w": 2.0}],
	"rueckzug": [{"t": 0.42, "h": 9.0, "c": ["kampfgeh", "geh"], "v": -7.5}, {"t": 0.62, "h": 0.55, "c": ["stoss", "hieb", "angriff"], "r": 0.7, "f": 1.3, "e": 0.6, "v": 12.0, "w": 5.0}],
	"durchlauf": [{"t": 0.45, "h": 9.0, "c": ["kampf", "steh"]}, {"t": 0.55, "h": 0.4, "c": ["hieb2", "angriff", "hieb"], "r": 0.4, "f": 1.1, "e": 0.0, "v": 13.0, "w": 2.0, "g": 1}, {"t": 0.6, "h": 0.5, "c": ["hieb3", "angriff2", "hieb"], "f": 0.7, "v": 3.0}],
	"schildstoss": [{"t": 0.75, "h": 0.5, "c": ["stoss", "hieb2"], "r": 0.2, "f": 0.6, "e": 0.4, "v": 7.0, "w": 10.0, "k": 0.5}, {"t": 0.5, "h": 0.45, "c": ["hieb"], "r": 0.6, "f": 0.8, "v": 6.0}],
	"konter": [{"t": 0.42, "h": 0.4, "c": ["stoss", "hieb2", "hieb"], "r": 0.7, "f": 1.1, "e": 0.3, "v": 6.0, "w": 5.0}],
	"messer": [{"t": 0.75, "h": 0.55, "c": ["schleuder", "hieb"], "p": "messer"}, {"t": 0.5, "h": 0.5, "c": ["schleuder", "hieb2"], "p": "messer"}],
	"axtwurf": [{"t": 1.0, "h": 0.55, "c": ["schleuder", "hieb3"], "p": "axt"}],
	"knochen": [{"t": 0.95, "h": 0.55, "c": ["schleuder", "magie", "hieb3"], "p": "knochen"}],
	"fass": [{"t": 1.15, "h": 0.55, "c": ["schleuder", "axthieb", "hieb3"], "p": "fass"}],
	"kelch": [{"t": 0.9, "h": 0.55, "c": ["schleuder", "magie", "hieb3"], "p": "kelch"}, {"t": 0.6, "h": 0.5, "c": ["schleuder", "hieb"], "p": "kelch"}],
	"sand": [{"t": 0.8, "h": 0.5, "c": ["schleuder2", "schleuder", "hieb2"], "r": 2.2, "f": 0.15, "e": 0.55, "z": 2.6}, {"t": 0.5, "h": 0.45, "c": ["hieb"], "r": 0.4, "f": 0.8, "v": 6.0}],
	"biss": [{"t": 0.5, "h": 0.5, "c": ["angriff"], "r": 0.3, "f": 0.6, "v": 7.0}, {"t": 0.5, "h": 0.4, "c": ["angriff2", "angriff"], "f": 0.45, "v": -3.0, "zerr": 1}, {"t": 0.4, "h": 9.0, "c": ["lauf"], "v": -6.0}],
	"hochwurf": [{"t": 0.35, "h": 9.0, "c": ["steh"]}, {"t": 0.6, "h": 0.45, "c": ["angriff"], "r": 0.3, "f": 1.15, "v": 7.0, "w": 12.0}],
	"pranken": [{"t": 0.7, "h": 0.5, "c": ["angriff"], "r": 0.3, "f": 0.7, "e": 0.0, "v": 3.0}, {"t": 0.6, "h": 0.45, "c": ["angriff2", "angriff"], "r": 0.3, "f": 0.7, "e": 0.0, "v": 3.5}, {"t": 1.1, "h": 0.55, "c": ["angriff2", "angriff"], "r": 0.8, "f": 1.2, "e": 0.0, "v": 2.0, "w": 7.0, "b": 0.5}],
	"griff": [{"t": 0.7, "h": 0.55, "c": ["angriff2", "stoss", "hieb"], "r": 0.1, "f": 0.5, "e": 0.4, "v": 8.0, "k": 1.3}, {"t": 0.6, "h": 0.5, "c": ["angriff", "hieb3"], "r": 0.6, "f": 0.7}, {"t": 0.7, "h": 0.5, "c": ["angriff2", "hieb3"], "r": 0.6, "f": 0.8, "w": 9.0}]}
# Welche Waffe welche Kunst bevorzugt: so ficht jeder Gauner anders
const STIL := {"w_axt": ["ueberkopf", "sichel", "wirbel"], "w_dolch": ["messer", "umlauf", "stiche"], "w_keule": ["ueberkopf", "sand", "sprung"], "w_schwert": ["kreuz", "finte", "stoss"], "w_langschwert": ["finte", "rueckzug", "stiche"], "w_breitschwert": ["dreier", "schildstoss", "sichel"]}
const FARBE := {"gift": Color(0.45, 0.85, 0.15), "sporen": Color(0.75, 0.55, 0.95), "honig": Color(1.0, 0.65, 0.12), "feuer": Color(1.0, 0.42, 0.10), "eis": Color(0.50, 0.82, 1.0), "wasser": Color(0.25, 0.60, 0.95), "stein": Color(0.6, 0.55, 0.5), "kristall": Color(0.75, 0.45, 1.0), "schatten": Color(0.65, 0.2, 1.0), "seite": Color(1.0, 0.92, 0.70), "ranke": Color(0.55, 0.95, 0.30), "kette": Color(0.75, 0.75, 0.80), "asche": Color(0.55, 0.65, 0.75), "licht": Color(1.0, 0.95, 0.7)}
const DING := {"messer": ["w_dolch", 1.0], "axt": ["w_axt", 1.2], "knochen": ["w_keule", 0.75], "fass": ["barrel_a", 0.8], "kelch": ["vase", 0.6]}
var h: Haupt
var flaechen := []           # {n, p, r, t, d, art, k}
var _seil: MultiMeshInstance3D
var _seilm: StandardMaterial3D
var _s := {}                 # {w, t, d, zieh, art}
func _init(haupt) -> void: h = haupt
func _ready() -> void:
	for i in 14:
		var n := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(2, 2); n.mesh = q; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = _pfuetze(); m.render_priority = -1; n.material_override = m; n.cast_shadow = 0; n.visible = false; add_child(n); flaechen.append({"n": n, "t": 9.0, "d": 0.0, "p": Vector3.ZERO, "r": 1.0, "art": "", "k": 0.0, "x": 0.0})
	_seil = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var c := CapsuleMesh.new(); c.radius = 0.075; c.height = 0.75; c.radial_segments = 10; c.rings = 2; _seilm = StandardMaterial3D.new(); _seilm.roughness = 0.8; c.material = _seilm; mm.mesh = c; mm.instance_count = 22; _seil.multimesh = mm; _seil.visible = false; _seil.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 30, 60)); add_child(_seil)
static var _pf: ImageTexture
static func _pfuetze() -> ImageTexture:
	if _pf: return _pf
	var r := FastNoiseLite.new(); r.frequency = 0.035; r.seed = 4; var b := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128: for x in 128: var v := Vector2(x - 63.5, y - 63.5) / 63.5; var l := v.length() + r.get_noise_2d(x, y) * 0.28; var a := 1.0 - smoothstep(0.62, 0.90, l); b.set_pixel(x, y, Color(1, 1, 1, a * (0.62 + 0.38 * clampf(r.get_noise_2d(x * 3.0, y * 3.0) + 0.5, 0, 1))))
	b.generate_mipmaps(); _pf = ImageTexture.create_from_image(b); return _pf

# ── Bodenflächen: Gift brennt, Honig und Eis bremsen ──
func flaeche(p: Vector3, r: float, art: String, d: float, k: float) -> void:
	var e = null; for f in flaechen: if f.t >= f.d: e = f; break
	if e == null: return
	e.p = Vector3(p.x, W.H(p.x, p.z), p.z); e.r = r; e.art = art; e.d = d; e.k = k; e.t = 0.0; e.x = 0.0; var n: MeshInstance3D = e.n; n.visible = true; var nr := Vector3.UP if W.kerker else W.nrm(p.x, p.z); n.transform = Transform3D(Basis(Quaternion(Vector3.UP, nr)) * Basis(Vector3.UP, randf() * TAU), e.p + nr * 0.06)
# Einschlag nach einer Verzögerung: art bestimmt Aussehen und Folge
func zone(p: Vector3, r: float, spaet: float, art: String, k: float, von = null) -> void:
	var q := Vector3(p.x, W.H(p.x, p.z), p.z); var we: WeakRef = weakref(von) if von else null
	if art in ["stein", "kristall"] and (von == null or randf() < 0.8):
		h.ring(maxf(0.0, spaet - 0.5), func(): if h.zustand == "spiel" and not (we and we.get_ref() == null): h.geschoss(q + Vector3(randf_range(-1, 1), 8.5 if h.kerker == null else 3.6, randf_range(-1, 1)), 0.0, null, k, false, "fels", q)); return
	h.fx("staub", q); h.ring(spaet, func(): if h.zustand == "spiel" and not (we and we.get_ref() == null): _trifft(q, r, art, k))
func _trifft(q: Vector3, r: float, art: String, k: float) -> void:
	var f: Color = FARBE.get(art, Color.WHITE); h.glanz.glueh(q + Vector3(0, 0.8, 0), f, 3.0, 0.7, 6.0); var ho: Vector3 = q + Vector3(0, 0.5, 0)
	match art:
		"feuer": h.fx("feuer", ho); Efk.spiel("feuer", ho, r * 0.7); Ton.bei("boom", q, 0.5); flaeche(q, r, art, 3.5, k * 0.18)
		"gift", "sporen": h.fx("saft", ho); h.fx("staub", ho); Ton.bei("platsch" if Ton.EINZEL.has("platsch") else "potion", q, 0.5); flaeche(q, r * 1.15, art, 5.0, k * 0.16)
		"honig": h.fx("saft", ho); Ton.bei("potion", q, 0.5); flaeche(q, r * 1.3, art, 6.0, 0.0)
		"eis": h.ball.ranken_boden(q, r, true); Efk.spiel("eis", q, r * 0.6); Ton.bei("eis" if Ton.EINZEL.has("eis") else "klirr", q, 0.7); flaeche(q, r * 1.2, art, 3.0, 0.0)
		"wasser": h.fx("platsch", ho); Efk.spiel("licht", ho, r * 0.5, Color(0.4, 0.7, 1.0)); Ton.bei("potion", q, 0.6)
		"schatten", "seite", "asche": h.fx("schatten" if art != "seite" else "funken", ho); Efk.spiel("schatten", ho, r * 0.5); Ton.bei("cast", q, 0.5)
		"licht": Efk.spiel("licht", q, r * 0.7); h.fx("funken", ho); Ton.bei("cast", q, 0.6)
		"ranke": h.ball.ranken_boden(q, r); h.fx("staub", q); Ton.bei("ast", q, 0.8)
		_: h.fx("staub", ho); h.fx("splitter", ho); Ton.bei("steinschlag", q, 0.6)
	var v := h.held.position - q; v.y = 0; if v.length() < r + 0.15: h.held.schaden(k, q, "brand" if art == "feuer" else "")

# ── Seil: Ranke, Kette, Wasserarm oder Netz packt den Helden und zieht ihn heran ──
func fang(w, art: String, d: float, zieh: float) -> void:
	_s = {"w": weakref(w), "t": 0.0, "d": d, "zieh": zieh, "art": art, "fest": false}; var f: Color = {"ranke": Color(0.20, 0.30, 0.09), "kette": Color(0.42, 0.42, 0.45), "wasser": Color(0.20, 0.45, 0.62), "faden": Color(0.95, 0.80, 0.42), "schatten": Color(0.22, 0.08, 0.34)}.get(art, Color.GRAY)
	_seilm.albedo_color = f; _seilm.metallic = 0.85 if art == "kette" else 0.0; _seilm.roughness = 0.35 if art in ["kette", "wasser"] else 0.85; _seil.visible = true
func _seilzug(dt: float) -> void:
	if _s.is_empty(): return
	var w = _s.w.get_ref(); _s.t += dt; var hd: Held = h.held
	if w == null or w.tot or w.schock > 0.0 or h.zustand != "spiel" and h.zustand != "rede" or S.d.hp <= 0.0 or (_s.fest and hd.fessel <= 0.0) or _s.t > _s.d + 0.7: _seil.visible = false; hd.fessel = 0.0; _s = {}; return
	var a: Vector3 = w.position + Vector3(0, w.hoch * 0.55, 0); var ziel := hd.position + Vector3(0, 1.0, 0)
	if not _s.fest:
		# schnellt in 0,3 s heran; wer da rollt oder zur Seite springt, entkommt
		if not _s.has("b"): _s["b"] = ziel
		var q := minf(1.0, _s.t / 0.32); _leg(a, a.lerp(_s.b, q))
		if q >= 1.0:
			if ziel.distance_to(_s.b) < 1.35 and hd.st != "rolle" and hd.schutz <= 0.0: _s.fest = true; hd.fessel = _s.d; hd.st = "frei" if hd.st != "tod" else hd.st; h.fx("staub", hd.position); Ton.bei("ast", hd.position, 0.8); hd.wackel = maxf(hd.wackel, 0.4); if not S.d.has("fesseltipp"): S.d["fesseltipp"] = 1; S.sag("Gefesselt! Schlag oder rolle mehrmals, um dich loszureißen.", "auftrag")
			else: _seil.visible = false; _s = {}
		return
	var v: Vector3 = w.position - hd.position; v.y = 0; var nah: float = w.a.r * 0.7 + w.rad * 0.3
	if _s.zieh > 0.0 and v.length() > nah: hd.position = W.geh(hd.position, v.normalized() * minf(_s.zieh * dt, v.length() - nah), 0.38)
	_leg(a, ziel)
func _leg(a: Vector3, b: Vector3) -> void:
	var mm := _seil.multimesh; var n := mm.instance_count; var l := a.distance_to(b); var quer := (b - a).cross(Vector3.UP).normalized(); var z := h.zeit; var alt := a
	var pkt := func(q: float) -> Vector3: return a.lerp(b, q) + Vector3(0, sin(q * PI) * (-0.10 * l + sin(z * 9.0 + q * 11.0) * 0.12), 0) + quer * sin(q * 9.0 + z * 13.0) * 0.16 * sin(q * PI)
	for i in n:
		var p: Vector3 = pkt.call((i + 1.0) / n); var d := p - alt; var le := maxf(0.01, d.length()); var y := d / le; var x := y.cross(Vector3(0.3, 0.1, 0.9)).normalized(); mm.set_instance_transform(i, Transform3D(Basis(x * (1.25 - 0.6 * i / n), y * (le * 1.5 / 0.75), x.cross(y) * (1.25 - 0.6 * i / n)), (p + alt) * 0.5)); alt = p

func schritt(dt: float) -> void:
	_seilzug(dt); var hd: Held = h.held; hd.zaeh = move_toward(hd.zaeh, 0.0, dt * 2.0)
	for f in flaechen:
		if f.t >= f.d: continue
		f.t += dt; if f.t >= f.d: f.n.visible = false; continue
		var a := smoothstep(0.0, 0.25, f.t) * (1.0 - smoothstep(f.d - 0.8, f.d, f.t)); var g: float = f.r * (0.6 + 0.4 * smoothstep(0.0, 0.4, f.t)); f.n.scale = Vector3(g, 1, g); var c: Color = FARBE[f.art]; f.n.material_override.albedo_color = Color(c.r * 0.8, c.g * 0.8, c.b * 0.8, a * (0.55 if f.art != "feuer" else 0.8)); h.glanz.leuchte(f.p + Vector3(0, 0.5, 0), c, 0.7 * a, 4.5)
		f.x -= dt; var drin: bool = Vector2(f.p.x - hd.position.x, f.p.z - hd.position.z).length() < f.r * 0.9
		if drin and f.art in ["honig", "eis", "gift", "sporen"]: hd.zaeh = maxf(hd.zaeh, 0.55 if f.art == "honig" else 0.3)
		if f.x <= 0.0:
			f.x = 0.55; if f.art == "feuer": h.fx("feuer", f.p + Vector3(randf_range(-0.5, 0.5) * f.r, 0.3, randf_range(-0.5, 0.5) * f.r))
			if drin and f.k > 0.0 and h.zustand == "spiel" and hd.st != "rolle" and hd.st != "tod": S.d.hp = maxf(1.0, S.d.hp - f.k * (1.0 - S.abwehr())); h.ui.rot = maxf(h.ui.rot, 0.35); h.ui.zahl(hd.position + Vector3(0, 1.7, 0), str(maxi(1, roundi(f.k * (1.0 - S.abwehr())))), FARBE[f.art])
func raeumen() -> void:
	for f in flaechen: f.t = f.d; f.n.visible = false
	_s = {}; _seil.visible = false; h.held.fessel = 0.0; h.held.zaeh = 0.0
