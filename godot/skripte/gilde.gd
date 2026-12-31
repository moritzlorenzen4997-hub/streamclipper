class_name Gilde
# Gilden: Daten und Regeln, vom Transport getrennt. Alles liegt in S.d.gilde (leer = keine Gilde), Persönliches in S.d.duell.
# Beiträge zählt jedes Mitglied nur für sich (sie wachsen nur), deshalb gehen beim Abgleich zweier Geräte nie Einzahlungen verloren.
# Rang und Stammdaten tragen einen Versionszähler: die höhere Zahl gewinnt, bei Gleichstand der niedrigere Rang, und nur wer es darf.
const RANG := ["Mitglied", "Offizier", "Meister"]
const KOSTEN := 200
const AB := 5
const HOECHSTENS := 24
const MAXSTUFE := 10
const FORM := ["Schild", "Rund", "Wimpel", "Raute", "Banner"]
const ZEICHEN := ["Schwert", "Eiche", "Biene", "Flamme", "Auge", "Turm", "Stern", "Krone", "Mond", "Huhn"]
const FARBE := [Color(0.62, 0.10, 0.10), Color(0.12, 0.22, 0.52), Color(0.13, 0.38, 0.18), Color(0.80, 0.60, 0.16), Color(0.38, 0.14, 0.50), Color(0.10, 0.09, 0.12), Color(0.86, 0.82, 0.72), Color(0.72, 0.34, 0.10), Color(0.12, 0.44, 0.46), Color(0.42, 0.28, 0.17), Color(0.66, 0.68, 0.72), Color(0.78, 0.42, 0.52)]
const FARBNAME := ["Blutrot", "Königsblau", "Tannengrün", "Altgold", "Schattenlila", "Rußschwarz", "Pergament", "Rost", "Moorgrün", "Erdbraun", "Silber", "Mina-Rosa"]
# Anwerbbare Leute: Rolle bestimmt die Kampfweise (kaempfer.gd)
const LEUTE := {
	"gerda": {"n": "Gerda Dreifinger", "m": "f_3", "rolle": "axt", "wf": "w_axt", "preis": 120, "i": "Holzfällerin. Zählt ihre Siege an den Fingern ab und kommt darum nie weit.", "s": ["Drei Wölfe! Mehr kann ich nicht zählen.", "Hab wen umgehauen. War ein Baum.", "Die Axt ist wieder da. Fragt nicht, wo sie steckte."]},
	"bodo": {"n": "Bodo der Beinahe", "m": "m_bauer6", "rolle": "klinge", "wf": "w_schwert", "preis": 140, "i": "Hätte fast einen Drachen erschlagen. Und fast die Miete bezahlt.", "s": ["Fast einen Schatz gefunden. Hier ist fast das ganze Gold.", "Beinahe pünktlich gewesen.", "Es war knapp. Für mich."]},
	"ottilie": {"n": "Ottilie Nachtlicht", "m": "f_8", "rolle": "hexer", "wf": "w_stab", "preis": 220, "i": "Zaubert seit sechzig Jahren. Die Augenbrauen sind aufgemalt.", "s": ["Es hat gebrannt. Es sollte brennen. Glaube ich.", "Habe einen Frosch zurückverwandelt. Er wollte nicht.", "Wer hat meinen Tee mit dem Trank vertauscht? Ich frage für den Hund."]},
	"wendel": {"n": "Wendel Weitblick", "m": "m_alter", "rolle": "schuetze", "wf": "w_bogen", "preis": 180, "i": "Trifft auf hundert Schritt eine Mücke. Sucht seit gestern seine Brille.", "s": ["Volltreffer. Auf was, klären wir noch.", "Der Hut war im Weg. Entschuldigung an den Hut.", "Zwölf Pfeile verschossen, dreizehn gefunden."]},
	"kunibert": {"n": "Bruder Kunibert", "m": "m_priester", "rolle": "heiler", "wf": "w_keule", "preis": 200, "i": "Heilt Wunden, spendet Trost und nimmt die Kollekte sehr ernst.", "s": ["Habe für euch gebetet. Und für die Kasse. Vor allem für die Kasse.", "Ein Wunder! Jemand hat gespendet.", "Die Beichte des Barons war lehrreich und ergiebig."]}}
const PUNKTE := {"jagd": 1, "boss": 15, "truhe": 4, "kerker": 40, "aushang": 10, "arena": 12, "ort": 5, "gold": 0}
# Wochenaufträge: Art -> [Text, kleinste, größte Menge, Lohn je Stück Gold]
const WOCHE := {"jagd": ["Besiegt %d Gegner", 25, 45, 3], "gauner": ["Vertreibt %d Gauner", 8, 14, 9], "wolf": ["Haltet %d Wölfe im Zaum", 8, 14, 9], "skelett": ["Legt %d Skelette wieder hin", 8, 14, 9], "truhe": ["Öffnet %d Truhen", 4, 8, 16], "aushang": ["Erledigt %d Aushänge", 3, 6, 24], "arena": ["Gewinnt %d Kämpfe in der Arena", 3, 6, 26], "gold": ["Zahlt %d Gold in die Kasse", 120, 260, 0], "kerker": ["Bezwingt %d Dungeon", 1, 1, 130]}

# ── Persönliches ──
static func duell() -> Dictionary:
	var d: Dictionary = S.d.get_or_add("duell", {})
	if not d.has("id"): d.merge({"id": "%08x%04x" % [randi(), randi() % 65536], "s": 0, "n": 0, "w": 1000, "rang": 0, "as": 0, "an": 0, "liste": {}, "austritt": {}})
	return d
static func ich() -> String: return duell().id
static func da() -> bool: return S.d.get("gilde", {}).has("id")
static func g() -> Dictionary: return S.d.gilde
static func kuerzel() -> String: return g().k if da() else ""
static func mein() -> Dictionary: return g().m.get(ich(), {}) if da() else {}
static func rang() -> int: return int(mein().get("r", -1))
static func npc(mid: String) -> String: return mid.get_slice("-", 1) if mid.begins_with("n-") else ""
static func mitglieder() -> Array:
	var o := []
	if da(): for k in g().m: if int(g().m[k].r) >= 0: o.append(k)
	o.sort_custom(func(a, b): var x: Dictionary = g().m[a]; var y: Dictionary = g().m[b]; return int(x.r) > int(y.r) if int(x.r) != int(y.r) else int(x.tat) > int(y.tat) if int(x.tat) != int(y.tat) else a < b); return o
static func menschen() -> Array: return mitglieder().filter(func(k): return npc(k) == "")

# ── Gründen und Verwalten; Rückgabe "" = geklappt ──
static func kuerzel_rein(t: String) -> String:
	var o := ""
	for c in t.to_upper(): if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c in "ÄÖÜ": o += c
	return o.left(4)
static func gruendbar(n: String, k: String) -> String:
	if da(): return "Du bist schon in einer Gilde. Zwei Wappen, ein Umhang: Das geht modisch nicht."
	if int(S.d.stufe) < AB: return "Eine Gilde gründet man ab Stufe %d. Du bist Stufe %d." % [AB, S.d.stufe]
	if int(S.d.gold) < KOSTEN: return "Die Urkunde kostet %d Gold. Der Schreiber nimmt keine Schuldscheine." % KOSTEN
	if Netz.saeubere(n, 24).length() < 3: return "Der Name braucht mindestens drei Zeichen."
	if kuerzel_rein(k).length() < 2: return "Das Kürzel braucht zwei bis vier Buchstaben."
	return ""
static func gruende(n: String, k: String, w: Array) -> String:
	var f := gruendbar(n, k); if f != "": return f
	S.gold(-KOSTEN); S.d.gilde = {"id": "%08x%08x" % [randi(), int(Time.get_unix_time_from_system()) & 0xffffffff], "n": Netz.saeubere(n, 24), "k": kuerzel_rein(k), "w": wappen_rein(w), "sv": 1, "m": {}, "tag": int(S.d.tag)}
	g().m[ich()] = _eintrag(2); S.sag("Gilde gegründet: %s" % g().n, "gross"); Ton.spiel("level"); _fertig(); return ""
static func _eintrag(r: int, n := "") -> Dictionary: return {"n": n if n != "" else Netz.mein_name(), "r": r, "v": 1, "st": int(S.d.stufe), "ein": 0, "aus": 0, "tat": 0, "kw": woche(), "a": [0, 0, 0]}
static func _fertig() -> void: S.geaendert.emit(); S.speichern(); Netz.gilde_neu()
static func aendere(n: String, w: Array) -> String:
	if rang() < 2: return "Nur der Meister ändert Name und Wappen."
	if Netz.saeubere(n, 24).length() < 3: return "Der Name braucht mindestens drei Zeichen."
	g().n = Netz.saeubere(n, 24); g().w = wappen_rein(w); g().sv = int(g().sv) + 1; _fertig(); return ""
static func austreten() -> void:
	if not da(): return
	var a: Array = menschen().filter(func(k): return k != ich())
	if a.size():
		if rang() == 2: var e: Dictionary = g().m[a[0]]; e.r = 2; e.v = int(e.v) + 1     # der ranghöchste Verbliebene erbt
		var m := mein(); m.r = -1; m.v = int(m.v) + 1; Netz.gilde_neu()
		var l: Dictionary = duell().get_or_add("austritt", {}); l[g().id] = paket(); while l.size() > 4: l.erase(l.keys()[0])
	Netz.begleiter_weg(); S.sag("Du hast %s verlassen." % g().n); S.d.gilde = {}; S.geaendert.emit(); S.speichern(); Netz.steck_neu()
static func darf_raus(k: String) -> bool: return k != ich() and rang() > int(g().m.get(k, {"r": 9}).r) and rang() > 0
static func ausschliessen(k: String) -> void:
	if not darf_raus(k): return
	var e: Dictionary = g().m[k]; e.r = -1; e.v = int(e.v) + 1; if npc(k) == duell().get("mit", "-"): Netz.begleiter_weg()
	S.sag("%s gehört nicht mehr dazu." % e.n); _fertig()
static func befoerdern(k: String, r: int) -> void:
	if rang() < 2 or k == ich() or npc(k) != "" or not g().m.has(k): return
	var e: Dictionary = g().m[k]; e.r = clampi(r, 0, 2); e.v = int(e.v) + 1
	if r == 2: var m := mein(); m.r = 1; m.v = int(m.v) + 1
	_fertig()

# ── Kasse, Stufe, Boni ──
static func kasse() -> int:
	var s := 0
	if da(): for e in g().m.values(): s += int(e.ein) - int(e.aus)
	return maxi(0, s)
static func einzahlen(n: int) -> bool:
	n = mini(n, int(S.d.gold)); if n <= 0 or not da(): return false
	S.gold(-n); var m := mein(); m.ein = int(m.ein) + n; m.tat = int(m.tat) + n / 10; _woche_plus(m, "gold", n); _fertig(); return true
static func auszahlen(n: int) -> bool:
	n = mini(n, kasse()); if n <= 0 or rang() < 1: return false
	var m := mein(); m.aus = int(m.aus) + n; S.gold(n); _fertig(); return true
static func punkte() -> int:
	var s := 0
	if da(): for e in g().m.values(): s += int(e.tat)
	return s
static func ab_punkte(st: int) -> int: return roundi(70.0 * pow(st - 1, 1.6))
static func stufe() -> int:
	var p := punkte(); var s := 1
	while s < MAXSTUFE and p >= ab_punkte(s + 1): s += 1
	return s
# kleine Vorteile je Gildenstufe: gold, xp (Anteil obendrauf), preis (Nachlass)
static func bonus(k: String) -> float: return 0.0 if not da() else float({"gold": 0.02, "xp": 0.02, "preis": 0.01}.get(k, 0.0)) * (stufe() - 1)
static func bonustext() -> String: return "Mehr Gold und Erfahrung: +%d %%, Preise: -%d %%" % [roundi(bonus("gold") * 100), roundi(bonus("preis") * 100)] if stufe() > 1 else "Ab Gildenstufe 2 gibt es kleine Vorteile bei Gold, Erfahrung und Preisen."

# ── Anwerbbare Mitglieder ──
static func npc_id(k: String) -> String: return "n-" + k + "-" + ich().left(6)
static func angeheuert(k: String) -> bool: return da() and int(g().m.get(npc_id(k), {"r": -1}).r) >= 0
static func anheuern(k: String) -> String:
	var l: Dictionary = LEUTE[k]; if rang() < 1: return "Nur Meister und Offiziere werben an."
	if mitglieder().size() >= HOECHSTENS: return "Die Halle ist voll."
	if kasse() + int(S.d.gold) < int(l.preis): return "Dafür reichen Kasse und Beutel nicht."
	var aus := mini(kasse(), int(l.preis)); var m := mein(); m.aus = int(m.aus) + aus; if aus < int(l.preis): S.gold(aus - int(l.preis))
	var id := npc_id(k); if g().m.has(id): g().m[id].r = 0; g().m[id].v = int(g().m[id].v) + 1
	else: g().m[id] = _eintrag(0, l.n)
	S.sag("%s ist dabei." % l.n, "gross"); Ton.spiel("quest"); _fertig(); return ""

# ── Taten und Wochenaufträge ──
static func woche() -> int: return int((Time.get_unix_time_from_system() - 345600.0) / 604800.0)       # Montag bis Sonntag
static func auftraege(kw := -1) -> Array:
	if kw < 0: kw = woche()
	var r := RandomNumberGenerator.new(); r.seed = kw * 7919 + 17; var k := WOCHE.keys(); var o := []
	for i in 3:
		var a: String = k.pop_at(r.randi() % k.size()); var w: Array = WOCHE[a]; var n := r.randi_range(w[1], w[2]); if a == "gold": n = n / 10 * 10
		o.append({"art": a, "need": n, "t": w[0] % n, "gold": 30 if a == "gold" else roundi(n * int(w[3]) * 0.55)})
	return o
static func zaehler(i: int) -> int:
	var s := 0
	for e in g().m.values(): if int(e.get("kw", 0)) == woche(): s += int(e.a[i])
	return s
static func _woche_plus(e: Dictionary, art: String, n: int) -> void:
	if int(e.get("kw", 0)) != woche(): e["kw"] = woche(); e["a"] = [0, 0, 0]
	var l := auftraege()
	for i in 3: if l[i].art == art: e.a[i] = mini(int(e.a[i]) + n, int(l[i].need))
# art aus PUNKTE; was = Gegnerart
static func tat(art: String, n := 1, was := "") -> void:
	if not da() or n <= 0: return
	var m := mein(); if m.is_empty(): return
	var vor := stufe(); var offen := []; for i in 3: offen.append(zaehler(i) >= int(auftraege()[i].need))
	m.tat = int(m.tat) + int(PUNKTE.get(art, 1)) * n; m.st = int(S.d.stufe); _woche_plus(m, "jagd" if art == "boss" else art, n); if was != "": _woche_plus(m, was, n)
	var l := auftraege()
	for i in 3: if not offen[i] and zaehler(i) >= int(l[i].need): S.sag("Gildenauftrag erfüllt: %s" % l[i].t, "auftrag"); Ton.spiel("quest")
	if stufe() > vor: S.sag("Gildenstufe %d" % stufe(), "gross"); Ton.spiel("level")
static func lohn_da(i: int) -> bool: return zaehler(i) >= int(auftraege()[i].need) and not "%d_%d" % [woche(), i] in duell().get("lohn", [])
static func lohn(i: int) -> void:
	if not lohn_da(i): return
	var a: Dictionary = auftraege()[i]; var l: Array = duell().get_or_add("lohn", []); l.append("%d_%d" % [woche(), i]); while l.size() > 9: l.pop_front()
	mein().tat = int(mein().tat) + 25; S.gold(a.gold); S.erfahrung(40); _fertig()
# Vergleicht Zähler des Spielstands, damit Truhen, Dungeons und Aushänge ohne Eingriff in andere Dateien zählen
static var _z := {}
static var _zd: Dictionary
static func pruefe() -> void:
	var d := S.d; var z := {"truhe": d.truhen.size(), "kerker": d.kerker.size(), "aushang": d.get("fertig", []).size(), "ort": d.orte.size()}
	if not is_same(d, _zd): _zd = d; _z = z; return
	var alt := _z; _z = z; if not da(): return
	for k in z: var n: int = z[k] - int(alt.get(k, 0)); if n > 0 and n < 4: tat(k, n)
	if int(d.tag) != int(g().get("tag", 0)): _tagwerk()
static func _tagwerk() -> void:
	# angeworbene Mitglieder tun jeden Spieltag auch etwas. Sagen sie.
	var n := clampi(int(S.d.tag) - int(g().get("tag", 0)), 0, 3); g()["tag"] = int(S.d.tag); if n == 0: return
	var l: Array = LEUTE.keys().filter(func(k): return angeheuert(k)); if l.is_empty(): return
	for k in l:
		var e: Dictionary = g().m[npc_id(k)]; e.tat = int(e.tat) + n * randi_range(2, 5); e.ein = int(e.ein) + n * randi_range(2, 7); e.st = int(S.d.stufe)
		for a in auftraege(): if a.art != "kerker" and randf() < 0.55: _woche_plus(e, a.art, n * maxi(1, int(a.need) / 20))
	var w: Dictionary = LEUTE[l.pick_random()]; S.sag("%s: »%s«" % [w.n, w.s.pick_random()])

# ── Abgleich zwischen Geräten ──
static func paket() -> Dictionary:
	var o := g().duplicate(true); o.erase("tag"); return o
static func wappen_rein(w) -> Array:
	var o := [0, 0, 0, 3]; if w is Array and w.size() == 4: var m := [FORM.size(), ZEICHEN.size(), FARBE.size(), FARBE.size()]; for i in 4: if Netz.zahl(w[i]): o[i] = clampi(int(w[i]), 0, m[i] - 1)
	return o
static func _hex(x, l: int) -> bool:
	if x is not String or x.length() != l: return false
	for c in x: if not c in "0123456789abcdef": return false
	return true
static func _mid(x) -> bool:
	if x is not String: return false
	return _hex(x, 12) or (x.begins_with("n-") and x.count("-") == 2 and LEUTE.has(x.get_slice("-", 1)) and _hex(x.get_slice("-", 2), 6))
# Fremde Daten in eine geprüfte Kopie übertragen; {} = unbrauchbar. Nichts Unbekanntes wird übernommen.
static func geprueft(x) -> Dictionary:
	if x is not Dictionary or not _hex(x.get("id"), 16) or x.get("m") is not Dictionary or x.get("n") is not String or x.get("k") is not String or not Netz.zahl(x.get("sv")): return {}
	var n := Netz.saeubere(x.n, 24); var k := kuerzel_rein(x.k); if n.length() < 3 or k.length() < 2 or x.m.is_empty() or x.m.size() > HOECHSTENS * 3: return {}
	var o := {"id": x.id, "n": n, "k": k, "w": wappen_rein(x.get("w")), "sv": clampi(int(x.sv), 1, 1000000), "m": {}}; var meister := 0
	for mid in x.m:
		var e = x.m[mid]; if not _mid(mid) or e is not Dictionary: return {}
		for f in ["r", "v", "st", "ein", "aus", "tat", "kw"]: if not Netz.zahl(e.get(f)): return {}
		var a := [0, 0, 0]; if e.get("a") is Array and e.a.size() == 3: for i in 3: if Netz.zahl(e.a[i]): a[i] = clampi(int(e.a[i]), 0, 1000)
		var nm: String = LEUTE[npc(mid)].n if npc(mid) != "" else Netz.saeubere(str(e.get("n", "")), 16)
		o.m[mid] = {"n": nm if nm != "" else "Wanderer", "r": clampi(int(e.r), -1, 2 if npc(mid) == "" else 0), "v": clampi(int(e.v), 1, 1000000), "st": clampi(int(e.st), 1, Rpg.MAXSTUFE), "ein": clampi(int(e.ein), 0, 100000000), "aus": clampi(int(e.aus), 0, 100000000), "tat": clampi(int(e.tat), 0, 10000000), "kw": clampi(int(e.kw), 0, woche() + 1), "a": a}
		if int(o.m[mid].r) == 2: meister += 1
	return o if meister <= 2 else {}
# f: geprüftes Paket, von: Kennung des Absenders. eingeladen: Kennungen, denen ich gerade einen Platz angeboten habe
static func abgleich(f: Dictionary, von: String, eingeladen: Array = []) -> bool:
	if not da() or f.is_empty() or f.id != g().id or not f.m.has(von): return false
	var m: Dictionary = g().m; var autor := int(m[von].r) if m.has(von) else -1
	if autor < 0 and not von in eingeladen: return false
	var neu := false; var alt := JSON.stringify(g())
	if autor == 2 and int(f.sv) > int(g().sv): for k in ["n", "k", "w", "sv"]: g()[k] = f[k]
	for mid in f.m:
		var e: Dictionary = f.m[mid]
		if not m.has(mid):
			if int(e.r) >= 0 and mitglieder().size() >= HOECHSTENS: continue
			if m.size() >= HOECHSTENS * 3: continue
			m[mid] = e.duplicate(true); if autor < 2: m[mid].r = mini(int(e.r), 0)
			if int(m[mid].r) >= 0: S.sag("%s ist jetzt in der Gilde." % e.n, "auftrag")
			continue
		var a: Dictionary = m[mid]; var selbst: bool = mid == ich() or mid.ends_with("-" + ich().left(6))
		if int(e.v) > int(a.v) or (int(e.v) == int(a.v) and int(e.r) < int(a.r)):
			var er := int(e.r); var ar := int(a.r); var gut: bool = er == ar or autor == 2 or (mid == von and er == -1) or (autor == 1 and ar == 0 and er == -1) or (mid == von and ar < 0 and er == 0 and von in eingeladen)
			if gut: a.r = er; a.v = int(e.v)
		if selbst: continue                      # eigene Beiträge kennt nur das eigene Gerät
		if mid == von: a.n = e.n; a.st = e.st
		for k in ["ein", "aus", "tat"]: a[k] = maxi(int(a[k]), int(e[k]))
		if int(e.kw) > int(a.kw): a.kw = e.kw; a.a = e.a.duplicate()
		elif int(e.kw) == int(a.kw): for i in 3: a.a[i] = maxi(int(a.a[i]), int(e.a[i]))
	neu = JSON.stringify(g()) != alt
	if rang() < 0: S.sag("Du gehörst nicht mehr zu %s." % g().n, "boese"); Netz.begleiter_weg(); S.d.gilde = {}; Netz.steck_neu()
	if neu: S.geaendert.emit(); S.speichern()
	return neu
# Beitritt nach einer Einladung
static func beitritt(f: Dictionary) -> bool:
	if da() or f.is_empty(): return false
	var a: Dictionary = f.m.get(ich(), {}); var platz: int = f.m.values().filter(func(e): return int(e.r) >= 0).size(); if platz >= HOECHSTENS: return false
	S.d.gilde = f.duplicate(true); g()["tag"] = int(S.d.tag); var e := _eintrag(0); if not a.is_empty(): e.merge({"ein": a.ein, "aus": a.aus, "tat": a.tat, "v": int(a.v) + 1}, true)
	g().m[ich()] = e; duell().get_or_add("austritt", {}).erase(f.id); S.sag("Willkommen bei %s" % f.n, "gross"); Ton.spiel("level"); _fertig(); return true

# ── Wertung ──
static func wertung(gegner: int, sieg: bool) -> int:
	var d := duell(); var e := 1.0 / (1.0 + pow(10.0, (gegner - int(d.w)) / 400.0)); var p := roundi(32.0 * ((1.0 if sieg else 0.0) - e)); d.w = clampi(int(d.w) + p, 100, 3000); return p
static func merke(id: String, n: String, k: String, w: int) -> void:
	var l: Dictionary = duell().get_or_add("liste", {}); l.erase(id); l[id] = {"n": n, "k": k, "w": w}; while l.size() > 14: l.erase(l.keys()[0])
static func rangliste() -> Array:
	var o := [{"n": Netz.mein_name(), "k": kuerzel(), "w": int(duell().w), "ich": 1}]
	for e in duell().get("liste", {}).values(): o.append({"n": e.n, "k": e.k, "w": int(e.w)})
	for i in Arena.RAENGE.size(): o.append({"n": Arena.RAENGE[i].n, "k": "", "w": 820 + i * 110, "schatten": 1})
	o.sort_custom(func(a, b): return a.w > b.w); return o

# ── Wappen: Vielecke in [-1, 1], y nach unten; für Menü, Banner und Schilder ──
static func umriss(f: int) -> PackedVector2Array:
	var o := PackedVector2Array()
	match f:
		0: o = PackedVector2Array([Vector2(-0.82, -0.95), Vector2(0.82, -0.95), Vector2(0.82, 0.1), Vector2(0.68, 0.45), Vector2(0.4, 0.75), Vector2(0, 1), Vector2(-0.4, 0.75), Vector2(-0.68, 0.45), Vector2(-0.82, 0.1)])
		1: for i in 24: o.append(Vector2.from_angle(i / 24.0 * TAU) * 0.96)
		2: o = PackedVector2Array([Vector2(-0.8, -0.95), Vector2(0.8, -0.95), Vector2(0.8, 0.4), Vector2(0, 1), Vector2(-0.8, 0.4)])
		3: o = PackedVector2Array([Vector2(0, -1), Vector2(0.92, 0), Vector2(0, 1), Vector2(-0.92, 0)])
		_: o = PackedVector2Array([Vector2(-0.78, -0.95), Vector2(0.78, -0.95), Vector2(0.78, 0.95), Vector2(0, 0.55), Vector2(-0.78, 0.95)])
	return o
static func _kreis(m: Vector2, r: Vector2, n := 14) -> PackedVector2Array:
	var o := PackedVector2Array(); for i in n: o.append(m + Vector2.from_angle(i / float(n) * TAU) * r)
	return o
static func _p(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array(); for i in range(0, a.size(), 2): o.append(Vector2(a[i], a[i + 1]))
	return o
# -> [[Vieleck, Farbe], ...]
static func wappen(w: Array) -> Array:
	w = wappen_rein(w); var a: Color = FARBE[w[2]]; var b: Color = FARBE[w[3]]; var u := umriss(w[0]); var o := [[u, b.darkened(0.25)]]; var q := PackedVector2Array(); for p in u: q.append(p * 0.88)
	o.append([q, a]); var h := PackedVector2Array(); for p in q: h.append(Vector2(minf(p.x, 0.0), p.y))
	o.append([_rein(h), a.lightened(0.07)]); var z := []
	match int(w[1]):
		0: z = [_p([-0.09, 0.2, -0.09, -0.62, 0, -0.76, 0.09, -0.62, 0.09, 0.2]), _p([-0.34, 0.2, 0.34, 0.2, 0.34, 0.32, -0.34, 0.32]), _p([-0.06, 0.32, 0.06, 0.32, 0.06, 0.6, -0.06, 0.6]), _kreis(Vector2(0, 0.63), Vector2(0.1, 0.1), 10)]
		1: z = [_p([-0.1, 0.05, 0.1, 0.05, 0.13, 0.5, 0.3, 0.64, -0.3, 0.64, -0.13, 0.5]), _kreis(Vector2(0, -0.42), Vector2(0.3, 0.27)), _kreis(Vector2(-0.29, -0.12), Vector2(0.27, 0.25)), _kreis(Vector2(0.29, -0.12), Vector2(0.27, 0.25)), _kreis(Vector2(0, -0.1), Vector2(0.24, 0.22))]
		2: z = [_kreis(Vector2(-0.33, -0.2), Vector2(0.26, 0.17)), _kreis(Vector2(0.33, -0.2), Vector2(0.26, 0.17)), _kreis(Vector2(0, -0.44), Vector2(0.14, 0.13)), _p([-0.19, -0.3, 0.19, -0.3, 0.22, -0.14, -0.22, -0.14]), _p([-0.24, -0.04, 0.24, -0.04, 0.23, 0.13, -0.23, 0.13]), _p([-0.2, 0.23, 0.2, 0.23, 0.0, 0.6])]
		3: z = [_p([0.02, -0.75, 0.2, -0.42, 0.16, -0.2, 0.34, -0.36, 0.44, 0.02, 0.4, 0.34, 0.2, 0.58, -0.2, 0.58, -0.4, 0.34, -0.44, 0.0, -0.3, -0.26, -0.18, -0.1, -0.16, -0.42])]
		4: z = [_p([-0.62, 0, -0.34, -0.24, 0, -0.34, 0.34, -0.24, 0.62, 0, 0.34, 0.24, 0, 0.34, -0.34, 0.24])]
		5: z = [_p([-0.36, 0.6, -0.28, -0.24, -0.4, -0.24, -0.4, -0.62, -0.22, -0.62, -0.22, -0.46, -0.09, -0.46, -0.09, -0.62, 0.09, -0.62, 0.09, -0.46, 0.22, -0.46, 0.22, -0.62, 0.4, -0.62, 0.4, -0.24, 0.28, -0.24, 0.36, 0.6, 0.12, 0.6, 0.12, 0.3, 0, 0.2, -0.12, 0.3, -0.12, 0.6])]
		6: var s := PackedVector2Array(); for i in 10: s.append(Vector2.from_angle(i / 10.0 * TAU - PI / 2) * (0.66 if i % 2 == 0 else 0.27)); z = [s]
		7: z = [_p([-0.56, 0.36, -0.6, -0.3, -0.3, 0.0, 0, -0.5, 0.3, 0.0, 0.6, -0.3, 0.56, 0.36]), _p([-0.56, 0.42, 0.56, 0.42, 0.56, 0.54, -0.56, 0.54])]
		8:
			var s := PackedVector2Array(); for i in 15: s.append(Vector2(0.08, 0) + Vector2.from_angle(lerpf(0.9, TAU - 0.9, i / 14.0)) * 0.6)
			for i in 11: s.append(Vector2(0.3, 0) + Vector2.from_angle(lerpf(TAU - 1.33, 1.33, i / 10.0)) * 0.48)
			z = [s]
		_: z = [_p([-0.5, -0.12, -0.28, -0.02, -0.08, 0.02, 0.1, -0.12, 0.16, -0.44, 0.3, -0.52, 0.44, -0.42, 0.6, -0.34, 0.44, -0.28, 0.42, 0.0, 0.34, 0.26, 0.1, 0.42, -0.16, 0.4, -0.38, 0.2]), _p([-0.02, 0.4, 0.05, 0.4, 0.05, 0.66, -0.02, 0.66]), _p([0.12, 0.38, 0.19, 0.36, 0.19, 0.66, 0.12, 0.66]), _p([0.16, -0.48, 0.18, -0.64, 0.25, -0.54, 0.31, -0.68, 0.36, -0.54, 0.44, -0.6, 0.42, -0.44])]
	for p in z: o.append([p, b])
	if w[1] == 4: o.append([_kreis(Vector2.ZERO, Vector2(0.2, 0.2)), a.darkened(0.35)]); o.append([_kreis(Vector2(0.06, -0.06), Vector2(0.06, 0.06), 8), b])
	if w[1] == 9: o.append([_kreis(Vector2(0.36, -0.38), Vector2(0.035, 0.035), 8), a.darkened(0.4)])
	return o
static func _rein(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array(); for q in p: if o.is_empty() or not o[-1].is_equal_approx(q): o.append(q)
	if o.size() > 1 and o[0].is_equal_approx(o[-1]): o.remove_at(o.size() - 1)
	return o
static var _wn := {}
# flaches Wappennetz für die Welt, Größe 2x2, Vorderseite nach +z
static func wappennetz(w: Array) -> Mesh:
	var s := str(wappen_rein(w)); if _wn.has(s): return _wn[s]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var t := 0.0
	for e in wappen(w):
		var ix := Geometry2D.triangulate_polygon(e[0]); t += 0.006; st.set_normal(Vector3.BACK); st.set_color((e[1] as Color).srgb_to_linear())
		for i in range(0, ix.size(), 3):
			var a: Vector2 = e[0][ix[i]]; var b: Vector2 = e[0][ix[i + 1]]; var c: Vector2 = e[0][ix[i + 2]]; if (b - a).cross(c - a) < 0: var x := b; b = c; c = x
			for p in [a, b, c]: st.add_vertex(Vector3(p.x, -p.y, t))
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.9; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var n := st.commit(); n.surface_set_material(0, m); if _wn.size() > 20: _wn.clear()
	_wn[s] = n; return n
class Bild extends Control:
	var w: Array
	func _init(wa: Array, gr := 110.0) -> void: w = wa; custom_minimum_size = Vector2(gr, gr); mouse_filter = MOUSE_FILTER_IGNORE
	func setz(wa: Array) -> void: w = wa; queue_redraw()
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.48; draw_set_transform(size * 0.5 + Vector2(0, r * 0.05)); var s := PackedVector2Array(); for p in Gilde.umriss(Gilde.wappen_rein(w)[0]): s.append(p * r * 1.03)
		draw_colored_polygon(s, Color(0, 0, 0, 0.45)); draw_set_transform(size * 0.5)
		for e in Gilde.wappen(w):
			var q := PackedVector2Array(); for p in e[0]: q.append(p * r)
			draw_colored_polygon(q, e[1])
