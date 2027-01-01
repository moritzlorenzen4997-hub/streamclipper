class_name Schmiedekunst extends Node3D
# Amboss mit glühender Klinge. Der Schmied steht dahinter, hält sie mit der Zange und schlägt mit dem Hammer darauf.
# Rahmen: Klinge längs x, der Schmied steht bei +z und schaut nach -z.
const STAND := 0.56          # Abstand des Schmieds von der Mitte des Ambosses
const T := 1.45              # Dauer eines Schlags
static var orte := {}        # Kennung -> [Amboss, Standort, Blickziel]
var ober := 0.80             # Höhe der Bahn
var klinge: Node3D
var _t := 0.0
var _n := 0
var _an := 0.0               # wann zuletzt gearbeitet wurde

static func _eisen() -> Mesh:
	return Fundorte.netz("schmiedeklinge", [["k", Color(1.0, 0.62, 0.22), Vector3(0.34, 0.014, 0.050), Vector3(0.10, 0, 0)], ["k", Color(1.0, 0.44, 0.12), Vector3(0.16, 0.013, 0.046), Vector3(0.35, 0, 0)], ["k", Color(0.85, 0.25, 0.07), Vector3(0.033, 0.012, 0.033), Vector3(0.43, 0, 0), Vector3(0, PI / 4, 0)], ["k", Color(0.55, 0.13, 0.05), Vector3(0.12, 0.014, 0.026), Vector3(-0.13, 0, 0)]])
static func _zange() -> Mesh:
	var d := Color(0.13, 0.12, 0.12); var t := []
	for s in [-1.0, 1.0]: var v := Vector3(-0.10, 0.05, 0.24); t.append(["z", d, Vector3(0.016, v.length(), 0.016), Vector3(-0.21, 0.035, 0.12) + Vector3(0.014 * s, 0, 0.008 * s), Basis(Quaternion(Vector3.UP, v.normalized())).get_euler()])
	t.append(["k", d, Vector3(0.07, 0.035, 0.05), Vector3(-0.15, 0.004, 0.0)]); return Fundorte.netz("schmiedezange", t)
func _init(aussen: bool) -> void:
	if aussen:
		var m := MeshInstance3D.new(); m.mesh = Figur.ding("anvil"); m.rotation.y = -PI / 2; m.scale = Vector3.ONE * 0.88; m.position = Vector3(0, 0.0, -0.176); m.visibility_range_end = 90.0; add_child(m)
	klinge = Node3D.new(); klinge.position.y = ober + 0.008; add_child(klinge); var k := MeshInstance3D.new(); k.mesh = _eisen(); var g := StandardMaterial3D.new(); g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; g.vertex_color_use_as_albedo = true; g.albedo_color = Color(1.7, 1.5, 1.3); k.material_override = g; k.cast_shadow = 0; k.visibility_range_end = 60.0; klinge.add_child(k)
	var z := MeshInstance3D.new(); z.mesh = _zange(); z.visibility_range_end = 30.0; klinge.add_child(z); klinge.visible = false

# Platz vor der Werkstatt: neben der Tür, der Schmied mit dem Rücken zur Wand
static func platz(h: Haupt, id: String, tuer: Vector2, haus: Vector2, sonst: Vector3) -> Array:
	if orte.has(id) and is_instance_valid(orte[id][0]): return orte[id]
	var v := (tuer - haus).normalized(); var q := v.orthogonal(); var am = null
	for aus_: float in [1.9, 2.5, 3.2, 4.2]:
		for s: float in [2.6, -2.6, 3.4, -3.4, 4.4, -4.4, 5.6, -5.6]:
			var p := tuer + v * aus_ + q * s; var st := p - v * STAND
			if W.frei(p.x, p.y, 0.75) and W.frei(st.x, st.y, 0.36) and W.frei(p.x + v.x * 1.1, p.y + v.y * 1.1, 0.4) and absf(W.H(p.x, p.y) - W.H(st.x, st.y)) < 0.16: am = p; break
		if am != null: break
	if am == null:
		for i in 24: var p := Vector2(sonst.x, sonst.z) + Vector2.from_angle(i * 2.4) * (0.8 + i * 0.16); if W.frei(p.x, p.y, 0.8) and W.frei(p.x - v.x * STAND, p.y - v.y * STAND, 0.36): am = p; break
	if am == null: return []
	var a := Schmiedekunst.new(true); h.add_child(a); a.position = Vector3(am.x, W.H(am.x, am.y), am.y); a.rotation.y = atan2(-v.x, -v.y); Sperre.an(W.dyn, a, a.position.y); Navi.neu(a.position)
	var st2 := Vector2(am) - v * STAND; orte[id] = [a, Vector3(st2.x, 0, st2.y), Vector3(am.x, 0, am.y)]; return orte[id]

func ruht() -> void: klinge.visible = false
func _process(_dt: float) -> void: if klinge.visible and Time.get_ticks_msec() * 0.001 - _an > 1.5: ruht()
# Nach der Grundbewegung aufrufen: beugt den Rücken und führt beide Hände
func schlage(h: Haupt, b: Node3D, fig: Figur, dt: float, d: float) -> void:
	_an = Time.get_ticks_msec() * 0.001; klinge.visible = true; var alt := _t; _t += dt; var pause := _n % 7 == 6
	if _t >= T: _t -= T; _n += 1; alt = -1.0
	var u := _t / T; var k: float      # 1 erhoben, 0 auf der Klinge
	if pause: k = 0.30 + 0.05 * sin(u * TAU)
	else: k = smoothstep(0.0, 0.50, u) if u < 0.58 else 1.0 - pow((u - 0.58) / 0.14, 2.0) if u < 0.72 else 0.16 * sin((u - 0.72) / 0.28 * PI)
	# langsam weiterschieben, damit jeder Schlag eine andere Stelle trifft
	klinge.position.x = lerpf(klinge.position.x, sin(_n * 1.3) * 0.045, minf(1.0, dt * 4.0)); var ziel := Vector3(0.10, ober + 0.02, 0.0)
	var sk := fig.sk; var g := global_transform; _neige(sk, "spine", g.basis.x, -0.20 - 0.10 * (1.0 - k)); _neige(sk, "chest", g.basis.x, -0.10 - 0.06 * (1.0 - k)); _neige(sk, "head", g.basis.x, -0.22)
	var unten := ziel + Vector3(0.07, 0.145, 0.235); var oben := ziel + Vector3(0.16, 0.66, 0.40); var hand := unten.lerp(oben, k) + Vector3(0.02, 0, 0.05) * sin(k * PI)
	var stiel := (Vector3(-0.07, 0.0, -0.235).normalized()).slerp(Vector3(-0.10, 0.90, 0.35).normalized(), k); var bahn := stiel.cross(Vector3(1, 0, -0.1).normalized()).normalized()
	_arm(sk, "R", g * hand, g.basis * Vector3(0.75, -0.55, 0.35)); _dreh(sk, "hand_R", "weapon_R", g.basis * stiel, g.basis * bahn)
	var li := klinge.position + Vector3(-0.27, 0.095, 0.27); _arm(sk, "L", g * li, g.basis * Vector3(-0.8, -0.5, 0.35))
	if not pause and alt < 0.72 * T and _t >= 0.72 * T and alt >= 0.0 and d < 34.0:
		var p := g * ziel; h.fx("funken", p); Ton.bei("amboss", p, 0.34, randf_range(-0.05, 0.05)); if d < 24.0: h.glanz.glueh(p + Vector3(0, 0.25, 0), Color(1.0, 0.5, 0.18), 2.6, 0.22, 4.5)
static func _setz(sk: Skeleton3D, i: int, b: Basis) -> void:
	# b: gewünschte Drehung im Skelettraum
	var e := sk.get_bone_parent(i); sk.set_bone_pose_rotation(i, ((sk.get_bone_global_pose(e).basis.orthonormalized() if e >= 0 else Basis()).inverse() * b).get_rotation_quaternion())
static func _neige(sk: Skeleton3D, n: String, achse: Vector3, w: float) -> void:
	var i := sk.find_bone(n); if i < 0: return
	var a := (sk.global_basis.orthonormalized().inverse() * achse).normalized(); _setz(sk, i, Basis(a, w) * sk.get_bone_global_pose(i).basis.orthonormalized())
static func _arm(sk: Skeleton3D, s: String, ziel: Vector3, pol: Vector3) -> void:
	var a := sk.find_bone("arm_" + s); var u := sk.find_bone("forearm_" + s); var ha := sk.find_bone("hand_" + s); var inv := sk.global_transform.affine_inverse(); var z := inv * ziel; var po := (inv.basis * pol).normalized()
	var A := sk.get_bone_global_pose(a).origin; var U := sk.get_bone_global_pose(u).origin; var H := sk.get_bone_global_pose(ha).origin; var l1 := A.distance_to(U); var l2 := U.distance_to(H)
	var v := z - A; var l := clampf(v.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995); v = v.normalized(); var c := (l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l); po = (po - v * po.dot(v)).normalized()
	var E := A + v * c * l1 + po * sqrt(maxf(0.0, 1.0 - c * c)) * l1; var Z := A + v * l
	_setz(sk, a, Basis(Quaternion((U - A).normalized(), (E - A).normalized())) * sk.get_bone_global_pose(a).basis.orthonormalized())
	U = sk.get_bone_global_pose(u).origin; H = sk.get_bone_global_pose(ha).origin; _setz(sk, u, Basis(Quaternion((H - U).normalized(), (Z - U).normalized())) * sk.get_bone_global_pose(u).basis.orthonormalized())
# Hand so drehen, dass das Werkzeug in Richtung y zeigt und seine z-Achse in Richtung zz
static func _dreh(sk: Skeleton3D, hand: String, griff: String, y: Vector3, zz: Vector3) -> void:
	var i := sk.find_bone(hand); var w := sk.find_bone(griff); if w < 0: return
	var inv := sk.global_basis.orthonormalized().inverse(); y = (inv * y).normalized(); zz = (inv * zz).normalized(); var x := y.cross(zz).normalized(); var soll := Basis(x, y, x.cross(y)); var h0 := sk.get_bone_global_pose(i).basis.orthonormalized(); var w0 := sk.get_bone_global_pose(w).basis.orthonormalized()
	_setz(sk, i, soll * (h0.inverse() * w0).inverse())
