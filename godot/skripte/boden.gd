class_name Boden
# Statische Welt für Jolt, kachelweise und nur dort, wo Körper unterwegs sind: Geländedreiecke, Mauern, Stufen
const K := 12.0
const MAX := 24
static var _k := {}          # Kachel -> [Körper, [Formen], Nutzung]
static var _n := 0
static var _im = null        # Kerker, für den die Kacheln gelten
static func raum() -> RID: return (Engine.get_main_loop() as SceneTree).root.get_world_3d().space
static func leeren() -> void:
	for k in _k.values(): _weg(k)
	_k.clear()
static func _weg(k: Array) -> void:
	PhysicsServer3D.free_rid(k[0]); for f in k[1]: PhysicsServer3D.free_rid(f)
# Der Kacheln entbehren, deren Hindernisse sich geändert haben
static func neu(p: Vector3) -> void:
	var q := Vector2i(floori(p.x / K), floori(p.z / K))
	for j in range(-1, 2): for i in range(-1, 2): var z := q + Vector2i(i, j); if _k.has(z): _weg(_k[z]); _k.erase(z)
static func um(p: Vector3) -> void:
	if _im != W.kerker: leeren(); _im = W.kerker
	_n += 1; var a := Vector2i(floori((p.x - 1.5) / K), floori((p.z - 1.5) / K)); var b := Vector2i(floori((p.x + 1.5) / K), floori((p.z + 1.5) / K))
	for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1):
		var q := Vector2i(i, j)
		if _k.has(q): _k[q][2] = _n
		else: _bau(q)
	if _k.size() > MAX:
		var alt = null; for q in _k: if alt == null or _k[q][2] < _k[alt][2]: alt = q
		_weg(_k[alt]); _k.erase(alt)
static func _bau(q: Vector2i) -> void:
	var P := PhysicsServer3D; var o := Vector3(q.x * K, 0, q.y * K); var id := P.body_create(); P.body_set_mode(id, P.BODY_MODE_STATIC); var fo := []; var c := 0.75; var n := 16; var h := PackedFloat32Array(); h.resize((n + 1) * (n + 1))
	for j in n + 1: for i in n + 1: h[j * (n + 1) + i] = W.H(o.x + i * c, o.z + j * c)
	var fl := PackedVector3Array()
	for j in n: for i in n:
		var e := j * (n + 1) + i; var v0 := Vector3(i * c, h[e], j * c); var v1 := Vector3(i * c + c, h[e + 1], j * c); var v2 := Vector3(i * c, h[e + n + 1], j * c + c); var v3 := Vector3(i * c + c, h[e + n + 2], j * c + c); fl.append_array([v0, v1, v2, v1, v3, v2])
	var f := P.concave_polygon_shape_create(); P.shape_set_data(f, {"faces": fl, "backface_collision": true}); P.body_add_shape(id, f); fo.append(f)
	if W.kerker:
		# Wände des Dungeons als Raster aus Klötzen
		for j in 8: for i in 8:
			var m := o + Vector3((i + 0.5) * K / 8.0, 0, (j + 0.5) * K / 8.0)
			if W.kerker.wand(m): _kasten(id, fo, Transform3D(Basis(), m - o + Vector3(0, W.H(m.x, m.z) + 2.0, 0)), Vector3(K / 16.0, 4.0, K / 16.0))
	else:
		var da := {}
		for z in [Vector2(0, 0), Vector2(8, 0), Vector2(0, 8), Vector2(8, 8), Vector2(11.9, 11.9), Vector2(11.9, 0), Vector2(0, 11.9)]:
			for k in W.hind(Vector2i(floori((o.x + z.x) / 8.0), floori((o.z + z.y) / 8.0))):
				var kid := Vector2(k[0], k[1]); if da.has(kid) or k[2] <= 0.0: continue      # abgeschaltetes Hindernis
				da[kid] = true; var ho: float = k[5]; var y := W.HL(k[0], k[1]); var hy := minf(ho, 8.0) * 0.5 + 0.5
				if k[3] == 0:
					var s := P.cylinder_shape_create(); P.shape_set_data(s, {"radius": k[2], "height": hy * 2.0}); P.body_add_shape(id, s, Transform3D(Basis(), Vector3(k[0], y + hy - 1.0, k[1]) - o)); fo.append(s)
				else: _kasten(id, fo, Transform3D(Basis(Vector3.UP, k[4]), Vector3(k[0], y + hy - 1.0, k[1]) - o), Vector3(k[2], hy, k[3]))
	P.body_set_param(id, P.BODY_PARAM_FRICTION, 0.9); P.body_set_param(id, P.BODY_PARAM_BOUNCE, 0.0); P.body_set_collision_layer(id, 1); P.body_set_collision_mask(id, 0); P.body_set_state(id, P.BODY_STATE_TRANSFORM, Transform3D(Basis(), o)); P.body_set_space(id, raum()); _k[q] = [id, fo, _n]
static func _kasten(id: RID, fo: Array, t: Transform3D, hb: Vector3) -> void: var s := PhysicsServer3D.box_shape_create(); PhysicsServer3D.shape_set_data(s, hb); PhysicsServer3D.body_add_shape(id, s, t); fo.append(s)
