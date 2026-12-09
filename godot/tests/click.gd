extends Node

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.raids = 1
	Data.S.seen = [0]
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	var k: float = DisplayServer.window_get_size().x / get_viewport().get_visible_rect().size.x
	var b: Button = main.hub.startbar
	var c := b.get_global_rect().get_center() * k
	var mm := InputEventMouseMotion.new()
	mm.position = c
	mm.global_position = c
	Input.parse_input_event(mm)
	await get_tree().process_frame
	for pr in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = c
		e.global_position = c
		e.pressed = pr
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pr else 0
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame
	print("Raid gestartet per Klick: ", main.raid != null)
	if main.raid:
		var q: Button = main.raid.hud.quit
		await get_tree().process_frame
		_scan(get_tree().root, q.get_global_rect().get_center())
		print("win ", DisplayServer.window_get_size(), " vis ", get_viewport().get_visible_rect(), " final ", get_viewport().get_final_transform(), " k ", k)
		print("quit rect ", q.get_global_rect(), " vis ", q.is_visible_in_tree(), " filter ", q.mouse_filter)
		for n in 2:
			var qc: Vector2 = get_viewport().get_final_transform() * (q.get_global_rect().position + Vector2(4, 16))
			mm = InputEventMouseMotion.new()
			mm.position = qc
			mm.global_position = qc
			Input.parse_input_event(mm)
			await get_tree().process_frame
			for pr in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = qc
				e.global_position = qc
				e.pressed = pr
				e.button_mask = MOUSE_BUTTON_MASK_LEFT if pr else 0
				Input.parse_input_event(e)
				await get_tree().process_frame
		await get_tree().process_frame
		print("Aufgeben: ", main.raid.over, " Ergebnis sichtbar: ", main.res_o.visible)
	get_tree().quit()

func _scan(n: Node, pt: Vector2) -> void:
	for c in n.get_children():
		if c is Control and c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(pt):
			print("Control: ", c.get_path(), " ", c.get_class(), " ", c.mouse_filter)
		_scan(c, pt)
