extends Control
# Anzeige im Spiel. Jedes Teil ist ein eigener Knoten und wird nur neu gezeichnet, wenn sich sein Wert ändert.
const St := preload("res://skripte/ui_stil.gd")
var ui: Ui
var h: Haupt
var links: Control; var saft := []; var stand := [1.0, 1.0]; var nach := [1.0, 1.0]; var _alt := {}
var kompass: Control; var band: ColorRect; var marken := []; var ziel_l: Label
var auf: Control; var auf_n: Label; var auf_t: Label
var kn := {}                 # Name -> Knopf
var knuepp: Control
var schwebe: Control
var karten := []             # Meldungen
var gross: Control; var gr_n: Label; var gr_u: Label; var gross_t := 0.0; var gross_d := 3.2
var boss: Control
var wund: Control; var fluch: ColorRect; var schwarz: ColorRect; var blitz: ColorRect
var fps: Label
var kombo: Control; var _kombo := 0; var _kombo_t := 0.0
var akt_l: Label; var akt_p: PanelContainer
var wutring: Control
var pustering: Control
# Minikarte: Bild mit Suchkreis im Shader, Zeichen darüber
var mini: ColorRect; var mini_z: Control; var _mt := 0.0
const MR := 66.0             # Halbmesser in Bildpunkten
var MW := 85.0               # Halbmesser in Metern
var kopf: Control            # alles, was im Gespräch verschwindet
var li := 0.0; var re := 0.0 # Kameraloch und runde Ecken
var _takt := 0.0; var _orte := []; var _nah := []; var _gebiet := ""; var _ort := ""; var _warsicht := false; var _haltt := 0.0

class Knopf extends Control:
	var St := load("res://skripte/ui_stil.gd"); var art: String; var r := 40.0; var an := false; var bild := ""; var zahl := ""; var cd := 0.0; var grau := false; var hell := 0.0; var leer := false
	func _init(a: String) -> void: art = a; mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void:
		var z := Vector2.ZERO; var f := Color(1.25, 1.2, 1.1) if an else Color.WHITE; var zauber := art in ["magie", "zauber1", "zauber2"]; var s := 0.95 if an else 1.0
		if hell > 0.0: St.mal(self, "schein", z, r * 2.46, Color(1.0, 0.80, 0.42, hell))
		if zauber:
			if leer: draw_circle(z, r * 0.88, Color(0.04, 0.035, 0.05, 0.62)); St.mal(self, "i_plus", z, r * 0.62, Color(1, 1, 1, 0.30))
			else:
				St.rund(self, bild, z, r * 0.88 * s, Color(0.34, 0.36, 0.50) if grau else f)
				if cd > 0.0: St.tortenstueck(self, z, r * 0.86, cd, Color(0.02, 0.015, 0.04, 0.74)); draw_arc(z, r * 0.80, -PI / 2, -PI / 2 + (1.0 - cd) * TAU, 40, Color(0.85, 0.62, 1.0, 0.95), 3.0, true)
			St.mal(self, "ring", z, r * 2.24 * s, Color(f, 0.65 if leer else 1.0))
			if zahl != "": _z(zahl, z + Vector2(0, 9), 27, true)
		elif art == "element": load("res://skripte/ball.gd").zeichen(self, z, r * 0.92 * s, bild)
		elif art == "schlag":
			St.mal(self, "knopf_gross", z, r * 2.16 * s, Color(f, 0.94)); St.mal(self, bild, z, r * 1.36 * s, f)
		elif art == "trank":
			St.mal(self, "knopf", z, r * 2.24 * s, Color(f, 0.94)); St.mal(self, bild, z, r * 1.40 * s, Color(0.4, 0.4, 0.45) if grau else f); draw_circle(z + Vector2(r * 0.66, r * 0.62), 13.5, Color(0.06, 0.04, 0.04, 0.92)); draw_arc(z + Vector2(r * 0.66, r * 0.62), 13.5, 0, TAU, 24, Color(0.80, 0.60, 0.30), 1.5, true); _z(zahl, z + Vector2(r * 0.66, r * 0.62 + 6.5), 18, true)
		else:
			St.mal(self, "knopf_klein" if r < 36 else "knopf", z, r * 2.24 * s, Color(f, 0.94))
			if art == "sprung":      # Stiefelsprung: zwei Winkel über einem Bogen
				for u in 2: var fa := Color(0.05, 0.03, 0.03, 0.9) if u == 0 else Color(1.0, 0.88, 0.58) * f; var b := 11.0 if u == 0 else 6.0; for y in [-0.36, -0.06]: draw_polyline([z + Vector2(-0.34, y + 0.24) * r, z + Vector2(0, y - 0.08) * r, z + Vector2(0.34, y + 0.24) * r], fa, b, true)
				for u in 2: draw_arc(z + Vector2(0, r * 0.98), r * 0.62, -PI * 0.78, -PI * 0.22, 18, Color(0.05, 0.03, 0.03, 0.9) if u == 0 else Color(0.80, 0.62, 0.36) * f, 9.0 if u == 0 else 4.5, true)
			elif art == "pferd": Pferd.hufeisen(self, z, r * 0.50 * s, f)
			else: St.mal(self, bild, z, r * (1.04 if r < 36 else 1.16) * s, f)
	func _z(t: String, p: Vector2, g: int, mitte := false) -> void:
		var f: Font = St.schrift("alegreya-700"); if mitte: p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x * 0.5
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, 6, Color(0, 0, 0, 0.9)); draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, Color(1, 0.97, 0.9))

func _init(u: Ui) -> void: ui = u; h = u.h
func _teil(p: Node, f: Callable) -> Control: var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(c); c.draw.connect(f.bind(c)); return c
func _farbe(p: Node, c: Color) -> ColorRect: var r := ColorRect.new(); r.color = c; r.mouse_filter = MOUSE_FILTER_IGNORE; r.visible = false; p.add_child(r); r.set_anchors_and_offsets_preset(PRESET_FULL_RECT); return r
func _schild(p: Node, gr: int, c: Color, f := "", mitte := false) -> Label:
	var l := St.text(p, "", gr, c, f, false); l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.85)); l.add_theme_constant_override("outline_size", 6)
	if mitte: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wund = _teil(self, _m_wund); wund.visible = false; fluch = _farbe(self, Color(0.2, 0.0, 0.3)); schwebe = _teil(self, _m_schwebe); schwebe.visible = false
	kopf = Control.new(); kopf.mouse_filter = MOUSE_FILTER_IGNORE; add_child(kopf); kopf.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 2:
		var c := ColorRect.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shader/ui_saft.gdshader"); m.set_shader_parameter("rausch", load("res://assets/ui/rauschen.png")); m.set_shader_parameter("tief", [Color(0.34, 0.012, 0.012), Color(0.13, 0.03, 0.36)][i]); m.set_shader_parameter("hell", [Color(0.98, 0.16, 0.09), Color(0.62, 0.30, 1.0)][i]); c.material = m; kopf.add_child(c); saft.append(c)
	links = _teil(kopf, _m_links)
	band = ColorRect.new(); band.mouse_filter = MOUSE_FILTER_IGNORE; var bm := ShaderMaterial.new(); bm.shader = load("res://shader/ui_kompass.gdshader"); bm.set_shader_parameter("band", load("res://assets/ui/kompass.png")); band.material = bm; kopf.add_child(band); kompass = _teil(kopf, _m_kompass)
	for i in 5: var t := St.zeichen(kompass, "i_auftrag" if i == 0 else "i_ort", 26.0 if i == 0 else 19.0); t.size = t.custom_minimum_size; t.visible = false; marken.append(t)
	ziel_l = _schild(kopf, 17, Color(1, 0.94, 0.80), "", true)
	auf = _teil(kopf, _m_auf); auf_n = _schild(auf, 18, St.GOLD, "alegreya-700"); auf_t = _schild(auf, 16, Color(0.97, 0.93, 0.86)); auf_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mini = ColorRect.new(); mini.mouse_filter = MOUSE_FILTER_IGNORE; mini.size = Vector2(MR, MR) * 2.0; var mm := ShaderMaterial.new(); mm.shader = load("res://shader/ui_minikarte.gdshader"); mm.set_shader_parameter("karte", ui.karte); mini.material = mm; kopf.add_child(mini); mini_z = _teil(kopf, _m_mini); mini.visible = false; mini_z.visible = false
	boss = _teil(kopf, _m_boss); boss.visible = false
	knuepp = _teil(kopf, _m_knuepp); knuepp.visible = false
	for n in ["schlag", "rolle", "magie", "zauber1", "zauber2", "trank", "aktion", "element", "held", "karte", "pause", "lager", "pferd", "sprung"]: var k := Knopf.new(n); kopf.add_child(k); kn[n] = k
	kn.rolle.bild = "i_rolle"; kn.trank.bild = "st_trank"; kn.pause.bild = "i_menue"; kn.karte.bild = "i_karte"; kn.held.bild = "i_beutel"; kn.lager.bild = "i_flamme"
	pustering = _teil(kn.rolle, _m_pustering); wutring = _teil(kn.schlag, _m_wutring); kombo = _teil(kn.schlag, _m_kombo); kombo.visible = false
	akt_p = PanelContainer.new(); akt_p.add_theme_stylebox_override("panel", St.Rahmen.new("karte9", 20, Vector4(14, 4, 14, 5))); akt_p.mouse_filter = MOUSE_FILTER_IGNORE; kopf.add_child(akt_p); akt_l = St.text(akt_p, "", 19, St.PAPIER, "", false); akt_p.visible = false
	fps = _schild(kopf, 16, St.PAPIER)
	gross = _teil(self, func(_c): pass); gr_n = _schild(gross, 44, Color(1, 0.88, 0.62), "grenze-700", true); gr_n.add_theme_constant_override("outline_size", 10); St.linie(gross); gr_u = _schild(gross, 20, St.PAPIER, "", true); gross.visible = false
	blitz = _farbe(self, Color.WHITE); schwarz = _farbe(self, Color.BLACK)
	resized.connect(_lege); _lege()

# ── Anordnung ──
func _lege() -> void:
	var g := size; if g.x < 10: return
	li = 0.0; re = 0.0; var w := Vector2(DisplayServer.window_get_size()); var s := DisplayServer.get_display_safe_area()
	if OS.has_feature("mobile") and w.x > 0 and s.size.x > 0: li = clampf(s.position.x / w.x * g.x, 0.0, 70.0); re = clampf((w.x - s.end.x) / w.x * g.x, 0.0, 70.0)
	links.position = Vector2(20 + li * 0.75, 14); saft[0].position = links.position + Vector2(103, 19); saft[0].size = Vector2(224, 19); saft[1].position = links.position + Vector2(94, 52); saft[1].size = Vector2(189, 14)
	for i in 2: saft[i].material.set_shader_parameter("mass", saft[i].size)
	kompass.position = Vector2(g.x * 0.5, 10); band.position = Vector2(g.x * 0.5 - 154, 14); band.size = Vector2(308, 21); ziel_l.position = Vector2(g.x * 0.5 - 220, 47); ziel_l.size = Vector2(440, 24)
	auf.position = Vector2(26 + li * 0.75, 136); auf_n.position = Vector2(28, 0); auf_t.position = Vector2(28, 21); auf_t.size = Vector2(300, 0); boss.position = Vector2(g.x * 0.5, 92); fps.position = Vector2(g.x - 330 - re, 60)
	gross.position = Vector2(g.x * 0.5, g.y * 0.215); gr_n.position = Vector2(-500, -34); gr_n.size = Vector2(1000, 60); gross.get_child(1).position = Vector2(-150, 26); gross.get_child(1).size = Vector2(300, 18); gr_u.position = Vector2(-400, 42); gr_u.size = Vector2(800, 30); _knopflage(); wund.queue_redraw()
	mini_z.position = Vector2(g.x - 100 - re * 0.8, 152); mini.position = mini_z.position - Vector2(MR, MR)
var _lagen := {}
func _knopflage() -> void:
	# Alles eng in der Ecke, damit rechts möglichst viel Fläche zum Umsehen frei bleibt
	var g := size; var f := clampf(float(S.d.opt.get("knopf", 1.0)), 0.8, 1.2); var a := Vector2(g.x - 96 * f - re * 0.8, g.y - 88 * f); var o := func(x: float, y: float, r: float) -> Array: return [a + Vector2(x, y) * f, r * f]
	_lagen = {"schlag": o.call(0, 0, 62), "rolle": o.call(-118, 34, 38), "magie": o.call(-108, -46, 37), "zauber1": o.call(-50, -108, 34), "zauber2": o.call(24, -114, 34), "trank": o.call(-196, 44, 32), "element": o.call(-112, -107, 22), "aktion": o.call(-300, 34, 42) if _sprung() else o.call(-200, -40, 42), "sprung": o.call(-222, -44, 52), "pause": [Vector2(g.x - 44 - re * 0.8, 42), 27.0], "karte": [Vector2(g.x - 108 - re * 0.8, 42), 27.0], "held": [Vector2(g.x - 172 - re * 0.8, 42), 27.0], "lager": [Vector2(g.x - 236 - re * 0.8, 42), 27.0], "pferd": [Vector2(g.x - 300 - re * 0.8, 42), 27.0]}
	for n in _lagen: kn[n].position = _lagen[n][0]; kn[n].r = _lagen[n][1]; kn[n].queue_redraw()
func knoepfe() -> Dictionary:
	if _lagen.is_empty(): _knopflage()
	var o := _lagen.duplicate(); if not h.aktion: o.erase("aktion")
	if not _elem(): o.erase("element")
	if not _lager(): o.erase("lager")
	if not _pferd(): o.erase("pferd")
	if not _sprung(): o.erase("sprung")
	return o

# ── Zeichnen der Teile ──
func _wert(k: String, v) -> bool:
	if _alt.get(k) == v: return false
	_alt[k] = v; return true
func _s(c: Control, p: Vector2, t: String, gr: int, f: Color, n := "alegreya-500", mitte := false, rand := 5) -> float:
	var s: Font = St.schrift(n); var b := s.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x; if mitte: p.x -= b * 0.5
	c.draw_string_outline(s, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, rand, Color(0.03, 0.02, 0.05, 0.85 * f.a)); c.draw_string(s, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, f); return b
func _m_links(c: Control) -> void:
	St.malr(c, "rohr_gross", Rect2(90, 13, 250, 31)); St.malr(c, "rohr_klein", Rect2(86, 47, 205, 24)); var m := Vector2(50, 50)
	St.mal(c, "medaillon", m, 100); draw_xp(c, m); var st := str(int(S.d.stufe)); _s(c, m + Vector2(0, 13), st, 38 if st.length() < 2 else 34, Color(1.0, 0.90, 0.66), "alegreya-700", true, 7)
	_s(c, Vector2(214, 33), "%d / %d" % [ceili(float(S.d.hp)), roundi(S.max_hp())], 14, Color(1, 0.95, 0.9, 0.95), "alegreya-700", true, 5)
	var wu := clampf(float(S.d.wut), 0.0, 1.0); var wf: Array = Zauber.farben(); c.draw_rect(Rect2(98, 74, 152, 9), Color(0.03, 0.02, 0.04, 0.85))
	if wu > 0.0: c.draw_rect(Rect2(99.5, 75.5, 149.0 * wu, 6), wf[1].lerp(wf[0], 0.25 if wu < 1.0 else 0.7))
	for i in range(1, 5): c.draw_line(Vector2(99.5 + 149.0 * i / 5.0, 75), Vector2(99.5 + 149.0 * i / 5.0, 82), Color(0, 0, 0, 0.6), 1.0)
	c.draw_rect(Rect2(98, 74, 152, 9), Color(0.80, 0.60, 0.30), false, 1.4); St.mal(c, "i_flamme", Vector2(259, 78), 19, Color(1.4, 1.1, 1.5) if wu >= 1.0 else Color(0.6, 0.55, 0.6))
	St.mal(c, "st_muenze", Vector2(118, 99), 26); var b := _s(c, Vector2(135, 106), str(int(S.d.gold)), 20, St.GOLD, "alegreya-700"); var n: int = _alt.get("sterne", 0)
	for i in n: St.mal(c, "i_stern", Vector2(157 + b + i * 20, 99), 21, Color(1.5, 0.45, 0.30))
	if Rpg.ATT.keys().any(S.att_geht) or S.was_lernbar(): draw_set_t(c, m + Vector2(37, 36))
func draw_xp(c: Control, m: Vector2) -> void:
	var a := clampf(float(S.d.xp) / S.bedarf(), 0.0, 1.0)
	if a > 0.004: c.draw_arc(m, 38.7, -PI / 2, -PI / 2 + a * TAU, maxi(4, int(a * 48)), Color(0.55, 0.36, 0.08), 4.6, true); c.draw_arc(m, 38.7, -PI / 2, -PI / 2 + a * TAU, maxi(4, int(a * 48)), Color(1.0, 0.80, 0.34), 2.6, true)
func draw_set_t(c: Control, p: Vector2) -> void: c.draw_circle(p, 12, Color(0.30, 0.08, 0.02)); c.draw_arc(p, 12, 0, TAU, 20, St.GOLD, 1.6, true); St.mal(c, "i_plus", p, 17)
func _m_kompass(c: Control) -> void: St.malr(c, "kompass", Rect2(-180, -4, 360, 42)); St.mal(c, "i_pfeil", Vector2(0, 32), 13)
func _m_auf(c: Control) -> void: if auf_n.text != "": St.mal(c, "i_auftrag", Vector2(12, 13), 26)
func _m_boss(c: Control) -> void:
	var w = _alt.get("boss_w"); if w == null or not is_instance_valid(w): return
	var a := clampf(w.hp / w.mhp, 0.0, 1.0); St.malr(c, "bossleiste", Rect2(-240, -2, 480, 42)); St.malr(c, "fuellung", Rect2(-204, 14, 408 * float(_alt.get("boss_nach", a)), 10.5), Color(0.9, 0.75, 0.5, 0.7)); St.malr(c, "fuellung", Rect2(-204, 14, 408 * a, 10.5), Color(0.86, 0.13, 0.09))
	var st: int = _stufe(w); var n: String = w.a.n; var b := _s(c, Vector2(0, -4), n, 25, St.GOLD, "grenze-700", true, 8)
	if st > 0: _m_stufe(c, Vector2(b * 0.5 + 10, -4), st, 18)
func _m_stufe(c: Control, p: Vector2, st: int, gr: int) -> void:
	if st - int(S.d.stufe) >= 6: St.mal(c, "i_schaedel", p + Vector2(9, -6), gr + 5, Color(1.5, 0.35, 0.28)); p.x += gr + 4
	_s(c, p, str(st), gr, Rpg.stufenfarbe(st, int(S.d.stufe)), "alegreya-700")
func _stufe(w) -> int: var s = w.get("stufe"); return int(s) if s != null else 0
func _m_knuepp(c: Control) -> void:
	St.mal(c, "ring", Vector2.ZERO, 172, Color(1, 1, 1, 0.55)); var v := ((ui.stickp - ui.stick0).limit_length(72.0)) * 0.72; St.mal(c, "knopf_klein", v, 72, Color(1, 1, 1, 0.92)); St.mal(c, "punkt", v, 26, Color(1.0, 0.82, 0.5, 0.5))
func _m_kombo(c: Control) -> void:
	for i in 3: var a := -PI / 2 + (i - 1) * 0.42; var p := Vector2.from_angle(a) * 61.0; c.draw_circle(p, 8, Color(0.05, 0.03, 0.05, 0.95)); c.draw_circle(p, 5.8, [Color(0.95, 0.62, 0.20), Color(1.0, 0.42, 0.16), Color(0.80, 0.36, 1.0)][_kombo - 1] if i < _kombo else Color(0.22, 0.19, 0.20)); c.draw_arc(p, 7.4, 0, TAU, 18, Color(0.82, 0.62, 0.32), 1.5, true)
# Ausdauer der Deckung rund um den Rollen-Knopf, nur sichtbar, wenn sie fehlt oder die Klinge oben ist
func _m_pustering(c: Control) -> void:
	if h.held == null: return
	var a := clampf(h.held.puste, 0.0, 1.0); if a >= 1.0 and h.held.wehr < 2: return
	c.draw_arc(Vector2.ZERO, 37, 0, TAU, 40, Color(0.05, 0.03, 0.05, 0.8), 6.0, true); c.draw_arc(Vector2.ZERO, 37, -PI * 0.5, -PI * 0.5 + maxf(0.01, a) * TAU, 40, Color(0.98, 0.32, 0.18).lerp(Color(0.95, 0.88, 0.62), smoothstep(0.15, 0.6, a)), 4.0, true)
func _m_wutring(c: Control) -> void:
	var a := clampf(float(S.d.wut), 0.0, 1.0); if a <= 0.0: return
	var f: Array = Zauber.farben(); if a >= 1.0: St.mal(c, "schein", Vector2.ZERO, 172, Color(f[1].lerp(f[0], 0.3), 0.75))
	c.draw_arc(Vector2.ZERO, 57, PI * 0.5, PI * 0.5 + a * TAU, 48, Color(f[1].lerp(f[0], 0.2 if a < 1.0 else 0.65), 0.95), 5.0, true)
func _m_wund(c: Control) -> void:
	var g := size; var c1 := Color(0.62, 0.01, 0.01, 0.60); var c0 := Color(0.62, 0.01, 0.01, 0); var m := Vector2(150, 105); var a := [Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]; var b := [m, Vector2(g.x - m.x, m.y), g - m, Vector2(m.x, g.y - m.y)]
	for i in 4: var j := (i + 1) % 4; c.draw_polygon(PackedVector2Array([a[i], a[j], b[j], b[i]]), PackedColorArray([c1, c1, c0, c0]))

# ── Schwebendes: Schadenszahlen, Rufe, Gegnerleisten ──
var _zl := {}                # fertige Textzeilen, damit nicht in jedem Bild neu geformt wird
func zeile(t: String, gr: int, f := "alegreya-500") -> TextLine:
	var k := "%s|%d|%s" % [t, gr, f]
	if not _zl.has(k):
		if _zl.size() > 160: _zl.clear()
		var z := TextLine.new(); z.add_string(t, St.schrift(f), gr); _zl[k] = z
	return _zl[k]
func _zt(ci: RID, z: TextLine, p: Vector2, c: Color, rand := 5) -> void:
	var g := z.get_size(); p -= Vector2(g.x * 0.5, z.get_line_ascent()); z.draw_outline(ci, p, rand, Color(0.03, 0.02, 0.05, 0.8 * c.a)); z.draw(ci, p, c)
var _leisten := []
func _m_schwebe(c: Control) -> void:
	var k: Camera3D = h.held.kam; var ci := c.get_canvas_item(); var rede: bool = h.zustand == "rede"
	if not rede:
		var txt := []
		for w in _leisten:
			if not is_instance_valid(w) or not w.lebt() or k.is_position_behind(w.position): continue
			txt.append([k.unproject_position(w.position + Vector3(0, w.hoch + 0.35, 0)), w, _stufe(w)])
		# Schilder, die sich decken würden, rücken übereinander
		txt.sort_custom(func(x, y): return x[0].y > y[0].y); var voll := []
		for t in txt:
			var br: float = maxf(80.0, zeile(t[1].a.n, 16).get_size().x + 30.0); var re_ := Rect2(t[0] - Vector2(br * 0.5, 27), Vector2(br, 36))
			for i in 8:
				var x = null; for v in voll: if v.intersects(re_): x = v; break
				if x == null: break
				re_.position.y = x.position.y - 36.5
			voll.append(re_); t[0] = re_.position + Vector2(br * 0.5, 27)
			var w = t[1]; var q: Vector2 = t[0]; var a := clampf(w.hp / w.mhp, 0.0, 1.0); St.malr(c, "leiste", Rect2(q - Vector2(40, 7), Vector2(80, 14))); if a > 0.0: St.malr(c, "fuellung", Rect2(q - Vector2(36, 2.6), Vector2(72 * a, 5.4)), Color(0.90, 0.16, 0.11))
			var tot: bool = t[2] - int(S.d.stufe) >= 6; if tot: St.mal(c, "i_schaedel", q + Vector2(-52, 0), 24, Color(1.5, 0.35, 0.28))
		for t in txt:
			var n := zeile(t[1].a.n, 16); _zt(ci, n, t[0] + Vector2(0 if t[2] < 1 else -8, -10), St.PAPIER)
			if t[2] > 0: _zt(ci, zeile(str(t[2]), 17, "alegreya-700"), t[0] + Vector2(n.get_size().x * 0.5 + 6, -10), Rpg.stufenfarbe(t[2], int(S.d.stufe)))
	for r in ui.rufe:
		if not is_instance_valid(r[0]): continue
		var p: Vector3 = r[0].global_position + Vector3(0, 2.15, 0)
		if not k.is_position_behind(p) and k.global_position.distance_to(p) < 26: _zt(ci, zeile(r[1], 19), k.unproject_position(p), Color(1, 0.97, 0.9, minf(1, r[2] * 2)))
	for z in ui.zahlen:
		var p: Vector3 = z[0] + Vector3(0, (0.9 - z[3]) * 1.1, 0)
		if not k.is_position_behind(p): var f: Color = z[2]; f.a = minf(1, z[3] * 3); _zt(ci, zeile(z[1], 27, "alegreya-700"), k.unproject_position(p), f, 7)

# ── Meldungen als Kärtchen ──
static var _name2 := {}
# Meldungen kommen nacheinander herein: höchstens eine je Bild, sonst hakt es, wenn Beute, Stufe und Auftrag zusammenfallen
var _wart := []; var _wartt := 0.0
func melde(t: String, art: String) -> void:
	if _wart.size() < 12: _wart.append([t, art, St.ding(S.d.inv.back()) if art.begins_with("beute") and S.d.inv.size() > 0 and t.begins_with(S.d.inv.back().n) else ""])
func _melde(t: String, art: String, ding: String) -> void:
	if art == "gross": ansage(t, _unterzeile(t)); return
	if _name2.is_empty(): for k in Rpg.STOFF: _name2[Rpg.STOFF[k][0]] = k
	var b := ""; var f := Color(0.62, 0.55, 0.45); var tf := St.PAPIER; var dauer := 3.2
	if art.begins_with("beute"):
		var q := int(art.trim_prefix("beute")); f = Rpg.Q[clampi(q, 0, 4)][1]; tf = f.lerp(Color.WHITE, 0.35); dauer = 3.6 + q * 0.5; if ding != "": b = ding; t = t.replace(" (", "\n").trim_suffix(")")
	elif art == "gold": b = "st_muenze"; f = St.GOLD; tf = St.GOLD
	elif art == "fund":
		var n := t.substr(t.find(" ") + 1)
		if _name2.has(n): b = St.stoff(_name2[n]); f = St.stoff_farbe(_name2[n])
	elif art == "boese": b = "i_schaedel"; f = Color(1, 0.35, 0.28); tf = Color(1, 0.62, 0.54)
	elif art == "auftrag": b = "i_auftrag"; f = Color(0.78, 0.62, 1.0); tf = Color(0.92, 0.86, 1.0); dauer = 4.4
	var c := _teil(kopf, _m_karte); c.set_meta("d", [b, f, art.begins_with("beute") or b.begins_with("st_")]); var l := St.text(c, t, 18, tf, "", false); l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); l.add_theme_constant_override("outline_size", 4); var x := 44.0 if b != "" else 14.0; var br := minf(l.get_minimum_size().x, 330.0); l.position = Vector2(x, 0); l.size = Vector2(br, 36); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", -5); var ho := 36.0 if not "\n" in t else 52.0; l.size.y = ho; if l.get_minimum_size().x > 330.0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size = Vector2(330, 0); ho = maxf(36.0, l.get_minimum_size().y + 8); l.size.y = ho
	c.size = Vector2(x + br + 14, ho); c.set_meta("t", dauer); c.modulate.a = 0.0; c.position = Vector2(-60, 0); karten.append(c); if karten.size() > 4: karten.pop_front().queue_free()
func _m_karte(c: Control) -> void:
	var d: Array = c.get_meta("d"); c.draw_style_box(St.Rahmen.new("karte9", 20), Rect2(Vector2.ZERO, c.size)); var m := Vector2(23, c.size.y * 0.5)
	if d[0] == "": return
	if d[2]: St.mal(c, "punkt", m, 40, Color(d[1], 0.55)); St.mal(c, d[0], m, 29); St.mal(c, "rahmen", m, 36, d[1])
	else: St.mal(c, d[0], m, 27, Color(d[1] * 1.3, 1.0))
func _unterzeile(t: String) -> String:
	for z in W.info.zonen:
		if t == z.dorf: return _spanne(W.stufe(z.v[0], z.v[1]), W.stufe(z.v[0], z.v[1]))
		if t == z.name: var s := spanne(z); return _spanne(s.x, s.y)
	for o in W.info.poi: if t == o.name: return _spanne(W.stufe(o.x, o.z), W.stufe(o.x, o.z))
	for k in Kerker.THEMA: if Kerker.THEMA[k].n == t: return _spanne(int(Kerker.THEMA[k].st), int(Kerker.THEMA[k].st))
	return ""
var _ufarbe := Color.WHITE
func _spanne(a: int, b: int) -> String:
	_ufarbe = Rpg.stufenfarbe(a, int(S.d.stufe)).lerp(Color.WHITE, 0.25); return ("Empfohlene Stufe %d" % a if a == b else "Empfohlene Stufe %d bis %d" % [a, b]) + (".  Nimm Abstand. Oder ein Testament." if a - int(S.d.stufe) >= 6 else "")
const GROSS := [46, 38, 32, 28, 24]      # feste Schriftgrößen: ihre Zeichen liegen nach dem Laden fertig bereit
func ansage(t: String, unter := "", dauer := 3.2, klein := false) -> void:
	gross_t = dauer; gross_d = dauer; gr_n.text = t; var g := 24; var b: float = St.schrift("grenze-700").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	for q in GROSS: if q <= (32 if klein else 46) and b * q / 46.0 <= size.x * 0.56: g = q; break
	gr_n.add_theme_font_size_override("font_size", g); gr_u.text = unter; gr_u.add_theme_color_override("font_color", _ufarbe if unter.begins_with("Empf") else St.PAPIER); gross.visible = true

# ── Takt ──
func takt(dt: float) -> void:
	var zu: String = h.zustand; var da: bool = h.held != null and zu not in ["titel", "ende", "menue", "film"]; visible = da or ui.schwarz > 0.0 or ui.schreck > 0.0
	blitz.visible = ui.schreck > 0.0; if blitz.visible: blitz.color = Color(0.75, 0.88, 1.0, maxf(0.0, ui.schreck - 0.75) * 2.4) if ui.schreck > 0.75 else Color(0, 0, 0.02, 0.35 * minf(1.0, ui.schreck * 2.0))
	schwarz.visible = ui.schwarz > 0.0 and da; if schwarz.visible: schwarz.color.a = minf(1.0, ui.schwarz)
	schwebe.visible = da; kopf.visible = da and zu != "rede"; if not da: wund.visible = false; fluch.visible = false; gross.visible = false; return
	var d := S.d; var hp := clampf(float(d.hp) / S.max_hp(), 0.0, 1.0); var not_ := 0.35 + 0.25 * sin(h.zeit * 5.0) if hp < 0.25 and hp > 0.0 else 0.0; var wa := maxf(ui.rot, not_)
	wund.visible = wa > 0.01; if wund.visible: wund.modulate.a = wa
	fluch.visible = h.held.fluch > 0.0; if fluch.visible: fluch.color.a = 0.14 + 0.05 * sin(h.zeit * 4.0)
	# Gefäße
	var mp := clampf(float(d.mp) / S.max_mp(), 0.0, 1.0)
	for i in 2:
		var z: float = [hp, mp][i]; var a := lerpf(stand[i], z, minf(1.0, dt * 9.0)); if absf(a - z) < 0.001: a = z
		var n: float = maxf(a, nach[i] - dt * (0.28 if nach[i] - a > 0.02 else 1.0)); var m: ShaderMaterial = saft[i].material
		if a != stand[i]: stand[i] = a; m.set_shader_parameter("anteil", a)
		if n != nach[i]: nach[i] = n; m.set_shader_parameter("nach", n)
	if _wert("puls", hp < 0.25): saft[0].material.set_shader_parameter("puls", 0.6 if hp < 0.25 else 0.0)
	var neu := _wert("hp", ceili(float(d.hp))); neu = _wert("mhp", roundi(S.max_hp())) or neu; neu = _wert("xp", int(d.xp)) or neu; neu = _wert("st", int(d.stufe)) or neu; neu = _wert("gold", int(d.gold)) or neu; neu = _wert("p", int(d.punkte) + int(d.fp)) or neu; neu = _wert("sterne", S.sterne(h.gebiet)) or neu; if neu: links.queue_redraw()
	_kompass(dt); _knoepfe_takt(dt); _gegner(dt)
	# Meldungen und Ansage
	_wartt -= dt; if _wart.size() and _wartt <= 0.0: _wartt = 0.07; var w: Array = _wart.pop_front(); _melde(w[0], w[1], w[2])
	var y := auf.position.y + (10.0 if auf_n.text == "" else 30.0 + auf_t.size.y)
	for c in karten.duplicate():
		var t: float = c.get_meta("t") - dt; c.set_meta("t", t); if t <= 0.0: karten.erase(c); c.queue_free(); continue
		var x := links.position.x + 6; c.position = Vector2(lerpf(c.position.x, x, minf(1.0, dt * 12.0)), y if c.modulate.a == 0.0 else lerpf(c.position.y, y, minf(1.0, dt * 12.0))); c.modulate.a = minf(minf(1.0, t * 2.0), c.modulate.a + dt * 6.0); y += c.size.y + 5
	if gross_t > 0.0: gross_t -= dt; gross.modulate.a = minf(clampf(gross_t * 1.4, 0.0, 1.0), clampf((gross_d - gross_t) * 4.0, 0.0, 1.0)); gross.visible = gross_t > 0.0
	if _wert("fps", d.opt.fps): fps.text = ""
	_takt -= dt
	if _takt <= 0.0: _takt = 0.4; _selten()
func _kompass(_dt: float) -> void:
	var yaw := wrapf(h.held.kyaw + PI, -PI, PI); if absf(yaw - float(_alt.get("yaw", 9.0))) > 0.002: _alt["yaw"] = yaw; band.material.set_shader_parameter("mitte", fposmod((PI - yaw) / TAU, 1.0))
	var a: Dictionary = h.auftrag; var p: Vector3 = h.held.position; var t := ""
	for i in marken.size():
		var m: TextureRect = marken[i]; var z = (a.get("p") if W.kerker == null and not a.get("drin", false) else null) if i == 0 else (_nah[i - 1][1] if i <= _nah.size() else null); m.visible = z != null
		if z == null: continue
		var v: Vector3 = z - p; var w := wrapf(yaw - atan2(v.x, v.z), -PI, PI); if i > 0 and absf(w) > 1.20: m.visible = false; continue
		m.position = Vector2(clampf(w, -1.24, 1.24) / 1.35 * 154.0 - m.size.x * 0.5, 14.5 - m.size.y * 0.5)
		if i == 0: t = "%s, %d m" % [a.n, int(v.length() / 5.0) * 5 if v.length() > 60.0 else int(v.length())]
	if (W.kerker != null or a.get("drin", false)) and a.has("n"): t = a.n if W.kerker != null else "%s, im Suchgebiet" % a.n if float(a.get("r", 0.0)) > 15.0 else a.n
	if _wert("ziel", t): ziel_l.text = t
	# Minikarte folgt jedes Bild, die Zeichen darauf seltener
	mini.visible = W.kerker == null and h.zustand == "spiel"; mini_z.visible = mini.visible
	if mini.visible:
		var mt: ShaderMaterial = mini.material; mt.set_shader_parameter("mitte", Vector2(p.x + W.HALF, p.z + W.HALF) / (W.HALF * 2.0)); mt.set_shader_parameter("weit", MW / (W.HALF * 2.0)); mt.set_shader_parameter("dreh", PI - yaw)
		var kr := Vector3.ZERO; if a.has("p") and a.has("r"): kr = Vector3((a.p.x - p.x) / MW, (a.p.z - p.z) / MW, maxf(5.0, a.r) / MW)
		mt.set_shader_parameter("kreis", kr); _mt -= _dt; if _mt <= 0.0: _mt = 0.05; mini_z.queue_redraw()
# Weltlage relativ zum Helden -> Punkt auf der Minikarte
func _mp(v: Vector3) -> Vector2: return Vector2(v.x, v.z).rotated(-(PI - float(_alt.get("yaw", 0.0)))) / MW * MR
func _m_mini(c: Control) -> void:
	if h.held == null: return
	var p: Vector3 = h.held.position; var a: Dictionary = h.auftrag
	for o in _orte:
		var q := _mp(o[1] - p); if q.length() < MR - 9.0 and o[4] != "i_haus": St.mal(c, o[4], q, 17, Color(1.2, 1.12, 0.95, 0.95) if o[0] in S.d.orte else Color(0.8, 0.8, 0.85, 0.5))
	for s in Stadt.alle(): if absf(s.v[0] - p.x) < 220.0 and absf(s.v[1] - p.z) < 220.0:
		for l in s.laeden: var q := _mp(Vector3(l.h.tx - p.x, 0, l.h.tz - p.z)); if q.length() < MR - 9.0: c.draw_circle(q, 9.0, Color(0.08, 0.05, 0.04, 0.75)); St.mal(c, Stadt.ART[l.art].i, q, 15, Color(1.2, 1.12, 0.95))
	for e in _offen: var q := _mp(e.p - p); if q.length() < MR - 6.0: _s(c, q + Vector2(0, 7), "!", 22, Color(1.0, 0.85, 0.3), "alegreya-700", true)
	for w in h.wesen:
		if not w.lebt() or w.a.has("tier") and w.st != "jagd" and w.st != "angriff": continue
		var q := _mp(w.position - p); if q.length() < MR - 5.0 and (w.st != "ruhe" and w.st != "geh" or q.length() < MR * 0.42): c.draw_circle(q, 4.6 if w.boss() else 3.2, Color(0.12, 0.02, 0.02)); c.draw_circle(q, 3.6 if w.boss() else 2.3, Color(1.0, 0.25, 0.18))
	if h.pferd and h.kerker == null and Pferd.hat() and h.held.reitet == null: var q := _mp(h.pferd.position - p); if q.length() < MR - 6.0: Pferd.hufeisen(c, q, 6.5)
	c.draw_arc(Vector2.ZERO, MR, 0, TAU, 56, Color(0.10, 0.06, 0.04), 7.0, true); c.draw_arc(Vector2.ZERO, MR, 0, TAU, 56, Color(0.78, 0.58, 0.28), 3.2, true); c.draw_arc(Vector2.ZERO, MR - 3.4, 0, TAU, 56, Color(0.30, 0.20, 0.09), 1.2, true)
	var no := _mp(Vector3(0, 0, -MW)); c.draw_circle(no, 9.0, Color(0.13, 0.07, 0.04)); c.draw_arc(no, 9.0, 0, TAU, 20, Color(0.78, 0.58, 0.28), 1.4, true); _s(c, no + Vector2(0, 5), "N", 14, St.PAPIER, "alegreya-700", true, 2)
	# außerhalb des Umkreises zeigt ein Pfeil am Rand die Richtung
	if a.has("p") and not a.get("drin", false):
		var q := _mp(a.p - p); if q.length() > MR - 4.0: q = q.normalized() * (MR - 1.0)
		St.mal(c, "schein", q, 38, Color(1, 0.72, 0.25)); St.mal(c, "i_auftrag", q, 22, Color(1.4, 1.2, 0.9))
	c.draw_set_transform(Vector2.ZERO, wrapf(float(_alt.get("yaw", 0.0)) - h.held.yaw, -PI, PI), Vector2.ONE); St.mal(c, "i_pfeil", Vector2.ZERO, 25, Color(1.1, 0.95, 1.7)); c.draw_set_transform(Vector2.ZERO)
var _offen := []
func _lager() -> bool: return h.kerker == null and h.ruhig and (h.u.stunde > 18.5 or h.u.stunde < 6.0)     # abends und nachts
func _pferd() -> bool: return h.kerker == null and Pferd.hat() and (h.ruhig or h.held.reitet != null)
func _sprung() -> bool: return h.kerker is Riesenhoehle and h.kerker.parkour and h.zustand == "spiel"
func _elem() -> bool: return "bolzen" in S.d.zauber and not S.d.elem.is_empty()
func _knoepfe_takt(dt: float) -> void:
	if _wert("sprung", _sprung()): _knopflage(); kn.sprung.hell = 1.0
	if kn.sprung.hell > 0.35: kn.sprung.hell = maxf(0.35, kn.sprung.hell - dt * 0.8); kn.sprung.queue_redraw()
	for n in kn:
		var k: Knopf = kn[n]; k.visible = ui.touch and (n != "aktion" or h.aktion != null) and (n != "element" or _elem()) and (n != "lager" or _lager()) and (n != "pferd" or _pferd()) and (n != "sprung" or _sprung()); if not k.visible: continue
		var an: bool = n in ui.halten.values() or n == ui.druck; if an != k.an: k.an = an; k.queue_redraw()
	var ak = h.aktion; var at: String = ak.get("txt", "") if ak != null else ""
	if _wert("akt", at):
		akt_p.visible = at != ""; akt_l.text = at if ui.touch else "E   " + at; akt_p.reset_size()
		if ak != null: var ab: String = {"mensch": "i_mund", "truhe": "i_truhe", "eingang": "i_tuer", "ausgang": "i_tuer", "tuer": "i_tuer", "brett": "i_buch", "altar": "i_flamme", "laterne": "i_flamme", "lager": "i_flamme"}.get(ak.art, "i_hand"); kn.aktion.bild = ab; kn.aktion.hell = 0.75; kn.aktion.queue_redraw()
	if akt_p.visible: var q: Vector2 = _lagen.aktion[0]; akt_p.position = Vector2(q.x - 52 - akt_p.size.x, q.y - akt_p.size.y * 0.5) if ui.touch else Vector2((size.x - akt_p.size.x) * 0.5, size.y - 84)
	knuepp.visible = ui.stick >= 0 and ui.touch
	if knuepp.visible: knuepp.position = ui.stick0; if _wert("stick", ui.stickp): knuepp.queue_redraw()
	var d := S.d; if _wert("waffe", S.waffending().get("typ", "schatten")): kn.schlag.bild = _alt.waffe; kn.schlag.queue_redraw()
	if _wert("trank", S.hab("trank")): kn.trank.zahl = str(_alt.trank); kn.trank.grau = _alt.trank < 1; kn.trank.queue_redraw()
	if _wert("ball", [d.ball, int(d.figur.get("flamme", 0))]): kn.element.bild = d.ball; kn.element.queue_redraw()
	if h.held and _wert("puste", [snappedf(h.held.puste, 0.02), h.held.wehr]): pustering.queue_redraw()
	if _wert("wut", snappedf(float(d.wut), 0.01)): links.queue_redraw(); wutring.queue_redraw()
	var hell := 0.8 if float(d.hp) < S.max_hp() * 0.35 and S.hab("trank") > 0 else 0.0; if hell != kn.trank.hell: kn.trank.hell = hell; kn.trank.queue_redraw()
	var cds = h.held.get("cd"); if not cds is Dictionary: cds = {}
	for i in 3:
		var k: Knopf = kn[["magie", "zauber1", "zauber2"][i]]; var z: String = str(d.zauber[i]) if d.zauber[i] != null else ""; var neu := false
		if not Rpg.KOENNEN.has(z):
			if not k.leer: k.leer = true; k.zahl = ""; k.cd = 0.0; neu = true
		else:
			var w: Dictionary = Rpg.KOENNEN[z]; var r := maxf(0.0, float(cds.get(z, 0.0))); var gr: bool = float(d.mp) < float(w.mp); var a := clampf(r / float(w.cd), 0.0, 1.0); var t := str(ceili(r)) if r > 0.0 and float(w.cd) > 2.0 else ""
			if k.leer or k.bild != "z_" + z or k.grau != gr or absf(k.cd - a) > 0.004 or (a == 0.0 and k.cd > 0.0) or k.zahl != t:
				if k.cd > 0.0 and a == 0.0 and float(w.cd) > 2.0: k.hell = 1.0
				k.leer = false; k.bild = "z_" + z; k.grau = gr; k.cd = a; k.zahl = t; neu = true
		if k.hell > 0.0: k.hell = maxf(0.0, k.hell - dt * 2.0); neu = true
		if neu: k.queue_redraw()
	# Kombo
	var hd: Held = h.held; var ko: int = hd.kombo + 1 if hd.st == "schlag" or (hd.letzter < 0.55 and _kombo > 0 and hd.kombo + 1 == _kombo) else 0
	if ko != _kombo: _kombo = ko; kombo.visible = ko > 0; if ko > 0: kombo.queue_redraw()
func _gegner(dt: float) -> void:
	_haltt -= dt
	if _haltt <= 0.0:
		_haltt = 0.12; _leisten.clear(); var b = null; var p: Vector3 = h.held.position
		for w in h.wesen:
			if not w.lebt(): continue
			var q: float = w.position.distance_squared_to(p)
			if w.boss():
				if q < 2025.0 and (w.st != "ruhe" or w.hp < w.mhp): b = w
			elif q < 625.0 and (w.hp < w.mhp or (q < 324.0 and not w.a.has("tier") and _stufe(w) > 0)): _leisten.append(w)
		if _leisten.size() > 8: _leisten.sort_custom(func(x, y): return x.position.distance_squared_to(p) < y.position.distance_squared_to(p)); _leisten.resize(8)
		boss.visible = b != null; ziel_l.visible = b == null; if _wert("boss_w", b): _alt["boss_nach"] = 1.0; boss.queue_redraw()
	var bw = _alt.get("boss_w")
	if boss.visible and is_instance_valid(bw): var a: float = clampf(bw.hp / bw.mhp, 0.0, 1.0); var n: float = maxf(a, float(_alt.get("boss_nach", 1.0)) - dt * 0.18); var x := _wert("boss_nach", n); if _wert("boss_hp", a) or x: boss.queue_redraw()
	var sicht: bool = not _leisten.is_empty() or not ui.rufe.is_empty() or not ui.zahlen.is_empty(); if sicht or _warsicht: schwebe.queue_redraw()
	_warsicht = sicht
func _selten() -> void:
	var p: Vector3 = h.held.position; var a: Dictionary = h.auftrag
	if OS.has_feature("mobile"): var s := DisplayServer.get_display_safe_area(); if _wert("rand", s): _lege()
	if S.d.opt.fps: fps.text = "%d Bilder/s" % Engine.get_frames_per_second()
	if _wert("auf", [a.get("n", ""), a.get("t", "")]): auf_n.text = _alt.auf[0]; auf_t.text = _alt.auf[1]; auf.queue_redraw(); auf.visible = _alt.auf[0] != ""
	_offen = Neben.offen(h)
	_nah.clear(); if W.kerker != null: _gebiet = "#"; return
	if _orte.is_empty():
		for z in W.info.zonen: _orte.append([z.id, Vector3(z.v[0], 0, z.v[1]), z.dorf, float(z.r) * 1.1, "i_haus"])
		for o in W.info.poi: _orte.append([o.id, Vector3(o.x, 0, o.z), o.name, maxf(28.0, float(o.get("r", 20)) * 1.1), "i_haus" if o.has("stadt") else "i_hoehle" if Kerker.THEMA.has(o.id) else "i_ort"])
	var l := []; var hier := ""
	for o in _orte:
		var q := Vector2(o[1].x - p.x, o[1].z - p.z).length(); if q < 260.0 and q > 14.0: l.append([q, o[1], o[4], o[0] in S.d.orte])
		if q < o[3] and hier == "": hier = o[0]
	l.sort_custom(func(x, y): return x[0] < y[0]); _nah = l.slice(0, 4)
	for i in _nah.size(): var m: TextureRect = marken[i + 1]; var t := St.tex(_nah[i][2]); if m.texture != t: m.texture = t
	for i in _nah.size(): marken[i + 1].modulate = Color(1, 1, 1, 0.95) if _nah[i][3] else Color(0.75, 0.75, 0.8, 0.55)
	# Ankündigung mit empfohlener Stufe
	if h.gebiet != _gebiet and gross_t <= 0.0 and h.zustand == "spiel":
		var alt := _gebiet; _gebiet = h.gebiet
		for z in W.info.zonen: if z.id == _gebiet and alt != "#": var s := spanne(z); ansage(z.name, _spanne(s.x, s.y), 3.6); _ort = hier; return
	if hier != _ort and gross_t <= 0.0:
		_ort = hier; if hier in S.d.orte: for o in _orte: if o[0] == hier: ansage(o[2], _spanne(W.stufe(o[1].x, o[1].z), W.stufe(o[1].x, o[1].z)), 2.6, true); break
static var _sp := {}
static func spanne(z: Dictionary) -> Vector2i:
	if not _sp.has(z.id):
		var a := W.stufe(z.v[0], z.v[1]); var b := a; var weit := W.HALF * 0.36
		for i in 12: var v := Vector2.from_angle(i / 12.0 * TAU) * weit; var x: float = z.v[0] + v.x; var y: float = z.v[1] + v.y; if absf(x) < W.HALF * 0.95 and absf(y) < W.HALF * 0.95 and W.zone(x, y) == W.zone(z.v[0], z.v[1]): b = maxi(b, W.stufe(x, y))
		_sp[z.id] = Vector2i(a, b)
	return _sp[z.id]
