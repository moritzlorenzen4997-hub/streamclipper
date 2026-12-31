class_name Vorspann extends Kamfahrt
# Vorspann beim ersten Aufbruch: sieben Bilder aus dem Spiel, ein Erzähler, Musik. Tippen blättert weiter
var _ab: Vector3
var _yaw := 0.0
var _i := -1
var _z := 0.0
var _d := 10.0
var _b := {}
var _text: Label
var _held := false
# Ort, Tageszeit, Kamera von/nach (x, Höhe über Grund, z), Blick von/nach
func _bilder() -> Array:
	var s := _ab; var e = W.dorf("E").v
	return [
		{"o": Vector3(-245, 0, 548), "h": 6.6, "a": Vector3(-290, 11, 592), "b": Vector3(-274, 6.5, 576), "von": Vector3(-245, 6, 548), "zu": Vector3(-245, 3.5, 548)},
		{"o": Vector3(-245, 0, 548), "h": 23.2, "a": Vector3(-245, 13, 566), "b": Vector3(-246, 3.0, 555.5), "von": Vector3(-245, 1.2, 548), "zu": Vector3(-245, 1.0, 548), "blitz": 2.4},
		{"o": Vector3(392, 0, 392), "h": 18.4, "a": Vector3(448, 9, 446), "b": Vector3(420, 5, 436), "von": Vector3(392, 5, 392), "zu": Vector3(392, 4, 392)},
		{"o": Vector3(-545, 0, -505), "h": 0.5, "a": Vector3(-510, 7, -470), "b": Vector3(-528, 3, -482), "von": Vector3(-545, 3, -505), "zu": Vector3(-545, 2, -505)},
		{"o": Vector3(850, 0, -940), "h": 8.2, "a": Vector3(770, 24, -840), "b": Vector3(806, 16, -862), "von": Vector3(850, 16, -940), "zu": Vector3(850, 14, -940)},
		{"o": s, "h": 17.6, "held": true},
		{"o": s, "h": 18.6, "held": true, "ueber": Vector3(e[0], 0, e[1])},
	]
func auf() -> void:
	_ab = h.held.position; _yaw = h.held.yaw; _an(); _b = {}
	for u in 2:
		var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = MOUSE_FILTER_IGNORE; add_child(r); r.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if u == 0 else PRESET_BOTTOM_WIDE)
		if u == 0: r.offset_bottom = 40
		else: r.offset_top = -112
	_text = St.text(self, "", 25, St.PAPIER, "alegreya-500i"); _text.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _text.offset_left = 150; _text.offset_right = -150; _text.offset_top = -106; _text.offset_bottom = -8; _text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b := St.taste(self, "Überspringen", func(): Ton.spiel("ui"); _schluss()); b.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); b.offset_left = -214 - h.ui.hud.re; b.offset_right = -24 - h.ui.hud.re; b.offset_top = 54; b.offset_bottom = 104
	_dann = _naechst; _hin = 1.0
func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed() and _z > 1.2: _z = 0.0; blende(_naechst)
func _naechst() -> void:
	_i += 1; var l := _bilder(); if _i >= l.size(): _ende(); return
	_b = l[_i]; _z = 0.0; _held = _b.has("held"); h.u.stunde = _b.h; h.u.regen = 0.0; var t: String = S.g.film[_i]; _text.text = t; h.held.visible = _held
	if _held: h.held.setz(_ab, _yaw); h.held.st = "frei"
	hin(_b.o); Ton.sprich(t, {"id": "erz", "seed": 0, "hoehe": 0.85}); var len := Ton.mund.stream.get_length() if Ton.mund.playing and Ton.mund.stream else 0.0; _d = maxf(len + 1.5, 4.5 + t.length() * 0.055)
	_stell(0.0)
func _auf(p: Vector3) -> Vector3: return Vector3(p.x, W.H(p.x, p.z) + p.y, p.z)
func _stell(k: float) -> void:
	k = k * k * (3.0 - 2.0 * k) * 0.6 + k * 0.4
	if not _held: kam.position = _auf(_b.a).lerp(_auf(_b.b), k); kam.position.y = maxf(kam.position.y, W.H(kam.position.x, kam.position.z) + 1.0); kam.look_at(_auf(_b.von).lerp(_auf(_b.zu), k)); return
	var p: Vector3 = h.held.position; var v := Vector3(sin(h.held.yaw), 0, cos(h.held.yaw)); var q := v.cross(Vector3.UP)
	if not _b.has("ueber"): kam.position = p + v * lerpf(3.4, 2.3, k) + q * lerpf(1.9, 1.1, k) + Vector3(0, lerpf(0.7, 1.55, k), 0); kam.look_at(p + Vector3(0, lerpf(1.1, 1.5, k), 0))
	else: kam.position = p - v * lerpf(2.6, 7.0, k) - q * 0.7 + Vector3(0, lerpf(1.9, 7.5, k), 0); kam.look_at((p + v * 6.0 + Vector3(0, 1.4, 0)).lerp(_auf(_b.ueber) + Vector3(0, 3, 0), k))
	kam.position.y = maxf(kam.position.y, W.H(kam.position.x, kam.position.z) + 0.5)
func takt(dt: float) -> void:
	_blende_takt(dt); if not is_inside_tree() or h.film != self: return
	Ton.lage({"film": true}, dt); if _i < 0: return
	if _held:
		var hd = h.held; var e := {"lauf": Vector2(0, 0.42), "blick": Vector2.ZERO, "renn": false, "schlag": false, "rolle": false, "magie": false, "trank": false, "aktion": false}; if _i == 5 or _z > 5.0: e.lauf = Vector2.ZERO
		hd.kyaw = _yaw + PI; hd.schritt(dt, e); hd.visible = true; kam.make_current()
	if _b.has("blitz") and _z < _b.blitz and _z + dt >= _b.blitz: h.u.blitz = 1.0; Ton.spiel("thunder"); h.fx("schatten", _auf(Vector3(-245, 1.4, 548)))
	_z += dt; _stell(clampf(_z / _d, 0.0, 1.0)); _welt(dt)
	if _z > _d: _z = 0.0; blende(_schluss_ruhig if _i == 6 else _naechst)
func _schluss() -> void: _dann = _ende; _hin = 1.0
func _schluss_ruhig() -> void: _ende()
func _ende() -> void:
	Ton.still(); h.held.setz(_ab, _yaw); h.u.stunde = 9.0; h.oben = h.held.position; h.u.sofort(h.oben); _aus(); h.zustand = "spiel"; h.ui.los(); h.ui.blende()
	if not h.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	S.sag("Folge der Königsstraße nach Eichenbrück", "auftrag"); h.sichern()
