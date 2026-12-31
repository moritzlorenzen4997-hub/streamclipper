class_name Ui extends Control
# Oberfläche: Eingabe, Dialoge, Fenster. Die Anzeige im Spiel steckt in ui_hud.gd, die großen Menüs in ui_held.gd, ui_schmiede.gd, ui_laden.gd und ui_neu.gd
const St := preload("res://skripte/ui_stil.gd")
var h: Haupt
var f1: Font
var f2: Font
var zahlen := []
var rufe := []
var rot := 0.0
var schwarz := 0.0
var schreck := 0.0
var touch := false
var stick := -1
var stick0 := Vector2.ZERO
var stickp := Vector2.ZERO
var blickf := -1
var blick := Vector2.ZERO
var gedrueckt := {}
var halten := {}             # Finger -> Knopf
var _roll_t := -1.0          # wie lange der Rollen-Knopf schon gedrückt ist, -1 = nicht
var hud
var menue: Control
var dlg: Control
var karte: Texture2D
var _dn: Label
var _dt: Label
var _dw: VBoxContainer
var _zeilen := []
var _ende: Callable
const GOLD := Color(0.96, 0.80, 0.48)
const PAPIER := Color(0.95, 0.91, 0.83)

func _init(haupt: Haupt) -> void: h = haupt
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f1 = St.schrift("grenze-500"); f2 = St.schrift("alegreya-500"); karte = load("res://assets/welt/karte.webp"); touch = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available(); theme = St.thema()
	for i in 3: St.bild(i)
	hud = load("res://skripte/ui_hud.gd").new(self); add_child(hud); _dialog(); S.meldung.connect(melde)

func melde(t: String, art := "") -> void: hud.melde(t, art)
func zahl(p: Vector3, t: String, c: Color) -> void: zahlen.append([p, t, c, 0.9]); if zahlen.size() > 14: zahlen.pop_front()
func ruf(n: Node3D, t: String) -> void:
	if rufe.size() > 0: return
	rufe.append([n, t, clampf(1.6 + t.length() * 0.045, 2.6, 6.0)]); Ton.ruf(n, t)

# ── Eingabe ──
const WISCH := 15.0          # ab so vielen Punkten ist es ein Wischen und kein Tippen
var tipp := {}               # Finger -> [Knopf, Startpunkt, Zeit]
var druck := ""              # Knopf, auf dem gerade ein Finger liegt
var zeit_ := 0.0
func _blicktempo() -> float: return 0.0052 * float(S.d.opt.get("blick", 1.0))
func _knoepfe() -> Dictionary: return hud.knoepfe()
func _input(e: InputEvent) -> void:
	if not h.bereit: return
	if h.zustand != "spiel":
		if e is InputEventKey and e.pressed and not e.echo:
			if h.zustand == "rede" and e.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]: weiter()
			elif e.keycode in [KEY_ESCAPE, KEY_TAB] and h.zustand == "menue": zu()
		return
	if e is InputEventScreenTouch:
		touch = true; var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			var k := _knoepfe(); var best := ""; var bd := 1e9
			for n in k:
				var l: float = p.distance_to(k[n][0]) - k[n][1]
				if l < 3.0 and l < bd: bd = l; best = n
			if best == "schlag": gedrueckt[best] = true; halten[e.index] = best; blickf = e.index if blickf < 0 else blickf; return
			if best == "sprung": gedrueckt[best] = true; return      # am Abgrund zählt jeder Augenblick
			if best == "rolle": gedrueckt[best] = true; halten[e.index] = best; tipp[e.index] = ["", p, zeit_]; return
			if best != "": tipp[e.index] = [best, p, zeit_]; druck = best; return
			if p.x < size.x * 0.42 and stick < 0: stick = e.index; stick0 = p; stickp = p
			elif blickf < 0: blickf = e.index
		else:
			halten.erase(e.index)
			# Alle Knöpfe außer Schwert und Rolle lösen erst beim Loslassen aus. Wer wischt, dreht nur die Kamera
			if tipp.has(e.index):
				var n: String = tipp[e.index][0]; tipp.erase(e.index); druck = ""
				if n != "" and not e.canceled: gedrueckt[n] = true
			if e.index == stick: stick = -1
			if e.index == blickf: blickf = -1
	elif e is InputEventScreenDrag:
		if tipp.has(e.index):
			var t: Array = tipp[e.index]; var frisch: bool = zeit_ - float(t[2]) < 0.25
			# Eine schon gehobene Klinge bleibt oben, auch wenn der Daumen wandert
			if (e.position - t[1]).length() > WISCH and (t[0] != "" or frisch):
				tipp.erase(e.index); druck = ""; if t[0] == "": halten.erase(e.index); _roll_t = -1.0; gedrueckt.erase("rolle")
				if blickf < 0: blickf = e.index; blick += (e.position - t[1]) * _blicktempo()
				return
		if e.index == stick: stickp = e.position
		elif e.index == blickf: blick += e.relative * _blicktempo()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: blick += e.relative * 0.0026
	elif e is InputEventMouseButton and e.pressed and not touch:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_LEFT: gedrueckt["schlag"] = true
		elif e.button_index == MOUSE_BUTTON_RIGHT: gedrueckt["magie"] = true
	elif e is InputEventKey and e.pressed and not e.echo:
		var k = {KEY_SPACE: "rolle", KEY_E: "aktion", KEY_Q: "magie", KEY_1: "magie", KEY_2: "zauber1", KEY_3: "zauber2", KEY_R: "trank", KEY_M: "karte", KEY_ESCAPE: "pause", KEY_J: "schlag", KEY_I: "held", KEY_TAB: "held", KEY_F: "element", KEY_L: "lager", KEY_C: "sprung", KEY_H: "pferd"}.get(e.keycode); if k: gedrueckt[k] = true
# zauber: -1 oder Platz 0..2; halten: Angriffsknopf wird festgehalten (Bogen spannen)
func eingabe() -> Dictionary:
	var v := Vector2.ZERO
	if stick >= 0: v = (stickp - stick0) / 72.0; v.y = -v.y
	else: v = Vector2(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)), int(Input.is_key_pressed(KEY_W)) - int(Input.is_key_pressed(KEY_S)))
	if v.length() > 1.0: v = v.normalized()
	if stick >= 0 and v.length() < 0.15: v = Vector2.ZERO
	var o := {"lauf": v, "blick": blick, "renn": not Input.is_key_pressed(KEY_SHIFT), "zauber": -1}
	for k in ["schlag", "rolle", "magie", "trank", "aktion", "pause", "karte", "lager", "pferd", "sprung"]: o[k] = gedrueckt.get(k, false)
	for i in 3:
		if not gedrueckt.get(["magie", "zauber1", "zauber2"][i], false): continue
		if Rpg.KOENNEN.has(str(S.d.zauber[i])): o.zauber = i
		else: S.sag("Auf diesem Platz liegt kein Zauber. Belegen kannst du ihn unter Fähigkeiten."); o.magie = o.magie and i != 0
	o["halten"] = "schlag" in halten.values() or Input.is_key_pressed(KEY_J) or (not touch and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	# kurz tippen = Rolle beim Loslassen, halten = Klinge heben. Gefesselt zählt jeder Druck sofort
	var unten: bool = "rolle" in halten.values() or Input.is_key_pressed(KEY_SPACE); o["wehr"] = 0; o.rolle = false
	if gedrueckt.get("rolle", false):
		_roll_t = 0.0; if h.held.fessel > 0.0 or not unten: o.rolle = true; _roll_t = -1.0
	elif _roll_t >= 0.0:
		_roll_t += get_process_delta_time()
		if not unten: o.rolle = _roll_t < 0.2; _roll_t = -1.0
	if _roll_t >= 0.0: o.wehr = 2 if _roll_t > 0.16 else 1
	if gedrueckt.get("element", false): S.naechstes_element()
	if gedrueckt.get("held", false): tasche.call_deferred()
	blick = Vector2.ZERO; gedrueckt.clear(); return o
func los() -> void: _roll_t = -1.0; stick = -1; blickf = -1; halten.clear(); tipp.clear(); druck = ""; gedrueckt.clear(); blick = Vector2.ZERO

func _process(dt: float) -> void:
	zeit_ += dt
	for z in zahlen: z[3] -= dt
	while zahlen.size() > 0 and zahlen[0][3] <= 0.0: zahlen.pop_front()
	for r in rufe: r[2] -= dt
	if rufe.size() > 0 and (rufe[0][2] <= 0.0 or not is_instance_valid(rufe[0][0])): rufe.pop_front()
	rot = maxf(0.0, rot - dt * 1.6); schreck = maxf(0.0, schreck - dt * 1.5); schwarz = maxf(0.0, schwarz - minf(dt, 0.05) * 1.3); hud.takt(dt)
	# Hinter einem bildschirmfüllenden Menü muss die Welt nicht gezeichnet werden
	var aus: bool = menue != null and is_instance_valid(menue) and menue.has_meta("voll"); var vp := get_viewport(); if vp.disable_3d != aus: vp.disable_3d = aus
func blende() -> void: schwarz = 1.25

# ── Dialog ──
func _dialog() -> void:
	dlg = PanelContainer.new(); add_child(dlg); dlg.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); dlg.offset_left = 170; dlg.offset_right = -170; dlg.offset_bottom = -16; dlg.grow_vertical = GROW_DIRECTION_BEGIN; dlg.add_theme_stylebox_override("panel", St.Rahmen.new("fenster", 44, Vector4(34, 20, 34, 20))); var v := St.spalte(dlg, 8)
	_dn = St.titel(v, "", 29); _dt = St.text(v, "", 24); _dw = St.spalte(v, 5)
	dlg.visible = false; dlg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: weiter())
func rede(n: String, z: Array, ende := Callable(), wer := {}) -> void:
	h.zustand = "rede"; Ton.redet = true; los(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; _dn.text = n; _zeilen = z.duplicate(); _ende = ende; dlg.visible = true; dlg.set_meta("wer", wer); _zeile()
func _zeile() -> void:
	St.leeren(_dw); var z = _zeilen.pop_front(); var wahl := false
	if z is String: _dt.text = z
	else:
		_dt.text = z[0]; wahl = true; var viele: bool = z.size() > 4; var g := GridContainer.new(); g.columns = 2 if viele else 1; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 5)
		if viele: _dw.add_child(g)
		for i in range(1, z.size()): var a: Array = z[i]; _knopf_neu(g if viele else _dw, a[0], func(): _dwahl(a[1]))
	Ton.sprich(_dt.text, dlg.get_meta("wer")); dlg.set_meta("wahl", wahl)
	if not wahl: var b := _knopf_neu(_dw, "Weiter" if not _zeilen.is_empty() else "Schließen", weiter); b.size_flags_horizontal = SIZE_SHRINK_END; b.custom_minimum_size.x = 200; b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	dlg.offset_top = dlg.offset_bottom
func weiter() -> void:
	if not dlg.visible or dlg.get_meta("wahl"): return
	if _zeilen.is_empty(): _dwahl(null)
	else: _zeile()
func _dwahl(a) -> void:
	dlg.visible = false; Ton.redet = false; Ton.still(); Ton.spiel("ui"); h.zustand = "spiel"; los(); if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if a is Callable: a.call()
	elif _ende.is_valid(): _ende.call(a)
func waehle(i: int) -> void:
	var l := _dw.find_children("*", "Button", true, false); (l[mini(i, l.size() - 1)] as Button).pressed.emit()
func _knopf_neu(p: Node, t: String, f: Callable, an := true) -> Button:
	var b := St.taste(p, t, f, an); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.size_flags_horizontal = SIZE_EXPAND_FILL; return b

# ── Fenster ──
func _auf(c: Control, voll := false) -> void:
	if menue and is_instance_valid(menue): menue.queue_free()
	h.zustand = "menue"; los(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menue = c; if voll: c.set_meta("voll", true)
	add_child(c)
func zu() -> void:
	if menue: menue.queue_free(); menue = null
	h.zustand = "spiel"; get_tree().paused = false; los(); if not touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func schliesser(p: Node, f := zu) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(54, 50); b.icon = St.tex("i_kreuz"); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.pressed.connect(func(): Ton.spiel("ui"); f.call()); var i := Vector4(9, 7, 9, 8)
	for s in [["normal", "taste"], ["hover", "taste"], ["pressed", "taste_an"]]: b.add_theme_stylebox_override(s[0], St.Rahmen.new(s[1], 22, i))
	p.add_child(b); return b
func fenster(titel: String, breit := 860.0) -> VBoxContainer:
	var p := PanelContainer.new(); _auf(p); breit = minf(breit, size.x - 40.0); p.set_anchors_preset(PRESET_CENTER); p.custom_minimum_size = Vector2(breit, size.y - 40); p.position = Vector2((size.x - breit) * 0.5, 20); p.size = p.custom_minimum_size
	var v := St.spalte(p, 6); var o := St.reihe(v); var l := St.titel(o, titel, 35); l.size_flags_horizontal = SIZE_EXPAND_FILL; schliesser(o); St.linie(v); return St.rolle(v, 8)
func text(p: Node, t: String, gr := 21, c := PAPIER) -> Label: return St.text(p, t, gr, c)
func _reihe(p: Node, links: String, knopf: String, f: Callable, an := true) -> void: var z := St.reihe(p, 12); text(z, links).size_flags_vertical = SIZE_SHRINK_CENTER; var b := St.taste(z, knopf, f, an); b.custom_minimum_size = Vector2(190, 50)
func _reste(r: Dictionary) -> String:
	var o := []
	for k in r: o.append("%s %d/%d" % [S.STOFF[k][0], S.hab(k), int(r[k])])
	return ", ".join(o)
# Bildschirmfüllendes Menü mit Reitern: reiter = [[Schlüssel, Name, Zeichen]], bau(Schlüssel, Inhalt) füllt den Inhalt
func vollbild(reiter: Array, start: String, bau: Callable, ende := zu) -> Control:
	var w := Control.new(); _auf(w, true); w.set_anchors_and_offsets_preset(PRESET_FULL_RECT); w.mouse_filter = MOUSE_FILTER_STOP; var g := TextureRect.new(); g.texture = load("res://assets/ui/leder.jpg"); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; w.add_child(g); g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rl: float = 22.0 + maxf(hud.li, hud.re); var ko := HBoxContainer.new(); ko.add_theme_constant_override("separation", 4); w.add_child(ko); ko.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); ko.offset_left = rl; ko.offset_right = -rl; ko.offset_top = 8; ko.offset_bottom = 60
	var i := Control.new(); i.name = "Inhalt"; w.add_child(i); i.set_anchors_and_offsets_preset(PRESET_FULL_RECT); i.offset_left = rl; i.offset_right = -rl; i.offset_top = 66; i.offset_bottom = -12
	var tasten := {}; var zeig := func(k: String):
		for q in tasten: var an: bool = q == k; for s in ["normal", "hover", "pressed"]: tasten[q].add_theme_stylebox_override(s, St.Rahmen.new("reiter_an" if an else "reiter", 24, Vector4(12, 6, 14, 6)))
		for q in tasten: tasten[q].add_theme_color_override("font_color", Color(1, 0.95, 0.82) if q == k else St.MATT)
		w.set_meta("reiter", k); St.leeren(i); bau.call(k, i)
	for r in reiter:
		var b := Button.new(); b.text = r[1]; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.clip_text = true; b.add_theme_font_size_override("font_size", 20); if r[2] != "": b.icon = St.tex(r[2]); b.expand_icon = true; b.add_theme_constant_override("icon_max_width", 26); b.add_theme_constant_override("h_separation", 6)
		b.pressed.connect(func(): Ton.spiel("ui"); zeig.call(r[0])); ko.add_child(b); tasten[r[0]] = b
	schliesser(ko, ende); w.set_meta("zeig", zeig); zeig.call(start); return w
func _kosten(p: Node, r: Dictionary, g := 50.0) -> void:
	var z := HFlowContainer.new(); z.add_theme_constant_override("h_separation", 5); p.add_child(z)
	for k in r: var f := St.fach(z, St.stoff(k), St.stoff_farbe(k), Callable(), g); f.zahl = "%d/%d" % [S.hab(k), int(r[k])]; f.grau = S.hab(k) < int(r[k]); f.tooltip_text = S.STOFF[k][0]; f.mouse_filter = MOUSE_FILTER_IGNORE

# ── Menüs ──
func pause() -> void:
	var v := fenster("Schattenklinge", 900.0); var d := S.d
	text(v, "%s, Stufe %d, %s (Ruf %d). %s, Tag %d, %02d:%02d Uhr" % [d.figur.get("n", "Wanderer"), d.stufe, S.rufname(), d.ruf, S.waffending().n, d.tag, int(h.u.stunde), int(fmod(h.u.stunde, 1.0) * 60)], 19, St.MATT)
	var z := St.reihe(v)
	for a in [["Held", tasche, "i_held"], ["Aufträge", buch, "i_buch"], ["Karte", kartenbild, "i_karte"], ["Fähigkeiten", koennen, "i_flamme"], ["Gilde", func(): load("res://skripte/gilde_ui.gd").new(h).start(), "i_mund"]]: var b := St.taste(z, a[0], a[1], true, a[2]); b.size_flags_horizontal = SIZE_EXPAND_FILL
	_reihe(v, "Zurück zum Titelbild. Dein Spielstand wird vorher gesichert." + (" Drinnen geht es danach vor der Tür weiter." if h.kerker else ""), "Hauptmenü", func(): h.hauptmenue())
	_reihe(v, "Hängst du irgendwo fest? Das setzt dich ein paar Schritte daneben ab. Leben und Aufträge bleiben, wie sie sind.", "Befreien", func(): zu(); h.befreien())
	if h.kerker == null: _reihe(v, "Kleines Feuer aufbauen und bis zum Morgen schlafen. Kostet %d Holz, du hast %d." % [Lager.HOLZ, S.hab("holz")], "Lagerfeuer", func(): zu(); Lager.bau(h))
	St.titel(v, "Einstellungen", 28); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 6); v.add_child(g)
	var zeile := func(t: String) -> HBoxContainer: var r := St.reihe(g); r.size_flags_horizontal = SIZE_EXPAND_FILL; text(r, t, 20).size_flags_vertical = SIZE_SHRINK_CENTER; return r
	var q: int = h.u.qual; var b1 := St.taste(zeile.call("Grafik"), ["Niedrig", "Mittel", "Hoch"][q], func(): d.opt.qual = (q + 1) % 3; h.setz_qual(d.opt.qual); pause()); b1.custom_minimum_size.x = 170
	var ra := int(d.opt.get("rate", 0)); var b2 := St.taste(zeile.call("Bildrate"), {0: "Automatisch", 30: "Ruhige 30", 60: "Bis zu 60"}[ra], func(): d.opt["rate"] = {0: 30, 30: 60, 60: 0}[ra]; pause()); b2.custom_minimum_size.x = 170
	for o in [["ton", "Geräusche"], ["umg", "Umgebung"], ["musik", "Musik"], ["ui", "Meldungen"], ["stimml", "Stimmen"]]: var r: HBoxContainer = zeile.call(o[1]); var s := HSlider.new(); s.min_value = 0.0; s.max_value = 1.0; s.step = 0.05; s.value = d.opt.get(o[0], 1.0); s.custom_minimum_size = Vector2(230, 46); s.size_flags_vertical = SIZE_SHRINK_CENTER; s.value_changed.connect(func(x): d.opt[o[0]] = x); r.add_child(s)
	for o in [["blick", "Kameratempo", 0.4, 2.0], ["knopf", "Knopfgröße", 0.8, 1.2]]: var r: HBoxContainer = zeile.call(o[1]); var s := HSlider.new(); s.min_value = o[2]; s.max_value = o[3]; s.step = 0.05; s.value = d.opt.get(o[0], 1.0); s.custom_minimum_size = Vector2(230, 46); s.size_flags_vertical = SIZE_SHRINK_CENTER; s.value_changed.connect(func(x): d.opt[o[0]] = x; hud._knopflage()); r.add_child(s)
	for o in [["unschaerfe", "Bewegungsunschärfe (ab Mittel)"], ["schreck", "Schreckmomente"], ["stimme", "Gesprochene Dialoge"], ["fps", "Bilder pro Sekunde anzeigen"]]: var r: HBoxContainer = zeile.call(o[1]); schalter(r, d.opt[o[0]], func(x): d.opt[o[0]] = x)
	if d.opt.fps: text(v, h.hakbericht(), 16, St.MATT)
	_reihe(v, "Der Spielstand wird automatisch gesichert.", "Jetzt sichern", func(): h.sichern(); S.sag("Gesichert"); zu())
	if FileAccess.file_exists(S.punktdatei()): _reihe(v, "Zurück zum letzten Checkpoint (nach jedem geschafften Auftrag). Was danach war, geht verloren.", "Checkpoint laden", func(): h.punkt_laden())
	text(v, "3D-Modelle und Texturen von Landschaft, Gebäuden, Tieren und Kleidung sowie viele Geräusche: Wildfire Games (0 A.D.), CC BY-SA 3.0, bearbeitet, http://www.wildfiregames.com/ und https://creativecommons.org/licenses/by-sa/3.0/. Köpfe: Microsoft Rocketbox (MIT). Schriften Grenze und Alegreya (OFL). Erstellt mit Godot Engine (MIT).", 15, Color(0.68, 0.62, 0.55))
func schalter(p: Node, an: bool, f: Callable) -> Button:
	var b := Button.new(); b.toggle_mode = true; b.button_pressed = an; b.text = "An" if an else "Aus"; b.custom_minimum_size = Vector2(96, 46); b.mouse_filter = MOUSE_FILTER_PASS; b.toggled.connect(func(x): b.text = "An" if x else "Aus"; Ton.spiel("ui"); f.call(x)); p.add_child(b); return b
func _held(r: String) -> void: load("res://skripte/ui_held.gd").new(self).auf(r)
func buch() -> void: _held("buch")
func tasche() -> void: _held("held")
func koennen() -> void: _held("koennen")
func kartenbild() -> void: _held("karte")
func laden(n: String, bez: String) -> void: load("res://skripte/ui_laden.gd").new(self).auf(n, bez)
func brett(z: String) -> void: load("res://skripte/ui_laden.gd").new(self).brett(z)
func schmiede() -> void: load("res://skripte/ui_schmiede.gd").new(self).auf()
func erstellung(fertig: Callable) -> void: print("SK Figurwahl"); load("res://skripte/ui_neu.gd").new(self).auf(fertig)
func titelbild() -> void: load("res://skripte/ui_neu.gd").new(self).titelbild()
