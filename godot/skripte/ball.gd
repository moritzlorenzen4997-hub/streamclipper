class_name Ball extends Node3D
# Der Zauberball und seine Elemente: Flugbild, Einschlag, Wirkung, Ranken
const EL := {
	"": [Color(1.0, 0.72, 1.0), Color(0.45, 0.07, 0.98)],
	"feuer": [Color(1.0, 0.84, 0.42), Color(1.0, 0.24, 0.02)],
	"wasser": [Color(0.75, 0.97, 1.0), Color(0.04, 0.36, 0.95)],
	"erde": [Color(0.86, 1.0, 0.52), Color(0.20, 0.50, 0.07)],
	"blitz": [Color(1.0, 1.0, 0.92), Color(0.30, 0.52, 1.0)]}
# Wer ist gegen was empfindlich?
const SCHWACH := {"feuer": ["ranke", "rankenmutter", "wurzel", "frostkoenig"], "wasser": ["golem", "koloss", "brand"], "erde": ["wolf", "graumaul", "eber", "baer"], "blitz": ["skelett", "graf", "gloeckner", "alter"]}
var h: Haupt
var kugel: SphereMesh
var mats := {}               # Element -> Material des Kerns
var wellen := []             # Druckwellen
var spritzer := []           # Funkenregen
var scheine := []
var rankmesh: ArrayMesh
var ranken := []             # {n, w, t, d}
var _nr := 0
func _init(haupt: Haupt) -> void: h = haupt
static func farben(el: String) -> Array: return Zauber.farben() if el == "" else EL[el]
func _mat(el: String, welle := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/ball.gdshader"); m.set_shader_parameter("rausch", h.u.rausch); m.set_shader_parameter("welle", welle); m.set_shader_parameter("zack", 1.0 if el == "blitz" else 0.0); _toene(m, farben(el)); return m
func _toene(m: ShaderMaterial, f: Array) -> void: m.set_shader_parameter("innen", Vector3(f[0].r, f[0].g, f[0].b)); m.set_shader_parameter("aussen", Vector3(f[1].r, f[1].g, f[1].b))
func _funken(n: int, dauer: float, gr: float) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.amount = n; c.lifetime = dauer; c.scale_amount_min = 0.4; c.scale_amount_max = 1.3; c.scale_amount_curve = h._kurve(); var q := QuadMesh.new(); q.size = Vector2(gr, gr); var m := StandardMaterial3D.new(); m.shading_mode = 0; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = 1; m.blend_mode = 1; m.albedo_texture = h.u._punkt(); m.vertex_color_use_as_albedo = true; q.material = m; c.mesh = q; c.cast_shadow = 0; return c
func _ready() -> void:
	kugel = SphereMesh.new(); kugel.radius = 1.0; kugel.height = 2.0; kugel.radial_segments = 20; kugel.rings = 12
	for k in EL: mats[k] = _mat(k)
	for n in 3:
		var m := MeshInstance3D.new(); m.mesh = kugel; m.material_override = _mat("", 1.0); m.cast_shadow = 0; m.visible = false; add_child(m); wellen.append(m)
		var c := _funken(34, 0.75, 0.13); c.emitting = false; c.one_shot = true; c.explosiveness = 0.96; c.direction = Vector3.UP; c.spread = 100; c.initial_velocity_min = 2.0; c.initial_velocity_max = 8.5; c.gravity = Vector3(0, -9, 0); add_child(c); spritzer.append(c)
		var s: MeshInstance3D = h.u.leuchtpunkt(Color.WHITE, 1.0); s.visible = false; add_child(s); scheine.append(s)
	rankmesh = _rankbau(); for n in 5: var m := MeshInstance3D.new(); m.mesh = rankmesh; m.visible = false; add_child(m); ranken.append({"n": m, "w": null, "t": 0.0, "d": 0.0, "hoch": 1.0, "breit": 1.0})
# Fünf Triebe, die sich nach oben winden
func _rankbau() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var b := 0; var r := RandomNumberGenerator.new(); r.seed = 7
	for t in 5:
		var a0 := t / 5.0 * TAU; var win := r.randf_range(2.2, 4.2) * (1.0 if t % 2 else -1.0); var ho := r.randf_range(0.65, 1.0); var alt := Vector3.ZERO
		var pkt := func(q: float) -> Vector3: var a := a0 + win * q; var ra := lerpf(1.25, 0.72, smoothstep(0.0, 0.35, q)) - 0.14 * q; return Vector3(cos(a) * ra, q * ho - 0.06, sin(a) * ra)
		for s in 15:
			var q := s / 14.0; var p: Vector3 = pkt.call(q); var v: Vector3 = (pkt.call(q + 0.02) - p).normalized(); var x := v.cross(Vector3.UP).normalized(); var y := x.cross(v); var d := lerpf(0.105, 0.012, q)
			for k in 6: var w := k / 6.0 * TAU; var nn := x * cos(w) + y * sin(w); st.set_normal(nn); st.set_color(Color(0.23, 0.15, 0.07).lerp(Color(0.16, 0.36, 0.07), q)); st.add_vertex(p + nn * d)
			if s > 0: for k in 6: var k2 := (k + 1) % 6; var i := b + (s - 1) * 6; for z in [i + k, i + k + 6, i + k2, i + k2, i + k + 6, i + k2 + 6]: st.add_index(z)
		b += 90
		# Blätter und Dornen
		for s in 6:
			var q := 0.2 + s * 0.13; var p: Vector3 = pkt.call(q); var o := Vector3(p.x, 0.5, p.z).normalized().rotated(Vector3.UP, r.randf_range(-0.8, 0.8)); var e := o.cross(Vector3.UP).normalized() * 0.07; var f := Color(0.20, 0.46, 0.08).lerp(Color(0.38, 0.62, 0.14), r.randf())
			for c in [p, p + o * 0.12 + e, p + o * 0.27, p + o * 0.12 - e]: st.set_normal(Vector3.UP); st.set_color(f); st.add_vertex(c)
			for z in [0, 1, 2, 0, 2, 3]: st.add_index(b + z)
			b += 4
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.85; m.cull_mode = BaseMaterial3D.CULL_DISABLED; st.set_material(m); return st.commit()

# ── Flug ──
func neu(el: String, gr: float) -> Node3D:
	var n := Node3D.new(); h.add_child(n); var f := farben(el); if el == "": _toene(mats[el], f)
	var m := MeshInstance3D.new(); m.mesh = kugel; m.material_override = mats[el]; m.scale = Vector3.ONE * 0.17 * gr; m.cast_shadow = 0; n.add_child(m); n.add_child(h.u.leuchtpunkt(Color(f[1], 0.85), 1.5 * gr))
	var c := _funken(26, 0.42, 0.24 * gr); c.local_coords = false; c.direction = Vector3.UP; c.spread = 180; c.initial_velocity_min = 0.1; c.initial_velocity_max = 0.9 if el != "blitz" else 2.6; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.09 * gr; c.gravity = Vector3(0, {"feuer": 2.2, "wasser": -5.0, "erde": -4.0}.get(el, 0.0), 0); c.color = f[1].lerp(f[0], 0.35); n.add_child(c); Glanz.ebene(n); return n

# ── Einschlag ── rg = Rang des Balls (0 = Stab), w = getroffener Gegner
func einschlag(p: Vector3, el: String, rg: int, w, n: float) -> void:
	_nr += 1; var i := _nr % 3; var f := farben(el); var knall: bool = rg >= 3; var g := (0.55 if rg == 0 else 0.9) * (1.7 + 0.22 * (rg - 3) if knall else 1.0); var z := h.zauber
	var m: MeshInstance3D = wellen[i]; var mt: ShaderMaterial = m.material_override; _toene(mt, f); m.position = p; m.visible = true; var s: MeshInstance3D = scheine[i]; s.position = p; s.visible = true; var sm: StandardMaterial3D = s.mesh.material
	z._lauf(0.44, func(q, _dt): var a: float = 1.0 - pow(1.0 - q, 3.0); m.scale = Vector3.ONE * lerpf(0.15, 1.35 * g, a); mt.set_shader_parameter("kraft", 1.0 - q * q); s.scale = Vector3.ONE * lerpf(1.2, 3.4, a) * g; sm.albedo_color = Color(f[0].lerp(f[1], q), (1.0 - q) * 0.95), func(): m.visible = false; s.visible = false)
	var c: CPUParticles3D = spritzer[i]; c.position = p; c.color = f[1].lerp(f[0], 0.4); c.gravity.y = -14.0 if el in ["wasser", "erde"] else -5.0; c.initial_velocity_max = 6.0 * sqrt(g) + 2.0; c.restart(); z._hell(p + Vector3(0, 0.5, 0), f[1].lerp(f[0], 0.35), 8.0 * g, 0.55)
	var bo := Vector3(p.x, W.H(p.x, p.z), p.z); if rg > 0 and p.y - bo.y < 2.6: z._kranz(bo, 1.35 * g, 0.42, f, 0.45 * g)
	h.held.wackel = maxf(h.held.wackel, clampf((0.16 if not knall else 0.5) * g * (1.0 - p.distance_to(h.held.position) / 30.0), 0.0, 0.8))
	match el:
		"feuer":
			Efk.spiel("feuer", p, 1.5 * g); h.fx("feuer", p); if not knall and rg > 0 and p.y - bo.y < 2.2: h.wetter.krater(bo, 0.95, 0.05, 0.9)   # Brandfleck, der nachglüht
			Ton.bei("woosh_feuer", p, 0.8)
		"wasser": Efk.spiel("licht", bo if p.y - bo.y < 2.5 else p, 0.5 * g, Color(0.35, 0.7, 1.0), 1.7); h.fx("platsch", p); h.fx("platsch", bo + Vector3(0, 0.3, 0)); Ton.bei("platsch", p, 1.0); h.glanz.nass(bo, 1.25 * g)
		"erde": Efk.spiel("erde", p, 1.5 * g); h.fx("splitter", p); h.fx("staub", bo); Ton.bei("ast", p, 0.9)
		"blitz":
			Efk.spiel("blitz", bo if p.y - bo.y < 3.0 else p, 0.8 * g, Color(0.8, 0.85, 1.0))
			for k in 3: var a := randf() * TAU; z._bogen(k, p, bo + Vector3(cos(a), 0.05, sin(a)) * randf_range(0.8, 1.7) * g)
			Ton.bei("einschlag", p, 0.55)
		_: Efk.spiel("schatten", p, 1.1 * g, Color(1.0, 0.7, 1.0)); h.fx("schatten", p); Ton.bei("hit", p, 0.7)
	if w != null and is_instance_valid(w) and w.lebt() and rg > 0: wirkung(w, el, p, n)
	if el == "blitz" and w != null and is_instance_valid(w): _springt(w, p, n)
	if not knall:
		# auch der einfache Ball zerbricht Kleines und hinterlässt Spuren an Bäumen und Hauswänden
		if h.kerker != null: h.kerker.schlag_an(p, 0.9, 1.0 + 0.5 * maxi(0, rg - 1))
		else: h.lose.stoss(p, 1.3, 130.0); h.zerst.knall(p, 1.0, 0.18 + 0.05 * rg, true)
		return
	# Ab Rang 3 platzt der Ball, ab Rang 5 halten auch Hauswände nicht mehr
	var r := 2.1 + 0.35 * (rg - 3); Ton.bei("explosion1" if rg >= 5 else "boom", p, 0.7)
	for x in h.wesen.duplicate():
		if x == w or not x.lebt() or x.a.has("zahm"): continue
		var d: Vector3 = x.position - p; d.y = 0; if d.length() < r + x.rad: h.schlag(x, n * 0.45, p, 0.45); if x.lebt(): wirkung(x, el, p, n)
	if h.kerker != null:
		if h.kerker.has_method("hieb"): h.kerker.hieb(p)
		h.kerker.schlag_an(p, r * 0.8, 1.0 + 0.6 * (rg - 2), true)
	else:
		h.lose.stoss(p, r * 1.2, 260.0 + 120.0 * (rg - 3)); h.zerst.knall(p, r * (0.75 if rg < 5 else 1.0), [0.28, 0.40, 0.55][mini(rg, 5) - 3], true)
		if p.y - bo.y < 2.2: h.wetter.truemmer(bo, 1.0 if el in ["feuer", ""] else 0.0, Color(0.16, 0.12, 0.08)); h.fx("staub", bo); if rg >= 5: h.wetter.krater(bo, 1.5, 0.5, 1.0 if el == "feuer" else 0.0)
func wirkung(w, el: String, von: Vector3, n: float) -> void:
	if el == "": return
	var e := maxi(1, int(S.d.elem.get(el, 1))); var z: float = 0.4 if w.boss() else 1.0
	if w.art in SCHWACH[el]: h.schlag(w, n * 0.35, von); h.ui.zahl(w.position + Vector3(0, w.hoch + 0.35, 0), "Wirkt gut!", EL[el][0]); if not w.lebt(): return
	w.element(el, e, von, z)
# Der Blitz springt weiter, bei nassen Gegnern öfter
func _springt(w, p: Vector3, n: float) -> void:
	var m := int(S.d.elem.get("blitz", 1)) + (2 if w.nass > 0.0 else 0); var o: Vector3 = p; var weg := [w]
	for k in m:
		var b = null; var bd := 6.5
		for x in h.wesen: if x.lebt() and not x in weg and not x.a.has("zahm"): var d: float = x.position.distance_to(o); if d < bd: bd = d; b = x
		if b == null: return
		var q: Vector3 = b.position + Vector3(0, b.hoch * 0.6, 0); h.zauber._bogen(3 + k % 3, o, q); h.zauber._hell(q, EL.blitz[1].lerp(EL.blitz[0], 0.5), 5.0, 0.3); weg.append(b); h.schlag(b, n * 0.4, o); if b.lebt(): b.element("blitz", 1, o, 0.5)
		o = q

# ── Ranken ──
func fessle(w, d: float) -> void:
	for r in ranken: if r.w == w: r.t = minf(r.t, 0.2); r.d = d; return
	for r in ranken: if r.w == null and not r.n.visible: r.w = w; r.t = 0.0; r.d = d; r.hoch = minf(w.hoch, 2.6) * 0.85; r.breit = maxf(0.55, w.rad * 1.25); r.n.position = w.position; r.n.rotation.y = randf() * TAU; r.n.material_override = null; r.n.visible = true; return
func ranken_boden(p: Vector3, r: float, eis := false) -> void:
	for q in ranken:
		if q.w != null or q.n.visible: continue
		q.t = 0.0; q.d = 0.9; q.hoch = 1.7; q.breit = r * 0.75; q.n.position = p; q.n.material_override = h.zauber.zapfen[0].multimesh.mesh.material if eis else null; q.n.visible = true; return
func schritt(dt: float) -> void:
	for r in ranken:
		if not r.n.visible: continue
		r.t += dt
		if r.w != null:
			if not is_instance_valid(r.w) or not r.w.lebt(): r.w = null; r.d = minf(r.d, r.t + 0.3)
			else: r.n.position = r.w.position
		var a := smoothstep(0.0, 0.16, r.t) * (1.0 - smoothstep(r.d - 0.3, r.d, r.t)); r.n.scale = Vector3(r.breit * (0.7 + 0.3 * a), maxf(0.01, r.hoch * a), r.breit * (0.7 + 0.3 * a)); if r.t >= r.d: r.n.visible = false; r.w = null
func vorfuehren(p: Vector3) -> void:
	var i := 0
	for k in EL: var b := neu(k, 1.5); b.position = p + Vector3(i - 2, 1, 0); i += 1; get_tree().create_timer(1.5).timeout.connect(b.queue_free)
	for m in wellen + scheine: m.visible = true; m.position = p
	for c in spritzer: c.position = p; c.restart()
	ranken[0].n.visible = true; ranken[0].n.position = p; ranken[0].d = 9.0
func raeumen() -> void:
	for m in wellen + scheine: m.visible = false
	for r in ranken: r.n.visible = false; r.w = null
# Sinnbild des Elements für Knöpfe und Menüs
static func zeichen(c: CanvasItem, p: Vector2, r: float, el: String, hell := 1.0) -> void:
	var f: Array = EL[el] if el != "" else Zauber.farben(); var a := Color(f[1].darkened(0.45), 0.96); var b := Color((f[1] as Color).lerp(f[0], 0.45) * hell, 1.0); c.draw_circle(p, r, a); c.draw_arc(p, r, 0, TAU, 28, Color(f[1].lerp(f[0], 0.3) * hell, 1.0), maxf(1.5, r * 0.09), true); var k := r * 0.66; var l := PackedVector2Array()
	match el:
		"feuer": for v in [[0, -1.05], [0.30, -0.45], [0.62, -0.10], [0.66, 0.42], [0.34, 0.86], [0, 0.95], [-0.36, 0.86], [-0.66, 0.42], [-0.52, -0.05], [-0.26, 0.10], [-0.24, -0.45]]: l.append(p + Vector2(v[0], v[1]) * k)
		"wasser": for i in 17: var q := i / 16.0 * TAU; l.append(p + Vector2(sin(q) * 0.62 * pow(sin(q * 0.5), 0.9), -cos(q) * 0.95) * k)
		"blitz": for v in [[0.22, -1.05], [-0.58, 0.14], [-0.04, 0.14], [-0.26, 1.05], [0.60, -0.22], [0.06, -0.22]]: l.append(p + Vector2(v[0], v[1]) * k)
		"erde": for i in 13: var q := i / 12.0; l.append(p + Vector2(0.52 * sin(q * PI), 0.95 - 1.9 * q).rotated(0.45) * k)
		_: c.draw_circle(p, k * 0.62, b); c.draw_circle(p + Vector2(-0.18, -0.2) * k, k * 0.22, Color(1, 1, 1, 0.8)); return
	if el == "erde": for i in range(11, 0, -1): var q := i / 12.0; l.append(p + Vector2(-0.52 * sin(q * PI), 0.95 - 1.9 * q).rotated(0.45) * k)
	c.draw_colored_polygon(l, b); if el == "erde": c.draw_line(p + Vector2(0, 0.95).rotated(0.45) * k, p + Vector2(0, -0.7).rotated(0.45) * k, a, maxf(1.2, r * 0.08), true)
