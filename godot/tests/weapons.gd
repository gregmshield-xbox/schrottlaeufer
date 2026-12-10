extends Node
## Test: Laser-, Raketen-, Flammenwerfer-Drohnen und Läufer mit MG + Raketen (Schaden, Bilder).

var out := ""
var r

func shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + n + ".png")
		print("Bild ", n)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	out = OS.get_environment("SHOTS")
	Data.S.map = 0
	main.start_raid()
	await frames(5)
	r = main.raid
	for h in r.hu:
		h.hp = 0
	r.en.clear()
	var pos := Vector2(r.p.x, r.p.y)
	r.p.ang = 0.0
	r.p.pitch = 0.08
	var only := OS.get_environment("ONLY")
	for v in ["laser", "rakete", "flamme", "mg"]:
		if only != "" and v != only:
			continue
		r.p.hp = 9999; r.p.mx = 9999
		r.p.x = pos.x; r.p.y = pos.y
		var e = r.mk(pos + Vector2(220 if v != "flamme" else 150, 30), "d" if v != "mg" else "w")
		e.wv = v
		if v != "mg":
			e.h = 70; e.th = 70
		e.st = "hunt"; e.aw = 1.25
		r.en.append(e)
		var hp0: float = r.p.hp
		var shots := {}
		for i in 240:
			r.p.x = pos.x; r.p.y = pos.y
			e.aw = 1.25
			await get_tree().process_frame
			if out != "":
				if v == "laser" and e.chg > 0.0 and e.chg < 0.3 and not shots.has("a"):
					shots.a = 1; await shot("w_laser_zielen")
				if v == "laser" and r.beams.size() > 0 and not shots.has("b"):
					shots.b = 1; await shot("w_laser_schuss")
				if v == "rakete" and r.rkts.size() > 0 and not shots.has("a"):
					await frames(8)
					shots.a = 1; await shot("w_rakete_flug")
				if v == "flamme" and e.fl_on and not shots.has("a"):
					await frames(12)
					shots.a = 1; await shot("w_flamme")
				if v == "mg" and e.mg_n > 4 and not shots.has("a"):
					shots.a = 1; await shot("w_laeufer_mg")
				if v == "mg" and r.rkts.size() > 0 and not shots.has("b"):
					await frames(10)
					shots.b = 1; await shot("w_laeufer_rakete")
		print("%s: Schaden am Spieler in 8 s: %.0f, Raketen jetzt %d, Strahlen %d" % [v, hp0 - r.p.hp, r.rkts.size(), r.beams.size()])
		e.hp = 0
		r.enemy_die(e, Vector3(1, 0, 0))
		await frames(30)
	get_tree().quit()
