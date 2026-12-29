class_name GildeUi extends RefCounted
# Menüs für Gilde, Mitspieler und Arena. Benutzt nur ui.fenster, ui.text, ui._reihe und ui._knopf_neu, damit der Stil von ui.gd gilt.
# Aufruf: GildeUi.new(h).start()   (auch: .gilde(), .mitspieler(), .arena(), .spieler(pid))
var h
var ui
var seite := ""
var box: VBoxContainer
var entwurf := {"n": "", "k": "", "w": [0, 0, 0, 3]}
var ip := ""
var meldung := ""
var gr := 1
var mo := "fair"
const LEISE := Color(0.75, 0.70, 0.64)
func _init(haupt) -> void: h = haupt; ui = h.ui
func start() -> void: gilde()

func _fenster(titel: String, s: String) -> VBoxContainer:
	# offenes Fenster derselben Seite behält seine Stelle beim Blättern
	var alt := 0; if seite == s and is_instance_valid(box) and box.get_parent() is ScrollContainer: alt = box.get_parent().scroll_vertical
	seite = s; box = ui.fenster(titel); box.set_meta("gilde_ui", self)                    # hält dieses Objekt am Leben, solange das Fenster offen ist
	var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 8); box.add_child(z)
	for e in [["Gilde", gilde, "gilde"], ["Mitglieder", mitglieder, "mitglieder"], ["Wochenaufträge", auftraege, "auftraege"], ["Mitspieler", mitspieler, "mitspieler"], ["Arena", arena, "arena"]]:
		if not Gilde.da() and e[2] in ["mitglieder", "auftraege"]: continue
		var b: Button = ui._knopf_neu(z, e[0], func(): meldung = ""; e[1].call(), e[2] != s); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; b.autowrap_mode = TextServer.AUTOWRAP_OFF
	if meldung != "": ui.text(box, meldung, 21, Color(1, 0.72, 0.5))
	if alt > 0: _rolle.call_deferred(box, alt)
	if s in ["mitspieler", "mitglieder", "auftraege"] and not Netz.geaendert.is_connected(_neu): Netz.geaendert.connect(_neu)
	return box
func _rolle(b, y: int) -> void: await h.get_tree().process_frame; if is_instance_valid(b) and b.get_parent() is ScrollContainer: b.get_parent().scroll_vertical = y
var _wartet := false
func _neu() -> void:
	if _wartet: return
	_wartet = true; await h.get_tree().create_timer(0.25).timeout; _wartet = false
	if not is_instance_valid(box) or not box.is_inside_tree() or box.is_queued_for_deletion() or h.zustand != "menue": _aus(); return
	var f: Control = h.get_viewport().gui_get_focus_owner(); if f is LineEdit: return           # nicht beim Tippen stören
	match seite:
		"mitspieler": mitspieler()
		"mitglieder": mitglieder()
		"auftraege": auftraege()
func _aus() -> void:
	if Netz.geaendert.is_connected(_neu): Netz.geaendert.disconnect(_neu)
	if Netz.sucht: Netz.suche(false)
func _feld(p: Node, t: String, hinweis: String, l: int, f: Callable, breit := 0) -> LineEdit:
	var e := LineEdit.new(); e.text = t; e.placeholder_text = hinweis; e.max_length = l; e.custom_minimum_size = Vector2(breit, 50); if breit == 0: e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.text_changed.connect(f); p.add_child(e); return e
func _zeile(p: Node) -> HBoxContainer: var z := HBoxContainer.new(); z.add_theme_constant_override("separation", 10); p.add_child(z); return z
func _knopf(p: Node, t: String, f: Callable, an := true) -> Button: var b: Button = ui._knopf_neu(p, t, f, an); b.alignment = HORIZONTAL_ALIGNMENT_CENTER; return b
func _ja(t: String, f: Callable, zurueck: Callable) -> void: var v := _fenster("Sicher?", "frage"); ui.text(v, t, 23); var z := _zeile(v); _knopf(z, "Ja", f); _knopf(z, "Lieber nicht", zurueck)

# ── Gilde ──
func gilde() -> void:
	if not Gilde.da(): gruenden(); return
	var v := _fenster("Gilde", "gilde"); var g := Gilde.g(); var z := _zeile(v); z.add_child(Gilde.Bild.new(g.w, 150)); var r := VBoxContainer.new(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; z.add_child(r)
	ui.text(r, "%s  [%s]" % [g.n, g.k], 32, ui.GOLD); var st := Gilde.stufe(); var p := Gilde.punkte(); ui.text(r, "Gildenstufe %d%s" % [st, ", höchste Stufe" if st >= Gilde.MAXSTUFE else ", noch %d Taten bis Stufe %d" % [Gilde.ab_punkte(st + 1) - p, st + 1]])
	var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size.y = 10; b.max_value = 1.0; b.step = 0.001; b.value = 1.0 if st >= Gilde.MAXSTUFE else (p - Gilde.ab_punkte(st)) / float(Gilde.ab_punkte(st + 1) - Gilde.ab_punkte(st)); r.add_child(b)
	ui.text(r, Gilde.bonustext(), 19, LEISE); ui.text(r, "%d von %d Plätzen belegt, du bist %s." % [Gilde.mitglieder().size(), Gilde.HOECHSTENS, Gilde.RANG[Gilde.rang()]], 19, LEISE)
	ui.text(v, "Gildenkasse: %d Gold (du hast %d)" % [Gilde.kasse(), S.d.gold], 25, ui.GOLD); var k := _zeile(v)
	for n in [10, 100, 500]: _knopf(k, "%d einzahlen" % n, func(): Gilde.einzahlen(n); gilde(), int(S.d.gold) >= n)
	_knopf(k, "50 entnehmen", func(): Gilde.auszahlen(50); gilde(), Gilde.rang() > 0 and Gilde.kasse() >= 50)
	ui.text(v, "Anwerben", 25, ui.GOLD); ui.text(v, "Angeworbene helfen bei Wochenaufträgen, füllen die Kasse und stehen dir in der Arena bei. Einer davon kann dich begleiten.", 19, LEISE)
	for e in Gilde.LEUTE:
		var l: Dictionary = Gilde.LEUTE[e]; var mit: bool = Gilde.duell().get("mit", "") == e
		if Gilde.angeheuert(e): ui._reihe(v, "%s, %s\n%s" % [l.n, Kaempfer.ROLLE[l.rolle].n, l.i], "Bleibt hier" if mit else "Komm mit!", func():
			if mit: Netz.begleiter_weg()
			else: Netz.begleiter_ruf(e)
			gilde())
		else: ui._reihe(v, "%s, %s\n%s" % [l.n, Kaempfer.ROLLE[l.rolle].n, l.i], "%d Gold" % l.preis, func(): meldung = Gilde.anheuern(e); gilde(), Gilde.rang() > 0)
	ui.text(v, "Verwaltung", 25, ui.GOLD); var u := _zeile(v)
	if Gilde.rang() == 2: _knopf(u, "Name und Wappen ändern", func(): entwurf = {"n": g.n, "k": g.k, "w": g.w.duplicate()}; gruenden(true))
	_knopf(u, "Gilde verlassen", func(): _ja("Willst du %s wirklich verlassen? %s" % [g.n, "Der Ranghöchste übernimmt." if Gilde.menschen().size() > 1 else "Außer dir ist niemand da, der sie weiterführt. Die Kasse ist dann auch weg."], func(): Gilde.austreten(); gilde(), gilde))
func gruenden(aendern := false) -> void:
	var v := _fenster("Wappen und Name" if aendern else "Eine Gilde gründen", "gruenden")
	if not aendern: ui.text(v, "Eine Urkunde kostet %d Gold und verlangt Stufe %d. Dafür gibt es ein Wappen, eine Kasse und Leute, die in beides hineinschauen." % [Gilde.KOSTEN, Gilde.AB])
	var z := _zeile(v); var bild := Gilde.Bild.new(entwurf.w, 210); z.add_child(bild); var r := VBoxContainer.new(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_theme_constant_override("separation", 8); z.add_child(r)
	var knopf: Array = [null]; var grund: Array = [null]
	var pruef := func() -> void:
		var f := Gilde.gruendbar(entwurf.n, entwurf.k) if not aendern else ""; if knopf[0]: knopf[0].disabled = f != ""
		if grund[0]: grund[0].text = f
	var n := _zeile(r); _feld(n, entwurf.n, "Name der Gilde", 24, func(t: String): entwurf.n = t; pruef.call()); if not aendern: _feld(n, entwurf.k, "Kürzel", 4, func(t: String): entwurf.k = t; pruef.call(), 130)
	var arten := [["Form", Gilde.FORM], ["Zeichen", Gilde.ZEICHEN], ["Grund", Gilde.FARBNAME], ["Schmuck", Gilde.FARBNAME]]
	for i in 4:
		var q := _zeile(r); var l: Array = arten[i][1]; var name_: Label = ui.text(q, "", 21)
		var zeig := func() -> void: name_.text = "%s: %s" % [arten[i][0], l[int(entwurf.w[i])]]; bild.setz(entwurf.w)
		zeig.call(); for d in [-1, 1]: var b := _knopf(q, "◀" if d < 0 else "▶", func(): entwurf.w[i] = posmod(int(entwurf.w[i]) + d, l.size()); zeig.call()); b.size_flags_horizontal = Control.SIZE_SHRINK_END; b.custom_minimum_size = Vector2(76, 46)
	var u := _zeile(v); _knopf(u, "Würfeln", func() -> void:
		var a := randi() % 12; entwurf.w = [randi() % 5, randi() % 10, a, (a + 1 + randi() % 11) % 12]; gruenden(aendern))
	knopf[0] = _knopf(u, "Übernehmen" if aendern else "Gründen (%d Gold)" % Gilde.KOSTEN, func() -> void:
		meldung = Gilde.aendere(entwurf.n, entwurf.w) if aendern else Gilde.gruende(entwurf.n, entwurf.k, entwurf.w)
		if meldung == "": gilde()
		else: gruenden(aendern))
	grund[0] = ui.text(v, "", 20, LEISE); pruef.call()
	if not aendern: ui.text(v, "Oder lass dich einladen: Wer im selben WLAN spielt und eine Gilde führt, kann dich unter »Mitspieler« aufnehmen.", 19, LEISE)
func mitglieder() -> void:
	if not Gilde.da(): gilde(); return
	var v := _fenster("Mitglieder", "mitglieder"); var g := Gilde.g(); var da := {}; for p in Netz.leute: da[Netz.leute[p].s.get("id", "")] = p
	for k in Gilde.mitglieder():
		var e: Dictionary = g.m[k]; var npc := Gilde.npc(k); ui.text(v, "%s%s" % [e.n, "  (du)" if k == Gilde.ich() else "  (gerade hier)" if da.has(k) else ""], 23, ui.GOLD if int(e.r) == 2 else ui.PAPIER)
		ui.text(v, "%s, Stufe %d, %d Taten, %d Gold eingezahlt" % ["Angeworben" if npc != "" else Gilde.RANG[int(e.r)], e.st, e.tat, e.ein], 18, LEISE)
		if k == Gilde.ich(): continue
		var z: HBoxContainer = null; if Gilde.rang() == 2 and npc == "" or Gilde.darf_raus(k): z = _zeile(v)
		if Gilde.rang() == 2 and npc == "":
			_knopf(z, "Zum Offizier machen" if int(e.r) == 0 else "Zum Mitglied machen", func(): Gilde.befoerdern(k, 1 - int(e.r)); mitglieder(), int(e.r) < 2)
			_knopf(z, "Leitung übergeben", func(): _ja("%s soll Meister werden? Du wirst dann Offizier." % e.n, func(): Gilde.befoerdern(k, 2); mitglieder(), mitglieder))
		if Gilde.darf_raus(k): _knopf(z, "Ausschließen", func(): _ja("%s wirklich ausschließen?" % e.n, func(): Gilde.ausschliessen(k); mitglieder(), mitglieder))
	ui.text(v, "Neue Mitglieder lädst du unter »Mitspieler« ein. Treffen sich zwei Geräte derselben Gilde, gleichen sie Kasse, Ränge und Aufträge von selbst ab.", 19, LEISE)
func auftraege() -> void:
	if not Gilde.da(): gilde(); return
	var v := _fenster("Wochenaufträge", "auftraege"); var l := Gilde.auftraege(); ui.text(v, "Neue Aufträge gibt es jeden Montag. Alle Mitglieder zählen zusammen, den Lohn holt sich jeder selbst.", 20, LEISE)
	for i in 3:
		var n := mini(Gilde.zaehler(i), int(l[i].need)); var ab: bool = "%d_%d" % [Gilde.woche(), i] in Gilde.duell().get("lohn", [])
		ui._reihe(v, "%s\n%d von %d" % [l[i].t, n, l[i].need], "Abgeholt" if ab else "%d Gold holen" % l[i].gold, func(): Gilde.lohn(i); auftraege(), Gilde.lohn_da(i)); var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size.y = 8; b.max_value = l[i].need; b.value = n; v.add_child(b)

# ── Mitspieler im WLAN ──
func mitspieler() -> void:
	var v := _fenster("Mitspieler", "mitspieler")
	if Netz.status != "" and meldung == "": ui.text(v, Netz.status, 21, Color(1, 0.72, 0.5))
	if not Netz.offen():
		ui.text(v, "Gemeinsam spielen geht derzeit nur im selben WLAN, ohne Konto und ohne Kosten. Ein Gerät eröffnet die Runde, die anderen suchen sie oder tippen seine Adresse ein. Bis zu acht Leute.")
		ui.text(v, "Die anderen sehen deinen Spielnamen, deine Figur, Stufe und Gilde. Sonst nichts.", 19, LEISE); var z := _zeile(v)
		_knopf(z, "Runde eröffnen", func(): meldung = Netz.eroeffne(); mitspieler()); _knopf(z, "Suche beenden" if Netz.sucht else "Runden suchen", func(): meldung = ""; Netz.suche(not Netz.sucht); mitspieler())
		if Netz.sucht:
			ui.text(v, "Gefundene Runden", 25, ui.GOLD); if Netz.dienst.funde.is_empty(): ui.text(v, "Es wird gelauscht … Manche Netze (Gäste-WLAN, Hotel) lassen Geräte nicht miteinander reden. Dann hilft die Adresse oder ein Handy-Hotspot.", 20, LEISE)
			for f in Netz.dienst.funde.values(): ui._reihe(v, "%s%s, %d von 8 Leuten%s" % ["[%s] " % f.g if f.g != "" else "", f.n if f.n != "" else "Unbenannt", f.s, "" if f.passt else "\nAndere Spielfassung"], "Beitreten", func(): meldung = ""; Netz.beitreten("%s:%d" % [f.ip, f.port]); mitspieler(), f.passt and f.s < 8)
		ui.text(v, "Über die Adresse beitreten", 25, ui.GOLD); var a := _zeile(v); var e := _feld(a, ip, "z. B. 192.168.178.23", 21, func(t: String): ip = t); e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL; _knopf(a, "Beitreten", func(): meldung = ""; Netz.beitreten(ip); mitspieler())
	else:
		var ad := Netz.dienst.adressen(); ui._reihe(v, "Du bist Wirt dieser Runde. Deine Adresse: %s" % (" oder ".join(ad.slice(0, 2)) if ad.size() else "unbekannt") if Netz.ist_wirt() else "Du bist zu Gast in einer Runde.", "Runde schließen" if Netz.ist_wirt() else "Runde verlassen", func(): Netz.trenne(); mitspieler())
		if Netz.leute.is_empty(): ui.text(v, "Noch niemand da. Die anderen tippen auf »Runden suchen«.", 20, LEISE)
		for p in Netz.leute:
			var s: Dictionary = Netz.leute[p].s; if s.is_empty(): ui.text(v, "Jemand kommt gerade an …", 20, LEISE); continue
			ui._reihe(v, "%s%s\nStufe %d, Wertung %d" % ["[%s] " % s.k if s.k != "" else "", s.n, s.st, s.w], "Auswählen", func(): spieler(p))
		if Netz.leute.size() > 1 or Gilde.da():
			ui.text(v, "Gruppenkampf", 25, ui.GOLD); ui.text(v, "Alle in der Runde werden gefragt. Gildenleute stehen zusammen, freie Plätze füllen Angeworbene und Schatten.", 19, LEISE); _modus(v, mitspieler); var g := _zeile(v)
			for i in [2, 3, 4]: _knopf(g, "%d gegen %d" % [i, i], func(): _fordere(Netz.leute.keys(), i, mitspieler), Netz.leute.size() > 0)
	var ru: bool = Gilde.duell().get("ruhe", false); ui._reihe(v, "Herausforderungen und Einladungen", "Werden abgelehnt" if ru else "Sind willkommen", func(): Gilde.duell()["ruhe"] = not ru; mitspieler())
func _modus(v: Node, zurueck: Callable) -> void: ui._reihe(v, "Stärke: " + ("fair, alle gleich stark" if mo == "fair" else "jeder wie ausgerüstet"), "Ändern", func(): mo = "echt" if mo == "fair" else "fair"; zurueck.call())
func _fordere(l: Array, g: int, zurueck: Callable) -> void:
	meldung = Netz.fordere(l, g, mo)
	if meldung == "": ui.zu(); _aus()
	else: zurueck.call()
func spieler(p: int) -> void:
	if not Netz.leute.has(p) or Netz.leute[p].s.is_empty(): mitspieler(); return
	var s: Dictionary = Netz.leute[p].s; var v := _fenster(s.n, "spieler"); ui.text(v, "Stufe %d, %s, Wertung %d%s" % [s.st, Rpg.WAFFE[s.wf].n, s.w, ", Gilde [%s]" % s.k if s.k != "" else ""], 23)
	_modus(v, func(): spieler(p)); var z := _zeile(v); _knopf(z, "Zum Zweikampf fordern", func(): _fordere([p], 1, func(): spieler(p))); _knopf(z, "In die Gilde einladen", func(): Netz.gildeneinladung(p); ui.zu(), Gilde.da() and Gilde.rang() > 0 and s.gid != Gilde.g().id)
	ui.text(v, "Im Kampf verliert niemand Gegenstände, Gold oder Tränke. Bei einem Lebenspunkt ist Schluss.", 19, LEISE)
	if Netz.ist_wirt(): _knopf(v, "Aus der Runde werfen", func(): Netz.rauswurf(p); mitspieler())

# ── Arena ──
func arena() -> void:
	var v := _fenster("Arena", "arena"); var d := Gilde.duell(); var a = Netz.arena(); var da: bool = a != null
	if da and a.im_kampf(): ui.text(v, "Der Kampf läuft noch.", 23); _knopf(v, "Aufgeben", func(): ui.zu(); a.aufgeben()); return
	ui.text(v, "Hedwig: »Hier unten stirbt keiner. Das Fallen tut trotzdem weh.«", 21, LEISE); ui.text(v, "Wertung %d. Gegen Mitspieler: %d Siege, %d Niederlagen. Gegen Schatten: %d Siege, %d Niederlagen." % [d.w, d.s, d.n, d.as, d.an])
	if not da: ui.text(v, "Schattenkämpfe trägst du unten in der Arena aus. Der Eingang steht am Kreuzweg.", 20, Color(1, 0.72, 0.5))
	var z := _zeile(v); for i in 4: _knopf(z, "Allein" if i == 0 else "%d gegen %d" % [i + 1, i + 1], func(): gr = i + 1; arena(), gr != i + 1)
	if gr > 1: ui.text(v, "Deine Angeworbenen kämpfen mit. Fehlt jemand, stellt Hedwig eine Mietklinge.", 19, LEISE)
	var l := range(Arena.RAENGE.size()); var naechst: int = mini(int(d.rang), l.size() - 1); l.erase(naechst); l.push_front(naechst)      # der nächste Gegner steht oben
	for i in l:
		var q: Dictionary = Arena.RAENGE[i]; var frei: bool = i <= int(d.rang) and da; var c := Rpg.stufenfarbe(int(q.st), int(S.d.stufe)); var zl := HBoxContainer.new(); v.add_child(zl)
		ui.text(zl, "Rang %d: %s\nStufe %d, %s%s" % [i + 1, q.n, q.st, Kaempfer.ROLLE[q.rolle].n, ", %d Gold und ein Fundstück" % q.gold if i >= int(d.rang) else ", besiegt"], 21, c.lerp(ui.PAPIER, 0.35)); var b := _knopf(zl, "Kämpfen" if i <= int(d.rang) else "Gesperrt", func(): ui.zu(); a.rangkampf(i, gr), frei); b.size_flags_horizontal = Control.SIZE_SHRINK_END; b.custom_minimum_size.x = 190
	_knopf(v, "Übungskampf gegen Strohsack Balduin", func(): ui.zu(); a.uebung(), da)
	ui.text(v, "Rangliste", 25, ui.GOLD); var n := 0
	for e in Gilde.rangliste(): n += 1; ui.text(v, "%d.  %s%s  %d" % [n, "[%s] " % e.k if e.k != "" else "", e.n, e.w], 20, ui.GOLD if e.has("ich") else LEISE if e.has("schatten") else ui.PAPIER)
