class_name NetzHud extends Control
# Kleine Anzeige: offene Runde, Schnellrufe, Anfragen anderer, Aufstellung im Kampf. Unsichtbar und ruhend, wenn nichts davon gebraucht wird.
var h
var kasten: PanelContainer
var antwort: Callable
var rest := 0.0
var knopf: Button
var liste: PanelContainer
func _init(haupt) -> void: h = haupt
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; set_process(false); knopf = Button.new(); knopf.text = "Runde"; knopf.visible = false; knopf.focus_mode = FOCUS_NONE; add_child(knopf); knopf.pressed.connect(_schnell); Netz.geaendert.connect(_neu)
func _neu() -> void: if Netz.offen(): set_process(true)
func wach() -> void: set_process(true)
func _process(dt: float) -> void:
	var a = Netz.arena(); var kampf: bool = a != null and a.im_kampf(); var an := Netz.offen(); knopf.visible = an and h.zustand == "spiel"
	if knopf.visible: knopf.text = "Runde (%d)" % (Netz.leute.size() + 1); knopf.position = Vector2(size.x - 330, 14)
	elif liste: _liste_weg()
	if kasten: kasten.reset_size(); rest -= dt; if rest <= 0.0: _sag(false)
	if kampf or _malt: queue_redraw()
	_malt = kampf; if not an and not kampf and kasten == null: set_process(false); queue_redraw()
var _malt := false
func _draw() -> void:
	var a = Netz.arena(); if a == null or not a.im_kampf() or h.zustand not in ["spiel", "tot"]: return
	var ich_s := int(a._eintrag(a.mein_e()).get("s", 0)); var y := [104.0, 104.0]; var f: Font = h.ui.f2; var cx := size.x * 0.5
	for t in a.kampf.t:
		var s := 0 if int(t.s) == ich_s else 1; var hp: float = S.d.hp / S.max_hp() if t.e == a.mein_e() else a.figuren[t.e].hp / a.figuren[t.e].mhp if a.figuren.has(t.e) and is_instance_valid(a.figuren[t.e]) else 0.0; if a.kampf.raus.has(t.e): hp = 0.0
		var x := cx - 256.0 if s == 0 else cx + 36.0; var n: String = t.n; var c := Color(0.95, 0.91, 0.83, 1.0 if hp > 0.0 else 0.4); var br := f.get_string_size(n, 0, -1, 17).x; var p := Vector2(x if s == 1 else x + 220.0 - br, y[s] - 5.0); draw_string_outline(f, p, n, 0, -1, 17, 5, Color(0.03, 0.02, 0.05, 0.8 * c.a)); draw_string(f, p, n, 0, -1, 17, c)
		var r := Rect2(x, y[s], 220, 7); draw_rect(r.grow(1.5), Color(0.03, 0.02, 0.05, 0.75)); var b := 220.0 * clampf(hp, 0.0, 1.0); draw_rect(Rect2(x + (220.0 - b if s == 0 else 0.0), y[s], b, 7), Color(0.32, 0.58, 0.88) if s == 0 else Color(0.80, 0.24, 0.18)); y[s] += 32.0
	var u := str(maxi(0, int(Arena.DAUER - maxf(0.0, a.kampf.z)))); draw_string_outline(h.ui.f1, Vector2(cx - 40, 112), u, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, 6, Color(0.03, 0.02, 0.05, 0.8)); draw_string(h.ui.f1, Vector2(cx - 40, 112), u, HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color(0.93, 0.80, 0.52))
func frage(t: String, ja: String, nein: String, f: Callable, wappen := []) -> void:
	if kasten: _sag(false)
	antwort = f; rest = 18.0; kasten = PanelContainer.new(); add_child(kasten); var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 14); kasten.add_child(z); if wappen.size() == 4: z.add_child(Gilde.Bild.new(wappen, 74))
	var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; z.add_child(v); h.ui.text(v, t, 20).custom_minimum_size.x = 390; var k := HBoxContainer.new(); v.add_child(k)
	for e in [[ja, true], [nein, false]]: var b: Button = h.ui._knopf_neu(k, e[0], func(): _sag(e[1])); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.focus_mode = FOCUS_NONE
	kasten.custom_minimum_size = Vector2(520, 0); kasten.position = Vector2((size.x - 520) * 0.5, 66); Ton.spiel("quest", 0.7); wach()
func _sag(ja: bool) -> void:
	if kasten == null: return
	kasten.queue_free(); kasten = null; var f := antwort; antwort = Callable(); if f.is_valid(): f.call(ja)
func frage_weg() -> void: if kasten: kasten.queue_free(); kasten = null; antwort = Callable()
func _liste_weg() -> void: if liste: liste.queue_free(); liste = null
func _schnell() -> void:
	if liste: _liste_weg(); return
	liste = PanelContainer.new(); add_child(liste); var v := VBoxContainer.new(); liste.add_child(v); var g := GridContainer.new(); g.columns = 3; v.add_child(g)
	for i in Netz.RUFE.size(): _k(g, Netz.RUFE[i], func(): Netz.rufe(i))
	var z := HBoxContainer.new(); v.add_child(z)
	for i in Netz.GESTEN.size(): _k(z, Netz.GESTEN[i][0], func(): Netz.geste(i))
	liste.position = Vector2(size.x - 700, 66); liste.custom_minimum_size = Vector2(660, 0)
func _k(p: Node, t: String, f: Callable) -> void: var b := Button.new(); b.text = t; b.focus_mode = FOCUS_NONE; b.custom_minimum_size = Vector2(0, 44); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_size_override("font_size", 17); b.pressed.connect(func(): f.call(); _liste_weg()); p.add_child(b)
