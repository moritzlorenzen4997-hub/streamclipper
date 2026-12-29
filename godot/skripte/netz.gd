extends Node
# Mehrspieler (Autoload "Netz"): Sitzung, Mitspieler in der Welt, Herausforderungen, Gildenabgleich, Begleiter.
# Ohne ausdrückliche Handlung des Spielers wird keine Verbindung geöffnet; ohne Sitzung, Kampf oder Begleiter läuft hier nichts.
# Nachrichten: Byte 1 = 3: Lage (feste 16 Byte), 2: JSON-Wörterbuch. Es werden nur geprüfte Zahlen und kurze Texte übernommen.
signal geaendert
const LAGE := 3                  # war 1, solange die Welt 2304 m maß: alte Fassungen lesen die neuen Lagen falsch
const SCHRITT := 21.0            # Schritte je Meter in der Lage: 16 Bit reichen damit bis 1560 m
const WORT := 2
const TAKT := 0.075              # gut 13 Lagen je Sekunde
const SICHT := 85.0
const UMHANG := [Color(0.34, 0.10, 0.42), Color(0.55, 0.09, 0.09), Color(0.10, 0.20, 0.48), Color(0.10, 0.34, 0.16), Color(0.72, 0.52, 0.14), Color(0.08, 0.08, 0.10), Color(0.34, 0.24, 0.15), Color(0.62, 0.62, 0.66)]
const RUFE := ["Hallo!", "Folge mir!", "Hilfe!", "Danke!", "Warte kurz.", "Schau mal hier.", "Kämpfen?", "Gut gemacht!", "Vorsicht!", "Das war Absicht.", "Ich hab nur kurz ein Huhn angeschaut.", "Bis bald!"]
const GESTEN := [["Grüßen", "rede", 1.6], ["Zuprosten", "trink", 1.4], ["Stampfen", "slam", 1.1], ["Angeben", "magie", 0.9], ["Umfallen", "tod", 2.6]]
var dienst: NetzDienst = NetzDienst.Lan.new()    # Austauschpunkt für einen späteren Online-Dienst
var h = null                     # Haupt
var ich := 0
var leute := {}                  # pid -> {s: Steckbrief, kf: Kaempfer oder null, da: Zeit}
var spuren := {}                 # eid -> Kaempfer.Spur
var sucht := false
var status := ""
var begleiter: Kaempfer = null
var hud: NetzHud = null
var werbung := {}                # meine offene Herausforderung
var zusage := {}                 # angenommene fremde Herausforderung
var geladen := {}                # Kennungen, denen ich die Gilde angeboten habe
var schuesse := []
var zaehl := {"raus": 0, "rein": 0, "schlecht": 0}
var _t := 0.0
var _still := 0.0
var _letzte := {}                # eid -> [akt, Stelle, Zähler]
var _oft := {}
var _schlecht := {}
var _gt := 0.0
var _mit_t := 0.0

func _ready() -> void:
	set_process(false); process_mode = Node.PROCESS_MODE_ALWAYS; dienst_neu(dienst)
func dienst_neu(d: NetzDienst) -> void:
	if dienst != d: trenne(); dienst.takt(0.0)
	dienst = d; d.bereit.connect(_bereit); d.dazu.connect(_dazu); d.fort.connect(_fort); d.ende.connect(_ende); d.paket.connect(_paket); d.gefunden.connect(func(): geaendert.emit())
# Aus Haupt gerufen, sobald die Welt steht
func anbinden(haupt) -> void:
	h = haupt; hud = NetzHud.new(h); h.ui.add_child(hud); Gilde.pruefe(); if not S.geaendert.is_connected(Gilde.pruefe): S.geaendert.connect(Gilde.pruefe)
	h.fest.append({"p": h._platz(Vector3(13, 0, -15), 1.6), "art": "arena", "id": "tor", "txt": "Zur Arena hinabsteigen", "r": 3.4, "bau": 1})
# Nach Titel und Laden
func los() -> void: Arena.trank_zurueck(); if Gilde.duell().get("mit", "") != "": begleiter_ruf(Gilde.duell().mit)
func wach() -> void: set_process(true)
func offen() -> bool: return ich > 0
func ist_wirt() -> bool: return ich == 1
func mein_name() -> String: var n := saeubere(str(S.d.get("figur", {}).get("n", "Wanderer")), 16); return n if n != "" else "Wanderer"
func arena(): return h.kerker if h and h.kerker is Arena else null
static func umhangfarbe(i: int) -> Color:
	# Farbtafel des Hauptspiels, falls es eine gibt
	var k: Dictionary = (Rpg as Script).get_script_constant_map(); var l: Array = UMHANG
	if k.get("UMHANG") is Array and k.UMHANG.size() > 0: l = k.UMHANG
	var c = l[clampi(i, 0, l.size() - 1)]; if c is Array: for x in c: if x is Color: return x
	return c if c is Color else UMHANG[0]

# ── Prüfen ──
static func zahl(x) -> bool: return (x is float or x is int) and is_finite(float(x)) and absf(float(x)) < 1e12
static func saeubere(t: String, l: int) -> String:
	var o := ""
	for i in mini(t.length(), l * 4): var c := t.unicode_at(i); if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c in [32, 39, 45, 46] or (c >= 0xC0 and c <= 0x24F and c != 0xD7 and c != 0xF7): o += t[i]
	while o.contains("  "): o = o.replace("  ", " ")
	return o.strip_edges().left(l).strip_edges()
static func lies(d: PackedByteArray) -> Dictionary:
	# nur druckbares UTF-8 mit begrenzter Schachtelung an den JSON-Leser geben
	var tief := 0
	for b in d:
		if b < 32 or tief > 12: return {}
		if b == 0x7B or b == 0x5B: tief += 1
		elif b == 0x7D or b == 0x5D: tief -= 1
	if tief != 0: return {}
	var j := JSON.new(); return j.data if j.parse(d.get_string_from_utf8()) == OK and j.data is Dictionary else {}
# höchster glaubhafter Schaden eines Hiebs für eine Stufe
static func grenze(st: int, wf: String) -> float: return float(Rpg.WAFFE[wf if Rpg.WAFFE.has(wf) else "schwert"].s) * Rpg.faktor(mini(st + 3, Rpg.MAXSTUFE)) * 1.55 * 1.7 * (1.0 + 0.016 * (10 + 2 * st)) * 1.55
func steck_pruef(x) -> Dictionary:
	if x is not Dictionary: return {}
	var n := saeubere(str(x.get("n", "")), 16); var wf = x.get("wf"); var idk = x.get("id"); if not Gilde._hex(idk, 12): return {}
	for f in ["st", "um", "gr", "w"]: if not zahl(x.get(f)): return {}
	return {"id": idk, "n": n if n != "" else "Wanderer", "st": clampi(int(x.st), 1, Rpg.MAXSTUFE), "k": Gilde.kuerzel_rein(str(x.get("k", ""))), "gid": x.gid if Gilde._hex(x.get("gid"), 16) else "", "um": clampi(int(x.um), 0, 31), "gr": clampf(float(x.gr), 0.85, 1.15), "wf": wf if wf is String and Rpg.WAFFE.has(wf) else "schatten", "w": clampi(int(x.w), 100, 3000)}
func steckbrief() -> Dictionary:
	var f: Dictionary = S.d.get("figur", {}); var wf: String = S.waffending().get("typ", "schatten"); return {"id": Gilde.ich(), "n": mein_name(), "st": int(S.d.stufe), "k": Gilde.kuerzel(), "gid": Gilde.g().id if Gilde.da() else "", "um": int(f.get("umhang", 0)), "gr": float(f.get("gr", 1.0)), "wf": wf, "w": int(Gilde.duell().w)}
func aussehen(pid: int) -> Dictionary: return leute[pid].s if leute.has(pid) else steckbrief()
func _zu_oft(von: int, art: String, sek: float) -> bool:
	var k := "%d%s" % [von, art]; var t := Time.get_ticks_msec(); if t < int(_oft.get(k, 0)): return true
	_oft[k] = t + int(sek * 1000); return false

# ── Sitzung ──
func eroeffne() -> String:
	suche(false); status = dienst.eroeffne({"n": mein_name(), "g": Gilde.kuerzel()}); wach(); geaendert.emit(); return status
func beitreten(ziel: String) -> String:
	suche(false); _leer(); status = dienst.beitreten(ziel); if status == "": status = "Verbinde …"
	wach(); geaendert.emit(); return status
func suche(an: bool) -> void: sucht = an; status = dienst.suche(an); if an: wach()
func trenne() -> void:
	if dienst.laeuft(): dienst.trenne(); status = ""
	_leer(); geaendert.emit()
func _notification(w: int) -> void: if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_EXIT_TREE: if dienst: dienst.trenne(); dienst.suche(false)
func _leer() -> void:
	ich = 0
	for p in leute: _figur_weg(leute[p])
	leute.clear(); werbung = {}; zusage = {}; geladen.clear(); _oft.clear(); _schlecht.clear(); if hud: hud.frage_weg()
	var a = arena(); var im: bool = a != null and a.im_kampf() and a.kampf.netz
	if im: a.beende(-2)
	else: spuren.clear()
func _bereit(nr: int) -> void:
	ich = nr; status = ""
	if nr == 1: S.sag("Die Runde ist offen. Andere im selben WLAN können beitreten.", "auftrag")
	else: S.sag("Verbunden", "gross")
	geaendert.emit()
func _dazu(pid: int) -> void: leute[pid] = {"s": {}, "kf": null, "da": Time.get_ticks_msec()}; sende(pid, {"k": "H", "s": steckbrief()}); geaendert.emit()
func _fort(pid: int, grund: int) -> void:
	if not leute.has(pid): return
	var l: Dictionary = leute[pid]; _figur_weg(l); leute.erase(pid); if l.s.has("n"): S.sag("%s ist fort.%s" % [l.s.n, " Rausgeworfen." if grund == NetzDienst.GRUND_RAUS else ""])
	var a = arena(); if a: a.geht(pid)
	for e in spuren.keys(): if e == pid: spuren.erase(e)
	if werbung.has("an") and pid in werbung.an: werbung.an.erase(pid); werbung.ja.erase(pid)
	if zusage.get("von", 0) == pid: zusage = {}; hud.frage_weg()
	geaendert.emit()
func _ende(grund: int) -> void: status = NetzDienst.GRUNDTEXT[clampi(grund, 0, NetzDienst.GRUNDTEXT.size() - 1)]; S.sag(status, "boese"); _leer(); geaendert.emit()
func rauswurf(pid: int) -> void: if ist_wirt(): dienst.wirf_raus(pid)
func steck_neu() -> void: if offen(): sende(NetzDienst.ALLE, {"k": "H", "s": steckbrief()})
func sende(an: int, d: Dictionary) -> void:
	if not offen(): return
	var p := PackedByteArray([WORT]); p.append_array(JSON.stringify(d).to_utf8_buffer()); zaehl.raus += 1; dienst.sende(an, p, true)

# ── Empfang ──
func _paket(von: int, p: PackedByteArray) -> void:
	zaehl.rein += 1; if not leute.has(von) and von != ich: return
	if p[0] == LAGE:
		if von != ich and _lage_an(von, p): return
	elif p[0] == WORT:
		var d := lies(p.slice(1)); if d.get("k") is String and _wort(von, d): return
	zaehl.schlecht += 1; _schlecht[von] = int(_schlecht.get(von, 0)) + 1
	if int(_schlecht[von]) > 60 and ist_wirt() and von != ich: _schlecht.erase(von); dienst.wirf_raus(von, NetzDienst.GRUND_FLUT)
func _lage_an(von: int, p: PackedByteArray) -> bool:
	if p.size() != 16: return false
	var e := p[1]; var ar = arena(); if e != von and (ar == null or not ar.im_kampf() or ar._eintrag(e).get("o", 0) != von): return true      # Schatten eines Kampfes, den ich nicht sehe
	var x := p.decode_s16(5) / SCHRITT; var z := p.decode_s16(7) / SCHRITT; if absf(x) > W.HALF or absf(z) > W.HALF or p[2] > 2 or p[11] >= Kaempfer.ANI.size(): return false
	var s := spur(e); if s.rein(p.decode_u16(3), x, z, p.decode_u16(9) / 65535.0 * TAU): s.ort = p[2]; s.ani = p[11]; s.tempo = p[12] / 50.0; s.zahl = p[13]; s.hp = p[14] / 255.0; s.kampf = p[15]
	return true
func spur(e: int) -> Kaempfer.Spur:
	if not spuren.has(e): spuren[e] = Kaempfer.Spur.new()
	return spuren[e]
# true = verstanden
func _wort(von: int, d: Dictionary) -> bool:
	var l: Dictionary = leute.get(von, {}); var s: Dictionary = l.get("s", {}); var a = arena()
	if von != ich and s.is_empty() and d.k != "H": return true          # erst vorstellen
	match d.k:
		"H":
			if von == ich: return true
			var n := steck_pruef(d.get("s")); if n.is_empty(): return false
			var neu := s.is_empty(); var anders: bool = neu or n.um != s.um or n.wf != s.wf or n.gr != s.gr or n.k != s.k or n.n != s.n or n.st != s.st; l.s = n; if anders: _figur_weg(l)
			if neu: S.sag("%s%s ist da (Stufe %d)" % ["[%s] " % n.k if n.k != "" else "", n.n, n.st], "auftrag"); Ton.spiel("quest", 0.6)
			if neu and Gilde.da() and n.gid == Gilde.g().id: sende(von, {"k": "GA", "p": Gilde.paket()})
			var au: Dictionary = Gilde.duell().get("austritt", {}); if neu and au.has(n.gid): sende(von, {"k": "GA", "p": au[n.gid]})
			geaendert.emit(); return true
		"R":
			if not zahl(d.get("i")): return false
			if von == ich or _zu_oft(von, "R", 0.7): return true
			var i := int(d.i); if i < 0 or i >= RUFE.size(): return false
			var f = _figur_von(von)
			if f: _blase(f, RUFE[i])
			else: S.sag("%s: »%s«" % [s.n, RUFE[i]])
			return true
		"F":
			for f in ["m", "g"]: if not zahl(d.get(f)): return false
			if not d.get("mo") in ["fair", "echt"] or int(d.g) < 1 or int(d.g) > 4: return false
			if von == ich or _zu_oft(von, "F", 3.0): return true
			if not kampfbereit() or not zusage.is_empty() or not werbung.is_empty() or S.d.get("duell", {}).get("ruhe", false): sende(von, {"k": "A", "m": int(d.m), "ja": 0, "g": 1}); return true
			var m := int(d.m); var g := int(d.g); var mo: String = d.mo
			hud.frage("%s (Stufe %d, Wertung %d) fordert dich heraus: %s, %s." % [s.n, s.st, s.w, "Zweikampf" if g == 1 else "Kampf %d gegen %d" % [g, g], "gleiche Stärke für beide" if mo == "fair" else "jeder wie ausgerüstet"], "Annehmen", "Ablehnen", func(ja: bool) -> void:
				sende(von, {"k": "A", "m": m, "ja": int(ja), "g": 0}); zusage = {"m": m, "von": von, "g": g, "mo": mo, "t": 24.0} if ja else {})
			return true
		"A":
			if not zahl(d.get("m")) or not zahl(d.get("ja")): return false
			if werbung.get("m", -1) != int(d.m) or not von in werbung.an or von in werbung.ja: return true
			if int(d.ja) == 1: werbung.ja.append(von)
			else: werbung.an.erase(von); S.sag(("%s ist gerade beschäftigt." if zahl(d.get("g")) and int(d.g) == 1 else "%s lehnt ab. Mit Würde.") % s.n)
			return true
		"S":
			if von == ich: return true
			if zusage.get("von", 0) != von or not zahl(d.get("m")) or int(d.m) != zusage.m: return true
			var t := Arena.geprueft(d, von, zusage.mo, zusage.g); var m: int = zusage.m; var mo: String = zusage.mo; zusage = {}; if t.is_empty(): return false
			_kampf_los(m, mo, t); return true
		"T":
			for f in ["m", "a", "b", "n", "f", "w"]: if not zahl(d.get(f)): return false
			if d.get("x") is not String or d.n < 0 or d.f < 0: return false
			if a and a.im_kampf() and a.kampf.id == int(d.m): a.treffer_an(von, d)
			return true
		"X":
			if not zahl(d.get("m")) or not zahl(d.get("e")): return false
			if a and a.im_kampf() and a.kampf.id == int(d.m): a.ko_an(von, int(d.e))
			return true
		"V":
			if not zahl(d.get("m")): return false
			if von == 1 and a and a.im_kampf() and a.kampf.id == int(d.m): a.beende(-1)
			return true
		"GE":
			var f := Gilde.geprueft(d.get("p")); if f.is_empty() or not f.m.has(s.id) or int(f.m[s.id].r) < 0: return false
			if von == ich or _zu_oft(von, "GE", 5.0): return true
			if Gilde.da() or S.d.get("duell", {}).get("ruhe", false): sende(von, {"k": "GN", "g": 1 if Gilde.da() else 0}); return true
			var ruf := func(ja: bool) -> void:
				if not ja or not Gilde.beitritt(f): sende(von, {"k": "GN", "g": 0})
			hud.frage("%s lädt dich in die Gilde ein: %s [%s], %d Mitglieder." % [s.n, f.n, f.k, f.m.size()], "Beitreten", "Ablehnen", ruf, f.w)
			return true
		"GN":
			if von != ich and geladen.has(s.id): geladen.erase(s.id); S.sag("%s ist schon vergeben." % s.n if zahl(d.get("g")) and int(d.g) == 1 else "%s möchte lieber frei bleiben." % s.n)
			return true
		"GA":
			var f := Gilde.geprueft(d.get("p")); if f.is_empty(): return false
			if von == ich or not Gilde.da(): return true
			if Gilde.abgleich(f, s.id, geladen.keys()): geladen.erase(s.id); geaendert.emit(); _gt = 1.0; wach()     # Neues weitergeben
			return true
	return false
func _figur_von(pid: int):
	var a = arena(); if a and a.im_kampf() and a.figuren.has(pid): return a.figuren[pid]
	return leute[pid].kf if leute.has(pid) else null

# ── Rufen, Fordern, Einladen ──
func rufe(i: int) -> void: sende(NetzDienst.ALLE, {"k": "R", "i": i}); _blase(h.held, RUFE[i])
func _blase(n: Node3D, t: String) -> void: h.ui.rufe = h.ui.rufe.filter(func(r): return r[0] != n); h.ui.rufe.append([n, t, 3.0])
func geste(i: int) -> void:
	# läuft über die Bewegung des Helden und kommt so von selbst bei den anderen an
	if h.held.st != "frei" or h.zustand != "spiel": return
	var g: Array = GESTEN[i]; h.held.st = "trink"; h.held.t = 0.9 - float(g[2]); h.held.tempo = 0.0; h.held.fig.in_zeit(g[1], minf(g[2], 1.5))
func kampfbereit() -> bool: return h != null and h.bereit and h.zustand in ["spiel", "menue"] and (h.kerker == null or (arena() != null and not arena().im_kampf())) and h.ruhig and S.d.hp > 1.0
func fordere(pids: Array, g: int, mo: String) -> String:
	if not offen(): return "Es ist keine Runde offen."
	if not werbung.is_empty(): return "Eine Herausforderung reicht erst einmal."
	if not kampfbereit(): return "Jetzt nicht. Erst in Ruhe durchatmen (keine Gegner, kein Dungeon)."
	if pids.is_empty(): return "Niemand da zum Kämpfen."
	werbung = {"m": randi() % 1000000 + 1, "g": g, "mo": mo, "an": pids.duplicate(), "ja": [], "t": 20.0}; for p in pids: sende(p, {"k": "F", "m": werbung.m, "g": g, "mo": mo})
	S.sag("Herausforderung verschickt", "auftrag"); return ""
func _werbung(dt: float) -> void:
	werbung.t -= dt; if werbung.t > 0.0 and werbung.ja.size() < werbung.an.size(): return
	var w := werbung; werbung = {}; if w.ja.is_empty() or not kampfbereit(): S.sag("Kein Kampf zustande gekommen."); return
	var g: int = w.g; var t := [_teiln(ich, 0)]; var z := [1, 0]; var ja: Array = w.ja; ja.sort_custom(func(a, b): return int(leute[a].s.gid == Gilde.g().get("id", "-")) > int(leute[b].s.gid == Gilde.g().get("id", "-")))
	for p in ja:
		# Gildenleute zuerst auf die eigene Seite, alle anderen gegenüber; mindestens ein Mensch steht drüben
		var s := 0 if g > 1 and leute[p].s.gid != "" and leute[p].s.gid == Gilde.g().get("id", "-") and z[0] < g and (p != ja[-1] or z[1] > 0) else 1
		if z[s] >= g: s = 1 - s
		if z[s] >= g: break
		z[s] += 1; t.append(_teiln(p, s))
	var npc: Array = Gilde.LEUTE.keys().filter(func(k): return Gilde.angeheuert(k)); var e := 20
	for s in 2:
		for i in g - z[s]:
			e += 1
			if s == 0 and not npc.is_empty(): var k: String = npc.pop_front(); t.append({"e": e, "o": ich, "s": s, "w": 1000, "n": Gilde.LEUTE[k].n, "k": Gilde.kuerzel(), "id": "", "ki": {"npc": k, "rolle": Gilde.LEUTE[k].rolle, "st": int(S.d.stufe), "guete": 0.5}})
			else: var r := (e * 3) % 5; t.append({"e": e, "o": ich, "s": s, "w": 1000, "n": Arena.RAENGE[r].n, "k": "", "id": "", "ki": Arena.schatten(r, int(S.d.stufe)).merged({"guete": 0.5}, true)})
	for x in t: if x.e <= 8 and x.e != ich: sende(x.e, {"k": "S", "m": w.m, "t": t})
	_kampf_los(w.m, w.mo, t)
func _teiln(p: int, s: int) -> Dictionary: var a := aussehen(p); return {"e": p, "o": p, "s": s, "w": a.w, "n": a.n, "k": a.k, "id": a.id}
func _kampf_los(m: int, mo: String, t: Array) -> void:
	hud.frage_weg(); if h.zustand == "menue": h.ui.zu()
	for x in t: if x.o != ich and x.e > 8: spuren.erase(x.e)
	if not kampfbereit(): sende(NetzDienst.ALLE_ECHO, {"k": "X", "m": m, "e": ich}); return
	for p in leute: _figur_weg(leute[p])
	var a := Arena.betrete(h); a.starte({"id": m, "mo": mo, "netz": true, "t": t})
func kampf_weg() -> void:
	for e in spuren.keys(): if e > 8: spuren.erase(e)
	_mit_t = 1.0; if not offen(): spuren.clear()
func gildeneinladung(pid: int) -> void:
	if not leute.has(pid) or not Gilde.da() or Gilde.rang() < 1: return
	if Gilde.mitglieder().size() >= Gilde.HOECHSTENS: S.sag("Die Halle ist voll."); return
	geladen[leute[pid].s.id] = 1; sende(pid, {"k": "GE", "p": Gilde.paket()}); S.sag("Einladung an %s verschickt" % leute[pid].s.n, "auftrag")
func gilde_neu() -> void: steck_neu(); _gt = 0.4; geaendert.emit()
func _gilde_raus() -> void: if Gilde.da(): for p in leute: if leute[p].s.get("gid", "") == Gilde.g().id: sende(p, {"k": "GA", "p": Gilde.paket()})

# ── Takt ──
func _process(dt: float) -> void:
	dt = minf(dt, 0.1); dienst.takt(dt); if h == null or not h.bereit: return
	var a = arena()
	if a and a.im_kampf() and a.kampf.netz: a.takt(minf(dt, 0.06))
	if not schuesse.is_empty() and h.zustand != "menue": _schuesse(minf(dt, 0.06))
	if begleiter and h.zustand == "spiel": begleiter.schritt(minf(dt, 0.06)); _mit(dt)
	elif _mit_t > 0.0: _mit_t -= dt; if _mit_t <= 0.0 and Gilde.duell().get("mit", "") != "": begleiter_ruf(Gilde.duell().mit)
	if offen(): _sitzung(dt, a)
	elif not sucht and not dienst.laeuft() and begleiter == null and schuesse.is_empty() and _mit_t <= 0.0 and not (a and a.im_kampf()): set_process(false)
func _sitzung(dt: float, a) -> void:
	if not werbung.is_empty(): _werbung(dt)
	if not zusage.is_empty(): zusage.t -= dt; if zusage.t <= 0.0: zusage = {}
	if _gt > 0.0: _gt -= dt; if _gt <= 0.0: _gilde_raus()
	if ist_wirt(): for p in leute.keys(): if leute[p].s.is_empty() and Time.get_ticks_msec() - leute[p].da > 8000: dienst.wirf_raus(p, NetzDienst.GRUND_STUMM); break
	_t -= dt; if _t <= 0.0 and not leute.is_empty() and h.zustand not in ["titel", "ende"]:
		_t = maxf(_t + TAKT, 0.0); var ort := 0 if h.kerker == null else 1 if a else 2; var nr: int = (int(a.kampf.id) % 250 + 1) if a and a.im_kampf() and a.kampf.netz else 0
		_lage(ich, ort, nr, h.held.position, h.held.yaw, h.held.fig, S.d.hp / S.max_hp())
		if nr > 0: for f in a.figuren.values(): if f.steuer == "ki": _lage(f.eid, 1, nr, f.position, f.yaw, f.fig, 0.0 if f.ko else f.hp / f.mhp)
	_mitspieler(dt, a)
func _lage(e: int, ort: int, nr: int, p: Vector3, yaw: float, f: Figur, hp: float) -> void:
	# Einmalige Bewegungen am Rücksprung der Abspielstelle erkennen
	var l: Array = _letzte.get_or_add(e, ["", 0.0, 0, Vector3.INF, 0.0]); var st: float = f.ap.current_animation_position if f.ap.is_playing() else l[1]; if f.akt != l[0] or (st < l[1] - 0.02 and not f.akt in Figur.SCHLEIFE): l[2] = (l[2] + 1) & 255
	var steht: bool = f.akt == l[0] and p.distance_squared_to(l[3]) < 0.0004; l[0] = f.akt; l[1] = st; l[3] = p; l[4] = l[4] + TAKT if steht else 0.0
	if l[4] > 0.6 and fmod(l[4], 0.6) >= TAKT: return             # wer steht, meldet sich nur noch gelegentlich
	var b := PackedByteArray(); b.resize(16); b[0] = LAGE; b[1] = e; b[2] = ort; b.encode_u16(3, Time.get_ticks_msec() & 0xffff); b.encode_s16(5, clampi(roundi(p.x * SCHRITT), -32000, 32000)); b.encode_s16(7, clampi(roundi(p.z * SCHRITT), -32000, 32000)); b.encode_u16(9, int(fposmod(yaw, TAU) / TAU * 65535.0)); b[11] = maxi(0, Kaempfer.ANI.find(f.akt)); b[12] = clampi(roundi(f.ap.speed_scale * 50.0), 0, 255); b[13] = l[2]; b[14] = clampi(ceili(hp * 255.0), 0, 255); b[15] = nr
	zaehl.raus += 1; dienst.sende(NetzDienst.ALLE, b, false)
func _mitspieler(dt: float, a) -> void:
	var ort := 0 if h.kerker == null else 1 if a else 2; var im_kampf: bool = a != null and a.im_kampf(); var gebaut := false
	for p in leute:
		var l: Dictionary = leute[p]; if l.s.is_empty() or not spuren.has(p): continue
		var s: Kaempfer.Spur = spuren[p]; var v := s.lage(); var d := Vector2(v.x - h.held.position.x, v.y - h.held.position.z).length(); var da: bool = s.ort == ort and ort < 2 and s.kampf == 0 and not im_kampf and d < (SICHT if l.kf == null else SICHT + 15.0) and h.zustand != "titel" and not s.l.is_empty()
		if l.kf and (not da or not is_instance_valid(l.kf)): _figur_weg(l)
		elif da and l.kf == null and not gebaut: gebaut = true; var o: Dictionary = l.s.duplicate(); o.merge({"steuer": "netz", "e": p, "o": p, "s": 0}); l.kf = Kaempfer.new(h, o, Vector3(v.x, 0, v.y)); l.kf.spur = s; h.add_child(l.kf); h.fx("schatten", l.kf.position + Vector3(0, 1, 0))
		if l.kf: l.kf.schritt(dt)
func _figur_weg(l: Dictionary) -> void:
	if l.kf != null and is_instance_valid(l.kf): l.kf.queue_free()
	l.kf = null
# Für Haupt._suche_aktion: ein Mitspieler in Griffweite
func aktion(p: Vector3):
	if not offen(): return null
	for i in leute: var k = leute[i].kf; if k and k.position.distance_to(p) < 2.8: return {"art": "spieler", "pid": i, "txt": leute[i].s.n}
	return null

# ── Geschosse der Kämpfer (die des Helden bleiben Sache von Haupt) ──
func schuss(von: Kaempfer, ziel, n: float, f: float, warte: float) -> void:
	if schuesse.size() > 16: return
	var c := Color(0.75, 0.3, 1) if von.seite == 1 or von.arena == null else Color(0.35, 0.65, 1); var l: Node3D = h.u.leuchtpunkt(c, 1.1); h.add_child(l); l.position = von.position + Vector3(sin(von.yaw) * 0.7, 1.35, cos(von.yaw) * 0.7); l.visible = warte <= 0.0
	schuesse.append({"n": l, "w": warte, "t": 0.0, "von": von, "z": ziel, "d": n, "f": f, "v": Vector3(sin(von.yaw), 0, cos(von.yaw)) * 15.0, "br": von.rolle == "hexer"}); wach()
func _schuesse(dt: float) -> void:
	for g in schuesse.duplicate():
		var aus: bool = not is_instance_valid(g.von) or not is_instance_valid(g.n)
		if not aus and g.w > 0.0: g.w -= dt; g.n.position = g.von.position + Vector3(sin(g.von.yaw) * 0.7, 1.35, cos(g.von.yaw) * 0.7); g.v = Vector3(sin(g.von.yaw), 0, cos(g.von.yaw)) * 17.0; g.n.visible = g.w <= 0.0; continue
		if not aus:
			g.t += dt; var n: Node3D = g.n
			if g.z != null and is_instance_valid(g.z) and g.t < 0.7: var r: Vector3 = g.z.position + Vector3(0, 1.1, 0) - n.position; g.v = g.v.lerp(r.normalized() * 15.0, minf(1.0, dt * 2.2))
			n.position += g.v * dt; aus = g.t > 2.0 or n.position.y < W.H(n.position.x, n.position.z) + 0.05 or (W.kerker != null and W.kerker.wand(n.position))
			if W.kerker is Arena: for s in Arena.SAEULE: if Vector2(n.position.x - Arena.M.x - s.x, n.position.z - Arena.M.z - s.y).length() < 0.6: aus = true
			var a = g.von.arena
			for q in (a.gegner(g.von.seite) if a and a.im_kampf() else feinde_nah(n.position, 3.0) if g.von.steuer == "begleiter" else []):
				if aus: break
				var rq: float = q.rad if "rad" in q else 0.4; if Vector2(q.position.x - n.position.x, q.position.z - n.position.z).length() < rq + 0.45 and n.position.y < q.position.y + (q.hoch if "hoch" in q else 1.9): aus = true; if g.d > 0.0: trifft(g.von, q, g.d, g.f, 0.0, "brand" if g.br and randf() < 0.35 else "")
		if aus:
			if is_instance_valid(g.n): h.fx("schatten", g.n.position); g.n.queue_free()
			schuesse.erase(g)
func trifft(von: Kaempfer, ziel, n: float, f: float, w: float, art: String) -> void:
	if von.arena: von.arena.schlag(von, ziel, n, f, w, art)
	elif ziel is Wesen:
		ziel.treffer(n, von.position, true, minf(w, 0.4)); if ziel.lebt() and ziel.st == "jagd" and ziel.opfer == null and randf() < 0.35: ziel.opfer = von

# ── Begleiter: ein angeworbenes Gildenmitglied zieht mit ──
func begleiter_ruf(k: String) -> void:
	begleiter_weg(true); if h == null or not Gilde.angeheuert(k): Gilde.duell().erase("mit"); return
	Gilde.duell()["mit"] = k; if arena() and arena().im_kampf(): _mit_t = 2.0; wach(); return
	var l: Dictionary = Gilde.LEUTE[k]; var st := int(S.d.stufe); var hp: Vector3 = h.held.position; var p := hp + Vector3(1.6, 0, 1.2); begleiter = Kaempfer.new(h, {"steuer": "begleiter", "npc": k, "n": l.n, "k": Gilde.kuerzel(), "s": 0, "st": st, "rolle": l.rolle, "guete": 0.4}, p if W.kerker else h._platz(p)); begleiter.kkraft *= 0.45; h.add_child(begleiter); wach()
func begleiter_weg(kurz := false) -> void:
	if begleiter and is_instance_valid(begleiter): begleiter.queue_free()
	begleiter = null; if not kurz: Gilde.duell().erase("mit")
func _mit(dt: float) -> void:
	var b := begleiter
	_mit_t = _mit_t + dt if b.ko else 0.0
	if _mit_t > 20.0: _mit_t = 0.0; b.auf(); h.ui.ruf(b, "Ich habe nur kurz den Boden geprüft.")
	if not b.ko and b._z == null: b.hp = minf(b.mhp, b.hp + b.mhp * 0.05 * dt)
	b.visible = b.position.distance_squared_to(h.held.position) < 3600.0
func feinde_nah(p: Vector3, r: float) -> Array: return h.wesen.filter(func(w): return w is Wesen and not w is Kaempfer and w.lebt() and not w.a.has("tier") and w.position.distance_to(p) < r)
func ziel_fuer(b: Kaempfer):
	var z = null; var bd := 13.0
	for w in feinde_nah(b.position, 16.0): if w.st in ["jagd", "angriff", "wurf", "getroffen"]: var d: float = w.position.distance_to(b.position); if d < bd and w.position.distance_to(h.held.position) < 18.0: bd = d; z = w
	return z
