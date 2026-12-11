extends Node
## Spieldaten, Spielstand und Einstellungen (Autoload "Data").

const VERSION := "1.00001"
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
	{"ammo": 50, "sp": 0, "med": 0, "cost": null},
	{"ammo": 100, "sp": 50, "med": 1, "cost": {"s": 15, "e": 5, "k": 1}},
	{"ammo": 200, "sp": 100, "med": 2, "cost": {"s": 25, "e": 10, "k": 2}},
	{"ammo": 300, "sp": 150, "med": 3, "cost": {"s": 40, "e": 16, "k": 4}},
	{"ammo": 400, "sp": 200, "med": 4, "cost": {"s": 60, "e": 24, "k": 6}},
	{"ammo": 500, "sp": 250, "med": 5, "cost": {"s": 80, "e": 32, "k": 9}},
]

## Spielstand-Version: steigt, wenn der Fortschritt einmalig zurückgesetzt werden soll
const SAVE_VER := 3
const KEEP_ON_RESET := ["snd", "mus", "voice", "rb", "af", "ts", "aa", "q"]

func ausr() -> Dictionary:
	return AUSR[clampi(int(S.get("ausr", 0)), 0, AUSR.size() - 1)]
const LV_HP := 15
const LV_ST := 20

const WP := {
	"rf": {"id": "rf", "n": "Startgewehr „Rost“", "d": "Einzelschuss – jeder Schuss ein Abzug", "rate": 0.3, "dmg": 14, "pel": 1, "spr": 0.012, "mag": 10, "rel": 2.0, "kick": 0.03, "shake": 2.2, "zoom": 0.35, "spd": 1100.0, "range": 1000.0, "mz": 23.0, "cost": null, "mech": "", "mechD": 0.0, "semi": true, "am": "n"},
	"ar": {"id": "ar", "n": "Sturmgewehr „Ferro“", "d": "Vollautomatisch, vielseitig – ersetzt das Startgewehr", "rate": 0.088, "dmg": 7, "pel": 1, "spr": 0.022, "mag": 30, "rel": 1.8, "kick": 0.012, "shake": 1.4, "zoom": 0.3, "spd": 950.0, "range": 900.0, "mz": 20.5, "cost": {"s": 15, "e": 6, "k": 1}, "mech": "", "mechD": 0.0, "am": "n"},
	"smg": {"id": "smg", "n": "MP „Hornisse“", "d": "Sehr schnell, kurze Reichweite", "rate": 0.07, "dmg": 6, "pel": 1, "spr": 0.045, "mag": 40, "rel": 1.5, "kick": 0.008, "shake": 0.9, "zoom": 0.22, "spd": 850.0, "range": 600.0, "mz": 12.5, "cost": {"s": 10, "e": 4, "k": 0}, "mech": "", "mechD": 0.0, "am": "s"},
	"sg": {"id": "sg", "n": "Schrotflinte „Brecher“", "d": "8 Kugeln, stark auf kurze Distanz", "rate": 0.85, "dmg": 8, "pel": 8, "spr": 0.09, "mag": 6, "rel": 2.4, "kick": 0.07, "shake": 5.0, "zoom": 0.18, "spd": 800.0, "range": 380.0, "mz": 23.0, "cost": {"s": 18, "e": 6, "k": 2}, "mech": "pump", "mechD": 0.38, "am": "s"},
	"sn": {"id": "sn", "n": "Präzisionsgewehr „Falke“", "d": "Hoher Schaden, Zielfernrohr", "rate": 1.2, "dmg": 65, "pel": 1, "spr": 0.003, "mag": 5, "rel": 2.6, "kick": 0.09, "shake": 6.0, "zoom": 0.62, "spd": 1700.0, "range": 1600.0, "mz": 29.0, "cost": {"s": 25, "e": 10, "k": 5}, "mech": "bolt", "mechD": 0.52, "am": "s"},
}
const WP_ORDER := ["rf", "ar", "smg", "sg", "sn"]
## Munitionsarten: normale Patronen (Start- und Sturmgewehr) und Sondermunition (alle anderen)
const AM_N := {"n": "Patronen", "s": "Sondermunition"}

## Waffen der anderen Läufer
const HW := {
	"ar": {"rate": 0.16, "burst": 5, "pause": 1.0, "dmg": 7, "pel": 1, "spr": 0.06},
	"smg": {"rate": 0.1, "burst": 7, "pause": 1.1, "dmg": 5, "pel": 1, "spr": 0.08},
	"sg": {"rate": 1.1, "burst": 1, "pause": 0.0, "dmg": 5, "pel": 6, "spr": 0.1},
}

const STORY := [
	{"t": "Der Himmel fiel", "need": 0, "p": [
		"Niemand weiß mehr genau, an welchem Tag es begann. Die Alten erzählen von einem Sommer, in dem plötzlich Lichter über den Hügeln standen. Erst wenige, dann Hunderte. Sie hielten sie für Satelliten, für ein Manöver, für ein Wunder.",
		"Dann kamen die Maschinen herunter. Weiß, still und ohne Gesicht. Sie griffen nicht an wie eine Armee. Sie nahmen einfach. Stromleitungen, Fabriken, Fahrzeuge, alles, was Energie trug, wurde zerlegt und davongetragen. Wer sich in den Weg stellte, wurde zur Seite geräumt wie ein Stein.",
		"Innerhalb eines Jahres waren die Städte leer. Die Menschen, die übrig blieben, gingen dorthin, wo die Maschinen sie nicht suchten: unter die Erde."]},
	{"t": "Tiefstadt", "need": 0, "p": [
		"Tiefstadt war früher ein Netz aus U-Bahn-Tunneln, Kellern und Schutzbunkern. Heute leben hier ein paar tausend Menschen zwischen Kabelsträngen, Rohren und Lampen, die nie ganz ausgehen.",
		"Unten gibt es keinen Himmel und kein Wetter, nur das Summen der Generatoren. Alles wird geflickt, nichts wird weggeworfen. Eine Schraube kann über ein Abendessen entscheiden, eine Platine über einen Winter.",
		"Schrott ist die Währung von Tiefstadt. Und Schrott liegt oben.",
		"Und es gibt Hoffnung. Die Ingenieurin Mara Voss hat in alten Militärplänen einen Sender gefunden, der einen elektromagnetischen Impuls aussenden kann, stark genug, um jede Maschine an der Oberfläche auf einen Schlag abzuschalten. Sechs Bauteile fehlen ihr noch. Die Ernter haben sie eingesammelt und bewachen sie, jedes in der Mitte eines anderen Gebiets.",
		"Jedes Teil muss nach Tiefstadt. Erst dann ist ein Gebiet geschafft und Mara schickt die Läufer weiter."]},
	{"t": "Die ersten Läufer", "need": 1, "p": [
		"Die ersten, die wieder hinaufgingen, taten es aus Hunger. Sie kletterten durch Lüftungsschächte, rannten durch die Ruinen, griffen, was sie tragen konnten, und rannten zurück. Viele kamen nicht wieder.",
		"Aus diesen Verzweifelten wurde mit der Zeit ein Beruf. Man nannte sie Läufer, weil Laufen alles war, was zwischen ihnen und den Maschinen stand. Sie lernten, die alten Lastenaufzüge wieder in Gang zu bringen, und sie lernten, dass jeder Aufzugsruf die Maschinen anlockt.",
		"Unter Läufern gibt es nur eine Regel, die jeder kennt: Was du oben findest, gehört dir erst, wenn du unten bist."]},
	{"t": "Die Ernter", "need": 2, "p": [
		"Die Läufer nennen die Maschinen Ernter. Sie jagen nicht aus Hass. Sie ernten: Kabel, Motoren, Akkus, alles, was einmal Strom getragen hat. Wer wen geschickt hat, weiß niemand.",
		"Es gibt die kleinen Flieger, die Wespen, die in Schwärmen kreisen und jeden Lufthauch zu bemerken scheinen. Und es gibt die Wächter, vierbeinige Kolosse, die langsam durch die Straßen stapfen und ganze Häuserblöcke bewachen.",
		"In jeder Maschine sitzt ein Kern, warm und schwach leuchtend, wie ein Herz aus Glas. Ein einziger Glutkern hält einen Generator in Tiefstadt eine Woche am Laufen. Deshalb jagen die Läufer die Maschinen, obwohl sie es besser wissen sollten."]},
	{"t": "Die Werkbank", "need": 4, "p": [
		"Die Werkbank am Ende des alten Bahnsteigs gehört Mara Voss. Sie war Ingenieurin, bevor der Himmel fiel, und sie ist die Einzige in Tiefstadt, die aus einem Glutkern etwas anderes machen kann als Licht.",
		"Von ihr stammen die Waffen der Läufer. Das Sturmgewehr „Ferro“ trägt den Namen des ersten Läufers, der mit einem Kern zurückkam. Die anderen hat sie nach Tieren benannt, die es oben nicht mehr gibt: Hornisse, Falke.",
		"Mara stellt keine Fragen, woher das Material kommt. Sie sagt nur jedes Mal dasselbe, wenn ein Läufer zum Aufzug geht: „Bring es zurück. Und dich auch.“"]},
	{"t": "Das Signal", "need": 6, "p": [
		"Seit einigen Wochen verhalten sich die Ernter anders. Die Wespen fliegen tiefer, die Wächter bleiben länger an einem Ort. Manche Läufer schwören, dass die Maschinen sie beobachten, statt sie nur zu jagen.",
		"Und dann ist da das Signal. Ein kurzer, regelmäßiger Ton, den die alten Funkgeräte in Tiefstadt nachts auffangen. Er kommt von oben, aus einer Richtung, in die noch kein Läufer gegangen ist.",
		"Mara hat das Signal entschlüsselt. Es ist die Stimme, mit der sich die Ernter verständigen, ein einziger Takt für alle Maschinen. Genau auf dieser Frequenz wird ihr Sender den Impuls schicken.",
		"Deshalb bewachen die Maschinen die Senderteile so eisern. Sie wissen, was die Läufer bauen. Wer ein Teil aufhebt, hat sofort jede Drohne im Umkreis am Hals. Und wer damit fällt, verliert es: Die Ernter tragen es zurück an seinen Platz.",
		"„Sechs Teile“, sagt Mara. „Dann schalten wir sie ab. Alle.“"]},
]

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
	"xHunt": ["Stirb!", "Da bist du ja!", "Gib auf, Läufer!", "Lauf ruhig, ich krieg dich!", "Stirb endlich!"],
	"xSearch": ["Wo steckst du?", "Ich weiß, dass du hier bist.", "Komm raus!", "Versteck dich nur."],
	"xHit": ["Argh! Das wirst du bereuen!", "Verdammt!", "Du kleiner Mistkerl!"],
	"fHurt": ["Ich bin getroffen!", "Die erwischen mich!", "Hilf mir!"],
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

func cost(l: int) -> Dictionary:
	return {"s": 12 + l * 10, "e": 3 + l * 5, "k": l * 3}

func value(p: Dictionary) -> int:
	return int(p.s + p.e * 3 + p.k * 8)

func r_lvl() -> int:
	var n := 1
	for c in STORY:
		if c.need > 0 and S.ok >= c.need:
			n += 1
	return n

func max_lvl() -> int:
	var n := 1
	for c in STORY:
		if c.need > 0:
			n += 1
	return n

## Senderteile: in jedem Gebiet liegt eines in der Kartenmitte. Erst wenn es nach Tiefstadt
## gebracht wurde, ist das Gebiet geschafft und das nächste wird zum Einsatzgebiet.
const PARTS := [
	{"n": "Antenne", "d": "Ausziehbare Richtantenne"},
	{"n": "Spule", "d": "Kupferspule für die Hochspannung"},
	{"n": "Kondensatorbank", "d": "Speichert die Ladung für den Impuls"},
	{"n": "Frequenzmodul", "d": "Trifft die Frequenz der Ernter"},
	{"n": "Energiezelle", "d": "Glutkern-Zelle mit enormer Ladung"},
	{"n": "Steuerkern", "d": "Löst den Impuls aus"},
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

## Schaden der Maschinen: +10 % je Rang
func dmg_mul() -> float:
	return 1.0 + 0.1 * rank()

## Angriffslust der Maschinen: schneller misstrauisch, länger auf der Jagd, schnelleres Feuer
func aggr() -> float:
	return 1.0 + 0.15 * rank()

## Sieg: neuer Durchgang mit höherem Rang. Fortschritt zurück, Einstellungen und Protokoll bleiben.
func new_round() -> void:
	var d := default_state()
	for k in KEEP_ON_RESET + ["log", "seen"]:
		if S.has(k):
			d[k] = S[k]
	d.rank = rank() + 1
	S = d
	S.map = cur_map()
	save()

## Zeitlimit eines Raids in Sekunden (danach fällt die Bombe)
const RAID_T := 600.0

func quality() -> String:
	if S.get("q", "") != "":
		return S.q
	return "hoch"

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
		"ziel": "waffe", "ausr": 0, "key": 0, "raids": 0, "ok": 0, "own": ["rf"], "load": ["rf", null], "sv": SAVE_VER, "snd": true,
		"map": 0, "parts": [0, 0, 0, 0, 0, 0], "rank": 0, "seen": [], "log": [], "rb": "normal", "af": true, "ts": "normal", "aa": "", "voice": true, "mus": true, "q": ""}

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
	if typeof(S.load) != TYPE_ARRAY or S.load.size() < 2:
		S.load = ["rf", null]
	S.map = cur_map()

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
