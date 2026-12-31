class_name Lager extends Node3D
# Kleines Lagerfeuer: im Freien aufbauen, daran bis zum Morgen oder Abend rasten. Es gibt immer nur eines; nach zwei Tagen ist es kalt.
const HOLZ := 2
var h
var licht: OmniLight3D
var glut: MeshInstance3D
var _z := 0.0
var _feuer: Vector3
static func _da(h): return h.get_node_or_null("Lager")
static func grund(h) -> String:        # leer = hier geht es
	var p: Vector3 = h.held.position
	if h.held.reitet: h.pferd.ab(0)
	if h.kerker: return "Unter einem Dach macht man kein Lagerfeuer."
	if h.zustand != "spiel" or h.held.st != "frei": return "Jetzt nicht."
	if not h.ruhig: return "Nicht, solange Gegner in der Nähe sind."
	if W.wasser(p.x, p.z) > W.HL(p.x, p.z) - 0.05: return "Hier ist es zu nass."
	return ""
static func bau(h) -> void:
	var alt = _da(h); if alt and alt.position.distance_to(h.held.position) < 6.0: alt.nutze(); return
	var g := grund(h); if g != "": S.sag(g); return
	if S.hab("holz") < HOLZ: S.sag("Ein Lagerfeuer braucht %d Holz. Fäll einen Baum oder zerschlag eine Kiste." % HOLZ); return
	var p: Vector3 = h.held.position; var o = null
	for k in 9: var w: float = h.held.yaw + [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, 3.1][k]; var q := p + Vector3(sin(w), 0, cos(w)) * 1.7; if W.frei(q.x, q.z, 0.75) and absf(W.H(q.x, q.z) - p.y) < 0.7: o = q; break
	if o == null: S.sag("Hier ist zu wenig Platz."); return
	S.nimm("holz", -HOLZ, true); S.d["lager"] = [o.x, o.z, int(S.d.tag)]; stelle(h); Ton.bei("klapper_holz", o, 0.8); Ton.bei("woosh_feuer", o, 0.7); h.fx("feuer", o + Vector3(0, 0.5, 0)); h.sichern_bald(); _da(h).nutze()
# Nach dem Laden oder Aufbauen hinstellen
static func stelle(h) -> void:
	raeume(h); var l = S.d.get("lager"); if l == null or int(S.d.tag) - int(l[2]) > 2: return
	var n := Lager.new(); n.name = "Lager"; n.h = h; n.position = Vector3(l[0], W.HL(l[0], l[1]), l[1]); h.add_child(n)
static func raeume(h) -> void:
	var n = _da(h); if n: n.fort(); n.name = "alt"; n.queue_free()
var _ding: Dictionary
var _k: Array
func _ready() -> void:
	var m := MeshInstance3D.new(); m.mesh = h.u.modell("dinge/campfire"); m.scale = Vector3.ONE * 0.85; m.rotation.y = randf() * TAU; m.visibility_range_end = 90.0; add_child(m)
	# Steinkranz: gibt dem Feuer Halt und einen klaren Umriss
	var st := MultiMesh.new(); st.transform_format = MultiMesh.TRANSFORM_3D; st.mesh = Masse.brocken("stein", 1); st.instance_count = 11
	for i in 11: var w := i / 11.0 * TAU + randf() * 0.2; var q := Vector3(cos(w), 0, sin(w)) * 0.62; q.y = W.HL(position.x + q.x, position.z + q.z) - position.y + 0.05; st.set_instance_transform(i, Transform3D(Basis(Vector3.UP, w * 3.0).scaled(Vector3.ONE * randf_range(0.8, 1.15)), q))
	var sm := MultiMeshInstance3D.new(); sm.multimesh = st; sm.visibility_range_end = 60.0; add_child(sm)
	_flammen(); licht = OmniLight3D.new(); licht.light_color = Color(1.0, 0.60, 0.28); licht.omni_range = 11.0; licht.omni_attenuation = 1.15; licht.position.y = 0.9; licht.shadow_enabled = false; add_child(licht)
	glut = h.u.leuchtpunkt(Color(1.0, 0.50, 0.18, 0.55), 2.6); glut.position.y = 0.55; add_child(glut)
	_feuer = position + Vector3(0, 0.6, 0); _k = [position.x, position.z, 0.42, 0, 0, 0.6]; W.hindernis(_k)
	_ding = {"art": "lager", "p": position, "txt": "Am Feuer rasten", "id": "lager", "n3": self}; h.dinge.append(_ding)
func fort() -> void:
	h.dinge.erase(_ding); for z in W.gitter.values(): z.erase(_k)
func _teilchen(n: int, zeit: float, gr: float, farben: Array, hoch: float, hell: bool) -> CPUParticles3D:
	var c := CPUParticles3D.new(); c.amount = n; c.lifetime = zeit; c.preprocess = zeit; c.direction = Vector3.UP; c.spread = 9.0; c.initial_velocity_min = hoch * 0.6; c.initial_velocity_max = hoch; c.gravity = Vector3(0, 0.5, 0); c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; c.emission_sphere_radius = 0.17; c.angle_max = 360.0; c.angular_velocity_min = -50; c.angular_velocity_max = 50; c.scale_amount_min = 0.6; c.scale_amount_max = 1.2; c.local_coords = false; c.cast_shadow = 0; c.layers = 4
	var k := Curve.new(); k.max_value = 1.6; k.add_point(Vector2(0, 0.7 if hell else 0.4)); k.add_point(Vector2(0.3, 1.0)); k.add_point(Vector2(1, 0.15 if hell else 1.6)); c.scale_amount_curve = k; var g := Gradient.new(); g.colors = PackedColorArray(farben); g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0]); c.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(gr, gr); var m := StandardMaterial3D.new(); m.shading_mode = 0 if hell else 1; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.transparency = 1; m.albedo_texture = h.u._punkt() if hell else h.wetter._qualm(); m.vertex_color_use_as_albedo = true; m.disable_receive_shadows = true; if hell: m.blend_mode = 1; m.disable_fog = true
	q.material = m; c.mesh = q; c.visibility_range_end = 60.0; add_child(c); return c
func _flammen() -> void:
	_teilchen(26, 0.75, 0.42, [Color(1.0, 0.75, 0.35, 0.0), Color(1.0, 0.62, 0.22, 0.75), Color(1.0, 0.28, 0.06, 0.5), Color(0.4, 0.05, 0.0, 0.0)], 1.5, true).position.y = 0.28
	_teilchen(7, 1.7, 0.035, [Color(1.6, 0.9, 0.4, 1), Color(1.5, 0.7, 0.3, 1), Color(1.0, 0.4, 0.1, 0.8), Color(0.6, 0.1, 0, 0)], 1.9, true).position.y = 0.5
	_teilchen(9, 3.4, 0.9, [Color(0.35, 0.33, 0.32, 0.0), Color(0.34, 0.32, 0.31, 0.13), Color(0.4, 0.4, 0.4, 0.08), Color(0.5, 0.5, 0.5, 0.0)], 1.0, false).position.y = 1.1
func _process(dt: float) -> void:
	var nah: bool = position.distance_squared_to(h.held.position) < 4900.0 and h.kerker == null; visible = nah; if not nah: return
	_z += dt; var f := 0.82 + 0.12 * sin(_z * 9.3) + 0.09 * sin(_z * 23.7 + 1.0) + 0.05 * sin(_z * 41.0); licht.light_energy = f * lerpf(5.5, 1.6, h.u.tag()); licht.position = Vector3(sin(_z * 7.0) * 0.04, 0.85 + 0.05 * f, cos(_z * 6.1) * 0.04); glut.scale = Vector3.ONE * (0.8 + 0.3 * f); glut.transparency = lerpf(0.0, 0.7, h.u.tag())
func nutze() -> void:
	var s: float = h.u.stunde; var hell: bool = s >= 6.5 and s < 19.5
	var w := ["*Das Feuer knackt. %s*" % ("Bis zum Abend ist noch Zeit." if hell else "Um dich ist es dunkel, die Türen sind längst verriegelt.")]
	w.append(["Bis zum Abend rasten" if hell else "Bis zum Morgen schlafen", func(): rast(19.7 if hell else 7.0)]); if hell: w.append(["Bis zum nächsten Morgen schlafen", func(): rast(7.0)])
	elif s > 18.0 and s < 23.5: w.append(["Nur bis Mitternacht dösen", func(): rast(0.0)])
	w.append(["Feuer austreten", func(): S.d.erase("lager"); raeume(h); S.nimm("holz", 1, true); S.sag("Du trittst das Feuer aus. Ein Scheit ist noch zu gebrauchen.")]); w.append(["Weiterziehen", func(): pass]); h.ui.rede("Lagerfeuer", [w])
# Zeitraffer: Himmel und Schatten ziehen vorbei, danach steht der Held erholt auf
func rast(bis: float) -> void:
	h.zustand = "rast"; h.held.st = "frei"; var u = h.u; var v: Vector3 = position - h.held.position; h.held.yaw = atan2(v.x, v.z); var w := fposmod(bis - u.stunde, 24.0); var weg := 0.0; var dauer := clampf(w * 0.42, 1.6, 4.2); var stoer: bool = randf() < 0.10 and bis == 7.0 and not h._indorf and w > 5.0; var halt := w * randf_range(0.35, 0.7) if stoer else w
	while weg < halt:
		await get_tree().process_frame; if h.zustand != "rast": return
		var q := weg / w; var d: float = minf(halt - weg, get_process_delta_time() * w / dauer * lerpf(0.5, 1.5, sin(q * PI))); weg += d; var n: float = u.stunde + d; if n >= 24.0: n -= 24.0; S.d.tag = int(S.d.tag) + 1
		u.stunde = n
	h.zustand = "spiel"; h.ui.los(); var a := weg / 9.0; S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * a); S.d.mp = minf(S.max_mp(), S.d.mp + S.max_mp() * a); h.held.fluch = 0.0
	if stoer:
		S.sag("Etwas schleicht um dein Feuer!", "boese"); Ton.stinger("gefahr"); var z: String = W.ORD[W.zone(position.x, position.z)]; var art: String = {"D": "skelett", "E": "wolf", "B": "wolf", "S": "brand", "F": "wolf"}.get(z, "wolf")
		for i in 2: var x: float = randf() * TAU; var g = h.setze(art, h._platz(position + Vector3(cos(x), 0, sin(x)) * 11.0)); g.st = "jagd"; g.zorn = 9.0
		return
	S.sag("Ein neuer Morgen" if bis == 7.0 else "Der Abend bricht an" if bis > 12.0 else "Mitternacht", "gross"); h.sichern()
