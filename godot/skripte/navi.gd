class_name Navi
# Wegsuche der Gegner und Wachen mit Recast (in Godot eingebaut): rund um den Helden liegen Kacheln eines Laufnetzes,
# gebacken aus Gelände, Mauern, Häusern und Stämmen. Das Backen läuft nebenher in einem eigenen Faden.
const K := 32.0
const RAND := 2.0
static var karte: RID
static var kacheln := {}        # Vector2i -> {r: Region, neu: muss frisch gebacken werden}
static var _ort = null          # Kerker, für den die Kacheln gelten
static var _arbeit = null       # Kachel in Arbeit: {q, v: Dreiecke, zeile}
static var _backt := 0
static func _an() -> void:
	if karte.is_valid(): return
	karte = NavigationServer3D.map_create(); NavigationServer3D.map_set_cell_size(karte, 0.25); NavigationServer3D.map_set_cell_height(karte, 0.25); NavigationServer3D.map_set_edge_connection_margin(karte, 0.6); NavigationServer3D.map_set_merge_rasterizer_cell_scale(karte, 0.2); NavigationServer3D.map_set_active(karte, true)
static func leeren() -> void:
	for e in kacheln.values(): if (e.r as RID).is_valid(): NavigationServer3D.free_rid(e.r)
	kacheln.clear(); _arbeit = null
static func neu(p: Vector3) -> void:
	var q := Vector2i(floori(p.x / K), floori(p.z / K))
	for j in range(-1, 2): for i in range(-1, 2): var z := q + Vector2i(i, j); if kacheln.has(z): kacheln[z].neu = true
static func schritt(p: Vector3) -> void:
	_an()
	if _ort != W.kerker: leeren(); _ort = W.kerker
	if W.kerker is Innen: return
	if _arbeit != null: _zeilen(); return
	if _backt > 0: return
	var q := Vector2i(floori(p.x / K), floori(p.z / K)); var bd := 1e9; var b = null
	for j in range(-1, 2): for i in range(-1, 2):
		var z := q + Vector2i(i, j); if kacheln.has(z) and not kacheln[z].neu: continue
		var d := Vector2((z.x + 0.5) * K - p.x, (z.y + 0.5) * K - p.z).length(); if d < bd: bd = d; b = z
	if b != null: _arbeit = {"q": b, "z": 0, "h": PackedFloat32Array()}; return
	for z in kacheln.keys(): if maxi(absi(z.x - q.x), absi(z.y - q.y)) > 2:
		if (kacheln[z].r as RID).is_valid(): NavigationServer3D.free_rid(kacheln[z].r)
		kacheln.erase(z); return
# je Bild ein paar Zeilen Höhen abtasten, damit nichts ruckelt
static func _zeilen() -> void:
	var a: Dictionary = _arbeit; var n := int(K + 2.0 * RAND) + 1; var o := Vector2(a.q.x * K - RAND, a.q.y * K - RAND); var h: PackedFloat32Array = a.h
	for j in range(a.z, mini(n, a.z + 5)): for i in n: h.append(W.H(o.x + i, o.y + j))
	a.h = h; a.z += 5; if a.z < n: return
	_arbeit = null; var g := NavigationMeshSourceGeometryData3D.new(); var f := PackedVector3Array(); var u: Array[PackedVector3Array] = []; var im: bool = W.kerker != null
	for j in n - 1: for i in n - 1:
		var x := o.x + i; var y := o.y + j; var e := j * n + i; if im and W.kerker.wand(Vector3(x + 0.5, h[e] + 1.0, y + 0.5)): continue
		if not im and h[e] < -1.1: continue
		var v0 := Vector3(x, h[e], y); var v1 := Vector3(x + 1, h[e + 1], y); var v2 := Vector3(x, h[e + n], y + 1); var v3 := Vector3(x + 1, h[e + n + 1], y + 1); f.append_array([v0, v1, v2, v1, v3, v2])
	if f.is_empty(): _backt += 1; _fertig(a.q, NavigationMesh.new(), W.kerker); return
	g.add_faces(f, Transform3D())
	if im:
		for l in W.kerker.saeulen.values(): for s in l: if s[0] > o.x and s[1] > o.y and s[0] < o.x + n and s[1] < o.y + n: _kreis(g, s[0], s[1], s[2], W.kerker.Y - 0.5)
		if not W.kerker is Riesenhoehle: for b in W.kerker.sp.alle(): if b[0] > o.x and b[1] > o.y and b[0] < o.x + n and b[1] < o.y + n: var ba := Basis(Vector3(b[4], 0, -b[5]), Vector3.UP, Vector3(b[5], 0, b[4])); var p := Vector3(b[0], 0, b[1]); g.add_projected_obstruction(PackedVector3Array([p + ba * Vector3(-b[2], 0, -b[3]), p + ba * Vector3(b[2], 0, -b[3]), p + ba * Vector3(b[2], 0, b[3]), p + ba * Vector3(-b[2], 0, b[3])]), W.kerker.Y - 0.5, 4.0, false)
	else:
		var da := {}
		for j in range(floori(o.y / 8.0), floori((o.y + n) / 8.0) + 1): for i in range(floori(o.x / 8.0), floori((o.x + n) / 8.0) + 1):
			for k in W.hind(Vector2i(i, j)):
				var id := Vector3(k[0], k[1], k[2]); if da.has(id) or k[5] < 0.5: continue
				da[id] = true; var y := W.HL(k[0], k[1]) - 1.5
				if k[3] == 0: _kreis(g, k[0], k[1], k[2], y)
				else:
					var b := Basis(Vector3.UP, k[4]); var p := Vector3(k[0], 0, k[1]); g.add_projected_obstruction(PackedVector3Array([p + b * Vector3(-k[2], 0, -k[3]), p + b * Vector3(k[2], 0, -k[3]), p + b * Vector3(k[2], 0, k[3]), p + b * Vector3(-k[2], 0, k[3])]), y, 4.0, false)
	var m := NavigationMesh.new(); m.cell_size = 0.25; m.cell_height = 0.25; m.agent_radius = 0.5; m.agent_height = 1.75; m.agent_max_climb = 0.5; m.agent_max_slope = 44.0; m.border_size = RAND; m.region_min_size = 4.0; m.edge_max_error = 1.3
	m.filter_baking_aabb = AABB(Vector3(o.x, -500, o.y), Vector3(n - 1, 1000, n - 1)); _backt += 1
	NavigationServer3D.bake_from_source_geometry_data_async(m, g, _fertig.bind(a.q, m, W.kerker))
static func _kreis(g: NavigationMeshSourceGeometryData3D, x: float, z: float, r: float, y: float) -> void:
	var l := PackedVector3Array(); for i in 6: l.append(Vector3(x + cos(i * TAU / 6.0) * r, 0, z + sin(i * TAU / 6.0) * r))
	g.add_projected_obstruction(l, y, 4.0, false)
static func _fertig(q: Vector2i, m: NavigationMesh, ort) -> void:
	_backt -= 1; if ort != _ort: return
	var e: Dictionary = kacheln.get_or_add(q, {"r": RID(), "neu": false}); e.neu = false
	if not (e.r as RID).is_valid(): e.r = NavigationServer3D.region_create(); NavigationServer3D.region_set_map(e.r, karte)
	NavigationServer3D.region_set_navigation_mesh(e.r, m)
static func _da(p: Vector3) -> bool: return kacheln.has(Vector2i(floori(p.x / K), floori(p.z / K)))
# Luftlinie frei? Zwei Spuren in Körperbreite
static func frei(a: Vector3, b: Vector3, r: float) -> bool:
	var d := b - a; d.y = 0; var l := d.length(); if l < 1.2: return true
	d /= l; var s := Vector3(-d.z, 0, d.x) * minf(r, 0.45); var n := int(l / 0.55)
	for i in range(1, n):
		var p := a + d * (i * 0.55); p.y = W.H(p.x, p.z) + 0.6; if W.fest(p + s) or W.fest(p - s): return false
	return true
# Wegpunkte von a nach b ohne den Start; leer, wenn hier noch kein Netz liegt
static func weg(a: Vector3, b: Vector3) -> PackedVector3Array:
	if not karte.is_valid() or not _da(a) or not _da(b): return PackedVector3Array()
	var l := NavigationServer3D.map_get_path(karte, a, b, true); 
	# Endet der Weg woanders, gibt es keinen: dann lieber wie früher an der Wand entlang tasten
	if l.size() < 2 or Vector2(l[-1].x - b.x, l[-1].z - b.z).length() > 1.8: return PackedVector3Array()
	return l.slice(1)
