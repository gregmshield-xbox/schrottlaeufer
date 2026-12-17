extends Node
## Test: Ein Verband heilt vollständig, auch mit viel Leben (Panzerung + Rang).

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	Data.S.lv.panzer = 3
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	Data.S.map = 0
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.en.clear()
	var ok := true
	for start in [0.05, 0.5, 0.95]:
		r.heal_t = 0.0
		r.p.hp = r.p.mx * start
		r.heals = 1
		r.heal()
		var fr := 0
		while r.heal_t > 0 and fr < 200:
			fr += 1
			r.en.clear()
			await get_tree().process_frame
		var good: bool = is_equal_approx(r.p.hp, r.p.mx)
		ok = ok and good
		print("Start %d %% von %d Leben -> nach Verband %.1f  %s" % [roundi(start * 100), int(r.p.mx), r.p.hp, "OK" if good else "FEHLER"])
	print("ERGEBNIS: ", "OK" if ok else "FEHLER")
	get_tree().quit()
