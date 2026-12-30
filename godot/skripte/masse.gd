class_name Masse
# Gibt Bruchstücken Körper: offene Schalen bekommen Wandstärke, Schnittkanten eine raue Bruchfläche und jeder Stoff seinen Kern.
# Kern: 12 gespaltenes Holz 13 gebrochener Stein 14 Mauerkern 15 Lehm mit Stroh (tools/bruchstoffe.py)
# Bildnummern wie in tools/blender/stoffe.py: 0 balken 1 putz 2 reet 3 stein 4 bretter 5 schindel 6 glas 7 leinen 8 ziegel 9 schiefer 10 quader 11 altes Holz
# Bild -> [Stärke in m, Bild des Kerns, Tönung des Kerns, Rauheit der Kante in m]
const KERN := {0: [0.14, 12, Color(0.92, 0.84, 0.74), 0.06], 1: [0.24, 15, Color(1.0, 0.96, 0.90), 0.09], 2: [0.30, 2, Color(0.72, 0.67, 0.55), 0.12], 3: [0.42, 14, Color(0.96, 0.92, 0.86), 0.15], 4: [0.07, 12, Color(1.0, 0.94, 0.86), 0.07], 5: [0.11, 12, Color(1.0, 0.86, 0.72), 0.07], 7: [0.0, 7, Color.WHITE, 0.0], 6: [0.03, 6, Color(0.6, 0.7, 0.7), 0.01], 8: [0.13, 8, Color(0.95, 0.70, 0.55), 0.07], 9: [0.14, 13, Color(0.72, 0.76, 0.84), 0.07], 10: [0.42, 14, Color(0.96, 0.94, 0.90), 0.14], 11: [0.13, 12, Color(0.74, 0.68, 0.62), 0.07]}
# Dinge ohne Bildnummer: [Stärke als Anteil der Größe, Bild des Kerns, Tönung, Rauheit]
const DINGE := {"holz": [0.05, 12, Color(1.0, 0.95, 0.88), 0.045], "stein": [0.22, 13, Color(0.96, 0.93, 0.88), 0.05], "ton": [0.035, 1, Color(0.78, 0.44, 0.28), 0.012], "knochen": [0.05, 1, Color(0.95, 0.90, 0.78), 0.01], "stroh": [0.20, 2, Color(1.0, 0.86, 0.55), 0.05], "sack": [0.09, 7, Color(0.80, 0.68, 0.50), 0.02], "metall": [0.04, 3, Color(0.35, 0.34, 0.34), 0.01]}

static func _ort(p: Vector3) -> Vector3i: return Vector3i((p * 256.0).round())
# Zusammenhängende Schalen finden: je Dreieck [Nummer der Schale], je Schale ob offen und wie groß
static func schalen(V: PackedVector3Array, I: PackedInt32Array) -> Dictionary:
	var nr := {}; var id := PackedInt32Array(); id.resize(I.size()); var el := PackedInt32Array()
	for i in I.size(): var k := _ort(V[I[i]]); if not nr.has(k): nr[k] = nr.size(); el.append(nr.size() - 1)
	for i in I.size(): id[i] = nr[_ort(V[I[i]])]
	var wurzel := func(a: int) -> int:
		while el[a] != a: el[a] = el[el[a]]; a = el[a]
		return a
	var ka := {}
	for i in range(0, id.size(), 3):
		var a: int = wurzel.call(id[i]); for q in 2: var b: int = wurzel.call(id[i + 1 + q]); if a != b: el[b] = a
		for q in 3: var x := mini(id[i + q], id[i + (q + 1) % 3]); var y := maxi(id[i + q], id[i + (q + 1) % 3]); var k := Vector2i(x, y); ka[k] = ka.get(k, 0) + 1
	var offen := {}; for k in ka: if ka[k] == 1: offen[wurzel.call(k.x)] = true
	var von := PackedInt32Array(); var box := {}
	for i in range(0, id.size(), 3):
		var w: int = wurzel.call(id[i]); von.append(w)
		for q in 3: var p := V[I[i + q]]; box[w] = (box[w] as AABB).expand(p) if box.has(w) else AABB(p, Vector3.ZERO)
	return {"von": von, "offen": offen, "box": box}

# Kern eines Stücks. tris: [[Ecke, Ecke, Ecke], Schale, offen, Bild oder -1]; Ecke = [Ort, Normale, Tangente, UV, Farbe, UV2]
static func kern(tris: Array, s: float, art: String, gross: float) -> Array:
	var aus := []; var je := {}
	for t in tris: var k := Vector2i(t[1], t[3]); (je.get_or_add(k, []) as Array).append(t)
	for k in je:
		var l: Array = je[k]; var offen: bool = l[0][2]; var o: Array = KERN.get(k.y, KERN[3]) if k.y >= 0 else [clampf(DINGE[art][0] * gross * s, 0.02, 0.30), DINGE[art][1], DINGE[art][2], DINGE[art][3]]
		var d: float = o[0] / s; var rau: float = o[3] / s; if d <= 0.0: continue
		var su := Vector3.ZERO; var fl := 0.0; var no := {}; var ka := {}; var mi := Vector3.ZERO; var bild: float = o[1]; var farbe := Color(o[2].r * 0.62, o[2].g * 0.62, o[2].b * 0.62, 0.80)
		for t in l:
			var a: Vector3 = t[0][0][0]; var b: Vector3 = t[0][1][0]; var c: Vector3 = t[0][2][0]; var n := (b - a).cross(c - a); if n.dot(t[0][0][1]) < 0.0: n = -n
			su += n; fl += n.length()
			for q in 3: var e := _ort(t[0][q][0]); no[e] = no.get(e, Vector3.ZERO) + n
			for q in 3:
				var x := _ort(t[0][q][0]); var y := _ort(t[0][(q + 1) % 3][0])
				if ka.has([y, x]): ka[[y, x]] = null
				elif ka.has([x, y]): ka[[x, y]] = null
				else: ka[[x, y]] = [t[0][q][0], t[0][(q + 1) % 3][0], t[0][(q + 2) % 3][0]]
		var rand := []; for e in ka.values(): if e != null: rand.append(e); mi += e[0] + e[1]
		if rand.is_empty(): continue
		mi /= rand.size() * 2.0; if su.length() > fl * 0.45: offen = true      # nur ein Blatt einer dicken Platte: wie eine Schale behandeln
		for e in no: no[e] = no[e].normalized()
		var ecke := func(p: Vector3, n: Vector3, u: Vector2) -> Array: return [p, n, Plane(1, 0, 0, 1), u, farbe, Vector2(bild, 0)]
		var drei := func(a: Vector3, b: Vector3, c: Vector3, aussen: Vector3) -> void:
			var n := (b - a).cross(c - a); if n.length_squared() < 1e-12: return
			n = n.normalized(); if n.dot(aussen) < 0.0: n = -n
			var ux := (Vector3.UP if absf(n.y) < 0.8 else Vector3.RIGHT).cross(n).normalized(); var uy := n.cross(ux); var ts := []
			for p in [a, b, c]: ts.append(ecke.call(p, n, Vector2(p.dot(ux), -p.dot(uy)) * s * 0.5))
			for e in ts: e[2] = Plane(ux.x, ux.y, ux.z, 1.0)
			if (b - a).cross(c - a).dot(n) > 0.0: ts = [ts[0], ts[2], ts[1]]      # Godot zählt Vorderseiten im Uhrzeigersinn
			aus.append(ts)
		if offen:
			# Rückseite um die Wandstärke nach innen, uneben
			var tief := func(p: Vector3) -> Vector3: var e := _ort(p); var r := float(absi(hash(e)) % 1000) / 1000.0; return p - no[e] * d * (0.80 + 0.35 * r)
			for t in l: var a: Vector3 = t[0][0][0]; var b: Vector3 = t[0][1][0]; var c: Vector3 = t[0][2][0]; drei.call(tief.call(a), tief.call(b), tief.call(c), -no[_ort(a)])
			for e in rand:
				var a: Vector3 = e[0]; var b: Vector3 = e[1]; var na: Vector3 = no[_ort(a)]; var weg := (b - a).cross(na).normalized(); if weg.dot(e[2] - a) > 0.0: weg = -weg
				# drei Reihen: Außenkante, ausgebrochene Mitte, Innenkante
				var ha := float(absi(hash(_ort(a) * 7)) % 1000) / 1000.0; var hb := float(absi(hash(_ort(b) * 7)) % 1000) / 1000.0; var m := (a + b) * 0.5; var hm := float(absi(hash(_ort(m) * 3)) % 1000) / 1000.0
				var a1 := a - na * d * 0.45 + weg * rau * (ha * 1.7 - 0.3); var b1 := b - na * d * 0.45 + weg * rau * (hb * 1.7 - 0.3); var m1 := m - na * d * (0.35 + 0.25 * hb) + weg * rau * (hm * 2.4 - 0.3); var a2: Vector3 = tief.call(a); var b2: Vector3 = tief.call(b)
				for q in [[a, m, a1], [m, m1, a1], [m, b, m1], [b, b1, m1], [a1, m1, a2], [m1, b2, a2], [m1, b1, b2]]: drei.call(q[0], q[1], q[2], weg)
		else:
			# geschlossene Körper: die Schnittöffnung bekommt eine unebene Fläche
			var zi := mi + Vector3(sin(mi.x * 91.0), sin(mi.y * 57.0), sin(mi.z * 73.0)) * rau
			for e in rand: var w: Vector3 = (e[0] + e[1]) * 0.5 - e[2]; drei.call(e[0], e[1], zi, w)
	return aus

# ── Brocken und Splitter, die nach dem Bruch liegen bleiben ──
static var _klein := {}
static func brocken(art: String, i: int) -> ArrayMesh:
	var k := art + str(i); if _klein.has(k): return _klein[k]
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var o: Array = {"stein": [13, Color(0.92, 0.88, 0.82)], "lehm": [15, Color(1.0, 0.95, 0.88)], "holz": [12, Color(1.0, 0.92, 0.82)], "stroh": [2, Color(0.84, 0.77, 0.60)], "ziegel": [8, Color(0.95, 0.72, 0.58)]}[art]
	var g: Vector3 = {"holz": Vector3(0.5, 0.05, 0.09), "stroh": Vector3(0.4, 0.05, 0.22), "ziegel": Vector3(0.12, 0.025, 0.16)}.get(art, Vector3(0.17, 0.12, 0.15)); var p := []
	for z in [-1, 1]: for y in [-1, 1]: for x in [-1, 1]: p.append(Vector3(x * r.randf_range(0.55, 1.0), y * r.randf_range(0.55, 1.0), z * r.randf_range(0.55, 1.0)) * g)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		var m: Vector3 = (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) * 0.25 * r.randf_range(1.0, 1.35)
		for q in 4:
			var a: Vector3 = p[f[q]]; var b: Vector3 = p[f[(q + 1) % 4]]; var n := (b - a).cross(m - a).normalized(); if n.dot(m) < 0.0: n = -n
			var ec := [a, b, m] if (b - a).cross(m - a).dot(n) < 0.0 else [a, m, b]; var ux := (Vector3.UP if absf(n.y) < 0.8 else Vector3.RIGHT).cross(n).normalized()
			for e in ec: st.set_normal(n); st.set_tangent(Plane(ux.x, ux.y, ux.z, 1)); st.set_uv(Vector2(e.dot(ux), e.dot(n.cross(ux))) * 0.8 + Vector2(i, i) * 0.23); st.set_uv2(Vector2(o[0], 0)); st.set_color(Color(o[1].r * 0.62, o[1].g * 0.62, o[1].b * 0.62, 0.95)); st.add_vertex(e)
	var am := st.commit(); am.surface_set_material(0, Bauwerk.kern()); _klein[k] = am; return am

# Liegen gebliebener Schutt als ein Zeichenaufruf je Sorte: Orte rings um das Haus, auf dem Boden, dicht am Haus dichter
static func schutt(eltern: Node3D, wo: Transform3D, g: Vector3, arten: Array, menge: int, saat: int, boden: Callable) -> void:
	var r := RandomNumberGenerator.new(); r.seed = saat
	for a in arten.size() * 2:
		var art: String = arten[a / 2]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = brocken(art, a % 2); mm.instance_count = menge / (arten.size() * 2)
		for i in mm.instance_count:
			var w := r.randf() * TAU; var e := pow(r.randf(), 0.7) * 1.25; var p := wo.origin + Basis(Vector3.UP, wo.basis.get_euler().y) * Vector3(cos(w) * e * g.x * 0.5, 0, sin(w) * e * g.z * 0.5); var k := r.randf_range(0.45, 1.7) * (1.0 if e < 0.9 else 0.65)
			p.y = boden.call(p.x, p.z) + 0.05 * k; mm.set_instance_transform(i, Transform3D(Basis(Vector3(r.randf_range(-0.35, 0.35), 1, r.randf_range(-0.35, 0.35)).normalized(), r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.4, 0.4)) * Basis().scaled(Vector3(k, k * r.randf_range(0.8, 1.3), k)), p))
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.visibility_range_end = 70.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; eltern.add_child(n)
# Dielenboden, der sichtbar wird, wenn eine Wand fehlt
static func dielen(gx: float, gz: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_normal(Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.set_uv(Vector2(e[0] * gx, e[1] * gz) * 0.5); st.set_uv2(Vector2(4, 0)); st.set_color(Color(0.36, 0.30, 0.25, 0.55)); st.add_vertex(Vector3(e[0] * gx, 0, e[1] * gz))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.mesh.surface_set_material(0, Bauwerk.kern()); m.visibility_range_end = 70.0; return m
# Fliegende Brocken: ein kleiner Vorrat, der reihum benutzt wird
static var _wurf := {}
static func wirf(h: Node, p: Vector3, art: String, kraft: float) -> void:
	var l: Array = _wurf.get(art, []); l = l.filter(func(c): return is_instance_valid(c)); _wurf[art] = l; var c: CPUParticles3D
	if l.size() < 3:
		c = CPUParticles3D.new(); c.mesh = brocken(art, l.size()); c.amount = 16; c.lifetime = 1.5; c.one_shot = true; c.explosiveness = 0.97; c.direction = Vector3.UP; c.spread = 70.0; c.gravity = Vector3(0, -9.8, 0); c.angular_velocity_min = -500.0; c.angular_velocity_max = 500.0; c.angle_min = 0.0; c.angle_max = 360.0; c.scale_amount_min = 0.25; c.scale_amount_max = 1.1; c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.4; c.particle_flag_rotate_y = false; h.add_child(c)
	else: c = l.pop_front()
	l.append(c); c.initial_velocity_min = 1.0 + kraft; c.initial_velocity_max = 2.5 + kraft * 2.0; c.position = p; c.restart()
