# Mehrspieler

Heute spielt man gemeinsam im selben WLAN, ohne Server, Konto oder Kosten. Ein Gerät ist Wirt, bis zu sieben weitere treten bei.
Ohne offene Runde ruht der Autoload `Netz`, es ist kein Anschluss offen. Verbunden wird nur, wenn jemand im Menü »Mitspieler« darauf tippt.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `skripte/netz_dienst.gd` | Transport. `NetzDienst` ist die Schnittstelle, `NetzDienst.Lan` die heutige Umsetzung (ENet über UDP) |
| `skripte/netz.gd` | Nachrichten, Prüfung, Mitspieler, Herausforderungen (Autoload `Netz`) |
| `skripte/kaempfer.gd` | Figur eines Mitspielers, Schattens oder Begleiters |
| `skripte/arena.gd` | Zweikampf, Gruppenkampf, zehn Schattenränge |
| `skripte/gilde.gd` | Gilde: Daten, Regeln, Abgleich, Wappen. Kennt den Transport nicht |
| `skripte/gilde_ui.gd`, `skripte/netz_hud.gd` | Menüs und Anzeigen |

## Schnittstelle `Netz.dienst`

`eroeffne(schild)`, `beitreten(ziel)`, `suche(an)`, `sende(an, bytes, sicher)`, `takt(dt)`, `trenne()`, `wirf_raus(pid)`, `wirt()`, `laeuft()`, `adressen()`
und die Signale `bereit`, `dazu`, `fort`, `ende`, `paket(von, bytes)`, `gefunden`.

Ein Online-Dienst ist eine weitere Klasse, die davon erbt. Zwei Zusagen muss sie halten: `von` ist vom Dienst geprüft, und `ALLE_ECHO` kommt bei allen in derselben Reihenfolge an (daran hängt, wer im Kampf zuerst fällt).

## Anschlüsse und Berechtigungen

- UDP 47772 bis 47775 für das Spiel, 47771 für die Suche per Rundruf.
- `INTERNET`: ohne sie öffnet Android keinen Anschluss, auch nicht im WLAN.
- `CHANGE_WIFI_MULTICAST_STATE`: sonst verwirft der WLAN-Chip Rundrufe. Godot holt und löst die Sperre selbst.
- `ACCESS_NETWORK_STATE` und `ACCESS_WIFI_STATE` werden nicht gebraucht und nicht verlangt.
- Neuere Android-Fassungen können für das lokale Netz eine Zustimmung verlangen. Beim Anheben der Ziel-SDK prüfen.
- Gäste-WLANs trennen Geräte oft voneinander. Dann hilft nur ein anderes Netz oder ein Handy-Hotspot.

## Sicherheit heute

- Fremde Daten sind nur feste Bytes oder JSON mit Längen-, Tiefen- und Wertgrenzen. Kein `str_to_var`, keine Objekte.
- Der Wirt stempelt den Absender, begrenzt die Menge und wirft Flutende hinaus.
- Treffer werden auf Reichweite, Takt und Höchstschaden geprüft. Schaden an der eigenen Figur bucht jedes Gerät selbst.
- Kein freier Text, nur feste Rufe. Gesendet werden Spielname, Aussehen, Stufe, Waffe, Wertung, Gilde und eine zufällige Kennung.
- Nicht verschlüsselt und nicht betrugssicher: Wer sein Spiel umbaut, kann unverwundbar sein oder die Gildenkasse fälschen. Unter Bekannten im Wohnzimmer reicht das, online nicht.

## Was echtes Online bräuchte

1. **Vermittlung.** Handys im Mobilfunk erreichen einander meist nicht direkt. Nötig ist ein Server, der Runden vermittelt und Pakete weiterreicht (WebSocket oder WebRTC mit TURN). Für kleine Runden reicht ein einzelner kleiner Mietserver.
2. **Konten.** Anonyme Anmeldung mit Gerätekennung und Wiederherstellungscode, später Google Play Spiele. Mit Konten kommen Datenschutzerklärung, Löschfunktion und Angaben im Play Store.
3. **Datenbank.** Gilden, Mitglieder, Kasse, Wertung. Die Regeln aus `gilde.gd` müssen dann auf dem Server laufen. Der Abgleich per Versionszähler bleibt nur für Geräte ohne Netz.
4. **Schummelschutz.** Der Server rechnet Treffer, Leben und Wertung selbst oder prüft sie wenigstens nach. Das ist der größte Brocken der Arbeit.
5. **Schutz der Spieler.** Namensfilter, Blockieren, Melden, Verschlüsselung (TLS/DTLS).
6. **Laufende Kosten.** Server, Datenbank und Datenmenge kosten monatlich, dazu Pflege und Aufsicht. Preise vor einer Entscheidung beim Anbieter nachsehen. Gemessen sendet der Wirt bei acht Leuten rund 13 KB/s.

Vernünftige Reihenfolge: zuerst Vermittlung mit Rundencode für Freunde, dann Konten und Gilden, erst danach eine öffentliche Rangliste.
