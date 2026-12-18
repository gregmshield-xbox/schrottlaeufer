extends Node
## Solo-Runde auf einer Schwierigkeit (STUFE=0..2, MAP=0..5): Senderteil holen, zum Ausgang, Extraktion.
var main
var res_ok := false
var res_txt := ""

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.stufe = int(OS.get_environment("STUFE")) if OS.get_environment("STUFE") != "" else 2
	var m := int(OS.get_environment("MAP")) if OS.get_environment("MAP") != "" else 0
	var pp := [0, 0, 0, 0, 0, 0]
	for i in m: pp[i] = 1
	Data.S.parts = pp
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.8).timeout
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.3).timeout
	if main.story.visible:
		main.close_story()
	Data.S.map = Data.cur_map()
	main.start_raid()
	for i in 5: await get_tree().process_frame
	var r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	r.ended.connect(func(ok, ti, tx): res_ok = ok; res_txt = tx)
	var e0 = r.en[0]
	print("SOLO Stufe %s, Gebiet %d, W %d, Ernter %d, Leben Drohne %d (normal 55), Schaden× %.2f, Beute× %.2f" % [Data.mach_stufe().n, r.map_i, int(r.W), r.en.size(), int(r.en.filter(func(e): return e.t == "d")[0].mx), Data.dmg_mul(), r.M.loot])
	# Kiste plündern
	var c = r.crates[0]
	var p0: Dictionary = r.pouch.duplicate()
	r.loot(c)
	print("SOLO Kiste: vorher %s nachher %s" % [p0, r.pouch])
	# Teil holen
	for i in 90:
		if not r.over:
			r.p.hp = 9999
			if not r.carry:
				r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
		await get_tree().process_frame
	print("SOLO trägt Teil=", r.carry)
	var L = r.lifts[0]
	var t0 := Time.get_ticks_msec()
	while not r.over and Time.get_ticks_msec() - t0 < 120000:
		r.p.hp = 9999
		if r.beam_t <= 0:
			r.p.x = L.x; r.p.y = L.y; r.pa = -1e9; r.el = 0.0
		await get_tree().process_frame
	print("SOLO Extraktion ok=%s Teile=%s Text=%s" % [res_ok, Data.S.parts, res_txt.replace("\n", " | ")])
	print("SOLO FERTIG")
	get_tree().quit()
