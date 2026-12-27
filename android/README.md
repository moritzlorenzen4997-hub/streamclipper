# Android-App

Schlanke Hülle um das Spiel in `schattenklinge/`. Die Spieldateien werden beim Bauen in die App kopiert, sie läuft ohne Internet.

- **Bauen:** GitHub Actions, Ablauf „Schattenklinge APK“ (startet bei jeder Änderung). Die fertige Datei liegt dort unter „Artifacts“.
- **Lokal:** `gradle -p android assembleDebug` mit Android-SDK 35 und Java 17.
- **Probe:** `android/probe.sh` startet die App im Emulator und macht Bildschirmfotos.
