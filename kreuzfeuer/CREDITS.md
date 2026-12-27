# Quellen der 3D-Modelle, Effekte, Geräusche und Musik

Alle übernommenen Modelle sind gemeinfrei (CC0 1.0, <https://creativecommons.org/publicdomain/zero/1.0/>). Eine Nennung ist nicht vorgeschrieben, wir machen sie trotzdem gern.

| Figur im Spiel | Ausgangsmodell |
|---|---|
| Körper, Gesichter, Haut und Haare aller Menschen (Bastionswächter, Obsidianschützen, Sturmheroldin, Dombrecher, Himmelslanzer, Kesselgräber, Wurzelkoloss, König, Turmwache) | MakeHuman (www.makehumancommunity.org, CC0), Daten aus dem npm-Paket `ara3d-data` 1.4.0 |
| Rüstungen, Kleidung und Waffen dieser Figuren | eigene Modelle (`tools/human.py`, `tools/cast.py`) |
| Knochenbande | eigenes Modell (`tools/cast.py`) |
| Bewegungen dieser Figuren | KayKit Character Animations 1.1, Kay Lousberg, www.kaylousberg.com |
| Aschewyvern, Nachtschwärmer, Kriegsballon, Sandschlund, Bohrpanzer | eigene Modelle und Bewegungen (`tools/beasts.py`, `tools/forms.py`) |
| Türme, Kanone, Brücken, Umgebung | eigene Modelle (`tools/forms.py`, `tools/shapes.js`) |

Bezogen über die npm-Pakete `@nice2dev/assets-3d-games` (KayKit) und `@netforge/asset-library-files` (Quaternius). `tools/figures.py` verfeinert, färbt und verschattet die Modelle mit Blender (`bpy`).

## Effekte

- Rauch, Funken, Blitze und Lichter: Kenney Particle Pack (kenney.nl, CC0), aus dem Repository `Calinou/kenney-particle-pack`
- Explosion und Flamme: selbst gerechnet mit `tools/vfx.py` (`python3 tools/vfx.py ORDNER` erzeugt `js/vfxtex.js`)

## Geräusche und Musik

**Nennung vorgeschrieben (CC BY 4.0, <https://creativecommons.org/licenses/by/4.0/>):** „Oculus Audio Pack“ von Meta, aus `facebookincubator/meta-open-sound`. Stimmen, Schritte, Schwerter, Schläge, Siegesmusik, Brandung und Wind. Die Aufnahmen wurden geschnitten, gemischt und in der Tonhöhe verändert. Diese Nennung steht auch im Hauptmenü des Spiels und muss dort bleiben.

Alles Weitere ist CC0:

- `@fastmotion/sfx` (tiefe Schläge, Kinoschläge, Windstöße), OpenGameArt-Pakete RPG Sound Pack, Battle Sound Effects und Hits & Punches über `mcamento8/open-game-sfx-index`

- Effekte: Kenney (kenney.nl: Impact, RPG, Interface, UI, Sci-Fi Sounds, Music Jingles), OpenGameArt.org und Freesound.org, bezogen über das npm-Paket `game-sound-effects` 0.2.6
- Musik: „Battle Theme A“ von cynicmusic (OpenGameArt.org), Ausschnitt von einer Minute
- `python3 -I tools/sounds.py GAME_SOUNDS OCULUS_OGG FASTMOTION OGA_INDEX_AUDIO MUSIK.mp3` erzeugt `js/sounds.js`; die Liste im Skript zeigt, welche Datei wofür dient

## Neu erzeugen

1. MakeHuman-Daten (`base.pack`, `targets.pack`, `proxies/`, `textures/`) nach `mh/` legen. Beide KayKit-/Quaternius-Pakete entpacken und die Dateien mit `@gltf-transform` ohne Kompression und mit eingebetteten Texturen speichern: `k/` Figuren, `w/` Waffen, `a/` Animationen (`rig-*`), `q/` `dragon` und `bat`.
2. `pip install bpy numpy pillow`
3. `python3 tools/figures.py ORDNER` erzeugt `js/figures.js` (etwa 30 Sekunden). Mit Namen dahinter (`… ORDNER knight tking`) werden nur diese Figuren neu gebaut.
