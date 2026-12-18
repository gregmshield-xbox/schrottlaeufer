extends Node
## Bilder der Aufgaben-Objekte (seit 1.00079). Umgebung: OUT (Ordner), MAP (1..5), Q, SEED, PRE (Dateiname vorne).
## Je Art ein Bild (vorher/nachher bei Säule, Bunker, Sender), dazu eine Übersicht aus Spielersicht.
var out := OS.get_environment("OUT")
var pre := OS.get_environment("PRE")

func shot(name: String) -> void:
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + pre + name + ".png")
	print("BILD ", name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Data.S = Data.default_state()
	Data.S.raids = 1
	Data.S.q = OS.get_environment("Q") if OS.get_environment("Q") != "" else "mittel"
	var mp := int(OS.get_environment("MAP"))
	var pp := [0, 0, 0, 0, 0, 0]
	for i in mp: pp[i] = 1
	Data.S.parts = pp
	Data.S.map = mp
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.3).timeout
	if main.story.visible:
		main.close_story()
	main.start_raid({"map": mp, "seed": int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242})
	var r = main.raid
	r.rein = 1e9
	for i in 40:
		r.p.hp = 9999
		await get_tree().process_frame
	for e in r.en:
		e.hp = 9999
	# Übersicht aus Spielersicht
	await shot("uebersicht")
	r.hud.visible = false
	var fc := Camera3D.new()
	fc.fov = 60
	r.add_child(fc)
	var A = r.auf
	var seen := {}
	var list: Array = []
	# je Art eine Station, lieber eine im Freien (nicht in einem Haus)
	for pass_i in 2:
		for s in A.st:
			var drin := false
			for hb in r.hbld:
				var w = hb[0]
				if s.x > w.x - 20 and s.x < w.x + w.w + 20 and s.y > w.y - 20 and s.y < w.y + w.h + 20:
					drin = true
			if not seen.has(s.k) and (not drin or pass_i == 1):
				seen[s.k] = true
				list.append({"k": s.k, "x": s.x, "y": s.y, "s": s})
	if mp == 4:
		list.append({"k": "gen", "x": r.gen.x, "y": r.gen.y, "s": null})
	for o in list:
		var s = o.s
		var c := Vector2(r.W / 2, r.W / 2)
		var d := (c - Vector2(o.x, o.y)).normalized()
		if s != null and s.k == "bunker":
			d = d  # Tür zeigt zur Mitte
		var big := 1.0
		match o.k:
			"saeule", "sender": big = 1.8
			"bunker", "stw", "gen": big = 1.6
		var g: float = r.gh(o.x, o.y)
		# Blickrichtung ohne Mauer dazwischen suchen (Bunker: von vorn, die Tür zeigt zur Mitte)
		var dist := 120.0 * big
		var best := d.rotated(0.4)
		for k in 16:
			var dd := d.rotated(0.4 + (k + 1) / 2 * 0.4 * (1 if k % 2 == 0 else -1)) if k > 0 else d.rotated(0.4)
			var free := true
			for j in range(4, 11):
				var q := Vector2(o.x, o.y) + dd * dist * j / 10.0
				if r.in_wall(q.x, q.y, 12):
					free = false
			if free:
				best = dd
				break
		var cam := Vector3(o.x + best.x * dist, g + 45.0 * big, o.y + best.y * dist)
		r.p.x = cam.x + best.x * 60.0
		r.p.y = cam.z + best.y * 60.0
		r.pm.visible = false
		fc.global_position = cam
		fc.look_at(Vector3(o.x, g + 22.0 * big, o.y), Vector3.UP)
		fc.make_current()
		await shot(o.k)
		if s != null and s.k in ["saeule", "bunker", "sender"]:
			s.ok = true
			if s.k == "saeule":
				A.pr["hs"] = A.g("hs") | (1 << int(s.i))
			A._vis(s)
			await shot(o.k + "_fertig")
	get_tree().quit()
