extends Node
## Koop-Verbindung (Autoload "Net"): Lobby, Beitrittscode, Versand. Direkte Verbindung zum PC des
## Gastgebers über ENet (UDP), ohne Dienst und ohne Konto. Die Spiellogik steht in raid_coop.gd.

signal changed                      ## Lobby hat sich geändert
signal notice(txt: String)
signal round_start(cfg: Dictionary)
signal lost(txt: String)

const PORT := 24571
const MAX_PL := 4
const ALPHA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const COLORS := [0xe8a33a, 0x4fb3e8, 0x8fd45a, 0xe06ac8]
const COL_N := ["Bernstein", "Blau", "Grün", "Pink"]

var active := false
var is_host := false
var joining := false
var me := 1
## {id: {name, slot, lvl, cur}} – auch der eigene Eintrag
var peers := {}
var map := 0              ## Gebiet, das der Gastgeber gewählt hat
var in_round := false
var ext_ip := ""          ## öffentliche Adresse laut Router
var upnp_state := ""      ## "", "such", "ok", "zu", "privat"
## Koop-Helfer des laufenden Raids. Meldungen, die während des Ladens ankommen, werden nachgereicht.
var raid: Node = null:
	set(v):
		raid = v
		if v:
			var l := _early
			_early = []
			for m in l:
				v.recv(m[0], m[1], m[2])
var _early := []
var last_err := ""
var _peer: ENetMultiplayerPeer
var _task := -1
var _mapped := false
var _upnp: UPNP
var _join_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func(): _fail("Verbindung fehlgeschlagen. Stimmt der Code, und ist die Lobby offen?"))
	multiplayer.server_disconnected.connect(func(): _fail("Der Gastgeber hat die Verbindung beendet."))

func _process(dt: float) -> void:
	if joining:
		_join_t -= dt
		if _join_t <= 0.0:
			_fail("Keine Antwort vom Gastgeber. Vermutlich blockiert sein Router die Verbindung.")

func _exit_tree() -> void:
	_wait_task()
	if _mapped and _upnp:
		_upnp.delete_port_mapping(PORT, "UDP")

# ---------- Beitrittscode: IPv4 und Prüfsumme ----------
static func _check(v: int) -> int:
	return hash("nebelwand%d" % v) & 0x3ffff

static func encode(ip: String) -> String:
	var q := ip.split(".")
	if q.size() != 4:
		return ""
	var v := 0
	for x in q:
		v = (v << 8) | (int(x) & 255)
	var n := (v << 18) | _check(v)
	var o := ""
	for i in 10:
		o = ALPHA[n & 31] + o
		n >>= 5
	return o.left(5) + "-" + o.right(5)

## Code oder IP-Adresse → [ip, port], leer bei Tippfehler
static func decode(t: String) -> Array:
	t = t.strip_edges().to_upper()
	if t.contains("."):
		var hp := t.split(":")
		if not hp[0].is_valid_ip_address():
			return []
		var po := int(hp[1]) if hp.size() > 1 else PORT
		return [hp[0], po] if po > 0 and po < 65536 else []
	var c := t.replace("-", "").replace(" ", "")
	if c.length() != 10:
		return []
	var n := 0
	for ch in c:
		var k := ALPHA.find(ch)
		if k < 0:
			return []
		n = (n << 5) | k
	var v := n >> 18
	if _check(v) != (n & 0x3ffff):
		return []
	return ["%d.%d.%d.%d" % [(v >> 24) & 255, (v >> 16) & 255, (v >> 8) & 255, v & 255], PORT]

## Adresse im Heimnetz (leer, wenn keine gefunden)
static func lan_ip() -> String:
	var best := ""
	for a in IP.get_local_addresses():
		if a.begins_with("192.168."):
			return a
		if a.begins_with("10.") or (a.begins_with("172.") and int(a.split(".")[1]) in range(16, 32)):
			best = a
	return best

static func is_private(ip: String) -> bool:
	var q := ip.split(".")
	if q.size() != 4:
		return true
	var a := int(q[0])
	var b := int(q[1])
	return a == 10 or a == 127 or a == 0 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b < 32) or (a == 100 and b >= 64 and b < 128)

static func clean_name(t: String) -> String:
	var o := ""
	for ch in t.strip_edges():
		if ch.unicode_at(0) >= 32 and not ch in "[]":
			o += ch
	return o.left(14) if o != "" else "Spieler"

func my_name() -> String:
	return clean_name(str(Data.S.get("pname", "")))

# ---------- Hosten, beitreten, verlassen ----------
func host() -> bool:
	leave()
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_server(PORT, MAX_PL - 1, 6) != OK:
		_peer = null
		last_err = "Port %d ist belegt. Läuft das Spiel schon einmal?" % PORT
		changed.emit()
		return false
	multiplayer.multiplayer_peer = _peer
	active = true
	is_host = true
	me = 1
	map = Data.cur_map()
	peers = {1: _info(0)}
	last_err = ""
	_start_upnp()
	changed.emit()
	return true

func join(t: String) -> bool:
	leave()
	var a := decode(t)
	if a.is_empty():
		last_err = "Der Code stimmt nicht. Bitte noch einmal prüfen."
		changed.emit()
		return false
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(a[0], a[1], 6) != OK:
		_peer = null
		last_err = "Verbindung konnte nicht gestartet werden."
		changed.emit()
		return false
	multiplayer.multiplayer_peer = _peer
	joining = true
	_join_t = 12.0
	last_err = ""
	changed.emit()
	return true

func leave() -> void:
	if _peer:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null
	var was_host := is_host
	active = false
	is_host = false
	joining = false
	in_round = false
	peers = {}
	me = 1
	if was_host and _mapped and _upnp:
		_wait_task()
		_mapped = false
		var u := _upnp
		_task = WorkerThreadPool.add_task(func(): u.delete_port_mapping(PORT, "UDP"))
	upnp_state = ""
	ext_ip = ""
	changed.emit()

func _fail(txt: String) -> void:
	if not active and not joining:
		return
	var was := active
	leave()
	last_err = txt
	changed.emit()
	if was:
		lost.emit(txt)

func _info(slot: int) -> Dictionary:
	return {"name": my_name(), "slot": slot, "lvl": Data.r_lvl(), "cur": Data.cur_map()}

# ---------- Portfreigabe im Router (im Hintergrund) ----------
func _wait_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

func _start_upnp() -> void:
	if OS.has_environment("SL_NO_UPNP"):
		upnp_state = "zu"
		return
	_wait_task()
	upnp_state = "such"
	_task = WorkerThreadPool.add_task(_upnp_task)

func _upnp_task() -> void:
	var u := UPNP.new()
	var ext := ""
	var ok := false
	if u.discover(2500, 2) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		ok = u.add_port_mapping(PORT, PORT, "Schrottlaeufer", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS
		ext = u.query_external_address()
	_upnp_done.call_deferred(u, ext, ok)

func _upnp_done(u: UPNP, ext: String, ok: bool) -> void:
	_wait_task()
	_upnp = u
	_mapped = ok
	if not is_host:
		return
	ext_ip = ext if ext.is_valid_ip_address() and not ext.contains(":") else ""
	upnp_state = "zu"
	if ok and ext_ip != "":
		upnp_state = "privat" if is_private(ext_ip) else "ok"
	changed.emit()

# ---------- Lobby ----------
func _on_peer(_id: int) -> void:
	pass   # der Gast stellt sich mit _hello vor

func _on_connected() -> void:
	me = multiplayer.get_unique_id()
	_hello.rpc_id(1, Data.VERSION, _info(0))

@rpc("any_peer", "reliable")
func _hello(ver: String, info: Dictionary) -> void:
	if not is_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if peers.has(id):
		return
	var why := ""
	if ver != Data.VERSION:
		why = "Unterschiedliche Spielversionen: Der Gastgeber hat %s, du hast %s." % [Data.VERSION, ver.left(12)]
	elif peers.size() >= MAX_PL:
		why = "Die Lobby ist voll (höchstens %d Spieler)." % MAX_PL
	if why != "":
		_reject.rpc_id(id, why)
		get_tree().create_timer(1.0).timeout.connect(func():
			if _peer and id in multiplayer.get_peers():
				_peer.disconnect_peer(id))
		return
	var used := []
	for k in peers:
		used.append(peers[k].slot)
	var sl := 0
	while sl in used:
		sl += 1
	peers[id] = {"name": clean_name(str(info.get("name", ""))), "slot": sl, "lvl": clampi(int(info.get("lvl", 1)), 1, 9), "cur": clampi(int(info.get("cur", 0)), 0, 5)}
	notice.emit("%s ist beigetreten" % peers[id].name)
	_send_lobby()

@rpc("authority", "reliable")
func _reject(why: String) -> void:
	_fail(why)

func _send_lobby() -> void:
	_lobby.rpc(peers, map, in_round)
	changed.emit()

@rpc("authority", "reliable")
func _lobby(pp: Dictionary, m: int, ir: bool) -> void:
	peers = pp
	map = clampi(m, 0, Data.MAPS.size() - 1)
	in_round = ir
	joining = false
	active = true
	changed.emit()

func set_map(m: int) -> void:
	if is_host and not in_round and Data.map_open(m):
		map = m
		_send_lobby()

## Nach einem Raid (oder Umbenennen) eigene Angaben auffrischen
func update_me() -> void:
	if not active or not peers.has(me):
		return
	if is_host:
		peers[1] = _info(peers[1].slot)
		if not Data.map_open(map) or Data.part_done(map):
			map = Data.cur_map()
		_send_lobby()
	else:
		_me_upd.rpc_id(1, _info(0))

@rpc("any_peer", "reliable")
func _me_upd(info: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host and peers.has(id):
		peers[id].name = clean_name(str(info.get("name", "")))
		peers[id].lvl = clampi(int(info.get("lvl", 1)), 1, 9)
		peers[id].cur = clampi(int(info.get("cur", 0)), 0, 5)
		_send_lobby()

func _on_left(id: int) -> void:
	if not peers.has(id):
		return
	var n: String = peers[id].name
	peers.erase(id)
	if raid:
		raid.left(id, n)
	if is_host:
		_send_lobby()
	notice.emit("%s hat die Gruppe verlassen" % n)

# ---------- Runde ----------
func start_round() -> void:
	if not is_host or in_round:
		return
	in_round = true
	raid = null
	_early = []
	var ids := peers.keys()
	ids.sort()
	_send_lobby()
	var cfg := {"map": map, "seed": randi(), "rank": Data.rank(), "ids": ids}
	_start.rpc(cfg)
	round_start.emit(cfg)

@rpc("authority", "reliable")
func _start(cfg: Dictionary) -> void:
	if me in cfg.get("ids", []):
		raid = null
		_early = []
		round_start.emit(cfg)

func round_over() -> void:
	if is_host:
		in_round = false
		_send_lobby()

## Wartezeit, bis eine stumme Verbindung als getrennt gilt: beim Laden lang, im Spiel kurz
func patience(long: bool) -> void:
	if _peer == null:
		return
	for id in multiplayer.get_peers():
		if not is_host and id != 1:
			continue   # Gäste sind nur mit dem Gastgeber direkt verbunden
		var pp := _peer.get_peer(id)
		if pp:
			if long:
				pp.set_timeout(64, 90000, 180000)
			else:
				pp.set_timeout(32, 10000, 20000)

# ---------- Versand ----------
func ok() -> bool:
	return active and _peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func send(kind: String, args: Array, to := 0, rel := true) -> void:
	if not ok():
		return
	if to == 0:
		if rel:
			_r.rpc(kind, args)
		else:
			_u.rpc(kind, args)
	elif to != me and to in multiplayer.get_peers():
		_r.rpc_id(to, kind, args)

@rpc("any_peer", "reliable", "call_remote", 1)
func _r(kind: String, args: Array) -> void:
	_in(kind, args)

@rpc("any_peer", "unreliable", "call_remote", 2)
func _u(kind: String, args: Array) -> void:
	_in(kind, args)

func _in(kind: String, args: Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not peers.has(id):
		return
	if raid:
		raid.recv(id, kind, args)
	elif kind in ["rdy", "go"] and _early.size() < 16:
		_early.append([id, kind, args])

func snap_p(d: PackedFloat32Array) -> void:
	if ok():
		_sp.rpc(d)

@rpc("any_peer", "unreliable_ordered", "call_remote", 3)
func _sp(d: PackedFloat32Array) -> void:
	if raid:
		raid.recv_p(multiplayer.get_remote_sender_id(), d)

func snap_e(d: PackedByteArray) -> void:
	if ok():
		_se.rpc(d)

@rpc("authority", "unreliable", "call_remote", 4)
func _se(d: PackedByteArray) -> void:
	if raid:
		raid.recv_e(d)
