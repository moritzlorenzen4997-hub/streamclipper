class_name Rpg
# Rollenspielregeln: Attribute, Fähigkeiten, Gegenstände, Schmiedekunst. Nur Daten und reine Funktionen, der Spielstand liegt in S.
const MAXSTUFE := 50
# Je Stufe ein Attributpunkt, auf jeder fünften zwei. Wie hoch ein einzelnes Attribut darf, wächst mit der Stufe
static func att_punkte(stufe: int) -> int: return 2 if stufe % 5 == 0 else 1
static func att_max(stufe: int) -> int: return 8 + int(stufe / 2.0)
const ATT := {
	"kraft": ["Kraft", "Hiebe mit Schwert, Axt, Kolben und Speer treffen härter."],
	"geschick": ["Geschick", "Bogenschüsse, kritische Treffer und etwas mehr Tempo."],
	"zaeh": ["Zähigkeit", "Mehr Leben und bessere Abwehr."],
	"geist": ["Geist", "Stärkere Zauber und mehr Schattenkraft."],
	"glueck": ["Glück", "Bessere Beute, mehr Gold, seltenere Funde."]}
const HERKUNFT := {
	"soeldner": {"n": "Söldner", "i": "Hat für jeden gekämpft, der pünktlich zahlte. Also selten.", "att": {"kraft": 3, "zaeh": 1}, "waffe": "schwert"},
	"jaeger": {"n": "Waldläufer", "i": "Redet lieber mit Bäumen. Die fragen nicht nach.", "att": {"geschick": 3, "glueck": 1}, "waffe": "bogen"},
	"hexer": {"n": "Schattenlehrling", "i": "Von der Akademie geflogen. Durch die Wand.", "att": {"geist": 3, "geschick": 1}, "waffe": "stab"},
	"schmied": {"n": "Schmiedekind", "i": "Aufgewachsen zwischen Funken und Flüchen.", "att": {"zaeh": 3, "kraft": 1}, "waffe": "hammer"},
	"gluecks": {"n": "Glückspilz", "i": "Überlebt seit Jahren aus Versehen.", "att": {"glueck": 3, "zaeh": 1}, "waffe": "speer"}}
# Seltenheit: Name, Farbe, Faktor
const Q := [["Gewöhnlich", Color(0.80, 0.78, 0.74), 1.0], ["Gut", Color(0.42, 0.80, 0.36), 1.10], ["Selten", Color(0.32, 0.58, 1.0), 1.22], ["Episch", Color(0.72, 0.38, 1.0), 1.36], ["Legendär", Color(1.0, 0.62, 0.16), 1.55]]
const SLOT := {"waffe": "Waffe", "helm": "Kopf", "brust": "Brust", "haende": "Hände", "stiefel": "Stiefel", "ring": "Ring", "amulett": "Amulett"}
# Waffengrundformen: Modell, Schaden, Tempo, Reichweite, Kampfart (hieb, stich, bogen, stab), Attribut
const WAFFE := {
	"schatten": {"n": "Schattenklinge", "m": "", "s": 15.0, "t": 1.0, "r": 2.5, "art": "hieb", "att": "kraft", "i": "Dein Säbel. Er brennt, wenn du es willst."},
	"schwert": {"n": "Schwert", "m": "w_spatha", "s": 16.0, "t": 1.05, "r": 2.5, "art": "hieb", "att": "kraft", "i": "Schlicht, schnell, ehrlich.", "rez": {"metall": 4, "holz": 1, "leder": 1}},
	"falcata": {"n": "Falcata", "m": "w_falcata", "s": 14.0, "t": 1.25, "r": 2.3, "art": "hieb", "att": "geschick", "i": "Leicht und sehr schnell.", "rez": {"metall": 3, "leder": 2}},
	"axt": {"n": "Doppelaxt", "m": "w_doppelaxt", "s": 23.0, "t": 0.78, "r": 2.5, "art": "hieb", "att": "kraft", "i": "Langsam, aber es bleibt selten jemand stehen.", "rez": {"metall": 6, "holz": 3}},
	"breit": {"n": "Breitschwert", "m": "w_breitschwert", "s": 19.0, "t": 0.95, "r": 2.8, "art": "hieb", "att": "kraft", "i": "Große Reichweite.", "rez": {"metall": 7, "holz": 1, "leder": 2}},
	"hammer": {"n": "Streitkolben", "m": "w_streitkolben", "s": 21.0, "t": 0.85, "r": 2.3, "art": "hieb", "att": "kraft", "i": "Zerschmettert Knochen und Stein.", "rez": {"metall": 5, "holz": 2}, "gut": ["skelett", "golem", "gloeckner", "koloss"]},
	"khopesh": {"n": "Sichelschwert", "m": "w_khopesh", "s": 18.0, "t": 1.05, "r": 2.6, "art": "hieb", "att": "geschick", "i": "Krumm wie die Geschäfte des Vorbesitzers.", "rez": {"metall": 5, "leder": 2}},
	"grossaxt": {"n": "Großaxt", "m": "w_zweihandaxt", "s": 26.0, "t": 0.75, "r": 2.8, "art": "hieb", "att": "kraft", "i": "Passt durch keine Tür. Macht sich dann eine.", "rez": {"metall": 8, "holz": 4}},
	"rhomphaia": {"n": "Rhomphaia", "m": "w_rhomphaia", "s": 19.0, "t": 1.1, "r": 3.0, "art": "hieb", "att": "geschick", "i": "Lang, schlank und beleidigt schnell.", "rez": {"metall": 6, "holz": 2, "leder": 1}},
	"lang": {"n": "Langschwert", "m": "w_langschwert", "s": 20.0, "t": 1.0, "r": 2.8, "art": "hieb", "att": "kraft", "i": "Für Leute mit Manieren und langem Arm.", "rez": {"metall": 6, "holz": 1, "leder": 2}},
	"speer": {"n": "Speer", "m": "w_speer", "s": 16.0, "t": 1.05, "r": 3.7, "art": "stich", "att": "geschick", "i": "Hält Ärger auf Abstand. Trifft mehrere in einer Linie.", "rez": {"metall": 3, "holz": 4}},
	"bogen": {"n": "Bogen", "m": "w_bogen", "s": 15.0, "t": 0.95, "r": 26.0, "art": "bogen", "att": "geschick", "i": "Der dritte Schuss ist ein Fächer. Bei voller Wut brennt er.", "rez": {"holz": 6, "sehne": 2, "metall": 1}},
	"stab": {"n": "Zauberstab", "m": "w_stab", "s": 12.0, "t": 1.0, "r": 2.6, "art": "stab", "att": "geist", "i": "Schleudert kleine Schattenfunken. Zauber werden ein Viertel stärker.", "rez": {"holz": 5, "metall": 1, "essenz": 1}}}
const RUEST := {
	"helm": {"n": ["Lederkappe", "Kettenhaube", "Visierhelm", "Runenhelm"], "r": 5.0, "rez": {"metall": 2, "leder": 2}},
	"brust": {"n": ["Lederwams", "Kettenhemd", "Plattenpanzer", "Runenpanzer"], "r": 11.0, "rez": {"metall": 5, "leder": 4}},
	"haende": {"n": ["Handschuhe", "Kettenhandschuhe", "Plattenfäuste", "Runengriffe"], "r": 3.5, "rez": {"metall": 1, "leder": 3}},
	"stiefel": {"n": ["Wanderstiefel", "Beschlagene Stiefel", "Plattenschuhe", "Runenstiefel"], "r": 4.0, "rez": {"metall": 1, "leder": 4}},
	"ring": {"n": ["Kupferring", "Silberring", "Siegelring", "Runenring"], "r": 0.0, "rez": {"metall": 2, "essenz": 1}},
	"amulett": {"n": ["Anhänger", "Amulett", "Talisman", "Runenauge"], "r": 0.0, "rez": {"metall": 2, "sehne": 1, "essenz": 1}}}
# Stoffe: Name, Grundpreis, Seltenheit
const STOFF := {
	"eisen": ["Eisenerz", 8, 0], "holz": ["Holz", 3, 0], "leder": ["Leder", 7, 0], "kohle": ["Kohle", 5, 0], "sehne": ["Tiersehne", 6, 0],
	"ranke": ["Rankenfaser", 9, 1], "essenz": ["Geisteressenz", 18, 1], "silber": ["Mondsilber", 32, 1], "glut": ["Glutkern", 26, 2], "frost": ["Frostkristall", 30, 2], "sturm": ["Sturmsplitter", 34, 2],
	"schwarz": ["Schwarzerz", 60, 2], "stern": ["Sternenerz", 120, 3], "rune": ["Runenstein", 90, 3], "drache": ["Drachenherz", 400, 4],
	# magische Gegenstände: siehe RELIKT
	"hufnagel": ["Glücksnagel", 70, 1], "wolfszahn": ["Fangzahn des Leitwolfs", 90, 1], "mondhaar": ["Haar der Waldfrau", 110, 1], "wachs": ["Königinnenwachs", 150, 2], "dornherz": ["Dornenherz", 190, 2], "rabenauge": ["Rabenauge", 230, 2], "irrlicht": ["Gefangenes Irrlicht", 280, 2],
	"muenze": ["Fährmannsmünze", 320, 2], "donnerfeder": ["Donnerfeder", 420, 3], "glutauge": ["Auge des Golems", 460, 3], "urherz": ["Herz des Urgolems", 540, 3], "sternsplitter": ["Splitter eines Wunsches", 600, 3], "winter": ["Träne des Winters", 700, 3], "schuppe": ["Drachenschuppe", 900, 4],
	"fleisch": ["Fleisch", 6, 0], "fisch": ["Fisch", 7, 0], "blume": ["Heilkraut", 5, 0], "trank": ["Heiltrank", 22, 0]}
# Metalle: höchste Gegenstandsstufe, Grundseltenheit
const METALL := {"eisen": [12, 0], "silber": [22, 1], "schwarz": [34, 1], "stern": [50, 2]}
# Zauberzutaten für das Schmieden: Wirkung
const ZUTAT := {"glut": "brand", "essenz": "mana", "ranke": "saug", "frost": "frost", "sturm": "blitz", "rune": "krit", "drache": "drache"}
const EFFEKT := {
	"brand": "Setzt Gegner in Brand", "mana": "Treffer laden Schattenkraft auf", "saug": "Treffer geben Leben zurück", "frost": "Verlangsamt Getroffene", "blitz": "Blitze springen auf weitere Gegner über", "krit": "Kritische Treffer viel häufiger", "drache": "Der dritte Schlag beschwört einen größeren Feuersturm"}
# Magische Gegenstände für Waffen: ab = nötige Stufe des Helden, s = mehr Schaden, w = Werte, e = Wirkung
const RELIKT := {
	"hufnagel": {"ab": 2, "s": 0.02, "w": {"glueck": 3}, "i": "Stammt vom einzigen Pferd, das je bei einer Wette gewonnen hat."},
	"wolfszahn": {"ab": 4, "s": 0.05, "w": {"kraft": 2}, "i": "Beißt noch. Vorsicht beim Einpacken."},
	"mondhaar": {"ab": 5, "s": 0.02, "w": {"geschick": 3}, "i": "Silbern, leicht und beleidigt, wenn man es Faden nennt."},
	"wachs": {"ab": 8, "s": 0.0, "w": {"hp": 25, "zaeh": 1}, "i": "Mit königlichem Siegel. Summt leise."},
	"dornherz": {"ab": 10, "s": 0.03, "w": {"zaeh": 2}, "e": "saug", "i": "Schlägt noch. Nicht im Takt."},
	"rabenauge": {"ab": 13, "s": 0.04, "w": {"geschick": 3, "geist": 2}, "i": "Sieht, wo es wehtut."},
	"irrlicht": {"ab": 15, "s": 0.0, "w": {"geist": 4}, "e": "mana", "i": "Im Glas. Es klopft manchmal und fragt nach der Uhrzeit."},
	"muenze": {"ab": 18, "s": 0.05, "w": {"glueck": 4, "zaeh": 2}, "i": "Der Fährmann hat Wechselgeld gegeben. Niemand weiß, warum."},
	"donnerfeder": {"ab": 22, "s": 0.04, "w": {"geschick": 4}, "e": "blitz", "i": "Von einem Vogel, der schneller war als sein Schatten."},
	"glutauge": {"ab": 24, "s": 0.06, "w": {"kraft": 3}, "e": "brand", "i": "Blinzelt, wenn man nicht hinsieht."},
	"urherz": {"ab": 28, "s": 0.12, "w": {"kraft": 4}, "i": "Schwer wie eine schlechte Entscheidung."},
	"sternsplitter": {"ab": 32, "s": 0.06, "w": {"glueck": 5}, "e": "krit", "i": "Jemand hat sich etwas gewünscht. Du hast es jetzt."},
	"winter": {"ab": 36, "s": 0.06, "w": {"zaeh": 5, "hp": 30}, "e": "frost", "i": "Taut nicht. Tröstet auch nicht."},
	"schuppe": {"ab": 42, "s": 0.12, "w": {"kraft": 6, "hp": 40}, "i": "Der Drache vermisst sie. Er weiß nur noch nicht, wen er fragen muss."}}
# Waffenformen, die erst später im Spiel auftauchen: Mindeststufe
const FORM_AB := {"hammer": 3, "falcata": 4, "axt": 6, "breit": 9, "khopesh": 12, "lang": 15, "rhomphaia": 20, "grossaxt": 25}
# Werkstoffe, die Händler erst ab einer Stufe führen
const STOFF_AB := {"silber": 9, "essenz": 7, "ranke": 6, "glut": 14, "rune": 24}
const NEBEN := {"kraft": "Kraft", "geschick": "Geschick", "zaeh": "Zähigkeit", "geist": "Geist", "glueck": "Glück", "hp": "Leben", "mp": "Schattenkraft"}
const VOR := ["", "Solide", "Geschwärzte", "Verwunschene", "Sagenhafte"]
const EINZIG := {
	"dornen": {"n": "Dornenklinge", "typ": "khopesh", "e": "saug", "w": {"zaeh": 3}}, "glut": {"n": "Glutaxt", "typ": "grossaxt", "e": "brand", "w": {"kraft": 3}}, "geist": {"n": "Geisterschneide", "typ": "rhomphaia", "e": "mana", "w": {"geist": 3}},
	"koenig": {"n": "Königsklinge", "typ": "lang", "e": "krit", "w": {"kraft": 5, "glueck": 3}, "q": 4}, "hagen": {"n": "Hagens Schuldschein", "typ": "breit", "e": "saug", "w": {"kraft": 4}}, "wurzelspeer": {"n": "Wurzelstachel", "typ": "speer", "e": "saug", "w": {"geschick": 4}},
	"grafenbogen": {"n": "Ohnegrabs Bogen", "typ": "bogen", "e": "frost", "w": {"geschick": 4}}, "ofen": {"n": "Ofenhaken der Alten Schmelze", "typ": "hammer", "e": "brand", "w": {"kraft": 4}}, "honig": {"n": "Klebriger Stecken", "typ": "stab", "e": "mana", "w": {"geist": 4}},
	"aebtissin": {"n": "Schweigegelübde", "typ": "stab", "e": "frost", "w": {"geist": 5}}, "schmuggler": {"n": "Zollfreie Falcata", "typ": "falcata", "e": "krit", "w": {"geschick": 4}}, "sturmspeer": {"n": "Blitzableiter", "typ": "speer", "e": "blitz", "w": {"geschick": 5}},
	"hauer": {"n": "Onkel Borstes Hauer", "typ": "falcata", "e": "krit", "w": {"kraft": 3}}, "pinsel": {"n": "Idas großer Pinsel", "typ": "stab", "e": "mana", "w": {"geist": 3, "glueck": 2}},
	"harpune": {"n": "Knuts Harpune", "typ": "speer", "e": "frost", "w": {"kraft": 5}}, "marlene": {"n": "Marlenes Nachtlicht", "typ": "stab", "e": "brand", "w": {"geist": 5, "glueck": 2}}}

# Fähigkeiten. ast: 0 Klinge, 1 Schatten, 2 Wildnis; ab: Mindeststufe; max: Ränge; z: Zauber (belegt einen der drei Plätze)
const KOENNEN := {
	"wucht": {"n": "Wucht", "ast": 0, "ab": 1, "max": 5, "i": "Nahkampfschaden +4 % je Rang."},
	"feuersturm": {"n": "Schattenwirbel", "ast": 0, "ab": 1, "max": 5, "i": "Besiegte Gegner füllen die Wutleiste. Ist sie voll, wird der dritte Schlag zum Feuertornado. Je Rang 15 % stärker und etwas größer."},
	"standfest": {"n": "Standfest", "ast": 0, "ab": 5, "max": 3, "i": "Treffer unterbrechen dich seltener, Rüstung +6 % je Rang."},
	"blutdurst": {"n": "Blutdurst", "ast": 0, "ab": 10, "max": 3, "i": "Besiegte Gegner heilen dich um 3 % je Rang."},
	"hinrichten": {"n": "Schlusswort", "ast": 0, "ab": 16, "max": 3, "i": "Gegner unter einem Viertel Leben erleiden 15 % mehr je Rang."},
	"wirbel": {"n": "Klingentanz", "ast": 0, "ab": 8, "max": 3, "z": 1, "mp": 22, "cd": 9.0, "i": "Zauber: drei schnelle Wirbel rundum."},
	"erdschlag": {"n": "Erdspalter", "ast": 0, "ab": 27, "max": 3, "z": 1, "mp": 30, "cd": 14.0, "i": "Zauber: Der Boden bricht vor dir auf und wirft Gegner um."},
	"bolzen": {"n": "Schattenbolzen", "ast": 1, "ab": 1, "max": 5, "stufen": [1, 4, 10, 17, 25], "z": 1, "mp": 16, "cd": 0.8, "i": "Der Zauberball verfolgt sein Ziel. Ab Rang 3 explodiert er, ab Rang 5 beschädigt er Häuser."},
	"tiefe": {"n": "Tiefe Schatten", "ast": 1, "ab": 1, "max": 5, "i": "Zauberschaden +5 % je Rang."},
	"nova": {"n": "Glutkranz", "ast": 1, "ab": 4, "max": 3, "z": 1, "mp": 26, "cd": 8.0, "i": "Zauber: ein Feuerring um dich herum, der alles anzündet."},
	"frost": {"n": "Frosthauch", "ast": 1, "ab": 7, "max": 3, "z": 1, "mp": 24, "cd": 10.0, "i": "Zauber: Eis im Halbkreis vor dir, Gegner werden langsam."},
	"quelle": {"n": "Dunkle Quelle", "ast": 1, "ab": 6, "max": 3, "i": "Schattenkraft kehrt je Rang 20 % schneller zurück."},
	"blitz": {"n": "Kettenblitz", "ast": 1, "ab": 13, "max": 3, "z": 1, "mp": 32, "cd": 7.0, "i": "Zauber: springt von Gegner zu Gegner."},
	"seelensog": {"n": "Seelensog", "ast": 1, "ab": 25, "max": 3, "z": 1, "mp": 34, "cd": 16.0, "i": "Zauber: zieht Leben aus allen in der Nähe."},
	"meteor": {"n": "Sternenfall", "ast": 1, "ab": 34, "max": 3, "z": 1, "mp": 50, "cd": 24.0, "i": "Zauber: Brocken stürzen auf das Ziel. Bitte zurücktreten."},
	"schritt": {"n": "Schattenschritt", "ast": 2, "ab": 3, "max": 3, "z": 1, "mp": 14, "cd": 5.0, "i": "Zauber: ein Satz durch die Schatten, dabei unverwundbar."},
	"auge": {"n": "Scharfes Auge", "ast": 2, "ab": 1, "max": 5, "i": "Kritische Treffer +2 % je Rang."},
	"pfeile": {"n": "Pfeilmacher", "ast": 2, "ab": 2, "max": 5, "i": "Bogen- und Speerschaden +5 % je Rang."},
	"sammler": {"n": "Spürnase", "ast": 2, "ab": 4, "max": 3, "i": "Erz, Holz und Kräuter bringen je Rang eines mehr."},
	"heilung": {"n": "Atem des Waldes", "ast": 2, "ab": 6, "max": 3, "z": 1, "mp": 30, "cd": 18.0, "i": "Zauber: heilt dich und deinen Hund."},
	"handel": {"n": "Feilschen", "ast": 2, "ab": 5, "max": 3, "i": "Bessere Preise, 5 % je Rang."},
	"meister": {"n": "Meisterschmied", "ast": 2, "ab": 9, "max": 3, "i": "Geschmiedetes wird je Rang häufiger selten und zwei Stufen besser."},
	"hagel": {"n": "Pfeilhagel", "ast": 2, "ab": 23, "max": 3, "z": 1, "mp": 28, "cd": 13.0, "i": "Zauber: Schattenpfeile regnen auf das Zielgebiet."}}
# Elemente des Zauberballs, je drei Ränge
const ELEMENT := {
	"feuer": {"n": "Feuer", "ab": 2, "i": "Setzt Gegner in Brand. Ranken hassen es."},
	"wasser": {"n": "Wasser", "ab": 4, "i": "Spült Gegner weg und macht sie nass. Nasse trifft der Blitz härter."},
	"erde": {"n": "Erde", "ab": 6, "i": "Ranken fesseln den Gegner für kurze Zeit."},
	"blitz": {"n": "Blitz", "ab": 8, "i": "Lähmt den Gegner und springt auf andere über."}}
# Jeder Rang hat seine eigene Mindeststufe, damit niemand eine Fähigkeit am ersten Tag ausreizt
static func rang_ab(k: String, r: int) -> int: var l: Array = KOENNEN[k].get("stufen", []); return int(l[r - 1]) if r >= 1 and r <= l.size() else int(KOENNEN[k].ab) + maxi(0, r - 1) * (5 if int(KOENNEN[k].max) > 3 else 7)
static func elem_ab(el: String, r: int) -> int: return int(ELEMENT[el].ab) + maxi(0, r - 1) * 9
# Jeder Rang kostet so viele Punkte wie seine Zahl: der erste einen, der fünfte fünf
static func rang_preis(r: int) -> int: return maxi(1, r)
# Große Zauber verlangen Herzsplitter: Abschluss der Hauptaufträge
# Die Splitter der ersten beiden Täler schlafen noch: erst der dritte (Dunkeltal) weckt sie
const SPLITTER := {"hagel": 3, "erdschlag": 3, "seelensog": 3, "meteor": 4}
const AST := ["Klinge", "Schatten", "Wildnis"]

static func faktor(st: int) -> float: return 1.0 + 0.13 * (st - 1)
static func q_name(i: Dictionary) -> String: return Q[int(i.q)][0]
static func farbe(i: Dictionary) -> Color: return Q[int(i.q)][1]
static func voll(i: Dictionary) -> String: return "%s%s" % [i.n, " +%d" % int(i.plus) if int(i.get("plus", 0)) > 0 else ""]
static func schaden(i: Dictionary) -> float: return WAFFE[i.typ].s * faktor(int(i.st)) * Q[int(i.q)][2] * (1.0 + 0.07 * int(i.get("plus", 0))) * (1.0 + rel_s(i))
static func ruestung(i: Dictionary) -> float: return 0.0 if i.art == "waffe" else RUEST[i.art].r * faktor(int(i.st)) * Q[int(i.q)][2] * (1.0 + 0.07 * int(i.get("plus", 0)))
static func preis(i: Dictionary) -> int: return roundi((8 + 3.2 * int(i.st)) * [1.0, 1.8, 3.4, 6.5, 14.0][int(i.q)] * (1.0 + 0.2 * int(i.get("plus", 0))))
# ── Magische Gegenstände in der Waffe ──
static func rel_s(i: Dictionary) -> float:
	var s := 0.0; for k in i.get("rel", []): s += float(RELIKT[k].s)
	return s
static func plaetze(i: Dictionary) -> int: return 0 if i.art != "waffe" else 1 + int(int(i.get("plus", 0)) >= 4) + int(int(i.get("plus", 0)) >= 8)
static func wirkungen(i: Dictionary) -> Array:
	var o := []; if i.get("e", "") != "": o.append(i.e)
	for k in i.get("rel", []): var e: String = RELIKT[k].get("e", ""); if e != "" and not e in o: o.append(e)
	return o
static func rel_text(k: String) -> String:
	var r: Dictionary = RELIKT[k]; var o := []; if r.s > 0: o.append("+%d %% Schaden" % roundi(r.s * 100))
	for x in r.w: o.append("+%d %s" % [r.w[x], NEBEN[x]])
	if r.has("e"): o.append(EFFEKT[r.e])
	return ", ".join(o)
# Bester noch nicht gefundener magischer Gegenstand, der zur Stufe passt
static func relikt_fuer(st: int, hat: Array) -> String:
	var b := ""; for k in RELIKT: if int(RELIKT[k].ab) <= st + 1 and not k in hat: b = k
	return b
# Ab welcher Stufe ein Stück getragen werden kann. Selbst Geschmiedetes kennt der Held besser
static func trag_ab(i: Dictionary) -> int: return clampi(int(i.st) - (8 if i.has("eigen") else 2), 1, MAXSTUFE)
# So weit lässt sich ein Stück auf dieser Heldenstufe verbessern
static func plus_max(stufe: int) -> int: return clampi(2 + int(stufe / 4.0), 2, 10)
# Vergleichswert, damit Menüs „besser/schlechter“ zeigen können
static func wert(i: Dictionary) -> float:
	var s: float = schaden(i) * WAFFE[i.typ].t * 2.0 if i.art == "waffe" else ruestung(i) * 2.0
	for k in i.w: s += float(i.w[k]) * (0.3 if k in ["hp", "mp"] else 2.2)
	for r in i.get("rel", []): for k in RELIKT[r].w: s += float(RELIKT[r].w[k]) * (0.3 if k in ["hp", "mp"] else 2.2)
	return s + (8.0 if i.get("e", "") != "" else 0.0)
static func zeilen(i: Dictionary) -> Array:
	var o := []
	if i.art == "waffe": o.append("Schaden %d  ·  Tempo %.2f  ·  Reichweite %.1f m" % [roundi(schaden(i)), WAFFE[i.typ].t, WAFFE[i.typ].r])
	elif ruestung(i) > 0: o.append("Rüstung %d" % roundi(ruestung(i)))
	for k in i.w: o.append("+%d %s" % [int(i.w[k]), NEBEN[k]])
	if i.get("e", "") != "": o.append(EFFEKT[i.e])
	for r in i.get("rel", []): o.append("%s: %s" % [STOFF[r][0], rel_text(r)])
	return o

# Seltenheit wächst mit dem Fortschritt. Bosse und Verstecke dürfen eine Stufe darüber liegen, Episches aber nie vor 16, Legendäres nie vor 30
static func q_max(st: int) -> int: return 1 if st < 7 else 2 if st < 20 else 3 if st < 34 else 4
static func q_deckel(st: int, mehr: int) -> int: return mini(q_max(st) + mehr, 2 if st < 16 else 3 if st < 30 else 4)
# Stufe des Helden (setzt S.rechne). Funde richten sich höchstens nach ihr: was jemand findet, kann er auch tragen
static var held := 1
static func fund_st(st: int) -> int: return clampi(st, 1, held + 2)
static func wuerfle(glueck := 0.0, st := 50) -> int:
	var x := randf() * 100.0 / (1.0 + glueck * 0.015); var l := 1.0 if st >= 34 else 0.0; var e := l + (minf(5.0, 1.0 + 0.1 * st) if st >= 20 else 0.0); var s := e + (minf(14.0, 4.0 + 0.35 * st) if st >= 7 else 0.0)
	return 4 if x < l else 3 if x < e else 2 if x < s else 1 if x < s + 27.0 else 0
static func formen(st: int) -> Array: return WAFFE.keys().filter(func(k): return k != "schatten" and int(FORM_AB.get(k, 1)) <= st)
static func neu(art: String, typ: String, st: int, q: int, e := "") -> Dictionary:
	st = clampi(st, 1, MAXSTUFE); q = clampi(q, 0, 4); var i := {"u": randi() % 1000000000, "art": art, "typ": typ, "st": st, "q": q, "plus": 0, "w": {}, "e": e}
	var g: String = WAFFE[typ].n if art == "waffe" else RUEST[art].n[clampi(int(st / 12.0), 0, 3)]
	i.n = g if q == 0 else "%s · %s" % [g, VOR[q]]
	var ks := ["kraft", "geschick", "zaeh", "geist", "glueck", "hp", "mp"]; ks.shuffle()
	for n in q + (1 if art in ["ring", "amulett"] else 0): var k: String = ks[n]; i.w[k] = maxi(1, roundi((1.0 + st * 0.16) * randf_range(0.8, 1.25) * (6.0 if k in ["hp", "mp"] else 1.0)))
	if e == "" and q >= 3 and art == "waffe": i.e = ["brand", "mana", "saug", "frost", "blitz", "krit"].pick_random()
	return i
static func zufall(st: int, glueck := 0.0, minq := 0, mehr := 0) -> Dictionary:
	st = fund_st(st + randi_range(-1, 1)); var q := mini(maxi(minq, wuerfle(glueck, st)), q_deckel(st, mehr))
	if randf() < 0.42: return neu("waffe", formen(st).pick_random(), st, q)
	var a: String = RUEST.keys().pick_random(); return neu(a, a, st, maxi(q, 1) if a in ["ring", "amulett"] else q)
static func einzig(id: String, st: int) -> Dictionary:
	st = fund_st(st); var v: Dictionary = EINZIG[id]; var i := neu("waffe", v.typ, st, mini(int(v.get("q", 3)), q_deckel(st, 1)), v.e); i.n = v.n; i.w = {}; i["id"] = id
	for k in v.w: i.w[k] = int(v.w[k]) + roundi(st * 0.18)
	return i
# Kosten einer Schmiedearbeit: Stoff -> Anzahl. ziel ist ein Schlüssel aus WAFFE oder RUEST
static func kosten(ziel: String, metall: String, zutat := "") -> Dictionary:
	var r: Dictionary = (WAFFE[ziel] if WAFFE.has(ziel) else RUEST[ziel]).rez; var o := {"kohle": 1 + METALL.keys().find(metall)}
	for k in r: var n: String = metall if k == "metall" else k; o[n] = int(o.get(n, 0)) + int(r[k])
	if zutat != "": o[zutat] = int(o.get(zutat, 0)) + (1 if zutat in ["drache", "rune"] else 2)
	return o
# guete 0..1 aus dem Hammerspiel
static func schmiede(ziel: String, metall: String, zutat: String, guete: float, stufe: int, rang: int) -> Dictionary:
	var m: Array = METALL[metall]; var st := mini(int(m[0]), stufe + 1 + rang * 2); var q: int = m[1] + (1 if guete > 0.72 else 0) + (1 if randf() < 0.12 * rang + guete * 0.15 else 0) + (1 if zutat == "rune" else 2 if zutat == "drache" else 0)
	var w := WAFFE.has(ziel); var i := neu("waffe" if w else ziel, ziel, st, mini(q, q_deckel(st, 1)), ZUTAT.get(zutat, "") if w else ""); i["eigen"] = 1; return i
# Aufwerten eines vorhandenen Stücks bis +10
# Was der Schmied für seine Arbeit nimmt
static func schmiedelohn(i: Dictionary) -> int: return roundi((6 + 2.6 * int(i.st)) * (1 + int(i.get("plus", 0))))
static func aufwertung(i: Dictionary) -> Dictionary:
	var p := int(i.get("plus", 0)); var st := int(i.st); var m := "eisen" if st <= 12 else "silber" if st <= 22 else "schwarz" if st <= 34 else "stern"; var o := {m: 1 + p, "kohle": 1 + p}
	if p >= 3: o["essenz"] = p - 2
	if p >= 6: o["rune"] = p - 5
	return o
static func zerlegt(i: Dictionary) -> Dictionary:
	var st := int(i.st); var m := "eisen" if st <= 12 else "silber" if st <= 22 else "schwarz" if st <= 34 else "stern"; var o := {m: 1 + int(i.q) / 2}
	if int(i.q) >= 2: o["essenz"] = int(i.q) - 1
	if int(i.q) >= 3: o["rune"] = int(i.q) - 2
	return o
# Stufenunterschied: wie viel richtet der Held an, wie viel steckt er ein
static func austeil(gegner: int, held: int) -> float: return clampf(1.0 - 0.07 * maxi(0, gegner - held - 1), 0.15, 1.0)
static func einsteck(gegner: int, held: int) -> float: return clampf(1.0 + 0.12 * maxi(0, gegner - held - 1), 1.0, 3.2)
static func stufenfarbe(gegner: int, held: int) -> Color:
	var d := gegner - held; return Color(0.62, 0.62, 0.62) if d <= -6 else Color(0.45, 0.85, 0.40) if d <= -3 else Color(1.0, 0.86, 0.35) if d <= 2 else Color(1.0, 0.55, 0.2) if d <= 4 else Color(1.0, 0.22, 0.18)
