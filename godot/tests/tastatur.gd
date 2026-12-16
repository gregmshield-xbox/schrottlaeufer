extends Node
## Bildschirmtastatur im Koop-Reiter: A im Textfeld öffnet sie, Tasten tippen,
## B löscht, Y Leerzeichen, Start schließt. Bild nach SHOTS (z. B. /tmp/shots/).
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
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
	var fehler := 0
	hub._tab("koop", false)
	await _w(6)
	# Code-Feld: nur Großbuchstaben
	hub.code_in.grab_focus()
	await _w(2)
	await _pad(JOY_BUTTON_A)
	print("Tastatur offen: ", hub.kbd.visible)
	if not hub.kbd.visible:
		fehler += 1
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "tastatur.png")
	await _pad(JOY_BUTTON_A)            # Q
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)            # W
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)            # S (Zeile darunter)
	await _pad(JOY_BUTTON_B)            # löscht S
	await _pad(JOY_BUTTON_Y)            # Leerzeichen
	await _pad(JOY_BUTTON_LEFT_SHOULDER) # darf den Reiter nicht wechseln
	var k := InputEventKey.new()
	k.pressed = true
	k.keycode = KEY_K
	k.unicode = "k".unicode_at(0)
	Input.parse_input_event(k)
	await _w(2)
	await _pad(JOY_BUTTON_START)        # fertig
	print("Code: '%s' | Reiter: %s | Tastatur offen: %s | Fokus: %s" % [hub._code_txt, hub.cur_tab, hub.kbd.visible, get_viewport().gui_get_focus_owner()])
	if hub._code_txt != "QW K" or hub.cur_tab != "koop" or hub.kbd.visible:
		fehler += 1
	# Namensfeld: Groß/klein, speichert den Namen
	hub.name_in.grab_focus()
	await _w(2)
	await _pad(JOY_BUTTON_A)
	for i in 6:
		await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_A)            # Q
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)    # Zeile mit ⇧
	await _pad(JOY_BUTTON_A)            # klein
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_A)            # y
	await _pad(JOY_BUTTON_START)
	print("Name: '%s' (S.pname '%s')" % [hub.name_in.text if is_instance_valid(hub.name_in) else "?", Data.S.pname])
	if Data.S.pname != "Qy":
		fehler += 1
	print("TASTATUR Fehler: ", fehler)
	get_tree().quit()

func _w(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _pad(b: JoyButton) -> void:
	for p in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = p
		e.device = 0
		Input.parse_input_event(e)
		await _w(2)
