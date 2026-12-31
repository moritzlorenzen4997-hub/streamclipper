class_name Wesen extends Node3D
# Gegner und Tiere
const ART := {
	"gauner": {"n": "Gauner", "m": ["menschen/m_gauner1", "menschen/m_gauner2", "menschen/m_gauner3", "menschen/m_gauner4", "menschen/m_bauer1", "menschen/m_bauer4", "menschen/m_bauer5", "menschen/m_bauer7", "menschen/m_schmied"], "hp": 48, "d": 9, "v": 4.0, "r": 2.1, "au": 0.95, "xp": 15, "mensch": 1, "waffe": ["w_schwert", "w_axt", "w_keule", "w_dolch"], "schild": 0.4, "beute": {"leder": 0.3, "eisen": 0.35, "kohle": 0.2}},
	"brand": {"n": "Brandwerfer", "zone": "feuer", "kugel": "feuer", "m": ["menschen/m_gauner4", "menschen/m_gauner3"], "hp": 38, "d": 11, "v": 3.4, "r": 2.0, "au": 0.95, "xp": 17, "mensch": 1, "waffe": ["w_stab"], "wurf": 1, "beute": {"kohle": 0.7, "glut": 0.12}},
	"skelett": {"n": "Skelett", "zone": "asche", "m": ["alt/skelett", "alt/skelett2", "alt/skelett3"], "hp": 42, "d": 10, "v": 3.0, "r": 2.2, "au": 0.9, "xp": 15, "fluch": 0.3, "beute": {"essenz": 0.3, "eisen": 0.25}},
	"ranke": {"n": "Rankenmonster", "zone": "gift", "seil": "ranke", "m": ["alt/ranke"], "hp": 55, "d": 11, "v": 0.0, "r": 3.2, "au": 1.0, "xp": 16, "wurf": 1, "h": 1.6, "gr": 1.25, "beute": {"ranke": 0.9, "blume": 0.4}},
	"wolf": {"n": "Wolf", "m": ["tiere/wolf"], "hp": 36, "d": 8, "v": 5.6, "r": 1.9, "au": 0.75, "xp": 13, "h": 1.0, "beute": {"leder": 0.7, "fleisch": 0.5, "sehne": 0.4}},
	"eber": {"n": "Wildschwein", "m": ["tiere/eber"], "hp": 46, "d": 10, "v": 5.0, "r": 1.8, "au": 0.8, "xp": 12, "h": 1.0, "friedlich": 1, "beute": {"leder": 0.5, "fleisch": 1.0}},
	"baer": {"n": "Bär", "m": ["tiere/baer"], "hp": 130, "d": 18, "v": 5.0, "r": 2.5, "au": 1.1, "xp": 40, "h": 1.5, "rad": 0.7, "beute": {"leder": 1.0, "fleisch": 1.0}},
	"golem": {"n": "Glutgolem", "zone": "stein", "m": ["alt/golem"], "hp": 100, "d": 18, "v": 2.4, "r": 2.8, "au": 1.3, "xp": 30, "gr": 1.35, "h": 2.6, "rad": 0.8, "stampf": 1, "beute": {"glut": 0.4, "eisen": 0.8, "kohle": 0.6, "sturm": 0.15}},
	"graumaul": {"n": "Graumaul", "m": ["tiere/wolf"], "hp": 260, "d": 15, "v": 5.8, "r": 2.6, "au": 0.8, "xp": 90, "gr": 1.8, "h": 1.8, "rad": 0.8, "boss": 1, "beute": {"leder": 1.0}},
	"einauge": {"n": "Einauge Rolf", "m": ["menschen/m_einauge"], "hp": 240, "d": 15, "v": 4.0, "r": 2.7, "au": 0.95, "xp": 90, "gr": 1.2, "h": 2.2, "mensch": 1, "waffe": ["w_doppelaxt"], "boss": 1, "beute": {"silber": 1.0}},
	"rankenmutter": {"n": "Die Rankenmutter", "zone": "gift", "kugel": "gift", "seil": "ranke", "m": ["alt/rankenmutter"], "hp": 360, "d": 17, "v": 0.0, "r": 7.4, "au": 1.15, "xp": 120, "gr": 3.0, "h": 4.2, "rad": 2.0, "wurf": 3, "boss": 1, "beute": {"ranke": 1.0, "silber": 1.0}},
	"gloeckner": {"n": "Matthis, der Glöckner", "zone": "asche", "kugel": "asche", "m": ["alt/gloeckner"], "hp": 330, "d": 18, "v": 3.0, "r": 3.4, "au": 1.15, "xp": 120, "gr": 1.55, "h": 3.0, "rad": 0.7, "fluch": 0.35, "boss": 1, "beute": {"essenz": 1.0, "silber": 1.0}},
	"koloss": {"n": "Der Glutkoloss", "zone": "stein", "kugel": "feuer", "m": ["alt/golem"], "hp": 460, "d": 24, "v": 2.6, "r": 4.6, "au": 1.5, "xp": 170, "gr": 2.7, "h": 5.0, "rad": 1.6, "stampf": 1, "boss": 1, "beute": {"glut": 1.0, "silber": 1.0}},
	"alter": {"n": "Der Alte unter dem Berg", "zone": "stein", "kugel": "schatten", "m": ["alt/skelett3"], "hp": 520, "d": 22, "v": 3.4, "r": 3.4, "au": 1.0, "xp": 200, "gr": 1.7, "h": 3.2, "rad": 0.7, "fluch": 0.4, "boss": 1, "beute": {"silber": 1.0, "essenz": 1.0}},
	"hagen": {"n": "Der Blutige Hagen", "m": ["menschen/m_gauner3"], "hp": 230, "d": 15, "v": 4.2, "r": 2.7, "au": 0.9, "xp": 80, "gr": 1.18, "h": 2.2, "mensch": 1, "waffe": ["w_zweihandaxt"], "boss": 1, "beute": {"silber": 1.0, "eisen": 1.0}},
	"wurzel": {"n": "Die Wurzelbrut", "zone": "ranke", "kugel": "gift", "seil": "ranke", "m": ["alt/rankenmutter"], "hp": 260, "d": 15, "v": 0.0, "r": 5.6, "au": 1.1, "xp": 90, "gr": 2.0, "h": 3.0, "rad": 1.4, "wurf": 3, "boss": 1, "beute": {"ranke": 1.0, "silber": 1.0}},
	"graf": {"n": "Graf Ohnegrab", "zone": "asche", "kugel": "asche", "m": ["alt/skelett2"], "hp": 270, "d": 17, "v": 3.4, "r": 3.0, "au": 0.95, "xp": 95, "gr": 1.5, "h": 2.8, "rad": 0.6, "fluch": 0.35, "boss": 1, "beute": {"essenz": 1.0, "silber": 1.0}},
	# Endgegner der Dungeons: Züge und Phasen stehen in endgegner.gd. ton = Färbung, zone/kugel/seil = Art der Einschläge, Kugeln und Fesseln
	"grossmutter": {"n": "Graumauls Großmutter", "m": ["tiere/wolf"], "hp": 235, "d": 14, "v": 5.6, "r": 2.7, "au": 0.8, "xp": 85, "gr": 2.0, "h": 2.0, "rad": 0.9, "boss": 1, "ton": Color(1.5, 1.5, 1.6), "beute": {"leder": 1.0, "sehne": 1.0}},
	"grimbold": {"n": "Kellermeister Grimbold", "m": ["menschen/m_bauer4"], "hp": 250, "d": 15, "v": 3.6, "r": 2.6, "au": 1.0, "xp": 85, "gr": 1.32, "h": 2.4, "rad": 0.6, "mensch": 1, "waffe": ["w_keule"], "boss": 1, "zone": "feuer", "ton": Color(1.0, 0.82, 0.78), "beute": {"silber": 1.0, "trank": 1.0}},
	"borstenkoenig": {"n": "Der Borstenkönig", "m": ["tiere/eber"], "hp": 275, "d": 16, "v": 5.0, "r": 2.7, "au": 0.85, "xp": 90, "gr": 2.3, "h": 2.2, "rad": 1.0, "boss": 1, "ton": Color(0.62, 0.52, 0.50), "beute": {"leder": 1.0, "fleisch": 1.0, "silber": 1.0}},
	"honigtatze": {"n": "Mutter Honigtatze", "m": ["tiere/baer"], "hp": 300, "d": 17, "v": 4.8, "r": 3.2, "au": 1.1, "xp": 95, "gr": 1.75, "h": 2.6, "rad": 1.1, "boss": 1, "zone": "honig", "ton": Color(1.35, 1.0, 0.62), "beute": {"leder": 1.0, "silber": 1.0}},
	"suesse": {"n": "Die Süße unter dem Berg", "m": ["alt/rankenmutter"], "hp": 285, "d": 15, "v": 0.0, "r": 6.0, "au": 1.1, "xp": 95, "gr": 2.1, "h": 3.1, "rad": 1.4, "boss": 1, "zone": "honig", "kugel": "honig", "seil": "faden", "ton": Color(1.9, 1.25, 0.45), "leucht": Color(0.28, 0.14, 0.0), "beute": {"ranke": 1.0, "silber": 1.0}},
	"gaertnerin": {"n": "Die Gärtnerin", "m": ["menschen/f_5"], "hp": 290, "d": 15, "v": 3.8, "r": 2.8, "au": 0.95, "xp": 95, "gr": 1.25, "h": 2.2, "mensch": 1, "waffe": ["w_khopesh"], "boss": 1, "zone": "ranke", "seil": "ranke", "ton": Color(0.72, 1.0, 0.62), "beute": {"ranke": 1.0, "blume": 1.0, "silber": 1.0}},
	"sporenfuerst": {"n": "Der Sporenfürst", "m": ["alt/ranke"], "hp": 310, "d": 16, "v": 0.0, "r": 5.2, "au": 1.05, "xp": 105, "gr": 2.9, "h": 3.4, "rad": 1.1, "boss": 1, "zone": "sporen", "kugel": "sporen", "seil": "ranke", "ton": Color(1.25, 0.75, 1.6), "leucht": Color(0.16, 0.03, 0.24), "beute": {"ranke": 1.0, "essenz": 1.0}},
	"ertrunkene": {"n": "Die Ertrunkene", "m": ["menschen/f_3"], "hp": 300, "d": 16, "v": 3.2, "r": 2.8, "au": 1.0, "xp": 105, "gr": 1.35, "h": 2.4, "mensch": 1, "boss": 1, "zone": "wasser", "kugel": "wasser", "seil": "wasser", "geist": 0.95, "beute": {"essenz": 1.0, "silber": 1.0}},
	"aebtissin": {"n": "Äbtissin Ohnemund", "m": ["alt/skelett"], "hp": 330, "d": 17, "v": 3.0, "r": 3.0, "au": 1.0, "xp": 115, "gr": 1.6, "h": 2.9, "rad": 0.6, "fluch": 0.3, "boss": 1, "zone": "asche", "kugel": "asche", "ton": Color(0.72, 0.80, 0.98), "leucht": Color(0.0, 0.05, 0.10), "beute": {"essenz": 1.0, "silber": 1.0}},
	"leerseite": {"n": "Magister Leerseite", "m": ["menschen/m_priester"], "hp": 320, "d": 18, "v": 3.4, "r": 2.6, "au": 0.95, "xp": 120, "gr": 1.22, "h": 2.2, "mensch": 1, "waffe": ["w_stab"], "boss": 1, "zone": "seite", "kugel": "seite", "ton": Color(1.0, 0.95, 0.82), "beute": {"essenz": 1.0, "rune": 0.6}},
	"kerkergeist": {"n": "Der alte Kerkermeister", "m": ["menschen/m_gauner2"], "hp": 130, "d": 17, "v": 3.2, "r": 2.9, "au": 1.05, "xp": 95, "gr": 1.35, "h": 2.45, "rad": 0.6, "mensch": 1, "waffe": ["w_zweihandaxt"], "boss": 1, "seil": "kette", "geist": 0.9, "nurzauber": 1, "ton": Color(0.55, 0.75, 1.0), "beute": {"essenz": 1.0, "silber": 1.0}},
	"kerkermeister": {"n": "Der Kerkermeister", "m": ["menschen/m_gauner2"], "hp": 390, "d": 20, "v": 3.4, "r": 3.0, "au": 1.05, "xp": 125, "gr": 1.5, "h": 2.7, "rad": 0.7, "mensch": 1, "waffe": ["w_zweihandaxt"], "boss": 1, "seil": "kette", "ton": Color(0.62, 0.58, 0.60), "beute": {"eisen": 1.0, "silber": 1.0}},
	"schmelzer": {"n": "Der letzte Schmelzer", "m": ["menschen/m_schmied"], "hp": 420, "d": 21, "v": 3.4, "r": 3.2, "au": 1.05, "xp": 150, "gr": 1.6, "h": 2.9, "rad": 0.75, "mensch": 1, "waffe": ["w_streitkolben"], "boss": 1, "zone": "feuer", "kugel": "feuer", "stampf": 1, "ton": Color(0.55, 0.38, 0.32), "leucht": Color(0.30, 0.07, 0.0), "beute": {"glut": 1.0, "silber": 1.0}},
	"kristall": {"n": "Der Kristallwächter", "m": ["alt/golem"], "hp": 450, "d": 22, "v": 2.6, "r": 4.0, "au": 1.3, "xp": 165, "gr": 2.2, "h": 4.2, "rad": 1.3, "stampf": 1, "boss": 1, "zone": "kristall", "kugel": "kristall", "ton": Color(0.85, 0.60, 1.7), "leucht": Color(0.10, 0.02, 0.22), "beute": {"sturm": 1.0, "silber": 1.0}},
	"aufgeschoben": {"n": "Der Aufgeschobene", "m": ["alt/skelett2"], "hp": 440, "d": 22, "v": 3.4, "r": 3.2, "au": 0.95, "xp": 175, "gr": 1.65, "h": 3.0, "rad": 0.65, "boss": 1, "zone": "eis", "kugel": "eis", "ton": Color(0.70, 1.0, 1.35), "leucht": Color(0.0, 0.07, 0.14), "beute": {"frost": 1.0, "silber": 1.0}},
	"mundschenk": {"n": "Der Mundschenk des Winters", "m": ["menschen/m_adel"], "hp": 430, "d": 23, "v": 4.0, "r": 2.9, "au": 0.9, "xp": 190, "gr": 1.32, "h": 2.4, "mensch": 1, "waffe": ["w_saebel"], "boss": 1, "zone": "eis", "kugel": "eis", "ton": Color(0.70, 0.90, 1.25), "beute": {"frost": 1.0, "silber": 1.0}},
	"winterpriester": {"n": "Der Winterpriester", "m": ["alt/gloeckner"], "hp": 560, "d": 25, "v": 3.0, "r": 3.8, "au": 1.1, "xp": 240, "gr": 1.9, "h": 3.7, "rad": 0.85, "boss": 1, "zone": "eis", "kugel": "eis", "ton": Color(0.75, 1.0, 1.45), "leucht": Color(0.0, 0.06, 0.16), "beute": {"frost": 1.0, "stern": 1.0}},
	"jaeger": {"n": "Kopfgeldjäger", "seil": "kette", "m": ["menschen/m_hauptmann", "menschen/m_gauner1"], "hp": 95, "d": 14, "v": 4.4, "r": 2.3, "au": 0.85, "xp": 35, "mensch": 1, "waffe": ["w_langschwert", "w_breitschwert"], "schild": 0.5, "beute": {"eisen": 1.0, "trank": 0.5}},
	# Kleinere Bosse der Riesenhöhlen
	"altzahn": {"n": "Altzahn der Blinde", "m": ["tiere/wolf"], "hp": 250, "d": 15, "v": 5.6, "r": 2.7, "au": 0.85, "xp": 90, "gr": 1.7, "h": 1.7, "rad": 0.75, "boss": 1, "klein": 1, "ton": Color(1.7, 1.7, 1.65), "beute": {"leder": 1.0, "sehne": 1.0}},
	"pilzhirte": {"n": "Der Pilzhirte", "m": ["menschen/m_alter"], "hp": 250, "d": 15, "v": 3.4, "r": 2.7, "au": 1.0, "xp": 90, "gr": 1.3, "h": 2.4, "mensch": 1, "waffe": ["w_stab"], "boss": 1, "klein": 1, "zone": "ranke", "ton": Color(0.62, 0.95, 0.72), "beute": {"ranke": 1.0, "blume": 1.0}},
	"laternendieb": {"n": "Der Laternendieb", "m": ["menschen/m_gauner3"], "hp": 260, "d": 16, "v": 4.6, "r": 2.6, "au": 0.85, "xp": 95, "gr": 1.18, "h": 2.2, "mensch": 1, "waffe": ["w_khopesh"], "boss": 1, "klein": 1, "zone": "feuer", "kugel": "feuer", "ton": Color(1.25, 0.95, 0.6), "beute": {"glut": 1.0, "silber": 1.0}},
	"tuermer": {"n": "Der letzte Türmer", "m": ["alt/skelett2"], "hp": 270, "d": 17, "v": 3.4, "r": 3.0, "au": 0.95, "xp": 95, "gr": 1.55, "h": 2.9, "rad": 0.6, "boss": 1, "klein": 1, "zone": "asche", "beute": {"essenz": 1.0, "eisen": 1.0}},
	"reifpranke": {"n": "Reifpranke", "m": ["tiere/baer"], "hp": 290, "d": 18, "v": 4.9, "r": 3.2, "au": 0.95, "xp": 100, "gr": 1.7, "h": 2.5, "rad": 1.0, "boss": 1, "klein": 1, "zone": "eis", "ton": Color(1.75, 1.9, 2.1), "beute": {"leder": 1.0, "frost": 1.0}},
	"zapfen": {"n": "Der Zapfenbrecher", "m": ["alt/golem"], "hp": 300, "d": 19, "v": 3.0, "r": 3.2, "au": 1.05, "xp": 100, "gr": 1.15, "h": 2.8, "rad": 0.9, "stampf": 1, "boss": 1, "klein": 1, "zone": "eis", "kugel": "eis", "ton": Color(0.7, 0.95, 1.3), "beute": {"frost": 1.0, "sturm": 0.6}},
	"moosvater": {"n": "Der Moosvater", "m": ["tiere/baer"], "hp": 330, "d": 18, "v": 4.6, "r": 3.4, "au": 0.95, "xp": 160, "gr": 2.7, "h": 3.6, "rad": 1.3, "boss": 1, "ton": Color(0.46, 0.62, 0.30), "beute": {"leder": 1.0, "essenz": 1.0, "ranke": 1.0}},
	"nebelmutter": {"n": "Die Nebelmutter", "m": ["menschen/f_7"], "hp": 360, "d": 20, "v": 3.6, "r": 3.4, "au": 1.0, "xp": 200, "gr": 1.9, "h": 3.4, "rad": 0.8, "mensch": 1, "waffe": ["w_stab"], "boss": 1, "zone": "asche", "ton": Color(0.72, 0.76, 0.86), "beute": {"essenz": 1.0, "glut": 0.8, "rune": 0.8}},
	"himmelswaechter": {"n": "Der Himmelswächter", "zone": "eis", "kugel": "eis", "m": ["alt/golem"], "hp": 420, "d": 23, "v": 3.0, "r": 3.8, "au": 1.05, "xp": 240, "gr": 1.7, "h": 3.9, "rad": 1.2, "stampf": 1, "boss": 1, "ton": Color(0.62, 0.82, 1.15), "beute": {"frost": 1.0, "stern": 0.8}},
	"frostkoenig": {"n": "Der Frostkönig", "zone": "eis", "kugel": "eis", "m": ["alt/skelett3"], "hp": 620, "d": 26, "v": 3.2, "r": 4.0, "au": 1.1, "xp": 260, "gr": 2.1, "h": 3.9, "rad": 0.9, "wurf": 3, "stampf": 1, "boss": 1, "beute": {"frost": 1.0, "stern": 1.0}},
	"reh": {"n": "Reh", "m": ["tiere/reh"], "hp": 22, "v": 6.6, "tier": 1, "scheu": 14.0, "h": 1.2, "beute": {"leder": 0.8, "fleisch": 1.0, "sehne": 0.7}},
	"hase": {"n": "Hase", "m": ["tiere/hase"], "hp": 6, "v": 6.0, "tier": 1, "scheu": 8.0, "h": 0.4, "beute": {"fleisch": 1.0}},
	"fuchs": {"n": "Fuchs", "m": ["tiere/fuchs"], "hp": 14, "v": 5.6, "tier": 1, "scheu": 10.0, "h": 0.6, "beute": {"leder": 1.0}},
	"kuh": {"n": "Kuh", "m": ["tiere/kuh"], "hp": 50, "v": 3.0, "tier": 1, "zahm": 1, "h": 1.5, "beute": {"fleisch": 1.0, "leder": 1.0}, "laut": "moo"},
	"schaf": {"n": "Schaf", "m": ["tiere/schaf"], "hp": 24, "v": 3.4, "tier": 1, "zahm": 1, "h": 1.0, "beute": {"fleisch": 1.0}, "laut": "baa"},
	"ziege": {"n": "Ziege", "m": ["tiere/ziege"], "hp": 24, "v": 3.4, "tier": 1, "zahm": 1, "h": 1.0, "beute": {"fleisch": 1.0}, "laut": "baa"},
	"schwein": {"n": "Schwein", "m": ["tiere/schwein"], "hp": 28, "v": 3.4, "tier": 1, "zahm": 1, "h": 0.9, "beute": {"fleisch": 1.0}},
	"pferd": {"n": "Pferd", "m": ["tiere/pferd"], "hp": 70, "v": 7.0, "tier": 1, "zahm": 1, "h": 1.8, "beute": {"leder": 1.0}},
	"huhn": {"n": "Huhn", "m": ["tiere/huhn"], "hp": 5, "v": 3.0, "tier": 1, "zahm": 1, "h": 0.4, "beute": {"fleisch": 0.6}, "laut": "chicken"}
}
var art: String
var a: Dictionary
var fig: Figur
var hp := 1.0
var mhp := 1.0
var st := "ruhe"
var t := 0.0
var yaw := 0.0
var tempo := 0.0
var heim: Vector3
var ziel: Vector3
var cd := 1.0
var stoss := Vector3.ZERO
var h: Haupt
var tot := false
var zorn := 0.0
var platz = null            # Eintrag der Spawnliste
var phase := 0
var warn := 0.0
var rad := 0.4
var hoch := 1.8
var blitzt := 0.0
var brennt := 0.0
var knie := false
var opfer = null            # anderes Ziel als der Held
var leiche: Tod = null      # treibt die Figur nach dem Tod
var starr := 0.0            # Trefferstopp
var taumel := 0.36
var modell := ""
static var _letzt := {}      # nie zweimal hintereinander dieselbe Kleidung
var _von = null
var _wucht := 0.0
var stufe := 1
var elite := false
var langsam := 0.0
var name_ := ""
var tak: Taktik
var luft := 0.0              # Höhe über dem Boden beim Springen
var dreh := 0.0              # Körperdrehung beim Rundumschlag
var schild := false
var schock := 0.0            # vom Blitz gelähmt
var fessel := 0.0            # von Ranken gehalten
var nass := 0.0
var glut_ := 0.0             # Brandschaden je Sekunde
var _brt := 0.0
var _serie := 0              # Treffer kurz hintereinander
var _serie_t := 0.0
var bphase := 0              # Phase des Endgegners
var begonnen := false
var hilf_t := 0.0
var waffe_ := ""
var konter := false          # nach einer Parade folgt sofort der Gegenstoß
func koerper_() -> String: return "knochen" if "skelett" in modell else "stein" if "golem" in modell else "ranke" if "ranke" in modell else "asche" if "gloeckner" in modell else "mensch" if a.has("mensch") else "tier"

func _init(haupt: Haupt, k: String, p: Vector3) -> void:
	h = haupt; art = k; tak = Taktik.new(self); a = ART[k]; var gr: float = a.get("gr", 1.0); modell = a.m[(_letzt.get(k, randi()) + 1 + randi() % maxi(1, a.m.size() - 1)) % a.m.size()]; _letzt[k] = a.m.find(modell); fig = Figur.neu(modell, gr); add_child(fig); position = Vector3(p.x, W.H(p.x, p.z), p.z); heim = position; ziel = position; yaw = randf() * TAU; rad = a.get("rad", 0.42); hoch = a.get("h", 1.85)
	mhp = float(a.hp) * (1.7 if boss() else 1.0); hp = mhp; setz_stufe(int(h.kerker.th.get("st", 1)) + randi_range(-2, 0) if h.kerker and "th" in h.kerker else _draussen(W.stufe(p.x, p.z)) + (randi_range(-1, 1) if not boss() else 1)); cd = randf_range(0.8, 2.0)
	if a.has("waffe"): waffe_ = a.waffe[randi() % a.waffe.size()]; fig.gib(waffe_)
	if a.has("ton") and not a.has("nurzauber"): _toene()
	if a.has("nurzauber"): fig.geist(a.ton)
	if a.has("geist"): fig.geist_a(a.geist)
	if randf() < a.get("schild", 0.0): schild = true; fig.gib("schild_%d" % (randi() % 8), "shield")
	for m in fig.netze:
		if m.mesh:
			for s in m.mesh.get_surface_count():
				var q = m.mesh.surface_get_material(s)
				if q is BaseMaterial3D and k in ["golem", "koloss", "skelett", "ranke", "rankenmutter", "gloeckner", "alter"]: q.vertex_color_use_as_albedo = true
				if q is BaseMaterial3D and q.resource_name == "M_glut": q.emission_energy_multiplier = 2.4
	Tracht.gegner(fig, k, modell, W.ORD[W.zone(p.x, p.z)] if h.kerker == null else String(h.kerker.th.get("z", W.ORD[W.zone(h.oben.x, h.oben.z)])), stufe, elite, boss(), h.u)
	fig.spiel(_steh())

# Eigene Färbung, damit Endgegner aus demselben Modell verschieden aussehen
func _toene() -> void:
	var le: Color = a.get("leucht", Color.BLACK)
	for m in fig.netze:
		if m.mesh == null or m.name == "Kopf" and not a.has("leucht"): continue
		for i in m.mesh.get_surface_count():
			var q = m.mesh.surface_get_material(i); if not q is BaseMaterial3D: continue
			var n: BaseMaterial3D = q.duplicate(); n.albedo_color = q.albedo_color * a.ton; n.albedo_color.a = q.albedo_color.a; if le != Color.BLACK: n.emission_enabled = true; n.emission = le; n.emission_energy_multiplier = 1.0; n.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.set_surface_override_material(i, n)

# Auch in alten Gebieten wachsen die Gegner ein Stück mit: höchstens 7 Stufen über das Gebiet, immer 3 unter dem Helden
func _draussen(s: int) -> int: return s if boss() or a.has("tier") else maxi(s, mini(int(S.d.stufe) - 3, s + 7))
func setz_stufe(s: int, e := false) -> void:
	stufe = clampi(s, 1, 60); elite = e and not boss() and not a.has("tier"); mhp = float(a.hp) * (minf(3.6, 1.6 + 0.055 * stufe) * Endgegner.haerte(art, stufe).x if boss() else 1.0) * (1.0 + 0.22 * (stufe - 1)) * (2.2 if elite else 1.0) * (0.65 + 0.12 * stufe if stufe < 4 else 1.0 if a.has("tier") else 1.0 + (0.22 * clampf((stufe - 11) / 14.0, 0.0, 1.0) if boss() else 0.35 * clampf((stufe - 3) / 7.0, 0.0, 1.0))); hp = mhp; name_ = a.n
	if elite: name_ = {"gauner": "Bandenführer", "wolf": "Leittier", "skelett": "Ahnherr", "ranke": "Alte Ranke", "golem": "Urgolem", "brand": "Brandmeister"}.get(art, a.n + ", uralt"); fig.scale = Vector3.ONE * 1.16
func kraft() -> float: return (Endgegner.haerte(art, stufe).y if boss() else 1.0) * float(a.get("d", 5)) * (1.0 + 0.13 * (stufe - 1)) * (1.3 if elite else 1.0) * Rpg.einsteck(stufe, int(S.d.stufe))
# Nebenwirkung von Zaubern und Klingen
func zauber(w: String) -> void:
	if w == "feuer" or w == "brand": brennt = maxf(brennt, 2.5); glut_ = maxf(glut_, S.schaden() * 0.28)
	if w == "blitz" and not boss(): schock = maxf(schock, 0.3)
	if w == "frost": langsam = 4.0 if not boss() else 2.0
# Element des Zauberballs: e = Rang, z = Abschwächung bei Endgegnern
func element(el: String, e: int, von: Vector3, z: float) -> void:
	if tot or knie: return
	match el:
		"feuer": nass = 0.0; brennt = 3.0 + e; glut_ = maxf(glut_, S.zauberkraft() * (0.20 + 0.08 * e)); _brt = 0.0
		"blitz": schock = maxf(schock, (0.7 + 0.25 * e) * z * (1.5 if nass > 0.0 else 1.0)); _abbruch()
		"wasser": var r := position - von; r.y = 0; r = r.normalized() if r.length() > 0.2 else (position - h.held.position).normalized(); stoss = Vector3(r.x, 0, r.z) * (13.0 + 3.0 * e) * z; nass = 6.0; brennt = 0.0; langsam = maxf(langsam, 1.5 * z); _abbruch()
		"erde": if a.v > 0.0: fessel = (1.6 + 0.5 * e) * z; stoss = Vector3.ZERO; _abbruch(); h.ball.fessle(self, fessel)
func _abbruch() -> void:
	dreh = 0.0; if st in ["angriff", "aus", "block", "wurf"]: st = "jagd"; t = 0.0; cd = maxf(cd, 0.5)
func _steh() -> String: return "kampf" if a.has("mensch") and st == "jagd" else "steh"
var krit_ := false
func boss() -> bool: return a.has("boss")
func lebt() -> bool: return not tot and not knie

# wucht: 0 = gewöhnlich, 0.5 = schwerer Hieb, 1.0 = Explosion oder Blitz (schleudert)
func treffer(n: float, von: Vector3, vom_held := true, wucht := 0.0) -> void:
	if tot or knie: return
	if st == "phase": h.fx("funken", position + Vector3(0, hoch * 0.6, 0)); return
	if wucht == 0.0 and vom_held and h.held.st == "schlag" and h.held.kombo == 2 and von.distance_squared_to(h.held.position) < 1.0: wucht = 0.5
	if st == "aus" and t < 0.3 and vom_held and wucht < 0.4: return
	if st == "block" and vom_held and wucht < 0.9 and (von - position).normalized().dot(Vector3(sin(yaw), 0, cos(yaw))) > 0.2:
		h.fx("funken", position + Vector3(sin(yaw) * 0.5, hoch * 0.65, cos(yaw) * 0.5)); Ton.bei("klirr", position, 1.1); h.ui.zahl(position + Vector3(0, hoch, 0), "Abgeblockt", Color(0.80, 0.86, 0.95)); fig.ruck((position - von).normalized(), 0.7); cd = minf(cd, 0.25); t = maxf(t, 0.45); if Taktik.FECHTER.has(art): konter = true; h.held.sperre = maxf(h.held.sperre, 0.3)
		return
	_von = von; _wucht = wucht
	if art == "koloss" and vom_held and (von - position).dot(Vector3(sin(yaw), 0, cos(yaw))) < 0: n *= 1.5
	if vom_held: n *= Rpg.austeil(stufe, int(S.d.stufe))
	hp -= n; blitzt = 0.09; fig.blitz(true); zorn = 12.0; var kp := koerper_(); Ton.bei("hieb_knochen" if kp == "knochen" else "hack_stein" if kp == "stein" else "klirr" if kp == "asche" else "hieb_fleisch" if wucht >= 0.4 or krit_ else "hit", position, 1.0); h.ui.zahl(position + Vector3(randf_range(-0.3, 0.3), hoch, 0), str(roundi(n)) + ("!" if krit_ else ""), (Color(1, 0.55, 0.15) if krit_ else Color(1, 0.92, 0.6)) if vom_held else Color(0.7, 0.8, 1)); h.fx("funken" if kp in ["knochen", "stein", "asche"] else "saft" if kp == "ranke" else "blut", position + Vector3(0, hoch * 0.6, 0))
	if hp > 0.0 and a.has("mensch") and randf() < 0.45: Ton.bei("schmerz_f" if "/f_" in modell else "schmerz_m", position, 0.7)
	var r := (position - von); r.y = 0; r = r.normalized()
	if not boss() and art != "golem": stoss = r * 5.5 * (1.0 + wucht * 1.1); if (st != "angriff" or (t < 0.3 and luft <= 0.0) or wucht >= 0.4) and not _reicht(vom_held, wucht): dreh = 0.0; st = "getroffen" if not a.has("tier") else "flucht"; t = 0.0; taumel = 0.42 + 0.5 * minf(wucht, 1.0); fig.in_zeit(fig.treffclip(r), taumel)
	if hp > 0.0: starr = 0.05 + 0.05 * minf(wucht, 0.6); fig.ruck(r, (1.0 + 1.3 * wucht) * (0.35 if boss() or art == "golem" else 1.0))
	if a.has("tier") or (a.has("friedlich") and st == "ruhe"): st = "flucht" if a.has("tier") else "jagd"; t = 0.0
	if art == "einauge" and hp < mhp * 0.14: hp = 1.0; knie = true; fig.spiel("bet"); h.gnade(self); return
	if hp <= 0.0: sterben(vom_held)
	else: for q in h.wesen: if q != self and q.art == art and not q.a.has("tier") and q.st == "ruhe" and q.position.distance_to(position) < 16: q.st = "jagd"; q.zorn = 10

# Der Held hat den Hieb pariert: der Angriff bricht ab, der Gegner taumelt
func pariert(p: Vector3) -> void:
	if tot or not lebt(): return
	tak._ende(0.6, 1.0); luft = 0.0; st = "getroffen"; t = 0.0; taumel = 0.75 if boss() else 1.25; stoss = (position - p).normalized() * (1.5 if boss() or art == "golem" else 4.0); stoss.y = 0; fig.in_zeit(fig.treffclip(stoss.normalized()), taumel); fig.ruck(stoss.normalized(), 1.2)
# Nach drei schnellen Treffern befreit sich der Gegner mit einem Satz, statt im Taumeln festzuhängen
func _reicht(vom_held: bool, wucht: float) -> bool:
	if not vom_held or a.has("tier") or fessel > 0.0 or schock > 0.0: return false
	_serie = _serie + 1 if _serie_t > 0.0 else 1; _serie_t = 1.9; if _serie < 3 or wucht >= 0.4 or a.v <= 0.0 or hp <= 0.0: return false
	_serie = 0; tak.springe(position - h.held.position, 3.2); cd = 0.2; return true
func sterben(vom_held: bool, wucht := -1.0) -> void:
	if wucht < 0.0: wucht = _wucht
	tot = true; st = "tod"; t = 0.0; dreh = 0.0; if luft != 0.0: luft = 0.0; position.y = W.H(position.x, position.z)
	schock = 0.0; fessel = 0.0; fig.blitz(false); if boss(): Endgegner.gefallen(self)
	h.wesen_tot(self, vom_held)
	leiche = Tod.neu(h, self, fig, {"art": koerper_(), "yaw": yaw, "von": _von if _von != null else position - Vector3(sin(yaw), 0, cos(yaw)), "wucht": wucht, "tempo": tempo, "boss": boss(), "gr": a.get("gr", 1.0), "hoch": hoch, "modell": modell})
# haupt.gd: darf das Wesen jetzt gelöscht werden?
func fertig() -> bool: return tot and (leiche == null or leiche.fertig() or position.distance_squared_to(h.held.position) > 7225.0)

# Steht etwas im Weg, führt das Laufnetz außen herum
var _weg := PackedVector3Array()
var _wt := 0.0
var _steckt := 0.0
var _wo := Vector3.ZERO
func _um(dt: float, nach: Vector3) -> Vector3:
	_wt -= dt; _steckt -= dt
	if _weg.size() and _steckt < -1.5:
		# kommt trotz Weg nicht voran: eine Weile ohne Netz weiter
		if position.distance_to(_wo) < 1.2: _weg = PackedVector3Array(); _wt = 4.0
		_steckt = 0.0; _wo = position
	if _wt <= 0.0: _wt = randf_range(0.5, 0.9); _weg = PackedVector3Array() if Navi.frei(position, nach, rad) else Navi.weg(position, nach)
	while _weg.size() and Vector2(_weg[0].x - position.x, _weg[0].z - position.z).length() < 0.6: _weg.remove_at(0)
	return _weg[0] if _weg.size() else nach
func _geh(dt: float, nach: Vector3, v: float) -> float:
	var r := nach - position; r.y = 0; var l := r.length(); if l < 0.05: return l
	var w := atan2(r.x, r.z); var alt := position; yaw = lerp_angle(yaw, w, minf(1, dt * 7.0)); position = W.geh(position, Vector3(sin(yaw), 0, cos(yaw)) * minf(v * dt * (0.45 if langsam > 0.0 else 1.0), l), rad)
	if position.distance_to(alt) < v * dt * 0.3 and l > 1.0: yaw += (1.2 if int(heim.x) % 2 else -1.2) * dt * 9.0
	tempo = v; return l

func schritt(dt: float) -> void:
	t += dt; cd -= dt; var p: Vector3 = h.held.position; var o = opfer if opfer != null and is_instance_valid(opfer) and opfer.lebt() else null; var zp: Vector3 = o.position if o else p; var d := position.distance_to(p); var dz := position.distance_to(zp)
	if blitzt > 0.0: blitzt -= dt; if blitzt <= 0.0: fig.blitz(false)
	if tot:
		if leiche: leiche.schritt(dt)
		return
	if starr > 0.0: starr -= dt; return
	_serie_t -= dt; nass = maxf(0.0, nass - dt)
	if brennt > 0.0:
		brennt -= dt; hp -= dt * glut_; _brt -= dt; if brennt <= 0.0: glut_ = 0.0
		if hp <= 0.0: _von = null; _wucht = 0.0; sterben(true); return
		if _brt <= 0.0 and d < 40.0: _brt = 0.5; h.fx("feuer", position + Vector3(0, hoch * 0.5, 0)); h.ui.zahl(position + Vector3(randf_range(-0.3, 0.3), hoch, 0), str(maxi(1, roundi(glut_ * 0.5))), Color(1.0, 0.52, 0.16))
	if luft != 0.0 and not st in ["angriff", "aus"]: luft = move_toward(luft, 0.0, dt * 8.0)
	if schock > 0.0 and not a.has("tier"):
		schock -= dt; _brt -= dt; if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, rad); stoss = stoss.lerp(Vector3.ZERO, minf(1, dt * 9))
		position.y = W.H(position.x, position.z) + luft; fig.rotation.y = yaw + randf_range(-0.07, 0.07); fig.rotation.z = randf_range(-0.03, 0.03)
		if _brt <= 0.0 and d < 40.0: _brt = 0.17; var o1 := position + Vector3(randf_range(-0.5, 0.5), 0.2, randf_range(-0.5, 0.5)); h.zauber._bogen(randi() % 6, o1, position + Vector3(randf_range(-0.4, 0.4), hoch, randf_range(-0.4, 0.4)))
		if schock <= 0.0: fig.rotation.z = 0.0
		return
	if stoss.length_squared() > 0.05: position = W.geh(position, stoss * dt, rad); stoss = stoss.lerp(Vector3.ZERO, minf(1, dt * 9))
	if fessel > 0.0: fessel -= dt; tempo = 0.0; fig.spiel(_steh(), 1.6); fig.rotation.y = yaw + sin(Time.get_ticks_msec() * 0.02) * 0.10; position.y = W.H(position.x, position.z); fig.schritt(dt, d); return
	tempo = 0.0; if langsam > 0.0: langsam -= dt; cd += dt * 0.5
	if knie: fig.schritt(dt, d); return
	if a.has("tier"): _tier(dt, d, p)
	else: _feind(dt, d, dz, zp, o)
	fig.rotation.y = yaw + dreh; position.y = W.H(position.x, position.z) + luft
	fig.schritt(dt, d)

func _tier(dt: float, d: float, p: Vector3) -> void:
	if st != "flucht" and a.has("scheu") and d < a.scheu * (0.5 if h.held.tempo < 2.5 else 1.0): st = "flucht"; t = 0.0
	if st == "flucht":
		var r := (position - p).normalized(); _geh(dt, position + r * 6.0, a.v); fig.spiel("lauf" if fig.hat("lauf") else "geh", 1.0 if fig.hat("lauf") else 2.2); if t > 4.0 and d > 14.0: st = "ruhe"; t = 0.0
	elif st == "geh":
		if _geh(dt, ziel, 1.0) < 0.5 or t > 9.0: st = "ruhe"; t = 0.0
		fig.spiel("geh")
	else:
		if t > 0.1 and fig.akt not in ["steh", "steh2"]: fig.spiel("steh2" if fig.hat("steh2") and randf() < 0.6 else "steh")
		if t > 3.0 and randf() < dt * 0.25: st = "geh"; t = 0.0; ziel = heim + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)); if a.has("laut") and randf() < 0.3 and d < 40: Ton.bei(a.laut, position, 0.6)

func _feind(dt: float, d: float, dz: float, zp: Vector3, o) -> void:
	zorn = maxf(0.0, zorn - dt); var sicht := 17.0 if not boss() else 24.0; if a.has("friedlich"): sicht = 5.0
	if boss() and st != "ruhe" and st != "geh" and st != "heim" and h.zustand == "spiel": Endgegner.takt(self, dt, dz)
	match st:
		"phase": Endgegner.wechsel(self, dt)
		"drill": position = get_meta("platz", position); _wach(dz, 8.5)
		"ruhe":
			if t > 1.8 and a.v > 0.0 and randf() < dt * 0.5: ziel = heim + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9)); t = 0.0; st = "geh"
			fig.spiel(_steh())
			_wach(dz, sicht)
		"geh":
			fig.spiel("geh"); if _geh(dt, ziel, 1.4) < 0.6 or t > 8.0: st = "ruhe"; t = 0.0
			_wach(dz, sicht)
		"jagd":
			if (dz > 34.0 and zorn <= 0.0) or position.distance_to(heim) > 60.0 or S.d.hp <= 0.0: st = "heim"; t = 0.0; opfer = null; return
			var r: float = a.r + (0.0 if a.v > 0 else 0.0); var schau := atan2(zp.x - position.x, zp.z - position.z)
			tak.schau(dt); if st != "jagd": return
			if tak.versuche(dt, dz, zp): return
			tak.lauern(dt)
			if a.v > 0.0 and dz > r + (3.0 if not tak.frei_c or cd > 0.8 else 0.0) and not (a.has("wurf") and dz < 9.0): _geh(dt, _um(dt, zp), a.v * (1.0 if dz > 4 or _weg.size() else 0.7)); fig.spiel("kampflauf" if a.has("mensch") else "lauf", 1.0)
			elif a.v > 0.0 and (dz > r * 0.75 or cd > 0.0 or not tak.frei_c): tak.tanz(dt, dz, zp)
			else: yaw = lerp_angle(yaw, schau, minf(1, dt * 6)); fig.spiel(_steh())
		"angriff": tak.schritt(dt, dz, zp, o)
		"aus": tak.hopser(dt)
		"block":
			yaw = lerp_angle(yaw, atan2(zp.x - position.x, zp.z - position.z), minf(1, dt * 8))
			if konter and t > 0.45: konter = false; tak.beginne("konter", zp)
			elif t > tak.deckt: st = "jagd"; t = 0.0; konter = false; tak.deckt = 0.75
		"wurf":
			if phase == 0 and t > 0.5:
				phase = 1; var n: int = int(a.wurf); Ton.bei("cast", position, 0.6)
				for i in n: h.geschoss(position + Vector3(sin(yaw) * rad, hoch * 0.7, cos(yaw) * rad), yaw + (i - (n - 1) / 2.0) * 0.28, null, kraft() * 0.9 * Taktik.hart(), false, a.get("kugel", "gift" if a.get("zone", "") == "gift" else "feuer"), zp)
			if t > 1.0: st = "jagd"; t = 0.0; cd = randf_range(1.8, 3.2)
		"getroffen":
			if t > taumel + 0.01: st = "jagd"; t = 0.0; tak.pruef = 0.0
		"heim":
			fig.spiel("geh", 1.6); hp = minf(mhp, hp + dt * mhp * 0.1); if hp >= mhp: bphase = 0; begonnen = false
			_geh(dt, _um(dt, heim), 2.4); if position.distance_to(heim) < 1.5 or t > 25.0: st = "ruhe"; t = 0.0
			if zorn > 0.0 or dz < 6.0: st = "jagd"

func _wach(dz: float, sicht: float) -> void:
	if S.d.hp > 0.0 and h.zustand == "spiel" and dz < sicht and not (h.gast and not boss()):
		st = "jagd"; t = 0.0; zorn = 5.0; cd = maxf(cd, 0.4); if art == "wolf" and randf() < 0.3: Ton.bei("howl", position, 0.7)
	elif zorn > 0.0: st = "jagd"
