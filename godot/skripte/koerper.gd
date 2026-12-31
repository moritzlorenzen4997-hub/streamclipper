class_name Koerper
# Starrer Körper der Jolt-Physik (in Godot eingebaut), direkt über den PhysicsServer: Bruchstücke, Waffen, Kisten, Fässer.
# Die Welt selbst (Gelände, Mauern) kommt nur rund um wache Körper in die Physik, siehe Boden.
# Stoff: Dichte kg/m³ (Hohlkörper schon verrechnet), Reibung, Rückprall
const STOFFE := {"holz": [320.0, 0.55, 0.22], "metall": [2600.0, 0.50, 0.30], "stein": [2300.0, 0.72, 0.08], "knochen": [900.0, 0.66, 0.34], "sack": [650.0, 0.85, 0.02], "ton": [900.0, 0.50, 0.12], "stroh": [70.0, 0.90, 0.05]}
static var wach := {}        # alle lebenden Körper
var id: RID
var form: RID
var masse := 10.0
var hb := Vector3.ONE
var sp := Vector3.ZERO
var ruht := false
var stoss := 0.0             # stärkster Aufprall seit dem letzten Blick (m/s)
var _v := Vector3.ZERO
var _t := 0.0
var _alt := 0.0

# lage: Mitte des Quaders. schwerpunkt: von der Mitte aus, körperfest. rund: Zylinder um y
func _init(halb: Vector3, stoff: String, lage: Transform3D, v := Vector3.ZERO, w := Vector3.ZERO, schwerpunkt := Vector3.ZERO, dichte := 0.0, rund := false) -> void:
	hb = halb.max(Vector3.ONE * 0.02); sp = schwerpunkt; var s: Array = STOFFE[stoff]; var P := PhysicsServer3D; var vol := 8.0 * hb.x * hb.y * hb.z * (0.785 if rund else 1.0); masse = clampf(vol * (dichte if dichte > 0.0 else float(s[0])), 0.2, 900.0)
	if rund: form = P.cylinder_shape_create(); P.shape_set_data(form, {"radius": (hb.x + hb.z) * 0.5, "height": hb.y * 2.0})
	else: form = P.box_shape_create(); P.shape_set_data(form, hb)
	P.shape_set_margin(form, minf(0.02, minf(hb.x, minf(hb.y, hb.z)) * 0.3))
	id = P.body_create(); P.body_set_mode(id, P.BODY_MODE_RIGID); P.body_add_shape(id, form); P.body_set_param(id, P.BODY_PARAM_MASS, masse); P.body_set_param(id, P.BODY_PARAM_FRICTION, s[1]); P.body_set_param(id, P.BODY_PARAM_BOUNCE, s[2]); P.body_set_param(id, P.BODY_PARAM_CENTER_OF_MASS, sp)
	P.body_set_param(id, P.BODY_PARAM_LINEAR_DAMP, 0.05); P.body_set_param(id, P.BODY_PARAM_ANGULAR_DAMP, 0.6 if rund else 0.25); P.body_set_collision_layer(id, 2); P.body_set_collision_mask(id, 3)
	# CCD nur für kleine, schnelle Körper: sie fliegen sonst in einem Schritt durch dünne Wände
	var kl := minf(hb.x, minf(hb.y, hb.z)); P.body_set_enable_continuous_collision_detection(id, kl < 0.16)
	Boden.um(lage.origin); P.body_set_space(id, Boden.raum()); P.body_set_state(id, P.BODY_STATE_TRANSFORM, Transform3D(lage.basis.orthonormalized(), lage.origin)); P.body_set_state(id, P.BODY_STATE_LINEAR_VELOCITY, v); P.body_set_state(id, P.BODY_STATE_ANGULAR_VELOCITY, w); _v = v; wach[self] = true
func einzeln() -> void: PhysicsServer3D.body_set_collision_mask(id, 1)      # nur gegen die Welt, nicht gegen andere Körper
func lage() -> Transform3D: return PhysicsServer3D.body_get_state(id, PhysicsServer3D.BODY_STATE_TRANSFORM)
func tempo() -> Vector3: return PhysicsServer3D.body_get_state(id, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
func impuls(j: Vector3, ort: Vector3) -> void: PhysicsServer3D.body_set_state(id, PhysicsServer3D.BODY_STATE_SLEEPING, false); PhysicsServer3D.body_apply_impulse(id, j, ort - lage().origin); ruht = false; _alt = 0.0
# Einmal je Bild: Ruhe und Aufprallstärke feststellen
func schau(dt: float) -> void:
	var v := tempo(); var d := v - _v; d.y += 9.81 * dt; stoss = d.length() if d.length() > 0.8 else 0.0; _v = v; _alt += dt
	# Frisch angelegte Körper meldet Jolt als schlafend, bis der erste Physikschritt sie aufnimmt: erst danach zählt die Ruhe
	ruht = _alt > 0.35 and PhysicsServer3D.body_get_state(id, PhysicsServer3D.BODY_STATE_SLEEPING)
	if not ruht: _t -= dt; if _t < 0.0: _t = 0.25; Boden.um(lage().origin + v * 0.25)
func frei() -> void:
	if id.is_valid(): PhysicsServer3D.free_rid(id); PhysicsServer3D.free_rid(form); id = RID(); wach.erase(self)
func _notification(was: int) -> void: if was == NOTIFICATION_PREDELETE and id.is_valid(): PhysicsServer3D.free_rid(id); PhysicsServer3D.free_rid(form)
