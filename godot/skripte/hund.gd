class_name Hund extends Node3D
# Funke folgt, kämpft und findet Schätze
var h: Haupt
var fig: Figur
var yaw := 0.0
var cd := 0.0
var t := 0.0
func _init(haupt: Haupt) -> void: h = haupt; fig = Figur.neu("tiere/hund"); add_child(fig); fig.spiel("steh")
var _hing := 0.0
# Neben den Helden stellen, möglichst hinter ihn, wo die Kamera gerade nicht hinsieht. Drinnen gelten die Wände des Raums
func komm(p: Vector3) -> void:
	var r := -Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)) * (1.9 if not h.kerker is Innen else -1.6)
	position = h.kerker.schieb(p + r * 0.6, 0.3) if h.kerker and h.kerker.has_method("schieb") else h._platz(p + r)
	if position.distance_to(p) > 9.0: position = p
	position.y = W.H(position.x, position.z); visible = true; fig.schatten_nur(false)
func schritt(dt: float) -> void:
	t += dt; cd -= dt; var p := h.held.position; var drin: bool = h.kerker is Innen
	# In Stuben sitzt Funke vor der Kamera neben dem Helden, sonst schnitte ihn die weggeblendete Wand ab
	var w := h.held.kyaw + PI - 0.95 if drin else h.held.yaw + 2.2; var ziel := p + Vector3(sin(w), 0, cos(w)) * (1.5 if drin else 1.7); ziel = h.kerker.schieb(ziel, 0.3) if drin else ziel
	var f = h.naechster(position, 9.0, yaw, -1.0); var v := 0.0
	if f and f.st in ["jagd", "angriff", "getroffen", "aus", "block"]:
		ziel = f.position
		if position.distance_to(ziel) < 1.5 + f.rad:
			ziel = position; yaw = atan2(f.position.x - position.x, f.position.z - position.z)
			if cd < 0: cd = 1.4; fig.in_zeit("angriff" if fig.hat("angriff") else "steh", 0.6); f.treffer(S.schaden() * 0.35, position, true); Ton.bei("bark", position, 0.7)
	var r := ziel - position; r.y = 0; var l := r.length()
	# Außer Sicht oder festgelaufen: Funke nimmt eine Abkürzung und ist wieder da
	if not h.kerker is Innen: visible = true
	var alt := position
	if l > 24.0 or l > 9.0 and _hing > 1.2 or absf(position.y - W.H(position.x, position.z)) > 6.0: _hing = 0.0; komm(p); return
	if l > 0.7 or (l > 0.3 and fig.akt == "lauf"): v = minf(7.6 if h.held.reitet == null else 13.5, l * 2.4); yaw = lerp_angle(yaw, atan2(r.x, r.z), minf(1, dt * 9)); position = W.geh(position, r / l * v * dt, 0.25)
	_hing = _hing + dt if v > 1.0 and position.distance_to(alt) < v * dt * 0.35 else maxf(0.0, _hing - dt * 2.0)
	if cd < 0.8: fig.spiel("lauf" if v > 2.6 else "geh" if v > 0.3 else "steh", clampf(v / 5.0, 0.7, 1.5) if v > 2.6 else 1.0)
	if t > 7.0:
		t = 0.0; for d in h.dinge: if d.art == "grab" and d.p.distance_to(p) < 30: Ton.bei("bark", position); h.ui.ruf(self, "Wuff! (Funke riecht etwas)")
	position.y = W.H(position.x, position.z); fig.rotation.y = yaw; fig.schritt(dt, position.distance_to(p))

# Funke, solange er verloren ist: sitzt an seiner Stelle, dreht sich zum Helden und bellt, je näher, desto öfter
class Wartet extends Node3D:
	var h: Haupt
	var fig: Figur
	var t := 1.5
	func _init(haupt: Haupt) -> void: h = haupt; fig = Figur.neu("tiere/hund", 1.1); add_child(fig); fig.spiel("steh")
	func _process(dt: float) -> void:
		var v := h.held.position - global_position; v.y = 0.0; var l := v.length(); if h.kerker or h.zustand != "spiel": return
		if l < 14.0: fig.rotation.y = lerp_angle(fig.rotation.y, atan2(v.x, v.z), minf(1.0, dt * 4.0))
		fig.schritt(dt, l); t -= dt
		if t < 0.0 and l < 70.0: t = randf_range(2.2, 3.2) if l < 25.0 else randf_range(4.0, 6.0); Ton.bei("bark", global_position, 1.0); if l < 45.0: h.ui.ruf(self, "Wuff!")
