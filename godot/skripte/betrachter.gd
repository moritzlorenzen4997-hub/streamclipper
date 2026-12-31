class_name Betrachter extends Kamfahrt
# Rundflug vom Titelbild aus: die ganze Welt samt Höhlen ansehen, ohne zu spielen. Nichts davon landet im Spielstand
const TEMPO := [["Langsam", 5.0], ["Zügig", 22.0], ["Schnell", 80.0]]
const ZEITEN := [["Morgen", 7.0], ["Mittag", 12.5], ["Abend", 18.7], ["Blaue Stunde", 20.4], ["Nacht", 0.0]]
var yaw := 0.0
var neig := -0.2
var tempo := 1
var _zeitn := 1
var _finger := {}            # Finger -> "s" Knüppel, "b" Blick
var _s0 := Vector2.ZERO
var _s := Vector2.ZERO
var _hoch := 0.0
var _leiste: Control
var _name: Label
var _nt := 0.0
var _liste: Control
var _karte: Control
var _weg := false            # Knöpfe ausgeblendet

func auf() -> void:
	if h.ui.menue: h.ui.menue.queue_free(); h.ui.menue = null
	_an(); _leiste = Control.new(); _leiste.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_leiste); _leiste.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var li: float = 24.0 + h.ui.hud.li; var re: float = 24.0 + h.ui.hud.re
	var r := St.reihe(_leiste, 8); r.position = Vector2(li, 16)
	_t_(r, "Zurück", func(): blende(_ende)); _t_(r, "Orte", _orte_auf); _t_(r, "Karte", _karte_auf)
	var r2 := St.reihe(_leiste, 8); r2.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); r2.grow_horizontal = GROW_DIRECTION_BEGIN; r2.offset_right = -re; r2.offset_top = 16
	var bz: Array = [null]; bz[0] = _t_(r2, "Mittag", func(): _zeitn = (_zeitn + 1) % ZEITEN.size(); h.u.stunde = ZEITEN[_zeitn][1]; bz[0].text = ZEITEN[_zeitn][0])
	var bt: Array = [null]; bt[0] = _t_(r2, TEMPO[tempo][0], func(): tempo = (tempo + 1) % TEMPO.size(); bt[0].text = TEMPO[tempo][0])
	_t_(r2, "Knöpfe aus", func(): _weg = true; _leiste.visible = false)
	for k in [["Höher", 1.0, -150], ["Tiefer", -1.0, -80]]:
		var b := Button.new(); b.text = k[0]; b.add_theme_font_size_override("font_size", 20); _leiste.add_child(b); b.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT); b.offset_left = -130 - re; b.offset_right = -re; b.offset_top = k[2]; b.offset_bottom = k[2] + 60
		b.button_down.connect(func(): _hoch = k[1]); b.button_up.connect(func(): _hoch = 0.0)
	_name = St.text(self, "", 34, St.GOLD, "grenze-500"); _name.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); _name.offset_top = 84; _name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.u.stunde = 12.5; var v = W.dorf("E"); _hin = 1.0
	_dann = func(): _flieg(v.v[0] + 45.0, v.v[1] + 60.0, 20.0, Vector2(v.v[0], v.v[1])); _zeig("Eichenbrück")
func _t_(p: Node, t: String, f: Callable) -> Button: var b := St.taste(p, t, func(): Ton.spiel("ui"); f.call()); b.custom_minimum_size = Vector2(118, 54); b.add_theme_font_size_override("font_size", 20); return b
func _zeig(t: String) -> void: _name.text = t; _nt = 3.5
func _flieg(x: float, z: float, hoch: float, blick: Vector2) -> void:
	if h.kerker: h._raus(); h.held.visible = false; kam.make_current()
	hin(Vector3(x, 0, z)); kam.position = Vector3(x, W.H(x, z) + hoch, z); kam.look_at(Vector3(blick.x, W.H(blick.x, blick.y) + 3.0, blick.y)); yaw = kam.rotation.y; neig = kam.rotation.x
	h.u.stunde = ZEITEN[_zeitn][1]
func _hinein(k: String, n: String) -> void:
	if h.kerker: h._raus()
	if Riesenhoehle.HOEHLEN.has(k): Riesenhoehle.betrete(h, k)
	else: h._rein(k)
	h.held.visible = false; kam.make_current(); ort = h.held.position; kam.position = ort + Vector3(0, 2.2, 0); yaw = h.held.yaw + PI; neig = -0.05; _zeig(n)

# ── Orte ──
func _zu_() -> void:
	for c in [_liste, _karte]: if c: c.queue_free()
	_liste = null; _karte = null
func _orte_auf() -> void:
	var da := _liste != null; _zu_(); if da: return
	_liste = Control.new(); add_child(_liste); _liste.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE); _liste.offset_left = 24 + h.ui.hud.li; _liste.offset_right = _liste.offset_left + 380; _liste.offset_top = 82; _liste.offset_bottom = -16; _liste.mouse_filter = MOUSE_FILTER_STOP
	var t := St.tafel(_liste, "fenster", 380); t.get_meta("tafel").set_anchors_and_offsets_preset(PRESET_FULL_RECT); var v := St.rolle(t, 5)
	var gr := func(n: String): St.titel(v, n, 24)
	var kn := func(n: String, f: Callable): var b := St.taste(v, n, func(): Ton.spiel("ui"); _zu_(); blende(f)); b.custom_minimum_size = Vector2(320, 48); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.mouse_filter = MOUSE_FILTER_PASS
	var o := func(n: String, x: float, z: float, r: float, ho: float): kn.call(n, func(): _flieg(x + r * 0.75, z + r, ho, Vector2(x, z)); _zeig(n))
	gr.call("Große Höhlen"); for k in Riesenhoehle.HOEHLEN: var n: String = Riesenhoehle.HOEHLEN[k].n; kn.call(n, func(): _hinein(k, n))
	gr.call("Städte"); for s in W.info.staedte: o.call(s.name, s.v[0], s.v[1], float(s.r) * 1.05, 42.0)
	gr.call("Dörfer"); for s in W.info.zonen: o.call(s.dorf, s.v[0], s.v[1], float(s.r) * 0.9, 20.0)
	for s in W.info.weiler: o.call(s.name, s.v[0], s.v[1], float(s.get("r", 34.0)) * 1.2, 16.0)
	gr.call("Burgen und Wahrzeichen"); for p in W.info.poi: if p.id in ["eulenfels", "schwanen", "rabenhorst", "donnerfels", "kronburg", "gburg", "burg", "kreis", "hub", "mutter", "friedhof", "koloss", "see", "bucht", "mammut", "moorh", "hexe"]: o.call(str(p.name), p.x, p.z, 42.0 if p.id in ["eulenfels", "schwanen", "rabenhorst", "donnerfels", "kronburg", "gburg", "burg"] else 20.0, 18.0 if p.id != "kreis" else 7.0)
	gr.call("Dungeons"); for k in Kerker.THEMA: if not Riesenhoehle.HOEHLEN.has(k): var n: String = Kerker.THEMA[k].n; kn.call(n, func(): _hinein(k, n))
func _karte_auf() -> void:
	var da := _karte != null; _zu_(); if da: return
	_karte = Control.new(); add_child(_karte); var g := size.y - 104.0; _karte.position = Vector2((size.x - g) * 0.5, 88); _karte.size = Vector2(g, g); _karte.mouse_filter = MOUSE_FILTER_STOP
	var b := TextureRect.new(); b.texture = h.ui.karte; b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; b.mouse_filter = MOUSE_FILTER_IGNORE; _karte.add_child(b); b.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var pu := ColorRect.new(); pu.color = Color(1, 0.35, 0.2); pu.size = Vector2(10, 10); pu.mouse_filter = MOUSE_FILTER_IGNORE; _karte.add_child(pu); var wo: Vector3 = h.oben if h.kerker else ort; pu.position = Vector2(wo.x + W.HALF, wo.z + W.HALF) / (W.HALF * 2.0) * g - Vector2(5, 5)
	_karte.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var p: Vector2 = e.position / g * W.HALF * 2.0 - Vector2(W.HALF, W.HALF); p = p.clamp(Vector2(-1500, -1500), Vector2(1500, 1500)); _zu_(); blende(func(): _flieg(p.x, p.y + 30.0, 24.0, p)))

# ── Steuerung ──
func _unhandled_input(e: InputEvent) -> void:
	if _weg and (e is InputEventScreenTouch or e is InputEventMouseButton) and e.is_pressed() and e.position.y < 110.0: _weg = false; _leiste.visible = true; return
	if e is InputEventScreenTouch:
		if e.pressed:
			_zu_()
			if e.position.x < size.x * 0.42 and not "s" in _finger.values(): _finger[e.index] = "s"; _s0 = e.position; _s = Vector2.ZERO
			else: _finger[e.index] = "b"
		else:
			if _finger.get(e.index, "") == "s": _s = Vector2.ZERO
			_finger.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag:
		if _finger.get(e.index, "") == "s": _s = ((e.position - _s0) / 90.0).limit_length(1.0); queue_redraw()
		else: _dreh(e.relative)
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT and not h.ui.touch: _dreh(e.relative)
func _dreh(d: Vector2) -> void: yaw -= d.x * 0.0042; neig = clampf(neig - d.y * 0.0042, -1.45, 1.3)
func _draw() -> void:
	if _s != Vector2.ZERO or "s" in _finger.values(): draw_circle(_s0, 90, Color(1, 1, 1, 0.07)); draw_arc(_s0, 90, 0, TAU, 48, Color(1, 0.86, 0.6, 0.35), 2.0, true); draw_circle(_s0 + _s * 90.0, 32, Color(1, 0.86, 0.6, 0.35))
func takt(dt: float) -> void:
	_blende_takt(dt); if not is_inside_tree() or h.film != self: return
	_nt -= dt; _name.modulate.a = clampf(_nt, 0.0, 1.0); var v := _s; var ho := _hoch
	if not h.ui.touch: v += Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	kam.rotation = Vector3(neig, yaw, 0); var m: float = TEMPO[tempo][1] * (0.55 if h.kerker else 1.0)
	kam.position += (kam.basis.x * v.x + kam.basis.z * v.y + Vector3(0, ho * 0.6, 0)) * m * dt
	if h.kerker == null: kam.position.x = clampf(kam.position.x, -1500, 1500); kam.position.z = clampf(kam.position.z, -1500, 1500)
	if h.kerker == null: var g: float = W.H(kam.position.x, kam.position.z); kam.position.y = clampf(kam.position.y, g + 0.6, g + 320.0)
	hier(kam.position); if h.kerker: h.held.position.y = minf(kam.position.y - 0.5, h.held.position.y)
	h.u.stunde = ZEITEN[_zeitn][1]; _welt(dt); Ton.lage({"kerker": true, "stueck": h.kerker.musikstueck()} if h.kerker and h.kerker.has_method("musikstueck") else {"gebiet": S.ZID[W.zone(ort.x, ort.z)], "tag": h.u.tag(), "pos": ort}, dt)
func _ende() -> void:
	if h.kerker: h._raus()
	h._leer_alles(); _aus(); h.u.stunde = float(S.d.stunde); h.titel(); h.u.sofort(h.held.position); h.ui.blende()
