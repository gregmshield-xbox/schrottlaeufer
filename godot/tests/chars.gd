extends Node
## Nahaufnahme der Läufer-Figuren.

func _ready() -> void:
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
	r.walls.clear()
	r.en.clear()
	var out := OS.get_environment("SHOTS")
	for k in 2:
		var h = r.hu[k]
		h.rev = true
		h.st = "patrol"
		h.x = r.p.x + cos(r.p.ang) * 95 + sin(r.p.ang) * (25 if k == 0 else -25)
		h.y = r.p.y + sin(r.p.ang) * 95 - cos(r.p.ang) * (25 if k == 0 else -25)
	r.p.pitch = -0.05
	r.p.hp = 99999
	r.p.mx = 99999
	for i in 20:
		for k in 2:
			var h = r.hu[k]
			h.fa = atan2(r.p.y - h.y, r.p.x - h.x) + (0.6 if k == 0 else -0.6)
			h.has_w = true; h.wx = h.x; h.wy = h.y; h.c = null
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "60_chars.png")
	print("Figuren: ", r.hu[0].n, " / ", r.hu[1].n)
	get_tree().quit()
