extends Node
## Prüft die Touch-Steuerung (Laufen, Umsehen, Knöpfe) mit simulierten Fingern.

var k := 1.0

func touch(i: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = pos * k
	e.pressed = pressed
	Input.parse_input_event(e)

func drag(i: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = pos * k
	Input.parse_input_event(e)

func _ready() -> void:
	Data.S = Data.default_state()
	Data.touch_dev = true
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	var vs := get_viewport().get_visible_rect().size
	k = DisplayServer.window_get_size().x / vs.x
	if OS.get_environment("DBG_IN") != "":
		_scan(get_tree().root, Vector2(150, vs.y - 120))
		print("unhandled enabled: ", r.is_processing_unhandled_input())
	var x0: float = r.p.x
	var y0: float = r.p.y
	var a0: float = r.p.ang
	touch(0, Vector2(150, vs.y - 120), true)
	touch(1, Vector2(vs.x * 0.6, vs.y * 0.5), true)
	for i in 30:
		drag(0, Vector2(150, vs.y - 120 - 50))
		drag(1, Vector2(vs.x * 0.6 + i * 3, vs.y * 0.5))
		await get_tree().process_frame
		if i % 10 == 5 and OS.get_environment("DBG_IN") != "":
			print("am=", r.am, " ang=", r.p.ang)
	await RenderingServer.frame_post_draw
	var out := OS.get_environment("SHOTS")
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + "50_touch.png")
	touch(0, Vector2(150, vs.y - 70), false)
	touch(1, Vector2(vs.x * 0.6, vs.y * 0.5), false)
	await get_tree().process_frame
	print("Bewegt: ", snappedf(Vector2(r.p.x - x0, r.p.y - y0).length(), 0.1), " gedreht: ", snappedf(r.p.ang - a0, 0.01), " mv/am leer: ", r.mv == null and r.am == null)
	r.p.hp = 50
	var hb: Vector2 = r.hud.hb()
	touch(2, hb, true)
	await get_tree().process_frame
	touch(2, hb, false)
	await get_tree().process_frame
	print("Heilung genutzt: ", r.heals == Data.ausr().med - 1, " Ducken vorher: ", r.p.crouch)
	touch(3, r.hud.cb(), true)
	await get_tree().process_frame
	touch(3, r.hud.cb(), false)
	print("Ducken nachher: ", r.p.crouch)
	var q: Rect2 = r.hud.quit_rect()
	for k in 2:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.position = q.get_center() * k
		mb.global_position = mb.position
		mb.button_mask = MOUSE_BUTTON_MASK_LEFT
		mb.pressed = true
		Input.parse_input_event(mb)
		await get_tree().process_frame
		mb = mb.duplicate()
		mb.button_mask = 0
		mb.pressed = false
		Input.parse_input_event(mb)
		await get_tree().process_frame
	await get_tree().process_frame
	print("Aufgeben per Doppeltipp: ", r.over, " Text: ", r.hud.quit.text, " Rect ", q, " k ", k)
	get_tree().quit()

func _input(e: InputEvent) -> void:
	if OS.get_environment("DBG_IN") != "":
		print("TEST _input ", e.get_class(), " handled? ", get_viewport().is_input_handled())

func _scan(n: Node, pt: Vector2) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().has_point(pt):
			print("STOP-Control: ", c.get_path(), " ", c.get_class(), " ", c.get_global_rect())
		_scan(c, pt)
