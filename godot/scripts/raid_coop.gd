extends Node
## Koop im Raid: Mitspieler, Abgleich, Aufrichten, Zuschauen, gemeinsames Ende.
## Aufteilung: Jeder PC rechnet den eigenen Spieler und ob ihn etwas trifft. Der Gastgeber rechnet
## Ernter, andere Läufer, Senderteil und das Ende. Kugeln und Raketen fliegen auf jedem PC selbst.

const BLEED := 40.0        ## so lange bleibt man am Boden liegen
const REVIVE := 3.5
const REV_D := 60.0
const HZ_P := 1.0 / 20.0
const HZ_E := 1.0 / 15.0
const ENT_B := 19          ## Bytes je Ernter im Abgleich
const CHUNK := 55
const TYPES := ["d", "w", "t", "b", "h"]
const STS := ["patrol", "sus", "search", "hunt"]
const WVS := ["laser", "rakete", "flamme"]
## Nachrichten, die nur vom Gastgeber kommen dürfen
const HOST_ONLY := ["go", "die", "hd", "sp", "lc", "lf", "rk", "st", "rev", "say", "cr", "pt", "pd", "fin", "pfin", "au"]

var R                      ## raid.gd
var all_p := {}            ## {id: Player}, auch der eigene
var mates: Array = []
## Namen der Mitspieler beim Start (für die Medaille, auch wenn jemand vorher geht)
var crew: Array = []
var wait := true
var fin := false
var lost_net := false
var note := ""
var bleed := 0.0
var res_ok := false
var res_why := ""
var part_safe := false
var map_bad := false
var _rdy := {}
var _wait_t := 90.0
var _tp := 0.0
var _te := 0.0
var _noise := 0.0
var _noise_t := 0.0
var _buls := PackedFloat32Array()
var _hits := []
var _eid := {}
var _fin_t := -1.0
var _carrier := 0
var _view := 0
var _in_recv := false
var _fp := 0
## PvP: Abschüsse und Tode je Spieler-Nummer, Zeit bis zum Aufstehen, Schutz danach
var kills := {}
var deaths := {}
var respawn := 0.0
var safe_t := 0.0
var _last_by := 0
var _last_t := -99.0
var _pfin_sent := false

static func hp_scale(n: int) -> float:
	return 1.0 + 0.5 * (n - 1)

static func col_i(slot: int) -> int:
	return Net.COLORS[slot % Net.COLORS.size()]

static func col(slot: int) -> Color:
	return Data.hexcol(col_i(slot))

func _enter_tree() -> void:
	Net.klog("Raid lädt: %s, Gebiet %d, Startwert %d, Spieler %d, ich %s" % ["PvP" if R.pvp else "PvE", R.map_i, R.map_seed, R.cfg.ids.size(), "Gastgeber" if Net.is_host else "Gast"])
	Net.patience(true)
	for id in R.cfg.ids:
		var q = R.p if id == Net.me else R.Player.new()
		var inf: Dictionary = Net.peers.get(id, {"name": "?", "slot": 0})
		q.id = id
		q.name = inf.name
		q.slot = inf.slot
		q.set_meta("of", str(inf.get("of", "std")))
		all_p[id] = q
		kills[id] = 0
		deaths[id] = 0
		if id != Net.me:
			mates.append(q)
			crew.append(str(inf.name))

func _exit_tree() -> void:
	if Net.raid == self:
		Net.raid = null

## Karte steht: Figuren nebeneinander aufstellen, Prüfsumme melden
func built() -> void:
	var i := 0
	var sp := Vector2(R.p.x, R.p.y)
	for id in R.cfg.ids:
		var q = all_p[id]
		var a: float = R.p.ang + PI / 2
		var o: float = (i - (R.cfg.ids.size() - 1) / 2.0) * 42.0
		q.x = sp.x + cos(a) * o
		q.y = sp.y + sin(a) * o
		q.ang = R.p.ang
		q.tx = q.x; q.ty = q.y; q.fx0 = q.x; q.fy0 = q.y
		q.tang = q.ang
		i += 1
	if R.pvp:
		# PvP: jeder beginnt in einer anderen Ecke (Reihenfolge nach Spieler-Nummer, auf allen PCs gleich)
		i = 0
		for id in R.cfg.ids:
			var q = all_p[id]
			var c := pvp_start(i)
			q.x = c.x; q.y = c.y
			q.ang = atan2(R.W / 2 - c.y, R.W / 2 - c.x)
			q.tx = q.x; q.ty = q.y; q.fx0 = q.x; q.fy0 = q.y
			q.tang = q.ang
			i += 1
		safe_t = 1.0
	R.lpx = R.p.x
	R.lpy = R.p.y
	for e in R.en:
		_eid[e.id] = e
		e.ntx = e.x; e.nty = e.y; e.nth = e.h; e.nfa = e.fa
	for h in R.hu:
		h.ntx = h.x; h.nty = h.y; h.nfa = h.fa
	_fp = fingerprint()
	Net.klog("Karte steht, Prüfsumme %d" % _fp)
	Net.raid = self
	if Net.is_host:
		_rdy[1] = true
	else:
		Net.send("rdy", [_fp], 1)

## PvP-Startplatz Nummer i: die vier Ecken, etwas zur Mitte gerückt (dort stehen sonst die Aufzüge)
func pvp_start(i: int) -> Vector2:
	var e0: float = 260.0 + 160.0
	var e1: float = R.W - e0
	var cs := [Vector2(e0, e0), Vector2(e1, e1), Vector2(e1, e0), Vector2(e0, e1)]
	var c: Vector2 = cs[i % cs.size()]
	# freien Platz in der Nähe suchen (feste Reihenfolge, kein Zufall)
	for r in range(0, 400, 20):
		for k in 12:
			var a := TAU * k / 12.0
			var q := c + Vector2(cos(a), sin(a)) * r
			if not R.in_wall(q.x, q.y, 30) and not R.in_house(q.x, q.y, 20):
				return q
	return c

## Prüfsumme über alles, was auf allen PCs gleich sein muss
func fingerprint() -> int:
	var a := PackedInt32Array()
	for w in R.walls:
		a.append_array([int(w.x * 4), int(w.y * 4), int(w.w * 4), int(w.h * 4), int(w.hgt * 4)])
	for c in R.crates:
		a.append_array([int(c.x * 4), int(c.y * 4), int(c.h), int(c.rare)])
	for e in R.en:
		a.append_array([e.id, int(e.x * 4), int(e.y * 4), TYPES.find(e.t)])
	for h in R.hu:
		a.append_array([h.id, int(h.x * 4), int(h.y * 4)])
	for b in R.bushes:
		a.append(int(b.x * 4))
	a.append_array([int(R.part_p.x * 4), int(R.part_p.y * 4), R.wins.size()])
	return hash(a)

func _process(dt: float) -> void:
	if wait:
		_wait_t -= dt
		if Net.is_host and (_rdy.size() >= all_p.size() or _wait_t <= 0.0):
			ev("go", [])
			_go()
		return
	if fin or lost_net:
		return
	Net.beat(R, dt)
	_flush(dt)
	if R.pvp:
		safe_t = maxf(0.0, safe_t - dt)
		if Net.is_host:
			_pvp_host_step()
		return
	if Net.is_host:
		if _fin_t < 0.0:
			var n := 0
			for id in all_p:
				if all_p[id].out == 0:
					n += 1
			if n == 0:
				_fin_t = 1.6
		else:
			_fin_t -= dt
			if _fin_t <= 0.0:
				ev("fin", [part_safe])
				_finish(part_safe)

func _go() -> void:
	wait = false
	Net.klog("los")
	Net.patience(false)
	R.fx(R.p.x, R.p.y - 30, "Los geht's!", "#f2c94c")
	if map_bad:
		Net.notice.emit("Achtung: Die Karten der Spieler stimmen nicht überein.")

# ---------- Wer ist dabei? ----------
func targets() -> Array:
	var o := []
	for id in all_p:
		if all_p[id].act():
			o.append(all_p[id])
	return o

## Gibt es außer mir noch jemanden, der mich aufrichten kann?
func helper() -> bool:
	for q in mates:
		if q.out == 0 and not q.down:
			return true
	return false

func view():
	var p = R.p
	if p.out == 0 or R.emp_n != null or fin:
		return p
	if R.nuke_n != null and R.nuke_t > 0.0:
		return p
	var l := _viewable()
	return l[_view % l.size()] if l.size() else p

func _viewable() -> Array:
	return mates.filter(func(q): return q.out == 0)

func next_view() -> void:
	_view += 1

## Hält ein Mitspieler (nur Darstellung) diese Kugel auf?
func blocks(ax: float, az: float, ah: float, b) -> bool:
	for q in mates:
		if q.out == 0 and not q.down and R.hit_body(ax, az, ah, b, q.x, q.y, 14.0, (36.0 if q.crouch else 54.0) + q.jz + q.el, q.jz + q.el):
			return true
	return false

# ---------- Senden ----------
## Ereignis des Gastgebers an alle Gäste
func ev(k: String, a: Array) -> void:
	if Net.is_host:
		Net.send(k, a)

func evu(k: String, a: Array) -> void:
	if Net.is_host:
		Net.send(k, a, 0, false)

## Ereignis eines beliebigen Spielers an alle anderen
func all(k: String, a: Array) -> void:
	Net.send(k, a)

func allu(k: String, a: Array) -> void:
	Net.send(k, a, 0, false)

func noise(r: float) -> void:
	_noise = maxf(_noise, r)

func hit(kind: String, id: int, dmg: float, dir: Vector3) -> void:
	# mehrere Schrotkugeln auf dasselbe Ziel zusammenfassen
	for h in _hits:
		if h[0] == kind and h[1] == id:
			h[2] += dmg
			return
	_hits.append([kind, id, dmg, dir])

## Neue Kugel weitermelden: eigene Schüsse und beim Gastgeber die der Gegner
func out_bul(b) -> void:
	if _in_recv or not (b.mine or Net.is_host):
		return
	var src := -1.0
	if b.mine:
		src = -10.0 - Data.WP_ORDER.find(R.cur_w().id)
	elif b.src:
		src = b.src.id + (100000.0 if b.src.t == "h" else 0.0)
	_buls.append_array([b.x, b.y, b.h, b.vx, b.vy, b.vh, b.dmg, b.life, src, 1.0 if b.team == "p" else (2.0 if b.team == "x" else 0.0)])

func _flush(dt: float) -> void:
	if _buls.size():
		# höchstens 25 Kugeln je Paket
		for i in range(0, _buls.size(), 250):
			allu("b", [_buls.slice(i, i + 250)])
		_buls = PackedFloat32Array()
	if _hits.size():
		Net.send("hit", [_hits], 1)
		_hits = []
	_noise_t -= dt
	if _noise > 0.0 and _noise_t <= 0.0:
		_noise_t = 0.25
		Net.send("ns", [_noise], 1)
		_noise = 0.0
	_tp -= dt
	if _tp <= 0.0:
		_tp = maxf(_tp + HZ_P, 0.0)
		_send_me()
	if Net.is_host:
		_te -= dt
		if _te <= 0.0:
			_te = maxf(_te + HZ_E, 0.0)
			_send_e()

func _send_me() -> void:
	var p = R.p
	var bits := int(p.crouch) | int(R.spr) << 1 | int(p.mov) << 2 | int(p.bush) << 3 | int(p.down) << 4 | int(R.heal_t > 0) << 5 | int(R.beam_t > 0) << 6 | int(R.carry) << 7 | int(R.falling) << 8
	Net.snap_p(PackedFloat32Array([p.x, p.y, R.el, R.jz, p.ang, p.pitch, p.hp, p.mx, R.pvx, R.pvy, bits, Data.WP_ORDER.find(R.cur_w().id), p.out]))

func _send_e() -> void:
	var l: Array = R.en
	var first := true
	var i := 0
	while first or i < l.size():
		var b := StreamPeerBuffer.new()
		b.put_float(R.t)
		var part: Array = l.slice(i, i + CHUNK)
		b.put_u8(part.size())
		for e in part:
			b.put_u16(e.id)
			b.put_u16(_q(e.x, 15.0)); b.put_u16(_q(e.y, 15.0)); b.put_u16(_q(e.h, 50.0))
			b.put_u16(_qa(e.fa))
			b.put_u8(maxi(0, STS.find(e.st)) | int(e.fl_on) << 2)
			b.put_u8(int(clampf(e.aw, 0.0, 2.5) * 100)); b.put_u8(int(clampf(e.vis, 0.0, 1.0) * 255))
			b.put_u16(_q(maxf(0.0, e.hp), 10.0))
			b.put_u8(all_p[e.tq.id].slot if e.tq and all_p.has(e.tq.id) else 255)
			b.put_16(int(clampf(e.th, -300, 300)))
		b.put_u8(R.hu.size() if first else 0)
		if first:
			for h in R.hu:
				b.put_u16(_q(h.x, 15.0)); b.put_u16(_q(h.y, 15.0)); b.put_u16(_qa(h.fa))
				b.put_u8(int(h.rev) | int(h.st == "hunt") << 1 | int(h.arc != null) << 2 | int(h.vis > 0) << 3)
				b.put_u8(int(ceilf(clampf(h.hp, 0, 255))))
		Net.snap_e(b.data_array)
		first = false
		i += CHUNK

static func _q(v: float, k: float) -> int:
	return clampi(int(v * k), 0, 65535)

static func _qa(a: float) -> int:
	return int(fposmod(a, TAU) / TAU * 65535.0)

# ---------- Empfangen ----------
func recv_p(id: int, d: PackedFloat32Array) -> void:
	var q = all_p.get(id)
	if q == null or id == Net.me or d.size() < 13 or fin:
		return
	for v in d:
		if is_nan(v) or is_inf(v):
			return
	var b := int(d[10])
	var far: bool = not q.seen or R.hyp(d[0] - q.x, d[1] - q.y) > 220.0
	# gleichmäßig vom gezeigten zum neuen Stand gleiten, Dauer = üblicher Paketabstand
	if q.seen and q.it < 4.0:
		q.idur = clampf(lerpf(q.idur, q.it * q.idur, 0.15), 0.045, 0.16)
	q.seen = true
	q.tx = d[0]; q.ty = d[1]
	q.fx0 = q.tx if far else q.x
	q.fy0 = q.ty if far else q.y
	q.it = 0.0
	q.tel = d[2]; q.tjz = d[3]; q.tang = d[4]; q.tpitch = d[5]
	q.hp = d[6]; q.mx = maxf(1.0, d[7]); q.vx = d[8]; q.vy = d[9]
	q.crouch = b & 1; q.spr = b & 2; q.mov = b & 4; q.bush = b & 8
	var dn: bool = b & 16
	if q.run and dn != q.down:
		if dn:
			q.run.die()
		else:
			q.run.revive()
	q.down = dn
	q.beam = b & 64
	q.part = b & 128
	q.set_meta("heal", b & 32 != 0)
	q.set_meta("air", b & 256 != 0 or q.tjz > 0.5)
	q.cur_id = Data.WP_ORDER[clampi(int(d[11]), 0, Data.WP_ORDER.size() - 1)]
	if q.out == 0 and int(d[12]) > 0:
		_mate_out(q, int(d[12]), false)

func recv_e(d: PackedByteArray) -> void:
	if Net.is_host or wait or fin:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = d
	var ht := b.get_float()
	var dt: float = ht - R.t
	R.t = ht if absf(dt) > 0.5 else R.t + dt * 0.1
	var slots := {}
	for id in all_p:
		slots[all_p[id].slot] = all_p[id]
	for i in b.get_u8():
		var e = _eid.get(b.get_u16())
		var x := b.get_u16() / 15.0
		var y := b.get_u16() / 15.0
		var h := b.get_u16() / 50.0
		var fa := b.get_u16() / 65535.0 * TAU
		var f := b.get_u8()
		var aw := b.get_u8() / 100.0
		var vis := b.get_u8() / 255.0
		var hp := b.get_u16() / 10.0
		var sl := b.get_u8()
		b.get_16()
		if e == null or e.hp <= 0:
			continue
		var far: bool = R.hyp(x - e.x, y - e.y) > 200.0
		e.fx0 = x if far else e.x
		e.fy0 = y if far else e.y
		e.fh0 = h if far else e.h
		e.ntx = x; e.nty = y; e.nth = h; e.nfa = fa
		e.vx = (x - e.fx0) / (HZ_E * 1.35); e.vy = (y - e.fy0) / (HZ_E * 1.35)
		e.it = 0.0
		var st: String = STS[f & 3]
		if st == "hunt" and e.st != "hunt":
			Sfx.play_at(R, "alert", Vector3(e.x, e.h, e.y))
		e.st = st
		e.net_fl = f & 4
		e.aw = aw; e.vis = vis
		e.tq = slots.get(sl)
		if hp < e.hp - 0.05:
			e.hp = maxf(0.1, hp)
			R.enemy_hit(e, Vector3(R.rnd(-1, 1), 0, R.rnd(-1, 1)))
		else:
			e.hp = maxf(0.1, hp)
	for i in b.get_u8():
		var x := b.get_u16() / 15.0
		var y := b.get_u16() / 15.0
		var fa := b.get_u16() / 65535.0 * TAU
		var f := b.get_u8()
		var hp := b.get_u8()
		if i >= R.hu.size():
			continue
		var h = R.hu[i]
		h.fx0 = h.x; h.fy0 = h.y
		h.ntx = x; h.nty = y; h.nfa = fa
		h.it = 0.0
		if hp < h.hp:
			h.hit = 0.15
		h.hp = hp
		h.rev = bool(f & 1) or h.rev
		h.st = "hunt" if f & 2 else "patrol"
		h.vis = 1.0 if f & 8 else 0.0
		h.set_meta("armed", bool(f & 4))

func recv(id: int, k: String, a: Array) -> void:
	if k in HOST_ONLY and id != 1:
		return
	if lost_net or fin or not all_p.has(id):
		return
	if not _valid(k, a):
		return
	if k not in ["b", "hit", "ns", "say", "rl", "ph"]:
		Net.klog("> %s %s" % [k, a if k != "rk" else a[0]])
	_in_recv = true
	_recv(id, k, a)
	_in_recv = false

## Aufbau der Nachrichten: Zahl der Werte und Typen ("i" Zahl, "v" Vektor, "s" Text, "a" Liste, "b" ja/nein, "f" Kugeln)
const SHAPE := {"rdy": "i", "go": "", "b": "f", "hit": "a", "ns": "i", "die": "iviii", "hd": "iiiii", "sp": "iiiis", "lc": "ivi",
	"lf": "ivv", "rk": "ivvii", "st": "i", "rev": "ii", "say": "is", "cr": "ii", "gen": "", "lu": "i", "pq": "", "pt": "i", "pd": "ii",
	"dn": "", "rv": "", "out": "ibii", "fin": "b", "bm": "", "rl": "", "pr": "vv", "ph": "iii", "pk": "ii", "pfin": "iai", "auq": "ii", "au": "iii"}

func _valid(k: String, a: Array) -> bool:
	if not SHAPE.has(k) or a.size() != SHAPE[k].length():
		return false
	for i in a.size():
		var t := typeof(a[i])
		match SHAPE[k][i]:
			"i":
				if not (t == TYPE_INT or (t == TYPE_FLOAT and is_finite(a[i]))): return false
			"v":
				if t != TYPE_VECTOR3 or not a[i].is_finite(): return false
			"s":
				if t != TYPE_STRING: return false
			"a":
				if t != TYPE_ARRAY: return false
			"b":
				if t != TYPE_BOOL: return false
			"f":
				if t != TYPE_PACKED_FLOAT32_ARRAY: return false
	return true

func _recv(id: int, k: String, a: Array) -> void:
	var q = all_p[id]
	match k:
		"rdy":
			if Net.is_host:
				_rdy[id] = true
				if a[0] != _fp:
					map_bad = true
					push_warning("Koop: Karte von %s weicht ab" % q.name)
		"go":
			_go()
		"b":
			_bullets(q, id, a[0])
		"hit":
			if Net.is_host:
				for h in a[0].slice(0, 40):
					if typeof(h) != TYPE_ARRAY or h.size() != 4 or typeof(h[3]) != TYPE_VECTOR3:
						continue
					var dm := clampf(float(h[2]), 0.0, 600.0)
					if str(h[0]) == "e":
						var e = _ent(int(h[1]))
						if e:
							R.hit_e(e, dm, h[3], q)
					elif int(h[1]) >= 0 and int(h[1]) < R.hu.size():
						R.hit_h(R.hu[int(h[1])], dm, q, "p")
		"ns":
			if Net.is_host and q.act():
				R.noise_from(q, clampf(a[0], 0.0, 700.0))
		"die":
			var e = _eid.get(int(a[0]))
			if e:
				if e.node == null:
					R.en.erase(e)
				if int(a[2]) != 0 and not all_p.has(int(a[2])):
					R.gate_count(e)   # Schütze hat das Spiel verlassen: zählt trotzdem für die Freigabe
				R.kill_e(e, a[1], all_p.get(int(a[2])), int(a[3]), int(a[4]))
				R.en.erase(e)
				_eid.erase(e.id)
		"hd":
			var h = R.hu[int(a[0])] if int(a[0]) >= 0 and int(a[0]) < R.hu.size() else null
			if h:
				h.hp = 0
				h.bag = {"s": int(a[1]), "e": int(a[2]), "k": int(a[3])}
				R.human_die(h, int(a[4]) == Net.me)
		"sp":
			var e = R.mk(Vector2(a[1], a[2]), "d")
			e.id = int(a[0])
			e.h = a[3]
			e.wv = a[4] if a[4] in WVS else "laser"
			e.ntx = e.x; e.nty = e.y; e.nth = e.h; e.nfa = e.fa
			R.en.append(e)
			_eid[e.id] = e
		"lc":
			var e = _eid.get(int(a[0]))
			if e:
				e.chg = 0.85
				e.lz = a[1]
				e.tq = all_p.get(int(a[2]))
				Sfx.play_at(R, "laser_charge", R._muzzle(e), 0.9)
		"lf":
			var e = _eid.get(int(a[0]))
			if e:
				e.chg = 0.0
				if e.lz_node:
					e.lz_node.visible = false
				R._laser_fire(e, a[1], a[2].normalized())
		"rk":
			var e = _eid.get(int(a[0]))
			if e:
				R.rocket(a[1], a[2], a[3], e, all_p.get(int(a[4])))
		"st":
			var e = _eid.get(int(a[0]))
			if e:
				R.stomp(e)
		"rev":
			if int(a[0]) >= 0 and int(a[0]) < R.hu.size():
				R.hu[int(a[0])].rev = false
				R.reveal(R.hu[int(a[0])], all_p.get(int(a[1]), q))
		"say":
			if int(a[0]) >= 0 and int(a[0]) < R.hu.size():
				R.say_fx(R.hu[int(a[0])], a[1].left(80))
		"cr":
			if int(a[0]) >= 0 and int(a[0]) < R.crates.size():
				var c = R.crates[int(a[0])]
				if not c.open:
					c.open = true
					if R.dist_p(c) < 350 and int(a[1]) >= 0 and int(a[1]) < R.hu.size():
						R.fx(c.x, c.y, "%s plündert" % R.hu[int(a[1])].n, "#d8d2c4")
		"gen":
			if not R.strom().on:
				R.gen_on()
		"lu":
			if Net.is_host:
				R.lure(R.lifts[clampi(int(a[0]), 0, R.lifts.size() - 1)])
		"auq":
			# Aufgabe: Gast hat etwas erledigt; der Gastgeber prüft und meldet es allen
			if Net.is_host and R.auf and R.auf.valid(int(a[0]), int(a[1]), id):
				R.auf.apply(int(a[0]), int(a[1]), id)
				ev("au", [int(a[0]), int(a[1]), id])
		"au":
			if R.auf:
				R.auf.apply(int(a[0]), int(a[1]), int(a[2]))
		"pq":
			if Net.is_host and not R.part_gone and q.act() and R.gate_open():
				part_by(id)
				ev("pt", [id])
				R.part_taken(q)
		"pt":
			var c = all_p.get(int(a[0]))
			if c:
				R.part_taken(c)
				if c != R.p:
					R.fx(R.p.x, R.p.y - 30, "%s trägt das Senderteil" % c.name, "#5ad8ff")
		"pd":
			_drop(Vector2(a[0], a[1]))
		"dn":
			R.fx(R.p.x, R.p.y - 40, "%s ist am Boden!" % q.name, "#ff5a4d")
			Sfx.play("alert")
		"rv":
			_revived(q)
		"out":
			_mate_out(q, clampi(int(a[0]), 1, 2), a[1])
		"fin":
			_finish(a[0])
		"bm":
			_beam_fx(q)
		"rl":
			if q.run:
				q.run.reload(Data.WP[q.cur_id].rel if Data.WP.has(q.cur_id) else 1.8)
		"pr":
			# Rakete eines Mitspielers: nur zu sehen und zu hören, den Schaden meldet er selbst
			q.mf_t = 0.1
			R.prk(a[0], a[1], false)
		"ph":
			_pvp_hurt(q, a[0], a[1], a[2])
		"pk":
			_pvp_kill(int(a[0]), int(a[1]))
		"pfin":
			_pvp_fin(int(a[0]), a[1], int(a[2]))

## Ernter nach Nummer; beim Gastgeber auch Nachschub-Drohnen, die erst im Raid dazukamen
func _ent(id: int):
	var e = _eid.get(id)
	if e == null:
		for x in R.en:
			if x.id == id:
				_eid[id] = x
				return x
	return e

## Kugeln eines anderen PCs nachfliegen lassen
func _bullets(q, id: int, f: PackedFloat32Array) -> void:
	var snd := {}
	for i in range(0, f.size() - 9, 10):
		for j in 10:
			if not is_finite(f[i + j]):
				return
		var src := int(f[i + 8])
		var mate := src <= -10
		if not mate and id != 1:
			return
		var e = null
		if not mate and src >= 0:
			e = (R.hu[src - 100000] if src - 100000 < R.hu.size() else null) if src >= 100000 else _eid.get(src)
		var v := Vector3(f[i + 3], f[i + 5], f[i + 4])
		var l := maxf(1.0, v.length())
		var o := Vector3(f[i], f[i + 2], f[i + 1])
		R.src_now = e
		var tm: String = "p" if mate else ["a", "p", "x"][clampi(int(f[i + 9]), 0, 2)]
		R.shoot3(o.x, o.z, o.y, o.x + v.x, o.z + v.z, o.y + v.y, l, f[i + 6], false, f[i + 7], tm)
		R.src_now = null
		var b = R.bul[-1]
		b.gh = true
		var pos := Vector3(o.x, R.gh(o.x, o.z) + o.y, o.z)
		if mate:
			q.mf_t = 0.06
			snd["gun_" + Data.WP_ORDER[clampi(-10 - src, 0, Data.WP_ORDER.size() - 1)]] = pos
		elif e:
			R.muzzle_flash(pos, 0.8 if e.t == "h" else (1.6 if e.t == "b" else 1.0))
			if e.t == "w" or e.t == "b":
				if e.st == "hunt":
					if not (e.mg_snd and e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop")):
						R._mg_sound(e, true)
					e.mg_idle = 0.0
			elif e.t == "t":
				snd["mg_%d" % randi_range(0, 3)] = pos
			else:
				snd["npc_shot"] = pos
	for n in snd:
		Sfx.play_at(R, n, snd[n], 0.9)

# ---------- Gegner beim Gast ----------
func puppets(dt: float) -> void:
	for e in R.en:
		e.it += dt / (HZ_E * 1.35)
		var k := minf(1.15, e.it)
		e.x = lerpf(e.fx0, e.ntx, k) if e.it < 900.0 and e.fx0 != 0.0 else e.ntx
		e.y = lerpf(e.fy0, e.nty, k) if e.fy0 != 0.0 else e.nty
		e.h = lerpf(e.fh0, e.nth, minf(1.0, k)) if e.fh0 != 0.0 else e.nth
		e.fa += R.wrapa(e.nfa - e.fa) * minf(1.0, dt * 14.0)
		if e.dlv >= 3:
			e.limp = 0.65
		if e.wv == "laser" and e.chg > 0.0 or e.wv == "flamme":
			var q = e.tq if e.tq else R.nobody
			R._drone_weapon(e, dt, false, maxf(1.0, R.hyp(e.x - q.x, e.y - q.y)), q)
			if R.over:
				return
		if e.mg_snd and e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop"):
			e.mg_idle += dt
			if e.mg_idle > 0.25:
				R._mg_sound(e, false)
	for h in R.hu:
		h.hit = maxf(0.0, h.hit - dt)
		if h.hp <= 0 or h.fx0 == 0.0:
			continue
		h.it += dt / (HZ_E * 1.35)
		var k := minf(1.15, h.it)
		h.x = lerpf(h.fx0, h.ntx, k)
		h.y = lerpf(h.fy0, h.nty, k)
		h.fa += R.wrapa(h.nfa - h.fa) * minf(1.0, dt * 12.0)

## Mitspieler bewegen (vor allem anderen, auf jedem PC)
func tick(dt: float) -> void:
	for q in mates:
		if q.out > 0:
			continue
		q.it += dt / q.idur
		var k := minf(1.6, q.it)
		q.x = lerpf(q.fx0, q.tx, k)
		q.y = lerpf(q.fy0, q.ty, k)
		q.el = lerpf(q.el, q.tel, minf(1.0, dt * 16.0))
		q.jz = lerpf(q.jz, q.tjz, minf(1.0, dt * 22.0))
		q.ang += R.wrapa(q.tang - q.ang) * minf(1.0, dt * 16.0)
		q.pitch = lerpf(q.pitch, q.tpitch, minf(1.0, dt * 16.0))
		q.cr += ((1.0 if q.crouch else 0.0) - q.cr) * minf(1.0, dt * 8.0)
		_mate_steps(q, dt)

## Schritte und Sprung der Mitspieler hören (seit 1.00080), am Ort der Figur.
## Kein Netzcode: kommt aus mov/spr/crouch und der Sprunghöhe, die ohnehin ankommen.
func _mate_steps(q, dt: float) -> void:
	if q.down:
		return
	var pos := Vector3(q.x, R.gh(q.x, q.y) + q.el + 4.0, q.y)
	var up: bool = q.tjz > 2.0
	if up and not q.air:
		Sfx.play_at(R, "jump", pos, 0.65)
	elif q.air and not up:
		Sfx.step_at(R, pos, 0.7)
		q.st_t = R.STEP_T
	q.air = up
	if q.mov and not up:
		q.st_t -= dt
		if q.st_t <= 0.0:
			q.st_t = R.STEP_T_SPR if q.spr else (R.STEP_T_CR if q.crouch else R.STEP_T)
			Sfx.step_at(R, pos, 0.75 if q.spr else (0.3 if q.crouch else 0.55))
	else:
		q.st_t = minf(q.st_t, 0.12)

# ---------- Am Boden, Aufrichten, Ausscheiden ----------
## raid.end() landet im Koop hier: erst am Boden, dann ausgeschieden
func on_end(ok: bool, why: String) -> void:
	var p = R.p
	if p.out > 0:
		return
	if R.pvp and why == "Ausgeschaltet":
		_pvp_die()
		return
	if why == "Ausgeschaltet" and helper() and not p.down:
		p.down = true
		p.hp = 0.0
		bleed = BLEED
		R.heal_t = 0.0
		R.rel_t = 0.0
		R.spr = false
		R.jz = 0.0; R.jv = 0.0; R.vault_t = 0.0
		R.at = null
		R.win_near = -1
		R._ar_sound(false)
		R.prun.die()
		all("dn", [])
		R.fx(p.x, p.y, "Du bist am Boden!", "#ff5a4d")
		return
	if why != "Ausgeschaltet" or not p.down:
		R.prun.die()
	me_out(1 if ok else 2, why)

## Eigener Spieler liegt am Boden oder schaut nur noch zu
func idle(dt: float) -> void:
	var p = R.p
	R.ads = 0.0
	p.mov = false
	p.hit = maxf(0.0, p.hit - dt)
	if R.pvp:
		if p.down and p.out == 0:
			p.hp = 0.0
			respawn -= dt
			if respawn <= 0.0:
				R.pvp_respawn()
				safe_t = Data.PVP_SAFE
				_send_me()
		return
	if p.down and p.out == 0:
		p.hp = 0.0
		var by := false
		for q in mates:
			if q.act() and R.hyp(q.x - p.x, q.y - p.y) < REV_D and absf(q.el - R.el) < 40.0:
				by = true
		if not by:
			bleed -= dt
		p.ang += R.mouse_d.x * 0.0035
		R.mouse_d = Vector2.ZERO
		if bleed <= 0.0 or not helper():
			me_out(2, "Ausgeschaltet")

## Im eigenen Schritt: liegt ein Mitspieler neben mir, richte ich ihn auf
func revive_step(dt: float) -> void:
	if R.pvp:
		return
	var best = null
	for q in mates:
		if q.down and q.out == 0 and R.hyp(q.x - R.p.x, q.y - R.p.y) < REV_D and absf(q.el - R.el) < 40.0:
			best = q
			break
	if best != R.rev_who:
		R.rev_who = best
		R.rev_prog = 0.0
	if best == null:
		return
	R.rev_prog += dt
	if R.rev_prog >= REVIVE:
		R.rev_prog = -1.0   # kurze Pause, falls die Meldung noch unterwegs ist
		Net.send("rv", [], best.id)
		R.fx(best.x, best.y, "%s ist wieder auf den Beinen" % best.name, "#5fe08a")
		Sfx.play("heal")

func _revived(by) -> void:
	var p = R.p
	if not p.down or p.out > 0:
		return
	p.down = false
	p.hp = p.mx * 0.4
	R.prun.revive()
	Sfx.play("heal")
	R.fx(p.x, p.y, "%s hat dich aufgerichtet" % by.name, "#5fe08a")

func part_by(id: int) -> void:
	_carrier = id

## Eigener Spieler ist raus (1 entkommen, 2 tot): Ergebnis merken, zuschauen
func me_out(kind: int, why: String) -> void:
	var p = R.p
	if p.out > 0:
		return
	p.out = kind
	p.down = false
	p.beam = false
	res_ok = kind == 1
	res_why = why
	R.beam_t = 0.0
	R.at = null
	R.win_near = -1
	R.rev_who = null
	R.spr = false
	R._ar_sound(false)
	if kind == 1 and R.beam_n:
		R.post.material.set_shader_parameter("flash", 0.0)
		R.beam_n.visible = false
		R.jz = 0.0
		Sfx.play("win")
	all("out", [kind, R.carry, p.x, p.y])
	if Net.is_host:
		_carrier_out(p, kind)
	p.part = R.carry

func _mate_out(q, kind: int, _carry: bool) -> void:
	if q.out > 0:
		return
	q.out = kind
	q.down = false
	R.fx(R.p.x, R.p.y - 40, "%s %s" % [q.name, "ist entkommen" if kind == 1 else "ist ausgeschieden"], "#3fd0b8" if kind == 1 else "#ff5a4d")
	if q.node:
		if kind == 1:
			q.node.visible = false
		elif q.run:
			q.run.die()
	if Net.is_host:
		_carrier_out(q, kind)

## Gastgeber: Träger ist raus. Entkommen = Teil gesichert, gefallen = Teil liegt am Boden.
func _carrier_out(q, kind: int) -> void:
	if _carrier != q.id:
		return
	_carrier = 0
	if R.pvp and kind == 1:
		# PvP: mit dem Senderteil entkommen = gewonnen, die Runde ist für alle vorbei
		_pvp_over(q.id)
		return
	if kind == 1:
		part_safe = true
	else:
		ev("pd", [q.x, q.y])
		_drop(Vector2(q.x, q.y))

func _drop(v: Vector2) -> void:
	for id in all_p:
		all_p[id].part = false
	R.part_drop(v.x, v.y)
	R.fx(v.x, v.y, "Senderteil verloren!", "#ff5a4d")

## Mitspieler hat die Verbindung verloren oder die Gruppe verlassen
func left(id: int, n: String) -> void:
	var q = all_p.get(id)
	if q == null:
		return
	if Net.is_host:
		_rdy.erase(id)
		if q.out == 0:
			_carrier_out(q, 2)
	q.out = 2
	all_p.erase(id)
	mates.erase(q)
	if q.node:
		q.node.queue_free()
		q.node = null
	if q.has_meta("lab"):
		q.get_meta("lab").queue_free()
	if not fin:
		R.fx(R.p.x, R.p.y - 40, "%s hat die Gruppe verlassen" % n, "#f2c94c")
	if R.pvp and Net.is_host and not fin:
		_pvp_host_step()

## Verbindung zum Gastgeber weg
func lost_host() -> void:
	if fin:
		return
	lost_net = true
	wait = false
	fin = true
	R.hud.visible = true
	R.end(false, "Verbindung verloren")

## Alle sind raus: jetzt erst wird abgerechnet
func _finish(safe: bool) -> void:
	if fin:
		return
	fin = true
	Net.klog("Raid zu Ende")
	Net.round_over()
	var i: int = R.map_i
	var had: bool = R.carry
	R.carry = false
	if safe and res_ok:
		if i == Data.cur_map() and not Data.part_done(i):
			R.carry = true
		elif Data.part_done(i):
			note = "\nDas Senderteil „%s“ hattest du schon." % Data.PARTS[i].n
		else:
			note = "\nDas Senderteil zählt für dich noch nicht: Schaffe erst %s." % Data.MAPS[Data.cur_map()].n
	elif safe:
		note = "\nDeine Gruppe hat das Senderteil gesichert. Für dich zählt es nur, wenn du selbst entkommst."
	elif had and not res_ok:
		R.carry = true
	if res_ok and R.carry and Data.parts_found() >= Data.PARTS.size() - 1:
		R.start_emp()
	else:
		R.end(res_ok, res_why)

# ---------- Darstellung ----------
func draw(dt: float) -> void:
	for q in mates:
		if q.node == null:
			if not wait and not q.seen:
				continue
			_mate_mesh(q)
		if q.out == 1:
			continue
		var gy: float = R.gh(q.x, q.y)
		var sp := Vector2(q.x - q.get_meta("px", q.x), q.y - q.get_meta("py", q.y))
		q.set_meta("px", q.x)
		q.set_meta("py", q.y)
		q.spd_a += (sp.length() / maxf(dt, 0.001) - q.spd_a) * minf(1.0, dt * 10.0)
		q.node.position = Vector3(q.x, gy + q.jz + q.el, q.y)
		q.node.rotation.y = -q.ang
		if not q.down and q.out == 0:
			q.run.update(q.spd_a, sp.dot(Vector2(cos(q.ang), sin(q.ang))), q.spr, q.cr, 0.0 if q.spr else 1.0, dt)
			var aa: float = q.get_meta("air_a", 0.0)
			aa += ((1.0 if q.get_meta("air", false) else 0.0) - aa) * minf(1.0, dt * 14.0)
			q.set_meta("air_a", aa)
			q.run.set_air(aa)
		q.run.body.set_shader_parameter("emission", Color(0.3, 1.0, 0.5))
		q.run.body.set_shader_parameter("emission_energy", 0.25 if q.get_meta("heal", false) else 0.0)
		if q.gun_id != q.cur_id:
			q.gun_id = q.cur_id
			for c in q.gun.get_children():
				c.queue_free()
			R.gun_mesh(q.gun, Data.WP[q.cur_id])
			q.mf.position = R.gun_muzzle(q.cur_id)
		q.mf_t -= dt
		q.mf.visible = q.mf_t > 0.0

func _mate_mesh(q) -> void:
	var g := Node3D.new()
	var r := Runner.new()
	g.add_child(r)
	# Outfit laut Lobby (fehlt oder unbekannt = Standard), Schlafrolle und Halstuch in der Spielerfarbe
	R.dress(r, q.get_meta("of", "std"), col_i(q.slot), col_i(q.slot))
	q.gun = Node3D.new()
	r.hand_pt.add_child(q.gun)
	q.mf = R.addm(R.sph(2.6, 8, 6), R._m_tr, 0, 0, 0, r.hand_pt, false)
	q.mf.visible = false
	q.run = r
	q.node = g
	R.world.add_child(g)

## Lichtsäule, wenn ein Mitspieler hochgebeamt wird
func _beam_fx(q) -> void:
	R._mats_fx()
	var m: StandardMaterial3D = R._glow_add(Color(0.43, 0.96, 0.88, 0.35))
	var n: MeshInstance3D = R.addm(R.cy(20, 20, 1400, 24, false), m, q.x, R.gh(q.x, q.y) + 700.0, q.y, R.world, false)
	var tw := n.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.6)
	tw.tween_callback(n.queue_free)
	Sfx.play_at(R, "heal", Vector3(q.x, R.gh(q.x, q.y) + 40.0, q.y), 1.0)

# ---------- PvP: jeder gegen jeden ----------
## Eigener Treffer an einem anderen Spieler: sein PC zieht das Leben ab
func pvp_hit(q, dmg: float) -> void:
	Net.send("ph", [clampf(dmg, 0.0, 600.0), R.p.x, R.p.y], q.id)

## Treffer von einem anderen Spieler (beim Getroffenen)
func _pvp_hurt(by, dmg: float, sx: float, sy: float) -> void:
	if not R.pvp or by.out > 0:
		return
	if safe_t > 0.0 or not R.p.act():
		return
	_last_by = by.id
	_last_t = R.t
	R.hurt_p(clampf(dmg, 0.0, 600.0), sx, sy)

## Eigener Spieler ist ausgeschaltet: allen melden, wer es war, dann nach ein paar Sekunden aufstehen
func _pvp_die() -> void:
	var p = R.p
	if p.down:
		return
	var by := _last_by if R.t - _last_t < 6.0 else 0
	p.down = true
	p.hp = 0.0
	respawn = Data.PVP_RESPAWN
	R.heal_t = 0.0
	R.rel_t = 0.0
	R.spr = false
	R.jz = 0.0; R.jv = 0.0; R.vault_t = 0.0
	R.at = null
	R.win_near = -1
	R._ar_sound(false)
	R.prun.die()
	_last_by = 0
	_send_me()
	all("pk", [Net.me, by])
	_pvp_kill(Net.me, by)
	# alle Leben verbraucht: ausgeschieden, nur noch zuschauen
	if lives_left(Net.me) <= 0:
		p.down = false
		me_out(2, "Ausgeschaltet")

## Wie viele Leben hat der Spieler noch?
func lives_left(id: int) -> int:
	return maxi(0, Data.PVP_LIVES - int(deaths.get(id, 0)))

## Abschuss zählen (auf allen PCs gleich, die Meldung kommt vom Getroffenen)
func _pvp_kill(victim: int, by: int) -> void:
	if not all_p.has(victim):
		return
	deaths[victim] = int(deaths.get(victim, 0)) + 1
	var vn: String = all_p[victim].name
	if victim == Net.me:
		streak = 0
	# Gastgeber: wer mit dem Senderteil fällt, lässt es liegen
	if Net.is_host and _carrier == victim:
		_carrier = 0
		var vq = all_p[victim]
		ev("pd", [vq.x, vq.y])
		_drop(Vector2(vq.x, vq.y))
	if by != 0 and by != victim and all_p.has(by):
		kills[by] = int(kills.get(by, 0)) + 1
		var bn: String = all_p[by].name
		if by == Net.me:
			R.fx(R.p.x, R.p.y - 30, "Du hast %s ausgeschaltet!" % vn, "#f2c94c")
			streak += 1
			Sfx.pvp_streak(streak)
			if streak >= 2:
				R.fx(R.p.x, R.p.y - 60, "DOUBLE-KILL!" if streak == 2 else "MULTI-KILL! (%d)" % streak, "#ff9f1c")
		elif victim == Net.me:
			R.fx(R.p.x, R.p.y - 30, "%s hat dich ausgeschaltet" % bn, "#ff5a4d")
		else:
			R.fx(R.p.x, R.p.y - 30, "%s hat %s ausgeschaltet" % [bn, vn], "#d8d2c4")
	elif victim == Net.me:
		R.fx(R.p.x, R.p.y - 30, "Du bist gefallen", "#ff5a4d")
	else:
		R.fx(R.p.x, R.p.y - 30, "%s ist gefallen" % vn, "#d8d2c4")
	if lives_left(victim) <= 0 and victim == Net.me:
		R.fx(R.p.x, R.p.y - 60, "Keine Leben mehr: du bist ausgeschieden", "#ff5a4d")
	feed.push_front({"t": 5.0, "txt": ("%s  ⟶  %s" % [all_p[by].name, vn]) if by != 0 and by != victim and all_p.has(by) else "✝  %s" % vn})
	feed = feed.slice(0, 4)

## Meldungen oben rechts (wer wen ausgeschaltet hat)
var feed := []
## eigene Kills an Mitspielern seit dem letzten eigenen Tod (für Double-/Multi-Kill, Ernter zählen nicht)
var streak := 0

## Gastgeber: Ende, wenn nur noch einer übrig ist (er gewinnt), keiner mehr mitspielt,
## die Zeit um ist oder alle anderen die Gruppe verlassen haben (dann ohne Sieger)
func _pvp_host_step() -> void:
	if _pfin_sent or fin:
		return
	var alive := []
	for id in all_p:
		if all_p[id].out == 0 and lives_left(id) > 0:
			alive.append(id)
	if alive.size() == 1 and all_p.size() > 1 and _others_dead(alive[0]):
		_pvp_over(alive[0], 2)
	elif R.t >= Data.PVP_T or alive.is_empty() or all_p.size() <= 1:
		_pvp_over(0)

## Sind alle außer id durch Ausschalten (alle Leben weg) oder Aufgeben raus?
func _others_dead(id: int) -> bool:
	for k in all_p:
		if k != id and all_p[k].out != 2:
			return false
	return true

## Gastgeber: Runde beenden (winner = Spieler-Nummer, 0 = niemand) und allen melden
func _pvp_over(winner: int, how := 1) -> void:
	if _pfin_sent or fin:
		return
	_pfin_sent = true
	var l := []
	for id in all_p:
		l.append([id, int(kills.get(id, 0)), int(deaths.get(id, 0))])
	ev("pfin", [winner, l, how])
	_pvp_fin(winner, l, how)

## Rangliste nach Abschüssen (bei Gleichstand: weniger Tode zuerst)
func pvp_rows(l = null) -> Array:
	var rows := []
	if l == null:
		l = []
		for id in all_p:
			l.append([id, int(kills.get(id, 0)), int(deaths.get(id, 0))])
	for e in l:
		if typeof(e) != TYPE_ARRAY or e.size() != 3:
			continue
		var id := int(e[0])
		var q = all_p.get(id)
		rows.append({"id": id, "n": q.name if q else "?", "k": int(e[1]), "d": int(e[2])})
	rows.sort_custom(func(x, y): return x.k > y.k or (x.k == y.k and x.d < y.d))
	return rows

## how: 1 = Senderteil hinausgebracht, 2 = alle Gegner ausgeschaltet
func _pvp_fin(winner: int, l: Array, how := 1) -> void:
	if fin:
		return
	fin = true
	Net.klog("PvP-Runde zu Ende, Sieger %d" % winner)
	# Rangliste der Sitzung (führt der Gastgeber, geht mit der Lobby an alle)
	if Net.is_host:
		var names := {}
		for id in all_p:
			names[id] = all_p[id].name
		Net.pvp_tally(winner, l, names)
	Net.round_over()
	var q = all_p.get(winner)
	var rows := pvp_rows(l)
	# wer das Senderteil hinausgebracht hat, steht oben
	rows.sort_custom(func(x, y): return int(x.id == winner) > int(y.id == winner))
	R.pvp_end(rows, winner if q else 0, q.name if q else "", how)
