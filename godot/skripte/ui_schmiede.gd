extends RefCounted
# Schmiede: neu schmieden (mit Hammerspiel), verbessern, zerlegen
const St := preload("res://skripte/ui_stil.gd")
const Held_ := preload("res://skripte/ui_held.gd")
var ui: Ui
var h: Haupt
var i: Control
var ziel := "schwert"
var metall := "eisen"
var zutat := ""
var gew := -1
func _init(u: Ui) -> void: ui = u; h = u.h
func auf(r := "neu") -> void: var w := ui.vollbild([["neu", "Neu schmieden", "i_s_waffe"], ["besser", "Verbessern", "i_plus"], ["magie", "Verzaubern", "i_flamme"], ["zerlegen", "Zerlegen", "i_hand"]], r, bau); w.set_meta("obj", self)
func bau(r: String, inhalt: Control) -> void: i = inhalt; match_(r)
func match_(r: String) -> void:
	if r == "neu": _neu()
	elif r == "magie": _magie()
	else: _liste(r == "besser")
func _wieder() -> void: ui.menue.get_meta("zeig").call(ui.menue.get_meta("reiter"))
func _teile(b: float) -> Array:
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); i.add_child(z); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var m := St.tafel(z, "karte9", 0, Vector4(14, 10, 10, 10)); m.get_meta("tafel").size_flags_horizontal = Control.SIZE_EXPAND_FILL; return [m, St.tafel(z, "fenster", b)]
func _name(k: String) -> String: return Rpg.WAFFE[k].n if Rpg.WAFFE.has(k) else Rpg.SLOT[k]
func _raster(v: Control) -> HFlowContainer: var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 5); g.add_theme_constant_override("v_separation", 6); v.add_child(g); return g

# ── Neu ──
func _stufe() -> int: return mini(int(Rpg.METALL[metall][0]), int(S.d.stufe) + 1 + S.rang("meister") * 2)
func _neu() -> void:
	var t := _teile(410); var v := St.rolle(t[0], 5); var re: VBoxContainer = t[1]; var st := _stufe()
	var wahl := func(g: Control, l: Array, art: String, bild: Callable, farbe: Callable, za: Callable) -> void:
		var alle := {}
		for k in l: var f := St.fach(g, bild.call(k), farbe.call(k), Callable(), 57.0); f.zahl = za.call(k); f.leerbild = "i_kreuz" if k == "" else ""; f.wahl = k == get(art); alle[k] = f; f.pressed.connect(func(): Ton.spiel("ui"); set(art, k); St.waehl(alle.values(), f); _vorschau(re))
	var aus := Color(0.62, 0.50, 0.34); St.titel(v, "Waffen", 23); wahl.call(_raster(v), Rpg.formen(int(S.d.stufe)).filter(func(k): return Rpg.WAFFE[k].has("rez")), "ziel", func(k): return k, func(_k): return aus, func(_k): return ""); var g1 := v.get_child(v.get_child_count() - 1)
	for k in Rpg.FORM_AB: if int(Rpg.FORM_AB[k]) > int(S.d.stufe): St.text(v, "Nächste Form: %s, ab Stufe %d." % [Rpg.WAFFE[k].n, Rpg.FORM_AB[k]], 17, St.MATT); break
	St.titel(v, "Rüstung und Schmuck", 23); var s := clampi(int(st / 12.0), 0, 3); wahl.call(_raster(v), Rpg.RUEST.keys(), "ziel", func(k): return "%s%d" % [k, s], func(_k): return aus, func(_k): return ""); var g2 := v.get_child(v.get_child_count() - 1)
	# Waffen und Rüstung teilen sich dieselbe Auswahl
	for a in [[g1, g2], [g2, g1]]: for f in a[0].get_children(): f.pressed.connect(func(): for x in a[1].get_children(): x.wahl = false; x.queue_redraw())
	var zz := St.reihe(v, 26); var l1 := St.spalte(zz, 4); St.titel(l1, "Metall", 23); var r1 := St.reihe(l1, 6); wahl.call(r1, Rpg.METALL.keys(), "metall", St.stoff, St.stoff_farbe, func(k): return str(S.hab(k)))
	St.titel(v, "Zauberzutat", 23); wahl.call(_raster(v), [""] + Rpg.ZUTAT.keys(), "zutat", func(k): return "" if k == "" else St.stoff(k), func(k): return aus if k == "" else St.stoff_farbe(k), func(k): return "" if k == "" else str(S.hab(k)))
	_vorschau(re)
func _vorschau(re: VBoxContainer) -> void:
	St.leeren(re); var st := _stufe(); var w := Rpg.WAFFE.has(ziel); var rang := S.rang("meister"); var q0: int = int(Rpg.METALL[metall][1]) + (1 if zutat == "rune" else 2 if zutat == "drache" else 0); var qa := mini(q0, 4); var qb := mini(q0 + 2, 4); var ko := Rpg.kosten(ziel, metall, zutat)
	var u := {"art": "waffe" if w else ziel, "typ": ziel, "st": st, "q": qa, "plus": 0, "w": {}, "e": ""}; var o: Dictionary = u.duplicate(); o.q = qb; var z := St.reihe(re, 10); St.fach(z, St.ding(u), Rpg.Q[qb][1], Callable(), 84.0).mouse_filter = Control.MOUSE_FILTER_IGNORE; var t := St.spalte(z, 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	St.text(t, _name(ziel) if w else Rpg.RUEST[ziel].n[clampi(int(st / 12.0), 0, 3)], 25, St.GOLD, "alegreya-700"); St.text(t, "Stufe %d" % st, 18, St.MATT); var v := St.rolle(re, 4)
	var qz := St.reihe(v, 6); St.text(qz, Rpg.Q[qa][0], 19, Rpg.Q[qa][1], "alegreya-700", false)
	if qb > qa: St.text(qz, "bis", 19, St.MATT, "", false); St.text(qz, Rpg.Q[qb][0], 19, Rpg.Q[qb][1], "alegreya-700", false)
	if w: St.text(v, "Schaden %d bis %d" % [roundi(Rpg.schaden(u)), roundi(Rpg.schaden(o))], 19)
	elif Rpg.ruestung(o) > 0: St.text(v, "Rüstung %d bis %d" % [roundi(Rpg.ruestung(u)), roundi(Rpg.ruestung(o))], 19)
	else: St.text(v, "%d bis %d Zusatzwerte" % [qa + 1, qb + 1], 19)
	if zutat != "": St.text(v, "%s.%s" % [Rpg.EFFEKT[Rpg.ZUTAT[zutat]], " Hebt außerdem die Qualität." if zutat in ["rune", "drache"] else ""] if w else "Hebt die Qualität." if zutat in ["rune", "drache"] else "Wirkt nur bei Waffen. Hier wäre es Verschwendung, wenn auch hübsche.", 18, Color(1.0, 0.72, 0.38))
	if st == int(Rpg.METALL[metall][0]) and int(S.d.stufe) + 1 + rang * 2 > st: St.text(v, "%s taugt nur bis Stufe %d. Besseres Metall, besseres Stück." % [S.STOFF[metall][0], st], 17, St.MATT)
	St.text(re, "Kosten", 18, St.MATT); ui._kosten(re, ko, 60.0); var da := S.genug(ko); St.taste(re, "An den Amboss" if da else "Es fehlt Material", _amboss, da, "i_flamme").alignment = HORIZONTAL_ALIGNMENT_CENTER

# ── Hammerspiel ──
func _amboss() -> void:
	Ton.spiel("ui"); St.leeren(i); var p := St.tafel(i, "fenster", 0, Vector4(34, 22, 34, 22)); var t: Control = p.get_meta("tafel"); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); t.offset_left = 130; t.offset_right = -130; var ko := St.titel(p, "Am Amboss: " + _name(ziel), 31); ko.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; St.linie(p); var a := Amboss.new(); a.bild = St.ding({"art": "waffe" if Rpg.WAFFE.has(ziel) else ziel, "typ": ziel, "st": _stufe()}); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; p.add_child(a)
	var l := St.text(p, "Schlag zu, wenn der Funke in der Glut steht. Drei Hiebe, dann ist es entschieden.", 20, St.PAPIER); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var u := St.reihe(p, 12); u.alignment = BoxContainer.ALIGNMENT_CENTER; var b := St.taste(u, "Hämmern!", func(): pass, true, "hammer"); b.custom_minimum_size = Vector2(420, 84); b.add_theme_font_size_override("font_size", 29); b.add_theme_constant_override("icon_max_width", 52); b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.button_down.connect(func():
		if a.fertig: return
		a.schlag(); Ton.spiel("amboss", 0.6 + a.letzt * 0.5, a.letzt * 0.15 - 0.1); l.text = "Meisterhaft!" if a.letzt > 0.9 else "Sauber." if a.letzt > 0.6 else "Naja." if a.letzt > 0.2 else "Das war der Amboss. Der kann nichts dafür."
		if a.n < 3: return
		a.fertig = true; var ko2 := Rpg.kosten(ziel, metall, zutat); if not S.genug(ko2): _wieder(); return
		for q in ko2: S.nimm(q, -int(ko2[q]), true)
		var s := Rpg.schmiede(ziel, metall, zutat, clampf(a.summe / 3.0, 0.0, 1.0), int(S.d.stufe), S.rang("meister")); S.gib_item(s, true); S.speichern(); b.disabled = true
		await a.get_tree().create_timer(0.9).timeout
		if is_instance_valid(a) and a.is_inside_tree(): _fertig(s, a.summe / 3.0))
func _fertig(s: Dictionary, g: float) -> void:
	Ton.spiel("level"); St.leeren(i); var p := St.tafel(i, "fenster", 0, Vector4(34, 20, 34, 20)); var t: Control = p.get_meta("tafel"); t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); t.offset_left = 220; t.offset_right = -220
	St.titel(p, "Ein Meisterstück!" if g > 0.85 else "Gute Arbeit." if g > 0.5 else "Es hält. Irgendwie.", 33).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; St.linie(p); Held_.karte_ding(St.rolle(p, 4), s, S.an(s.art)); St.text(p, "Gib dem Stück einen Namen, wenn du magst:", 19, St.MATT)
	var e := LineEdit.new(); e.text = s.n; e.max_length = 32; e.custom_minimum_size.y = 54; p.add_child(e); e.text_submitted.connect(func(_t): e.release_focus()); var taufe := func():
		var n := e.text.strip_edges(); s.n = n if n != "" else s.n; S.speichern()
	var u := St.reihe(p, 12); for x in [["Fertig", func(): taufe.call(); _wieder()], ["Gleich anlegen", func(): taufe.call(); S.anlegen(s.u); h.held.ruest(); Ton.spiel("klirr", 1.2); _wieder()]]: St.taste(u, x[0], x[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
class Amboss extends Control:
	var St := load("res://skripte/ui_stil.gd"); var t := 0.0; var n := 0; var summe := 0.0; var letzt := 0.0; var fertig := false; var ziel := 0.6; var auf := 0.0; var bild := "schwert"; var guete := []; var funken := []
	func x() -> float: return 0.5 + 0.5 * sin(t * (2.6 + n * 0.8))
	func schlag() -> void:
		letzt = clampf(1.15 - absf(x() - ziel) * 5.0, 0.0, 1.0); summe += letzt; n += 1; auf = 1.0; guete.append(letzt)
		for k in int(8 + letzt * 26): var v := Vector2.from_angle(randf_range(-PI * 0.95, -PI * 0.05)) * randf_range(120, 420) * (0.5 + letzt); funken.append([Vector2(size.x * 0.5, size.y * 0.40), v, randf_range(0.35, 0.9)])
		if n < 3: ziel = randf_range(0.2, 0.8)
	func _process(dt: float) -> void:
		if not fertig: t += dt
		auf = maxf(0, auf - dt * 2.4); for f in funken: f[1].y += 900.0 * dt; f[0] += f[1] * dt; f[2] -= dt
		funken = funken.filter(func(f): return f[2] > 0.0); queue_redraw()
	func _draw() -> void:
		var m := Vector2(size.x * 0.5, size.y * 0.36); var g := minf(size.y * 0.66, 220.0); var y := size.y - 42.0; var b := minf(size.x, 720.0); var x0 := (size.x - b) * 0.5
		St.mal(self, "schein", m, g * (1.55 + auf * 0.4), Color(1.0, 0.45, 0.15, 0.55 + auf * 0.45)); St.mal(self, bild, m + Vector2(0, auf * 7), g * (1.0 + auf * 0.05), Color(1.0 + auf * 0.9 + 0.12 * n, 0.92 + auf * 0.35, 0.85))
		for f in funken: draw_line(f[0], f[0] - f[1] * 0.035, Color(1.0, 0.75, 0.35, minf(1.0, f[2] * 3)), 2.5)
		St.malr(self, "bossleiste", Rect2(x0 - 34, y - 32, b + 68, 64))
		if not fertig: for k in 14: var a := 1.0 - k / 14.0; draw_rect(Rect2(x0 + (ziel - 0.13 * a) * b, y - 7, 0.26 * a * b, 16).intersection(Rect2(x0 + 6, y - 7, b - 12, 16)), Color(1, 0.32 + 0.5 * (1 - a), 0.08, 0.15))
		if not fertig: St.mal(self, "punkt", Vector2(x0 + x() * b, y + 1), 54, Color(1, 0.75, 0.35)); draw_rect(Rect2(x0 + x() * b - 2, y - 12, 4, 26), Color(1, 0.97, 0.85))
		for k in 3: var p := Vector2(size.x * 0.5 - 270 + k * 44, m.y); draw_circle(p, 11, Color(0.06, 0.04, 0.04)); draw_circle(p, 8, Color(0.24, 0.20, 0.18) if k >= n else Color(0.7, 0.25, 0.12).lerp(Color(1.0, 0.85, 0.4), guete[k])); draw_arc(p, 10.5, 0, TAU, 22, Color(0.78, 0.58, 0.30), 1.8, true)

# ── Verbessern und zerlegen ──
func _liste(besser: bool) -> void:
	var t := _teile(410); var v := St.rolle(t[0], 5); var re: VBoxContainer = t[1]; St.titel(v, "Welches Stück soll besser werden?" if besser else "Was darf weg?", 25); var g := _raster(v); var alle := []; var erst = null
	var l: Array = S.d.inv.filter(func(s): return besser or (not S.getragen(s.u) and s.get("id", "") != "schatten")); l.sort_custom(func(a, b): return (Rpg.wert(a) > Rpg.wert(b)) if besser and S.getragen(a.u) == S.getragen(b.u) else S.getragen(a.u) if besser else Rpg.wert(a) < Rpg.wert(b))
	for s in l: var f := St.fach(g, St.ding(s), Rpg.farbe(s), Callable(), 78.0); f.zahl = "+%d" % int(s.plus) if int(s.plus) > 0 else str(int(s.st)); f.marke = "i_haken" if S.getragen(s.u) else ""; alle.append(f); f.pressed.connect(func(): Ton.spiel("ui"); gew = int(s.u); St.waehl(alle, f); _stueck(re, s, besser)); erst = f if erst == null or int(s.u) == gew else erst
	if erst: erst.pressed.emit()
	else: St.titel(re, "Leer", 27); St.text(re, "Du trägst alles, was du hast. Vorbildlich.", 20, St.MATT)
func _stueck(re: VBoxContainer, s: Dictionary, besser: bool) -> void:
	St.leeren(re); var v := St.rolle(re, 4); Held_.karte_ding(v, s)
	if besser:
		if int(s.plus) < 10 and int(s.plus) >= Rpg.plus_max(int(S.d.stufe)): St.text(re, "Weiter geht es ab Stufe %d. Vorher hältst du den Hammer noch falsch." % ((int(s.plus) - 1) * 4), 19, St.GOLD); return
		if int(s.plus) >= 10: St.text(re, "Mehr geht nicht. Noch ein Schlag, und es wird beleidigt.", 19, St.GOLD); return
		var n := s.duplicate(); n.plus = int(s.plus) + 1; var w: bool = s.art == "waffe"; if w or Rpg.ruestung(s) > 0: St.text(v, "Danach +%d: %s %d statt %d" % [n.plus, "Schaden" if w else "Rüstung", roundi(Rpg.schaden(n) if w else Rpg.ruestung(n)), roundi(Rpg.schaden(s) if w else Rpg.ruestung(s))], 20, St.GUT)
		else: St.text(v, "Schmuck gewinnt durch Verbessern nur an Verkaufswert.", 18, St.MATT)
		if w and Rpg.plaetze(n) > Rpg.plaetze(s): St.text(v, "Schafft Platz für einen weiteren magischen Gegenstand.", 18, Color(1.0, 0.72, 0.38))
		var ko := Rpg.aufwertung(s); St.text(re, "Kosten", 18, St.MATT); ui._kosten(re, ko, 60.0); var lohn := Rpg.schmiedelohn(s); St.text(re, "Arbeitslohn: %d Gold, du hast %d" % [lohn, int(S.d.gold)], 18, St.GOLD if int(S.d.gold) >= lohn else St.SCHLECHT); St.taste(re, "Verbessern auf +%d" % n.plus, func(): if S.werte_auf(s.u): Ton.spiel("amboss", 1.1); S.speichern(); _wieder(), S.genug(ko) and int(S.d.gold) >= lohn, "i_plus")
	else:
		St.text(re, "Du erhältst", 18, St.MATT); var r := Rpg.zerlegt(s); var z := St.reihe(re, 6); for k in r: St.fach(z, St.stoff(k), St.stoff_farbe(k), Callable(), 60.0).zahl = str(int(r[k]))
		var sicher := [int(s.q) < 2 and s.get("id", "") == ""]; var b := St.taste(re, "Zerlegen", func(): pass, true, "i_hand"); b.pressed.connect(func():
			if not sicher[0]: sicher[0] = true; b.text = "Wirklich? Das Stück ist selten"; return
			S.zerlege(s.u); Ton.spiel("amboss", 1.3); S.speichern(); _wieder())

# ── Magische Gegenstände einsetzen ──
func _magie() -> void:
	var t := _teile(410); var v := St.rolle(t[0], 5); var re: VBoxContainer = t[1]; St.titel(v, "Welche Waffe soll Magie tragen?", 25); var g := _raster(v); var alle := []; var erst = null
	var l: Array = S.d.inv.filter(func(s): return s.art == "waffe"); l.sort_custom(func(a, b): return S.getragen(a.u) or not S.getragen(b.u) and Rpg.wert(a) > Rpg.wert(b))
	for s in l: var f := St.fach(g, St.ding(s), Rpg.farbe(s), Callable(), 78.0); f.zahl = "%d/%d" % [s.get("rel", []).size(), Rpg.plaetze(s)]; f.marke = "i_haken" if S.getragen(s.u) else ""; alle.append(f); f.pressed.connect(func(): Ton.spiel("ui"); gew = int(s.u); St.waehl(alle, f); _zauberstueck(re, s)); erst = f if erst == null or int(s.u) == gew else erst
	St.text(v, "Magische Gegenstände findest du in versteckten Kisten, bei Endgegnern und als Lohn mancher Aufträge. Eine Waffe trägt einen, ab +4 zwei und ab +8 drei.", 18, St.MATT)
	var da: Array = Rpg.RELIKT.keys().filter(func(k): return S.hab(k) > 0); if da.is_empty(): St.text(v, "Im Beutel: noch keiner.", 19, St.GOLD)
	else: St.titel(v, "Im Beutel", 23); var g2 := _raster(v); for k in da: St.fach(g2, St.stoff(k), St.stoff_farbe(k), func(): pass, 66.0).zahl = str(S.hab(k))
	if erst: erst.pressed.emit()
func _zauberstueck(re: VBoxContainer, s: Dictionary) -> void:
	St.leeren(re); var v := St.rolle(re, 6); Held_.karte_ding(v, s); var hat: Array = s.get("rel", [])
	for k in hat.duplicate(): St.taste(v, "%s herausnehmen" % Rpg.STOFF[k][0], func(): S.nimm_raus(s.u, k); h.held.ruest(); Ton.spiel("klirr"); S.speichern(); _wieder(), true, "i_hand")
	if hat.size() >= Rpg.plaetze(s): St.text(v, "Alle Plätze sind belegt." + (" Verbessere die Waffe auf +%d für den nächsten." % (4 if hat.size() == 1 else 8) if hat.size() < 3 else ""), 18, St.MATT); return
	for k in Rpg.RELIKT:
		if S.hab(k) < 1 or k in hat: continue
		var ab := int(Rpg.RELIKT[k].ab); St.text(v, "%s: %s" % [Rpg.STOFF[k][0], Rpg.rel_text(k)], 18, St.stoff_farbe(k)); St.taste(v, "Einsetzen" if int(S.d.stufe) >= ab else "Ab Stufe %d" % ab, func(): if S.setze_ein(s.u, k): h.held.ruest(); Ton.spiel("amboss", 1.2); Ton.spiel("cast", 0.7); S.speichern(); _wieder(), int(S.d.stufe) >= ab, "i_plus")
