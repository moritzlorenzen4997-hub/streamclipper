extends RefCounted
# Charaktermenü: Held, Rucksack, Fähigkeiten, Aufträge, Karte, Gilde
const St := preload("res://skripte/ui_stil.gd")
const REITER := [["held", "Held", "i_held"], ["rucksack", "Rucksack", "i_beutel"], ["koennen", "Fähigkeiten", "i_flamme"], ["buch", "Aufträge", "i_buch"], ["karte", "Karte", "i_karte"], ["gilde", "Gilde", "i_gilde"]]
const NUTZEN := {"eisen": "Metall bis Stufe 12.", "silber": "Metall bis Stufe 22. Mindestens gute Qualität.", "schwarz": "Metall bis Stufe 34.", "stern": "Metall bis Stufe 50. Fällt vom Himmel, meistens nachts.", "holz": "Für Schäfte, Bögen und Stäbe.", "leder": "Für Griffe und Rüstung.", "kohle": "Ohne Kohle bleibt die Esse kalt.", "sehne": "Für Bögen und Amulette.", "blume": "Drei davon ergeben einen Heiltrank.", "trank": "Heilt knapp die Hälfte deines Lebens und jeden Fluch.", "fleisch": "Roh, aber ehrlich. Heilt 25 Leben.", "fisch": "Er sieht dich an. Heilt 25 Leben."}
static var letzter := "alles"
var ui: Ui
var h: Haupt
var w: Control
var i: Control               # Inhalt des Reiters
var gew = null               # gewählter Gegenstand, Stoff, Platz oder Fähigkeit
var filter := "alles"
var blaettern := 0
func _init(u: Ui) -> void: ui = u; h = u.h; filter = letzter
func auf(r: String) -> void:
	var l := REITER.duplicate(); if not ResourceLoader.exists("res://skripte/gilde_ui.gd"): l.pop_back()
	w = ui.vollbild(l, r, bau); w.set_meta("obj", self)
func geh(r: String) -> void: w.get_meta("zeig").call(r)
func bau(r: String, inhalt: Control) -> void: i = inhalt; gew = null; {"held": _held, "rucksack": _sack, "koennen": _koennen, "buch": _buch, "karte": _karte, "gilde": _gilde}[r].call()
func _drei(b1: float, b3: float) -> Array:
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); i.add_child(z); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var l := St.tafel(z, "fenster", b1) if b1 > 0.0 else null; var m := VBoxContainer.new(); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; m.add_theme_constant_override("separation", 6); z.add_child(m); var r := St.tafel(z, "fenster", b3); return [l, m, r]

# ── Held ──
var puppe
func _held() -> void:
	var d := S.d; var t := _drei(330, 350); var l: VBoxContainer = t[0]; var m: Control = t[1]; var r: VBoxContainer = t[2]
	St.titel(l, d.figur.get("n", "Wanderer"), 29).clip_text = true; var her: Dictionary = Rpg.HERKUNFT.get(d.figur.get("her", ""), {"n": "Kapuzenmann unklarer Herkunft"}); St.text(l, "%s, Stufe %d" % [her.n, d.stufe], 19, St.MATT)
	var pb := ProgressBar.new(); pb.show_percentage = false; pb.max_value = S.bedarf(); pb.value = int(d.xp); pb.custom_minimum_size.y = 16; l.add_child(pb); St.text(l, "%d von %d Erfahrung" % [d.xp, S.bedarf()], 16, St.MATT)
	St.text(l, "%d Attributpunkte zu vergeben" % d.punkte if int(d.punkte) > 1 else "1 Attributpunkt zu vergeben" if int(d.punkte) == 1 else "Attribute", 19, St.GOLD if int(d.punkte) > 0 else St.PAPIER)
	if int(d.punkte) > 0: St.text(l, "Auf Stufe %d geht ein Attribut bis %d" % [d.stufe, Rpg.att_max(int(d.stufe))], 16, St.MATT)
	for k in Rpg.ATT:
		var z := St.reihe(l, 8); St.zeichen(z, "a_" + k, 40); var n := St.text(z, Rpg.ATT[k][0], 21); n.size_flags_vertical = Control.SIZE_SHRINK_CENTER; n.mouse_filter = Control.MOUSE_FILTER_STOP; n.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _info(r, Rpg.ATT[k][0], Rpg.ATT[k][1], "a_" + k))
		var ex: int = int(S.att[k]) - int(d.att[k]); var v := St.text(z, str(int(S.att[k])), 25, St.GUT if ex > 0 else St.PAPIER, "alegreya-700", false); v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if int(d.punkte) > 0: var b := St.taste(z, "+", func(): if S.att_plus(k): Ton.spiel("ui"); St.leeren(i); _held(), S.att_geht(k)); b.custom_minimum_size = Vector2(50, 44); b.add_theme_font_size_override("font_size", 25)
	# Figur und Plätze
	var f := Control.new(); f.size_flags_vertical = Control.SIZE_EXPAND_FILL; m.add_child(f); puppe = load("res://skripte/ui_puppe.gd").new(Vector2(330, 470)); f.add_child(puppe); puppe.zeig(d.figur, S.waffending().typ); var g := 84.0; var pl := {}
	for p in ["waffe", "helm", "brust", "haende", "stiefel", "ring", "amulett"]:
		var s := S.an(p); var x := St.fach(f, St.ding(s), Rpg.farbe(s) if not s.is_empty() else Color.TRANSPARENT, func(): Ton.spiel("ui"); _platz(r, p); St.waehl(pl.values(), pl[p]), g); x.leerbild = "i_s_" + p; pl[p] = x; if not s.is_empty(): x.zahl = str(int(s.st)); x.marke = ""
	var lege := func(): var b := f.size; puppe.size = Vector2(minf(330, b.x - 60), b.y); puppe.position = Vector2((b.x - puppe.size.x) * 0.5, 0); var n := 0; for p in ["helm", "brust", "haende", "stiefel"]: pl[p].position = Vector2(4, 8 + n * (g + 20)); n += 1
	f.resized.connect(func(): lege.call(); var n := 0; for p in ["waffe", "amulett", "ring"]: pl[p].position = Vector2(f.size.x - g - 4, 8 + n * (g + 20)); n += 1)
	_werte(r)
func _werte(r: VBoxContainer) -> void:
	St.leeren(r); var d := S.d; St.titel(r, "Werte", 27); St.linie(r); var v := St.rolle(r, 5); var wf := S.waffe()
	for z in [["Leben", "%d" % roundi(S.max_hp())], ["Schattenkraft", "%d" % roundi(S.max_mp())], ["Schaden je Treffer", "%d" % roundi(S.schaden())], ["Schaden je Sekunde", "%d" % roundi(S.schaden() * float(wf.t) * 2.0)], ["Zauberkraft", "%d" % roundi(S.zauberkraft())], ["Rüstung", "%d" % S.ruestwert()], ["Schluckt Schaden", "%d %%" % roundi(S.abwehr() * 100)], ["Kritische Treffer", "%d %%" % roundi(S.krit() * 100)], ["Ruf", "%s (%d)" % [S.rufname(), d.ruf]], ["Gold", str(int(d.gold))]]:
		var q := St.reihe(v); St.text(q, z[0], 19, St.MATT); St.text(q, z[1], 20, St.PAPIER, "alegreya-700", false)
	for e in S._wirk: St.text(v, Rpg.EFFEKT[e] + ".", 18, Rpg.farbe(S.waffending()))
	if d.tal.size() > 0: St.titel(v, "Talismane", 24)
	for t in d.tal: if S.g.talisman.has(t): St.text(v, S.g.talisman[t][0], 19, St.GOLD, "alegreya-700"); St.text(v, S.g.talisman[t][1] + ".", 17)
func _info(r: VBoxContainer, n: String, t: String, b: String) -> void: St.leeren(r); St.zeichen(r, b, 90); St.titel(r, n, 28); St.text(r, t, 20); zur(r)
func zur(r: VBoxContainer) -> void: var a := Control.new(); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(a); St.taste(r, "Alle Werte", func(): Ton.spiel("ui"); _werte(r))
func _platz(r: VBoxContainer, p: String) -> void:
	St.leeren(r); var s := S.an(p); St.titel(r, Rpg.SLOT[p], 27); St.linie(r); var n: int = S.d.inv.filter(func(x): return x.art == p and not S.getragen(x.u)).size()
	if s.is_empty(): St.text(r, "Hier trägst du nichts. Luftig, aber unvernünftig.", 20, St.MATT)
	else: karte_ding(St.rolle(r, 4), s)
	if n > 0: St.taste(r, "%d weitere im Rucksack" % n, func(): Ton.spiel("ui"); filter = p; geh("rucksack"), true, "i_beutel")
	if not s.is_empty() and p != "waffe": St.taste(r, "Ablegen", func(): S.ablegen(p); Ton.spiel("ui"); St.leeren(i); _held())
	St.taste(r, "Alle Werte", func(): Ton.spiel("ui"); _werte(r))
# Beschreibung eines Gegenstands; gegen = Vergleichsstück
static func karte_ding(v: Control, s: Dictionary, gegen := {}) -> void:
	var c := Rpg.farbe(s); var z := St.reihe(v, 10); var f := St.fach(z, St.ding(s), c, Callable(), 84.0); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var t := St.spalte(z, 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	St.text(t, Rpg.voll(s), 23, c.lerp(Color.WHITE, 0.25), "alegreya-700"); St.text(t, "%s, Stufe %d" % [Rpg.q_name(s), s.st], 18, St.MATT); St.text(t, Rpg.WAFFE[s.typ].n if s.art == "waffe" else Rpg.SLOT[s.art], 18, St.MATT)
	for x in Rpg.zeilen(s): St.text(v, x, 19, Color(1.0, 0.72, 0.38) if s.get("e", "") != "" and x == Rpg.EFFEKT[s.e] else St.PAPIER)
	if s.art == "waffe": St.text(v, "„%s“" % Rpg.WAFFE[s.typ].i, 17, St.MATT, "alegreya-500i")
	if not S.tragbar(s): St.text(v, "Ab Stufe %d tragbar. Du bist Stufe %d." % [Rpg.trag_ab(s), int(S.d.stufe)], 18, St.SCHLECHT)
	if gegen.is_empty() or int(gegen.u) == int(s.u): return
	St.text(v, "Verglichen mit: " + Rpg.voll(gegen), 17, St.MATT); var o := []
	if s.art == "waffe": o.append(["Schaden", roundi(Rpg.schaden(s)) - roundi(Rpg.schaden(gegen)), ""]); var td := roundi((Rpg.WAFFE[s.typ].t - Rpg.WAFFE[gegen.typ].t) * 100); o.append(["Tempo", td, " %"]); o.append(["Reichweite", snappedf(Rpg.WAFFE[s.typ].r - Rpg.WAFFE[gegen.typ].r, 0.1), " m"])
	else: o.append(["Rüstung", roundi(Rpg.ruestung(s)) - roundi(Rpg.ruestung(gegen)), ""])
	for k in Rpg.NEBEN: o.append([Rpg.NEBEN[k], int(s.w.get(k, 0)) - int(gegen.w.get(k, 0)), ""])
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 0); v.add_child(g)
	for x in o: if x[1] != 0: St.text(g, "%s%s%s %s" % ["+" if x[1] > 0 else "−", str(absf(x[1]) if x[1] is float else absi(x[1])), x[2], x[0]], 18, St.GUT if x[1] > 0 else St.SCHLECHT)

# ── Rucksack ──
const FILTER := [["alles", "Alles"], ["waffe", "Waffen"], ["ruest", "Rüstung"], ["schmuck", "Schmuck"], ["stoff", "Stoffe"]]
func _passt(s: Dictionary) -> bool: return filter == "alles" or s.art == filter or (filter == "ruest" and s.art in ["helm", "brust", "haende", "stiefel"]) or (filter == "schmuck" and s.art in ["ring", "amulett"])
func _sack() -> void:
	letzter = filter if filter in ["alles", "waffe", "ruest", "schmuck", "stoff"] else "alles"; var d := S.d; var t := _drei(0, 390); var m: Control = t[1]; var r: VBoxContainer = t[2]; var z := St.reihe(m, 6)
	for q in FILTER: var b := St.taste(z, q[1], func(): Ton.spiel("ui"); filter = q[0]; gew = null; St.leeren(i); _sack()); b.toggle_mode = true; b.button_pressed = q[0] == filter; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := St.rolle(St.tafel(m, "karte9", 0, Vector4(12, 10, 8, 10)), 4); v.get_parent().get_parent().get_meta("tafel").size_flags_vertical = Control.SIZE_EXPAND_FILL; var alle := []; var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6)
	var waehl := func(x, f): gew = x; for a in alle: a.wahl = a == f; a.queue_redraw()
	var erst = null; v.add_child(g)
	if filter == "stoff":
		var ks: Array = d.stoff.keys().filter(func(k): return S.hab(k) > 0 and Rpg.STOFF.has(k)); ks.sort_custom(func(a, b): return Rpg.STOFF[a][2] > Rpg.STOFF[b][2] or (Rpg.STOFF[a][2] == Rpg.STOFF[b][2] and Rpg.STOFF[a][1] > Rpg.STOFF[b][1]))
		for k in ks: var f := St.fach(g, St.stoff(k), St.stoff_farbe(k), Callable(), 78.0); f.zahl = str(S.hab(k)); alle.append(f); f.pressed.connect(func(): Ton.spiel("ui"); waehl.call(k, f); _stoffinfo(r, k)); if erst == null or gew is String and gew == k: erst = f
		if ks.is_empty(): St.text(v, "Leer. Nicht einmal Krümel.", 20, St.MATT)
	else:
		var l: Array = d.inv.filter(_passt); l.sort_custom(func(a, b): return [int(S.getragen(a.u)), int(a.q), Rpg.wert(a)] > [int(S.getragen(b.u)), int(b.q), Rpg.wert(b)] if false else (S.getragen(a.u) and not S.getragen(b.u)) or (S.getragen(a.u) == S.getragen(b.u) and Rpg.wert(a) > Rpg.wert(b)))
		for s in l:
			var f := St.fach(g, St.ding(s), Rpg.farbe(s), Callable(), 78.0); f.zahl = str(int(s.st)); var an := S.an(s.art); if S.getragen(s.u): f.marke = "i_haken"
			else: f.pfeil = 1 if an.is_empty() or Rpg.wert(s) > Rpg.wert(an) else -1
			alle.append(f); f.pressed.connect(func(): Ton.spiel("ui"); waehl.call(s, f); _dinginfo(r, s)); if erst == null or (gew is Dictionary and int(gew.u) == int(s.u)): erst = f
		if l.is_empty(): St.text(v, "Nichts dabei. Der Staub ist gratis.", 20, St.MATT)
	St.text(m, "%d von 80 Plätzen belegt, %d Gold.   Pfeil: besser oder schlechter als das Angelegte." % [d.inv.size(), d.gold], 17, St.MATT)
	if erst: erst.pressed.emit()
	else: St.titel(r, "Rucksack", 27)
func _neu() -> void: St.leeren(i); _sack()
func _dinginfo(r: VBoxContainer, s: Dictionary) -> void:
	St.leeren(r); var da := S.getragen(s.u); karte_ding(St.rolle(r, 4), s, S.an(s.art)); St.text(r, "Händler zahlen dafür %d Gold." % S.verkaufspreis(s), 17, St.MATT)
	if da: if s.art != "waffe": St.taste(r, "Ablegen", func(): S.ablegen(s.art); Ton.spiel("ui"); _neu())
	if da: St.text(r, "Angelegt. Zum Zerlegen oder Verkaufen erst wechseln.", 17, St.MATT); return
	St.taste(r, "Anlegen", func(): S.anlegen(s.u); h.held.ruest(); Ton.spiel("klirr", 1.2); _neu(), S.tragbar(s), "i_haken"); var e := Rpg.zerlegt(s); var o := []; for k in e: o.append("%d %s" % [e[k], S.STOFF[k][0]])
	var b := St.taste(r, "Zerlegen: " + ", ".join(o), func(): pass); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_size_override("font_size", 18); var sicher := [s.get("id", "") == "" and int(s.q) < 2]
	if s.get("id", "") == "schatten": b.disabled = true; b.text = "Die Schattenklinge weigert sich, zerlegt zu werden"
	b.pressed.connect(func():
		if not sicher[0]: sicher[0] = true; b.text = "Wirklich zerlegen? Das Stück ist selten"; return
		S.zerlege(s.u); Ton.spiel("amboss", 1.3); gew = null; _neu())
func _stoffinfo(r: VBoxContainer, k: String) -> void:
	St.leeren(r); var c := St.stoff_farbe(k); var z := St.reihe(r, 10); var f := St.fach(z, St.stoff(k), c, Callable(), 84.0); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; var t := St.spalte(z, 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.text(t, S.STOFF[k][0], 25, c.lerp(Color.WHITE, 0.25), "alegreya-700"); St.text(t, "%s, du hast %d" % [Rpg.Q[int(S.STOFF[k][2])][0], S.hab(k)], 18, St.MATT)
	if NUTZEN.has(k): St.text(r, NUTZEN[k], 20)
	if Rpg.RELIKT.has(k): St.text(r, "Magischer Gegenstand. Beim Schmied in eine Waffe eingesetzt: %s. Ab Stufe %d." % [Rpg.rel_text(k), Rpg.RELIKT[k].ab], 20, Color(1.0, 0.72, 0.38)); St.text(r, "„%s“" % Rpg.RELIKT[k].i, 17, St.MATT, "alegreya-500i")
	if Rpg.ZUTAT.has(k): St.text(r, "Zauberzutat für Waffen: %s." % Rpg.EFFEKT[Rpg.ZUTAT[k]], 20, Color(1.0, 0.72, 0.38))
	St.text(r, "Händler zahlen dafür %d Gold." % S.preis(k, false), 17, St.MATT); var a := Control.new(); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(a)
	if k in ["fleisch", "fisch"]: St.taste(r, "Essen (heilt 25 Leben)", func(): S.nimm(k, -1); S.d.hp = minf(S.max_hp(), S.d.hp + 25); Ton.spiel("potion", 0.8); gew = k; _neu(), S.d.hp < S.max_hp() - 1)
	if k == "blume" or k == "trank": St.taste(r, "Heiltrank brauen (3 Heilkraut)", func(): S.nimm("blume", -3); S.nimm("trank", 1); Ton.spiel("potion"); gew = k; _neu(), S.hab("blume") >= 3)

# ── Fähigkeiten ──
func _koennen() -> void:
	var t := _drei(0, 350); var m: Control = t[1]; var r := St.rolle(t[2]); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; var z := St.reihe(m, 8); z.size_flags_vertical = Control.SIZE_EXPAND_FILL; var alle := {}
	for a in Rpg.AST.size():
		var v := St.tafel(z, "karte9", 0, Vector4(6, 6, 6, 6)); v.get_meta("tafel").size_flags_horizontal = Control.SIZE_EXPAND_FILL; var c := Control.new(); c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(c); var ks: Array = Rpg.KOENNEN.keys().filter(func(k): return int(Rpg.KOENNEN[k].ast) == a); ks.sort_custom(func(x, y): return int(Rpg.KOENNEN[x].ab) < int(Rpg.KOENNEN[y].ab)); var zeilen := ceili(ks.size() / 2.0); var pos := func(n: int) -> Vector2: return Vector2(c.size.x * (0.27 if n % 2 == 0 else 0.73) if n < ks.size() - 1 or ks.size() % 2 == 0 else c.size.x * 0.5, 70 + int(n / 2.0) * (c.size.y - 58) / zeilen)
		c.draw.connect(func():
			var n2: float = St.schrift("grenze-500").get_string_size(Rpg.AST[a], HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x; c.draw_string(St.schrift("grenze-500"), Vector2((c.size.x - n2) * 0.5, 23), Rpg.AST[a], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, [Color(1.0, 0.62, 0.36), Color(0.80, 0.56, 1.0), Color(0.62, 0.88, 0.44)][a])
			for n in range(2, ks.size()): var an := S.rang(ks[n]) > 0; var p1: Vector2 = pos.call(n - 2); var p2: Vector2 = pos.call(n); c.draw_line(p1, p2, Color(0.05, 0.03, 0.02), 7.0, true); c.draw_line(p1, p2, St.GOLD if an else Color(0.40, 0.31, 0.20), 3.0, true)
			for n in ks.size():
				var k: String = ks[n]; var o: Dictionary = Rpg.KOENNEN[k]; var p: Vector2 = pos.call(n); for q in int(o.max): var x := p + Vector2((q - (int(o.max) - 1) * 0.5) * 12, 42); c.draw_circle(x, 5, Color(0.06, 0.04, 0.03)); c.draw_circle(x, 3.6, St.GOLD if q < S.rang(k) else Color(0.32, 0.26, 0.20)))
		for k in ks:
			var o: Dictionary = Rpg.KOENNEN[k]; var ra := S.rang(k); var f := St.fach(c, "z_" + k, Color(1.0, 0.78, 0.42) if ra > 0 else Color(0.45, 0.62, 0.40) if S.lernbar(k) else Color(0.40, 0.36, 0.33), Callable(), 68.0); f.grau = ra == 0; if int(S.d.stufe) < int(o.ab): f.marke = "i_schloss"; f.zahl = str(int(o.ab))
			alle[k] = f; f.pressed.connect(func(): Ton.spiel("ui"); gew = k; St.waehl(alle.values(), f); _koenneninfo(r, k))
		var lege := func(): for n in ks.size(): alle[ks[n]].size = Vector2(68, 68); alle[ks[n]].position = pos.call(n) - Vector2(34, 34)
		c.resized.connect(lege)
	alle[gew if gew is String and alle.has(gew) else S.d.zauber[0] if alle.has(S.d.zauber[0]) else "wucht"].pressed.emit()
func _koenneninfo(r: VBoxContainer, k: String) -> void:
	St.leeren(r); var o: Dictionary = Rpg.KOENNEN[k]; var ra := S.rang(k); var z := St.reihe(r, 10); St.fach(z, "z_" + k, Color(1.0, 0.78, 0.42), Callable(), 78.0).mouse_filter = Control.MOUSE_FILTER_IGNORE; var t := St.spalte(z, 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.titel(t, o.n, 26); St.text(t, "Rang %d von %d" % [ra, o.max] if k != "bolzen" else "Rang %d von %d, %d Punkt%s frei" % [ra, o.max, S.d.fp, "" if int(S.d.fp) == 1 else "e"], 18, St.MATT)
	St.text(r, o.i, 20); if o.has("z") and k != "bolzen": St.text(r, "%d Schattenkraft, %s Sekunden Abklingzeit" % [o.mp, str(o.cd).trim_suffix(".0").replace(".", ",")], 18, Color(0.80, 0.66, 1.0))
	if k == "bolzen": _elemente(r, k)
	elif int(S.d.stufe) < int(o.ab): St.text(r, "Ab Stufe %d lernbar. Du bist Stufe %d." % [o.ab, S.d.stufe], 18, St.SCHLECHT)
	if S.splitter() < int(Rpg.SPLITTER.get(k, 0)): var sp := int(Rpg.SPLITTER[k]); St.text(r, "Verlangt %d Herzsplitter, du hast %d. Die Splitter erwachen erst nach dem Dunkeltal." % [sp, S.splitter()], 18, St.SCHLECHT)
	var a := Control.new(); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(a)
	if ra < int(o.max) and ra > 0 and int(S.d.stufe) < Rpg.rang_ab(k, ra + 1): St.text(r, "Rang %d ab Stufe %d" % [ra + 1, Rpg.rang_ab(k, ra + 1)], 18, St.MATT)
	elif ra < int(o.max):
		if k != "bolzen": St.text(r, "%d Fähigkeitspunkte übrig" % int(S.d.fp) if int(S.d.fp) != 1 else "1 Fähigkeitspunkt übrig", 18, St.GOLD if int(S.d.fp) > 0 else St.MATT)
		var pk := Rpg.rang_preis(ra + 1); St.taste(r, "%s (%s)" % ["Lernen" if ra == 0 else "Verbessern auf Rang %d" % (ra + 1), "1 Punkt" if pk == 1 else "%d Punkte" % pk], func(): if S.lerne(k): Ton.spiel("level"); gew = k; St.leeren(i); _koennen(), S.lernbar(k), "i_plus")
	if o.has("z"):
		St.text(r, "Auf einen Zauberplatz legen:" if ra > 0 else "Erst lernen, dann auf einen Platz legen.", 18, St.MATT); var p := St.reihe(r, 8); p.alignment = BoxContainer.ALIGNMENT_CENTER
		for n in 3: var q: String = str(S.d.zauber[n]); var f := St.fach(p, "z_" + q if Rpg.KOENNEN.has(q) else "", Color(1.0, 0.78, 0.42) if q == k else Color(0.55, 0.45, 0.34), func():
				if S.rang(k) < 1: return
				var alt: int = S.d.zauber.find(k); if alt >= 0: S.d.zauber[alt] = S.d.zauber[n]
				S.d.zauber[n] = k; Ton.spiel("cast", 1.3); gew = k; _koenneninfo(r, k), 78.0 if k != "bolzen" else 58.0); f.zahl = str(n + 1); f.leerbild = "i_plus"

func _element(r: VBoxContainer, k: String, el: String, da: bool) -> void:
	_el = el; Ton.spiel("ui"); if da: S.d.ball = el
	_koenneninfo.call_deferred(r, k)
# Elemente des Zauberballs: antippen wählt, darunter lernen oder verbessern
var _el := "?"
func _elemente(r: VBoxContainer, k: String) -> void:
	if _el == "?": _el = S.d.ball
	var z := St.reihe(r, 4); z.alignment = BoxContainer.ALIGNMENT_CENTER
	for el in [""] + Rpg.ELEMENT.keys():
		var ra := int(S.d.elem.get(el, 0)); var da: bool = el == "" or ra > 0; var f := St.fach(z, "", Color(1.0, 0.78, 0.42) if el == _el else Color(0.5, 0.42, 0.34), _element.bind(r, k, el, da), 54.0)
		var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.add_child(c); c.modulate = Color.WHITE if da else Color(0.42, 0.42, 0.46); c.draw.connect(func(): Ball.zeichen(c, Vector2(27, 27), 18.0, el, 1.25 if el == S.d.ball else 0.9)); if el != "" and int(S.d.stufe) < int(Rpg.ELEMENT[el].ab): f.marke = "i_schloss"
		if el == S.d.ball: f.marke = "i_haken"
	if _el == "": St.text(r, "Schatten: reiner Schaden, keine Nebenwirkung." if S.d.elem.is_empty() == false else "Tippe auf ein Element, um den Ball zu verbessern.", 18, St.MATT); return
	var e: Dictionary = Rpg.ELEMENT[_el]; var ra := int(S.d.elem.get(_el, 0)); St.text(r, "%s, Rang %d von 3. %s" % [e.n, ra, e.i], 18)
	if int(S.d.stufe) < int(e.ab): St.text(r, "Ab Stufe %d lernbar." % e.ab, 18, St.SCHLECHT)
	elif ra < 3 and int(S.d.stufe) < Rpg.elem_ab(_el, ra + 1): St.text(r, "Rang %d ab Stufe %d" % [ra + 1, Rpg.elem_ab(_el, ra + 1)], 18, St.MATT)
	elif ra < 3: St.taste(r, "%s %s (%s)" % [e.n, "lernen" if ra == 0 else "verbessern", "1 Punkt" if ra == 0 else "%d Punkte" % Rpg.rang_preis(ra + 1)], func(): if S.lerne_elem(_el): Ton.spiel("level"); gew = k; St.leeren(i); _koennen(), S.elem_lernbar(_el), "i_plus")

# ── Aufträge ──
static func zonen() -> Array:
	var o: Array = W.info.zonen.duplicate(); var ord = W.get("ORD"); if not ord is Array: ord = ["E", "B", "D", "S"]
	o.sort_custom(func(a, b): return (ord.find(a.id) if a.id in ord else 99) < (ord.find(b.id) if b.id in ord else 99)); return o
const ROM := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
func _buch() -> void:
	var d := S.d; var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); i.add_child(z); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var seiten := []
	for n in 2: var p := St.tafel(z, "pergament", 0, Vector4(30, 22, 24, 22)); p.get_meta("tafel").size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.get_meta("tafel").size_flags_stretch_ratio = 1.0; seiten.append(St.rolle(p, 4))
	var v: Control = seiten[0]; St.titel(v, "Die Geschichte", 32, St.TINTE2); kapitel(v, true); St.text(v, "Herzsplitter: %d von %d" % [h.splitter(), S.ZID.size()], 20, St.TINTE, "alegreya-700")
	v = seiten[1]; St.titel(v, "Nebenbei", 32, St.TINTE2); var leer := true
	for e in Neben.ziele(h):
		leer = false; var gold := ""; for a in d.aushang: if "a_" + str(a.id) == e.id: gold = ", %d Gold" % a.gold
		_folge(_eintrag(v, e.n, e.t + gold, S.neben(e.id) == 2 or Neben.q.has(e.id) and Neben.bereit(e.id)), e.id)
	if leer: St.text(v, "Gerade will niemand etwas von dir. Genieß es, das hält nie lange.", 19, St.TINTE)
	St.titel(v, "Entdeckt", 26, St.TINTE2); St.text(v, "%d Orte, %d von 62 Geheimnissen, %d Truhen, %d von %d Verliesen bezwungen, %d Gegner und Unbeteiligte auf dem Gewissen" % [d.orte.size(), d.eier.size(), d.truhen.size(), d.kerker.size(), Kerker.THEMA.size(), d.getoetet], 19, St.TINTE); var ko := 0; for q in d.kopfgeld: ko += int(d.kopfgeld[q])
	if ko > 0: St.text(v, "Kopfgeld insgesamt: %d Gold. Wachen verhaften dich. Zahlen kannst du bei ihnen oder bei einem Priester." % ko, 19, Color(0.62, 0.06, 0.03), "alegreya-700")
func _eintrag(v: Control, n: String, t: String, fertig := false) -> HBoxContainer: var z := St.reihe(v, 8); var s := St.zeichen(z, "i_haken" if fertig else "i_auftrag", 24); s.modulate = Color(0.55, 0.36, 0.18); var q := St.spalte(z, -3); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.text(q, n, 21, St.TINTE2, "alegreya-700"); St.text(q, t, 18, St.TINTE); return z
# Knopf neben einem Auftrag: diesem folgen Karte und Wegweiser
func _folge(z: Control, id: String) -> void:
	var an: bool = S.d.get("folge", "") == id; var b := St.taste(z, "Verfolgt" if an else "Verfolgen", func(): Neben.verfolgen(id); St.leeren(i); _buch(), true, "i_haken" if an else ""); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.custom_minimum_size.x = 128; b.add_theme_font_size_override("font_size", 18)
func kapitel(v: Control, papier: bool) -> void:
	var n := 0; var c1 := St.TINTE2 if papier else St.GOLD; var c2 := St.TINTE if papier else St.PAPIER
	for z in zonen():
		if not S.g.auftrag.has(z.id): continue
		var q: Dictionary = S.g.auftrag[z.id]; var s := int(S.d.q.get(z.id, 0)); var sp: Vector2i = ui.hud.spanne(z); var r := St.reihe(v, 10); var rz := St.text(r, ROM[n], 27, Color(c1, 0.55 if s >= 4 else 1.0), "alegreya-700", false); rz.custom_minimum_size.x = 38; rz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var t := St.spalte(r, -3); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		St.text(t, q.name, 21, Color(c1, 0.6 if s >= 4 else 1.0), "alegreya-700"); St.text(t, S.haupt_text(z.id), 18, Color(c2, 0.65 if s >= 4 else 1.0)); St.text(t, "%s, Stufe %d bis %d" % [z.name, sp.x, sp.y], 16, Color(c2, 0.62) if papier else Rpg.stufenfarbe(sp.x, int(S.d.stufe))); if s >= 4: St.zeichen(r, "i_haken", 24).modulate = Color(0.35, 0.55, 0.22) if papier else Color.WHITE
		elif papier: _folge(r, "haupt_" + z.id)
		n += 1

# ── Karte ──
func _karte() -> void:
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); i.add_child(z); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", St.Rahmen.new("karte9", 20, Vector4(7, 7, 7, 8))); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(p); var k = load("res://skripte/ui_karte.gd").new(ui); p.add_child(k); var r := St.tafel(z, "fenster", 330); k.gewaehlt.connect(func(o): _ortinfo(r, o, k)); _kapitelseite(r)
	var kn := St.spalte(k, 6); kn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); kn.offset_left = -60; kn.offset_right = -8; kn.offset_top = -176; kn.offset_bottom = -8
	for b in [["i_plus", func(): k.zoom(1.5)], ["i_pfeil", func(): k.zentrum()], ["", func(): k.zoom(1.0 / 1.5)]]:
		var t := Button.new(); t.custom_minimum_size = Vector2(52, 52); t.text = "−" if b[0] == "" else ""; t.add_theme_font_size_override("font_size", 30)
		if b[0] != "": t.icon = St.tex(b[0]); t.expand_icon = true; t.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for s in [["normal", "taste"], ["hover", "taste"], ["pressed", "taste_an"]]: t.add_theme_stylebox_override(s[0], St.Rahmen.new(s[1], 22, Vector4(9, 7, 9, 8)))
		t.pressed.connect(b[1]); kn.add_child(t)
func _kapitelseite(r: VBoxContainer) -> void: St.leeren(r); St.titel(r, "Kapitel", 28); St.linie(r); kapitel(St.rolle(r, 8), false); St.text(r, "Tippe auf einen entdeckten Ort, um dorthin zu reisen.", 17, St.MATT)
func _ortinfo(r: VBoxContainer, o: Dictionary, k) -> void:
	St.leeren(r); if o.is_empty(): _kapitelseite(r); return
	var da: bool = o.id in S.d.orte; var st := W.stufe(o.x, o.z); var wo: Vector3 = h.oben; var t := int(Vector2(o.x - wo.x, o.z - wo.z).length()); St.titel(r, o.name if da else "Unbekannter Ort", 28); St.linie(r); St.text(r, "Empfohlene Stufe %d" % st, 21, Rpg.stufenfarbe(st, int(S.d.stufe)), "alegreya-700"); St.text(r, "%d Meter entfernt" % t, 19, St.MATT)
	if Kerker.THEMA.has(o.id) and da: St.text(r, "Verlies. %s" % ("Bezwungen, aber die Bewohner haben Verwandtschaft." if o.id in S.d.kerker else "Noch nicht bezwungen."), 19); St.text(r, "„%s“" % Kerker.THEMA[o.id].text, 17, St.MATT, "alegreya-500i")
	if o.has("dorf"): var sn := S.sterne(o.id); St.text(r, "Hier wirst du gesucht." if sn > 0 else "Dorf mit Händlern, Aushang und Meinungen.", 19, St.SCHLECHT if sn > 0 else St.PAPIER)
	if not da: St.text(r, "Hier warst du noch nicht. Zu Fuß entdecken, dann kannst du herreisen.", 19)
	if st - int(S.d.stufe) >= 4: St.text(r, "Viel zu gefährlich für Stufe %d. Aber wer hört schon auf Karten." % S.d.stufe, 18, St.SCHLECHT)
	var a := Control.new(); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(a); if da: St.taste(r, "Hierher reisen", func(): h.reise(o), h.ruhig and h.kerker == null, "i_pfeil"); if not h.ruhig or h.kerker != null: St.text(r, "Jetzt nicht: Erst raus hier und Ruhe haben.", 17, St.MATT)
	St.taste(r, "Zurück zu den Kapiteln", func(): k.wahl = {}; k.queue_redraw(); _kapitelseite(r))

# ── Gilde ── (gilde_ui.gd: entweder ein Control, das hier eingesetzt wird, oder es öffnet selbst ein Fenster)
func _gilde() -> void:
	var g = load("res://skripte/gilde_ui.gd").new(h)
	if g is Control: i.add_child(g); g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif g is Object: w.set_meta("gilde", g); if g.has_method("bau"): g.bau(i)
