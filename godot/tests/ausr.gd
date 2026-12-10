extends Node
## Test: Ausrüstung (Patronen- und Verbandsgrenzen je Stufe), Nachladen aus dem Vorrat, Werkstatt-Ausbau.
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	Data.S.own = ["ar", "sg"]
	Data.S.load = ["ar", "sg"]
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	for lv in [1, 2, 3]:
		Data.S.ausr = lv
		Data.S.map = 0
		main.start_raid()
		for i in 5:
			await get_tree().process_frame
		var r = main.raid
		var tot: int = r.res
		for id in r.slots:
			tot += r.ammo[id]
		print("Stufe %d: Patronen gesamt %d (Magazine %s, Vorrat %d), Verbände %d" % [lv, tot, str(r.ammo), r.res, r.heals])
		if lv == 1:
			# alles leer schießen und nachladen
			r.p.hp = 99999
			r.en.clear()
			var shots := 0
			for i in 2000:
				var w = r.cur_w()
				if r.ammo[w.id] > 0:
					r.ammo[w.id] -= 1
					shots += 1
				elif r.res > 0:
					r.reload()
					r.rel_t = 0.001
					await get_tree().process_frame
				else:
					break
			print("  verschossen (AR): %d, danach Vorrat %d" % [shots, r.res])
			r.reload()
			r.heal(); r.p.hp = 1; r.heal()
			print("  Verbände nach Benutzen: %d" % r.heals)
		main.raid.end(false, "Test")
		await get_tree().create_timer(0.3).timeout
		main.back_to_hub()
		await get_tree().create_timer(0.3).timeout
	# Werkstatt-Ausbau
	Data.S.ausr = 1
	Data.S.mat = {"s": 100, "e": 50, "k": 20}
	main.hub._build_ausr()
	print("Ausbau: Stufe ", Data.S.ausr, " Material ", Data.S.mat)
	main.hub._build_ausr()
	main.hub._build_ausr()
	print("Ausbau: Stufe ", Data.S.ausr, " Material ", Data.S.mat)
	get_tree().quit()
