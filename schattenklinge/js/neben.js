// Nebenaufträge, Schätze, Talismane und Tiere im Tal
const L = (...a) => a;
export const TAL = {
  zahn: ['Wolfszahn', 'Deine Hiebe treffen 12 % härter'], ring: ['Ring der Braut', 'Flüche halten dich nur halb so lange'],
  marke: ['Dienstmarke der Wache', 'Du steckst 10 % weniger Schaden ein'], glas: ['Blitzglas', 'Schattenfeuer kostet ein Drittel weniger'], klee: ['Vierblättriges Kleeblatt', 'Gegner lassen mehr Gold fallen']
};
// Zustand je Auftrag: 0 unbekannt, 1 läuft, 2 zurückbringen, 3 fertig
export const SIDE = {
  funke: { n: 'Funke ist weg', giver: 'v3', tal: null, spot: [-92, 128], t: 'Such den Hund Funke im Wald östlich vom Dorf', r: 'Bring Emil die Nachricht',
    ask: L('He, du! Mit dem Feuerschwert! Hast du Funke gesehen? Das ist mein Hund.', 'Er ist einem Wolf nachgelaufen. Einem Wolf! Er ist doch nur mutig, nicht schlau.', ['Er bellt manchmal, im Wald im Osten. Aber ich darf nicht aus dem Dorf. Holst du ihn?', ['Klar. Kein Hund bleibt zurück.', 1], ['Ich mag Katzen lieber.', 0]]),
    wait: L('Im Wald, östlich vom Dorf! Wenn du leise bist, hörst du ihn bellen.'), end: L('FUNKE! Du stinkst! Du stinkst so gut!', 'Er guckt dich ganz komisch an. So hat er mich nie angeguckt. Ich glaub … er will mit dir gehen.', 'Nimm ihn mit. Aber du musst ihm die Ohren kraulen. Jeden Tag. Und er findet Schätze, ehrlich! Meistens Knochen.') },
  grau: { n: 'Graumaul', giver: 'konrad', tal: 'zahn', spot: [-60, 196], t: 'Erlege den Leitwolf Graumaul in den Hügeln östlich des Lagers', r: 'Berichte Ritter Konrad',
    ask: L('Halt! … Ach, du bist es. Gut. Ich habe etwas für jemanden, der nicht viel fragt.', 'Drei meiner Männer sind verwundet. Ein Wolf, groß wie ein Pony. Die Hirten nennen ihn Graumaul.', ['Er ist zu klug für unsere Fallen. Vielleicht ist er nicht zu klug für dich. Übernimmst du die Jagd?', ['Zeig mir die Richtung.', 1], ['Heute nicht.', 0]]),
    wait: L('Graumaul streift durch die Hügel südöstlich, jenseits des Räuberlagers. Er kommt nie allein.'), end: L('Du lebst. Und du riechst nach Wolf. Beides gute Zeichen.', 'Nimm den Zahn. Bei uns trägt ihn, wer den Winter nicht fürchtet.') },
  strauss: { n: 'Weiße Blumen', giver: 'braut', tal: 'ring', spot: [112, 184], t: 'Pflücke den weißen Brautstrauß im Blumenmeer', r: 'Bring Elisabeth in Grauenfurt den Strauß',
    ask: L('Ist er schon da? Er wollte vor dem Läuten zurück sein.', 'Er ging hinaus in den Nebel, um mir Blumen zu holen. Weiße. Aus dem Tal im Osten.', ['Das Kleid ist fertig, die Kerzen brennen. Nur die Blumen fehlen. Würdest du … nachsehen, wo er bleibt?', ['Ich bringe dir deine Blumen.', 1], ['Er kommt nicht mehr, Elisabeth.', 0]]),
    wait: L('Weiße Blumen. Im Osten, wo die Wiesen bis zum Himmel reichen. Dort wollte er suchen.'), end: L('Weiß. Genau wie versprochen. Wo … lagen sie?', '*Du erzählst ihr von dem Mantel, der daneben im Gras lag. Und davon, dass er die Hand noch um die Stiele geschlossen hatte.*', 'Dann hat er sie gefunden. Er war auf dem Weg zu mir. Das … das genügt mir. Nimm den Ring. Ich brauche ihn nicht mehr, um zu wissen, wer ich bin.') },
  wache: { n: 'Der Dienst ist zu Ende', giver: 'osk', tal: 'marke', need: 8, t: 'Erlöse Skelette der Dorfwache', r: 'Melde dich bei Hauptmann Oskar',
    ask: L('Keiner verlässt seinen Posten! Das habe ich befohlen.', 'Sie haben gehorcht. Alle zwölf. Bis zuletzt.', ['Sie laufen noch immer Patrouille, nur ohne Fleisch auf den Knochen. Ich kann den Befehl nicht zurücknehmen, sie hören mich nicht mehr. Tust du es für mich?', ['Ich löse sie ab.', 1], ['Das ist dein Fehler, nicht meiner.', 0]]),
    wait: L('Sie marschieren noch. Ich höre ihre Schritte. Acht fehlen mir im Glied … nein. Acht fehlen mir in Frieden.'), end: L('Wache … abtreten.', '*Oskar nimmt zum ersten Mal den Helm ab. Darunter ist er noch sehr jung.*', 'Das ist meine Marke. Gib gut auf dich acht. Das ist kein Befehl. Nur eine Bitte.') },
  blitz: { n: 'Neun zu null', giver: 's2', tal: 'glas', need: 4, t: 'Weiche Blitzen im letzten Moment aus', r: 'Erzähl Yrsa davon',
    ask: L('Ich fange Blitze. Bisher haben sie gewonnen. Neun zu null.', ['Man muss ganz nah dran sein, wenn sie einschlagen, aber nicht darunter. Mein Knie macht das nicht mehr mit. Du siehst flink aus. Vier Stück?', ['Was soll schon passieren.', 1], ['Du bist verrückt.', 0]]),
    wait: L('Wenn der blaue Kreis kommt: raus da, aber bleib in der Nähe! Näher als sechs Schritt, sonst zählt es nicht.'), end: L('Neun zu vier! Das ist ja fast ein Unentschieden!', 'Hier, das ist Blitzglas. Entsteht, wo der Himmel den Sand küsst. Bei dir ist es besser aufgehoben. Bei mir explodiert es immer.') }
};
// Vergrabene Schätze: [x, z, Fund]
export const DIG = [[-206, 152, 40], [-118, 158, 'pot'], [-84, 214, 60], [-150, 208, 'klee'], [146, 160, 45], [214, 176, 'pot'], [122, 236, 70], [-168, -138, 55], [-214, -230, 80], [-100, -160, 'pot'], [118, -160, 60], [180, -140, 90], [30, 60, 50], [-46, -30, 'pot']];
// Tiere: Art, Mitte, Anzahl, Umkreis, Maßstab
export const TIERE = [
  ['kuh', -138, 104, 3, 12, 1], ['schaf', -118, 118, 5, 11, 1], ['schwein', -150, 134, 2, 5, 1], ['ziege', -196, 120, 2, 8, 1], ['pferd2', -206, 142, 2, 8, 1], ['gans', -205, 188, 4, 6, 1], ['beagle', -176, 178, 1, 9, 1],
  ['reh', 140, 178, 4, 20, 1], ['reh', 206, 150, 3, 18, 1], ['reh', 96, 170, 3, 16, 1], ['ziege', 186, 190, 2, 7, 1], ['esel', 160, 172, 1, 5, 1], ['schaf', 158, 206, 4, 10, 1],
  ['ziege', 138, -136, 3, 9, 1], ['esel', 126, -150, 1, 5, 1], ['huhn', 140, -160, 3, 5, 1]
];
