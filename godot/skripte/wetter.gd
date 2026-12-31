class_name Wetter extends Node3D
# Blitze, Lavabomben, Explosionen, Krater, Erdrisse
var h: Haupt
var steht := 0.0              # wie lange der Held schon stillsteht
var _alt := Vector3.ZERO
var ktex: ImageTexture
var kbild: Image
var blitze := []              # [Netz, Material, Zeit]
var baelle := []
var brocken := []
var staub := []
var rauch := []
var glut := []
var bomben := []
var risse := []
var licht: OmniLight3D
var _nr := {}
var _grollen := []
var pruef := false            # im Test: jeder Einschlag sichtbar vor dem Helden

func _init(haupt: Haupt) -> void: h = haupt
func _ready() -> void:
	kbild = Image.create(6, 2, false, Image.FORMAT_RGBAF); ktex = ImageTexture.create_from_image(kbild)
	for m in [h.u.m_boden, h.u.m_halme]: m.set_shader_parameter("krater", ktex)
	licht = OmniLight3D.new(); licht.omni_range = 34; licht.omni_attenuation = 0.9; licht.shadow_enabled = false; licht.visible = false; add_child(licht)
	for i in 3:
		var n := MeshInstance3D.new(); var m := _mat("blitz"); n.material_override = m; n.cast_shadow = 0; n.visible = false; n.extra_cull_margin = 40; n.mesh = ArrayMesh.new(); add_child(n); blitze.append({"n": n, "m": m, "t": 9.0, "s": 1.0})
	var ku := SphereMesh.new(); ku.radius = 1.0; ku.height = 2.0; ku.radial_segments = 28; ku.rings = 16
	for i in 4: var n := MeshInstance3D.new(); n.mesh = ku; var m := _mat("feuerball"); n.material_override = m; n.cast_shadow = 0; n.visible = false; n.extra_cull_margin = 6; add_child(n); baelle.append({"n": n, "m": m, "t": 9.0, "d": 1.0})
	var st := _stein()
	for i in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = st; mm.instance_count = 24; var r := RandomNumberGenerator.new(); r.seed = i + 5
		for k in 24: var a := r.randf() * TAU; var v := r.randf_range(2.0, 8.5); mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * 6.0).scaled(Vector3.ONE * r.randf_range(0.08, 0.34)), Vector3(cos(a), 0, sin(a)) * 0.5)); mm.set_instance_custom_data(k, Color(cos(a) * v, r.randf_range(5.0, 13.0), sin(a) * v, r.randf_range(-9, 9)))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; var m := _mat("brocken"); n.material_override = m; n.cast_shadow = 0; n.visible = false; n.extra_cull_margin = 16; add_child(n); brocken.append({"n": n, "m": m, "t": 9.0})
	for i in 3:
		staub.append(_wolke(22, 2.6, Color(0.34, 0.29, 0.24, 0.42), 3.2, 1.0, 7.5, -0.2, 88.0)); rauch.append(_wolke(20, 4.6, Color(0.15, 0.14, 0.135, 0.62), 4.2, 1.5, 6.5, 0.9, 38.0, 0.55)); glut.append(_funken())
	var pm := PlaneMesh.new(); pm.size = Vector2(9, 9)
	for i in 3: var n := MeshInstance3D.new(); n.mesh = pm; var m := _mat("riss"); m.render_priority = 1; n.material_override = m; n.cast_shadow = 0; n.visible = false; add_child(n); risse.append({"n": n, "m": m, "t": 99.0})
	for i in 4:
		var n := Node3D.new(); var k := MeshInstance3D.new(); k.mesh = ku; k.scale = Vector3.ONE * 0.95; k.material_override = _mat("glutstein"); k.cast_shadow = 0; n.add_child(k); var l: Node3D = h.u.leuchtpunkt(Color(1, 0.42, 0.12), 9.0); n.add_child(l)
		var f := _wolke(26, 0.7, Color(1.0, 0.42, 0.10, 0.75), 2.6, 0.0, 0.6, 0.4, 180.0, 0.0, true); var q := _wolke(22, 2.2, Color(0.10, 0.09, 0.09, 0.5), 3.6, 0.0, 0.8, 0.6, 180.0, 0.0)
		for c in [q, f]: remove_child(c); n.add_child(c); c.one_shot = false; c.explosiveness = 0.0
		n.visible = false; add_child(n); bomben.append({"n": n, "t": -1.0, "f": f, "q": q})
func _mat(n: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shader/" + n + ".gdshader"); m.set_shader_parameter("rausch", h.u.rausch); return m
func _stein() -> Mesh:
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 14; s.rings = 8; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var a := s.get_mesh_arrays(); var r := RandomNumberGenerator.new(); r.seed = 3; var v := {}
	for i in a[Mesh.ARRAY_INDEX]: var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]; var k := (p * 50).round(); v.get_or_add(k, p * (0.92 + 0.16 * sin(p.x * 3.1 + 1.0) * cos(p.z * 2.7) + 0.12 * sin(p.y * 4.3 + p.x * 2.0) + r.randf_range(-0.035, 0.035))); st.set_smooth_group(0); st.add_vertex(v[k])
	st.generate_normals(); return st.commit()
func _wolke(n: int, zeit: float, f: Color, gr: float, vmin: float, vmax: float, schwer: float, streu: float, expl := 0.92, hell := false) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.emitting = false; c.one_shot = true; c.explosiveness = 1.0 if expl > 0.3 else expl; c.amount = n; c.lifetime = zeit; c.direction = Vector3.UP; c.spread = streu; c.flatness = 0.0; c.initial_velocity_min = vmin; c.initial_velocity_max = vmax; c.damping_min = 1.5; c.damping_max = 3.0; c.gravity = Vector3(0, schwer, 0); c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.7
	c.angle_max = 360; c.angular_velocity_min = -20; c.angular_velocity_max = 20; c.scale_amount_min = 0.6; c.scale_amount_max = 1.3; var k := Curve.new(); k.max_value = 2.0; k.add_point(Vector2(0, 0.35)); k.add_point(Vector2(0.25, 1.0)); k.add_point(Vector2(1, 1.7 if not hell else 0.2)); c.scale_amount_curve = k; var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0, 0.08, 1]); c.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(gr, gr); var m := StandardMaterial3D.new(); m.shading_mode = 0 if hell else 1; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = 1; m.albedo_color = f; m.albedo_texture = _qualm() if not hell else h.u._punkt(); m.vertex_color_use_as_albedo = true; m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; if hell: m.blend_mode = 1; m.disable_fog = true
	if not hell: m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 2.5; m.distance_fade_max_distance = 11.0
	q.material = m; c.mesh = q; c.cast_shadow = 0; c.local_coords = false; add_child(c); return c
func _funken() -> CPUParticles3D:
	var c := _wolke(34, 1.5, Color(1.6, 0.9, 0.45, 1), 0.11, 4.0, 15.0, -11.0, 70.0, 0.96, true); c.damping_min = 0.2; c.damping_max = 0.8; return c
static var qualm: ImageTexture
func _qualm() -> Texture2D:
	# zerfranste Rauchflocke
	if qualm == null:
		var im := Image.create(96, 96, false, Image.FORMAT_RGBA8); var r: Image = h.u.rausch.get_image()
		for y in 96: for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 48.0; var c := r.get_pixel(x * 2 % 256, y * 2 % 256); var n := c.r * 0.55 + c.g * 0.45; var a := smoothstep(0.0, 0.55, (1.0 - d) * 1.15 - (1.0 - n) * 0.62) * smoothstep(1.0, 0.7, d); im.set_pixel(x, y, Color(0.72 + 0.5 * (n - 0.5), 0.72 + 0.5 * (n - 0.5), 0.72 + 0.5 * (n - 0.5), a))
		im.generate_mipmaps(); qualm = ImageTexture.create_from_image(im)
	return qualm
func _naechst(k: String, l: Array): _nr[k] = int(_nr.get(k, 0)) + 1; return l[_nr[k] % l.size()]
func _an(c: CPUParticles3D, p: Vector3) -> void: c.position = p; c.restart()
func _ton(l: Array, p: Vector3, v := 1.0, sonst := "boom") -> void:
	var k: String = l[randi() % l.size()]; if not ResourceLoader.exists("res://assets/ton/" + k + ".ogg"): k = sonst
	Ton.bei(k, p, v)
func _boden(p: Vector3) -> Vector3: return Vector3(p.x, maxf(W.H(p.x, p.z), W.wasser(p.x, p.z)), p.z)

# ── Blitz ──
func _ast(st: SurfaceTool, a: Vector3, b: Vector3, breit: float, hell: float, stufen: int, wild: float, unten: float, oben: float, kam: Vector3, tiefe: int) -> void:
	var p: Array[Vector3] = [a, b]; var ab := wild * a.distance_to(b)
	for s in stufen:
		var q: Array[Vector3] = []
		for i in p.size() - 1: q.append(p[i]); q.append((p[i] + p[i + 1]) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-0.45, 0.45), randf_range(-1, 1)) * ab)
		q.append(p[-1]); p = q; ab *= 0.60
	var n := p.size() - 1; var lz := Vector3.ZERO
	for i in n + 1:
		var d := (p[mini(i + 1, n)] - p[maxi(i - 1, 0)]).normalized(); var s := d.cross(kam - p[i]).normalized() * breit * (1.0 - 0.55 * i / n if tiefe > 0 else 1.0) * maxf(1.0, kam.distance_to(p[i]) / 38.0); var u := float(i) / n; var h_ := hell * (1.0 if tiefe == 0 else 1.0 - u * 0.85); var w := lerpf(unten, oben, u)
		if i > 0: for v in [[p[i - 1] - lz, 0.0], [p[i - 1] + lz, 1.0], [p[i] + s, 1.0], [p[i - 1] - lz, 0.0], [p[i] + s, 1.0], [p[i] - s, 0.0]]: st.set_uv(Vector2(v[1], 0)); st.set_uv2(Vector2(h_, w)); st.add_vertex(v[0])
		lz = s
		if tiefe < 2 and i > n / 6 and i < n - 2 and randf() < (0.13 if tiefe == 0 else 0.10): var l := a.distance_to(b) * randf_range(0.12, 0.34); var z := p[i] + Vector3(randf_range(-1, 1), randf_range(-1.0, -0.25), randf_range(-1, 1)).normalized() * l; _ast(st, p[i], z, breit * 0.55, hell * 0.5, 4 if tiefe == 0 else 3, 0.13, w, minf(1.0, w + 0.25), kam, tiefe + 1)
func bolzen(q: Vector3, hell := 1.0) -> void:
	var e: Dictionary = _naechst("b", blitze); var kam := h.held.kam.global_position; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var fern := q.distance_to(kam); var o := q + Vector3(randf_range(-22, 22), 105.0 + fern * 0.25, randf_range(-22, 22)); _ast(st, o - q, Vector3.ZERO, 0.55, 1.0, 7, 0.075, 0.0, 1.0, kam - q, 0)
	(e.n.mesh as ArrayMesh).clear_surfaces(); st.commit(e.n.mesh); e.n.position = q; e.n.visible = true; e.t = 0.0; e.s = hell
func einschlag(q: Vector3) -> void:
	q = _boden(q); bolzen(q); h.u.blitz = 1.0; _leuchte(q + Vector3(0, 2.5, 0), Color(0.65, 0.75, 1.0), 26.0, 0.30); _an(_naechst("g", glut), q + Vector3(0, 0.2, 0)); _an(_naechst("r", rauch), q); krater(q, 1.3, 0.35, 1.0)
	_ton(["einschlag"], q, 1.0, "boom"); _ton(["donner_nah1", "donner_nah2"], q, 1.0, "thunder"); var d := h.held.position.distance_to(q); h.held.wackel = maxf(h.held.wackel, clampf(1.1 - d / 40.0, 0.0, 0.95)); if d < 14.0: Input.vibrate_handheld(120)
	if d > 2.6 and d < 9.0: S.neben_plus("blitz"); if S.neben("blitz") == 1: S.sag("Knapp! %d / 4" % S.d.sn.get("blitz", 0))
	h._wirkung(q, 2.6, 24.0, "")
func fernblitz() -> void:
	# Wetterleuchten in der Ferne, der Donner kommt später
	var a := randf() * TAU if randf() < 0.4 else h.held.kyaw + PI + randf_range(-0.8, 0.8); var d := randf_range(160, 420); var q: Vector3 = h.held.position + Vector3(sin(a), 0, cos(a)) * d; bolzen(_boden(q), 0.8); h.u.blitz = maxf(h.u.blitz, 0.45); _grollen.append(d / 170.0)
func _leuchte(p: Vector3, f: Color, e: float, dauer: float) -> void: licht.position = p; licht.light_color = f; licht.light_energy = e; licht.visible = true; licht.set_meta("e", e); licht.set_meta("d", dauer); licht.set_meta("t", 0.0)

# ── Lavabombe ──
func bombe(q: Vector3, vom: Vector3) -> void:
	for b in bomben:
		if b.t >= 0.0: continue
		b.t = 0.0; b.z = _boden(q); var r := (vom - q); r.y = 0; b.a = b.z + r.normalized() * 95.0 + Vector3(0, 78, 0); b.n.position = b.a; b.n.visible = true; b.f.emitting = true; b.q.emitting = true; _ton(["meteor"], q + Vector3(0, 4, 0), 1.0, "roll"); return
func explosion(q: Vector3, r := 3.2, schaden := 22.0) -> void:
	q = _boden(q); for i in 2: var e: Dictionary = _naechst("e", baelle); e.n.position = q + Vector3(randf_range(-0.7, 0.7) * i, 0.5 + 0.7 * i, randf_range(-0.7, 0.7) * i); e.n.scale = Vector3.ONE * r * (1.35 - 0.4 * i); e.n.visible = true; e.t = -0.09 * i; e.d = 0.85 + 0.2 * i; e.m.set_shader_parameter("saat", randf()); e.m.set_shader_parameter("t", 0.0)
	truemmer(q, 1.0, Color(0.10, 0.085, 0.075)); _an(_naechst("s", staub), q + Vector3(0, 0.4, 0)); _an(_naechst("r", rauch), q + Vector3(0, 1.0, 0)); _an(_naechst("g", glut), q + Vector3(0, 0.6, 0)); _leuchte(q + Vector3(0, 3, 0), Color(1.0, 0.55, 0.22), 22.0, 0.8); krater(q, r * 0.95, 1.0, 1.0)
	_ton(["explosion1", "explosion2"], q, 1.0); var d := h.held.position.distance_to(q); h.held.wackel = maxf(h.held.wackel, clampf(1.25 - d / 32.0, 0.0, 1.1)); if d < 16.0: Input.vibrate_handheld(180)
	h._wirkung(q, r * 1.25, schaden, "brand")
func truemmer(q: Vector3, heiss: float, f: Color) -> void: var b: Dictionary = _naechst("t", brocken); b.n.position = q; b.n.rotation.y = randf() * TAU; b.n.visible = true; b.t = 0.0; b.m.set_shader_parameter("glut", heiss); b.m.set_shader_parameter("farbe", f); b.m.set_shader_parameter("t", 0.0)
func krater(q: Vector3, r: float, tief: float, heiss: float) -> void:
	if W.kerker or W.wasser(q.x, q.z) > W.HL(q.x, q.z): return
	if W.mask(q.x, q.z, 1) > 0.3: tief *= 0.25
	if W.krater.size() >= 6: W.krater.pop_front()
	W.krater.append([q.x, q.z, r, tief, heiss, 1.0, 0.0, tief])
func _krater(dt: float) -> void:
	if W.krater.is_empty() and int(_nr.get("kn", 0)) == 0: return
	for k in W.krater.duplicate():
		k[6] += dt; k[4] = exp(-k[6] * 0.16); var f := 1.0 - smoothstep(70.0, 95.0, k[6]); k[3] = k[7] * f; k[5] = f; if f <= 0.0: W.krater.erase(k)
	for i in W.krater.size(): var k: Array = W.krater[i]; kbild.set_pixel(i, 0, Color(k[0], k[1], k[2], k[3])); kbild.set_pixel(i, 1, Color(k[4], k[5], 0, 0))
	ktex.update(kbild); _nr["kn"] = W.krater.size()
	for m in [h.u.m_boden, h.u.m_halme]: m.set_shader_parameter("kraterzahl", W.krater.size())

# ── Erdbeben ──
func riss(q: Vector3) -> void:
	q = _boden(q); var e: Dictionary = _naechst("c", risse); e.n.position = q + Vector3(0, 0.09, 0); e.n.basis = Basis(Quaternion(Vector3.UP, W.nrm(q.x, q.z))) * Basis(Vector3.UP, randf() * TAU); e.n.visible = true; e.t = 0.0; e.x = false; e.m.set_shader_parameter("saat", randf()); e.m.set_shader_parameter("aus", 0.0); _ton(["steinschlag"], q, 0.8, "rumble")

# ── Takt ──
func ziel(nah: float, weit: float) -> Vector3:
	# irgendwo im Umkreis, gern im Blickfeld; nur wer stehen bleibt, wird selbst zum Ziel
	var p := h.held.position; if steht > 2.4 and randf() < 0.5: steht = 0.0; return p
	var a := h.held.kyaw + PI + randf_range(-1.0, 1.0) if randf() < 0.62 else randf() * TAU; var d := lerpf(nah, weit, randf()); return p + Vector3(sin(a), 0, cos(a)) * d
func gewitter(dt: float) -> void:
	if randf() < dt * 0.16: fernblitz()
	if randf() > dt * 0.42: return
	var q := ziel(4.5, 8.5 if S.neben("blitz") == 1 and randf() < 0.45 else 34.0); if q.distance_to(h.held.position) < 0.5: knistern()
	else: einschlag(q)
func knistern() -> void:
	# Vorwarnung ohne Kreis: die Luft lädt sich auf, wer jetzt läuft, entkommt
	var p := h.held.position; S.sag("Deine Haare stellen sich auf …"); for i in 4: h.fx("funken", p + Vector3(randf_range(-0.5, 0.5), 0.4 + i * 0.4, randf_range(-0.5, 0.5))); await get_tree().create_timer(0.26).timeout
	if h.zustand == "spiel" and h.gebiet == "S" and not h.kerker: einschlag(p)
func vulkan(dt: float) -> void:
	if randf() > dt * 0.75: return
	bombe(ziel(7.0, 42.0), Vector3(560, 0, -545))
func beben(dt: float) -> void:
	h.held.wackel = maxf(h.held.wackel, 0.40); if randf() < dt * 0.9: riss(ziel(3.5, 16.0))
func ruhe() -> void: _grollen.clear()
func schritt(dt: float) -> void:
	var v := h.held.position.distance_to(_alt) / maxf(dt, 0.001); _alt = h.held.position; steht = steht + dt if v < 0.8 else maxf(0.0, steht - dt * 4.0)
	for i in range(_grollen.size() - 1, -1, -1):
		_grollen[i] -= dt
		if _grollen[i] <= 0.0: _grollen.remove_at(i); Ton.spiel("donner_fern%d" % randi_range(1, 3), 0.8)
	for e in blitze:
		if e.t < 0.6: e.t += dt; var t: float = e.t; var k: float = 1.0 if t < 0.05 else 0.15 if t < 0.09 else 0.85 if t < 0.15 else 0.10 if t < 0.19 else 0.6 * exp(-(t - 0.19) * 9.0); e.m.set_shader_parameter("kraft", k * e.s * 1.4); e.m.set_shader_parameter("weg", 0.35 + t * 40.0); e.n.visible = t < 0.55
	for e in baelle: if e.n.visible: e.t += dt; e.m.set_shader_parameter("t", maxf(0.0, e.t / e.d)); e.n.visible = e.t < e.d
	for e in brocken: if e.n.visible: e.t += dt; e.m.set_shader_parameter("t", e.t); e.n.visible = e.t < 5.5
	for e in risse:
		if not e.n.visible: continue
		e.t += dt; e.m.set_shader_parameter("auf", clampf(e.t * 1.1, 0.0, 1.15)); e.m.set_shader_parameter("aus", smoothstep(9.0, 13.0, e.t)); e.n.visible = e.t < 13.0
		if e.t > 1.0 and not e.x: e.x = true; var q: Vector3 = e.n.position; truemmer(q, 0.0, Color(0.20, 0.17, 0.14)); _an(_naechst("s", staub), q); _ton(["steinschlag"], q, 1.0); h._wirkung(q, 2.8, 13.0, "")
	for b in bomben:
		if b.t < 0.0:
			if b.n.visible and b.t < -1.0: b.t += dt; if b.t >= -1.0: b.n.visible = false; b.t = -1.0
			continue
		b.t += dt; var u: float = b.t / 1.9; b.n.position = b.a.lerp(b.z, u) + Vector3(0, sin(u * PI) * 9.0, 0); b.n.get_child(0).rotation = Vector3(b.t * 5.0, b.t * 3.0, 0); b.n.get_child(0).visible = true; b.n.get_child(1).visible = true
		if u >= 1.0: b.t = -3.2; b.n.get_child(0).visible = false; b.n.get_child(1).visible = false; b.f.emitting = false; b.q.emitting = false; explosion(b.z)
	if licht.visible: var t: float = licht.get_meta("t") + dt; licht.set_meta("t", t); licht.light_energy = licht.get_meta("e") * pow(maxf(0.0, 1.0 - t / float(licht.get_meta("d"))), 1.6); licht.visible = t < licht.get_meta("d")
	_krater(dt)
func vorfuehren(p: Vector3) -> void:
	# alles einmal zeigen, damit die Shader schon beim Laden übersetzt werden
	for e in blitze: bolzen(p)
	for i in 2: explosion(p, 2.0, 0.0)
	riss(p); bombe(p, p + Vector3(90, 0, 0)); for b in bomben: b.n.visible = true; b.f.emitting = true; b.q.emitting = true
	for c in staub + rauch + glut: _an(c, p)
func raeumen() -> void:
	for l in [blitze, baelle, brocken, risse, bomben]: for e in l: e.n.visible = false; e.t = 99.0 if l != bomben else -1.0
	for b in bomben: b.f.emitting = false; b.q.emitting = false
	for c in staub + rauch + glut: c.emitting = false
	W.krater.clear(); licht.visible = false; _krater(0.0)
