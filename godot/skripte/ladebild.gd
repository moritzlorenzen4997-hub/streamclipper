extends Control
# Ladebild: Ansichten aus dem Spiel, die langsam ineinander übergehen, dazu ein Hinweis und die Klinge, die sich mit Feuer füllt
const St := preload("res://skripte/ui_stil.gd")
const BILDER := ["lade_dorf", "lade_hoehle", "lade_stadt", "lade_nacht", "lade_berg"]
const RAT := ["Wer im letzten Moment abwehrt, macht aus einem Hieb eine Einladung.", "Ein rotes Zeichen über dem Gegner heißt: nicht blocken, rollen.", "Summt eine Wand, lohnt sich ein zweiter Blick. Und ein erster Hieb.",
	"Ein Lagerfeuer bringt dich sicher durch die Nacht. Meistens.", "Manche Felsen klingen hohl. Das ist selten Zufall.", "Schreckhafte Leute sollten in Grauenfurt keine Fenster zählen.",
	"Händler vergessen ein Verbrechen schneller als die Wache. Aber nicht ihren Preis.", "In den großen Höhlen führt der Weg immer nach vorn. Außer da, wo er fehlt.", "Eine volle Wutleiste macht aus dem dritten Hieb einen Sturm.",
	"Jeder Splitter verändert, was der Schmied dir zutraut.", "Hühner merken sich Gesichter.", "Aus vollem Lauf wird jeder Hieb ein Sprung."]
class Balken extends Range:
	func _draw() -> void:
		var b := size.x; var m := size.y * 0.5; var k := value / max_value; var form := func(x0: float, x1: float, d: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x0, m - d), Vector2(x1 - 16, m - d), Vector2(x1, m), Vector2(x1 - 16, m + d), Vector2(x0, m + d)])
		draw_colored_polygon(form.call(0.0, b, 5.0), Color(0.05, 0.04, 0.07, 0.8)); draw_rect(Rect2(-26, m - 3, 20, 6), Color(0.45, 0.30, 0.20)); draw_rect(Rect2(-6, m - 13, 6, 26), Color(0.86, 0.68, 0.38))
		if k > 0.02:
			var e := maxf(20.0, b * k); for i in 3: draw_colored_polygon(form.call(0.0, e, 9.0 - i * 2.6), Color(0.56, 0.22, 1.0, 0.16 + i * 0.1))
			draw_colored_polygon(form.call(0.0, e, 3.0), Color(0.93, 0.80, 1.0))
	func _value_changed(_v: float) -> void: queue_redraw()
var balken: Range
var _b := []
var _i := 0
var _t := 0.0
var _rt := 0.0
var _rat: Label
var _geht := false
func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; texture_filter = TEXTURE_FILTER_LINEAR; var g := ColorRect.new(); g.color = Color(0.03, 0.025, 0.05); add_child(g); g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for k in 2: var t := TextureRect.new(); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; add_child(t); t.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _b.append(t)
	_i = randi() % BILDER.size(); _b[0].texture = _hol(_i); _b[1].modulate.a = 0.0
	var gr := Gradient.new(); gr.colors = PackedColorArray([Color(0.02, 0.01, 0.03, 0.35), Color(0.02, 0.01, 0.03, 0.0), Color(0.02, 0.01, 0.03, 0.88)]); gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); var gt := GradientTexture2D.new(); gt.gradient = gr; gt.fill_to = Vector2(0, 1); var s := TextureRect.new(); s.texture = gt; s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; add_child(s); s.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := VBoxContainer.new(); add_child(v); v.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); v.offset_top = -186; v.offset_bottom = -30; v.alignment = BoxContainer.ALIGNMENT_END; v.add_theme_constant_override("separation", 10)
	var l := St.text(v, "Schattenklinge", 74, Color(1.0, 0.86, 0.58), "grenze-700", false); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.14, 0.9)); l.add_theme_constant_override("outline_size", 12)
	balken = Balken.new(); balken.custom_minimum_size = Vector2(560, 26); balken.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(balken)
	_rat = St.text(v, RAT[randi() % RAT.size()], 22, St.PAPIER, "alegreya-500i"); _rat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func _hol(i: int) -> Texture2D: var p := "res://assets/ui/%s.jpg" % BILDER[i]; return load(p) if ResourceLoader.exists(p) else null
func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if _geht: modulate.a -= dt * 1.6; if modulate.a <= 0.0: queue_free()
	_t += dt; _rt += dt; if _rt > 6.0: _rt = 0.0; _rat.text = RAT[randi() % RAT.size()]
	# Die Bilder wandern langsam; alle paar Sekunden löst das nächste das vorige ab
	var k := clampf((_t - 5.0) / 1.2, 0.0, 1.0); if _t > 5.0 and _b[1].texture == null: _i = (_i + 1) % BILDER.size(); _b[1].texture = _hol(_i)
	_b[1].modulate.a = k; for t in _b: t.pivot_offset = size * 0.5
	_b[0].scale = Vector2.ONE * (1.03 + _t * 0.006); _b[1].scale = Vector2.ONE * (1.03 + maxf(0.0, _t - 5.0) * 0.006)
	if k >= 1.0: _b[0].texture = _b[1].texture; _b[1].texture = null; _t -= 5.0; _b[1].modulate.a = 0.0; _b[0].scale = Vector2.ONE * (1.03 + _t * 0.006)
func weg() -> void: _geht = true; mouse_filter = MOUSE_FILTER_IGNORE
