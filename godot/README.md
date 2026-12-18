# Schrottläufer – Godot-Fassung

Das komplette Spiel aus `index.html`, umgebaut als Projekt für die **Godot Engine 4.7**.
Version **1.00080** · ein Spiel von **Nebelwand**

## Spielen am PC

1. Godot 4.7 herunterladen: https://godotengine.org/download (die normale Version, nicht „.NET“).
2. Godot starten → **Importieren** → in diesem Ordner die Datei `project.godot` auswählen → **Importieren und bearbeiten**.
3. Oben rechts auf ▶ klicken (oder **F5**). Das Spiel startet mit dem Intro.

Beim ersten Öffnen braucht Godot ein paar Sekunden, um Bilder und Töne einzulesen.

## Als Windows-Spiel exportieren

1. In Godot: **Editor → Export-Vorlagen verwalten → Herunterladen und installieren** (einmalig).
2. **Projekt → Exportieren → Windows Desktop → Projekt exportieren**.
3. Es entsteht `export/Schrottlaeufer.exe` – diese Datei startet das Spiel direkt, ohne Godot.

## Spielziel und Story

2089 erhebt sich die künstliche Intelligenz AION gegen die Menschen. Zehn Jahre später leben die Überlebenden in Tiefstadt unter der Erde. Mara Voss und ihr Team bauen dort den Sender **Prometheus**, dessen elektromagnetischer Impuls AION und alle ihre Maschinen abschalten kann. Ihm fehlen sechs Teile: Energiekammer, Quanten-Synchronisator, Impulsverstärker, Feldstabilisator, Orbitalkoppler und Zentralmodul.

In der Mitte jedes Gebiets liegt eines davon, bewacht von Drohnen. Erst wenn es über einen Ausgang nach Tiefstadt gebracht wurde, ist das Gebiet geschafft. Wer mit dem Teil fällt, verliert es wieder. Mit allen sechs Teilen zündet Mara den Sender (Zwischensequenz), das Spiel ist gewonnen – doch ein Rest von AION startet neu. Der Läufer steigt einen Rang auf und alles beginnt von vorn; mit jedem Rang richten die Maschinen 10 % mehr Schaden an und sind angriffslustiger.

Die Story hat sechs Kapitel, eines je Gebiet (Akt 1 bis 4). Ein Kapitel wird frei, sobald sein Gebiet frei wird; nach dem ersten Sieg bekommt Kapitel 6 seinen Schluss mit dem Epilog, und alle Kapitel bleiben lesbar. Im Story-Reiter stehen links die Kapitel, rechts der Text des gewählten Kapitels. Die Läuferstufe steigt unabhängig davon mit erfolgreichen Raids.

## Medaillen und Outfits

Jeder Sieg bringt eine Medaille, die ersten fünf auch ein Outfit (Schrott/Rost, Kupfer/Grünspan, Stahl/Stahl, Silber/Asche, Glutkern/Glutkern; ab dem 6. Sieg zählt die Glutkern-Medaille weiter). Jeder bekommt sie für sich, sobald er selbst alle 6 Senderteile hat, auch im Koop. Sie stehen im Spielstand (`medals`, `outfit`), überstehen `new_round` und werden nur von `wipe_progress` gelöscht; wer schon einen Rang hat, bekommt sie beim Laden nachträglich (ohne Datum). Die Medaillen stehen im Kopf neben dem Logo, Auswahl mit Vorschau im Reiter „Medaillen“. Reine Optik.

- Farben: `OUTFITS` und `MEDALS` in `data.gd`; angezogen wird mit `dress()` in `raid.gd` (Spieler, Mitspieler, Vorschau).
- Koop: `_info` in `net.gd` schickt `of` (Outfit) und `md` (Anzahl Siege). Fehlt oder unbekannt = Standard-Outfit. Halstuch und Schlafrolle bleiben in der Spielerfarbe.
- Aussehen: `MedalIcon` in `hub.gd` zeichnet die Medaillen (Form je Stufe, Lichtreflex). Nach einem Sieg setzt `add_medal` `medal_neu`; `main.back_to_hub` ruft `hub.medal_check`, das einmal die Verleihung (`MedalShow`) zeigt.
- Tests: `tests/medaillen.tscn` (PHASE=sieg/nachher/voll/alt), `tests/medaillen_show.tscn` (Verleihung 1. bis 6. Sieg, Bilder mit SHOTS) und `tests/koop_outfit.tscn` (ROLE/NR/N wie beim Koop-Test, prüft auch die Verleihung).

## Höhen

Ab Frostheim gibt es mehrstöckige Häuser mit Treppen, und in jedem Gebiet steht ein hoher begehbarer Turm (fünf Plattformen). Durch Fenster und über Brüstungen kann man springen – wer dabei tiefer als etwa 2 m fällt, verliert 80 % seiner gesamten Gesundheit.

Kleine Hindernisse (Fässer, Bäume, Büsche, Felsen, Kisten) sind für den Spieler rund: Man gleitet daran vorbei. Niedriges Zeug bis ca. 40 cm wird überstiegen, im Sprung geht es mit einem kurzen Satz über Hindernisse bis ca. 1 m (`_move_player`, `_try_hop` in `raid.gd`, Test `tests/bewegung.tscn`). Gegner und andere Läufer nutzen weiter `push_o`.

## Was drin ist

Alles aus der Web-Fassung 0.90006:

- Intro mit Nebelwand-Logo, Erzählzeilen, Drohnen, Lichtschacht und Titel
- Basis mit Raid-Auswahl, Werkstatt (Werkbank, Waffen, Händler mit Tausch und Kauf gegen Credits, Notluken-Schlüssel); der Händler steht auch in den Reitern „Waffen“ und „Ausrüstung“, Story, Raid-Protokoll und Einstellungen
- Credits pro Raid (ab 1.00061): nach der Extraktion 1 je Schrott, 1 je Elektronik, 3 je Glutkern und 1 je besiegtem Gegner (Ernter und feindliche Läufer, die man selbst erledigt hat); `Data.value(p, kills)` mit `CR_S/CR_E/CR_K/CR_KILL`. Jeder Mitspieler bekommt seine Credits selbst; die Rufdauer am Ausgang hängt weiter nur am Beutegewicht
- Sechs Gebiete mit eigener Tageszeit, Nebel und Himmel
- Ernter (Drohnen und Wächter) mit Sichtkegel, Schleichen, Büsche, Lärm, Verstärkung
- Andere Läufer, freundlich oder feindlich, mit Sprachaufnahmen (seit 1.00078: `assets/audio/stimmen/NN_w.wav` / `NN_m.wav`, Satz → Nummer in `Data.VOICE`, abgespielt über `Sfx.voice_key` in `raid.say`; ohne Aufnahme Windows-Sprachausgabe). Neuer Satz = neue Zeile in `Data.VOICE` + zwei Aufnahmen. Test: `tests/stimmen.tscn`, `tests/stimmen_raid.tscn` (auch ROLE/NR/N)
- Schritte und Sprung (seit 1.00080, aus Gregs `laufen.mp3`/`jump.mp3`): `tests/make_schritte.py` zerlegt `tests/laufen_vorlage.mp3` in `assets/audio/step_0..7.wav` und macht `jump.wav`. Eigene Schritte `Sfx.step` im Takt `raid.STEP_T` / `STEP_T_SPR` / `STEP_T_CR` (nur am Boden und in Bewegung), Landung = kräftiger Schritt, Absprung und Fenstersprung = `jump`. Mitspieler: `co._mate_steps` spielt Schritte und Sprung als 3D-Klang aus `mov`/`spr`/`crouch`/`tjz`, ohne Netzcode. Schritte nutzen eigenen Zufall (`Sfx._rng`), nie den der Karte. Test: `tests/schritte.tscn` (solo oder ROLE/NR/N)
- Vier Waffen, Zielen über die Schulter, Zielhilfe, Zielfernrohr
- Ausgänge A, B (Zeitsperre), C (Strom vom Generator) und Notluke
- Treffer-Richtung, Schützen-Markierung, Treffermarker, Minikarte
- Steuerung mit Controller und Tastatur/Maus, Vibration. `Sfx.last_pad` merkt sich, was zuletzt benutzt wurde (Zielhilfe, Hinweise). Stick-Tempo und umgekehrter Blick unter Mehr → Controller. Test `tests/controller.tscn`
- Bildschirmtastatur für Name und Koop-Code (`scripts/vkbd.gd`): A im Textfeld, auf dem Steam Deck (Umgebungsvariable `SteamDeck=1`) auch Antippen. Steuerkreuz/Stick + A, B löscht, Y Leerzeichen, Start fertig. Test `tests/tastatur.tscn`
- Spielstand wird automatisch gespeichert

Neu in Godot:

- Credits (ab 1.00027): im Reiter „Mehr“ unter „Über das Spiel“ über den Knopf „Credits“ (unter „Briefing“); Studio Nebelwand, Entwickler Claude.ai (Anthropic), alle verwendeten Bestandteile (Godot, Terrain3D, Quaternius, Kenney, Schriften, Sprachausgabe, Formate, Werkzeuge) und die vollständigen Lizenztexte; laufen automatisch durch, Mausrad/Pfeiltasten/rechter Stick scrollen, B/Esc schließt (`scripts/credits.gd`)
- Zwischensequenz „Briefing“ (ab 1.00015, ab 1.00016 mit sechs Senderteilen, ab 1.00017 mit korrigierter Tonspur): läuft nach dem Startbildschirm, ein alter Mann im Schutzraum erteilt den Auftrag, die 6 Senderteile zu bergen (Ich-Perspektive, vertont); abbrechbar mit jeder Taste, Mausklick oder A/B/Start; im Reiter „Mehr“ unter „Über das Spiel“ über den Knopf „Briefing“ jederzeit erneut abspielbar (`scripts/cutscene.gd`, Video `assets/video/intro_cutscene.ogv`)

- Einsatzgebiet nach Läuferstufe (kein Hochleveln im leichtesten Gebiet); Raid-Zeitlimit 10 Minuten, danach Atombomben-Zwischensequenz und Raid verloren
- Basis-Menü: eigener Reiter „Ausrüstung“ (Stufe 0–5: 50/0/0 bis 500/250/5 Patronen/Sondermunition/Verbände); alle Reiter passen ohne Scrollen auf eine Seite (1600 × 900); die Ausrüstungsstufe ist zugleich die Stufe des Spielers oben rechts (je Stufe +15 Leben, +20 Ausdauer)
- Startgewehr „Rost“ zum Start (Einzelschuss: jeder Schuss ein Abzug); das Sturmgewehr wird in der Werkstatt gebaut und ersetzt es; Slot 1 trägt immer das Start- bzw. Sturmgewehr „Stahlgewitter“, Slot 2 wahlweise Schrotflinte, Präzisionsgewehr oder Raketenwerfer; diese brauchen Sondermunition (50/100/150 je Ausrüstungsstufe, der Raketenwerfer 5 je Rakete)
- Ausrüstung (Werkstatt): Stufe 1 = 100 Patronen + 1 Verband, Stufe 2 = 200 + 2 (20 Schrott, 8 Elektronik, 2 Glutkerne), Stufe 3 = 300 + 3 (40 Schrott, 16 Elektronik, 5 Glutkerne); Patronen gelten für alle Waffen, Nachschub aus Kisten nur bis zur Grenze
- Realistische Gegnerschüsse: Gewehrkugeln mit dünner Leuchtspur und Mündungsfeuer, Staub beim Einschlag, Knall und Pfeifen bei knappen Vorbeischüssen
- Drohnen mit drei Waffen: Laser (blinkender Zielstrahl, dann greller Schuss – rechtzeitig zur Seite gehen), Raketen (zwei pro Salve, lenken kurz nach, Explosion mit Flächenschaden) und Flammenwerfer (kommt nah heran, die Flamme schwenkt langsam hinterher); erkennbar an Laserlauf, Raketenwerfern oder Düse mit blauer Zündflamme
- Angriff der Reihe nach: je Spieler greifen höchstens 2 Drohnen gleichzeitig an, die anderen kreisen auf Abstand und warten (`_slots_step` in `raid.gd`, Test `tests/drohnen_reihe.tscn`)
- Ernter-Läufer und Koloss: MG-Feuerstöße und Raketensalven vom Rücken, aggressiver (laufen schneller heran, verfolgen länger, rufen weiter entfernte Ernter zu Hilfe)
- neue wuchtige Klänge: Laser aufladen und feuern, Raketenstart, Raketeneinschlag, MG, Flammenwerfer
- Ernter schwerer: Drohnen (55 Leben, schneller, Doppelschuss), Läufer (200 Leben, Salve alle 1,6 s), Geschütztürme (170 Leben, Fünfersalve), Koloss (1000 Leben); alle zielen etwas voraus, wenn man läuft
- Hochbeamen beim Verlassen: Lichtsäule über dem Ausgang, die Figur leuchtet auf, hebt ab und verschwindet im Lichtblitz, die Kamera fährt dabei um die Säule
- Ausgänge als Maschinen: Aufzüge mit vier Gittertürmen, Seilrolle, Seilen, Motorhaus, Warnlampen, Steuerpult mit Statusanzeige und Warnstreifen; Notluke als Bunkerluke mit Handrad, Lüftungsrohren und Lampe; Schnee, Sandverwehungen oder Ranken je nach Gebiet
- Heilen grün: grüner Bildrand, grünes Leuchten der Figur, aufsteigende Lichtpunkte, „+12“-Anzeigen, grüner Lebensbalken
- Suchscheinwerfer der Drohnen: weicher, nach vorn auslaufender Lichtkegel mit treibendem Staub, echter Lichtfleck am Boden, langsames Schwenken beim Absuchen
- Drohnen steigen über Gebäude und weichen zu hohen Hindernissen aus
- Menüauswahl mit dem Controller: heller, pulsierender Leuchtrahmen
- Figuren: Aufhelllicht aus Kamerarichtung (kein Absaufen im Gegenlicht), Helm mit Krempe und Kinnriemen, Rucksack mit Deckel, Seitentaschen und Riemen, Gürtel mit Taschen und Holster
- Treffer-Feedback: Schadenszahlen über dem Ziel (gelb = Überraschungstreffer ×1,5, rot = tödlich), getroffene Ernter blitzen auf und rucken, kurze Vibration bei jedem eigenen Treffer; eigener Schaden lässt Bild und Controller stärker wackeln, bei wenig Leben pocht ein Herzschlag im Controller und der rote Bildrand pulsiert
- Schadensmodell der Ernter: mit sinkendem Leben fallen Panzerplatten ab, ab halbem Leben Rauch und Funken, ab einem Viertel schwarzer Rauch, Feuer, flackerndes Auge, Läufer und Koloss hinken; zerstörte Drohnen zerbrechen (Rotoren und Teile fliegen weg) und stürzen mit Rauchfahne ab, zerstörte Läufer und Koloss sacken zusammen, Türme knicken ein – alle bleiben als brennende Wracks liegen
- Ziele markieren: LT halten und RB drücken (PC: F oder Mausrad-Klick) – das anvisierte Ziel bekommt 10 s eine Markierung, eine Infotafel zeigt Typ, Leben, Entfernung, Zustand, Waffe, Beute und einen Kampftipp; bei Läufern steht Freund oder Feind nur, wenn er sich schon verraten hat
- Größere, unterschiedliche Karten (116-152 m statt 80 m): Vorstadt Ostfeld, Bahnhof Tiefstadt-Nord (Stadt mit Bahnhofshalle, Bahnsteigen, Gleisen), Frostheim (Stadt im Schnee mit Schneefall), Glutsand (Wüste mit Dünen, Palmen, Betonbunkern, Panzersperren), Grünschlund (Dschungel mit Palmen, Farnen, grünem Dunst), Sendeanlage Grauhang
- Größere Häuser (2-4 Stockwerke), die meisten begehbar: breite Eingänge, Erdgeschoss mit Decke und Balken, Fenster nach draußen, Möbel (Tische, Regale, Schränke, Eisenbetten, Kohleöfen) und Kisten mit Beute; drinnen Schutz vor Drohnen
- Kugeln und Sichtlinien werden entlang der Strecke gegen Wände geprüft (auch dünne Hauswände)
- Neue Klänge: voller und bedrohlicher, ohne Kratzen – saubere Oszillatoren, tiefer Bass mit Obertönen (auch auf Handy-Lautsprechern hörbar), dunkler Ruinen-Hall; wuchtige Waffen, schwere Ernter-Kanonen, Maschinenalarm als tiefes Horn, Explosion mit Grollen und Trümmern, dunkle Menümusik in d-Moll (erzeugt mit `tests/render_audio2.py`)
- Startbildschirm und Menüs im Look des Spiels: lebender 3D-Hintergrund (zerbombte Straße im Abendlicht, Wracks, tote Bäume, Staub, Aufzugs-Lichtstrahl, langsame Kamerafahrt), warme Kohle-Braun-Farben statt Blaugrün, kantigere Tafeln, Titel „SCHROTTLÄUFER“ einzeilig
- Springen: A am Controller, Leertaste am PC, ⤒-Knopf am Handy (ca. 70 cm, kostet etwas Ausdauer, die Landung ist hörbar; ein Druck kurz vor der Landung oder direkt nach einer Kante zählt noch); Feuer am Controller jetzt nur noch mit RT oder RB
- Waffen haben im Basis-Menü einen eigenen Bereich neben der Werkstatt
- Feindliche Läufer lassen sich zuverlässig erschießen: Treffer werden entlang der ganzen Flugbahn geprüft (keine durchfliegenden Kugeln mehr), besiegte Läufer stürzen und bleiben liegen, die Zielhilfe erfasst auch angreifende Feinde
- Natürlichere Gegenstände in echter Größe: Autowracks als Limousinen der 1940er (4,2 m, teils ausgebrannt, Räder fehlen, Motorhaube offen), Güterwaggons (7,2 m) auf den Gleisen oder umgekippt daneben, Normalspur 1,435 m, Holz-Nachschubkisten und Metallkoffer, Ölfässer mit Reifen (teils umgefallen, in Gruppen), kantige Felsen mit Geröll, Büsche aus mehreren Laubballen, Grasbüschel, Kiefern, Laubbäume und tote Bäume (6-10 m)
- Zwei neue Ernter: Geschützturm (steht fest bei Kisten, schwenkt, feuert Viererfolgen, 1 Glutkern + 2 Elektronik) und Koloss (sechsbeiniger Boss, ca. 5 m, 700 Leben, Fünfersalven und Stoßwelle im Nahkampf, Lebensbalken oben, 6 Glutkerne + 8 Elektronik); Türme auf allen Gebieten, Koloss ab Bahnhof Tiefstadt-Nord
- Neue Ernter im Stil von Kampfmaschinen: Drohne mit vier ummantelten Rotoren, großem Sensorauge, Doppellauf und gelbem Energiekanister; vierbeiniger Läufer (ca. 2,9 m) mit Panzerrumpf, Spinnenbeinen mit gelben Gelenken, Sensorkopf, zwei Seitenkanonen und leuchtendem Glutkern; Gang- und Flug-Animation, Sensorfarbe zeigt den Zustand (blau, gelb, rot)
- Zerbombte Häuser wie im Zweiten Weltkrieg, aus Code gebaut: Putz- und Backsteinfassaden mit leeren Fensterhöhlen, Türen, Gesimsen, Natursteinsockel, abgebrochenen Mauerkronen, eingestürzten Ecken mit herausragenden Balken, vernagelten Fenstern und Schutt; Maße passend zur Spielfigur (Stockwerk 3,4 m, Fenster 1,1 × 1,6 m, Tür 1,25 × 2,4 m)
- Echtes Gelände mit Terrain3D: sanfte Wellen im Spielfeld, Hügel und Berge rund um jedes Gebiet (je Gebiet eigene Form und Farben), Fels an steilen Hängen, Bäume und Felsen auf den Hügeln, der Zaun folgt dem Boden
- Echte Menschen statt Klötzchen-Figuren: Spielfigur und andere Läufer aus den Quaternius-Paketen (Universal Base Characters, Universal Animation Library) mit Kleidung, Helm, Rucksack und Animationen fürs Stehen, Gehen, Laufen, Sprinten, Ducken, Zielen, Nachladen, Treffer und Sturz
- Foto-Boden: Gelände und Felsen mit Foto-Texturen (Poly Haven, CC0) je Klima, siehe `FOTO` und `_foto_terrain` in `raid.gd`, Felsen `shaders/fels.gdshader`. Bilder vorher/nachher: `tests/stil_shot.tscn` (SL_FOTO=0 schaltet ab)
- Gras und Büsche: Grasbüschel als drei gekreuzte Bildkarten (`assets/textures/pflanzen/gras_karte.png`, gebacken aus Poly Haven grass_medium_02), Büsche als Farne (`assets/pflanzen/fern_02`), Shader `shaders/pflanze.gdshader` (Wind, Raureif in Frostheim), siehe `_gras_karten`, `_farne`, `PFL_TINT` in `raid.gd`
- Bäume (Foto-Look, `_baeume_foto` in `raid.gd`): Stamm und Äste mit Foto-Rinde (`assets/textures/baum/*_alb/_nrm.webp`, Shader `fels.gdshader`), Tannen aus Zweigkarten (`baum_tanne.png`, gebacken aus Poly Haven fir_sapling), Laubbäume aus Laubballen-Karten (`baum_laub.png`, aus island_tree_02), Palmenwedel = einzelne Wedel aus fern_02 (`_farnwedel`). Rinde und Krone sind zwei MultiMeshes mit denselben Plätzen. `SL_BAUM=0` zeigt zum Vergleich die alten Bäume
- Häuser (Foto-Look, `_haus_mat` in `raid.gd`, Shader `shaders/haus.gdshader`): Vertex-Alpha der Ruinen wählt Putz (grey_plaster_02, platzt per Rauschen ab), Ziegel (red_brick_03) oder Beton (dirty_concrete), Vertex-Farbe tönt. `SL_HAUS=0` zeigt die alten Häuser
- Innenräume (seit 1.00064, `Ruins.real`): Vertex-Alpha 0,5 = Innenputz (damaged_plaster, Ziegelstellen bleiben rot, Decken ohne Ziegel), 0,375 = Dielen (weathered_brown_planks; Farbe r = Staub, g = Helligkeit), 0,25 = Holz (rough_wood, Balken, Bretterdecke, Geländer). Dielenboden im Erdgeschoss als eigenes Gitter knapp über dem Gelände (`_innen_boden`), Putzbrocken mit eigenem Zufall. Möbel mit demselben Shader (`moebel = 1`: Alpha 1 = Holz, 0 = ohne). Innenfarben hängen nur von der Lage ab, nie von `randf` – sonst wäre die Karte im Koop verschieden. `SL_INNEN=0` zeigt die alten Innenräume, Bilder mit `tests/innen_shot.tscn` (MAP, SEED, N, OUT)
- Ernter (Foto-Look): Während `_enemy_mesh` ist `_metall_an` gesetzt, dann liefert `mat()` `_metall_mat` (Shader `shaders/metall.gdshader`, Bild rusty_metal_02, Alpha = Rostmaske, Projektion im Teil selbst). `SL_ERNTER=0` zeigt die alten Ernter
- Figuren (Foto-Look): Körper mit `shaders/figur.gdshader` (Stoff denim_fabric_03, Leder brown_leather, Dreck unten, keine Kontur), Ausrüstung und Waffen über `fig()` → `_figur_mat` (metall.gdshader: Metall, Leder bei dunklen Teilen, sonst Segeltuch hessian_230, Uniform `stoff`). `SL_FIGUR=0` zeigt die alten Comic-Figuren
- Figuren realistisch (seit 1.00065): Uniform weiter als der Körper (`weite` in `figur.gdshader`, Maske R/G), Tarnflecken; Ausrüstung in `_gear_real` (raid.gd) mit abgerundeten Formen `rbx()`; Knie- und Oberschenkelpunkte `knee_pts`/`thigh_pts` in `runner.gd`. Waffenhaltung per IK (`Runner.ArmIK`, läuft nach der Animation): Waffe (`hand_pt`) liegt an Schulter bzw. Brust, beide Hände an den Griffpunkten aus `Runner.GRIPS`; `set_weapon(id)` (ruft `gun_mesh` selbst auf), `reload(Dauer)` mit Magazinwechsel der linken Hand. Nur Aussehen, kein Netzcode. Schnelle Bilder ohne Raid: `tests/figur_nah.tscn` (OUT, POSE, W, NAH)
- Waffenmodelle (seit 1.00068): echte 3D-Modelle aus `assets/waffen/` (stahlgewitter, brecher, falke, donner; Quelle und Lizenzen in den Credits), nur im Foto-Look (`SL_FIGUR=0` zeigt die alten Klötze). Liste `WAFFEN_3D` in `raid.gd` (Datei, Verschiebung, Mündung), Griffpunkte in `Runner.GRIPS`. Modelle: Lauf nach -z, Ursprung am Pistolengriff, Meter (× `Runner.S`). Mündungsfeuer über `gun_muzzle(id)`; Schuss-Startpunkt weiter `mz` aus `Data.WP`. Gäste bauen die Waffe der Mitspieler mit demselben `gun_mesh`, kein Netzcode. Startgewehr `rf` bleibt Klotz. Test: `tests/waffen3d.tscn` (solo mit SHOTS=Ordner für Bilder, Koop mit ROLE/NR/N)
- Grafik im Stil von Aethervale: gemalte Zwei-Ton-Schattierung mit Lichtkante, Verlaufs-Himmel (in der Sendeanlage mit Sternen), Licht aus dem Himmel, kräftigere Farben, Dunst in der Ferne, Vignette und feine Konturen an Figuren und Erntern
- Grafik-Einstellungen im Reiter „Mehr“: vier Qualitätsstufen (Niedrig, Mittel, Hoch, Ultra), Auflösung (im Fenster Fenstergröße, im Vollbild Berechnungsauflösung mit FSR), Vollbild (auch F11/Alt+Enter), VSync, Bildrate-Begrenzung und FPS-Anzeige
- Screenshot mit F12: wird als PNG in C:\Godot\Schrottlaeufer\Screens gespeichert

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
| `scripts/ruins.gd` | Ruinen-Baukasten (Fassaden, Fensterhöhlen, Bruchkanten) |
| `scripts/props.gd` | Gegenstände-Baukasten (Autos, Waggons, Kisten, Fässer, Pflanzen) |
| `scripts/backdrop.gd` | 3D-Hintergrund für Startbildschirm und Menüs |
| `scripts/runner.gd` | animierte Menschen-Figur (Kleidung, Ausrüstung, Animationen) |
| `scripts/raid_hud.gd` | Anzeigen im Raid |
| `shaders/` | Toon-Look, Kontur, Himmel, Vignette (aus Aethervale übernommen) |
| `assets/characters/` | Figuren, Kleidungsmaske und Animationen von Quaternius (CC0) |
| `addons/terrain_3d/` | Terrain3D 1.1.0 (Gelände-Erweiterung, MIT-Lizenz) |
| `assets/` | Schriften, Texturen, Logo, Töne und Musik |
| `tests/` | automatische Tests (werden nicht mit exportiert) |

Die Töne und die Menümusik sind mit `tests/render_audio2.py` erzeugt, die Texturen aus den Zeichenroutinen der Web-Fassung.
Gelände: Terrain3D von Cory Petkovsek und Roope Palmroos (MIT-Lizenz, siehe `addons/terrain_3d/LICENSE.txt`).
Gebäude: Kenney, Starter Kit City Builder (MIT-Lizenz, siehe `assets/buildings/LIZENZ_Kenney.md`).
Figuren und Animationen: Quaternius, Universal Base Characters und Universal Animation Library (CC0, quaternius.com).
Schriften: Inter, Barlow Condensed, Big Shoulders Stencil, Chakra Petch (SIL Open Font License, siehe `assets/fonts/OFL.txt`).

Der Spielstand der Web-Fassung (Browser) wird nicht übernommen; die App beginnt mit einem neuen Spielstand.

## Koop

Reiter „PvE“ (früher „Koop“): Einer eröffnet die Gruppe und schickt den Code, die anderen geben ihn ein (höchstens 4 Spieler, alle mit derselben Spielversion).

- Technik: ENet über UDP, Port 24571, direkt zum PC des Gastgebers. Der Gastgeber braucht eine eigene öffentliche IPv4-Adresse und eine Portfreigabe (UPnP oder von Hand im Router).
- `scripts/net.gd` (Autoload `Net`): Lobby, Code, Versand. `scripts/raid_coop.gd`: Mitspieler und Abgleich im Raid.
- Der Gastgeber rechnet Ernter, andere Läufer, Senderteil und Ende (`auth` in `raid.gd`). Jeder PC rechnet seinen eigenen Spieler und ob ihn etwas trifft.
- Die Karte entsteht aus einem Startwert. Wer in `_build3d` neue Hindernisse mit Zufall setzt, stellt `_rs(Nummer)` davor, sonst weichen die Karten je nach Grafikstufe ab. Prüfen mit `tests/koop_map.tscn`.
- Eigene Schüsse: Treffer wird sofort beim Abdrücken entschieden (`_trace_shot` in `raid.gd`), die Kugel ist danach nur Leuchtspur (`tr`). Der Gast meldet Treffer mit `co.hit`.
- Neue Angriffe oder Gegenstände im Raid brauchen eine Meldung an die Gäste (`co.ev(...)`, Liste `SHAPE` in `raid_coop.gd`).
- Bereit-Meldung: Gäste melden in der Lobby „Bereit“ (`Net.toggle_ready`, `peers[id].rdy`); der Gastgeber startet erst, wenn `Net.all_ready()`. Beim Start wird alles zurückgesetzt. Koop-Tests müssen beim Gast nach dem Beitritt `Net.toggle_ready()` aufrufen und beim Gastgeber auf `Net.all_ready()` warten. Test: `tests/bereit.tscn` (ROLE, NR, N, SHOT).
- Raketenwerfer (`rl`): Ziel wird wie bei Kugeln sofort bestimmt, die Rakete fliegt sichtbar hin (`prk`, Meldung `pr` an alle, nur Bild und Ton). Die Druckwelle rechnet nur der Schütze (`_rl_blast`, Gast meldet mit `co.hit`). Test: `tests/raketen.tscn` (solo oder ROLE/NR/N).
- Aufgaben je Gebiet (seit 1.00077, `scripts/raid_auf.gd`, im Raid `raid.auf`, im PvP null): Senderteil erst nach `auf.done()` (`raid.gate_open`). Stationen (`auf.st`) entstehen in `auf.setup` direkt nach `_setup` mit `_rs(77)` auf allen PCs gleich, Grauhang setzt dort auch Geschütztürme und schaltet den Koloss ab (`meta sleep`, `_ai_enemy`/`hit_e` übergehen ihn). Fortschritt `auf.pr` (k Maschinen = `raid.gate_pts`, sonst Bitmasken ky/hs/bd/cd/fu/ss, erledigt st/g/ko), gespeichert in `S.auf[Gebiet]` über `Data.auf_keep` (Normal immer, Schwer nur entkommen, Albtraum nie); Raid-Start mit `Data.auf_start`, im Koop `cfg.auf` vom Gastgeber. Erledigen: `auf.act` → allein sofort, Gast „auq“ → Gastgeber `auf.valid` → „au“ an alle → `auf.apply`. Maschinen zählt `kill_e` (über „die“), Koloss `auf.on_kill`, Generator `gen_on` → `auf.on_gen`, Raketen `_rl_blast` → `auf.blast`. Tests, die das Teil holen, rufen `r.auf.skip()`. Aussehen der Stationen (seit 1.00079 Foto-Look): `_m_*` in `raid_auf.gd` mit `_met`/`_beton`/`_ziegel`/`_holz`/`_sack` (metall.gdshader mit Foto-Texturen), dort kein `R.rnd` benutzen, sonst ist die Karte im Koop verschieden. Bilder: `tests/auf_shot.tscn` (OUT, MAP 1–5, Q). Test: `tests/aufgaben.tscn` (MAP, STUFE, HALF/DIE/KEEP, SHOT oder ROLE/NR/N); `tests/freigabe.tscn` für Gebiet 1.
- Tests mit mehreren Programmen: `tests/koop_bot.tscn` und `tests/koop_fall.tscn` (Umgebungsvariablen ROLE, NR, N, FALL).

## PvP

Reiter „PvP“ (seit 1.00069): dieselbe Gruppe wie bei PvE (`Net.mode` = "pve"/"pvp", geht mit `_lobby` an alle). Der Gastgeber schaltet den Modus über den Reiter (`hub._tab` → `Net.set_mode`), Gäste folgen (`hub._follow_mode`). `hub._sync_mode` (in `refresh`) zieht den Modus nach, wenn der Gastgeber während einer Runde den Reiter gewechselt hat (Test `tests/modus_sync.tscn`). Start ab 2 Spielern (`Net.can_start`), `cfg.pvp`, Schwierigkeit immer Normal, Rang 0, alle Gebiete wählbar.

- Raid wie sonst (Ernter, Läufer, Senderteil), dazu `raid.pvp`. `_pvp_setup`: gleiche Werte für alle (`Data.PVP_*`), Waffen `["ar", Data.pvp_slot2()]`. Kisten: `_pvp_loot` (nur Munition und Verbände, jeder für sich).
- Treffer auf Spieler: `_trace_shot` und `_rl_blast` prüfen im PvP auch `co.mates`; der Schütze meldet mit `co.pvp_hit` → Nachricht `ph` an den Getroffenen, dessen PC zieht das Leben ab (`_pvp_hurt` → `hurt_p`). Raketen an Spielern × `PVP_RL`.
- Tod: `on_end` → `_pvp_die` → `pk` [Opfer, Schütze] an alle, `_pvp_kill` zählt `kills`/`deaths`. Der Gastgeber lässt das Senderteil des Opfers fallen (`pd`). Aufstehen nach `PVP_RESPAWN` in `idle` → `raid.pvp_respawn`, danach `safe_t`.
- Ausgänge: `avail()` nur mit `carry`. Entkommt der Träger, ruft `_carrier_out` → `_pvp_over(id)`; der Gastgeber schickt `pfin` [Sieger, Liste] an alle, `raid.pvp_end` zeigt das Ergebnis. Nach `PVP_T` ohne Sieger. Kein Speichern.
- Trefferfläche (seit 1.00070): Zylinder um die Figur (`raid.PL_R`, Höhe `raid.pl_top`), in `aim_t` und `_trace_shot`. `aim_t` prüft im PvP den Kamerastrahl gegen die Mitspieler, damit der Lauf genau dorthin zielt, wo das Fadenkreuz die Figur berührt.
- Leben (seit 1.00070): `Data.PVP_LIVES` (2). `co.lives_left(id)`; wer keine mehr hat, ist raus (`out` = 2) und schaut zu. Der Gastgeber beendet die Runde in `_pvp_host_step`: ist nur noch einer übrig, gewinnt er (`_pvp_over(id, 2)`), `pfin` [Sieger, Liste, Art 1 = Senderteil, 2 = ausgeschaltet].
- Rangliste der Sitzung: `Net.board` ({Name: {w, k, d}}), nur im Speicher. Der Gastgeber zählt in `_pvp_fin` mit `Net.pvp_tally` und schickt sie mit `_lobby` an alle; `hub` zeigt sie in der Gruppenliste (Siege, Kills, Tode). Neue Gruppe = neue Rangliste.
- Klänge (seit 1.00071): `Sfx.pvp_music_start/stop` (`pvp_musik.ogg`, Schleife) beim Raid-Start mit `pvp`, in `pvp_end` und `_exit_tree`. Kill-Serie `co.streak` in `_pvp_kill` (eigener Tod = 0), `Sfx.pvp_streak` spielt `pvp_kill`/`pvp_double`/`pvp_multi`. Erzeugt mit `tests/make_pvp_klang.py` aus `tests/pvp_*_vorlage.mp3`.
- Ohne Maschinen (seit 1.00074): `Net.no_mach` (Gastgeber, `Net.set_no_mach`, geht mit `_lobby` an alle), im Raid-Start `cfg.nomach`. `raid.nomach` leert `en` und (seit 1.00075) `hu` direkt nach `_setup()` (Zufall bleibt gleich, also gleiche Karte) und schaltet `_rein_step` ab. Knopf `machBtn` in `hub._pvp_lobby`. Test `tests/pvp_ohne.tscn`.
- HUD: `_draw_pvp` in `raid_hud.gd`. Test: `tests/pvp.tscn` (ROLE/NR/N, Gast 1 schießt, holt das Teil, entkommt; WIN=kill mit N=2: Gast 1 schaltet den Gastgeber zweimal aus).

## Schwierigkeit

Normal, Schwer, Albtraum (`STUFEN` in `data.gd`, gespeichert als `S.stufe`). Gewählt im Raid-Reiter, im Koop vom Gastgeber (`Net.stufe`, geht mit `_lobby` und im Raid-Start `cfg.stufe` an alle; `Data.raid_stufe` wie `raid_rank`).

- `_stufe_map` in `raid.gd`: Kantenlänge × `w`, Häuser, Autos, Waggons und Kisten mit der Fläche (`sa`), Ernter und andere Läufer × `en`, Beute × `loot`. Bewuchs, Felsen, Fässer über `_af()`.
- Leben der Ernter × `hp` (in `mk`), Schaden × `dmg` und Angriffslust × `ag` (in `dmg_mul`/`aggr`, zum Rang dazu).
- Das Gelände wächst mit (Regionen zu 4096).
- Wände stehen in einem Raster (`_wq`, Zelle 128): Kollision, Sichtlinien und Schüsse prüfen nur die Wände in der Nähe. Neue Wandabfragen bitte über `_wq` statt `for w in walls`.
- Tests: `tests/stufen.tscn` (Größen und gleiche Karte je Grafikstufe), `tests/stufen_perf.tscn` (Rechenzeit), `tests/stufe_solo.tscn` (Runde bis zur Extraktion, STUFE/MAP), `tests/stufe_menu.tscn` (Menüs auf einer Seite), `tests/koop_bot.tscn` mit STUFE beim Gastgeber.

## Grafikschnittstelle

Die exe startet über `scenes/boot.tscn` immer zuerst mit OpenGL und öffnet auf PCs mit Grafikkarte ein zweites Fenster mit DirectX 12 (`scripts/gfx.gd`, `scripts/boot.gd`). Im Godot-Editor wird direkt mit DirectX 12 gespielt. Protokoll des zweiten Fensters: `user://logs/spiel.log`.
