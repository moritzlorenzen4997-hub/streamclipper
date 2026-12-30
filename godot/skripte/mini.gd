class_name Mini
# Kleine Aufgaben an den Bühnen der Welt (W.info.poi mit "mini"): Angeln, Schießbahn, Rätseltore, Steinkreise …
# Eingebunden in haupt.gd: orte() -> fest, da(d), nutze(h, d), hieb(h, q), schritt(h, dt)
const TXT := {"schiessbahn": "Auf die Scheiben zielen", "pfahl": "Übung beginnen", "angelsteg": "Angel auswerfen", "eisloch": "Angel ins Loch halten", "steinkreis": "Den Steinen lauschen", "raetseltor": "Das Tor ansprechen", "statue": "Statue ansehen", "floss": "Floß freistoßen", "bienenstock": "Honig nehmen", "brunnen": "Münze werfen", "aussicht": "Ins Land schauen", "altar": "Altar berühren", "grab": "Am Grab verweilen", "wrack": "Wrack durchsuchen", "schneemann": "Schneemann begutachten"}
const TAEGLICH := ["angelsteg", "eisloch", "brunnen", "schiessbahn", "pfahl", "statue"]      # nach der ersten Belohnung jeden Tag eine kleine
const RAETSEL := {
	"me_tor": ["Ich habe Zähne und beiße nie. Was bin ich?", "Ein Kamm", "Mein Großvater", "Ein sehr höflicher Wolf"],
	"mb_tor": ["Je mehr man davon wegnimmt, desto größer wird es. Was ist es?", "Ein Loch", "Hunger", "Eine Steuer"],
	"md_tor": ["Es folgt dir bei Licht und verlässt dich im Dunkeln. Was ist es?", "Mein Schatten", "Mein Mut", "Der Zöllner"],
	"ms_tor": ["Es schreit ohne Mund und fliegt ohne Flügel. Was ist es?", "Der Wind", "Eine Möwe mit Halsweh", "Ein Troll im Fall"],
	"mf_tor": ["Bei Wärme weint es, bei Kälte wächst es von oben nach unten. Was ist es?", "Ein Eiszapfen", "Ein Einsiedler", "Ein umgedrehter Baum"],
	"ab_tor": ["Jung bin ich hoch, alt bin ich klein, und im Wind sterbe ich. Was bin ich?", "Eine Kerze", "Ein Zwerg mit Vergangenheit", "Mein Kontostand"],
	"ad_tor": ["Wer mich macht, braucht mich nicht. Wer mich kauft, will mich nicht. Wer mich benutzt, weiß es nicht. Was bin ich?", "Ein Sarg", "Ein Gedicht", "Die Rüstung vom Trödler"],
	"af_tor": ["Du kannst mich brechen, ohne mich zu berühren. Was bin ich?", "Ein Versprechen", "Die Nase", "Ein Tor, das zu viel fragt"]}
const GRAB := {
	"me_grab": "»Hier ruht Konrad, der jeden Meilenstein nachgemessen hat. Er lag stets drei Schritt daneben. Auch jetzt.«",
	"mb_grab": "Ein Grab, so groß wie eine Handfläche. »Hummel Berta. Sie wusste nicht, dass sie nicht fliegen kann. Wir haben es ihr nie gesagt.«",
	"md_grab": "Das Grab ist offen und leer. Auf dem Stein steht: »Bin gleich zurück.« Das Datum ist zweihundert Jahre alt.",
	"ms_grab": "»Hier ruht Vigo, der für heute klaren Himmel versprach.« Der Stein ist an drei Stellen geschmolzen.",
	"mf_grab": "»Sie wollte nur noch den ersten Krokus sehen.« Unter dem Schnee liegt eine kleine Gießkanne. Jemand füllt sie immer noch.",
	"ae_grab": "»Hier ruht Ruben, Bärenjäger. Bären gejagt: vierzig. Von Bären gejagt: einmal.«",
	"ad_grab": "Zwei Namen, ein Todestag. »Wir haben uns bis zuletzt gestritten, wer zuerst geht.« Darunter, frischer: »Unentschieden.«",
	"as_grab": "»Klaas hielt dreißig Jahre das Licht.« Auf dem Stein steht eine Lampe. Sie brennt. Niemand hat Öl gebracht."}
static var _sp := {}         # laufende Geschicklichkeitsprobe
static func liste() -> Array: return S.d.get_or_add("mini", [])
static func zahl() -> int: return W.info.poi.filter(func(p): return p.has("mini")).size()
static func orte() -> Array:
	var o := []
	for q in W.info.poi:
		if not q.has("mini"): continue
		var p := Vector3(q.x, 0, q.z); var gut := false
		if q.has("steg"): p = Vector3(q.steg[0], 0, q.steg[1])
		for i in 900:
			var a := i * 2.4; var r := sqrt(float(i)) * 0.42; var x := p.x + cos(a) * r; var z := p.z + sin(a) * r
			if W.frei(x, z, 0.6) and W.HL(x, z) > 0.6 and W.steil(x, z) > 0.8: p = Vector3(x, W.HL(x, z), z); gut = true; break
		if not gut: p.y = W.HL(p.x, p.z)
		o.append({"p": p, "art": "mini", "id": q.id, "was": q.mini, "n": q.name, "txt": TXT[q.mini], "t0": TXT[q.mini], "r": 3.6})
	return o
static func _heute(id: String) -> bool: return int(S.d.get("weg", {}).get("mini_" + id, 0)) > int(S.d.tag)
static func da(d: Dictionary) -> bool:
	if _sp.get("id", "") != d.id: d["txt"] = "" if _heute(d.id) or (d.id in liste() and not d.was in TAEGLICH and d.was != "aussicht") else d.t0
	return true
static func _stufe(d: Dictionary) -> int: return int(W.info.stufen[W.ORD[W.zone(d.p.x, d.p.z)]][0])
static func _fertig(h, d: Dictionary, extra := {}) -> void:
	var st := _stufe(d); var l := liste(); S.d.get_or_add("weg", {})["mini_" + d.id] = int(S.d.tag) + 1; _sp = {}
	if d.id in l: S.gold(6 + st); S.erfahrung(6 + st * 2); S.sag("Geschafft. Morgen wieder.", "fund"); return
	l.append(d.id); Ton.spiel("quest"); S.sag("%s: geschafft (%d von %d kleinen Aufgaben)" % [d.n, l.size(), zahl()], "gross"); S.gold(18 + st * 3); S.erfahrung(20 + st * 5)
	var gut := extra.duplicate(); if gut.is_empty(): gut = {("eisen" if st < 10 else "silber" if st < 28 else "essenz"): 2}
	for k in gut: S.nimm(k, gut[k])
	if l.size() % 10 == 0: S.gib_item(Rpg.zufall(maxi(st, int(S.d.stufe)), int(S.att.glueck) + 12, 2)); S.sag("Zehn kleine Aufgaben mehr geschafft. Das Tal legt etwas Seltenes dazu.", "fund")
	h.checkpoint()
static func _spaeter(d: Dictionary, t: String) -> void: S.d.get_or_add("weg", {})["mini_" + d.id] = int(S.d.tag) + 1; _sp = {}; S.sag(t)
static func _feind(h, art: String, p: Vector3) -> void: var w = h.setze(art, h._platz(p)); w.st = "jagd"; w.zorn = 14.0

# ── Benutzen ──
static func nutze(h, d: Dictionary) -> void:
	if _sp.get("id", "") == d.id: _druck(h, d); return
	var r: Vector3 = d.p + Vector3(3, 0, 2)
	match String(d.was):
		"schiessbahn": S.sag("Drei Scheiben. Drück, wenn JETZT dasteht."); _probe(d, 3, 0.75, "Zielen …", "JETZT!", 0.9, 2.2)
		"angelsteg", "eisloch": S.sag("Warte auf den Biss. Wer zu früh zieht, fängt Wasser."); _probe(d, 1, 0.85, "Warten …", "BISS! Ziehen!", 1.8, 5.5)
		"floss": S.sag("Dreimal kräftig stoßen, immer mit der Welle."); _probe(d, 3, 0.8, "Welle abwarten …", "STOSS!", 1.0, 2.0)
		"pfahl": _sp = {"id": d.id, "d": d, "pfahl": 0, "t": 14.0}; d["txt"] = "Zuschlagen: 0 von 12"; S.sag("Zwölf Treffer in vierzehn Sekunden. Der Pfahl schlägt nicht zurück. Meistens.")
		"steinkreis": _steine(h, d)
		"raetseltor":
			var q: Array = RAETSEL[d.id]; var w := [[q[1], 1], [q[2], 0], [q[3], 0]]; w.shuffle()
			h.ui.rede(d.n, ["Halt. Niemand geht hier durch, ohne zu antworten. Du könntest auch außen herum gehen, aber das wäre unhöflich.", [q[0]] + w], func(a):
				if int(a) == 1: S.sag("»Richtig. Das hat hundert Jahre lang keiner gewusst.«"); _fertig(h, d, {"silber": 2, "essenz": 1})
				else: _spaeter(d, "»Falsch. Komm morgen wieder. Und bring bessere Freunde mit.«"); _feind(h, "skelett", r))
		"statue":
			h.ui.rede(d.n, [["Die Schale zu den Füßen ist leer. In den Sockel ist geritzt: »Wer gibt, dem wird. Irgendwann.«", ["Zehn Gold hineinlegen", 1], ["Hineingreifen", 2], ["Verbeugen und gehen", 0]]], func(a):
				if int(a) == 1 and int(S.d.gold) >= 10: S.gold(-10); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); S.ruf(2); h.fx("seele", d.p + Vector3(0, 1.5, 0)); S.sag("Dir wird warm. Alle Wunden schließen sich."); _fertig(h, d)
				elif int(a) == 1: S.sag("Dein Beutel ist leerer als die Schale.")
				elif int(a) == 2: S.ruf(-4); _spaeter(d, "Die Schale ist wirklich leer. Die Statue hat jetzt einen anderen Gesichtsausdruck."); _feind(h, "skelett", r))
		"bienenstock":
			h.ui.rede(d.n, [["Es summt. Es summt sehr.", ["Ganz langsam hineingreifen", 1], ["Schnell zugreifen und rennen", 2], ["Lassen", 0]]], func(a):
				if int(a) == 1: S.sag("Eine Biene landet auf deiner Nase, denkt nach und fliegt weiter."); _fertig(h, d, {"trank": 2})
				elif int(a) == 2: h.held.schaden(14.0 * S.max_hp() / 130.0, d.p, ""); S.sag("Aua. Aua. Aua. Aber Honig."); _fertig(h, d, {"trank": 1}))
		"brunnen":
			if int(S.d.gold) < 1: S.sag("Du hast keine Münze. Der Brunnen seufzt."); return
			S.gold(-1); Ton.spiel("gold"); var g := randf()
			if not d.id in liste(): S.sag("Unten macht es »Autsch«. Dann kommt etwas heraufgeflogen."); _fertig(h, d)
			elif g < 0.25: S.sag("Der Brunnen wirft die Münze zurück. Mit Zinsen."); _fertig(h, d)
			elif g < 0.35: _spaeter(d, "Etwas klettert herauf. Es wollte seine Ruhe."); _feind(h, "skelett", r)
			else: _spaeter(d, ["Plitsch. Sonst nichts.", "Der Brunnen dankt. Er sagt nur nicht wofür.", "Du wünschst dir etwas. Der Brunnen lacht."].pick_random())
		"aussicht":
			var z := []; for o in W.info.poi: if not o.has("mini"): z.append([Vector2(o.x - d.p.x, o.z - d.p.z), o.get("name", "")])
			z.sort_custom(func(a, b): return a[0].length() < b[0].length()); var t := []; for i in mini(3, z.size()): if z[i][1] != "": t.append("%s, %d Schritt nach %s" % [z[i][1], roundi(z[i][0].length()), Fundorte._himmelsr(z[i][0])])
			h.ui.rede(d.n, ["Von hier oben sieht alles aus, als hätte es jemand geplant.", "Du erkennst: " + ". ".join(t) + "."], func(_a): if not d.id in liste(): _fertig(h, d))
		"altar":
			h.ui.rede(d.n, [["Der Stein ist warm. Er will etwas.", ["Einen Tropfen Blut geben", 1], ["Den Altar umstoßen", 2], ["Gehen", 0]]], func(a):
				if int(a) == 1: S.d.hp = maxf(1.0, S.d.hp - S.max_hp() * 0.3); h.fx("schatten", d.p + Vector3(0, 1, 0)); S.sag("Er nimmt mehr als einen Tropfen. Dafür liegt nun etwas da."); _fertig(h, d, {"essenz": 3})
				elif int(a) == 2: S.ruf(3); S.sag("Er rührt sich keinen Zoll. Dafür rührt sich etwas dahinter."); for i in 3: _feind(h, "skelett", r + Vector3(i * 1.4, 0, 0))
				if int(a) == 2: _fertig(h, d, {"silber": 2, "eisen": 2}))
		"grab":
			h.ui.rede(d.n, [[GRAB[d.id], ["Das Grab herrichten", 1], ["Graben", 2], ["Weitergehen", 0]]], func(a):
				if int(a) == 1: S.ruf(4); h.fx("seele", d.p + Vector3(0, 1.2, 0)); S.sag("Jemand hinter dir sagt danke. Da ist niemand."); _fertig(h, d)
				elif int(a) == 2: S.ruf(-6); S.sag("Unter der Erde klopft es zurück."); _feind(h, "skelett", r); _feind(h, "skelett", r + Vector3(2, 0, 0)); _fertig(h, d, {"silber": 3}))
		"wrack":
			h.ui.rede(d.n, [["Holz, Segeltuch und ein Geruch, der eine Geschichte hat.", ["Den Laderaum öffnen", 1], ["Nach Papieren suchen", 2], ["Lieber nicht", 0]]], func(a):
				if int(a) == 1: S.sag("Der Laderaum war nicht leer."); _feind(h, "skelett", r); _feind(h, "skelett", r + Vector3(1.5, 0, 0)); _fertig(h, d, {"eisen": 3, "silber": 1})
				elif int(a) == 2: S.sag("Letzter Eintrag: »Der Kapitän sagt, es sei nur eine Abkürzung.«"); _fertig(h, d))
		"schneemann":
			h.ui.rede(d.n, [["Er hat Kohleaugen, eine Rübe und eine Haltung, die sagt: Ich war vor dir hier.", ["Ihm deinen Schal umbinden", 1], ["Die Rübe essen", 2], ["Zurückstarren", 3]]], func(a):
				if int(a) == 1: S.ruf(2); S.sag("Er sieht zufriedener aus. Er war schon vorher aus Schnee, aber jetzt mit Stil."); _fertig(h, d)
				elif int(a) == 2: S.d.hp = minf(S.max_hp(), S.d.hp + S.max_hp() * 0.4); S.ruf(-1); _spaeter(d, "Knackig. Als du dich umdrehst, steht er einen Schritt näher.")
				elif int(a) == 3: Fundorte.gesicht(h); S.sag("Er blinzelt zuerst."); _fertig(h, d))

# ── Geschicklichkeit: im richtigen Augenblick drücken ──
static func _probe(d: Dictionary, n: int, fenster: float, warte: String, jetzt: String, von: float, bis: float) -> void:
	_sp = {"id": d.id, "d": d, "n": n, "ok": 0, "f": fenster, "w": warte, "j": jetzt, "von": von, "bis": bis, "t": randf_range(von, bis), "an": false}; d["txt"] = warte
static func _druck(h, d: Dictionary) -> void:
	if _sp.has("pfahl"): return
	if not _sp.an: _ende(d, ["Zu früh.", "Zu früh. Ein Fisch lacht.", "Geduld ist auch eine Waffe."].pick_random()); return
	_sp.ok += 1; h.fx("funken", d.p + Vector3(0, 1.2, 0)); Ton.spiel("hit", 0.6)
	if _sp.ok >= _sp.n:
		if d.was in ["angelsteg", "eisloch"]: S.nimm("fisch", 1); S.sag(["Ein Karpfen. Er wirkt überrascht.", "Ein Stiefel. Darin ein Fisch.", "Ein Hecht mit schlechter Laune."].pick_random())
		_fertig(h, d); return
	_sp.an = false; _sp.t = randf_range(_sp.von, _sp.bis); d["txt"] = _sp.w; S.sag("Treffer %d von %d" % [_sp.ok, _sp.n])
static func _ende(d: Dictionary, t: String) -> void: d["txt"] = d.t0; _sp = {}; S.sag(t)
static func schritt(h, dt: float) -> void:
	if _sp.is_empty() or h.zustand != "spiel": return
	var d: Dictionary = _sp.d; _sp.t -= dt
	if h.kerker or h.held.position.distance_to(d.p) > 7.0: _ende(d, "Du gehst. Die Aufgabe bleibt."); return
	if _sp.has("pfahl"):
		if _sp.t <= 0.0: _ende(d, "Die Zeit ist um. Der Pfahl steht noch.")
	elif _sp.t <= 0.0:
		if _sp.an: _ende(d, "Zu langsam.")
		else: _sp.an = true; _sp.t = _sp.f; d["txt"] = _sp.j; Ton.spiel("bell", 0.5, 0.4)
static func hieb(h, q: Vector3) -> void:
	if not _sp.has("pfahl") or q.distance_to(_sp.d.p) > 5.5: return
	_sp.pfahl += 1; _sp.d["txt"] = "Zuschlagen: %d von 12" % _sp.pfahl; Ton.bei("holzstoss", q, 0.8); if _sp.pfahl >= 12: _fertig(h, _sp.d)
# Steinkreis: Tonfolge merken
static func _steine(h, d: Dictionary) -> void:
	var nam := ["Moos", "Glut", "Mond", "Salz", "Dorn"]; var n := 4 if _stufe(d) < 20 else 5; var f := []; for i in n: f.append(nam[randi() % 5])
	var w := [[", ".join(f), 1]]
	while w.size() < 3:
		var x := f.duplicate(); var i := randi() % n; var j := randi() % n; x[i] = nam[randi() % 5]; var y = x[j]; x[j] = x[(j + 1) % n]; x[(j + 1) % n] = y; var t := ", ".join(x); if not w.any(func(e): return e[0] == t): w.append([t, 0])
	w.shuffle(); h.ui.rede(d.n, ["Die Steine flüstern nacheinander. Merk dir die Folge.", "»%s.«" % " … ".join(f), "Dann ist es still. Sehr still. Ein Stein räuspert sich.", ["Was haben sie gesagt?"] + w], func(a):
		if int(a) == 1: Ton.spiel("bell", 0.8, 0.2); S.sag("Die Steine summen zufrieden."); _fertig(h, d, {"essenz": 2})
		else: _spaeter(d, "Die Steine schweigen gekränkt. Morgen vielleicht."))
