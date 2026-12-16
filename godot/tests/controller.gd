extends Node
## Controller: Zielhilfe nach Mausklick, Pause beim Trennen, Stick-Tempo und umgekehrter Blick,
## Story blättern mit dem zweiten Controller, Hinweise für Maus und Controller.
var fehler := 0

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.raids = 3
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.8).timeout
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.5).timeout
	if main.story.visible:
		main.close_story()
	var hub = main.hub
	# Hinweise: zuletzt benutztes Gerät zählt
	hub._tab("opt", false)
	await _w(3)
	_btn(0)
	await _w(2)
	for b in hub.buttons():
		if b.get_meta("key", "") == "psBtn":
			b.grab_focus()
	await get_tree().create_timer(0.8).timeout
	_ist("Hinweis Controller", hub.tiplbl.text.begins_with("Wie schnell"))
	_maus(Vector2(5, 5))
	await _w(3)
	_ist("Hinweis wechselt zur Maus", Sfx.pad_on and not Sfx.last_pad and hub.tiplbl.text == hub.TIP_IDLE)
	# Einstellungen
	hub._opt("psBtn")
	_ist("Stick-Tempo schnell", Data.S.ps == "schnell" and Data.pad_speed() == 1.3)
	hub._opt("pinvBtn")
	_ist("Blick umgekehrt", Data.S.pinv == true)
	hub._opt("pinvBtn")
	Data.S.ps = "normal"
	# Story mit Controller Nummer 2
	hub._tab("gesch", false)
	await _w(4)
	_achse(1, JOY_AXIS_RIGHT_Y, 1.0)
	await get_tree().create_timer(0.4).timeout
	_ist("Story mit zweitem Controller", hub.story_scroll.scroll_vertical > 0)
	_achse(1, JOY_AXIS_RIGHT_Y, 0.0)
	# Raid
	main.start_raid()
	await _w(5)
	var r = main.raid
	for e in r.en:
		e.x = -9000.0
	r.p.hp = 9999
	Data.S.aa = "aus"
	var n := await _drehung(r, "normal", false)
	var s := await _drehung(r, "sehr schnell", false)
	var u := await _drehung(r, "normal", true)
	print("Drehung normal %s, sehr schnell %s, umgekehrt %s" % [n, s, u])
	_ist("Tempo wirkt", absf(s.x / n.x - 1.6) < 0.05)
	_ist("Umkehren wirkt", n.y * u.y < 0 and n.x * u.x > 0)
	Data.S.pinv = false
	Data.S.ps = "normal"
	# Zielhilfe: ein Ernter direkt vor der Figur
	Data.S.aa = "normal"
	var zh := await _hilfe(r)
	_ist("Zielhilfe mit Controller", zh)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.last_pad = false
	zh = await _hilfe(r)
	print("Maus gefangen: ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	_ist("keine Zielhilfe mit Maus", not zh)
	_achse(0, JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _w(2)
	zh = await _hilfe(r)
	_ist("Zielhilfe kommt mit Controller zurück", zh)
	_achse(0, JOY_AXIS_TRIGGER_LEFT, 0.0)
	# Trennen
	await _w(2)
	Input.joy_connection_changed.emit(5, false)
	_ist("fremder Controller weg: keine Pause", not r.paused)
	Input.joy_connection_changed.emit(0, false)
	await _w(2)
	_ist("benutzter Controller weg: Pause", r.paused and main.pause_o.visible)
	main.set_pause(false)
	Sfx.pad_dev = 0
	Sfx.last_pad = false
	Input.joy_connection_changed.emit(0, false)
	_ist("mit Maus gespielt: keine Pause", not r.paused)
	print("CONTROLLER Fehler: ", fehler)
	get_tree().quit(1 if fehler else 0)

func _ist(n: String, ok: bool) -> void:
	print(("ok      " if ok else "FEHLER  ") + n)
	if not ok:
		fehler += 1

## Drehung je Sekunde mit festem Zeitschritt
func _drehung(r, ps: String, inv: bool) -> Vector2:
	Data.S.ps = ps
	Data.S.pinv = inv
	_achse(0, JOY_AXIS_RIGHT_X, 0.8)
	_achse(0, JOY_AXIS_RIGHT_Y, 0.8)
	await _w(2)
	r.p.pitch = 0.0
	var a: float = r.p.ang
	r._player_step(0.05)
	var v := Vector2(r.p.ang - a, r.p.pitch) / 0.05
	_achse(0, JOY_AXIS_RIGHT_X, 0.0)
	_achse(0, JOY_AXIS_RIGHT_Y, 0.0)
	await _w(2)
	return v

## Findet die Zielhilfe einen Ernter in freier Sicht vor der Figur?
func _hilfe(r) -> bool:
	var e = r.en[0]
	for i in 72:
		r.p.ang = i * TAU / 72.0
		r.p.pitch = 0.0
		e.x = r.p.x + cos(r.p.ang) * 200.0
		e.y = r.p.y + sin(r.p.ang) * 200.0
		r._player_step(0.001)
		if r.aa_t != null:
			e.x = -9000.0
			return true
	e.x = -9000.0
	return false

func _w(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _btn(dev: int) -> void:
	for p in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_DPAD_DOWN
		e.pressed = p
		e.device = dev
		Input.parse_input_event(e)

func _achse(dev: int, ax: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = ax
	e.axis_value = v
	e.device = dev
	Input.parse_input_event(e)

func _maus(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = Vector2(20, 0)
	Input.parse_input_event(e)
