# Regelbuch Schrottläufer

Claude liest diese Datei am Anfang jedes Chats zu diesem Projekt. Eine neue Regel kommt nur dazu, wenn etwas zum zweiten Mal schiefgeht.

## Worum es geht

Ein PC-Spiel, das Gregor mit zwei Freunden im Online-Koop spielt. Spaß zu dritt geht vor allem anderen. Kein Verkauf, keine Veröffentlichung, keine Handy-Version. PvP nur unter Freunden (Reiter „PvP“, seit 1.00069), ohne Anti-Cheat.

## Zusammenarbeit

- Deutsch, kurz und ohne Fachbegriffe. Gregor programmiert nicht: Was er selbst tun muss, Klick für Klick erklären.
- Ideen und Fehler stehen in `WUNSCHLISTE.md`. Nicht jede Idee sofort einbauen.

## Ablage

- GitHub: nur der Zweig `main`. Keine weiteren Entwicklungszweige. (`gh-pages` enthält nur die Datenschutzseite.)
- PC: `C:\Godot\Schrottlaeufer\godot` entspricht dem Ordner `godot/` hier. Nach jeder Änderung haben beide denselben Stand.
- Bibliotheken und Aufnahmen: `C:\Godot\Biblotheken` (der Ordner heißt wirklich so).
- Pfade auf dem PC vor dem Schreiben prüfen, nie raten.

## Version

- Jede Änderung am Spiel: +0,00001 und ein Eintrag oben in `CHANGELOG.md`. Reine Textdateien wie diese zählen nicht.
- Die Nummer steht an mehreren Stellen, immer alle ändern:
  - `godot/scripts/data.gd` (`VERSION`)
  - `godot/project.godot` (`config/version`)
  - `godot/export_presets.cfg` (`file_version` und `product_version`, Schreibweise `1.0.0.35`)
  - `README.md` und `godot/README.md`
- Im Koop brauchen alle dieselbe Version. Ausnahmen stehen in `COMPAT` in `godot/scripts/net.gd`. Dort nur Versionen eintragen, die wirklich zusammen funktionieren.

## Koop zuerst

- Jede Neuerung funktioniert auch für Gäste, nicht nur beim Gastgeber.
- Neue Angriffe und Gegenstände im Raid werden an die Gäste gemeldet, und die Karte ist bei allen gleich. Wie das geht, steht in `godot/README.md` unter „Koop“.

## Vor jeder neuen exe

1. Das Spiel startet, mit DirectX 12 und mit OpenGL (Reiter „Mehr“ → „Grafikschnittstelle“).
2. Eine Runde allein bis zur Extraktion.
3. Eine kurze Koop-Runde mit mindestens einem Gast.
4. Alle Mitspieler bekommen dieselbe exe.

Was Claude nicht selbst prüfen konnte, sagt Claude dazu.

## Gestaltung

- Menüs ruhig und einheitlich. Jeder Reiter passt bei 1600 × 900 ohne Scrollen auf eine Seite.
- Klänge wuchtig und realistisch, nach Gregors Aufnahmen.
- Häuser zerstört und dreckig, wie im Zweiten Weltkrieg. Figuren nicht kastig.
- Abstand zu Arc Raiders: kein „ARC“, keine fremden Logos oder Bilder. Die Maschinen heißen „Ernter“, das Material „Glutkern“.
- Der Spieler heißt nie „Läufer“. Andere Menschen im Raid und der vierbeinige Ernter dürfen so heißen.
- Neue fremde Bestandteile kommen mit Lizenz in die Credits.

## Feste Story-Punkte

- Die KI heißt AION, das Projekt und der Sender heißen Prometheus.
- 6 Karten, 6 Kapitel, 6 Senderteile. Jedes Teil liegt in der Mitte seiner Karte, bewacht von Drohnen, und zählt erst nach der Extraktion.
- Den Auftrag gibt im Intro ein alter Mann, aus der Ich-Perspektive, mit Gregors Tonaufnahme. Der Schutzraum hat dort keinen Namen.
- Mit allen 6 Teilen: Sieg mit Videosequenz, dann Neustart mit Rang +1 und 10 % mehr Schaden der Maschinen.
