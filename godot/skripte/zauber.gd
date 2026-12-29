class_name Zauber extends Node3D
# Feuersturm, Zauber und Pfeile: Wirkung und Bild. Alle Netze entstehen einmal und werden wiederverwendet
const FLAMME := [[Color(1.0, 0.70, 1.0), Color(0.42, 0.05, 0.95)], [Color(1.0, 0.85, 0.5), Color(1.0, 0.25, 0.03)], [Color(0.8, 1.0, 1.0), Color(0.08, 0.45, 0.95)], [Color(0.85, 1.0, 0.6), Color(0.15, 0.65, 0.10)], [Color(1.0, 0.95, 0.75), Color(0.95, 0.62, 0.12)], [Color(1.0, 0.65, 0.75), Color(0.85, 0.03, 0.18)]]
const EIS := [Color(0.95, 1.0, 1.0), Color(0.25, 0.62, 1.0)]
const GLUT := [Color(1.0, 0.86, 0.45), Color(1.0, 0.26, 0.03)]
const HEIL := [Color(0.9, 1.0, 0.7), Color(0.25, 0.75, 0.2)]
var h: Haupt
var laeuft := []                # {t, d, f(q, dt), e}
var stuerme := []               # Trichter aus drei Schalen
var kraenze := []
var zapfen: Array[MultiMeshInstance3D] = []
var brocken: Array[MultiMeshInstance3D] = []
var hagel: MultiMeshInstance3D
var glitzer: CPUParticles3D
var bogen_: Array[MeshInstance3D] = []
var bmat: StandardMaterial3D
var pfeilmesh: Mesh
var _nr := 0

func _init(haupt: Haupt) -> void: h = haupt
static func farben() -> Array:
	var i := int(S.d.figur.get("flamme", 0)); if i <= 0: return FLAMME[0]
	var f: Array = load("res://skripte/ui_neu.gd").FLAMME; var a: Array = f[mini(i, f.size() - 1)]; return [a[1], a[2]]

static func trichter(r0: float, r1: float, hoehe: float, biegung := 1.6, seg := 26, ringe := 9) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ringe + 1:
		var v := float(j) / ringe; var r := lerpf(r0, r1, pow(v, biegung))
		for i in seg + 1: var u := float(i) / seg; var a := u * TAU; st.set_normal(Vector3(cos(a), 0.15, sin(a)).normalized()); st.set_uv(Vector2(u, v)); st.add_vertex(Vector3(cos(a) * r, v * hoehe, sin(a) * r))
	for j in ringe: for i in seg: var a := j * (seg + 1) + i; for k in [a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1]: st.add_index(k)
	return st.commit()

func _mat(phase: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shader/wirbel.gdshader"); m.set_shader_parameter("rausch", h.u.rausch); m.set_shader_parameter("phase", phase); return m
func _ready() -> void:
	var t := trichter(0.30, 1.0, 1.0, 1.5)
	for n in 2:
		var k := Node3D.new(); add_child(k); k.visible = false; var ms := []
		for s in [[1.0, 1.0, 1.0], [0.70, 1.12, -1.35], [0.40, 1.25, 1.8]]:
			var m := MeshInstance3D.new(); m.mesh = t; m.scale = Vector3(s[0], s[1], s[0]); m.material_override = _mat(s[0] * 3.7); m.material_override.set_shader_parameter("dreh", s[2]); m.cast_shadow = 0; k.add_child(m); ms.append(m.material_override)
		stuerme.append({"n": k, "m": ms})
	var kr := trichter(0.90, 1.06, 1.0, 1.0, 40, 5)
	for n in 3: var m := MeshInstance3D.new(); m.mesh = kr; m.material_override = _mat(n * 1.3); m.material_override.set_shader_parameter("dreh", 0.35); m.cast_shadow = 0; m.visible = false; add_child(m); kraenze.append(m)
	# Eiszapfen und Felsbrocken, die aus dem Boden stoßen
	var em := StandardMaterial3D.new(); em.albedo_color = Color(0.62, 0.84, 1.0); em.roughness = 0.2; em.rim_enabled = true; em.rim = 0.8; em.metallic = 0.1; em.emission_enabled = true; em.emission = Color(0.04, 0.13, 0.26); var spitz := CylinderMesh.new(); spitz.top_radius = 0.0; spitz.bottom_radius = 0.17; spitz.height = 1.0; spitz.radial_segments = 5; spitz.rings = 1; spitz.material = em
	for n in 2: zapfen.append(_viele(spitz, 26))
	var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://assets/boden/fels.webp"); fm.normal_enabled = true; fm.normal_texture = load("res://assets/boden/fels_n.webp"); fm.roughness = 0.95; fm.uv1_triplanar = true; fm.uv1_scale = Vector3.ONE * 0.6; var kl := CylinderMesh.new(); kl.top_radius = 0.13; kl.bottom_radius = 0.42; kl.height = 1.3; kl.radial_segments = 12; kl.rings = 1; kl.material = fm
	for n in 2: brocken.append(_viele(kl, 18))
	pfeilmesh = Figur.ding("w_pfeil"); hagel = _viele(pfeilmesh, 26)
	glitzer = CPUParticles3D.new(); glitzer.emitting = false; glitzer.one_shot = true; glitzer.amount = 46; glitzer.lifetime = 1.0; glitzer.explosiveness = 0.35; glitzer.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; glitzer.emission_ring_axis = Vector3.UP; glitzer.emission_ring_height = 1.6; glitzer.emission_ring_radius = 2.4; glitzer.emission_ring_inner_radius = 0.6; glitzer.direction = Vector3.UP; glitzer.spread = 25; glitzer.initial_velocity_min = 1.0; glitzer.initial_velocity_max = 4.5; glitzer.gravity = Vector3(0, 1.0, 0); glitzer.tangential_accel_min = 9.0; glitzer.tangential_accel_max = 18.0; glitzer.radial_accel_min = -6.0; glitzer.radial_accel_max = 2.0; glitzer.scale_amount_min = 0.4; glitzer.scale_amount_max = 1.5; glitzer.scale_amount_curve = h._kurve()
	var gq := QuadMesh.new(); gq.size = Vector2(0.09, 0.09); var gm := StandardMaterial3D.new(); gm.shading_mode = 0; gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; gm.transparency = 1; gm.blend_mode = 1; gm.albedo_texture = h.u._punkt(); gm.vertex_color_use_as_albedo = true; gq.material = gm; glitzer.mesh = gq; glitzer.cast_shadow = 0; add_child(glitzer)
	bmat = StandardMaterial3D.new(); bmat.shading_mode = 0; bmat.blend_mode = 1; bmat.transparency = 1; bmat.cull_mode = 2; bmat.albedo_color = Color(0.75, 0.80, 1.0); bmat.vertex_color_use_as_albedo = true; bmat.disable_fog = true
	for n in 6: var m := MeshInstance3D.new(); m.mesh = ArrayMesh.new(); m.material_override = bmat; m.cast_shadow = 0; m.visible = false; add_child(m); bogen_.append(m)
func _viele(m: Mesh, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = n; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visible = false; mi.custom_aabb = AABB(Vector3(-9, -3, -9), Vector3(18, 16, 18)); add_child(mi); return mi

func schritt(dt: float) -> void:
	for l in laeuft.duplicate():
		l.t += dt; var q: float = minf(1.0, l.t / l.d); l.f.call(q, dt)
		if q >= 1.0:
			laeuft.erase(l)
			if l.has("e"): l.e.call()
func _lauf(d: float, f: Callable, e := Callable()) -> void:
	var l := {"t": 0.0, "d": d, "f": f}; if e.is_valid(): l["e"] = e
	laeuft.append(l)
func _hell(p: Vector3, f: Color, e: float, d: float) -> void:
	if h.glanz: h.glanz.glueh(p, f, e, d, 10.0)
func _faerbe(ms: Array, f: Array) -> void: for m in ms: m.set_shader_parameter("innen", Vector3(f[0].r, f[0].g, f[0].b)); m.set_shader_parameter("aussen", Vector3(f[1].r, f[1].g, f[1].b))

# Alle Gegner (und im Zorn auch Leute) im Umkreis treffen
func treff(p: Vector3, r: float, n: float, wucht := 0.0, art := "", halb := Vector3.ZERO) -> int:
	var z := 0
	for w in h.wesen.duplicate():
		if not w.lebt() or (w.a.has("zahm") and w.a.has("tier")): continue
		var d: Vector3 = w.position - p; d.y = 0; if d.length() > r + w.rad: continue
		if halb != Vector3.ZERO and d.length() > 1.2 and d.normalized().dot(halb) < 0.35: continue
		z += 1; w.zauber(art); h.schlag(w, n * randf_range(0.92, 1.08), p, wucht)
	if h.kerker and h.kerker.has_method("hieb"): h.kerker.hieb(p)
	elif h.kerker == null and art == "feuer" and halb == Vector3.ZERO: h.zerst.knall(p, r * (0.8 if wucht >= 0.6 else 0.6), 1.0 if wucht >= 1.0 else 0.35 if wucht >= 0.6 else 0.12, true, wucht >= 0.6)
	return z
func rest(k: String) -> float: return h.held.cd.get(k, 0.0)

# Der dritte Schlag: ein weiter Rundumschlag. Die Klinge zieht einen flachen Feuerring
func rundum() -> void:
	var f: Array = farben() if S.effekt() != "frost" else EIS; _kranz(h.held.position + Vector3(0, 0.85, 0), clampf(float(S.waffe().r) * 1.2, 2.9, 4.2), 0.34, f, 0.4, 0.45); Ton.bei("woosh_feuer", h.held.position, 0.5); h.fx("staub", h.held.position); _hell(h.held.position + Vector3(0, 1.1, 0), f[1].lerp(f[0], 0.3), 4.2, 0.45)
# Volle Wutleiste: rundum ein Tornado aus Schattenfeuer
func sturm(n: float) -> void:
	var rg := S.rang("feuersturm"); var gross := 1.0 + 0.07 * rg + (0.35 if S.effekt() == "drache" else 0.0); var r := 4.3 * gross; var s: Dictionary = stuerme[_nr % 2]; var f: Array = farben() if S.effekt() != "frost" else EIS; _faerbe(s.m, f); n *= (1.0 + 0.15 * rg) * (1.4 if S.effekt() == "drache" else 1.0) * 0.95; var k: Node3D = s.n; k.visible = true
	Ton.bei("woosh_feuer", h.held.position, 1.0); Ton.bei("cast", h.held.position, 0.9); glitzer.color = f[1].lerp(f[0], 0.35); glitzer.position = h.held.position + Vector3(0, 0.9, 0); glitzer.emission_ring_radius = r * 0.8; glitzer.restart(); _hell(h.held.position + Vector3(0, 1.6, 0), f[1].lerp(f[0], 0.3), 5.0, 1.1); _kranz(h.held.position, r * 1.25, 0.7, f, 0.75)
	var stufe := [0]; h.held.wackel = maxf(h.held.wackel, 0.4)
	_lauf(1.15, func(q, _dt):
		k.position = h.held.position; var a: float = 1.0 - pow(1.0 - minf(1.0, q * 2.2), 3.0); k.scale = Vector3(r * (0.35 + 0.65 * a), (1.9 + 2.1 * a) * gross, r * (0.35 + 0.65 * a)); k.rotation.y -= 0.16
		for m in s.m: m.set_shader_parameter("kraft", smoothstep(0.0, 0.12, q) * (1.0 - smoothstep(0.62, 1.0, q)))
		if stufe[0] < 3 and q > [0.08, 0.30, 0.52][stufe[0]]: stufe[0] += 1; var tr := treff(h.held.position, r, n * (1.0 if stufe[0] < 3 else 1.5), 0.25 if stufe[0] < 3 else 0.9, "feuer"); if tr > 0: h.held.wackel = maxf(h.held.wackel, 0.35), func(): k.visible = false)
func _kranz(p: Vector3, r: float, d: float, f: Array, hoehe := 1.0, von := 0.25) -> void:
	_nr += 1; var m: MeshInstance3D = kraenze[_nr % 3]; _faerbe([m.material_override], f); m.position = p; m.visible = true
	_lauf(d, func(q, _dt): var a: float = 1.0 - pow(1.0 - q, 2.4); m.scale = Vector3(r * lerpf(von, 1.0, a), hoehe * (1.0 - 0.5 * q), r * lerpf(von, 1.0, a)); m.material_override.set_shader_parameter("kraft", 1.0 - q * q), func(): m.visible = false)

# Zauber wirken. Gibt false zurück, wenn es nicht geht
func wirke(k: String) -> bool:
	var z: Dictionary = Rpg.KOENNEN[k]; var he := h.held; var mp: float = float(z.mp) * (0.67 if S.hat("glas") else 1.0)
	if S.rang(k) < 1: return false
	if rest(k) > 0.0: return false
	if S.d.mp < mp: S.sag("Zu wenig Schattenkraft"); return false
	S.d.mp -= mp; he.cd[k] = float(z.cd); return true
func loese(k: String) -> void:
	# der eigentliche Zauber, sobald die Hand oben ist
	var he := h.held; var p := he.position; var n := S.zauberkraft() * (1.0 + 0.22 * (S.rang(k) - 1)); var v := Vector3(sin(he.yaw), 0, cos(he.yaw)); var f := farben()
	match k:
		"bolzen": h.geschoss(p + v * 0.7 + Vector3(0, 1.35, 0), he.yaw, h.naechster(p, 26.0, he.yaw, 0.4), n * 1.35, true, "schatten", null, S.d.ball, S.rang("bolzen"))
		"nova":
			Efk.spiel("saeule", p, 1.25, Color(0.55, 0.5, 0.5, 0.8), 1.8); _lauf(0.62, func(_q, _dt): pass, func(): Efk.halt("saeule"))
			_kranz(p, 6.5, 0.8, GLUT, 1.7); _kranz(p, 4.6, 0.65, GLUT, 1.1); _hell(p + Vector3(0, 1.5, 0), GLUT[1], 7.0, 0.7); Ton.bei("woosh_feuer", p, 1.0); h.fx("feuer", p + Vector3(0, 0.6, 0)); he.wackel = 0.45; treff(p, 6.0, n * 1.25, 0.6, "feuer")
		"frost":
			var mi := zapfen[_nr % 2]; var ls := []; for i in 26: var a: float = he.yaw + randf_range(-1.05, 1.05); var d := 1.3 + 5.4 * sqrt(randf()); var q := Vector3(sin(a) * d, 0, cos(a) * d); q.y = W.H(p.x + q.x, p.z + q.z) - p.y; ls.append([q, randf_range(0.6, 1.5) * (0.6 + d * 0.13), Vector3(cos(a), 0, -sin(a)), d])
			Efk.spiel("eisdorn", p + v * 3.6, 0.8, Color.WHITE, 1.4); _stosse(mi, p, ls, 1.7, 0.3); _kranz(p, 6.6, 0.6, EIS, 0.8); _hell(p + v * 2 + Vector3(0, 1.2, 0), EIS[1], 5.0, 0.8); Ton.bei("eis", p, 1.0); treff(p, 6.8, n * 1.1, 0.2, "frost", v)
		"blitz":
			var o := p + Vector3(0, 1.4, 0) + v * 0.5; var weg := []; var hier := p
			for i in 3 + 2 * S.rang(k):
				var bd := 9.5 if i > 0 else 22.0; var b = null
				for w in h.wesen: if w.lebt() and not w.a.has("zahm") and not w in weg: var d: float = w.position.distance_to(hier); if d < bd and (i > 0 or (w.position - p).normalized().dot(v) > 0.2): bd = d; b = w
				if b == null: break
				var zp: Vector3 = b.position + Vector3(0, b.hoch * 0.6, 0); if i < 6: _bogen(i, o, zp)
				b.zauber("blitz"); Efk.spiel("blitz", b.position, 0.8); h.schlag(b, n * 1.2 * pow(0.86, i), o, 0.3); weg.append(b); hier = b.position; o = zp
			if weg.is_empty(): _bogen(0, o, p + v * 9.0 + Vector3(0, 0.4, 0))
			_hell(p + v * 3 + Vector3(0, 2, 0), Color(0.6, 0.7, 1.0), 8.0, 0.35); Ton.bei("einschlag", p, 0.9)
		"seelensog":
			var z := 0; for w in h.wesen.duplicate(): if w.lebt() and not w.a.has("zahm") and w.position.distance_to(p) < 9.0: z += 1; _seele(w.position + Vector3(0, w.hoch * 0.6, 0), z); h.schlag(w, n * 0.95, p, 0.0)
			_kranz(p, 9.0, 0.9, f, 0.5, 1.0); Ton.bei("fluester", p, 1.0); S.d.hp = minf(S.max_hp(), S.d.hp + minf(5, z) * (0.05 + 0.015 * S.rang(k)) * S.max_hp())
		"meteor":
			var w = h.naechster(p, 26.0, he.yaw, 0.2); var zp: Vector3 = w.position if w else p + v * 9.0
			for i in 3 + S.rang(k):
				var q := zp + (Vector3.ZERO if i == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))); q.y = W.H(q.x, q.z); var l: Node3D = h.u.leuchtpunkt(GLUT[1], 2.6); add_child(l); var vs := i * 0.22; var von := q + Vector3(-7, 20, -5)
				_lauf(0.55 + vs, func(x, _dt): var y: float = clampf((x * (0.55 + vs) - vs) / 0.55, 0.0, 1.0); l.visible = y > 0.0; l.position = von.lerp(q, y * y), func(): l.queue_free(); h.wetter.explosion(q, 0.5, 0.0) if h.kerker == null else h.fx("feuer", q); Efk.spiel("feuer", q + Vector3(0, 0.3, 0), 2.6, Color(0.75, 0.7, 0.7)); treff(q, 3.6, n * 1.6, 1.0, "feuer"))
		"wirbel":
			for i in 3: _lauf(0.02 + i * 0.26, func(_q, _dt): pass, func(): _kranz(h.held.position + Vector3(0, 0.75, 0), 3.0, 0.32, f, 0.5, 0.6); Ton.spiel("swing", 1.0); treff(h.held.position, 3.0, S.schaden() * (0.8 + 0.1 * S.rang(k)), 0.4 if i == 2 else 0.1))
		"erdschlag":
			var ls := []; for i in 18: var d := 1.4 + i * 0.42; var s := randf_range(-0.5, 0.5) * (0.4 + d * 0.16); var q := v * d + Vector3(v.z, 0, -v.x) * s; q.y = W.H(p.x + q.x, p.z + q.z) - p.y; ls.append([q, randf_range(0.7, 1.4), Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), d])
			_stosse(brocken[_nr % 2], p, ls, 2.0, 0.5); Ton.bei("boom", p, 1.0); he.wackel = 0.9; h.fx("staub", p + v * 2.0); h.fx("staub", p + v * 5.0)
			if h.kerker == null:
				for i in 3: h.zerst.knall(p + v * (2.0 + i * 3.0), 1.5, 0.45, true)
			for w in h.wesen.duplicate(): if w.lebt() and not w.a.has("zahm"): var d: Vector3 = w.position - p; d.y = 0; var l := d.dot(v); if l > -0.5 and l < 9.0 and (d - v * l).length() < 1.7 + w.rad: h.schlag(w, S.schaden() * (1.6 + 0.3 * S.rang(k)), p, 1.0)
		"heilung":
			S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * (0.22 + 0.08 * S.rang(k)) * (1.0 + 0.005 * int(S.att.geist))); he.fluch = 0.0; he.brand = 0.0; Efk.spiel("licht", p, 1.0, Color(0.6, 1.0, 0.65)); _kranz(p, 2.6, 1.0, HEIL, 1.5); h.fx("heil", p + Vector3(0, 1, 0)); _hell(p + Vector3(0, 1.6, 0), HEIL[1], 3.0, 0.9); Ton.spiel("potion")
		"hagel":
			var w = h.naechster(p, 26.0, he.yaw, 0.2); var zp: Vector3 = w.position if w else p + v * 9.0; zp.y = W.H(zp.x, zp.z); var pf := []; for i in 26: var a := randf() * TAU; var d := 4.2 * sqrt(randf()); pf.append([Vector3(cos(a) * d, 0, sin(a) * d), randf() * 0.55])
			var mm := hagel.multimesh; hagel.position = zp; hagel.visible = true; var st := [0]; var b := Basis(Vector3.RIGHT, PI)
			for i in 26: pf[i][0].y = W.H(zp.x + pf[i][0].x, zp.z + pf[i][0].z) - zp.y + 0.35
			_lauf(1.7, func(q, _dt):
				var t: float = q * 1.7
				for i in 26: var y := clampf((t - pf[i][1]) / 0.35, 0.0, 1.0); mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * (1.3 if t > pf[i][1] else 0.001)), pf[i][0] + Vector3(-0.4, 1, 0.3) * 15.0 * (1.0 - y)))
				if st[0] < 3 and t > [0.4, 0.62, 0.85][st[0]]: st[0] += 1; Efk.spiel("eis", zp + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), 2.4); treff(zp, 4.6, S.schaden() * (0.6 + 0.1 * S.rang(k)), 0.15), func(): hagel.visible = false)
			Ton.bei("swing", p, 1.0)
# Spitzen stoßen der Reihe nach aus dem Boden und versinken wieder
func _stosse(mi: MultiMeshInstance3D, p: Vector3, ls: Array, d: float, neig: float) -> void:
	var mm := mi.multimesh; mi.position = p; mi.visible = true
	_lauf(d, func(q, _dt):
		var t: float = q * d
		for i in ls.size(): var l: Array = ls[i]; var a: float = clampf((t - l[3] * 0.045) / 0.12, 0.0, 1.0) * (1.0 - smoothstep(d - 0.5, d, t)); mm.set_instance_transform(i, Transform3D(Basis(l[2], neig).scaled(Vector3.ONE * maxf(0.001, l[1] * (0.4 + 0.6 * a))), l[0] + Vector3(0, l[1] * (a - 0.62), 0))), func(): mi.visible = false)
func _bogen(i: int, a: Vector3, b: Vector3) -> void:
	var m := bogen_[i % 6]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var kam := h.held.kam.global_position
	for s in 2:
		var p := [a]; var n := 9; for k in range(1, n): p.append(a.lerp(b, float(k) / n) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * a.distance_to(b) * 0.045)
		p.append(b)
		for q in [[0.10, Color(0.35, 0.40, 1.0, 0.35)], [0.03, Color(1, 1, 1, 1)]]:
			for k in n: var e: Vector3 = (p[k + 1] - p[k]).cross(kam - p[k]).normalized() * q[0]; for v in [p[k] - e, p[k] + e, p[k + 1] + e, p[k] - e, p[k + 1] + e, p[k + 1] - e]: st.set_color(q[1]); st.add_vertex(v)
	(m.mesh as ArrayMesh).clear_surfaces(); st.commit(m.mesh); m.visible = true
	_lauf(0.30, func(q, _dt): m.visible = q < 0.35 or fmod(q * 9.0, 1.0) > 0.4, func(): m.visible = false)
func _seele(p: Vector3, i: int) -> void:
	if i > 6: return
	var l: Node3D = h.u.leuchtpunkt(farben()[0], 0.7); add_child(l); _lauf(0.5 + i * 0.06, func(q, _dt): l.position = p.lerp(h.held.position + Vector3(0, 1.2, 0), q * q) + Vector3(0, sin(q * PI) * 1.2, 0), func(): l.queue_free())

# Hinter dem Ladebild einmal alles zeigen
func vorfuehren(p: Vector3) -> void:
	for s in stuerme: s.n.visible = true; s.n.position = p; s.n.scale = Vector3(2, 3, 2)
	for m in kraenze: m.visible = true; m.position = p; m.scale = Vector3(3, 1, 3)
	for m in zapfen + brocken + [hagel]: m.visible = true; m.position = p; for i in m.multimesh.instance_count: m.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(i * 0.2 - 2, 0.5, 0)))
	_bogen(0, p, p + Vector3(2, 1, 0)); glitzer.position = p; glitzer.restart()
func raeumen() -> void:
	laeuft.clear()
	for m in stuerme: m.n.visible = false
	for m in kraenze + zapfen + brocken + bogen_ + [hagel]: m.visible = false
