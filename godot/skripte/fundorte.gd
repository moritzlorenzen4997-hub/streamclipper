class_name Fundorte
# Kleine Überraschungen in der Welt: Fundstellen mit Belohnung, Wegweiser, Höhleneingänge, Schreckmomente.
# Eingebunden in haupt.gd: orte() -> fest, da(d), baue(h, n, d), nutze(h, d), takt(h), eingang(h, n, id)

# id: [Ort, dx, dz, Aufschrift, Reichweite]
const F := {
	"sing0": ["singst", -4.2, 1.0, "Stein berühren", 2.4], "sing1": ["singst", 3.0, -3.2, "Stein berühren", 2.4], "sing2": ["singst", -1.6, -4.0, "Stein berühren", 2.4], "sing3": ["singst", 4.4, 1.6, "Stein berühren", 2.4], "singtafel": ["singst", 0.0, 4.6, "Tafel lesen", 2.6],
	"karte1": ["jlager", 3.6, -1.4, "Fetzen Pergament ansehen", 2.6], "karte2": ["einsied", -2.6, 3.4, "Fetzen Pergament ansehen", 2.6], "karte3": ["bergboot", 2.8, 2.8, "Logbuch aufschlagen", 2.6], "schatzx": ["wagen", -40.0, 0.0, "Graben, wo das X ist", 3.0],
	"streit": ["streit", 0.0, 2.4, "Schlichten", 4.0], "mimik": ["wagen", 3.2, -2.8, "Truhe öffnen", 2.6], "frosch": ["froschk", 0.0, 4.6, "Den Frosch grüßen", 3.4], "lied": ["bruecke", -2.4, 0.0, "Der Brücke zuhören", 3.6], "scheuche": ["scheuche", 0.0, 0.0, "Vogelscheuchen zählen", 4.5],
	"knie": ["wturm", -1.6, 2.6, "Den alten Wächter ansehen", 2.8], "karton": ["kiste", -1.0, 6.0, "Kiste untersuchen", 2.6], "rohr": ["pilzring", 0.0, 0.0, "Ins Rohr schauen", 3.0], "feuer": ["glut", 0.0, 1.6, "Am Feuer rasten", 3.2], "brettsp": ["einsied", 3.4, 3.4, "Einen Zug machen", 3.0],
	"steinm": ["steinm", 0.0, 0.0, "Einen Stein auflegen", 3.0], "quelle": ["quelle", 0.0, 2.4, "Aus der Quelle trinken", 3.4], "galgen": ["galgen", 1.6, 2.2, "Den Strick abschneiden", 3.0], "floete": ["mammut", 0.0, -1.0, "Auf dem Knochen blasen", 3.2], "wuerfel": ["wuerfel", 0.0, 0.0, "Mit bloßer Hand abbauen", 3.0],
	"kessel": ["hexe", 3.4, 3.2, "In den Kessel rühren", 3.2], "honig": ["bienenb", 1.2, 1.6, "Honig nehmen", 3.4], "banner": ["schlacht", 0.0, 0.0, "Das Banner aufrichten", 3.0], "meiler": ["koehler", 0.6, -0.6, "Meiler bewachen", 3.0], "quader": ["quader", 0.0, 0.0, "Den Stein berühren", 3.2],
	"blick1": ["kraehe", 0.0, 3.4, "Ins Land schauen", 3.4], "blick2": ["warte", 0.0, 3.4, "Ins Land schauen", 3.4], "kreuz": ["wkreuz", 0.0, 1.8, "Kerze anzünden", 3.2], "wuerfeln": ["rastb", 1.6, 2.0, "Würfel werfen (5 Gold)", 3.2], "zoll": ["rasts", 1.6, 2.0, "Drei Gold Zoll zahlen", 3.2],
	"schrein": ["schrein", 0.0, 0.6, "Blumen niederlegen", 3.2], "huegel": ["huegel", 0.0, 0.0, "Das Grab betrachten", 3.2], "bett": ["huette", 2.4, 0.6, "Durchs Fenster spähen", 2.8], "schurf": ["schurf", -2.6, 0.4, "Mit der Hacke zuschlagen", 3.2], "glocke": ["kapelle", 0.0, 3.0, "Am Glockenseil ziehen", 3.2], "klopf": ["moorh", 0.4, 0.8, "Anklopfen", 3.0]
}
# bleiben auch nach dem Fund benutzbar
const IMMER := ["feuer", "steinm", "quelle", "blick1", "blick2", "wuerfeln", "kessel", "kreuz", "brettsp"]
static var _t := 0.0                # Uhr für Rufe
static var _folge := []             # zuletzt berührte singende Steine
static var _sing := -1
static var _gelesen := {}
static var _gitter := {}
static var _fest := {}              # Eingänge mit gesetzter Kollision
static var _mat: StandardMaterial3D

static func _p(ort: String, dx: float, dz: float) -> Vector3:
	var o: Dictionary = W.ort(ort)
	for i in 60:
		var a := i * 2.4; var r := sqrt(float(i)) * 0.45; var x: float = o.x + dx + cos(a) * r; var z: float = o.z + dz + sin(a) * r
		if W.frei(x, z, 0.55): return Vector3(x, W.HL(x, z), z)
	return Vector3(o.x + dx, W.HL(o.x + dx, o.z + dz), o.z + dz)
static func orte() -> Array:
	var o := []
	for k in F: if W.ort(F[k][0]).size(): o.append({"p": _p(F[k][0], F[k][1], F[k][2]), "art": "fund", "id": k, "txt": F[k][3], "t0": F[k][3], "r": F[k][4]})
	var kr: Array = W.info.get("kreuz", [])
	for i in kr.size(): o.append({"p": Vector3(kr[i][0], W.HL(kr[i][0], kr[i][1]), kr[i][1]), "art": "fund", "id": "ww%d" % i, "txt": "Wegweiser lesen", "t0": "Wegweiser lesen", "r": 2.6})
	# Tafeln an den Gebietsgrenzen und Meilensteine der Königsstraße
	var ta: Array = W.info.get("tafeln", [])
	for i in ta.size(): o.append({"p": Vector3(ta[i][0], W.HL(ta[i][0], ta[i][1]), ta[i][1]), "art": "fund", "id": "wt%d" % i, "txt": "Tafel lesen", "t0": "Tafel lesen", "r": 2.8})
	var me: Array = W.info.get("meilen", [])
	for i in me.size(): o.append({"p": Vector3(me[i][0], W.HL(me[i][0], me[i][1]), me[i][1]), "art": "fund", "id": "wm%d" % i, "txt": "Meilenstein lesen", "t0": "Meilenstein lesen", "r": 2.6})
	return o
static func _tafel(k: String) -> Array:
	# [Überschrift, Zeile, Rede]
	var z: String = W.info.tafeln[int(k.substr(2))][3]; var s: Array = W.info.stufen[z]; var n: String = W.dorf(z).name
	return [n, "empfohlen: Stufe %d bis %d" % [int(s[0]), int(s[1])], "%s. Empfohlen für Reisende der Stufe %d bis %d. %s" % [n, int(s[0]), int(s[1]), {"E": "Darunter gekritzelt: »Hier fängt jeder an. Auch die Wölfe.«", "B": "Darunter gekritzelt: »Bienen haben Vorfahrt.«", "D": "Darunter gekritzelt: »Umkehren kostet nichts. Weitergehen schon.«", "S": "Darunter gekritzelt: »Bäume sind hier kein Unterstand.«", "F": "Darunter gekritzelt: »Warm anziehen. Letzter Hinweis.«"}[z]]]
static func _hat(k: String) -> bool: return k in S.d.eier
static func da(d: Dictionary) -> bool:
	# setzt auch die Aufschrift: leer = steht noch da, lässt sich aber nicht mehr benutzen
	var k: String = d.id; var fertig := false
	match k:
		"karte1", "karte2", "karte3": if k in S.d.truhen: return false
		"schatzx": if _hat("schatz") or not ("karte1" in S.d.truhen and "karte2" in S.d.truhen and "karte3" in S.d.truhen): return false
		"karton": if _hat(k): return false
		"sing0", "sing1", "sing2", "sing3", "singtafel": fertig = _hat("singst")
		_: fertig = _hat(k) and not k in IMMER
	d["txt"] = "" if fertig else d.t0; return true

# ── Benutzen ──
static func _heute(k: String) -> bool: return int(S.d.get("weg", {}).get("fund_" + k, 0)) > int(S.d.tag)
static func _pause(k: String) -> void: S.d.get_or_add("weg", {})["fund_" + k] = int(S.d.tag) + 1
static func _lohn(h, k: String, titel: String, gold: int, stoff := {}) -> void:
	if _hat(k): return
	h._ei(k, titel); if gold > 0: S.fund(gold)
	for s in stoff: S.nimm(s, stoff[s])
	h.sichern()
static func _feind(h, art: String, p: Vector3) -> void: var w = h.setze(art, h._platz(p)); w.st = "jagd"; w.zorn = 14.0
static func nutze(h, d: Dictionary) -> void:
	var k: String = d.id; var p: Vector3 = d.p; var s := S.d; var g := func(n: String, z: Array, e := Callable()) -> void: h.ui.rede(n, z, e)
	if k.begins_with("ww"): g.call("Wegweiser", [_schild(p)]); return
	if k.begins_with("wt"): g.call("Grenztafel", [_tafel(k)[2]]); return
	if k.begins_with("wm"): var m: Array = W.info.meilen[int(k.substr(2))]; g.call("Meilenstein", ["Königsstraße. %s: %d Schritte.%s" % [m[3], int(m[4]), ["", " Darunter: »Der letzte Meilenstein hat gelogen.«", "", " Jemand hat »ungefähr« dazugeritzt."][int(k.substr(2)) % 4]]]); return
	match k:
		"sing0", "sing1", "sing2", "sing3":
			# vom größten (tiefsten) zum kleinsten Stein
			var i := int(k.right(1)); Ton.spiel("bell", 0.8, [-0.45, -0.15, 0.2, 0.6][i]); h.fx("seele", p + Vector3(0, 1.4, 0)); _folge.append(i)
			if _folge != range(_folge.size()):
				_folge = [0] if i == 0 else []; S.sag("Die Steine verstummen beleidigt.")
			elif _folge.size() == 4: _folge = []; _lohn(h, "singst", "Der Chor der Steine", 60, {"silber": 2, "essenz": 2}); Ton.spiel("level")
			else: S.sag("Ein Ton. Er bleibt in der Luft stehen.")
		"singtafel": g.call("Verwitterte Tafel", ["»Chorprobe jeden Vollmond. Die Tiefen fangen an, wie immer. Die Hohen warten, bis sie dran sind, WIE ABGESPROCHEN.«", "*Je größer der Stein, desto tiefer der Ton.*"])
		"karte1", "karte2", "karte3":
			s.truhen.append(k); Ton.stinger("fund"); var n := ["karte1", "karte2", "karte3"].filter(func(x): return x in s.truhen).size(); var t: String = {"karte1": "»… vom Wagen, der auf der Straße nach Honighag umfiel …«", "karte2": "»… vierzig Schritte. Große Schritte. Ich habe lange Beine …«", "karte3": "»… dorthin, wo abends die Sonne untergeht. Grüße, der Kapitän. PS: Bei Flut bitte Boot abholen.«"}[k]
			g.call("Schatzkarte, Teil %d von 3" % n, [t, "*Das ist nur ein Stück. Irgendwo haben ein Jäger, ein Einsiedler und ein sehr verirrter Kapitän je einen Teil.*" if n < 3 else "*Drei Teile, ein Bild: der umgestürzte Wagen, vierzig Schritte nach Westen, ein X.*"], func(_a): S.erfahrung(10); h.sichern())
		"schatzx":
			Ton.spiel("dig"); h.fx("staub", p); g.call("Unter dem X", ["*Die Schaufel trifft auf Holz. Du öffnest die Kiste.*", "»Glückwunsch! Der wahre Schatz waren die Wege, die du unterwegs …«", "*Du drehst den Zettel um.* »… Scherz. Er liegt darunter.«"], func(_a):
				_lohn(h, "schatz", "Das X auf der Karte", 180, {"silber": 3})
				S.gib_item(Rpg.neu("waffe", "falcata", int(s.stufe) + 1, 2)); h.sichern())
		"streit":
			g.call("Zwei Skelette", ["»ICH war zuerst tot!« — »Du? Du hast noch gezuckt, da lag ich schon seit einer Stunde!«", "»Frag den da. Der lebt, der ist neutral.«", ["*Zwei Paar leere Augenhöhlen sehen dich an.*", ["Der Linke. Eindeutig.", 1], ["Der Rechte. Er riecht älter.", 2], ["Ihr seid beide sehr schön tot.", 3]]], func(a):
				if int(a) == 3: _lohn(h, "streit", "Diplomatie unter Toten", 40, {"essenz": 3}); S.ruf(3); S.sag("»Das hat noch nie jemand zu uns gesagt.«")
				else: _lohn(h, "streit", "Schiedsspruch mit Folgen", 15); S.sag("»SCHIEBUNG!«", "boese"); _feind(h, "skelett", p + Vector3(3.0 if int(a) == 1 else -3.0, 0, 0)))
		"mimik":
			if not _gelesen.has(k): _gelesen[k] = 1; Ton.spiel("klirr"); h.held.schaden(6.0, p); S.sag("Die Truhe hat zugebissen.", "boese"); h.held.wackel = 0.8; return
			g.call("Die Truhe", ["*Sie sieht dich an. Truhen sollten das nicht können.*", ["*Aus dem Schlüsselloch kommt ein Knurren.*", ["Ihr ein Stück Fleisch geben", 1], ["Den Deckel aufreißen", 2], ["Sehr langsam zurückgehen", 0]]], func(a):
				if int(a) == 1 and S.hab("fleisch") + S.hab("fisch") > 0: S.nimm("fleisch" if S.hab("fleisch") > 0 else "fisch", -1); _lohn(h, "mimik", "Eine Truhe zum Liebhaben", 90, {"silber": 1}); S.sag("Sie rülpst einen Beutel Gold aus.")
				elif int(a) == 1: S.sag("Du hast weder Fleisch noch Fisch. Sie merkt das.")
				elif int(a) == 2: h.held.schaden(14.0, p); h.fx("blut", p + Vector3(0, 0.8, 0)); _lohn(h, "mimik", "Zahnabdrücke am Unterarm", 45, {"eisen": 2}); for i in 2: _feind(h, "gauner", p + Vector3(5 - i * 9, 0, 6)))
		"frosch":
			g.call("Der Froschkönig", ["»Quak. Verzeihung. Seine Majestät Quak der Erste.«", "»Die Leute glauben, ein Kuss macht mich zum Prinzen. Ich WAR Prinz. Vier Stunden Protokoll am Tag. Dann fand ich eine Hexe, die gut verhandelt.«", ["»Also bitte. Kein Kuss. Aber eine Fliege hätte ich genommen.«", ["Ihn trotzdem küssen", 1], ["Sich tief verbeugen", 2], ["Eine Biene aus Honighag versprechen", 3]]], func(a):
				if int(a) == 1: S.d.mp = S.max_mp(); _lohn(h, "frosch", "Majestätsbeleidigung", 10, {"trank": 1}); S.sag("Er schmeckt nach Teich. Dir ist angenehm schwindlig.")
				else: _lohn(h, "frosch", "Audienz im Tümpel", 70 if int(a) == 2 else 45, {"silber": 1}); S.ruf(2)
				Ton.spiel("roll", 0.5, 0.5))
		"lied":
			g.call("Die summende Brücke", ["*Unter den Bohlen summt es. Als du stehen bleibst, hört es auf.* »Oh. Publikum.«", "»Ich bin eine Brücke. Früher wohnte unter mir jemand, der Rätsel stellte. Er ist ausgezogen. Die Rätsel hat er dagelassen.«", ["»Was hat ein Bett und schläft nie?«", ["Ein Wirt", 0], ["Ein Fluss", 1], ["Ein Neugeborenes", 2]]], func(a): _raetsel2(h, int(a), p))
		"scheuche":
			var n: int = _gelesen.get(k, 0); _gelesen[k] = n + 1
			if n == 0: g.call("Vogelscheuchen", ["*Vier Stück. Sie stehen im Kreis, als hättest du sie bei etwas unterbrochen.*", "*Kein einziger Vogel weit und breit. Gute Arbeit.*"])
			elif n == 1: g.call("Vogelscheuchen", ["*Eins, zwei, drei, vier …*", "*… fünf.*"]); _vogel(h, d)
			else: gesicht(h, "menschen/m_alter"); _lohn(h, k, "Die fünfte Scheuche", 50, {"leder": 3}); S.sag("Es sind wieder vier.")
		"knie": g.call("Alter Wächter", ["*Ein Skelett in Wachrüstung, bequem an die Mauer gelehnt. Im Knie steckt ein Pfeil.*", "*In sein Schild ist geritzt:* »Früher: Abenteurer. Jetzt: Tor bewachen. Morgen: mal sehen.«"], func(_a): _lohn(h, k, "Berufswechsel", 25, {"eisen": 3}))
		"karton":
			var n: int = _gelesen.get(k, 0); _gelesen[k] = n + 1
			if n < 2: g.call("Eine Kiste", [["*Eine gewöhnliche Kiste. Sie atmet flach.*", "*Du könntest schwören, sie stand eben noch woanders.*"][n]])
			else: Ton.stinger("fund"); h.fx("staub", p); g.call("Eine Kiste", ["»Verdammt.« *Unter der Kiste kommt ein Mann mit Stirnband hervor.* »Vierzehn Jahre bin ich so durch die Lager geschlichen. Vierzehn!«", "»Du hast nichts gesehen. Hier, fürs Nichtssehen.«"], func(_a): _lohn(h, k, "Nur eine Kiste", 75, {"trank": 2}))
		"rohr":
			g.call("Ein grünes Rohr", ["*Es ragt mitten im Pilzkreis aus der Erde. Von unten kommt Musik, sehr fröhlich, sehr kurz, immer wieder von vorn.*", ["*Am Rand klebt ein einzelnes Schnurrbarthaar.*", ["Hineinklettern", 1], ["Eine Münze einwerfen", 2], ["Lieber nicht", 0]]], func(a):
				if int(a) == 1: S.sag("Du passt nicht hinein. Es war wohl für jemand Kleineren."); Ton.spiel("roll"); _lohn(h, k, "Falsche Rohrgröße", 8, {"blume": 2})
				elif int(a) == 2 and int(s.gold) > 0: S.d.gold = int(s.gold) - 1; Ton.spiel("gold", 1.0, 0.5); _lohn(h, k, "Hundert Münzen später", 100))
		"feuer":
			g.call("Das letzte Feuer", ["*Ein Schwert steckt in der Asche. Der Boden ist von vielen Knien blank gescheuert.*", "*Jemand hat Namen in den Fels geritzt. Hinter jedem eine Strichliste. Manche sind sehr lang.*"], func(_a):
				_lohn(h, k, "Noch ein Versuch", 0, {"essenz": 1}); S.d.hp = S.max_hp(); S.d.mp = S.max_mp(); h.held.fluch = 0.0; h.fx("feuer", p + Vector3(0, 0.6, -1.4)); Ton.spiel("cast", 0.7); S.sag("Du rastest. Irgendwo stehen alle wieder auf, die du erschlagen hast. Nur so ein Gefühl."); h.sichern())
		"brettsp":
			if _heute(k): S.sag("Dein Gegner denkt noch nach."); return
			var n := int(s.get("zug", 0)) + 1; s["zug"] = n; _pause(k); Ton.spiel("ui")
			if n >= 3: _lohn(h, k, "Matt in drei Tagen", 80, {"silber": 1}); if n == 3: g.call("Ein Brettspiel", ["*Dein König steht frei, seiner nicht. Auf dem Tisch liegt ein Beutel und ein Zettel:* »Gut gespielt. Ich bin übrigens seit elf Jahren tot. Revanche?«"]); return
			g.call("Ein Brettspiel", ["*Zwei Stühle, ein angefangenes Spiel. Niemand da. Du ziehst einen Turm.*" if n == 1 else "*Jemand hat geantwortet. Der Staub auf dem Stuhl ist unberührt. Du ziehst den Läufer.*", "*Vielleicht schaust du morgen wieder vorbei.*"])
		"steinm":
			if _heute(k): S.sag("Für heute hält der Turm. Nicht atmen."); return
			var n := int(s.get("stein", 3)) + 1; _pause(k); s["stein"] = n if n < 9 else 3; _neu_bauen(h, d); Ton.spiel("hit", 0.5)
			if n == 5: _lohn(h, k, "Einer geht noch", 35, {"eisen": 2})
			elif n >= 9: Ton.spiel("boom", 0.5); h.fx("staub", p); S.sag("Er fällt. Er fällt immer. Du fängst neu an."); S.erfahrung(20)
			else: S.sag("%d Steine. Es wackelt ein bisschen." % n)
		"quelle":
			if _heute(k): S.sag("Die Quelle murmelt: »Morgen wieder.«"); return
			_pause(k); S.d.hp = S.max_hp(); h.held.fluch = 0.0; h.fx("heil", h.held.position + Vector3(0, 1, 0)); Ton.spiel("potion")
			if _hat(k): S.sag("Kalt, klar, ein wenig besserwisserisch.")
			else: g.call("Murmelquelle", ["*Sie murmelt wirklich. Wenn man das Ohr hinhält, sind es Einkaufslisten.*"], func(_a): _lohn(h, k, "Drei Eier, ein Laib Brot", 0, {"blume": 4}))
		"galgen":
			Ton.spiel("ghost", 0.7); g.call("Der Galgenbaum", ["*Der Strick ist leer. Er schwingt trotzdem.*", "»Ich war es auch nicht«, *sagt jemand hinter dir.* »Hier war es irgendwie nie jemand. Das hätte auffallen können.«"], func(_a): gesicht(h, "menschen/m_bauer4"); S.ruf(4); _lohn(h, k, "Kasimirs Vetter", 20, {"essenz": 2}))
		"floete":
			Ton.spiel("roar", 0.9, -0.4); h.held.wackel = 0.9; g.call("Mammutknochen", ["*Der Knochen gibt einen Ton von sich, den du eher in den Füßen hörst als in den Ohren.*", "*Weit weg, sehr weit weg, antwortet etwas.*", "*Du beschließt, das nicht noch einmal zu machen.*"], func(_a): _lohn(h, k, "Antwort aus dem Norden", 30, {"leder": 3, "essenz": 1}))
		"wuerfel":
			var n: int = _gelesen.get(k, 0) + 1; _gelesen[k] = n; Ton.spiel("dig", 0.7, 0.1 * n); h.fx("staub", p + Vector3(0, 0.6, 0))
			if n < 4: S.sag(["Ein Würfel. Aus Erde. Mit perfekten Kanten.", "Ein Riss.", "Noch ein Riss. Deine Faust wundert sich."][n - 1])
			else: _lohn(h, k, "Handarbeit", 16, {"holz": 4, "kohle": 2}); S.sag("Nachts sollte man hier besser eine Hütte haben.")
		"kessel":
			if _hat(k) and S.hab("blume") < 2: S.sag("Der Kessel will zwei Heilkräuter."); return
			g.call("Der Kessel", ["*Er blubbert, obwohl kein Feuer brennt. Am Rand steht:* »Umrühren. NICHT probieren. Ja, du.«", ["*Es riecht nach Pfefferminz und Fehlentscheidung.*", ["Probieren", 1], ["Zwei Heilkräuter hineinwerfen (hast %d)" % S.hab("blume"), 2], ["Weggehen", 0]]], func(a):
				if int(a) == 1: h.held.fluch = 6.0; h.held.wackel = 1.0; S.d.mp = S.max_mp(); Ton.spiel("potion", 1.0, -0.3); _lohn(h, k, "Probiert", 0, {"essenz": 2}); S.sag("Du schmeckst Farben. Vor allem Lila.")
				elif int(a) == 2 and S.hab("blume") >= 2: S.nimm("blume", -2); S.nimm("trank", 1); Ton.spiel("potion"); h.fx("saft", p + Vector3(0, 1, 0)); _lohn(h, k, "Rezept der Hexe", 0, {"trank": 1})
				elif int(a) == 2: S.sag("Zu wenig Heilkraut."))
		"honig":
			g.call("Der Bienenbaum", ["*Der ganze Stamm summt. Tausend kleine Stimmen, eine Meinung.*", ["*Aus einem Spalt läuft Honig.*", ["Langsam hineingreifen und sich entschuldigen", 1], ["Beherzt zupacken", 2], ["Nur zuhören", 0]]], func(a):
				if int(a) == 1: _lohn(h, k, "Höflichkeit zahlt sich aus", 20, {"trank": 3})
				elif int(a) == 2: h.held.schaden(16.0, p); _lohn(h, k, "Sechsundvierzig Stiche", 0, {"trank": 2}); S.sag("Sie haben eine sehr einheitliche Meinung.", "boese")
				else: S.sag("Es klingt wie ein Lied. Es geht um Blumen. Es geht immer um Blumen."))
		"banner":
			Ton.spiel("ghost", 0.6); h.fx("seele", p + Vector3(0, 1.5, 0)); g.call("Das alte Schlachtfeld", ["*Du richtest die Fahne auf. Der Wind dreht sich, als hätte jemand lange die Luft angehalten.*", "»Haben wir gewonnen?«, *fragt es von überall.*", ["*Was sagst du ihnen?*", ["Ja. Ihr könnt nach Hause.", 1], ["Es weiß niemand mehr, worum es ging.", 2]]], func(a):
				if int(a) == 1: S.ruf(6); _lohn(h, k, "Feierabend nach hundert Jahren", 60, {"essenz": 3}); for i in 3: h.fx("seele", p + Vector3(i * 3 - 3, 1, 2))
				else: _lohn(h, k, "Die unbequeme Wahrheit", 60, {"eisen": 5}); for i in 3: _feind(h, "skelett", p + Vector3(cos(i * 2.1) * 6, 0, sin(i * 2.1) * 6)))
		"meiler": g.call("Köhlerei", ["*Der Meiler glimmt. Auf einem Brett steht:* »Bin kurz weg. Wer das liest, passt auf. NICHT EINSCHLAFEN.«", "*Darunter elf andere Handschriften:* »Bin auch kurz weg.«"], func(_a): h.u.stunde = fmod(h.u.stunde + 1.0, 24.0); _lohn(h, k, "Vertretung der Vertretung", 15, {"kohle": 6}))
		"quader":
			Ton.spiel("cast", 0.8, -0.5); h.fx("schatten", p + Vector3(0, 1.6, 0)); g.call("Der glatte Stein", ["*Schwarz, glatt, warm. Kein Werkzeug der Täler macht solche Kanten.*", "*Ein Affe hätte jetzt vermutlich eine große Idee. Du hast eine mittlere.*"], func(_a): _lohn(h, k, "Eine mittlere Idee", 0, {"silber": 2}); S.erfahrung(60); S.d.mp = S.max_mp())
		"blick1", "blick2":
			if _heute(k): S.sag("Morgen ist die Sicht vielleicht besser."); return
			var l: Array = W.info.poi.filter(func(o): return not o.id in s.orte and not o.has("geheim")); l.sort_custom(func(a, b): return Vector2(a.x - p.x, a.z - p.z).length_squared() < Vector2(b.x - p.x, b.z - p.z).length_squared()); var n := []
			for o in l.slice(0, 3): s.orte.append(o.id); n.append(o.name)
			_pause(k); g.call("Aussicht", ["*Du kletterst hinauf und siehst dich um. Kein Heuhaufen zum Hineinspringen, also steigst du auch wieder hinunter.*", "*Du erkennst: %s.*" % ", ".join(n) if n.size() else "*Du kennst hier jeden Stein.*"], func(_a): _lohn(h, k, "Weitblick", 0); S.erfahrung(15); h.sichern())
		"kreuz":
			if _heute(k): S.sag("Die Kerze brennt noch."); return
			_pause(k); h.fx("heil", p + Vector3(0, 1.2, 0)); S.ruf(1); S.sag("Für alle, die abgebogen sind."); _lohn(h, k, "Ein Licht am Weg", 12)
		"wuerfeln":
			if int(s.gold) < 5: S.sag("Ohne Einsatz kein Glück."); return
			S.d.gold = int(s.gold) - 5; var a := randi_range(1, 6) + randi_range(1, 6); var b := randi_range(1, 6) + randi_range(1, 6); Ton.spiel("klirr", 0.4, 0.5); s["wurf"] = int(s.get("wurf", 0)) + 1
			if a > b: S.fund(10); S.sag("Du: %d. Der leere Becher: %d. Gewonnen." % [a, b])
			elif a == b: S.fund(5); S.sag("Beide %d. Der Becher rückt ein Stück näher." % a)
			else: S.sag("Du: %d. Der leere Becher: %d. Er kichert." % [a, b])
			if int(s.wurf) == 6: _lohn(h, k, "Gegen niemanden gespielt", 30)
		"zoll":
			if int(s.get("zoll", 0)) == 0:
				if int(s.gold) < 3: S.sag("Nicht einmal drei Gold. Die Schranke seufzt."); return
				S.d.gold = int(s.gold) - 3; s["zoll"] = int(s.tag); Ton.spiel("gold"); g.call("Zollhaus", ["*Kein Zöllner. Nur ein Kasten mit Schlitz und ein Schild:* »Ehrliche Reisende werfen drei Gold ein. Unehrliche auch, wir haben nur kein Personal.«"])
			elif int(s.tag) <= int(s.zoll): S.sag("Bezahlt ist bezahlt. Bescheid folgt.")
			else: g.call("Bescheid", ["»Sehr geehrte Person, die Straße ist seit 60 Jahren zollfrei. Wir erstatten den Betrag nebst Zinsen und bitten, uns nicht zu verklagen.«"], func(_a): _lohn(h, k, "Rückerstattung", 63))
		"schrein":
			if S.hab("blume") < 1: S.sag("Du hast gerade kein Heilkraut dabei."); return
			S.nimm("blume", -1); h.fx("heil", p + Vector3(0, 1.4, 0)); S.ruf(3); g.call("Schrein am Hang", ["*Du legst eine Blume zu den anderen. Sie sind alle frisch. Hier war seit Jahren niemand.*"], func(_a): _lohn(h, k, "Frische Blumen", 0, {"silber": 1}); S.d.hp = S.max_hp())
		"huegel":
			g.call("Hügelgrab", ["*Drei Steine, ein Name, den der Regen gefressen hat. Zwischen den Platten schimmert etwas.*", ["*Es wäre so einfach.*", ["Hineingreifen", 1], ["Den Stein gerade rücken und gehen", 2]]], func(a):
				if int(a) == 1: S.ruf(-4); _lohn(h, k, "Finger im Grab", 70, {"silber": 1}); gesicht(h, "menschen/m_priester"); for i in 2: _feind(h, "skelett", p + Vector3(5 - i * 10, 0, 4))
				else: S.ruf(4); _lohn(h, k, "Ordnung muss sein", 0, {"essenz": 2}); S.sag("»Danke«, sagt der Hügel. »Das hat dreihundert Jahre genervt.«"))
		"bett":
			var n: int = _gelesen.get(k, 0); _gelesen[k] = n + 1
			if n == 0: g.call("Verlassene Jagdhütte", ["*Ein Bett, ein Stuhl, ein Teller. Das Bett ist gemacht. Der Staub liegt überall, nur nicht auf dem Kissen.*"]); return
			Ton.spiel("fluester", 0.8); g.call("Verlassene Jagdhütte", ["*Das Bett ist leer.*", "*Der Stuhl ist weg.*"], func(_a): gesicht(h, "menschen/f_7"); _lohn(h, k, "Jemand wohnt hier", 40, {"leder": 4}))
		"schurf":
			var n: int = _gelesen.get(k, 0) + 1; _gelesen[k] = n; Ton.spiel("amboss", 0.8, 0.08 * n); h.fx("funken", p + Vector3(0, 0.6, -1.0)); h.held.wackel = 0.2
			if n >= 5: _lohn(h, k, "Fünf Schläge weiter", 10, {"silber": 2, "eisen": 4}); S.sag("Einen Schlag vor der Ader hat der Letzte aufgegeben.")
			else: S.sag(["Stein.", "Mehr Stein.", "Stein, aber beleidigt.", "Es klingt hohl."][n - 1])
		"glocke":
			var n: int = _gelesen.get(k, 0) + 1; _gelesen[k] = n; Ton.spiel("bell", 1.0, -0.2); h.fx("seele", p + Vector3(0, 2.5, 0))
			if n < 3: S.sag(["Die Glocke hängt nicht mehr. Sie läutet trotzdem.", "Auf den Bänken rückt jemand zusammen."][n - 1])
			else: g.call("Vergessene Kapelle", ["*Beim dritten Schlag ist die Kapelle für einen Atemzug ganz: Dach, Kerzen, volle Bänke.*", "*Dann wieder Himmel. Auf der vordersten Bank liegt ein Beutel für die Kollekte. Du bist die Kollekte.*"], func(_a): _lohn(h, k, "Volles Haus", 66, {"trank": 1}); S.d.hp = S.max_hp(); S.ruf(3))
		"klopf":
			var n: int = _gelesen.get(k, 0) + 1; _gelesen[k] = n; Ton.spiel("hit", 0.7, -0.4)
			if n == 1: S.sag("Du klopfst. Nichts.")
			elif n == 2: S.sag("Du klopfst. Es klopft zurück."); h.get_tree().create_timer(0.7).timeout.connect(func(): Ton.bei("hit", p, 1.2, -0.5))
			else: g.call("Haus im Moor", ["»Wer ist da?«, *fragt die Tür.*", ["*Du überlegst.*", ["Ich.", 1], ["Niemand.", 2]]], func(a): _lohn(h, k, "Klopf, klopf", 45, {"essenz": 2}); S.sag("»Ich? Ich bin doch hier drin!« Stille. Dann ein Beutel durch den Türspalt." if int(a) == 1 else "»Gott sei Dank«, sagt die Tür."))

static func _raetsel2(h, a: int, p: Vector3) -> void:
	if a != 1: S.sag("Die Brücke seufzt in Moll. »Komm wieder, wenn du an Flüssen warst.«"); Ton.spiel("rumble", 0.4); return
	h.ui.rede("Die summende Brücke", [["»Und: Je mehr du davon wegnimmst, desto größer wird es. Was ist es?«", ["Schulden", 0], ["Hunger", 2], ["Ein Loch", 1]]], func(b):
		if int(b) == 1: Ton.spiel("level", 0.8); _lohn(h, "lied", "Das Lied der Brücke", 85, {"silber": 1}); h.fx("seele", p); S.sag("Sie summt wieder. Eine Strophe über dich ist auch dabei.")
		else: S.sag("»Nah dran. Aber du stehst noch auf mir, also sei froh.«"))

# ── Regelmäßiger Takt (alle 0,33 s): Rufe, Gesumm, schleichende Kisten ──
static func takt(h) -> void:
	if h.kerker != null or h.zustand != "spiel": return
	_t -= 0.33; var p: Vector3 = h.held.position
	if _sing >= 0:
		_sing -= 1
		if _sing % 2 == 0 and _sing < 8: Ton.bei("bell", p + Vector3(0, 0, -6), 0.16, [0.6, 0.2, -0.15, -0.45][_sing / 2])
	for d in h.dinge:
		if d.art != "fund" or not d.has("n3"): continue
		var l: float = d.p.distance_to(p)
		if d.id == "karton" and l > 3.2 and l < 16.0 and (d.p - p).normalized().dot(Vector3(sin(h.held.kyaw + PI), 0, cos(h.held.kyaw + PI))) < 0.1:
			var q: Vector3 = d.p + (p - d.p).normalized() * 0.5; if W.frei(q.x, q.z, 0.4): q.y = W.HL(q.x, q.z); d.p = q; d.n3.position = q; d.n3.rotation.y = atan2(p.x - q.x, p.z - q.z); h.fest_machen(d)
		if _t > 0.0 or l > 13.0 or d.txt == "": continue
		match d.id:
			"streit": _t = 5.0; h.ui.ruf(d.n3.get_child(randi() % 2), ["Ich war zuerst tot!", "Zähl doch die Würmer!", "Du warst schon immer langsam.", "Mein Schädel ist älter!"][randi() % 4])
			"frosch": _t = 7.0; h.ui.ruf(d.n3, ["Quak. Wir sind amüsiert.", "Knien ist freiwillig.", "Quak."][randi() % 3])
			"singtafel": _t = 14.0; _sing = 8
			"lied": _t = 9.0; Ton.bei("ghost", d.p, 0.25, 0.5); h.ui.ruf(d.n3, "♪ Hmm hm hmmm ♪")
			"mimik": _t = 12.0; Ton.bei("growl", d.p, 0.3, 0.4)
			"klopf", "bett": _t = 16.0; Ton.bei("fluester", d.p, 0.6)

# ── Schreckmomente (abschaltbar) ──
static func gesicht(h, figur := "menschen/k_4") -> void:
	# ein Geistergesicht direkt vor der Kamera, wie bei den Geistern im Dunkeltal
	if not S.d.opt.schreck or h.spuk != null: return
	var f := Figur.neu(figur); f.geist(Color(0.55, 0.75, 1)); h.add_child(f); f.spiel("steh"); f.geist_a(0); f.position = h.held.position; h.spuk = {"n": f, "a": f.position, "b": f.position, "t": 0.0, "jagd": true, "x": 3}; h.ui.schreck = 1.0; h.held.wackel = 1.1; Ton.stinger("schreck1"); Input.vibrate_handheld(300)
static func schreck(h, k: Kerker, art: String, p: Vector3) -> void:
	# "dunkel": Fackeln gehen aus, dann steht etwas vor dir; "wand": ein Skelett bricht aus der Wand bei p
	if not S.d.opt.schreck: return
	var hd = h.held; var baum: SceneTree = h.get_tree()
	if art == "wand":
		Ton.bei("boom", p, 0.8, 0.3); h.fx("staub", p + Vector3(0, 1.2, 0)); hd.wackel = 0.7; h.ui.schreck = 0.5; var w = h.setze("skelett", p, true); w.st = "jagd"; w.zorn = 20.0; w.cd = 1.2; Ton.bei("klirr", p, 1.2, -0.3); return
	var licht := k.licht; var fk := k.fackeln.duplicate(); Ton.spiel("ghost", 0.7, -0.4); k.licht = Color(0.05, 0.05, 0.08); k.fackeln.clear()
	for s in k.scheine: s.visible = false
	await baum.create_timer(1.7).timeout
	if not is_instance_valid(k) or h.kerker != k: return
	Ton.spiel("fluester", 1.0); await baum.create_timer(1.1).timeout
	if not is_instance_valid(k) or h.kerker != k: return
	var v := Vector3(sin(hd.kyaw + PI), 0, cos(hd.kyaw + PI)); var q: Vector3 = hd.position + v * 2.6
	for i in 8: if k.wand(q + Vector3(0, 1, 0)): q = hd.position + v.rotated(Vector3.UP, i * 0.8) * 2.2
	k.licht = licht; k.fackeln.assign(fk)
	for s in k.scheine: s.visible = true
	var w = h.setze("skelett", q, true); w.yaw = atan2(hd.position.x - q.x, hd.position.z - q.z); w.st = "jagd"; w.zorn = 20.0; w.cd = 1.4; Ton.stinger("schreck1"); h.ui.schreck = 0.8; hd.wackel = 1.1; Input.vibrate_handheld(250)

# ── Aussehen ──
static func _stoff() -> StandardMaterial3D:
	if _mat == null: _mat = StandardMaterial3D.new(); _mat.vertex_color_use_as_albedo = true; _mat.vertex_color_is_srgb = true; _mat.roughness = 0.88
	return _mat
static var _mats: StandardMaterial3D
static func _steinstoff() -> StandardMaterial3D:
	if _mats == null: _mats = StandardMaterial3D.new(); _mats.vertex_color_use_as_albedo = true; _mats.vertex_color_is_srgb = true; _mats.roughness = 0.72; _mats.albedo_texture = load("res://assets/boden/fels.webp"); _mats.albedo_color = Color(2.1, 2.1, 2.1); _mats.normal_enabled = true; _mats.normal_texture = load("res://assets/boden/fels_n.webp"); _mats.normal_scale = 1.8; _mats.uv1_triplanar = true; _mats.uv1_scale = Vector3.ONE * 0.55
	return _mats
static func _uneben(v: PackedVector3Array, ix: PackedInt32Array) -> PackedVector3Array:
	# Oberfläche mit Rauschen verbiegen und die Normalen neu berechnen
	var ra := FastNoiseLite.new(); ra.frequency = 0.9; ra.fractal_octaves = 3
	for i in v.size(): var p := v[i]; var a := Vector3(p.x, 0, p.z); v[i] += Vector3(ra.get_noise_3dv(p * 1.4), 0, ra.get_noise_3dv(p * 1.4 + Vector3(9, 4, 2))) * (0.20 + 0.25 * a.length())
	var n := PackedVector3Array(); n.resize(v.size()); 
	for i in range(0, ix.size(), 3): var k := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]]); for j in 3: n[ix[i + j]] += k
	for i in v.size(): n[i] = n[i].normalized()
	return n
static func netz(name: String, teile: Array) -> Mesh:
	# mehrere Grundkörper zu einem Netz mit Eckfarben; [Form, Farbe, Größe, Lage, Drehung]
	if _gitter.has(name): return _gitter[name]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for t in teile:
		var g: Vector3 = t[2]; var m: PrimitiveMesh
		match t[0]:
			"k": m = BoxMesh.new(); m.size = Vector3.ONE
			"z": m = CylinderMesh.new(); m.top_radius = 0.5; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 10; m.rings = 0
			"c": m = CylinderMesh.new(); m.top_radius = 0.02; m.bottom_radius = 0.5; m.height = 1.0; m.radial_segments = 8; m.rings = 0
			"t": m = TorusMesh.new(); m.inner_radius = 0.38; m.outer_radius = 0.5; m.rings = 14; m.ring_segments = 6
			_: m = SphereMesh.new(); m.radius = 0.5; m.height = 1.0; m.radial_segments = 12; m.rings = 7
		var a := m.get_mesh_arrays(); var b := Basis.from_euler(t[4] if t.size() > 4 else Vector3.ZERO); var o := v.size(); var av: PackedVector3Array = a[0]; var an: PackedVector3Array = a[1]
		for i in av.size(): v.append(b * (av[i] * g) + t[3]); n.append((b * (an[i] / g)).normalized()); c.append(t[1])
		for i in a[12]: ix.append(o + i)
	var fels := name.begins_with("tropf"); if fels: n = _uneben(v, ix)
	var f := []; f.resize(Mesh.ARRAY_MAX); f[0] = v; f[1] = n; f[3] = c; f[12] = ix; var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f); r.surface_set_material(0, _steinstoff() if fels else _stoff()); _gitter[name] = r; return r
static func _rohr(punkte: Array, r0: float, r1: float, f: Color) -> Array:
	# gebogener, spitz zulaufender Stab als Kette von Zylindern
	var o := []
	for i in punkte.size() - 1:
		var a: Vector3 = punkte[i]; var b: Vector3 = punkte[i + 1]; var r := lerpf(r0, r1, float(i) / (punkte.size() - 1)); var q := Quaternion(Vector3.UP, (b - a).normalized()); o.append(["z", f, Vector3(r * 2, a.distance_to(b) * 1.12, r * 2), (a + b) * 0.5, Basis(q).get_euler()])
	return o
static func tropfstein(f: Color) -> Array:
	# gewachsene Säule: gestapelte, leicht versetzte Wülste, in der Mitte schmal
	var o := []
	for i in 13: var y := i * 0.36; var g := 0.5 + 1.15 * pow(absf(y - 2.0) / 2.2, 1.7); o.append(["s", f * (0.8 + 0.3 * fmod(i * 0.61, 1.0)), Vector3(g, 0.74, g * 0.92), Vector3(0.05 * sin(i * 1.9), y, 0.05 * cos(i * 2.6)), Vector3(0, i * 0.7, 0)])
	o.append(["c", f * 0.9, Vector3(0.6, 1.2, 0.6), Vector3(0.75, 0.55, 0.35)]); o.append(["c", f * 0.8, Vector3(0.45, 0.8, 0.45), Vector3(-0.65, 0.35, 0.5)]); return o
static func _an(n: Node3D, m: Mesh, p := Vector3.ZERO, rot := 0.0, s := 1.0, weit := 80.0) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.position = p; i.rotation.y = rot; i.scale = Vector3.ONE * s; i.visibility_range_end = weit; n.add_child(i); return i
static func _neu_bauen(h, d: Dictionary) -> void:
	if d.has("n3"): for c in d.n3.get_children(): c.queue_free()
	if d.has("n3"): baue(h, d.n3, d); h.fest_machen(d)
static func _vogel(h, d: Dictionary) -> void:
	if d.has("n3"): var v: Vector3 = (h.held.position - d.p); v.y = 0; var q: Vector3 = v + Vector3(sin(h.held.kyaw), 0, cos(h.held.kyaw)) * 2.2; _an(d.n3, _scheuche(), q, atan2(-q.x, -q.z) + PI, 1.05)
static func _scheuche() -> Mesh:
	var h := Color(0.25, 0.17, 0.1); return netz("scheuche", [["k", h, Vector3(0.09, 2.0, 0.09), Vector3(0, 1.0, 0)], ["k", h, Vector3(1.5, 0.08, 0.08), Vector3(0, 1.42, 0), Vector3(0, 0, 0.06)], ["c", Color(0.34, 0.22, 0.2), Vector3(0.75, 1.05, 0.5), Vector3(0, 1.08, 0)], ["k", Color(0.36, 0.24, 0.2), Vector3(1.15, 0.24, 0.2), Vector3(0, 1.4, 0), Vector3(0, 0, 0.06)], ["s", Color(0.72, 0.6, 0.4), Vector3(0.34, 0.4, 0.34), Vector3(0, 1.78, 0)], ["z", Color(0.2, 0.15, 0.12), Vector3(0.62, 0.04, 0.62), Vector3(0, 1.93, 0), Vector3(0.1, 0, 0.08)], ["c", Color(0.2, 0.15, 0.12), Vector3(0.36, 0.42, 0.36), Vector3(0.02, 2.12, 0), Vector3(0.1, 0, 0.12)], ["k", Color(0.05, 0.03, 0.03), Vector3(0.05, 0.06, 0.03), Vector3(-0.07, 1.82, 0.16)], ["k", Color(0.05, 0.03, 0.03), Vector3(0.05, 0.06, 0.03), Vector3(0.07, 1.82, 0.16)], ["k", Color(0.05, 0.03, 0.03), Vector3(0.18, 0.025, 0.03), Vector3(0, 1.69, 0.155), Vector3(0, 0, 0.12)]])
static func _himmelsr(v: Vector2) -> String: return ["Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten", "Norden", "Nordosten"][posmod(roundi(v.angle() / (PI / 4)), 8)]
static func _ziele(p: Vector3) -> Array:
	# bis zu vier Orte in verschiedenen Richtungen, Nahes und Dörfer zuerst
	var l := []; var o := []
	for q in W.info.poi: if not q.has("geheim") and not q.has("boss"): var v := Vector2(q.x - p.x, q.z - p.z); if v.length() > 20 and v.length() < 380: l.append([v.length() * (0.6 if q.has("weiler") or q.has("dungeon") else 1.0), v, q.name])
	for z in W.info.zonen: var v := Vector2(z.v[0] - p.x, z.v[1] - p.z); if v.length() < 520: l.append([v.length() * 0.45, v, z.dorf])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for e in l: if o.size() < 4 and not o.any(func(x): return absf(x[1].angle_to(e[1])) < 0.75): o.append(e)
	return o
static func _schild(p: Vector3) -> String:
	var o := []
	for z in _ziele(p): o.append("%s: %d Schritte, %s" % [z[2], roundi(z[1].length() / 10.0) * 10, _himmelsr(z[1])])
	return "\n".join(o)

static func baue(h, n: Node3D, d: Dictionary) -> void:
	var k: String = d.id; var u = h.u; var holz := Color(0.27, 0.19, 0.12); var stein := Color(0.5, 0.48, 0.45); var bein := Color(0.78, 0.73, 0.62); var schein := func(c: Color, g: float, p: Vector3) -> void: var l: Node3D = u.leuchtpunkt(c, g); l.position = p; n.add_child(l)
	if k.begins_with("wm"):
		var m: Array = W.info.meilen[int(k.substr(2))]; var l := Label3D.new(); l.text = "%s\n%d" % [m[3], int(m[4])]; l.font = h.ui.f2; l.font_size = 40; l.pixel_size = 0.0032; l.outline_size = 0; l.modulate = Color(0.08, 0.07, 0.06); l.double_sided = false; l.shaded = true; l.visibility_range_end = 14.0; var b := Basis(Vector3.UP, float(m[2])); l.position = b * Vector3(0, 1.05, 0.56); l.basis = b; n.add_child(l); return
	if k.begins_with("wt"):
		var t: Array = _tafel(k); var b := Basis(Vector3.UP, float(W.info.tafeln[int(k.substr(2))][2]))
		_an(n, netz("tafel", [["k", holz, Vector3(0.14, 2.5, 0.14), Vector3(-1.0, 1.25, 0)], ["k", holz, Vector3(0.14, 2.5, 0.14), Vector3(1.0, 1.25, 0)], ["k", Color(0.2, 0.14, 0.09), Vector3(2.3, 1.05, 0.07), Vector3(0, 1.75, 0)], ["k", holz * 0.8, Vector3(2.6, 0.1, 0.5), Vector3(0, 2.52, 0)]]), Vector3.ZERO, b.get_euler().y, 1.0, 120.0)
		for z in [[t[0], 1.95, 60, 0.0052], [t[1], 1.52, 40, 0.0050]]: var l := Label3D.new(); l.text = z[0]; l.font = h.ui.f2; l.font_size = z[2]; l.pixel_size = minf(z[3], 2.1 / maxf(1.0, h.ui.f2.get_string_size(z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z[2]).x)); l.outline_size = 0; l.modulate = Color(0.95, 0.87, 0.66); l.double_sided = false; l.shaded = false; l.visibility_range_end = 34.0; l.position = b * Vector3(0, z[1], 0.045); l.basis = b; n.add_child(l)
		return
	if k.begins_with("ww"):
		var t := [["k", holz, Vector3(0.13, 2.5, 0.13), Vector3(0, 1.25, 0)], ["c", holz * 0.8, Vector3(0.26, 0.2, 0.26), Vector3(0, 2.58, 0)]]; var y := 2.28; var z := _ziele(d.p)
		for e in z: var w: float = -e[1].angle(); var b := Basis(Vector3.UP, w); t.append(["k", Color(0.42, 0.31, 0.2), Vector3(1.3, 0.24, 0.05), Vector3(0, y, 0) + b * Vector3(0.6, 0, 0.09), Vector3(0, w, 0)]); t.append(["k", Color(0.42, 0.31, 0.2), Vector3(0.17, 0.17, 0.05), Vector3(0, y, 0) + b * Vector3(1.25, 0, 0.09), (b * Basis(Vector3.BACK, PI / 4)).get_euler()]); y -= 0.31
		_an(n, netz(k, t)); y = 2.28
		for e in z:
			var b := Basis(Vector3.UP, -e[1].angle())
			for s in [1.0, -1.0]: var l := Label3D.new(); l.text = e[2]; l.font = h.ui.f2; l.font_size = 40; l.pixel_size = minf(0.0042, 1.12 / maxf(1.0, h.ui.f2.get_string_size(e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x)); l.outline_size = 0; l.modulate = Color(0.10, 0.06, 0.03); l.double_sided = false; l.shaded = true; l.visibility_range_end = 16.0; l.position = Vector3(0, y, 0) + b * Vector3(0.6, 0, 0.09 + 0.03 * s); l.basis = b * Basis(Vector3.UP, 0.0 if s > 0 else PI); n.add_child(l)
			y -= 0.31
		return
	match k:
		"sing0", "sing1", "sing2", "sing3":
			var i := int(k.right(1)); _an(n, u.modell("dinge/standing_stones"), Vector3.ZERO, i * 1.3, [1.75, 1.35, 1.0, 0.65][i], 120.0); if not _hat("singst"): schein.call(Color(0.5, 0.8, 1.0, 0.35), 1.3, Vector3(0, [2.4, 1.9, 1.4, 1.0][i], 0))
		"singtafel": _an(n, netz(k, [["k", stein, Vector3(1.0, 0.7, 0.12), Vector3(0, 0.6, 0), Vector3(-0.35, 0, 0)], ["k", stein * 0.8, Vector3(0.7, 0.5, 0.3), Vector3(0, 0.2, -0.08)], ["k", stein * 0.6, Vector3(0.7, 0.03, 0.02), Vector3(0, 0.72, 0.03), Vector3(-0.35, 0, 0)], ["k", stein * 0.6, Vector3(0.6, 0.03, 0.02), Vector3(0, 0.6, 0.075), Vector3(-0.35, 0, 0)]]))
		"karte1", "karte2", "karte3": _an(n, u.modell("dinge/crate_a"), Vector3.ZERO, 0.4, 0.8); _an(n, netz("karte", [["k", Color(0.85, 0.75, 0.52), Vector3(0.36, 0.015, 0.28), Vector3(0, 0.51, 0), Vector3(0, 0.5, 0)], ["k", Color(0.6, 0.15, 0.1), Vector3(0.12, 0.02, 0.025), Vector3(0.04, 0.515, 0), Vector3(0, 1.1, 0)], ["k", Color(0.6, 0.15, 0.1), Vector3(0.12, 0.02, 0.025), Vector3(0.04, 0.515, 0), Vector3(0, -0.4, 0)]])); schein.call(Color(1, 0.85, 0.4, 0.4), 1.1, Vector3(0, 0.7, 0))
		"schatzx": _an(n, netz(k, [["k", Color(0.55, 0.1, 0.07), Vector3(2.0, 0.05, 0.3), Vector3(0, 0.04, 0), Vector3(0, 0.8, 0)], ["k", Color(0.55, 0.1, 0.07), Vector3(2.0, 0.05, 0.3), Vector3(0, 0.05, 0), Vector3(0, -0.75, 0)]])); schein.call(Color(1, 0.8, 0.4, 0.5), 1.6, Vector3(0, 0.5, 0))
		"streit":
			for s in [-1.0, 1.0]: var f := Figur.neu("alt/skelett" if s < 0 else "alt/skelett2"); n.add_child(f); f.position = Vector3(s * 1.5, 0, 0.3); f.rotation.y = -s * PI / 2; f.spiel("steh", 1.0); f.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		"mimik": h._truhe(n, false); if not _hat(k): _an(n, netz(k, _zaehne(bein)))
		"frosch":
			var g := Color(0.28, 0.5, 0.16); var hell := Color(0.62, 0.68, 0.36); var au := Color(0.95, 0.8, 0.2); var t := [["s", g, Vector3(0.62, 0.46, 0.66), Vector3(0, 0.3, 0), Vector3(-0.35, 0, 0)], ["s", hell, Vector3(0.48, 0.34, 0.4), Vector3(0, 0.24, 0.16)], ["s", g, Vector3(0.52, 0.3, 0.42), Vector3(0, 0.5, 0.2)], ["k", Color(0.15, 0.22, 0.08), Vector3(0.34, 0.015, 0.02), Vector3(0, 0.46, 0.405)]]
			for s in [-1.0, 1.0]: t += [["s", g, Vector3(0.17, 0.17, 0.17), Vector3(s * 0.16, 0.66, 0.24)], ["s", Color(0.95, 0.85, 0.3), Vector3(0.11, 0.12, 0.07), Vector3(s * 0.16, 0.67, 0.31)], ["k", Color(0.02, 0.02, 0.02), Vector3(0.07, 0.025, 0.02), Vector3(s * 0.16, 0.67, 0.345)], ["s", g * 0.85, Vector3(0.3, 0.26, 0.5), Vector3(s * 0.34, 0.16, -0.08)], ["s", g * 0.9, Vector3(0.14, 0.34, 0.14), Vector3(s * 0.24, 0.16, 0.3)], ["s", g * 0.85, Vector3(0.24, 0.06, 0.26), Vector3(s * 0.28, 0.04, 0.42)]]
			t.append(["z", au, Vector3(0.24, 0.07, 0.24), Vector3(0, 0.71, 0.12)]); for i in 5: t.append(["c", au, Vector3(0.07, 0.12, 0.07), Vector3(cos(i * 1.2566) * 0.1, 0.79, 0.12 + sin(i * 1.2566) * 0.1)])
			t.append(["z", Color(0.42, 0.4, 0.37), Vector3(1.5, 0.16, 1.3), Vector3(0, 0.0, 0.05)]); _an(n, netz(k, t), Vector3(0, 0.06, 0), PI, 1.25)
			_teich(n, h, "froschk", 5.4)
		"lied":
			var o: Dictionary = W.ort("bruecke"); var m := Vector3(o.x - d.p.x, 0, o.z - d.p.z); var t := []
			for i in 15: var x := -4.9 + i * 0.7; var y: float = W.HL(o.x + x, o.z) - d.p.y; t.append(["k", Color(0.34, 0.25, 0.16) * (0.85 + 0.3 * fmod(i * 0.37, 1.0)), Vector3(0.62, 0.09, 2.7), m + Vector3(x, y + 0.05, 0), Vector3(0, 0.03 * (i % 3 - 1), 0)])
			for s in [-1.3, 1.3]:
				for i in 4: var x := -4.6 + i * 3.07; t.append(["k", holz, Vector3(0.14, 1.9, 0.14), m + Vector3(x, W.HL(o.x + x, o.z) - d.p.y + 0.1, s)])
				t.append(["k", Color(0.36, 0.27, 0.18), Vector3(9.8, 0.1, 0.09), m + Vector3(0, W.HL(o.x, o.z) - d.p.y + 0.98, s), Vector3(0, 0, atan2(W.HL(o.x + 4.6, o.z) - W.HL(o.x - 4.6, o.z), 9.2))])
			_an(n, netz(k, t), Vector3.ZERO, 0.0, 1.0, 120.0)
		"scheuche": for i in 4: var a := i * PI / 2 + 0.4; var q := Vector3(cos(a), 0, sin(a)) * 3.0; q.y = W.HL(d.p.x + q.x, d.p.z + q.z) - d.p.y; _an(n, _scheuche(), q, atan2(-q.x, -q.z), 0.95 + 0.07 * i, 110.0)
		"knie": _an(n, u.modell("dinge/skeleton_propped"), Vector3.ZERO, 0.0, 1.1); var m := _an(n, u.modell("dinge/w_pfeil"), Vector3(0.05, 0.62, 0.32), 0.0, 1.0); m.rotation = Vector3(2.5, 0.3, 0); var s := _an(n, u.modell("dinge/schild_5"), Vector3(0.75, 0.55, 0), 0.2, 1.1); s.rotation.x = -0.25
		"karton": var m := _an(n, u.modell("dinge/crate_a"), Vector3(0, 0.72, 0), 0.0, 1.25); m.rotation.x = PI; _an(n, netz(k, [["k", Color(0.02, 0.02, 0.02), Vector3(0.42, 0.09, 0.02), Vector3(0, 0.42, 0.385)], ["s", Color(1, 1, 0.9), Vector3(0.07, 0.07, 0.03), Vector3(-0.09, 0.42, 0.395)], ["s", Color(1, 1, 0.9), Vector3(0.07, 0.07, 0.03), Vector3(0.09, 0.42, 0.395)]]))
		"rohr": var g := Color(0.10, 0.52, 0.16); _an(n, netz(k, [["z", g, Vector3(1.25, 1.1, 1.25), Vector3(0, 0.5, 0)], ["z", g * 1.15, Vector3(1.55, 0.42, 1.55), Vector3(0, 1.15, 0)], ["z", Color(0.01, 0.02, 0.01), Vector3(1.2, 0.02, 1.2), Vector3(0, 1.365, 0)]]))
		"feuer":
			var o: Dictionary = W.ort("glut"); var m := Vector3(o.x - d.p.x, W.HL(o.x, o.z) - d.p.y, o.z - d.p.z); var w := _an(n, u.modell("dinge/w_langschwert"), m + Vector3(0, 0.95, 0), 0.5, 1.2); w.rotation = Vector3(PI, 0.5, 0.08); schein.call(Color(1, 0.5, 0.15, 0.8), 2.2, m + Vector3(0, 0.45, 0)); schein.call(Color(1, 0.75, 0.3, 0.9), 0.9, m + Vector3(0, 0.3, 0))
		"brettsp":
			var o: Dictionary = W.ort("einsied"); var t := []; var x: float = o.x + 3.6; var z: float = o.z + 1.6; var m := Vector3(x - d.p.x, W.HL(x, z) - d.p.y + 0.8, z - d.p.z)
			for i in 16: t.append(["k", Color(0.75, 0.62, 0.4) if (i / 4 + i) % 2 else Color(0.2, 0.13, 0.08), Vector3(0.15, 0.03, 0.15), m + Vector3((i % 4 - 1.5) * 0.15, 0.02, (i / 4 - 1.5) * 0.15)])
			for i in 5: t.append(["c", Color(0.9, 0.85, 0.7) if i < 3 else Color(0.12, 0.1, 0.1), Vector3(0.08, 0.17 + 0.05 * (i % 2), 0.08), m + Vector3([-0.22, -0.07, 0.08, 0.22, 0.07][i], 0.12, [-0.22, 0.07, -0.08, 0.22, 0.2][i])])
			_an(n, netz(k, t), Vector3.ZERO, 0.0, 1.0, 40.0)
		"steinm":
			var z := int(S.d.get("stein", 3)); var t := []; var y := 0.0
			for i in z: var g := 0.95 * pow(0.84, i); var hh := 0.34 * pow(0.92, i); t.append(["s", stein * (0.8 + 0.25 * fmod(i * 0.61, 1.0)), Vector3(g, hh, g * 0.85), Vector3(0.05 * sin(i * 2.3), y + hh * 0.45, 0.05 * cos(i * 1.7)), Vector3(0.04 * (i % 3 - 1), i * 1.1, 0)]); y += hh * 0.8
			_an(n, netz(k + str(z), t)); _an(n, netz("steinm5", _maennchen(5, stein)), Vector3(-2.6, W.HL(d.p.x - 2.6, d.p.z + 1.2) - d.p.y, 1.2), 1.0, 0.8); _an(n, netz("steinm4", _maennchen(4, stein)), Vector3(2.2, W.HL(d.p.x + 2.2, d.p.z + 1.8) - d.p.y, 1.8), 2.0, 0.65)
		"quelle": _teich(n, h, "quelle", 2.6); var o: Dictionary = W.ort("quelle"); schein.call(Color(0.4, 0.8, 1.0, 0.35), 2.4, Vector3(o.x - d.p.x, W.HL(o.x, o.z) - d.p.y + 0.7, o.z - d.p.z))
		"galgen":
			var t := [["k", holz, Vector3(0.18, 3.6, 0.18), Vector3(-0.9, 1.8, 0)], ["k", holz, Vector3(2.0, 0.16, 0.16), Vector3(0.0, 3.5, 0)], ["k", holz, Vector3(0.12, 1.0, 0.12), Vector3(-0.55, 3.1, 0), Vector3(0, 0, -0.8)]]; if not _hat(k): t += [["z", Color(0.6, 0.5, 0.33), Vector3(0.04, 1.0, 0.04), Vector3(0.7, 2.95, 0)], ["t", Color(0.6, 0.5, 0.33), Vector3(0.4, 0.4, 0.5), Vector3(0.7, 2.27, 0), Vector3(PI / 2, 0, 0)]]
			_an(n, netz(k + str(t.size()), t))
		"floete":
			var t := []
			for i in 6: var z := -3.2 + i * 1.15; var g := 1.0 - 0.09 * absf(i - 2.0); for s in [-1.0, 1.0]: t += _rohr([Vector3(s * 0.35, 0.05, z), Vector3(s * 1.5 * g, 0.5 * g, z), Vector3(s * 1.85 * g, 1.5 * g, z + 0.1), Vector3(s * 1.45 * g, 2.5 * g, z + 0.2), Vector3(s * 0.55 * g, 3.05 * g, z + 0.35)], 0.13, 0.05, bein * (0.9 + 0.1 * (i % 2)))
			for i in 9: t.append(["s", bein * 0.9, Vector3(0.42, 0.34, 0.5), Vector3(0.06 * sin(i * 2.0), 0.12, -4.0 + i * 0.85)])
			for s in [-1.0, 1.0]: t += _rohr([Vector3(s * 0.8, 0.5, 5.8), Vector3(s * 1.5, 0.35, 7.2), Vector3(s * 1.7, 0.8, 8.6), Vector3(s * 1.2, 1.8, 9.5), Vector3(s * 0.5, 2.6, 9.6)], 0.2, 0.04, Color(0.86, 0.82, 0.7))
			var sch := Color(0.82, 0.77, 0.65); t += [["s", sch, Vector3(1.7, 1.7, 1.7), Vector3(0, 0.95, 4.9)], ["s", sch * 0.95, Vector3(1.1, 1.1, 1.8), Vector3(0, 0.6, 5.8), Vector3(0.35, 0, 0)]]
			for s in [-1.0, 1.0]: t += [["s", Color(0.06, 0.05, 0.04), Vector3(0.42, 0.48, 0.35), Vector3(s * 0.56, 0.95, 5.55)], ["s", sch, Vector3(0.55, 0.5, 0.9), Vector3(s * 0.62, 0.5, 5.6)]]
			_an(n, netz(k, t), Vector3(0, 0, -0.4), 0.0, 1.15, 150.0)
		"wuerfel":
			if _hat(k): _an(n, netz(k + "x", [["k", Color(0.36, 0.25, 0.16), Vector3(0.28, 0.28, 0.28), Vector3(0, 0.3, 0), Vector3(0, 0.5, 0)]])); return
			var r := RandomNumberGenerator.new(); r.seed = 3; var t := []; var e := 0.125
			for s in 4: for i in 8: for j in 8: var b := Basis(Vector3.UP, s * PI / 2); var gr: bool = j >= 6 + r.randi() % 2; t.append(["k", (Color(0.36, 0.56, 0.2) if gr else Color(0.42, 0.29, 0.18)) * r.randf_range(0.8, 1.12), Vector3(e, e, 0.02), b * Vector3((i - 3.5) * e, (j + 0.5) * e, 0.5), Vector3(0, s * PI / 2, 0)])
			for i in 8: for j in 8: t.append(["k", Color(0.36, 0.56, 0.2) * r.randf_range(0.82, 1.12), Vector3(e, 0.02, e), Vector3((i - 3.5) * e, 1.0, (j - 3.5) * e)])
			_an(n, netz(k, t), Vector3(0, 0.05, 0), 0.4, 1.1)
		"kessel":
			var o: Dictionary = W.ort("hexe"); var m := Vector3(o.x + 3.4 - d.p.x, W.HL(o.x + 3.4, o.z + 1.4) - d.p.y, o.z + 1.4 - d.p.z); var e := Color(0.09, 0.09, 0.1); _an(n, netz(k, [["s", e, Vector3(1.2, 0.95, 1.2), Vector3(0, 0.72, 0)], ["t", e * 1.4, Vector3(1.25, 0.9, 1.25), Vector3(0, 1.0, 0)], ["z", Color(0.3, 0.8, 0.25), Vector3(1.02, 0.03, 1.02), Vector3(0, 1.17, 0)], ["k", holz, Vector3(0.06, 1.3, 0.06), Vector3(0.25, 1.6, 0), Vector3(0, 0, -0.35)]]), m); schein.call(Color(0.4, 1.0, 0.3, 0.6), 1.8, m + Vector3(0, 1.4, 0))
		"honig": var o: Dictionary = W.ort("bienenb"); var m := Vector3(o.x - d.p.x, W.HL(o.x, o.z) - d.p.y, o.z - 2.0 - d.p.z); var v := Vector3(-m.x, 0, -m.z).normalized(); schein.call(Color(1, 0.7, 0.15, 0.6), 1.5, m + v * 1.2 + Vector3(0, 1.7, 0)); _an(n, netz(k, [["s", Color(0.85, 0.52, 0.08), Vector3(0.5, 0.95, 0.4), Vector3(0, 1.7, 0)], ["s", Color(0.95, 0.68, 0.15), Vector3(0.3, 0.5, 0.35), Vector3(0.12, 1.25, 0.06)], ["s", Color(0.12, 0.08, 0.03), Vector3(0.16, 0.2, 0.42), Vector3(0, 1.85, 0.05)]]), m + v * 0.85, atan2(v.x, v.z))
		"banner": var auf := _hat(k); var m := _an(n, netz(k, [["k", holz, Vector3(0.09, 3.4, 0.09), Vector3(0, 1.7, 0)], ["k", Color(0.45, 0.07, 0.06), Vector3(1.3, 0.85, 0.03), Vector3(0.68, 2.85, 0), Vector3(0, 0.1, -0.05)], ["k", Color(0.75, 0.6, 0.25), Vector3(0.34, 0.34, 0.04), Vector3(0.68, 2.85, 0), Vector3(0, 0.1, 0.78)], ["c", Color(0.6, 0.6, 0.6), Vector3(0.12, 0.3, 0.12), Vector3(0, 3.5, 0)]])); m.rotation = Vector3(0, 0.4, 0) if auf else Vector3(0, 0.4, -1.25)
		"meiler": schein.call(Color(1, 0.4, 0.1, 0.55), 1.7, Vector3(-1.8, 0.8, -1.0)); schein.call(Color(1, 0.4, 0.1, 0.4), 1.4, Vector3(2.6, 0.6, -0.8)); _an(n, netz(k, [["k", holz, Vector3(0.08, 1.2, 0.08), Vector3(0, 0.6, 0)], ["k", Color(0.4, 0.3, 0.2), Vector3(0.9, 0.5, 0.05), Vector3(0, 1.15, 0.05)]]))
		"quader":
			var m := _an(n, null, Vector3(0, 1.75, 0), 0.6, 1.0, 140.0); var b := BoxMesh.new(); b.size = Vector3(1.6, 3.6, 0.4); var t := StandardMaterial3D.new(); t.albedo_color = Color(0.012, 0.012, 0.016); t.roughness = 0.12; t.metallic = 0.4; b.material = t; m.mesh = b
		"kreuz": _an(n, netz(k, [["k", holz, Vector3(0.2, 2.9, 0.18), Vector3(0, 1.45, 0), Vector3(0, 0, 0.05)], ["k", holz, Vector3(1.5, 0.18, 0.16), Vector3(-0.05, 2.15, 0.02), Vector3(0, 0, 0.05)], ["s", stein, Vector3(0.9, 0.5, 0.8), Vector3(0, 0.1, 0)], ["z", Color(0.92, 0.88, 0.75), Vector3(0.09, 0.2, 0.09), Vector3(0.25, 0.42, 0.25)]]), Vector3(0, 0, -0.4)); schein.call(Color(1, 0.7, 0.3, 0.8 if _heute(k) else 0.15), 0.9, Vector3(0.25, 0.62, -0.15))
		"zoll", "wuerfeln":
			var t := [["k", Color(0.3, 0.22, 0.14), Vector3(0.6, 0.8, 0.45), Vector3(0, 0.4, 0)], ["k", Color(0.2, 0.14, 0.09), Vector3(0.7, 0.07, 0.55), Vector3(0, 0.83, 0)]]
			if k == "zoll":
				t += [["k", Color(0.02, 0.02, 0.02), Vector3(0.22, 0.02, 0.05), Vector3(0, 0.87, 0)], ["k", holz, Vector3(0.12, 1.3, 0.12), Vector3(1.0, 0.65, 0)]]
				for i in 6: t.append(["k", Color(0.6, 0.12, 0.1) if i % 2 else Color(0.8, 0.77, 0.7), Vector3(0.5, 0.11, 0.11), Vector3(1.2 + i * 0.44, 1.25 + i * 0.22, 0), Vector3(0, 0, 0.46)])
			else:
				t += [["z", Color(0.35, 0.2, 0.1), Vector3(0.16, 0.2, 0.16), Vector3(-0.15, 0.96, 0)], ["k", bein, Vector3(0.07, 0.07, 0.07), Vector3(0.1, 0.9, 0.08), Vector3(0, 0.5, 0)], ["k", bein, Vector3(0.07, 0.07, 0.07), Vector3(0.2, 0.9, -0.06), Vector3(0, 1.0, 0)]]
			_an(n, netz(k, t))
		"schurf": _an(n, u.modell("baeume/erz2"), Vector3(0, 0, -1.6), 2.0, 0.28); _an(n, u.modell("dinge/zeug_pick"), Vector3(0.7, 0.5, -0.6), 0.6, 1.2).rotation.z = 0.7
		"glocke": _an(n, netz(k, [["k", holz, Vector3(0.18, 3.4, 0.18), Vector3(-1.0, 1.7, 0)], ["k", holz, Vector3(0.18, 3.4, 0.18), Vector3(1.0, 1.7, 0)], ["k", holz, Vector3(2.5, 0.2, 0.22), Vector3(0, 3.45, 0)], ["z", Color(0.62, 0.52, 0.36), Vector3(0.045, 2.3, 0.045), Vector3(0, 2.3, 0)], ["s", Color(0.62, 0.52, 0.36), Vector3(0.12, 0.16, 0.12), Vector3(0, 1.15, 0)]]))
	if not _hat(k) and k in ["huegel", "bett", "klopf", "schrein", "blick1", "blick2", "knie", "rohr", "quader"]: schein.call(Color(1, 0.85, 0.4, 0.28), 1.1, Vector3(0, 0.8, 0.2))
static func _zaehne(f: Color) -> Array:
	var t := []
	for i in 7: t.append(["c", f, Vector3(0.09, 0.15, 0.09), Vector3(-0.36 + i * 0.12, 0.47, 0.32), Vector3(PI, 0, 0)])
	return t
static func _maennchen(z: int, f: Color) -> Array:
	var t := []; var y := 0.0
	for i in z: var g := 0.95 * pow(0.8, i); var hh := 0.36 * pow(0.92, i); t.append(["s", f * (0.8 + 0.25 * fmod(i * 0.47, 1.0)), Vector3(g, hh, g * 0.8), Vector3(0.05 * sin(i * 1.3), y + hh * 0.45, 0.04 * cos(i * 2.7)), Vector3(0, i * 0.9, 0.05)]); y += hh * 0.8
	return t
static var _wasser: StandardMaterial3D
static func _teich(n: Node3D, _h, ort: String, r: float) -> void:
	# kleine Wasserfläche über dem Meeresspiegel
	var o: Dictionary = W.ort(ort); if _wasser == null: _wasser = StandardMaterial3D.new(); _wasser.albedo_color = Color(0.10, 0.22, 0.24, 0.82); _wasser.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _wasser.roughness = 0.08; _wasser.metallic = 0.3
	var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = 0.02; c.radial_segments = 28; c.rings = 0; c.material = _wasser; var tief: float = W.HL(o.x, o.z); var m := _an(n, c, Vector3(o.x, tief + (0.5 if r > 3.0 else 0.32), o.z) - n.position, 0.0, 1.0, 120.0); m.cast_shadow = 0

# ── Höhlenmund ──
const EINGANG := {"hoehle": "fels", "grab": "wurzel", "krypta": "gruft", "mine": "stollen", "keller": "stollen", "stock": "wurzel", "beinhaus": "gruft", "schmelze": "stollen", "wolfsbau": "fels", "glashaus": "wurzel", "eisgruft": "fels", "thron": "gruft",
	"suhle": "schlamm", "baerenhoehle": "baer", "pilz": "pilz", "bad": "bad", "bibliothek": "buch", "verlies": "gitter", "kristall": "kristall", "kathedrale": "eis"}
# Öffnung je Bauart: [Bodenbild, Farbe, Breite, Höhe, Rauheit, eckig]
# Tor zu einer Riesenhöhle: hoher Schlund im Fels, Lichter, ein Wegstein mit Namen und Stufe
static func _grossmund(h, n: Node3D, id: String, hint: bool) -> void:
	var t: Dictionary = Riesenhoehle.HOEHLEN[id]; var o: Array = {"moosdom": ["fels", Color(0.78, 0.80, 0.66)], "nebelgrund": ["fels", Color(0.80, 0.70, 0.58)], "himmelsbruch": ["fels", Color(0.86, 0.94, 1.05)]}[id]
	var m := _an(n, _mund("mund_gross", 6.4, 6.6, 5.4, 0.55, false), Vector3(0, -0.15, -1.6), 0.0, 1.0, 300.0); m.set_surface_override_material(0, _fels(o[0], o[1]))
	for s in [-3.6, 3.6]: _an(n, netz("fackel", _fackel(Color(0.25, 0.17, 0.1))), Vector3(s, 0, 1.0)); var l: Node3D = h.u.leuchtpunkt(Color(1, 0.55, 0.18, 0.9), 2.4); l.position = Vector3(s, 1.95, 1.1); n.add_child(l)
	var g: Node3D = h.u.leuchtpunkt(Color(0.5, 0.9, 0.7, 0.5) if id == "moosdom" else Color(1.0, 0.7, 0.4, 0.4) if id == "nebelgrund" else Color(0.6, 0.85, 1.0, 0.6), 7.0); g.position = Vector3(0, 2.6, -3.0); n.add_child(g)
	_an(n, netz("wegstein", [["k", Color(0.13, 0.12, 0.12), Vector3(2.3, 1.8, 0.35), Vector3(0, 0.8, 0), Vector3(-0.12, 0, 0.03)]]), Vector3(-5.4, 0, 2.6))
	var l := Label3D.new(); l.text = "%s\n%s" % [t.n, "Nach %s\nAb Stufe %d" % [t.hin, t.st] if not hint else "Ausgang"]; l.font = h.ui.f2; l.font_size = 60; l.pixel_size = 0.0056; l.modulate = Color(1.0, 0.9, 0.66); l.outline_size = 8; l.outline_modulate = Color(0.1, 0.08, 0.06); l.position = Vector3(-5.4, 0.95, 2.88); l.rotation = Vector3(-0.12, 0, 0.03); l.visibility_range_end = 40.0; n.add_child(l)
const MUND := {"fels": ["fels", Color(0.8, 0.76, 0.7), 2.5, 2.75, 0.3, false], "wurzel": ["matsch", Color(0.8, 0.72, 0.6), 2.5, 2.75, 0.3, false], "gruft": ["pflaster", Color(0.75, 0.75, 0.8), 2.5, 2.75, 0.05, true], "stollen": ["fels", Color(0.7, 0.66, 0.62), 2.5, 2.75, 0.3, true],
	"schlamm": ["matsch", Color(0.62, 0.5, 0.38), 3.1, 2.3, 0.45, false], "baer": ["fels", Color(0.66, 0.6, 0.52), 3.3, 3.2, 0.5, false], "pilz": ["matsch", Color(0.72, 0.66, 0.78), 2.5, 2.9, 0.4, false], "bad": ["pflaster", Color(0.72, 0.9, 0.86), 3.0, 2.9, 0.03, true], "buch": ["pflaster", Color(0.5, 0.48, 0.58), 2.4, 3.3, 0.02, true], "gitter": ["pflaster", Color(0.5, 0.5, 0.5), 2.4, 2.5, 0.12, true], "kristall": ["fels", Color(0.55, 0.55, 0.72), 2.6, 3.0, 0.55, false], "eis": ["fels", Color(0.78, 0.92, 1.1), 2.6, 3.6, 0.2, false]}
static func _mund(name: String, breit: float, hoch: float, tiefe: float, rau: float, eckig: bool) -> Mesh:
	# Kragen aus Fels plus Gang, der nach hinten schwarz wird
	if _gitter.has(name): return _gitter[name]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = hash(name); var N := 14; var reihen := []
	# Reihe: [Aufweitung, z, Helligkeit]
	for e in [[1.75, -1.5, 0.75], [1.55, -0.35, 0.95], [1.28, 0.28, 1.0], [1.06, 0.12, 0.8], [1.0, -0.5, 0.36], [0.97, -1.2, 0.12], [0.94, -tiefe, 0.0]]:
		var l := []
		for i in N + 1:
			var w := PI * i / N; var q := Vector3(cos(w) * breit * 0.5, sin(w) * hoch, 0)
			if eckig: var m := maxf(absf(cos(w)), sin(w)); q = Vector3(cos(w) / m * breit * 0.5, sin(w) / m * hoch, 0)
			var au: float = e[0]; q = Vector3(q.x * au + signf(q.x) * (au - 1.0) * 0.4, q.y * (1.0 + (au - 1.0) * 0.55), e[1]); if au > 1.0: q += Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 1), r.randf_range(-1, 1)) * rau * minf(1.0, (au - 1.0) * 3.0)
			if i == 0 or i == N: q.y = -0.35
			l.append([q, e[2]])
		reihen.append(l)
	for a in reihen.size() - 1: for i in N: for q in [[a, i], [a + 1, i], [a + 1, i + 1], [a, i], [a + 1, i + 1], [a, i + 1]]: var e: Array = reihen[q[0]][q[1]]; var c: float = e[1]; st.set_color(Color(c, c, c)); st.set_uv(Vector2(e[0].x + e[0].z, e[0].y) * 0.35); st.add_vertex(e[0])
	st.index(); st.generate_normals(); st.generate_tangents(); var m := st.commit(); var z := SurfaceTool.new(); z.begin(Mesh.PRIMITIVE_TRIANGLES); var h0 := hoch * 1.05; var b0 := breit * 0.55
	for q in [Vector3(-b0, -0.3, -tiefe * 0.8), Vector3(b0, -0.3, -tiefe * 0.8), Vector3(b0, h0, -tiefe * 0.8), Vector3(-b0, -0.3, -tiefe * 0.8), Vector3(b0, h0, -tiefe * 0.8), Vector3(-b0, h0, -tiefe * 0.8)]: z.add_vertex(q)
	z.commit(m); var sw := StandardMaterial3D.new(); sw.albedo_color = Color.BLACK; sw.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sw.cull_mode = BaseMaterial3D.CULL_DISABLED; m.surface_set_material(1, sw); _gitter[name] = m; return m
static func _fels(t: String, f: Color) -> StandardMaterial3D:
	var k := "fels_" + t + f.to_html(); if _fest.has(k): return _fest[k]
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/boden/" + t + ".webp"); m.normal_enabled = true; m.normal_texture = load("res://assets/boden/" + t + "_n.webp"); m.roughness = 0.92; m.albedo_color = f; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; _fest[k] = m; return m
static func eingang(h, n: Node3D, id: String) -> void:
	if Riesenhoehle.HOEHLEN.has(id.trim_suffix("_aus")): _grossmund(h, n, id.trim_suffix("_aus"), id.ends_with("_aus")); return
	# n steht drei Meter südlich der Ortsmitte; der Mund öffnet sich nach Süden (+z)
	var art: String = EINGANG.get(id, "fels"); var u = h.u; var holz := Color(0.25, 0.17, 0.1); var stein := Color(0.42, 0.41, 0.42); var schein := func(c: Color, g: float, p: Vector3) -> void: var l: Node3D = u.leuchtpunkt(c, g); l.position = p; n.add_child(l)
	var o: Array = MUND[art]
	var m := _an(n, _mund("mund_" + art, o[2], o[3], 2.8, o[4], o[5]), Vector3(0, 0, -1.1), 0.0, 1.0, 170.0); m.set_surface_override_material(0, _fels(o[0], o[1]))
	match art:
		"fels":
			for s in [-1.75, 1.75]: _an(n, netz("fackel", _fackel(holz)), Vector3(s, 0, -0.35)); schein.call(Color(1, 0.55, 0.18, 0.9), 1.6, Vector3(s, 1.95, -0.25))
			_an(n, netz("privat", [["k", holz * 1.4, Vector3(1.0, 0.36, 0.05), Vector3(0, 2.62, -0.5), Vector3(0.05, 0, 0.07)]])); var l := Label3D.new(); l.text = "Privat. Bitte."; l.font = h.ui.f2; l.font_size = 40; l.pixel_size = 0.0038; l.modulate = Color(0.85, 0.8, 0.65); l.outline_size = 0; l.position = Vector3(0, 2.62, -0.465); l.rotation.z = 0.07; l.visibility_range_end = 18.0; n.add_child(l)
		"wurzel":
			var t := []; var r := RandomNumberGenerator.new(); r.seed = 9; var br := Color(0.24, 0.17, 0.11)
			for i in 9: var x := -1.9 + i * 0.475; var y := 3.0 - absf(x) * 0.32; var l := r.randf_range(0.5, 1.5) if absf(x) < 1.1 else r.randf_range(2.2, 3.0); t += _rohr([Vector3(x * 0.7, y + 0.5, -1.3), Vector3(x, y + 0.1, -0.5), Vector3(x + r.randf_range(-0.15, 0.15), y - l * 0.5, -0.25), Vector3(x + r.randf_range(-0.3, 0.3), y - l, -0.2 + r.randf_range(-0.1, 0.3))], r.randf_range(0.09, 0.17), 0.025, br * r.randf_range(0.8, 1.3))
			_an(n, netz("wurzeln", t), Vector3.ZERO, 0.0, 1.0, 110.0); schein.call(Color(1, 0.7, 0.2, 0.5) if id == "stock" else Color(0.5, 1, 0.4, 0.4), 2.0, Vector3(0, 1.3, -1.5))
		"gruft":
			var t := [["k", stein, Vector3(4.2, 0.45, 0.8), Vector3(0, 3.1, -0.9)], ["k", stein * 0.85, Vector3(3.5, 0.35, 0.7), Vector3(0, 3.48, -0.95)], ["c", stein * 0.95, Vector3(3.3, 0.9, 0.7), Vector3(0, 4.05, -0.95)]]
			for s in [-1.65, 1.65]: t += [["k", stein * 0.9, Vector3(0.75, 0.3, 0.75), Vector3(s, 0.1, -0.75)], ["z", stein * 1.05, Vector3(0.5, 2.6, 0.5), Vector3(s, 1.55, -0.75)], ["k", stein, Vector3(0.7, 0.2, 0.7), Vector3(s, 2.83, -0.75)]]
			for i in 3: t.append(["k", stein * (0.75 - 0.1 * i), Vector3(2.6, 0.1, 0.45), Vector3(0, 0.06 - i * 0.02, 0.35 - i * 0.45)])
			t += [["s", Color(0.75, 0.71, 0.6), Vector3(0.36, 0.4, 0.4), Vector3(0, 3.12, -0.42)], ["k", Color(0.02, 0.02, 0.02), Vector3(0.09, 0.09, 0.06), Vector3(-0.08, 3.14, -0.23)], ["k", Color(0.02, 0.02, 0.02), Vector3(0.09, 0.09, 0.06), Vector3(0.08, 3.14, -0.23)]]
			_an(n, netz("gruft", t), Vector3.ZERO, 0.0, 1.0, 170.0); for s in [-1.65, 1.65]: schein.call(Color(0.4, 0.75, 1.0, 0.6), 1.3, Vector3(s, 3.2, -0.5))
		"stollen":
			var t := []
			for i in 3: var z := -0.35 - i * 0.8; var f := holz * (1.15 - i * 0.35); t += [["k", f, Vector3(0.28, 2.9, 0.28), Vector3(-1.3, 1.4, z), Vector3(0, 0, -0.05)], ["k", f, Vector3(0.28, 2.9, 0.28), Vector3(1.3, 1.4, z), Vector3(0, 0, 0.05)], ["k", f * 0.9, Vector3(3.3, 0.3, 0.32), Vector3(0, 2.86, z), Vector3(0, 0, 0.02 - 0.03 * i)]]
			for s in [-0.42, 0.42]: t.append(["k", Color(0.22, 0.19, 0.17), Vector3(0.07, 0.07, 5.4), Vector3(s, 0.09, 0.6)])
			for i in 7: t.append(["k", holz * 0.9, Vector3(1.25, 0.06, 0.18), Vector3(0, 0.04, -1.8 + i * 0.8)])
			t += [["k", holz * 0.7, Vector3(0.05, 0.4, 0.05), Vector3(0.9, 2.52, -0.12)], ["k", Color(0.5, 0.36, 0.16), Vector3(0.18, 0.26, 0.18), Vector3(0.9, 2.2, -0.12)]]; _an(n, netz("stollen", t), Vector3.ZERO, 0.0, 1.0, 170.0); schein.call(Color(1, 0.6, 0.22, 0.95), 1.5, Vector3(0.9, 2.2, -0.02))
			if id == "schmelze": schein.call(Color(1, 0.35, 0.08, 0.6), 3.2, Vector3(0, 1.0, -1.7))
		_: _eingang_neu(n, id, art, schein, holz, stein)
static func _glimm(f: Color, k: float) -> StandardMaterial3D:
	var s := "glimm" + f.to_html(); if _fest.has(s): return _fest[s]
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.25; m.emission_enabled = true; m.emission = f; m.emission_energy_multiplier = k; _fest[s] = m; return m
static func _eingang_neu(n: Node3D, id: String, art: String, schein: Callable, holz: Color, stein: Color) -> void:
	# Eingänge des Außenrings, jeder mit eigenem Gesicht
	var t := []; var r := RandomNumberGenerator.new(); r.seed = hash(id)
	match art:
		"schlamm":   # Wall aus Schlamm, Hauer und Pfähle um eine breite, niedrige Öffnung
			var br := Color(0.2, 0.145, 0.095); var bein := Color(0.8, 0.74, 0.6)
			for i in 15: var w := PI * i / 14.0; t.append(["s", br * r.randf_range(0.8, 1.25), Vector3(r.randf_range(1.0, 1.7), r.randf_range(0.8, 1.2), 1.5), Vector3(cos(w) * 2.35, sin(w) * 2.45 + 0.1, -0.8 + r.randf_range(-0.2, 0.2))])
			for q in [-1.0, 1.0]:
				t += _rohr([Vector3(q * 1.9, 0.0, 0.2), Vector3(q * 2.35, 1.1, 0.55), Vector3(q * 1.9, 2.2, 0.75), Vector3(q * 1.0, 2.9, 0.7)], 0.2, 0.03, bein)
				t.append(["c", holz, Vector3(0.24, 2.4, 0.24), Vector3(q * 3.3, 1.0, 0.4), Vector3(0.1, 0, -q * 0.3)])
			for i in 6: t.append(["s", br * 0.7, Vector3(r.randf_range(0.8, 1.8), 0.12, r.randf_range(0.6, 1.2)), Vector3(r.randf_range(-2.0, 2.0), 0.02, 0.8 + i * 0.4)])
			schein.call(Color(1, 0.6, 0.25, 0.4), 1.6, Vector3(0, 1.0, -1.6))
		"baer":      # Pranke über dem Maul, Kratzspuren, abgenagte Knochen
			var g := Color(0.36, 0.33, 0.29); var kr := Color(0.09, 0.08, 0.07); var bein := Color(0.78, 0.74, 0.62)
			for q in [-1.0, 1.0]: t += [["s", g, Vector3(1.6, 1.5, 1.5), Vector3(q * 1.75, 3.35, -0.9)], ["s", g * 0.8, Vector3(0.85, 0.85, 0.7), Vector3(q * 1.75, 3.6, -0.35)]]
			t.append(["s", g * 1.1, Vector3(4.2, 2.0, 2.0), Vector3(0, 3.6, -1.6)])
			for i in 6: var x := -1.15 + i * 0.46; t.append(["c", bein, Vector3(0.22, r.randf_range(0.5, 0.85), 0.22), Vector3(x, 2.75 - absf(x) * 0.3, -0.55), Vector3(PI, 0, 0)])
			for q in [-1.0, 1.0]: for i in 4: t.append(["k", kr, Vector3(0.05, 1.3, 0.07), Vector3(q * (2.25 + i * 0.16), 1.5 + i * 0.06, 0.02 - i * 0.1), Vector3(0, 0, q * 0.28)])
			for i in 5: t.append(["z", bein * 0.9, Vector3(0.08, r.randf_range(0.5, 0.9), 0.08), Vector3(r.randf_range(-2.2, 2.2), 0.06, r.randf_range(0.6, 2.0)), Vector3(PI / 2, r.randf() * PI, 0)])
		"pilz":      # leuchtende Hüte in allen Größen
			for i in 13:
				var q := -1.0 if i % 2 else 1.0; var g := r.randf_range(0.35, 1.25); var p := Vector3(q * r.randf_range(1.75, 3.4), r.randf_range(-0.1, 0.1) if i < 8 else r.randf_range(1.6, 2.9), r.randf_range(-0.6, 0.9) if i < 8 else -0.55); var f := [Color(0.75, 0.25, 0.5), Color(0.35, 0.55, 0.85), Color(0.85, 0.55, 0.25)][i % 3] as Color
				t += [["z", Color(0.85, 0.8, 0.7), Vector3(g * 0.24, g * 1.1, g * 0.24), p + Vector3(0, g * 0.5, 0)], ["s", f, Vector3(g, g * 0.55, g), p + Vector3(0, g * 1.1, 0)]]
			for e in [[-4.6, 0.6, 3.4, Color(0.75, 0.25, 0.5)], [4.9, 0.2, 2.7, Color(0.35, 0.55, 0.85)], [-6.6, 1.8, 2.0, Color(0.85, 0.55, 0.25)], [6.8, 1.9, 1.7, Color(0.75, 0.25, 0.5)]]:   # vier Riesen am Weg
				var g: float = e[2]; var f: Color = e[3]; t += [["z", Color(0.85, 0.8, 0.7), Vector3(g * 0.2, g * 1.3, g * 0.2), Vector3(e[0], g * 0.55, e[1])], ["s", f, Vector3(g, g * 0.5, g), Vector3(e[0], g * 1.2, e[1])], ["t", Color(0.95, 0.9, 0.8), Vector3(g * 0.42, 0.3, g * 0.42), Vector3(e[0], g * 0.86, e[1])]]
				for i in 6: t.append(["s", Color(0.95, 0.9, 0.85), Vector3.ONE * g * 0.12, Vector3(e[0] + cos(i * 1.05) * g * 0.33, g * 1.37, e[1] + sin(i * 1.05) * g * 0.33)])
			var i2 := _an(n, netz("tor_pilz", t), Vector3.ZERO, 0.0, 1.0, 170.0); i2.material_override = _glimm(Color(0.3, 0.12, 0.35), 0.55)
			for q in [-1.0, 1.0]: schein.call(Color(0.75, 0.4, 1.0, 0.7), 2.2, Vector3(q * 2.3, 1.2, 0.2))
			return
		"bad":       # Säulenportal mit Giebel; im Gang steht das Wasser
			var mar := Color(0.66, 0.68, 0.64); var moos := Color(0.24, 0.36, 0.24)
			for x in [-2.1, 2.1]: t += [["z", mar, Vector3(0.62, 3.2, 0.62), Vector3(x, 1.5, -0.3)], ["k", mar * 0.9, Vector3(0.95, 0.25, 0.95), Vector3(x, 3.2, -0.3)], ["k", mar * 0.85, Vector3(0.95, 0.3, 0.95), Vector3(x, 0.05, -0.3)], ["z", moos, Vector3(0.66, 0.9, 0.66), Vector3(x, 0.4, -0.3)]]
			t += [["k", mar, Vector3(5.6, 0.45, 1.2), Vector3(0, 3.55, -0.4)], ["k", mar * 0.95, Vector3(3.0, 0.3, 1.0), Vector3(-1.4, 4.2, -0.45), Vector3(0, 0, 0.36)], ["k", mar * 0.95, Vector3(3.0, 0.3, 1.0), Vector3(1.4, 4.2, -0.45), Vector3(0, 0, -0.36)], ["s", mar * 0.8, Vector3(0.8, 0.8, 0.3), Vector3(0, 4.05, 0.0)], ["k", moos, Vector3(2.2, 0.1, 0.5), Vector3(-1.2, 3.82, -0.1), Vector3(0, 0, 0.02)]]
			for i in 7: t.append(["c", moos * r.randf_range(0.8, 1.3), Vector3(0.12, r.randf_range(0.5, 1.4), 0.08), Vector3(-2.2 + i * 0.72, 3.0, 0.18), Vector3(PI, 0, 0)])
			schein.call(Color(0.25, 0.95, 0.85, 0.75), 3.0, Vector3(0, 0.6, -1.5))
		"buch":      # hoher schwarzer Rahmen, Runen, Bücherstapel mit Kerzen
			var sw := Color(0.14, 0.12, 0.17); var gold := Color(0.72, 0.54, 0.22)
			for x in [-1.75, 1.75]: t += [["k", sw, Vector3(0.8, 4.2, 0.8), Vector3(x, 2.0, -0.7)], ["k", gold, Vector3(0.12, 3.6, 0.04), Vector3(x, 2.0, -0.28)], ["c", sw * 1.2, Vector3(0.8, 1.5, 0.8), Vector3(x, 4.8, -0.7)]]
			t += [["k", sw * 1.15, Vector3(4.5, 0.6, 0.9), Vector3(0, 3.95, -0.7)], ["k", Color(0.42, 0.12, 0.12), Vector3(1.3, 0.12, 0.9), Vector3(0, 4.55, -0.5), Vector3(0.9, 0, 0)], ["k", Color(0.86, 0.8, 0.66), Vector3(0.62, 0.1, 0.8), Vector3(-0.33, 4.62, -0.42), Vector3(0.9, 0, 0.12)], ["k", Color(0.86, 0.8, 0.66), Vector3(0.62, 0.1, 0.8), Vector3(0.33, 4.62, -0.42), Vector3(0.9, 0, -0.12)]]
			for q in [-1.0, 1.0]:
				var y := 0.0
				for i in 7: var d := r.randf_range(0.1, 0.18); t.append(["k", [Color(0.4, 0.1, 0.1), Color(0.12, 0.22, 0.36), Color(0.2, 0.3, 0.14), Color(0.42, 0.3, 0.12)][r.randi() % 4], Vector3(0.62, d, 0.46), Vector3(q * 2.6 + r.randf_range(-0.06, 0.06), y + d * 0.5, 0.3), Vector3(0, r.randf_range(-0.5, 0.5), 0)]); y += d
				t.append(["z", Color(0.92, 0.88, 0.74), Vector3(0.1, 0.24, 0.1), Vector3(q * 2.6, y + 0.12, 0.3)]); schein.call(Color(1, 0.75, 0.35, 0.95), 1.2, Vector3(q * 2.6, y + 0.32, 0.3))
			schein.call(Color(0.6, 0.3, 1.0, 0.5), 2.6, Vector3(0, 1.6, -1.5))
		"gitter":    # halb hochgezogenes Fallgatter, Ketten, Handschellen
			var ei := Color(0.17, 0.165, 0.17); t += [["k", stein * 0.7, Vector3(4.4, 0.8, 1.0), Vector3(0, 3.15, -0.8)]]
			for x in [-1.8, 1.8]: t.append(["k", stein * 0.8, Vector3(0.95, 3.0, 1.0), Vector3(x, 1.4, -0.8)])
			for i in 7: t += [["z", ei, Vector3(0.09, 1.0, 0.09), Vector3(-1.05 + i * 0.35, 2.4, -0.5)], ["c", ei, Vector3(0.14, 0.24, 0.14), Vector3(-1.05 + i * 0.35, 1.8, -0.5), Vector3(PI, 0, 0)]]
			t += [["k", ei, Vector3(2.5, 0.09, 0.07), Vector3(0, 2.25, -0.5)], ["k", ei, Vector3(2.5, 0.09, 0.07), Vector3(0, 2.65, -0.5)]]
			for q in [-1.0, 1.0]: for i in 9: t.append(["t", ei * 1.3, Vector3(0.2, 0.3, 0.2), Vector3(q * 1.85, 2.7 - i * 0.19, -0.22), Vector3(PI / 2, (i % 2) * PI / 2, 0)])
			for q in [-1.0, 1.0]: _an(n, netz("fackel", _fackel(holz)), Vector3(q * 2.7, 0, 0.1)); schein.call(Color(1, 0.35, 0.15, 0.8), 1.5, Vector3(q * 2.7, 1.95, 0.2))
		"kristall":  # Drusen, die aus dem Fels brechen
			for i in 26:
				var w := PI * r.randf(); var l := r.randf_range(0.7, 2.4); var p := Vector3(cos(w) * r.randf_range(1.8, 2.6), sin(w) * r.randf_range(2.4, 3.2), -0.5); var f := Color(0.35, 0.6, 1.0).lerp(Color(0.85, 0.4, 1.0), r.randf()); t.append(["c", f, Vector3(l * 0.26, l, l * 0.26), p, Vector3(r.randf_range(0.2, 1.0), 0, w - PI / 2 + r.randf_range(-0.5, 0.5))])
			var i2 := _an(n, netz("tor_kristall", t), Vector3.ZERO, 0.0, 1.0, 190.0); i2.material_override = _glimm(Color(0.2, 0.3, 0.8), 0.9)
			for q in [-1.0, 1.0]: schein.call(Color(0.45, 0.6, 1.0, 0.9), 2.6, Vector3(q * 2.1, 1.6, 0.1))
			return
		"eis":       # Spitzbogen aus Eis zwischen zwei Türmen, darüber eine Rosette
			var ei := Color(0.66, 0.85, 1.0)
			for q in [-1.0, 1.0]:
				t += [["k", ei * 0.85, Vector3(0.9, 5.0, 0.9), Vector3(q * 2.2, 2.3, -0.8)], ["c", ei, Vector3(1.2, 3.4, 1.2), Vector3(q * 2.2, 6.4, -0.8)], ["c", ei, Vector3(0.5, 1.6, 0.5), Vector3(q * 3.0, 4.4, -0.8)]]
				for i in 4: var a0 := i / 4.0; var a1 := (i + 1) / 4.0; t += _rohr([Vector3(q * 1.7 * (1.0 - a0 * a0), 3.1 + a0 * 2.4, -0.6), Vector3(q * 1.7 * (1.0 - a1 * a1), 3.1 + a1 * 2.4, -0.6)], 0.2, 0.18, ei)
			t.append(["c", ei, Vector3(0.7, 2.6, 0.7), Vector3(0, 6.7, -0.7)])
			t.append(["t", ei, Vector3(1.5, 1.0, 1.5), Vector3(0, 4.3, -0.6), Vector3(PI / 2, 0, 0)])
			for i in 6: t.append(["k", ei, Vector3(0.07, 1.3, 0.07), Vector3(0, 4.3, -0.6), Vector3(0, 0, i * PI / 6.0)])
			for i in 9: t.append(["c", ei * 1.1, Vector3(0.14, r.randf_range(0.4, 1.0), 0.14), Vector3(-1.2 + i * 0.3, 3.2 - absf(i - 4) * 0.16, -0.5), Vector3(PI, 0, 0)])
			var i2 := _an(n, netz("tor_eis", t), Vector3.ZERO, 0.0, 1.0, 210.0); i2.material_override = _glimm(Color(0.12, 0.3, 0.5), 0.7)
			schein.call(Color(0.5, 0.85, 1.0, 0.8), 3.4, Vector3(0, 2.0, -1.4)); schein.call(Color(0.6, 0.9, 1.0, 0.6), 2.0, Vector3(0, 4.3, -0.4)); return
	_an(n, netz("tor_" + art, t), Vector3.ZERO, 0.0, 1.0, 170.0)
static func _fackel(holz: Color) -> Array: return [["k", holz, Vector3(0.09, 1.7, 0.09), Vector3(0, 0.85, 0), Vector3(0.05, 0, 0)], ["c", Color(0.12, 0.1, 0.09), Vector3(0.24, 0.24, 0.24), Vector3(0, 1.72, 0.04), Vector3(PI, 0, 0)]]
