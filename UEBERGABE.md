# Schattenklinge 2: Übergabe für einen neuen Chat

Lies diese Datei zuerst. Sie beschreibt den Stand des Spiels, den Aufbau des Projekts und was der Auftraggeber möchte. Sprache: Deutsch.

## Was es ist
3D-Abenteuerspiel in der Art von Fable, gebaut mit **Godot 4.6** (GDScript, Renderer `gl_compatibility`, Physik Jolt), ausgeliefert als Android-APK. Gespielt wird im Querformat auf einem Samsung-Handy. Das Spiel soll später verkauft werden.

- Repository: `moritzlorenzen4997-hub/streamclipper`, Branch **`claude/sharp-hamilton-akjwfv`** (nicht `main`), Spiel im Ordner `godot/`.
- `schattenklinge/` ist die alte Browserfassung und wird nicht mehr weiterentwickelt.
- App-Kennung `de.schattenklinge.godot`.

## Inhalt des Spiels
- Welt 3 × 3 km mit fünf Gebieten: Eichental (E, Stufe 1 bis 9), Blumenmeer (B, 10 bis 18), Dunkeltal (D, 19 bis 27), Naturgewalten (S, 28 bis 36), Frostkrone (F, 37 bis 48). Fünf Städte mit Schloss, viele Dörfer, die Bergstadt Himmelstieg.
- Fünf Hauptaufträge, viele Nebenaufträge, 20 Dungeons, drei große Höhlen, 12 begehbare Burgen, 52 Easter Eggs.
- Kampf mit Abwehr und Parade, Zauber mit Elementen, Wutleiste mit Flammentornado, Springen, Sprungangriff, Pferd, Hund, Lagerfeuer, vier Speicherplätze, Checkpoints, Schmieden und Verzaubern, Läden, Tagesablauf der Bewohner, zerstörbare Umwelt, Wiederaufbau durch die Bewohner.

## Aufbau (`godot/`)
| Ort | Inhalt |
|---|---|
| `skripte/haupt.gd` | Hauptschleife, Zeugen und Kopfgeld, Bewohner, Türen, Speicherpunkte |
| `skripte/spiel.gd` (Autoload `S`) | Spielstand, Werte, Aufträge |
| `skripte/welt.gd` (Autoload `W`) | Gelände, Hindernisse, Wegsuche |
| `skripte/held.gd`, `wesen.gd`, `taktik.gd`, `zuege.gd` | Held, Gegner, Gegnerverhalten |
| `skripte/buerger.gd`, `leute.gd`, `stadt.gd`, `begegnungen.gd` | Bewohner, Stadtleben, Reisende |
| `skripte/zerstoer.gd` | Zerstörung, Gerüste, Wiederaufbau |
| `skripte/schmiedekunst.gd` | Schmiede am Amboss |
| `skripte/ereignisse.gd`, `neben.gd`, `fundorte.gd` | Ereignisse, Nebenaufträge, Verstecke |
| `skripte/innen.gd`, `raumbau.gd`, `moebel.gd`, `schlossleben.gd` | Innenräume und Burgen |
| `skripte/kerker*.gd`, `riesenhoehle.gd`, `endgegner.gd` | Dungeons, Höhlen, Endgegner |
| `skripte/rpg.gd`, `ui*.gd`, `ton.gd`, `umwelt.gd` | Werte und Ausrüstung, Oberfläche, Ton, Licht und Himmel |
| `assets/welt/welt.json` | Karte. Einträge in `obj` werden über ihre Nummer angesprochen: nie löschen oder umsortieren |
| `tools/` | Python- und Blender-Werkzeuge, die Welt, Modelle, Klänge und Stimmen erzeugen |

## Bauen und testen
- Ein Push, der `godot/` ändert, baut die APK über `.github/workflows/godot.yml` (rund 20 Minuten) und startet sie im Emulator. Der Emulatorlauf „swiftshader“ zeigt immer ein graues Bild, maßgeblich ist „swangle“. Die APK liegt danach als Artefakt `Schattenklinge2.apk` beim Lauf.
- `.github/workflows/zip.yml` packt Spiel und Quellcode als Zip (oben `LAUF` und `STAND` anpassen).
- `godot/addons/` steht nicht im Repository. Die Zip mit dem vollen Quellcode enthält es, der Workflow zeigt die Quellen.
- Neue Klassen oder Dateien brauchen zuerst `godot --headless --path . --import`.
- `tests/` enthält kopflose Prüfungen, aus `godot/` aufzurufen: `bash ../tests/pf.sh` (Syntax, keine Ausgabe heißt gut), `bash ../tests/lauf.sh <name> <argumente>`, mit Bildern `bash ../tests/hx.sh <name> …`. Der Testspieler ist `bot_neu.gd` (E, B, D, S, F oder ein Dungeon).

### Fallen in GDScript
- `if a: x; if b: y` in einer Zeile: ein folgendes `else` gehört zum inneren `if`, und alles nach dem Doppelpunkt zum Block.
- Auf einen einzeiligen Rumpf darf kein eingerückter Block folgen.
- `:=` scheitert bei Variant, dann den Typ angeben. Lambdas kopieren Zahlen.
- Ein Parserfehler in einem Skript legt alle abhängigen lahm.

## Wünsche, die immer gelten
- Flüssiges Spiel geht vor; Grafikstandard und Stil beibehalten. Neues immer mit passendem Licht, Klang und guter Grafik.
- Nicht zu leicht: Ausrüstung, Attribute und Fähigkeiten wachsen mit dem Fortschritt, Beute maßvoll.
- Jeder Ort mit eigenem Stil. Abwechslungsreiche Aufträge, Easter Eggs, dynamische Ereignisse.
- Der Held darf nirgends hängen bleiben und durch nichts hindurchlaufen. Häuser betritt man ohne Knopf.
- Jeder kann getötet werden, aber mit Folgen. Schäden im Kampf gegen Räuber und Monster sind kein Verbrechen.
- Keine Ringe am Boden für Gegnerangriffe. Sprungknopf nur an Sprungstellen.
- Große Endgegner bekommen eine Zwischensequenz.
- **Neues nur aus eigener Arbeit, CC0 oder ähnlich freien Lizenzen (MIT).** Vorhandene Teile aus 0 A.D. (CC BY-SA 3.0) dürfen bleiben, siehe `godot/lizenzen.txt`.
- Nichts öffentlich veröffentlichen ohne ausdrückliches Ja.

## Offen
- Ein Hof in Bärenklamm und wenige kleine Türme lassen sich nicht betreten.
- Das Pferd bleibt an steilen Hängen stehen.
- Endgegner im Keller und Frostkönig sind sehr schwer.
- Vor dem Verkauf: Lizenzen der Stimmen (Supertonic 3, 89 Aufnahmen aus ChatGPT „Sound“) und Kopierschutz bei CC BY-SA rechtlich prüfen, Namen „Schattenklinge“ auf Markenschutz prüfen, eigenen Signaturschlüssel anlegen (jetzt Testschlüssel), Repository auf privat stellen.
- Nicht am echten Handy geprüft: Klang der Stimmen und Geräusche, Bildrate in den Städten.
