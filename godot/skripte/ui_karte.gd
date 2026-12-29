extends Control
# Weltkarte: schieben, zoomen (Tasten, Mausrad, zwei Finger), Orte antippen
const St := preload("res://skripte/ui_stil.gd")
signal gewaehlt(o: Dictionary)
var ui: Ui
var h: Haupt
var z := 1.0                 # Bildpunkte je Karteneinheit relativ zur kleinsten Ansicht
var m := Vector2(0.5, 0.5)   # Kartenmitte 0..1
var wahl := {}
var orte := []
var _finger := {}
var _zug := false
var _weg := 0.0
var _erst := true
func _init(u: Ui) -> void: ui = u; h = u.h; clip_contents = true; mouse_filter = MOUSE_FILTER_STOP; size_flags_vertical = SIZE_EXPAND_FILL
func _ready() -> void:
	for q in W.info.zonen: orte.append({"id": q.id, "name": q.dorf, "x": q.v[0], "z": q.v[1], "dorf": 1, "r": q.get("r", 40)})
	orte.append_array(W.info.poi); orte.sort_custom(func(a, b): return _rang(a) < _rang(b)); resized.connect(func(): if _erst and size.y > 50: _erst = false; z = 2.1; zentrum())
func _rang(o: Dictionary) -> int: return 0 if o.has("dorf") or o.has("stadt") else 2 if o.has("klein") else 1
func _maß() -> float: return maxf(size.x, size.y) * z
func kart(x: float, y: float) -> Vector2: return Vector2(x + W.HALF, y + W.HALF) / (W.HALF * 2.0)
func bild(x: float, y: float) -> Vector2: return (kart(x, y) - m) * _maß() + size * 0.5
func zentrum() -> void: m = kart(h.oben.x, h.oben.z); _fest()
func zoom(f: float, um = null) -> void:
	var p: Vector2 = size * 0.5 if um == null else um; var k := m + (p - size * 0.5) / _maß(); z = clampf(z * f, minf(size.x, size.y) / maxf(size.x, size.y), 9.0); m = k - (p - size * 0.5) / _maß(); _fest()
func _fest() -> void: var r := size * 0.5 / _maß(); m = Vector2(clampf(m.x, r.x, 1.0 - r.x) if r.x < 0.5 else 0.5, clampf(m.y, r.y, 1.0 - r.y) if r.y < 0.5 else 0.5); queue_redraw()
func _t(p: Vector2, t: String, g: int, c := Color(1, 0.95, 0.85), f := "grenze-500") -> void: var s: Font = St.schrift(f); p.x -= s.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x * 0.5; draw_string_outline(s, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, 6, Color(0.05, 0.03, 0.08, 0.88)); draw_string(s, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, c)
func _draw() -> void:
	var g := _maß(); draw_texture_rect(ui.karte, Rect2(size * 0.5 - m * g, Vector2(g, g)), false, Color(1.0, 0.95, 0.86)); var voll := []; var gr := 0.85 + 0.12 * z
	# Weg der Geschichte von Dorf zu Dorf
	var ks: Array = load("res://skripte/ui_held.gd").zonen().filter(func(q): return S.g.auftrag.has(q.id))
	for i in ks.size() - 1: draw_dashed_line(bild(ks[i].v[0], ks[i].v[1]), bild(ks[i + 1].v[0], ks[i + 1].v[1]), Color(0.10, 0.04, 0.02, 0.75), 6.0, 13.0); draw_dashed_line(bild(ks[i].v[0], ks[i].v[1]), bild(ks[i + 1].v[0], ks[i + 1].v[1]), Color(1.0, 0.80, 0.42, 0.95) if int(S.d.q.get(ks[i].id, 0)) >= 4 else Color(0.85, 0.72, 0.52, 0.55), 3.0, 13.0)
	for q in W.info.zonen:
		var s: Vector2i = ui.hud.spanne(q); var c: Array = q.get("c", q.v); var p := bild(c[0], c[1]) + Vector2(0, -0.105 * g); if not Rect2(Vector2.ZERO, size).grow(80).has_point(p): continue
		_t(p, q.name, int(27 * gr), Color(1.0, 0.86, 0.60)); var t := "Stufe %d bis %d" % [s.x, s.y]; _t(p + Vector2(0, 21 * gr), t, int(18 * gr), Rpg.stufenfarbe(s.x, int(S.d.stufe)), "alegreya-700"); var b: float = St.schrift("grenze-500").get_string_size(q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(27 * gr)).x; voll.append(Rect2(p - Vector2(b * 0.5, 24 * gr), Vector2(b, 48 * gr)))
	for o in orte: if o.id in S.d.orte and not (o.has("klein") and z < 1.9): var q := bild(o.x, o.z); var b := 24.0 * gr; voll.append(Rect2(q - Vector2(b, b) * 0.5, Vector2(b, b)))
	if z > 3.0:
		for s in Stadt.alle(): if s.id in S.d.orte and Rect2(Vector2.ZERO, size).grow(300).has_point(bild(s.v[0], s.v[1])):
			for l in s.laeden: var p := bild(l.h.tx, l.h.tz); draw_circle(p, 14, Color(0.07, 0.04, 0.05, 0.72)); St.mal(self, Stadt.ART[l.art].i, p, 23, Color(1.15, 1.1, 1.0)); voll.append(Rect2(p - Vector2(14, 14), Vector2(28, 28)))
	for o in orte:
		if o.has("klein") and z < 1.9: continue
		var p := bild(o.x, o.z); if not Rect2(Vector2.ZERO, size).grow(40).has_point(p): continue
		var da: bool = o.id in S.d.orte; var gb := (40.0 if o.has("stadt") else 34.0 if o.has("dorf") else 27.0 if not o.has("klein") else 20.0) * gr
		if wahl.get("id", "") == o.id: draw_arc(p, gb * 0.72, 0, TAU, 28, Color(1, 0.9, 0.6), 3.0, true)
		if da and o.has("stadt") and z > 3.0: _name(p + Vector2(0, -26), o, [], gb); continue
		if da: draw_circle(p, gb * 0.50, Color(0.07, 0.04, 0.05, 0.62)); St.mal(self, "i_haus" if o.has("stadt") else "i_haus" if o.has("dorf") else "i_hoehle" if Kerker.THEMA.has(o.id) else "i_ort", p, gb * 0.86, Color(1.15, 1.1, 1.0)); _name(p, o, voll, gb)
		elif not voll.any(func(v): return v.grow(4).has_point(p)): _t(p + Vector2(0, 7), "?", int(21 * gr), Color(0.85, 0.80, 0.72, 0.8))
	for i in ks.size(): var p := bild(ks[i].v[0], ks[i].v[1]) + Vector2(-29, 2) * gr; draw_circle(p, 12 * gr, Color(0.34, 0.06, 0.04)); draw_arc(p, 12 * gr, 0, TAU, 22, St.GOLD, 1.8, true); _t(p + Vector2(0, 6 * gr), ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][i], int(16 * gr), Color.WHITE, "alegreya-700")
	for e in Neben.ziele(h): if e.has("p") and e.id != h.auftrag.get("id", ""): _kreis(e, Color(0.62, 0.80, 1.0), 0.8)
	if h.auftrag.has("p"): _kreis(h.auftrag, Color(1.0, 0.76, 0.30), 1.0)
	if h.auftrag.has("p") and not h.auftrag.get("drin", false): var p := bild(h.auftrag.p.x, h.auftrag.p.z); p = p.clamp(Vector2(20, 20), size - Vector2(20, 20)); St.mal(self, "schein", p, 60, Color(1, 0.72, 0.25)); St.mal(self, "i_auftrag", p, 34, Color(1.4, 1.2, 0.9))
	var hp := bild(h.oben.x, h.oben.z); St.mal(self, "punkt", hp, 60, Color(0.7, 0.3, 1.0, 0.9)); draw_set_transform(hp, PI - h.held.yaw); St.mal(self, "i_pfeil", Vector2.ZERO, 38, Color(1.05, 0.8, 1.6)); draw_set_transform(Vector2.ZERO)
func _kreis(e: Dictionary, f: Color, s: float) -> void:
	var p := bild(e.p.x, e.p.z); if not Rect2(Vector2.ZERO, size).grow(60).has_point(p): return
	var r := maxf(9.0, float(e.get("r", 10.0)) / (W.HALF * 2.0) * _maß()); draw_circle(p, r, Color(f, 0.28 * s)); draw_arc(p, r, 0, TAU, 40, Color(0.08, 0.04, 0.02, 0.8 * s), 4.5, true); draw_arc(p, r, 0, TAU, 40, Color(f, s), 2.4, true)
func _name(p: Vector2, o: Dictionary, voll: Array, gb: float) -> void:
	var g := int((23 if o.has("dorf") else 18 if not o.has("klein") else 15) * (0.85 + 0.10 * z)); var b: float = St.schrift("grenze-500").get_string_size(o.name, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
	for dy in [-gb * 0.58, gb * 0.55 + g * 0.72]:
		var r := Rect2(p.x - b * 0.5, p.y + dy - g * 0.8, b, g); if voll.any(func(v): return v.intersects(r)): continue
		voll.append(r); _t(p + Vector2(0, dy), o.name, g); return
func _input(e: InputEvent) -> void:
	# zwei Finger: zoomen und schieben zugleich
	if e is InputEventScreenTouch:
		if e.pressed and get_global_rect().has_point(e.position): _finger[e.index] = e.position
		else: _finger.erase(e.index)
	elif e is InputEventScreenDrag and _finger.has(e.index):
		if _finger.size() == 2:
			var k := _finger.keys(); var a: Vector2 = _finger[k[0]]; var b: Vector2 = _finger[k[1]]; _finger[e.index] = e.position; var c: Vector2 = _finger[k[0]]; var d: Vector2 = _finger[k[1]]; _zug = false; _weg = 99.0
			m -= ((c + d) - (a + b)) * 0.5 / _maß(); zoom(c.distance_to(d) / maxf(8.0, a.distance_to(b)), (c + d) * 0.5 - global_position)
		else: _finger[e.index] = e.position
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom(1.2, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom(1.0 / 1.2, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _zug = true; _weg = 0.0
			else:
				_zug = false; if _weg > 14.0: return
				var best := {}; var bd := 34.0
				for o in orte: if not (o.has("klein") and z < 1.9): var l: float = bild(o.x, o.z).distance_to(e.position); if l < bd: bd = l; best = o
				wahl = best; Ton.spiel("ui"); gewaehlt.emit(best); queue_redraw()
	elif e is InputEventMouseMotion and _zug and _finger.size() < 2: _weg += e.relative.length(); m -= e.relative / _maß(); _fest()
