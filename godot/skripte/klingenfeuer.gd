class_name Klingenfeuer
# Flammen, die eine Klinge umhüllen: Schläuche, die dem Umriss der Waffe Scheibe für Scheibe folgen
const N := 18                # Scheiben entlang der Klinge
const R := 12                # Ecken je Ring
const SCHALEN := [0.004, 0.012, 0.024]   # Abstand zur Klinge in Metern
const AB := {"axt": 0.62, "grossaxt": 0.62, "hammer": 0.58, "speer": 0.76, "stab": 0.76}   # ab hier brennt der Kopf, sonst die ganze Klinge
static var _fertig := {}
# achse: 1 = y, 2 = z zeigt zur Spitze; ab = Anteil der Länge, der frei bleibt
static func mesh(m: Mesh, achse: int, ab: float) -> ArrayMesh:
	var k := [m, achse, ab]; if _fertig.has(k): return _fertig[k]
	var f := m.get_faces(); var a := 0; var b := 1; if achse == 1: b = 2
	var u := m.get_aabb(); var l0: float = u.position[achse] + u.size[achse] * ab; var l1: float = u.end[achse]; var gr := []
	for i in N + 1: gr.append([1e9, -1e9, 1e9, -1e9])
	for d in range(0, f.size(), 3):
		for e in 3:
			var p := f[d + e]; var q := f[d + (e + 1) % 3]; if p[achse] > q[achse]: var x := p; p = q; q = x
			var h: float = q[achse] - p[achse]
			for i in range(maxi(0, ceili((p[achse] - l0) / (l1 - l0) * N - 0.5)), mini(N, floori((q[achse] - l0) / (l1 - l0) * N + 0.5)) + 1):
				var v := p.lerp(q, clampf((lerpf(l0, l1, float(i) / N) - p[achse]) / h, 0.0, 1.0)) if h > 0.00001 else p; var g: Array = gr[i]
				g[0] = minf(g[0], v[a]); g[1] = maxf(g[1], v[a]); g[2] = minf(g[2], v[b]); g[3] = maxf(g[3], v[b])
	for i in range(1, N + 1): if gr[i][0] > gr[i][1]: gr[i] = gr[i - 1].duplicate()
	for i in range(N - 1, -1, -1): if gr[i][0] > gr[i][1]: gr[i] = gr[i + 1].duplicate()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := 0
	for s in SCHALEN.size():
		for i in N + 1:
			var g: Array = gr[i]; var t := float(i) / N; var rund := sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, t - 0.9) / 0.1, 2.0))) * 0.85 + 0.15
			for j in R + 1:
				var w := TAU * j / R; var n := Vector3.ZERO; n[a] = cos(w); n[b] = sin(w); var v := Vector3.ZERO
				# bauchige Ellipse um den Querschnitt, damit auch die Schneide bedeckt ist
				v[a] = (g[0] + g[1]) * 0.5 + signf(n[a]) * pow(absf(n[a]), 0.7) * ((g[1] - g[0]) * 0.5 + SCHALEN[s]) * (rund if i > N * 0.9 else 1.0)
				v[b] = (g[2] + g[3]) * 0.5 + signf(n[b]) * pow(absf(n[b]), 0.7) * ((g[3] - g[2]) * 0.5 + SCHALEN[s]) * (rund if i > N * 0.9 else 1.0)
				v[achse] = lerpf(l0, l1 + SCHALEN[s], t); st.set_uv(Vector2(float(j) / R, t)); st.set_color(Color(float(s) / (SCHALEN.size() - 1), 0, 0)); st.set_normal(n); st.add_vertex(v)
		for i in N: for j in R:
			var c := o + i * (R + 1) + j; for x in [c, c + 1, c + R + 1, c + 1, c + R + 2, c + R + 1]: st.add_index(x)
		o += (N + 1) * (R + 1)
	_fertig[k] = st.commit(); return _fertig[k]
# Säbel des Helden: Das Netz steckt in der Haut des Skeletts, der Schlauch hängt an der Hand
static func saebel(fig: Figur, klinge: MeshInstance3D, mat: Material) -> Node3D:
	var b := BoneAttachment3D.new(); b.bone_name = "b7"; fig.sk.add_child(b); var m := _netz(mesh(klinge.mesh, 2, 0.05), mat); var i := fig.sk.find_bone("b7"); var h := klinge.skin; m.transform = fig.sk.get_bone_global_rest(i).affine_inverse()
	if h: for k in h.get_bind_count(): if h.get_bind_name(k) == "b7" or h.get_bind_bone(k) == i: m.transform = h.get_bind_pose(k)
	b.add_child(m); return m
static func waffe(w: MeshInstance3D, typ: String, mat: Material) -> void: w.add_child(_netz(mesh(w.mesh, 1, AB.get(typ, 0.24)), mat))
static func _netz(x: Mesh, mat: Material) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = x; m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 0.2; return m
