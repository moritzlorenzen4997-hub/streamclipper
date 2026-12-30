# Gemeinsames Aussehen der Oberfläche: Bildatlanten, Rahmen, Schriften, kleine Bausteine
const A: Dictionary = preload("res://skripte/ui_atlas.gd").A
const GOLD := Color(0.96, 0.80, 0.48)
const PAPIER := Color(0.95, 0.91, 0.83)
const MATT := Color(0.74, 0.68, 0.60)
const TINTE := Color(0.17, 0.10, 0.055)
const TINTE2 := Color(0.45, 0.13, 0.06)
const GUT := Color(0.52, 0.92, 0.46)
const SCHLECHT := Color(1.0, 0.46, 0.38)
static var _b := [null, null, null]
static var _t := {}
static func bild(i: int) -> Texture2D:
	if _b[i] == null: _b[i] = load("res://assets/ui/" + ["hud", "dinge", "zauber"][i] + ".png")
	return _b[i]
static func gibt(n: String) -> bool: return A.has(n)
static func ort(n: String) -> Rect2: return A[n][1]
static func tex(n: String) -> AtlasTexture:
	if not _t.has(n): var t := AtlasTexture.new(); t.atlas = bild(A[n][0]); t.region = A[n][1]; t.filter_clip = true; _t[n] = t
	return _t[n]
# Bild aus dem Atlas mittig auf p, Breite b (Höhe im Verhältnis)
static func mal(c: CanvasItem, n: String, p: Vector2, b: float, f := Color.WHITE) -> void:
	if not A.has(n): return
	var r: Rect2 = A[n][1]; var g := Vector2(b, b * r.size.y / r.size.x); c.draw_texture_rect_region(bild(A[n][0]), Rect2(p - g * 0.5, g), r, f)
static func malr(c: CanvasItem, n: String, z: Rect2, f := Color.WHITE) -> void: c.draw_texture_rect_region(bild(A[n][0]), z, A[n][1], f)
# rundes Bild (für die Zauberknöpfe), anteil 0..1 als Uhr ab zwölf
static var _kreis := {}
static func rund(c: CanvasItem, n: String, p: Vector2, r: float, f := Color.WHITE) -> void:
	if not A.has(n): return
	var o: Rect2 = A[n][1]; var t := bild(A[n][0]); var g := t.get_size(); var pt := PackedVector2Array(); var uv := PackedVector2Array(); var m := o.get_center(); var h := o.size.x * 0.49
	for i in 28: var v := Vector2.from_angle(i / 28.0 * TAU); pt.append(p + v * r); uv.append((m + v * h) / g)
	c.draw_colored_polygon(pt, f, uv, t)
static func tortenstueck(c: CanvasItem, p: Vector2, r: float, a: float, f: Color) -> void:
	if a <= 0.005: return
	var pt := PackedVector2Array([p]); var n := maxi(2, ceili(a * 32)); for i in n + 1: pt.append(p + Vector2.from_angle(-PI / 2 - a * TAU + i * a * TAU / n) * r)
	c.draw_colored_polygon(pt, f)

# 9-Felder-Rahmen aus dem Atlas; die Bilder sind doppelt aufgelöst, darum mit halbem Maß gezeichnet
class Rahmen extends StyleBox:
	var n: String; var r: float; var f := Color.WHITE; var k := 0.5; var voll := true
	func _init(name_: String, rand: float, innen := Vector4(-1, 0, 0, 0), farbe := Color.WHITE, mass := 0.5) -> void:
		n = name_; r = rand; f = farbe; k = mass; var i := innen if innen.x >= 0 else Vector4.ONE * rand * mass
		content_margin_left = i.x; content_margin_top = i.y; content_margin_right = i.z; content_margin_bottom = i.w
	func _draw(ci: RID, z: Rect2) -> void:
		var a: Array = A[n]; RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0.0, Vector2(k, k), 0.0, z.position)); RenderingServer.canvas_item_add_nine_patch(ci, Rect2(Vector2.ZERO, z.size / k), a[1], load("res://skripte/ui_stil.gd").bild(a[0]).get_rid(), Vector2(r, r), Vector2(r, r), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, f); RenderingServer.canvas_item_add_set_transform(ci, Transform2D())
static func leer(x := 0.0, y := 0.0) -> StyleBoxEmpty: var s := StyleBoxEmpty.new(); s.content_margin_left = x; s.content_margin_right = x; s.content_margin_top = y; s.content_margin_bottom = y; return s

static var F := {}
static func schrift(n: String) -> Font:
	if not F.has(n): F[n] = load("res://assets/schrift/" + n + ".woff2")
	return F[n]
static func thema() -> Theme:
	var th := Theme.new(); th.default_font = schrift("alegreya-500"); th.default_font_size = 21; var i := Vector4(18, 9, 18, 10)
	th.set_stylebox("normal", "Button", Rahmen.new("taste", 22, i)); th.set_stylebox("hover", "Button", Rahmen.new("taste", 22, i, Color(1.12, 1.10, 1.05))); th.set_stylebox("pressed", "Button", Rahmen.new("taste_an", 22, i)); th.set_stylebox("hover_pressed", "Button", Rahmen.new("taste_an", 22, i)); th.set_stylebox("disabled", "Button", Rahmen.new("taste_aus", 22, i)); th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", PAPIER); th.set_color("font_hover_color", "Button", Color(1, 0.97, 0.9)); th.set_color("font_pressed_color", "Button", Color(1, 0.98, 0.9)); th.set_color("font_hover_pressed_color", "Button", Color(1, 0.98, 0.9)); th.set_color("font_disabled_color", "Button", Color(0.56, 0.52, 0.48)); th.set_color("font_outline_color", "Button", Color(0.05, 0.02, 0.01, 0.85)); th.set_constant("outline_size", "Button", 4); th.set_color("font_color", "Label", PAPIER)
	th.set_stylebox("panel", "PanelContainer", Rahmen.new("fenster", 44, Vector4(26, 20, 26, 20)))
	th.set_stylebox("normal", "LineEdit", Rahmen.new("rinne", 12, Vector4(16, 8, 16, 8))); th.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new()); th.set_stylebox("read_only", "LineEdit", Rahmen.new("rinne", 12, Vector4(16, 8, 16, 8))); th.set_color("font_color", "LineEdit", Color(1, 0.95, 0.85)); th.set_font_size("font_size", "LineEdit", 25)
	th.set_constant("line_spacing", "Label", -3); var bahn := Rahmen.new("rinne", 12, Vector4(4, 7, 4, 7)); th.set_stylebox("slider", "HSlider", bahn); th.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new()); th.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	for q in ["grabber", "grabber_highlight", "grabber_disabled"]: th.set_icon(q, "HSlider", knauf())
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0.30); sb.set_corner_radius_all(4); sb.content_margin_left = 4; sb.content_margin_right = 4; th.set_stylebox("scroll", "VScrollBar", sb); var sg := StyleBoxFlat.new(); sg.bg_color = Color(0.72, 0.53, 0.27, 0.85); sg.set_corner_radius_all(4); sg.border_color = Color(0.25, 0.16, 0.07); sg.set_border_width_all(1)
	for q in ["grabber", "grabber_highlight", "grabber_pressed"]: th.set_stylebox(q, "VScrollBar", sg)
	th.set_stylebox("background", "ProgressBar", Rahmen.new("rinne", 12, Vector4(3, 3, 3, 3))); var pf := StyleBoxFlat.new(); pf.bg_color = GOLD; pf.set_corner_radius_all(3); th.set_stylebox("fill", "ProgressBar", pf)
	return th
static func knauf() -> ImageTexture:
	if not _t.has("#knauf"): var i := bild(0).get_image().get_region(Rect2i(ort("knopf_klein"))); i.resize(44, 44, Image.INTERPOLATE_LANCZOS); _t["#knauf"] = ImageTexture.create_from_image(i)
	return _t["#knauf"]

# ── Bausteine ──
static func ding(i: Dictionary) -> String:
	if i.is_empty(): return ""
	return str(i.typ) if i.art == "waffe" else "%s%d" % [i.art, clampi(int(int(i.st) / 12.0), 0, 3)]
static func stoff(k: String) -> String: return "st_" + k if A.has("st_" + k) else REL.get(k, "st_eisen")
const REL := {"hufnagel": "ring0", "wolfszahn": "amulett0", "mondhaar": "st_sehne", "wachs": "st_leder", "dornherz": "st_ranke", "rabenauge": "amulett2", "irrlicht": "st_essenz", "muenze": "st_muenze", "donnerfeder": "st_sturm", "glutauge": "st_glut", "urherz": "st_schwarz", "sternsplitter": "st_stern", "winter": "st_frost", "schuppe": "st_drache"}
static func stoff_farbe(k: String) -> Color: return Rpg.Q[int(Rpg.STOFF[k][2])][1]
static func zeichen(p: Node, n: String, b: float) -> TextureRect:
	var t := TextureRect.new(); t.texture = tex(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(b, b); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.add_child(t); return t
static func text(p: Node, t: String, gr := 20, c := PAPIER, f := "", um := true) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", gr); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if um: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if f != "": l.add_theme_font_override("font", schrift(f))
	p.add_child(l); return l
static func titel(p: Node, t: String, gr := 26, c := GOLD) -> Label: return text(p, t, gr, c, "grenze-500", false)
static func linie(p: Node) -> TextureRect: var t := TextureRect.new(); t.texture = tex("zierlinie"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(0, 13); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(t); return t
static func taste(p: Node, t: String, f: Callable, an := true, z := "") -> Button:
	var b := Button.new(); b.text = t; b.disabled = not an; b.pressed.connect(f); b.custom_minimum_size.y = 50; b.mouse_filter = Control.MOUSE_FILTER_PASS
	if z != "": b.icon = tex(z); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 30); b.add_theme_constant_override("h_separation", 8)
	p.add_child(b); return b
static func reihe(p: Node, abst := 8) -> HBoxContainer: var z := HBoxContainer.new(); z.add_theme_constant_override("separation", abst); p.add_child(z); return z
static func spalte(p: Node, abst := 6, breit := 0.0) -> VBoxContainer: var z := VBoxContainer.new(); z.add_theme_constant_override("separation", abst); z.custom_minimum_size.x = breit; p.add_child(z); return z
static func tafel(p: Node, art := "fenster", breit := 0.0, innen := Vector4(18, 14, 18, 14)) -> VBoxContainer:
	var t := PanelContainer.new(); t.custom_minimum_size.x = breit; t.add_theme_stylebox_override("panel", Rahmen.new(art, {"fenster": 44.0, "pergament": 26.0, "karte9": 20.0, "fach": 22.0}[art], innen)); p.add_child(t); var v := spalte(t, 6); v.set_meta("tafel", t); return v
static func rolle(p: Node, abst := 6) -> VBoxContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.scroll_deadzone = 12; p.add_child(s); var v := spalte(s, abst); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return v
static func leeren(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()

# Fach mit Gegenstand, Stoff oder Fähigkeit: Bild, Rahmenfarbe nach Seltenheit, Zahl unten rechts
class Fach extends Button:
	var n := ""; var q := Color.TRANSPARENT; var zahl := ""; var marke := ""; var wahl := false; var grau := false; var leerbild := ""; var pfeil := 0; var hell := false
	func _init(g := 72.0) -> void:
		custom_minimum_size = Vector2(g, g); size_flags_vertical = Control.SIZE_SHRINK_BEGIN; mouse_filter = Control.MOUSE_FILTER_PASS
		for s in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	func _draw() -> void:
		var St := load("res://skripte/ui_stil.gd"); var g := size; var m := g * 0.5; St.malr(self, "fach", Rect2(Vector2.ZERO, g))
		if n == "" and leerbild != "": St.mal(self, leerbild, m, g.x * 0.52, Color(1, 1, 1, 0.28))
		if q.a > 0.0: St.malr(self, "punkt", Rect2(g * 0.06, g * 0.88), Color(q, 0.42))
		if n != "": St.mal(self, n, m, g.x * 0.84, Color(0.42, 0.42, 0.46) if grau else Color.WHITE)
		if q.a > 0.0: St.malr(self, "rahmen", Rect2(Vector2.ZERO, g), Color(q * (0.55 if grau else 1.0), 1.0))
		if button_pressed or is_pressed(): draw_rect(Rect2(Vector2.ZERO, g).grow(-5), Color(1, 0.9, 0.6, 0.16))
		if wahl: St.malr(self, "rahmen", Rect2(Vector2.ZERO, g).grow(3), Color(1.0, 0.93, 0.70)); St.malr(self, "rahmen", Rect2(Vector2.ZERO, g).grow(5), Color(1.0, 0.85, 0.45, 0.6))
		var f: Font = St.schrift("alegreya-700")
		if zahl != "": var b := f.get_string_size(zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; var p := Vector2(g.x - b - 8, g.y - 9); draw_string_outline(f, p, zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, 0.9)); draw_string(f, p, zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.96, 0.86))
		if marke != "": St.mal(self, marke, Vector2(16, 16), 24)
		if pfeil != 0: draw_set_transform(Vector2(g.x - 15, 15), 0.0 if pfeil > 0 else PI); St.mal(self, "i_pfeil", Vector2.ZERO, 20, Color(0.35, 1.3, 0.35) if pfeil > 0 else Color(1.4, 0.35, 0.3)); draw_set_transform(Vector2.ZERO)
static func fach(p: Node, n: String, q: Color, f: Callable, g := 72.0) -> Fach:
	var x := Fach.new(g); x.n = n; x.q = q; p.add_child(x)
	if f.is_valid(): x.pressed.connect(f)
	return x
# Auswahl unter mehreren Fächern umsetzen
static func waehl(alle: Array, f) -> void: for a in alle: a.wahl = a == f; a.queue_redraw()
