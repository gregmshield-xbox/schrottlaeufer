extends Node
## Sichtprüfung Gebäude (Kenney).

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
	var ml := [0, 1, 2, 3, 4, 5]
	if OS.get_environment("MAPS") != "":
		ml = Array(OS.get_environment("MAPS").split(",")).map(func(v): return int(v))
	for m in ml:
		Data.S.map = m
		main.start_raid()
		for i in 5:
			await get_tree().process_frame
		var r = main.raid
		r.en.clear()
		r.p.hp = 99999
		var best = null
		for w in r.walls:
			if w.mast or w.wagon or w.car:
				continue
			var cx: float = w.x + w.w / 2
			var cz: float = w.y + w.h + 300
			if w.hgt > 200 and cz < r.W - 40 and not r.in_wall(cx + 60, cz, 40):
				best = w
				break
		if best:
			r.p.x = best.x + best.w / 2 + 60
			r.p.y = best.y + best.h + 300
			r.p.ang = -PI / 2
			r.p.pitch = 0.18
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "80_bld_%d.png" % m)
		print("Karte ", m, " ok")
		r.end(true)
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
