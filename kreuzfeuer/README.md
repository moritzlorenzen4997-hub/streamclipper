# Kreuzfeuer

Echtzeit-Strategie auf einer Kreuz-Arena: unten gegen oben, links gegen rechts, in der Mitte jeder gegen jeden. Jeder Arm hat eine linke und eine rechte Bahn mit je einer Brücke über den Fluss. Alle 30 Sekunden wählt jeder Spieler eine von 35 Chaos-Fähigkeiten für eine seiner Truppen, alle 90 Sekunden trifft ein Ereignis die Mitte (Segen, Vernichtung oder Seitenwechsel). Ab der letzten Minute gibt es dreifaches Elixier, bei Gleichstand nach 3 Minuten eine Verlängerung. Zurzeit gegen drei Bots.

- Im Browser spielen: `index.html` öffnen
- APK bauen: `android/build.sh` (benötigte Pakete stehen im Skript) → `kreuzfeuer.apk`
- Regeln und Balance testen: `node test.js 60`

| Datei | Inhalt |
|---|---|
| `js/data.js` | Werte aller Karten, Türme und Fähigkeiten |
| `js/sim.js` | Spiellogik und Bots, ohne Grafik (läuft auch in Node, Grundlage für einen Mehrspieler-Server) |
| `js/gfx.js` | Shader: PBR-Gelände mit Erosionsrauschen, Wellen, Luftstreuung, volumetrische Wolken, Bewegungsunschärfe, Bloom, Farbkorrektur; Grafikstufen `TIERS` |
| `js/view.js`, `js/models.js` | Kamera, Figuren, Partikel, Materialien |
| `tools/figures.py`, `tools/forms.py` | Bauen die animierten Figuren mit Blender, das erzeugt `js/figures.js`. Quellen und Ablauf: `CREDITS.md` |
| `tools/shapes.js` | Aufbau von Geschossen und Umgebung. Danach `node tools/bake.js` ausführen, das erzeugt `js/meshes.js` |
| `tools/sounds.py` | Erzeugt `js/sounds.js` aus CC0-Aufnahmen |
| `js/main.js` | Eingabe, Menüs, Ton |
