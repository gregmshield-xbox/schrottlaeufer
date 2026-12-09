extends Node
## Sichtprüfung Ernter: Läufer und Drohne vor der Kamera.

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
	Data.S.map = 1
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.p.hp = 99999
	r.p.mx = 99999
	for h in r.hu:
		h.hp = 0
	var sp: Vector2 = Vector2(r.p.x, r.p.y)
	r.p.ang = -PI / 2
	r.p.pitch = 0.02
	var fw := Vector2(cos(r.p.ang), sin(r.p.ang))
	var side := Vector2(-fw.y, fw.x)
	var wk = r.mk(sp + fw * 115 + side * 35, "w")
	var dr = r.mk(sp + fw * 105 - side * 45, "d")
	dr.h = 62.0
	dr.th = 62.0
	r.en.clear()
	r.en.append(wk)
	r.en.append(dr)
	for k in 3:
		for e in r.en:
			e.x = (sp + fw * 115 + side * 35).x if e == wk else (sp + fw * 105 - side * 45).x
			e.y = (sp + fw * 115 + side * 35).y if e == wk else (sp + fw * 105 - side * 45).y
			e.fa = [PI * 0.9, PI * 0.6, -PI * 0.3][k]
			e.aw = 0.0
			e.st = ["patrol", "sus", "hunt"][k]
			e.vx = 40.0
			e.vy = 0.0
		for i in 3:
			await get_tree().process_frame
			for e in r.en:
				e.x = (sp + fw * 115 + side * 35).x if e == wk else (sp + fw * 105 - side * 45).x
				e.y = (sp + fw * 115 + side * 35).y if e == wk else (sp + fw * 105 - side * 45).y
				e.fa = [PI * 0.9, PI * 0.6, -PI * 0.3][k]
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "90_enemy_%d.png" % k)
		print("Bild ", k)
	get_tree().quit()
