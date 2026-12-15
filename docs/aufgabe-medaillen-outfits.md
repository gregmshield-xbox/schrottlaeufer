# Aufgabe: Medaillen und Outfits

Stand: beschlossen von Gregor am 15.12.2026, noch nicht umgesetzt. Kommt in die nächste freie Version.

## Was der Spieler bekommt

Wer das Spiel gewinnt, behält nach dem Neustart zwei Dinge: eine Medaille im Hauptmenü und ein neues Outfit.

| Sieg | Medaille | Outfit |
|---|---|---|
| 1 | Schrott | Rost |
| 2 | Kupfer | Grünspan |
| 3 | Stahl | Stahl |
| 4 | Silber | Asche |
| 5 | Glutkern (leuchtet) | Glutkern |

Ab dem 6. Sieg gibt es kein neues Outfit mehr, die Glutkern-Medaille zählt weiter (× 2, × 3 …).

## Regeln

- Die Belohnung bekommt jeder für sich, sobald **er selbst** alle 6 Senderteile hat. Im Koop gewinnt also nicht automatisch die ganze Gruppe.
- Medaillen und Outfits überstehen den Neustart nach dem Sieg. Nur „Spielstand zurücksetzen“ löscht sie, der Hinweistext am Knopf nennt das.
- Wer schon einen Rang hat, bekommt die Belohnungen dafür nachträglich.
- Freigeschaltete Outfits sind frei wählbar, auch das Standard-Outfit. Die Wahl bleibt gespeichert.
- Reine Optik: kein Einfluss auf Leben, Schaden oder Sichtbarkeit für die Ernter.
- An der Medaille steht, wann und mit wem gewonnen wurde. Bei nachträglich vergebenen Medaillen fehlt diese Angabe.

## Farben

![Outfits von vorn und hinten](outfits.webp)

| Outfit | Jacke | Hose | Stiefel | Handschuhe | Helm | Rucksack | Weste | Lampen |
|---|---|---|---|---|---|---|---|---|
| Standard | a8834a | 4a4a3f | 2c2620 | 2e2a25 | b9b2a0 | 6a5a3e | 55603f | ffb84a |
| Rost | 9a4a24 | 40342c | 2a201a | 2a201a | 8a5236 | 4e3a2c | 5e4a38 | ffb84a |
| Grünspan | 3f8577 | 3a3f3c | 2c2620 | 6b4026 | b06a3c | 7a4a2c | 8a5230 | ffc890 |
| Stahl | 6f8296 | 2f3742 | 1d2126 | 1d2126 | c2cad2 | 46525f | 38434f | bfe4ff |
| Asche | d8d2c2 | 55534c | 2a2a2a | 2a2a2a | e6e2d6 | 77736a | 33322f | ffffff |
| Glutkern | 2b2827 | 1c1a1a | 121111 | d8641c | 262322 | 1f1c1b | e06a1a | ff6a1a |

Halstuch und Schlafrolle behalten immer die Spielerfarbe (allein: Rot wie bisher), damit man sich im Koop erkennt. Die Jacken der Mitspieler werden dafür nicht mehr eingefärbt.

## Wo es im Spiel hingehört

- `godot/scripts/data.gd`: Outfit-Tabelle, neue Felder im Spielstand (`default_state`). Sie müssen den neuen Durchgang nach dem Sieg überstehen, und `wipe_progress` löscht sie. Alte Spielstände laden weiter.
- `godot/scripts/raid.gd`: Spielfigur (`prun.setup`) und `_gear`. Weste und Lampen haben dort noch feste Farben.
- `godot/scripts/raid_coop.gd`: `_mate_mesh` zeichnet die Mitspieler.
- `godot/scripts/net.gd`: `_info` schickt Outfit und Medaille an die Lobby. Unbekannte oder fehlende Werte ergeben das Standard-Outfit. `COMPAT` prüfen.
- `godot/scripts/hub.gd`: Medaillen im Hauptmenü, Auswahl des Outfits mit Vorschau, Medaille neben dem Namen in der Koop-Lobby. Bedienbar mit Maus und Controller.
- Siegmeldung: nennt die neue Medaille und das neue Outfit.

## Fertig, wenn

1. Ein Sieg Medaille und Outfit bringt und beides nach Neustart des Spiels noch da ist (testen mit `testpaket.json`).
2. Gastgeber und Gast sich gegenseitig im richtigen Outfit sehen, auch nach Umfallen und Aufrichten.
3. Im Koop nur der die Belohnung bekommt, der selbst alle 6 Teile hat.
4. Ein alter Spielstand mit Rang seine Belohnungen nachträglich erhält.
5. Alle Reiter bei 1600 × 900 weiter ohne Scrollen passen.
6. Versionsnummer überall erhöht ist, der Eintrag im `CHANGELOG.md` steht und der Punkt aus der Wunschliste entfernt ist.
