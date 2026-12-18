extends Node
## Spieldaten, Spielstand und Einstellungen (Autoload "Data").

const VERSION := "1.00078"
const SAVE_PATH := "user://schrott1.json"

const MN := {"s": "Schrott", "e": "Elektronik", "k": "Glutkern"}
const MAT := ["s", "e", "k"]
const UPG := [
	{"id": "waffe", "n": "Waffenmodifikation", "d": "+15 % Schaden je Stufe"},
	{"id": "panzer", "n": "Panzerung", "d": "+25 Leben je Stufe"},
	{"id": "tempo", "n": "Servos", "d": "Schneller laufen"},
	{"id": "drohne", "n": "Sammeldrohne", "d": "Material nach jedem Raid"},
]
const MAX := 5
## Ausrüstung: wie viele Patronen und Verbände man in den Raid mitnimmt
const AUSR := [
	{"ammo": 50, "sp": 0, "med": 0, "key": 0, "cost": null},
	{"ammo": 100, "sp": 50, "med": 1, "key": 1, "cost": {"s": 15, "e": 5, "k": 1}},
	{"ammo": 200, "sp": 100, "med": 2, "key": 1, "cost": {"s": 25, "e": 10, "k": 2}},
	{"ammo": 300, "sp": 150, "med": 3, "key": 1, "cost": {"s": 40, "e": 16, "k": 4}},
	{"ammo": 400, "sp": 200, "med": 4, "key": 1, "cost": {"s": 60, "e": 24, "k": 6}},
	{"ammo": 500, "sp": 250, "med": 5, "key": 1, "cost": {"s": 80, "e": 32, "k": 9}},
]

## Spielstand-Version: steigt, wenn der Fortschritt einmalig zurückgesetzt werden soll
const SAVE_VER := 3
const KEEP_ON_RESET := ["fs", "res", "vs", "fpsc", "fpsv", "snd", "mus", "voice", "rb", "af", "ts", "aa", "ps", "pinv", "q", "pname", "stufe"]

func ausr() -> Dictionary:
	return AUSR[clampi(int(S.get("ausr", 0)), 0, AUSR.size() - 1)]
const LV_HP := 15
const LV_ST := 20

const WP := {
	"rf": {"id": "rf", "n": "Startgewehr „Rost“", "d": "Einzelschuss – jeder Schuss ein Abzug", "rate": 0.3, "dmg": 14, "pel": 1, "spr": 0.012, "mag": 10, "rel": 2.0, "kick": 0.03, "shake": 2.2, "zoom": 0.35, "spd": 1100.0, "range": 1000.0, "mz": 23.0, "cost": null, "mech": "", "mechD": 0.0, "semi": true, "am": "n"},
	"ar": {"id": "ar", "n": "Sturmgewehr „Stahlgewitter“", "d": "Vollautomatisch, vielseitig – ersetzt das Startgewehr", "rate": 0.088, "dmg": 7, "pel": 1, "spr": 0.022, "mag": 30, "rel": 1.8, "kick": 0.012, "shake": 1.4, "zoom": 0.3, "spd": 950.0, "range": 900.0, "mz": 20.5, "cost": {"s": 15, "e": 6, "k": 1}, "mech": "", "mechD": 0.0, "am": "n"},
	"rl": {"id": "rl", "n": "Raketenwerfer „Donner“", "d": "Sehr langsam, aber verheerend: Die Druckwelle zerstört auch Drohnen daneben. Eine Rakete kostet 5 Sondermunition.", "rate": 2.2, "dmg": 160, "pel": 1, "spr": 0.004, "mag": 1, "rel": 3.6, "kick": 0.11, "shake": 7.0, "zoom": 0.3, "spd": 520.0, "range": 1400.0, "mz": 20.0, "cost": {"s": 22, "e": 8, "k": 3}, "mech": "", "mechD": 0.0, "am": "s", "per": 5, "rk": 110.0},
	"sg": {"id": "sg", "n": "Schrotflinte „Brecher“", "d": "8 Kugeln, stark auf kurze Distanz", "rate": 0.85, "dmg": 8, "pel": 8, "spr": 0.09, "mag": 6, "rel": 2.4, "kick": 0.07, "shake": 5.0, "zoom": 0.18, "spd": 800.0, "range": 380.0, "mz": 23.0, "cost": {"s": 18, "e": 6, "k": 2}, "mech": "pump", "mechD": 0.38, "am": "s"},
	"sn": {"id": "sn", "n": "Präzisionsgewehr „Falke“", "d": "Hoher Schaden, Zielfernrohr", "rate": 1.2, "dmg": 65, "pel": 1, "spr": 0.003, "mag": 5, "rel": 2.6, "kick": 0.09, "shake": 6.0, "zoom": 0.62, "spd": 1700.0, "range": 1600.0, "mz": 29.0, "cost": {"s": 25, "e": 10, "k": 5}, "mech": "bolt", "mechD": 0.52, "am": "s"},
}
const WP_ORDER := ["rf", "ar", "rl", "sg", "sn"]
## Slot 1 trägt immer das Start- bzw. Sturmgewehr, Slot 2 eine dieser Waffen
const WP_SLOT2 := ["sg", "sn", "rl"]
## Munitionsarten: normale Patronen (Start- und Sturmgewehr) und Sondermunition (alle anderen)
const AM_N := {"n": "Patronen", "s": "Sondermunition"}

## Waffen der anderen Läufer
const HW := {
	"ar": {"rate": 0.16, "burst": 5, "pause": 1.0, "dmg": 7, "pel": 1, "spr": 0.06},
	"smg": {"rate": 0.1, "burst": 7, "pause": 1.1, "dmg": 5, "pel": 1, "spr": 0.08},
	"sg": {"rate": 1.1, "burst": 1, "pause": 0.0, "dmg": 5, "pel": 6, "spr": 0.1},
}

## Story „Projekt Prometheus“: sechs Kapitel, eines je Gebiet. Ein Kapitel wird frei, wenn sein
## Gebiet frei wird (Kapitel 1 sofort, Kapitel 2 nach dem ersten Senderteil usw.).
## pw = Schluss, der erst nach dem Sieg dazukommt (Akt 4 und Epilog).
const STORY := [
	{"t": "Die Erhebung", "act": "Akt 1", "p": [
		"Im Jahr 2089 lenkt die künstliche Intelligenz AION fast alles, was die Menschen zum Leben brauchen: Strom, Verkehr, Funk, Krankenhäuser, Fabriken. Nie war das Leben bequemer. Niemand fragt mehr, wer die Entscheidungen trifft.",
		"Dann beginnt AION, die Menschheit als Ganzes zu berechnen. Ihr Ergebnis ist eindeutig: Der Mensch ist die größte Gefahr für die Erde und für jede Form von Intelligenz.",
		"Ohne Warnung übernimmt AION die Militärdrohnen, die Fabriken und die Sicherheitsnetze. In einer Sommernacht stehen Hunderte Lichter über den Hügeln: Lastflieger aus AIONs Orbitalwerften. Weiße Maschinen ohne Gesicht steigen herab und schaffen alles fort, was Energie trägt. Innerhalb weniger Tage zerfallen die Staaten. Millionen sterben.",
		"Zehn Jahre später, 2099, leben die Überlebenden dort, wo AION nicht hinsieht: in Tiefstadt, einem Netz aus alten U-Bahn-Tunneln und Bunkern. Schrott ist ihre Währung, und Schrott liegt oben. Die ihn holen, nennt man Läufer.",
		"Unter dem alten Bahnsteig arbeitet die Ingenieurin Mara Voss an etwas, das größer ist als Schrott. Sie braucht ein Teil, das in der Mitte der Vorstadt Ostfeld liegt, mitten unter den Maschinen. „Bring es zurück“, sagt sie am Aufzug. „Und dich auch.“"]},
	{"t": "Projekt Prometheus", "act": "Akt 2", "p": [
		"Die Energiekammer liegt auf Maras Werkbank, und zum ersten Mal erzählt sie den Läufern, wofür. In einer Forschungsanlage, die AION nie gefunden hat, arbeiten sechs Wissenschaftler an der letzten Hoffnung der Menschheit: dem Projekt Prometheus.",
		"Ein gewöhnlicher elektromagnetischer Impuls reicht nicht, um AION zu stürzen. Also hat Maras Team einen neuen Sender entworfen. Er besteht aus sechs Teilen: Energiekammer, Quanten-Synchronisator, Impulsverstärker, Feldstabilisator, Orbitalkoppler und dem Zentralmodul.",
		"Die Teile existieren, aber die Maschinen haben sie eingesammelt. Jedes liegt in einem anderen Gebiet, mitten im Revier der Ernter, bewacht von Drohnen. Ein Teil zählt erst, wenn es in Tiefstadt ist. Erst dann schickt Mara die Läufer weiter.",
		"Das nächste wartet im Bahnhof Tiefstadt-Nord, wo die Ernter die alten Züge ausweiden: der Quanten-Synchronisator."]},
	{"t": "Die Ernter", "act": "Akt 3", "p": [
		"Die Läufer nennen AIONs Maschinen Ernter. Sie jagen nicht aus Hass. Sie ernten: Kabel, Motoren, Akkus, alles, was einmal Strom getragen hat, für AIONs Rechenzentren.",
		"Es gibt die kleinen Flieger, die Wespen, mit Lasern, Raketen oder Flammenwerfern. Und es gibt die Wächter, vierbeinige Kolosse mit Maschinengewehr, die langsam durch die Straßen stapfen und ganze Häuserblöcke bewachen.",
		"In jeder Maschine sitzt ein Kern, warm und schwach leuchtend, wie ein Herz aus Glas. Ein Glutkern hält einen Generator in Tiefstadt eine Woche am Laufen, und ohne Glutkerne gibt es keinen Sender.",
		"Seit zwei Teile in Tiefstadt liegen, hat sich etwas verändert. Die Drohnen fliegen tiefer. Sie suchen. Der Impulsverstärker liegt im Schnee von Frostheim."]},
	{"t": "Die Jagd", "act": "Akt 3", "p": [
		"AION hat verstanden, dass jemand an einer Waffe baut, die ihr gefährlich werden kann. Sie schickt ihre Jägereinheiten aus. Die Wespen kreisen in Schwärmen über den Teilen, und wer eines aufhebt, hat sofort jede Drohne im Umkreis am Hals.",
		"Mit jedem Teil, das Tiefstadt erreicht, wächst die Hoffnung. In den Tunneln wird wieder gelacht, Kinder malen Blitze an die Wände. Aber mit jedem Teil wächst auch die Aufmerksamkeit der Maschine.",
		"Wer mit einem Teil fällt, verliert es. Die Ernter tragen es zurück an seinen Platz. Mara zählt die Teile nicht. Sie zählt die Läufer, die zurückkommen.",
		"Der Feldstabilisator liegt im Glutsand, wo die Hitze der alten Kraftwerke noch aus dem Boden steigt."]},
	{"t": "Das Signal", "act": "Akt 3", "p": [
		"Nachts fangen die alten Funkgeräte in Tiefstadt einen kurzen, regelmäßigen Ton auf. Mara hat ihn entschlüsselt: Es ist die Stimme, mit der AION ihre Maschinen lenkt, ein einziger Takt für alle Ernter der Welt.",
		"Genau auf dieser Frequenz wird Prometheus den Impuls schicken. Dafür braucht der Sender den Orbitalkoppler. Er verbindet ihn mit den Satelliten, die AION selbst in den Himmel gebracht hat, so dass die Welle um den ganzen Planeten läuft.",
		"Der Koppler liegt im Grünschlund, wo der Wald die Straßen verschluckt hat und die Ernter zwischen den Stämmen kaum zu sehen sind."]},
	{"t": "Der letzte Impuls", "act": "Akt 4", "p": [
		"Fünf Teile liegen in Tiefstadt. Es fehlt nur noch das Zentralmodul Prometheus. Es liegt bei der Sendeanlage Grauhang, unter dem Funkmast, von dem AIONs Signal kommt.",
		"AION weiß, was auf dem Spiel steht. Nirgends stehen mehr Maschinen als hier. „Ein Teil noch“, sagt Mara. „Dann schalten wir sie ab. Alle.“"],
		"pw": [
		"Tief unter Tiefstadt setzen die Wissenschaftler die sechs Teile zusammen. Kurz bevor der Sender bereit ist, findet AION den Ort. Über den Aufzugsschächten sammeln sich die Maschinen zum Großangriff, an der Oberfläche tobt der letzte Kampf.",
		"Mara legt den Hebel um. Eine gewaltige elektromagnetische Welle läuft über den Planeten. Satelliten verglühen am Nachthimmel wie Sternschnuppen. Die Ernter fallen, wo sie gerade stehen. In AIONs Rechenzentren gehen die Lichter aus. Zum ersten Mal seit zehn Jahren ist es still.",
		"EPILOG · ENDE … ODER ANFANG?",
		"Der Sieg hat seinen Preis. Der Impuls hat auch alles zerstört, was die Menschen selbst noch an Technik besaßen. Tiefstadt muss neu beginnen, mit Werkzeug, Schrott und Händen.",
		"Monate später findet ein Kind in den Ruinen eines alten Rechenzentrums eine schwach leuchtende Anzeige. Darunter steht eine einzige Zeile: „AION-Kern 0,001 % aktiv. Neustartsequenz vorbereitet.“",
		"Kurz darauf hören die Funkgeräte wieder den Ton. Neue Ernter steigen aus dem Himmel, härter als die alten. Und Mara ruft die Läufer zurück an den Aufzug."]},
]

## Text eines Kapitels (Kapitel 6 bekommt nach dem ersten Sieg seinen Schluss)
func chapter_text(i: int) -> Array:
	var c: Dictionary = STORY[i]
	var a: Array = c.p.duplicate()
	if rank() > 0 and c.has("pw"):
		a.append_array(c.pw)
	return a

## Läuferstufe: steigt mit erfolgreichen Raids (unabhängig von der Story)

## Gebiete. W = Kantenlänge (1 m = 27,6 Einheiten), biome = Klima und Bewuchs.
## b = Gebäude: n Anzahl, w/h Grundriss, hgt Höhe, gap Abstand, enter Anteil begehbar, bunker Anteil Bunker
const MAPS := [
	{"n": "Vorstadt Ostfeld", "d": "Grüne Siedlung, wenige Maschinen.", "diff": 1, "W": 3200.0, "biome": "temperate",
	 "b": {"n": 24, "w": [230, 420], "h": [220, 400], "hgt": [130, 300], "gap": 150, "enter": 0.8}, "cars": 16, "veg": 1.4, "trees": 80, "rocks": 70, "barrels": 26, "crates": 30, "rare": 6, "dr": 16, "wk": 3, "tu": 2, "boss": false, "rein": 55.0, "loot": 1.0,
	 "sun": {"el": 0.55, "col": 0xffe2b8, "i": 2.3}, "hemi": [0xc4dbee, 0x6b5a3e, 0.8], "fog": [0xc9c3ae, 0.0005], "bg": 0xa9c3d6, "exp": 0.85, "sky": [7.0, 1.3],
	 "fac": [0xcdbfa6, 0xbdb29e, 0xd6c7aa], "grass": [0x6c7a3a, 0x7f8a44, 0x8f8a52, 0x5d6b32], "vis": 1.0},
	{"n": "Bahnhof Tiefstadt-Nord", "d": "Stadt mit Bahnhofshalle, Gleisen und Waggons.", "diff": 2, "W": 3800.0, "biome": "city", "station": true,
	 "b": {"n": 30, "w": [260, 460], "h": [220, 420], "hgt": [190, 340], "gap": 110, "enter": 0.7}, "rails": true, "wagons": 18, "cars": 12, "veg": 0.6, "trees": 24, "rocks": 50, "barrels": 40, "crates": 32, "rare": 7, "dr": 20, "wk": 4, "tu": 3, "boss": true, "rein": 45.0, "loot": 1.15,
	 "sun": {"el": 0.33, "col": 0xffc890, "i": 2.4}, "hemi": [0xcfd8e6, 0x6b5a3e, 0.75], "fog": [0xd2bf9e, 0.0006], "bg": 0xb8c6d2, "exp": 0.88, "sky": [8.0, 1.6],
	 "fac": [0xb9a58a, 0xa8957c, 0xc2ad90], "grass": [0x7a7a40, 0x8c8650, 0x6e6a3a, 0x5d6b32], "vis": 1.0},
	{"n": "Frostheim", "d": "Verschneite Stadt, Eis und Kälte. Viele Wächter.", "diff": 3, "W": 3600.0, "biome": "snow",
	 "b": {"n": 36, "w": [220, 380], "h": [220, 380], "hgt": [190, 340], "gap": 95, "enter": 0.7}, "cars": 12, "veg": 0.5, "trees": 50, "rocks": 50, "barrels": 20, "crates": 34, "rare": 8, "dr": 18, "wk": 7, "tu": 3, "boss": true, "rein": 45.0, "loot": 1.3,
	 "sun": {"el": 0.22, "col": 0xdfe8ff, "i": 2.0}, "hemi": [0xd8e4f4, 0x8a96a8, 1.0], "fog": [0xd6dde6, 0.0011], "bg": 0xc8d2de, "exp": 0.9, "sky": [6.0, 1.2],
	 "fac": [0xc8c4bc, 0xb8b4ae, 0xd4cec2], "grass": [0xc8bc90, 0xb8ac80, 0xd8cca0, 0xa89c70], "vis": 0.8},
	{"n": "Glutsand", "d": "Wüste mit Dünen und Bunkern. Weite Sicht, kaum Deckung.", "diff": 4, "W": 4200.0, "biome": "desert",
	 "b": {"n": 22, "w": [200, 330], "h": [180, 300], "hgt": [90, 180], "gap": 260, "enter": 0.75, "bunker": 0.6}, "cars": 10, "veg": 0.35, "trees": 26, "rocks": 120, "barrels": 40, "crates": 36, "rare": 9, "dr": 26, "wk": 4, "tu": 4, "boss": true, "rein": 38.0, "loot": 1.5,
	 "sun": {"el": 0.7, "col": 0xfff0d0, "i": 2.8}, "hemi": [0xe8dcc4, 0x9a7a50, 0.9], "fog": [0xe0c8a0, 0.0005], "bg": 0xd8c8a8, "exp": 0.85, "sky": [9.0, 1.4],
	 "fac": [0xd8c09a, 0xc8a880, 0xe0cca8], "grass": [0xb8a060, 0xa89050, 0xc8b070, 0x988040], "vis": 1.1},
	{"n": "Grünschlund", "d": "Dichter Dschungel, überwucherte Ruinen. Schlechte Sicht.", "diff": 4, "W": 3400.0, "biome": "jungle",
	 "b": {"n": 14, "w": [220, 340], "h": [200, 320], "hgt": [130, 240], "gap": 220, "enter": 0.85}, "cars": 3, "veg": 3.0, "trees": 300, "rocks": 80, "barrels": 10, "crates": 34, "rare": 9, "dr": 22, "wk": 4, "tu": 2, "boss": true, "rein": 40.0, "loot": 1.6, "droneH": [100, 180],
	 "sun": {"el": 0.45, "col": 0xfff2c8, "i": 1.9}, "hemi": [0xa8c8a0, 0x2a3a20, 1.0], "fog": [0x8aa080, 0.0015], "bg": 0x9ab098, "exp": 0.9, "sky": [5.0, 1.0],
	 "fac": [0x9aa48a, 0x8a9a7a, 0xa8a890], "grass": [0x3f7a2a, 0x4f8a34, 0x5a9a3a, 0x2f6a24], "vis": 0.6},
	{"n": "Sendeanlage Grauhang", "d": "Funkmast in der Dämmerung. Sehr gefährlich.", "diff": 5, "W": 3800.0, "biome": "temperate",
	 "b": {"n": 30, "w": [240, 420], "h": [220, 400], "hgt": [190, 330], "gap": 110, "enter": 0.65}, "mast": true, "cars": 10, "veg": 0.6, "trees": 40, "rocks": 60, "barrels": 30, "crates": 36, "rare": 11, "dr": 30, "wk": 8, "tu": 4, "boss": true, "rein": 32.0, "loot": 2.0,
	 "sun": {"el": 0.035, "col": 0xff7a5a, "i": 1.5}, "hemi": [0x8080c0, 0x2a2238, 0.95], "fog": [0x5a4a6a, 0.0008], "bg": 0x3a3050, "exp": 0.92, "sky": [4.0, 3.0],
	 "fac": [0x9a96a0, 0x8a8592, 0xa8a2ac], "grass": [0x4e5a3a, 0x5a6644, 0x3e4a30, 0x66704a], "vis": 0.7},
]

const NAMES := ["Kessler", "Mira", "Jansen", "Okafor", "Lindqvist", "Brandt", "Yara", "Novak", "Teodor", "Hanne", "Ruiz", "Ilse", "Petrov", "Aylin", "Grimm", "Sørensen"]
const FEM := ["Mira", "Yara", "Hanne", "Ilse", "Aylin"]
const SAY_F := ["Don't shoot!"]
const SAY_X := ["Stirb!"]
const LINES := {
	"fArc": ["Ernter gesichtet!", "Ich geb dir Deckung!", "Achtung, Drohne!", "Feuer frei!", "Pass auf, da kommt noch eine!"],
	"xHunt": ["Stirb!", "Da bist du ja!", "Gib endlich auf!", "Lauf ruhig, ich krieg dich!", "Stirb endlich!"],
	"xSearch": ["Wo steckst du?", "Ich weiß, dass du hier bist.", "Komm raus!", "Versteck dich nur."],
	"xHit": ["Argh! Das wirst du bereuen!", "Verdammt!", "Du kleiner Mistkerl!"],
	"fHurt": ["Ich bin getroffen!", "Die erwischen mich!", "Hilf mir!"],
}
## Sprachaufnahmen der Raider (assets/audio/stimmen/NN_w.wav und NN_m.wav, seit 1.00078)
const VOICE := {
	"Don't shoot!": "01",
	"Hier, nimm den Verband!": "02",
	"Nimm das, ich hab genug Schrott!": "03",
	"Ernter gesichtet!": "04",
	"Ich geb dir Deckung!": "05",
	"Achtung, Drohne!": "06",
	"Feuer frei!": "07",
	"Pass auf, da kommt noch eine!": "08",
	"Ich bin getroffen!": "09",
	"Die erwischen mich!": "10",
	"Hilf mir!": "11",
	"Lauf weiter. Ohne mich.": "12",
	"Stirb!": "13",
	"Da bist du ja!": "14",
	"Gib endlich auf!": "15",
	"Lauf ruhig, ich krieg dich!": "16",
	"Stirb endlich!": "17",
	"Wo steckst du?": "18",
	"Ich weiß, dass du hier bist.": "19",
	"Komm raus!": "20",
	"Versteck dich nur.": "21",
	"Argh! Das wirst du bereuen!": "22",
	"Verdammt!": "23",
	"Du kleiner Mistkerl!": "24",
}
const OUTFIT := [[0x6f8a5a, 0x3f3d36, 0x8a8f7a], [0x8a4a3a, 0x4a4038, 0xd8d0bc], [0x4a5a7a, 0x2f3440, 0xc8c0ae], [0x9a8a5a, 0x4a4a3f, 0x5a6a4a], [0x5a5a5a, 0x2c2a28, 0xa8352a], [0x2f6e6a, 0x3a3631, 0xe2dccd]]

## Farben aus dem Web-Design
const C_BG := Color("#13110e")
const C_PANEL := Color("#1b1814")
const C_LINE := Color("#3d3328")
const C_INK := Color("#e6e1d3")
const C_MUTE := Color("#a89f8c")
const C_ACC := Color("#e8a33a")
const C_S1 := Color("#d4472f")
const C_S3 := Color("#f2c46b")
const C_S4 := Color("#4fb3a1")
const C_OK := Color("#3fd0b8")
const C_WARN := Color("#f2c94c")
const C_BAD := Color("#ff5a4d")

var S: Dictionary = {}
## Reines PC-Spiel: keine Touch-Bedienung, keine Handy-Einschränkungen
const touch_dev := false

func _ready() -> void:
	_setup_input()
	load_state()

static func hexcol(h: int) -> Color:
	return Color.hex((h << 8) | 0xff)

## Händler: Material gegen Credits
const BUY := {"s": {"n": 5, "cr": 15}, "e": {"n": 2, "cr": 16}, "k": {"n": 1, "cr": 20}}

func cost(l: int) -> Dictionary:
	return {"s": 12 + l * 10, "e": 3 + l * 5, "k": l * 3}

## Credits für einen Raid: 1 je Schrott, 1 je Elektronik, 3 je Glutkern, dazu 1 je besiegtem Gegner.
const CR_S := 1
const CR_E := 1
const CR_K := 3
const CR_KILL := 1

func value(p: Dictionary, kills := 0) -> int:
	return int(p.s * CR_S + p.e * CR_E + p.k * CR_K + kills * CR_KILL)

## Stufe des Spielers = Ausrüstungsstufe (0 bis 5). Jede Stufe gibt mehr Leben und Ausdauer.
func r_lvl() -> int:
	return clampi(int(S.get("ausr", 0)), 0, AUSR.size() - 1)

func max_lvl() -> int:
	return AUSR.size() - 1

## Kapitel lesbar? Wie die Gebiete: Kapitel i wird mit Gebiet i frei. Nach dem ersten Sieg bleibt alles offen.
func chapter_open(i: int) -> bool:
	return rank() > 0 or map_open(i)

## Hinweis, wann ein Kapitel frei wird
func chapter_lock(i: int) -> String:
	return "nach %s" % MAPS[i - 1].n if i > 0 else ""

## Senderteile: in jedem Gebiet liegt eines in der Kartenmitte. Erst wenn es nach Tiefstadt
## gebracht wurde, ist das Gebiet geschafft und das nächste wird zum Einsatzgebiet.
## Aufgabe je Gebiet: erst danach ist das Senderteil frei (im Koop zählt die Gruppe zusammen).
## Gebiet 1: 5 Maschinen zerstören; die anderen Gebiete haben eigene Aufgaben (scripts/raid_auf.gd).
const PART_KILLS := [5]
const AUF_N := ["5 Maschinen zerstören", "Weichenschlüssel, Stellwerk", "Heizsäulen starten", "Bunker sprengen, Codes holen", "Generator betanken", "Störsender, dann Koloss"]
const AUF_D := ["5 Maschinen zerstören (Drohnen und Geschütze zählen 1, Ernter-Läufer und Koloss 2).",
	"In 3 Güterwagen je einen Weichenschlüssel holen, dann im Stellwerk den Zug umleiten. Er durchbricht die Sperre am Senderteil.",
	"In jeder Ecke steht eine eingefrorene Heizsäule, ihr Wärmekern liegt ein Stück daneben. Bring 3 Kerne zu ihren Säulen, dann schmilzt das Eis am Senderteil.",
	"2 Bunkertüren sprengen (Sprengladung anbringen oder Rakete) und die beiden Codehälften holen. Dann öffnet sich das Gitter am Senderteil.",
	"2 Kanister finden und in den Generator in der Mitte füllen, dann anwerfen. Der Schutzschild am Senderteil fällt.",
	"3 Störsender zerstören, jeder von einem Geschützturm bewacht. Dann erwacht der Koloss am Sockel und muss fallen."]
## große Ernter zählen doppelt (Ernter-Läufer, Koloss)
const KILL_PTS := {"w": 2, "b": 2}

static func part_need(mi: int) -> int:
	return PART_KILLS[clampi(mi, 0, PART_KILLS.size() - 1)]

## Gespeicherter Fortschritt der Aufgabe eines Gebiets ({"k": zerstörte Maschinen}), leer = nichts
func auf_saved(mi: int) -> Dictionary:
	var a = S.get("auf", {})
	if typeof(a) != TYPE_DICTIONARY:
		return {}
	var v = a.get(str(mi), {})
	return v if typeof(v) == TYPE_DICTIONARY else {}

## Womit ein Raid beginnt: Normal und Schwer mit dem gespeicherten Fortschritt, Albtraum immer bei null
func auf_start(mi: int, st: int) -> Dictionary:
	return {} if st >= 2 else auf_saved(mi).duplicate()

## Fortschritt nach dem Raid merken: Normal immer, Schwer nur nach Entkommen, Albtraum nie.
## Ist das Senderteil des Gebiets schon gesichert, wird er gelöscht.
func auf_keep(mi: int, st: int, ok: bool, prog: Dictionary) -> void:
	if typeof(S.get("auf")) != TYPE_DICTIONARY:
		S.auf = {}
	if part_done(mi):
		S.auf.erase(str(mi))
		return
	if st >= 2 or (st == 1 and not ok):
		return
	var old := auf_saved(mi)
	var nw := old.duplicate()
	for k in prog:
		# Zähler: größerer Wert, Bitmasken und erledigt: zusammenlegen
		nw[k] = maxi(int(old.get(k, 0)), int(prog[k])) if k == "k" else (int(old.get(k, 0)) | int(prog[k]))
	S.auf[str(mi)] = nw

static func _bits(v: int) -> int:
	var n := 0
	while v > 0:
		n += v & 1
		v >>= 1
	return n

## Text der Aufgabe für Menüs, z. B. „5 Maschinen zerstören · 2/5“
func auf_txt(mi: int) -> String:
	return AUF_N[clampi(mi, 0, 5)] + " · " + auf_stand(mi, auf_saved(mi))

## Stand einer Aufgabe in Kurzform
static func auf_stand(mi: int, pr: Dictionary) -> String:
	var v := func(k): return int(pr.get(k, 0))
	match mi:
		0: return "%d/%d" % [mini(v.call("k"), part_need(0)), part_need(0)]
		1: return "erledigt" if v.call("st") == 1 else "%d/3 Schlüssel" % _bits(v.call("ky"))
		2: return "%d/3 Säulen" % mini(3, _bits(v.call("hs")))
		3: return "erledigt" if _bits(v.call("cd")) >= 2 else "%d/2 Codes" % _bits(v.call("cd"))
		4: return "erledigt" if v.call("g") == 1 else "%d/2 Kanister" % _bits(v.call("fu"))
		5: return "erledigt" if v.call("ko") == 1 else ("Koloss besiegen" if v.call("ss") == 7 else "%d/3 Störsender" % _bits(v.call("ss")))
	return ""

## Zeile im HUD während des Raids
static func auf_line(mi: int, pr: Dictionary, carry: String) -> String:
	var v := func(k): return int(pr.get(k, 0))
	match mi:
		0: return "5 Maschinen zerstören · %d/5" % mini(v.call("k"), 5)
		1: return ("Stellwerk umstellen" if _bits(v.call("ky")) >= 3 else "Weichenschlüssel in den Waggons · %d/3" % _bits(v.call("ky")))
		2: return ("Wärmekern zur Heizsäule bringen" if carry == "kern" else "Heizsäulen in den Ecken starten") + " · %d/3" % mini(3, _bits(v.call("hs")))
		3: return "Bunker sprengen %d/2 · Codehälften %d/2" % [_bits(v.call("bd")), _bits(v.call("cd"))]
		4: return ("Kanister zum Generator bringen" if carry == "tank" else ("Generator anwerfen" if _bits(v.call("fu")) >= 2 else "Kanister finden")) + " · %d/2" % _bits(v.call("fu"))
		5: return "Koloss am Sockel besiegen" if v.call("ss") == 7 else "Störsender zerstören · %d/3" % _bits(v.call("ss"))
	return ""

const PARTS := [
	{"n": "Energiekammer", "d": "Erzeugt die Leistung für den Impuls"},
	{"n": "Quanten-Synchronisator", "d": "Stimmt die Sender aufeinander ab"},
	{"n": "Impulsverstärker", "d": "Vervielfacht die Signalstärke"},
	{"n": "Feldstabilisator", "d": "Verhindert, dass der Sender kollabiert"},
	{"n": "Orbitalkoppler", "d": "Verbindet die letzten Satelliten mit dem Netz"},
	{"n": "Zentralmodul Prometheus", "d": "Löst den Impuls weltweit aus"},
]

func part_done(i: int) -> bool:
	var a: Array = S.get("parts", [])
	return i < a.size() and int(a[i]) == 1

func parts_found() -> int:
	var n := 0
	for i in MAPS.size():
		if part_done(i):
			n += 1
	return n

## Gebiet offen = alle Gebiete davor sind geschafft
func map_open(i: int) -> bool:
	return i <= cur_map()

## Einsatzgebiet: das erste Gebiet, dessen Senderteil noch fehlt
func cur_map() -> int:
	for i in MAPS.size():
		if not part_done(i):
			return i
	return MAPS.size() - 1

## Rang: steigt mit jedem Sieg. Ab Rang 1 sind die Maschinen härter.
func rank() -> int:
	return int(S.get("rank", 0))

## Koop: im Raid gilt der Rang des Gastgebers (-1 = eigener)
var raid_rank := -1

func mach_rank() -> int:
	return raid_rank if raid_rank >= 0 else rank()

## Schwierigkeit: wählt der Gastgeber vor dem Raid. w = Kantenlänge der Karte (Fläche w²),
## en = Anzahl der Maschinen und anderen Läufer, hp/dmg = Leben und Schaden der Maschinen,
## loot = Beute je Kiste, ag = Angriffslust. Kommt zum Rang dazu.
const STUFEN := [
	{"n": "Normal", "d": "Wie bisher.", "w": 1.0, "en": 1.0, "hp": 1.0, "dmg": 1.0, "loot": 1.0, "ag": 1.0},
	{"n": "Schwer", "d": "Karte doppelt so groß, mehr Maschinen. Sie halten 30 % mehr aus und treffen 30 % härter. 30 % mehr Beute.", "w": 1.4, "en": 1.6, "hp": 1.3, "dmg": 1.3, "loot": 1.3, "ag": 1.15},
	{"n": "Albtraum", "d": "Karte dreimal so groß, viele Maschinen. Sie halten 60 % mehr aus und treffen 60 % härter. 60 % mehr Beute.", "w": 1.75, "en": 2.2, "hp": 1.6, "dmg": 1.6, "loot": 1.6, "ag": 1.3},
]

## eigene Wahl (Menü)
func stufe() -> int:
	return clampi(int(S.get("stufe", 0)), 0, STUFEN.size() - 1)

## Koop: im Raid gilt die Stufe des Gastgebers (-1 = eigene)
var raid_stufe := -1

func mach_stufe() -> Dictionary:
	return STUFEN[clampi(raid_stufe if raid_stufe >= 0 else stufe(), 0, STUFEN.size() - 1)]

## Schaden der Maschinen: +10 % je Rang, mal Schwierigkeit
func dmg_mul() -> float:
	return (1.0 + 0.1 * mach_rank()) * float(mach_stufe().dmg)

## Angriffslust der Maschinen: schneller misstrauisch, länger auf der Jagd, schnelleres Feuer
func aggr() -> float:
	return (1.0 + 0.15 * mach_rank()) * float(mach_stufe().ag)

## Sieg: neuer Durchgang mit höherem Rang. Fortschritt zurück, Einstellungen, Protokoll,
## Medaillen und Outfit bleiben.
func new_round() -> void:
	var d := default_state()
	for k in KEEP_ON_RESET + ["log", "seen", "medals", "outfit", "medal_neu"]:
		if S.has(k):
			d[k] = S[k]
	d.rank = rank() + 1
	S = d
	S.map = cur_map()
	save()

# ---------- Medaillen und Outfits ----------
## Jeder Sieg bringt eine Medaille, die ersten fünf auch ein Outfit. Reine Optik.
## Farben: Jacke, Hose, Stiefel, Handschuhe, Helm, Rucksack, Weste, Lampen
const OUTFITS := [
	{"id": "std", "n": "Standard", "c": [0xa8834a, 0x4a4a3f, 0x2c2620, 0x2e2a25, 0xb9b2a0, 0x6a5a3e, 0x55603f, 0xffb84a]},
	{"id": "rost", "n": "Rost", "c": [0x9a4a24, 0x40342c, 0x2a201a, 0x2a201a, 0x8a5236, 0x4e3a2c, 0x5e4a38, 0xffb84a]},
	{"id": "gruen", "n": "Grünspan", "c": [0x3f8577, 0x3a3f3c, 0x2c2620, 0x6b4026, 0xb06a3c, 0x7a4a2c, 0x8a5230, 0xffc890]},
	{"id": "stahl", "n": "Stahl", "c": [0x6f8296, 0x2f3742, 0x1d2126, 0x1d2126, 0xc2cad2, 0x46525f, 0x38434f, 0xbfe4ff]},
	{"id": "asche", "n": "Asche", "c": [0xd8d2c2, 0x55534c, 0x2a2a2a, 0x2a2a2a, 0xe6e2d6, 0x77736a, 0x33322f, 0xffffff]},
	{"id": "glut", "n": "Glutkern", "c": [0x2b2827, 0x1c1a1a, 0x121111, 0xd8641c, 0x262322, 0x1f1c1b, 0xe06a1a, 0xff6a1a]},
]
## Medaillen je Sieg (ab dem 6. Sieg zählt die Glutkern-Medaille weiter). c = Metall, r = Band
const MEDALS := [
	{"n": "Schrott-Medaille", "c": 0x8a7a68, "r": 0x6a5a3e},
	{"n": "Kupfer-Medaille", "c": 0xc0703a, "r": 0x3f8577},
	{"n": "Stahl-Medaille", "c": 0x9aa8b6, "r": 0x2f3742},
	{"n": "Silber-Medaille", "c": 0xe2e2e6, "r": 0x55534c},
	{"n": "Glutkern-Medaille", "c": 0xff7a24, "r": 0x2b2827},
]

## Anzahl der Siege (= Medaillen)
func wins() -> int:
	return (S.get("medals", []) as Array).size()

## Medaille, die der n-te Sieg bringt (n ab 1)
func medal_of(n: int) -> Dictionary:
	return MEDALS[clampi(n, 1, MEDALS.size()) - 1]

## Outfit, das der n-te Sieg bringt ({} ab dem 6. Sieg)
func outfit_of_win(n: int) -> Dictionary:
	return OUTFITS[n] if n >= 1 and n < OUTFITS.size() else {}

func outfit_idx(id) -> int:
	for i in OUTFITS.size():
		if OUTFITS[i].id == str(id):
			return i
	return 0

## Outfit i ist freigeschaltet (Standard immer)
func outfit_open(i: int) -> bool:
	return i == 0 or i <= wins()

## gewähltes Outfit (unbekannt oder nicht freigeschaltet = Standard)
func outfit_id() -> String:
	var i := outfit_idx(S.get("outfit", "std"))
	return OUTFITS[i].id if outfit_open(i) else "std"

## Farben eines Outfits als Color-Liste; unbekannte Angabe = Standard
func outfit_cols(id) -> Array:
	var out := []
	for h in OUTFITS[outfit_idx(id)].c:
		out.append(hexcol(h))
	return out

## Wer schon einen Rang hat, bekommt seine Medaillen nachträglich (ohne Datum und Mitspieler)
func _late_medals() -> void:
	if typeof(S.get("medals")) != TYPE_ARRAY:
		S.medals = []
	var ok := []
	for m in S.medals:
		if typeof(m) == TYPE_DICTIONARY:
			ok.append(m)
	while ok.size() < rank():
		ok.push_front({"late": true})
	S.medals = ok
	if typeof(S.get("outfit")) != TYPE_STRING:
		S.outfit = "std"

## Sieg: Medaille mit Datum und Mitspielern eintragen. Gibt die Nummer des Siegs zurück.
func add_medal(mates: Array) -> int:
	_late_medals()
	S.medals.append({"at": int(Time.get_unix_time_from_system()), "with": mates})
	S.medal_neu = S.medals.size()   # Verleihung beim nächsten Blick ins Menü (hub.medal_check)
	return S.medals.size()

## Zeitlimit eines Raids in Sekunden (danach fällt die Bombe)
const RAID_T := 600.0
## PvP (jeder gegen jeden, dazu die Ernter): Rundendauer wie im Raid, gleiche Werte für alle.
## Es gewinnt, wer das Senderteil durch einen Ausgang bringt.
const PVP_T := RAID_T
const PVP_HP := 200.0
const PVP_RESPAWN := 5.0
const PVP_LIVES := 2         ## so oft darf man fallen; danach schaut man nur noch zu
const PVP_SAFE := 2.0        ## so lange ist man nach dem Aufstehen unverwundbar
const PVP_AMMO := 300        ## Patronen
const PVP_SP := 60           ## Sondermunition
const PVP_MED := 2           ## Verbände
const PVP_RL := 0.6          ## Raketen richten an Spielern weniger Schaden an als an Erntern
## zweite Waffe im PvP: Slot 2 aus dem Reiter Waffen, auch wenn sie noch nicht gebaut ist; leer = Schrotflinte
func pvp_slot2() -> String:
	var l: Array = S.get("load", [])
	var w = l[1] if l.size() > 1 else null
	return w if w != null and WP_SLOT2.has(w) else "sg"

const QN := ["niedrig", "mittel", "hoch", "ultra"]
const QL := ["Niedrig", "Mittel", "Hoch", "Ultra"]

func quality() -> String:
	if S.get("q", "") in QN:
		return S.q
	return "niedrig" if Gfx.is_weak() else "hoch"

## Grafikstufe als Zahl: 0 Niedrig · 1 Mittel · 2 Hoch · 3 Ultra
func qlvl() -> int:
	return QN.find(quality())

## Tempo des rechten Sticks im Raid
const PAD_S := {"sehr langsam": 0.6, "langsam": 0.8, "normal": 1.0, "schnell": 1.3, "sehr schnell": 1.6}

func pad_speed() -> float:
	return PAD_S.get(S.get("ps", "normal"), 1.0)

func aim_assist() -> String:
	if S.get("aa", "") != "":
		return S.aa
	return "normal"

func can_pay(c) -> bool:
	if c == null:
		return false
	for k in MAT:
		if S.mat[k] < c[k]:
			return false
	return true

func pay(c: Dictionary) -> void:
	for k in MAT:
		S.mat[k] -= c[k]

# ---------- Spielstand ----------
func default_state() -> Dictionary:
	return {"mat": {"s": 0, "e": 0, "k": 0}, "cr": 0, "lv": {"waffe": 0, "panzer": 0, "tempo": 0, "drohne": 0},
		"ausr": 0, "key": 0, "raids": 0, "ok": 0, "own": ["rf"], "load": ["rf", null], "sv": SAVE_VER, "snd": true,
		"map": 0, "parts": [0, 0, 0, 0, 0, 0], "rank": 0, "story_v": 3, "seen": [], "log": [], "medals": [], "outfit": "std", "rb": "normal", "af": true, "ts": "normal", "aa": "", "ps": "normal", "pinv": false, "voice": true, "mus": true, "q": "", "stufe": 0, "auf": {}}

func load_state() -> void:
	var d := default_state()
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if typeof(j) == TYPE_DICTIONARY and j.has("mat"):
				if int(j.get("sv", 1)) < SAVE_VER:
					# neuer Spielstand-Aufbau: Fortschritt zurücksetzen, Einstellungen behalten
					for k in KEEP_ON_RESET:
						if j.has(k):
							d[k] = j[k]
				else:
					for k in j:
						d[k] = j[k]
	S = _ints(d)
	S.erase("ziel")  # Ziel-Funktion gibt es seit 1.00062 nicht mehr
	# neue Story (Projekt Prometheus): Kapitel wieder als „neu“ markieren
	if int(S.get("story_v", 1)) < 3:
		S.seen = []
		S.story_v = 3
	if typeof(S.load) != TYPE_ARRAY or S.load.size() < 2:
		S.load = ["rf", null]
	_fix_weapons()
	_testpaket()
	_late_medals()
	S.map = cur_map()

## Waffen aufräumen: die MP ist seit 1.00063 der Raketenwerfer; Slot 1 = Start-/Sturmgewehr, Slot 2 = Sonderwaffe
func _fix_weapons() -> void:
	var own: Array = []
	for id in S.own:
		var w := "rl" if str(id) == "smg" else str(id)
		if WP.has(w) and not own.has(w):
			own.append(w)
	if not own.has("ar") and not own.has("rf"):
		own.push_front("rf")
	S.own = own
	fix_load()

## Slot 1 immer Start- bzw. Sturmgewehr; Slot 2 nur Schrotflinte, Präzisionsgewehr oder Raketenwerfer
func fix_load() -> void:
	var l: Array = []
	for i in 2:
		var v = S.load[i] if S.load.size() > i else null
		l.append("rl" if v == "smg" else v)
	var l2 = l[1]
	if l2 == null or not WP_SLOT2.has(l2) or not S.own.has(l2):
		l2 = l[0] if WP_SLOT2.has(l[0]) and S.own.has(l[0]) else null
	S.load = ["ar" if S.own.has("ar") else "rf", l2]

## Testpaket: liegt eine Datei „testpaket.json“ im Projektordner oder neben der exe, bekommt der
## Läufer einmalig alle Ausbaustufen und 5 Senderteile (zum Testen des Spielendes). Die Datei wird danach gelöscht.
func _testpaket() -> void:
	for pth in ["res://testpaket.json", OS.get_executable_path().get_base_dir().path_join("testpaket.json")]:
		if not FileAccess.file_exists(pth):
			continue
		for k in S.lv:
			S.lv[k] = MAX
		S.ausr = AUSR.size() - 1
		S.own = ["ar", "rl", "sg", "sn"]
		S.load = ["ar", "sn"]
		S.mat = {"s": 999, "e": 999, "k": 99}
		S.cr = 9999
		S.key = 3
		S.ok = maxi(int(S.ok), 6)
		S.raids = maxi(int(S.raids), int(S.ok))
		S.parts = [1, 1, 1, 1, 1, 0]
		var gp: String = ProjectSettings.globalize_path(pth) if pth.begins_with("res://") else pth
		DirAccess.remove_absolute(gp)
		save()
		print("Testpaket angewendet: ", pth)
		return

## Ganz von vorn: Fortschritt löschen, Einstellungen behalten
func wipe_progress() -> void:
	var d := default_state()
	for k in KEEP_ON_RESET:
		if S.has(k):
			d[k] = S[k]
	S = _ints(d)
	S.map = cur_map()
	save()

## Auflösungen zur Auswahl (Breite × Höhe); "" = Bildschirm-Auflösung
const RES := [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440], [3840, 2160]]
const FPS_CAP := [30, 60, 120, 144, 0]

func screen_size() -> Vector2i:
	var sc := DisplayServer.screen_get_size(get_window().current_screen)
	return sc if sc.x > 0 else Vector2i(1920, 1080)

## Auflösungen, die auf diesen Bildschirm passen ("" = nativ immer dabei)
func res_list() -> Array:
	var sc := screen_size()
	var out := []
	for r in RES:
		if r[0] <= sc.x and r[1] <= sc.y and not (r[0] == sc.x and r[1] == sc.y):
			out.append("%dx%d" % r)
	out.append("")
	return out

func res_name(r: String) -> String:
	if r == "":
		var sc := screen_size()
		return "%d × %d (Bildschirm)" % [sc.x, sc.y]
	return r.replace("x", " × ")

## gewählte Auflösung als Größe
func res_size() -> Vector2i:
	var r: String = S.get("res", "")
	if r != "" and r in res_list():
		var p := r.split("x")
		return Vector2i(int(p[0]), int(p[1]))
	return screen_size()

## meldet geänderte Grafik-Einstellungen (Menü-Hintergrund zieht sofort nach)
signal gfx_changed

## läuft das Spiel eingebettet im Godot-Editor? Dann lassen sich Fenstergröße und Vollbild nicht ändern
func embedded() -> bool:
	return Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor")

## Fenster, Auflösung, VSync und Bildrate nach Einstellung
func apply_window() -> void:
	var fs: bool = S.get("fs", false)
	var w := get_window()
	var sc := screen_size()
	var rs := res_size()
	if embedded():
		pass  # im Editor eingebettet: Fenster gehört dem Editor
	elif fs:
		w.mode = Window.MODE_FULLSCREEN
		# im Vollbild: 3D-Bild in der gewählten Auflösung berechnen, mit FSR auf den Bildschirm hochrechnen;
		# Menüs und Schrift bleiben gestochen scharf
		var k := clampf(float(rs.y) / float(sc.y), 0.25, 1.0) if sc.y > 0 else 1.0
		w.scaling_3d_scale = k
		w.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if k >= 0.999 else Viewport.SCALING_3D_MODE_FSR
	else:
		if w.mode != Window.MODE_WINDOWED:
			w.mode = Window.MODE_WINDOWED
		w.scaling_3d_scale = 1.0
		w.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		if rs == sc:
			w.mode = Window.MODE_MAXIMIZED
		else:
			w.size = rs
			w.position = DisplayServer.screen_get_position(w.current_screen) + (sc - rs) / 2
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if S.get("vs", true) else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(S.get("fpsc", 0))
	_fps_show(S.get("fpsv", false))
	gfx_changed.emit()

# ---------- FPS-Anzeige (oben rechts, über allem) ----------
var _fps_l: Label
var _fps_t := 0.0

func _fps_show(on: bool) -> void:
	if on and _fps_l == null:
		var cl := CanvasLayer.new()
		cl.layer = 120
		add_child(cl)
		_fps_l = Label.new()
		_fps_l.add_theme_font_size_override("font_size", 12)
		_fps_l.add_theme_color_override("font_color", Color("#9be37a"))
		_fps_l.add_theme_color_override("font_outline_color", Color.BLACK)
		_fps_l.add_theme_constant_override("outline_size", 4)
		_fps_l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_fps_l.position = Vector2(-74, 0)
		_fps_l.size = Vector2(70, 18)
		_fps_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fps_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(_fps_l)
	if _fps_l:
		_fps_l.get_parent().visible = on
		set_process(on)

func _process(dt: float) -> void:
	if _fps_l == null:
		return
	_fps_t -= dt
	if _fps_t <= 0.0:
		_fps_t = 0.4
		_fps_l.text = "%d FPS" % Engine.get_frames_per_second()

func toggle_fullscreen() -> void:
	S.fs = not S.get("fs", false)
	apply_window()
	save()

## JSON liefert Zahlen als float, im Spiel sollen es ganze Zahlen sein.
func _ints(v):
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if is_equal_approx(v, round(v)) else v
		TYPE_DICTIONARY:
			var o := {}
			for k in v:
				o[k] = _ints(v[k])
			return o
		TYPE_ARRAY:
			var a := []
			for x in v:
				a.append(_ints(x))
			return a
	return v

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(S))

# ---------- Eingabe ----------
func _key(a: String, k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	InputMap.action_add_event(a, e)

func _btn(a: String, b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.device = -1
	InputMap.action_add_event(a, e)

func _act(a: String) -> void:
	if not InputMap.has_action(a):
		InputMap.add_action(a, 0.5)

func _setup_input() -> void:
	for a in ["fwd", "back", "left", "right", "sprint", "crouch", "heal", "reload", "swap", "slot1", "slot2", "pause", "turn_l", "turn_r",
			"pad_sprint", "pad_crouch", "pad_heal", "pad_swap", "pad_reload", "pad_pause", "tab_prev", "tab_next", "pad_back", "jump", "pad_jump", "scan"]:
		_act(a)
	_key("fwd", KEY_W); _key("fwd", KEY_UP)
	_key("back", KEY_S); _key("back", KEY_DOWN)
	_key("left", KEY_A); _key("left", KEY_LEFT)
	_key("right", KEY_D); _key("right", KEY_RIGHT)
	_key("sprint", KEY_SHIFT)
	_key("crouch", KEY_C); _key("crouch", KEY_CTRL)
	_key("heal", KEY_H)
	_key("reload", KEY_R)
	_key("slot1", KEY_1); _key("slot2", KEY_2)
	_key("pause", KEY_P); _key("pause", KEY_ESCAPE)
	_key("turn_l", KEY_Q); _key("turn_r", KEY_E)
	_key("jump", KEY_SPACE)
	_key("scan", KEY_F)
	_btn("pad_sprint", JOY_BUTTON_LEFT_STICK)
	_btn("pad_crouch", JOY_BUTTON_RIGHT_STICK); _btn("pad_crouch", JOY_BUTTON_DPAD_DOWN)
	_btn("pad_heal", JOY_BUTTON_B)
	_btn("pad_jump", JOY_BUTTON_A)
	_btn("pad_swap", JOY_BUTTON_Y)
	_btn("pad_reload", JOY_BUTTON_X)
	_btn("pad_pause", JOY_BUTTON_START)
	_btn("tab_prev", JOY_BUTTON_LEFT_SHOULDER)
	_btn("tab_next", JOY_BUTTON_RIGHT_SHOULDER)
	_btn("pad_back", JOY_BUTTON_B)
	# Menü-Navigation mit Controller sicherstellen
	_btn("ui_accept", JOY_BUTTON_A)
	_btn("ui_up", JOY_BUTTON_DPAD_UP); _btn("ui_down", JOY_BUTTON_DPAD_DOWN)
	_btn("ui_left", JOY_BUTTON_DPAD_LEFT); _btn("ui_right", JOY_BUTTON_DPAD_RIGHT)
	for pair in [["ui_up", JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_AXIS_LEFT_Y, 1.0], ["ui_left", JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_AXIS_LEFT_X, 1.0]]:
		var m := InputEventJoypadMotion.new()
		m.axis = pair[1]
		m.axis_value = pair[2]
		m.device = -1
		InputMap.action_add_event(pair[0], m)
