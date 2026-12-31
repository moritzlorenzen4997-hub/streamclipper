extends RefCounted
# Händler (Kaufen, Verkaufen, täglich wechselnde Ausrüstung) und Aushangbrett
const St := preload("res://skripte/ui_stil.gd")
const Held_ := preload("res://skripte/ui_held.gd")
const WARE := {"b4": ["trank", "blume", "ranke"], "griet": ["trank", "essenz", "kohle"], "s3": ["trank", "eisen", "kohle", "glut"], "h2": ["trank", "eisen", "kohle", "holz", "leder"]}
# Fachgeschäfte der Städte: Vorräte, Plätze der Ausrüstung, Stückzahl
const FACH := {"stadt_schmied": [["eisen", "kohle", "silber", "holz"], ["waffe", "brust", "helm", "haende"], 6], "stadt_waffen": [["sehne", "holz"], ["waffe"], 10], "stadt_ruestung": [["leder", "eisen"], ["helm", "brust", "haende", "stiefel"], 10],
	"stadt_krauter": [["trank", "blume", "ranke", "essenz"], [], 0], "stadt_kramer": [["holz", "kohle", "eisen", "leder", "sehne", "trank", "fisch", "fleisch"], ["waffe", "stiefel", "haende", "ring"], 4], "stadt_schneider": [["leder", "sehne"], ["haende", "stiefel", "helm"], 6], "stadt_juwelier": [["silber", "essenz", "rune"], ["ring", "amulett"], 8]}
var ui: Ui
var h: Haupt
var i: Control
var name_ := ""
var bez := ""
var ort := ""
var stueck := []
var gew := ""
func _init(u: Ui) -> void: ui = u; h = u.h
func auf(n: String, b: String) -> void:
	name_ = n; bez = b; ort = h.gebiet if h.gebiet != null and str(h.gebiet) != "" else "E"; stueck = tagesware()
	var w := ui.vollbild([["kaufen", "Kaufen", "i_beutel"], ["verkaufen", "Verkaufen", "i_hand"]], "kaufen", bau); w.set_meta("obj", self)
# Vier bis sechs Stücke je Tag und Händler, Stufe nach Gebiet. Fester Startwert, damit Neuöffnen nichts ändert
func tagesware() -> Array:
	var st := clampi(W.stufe(h.oben.x, h.oben.z), 1, Rpg.MAXSTUFE); st = clampi(st, 1, maxi(1, int(S.d.stufe) + 2)); seed(hash("%s|%s|%d" % [ort, bez, int(S.d.tag)])); var o := []; var fa: Array = FACH.get(bez, []); var n := int(fa[2]) if fa.size() else 0 if bez.begins_with("stand_") else 6 if bez == "h2" else 5
	if fa.size(): st = maxi(st, int(S.d.stufe) - 2)   # die Städte führen immer Ware, die zum Helden passt
	for k in n:
		var s := Rpg.zufall(st, 6.0, 1 if k == 0 else 0)
		if fa.size(): var q := mini(maxi(Rpg.wuerfle(16.0, st), 2 if k == 0 else 1 if k < 3 else 0), Rpg.q_max(st)); var pl: String = fa[1][k % fa[1].size()]; var ws := Rpg.formen(st); s = Rpg.neu(pl, ws.pick_random() if pl == "waffe" else pl, clampi(st + randi_range(-1, 1), 1, Rpg.MAXSTUFE), maxi(q, 1) if pl in ["ring", "amulett"] else q)
		s.q = mini(int(s.q), 3); s["ware"] = "%s%s%d_%d" % [ort, bez, int(S.d.tag), k]; o.append(s)
	randomize(); return o.filter(func(s): return not s.ware in S.d.get("gekauft", []))
func _vorrat() -> Array: return _vorrat_roh().filter(func(k): return int(Rpg.STOFF_AB.get(k, 1)) <= int(S.d.stufe))
func _vorrat_roh() -> Array: return FACH[bez][0] if FACH.has(bez) else Stadt.STAND[bez.substr(6)][1] if bez.begins_with("stand_") else WARE.get(bez, ["trank", "leder", "holz", "eisen", "kohle"])
func kaufpreis(s: Dictionary) -> int: return maxi(5, roundi(Rpg.preis(s) * (1.0 + 0.015 * int(s.st)) * (1.75 - 0.3 * clampf(int(S.d.ruf) / 100.0, -1, 1) - 0.08 * S.rang("handel"))))
func bau(r: String, inhalt: Control) -> void:
	i = inhalt; var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); i.add_child(z); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var m := St.tafel(z, "karte9", 0, Vector4(14, 10, 10, 10)); m.get_meta("tafel").size_flags_horizontal = Control.SIZE_EXPAND_FILL; var re := St.tafel(z, "fenster", 400)
	var ko := St.reihe(m, 10); var t := St.titel(ko, name_, 29); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.clip_text = true; St.zeichen(ko, "st_muenze", 30); St.text(ko, str(int(S.d.gold)), 25, St.GOLD, "alegreya-700", false)
	var v := St.rolle(m, 6); var alle := {}
	var neu := func(g: Control, k: String, bild: String, c: Color, za: String, f: Callable) -> void: var x := St.fach(g, bild, c, Callable(), 78.0); x.zahl = za; alle[k] = x; x.pressed.connect(func(): Ton.spiel("ui"); gew = k; St.waehl(alle.values(), x); f.call())
	var raster := func() -> HFlowContainer: var g := HFlowContainer.new(); g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); v.add_child(g); return g
	if r == "kaufen":
		var leer: bool = bez.begins_with("stand_") or FACH.has(bez) and int(FACH[bez][2]) == 0; var g: Control
		if not leer: St.titel(v, "Heute im Angebot", 23)
		g = raster.call(); if stueck.is_empty() and not leer: St.text(v, "Ausverkauft. Daran bist du nicht ganz unschuldig.", 19, St.MATT)
		for s in stueck: neu.call(g, "s%s" % s.ware, St.ding(s), Rpg.farbe(s), str(int(s.st)), _ding.bind(re, s, true))
		for a in stueck: var an := S.an(a.art); alle["s%s" % a.ware].pfeil = 1 if an.is_empty() or Rpg.wert(a) > Rpg.wert(an) else -1
		St.titel(v, "Vorräte", 23); g = raster.call()
		for k in _vorrat(): neu.call(g, k, St.stoff(k), St.stoff_farbe(k), "", _stoff.bind(re, k, true))
	else:
		St.titel(v, "Ausrüstung", 23); var g: Control = raster.call(); var l: Array = S.d.inv.filter(func(s): return not S.getragen(s.u) and s.get("id", "") != "schatten"); l.sort_custom(func(a, b): return Rpg.wert(a) < Rpg.wert(b)); if l.is_empty(): St.text(v, "Nichts übrig, was du nicht selbst trägst.", 19, St.MATT)
		for s in l: neu.call(g, "s%d" % int(s.u), St.ding(s), Rpg.farbe(s), str(int(s.st)), _ding.bind(re, s, false))
		var bil: Array = l.filter(func(s): return int(s.q) == 0 and s.get("id", "") == "")
		if bil.size() > 1:
			var su := 0
			for s in bil: su += S.verkaufspreis(s)
			St.taste(v, "Alles Gewöhnliche verkaufen (%d Stück, %d Gold)" % [bil.size(), su], func():
				for q in bil: S.weg(q.u)
				S.d.gold = int(S.d.gold) + su; Ton.spiel("gold"); _wieder())
		St.titel(v, "Stoffe", 23); g = raster.call(); var ks: Array = S.d.stoff.keys().filter(func(k): return S.hab(k) > 0 and k != "trank" and Rpg.STOFF.has(k)); if ks.is_empty(): St.text(v, "Keine.", 19, St.MATT)
		for k in ks: neu.call(g, k, St.stoff(k), St.stoff_farbe(k), str(S.hab(k)), _stoff.bind(re, k, false))
	if alle.has(gew): alle[gew].pressed.emit()
	elif not alle.is_empty(): alle.values()[0].pressed.emit()
func _wieder() -> void: ui.menue.get_meta("zeig").call(ui.menue.get_meta("reiter"))
func _ding(re: Control, s: Dictionary, kauf: bool) -> void:
	St.leeren(re); Held_.karte_ding(St.rolle(re, 4), s, S.an(s.art)); var p := kaufpreis(s) if kauf else S.verkaufspreis(s)
	if kauf:
		St.taste(re, "Kaufen für %d Gold" % p, func(): var x := s.duplicate(true); x.erase("ware"); x.u = randi() % 1000000000; S.d.gold = int(S.d.gold) - p; S.d["gekauft"] = S.d.get("gekauft", []).slice(-40) + [s.ware]; stueck.erase(s); S.gib_item(x, true); Ton.spiel("gold"); _wieder(), int(S.d.gold) >= p, "st_muenze")
		if int(S.d.gold) < p: St.text(re, "Dir fehlen %d Gold. Anschreiben gibt es hier nicht." % (p - int(S.d.gold)), 17, St.MATT)
	else: St.taste(re, "Verkaufen für %d Gold" % p, func(): S.weg(s.u); S.d.gold = int(S.d.gold) + p; Ton.spiel("gold"); _wieder(), true, "st_muenze")
func _stoff(re: Control, k: String, kauf: bool) -> void:
	St.leeren(re); var c := St.stoff_farbe(k); var z := St.reihe(re, 10); St.fach(z, St.stoff(k), c, Callable(), 84.0).mouse_filter = Control.MOUSE_FILTER_IGNORE; var t := St.spalte(z, 0); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.text(t, S.STOFF[k][0], 25, c.lerp(Color.WHITE, 0.25), "alegreya-700"); St.text(t, "Du hast %d" % S.hab(k), 18, St.MATT)
	if Held_.NUTZEN.has(k): St.text(re, Held_.NUTZEN[k], 20)
	if Rpg.ZUTAT.has(k): St.text(re, "Zauberzutat für Waffen: %s." % Rpg.EFFEKT[Rpg.ZUTAT[k]], 20, Color(1.0, 0.72, 0.38))
	var a := Control.new(); a.size_flags_vertical = Control.SIZE_EXPAND_FILL; re.add_child(a); var p := S.preis(k, kauf)
	for n in [1, 5] if kauf else [1, S.hab(k)]:
		if n < 1 or (not kauf and n == 1 and S.hab(k) == 0): continue
		if kauf: St.taste(re, "%d × kaufen, %d Gold" % [n, n * p], func(): S.d.gold = int(S.d.gold) - n * p; S.nimm(k, n, true); Ton.spiel("gold"); _wieder(), int(S.d.gold) >= n * p, "st_muenze")
		else: St.taste(re, "%d × verkaufen, %d Gold" % [n, n * p] if n > 1 else "Eins verkaufen, %d Gold" % p, func(): S.nimm(k, -n, true); S.d.gold = int(S.d.gold) + n * p; Ton.spiel("gold"); _wieder(), true, "st_muenze")
		if not kauf and S.hab(k) == 1: break

# ── Aushang ──
func brett(z: String) -> void:
	var v := ui.fenster("Aushang", 980.0); var d := S.d; ui.menue.set_meta("obj", self); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g); var w := 0
	for a in d.aushang.duplicate():
		var da: bool = a.n >= a.need if a.art == "jagd" else S.hab(a.was) >= a.need if a.art == "liefer" else z == a.was
		if (a.z == z or a.art == "brief") and da: w += 1; _zettel(g, "Erledigt", a.t, a.gold, "Lohn nehmen", func():
			if a.art == "liefer": S.nimm(a.was, -int(a.need), true)
			d.aushang.erase(a); S.gold(int(a.gold)); S.ruf(2); S.erfahrung(25); d["fertig"] = d.get("fertig", []) + [a.id]; S.speichern(); brett(z))
	for a in S.aushang_neu(z):
		if a.id in d.get("fertig", []) or d.aushang.any(func(b): return b.id == a.id): continue
		w += 1; _zettel(g, {"jagd": "Jagd", "liefer": "Lieferung", "brief": "Botengang"}.get(a.art, "Auftrag"), a.t, a.gold, "Annehmen", func(): d.aushang.append(a); Ton.spiel("quest"); brett(z))
	if z in S.ZID:
		var q: Dictionary = S.g.auftrag[z]
		if d.tot.has(q.giver): w += 1; _zettel(g, "Mit zittriger Hand", "%s. Wer hilft uns, jetzt, wo sonst niemand mehr da ist?" % q.name, 0, ["Annehmen", "Läuft", "Läuft", "Abschließen", "Erledigt"][int(d.q[z])], func(): ui.zu(); h.haupt_schritt(z), int(d.q[z]) in [0, 3])
	if w == 0: ui.text(v, "Heute hängt hier nichts mehr. Morgen gibt es neue Zettel.")
	var off: Array = d.aushang; if off.size() > 0: St.titel(v, "Schon angenommen", 24)
	for a in off: ui.text(v, "%s (%d/%d), %d Gold" % [a.t, S.hab(a.was) if a.art == "liefer" else int(a.n), a.need, a.gold], 19, St.MATT)
func _zettel(p: Node, n: String, t: String, gold: int, knopf: String, f: Callable, an := true) -> void:
	var v := St.tafel(p, "pergament", 0, Vector4(24, 16, 24, 16)); v.get_meta("tafel").size_flags_horizontal = Control.SIZE_EXPAND_FILL; St.titel(v, n, 25, St.TINTE2); St.text(v, t, 20, St.TINTE).size_flags_vertical = Control.SIZE_EXPAND_FILL; var z := St.reihe(v, 8)
	if gold > 0: St.zeichen(z, "st_muenze", 30); St.text(z, "%d Gold" % gold, 21, St.TINTE, "alegreya-700").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else: var l := Control.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(l)
	St.taste(z, knopf, f, an).custom_minimum_size.x = 170
