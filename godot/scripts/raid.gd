extends Node3D
## Ein Raid: 3D-Welt, Ernter, andere Läufer, Waffen, Ausgänge.
## Logik 1:1 aus der Web-Fassung (index.html) übernommen.
## Koordinaten: x/y = Boden (y entspricht Godot-z), h = Höhe.

signal ended(ok: bool, title: String, txt: String)
signal pause_req(on: bool)

## Kartengröße (Kantenlänge in Einheiten, 1 m = 27,6), je Gebiet aus Data.MAPS
var W := 2200.0
var RAILS: Array = []
const TS := {"langsam": 0.7, "normal": 1.0, "schnell": 1.45}

# ---------- Datentypen ----------
class Wall:
	var x := 0.0
	var y := 0.0
	var w := 0.0
	var h := 0.0
	var hgt := 0.0
	var car := false
	var wagon := false
	var mast := false
	var tip := 0
	## Unterkante (Decken, Türstürze); 0 = steht am Boden
	var y0 := 0.0
	## Teil eines begehbaren Hauses (keine eigene Darstellung)
	var part := false
	## Hindernis für Fass, Fels oder Panzersperre (unsichtbar, nicht auf der Karte)
	var prop := false
	## Busch: hält Läufer auf, aber nicht Kugeln und Blicke
	var soft := false
	## Geschossdecke: hält Sicht und Kugeln auf, schiebt aber niemanden zur Seite
	var flr := false
	## Abfragemarke für das Wandraster (jede Wand nur einmal je Abfrage)
	var qs := 0

class Crate:
	var x := 0.0
	var y := 0.0
	## Höhe über dem Gelände (Kisten in oberen Stockwerken und auf dem Turm)
	var h := 0.0
	var lvl := -1
	var lk := 0
	var rare := false
	var open := false
	var prog := 0.0
	var sack := false
	var bag := {}
	var node: Node3D
	var lid: MeshInstance3D
	var st: MeshInstance3D
	var done := false

class Lift:
	var n := ""
	var t := ""
	var x := 0.0
	var y := 0.0
	var prog := 0.0
	var at := 0.0
	var on := false
	var mat: StandardMaterial3D
	var bm: StandardMaterial3D
	var bc: StandardMaterial3D

class Ent:
	## feste Nummer (im Koop auf allen PCs gleich) und verfolgter Spieler
	var id := 0
	var tq: Player = null
	var net_fl := false
	var say_net := 0
	# Glättung beim Gast
	var fx0 := 0.0
	var fy0 := 0.0
	var fh0 := 0.0
	var ntx := 0.0
	var nty := 0.0
	var nth := 0.0
	var nfa := 0.0
	var it := 1.0
	var acc := 0.0
	var x := 0.0
	var y := 0.0
	var h := 0.0
	var t := "d"
	var hp := 0.0
	var mx := 0.0
	var r := 16.0
	var st := "patrol"
	var aw := 0.0
	var vis := 0.0
	var fa := 0.0
	var lx := 0.0
	var ly := 0.0
	var cd := 0.0
	var alert := 0.0
	var tx := 0.0
	var ty := 0.0
	var spd := 0.0
	var vx := 0.0
	var vy := 0.0
	var th := 0.0
	var see_t := 0.0
	var lost := 0.0
	var s_t := 0.0
	var ot := 0.0
	var ht := 0.0
	var htg: Ent = null
	var mark := 0.0
	var node: Node3D
	var em: StandardMaterial3D
	var cone_m: ShaderMaterial
	var legs: Array = []
	var rot: Array = []
	var burst := 0
	var aim: Node3D
	# Läufer
	var disp := ""
	var n := ""
	var w := "ar"
	var rev := false
	var bag := {}
	var vi := 0
	var vp := 0.0
	# Schadensmodell
	var plates: Array = []
	var p_off := 0
	var ov: Array = []
	var fl := false
	var dlv := 0
	var smoke: CPUParticles3D
	var fire: CPUParticles3D
	var spk_t := 0.0
	var limp := 1.0
	var climb := 0.0
	# Bewaffnung: Drohnen "laser" / "rakete" / "flamme"; Läufer und Koloss MG + Raketen
	var wv := ""
	var chg := 0.0
	var lz := Vector3.ZERO
	var lz_node: MeshInstance3D
	var fl_ps: CPUParticles3D
	var fl_snd: AudioStreamPlayer3D
	var fl_dir := 0.0
	var fl_on := false
	var rk_t := 0.0
	var rk_n := 0
	var mg_n := 0
	# Angriff der Reihe nach (nur Drohnen): hat einen Angriffsplatz, wie lange noch, für wen, Pause danach
	var slot := false
	var slot_t := 0.0
	var slot_q: Player = null
	var rest := 0.0
	var gx := -1.0   # Wachposten (Senderteil): >= 0 = Drohne bleibt in der Nähe
	var gy := 0.0
	var mg_snd: AudioStreamPlayer3D
	var mg_idle := 0.0
	var mz: Node3D
	var clt := 0.0
	var stk := 0.0
	var sx := 0.0
	var sy := 0.0
	var cone: MeshInstance3D
	var vr := 0.0
	var cl: Array = []
	var side := 1.0
	var scan := 0.0
	var arc: Ent = null
	var hit := 0.0
	var str_t := 0.0
	var strv := 1.0
	var c: Crate = null
	var lt := 0.0
	var has_w := false
	var wx := 0.0
	var wy := 0.0
	var bc := 0
	var say_t := 0
	var lab: Label3D
	var dead_t := -1.0
	var jm: ShaderMaterial
	var run: Runner
	var px := 0.0
	var py := 0.0
	var wk := 0.0
	var lk := ""

class Bul:
	var x := 0.0
	var y := 0.0
	var h := 0.0
	var vx := 0.0
	var vy := 0.0
	var vh := 0.0
	var dmg := 0.0
	var mine := false
	var life := 1.4
	var team := "a"
	var ox := 0.0
	var oz := 0.0
	var src: Ent = null
	var node: MeshInstance3D
	var wz := false
	## Kugel eines anderen PCs: nur Darstellung, außer gegen den eigenen Spieler
	var gh := false
	## eigene Kugel, deren Treffer schon beim Abdrücken entschieden wurde: nur Leuchtspur
	var tr := false

class Part:
	var node: MeshInstance3D
	var vx := 0.0
	var vy := 0.0
	var vz := 0.0
	var life := 0.0

## Rakete der Ernter: fliegt, lenkt kurz nach, explodiert bei Berührung
class Rkt:
	var x := 0.0
	var y := 0.0
	var h := 0.0
	var v := Vector3.ZERO
	var life := 4.0
	var home := 1.3
	var dmg := 24.0
	var node: Node3D
	var sm: CPUParticles3D
	var src
	var tq: Player
	var pl := false   ## Rakete eines Spielers (Raketenwerfer): fliegt gerade zum Ziel
	var mine := false ## eigene Rakete: nur dieser PC rechnet den Schaden
	var rad := 0.0

## Trümmerteil oder Wrack: fällt, dreht sich, bleibt liegen, raucht
class Deb:
	var node: Node3D
	var v := Vector3.ZERO
	var w := Vector3.ZERO
	var life := 20.0
	var rest := false
	var off := 1.0
	var sm: Array = []
	var smoke_t := 0.0
	var boom := false

## Ein Mensch im Raid: der eigene Spieler oder (im Koop) ein Mitspieler
class Player:
	var id := 1
	var name := ""
	var slot := 0
	var jz := 0.0
	var el := 0.0
	var vx := 0.0
	var vy := 0.0
	var spr := false
	var mov := false
	var bush := false
	var beam := false
	## am Boden (kann aufgerichtet werden); out: 0 im Raid, 1 entkommen, 2 tot
	var down := false
	var out := 0
	var cur_id := "rf"
	var part := false
	# nur Mitspieler: Darstellung und Glättung
	var node: Node3D
	var run: Runner
	var gun: Node3D
	var gun_id := ""
	var mf_t := 0.0
	var mf: MeshInstance3D
	var fx0 := 0.0
	var fy0 := 0.0
	var tx := 0.0
	var ty := 0.0
	var tel := 0.0
	var tjz := 0.0
	var tang := 0.0
	var tpitch := 0.0
	var it := 1.0
	var idur := 0.06
	var cr := 0.0
	var spd_a := 0.0
	var seen := false
	## Schritt-Takt und Sprung-Erkennung für Klänge der Mitspieler
	var st_t := 0.0
	var air := false
	func act() -> bool:
		return not down and out == 0 and not beam
	## Augenhöhe, auf die Ernter zielen
	func ph() -> float:
		return (22.0 if crouch else 42.0) + jz + el
	var x := 0.0
	var y := 0.0
	var pitch := -0.08
	var ang := 0.0
	var hp := 100.0
	var mx := 100.0
	var spd := 165.0
	var dm := 1.0
	var hit := 0.0
	var crouch := false

# ---------- Zustand ----------
var M: Dictionary
var sa := 1.0    ## Fläche der Karte im Verhältnis zu „Normal“
var af0 := 1.0   ## Fläche bei „Normal“ im Verhältnis zu 2200²
var p := Player.new()
## Koop: Helfer mit Mitspielern und Abgleich (null = Einzelspieler)
var co: Node = null
## rechnet dieser PC die Welt (Einzelspieler oder Gastgeber)?
var auth := true
## PvP: jeder gegen jeden, dazu die Ernter wie im Raid. Wer das Senderteil durch einen Ausgang bringt, gewinnt.
var pvp := false
var nomach := false   ## PvP ohne Maschinen und andere Menschen (vom Gastgeber gewählt, gilt auf allen PCs)
## Spieler, die Ernter und Läufer gerade angreifen können
var tgts: Array = []
var nobody := Player.new()
var map_i := 0
var map_seed := 0
## Felsen (für Tests und Bilder)
var rock_list := []
var tree_list := []  # für Tests (Bilder)
## Start-Einstellungen vom Gastgeber: {map, seed, rank, ids}
var cfg := {}
var _eid := 0
var hp_k := 1.0
## Senderteil ist vom Sockel (egal, wer es trägt)
var part_gone := false
var rev_prog := 0.0
var rev_who: Player = null
var t := 0.0
var sta_max := 100.0
var sta := 100.0
var sta_d := 0.0
var exh := false
var spr_t := false
var spr := false
var slots: Array = []
var cur := 0
var ammo := {}
var rel_t := 0.0
var shake := 0.0
var beep := 0.0
var ads := 0.0
var ads_t := false
var ads_prev := false
var ads_t0 := 0.0
const HEAL_T := 1.2   ## Dauer eines Verbands in Sekunden
var heals := 1
var heals_used := 0
var res := 0        ## Patronen im Rucksack (ohne geladene Magazine)
var res_s := 0      ## Sondermunition im Rucksack
var semi_lock := false
var no_ammo_t := 0.0
var heal_t := 0.0
var walls: Array[Wall] = []
var crates: Array[Crate] = []
var en: Array[Ent] = []
var hu: Array[Ent] = []
var bul: Array[Bul] = []
var fxl: Array = []
var parts: Array[Part] = []
var debs: Array[Deb] = []
var rkts: Array[Rkt] = []
var beams: Array = []
var _mf_m: StandardMaterial3D
var imp_t := 0.0
var burn_snd := 0.0
var dnum: Array = []
var hb_t := 0.0
var pvx := 0.0
var pvy := 0.0
var _ppx := 0.0
var _ppy := 0.0
var heal_fx := 0.0
var beam_t := 0.0
var beam_n: Node3D
var beam_m: Array = []
var beam_ov: StandardMaterial3D
var beam_bp := 0.0
const BEAM_T := 2.0
# Atombombe nach Ablauf der Raidzeit
const NUKE_T := 9.0
var nuke_t := 0.0
var nuke_n: Node3D
var nuke_c := Vector3.ZERO
var nuke_bomb: Node3D
var nuke_parts := {}
var nuke_hit := false
## Senderteil: liegt in der Kartenmitte, bewacht von Drohnen; carry = trägt der Läufer
var part_p := Vector2.ZERO
var part_n: Node3D
var part_core: Node3D
var part_pillar: MeshInstance3D
var part_light: OmniLight3D
var part_prog := 0.0
var carry := false
var part_banner := 0.0
## Freigabe: zerstörte Maschinen in diesem Raid (große Ernter zählen 2; im Koop die ganze Gruppe)
var gate_pts := 0
var gate_banner := 0.0
var part_pm: Array = []   ## Materialien der Lichtsäule (gesperrt gelb, frei blau)
## Aufgabe des Gebiets (scripts/raid_auf.gd); null im PvP
var auf: Node = null
var _auf0 := {}
## Sieg: EMP-Sequenz
const EMP_T := 17.0
var emp_t := 0.0
var emp_n: Node3D
var emp_fx := {}
var won := false
var warn_lvl := 0
var tick_s := -1
var heal_tick := 0.0
var heal_acc := 0.0   ## schon geheilte, noch nicht angezeigte Lebenspunkte
var heal_ps: CPUParticles3D
var hb2 := 0.0
var _smk_m: StandardMaterial3D
var _fire_m: StandardMaterial3D
var _flash_m: StandardMaterial3D
var lifts: Array[Lift] = []
var gen := {"x": 1100.0, "y": 1100.0, "prog": 0.0}
var pouch := {"s": 0, "e": 0, "k": 0}
var has_key := false
var found_key := false
var used_key := false
var cd := 0.0
var alarm := 0.0
var rein := 0.0
var over := false
var paused := false
var at: Lift = null
var exit_l := ""
var kills := 0
var pk := 0
var stl := 0
var aa_t = null   ## Ziel der Zielhilfe: Ent oder (PvP) ein anderer Spieler
var aim_lock := false
var tap_fire := false
var tap_at := 0
var bushes: Array = []
## Grundrisse aller Gebäude (Rect2), auch der begehbaren
var houses: Array = []
var dmg_list: Array = []
var dmg_f := 0.0
var hm := 0.0
var hm_k := 0.0
var flash := 0.0
var cr := 0.0
var sp2 := 0.0
var mov := 0.0
var walk := 0.0
var lpx := 0.0
var lpy := 0.0
var br_t := 0.0
var step_t := 0.0
## Abstand der Schritte in Sekunden: Gehen, Rennen, Schleichen
const STEP_T := 0.44
const STEP_T_SPR := 0.31
const STEP_T_CR := 0.62
var say_t := 0
var src_now: Ent = null
var g_on := false
var quit_arm := 0
var unpause_t := 0.0
var _fired_frame := false
var _phit := false
var pv_speed := 0.0
## Sprung: Höhe über dem Boden, Steiggeschwindigkeit
var jz := 0.0
var jv := 0.0
var jump_cd := 0.0
var t_jump := false
## Sprung-Puffer (kurz vor der Landung gedrückt zählt), Kanten-Gnade beim Herunterlaufen,
## Landewippen der Kamera und weicher Übergang der Sprunghaltung
var jump_buf := 0.0
var coyote_t := 0.0
var land_t := 0.0
var land_amp := 0.0
var air_a := 0.0
## Markieren: Infotafel zum anvisierten Ziel
var scan_info := {}
var scan_t := 0.0
var scan_cd := 0.0
var rb_prev := false
const JUMP_V := 160.0
const GRAV := 720.0
## Sprung: steigt weich, schwebt kurz oben, fällt zügig
const JUMP_G_UP := 600.0
const JUMP_G_DOWN := 1000.0
const JUMP_BUF := 0.15
const COYOTE := 0.12
const LAND_T := 0.24

# Eingabe
var mouse_d := Vector2.ZERO
var mouse_down := false
var mouse_ads := false
var mv = null   ## Touch links (Laufen)
var am = null   ## Touch rechts (Umsehen)

# 3D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var world: Node3D
var pm: Node3D
var pmat: ShaderMaterial
var rig := {}
var prun: Runner
var gun_node: Node3D
var mf: MeshInstance3D
var pl: OmniLight3D
var mast_l: StandardMaterial3D
var gm: StandardMaterial3D
var hum: AudioStreamPlayer3D
var hud: Control
var post: ColorRect
var hi := true
## Grafikstufe: 0 Niedrig · 1 Mittel · 2 Hoch · 3 Ultra
var ql := 2
var lo := false
var ultra := false
var _mats := {}
var _bm_tr: BoxMesh
var _bm_eb: BoxMesh
var _bm_sp: BoxMesh
var _m_tr: StandardMaterial3D
var _m_eb: StandardMaterial3D
var _sp_m := {}
var _beam_sh: Shader
var spots: Array[SpotLight3D] = []
var G := {}

# ---------- Hilfen ----------
static func rnd(a: float, b: float) -> float:
	return randf_range(a, b)

static func ri(a: int, b: int) -> int:
	return randi_range(a, b)

static func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

static func hyp3(a: float, b: float, c: float) -> float:
	return sqrt(a * a + b * b + c * c)

static func wrapa(a: float) -> float:
	return atan2(sin(a), cos(a))

func dist_p(o) -> float:
	return hyp(o.x - p.x, o.y - p.y)

static func pick(a: Array):
	return a[randi_range(0, a.size() - 1)]

func now_ms() -> int:
	return Time.get_ticks_msec()

func cur_w() -> Dictionary:
	return Data.WP[slots[cur]]

func touch_ui() -> bool:
	return Data.touch_dev and not Sfx.pad_on

# ---------- Aufbau ----------
## Zufall auf den Startwert der Karte setzen. Vor jedem Abschnitt, der Hindernisse setzt,
## damit im Koop alle dieselbe Karte haben – auch bei unterschiedlicher Grafikstufe.
func _rs(k: int) -> void:
	seed(hash(map_seed * 31 + k))

func _ready() -> void:
	nobody.x = -1e5
	nobody.y = -1e5
	map_i = int(cfg.get("map", Data.S.map))
	map_seed = int(cfg.get("seed", randi()))
	Data.raid_rank = int(cfg.get("rank", -1))
	Data.raid_stufe = int(cfg.get("stufe", -1))
	# Aufgabe: Fortschritt aus früheren Raids (im Koop der des Gastgebers)
	var a0 = cfg.get("auf", null)
	if typeof(a0) != TYPE_DICTIONARY:
		a0 = Data.auf_start(map_i, Data.STUFEN.find(Data.mach_stufe()))
	gate_pts = maxi(0, int(a0.get("k", 0)))
	_auf0 = a0
	if cfg.has("ids"):
		co = preload("res://scripts/raid_coop.gd").new()
		co.R = self
		auth = Net.is_host
		hp_k = co.hp_scale(cfg.ids.size())
		pvp = bool(cfg.get("pvp", false))
		nomach = pvp and bool(cfg.get("nomach", false))
		add_child(co)
	else:
		Net.klog("Solo-Raid lädt: Gebiet %d, Startwert %d" % [map_i, map_seed])
	M = _stufe_map(Data.MAPS[map_i], Data.mach_stufe())
	W = float(M.get("W", 2200.0))
	Net.klog("Schwierigkeit: %s, Kantenlänge %d" % [Data.mach_stufe().n, int(W)])
	RAILS = [0.19 * W, 0.345 * W, 0.655 * W, 0.81 * W]
	gen.x = W / 2
	gen.y = W / 2
	ql = Data.qlvl()
	Props.smooth = Gfx.foto
	hi = ql >= 2
	lo = ql == 0
	ultra = ql == 3
	_rs(1)
	_setup()
	if not pvp:
		_rs(77)
		auf = preload("res://scripts/raid_auf.gd").new()
		auf.R = self
		add_child(auf)
		auf.setup(_auf0)
	if nomach:
		# erst nach dem Aufbau entfernen, damit der Zufall und damit die Karte bei allen gleich bleibt
		en.clear()
		hu.clear()   # auch keine anderen Menschen (Greg, 1.00075)
	if pvp:
		_pvp_setup()
		Sfx.pvp_music_start()
	_finish_lvls()
	Net.klog("Grundriss fertig")
	_rs(2)
	_build3d()
	Net.klog("3D-Welt fertig")
	_build_part()
	if auf:
		auf.build3d()
	_tower_mesh()
	_lod(world)
	# Kisten sind fest (auch in oberen Stockwerken; Beutel nicht)
	for c in crates:
		if not c.sack:
			_prop_wall(c.x, c.y, 13.0, 13.0, c.h + 21.0, c.h)
	# Karte steht: ab hier wieder echter Zufall
	randomize()
	if co:
		co.built()
	tgts = [p]
	hud = preload("res://scripts/raid_hud.gd").new()
	hud.raid = self
	var cl := CanvasLayer.new()
	cl.layer = 2
	add_child(cl)
	hud.theme = UI.theme
	cl.add_child(hud)
	# Ausrüstung: Patronen und Verbände nach Stufe; die Magazine werden aus dem Vorrat geladen
	var A := Data.ausr()
	if pvp:
		A = {"ammo": Data.PVP_AMMO, "sp": Data.PVP_SP, "med": Data.PVP_MED}
	_kit(A)
	hum = AudioStreamPlayer3D.new()
	hum.stream = Sfx.streams.get("hum")
	hum.unit_size = 400.0
	hum.max_distance = 600.0
	hum.volume_db = -80
	add_child(hum)
	if Data.S.snd and hum.stream:
		hum.play()

func _exit_tree() -> void:
	Sfx.pvp_music_stop()
	Data.raid_rank = -1
	Data.raid_stufe = -1

## Patronen, Sondermunition und Verbände ausgeben; die Magazine werden aus dem Vorrat geladen
func _kit(A: Dictionary) -> void:
	heals = int(A.med)
	var pool := {"n": int(A.ammo), "s": int(A.sp)}
	for id in slots:
		var k: String = Data.WP[id].get("am", "n")
		var per: int = int(Data.WP[id].get("per", 1))
		var m: int = mini(Data.WP[id].mag, pool[k] / per)
		ammo[id] = m
		pool[k] -= m * per
	res = pool.n
	res_s = pool.s

# ---------- PvP ----------
## Karte, Ernter und Senderteil wie im Raid (gleicher Startwert = gleiche Karte bei allen).
## Alle Spieler bekommen dieselben Werte, egal wie weit sie im Spiel sind.
func _pvp_setup() -> void:
	has_key = false
	slots = ["ar", Data.pvp_slot2()]
	p.mx = Data.PVP_HP
	p.hp = p.mx
	p.spd = 165.0
	p.dm = 1.0
	sta_max = 140.0
	sta = sta_max

## Freier Platz zum (Wieder-)Aufstehen, möglichst weit weg von allen anderen Spielern
func pvp_spot() -> Vector2:
	var best := Vector2(W / 2, W / 2)
	var bd := -1.0
	for i in 40:
		var q := spot(450.0, part_p)
		var d := 1e9
		if co:
			for m in co.mates:
				if m.out == 0 and not m.down:
					d = minf(d, q.distance_to(Vector2(m.x, m.y)))
		if d > bd:
			bd = d
			best = q
		if d > 900.0:
			break
	return best

## Aufstehen nach dem Ausschalten: neuer Platz, volles Leben, volle Munition
func pvp_respawn() -> void:
	var q := pvp_spot()
	p.x = q.x
	p.y = q.y
	p.ang = atan2(W / 2 - q.y, W / 2 - q.x)
	p.pitch = -0.08
	p.down = false
	p.hp = p.mx
	p.hit = 0.0
	sta = sta_max
	exh = false
	el = 0.0
	jz = 0.0
	jv = 0.0
	vault_t = 0.0
	falling = false
	fall_v = 0.0
	heal_t = 0.0
	rel_t = 0.0
	cd = 0.3
	_kit({"ammo": Data.PVP_AMMO, "sp": Data.PVP_SP, "med": Data.PVP_MED})
	lpx = p.x
	lpy = p.y
	_ppx = p.x
	_ppy = p.y
	pvx = 0.0
	pvy = 0.0
	if prun:
		prun.revive()
	Sfx.play("heal")

## Kiste im PvP: füllt Munition und Verbände auf (jeder kann jede Kiste einmal öffnen)
func _pvp_loot(c: Crate) -> void:
	var y := c.y
	var n: int = mini(ri(30, 60), maxi(0, Data.PVP_AMMO - res))
	if n > 0:
		res += n
		fx(c.x, y, "+%d Patronen" % n, "#f2c94c")
		y -= 20
	var n2: int = mini(ri(10, 20), maxi(0, Data.PVP_SP - res_s))
	if n2 > 0:
		res_s += n2
		fx(c.x, y, "+%d Sondermunition" % n2, "#f5a23a")
		y -= 20
	if heals < Data.PVP_MED + 1:
		heals += 1
		fx(c.x, y, "+1 Verband", "#5fe08a")

## Runde vorbei: Rangliste zeigen. Am Spielstand ändert sich nichts.
func pvp_end(rows: Array, winner := 0, wname := "", how := 1) -> void:
	if over:
		return
	over = true
	Sfx.hush()
	Sfx.pvp_music_stop()
	if hum:
		hum.stop()
	_ar_sound(false)
	var txt := ""
	for i in rows.size():
		var r: Dictionary = rows[i]
		txt += "%d. %s  ·  %d %s  ·  %d-mal gefallen\n" % [i + 1, r.n, r.k, "Abschuss" if int(r.k) == 1 else "Abschüsse", r.d]
	# Gewonnen hat, wer das Senderteil hinausgebracht hat; sonst niemand (Abschüsse nur zur Ehre)
	var win := winner != 0 and winner == Net.me
	var wn := winner
	var title := "Sieg!" if win else ("Niederlage" if wn != 0 else "Kein Sieger")
	var head := ""
	if win:
		head = "Du hast das Senderteil hinausgebracht!\n\n" if how == 1 else "Du hast alle Gegner ausgeschaltet!\n\n"
	elif wn != 0:
		head = ("%s hat das Senderteil hinausgebracht.\n\n" if how == 1 else "%s hat alle Gegner ausgeschaltet.\n\n") % wname
	else:
		head = "Niemand hat gewonnen.\n\n"
	txt = head + "Abschüsse:\n" + txt
	if win:
		Sfx.play("win")
	Sfx.rumble(0.4 if win else 0.2, 0.5, 500)
	txt += "\nPvP zählt nicht für den Fortschritt: Beute, Ausrüstung und Senderteile bleiben, wie sie waren."
	mv = null
	am = null
	mouse_down = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ended.emit(win, title, txt)

## Gebiet für die gewählte Schwierigkeit: größere Karte, dazu mit der Fläche mehr Häuser,
## Autos und Kisten; Maschinen nach ST.en, Beute nach ST.loot. Bewuchs und Felsen: sa in _build3d.
func _stufe_map(base: Dictionary, ST: Dictionary) -> Dictionary:
	var m := base.duplicate(true)
	var w: float = ST.w
	sa = w * w
	af0 = pow(float(base.get("W", 2200.0)) / 2200.0, 2.0)
	m.W = float(base.get("W", 2200.0)) * w
	m.b.n = roundi(base.b.n * sa)
	for k in ["cars", "wagons", "crates", "rare"]:
		if base.has(k):
			m[k] = roundi(base[k] * sa)
	for k in ["dr", "wk", "tu"]:
		if base.has(k):
			m[k] = roundi(base[k] * ST.en)
	m.loot = base.loot * ST.loot
	return m

## Anzahl für Bewuchs, Felsen, Fässer: wie bisher nach Fläche (gedeckelt), mal Schwierigkeitsfläche
func _af(cap: float) -> float:
	return minf(af0, cap) * sa

func _setup() -> void:
	var S := Data.S
	var L := Data.r_lvl()
	var e0 := 260.0
	var e1 := W - 260.0
	var cs := [Vector2(e0, e0), Vector2(e1, e0), Vector2(e0, e1), Vector2(e1, e1)]
	cs.shuffle()
	var sp: Vector2 = cs[0]
	var rest := cs.slice(1)
	rest.sort_custom(func(a, b): return a.distance_to(sp) > b.distance_to(sp))
	var mids := [Vector2(W / 2, 200), Vector2(W / 2, W - 200), Vector2(200, W / 2), Vector2(W - 200, W / 2)]
	mids.sort_custom(func(a, b): return a.distance_to(sp) > b.distance_to(sp))
	var defs := [["A", "offen", rest[0]], ["B", "zeit", rest[1]], ["C", "strom", rest[2]], ["Luke", "luke", mids[ri(0, 1)]]]
	for d in defs:
		var l := Lift.new()
		l.n = d[0]
		l.t = d[1]
		l.x = d[2].x
		l.y = d[2].y
		l.at = 75.0
		lifts.append(l)
	var pa := rnd(0, TAU)
	part_p = Vector2(W / 2 + cos(pa) * 170.0, W / 2 + sin(pa) * 170.0)
	var keep := [sp, Vector2(gen.x, gen.y), part_p]
	for l in lifts:
		keep.append(Vector2(l.x, l.y))
	sta_max = 100.0 + L * Data.LV_ST
	sta = sta_max
	for s in S.load:
		if s != null:
			slots.append(s)
	if slots.is_empty():
		slots = ["rf"]
	has_key = int(Data.ausr().get("key", 0)) > 0   # Lukenschlüssel kommt mit der Ausrüstung (ab Stufe 1)
	rein = M.rein
	p.x = sp.x
	p.y = sp.y
	p.ang = atan2(W / 2 - sp.y, W / 2 - sp.x)
	p.mx = 100.0 + S.lv.panzer * 25 + L * Data.LV_HP
	p.hp = p.mx
	p.spd = 165.0 + S.lv.tempo * 16
	p.dm = 1.0 + S.lv.waffe * 0.15
	var B: Dictionary = M.b
	if M.get("mast", false):
		var mw := Wall.new()
		mw.x = W * 0.586; mw.y = W * 0.49; mw.w = 40; mw.h = 40; mw.hgt = 520; mw.mast = true
		walls.append(mw)
	# Gleise und Bahnhofshalle freihalten
	var no_build := []
	if M.get("rails", false):
		for rz in RAILS:
			no_build.append(Rect2(0, rz - 70, W, 140))
	if M.get("station", false):
		var hl := W * 0.4
		var hw := 300.0
		station = {"x": W / 2, "z": RAILS[1], "len": hl, "wid": hw}
		no_build.append(Rect2(W / 2 - hl / 2 - 60, RAILS[1] - hw / 2 - 60, hl + 120, hw + 120))
		var res := Props.station_hall(hl, hw)
		station["mesh"] = res[0]
		for c in res[1]:
			var cw := Wall.new()
			cw.part = true
			cw.x = W / 2 + c.x - 7; cw.y = RAILS[1] + c.y - 7; cw.w = 14; cw.h = 14; cw.hgt = 230
			walls.append(cw)
	var nb := 0
	for i in int(2500 * sa):
		if nb >= B.n:
			break
		var w := Wall.new()
		w.x = rnd(60, W - 60 - B.w[1]); w.y = rnd(60, W - 60 - B.h[1])
		w.w = rnd(B.w[0], B.w[1]); w.h = rnd(B.h[0], B.h[1]); w.hgt = rnd(B.hgt[0], B.hgt[1])
		var bad := false
		for k in keep:
			if k.x > w.x - 140 and k.x < w.x + w.w + 140 and k.y > w.y - 140 and k.y < w.y + w.h + 140:
				bad = true
				break
		if bad:
			continue
		var gap: float = B.gap
		for o in walls:
			if w.x < o.x + o.w + gap and w.x + w.w + gap > o.x and w.y < o.y + o.h + gap and w.y + w.h + gap > o.y:
				bad = true
				break
		for nr in no_build:
			if nr.intersects(Rect2(w.x, w.y, w.w, w.h)):
				bad = true
		if bad or _hits_house(w.x, w.y, w.w, w.h, gap):
			continue
		_add_building(w, B)
		nb += 1
	_add_tower(sp)
	_place_cars(M.get("wagons", 0), 600, true)
	_place_cars(M.cars, 300, false)
	for i in M.crates:
		var q := spot(160, sp)
		var c := Crate.new()
		c.x = q.x
		c.y = q.y
		c.rare = i < M.rare
		crates.append(c)
	# Beute und Einrichtung in den begehbaren Häusern
	for hb in hbld:
		_furnish(hb)
	for i in M.dr + M.wk:
		var q := spot(520, sp)
		en.append(mk(q, "w" if i < M.wk else "d"))
	# Geschütztürme bewachen Kisten
	for i in M.get("tu", 0):
		var q := spot(520, sp)
		for tr in 60:
			var c: Crate = crates[randi() % crates.size()]
			var a := rnd(0, TAU)
			var cand := Vector2(c.x + cos(a) * rnd(60, 110), c.y + sin(a) * rnd(60, 110))
			if cand.distance_to(sp) > 480 and cand.x > 60 and cand.y > 60 and cand.x < W - 60 and cand.y < W - 60 and not in_wall(cand.x, cand.y, 40):
				q = cand
				break
		var tu := mk(q, "t")
		tu.fa = rnd(0, TAU)
		tu.tx = tu.fa
		en.append(tu)
	# Koloss weit weg vom Start
	if M.get("boss", false):
		var q := spot(900, sp)
		for tr in 200:
			var cand := spot(900, sp)
			if not in_wall(cand.x, cand.y, 80):
				q = cand
				break
		en.append(mk(q, "b"))
	# Senderteil: freien Platz nahe der Mitte suchen, dann von Drohnen bewachen lassen
	for tr in 40:
		if not in_wall(part_p.x, part_p.y, 45) and part_p.distance_to(Vector2(gen.x, gen.y)) > 110:
			break
		var a2 := rnd(0, TAU)
		var r2 := rnd(150, 320)
		part_p = Vector2(W / 2 + cos(a2) * r2, W / 2 + sin(a2) * r2)
	var mi := map_i
	for i in 4 + mi:
		var a3 := TAU * i / float(4 + mi) + rnd(-0.3, 0.3)
		var g := mk(Vector2(part_p.x + cos(a3) * rnd(110, 230), part_p.y + sin(a3) * rnd(110, 230)), "d")
		g.gx = part_p.x
		g.gy = part_p.y
		g.th = rnd(60, 110)
		en.append(g)
	if mi >= 2:
		var tq := Vector2(part_p.x + rnd(-70, 70), part_p.y + rnd(-70, 70))
		if not in_wall(tq.x, tq.y, 40):
			var tu2 := mk(tq, "t")
			tu2.fa = rnd(0, TAU)
			tu2.tx = tu2.fa
			en.append(tu2)
	_spawn_humans(sp)

## Überschneidet das Rechteck ein Gebäude (mit Abstand)?
func _hits_house(x: float, y: float, w: float, h: float, gap: float) -> bool:
	for b in houses:
		if x < b.end.x + gap and x + w + gap > b.position.x and y < b.end.y + gap and y + h + gap > b.position.y:
			return true
	return false

## Begehbare Häuser: [Wall, Ruins, Mesh, Art, Wandstärke]
var hbld: Array = []
## Bahnhofshalle {x, z, len, wid, mesh}
var station := {}
## Begehbare Ebenen: mehrstöckige Häuser und der Turm
## {r: Rect2 innen, w: Wall, n: oberstes begehbares Stockwerk, st: Rect2 Treppe, base: Bodenhöhe, tower: bool}
var lvls := []
## Läufer: absolute Höhe des Bodens, auf dem er steht; el = Höhe über dem Gelände
var pa := -1e9
var el := 0.0
var fall_v := 0.0
var fall_top := 0.0
var falling := false
const FALL_MIN := 60.0
const STEP_UP := 14.0
## Fenster zum Durchspringen: Mitte in der Wand, Normale (nach außen), Richtung entlang der Wand
var wins := []
var win_near := -1
var vault_t := 0.0
var vault_a := Vector2.ZERO
var vault_b := Vector2.ZERO
const VAULT_T := 0.5
## Dauer und Höhe des laufenden Sprungs (Fenster oder kleines Hindernis); j0 = Sprunghöhe beim Start
var vault_dur := VAULT_T
var vault_h := 46.0
var vault_j0 := 0.0
## Bewegung des Spielers: Radius gegen Hindernisse, niedriges Zeug wird überstiegen,
## mit einem Sprung kommt man über Hindernisse bis HOP_MAX
const PR := 11.0
const STEP_OVER := 12.0
const HOP_MAX := 30.0

## Gebäude anlegen: massiv (alte Art), begehbares Haus oder Bunker.
func _add_building(w: Wall, B: Dictionary) -> void:
	Ruins.real = _innen_real()
	houses.append(Rect2(w.x, w.y, w.w, w.h))
	var kind := "solid"
	if randf() < float(B.get("bunker", 0.0)):
		kind = "bunker"
		w.hgt = rnd(80, 95)
	elif randf() < float(B.get("enter", 0.0)):
		kind = "house"
	if kind == "solid":
		walls.append(w)
		return
	# Eingänge: immer zwei, möglichst an zwei verschiedenen Seiten
	var doors := []
	var sides := [0, 1, 2, 3]
	sides.shuffle()
	for sd in sides:
		if doors.size() >= 2:
			break
		var L: float = w.w if sd % 2 == 0 else w.h
		if L < Ruins.DWB + 90.0:
			continue
		doors.append([sd, rnd(Ruins.DWB / 2 + 40.0, L - Ruins.DWB / 2 - 40.0)])
	if doors.is_empty():
		doors.append([0, w.w / 2])
	if doors.size() < 2:
		# nur eine Seite lang genug: zweite Tür auf derselben Seite oder mittig gegenüber
		var sd0: int = doors[0][0]
		var L0: float = w.w if sd0 % 2 == 0 else w.h
		if L0 >= 2.0 * Ruins.DWB + 120.0:
			doors[0][1] = rnd(Ruins.DWB / 2 + 30.0, L0 / 2 - Ruins.DWB / 2 - 20.0)
			doors.append([sd0, rnd(L0 / 2 + Ruins.DWB / 2 + 20.0, L0 - Ruins.DWB / 2 - 30.0)])
		else:
			var so := (sd0 + 2) % 4
			var Lo: float = w.w if so % 2 == 0 else w.h
			doors.append([so, Lo / 2])
	var r := Ruins.new()
	var mesh: ArrayMesh
	var th := Ruins.TH
	# in den höheren Gebieten: mehrstöckige Häuser mit Treppe
	var ns := 1
	var stair := Rect2()
	var mi := map_i
	if kind == "house" and mi >= 2 and randf() < 0.6 and minf(w.w, w.h) >= 200.0 and maxf(w.w, w.h) >= 240.0:
		ns = 3 if mi >= 4 and randf() < 0.5 else 2
		w.hgt = ns * Ruins.FH + rnd(28, 60)
		stair = _stair_rect(w, th, doors)
	if kind == "bunker":
		mesh = r.build_bunker(w, doors)
		th = Ruins.TB
	else:
		var fac := Data.hexcol(pick(M.fac)).lerp(Color(0.6, 0.58, 0.54), 0.3).darkened(0.1)
		var fh := _flights(stair, ns - 1)
		mesh = r.build(w, fac, M.get("chim", false) or randf() < 0.2, {"hollow": true, "doors": doors, "snow": M.get("biome", "") == "snow", "storeys": ns, "stair": stair, "flights": fh[0], "holes": fh[1], "rails": fh[2]})
	_house_walls(w, r.door_spans, th, r.ceil_y)
	var li := -1
	if ns > 1:
		li = lvls.size()
		var fh2 := _flights(stair, ns - 1)
		lvls.append({"r": Rect2(w.x + th, w.y + th, w.w - 2 * th, w.h - 2 * th), "w": w, "n": ns - 1, "st": stair, "fl": fh2[0], "holes": fh2[1], "rails": fh2[2], "base": 0.0, "tower": false})
		_rail_walls(fh2[2])
		# weitere Decken und das Dach für Sicht und Kugeln
		for k in range(2, ns + 1):
			var c := Wall.new()
			c.part = true
			c.flr = true
			c.x = w.x + th; c.y = w.y + th; c.w = w.w - 2 * th; c.h = w.h - 2 * th
			c.y0 = k * Ruins.FH - 8.0
			c.hgt = k * Ruins.FH
			walls.append(c)
		# eine Kiste ganz oben
		var cq := Vector2(rnd(w.x + th + 30, w.x + w.w - th - 30), rnd(w.y + th + 30, w.y + w.h - th - 30))
		for tr in 20:
			if not stair.grow(30).has_point(cq):
				break
			cq = Vector2(rnd(w.x + th + 30, w.x + w.w - th - 30), rnd(w.y + th + 30, w.y + w.h - th - 30))
		var cr := Crate.new()
		cr.x = cq.x; cr.y = cq.y
		cr.rare = randf() < 0.5
		cr.lvl = li
		cr.lk = ns - 1
		crates.append(cr)
	hbld.append([w, r, mesh, kind, th])
	# Fenster der begehbaren Stockwerke: man kann hindurchspringen (oben: Absturz!)
	for wp in r.win_pts:
		var c3: Vector3 = wp[0]
		var n3: Vector3 = wp[1]
		var u3: Vector3 = wp[2]
		wins.append({"c": Vector2(c3.x, c3.z) - Vector2(n3.x, n3.z) * th * 0.5, "n": Vector2(n3.x, n3.z), "u": Vector2(u3.x, u3.z), "k": int(wp[3]), "lvl": li, "hw": Ruins.WW / 2 + 6.0})

## Kollision eines begehbaren Hauses: vier Wände mit Eingängen, Sturz über
## den Eingängen, Decke über dem Erdgeschoss.
func _house_walls(w: Wall, spans: Array, th: float, ceil_y: float) -> void:
	var x0 := w.x
	var z0 := w.y
	var x1 := w.x + w.w
	var z1 := w.y + w.h
	for sd in 4:
		var L: float = w.w if sd % 2 == 0 else w.h
		var segs := [[0.0, L, 0.0]]
		for dsp in spans[sd]:
			var nxt := []
			for sg in segs:
				if dsp[1] <= sg[0] or dsp[0] >= sg[1]:
					nxt.append(sg)
				else:
					if dsp[0] > sg[0]:
						nxt.append([sg[0], dsp[0], 0.0])
					if dsp[1] < sg[1]:
						nxt.append([dsp[1], sg[1], 0.0])
			segs = nxt
			segs.append([dsp[0], dsp[1], Ruins.DHB])
		for sg in segs:
			var pw := Wall.new()
			pw.part = true
			pw.hgt = w.hgt
			pw.y0 = sg[2]
			var a: float = sg[0]
			var b: float = sg[1]
			match sd:
				0:
					pw.x = x0 + a; pw.w = b - a; pw.y = z0; pw.h = th
				1:
					pw.x = x1 - th; pw.w = th; pw.y = z0 + a; pw.h = b - a
				2:
					pw.x = x1 - b; pw.w = b - a; pw.y = z1 - th; pw.h = th
				3:
					pw.x = x0; pw.w = th; pw.y = z1 - b; pw.h = b - a
			walls.append(pw)
	if ceil_y > 0.0:
		var c := Wall.new()
		c.part = true
		c.x = x0 + th; c.y = z0 + th; c.w = w.w - 2 * th; c.h = w.h - 2 * th
		c.y0 = ceil_y - 8.0
		c.hgt = ceil_y
		c.flr = true
		walls.append(c)

## Kisten, Schutt und Möbel in einem begehbaren Haus
func _furnish(hb: Array) -> void:
	var w: Wall = hb[0]
	var th: float = hb[4]
	var m := th + 28.0
	var spots := []
	var tries := 0
	var n := ri(1, 2) if hb[3] == "bunker" else ri(1, 3)
	while spots.size() < n + 3 and tries < 80:
		tries += 1
		var q := Vector2(rnd(w.x + m, w.x + w.w - m), rnd(w.y + m, w.y + w.h - m))
		var ok := true
		for o in spots:
			if q.distance_to(o) < 55:
				ok = false
		# nicht direkt hinter einem Eingang und nicht auf der Treppe
		if ok and _near_door(hb, q, 70.0):
			ok = false
		if ok:
			for L in lvls:
				if L.w == w and (L.st as Rect2).grow(34).has_point(q):
					ok = false
		if ok:
			spots.append(q)
	for i in spots.size():
		var q: Vector2 = spots[i]
		if i < n:
			var c := Crate.new()
			c.x = q.x
			c.y = q.y
			c.rare = randf() < 0.3
			crates.append(c)
		else:
			var fk := ri(0, 4)
			var fry: float = pick([0.0, PI / 2, PI, -PI / 2]) + rnd(-0.15, 0.15)
			furn.append({"x": q.x, "z": q.y, "k": fk, "ry": fry})
			# Möbel als niedrige Deckung (Bett lang und flach)
			var hx := 14.0
			var hz := 14.0
			var fh := 24.0
			if fk == 3:
				hx = 29.0; hz = 13.0; fh = 16.0
				if absf(sin(fry)) > 0.7:
					hx = 13.0; hz = 29.0
			var fw := Wall.new()
			fw.part = true
			fw.x = q.x - hx; fw.y = q.y - hz; fw.w = hx * 2; fw.h = hz * 2; fw.hgt = fh
			walls.append(fw)

## Treppe an einer langen Innenwand ohne Tür (wenn möglich), 150 lang, 46 breit
func _stair_rect(w: Wall, th: float, doors: Array) -> Rect2:
	var ix0 := w.x + th
	var iz0 := w.y + th
	var iw := w.w - 2 * th
	var ih := w.h - 2 * th
	var L := minf(150.0, maxf(iw, ih) - 70.0)
	var B := 84.0
	var sides_d := []
	for d in doors:
		sides_d.append(int(d[0]))
	if iw >= ih:
		var top := not sides_d.has(0) or sides_d.has(2)
		if sides_d.has(0) and not sides_d.has(2):
			top = false
		var z := iz0 if top else iz0 + ih - B
		var x := ix0 + 18.0 if randf() < 0.5 else ix0 + iw - 18.0 - L
		return Rect2(x, z, L, B)
	var left := not sides_d.has(3) or sides_d.has(1)
	if sides_d.has(3) and not sides_d.has(1):
		left = false
	var xx := ix0 if left else ix0 + iw - B
	var zz := iz0 + 18.0 if randf() < 0.5 else iz0 + ih - 18.0 - L
	return Rect2(xx, zz, B, L)

## Treppenhaus mit Wendetreppe: zwei Laufspuren nebeneinander, jeder Lauf steigt in Gegenrichtung
## zum vorigen. Lauf k (vom Stockwerk k nach k+1) braucht ein Loch in der Decke k+1.
func _flights(area: Rect2, n: int) -> Array:
	var fl := []
	var holes := {}
	var ax := area.size.x >= area.size.y
	for k in n:
		var lane := k % 2
		var r: Rect2
		if ax:
			var hw := area.size.y / 2.0
			r = Rect2(area.position.x, area.position.y + lane * hw, area.size.x, hw)
		else:
			var hw2 := area.size.x / 2.0
			r = Rect2(area.position.x + lane * hw2, area.position.y, hw2, area.size.y)
		fl.append({"r": r, "k": k, "rev": lane == 1})
		holes[k + 1] = r
	# Geländer um jedes Deckenloch: am tiefen Ende und zur anderen Laufspur hin,
	# nur am oberen Ende offen (dort geht es auf den nächsten Lauf bzw. ins Stockwerk)
	var rails := []
	for f in fl:
		var r: Rect2 = f.r
		var m := int(f.k) + 1
		var inner_lo := lane_inner(r, area, ax)
		if ax:
			var lo_x := r.end.x if f.rev else r.position.x
			rails.append({"r": Rect2(lo_x - 2, r.position.y, 4, r.size.y), "m": m})
			var a0 := r.position.x + (45.0 if f.rev else 0.0)
			var a1 := r.end.x - (0.0 if f.rev else 45.0)
			rails.append({"r": Rect2(a0, inner_lo - 2, a1 - a0, 4), "m": m})
		else:
			var lo_z := r.end.y if f.rev else r.position.y
			rails.append({"r": Rect2(r.position.x, lo_z - 2, r.size.x, 4), "m": m})
			var b0 := r.position.y + (45.0 if f.rev else 0.0)
			var b1 := r.end.y - (0.0 if f.rev else 45.0)
			rails.append({"r": Rect2(inner_lo - 2, b0, 4, b1 - b0), "m": m})
	return [fl, holes, rails]

## Kante einer Laufspur zur anderen Spur hin
static func lane_inner(r: Rect2, area: Rect2, ax: bool) -> float:
	return area.position.y + area.size.y / 2.0 if ax else area.position.x + area.size.x / 2.0

## Geländer als Kollision (nur auf der Höhe des Stockwerks)
func _rail_walls(rails: Array) -> void:
	for rl in rails:
		var r: Rect2 = rl.r
		var rw := Wall.new()
		rw.part = true
		rw.x = r.position.x; rw.y = r.position.y; rw.w = r.size.x; rw.h = r.size.y
		rw.y0 = int(rl.m) * Ruins.FH - 2.0
		rw.hgt = int(rl.m) * Ruins.FH + 30.0
		walls.append(rw)

## Hoher begehbarer Turm: Betonrahmen mit fünf Plattformen, Treppen und Brüstungen
const TOWER_S := 230.0
const TOWER_N := 5
func _add_tower(sp: Vector2) -> void:
	var c := Vector2.ZERO
	var found := false
	for tr in 200:
		c = Vector2(rnd(500, W - 500), rnd(500, W - 500))
		if c.distance_to(Vector2(W / 2, W / 2)) < 650 or c.distance_to(sp) < 600:
			continue
		if in_wall(c.x, c.y, TOWER_S * 0.8) or _hits_house(c.x - TOWER_S / 2, c.y - TOWER_S / 2, TOWER_S, TOWER_S, 60):
			continue
		var near_lift := false
		for L0 in lifts:
			if hyp(L0.x - c.x, L0.y - c.y) < 300:
				near_lift = true
		if near_lift:
			continue
		found = true
		break
	if not found:
		return
	var x0 := c.x - TOWER_S / 2
	var z0 := c.y - TOWER_S / 2
	var FH := Ruins.FH
	houses.append(Rect2(x0, z0, TOWER_S, TOWER_S))
	var stair := Rect2(x0 + 24, z0 + 18, 170, 96)
	var li := lvls.size()
	var tw := Wall.new()
	tw.x = x0; tw.y = z0; tw.w = TOWER_S; tw.h = TOWER_S; tw.hgt = TOWER_N * FH + 30.0
	var fh := _flights(stair, TOWER_N)
	lvls.append({"r": Rect2(x0, z0, TOWER_S, TOWER_S), "w": tw, "n": TOWER_N, "st": stair, "fl": fh[0], "holes": fh[1], "rails": fh[2], "base": 0.0, "tower": true})
	_rail_walls(fh[2])
	# Eckpfeiler
	for q in [[0, 0], [TOWER_S - 16, 0], [0, TOWER_S - 16], [TOWER_S - 16, TOWER_S - 16]]:
		var pw := Wall.new()
		pw.part = true
		pw.x = x0 + q[0]; pw.y = z0 + q[1]; pw.w = 16; pw.h = 16
		pw.hgt = TOWER_N * FH + 36.0
		walls.append(pw)
	# Erdgeschoss: Betonwände mit zwei Türen (Süden und Osten)
	var gw := []
	var dw := 80.0
	var S2 := TOWER_S
	var mid := S2 / 2.0
	gw.append(Rect2(x0 + 16, z0, S2 - 32, 8))                                   # Norden
	gw.append(Rect2(x0, z0 + 16, 8, S2 - 32))                                   # Westen
	gw.append(Rect2(x0 + 16, z0 + S2 - 8, mid - dw / 2 - 16, 8))                # Süden links
	gw.append(Rect2(x0 + mid + dw / 2, z0 + S2 - 8, mid - dw / 2 - 16, 8))      # Süden rechts
	gw.append(Rect2(x0 + S2 - 8, z0 + 16, 8, mid - dw / 2 - 16))                # Osten oben
	gw.append(Rect2(x0 + S2 - 8, z0 + mid + dw / 2, 8, mid - dw / 2 - 16))      # Osten unten
	for g in gw:
		var w0 := Wall.new()
		w0.part = true
		w0.x = g.position.x; w0.y = g.position.y; w0.w = g.size.x; w0.h = g.size.y
		w0.hgt = FH - 8.0
		walls.append(w0)
	lvls[li]["gw"] = gw
	# oben: Außenkante durchgehend fest (man kann nicht von der Treppe ins Freie rutschen),
	# nur bewusst über die Brüstung springen
	for sd in 4:
		var ew := Wall.new()
		ew.part = true
		ew.y0 = FH - 8.0
		ew.hgt = TOWER_N * FH + 36.0
		match sd:
			0: ew.x = x0; ew.y = z0; ew.w = TOWER_S; ew.h = 8
			1: ew.x = x0 + TOWER_S - 8; ew.y = z0; ew.w = 8; ew.h = TOWER_S
			2: ew.x = x0; ew.y = z0 + TOWER_S - 8; ew.w = TOWER_S; ew.h = 8
			3: ew.x = x0; ew.y = z0; ew.w = 8; ew.h = TOWER_S
		walls.append(ew)
	# Plattformen (Sicht/Kugeln); über die Brüstung kann man springen
	for k in range(1, TOWER_N + 1):
		var sl := Wall.new()
		sl.part = true
		sl.flr = true
		sl.x = x0; sl.y = z0; sl.w = TOWER_S; sl.h = TOWER_S
		sl.y0 = k * FH - 8.0
		sl.hgt = k * FH
		walls.append(sl)
		for sd in 4:
			var nn: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][sd]
			var uu := Vector2(-nn.y, nn.x)
			wins.append({"c": c + nn * (TOWER_S / 2 - 3), "n": nn, "u": uu, "k": k, "lvl": li, "hw": TOWER_S / 2 - 26.0, "br": true})
	# seltene Kiste ganz oben
	var cr := Crate.new()
	cr.x = c.x + 40; cr.y = c.y + 60
	cr.rare = true
	cr.lvl = li
	cr.lk = TOWER_N
	crates.append(cr)
	tower_c = c

var tower_c := Vector2(-1, -1)

## Turm darstellen: Beton, Eckpfeiler, Plattformen mit Treppenloch, Brüstungen, Treppen
func _tower_mesh() -> void:
	for L in lvls:
		if not L.tower:
			continue
		var r := Ruins.new()
		var conc := Color(0.55, 0.54, 0.51, 0.0)
		var dark := Color(0.4, 0.39, 0.37, 0.0)
		r.c_cap = Color(0.5, 0.49, 0.46, 0.0)
		r.c_ceil = Color(0.32, 0.31, 0.3, 0.0)
		r.c_floor = r.c_cap
		r.c_stone = dark
		r.st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var w: Wall = L.w
		var x0 := w.x
		var z0 := w.y
		var x1 := w.x + w.w
		var z1 := w.y + w.h
		var FH := Ruins.FH
		var top := TOWER_N * FH
		r.box(Vector3(x0 - 8, -30, z0 - 8), Vector3(x1 + 8, 3, z1 + 8), dark, r.c_cap)
		for q in [[x0, z0], [x1 - 16, z0], [x0, z1 - 16], [x1 - 16, z1 - 16]]:
			r.box(Vector3(q[0], 0, q[1]), Vector3(q[0] + 16, top + 36, q[1] + 16), conc, conc)
		for g in L.gw:
			var gr: Rect2 = g
			r.box(Vector3(gr.position.x, 0, gr.position.y), Vector3(gr.end.x, FH - 8, gr.end.y), conc, conc)
		for k in range(1, TOWER_N + 1):
			r._slab(x0, z0, x1, z1, k * FH, (L.holes as Dictionary).get(k, Rect2()))
			var y := k * FH
			r.box(Vector3(x0 + 16, y, z0), Vector3(x1 - 16, y + 30, z0 + 6), conc, conc)
			r.box(Vector3(x0 + 16, y, z1 - 6), Vector3(x1 - 16, y + 30, z1), conc, conc)
			r.box(Vector3(x0, y, z0 + 16), Vector3(x0 + 6, y + 30, z1 - 16), conc, conc)
			r.box(Vector3(x1 - 6, y, z0 + 16), Vector3(x1, y + 30, z1 - 16), conc, conc)
		for f in L.fl:
			r.stair_flight(f.r, int(f.k) * FH, FH, dark, r.c_cap, bool(f.rev))
		r.rails(L.rails, conc)
		# Antenne mit Warnlicht oben
		r.box(Vector3(x1 - 14, top + 36, z1 - 14), Vector3(x1 - 10, top + 140, z1 - 10), dark, dark)
		var mesh := r.st.commit()
		var gn := _gnode(float(L.base))
		_ruin_block(w, gn, {}, r, mesh)
		var lamp := addm(sph(4, 8, 6), glow(0xff3a2a, 3.0), x1 - 12, top + 144, z1 - 12, gn, false)
		var ol := OmniLight3D.new()
		ol.light_color = Color("#ff3a2a")
		ol.omni_range = 160
		ol.light_energy = 1.5
		ol.position = lamp.position
		gn.add_child(ol)

## Bodenhöhen der Ebenen festlegen (nach dem Gelände)
func _finish_lvls() -> void:
	for L in lvls:
		var w: Wall = L.w
		L.base = minf(minf(gh(w.x, w.y), gh(w.x + w.w, w.y)), minf(gh(w.x, w.y + w.h), minf(gh(w.x + w.w, w.y + w.h), gh(w.x + w.w / 2, w.y + w.h / 2))))
	for c in crates:
		if c.lvl >= 0:
			c.h = lvls[c.lvl].base + c.lk * Ruins.FH - gh(c.x, c.y)

## Höchster Boden unter (x, y), der höchstens STEP_UP über der jetzigen Höhe liegt (absolut)
func _support(x: float, y: float, cur: float) -> float:
	var sup := gh(x, y)
	var FH := Ruins.FH
	var q := Vector2(x, y)
	for L in lvls:
		var r: Rect2 = L.r
		if not r.has_point(q):
			continue
		var base: float = L.base
		var holes: Dictionary = L.holes
		for k in range(1, int(L.n) + 1):
			var f := base + k * FH
			if f <= cur + STEP_UP and not (holes.get(k, Rect2()) as Rect2).has_point(q):
				sup = maxf(sup, f)
		for fd in L.fl:
			var fr: Rect2 = fd.r
			if not fr.has_point(q):
				continue
			var tt := (x - fr.position.x) / fr.size.x if fr.size.x >= fr.size.y else (y - fr.position.y) / fr.size.y
			tt = clampf(tt, 0.0, 1.0)
			if fd.rev:
				tt = 1.0 - tt
			var hs := base + (int(fd.k) + tt) * FH
			if hs <= cur + STEP_UP:
				sup = maxf(sup, hs)
	return sup

## Läufer auf Böden, Treppen und Plattformen halten; Absturz kostet 80 % der Gesundheit
func _floor_step(dt: float) -> void:
	var g0 := gh(p.x, p.y)
	if pa < -1e8:
		pa = g0
	var sup := _support(p.x, p.y, pa)
	if sup >= pa:
		if falling:
			_land(sup)
		pa = sup
	elif not falling and pa - sup <= 16.0:
		pa = sup
	else:
		if not falling:
			falling = true
			fall_top = pa
			fall_v = 0.0
		fall_v += GRAV * dt
		pa -= fall_v * dt
		if pa <= sup:
			_land(sup)
			pa = sup
	el = maxf(0.0, pa - g0)

func _land(at: float) -> void:
	falling = false
	var drop := fall_top - at
	fall_v = 0.0
	if drop > FALL_MIN and not over:
		var dmg := p.mx * 0.8
		dmg_num(p.x, p.y, 50.0, dmg, "#ff5a2a")
		fx(p.x, p.y - 40, "Abgestürzt!", "#ff5a2a")
		noise_at(200.0)
		hurt_p(dmg, p.x, p.y, null)
		if p.hp <= 0 and not over:
			end(false, "Abgestürzt")
	elif drop > 20.0:
		Sfx.rumble(0.25, 0.1, 70)
	if drop > 8.0:
		_land_dip(clampf(drop * 0.06, 1.5, 7.0))

## Kamera federt bei der Landung kurz nach unten und wieder hoch
func _land_dip(amp: float) -> void:
	land_amp = maxf(amp, land_amp if land_t > 0.0 else 0.0)
	land_t = LAND_T

func land_off() -> float:
	if land_t <= 0.0:
		return 0.0
	return land_amp * sin(PI * (1.0 - land_t / LAND_T))

## Nächstes Fenster, durch das der Läufer springen kann (direkt davor oder dahinter)
func _find_window() -> int:
	var best := -1
	var bd := 1e9
	var q := Vector2(p.x, p.y)
	for i in wins.size():
		var wn: Dictionary = wins[i]
		var d: Vector2 = q - wn.c
		if absf(d.x) > 60.0 or absf(d.y) > 60.0:
			continue
		var along := absf(d.dot(wn.u))
		var across := absf(d.dot(wn.n))
		# nur Fenster auf der eigenen Höhe
		var lv: int = int(wn.get("lvl", -1))
		if lv >= 0:
			if absf(pa - (float(lvls[lv].base) + int(wn.k) * Ruins.FH)) > 24.0:
				continue
		elif el > 24.0:
			continue
		if along < float(wn.get("hw", Ruins.WW / 2 + 6.0)) and across < 34.0 and across < bd:
			bd = across
			best = i
	return best

func _near_door(hb: Array, q: Vector2, d: float) -> bool:
	var w: Wall = hb[0]
	var r: Ruins = hb[1]
	for sd in 4:
		for dsp in r.door_spans[sd]:
			var mid: float = (dsp[0] + dsp[1]) / 2
			var p2: Vector2
			match sd:
				0: p2 = Vector2(w.x + mid, w.y)
				1: p2 = Vector2(w.x + w.w, w.y + mid)
				2: p2 = Vector2(w.x + w.w - mid, w.y + w.h)
				3: p2 = Vector2(w.x, w.y + w.h - mid)
			if q.distance_to(p2) < d:
				return true
	return false

## Möbel in Häusern: {x, z, k (0 Tisch, 1 Regal, 2 Schrank), ry}
var furn: Array = []

func _place_cars(count: int, tries: int, wagon: bool) -> void:
	var n := 0
	for i in tries:
		if n >= count:
			break
		var v := randf() < 0.5
		var w := Wall.new()
		w.car = true
		w.wagon = wagon
		if wagon:
			# Güterwagen 7,2 x 2,25 x 2,9 m, auf den Gleisen oder umgekippt daneben
			if M.get("rails", false):
				var rz: float = pick(RAILS)
				w.x = rnd(100, W - 300); w.w = 200.0
				if randf() < 0.2:
					w.tip = 1 if randf() < 0.5 else -1
					w.h = 82.0; w.hgt = 64.0
					w.y = rz + 34.0 if w.tip > 0 else rz - 34.0 - 82.0
				else:
					w.h = 62.0; w.hgt = 80.0; w.y = rz - 31.0
			else:
				w.x = rnd(80, W - 300); w.y = rnd(80, W - 300)
				w.w = 62.0 if v else 200.0; w.h = 200.0 if v else 62.0; w.hgt = 80
		else:
			# Autowrack 4,2 x 1,7 x 1,5 m
			w.x = rnd(80, W - 200); w.y = rnd(80, W - 200)
			w.w = 46.0 if v else 116.0; w.h = 116.0 if v else 46.0; w.hgt = 40
		var mind := 170.0 if wagon else 150.0
		var gap := 40.0 if wagon else 40.0
		var bad := hyp(w.x - p.x, w.y - p.y) < mind or hyp(w.x - gen.x, w.y - gen.y) < mind
		for l in lifts:
			if hyp(w.x - l.x, w.y - l.y) < mind:
				bad = true
		if bad:
			continue
		for o in walls:
			if w.x < o.x + o.w + gap and w.x + w.w + gap > o.x and w.y < o.y + o.h + gap and w.y + w.h + gap > o.y:
				bad = true
				break
		if bad or _hits_house(w.x, w.y, w.w, w.h, gap):
			continue
		walls.append(w)
		n += 1

func mk(q: Vector2, ty: String) -> Ent:
	var dh: Array = M.get("droneH", [70, 140])
	var e := Ent.new()
	e.t = ty
	e.fa = rnd(0, 6.28)
	e.x = q.x; e.y = q.y; e.lx = q.x; e.ly = q.y; e.tx = q.x; e.ty = q.y
	e.h = 44.0 if ty == "w" else rnd(dh[0], dh[1])
	e.th = rnd(dh[0], dh[1])
	e.hp = 200.0 if ty == "w" else 55.0
	e.cd = rnd(0.5, 1.5)
	e.spd = 66.0 if ty == "w" else 115.0
	e.r = 26.0 if ty == "w" else 16.0
	if ty == "t":
		# Geschützturm: steht fest, schwenkt und feuert Salven
		e.h = 34.0; e.hp = 170.0; e.spd = 0.0; e.r = 20.0
		e.tx = e.fa
	elif ty == "b":
		# Koloss: schwerer sechsbeiniger Läufer
		e.h = 86.0; e.hp = 1000.0; e.spd = 34.0; e.r = 46.0
	if ty == "d":
		e.wv = pick(["laser", "rakete", "flamme"])
		if e.wv == "flamme":
			e.spd = 130.0
	elif ty == "w" or ty == "b":
		e.wv = "mg"
		e.rk_t = rnd(2.0, 4.0)
	e.hp *= hp_k * float(Data.mach_stufe().hp)   # Koop: mehr Leben je Mitspieler; Schwierigkeit
	e.mx = e.hp
	_eid += 1
	e.id = _eid
	return e

## Kopfhöhe für Anzeigen über dem Ernter
static func top_h(e) -> float:
	return {"w": 40.0, "t": 34.0, "b": 78.0}.get(e.t, 30.0)

func _spawn_humans(sp: Vector2) -> void:
	var n: int = roundi([3, 4, 4, 5, 5, 6][map_i] * float(Data.mach_stufe().en))
	var names := Data.NAMES.duplicate()
	names.shuffle()
	for i in n:
		var q := spot(550, sp)
		var o: Array = pick(Data.OUTFIT)
		var h := Ent.new()
		h.id = i
		h.x = q.x; h.y = q.y; h.lx = q.x; h.ly = q.y
		h.h = 48; h.hp = 90; h.mx = 90; h.t = "h"; h.r = 13
		h.disp = "feind" if randf() < 0.5 else "freund"
		h.n = names[i]
		h.w = pick(["ar", "smg", "sg"])
		h.fa = rnd(0, 6.28)
		h.bag = {"s": ri(2, 6), "e": ri(0, 3), "k": ri(0, 1)}
		h.vi = ri(0, 20); h.vp = rnd(-0.12, 0.12); h.vr = rnd(-0.08, 0.12)
		h.cl = [o[0], o[1], o[2], pick([0xc69c7d, 0x8d5a3b, 0xe0b896, 0x6b4428]), pick([0x6a5a3e, 0x4a5032, 0x5a4a3a])]
		h.side = -1.0 if randf() < 0.5 else 1.0
		hu.append(h)

# ---------- Kollision ----------
## Wandraster: Wände nach Zellen (WG_C Einheiten), damit Abfragen nur die Wände in der Nähe
## prüfen. Wird neu aufgebaut, sobald Wände dazukommen. Wichtig auf großen Karten (Schwierigkeit).
const WG_C := 128.0
var _wg: Array = []
var _wg_n := -1
var _wg_k := 1
var _wg_stamp := 0

func _wg_build() -> void:
	_wg_k = int(ceilf(W / WG_C)) + 1
	_wg = []
	_wg.resize(_wg_k * _wg_k)
	for i in _wg.size():
		_wg[i] = []
	for w in walls:
		var i0 := clampi(int(floorf(w.x / WG_C)), 0, _wg_k - 1)
		var i1 := clampi(int(floorf((w.x + w.w) / WG_C)), 0, _wg_k - 1)
		var j0 := clampi(int(floorf(w.y / WG_C)), 0, _wg_k - 1)
		var j1 := clampi(int(floorf((w.y + w.h) / WG_C)), 0, _wg_k - 1)
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				_wg[j * _wg_k + i].append(w)
	_wg_n = walls.size()

## Wände, deren Zellen das Rechteck berühren (Obermenge; genaue Prüfung macht der Aufrufer)
func _wq(x0: float, z0: float, x1: float, z1: float) -> Array:
	if _wg_n != walls.size():
		_wg_build()
	var i0 := clampi(int(floorf(x0 / WG_C)), 0, _wg_k - 1)
	var i1 := clampi(int(floorf(x1 / WG_C)), 0, _wg_k - 1)
	var j0 := clampi(int(floorf(z0 / WG_C)), 0, _wg_k - 1)
	var j1 := clampi(int(floorf(z1 / WG_C)), 0, _wg_k - 1)
	if (i1 - i0 + 1) * (j1 - j0 + 1) > 120:
		return walls
	if i0 == i1 and j0 == j1:
		return _wg[j0 * _wg_k + i0]
	_wg_stamp += 1
	var out := []
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			for w in _wg[j * _wg_k + i]:
				if w.qs != _wg_stamp:
					w.qs = _wg_stamp
					out.append(w)
	return out

func in_wall(x: float, y: float, r: float) -> bool:
	for w in _wq(x - r, y - r, x + r, y + r):
		if w.y0 > 0.0:
			continue
		if x > w.x - r and x < w.x + w.w + r and y > w.y - r and y < w.y + w.h + r:
			return true
	return false

## Liegt der Punkt in einem Gebäude (auch begehbarem)? Für Pflanzen, Fässer usw.
func in_house(x: float, y: float, r := 0.0) -> bool:
	for b in houses:
		if x > b.position.x - r and x < b.end.x + r and y > b.position.y - r and y < b.end.y + r:
			return true
	return false

func blocked(x: float, z: float, h: float, r: float) -> bool:
	for w in _wq(x - r, z - r, x + r, z + r):
		if w.soft:
			continue
		if x > w.x - r and x < w.x + w.w + r and z > w.y - r and z < w.y + w.h + r and h < w.hgt + r and h > w.y0 - r:
			return true
	return false

## Erster Schnittpunkt der Strecke a->b mit einer Wand (0..1), sonst -1.
## Strecke statt Einzelpunkt: auch dünne Hauswände werden nicht übersprungen.
func seg_wall(ax: float, az: float, ah: float, bx: float, bz: float, bh: float) -> float:
	var best := 2.0
	var dx := bx - ax
	var dz := bz - az
	var dh := bh - ah
	var minx := minf(ax, bx)
	var maxx := maxf(ax, bx)
	var minz := minf(az, bz)
	var maxz := maxf(az, bz)
	for w in _wq(minx, minz, maxx, maxz):
		if w.soft or w.x > maxx or w.x + w.w < minx or w.y > maxz or w.y + w.h < minz:
			continue
		var tr := Vector2(0.0, 1.0)
		tr = _slab(tr, ax, dx, w.x, w.x + w.w)
		if tr.x > tr.y:
			continue
		tr = _slab(tr, az, dz, w.y, w.y + w.h)
		if tr.x > tr.y:
			continue
		tr = _slab(tr, ah, dh, w.y0, w.hgt)
		if tr.x > tr.y:
			continue
		var t0 := tr.x
		var ok := true
		if ok and t0 < best:
			best = t0
	return best if best <= 1.0 else -1.0

static func _slab(tr: Vector2, o: float, d: float, lo: float, hi2: float) -> Vector2:
	if absf(d) < 1e-6:
		return tr if (o >= lo and o <= hi2) else Vector2(1.0, 0.0)
	var ta := (lo - o) / d
	var tb := (hi2 - o) / d
	if ta > tb:
		var tt := ta
		ta = tb
		tb = tt
	return Vector2(maxf(tr.x, ta), minf(tr.y, tb))

func push_o(o, r: float, h := -1.0) -> void:
	for w in _wq(o.x - r, o.y - r, o.x + r, o.y + r):
		if w.flr:
			continue
		if h >= 0 and (h > w.hgt + r + 6 or h + r < w.y0):
			continue
		if h < 0 and w.y0 > 60.0:
			continue
		var qx: float = clampf(o.x, w.x, w.x + w.w)
		var qy: float = clampf(o.y, w.y, w.y + w.h)
		var dx: float = o.x - qx
		var dy: float = o.y - qy
		var d := hyp(dx, dy)
		if d < r:
			if d == 0:
				# Mittelpunkt in der Wand: auf kürzestem Weg hinaus
				var l: float = o.x - w.x
				var rr: float = w.x + w.w - o.x
				var t: float = o.y - w.y
				var b: float = w.y + w.h - o.y
				var m := minf(minf(l, rr), minf(t, b))
				if m == l:
					o.x = w.x - r
				elif m == rr:
					o.x = w.x + w.w + r
				elif m == t:
					o.y = w.y - r
				else:
					o.y = w.y + w.h + r
				continue
			o.x += dx / d * (r - d)
			o.y += dy / d * (r - d)
	o.x = clampf(o.x, r, W - r)
	o.y = clampf(o.y, r, W - r)

## Spieler bewegen: in kleinen Schritten (kein Durchrutschen bei wenig Bildern pro Sekunde),
## an runden Hindernissen vorbeigleiten, niedriges Zeug übersteigen, im Sprung drüberhüpfen.
func _move_player(mx: float, my: float) -> void:
	var l := hyp(mx, my)
	var n := clampi(ceili(l / 6.0), 1, 10)
	var u := Vector2(mx, my) / l if l > 1e-4 else Vector2.ZERO
	# nur Wände in der Nähe prüfen (spart Rechenzeit bei vielen Hindernissen)
	var rr := l + PR + 100.0
	var near: Array = []
	for w in _wq(p.x - rr, p.y - rr, p.x + rr, p.y + rr):
		if w.x - rr < p.x and w.x + w.w + rr > p.x and w.y - rr < p.y and w.y + w.h + rr > p.y:
			near.append(w)
	for i in n:
		p.x += mx / n
		p.y += my / n
		if jz > 2.0 and u != Vector2.ZERO and _try_hop(u, near):
			return
		# zweimal: zwischen zwei nahen Hindernissen schiebt das eine nicht ins andere
		_push_player(u, near)
		_push_player(u, near)

## Steht diese Wand dem Spieler auf seiner Höhe im Weg?
func _pl_wall(w: Wall) -> bool:
	if w.flr:
		return false
	if el > w.hgt + 21.0 or el + 15.0 < w.y0:
		return false
	# niedriger Schutt und flache Steine: einfach drübersteigen (Büsche bleiben fest, zum Verstecken)
	if w.prop and not w.soft and w.hgt <= el + STEP_OVER:
		return false
	return true

## Kleine, fast quadratische Hindernisse (Fass, Baum, Busch, Fels, Kiste) zählen als Kreis
func _pl_round(w: Wall) -> bool:
	return w.prop and maxf(w.w, w.h) <= 60.0 and maxf(w.w, w.h) <= minf(w.w, w.h) * 1.3

func _push_player(u: Vector2, near = null) -> void:
	for w in (walls if near == null else near):
		if not _pl_wall(w):
			continue
		if _pl_round(w):
			var c := Vector2(w.x + w.w / 2.0, w.y + w.h / 2.0)
			var rr := maxf(w.w, w.h) * 0.56 + PR
			var dv := Vector2(p.x, p.y) - c
			var d := dv.length()
			if d >= rr:
				continue
			var nv := dv / d if d > 1e-4 else -u if u != Vector2.ZERO else Vector2.RIGHT
			var pos := c + nv * rr
			# fast frontal dagegen: seitlich vorbeiführen statt stehen bleiben
			if u != Vector2.ZERO and nv.dot(-u) > 0.9:
				var lat := nv - u * nv.dot(u)
				lat = lat.normalized() if lat.length() > 1e-3 else Vector2(-u.y, u.x)
				pos += lat * (rr - d) * 0.7
			p.x = pos.x
			p.y = pos.y
			continue
		var qx: float = clampf(p.x, w.x, w.x + w.w)
		var qy: float = clampf(p.y, w.y, w.y + w.h)
		var dx: float = p.x - qx
		var dy: float = p.y - qy
		var d := hyp(dx, dy)
		if d >= PR:
			continue
		if d == 0:
			var l: float = p.x - w.x
			var rr: float = w.x + w.w - p.x
			var t0: float = p.y - w.y
			var b: float = w.y + w.h - p.y
			var m := minf(minf(l, rr), minf(t0, b))
			if m == l:
				p.x = w.x - PR
			elif m == rr:
				p.x = w.x + w.w + PR
			elif m == t0:
				p.y = w.y - PR
			else:
				p.y = w.y + w.h + PR
			continue
		p.x += dx / d * (PR - d)
		p.y += dy / d * (PR - d)
	p.x = clampf(p.x, PR, W - PR)
	p.y = clampf(p.y, PR, W - PR)

## Ist der Platz für den Spieler frei (auf seiner jetzigen Höhe)?
func _pl_free(x: float, y: float, near = null) -> bool:
	if x < PR or y < PR or x > W - PR or y > W - PR:
		return false
	for w in (walls if near == null else near):
		if not _pl_wall(w):
			continue
		if _pl_round(w):
			if hyp(x - (w.x + w.w / 2.0), y - (w.y + w.h / 2.0)) < maxf(w.w, w.h) * 0.56 + PR:
				return false
		elif x > w.x - PR and x < w.x + w.w + PR and y > w.y - PR and y < w.y + w.h + PR:
			return false
	return true

## Im Sprung gegen ein niedriges Hindernis: kurzer Satz darüber (wie beim Fenster, nur schneller)
func _try_hop(u: Vector2, near = null) -> bool:
	for w in (walls if near == null else near):
		if not w.prop or not _pl_wall(w):
			continue
		var top: float = w.hgt - el
		if top > HOP_MAX or w.y0 > el + 2.0:
			continue
		var mg := PR + 1.0 + (maxf(w.w, w.h) * 0.06 if _pl_round(w) else 0.0)
		var lo := Vector2(w.x - mg, w.y - mg)
		var hi := Vector2(w.x + w.w + mg, w.y + w.h + mg)
		if p.x <= lo.x or p.x >= hi.x or p.y <= lo.y or p.y >= hi.y:
			continue
		if u.dot(Vector2(w.x + w.w / 2.0, w.y + w.h / 2.0) - Vector2(p.x, p.y)) <= 0.0:
			continue
		# Austritt auf der anderen Seite, in Laufrichtung
		var tx := ((hi.x if u.x > 0 else lo.x) - p.x) / u.x if absf(u.x) > 1e-4 else 1e9
		var ty := ((hi.y if u.y > 0 else lo.y) - p.y) / u.y if absf(u.y) > 1e-4 else 1e9
		var te := minf(tx, ty) + 3.0
		if te > 80.0:
			return false
		var tgt := Vector2(p.x, p.y) + u * te
		if not _pl_free(tgt.x, tgt.y, near):
			return false
		vault_a = Vector2(p.x, p.y) - u * 2.0
		vault_b = tgt
		vault_dur = clampf(te / 260.0, 0.14, 0.32)
		vault_t = vault_dur
		vault_h = top + 6.0
		vault_j0 = jz
		jv = 0.0
		jump_buf = 0.0
		return true
	return false

## Höchste Wandoberkante im Umkreis r um (x, y), die auf Flughöhe h oder darüber
## im Weg ist (0 = frei). Für das Ausweichen der Drohnen.
func _obst_top(x: float, y: float, r: float, h: float) -> float:
	var top := 0.0
	for w in _wq(x - r, y - r, x + r, y + r):
		if w.hgt + r < h or w.y0 > h + r:
			continue
		if x + r < w.x or x - r > w.x + w.w or y + r < w.y or y - r > w.y + w.h:
			continue
		top = maxf(top, w.hgt)
	return top

func spot(min_d: float, from = null) -> Vector2:
	for i in 300:
		var q := Vector2(rnd(80, W - 80), rnd(80, W - 80))
		if not in_wall(q.x, q.y, 30) and not in_house(q.x, q.y, 20) and (from == null or q.distance_to(from) > min_d):
			return q
	return Vector2(W / 2, W / 2)

func in_bush(x: float, y: float) -> bool:
	for b in bushes:
		if hyp(b.x - x, b.y - y) < b.r + 14.0:
			return true
	return false

func los(ax: float, az: float, ah: float, bx: float, bz: float, bh: float) -> bool:
	return seg_wall(ax, az, ah, bx, bz, bh) < 0.0

## Credits für diesen Raid: Beute in der Tasche plus besiegte Gegner (Ernter und feindliche Läufer).
func value() -> int:
	return Data.value(pouch, kills + pk)

## Wie lange das Rufen am Ausgang dauert, hängt nur vom Gewicht der Beute ab (wie bisher).
func need(L: Lift) -> float:
	return 1.0 if L.t == "luke" else 3.0 + minf(9.0, (pouch.s + pouch.e * 3 + pouch.k * 8) / 12.0)

func avail(L: Lift) -> bool:
	if pvp and not carry:
		return false   # PvP: Ausgänge nur für den, der das Senderteil trägt
	return L.t == "offen" or (L.t == "zeit" and t >= L.at) or (L.t == "strom" and L.on) or (L.t == "luke" and has_key)

func lock_txt(L: Lift) -> String:
	if pvp and not carry:
		return "Nur mit dem Senderteil"
	match L.t:
		"zeit": return "Öffnet in %d s" % ceili(L.at - t)
		"strom": return "Kein Strom · Generator in der Mitte"
		"luke": return "Schlüssel nötig (ab Ausrüstung Stufe 1)"
	return ""

func strom() -> Lift:
	for l in lifts:
		if l.t == "strom":
			return l
	return null

# ---------- Ereignisse ----------
func fx(x: float, y: float, txt: String, col: String) -> void:
	fxl.append({"x": x, "y": y, "txt": txt, "col": Color(col), "life": 1.4})

func loot(c: Crate) -> void:
	var LM: float = M.loot
	var g: Dictionary
	if not c.bag.is_empty():
		g = c.bag.duplicate()
	else:
		g = {"s": roundi((ri(4, 8) if c.rare else ri(2, 5)) * LM), "e": roundi((ri(2, 4) if c.rare else ri(0, 2)) * LM),
			"k": roundi(ri(1, 2) * LM) if c.rare else (1 if randf() < 0.12 * LM else 0)}
	var y := c.y
	for k in Data.MAT:
		if g[k]:
			pouch[k] += g[k]
			fx(c.x, y, "+%d %s" % [g[k], Data.MN[k]], "#efe8da")
			y -= 20
	# Patronen und Verbände, aber nur bis zur Grenze der Ausrüstung
	var A := Data.ausr()
	var carried := {"n": res, "s": res_s}
	var uses_s := false
	for id in slots:
		var k: String = Data.WP[id].get("am", "n")
		carried[k] += ammo[id] * int(Data.WP[id].get("per", 1))
		uses_s = uses_s or k == "s"
	if carried.n < A.ammo and randf() < (0.75 if c.rare else 0.45):
		var n: int = mini(ri(25, 40) if c.rare else ri(10, 22), A.ammo - carried.n)
		res += n
		fx(c.x, y, "+%d Patronen" % n, "#f2c94c")
		y -= 20
	if uses_s and carried.s < A.sp and randf() < (0.6 if c.rare else 0.3):
		var n2: int = mini(ri(12, 20) if c.rare else ri(5, 11), A.sp - carried.s)
		res_s += n2
		fx(c.x, y, "+%d Sondermunition" % n2, "#f5a23a")
		y -= 20
	if heals < A.med and randf() < (0.4 if c.rare else 0.12):
		heals += 1
		fx(c.x, y, "+1 Verband", "#5fe08a")
		y -= 20
	if c.rare and not has_key and randf() < 0.35:
		has_key = true
		found_key = true
		fx(c.x, y, "Notluken-Schlüssel!", "#f2c94c")

func shoot3(x: float, z: float, h: float, tx: float, tz: float, th: float, spd: float, dmg: float, mine: bool, life := 1.4, tm := "") -> void:
	var b := Bul.new()
	var dx := tx - x
	var dz := tz - z
	var dh := th - h
	var l := hyp3(dx, dz, dh)
	if l == 0:
		l = 1
	b.x = x; b.y = z; b.h = h
	b.vx = dx / l * spd; b.vy = dz / l * spd; b.vh = dh / l * spd
	b.dmg = dmg; b.mine = mine; b.life = life
	b.team = tm if tm != "" else ("p" if mine else "a")
	b.ox = x; b.oz = z
	b.src = src_now
	bul.append(b)
	if co:
		co.out_bul(b)

func shoot_at(e: Ent, tg, side: float, spd: float, dmg: float) -> void:
	src_now = e
	dmg *= Data.dmg_mul()
	var d: float = maxf(1.0, hyp(tg.x - e.x, tg.y - e.y))
	var px: float = -(tg.y - e.y) / d
	var py: float = (tg.x - e.x) / d
	var ax: float = tg.x
	var ay: float = tg.y
	# Gewehrkugeln: schnell, dafür streuen sie mit der Entfernung
	spd *= 2.4
	var sp := 10.0 + d * 0.05
	if tg is Player:
		# Vorhalten: dorthin zielen, wo der Spieler gleich ist (nicht ganz perfekt)
		var tt := d / spd * 0.75
		ax += tg.vx * tt
		ay += tg.vy * tt
	var mz := _muzzle(e) if e.t == "d" else Vector3(e.x + cos(e.fa) * e.r * 0.9, gh(e.x, e.y) + e.h, e.y + sin(e.fa) * e.r * 0.9)
	shoot3(mz.x, mz.z, mz.y - gh(mz.x, mz.z), ax + px * side + rnd(-sp, sp), ay + py * side + rnd(-sp, sp), 30 + rnd(-sp, sp) * 0.5, spd, dmg, false)
	muzzle_flash(mz, 1.0 if e.t != "b" else 1.6)
	src_now = null

## Mündungsfeuer: kurzer, greller Stern an der Mündung
func muzzle_flash(pos: Vector3, size := 1.0) -> void:
	if _mf_m == null:
		_mf_m = _glow_add(Color(1.0, 0.8, 0.45, 1.0))
	var m := _mf_m.duplicate() as StandardMaterial3D
	var n := MeshInstance3D.new()
	n.mesh = sph(4.0 * size, 8, 6)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(n)
	n.global_position = pos
	n.scale = Vector3(rnd(0.8, 1.3), rnd(0.8, 1.3), rnd(0.8, 1.3))
	beams.append({"n": [n], "t": 0.06, "t0": 0.06})

func team(h: Ent) -> String:
	return "p" if h.disp == "freund" else "x"

func fire_h(h: Ent, tx: float, ty: float, th: float) -> void:
	src_now = h
	var wp: Dictionary = Data.HW[h.w]
	h.bc += 1
	h.cd = wp.rate
	if h.bc >= wp.burst:
		h.bc = 0
		h.cd = wp.pause + rnd(0, 0.5)
	var a := atan2(ty - h.y, tx - h.x)
	var x0 := h.x + cos(a) * 20
	var z0 := h.y + sin(a) * 20
	var dd := hyp(tx - x0, ty - z0)
	var off: float = dd * wp.spr + 8
	for i in wp.pel:
		shoot3(x0, z0, 36, tx + rnd(-off, off), ty + rnd(-off, off), th + rnd(-off, off) * 0.4, 1900, wp.dmg, false, 0.9, team(h))
	muzzle_flash(Vector3(x0, gh(x0, z0) + 36, z0), 0.8)
	Sfx.play_at(self, "npc_shot", Vector3(h.x, 40 + gh(h.x, h.y), h.y), 0.9)
	src_now = null

func human_die(h: Ent, by_p: bool) -> void:
	spark(h.x, h.y, 0xff4a2a, 14, 30)
	Sfx.play_at(self, "hurt", Vector3(h.x, 40, h.y))
	var c := Crate.new()
	c.x = h.x; c.y = h.y; c.rare = true; c.sack = true
	c.bag = {"s": h.bag.s + ri(2, 4), "e": h.bag.e + ri(1, 2), "k": h.bag.k} if auth else h.bag
	if co and auth:
		co.ev("hd", [h.id, c.bag.s, c.bag.e, c.bag.k, int(h.get_meta("by", 0))])
	crates.append(c)
	if h.disp == "freund":
		fx(h.x, h.y, "%s ist gefallen" % h.n, "#aaa2c2")
		if h.rev:
			say(h, "Lauf weiter. Ohne mich.", true)
	elif by_p:
		pk += 1
		fx(h.x, h.y, "%s besiegt" % h.n, "#ff8a2a")

func say(h: Ent, txt: String, force := false) -> void:
	if over or not Data.S.snd or Data.S.get("voice", true) == false:
		return
	var nw := now_ms()
	if not force and (nw < say_t or nw < h.say_t):
		return
	var d := dist_p(h)
	if d > 650:
		return
	say_t = nw + 2600
	h.say_t = nw + 7000
	var fem := Data.FEM.has(h.n)
	var vk := Sfx.voice_key(txt, fem)
	if vk != "":
		Sfx.play_at(self, vk, Vector3(h.x, 40 + gh(h.x, h.y), h.y), maxf(0.45, 1 - d / 650))
		return
	var shout := txt.ends_with("!")
	var fr := h.disp == "freund"
	var pitch := clampf((1.12 if fem else 0.88) + h.vp + (0.12 if shout else 0.0) - (0.0 if fr else 0.06) + rnd(-0.05, 0.05), 0.1, 2.0)
	var rate := minf(1.6, (1.18 if shout else 1.04) + h.vr + rnd(-0.04, 0.06))
	if shout:
		Sfx.play("breath")
	Sfx.speak(txt, fem, h.vi, pitch, rate, maxf(0.3, 1 - d / 650))

func say_fx(h: Ent, txt: String) -> void:
	var nw := now_ms()
	if co and auth and nw > h.say_net:
		h.say_net = nw + 7000
		co.evu("say", [h.id, txt])
	if nw < say_t or nw < h.say_t or dist_p(h) > 650:
		return
	fx(h.x, h.y, "%s: „%s“" % [h.n, txt], "#5fe08a" if h.disp == "freund" else "#ff8a7a")
	say(h, txt)

## Markieren: Ziel unter dem Fadenkreuz suchen, hervorheben und beschreiben
const SCAN_N := {"d": "ERNTER-DROHNE", "w": "ERNTER-LÄUFER", "t": "GESCHÜTZTURM", "b": "KOLOSS"}
const SCAN_W := {"d": "Energieschuss, Doppelschuss, zielt voraus", "w": "Doppelkanonen, Dreiersalve", "t": "Fünferfolge, große Reichweite", "b": "Fünfersalve, Stoßwelle im Nahkampf"}
const SCAN_L := {"d": "manchmal 1 Glutkern", "w": "2 Glutkern, 3 Elektronik", "t": "1 Glutkern, 2 Elektronik", "b": "6 Glutkern, 8 Elektronik"}
const SCAN_TIP := {"d": "Wendig und zielt voraus – Haken schlagen, aus Deckung feuern.", "w": "In Deckung bleiben, zwischen den Salven feuern.", "t": "Bewegt sich nicht – außerhalb des Sichtkegels umgehen.", "b": "Abstand halten, nicht in die Stoßwelle laufen."}

func scan() -> void:
	if over or paused or not p.act() or scan_cd > 0.0:
		return
	scan_cd = 0.4
	var rc := rig_c()
	var c: Vector3 = rc.cam
	var dv: Vector3 = rc.dir
	var best = null
	var bs := 1e9
	var cands := []
	for e in en:
		if e.hp > 0:
			cands.append([e, e.h, e.r])
	for h in hu:
		if h.hp > 0:
			cands.append([h, 34.0, 14.0])
	for q in cands:
		var e = q[0]
		var v := Vector3(e.x - c.x, q[1] - c.y, e.y - c.z)
		var tt := v.dot(dv)
		if tt < 20 or tt > 1200:
			continue
		var perp := (v - dv * tt).length()
		if perp > q[2] + 12 + tt * 0.035:
			continue
		var sc := perp / tt
		if sc < bs and los(c.x, c.z, c.y, e.x, e.y, q[1]):
			bs = sc
			best = e
	Sfx.play("beep")
	if best == null:
		scan_info = {"title": "KEIN ZIEL", "col": Data.C_MUTE, "lines": ["Fadenkreuz auf einen Ernter oder Läufer richten."]}
		scan_t = 1.6
		return
	var e = best
	e.mark = 10.0
	var dm := int(round(hyp(e.x - p.x, e.y - p.y) / 27.6))
	var lines := []
	if e.t == "h":
		var known: bool = e.rev
		var fr: bool = e.disp == "freund"
		scan_info = {"title": ("LÄUFER · " + e.n.to_upper()) if known else "LÄUFER · UNBEKANNT",
			"col": (Data.C_OK if fr else Data.C_BAD) if known else Data.C_WARN}
		lines.append("Haltung: " + (("freundlich" if fr else "feindlich") if known else "unbekannt – ansprechen oder beobachten"))
		lines.append("Leben %d / %d · Entfernung %d m" % [ceili(e.hp), int(e.mx), dm])
		lines.append("Waffe: " + str(Data.WP.get(e.w, {"n": "?"}).n))
		lines.append("Wenn besiegt: Tasche mit Schrott und Elektronik")
		if known and not fr:
			lines.append("Ein Treffer macht ihn sofort aggressiv.")
	else:
		var st: String = {"hunt": "greift an (rot)", "sus": "misstrauisch (gelb)", "search": "sucht dich (gelb)"}.get(e.st, "Patrouille (blau)")
		scan_info = {"title": SCAN_N.get(e.t, "ERNTER"), "col": Data.C_ACC}
		lines.append("Leben %d / %d · Entfernung %d m" % [ceili(e.hp), int(e.mx), dm])
		lines.append("Zustand: " + st)
		lines.append("Waffe: " + SCAN_W.get(e.t, "?"))
		lines.append("Beute: " + SCAN_L.get(e.t, "?"))
		if e.st != "hunt":
			lines.append("Unbemerkt getroffen: Schaden ×1,5")
		lines.append(SCAN_TIP.get(e.t, ""))
	scan_info["lines"] = lines
	scan_t = 6.0
	if Sfx.pad_on:
		Sfx.rumble(0.15, 0.05, 60)

func reveal(h: Ent, q: Player = null) -> void:
	if h.rev:
		return
	h.rev = true
	var fr := h.disp == "freund"
	if co and auth:
		co.ev("rev", [h.id, q.id if q else 1])
	var line: String = pick(Data.SAY_F if fr else Data.SAY_X)
	fx(h.x, h.y, "%s: „%s“" % [h.n, line], "#5fe08a" if fr else "#ff5a4d")
	say(h, line, true)
	if fr and (q == null or q == p):
		var med: bool = heals < Data.ausr().med and randf() < 0.5
		if med:
			heals += 1
		else:
			pouch.s += 3
			pouch.e += 1
			res += 15
		get_tree().create_timer(1.5).timeout.connect(func():
			if is_instance_valid(self) and not over:
				fx(h.x, h.y, "+1 Verband" if med else "+3 Schrott +1 Elektronik +15 Patronen", "#3fd0b8" if med else "#efe8da")
				Sfx.play("pickup")
				say(h, "Hier, nimm den Verband!" if med else "Nimm das, ich hab genug Schrott!", true))
	elif not fr:
		Sfx.play_at(self, "alert", Vector3(h.x, 40, h.y))

## Wie gut sieht der Ernter/Läufer den Spieler p? (p überdeckt hier den eigenen Spieler)
func see_p(e: Ent, p: Player) -> float:
	var d := maxf(1.0, hyp(e.x - p.x, e.y - p.y))
	var PH := p.ph()
	var bush := p.bush
	var moving := p.mov
	if bush and p.crouch and d > 55:
		return 0.0
	var rng: float = {"d": 380.0, "t": 460.0, "b": 430.0}.get(e.t, 330.0) * M.get("vis", 1.0) * (0.6 if p.crouch else 1.0) * (0.5 if bush else 1.0) * (1.0 if moving else 0.8)
	if e.st == "hunt":
		rng *= 1.5
	var d3 := hyp(d, e.h - PH)
	if d3 > rng:
		return 0.0
	if e.st != "hunt" and d > 45:
		var a := absf(wrapa(atan2(p.y - e.y, p.x - e.x) - e.fa))
		if a > {"d": 0.8, "t": 0.55, "b": 0.85}.get(e.t, 0.62):
			return 0.0
	if not los(e.x, e.y, e.h, p.x, p.y, PH):
		return 0.0
	return maxf(0.05, 1 - d3 / rng)

## Lärm des eigenen Spielers. Beim Gast geht er an den Gastgeber.
func noise_at(r: float) -> void:
	if auth:
		noise_from(p, r)
	else:
		co.noise(r)

func noise_from(p: Player, r: float) -> void:
	for h in hu:
		if h.hp > 0 and h.disp != "freund" and h.st != "hunt" and hyp(h.x - p.x, h.y - p.y) < r:
			h.aw = maxf(h.aw, 0.75); h.lx = p.x; h.ly = p.y; h.st = "search"; h.s_t = 8; h.tq = p
	for e in en:
		if e.st != "hunt" and hyp(e.x - p.x, e.y - p.y) < r:
			e.aw = maxf(e.aw, 0.75); e.lx = p.x + rnd(-60, 60); e.ly = p.y + rnd(-60, 60); e.st = "search"; e.s_t = 8; e.ot = 0; e.tq = p

## Zielwahl: wer zuletzt gesehen wurde, sonst der nächste. Im Einzelspieler immer der eigene Spieler.
func _tq(e: Ent) -> Player:
	if e.tq != null and e.tq.act() and tgts.has(e.tq):
		return e.tq
	var best := nobody
	var bd := 1e9
	for q in tgts:
		var d := hyp(e.x - q.x, e.y - q.y)
		if d < bd:
			bd = d
			best = q
	e.tq = best if best != nobody else null
	return best

## Sichtprüfung gegen alle Spieler; wechselt auf den am besten sichtbaren
func _look(e: Ent) -> float:
	if tgts.size() == 1:
		e.tq = tgts[0]
		return see_p(e, tgts[0])
	var bv := 0.0
	var bq: Player = null
	var bs := 0.0
	for q in tgts:
		var v := see_p(e, q)
		if v <= 0.0:
			continue
		var sc := v + (0.3 if q == e.tq else 0.0)
		if sc > bs:
			bs = sc
			bv = v
			bq = q
	if bq:
		e.tq = bq
	elif e.st == "patrol":
		e.tq = null   # ahnungslos: auf den nächsten Spieler achten
	return bv

func near_pl(x: float, y: float) -> float:
	var d := 1e9
	for q in tgts:
		d = minf(d, hyp(x - q.x, y - q.y))
	return d

func crouch() -> void:
	if not over and not paused and p.act():
		p.crouch = not p.crouch

func heal() -> void:
	if over or paused or not p.act():
		return
	if heals <= 0:
		fx(p.x, p.y, "Keine Verbände mehr", "#ff5a4d")
		return
	if heal_t > 0:
		return
	if p.hp >= p.mx:
		fx(p.x, p.y, "Volle Gesundheit", "#efe8da")
		return
	heals -= 1
	heals_used += 1
	heal_t = HEAL_T
	Sfx.play("heal")
	fx(p.x, p.y, "+ Verband", "#5fe08a")
	Sfx.rumble(0.25, 0, 150)
	heal_tick = 0.0
	heal_acc = 0.0

## Munitionsvorrat passend zur Waffe (normale Patronen oder Sondermunition)
## Vorrat für diese Waffe (beim Raketenwerfer in Raketen: je Rakete „per“ Sondermunition)
func pool_of(w: Dictionary) -> int:
	return res_s / int(w.get("per", 1)) if w.get("am", "n") == "s" else res

func take_pool(w: Dictionary, n: int) -> int:
	if w.get("am", "n") == "s":
		var per: int = int(w.get("per", 1))
		var t := mini(n, res_s / per)
		res_s -= t * per
		return t
	var t2 := mini(n, res)
	res -= t2
	return t2

func reload() -> void:
	if rel_t > 0 or not p.act():
		return
	var w := cur_w()
	if ammo[w.id] >= w.mag:
		return
	if pool_of(w) <= 0:
		if no_ammo_t <= 0.0:
			no_ammo_t = 1.2
			fx(p.x, p.y, "Keine %s mehr" % ("Sondermunition" if w.get("am", "n") == "s" else "Munition"), "#ff5a4d")
		return
	rel_t = w.rel
	if prun:
		prun.reload(w.rel)
	if co:
		co.allu("rl", [])
	Sfx.play("reload_" + str(w.id) if Sfx.streams.has("reload_" + str(w.id)) else "reload_a")

func swap_w() -> void:
	if slots.size() < 2 or over or paused or not p.act():
		return
	cur = 1 - cur
	rel_t = 0
	cd = 0.35
	_build_gun()
	Sfx.play("swap")
	fx(p.x, p.y, cur_w().n, "#efe8da")

## Wem folgt die Kamera? (im Koop nach dem Ausscheiden: einem Mitspieler)
func view_p() -> Player:
	return co.view() if co else p

## Kamera hinter der Schulter
func rig_c() -> Dictionary:
	var p := view_p()
	var me := p == self.p
	var cp := cos(p.pitch)
	var ca := cos(p.ang)
	var sa := sin(p.ang)
	var dir := Vector3(ca * cp, sin(p.pitch), sa * cp)
	var A := ads if me else 0.0
	var jz := p.jz
	var el := p.el
	var cr := self.cr if me else p.cr
	if p.down:
		cr = 1.6
	var pv := Vector3(p.x - sa * (30 + 12 * A), 52 + 2 * A - 14 * cr + jz * 0.85 + el - (land_off() if me else 0.0), p.y + ca * (30 + 12 * A))
	var mb := 120.0 - 48 * A
	var bd := mb
	var d := 14.0
	while d <= mb:
		if blocked(pv.x - dir.x * d, pv.z - dir.z * d, pv.y - dir.y * d, 8):
			bd = maxf(14.0, d - 10)
			break
		d += 7
	return {"dir": dir, "pv": pv, "cam": Vector3(pv.x - dir.x * bd, maxf(8.0, pv.y - dir.y * bd), pv.z - dir.z * bd)}

## Abstand eines Punktes zur Flugbahn a->b (3D)
static func seg_d3(ax: float, az: float, ah: float, bx: float, bz: float, bh: float, px: float, pz: float, ph: float) -> float:
	var a := Vector3(ax, ah, az)
	var d := Vector3(bx, bh, bz) - a
	var l2 := d.length_squared()
	var t := 0.0 if l2 < 1e-6 else clampf((Vector3(px, ph, pz) - a).dot(d) / l2, 0.0, 1.0)
	return (a + d * t).distance_to(Vector3(px, ph, pz))

## Trifft die Kugel (Flugbahn vom letzten Bild bis jetzt) eine stehende Figur?
## Figur = senkrechte Säule mit Radius r und Höhe top.
static func hit_body(ax: float, az: float, ah: float, b, px: float, pz: float, r: float, top: float, bottom := 0.0) -> bool:
	var dx: float = b.x - ax
	var dz: float = b.y - az
	var l2 := dx * dx + dz * dz
	var t := 0.0 if l2 < 1e-6 else clampf(((px - ax) * dx + (pz - az) * dz) / l2, 0.0, 1.0)
	var cx := ax + dx * t
	var cz := az + dz * t
	var ch: float = ah + (b.h - ah) * t
	return hyp(px - cx, pz - cz) < r and ch < top and ch > bottom

## Ziele als {x, y, h, r, e}
func aim_targets() -> Array:
	var L := []
	for e in en:
		if e.hp > 0:
			L.append({"x": e.x, "y": e.y, "h": e.h, "r": e.r, "e": e})
	for h in hu:
		if h.hp > 0 and (h.rev or h.st == "hunt") and h.disp != "freund":
			L.append({"x": h.x, "y": h.y, "h": 34.0, "r": 13.0, "e": h})
	if pvp:
		for q in co.mates:
			if q.act():
				L.append({"x": q.x, "y": q.y, "h": 34.0 + q.jz + q.el, "r": 13.0, "e": q})
	return L

func aim_t(rc: Dictionary) -> Dictionary:
	var c: Vector3 = rc.cam
	var d: Vector3 = rc.dir
	# direkt über die Listen (ohne Zwischenliste) – wird mehrmals pro Bild gebraucht
	var bt := 1e9
	var bp := Vector3.ZERO
	var k := 1.0 - 0.5 * ads
	for e in en:
		if e.hp <= 0:
			continue
		var tt := (e.x - c.x) * d.x + (e.h - c.y) * d.y + (e.y - c.z) * d.z
		if tt < 30 or tt > 780 or tt >= bt:
			continue
		var q := Vector3(e.x - c.x - d.x * tt, e.h - c.y - d.y * tt, e.y - c.z - d.z * tt)
		var lim := (e.r + 8 + tt * 0.045) * k
		if q.length_squared() < lim * lim:
			bt = tt
			bp = Vector3(e.x, e.h, e.y)
	for h in hu:
		if h.hp <= 0 or not (h.rev or h.st == "hunt") or h.disp == "freund":
			continue
		var tt := (h.x - c.x) * d.x + (34.0 - c.y) * d.y + (h.y - c.z) * d.z
		if tt < 30 or tt > 780 or tt >= bt:
			continue
		var q := Vector3(h.x - c.x - d.x * tt, 34.0 - c.y - d.y * tt, h.y - c.z - d.z * tt)
		var lim := (13.0 + 8 + tt * 0.045) * k
		if q.length_squared() < lim * lim:
			bt = tt
			bp = Vector3(h.x, 34.0, h.y)
	# PvP: Strahl aus der Kamera gegen die Figur der anderen Spieler (stehende Säule).
	# Ziel ist genau der Punkt unter dem Fadenkreuz, damit Kopf, Arme und Beine treffen, nicht nur die Mitte.
	if pvp:
		var d2 := Vector2(d.x, d.z)
		var a2 := d2.length_squared()
		for q in co.mates:
			if not q.act() or a2 < 1e-6:
				continue
			var o := Vector2(c.x - q.x, c.z - q.y)
			var b2 := 2.0 * o.dot(d2)
			var c2 := o.length_squared() - PL_R * PL_R
			var disc := b2 * b2 - 4.0 * a2 * c2
			if disc < 0.0:
				continue
			var t0 := (-b2 - sqrt(disc)) / (2.0 * a2)
			var t1 := (-b2 + sqrt(disc)) / (2.0 * a2)
			var lo_h: float = q.jz + q.el
			var hi_h: float = pl_top(q)
			for tt in [t0, (t0 + t1) / 2.0]:
				if tt < 20 or tt > 1400 or tt >= bt:
					continue
				var hy: float = c.y + d.y * tt
				if hy >= lo_h and hy <= hi_h:
					bt = tt
					bp = c + d * tt
					# etwas in die Figur hinein, damit die Linie von der Mündung sie sicher schneidet
					bp.x = lerpf(bp.x, q.x, 0.5)
					bp.z = lerpf(bp.z, q.y, 0.5)
					break
	if bt < 1e8:
		return {"p": bp, "lock": true}
	var tt := 780.0
	if d.y < -0.01:
		tt = minf(tt, -c.y / d.y)
	return {"p": c + d * tt, "lock": false}

func fire_p(w: Dictionary) -> void:
	if w.has("rk"):
		_fire_rl(w)
		return
	var a := aim_t(rig_c())
	var ap: Vector3 = a.p
	var ca := cos(p.ang)
	var sa := sin(p.ang)
	var L: float = 8 + w.mz
	var x0 := p.x + ca * L - sa * 2.2
	var z0 := p.y + sa * L + ca * 2.2
	var dd := hyp3(ap.x - x0, ap.z - z0, ap.y - 34)
	var off: float = dd * w.spr * (1 - 0.7 * ads)
	var h0: float = 34 - 12 * cr + jz + el
	for i in w.pel:
		var tx: float = ap.x + rnd(-off, off)
		var tz: float = ap.z + rnd(-off, off)
		var th: float = ap.y + rnd(-off, off) * 0.7
		# Treffer sofort entscheiden: gerade Linie von der Mündung, so wie der Schütze das Ziel gerade sieht.
		# Die Kugel danach fliegt nur noch als Leuchtspur bis zum Einschlag.
		var dv := Vector3(tx - x0, th - h0, tz - z0)
		if dv.length_squared() < 1e-6:
			dv = Vector3(cos(p.ang), 0, sin(p.ang))
		dv = dv.normalized()
		var dmg: float = w.dmg * p.dm
		var hit := _trace_shot(x0, z0, h0, dv, w.range)
		shoot3(x0, z0, h0, x0 + dv.x, z0 + dv.z, h0 + dv.y, w.spd, dmg, true, maxf(0.001, float(hit.d)) / w.spd)
		bul[-1].tr = true
		var hd: float = hit.d
		var hp: Vector3 = Vector3(x0, h0, z0) + dv * hd
		if hit.e is Player:
			_my_hit_pl(hit.e, dmg, hp)
		elif hit.e is Ent and hit.hu:
			_my_hit_h(hit.e, dmg, hp)
		elif hit.e is Ent:
			_my_hit_e(hit.e, dmg, hp, Vector3(dv.x, dv.y, dv.z) * w.spd)

## Raketenwerfer: Ziel sofort bestimmen (wie bei Kugeln), die Rakete fliegt sichtbar dorthin und
## explodiert. Die Druckwelle trifft alle Ernter und feindlichen Läufer im Umkreis (auch mehrere Drohnen).
func _fire_rl(w: Dictionary) -> void:
	var a := aim_t(rig_c())
	var ap: Vector3 = a.p
	var ca := cos(p.ang)
	var sa := sin(p.ang)
	var L: float = 8 + w.mz
	var x0 := p.x + ca * L - sa * 2.2
	var z0 := p.y + sa * L + ca * 2.2
	var h0: float = 34 - 12 * cr + jz + el
	var dd := hyp3(ap.x - x0, ap.z - z0, ap.y - h0)
	var off: float = dd * w.spr * (1 - 0.7 * ads)
	var dv := Vector3(ap.x + rnd(-off, off) - x0, ap.y - h0, ap.z + rnd(-off, off) - z0)
	if dv.length_squared() < 1e-6:
		dv = Vector3(ca, 0, sa)
	dv = dv.normalized()
	var hit := _trace_shot(x0, z0, h0, dv, w.range)
	var d: float = maxf(4.0, float(hit.d))
	var gy := gh(x0, z0)
	var mz := Vector3(x0, gy + h0, z0)
	var tg := Vector3(x0 + dv.x * d, 0, z0 + dv.z * d)
	tg.y = gh(tg.x, tg.z) + maxf(4.0, h0 + dv.y * d)
	if co:
		co.all("pr", [mz, tg])
	prk(mz, tg, true, w)

## Rakete eines Spielers in die Welt setzen. mine = eigener Schuss (nur dann gibt es Schaden).
func prk(mz: Vector3, tg: Vector3, mine: bool, w: Dictionary = Data.WP.rl) -> void:
	_mats_fx()
	var r := Rkt.new()
	r.pl = true
	r.mine = mine
	r.x = mz.x; r.y = mz.z; r.h = mz.y - gh(mz.x, mz.z)
	var spd: float = w.spd
	r.v = (tg - mz).normalized() * spd
	r.life = mz.distance_to(tg) / spd
	r.home = 0.0
	r.dmg = w.dmg * (p.dm if mine else 1.0)
	r.rad = w.rk
	var n := Node3D.new()
	world.add_child(n)
	n.global_position = mz
	var body := addm(cy(1.4, 1.4, 9, 8), mat(0x4a4f3a, 0.6), 0, 0, 0, n)
	body.rotation.x = PI / 2
	var tip := addm(cy(0, 1.4, 3.0, 8), mat(0xc83a2a, 0.6), 0, 0, -6.0, n)
	tip.rotation.x = -PI / 2
	for i in 4:
		var f := addm(bx(0.3, 2.6, 2.4), mat(0x2c2f26), 0, 0, 3.8, n)
		f.rotation.z = i * PI / 2
	var fl := addm(sph(2.0, 8, 6), _glow_add(Color(1.0, 0.75, 0.35, 0.95)), 0, 0, 5.6, n, false)
	fl.scale = Vector3(1, 1, 2.4)
	n.scale = Vector3.ONE * 1.4
	if r.v.length() > 1.0:
		n.look_at(mz + r.v, Vector3.UP)
	r.node = n
	r.sm = smoke_fx(n, Vector3(0, 0, 6), 12, 0.2)
	r.sm.lifetime = 1.6
	r.sm.amount = 40
	r.sm.initial_velocity_min = 3
	r.sm.initial_velocity_max = 10
	rkts.append(r)
	muzzle_flash(mz, 2.2)
	if not mine:
		Sfx.play_at(self, "gun_rl", mz, 1.0)
	smoke_fx_puff(mz)

## kleine Rauchwolke an der Mündung
func smoke_fx_puff(pos: Vector3) -> void:
	var n := Node3D.new()
	world.add_child(n)
	n.global_position = pos
	var sm := smoke_fx(n, Vector3.ZERO, 22, 0.75)
	sm.one_shot = true
	sm.explosiveness = 0.8
	sm.amount = 14
	var d := Deb.new()
	d.node = n
	d.rest = true
	d.life = 3.0
	debs.append(d)

## Druckwelle der eigenen Rakete: Schaden an allem im Umkreis, nach außen schwächer
func _rl_blast(x: float, z: float, h: float, dmg: float, rad: float) -> void:
	if auf:
		auf.blast(x, z, rad)
	var gy := gh(x, z)
	var c := Vector3(x, gy + h, z)
	for e in en.duplicate():
		if e.hp <= 0:
			continue
		var ep := Vector3(e.x, gh(e.x, e.y) + e.h, e.y)
		var d := maxf(0.0, c.distance_to(ep) - e.r)
		if d < rad:
			_my_hit_e(e, dmg * (1.0 - 0.4 * d / rad), ep, (ep - c).normalized() * 300.0)
	for hh in hu:
		if hh.hp <= 0 or team(hh) == "p":
			continue
		var hp := Vector3(hh.x, gh(hh.x, hh.y) + 30.0, hh.y)
		var d2 := c.distance_to(hp)
		if d2 < rad:
			_my_hit_h(hh, dmg * (1.0 - 0.4 * d2 / rad), hp)
	if pvp:
		for q in co.mates:
			if not q.act():
				continue
			var qp := Vector3(q.x, gh(q.x, q.y) + 30.0 + q.jz + q.el, q.y)
			var d3 := c.distance_to(qp)
			if d3 < rad and los(x, z, h + 6.0, q.x, q.y, 30.0 + q.jz + q.el):
				_my_hit_pl(q, dmg * Data.PVP_RL * (1.0 - 0.4 * d3 / rad), qp)

## Eigener Schuss als gerade Linie (Länge L): erster Ernter oder feindlicher Läufer davor,
## Wände und Boden halten auf. Ergebnis: {d = Entfernung bis Treffer/Einschlag, e = Ziel oder null, hu}
func _trace_shot(x0: float, z0: float, h0: float, dv: Vector3, L: float) -> Dictionary:
	if dv.y < -1e-4:
		L = minf(L, (h0 - 1.0) / -dv.y)
	L = maxf(L, 0.0)
	var x1 := x0 + dv.x * L
	var z1 := z0 + dv.z * L
	var h1 := h0 + dv.y * L
	var tw := seg_wall(x0, z0, h0, x1, z1, h1)
	if tw >= 0.0 and tw <= 1.0:
		L *= tw
		x1 = x0 + dv.x * L; z1 = z0 + dv.z * L; h1 = h0 + dv.y * L
	var best := L
	var be = null
	var bhu := false
	for e in en:
		if e.hp <= 0:
			continue
		var tt := (e.x - x0) * dv.x + (e.h - h0) * dv.y + (e.y - z0) * dv.z
		if tt < -(e.r + 5) or tt > best + e.r + 5:
			continue
		if seg_d3(x0, z0, h0, x1, z1, h1, e.x, e.y, e.h) < e.r + 5:
			var d := clampf(tt - e.r * 0.5, 0.0, L)
			if d < best or be == null:
				best = d; be = e; bhu = false
	var sb := Bul.new()
	sb.x = x1; sb.y = z1; sb.h = h1
	for h in hu:
		if h.hp <= 0 or team(h) == "p":
			continue
		if hit_body(x0, z0, h0, sb, h.x, h.y, 14.0, 56.0):
			var tt := clampf((h.x - x0) * dv.x + (h.y - z0) * dv.z, 0.0, L)
			if tt < best or be == null:
				best = tt; be = h; bhu = true
	# PvP: die anderen Spieler (Säule wie beim eigenen Spieler, geduckt niedriger)
	if pvp:
		for q in co.mates:
			if not q.act():
				continue
			if hit_body(x0, z0, h0, sb, q.x, q.y, PL_R, pl_top(q), q.jz + q.el):
				var tt := clampf((q.x - x0) * dv.x + (q.y - z0) * dv.z, 0.0, L)
				if tt < best or be == null:
					best = tt; be = q; bhu = false
	return {"d": best if be != null else L, "e": be, "hu": bhu}

## Eigener Treffer an einem Ernter (Einzelspieler/Gastgeber: Schaden sofort, Gast: an den Gastgeber melden)
func _my_hit_e(e: Ent, dmg: float, pos: Vector3, dir: Vector3) -> void:
	hm = 0.16
	var sb := 1.5 if e.st != "hunt" else 1.0
	if sb > 1:
		fx(e.x, e.y, "×1,5", "#f5c51a")
	Sfx.hit()
	Sfx.rumble(0.2, 0.05, 45)
	var dm: float = dmg * sb
	dmg_num(pos.x, pos.z, pos.y, dm, "#f5c51a" if sb > 1 else ("#ff5a2a" if e.hp - dm <= 0 else "#ffffff"))
	spark(pos.x, pos.z, 0xffd27a, 5, pos.y)
	if auth:
		hit_e(e, dm, dir, p)
	else:
		e.hit = 0.08
		co.hit("e", e.id, dm, dir)

## PvP: Trefferfläche der anderen Spieler (Säule um die ganze Figur, Kopf inklusive)
const PL_R := 16.0
func pl_top(q: Player) -> float:
	return (42.0 if q.crouch else 60.0) + q.jz + q.el

## PvP: eigener Treffer an einem anderen Spieler. Den Schaden rechnet sein PC (Meldung „ph“).
func _my_hit_pl(q: Player, dmg: float, pos: Vector3) -> void:
	if q.run:
		q.run.hit()
	spark(pos.x, pos.z, 0xff4a2a, 4, pos.y)
	Sfx.hit_body()
	Sfx.rumble(0.2, 0.05, 45)
	dmg_num(pos.x, pos.z, pos.y, dmg, "#ff5a2a" if q.hp - dmg <= 0 else "#ffffff")
	hm = 0.16
	if q.hp - dmg <= 0:
		hm_k = 0.4
	co.pvp_hit(q, dmg)

## Eigener Treffer an einem feindlichen Läufer
func _my_hit_h(h: Ent, dmg: float, pos: Vector3) -> void:
	h.hit = 0.15
	if h.run:
		h.run.hit()
	spark(pos.x, pos.z, 0xff4a2a, 4, pos.y)
	Sfx.hit_body()
	Sfx.rumble(0.2, 0.05, 45)
	dmg_num(pos.x, pos.z, pos.y, dmg, "#ff5a2a" if h.hp - dmg <= 0 else "#ffffff")
	hm = 0.16
	if h.hp - dmg <= 0:
		hm_k = 0.4
	if auth:
		hit_h(h, dmg, p, "p")
	else:
		co.hit("h", h.id, dmg, Vector3.ZERO)

# ---------- Eingabe ----------
func _unhandled_input(e: InputEvent) -> void:
	if over:
		return
	# reines PC-Spiel: Touch-Eingaben werden ignoriert
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		return
	if e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or mouse_down:
			mouse_d += e.relative
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and not paused:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			mouse_ads = e.pressed
		elif e.button_index == MOUSE_BUTTON_MIDDLE and e.pressed:
			scan()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = e.pressed
			if e.pressed and not Data.touch_dev and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			swap_w()
	elif e.is_action_pressed("pause") or e.is_action_pressed("pad_pause"):
		if e.is_action_pressed("pause") and e is InputEventKey and e.keycode == KEY_ESCAPE and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_req.emit(not paused)
		get_viewport().set_input_as_handled()
	elif paused or unpause_t > 0:
		return
	elif co and not p.act():
		if e.is_action_pressed("jump") or e.is_action_pressed("pad_jump") or e.is_action_pressed("pad_swap"):
			co.next_view()
	elif e.is_action_pressed("heal") or e.is_action_pressed("pad_heal"):
		heal()
	elif e.is_action_pressed("reload") or e.is_action_pressed("pad_reload"):
		reload()
	elif e.is_action_pressed("crouch") or e.is_action_pressed("pad_crouch"):
		crouch()
	elif e.is_action_pressed("pad_sprint"):
		spr_t = not spr_t
		if spr_t:
			p.crouch = false
	elif e.is_action_pressed("pad_swap"):
		swap_w()
	elif e.is_action_pressed("slot1") and cur != 0:
		swap_w()
	elif e.is_action_pressed("scan"):
		scan()
	elif e.is_action_pressed("slot2") and cur != 1:
		swap_w()

func _touch(e: InputEventScreenTouch) -> void:
	var vs := get_viewport().get_visible_rect().size
	var pos: Vector2 = e.position
	if e.pressed:
		if paused:
			return
		var o := {"id": e.index, "ox": pos.x, "oy": pos.y, "x": pos.x, "y": pos.y, "lx": pos.x, "ly": pos.y, "t0": now_ms(), "fire": false, "moved": false, "hold": false}
		if pos.x < vs.x / 2:
			if mv == null:
				mv = o
		elif pos.distance_to(hud.hb()) < 30:
			heal()
		elif slots.size() > 1 and pos.distance_to(hud.wb()) < 30:
			swap_w()
		elif pos.distance_to(hud.cb()) < 30:
			crouch()
		elif pos.distance_to(hud.jb()) < 30:
			t_jump = true
		elif am == null:
			o.fire = hud.show_fire() and pos.distance_to(hud.fbp()) < 44
			am = o
	else:
		if mv and mv.id == e.index:
			mv = null
		if am and am.id == e.index:
			if not am.fire and not am.moved and not am.hold and now_ms() - am.t0 < 260:
				tap_fire = true
				tap_at = now_ms()
			am = null

func _pad() -> Dictionary:
	if not Sfx.pad_on or Sfx.pad_dev < 0:
		return {}
	var d := Sfx.pad_dev
	var l := _dz(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y), 0.18)
	var r := _dz(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y), 0.15)
	var ads := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.3
	var rb := Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER)
	# RB feuert nur ohne Zielen; beim Zielen (LT) markiert RB das Ziel
	var fire := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > 0.3 or (rb and not ads)
	return {"lx": l.x, "ly": l.y, "rx": signf(r.x) * r.x * r.x * 1.2 + r.x * 0.2, "ry": signf(r.y) * r.y * r.y * 1.1 + r.y * 0.2,
		"fire": fire, "ads": ads, "rb": rb}

static func _lin(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)

static func _dz(x: float, y: float, d: float) -> Vector2:
	var m := hyp(x, y)
	if m < d:
		return Vector2.ZERO
	var k := minf(1.0, (m - d) / (1 - d)) / m
	return Vector2(x * k, y * k)

# ---------- Spielschleife ----------
func _process(dt: float) -> void:
	dt = minf(0.07, dt)
	unpause_t = maxf(0.0, unpause_t - dt)
	if over:
		if ar_snd and ar_snd.playing and ar_snd.stream == Sfx.streams.get("ar_loop"):
			_ar_sound(false)
		_draw3d(dt)
		return
	if co and co.wait:
		_draw3d(dt)
		return
	if co == null:
		Net.beat(self, dt)
	if not paused or co:
		step(dt)
	else:
		unpause_t = 0.15
		if ar_snd and ar_snd.playing and ar_snd.stream == Sfx.streams.get("ar_loop"):
			ar_snd.stop()
	if over:
		return
	_draw3d(dt)

func step(dt: float) -> void:
	if emp_t > 0.0:
		_emp_step(dt)
		return
	t += dt
	if part_n:
		part_core.rotation.y += dt * 1.2
		part_core.position.y = 34.0 + sin(t * 2.0) * 4.0
		if part_light:
			part_light.light_energy = 3.0 + sin(t * 3.0) * 0.8
	if co:
		co.tick(dt)
	if nuke_t > 0.0:
		_nuke_step(dt)
		return
	# Zeitlimit: Warnungen, dann die Bombe (PvP: eigene Rundenzeit, siehe raid_coop.gd)
	var left := Data.RAID_T - t if not pvp else 1e9
	if pvp and Data.PVP_T - t <= 10.0 and int(ceil(Data.PVP_T - t)) != tick_s and Data.PVP_T - t > 0.0:
		tick_s = int(ceil(Data.PVP_T - t))
		Sfx.play("beep")
	if left <= 0.0 and beam_t <= 0.0 and p.out == 0:
		start_nuke()
		return
	for w in [[120.0, 1, "Noch 2 Minuten bis zum Bombenabwurf!"], [60.0, 2, "Noch 1 Minute – sofort zum Ausgang!"], [30.0, 3, "30 Sekunden!"]]:
		if left <= w[0] and warn_lvl < w[1] and p.out == 0:
			warn_lvl = w[1]
			fx(p.x, p.y - 30, w[2], "#ff4a3a")
			Sfx.play("siren")
			Sfx.rumble(0.3, 0.3, 400)
	if left <= 10.0 and int(ceil(left)) != tick_s and p.out == 0:
		tick_s = int(ceil(left))
		Sfx.play("beep")
		Sfx.rumble(0.0, 0.35, 90)
	# Spielertempo merken: Ernter zielen etwas voraus
	if dt > 0.0:
		pvx = lerpf(pvx, (p.x - _ppx) / dt, minf(1.0, dt * 6.0))
		pvy = lerpf(pvy, (p.y - _ppy) / dt, minf(1.0, dt * 6.0))
		if absf(pvx) > 600.0 or absf(pvy) > 600.0:
			pvx = 0.0; pvy = 0.0
	_ppx = p.x; _ppy = p.y
	imp_t -= dt
	if beam_t > 0.0:
		_beam_step(dt)
		if co == null or over or emp_t > 0.0:
			return
	elif p.down or p.out > 0:
		co.idle(dt)
	else:
		_player_step(dt)
	if over or (co == null and beam_t > 0.0):
		return
	_world_step(dt)

## Der eigene Spieler: Eingabe, Bewegung, Waffe, Kisten, Senderteil, Ausgänge
func _player_step(dt: float) -> void:
	var ix := Input.get_action_strength("right") - Input.get_action_strength("left")
	var iy := Input.get_action_strength("back") - Input.get_action_strength("fwd")
	var look := 0.0
	var pit := 0.0
	var fire := mouse_down
	var t_spr := false
	if mv:
		var dx: float = mv.x - mv.ox
		var dy: float = mv.y - mv.oy
		var l := hyp(dx, dy)
		if l > 6:
			var k := minf(1.0, l / 42.0)
			ix = dx / l * k
			iy = dy / l * k
			t_spr = l > 64
	if am:
		var ts: float = TS.get(Data.S.get("ts", "normal"), 1.0)
		look += (am.x - am.lx) * 0.0125 * ts
		am.lx = am.x
		pit -= (am.y - am.ly) * 0.009 * ts
		am.ly = am.y
		if not am.moved and hyp(am.x - am.ox, am.y - am.oy) > 14:
			am.moved = true
		if not am.fire and not am.moved and now_ms() - am.t0 > 170:
			am.hold = true
		if am.fire or am.hold:
			fire = true
	if touch_ui() and Data.S.af != false and aa_t and hyp(aa_t.x - p.x, aa_t.y - p.y) < 480:
		fire = true
	if tap_fire:
		if cd <= 0:
			fire = true
			tap_fire = false
		if now_ms() - tap_at > 600:
			tap_fire = false
	look += mouse_d.x * 0.0035
	pit -= mouse_d.y * 0.003
	mouse_d = Vector2.ZERO
	if Input.is_action_pressed("turn_l"):
		look -= 2.2 * dt
	if Input.is_action_pressed("turn_r"):
		look += 2.2 * dt
	var gp := _pad()
	if not gp.is_empty():
		# ruhig gehaltener Stick schickt keine neuen Meldungen, darum hier nachsehen
		if gp.fire or gp.ads or hyp(gp.lx, gp.ly) > 0.15 or hyp(gp.rx, gp.ry) > 0.05:
			Sfx.last_pad = true
		if hyp(gp.lx, gp.ly) > 0.15:
			ix = gp.lx
			iy = gp.ly
		var ps := Data.pad_speed()
		look += gp.rx * 2.8 * dt * ps
		pit -= gp.ry * 1.9 * dt * ps * (-1.0 if Data.S.get("pinv", false) else 1.0)
		if gp.fire:
			fire = true
	var rb_scan: bool = not gp.is_empty() and gp.rb and gp.ads
	if rb_scan and not rb_prev:
		scan()
	rb_prev = rb_scan
	var ads_on: bool = (not gp.is_empty() and gp.ads) or mouse_ads or ads_t
	if ads_on and not ads_prev:
		ads_t0 = 0.3
	ads_prev = ads_on
	ads_t0 = maxf(0.0, ads_t0 - dt)
	ads += ((1.0 if ads_on else 0.0) - ads) * minf(1.0, dt * 10)
	# Zielhilfe nur aus, solange wirklich mit der Maus gezielt wird
	var mouse_aim := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not Sfx.last_pad
	var AA := Data.aim_assist()
	if paused:
		# Koop: das Menü ist offen, die Welt läuft weiter – nur die Eingabe ruht
		ix = 0.0; iy = 0.0; look = 0.0; pit = 0.0
		fire = false
	var sens := (1 - 0.5 * ads) * ((0.45 if AA == "stark" else 0.6) if (aa_t and AA != "aus" and not mouse_aim) else 1.0)
	p.ang += look * sens
	p.pitch = clampf(p.pitch + pit * sens, -0.6, 0.85)
	aa_t = null
	if AA != "aus" and not mouse_aim:
		var rc := rig_c()
		var c: Vector3 = rc.cam
		var cone := (0.3 if AA == "stark" else 0.18) * (1 - 0.25 * ads)
		var best = null
		var bs := 1e9
		for tg in aim_targets():
			var vx: float = tg.x - c.x
			var vy: float = tg.h - c.y
			var vz: float = tg.y - c.z
			var dd := hyp3(vx, vy, vz)
			if dd > 680 or dd < 20:
				continue
			var dyw := wrapa(atan2(vz, vx) - p.ang)
			var dp := asin(clampf(vy / dd, -1, 1)) - p.pitch
			var sc := hyp(dyw, dp * 1.2)
			if sc < cone and sc < bs and los(c.x, c.z, c.y, tg.x, tg.y, tg.h):
				bs = sc
				best = {"e": tg.e, "dy": dyw, "dp": dp}
		if best:
			aa_t = best.e
			var act := absf(ix) + absf(iy) > 0.1 or absf(look) > 1e-4 or fire or ads > 0.1
			var base := 7.0 if AA == "stark" else 3.5
			var k := minf(1.0, dt * ((base if act else base * 0.3) + (16.0 if ads_t0 > 0 else 0.0)))
			p.ang += best.dy * k
			p.pitch = clampf(p.pitch + best.dp * k, -0.6, 0.85)
	var il := hyp(ix, iy)
	if il > 1:
		ix /= il
		iy /= il
	var ca := cos(p.ang)
	var sa := sin(p.ang)
	if il < 0.25:
		spr_t = false
	var sprint := (Input.is_action_pressed("sprint") or spr_t or t_spr) and il > 0.3 and -iy > 0.25 and ads < 0.3 and heal_t <= 0 and not exh and sta > 0 and not fire
	if sprint and p.crouch:
		p.crouch = false
	spr = sprint
	if sprint:
		sta -= 26 * dt
		sta_d = 1
		if sta <= 0:
			sta = 0
			exh = true
			spr_t = false
	else:
		sta_d -= dt
		if sta_d <= 0:
			sta = minf(sta_max, sta + (14.0 if exh else 20.0) * dt)
		if exh and sta >= 30:
			exh = false
	if exh:
		br_t -= dt
		if br_t <= 0:
			br_t = 0.95
			Sfx.play("breath")
			Sfx.rumble(0.15, 0, 120)
	# Springen (Leertaste, A am Controller, Touch-Knopf)
	jump_cd = maxf(0.0, jump_cd - dt)
	scan_t = maxf(0.0, scan_t - dt)
	scan_cd = maxf(0.0, scan_cd - dt)
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("pad_jump") or t_jump:
		jump_buf = JUMP_BUF
	t_jump = false
	jump_buf = maxf(0.0, jump_buf - dt)
	coyote_t = COYOTE if not falling else maxf(0.0, coyote_t - dt)
	land_t = maxf(0.0, land_t - dt)
	if paused:
		jump_buf = 0.0
	var want_jump := jump_buf > 0.0
	# Fenster in der Nähe? Dann springt man hindurch statt hoch
	var vaulting := vault_t > 0.0
	win_near = -1 if vaulting else _find_window()
	if vaulting:
		vault_t -= dt
		var k := clampf(1.0 - vault_t / vault_dur, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		p.x = lerpf(vault_a.x, vault_b.x, e)
		p.y = lerpf(vault_a.y, vault_b.y, e)
		jz = maxf(sin(k * PI) * vault_h, vault_j0 * (1.0 - k))
		jv = 0.0
		if vault_t <= 0.0:
			jz = 0.0
			jump_cd = 0.2
			Sfx.step(0.7, 0.85)
			step_t = STEP_T
			Sfx.rumble(0.3, 0.15, 90)
			noise_at(120.0)
	elif want_jump and win_near >= 0 and jz <= 0.0 and heal_t <= 0 and sta >= 8:
		var wn: Dictionary = wins[win_near]
		var side := signf((Vector2(p.x, p.y) - wn.c).dot(wn.n))
		var off := clampf((Vector2(p.x, p.y) - wn.c).dot(wn.u), -6.0, 6.0)
		vault_a = Vector2(p.x, p.y)
		vault_b = wn.c + wn.u * off - wn.n * side * 48.0
		vault_t = VAULT_T
		jump_buf = 0.0
		vault_dur = VAULT_T
		vault_h = 46.0
		vault_j0 = 0.0
		p.crouch = false
		sta -= 8
		sta_d = 0.6
		Sfx.play("jump", 0.75)
		vaulting = true
	elif want_jump and jz <= 0.0 and jv <= 0.0 and jump_cd <= 0.0 and heal_t <= 0 and sta >= 6 and (not falling or coyote_t > 0.0):
		jv = JUMP_V
		jump_buf = 0.0
		coyote_t = 0.0
		if falling:
			# gerade über die Kante gelaufen: Fall neu ansetzen, damit der Sprung voll zählt
			fall_v = 0.0
		p.crouch = false
		sta -= 6
		sta_d = 0.6
		Sfx.play("jump", 0.75)
	if not vaulting and (jz > 0.0 or jv > 0.0):
		# oben kurz schweben, beim Fallen etwas schneller: fühlt sich weicher und satter an
		var g := JUMP_G_UP if jv > 0.0 else JUMP_G_DOWN
		if absf(jv) < 40.0:
			g *= 0.6
		jv -= g * dt
		jz += jv * dt
		if jz <= 0.0:
			var hard := -jv
			jz = 0.0
			jv = 0.0
			jump_cd = 0.06
			if not falling:
				# Landung: Geräusch lockt Gegner in der Nähe an
				_land_dip(clampf(hard * 0.018, 1.5, 3.5))
				Sfx.step(clampf(hard * 0.004, 0.45, 0.8), 0.85)
				step_t = STEP_T
				Sfx.rumble(0.25, 0.1, 70)
				noise_at(130.0)
	# Schritte (Gregs Aufnahme laufen.mp3): nur am Boden und in Bewegung
	if il > 0.25 and jz <= 0.0 and not vaulting and not falling and not paused:
		step_t -= dt * (1.0 if il > 0.6 else 0.75)
		if step_t <= 0:
			step_t = STEP_T_SPR if sprint else (STEP_T_CR if p.crouch else STEP_T)
			Sfx.step(0.6 if sprint else (0.22 if p.crouch else 0.42))
			if sprint and Sfx.pad_on:
				Sfx.rumble(0.08, 0.12, 40)
	else:
		step_t = minf(step_t, 0.12)
	var spd := p.spd * (0.8 if auf and auf.carry == "kern" else 1.0) * (1 - 0.45 * ads) * (0.6 if heal_t > 0 else 1.0) * (0.55 if p.crouch else 1.0) * (1.6 if sprint else 1.0)
	if not vaulting:
		_move_player((-ca * iy - sa * ix) * spd * dt, (-sa * iy + ca * ix) * spd * dt)
	_floor_step(dt)
	if heal_t > 0:
		# Ein Verband heilt vollständig: in HEAL_T Sekunden auf volles Leben,
		# egal wie viel Leben die Figur durch Panzerung und Rang hat.
		heal_t -= dt
		var h0: float = p.hp
		p.hp = minf(p.mx, p.hp + p.mx / HEAL_T * dt)
		if heal_t <= 0:
			p.hp = p.mx
		heal_acc += p.hp - h0
		heal_tick -= dt
		if (heal_tick <= 0 or heal_t <= 0) and heal_acc >= 1.0:
			heal_tick = 0.3
			var n := roundi(heal_acc)
			heal_acc -= n
			dmg_num(p.x, p.y, 50.0 + jz + el, n, "#5fe08a")
			dnum[-1].txt = "+%d" % n
			Sfx.rumble(0.14, 0.0, 60)
	cd -= dt
	no_ammo_t -= dt
	var W0 := cur_w()
	if rel_t > 0:
		rel_t -= dt
		if rel_t <= 0:
			ammo[W0.id] += take_pool(W0, W0.mag - ammo[W0.id])
	if not fire or (touch_ui() and cd < -0.12):
		semi_lock = false
	if ar_snd and ar_snd.playing and ar_snd.stream == Sfx.streams.get("ar_loop"):
		ar_idle += dt
		if W0.id != "ar" or (ar_idle > 0.07 and (not fire or ammo[W0.id] <= 0 or rel_t > 0 or paused or over)):
			_ar_sound(false)
	if rel_t > 0:
		pass
	elif fire and cd <= 0 and not (W0.get("semi", false) and semi_lock):
		if W0.get("semi", false):
			semi_lock = true
		if ammo[W0.id] > 0:
			ammo[W0.id] -= 1
			flash = 0.06
			fire_p(W0)
			noise_at({"sn": 650, "sg": 550, "rl": 750}.get(W0.id, 450))
			cd = W0.rate + maxf(cd, -dt)   # Rest mitnehmen: gleichmäßiger Feuerrhythmus
			if W0.id == "ar" and Sfx.streams.has("ar_loop"):
				_ar_sound(true)
			else:
				Sfx.play("gun_" + W0.id)
			if W0.mech != "":
				var mech: String = W0.mech
				get_tree().create_timer(W0.mechD).timeout.connect(func(): Sfx.play("mech_" + mech))
			if Sfx.pad_on:
				var big: bool = W0.pel > 1 or W0.id == "sn" or W0.id == "rl"
				Sfx.rumble(minf(1, 0.1 + W0.shake * 0.08), minf(1, W0.shake * 0.12), 140 if big else 45)
			p.pitch = minf(0.85, p.pitch + W0.kick * (1 - 0.4 * ads))
			p.ang += rnd(-1, 1) * W0.kick * 0.3
			shake = maxf(shake, W0.shake)
			if ammo[W0.id] == 0:
				reload()
		else:
			Sfx.play("empty")
			cd = 0.3
			reload()
	p.hit = maxf(0, p.hit - dt)
	# Herzschlag am Controller bei wenig Leben
	if p.hp > 0 and p.hp / p.mx < 0.3:
		hb_t -= dt
		if hb_t <= 0:
			hb_t = 1.05 if p.hp / p.mx > 0.15 else 0.75
			hb2 = 0.2
			Sfx.rumble(0.0, 0.32, 70)
		if hb2 > 0:
			hb2 -= dt
			if hb2 <= 0:
				Sfx.rumble(0.0, 0.18, 60)
	else:
		hb_t = 0.0
	# Kisten
	for c in crates:
		if c.open:
			continue
		if dist_p(c) < 46 and absf(c.h - el) < 40.0:
			c.prog += dt
			if c.prog >= 0.7:  # PvP: nur Munition und Verbände
				c.open = true
				if pvp:
					_pvp_loot(c)
				else:
					loot(c)
				Sfx.rumble(0.2, 0, 60)
				Sfx.play("pickup")
		else:
			c.prog = maxf(0, c.prog - dt)
	# Senderteil aufnehmen
	if not part_gone and part_n != null and gate_open() and hyp(part_p.x - p.x, part_p.y - p.y) < 55:
		part_prog += dt
		if part_prog >= 1.5:
			take_part()
	else:
		part_prog = maxf(0.0, part_prog - dt * 2.0)
	if part_banner > 0.0:
		part_banner -= dt
	if gate_banner > 0.0:
		gate_banner -= dt
	if auf:
		auf.step(dt)
	# Generator (Grünschlund: erst mit 2 Kanistern)
	var L3 := strom()
	if not L3.on and (auf == null or auf.gen_ok()) and hyp(gen.x - p.x, gen.y - p.y) < 60:
		gen.prog += dt
		if gen.prog >= 3:
			gen_on()
			if co:
				co.all("gen", [])
	if co:
		co.revive_step(dt)
	# Ausgänge
	at = null
	for L in lifts:
		if dist_p(L) < 70:
			at = L
			if avail(L):
				L.prog += dt
				alarm -= dt
				if alarm <= 0:
					alarm = 1
					if auth:
						lure(L)
					else:
						co.all("lu", [lifts.find(L)])
				beep -= dt
				if beep <= 0:
					beep = 0.55
					Sfx.play("beep")
					Sfx.rumble(0.12, 0, 60)
				if L.prog >= need(L):
					exit_l = L.n
					if L.t == "luke":
						used_key = not found_key
					start_beam(L)
					if co:
						co.all("bm", [])
					return
	p.mov = il > 0.1

func gen_on() -> void:
	strom().on = true
	if auf:
		auf.on_gen()
	fx(gen.x, gen.y - 30, "Aufzug C hat Strom", "#f2c94c")

## Ein laufender Aufzug lockt die Ernter der Umgebung an
func lure(L: Lift) -> void:
	for e in en:
		if hyp(e.x - L.x, e.y - L.y) < 700 and e.st != "hunt":
			e.aw = maxf(e.aw, 0.8); e.lx = L.x + rnd(-50, 50); e.ly = L.y + rnd(-50, 50); e.st = "search"; e.s_t = 10; e.ot = 0

func _rein_step(dt: float) -> void:
	rein -= dt
	if rein <= 0:
		rein = M.rein
		for i in 2:
			var q: Player = pick(tgts) if tgts.size() else p
			var e := mk(spot(700, Vector2(q.x, q.y)), "d")
			en.append(e)
			if co:
				co.ev("sp", [e.id, e.x, e.y, e.h, e.wv])

## Die Welt: Ernter, andere Läufer, Geschosse. Im Koop rechnet der Gastgeber die Gegner,
## die Gäste führen sie nach (co.puppets).
func _world_step(dt: float) -> void:
	p.jz = jz
	p.el = el
	p.vx = pvx
	p.vy = pvy
	p.spr = spr
	p.beam = beam_t > 0.0
	p.bush = in_bush(p.x, p.y)
	if co:
		tgts = co.targets()
	if auth:
		if not nomach:
			_rein_step(dt)
		_ai_step(dt)
	else:
		co.puppets(dt)
	if over:
		return
	stl = 0
	for e in en:
		if e.st == "sus" or e.st == "search":
			stl = maxi(stl, 1)
		if e.st == "hunt":
			stl = maxi(stl, 3 if e.vis > 0 else 2)
	for h in hu:
		if h.hp > 0 and h.st == "hunt" and h.vis > 0 and h.disp != "freund":
			stl = 3
	# Geschosse
	for b in bul:
		var bx0 := b.x
		var by0 := b.y
		var bh0 := b.h
		b.x += b.vx * dt
		b.y += b.vy * dt
		b.h += b.vh * dt
		b.life -= dt
		var tw := seg_wall(bx0, by0, bh0, b.x, b.y, b.h)
		if b.h <= 1 or tw >= 0.0:
			if tw >= 0.0:
				b.x = bx0 + (b.x - bx0) * tw
				b.y = by0 + (b.y - by0) * tw
				b.h = bh0 + (b.h - bh0) * tw
			b.life = 0
			if b.mine:
				spark(b.x, b.y, 0xffc080, 4, maxf(3, b.h))
			else:
				# Einschlag: Staub und ein paar Funken, Knall in der Nähe
				spark(b.x, b.y, 0x8c7c62, 5, maxf(3, b.h))
				spark(b.x, b.y, 0xffc080, 2, maxf(3, b.h))
				if imp_t <= 0.0 and hyp(b.x - p.x, b.y - p.y) < 260.0:
					imp_t = 0.09
					Sfx.play_at(self, "bimp_%d" % (3 if randf() < 0.18 else randi_range(0, 2)), Vector3(b.x, b.h, b.y), 0.8)
			continue
		if b.team != "a" and not b.tr:
			for e in en:
				if e.hp > 0 and seg_d3(bx0, by0, bh0, b.x, b.y, b.h, e.x, e.y, e.h) < e.r + 5:
					b.life = 0
					var dir := Vector3(b.vx, b.vh, b.vy)
					if b.mine:
						hm = 0.16
						var sb := 1.5 if e.st != "hunt" else 1.0
						if sb > 1:
							fx(e.x, e.y, "×1,5", "#f5c51a")
						Sfx.hit()
						Sfx.rumble(0.2, 0.05, 45)
						var dm: float = b.dmg * sb
						dmg_num(b.x, b.y, b.h, dm, "#f5c51a" if sb > 1 else ("#ff5a2a" if e.hp - dm <= 0 else "#ffffff"))
						spark(b.x, b.y, 0xffd27a, 5, b.h)
						if auth:
							hit_e(e, dm, dir, p)
						else:
							e.hit = 0.08
							co.hit("e", e.id, dm, dir)
					else:
						spark(b.x, b.y, 0xffd27a, 5, b.h)
						if auth and not b.gh:
							hit_e(e, b.dmg, dir, null)
					break
			if b.life <= 0:
				continue
		# Mitspieler halten Kugeln auf (ob es sie trifft, entscheidet ihr eigener PC)
		if co and b.team != "p" and co.blocks(bx0, by0, bh0, b):
			b.life = 0
			spark(b.x, b.y, 0xff4a2a, 4, b.h)
			continue
		if (b.team != "p" or (pvp and b.gh)) and not b.wz and p.act() and seg_d3(bx0, by0, bh0, b.x, b.y, b.h, p.x, p.y, 34.0 + jz + el) < 75.0:
			# knapp vorbei: Überschallknall und Pfeifen
			b.wz = true
			Sfx.play("whiz")
			shake = maxf(shake, 1.2)
			if Sfx.pad_on:
				Sfx.rumble(0.12, 0.0, 40)
		if b.team != "p" and p.act() and hit_body(bx0, by0, bh0, b, p.x, p.y, 14.0, (36.0 if p.crouch else 54.0) + jz + el, jz + el):
			p.hp -= b.dmg
			p.hit = 0.15
			if prun:
				prun.hit()
			var sx := b.src.x if b.src else b.ox
			var sz := b.src.y if b.src else b.oz
			dmg_list.append({"x": sx, "y": sz, "t": 1.6})
			if b.src:
				b.src.mark = 2.5
			dmg_f = 0.35
			b.life = 0
			Sfx.rumble(minf(1, 0.45 + b.dmg * 0.02), minf(1, 0.5 + b.dmg * 0.05), 200)
			shake = maxf(shake, 3.0 + b.dmg * 0.12)
			Sfx.play("hurt", 1.0, randf_range(0.9, 1.08))
			spark(p.x, p.y, 0xff4a2a, 5, b.h)
			if p.hp <= 0:
				end(false, "Ausgeschaltet")
				return
			continue
		if b.tr:
			continue
		for h in hu:
			if h.hp > 0 and team(h) != b.team and hit_body(bx0, by0, bh0, b, h.x, h.y, 14.0, 56.0):
				h.hit = 0.15
				if h.run:
					h.run.hit()
				b.life = 0
				spark(b.x, b.y, 0xff4a2a, 4, b.h)
				if b.mine:
					Sfx.hit_body()
					Sfx.rumble(0.2, 0.05, 45)
					dmg_num(b.x, b.y, b.h, b.dmg, "#ff5a2a" if h.hp - b.dmg <= 0 else "#ffffff")
					hm = 0.16
					if h.hp - b.dmg <= 0:
						hm_k = 0.4
				if auth and not b.gh:
					hit_h(h, b.dmg, p if b.mine else null, b.team)
				elif b.mine:
					co.hit("h", h.id, b.dmg, Vector3.ZERO)
				break
	for b in bul:
		if b.life <= 0 and b.node:
			b.node.queue_free()
			b.node = null
	for e in en:
		if e.hp <= 0 and e.node:
			e.node.queue_free()
			e.node = null
	bul = bul.filter(func(b): return b.life > 0)
	_rockets(dt)
	if over:
		return
	en = en.filter(func(e): return e.hp > 0)
	for f in fxl:
		f.life -= dt
		f.y -= 28 * dt
	fxl = fxl.filter(func(f): return f.life > 0)

## Schaden am Ernter anwenden (Einzelspieler oder Gastgeber). q = Schütze, null = anderer Läufer
func hit_e(e: Ent, dmg: float, dir: Vector3, q: Player) -> void:
	if e.hp <= 0:
		return
	if auf and auf.asleep(e):
		return
	e.hp -= dmg
	if q:
		e.alert = 6
		e.tq = q
	enemy_hit(e, dir)
	if e.hp > 0:
		return
	var k := 0
	var el := 0
	if q:
		k = {"w": 2, "t": 1, "b": 6}.get(e.t, 1 if randf() < 0.5 else 0)
		el = {"w": 3, "t": 2, "b": 8}.get(e.t, 0)
	if co:
		co.ev("die", [e.id, dir, q.id if q else 0, k, el])
	kill_e(e, dir, q, k, el)

## Ernter zerstört: Trümmer, Knall und Beute. Im Koop bekommt jeder im Raid die Beute.
func kill_e(e: Ent, dir: Vector3, q: Player, k: int, el: int) -> void:
	e.hp = 0
	enemy_die(e, dir)
	if auf:
		auf.on_kill(e)
	Sfx.play_at(self, "explo", Vector3(e.x, e.h, e.y), 1.0)
	var dd := dist_p(e)
	if dd < 600 and Sfx.pad_on:
		Sfx.rumble(0.5 * (1 - dd / 600), 0.9 * (1 - dd / 600), 260)
	spark(e.x, e.y, 0xff7a2a, 24, e.h)
	if q == null:
		return
	gate_count(e)
	if q == p:
		hm_k = 0.4
		Sfx.rumble(0.4, 0.3, 90)
		kills += 1
	if e.t == "b":
		fx(e.x, e.y - 40, "Koloss zerstört!", "#f5c51a")
		for i in 4:
			spark(e.x + rnd(-40, 40), e.y + rnd(-40, 40), 0xff7a2a, 20, e.h + rnd(-40, 30))
		Sfx.rumble(0.9, 1.0, 600)
	if p.out > 0:
		return
	pouch.k += k
	pouch.e += el
	if k:
		fx(e.x, e.y, "+%d Glutkern" % k, "#3fd0b8")
	if el:
		fx(e.x, e.y - 20, "+%d Elektronik" % el, "#efe8da")

## Schaden an einem anderen Läufer anwenden (Einzelspieler oder Gastgeber)
func hit_h(h: Ent, dmg: float, q: Player, tm: String) -> void:
	if h.hp <= 0:
		return
	h.hp -= dmg
	var from := q if q else p
	if h.disp != "freund" and h.st != "hunt" and tm == "p":
		h.aw = 1.25; h.lx = from.x; h.ly = from.y; h.st = "hunt"
		h.tq = from
		reveal(h, from)
	elif h.hp > 0 and h.rev and randf() < 0.35:
		say_fx(h, pick(Data.LINES.fHurt if h.disp == "freund" else Data.LINES.xHit))
	if h.hp <= 0:
		h.set_meta("by", q.id if q else 0)
		human_die(h, q == p)

## Angriff der Reihe nach: je Spieler greifen höchstens so viele Drohnen gleichzeitig an,
## die anderen kreisen auf Abstand und warten. Nach einigen Sekunden wechselt der Platz.
const DRONE_SLOTS := 2

func _slots_step(dt: float) -> void:
	var wait := {}
	var hold: Array = []
	for e in en:
		if e.t != "d":
			continue
		e.rest = maxf(0.0, e.rest - dt)
		var ok: bool = e.hp > 0 and e.st == "hunt" and e.tq != null and e.tq.act()
		if e.slot and (not ok or e.tq != e.slot_q):
			e.slot = false
		if not ok:
			continue
		if e.slot:
			hold.append(e)
		elif e.rest <= 0.0:
			if not wait.has(e.tq):
				wait[e.tq] = []
			wait[e.tq].append(e)
	var cnt := {}
	for e in hold:
		e.slot_t -= dt
		if e.slot_t <= 0.0 and e.chg <= 0.0 and e.rk_n <= 0:
			if wait.get(e.tq, []).size() > 0:
				# Platz freigeben, damit eine andere Drohne drankommt
				e.slot = false
				e.rest = rnd(2.0, 3.0)
				e.ot = 0.0
				continue
			e.slot_t = 1.0
		cnt[e.tq] = cnt.get(e.tq, 0) + 1
	for q in wait:
		var free: int = DRONE_SLOTS - cnt.get(q, 0)
		if free <= 0:
			continue
		var l: Array = wait[q]
		l.sort_custom(func(a, b):
			if (a.vis > 0) != (b.vis > 0):
				return a.vis > 0
			return hyp(a.x - q.x, a.y - q.y) < hyp(b.x - q.x, b.y - q.y))
		for i in mini(free, l.size()):
			var e: Ent = l[i]
			e.slot = true
			e.slot_q = q
			e.slot_t = rnd(5.0, 7.0)
			e.ot = 0.0
			# kurzer, zufälliger Verzug, damit nicht alle im selben Moment feuern
			e.cd = maxf(e.cd, rnd(0.4, 1.2))
			e.rk_t = maxf(e.rk_t, rnd(0.4, 1.2))

func _ai_step(dt: float) -> void:
	_slots_step(dt)
	# Leistung: weit entfernte, ahnungslose Ernter auf Streife nur jedes 3. Bild berechnen (mit 3-facher Zeit)
	var fi := Engine.get_process_frames()
	var ei := 0
	for e in en:
		ei += 1
		var edt := dt + e.acc
		if e.hp > 0 and e.st == "patrol" and e.aw <= 0.0 and e.alert <= 0 and (fi + ei) % 3 != 0 and near_pl(e.x, e.y) > 900.0:
			e.acc = edt
			continue
		e.acc = 0.0
		_ai_enemy(e, edt)
		if over:
			return
	for h in hu:
		if h.hp > 0:
			_ai_human(h, dt)

## Stoßwelle des Kolosses: trifft den eigenen Spieler, wenn er nah genug steht
func stomp(e: Ent) -> void:
	for i in 10:
		var a := i / 10.0 * TAU
		spark(e.x + cos(a) * 70, e.y + sin(a) * 70, 0xffb14d, 4, 6)
	Sfx.play_at(self, "boom", Vector3(e.x, 10, e.y), 0.8)
	if dist_p(e) >= 125.0 or not p.act():
		return
	p.hp -= 22.0 * Data.dmg_mul()
	p.hit = 0.25
	shake = maxf(shake, 9.0)
	if prun:
		prun.hit()
	dmg_list.append({"x": e.x, "y": e.y, "t": 1.6})
	fx(p.x, p.y, "Stoßwelle!", "#ff5a4d")
	if Sfx.pad_on:
		Sfx.rumble(0.7, 0.8, 300)
	if p.hp <= 0:
		end(false, "Ausgeschaltet")

func _ai_enemy(e: Ent, dt: float) -> void:
	if e.has_meta("sleep"):
		return   # Koloss in Grauhang: abgeschaltet, bis die Störsender aus sind
	var p := _tq(e)
	var d := maxf(1.0, hyp(e.x - p.x, e.y - p.y))
	if e.alert > 0:
		e.aw = 1.25; e.lx = p.x; e.ly = p.y; e.alert = 0; e.lost = 0
	e.see_t -= dt
	if e.see_t <= 0:
		e.see_t = 0.12
		e.vis = _look(e)
		p = _tq(e)
		d = maxf(1.0, hyp(e.x - p.x, e.y - p.y))
	if p == nobody:
		e.vis = 0.0
		e.rk_n = 0
	if e.vis > 0:
		e.aw = minf(1.25, e.aw + dt * (0.45 + 2.3 * e.vis) * Data.aggr()); e.lx = p.x; e.ly = p.y; e.lost = 0
	else:
		e.lost += dt
		if not p.crouch and p.mov and d < (170.0 if p.spr else 90.0):
			e.aw = minf(1.25, e.aw + dt * 0.9); e.lx = p.x; e.ly = p.y
		elif e.st != "hunt":
			e.aw = maxf(0, e.aw - dt * 0.2)
	if e.aw >= 1 and e.st != "hunt":
		e.st = "hunt"
		e.ot = 0
		Sfx.play_at(self, "alert", Vector3(e.x, e.h, e.y))
		for o in en:
			if o != e and hyp(o.x - e.x, o.y - e.y) < (420.0 if e.t == "w" else 260.0) and o.st != "hunt":
				o.aw = maxf(o.aw, 0.8); o.lx = e.lx; o.ly = e.ly; o.st = "search"; o.s_t = 8; o.ot = 0
	if e.st == "hunt" and e.lost > (7.0 if e.t == "w" or e.t == "b" else 3.5) * Data.aggr():
		e.st = "search"; e.s_t = 7; e.aw = 0.6; e.ot = 0
	if e.st == "search":
		e.s_t -= dt
		if e.s_t <= 0:
			e.st = "patrol"
			e.aw = minf(e.aw, 0.3)
	if e.st == "patrol" and e.aw > 0.35:
		e.st = "sus"
	if e.st == "sus" and e.aw < 0.2:
		e.st = "patrol"
	var hunt := e.st == "hunt"
	var P0 := Vector2(p.x, p.y) if e.vis > 0 else Vector2(e.lx, e.ly)
	var to_p := atan2(P0.y - e.y, P0.x - e.x)
	var fa_t := e.fa
	# Drohnen ohne Angriffsplatz warten auf Abstand (siehe _slots_step)
	var att: bool = e.t != "d" or (e.slot and e.slot_q == p)
	if e.t == "d":
		e.ot -= dt
		var near := hyp(e.tx - e.x, e.ty - e.y) < 25
		if hunt and not att and (e.ot <= 0 or near):
			# Warten: weiter weg und höher kreisen, bis ein Platz frei wird
			e.ot = rnd(2.5, 4.0)
			var bb := rnd(0, TAU)
			var r := rnd(300, 420)
			e.tx = P0.x + cos(bb) * r; e.ty = P0.y + sin(bb) * r; e.th = rnd(110, 170)
		elif hunt and e.wv == "flamme" and (e.ot <= 0 or near):
			# Flammenwerfer: dicht heran, tief anfliegen
			e.ot = rnd(1.0, 1.8)
			var bb := to_p + PI + rnd(-0.9, 0.9)
			var r := rnd(95, 140)
			e.tx = P0.x + cos(bb) * r; e.ty = P0.y + sin(bb) * r; e.th = rnd(38, 52)
		elif hunt and (e.ot <= 0 or near):
			e.ot = rnd(2.5, 5)
			if e.vis > 0 and randf() < 0.4:
				var r := rnd(180, 260)
				e.tx = P0.x + cos(to_p) * r; e.ty = P0.y + sin(to_p) * r; e.th = rnd(48, 68)
			else:
				var bb := rnd(0, 6.28)
				var r := rnd(140, 240)
				e.tx = P0.x + cos(bb) * r; e.ty = P0.y + sin(bb) * r; e.th = rnd(85, 170)
		elif e.st == "sus":
			var a := atan2(e.y - e.ly, e.x - e.lx)
			e.tx = e.lx + cos(a) * 170; e.ty = e.ly + sin(a) * 170
		elif e.st == "search" and (near or e.ot <= 0):
			e.ot = rnd(1.5, 3)
			var bb := rnd(0, 6.28)
			e.tx = e.lx + cos(bb) * 90; e.ty = e.ly + sin(bb) * 90; e.th = rnd(70, 115)
		elif e.st == "patrol" and near:
			if e.gx >= 0.0 and not part_gone:
				# Wache: kreist um das Senderteil
				var ga := rnd(0, TAU)
				var gr := rnd(60, 240)
				e.tx = e.gx + cos(ga) * gr; e.ty = e.gy + sin(ga) * gr; e.th = rnd(55, 115)
			else:
				var q := spot(0)
				e.tx = e.x + clampf(q.x - e.x, -350, 350); e.ty = e.y + clampf(q.y - e.y, -350, 350); e.th = rnd(70, 160)
		var dx := e.tx - e.x
		var dy := e.ty - e.y
		var l := maxf(0.001, hyp(dx, dy))
		var sp := e.spd * (1.6 if hunt else (1.1 if e.st == "search" else (0.45 if e.st == "sus" else 0.6)))
		# Hindernisse voraus: über Gebäude steigen, zu hohe umfliegen
		var lk := 0.6 + e.r / maxf(30.0, hyp(e.vx, e.vy))
		var top := _obst_top(e.x + dx / l * minf(l, maxf(40.0, sp * lk)), e.y + dy / l * minf(l, maxf(40.0, sp * lk)), e.r + 10, e.h)
		e.clt -= dt
		if top > 0.0:
			e.climb = top + e.r + 26
			e.clt = 1.4
		elif e.clt <= 0.0:
			e.climb = 0.0
		if e.climb > 460.0:
			# zu hoch (Mast, Turm): seitlich ausweichen
			var a := atan2(dy, dx) + (PI / 2 if randf() < 0.5 else -PI / 2)
			e.tx = e.x + cos(a) * 160; e.ty = e.y + sin(a) * 160
			e.climb = 0.0
			e.clt = 0.0
			dx = e.tx - e.x; dy = e.ty - e.y; l = maxf(0.001, hyp(dx, dy))
		var want_h := maxf(e.th, e.climb)
		if e.climb > 0.0 and e.h < e.climb - 8.0:
			sp *= 0.2
		var k := minf(1.0, dt * 2.5)
		e.vx += (dx / l * sp - e.vx) * k
		e.vy += (dy / l * sp - e.vy) * k
		e.x += e.vx * dt
		e.y += e.vy * dt
		e.h += clampf(want_h - e.h, -80 * dt, 150 * dt)
		push_o(e, e.r, e.h)
		# festgefahren? neues Ziel
		e.stk += dt
		if e.stk > 2.0:
			if hyp(e.x - e.sx, e.y - e.sy) < 18.0 and l > 40.0:
				var a := rnd(0, TAU)
				e.tx = e.x + cos(a) * 200; e.ty = e.y + sin(a) * 200
				e.th = maxf(e.th, e.h + 60.0)
				e.ot = rnd(1.5, 3.0)
			e.stk = 0.0
			e.sx = e.x
			e.sy = e.y
		fa_t = to_p if (hunt or e.st == "sus") else (e.fa + dt * 2 if e.st == "search" else atan2(e.vy, e.vx))
	elif e.t == "t":
		if hunt or e.st == "sus" or e.st == "search":
			fa_t = to_p
		else:
			fa_t = e.tx + sin(t * 0.55 + e.x * 0.01) * 1.1
	else:
		var tx := e.x
		var ty := e.y
		var sf := 0.0
		var x_before := e.x
		var y_before := e.y
		if hunt:
			var dd := maxf(1.0, hyp(P0.x - e.x, P0.y - e.y))
			var k := (1.0 if dd > 110 else -0.6) if e.t == "w" else (1.0 if dd > 200 else -0.4)
			tx = e.x + (P0.x - e.x) / dd * k * 50; ty = e.y + (P0.y - e.y) / dd * k * 50; sf = 1.55 if e.t == "w" else 1.3; fa_t = to_p
		elif e.st == "sus":
			fa_t = to_p
		elif e.st == "search":
			if hyp(e.lx - e.x, e.ly - e.y) > 40:
				tx = e.lx; ty = e.ly; sf = 0.9; fa_t = to_p
			else:
				fa_t = e.fa + dt * 1.6
		else:
			if hyp(e.tx - e.x, e.ty - e.y) < 20:
				var q := spot(0)
				e.tx = e.x + clampf(q.x - e.x, -300, 300); e.ty = e.y + clampf(q.y - e.y, -300, 300)
			tx = e.tx; ty = e.ty; sf = 0.6; fa_t = atan2(ty - e.y, tx - e.x)
		if sf > 0:
			var dx := tx - e.x
			var dy := ty - e.y
			var l := maxf(0.001, hyp(dx, dy))
			if l > 2:
				e.x += dx / l * e.spd * sf * e.limp * dt
				e.y += dy / l * e.spd * sf * e.limp * dt
			var ox := e.x
			var oy := e.y
			push_o(e, e.r)
			if e.st == "patrol" and absf(ox - e.x) + absf(oy - e.y) > 0.5:
				e.tx = e.x; e.ty = e.y
		# Geschwindigkeit für die Gang-Animation
		e.vx = (e.x - x_before) / maxf(dt, 0.001)
		e.vy = (e.y - y_before) / maxf(dt, 0.001)
		# Koloss: Stoßwelle im Nahkampf
		if e.t == "b":
			e.ot -= dt
			if hunt and d < 125 and e.ot <= 0:
				e.ot = 3.5
				stomp(e)
				if co:
					co.ev("st", [e.id])
	var turn: float = {"t": 1.8, "b": 1.1}.get(e.t, 3.0)
	e.fa += clampf(wrapa(fa_t - e.fa), -turn * dt, turn * dt)
	# Sonderwaffen der Drohnen (Laser, Flamme) und Raketen
	if e.wv == "laser" or e.wv == "flamme":
		_drone_weapon(e, dt, hunt and e.vis > 0 and att, d, p)
	if e.mg_snd and e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop"):
		e.mg_idle += dt
		if e.mg_idle > 0.2:
			e.mg_n = 0
			_mg_sound(e, false)
	if (e.wv == "rakete" or e.wv == "mg") and hunt:
		e.rk_t -= dt * Data.aggr()
		if e.rk_n > 0 and e.rk_t <= 0:
			fire_rocket(e)
			e.rk_n -= 1
			e.rk_t = 0.28 if e.rk_n > 0 else (rnd(2.4, 3.2) if e.t == "d" else rnd(4.0, 5.5))
		elif e.vis > 0 and e.rk_t <= 0 and d < 820.0 and att:
			e.rk_n = {"d": 2, "w": 2, "b": 4}.get(e.t, 2)
	if hunt and e.vis > 0 and e.wv != "laser" and e.wv != "flamme" and e.wv != "rakete":
		e.cd -= dt * Data.aggr()
		var reach := 680.0 if e.t == "b" else (560.0 if e.t == "t" else (620.0 if e.t == "w" else 500.0))
		if e.cd <= 0 and hyp(d, e.h - 30) < reach:
			if e.wv != "mg":
				Sfx.play_at(self, ("mg_%d" % randi_range(0, 3)) if e.t == "t" else "npc_shot", Vector3(e.x, e.h, e.y), 0.95)
			if e.t == "t":
				# Salve aus fünf Schüssen, dann Pause
				shoot_at(e, p, 0, 640, 9)
				e.burst += 1
				if e.burst >= 5:
					e.burst = 0
					e.cd = 2.0
				else:
					e.cd = 0.16
			elif e.t == "b" or e.t == "w":
				# MG: lange Feuerstöße, wechselnd aus beiden Seitenkanonen
				if e.mg_n <= 0:
					e.mg_n = 16 if e.t == "b" else 12
					_mg_sound(e, true)
				var side := 10.0 if e.mg_n % 2 == 0 else -10.0
				shoot_at(e, p, side + rnd(-16, 16), 780, 5.0 if e.t == "w" else 6.0)
				e.mg_idle = 0.0
				spark(e.x + cos(e.fa) * e.r, e.y + sin(e.fa) * e.r, 0xffc860, 2, e.h)
				e.mg_n -= 1
				if e.mg_n <= 0:
					_mg_sound(e, false)
				e.cd = 0.09 if e.mg_n > 0 else rnd(1.0, 1.5)
			else:
				# Drohne: Doppelschuss
				shoot_at(e, p, 0, 520, 8)
				e.burst += 1
				if e.burst >= 2:
					e.burst = 0
					e.cd = rnd(0.9, 1.4)
				else:
					e.cd = 0.18
	elif not hunt:
		e.ht -= dt
		if e.ht <= 0:
			e.ht = 0.5
			e.htg = null
			for h in hu:
				if h.hp > 0 and hyp(h.x - e.x, h.y - e.y) < 280 and los(e.x, e.y, e.h, h.x, h.y, 32):
					e.htg = h
					break
		if e.htg and e.htg.hp > 0:
			e.fa = atan2(e.htg.y - e.y, e.htg.x - e.x)
			e.cd -= dt
			if e.cd <= 0:
				shoot_at(e, e.htg, 0, 430, {"w": 9.0, "t": 8.0, "b": 12.0}.get(e.t, 6.0))
				e.cd = rnd(1.4, 2.2)
				if self.dist_p(e) < 600:
					Sfx.play_at(self, "enemy_d" if e.t == "d" else "enemy_w", Vector3(e.x, e.h, e.y), 0.7)

func _ai_human(h: Ent, dt: float) -> void:
	var p := _tq(h)
	var d := maxf(1.0, hyp(h.x - p.x, h.y - p.y))
	var fr := h.disp == "freund"
	h.cd -= dt
	h.scan -= dt
	h.hit = maxf(0, h.hit - dt)
	if h.scan <= 0:
		h.scan = 0.4
		h.arc = null
		var bd := 380.0
		for e in en:
			var de := hyp(e.x - h.x, e.y - h.y)
			if de < bd and los(h.x, h.y, 46, e.x, e.y, e.h):
				bd = de
				h.arc = e
	if h.arc and h.arc.hp <= 0:
		h.arc = null
	var tx := h.x
	var ty := h.y
	var sp := 0.0
	var face := h.fa
	var busy := false
	if fr:
		if not h.rev and d < 230 and los(h.x, h.y, 48, p.x, p.y, p.ph()):
			reveal(h, p)
		if h.rev and p != nobody:
			busy = true
			var bx := p.x - cos(p.ang) * 90 + cos(p.ang + 1.6) * 45 * h.side
			var by := p.y - sin(p.ang) * 90 + sin(p.ang + 1.6) * 45 * h.side
			var dd := hyp(bx - h.x, by - h.y)
			if dd > 30:
				tx = bx; ty = by; sp = 1.5 if dd > 200 else 1.05; face = atan2(ty - h.y, tx - h.x)
			else:
				face = p.ang
	else:
		h.see_t -= dt
		if h.see_t <= 0:
			h.see_t = 0.15
			h.vis = _look(h)
			p = _tq(h)
			d = maxf(1.0, hyp(h.x - p.x, h.y - p.y))
		if p == nobody:
			h.vis = 0.0
		if h.vis > 0:
			h.aw = minf(1.25, h.aw + dt * (0.5 + 2.2 * h.vis)); h.lx = p.x; h.ly = p.y; h.lost = 0
		else:
			h.lost += dt
			if h.st != "hunt":
				h.aw = maxf(0, h.aw - dt * 0.2)
		if h.aw >= 1 and h.st != "hunt":
			h.st = "hunt"
			reveal(h, p)
		if h.st == "hunt" and h.lost > 4:
			h.st = "search"; h.s_t = 7
		if h.st == "search":
			h.s_t -= dt
			if h.s_t <= 0:
				h.st = "patrol"; h.aw = 0.3
		if h.st == "hunt":
			busy = true
			var P0 := Vector2(p.x, p.y) if h.vis > 0 else Vector2(h.lx, h.ly)
			var a := atan2(P0.y - h.y, P0.x - h.x)
			var dd := hyp(P0.x - h.x, P0.y - h.y)
			var want := 140.0 if h.w == "sg" else 220.0
			h.str_t -= dt
			if h.str_t <= 0:
				h.str_t = rnd(1, 2.2)
				h.strv = -h.strv
			var k := 1.0 if dd > want + 40 else (-0.7 if dd < want - 40 else 0.0)
			tx = h.x + cos(a) * k * 60 + cos(a + 1.57) * h.strv * 50
			ty = h.y + sin(a) * k * 60 + sin(a + 1.57) * h.strv * 50
			sp = 0.95
			face = a
			if h.vis > 0 and h.cd <= 0:
				fire_h(h, p.x, p.y, 30)
			if h.vis > 0 and randf() < dt * 0.25:
				say_fx(h, pick(Data.LINES.xHunt))
		elif h.st == "search":
			if randf() < dt * 0.3:
				say_fx(h, pick(Data.LINES.xSearch))
			busy = true
			tx = h.lx; ty = h.ly; sp = 0.8
			face = atan2(ty - h.y, tx - h.x)
	if not busy:
		if h.c == null or h.c.open:
			h.c = null
			var bd := 900.0
			for c in crates:
				if not c.open and not c.sack and c.h < 2.0:
					var dc := hyp(c.x - h.x, c.y - h.y)
					if dc < bd:
						bd = dc
						h.c = c
		if h.c:
			if hyp(h.x - h.c.x, h.y - h.c.y) > 26:
				tx = h.c.x; ty = h.c.y; sp = 0.75
			else:
				h.lt += dt
				if h.lt > 1.3:
					h.lt = 0
					if co:
						co.ev("cr", [crates.find(h.c), h.id])
					h.c.open = true
					h.bag.s += ri(2, 5)
					h.bag.e += ri(0, 2)
					if d < 350:
						fx(h.c.x, h.c.y, "%s plündert" % h.n, "#d8d2c4")
					h.c = null
		else:
			if not h.has_w or hyp(h.wx - h.x, h.wy - h.y) < 25:
				var q := spot(0)
				h.wx = q.x; h.wy = q.y; h.has_w = true
			tx = h.wx; ty = h.wy; sp = 0.6
		face = atan2(ty - h.y, tx - h.x)
	if h.arc and fr and h.rev and randf() < dt * 0.3:
		say_fx(h, pick(Data.LINES.fArc))
	if h.arc and not (h.st == "hunt" and not fr):
		face = atan2(h.arc.y - h.y, h.arc.x - h.x)
		if h.cd <= 0:
			fire_h(h, h.arc.x, h.arc.y, h.arc.h)
		if not fr and not h.rev and d < 300:
			h.aw = maxf(h.aw, 0.4)
	if sp > 0:
		var dx := tx - h.x
		var dy := ty - h.y
		var l := hyp(dx, dy)
		if l > 3:
			h.x += dx / l * 120 * sp * dt
			h.y += dy / l * 120 * sp * dt
		push_o(h, 13)
	h.fa += clampf(wrapa(face - h.fa), -5 * dt, 5 * dt)

# ---------- Ende ----------
func end(ok: bool, why := "") -> void:
	if over:
		return
	if co and not co.fin:
		co.on_end(ok, why)
		return
	over = true
	if not Net.active:
		Net.klog_end()
	if not ok and why == "Ausgeschaltet" and prun:
		prun.die()
	Sfx.hush()
	Sfx.rumble(0.4 if ok else 0.2, 0.5 if ok else 1.0, 500 if ok else 700)
	if hum:
		hum.stop()
	if ok:
		Sfx.play("win")
	if co and co.lost_net:
		_end_lost()
		return
	var S := Data.S
	var P := pouch
	var dl: int = S.lv.drohne
	var ds := dl * 3
	var de := dl
	S.raids += 1
	S.mat.s += ds
	S.mat.e += de
	var txt := ""
	var mi := int(S.map)
	# Aufgabe: Fortschritt merken (vor dem Sichern des Teils; danach wird er gelöscht)
	if not pvp and not won:
		Data.auf_keep(map_i, Data.STUFEN.find(Data.mach_stufe()), ok, auf.save_pr())
	if won:
		# Sieg: neuer Durchgang mit höherem Rang
		var log_e := {"at": int(Time.get_unix_time_from_system()), "map": M.n, "ok": true, "why": "Sieg – Sender gezündet", "exit": exit_l if exit_l != "" else null,
			"t": roundi(t), "loot": {"s": 0, "e": 0, "k": 0}, "v": 0, "kills": kills, "pk": pk, "heals": heals_used, "ws": slots.duplicate()}
		S.log.push_front(log_e)
		S.log = S.log.slice(0, 40)
		# Medaille (und bis zum 5. Sieg ein Outfit) für sich selbst, mit Datum und Mitspielern
		var with: Array = co.crew.duplicate() if co else []
		var nw := Data.add_medal(with)
		Data.new_round()
		var rk := Data.rank()
		txt = "Prometheus hat AION und alle ihre Maschinen abgeschaltet.\nDu erreichst Rang %d!\n\n%s\n\nDoch ein Rest von AION hat überlebt und startet neu. Ein neuer Durchgang beginnt: Fortschritt, Material und Ausrüstung starten von vorn. Die neuen Ernter sind angriffslustiger und richten %d %% mehr Schaden an.\nIn der Story: Kapitel 6 hat jetzt sein Ende, und alle Kapitel bleiben lesbar." % [rk, win_reward_txt(nw), rk * 10]
		mv = null
		am = null
		mouse_down = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ended.emit(true, "Sieg · Rang %d" % rk, txt)
		return
	if ok:
		S.ok += 1
		for k in Data.MAT:
			S.mat[k] += P[k]
		var v := value()
		S.cr += v
		txt = "+%d Schrott · +%d Elektronik · +%d Kern · +%d Credits" % [P.s, P.e, P.k, v]
		if kills + pk > 0:
			txt += " (davon %d für %d %s)" % [(kills + pk) * Data.CR_KILL, kills + pk, "besiegten Gegner" if kills + pk == 1 else "besiegte Gegner"]
		if carry:
			var pa: Array = S.get("parts", [0, 0, 0, 0, 0, 0])
			while pa.size() < Data.MAPS.size():
				pa.append(0)
			pa[mi] = 1
			S.parts = pa
			if typeof(S.get("auf")) == TYPE_DICTIONARY:
				S.auf.erase(str(mi))
			var left := Data.PARTS.size() - Data.parts_found()
			txt = "◆ Senderteil „%s“ gesichert! %s ist geschafft.\n" % [Data.PARTS[mi].n, M.n] + txt
			if left > 0:
				txt += "\nNächstes Einsatzgebiet: %s · noch %d Teil%s" % [Data.MAPS[Data.cur_map()].n, left, "" if left == 1 else "e"]
	else:
		txt = ("Die Zeit war um – die Bombe hat alles ausgelöscht. " if why == "Atombombe" else "") + "Tasche verloren. Upgrades bleiben."
		if carry:
			txt += "\nDas Senderteil ist verloren – die Maschinen haben es wieder in der Mitte des Gebiets versteckt."
	var ws := []
	for s in slots:
		ws.append(s)
	S.log.push_front({"at": int(Time.get_unix_time_from_system()), "map": M.n, "ok": ok, "why": "Entkommen" if ok else why, "exit": exit_l if exit_l != "" else null,
		"t": roundi(t), "loot": {"s": P.s, "e": P.e, "k": P.k}, "v": value(), "kills": kills, "pk": pk, "heals": heals_used, "ws": ws})
	S.log = S.log.slice(0, 40)
	if ok and carry and Data.parts_found() < Data.STORY.size():
		var c: Dictionary = Data.STORY[Data.parts_found()]
		txt += "\nNeu in der Story: Kapitel %d – „%s“" % [Data.parts_found() + 1, c.t]
	# Aufgabe: sagen, was vom Fortschritt bleibt
	if not pvp and not Data.part_done(map_i) and map_i == Data.cur_map():
		var st := Data.STUFEN.find(Data.mach_stufe())
		var kept := st == 0 or (st == 1 and ok)
		txt += "\nAufgabe %s: %s" % [Data.MAPS[map_i].n, Data.auf_txt(map_i) if kept else Data.auf_stand(map_i, auf.save_pr()) + " – " + ("bei Albtraum beginnt jeder Raid von vorn" if st >= 2 else "auf Schwer bleibt der Fortschritt nur, wenn du entkommst")]
		if kept and gate_open():
			txt += " · Senderteil bleibt frei"
	if co:
		txt += co.note
	if dl:
		txt += "\nDrohne: +%d Schrott, +%d Elektronik" % [ds, de]
	Data.save()
	mv = null
	am = null
	mouse_down = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ended.emit(ok, "Entkommen" if ok else why, txt)



## Siegmeldung: neue Medaille und neues Outfit
func win_reward_txt(nw: int) -> String:
	var m: Dictionary = Data.medal_of(nw)
	var t := "◆ Neue Medaille: %s" % m.n
	if nw > Data.MEDALS.size():
		t = "◆ Glutkern-Medaille × %d" % (nw - Data.MEDALS.size() + 1)
	var o: Dictionary = Data.outfit_of_win(nw)
	if not o.is_empty():
		t += "\n◆ Neues Outfit: %s – anziehen im Reiter „Medaillen“" % o.n
	return t

## Koop: Verbindung zum Gastgeber weg. Die Tasche bleibt erhalten, der Raid zählt nicht.
func _end_lost() -> void:
	if pvp:
		mouse_down = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ended.emit(false, "Verbindung verloren", "Die Verbindung zum Gastgeber ist abgebrochen. Die PvP-Runde ist vorbei, am Spielstand ändert sich nichts.")
		return
	if p.out == 2:
		pouch = {"s": 0, "e": 0, "k": 0}
	for k in Data.MAT:
		Data.S.mat[k] += pouch[k]
	Data.save()
	mouse_down = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ended.emit(false, "Verbindung verloren", "Die Verbindung zum Gastgeber ist abgebrochen.\nDeine Beute aus diesem Raid behältst du: +%d Schrott · +%d Elektronik · +%d Glutkern" % [pouch.s, pouch.e, pouch.k])

# ---------- Gelände ----------
## Gelände je Gebiet: amp = Wellen im Spielfeld, mtn = Höhe des Bergkranzes,
## grass/dirt/rock = Farben der Farbkarte
const TER := [
	{"amp": 9.0, "mtn": 260.0, "rough": 0.5, "grass": 0x7f9a4a, "dirt": 0xb59a6a, "rock": 0x9a9282},
	{"amp": 3.0, "mtn": 200.0, "rough": 0.4, "grass": 0x8c8a58, "dirt": 0xa89a80, "rock": 0x8f8a80},
	{"amp": 7.0, "mtn": 340.0, "rough": 0.5, "grass": 0xe8ecf2, "dirt": 0xd2d8e0, "rock": 0x8e939c},
	{"amp": 22.0, "mtn": 240.0, "rough": 0.25, "grass": 0xdcc08a, "dirt": 0xc9a46a, "rock": 0xae8d64},
	{"amp": 12.0, "mtn": 520.0, "rough": 0.6, "grass": 0x456e2c, "dirt": 0x5c4c30, "rock": 0x5a6450},
	{"amp": 12.0, "mtn": 380.0, "rough": 0.8, "grass": 0x5a6640, "dirt": 0x7a6a5a, "rock": 0x847c8c},
]
var terrain: Node3D = null

## Bodenhöhe an einer Stelle (die Spiellogik rechnet in Höhe über Grund)
func gh(x: float, z: float) -> float:
	if terrain == null or terrain.data == null:
		return 0.0
	var h: float = terrain.data.get_height(Vector3(x, 0, z))
	return 0.0 if is_nan(h) else h

func _gnode(y: float) -> Node3D:
	var n := Node3D.new()
	n.position.y = y
	world.add_child(n)
	return n

## Abstand zum Spielfeld (0 innen)
func _out(x: float, z: float) -> float:
	var dx := maxf(maxf(-x, x - W), 0.0)
	var dz := maxf(maxf(-z, z - W), 0.0)
	return sqrt(dx * dx + dz * dz)

func _build_terrain() -> void:
	var T: Dictionary = TER[map_i]
	if not ClassDB.class_exists("Terrain3D"):
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(16000, 16000)
		addm(pm2, mat(T.grass, 1.0), W / 2, 0, W / 2, null, false)
		return
	var n1 := FastNoiseLite.new()
	n1.seed = randi()
	n1.frequency = 0.0011
	n1.fractal_octaves = 4
	var n2 := FastNoiseLite.new()
	n2.seed = randi()
	n2.frequency = 0.0035
	var n3 := FastNoiseLite.new()
	n3.seed = randi()
	n3.noise_type = FastNoiseLite.TYPE_CELLULAR
	n3.frequency = 0.0016
	# Gelände deckt -4096 .. 8192 ab (Spielfeld bis 4200 plus Hügelkranz);
	# größere Karten (Schwierigkeit) bekommen weitere Regionen zu je 4096
	var ext := ceilf((W + 8192.0) / 4096.0) * 4096.0
	var N := int(ext / 32.0)
	var step := ext / N
	var px := int(ext / 8.0)
	var hs := PackedFloat32Array()
	hs.resize(N * N)
	var cols := Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
	var cg := Data.hexcol(T.grass)
	var cd := Data.hexcol(T.dirt)
	var crk := Data.hexcol(T.rock)
	var amp: float = T.amp
	var mtn: float = T.mtn
	var rough: float = T.rough
	for j in N:
		for i in N:
			var x := -4096.0 + (i + 0.5) * step
			var z := -4096.0 + (j + 0.5) * step
			var d := _out(x, z)
			var a := n1.get_noise_2d(x, z)
			var b := n2.get_noise_2d(x, z)
			# im Spielfeld sanfte Wellen, am Rand ein flacher Streifen für den Zaun
			var inner := (a * 0.7 + b * 0.3) * amp
			var rise := smoothstep(60.0, 760.0, d) * (1.0 - smoothstep(1500.0, 2600.0, d))
			var ridge := 1.0 - absf(n3.get_noise_2d(x, z))
			var m := rise * mtn * (0.55 + 0.45 * a + rough * 0.35 * (ridge - 0.5))
			var h := inner * (1.0 - smoothstep(0.0, 160.0, d)) + m
			hs[j * N + i] = h
			var c := cg.lerp(cd, clampf(0.5 + b * 1.4, 0, 1) * (0.55 if d < 1 else 0.3))
			c = c.lerp(crk, clampf(rise * (0.35 + ridge * 0.5) + (0.25 if h > mtn * 0.7 else 0.0), 0, 0.9))
			if Gfx.foto:
				# Foto-Texturen bringen die Farbe mit; die Farbkarte färbt nur leicht und hellt/dunkelt großflächig
				var v := (0.88 if M.get("biome", "") == "snow" else 0.6) + 0.12 * clampf(0.5 + a, 0.0, 1.0)
				c = Color(v, v, v).lerp(c / maxf(c.get_luminance(), 0.1) * v, 0.18)
			cols.set_pixel(i, j, c)
	var him := Image.create_from_data(N, N, false, Image.FORMAT_RF, hs.to_byte_array())
	him.resize(px, px, Image.INTERPOLATE_CUBIC)
	cols.resize(px, px, Image.INTERPOLATE_BILINEAR)
	var ctl := Image.create_empty(px, px, false, Image.FORMAT_RF)
	var auto_bits: int = ClassDB.class_call_static("Terrain3DUtil", "enc_auto", true)
	ctl.fill(Color(ClassDB.class_call_static("Terrain3DUtil", "as_float", auto_bits), 0, 0, 1))
	terrain = ClassDB.instantiate("Terrain3D")
	terrain.free_editor_textures = false
	terrain.region_size = 512
	terrain.vertex_spacing = 8.0
	terrain.collision_mode = 0
	terrain.cast_shadows = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ultra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.mesh_lods = [4, 5, 7, 8][ql]
	terrain.mesh_size = [32, 32, 64, 64][ql]
	world.add_child(terrain)
	var mt = terrain.material
	mt.world_background = 1
	mt.auto_shader_enabled = true
	mt.set_shader_param("auto_slope", 1.2)
	mt.set_shader_param("auto_base_texture", 0)
	mt.set_shader_param("auto_overlay_texture", 1)
	mt.set_shader_param("blend_sharpness", 0.9)
	var g0 = ClassDB.instantiate("Terrain3DTextureAsset")
	g0.name = "Boden"
	g0.albedo_texture = _tex_rgba("res://assets/textures/terrain_ground.png")
	g0.uv_scale = 0.06
	var g1 = ClassDB.instantiate("Terrain3DTextureAsset")
	g1.name = "Fels"
	g1.albedo_texture = _tex_rgba("res://assets/textures/terrain_rock.png")
	g1.uv_scale = 0.05
	if Gfx.foto:
		_foto_terrain(g0, g1)
		# im Auto-Shader liegt die Deckschicht auf flachem Gelände: Boden oben, Fels an Hängen
		mt.set_shader_param("auto_base_texture", 1)
		mt.set_shader_param("auto_overlay_texture", 0)
		mt.set_shader_param("blend_sharpness", 0.75)
	terrain.assets.set_texture_asset(0, g0)
	terrain.assets.set_texture_asset(1, g1)
	terrain.set_camera(cam)
	terrain.data.import_images([him, ctl, cols], Vector3(-4096, 0, -4096), 0.0, 1.0)
	if not Gfx.foto:
		_toon_terrain()

## Foto-Texturen je Klima (Poly Haven, CC0): [Boden, Fels]
const FOTO := {"temperate": ["forrest_ground_01", "rock_08"], "city": ["rock_ground", "rock_08"], "snow": ["snow_01", "rock_08"],
	"desert": ["coast_sand_01", "sandstone_cracks"], "jungle": ["forest_leaves_02", "rock_wall_02"]}

func _foto_paths(i: int) -> Array:
	var n: String = FOTO.get(M.get("biome", "temperate"), FOTO.temperate)[i]
	return ["res://assets/textures/foto/%s_alb.webp" % n, "res://assets/textures/foto/%s_nrm.webp" % n]

## Gelände mit Foto-Oberflächen: Farbe+Höhe und Relief+Rauheit, Kacheln gegen sichtbare Wiederholung gedreht
func _foto_terrain(g0, g1) -> void:
	for k in 2:
		var g = [g0, g1][k]
		var p := _foto_paths(k)
		g.albedo_texture = _tex_rgba(p[0])
		g.normal_texture = _tex_rgba(p[1])
		g.uv_scale = [0.025, 0.018][k]
		g.set("normal_depth", 1.2)

var _fels: ShaderMaterial

## Pflanzen mit Foto-Oberfläche: Färbung je Klima (Instanzfarbe, Weiß = Originalfarbe)
const PFL_TINT := {"temperate": [Color(1, 1, 1), Color(0.9, 1.0, 0.85), Color(1.05, 1.0, 0.9)],
	"city": [Color(1, 1, 1), Color(1.05, 1.0, 0.88)],
	"snow": [Color(1.1, 1.08, 1.0), Color(1.2, 1.18, 1.12), Color(1.0, 0.98, 0.9)],
	"desert": [Color(1.15, 1.0, 0.75), Color(1.1, 0.95, 0.7)],
	"jungle": [Color(0.8, 1.05, 0.7), Color(0.75, 1.0, 0.65), Color(0.9, 1.05, 0.75)]}
var _pfl_m := {}
func _pfl_mat(card: bool) -> ShaderMaterial:
	if not _pfl_m.has(card):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pflanze.gdshader")
		m.set_shader_parameter("card", card)
		if card:
			m.set_shader_parameter("alb_tex", load("res://assets/textures/pflanzen/gras_karte.png"))
		else:
			var d := "res://assets/pflanzen/fern_02/textures/fern_02_%s_1k.jpg"
			m.set_shader_parameter("alb_tex", load(d % "diff"))
			m.set_shader_parameter("nrm_tex", load(d % "nor_gl"))
			m.set_shader_parameter("arm_tex", load(d % "arm"))
			m.set_shader_parameter("use_nrm", true)
			m.set_shader_parameter("use_arm", true)
			m.set_shader_parameter("wind", 0.5)
		if M.get("biome", "") == "snow":
			m.set_shader_parameter("frost", 0.55 if card else 0.75)
		_pfl_m[card] = m
	return _pfl_m[card]

## Grasbüschel als drei gekreuzte Karten (Bild: vier gebackene Büschel aus Poly-Haven-Gräsern)
func _gras_karten() -> Array:
	var out := []
	for u in [[0.0, 0.25], [0.25, 0.5], [0.5, 0.75], [0.75, 1.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var wd := 22.0
		var ht := 22.0
		for k in 3:
			var a := k * PI / 3.0 + 0.2
			var d := Vector3(cos(a), 0, sin(a)) * wd / 2
			var n := Vector3(-sin(a), 0, cos(a))
			var p := [-d, d, d + Vector3(0, ht, 0), -d + Vector3(0, ht, 0)]
			var uv := [Vector2(u[0], 1), Vector2(u[1], 1), Vector2(u[1], 0), Vector2(u[0], 0)]
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_uv(uv[i])
				st.add_vertex(p[i])
		out.append(st.commit())
	return out

## Farne als Büsche (Poly Haven fern_02, vier Formen), auf Spielmaß gebracht und etwas höher
var _farn_cache: Array = []
func _farne() -> Array:
	if _farn_cache.is_empty():
		var sc: Node3D = load("res://assets/pflanzen/fern_02/fern_02_1k.gltf").instantiate()
		for mi in sc.find_children("*", "MeshInstance3D", true, false):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ab: AABB = mi.mesh.get_aabb()
			var k := 34.0 / maxf(ab.size.x, ab.size.z)
			for s in mi.mesh.get_surface_count():
				st.append_from(mi.mesh, s, Transform3D(Basis.from_scale(Vector3(k, k * 1.7, k)), Vector3(-ab.get_center().x * k, 0, -ab.get_center().z * k)))
			_farn_cache.append(st.commit())
		sc.free()
	return _farn_cache
## ---------- Echte Bäume (Foto-Look) ----------
## Stamm und Äste als Körper mit Foto-Rinde, Nadeln und Laub als Bildkarten
## (gebacken aus Poly-Haven-Modellen: Tannen-Setzlinge und Inselbaum).
const BAUM_RINDE := {"tanne": "pine_bark", "laub": "bark_brown_02", "tot": "tree_bark_03", "palme": "palm_tree_bark"}
var _baum_m := {}
func _rinde_mat(art: String) -> ShaderMaterial:
	var key := "r_" + art
	if not _baum_m.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/fels.gdshader")
		var d := "res://assets/textures/baum/%s_%s.webp"
		m.set_shader_parameter("alb_tex", load(d % [BAUM_RINDE[art], "alb"]))
		m.set_shader_parameter("nrm_tex", load(d % [BAUM_RINDE[art], "nrm"]))
		m.set_shader_parameter("scale", 0.03)
		m.set_shader_parameter("tint", 0.1)
		m.set_shader_parameter("hell", 0.65 if art == "palme" else 1.0)
		if M.get("biome", "") == "snow":
			m.set_shader_parameter("snow_tex", load(_foto_paths(0)[0]))
			m.set_shader_parameter("snow", 0.7)
		_baum_m[key] = m
	return _baum_m[key]

func _krone_mat(art: String) -> ShaderMaterial:
	var key := "k_" + art
	if not _baum_m.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pflanze.gdshader")
		m.set_shader_parameter("card", true)
		m.set_shader_parameter("keep_n", true)
		m.set_shader_parameter("alb_tex", load("res://assets/textures/baum/baum_%s.png" % art))
		m.set_shader_parameter("wind", 0.45)
		m.set_shader_parameter("backlight", 0.1 if art == "laub" else 0.0)
		m.set_shader_parameter("base_dark", 0.55)
		if M.get("biome", "") == "snow":
			m.set_shader_parameter("frost", 0.5)
		_baum_m[key] = m
	return _baum_m[key]

## Eine Bildkarte: Fuß bei a, Spitze bei b, Breite w, quer in Richtung side; n = Licht-Normale
func _karte(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, w: float, u0: float, u1: float, v0: float, v1: float, n: Vector3) -> void:
	var h := side.normalized() * w * 0.5
	var p := [a - h, a + h, b + h, b - h]
	var uv := [Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])

## Tanne: Stamm + Kegel aus Zweigkarten (Quirle) + gekreuzte Kernkarten. Gibt [Stamm, Krone] zurück.
func _tanne(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var H := rng.randf_range(270.0, 320.0)
	var pr := Props.new()
	pr.taper(Vector3(0, -8, 0), Vector3(0, H * 0.9, 0), 7.5, 1.2, Color(0.45, 0.4, 0.35), 8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tw := 0.25  # ein Feld im Bild ist ein Viertel breit
	# Kern: drei gekreuzte, ganze Setzlinge in Baumgröße (dichte Silhouette)
	var R := H * 0.3
	for k in 3:
		var a := k * PI / 3.0 + rng.randf() * 0.5
		var t := rng.randi() % 4
		var sd := Vector3(cos(a), 0, sin(a))
		_karte(st, Vector3(0, H * 0.12, 0), Vector3(0, H, 0), sd, R * 2.1, t * tw, (t + 1) * tw, 0.0, 1.0, Vector3(0, 1, 0))
	# Quirle: Zweige von innen nach außen, leicht hängend
	var wh := 15
	for i in wh:
		var f := i / float(wh - 1)
		var y := lerpf(H * 0.2, H * 0.94, f) + rng.randf_range(-4, 4)
		var L := lerpf(R * 1.05, R * 0.18, f) * rng.randf_range(0.85, 1.1)
		var nb := 6 if f < 0.7 else 4
		var off := rng.randf() * TAU
		for j in nb:
			var a := off + j * TAU / nb + rng.randf_range(-0.3, 0.3)
			var dir := Vector3(cos(a), -rng.randf_range(0.15, 0.4), sin(a)).normalized()
			var base := Vector3(0, y, 0) + dir * 3.0
			var tip := base + dir * L
			var hside := Vector3(-sin(a), 0, cos(a))
			var vside := hside.cross(dir).normalized()
			var n := (Vector3(cos(a), 0, sin(a)) + Vector3(0, 0.9, 0)).normalized()
			var t := rng.randi() % 4
			_karte(st, base, tip, hside, L * 0.8, t * tw, (t + 1) * tw, 0.0, 1.0, n)
			_karte(st, base, tip, hside.lerp(vside, 0.6), L * 0.7, t * tw, (t + 1) * tw, 0.0, 1.0, n)
	return [pr.done(), st.commit()]

## Einzelne Farnwedel (Poly Haven fern_02) als Palmwedel: jeder Wedel liegt danach
## mit dem Fuß im Ursprung und zeigt in +X. Länge in x = 1.
static var _wedel_cache: Array = []
func _farnwedel() -> Array:
	if not _wedel_cache.is_empty():
		return _wedel_cache
	var sc: Node3D = load("res://assets/pflanzen/fern_02/fern_02_1k.gltf").instantiate()
	for mi in sc.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		var c: Vector3 = mesh.get_aabb().get_center()
		for si in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			# zusammenhängende Teile = einzelne Wedel
			var par := []
			par.resize(pos.size())
			for i in pos.size():
				par[i] = i
			for t in range(0, idx.size(), 3):
				var a := _uf(par, idx[t])
				for k in [1, 2]:
					var b := _uf(par, idx[t + k])
					if a != b:
						par[b] = a
			var groups := {}
			for t in range(0, idx.size(), 3):
				var r := _uf(par, idx[t])
				if not groups.has(r):
					groups[r] = []
				groups[r].append(t)
			for r in groups:
				var tris: Array = groups[r]
				if tris.size() < 30:
					continue
				# Fuß = Punkt nahe der Pflanzenmitte, Spitze = am weitesten davon
				var base := Vector3.ZERO
				var bd := 1e9
				for t in tris:
					for k in 3:
						var v: Vector3 = pos[idx[t + k]]
						var d := Vector2(v.x - c.x, v.z - c.z).length()
						if d < bd:
							bd = d
							base = v
				var tip := base
				for t in tris:
					for k in 3:
						var v: Vector3 = pos[idx[t + k]]
						if Vector2(v.x - base.x, v.z - base.z).length() > Vector2(tip.x - base.x, tip.z - base.z).length():
							tip = v
				var fwd := Vector3(tip.x - base.x, 0, tip.z - base.z)
				var L := fwd.length()
				if L < 1e-4:
					continue
				fwd /= L
				var side := fwd.cross(Vector3.UP)
				var b := Basis(fwd, Vector3.UP, side).inverse()
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for t in tris:
					for k in 3:
						var i: int = idx[t + k]
						st.set_normal((b * nrm[i]).normalized())
						st.set_uv(uv[i])
						st.add_vertex(b * (pos[i] - base) / L)
				_wedel_cache.append(st)
	sc.free()
	return _wedel_cache

func _uf(par: Array, x: int) -> int:
	while par[x] != x:
		par[x] = par[par[x]]
		x = par[x]
	return x

## Palme: gebogener Stamm mit Foto-Rinde, Krone aus 11 Wedeln. Gibt [Stamm, Krone] zurück.
func _palme(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pr := Props.new()
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.2, 0.45)
	var H := rng.randf_range(200.0, 240.0)
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(0, -8 + t * (H + 8), 0) + lean * t * t * 120.0)
	for i in 8:
		pr.taper(pts[i], pts[i + 1], 7.0 - i * 0.4, 6.6 - i * 0.4, Color(0.5, 0.45, 0.4), 9)
	var top: Vector3 = pts[8]
	pr.prim(Props.sphere(7.5, 8, 5), Props.T(top + Vector3(0, 2, 0)), Color(0.4, 0.38, 0.3))
	var wedel := _farnwedel()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 11
	for k in n:
		var a := k * TAU / n + rng.randf_range(-0.2, 0.2)
		var L := rng.randf_range(105.0, 135.0)
		# junge Wedel oben steiler, alte unten hängend
		var pitch := rng.randf_range(-0.55, 0.35)
		var xf := Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3(0, 0, 1), pitch) * Basis.from_scale(Vector3(L, L * 0.7, L * 0.5)), top)
		var w: SurfaceTool = wedel[rng.randi() % wedel.size()]
		st.append_from(w.commit(), 0, xf)
	st.generate_tangents()
	return [pr.done(), st.commit()]

## Laubbaum: Stamm mit Hauptästen + Krone aus Laub-Ballen (Bildkarten, nach außen gerichtet)
func _laubbaum(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pr := Props.new()
	var bark := Color(0.45, 0.42, 0.38)
	var fork := Vector3(rng.randf_range(-6, 6), rng.randf_range(85, 105), rng.randf_range(-6, 6))
	pr.taper(Vector3(0, -8, 0), fork, 9.0, 6.0, bark, 9)
	var C := fork + Vector3(0, 70, 0)
	var tips := []
	for i in 4:
		var a := i * TAU / 4.0 + rng.randf_range(-0.4, 0.4)
		var tp := fork + Vector3(cos(a) * 48, rng.randf_range(45, 80), sin(a) * 48)
		pr.taper(fork, tp, 5.0, 1.8, bark, 6)
		tips.append(tp)
	pr.taper(fork, fork + Vector3(0, 110, 0), 4.5, 1.2, bark, 6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var RX := rng.randf_range(80.0, 95.0)
	var RY := rng.randf_range(58.0, 68.0)
	# Ballen auf einer Ellipsoid-Hülle, die Bildfläche zeigt nach außen
	var nc := 26
	for i in nc:
		var yy := 1.0 - 2.0 * (i + 0.5) / nc
		var yy2 := clampf(yy * 0.85 + 0.1, -0.75, 1.0)
		var r := sqrt(maxf(0.0, 1.0 - yy2 * yy2))
		var a := i * 2.39996 + rng.randf() * 0.4
		var o := Vector3(cos(a) * r, yy2, sin(a) * r)
		var pos := C + Vector3(o.x * RX, o.y * RY, o.z * RX) * rng.randf_range(0.6, 0.85)
		var nrm := Vector3(o.x / RX, o.y / RY, o.z / RX).normalized()
		var w := rng.randf_range(95.0, 125.0)
		# Karte senkrecht zur Normale, zufällig um die Normale gedreht
		var side := nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
		var upv := side.cross(nrm).normalized()
		var rot := rng.randf_range(-0.35, 0.35)
		side = side.rotated(nrm, rot)
		upv = upv.rotated(nrm, rot)
		var t := rng.randi() % 4
		var u0 := (t % 2) * 0.5
		var v0 := (t >> 1) * 0.5
		var hh := w * 0.25
		_karte(st, pos - upv * hh, pos + upv * hh, side, w, u0, u0 + 0.5, v0, v0 + 0.5, nrm)
	# Innen: drei gekreuzte, senkrechte Ballen, damit die Krone nicht hohl wirkt
	for k in 3:
		var a := k * PI / 3.0
		var sd := Vector3(cos(a), 0, sin(a))
		var t := rng.randi() % 4
		var u0 := (t % 2) * 0.5
		var v0 := (t >> 1) * 0.5
		_karte(st, C - Vector3(0, RY * 0.9, 0), C + Vector3(0, RY * 0.9, 0), sd, RX * 2.0, u0, u0 + 0.5, v0, v0 + 0.5, Vector3.UP)
	return [pr.done(), st.commit()]

## Felsen mit Foto-Oberfläche (gleiche Gesteinsart wie die Hänge)
func _fels_mat() -> ShaderMaterial:
	if _fels == null:
		_fels = ShaderMaterial.new()
		_fels.shader = load("res://shaders/fels.gdshader")
		var p := _foto_paths(1)
		_fels.set_shader_parameter("alb_tex", load(p[0]))
		_fels.set_shader_parameter("nrm_tex", load(p[1]))
		if M.get("biome", "") == "snow":
			_fels.set_shader_parameter("snow_tex", load(_foto_paths(0)[0]))
			_fels.set_shader_parameter("snow", 1.0)
	return _fels

func _tex_rgba(path: String) -> ImageTexture:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Gemalter Licht-Look aus Aethervale auch für das Gelände
func _toon_terrain() -> void:
	var rid: RID = terrain.material.get_shader_rid()
	if not rid.is_valid():
		return
	var code := RenderingServer.shader_get_code(rid)
	if code == "" or code.contains("void light("):
		return
	code += """
void light() {
	float d = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.25, 0.6, ATTENUATION);
	DIFFUSE_LIGHT += smoothstep(-0.05, 0.2, d) * shadow * LIGHT_COLOR * 1.1 / PI;
}
"""
	var sh := Shader.new()
	sh.code = code
	terrain.material.shader_override = sh
	terrain.material.shader_override_enabled = true

# ---------- 3D-Aufbau ----------
## Gemalter Toon-Look aus Aethervale. fig = Figur mit feiner Kontur.
func mat(col: int, rough := 0.85, metal := 0.0, fig := false) -> ShaderMaterial:
	var key := "%x_%.2f_%.2f_%s" % [col, rough, metal, fig]
	if _metall_an:
		key = "metall_" + key
	if _mats.has(key):
		return _mats[key]
	if _metall_an:
		_mats[key] = _metall_mat(Data.hexcol(col), metal)
		return _mats[key]
	var m := toon(Data.hexcol(col), 0.0 if fig else 0.6, metal)
	if fig:
		m.set_shader_parameter("cam_fill", 0.16)
		m.next_pass = _outline
	_mats[key] = m
	return m

static var _toon_sh: Shader
## Ernter im Foto-Look: während _enemy_mesh liefert mat() Foto-Metall statt Comic-Material
var _metall_an := false
func _metall_mat(c: Color, metal: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/metall.gdshader")
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("alb_tex", load("res://assets/textures/foto/rusty_metal_02_alb.webp"))
	m.set_shader_parameter("nrm_tex", load("res://assets/textures/foto/rusty_metal_02_nrm.webp"))
	var dark := c.get_luminance() < 0.3
	m.set_shader_parameter("metal", 0.7 if metal >= 0.5 or dark else 0.15)
	m.set_shader_parameter("rost", 0.12 if dark else 0.3)
	return m
static var _toon2_sh: Shader
var _outline: ShaderMaterial

func toon(col: Color, paint := 0.6, metal := 0.0, double := false) -> ShaderMaterial:
	if _toon_sh == null:
		_toon_sh = load("res://shaders/toon.gdshader")
		_toon2_sh = load("res://shaders/toon_double.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _toon2_sh if double else _toon_sh
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("paint", paint)
	m.set_shader_parameter("metal_sheen", metal * 0.8)
	return m

# Ausrüstung und Waffen der Figuren im Foto-Look: Metall (Helm, Schnallen, Läufe), Leder (Riemen, dunkle Teile)
# und Segeltuch (Rucksack, Weste, Halstuch). SL_FIGUR=0 zeigt die alten Comic-Figuren.
var figur_foto := Gfx.foto and OS.get_environment("SL_FIGUR") != "0"

func _figur_mat(col: int, metal: float) -> ShaderMaterial:
	var key := "figur_%x_%.2f" % [col, metal]
	if _mats.has(key):
		return _mats[key]
	var c := Data.hexcol(col)
	var m: ShaderMaterial
	if metal >= 0.3:
		m = _metall_mat(c, metal)
		m.set_shader_parameter("rost", 0.08)
		m.set_shader_parameter("scale", 0.08)
	else:
		var leder := c.get_luminance() < 0.2
		var t := "brown_leather" if leder else "hessian_230"
		m = ShaderMaterial.new()
		m.shader = load("res://shaders/metall.gdshader")
		m.set_shader_parameter("col", c)
		m.set_shader_parameter("alb_tex", load("res://assets/textures/foto/%s_alb.webp" % t))
		m.set_shader_parameter("nrm_tex", load("res://assets/textures/foto/%s_nrm.webp" % t))
		m.set_shader_parameter("metal", 0.0)
		m.set_shader_parameter("rost", 0.0)
		m.set_shader_parameter("stoff", 0.75 if leder else 1.0)
		m.set_shader_parameter("scale", 0.07 if leder else 0.12)
	m.set_shader_parameter("fill", 0.16)
	_mats[key] = m
	return m

func fig(col: int, metal := 0.0) -> ShaderMaterial:
	if figur_foto:
		return _figur_mat(col, metal)
	var m := toon(Data.hexcol(col), 0.0, metal)
	m.set_shader_parameter("cam_fill", 0.12)
	m.next_pass = _outline
	return m

func glow(col: int, energy := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = Data.hexcol(col)
	m.emission_energy_multiplier = energy
	return m

func addm(mesh: Mesh, m: Material, x: float, y: float, z: float, parent: Node3D = null, cast := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = Vector3(x, y, z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast and hi) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else world).add_child(mi)
	return mi

## Leistung: kleine Teile werfen keinen Schatten und werden in der Ferne nicht gezeichnet
## (sie wären dort nur wenige Pixel groß). Große Teile bleiben immer sichtbar.
func _lod(root: Node) -> void:
	var f: float = [0.6, 0.75, 1.0, 1.6][ql]
	var cut: float = [99.0, 99.0, 12.0, 6.0][ql]
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin != null or mi.get_parent() is Skeleton3D or mi.visibility_range_end > 0.0:
			continue
		var sz: Vector3 = mi.mesh.get_aabb().size * mi.global_transform.basis.get_scale()
		var d := maxf(sz.x, maxf(sz.y, sz.z))
		if d < cut:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# leuchtende Markierungen (Kistenlampe, Warnlichter) bleiben aus der Ferne sichtbar
		var m = mi.material_override
		if d < 25.0 and not (m is BaseMaterial3D and (m.emission_enabled or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)):
			mi.visibility_range_end = clampf(d * 90.0 * f, 220.0, 1600.0)

## unsichtbares Hindernis für Fässer, Felsen, Panzersperren: Mitte (x, z), halbe Breite/Tiefe, Höhe
func _prop_wall(x: float, z: float, hw: float, hd: float, hgt: float, y0 := 0.0, soft := false) -> void:
	if x < -hw or z < -hd or x > W + hw or z > W + hd:
		return  # außerhalb des Spielfelds (Hügelkranz): unerreichbar
	var w := Wall.new()
	w.y0 = y0
	w.x = x - hw
	w.y = z - hd
	w.w = hw * 2.0
	w.h = hd * 2.0
	w.hgt = hgt
	w.part = true
	w.prop = true
	w.soft = soft
	walls.append(w)

static func bx(w: float, h: float, d: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, d)
	return b

static func cy(rt: float, rb: float, h: float, seg := 14, caps := true) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	c.cap_top = caps
	c.cap_bottom = caps
	return c

static func sph(r: float, seg := 16, rings := 12, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = seg
	s.rings = rings
	s.is_hemisphere = hemi
	return s

static func tor(r: float, tube: float, rs := 18, ring := 8) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = rs
	t.ring_segments = ring
	return t

## Abgerundeter Quader (Taschen, Platten, Rucksack): Kugel zur Superellipse verformt, e klein = kantiger
static var _rbx_c := {}
static func rbx(w: float, h: float, d: float, e := 0.3) -> ArrayMesh:
	var key := "%.2f_%.2f_%.2f_%.2f" % [w, h, d, e]
	if _rbx_c.has(key):
		return _rbx_c[key]
	var sm := SphereMesh.new()
	sm.radial_segments = 16
	sm.rings = 10
	var a := sm.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var hs := Vector3(w, h, d) / 2.0
	for i in v.size():
		var n := v[i].normalized()
		var q := Vector3(signf(n.x) * pow(absf(n.x), e), signf(n.y) * pow(absf(n.y), e), signf(n.z) * pow(absf(n.z), e))
		v[i] = q * hs
		var g := Vector3(signf(n.x) * pow(absf(n.x), 2.0 - e) / hs.x, signf(n.y) * pow(absf(n.y), 2.0 - e) / hs.y, signf(n.z) * pow(absf(n.z), 2.0 - e) / hs.z)
		nr[i] = g.normalized() if g.length() > 0.00001 else n
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_rbx_c[key] = m
	return m

## Kantige Low-Poly-Form (wie flatShading in three.js)
static func flat(m: PrimitiveMesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.deindex()
	st.generate_normals()
	return st.commit()

func inst(mesh: Mesh, m: ShaderMaterial, list: Array, cast: bool) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var q: Dictionary = list[i]
		var b := Basis.from_euler(Vector3(q.get("rx", 0.0), q.get("ry", 0.0), q.get("rz", 0.0)))
		var s: float = q.get("s", 1.0)
		b = b.scaled(Vector3(q.get("sx", s), q.get("sy", s), q.get("sz", s)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(q.x, q.get("y", 0.0) + gh(q.x, q.z), q.z)))
		mm.set_instance_color(i, (q.c if q.c is Color else Data.hexcol(q.c)) if q.has("c") else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mt := m.duplicate() as ShaderMaterial
	mt.set_shader_parameter("use_vertex_color", true)
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast and hi) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)

## Belegungsraster (Zelle 32 Einheiten): Wände, Häuser, Kisten, Ausgänge.
## Schnelle Prüfung für das Verteilen tausender Pflanzen auf großen Karten.
const OCC_C := 32.0
var _occ := PackedByteArray()
var _occ_n := 0

func _build_occ() -> void:
	_occ_n = int(ceil(W / OCC_C)) + 1
	_occ.resize(_occ_n * _occ_n)
	_occ.fill(0)
	var mark := func(x0: float, z0: float, x1: float, z1: float):
		for j in range(maxi(0, int(z0 / OCC_C)), mini(_occ_n - 1, int(z1 / OCC_C)) + 1):
			for i in range(maxi(0, int(x0 / OCC_C)), mini(_occ_n - 1, int(x1 / OCC_C)) + 1):
				_occ[j * _occ_n + i] = 1
	for w in walls:
		if w.y0 <= 0.0:
			mark.call(w.x, w.y, w.x + w.w, w.y + w.h)
	for b in houses:
		mark.call(b.position.x, b.position.y, b.end.x, b.end.y)
	for c in crates:
		mark.call(c.x - 20, c.y - 20, c.x + 20, c.y + 20)
	for L in lifts:
		mark.call(L.x - 95, L.y - 95, L.x + 95, L.y + 95)
	mark.call(gen.x - 60, gen.y - 60, gen.x + 60, gen.y + 60)

func _occ_free(x: float, z: float, r: float) -> bool:
	var rc := int(ceil(r / OCC_C))
	var ci := int(x / OCC_C)
	var cj := int(z / OCC_C)
	for j in range(maxi(0, cj - rc), mini(_occ_n - 1, cj + rc) + 1):
		for i in range(maxi(0, ci - rc), mini(_occ_n - 1, ci + rc) + 1):
			if _occ[j * _occ_n + i] != 0:
				return false
	return true

func free_spots(n: int, r: float) -> Array:
	if _occ.is_empty():
		_build_occ()
	var out := []
	for i in n * 4:
		if out.size() >= n:
			break
		var x := rnd(30, W - 30)
		var z := rnd(30, W - 30)
		if not _occ_free(x, z, r) or (r > 12 and hyp(p.x - x, p.y - z) < 170):
			continue
		out.append({"x": x, "z": z})
	return out

func tex(path: String) -> Texture2D:
	return load(path)

## Toon-Material für Gegenstände mit Vertex-Farben, etwas verschmutzt
var _pmat: ShaderMaterial
func _prop_mat() -> ShaderMaterial:
	if _pmat == null:
		_pmat = toon(Color.WHITE, 0.5, 0.1)
		_pmat.set_shader_parameter("use_vertex_color", true)
		_pmat.set_shader_parameter("grime", 0.7)
		_pmat.set_shader_parameter("grime_h", 60.0)
		_pmat.set_shader_parameter("desat", 0.1)
	return _pmat

## Liste zufällig auf mehrere Varianten verteilen
func _inst_var(meshes: Array, m: ShaderMaterial, list: Array, cast: bool) -> void:
	var parts := []
	for i in meshes.size():
		parts.append([])
	for q in list:
		parts[randi() % meshes.size()].append(q)
	for i in meshes.size():
		inst(meshes[i], m, parts[i], cast)

## Bäume: Kiefern, Laubbäume und tote Bäume
var _tree_meshes: Array = []
func _trees(list: Array, cast: bool) -> void:
	var biome: String = M.get("biome", "temperate")
	if _tree_meshes.is_empty():
		match biome:
			"snow":
				_tree_meshes = [[Props.pine(0.5, true), Props.pine(3.3, true)], [Props.dead_tree(2.0), Props.dead_tree(6.6)]]
			"desert":
				_tree_meshes = [[Props.palm(0.4), Props.palm(2.9)], [Props.dead_tree(2.0), Props.dead_tree(6.6)]]
			"jungle":
				_tree_meshes = [[Props.palm(0.4), Props.palm(2.9)], [Props.broadleaf(1.1), Props.broadleaf(5.2), Props.broadleaf(8.8)]]
			_:
				_tree_meshes = [[Props.pine(0.5), Props.pine(3.3)], [Props.broadleaf(1.1), Props.broadleaf(5.2)], [Props.dead_tree(2.0), Props.dead_tree(6.6)]]
	var share: Array = {"snow": [0.7, 1.0], "desert": [0.55, 1.0], "jungle": [0.35, 1.0]}.get(biome, [0.45, 0.78, 1.0])
	var lists := []
	for k in _tree_meshes.size():
		lists.append([])
	for q in list:
		var r := randf()
		var k := 0
		while k < share.size() - 1 and r > share[k]:
			k += 1
		var g := rnd(0.85, 1.08)
		var sc := rnd(0.85, 1.25)
		if biome == "jungle" and k == 1:
			sc = rnd(1.3, 2.0)
		elif biome == "desert" and k == 1:
			sc = rnd(0.45, 0.8)
		tree_list.append(Vector2(q.x, q.z))
		lists[k].append({"x": q.x, "z": q.z, "y": 0.0, "s": sc, "ry": rnd(0, 6.28), "c": Color(minf(1.0, g * rnd(0.95, 1.05)), minf(1.0, g), minf(1.0, g * rnd(0.92, 1.02)))})
		# Stamm ist fest
		_prop_wall(q.x, q.z, 6.0 * sc, 6.0 * sc, 220.0 * sc)
	var tm := _prop_mat().duplicate()
	tm.set_shader_parameter("grime", 0.0)
	var tm2 := toon(Color.WHITE, 0.3, 0.0, true)
	tm2.set_shader_parameter("use_vertex_color", true)
	for k in _tree_meshes.size():
		# Palmwedel sind einseitige Flächen: beidseitiges Material
		var is_palm: bool = (biome == "desert" or biome == "jungle") and k == 0
		var art := _baum_art(biome, k)
		if Gfx.foto and art != "" and OS.get_environment("SL_BAUM") != "0":
			_baeume_foto(art, lists[k], cast)
			continue
		_inst_var(_tree_meshes[k], tm2 if is_palm else tm, lists[k], cast)

## Welche Baumart in welcher Gruppe steckt
func _baum_art(biome: String, k: int) -> String:
	match biome:
		"snow":
			return ["tanne", "tot"][k]
		"desert":
			return ["palme", "tot"][k]
		"jungle":
			return ["palme", "laub"][k]
	return ["tanne", "laub", "tot"][k]

## Echte Bäume: je Variante zwei Schichten (Rinde, Krone) mit denselben Plätzen
var _baum_cache := {}
func _baeume_foto(art: String, list: Array, cast: bool) -> void:
	if not _baum_cache.has(art):
		var v := []
		for i in 3:
			match art:
				"tanne":
					v.append(_tanne(11 + i * 7))
				"laub":
					v.append(_laubbaum(5 + i * 13))
				"palme":
					v.append(_palme(3 + i * 17))
				_:
					v.append([Props.dead_tree(2.0 + i * 2.3), null])
		_baum_cache[art] = v
	var vs: Array = _baum_cache[art]
	var parts := []
	for i in vs.size():
		parts.append([])
	for q in list:
		var q2: Dictionary = q.duplicate()
		q2.c = Color.WHITE.lerp(q.c, 0.5) * (0.8 if art == "tanne" else 1.0)
		q2.c.a = 1.0
		parts[randi() % vs.size()].append(q2)
	for i in vs.size():
		inst(vs[i][0], _rinde_mat(art), parts[i], cast)
		if vs[i][1] != null:
			inst(vs[i][1], _pfl_mat(false) if art == "palme" else _krone_mat(art), parts[i], cast)

## Wetter: Schneefall, Sandwehen, Pollen im Dschungel (folgt der Kamera)
func _weather(biome: String) -> void:
	if biome not in ["snow", "desert", "jungle"]:
		return
	var p2 := CPUParticles3D.new()
	p2.amount = (900 if biome == "snow" else 260) if hi else (450 if biome == "snow" else 140)
	p2.lifetime = 6.0 if biome == "snow" else 5.0
	p2.preprocess = 6.0
	p2.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p2.emission_box_extents = Vector3(700, 260, 700)
	p2.local_coords = false
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match biome:
		"snow":
			q.size = Vector2(2.2, 2.2)
			m.albedo_color = Color(1, 1, 1, 0.85)
			p2.direction = Vector3(0.3, -1, 0.1)
			p2.spread = 12
			p2.gravity = Vector3(6, -14, 2)
			p2.initial_velocity_min = 40
			p2.initial_velocity_max = 70
		"desert":
			q.size = Vector2(1.4, 1.4)
			m.albedo_color = Color(0.9, 0.78, 0.55, 0.5)
			p2.direction = Vector3(1, 0.05, 0.3)
			p2.spread = 15
			p2.gravity = Vector3.ZERO
			p2.initial_velocity_min = 90
			p2.initial_velocity_max = 160
		"jungle":
			q.size = Vector2(1.0, 1.0)
			m.albedo_color = Color(0.95, 1.0, 0.7, 0.6)
			p2.direction = Vector3(0, 1, 0)
			p2.spread = 180
			p2.gravity = Vector3(0, 1, 0)
			p2.initial_velocity_min = 2
			p2.initial_velocity_max = 8
	q.material = m
	p2.mesh = q
	p2.position = Vector3(0, 80, -300)
	cam.add_child(p2)

## Häuser mit Foto-Oberflächen (Putz, Ziegel, Beton; Poly Haven CC0)
func _haus_shader() -> Shader:
	return load("res://shaders/haus.gdshader")

func _haus_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _haus_shader()
	var d := "res://assets/textures/foto/%s_%s.webp"
	for k in [["putz", "grey_plaster_02"], ["ziegel", "red_brick_03"], ["beton", "dirty_concrete"], ["innen", "damaged_plaster"], ["diele", "weathered_brown_planks"], ["holz", "rough_wood"]]:
		m.set_shader_parameter(k[0] + "_alb", load(d % [k[1], "alb"]))
		m.set_shader_parameter(k[0] + "_nrm", load(d % [k[1], "nrm"]))
	if M.get("biome", "") == "snow":
		m.set_shader_parameter("snow", 1.0)
	return m

## Zerbombte Häuser (Ruins) für Block w; Schutt sammelt sich in rub.
var _ruin_mat: ShaderMaterial

## Realistische Innenräume (Foto-Putz, Dielen, Holz); SL_INNEN=0 = alte Innenräume
func _innen_real() -> bool:
	return Gfx.foto and OS.get_environment("SL_HAUS") != "0" and OS.get_environment("SL_INNEN") != "0"

func _ruin_block(w, gn: Node3D, rub: Dictionary, r: Ruins = null, mesh: ArrayMesh = null) -> void:
	if _ruin_mat == null and Gfx.foto and OS.get_environment("SL_HAUS") != "0":
		_ruin_mat = _haus_mat()
	if _ruin_mat == null:
		_ruin_mat = toon(Color.WHITE, 0.45, 0.0, true)
		_ruin_mat.set_shader_parameter("use_vertex_color", true)
		_ruin_mat.set_shader_parameter("desat", 0.25)
		_ruin_mat.set_shader_parameter("grime", 1.0)
		_ruin_mat.set_shader_parameter("grime_h", 95.0)
		_ruin_mat.set_shader_parameter("brick", 1.0)
		_ruin_mat.set_shader_parameter("brick_col", Color(0.48, 0.26, 0.19))
	if r == null:
		Ruins.real = _innen_real()
		r = Ruins.new()
		var fac := Data.hexcol(pick(M.fac)).lerp(Color(0.6, 0.58, 0.54), 0.3).darkened(0.1)
		mesh = r.build(w, fac, M.get("chim", false) or randf() < 0.2, {"snow": M.get("biome", "") == "snow"})
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _ruin_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gn.add_child(mi)
	# Schutt am Blockrand und innen (nur Optik)
	rub.get_or_add("r", [])
	rub.get_or_add("s", [])
	var rc := [0x6e6a62, 0x7d776c, 0x5e5850, 0x7a5a48, 0x6a5040]
	if M.get("biome", "") == "desert":
		rc = [0xc9a670, 0xb8955e, 0xd4b47e, 0x9a8a70]
	elif M.get("biome", "") == "snow":
		rc = [0xe4e8ee, 0xd8dde4, 0xc8ced6, 0x8a8a8a]
	var gy := gn.position.y
	for q in r.extra_rubble:
		var sc := rnd(1.2, 2.4)
		rub["r"].append({"x": q.x, "z": q.z, "y": q.y + gy - gh(q.x, q.z), "s": sc, "sy": sc * rnd(0.35, 0.6), "ry": rnd(0, 3), "c": pick(rc)})
	for k in ri(4, 9):
		var e := ri(0, 3)
		var t := randf()
		var o := rnd(4, 22)
		var x: float = w.x + (t * w.w if e % 2 == 0 else (-o if e == 3 else w.w + o))
		var z: float = w.y + (t * w.h if e % 2 == 1 else (-o if e == 2 else w.h + o))
		var sc := rnd(0.7, 2.0)
		rub["r"].append({"x": x, "z": z, "y": 0.0, "s": sc, "sy": sc * rnd(0.3, 0.55), "ry": rnd(0, 3), "c": pick(rc)})
		if randf() < 0.5:
			rub["s"].append({"x": x + rnd(-12, 12), "z": z + rnd(-12, 12), "y": 3.0, "s": rnd(0.6, 1.3), "ry": rnd(0, 3), "rx": rnd(-0.35, 0.35), "rz": rnd(-0.35, 0.35), "c": pick(rc)})

## Fußboden im Erdgeschoss: Dielen (Bunker: Beton), folgt dem Gelände knapp darüber,
## zu den Wänden hin staubig. Nur Optik, gelaufen wird weiter auf dem Gelände.
func _innen_boden(w: Wall, th: float, gn: Node3D, bunker: bool, rub: Dictionary) -> void:
	var x0 := w.x + th - 1.0
	var z0 := w.y + th - 1.0
	var x1 := w.x + w.w - th + 1.0
	var z1 := w.y + w.h - th + 1.0
	var nx := maxi(2, int(ceil((x1 - x0) / 16.0)))
	var nz := maxi(2, int(ceil((z1 - z0) / 16.0)))
	var gy := gn.position.y
	var hb := absi(int(w.x * 7.0 + w.y * 13.0))
	var hell := 0.85 + float(hb % 5) * 0.05
	var stt := SurfaceTool.new()
	stt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(x0, x1, float(i) / nx)
			var z := lerpf(z0, z1, float(j) / nz)
			var dw := minf(minf(x - x0, x1 - x), minf(z - z0, z1 - z))
			var dust := clampf(1.0 - dw / 45.0, 0.0, 1.0)
			dust = 0.3 + dust * dust * 0.7
			var c := Color(0.46, 0.44, 0.4, 0.0) if bunker else Color(dust, hell, 0.0, 0.375)
			pts.append([Vector3(x, gh(x, z) - gy + 1.2, z), c])
	for j in nz:
		for i in nx:
			var a: Array = pts[j * (nx + 1) + i]
			var b: Array = pts[j * (nx + 1) + i + 1]
			var c2: Array = pts[(j + 1) * (nx + 1) + i + 1]
			var d: Array = pts[(j + 1) * (nx + 1) + i]
			for v in [a, b, c2, a, c2, d]:
				stt.set_color(v[1])
				stt.set_normal(Vector3.UP)
				stt.add_vertex(v[0])
	var mi := MeshInstance3D.new()
	mi.mesh = stt.commit()
	mi.material_override = _ruin_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gn.add_child(mi)
	# Putzbrocken und Ziegelsplitter an den Wänden (eigener Zufall: ändert nichts an der Karte)
	var rg := RandomNumberGenerator.new()
	rg.seed = hb
	var cols := [0x8a8478, 0x7a7468, 0x6e4a3a, 0x5e4034, 0x5a5650]
	for k in rg.randi_range(6, 12):
		var e := rg.randi_range(0, 3)
		var t := rg.randf()
		var o := rg.randf_range(4.0, 16.0)
		var x: float = lerpf(x0, x1, t) if e % 2 == 0 else (x0 + o if e == 3 else x1 - o)
		var z: float = lerpf(z0, z1, t) if e % 2 == 1 else (z0 + o if e == 0 else z1 - o)
		var sc := rg.randf_range(0.35, 0.9)
		rub.get_or_add("r", []).append({"x": x, "z": z, "y": 1.0, "s": sc, "sy": sc * rg.randf_range(0.3, 0.5), "ry": rg.randf_range(0, 3), "c": cols[rg.randi() % cols.size()]})
		for m in rg.randi_range(1, 3):
			rub.get_or_add("s", []).append({"x": x + rg.randf_range(-18, 18), "z": z + rg.randf_range(-18, 18), "y": 1.5, "s": rg.randf_range(0.1, 0.2), "ry": rg.randf_range(0, 3), "rx": rg.randf_range(-0.2, 0.2), "rz": rg.randf_range(-0.2, 0.2), "c": cols[rg.randi() % cols.size()]})

## Möbel in den Häusern (Tisch, Regal, Schrank, Bett, Ofen), je Art eine Instanz-Liste
func _furniture() -> void:
	if furn.is_empty():
		return
	var lists := [[], [], [], [], []]
	for f in furn:
		lists[f.k].append({"x": f.x, "z": f.z, "y": 1.0 if Ruins.real else 0.0, "ry": f.ry, "c": Color(rnd(0.85, 1.0), rnd(0.85, 1.0), rnd(0.85, 1.0))})
	var ms := [Props.table(), Props.shelf(), Props.cabinet(), Props.bed(), Props.stove()]
	var fm := _prop_mat()
	if Ruins.real and _ruin_mat != null and _ruin_mat.shader == _haus_shader():
		# Möbel mit Holzmaserung (Haus-Shader), Eisen und Stoff ohne
		fm = _ruin_mat.duplicate() as ShaderMaterial
		fm.set_shader_parameter("moebel", 1.0)
		fm.set_shader_parameter("grime", 0.6)
		fm.set_shader_parameter("grime_h", 40.0)
	for k in ms.size():
		inst(ms[k], fm, lists[k], true)

func _ruin_emit(rub: Dictionary) -> void:
	inst(flat(sph(11, 7, 4)), mat(0xffffff, 0.95), rub.get("r", []), true)
	# größere Schutthaufen am Boden sind fest
	for q in rub.get("r", []):
		if q.s >= 1.3 and q.y <= 1.0:
			_prop_wall(q.x, q.z, 7.0 * q.s, 7.0 * q.s, maxf(8.0, 11.0 * q.sy))
	inst(bx(26, 3, 16), mat(0xffffff, 0.9), rub.get("s", []), true)

func _build3d() -> void:
	world = Node3D.new()
	add_child(world)
	var el: float = M.sun.el
	var hz := sqrt(1 - el * el) / hyp(0.62, 0.78)
	var SUN := Vector3(0.62 * hz, el, 0.78 * hz)
	# Umgebung
	env = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	var bg := Data.hexcol(M.bg)
	var fogc := Data.hexcol(M.fog[0])
	var top := Color.from_hsv(bg.h, minf(bg.s * 1.4 + 0.15, 0.55), bg.v * 0.8)
	var hor := fogc.lerp(bg, 0.35).lightened(0.08)
	var sun_c := Data.hexcol(M.sun.col)
	sm.set_shader_parameter("top_color", _lin(top))
	sm.set_shader_parameter("horizon_color", _lin(hor))
	sm.set_shader_parameter("sun_color", _lin(sun_c))
	sm.set_shader_parameter("sun_dir", SUN.normalized())
	sm.set_shader_parameter("night", 0.45 if el < 0.06 else 0.0)
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Umgebungslicht aus dem Himmel: weiche, gemalte Schatten (wie Aethervale)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.55
	env.ambient_light_color = Data.hexcol(M.hemi[0]).lerp(Data.hexcol(M.hemi[1]), 0.35)
	env.ambient_light_energy = 0.55 + M.hemi[2] * 0.45 + (0.35 if el < 0.25 else 0.0) + (0.35 if el < 0.06 else 0.0)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = M.exp * 0.9
	env.fog_enabled = true
	env.fog_light_color = hor.lerp(top, 0.15)
	env.fog_density = M.fog[1] * M.fog[1] * 700.0
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.45
	env.fog_sun_scatter = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.15
	if hi:
		env.glow_enabled = true
		env.glow_intensity = 0.55
		env.glow_strength = 1.1
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 1.1
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		# PC-Grafik: Umgebungsverdeckung (Kontaktschatten in Ecken, unter Kisten, an Wandfüßen)
		env.ssao_enabled = true
		env.ssao_radius = 16.0
		env.ssao_intensity = 2.4
		env.ssao_power = 1.6
		env.ssao_detail = 0.6
		env.ssao_horizon = 0.06
		env.ssao_sharpness = 0.98
		env.ssao_light_affect = 0.25
		# Indirektes Licht: Farben strahlen auf benachbarte Flächen ab (warmes Licht von Mauern, Gras färbt Boden)
		env.ssil_enabled = ultra
		env.ssil_radius = 16.0
		env.ssil_intensity = 0.9
		env.ssil_sharpness = 0.98
		env.ssil_normal_rejection = 1.0
		# Volumetrischer Nebel: Sonnenstrahlen zwischen Ruinen, Lichtkegel der Suchscheinwerfer
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = minf(0.00028, env.fog_density * 0.4)
		env.volumetric_fog_albedo = fogc.lerp(Color.WHITE, 0.25)
		env.volumetric_fog_length = 1024.0
		env.volumetric_fog_detail_spread = 2.2
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_ambient_inject = 0.35
		env.volumetric_fog_sky_affect = 0.0
		env.volumetric_fog_temporal_reprojection_enabled = true
		env.fog_density *= 0.8
		RenderingServer.environment_set_volumetric_fog_volume_size(192, 128)
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, true, 0.5, 2, 50, 300)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH, true, 0.5, 4, 50, 300)
		env.set("glow_levels/1", 0.0)
		env.set("glow_levels/2", 0.6)
		env.set("glow_levels/3", 1.0)
		env.set("glow_levels/4", 0.8)
		env.set("glow_levels/5", 0.4)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Data.hexcol(M.sun.col)
	sun.light_energy = M.sun.i * 0.52
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = not lo
	sun.directional_shadow_max_distance = [300.0, 450.0, 1000.0, 1600.0][ql]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if hi else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_split_1 = 0.06
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = hi
	sun.shadow_blur = 1.2 if hi else 1.5
	sun.light_volumetric_fog_energy = 1.4
	add_child(sun)
	sun.look_at_from_position(SUN * 1000.0, Vector3.ZERO, Vector3.UP)
	RenderingServer.directional_shadow_atlas_set_size(8192 if hi else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][ql])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][ql])
	# Ultra: feinere Umgebungsverdeckung, indirektes Licht und Nebel; sonst Standard
	if ultra:
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, false, 0.5, 2, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH, false, 0.5, 4, 50.0, 300.0)
		RenderingServer.environment_set_volumetric_fog_volume_size(128, 128)
	else:
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 50.0, 300.0)
		RenderingServer.environment_set_volumetric_fog_volume_size(64, 64)
	# Kantenglättung und Detailstufe: am PC volle Qualität
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][ql]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if hi else (Viewport.SCREEN_SPACE_AA_FXAA if lo else Viewport.SCREEN_SPACE_AA_DISABLED)
	vp.mesh_lod_threshold = [2.0, 1.0, 0.4, 0.15][ql]
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][ql]
	vp.positional_shadow_atlas_size = [1024, 2048, 4096, 8192][ql]
	var pl_layer := CanvasLayer.new()
	pl_layer.layer = 1
	add_child(pl_layer)
	post = ColorRect.new()
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.material = ShaderMaterial.new()
	post.material.shader = load("res://shaders/vignette.gdshader")
	post.material.set_shader_parameter("warmth", {3: 0.5, 5: -0.35, 4: -0.15, 1: 0.15}.get(map_i, 0.0))
	pl_layer.add_child(post)
	_outline = ShaderMaterial.new()
	_outline.shader = load("res://shaders/outline.gdshader")
	cam = Camera3D.new()
	cam.near = 3
	cam.far = 9000
	cam.fov = 62
	if hi:
		# leichte Tiefenunschärfe in der Ferne: Berge und Horizont wirken weiter weg
		var ca := CameraAttributesPractical.new()
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = 1500.0
		ca.dof_blur_far_transition = 1400.0
		ca.dof_blur_amount = 0.05
		cam.attributes = ca
	add_child(cam)
	cam.current = true
	# Gelände (Terrain3D) mit Bergkranz um das Gebiet
	_build_terrain()
	# Zaun folgt dem Gelände
	var posts := []
	var rails := []
	var dd := 0.0
	while dd < W:
		for q in [[dd, 0.0, 0.0], [dd, W, 0.0], [0.0, dd, PI / 2], [W, dd, PI / 2]]:
			posts.append({"x": q[0], "z": q[1], "y": 20.0})
			var mx: float = q[0] + (30.0 if q[2] == 0.0 else 0.0)
			var mz: float = q[1] + (30.0 if q[2] != 0.0 else 0.0)
			for y in [16.0, 34.0]:
				rails.append({"x": mx, "z": mz, "y": y, "ry": q[2]})
		dd += 60
	inst(bx(3, 40, 3), mat(0x6d5a44, 0.7, 0.4), posts, true)
	inst(bx(61, 2, 2), mat(0x7a6650, 0.7, 0.4), rails, true)
	# Ruinen und Wracks
	var bld := {}
	var rust := mat(0x9a5a32, 0.7, 0.3)
	var dark := mat(0x3a3631, 0.8, 0.4)
	var car_cols := [0x6f8a8c, 0xa4553a, 0xc9b48a, 0x59614e, 0x8c3f2f]
	if not station.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = station.mesh
		mi.material_override = _prop_mat()
		mi.position = Vector3(station.x, gh(station.x, station.z) - 2.0, station.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
	for hb in hbld:
		var w: Wall = hb[0]
		var gy := minf(minf(gh(w.x, w.y), gh(w.x + w.w, w.y)), minf(gh(w.x, w.y + w.h), minf(gh(w.x + w.w, w.y + w.h), gh(w.x + w.w / 2, w.y + w.h / 2))))
		var gn0 := _gnode(gy)
		_ruin_block(w, gn0, bld, hb[1], hb[2])
		if Ruins.real:
			_innen_boden(w, float(hb[4]), gn0, hb[3] == "bunker", bld)
	_furniture()
	for w in walls:
		if w.part:
			continue
		var cxw := w.x + w.w / 2
		var czw := w.y + w.h / 2
		var gy := minf(minf(gh(w.x, w.y), gh(w.x + w.w, w.y)), minf(gh(w.x, w.y + w.h), minf(gh(w.x + w.w, w.y + w.h), gh(cxw, czw))))
		var gn := _gnode(gy)
		if w.mast:
			var ms := mat(0x8a8f96, 0.4, 0.7)
			for q in [[-16, -16], [16, -16], [-16, 16], [16, 16]]:
				var l := addm(bx(4, 500, 4), ms, cxw + q[0] * 0.55, 250, czw + q[1] * 0.55, gn)
				l.rotation = Vector3(q[1] * 0.0012, 0, -q[0] * 0.0012)
			var yy := 30.0
			while yy < 500:
				addm(bx(30 - yy * 0.03, 3, 30 - yy * 0.03), ms, cxw, yy, czw, gn, false)
				yy += 45
			addm(bx(46, 20, 46), dark, cxw, 10, czw, gn)
			for y in [380.0, 440.0]:
				addm(cy(14, 14, 10, 16), mat(0xe8e4dc), cxw + 12, y, czw, gn)
			mast_l = glow(0xff2a1a, 3.0)
			addm(sph(6, 12, 8), mast_l, cxw, 508, czw, gn, false)
			continue
		if w.wagon:
			var mi := MeshInstance3D.new()
			mi.mesh = Props.wagon()
			mi.material_override = _prop_mat()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(mi)
			if w.tip != 0:
				mi.position = Vector3(cxw, gh(cxw, czw) + 33, w.y + 2 if w.tip > 0 else w.y + w.h - 2)
				mi.rotation = Vector3(PI / 2 * w.tip, rnd(-0.03, 0.03), 0)
			else:
				mi.position = Vector3(cxw, gh(cxw, czw) + 3, czw)
				mi.rotation.y = 0.0 if w.w > w.h else PI / 2
			continue
		if w.car:
			var res := Props.car()
			var mi := MeshInstance3D.new()
			mi.mesh = res[0]
			mi.material_override = _prop_mat()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if hi else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(mi)
			mi.position = Vector3(cxw, gh(cxw, czw) - float(res[3]), czw)
			var yaw := (0.0 if w.w > w.h else PI / 2) + rnd(-0.07, 0.07) + (PI if randf() < 0.5 else 0.0)
			mi.basis = Basis(Vector3.UP, yaw) * Basis.from_euler(Vector3(float(res[1]) + rnd(-0.02, 0.02), 0, float(res[2])))
			# Glassplitter und Schutt daneben
			for k in ri(1, 3):
				bld.get_or_add("r", []).append({"x": cxw + rnd(-60, 60), "z": czw + rnd(-35, 35), "y": 0.0, "s": rnd(0.25, 0.5), "sy": rnd(0.1, 0.2), "ry": rnd(0, 3), "c": pick([0x3a3836, 0x5e5850])})
			continue
		var h := w.hgt
		_ruin_block(w, gn, bld)
		if M.get("chim", false) and randf() < 0.55:
			var r := rnd(9, 15)
			var ch := rnd(120, 230)
			var x := w.x + rnd(r + 5, w.w - r - 5)
			var z := w.y + rnd(r + 5, w.h - r - 5)
			addm(cy(r * 0.85, r, h + ch, 16), mat(0x8a5a42, 0.9), x, (h + ch) / 2, z, gn)
			for k in [0.82, 0.92]:
				addm(cy(r * 0.88, r * 0.88, 8, 16), mat(0xe8e4dc if k > 0.9 else 0xb8352a), x, h + ch * k, z, gn, false)
	_ruin_emit(bld)
	if M.get("rails", false):
		var rm := mat(0x5a5550, 0.4, 0.7)
		var sl := []
		for z in RAILS:
			var segs := []
			for o in [-20.0, 20.0]:
				var sx := 22.0
				while sx < W:
					segs.append({"x": sx, "z": z + o, "y": 3.2})
					sx += 44
			inst(bx(44.5, 3.4, 2.2), rm, segs, false)
			var x := 10.0
			while x < W:
				sl.append({"x": x, "z": z + rnd(-1.5, 1.5), "y": 0.8, "ry": rnd(-0.04, 0.04), "c": pick([0x4a3a2c, 0x54443a, 0x3f342a])})
				x += 22
		inst(bx(7, 2.4, 70), mat(0xffffff), sl, false)
	# Pflanzen, Felsen, Fässer – je nach Klima
	var biome: String = M.get("biome", "temperate")
	var hiN: float = [0.3, 0.5, 1.6, 2.2][ql]
	var pm := _prop_mat()
	var gm2 := toon(Color.WHITE, 0.25, 0.0, true)
	var grs := [Props.grass(0.3), Props.grass(1.7), Props.grass(4.1)]
	var ng := int(1500 * hiN * M.veg * _af(2.6) * ([2.0, 2.5, 4.0, 4.0][ql] if Gfx.foto else 1.0))
	var gl: Array = free_spots(ng, 5).map(func(q): return {"x": q.x, "z": q.z, "y": -0.5, "s": rnd(0.7, 1.4) * (1.5 if biome == "jungle" else 1.0), "ry": rnd(0, 6.28), "c": pick(M.grass)})
	if Gfx.foto:
		# echte Grasbüschel (Foto-Karten); Farbe je Klima nur leicht abgewandelt
		var gt: Array = PFL_TINT.get(biome, PFL_TINT.temperate)
		for q in gl:
			q.c = gt[randi() % gt.size()]
			q.y = -1.0
		_inst_var(_gras_karten(), _pfl_mat(true), gl, false)
	else:
		_inst_var(grs, gm2, gl, false)
	var bush_cols: Array = {"desert": [0x8a7a4a, 0x7a6a40, 0x9a8a5a], "snow": [0xc8ccc8, 0xb4bab4, 0x9aa49a], "jungle": [0x3a6a2a, 0x2f5a24, 0x467a30, 0x2a4a20]}.get(biome, [0x56652f, 0x66733a, 0x4c5a2b, 0x5e6a34])
	_rs(3)
	var nb := int((90 * M.veg + 30) * _af(2.6) * (0.4 if biome == "desert" else 1.0))
	var bl := free_spots(nb, 26).map(func(q):
		var sc := rnd(1.1, 1.9) * (0.7 if biome == "desert" else 1.0)
		return {"x": q.x, "z": q.z, "y": -1.0, "s": sc, "sy": sc * rnd(0.8, 1.05) * (0.6 if biome == "desert" else 1.0), "ry": rnd(0, 6.28), "c": pick(bush_cols)})
	for q in bl:
		bushes.append({"x": q.x, "y": q.z, "r": 13 * q.s})
		# Busch ist fest; versteckt ist man, wenn man sich direkt daran duckt
		_prop_wall(q.x, q.z, 8.5 * q.s, 8.5 * q.s, 18.0 * q.sy, 0.0, true)
	if Gfx.foto:
		var bt: Array = PFL_TINT.get(biome, PFL_TINT.temperate)
		for q in bl:
			q.c = bt[randi() % bt.size()]
		_inst_var(_farne(), _pfl_mat(false), bl, true)
	else:
		_inst_var([Props.bush(0.0), Props.bush(2.2), Props.bush(4.4)], pm, bl, true)
	if biome == "jungle":
		var gm3 := toon(Color.WHITE, 0.3, 0.0, true)
		_inst_var([Props.fern(0.0), Props.fern(1.3)], gm3, free_spots(int(700 * hiN * _af(2.6)), 10).map(func(q): return {"x": q.x, "z": q.z, "y": 0.0, "s": rnd(0.9, 1.8), "ry": rnd(0, 6.28), "c": pick([0xffffff, 0xd8e8c8, 0xc0d8b0])}), false)
	_rs(4)
	_trees(free_spots(int(M.trees * _af(2.0)), 48), true)
	_rs(5)
	var rocks := [Props.rock(1.0), Props.rock(7.3), Props.rock(13.9)]
	var rock_cols: Array = {"desert": [0xb89a72, 0xa88a62, 0xc8aa80, 0x9a7e5c], "snow": [0x8a8e96, 0x9aa0a8, 0xe0e4ea], "jungle": [0x5a6450, 0x6a7060, 0x4a5444]}.get(biome, [0x8a8578, 0x9b9484, 0x777168, 0x86806f])
	var rl := []
	for q in free_spots(int(M.rocks * _af(2.0)), 14):
		var s := rnd(0.5, 1.8)
		rl.append({"x": q.x, "z": q.z, "y": -s * 2.5, "s": s, "sy": s * rnd(0.6, 1.0), "ry": rnd(0, 6.28), "rx": rnd(-0.2, 0.2), "c": pick(rock_cols)})
		for k in ri(0, 3):
			var ss := s * rnd(0.2, 0.4)
			rl.append({"x": q.x + rnd(-24, 24) * s, "z": q.z + rnd(-24, 24) * s, "y": -ss * 2.0, "s": ss, "ry": rnd(0, 6.28), "c": pick(rock_cols)})
	_inst_var(rocks, _fels_mat() if Gfx.foto else pm, rl, true)
	rock_list = rl
	# Felsen sind fest: man läuft nicht mehr hindurch (kleine Steine bleiben überschreitbar)
	for q in rl:
		if q.s >= 0.55:
			var rr: float = 10.5 * q.s
			_prop_wall(q.x, q.z, rr * 0.8, rr * 0.8, 8.4 * q.get("sy", q.s) - 2.5 * q.s + 2.0)
	# Panzersperren in Wüste und Schnee
	_rs(6)
	if biome == "desert" or biome == "snow":
		var hh := []
		for q in free_spots(int(18 * _af(2.0)), 30):
			for k in ri(1, 4):
				hh.append({"x": q.x + k * rnd(40, 60), "z": q.z + rnd(-10, 10), "y": -2.0, "ry": rnd(0, 6.28), "c": 0xffffff})
		inst(Props.hedgehog(), pm, hh, true)
		for q in hh:
			_prop_wall(q.x, q.z, 14.0, 14.0, 34.0)
	_weather(biome)
	# Fässer: einzeln oder in Gruppen, manche umgefallen
	_rs(7)
	var bm := Props.barrel()
	var stand := []
	var lie := []
	var bcol := [0x7a3a24, 0x3d5a66, 0x5a5a38, 0x8a6a2a, 0x4a4a46, 0x6a2e22]
	for q in free_spots(int(M.barrels * _af(2.0)), 12):
		var col: int = pick(bcol)
		var n := ri(1, 3)
		for k in n:
			var bx2: float = q.x + (0.0 if k == 0 else rnd(-20, 20))
			var bz2: float = q.z + (0.0 if k == 0 else rnd(-20, 20))
			var c2: int = col if randf() < 0.7 else pick(bcol)
			if randf() < 0.25:
				lie.append({"x": bx2, "z": bz2, "y": 8.0, "rz": PI / 2, "ry": rnd(0, 6.28), "c": c2})
			else:
				stand.append({"x": bx2, "z": bz2, "y": 0.0, "ry": rnd(0, 6.28), "rx": rnd(-0.04, 0.04), "c": c2})
	var bmat := _prop_mat().duplicate()
	bmat.set_shader_parameter("metal_sheen", 0.3)
	bmat.set_shader_parameter("grime_h", 40.0)
	inst(bm, bmat, stand, true)
	# Fässer sind fest: stehend rund (Radius 8), liegend 24 lang
	for q in stand:
		_prop_wall(q.x, q.z, 7.5, 7.5, 24.0)
	for q in lie:
		var ca := absf(cos(q.ry))
		var sa := absf(sin(q.ry))
		_prop_wall(q.x, q.z, 12.0 * ca + 7.5 * sa, 12.0 * sa + 7.5 * ca, 16.0)
	if lie.size() > 0:
		# liegend: Achse waagerecht, Basis entlang -x verschoben
		inst(bm, bmat, lie.map(func(q): return {"x": q.x - 12.0 * cos(q.ry), "z": q.z + 12.0 * sin(q.ry), "y": 8.0, "rz": PI / 2, "ry": q.ry, "c": q.c}), true)
	# Bäume und Felsen auf den Hügeln rund um das Gebiet
	if terrain:
		var ot := []
		var orc := []
		var n_out: int = [60, 110, 420, 640][ql]
		for i in n_out * 4:
			if ot.size() >= n_out:
				break
			var x := rnd(-1500, W + 1500)
			var z := rnd(-1500, W + 1500)
			var d := _out(x, z)
			if d < 90 or d > 1400:
				continue
			if randf() < 0.3:
				orc.append({"x": x, "z": z, "y": -4.0, "s": rnd(1.2, 3.5), "sy": rnd(0.5, 1.0), "ry": rnd(0, 3), "c": pick([0x8a8578, 0x9b9484, 0x777168])})
			else:
				ot.append({"x": x, "z": z})
		_trees(ot, hi)
		_inst_var(rocks, pm, orc, hi)
	# Kisten
	G.lid = bx(32, 4, 24)
	G.cb = bx(30, 18, 22)
	G.cs = bx(30.8, 1.4, 22.8)
	G.cN = mat(0x5e6b3a, 0.6, 0.35)
	G.cR = mat(0x3d5f78, 0.5, 0.45)
	G.sN = mat(0xe0b12b, 0.5)
	G.sR = glow(0x5ff4e0, 1.4)
	G.sOff = mat(0x4a4640)
	G.sack = mat(0x7a6448, 1.0)
	for c in crates:
		_crate_mesh(c)
	# Ausgänge
	var metal := mat(0x77736b, 0.45, 0.6)
	for L in lifts:
		var gn := _gnode(minf(gh(L.x, L.y), gh(L.x + 50, L.y + 50)) - 2)
		L.mat = StandardMaterial3D.new()
		L.mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		L.mat.albedo_color = Data.hexcol(0x6b655a)
		var ring := addm(tor(50.0 if L.t == "luke" else 84.0, 3, 56, 4), L.mat, L.x, 1.6, L.y, gn, false)
		ring.scale = Vector3(1, 0.2, 1)
		L.bm = StandardMaterial3D.new()
		L.bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		L.bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		L.bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		L.bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		L.bm.disable_fog = true
		L.bm.no_depth_test = false
		L.bm.albedo_color = Color(Data.hexcol(0x6b655a), 0.18)
		addm(cy(4, 30, 900, 16, false), L.bm, L.x, 450, L.y, gn, false)
		L.bc = glow(0x6b655a, 2.0)
		_lift_mesh(L, gn, metal, dark)
	# Generator
	gm = glow(0x2a2a2a, 1.0)
	var gg := _gnode(gh(gen.x, gen.y) - 2)
	var gb := mat(0x8b8f87, 0.5, 0.5)
	addm(bx(52, 40, 40), gb, gen.x, 20, gen.y, gg)
	addm(bx(20, 12, 2), gm, gen.x, 26, gen.y + 21, gg, false)
	addm(cy(4, 4, 60, 8), dark, gen.x + 18, 60, gen.y - 12, gg)
	addm(bx(54, 4, 42), mat(0xc8a032), gen.x, 4, gen.y, gg)
	_build_player()
	# Kugeln und Funken
	_bm_tr = bx(1.6, 1.6, 26)
	_m_tr = glow(0xffd98a, 2.5)
	# Gegner: Leuchtspur einer Gewehrkugel (warm, dünn, lang)
	_bm_eb = bx(1.2, 1.2, 38)
	_m_eb = glow(0xffa64a, 2.4)
	_bm_sp = bx(2.4, 2.4, 2.4)
	lpx = p.x
	lpy = p.y

func _label(txt: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font = UI.f_chakra
	l.font_size = 64 if txt.length() == 1 else 40
	l.pixel_size = 0.55
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color("#f4ecdc")
	l.outline_modulate = Color("#14110ecc")
	l.outline_size = 24
	l.position = pos
	l.fixed_size = false
	world.add_child(l)

func _build_player() -> void:
	pm = Node3D.new()
	world.add_child(pm)
	G.gun = fig(0x262626, 0.8)
	G.wood = fig(0x7a4a2a)
	prun = Runner.new()
	pm.add_child(prun)
	dress(prun, Data.outfit_id(), co.col_i(p.slot) if co else 0x733826, co.col_i(p.slot) if co else 0xa8352a)
	gun_node = Node3D.new()
	prun.hand_pt.add_child(gun_node)
	mf = addm(sph(2.6, 8, 6), _m_tr if _m_tr else glow(0xffd98a, 2.5), 0, 0, 0, prun.hand_pt, false)
	mf.visible = false
	pl = OmniLight3D.new()
	pl.light_color = Data.hexcol(0xffc070)
	pl.omni_range = 180
	pl.light_energy = 0
	prun.hand_pt.add_child(pl)
	_build_gun()

## Ausrüstung der Läufer: Helm mit Lampen, Rucksack mit Schlafrolle, Halstuch, Weste
## Spielfigur im Outfit (Data.OUTFITS); Schlafrolle und Halstuch in der Spielerfarbe
func dress(r: Runner, outfit, roll_c: int, scarf_c: int) -> void:
	var c: Array = Data.OUTFITS[Data.outfit_idx(outfit)].c
	r.setup(false, {"jacket": Data.hexcol(c[0]), "pants": Data.hexcol(c[1]), "boots": Data.hexcol(c[2]), "gloves": Data.hexcol(c[3])})
	_gear(r, c[4], c[5], roll_c, scarf_c, true, c[6], c[7])

func _gear(r: Runner, helm_c: int, pack_c: int, roll_c: int, scarf_c: int, lamps: bool, vest_c := 0x55603f, lamp_c := 0xffb84a) -> void:
	if figur_foto:
		_gear_real(r, helm_c, pack_c, roll_c, scarf_c, lamps, vest_c, lamp_c)
		return
	var helm := fig(helm_c, 0.4)
	var strap := fig(0x2b2620)
	var buckle := fig(0x9a8f78, 0.6)
	var pack := fig(pack_c)
	var pack_d := fig(Data.hexcol(pack_c).darkened(0.25).to_rgba32() >> 8)
	# Helm: Schale, Krempe, Kinnriemen, Brille oder Stirnlampen
	addm(sph(3.95, 20, 10, true), helm, 0.15, 2.75, 0, r.head_pt).scale = Vector3(1.04, 0.82, 1.0)
	var brim := addm(tor(3.95, 0.42, 26, 6), fig(0x3a352e), 0.2, 3.0, 0, r.head_pt)
	brim.scale = Vector3(1.08, 1, 1)
	addm(bx(0.5, 4.2, 0.5), strap, 0.4, 0.8, -3.35, r.head_pt).rotation.x = 0.12
	addm(bx(0.5, 4.2, 0.5), strap, 0.4, 0.8, 3.35, r.head_pt).rotation.x = -0.12
	var band := addm(tor(3.9, 0.38, 26, 4), strap, 0.1, 3.85, 0, r.head_pt)
	band.rotation.z = -0.12
	if lamps:
		for z in [-1.4, 1.4]:
			addm(cy(1.05, 1.05, 1.2, 12), fig(0x2e2a25), 3.4, 4.5, z, r.head_pt).rotation.z = PI / 2
			addm(cy(0.8, 0.8, 0.3, 12), glow(lamp_c, 2.2), 4.05, 4.5, z, r.head_pt, false).rotation.z = PI / 2
	else:
		for z in [-1.3, 1.3]:
			addm(cy(1.1, 1.1, 1.0, 12), fig(0x2a2f33, 0.8), 3.3, 4.6, z, r.head_pt, false).rotation.z = PI / 2
	# Rucksack: Hauptfach mit Deckel, Seitentaschen, Schlafrolle, Riemen
	var mainb := addm(bx(6.2, 11.5, 8.8), pack, -6.2, 0.4, 0, r.back_pt)
	mainb.rotation.z = 0.05
	var lid := addm(flat(sph(4.6, 10, 4, true)), pack_d, -6.4, 6.0, 0, r.back_pt)
	lid.scale = Vector3(0.75, 0.42, 1.0)
	addm(bx(1.0, 6.5, 6.6), pack_d, -9.6, -0.8, 0, r.back_pt)
	addm(bx(0.5, 1.4, 1.4), buckle, -10.1, 1.2, 0, r.back_pt)
	for z in [-5.0, 5.0]:
		var sp := addm(cy(1.9, 1.9, 7.5, 12), pack_d, -6.0, -1.2, z, r.back_pt)
		sp.scale = Vector3(1, 1, 0.75)
		addm(bx(0.4, 1.6, 2.2), strap, -6.0, 1.6, z * 1.06, r.back_pt)
	addm(cy(2.5, 2.5, 11.5, 14), fig(roll_c), -6.4, 8.1, 0, r.back_pt).rotation.x = PI / 2
	for z in [-3.0, 3.0]:
		addm(tor(2.65, 0.3, 14, 4), strap, -6.4, 8.1, z, r.back_pt).rotation.x = PI / 2
	# Schulterriemen bis vorn auf die Brust
	var vest := fig(vest_c if lamps else pack_c)
	for z in [-2.5, 2.5]:
		_seg(Vector3(-3.3, 4.6, z), Vector3(1.0, 5.6, z), 0.9, strap, r.back_pt)
		_seg(Vector3(1.0, 5.6, z), Vector3(3.4, -1.0, z * 0.95), 0.9, strap, r.back_pt)
		addm(bx(1.0, 5.2, 3.6), vest, 3.5, -2.2, z, r.back_pt)
		addm(bx(0.6, 1.6, 2.6), fig(0x3d4430), 4.1, -1.2, z, r.back_pt)
	addm(bx(0.6, 0.7, 5.4), strap, 3.9, 1.0, 0, r.back_pt)
	# Halstuch
	addm(tor(2.4, 1.1, 18, 8), fig(scarf_c), 0.3, 0.6, 0, r.neck_pt)
	# Gürtel mit Taschen und Holster
	if r.hip_pt:
		var belt := addm(tor(4.5, 0.55, 24, 4), strap, 0, 1.4, 0, r.hip_pt)
		belt.scale = Vector3(0.95, 1, 1.12)
		addm(bx(0.6, 1.3, 1.6), buckle, 4.4, 1.4, 0, r.hip_pt)
		for z in [-2.6, 2.6]:
			addm(bx(1.6, 2.4, 2.0), pack_d, 3.6, 0.6, z, r.hip_pt)
		addm(bx(2.2, 3.4, 1.4), strap, 0.6, -1.0, 5.2, r.hip_pt)
		addm(bx(2.6, 2.6, 1.8), pack, -3.8, 0.6, -3.6, r.hip_pt)

## Ausrüstung im Foto-Look: Stahlhelm mit Stoffbezug, Schutzbrille und Tuch vor dem Gesicht,
## Plattenträger mit Magazintaschen, runder Rucksack, Knieschoner und Beintasche.
## Halstuch/Gesichtstuch und Schlafrolle bleiben in der Spielerfarbe (Koop: Mitspieler erkennen).
func _gear_real(r: Runner, helm_c: int, pack_c: int, roll_c: int, scarf_c: int, lamps: bool, vest_c: int, lamp_c: int) -> void:
	var hc := Data.hexcol(helm_c)
	var helm := fig(Color(hc.r * 0.62 + 0.05, hc.g * 0.62 + 0.06, hc.b * 0.55 + 0.03).to_rgba32() >> 8)
	var rim := fig(Data.hexcol(helm_c).darkened(0.55).to_rgba32() >> 8, 0.5)
	var strap := fig(0x2b2620)
	var webbing := fig(0x3a3a30)
	var buckle := fig(0x6a6458, 0.6)
	var pack := fig(pack_c)
	var pack_d := fig(Data.hexcol(pack_c).darkened(0.25).to_rgba32() >> 8)
	var vest := fig(vest_c if lamps else pack_c)
	var vest_d := fig(Data.hexcol(vest_c if lamps else pack_c).darkened(0.2).to_rgba32() >> 8)
	var scarf := fig(scarf_c)
	var sc := Data.hexcol(scarf_c)
	var tuch := fig(sc.lerp(Color(sc.get_luminance(), sc.get_luminance(), sc.get_luminance()), 0.45).darkened(0.4).to_rgba32() >> 8)
	# Helm: flache Stahlschale mit Stoffbezug, Rand, Gummiband, Kinnriemen
	var shell := addm(sph(3.95, 22, 10, true), helm, 0.45, 3.45, 0, r.head_pt)
	shell.scale = Vector3(1.08, 0.74, 1.0)
	addm(tor(4.2, 0.28, 28, 6), rim, 0.45, 3.47, 0, r.head_pt).scale = Vector3(1.06, 1, 0.98)
	var band := addm(tor(3.85, 0.24, 28, 4), strap, 0.45, 4.25, 0, r.head_pt)
	band.scale = Vector3(1.06, 1, 0.98)
	for z in [-3.3, 3.3]:
		_seg(Vector3(0.7, 3.5, z), Vector3(1.6, 0.0, z * 0.7), 0.3, strap, r.head_pt)
	# Schutzbrille: Rahmen, dunkle Gläser, Band um den Helm
	for z in [-0.88, 0.88]:
		var fr := addm(cy(0.78, 0.86, 0.8, 14), strap, 2.95, 2.85, z, r.head_pt)
		fr.rotation.z = PI / 2
		var gl := addm(cy(0.66, 0.66, 0.16, 14), mat(0x1c2226, 0.12, 0.7), 3.38, 2.85, z, r.head_pt, false)
		gl.rotation.z = PI / 2
	addm(bx(0.4, 0.4, 0.5), strap, 3.05, 2.9, 0, r.head_pt)
	var gband := addm(tor(3.0, 0.2, 24, 4), strap, 0.5, 2.95, 0, r.head_pt)
	gband.scale = Vector3(1.0, 1, 0.92)
	if lamps:
		# Lampe seitlich am Helm
		var lp := addm(cy(0.65, 0.65, 1.4, 12), fig(0x2e2a25, 0.6), 1.6, 4.4, -3.9, r.head_pt)
		lp.rotation.z = PI / 2
		addm(cy(0.52, 0.52, 0.2, 12), glow(lamp_c, 2.0), 2.35, 4.4, -3.9, r.head_pt, false).rotation.z = PI / 2
	# Tuch vor Mund und Nase, dazu Halstuch
	var mask := addm(cy(2.95, 3.2, 3.2, 20), tuch, 0.75, 0.65, 0, r.head_pt)
	mask.scale = Vector3(1.0, 1, 0.86)
	addm(tor(2.6, 1.15, 18, 8), scarf, 0.4, 0.4, 0, r.neck_pt)
	# Plattenträger: Brust- und Rückenplatte, Bauchgurt, Schulterstücke, Magazintaschen, Funktasche
	addm(rbx(1.8, 8.6, 9.2, 0.28), vest, 3.75, -1.4, 0, r.back_pt).rotation.z = -0.06
	addm(rbx(1.8, 8.6, 8.8, 0.28), vest, -3.95, -1.0, 0, r.back_pt).rotation.z = 0.05
	var cb := addm(cy(1, 1, 4.6, 20), vest_d, -0.1, -4.2, 0, r.back_pt)
	cb.scale = Vector3(4.25, 1, 5.35)
	for z in [-2.6, 2.6]:
		_seg(Vector3(3.6, 2.9, z), Vector3(0.0, 4.9, z * 1.05), 1.1, vest, r.back_pt)
		_seg(Vector3(0.0, 4.9, z * 1.05), Vector3(-3.8, 3.3, z), 1.1, vest, r.back_pt)
	for z in [-2.6, 0.0, 2.6]:
		addm(rbx(1.6, 3.4, 2.3, 0.35), vest_d, 4.95, -3.4, z, r.back_pt)
		addm(rbx(0.5, 0.9, 1.6), strap, 5.75, -2.0, z, r.back_pt)
	addm(rbx(1.3, 2.6, 2.0, 0.35), webbing, 4.7, 1.4, 2.6, r.back_pt)
	addm(cy(0.18, 0.18, 3.2, 6), strap, 4.9, 3.6, 2.9, r.back_pt)
	# Rucksack hinter der Rückenplatte: Hauptfach, Deckel, Seitentaschen, Schlafrolle, Riemen
	var mainb := addm(rbx(6.0, 11.0, 8.6, 0.32), pack, -8.3, 0.6, 0, r.back_pt)
	mainb.rotation.z = 0.05
	addm(rbx(2.4, 1.6, 8.0, 0.4), pack_d, -8.4, 6.3, 0, r.back_pt)
	addm(rbx(1.4, 6.0, 6.2, 0.35), pack_d, -11.6, -0.6, 0, r.back_pt)
	addm(rbx(0.4, 1.4, 1.2), buckle, -12.3, 1.2, 0, r.back_pt)
	for z in [-5.0, 5.0]:
		addm(rbx(4.2, 6.8, 2.6, 0.4), pack_d, -8.2, -1.2, z, r.back_pt)
		addm(rbx(0.4, 1.6, 0.6), strap, -6.4, 1.6, z * 1.08, r.back_pt)
	addm(cy(2.4, 2.4, 11.0, 16), fig(roll_c), -8.5, 8.0, 0, r.back_pt).rotation.x = PI / 2
	for z in [-3.0, 3.0]:
		addm(tor(2.55, 0.28, 16, 4), strap, -8.5, 8.0, z, r.back_pt).rotation.x = PI / 2
	# Gürtel mit Taschen, Holster und Beintasche; Knieschoner
	if r.hip_pt:
		var belt := addm(tor(4.6, 0.6, 26, 4), webbing, 0, 1.4, 0, r.hip_pt)
		belt.scale = Vector3(0.96, 1, 1.12)
		addm(rbx(0.6, 1.4, 1.8), buckle, 4.5, 1.4, 0, r.hip_pt)
		for z in [-2.8, 2.8]:
			addm(rbx(1.6, 2.6, 2.2, 0.35), pack_d, 3.9, 0.4, z, r.hip_pt)
		addm(rbx(2.6, 3.0, 2.0, 0.35), pack, -3.6, 0.4, -4.0, r.hip_pt)
		addm(rbx(2.4, 2.8, 1.6, 0.35), pack_d, -3.6, 0.4, 4.0, r.hip_pt)
	if r.thigh_pts.size() == 2:
		var tp := addm(rbx(2.6, 3.6, 1.5, 0.35), pack_d, 0.4, -5.5, 4.0, r.thigh_pts[1])
		tp.rotation.x = 0.06
		addm(bx(0.4, 0.5, 5.0), webbing, 0.4, -4.0, 2.4, r.thigh_pts[1])
	for kp in r.knee_pts:
		addm(rbx(1.3, 3.0, 2.9, 0.35), fig(0x2d2b27), 2.1, 0.2, 0, kp)

func _build_gun() -> void:
	var w := cur_w()
	gun_mesh(gun_node, w)
	mf.position = gun_muzzle(w.id)
	pl.position = mf.position + Vector3(2, 0.4, 0)
	mf.scale = Vector3.ONE * (2.4 if w.id == "rl" else (1.8 if (w.pel > 1 or w.id == "sn") else 1.0))

## Echte 3D-Modelle der Waffen (nur im Foto-Look). Quelle und Lizenzen: Credits.
## Modelle: Lauf zeigt nach -z, Ursprung am Pistolengriff, Maße in Metern.
## o = Verschiebung in Spieleinheiten, mz = Mündung (ohne o). Griffpunkte stehen in Runner.GRIPS.
const WAFFEN_3D := {
	"ar": {"f": "res://assets/waffen/stahlgewitter.glb", "o": Vector3(0, 0, 0), "mz": Vector3(18.6, 1.7, 0)},
	"sg": {"f": "res://assets/waffen/brecher.glb", "o": Vector3(0, 0, 0), "mz": Vector3(18.7, 1.1, 0)},
	"sn": {"f": "res://assets/waffen/falke.glb", "o": Vector3(0, 0, 0), "mz": Vector3(22.2, 2.3, 0)},
	"rl": {"f": "res://assets/waffen/donner.glb", "o": Vector3(6, -1.3, 0), "mz": Vector3(11.2, 2.5, 0)},
}
static var _w3d := {}

func _waffe_3d(id: String) -> bool:
	return figur_foto and WAFFEN_3D.has(id)

## Mündung der Waffe in Spieleinheiten der Hand (für Mündungsfeuer und Licht)
func gun_muzzle(id: String) -> Vector3:
	if _waffe_3d(id):
		return WAFFEN_3D[id].mz + WAFFEN_3D[id].o
	return Vector3(Data.WP[id].mz, 0.6, 0)

func gun_mesh(gg: Node3D, w: Dictionary) -> void:
	for c in gg.get_children():
		c.queue_free()
	var rn = gg.get_parent().get_meta("runner", null) if gg.get_parent() else null
	if rn:
		rn.set_weapon(w.id)
	if _waffe_3d(w.id):
		var d: Dictionary = WAFFEN_3D[w.id]
		if not _w3d.has(w.id):
			_w3d[w.id] = load(d.f)
		var n: Node3D = _w3d[w.id].instantiate()
		n.transform = Transform3D(Basis(Vector3.UP, -PI / 2).scaled(Vector3.ONE * Runner.S), d.o)
		gg.add_child(n)
		return
	var g: Material = G.gun
	var wd: Material = G.wood
	var B := func(a: float, b: float, c: float, x: float, y: float, z: float, m = null) -> MeshInstance3D:
		return addm(bx(a, b, c), m if m else g, x, y, z, gg)
	var C := func(r: float, l: float, x: float, y: float, z: float, m = null) -> MeshInstance3D:
		var o := addm(cy(r, r, l, 10), m if m else g, x, y, z, gg)
		o.rotation.z = PI / 2
		return o
	match w.id:
		"rf":
			# einfaches Repetier-/Einzelschussgewehr: langer Lauf, Holzschaft, Kimme
			C.call(0.7, 20, 17, 0.8, 0); B.call(12, 3.0, 2.2, 3, 0, 0)
			B.call(18, 3.2, 2.6, -2, -1.0, 0, wd); B.call(10, 3.8, 2.4, -11, -1.8, 0, wd)
			B.call(2.0, 3.6, 1.8, 0, -3.2, 0); B.call(1.2, 1.6, 1.2, 25, 2.0, 0)
			C.call(0.5, 4, 4, 2.2, 1.8)
		"ar":
			B.call(14, 3.6, 2.6, 4, 0, 0); C.call(0.8, 10, 15.5, 0.6, 0)
			B.call(2.4, 6, 2, 4, -4, 0).rotation.z = -0.25
			B.call(2.2, 4, 2, -0.5, -3.4, 0); B.call(8, 3.4, 2.4, -6, -0.8, 0, wd); B.call(5, 1.6, 1.6, 5, 2.6, 0)
		"rl":
			# Raketenwerfer: dickes Rohr über der Schulter, Trichter hinten, Griff und Visier
			var olive := fig(0x4a4f3a, 0.85)
			C.call(2.3, 34, 3, 1.2, 0, olive); C.call(2.8, 3, 19.5, 1.2, 0, fig(0x2c2f26, 0.8)); C.call(3.0, 3, -14.5, 1.2, 0, fig(0x2c2f26, 0.8))
			B.call(2.2, 4.4, 2, 2, -3.6, 0); B.call(2.2, 4, 2, -4, -3.2, 0); B.call(3, 2.6, 1.2, 6, 4.2, -1.6)
			C.call(0.9, 6, 1, 1.2, 3.4, fig(0xc83a2a, 0.6))
		"sg":
			C.call(1.3, 20, 13, 0.8, 0); B.call(12, 3.6, 2.8, 1, -0.6, 0); B.call(7, 2.6, 3, 9, -1.6, 0, wd)
			B.call(9, 3.6, 2.6, -8, -1.2, 0, wd); B.call(2.2, 4, 2, -1, -3.6, 0)
		_:
			C.call(0.7, 22, 18, 1, 0); B.call(14, 3.4, 2.4, 2, 0, 0); C.call(1.6, 10, 4, 4.4, 0, fig(0x1d2a30, 0.9))
			B.call(10, 3.6, 2.4, -9, -0.8, 0, wd); B.call(2.2, 4, 2, -1, -3.4, 0)

func _crate_mesh(c: Crate) -> void:
	var g := Node3D.new()
	g.position = Vector3(c.x, gh(c.x, c.y) + c.h, c.y)
	g.rotation.y = rnd(0, 3)
	world.add_child(g)
	if c.sack:
		addm(sph(10, 12, 10), G.sack, 0, 8, 0, g).scale = Vector3(1.2, 0.85, 1)
		addm(cy(2.5, 4, 6, 8), G.sack, 0, 16, 0, g)
		c.st = addm(tor(3.6, 0.9, 12, 6), glow(0xf5c51a, 2.0), 0, 18, 0, g, false)
	else:
		if not G.has("crb"):
			G.crb = [Props.crate_body(false), Props.crate_body(true)]
			G.crl = [Props.crate_lid(false), Props.crate_lid(true)]
		var k := 1 if c.rare else 0
		addm(G.crb[k], _prop_mat(), 0, 0, 0, g)
		c.st = addm(G.cs, G.sR if c.rare else G.sN, 0, 12.2, 0, g, false)
		c.lid = addm(G.crl[k], _prop_mat(), 0, 20, 0, g)
	c.node = g

func _human_mesh(h: Ent) -> void:
	var g := Node3D.new()
	var cl := h.cl
	var r := Runner.new()
	g.add_child(r)
	var skin: Color = Data.hexcol(cl[3])
	r.setup(Data.FEM.has(h.n), {"jacket": Data.hexcol(cl[0]), "pants": Data.hexcol(cl[1]), "boots": Data.hexcol(0x2c2620),
		"gloves": Data.hexcol(0x2e2a25), "skin_tint": Color(skin.r / 0.776, skin.g / 0.612, skin.b / 0.49).clamp(Color(0.4, 0.4, 0.4), Color(1.25, 1.25, 1.25))})
	_gear(r, cl[2], cl[4], cl[4], cl[0], false)
	r.set_weapon("npc")
	if figur_foto:
		# andere Läufer tragen dieselben echten Waffenmodelle (Schrotflinte oder Gewehr)
		var gn := Node3D.new()
		r.hand_pt.add_child(gn)
		gun_mesh(gn, Data.WP["sg" if h.w == "sg" else "ar"])
	else:
		var gun := mat(0x262626, 0.4, 0.8, true)
		var gl := 24.0 if h.w == "sg" else (15.0 if h.w == "smg" else 21.0)
		addm(bx(gl, 3.4, 2.4), gun, gl / 2 - 6, 0, 0, r.hand_pt)
		addm(bx(2, 5, 2), gun, -1, -3, 0, r.hand_pt)
	h.run = r
	h.lab = Label3D.new()
	h.lab.font = UI.f_inter_b
	h.lab.font_size = 34
	h.lab.pixel_size = 0.4
	h.lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	h.lab.no_depth_test = true
	h.lab.outline_size = 14
	h.lab.outline_modulate = Color("#0d0c0acc")
	world.add_child(h.lab)
	world.add_child(g)
	h.node = g

## Quader zwischen zwei Punkten (für Beine, Streben, Rohre)
func _seg(a: Vector3, b: Vector3, th: float, m: Material, parent: Node3D, cast := true) -> MeshInstance3D:
	var mi := addm(bx(th, a.distance_to(b), th), m, 0, 0, 0, parent, cast)
	var d := (b - a).normalized()
	var ax := Vector3.UP.cross(d)
	var bas := Basis.IDENTITY
	if ax.length() > 0.0001:
		bas = Basis(ax.normalized(), Vector3.UP.angle_to(d))
	elif d.y < 0:
		bas = Basis(Vector3.RIGHT, PI)
	mi.transform = Transform3D(bas, (a + b) / 2)
	return mi

## Ernter-Drohne: kompakter Panzerrumpf, vier ummantelte Rotoren, großes Sensorauge,
## Waffenträger unten, gelber Energiekanister oben. Etwa 1,7 m Spannweite.
func _drone_mesh(e: Ent, g: Node3D, white, grey, orange, yel, dk) -> void:
	var r := e.r
	var hull := Node3D.new()
	g.add_child(hull)
	# Rumpf: kantige Panzerschale über dunklem Kern
	addm(flat(sph(r * 0.62, 8, 5)), dk, 0, 0, 0, hull).scale = Vector3(1.35, 0.7, 1.0)
	var top := addm(flat(sph(r * 0.66, 8, 4, true)), white, -1, 1.5, 0, hull)
	top.scale = Vector3(1.3, 0.55, 0.95)
	addm(bx(r * 1.1, 1.6, r * 0.5), orange, -2, 3.2 + r * 0.32, 0, hull)
	# Sensorauge vorne
	var eh := addm(cy(r * 0.36, r * 0.42, r * 0.38, 14), dk, r * 0.78, -1, 0, hull)
	eh.rotation.z = PI / 2
	var lens := addm(cy(r * 0.27, r * 0.27, 1.5, 16), e.em, r * 0.98, -1, 0, hull, false)
	lens.rotation.z = PI / 2
	# Waffe je nach Typ: Laser, Raketenwerfer, Flammenwerfer
	addm(bx(r * 0.7, r * 0.3, r * 0.5), grey, r * 0.1, -r * 0.48, 0, hull)
	e.mz = Node3D.new()
	hull.add_child(e.mz)
	match e.wv:
		"laser":
			var bar := addm(cy(1.8, 2.4, r * 1.2, 10), dk, r * 0.75, -r * 0.5, 0, hull)
			bar.rotation.z = PI / 2
			for k in 3:
				var rg := addm(cy(2.8, 2.8, 1.0, 10), grey, r * (0.35 + k * 0.22), -r * 0.5, 0, hull)
				rg.rotation.z = PI / 2
			var lz := addm(cy(1.6, 1.6, 1.2, 10), glow(0xff3a2a, 3.0), r * 1.36, -r * 0.5, 0, hull, false)
			lz.rotation.z = PI / 2
			e.mz.position = Vector3(r * 1.45, -r * 0.5, 0)
		"rakete":
			for zz in [-1.0, 1.0]:
				addm(bx(r * 0.75, r * 0.42, r * 0.36), grey, r * 0.25, -r * 0.45, zz * r * 0.42, hull)
				for k in 4:
					var tu := addm(cy(1.5, 1.5, 1.0, 8), dk, r * 0.63, -r * 0.45 + (k / 2) * 3.4 - 1.7, zz * r * 0.42 + (k % 2) * 3.4 - 1.7, hull, false)
					tu.rotation.z = PI / 2
				addm(bx(1.0, r * 0.42, r * 0.36), mat(0xc83a2a, 0.6), r * 0.64, -r * 0.45, zz * r * 0.42 + 0.01, hull, false).visible = false
			e.mz.position = Vector3(r * 0.7, -r * 0.45, 0)
		"flamme":
			var tank := addm(cy(r * 0.2, r * 0.2, r * 0.7, 10), mat(0xb8452e, 0.5), -r * 0.05, -r * 0.62, 0, hull)
			tank.rotation.x = PI / 2
			var noz := addm(cy(1.4, 2.4, r * 0.9, 10), dk, r * 0.7, -r * 0.55, 0, hull)
			noz.rotation.z = PI / 2
			_seg(Vector3(0, -r * 0.62, 0), Vector3(r * 0.35, -r * 0.55, 0), 0.8, dk, hull, false)
			var pil := addm(sph(1.4, 8, 6), glow(0x5ab0ff, 2.5), r * 1.18, -r * 0.55, 0, hull, false)
			pil.scale = Vector3(1.6, 1, 1)
			e.mz.position = Vector3(r * 1.2, -r * 0.55, 0)
		_:
			for zz in [-r * 0.14, r * 0.14]:
				var bar := addm(cy(1.3, 1.3, r * 0.9, 8), dk, r * 0.6, -r * 0.5, zz, hull)
				bar.rotation.z = PI / 2
			e.mz.position = Vector3(r * 1.05, -r * 0.5, 0)
	# Energiekanister oben hinten (gelb, typisches Ziel)
	var can := addm(cy(r * 0.17, r * 0.17, r * 0.55, 10), yel, -r * 0.55, r * 0.42, 0, hull)
	can.rotation.x = PI / 2
	addm(sph(r * 0.08, 8, 6), mat(0xffe07a), -r * 0.2, r * 0.62, r * 0.18, hull, false)
	# Antenne
	_seg(Vector3(-r * 0.4, r * 0.4, -r * 0.25), Vector3(-r * 0.75, r * 1.05, -r * 0.35), 1.0, dk, hull, false)
	# vier ummantelte Rotoren
	e.rot = []
	for i in 4:
		var a := i / 4.0 * TAU + PI / 4
		var ax := cos(a) * r * 1.22
		var az := sin(a) * r * 1.22
		_seg(Vector3(cos(a) * r * 0.45, 1.5, sin(a) * r * 0.45), Vector3(ax, 2.5, az), 2.6, grey, hull)
		addm(tor(r * 0.5, 1.7, 22, 6), white, ax, 3, az, hull)
		addm(tor(r * 0.5, 0.7, 22, 4), orange, ax, 0.8, az, hull, false)
		addm(cy(2, 2, 5, 8), dk, ax, 3, az, hull)
		var bl := Node3D.new()
		bl.position = Vector3(ax, 4.2, az)
		hull.add_child(bl)
		addm(bx(r * 0.9, 0.6, 2.4), mat(0x1a1c1f), 0, 0, 0, bl, false)
		addm(bx(2.4, 0.6, r * 0.9), mat(0x1a1c1f), 0, 0, 0, bl, false)
		e.rot.append(bl)
		# Düsenglühen unten
		addm(cy(r * 0.22, r * 0.12, 1.2, 10), e.em, ax, 0.2, az, hull, false)
	e.legs = [hull]

## Ernter-Läufer: vierbeinige Kampfmaschine, etwa 2,9 m hoch.
## Gepanzerter Rumpf, Spinnenbeine mit gelben Gelenken, Sensorkopf vorne,
## zwei Seitenkanonen, leuchtender Glutkern hinten.
func _walker_mesh(e: Ent, g: Node3D, white, grey, orange, yel, dk) -> void:
	var body := Node3D.new()
	g.add_child(body)
	# Fahrgestell und Panzerplatten
	addm(bx(46, 18, 30), dk, 0, 0, 0, body)
	var p1 := addm(bx(42, 6, 36), white, -2, 12, 0, body)
	p1.rotation.z = 0.08
	var p2 := addm(bx(22, 5, 30), white, -20, 6, 0, body)
	p2.rotation.z = -0.32
	for zz in [-1.0, 1.0]:
		var sp := addm(bx(34, 12, 3), white, 2, 3, zz * 19, body)
		sp.rotation.x = zz * 0.25
	addm(bx(43, 2.2, 37), orange, -2, 15.5, 0, body, false)
	var hump := addm(flat(sph(14, 6, 3, true)), white, -6, 14, 0, body)
	hump.scale = Vector3(1.3, 0.6, 1.1)
	# Kopf mit Sensorauge
	var head := Node3D.new()
	head.position = Vector3(25, 9, 0)
	body.add_child(head)
	addm(bx(16, 14, 18), grey, 3, 0, 0, head)
	var visor := addm(bx(10, 4, 20), white, 6, 8, 0, head)
	visor.rotation.z = -0.25
	var eh := addm(cy(6.5, 7, 5, 16), dk, 11, 2, 0, head)
	eh.rotation.z = PI / 2
	var lens := addm(cy(5, 5, 1.4, 16), e.em, 13.8, 2, 0, head, false)
	lens.rotation.z = PI / 2
	for zz in [-6.5, 6.5]:
		var sl := addm(cy(1.6, 1.6, 1.2, 8), e.em, 11.6, -4, zz, head, false)
		sl.rotation.z = PI / 2
	# Seitenkanonen
	for zz in [-1.0, 1.0]:
		var pod := Node3D.new()
		pod.position = Vector3(10, -2, zz * 21)
		body.add_child(pod)
		addm(bx(18, 9, 8), grey, 0, 0, 0, pod)
		addm(bx(14, 3, 9), white, -1, 5.5, 0, pod)
		for yy in [-2.0, 2.0]:
			var bar := addm(cy(1.6, 1.6, 16, 8), dk, 15, yy, 0, pod)
			bar.rotation.z = PI / 2
	# Raketenwerfer auf dem Rücken
	for zz in [-1.0, 1.0]:
		var rp := addm(bx(14, 8, 9), grey, 2, 20, zz * 9, body)
		rp.rotation.z = 0.25
		for k in 4:
			var tu := addm(cy(1.4, 1.4, 1.0, 8), dk, 8.8, 21.7 + (k / 2) * 3.2 - 1.6, zz * 9 + (k % 2) * 3.4 - 1.7, body, false)
			tu.rotation.z = PI / 2 - 0.25
	# Glutkern hinten (gelber Behälter mit Glühen)
	var core := addm(cy(7, 7, 18, 12), yel, -24, 12, 0, body)
	core.rotation.x = PI / 2
	addm(cy(5.5, 5.5, 19, 12), mat(0x2a2016), -24, 12, 0, body).rotation.x = PI / 2
	for zz in [-5.0, 0.0, 5.0]:
		var rg := addm(cy(7.6, 7.6, 1.6, 12), dk, -24, 12, zz, body)
		rg.rotation.x = PI / 2
	addm(sph(3.4, 10, 8), glow(0xff8a2a, 2.4), -31, 12, 0, body, false)
	# Beine: Hüfte (gelb) -> Knie hoch und außen -> Fuß am Boden (lokal y = -44)
	e.legs = [body]
	var i := 0
	for q in [[15.0, 1.0], [15.0, -1.0], [-15.0, 1.0], [-15.0, -1.0]]:
		var hip := Node3D.new()
		hip.position = Vector3(q[0], -2, q[1] * 13)
		g.add_child(hip)
		var sz: float = q[1]
		var fx: float = 6.0 if q[0] > 0 else -6.0
		var knee := Vector3(fx * 0.8, 30, sz * 20)
		var foot := Vector3(fx * 1.4, -42, sz * 25)
		addm(sph(5, 10, 8), yel, 0, 0, 0, hip)
		_seg(Vector3.ZERO, knee, 6, grey, hip)
		_seg(Vector3(0, 2, sz * 2), knee + Vector3(0, 2, 0), 3.5, white, hip)
		addm(sph(4.2, 10, 8), yel, knee.x, knee.y, knee.z, hip)
		_seg(knee, foot, 5.5, white, hip)
		_seg(knee + Vector3(0, -3, sz * 2.5), knee.lerp(foot, 0.45) + Vector3(0, 0, sz * 2.5), 7.5, white, hip)
		_seg(knee + Vector3(0, -6, sz * 1.5), foot + Vector3(0, 10, sz * -1.0), 2.4, dk, hip)
		addm(cy(3, 5.5, 4, 8), dk, foot.x, foot.y + 2, foot.z, hip)
		hip.set_meta("ph", PI if (i == 1 or i == 2) else 0.0)
		hip.set_meta("sz", sz)
		e.legs.append(hip)
		i += 1

## Ernter-Geschützturm: Dreibein mit Ankerplatte, drehbarer Panzerkopf mit
## Sensorauge und langem Doppellauf, gelber Kühlkanister hinten. Etwa 2,1 m hoch.
func _turret_mesh(e: Ent, g: Node3D, white, grey, orange, yel, dk) -> void:
	var gy := -e.h
	# Ankerplatte und Dreibein
	addm(cy(20, 23, 4, 6), dk, 0, gy + 2, 0, g)
	for i in 3:
		var a := i / 3.0 * TAU + 0.5
		var foot := Vector3(cos(a) * 26, gy + 1, sin(a) * 26)
		_seg(Vector3(cos(a) * 6, -6, sin(a) * 6), foot, 4.5, grey, g)
		addm(cy(3, 4.5, 3, 8), dk, foot.x, foot.y + 1, foot.z, g)
		addm(sph(3.2, 8, 6), yel, cos(a) * 6, -6, sin(a) * 6, g)
	addm(cy(7, 9, -gy - 4, 10), grey, 0, gy / 2 - 2, 0, g)
	addm(tor(9, 1.4, 16, 5), orange, 0, -4, 0, g, false)
	# Kopf (dreht sich)
	var hd: Node3D = e.aim
	addm(bx(26, 16, 22), dk, 0, 0, 0, hd)
	var top := addm(bx(28, 5, 24), white, -1, 9, 0, hd)
	top.rotation.z = -0.12
	var fr := addm(bx(8, 14, 24), white, 12, 1, 0, hd)
	fr.rotation.z = 0.35
	for zz in [-1.0, 1.0]:
		var sp := addm(bx(22, 12, 3), white, -2, 1, zz * 12.5, hd)
		sp.rotation.x = zz * 0.18
	var eh := addm(cy(5.5, 6, 4, 14), dk, 15, 3, 0, hd)
	eh.rotation.z = PI / 2
	var lens := addm(cy(4.2, 4.2, 1.2, 14), e.em, 17.4, 3, 0, hd, false)
	lens.rotation.z = PI / 2
	for zz in [-3.2, 3.2]:
		var bar := addm(cy(1.5, 1.5, 34, 8), dk, 28, -4, zz, hd)
		bar.rotation.z = PI / 2
	addm(bx(6, 5, 10), grey, 44, -4, 0, hd)
	var can := addm(cy(4.5, 4.5, 16, 10), yel, -16, 4, 0, hd)
	can.rotation.x = PI / 2
	addm(sph(2.2, 8, 6), glow(0xff8a2a, 2.0), -21, 4, 0, hd, false)
	_seg(Vector3(-8, 11, -6), Vector3(-12, 26, -8), 1.2, dk, hd, false)
	e.legs = [hd]

## Koloss: sechsbeiniger schwerer Ernter, etwa 5 m hoch. Großer Panzerrumpf,
## Sensorkopf mit Hauptauge, Hauptkanone oben, zwei Armgeschütze, drei Glutkern-
## Behälter hinten, rot glühender Kern unter dem Bauch, Beine mit gelben Gelenken.
func _boss_mesh(e: Ent, g: Node3D, white, grey, orange, yel, dk) -> void:
	var body := Node3D.new()
	g.add_child(body)
	addm(bx(104, 34, 66), dk, 0, 0, 0, body)
	var p1 := addm(bx(96, 10, 74), white, -4, 21, 0, body)
	p1.rotation.z = 0.05
	var p2 := addm(bx(40, 10, 70), white, -46, 12, 0, body)
	p2.rotation.z = -0.4
	for zz in [-1.0, 1.0]:
		var sp := addm(bx(84, 26, 5), white, 0, 4, zz * 36, body)
		sp.rotation.x = zz * 0.22
		addm(bx(80, 3, 6), orange, 0, -7, zz * 38, body, false)
	var hump := addm(flat(sph(30, 7, 3, true)), white, -10, 25, 0, body)
	hump.scale = Vector3(1.3, 0.55, 1.0)
	# Kopf
	var head := Node3D.new()
	head.position = Vector3(52, 4, 0)
	body.add_child(head)
	addm(bx(30, 26, 40), grey, 6, 0, 0, head)
	var visor := addm(bx(18, 7, 44), white, 12, 14, 0, head)
	visor.rotation.z = -0.3
	var eh := addm(cy(12, 13, 8, 18), dk, 22, 2, 0, head)
	eh.rotation.z = PI / 2
	var lens := addm(cy(9.5, 9.5, 1.6, 18), e.em, 26.5, 2, 0, head, false)
	lens.rotation.z = PI / 2
	for q in [[-11, 11], [-11, -11], [12, 13], [12, -13]]:
		var sl := addm(cy(2.4, 2.4, 1.4, 8), e.em, 22.5, q[0] * 0.6, q[1], head, false)
		sl.rotation.z = PI / 2
	# Hauptkanone oben
	var tur := Node3D.new()
	tur.position = Vector3(14, 34, 0)
	body.add_child(tur)
	addm(cy(14, 17, 12, 10), grey, 0, 0, 0, tur)
	addm(bx(26, 10, 22), white, 4, 8, 0, tur)
	var bar := addm(cy(3.6, 3.6, 70, 10), dk, 46, 5, 0, tur)
	bar.rotation.z = PI / 2
	addm(cy(5, 5, 10, 10), dk, 80, 5, 0, tur).rotation.z = PI / 2
	# Armgeschütze
	for zz in [-1.0, 1.0]:
		var pod := Node3D.new()
		pod.position = Vector3(30, -10, zz * 44)
		body.add_child(pod)
		addm(bx(30, 16, 14), grey, 0, 0, 0, pod)
		addm(bx(26, 4, 16), white, -1, 9, 0, pod)
		for yy in [-4.0, 0.0, 4.0]:
			var b := addm(cy(1.8, 1.8, 24, 8), dk, 25, yy, 0, pod)
			b.rotation.z = PI / 2
	# Glutkern-Behälter hinten
	for zz in [-20.0, 0.0, 20.0]:
		var core := addm(cy(9, 9, 30, 12), yel, -56, 20, zz, body)
		core.rotation.z = PI / 2 - 0.35
		addm(sph(4, 10, 8), glow(0xff8a2a, 2.4), -70, 15, zz, body, false)
	# glühender Kern unter dem Bauch
	addm(sph(13, 14, 10), glow(0xff3a1a, 2.6), 0, -20, 0, body, false)
	addm(tor(15, 2.5, 18, 6), dk, 0, -20, 0, body)
	# sechs Beine
	e.legs = [body]
	var i := 0
	for xx in [34.0, 0.0, -34.0]:
		for sz in [1.0, -1.0]:
			var hip := Node3D.new()
			hip.position = Vector3(xx, -6, sz * 30)
			g.add_child(hip)
			var fx: float = xx * 0.35
			var knee := Vector3(fx, 44, sz * 54)
			var foot := Vector3(fx * 1.6, -80, sz * 72)
			addm(sph(10, 10, 8), yel, 0, 0, 0, hip)
			_seg(Vector3.ZERO, knee, 11, grey, hip)
			_seg(Vector3(0, 4, sz * 3), knee + Vector3(0, 4, 0), 6, white, hip)
			addm(sph(8.5, 10, 8), yel, knee.x, knee.y, knee.z, hip)
			_seg(knee, foot, 9, white, hip)
			_seg(knee + Vector3(0, -6, sz * 4), knee.lerp(foot, 0.5) + Vector3(0, 0, sz * 4), 13, white, hip)
			_seg(knee + Vector3(0, -12, sz * 2), foot + Vector3(0, 16, -sz * 2), 4, dk, hip)
			addm(cy(5, 10, 7, 8), dk, foot.x, foot.y + 3, foot.z, hip)
			hip.set_meta("ph", 0.0 if (i % 2 == 0) == (xx != 0.0) else PI)
			hip.set_meta("sz", sz)
			e.legs.append(hip)
			i += 1

func _enemy_mesh(e: Ent) -> void:
	_metall_an = Gfx.foto and OS.get_environment("SL_ERNTER") != "0"
	_enemy_mesh2(e)
	_metall_an = false

func _enemy_mesh2(e: Ent) -> void:
	var g := Node3D.new()
	var wk := e.t == "w"
	var white := mat(0xe9e5dc, 0.35, 0.5, true)
	var grey := mat(0x3a3d42, 0.5, 0.7, true)
	var orange := mat(0xff6a1a, 0.5, 0.0, true)
	e.em = glow(0xffb14d, 2.2)
	# Sichtkegel
	e.aim = g
	if e.t == "t":
		e.aim = Node3D.new()
		e.aim.position.y = 4.0
		g.add_child(e.aim)
	var pivot := Node3D.new()
	pivot.position = {"w": Vector3(38.0, 11.0, 0), "t": Vector3(22.0, 2.0, 0), "b": Vector3(80.0, 6.0, 0)}.get(e.t, Vector3(e.r * 0.95, -1.0, 0))
	pivot.rotation.z = (PI / 2 - 0.12) if e.t != "d" else 0.95
	e.aim.add_child(pivot)
	var ch: float = {"w": 220.0, "t": 260.0, "b": 260.0}.get(e.t, 200.0)
	if _beam_sh == null:
		_beam_sh = load("res://shaders/beam.gdshader")
	e.cone_m = ShaderMaterial.new()
	e.cone_m.shader = _beam_sh
	e.cone_m.set_shader_parameter("len", ch)
	e.cone_m.set_shader_parameter("t_off", randf() * 50.0)
	e.cone_m.set_shader_parameter("col", Data.hexcol(0x5ad8ff))
	var cmi := MeshInstance3D.new()
	cmi.mesh = cy(0, {"w": 46.0, "t": 40.0, "b": 80.0}.get(e.t, 62.0), ch, 20, false)
	cmi.material_override = e.cone_m
	cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cmi.position.y = -ch / 2
	pivot.add_child(cmi)
	e.cone = cmi
	var yel := mat(0xf2b41c, 0.45, 0.2, true)
	var dk := mat(0x24272b, 0.5, 0.75, true)
	if wk:
		_walker_mesh(e, g, white, grey, orange, yel, dk)
	elif e.t == "t":
		_turret_mesh(e, g, white, grey, orange, yel, dk)
	elif e.t == "b":
		_boss_mesh(e, g, white, grey, orange, yel, dk)
	else:
		_drone_mesh(e, g, white, grey, orange, yel, dk)
	world.add_child(g)
	e.node = g
	# Panzerplatten (weiß), die bei Treffern abfallen können
	e.plates = []
	for c in e.legs[0].get_children():
		if c is MeshInstance3D and c.material_override == white:
			e.plates.append(c)
	e.plates.shuffle()
	e.ov = []
	_meshes(g, e.ov, e.cone)

# ---------- Treffer-Feedback und Schadensmodell ----------
func _meshes(n: Node, out: Array, skip: Node) -> void:
	for c in n.get_children():
		if c == skip:
			continue
		if c is MeshInstance3D:
			out.append(c)
		_meshes(c, out, skip)

## Schadenszahl an der Trefferstelle
func dmg_num(x: float, z: float, h: float, d: float, col: String) -> void:
	dnum.append({"x": x + rnd(-6, 6), "y": z + rnd(-6, 6), "h": h, "txt": str(roundi(d)), "col": Color(col), "life": 0.75, "vx": rnd(-30, 30)})
	if dnum.size() > 24:
		dnum.pop_front()

func _mats_fx() -> void:
	if _smk_m:
		return
	_smk_m = StandardMaterial3D.new()
	_smk_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_smk_m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_smk_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smk_m.vertex_color_use_as_albedo = true
	_smk_m.albedo_texture = _puff_tex()
	_fire_m = _smk_m.duplicate()
	_fire_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_m = StandardMaterial3D.new()
	_flash_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_m.albedo_color = Color(1.0, 0.85, 0.6, 0.7)

## weicher runder Rauchfleck
func _puff_tex() -> Texture2D:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.55, Color(1, 1, 1, 0.75))
	gt.gradient = gr
	return gt

## Rauchfahne (dunkel = schwer beschädigt) oder Flammen; bleibt in der Welt stehen,
## auch wenn der Träger sich bewegt (Rauchspur)
func smoke_fx(parent: Node3D, pos: Vector3, size: float, dark: float, fire := false) -> CPUParticles3D:
	_mats_fx()
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _fire_m if fire else _smk_m
	c.mesh = q
	c.local_coords = false
	c.position = pos
	c.amount = (14 if fire else 26) if hi else (8 if fire else 14)
	c.lifetime = 0.45 if fire else 2.6
	c.direction = Vector3(0, 1, 0)
	c.spread = 20 if fire else 14
	c.gravity = Vector3(8, 4 if fire else 22, 3)
	c.initial_velocity_min = size * (1.2 if fire else 0.8)
	c.initial_velocity_max = size * (2.0 if fire else 1.5)
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = size * 0.25
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5 if fire else 0.4))
	sc.add_point(Vector2(1, 0.2 if fire else 2.6))
	c.scale_amount_curve = sc
	c.angle_min = 0
	c.angle_max = 360
	var g := Gradient.new()
	if fire:
		g.set_color(0, Color(1.0, 0.85, 0.4, 0.95))
		g.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	else:
		var v := lerpf(0.55, 0.12, dark)
		g.set_color(0, Color(v + 0.05, v, v - 0.03, 0.0))
		g.add_point(0.12, Color(v, v, v, 0.68 + dark * 0.12))
		g.set_color(g.get_point_count() - 1, Color(v * 1.2, v * 1.2, v * 1.2, 0.0))
	c.color_ramp = g
	parent.add_child(c)
	return c

## grüne, aufsteigende Lichtpunkte um die Figur beim Heilen
func _heal_particles() -> CPUParticles3D:
	_mats_fx()
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.2, 3.2)
	q.material = _fire_m
	c.mesh = q
	c.emitting = false
	c.amount = 40
	c.lifetime = 1.0
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	c.emission_ring_axis = Vector3.UP
	c.emission_ring_radius = 16.0
	c.emission_ring_inner_radius = 8.0
	c.emission_ring_height = 40.0
	c.position = Vector3(0, 26, 0)
	c.direction = Vector3.UP
	c.spread = 8
	c.gravity = Vector3(0, 30, 0)
	c.initial_velocity_min = 20
	c.initial_velocity_max = 45
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.4))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.0))
	c.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 1.0, 0.6, 1.0))
	g.set_color(1, Color(0.1, 0.9, 0.35, 0.0))
	c.color_ramp = g
	return c

## Ein Teil abtrennen und als Trümmer fliegen lassen
func detach(n: Node3D, v: Vector3, life := 18.0) -> Deb:
	if n == null or not is_instance_valid(n) or n.get_parent() == null:
		return null
	var gt := n.global_transform
	n.get_parent().remove_child(n)
	world.add_child(n)
	n.global_transform = gt
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).material_overlay = null
	var d := Deb.new()
	d.node = n
	d.v = v
	d.w = Vector3(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9))
	d.life = life
	d.off = 1.5
	debs.append(d)
	if debs.size() > 160:
		var o: Deb = debs.pop_front()
		if is_instance_valid(o.node):
			o.node.queue_free()
	return d

## Treffer am Ernter: kurzes Aufblitzen, Ruck, Panzerplatten fallen ab,
## ab halbem Leben Rauch und Funken, ab einem Viertel Feuer und Hinken
func enemy_hit(e: Ent, dir: Vector3) -> void:
	if e.node == null or e.hp <= 0:
		return
	_mats_fx()
	e.hit = 0.08
	if not e.fl:
		e.fl = true
		for m in e.ov:
			if is_instance_valid(m):
				m.material_overlay = _flash_m
	var f := e.hp / e.mx
	# Panzerplatten abwerfen, passend zum verlorenen Leben
	var want := int(floor((1.0 - f) * e.plates.size() * 0.85))
	while e.p_off < want and e.p_off < e.plates.size():
		var pl: Node3D = e.plates[e.p_off]
		e.p_off += 1
		e.ov.erase(pl)
		var out := (pl.global_position - e.node.global_position)
		out.y = 0
		out = out.normalized() if out.length() > 0.1 else Vector3(rnd(-1, 1), 0, rnd(-1, 1)).normalized()
		var dh := Vector3(dir.x, 0, dir.z).normalized()
		detach(pl, out * rnd(60, 140) + dh * 60 + Vector3(0, rnd(120, 220), 0))
		spark(pl.global_position.x, pl.global_position.z, 0xffd27a, 6, pl.global_position.y - gh(pl.global_position.x, pl.global_position.z))
		Sfx.play_at(self, "hit_%d" % randi_range(0, 2), pl.global_position, 0.7)
	var lv := 0 if f > 0.75 else (1 if f > 0.5 else (2 if f > 0.25 else 3))
	if lv <= e.dlv:
		return
	e.dlv = lv
	var body: Node3D = e.legs[0]
	var sz: float = {"d": 17.0, "w": 24.0, "t": 22.0, "b": 46.0}.get(e.t, 20.0)
	var top: float = {"d": 6.0, "w": 16.0, "t": 10.0, "b": 30.0}.get(e.t, 10.0)
	if lv >= 2 and e.smoke == null:
		e.smoke = smoke_fx(body, Vector3(-sz * 0.3, top, 0), sz, 0.45)
		if lv == 2:
			fx(e.x, e.y, "Beschädigt", "#f5c51a")
	if lv >= 3:
		if e.smoke:
			e.smoke.queue_free()
		e.smoke = smoke_fx(body, Vector3(-sz * 0.3, top, 0), sz * 1.2, 1.0)
		e.fire = smoke_fx(body, Vector3(-sz * 0.3, top + sz * 0.35, 0), sz * 0.6, 0, true)
		if e.t == "w" or e.t == "b":
			e.limp = 0.65
		fx(e.x, e.y, "Schwer beschädigt", "#ff8a2a")

## Ernter zerstört: Drohnen zerbrechen und stürzen rauchend ab,
## Läufer und Koloss sacken brennend zusammen, Türme knicken ein
## Ernter-MG: Dauerfeuer als nahtlose Schleife (wie die Aufnahme), am Ende letzter Schuss mit Nachhall
func _mg_sound(e: Ent, on: bool) -> void:
	if e.node == null or not Data.S.snd:
		return
	if e.mg_snd == null:
		e.mg_snd = AudioStreamPlayer3D.new()
		e.mg_snd.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		e.mg_snd.unit_size = 340.0
		e.mg_snd.max_distance = 1400.0
		e.mg_snd.panning_strength = 0.8
		e.node.add_child(e.mg_snd)
	if on:
		e.mg_idle = 0.0
		e.mg_snd.stream = Sfx.streams.get("mg_loop")
		e.mg_snd.play()
	elif e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop"):
		e.mg_snd.stream = Sfx.streams.get("mg_tail")
		e.mg_snd.play()

## Sturmgewehr: Dauerfeuer als nahtlose Schleife aus der Aufnahme, beim Loslassen letzter Schuss mit Nachhall
var ar_snd: AudioStreamPlayer
var ar_idle := 0.0
func _ar_sound(on: bool) -> void:
	if not Data.S.snd:
		return
	if ar_snd == null:
		ar_snd = AudioStreamPlayer.new()
		add_child(ar_snd)
	if on:
		ar_idle = 0.0
		if not (ar_snd.playing and ar_snd.stream == Sfx.streams.get("ar_loop")):
			ar_snd.stream = Sfx.streams.get("ar_loop")
			ar_snd.play()
	elif ar_snd.playing and ar_snd.stream == Sfx.streams.get("ar_loop"):
		ar_snd.stream = Sfx.streams.get("ar_tail")
		ar_snd.play()

func enemy_die(e: Ent, dir: Vector3) -> void:
	if e.node == null:
		return
	_mats_fx()
	if e.lz_node:
		e.lz_node.queue_free()
		e.lz_node = null
	if e.fl_ps:
		e.fl_ps.emitting = false
		var dd := Deb.new()
		dd.node = e.fl_ps
		dd.rest = true
		dd.life = 1.0
		debs.append(dd)
		e.fl_ps = null
	if e.fl_snd:
		e.fl_snd.stop()
	# MG verstummt sofort, auch wenn gerade eine Salve lief
	e.mg_n = 0
	if e.mg_snd:
		e.mg_snd.stop()
	for m in e.ov:
		if is_instance_valid(m):
			m.material_overlay = null
	e.fl = false
	if e.cone:
		e.cone.visible = false
	e.em.emission = Data.hexcol(0x301008)
	e.em.emission_energy_multiplier = 0.6
	var g := e.node
	var body: Node3D = e.legs[0]
	var dh := Vector3(dir.x, 0, dir.z).normalized()
	# übrige Platten wegsprengen
	for i in range(e.p_off, e.plates.size()):
		if randf() < 0.6:
			var pl: Node3D = e.plates[i]
			var out: Vector3 = pl.global_position - g.global_position
			out.y = 0
			out = out.normalized() if out.length() > 0.1 else dh
			detach(pl, out * rnd(90, 200) + dh * 80 + Vector3(0, rnd(160, 300), 0), 25.0)
	e.p_off = e.plates.size()
	if e.smoke:
		e.smoke.queue_free()
		e.smoke = null
	if e.fire:
		e.fire.queue_free()
		e.fire = null
	if e.t == "d":
		# Rotoren und Arme fliegen weg, der Rumpf stürzt rauchend ab
		for r in e.rot:
			detach(r, Vector3(rnd(-160, 160), rnd(80, 220), rnd(-160, 160)), 14.0)
		var kids := body.get_children()
		kids.shuffle()
		var n := 0
		for c in kids:
			if c is MeshInstance3D and n < 7 and randf() < 0.5:
				detach(c, Vector3(rnd(-140, 140), rnd(60, 200), rnd(-140, 140)) + dh * 60, 14.0)
				n += 1
		var d := Deb.new()
		d.node = g
		d.v = Vector3(e.vx * 0.6, 30, e.vy * 0.6) + dh * 70
		d.w = Vector3(rnd(-4, 4), rnd(-6, 6), rnd(-4, 4))
		d.life = 30.0
		d.off = e.r * 0.35
		d.boom = true
		d.sm = [smoke_fx(g, Vector3.ZERO, 16, 0.9), smoke_fx(g, Vector3.ZERO, 9, 0, true)]
		d.smoke_t = 14.0
		debs.append(d)
	else:
		# zusammensacken
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var drop: float = {"w": -e.h * 0.55, "b": -e.h * 0.6, "t": -6.0}.get(e.t, -10.0)
		if e.t == "t":
			tw.tween_property(e.aim, "rotation:z", -0.55, 0.5)
			tw.tween_property(e.aim, "position:y", e.aim.position.y + drop, 0.5)
		else:
			tw.tween_property(body, "position:y", drop, 0.55)
			tw.tween_property(body, "rotation:z", rnd(-0.25, 0.25), 0.55)
			tw.tween_property(body, "rotation:x", rnd(-0.2, 0.2), 0.55)
			for li in range(1, e.legs.size()):
				var l: Node3D = e.legs[li]
				var sz: float = l.get_meta("sz")
				tw.tween_property(l, "rotation:x", -sz * rnd(0.7, 1.1), 0.5)
				tw.tween_property(l, "position:y", l.position.y + drop * 0.6, 0.55)
				tw.tween_property(l, "rotation:z", rnd(-0.4, 0.4), 0.5)
		var sz2: float = {"w": 26.0, "t": 22.0, "b": 52.0}.get(e.t, 24.0)
		var d := Deb.new()
		d.node = g
		d.rest = true
		d.life = 90.0
		var tp := body if e.t != "t" else e.aim
		d.sm = [smoke_fx(tp, Vector3(0, sz2 * 0.6, 0), sz2, 1.0), smoke_fx(tp, Vector3(-sz2 * 0.2, sz2 * 0.55, 0), sz2 * 0.55, 0, true)]
		d.smoke_t = 28.0
		debs.append(d)
	e.node = null

# ---------- Waffen der Ernter: Laser, Raketen, Flammenwerfer ----------
## Mündung einer Drohne oder eines Läufers in Weltkoordinaten
func _muzzle(e: Ent) -> Vector3:
	if e.mz and is_instance_valid(e.mz):
		return e.mz.global_position
	return Vector3(e.x + cos(e.fa) * e.r, gh(e.x, e.y) + e.h, e.y + sin(e.fa) * e.r)

## Schaden am Spieler aus Laser, Flamme oder Explosion (ohne Kugel)
func hurt_p(dmg: float, sx: float, sy: float, src = null, quiet := false) -> void:
	if over or not p.act() or beam_t > 0.0 or emp_t > 0.0 or dmg <= 0.0:
		return
	if src is Ent and src.t != "h" and not hu.has(src):
		dmg *= Data.dmg_mul()
	p.hp -= dmg
	p.hit = 0.15
	dmg_f = maxf(dmg_f, minf(0.5, 0.15 + dmg * 0.012))
	dmg_list.append({"x": sx, "y": sy, "t": 1.6})
	if src:
		src.mark = 2.5
	if not quiet:
		if prun:
			prun.hit()
		Sfx.rumble(minf(1, 0.45 + dmg * 0.02), minf(1, 0.5 + dmg * 0.04), 220)
		shake = maxf(shake, 3.0 + dmg * 0.18)
		Sfx.play("hurt", 1.0, randf_range(0.9, 1.08))
	if p.hp <= 0:
		end(false, "Ausgeschaltet")

func _glow_add(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = col
	return m

## dünner oder dicker Lichtstrahl zwischen zwei Punkten
func _ray_node(a: Vector3, b: Vector3, r: float, m: Material, node: MeshInstance3D = null) -> MeshInstance3D:
	if node == null:
		node = MeshInstance3D.new()
		node.mesh = cy(1, 1, 1, 8, false)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = m
		world.add_child(node)
	var l := maxf(0.01, a.distance_to(b))
	var up := (b - a) / l
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	var fw := side.cross(up).normalized()
	node.global_transform = Transform3D(Basis(side * r, up * l, fw * r), (a + b) * 0.5)
	return node

## Laser- und Flammenwerfer-Drohnen
## q = verfolgter Spieler. Ob es wehtut, prüft jeder PC nur für den eigenen Spieler (p).
func _drone_weapon(e: Ent, dt: float, active: bool, d: float, q: Player) -> void:
	if e.node == null:
		return
	if q == nobody:
		active = false
	var tgt := Vector3(q.x, gh(q.x, q.y) + (22.0 if q.crouch else 34.0) + q.jz + q.el, q.y)
	var mz := _muzzle(e)
	if e.wv == "laser":
		if e.chg > 0.0:
			# Aufladen: roter Zielstrahl folgt dem Spieler mit Verzögerung, kurz vor dem Schuss bleibt er stehen
			e.chg -= dt
			if e.chg > 0.25:
				e.lz = e.lz.lerp(tgt, minf(1.0, dt * 4.0))
			var dirv := (e.lz - mz).normalized()
			var endp := mz + dirv * 900.0
			var wt := seg_wall(mz.x, mz.z, mz.y - gh(mz.x, mz.z), endp.x, endp.z, endp.y - gh(endp.x, endp.z))
			if wt >= 0.0:
				endp = mz.lerp(endp, wt)
			var blink := 0.5 + 0.5 * sin(t * (30.0 if e.chg < 0.3 else 14.0))
			var lm: StandardMaterial3D = e.lz_node.material_override if e.lz_node else _glow_add(Color(1, 0.15, 0.1, 0.5))
			lm.albedo_color = Color(1.0, 0.15, 0.1, 0.25 + 0.45 * blink)
			e.lz_node = _ray_node(mz, endp, 0.45, lm, e.lz_node)
			e.lz_node.visible = true
			if e.chg <= 0.0:
				if auth:
					if co:
						co.ev("lf", [e.id, mz, dirv])
					_laser_fire(e, mz, dirv)
				e.lz_node.visible = false
				e.cd = rnd(1.5, 2.1)
			return
		if e.lz_node:
			e.lz_node.visible = false
		if not active:
			return
		e.cd -= dt
		if e.cd <= 0.0 and d < 720.0:
			e.chg = 0.85
			e.lz = tgt + Vector3(rnd(-40, 40), 0, rnd(-40, 40))
			Sfx.play_at(self, "laser_charge", mz, 0.9)
			if co:
				co.ev("lc", [e.id, e.lz, q.id])
		return
	# Flammenwerfer
	if e.fl_ps == null:
		_mats_fx()
		var c := CPUParticles3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(16, 16)
		qm.material = _fire_m
		c.mesh = qm
		c.local_coords = false
		c.amount = 70 if hi else 40
		c.lifetime = 0.55
		c.spread = 9
		c.initial_velocity_min = 300
		c.initial_velocity_max = 380
		c.gravity = Vector3(0, 60, 0)
		c.damping_min = 120
		c.damping_max = 200
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.25))
		sc.add_point(Vector2(0.5, 1.2))
		sc.add_point(Vector2(1, 1.8))
		c.scale_amount_curve = sc
		c.angle_max = 360
		var g := Gradient.new()
		g.set_color(0, Color(0.6, 0.8, 1.0, 0.9))
		g.add_point(0.12, Color(1.0, 0.85, 0.35, 1.0))
		g.add_point(0.5, Color(1.0, 0.4, 0.08, 0.85))
		g.set_color(g.get_point_count() - 1, Color(0.25, 0.1, 0.05, 0.0))
		c.color_ramp = g
		c.emitting = false
		world.add_child(c)
		e.fl_ps = c
		e.fl_snd = AudioStreamPlayer3D.new()
		e.fl_snd.stream = Sfx.streams.get("flame")
		e.fl_snd.unit_size = 260.0
		e.fl_snd.max_distance = 1000.0
		e.fl_snd.volume_db = 2.0
		e.node.add_child(e.fl_snd)
		e.fl_dir = e.fa
	var to_p := atan2(q.y - e.y, q.x - e.x)
	var fire := (active and d < 250.0) if auth else e.net_fl
	if fire:
		# Flamme schwenkt mit begrenzter Geschwindigkeit hinterher: seitlich ausweichen hilft
		e.fl_dir += clampf(wrapa(to_p - e.fl_dir), -1.7 * dt, 1.7 * dt)
	if fire != e.fl_on:
		e.fl_on = fire
		e.fl_ps.emitting = fire
		if fire and Data.S.snd:
			e.fl_snd.play()
		else:
			e.fl_snd.stop()
	if not fire:
		return
	var dh := clampf((tgt.y - mz.y) / maxf(40.0, d), -0.9, 0.4)
	var dirv := Vector3(cos(e.fl_dir), dh, sin(e.fl_dir)).normalized()
	e.fl_ps.global_position = mz
	e.fl_ps.direction = dirv
	# Schaden, wenn der Spieler im Flammenkegel steht
	var to_me := atan2(p.y - e.y, p.x - e.x)
	if p.act() and dist_p(e) < 240.0 and absf(wrapa(to_me - e.fl_dir)) < 0.3 and los(e.x, e.y, e.h, p.x, p.y, 30):
		burn_snd -= dt
		var loud := burn_snd <= 0.0
		if loud:
			burn_snd = 0.4
		hurt_p(26.0 * dt, e.x, e.y, e, not loud)
		if loud:
			fx(p.x, p.y, "Brennt!", "#ff8a2a")
			Sfx.rumble(0.35, 0.25, 380)

func _laser_fire(e: Ent, mz: Vector3, dirv: Vector3) -> void:
	var endp := mz + dirv * 900.0
	var wt := seg_wall(mz.x, mz.z, mz.y - gh(mz.x, mz.z), endp.x, endp.z, endp.y - gh(endp.x, endp.z))
	if wt >= 0.0:
		endp = mz.lerp(endp, wt)
	# Boden
	var steps := 24
	for i in range(1, steps + 1):
		var q := mz.lerp(endp, float(i) / steps)
		if q.y < gh(q.x, q.z):
			endp = q
			break
	# Spieler getroffen? Abstand der Brust zum Strahl
	var chest := Vector3(p.x, gh(p.x, p.y) + (22.0 if p.crouch else 34.0) + jz + el, p.y)
	var ab := endp - mz
	var tt := clampf((chest - mz).dot(ab) / maxf(1.0, ab.length_squared()), 0.0, 1.0)
	var cp := mz + ab * tt
	if p.act() and cp.distance_to(chest) < 17.0:
		endp = cp
		hurt_p(20.0, e.x, e.y, e)
		fx(p.x, p.y, "Laser!", "#ff4a3a")
	elif auth:
		for h in hu:
			if h.hp > 0:
				var hc := Vector3(h.x, gh(h.x, h.y) + 34.0, h.y)
				var t2 := clampf((hc - mz).dot(ab) / maxf(1.0, ab.length_squared()), 0.0, 1.0)
				if (mz + ab * t2).distance_to(hc) < 15.0:
					h.hp -= 20.0
					h.hit = 0.2
					endp = mz + ab * t2
					break
	var core := _ray_node(mz, endp, 1.6, _glow_add(Color(1.0, 0.85, 0.8, 1.0)))
	var glow2 := _ray_node(mz, endp, 4.5, _glow_add(Color(1.0, 0.12, 0.08, 0.7)))
	beams.append({"n": [core, glow2], "t": 0.22})
	spark(endp.x, endp.z, 0xff5a3a, 8, endp.y - gh(endp.x, endp.z))
	Sfx.play_at(self, "laser", mz, 1.0)

## Rakete abfeuern (Drohne oder Läufer/Koloss)
func fire_rocket(e: Ent) -> void:
	var p := _tq(e)
	if p == nobody:
		return
	var mz := _muzzle(e)
	if e.t != "d":
		var side := 1.0 if e.rk_n % 2 == 0 else -1.0
		mz = Vector3(e.x - sin(e.fa) * e.r * 0.6 * side, gh(e.x, e.y) + e.h + (14.0 if e.t == "w" else 28.0), e.y + cos(e.fa) * e.r * 0.6 * side)
	var tg := Vector3(p.x + p.vx * 0.6, gh(p.x, p.y) + 30.0, p.y + p.vy * 0.6)
	var dirv := (tg - mz).normalized()
	dirv.y += 0.35
	var v := dirv.normalized() * 330.0
	var dmg := 26.0 if e.t != "d" else 22.0
	if co:
		co.ev("rk", [e.id, mz, v, dmg, p.id])
	rocket(mz, v, dmg, e, p)

## Rakete in die Welt setzen (auf allen PCs gleich)
func rocket(mz: Vector3, v: Vector3, dmg: float, e: Ent, q: Player) -> void:
	_mats_fx()
	var r := Rkt.new()
	r.x = mz.x; r.y = mz.z; r.h = mz.y - gh(mz.x, mz.z)
	r.v = v
	r.dmg = dmg
	r.src = e
	r.tq = q
	var n := Node3D.new()
	world.add_child(n)
	n.global_position = mz
	var body := addm(cy(1.6, 1.6, 11, 8), mat(0xd8d2c4, 0.5), 0, 0, 0, n)
	body.rotation.x = PI / 2
	var tip := addm(cy(0, 1.6, 3.5, 8), mat(0xc83a2a, 0.6), 0, 0, -7.2, n)
	tip.rotation.x = -PI / 2
	for i in 4:
		var f := addm(bx(0.4, 3.2, 3.0), mat(0x3a3a3a), 0, 0, 4.6, n)
		f.rotation.z = i * PI / 2
	var fl := addm(sph(2.2, 8, 6), _glow_add(Color(1.0, 0.7, 0.3, 0.9)), 0, 0, 6.5, n, false)
	fl.scale = Vector3(1, 1, 2.2)
	n.scale = Vector3.ONE * 1.4
	r.node = n
	r.sm = smoke_fx(n, Vector3(0, 0, 6), 13, 0.12)
	r.sm.lifetime = 1.8
	r.sm.amount = 44
	r.sm.initial_velocity_min = 4
	r.sm.initial_velocity_max = 12
	rkts.append(r)
	Sfx.play_at(self, "rocket", mz, 1.0)
	spark(mz.x, mz.z, 0xffb050, 6, r.h)

func _rockets(dt: float) -> void:
	for i in range(beams.size() - 1, -1, -1):
		var bm: Dictionary = beams[i]
		bm.t -= dt
		for n in bm.n:
			var m: StandardMaterial3D = n.material_override
			m.albedo_color.a = maxf(0.0, bm.t / bm.get("t0", 0.22)) * (1.0 if n == bm.n[0] else 0.7)
		if bm.t <= 0.0:
			for n in bm.n:
				n.queue_free()
			beams.remove_at(i)
	var keep: Array[Rkt] = []
	for r in rkts:
		r.life -= dt
		r.home -= dt
		if r.pl:
			r.x += r.v.x * dt
			r.y += r.v.z * dt
			var pg := gh(r.x, r.y)
			var ppos := r.node.global_position + r.v * dt
			r.h = ppos.y - pg
			r.node.global_position = ppos
			if r.life > 0.0:
				keep.append(r)
				continue
			explode(r.x, r.y, maxf(r.h, 4.0), r.dmg, r.rad, null, false)
			if r.mine:
				_rl_blast(r.x, r.y, maxf(r.h, 4.0), r.dmg, r.rad)
			r.sm.emitting = false
			var pd := Deb.new()
			pd.node = Node3D.new()
			world.add_child(pd.node)
			r.sm.reparent(pd.node)
			pd.rest = true
			pd.life = 2.0
			debs.append(pd)
			r.node.queue_free()
			if over:
				return
			continue
		if r.home > 0.0 and r.tq:
			# leicht nachlenken
			var tg := Vector3(r.tq.x, gh(r.tq.x, r.tq.y) + 30.0 + r.tq.jz + r.tq.el, r.tq.y)
			var cur := Vector3(r.x, gh(r.x, r.y) + r.h, r.y)
			var want := (tg - cur).normalized() * r.v.length()
			r.v = r.v.lerp(want, minf(1.0, dt * 1.6))
		var ox := r.x
		var oz := r.y
		var oh := r.h
		r.x += r.v.x * dt
		r.y += r.v.z * dt
		var g0 := gh(r.x, r.y)
		r.h = oh + r.v.y * dt + (gh(ox, oz) - g0)
		var pos := Vector3(r.x, g0 + r.h, r.y)
		r.node.global_position = pos
		if r.v.length() > 1.0:
			r.node.look_at(pos + r.v, Vector3.UP)
		var hit := r.life <= 0.0 or r.h <= 2.0
		if not hit and seg_wall(ox, oz, oh, r.x, r.y, r.h) >= 0.0:
			hit = true
		if not hit:
			for q in tgts:
				if hyp3(r.x - q.x, r.y - q.y, r.h - 30.0 - q.jz - q.el) < 26.0:
					hit = true
		if not hit:
			for h in hu:
				if h.hp > 0 and hyp3(r.x - h.x, r.y - h.y, r.h - 30.0) < 22.0:
					hit = true
					break
		if hit:
			explode(r.x, r.y, maxf(r.h, 4.0), r.dmg, 95.0, r.src)
			r.sm.emitting = false
			var d := Deb.new()
			d.node = Node3D.new()
			world.add_child(d.node)
			r.sm.reparent(d.node)
			d.rest = true
			d.life = 2.0
			debs.append(d)
			r.node.queue_free()
			if over:
				return
			continue
		keep.append(r)
	rkts = keep

## Explosion: Feuerball, Rauch, Splitter, Druckwelle mit Flächenschaden
func explode(x: float, z: float, h: float, dmg: float, rad: float, src = null, harm := true) -> void:
	_mats_fx()
	var gy := gh(x, z)
	var n := Node3D.new()
	world.add_child(n)
	n.global_position = Vector3(x, gy + h, z)
	var ball := smoke_fx(n, Vector3.ZERO, 34, 0, true)
	ball.one_shot = true
	ball.explosiveness = 0.9
	ball.amount = 26
	ball.lifetime = 0.6
	ball.initial_velocity_min = 40
	ball.initial_velocity_max = 120
	ball.direction = Vector3.UP
	ball.spread = 180
	var smk := smoke_fx(n, Vector3.ZERO, 30, 0.85)
	smk.one_shot = true
	smk.explosiveness = 0.7
	smk.amount = 18
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.6, 0.25)
	lt.omni_range = rad * 2.2
	lt.light_energy = 6.0
	n.add_child(lt)
	create_tween().tween_property(lt, "light_energy", 0.0, 0.35)
	var d := Deb.new()
	d.node = n
	d.rest = true
	d.life = 4.0
	debs.append(d)
	for i in 3:
		spark(x + rnd(-10, 10), z + rnd(-10, 10), 0xffb050, 8, h + 4)
	Sfx.play_at(self, "rocket_hit", Vector3(x, gy + h, z), 1.0)
	var dp := hyp3(x - p.x, z - p.y, h - 30.0 - jz - el)
	shake = maxf(shake, clampf(16.0 - dp * 0.02, 2.0, 16.0))
	if Sfx.pad_on and dp < 700.0:
		Sfx.rumble(0.8 * (1.0 - dp / 700.0), 0.9 * (1.0 - dp / 700.0), 320)
	if not harm:
		return
	if dp < rad and p.act() and los(x, z, h + 6.0, p.x, p.y, 30):
		hurt_p(dmg * (1.0 - 0.55 * dp / rad), x, z, src)
		if not over:
			fx(p.x, p.y, "Explosion!", "#ff8a2a")
	if not auth:
		return
	for hh in hu:
		var dh := hyp3(x - hh.x, z - hh.y, h - 30.0)
		if hh.hp > 0 and dh < rad:
			hh.hp -= dmg * (1.0 - 0.55 * dh / rad)
			hh.hit = 0.2

# ---------- Atombombe: Zwischensequenz nach Ablauf der Zeit ----------
## Bombe fällt auf die Mitte des Gebiets, Lichtblitz, Feuerball, Druckwelle, Atompilz.
## Alle sterben, der Raid ist verloren.
func start_nuke() -> void:
	if nuke_t > 0.0 or over:
		return
	nuke_t = NUKE_T
	nuke_hit = false
	mv = null
	am = null
	mouse_down = false
	heal_t = 0.0
	at = null
	_mats_fx()
	if hum:
		hum.stop()
	Sfx.hush()
	# Einschlag in der Nähe des Spielers, aber nicht direkt auf ihm (sonst sieht man nichts)
	var a := randf() * TAU
	var cx := clampf(p.x + cos(a) * 700.0, 300.0, W - 300.0)
	var cz := clampf(p.y + sin(a) * 700.0, 300.0, W - 300.0)
	nuke_c = Vector3(cx, gh(cx, cz), cz)
	nuke_n = Node3D.new()
	world.add_child(nuke_n)
	nuke_n.global_position = nuke_c
	# Bombe: dunkler Körper, Leitwerk, Rauchspur
	nuke_bomb = Node3D.new()
	world.add_child(nuke_bomb)
	nuke_bomb.global_position = nuke_c + Vector3(-500, 2600, 300)
	var bm := mat(0x3a3d36, 0.5, 0.4)
	var bod := addm(cy(9, 9, 46, 12), bm, 0, 0, 0, nuke_bomb)
	bod.rotation.x = PI / 2
	var nose := addm(sph(9, 12, 8), bm, 0, 0, -23, nuke_bomb)
	nose.scale = Vector3(1, 1, 1.5)
	addm(cy(9.2, 9.2, 3, 12), mat(0xd8b02a, 0.6), 0, 0, -6, nuke_bomb).rotation.x = PI / 2
	for i in 4:
		var f := addm(bx(1.2, 22, 14), bm, 0, 0, 24, nuke_bomb)
		f.rotation.z = i * PI / 2
	var trail := smoke_fx(nuke_bomb, Vector3(0, 0, 26), 40, 0.1)
	trail.lifetime = 3.0
	trail.amount = 120
	nuke_parts.trail = trail
	Sfx.play("siren")
	get_tree().create_timer(0.4).timeout.connect(func():
		if is_instance_valid(self):
			Sfx.play("nuke_fall"))
	# Kino-Look: Spielanzeige weg, schwarze Balken, Titel
	hud.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	var vs := get_viewport().get_visible_rect().size
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(vs.x, vs.y * 0.11)
		bar.position = Vector2(0, 0 if top else vs.y * 0.89)
		cl.add_child(bar)
	var cap := Label.new()
	cap.text = "DIE ZEIT IST UM"
	cap.theme = UI.theme
	cap.add_theme_font_override("font", _cine_font(3))
	cap.add_theme_font_size_override("font_size", int(vs.y * 0.045))
	cap.add_theme_color_override("font_color", Color("#ff4a3a"))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.size = Vector2(vs.x, vs.y * 0.11)
	cap.position = Vector2(0, vs.y * 0.9)
	cl.add_child(cap)
	var skip := Label.new()
	skip.text = "Überspringen: A / Leertaste"
	skip.add_theme_font_size_override("font_size", int(vs.y * 0.018))
	skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	skip.position = Vector2(vs.x * 0.02, vs.y * 0.03)
	cl.add_child(skip)
	nuke_parts.cl = cl

func _nuke_step(dt: float) -> void:
	nuke_t -= dt
	var k := NUKE_T - nuke_t   # Sekunden seit Beginn
	# Überspringen mit Bestätigen / Abbrechen
	if k > 1.5 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel")):
		nuke_t = 0.0
	var fall := 2.6
	if k < fall:
		var q := k / fall
		nuke_bomb.global_position = nuke_c + Vector3(-500.0 * (1.0 - q), 2600.0 * (1.0 - q * q * 0.2) * (1.0 - q) + 10.0, 300.0 * (1.0 - q))
		nuke_bomb.look_at(nuke_c, Vector3(0, 0, 1))
		nuke_bomb.rotate_object_local(Vector3.UP, PI)
	elif not nuke_hit:
		nuke_hit = true
		_nuke_boom()
	if nuke_hit:
		var e := k - fall
		var fb: Node3D = nuke_parts.fb
		# Feuerball wächst schnell, steigt dann auf und wird zum Pilzhut
		var r := 60.0 + 260.0 * (1.0 - exp(-e * 2.2))
		fb.position.y = r * 0.6 + 850.0 * smoothstep(0.3, 5.5, e)
		var core: CPUParticles3D = nuke_parts.core
		core.emission_sphere_radius = r * 0.5
		if e > 2.0:
			core.emitting = false
		(nuke_parts.fire as CPUParticles3D).emission_sphere_radius = r * 0.8
		(nuke_parts.smoke as CPUParticles3D).emission_sphere_radius = r
		if e > 1.6 and not (nuke_parts.cap as CPUParticles3D).emitting:
			(nuke_parts.cap as CPUParticles3D).emitting = true
		(nuke_parts.cap as CPUParticles3D).emission_ring_radius = r * 1.1
		if e > 3.5:
			(nuke_parts.fire as CPUParticles3D).emitting = false
			(nuke_parts.col as CPUParticles3D).initial_velocity_max = 200
		# Druckwelle über den Boden
		var ring: MeshInstance3D = nuke_parts.ring
		var rr := e * 1500.0
		ring.scale = Vector3(rr, 1.0, rr)
		(ring.material_override as StandardMaterial3D).albedo_color.a = clampf(0.75 - e * 0.18, 0.0, 1.0)
		var lt: OmniLight3D = nuke_parts.light
		lt.light_energy = maxf(1.0, 16.0 - e * 3.0)
		post.material.set_shader_parameter("flash", clampf(1.0 - e * 0.9, 0.0, 1.0))
		shake = maxf(shake, maxf(0.0, 22.0 - e * 4.0))
		# Druckwelle erreicht den Spieler: alles fällt um
		if rr > hyp(p.x - nuke_c.x, p.y - nuke_c.z) and p.hp > 0:
			p.hp = 0
			if prun:
				prun.die()
			Sfx.rumble(1.0, 1.0, 900)
	if nuke_t <= 0.0:
		post.material.set_shader_parameter("flash", 0.0)
		end(false, "Atombombe")

func _nuke_boom() -> void:
	nuke_bomb.queue_free()
	(nuke_parts.trail as CPUParticles3D).emitting = false
	Sfx.play("nuke")
	Sfx.rumble(1.0, 1.0, 1500)
	# Feuerball: heller Kern und orange Hülle (additiv), dazu Flammen- und Rauchteilchen.
	# Er steigt auf und zieht dabei die Rauchsäule hinter sich her (Atompilz).
	var fb := Node3D.new()
	nuke_n.add_child(fb)
	nuke_parts.fb = fb
	# greller Kern in den ersten Sekunden
	var core := smoke_fx(fb, Vector3.ZERO, 260, 0, true)
	core.local_coords = true
	core.amount = 50
	core.lifetime = 0.5
	core.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	core.emission_sphere_radius = 40
	core.initial_velocity_min = 0
	core.initial_velocity_max = 30
	core.spread = 180
	var cg := Gradient.new()
	cg.set_color(0, Color(1.0, 1.0, 0.9, 1.0))
	cg.set_color(1, Color(1.0, 0.8, 0.4, 0.0))
	core.color_ramp = cg
	nuke_parts.core = core
	var fire := smoke_fx(fb, Vector3.ZERO, 230, 0, true)
	fire.local_coords = true
	fire.amount = 140
	fire.lifetime = 1.1
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 80
	fire.initial_velocity_min = 20
	fire.initial_velocity_max = 90
	fire.spread = 180
	nuke_parts.fire = fire
	# Rauch rund um den Feuerball, bleibt zurück -> Säule
	var sm := smoke_fx(fb, Vector3.ZERO, 230, 0.4)
	sm.amount = 110
	sm.lifetime = 4.5
	sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = 90
	sm.initial_velocity_min = 5
	sm.initial_velocity_max = 30
	sm.spread = 180
	sm.gravity = Vector3(6, 4, 0)
	nuke_parts.smoke = sm
	# Hut: Rauchring, der nach außen quillt (startet später)
	var cap := smoke_fx(fb, Vector3.ZERO, 300, 0.32)
	cap.amount = 120
	cap.lifetime = 4.0
	cap.emitting = false
	cap.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	cap.emission_ring_axis = Vector3.UP
	cap.emission_ring_radius = 200
	cap.emission_ring_inner_radius = 120
	cap.emission_ring_height = 60
	cap.direction = Vector3(1, 0.3, 0)
	cap.spread = 180
	cap.initial_velocity_min = 60
	cap.initial_velocity_max = 160
	cap.gravity = Vector3(0, -6, 0)
	nuke_parts.cap = cap
	# Säule vom Boden aus
	var col := smoke_fx(nuke_n, Vector3(0, 10, 0), 170, 0.45)
	col.amount = 90
	col.lifetime = 4.0
	col.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	col.emission_sphere_radius = 70
	col.direction = Vector3.UP
	col.spread = 8
	col.initial_velocity_min = 140
	col.initial_velocity_max = 260
	col.gravity = Vector3(0, 10, 0)
	nuke_parts.col = col
	# Druckwellen-Ring über den Boden
	var rm := _glow_add(Color(1.0, 0.85, 0.6, 0.7))
	var ring := addm(tor(1.0, 0.03, 64, 4), rm, 0, 6, 0, nuke_n, false)
	nuke_parts.ring = ring
	# Staubwalze am Boden
	var dust := smoke_fx(nuke_n, Vector3(0, 20, 0), 200, 0.5)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 260
	dust.emission_ring_inner_radius = 80
	dust.emission_ring_height = 10
	dust.direction = Vector3(1, 0.15, 0)
	dust.spread = 180
	dust.initial_velocity_min = 380
	dust.initial_velocity_max = 700
	dust.lifetime = 4.0
	dust.amount = 90
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.65, 0.3)
	lt.omni_range = 7000
	lt.light_energy = 16
	fb.add_child(lt)
	nuke_parts.light = lt
	# alles Lebendige stirbt
	for e in en:
		if e.hp > 0:
			e.hp = 0
			enemy_die(e, (Vector3(e.x, 0, e.y) - Vector3(nuke_c.x, 0, nuke_c.z)).normalized())
	for h in hu:
		if h.hp > 0:
			h.hp = 0
			if h.run:
				h.run.die()

## Kamera der Zwischensequenz: von weit oben auf den Einschlag, dann zurückweichend
func _nuke_cam(dt: float) -> void:
	var k := NUKE_T - nuke_t
	var dir := Vector3(p.x - nuke_c.x, 0, p.y - nuke_c.z)
	if dir.length() < 1.0:
		dir = Vector3(1, 0, 0)
	dir = dir.normalized()
	var back := 1700.0 + 600.0 * clampf((k - 2.6) / 6.0, 0.0, 1.0)
	var pos := nuke_c + dir * back
	pos.y = maxf(nuke_c.y, gh(pos.x, pos.z)) + 520.0 + k * 30.0
	cam.position = pos
	var look := nuke_c + Vector3(0, 300.0, 0)
	if k < 2.6 and is_instance_valid(nuke_bomb):
		look = look.lerp(nuke_bomb.global_position, 0.6)
	elif nuke_parts.has("fb"):
		look = nuke_c + Vector3(0, 250.0 + (nuke_parts.fb as Node3D).position.y * 0.6, 0)
	cam.look_at(look, Vector3.UP)
	cam.fov = 62.0
	cam.far = maxf(cam.far, 8000.0)

## ---------- Senderteil ----------
## Sockel mit Leuchtring, darüber schwebt das Bauteil; eine Lichtsäule zeigt es schon von weitem.
func _build_part() -> void:
	var gy := gh(part_p.x, part_p.y)
	part_n = Node3D.new()
	world.add_child(part_n)
	part_n.position = Vector3(part_p.x, gy, part_p.y)
	var col := Color("#5ad8ff")
	var dark := mat(0x2a2d30, 0.6, 0.5)
	var metal := mat(0x6a6e72, 0.45, 0.7)
	var em := StandardMaterial3D.new()
	em.albedo_color = col
	em.emission_enabled = true
	em.emission = col
	em.emission_energy_multiplier = 3.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e8a33a")
	gold.metallic = 0.8
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color("#e8a33a")
	gold.emission_energy_multiplier = 0.6
	# Sockel: sechseckige Plattform mit Leuchtring und vier Haltestreben
	addm(cy(40, 46, 8, 6), dark, 0, 4, 0, part_n)
	addm(cy(34, 38, 6, 6), metal, 0, 11, 0, part_n)
	addm(tor(36, 1.4, 6, 4), em, 0, 14.5, 0, part_n, false)
	for i in 4:
		var a := i * PI / 2 + PI / 4
		var st := addm(bx(4, 26, 4), dark, cos(a) * 30, 24, sin(a) * 30, part_n)
		st.rotation.z = 0.25 * cos(a)
		st.rotation.x = -0.25 * sin(a)
		addm(sph(2.2, 8, 6), em, cos(a) * 27, 37, sin(a) * 27, part_n, false)
	# Bauteil (je Gebiet eine eigene Form)
	part_core = Node3D.new()
	part_n.add_child(part_core)
	part_core.position.y = 34.0
	match map_i:
		0:
			addm(cy(1.2, 1.6, 34, 8), metal, 0, 6, 0, part_core)
			var dish := addm(sph(11, 16, 8, true), gold, 0, 20, 0, part_core)
			dish.rotation.x = PI * 0.75
			addm(sph(2.4, 8, 6), em, 0, 24, 0, part_core, false)
			addm(bx(12, 6, 12), dark, 0, -9, 0, part_core)
		1:
			for i in 4:
				addm(tor(8.5 - i * 0.4, 2.0, 18, 8), gold, 0, -8 + i * 5, 0, part_core)
			addm(cy(4, 4, 26, 10), em, 0, 0, 0, part_core, false)
		2:
			for i in 3:
				var a := i * TAU / 3
				addm(cy(4, 4, 22, 12), metal, cos(a) * 6.5, 0, sin(a) * 6.5, part_core)
				addm(cy(4.2, 4.2, 2, 12), gold, cos(a) * 6.5, 11, sin(a) * 6.5, part_core)
			addm(sph(3.5, 10, 8), em, 0, 3, 0, part_core, false)
		3:
			addm(bx(18, 12, 12), dark, 0, 0, 0, part_core)
			for i in 5:
				addm(bx(1.2, 14, 13), metal, -8 + i * 4, 0, 0, part_core)
			addm(bx(14, 2, 13), em, 0, 7, 0, part_core, false)
		4:
			addm(cy(6, 6, 22, 16), em, 0, 0, 0, part_core, false)
			addm(sph(6, 16, 8, true), metal, 0, 11, 0, part_core)
			var bot := addm(sph(6, 16, 8, true), metal, 0, -11, 0, part_core)
			bot.rotation.x = PI
			for i in 3:
				addm(tor(6.4, 0.8, 18, 6), gold, 0, -6 + i * 6, 0, part_core)
		_:
			addm(sph(7, 16, 12), em, 0, 0, 0, part_core, false)
			var r1 := addm(tor(11, 1.0, 24, 6), gold, 0, 0, 0, part_core)
			r1.rotation.x = PI / 2
			var r2 := addm(tor(13, 1.0, 24, 6), metal, 0, 0, 0, part_core)
			r2.rotation.z = PI / 2
	# Lichtsäule (von weitem sichtbar) und Licht am Boden
	var pm1 := _glow_add(Color(col, 0.16))
	part_pillar = addm(cy(7, 9, 1800, 12, false), pm1, 0, 900, 0, part_n, false)
	var pm2 := _glow_add(Color(col, 0.05))
	addm(cy(20, 26, 1800, 12, false), pm2, 0, 900, 0, part_pillar, false).position = Vector3.ZERO
	part_pm = [pm1, pm2]
	part_light = OmniLight3D.new()
	part_light.light_color = col
	part_light.omni_range = 240.0
	part_light.light_energy = 3.0
	part_light.position.y = 40.0
	part_light.shadow_enabled = false
	part_n.add_child(part_light)
	_gate_colors()

## ---------- Freigabe des Senderteils ----------
## Wie viele Maschinen-Punkte nötig sind (0 = keine Bedingung, z. B. PvP)
func gate_need() -> int:
	return 0 if pvp else Data.part_need(map_i)

func gate_open() -> bool:
	return pvp or auf == null or auf.done()

## eine Maschine wurde von einem Spieler zerstört (läuft bei allen im Koop gleich, über „die“)
func gate_count(e: Ent) -> void:
	if pvp:
		return
	var was := gate_open()
	gate_pts += int(Data.KILL_PTS.get(e.t, 1))
	if not was and gate_open():
		_gate_unlocked()

func _gate_colors() -> void:
	if part_pillar == null:
		return
	var col := Color("#5ad8ff") if gate_open() else Color("#f2a33a")
	if part_pm.size() == 2:
		part_pm[0].albedo_color = Color(col, 0.16)
		part_pm[1].albedo_color = Color(col, 0.05)
	if not part_gone:
		part_light.light_color = col

func _gate_unlocked() -> void:
	_gate_colors()
	if part_gone or over:
		return
	gate_banner = 5.0
	Sfx.play("fanfare")
	Sfx.rumble(0.4, 0.4, 300)
	fx(p.x, p.y - 40, "Senderteil freigegeben!", "#5ad8ff")

func take_part() -> void:
	if not gate_open():
		part_prog = 0.0
		return
	if co and not auth:
		co.all("pq", [])   # der Gastgeber entscheidet, wer zuerst da war
		part_prog = 0.0
		return
	if co:
		co.part_by(p.id)
		co.ev("pt", [p.id])
	part_taken(p)

## q hat das Senderteil aufgehoben
func part_taken(q: Player) -> void:
	carry = q == p
	q.part = true
	part_gone = true
	part_prog = 0.0
	part_banner = 5.0
	# Bauteil verschwindet vom Sockel, Säule erlischt, Sockel leuchtet rot
	part_core.visible = false
	part_pillar.visible = false
	part_light.light_color = Color("#ff4a3a")
	part_light.light_energy = 1.5
	Sfx.play("fanfare")
	Sfx.rumble(0.6, 0.6, 500)
	shake = maxf(shake, 4.0)
	fx(part_p.x, part_p.y - 30, "Senderteil „%s“!" % Data.PARTS[map_i].n, "#5ad8ff")
	if prun and q == p:
		prun.hit()
	# Alarm: die Wachen und alles in der Nähe jagen jetzt den Läufer
	for e in en:
		if e.hp <= 0 or not auth:
			continue
		var d := hyp(e.x - q.x, e.y - q.y)
		if e.gx >= 0.0 or d < 700.0:
			e.aw = 1.25
			e.lx = q.x; e.ly = q.y
			e.tq = q
			e.st = "hunt"
			e.lost = 0.0
			e.ot = 0.0
	Sfx.play("alert")

## Koop: der Träger ist gefallen, das Teil liegt jetzt dort und kann wieder aufgehoben werden
func part_drop(x: float, y: float) -> void:
	carry = false
	part_gone = false
	part_prog = 0.0
	part_p = Vector2(x, y)
	part_n.position = Vector3(x, gh(x, y), y)
	part_core.visible = true
	part_pillar.visible = true
	part_light.light_color = Color("#5ad8ff")
	for e in en:
		if e.gx >= 0.0:
			e.gx = x
			e.gy = y

## ---------- Sieg: der Sender schickt den Impuls ----------
## Mara zündet in Tiefstadt den Sender. Eine blaue Welle läuft aus der Kartenmitte über das Gebiet,
## jede Maschine, die sie erreicht, fällt aus. Danach wird es hell und still.
## Schrift der Zwischensequenzen: dieselbe wie „TIEFSTADT“ im Menü (Barlow Condensed), gesperrt
func _cine_font(spacing: int, bold := false) -> Font:
	var f := FontVariation.new()
	f.base_font = UI.f_bar_x if bold else UI.f_bar_b
	f.spacing_glyph = spacing
	return f

func start_emp() -> void:
	emp_t = EMP_T
	mv = null
	am = null
	mouse_down = false
	heal_t = 0.0
	at = null
	_mats_fx()
	if hum:
		hum.stop()
	Sfx.hush()
	var c := Vector3(W / 2, gh(W / 2, W / 2), W / 2)
	emp_n = Node3D.new()
	world.add_child(emp_n)
	emp_n.global_position = c
	hud.visible = false
	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	var vs := get_viewport().get_visible_rect().size
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.size = Vector2(vs.x, vs.y * 0.11)
		bar.position = Vector2(0, 0 if top else vs.y * 0.89)
		cl.add_child(bar)
	var cap := Label.new()
	cap.theme = UI.theme
	cap.add_theme_font_override("font", _cine_font(3))
	cap.add_theme_font_size_override("font_size", int(vs.y * 0.04))
	cap.add_theme_color_override("font_color", Color("#e8a33a"))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.size = Vector2(vs.x, vs.y * 0.11)
	cap.position = Vector2(0, vs.y * 0.89)
	cl.add_child(cap)
	var big := Label.new()
	big.theme = UI.theme
	big.add_theme_font_override("font", _cine_font(6, true))
	big.add_theme_font_size_override("font_size", int(vs.y * 0.075))
	big.add_theme_color_override("font_color", Color("#f2c46b"))
	big.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	big.add_theme_constant_override("shadow_outline_size", 12)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.size = Vector2(vs.x, vs.y * 0.12)
	big.position = Vector2(0, vs.y * 0.36)
	big.text = "DIE MASCHINEN SCHWEIGEN"
	big.modulate.a = 0.0
	cl.add_child(big)
	var sub := Label.new()
	sub.theme = UI.theme
	sub.add_theme_font_override("font", _cine_font(2))
	sub.add_theme_font_size_override("font_size", int(vs.y * 0.034))
	sub.add_theme_color_override("font_color", Color("#efe8da"))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub.add_theme_constant_override("shadow_outline_size", 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(vs.x, vs.y * 0.06)
	sub.position = Vector2(0, vs.y * 0.49)
	sub.text = "Du erreichst Rang %d" % (Data.rank() + 1)
	sub.modulate.a = 0.0
	cl.add_child(sub)
	var skip := Label.new()
	skip.text = "Überspringen: A / Leertaste"
	skip.add_theme_font_size_override("font_size", int(vs.y * 0.018))
	skip.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	skip.position = Vector2(vs.x * 0.02, vs.y * 0.03)
	cl.add_child(skip)
	emp_fx = {"cl": cl, "cap": cap, "big": big, "sub": sub, "c": c, "boom": false, "calm": false, "sun0": sun.light_color, "sune0": sun.light_energy}
	cap.text = "TIEFSTADT · PROJEKT PROMETHEUS IST KOMPLETT"
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(self):
			Sfx.play("emp_charge"))

func _emp_boom() -> void:
	var c: Vector3 = emp_fx.c
	Sfx.play("emp_blast")
	Sfx.rumble(1.0, 1.0, 1400)
	var col := Color("#5ad8ff")
	# Lichtsäule aus dem Boden (der Impuls kommt von unten, aus Tiefstadt)
	var pil := addm(cy(30, 60, 3000, 16, false), _glow_add(Color(0.75, 0.95, 1.0, 0.6)), 0, 1500, 0, emp_n, false)
	emp_fx.pil = pil
	# Welle: leuchtender Ring am Boden und eine durchscheinende Kuppel
	var ring := addm(tor(1.0, 0.025, 96, 4), _glow_add(Color(col, 0.9)), 0, 12, 0, emp_n, false)
	emp_fx.ring = ring
	var dm := _glow_add(Color(0.45, 0.8, 1.0, 0.16))
	var dome := addm(sph(1.0, 48, 16, true), dm, 0, 0, 0, emp_n, false)
	emp_fx.dome = dome
	# Funken am Boden entlang der Welle
	var spk := smoke_fx(emp_n, Vector3(0, 20, 0), 90, 0, true)
	spk.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	spk.emission_ring_axis = Vector3.UP
	spk.emission_ring_radius = 10
	spk.emission_ring_inner_radius = 0
	spk.emission_ring_height = 10
	spk.amount = 160
	spk.lifetime = 0.7
	spk.direction = Vector3.UP
	spk.spread = 40
	spk.initial_velocity_min = 80
	spk.initial_velocity_max = 260
	spk.gravity = Vector3(0, -300, 0)
	var sg := Gradient.new()
	sg.set_color(0, Color(0.85, 0.97, 1.0, 1.0))
	sg.set_color(1, Color(0.3, 0.6, 1.0, 0.0))
	spk.color_ramp = sg
	emp_fx.spk = spk
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.omni_range = 6000
	lt.light_energy = 12
	lt.position.y = 300
	emp_n.add_child(lt)
	emp_fx.light = lt

func _emp_step(dt: float) -> void:
	emp_t -= dt
	var k := EMP_T - emp_t
	if k > 1.5 and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel")):
		emp_t = 0.0
	var cap: Label = emp_fx.cap
	var c: Vector3 = emp_fx.c
	# Aufladen: Scheinwerfer der Maschinen flackern
	if k < 4.2:
		if k > 2.0:
			cap.text = "AION HAT DEN ORT GEFUNDEN · MARA LEGT DEN HEBEL UM"
			for e in en:
				if e.hp > 0 and e.cone:
					e.cone.visible = randf() < 0.6
		shake = maxf(shake, k * 0.8)
	elif not emp_fx.boom:
		emp_fx.boom = true
		cap.text = "DER IMPULS LÄUFT UM DIE WELT"
		_emp_boom()
	if emp_fx.boom:
		var e2 := k - 4.2
		var rr := e2 * 700.0
		var ring: MeshInstance3D = emp_fx.ring
		ring.scale = Vector3(rr, 1.0, rr)
		(ring.material_override as StandardMaterial3D).albedo_color.a = clampf(1.3 - e2 * 0.22, 0.0, 1.0)
		var dome: MeshInstance3D = emp_fx.dome
		dome.scale = Vector3(rr, rr * 0.35, rr)
		(dome.material_override as StandardMaterial3D).albedo_color.a = 0.16 * (1.0 - smoothstep(3.0, 5.0, e2))
		var spk: CPUParticles3D = emp_fx.spk
		spk.emission_ring_radius = maxf(10.0, rr)
		spk.emission_ring_inner_radius = maxf(0.0, rr - 40.0)
		spk.amount = 160
		if e2 > 4.5:
			spk.emitting = false
		var pil: MeshInstance3D = emp_fx.pil
		(pil.material_override as StandardMaterial3D).albedo_color.a = clampf(0.6 - e2 * 0.25, 0.0, 1.0)
		var lt: OmniLight3D = emp_fx.light
		lt.light_energy = maxf(0.0, 12.0 - e2 * 4.0)
		post.material.set_shader_parameter("flash", clampf(0.9 - e2 * 1.2, 0.0, 1.0))
		shake = maxf(shake, maxf(0.0, 10.0 - e2 * 3.0))
		# Jede Maschine, die die Welle erreicht, fällt aus
		for e in en:
			if e.hp > 0 and hyp(e.x - c.x, e.y - c.z) < rr:
				e.hp = 0
				var dir := (Vector3(e.x, 0, e.y) - Vector3(c.x, 0, c.z)).normalized()
				enemy_die(e, dir if dir.length() > 0.1 else Vector3.RIGHT)
				if e.cone:
					e.cone.visible = false
		_spots()
		# Stille, dann wird es hell und warm
		if e2 > 4.0:
			var q := smoothstep(4.0, 8.0, e2)
			sun.light_color = (emp_fx.sun0 as Color).lerp(Color("#ffd9a0"), q)
			sun.light_energy = lerpf(emp_fx.sune0, maxf(emp_fx.sune0, 2.4), q)
			cap.text = "ZUM ERSTEN MAL SEIT ZEHN JAHREN IST ES STILL"
		if e2 > 5.0 and not emp_fx.calm:
			emp_fx.calm = true
			Sfx.play("fanfare")
		var big: Label = emp_fx.big
		var sub: Label = emp_fx.sub
		big.modulate.a = smoothstep(5.0, 6.2, e2)
		sub.modulate.a = smoothstep(6.0, 7.2, e2)
		if e2 > 6.5:
			cap.text = "„AION-KERN 0,001 % AKTIV · NEUSTARTSEQUENZ VORBEREITET“"
	if emp_t <= 0.0:
		post.material.set_shader_parameter("flash", 0.0)
		for e in en:
			if e.hp > 0:
				e.hp = 0
		won = true
		end(true, "Sieg")

## Kamera: hoch über dem Gebiet, langsam kreisend, zur Welle hin absenkend
func _emp_cam(dt: float) -> void:
	var k := EMP_T - emp_t
	var c: Vector3 = emp_fx.c
	var a := 0.6 + k * 0.05
	var dist := 2300.0 + 500.0 * smoothstep(4.0, 9.0, k) - 900.0 * smoothstep(10.0, 16.0, k)
	var pos := c + Vector3(cos(a) * dist, 0, sin(a) * dist)
	pos.y = maxf(c.y, gh(pos.x, pos.z)) + 950.0 - 450.0 * smoothstep(9.0, 16.0, k)
	cam.position = pos
	cam.look_at(c + Vector3(0, 120.0, 0), Vector3.UP)
	cam.fov = 62.0
	cam.far = maxf(cam.far, 8000.0)

## Extraktion: Lichtsäule über dem Ausgang, die Figur leuchtet auf, hebt ab und
## löst sich in einem Lichtblitz auf; danach der Ergebnisbildschirm.
func start_beam(L: Lift) -> void:
	if beam_t > 0.0 or over:
		return
	beam_t = BEAM_T
	beam_bp = 0.0
	at = null
	heal_t = 0.0
	mv = null
	am = null
	mouse_down = false
	_mats_fx()
	var col := Data.hexcol(0x6ff5e0)
	beam_n = Node3D.new()
	beam_n.position = Vector3(p.x, gh(p.x, p.y), p.y)
	world.add_child(beam_n)
	var outer := StandardMaterial3D.new()
	outer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	outer.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer.disable_fog = true
	outer.albedo_color = Color(col, 0.0)
	var inner := outer.duplicate() as StandardMaterial3D
	inner.albedo_color = Color(1, 1, 1, 0.0)
	var o := addm(cy(24, 24, 1400, 24, false), outer, 0, 700, 0, beam_n, false)
	var i2 := addm(cy(7, 7, 1400, 16, false), inner, 0, 700, 0, beam_n, false)
	var ring := addm(tor(34, 3, 40, 6), outer, 0, 2, 0, beam_n, false)
	ring.scale = Vector3(1, 0.25, 1)
	beam_m = [outer, inner, o, i2, ring]
	# aufsteigende Lichtfunken
	var c := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.0)
	q.material = _fire_m
	c.mesh = q
	c.amount = 90
	c.lifetime = 1.4
	c.local_coords = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	c.emission_ring_axis = Vector3.UP
	c.emission_ring_radius = 26.0
	c.emission_ring_inner_radius = 4.0
	c.emission_ring_height = 6.0
	c.direction = Vector3.UP
	c.spread = 4
	c.gravity = Vector3(0, 160, 0)
	c.initial_velocity_min = 40
	c.initial_velocity_max = 120
	var g2 := Gradient.new()
	g2.set_color(0, Color(0.85, 1.0, 0.98, 1.0))
	g2.set_color(1, Color(0.2, 0.95, 0.85, 0.0))
	c.color_ramp = g2
	beam_n.add_child(c)
	# Figur aufleuchten lassen
	beam_ov = StandardMaterial3D.new()
	beam_ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_ov.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_ov.albedo_color = Color(col, 0.0)
	var ms: Array = []
	_meshes(pm, ms, null)
	for m in ms:
		m.material_overlay = beam_ov
	Sfx.play("beep")
	Sfx.play_at(self, "heal", Vector3(p.x, 40, p.y), 1.0)
	if hum:
		hum.stop()

func _beam_step(dt: float) -> void:
	beam_t -= dt
	var k := clampf(1.0 - beam_t / BEAM_T, 0.0, 1.0)
	var col := Data.hexcol(0x6ff5e0)
	var outer: StandardMaterial3D = beam_m[0]
	var inner: StandardMaterial3D = beam_m[1]
	# Säule fährt herunter und wird heller
	var grow := smoothstep(0.0, 0.25, k)
	outer.albedo_color = Color(col, 0.16 * grow + 0.14 * smoothstep(0.7, 1.0, k))
	inner.albedo_color = Color(1, 1, 1, 0.3 * grow + 0.3 * smoothstep(0.7, 1.0, k))
	(beam_m[2] as Node3D).scale = Vector3(1.0 + 0.15 * sin(t * 18.0), grow, 1.0 + 0.15 * sin(t * 18.0))
	(beam_m[2] as Node3D).position.y = 1400 - 700 * grow
	(beam_m[3] as Node3D).scale = Vector3(1, grow, 1)
	(beam_m[3] as Node3D).position.y = 1400 - 700 * grow
	(beam_m[4] as Node3D).scale = Vector3(1.0 + k * 0.8, 0.25, 1.0 + k * 0.8)
	# Figur: leuchtet auf, hebt ab, wird schmal und verschwindet
	beam_ov.albedo_color = Color(col.lerp(Color.WHITE, k), minf(0.95, k * 1.4))
	jz = 60.0 * smoothstep(0.35, 1.0, k)
	var sq := 1.0 - smoothstep(0.75, 0.97, k)
	pm.scale = Vector3(maxf(0.02, sq), 1.0 + 0.6 * smoothstep(0.75, 1.0, k), maxf(0.02, sq))
	post.material.set_shader_parameter("flash", smoothstep(0.82, 1.0, k) * 0.9)
	# Ton und Vibration steigern sich
	beam_bp -= dt
	if beam_bp <= 0.0:
		beam_bp = lerpf(0.3, 0.07, k)
		Sfx.play("beep")
		Sfx.rumble(0.15 + 0.5 * k, 0.1 + 0.6 * k, 70)
	if beam_t <= 0.0:
		pm.visible = false
		if co:
			co.me_out(1, "")
			return
		if carry and Data.parts_found() >= Data.PARTS.size() - 1:
			start_emp()
		else:
			end(true)

## Ausgang als Maschine: Aufzug mit Gittertürmen, Seilrolle, Motorhaus, Warnlampen und
## Steuerpult; Notluke als Bunkerluke mit Handrad. Farben und Bewuchs passend zum Gebiet.
func _lift_mesh(L: Lift, gn: Node3D, metal: Material, dark: Material) -> void:
	var biome: String = M.get("biome", "temperate")
	var conc := mat({"snow": 0xa4a8ad, "desert": 0xb49e78, "jungle": 0x6c7262}.get(biome, 0x86827a), 0.9)
	var paint := mat({"snow": 0xb8452e, "desert": 0xa8874a, "jungle": 0x6f7a3a}.get(biome, 0xc29a36), 0.55, 0.35)
	var rust := mat(0x6e4430, 0.9, 0.2)
	var steel := mat(0x4a4d50, 0.5, 0.7)
	var yel := mat(0xe0b12b, 0.6)
	var blk := mat(0x1e1d1b, 0.8)
	var x := L.x
	var z := L.y
	var g := Node3D.new()
	g.position = Vector3(x, 0, z)
	gn.add_child(g)
	var A := func(mesh: Mesh, m: Material, px: float, py: float, pz: float, cast := true) -> MeshInstance3D:
		return addm(mesh, m, px, py, pz, g, cast)
	if L.t == "luke":
		# Betonkragen mit Warnstreifen
		A.call(cy(40, 47, 10, 8), conc, 0, 5, 0)
		for i in 16:
			var a := i / 16.0 * TAU
			var st: MeshInstance3D = A.call(bx(14, 1.2, 6), yel if i % 2 == 0 else blk, cos(a) * 36, 10.4, sin(a) * 36, false)
			st.rotation.y = -a + PI / 2
		# Stahlluke mit Rand, Handrad und Scharnier
		A.call(cy(27, 29, 5, 20), steel, 0, 12, 0)
		A.call(tor(28, 1.8, 24, 6), metal, 0, 14.5, 0)
		var lid: MeshInstance3D = A.call(flat(sph(24, 16, 4, true)), steel, 0, 14.5, 0)
		lid.scale = Vector3(1, 0.18, 1)
		A.call(tor(11, 1.4, 20, 6), paint, 0, 22, 0)
		for i in 4:
			var sp: MeshInstance3D = A.call(bx(22, 1.6, 1.6), paint, 0, 22, 0)
			sp.rotation.y = i * PI / 4
		A.call(cy(3, 3, 4, 10), dark, 0, 21, 0)
		A.call(bx(10, 7, 16), rust, -31, 14, 0)
		A.call(cy(2.2, 2.2, 18, 8), metal, -34, 17, 0).rotation.x = PI / 2
		# Lüftungsrohre mit Hauben
		for q in [[28.0, -26.0], [24.0, 30.0]]:
			A.call(cy(4, 4.5, 34, 10), rust, q[0], 17, q[1])
			A.call(cy(7, 5, 5, 10), steel, q[0], 36, q[1])
			A.call(tor(4.6, 0.8, 12, 4), dark, q[0], 26, q[1])
		# Lampenmast
		A.call(cy(1.8, 2.2, 56, 8), steel, -26, 28, -28)
		A.call(tor(5.5, 0.7, 12, 4), dark, -26, 58, -28)
		A.call(sph(4.5, 12, 8), L.bc, -26, 58, -28, false)
		if biome == "snow":
			A.call(flat(sph(30, 10, 3, true)), mat(0xf2f5f8, 0.9), 6, 10, 0).scale = Vector3(1.4, 0.12, 1.2)
		_label(L.n, Vector3(x, 80 + gn.position.y, z))
		return
	# ---- Aufzug ----
	# Fundament und Plattform mit Warnstreifen
	A.call(cy(70, 76, 5, 8), conc, 0, 2.5, 0)
	A.call(cy(56, 56, 2, 24), steel, 0, 5.5, 0)
	for i in 28:
		var a := i / 28.0 * TAU
		var st: MeshInstance3D = A.call(bx(12, 1.4, 7), yel if i % 2 == 0 else blk, cos(a) * 63, 5.4, sin(a) * 63, false)
		st.rotation.y = -a + PI / 2
	for k in [-36.0, -18.0, 0.0, 18.0, 36.0]:
		A.call(bx(104, 1.6, 2.2), dark, 0, 6.8, k)
		A.call(bx(2.2, 1.6, 104), dark, k, 6.8, 0)
	# Geländer an zwei Seiten
	for sgn in [-1.0, 1.0]:
		A.call(bx(3, 26, 3), paint, sgn * 50, 19, -50)
		A.call(bx(3, 26, 3), paint, sgn * 50, 19, 50)
		A.call(bx(2, 2, 100), paint, sgn * 50, 31, 0)
		A.call(bx(2, 2, 100), paint, sgn * 50, 20, 0)
	# Gittertürme an den Ecken
	var TH := 160.0
	for q in [[-50.0, -50.0], [50.0, -50.0], [-50.0, 50.0], [50.0, 50.0]]:
		var cx: float = q[0]
		var cz: float = q[1]
		var o := 5.0
		var rails := [Vector2(cx - o, cz - o), Vector2(cx + o, cz - o), Vector2(cx + o, cz + o), Vector2(cx - o, cz + o)]
		for r in rails:
			A.call(bx(2.4, TH + 6, 2.4), paint, r.x, TH / 2 + 7, r.y)
		var yy := 14.0
		var side := 0
		while yy < TH:
			var a2: Vector2 = rails[side % 4]
			var b2: Vector2 = rails[(side + 1) % 4]
			_seg(Vector3(a2.x, yy, a2.y), Vector3(b2.x, yy + 18, b2.y), 1.4, paint, g, false)
			A.call(bx(o * 2, 1.4, 1.4) if side % 2 == 0 else bx(1.4, 1.4, o * 2), paint, cx, yy, cz, false)
			yy += 18.0
			side += 1
		A.call(bx(o * 2 + 4, 3, o * 2 + 4), steel, cx, TH + 11, cz)
		# Warnlampe mit Schutzkorb
		A.call(sph(3.6, 12, 8), L.bc, cx, TH + 17, cz, false)
		A.call(tor(4.2, 0.6, 12, 4), dark, cx, TH + 17, cz, false)
	# Kopfträger, Seilrolle, Seile
	for sgn in [-1.0, 1.0]:
		A.call(bx(110, 6, 6), paint, 0, TH + 8, sgn * 50)
		A.call(bx(6, 6, 110), paint, sgn * 50, TH + 8, 0)
	A.call(bx(110, 7, 8), steel, 0, TH + 8, 0)
	var wheel: MeshInstance3D = A.call(tor(15, 2.6, 24, 6), dark, 0, TH - 4, 0)
	wheel.rotation.x = PI / 2
	A.call(cy(3, 3, 10, 10), metal, 0, TH - 4, 0).rotation.x = PI / 2
	for i in 4:
		var sp: MeshInstance3D = A.call(bx(28, 1.6, 1.6), steel, 0, TH - 4, 0)
		sp.rotation.z = i * PI / 4
	for q in [[-36.0, -36.0], [36.0, -36.0], [-36.0, 36.0], [36.0, 36.0]]:
		_seg(Vector3(q[0] * 0.15, TH - 6, q[1] * 0.15), Vector3(q[0], 8, q[1]), 0.9, blk, g, false)
		A.call(cy(2.4, 2.4, 3, 8), steel, q[0], 8, q[1])
	# Motorhaus mit Auspuff und Lüftergitter
	A.call(bx(34, 20, 24), steel, -30, TH + 21, 0)
	A.call(bx(35, 3, 25), paint, -30, TH + 28, 0)
	A.call(bx(1, 10, 14), dark, -12.6, TH + 20, 0)
	for k in [-4.0, 0.0, 4.0]:
		A.call(bx(1.2, 1.2, 14), metal, -12, TH + 20 + k, 0)
	A.call(cy(2.4, 2.4, 22, 8), rust, -42, TH + 40, -8)
	A.call(cy(3.2, 2.4, 3, 8), dark, -42, TH + 52, -8)
	# Steuerpult mit Bildschirm (zeigt den Zustand) und Kabel zur Plattform
	A.call(bx(14, 34, 12), steel, 82, 17, 34)
	var scr: MeshInstance3D = A.call(bx(1.4, 9, 9), L.mat, 75, 30, 34, false)
	scr.rotation.z = 0.35
	A.call(bx(15, 3, 13), paint, 82, 35, 34)
	A.call(sph(1.6, 8, 6), L.bc, 76, 22, 30, false)
	A.call(bx(3, 3, 3), mat(0xc83a2a, 0.6), 76, 22, 38)
	_seg(Vector3(80, 2, 34), Vector3(60, 2, 22), 1.6, blk, g, false)
	_seg(Vector3(60, 2, 22), Vector3(46, 10, 12), 1.6, blk, g, false)
	# Kabeltrommel und Kisten daneben
	var drum: MeshInstance3D = A.call(cy(9, 9, 8, 14), rust, -76, 9, 46)
	drum.rotation.x = PI / 2
	A.call(cy(5, 5, 9, 10), blk, -76, 9, 46).rotation.x = PI / 2
	A.call(bx(16, 12, 14), mat(0x5a5a3a, 0.9), -80, 6, -46)
	# Gebietsdetails
	match biome:
		"snow":
			var sn := mat(0xf2f5f8, 0.9)
			for sgn in [-1.0, 1.0]:
				A.call(bx(112, 2.5, 8), sn, 0, TH + 12.5, sgn * 50)
				A.call(bx(8, 2.5, 112), sn, sgn * 50, TH + 12.5, 0)
			A.call(bx(36, 2.5, 26), sn, -30, TH + 31, 0)
			A.call(flat(sph(30, 10, 3, true)), sn, 58, 8, -60).scale = Vector3(1.6, 0.25, 1.0)
		"desert":
			var sd := mat(0xd8bd88, 1.0)
			for q in [[64.0, -40.0, 1.6], [-50.0, 66.0, 1.2], [-70.0, -30.0, 1.0]]:
				A.call(flat(sph(26, 10, 3, true)), sd, q[0], 4, q[1]).scale = Vector3(q[2], 0.35, 1.0)
		"jungle":
			var vn := mat(0x3f6a2a, 0.9)
			for q in [[-50.0, -50.0], [50.0, 50.0], [50.0, -50.0]]:
				for k in 3:
					var y0 := 30.0 + k * 40.0
					_seg(Vector3(q[0] - 6, y0, q[1] - 6), Vector3(q[0] + 6, y0 + 34, q[1] + 6), 2.0, vn, g, false)
				A.call(flat(sph(10, 8, 4)), vn, q[0], 12, q[1]).scale = Vector3(1.4, 0.8, 1.4)
	_label(L.n, Vector3(x, TH + 60 + gn.position.y, z))

## Echte Lichtflecken am Boden für die nächsten Suchscheinwerfer (wenige, wegen der Leistung)
func _spots() -> void:
	var n := 4 if ultra else 2
	if spots.is_empty():
		for i in n:
			var s := SpotLight3D.new()
			s.shadow_enabled = hi
			s.shadow_blur = 1.5
			s.light_volumetric_fog_energy = 0.7
			s.light_energy = 0.0
			s.spot_attenuation = 0.6
			s.spot_angle_attenuation = 1.6
			s.light_specular = 0.0
			world.add_child(s)
			spots.append(s)
	var list: Array = []
	for e in en:
		if e.node and e.cone and e.hp > 0:
			var d := dist_p(e)
			if d < 1100.0:
				list.append([d, e])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for i in spots.size():
		var s := spots[i]
		if i >= list.size():
			s.visible = false
			continue
		var e: Ent = list[i][1]
		var pv: Node3D = e.cone.get_parent()
		var ch: float = e.cone_m.get_shader_parameter("len")
		var rr: float = (e.cone.mesh as CylinderMesh).bottom_radius
		s.visible = true
		s.global_transform = Transform3D(pv.global_basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2), pv.global_position)
		s.spot_range = ch * 1.5
		s.spot_angle = rad_to_deg(atan(rr / ch)) * 1.1
		var c: Color = e.cone_m.get_shader_parameter("col")
		s.light_color = c
		s.light_energy = (7.0 if e.st == "hunt" else 4.5) * (1.0 - smoothstep(800.0, 1100.0, float(list[i][0])))

## Trümmer und Wracks pro Bild bewegen
func _debris(dt: float) -> void:
	var keep: Array[Deb] = []
	for d in debs:
		if not is_instance_valid(d.node):
			continue
		d.life -= dt
		if d.smoke_t > 0:
			d.smoke_t -= dt
			if d.smoke_t <= 0:
				for c in d.sm:
					if is_instance_valid(c):
						c.emitting = false
			elif d.smoke_t < 18.0 and d.sm.size() > 1 and is_instance_valid(d.sm[1]):
				d.sm[1].emitting = false
		if d.life <= 0:
			d.node.queue_free()
			continue
		if d.life < 1.0:
			d.node.scale = Vector3.ONE * maxf(0.01, d.life)
		if not d.rest:
			d.v.y -= 620.0 * dt
			d.node.position += d.v * dt
			d.node.rotation += d.w * dt
			var gy := gh(d.node.position.x, d.node.position.z) + d.off
			if d.node.position.y <= gy:
				d.node.position.y = gy
				if d.boom:
					d.boom = false
					var q := d.node.position
					spark(q.x, q.z, 0xff7a2a, 16, 4)
					Sfx.play_at(self, "boom", q, 0.6)
					var dd := hyp(q.x - p.x, q.z - p.y)
					if dd < 500 and Sfx.pad_on:
						Sfx.rumble(0.3 * (1 - dd / 500), 0.4 * (1 - dd / 500), 160)
				if absf(d.v.y) > 120:
					d.v = Vector3(d.v.x * 0.35, -d.v.y * 0.25, d.v.z * 0.35)
					d.w *= 0.4
				else:
					d.rest = true
		keep.append(d)
	debs = keep

func spark(x: float, z: float, col: int, n := 6, y := 26.0) -> void:
	if not _sp_m.has(col):
		_sp_m[col] = glow(col, 2.5)
	for i in n:
		var pt := Part.new()
		pt.node = MeshInstance3D.new()
		pt.node.mesh = _bm_sp
		pt.node.material_override = _sp_m[col]
		pt.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pt.node.position = Vector3(x, y + gh(x, z), z)
		world.add_child(pt.node)
		pt.vx = rnd(-120, 120); pt.vy = rnd(40, 200); pt.vz = rnd(-120, 120); pt.life = rnd(0.25, 0.5)
		parts.append(pt)

func _name_txt(h: Ent) -> String:
	if not h.rev:
		return "Läufer ?"
	return ("✓ " if h.disp == "freund" else "× ") + h.n

# ---------- Darstellung pro Bild ----------
func _draw3d(dt: float) -> void:
	var on := strom().on
	var ca := cos(p.ang)
	var sa := sin(p.ang)
	p.jz = jz
	p.el = el
	var vw := view_p()
	var rc := rig_c()
	var vs := get_viewport().get_visible_rect().size
	var gp := gh(p.x, p.y)
	var gv := gh(vw.x, vw.y)
	cam.position = rc.cam + Vector3(0, gv, 0)
	cam.position.y = maxf(cam.position.y, gh(cam.position.x, cam.position.z) + 6.0)
	var tgt: Vector3 = rc.pv + rc.dir * 200.0 + Vector3(0, gv, 0)
	if not cam.position.is_equal_approx(tgt):
		cam.look_at(tgt, Vector3.UP)
	var fv: float = (78.0 if vs.x < vs.y else 62.0) * (1 - cur_w().zoom * ads) * (1 + 0.08 * sp2)
	cam.fov = fv
	if emp_n != null:
		_emp_cam(dt)
	elif nuke_n != null and vw == p:
		_nuke_cam(dt)
	elif beam_t > 0.0 or (beam_n != null and (over or p.out == 1) and vw == p):
		# Hochbeamen: Kamera fährt zurück und kreist langsam um die Lichtsäule
		var kb := clampf(1.0 - beam_t / BEAM_T, 0.0, 1.0)
		var bc := beam_n.position
		var a := PI + kb * 0.7
		cam.position = bc + Vector3(cos(a) * (170.0 + 40.0 * kb), 95.0 + 70.0 * kb, sin(a) * (170.0 + 40.0 * kb))
		cam.look_at(bc + Vector3(0, 40.0 + 50.0 * kb, 0), Vector3.UP)
		cam.fov = 60.0
	if shake > 0:
		var k := shake * 0.35
		cam.position += Vector3(rnd(-k, k), rnd(-k, k), rnd(-k, k))
		shake = maxf(0, shake - dt * 30)
	# Summen der nächsten Drohne
	if hum and hum.playing:
		var nd := 1e9
		var ne: Ent = null
		for e in en:
			if e.t == "d":
				var d := hyp3(e.x - p.x, e.y - p.y, e.h - 40)
				if d < nd:
					nd = d
					ne = e
		var v := 0.0 if (paused or ne == null or over) else 0.14 * pow(maxf(0, 1 - nd / 480), 2)
		hum.volume_db = linear_to_db(maxf(0.0001, v / 0.14 * 0.5))
		if ne:
			hum.global_position = Vector3(ne.x, ne.h + gh(ne.x, ne.y), ne.y)
	# Spielfigur
	var mvd := hyp(p.x - lpx, p.y - lpy)
	var fx2 := (p.x - lpx) * ca + (p.y - lpy) * sa
	lpx = p.x
	lpy = p.y
	sp2 += ((1.0 if spr else 0.0) - sp2) * minf(1, dt * 6)
	cr += ((1.0 if p.crouch else 0.0) - cr) * minf(1, dt * 8)
	pv_speed += ((mvd / maxf(dt, 0.001)) - pv_speed) * minf(1, dt * 12)
	prun.update(pv_speed, fx2, spr, cr, 0.0 if spr else 1.0, dt)
	pm.position = Vector3(p.x, gp + jz + el, p.y)
	var air_goal := (jz + (fall_top - pa if falling else 0.0)) / 5.0 if jv != 0.0 or jz > 0.0 or falling else 0.0
	air_a += (clampf(air_goal, 0.0, 1.0) - air_a) * minf(1.0, dt * 14.0)
	prun.set_air(air_a)
	pm.rotation.y = -p.ang
	prun.set_hit(p.hit > 0)
	# Heilen: grüner Schimmer am Bildrand, grünes Leuchten der Figur, aufsteigende Funken
	heal_fx = 1.0 if heal_t > 0 else maxf(0.0, heal_fx - dt * 2.0)
	var hp2 := heal_fx * (0.75 + 0.25 * sin(t * 9.0))
	post.material.set_shader_parameter("heal", hp2)
	prun.body.set_shader_parameter("emission", Color(0.3, 1.0, 0.5))
	prun.body.set_shader_parameter("emission_energy", hp2 * 0.28)
	if heal_ps == null:
		heal_ps = _heal_particles()
		pm.add_child(heal_ps)
	heal_ps.emitting = heal_t > 0
	post.material.set_shader_parameter("hurt", clampf(dmg_f * 2.2 + ((0.2 + 0.15 * maxf(0.0, sin(t * 6.5))) if p.hp / p.mx < 0.3 else 0.0), 0.0, 1.0))
	flash -= dt
	mf.visible = flash > 0
	pl.light_energy = 2.5 if flash > 0 else 0.0
	# Kisten
	for c in crates:
		if c.node == null:
			_crate_mesh(c)
			_lod(c.node)
		if c.open and not c.done:
			c.done = true
			if c.lid:
				c.lid.position = Vector3(-8, 17, 0)
				c.lid.rotation.z = 0.9
				c.st.material_override = G.sOff
			else:
				c.node.scale.y = 0.45
				c.st.visible = false
	# Ausgänge
	for L in lifts:
		var ok := avail(L)
		var col := Data.hexcol(0x3fd0b8 if ok else (0xf2c94c if L.t == "zeit" else 0x6b655a))
		L.mat.albedo_color = col
		L.bm.albedo_color = Color(col, (0.22 + sin(t * 3) * 0.05) if ok else 0.05)
		L.bc.emission = col
	if mast_l:
		mast_l.emission = Data.hexcol(0xff2a1a if sin(t * 4) > 0 else 0x300606)
	if on and not g_on:
		g_on = true
		gm.emission = Data.hexcol(0xffd24a)
		gm.emission_energy_multiplier = 2.0
	# Ernter
	for e in en:
		if e.node == null:
			_enemy_mesh(e)
			_lod(e.node)
		var hunt := e.st == "hunt"
		var mv := clampf(hyp(e.vx, e.vy) / (60.0 if e.t == "d" else maxf(e.spd * 0.9, 1.0)), 0.0, 1.0)
		if e.t == "t":
			e.node.position = Vector3(e.x, e.h + gh(e.x, e.y), e.y)
			e.node.rotation.y = 0.0
			e.aim.rotation.y = -e.fa
			e.aim.rotation.z = -0.06 if hunt else 0.0
		elif e.t == "w" or e.t == "b":
			e.node.position = Vector3(e.x, e.h + gh(e.x, e.y), e.y)
			var ph2 := t * (6.5 if e.t == "w" else 3.4)
			var body: Node3D = e.legs[0]
			body.position.y = absf(sin(ph2)) * (1.6 if e.t == "w" else 3.0) * mv
			body.rotation.z = (-0.06 if hunt else 0.0) + sin(ph2 * 2.0) * 0.015 * mv
			for li in range(1, e.legs.size()):
				var l: Node3D = e.legs[li]
				var lp := ph2 + float(l.get_meta("ph"))
				l.rotation.z = sin(lp) * 0.32 * mv
				l.rotation.x = -float(l.get_meta("sz")) * maxf(0.0, cos(lp)) * 0.22 * mv
		else:
			e.node.position = Vector3(e.x, e.h + sin(t * 3 + e.x * 0.01) * 3 + gh(e.x, e.y), e.y)
			for r in e.rot:
				r.rotation.y += dt * 40
			var hull: Node3D = e.legs[0]
			hull.rotation.z = -0.14 * mv - (0.08 if hunt else 0.0)
			hull.rotation.x = sin(t * 2.1 + e.y * 0.01) * 0.05
		if e.t != "t":
			e.node.rotation.y = -e.fa
		var col := 0xff2a1a if hunt else (0xffc21a if (e.st == "sus" or e.st == "search") else 0x5ad8ff)
		e.em.emission = Data.hexcol(col)
		e.cone_m.set_shader_parameter("col", Data.hexcol(col))
		e.cone_m.set_shader_parameter("strength", 0.5 if hunt else 0.32)
		# Scheinwerfer schwenkt beim Absuchen langsam hin und her
		if e.cone:
			var pv: Node3D = e.cone.get_parent()
			var sw := 0.0
			if e.st == "patrol":
				sw = sin(t * 0.7 + e.x * 0.013) * 0.38
			elif e.st == "search" or e.st == "sus":
				sw = sin(t * 1.6 + e.y * 0.01) * 0.5
			pv.rotation.y += (sw - pv.rotation.y) * minf(1.0, dt * 3.0)
		# Treffer: Aufblitzen und Ruck
		if e.hit > 0:
			e.hit -= dt
			var bd: Node3D = e.legs[0]
			if e.t == "w" or e.t == "b":
				bd.position.x -= e.hit * 30.0
			if e.t != "t":
				bd.rotation.z += e.hit * 1.2
			if e.hit <= 0 and e.fl:
				e.fl = false
				for m in e.ov:
					if is_instance_valid(m):
						m.material_overlay = null
		# Beschädigt: Funken, flackerndes Auge, Schieflage
		if e.dlv >= 2:
			e.spk_t -= dt
			if e.spk_t <= 0:
				e.spk_t = rnd(0.3, 1.1) if e.dlv >= 3 else rnd(0.8, 2.2)
				spark(e.x + rnd(-e.r, e.r) * 0.6, e.y + rnd(-e.r, e.r) * 0.6, 0xffe08a, 4, e.h + rnd(0, e.r * 0.5))
			if e.dlv >= 3:
				e.em.emission_energy_multiplier = 2.2 if sin(t * 31.0 + e.x) > -0.4 else 0.15
				if e.t != "t":
					var bd2: Node3D = e.legs[0]
					bd2.rotation.x += 0.07 if e.t != "d" else sin(t * 5.0) * 0.12
	_spots()
	# Läufer
	for h in hu:
		if h.hp <= 0:
			if h.node:
				if h.dead_t < 0.0:
					# Sturz-Animation, Name ausblenden, Körper bleibt liegen
					h.dead_t = 0.0
					if h.run:
						h.run.set_hit(false)
						h.run.die()
					if h.lab:
						h.lab.queue_free()
						h.lab = null
				h.dead_t += dt
			continue
		if h.node == null:
			_human_mesh(h)
		var mvh := hyp(h.x - h.px, h.y - h.py) if h.px != 0.0 else 0.0
		var hf := ((h.x - h.px) * cos(h.fa) + (h.y - h.py) * sin(h.fa)) if h.px != 0.0 else 0.0
		h.px = h.x
		h.py = h.y
		h.wk += ((mvh / maxf(dt, 0.001)) - h.wk) * minf(1, dt * 10)
		var armed := h.st == "hunt" or h.arc != null or (h.rev and h.disp == "freund")
		h.run.update(h.wk, hf, false, 0.0, 1.0 if armed else 0.35, dt)
		h.node.position = Vector3(h.x, gh(h.x, h.y), h.y)
		h.node.rotation.y = -h.fa
		h.run.set_hit(h.hit > 0)
		var key := h.disp if h.rev else "?"
		if h.lk != key:
			h.lk = key
			h.lab.text = _name_txt(h)
			h.lab.modulate = (Color("#5fe08a") if h.disp == "freund" else Color("#ff5a4d")) if h.rev else Color("#d8d2c4")
		h.lab.position = Vector3(h.x, 66 + gh(h.x, h.y), h.y)
		h.lab.visible = dist_p(h) < 520
	# Geschosse
	for b in bul:
		if b.node == null:
			b.node = MeshInstance3D.new()
			b.node.mesh = _bm_tr if b.mine else _bm_eb
			b.node.material_override = _m_tr if b.mine else _m_eb
			b.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(b.node)
		b.node.position = Vector3(b.x, b.h + gh(b.x, b.y), b.y)
		var v := Vector3(b.vx, b.vh, b.vy)
		if absf(v.normalized().y) < 0.98:
			b.node.look_at(b.node.position + v, Vector3.UP)
	for q in parts:
		q.life -= dt
		q.vy -= 500 * dt
		q.node.position += Vector3(q.vx, q.vy, q.vz) * dt
		if q.life <= 0:
			q.node.queue_free()
	parts = parts.filter(func(q): return q.life > 0)
	if co:
		co.draw(dt)
	_debris(dt)
	for n in dnum:
		n.life -= dt
		n.h += 70.0 * dt
		n.x += n.vx * dt
	dnum = dnum.filter(func(n): return n.life > 0)
	aim_lock = (aim_t(rc).lock or aa_t != null) and p.act()
	hud.queue_redraw()

## 3D-Punkt auf den Bildschirm (für das HUD)
func proj(x: float, y: float, z: float) -> Dictionary:
	var v := Vector3(x, y + gh(x, z), z)
	if cam.is_position_behind(v):
		return {"ok": false}
	var s := cam.unproject_position(v)
	# fast in Kameraebene: riesige Werte, die beim Zeichnen Fehler auslösen
	if not s.is_finite() or absf(s.x) > 20000.0 or absf(s.y) > 20000.0:
		return {"ok": false}
	return {"ok": true, "p": s}
