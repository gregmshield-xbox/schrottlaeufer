extends Node
## Ton, Musik, Sprachausgabe und Vibration (Autoload "Sfx").

const NAMES := ["gun_rf", "gun_ar", "gun_rl", "gun_sg", "gun_sn", "mech_pump", "mech_bolt", "reload_a", "reload_b", "reload_rf", "reload_ar", "reload_rl", "reload_sg", "reload_sn", "swap", "empty",
	"enemy_w", "enemy_d", "npc_shot", "boom", "explo", "alert", "breath", "hurt", "heal", "loot", "pickup", "fanfare", "emp_charge", "emp_blast", "beep", "win", "fog", "impact",
	"hit_0", "hit_1", "hit_2", "hit_h_0", "hit_h_1", "hit_h_2", "bimp_0", "bimp_1", "bimp_2", "bimp_3", "hum", "laser_charge", "laser", "rocket", "rocket_hit", "mg", "mg_0", "mg_1", "mg_2", "mg_3", "mg_loop", "mg_tail", "ar_loop", "ar_tail", "flame", "whiz", "siren", "nuke_fall", "nuke", "pvp_kill", "pvp_double", "pvp_multi", "jump"]

## Anzahl der Schritt-Klänge step_0 … (aus Gregs laufen.mp3, tests/make_schritte.py)
const STEPS := 8
## Gesamtlautstärke der Schritte (Greg 18.12.: „etwas leiser“, seit 1.00081)
const STEP_VOL := 0.7

## Lautstärke der PvP-Musik (leiser als Schüsse)
const PVP_MUS_DB := -9.0

var streams := {}
var pool: Array[AudioStreamPlayer] = []
var pool3d: Array[AudioStreamPlayer3D] = []
var music: AudioStreamPlayer
var music_tw: Tween
## Hintergrundmusik im PvP-Raid (seit 1.00071)
var pvp_mus: AudioStreamPlayer
var pvp_tw: Tween
var voices: Array = []
var pad_dev := -1          ## zuletzt benutzter Controller
var pad_on := false
## zuletzt benutzt: true = Controller, false = Maus oder Tastatur
var last_pad := false
## der gerade benutzte Controller wurde getrennt
signal pad_lost

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var s = load("res://assets/audio/%s.wav" % n)
		if s:
			streams[n] = s
	for i in STEPS:
		var s = load("res://assets/audio/step_%d.wav" % i)
		if s:
			streams["step_%d" % i] = s
	for nr in Data.VOICE.values():
		for g in ["w", "m"]:
			var vs = load("res://assets/audio/stimmen/%s_%s.wav" % [nr, g])
			if vs:
				streams["v%s_%s" % [nr, g]] = vs
	for ln in ["hum", "flame", "mg_loop", "ar_loop"]:
		var h: AudioStreamWAV = streams.get(ln)
		if h:
			h.loop_mode = AudioStreamWAV.LOOP_FORWARD
			h.loop_begin = 0
			h.loop_end = int(h.get_length() * h.mix_rate) - 1
	for i in 20:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	music = AudioStreamPlayer.new()
	var m = load("res://assets/audio/music.ogg")
	if m:
		m.loop = true
		music.stream = m
	music.volume_db = -80
	add_child(music)
	pvp_mus = AudioStreamPlayer.new()
	var pm = load("res://assets/audio/pvp_musik.ogg")
	if pm:
		pm.loop = true
		pvp_mus.stream = pm
	pvp_mus.volume_db = -80
	add_child(pvp_mus)
	apply_sound()
	_load_voices()
	Input.joy_connection_changed.connect(_on_joy)
	for d in Input.get_connected_joypads():
		pad_dev = d
		pad_on = true
		last_pad = true

func _on_joy(dev: int, connected: bool) -> void:
	var lost := false
	if connected:
		pad_dev = dev
		last_pad = true
	elif dev == pad_dev:
		lost = last_pad
		last_pad = false
		var l := Input.get_connected_joypads()
		pad_dev = l[0] if l.size() else -1
	pad_on = Input.get_connected_joypads().size() > 0
	if lost:
		pad_lost.emit()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed:
		pad_dev = e.device
		pad_on = true
		last_pad = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		pad_dev = e.device
		pad_on = true
		last_pad = true
	elif e is InputEventMouseMotion:
		# kleines Zittern der Maus zählt nicht
		if e.relative.length() > 2.0:
			last_pad = false
	elif (e is InputEventMouseButton or e is InputEventKey) and e.pressed:
		last_pad = false

func apply_sound() -> void:
	AudioServer.set_bus_mute(0, not Data.S.get("snd", true))

func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	if not Data.S.snd or not streams.has(n):
		return
	var best: AudioStreamPlayer = null
	var bt := -1.0
	for p in pool:
		if not p.playing:
			best = p
			break
		var pos := p.get_playback_position()
		if pos > bt:
			bt = pos
			best = p
	best.stream = streams[n]
	best.volume_db = linear_to_db(maxf(vol, 0.0001))
	best.pitch_scale = pitch
	best.play()

var _last_step := -1
## eigener Zufall, damit die Schritte nie den Zufall der Karte verschieben (Koop)
var _rng := RandomNumberGenerator.new()
## gespielte Schritte (eigene, Mitspieler) – nur für tests/schritte.gd
var n_step := 0
var n_step_at := 0

## Zufälliger Schritt, nie zweimal derselbe hintereinander, Tonhöhe leicht verschieden
func _step_name() -> String:
	var i := _rng.randi() % STEPS
	if i == _last_step:
		i = (i + 1) % STEPS
	_last_step = i
	return "step_%d" % i

## eigener Schritt (seit 1.00080)
func step(vol := 0.45, pitch := 1.0) -> void:
	n_step += 1
	play(_step_name(), vol * STEP_VOL, pitch * _rng.randf_range(0.94, 1.06))

## Schritt eines Mitspielers an seiner Stelle
func step_at(parent: Node3D, pos: Vector3, vol := 0.55) -> void:
	n_step_at += 1
	play_at(parent, _step_name(), pos, vol * STEP_VOL)

## Geräusch an einer Stelle der Welt (Raid). parent = 3D-Szene.
func play_at(parent: Node3D, n: String, pos: Vector3, vol := 1.0) -> void:
	if not Data.S.snd or not streams.has(n) or parent == null:
		return
	var p: AudioStreamPlayer3D = null
	for q in pool3d:
		if is_instance_valid(q) and not q.playing and q.get_parent() == parent:
			p = q
			break
	if p == null:
		pool3d = pool3d.filter(func(q): return is_instance_valid(q))
		if pool3d.size() > 48:
			return
		p = AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 260.0
		p.max_distance = 1100.0
		p.panning_strength = 0.8
		parent.add_child(p)
		pool3d.append(p)
	p.stream = streams[n]
	p.volume_db = linear_to_db(maxf(vol, 0.0001))
	p.global_position = pos
	p.play()

func hit() -> void:
	var n := ("hit_%d" if randf() < 0.5 else "hit_h_%d") % randi_range(0, 2)
	play(n, 0.9, randf_range(0.94, 1.06))

func hit_body() -> void:
	hit()

# ---------- Musik ----------
func music_start() -> void:
	if not Data.S.snd or Data.S.get("mus", true) == false or music.stream == null:
		return
	if music.playing and music.volume_db > -40:
		return
	if music_tw:
		music_tw.kill()
	if not music.playing:
		music.play()
	music_tw = create_tween()
	music_tw.tween_property(music, "volume_db", -3.0, 2.5).from(-40.0)

func music_stop() -> void:
	if not music.playing:
		return
	if music_tw:
		music_tw.kill()
	music_tw = create_tween()
	music_tw.tween_property(music, "volume_db", -60.0, 1.2)
	music_tw.tween_callback(music.stop)

## PvP-Raid: eigene Musik in Schleife (Schalter „Musik“ gilt auch hier)
func pvp_music_start() -> void:
	if not Data.S.snd or Data.S.get("mus", true) == false or pvp_mus.stream == null:
		return
	if pvp_tw:
		pvp_tw.kill()
	if not pvp_mus.playing:
		pvp_mus.play()
	pvp_tw = create_tween()
	pvp_tw.tween_property(pvp_mus, "volume_db", PVP_MUS_DB, 1.5).from(-40.0)

func pvp_music_stop() -> void:
	if not pvp_mus.playing:
		return
	if pvp_tw:
		pvp_tw.kill()
	pvp_tw = create_tween()
	pvp_tw.tween_property(pvp_mus, "volume_db", -60.0, 1.5)
	pvp_tw.tween_callback(pvp_mus.stop)

## Kill an einem Mitspieler: 1 = Kill, 2 = Double-Kill, ab 3 = Multi-Kill
func pvp_streak(n: int) -> void:
	play("pvp_kill" if n <= 1 else ("pvp_double" if n == 2 else "pvp_multi"), 1.0)

# ---------- Sprachausgabe ----------
func _load_voices() -> void:
	voices = []
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var vq := func(v: Dictionary) -> int:
		var n: String = v.get("name", "")
		var q := 0
		if n.to_lower().contains("natural") or n.to_lower().contains("neural") or n.to_lower().contains("online"):
			q += 4
		if n.to_lower().contains("google"):
			q += 2
		if n.to_lower().contains("microsoft"):
			q += 1
		return q
	if OS.get_name() == "Linux" and not FileAccess.file_exists("/usr/lib/x86_64-linux-gnu/libspeechd.so.2"):
		return
	voices = DisplayServer.tts_get_voices()
	voices.sort_custom(func(a, b): return vq.call(a) > vq.call(b))

func tts_ok() -> bool:
	return voices.size() > 0

## Aufnahme für einen Raider-Satz (leer = keine, dann Windows-Sprachausgabe)
func voice_key(text: String, fem: bool) -> String:
	var k := "v%s_%s" % [Data.VOICE.get(text, "00"), "w" if fem else "m"]
	return k if streams.has(k) else ""

func voice_ok() -> bool:
	return streams.has("v01_w") or tts_ok()

const FEM_RX := "(katja|hedda|amala|seraphina|louisa|elke|anna|petra|helena|marlene|vicki|sabine|hannah|aria|jenny|michelle|ava|emma|sonia|libby|female|zira|samantha|frau|weiblich)"
const MAL_RX := "(conrad|killian|florian|stefan|hans|markus|yannick|jonas|ralf|bernd|guy|davis|tony|ryan|eric|christopher|andrew|brian|male|david|mark|daniel|alex|mann|männlich)"

func speak(text: String, fem: bool, vi: int, pitch: float, rate: float, vol: float) -> void:
	if not tts_ok() or not Data.S.snd or Data.S.get("voice", true) == false:
		return
	var en := text.to_lower().begins_with("don't") or text.to_lower().begins_with("hey")
	var lang := "en" if en else "de"
	var all := voices.filter(func(v): return str(v.get("language", "")).to_lower().begins_with(lang))
	if all.is_empty():
		all = voices
	if all.is_empty():
		return
	var rx := RegEx.create_from_string("(?i)" + (FEM_RX if fem else MAL_RX))
	var pool_v := all.filter(func(v): return rx.search(str(v.get("name", ""))) != null)
	var vs := pool_v if pool_v.size() else all
	var v: Dictionary = vs[vi % vs.size()]
	DisplayServer.tts_speak(text, v.get("id", ""), int(clampf(vol, 0.0, 1.0) * 100), clampf(pitch, 0.1, 2.0), clampf(rate, 0.5, 2.0), 0, false)

func hush() -> void:
	if voices.size() > 0:
		DisplayServer.tts_stop()

# ---------- Vibration ----------
const RBM := {"aus": 0.0, "normal": 1.0, "stark": 1.5}

func rumble(weak: float, strong: float, ms: int) -> void:
	var m: float = RBM.get(Data.S.get("rb", "normal"), 1.0)
	if m <= 0.0:
		return
	if pad_on and pad_dev >= 0:
		Input.start_joy_vibration(pad_dev, minf(1.0, weak * m), minf(1.0, strong * m), ms / 1000.0)
	elif Data.touch_dev and OS.has_feature("mobile") and ms >= 90:
		Input.vibrate_handheld(int(ms * 0.6), clampf(maxf(weak, strong) * m, 0.1, 1.0))
