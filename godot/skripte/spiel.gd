extends Node
# Spielstand, Gegenstände, Aufträge, Ruf und Kopfgeld
signal meldung(t: String, art: String)
signal geaendert
const DATEI := "user://spielstand.json"
var g: Dictionary                       # Geschichte aus der ersten Fassung
var d: Dictionary
const ZID := ["E", "B", "D", "S"]
const WAFFEN := {
	"schatten": {"n": "Schattenklinge", "m": "", "s": 15.0, "t": 1.0, "r": 2.5, "i": "Dein Säbel. Er brennt, wenn du es willst.", "stufen": {"essenz": 1, "eisen": 2}},
	"schwert": {"n": "Eisenschwert", "m": "w_spatha", "s": 18.0, "t": 1.05, "r": 2.5, "i": "Schlicht, schnell, ehrlich.", "rez": {"eisen": 4, "holz": 1, "leder": 1}},
	"falcata": {"n": "Falcata", "m": "w_falcata", "s": 17.0, "t": 1.25, "r": 2.3, "i": "Leicht und sehr schnell.", "rez": {"eisen": 3, "leder": 2, "kohle": 1}},
	"axt": {"n": "Doppelaxt", "m": "w_doppelaxt", "s": 27.0, "t": 0.78, "r": 2.5, "i": "Langsam, aber es bleibt selten jemand stehen.", "rez": {"eisen": 6, "holz": 3}},
	"breit": {"n": "Breitschwert", "m": "w_breitschwert", "s": 23.0, "t": 0.95, "r": 2.8, "i": "Große Reichweite.", "rez": {"eisen": 7, "holz": 1, "leder": 2, "kohle": 2}},
	"hammer": {"n": "Streitkolben", "m": "w_streitkolben", "s": 25.0, "t": 0.85, "r": 2.3, "i": "Zerschmettert Knochen und Stein.", "rez": {"eisen": 5, "holz": 2, "kohle": 2}, "gut": ["skelett", "golem", "gloeckner", "koloss"]},
	"dornen": {"n": "Dornenklinge", "m": "w_khopesh", "s": 22.0, "t": 1.1, "r": 2.6, "i": "Jeder Treffer gibt dir etwas Leben zurück.", "rez": {"eisen": 5, "ranke": 6, "essenz": 1}, "saug": 0.12},
	"glut": {"n": "Glutaxt", "m": "w_zweihandaxt", "s": 32.0, "t": 0.85, "r": 2.8, "i": "Setzt Gegner in Brand.", "rez": {"eisen": 8, "glut": 3, "kohle": 4}, "brand": 1},
	"geist": {"n": "Geisterschneide", "m": "w_rhomphaia", "s": 29.0, "t": 1.15, "r": 3.0, "i": "Trifft, was keinen Körper hat. Lädt Schattenfeuer auf.", "rez": {"eisen": 6, "essenz": 6, "silber": 2}, "mana": 4},
	"koenig": {"n": "Königsklinge", "m": "w_langschwert", "s": 34.0, "t": 1.1, "r": 2.8, "i": "Steckte im Stein. Jetzt nicht mehr."}
}
const STOFF := {"eisen": ["Eisenerz", 8], "holz": ["Holz", 3], "leder": ["Leder", 7], "kohle": ["Kohle", 5], "ranke": ["Rankenfaser", 9], "essenz": ["Geisteressenz", 18], "glut": ["Glutkern", 26], "silber": ["Mondsilber", 32], "fleisch": ["Fleisch", 6], "fisch": ["Fisch", 7], "blume": ["Heilkraut", 5], "trank": ["Heiltrank", 22]}

func _init() -> void:
	g = JSON.parse_string(FileAccess.get_file_as_string("res://daten/geschichte.json")); neu()

func neu() -> void:
	d = {"gold": 25, "xp": 0, "stufe": 1, "hp": 100.0, "mp": 60.0, "ruf": 0, "kopfgeld": {"E": 0, "B": 0, "D": 0, "S": 0, "H": 0}, "q": {"E": 0, "B": 0, "D": 0, "S": 0}, "n": {"E": 0, "B": 0, "D": 0, "S": 0}, "s": {}, "sn": {}, "stoff": {"trank": 3, "eisen": 2, "holz": 2}, "waffen": {"schatten": 0}, "guete": {}, "waffe": "schatten", "ruestung": 0, "tal": [], "tot": {}, "pos": [], "stunde": 9.0, "tag": 1, "orte": [], "truhen": [], "kerker": [], "eier": [], "hund": false, "aushang": [], "lampen": [], "steine": [], "bluete": [], "puppe": 0, "ende": 0, "gnade": 0, "getoetet": 0, "unschuldig": 0, "opt": d.get("opt", {"qual": -1, "ton": 1.0, "musik": 0.6, "stimme": true, "schreck": true, "unschaerfe": true, "fps": false})}

func gibt() -> bool: return FileAccess.file_exists(DATEI)
func speichern() -> void:
	var f := FileAccess.open(DATEI, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d))
func laden() -> void:
	if not gibt(): return
	var x = JSON.parse_string(FileAccess.get_file_as_string(DATEI))
	if x is Dictionary:
		neu()
		for k in x: d[k] = x[k]

func sag(t: String, art := "") -> void: meldung.emit(t, art)
func max_hp() -> float: return 90.0 + 12.0 * int(d.stufe) + 14.0 * int(d.ruestung)
func max_mp() -> float: return 55.0 + 6.0 * int(d.stufe)
func hat(t: String) -> bool: return t in d.tal
func hab(k: String) -> int: return int(d.stoff.get(k, 0))
func nimm(k: String, n := 1, still := false) -> void:
	d.stoff[k] = hab(k) + n
	if not still and n > 0: sag("+%d %s" % [n, STOFF[k][0]], "fund")
	geaendert.emit()
func gold(n: int) -> void:
	d.gold = int(d.gold) + n
	if n > 0: Ton.spiel("gold"); sag("+%d Gold" % n, "gold")
	geaendert.emit()
func schaden() -> float:
	var w: Dictionary = WAFFEN[d.waffe]; var v: float = w.s * (1.0 + 0.14 * int(d.waffen[d.waffe])) * (1.0 + 0.05 * (int(d.stufe) - 1)) * (1.0 + float(d.guete.get(d.waffe, 0.0)))
	return v * (1.12 if hat("zahn") else 1.0)
func waffe() -> Dictionary: return WAFFEN[d.waffe]
func erfahrung(n: int) -> void:
	d.xp = int(d.xp) + n
	while int(d.xp) >= bedarf(): d.xp = int(d.xp) - bedarf(); d.stufe = int(d.stufe) + 1; d.hp = max_hp(); d.mp = max_mp(); Ton.spiel("level"); sag("Stufe %d erreicht" % d.stufe, "gross")
	geaendert.emit()
func bedarf() -> int: return 60 + 45 * int(d.stufe)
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
	var p: float = STOFF[k][1]; var r := clampf(int(d.ruf) / 100.0, -1, 1); return maxi(1, roundi(p * (1.5 - 0.35 * r) if kauf else p * (0.62 + 0.18 * r)))
func rez(id: String) -> Dictionary:
	var w: Dictionary = WAFFEN[id]
	if d.waffen.has(id):
		var st := int(d.waffen[id]); var r := {"eisen": 2 + st * 2, "kohle": 1 + st}
		if st >= 2: r["silber" if id == "koenig" else "glut" if id in ["glut", "axt"] else "essenz"] = st - 1
		return r
	return w.get("rez", {})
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
	var jagd: Array = {"E": [["wolf", "Wölfe", 4], ["gauner", "Gauner", 3], ["eber", "Wildschweine", 3], ["baer", "Bären", 1]], "B": [["ranke", "Rankenmonster", 3], ["wolf", "Wölfe", 3], ["eber", "Wildschweine", 4]], "D": [["skelett", "Skelette", 5], ["wolf", "Wölfe", 4]], "S": [["golem", "Glutgolems", 2], ["brand", "Brandwerfer", 3], ["skelett", "Skelette", 4]]}["E" if z == "H" else z]
	var j: Array = jagd[r.randi() % jagd.size()]; o.append({"id": "j%s%d" % [z, d.tag], "z": z, "art": "jagd", "was": j[0], "need": j[2], "n": 0, "t": "Erlege %d %s" % [j[2], j[1]], "gold": 22 + int(j[2]) * 9})
	var ks := ["eisen", "holz", "leder", "blume", "fisch", "fleisch", "kohle"]; var k: String = ks[r.randi() % ks.size()]; var m := r.randi_range(3, 6); o.append({"id": "l%s%d" % [z, d.tag], "z": z, "art": "liefer", "was": k, "need": m, "n": 0, "t": "Bring %d × %s" % [m, STOFF[k][0]], "gold": 14 + int(STOFF[k][1]) * m * 2})
	var zz: String = ZID[(ZID.find(z) + 1 + r.randi() % 3) % 4]; o.append({"id": "b%s%d" % [z, d.tag], "z": z, "art": "brief", "was": zz, "need": 1, "n": 0, "t": "Bring einen Brief zum Aushang in %s" % W.dorf(zz).dorf, "gold": 55})
	return o
func erlegt(art: String) -> void:
	for a in d.aushang:
		if a.art == "jagd" and a.was == art and int(a.n) < int(a.need):
			a.n = int(a.n) + 1; sag("Aushang: %d / %d" % [a.n, a.need], "auftrag")
