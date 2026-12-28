class_name Ui extends Control
# Anzeige, Touch-Steuerung, Dialoge und Menüs
var h: Haupt
var f1: Font
var f2: Font
var zahlen := []
var rufe := []
var meld := []
var gross := ""
var gross_t := 0.0
var rot := 0.0
var schwarz := 0.0
var schreck := 0.0
var touch := false
var stick := -1
var stick0 := Vector2.ZERO
var stickp := Vector2.ZERO
var blickf := -1
var blick := Vector2.ZERO
var tasten := {}
var gedrueckt := {}
var halten := {}
var menue: Control
var dlg: Control
var karte: Texture2D
var _dn: Label
var _dt: Label
var _dw: VBoxContainer
var _zeilen := []
var _ende: Callable
var _knopf: Texture2D
const GOLD := Color(0.93, 0.80, 0.52)
const PAPIER := Color(0.95, 0.91, 0.83)

func _init(haupt: Haupt) -> void: h = haupt
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	f1 = load("res://assets/schrift/grenze-500.woff2"); f2 = load("res://assets/schrift/alegreya-500.woff2"); karte = load("res://assets/welt/karte.webp"); touch = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	var th := Theme.new(); th.default_font = f2; th.default_font_size = 21
	var kn := func(c: Color, r: Color) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(6); s.set_border_width_all(1); s.border_color = r; s.set_content_margin_all(10); s.content_margin_left = 18; s.content_margin_right = 18; return s
	th.set_stylebox("normal", "Button", kn.call(Color(0.12, 0.10, 0.15, 0.94), Color(0.5, 0.42, 0.3, 0.7))); th.set_stylebox("hover", "Button", kn.call(Color(0.2, 0.15, 0.24, 0.96), GOLD)); th.set_stylebox("pressed", "Button", kn.call(Color(0.32, 0.2, 0.4, 1), GOLD)); th.set_stylebox("disabled", "Button", kn.call(Color(0.09, 0.08, 0.1, 0.8), Color(0.3, 0.27, 0.25, 0.4))); th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", PAPIER); th.set_color("font_disabled_color", "Button", Color(0.6, 0.56, 0.52)); th.set_color("font_color", "Label", PAPIER)
	var p := StyleBoxFlat.new(); p.bg_color = Color(0.055, 0.045, 0.075, 0.95); p.set_corner_radius_all(10); p.set_border_width_all(1); p.border_color = Color(0.5, 0.42, 0.3, 0.6); p.set_content_margin_all(20); th.set_stylebox("panel", "PanelContainer", p); theme = th
	_dialog(); S.meldung.connect(melde)

func melde(t: String, art := "") -> void:
	if art == "gross": gross = t; gross_t = 3.2; return
	meld.append([t, 4.2 if art == "auftrag" else 3.2, art]); if meld.size() > 5: meld.pop_front()
func zahl(p: Vector3, t: String, c: Color) -> void: zahlen.append([p, t, c, 0.9]); if zahlen.size() > 14: zahlen.pop_front()
func ruf(n: Node3D, t: String) -> void:
	if rufe.size() > 0: return
	rufe = rufe.filter(func(r): return r[0] != n); rufe.append([n, t, 2.8])

# ── Eingabe ──
func _knoepfe() -> Dictionary:
	var g := size; var r := 46.0; var o := {}
	o["schlag"] = [Vector2(g.x - 105, g.y - 105), 62.0]; o["rolle"] = [Vector2(g.x - 232, g.y - 72), r]; o["magie"] = [Vector2(g.x - 214, g.y - 182), r]; o["trank"] = [Vector2(g.x - 98, g.y - 236), 40.0]
	if h.aktion: o["aktion"] = [Vector2(g.x - 330, g.y - 128), 50.0]
	o["pause"] = [Vector2(g.x - 42, 40), 28.0]; o["karte"] = [Vector2(g.x - 110, 40), 28.0]; return o
func _input(e: InputEvent) -> void:
	if not h.bereit: return
	if h.zustand != "spiel":
		if e is InputEventKey and e.pressed and not e.echo:
			if h.zustand == "rede" and e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]: weiter()
			elif e.keycode == KEY_ESCAPE and h.zustand == "menue": zu()
		return
	if e is InputEventScreenTouch:
		touch = true; var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			var k := _knoepfe()
			for n in k:
				if p.distance_to(k[n][0]) < k[n][1] + 10: gedrueckt[n] = true; halten[e.index] = n; if n != "schlag": return
			if halten.has(e.index): blickf = e.index if blickf < 0 else blickf; return
			if p.x < size.x * 0.42 and stick < 0: stick = e.index; stick0 = p; stickp = p
			elif blickf < 0: blickf = e.index
		else:
			halten.erase(e.index)
			if e.index == stick: stick = -1
			if e.index == blickf: blickf = -1
	elif e is InputEventScreenDrag:
		if e.index == stick: stickp = e.position
		elif e.index == blickf: blick += e.relative * 0.0052
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: blick += e.relative * 0.0026
	elif e is InputEventMouseButton and e.pressed and not touch:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_LEFT: gedrueckt["schlag"] = true
		elif e.button_index == MOUSE_BUTTON_RIGHT: gedrueckt["magie"] = true
	elif e is InputEventKey and e.pressed and not e.echo:
		var k = {KEY_SPACE: "rolle", KEY_E: "aktion", KEY_Q: "magie", KEY_R: "trank", KEY_M: "karte", KEY_ESCAPE: "pause", KEY_J: "schlag"}.get(e.keycode); if k: gedrueckt[k] = true
func eingabe() -> Dictionary:
	var v := Vector2.ZERO
	if stick >= 0: v = (stickp - stick0) / 72.0; v.y = -v.y
	else: v = Vector2(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)), int(Input.is_key_pressed(KEY_W)) - int(Input.is_key_pressed(KEY_S)))
	if v.length() > 1.0: v = v.normalized()
	if stick >= 0 and v.length() < 0.15: v = Vector2.ZERO
	var o := {"lauf": v, "blick": blick, "renn": not Input.is_key_pressed(KEY_SHIFT)}
	for k in ["schlag", "rolle", "magie", "trank", "aktion", "pause", "karte"]: o[k] = gedrueckt.get(k, false)
	blick = Vector2.ZERO; gedrueckt.clear(); return o
func los() -> void: stick = -1; blickf = -1; halten.clear(); gedrueckt.clear(); blick = Vector2.ZERO

# ── Zeichnen ──
func _t(p: Vector2, t: String, c: Color, gr := 20, f: Font = null, mitte := false, rand := 5) -> void:
	if f == null: f = f2
	if mitte: p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x * 0.5
	draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, rand, Color(0.03, 0.02, 0.05, 0.75 * c.a)); draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, c)
func _balken(r: Rect2, a: float, c: Color) -> void: draw_rect(r.grow(2), Color(0.03, 0.02, 0.05, 0.7)); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(a, 0, 1), r.size.y)), c); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(a, 0, 1), r.size.y * 0.35)), Color(1, 1, 1, 0.16))
func _process(dt: float) -> void:
	for l in [zahlen]: for z in l: z[3] -= dt
	for r in rufe: r[2] -= dt
	for m in meld: m[1] -= dt
	zahlen = zahlen.filter(func(z): return z[3] > 0); rufe = rufe.filter(func(r): return r[2] > 0 and is_instance_valid(r[0])); meld = meld.filter(func(m): return m[1] > 0); gross_t -= dt; rot = maxf(0, rot - dt * 1.6); schreck = maxf(0, schreck - dt * 1.5); schwarz = maxf(0.0, schwarz - minf(dt, 0.05) * 1.3); queue_redraw()
func blende() -> void: schwarz = 1.25
func _draw() -> void:
	var g := size
	if schreck > 0.0: _fratze(g)
	if h.zustand in ["titel", "ende", "menue"] or h.held == null: return
	var d := S.d; var k: Camera3D = h.held.kam
	if rot > 0.0:
		var c1 := Color(0.7, 0.02, 0.02, rot * 0.55); var c0 := Color(0.7, 0.02, 0.02, 0); var m := Vector2(130, 90); var a := [Vector2.ZERO, Vector2(g.x, 0), g, Vector2(0, g.y)]; var b := [m, Vector2(g.x - m.x, m.y), g - m, Vector2(m.x, g.y - m.y)]
		for i in 4: var j := (i + 1) % 4; draw_polygon(PackedVector2Array([a[i], a[j], b[j], b[i]]), PackedColorArray([c1, c1, c0, c0]))
	if h.held.fluch > 0.0: draw_rect(Rect2(Vector2.ZERO, g), Color(0.2, 0.0, 0.3, 0.14 + 0.05 * sin(Time.get_ticks_msec() * 0.004)))
	for r in rufe:
		var p: Vector3 = r[0].global_position + Vector3(0, 2.15, 0)
		if not k.is_position_behind(p) and k.global_position.distance_to(p) < 26: _t(k.unproject_position(p), r[1], Color(1, 0.97, 0.9, minf(1, r[2] * 2)), 19, f2, true)
	for z in zahlen:
		var p: Vector3 = z[0] + Vector3(0, (0.9 - z[3]) * 1.1, 0)
		if not k.is_position_behind(p): var c: Color = z[2]; c.a = minf(1, z[3] * 3); _t(k.unproject_position(p), z[1], c, 24, f1, true)
	if h.zustand == "rede": return
	for w in h.wesen:
		if w.lebt() and not w.boss() and w.hp < w.mhp and not k.is_position_behind(w.position):
			var q := k.unproject_position(w.position + Vector3(0, w.hoch + 0.35, 0)); if w.position.distance_to(h.held.position) < 25: _balken(Rect2(q - Vector2(28, 0), Vector2(56, 5)), w.hp / w.mhp, Color(0.8, 0.2, 0.15))
		elif w.lebt() and w.boss() and (w.st != "ruhe" or w.hp < w.mhp) and w.position.distance_to(h.held.position) < 45: _t(Vector2(g.x * 0.5, 76), w.a.n, GOLD, 25, f1, true); _balken(Rect2(g.x * 0.5 - 210, 86, 420, 10), w.hp / w.mhp, Color(0.72, 0.13, 0.10))
	# Leben, Kraft, Erfahrung
	_balken(Rect2(26, 24, 230, 15), d.hp / S.max_hp(), Color(0.74, 0.16, 0.13)); _balken(Rect2(26, 46, 180, 9), d.mp / S.max_mp(), Color(0.52, 0.22, 0.86)); _balken(Rect2(26, 61, 180, 3), float(d.xp) / S.bedarf(), GOLD)
	_t(Vector2(26, 88), "Stufe %d   %d Gold" % [d.stufe, d.gold], PAPIER, 19); var zz: String = h.gebiet; var st := S.sterne(zz)
	if st > 0: _t(Vector2(26, 112), "Gesucht: " + "★".repeat(st), Color(1, 0.4, 0.3), 19)
	# Kompass und Auftrag
	var auf: Dictionary = h.auftrag; var cx := g.x * 0.5; draw_line(Vector2(cx - 170, 32), Vector2(cx + 170, 32), Color(1, 1, 1, 0.22), 1.0)
	for n in [["N", PI], ["O", PI / 2], ["S", 0.0], ["W", -PI / 2]]: var a := wrapf(h.held.kyaw + PI - float(n[1]), -PI, PI); if absf(a) < 1.35: _t(Vector2(cx + a * 125, 38), n[0], Color(1, 1, 1, 0.75), 18, f1, true)
	if auf.has("p") and W.kerker == null:
		var v: Vector3 = auf.p - h.held.position; var a := wrapf(h.held.kyaw + PI - atan2(v.x, v.z), -PI, PI); var x := cx + clampf(a, -1.35, 1.35) * 125; draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 14), Vector2(x + 7, 14), Vector2(x, 26)]), GOLD); _t(Vector2(cx, 58), "%s, %d m" % [auf.n, v.length()], Color(1, 0.95, 0.82, 0.9), 17, f2, true)
	if auf.has("t"):
		var ty := 142.0; _t(Vector2(26, ty), auf.t, Color(1, 0.96, 0.88, 0.85), 17)
	var y := g.y * 0.40
	for m in meld: var c := {"boese": Color(1, 0.45, 0.35), "gold": GOLD, "fund": Color(0.75, 0.95, 0.7), "auftrag": Color(0.85, 0.75, 1)}.get(m[2], PAPIER) as Color; c.a = minf(1, m[1] * 1.5); _t(Vector2(26, y), m[0], c, 20); y += 26
	if gross_t > 0.0: _t(Vector2(cx, g.y * 0.27), gross, Color(1, 0.9, 0.7, minf(1, gross_t)), 42, f1, true, 9)
	if d.opt.fps: _t(Vector2(g.x - 190, 86), "%d Bilder/s" % Engine.get_frames_per_second(), PAPIER, 16)
	var kn := _knoepfe()
	if touch:
		if stick >= 0: draw_circle(stick0, 72, Color(1, 1, 1, 0.07)); draw_arc(stick0, 72, 0, TAU, 40, Color(1, 1, 1, 0.25), 1.5, true); draw_circle(stick0 + (stickp - stick0).limit_length(72), 28, Color(1, 1, 1, 0.28))
		for n in kn: _knopf_z(n, kn[n][0], kn[n][1])
	elif h.aktion: _t(Vector2(cx, g.y - 60), "E   " + h.aktion.txt, PAPIER, 22, f2, true)
	if touch and h.aktion: _t(Vector2(kn.aktion[0].x, kn.aktion[0].y - 62), h.aktion.txt, PAPIER, 19, f2, true)
	if schwarz > 0.0: draw_rect(Rect2(Vector2.ZERO, g), Color(0, 0, 0, minf(1.0, schwarz)))
func _knopf_z(n: String, p: Vector2, r: float) -> void:
	var an: bool = n in halten.values(); draw_circle(p, r, Color(0.05, 0.04, 0.08, 0.62 if an else 0.42)); draw_arc(p, r, 0, TAU, 44, Color(GOLD, 0.85 if an else 0.5), 1.8, true); var c := Color(PAPIER, 0.95); var q := r * 0.45
	match n:
		"schlag": draw_line(p + Vector2(-q, q), p + Vector2(q, -q), c, 5, true); draw_line(p + Vector2(-q * 0.85, q * 0.2), p + Vector2(-q * 0.2, q * 0.85), c, 4, true)
		"rolle": draw_arc(p, q, -0.6, 4.2, 24, c, 4, true); draw_colored_polygon(PackedVector2Array([p + Vector2(q * 0.4, -q * 1.1), p + Vector2(q * 1.4, -q * 0.6), p + Vector2(q * 0.6, 0)]), c)
		"magie": var m := PackedVector2Array(); for i in 14: var a := i / 14.0 * TAU; m.append(p + Vector2(sin(a) * q * 0.75, q * 0.35 - cos(a) * q * (1.35 if cos(a) > 0 else 0.7)) * (1.0 - 0.25 * (i % 2)))
		"trank": draw_circle(p + Vector2(0, 6), 14, Color(0.8, 0.2, 0.2, 0.95)); draw_rect(Rect2(p + Vector2(-5, -20), Vector2(10, 14)), c); _t(p + Vector2(16, 28), str(S.hab("trank")), c, 18)
		"aktion": _t(p + Vector2(0, 12), "!", c, 40, f1, true)
		"pause": for i in 3: draw_line(p + Vector2(-11, -8 + i * 8), p + Vector2(11, -8 + i * 8), c, 3)
		"karte": draw_rect(Rect2(p - Vector2(12, 10), Vector2(24, 20)), c, false, 2.5); draw_line(p + Vector2(-4, -10), p + Vector2(-4, 10), c, 2); draw_line(p + Vector2(4, -10), p + Vector2(4, 10), c, 2)
	if n == "magie": var m := PackedVector2Array([p + Vector2(0, -q * 1.3), p + Vector2(q * 0.7, -q * 0.1), p + Vector2(q * 0.55, q * 0.75), p + Vector2(0, q), p + Vector2(-q * 0.55, q * 0.75), p + Vector2(-q * 0.7, q * 0.05), p + Vector2(-q * 0.25, -q * 0.25)]); draw_colored_polygon(m, Color(0.72, 0.42, 1, 0.95))
func _fratze(g: Vector2) -> void: draw_rect(Rect2(Vector2.ZERO, g), Color(0.75, 0.88, 1.0, maxf(0.0, schreck - 0.75) * 2.4)); draw_rect(Rect2(Vector2.ZERO, g), Color(0, 0, 0.02, 0.35 * minf(1.0, schreck * 2.0)))

# ── Dialog ──
func _dialog() -> void:
	dlg = PanelContainer.new(); add_child(dlg); dlg.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); dlg.offset_left = 140; dlg.offset_right = -140; dlg.offset_bottom = -20; dlg.grow_vertical = GROW_DIRECTION_BEGIN; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); dlg.add_child(v)
	_dn = Label.new(); _dn.add_theme_font_override("font", f1); _dn.add_theme_font_size_override("font_size", 27); _dn.add_theme_color_override("font_color", GOLD); v.add_child(_dn); _dt = Label.new(); _dt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _dt.add_theme_font_size_override("font_size", 24); v.add_child(_dt); _dw = VBoxContainer.new(); _dw.add_theme_constant_override("separation", 7); v.add_child(_dw)
	dlg.visible = false; dlg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: weiter())
func rede(n: String, z: Array, ende := Callable(), wer := {}) -> void:
	h.zustand = "rede"; los(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _dn.text = n; _zeilen = z.duplicate(); _ende = ende; dlg.visible = true; dlg.set_meta("wer", wer); _zeile()
func _zeile() -> void:
	for c in _dw.get_children(): c.queue_free(); _dw.remove_child(c)
	var z = _zeilen.pop_front(); var wahl := false
	if z is String: _dt.text = z
	else:
		_dt.text = z[0]; wahl = true
		for i in range(1, z.size()): var a: Array = z[i]; _knopf_neu(_dw, a[0], func(): _dwahl(a[1]))
	Ton.sprich(_dt.text, dlg.get_meta("wer")); dlg.set_meta("wahl", wahl)
	if not wahl: _knopf_neu(_dw, "Weiter" if not _zeilen.is_empty() else "Auf Wiedersehen" if randf() < 0.0 else "Schließen", weiter)
	dlg.offset_top = dlg.offset_bottom
func weiter() -> void:
	if not dlg.visible or dlg.get_meta("wahl"): return
	if _zeilen.is_empty(): _dwahl(null)
	else: _zeile()
func _dwahl(a) -> void:
	dlg.visible = false; Ton.still(); Ton.spiel("ui"); h.zustand = "spiel"; los(); if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if a is Callable: a.call()
	elif _ende.is_valid(): _ende.call(a)
func waehle(i: int) -> void: var b := _dw.get_child(mini(i, _dw.get_child_count() - 1)) as Button; b.pressed.emit()
func _knopf_neu(p: Node, t: String, f: Callable, an := true) -> Button:
	var b := Button.new(); b.text = t; b.disabled = not an; b.pressed.connect(f); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 50; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.size_flags_horizontal = SIZE_EXPAND_FILL; p.add_child(b); return b

# ── Menüs ──
func zu() -> void:
	if menue: menue.queue_free(); menue = null
	h.zustand = "spiel"; get_tree().paused = false; los(); if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func fenster(titel: String, breit := 860.0) -> VBoxContainer:
	if menue: menue.queue_free()
	h.zustand = "menue"; los(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menue = PanelContainer.new(); add_child(menue); menue.set_anchors_preset(PRESET_CENTER); menue.custom_minimum_size = Vector2(breit, size.y - 60); menue.position = Vector2((size.x - breit) * 0.5, 30); menue.size = Vector2(breit, size.y - 60)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); menue.add_child(v); var o := HBoxContainer.new(); v.add_child(o); var l := Label.new(); l.text = titel; l.add_theme_font_override("font", f1); l.add_theme_font_size_override("font_size", 34); l.add_theme_color_override("font_color", GOLD); l.size_flags_horizontal = SIZE_EXPAND_FILL; o.add_child(l); var b := Button.new(); b.text = "Schließen"; b.pressed.connect(zu); o.add_child(b)
	var s := ScrollContainer.new(); s.size_flags_vertical = SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s); var i := VBoxContainer.new(); i.size_flags_horizontal = SIZE_EXPAND_FILL; i.add_theme_constant_override("separation", 8); s.add_child(i); return i
func text(p: Node, t: String, gr := 21, c := PAPIER) -> Label: var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", gr); l.add_theme_color_override("font_color", c); l.size_flags_horizontal = SIZE_EXPAND_FILL; p.add_child(l); return l
func _reihe(p: Node, links: String, knopf: String, f: Callable, an := true) -> void: var z := HBoxContainer.new(); p.add_child(z); text(z, links); var b := Button.new(); b.text = knopf; b.disabled = not an; b.pressed.connect(f); b.custom_minimum_size = Vector2(190, 50); z.add_child(b)
func _reste(r: Dictionary) -> String:
	var o := []
	for k in r: o.append("%s %d/%d" % [S.STOFF[k][0], S.hab(k), int(r[k])])
	return ", ".join(o)
func pause() -> void:
	var v := fenster("Schattenklinge"); get_tree().paused = false; var d := S.d
	text(v, "Stufe %d, %s (Ruf %d), Schaden %d, %s, %02d:%02d Uhr" % [d.stufe, S.rufname(), d.ruf, roundi(S.schaden()), S.waffe().n, int(h.u.stunde), int(fmod(h.u.stunde, 1.0) * 60)])
	var z := HBoxContainer.new(); v.add_child(z)
	for a in [["Aufträge", buch], ["Ausrüstung", tasche], ["Karte", kartenbild]]: var b := _knopf_neu(z, a[0], a[1]); b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	text(v, "Einstellungen", 26, GOLD)
	var q: int = h.u.qual; _reihe(v, "Grafik: " + ["Niedrig (flüssiger)", "Mittel", "Hoch"][q], "Ändern", func(): d.opt.qual = (q + 1) % 3; h.setz_qual(d.opt.qual); pause())
	var ra := int(d.opt.get("rate", 0)); _reihe(v, "Bildrate: " + {0: "Automatisch", 30: "Ruhige 30", 60: "Bis zu 60"}[ra], "Ändern", func(): d.opt["rate"] = {0: 30, 30: 60, 60: 0}[ra]; Engine.max_fps = 60 if ra != 0 else 30; pause())
	for o in [["unschaerfe", "Bewegungsunschärfe (ab Mittel)"], ["schreck", "Schreckmomente"], ["stimme", "Dialoge vorlesen"], ["fps", "Bilder pro Sekunde anzeigen"]]: _reihe(v, o[1], "An" if d.opt[o[0]] else "Aus", func(): d.opt[o[0]] = not d.opt[o[0]]; pause())
	for o in [["ton", "Geräusche"], ["musik", "Musik"]]: _reihe(v, "%s: %d %%" % [o[1], roundi(d.opt[o[0]] * 100)], "Ändern", func(): d.opt[o[0]] = 0.0 if d.opt[o[0]] > 0.95 else minf(1.0, d.opt[o[0]] + 0.2); pause())
	_reihe(v, "Der Spielstand wird automatisch gesichert.", "Jetzt sichern", func(): h.sichern(); S.sag("Gesichert"); zu())
	text(v, "3D-Modelle und Texturen von Landschaft, Gebäuden, Tieren und Kleidung: Wildfire Games (0 A.D.), CC BY-SA 3.0, bearbeitet, http://www.wildfiregames.com/ und https://creativecommons.org/licenses/by-sa/3.0/. Köpfe: Microsoft Rocketbox (MIT). Schriften Grenze und Alegreya (OFL). Erstellt mit Godot Engine (MIT).", 15, Color(0.75, 0.7, 0.64))
func buch() -> void:
	var v := fenster("Aufträge"); var d := S.d
	for z in S.ZID: var q: Dictionary = S.g.auftrag[z]; text(v, q.name, 24, GOLD if int(d.q[z]) < 4 else Color(0.6, 0.75, 0.55)); text(v, S.haupt_text(z))
	text(v, "Herzsplitter: %d von 4" % h.splitter())
	for k in S.g.neben: if S.neben(k) in [1, 2]: text(v, S.g.neben[k].n, 23, GOLD); text(v, S.g.neben[k].r if S.neben(k) == 2 else "%s%s" % [S.g.neben[k].t, " (%d/%d)" % [d.sn.get(k, 0), S.g.neben[k].need] if S.g.neben[k].has("need") else ""])
	for a in d.aushang: text(v, "Aushang: %s (%d/%d), %d Gold" % [a.t, S.hab(a.was) if a.art == "liefer" else a.n, a.need, a.gold])
	text(v, "Entdeckt: %d Orte, %d Geheimnisse, %d Truhen, %d von %d Dungeons bezwungen" % [d.orte.size(), d.eier.size(), d.truhen.size(), d.kerker.size(), Kerker.THEMA.size()], 19)
	var k := 0; for z in d.kopfgeld: k += int(d.kopfgeld[z])
	if k > 0: text(v, "Kopfgeld insgesamt: %d Gold. Wachen verhaften dich. Zahlen kannst du bei ihnen oder bei einem Priester." % k, 20, Color(1, 0.5, 0.4))
func tasche() -> void:
	var v := fenster("Ausrüstung"); var d := S.d
	for k in d.waffen: var w: Dictionary = S.WAFFEN[k]; _reihe(v, "%s%s: %s" % [w.n, " +%d" % d.waffen[k] if d.waffen[k] > 0 else "", w.i], "Angelegt" if d.waffe == k else "Anlegen", func(): d.waffe = k; h.held.ruest(); tasche(), d.waffe != k)
	text(v, "Rüstung: Stufe %d von 5" % d.ruestung, 22, GOLD)
	for t in d.tal: text(v, "%s: %s" % S.g.talisman[t])
	text(v, "Beutel", 22, GOLD); var o := []
	for k in d.stoff: if S.hab(k) > 0: o.append("%s × %d" % [S.STOFF[k][0], S.hab(k)])
	text(v, ", ".join(o) if o.size() else "Leer"); if S.hab("fleisch") + S.hab("fisch") > 0: _knopf_neu(v, "Essen (heilt 25 Leben)", func(): S.nimm("fleisch" if S.hab("fleisch") > 0 else "fisch", -1); d.hp = minf(S.max_hp(), d.hp + 25); tasche())
	if S.hab("blume") >= 3: _knopf_neu(v, "Heiltrank brauen (3 Heilkraut)", func(): S.nimm("blume", -3); S.nimm("trank", 1); Ton.spiel("potion"); tasche())
func laden(n: String, bez: String) -> void:
	var v := fenster(n); var d := S.d; text(v, "Du hast %d Gold. Dein Ruf beeinflusst die Preise." % d.gold, 21, GOLD)
	var w := {"b4": ["trank", "blume", "ranke"], "griet": ["trank", "essenz", "kohle"], "s3": ["trank", "eisen", "kohle", "glut"], "h2": ["trank", "eisen", "kohle", "holz", "leder"]}.get(bez, ["trank", "leder", "holz", "eisen", "kohle"]) as Array
	text(v, "Kaufen", 25, GOLD); for k in w: var p := S.preis(k, true); _reihe(v, "%s (du hast %d)" % [S.STOFF[k][0], S.hab(k)], "%d Gold" % p, func(): d.gold -= p; S.nimm(k, 1, true); Ton.spiel("gold"); laden(n, bez), d.gold >= p)
	text(v, "Verkaufen", 25, GOLD)
	for k in d.stoff: if S.hab(k) > 0 and k != "trank": var p := S.preis(k, false); _reihe(v, "%s × %d" % [S.STOFF[k][0], S.hab(k)], "Für %d Gold" % p, func(): S.nimm(k, -1, true); d.gold += p; Ton.spiel("gold"); laden(n, bez))
func schmiede() -> void:
	var v := fenster("Schmiede"); var d := S.d; text(v, "Triff beim Schmieden dreimal den glühenden Bereich. Je genauer du triffst, desto besser wird die Klinge.")
	for k in S.WAFFEN:
		var w: Dictionary = S.WAFFEN[k]; var hab: bool = d.waffen.has(k); if not hab and not w.has("rez"): continue
		if hab and int(d.waffen[k]) >= 5: text(v, "%s +5 ist vollendet." % w.n); continue
		var r := S.rez(k); _reihe(v, "%s%s, Schaden %d. %s\n%s" % [w.n, " +%d" % d.waffen[k] if hab and d.waffen[k] > 0 else "", w.s * (1 + 0.14 * int(d.waffen.get(k, 0))), "" if hab else w.i, _reste(r)], "Verbessern" if hab else "Schmieden", func(): amboss(k), S.genug(r))
	var ru := int(d.ruestung)
	if ru < 5: var r := {"leder": 3 + ru * 2, "eisen": 2 + ru * 2}; _reihe(v, "Rüstung auf Stufe %d: mehr Leben, weniger Schaden\n%s" % [ru + 1, _reste(r)], "Fertigen", func(): _ruest(r), S.genug(r))
func _ruest(r: Dictionary) -> void:
	for k in r: S.nimm(k, -r[k], true)
	S.d.ruestung = int(S.d.ruestung) + 1; Ton.spiel("amboss"); S.sag("Rüstung Stufe %d" % S.d.ruestung, "gross"); schmiede()
func amboss(k: String) -> void:
	var v := fenster("Am Amboss: " + S.WAFFEN[k].n, 700); var a := Amboss.new(); a.custom_minimum_size = Vector2(620, 170); v.add_child(a); text(v, "Tippe, wenn der Funke im hellen Bereich ist."); var b := _knopf_neu(v, "Hämmern!", func(): pass); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size.y = 90
	b.button_down.connect(func():
		if a.fertig: return
		a.schlag(); Ton.spiel("amboss", 0.6 + a.letzt * 0.5, a.letzt * 0.15 - 0.1)
		if a.n >= 3:
			a.fertig = true; var g := a.summe / 3.0; var r := S.rez(k); for q in r: S.nimm(q, -int(r[q]), true)
			if S.d.waffen.has(k): S.d.waffen[k] = int(S.d.waffen[k]) + 1
			else: S.d.waffen[k] = 0
			S.d.guete[k] = maxf(float(S.d.guete.get(k, 0.0)), snappedf(g * 0.15, 0.01)); S.d.waffe = k; h.held.ruest(); Ton.spiel("level"); S.speichern(); text(v, "%s Güte: +%d %% Schaden." % ["Ein Meisterstück!" if g > 0.85 else "Gute Arbeit." if g > 0.5 else "Es ist eine Klinge. Irgendwie.", roundi(g * 15)], 24, GOLD); b.text = "Zurück zur Schmiede"; b.pressed.connect(schmiede))
class Amboss extends Control:
	var t := 0.0
	var n := 0
	var summe := 0.0
	var letzt := 0.0
	var fertig := false
	var ziel := 0.6
	var auf := 0.0
	func x() -> float: return 0.5 + 0.5 * sin(t * (2.6 + n * 0.8))
	func schlag() -> void: letzt = clampf(1.15 - absf(x() - ziel) * 5.0, 0.0, 1.0); summe += letzt; n += 1; auf = 1.0; ziel = randf_range(0.2, 0.8)
	func _process(dt: float) -> void: if not fertig: t += dt; auf = maxf(0, auf - dt * 2); queue_redraw()
	func _draw() -> void:
		var w := size.x; draw_rect(Rect2(0, 70, w, 40), Color(0.10, 0.08, 0.1)); for i in 12: var a := 1.0 - i / 12.0; draw_rect(Rect2((ziel - 0.12 * a) * w, 70, 0.24 * a * w, 40), Color(1, 0.35 + 0.4 * (1 - a), 0.1, 0.13))
		draw_circle(Vector2(x() * w, 90), 14 + auf * 26, Color(1, 0.8, 0.4, 1.0 - auf * 0.5)); for i in 3: draw_circle(Vector2(w * 0.5 - 40 + i * 40, 30), 9, Color(1, 0.7, 0.3) if i < n else Color(0.3, 0.27, 0.25))
func brett(z: String) -> void:
	var v := fenster("Aushang"); var d := S.d
	for a in d.aushang.duplicate():
		var da: bool = a.n >= a.need if a.art == "jagd" else S.hab(a.was) >= a.need if a.art == "liefer" else z == a.was
		if (a.z == z or a.art == "brief") and da: _reihe(v, "Erledigt: " + a.t, "%d Gold nehmen" % a.gold, func():
			if a.art == "liefer": S.nimm(a.was, -int(a.need), true)
			d.aushang.erase(a); S.gold(int(a.gold)); S.ruf(2); S.erfahrung(25); d["fertig"] = d.get("fertig", []) + [a.id]; S.speichern(); brett(z))
	text(v, "Neue Aufträge", 25, GOLD); var w := 0
	for a in S.aushang_neu(z):
		if a.id in d.get("fertig", []) or d.aushang.any(func(b): return b.id == a.id): continue
		w += 1; _reihe(v, "%s, Lohn %d Gold" % [a.t, a.gold], "Annehmen", func(): d.aushang.append(a); Ton.spiel("quest"); brett(z))
	if w == 0: text(v, "Heute hängt hier nichts mehr. Morgen gibt es neue Zettel.")
	if z in S.ZID:
		var q: Dictionary = S.g.auftrag[z]
		if d.tot.has(q.giver): text(v, "Jemand hat mit zittriger Hand geschrieben:", 21, GOLD); _reihe(v, "%s. Wer hilft uns, jetzt, wo sonst niemand mehr da ist?" % q.name, ["Annehmen", "Läuft", "Läuft", "Abschließen", "Erledigt"][int(d.q[z])], func(): zu(); h.haupt_schritt(z), int(d.q[z]) in [0, 3])
func kartenbild() -> void:
	var v := fenster("Karte", minf(size.x - 40, 1180)); text(v, "Tippe auf einen entdeckten Ort, um dorthin zu reisen.", 18); var k := Karte.new(); k.h = h; k.ui = self; k.custom_minimum_size = Vector2(1100, 1100); v.add_child(k); await get_tree().process_frame
	if is_instance_valid(k): (k.get_parent().get_parent() as ScrollContainer).scroll_vertical = int((h.held.position.z + 768) / 1536.0 * 1100 - 220) if W.kerker == null else 0
class Karte extends Control:
	var h
	var ui
	func q(x: float, z: float) -> Vector2: return Vector2((x + 768) / 1536.0, (z + 768) / 1536.0) * 1100.0
	func orte() -> Array:
		var o := []
		for z in W.info.zonen: o.append({"id": z.id, "name": z.dorf, "x": z.v[0], "z": z.v[1], "dorf": 1})
		return o + W.info.poi
	func _draw() -> void:
		draw_texture_rect(ui.karte, Rect2(0, 0, 1100, 1100), false)
		var voll := []; var alle := orte(); alle.sort_custom(func(a, b): return _rang(a) < _rang(b))
		for o in alle:
			var p := q(o.x, o.z); if o.id in S.d.orte: draw_circle(p, 8 if o.has("dorf") else 6, Color(0.08, 0.05, 0.1)); draw_circle(p, 5 if o.has("dorf") else 3.5, Color(0.93, 0.8, 0.52)); _name(p, o, voll)
			else: ui_t(p, "?", 20)
		if h.auftrag.has("p"): var p := q(h.auftrag.p.x, h.auftrag.p.z); draw_arc(p, 14, 0, TAU, 24, Color(1, 0.75, 0.2), 4)
		var hp: Vector3 = h.oben; var p := q(hp.x, hp.z); draw_set_transform(p, -h.held.yaw); draw_colored_polygon(PackedVector2Array([Vector2(0, 15), Vector2(-9, -9), Vector2(9, -9)]), Color(0.75, 0.4, 1)); draw_set_transform(Vector2.ZERO)
	func _rang(o: Dictionary) -> int: return 0 if o.has("dorf") else 2 if o.has("klein") else 1
	func _name(p: Vector2, o: Dictionary, voll: Array) -> void:
		# Namen, die sich überdecken würden, rutschen unter den Punkt oder entfallen
		var g := 24 if o.has("dorf") else 18 if not o.has("klein") else 15; var b: float = ui.f1.get_string_size(o.name, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		for dy in [-13.0, 11.0 + g * 0.7]:
			var r := Rect2(p.x - b * 0.5, p.y + dy - g * 0.8, b, g); if voll.any(func(v): return v.intersects(r)): continue
			voll.append(r); ui_t(p + Vector2(0, dy), o.name, g); return
	func ui_t(p: Vector2, t: String, g: int) -> void: var f: Font = ui.f1; p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x * 0.5; draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, 6, Color(0.05, 0.03, 0.08, 0.85)); draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, Color(1, 0.95, 0.85))
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			for o in orte(): if o.id in S.d.orte and q(o.x, o.z).distance_to(e.position) < 28: h.reise(o); return
