extends Node
## Bilder aus dem Inneren begehbarer Häuser. Umgebung: OUT (Ordner), MAP, SEED, Q, N (Anzahl Häuser, Standard 3).
var out := OS.get_environment("OUT")

func shot(name: String) -> void:
	for i in 10: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("BILD ", name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Data.S = Data.default_state()
	Data.S.raids = 1
	Data.S.q = OS.get_environment("Q") if OS.get_environment("Q") != "" else "mittel"
	var mp := int(OS.get_environment("MAP"))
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
	# Häuser nach Größe, mehrstöckige zuerst
	var hs: Array = []
	for hb in r.hbld:
		if hb[3] == "house":
			hs.append(hb)
	var multi := {}
	for L in r.lvls:
		if not L.tower:
			multi[L.w] = L
	hs.sort_custom(func(a, b): return (1e7 if multi.has(a[0]) else 0.0) + a[0].w * a[0].h > (1e7 if multi.has(b[0]) else 0.0) + b[0].w * b[0].h)
	var n := int(OS.get_environment("N")) if OS.get_environment("N") != "" else 3
	r.hud.visible = false
	var fc := Camera3D.new()
	fc.fov = 72
	r.add_child(fc)
	for e in r.en:
		e.hp = 9999
	for i in mini(n, hs.size()):
		var w = hs[i][0]
		var th: float = hs[i][4]
		var cx: float = w.x + w.w / 2
		var cz: float = w.y + w.h / 2
		var g: float = r.gh(cx, cz)
		r.p.x = w.x - 140
		r.p.y = cz
		var ix0: float = w.x + th + 12
		var iz0: float = w.y + th + 12
		var ix1: float = w.x + w.w - th - 12
		var iz1: float = w.y + w.h - th - 12
		# aus einer Ecke diagonal in die gegenüberliegende Ecke
		for v in [[Vector3(ix0, g + 44, iz0), Vector3(ix1, g + 25, iz1), "a"], [Vector3(ix1, g + 44, iz1), Vector3(ix0, g + 25, iz0), "b"], [Vector3(cx, g + 40, cz), Vector3(ix1, g + 70, cz), "c"]]:
			fc.global_position = v[0]
			fc.look_at(v[1], Vector3.UP)
			fc.make_current()
			await shot("haus%d_%s" % [i, v[2]])
		if multi.has(w):
			var gy: float = minf(minf(r.gh(w.x, w.y), r.gh(w.x + w.w, w.y)), minf(r.gh(w.x, w.y + w.h), minf(r.gh(w.x + w.w, w.y + w.h), r.gh(cx, cz))))
			fc.global_position = Vector3(ix0, gy + Ruins.FH + 44, iz1)
			fc.look_at(Vector3(ix1, gy + Ruins.FH + 20, iz0), Vector3.UP)
			await shot("haus%d_oben" % i)
	# Spielansicht im ersten Haus
	if hs.size() > 0:
		var w = hs[0][0]
		fc.current = false
		r.cam.make_current()
		r.hud.visible = true
		r.p.x = w.x + w.w * 0.3
		r.p.y = w.y + w.h * 0.5
		r.p.ang = 0.0
		r.p.pitch = 0.0
		await shot("spiel")
	print("FERTIG")
	get_tree().quit()
