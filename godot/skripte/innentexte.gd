class_name InnenTexte
# Alles, was man in Häusern lesen, hören und erledigen kann
# Zettel und Bücher: [Überschrift, Seiten...]; "k" = nur in diesen Raumarten
const BLATT := [
	["Einkaufszettel", "»Mehl, Rüben, Seife. Keine Rüben mehr. Doch, Rüben. Seife ist wichtiger als Rüben.«", "*Unter dem Zettel liegen vierzehn Rüben. Keine Seife.*"],
	["Haushaltsbuch", "»Montag: 3 Gold verdient. Dienstag: 3 Gold vertrunken. Mittwoch: Kopfschmerzen, unbezahlt.«"],
	["Zettel an der Tür", "»Bin gleich zurück.«", "*Das Papier ist vergilbt. Jemand hat das Datum weggekratzt.*"],
	["Tagebuch, erste Seite", "»Heute beginne ich ein neues Leben und schreibe jeden Abend hinein.«", "*Der Rest des Buches ist leer.*"],
	["Brief von Mutter", "»Zieh dich warm an. Iss etwas. Heirate. In dieser Reihenfolge, Junge.«"],
	["Rezept: Eintopf", "»Alles hinein. Lange warten. Wer fragt, was drin ist, bekommt nichts.«"],
	["Mahnung", "»Letzte Mahnung.«", "*Darunter liegen sieben weitere letzte Mahnungen. Die jüngste klingt fast freundschaftlich.*"],
	["Ratgeber: Drachen im Alltag", "»Kapitel eins: Es gibt keine Drachen im Alltag. Kapitel zwei: Rennen.«"],
	["Kinderzeichnung", "*Ein großer Mensch, ein kleiner Mensch und etwas mit sehr vielen Beinen. Alle drei lächeln.*", "*Auf der Rückseite steht in Erwachsenenschrift:* »Wir haben kein Haustier.«"],
	["Schuldschein", "»Ich schulde Jost einen Ochsen.«", "*Darunter:* »Es war ein sehr alter Ochse.« *Darunter:* »War.«"],
	["Kleine Kräuterkunde", "»Der Fliegenpilz ist einmal essbar.«"],
	["Notiz unter dem Kissen", "»Falls ich im Schlaf spreche: Es war nicht der Müller.«"],
	["Bauplan", "*Ein Haus, sehr ordentlich gezeichnet. Eine Tür fehlt. Am Rand steht:* »Bemerkt beim Einzug.«"],
	["Wetterbuch", "»Regen. Regen. Regen. Sonne (verdächtig). Regen.«"],
	["Liebesbrief, nie abgeschickt", "»Deine Augen sind wie zwei. Zwei. Mir fällt nichts ein. Aber es sind zwei, und das gefällt mir.«"],
	["Gebetszettel", "»Herr, gib mir Geduld. Aber zügig.«"],
	["Der höfliche Einbrecher", "»Eine Anleitung in drei Teilen. Teil eins: Schuhe abtreten.«", "*Teil zwei und drei hat jemand gestohlen.*"],
	["Testament", "»Meinem Bruder hinterlasse ich meine Meinung über ihn. Sie liegt versiegelt bei.«"],
	["Aushang, abgerissen", "»Ziege entlaufen. Hört auf den Namen Ziege. Hört eigentlich nicht.«"],
	["Kochbuch, angekohlt", "»Schritt vier: Vom Feuer nehmen.«", "*Ab hier fehlt das Buch.*"],
	["Rätselheft", "»Was geht morgens auf vier Beinen, mittags auf zweien und abends auf dreien?«", "*Lösung in Kinderschrift:* »Onkel Fiete am Markttag.«"],
	["Heldensage, Band sieben", "»Und wieder zog der Held aus, und wieder ließ er die Tür offen.«"],
	["Inventarliste", "»Stühle: 4. Gäste: 5. Ab heute gilt: Wer zuletzt kommt, hat Tiefgang zu beweisen.«"],
	["Traumdeutung für Eilige", "»Zähne: Geld. Wasser: Geld. Fallen: kein Geld.«"],
	["Zettel im Schuh", "»Falscher Schuh.«"],
	["Benimmbuch", "»Man zeigt nicht mit dem nackten Schwert auf angezogene Leute.«"],
	["Reisebericht", "»Dunkeltal: Aussicht mäßig, Bewohner durchscheinend, Frühstück inbegriffen, aber von wem?«"],
	["Bienenkunde", "»Bienen spüren Angst. Bienen spüren auch Honigdiebe. Bienen verallgemeinern.«"],
	["Beschwerde an die Nachbarn", "»Euer Hahn kräht um vier. Meiner jetzt auch. Ich habe ihn dafür gekauft.«"],
	["Kalender", "*Jeder Tag ist durchgestrichen, auch die kommenden.*"],
	["Philosophisches Fragment", "»Wenn im Wald ein Baum fällt und Till ist nicht dabei, wer schreibt dann die Rechnung?«"],
	["Wahrsagung, 2 Gold", "»Du wirst zwei Gold ärmer sein.«", "*Es stimmt. Beeindruckend.*"],
	["Notenblatt", "*Eine Melodie. Über dem Refrain steht:* »Hier laut, dann merkt keiner den Text.«"],
	["Arztbericht", "»Der Patient klagt über alles. Befund: gesund, aber unangenehm.«"],
	["Schachbrett mit Zettel", "»Du bist am Zug. Seit elf Jahren.«"],
	["Buch der guten Vorsätze", "»1. Weniger lügen. 2. Hab ich geschafft.«"],
	["Handbuch der Schmiedekunst", "»Heiß ist die Seite, die leuchtet. Mehr Warnung bekommt man in diesem Beruf nicht.«"],
	["Dienstplan der Wache", "»Nachtwache: Rolf. Vertretung: Rolf. Beschwerden: Rolf.«"],
	["Bericht über besondere Vorkommnisse", "»Keine.«", "*Zwischen Tür und Angel ergänzt:* »Das Tor ist weg.«"],
	["Schriftrolle", "»Wer dies laut liest, der«", "*Du liest es vorsichtshalber leise. Der Rest ist eine Wäscheliste.*"],
	["Etikett an einer Flasche", "»Nicht trinken.« *Darunter:* »Ernsthaft.« *Darunter, zittrig:* »Zu spät.«"],
	["Haussegen", "»Glück herein, Unglück hinaus, Stiefel ausziehen.«"],
	["Bestellung", "»Einen Schild, rund, mit Loch zum Durchgucken.«", "*Antwort des Schmieds:* »Nein.«"],
	["Steuerbescheid", "»Fenstersteuer, Türsteuer, Schwellensteuer. Für Rückfragen erheben wir eine Fragesteuer.«"],
	["Seite aus einem Roman", "»›Nie im Leben‹, hauchte sie, und dann doch.«"],
	["Zettel im Mehl", "»Wenn du das liest, bist du am Boden des Fasses angekommen. Ich auch. Ruf mich an, sobald das erfunden ist.«"],
	["Kleine Geschichte der Täler", "»Vier Täler, eine Grenze, neun Kriege darüber, wer angefangen hat.«"],
	["Notiz des Verwalters", "»Der Keller ist kein Keller mehr. Bitte nicht nachsehen, was er stattdessen ist.«"]]
const GEIST := [
	["Eine Frau am Fenster", ["»Er sagte, er sei vor dem ersten Schnee zurück.«", "»Es hat seitdem achtzigmal geschneit. Ich zähle nur, damit ich nicht aufhöre zu warten.«"]],
	["Ein Mann ohne Schatten", ["»Ich habe die Tür von innen verriegelt. Damit nichts hereinkommt.«", "»Der Rauch war schon drin.«"]],
	["Ein altes Paar", ["»Wir streiten noch immer, wer zuerst gegangen ist.«", "»Er behauptet, ich. Nur damit ich nicht erfahre, dass er eine Nacht lang allein war.«"]],
	["Ein Kind am Tisch", ["»Mama hat gesagt, ich soll leise sein, bis sie wiederkommt.«", "»Ich bin sehr gut darin geworden.«"]],
	["Der Bäcker", ["»Ich stehe jeden Morgen um drei auf. Niemand holt das Brot.«", "»Vielleicht morgen.«"]],
	["Eine Amme", ["»Schsch. Es ist gerade eingeschlafen.«", "*Die Wiege ist voller Staub. Sie schaukelt trotzdem.*"]],
	["Ein Schreiber", ["»Ich habe alle Namen aufgeschrieben, damit keiner vergessen wird.«", "»Meinen habe ich vergessen.«"]],
	["Eine Köchin", ["»Setz dich. Es ist genug da. Es war immer genug da.«", "»Nur gekommen ist keiner mehr.«"]],
	["Ein Wächter", ["»Halt. Losung?«", "*Du weißt sie nicht. Er sieht erleichtert aus.* »Gut. Ich auch nicht mehr.«"]],
	["Der Uhrmacher", ["»Alle Uhren stehen auf zehn nach vier. Ich ziehe sie jeden Tag neu auf.«", "»Sie wollen nicht weiter. Ich eigentlich auch nicht.«"]]]
const GERUECHT := ["In der Krypta von Grauenfurt stehen zwölf Namen. Der zwölfte ist noch frei. Ich sag nur, ich fahr da nicht hin.", "Der Graf soll sich nachts selbst beim Schach zusehen. Er verliert.", "In manchen Häusern wackelt ein Regal. Dahinter ist nie das, was man hofft. Außer manchmal.", "Die Räuber in der Höhle haben »Bitte« an die Wand geritzt. Seitdem hab ich mehr Angst vor ihnen.", "Wenn's im Sturmtal still wird, renn. Still ist da nur, was Anlauf nimmt.", "Eine Katze ist verschwunden. Schwer zu sagen, seit wann. Man merkt es an den Mäusen.", "Einer hat das Schwert aus dem Stein ziehen wollen. Der Stein hat gewonnen. Unentschieden zählt er es.", "Der alte Karpfen im See hat schon drei Angler überlebt. Zwei davon waren Brüder.", "Ich sag's ungern, aber der Müller ist ehrlich. Da stimmt doch was nicht.", "Auf der Burg gibt es eine Rüstung, die sich nachts bewegt. Tagsüber leiht sie sich der Hauptmann.", "Wer beim Wirt zu oft gewinnt, spielt irgendwann gegen dessen Neffen. Der würfelt mit Stühlen.", "Im Dunkeltal bezahlen sie mit Erinnerungen. Schlechter Kurs."]
const TRUNK := [["Dünnbier (1 Gold)", 1, "Es schmeckt nach Wasser, das ein Bier gekannt hat.", 0.08], ["Starkbier (3 Gold)", 3, "Kräftig. Der Boden kommt dir ein wenig entgegen, bleibt aber höflich.", 0.25], ["Hausbrand (6 Gold)", 6, "Du siehst kurz einen Verwandten. Er schüttelt den Kopf.", 0.6]]
const FREMD := ["Was machst DU in meinem Haus?", "Hab ich dich eingeladen? Nein. Ich lade nie ein.", "Die Tür ist zum Klopfen da!", "Schuhe! Wenigstens die Schuhe!", "Suchst du was? Wir haben nichts. Seit Generationen."]
const DIEB := ["He! Finger weg!", "Das gehört mir! Das wenige!", "DIEB! In meinem eigenen Haus!", "Ich seh dich! Ich seh dich ganz genau!"]
const WACH := ["Hrm? Wer ist da?", "Liesbeth? Du bist nicht Liesbeth.", "HILFE! Ein Gesicht!"]
const LEER := ["Staub. Und darunter: älterer Staub.", "Drei Knöpfe und eine Enttäuschung.", "Leer. Jemand war gründlicher als du.", "Ein Strumpf. Einer.", "Nichts als eine tote Motte. Sie sah auch enttäuscht aus."]
const TRAUM := ["Du schläfst wie ein Stein. Der Stein von nebenan schnarcht.", "Du träumst, du seist ein Schmetterling. Er träumt von dir und wacht schreiend auf.", "Die Matratze hat Meinungen. Trotzdem: ausgeschlafen."]
const BURGHERR := [["Burgherr Waldemar", ["Willkommen in meiner Halle. Sie zieht, sie tropft und sie gehört mir.", "Mein Großvater hat sie gebaut, mein Vater hat sie beliehen, und ich erkläre es den Gästen."]], ["Freifrau Kunigunde", ["Wieder jemand, der etwas will. Man sieht es an den Stiefeln.", "Meine Wachen sind treu, meine Mauern dick und meine Köchin ist gefährlich. Benimm dich danach."]], ["Graf Eberhart der Geduldige", ["Du bist der Erste heute, der die Stufen ohne Anwalt heraufkommt.", "Setz dich nicht auf den Thron. Er ist unbequem. Das ist das ganze Geheimnis der Macht."]], ["Burgvogt Isbrand", ["Der Herr ist verreist. Seit neun Jahren. Ich halte ihm den Stuhl warm.", "Falls er fragt: Ich habe nie darauf gesessen. Falls du fragst: täglich."]]]
const GAST := [["Fuhrknecht Anno", "m_bauer2", ["Vier Täler, vier Zölle, ein Rücken.", "Mein Ochse trinkt nicht. Einer muss fahren."]], ["Kesselflicker Bero", "m_bauer5", ["Ich flicke alles außer Ehen.", "Dein Topf ist in Ordnung. Der Topf ist nie das Problem."]], ["Tuchhändlerin Irmel", "f_2", ["Schöner Umhang. Der Schatten daran ist aber nicht waschecht.", "Ich verkaufe Stoffe. Du siehst aus, als brauchtest du Verbandszeug."]], ["Barde Quirin", "m_adel", ["Ich dichte gerade über dich. Reimt sich etwas auf »blutverschmiert«?", "Der Refrain steht. Der Rest liegt."]], ["Alte Trudel", "f_8", ["Ich sitze hier seit der Eröffnung. Der Stuhl auch.", "Früher war mehr Schaum."]], ["Söldner Falk", "m_bauer4", ["Ich trinke, um zu vergessen, wer mir noch Sold schuldet.", "Schwert auf den Tisch oder darunter. Nur nicht dazwischen."]], ["Pilgerin Afra", "f_6", ["Ich bin auf der Suche nach Erleuchtung. Der Wirt spart an Kerzen.", "Der Weg ist das Ziel. Sagt jeder, der sich verlaufen hat."]]]
# Mini-Aufgaben: Start- und Zielhaus nach Tal und Raumart; s = Frage beim Start, z = Fund am Ziel, e = Ende
const AUFGABE := {
	"katze": {"n": "Baron Schnurr", "tal": "E", "a": ["kate", "kammer", "diele", "winkel"], "b": ["lager", "stallung", "wohnstall"], "zeichen": "Zettel mit Katzenbild lesen", "s": "»Vermisst: Baron Schnurr. Grau bis braun, schlecht gelaunt. Zuletzt gesehen, wie er durch uns hindurchsah. Vermutlich in einer Scheune im Tal. Belohnung.«", "auf": "Finde Baron Schnurr in einer Scheune oder einem Stall im Eichental", "z": "Verschlafene Katze ansprechen", "f": "*Der Baron öffnet ein Auge, prüft deinen Rang und beschließt, sich tragen zu lassen.*", "zur": "Bring Baron Schnurr nach Hause", "e": "*Der Baron springt aus deinem Arm, als hätte er dich nie gesehen. Unter seinem Kissen liegen 45 Gold und eine Maus.*", "gold": 45},
	"kapitel": {"n": "Das letzte Kapitel", "tal": "B", "a": ["buerger", "diele", "kammer", "rund"], "b": ["tempel", "kapelle"], "zeichen": "Buch ohne Ende lesen", "s": "»Der Mörder ist«, *und dann fehlt die Seite. Am Rand steht:* »Die letzte Seite liegt im Tempel als Lesezeichen. Ich halte das nicht aus. Bitte.«", "auf": "Suche die fehlende Seite im Tempel des Blütentals", "z": "Lesezeichen aus dem Gebetbuch ziehen", "f": "*Du liest sie. Es war der Gärtner. Natürlich war es der Gärtner.*", "zur": "Bring die letzte Seite zurück", "e": "*Du legst die Seite ins Buch. Aus dem Nebenraum kommt ein sehr langes, sehr zufriedenes* »HA!«", "gold": 50},
	"ring": {"n": "Zehn nach vier", "tal": "D", "a": ["ruine"], "b": ["ruine"], "zeichen": "Kalte Hand auf dem Tisch berühren", "s": "*Eine Stimme ohne Mund:* »Mein Ring ist im Haus nebenan geblieben. Oder im Haus daneben. Ohne ihn erkennt er mich nicht.«", "auf": "Finde den Ring in einem verlassenen Haus im Dunkeltal", "z": "Ring aus dem Staub heben", "f": "*Ein schmaler Ring. Innen steht:* »Bis gleich.«", "zur": "Bring den Ring in das Haus zurück", "e": "*Du legst den Ring auf den Tisch. Er ist fort, bevor du die Hand wegziehst. Zum ersten Mal ist es in diesem Haus nicht kalt.*", "gold": 0, "essenz": 3},
	"kelle": {"n": "Die Suppenkelle der Wache", "tal": "H", "a": ["schenke"], "b": ["kaserne"], "zeichen": "Notiz neben dem Kessel lesen", "s": "»Die Kaserne hat meine Kelle. DIE Kelle. Seitdem schöpfe ich mit einem Schuh. Es fällt noch niemandem auf, aber es wird.«", "auf": "Hol die Suppenkelle aus der Kaserne am Kreuzweg", "z": "Verdächtig große Kelle an sich nehmen", "f": "*Sie hängt zwischen den Schwertern. Auf dem Schild darunter steht:* »Beutewaffe«.", "zur": "Bring die Kelle ins Wirtshaus am Kreuzweg", "e": "*Du hängst die Kelle an ihren Haken. Daneben steht der Schuh. Du beschließt, heute keine Suppe zu nehmen.*", "gold": 55},
	"hammer": {"n": "Leihweise", "tal": "S", "a": ["schmiede"], "b": ["laden", "stein", "ruine", "kammer"], "zeichen": "Leeren Haken betrachten", "s": "*Am Haken hängt nur ein Zettel:* »Hammer verliehen. Nur kurz. Vor drei Jahren. An jemanden im Tal mit guten Ausreden.«", "auf": "Finde den verliehenen Hammer in einem Haus im Sturmtal", "z": "Hammer unter dem Kram hervorziehen", "f": "*Daran klebt ein Zettel:* »Wollte ihn morgen zurückbringen.«", "zur": "Bring den Hammer zurück in die Schmiede", "e": "*Du hängst den Hammer an den Haken. Er pendelt kurz, als könne er es nicht glauben.*", "gold": 60}}
# Räume: Überschrift und erster Eindruck
const RAUM := {
	"kate": ["Bauernkate", ["Ein Raum, ein Feuer, ein Bett. Alles, was man braucht, und nichts, was man will.", "Es riecht nach Rauch, Rüben und Zufriedenheit."]], "kammer": ["Bauernhaus", ["Zwei Räume. In diesem Dorf nennt man das einen Palast.", "Jemand hat gefegt. Kürzlich. Mit Wut."]], "diele": ["Dielenhaus", ["Der Boden knarrt in ganzen Sätzen.", "Drei Türen, vier Stühle, eine Familie."]], "winkel": ["Winkelhaus", ["Wer hier gebaut hat, ist einmal falsch abgebogen und dabei geblieben."]], "wohnstall": ["Wohnstallhaus", ["Links wohnen die Leute, rechts wohnte die Kuh. Der Geruch hat sich nicht entschieden."]], "rund": ["Rundhaus", ["Ein Haus ohne Ecken. Wo stellen sie die Kinder hin?", "In der Mitte brennt das Feuer. Alles andere hat sich darum versammelt."]], "buerger": ["Bürgerhaus", ["Ein Teppich. Hier wohnt jemand, der beim Metzger nicht nach dem Preis fragt.", "Alles steht gerade. Auch die Bücher, die niemand liest."]],
	"stein": ["Steinhaus", ["Dicke Wände. Draußen darf es stürmen, so viel es will."]], "ruine": ["Verlassenes Haus", ["Der Tisch ist noch gedeckt.", "Der Staub liegt überall gleich hoch. Bis auf die Fußspuren. Sie führen nur hinein.", "Es ist kälter als draußen."]], "schenke": ["Wirtshaus", ["Es wird kurz still. Dann hebt jemand den Krug, und es wird wieder laut.", "Bier, Rauch und mindestens drei Wahrheiten je Tisch."]], "schmiede": ["Schmiede", ["Die Hitze gibt dir die Hand, bevor es der Schmied tut."]], "laden": ["Laden", ["Es gibt hier alles. Das meiste davon will niemand."]], "tempel": ["Tempel", ["Deine Schritte klingen, als ginge jemand Besseres."]], "kapelle": ["Kapelle", ["Klein, kühl und erstaunlich geduldig."]], "gruft": ["Mausoleum", ["Hier wird sehr gründlich geschwiegen."]], "kaserne": ["Wachstube", ["Es riecht nach Leder, Öl und Rolfs Socken."]], "turm": ["Turmstube", ["Rund um die Uhr besetzt. Die Uhr ist kaputt."]], "halle": ["Ratshalle", ["Hier wird entschieden. Meistens, dass man es vertagt."]], "lager": ["Speicher", ["Kisten, Säcke, Fässer. Und irgendwo dazwischen eine Maus mit Vollmacht."]], "stallung": ["Scheune", ["Stroh bis zum Balken. Es raschelt. Du beschließt, dass es der Wind ist."]], "burg": ["Burghalle", ["Die Decke ist so hoch, dass Echos hier in Rente gehen."]], "burgkeller": ["Gewölbekeller", ["Es riecht nach Eiche, Wein und etwas, das länger hier ist als beides.", "Irgendwo zählt jemand Schlüssel."]], "burgoben": ["Gemächer", ["Weiche Teppiche, schwere Vorhänge. So klingt Geld, wenn es schläft."]], "schenkeoben": ["Gästezimmer", ["Drei Betten, eine Kerze, kein Gästebuch."]]}
