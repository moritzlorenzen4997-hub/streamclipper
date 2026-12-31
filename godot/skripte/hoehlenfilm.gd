class_name Hoehlenfilm extends Kamfahrt
# Ereignisse in den Riesenhöhlen: der Brückensturz im Moosdom und das brechende Eis im Himmelsbruch
var k_                       # Höhle
var art := ""
var _z := 0.0
var _teil := 0
var _p0 := Vector3.ZERO
var _v := Vector3.FORWARD
var _teile := []
var _lage := {}
var _satz: Label
var _balken := []
var _b := 0.0

func auf(hoehle, was: String, platten := []) -> void:
	k_ = hoehle; art = was; _teile = platten; var hd = h.held; _p0 = hd.position; _v = Vector3(sin(hd.yaw), 0, cos(hd.yaw)); hd.tempo = 0.0; hd.stoss = Vector3.ZERO; hd.st = "frei"; hd.luft = 0.0; hd.fig.rotation.y = hd.yaw
	_an(); _dunkel = 0.0; hd.visible = true; if h.hund: h.hund.visible = true
	for u in 2:
		var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = MOUSE_FILTER_IGNORE; add_child(r); r.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if u == 0 else PRESET_BOTTOM_WIDE); _balken.append(r)
	_satz = St.text(self, "", 27, St.PAPIER, "alegreya-500i"); _satz.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _satz.offset_left = 150; _satz.offset_right = -150; _satz.offset_top = -68; _satz.offset_bottom = -8; _satz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _satz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _satz.modulate.a = 0.0
	var t := St.taste(self, "Überspringen", func(): Ton.spiel("ui"); _ende()); t.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); t.offset_left = -214 - h.ui.hud.re; t.offset_right = -24 - h.ui.hud.re; t.offset_top = 84; t.offset_bottom = 134
	_lage = {"stueck": "J", "gebiet": h.gebiet, "tag": h.u.tag(), "kerker": true, "kampf": false, "gefahr": 0.8}
	if art == "sturz": Ton.spiel("bruecke_reisst", 1.1); Ton.stinger("gefahr"); Input.vibrate_handheld(300)
	else: Ton.spiel("tiefe_ruft", 1.0)
	_stell(0.0)
func _sag(t: String) -> void: _satz.text = t
func _quer() -> Vector3: return Vector3(_v.z, 0, -_v.x)
func _ruck(n: float) -> Vector3: return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * n
func takt(dt: float) -> void:
	_blende_takt(dt); Ton.lage(_lage, dt); _z += dt; _b = move_toward(_b, 1.0, dt * 2.0); var hd = h.held; _balken[0].offset_bottom = 76.0 * _b; _balken[1].offset_top = -76.0 * _b; _satz.modulate.a = move_toward(_satz.modulate.a, 1.0 if _satz.text != "" else 0.0, dt * 2.5)
	hd.fig.schritt(dt); _welt(dt); if h.film != self: return
	if is_instance_valid(k_): k_._bild_takt(hd.position, dt)
	if art == "sturz": _sturz(dt)
	else: _eis(dt)
	if h.film == self: _stell(dt)

# ── Moosdom: die Brücke reißt, der Held fällt und wacht unten auf ──
var _nr := -1
func _sturz(dt: float) -> void:
	var hd = h.held
	match _teil:
		0:
			hd.fig.spiel("steh"); for i in _teile.size(): var s: Array = _teile[i]; s[6].position = Vector3(s[0], s[1] - 0.18 * _z * (0.5 + 0.5 * sin(i * 2.0)), s[2]) + _ruck(0.025 + 0.02 * _z); s[6].rotation = Vector3(0.05 * _z * sin(i * 1.7), 0, 0.06 * _z * cos(i * 2.3))
			var n := int(_z * 4.0); if n != _nr: _nr = n; var s: Array = _teile[randi() % _teile.size()]; h.fx("staub", Vector3(s[0] + randf_range(-1, 1), k_.Y + s[1], s[2]))
			if _z > 1.7: _teil = 1; _z = 0.0; Ton.spiel("sturzwind", 1.0); Ton.spiel("bruch_stein", 1.0); Input.vibrate_handheld(500); hd.fig.in_zeit("treffer", 1.9)
		1:
			hd.position = _p0 + _v * _z * 1.2 + Vector3(0, -minf(4.9 * _z * _z, 22.0), 0); hd.fig.rotation.x = -0.5 * minf(_z, 1.4)
			for i in _teile.size(): var s: Array = _teile[i]; var t := maxf(0.0, _z - 0.10 * absf(i - _teile.size() * 0.5) * 0.6); s[6].position = Vector3(s[0] + sin(i * 3.1) * t * 1.3, s[1] - 0.3 - 4.9 * t * t, s[2] + cos(i * 2.2) * t); s[6].rotation = Vector3(t * 1.4 * sin(s[2]), t * 0.5, t * 1.7 * cos(s[2] * 1.7))
			if _z > 1.35: _hin = 1.0
			if _z > 2.0:
				_teil = 2; _z = 0.0; _dunkel = 1.0; hd.fig.rotation.x = 0.0; Ton.spiel("platsch", 1.0); Ton.spiel("fall_schwer", 1.0); _unten()
		2: if _z > 1.3: _teil = 3; _z = 0.0; _hin = 0.0; _sag("Dein Kopf dröhnt. Irgendwo tropft Wasser.")
		3:
			if _z > 2.7: _teil = 4; _z = 0.0; hd.fig.spiel("steh", 1.1); _sag("Weit über dir schwingen die abgerissenen Seile.")
		4: if _z > 3.4: _ende()
func _unten() -> void:
	k_ = Riesenhoehle.wechsle(h, "moosgrund", 13.0); var hd = h.held; _p0 = hd.position; hd.yaw = 0.0; hd.fig.rotation = Vector3.ZERO; _v = Vector3(0, 0, 1); kam.make_current(); hd.visible = true
	hd.fig.spiel("tod", 1.0); hd.fig.ap.seek(hd.fig.dauer("tod") - 0.03, true); _lage.stueck = "G"; _teile = []

# ── Himmelsbruch: unter dem Eis zieht etwas Großes vorbei ──
func _eis(_dt: float) -> void:
	h.held.fig.spiel("steh"); var q := _quer()
	match _teil:
		0:
			var u := _z / 3.4; k_.bestie_(_p0 - q * lerpf(26.0, -30.0, u) - _v * lerpf(7.0, -4.0, u), q, smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.8, u)); if _z > 1.0: _sag("Unter dir bewegt sich ein Schatten. Er hört nicht auf.")
			if _z > 3.4: _teil = 1; _z = 0.0; _sag("Lauf!"); Ton.spiel("eis_bricht", 1.1); Ton.spiel("roar", 0.8, -0.35); Input.vibrate_handheld(400)
		1:
			k_.front_(lerpf(224.0, 230.0, _z / 1.9)); if int(_z * 5.0) != _nr: _nr = int(_z * 5.0); k_.schollen_(Vector3(_p0.x + randf_range(-9, 9), _p0.y, 226.0 + _z * 3.0), 3); Ton.spiel("eis_kracht", 0.8)
			if _z > 1.9: _ende()
func _stell(_dt: float) -> void:
	var q := _quer(); var hp: Vector3 = h.held.position
	if art == "sturz":
		match _teil:
			0: var u := smoothstep(0.0, 1.7, _z); kam.position = _p0 + _v * lerpf(4.6, 3.6, u) + q * lerpf(2.2, 1.2, u) + Vector3(0, lerpf(2.3, 1.0, u), 0) + _ruck(0.02 + 0.03 * _z); kam.look_at(_p0 + Vector3(0, 1.15, 0)); kam.fov = 55.0
			1: kam.position = _p0 + _v * -0.6 + q * 0.7 + Vector3(0, 3.2 - minf(1.9 * _z * _z, 5.0), 0) + _ruck(0.03); kam.look_at(hp + Vector3(0, 0.6, 0), _v); kam.fov = 62.0
			3: var u := smoothstep(0.0, 2.7, _z); kam.position = _p0 + q * lerpf(2.6, 2.2, u) + _v * lerpf(1.4, 0.2, u) + Vector3(0, lerpf(0.35, 0.8, u), 0); kam.look_at(_p0 + Vector3(0, 0.35, 0)); kam.fov = 48.0
			4: var u := smoothstep(0.0, 2.8, _z); kam.position = _p0 - _v * 3.4 + q * 0.9 + Vector3(0, 0.55, 0); kam.look_at(_p0 + _v * 2.0 + Vector3(0, lerpf(1.3, 7.5, u), 0)); kam.fov = 62.0
	else:
		match _teil:
			0: var u := smoothstep(0.0, 3.2, _z); kam.position = _p0 - _v * lerpf(3.0, 5.5, u) + q * 1.0 + Vector3(0, lerpf(3.0, 11.0, u), 0); kam.look_at(_p0 + _v * 1.2); kam.fov = 58.0
			1: kam.position = _p0 + _v * 3.4 + q * 1.3 + Vector3(0, 1.0, 0) + _ruck(0.04); kam.look_at(_p0 - _v * 4.0 + Vector3(0, 1.0, 0)); kam.fov = 58.0
func _ende() -> void:
	if h.film != self: return
	var hd = h.held
	if art == "sturz":
		if _teil < 2: _unten()
		hd.fig.rotation.x = 0.0; hd.fig.spiel("steh"); S.sag("Moosgrund", "gross"); S.sag("Du lebst. Such dir einen Weg zurück nach oben.", "auftrag"); S.d.hp = maxf(1.0, S.d.hp - S.max_hp() * 0.12) if S.d.hp > S.max_hp() * 0.3 else S.d.hp
	else: k_.flucht_()
	hd.kyaw = hd.yaw + PI; hd.kpitch = 0.14; hd.schutz = 1.2; _aus(); h.zustand = "spiel"; h.ui.los(); if art == "sturz": h.sichern()
	if not h.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
