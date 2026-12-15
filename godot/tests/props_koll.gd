extends Node
## Prüft: Spieler kann nicht durch Fässer/Felsen laufen.
func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.3).timeout
	for m in [0, 4]:
		Data.S.map = m
		main.start_raid()
		for i in 10: await get_tree().process_frame
		var r = main.raid
		var pw: Array = r.walls.filter(func(w): return w.prop)
		var nk := 0
		for c in r.crates:
			if not c.sack: nk += 1
		print("Karte ", m, ": Hindernisse=", pw.size(), " (Fässer/Felsen/Sperren/Bäume/Schutt/Kisten), Kisten=", nk)
		var ok := 0
		var tried := 0
		for w in pw:
			var cx: float = w.x + w.w / 2
			var cz: float = w.y + w.h / 2
			# von links heranlaufen
			r.p.x = cx - w.w / 2 - 40
			r.p.y = cz
			var inside := false
			r.el = w.y0
			for i in 25:
				r.p.hp = 9999
				r.p.x += 4.0
				r.push_o(r.p, 15, r.el)
				if r.p.x > w.x - 10 and r.p.x < w.x + w.w + 10 and r.p.y > w.y - 10 and r.p.y < w.y + w.h + 10:
					inside = true
			tried += 1
			if not inside:
				ok += 1
			else:
				print("   durch: wand x=%.0f..%.0f z=%.0f..%.0f h=%.1f  spieler=%.0f,%.0f el=%.1f" % [w.x, w.x + w.w, w.y, w.y + w.h, w.hgt, r.p.x, r.p.y, r.el])
		var hid := 0
		for b in r.bushes.slice(0, 20):
			r.p.x = b.x - b.r - 40
			r.p.y = b.y
			for i in 30:
				r.p.x += 4.0
				r.push_o(r.p, 15, 0.0)
			if r.in_bush(r.p.x, r.p.y): hid += 1
		print("   an Busch gedrückt und versteckt: ", hid, " von ", mini(20, r.bushes.size()))
		print("   gegen Hindernis gelaufen: ", ok, " von ", tried, " nie hineingeraten")
		r.end(false, "test")
		await get_tree().process_frame
		main.back_to_hub()
		for i in 5: await get_tree().process_frame
	print("KOLL FERTIG")
	get_tree().quit()
