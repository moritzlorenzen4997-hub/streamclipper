# Quellen der 3D-Modelle, Geräusche und Musik

Alle übernommenen Modelle sind gemeinfrei (CC0 1.0, <https://creativecommons.org/publicdomain/zero/1.0/>). Eine Nennung ist nicht vorgeschrieben, wir machen sie trotzdem gern.

| Figur im Spiel | Ausgangsmodell |
|---|---|
| Blechritter, Pfeilzwillinge, Funkenhexe, Harpunier, Grabemeister, Stampfer | KayKit Adventurers 2.0, Kay Lousberg, www.kaylousberg.com |
| König und Turmwächterin | KayKit Adventurers 2.0 (Engineer, Rogue), Kay Lousberg; Kronen und Pelz selbst gebaut |
| Knochenbande, Knochenkoloss, Ballonpilot | KayKit Skeletons 1.1, Kay Lousberg |
| Waffen | KayKit Adventurers, Skeletons und Fantasy Weapons Bits, Kay Lousberg |
| Bewegungen dieser Figuren | KayKit Character Animations 1.1, Kay Lousberg |
| Glutdrache, Flatterschwarm | Quaternius, quaternius.com |
| Schlundwurm, Bohrbot, Bombenballon, Spitzhacke, Helme, Hüte, Türme, Kanone, Brücken, Umgebung | eigene Modelle (`tools/forms.py`, `tools/shapes.js`) |

Bezogen über die npm-Pakete `@nice2dev/assets-3d-games` (KayKit) und `@netforge/asset-library-files` (Quaternius). `tools/figures.py` verfeinert, färbt und verschattet die Modelle mit Blender (`bpy`).

## Geräusche und Musik (ebenfalls CC0)

- Effekte: Kenney (kenney.nl: Impact, RPG, Interface, UI, Sci-Fi Sounds, Music Jingles), OpenGameArt.org und Freesound.org, bezogen über das npm-Paket `game-sound-effects` 0.2.6
- Musik: „Battle Theme A“ von cynicmusic (OpenGameArt.org), Ausschnitt von einer Minute
- `python3 -I tools/sounds.py ORDNER MUSIK.mp3` erzeugt `js/sounds.js`; die Liste im Skript zeigt, welche Datei wofür dient

## Neu erzeugen

1. Beide Pakete entpacken und die Dateien mit `@gltf-transform` ohne Kompression und mit eingebetteten Texturen speichern: `k/` Figuren, `w/` Waffen, `a/` Animationen (`rig-*`), `q/` `dragon` und `bat`.
2. `pip install bpy numpy pillow`
3. `python3 tools/figures.py ORDNER` erzeugt `js/figures.js` (etwa 30 Sekunden). Mit Namen dahinter (`… ORDNER knight tking`) werden nur diese Figuren neu gebaut.
