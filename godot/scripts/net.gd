extends Node
## Koop-Verbindung (Autoload "Net"): Lobby, Beitrittscode, Versand. Direkte Verbindung zum PC des
## Gastgebers über ENet (UDP), ohne Dienst und ohne Konto. Die Spiellogik steht in raid_coop.gd.

signal changed                      ## Lobby hat sich geändert
signal notice(txt: String)
signal round_start(cfg: Dictionary)
signal lost(txt: String)

const PORT := 24571
const MAX_PL := 4
## Ältere Versionen, die mit dieser zusammen spielen können (gleiche Karte, gleiche Nachrichten)
## 1.00038: gleiche Karte und Nachrichten, kennt nur keine Outfits (Gast erscheint im Standard-Outfit)
## 1.00047: Schwierigkeit ändert die Karte, ältere Versionen passen nicht mehr dazu
## 1.00048: nur Bildschirmtastatur im Menü, Raid unverändert
## 1.00049: nur Controller-Eingabe und Menü, Raid unverändert
## 1.00056: nur der Klang der Schrotflinte ist neu (gun_sg), sonst gleich
## 1.00059: Gäste melden in der Lobby „Bereit“; ältere Versionen können das nicht, darum leer
## 1.00061: nur die Credits nach dem Raid sind neu (jeder rechnet für sich), sonst gleich
## 1.00062: nur die Ziel-Funktion ist weg (Werkstatt und Anzeige, jeder für sich), sonst gleich
## 1.00063: Raketenwerfer statt MP (neue Meldung „pr“), ältere Versionen kennen ihn nicht, darum leer
## 1.00064: neue Möbel (Bett, Ofen) als Deckung ändern die Karte, darum leer
## 1.00065: nur das Aussehen und die Waffenhaltung der Figuren sind neu, Karte und Meldungen gleich
## 1.00066: nur die Anzeige im Reiter Waffen ist neu, Raid und Meldungen gleich
## 1.00067: nur die Reihenfolge der Menü-Reiter ist neu (Koop vor Raid), Raid und Meldungen gleich
## 1.00068: nur die Waffenmodelle sind neu (Aussehen), Raid und Meldungen gleich
## 1.00069: PvP-Modus (Lobby kennt PvE/PvP, neue Meldungen „ph“, „pk“, „pfin“), ältere Versionen passen nicht
## 1.00070: PvP mit 2 Leben, Sieg durch Ausschalten („pfin“ hat 3 Werte), Rangliste in der Lobby – passt nicht zu 1.00069
## 1.00071: nur PvP-Musik und Kill-Klänge (jeder PC für sich), Meldungen gleich
## 1.00072: nur Menü (Reiter bestimmt den Modus sicher) und Protokoll, Meldungen gleich
## 1.00073: Senderteil erst nach zerstörten Maschinen (Gastgeber prüft beim Aufnehmen) – passt nicht zu älteren
## 1.00076: nur Menütexte (Bedingung für das Senderteil), Raid und Meldungen gleich wie 1.00075
## 1.00077: Aufgaben je Gebiet (neue Meldungen „auq“, „au“, Stationen und Türme auf der Karte) – passt nicht zu älteren
## 1.00078: Raider sprechen mit Aufnahmen statt Windows-Stimme, Meldungen gleich wie 1.00077
## 1.00079: nur Aussehen (Aufgaben-Objekte im Foto-Look, Grauhang heller), Karte und Meldungen gleich wie 1.00078
const COMPAT := ["1.00077", "1.00078", "1.00079", "1.00080"]
const ALPHA := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const COLORS := [0xe8a33a, 0x4fb3e8, 0x8fd45a, 0xe06ac8]
const COL_N := ["Bernstein", "Blau", "Grün", "Pink"]

var active := false
var is_host := false
var joining := false
var me := 1
## {id: {name, slot, lvl, cur, rdy}} – auch der eigene Eintrag. rdy: Gast hat „Bereit“ gemeldet
var peers := {}
var map := 0              ## Gebiet, das der Gastgeber gewählt hat
var stufe := 0            ## Schwierigkeit, die der Gastgeber gewählt hat (Data.STUFEN)
var no_mach := false      ## PvP ohne Maschinen-Gegner (Ernter, Drohnen, Geschütze); wählt der Gastgeber (1.00074)
## "pve" = gemeinsam gegen die Ernter, "pvp" = jeder gegen jeden. Wählt der Gastgeber über den Menü-Reiter.
var mode := "pve"
const PVP_MIN := 2        ## so viele Spieler braucht eine PvP-Runde
## PvP-Rangliste dieser Sitzung (nur solange die Gruppe besteht, wird nicht gespeichert):
## {Name: {"w": Siege, "k": Abschüsse, "d": Tode}}. Führt der Gastgeber, geht mit _lobby an alle.
var board := {}
var in_round := false
var ext_ip := ""          ## öffentliche Adresse laut Router
var upnp_state := ""      ## "", "such", "ok" (offen), "unklar", "zu" (Adresse unbekannt), "privat"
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
	_log_check()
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
	klog_end()
	_wait_task()
	if _mapped and _upnp:
		_upnp.delete_port_mapping(PORT, "UDP")

# ---------- Koop-Protokoll: jede Zeile landet sofort auf der Platte, damit sie einen Absturz übersteht ----------
const LOG := "user://koop_log.txt"
const LOG_OLD := "user://koop_absturz.txt"
const LOG_PREV := "user://koop_log_vorher.txt"
var crashed := false      ## in den letzten drei Tagen wurde eine Koop-Sitzung nicht sauber beendet
var _log: FileAccess

func _log_check() -> void:
	crashed = FileAccess.file_exists(LOG_OLD) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(LOG_OLD) < 3 * 86400
	if not FileAccess.file_exists(LOG):
		return
	var t := FileAccess.get_file_as_string(LOG)
	if t != "" and not t.strip_edges().ends_with("ENDE"):
		crashed = true
		# dazu das Ende des letzten Godot-Protokolls (Fehlermeldungen)
		var gl := ""
		var best := 0
		for f in DirAccess.get_files_at("user://logs"):
			if f != "godot.log" and FileAccess.get_modified_time("user://logs/" + f) >= best:
				best = FileAccess.get_modified_time("user://logs/" + f)
				gl = f
		# spielte das zweite Fenster (DirectX 12/Vulkan), steht der Fehler in seinem Protokoll
		if FileAccess.file_exists(Gfx.LOGF) and not Gfx.st.kind in ["", "opengl"]:
			gl = "spiel.log"
		if gl != "":
			t += "\n--- " + gl + " ---\n" + FileAccess.get_file_as_string("user://logs/" + gl).right(6000)
		var o := FileAccess.open(LOG_OLD, FileAccess.WRITE)
		if o:
			o.store_string(t)
	# letztes Protokoll aufheben (zum Nachsehen nach einer seltsamen Runde)
	DirAccess.remove_absolute(LOG_PREV)
	DirAccess.rename_absolute(LOG, LOG_PREV)

func crash_text() -> String:
	return FileAccess.get_file_as_string(LOG_OLD).right(14000)

func klog(t: String) -> void:
	if _log == null:
		_log = FileAccess.open(LOG, FileAccess.WRITE)
		if _log == null:
			return
		var v := Engine.get_version_info()
		_log.store_line("Schrottläufer %s · Godot %s · %s · %s · %s · %s · RAM %d MB" % [Data.VERSION, v.string, OS.get_name() + " " + OS.get_version(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), " ".join(OS.get_video_adapter_driver_info()), OS.get_memory_info().get("physical", 0) / 1048576])
		_log.store_line("Treiber %s · %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_current_rendering_method()])
		_log.store_line("Grafik %s · Auflösung %s · Vollbild %s" % [Data.quality(), get_window().size, Data.S.get("fs", false)])
	_log.store_line("%8.2f  %s" % [Time.get_ticks_msec() / 1000.0, t])
	_log.flush()

## Lebenszeichen während eines Raids: am Anfang dicht, dann alle 2 Sekunden
var _hb := 0.0
var _slow := 0.0
func beat(R, dt: float) -> void:
	_hb -= dt
	_slow = maxf(_slow, dt)
	if _hb > 0.0:
		return
	_hb = 0.5 if R.t < 15.0 else 2.0
	klog("t=%.1f fps=%d längstes Bild=%.2fs Ernter=%d Kugeln=%d Raketen=%d Knoten=%d RAM=%dMB Grafikspeicher=%dMB Leben=%d down=%s out=%d" % [R.t, Engine.get_frames_per_second(), _slow, R.en.size(), R.bul.size(), R.rkts.size(), get_tree().get_node_count(), OS.get_static_memory_usage() / 1048576, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576, R.p.hp, R.p.down, R.p.out])
	_slow = 0.0

func klog_end() -> void:
	if _log:
		klog("ENDE")
		_log = null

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
	stufe = Data.stufe()
	mode = "pve"
	board = {}
	peers = {1: _info(0)}
	klog("Gruppe eröffnet")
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
	klog("Beitritt")
	last_err = ""
	changed.emit()
	return true

func leave() -> void:
	klog_end()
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
	mode = "pve"
	board = {}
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
	klog("Verbindung weg: " + txt)
	leave()
	last_err = txt
	changed.emit()
	if was:
		lost.emit(txt)

func _info(slot: int) -> Dictionary:
	return {"name": my_name(), "slot": slot, "lvl": Data.r_lvl(), "cur": Data.cur_map(), "of": Data.outfit_id(), "md": Data.wins()}

## Outfit und Medaillen eines Mitspielers übernehmen (fehlt oder unbekannt = Standard, keine Medaille)
func _look(dst: Dictionary, info: Dictionary) -> void:
	var of := str(info.get("of", "std"))
	dst.of = of if Data.OUTFITS[Data.outfit_idx(of)].id == of else "std"
	dst.md = clampi(int(info.get("md", 0)), 0, 999)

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
	if not _v4(ext):
		ext = _stun()
	_upnp_done.call_deferred(u, ext, ok, _v4(ext) and not is_private(ext) and _self_test(ext))

static func _v4(ip: String) -> bool:
	return ip.is_valid_ip_address() and not ip.contains(":")

## Öffentliche Adresse erfragen, wenn der Router sie nicht verrät (STUN, üblicher Standard für
## Internet-Verbindungen; der Server sieht nur die Anfrage von dieser Adresse).
const STUN := [["stun.cloudflare.com", 3478], ["stun.nextcloud.com", 3478], ["stun.l.google.com", 19302]]

func _stun() -> String:
	var l: Array = STUN
	if OS.has_environment("SL_STUN"):
		l = [["127.0.0.1", int(OS.get_environment("SL_STUN"))]]
	for sv in l:
		var ip := IP.resolve_hostname(sv[0], IP.TYPE_IPV4)
		if not _v4(ip):
			continue
		var q := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
		for i in 12:
			q.append(randi() & 255)
		var s := PacketPeerUDP.new()
		if s.connect_to_host(ip, sv[1]) != OK:
			continue
		for tr in 2:
			s.put_packet(q)
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 800:
				if s.get_available_packet_count() > 0:
					var r := parse_stun(s.get_packet(), q)
					if r != "":
						s.close()
						return r
				OS.delay_msec(10)
		s.close()
	return ""

static func parse_stun(r: PackedByteArray, q: PackedByteArray) -> String:
	if r.size() < 20 or r[0] != 1 or r[1] != 1 or r.slice(4, 20) != q.slice(4, 20):
		return ""
	var i := 20
	while i + 4 <= r.size():
		var ty := (r[i] << 8) | r[i + 1]
		var n := (r[i + 2] << 8) | r[i + 3]
		if i + 4 + n > r.size():
			break
		if (ty == 0x20 or ty == 1) and n >= 8 and r[i + 5] == 1:
			var o := []
			for k in 4:
				o.append(str(r[i + 8 + k] ^ (q[4 + k] if ty == 0x20 else 0)))
			return ".".join(o)
		i += 4 + ((n + 3) & ~3)
	return ""

## Selbsttest: über die öffentliche Adresse mit der eigenen Gruppe verbinden. Klappt das, leitet der
## Router den Port an diesen PC weiter. Klappt es nicht, ist nur unklar, ob er offen ist
## (manche Router lassen solche Verbindungen von innen nicht zu).
func _self_test(ip: String) -> bool:
	var c := ENetConnection.new()
	if c.create_host(1, 6) != OK:
		return false
	var pp := c.connect_to_host(ip, PORT, 6, randi_range(2, 0x7ffffffe))
	var ok := false
	var t0 := Time.get_ticks_msec()
	while pp and Time.get_ticks_msec() - t0 < 3500:
		var e := c.service(50)
		if e[0] == ENetConnection.EVENT_CONNECT:
			ok = true
			break
		if e[0] == ENetConnection.EVENT_DISCONNECT or e[0] == ENetConnection.EVENT_ERROR:
			break
	if pp:
		pp.peer_disconnect_now()
	c.flush()
	c.destroy()
	return ok

func _upnp_done(u: UPNP, ext: String, mapped: bool, open: bool) -> void:
	_wait_task()
	_upnp = u
	_mapped = mapped
	if not is_host:
		return
	ext_ip = ext if _v4(ext) else ""
	if ext_ip == "":
		upnp_state = "zu"
	elif is_private(ext_ip):
		upnp_state = "privat"
	else:
		upnp_state = "ok" if open or mapped else "unklar"
	changed.emit()

## Prüfung wiederholen (Knopf in der Lobby)
func recheck() -> void:
	if is_host and upnp_state != "such":
		_start_upnp()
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
	if ver != Data.VERSION and not ver in COMPAT:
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
	peers[id] = {"name": clean_name(str(info.get("name", ""))), "slot": sl, "lvl": clampi(int(info.get("lvl", 0)), 0, 9), "cur": clampi(int(info.get("cur", 0)), 0, 5)}
	_look(peers[id], info)
	peers[id].rdy = false
	notice.emit("%s ist beigetreten" % peers[id].name)
	_send_lobby()

@rpc("authority", "reliable")
func _reject(why: String) -> void:
	_fail(why)

func _send_lobby() -> void:
	_lobby.rpc(peers, map, in_round, stufe, mode, board, no_mach)
	changed.emit()

@rpc("authority", "reliable")
func _lobby(pp: Dictionary, m: int, ir: bool, st := 0, md := "pve", bd := {}, nm := false) -> void:
	peers = pp
	board = bd
	no_mach = nm
	map = clampi(m, 0, Data.MAPS.size() - 1)
	stufe = clampi(st, 0, Data.STUFEN.size() - 1)
	mode = "pvp" if md == "pvp" else "pve"
	in_round = ir
	joining = false
	active = true
	changed.emit()

## Gastgeber wählt die Schwierigkeit; sie gilt auch als eigene Wahl im Raid-Reiter
func set_stufe(st: int) -> void:
	if is_host and not in_round:
		stufe = clampi(st, 0, Data.STUFEN.size() - 1)
		Data.S.stufe = stufe
		Data.save()
		_send_lobby()

## Gastgeber schaltet im PvP die Maschinen-Gegner ab oder wieder ein
func set_no_mach(v: bool) -> void:
	if is_host and not in_round and v != no_mach:
		no_mach = v
		klog("PvP ohne Maschinen" if v else "PvP mit Maschinen")
		_send_lobby()

func set_map(m: int) -> void:
	# PvP: alle sechs Gebiete frei wählbar, PvE nur die schon erreichten
	if is_host and not in_round and m >= 0 and m < Data.MAPS.size() and (mode == "pvp" or Data.map_open(m)):
		map = m
		_send_lobby()

## Gastgeber wechselt zwischen PvE und PvP (über den Menü-Reiter). Alle melden sich danach neu bereit.
func set_mode(md: String) -> void:
	md = "pvp" if md == "pvp" else "pve"
	if not is_host or in_round or md == mode:
		return
	mode = md
	for id in peers:
		if id != 1:
			peers[id].rdy = false
	if mode == "pve" and (not Data.map_open(map) or Data.part_done(map)):
		map = Data.cur_map()
	klog("Modus " + mode)
	_send_lobby()

## Gastgeber: Ergebnis einer PvP-Runde in die Rangliste der Sitzung eintragen.
## l = [[Spieler-Nummer, Abschüsse, Tode], …], names = {Nummer: Name}
func pvp_tally(winner: int, l: Array, names: Dictionary) -> void:
	for e in l:
		var id := int(e[0])
		var n := str(names.get(id, "?"))
		var r: Dictionary = board.get(n, {"w": 0, "k": 0, "d": 0})
		r.k = int(r.k) + int(e[1])
		r.d = int(r.d) + int(e[2])
		if id == winner:
			r.w = int(r.w) + 1
		board[n] = r

## Rangliste sortiert: Siege, dann Abschüsse, dann weniger Tode. [[Name, {w,k,d}], …]
func board_rows() -> Array:
	var l := []
	for n in board:
		l.append([n, board[n]])
	l.sort_custom(func(a, b): return a[1].w > b[1].w or (a[1].w == b[1].w and (a[1].k > b[1].k or (a[1].k == b[1].k and a[1].d < b[1].d))))
	return l

func pvp() -> bool:
	return active and mode == "pvp"

## PvP braucht mindestens zwei Spieler
func can_start() -> bool:
	return all_ready() and (mode != "pvp" or peers.size() >= PVP_MIN)

## Nach einem Raid (oder Umbenennen) eigene Angaben auffrischen
func update_me() -> void:
	if not active or not peers.has(me):
		return
	if is_host:
		peers[1] = _info(peers[1].slot)
		if mode == "pve" and (not Data.map_open(map) or Data.part_done(map)):
			map = Data.cur_map()
		_send_lobby()
	else:
		_me_upd.rpc_id(1, _info(0))

@rpc("any_peer", "reliable")
func _me_upd(info: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host and peers.has(id):
		peers[id].name = clean_name(str(info.get("name", "")))
		peers[id].lvl = clampi(int(info.get("lvl", 0)), 0, 9)
		peers[id].cur = clampi(int(info.get("cur", 0)), 0, 5)
		_look(peers[id], info)
		_send_lobby()

# ---------- Bereit-Meldung: der Gastgeber startet erst, wenn alle Gäste bereit sind ----------
func is_ready(id: int) -> bool:
	return id == 1 or (peers.has(id) and bool(peers[id].get("rdy", false)))

func ready_count() -> Array:
	var n := 0
	var g := 0
	for id in peers:
		if id != 1:
			g += 1
			if is_ready(id):
				n += 1
	return [n, g]

func all_ready() -> bool:
	var c := ready_count()
	return c[0] == c[1]

## Gast: eigene Bereit-Meldung umschalten
func toggle_ready() -> void:
	if not active or is_host or in_round or not ok():
		return
	_rdy.rpc_id(1, not is_ready(me))

@rpc("any_peer", "reliable")
func _rdy(on: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host or in_round or not peers.has(id):
		return
	peers[id].rdy = on
	notice.emit("%s ist %s" % [peers[id].name, "bereit" if on else "doch noch nicht bereit"])
	_send_lobby()

func _on_left(id: int) -> void:
	if not peers.has(id):
		return
	var n: String = peers[id].name
	klog("Mitspieler weg: Platz %d" % peers[id].slot)
	peers.erase(id)
	if raid:
		raid.left(id, n)
	if is_host:
		_send_lobby()
	notice.emit("%s hat die Gruppe verlassen" % n)

# ---------- Runde ----------
func start_round() -> bool:
	if not is_host or in_round or not can_start():
		return false
	in_round = true
	# nach der Runde meldet sich jeder neu bereit
	for id in peers:
		if id != 1:
			peers[id].rdy = false
	raid = null
	_early = []
	var ids := peers.keys()
	ids.sort()
	_send_lobby()
	var cfg := {"map": map, "seed": randi(), "rank": Data.rank(), "stufe": stufe, "ids": ids, "auf": Data.auf_start(map, stufe)}
	if mode == "pvp":
		# PvP: immer die normale Kartengröße, kein Rang (es gibt keine Ernter)
		cfg.stufe = 0
		cfg.rank = 0
		cfg.pvp = true
		cfg.nomach = no_mach
	klog("Runde startet: %s, Reiter-Modus %s" % ["PvP" + (" ohne Maschinen" if cfg.get("nomach", false) else "") if cfg.get("pvp", false) else "PvE", mode])
	_start.rpc(cfg)
	round_start.emit(cfg)
	return true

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
				pp.set_timeout(48, 20000, 40000)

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
