class_name Blickfilm extends Kamfahrt
# Kurzer Blick auf ein großes Ereignis: vom Helden aus hinüber, die Welt läuft weiter. Tippen bricht ab
var _z := 0.0
var _d := 2.0
var _q := Vector3.ZERO
var _a := Vector3.ZERO
var _satz: Label
var _bk := []
var _lage := {}
func zeig(q: Vector3, dauer: float, text: String, hoch: float) -> void:
	_q = q; _d = dauer; var hd := h.held; var v := q - hd.position; v.y = 0; v = v.normalized(); hd.tempo = 0.0; hd.stoss = Vector3.ZERO
	_an(); _dunkel = 0.0; hd.visible = true; if h.hund: h.hund.visible = true
	var se := Vector3(v.z, 0, -v.x); _a = hd.position - v * 3.4 + se * 1.5 + Vector3(0, 1.3 + hoch * 0.12, 0); _a.y = maxf(_a.y, W.H(_a.x, _a.z) + 0.5); if not W.frei(_a.x, _a.z, 0.3): _a = hd.position - v * 1.6 + Vector3(0, 2.1, 0)
	for u in 2: var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = MOUSE_FILTER_IGNORE; add_child(r); r.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if u == 0 else PRESET_BOTTOM_WIDE); _bk.append(r)
	_satz = St.text(self, text, 27, St.PAPIER, "alegreya-500i"); _satz.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _satz.offset_left = 150; _satz.offset_right = -150; _satz.offset_top = -68; _satz.offset_bottom = -8; _satz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _satz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kam.position = _a; kam.fov = 60.0; kam.look_at(q); _lage = {"gebiet": h.gebiet, "tag": h.u.tag(), "kampf": false, "stueck": "J", "regen": h.u.regen}
func takt(dt: float) -> void:
	_blende_takt(dt); _z += dt; Ton.lage(_lage, dt); var b := minf(1.0, minf(_z * 4.0, (_d - _z) * 5.0)); _bk[0].offset_bottom = 70.0 * b; _bk[1].offset_top = -70.0 * b; _satz.modulate.a = b
	h.held.fig.spiel("steh"); h.held.fig.schritt(dt); _welt(dt); h.wetter.schritt(dt); h.zerst.schritt(dt); h.glanz.schritt(dt); h.ereig.schritt(dt); if h.film != self: return
	var z := _q; if h.ereig.id == "stern" and h.ereig.s == 0 and h.ereig.x.has("k"): z = (h.ereig.x.k as Node3D).position
	elif h.ereig.id == "lawine": z = _q + h.ereig._v * maxf(0.0, h.ereig.x.w + 50.0); z.y = W.H(z.x, z.z) + 2.0
	kam.position = _a + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02; kam.basis = kam.basis.slerp(Basis.looking_at(z - _a), minf(1.0, dt * 6.0)).orthonormalized(); kam.fov = lerpf(60.0, 46.0, smoothstep(0.0, _d, _z))
	if _z >= _d: _ende()
func _unhandled_input(e: InputEvent) -> void: if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed() and _z > 0.6: _ende()
func _ende() -> void:
	if h.film != self: return
	h.held.schutz = 0.6; _aus(); h.zustand = "spiel"; h.ui.los(); if not h.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
