class_name Grenznebel extends Node3D
# Hinter der Weltmitte liegt an den Grenzen dichter Nebel. Er weicht erst, wenn die Riesenhöhle zwischen den Ländern durchquert ist.
const NORD := -70.0
const FROST := -768.0
var h
var tuch: Array[MeshInstance3D] = []
var _frei := Vector3.INF
var _sag := -99.0
func _init(haupt) -> void:
	h = haupt
	for i in 3:
		var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(230, 44); q.subdivide_width = 24; q.subdivide_depth = 5; var s := ShaderMaterial.new(); s.shader = load("res://shader/grenznebel.gdshader"); q.material = s; m.mesh = q; m.cast_shadow = 0; m.visible = false; m.sorting_offset = 6.0; add_child(m); tuch.append(m)
static func land(x: float, z: float) -> String: return "F" if z < FROST else "" if z > NORD else "D" if x < 0.0 else "S"
static func zu(x: float, z: float) -> bool: var l := land(x, z); return l != "" and not Riesenhoehle.offen_(l)
func takt(dt: float) -> void:
	var p: Vector3 = h.held.position; var n := 0
	if h.kerker != null or h.zustand == "titel" or S.d.get("tore", ["D", "S", "F"]).size() > 2: for t in tuch: t.visible = false
	if h.kerker != null or h.zustand == "titel" or S.d.get("tore", ["D", "S", "F"]).size() > 2: _frei = Vector3.INF; return
	if zu(p.x, p.z):
		if _frei == Vector3.INF or p.distance_to(_frei) > 30.0: _frei = Vector3.INF
		else:
			if not h.held.fliegt(): h.held.position = Vector3(_frei.x, W.H(_frei.x, _frei.z), _frei.z); h.held.tempo = minf(h.held.tempo, 1.5)
			if h.zeit - _sag > 9.0 and h.zustand == "spiel":
				_sag = h.zeit; var k: String = Riesenhoehle.nach(land(p.x, p.z)); if k != "" : var t: Dictionary = Riesenhoehle.HOEHLEN[k]; S.sag("Der Nebel schiebt dich zurück. Der einzige Weg führt durch den %s (ab Stufe %d)." % [t.n, t.st], "auftrag"); Ton.spiel("fluester", 0.7)
	else: _frei = p
	# Vorhänge an den Grenzlinien, die in der Nähe liegen
	var l := []; if zu(p.x - 0.0, NORD - 1.0) and not zu(p.x, NORD + 1.0): l.append([absf(p.z - NORD), Vector3(p.x, 0, NORD - 2.0), 0.0])
	if zu(p.x, FROST - 1.0) and not zu(p.x, FROST + 1.0): l.append([absf(p.z - FROST), Vector3(p.x, 0, FROST - 2.0), 0.0])
	if p.z < NORD and p.z > FROST and zu(-1.0, p.z) != zu(1.0, p.z): l.append([absf(p.x), Vector3(-2.0 if zu(-1.0, p.z) else 2.0, 0, p.z), PI * 0.5])
	for e in l:
		if e[0] > 105.0 or n > 2: continue
		var m := tuch[n]; n += 1; var q: Vector3 = e[1]; if e[2] == 0.0: q.x = snappedf(q.x, 4.0)
		else: q.z = snappedf(q.z, 4.0)
		m.visible = true; m.position = Vector3(q.x, W.HL(q.x, q.z) + 15.0, q.z); m.rotation.y = e[2]; (m.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("kraft", smoothstep(105.0, 60.0, e[0]) * 0.97)
	for i in range(n, 3): tuch[i].visible = false
# Alte Spielstände: Wer ein Land schon kennt, behält den Weg dorthin
static func alt(d: Dictionary) -> void:
	var t := []; var orte := {}
	for z in W.info.zonen + W.info.get("weiler", []) + W.info.get("staedte", []) + W.info.poi: orte[z.id] = z
	for k in ["D", "S", "F"]: if int(d.q.get(k, 0)) > 0: t.append(k)
	for o in d.get("orte", []):
		if not orte.has(o): continue
		var z: Dictionary = orte[o]; var l := land(z.v[0] if z.has("v") else z.x, z.v[1] if z.has("v") else z.z); if l != "" and not l in t: t.append(l)
	d["tore"] = t
