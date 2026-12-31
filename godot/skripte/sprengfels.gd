class_name Sprengfels extends Node3D
# Hohle Felsen, die sich wirklich aushöhlen lassen (Voxel Tools): Explosionen reißen Löcher und Tunnel hinein, die Klinge
# schlägt kleine Kerben. Innen liegt eine Kristallhöhle mit Truhe. Fehlt die Erweiterung, bleibt der Platz einfach leer.
const ORTE := [[141, 105], [-202, 436], [-779, 452], [471, 491], [-278, -245], [332, -443], [840, -512], [246, -1009]]
const FARBE := [Color(0.55, 0.35, 1.0), Color(0.35, 0.85, 1.0), Color(0.35, 1.0, 0.6), Color(1.0, 0.45, 0.8), Color(0.6, 0.35, 1.0), Color(1.0, 0.5, 0.2), Color(1.0, 0.35, 0.2), Color(0.45, 0.8, 1.0)]
const NX := 46
const NY := 28
const C := 0.5              # Kantenlänge eines Voxels
const R := 8.6
static var da := {}         # Nummer -> Sprengfels
static var _u := {}         # Nummern, die gerade entstehen
var h
var nr := 0
var o := Vector3.ZERO       # Ecke des Rasters
var m := Vector3.ZERO       # Mitte am Boden
var f := PackedFloat32Array()   # Abstand zur Oberfläche in Metern, negativ im Stein
var buf
var mesher
var teile := {}
var fertig := false
var _k := 0
var stoff: ShaderMaterial
var _r: FastNoiseLite
var _r2: FastNoiseLite
var _offen := {}            # Netzteile, die neu müssen
var _statik := -1.0
var _tipp := 0.0
static var _mat: ShaderMaterial
static func moeglich() -> bool: return ClassDB.class_exists("VoxelBuffer") and ClassDB.class_exists("VoxelMesherTransvoxel")
static func takt(h_, dt: float) -> void:
	if W.kerker or not moeglich(): return
	var p: Vector3 = h_.held.position
	for i in ORTE.size():
		var d := Vector2(ORTE[i][0] - p.x, ORTE[i][1] - p.z).length()
		if da.has(i):
			if d > 260.0 and da[i]._faellt.is_empty(): da[i].queue_free(); da.erase(i); _gras(h_)
			else: da[i]._takt(dt, d)
		elif d < 210.0: var n := Sprengfels.new(); n.h = h_; n.nr = i; da[i] = n; h_.add_child(n); n._anfang()
static func _gras(h_) -> void:
	var l := PackedVector3Array(); for n in da.values(): l.append(Vector3(n.m.x, n.m.z, R + 0.6))
	while l.size() < 8: l.append(Vector3(1e6, 1e6, 1.0))
	RenderingServer.global_shader_parameter_set("fels0", Vector4(l[0].x, l[0].y, l[1].x, l[1].y)); RenderingServer.global_shader_parameter_set("fels1", Vector4(l[2].x, l[2].y, R + 0.4, 0.0))
func _anfang() -> void:
	m = Vector3(ORTE[nr][0], 0, ORTE[nr][1]); m.y = W.HL(m.x, m.z); o = m - Vector3(NX * C * 0.5, 3.0, NX * C * 0.5)
	_r = FastNoiseLite.new(); _r.seed = 40 + nr; _r.frequency = 0.16; _r.fractal_type = FastNoiseLite.FRACTAL_RIDGED; _r.fractal_octaves = 3; _r2 = FastNoiseLite.new(); _r2.seed = 90 + nr; _r2.frequency = 0.07; f.resize(NX * NX * NY); _gras(h)
	buf = ClassDB.instantiate("VoxelBuffer"); buf.create(NX, NY, NX); buf.set_channel_depth(1, 2); mesher = ClassDB.instantiate("VoxelMesherTransvoxel")
	stoff = _stoff().duplicate(); stoff.set_shader_parameter("boden", m.y); if m.z < W.FROST: stoff.set_shader_parameter("moos", load("res://assets/boden/schnee.webp")); stoff.set_shader_parameter("schnee", 1.0)
# Steinform: gebuckelter Klotz mit Graten und Schichten, darin eine Höhle, darunter ein flacher Boden
func _form(p: Vector3) -> float:
	var q := p - m; var w := atan2(q.z, q.x); var rr := R * (0.80 + 0.17 * _r2.get_noise_2d(cos(w) * 14.0, sin(w) * 14.0)); var ho := 7.4 + 1.6 * _r2.get_noise_2d(p.x * 1.6, p.z * 1.6)
	var l := Vector2(q.x, q.z).length(); var d := (Vector3(q.x / rr, maxf(q.y, 0.0) / ho, q.z / rr).length() - 1.0) * minf(rr, ho) * 0.9
	if absf(d) < 3.0: d += _r.get_noise_3d(p.x, p.y * 0.55, p.z) * 1.9 - 0.1 + 0.16 * sin(q.y * 3.1 + _r2.get_noise_2d(p.x * 2.0, p.z * 2.0) * 4.0)
	var hoehle := (Vector3(q.x / 4.3, (q.y - 1.0) / 3.1, q.z / 4.3).length() - 1.0) * 3.1 + _r2.get_noise_3dv(p * 2.5) * 0.5
	d = maxf(d, -hoehle)
	return minf(d, maxf(p.y - W.HL(p.x, p.z) - 0.10, l - (rr - 0.6)))
func _bau_weiter() -> void:
	# scheibenweise über mehrere Bilder verteilt; steht der Held schon nah, geht es schneller
	var t0 := Time.get_ticks_usec(); var t := 6000 if h.held.position.distance_to(m) < 60.0 else 2500
	while _k < NX and Time.get_ticks_usec() - t0 < t:
		for j in NY: for i in NX: var d := _form(o + Vector3(i, j, _k) * C); f[(_k * NY + j) * NX + i] = d; buf.set_voxel_f(d / C, i, j, _k, 1)
		_k += 1
	if _k < NX: return
	fertig = true; _heil(); var alt: Array = S.d.get("fels", {}).get(str(nr), [])
	for x in alt: _grab(Vector3(x[0], x[1], x[2]) + m, x[3])
	if alt.size(): for x in 3: _halt(true)
	for k in 3: for j in 2: for i in 3: _offen[Vector3i(i, j, k)] = true
	_kristalle(); Navi.neu(m)
func _takt(dt: float, d: float) -> void:
	if not fertig: _bau_weiter(); return
	if _offen.size(): var k: Vector3i = _offen.keys()[0]; _offen.erase(k); _netz(k)
	if _faellt.size(): _sturz(dt)
	if _statik > 0.0: _statik -= dt; if _statik <= 0.0: _halt()
	_tipp -= dt; if d < 13.0 and _tipp <= 0.0 and not S.d.get("fels", {}).has(str(nr)): _tipp = 90.0; S.sag("Der Fels klingt hohl. Ein Zauberball oder ein paar kräftige Hiebe könnten ihn öffnen.")
func _netz(k: Vector3i) -> void:
	var b = ClassDB.instantiate("VoxelBuffer"); var g := Vector3i(19, 19, 19); b.create(g.x, g.y, g.z); b.set_channel_depth(1, 2); var ab := k * 16 - Vector3i.ONE; b.fill_f(4.0, 1); b.copy_channel_from_area(buf, ab, ab + g, Vector3i.ZERO, 1)
	var me = mesher.build_mesh(b, [stoff]); var n: MeshInstance3D = teile.get(k)
	if n == null: n = MeshInstance3D.new(); n.scale = Vector3.ONE * C; add_child(n); n.position = o + Vector3(k * 16) * C; teile[k] = n
	n.mesh = me
static func _stoff() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new(); _mat.shader = load("res://shader/sprengfels.gdshader"); for x in [["bild", "fels"], ["normale", "fels_n"], ["moos", "gras"]]: _mat.set_shader_parameter(x[0], load("res://assets/boden/%s.webp" % x[1]))
	return _mat
func _kristalle() -> void:
	var g := RandomNumberGenerator.new(); g.seed = 7 + nr; var fa: Color = FARBE[nr]; var mt := StandardMaterial3D.new(); mt.albedo_color = fa * 0.6; mt.emission_enabled = true; mt.emission = fa; mt.emission_energy_multiplier = 1.3; mt.roughness = 0.12; mt.metallic = 0.2; mt.rim_enabled = true
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var w := i * TAU / 9.0 + g.randf() * 0.4; var p := Vector3(cos(w), 0, sin(w)) * g.randf_range(3.0, 3.5)
		for e in 4:
			var c := CylinderMesh.new(); c.radial_segments = 10; c.rings = 0; c.top_radius = 0.0; c.bottom_radius = g.randf_range(0.10, 0.2); c.height = g.randf_range(0.5, 1.4); var q := m + p + Vector3(g.randf_range(-0.3, 0.3), 0, g.randf_range(-0.3, 0.3)); q.y = W.HL(q.x, q.z) + c.height * 0.4; st.append_from(c, 0, Transform3D(Basis(Vector3(g.randf_range(-1, 1), 0, g.randf_range(-1, 1)).normalized(), g.randf_range(0.0, 0.45)), q))
	st.generate_normals(); var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = mt; n.visibility_range_end = 45.0; add_child(n)
	var li := OmniLight3D.new(); li.position = m + Vector3(0, 2.0, 0); li.light_color = fa; li.light_energy = 1.6; li.omni_range = 5.5; li.distance_fade_enabled = true; li.distance_fade_begin = 22.0; li.distance_fade_length = 8.0; add_child(li)
# ── Abstand und Begehbarkeit ──
func _wert(p: Vector3) -> float:
	var q := (p - o) / C; if q.x < 0.0 or q.y < 0.0 or q.z < 0.0 or q.x >= NX - 1.01 or q.y >= NY - 1.01 or q.z >= NX - 1.01: return 4.0
	var i := int(q.x); var j := int(q.y); var k := int(q.z); var u := q.x - i; var v := q.y - j; var w := q.z - k; var a := (k * NY + j) * NX + i; var b := a + NX * NY
	return lerpf(lerpf(lerpf(f[a], f[a + 1], u), lerpf(f[a + NX], f[a + NX + 1], u), v), lerpf(lerpf(f[b], f[b + 1], u), lerpf(f[b + NX], f[b + NX + 1], u), v), w)
static func bei(p: Vector3):
	for n in da.values(): if n.fertig and absf(p.x - n.m.x) < 11.5 and absf(p.z - n.m.z) < 11.5: return n
	return null
static func innen(p: Vector3) -> bool: var n = bei(p); return n != null and n._wert(p) < 0.0
static func schieb(p: Vector3, r: float) -> Vector3:
	var n = bei(p); if n == null: return p
	var y := W.HL(p.x, p.z)
	for s in 3: for ho in [0.75, 1.45]:
		var q := Vector3(p.x, y + ho, p.z); var d: float = n._wert(q); if d >= r: continue
		var g := Vector2(n._wert(q + Vector3(0.3, 0, 0)) - n._wert(q - Vector3(0.3, 0, 0)), n._wert(q + Vector3(0, 0, 0.3)) - n._wert(q - Vector3(0, 0, 0.3))); if g.length_squared() < 1e-6: g = Vector2(p.x - n.m.x, p.z - n.m.z)
		g = g.normalized() * minf(r - d, 0.6); p.x += g.x; p.z += g.y
	return p
# ── Graben ──
func _grab(p: Vector3, r: float) -> Array:
	var a := ((p - Vector3.ONE * (r + 0.7) - o) / C).floor(); var b := ((p + Vector3.ONE * (r + 0.7) - o) / C).ceil(); var n := 0
	for k in range(maxi(0, int(a.z)), mini(NX, int(b.z) + 1)): for j in range(maxi(0, int(a.y)), mini(NY, int(b.y) + 1)): for i in range(maxi(0, int(a.x)), mini(NX, int(b.x) + 1)):
		var q := o + Vector3(i, j, k) * C; var e := (k * NY + j) * NX + i; var d := r - q.distance_to(p)
		if d + 0.2 * r <= f[e] or q.y < W.HL(q.x, q.z) + 0.05: continue
		d += _r.get_noise_3dv(q * 3.0) * 0.18 * r; if d > f[e] + 0.05 and d > 0.0: n += 1
		if d > f[e]: f[e] = d; if fertig: buf.set_voxel_f(d / C, i, j, k, 1)
	return [n, a, b]
# Explosion oder Hieb. Gibt zurück, ob Stein getroffen wurde
static func spreng(p: Vector3, r: float) -> bool:
	var n = bei(p); return n != null and n._spreng(p, r)
func _spreng(p: Vector3, r: float) -> bool:
	if _wert(p) > r: return false
	var x := _grab(p, r); if x[0] == 0: return false
	var a := Vector3i((x[1] - Vector3.ONE * 2.0) / 16.0); var b := Vector3i((x[2] + Vector3.ONE * 2.0) / 16.0)
	for k in range(maxi(0, a.z), mini(2, b.z) + 1): for j in range(maxi(0, a.y), mini(1, b.y) + 1): for i in range(maxi(0, a.x), mini(2, b.x) + 1): _offen[Vector3i(i, j, k)] = true
	if r < 1.0: for k in _offen.keys(): _offen.erase(k); _netz(k)
	var l: Array = S.d.get_or_add("fels", {}).get_or_add(str(nr), []); var q := p - m; l.append([snappedf(q.x, 0.1), snappedf(q.y, 0.1), snappedf(q.z, 0.1), snappedf(r, 0.05)]); if l.size() > 400: l.pop_front()
	h.fx("staub", p); if r >= 1.0: h.wetter._an(h.wetter._naechst("s", h.wetter.staub), p); h.wetter.truemmer(p, 0.0, Color(0.30, 0.28, 0.26)); Ton.bei("bruch_stein", p, 1.0)
	for i in mini(7, int(r * 2.5)): _brocken(p + Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)) * r * 0.5, randf_range(0.10, 0.12 + 0.09 * r), p)
	if randf() < 0.12 * r: S.nimm(["eisen", "kohle", "silber"][mini(2, int(randf() * 2.3))], 1)
	_statik = 0.25; Navi.neu(m); return true
# Klinge gegen Fels: trägt ab, was der Figur im Weg steht, bis ein mannshoher Gang entsteht
static func hieb(p: Vector3, v: Vector3, n: float) -> bool:
	if bei(p) == null: return false
	var s := Vector3(-v.z, 0, v.x); var best = null; var bd := 2.0
	for q in [[1.15, 0.0], [0.6, 0.0], [1.6, 0.0], [1.0, 0.45], [1.0, -0.45], [1.6, 0.4], [1.6, -0.4]]:
		var a: Vector3 = p + Vector3(0, q[0], 0) + s * q[1]
		for i in 8:
			if not innen(a + v * i * 0.25): continue
			if i * 0.25 < bd: bd = i * 0.25; best = a + v * (i * 0.25 + 0.15)
			break
	# kein Stein genau voraus, aber zu eng zum Durchgehen: die engste Stelle weiten
	if best == null:
		var eng := 0.6; for y in [0.75, 1.45]: for i in range(1, 7): var a: Vector3 = p + Vector3(0, y, 0) + v * i * 0.25; var w: float = bei(p)._wert(a); if w < eng: eng = w; best = a
	if best == null or not spreng(best, 0.72 + 0.12 * n): return false
	bei(p).h.fx("funken", best - v * 0.3); Ton.bei("hack_stein", best, 0.7); return true
static var _steine := []
func _brocken(p: Vector3, g: float, von: Vector3) -> void:
	if _steine.is_empty():
		for i in 4:
			var s := SphereMesh.new(); s.radial_segments = 14; s.rings = 7; s.radius = 1.0; s.height = 2.0; var a := s.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; for k in v.size(): var z := v[k]; v[k] = z * (0.78 + 0.22 * sin(z.x * 5.0 + i * 2.0) * cos(z.z * 4.0 + i) + 0.1 * sin(z.y * 6.0))
			a[Mesh.ARRAY_VERTEX] = v; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var st := SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); am = st.commit(); am.surface_set_material(0, _stoff()); _steine.append(am)
	h.zerst._flieg({"mesh": _steine.pick_random(), "b": Basis(), "m": Vector3.ZERO, "hb": Vector3.ONE * 0.8, "teil": true}, Transform3D(Basis().scaled(Vector3.ONE * g), p), g, "stein", (p - von).normalized() * randf_range(2.0, 4.5) + Vector3(0, 2.4, 0), 12.0)
# ── Statik ──
# Grob im doppelten Raster: Jede Zelle trägt nur, wenn sie überwiegend aus Stein ist. Seitwärts kostet, nach oben nicht.
# Was gar nicht mehr hängt, viel weiter auskragt als im heilen Fels oder auf einem zu dünnen Stumpf steht, bricht als Ganzes ab.
const KA := NX / 2
const KB := NY / 2
var _k0 := PackedFloat32Array()     # Wege im heilen Fels
var _q0 := PackedInt32Array()       # tragender Querschnitt je Schicht im heilen Fels
var _faellt := []
func _zellen() -> PackedByteArray:   # 0 leer, 1 Rest, 2 tragend
	var z := PackedByteArray(); z.resize(KA * KA * KB)
	for k in KA: for j in KB:
		var v := (k * 2 * NY + j * 2) * NX; var v1 := v + NX; var v2 := v + NX * NY; var v3 := v2 + NX; var e := (k * KB + j) * KA
		for i in KA:
			var x := i * 2; var n := int(f[v + x] < 0.0) + int(f[v + x + 1] < 0.0) + int(f[v1 + x] < 0.0) + int(f[v1 + x + 1] < 0.0) + int(f[v2 + x] < 0.0) + int(f[v2 + x + 1] < 0.0) + int(f[v3 + x] < 0.0) + int(f[v3 + x + 1] < 0.0)
			if n: z[e + i] = 2 if n >= 4 else 1
	return z
func _wege(z: PackedByteArray) -> PackedFloat32Array:
	var c := PackedFloat32Array(); c.resize(z.size()); c.fill(1e6); var eb := [[]]; var S_ := KA * KB
	for k in KA: for i in KA: for j in 4: var e := (k * KB + j) * KA + i; if z[e] == 2 and (o.y + (j * 2 + 1) * C) < W.HL(o.x + (i * 2 + 1) * C, o.z + (k * 2 + 1) * C) + 1.1: c[e] = 0.0; eb[0].append(e)
	# Kosten in halben Schritten: nach oben 0, seitwärts 1, nach unten 2
	var w := 0
	while w < eb.size():
		var l: Array = eb[w]; var n := 0
		while n < l.size():
			var e: int = l[n]; n += 1; if c[e] < w: continue
			var i := e % KA; var j := (e / KA) % KB; var k := e / S_
			for x in [[j < KB - 1, e + KA, 0], [i > 0, e - 1, 1], [i < KA - 1, e + 1, 1], [k > 0, e - S_, 1], [k < KA - 1, e + S_, 1], [j > 0, e - KA, 2]]:
				if not x[0]: continue
				var q: int = x[1]; var d: float = w + x[2]
				if z[q] == 2 and d < c[q]:
					c[q] = d; while eb.size() <= int(d): eb.append([])
					eb[int(d)].append(q)
		w += 1
	return c
func _schnitt(z: PackedByteArray, c: PackedFloat32Array) -> PackedInt32Array:
	var q := PackedInt32Array(); q.resize(KB)
	for e in z.size(): if z[e] == 2 and c[e] < 1e6: q[(e / KA) % KB] += 1
	return q
func _heil() -> void: var z := _zellen(); _k0 = _wege(z); _q0 = _schnitt(z, _k0)
func _halt(still := false) -> void:
	var S_ := KA * KB; var ab := PackedByteArray(); ab.resize(KA * S_); var z := _zellen(); var c := _wege(z); var n := 0
	for e in z.size(): if z[e] == 2 and (c[e] >= 1e6 or c[e] > _k0[e] * 1.5 + 3.0): ab[e] = 1; n += 1
	# Schichten von unten: zu dünner Stumpf oder Schwerpunkt neben der Standfläche
	var last := PackedInt32Array(); last.resize(KB + 1); var sx := PackedFloat32Array(); sx.resize(KB + 1); var sz := sx.duplicate(); var qn := PackedInt32Array(); qn.resize(KB); var qx := sx.duplicate(); var qz := sx.duplicate()
	for e in z.size():
		if z[e] != 2 or ab[e]: continue
		var i := e % KA; var j := (e / KA) % KB; var k := e / S_; qn[j] += 1; qx[j] += i; qz[j] += k
	for j in range(KB - 1, -1, -1): last[j] = last[j + 1] + qn[j]; sx[j] = sx[j + 1] + qx[j]; sz[j] = sz[j + 1] + qz[j]
	for j in range(2, KB - 1):
		var m_ := last[j + 1]; if m_ < 14 or qn[j] == 0 or o.y + j * 2 * C < m.y + 0.4: continue
		var weg := Vector2(sx[j + 1] / m_ - qx[j] / qn[j], sz[j + 1] / m_ - qz[j] / qn[j]).length()
		if qn[j] < _q0[j] * 0.30 or m_ > qn[j] * 16 or weg > sqrt(qn[j] / PI) * 1.1 + 1.6:
			for e in z.size(): if z[e] == 2 and (e / KA) % KB > j and not ab[e]: ab[e] = 1; n += 1
			break
	# dünne Reste ohne tragenden Nachbarn gehen mit
	for e in z.size():
		if z[e] != 1: continue
		var i := e % KA; var j := (e / KA) % KB; var k := e / S_; if o.y + (j * 2 + 1) * C < W.HL(o.x + (i * 2 + 1) * C, o.z + (k * 2 + 1) * C) + 0.9: continue
		var gut := false
		for x in [[j > 0, e - KA], [i > 0, e - 1], [i < KA - 1, e + 1], [k > 0, e - S_], [k < KA - 1, e + S_], [j < KB - 1, e + KA]]: if x[0] and z[x[1]] == 2 and not ab[x[1]]: gut = true; break
		if not gut: ab[e] = 1; n += 1
	if n == 0: return
	# loses Stück herauslösen: als eigenes Netz, das mitsamt seiner Form fällt
	var b = null; if not still: b = ClassDB.instantiate("VoxelBuffer"); b.create(NX, NY, NX); b.set_channel_depth(1, 2); b.fill_f(4.0, 1)
	var hoch := 1e9; var mi := Vector3.ZERO; var l := []
	for e in ab.size():
		if not ab[e]: continue
		var i := (e % KA) * 2; var j := ((e / KA) % KB) * 2; var k := (e / S_) * 2
		for zz in 2: for y in 2: for x in 2:
			var v := ((k + zz) * NY + j + y) * NX + i + x; if b: b.set_voxel_f(f[v] / C, i + x, j + y, k + zz, 1)
			f[v] = maxf(f[v], 0.9); buf.set_voxel_f(f[v] / C, i + x, j + y, k + zz, 1)
		for q in [Vector3i(i, j, k), Vector3i(i + 1, j + 1, k + 1), Vector3i(i - 1, j - 1, k - 1), Vector3i(i + 3, j + 3, k + 3)]: _offen[Vector3i(clampi(q.x / 16, 0, 2), clampi(q.y / 16, 0, 1), clampi(q.z / 16, 0, 2))] = true
		var p := o + Vector3(i + 0.5, j, k + 0.5) * C; mi += p; l.append(p); var unter := e - KA
		if j < 2 or not ab[unter]:
			var y0 := j / 2 - 1; while y0 >= 0 and z[(e / S_ * KB + y0) * KA + e % KA] != 2: y0 -= 1
			hoch = minf(hoch, p.y - maxf(W.HL(p.x, p.z), o.y + (y0 + 1) * 2 * C if y0 >= 0 else -1e9))
	mi /= l.size(); Navi.neu(m); if still: return
	for k in _offen.keys(): _offen.erase(k); _netz(k)
	var kn := Node3D.new(); kn.position = mi; add_child(kn)
	for k in 3: for j in 2: for i in 3:
		var g := Vector3i(19, 19, 19); var t = ClassDB.instantiate("VoxelBuffer"); t.create(g.x, g.y, g.z); t.set_channel_depth(1, 2); t.fill_f(4.0, 1); var a := Vector3i(i, j, k) * 16 - Vector3i.ONE; t.copy_channel_from_area(b, a, a + g, Vector3i.ZERO, 1); var me = mesher.build_mesh(t, [stoff]); if me == null: continue
		var q := MeshInstance3D.new(); q.mesh = me; q.scale = Vector3.ONE * C; q.position = o + Vector3(i, j, k) * 16.0 * C - mi; kn.add_child(q)
	_faellt.append({"n": kn, "t": 0.0, "hoch": clampf(hoch, 0.0, 12.0), "l": l, "dr": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.16}); Ton.bei("steinschlag", mi, 1.0); Ton.bei("knarren", mi, 0.7); h.fx("staub", mi)
	h.held.wackel = maxf(h.held.wackel, 0.4)
func _sturz(dt: float) -> void:
	for x in _faellt.duplicate():
		x.t += dt; var t: float = maxf(0.0, x.t - 0.12); var s := 4.9 * t * t; x.n.position.y += -(minf(s, x.hoch) - float(x.get("s", 0.0))); x["s"] = minf(s, x.hoch); var w: float = minf(1.0, t * 1.3); x.n.basis = Basis(Vector3.UP, 0.0) if w <= 0.0 else Basis((x.dr as Vector3).normalized(), 0.16 * w * w)
		if s < x.hoch: continue
		_faellt.erase(x); x.n.queue_free(); var l: Array = x.l; var gr := clampf(sqrt(l.size()) * 0.05, 0.15, 1.0); var mi: Vector3 = x.n.position
		Ton.bei("einsturz" if l.size() > 30 else "bruch_stein", mi, 1.0); h.held.wackel = maxf(h.held.wackel, clampf(1.5 * gr - h.held.position.distance_to(mi) / 40.0, 0.0, 1.2)); l.shuffle()
		for q in l.slice(0, 4): h.wetter._an(h.wetter._naechst("s", h.wetter.staub), q - Vector3(0, x.hoch, 0))
		for q in l.slice(0, mini(26, 3 + l.size() / 2)): _brocken(q - Vector3(0, x.hoch - 0.3, 0), randf_range(0.22, 0.62), mi - Vector3(0, 2, 0))
		var ra := 0.0; for q in l: ra = maxf(ra, Vector2(q.x - mi.x, q.z - mi.z).length())
		if l.size() > 6:
			for w_ in h.wesen.duplicate(): if w_.lebt() and Vector2(w_.position.x - mi.x, w_.position.z - mi.z).length() < ra: w_.treffer(70.0 * gr + 20.0, mi, true, 1.0)
			var hp: Vector3 = h.held.position; if l.any(func(q): return Vector2(q.x - hp.x, q.z - hp.z).length() < 0.8): h.held.schaden(12.0 + 30.0 * gr, mi, "", 2)
static func raeumen() -> void: for n in da.values(): n.queue_free()
