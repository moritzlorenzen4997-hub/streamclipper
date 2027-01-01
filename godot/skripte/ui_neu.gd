extends RefCounted
# Titelbild und Charaktererstellung
const St := preload("res://skripte/ui_stil.gd")
# Umhang: Name, Farbe (a = Stärke der Färbung, 0 = Stoff wie gewebt). Flamme: Name, innen, außen
const UMHANG := [["Moorgrau", Color(1, 1, 1, 0.0)], ["Rabenschwarz", Color(0.13, 0.12, 0.15, 0.9)], ["Ochsenblut", Color(0.50, 0.08, 0.07, 0.85)], ["Tannengrün", Color(0.12, 0.33, 0.16, 0.85)], ["Mitternacht", Color(0.12, 0.18, 0.46, 0.85)], ["Zunftgold", Color(0.72, 0.48, 0.12, 0.85)], ["Pflaume", Color(0.36, 0.12, 0.42, 0.85)], ["Schneeweiß", Color(0.86, 0.86, 0.84, 0.85)]]
const FLAMME := [["Schatten", Color(0.72, 0.28, 1.0), Color(0.30, 0.04, 0.70)], ["Glut", Color(1.0, 0.80, 0.40), Color(1.0, 0.25, 0.03)], ["Gift", Color(0.80, 1.0, 0.60), Color(0.15, 0.60, 0.10)], ["Geist", Color(0.80, 1.0, 1.0), Color(0.10, 0.50, 0.80)], ["Königlich", Color(1.0, 0.95, 0.70), Color(0.90, 0.60, 0.10)], ["Blutmond", Color(1.0, 0.45, 0.45), Color(0.65, 0.02, 0.08)]]
const NAMEN := ["Gerwin Halbschuh", "Isolde Donnerknie", "Balduin der Pünktliche", "Hedwig Krähenfuß", "Ottokar Ohneplan", "Brunhilde Butterblum", "Kunibert Zugluft", "Swantje Sturmhut", "Wendelin Fastheld", "Mechthild Messerscharf", "Eberwin Spätdran", "Ragna Rübenschreck", "Tassilo Trittfest", "Gundula Glimpflich", "Fridolin Finsterling", "Adelheid Aschewind", "Hartmut Hinterhalt", "Yrsa Ohnezahn", "Lothar Leisetritt", "Walburga Wetterfest", "Knut Kellerlicht", "Sieglinde Sonstwer", "Burkhard Beinahe", "Ute die Unvermeidliche"]
const START := ["wucht", "feuersturm", "tiefe", "auge"]
var ui: Ui
var h: Haupt
var fig := {"n": "", "her": "soeldner", "umhang": 0, "flamme": 0, "gr": 1.0}
var plus := {}
var koennen := "wucht"
var puppe
var seite := 0
var w: Control
var mitte: Control
var fertig: Callable
func _init(u: Ui) -> void: ui = u; h = u.h

# ── Titelbild ──
func titelbild() -> void:
	var c := Control.new(); ui.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.menue = c; c.set_meta("obj", self); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var g := Gradient.new(); g.colors = PackedColorArray([Color(0.02, 0.01, 0.03, 0.92), Color(0.02, 0.01, 0.03, 0.55), Color(0.02, 0.01, 0.04, 0)]); g.offsets = PackedFloat32Array([0.0, 0.42, 1.0]); var gt := GradientTexture2D.new(); gt.gradient = g; var tr := TextureRect.new(); tr.texture = gt; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.add_child(tr); tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := St.spalte(c, 10, 430); v.position = Vector2(64 + ui.hud.li, 0); v.size.y = ui.size.y; v.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := St.text(v, "Schattenklinge", 82, Color(1.0, 0.86, 0.58), "grenze-700", false); l.add_theme_color_override("font_outline_color", Color(0.10, 0.03, 0.14, 0.9)); l.add_theme_constant_override("outline_size", 14); St.linie(v); St.text(v, "Fünf Länder. Eine Klinge, die flüstert.", 23, St.PAPIER, "alegreya-500i"); var abst := Control.new(); abst.custom_minimum_size.y = 10; v.add_child(abst); var t := St.spalte(v, 10); _titeltasten(t)
func _gr(b: Button, br := 400.0, ho := 60.0) -> Button: b.custom_minimum_size = Vector2(br, ho); b.add_theme_font_size_override("font_size", 25 if br > 200.0 else 20); return b
func _titeltasten(t: Control) -> void:
	St.leeren(t); var da: bool = S.gibt() and S.lesbar; var frei := 0; var viele := 0
	for n in range(1, S.PLAETZE + 1):
		if S.gibt(n): viele += 1
		elif frei == 0: frei = n
	if da: var f: Dictionary = S.d.figur; _gr(St.taste(t, "Weiterspielen", func(): h.beginne(false), true, "i_flamme")); St.text(t, "Platz %d: %s, Stufe %d, Tag %d" % [S.platz, f.get("n", "Wanderer"), S.d.stufe, S.d.tag], 18, St.MATT)
	elif S.gibt(): St.text(t, "Platz %d lässt sich nicht lesen. Die Datei bleibt liegen, bis du sie überschreibst." % S.platz, 18, St.MATT)
	if viele > 0: _gr(St.taste(t, "Spielstände", func(): Ton.spiel("ui"); _plaetze(t, false)))
	_gr(St.taste(t, "Neues Spiel", func():
		if viele == 0: _neu(1)
		else: Ton.spiel("ui"); _plaetze(t, true), true, "i_held"))
	_gr(St.taste(t, "Welt ansehen", func(): Ton.spiel("ui"); load("res://skripte/betrachter.gd").new(h).auf(), true, "i_karte"))
# Die vier Speicherplätze: zum Weiterspielen oder um dort neu zu beginnen
func _plaetze(t: Control, neu: bool) -> void:
	St.leeren(t); St.titel(t, "Wo soll die neue Reise liegen?" if neu else "Welche Reise?", 28)
	for n in range(1, S.PLAETZE + 1):
		var i: Dictionary = S.info(n); var r := St.reihe(t, 8); var tx := "%d   Leer" % n
		if i.has("kaputt"): tx = "%d   Nicht lesbar" % n
		elif not i.is_empty(): tx = "%d   %s, Stufe %d" % [n, i.name, i.stufe]
		var b := _gr(St.taste(r, tx, func(): _nimm(t, n, neu, i), neu or not (i.is_empty() or i.has("kaputt"))), 400.0, 58.0); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true
		if i.has("name"): var z := int(i.zeit / 60.0); St.text(r, "Tag %d, %s\n%s" % [i.tag, "%d von 5 Splittern" % i.splitter, "%d:%02d Stunden gespielt" % [z / 60, z % 60] if z > 0 else "Spielzeit unbekannt"], 16, St.MATT, "", false).custom_minimum_size.x = 176
		if not neu and not i.is_empty(): _gr(St.taste(r, "Löschen", func(): _loesche(t, n, i)), 110.0, 58.0)
	_gr(St.taste(t, "Zurück", func(): Ton.spiel("ui"); _titeltasten(t)), 220.0, 50.0)
func _frage(t: Control, text: String, ja: String, f: Callable, zurueck: Callable) -> void:
	St.leeren(t); St.text(t, text, 21); _gr(St.taste(t, ja, f)); _gr(St.taste(t, "Zurück", func(): Ton.spiel("ui"); zurueck.call()))
func _nimm(t: Control, n: int, neu: bool, i: Dictionary) -> void:
	Ton.spiel("ui")
	if not neu:
		var a: int = S.platz; S.setz_platz(n)
		if S.laden(): h.beginne(false)
		else: S.setz_platz(a); S.laden(); S.sag("Dieser Spielstand lässt sich nicht lesen.", "boese"); _plaetze(t, false)
	elif i.is_empty(): _neu(n)
	else: _frage(t, "Auf Platz %d liegt schon %s. Diese Reise wird überschrieben." % [n, "die Reise von %s" % i.name if i.has("name") else "ein unlesbarer Spielstand"], "Ja, hier neu beginnen", func(): _neu(n), func(): _plaetze(t, true))
func _loesche(t: Control, n: int, i: Dictionary) -> void:
	Ton.spiel("ui"); _frage(t, "Die Reise von %s auf Platz %d endgültig löschen?" % [i.get("name", "Unbekannt"), n], "Ja, löschen", func():
		S.loesche(n); if n == S.platz: S.zuletzt(); S.neu(); S.laden()
		if range(1, S.PLAETZE + 1).any(func(k): return S.gibt(k)): _plaetze(t, false)
		else: _titeltasten(t), func(): _plaetze(t, false))
# Erst wenn die Figur fertig ist, wechselt der Platz: Wer die Erstellung abbricht, verliert nichts
func _neu(n: int) -> void: ui.erstellung(func(): S.neuer_stand(n); h.beginne(true, true))

# ── Erstellung ──
func auf(f: Callable) -> void:
	fertig = f; fig.n = NAMEN.pick_random(); for k in Rpg.ATT: plus[k] = 0
	w = Control.new(); ui._auf(w, true); w.set_meta("obj", self); w.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); w.mouse_filter = Control.MOUSE_FILTER_STOP; var g := TextureRect.new(); g.texture = load("res://assets/ui/leder.jpg"); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; w.add_child(g); g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var r: float = 26.0 + maxf(ui.hud.li, ui.hud.re); puppe = load("res://skripte/ui_puppe.gd").new(Vector2(540, 500)); w.add_child(puppe); puppe.position = Vector2(r - 104, 40); puppe.zeig(fig, Rpg.WAFFE.keys()[0]); var hin := St.text(w, "Zum Drehen wischen", 15, St.MATT, "", false); hin.position = Vector2(r + 96, ui.size.y - 30)
	mitte = Control.new(); w.add_child(mitte); mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mitte.offset_left = r + 400; mitte.offset_right = -r; mitte.offset_top = 8; mitte.offset_bottom = -12; _seite()
func _bild() -> void: puppe.zeig(fig, Rpg.HERKUNFT[fig.her].waffe if seite != 1 else "schatten")
func _seite() -> void:
	St.leeren(mitte); var v := St.spalte(mitte, 4); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var ko := St.reihe(v, 10); St.titel(ko, ["Wer bist du?", "Wie siehst du aus?", "Was kannst du?"][seite], 36).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 3: var p := St.zeichen(ko, "i_auftrag", 26); p.modulate = Color.WHITE if i == seite else Color(1, 1, 1, 0.3)
	if seite < 2: St.linie(v)
	var i := St.rolle(v, 5 if seite < 2 else 2); [_wer, _aussehen, _werte][seite].call(i); var u := St.reihe(v, 12); u.alignment = BoxContainer.ALIGNMENT_END
	var b1 := St.taste(u, "Zurück", func():
		Ton.spiel("ui"); seite -= 1
		if seite >= 0: _seite()
		else: w.queue_free(); ui.menue = null; h.titel())
	var b2 := St.taste(u, "Weiter" if seite < 2 else "Aufbrechen", func():
		Ton.spiel("ui")
		if seite < 2: seite += 1; _seite()
		else: _los(), true, "i_haken")
	for b in [b1, b2]: b.custom_minimum_size = Vector2(210, 58); b.add_theme_font_size_override("font_size", 23)
	_bild()
func _wer(v: Control) -> void:
	var z := St.reihe(v, 10); var e := LineEdit.new(); e.text = fig.n; e.max_length = 24; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; e.custom_minimum_size.y = 50; e.placeholder_text = "Name"; e.text_changed.connect(func(t): fig.n = t); e.text_submitted.connect(func(_t): e.release_focus()); z.add_child(e); St.taste(z, "Zufall", func(): Ton.spiel("ui"); fig.n = NAMEN.pick_random(); e.text = fig.n).custom_minimum_size.x = 130
	St.titel(v, "Herkunft", 25); var alle := []
	for k in Rpg.HERKUNFT:
		var d: Dictionary = Rpg.HERKUNFT[k]; var b := Button.new(); b.toggle_mode = true; b.button_pressed = k == fig.her; b.custom_minimum_size.y = 56; b.mouse_filter = Control.MOUSE_FILTER_PASS; v.add_child(b); alle.append([k, b]); var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); b.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); r.offset_left = 14; r.offset_right = -14; r.offset_top = 4; r.offset_bottom = -5; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		St.zeichen(r, d.waffe, 42); var t := St.spalte(r, -7); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.alignment = BoxContainer.ALIGNMENT_CENTER; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; St.text(t, d.n, 22, St.GOLD, "alegreya-700", false); St.text(t, d.i, 17, St.PAPIER, "", false).clip_text = true
		for a in d.att: St.zeichen(r, "a_" + a, 32); St.text(r, "+%d" % d.att[a], 19, St.PAPIER, "alegreya-700", false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			for x in alle: x[1].set_pressed_no_signal(x[0] == k)
			Ton.spiel("ui"); fig.her = k; _bild())
func _farben(v: Control, l: Array, k: String) -> void:
	var z := St.reihe(v, 6); var alle := []; var n := St.text(v, l[int(fig[k])][0], 19, St.MATT)
	for i in l.size():
		var f := St.fach(z, "", Color.TRANSPARENT, Callable(), 58.0); f.wahl = i == int(fig[k]); alle.append(f); var c1: Color = l[i][1]; var c2: Color = l[i][2] if l[i].size() > 2 else c1.darkened(0.45); if c1.a == 0.0: c1 = Color(0.42, 0.45, 0.38); c2 = Color(0.22, 0.24, 0.20)
		var g := Gradient.new(); g.colors = PackedColorArray([Color(c1, 1), Color(c2, 1)]); var t := GradientTexture2D.new(); t.gradient = g; t.width = 32; t.height = 32; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.4, 0.35); t.fill_to = Vector2(1.0, 1.0); var b := TextureRect.new(); b.texture = t; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); b.offset_left = 9; b.offset_top = 9; b.offset_right = -9; b.offset_bottom = -9
		f.pressed.connect(func(): Ton.spiel("ui"); fig[k] = i; n.text = l[i][0]; St.waehl(alle, f); _bild())
func _aussehen(v: Control) -> void:
	St.titel(v, "Umhang", 25); _farben(v, UMHANG, "umhang"); St.titel(v, "Flamme der Klinge", 25); _farben(v, FLAMME, "flamme"); St.titel(v, "Körpergröße", 25); var z := St.reihe(v, 14); var s := HSlider.new(); s.min_value = 0.94; s.max_value = 1.06; s.step = 0.01; s.value = fig.gr; s.custom_minimum_size = Vector2(0, 50); s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(s); var t := func(x: float) -> String: return "%.2f m. %s" % [1.80 * x, "Passt durch jede Tür." if x < 0.98 else "Durchschnitt, aber mit Würde." if x < 1.03 else "Balken bitte beachten."]
	var l := St.text(v, t.call(fig.gr), 19, St.MATT); s.value_changed.connect(func(x): fig.gr = x; l.text = t.call(x); _bild())
func _frei() -> int:
	var n := 5
	for k in plus: n -= plus[k]
	return n
func _werte(v: Control) -> void:
	St.titel(v, "Eine Fähigkeit bringst du schon mit", 24); var z0 := St.reihe(v, 8); var alle := []; var i := St.text(v, "", 18)
	for k in START: var f := St.fach(z0, "z_" + k, Color(0.8, 0.62, 0.34), Callable(), 60.0); f.wahl = k == koennen; alle.append(f); f.pressed.connect(func(): Ton.spiel("ui"); koennen = k; i.text = "%s: %s" % [Rpg.KOENNEN[k].n, Rpg.KOENNEN[k].i]; St.waehl(alle, f))
	i.reparent(z0); i.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; i.size_flags_vertical = Control.SIZE_FILL
	i.text = "%s: %s" % [Rpg.KOENNEN[koennen].n, Rpg.KOENNEN[koennen].i]
	var kopf := St.titel(v, "", 25); var li := []; var neu := func():
		kopf.text = "Attribute, noch %d frei" % _frei() if _frei() > 0 else "Attribute, alles verteilt"
		for x in li: x[1].text = str(3 + int(Rpg.HERKUNFT[fig.her].att.get(x[0], 0)) + plus[x[0]]); x[2].disabled = plus[x[0]] < 1; x[3].disabled = _frei() < 1
	for k in Rpg.ATT:
		var z := St.reihe(v, 10); St.zeichen(z, "a_" + k, 40); var t := St.spalte(z, -6); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.text(t, Rpg.ATT[k][0], 20, St.GOLD, "alegreya-700", false); St.text(t, Rpg.ATT[k][1], 16, St.PAPIER, "", false).clip_text = true
		var m := St.taste(z, "−", func(): Ton.spiel("ui"); plus[k] -= 1; neu.call()); var n := St.text(z, "3", 26, St.PAPIER, "alegreya-700", false); n.custom_minimum_size.x = 34; n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var p := St.taste(z, "+", func(): Ton.spiel("ui"); plus[k] += 1; neu.call())
		for b in [m, p]: b.custom_minimum_size = Vector2(58, 43); b.add_theme_font_size_override("font_size", 25)
		li.append([k, n, m, p])
	neu.call()
func _los() -> void:
	var her: Dictionary = Rpg.HERKUNFT[fig.her]; fig.n = str(fig.n).strip_edges(); if fig.n == "": fig.n = NAMEN.pick_random()
	S.neu(); S.d.figur = fig.duplicate(); for k in Rpg.ATT: S.d.att[k] = 3 + int(her.att.get(k, 0)) + int(plus[k])
	S.d.punkte = _frei(); S.d.koennen[koennen] = 1; S.d.inv.append(Rpg.neu("waffe", her.waffe, 1, 1)); S.rechne(); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); Ton.spiel("level")
	w.queue_free(); ui.menue = null; fertig.call()
