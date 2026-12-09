# Schrottläufer – Godot-Fassung

Das komplette Spiel aus `index.html`, umgebaut als Projekt für die **Godot Engine 4.7**.
Version **0.90012** · ein Spiel von **Nebelwand**

## Spielen am PC

1. Godot 4.7 herunterladen: https://godotengine.org/download (die normale Version, nicht „.NET“).
2. Godot starten → **Importieren** → in diesem Ordner die Datei `project.godot` auswählen → **Importieren und bearbeiten**.
3. Oben rechts auf ▶ klicken (oder **F5**). Das Spiel startet mit dem Intro.

Beim ersten Öffnen braucht Godot ein paar Sekunden, um Bilder und Töne einzulesen.

## Als Android-App für den Play Store

Einmalig einrichten:

1. In Godot: **Editor → Export-Vorlagen verwalten → Herunterladen und installieren**.
2. **Editor → Editoreinstellungen → Export → Android**:
   - *Java SDK Path*: `C:\Program Files\Android\Android Studio\jbr`
   - *Android SDK Path*: `C:\Users\<Dein Name>\AppData\Local\Android\Sdk`
   (beides ist durch Android Studio schon auf deinem PC)
3. **Projekt → Android-Build-Vorlage installieren**.

Exportieren:

1. **Projekt → Exportieren → Android**.
2. Unter *Package → Unique Name* den Paketnamen eintragen, den deine App in der Play Console schon hat
   (steht in Android Studio in `app/build.gradle` bei `applicationId`). Voreingestellt ist `de.nebelwand.schrottlaeufer`.
3. Unter *Keystore → Release* deinen Upload-Schlüssel eintragen (denselben wie bei Android Studio).
4. *Version → Code* muss höher sein als bei der letzten hochgeladenen Version (voreingestellt: 90007).
5. **Projekt exportieren** → es entsteht `Schrottlaeufer.aab` → in der Play Console hochladen.

Zum Testen auf dem Handy: Handy per USB verbinden (USB-Debugging an), dann oben rechts auf das Android-Symbol klicken.

## Was drin ist

Alles aus der Web-Fassung 0.90006:

- Intro mit Nebelwand-Logo, Erzählzeilen, Drohnen, Lichtschacht und Titel
- Basis mit Raid-Auswahl, Werkstatt (Werkbank, Waffen, Händler, Notluken-Schlüssel), Story, Raid-Protokoll und Einstellungen
- Sechs Gebiete mit eigener Tageszeit, Nebel und Himmel
- Ernter (Drohnen und Wächter) mit Sichtkegel, Schleichen, Büsche, Lärm, Verstärkung
- Andere Läufer, freundlich oder feindlich, mit Sprachausgabe
- Vier Waffen, Zielen über die Schulter, Zielhilfe, Auto-Feuer für Touch, Zielfernrohr
- Ausgänge A, B (Zeitsperre), C (Strom vom Generator) und Notluke
- Treffer-Richtung, Schützen-Markierung, Treffermarker, Minikarte
- Steuerung mit Controller, Touch und Tastatur/Maus, Vibration
- Spielstand wird automatisch gespeichert

Neu in Godot:

- Echte Häuser statt Kästen: Gebäude aus dem Kenney City Builder Starter Kit mit Fenstern, Türen, Balkonen und Dachaufbauten; jeder Gebäudeblock ist aus mehreren Häusern zusammengesetzt, Fensterseiten zeigen nach außen, verfallen und dreckig mit Regenschlieren, Brandspuren und Schutt
- Echtes Gelände mit Terrain3D: sanfte Wellen im Spielfeld, Hügel und Berge rund um jedes Gebiet (je Gebiet eigene Form und Farben), Fels an steilen Hängen, Bäume und Felsen auf den Hügeln, der Zaun folgt dem Boden
- Echte Menschen statt Klötzchen-Figuren: Spielfigur und andere Läufer aus den Quaternius-Paketen (Universal Base Characters, Universal Animation Library) mit Kleidung, Helm, Rucksack und Animationen fürs Stehen, Gehen, Laufen, Sprinten, Ducken, Zielen, Nachladen, Treffer und Sturz
- Grafik im Stil von Aethervale: gemalte Zwei-Ton-Schattierung mit Lichtkante, Verlaufs-Himmel (in der Sendeanlage mit Sternen), Licht aus dem Himmel, kräftigere Farben, Dunst in der Ferne, Vignette und feine Konturen an Figuren und Erntern

- Echte App statt Webseite: läuft ohne Internet, schneller auf dem Handy
- Android-Zurück-Taste: im Raid Pause, im Menü schließen
- Wenn das Handy in den Hintergrund geht, pausiert der Raid automatisch
- Handy-Vibration bei Treffern und Explosionen (wenn kein Controller verbunden ist)

## Ordner

| Ordner/Datei | Inhalt |
|---|---|
| `project.godot` | Projekteinstellungen |
| `scenes/main.tscn` | Startszene |
| `scripts/data.gd` | Spieldaten (Waffen, Gebiete, Story) und Spielstand |
| `scripts/sfx.gd` | Töne, Musik, Sprachausgabe, Vibration |
| `scripts/ui.gd` | Aussehen der Menüs |
| `scripts/intro.gd` | Intro |
| `scripts/hub.gd` | Basis-Menü |
| `scripts/main.gd` | verbindet alles, Story-, Pause- und Ergebnisfenster |
| `scripts/raid.gd` | der Raid: Welt, Ernter, Läufer, Waffen |
| `scripts/runner.gd` | animierte Menschen-Figur (Kleidung, Ausrüstung, Animationen) |
| `scripts/raid_hud.gd` | Anzeigen im Raid |
| `shaders/` | Toon-Look, Kontur, Himmel, Vignette (aus Aethervale übernommen) |
| `assets/characters/` | Figuren, Kleidungsmaske und Animationen von Quaternius (CC0) |
| `assets/buildings/` | Häuser von Kenney (City Builder Starter Kit, CC0) |
| `addons/terrain_3d/` | Terrain3D 1.1.0 (Gelände-Erweiterung, MIT-Lizenz) |
| `assets/` | Schriften, Texturen, Logo, Töne und Musik |
| `tests/` | automatische Tests (werden nicht mit exportiert) |

Die Töne und die Menümusik sind aus den Klangformeln der Web-Fassung erzeugt, die Texturen aus deren Zeichenroutinen.
Gelände: Terrain3D von Cory Petkovsek und Roope Palmroos (MIT-Lizenz, siehe `addons/terrain_3d/LICENSE.txt`).
Häuser: Kenney, Starter Kit City Builder (Modelle CC0, Kit MIT-Lizenz, kenney.nl, siehe `assets/buildings/LIZENZ_Kenney.md`).
Figuren und Animationen: Quaternius, Universal Base Characters und Universal Animation Library (CC0, quaternius.com).
Schriften: Inter, Barlow Condensed, Big Shoulders Stencil, Chakra Petch (SIL Open Font License, siehe `assets/fonts/OFL.txt`).

Der Spielstand der Web-Fassung (Browser) wird nicht übernommen; die App beginnt mit einem neuen Spielstand.
