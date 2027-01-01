extends Node
# Spielstand, Gegenstände, Aufträge, Ruf und Kopfgeld
signal meldung(t: String, art: String)
signal geaendert
const DATEI := "user://spielstand.json"
var g: Dictionary                       # Geschichte aus der ersten Fassung
var d: Dictionary
const ZID := ["E", "B", "D", "S", "F"]
const STOFF := Rpg.STOFF

func _init() -> void:
	g = JSON.parse_string(FileAccess.get_file_as_string("res://daten/geschichte.json")); neu()

func neu() -> void:
	d = {"gold": 25, "xp": 0, "stufe": 1, "hp": 100.0, "mp": 60.0, "ruf": 0, "kopfgeld": {"E": 0, "B": 0, "D": 0, "S": 0, "F": 0, "H": 0}, "q": {"E": 0, "B": 0, "D": 0, "S": 0, "F": 0}, "n": {"E": 0, "B": 0, "D": 0, "S": 0, "F": 0}, "s": {}, "sn": {}, "n2": {}, "folge": "", "stoff": {"trank": 3, "eisen": 2, "holz": 2}, "figur": {"n": "Wanderer", "her": "", "umhang": 0, "flamme": 0, "gr": 1.0}, "att": {"kraft": 3, "geschick": 3, "zaeh": 3, "geist": 3, "glueck": 3}, "punkte": 0, "fp": 1, "koennen": {"bolzen": 1}, "zauber": ["bolzen", "", ""], "elem": {}, "ball": "", "wut": 0.0, "inv": [], "an": {}, "gilde": {}, "tal": [], "tot": {}, "pos": [], "stunde": 9.0, "tag": 1, "orte": [], "truhen": [], "kerker": [], "eier": [], "hund": false, "aushang": [], "lampen": [], "steine": [], "feuer": [], "bluete": [], "puppe": 0, "ende": 0, "gnade": 0, "getoetet": 0, "unschuldig": 0, "opt": d.get("opt", {"qual": -1, "ton": 1.0, "musik": 0.6, "stimme": true, "schreck": true, "unschaerfe": true, "fps": false})}
	var w := Rpg.neu("waffe", "schatten", 1, 1); w.n = "Schattenklinge"; w.w = {}; w["id"] = "schatten"; d.inv.append(w); d.an["waffe"] = w.u; rechne()

# Vier Speicherplätze. Platz 1 sind die Dateien von früher, damit alte Spielstände bleiben, wo sie waren
const PLAETZE := 4
const ZULETZT := "user://platz.txt"
var platz := 1
func datei(n := 0) -> String: n = platz if n == 0 else n; return DATEI if n == 1 else "user://spielstand%d.json" % n
func punktdatei(n := 0) -> String: n = platz if n == 0 else n; return PUNKT if n == 1 else "user://checkpoint%d.json" % n
func gibt(n := 0) -> bool: return FileAccess.file_exists(datei(n))
func setz_platz(n: int) -> void:
	warte(); platz = clampi(n, 1, PLAETZE); var f := FileAccess.open(ZULETZT, FileAccess.WRITE)
	if f: f.store_string(str(platz))
# Beim Start: den zuletzt gespielten Platz, sonst den ersten belegten
func zuletzt() -> void:
	var n := int(FileAccess.get_file_as_string(ZULETZT)) if FileAccess.file_exists(ZULETZT) else 1; platz = clampi(n, 1, PLAETZE)
	if not gibt(): for k in range(1, PLAETZE + 1): if gibt(k): platz = k; break
func info(n: int) -> Dictionary:
	if not gibt(n): return {}
	if n == platz: warte()
	var x := lies_stand(datei(n)); var alt := x.is_empty(); if alt: x = lies_stand(punktdatei(n))
	if x.is_empty(): return {"kaputt": true}
	return {"name": x.get("figur", {}).get("n", "Wanderer"), "stufe": int(x.get("stufe", 1)), "tag": int(x.get("tag", 1)), "zeit": float(x.get("zeit", 0.0)), "pos": x.get("pos", []), "splitter": ZID.filter(func(z): return int(x.get("q", {}).get(z, 0)) >= 4).size(), "wann": FileAccess.get_modified_time(datei(n)), "punkt": alt}
func loesche(n: int) -> void:
	warte(); for f in [datei(n), punktdatei(n)]: if FileAccess.file_exists(f): DirAccess.remove_absolute(f)

# ── Lesen: Ein Stand wird erst geprüft und dann übernommen. {} heißt: nicht lesbar ──
func lies_stand(quelle: String) -> Dictionary:
	if not FileAccess.file_exists(quelle): return {}
	var j := JSON.new(); if j.parse(FileAccess.get_file_as_string(quelle)) != OK: return {}
	return geprueft(j.data)
static func _art_passt(soll, x) -> bool:
	if soll is float or soll is int or soll is bool: return x is float or x is int or x is bool
	return typeof(soll) == typeof(x)
func geprueft(x) -> Dictionary:
	if not x is Dictionary or not x.get("stufe") is float or not (x.has("inv") or x.has("waffen") or x.has("waffe")): return {}
	for k in ["inv", "an", "att", "stoff", "q", "koennen", "zauber", "figur"]:   # ohne diese ist ein Stand nicht spielbar
		if x.has(k) and not _art_passt(d[k], x[k]): return {}
	for k in x.keys(): if d.has(k) and not _art_passt(d[k], x[k]): x.erase(k)     # Nebensachen fallen auf den Anfangswert zurück
	for k in ["att", "q", "stoff", "koennen", "kopfgeld", "n"]:
		if x.has(k): for l in x[k].keys(): if not (x[k][l] is float or x[k][l] is bool): x[k].erase(l)
	if x.has("att"): for a in Rpg.ATT: if not x.att.has(a): x.att[a] = 3.0
	if x.has("pos") and not x.pos.all(func(p): return p is float): x.pos = []
	if x.has("inv"): x.inv = x.inv.filter(func(i): return i is Dictionary and i.has("u") and i.get("art") is String and i.get("typ") is String)
	return x

# ── Schreiben: im Nebenfaden und erst in eine Zweitdatei. Die letzte gute Datei bleibt, bis die neue vollständig ist ──
signal gesichert(gut: bool)
var _schreiber: Thread
var _sperre := Mutex.new()
var _text := ""
var _ptext := ""             # wartender Checkpoint
var _schreibt := false
var _nr := 0                 # laufende Nummer: gemeldet wird erst, wenn genau dieser oder ein neuerer Stand liegt
var _melde := ["", 0]
var _klage := -1000000
func speichern(melde := "") -> void: _ab(JSON.stringify(d), "", melde)
func _ab(t: String, pt: String, melde := "") -> void:
	_sperre.lock(); _nr += 1; _text = t; if pt != "": _ptext = pt
	var lauf := _schreibt; _schreibt = true; _sperre.unlock()
	if melde != "": _melde = [melde, _nr]
	if lauf: return
	warte(); _schreiber = Thread.new()
	if _schreiber.start(_schreib) != OK: _schreiber = null; _schreib()   # kein Nebenfaden zu haben: dann eben hier
func _schreib() -> void:
	while true:
		_sperre.lock(); var t := _text; _text = ""; var pt := _ptext; _ptext = ""; var nr := _nr; if t == "" and pt == "": _schreibt = false
		_sperre.unlock()
		if t == "" and pt == "": return
		var gut := true
		if t != "": gut = _datei(datei(), t)
		if pt != "": gut = _datei(punktdatei(), pt) and gut
		_fertig.call_deferred(gut, nr)
func _datei(n: String, t: String) -> bool:
	var f := FileAccess.open(n + ".neu", FileAccess.WRITE); if f == null: return false
	f.store_string(t); f.flush(); var gut := f.get_error() == OK and f.get_length() == t.to_utf8_buffer().size(); f.close()
	if not gut: DirAccess.remove_absolute(n + ".neu"); return false
	return DirAccess.rename_absolute(n + ".neu", n) == OK
func _fertig(gut: bool, nr: int) -> void:
	if gut:
		if _melde[0] != "" and nr >= _melde[1]: sag(_melde[0]); _melde = ["", 0]
	else:
		_melde = ["", 0]; var ms := Time.get_ticks_msec()
		if ms - _klage > 60000: _klage = ms; sag("Speichern hat nicht geklappt. Ist auf dem Handy noch Platz frei? Dein letzter Stand ist sicher.", "boese")
	gesichert.emit(gut)
func warte() -> void: if _schreiber: _schreiber.wait_to_finish(); _schreiber = null
func _exit_tree() -> void: warte()
# Neue Figur: liegt sicher auf dem Platz, bevor der Vorspann beginnt. Erst danach geht der alte Checkpoint
func neuer_stand(n: int) -> void:
	setz_platz(n); d["tore"] = []; d["id"] = "%08x%08x" % [randi(), randi()]
	if _datei(datei(), JSON.stringify(d)):
		if FileAccess.file_exists(punktdatei()): DirAccess.remove_absolute(punktdatei())
	else: _fertig(false, 0)

# Checkpoint: eigener Stand nach jedem geschafften Auftrag, den das laufende Speichern nicht überschreibt
const PUNKT := "user://checkpoint.json"
func punkt() -> void:
	_koenig(); d["punkt"] = [d.pos.duplicate(), int(d.tag)]; var t := JSON.stringify(d); _ab(t, t, "Checkpoint gesichert")
# Der Checkpoint dieser Reise, {} wenn keiner da oder er nicht lesbar ist
func punkt_stand() -> Dictionary: warte(); var x := lies_stand(punktdatei()); return x if x.get("id", "") == d.get("id", "") else {}
func punkt_laden() -> bool:
	var x := punkt_stand(); if x.is_empty(): return false
	_nimm_an(x); speichern(); return true
var _da := false              # die Einstellungen gelten für alle Plätze: nur der erste Stand nach dem Start bringt sie mit
var gerettet := false         # der Stand war beschädigt, geladen wurde sein Checkpoint
var lesbar := false           # S.d ist ein geladener oder laufender Stand, nicht die Ersatzfigur
func laden() -> bool:
	warte(); lesbar = false; var x := lies_stand(datei())
	if x.is_empty() and gibt():
		x = lies_stand(punktdatei()); if x.is_empty(): return false
		DirAccess.copy_absolute(datei(), datei() + ".defekt"); gerettet = true
	if x.is_empty(): return false
	_nimm_an(x); return true
func _nimm_an(x: Dictionary) -> void:
	neu(); lesbar = true
	var alt: bool = not x.has("inv"); if alt: d.inv = []; d.an = {}
	var o: Dictionary = d.opt
	for k in x: d[k] = x[k]
	if _da: d.opt = o
	else: d.opt.merge(o)
	_da = true
	for k in ["kopfgeld", "q", "n"]:   # Spielstände von vor der Frostkrone
		for z in ZID: if not d[k].has(z): d[k][z] = 0
	if alt: _umzug(x)
	_koenig(); rechne()

# Spielstände vor dem Rollenspielausbau: Waffen und Rüstung in Gegenstände umwandeln, Punkte nachreichen
func _umzug(x: Dictionary) -> void:
	var st := int(x.stufe); d.punkte = st - 1 + int(st / 5.0) + 4; d.fp = st; d.figur = {"n": "Wanderer", "her": "alt", "umhang": 0, "flamme": 0, "gr": 1.0}
	for k in x.get("waffen", {}):
		var i: Dictionary = Rpg.einzig(k, st) if Rpg.EINZIG.has(k) else Rpg.neu("waffe", k, st, 1); if k == "schatten": i.n = "Schattenklinge"; i["id"] = "schatten"
		i.plus = int(x.waffen[k]); d.inv.append(i); if x.get("waffe", "schatten") == k: d.an["waffe"] = i.u
	var r := int(x.get("ruestung", 0)); var l := ["brust", "stiefel", "helm", "haende"]
	for n in mini(r, 4): var i := Rpg.neu(l[n], l[n], st, 2 if r > 4 else 1); d.inv.append(i); d.an[l[n]] = i.u
	for k in ["waffen", "waffe", "ruestung", "guete"]: d.erase(k)

func sag(t: String, art := "") -> void: meldung.emit(t, art)

# ── Attribute, Ausrüstung, Fähigkeiten ──
var att := {}                # Attribute samt Ausrüstung (rechne() hält sie aktuell)
var _an := {}                # Platz -> Gegenstand
var _ruest := 0.0
func rechne() -> void:
	Rpg.held = int(d.stufe)
	att = {"hp": 0, "mp": 0}; _an = {}; _ruest = 0.0
	for k in Rpg.ATT: att[k] = int(d.att.get(k, 3))
	for p in d.an:
		for i in d.inv: if int(i.u) == int(d.an[p]): _an[p] = i
	for i in _an.values():
		_ruest += Rpg.ruestung(i)
		for k in i.w: att[k] = int(att.get(k, 0)) + int(i.w[k])
		for r in i.get("rel", []): for k in Rpg.RELIKT[r].w: att[k] = int(att.get(k, 0)) + int(Rpg.RELIKT[r].w[k])
	_waffe = _an.get("waffe", {"typ": "schatten", "art": "waffe", "st": 1, "q": 0, "w": {}, "e": "", "n": "Schattenklinge", "id": "schatten", "u": 0}); _wirk = Rpg.wirkungen(_waffe); d.hp = minf(float(d.get("hp", 100)), max_hp()); geaendert.emit()
var _waffe := {}
func splitter() -> int: return ZID.filter(func(z): return int(d.q[z]) == 4).size()
func an(platz: String) -> Dictionary: return _an.get(platz, {})
func rang(k: String) -> int: return int(d.koennen.get(k, 0))
# Die Königsklinge gehört ins späte Spiel. Wer sie in einem alten Spielstand schon früh gezogen hat, behält sie, aber sie schläft bis zum dritten Herzsplitter
func _koenig() -> void:
	Rpg.held = int(d.stufe)
	for i in d.inv: if i.get("id", "") == "koenig":
		var wach := splitter() >= 3
		if not wach and not i.has("schlaf"): i.schlaf = [int(i.st), int(i.q), i.w.duplicate()]; i.st = clampi(int(d.stufe) - 4, 1, int(i.st)); i.q = 1; i.w = {"kraft": 1}; sag("Die Königsklinge schläft ein. Sie erwacht mit dem dritten Herzsplitter.", "fund")
		elif wach and i.has("schlaf"): var n: Dictionary = Rpg.einzig("koenig", maxi(int(d.stufe), int(i.schlaf[0]))); i.st = n.st; i.q = n.q; i.w = n.w; i.erase("schlaf"); sag("Die Königsklinge erwacht!", "gross")
	rechne()
func waffe() -> Dictionary: return Rpg.WAFFE[_waffe.typ]           # Grundform (Modell, Tempo, Reichweite, Kampfart)
func waffending() -> Dictionary: return _waffe                      # das Stück selbst (Stufe, Seltenheit, Wirkung e)
func wirkt(e: String) -> bool: return e in _wirk
var _wirk := []
func item(u) -> Dictionary:
	for i in d.inv: if int(i.u) == int(u): return i
	return {}
func gib_item(i: Dictionary, still := false) -> void:
	d.inv.append(i)
	if not still: sag("%s (%s, Stufe %d)" % [i.n, Rpg.q_name(i), i.st], "beute%d" % int(i.q)); if not tragbar(i): sag("Ab Stufe %d tragbar" % Rpg.trag_ab(i))
	if d.inv.size() > 80: sag("Dein Rucksack ächzt. Verkauf oder zerlege etwas.")
	geaendert.emit()
func gib_einzig(id: String, st := 0) -> void: gib_item(Rpg.einzig(id, maxi(int(d.stufe), st)))
func hat_einzig(id: String) -> bool: return d.inv.any(func(i): return i.get("id", "") == id)
func tragbar(i: Dictionary) -> bool: return int(d.stufe) >= Rpg.trag_ab(i) or i.has("id") and i.id == "schatten"
func anlegen(u) -> bool:
	var i := item(u); if i.is_empty(): return false
	if not tragbar(i): sag("%s kannst du erst ab Stufe %d führen." % [i.n, Rpg.trag_ab(i)], "boese"); return false
	d.an[i.art] = i.u; rechne(); return true
# Magischer Gegenstand in eine Waffe: verbraucht ihn, herausgenommen kommt er zurück
func setze_ein(u, k: String) -> bool:
	var i := item(u); if i.is_empty() or hab(k) < 1 or int(d.stufe) < int(Rpg.RELIKT[k].ab) or k in i.get("rel", []) or i.get("rel", []).size() >= Rpg.plaetze(i): return false
	nimm(k, -1, true); i["rel"] = i.get("rel", []) + [k]; rechne(); return true
func nimm_raus(u, k: String) -> void:
	var i := item(u); if i.is_empty() or not k in i.get("rel", []): return
	i.rel.erase(k); nimm(k, 1, true); rechne()
# Alles Magische, das der Held besitzt (auch eingesetzt). Verkauftes oder Verlorenes kann er wieder finden
func relikte() -> Array:
	var o := []; for k in Rpg.RELIKT: if hab(k) > 0 or d.inv.any(func(i): return k in i.get("rel", [])): o.append(k)
	return o
func finde_relikt(st: int) -> bool:
	var k := Rpg.relikt_fuer(mini(st, int(d.stufe)), relikte()); if k == "": return false
	nimm(k, 1, true); sag("Magischer Fund: %s" % STOFF[k][0], "gross"); sag("Beim Schmied lässt er sich in eine Waffe einsetzen.", "fund"); return true
func ablegen(platz: String) -> void: if platz != "waffe": d.an.erase(platz); rechne()
func getragen(u) -> bool: return d.an.values().any(func(x): return int(x) == int(u))
func weg(u) -> void: if not getragen(u): d.inv = d.inv.filter(func(i): return int(i.u) != int(u)); geaendert.emit()
# Beim Verkauf behält der Held, was er eingesetzt hat
func verkaufe(u) -> void:
	var i := item(u); if i.is_empty() or getragen(u): return
	var p := verkaufspreis(i); var l: Array = i.get("rel", []); weg(u); for k in l: nimm(k, 1, true); sag("%s aus der Waffe genommen" % STOFF[k][0], "fund")
	d.gold = int(d.gold) + p; geaendert.emit()
func zerlege(u) -> void:
	var i := item(u); if i.is_empty() or getragen(u): return
	var r := Rpg.zerlegt(i); weg(u); for k in i.get("rel", []): nimm(k, 1)
	for k in r: nimm(k, r[k])
func verkaufspreis(i: Dictionary) -> int: return maxi(1, roundi(Rpg.preis(i) * (0.17 + 0.04 * clampf(int(d.ruf) / 100.0, -1, 1) + 0.025 * rang("handel"))))
func werte_auf(u) -> bool:
	var i := item(u); if i.is_empty() or int(i.plus) >= Rpg.plus_max(int(d.stufe)): return false
	var r := Rpg.aufwertung(i); var lohn := Rpg.schmiedelohn(i); if not genug(r) or int(d.gold) < lohn: return false
	d.gold = int(d.gold) - lohn
	for k in r: nimm(k, -int(r[k]), true)
	i.plus = int(i.plus) + 1; rechne(); return true
func att_geht(k: String) -> bool: return int(d.punkte) > 0 and int(d.att[k]) < Rpg.att_max(int(d.stufe))
func att_plus(k: String) -> bool:
	if not att_geht(k): return false
	d.punkte = int(d.punkte) - 1; d.att[k] = int(d.att[k]) + 1; rechne(); return true
func lernbar(k: String) -> bool: return int(d.fp) >= Rpg.rang_preis(rang(k) + 1) and int(d.stufe) >= int(Rpg.KOENNEN[k].ab) and rang(k) < int(Rpg.KOENNEN[k].max) and int(d.stufe) >= Rpg.rang_ab(k, rang(k) + 1) and splitter() >= int(Rpg.SPLITTER.get(k, 0))
func lerne(k: String) -> bool:
	if not lernbar(k): return false
	d.fp = int(d.fp) - Rpg.rang_preis(rang(k) + 1); d.koennen[k] = rang(k) + 1
	if Rpg.KOENNEN[k].has("z") and not k in d.zauber: d.zauber[d.zauber.find("") if "" in d.zauber else 2] = k
	geaendert.emit(); return true
# Elemente des Zauberballs
func was_lernbar() -> bool: return int(d.fp) > 0 and (Rpg.KOENNEN.keys().any(lernbar) or Rpg.ELEMENT.keys().any(elem_lernbar))
func elem_lernbar(el: String) -> bool: return int(d.fp) >= Rpg.rang_preis(int(d.elem.get(el, 0)) + 1) and int(d.stufe) >= Rpg.elem_ab(el, int(d.elem.get(el, 0)) + 1) and int(d.elem.get(el, 0)) < 3
func lerne_elem(el: String) -> bool:
	if not elem_lernbar(el): return false
	d.fp = int(d.fp) - Rpg.rang_preis(int(d.elem.get(el, 0)) + 1); d.elem[el] = int(d.elem.get(el, 0)) + 1; d.ball = el; geaendert.emit(); return true
func elemente() -> Array: return [""] + Rpg.ELEMENT.keys().filter(func(k): return int(d.elem.get(k, 0)) > 0)
func naechstes_element() -> void:
	var l := elemente(); if l.size() < 2: sag("Noch kein Element gelernt. Tippe unter Fähigkeiten auf den Schattenbolzen."); return
	d.ball = l[(l.find(d.ball) + 1) % l.size()]; Ton.spiel("cast", 0.7, 0.3); sag("Zauberball: %s" % (Rpg.ELEMENT[d.ball].n if d.ball != "" else "Schatten"))
# Wutleiste: füllt sich durch besiegte Gegner, voll entfesselt der dritte Schlag den Tornado
func wut_plus(n: float) -> void:
	if d.wut >= 1.0: return
	d.wut = minf(1.0, float(d.wut) + n); if d.wut > 0.985: d.wut = 1.0; Ton.spiel("cast", 0.8, -0.3); sag("Die Wut ist voll. Der dritte Schlag entfesselt den Tornado.")
func wut_leer() -> void: d.wut = 0.0
func max_hp() -> float: return 78.0 + 12.0 * int(d.stufe) + 7.0 * att.zaeh + att.hp
func max_mp() -> float: return 50.0 + 2.0 * int(d.stufe) + 4.0 * att.geist + att.mp
func krit() -> float: return 0.04 + 0.006 * att.geschick + 0.02 * rang("auge") + 0.002 * att.glueck + (0.15 if wirkt("krit") else 0.0)
# Anteil des Schadens, den die Rüstung schluckt
func abwehr() -> float: var r: float = _ruest * (1.0 + 0.06 * rang("standfest")) + att.zaeh * 0.6; return r / (r + 34.0 + 8.0 * int(d.stufe))
func ruestwert() -> int: return roundi(_ruest)
func hat(t: String) -> bool: return t in d.tal
func hab(k: String) -> int: return int(d.stoff.get(k, 0))
func nimm(k: String, n := 1, still := false) -> void:
	d.stoff[k] = hab(k) + n
	if not still and n > 0: sag("+%d %s" % [n, STOFF[k][0]], "fund")
	geaendert.emit()
# Fundgold und Belohnungen, zentral gedrosselt: Gold soll knapp bleiben und zur Stufe passen
const FUND := 0.5
func fund(n: int) -> void: gold(maxi(1, roundi(n * FUND)) if n > 0 else n)
func gold(n: int) -> void:
	d.gold = int(d.gold) + n
	if n > 0: Ton.spiel("gold"); sag("+%d Gold" % n, "gold")
	geaendert.emit()
func schaden() -> float:
	var w := waffe(); var v: float = Rpg.schaden(_waffe) * (1.0 + 0.021 * int(att[w.att])) * (1.12 if hat("zahn") else 1.0)
	return v * (1.0 + 0.05 * rang("pfeile") if w.art in ["bogen", "stich"] else 1.0 + 0.04 * rang("wucht"))
func zauberkraft() -> float: return 15.0 * Rpg.faktor(maxi(int(_waffe.st), int(d.stufe) - 3)) * (1.0 + 0.023 * int(att.geist)) * (1.0 + 0.05 * rang("tiefe")) * (1.25 if waffe().art == "stab" else 1.0)
# roh: schon auf die Stufe des Gegners umgerechnet
func erfahrung(n: int, roh := false) -> void:
	d.xp = int(d.xp) + (n if roh else roundi(n * (1.0 + 0.07 * (int(d.stufe) - 1)) * (1.0 + Gilde.bonus("xp"))))
	while int(d.xp) >= bedarf() and int(d.stufe) < Rpg.MAXSTUFE: d.xp = int(d.xp) - bedarf(); d.stufe = int(d.stufe) + 1; Rpg.held = int(d.stufe); var ap := Rpg.att_punkte(int(d.stufe)); d.punkte = int(d.punkte) + ap; d.fp = int(d.fp) + 1; d.hp = max_hp(); d.mp = max_mp(); Ton.spiel("level"); sag("Stufe %d erreicht" % d.stufe, "gross"); sag("%s und 1 Fähigkeitspunkt zu vergeben" % ("1 Attributpunkt" if ap == 1 else "%d Attributpunkte" % ap))
	geaendert.emit()
func bedarf() -> int: return 70 + 28 * int(d.stufe)
func ruf(n: int) -> void: d.ruf = clampi(int(d.ruf) + n, -100, 100); geaendert.emit()
func rufname() -> String:
	var r := int(d.ruf); return "Legende" if r > 70 else "Held" if r > 35 else "Beliebt" if r > 12 else "Schrecken der Täler" if r < -70 else "Mörder" if r < -35 else "Gefürchtet" if r < -12 else "Unbekannter"
func sterne(z: String) -> int:
	var k := int(d.kopfgeld[Leute.tal(z)]); return 0 if k <= 0 else 1 if k < 60 else 2 if k < 160 else 3 if k < 350 else 4 if k < 700 else 5
func verbrechen(z: String, n: int, was: String) -> void:
	z = Leute.tal(z); var alt := sterne(z); d.kopfgeld[z] = int(d.kopfgeld[z]) + n; ruf(-int(ceil(n / 14.0)))
	if sterne(z) > alt: sag("%s: Kopfgeld %d Gold" % [was, d.kopfgeld[z]], "boese")
	geaendert.emit()
func preis(k: String, kauf: bool) -> int:
	var p: float = STOFF[k][1]; var r := clampf(int(d.ruf) / 100.0, -1, 1) + 0.15 * rang("handel"); return maxi(1, roundi(p * (1.5 - 0.35 * r) * (1.0 - Gilde.bonus("preis")) if kauf else p * (0.38 + 0.12 * r)))
func genug(r: Dictionary) -> bool:
	for k in r: if hab(k) < int(r[k]): return false
	return true

# ── Aufträge ──
func haupt_text(z: String) -> String:
	var q: Dictionary = g.auftrag[z]; var s := int(d.q[z]); return q.start if s == 0 else "%s: %d / %d" % [q.count, d.n[z], q.need] if s == 1 else q.boss[1] if s == 2 else q.ret if s == 3 else "Erledigt"
func haupt_plus(z: String) -> void:
	if int(d.q[z]) != 1: return
	d.n[z] = int(d.n[z]) + 1
	if int(d.n[z]) >= int(g.auftrag[z].need): d.q[z] = 2; Ton.spiel("quest"); sag(g.auftrag[z].boss[1], "auftrag")
	geaendert.emit(); speichern()
func neben(k: String) -> int: return int(d.s.get(k, 0))
func neben_plus(k: String) -> void:
	if neben(k) != 1: return
	d.sn[k] = int(d.sn.get(k, 0)) + 1; var n := int(g.neben[k].get("need", 1))
	if int(d.sn[k]) >= n: d.s[k] = 2; Ton.spiel("quest"); sag(g.neben[k].r, "auftrag")
	geaendert.emit(); speichern()
# Aushänge: kleine wechselnde Aufträge
func aushang_neu(z: String) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = hash(z) + int(d.tag) * 77; var o := []
	var jagd: Array = {"E": [["wolf", "Wölfe", 4], ["gauner", "Gauner", 3], ["eber", "Wildschweine", 3], ["baer", "Bären", 1]], "B": [["ranke", "Rankenmonster", 3], ["wolf", "Wölfe", 3], ["eber", "Wildschweine", 4]], "D": [["skelett", "Skelette", 5], ["wolf", "Wölfe", 4]], "S": [["golem", "Glutgolems", 2], ["brand", "Brandwerfer", 3], ["skelett", "Skelette", 4]], "F": [["wolf", "Wölfe", 5], ["baer", "Bären", 2], ["skelett", "Skelette", 5]]}["E" if z == "H" else Leute.tal(z)]
	var j: Array = jagd[r.randi() % jagd.size()]; o.append({"id": "j%s%d" % [z, d.tag], "z": z, "art": "jagd", "was": j[0], "need": j[2], "n": 0, "t": "Erlege %d %s" % [j[2], j[1]], "gold": 12 + int(j[2]) * 5})
	var ks := ["eisen", "holz", "leder", "blume", "fisch", "fleisch", "kohle"]; var k: String = ks[r.randi() % ks.size()]; var m := r.randi_range(3, 6); o.append({"id": "l%s%d" % [z, d.tag], "z": z, "art": "liefer", "was": k, "need": m, "n": 0, "t": "Bring %d × %s" % [m, STOFF[k][0]], "gold": 8 + int(STOFF[k][1] * m * 1.4)})
	var zz: String = ZID[(maxi(0, ZID.find(z)) + 1 + r.randi() % (ZID.size() - 1)) % ZID.size()]; o.append({"id": "b%s%d" % [z, d.tag], "z": z, "art": "brief", "was": zz, "need": 1, "n": 0, "t": "Bring einen Brief zum Aushang in %s" % W.dorf(zz).dorf, "gold": 28})
	return o
func erlegt(art: String) -> void:
	for a in d.aushang:
		if a.art == "jagd" and a.was == art and int(a.n) < int(a.need):
			a.n = int(a.n) + 1; sag("Aushang: %d / %d" % [a.n, a.need], "auftrag")
