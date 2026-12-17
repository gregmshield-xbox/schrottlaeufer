extends Node
## Vorher/Nachher-Bilder für Grafik-Entwürfe. Umgebung: OUT (Ordner), MAP, Q, FX (1 = PC-Effekte nachträglich an), STIL.
var out := OS.get_environment("OUT")

func shot(main, name: String) -> void:
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("BILD ", name)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Data.S = Data.default_state()
	Data.S.q = OS.get_environment("Q") if OS.get_environment("Q") != "" else "mittel"
	Data.S.map = int(OS.get_environment("MAP"))
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.3).timeout
	if main.story.visible:
		main.close_story()
	main.start_raid({"map": int(OS.get_environment("MAP")), "seed": int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 4242})
	var r = main.raid
	if OS.get_environment("FX") == "1":
		var e: Environment = r.env
		e.ssao_enabled = true
		e.ssao_radius = 16.0
		e.ssao_intensity = 2.4
		e.ssao_power = 1.6
		e.glow_enabled = true
		e.glow_intensity = 0.55
		e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	r.rein = 1e9
	for i in 60:
		r.p.hp = 9999
		await get_tree().process_frame
	if OS.get_environment("NUR") == "figur":
		await _figur(main, r)
		print("FERTIG")
		get_tree().quit()
		return
	# 1: Blick über die Häuser (Richtung mit den meisten Wänden in 150..700)
	var best_a := 0.0
	var best_n := -1
	for k in 16:
		var a := k * TAU / 16
		var nn := 0
		for w in r.walls:
			var dx: float = (w.x + w.w / 2.0) - r.p.x
			var dy: float = (w.y + w.h / 2.0) - r.p.y
			var d := sqrt(dx * dx + dy * dy)
			if d > 120 and d < 700 and absf(angle_difference(atan2(dy, dx), a)) < 0.3:
				nn += 1
		if nn > best_n:
			best_n = nn; best_a = a
	r.p.ang = best_a
	r.p.pitch = -0.05
	await shot(main, "1_haeuser")
	# 2: umdrehen
	r.p.ang = best_a + PI
	await shot(main, "2_ruecken")
	# 3: nächster großer Fels aus der Nähe
	var bestr = null
	for q in r.rock_list:
		if q.s > 1.5 and (bestr == null or r.hyp(q.x - r.p.x, q.z - r.p.y) < r.hyp(bestr.x - r.p.x, bestr.z - r.p.y)):
			bestr = Vector3(q.x, 0, q.z)
	if bestr != null:
		r.p.x = bestr.x - 70
		r.p.y = bestr.z
		r.p.ang = 0.0
		r.p.pitch = -0.3
		await shot(main, "3_fels")
	# 4: Bäume: Platz mit vielen Bäumen in der Nähe, aus etwas Abstand
	var bt = null
	var bn := -1
	for i in range(0, r.tree_list.size(), 3):
		var c: Vector2 = r.tree_list[i]
		var n := 0
		for o in r.tree_list:
			if c.distance_to(o) < 260:
				n += 1
		if n > bn:
			bn = n; bt = c
	if bt != null:
		var a0 := 0.7
		r.p.x = bt.x - cos(a0) * 230
		r.p.y = bt.y - sin(a0) * 230
		r.p.ang = a0
		r.p.pitch = 0.12
		await shot(main, "4_baeume")
		r.p.x = bt.x - cos(a0) * 90
		r.p.y = bt.y - sin(a0) * 90
		r.p.pitch = 0.3
		await shot(main, "5_baeume_nah")
		r.p.ang = a0 + PI
		r.p.pitch = 0.15
		await shot(main, "6_baeume_gegenrichtung")
	# 7/8: Haus von vorn und aus der Nähe (größtes Haus in der Nähe des Starts)
	var bh = null
	var bs := -1.0
	for h in r.houses:
		var hr: Rect2 = h
		var dd: float = r.hyp(hr.get_center().x - r.p.x, hr.get_center().y - r.p.y)
		var sc: float = hr.size.x * hr.size.y / (1.0 + dd * 0.5)
		if sc > bs:
			bs = sc; bh = hr
	if bh != null:
		var hc: Vector2 = bh.get_center()
		r.p.x = hc.x
		r.p.y = bh.end.y + 260
		r.p.ang = atan2(hc.y - r.p.y, 0.0)
		r.p.pitch = 0.1
		await shot(main, "7_haus")
		r.p.y = bh.end.y + 90
		r.p.x = hc.x + bh.size.x * 0.3
		r.p.ang = atan2(hc.y - r.p.y, hc.x - r.p.x)
		r.p.pitch = 0.15
		await shot(main, "8_haus_nah")
	# 9: Ernter aus der Nähe (Läufer, Drohne, Geschütz)
	for typ in ["w", "d", "t"]:
		var be = null
		for e in r.en:
			if e.t == typ and e.node != null and (be == null or r.hyp(e.x - r.p.x, e.y - r.p.y) < r.hyp(be.x - r.p.x, be.y - r.p.y)):
				be = e
		if be == null:
			continue
		r.p.hp = 9999
		r.p.x = be.x - 95
		r.p.y = be.y + 20
		r.p.ang = atan2(be.y - r.p.y, be.x - r.p.x)
		r.p.pitch = 0.2 if typ == "d" else 0.05
		await shot(main, "9_ernter_" + typ)
	await _figur(main, r)
	# Zeit pro Bild (nur Vergleich vorher/nachher, Software-Grafik)
	r.p.ang = best_a
	for i in 10: await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	for i in 30: await get_tree().process_frame
	print("MS_PRO_BILD %.1f" % ((Time.get_ticks_usec() - t0) / 30000.0))
	print("FERTIG")
	get_tree().quit()

func _figur(main, r) -> void:
	# 10: Spielfigur von vorn und schräg hinten (eigene Kamera, Spielkamera bleibt unverändert)
	if r.prun != null:
		r.p.ang = 0.7
		r.p.pitch = 0.0
		for i in 20: await get_tree().process_frame
		r.hud.visible = false
		var fc := Camera3D.new()
		fc.fov = 40
		r.add_child(fc)
		var pn: Node3D = r.prun
		var fw := Vector3(cos(r.p.ang), 0, sin(r.p.ang))
		var c0: Vector3 = pn.global_position + Vector3(0, 30, 0)
		for v in [["10_figur_vorn", fw * 80 + Vector3(0, 4, 0) + fw.cross(Vector3.UP) * 18], ["11_figur_hinten", -fw * 72 + Vector3(0, 12, 0) - fw.cross(Vector3.UP) * 30]]:
			fc.global_position = c0 + v[1]
			fc.look_at(c0, Vector3.UP)
			fc.make_current()
			await shot(main, v[0])
		fc.current = false
		r.cam.make_current()
		fc.queue_free()
		r.hud.visible = true
