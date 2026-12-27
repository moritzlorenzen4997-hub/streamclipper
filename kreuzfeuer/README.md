# Kreuzfeuer

Echtzeit-Strategie auf einer Kreuz-Arena: unten gegen oben, links gegen rechts, in der Mitte jeder gegen jeden. Alle 30 Sekunden wählt jeder Spieler eine Chaos-Fähigkeit für eine seiner Truppen. Zurzeit gegen drei Bots.

- Im Browser spielen: `index.html` öffnen
- APK bauen: `android/build.sh` (benötigte Pakete stehen im Skript) → `kreuzfeuer.apk`
- Regeln und Balance testen: `node test.js 60`

| Datei | Inhalt |
|---|---|
| `js/data.js` | Werte aller Karten, Türme und Fähigkeiten |
| `js/sim.js` | Spiellogik und Bots, ohne Grafik (läuft auch in Node, Grundlage für einen Mehrspieler-Server) |
| `js/models.js`, `js/view.js` | Figuren, Arena, Animation |
| `js/main.js` | Eingabe, Menüs, Ton |
