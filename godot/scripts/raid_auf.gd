extends Node
## Aufgaben je Gebiet (seit 1.00077): erst wenn die Aufgabe erfüllt ist, ist das Senderteil frei.
## 1 Ostfeld: 5 Maschinen zerstören · 2 Bahnhof: 3 Weichenschlüssel, Stellwerk umstellen ·
## 3 Frostheim: Wärmekerne zu 3 von 4 Heizsäulen in den Ecken · 4 Glutsand: 2 Bunker sprengen, Codehälften holen ·
## 5 Grünschlund: 2 Kanister zum Generator, anwerfen · 6 Grauhang: 3 Störsender zerstören, dann den Koloss am Sockel.
## Fortschritt pr (wie im Spielstand S.auf): k Maschinen, ky/hs/bd/cd/fu/ss Bitmasken, st/g/ko erledigt.
## Koop: wer etwas erledigt, fragt den Gastgeber („auq“), der prüft und meldet es allen („au“). Die Stationen
## entstehen auf allen PCs aus dem Startwert der Karte, deshalb gleich.

var R   ## der Raid
var mi := 0
var pr := {}
var st: Array = []          ## Stationen {k, i, x, y, r, t (Haltezeit), node, ok}
var carry := ""             ## eigener Spieler trägt: "kern" / "tank" (sonst "")
var carry_i := -1
var held := {}              ## Gastgeber: wer trägt welches Teil {"kern0": id}
var prog := 0.0             ## Haltefortschritt an der aktuellen Station
var prog_s = null
var prompt := ""            ## Text für die Mitte unten (leer = nichts)
var prompt_f := 0.0
var gate_n: Node3D          ## Sperre um das Senderteil
var boss = null             ## Gebiet 6: der Koloss am Sockel
var _say_t := 0.0
var _pend := 0.0            ## Gast: wartet auf Antwort des Gastgebers

const A_KEY := 1
const A_STW := 2
const A_CTAKE := 3
const A_CPUT := 4
const A_CBACK := 5
const A_DOOR := 6
const A_CODE := 7
const A_FTAKE := 8
const A_FPUT := 9
const A_FBACK := 10
const A_SND := 11

const COL_TODO := Color("#f2a33a")
const COL_GO := Color("#5ad8ff")

static func bits(v: int) -> int:
	var n := 0
	while v > 0:
		n += v & 1
		v >>= 1
	return n

func g(k: String) -> int:
	return int(pr.get(k, 0))

# ---------- Aufbau (auf allen PCs gleich) ----------
func setup(start: Dictionary) -> void:
	mi = R.map_i
	pr = {}
	for k in start:
		pr[k] = int(start[k])
	var W: float = R.W
	var c := Vector2(W / 2, W / 2)
	match mi:
		1:
			# drei Güterwagen mit Weichenschlüsseln (die weitesten von der Mitte zuerst), Stellwerk abseits
			var wg: Array = R.walls.filter(func(w): return w.wagon)
			wg.sort_custom(func(a, b): return Vector2(a.x + a.w / 2, a.y + a.h / 2).distance_to(c) > Vector2(b.x + b.w / 2, b.y + b.h / 2).distance_to(c))
			var used: Array = []
			for w in wg:
				if used.size() >= 3:
					break
				var q := Vector2(w.x + w.w / 2, w.y + w.h + 34.0) if w.h < w.w else Vector2(w.x + w.w + 34.0, w.y + w.h / 2)
				var far := true
				for u in used:
					if u.distance_to(q) < 700.0:
						far = false
				if far and not R.in_wall(q.x, q.y, 22):
					used.append(q)
			while used.size() < 3:
				used.append(_free(c, W * 0.25, W * 0.42))
			for i in 3:
				_add("key", i, used[i], 50.0, 1.5)
			_add("stw", 0, _free(c, W * 0.22, W * 0.34), 60.0, 3.0)
		2:
			# Heizsäulen in den vier Ecken, je ein Wärmekern ein Stück daneben (Richtung Mitte)
			var e0 := W * 0.17
			var e1 := W * 0.83
			var cs := [Vector2(e0, e0), Vector2(e1, e0), Vector2(e0, e1), Vector2(e1, e1)]
			for i in 4:
				var s := _free(cs[i], 0.0, 160.0)
				_add("saeule", i, s, 60.0, 2.0)
				var dir: Vector2 = (c - s).normalized().rotated(R.rnd(-0.7, 0.7))
				_add("kern", i, _free(s + dir * R.rnd(300.0, 420.0), 0.0, 160.0), 48.0, 1.0)
		3:
			# zwei Bunker auf gegenüberliegenden Seiten; die Codehälfte liegt hinter der Tür
			var a: float = R.rnd(0.0, TAU)
			for i in 2:
				var b := _free(c + Vector2.from_angle(a + PI * i) * W * 0.3, 0.0, 300.0, 70.0)
				_add("bunker", i, b, 70.0, 3.0)
				_add("code", i, b + (c - b).normalized() * 45.0, 50.0, 1.5)
		4:
			var a2: float = R.rnd(0.0, TAU)
			for i in 2:
				_add("tank", i, _free(c + Vector2.from_angle(a2 + PI * i + R.rnd(-0.5, 0.5)) * W * R.rnd(0.28, 0.38), 0.0, 260.0), 48.0, 1.0)
		5:
			# drei Störsender, je von einem Geschützturm bewacht; der Koloss wartet abgeschaltet am Sockel
			var a3: float = R.rnd(0.0, TAU)
			for i in 3:
				var s2 := _free(c + Vector2.from_angle(a3 + TAU * i / 3.0) * W * R.rnd(0.27, 0.36), 0.0, 300.0)
				_add("sender", i, s2, 60.0, 3.0)
				if not (g("ss") >> i) & 1:
					var tq := _free(s2 + Vector2.from_angle(R.rnd(0.0, TAU)) * 90.0, 0.0, 80.0, 30.0)
					var tu = R.mk(tq, "t")
					tu.fa = atan2(s2.y - tq.y, s2.x - tq.x) + PI
					tu.tx = tu.fa
					R.en.append(tu)
			if not g("ko"):
				for e in R.en:
					if e.t == "b":
						boss = e
						break
				if boss == null:
					boss = R.mk(c, "b")
					R.en.append(boss)
				var bq := _free(R.part_p + (R.part_p - c).normalized().rotated(0.6) * 150.0, 0.0, 140.0, 60.0)
				boss.x = bq.x; boss.y = bq.y; boss.lx = bq.x; boss.ly = bq.y; boss.tx = bq.x; boss.ty = bq.y
				boss.fa = atan2(R.part_p.y - bq.y, R.part_p.x - bq.x)
				if g("ss") != 7:
					boss.set_meta("sleep", true)
	# schon Erledigtes aus früheren Raids
	for s in st:
		s.ok = _done_st(s)

func _add(k: String, i: int, q: Vector2, r: float, t: float) -> void:
	st.append({"k": k, "i": i, "x": q.x, "y": q.y, "r": r, "t": t, "node": null, "ok": false})

## freier Platz nahe q (Abstand r0..r1), nicht in Wänden, nicht am Rand
func _free(q: Vector2, r0: float, r1: float, rad := 40.0) -> Vector2:
	var W: float = R.W
	for i in 80:
		var a: float = R.rnd(0.0, TAU)
		var d: float = R.rnd(r0, r1) if i < 60 else R.rnd(0.0, r1 * 2.0)
		var v := q + Vector2(cos(a), sin(a)) * d
		v.x = clampf(v.x, 200.0, W - 200.0)
		v.y = clampf(v.y, 200.0, W - 200.0)
		if not R.in_wall(v.x, v.y, rad) and v.distance_to(R.part_p) > 160.0:
			return v
	return Vector2(clampf(q.x, 200.0, W - 200.0), clampf(q.y, 200.0, W - 200.0))

func _done_st(s: Dictionary) -> bool:
	var b: int = 1 << int(s.i)
	match s.k:
		"key": return g("ky") & b != 0
		"stw": return g("st") == 1
		"saeule": return g("hs") & b != 0
		"kern": return g("hs") & b != 0
		"bunker": return g("bd") & b != 0
		"code": return g("cd") & b != 0
		"tank": return g("fu") & b != 0
		"sender": return g("ss") & b != 0
	return false

## Station nach Art und Nummer
func sta(k: String, i: int):
	for s in st:
		if s.k == k and s.i == i:
			return s
	return null

# ---------- Ziel erreicht? ----------
func done() -> bool:
	match mi:
		0: return R.gate_pts >= Data.part_need(0)
		1: return g("st") == 1
		2: return bits(g("hs")) >= 3
		3: return g("cd") == 3
		4: return g("g") == 1
		5: return g("ko") == 1
	return true

## Fortschritt zum Speichern
func save_pr() -> Dictionary:
	var o := pr.duplicate()
	if mi == 0:
		o["k"] = R.gate_pts
	return o

# ---------- 3D ----------
func build3d() -> void:
	for s in st:
		var n := Node3D.new()
		R.world.add_child(n)
		n.position = Vector3(s.x, R.gh(s.x, s.y), s.y)
		s.node = n
		match s.k:
			"key": _m_box(n, 0xd8a63a)
			"kern": _m_kern(n)
			"tank": _m_tank(n)
			"stw": _m_stw(n)
			"saeule": _m_saeule(n, s)
			"bunker": _m_bunker(n, s)
			"code": _m_box(n, 0x5ad8ff)
			"sender": _m_sender(n, s)
		_vis(s)
	_build_gate()

func _vis(s: Dictionary) -> void:
	if s.node == null:
		return
	match s.k:
		"key", "code", "kern", "tank":
			s.node.visible = not s.ok and not (s.k == "code" and not _done_st(sta("bunker", s.i)))
		"saeule":
			var on: bool = s.ok
			s.node.get_meta("ice").visible = not on
			s.node.get_meta("glow").visible = on
			s.node.get_meta("lt").light_color = Color("#ff9a3a") if on else Color("#8fd0ff")
		"bunker":
			s.node.get_meta("door").visible = not s.ok
		"sender":
			s.node.get_meta("top").visible = not s.ok
			s.node.get_meta("lt").visible = not s.ok
			s.node.get_meta("wreck").visible = s.ok

# ---------- Aussehen (seit 1.00079 im Foto-Look wie Häuser und Ernter) ----------
## Nur Formen und Materialien, kein Zufall aus R.rnd: die Karte bleibt im Koop bei allen gleich.
var _mc := {}

func _foto(key: String, t: String, col: int, sc: float, metal: float, rost: float, stoff: float) -> Material:
	if not Gfx.foto:
		return R.mat(col, 0.85 if metal < 0.3 else 0.5, metal)
	if _mc.has(key):
		return _mc[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/metall.gdshader")
	m.set_shader_parameter("col", Data.hexcol(col))
	m.set_shader_parameter("alb_tex", load("res://assets/textures/foto/%s_alb.webp" % t))
	m.set_shader_parameter("nrm_tex", load("res://assets/textures/foto/%s_nrm.webp" % t))
	m.set_shader_parameter("scale", sc)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("rost", rost)
	m.set_shader_parameter("stoff", stoff)
	m.set_shader_parameter("fill", 0.16)
	_mc[key] = m
	return m

## Blech/Stahl mit Rost (rost 0..1)
func _met(col: int, metal := 0.7, rost := 0.3) -> Material:
	return _foto("m%x_%.2f_%.2f" % [col, metal, rost], "rusty_metal_02", col, 0.05, metal, rost, 0.0)
func _beton(col := 0xb0a898) -> Material:
	return _foto("b%x" % col, "dirty_concrete", col, 0.012, 0.0, 0.0, 1.0)
func _ziegel() -> Material:
	return _foto("ziegel", "red_brick_03", 0xc8a090, 0.02, 0.0, 0.0, 1.0)
func _holz(col := 0x9a8a72) -> Material:
	return _foto("h%x" % col, "weathered_brown_planks", col, 0.025, 0.0, 0.0, 1.0)
func _sack() -> Material:
	return _foto("sack", "hessian_230", 0x8a7856, 0.08, 0.0, 0.0, 1.0)
func _dunkel() -> Material:
	return R.mat(0x0c0d0e, 1.0)

## Quader mit Drehung (Grad), gibt das Teil zurück
func _b(p: Node3D, w: float, h: float, d: float, m: Material, x: float, y: float, z: float, rot := Vector3.ZERO, cast := true) -> MeshInstance3D:
	var mi = R.addm(R.bx(w, h, d), m, x, y, z, p, cast)
	mi.rotation_degrees = rot
	return mi
func _c(p: Node3D, rt: float, rb: float, h: float, m: Material, x: float, y: float, z: float, rot := Vector3.ZERO, seg := 12, cast := true) -> MeshInstance3D:
	var mi = R.addm(R.cy(rt, rb, h, seg), m, x, y, z, p, cast)
	mi.rotation_degrees = rot
	return mi

## Rohr von a nach b (im Teil p)
func _rohr(p: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi = R.addm(R.cy(r, r, a.distance_to(b), 8), m, 0, 0, 0, p)
	mi.position = (a + b) / 2.0
	var dir := (b - a).normalized()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, dir))

## Warnstreifen gelb/schwarz (Breite w, Höhe h, nach vorn +z)
func _warn(p: Node3D, w: float, h: float, x: float, y: float, z: float) -> void:
	var n := int(w / 6.0)
	var ge: Material = _met(0xd8a628, 0.1, 0.25)
	var sw: Material = _met(0x1c1c1c, 0.1, 0.2)
	for i in n:
		_b(p, w / n, h, 0.6, ge if i % 2 == 0 else sw, x - w / 2 + (i + 0.5) * w / n, y, z, Vector3.ZERO, false)

## Licht mit Farbe col (int), Reichweite, Stärke, Höhe
func _licht(n: Node3D, col: int, rng: float, e: float, y: float) -> OmniLight3D:
	var lt := OmniLight3D.new()
	lt.light_color = Color.hex((col << 8) | 0xff)
	lt.omni_range = rng
	lt.light_energy = e
	lt.position.y = y
	n.add_child(lt)
	return lt

## Metallkiste mit Griffen, Verschlüssen und Leuchtstreifen (Weichenschlüssel, Codehälfte)
func _m_box(n: Node3D, col: int) -> void:
	var gruen: Material = _met(0x4a5238, 0.2, 0.15)
	var stahl: Material = _met(0x5a5e62, 0.8, 0.2)
	_b(n, 20, 11, 14, gruen, 0, 5.5, 0)
	_b(n, 21, 3, 15, gruen, 0, 12.2, 0)          # Deckel
	_b(n, 22, 1.2, 16, stahl, 0, 0.6, 0)          # Fußleiste
	for sx in [-1, 1]:
		_b(n, 1.2, 3, 5, stahl, sx * 10.6, 8, 0)    # Griffe
		_b(n, 3, 3.2, 0.8, stahl, sx * 6, 11, 7.6)  # Verschlüsse
	for sx in [-7.5, 7.5]:
		for sz in [-5.0, 5.0]:
			_c(n, 0.5, 0.5, 0.6, stahl, sx, 13.9, sz)   # Nieten
	_b(n, 14, 1.4, 0.4, R.glow(col, 2.0), 0, 5, 7.2, Vector3.ZERO, false)
	_b(n, 21.4, 0.8, 15.4, R.glow(col, 1.6), 0, 10.6, 0, Vector3.ZERO, false)
	if col == 0xd8a63a:
		# großer Weichenschlüssel obenauf
		var eisen: Material = _met(0x3a3a3a, 0.9, 0.45)
		_c(n, 1.0, 1.0, 16, eisen, 0, 14.8, 0, Vector3(90, 0, 70))
		_c(n, 0.9, 0.9, 9, eisen, 7.3, 14.8, 2.6, Vector3(90, 0, -20))
		_c(n, 1.8, 1.8, 3, eisen, -7.4, 14.8, -2.7, Vector3(90, 0, 70), 6)
	else:
		# Mappe mit Codeblatt
		_b(n, 9, 0.8, 7, R.mat(0x3a3020, 0.9), -3, 14.1, 1, Vector3(0, 12, 0))
		_b(n, 7, 0.3, 5, R.mat(0xe8e2d0, 0.9), -3, 14.6, 1, Vector3(0, 12, 0), false)
	_licht(n, col, 70.0, 1.6, 24.0)

## Wärmekern: glühender Zylinder in einem Stahlgestell
func _m_kern(n: Node3D) -> void:
	var stahl: Material = _met(0x3e4246, 0.8, 0.3)
	var gelb: Material = _met(0xc89a2a, 0.2, 0.3)
	_b(n, 20, 4, 20, stahl, 0, 2, 0)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_b(n, 3, 3, 3, stahl, sx * 8.5, 0.5, sz * 8.5)      # Füße
			_b(n, 2, 22, 2, stahl, sx * 7, 15, sz * 7)          # Streben
	_b(n, 16, 2, 16, stahl, 0, 26, 0)
	_c(n, 6.5, 6.5, 3, stahl, 0, 5.5, 0, Vector3.ZERO, 14)
	_c(n, 6.5, 6.5, 3, stahl, 0, 24, 0, Vector3.ZERO, 14)
	_c(n, 5, 5, 16, R.glow(0xff8a2a, 3.0), 0, 15, 0, Vector3.ZERO, 14, false)
	for i in 3:
		R.addm(R.tor(5.6, 0.7, 14, 6), stahl, 0, 9 + i * 6, 0, n)
	_b(n, 20.4, 1.2, 1.2, gelb, 0, 4.6, 10.2, Vector3.ZERO, false)
	_b(n, 4, 3, 1, gelb, 0, 28, 8, Vector3(-20, 0, 0))     # Tragegriff
	_licht(n, 0xff8a2a, 80.0, 2.0, 22.0)

## Kanister: rotes Blech mit X-Prägung, Dreifachgriff und Ausguss
func _m_tank(n: Node3D) -> void:
	var red: Material = _met(0x9a2a1c, 0.25, 0.3)
	var dark: Material = _met(0x2a2a2a, 0.7, 0.3)
	_b(n, 12, 17, 7, red, 0, 8.5, 0)
	_b(n, 11, 1, 7.6, red, 0, 17, 0)
	for sz in [-1, 1]:
		_b(n, 14.5, 0.8, 0.6, red, 0, 8.5, sz * 3.6, Vector3(0, 0, 50))
		_b(n, 14.5, 0.8, 0.6, red, 0, 8.5, sz * 3.6, Vector3(0, 0, -50))
		_b(n, 12.4, 0.8, 0.6, red, 0, 16, sz * 3.6)
	for i in 3:
		_b(n, 0.9, 3.4, 1.4, red, -4.5 + i * 2.2, 19.2, 0)
	_b(n, 6.6, 0.9, 1.6, red, -2.3, 20.8, 0)
	_c(n, 1.5, 1.5, 3, dark, 4, 19, 0, Vector3(0, 0, -25), 8)
	_c(n, 1.8, 1.8, 1, dark, 4.6, 20.6, 0, Vector3(0, 0, -25), 8)
	_licht(n, 0xffd27a, 50.0, 1.0, 26.0)

## Stellwerk: Ziegelsockel, Holzaufbau mit Fenstern, Satteldach, Hebel davor
func _m_stw(n: Node3D) -> void:
	var ziegel: Material = _ziegel()
	var holz: Material = _holz(0x8a7a62)
	var dach: Material = _met(0x4a4440, 0.3, 0.5)
	var dunkel: Material = _dunkel()
	_b(n, 46, 22, 34, ziegel, 0, 11, 0)
	_b(n, 48, 2, 36, _beton(0x9a9488), 0, 23, 0)
	_b(n, 46, 18, 34, holz, 0, 33, 0)
	# Fenster rundum (dunkel, mit Rahmen)
	for i in 3:
		_b(n, 10, 9, 0.6, dunkel, -14 + i * 14, 34, 17.2, Vector3.ZERO, false)
		_b(n, 11, 1, 1.2, holz, -14 + i * 14, 29, 17.4)
	for sx in [-1, 1]:
		_b(n, 0.6, 9, 22, dunkel, sx * 23.2, 34, 0, Vector3.ZERO, false)
	# Satteldach
	var pr := PrismMesh.new()
	pr.size = Vector3(40, 12, 52)
	var roof = R.addm(pr, dach, 0, 48, 0, n)
	roof.rotation_degrees = Vector3(0, 90, 0)
	_c(n, 2, 2, 10, _ziegel(), 12, 52, -6)   # Schornstein
	# Schild
	_b(n, 22, 4, 0.8, _met(0x2a3a5a, 0.2, 0.2), 0, 25.5, 17.6)
	var l := Label3D.new()
	l.text = "STELLWERK"
	l.font_size = 48
	l.pixel_size = 0.06
	l.modulate = Color("#e8e2d0")
	l.position = Vector3(0, 25.5, 18.1)
	n.add_child(l)
	# Hebelbank davor
	_b(n, 30, 6, 4, _met(0x3a3e42, 0.6, 0.4), 0, 3, 19)
	for i in 5:
		var hb = _b(n, 2, 14, 2, _met(0x8a2a1e, 0.3, 0.35), -12 + i * 6, 11, 19, Vector3(12 - (i % 2) * 24, 0, 0))
		_b(n, 3, 2, 3, _met(0xd8d2c8, 0.3, 0.2), 0, 7, 0, Vector3.ZERO).reparent(hb, false)
	_b(n, 28, 2, 2, R.glow(0xf2c94c, 2.0), 0, 30, 19.6, Vector3.ZERO, false)
	_rohr(n, Vector3(-22, 2, 17), Vector3(-22, 2, 40), 1.2, _met(0x3a3a3a, 0.8, 0.5))
	_rohr(n, Vector3(22, 2, 17), Vector3(22, 2, 40), 1.2, _met(0x3a3a3a, 0.8, 0.5))
	R._prop_wall(n.position.x, n.position.z, 23.0, 17.0, 44.0)

## Heizsäule: Betonfundament, genieteter Stahlschaft mit Flanschen, Rohre, Leiter, Schaltkasten.
## Eingefroren: Eishülle mit Eiszapfen und Schneehaube; angeheizt: glühender Kopf.
func _m_saeule(n: Node3D, s: Dictionary) -> void:
	var stahl: Material = _met(0x5a5e62, 0.8, 0.35)
	var dunkel: Material = _met(0x2e3236, 0.7, 0.4)
	var kupfer: Material = _met(0x8a5a2a, 0.8, 0.25)
	_c(n, 18, 21, 8, _beton(0x8e8a82), 0, 4, 0, Vector3.ZERO, 16)
	for i in 8:
		var a := TAU * i / 8.0
		_c(n, 1.0, 1.0, 2.4, dunkel, cos(a) * 15.5, 9, sin(a) * 15.5, Vector3.ZERO, 6)
	_c(n, 12, 13, 4, dunkel, 0, 10, 0, Vector3.ZERO, 16)
	_c(n, 9, 10, 70, stahl, 0, 43, 0, Vector3.ZERO, 16)
	for i in 4:
		R.addm(R.tor(11.0, 1.6, 16, 6), kupfer, 0, 22 + i * 14, 0, n)
	for i in 3:
		_c(n, 10.6, 10.6, 1.4, dunkel, 0, 15 + i * 24, 0, Vector3.ZERO, 16)
	# Rohre seitlich in den Boden
	for sx in [-1, 1]:
		_rohr(n, Vector3(sx * 10, 60, 2), Vector3(sx * 15, 12, 4), 1.6, kupfer)
		_rohr(n, Vector3(sx * 15, 12, 4), Vector3(sx * 26, 1, 4), 1.6, kupfer)
	# Leiter auf der Rückseite
	for sx in [-1, 1]:
		_b(n, 0.8, 66, 0.8, dunkel, sx * 3, 45, -11.5)
	for i in 11:
		_b(n, 6, 0.6, 0.6, dunkel, 0, 16 + i * 6, -11.5)
	# Schaltkasten mit Anzeige
	_b(n, 8, 10, 4, _met(0x4a5238, 0.2, 0.15), 0, 26, 11.5)
	_c(n, 2, 2, 0.6, R.mat(0xe8e2d0, 0.5), 0, 27.5, 13.8, Vector3(90, 0, 0), 12, false)
	_b(n, 8.4, 1.2, 0.4, R.glow(0x5ad8ff, 1.4), 0, 23, 13.7, Vector3.ZERO, false)
	_warn(n, 18, 2.2, 0, 9.5, 12.5)
	# Kopf: Gitterkorb
	_c(n, 11, 9, 3, dunkel, 0, 78.5, 0, Vector3.ZERO, 16)
	for i in 6:
		var a := TAU * i / 6.0
		_b(n, 0.8, 8, 0.8, dunkel, cos(a) * 10.5, 84, sin(a) * 10.5)
	R.addm(R.tor(10.5, 0.6, 16, 6), dunkel, 0, 88, 0, n)
	# Eishülle mit Zapfen und Schneehaube
	var ice = R.addm(R.cy(15, 18, 64, 10), R._glow_add(Color(0.6, 0.85, 1.0, 0.18)), 0, 38, 0, n, false)
	var eis: Material = R.mat(0xd8ecf6, 0.15, 0.0)
	var schnee: Material = _foto("schnee", "snow_01", 0xf4f6fa, 0.03, 0.0, 0.0, 1.0)
	R.addm(R.cy(13, 16, 5, 12), schnee, 0, 33.5, 0, ice)
	for i in 10:
		var a := TAU * (i + 0.3) / 10.0
		var hz := 8.0 + float((i * 7) % 5) * 2.5
		R.addm(R.cy(1.4, 0.05, hz, 6), eis, cos(a) * 14.0, 20.0 - hz / 2.0, sin(a) * 14.0, ice, false)
	for i in 6:
		var a := TAU * (i + 0.6) / 6.0
		R.addm(R.cy(1.0, 0.05, 6.0 + i % 3 * 2.0, 6), eis, cos(a) * 11.5, 8.0 - i % 3, sin(a) * 11.5, ice, false)
	n.set_meta("ice", ice)
	var gl := Node3D.new()
	n.add_child(gl)
	_c(gl, 10.5, 10.5, 6, R.glow(0xff8a2a, 3.5), 0, 80, 0, Vector3.ZERO, 12, false)
	R.addm(R.sph(7, 12, 6, true), R.glow(0xffb04a, 4.0), 0, 83, 0, gl, false)
	for i in 4:
		R.addm(R.tor(11.0, 1.7, 16, 6), R.glow(0xc8501a, 1.2), 0, 22 + i * 14, 0, gl, false)
	n.set_meta("glow", gl)
	var lt := _licht(n, 0x8fd0ff, 160.0, 2.4, 86.0)
	n.set_meta("lt", lt)
	R._prop_wall(n.position.x, n.position.z, 12.0, 12.0, 90.0)

## Bunker: Betonklotz mit abgeschrägter Decke, Schießscharten, Stahltür mit Handrad,
## Sandsäcke und Sandwälle an den Seiten, Lüfter und Antenne auf dem Dach
func _m_bunker(n: Node3D, s: Dictionary) -> void:
	var beton: Material = _beton(0xb8ad98)
	var beton2: Material = _beton(0x9a9080)
	var sand: Material = _foto("sandwall", "coast_sand_01", 0x9a8460, 0.012, 0.0, 0.0, 1.0)
	var stahl: Material = _met(0x5a6066, 0.5, 0.2)
	var dunkel: Material = _dunkel()
	var c := Vector2(R.W / 2, R.W / 2)
	n.rotation.y = atan2(c.x - s.x, c.y - s.y)
	_b(n, 110, 50, 80, beton, 0, 25, -30)
	# Decke: dicke Platte, vorn abgeschrägt
	_b(n, 122, 8, 92, beton2, 0, 54, -30)
	_b(n, 122, 6, 10, beton2, 0, 52, 19, Vector3(-28, 0, 0))
	# Sandwälle an Seiten und Rückseite (schräge Erdkeile)
	for sx in [-1, 1]:
		_b(n, 30, 34, 96, sand, sx * 62, 10, -30, Vector3(0, 0, sx * 38))
	_b(n, 120, 30, 30, sand, 0, 8, -76, Vector3(34, 0, 0))
	# Türrahmen und Nische
	_b(n, 50, 6, 8, beton2, 0, 43, 12)
	for sx in [-1, 1]:
		_b(n, 6, 42, 8, beton2, sx * 23, 21, 12)
	_b(n, 38, 38, 1, dunkel, 0, 20, 10.3, Vector3.ZERO, false)
	# Schießscharten
	for sx in [-1, 1]:
		_b(n, 16, 4, 2, dunkel, sx * 40, 34, 10.2, Vector3.ZERO, false)
		_b(n, 20, 2, 6, beton2, sx * 40, 31, 12)
	# Risse und Rostfahnen
	_b(n, 0.6, 14, 0.4, dunkel, -32, 18, 10.3, Vector3(0, 0, 18), false)
	_b(n, 0.6, 10, 0.4, dunkel, 44, 14, 10.3, Vector3(0, 0, -25), false)
	_b(n, 1.6, 12, 0.3, R.mat(0x5a3a22, 0.9), 40, 24, 10.4, Vector3.ZERO, false)
	# Stahltür mit Handrad, Nieten, Warnstreifen und roter Lampe
	var door = _b(n, 40, 40, 6, stahl, 0, 20, 12)
	R.addm(R.tor(5.5, 0.8, 16, 6), _met(0x8a2a1e, 0.4, 0.4), 0, 0, 3.6, door).rotation_degrees = Vector3(90, 0, 0)
	_c(door, 1.2, 1.2, 4, stahl, 0, 0, 3.2, Vector3(90, 0, 0), 8)
	for i in 3:
		_b(door, 11, 0.8, 0.8, stahl, 0, 0, 3.6, Vector3(0, 0, i * 60))
	for sy in [-1, 1]:
		for i in 7:
			_c(door, 0.7, 0.7, 0.8, stahl, -15 + i * 5, sy * 16, 3.2, Vector3(90, 0, 0), 6)
	for sx in [-1, 1]:
		_b(door, 4, 6, 2, stahl, sx * 21, 10, 0)
		_b(door, 4, 6, 2, stahl, sx * 21, -10, 0)
	_warn(door, 36, 2.4, 0, -17, 3.4)
	R.addm(R.bx(30, 3, 2), R.glow(0xff4a3a, 2.0), 0, 14, 4, door, false)
	n.set_meta("door", door)
	# Sandsäcke vor dem Eingang (zwei kurze Mauern links und rechts)
	var sack: Material = _sack()
	for sx in [-1, 1]:
		for row in 3:
			for k in 4 - row:
				var ms = R.addm(R.sph(5, 8, 5), sack, sx * (30 + k * 9 + row * 4.5), 2.5 + row * 4.4, 30 + (k + row) % 2 * 1.5, n)
				ms.scale = Vector3(1.0, 0.45, 0.65)
	# Dach: Lüfter, Antenne, Schutt
	_c(n, 4, 4, 14, stahl, -30, 64, -45, Vector3.ZERO, 10)
	_c(n, 6, 6, 2, stahl, -30, 72, -45, Vector3.ZERO, 10)
	_c(n, 0.6, 0.8, 40, _met(0x3a3a3a, 0.8, 0.4), 38, 78, -55, Vector3.ZERO, 6)
	_b(n, 14, 5, 10, beton2, 20, 60.5, -20, Vector3(8, 30, 5))
	_b(n, 8, 4, 6, beton2, -8, 60, -60, Vector3(-6, 50, 9))
	# Kabelrolle und Kiste neben dem Eingang
	R.addm(R.cy(7, 7, 6, 12), _holz(0x7a6a52), -52, 7, 26, n).rotation_degrees = Vector3(90, 30, 0)
	_b(n, 12, 8, 10, _met(0x4a5238, 0.2, 0.4), 54, 4, 24, Vector3(0, 20, 0))
	var back: Vector3 = n.transform.basis * Vector3(0, 0, -30)
	R._prop_wall(n.position.x + back.x, n.position.z + back.z, 50.0, 50.0, 58.0)

## Störsender: Betonplatte, Gerätekasten mit Lüftern und Kabeln, Gittermast mit Schüsseln und roter Lampe.
## Zerstört: Mast weg, verbogener Stumpf und Funken bleiben.
func _m_sender(n: Node3D, s: Dictionary) -> void:
	var stahl: Material = _met(0x6a6e72, 0.8, 0.35)
	var dunkel: Material = _met(0x2e3236, 0.7, 0.35)
	var oliv: Material = _met(0x4a5238, 0.25, 0.15)
	_b(n, 34, 4, 34, _beton(0x8e8a82), 0, 2, 0)
	_b(n, 30, 6, 30, dunkel, 0, 7, 0)
	_b(n, 16, 26, 12, oliv, 0, 23, 0)
	for i in 4:
		_b(n, 12, 0.8, 0.6, dunkel, 0, 16 + i * 3, 6.2, Vector3.ZERO, false)  # Lüftungsschlitze
	_c(n, 4, 4, 0.8, dunkel, -4, 30, 6.4, Vector3(90, 0, 0), 12, false)
	_b(n, 5, 1.2, 0.4, R.glow(0xff3a2a, 2.0), 4, 30, 6.3, Vector3.ZERO, false)
	_b(n, 6, 8, 6, oliv, 11, 14, 8)        # Nebenkasten
	_warn(n, 16, 2, 0, 11, 6.4)
	for sx in [-1, 1]:
		_rohr(n, Vector3(sx * 8, 14, 0), Vector3(sx * 13, 9, 3), 0.7, R.mat(0x1a1a1a, 0.8))
		_rohr(n, Vector3(sx * 13, 9, 3), Vector3(sx * 24, 1, 8), 0.7, R.mat(0x1a1a1a, 0.8))
	var top := Node3D.new()
	n.add_child(top)
	# Gittermast aus drei Beinen mit Querstreben
	var legs := []
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		legs.append(Vector2(cos(a), sin(a)))
	for k in 3:
		var l0: Vector2 = legs[k]
		var l1: Vector2 = legs[(k + 1) % 3]
		_rohr(top, Vector3(l0.x * 6, 36, l0.y * 6), Vector3(l0.x * 1.5, 124, l0.y * 1.5), 0.8, stahl)
		for j in 6:
			var y0 := 40.0 + j * 13.0
			var y1 := y0 + 13.0
			var f0 := 6.0 - 4.5 * (y0 - 36.0) / 88.0
			var f1 := 6.0 - 4.5 * (y1 - 36.0) / 88.0
			_rohr(top, Vector3(l0.x * f0, y0, l0.y * f0), Vector3(l1.x * f1, y1, l1.y * f1), 0.35, stahl)
	for i in 3:
		R.addm(R.tor(9.0 - i * 2.5, 1.0, 16, 6), _met(0x8a8e92, 0.8, 0.2), 0, 60 + i * 18, 0, top)
	# Richtschüsseln
	for k in 2:
		var dm = R.addm(R.sph(6, 12, 6, true), _met(0xc8c4bc, 0.3, 0.2), 0, 0, 0, top)
		dm.position = Vector3(cos(k * 2.6) * 7, 74 + k * 20, sin(k * 2.6) * 7)
		dm.rotation = Vector3(PI / 2, 0, -k * 2.6 - PI / 2)
		dm.scale = Vector3(1, 0.4, 1)
	_c(top, 0.4, 0.4, 14, stahl, 0, 133, 0, Vector3.ZERO, 6)
	R.addm(R.sph(3.0, 8, 6), R.glow(0xff3a2a, 4.0), 0, 128, 0, top, false)
	n.set_meta("top", top)
	# Trümmer nach der Zerstörung
	var wr := Node3D.new()
	n.add_child(wr)
	_rohr(wr, Vector3(-4, 36, 2), Vector3(-9, 52, 10), 0.8, dunkel)
	_rohr(wr, Vector3(4, 36, 2), Vector3(10, 46, -6), 0.8, dunkel)
	_rohr(wr, Vector3(0, 36, -5), Vector3(2, 58, -3), 0.8, dunkel)
	_b(wr, 14, 1.5, 3, dunkel, 18, 1, 14, Vector3(0, 30, 8))
	_b(wr, 10, 1.5, 3, dunkel, -20, 1, -12, Vector3(0, -40, -5))
	R.addm(R.sph(5, 8, 6, true), R.mat(0x1a1a1a, 1.0), -16, 0, 16, wr).scale = Vector3(1.6, 0.3, 1.4)
	R.addm(R.sph(1.6, 6, 4), R.glow(0xffa040, 3.0), -2, 37, 3, wr, false)
	n.set_meta("wreck", wr)
	var lt := _licht(n, 0xff3a2a, 120.0, 2.0, 128.0)
	n.set_meta("lt", lt)
	R._prop_wall(n.position.x, n.position.z, 15.0, 15.0, 36.0)

## Sperre um das Senderteil: Gitter (Bahnhof, Glutsand), Eis (Frostheim), Schild (Grünschlund)
func _build_gate() -> void:
	if mi == 0 or mi == 5 or done():
		return
	gate_n = Node3D.new()
	R.part_n.add_child(gate_n)
	match mi:
		1, 3:
			var steel: Material = _met(0x4a4e52, 0.8, 0.45)
			var pfost: Material = _met(0x3a3c3e, 0.7, 0.5)
			for i in 16:
				var a := TAU * i / 16.0
				_c(gate_n, 1.8, 1.8, 70, steel, cos(a) * 52, 35, sin(a) * 52, Vector3.ZERO, 6)
				if i % 4 == 0:
					_b(gate_n, 5, 76, 5, pfost, cos(a) * 54, 38, sin(a) * 54, Vector3(0, -rad_to_deg(a), 0))
			R.addm(R.tor(52, 2.4, 32, 6), steel, 0, 69, 0, gate_n)
			R.addm(R.tor(52, 2.4, 32, 6), steel, 0, 20, 0, gate_n)
			R.addm(R.tor(52, 1.6, 32, 6), steel, 0, 44, 0, gate_n)
			# Stacheldraht oben
			for k in 3:
				R.addm(R.tor(53, 0.5, 48, 4), R.mat(0x2a2a2a, 0.6, 0.8), 0, 73 + k * 2.2, 0, gate_n, false).rotation_degrees = Vector3(k * 2.0 - 2.0, 0, 0)
			# Warnschilder
			for k in 4:
				var a2 := TAU * (k + 0.5) / 4.0
				var sg = _b(gate_n, 14, 10, 0.6, _met(0xd8a628, 0.1, 0.3), cos(a2) * 54.5, 34, sin(a2) * 54.5, Vector3(0, 90 - rad_to_deg(a2), 0))
				_b(sg, 10, 1.4, 0.3, R.mat(0x1a1a1a, 0.9), 0, 1.5, 0.4, Vector3.ZERO, false)
				_b(sg, 6, 1.0, 0.3, R.mat(0x1a1a1a, 0.9), 0, -2, 0.4, Vector3.ZERO, false)
			R.addm(R.tor(30, 3.0, 24, 6), R.glow(0xf2a33a, 1.6), 0, 70, 0, gate_n, false)
		2:
			R.addm(R.cy(48, 56, 72, 10), R._glow_add(Color(0.55, 0.8, 1.0, 0.22)), 0, 36, 0, gate_n, false)
			R.addm(R.cy(40, 50, 60, 8), R.mat(0xcfe6f2, 0.15, 0.0), 0, 30, 0, gate_n)
		4:
			var dm = R.addm(R.sph(70, 24, 12, true), R._glow_add(Color(0.35, 0.85, 1.0, 0.14)), 0, 0, 0, gate_n, false)
			dm.scale.y = 1.1

func _open_gate() -> void:
	if gate_n == null:
		return
	var n := gate_n
	gate_n = null
	var tw: Tween = R.create_tween()
	tw.tween_property(n, "scale", Vector3(1.0, 0.02, 1.0) if mi == 2 else Vector3(1.4, 1.4, 1.4), 1.2)
	tw.tween_callback(n.queue_free)

# ---------- Ablauf ----------
## eigener Spieler: Stationen bedienen (wie Kisten: in der Nähe stehen bleiben)
func step(dt: float) -> void:
	var p = R.p
	prompt = ""
	_pend = maxf(0.0, _pend - dt)
	_say_t = maxf(0.0, _say_t - dt)
	# Tragen: wer am Boden liegt oder raus ist, verliert das Teil, es liegt wieder an seinem Platz
	if carry != "" and (p.down or p.out > 0 or p.hp <= 0):
		act(A_CBACK if carry == "kern" else A_FBACK, carry_i)
		carry = ""
		carry_i = -1
		return
	if p.down or p.out > 0 or done():
		prog = 0.0
		return
	var near = null
	var why := ""
	for s in st:
		if s.ok or R.hyp(s.x - p.x, s.y - p.y) > s.r:
			continue
		var w := _why_not(s)
		if w == "-":
			continue
		if w == "":
			near = s
			break
		why = w
	# Generator (Gebiet 5): Kanister abgeben
	if mi == 4 and carry == "tank" and R.hyp(R.gen.x - p.x, R.gen.y - p.y) < 70:
		near = {"k": "gen", "i": carry_i, "t": 1.5}
	if near == null and mi == 4 and not gen_ok() and carry != "tank" and R.hyp(R.gen.x - p.x, R.gen.y - p.y) < 70:
		why = "Generator: kein Treibstoff · erst 2 Kanister einfüllen (%d/2)" % bits(g("fu"))
	if near == null:
		prog = 0.0
		prog_s = null
		if why != "":
			prompt = why
			prompt_f = 0.0
		return
	if prog_s == null or prog_s.k != near.k or prog_s.i != near.i:
		prog = 0.0
	prog_s = near
	if _pend > 0.0:
		prompt = "…"
		return
	prog += dt
	prompt = _do_txt(near)
	prompt_f = minf(1.0, prog / near.t)
	if prog >= near.t:
		prog = 0.0
		_pend = 0.8 if not R.auth else 0.0
		match near.k:
			"key": act(A_KEY, near.i)
			"stw": act(A_STW, 0)
			"kern": act(A_CTAKE, near.i)
			"saeule": act(A_CPUT, near.i)
			"bunker": act(A_DOOR, near.i)
			"code": act(A_CODE, near.i)
			"tank": act(A_FTAKE, near.i)
			"gen": act(A_FPUT, near.i)
			"sender": act(A_SND, near.i)

## Warum geht es hier noch nicht? (leer = geht)
func _why_not(s: Dictionary) -> String:
	match s.k:
		"stw":
			if bits(g("ky")) < 3:
				return "Stellwerk: erst alle 3 Weichenschlüssel finden (%d/3)" % bits(g("ky"))
		"kern":
			if carry != "":
				return "Du trägst schon einen Wärmekern"
		"saeule":
			if carry != "kern" or carry_i != s.i:
				return "Heizsäule eingefroren · bring den Wärmekern aus der Nähe" if carry != "kern" else "Dieser Kern gehört zu einer anderen Säule"
		"code":
			if not _done_st(sta("bunker", s.i)):
				return "-"
		"tank":
			if carry != "":
				return "Du trägst schon einen Kanister"
	return ""

func _do_txt(s: Dictionary) -> String:
	match s.k:
		"key": return "Weichenschlüssel aus dem Waggon holen …"
		"stw": return "Stellwerk umstellen …"
		"kern": return "Wärmekern aufnehmen …"
		"saeule": return "Wärmekern einsetzen …"
		"bunker": return "Sprengladung an der Bunkertür anbringen …"
		"code": return "Codehälfte holen …"
		"tank": return "Kanister aufnehmen …"
		"gen": return "Kanister in den Generator füllen …"
		"sender": return "Sprengladung am Störsender anbringen …"
	return ""

## Rakete: Druckwelle sprengt Bunkertüren und Störsender
func blast(x: float, z: float, rad: float) -> void:
	for s in st:
		if s.ok or (s.k != "bunker" and s.k != "sender"):
			continue
		if R.hyp(s.x - x, s.y - z) < rad + 40.0:
			act(A_DOOR if s.k == "bunker" else A_SND, s.i)

## Etwas erledigt: allein sofort, im Koop entscheidet der Gastgeber
func act(a: int, i: int) -> void:
	if R.co == null:
		apply(a, i, R.p.id)
	elif R.auth:
		if valid(a, i, R.p.id):
			apply(a, i, R.p.id)
			R.co.ev("au", [a, i, R.p.id])
	else:
		R.co.all("auq", [a, i])

## Gastgeber: darf q das gerade tun?
func valid(a: int, i: int, id: int) -> bool:
	if i < 0 or i > 3:
		return false
	match a:
		A_KEY: return sta("key", i) != null and g("ky") & (1 << i) == 0
		A_STW: return bits(g("ky")) >= 3 and g("st") == 0
		A_CTAKE: return sta("kern", i) != null and g("hs") & (1 << i) == 0 and not held.has("kern%d" % i)
		A_CPUT: return held.get("kern%d" % i, -1) == id and g("hs") & (1 << i) == 0
		A_CBACK: return held.get("kern%d" % i, -1) == id
		A_DOOR: return sta("bunker", i) != null and g("bd") & (1 << i) == 0
		A_CODE: return g("bd") & (1 << i) != 0 and g("cd") & (1 << i) == 0
		A_FTAKE: return sta("tank", i) != null and g("fu") & (1 << i) == 0 and not held.has("tank%d" % i)
		A_FPUT: return held.get("tank%d" % i, -1) == id
		A_FBACK: return held.get("tank%d" % i, -1) == id
		A_SND: return sta("sender", i) != null and g("ss") & (1 << i) == 0
	return false

## auf allen PCs gleich ausführen
func apply(a: int, i: int, id: int) -> void:
	var me: bool = id == R.p.id
	var was := done()
	var who := _name(id)
	match a:
		A_KEY:
			pr["ky"] = g("ky") | (1 << i)
			_msg("Weichenschlüssel %d/3%s" % [bits(g("ky")), who], "#f2c94c", sta("key", i))
		A_STW:
			pr["st"] = 1
			var gp: Vector2 = R.part_p
			R.explode(gp.x, gp.y, 30.0, 0.0, 90.0, null, false)
			Sfx.play_at(R, "explo", Vector3(gp.x, 30, gp.y), 1.0)
			R.shake = maxf(R.shake, 6.0)
			_msg("Stellwerk umgestellt – der Zug hat die Sperre durchbrochen!", "#5ad8ff", null)
		A_CTAKE:
			held["kern%d" % i] = id
			if me:
				carry = "kern"; carry_i = i
			var s = sta("kern", i)
			if s and s.node:
				s.node.visible = false
			_msg("Wärmekern aufgenommen%s · zur Heizsäule bringen" % who, "#ff8a2a", null)
		A_CPUT:
			held.erase("kern%d" % i)
			if me:
				carry = ""; carry_i = -1
			pr["hs"] = g("hs") | (1 << i)
			_msg("Heizsäule läuft · %d/3%s" % [mini(3, bits(g("hs"))), who], "#ff8a2a", sta("saeule", i))
		A_CBACK, A_FBACK:
			var k := "kern" if a == A_CBACK else "tank"
			held.erase("%s%d" % [k, i])
			if me:
				carry = ""; carry_i = -1
			var s2 = sta(k, i)
			if s2 and s2.node:
				s2.node.visible = true
			_msg(("Wärmekern" if k == "kern" else "Kanister") + " verloren – er liegt wieder an seinem Platz", "#ff8a6a", null)
		A_DOOR:
			pr["bd"] = g("bd") | (1 << i)
			var b = sta("bunker", i)
			if b:
				R.explode(b.x, b.y, 20.0, 0.0, 70.0, null, false)
				Sfx.play_at(R, "explo", Vector3(b.x, 20, b.y), 1.0)
			_msg("Bunkertür gesprengt%s · Codehälfte holen" % who, "#f2c94c", b)
		A_CODE:
			pr["cd"] = g("cd") | (1 << i)
			_msg("Codehälfte %d/2%s" % [bits(g("cd")), who], "#5ad8ff", sta("code", i))
		A_FTAKE:
			held["tank%d" % i] = id
			if me:
				carry = "tank"; carry_i = i
			var s3 = sta("tank", i)
			if s3 and s3.node:
				s3.node.visible = false
			_msg("Kanister aufgenommen%s · zum Generator in der Mitte" % who, "#f2c94c", null)
		A_FPUT:
			held.erase("tank%d" % i)
			if me:
				carry = ""; carry_i = -1
			pr["fu"] = g("fu") | (1 << i)
			_msg("Generator betankt · %d/2%s" % [bits(g("fu")), who] + (" · jetzt anwerfen" if bits(g("fu")) >= 2 else ""), "#f2c94c", null)
		A_SND:
			pr["ss"] = g("ss") | (1 << i)
			var s4 = sta("sender", i)
			if s4:
				R.explode(s4.x, s4.y, 60.0, 0.0, 80.0, null, false)
				Sfx.play_at(R, "explo", Vector3(s4.x, 60, s4.y), 1.0)
			_msg("Störsender zerstört · %d/3%s" % [bits(g("ss")), who], "#f2c94c", null)
			if g("ss") == 7 and boss != null and boss.has_meta("sleep"):
				boss.remove_meta("sleep")
				if R.auth:
					boss.alert = 6
					boss.tq = R.p if R.tgts.is_empty() else R.tgts[0]
				Sfx.play("alert")
				R.fx(boss.x, boss.y - 60, "Der Koloss erwacht!", "#ff4a3a")
				_msg("Alle Störsender sind aus – der Koloss am Sockel erwacht!", "#ff4a3a", null)
	for s in st:
		s.ok = _done_st(s)
		_vis(s)
	Sfx.play("pickup")
	_check(was)

func _name(id: int) -> String:
	if R.co == null or id == R.p.id:
		return ""
	var q = R.co.all_p.get(id)
	return " (%s)" % q.name if q else ""

func _msg(t: String, col: String, s) -> void:
	var p = R.p
	R.fx(p.x, p.y - 40, t, col)

## Gebiet 5: Generator angeworfen (Meldung „gen“ läuft schon auf allen PCs)
func on_gen() -> void:
	if mi != 4:
		return
	var was := done()
	pr["g"] = 1
	_check(was)

## Ernter zerstört (auf allen PCs über „die“)
func on_kill(e) -> void:
	if mi == 5 and e == boss:
		var was := done()
		pr["ko"] = 1
		boss = null
		_check(was)

## Generator in Grünschlund springt erst mit 2 Kanistern an
func gen_ok() -> bool:
	return mi != 4 or bits(g("fu")) >= 2

func _check(was: bool) -> void:
	if not was and done():
		_open_gate()
		R._gate_unlocked()

## Schlafender Koloss: nimmt keinen Schaden
func asleep(e) -> bool:
	if e == boss and e.has_meta("sleep"):
		if _say_t <= 0.0:
			_say_t = 2.0
			R.fx(e.x, e.y - 60, "Abgeschaltet – erst die 3 Störsender zerstören", "#aaa2c2")
		return true
	return false

## Tests: Aufgabe sofort erfüllen
func skip() -> void:
	var was := done()
	pr = {"k": 99, "ky": 7, "st": 1, "hs": 15, "bd": 3, "cd": 3, "fu": 3, "g": 1, "ss": 7, "ko": 1}
	R.gate_pts = 99
	if boss != null:
		boss.remove_meta("sleep")
	for s in st:
		s.ok = true
		_vis(s)
	if not was:
		_open_gate()

# ---------- Anzeige ----------
func hud_txt() -> String:
	return Data.auf_line(mi, save_pr(), carry)

## Markierungen für HUD und Minikarte: [x, y, Text, Farbe]
func marks() -> Array:
	var o: Array = []
	if done():
		return o
	for s in st:
		if s.ok:
			continue
		match s.k:
			"key": o.append([s.x, s.y, "SCHLÜSSEL", COL_TODO])
			"stw": o.append([s.x, s.y, "STELLWERK", COL_GO if bits(g("ky")) >= 3 else Color(COL_TODO, 0.5)])
			"kern":
				if carry == "" and not held.has("kern%d" % s.i) and (sta("kern", s.i).node == null or sta("kern", s.i).node.visible):
					o.append([s.x, s.y, "WÄRMEKERN", COL_TODO])
			"saeule": o.append([s.x, s.y, "HEIZSÄULE", COL_GO if carry == "kern" and carry_i == s.i else Color(COL_TODO, 0.6)])
			"bunker": o.append([s.x, s.y, "BUNKER", COL_TODO])
			"code":
				if _done_st(sta("bunker", s.i)):
					o.append([s.x, s.y, "CODEHÄLFTE", COL_GO])
			"tank":
				if carry == "" and s.node != null and s.node.visible:
					o.append([s.x, s.y, "KANISTER", COL_TODO])
			"sender": o.append([s.x, s.y, "STÖRSENDER", COL_TODO])
	if mi == 4 and (carry == "tank" or bits(g("fu")) >= 2) and not R.strom().on:
		o.append([R.gen.x, R.gen.y, "GENERATOR", COL_GO])
	if mi == 5 and boss != null and g("ss") == 7:
		o.append([boss.x, boss.y, "KOLOSS", Color("#ff4a3a")])
	return o
