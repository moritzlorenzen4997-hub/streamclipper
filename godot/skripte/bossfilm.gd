class_name Bossfilm extends Kamfahrt
# Auftritt eines großen Endgegners: erst sieht man, wie klein der Held davorsteht, dann den Gegner aus der Nähe, dann geht es los
const TITEL := {
	"einauge": "Hauptmann der Straßenräuber", "rankenmutter": "Was unter den Blumen schläft", "gloeckner": "Er läutet für alle", "koloss": "Das Herz im Berg", "frostkoenig": "Der letzte Winter",
	"hagen": "Eigentümer. Angeblich.", "grossmutter": "Älter als der Wald", "grimbold": "Herr über neunzig Fässer", "borstenkoenig": "Gekrönt im Schlamm", "honigtatze": "Mutter, wütend", "wurzel": "Der Schlaf unter dem Grab",
	"suesse": "Alle bleiben", "gaertnerin": "Sie jätet gründlich", "sporenfuerst": "Er wächst noch", "ertrunkene": "Sie wartet im warmen Wasser", "graf": "Zwölf Duelle, elf Siege", "aebtissin": "Hüterin der Schädel",
	"leerseite": "Bibliothekar ohne Gesicht", "kerkermeister": "Die Besuchszeit ist vorbei", "kerkergeist": "Kein Stahl kann ihn halten", "alter": "Er gräbt noch immer", "schmelzer": "Das Feuer ging nie aus", "kristall": "Tausend Gesichter, alle deins", "aufgeschoben": "Er stirbt morgen",
	"mundschenk": "Er serviert kalt", "winterpriester": "Der Schnee betet mit", "moosvater": "Hüter des Moosdoms", "nebelmutter": "Sie zählt ihre Kinder", "himmelswaechter": "Hüter des Himmelsbruchs", "graumaul": "Der Leitwolf"}
var w
var _z := 0.0
var _teil := 0
var _lage := {}
var _name: Label
var _unter: Label
var _satz: Label
var _strich: ColorRect
var _oben_: ColorRect
var _unten_: ColorRect
var _taste: Button
var _bruell := false
var _seite := 1.0
var _dreh := 0.0            # Winkel, aus dem der Gegner frei zu sehen ist
static func moeglich(boss) -> bool:
	return not boss.a.has("klein") and TITEL.has(boss.art) and boss.h.zustand == "spiel" and not boss.h.gast and Gilde.menschen().size() <= 1 and not boss.art in S.d.get_or_add("auftritt", [])
func auf(boss) -> void:
	w = boss; S.d.get_or_add("auftritt", []).append(w.art); var hd = h.held; var v: Vector3 = w.position - hd.position; hd.yaw = atan2(v.x, v.z); hd.fig.rotation.y = hd.yaw; hd.tempo = 0.0; hd.stoss = Vector3.ZERO; hd.wehr = 0
	_an(); _dunkel = 0.0; hd.visible = true; if h.hund: h.hund.visible = true
	kam.fov = 52.0; w.yaw = atan2(-v.x, -v.z); w.fig.rotation.y = w.yaw
	for u in 2:
		var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = MOUSE_FILTER_IGNORE; add_child(r); r.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if u == 0 else PRESET_BOTTOM_WIDE)
		if u == 0: _oben_ = r
		else: _unten_ = r
	_name = St.text(self, w.a.n, 74, St.PAPIER, "grenze-700", false); _name.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); _name.offset_left = 74; _name.offset_top = -236; _name.offset_bottom = -150; _name.offset_right = 1100; _name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); _name.add_theme_constant_override("shadow_offset_y", 3)
	_strich = ColorRect.new(); _strich.color = St.GOLD; _strich.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_strich); _strich.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); _strich.offset_left = 78; _strich.offset_top = -148; _strich.offset_bottom = -145; _strich.offset_right = 78
	_unter = St.text(self, TITEL.get(w.art, ""), 28, St.GOLD, "alegreya-500i", false); _unter.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); _unter.offset_left = 78; _unter.offset_top = -142; _unter.offset_bottom = -100; _unter.offset_right = 1000
	_satz = St.text(self, "", 25, St.PAPIER, "alegreya-500i"); _satz.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); _satz.offset_left = 150; _satz.offset_right = -150; _satz.offset_top = -66; _satz.offset_bottom = -8; _satz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _satz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for l in [_name, _unter, _satz]: l.modulate.a = 0.0
	_taste = St.taste(self, "Überspringen", func(): Ton.spiel("ui"); _ende()); _taste.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT); _taste.offset_left = -214 - h.ui.hud.re; _taste.offset_right = -24 - h.ui.hud.re; _taste.offset_top = 84; _taste.offset_bottom = 134
	var gut := -1.0      # Schulterblick: die Seite nehmen, von der kein Pfeiler den Gegner verdeckt
	for g in [1.0, -1.0, 0.45, -0.45, 1.5, -1.5]:
		var a: Vector3 = hd.position + Vector3(0, 1.7, 0) - v.normalized() * 3.0 + _quer(v) * 1.6 * g; var f := _weg(hd.position + Vector3(0, 1.7, 0), _quer(v) * 1.6 * g); var z := _mitte() - a; z.y = 0.0
		for k in 24: if _pfeiler(a + z * (k / 24.0) * 0.93): f -= 0.2
		if f > gut + 0.05: gut = f; _seite = g
	var best := -1.0
	for g in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
		var f := 9.0; for k in [-0.55, -0.15, 0.25]: f = minf(f, _weg(_mitte(), (-v.normalized()).rotated(Vector3.UP, k * signf(_seite) + g) * _radius()))
		if f > best + 0.12: best = f; _dreh = g
		if f > 0.95: break
	_lage = {"stueck": h.kerker.musikstueck() if h.kerker != null else "", "gebiet": h.gebiet, "tag": h.u.tag(), "kerker": h.kerker != null, "kampf": true, "gefahr": 1.0}; Ton.stinger("schreck2" if ResourceLoader.exists("res://assets/ton/stinger_schreck2.ogg") else "fund"); _stell()
func _quer(v: Vector3) -> Vector3: return Vector3(v.z, 0, -v.x).normalized()
func _zu(q: Vector3) -> bool:
	if h.kerker: return h.kerker.wand(q)
	return q.y < W.H(q.x, q.z) + 0.35 or not W.frei(q.x, q.z, 0.25)
# so weit kommt die Kamera von a in Richtung v, ohne in einer Wand zu stecken
func _weg(a: Vector3, v: Vector3) -> float:
	var n := maxi(2, int(v.length() / 0.25)); for i in range(1, n + 1): if _zu(a + v * (float(i) / n)): return maxf(0.0, float(i - 2) / n)
	return 1.0
func _hoch() -> float: return clampf(float(w.a.get("h", 2.4)), 1.6, 6.0)
func _mitte() -> Vector3: return w.position + Vector3(0, _hoch() * 0.62, 0)
func _radius() -> float: return _hoch() * 1.05 + float(w.rad) * 2.6 + 1.0
func _pfeiler(q: Vector3) -> bool:
	if h.kerker: var r: Vector3 = h.kerker.schieb(Vector3(q.x, h.held.position.y, q.z), 0.35); return Vector2(r.x - q.x, r.z - q.z).length() > 0.02
	return not W.frei(q.x, q.z, 0.3)
func _von(a: Vector3, v: Vector3) -> Vector3:
	var p := a + v * _weg(a, v)
	if h.kerker and not (h.kerker is Riesenhoehle and h.kerker.tief(p.x, p.z)): p.y = maxf(p.y, h.kerker.boden(p.x, p.z) + 0.3)
	return p
func _stell() -> void:
	var hd = h.held; var hp: Vector3 = hd.position; var bp: Vector3 = w.position; var v := bp - hp; v.y = 0; var d := v.length(); v = v.normalized(); var q := _quer(v) * _seite; var hoch := _hoch()
	if _teil == 0:      # über die Schulter: Größe zeigen
		var k := smoothstep(0.0, 2.6, _z); kam.position = _von(hp + Vector3(0, 1.7, 0), -v * lerpf(3.6, 2.4, k) + q * lerpf(2.0, 1.2, k) + Vector3(0, lerpf(-0.9, 0.5, k), 0)); kam.look_at(hp + v * d * 0.8 + Vector3(0, lerpf(0.8, hoch * 0.6, k), 0)); kam.fov = 52.0
	elif _teil == 1:    # Umlauf um den Gegner
		var k := clampf(_z / 4.4, 0.0, 1.0); var w_ := lerpf(-0.60, 0.25, k * k * (3.0 - 2.0 * k)) * signf(_seite) + _dreh; var r := _radius(); var m := _mitte(); kam.position = _von(m, (-v).rotated(Vector3.UP, w_) * r * lerpf(1.12, 0.92, k) + Vector3(0, hoch * lerpf(-0.36, 0.05, k), 0)); kam.look_at(m); kam.look_at(m + Vector3(0, hoch * 0.04, 0) - kam.basis.x * r * 0.24); kam.fov = 46.0
	else:               # der Held macht sich bereit
		var k := smoothstep(0.0, 1.5, _z); kam.position = _von(hp + Vector3(0, 1.45, 0), v * lerpf(2.6, 2.1, k) + q * 0.9 + Vector3(0, -0.35, 0)); kam.look_at(hp + Vector3(0, 1.4, 0)); kam.fov = 44.0
	if _bruell and _teil == 1 and _z < 3.4: kam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.035 * hoch * 0.4
func takt(dt: float) -> void:
	if not is_instance_valid(w) or not w.lebt(): _ende(); return
	_blende_takt(dt); Ton.lage(_lage, dt); _z += dt; var hd = h.held; hd.fig.spiel("steh" if _teil < 2 or not hd.fig.hat("wehr") else "wehr"); hd.fig.schritt(dt); _welt(dt); if h.kerker is Riesenhoehle: h.kerker._bild_takt(hd.position, dt)
	var b := minf(1.0, (_z if _teil == 0 else 9.0) * 1.6); if _teil == 2: b = 1.0 - smoothstep(1.0, 1.5, _z)
	_oben_.offset_bottom = 76.0 * b; _unten_.offset_top = -76.0 * b
	match _teil:
		0:
			w.fig.spiel("steh"); if _z > 2.8: _teil = 1; _z = 0.0
		1:
			if _z > 0.9 and not _bruell:
				_bruell = true; w.fig.in_zeit(w.tak._clip(["jubel", "slam", "magie", "zwei", "angriff2", "angriff", "hieb"]), 1.7); Ton.bei("roar", w.position, 1.4); var f: Color = Zuege.FARBE.get(w.a.get("zone", "stein"), Color.WHITE); h.glanz.glueh(w.position + Vector3(0, 1.2, 0), f, 7.0, 2.0, 14.0); h.fx("staub", w.position); Input.vibrate_handheld(250)
				var t: String = Endgegner.BOSS[w.art].rede[0]; _satz.text = t; Ton.ruf(w, t)
			if _z > 2.7: w.fig.spiel("steh")
			_name.modulate.a = smoothstep(0.9, 1.5, _z) * (1.0 - smoothstep(4.2, 4.6, _z)); _unter.modulate.a = smoothstep(1.4, 2.0, _z) * (1.0 - smoothstep(4.2, 4.6, _z)); _satz.modulate.a = _name.modulate.a; _strich.offset_right = 78 + _name.get_minimum_size().x * smoothstep(1.0, 1.9, _z) * (1.0 - smoothstep(4.2, 4.6, _z))
			if _z > 4.7: _teil = 2; _z = 0.0; Ton.bei("ziehen" if ResourceLoader.exists("res://assets/ton/ziehen.ogg") else "swing", hd.position, 0.8)
		2: if _z > 1.5: _ende(); return
	_stell()
func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey) and e.is_pressed() and _z > 0.8 and _teil < 2:
		_teil += 1; _z = 0.0; _strich.offset_right = 78
		for l in [_name, _unter, _satz]: l.modulate.a = 0.0
func _ende() -> void:
	if h.film != self: return
	h.held.kyaw = h.held.yaw + PI; h.held.kpitch = 0.12; h.held.schutz = 1.0; _aus(); h.zustand = "spiel"; h.ui.los(); if is_instance_valid(w): w.cd = maxf(w.cd, 0.9)
	if not h.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
