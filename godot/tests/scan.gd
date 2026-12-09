extends Node
## Test: Markieren beschreibt das Ziel unter dem Fadenkreuz.

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	var out := OS.get_environment("SHOTS")
	Data.S.map = 0
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.p.hp = 99999
	r.en.clear()
	for h in r.hu:
		h.hp = 0
	# freien Platz suchen
	var pos := Vector2(r.p.x, r.p.y)
	r.p.ang = 0.0
	r.p.pitch = 0.05
	var wk = r.mk(pos + Vector2(150, 0), "w")
	r.en.append(wk)
	for i in 10:
		wk.x = pos.x + 150; wk.y = pos.y
		await get_tree().process_frame
	r.scan()
	print("Titel: ", r.scan_info.title)
	for l in r.scan_info.lines:
		print("  ", l)
	print("Markiert: ", wk.mark > 0)
	r.scan_cd = 0
	r.p.ang = PI
	await get_tree().process_frame
	r.scan()
	print("Daneben: ", r.scan_info.title)
	r.p.ang = 0.0
	r.scan_cd = 0
	for i in 3:
		await get_tree().process_frame
	r.scan()
	for i in 8:
		wk.x = pos.x + 150; wk.y = pos.y
		await get_tree().process_frame
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "scan.png")
	get_tree().quit()
