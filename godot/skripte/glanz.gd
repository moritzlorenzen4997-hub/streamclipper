class_name Glanz extends Node3D
# Licht der Kampfeffekte: ein kleiner Vorrat an Punktlichtern samt Schein im Dunst, dazu Umgebungslicht,
# dunkle Bodenkontakte und nasse Stellen. Die hellsten und nächsten Quellen bekommen je Bild ein Licht
const ZAHL := [2, 4, 6]      # Lichter je Grafikstufe
var h
var plaetze := []            # {l: OmniLight3D, s: Schein, m: Material}
var blitze := []             # kurze Lichter: {p, f, e, r, t, d, folgt}
var _wunsch := []            # Quellen dieses Bildes: [Rang, Ort, Farbe, Stärke, Reichweite]
var _um := Color.BLACK       # Anteil am Umgebungslicht, gleitend
var flecken := []            # dunkle Bodenkontakte
var pfuetzen := []           # {n, t, m}
func _init(haupt) -> void: h = haupt
func _ready() -> void:
	for i in ZAHL[2]:
		var l := OmniLight3D.new(); l.omni_attenuation = 1.15; l.light_specular = 0.7; l.shadow_enabled = false;   # Schattenkarten für Punktlichter stören in Räumen ohne Sonne die Leuchtflächen, siehe _schlag
		l.light_cull_mask = 0xFFFFF & ~(2 | 4); l.visible = false; add_child(l)
		var s: MeshInstance3D = h.u.leuchtpunkt(Color.WHITE, 6.8); var m: ShaderMaterial = h.u.m_lampe.duplicate(); s.material_override = m; s.layers = 2; s.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8)); s.visible = false; add_child(s); plaetze.append({"l": l, "s": s, "m": m})
	var g := Gradient.new(); g.colors = PackedColorArray([Color(0, 0, 0, 0.72), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0)]); g.offsets = PackedFloat32Array([0.0, 0.5, 1.0]); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(0.5, 0.0); t.width = 64; t.height = 64
	var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.albedo_texture = t; fm.render_priority = -1
	for i in 16: var q := PlaneMesh.new(); q.size = Vector2(2, 2); var n := MeshInstance3D.new(); n.mesh = q; n.material_override = fm; n.cast_shadow = 0; n.layers = 2; n.visible = false; add_child(n); flecken.append(n)
	# Pfützen: glatt und dunkel, damit sich Himmel und Lichter darin spiegeln
	for i in 3:
		var pm := StandardMaterial3D.new(); pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pm.albedo_color = Color(0.05, 0.08, 0.10); pm.albedo_texture = _pfuetzbild(i); pm.roughness = 0.06; pm.metallic_specular = 0.9; pm.render_priority = -1
		var q := PlaneMesh.new(); q.size = Vector2(2, 2); var n := MeshInstance3D.new(); n.mesh = q; n.material_override = pm; n.cast_shadow = 0; n.visible = false; add_child(n); pfuetzen.append({"n": n, "t": 99.0, "m": pm, "r": 1.0})
func _pfuetzbild(saat: int) -> ImageTexture:
	var b := Image.create(64, 64, false, Image.FORMAT_RGBA8); var r := FastNoiseLite.new(); r.seed = saat; r.frequency = 0.05
	for y in 64: for x in 64: var v := Vector2(x - 31.5, y - 31.5) / 31.5; b.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.92, 0.72, v.length() + r.get_noise_2d(x, y) * 0.55) * smoothstep(1.0, 0.85, v.length())))
	b.generate_mipmaps(); return ImageTexture.create_from_image(b)

# ── Quellen ──
# Kurzes Aufleuchten. folgt = Knoten, an dem das Licht hängt
func glueh(p: Vector3, f: Color, e: float, d: float, r := 9.0, folgt = null) -> void:
	if blitze.size() > 24: blitze.pop_front()
	blitze.append({"p": p, "f": f, "e": e, "r": r, "t": 0.0, "d": d, "folgt": weakref(folgt) if folgt else null, "v": p - folgt.position if folgt else Vector3.ZERO})
# Dauerlicht, jedes Bild neu anmelden
func leuchte(p: Vector3, f: Color, e: float, r := 7.0) -> void:
	var d := p.distance_to(h.held.position); if d > 45.0 or e < 0.05: return
	_wunsch.append([e / (4.0 + d), p, f, e, r])
# Vor den Körper in Richtung Kamera, sonst träfe das Licht nur die Innenseite des Modells
func _davor(w, hoch: float) -> Vector3:
	var p: Vector3 = w.position + Vector3(0, w.hoch * hoch, 0); var v: Vector3 = h.held.kam.global_position - p; v.y = 0; return p + v.normalized() * (w.rad + 0.55)
func nass(p: Vector3, r: float) -> void:
	if h.kerker == null and W.wasser(p.x, p.z) > W.HL(p.x, p.z): return
	var b: Dictionary = pfuetzen[0]
	for x in pfuetzen: if x.t > b.t: b = x
	b.t = 0.0; b.r = r; b.n.visible = true; _legt(b.n, p, r, 0.045); b.n.rotate_object_local(Vector3.UP, randf() * TAU)
func _legt(n: Node3D, p: Vector3, r: float, ab: float) -> void:
	n.position = Vector3(p.x, W.H(p.x, p.z) + ab, p.z); n.basis = (Basis.IDENTITY if h.kerker != null else Basis(Quaternion(Vector3.UP, W.nrm(p.x, p.z)))).scaled_local(Vector3(r, 1, r))

func _sammle() -> void:
	var z := Time.get_ticks_msec() * 0.001
	for g in h.geschosse:
		var p: Vector3 = g.n.position; var fl := 0.88 + 0.12 * sin(z * 31.0 + p.x)
		match g.art:
			"ball": var f: Array = Ball.farben(g.el); leuchte(p, f[1].lerp(f[0], 0.35), (4.6 + 0.4 * g.rg) * fl, 8.5)
			"feuer", "feuerpfeil": leuchte(p, Color(1.0, 0.46, 0.14), 3.2 * fl, 6.5)
			"gift": leuchte(p, Color(0.45, 0.9, 0.2), 1.9, 5.0)
	for w in h.wesen:
		if not w.lebt(): continue
		if w.brennt > 0.0: leuchte(_davor(w, 0.65), Color(1.0, 0.45, 0.12), (2.7 + 0.5 * sin(z * 17.0 + w.position.x) + 0.4 * sin(z * 29.0)) * minf(1.0, w.brennt * 1.5), 6.5)
		elif w.schock > 0.0: leuchte(_davor(w, 0.7), Color(0.55, 0.72, 1.0), 4.2 * (0.35 + 0.65 * float(sin(z * 47.0) + sin(z * 71.0) > 0.0)), 7.0)
		elif w.fessel > 0.0: leuchte(_davor(w, 0.3), Color(0.50, 0.95, 0.30), 1.1, 4.0)
	# volle Wut: die Klinge glimmt, der Boden um den Helden mit
	var he = h.held
	if float(S.d.wut) >= 1.0 and h.zustand == "spiel": var f: Array = Zauber.farben(); leuchte(he.position + Vector3(sin(he.yaw + 0.9), 0.0, cos(he.yaw + 0.9)) * 0.9 + Vector3(0, 1.0, 0), f[1].lerp(f[0], 0.3), 3.4 + 0.6 * sin(z * 3.2), 5.5)
	# Warnringe werfen etwas Licht auf den Boden, je näher der Schlag, desto heller
	for r in h.ringe: leuchte(r.n.position + Vector3(0, 0.7, 0), r.m.get_shader_parameter("farbe"), 1.5 * clampf(r.t / r.d, 0.0, 1.0), 4.5)

func schritt(dt: float) -> void:
	_wunsch.clear(); _sammle()
	for b in blitze.duplicate():
		b.t += dt; var q: float = b.t / b.d; if q >= 1.0: blitze.erase(b); continue
		if b.folgt:
			var n = b.folgt.get_ref(); if n: b.p = n.position + b.v
		leuchte(b.p, b.f, b.e * minf(1.0, 0.45 + q * 9.0) * pow(1.0 - q, 1.35), b.r)
	_wunsch.sort_custom(func(x, y): return x[0] > y[0]); var q_: int = h.u.qual; var n_: int = ZAHL[q_]; var drin: bool = h.kerker != null; var um := Color.BLACK
	for i in plaetze.size():
		var pl: Dictionary = plaetze[i]; var an: bool = i < n_ and i < _wunsch.size(); pl.l.visible = an; pl.s.visible = an and q_ > 0; if not an: continue
		var w: Array = _wunsch[i]; pl.l.position = w[1]; pl.l.light_color = w[2]; pl.l.light_energy = w[3] * (1.0 if drin or h.u.tag() < 0.4 else 1.35); pl.l.omni_range = w[4]
		if q_ > 0: pl.s.position = w[1]; pl.m.set_shader_parameter("farbe", w[2]); pl.s.set_instance_shader_parameter("kraft", clampf(w[3] * 0.16, 0.0, 1.5))
		var nah: float = clampf(1.0 - w[1].distance_to(h.held.position) / 16.0, 0.0, 1.0); um += w[2] * w[3] * nah * 0.022
	# Umgebungslicht nimmt kurz die Farbe des Effekts an. umwelt.gd setzt den Grundwert jedes Bild neu, Innenräume nicht
	_um = _um.lerp(um, minf(1.0, dt * 14.0))
	if not (h.kerker is Innen) and _um.r + _um.g + _um.b > 0.004:
		var e: Environment = h.u.umg; var k: float = e.ambient_light_energy; var c: Color = e.ambient_light_color * k + _um; var m: float = maxf(0.001, maxf(c.r, maxf(c.g, c.b))); e.ambient_light_color = Color(c.r / m, c.g / m, c.b / m); e.ambient_light_energy = m
	# Bodenkontakte: Ranken, fliegende Felsen und wer gerade springt
	var i := 0
	for r in h.ball.ranken: if r.n.visible and i < flecken.size(): _fleck(i, r.n.position, r.breit * 1.75 * clampf(r.n.scale.y / maxf(0.1, r.hoch), 0.2, 1.0), 0.0); i += 1
	for g in h.geschosse: if g.art == "fels" and i < flecken.size(): _fleck(i, g.n.position, 0.95, minf(0.85, (g.n.position.y - W.H(g.n.position.x, g.n.position.z)) * 0.12)); i += 1
	for w in h.wesen: if w.luft > 0.05 and w.lebt() and i < flecken.size(): _fleck(i, w.position, (w.rad + 0.35) * 1.4, minf(0.7, w.luft * 0.22)); i += 1
	# Schlagschatten: das hellste Effektlicht wirft von jeder Figur in der Nähe einen langen Schatten
	if not _wunsch.is_empty() and _wunsch[0][3] > 1.2:
		var l: Array = _wunsch[0]; i = _schlag(i, l, h.held.position, 1.75, 0.34)
		for w in h.wesen: if i < flecken.size() and w.lebt(): i = _schlag(i, l, w.position - Vector3(0, w.luft, 0), w.hoch, w.rad)
	for j in range(i, flecken.size()): flecken[j].visible = false
	for p in pfuetzen:
		if not p.n.visible: continue
		p.t += dt; p.m.albedo_color.a = 0.72 * smoothstep(0.0, 0.25, p.t) * (1.0 - smoothstep(9.0, 14.0, p.t)); if p.t > 14.0: p.n.visible = false
func _schlag(i: int, l: Array, p: Vector3, hoch: float, rad: float) -> int:
	if i >= flecken.size(): return i
	var v: Vector3 = p - l[1]; var ly: float = maxf(0.5, -v.y); v.y = 0.0; var d := v.length(); if d < 0.5 or d > l[4] * 0.9: return i
	var lang: float = clampf(hoch * d / ly, 0.9, 3.6) * 0.5; v /= d; var m := p + v * (lang + rad * 0.2); var n: MeshInstance3D = flecken[i]; n.visible = true; _legt(n, m, 1.0, 0.07)
	n.basis = n.basis * Basis(Vector3.UP, atan2(v.x, v.z)) * Basis.from_scale(Vector3(rad * 1.5, 1.0, lang * 1.15)); n.transparency = clampf(1.0 - minf(1.0, l[3] * 0.24) * (1.0 - d / (l[4] * 0.9)) * 1.3, 0.0, 1.0); return i + 1
func _fleck(i: int, p: Vector3, r: float, hell: float) -> void: var n: MeshInstance3D = flecken[i]; n.visible = true; _legt(n, p, r, 0.05); n.transparency = hell
# Selbstleuchtendes braucht kein Licht. Ebene 4 hält es aus den Schattenlichtern heraus, die es sonst doppelt zeichnen
static func ebene(n: Node) -> void:
	if n is GeometryInstance3D and n.layers == 1:
		var m = n.material_override if n.material_override else (n.mesh.surface_get_material(0) if n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0 else n.mesh.surface_get_material(0) if n is CPUParticles3D and n.mesh else null)
		if (m is ShaderMaterial and "unshaded" in m.shader.code) or (m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED): n.layers = 4
	for c in n.get_children(): ebene(c)
func vorfuehren(p: Vector3) -> void:
	for x in plaetze: x.l.visible = true; x.l.position = p; x.s.visible = true; x.s.position = p
	for n in flecken: n.visible = true; n.position = p
	for x in pfuetzen: x.n.visible = true; x.n.position = p
func raeumen() -> void:
	blitze.clear(); _um = Color.BLACK
	for x in plaetze: x.l.visible = false; x.s.visible = false
	for n in flecken: n.visible = false
	for x in pfuetzen: x.n.visible = false; x.t = 99.0
