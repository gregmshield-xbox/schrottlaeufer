extends Node
## Sichtprüfung Karten: Außenansicht eines Hauses und Blick von innen.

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
		var t0 := Time.get_ticks_msec()
		main.start_raid()
		for i in 3:
			await get_tree().process_frame
		var r = main.raid
		print("Karte ", m, " Aufbau ", Time.get_ticks_msec() - t0, " ms, Häuser begehbar ", r.hbld.size(), " W ", r.W)
		r.en.clear()
		for h in r.hu:
			h.hp = 0
		r.p.hp = 99999
		if r.hbld.size() > 0:
			var hb = r.hbld[0]
			for x in r.hbld:
				if x[3] == ("bunker" if m == 3 else "house"):
					hb = x
					break
			var w = hb[0]
			# außen: vor dem ersten Eingang
			var sd: int = 0
			var mid := 0.0
			for k in 4:
				if hb[1].door_spans[k].size() > 0:
					sd = k
					mid = (hb[1].door_spans[k][0][0] + hb[1].door_spans[k][0][1]) / 2
					break
			var door := Vector2.ZERO
			var outv := Vector2.ZERO
			match sd:
				0: door = Vector2(w.x + mid, w.y); outv = Vector2(0, -1)
				1: door = Vector2(w.x + w.w, w.y + mid); outv = Vector2(1, 0)
				2: door = Vector2(w.x + w.w - mid, w.y + w.h); outv = Vector2(0, 1)
				3: door = Vector2(w.x, w.y + w.h - mid); outv = Vector2(-1, 0)
			var pos: Vector2 = door + outv * 200
			for k in 30:
				if not r.in_house(pos.x, pos.y, 40) and not r.in_wall(pos.x, pos.y, 30):
					break
				pos += outv * 20
			pos += outv * 60
			r.p.x = pos.x; r.p.y = pos.y
			r.p.ang = atan2(-outv.y, -outv.x)
			r.p.pitch = 0.1
			for i in 25:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "96_map%d_aussen.png" % m)
			# innen: in der Mitte, Blick zum Eingang
			var c := Vector2(w.x + w.w / 2, w.y + w.h / 2)
			var inside := c.lerp(door, 0.25)
			r.p.x = inside.x; r.p.y = inside.y
			r.p.ang = atan2(door.y - inside.y, door.x - inside.x) + 0.5
			r.p.pitch = 0.05
			for i in 25:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "96_map%d_innen.png" % m)
			print("  Bilder Karte ", m)
		r.end(true)
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
