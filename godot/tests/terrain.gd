extends Node
## Sichtprüfung Gelände: Blick zum Bergkranz.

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
	for m in [0, 4, 5]:
		Data.S.map = m
		main.start_raid()
		for i in 5:
			await get_tree().process_frame
		var r = main.raid
		r.en.clear()
		r.p.hp = 99999
		var sp: Vector2 = r.spot(0, null)
		for k in 400:
			var q: Vector2 = r.spot(0, null)
			if q.y < 420 and not r.in_wall(q.x, q.y + 120, 60):
				sp = q
				break
		r.p.x = sp.x; r.p.y = sp.y
		r.p.ang = -PI / 2
		r.p.pitch = 0.12
		for i in 15:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "70_terrain_%d.png" % m)
		print("cam ", r.cam.global_position, " gh(cam) ", r.gh(r.cam.global_position.x, r.cam.global_position.z), " gp ", r.gh(r.p.x, r.p.y), " pitch ", r.p.pitch, " fwd ", -r.cam.global_basis.z)
		for q in [Vector2(1100, 330), Vector2(1100, 0), Vector2(1100, -300), Vector2(300, 1100)]:
			printerr("  h ", q, " = ", r.gh(q.x, q.y))
		print("Karte ", m, " Höhe Mitte ", snappedf(r.gh(1100, 1100), 0.1), " Rand ", snappedf(r.gh(1100, -500), 0.1), " weit ", snappedf(r.gh(1100, -1300), 0.1))
		r.end(true)
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
