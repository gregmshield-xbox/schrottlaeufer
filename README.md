# Schrottläufer

Ein 3D-Extraction-Spiel von **Nebelwand** für Browser, Handy und Controller.
Aktuelle Version: **0.90025**

Vor vierzig Jahren kamen die Ernter, Maschinen, die alles holen, was Strom trägt. Die Menschen leben seitdem in den Tunneln von Tiefstadt. Als Läufer gehst du nach oben, plünderst Material und versuchst, lebend zurückzukommen.

## Godot-Fassung

Im Ordner [`godot/`](godot/README.md) liegt das Spiel als Projekt für die Godot Engine 4.7, vorbereitet für den Export als Android-App (Play Store). Anleitung dort.

## Starten (Web-Fassung)

`index.html` im Browser öffnen (am besten Chrome oder Edge). Die Datei `nebelwand.webp` muss im selben Ordner liegen. Die 3D-Bibliothek three.js wird beim Start aus dem Internet geladen.

## Inhalt

- 3D-Welt mit Schulterkamera, sechs Gebieten und Tag-, Abend- und Nebelstimmung
- Ernter: Drohnen, die fliegen und dich überfliegen, und vierbeinige Wächter, beide mit Sichtkegel
- Schleichen: Ducken, Büsche, Deckung, Lärm, Entdeckungsanzeige
- Andere Läufer, per Zufall freundlich („Don't shoot!“) oder feindlich („Stirb!“), mit Sprachausgabe
- Vier Waffen, Werkbank-Upgrades, Tauschhändler und Notluken-Schlüssel
- Sprinten mit Ausdauer, fünf Heilungen pro Raid, Läuferstufe pro Kapitel
- Flexible Ausgänge: Aufzug A immer offen, B mit Zeitsperre, C mit Strom, Notluke mit Schlüssel
- Story mit sechs Kapiteln (siehe [docs/geschichte.md](docs/geschichte.md)), Raid-Protokoll, Intro und Menümusik

## Steuerung

| | Controller | Touch | PC |
|---|---|---|---|
| Laufen | linker Stick | links ziehen | WASD |
| Umsehen und Zielen | rechter Stick | rechts ziehen | Maus |
| Schießen | RT | automatisch auf erfasste Ziele, oder tippen bzw. halten | Linksklick |
| Über die Schulter zielen | LT | – | Rechtsklick |
| Ziel markieren und beschreiben | LT + RB | – | F / Mausrad-Klick |
| Sprinten | L3 | Stick ganz durchdrücken | Shift |
| Ducken | R3 / ↓ | ⤓ | C |
| Heilen | B | ✚ | H |
| Nachladen / Waffe wechseln | X / Y | ⇄ | R / 1, 2 |
| Pause / Menü wechseln | Start / LB, RB | – | P |

## Dateien

| Datei | Inhalt |
|---|---|
| `index.html` | das komplette Spiel |
| `nebelwand.webp` | Studio-Logo fürs Intro |
| `docs/geschichte.md` | die Story-Kapitel |
| `CHANGELOG.md` | Versionsverlauf |
| `godot/` | Godot-Fassung (App) |

## Versionierung

Jede Weiterentwicklung erhöht die Versionsnummer um 0,00001.
