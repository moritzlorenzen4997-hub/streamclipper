class_name Sperre
# Hindernisse aus der sichtbaren Form: Umriss eines Netzes in Körperhöhe, in wenige Kästen zerlegt.
# Gilt für alles, was zur Laufzeit entsteht: Einrichtung der Dungeons, Höhlen, Arena und Fundorte.
const R := 0.15             # Raster des Umrisses
const F := 3.0              # Feldgröße
const UNTEN := 0.38         # darunter steigt man darüber
const OBEN := 1.62          # darüber geht man hindurch
static var _netze := {}     # Mesh -> Kästen
var feld := {}              # Feld -> [[x, z, hb, ht, cos, sin, Marke], ...]

# Dreiecke (je drei Ecken) -> [[x, z, halbe Breite, halbe Tiefe, Höhe], ...] in örtlichen Achsen
static func umriss(v: PackedVector3Array, t := Transform3D(), unten := UNTEN, oben := OBEN) -> Array:
	var z := {}; var a0 := 1 << 20; var a1 := -a0; var b0 := a0; var b1 := -a0; var ho := 0.0
	for i in range(0, v.size() - 2, 3):
		var a := t * v[i]; var b := t * v[i + 1]; var c := t * v[i + 2]; var y1 := maxf(a.y, maxf(b.y, c.y)); if y1 < unten or minf(a.y, minf(b.y, c.y)) > oben: continue
		ho = maxf(ho, y1); var x0 := minf(a.x, minf(b.x, c.x)); var x1 := maxf(a.x, maxf(b.x, c.x)); var z0 := minf(a.z, minf(b.z, c.z)); var z1 := maxf(a.z, maxf(b.z, c.z))
		if minf(x1 - x0, z1 - z0) < R * 1.5 and a.y >= unten and b.y >= unten and c.y >= unten and y1 <= oben:
			for i_ in range(floori(x0 / R), floori(x1 / R) + 1): for j_ in range(floori(z0 / R), floori(z1 / R) + 1): z[Vector2i(i_, j_)] = 1
			continue
		var n := clampi(ceili(maxf(a.distance_to(b), maxf(a.distance_to(c), b.distance_to(c))) / (R * 0.8)), 1, 60)
		for p in n + 1: for q in n + 1 - p:
			var w := a + (b - a) * (float(p) / n) + (c - a) * (float(q) / n); if w.y >= unten and w.y <= oben: z[Vector2i(floori(w.x / R), floori(w.z / R))] = 1
	if z.is_empty(): return []
	for q: Vector2i in z: a0 = mini(a0, q.x); a1 = maxi(a1, q.x); b0 = mini(b0, q.y); b1 = maxi(b1, q.y)
	var nx := a1 - a0 + 1; var nz := b1 - b0 + 1; var m := PackedByteArray(); m.resize(nx * nz); for q: Vector2i in z: m[(q.y - b0) * nx + q.x - a0] = 1
	# Hohles Inneres füllen und Lücken schließen, durch die ohnehin niemand passt
	var l0 := PackedInt32Array(); var l1 := PackedInt32Array(); var s0 := PackedInt32Array(); var s1 := PackedInt32Array(); l0.resize(nz); l0.fill(nx); l1.resize(nz); l1.fill(-1); s0.resize(nx); s0.fill(nz); s1.resize(nx); s1.fill(-1)
	for j in nz: for i in nx: if m[j * nx + i]: l0[j] = mini(l0[j], i); l1[j] = maxi(l1[j], i); s0[i] = mini(s0[i], j); s1[i] = maxi(s1[i], j)
	for j in nz: for i in nx: if i > l0[j] and i < l1[j] and j > s0[i] and j < s1[i]: m[j * nx + i] = 1
	for j in nz:
		var alt := -99
		for i in nx:
			if not m[j * nx + i]: continue
			if i - alt < 5: for k in range(alt + 1, i): m[j * nx + k] = 1
			alt = i
	# größte volle Rechtecke der Reihe nach herausnehmen
	var o := []; var hh := PackedInt32Array(); hh.resize(nx)
	while o.size() < 14:
		var best := 0; var br := Rect2i(); hh.fill(0)
		for j in nz:
			for i in nx: hh[i] = hh[i] + 1 if m[j * nx + i] else 0
			for i in nx:
				var h := hh[i]; if h == 0 or (i > 0 and hh[i - 1] == h): continue
				var a := i; while a > 0 and hh[a - 1] >= h: a -= 1
				var e := i; while e < nx - 1 and hh[e + 1] >= h: e += 1
				if h * (e - a + 1) > best: best = h * (e - a + 1); br = Rect2i(a, j - h + 1, e - a + 1, h)
		if best < 1 or (best < 2 and not o.is_empty()): break
		for j in range(br.position.y, br.end.y): for i in range(br.position.x, br.end.x): m[j * nx + i] = 0
		o.append([(br.position.x + a0 + br.size.x * 0.5) * R, (br.position.y + b0 + br.size.y * 0.5) * R, maxf(0.05, br.size.x * R * 0.5 - 0.04), maxf(0.05, br.size.y * R * 0.5 - 0.04), ho])
	return o
static func von_netz(m: Mesh, s := 1.0) -> Array:
	var k := "%d|%d" % [m.get_rid().get_id(), roundi(s * 20.0)]; if not _netze.has(k): _netze[k] = umriss(m.get_faces(), Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	return _netze[k]
# Kästen eines Stücks an die Lage t setzen (nur um die Hochachse gedreht)
static func lege(k: Array, t: Transform3D) -> Array:
	var x := t.basis.x.normalized(); var p := t * Vector3(k[0], 0, k[1]); return [p.x, p.z, k[2], k[3], x.x, -x.z]

func dazu(l: Array, t: Transform3D, marke = null) -> void:
	for k in l:
		var b := lege(k, t); b.append(marke); b.append(k[4]); var r := Vector2(k[2], k[3]).length() + 1.0
		for i in range(floori((b[0] - r) / F), floori((b[0] + r) / F) + 1): for j in range(floori((b[1] - r) / F), floori((b[1] + r) / F) + 1): (feld.get_or_add(Vector2i(i, j), []) as Array).append(b)
func weg(marke) -> void:
	for l: Array in feld.values(): for i in range(l.size() - 1, -1, -1): if is_same(l[i][6], marke): l.remove_at(i)
func alle() -> Array:
	var o := {}; for l: Array in feld.values(): for b in l: o[[b[0], b[1], b[2], b[3]]] = b
	return o.values()
func in_feld(x: float, z: float) -> Array: return feld.get(Vector2i(floori(x / F), floori(z / F)), [])
# Steht an p (Höhe y über dem Boden) ein größeres Stück? Für Blicke, Zauber und die Kamera; Pfosten zählen nicht.
func belegt(p: Vector3, y: float, rand := 0.05) -> bool:
	for k in feld.get(Vector2i(floori(p.x / F), floori(p.z / F)), []):
		if y > k[7] or maxf(k[2], k[3]) < 0.35: continue
		var dx: float = p.x - k[0]; var dz: float = p.z - k[1]; if absf(dx * k[4] - dz * k[5]) < k[2] + rand and absf(dx * k[5] + dz * k[4]) < k[3] + rand: return true
	return false
func schieb(p: Vector3, r: float) -> Vector3:
	for k in feld.get(Vector2i(floori(p.x / F), floori(p.z / F)), []):
		var dx: float = p.x - k[0]; var dz: float = p.z - k[1]; var c: float = k[4]; var s: float = k[5]; var u := dx * c - dz * s; var v := dx * s + dz * c
		var eu := clampf(u, -k[2], k[2]); var ev := clampf(v, -k[3], k[3]); var du := u - eu; var dv := v - ev; var d2 := du * du + dv * dv
		if d2 >= r * r: continue
		if d2 > 1e-8: var f := r / sqrt(d2); u = eu + du * f; v = ev + dv * f
		elif k[2] - absf(u) < k[3] - absf(v): u = (k[2] + r) * (1.0 if u > 0 else -1.0)
		else: v = (k[3] + r) * (1.0 if v > 0 else -1.0)
		p.x = k[0] + u * c + v * s; p.z = k[1] - u * s + v * c
	return p

# Alles Sichtbare unter n als Hindernis eintragen; verschwindet n, verschwindet auch das Hindernis.
static func an(sp: Sperre, n: Node3D, grund: float, figuren := true) -> int:
	sp.weg(n); var inv := Transform3D(Basis(Vector3.UP, n.rotation.y), n.position).affine_inverse(); var zahl := 0
	for m in _teile(n, figuren):
		var t: Transform3D = inv * (_lage(m, n)); t.origin.y += n.position.y - grund; var l: Array
		if m is Figur: l = [[0.0, 0.0, 0.17, 0.17, 1.7]]
		else:
			if m.mesh is QuadMesh or m.mesh is PlaneMesh or m.mesh is ArrayMesh and m.mesh.get_surface_count() == 0: continue
			var a: AABB = t * m.mesh.get_aabb(); if a.end.y < UNTEN or a.position.y > OBEN or maxf(a.size.x, a.size.z) < 0.12: continue
			if t.basis.y.normalized().y > 0.999 and absf(t.origin.y) < 0.06 and absf(t.basis.x.length() - t.basis.z.length()) < 0.01 and absf(t.basis.y.length() - t.basis.x.length()) < 0.01: l = von_netz(m.mesh, t.basis.x.length())
			else: l = umriss(m.mesh.get_faces(), t); t = Transform3D()
		sp.dazu(l, Transform3D(Basis(Vector3.UP, n.rotation.y), n.position) * t, n); zahl += l.size()
	if zahl > 0 and not n.has_meta("sperrt"): n.set_meta("sperrt", 1); n.tree_exiting.connect(func(): sp.weg(n))
	return zahl
static func _lage(m: Node3D, n: Node3D) -> Transform3D:
	var t := m.transform; var q: Node3D = m
	while q != n: q = q.get_parent(); t = q.transform * t
	return t
static func _teile(n: Node, figuren: bool) -> Array:
	var o := []; if n is Node3D and not n.visible or n.is_queued_for_deletion(): return o
	if n is Figur: return [n] if figuren and not n.has_meta("gm") else []
	if n is MeshInstance3D and n.mesh: o.append(n)
	for c in n.get_children(): if c is Node3D and not c is Label3D: o += _teile(c, figuren)
	return o
