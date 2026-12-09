extends Node
## Test: feindliche Läufer lassen sich erschießen (auch auf Distanz, schnelle Kugeln).

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	Data.S.map = 4
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.en.clear()
	r.p.hp = 99999; r.p.mx = 99999
	var out := OS.get_environment("SHOTS")
	for dist in [120.0, 300.0, 600.0]:
		var h = null
		for x in r.hu:
			if x.hp > 0:
				h = x
				break
		h.disp = "feind"
		h.rev = true
		var tx: float = r.p.x
		var ty: float = r.p.y - dist
		var n := 0
		var killed := false
		for k in 120:
			h.x = tx; h.y = ty; h.vx = 0; h.vy = 0
			if k % 4 == 0 and h.hp > 0:
				# Kugel wie aus dem Sturmgewehr: 950 Einheiten/s, Brusthöhe
				r.shoot3(r.p.x, r.p.y, 40.0, tx + randf_range(-4, 4), ty, 36.0, 950.0, 9.0, true, 1.4, "p")
				n += 1
			await get_tree().process_frame
			if h.hp <= 0:
				killed = true
				break
		print("Abstand ", dist, ": Schüsse ", n, " getötet ", killed, " Leben ", h.hp)
		for i in 40:
			await get_tree().process_frame
		if dist == 120.0 and out != "":
			r.p.ang = -PI / 2
			r.p.pitch = 0.2
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "kill.png")
	get_tree().quit()
