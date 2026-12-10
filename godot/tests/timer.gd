extends Node
## Test: Countdown oben in der Mitte und Taste T (5 Sekunden).
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	main.start_raid()
	for i in 10:
		await get_tree().process_frame
	var r = main.raid
	r.p.hp = 9999
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_T
	ev.keycode = KEY_T
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 6:
		await get_tree().process_frame
	print("Rest nach T: %.1f s" % (Data.RAID_T - r.t))
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "timer.png")
	var fr := 0
	while r.nuke_t <= 0.0 and fr < 400:
		await get_tree().process_frame
		fr += 1
	print("Bombe startet nach %.1f s" % (fr / 30.0))
	get_tree().quit()
