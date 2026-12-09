extends Node
## Sichtprüfung Gegenstände: Auto, Waggon, Kiste, Landschaft.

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
	var shots := [[0, "car"], [3, "car2"], [2, "crate"], [4, "land"]]
	for sh in shots:
		Data.S.map = sh[0]
		main.start_raid()
		for i in 5:
			await get_tree().process_frame
		var r = main.raid
		r.en.clear()
		for h in r.hu:
			h.hp = 0
		r.p.hp = 99999
		var tx := 1100.0
		var ty := 1100.0
		var dist := 120.0
		if sh[1].begins_with("car") or sh[1] == "wagon":
			for w in r.walls:
				if (sh[1].begins_with("car") and w.car and not w.wagon) or (sh[1] == "wagon" and w.wagon):
					tx = w.x + w.w / 2; ty = w.y + w.h / 2
					if not r.in_wall(tx, ty + w.h / 2 + 110, 20):
						break
			dist = 130.0 if sh[1].begins_with("car") else 260.0
		elif sh[1] == "crate":
			for c in r.crates:
				if not c.sack and not r.in_wall(c.x, c.y + 70, 20) and r.hyp(c.x - r.lifts[0].x, c.y - r.lifts[0].y) > 300:
					tx = c.x; ty = c.y
					break
			dist = 70.0
		else:
			dist = 0.0
		r.p.x = tx + 40; r.p.y = ty + dist
		for k in 40:
			if not r.in_wall(r.p.x, r.p.y, 25):
				break
			r.p.y += 15
		r.p.ang = -PI / 2
		r.p.pitch = 0.12 if sh[1] == "crate" else 0.05
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "95_%s.png" % sh[1])
		print("Bild ", sh[1])
		r.end(true)
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
