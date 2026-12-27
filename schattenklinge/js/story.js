// Geschichte: Figuren, Gespräche, Aufträge
export const NPCS = [
  // Eichenbrück
  { id: 'alma', name: 'Bürgermeisterin Alma', x: -171, z: 172, o: { fem: 1, seed: 3, top: 0x7a2f3a, bot: 0x5a2a36, apron: 0, hair: 0x8a8078, cloak: 0x4a3a2a }, stay: 1 },
  { id: 'konrad', name: 'Ritter Konrad', x: -196, z: 134, o: { armor: 1, helm: 1, plume: 0x2f55a8, tabard: 0x2f55a8, weapon: 'sword', shield: 1, seed: 5 }, stay: 1, guard: 1 },
  { id: 'k1', name: 'Ritter der Eiche', x: -158, z: 163, o: { armor: 1, helm: 1, plume: 0x9a2a2a, tabard: 0x2f55a8, weapon: 'sword', shield: 1, seed: 6 }, wander: 12, guard: 1, bark: 'knight' },
  { id: 'k2', name: 'Ritter der Eiche', x: -128, z: 188, o: { armor: 1, helm: 1, tabard: 0x2f55a8, weapon: 'sword', shield: 1, seed: 7 }, wander: 16, guard: 1, bark: 'knight' },
  { id: 'hanne', name: 'Händlerin Hanne', x: -181.5, z: 180, o: { fem: 1, seed: 12, top: 0x4a7a5a, bot: 0x6a5030, apron: 1, scarf: 0xc8a040 }, stay: 1, shop: 1 },
  { id: 'v1', name: 'Bauer Jost', x: -140, z: 126, o: { seed: 21, straw: 1, beard: 1, top: 0xa8804a }, wander: 9, bark: 'farm' },
  { id: 'v2', name: 'Müllerin Trude', x: -146, z: 120, o: { fem: 1, seed: 22, apron: 1, scarf: 0xeeeeee }, wander: 6, bark: 'farm' },
  { id: 'v3', name: 'Dorfkind Emil', x: -178, z: 168, o: { child: 1, seed: 23, top: 0x3a6a9a }, wander: 10, bark: 'kid', fast: 1 },
  { id: 'v4', name: 'Dorfkind Greta', x: -174, z: 185, o: { child: 1, fem: 1, seed: 24, top: 0xc85a5a, bot: 0x8a4a5a }, wander: 10, bark: 'kid', fast: 1 },
  { id: 'v5', name: 'Fischer Ole', x: -209, z: 193, o: { seed: 25, beard: 1, top: 0x3a4a5a, hair: 0x8a8078 }, stay: 1 },
  { id: 'v6', name: 'Schmied Bertram', x: -165, z: 182, o: { seed: 26, beard: 1, top: 0x4a3a34, hair: 0x1e1814, scale: 1.08 }, wander: 4, bark: 'folk', act: 'work' },
  { id: 'v7', name: 'Magd Rosa', x: -186, z: 172, o: { fem: 1, seed: 27, apron: 1, hair: 0xa87a3e }, wander: 9, bark: 'folk' },
  { id: 'krake', name: 'Zöllner Krake', x: 4, z: 169, o: { seed: 31, hood: 0x4a3a30, mask: 0x7a2a2a, top: 0x3a3a3a, weapon: 'club' }, stay: 1 },
  // Honighag
  { id: 'liesel', name: 'Imkerin Liesel', x: 175, z: 173, o: { fem: 1, seed: 41, top: 0xe0b040, bot: 0x7a5a30, straw: 1, apron: 1 }, stay: 1 },
  { id: 'b1', name: 'Gärtner Florian', x: 166, z: 184, o: { seed: 42, straw: 1, top: 0x6a9a5a }, wander: 9, bark: 'flower' },
  { id: 'b2', name: 'Malerin Ida', x: 208, z: 134, o: { fem: 1, seed: 43, top: 0x9a6ac0, bot: 0x5a3a7a, scarf: 0xe07aa8 }, stay: 1 },
  { id: 'b3', name: 'Honigkind Mats', x: 178, z: 184, o: { child: 1, seed: 44, top: 0xe0a030 }, wander: 9, bark: 'kid', fast: 1 },
  { id: 'b4', name: 'Kräuterfrau Senta', x: 166.5, z: 169, o: { fem: 1, seed: 45, top: 0x5a7a4a, hair: 0xb0a8a0, apron: 1 }, stay: 1, shop: 1 },
  // Grauenfurt
  { id: 'anselm', name: 'Pater Anselm', x: -178, z: -172, o: { fem: 1, seed: 51, beard: 1, hood: 0x8a9ab0, top: 0x8a9ab0, bot: 0x8a9ab0, ghost: 1 }, stay: 1 },
  { id: 'mina', name: 'Mina', x: -192, z: -190, o: { child: 1, fem: 1, seed: 52, ghost: 1 }, wander: 5 },
  { id: 'veit', name: 'Laternenanzünder Veit', x: -140, z: -146, o: { seed: 53, ghost: 1, cloak: 0x556677 }, wander: 7 },
  { id: 'braut', name: 'Die Braut Elisabeth', x: -229, z: -212, o: { fem: 1, seed: 54, ghost: 1, scarf: 0xffffff }, wander: 6 },
  { id: 'osk', name: 'Hauptmann Oskar', x: -196, z: -166, o: { seed: 55, ghost: 1, armor: 1, helm: 1, weapon: 'sword' }, wander: 6 },
  { id: 'griet', name: 'Kerzenfrau Griet', x: -187, z: -184, o: { fem: 1, seed: 56, hair: 0xb0a8a0, top: 0x4a4450, bot: 0x3a3440, scarf: 0x5a4a5a }, stay: 1, shop: 1 },
  // Sturmwacht
  { id: 'runa', name: 'Sturmwächterin Runa', x: 143, z: -155, o: { fem: 1, seed: 61, top: 0x3a5a6a, bot: 0x3a3a44, cloak: 0x7a4a34, hair: 0xc8763a }, stay: 1 },
  { id: 's1', name: 'Harpunier Knut', x: 134, z: -144, o: { seed: 62, beard: 1, cloak: 0x4a4a50, top: 0x5a4a40 }, wander: 8, bark: 'storm' },
  { id: 's2', name: 'Blitzfängerin Yrsa', x: 150, z: -146, o: { fem: 1, seed: 63, top: 0x7a5a3a, cloak: 0x3a4a5a }, wander: 8, bark: 'storm' },
  { id: 's3', name: 'Händler Torvi', x: 132, z: -154, o: { seed: 64, beard: 1, hair: 0x8f3f1e, top: 0x6a4a3a, cloak: 0x5a5040 }, stay: 1, shop: 1 }
];
export const BARK = {
  knight: ['Haltet die Straße frei!', 'Bei der Eiche, ein ruhiger Tag.', 'Augen auf. Hier treiben sich Gauner herum.', 'Diese Klinge … woher habt Ihr die?'],
  farm: ['Schönes Wetter für die Ernte.', 'Finger weg von meinen Hühnern!', 'Der Wind steht gut heute.'],
  kid: ['Zeig mal dein Schwert!', 'Fang mich doch!', 'Brennt das wirklich lila?', 'Wenn ich groß bin, werd ich Held!'],
  folk: ['Guten Tag, Wanderer.', 'Mein Kuchen! Wer hat meinen Kuchen?', 'Hast du das Schild am Pass gelesen?', 'Früher war mehr Brücke in Eichenbrück.'],
  flower: ['Riecht nur, riecht!', 'Die Ranken wachsen über Nacht.', 'Nicht auf die Mohnblumen treten!'],
  storm: ['Unter dem Mast bist du sicher. Meistens.', 'Heute nur drei Tornados. Milder Tag.', 'Wenn das Meer zurückweicht, lauf bergauf!'],
  good: ['Da ist unser Held!', 'Ein Hoch auf den Wanderer!', 'Danke, für alles!'], evil: ['Nicht hinsehen. Einfach nicht hinsehen.', 'Bitte … tu mir nichts.', 'Schließt die Fensterläden!']
};
export const QUESTS = {
  E: { name: 'Die Bande vom Eichenwald', giver: 'alma', need: 5, spot: [-112, 232], count: 'Gauner besiegt', boss: ['einauge', 'Stelle Einauge Rolf im Räuberlager'], ret: 'Kehre zu Alma zurück', start: 'Sprich mit Bürgermeisterin Alma in Eichenbrück' },
  B: { name: 'Was unter den Blüten wächst', giver: 'liesel', need: 5, spot: null, count: 'Mondblüten gesammelt', boss: ['rankenmutter', 'Besiege die Rankenmutter am Riesenbaum'], ret: 'Bring Liesel die Nachricht', start: 'Sprich mit Imkerin Liesel in Honighag' },
  D: { name: 'Die letzte Glocke', giver: 'anselm', need: 3, spot: null, count: 'Seelenlaternen entzündet', boss: ['gloeckner', 'Erlöse den Glöckner auf dem Friedhof'], ret: 'Sprich mit Pater Anselm', start: 'Finde den Geist von Pater Anselm in Grauenfurt' },
  S: { name: 'Das Herz des Sturms', giver: 'runa', need: 3, spot: null, count: 'Sturmsteine geweckt', boss: ['koloss', 'Bezwinge den Glutkoloss am Fuß des Vulkans'], ret: 'Kehre zu Runa zurück', start: 'Sprich mit Sturmwächterin Runa in Sturmwacht' }
};
const L = (...a) => a;
// Jede Zeile: Text oder [Text, [Antwort, Aktion]…]
export const TALK = {
  alma: q => q === 0 ? L('Ein Kapuzenmann mit brennendem Säbel. Genau das hat mir heute noch gefehlt.', 'Aber gut. Du siehst aus, als könntest du Ärger machen. Ich brauche jemanden, der Ärger macht. Bei den Richtigen.', 'Die Bande vom Eichenwald plündert unsere Karren. Ihr Lager liegt südöstlich, hinter dem Palisadenzaun.', ['Fünf von ihnen weniger, und Einauge Rolf kommt aus seinem Zelt gekrochen. Hilfst du uns?', ['Ich kümmere mich darum.', 'accept'], ['Was springt dabei heraus?', 'accept2'], ['Nicht mein Problem.', 'no']])
    : q === 1 ? L('Das Lager liegt südöstlich vom Dorf. Folge dem Weg und der Rauchsäule.') : q === 2 ? L('Rolf ist noch da draußen. Er hat ein Auge verloren, aber nicht das Mundwerk.')
      : q === 3 ? L('Ich habe es schon gehört. In Eichenbrück hat man die ganze Nacht getanzt.', 'Hier, dein Gold. Und das hier … meine Großmutter nannte es einen Herzsplitter. Es fing an zu leuchten, als deine Klinge durchs Tor kam.', 'Vier Täler, vier Splitter. Im Steinkreis in der Mitte gehören sie zusammen. Mehr weiß ich nicht, und ehrlich gesagt will ich es auch nicht wissen.') : L('Schön, dich zu sehen. Die Straßen sind sicher, und Bertram hat sogar gelächelt. Fast.'),
  konrad: () => L('Halt! … Ach, du bist es.', 'Ich habe Klingen gesehen, die brannten. Immer waren es die Träger, die am Ende zu Asche wurden.', 'Ein Rat: Weiche aus, bevor sie zuschlagen, nicht danach. Und im Dunkeltal bleib bei den Laternen.'),
  liesel: q => q === 0 ? L('Psst! Leise. Die Blumen hören zu.', 'Nein, wirklich. Seit dem Vollmond wachsen Ranken zwischen den Beeten. Mit Zähnen. Drei Bienenkörbe haben sie gefressen, samt Bienen!', ['Sammle fünf Mondblüten, sie leuchten blau. Ihr Duft lockt die Mutter der Ranken hervor. Machst du das?', ['Für die Bienen.', 'accept'], ['Wächst mir das über den Kopf?', 'accept2'], ['Später vielleicht.', 'no']])
    : q === 1 ? L('Mondblüten leuchten blau, du kannst sie kaum übersehen. Die Ranken leider auch nicht.') : q === 2 ? L('Sie ist wach. Am Riesenbaum im Südosten. Spürst du, wie der Boden summt?')
      : q === 3 ? L('Es ist still. Richtig still. Nur Bienen!', 'Nimm Honig. Nimm Gold. Und nimm das, es lag im Wurzelwerk und summt genau wie dein Säbel.') : L('Die Bienen haben eine nach dir benannt. Sie sticht am liebsten.'),
  anselm: q => q === 0 ? L('Du … siehst mich? Dann ist auch über dir ein Schatten.', 'Grauenfurt war einmal ein Dorf voller Lieder. Dann kam der Nebel. Unser Glöckner Matthis sollte läuten, um alle zu wecken.', 'Doch er schlief. Und als er am Morgen aufwachte, war er der Einzige, der noch aufwachen konnte.', ['Seitdem läutet er jede Nacht und lässt niemanden gehen. Entzünde die drei Seelenlaternen, dann muss er sich zeigen. Tust du das für uns?', ['Ihr sollt Ruhe finden.', 'accept'], ['Was habe ich davon?', 'accept2'], ['Ich spreche nicht mit Toten.', 'no']])
    : q === 1 ? L('Drei Laternen: im Osten, im Norden und beim Friedhof. Wenn sie brennen, erwachen die Gebeine. Sei bereit.') : q === 2 ? L('Hörst du die Glocke? Matthis wartet auf dem Friedhof. Sei gnädig. Er war es zu sich selbst nie.')
      : q === 3 ? L('Zum ersten Mal seit hundert Jahren ist es still.', 'Matthis ist gegangen, und wir werden ihm folgen. Bald. Ein wenig wollen wir noch das Laternenlicht ansehen.', 'Nimm den Splitter. Wir haben ihn mit unseren Tränen bezahlt, also gib gut auf ihn acht.') : L('Das Licht ist warm heute. Ich hatte vergessen, wie sich warm anfühlt.'),
  mina: (q, f) => f.doll === 1 ? L('Lotte! Du hast Lotte gefunden!', 'Mama hat gesagt, ich soll im Haus bleiben und nicht zum Steinbogen. Aber Lotte lag doch noch dort.', 'Jetzt muss ich nicht mehr suchen. Danke, Kapuzenmann. *Mina lächelt und wird ein wenig heller.*') : f.doll === 2 ? L('Lotte sagt, du riechst nach Rauch. Aber nach gutem.') : L('Hast du meine Puppe gesehen? Lotte hat ein rotes Kleid.', 'Ich hab sie am großen Steinbogen verloren, als der Nebel kam. Mama ruft bestimmt schon. Sie ruft seit … seit …', '… seit wann ist es eigentlich dunkel?'),
  veit: () => L('Jede Nacht zünde ich sie an. Jede Nacht bläst der Wind sie aus.', 'Damals habe ich eine vergessen. Nur eine. Die am Haus meiner Tochter.', 'Bleib im Licht, Fremder. Im Licht verliert der Fluch seinen Griff.'),
  braut: () => L('Ist er schon da? Er wollte vor dem Läuten zurück sein.', 'Er ging hinaus in den Nebel, um mir Blumen zu holen. Weiße. Aus dem Tal im Osten.', 'Die Glocke läutet und läutet. Aber eine Hochzeit hat doch nur ein einziges Läuten, oder?'),
  osk: () => L('Keiner verlässt seinen Posten! Das habe ich befohlen.', 'Sie haben gehorcht. Alle zwölf. Bis zuletzt.', 'Sie laufen noch immer Patrouille, nur ohne Fleisch auf den Knochen. Wenn du sie triffst … sag ihnen, der Dienst ist zu Ende.'),
  runa: q => q === 0 ? L('Duck dich! … Gut. Der war knapp.', 'Willkommen in Sturmwacht. Hier brennt der Himmel, das Meer klettert, und die Erde hat Schluckauf.', ['Früher hielten drei Sturmsteine das Tal im Gleichgewicht. Jetzt schlafen sie. Weck sie mit deiner Klinge. Traust du dir das zu?', ['Ich mag schlechtes Wetter.', 'accept'], ['Und wenn mich der Blitz trifft?', 'accept2'], ['Mir ist das zu stürmisch.', 'no']])
    : q === 1 ? L('Drei Steine: einer im Osten, einer im Nordwesten, einer am Fuß des Vulkans. Rote Kreise am Boden heißen: weg da!') : q === 2 ? L('Die Steine sind wach, und etwas anderes auch. Der Glutkoloss steigt aus dem Vulkan. Warte, bis er zuschlägt, und dann triff ihn von hinten.')
      : q === 3 ? L('Er ist wieder Stein. Gut. Als Stein war er mir immer sympathischer.', 'Hier: Gold, und der letzte warme Brocken aus seiner Brust. Er schlägt wie ein Herz.') : L('Nur zwei Beben seit dem Frühstück. Du hast Wunder gewirkt.'),
  v1: () => L('Sieben Hühner hab ich. Hatte ich. Manche Leute treten danach, stell dir vor.'), v2: () => L('Die Mühle mahlt, solange der Wind will. Und wenn er nicht will, mahl ich mit den Zähnen.'),
  v5: () => L('Im See schwimmt ein Karpfen, der ist älter als das Dorf.', 'Ich hab ihn dreimal gefangen. Dreimal hat er mich so angeschaut, dass ich mich entschuldigt hab.'), v6: () => L('Zeig mal her. Hm. Kerben, Risse, brennt von selbst.', 'Das Ding ist nicht geschmiedet worden. Das ist gewachsen.'), v7: () => L('Du bist ja überall geflickt! Komm nach der Ernte vorbei, dann näh ich dir den Umhang ordentlich.'),
  b1: () => L('Rot für Mut, Gelb für Freude, Violett für Leute wie dich.'), b2: () => L('Steh still! … Das Licht auf deiner Kapuze. Perfekt.', 'Ich male das Tal, bevor die Ranken es verschlucken. Auf dem letzten Bild waren sie schon drauf. Ich habe sie nicht gemalt.'),
  s1: () => L('Siehst du das Wrack am Strand? Die Welle hat es auf den Berg gesetzt und am nächsten Tag wieder abgeholt.'), s2: () => L('Ich fange Blitze. Bisher haben sie gewonnen. Neun zu null.')
};
export const LORE = 'Man nennt dich den Wanderer. Woher die Schattenklinge kommt, weißt du nicht mehr, nur, dass sie flüstert. Sie will in den Steinkreis zwischen den vier Tälern. Und sie will, dass du die Herzsplitter mitbringst.';
