class_name Tracht
# Helme, Umhänge, Schulterstücke und glühende Augen: macht aus wenigen Grundfiguren viele eigene Gestalten.
# Alle Teile sind im Maß der stehenden Figur gebaut (Kopfmitte 1,71 m, Schultern 1,46 m) und hängen am passenden Knochen.
static var _netz := {}
static var _mat: ShaderMaterial
static func _m(h_rausch: Texture2D = null) -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = load("res://shader/tracht.gdshader")
	if h_rausch: _mat.set_shader_parameter("rausch", h_rausch)
	return _mat

# ── Formen ──
class Bau:
	var st := SurfaceTool.new()
	var i0 := 0
	var tr := Transform3D()
	func _init() -> void: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	func p(v: Vector3, uv: Vector2, c: Color) -> void: st.set_color(c); st.set_uv(uv); st.set_smooth_group(0); st.add_vertex(tr * v)
	# Gitter aus f(u, v) -> Vector3; c Farbe oder Callable
	func gitter(nu: int, nv: int, f: Callable, c) -> void:
		var pu: Array[Vector3] = []; var mi := Vector3.ZERO
		for j in nv + 1: for i in nu + 1: var u := float(i) / nu; var v := float(j) / nv; var o: Vector3 = f.call(u, v); pu.append(o); mi += o; p(o, Vector2(u, v), c.call(u, v) if c is Callable else c)
		# Außenseite nach außen: Summe der Flächenrichtungen gegen die Mitte des Teils
		mi /= pu.size(); var su := 0.0; var sa := 0.0; var ix := []
		for j in nv: for i in nu: var a := j * (nu + 1) + i; ix.append_array([a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1])
		for t in range(0, ix.size(), 3): var a: Vector3 = pu[ix[t]]; var fl := (pu[ix[t + 2]] - a).cross(pu[ix[t + 1]] - a); var ce := (a + pu[ix[t + 1]] + pu[ix[t + 2]]) / 3.0; su += fl.dot((ce - mi).normalized()); sa += fl.dot(Vector3(ce.x, 0, ce.z).normalized())
		if (su if absf(su) > 0.15 * absf(sa) else sa) < 0.0: for t in range(0, ix.size(), 3): var z: int = ix[t]; ix[t] = ix[t + 1]; ix[t + 1] = z
		for q in ix: st.add_index(i0 + q)
		i0 += (nu + 1) * (nv + 1)
	# Drehkörper aus Profil [[Radius, Höhe], …], im Grundriss oval; form(w, k) verändert den Radius
	func dreh(pr: Array, n: int, c, sx := 1.0, sz := 1.22, m := Vector3.ZERO, form := Callable()) -> void:
		gitter(n, pr.size() - 1, func(u: float, v: float): var k := roundi(v * (pr.size() - 1)); var w: float = u * TAU; var r: float = pr[k][0] * (form.call(w, k) if form.is_valid() else 1.0); return m + Vector3(sin(w) * r * sx, pr[k][1], cos(w) * r * sz), c)
	func rohr(a: Vector3, b: Vector3, ra: float, rb: float, n: int, c, bieg := Vector3.ZERO, nv := 5) -> void:
		var d := (b - a).normalized(); var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized(); var y := d.cross(x)
		gitter(n, nv, func(u: float, v: float): var w: float = u * TAU; return a.lerp(b, v) + bieg * (4.0 * v * (1.0 - v)) + (x * cos(w) + y * sin(w)) * lerpf(ra, rb, v), c)
	func fertig() -> ArrayMesh: st.generate_normals(); st.index(); return st.commit()
const E_ := Color(1, 1, 0, 0)       # Metall
const EZ := Color(1, 1, 1, 0)       # Metall, Zierfarbe
const T_ := Color(1, 0, 0, 0)       # Stoff
const TZ := Color(1, 0, 1, 0)       # Stoff, Zierfarbe
static func _haube(b: Bau, hoch := 1.86, r := 0.112, unten := 1.71, spitz := 1.0) -> void:
	var pr := []; for i in 8: var v := i / 7.0; pr.append([r * pow(cos(v * PI * 0.5), 0.75 if spitz < 1.2 else 1.05), lerpf(unten, hoch, sin(v * PI * 0.5) if spitz < 1.2 else v)])
	pr[7][0] = 0.002; b.dreh(pr, 18, E_)
static func netz(n: String) -> ArrayMesh:
	if _netz.has(n): return _netz[n]
	var b := Bau.new()
	match n:
		"nasal":
			_haube(b, 1.92, 0.112, 1.735, 1.5); b.dreh([[0.113, 1.722], [0.120, 1.728], [0.120, 1.752], [0.113, 1.758]], 18, EZ)
			b.gitter(2, 5, func(u: float, v: float): return Vector3((u - 0.5) * lerpf(0.020, 0.034, v), lerpf(1.752, 1.665, v), 0.139 + 0.012 * v + (0.007 if u == 0.5 else 0.0)), EZ); b.gitter(2, 7, func(u: float, v: float): return Vector3((u - 0.5) * 0.018, lerpf(1.755, 1.915, v), 0.143 * cos(v * PI * 0.47) + 0.004), EZ)
		"kessel":
			_haube(b, 1.87, 0.112, 1.75); b.dreh([[0.112, 1.752], [0.150, 1.742], [0.192, 1.715], [0.195, 1.709], [0.150, 1.734], [0.110, 1.744]], 20, E_, 1.0, 1.12); b.dreh([[0.113, 1.752], [0.117, 1.758], [0.117, 1.768], [0.111, 1.774]], 18, EZ)
			for i in 6: var w := i * TAU / 6.0; b.dreh([[0.0, 0.006], [0.006, 0.003], [0.007, -0.002]], 6, EZ, 1.0, 1.0, Vector3(sin(w) * 0.117, 1.763, cos(w) * 0.142))
		"topf":
			b.dreh([[0.128, 1.575], [0.127, 1.60], [0.124, 1.70], [0.124, 1.728]], 20, E_, 1.0, 1.2); b.dreh([[0.119, 1.728], [0.119, 1.744]], 20, Color(0.04, 0, 0, 0), 1.0, 1.2); b.dreh([[0.124, 1.744], [0.124, 1.80], [0.112, 1.868], [0.075, 1.888], [0.002, 1.892]], 20, E_, 1.0, 1.2)
			b.gitter(2, 6, func(u: float, v: float): return Vector3((u - 0.5) * 0.026, lerpf(1.60, 1.86, v), 0.156 - 0.018 * smoothstep(0.75, 1.0, v)), EZ); b.gitter(8, 2, func(u: float, v: float): var w: float = (u - 0.5) * 1.9; return Vector3(sin(w) * 0.129, 1.727 + (v - 0.5) * 0.022, cos(w) * 0.129 * 1.2), EZ)
			for s in [-1, 1]: for i in 6: b.dreh([[0.005, 0.0], [0.004, 0.001], [0.001, 0.001]], 5, Color(0.05, 0, 0, 0), 1.0, 1.0, Vector3(s * (0.030 + 0.016 * (i % 3)), 1.65 - 0.018 * (i / 3), 0.150 - 0.006 * (i % 3)))
		"hoerner":
			_haube(b, 1.88, 0.114, 1.725); b.dreh([[0.115, 1.715], [0.122, 1.722], [0.122, 1.748], [0.115, 1.755]], 18, EZ)
			for s in [-1.0, 1.0]: b.tr = Transform3D(); b.dreh([[0.030, 0.0], [0.032, 0.012], [0.026, 0.02]], 8, EZ, 1.0, 1.0, Vector3(s * 0.108, 1.775, 0)); b.rohr(Vector3(s * 0.100, 1.785, 0.0), Vector3(s * 0.235, 1.965, 0.035), 0.027, 0.002, 9, Color(1, 0, 1, 0), Vector3(s * 0.052, -0.035, 0), 8)
		"becken":
			b.dreh([[0.125, 1.60], [0.120, 1.66], [0.118, 1.74], [0.112, 1.80], [0.085, 1.865], [0.04, 1.915], [0.002, 1.935]], 18, E_, 1.0, 1.18, Vector3(0, 0, -0.008)); b.gitter(12, 7, func(u: float, v: float): var w: float = (u - 0.5) * 2.5; var sp := pow(maxf(0.0, cos(w * 0.72)), 3.0) * sin(v * PI) * 0.075; return Vector3(sin(w) * 0.127, lerpf(1.632, 1.765, v), cos(w) * 0.146 + sp), func(_u: float, v: float): return Color(0.08, 0, 0, 0) if absf(v - 0.714) < 0.02 else E_)
		"krone":
			b.dreh([[0.104, 1.765], [0.108, 1.768], [0.110, 1.795], [0.106, 1.797]], 24, EZ); for i in 8: var w := i * TAU / 8.0; var hz := 0.07 if i % 2 == 0 else 0.04; var m := Vector3(sin(w) * 0.109, 1.792, cos(w) * 0.133); var se := Vector3(cos(w), 0, -sin(w)); b.gitter(2, 2, func(u: float, v: float): return m + se * (u - 0.5) * 0.045 * (1.0 - v) + Vector3(0, hz * v, 0) + Vector3(sin(w), 0, cos(w)) * 0.008 * v, EZ)
		"kapuze":   # offen vorn, im Nacken in Falten, liegt auf den Schultern
			b.gitter(20, 9, func(u: float, v: float): var w: float = (u - 0.5) * TAU * lerpf(1.0, 0.72 + 0.06 * v, smoothstep(0.24, 0.46, v)) + PI; var hb := v * PI * 0.62; var r := 0.125 + 0.010 * sin(w * 6.0) * smoothstep(0.5, 1.0, v); return Vector3(sin(w) * r * sin(hb + 0.02) * 1.02, 1.725 + cos(hb) * 0.135 - 0.03 * smoothstep(0.8, 1.0, v), cos(w) * r * 1.28 * sin(hb + 0.02) - 0.006 + 0.022 * smoothstep(0.38, 0.5, absf(u - 0.5))), func(u: float, v: float): return Color(0.75 + 0.25 * sin(v * PI), 0, 1.0 if (u < 0.05 or u > 0.95) and v > 0.3 else 0.0, 0))
			b.gitter(24, 5, func(u: float, v: float): var w: float = u * TAU; return Vector3(sin(w) * lerpf(0.105, 0.235, v), lerpf(1.585, 1.435, v * v) - 0.02 * absf(sin(w)) * v, cos(w) * lerpf(0.115, 0.165, v) + 0.012 * sin(w * 9.0) * v), func(_u: float, v: float): return Color(0.7 + 0.3 * v, 0, 1.0 if v > 0.9 else 0.0, 0))
		"tuch": b.gitter(18, 7, func(u: float, v: float): var w: float = u * TAU; var hb := v * PI * 0.56; return Vector3(sin(w) * 0.110 * sin(hb), 1.735 + cos(hb) * 0.098 - 0.035 * maxf(0, -cos(w)) * v, cos(w) * 0.134 * sin(hb) - 0.006 * (1.0 + cos(w) * -1.0)), func(_u: float, v: float): return Color(1, 0, 1.0 if v > 0.85 else 0.0, 0)); b.rohr(Vector3(0, 1.70, -0.135), Vector3(0.03, 1.56, -0.165), 0.022, 0.032, 7, T_, Vector3(0, 0, -0.02), 4)
		"maske":    # Halbmaske über Augen und Nasenrücken, mit Federbusch an der Seite
			for s in [-1.0, 1.0]: b.gitter(8, 5, func(u: float, v: float): var w: float = s * lerpf(0.04, 1.05, u); var y: float = 1.752 - v * 0.052 + 0.016 * u * (1.0 - v); return Vector3(sin(w) * 0.102, y, cos(w) * 0.124 + 0.006), func(u: float, v: float): return Color(1, 0, 1.0 if v < 0.05 or v > 0.95 or u > 0.95 else 0.0, 0.0))
			b.rohr(Vector3(0.0, 1.742, 0.128), Vector3(0.0, 1.700, 0.152), 0.012, 0.014, 6, T_)
			for i in 3: b.rohr(Vector3(0.092, 1.752, 0.070), Vector3(0.115 + 0.030 * i, 1.875 - 0.022 * i, 0.020 - 0.02 * i), 0.012, 0.003, 5, TZ)
		"stroh": b.dreh([[0.002, 1.885], [0.06, 1.88], [0.098, 1.855], [0.112, 1.80], [0.114, 1.785]], 20, T_, 1.0, 1.15); b.dreh([[0.115, 1.785], [0.117, 1.800], [0.114, 1.802]], 20, TZ, 1.0, 1.15); b.dreh([[0.112, 1.787], [0.17, 1.778], [0.235, 1.752], [0.238, 1.747], [0.17, 1.771], [0.110, 1.780]], 24, T_, 1.0, 1.05, Vector3.ZERO, func(w: float, k: int): return 1.0 + 0.02 * sin(w * 7.0) * (1.0 if k in [2, 3] else 0.0))
		"feder": b.dreh([[0.002, 1.880], [0.07, 1.876], [0.108, 1.850], [0.118, 1.80], [0.118, 1.764]], 18, T_, 1.0, 1.18, Vector3(0, 0, -0.004)); b.gitter(20, 3, func(u: float, v: float): var w: float = u * TAU; var r := lerpf(0.117, 0.172, v); return Vector3(sin(w) * r, 1.766 + 0.030 * v * (1.0 - 1.9 * maxf(0.0, cos(w))), cos(w) * r * 1.22), TZ); b.gitter(3, 8, func(u: float, v: float): var br := 0.018 * sin(v * PI * 0.92 + 0.12); return Vector3(0.112 + 0.02 * v, 1.80 + 0.17 * v - 0.05 * v * v, 0.04 - 0.20 * v * v + (u - 0.5) * br * 2.0), Color(1.5, 0, 1, 0))
		"schulter":
			for s in [-1.0, 1.0]: for i in 3: b.gitter(10, 4, func(u: float, v: float): var w: float = (u - 0.5) * 2.6; var hb := 0.25 + v * 1.05; var r := 0.098 - 0.010 * i; return Vector3(s * (0.172 + sin(hb) * r * cos(w) * 0.92 + 0.016 * i), 1.425 + cos(hb) * r * 0.98 - 0.050 * i, sin(w) * r * (0.75 + 0.35 * sin(hb))), func(_u: float, v: float): return EZ if v > 0.95 else Color(0.72 + 0.28 * v, 1, 0, 0))
		"dornen":
			b = null; var a := Bau.new(); for s in [-1.0, 1.0]:
				a.gitter(10, 5, func(u: float, v: float): var w: float = (u - 0.5) * 2.8; var hb := 0.12 + v * 1.35; return Vector3(s * (0.168 + sin(hb) * 0.108 * cos(w)), 1.425 + cos(hb) * 0.108, sin(w) * 0.095 * (0.7 + 0.4 * sin(hb))), func(_u: float, v: float): return EZ if v > 0.95 else E_)
				for i in 3: var g := 0.25 + i * 0.42; var o := Vector3(s * (0.168 + sin(g) * 0.105), 1.425 + cos(g) * 0.105, 0.0); a.rohr(o, o + Vector3(s * sin(g), cos(g), 0) * (0.085 - 0.012 * i), 0.016, 0.001, 6, EZ, Vector3.ZERO, 2)
			_netz[n] = a.fertig(); return _netz[n]
		"fell": b.gitter(30, 8, func(u: float, v: float): var w: float = u * TAU; var q: float = v * TAU; var z := absf(sin(w * 23.0 + v * 9.0)) * 0.016 + absf(sin(w * 41.0)) * 0.009; var r := 0.040 + z; return Vector3(sin(w) * (0.150 + r * cos(q) * 1.35), 1.500 + r * sin(q) - 0.022 * absf(sin(w)) - 0.03 * maxf(0.0, cos(w)), cos(w) * (0.128 + r * cos(q) * 1.1) - 0.022), func(u: float, v: float): return Color(0.55 + 0.45 * absf(sin(u * TAU * 23.0 + v * 9.0)), 0, 0.0, 0))
		_:          # Umhänge: lang, kurz, halb (nur links), zerfetzt
			var unten: float = {"u_lang": 0.24, "u_kurz": 0.82, "u_halb": 0.62, "u_fetzen": 0.20}[n]; var halb := n == "u_halb"
			b.gitter(22, 13, func(u: float, v: float):
				var w: float = lerpf(-1.92, 1.92, u) if not halb else lerpf(-0.25, 2.35, u); var y: float = lerpf(1.525, unten, v); var o := smoothstep(0.0, 0.13, v); var x := lerpf(0.125, 0.262, o) + 0.045 * v; var z := lerpf(0.115, 0.192, o) + 0.075 * v; var fa: float = sin(w * 8.0 + 0.6 * sin(v * 3.0)) * 0.026 * smoothstep(0.1, 0.8, v); var sch := smoothstep(0.16, 0.45, v); w *= lerpf(1.0, 0.74, sch) if not halb else 1.0
				return Vector3(sin(w) * (x + fa), y - 0.045 * absf(sin(w)) * o * (1.0 - v), -cos(w) * (z + fa) - 0.012),
				func(u: float, v: float): var w: float = lerpf(-1.92, 1.92, u); return Color(0.80 + 0.20 * sin(w * 8.0 + 0.6 * sin(v * 3.0)) * smoothstep(0.1, 0.6, v), 0, 1.0 if v > 0.955 or u < 0.03 or u > 0.97 else 0.0, 0.0 if n != "u_fetzen" and n != "u_lang" else 1.0))
			b.dreh([[0.0, 0.008], [0.017, 0.005], [0.020, -0.002]], 9, EZ, 1.0, 1.0, Vector3(0.10, 1.482, 0.098)) if not halb else b.dreh([[0.0, 0.01], [0.024, 0.006], [0.027, -0.002]], 9, EZ, 1.0, 1.0, Vector3(0.12, 1.485, 0.085))
	_netz[n] = b.fertig(); return _netz[n]

# Wams: der Rumpf der Figur selbst, ein Stück nach außen gesetzt; so sitzt es in jeder Bewegung
static func _wams(f: Figur, ton: Color, rand: Color, sch: float) -> void:
	var ha: MeshInstance3D = null; for m in f.netze: if m.name == "Haut": ha = m
	if ha == null: return
	var key := "wams" + ha.mesh.resource_path + str(ha.mesh.get_instance_id())
	if not _netz.has(key):
		var a: Array = ha.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var ni := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var ok := true; for q in 3: var o := v[ix[t + q]]; ok = ok and o.y > 0.76 and o.y < 1.54 and absf(o.x) < (0.27 if o.y > 1.25 else 0.205)
			if ok: ni.append_array([ix[t], ix[t + 1], ix[t + 2]])
		var uv := PackedVector2Array(); var co := PackedColorArray(); uv.resize(v.size()); co.resize(v.size())
		for i in v.size():
			var o := v[i]; var gurt := absf(o.y - 1.02) < 0.028; uv[i] = Vector2(atan2(o.x, o.z) / TAU, (1.475 - o.y) / 0.9); co[i] = Color(0.8 + 0.2 * absf(n[i].z), 0, clampf(absf(o.x) / 0.3, 0.0, 1.0), 0); v[i] = o + n[i] * (0.013 if not gurt else 0.019)
		var b := []; b.resize(Mesh.ARRAY_MAX); b[Mesh.ARRAY_VERTEX] = v; b[Mesh.ARRAY_NORMAL] = n; b[Mesh.ARRAY_TEX_UV] = uv; b[Mesh.ARRAY_COLOR] = co; b[Mesh.ARRAY_BONES] = a[Mesh.ARRAY_BONES]; b[Mesh.ARRAY_WEIGHTS] = a[Mesh.ARRAY_WEIGHTS]; b[Mesh.ARRAY_INDEX] = ni
		var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size() == v.size() * 8 else 0); _netz[key] = am
	var m := MeshInstance3D.new(); m.mesh = _netz[key]; m.skin = ha.skin; m.material_override = _m(); ha.get_parent().add_child(m); m.skeleton = ha.skeleton; m.transform = ha.transform; m.extra_cull_margin = 1.5; m.visibility_range_end = 90.0; f.netze.append(m)
	m.set_instance_shader_parameter("ton", Color(ton.r, ton.g, ton.b, sch)); m.set_instance_shader_parameter("rand", Color(rand.r, rand.g, rand.b, -1)); m.set_instance_shader_parameter("zug", Color(0, 0, 0, 0))

# ── Anziehen ──
const NACKT := ["menschen/m_gauner4", "menschen/m_bauer3", "menschen/m_bauer2"]
# Gesichter: der Kopf ist ein eigenes Netz am selben Skelett, also lassen sich Kopf und Kleidung frei mischen
const GESICHT := ["m_bauer1", "m_bauer2", "m_bauer3", "m_bauer4", "m_bauer5", "m_bauer6", "m_bauer7", "m_alter", "m_wache1", "m_gauner3"]
static var _koepfe := {}
static func gesicht(f: Figur, modell: String) -> void:
	if f.kopf == null or modell.ends_with("m_gauner1") or modell.ends_with("m_schmied"): return
	var q: String = GESICHT[randi() % GESICHT.size()]
	if not _koepfe.has(q): var o := Figur.neu("menschen/" + q); _koepfe[q] = [o.kopf.mesh, o.kopf.skin, o.kopf.transform]; o.free()
	f.kopf.mesh = _koepfe[q][0]; f.kopf.skin = _koepfe[q][1]; f.kopf.transform = _koepfe[q][2]
# Eingebauten Helm abnehmen
static func barhaupt(f: Figur) -> void:
	for m in f.netze:
		if m.name != "Haut": continue
		var key := "bar" + str(m.mesh.get_instance_id())
		if not _netz.has(key):
			var a: ArrayMesh = m.mesh.duplicate(); for i in range(a.get_surface_count() - 1, -1, -1): if str(a.surface_get_material(i).resource_name).begins_with("T_props_helmet"): a.surface_remove(i)
			_netz[key] = a
		m.mesh = _netz[key]
const KOPF := ["maske", "nasal", "kessel", "topf", "hoerner", "becken", "krone", "kapuze", "tuch", "stroh", "feder"]
static func gib(f: Figur, n: String, ton: Color, rand: Color, rost := 0.0, fetzen := 0.0) -> MeshInstance3D:
	var sk := f.sk; var men := f.mensch; var kn: String = ("head" if men else "b4") if n in KOPF else ("chest" if men else "b2"); var i := sk.find_bone(kn); if i < 0: return null
	var b := BoneAttachment3D.new(); b.bone_name = kn; sk.add_child(b); var m := MeshInstance3D.new(); m.mesh = netz(n); m.material_override = _m(); b.add_child(m); m.transform = sk.get_bone_global_rest(i).affine_inverse()
	if not men and n in KOPF: m.transform *= Transform3D(Basis.from_scale(Vector3.ONE * 0.93), Vector3(0, 0.122, -0.006))
	m.set_instance_shader_parameter("ton", Color(ton.r, ton.g, ton.b, rost)); m.set_instance_shader_parameter("rand", Color(rand.r, rand.g, rand.b, fetzen)); m.extra_cull_margin = 0.6; m.set_meta("halter", b); f.netze.append(m)
	m.visibility_range_end = 75.0 if n.begins_with("u_") else 42.0
	if n in ["kapuze", "tuch", "schulter", "fell", "dornen", "maske"] and men: b.set_meta("fest", true)
	if n.begins_with("u_"): m.set_instance_shader_parameter("zug", Color(0, 0, 0, 1)); f.tuch = m; b.set_meta("fest", true)
	return m
# Glühende Augen: Farbe je Gegend, dazu ein weicher Schein, der auch im Nebel zu sehen ist
static var _glut := {}
static func augen(f: Figur, c: Color, u, gr := 1.0) -> void:
	var key := c.to_html()
	if not _glut.has(key):
		var a := StandardMaterial3D.new(); a.albedo_color = c; a.emission_enabled = true; a.emission = c; a.emission_energy_multiplier = 1.2; a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var q := QuadMesh.new(); q.size = Vector2(0.19, 0.19); var s := StandardMaterial3D.new(); s.shading_mode = 0; s.blend_mode = 1; s.transparency = 1; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.billboard_keep_scale = true; s.albedo_texture = u._punkt(); s.albedo_color = Color(c.r, c.g, c.b, 0.9); q.material = s; _glut[key] = [a, q]
	for m in f.netze: if m.mesh: for i in m.mesh.get_surface_count(): var q = m.mesh.surface_get_material(i); if q is BaseMaterial3D and q.resource_name == "M_glut": m.set_surface_override_material(i, _glut[key][0])
	var i := f.sk.find_bone("b4"); if i < 0: return
	var b := BoneAttachment3D.new(); b.bone_name = "b4"; b.set_meta("augen", true); f.sk.add_child(b)
	for s in [-1.0, 1.0]: var m := MeshInstance3D.new(); m.mesh = _glut[key][1]; m.cast_shadow = 0; m.layers = 4; m.visibility_range_end = 60.0; b.add_child(m); m.transform = f.sk.get_bone_global_rest(i).affine_inverse() * Transform3D(Basis.from_scale(Vector3.ONE * gr), Vector3(s * 0.030, 1.735, 0.105))

const STAHL := Color(0.62, 0.64, 0.67)
const EISEN := Color(0.34, 0.34, 0.35)
const MESSING := Color(0.72, 0.52, 0.22)
const TUCH := {"E": [Color(0.30, 0.13, 0.09), Color(0.17, 0.22, 0.12), Color(0.28, 0.21, 0.13), Color(0.13, 0.16, 0.22)], "B": [Color(0.42, 0.14, 0.24), Color(0.24, 0.30, 0.14), Color(0.48, 0.33, 0.12), Color(0.25, 0.17, 0.33)], "D": [Color(0.11, 0.11, 0.13), Color(0.16, 0.12, 0.17), Color(0.13, 0.16, 0.15), Color(0.19, 0.15, 0.12)], "S": [Color(0.34, 0.13, 0.05), Color(0.16, 0.13, 0.12), Color(0.29, 0.22, 0.17), Color(0.20, 0.08, 0.07)], "F": [Color(0.36, 0.41, 0.47), Color(0.19, 0.25, 0.35), Color(0.42, 0.39, 0.35), Color(0.24, 0.21, 0.24)]}
const WAPPEN := {"E": [Color(0.14, 0.26, 0.13), MESSING], "B": [Color(0.47, 0.10, 0.20), Color(0.86, 0.72, 0.42)], "D": [Color(0.14, 0.12, 0.20), Color(0.55, 0.56, 0.62)], "S": [Color(0.42, 0.15, 0.04), Color(0.25, 0.22, 0.20)], "F": [Color(0.13, 0.24, 0.42), Color(0.80, 0.84, 0.90)]}
const AUGE := {"E": Color(1.0, 0.36, 0.08), "B": Color(0.55, 1.0, 0.18), "D": Color(0.12, 1.0, 0.62), "S": Color(1.0, 0.16, 0.03), "F": Color(0.25, 0.68, 1.0)}
# Gegner: r ist gesät, damit dieselbe Figur immer gleich aussieht
static func gegner(f: Figur, art: String, modell: String, z: String, stufe: int, elite: bool, boss: bool, u) -> void:
	_m(u.rausch); var t: Array = TUCH.get(z, TUCH.E); var c: Color = t[randi() % 4]; var c2: Color = t[randi() % 4] * 1.5; var r := randf(); var gut := clampf(stufe / 26.0, 0.0, 1.0); var eis := EISEN.lerp(STAHL, gut); var rost := (1.0 - gut) * 0.7
	if modell.begins_with("alt/skelett"):
		var a: Color = Color(0.72, 0.20, 1.0) if elite else Color(1.0, 0.10, 0.05) if boss else AUGE.get(z, AUGE.D); augen(f, a, u, 1.7 if boss or elite else 1.0)
		if elite or boss: gib(f, "krone" if r < 0.5 else "hoerner", EISEN, MESSING, 0.35); gib(f, "u_lang", c, MESSING, 0.5, 0.65); gib(f, "dornen", EISEN, MESSING, 0.4)
		else:
			if r < 0.55: gib(f, ["nasal", "kessel", "hoerner", "topf"][randi() % 4], EISEN, EISEN * 1.3, 0.85)
			elif r < 0.72: gib(f, "kapuze", c, c2, 0.8)
			if randf() < 0.55: gib(f, "u_fetzen", c, c2, 0.8, 1.0)
			if randf() < 0.30: gib(f, "schulter", EISEN, EISEN * 1.3, 0.9)
		return
	if art == "gauner" or art == "brand":
		gesicht(f, modell); var alt := modell.ends_with("gauner1") or modell.ends_with("gauner2"); var frei := not alt or elite or randf() < 0.7; if alt and frei: barhaupt(f)
		if modell in NACKT: _wams(f, c * 0.9 + Color(0.06, 0.04, 0.02), eis if gut > 0.5 else c2 * 0.7, 0.5)
		if elite: gib(f, "u_lang", Color(0.40, 0.07, 0.06), MESSING, 0.2, 0.35); gib(f, "dornen", eis, MESSING, 0.2); gib(f, "hoerner", eis, MESSING, 0.2); return
		if art == "brand": gib(f, "kapuze", Color(0.30, 0.09, 0.04), Color(0.85, 0.36, 0.08), 0.5); gib(f, "u_fetzen", Color(0.22, 0.07, 0.04), Color(0.7, 0.3, 0.08), 0.8, 0.8); return
		var ku: String = ["kapuze", "kapuze", "nasal", "kessel", "tuch", "tuch", "becken", "hoerner", ""][randi() % 9] if frei else "alt"
		if ku in ["kapuze", "tuch"]: gib(f, ku, c, c2, 0.4)
		elif ku != "" and ku != "alt": gib(f, ku, eis, eis * 1.3, rost)
		var q := randf()
		if q < 0.26: gib(f, "u_kurz", c, c2, 0.5)
		elif q < 0.50: gib(f, "u_halb", c, c2, 0.4)
		elif q < 0.72: gib(f, "u_fetzen", c, c2, 0.8, 0.8)
		if randf() < 0.5:
			if randf() < 0.6: gib(f, "schulter", eis, eis * 1.3, rost)
			elif ku != "kapuze": gib(f, "fell", Color(0.25, 0.18, 0.12), c2)
		return
	if art == "jaeger": gesicht(f, modell); barhaupt(f)
	match art:
		"jaeger": gib(f, "u_lang", c * 0.8, c2, 0.3, 0.3); gib(f, ["kapuze", "feder", "nasal"][randi() % 3], c * 0.7, c2, 0.2); gib(f, "schulter", eis, MESSING, 0.1)
		"einauge": gib(f, "u_lang", Color(0.34, 0.06, 0.05), MESSING, 0.3, 0.4); gib(f, "fell", Color(0.22, 0.15, 0.10), c2)
		"hagen": gib(f, "u_fetzen", Color(0.42, 0.04, 0.04), c2, 0.4, 0.7); gib(f, "hoerner", EISEN, Color(0.75, 0.68, 0.52), 0.4); gib(f, "dornen", EISEN, STAHL, 0.3)
		"grimbold": gib(f, "tuch", Color(0.75, 0.70, 0.60), Color(0.5, 0.2, 0.1)); gib(f, "schulter", MESSING * 0.7, MESSING, 0.2)
		"gaertnerin": gib(f, "u_lang", Color(0.12, 0.28, 0.10), Color(0.85, 0.35, 0.55), 0.3, 0.4); gib(f, "stroh", Color(0.55, 0.50, 0.24), Color(0.30, 0.50, 0.20))
		"leerseite": gib(f, "u_lang", Color(0.24, 0.18, 0.30), Color(0.85, 0.80, 0.62), 0.1, 0.2); gib(f, "kapuze", Color(0.20, 0.15, 0.26), Color(0.85, 0.80, 0.62))
		"kerkermeister": gib(f, "topf", EISEN, MESSING, 0.5); gib(f, "dornen", EISEN, EISEN * 1.4, 0.5)
		"schmelzer": gib(f, "becken", EISEN, Color(0.9, 0.35, 0.1), 0.6); gib(f, "schulter", EISEN, Color(0.9, 0.35, 0.1), 0.5)
		"mundschenk": gib(f, "u_lang", Color(0.16, 0.28, 0.46), Color(0.85, 0.90, 0.98), 0.0, 0.1); gib(f, "krone", STAHL, Color(0.75, 0.85, 1.0)); gib(f, "fell", Color(0.80, 0.83, 0.88), c2)
# Bewohner: nach Kennung gewürfelt, also bei jedem Besuch gleich
static func bewohner(f: Figur, m: String, id: String, z: String, wache: bool, u) -> void:
	_m(u.rausch); var x := RandomNumberGenerator.new(); x.seed = hash(id + "tracht"); var t: Array = TUCH.get(z, TUCH.E); var c: Color = t[x.randi() % 4] * 1.25; var c2: Color = t[x.randi() % 4] * 1.5; var r := x.randf()
	if wache:
		var w: Array = WAPPEN.get(z, WAPPEN.E); gib(f, "u_lang" if r < 0.5 else "u_halb" if r < 0.8 else "u_kurz", w[0], w[1], 0.15)
		if r < 0.6: gib(f, "schulter", STAHL, w[1])
		if m in ["m_ritter", "m_hauptmann"] and x.randf() < 0.5: gib(f, "topf", STAHL, w[1])
		return
	if m.begins_with("k_"):
		if r < 0.25: gib(f, "kapuze", c, c2)
		return
	if m in ["m_adel", "m_priester", "m_ritter", "m_hauptmann"]:
		gib(f, "u_lang" if r < 0.6 else "u_halb", c, MESSING)
		if m == "m_adel" and r < 0.4: gib(f, "fell", Color(0.62, 0.58, 0.52), c2)
		return
	if m.begins_with("f_"):
		if r < 0.18: gib(f, "u_kurz", c, c2, 0.2)
		elif r < 0.30: gib(f, "u_lang", c, c2, 0.3)
		elif r < 0.42: gib(f, "stroh", Color(0.72, 0.58, 0.30), c2)
		elif r < 0.52 and z == "F": gib(f, "fell", Color(0.45, 0.40, 0.35), c2)
		return
	if "menschen/" + m in NACKT: _wams(f, c, c2 * 0.8, 0.3)
	if m == "m_bauer6":
		if r < 0.4: gib(f, "u_kurz", c, c2, 0.3)
		return
	if r < 0.16: gib(f, "stroh", Color(0.72, 0.58, 0.30), c2)
	elif r < 0.30: gib(f, "feder", c, c2)
	elif r < 0.42: gib(f, "tuch", c, c2)
	elif r < 0.54: gib(f, "kapuze", c, c2, 0.2)
	var q := x.randf()
	if q < 0.14: gib(f, "u_kurz", c, c2, 0.3)
	elif q < 0.24: gib(f, "u_halb", c, c2, 0.2)
	elif q < 0.30 or z == "F" and q < 0.65: gib(f, "fell", Color(0.30, 0.23, 0.17), c2)
# Im Ladebildschirm: alle Netze bauen und je einen Vertreter zeichnen lassen
static func vorwaermen(eltern: Node3D, u) -> Array[Node3D]:
	_m(u.rausch); var o: Array[Node3D] = []
	for i in (KOPF + ["schulter", "dornen", "fell", "u_lang", "u_kurz", "u_halb", "u_fetzen"]).size(): var n: String = (KOPF + ["schulter", "dornen", "fell", "u_lang", "u_kurz", "u_halb", "u_fetzen"])[i]; var m := MeshInstance3D.new(); m.mesh = netz(n); m.material_override = _mat; m.set_instance_shader_parameter("ton", Color(0.5, 0.5, 0.5, 0.3)); eltern.add_child(m); m.position = Vector3(i * 0.3 - 2.4, -1.0, -5); o.append(m)
	for q in GESICHT: if not _koepfe.has(q): var f := Figur.neu("menschen/" + q); _koepfe[q] = [f.kopf.mesh, f.kopf.skin, f.kopf.transform]; f.free()
	for q in ["menschen/m_gauner1", "menschen/m_gauner2", "menschen/m_hauptmann"]: var f := Figur.neu(q); barhaupt(f); f.free()
	for q in NACKT: var f := Figur.neu(q); eltern.add_child(f); f.position = Vector3(0, -1, -5); _wams(f, Color.BROWN, Color.BLACK, 0.3); o.append(f)
	var s := Figur.neu("alt/skelett"); eltern.add_child(s); s.position = Vector3(1, -1, -5); for z in AUGE: augen(s, AUGE[z], u)
	o.append(s); return o
