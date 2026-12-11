extends Node
## Prüft: begehbare Häuser haben zwei Türen, Fenster im Erdgeschoss, Durchspringen klappt.
func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	for mi in [0, 2, 5]:
		Data.S.map = mi
		main.start_raid()
		for i in 3: await get_tree().process_frame
		var r = main.raid
		var dc := {}
		for hb in r.hbld:
			var n := 0
			for sd in 4: n += hb[1].door_spans[sd].size()
			dc[n] = dc.get(n, 0) + 1
		print("FENSTER Gebiet ", mi, ": Häuser=", r.hbld.size(), " Türen je Haus=", dc, " Fenster=", r.wins.size())
		if mi == 0 and r.wins.size() > 0:
			for e in r.en: e.hp = 0
			var wn: Dictionary = r.wins[0]
			var start: Vector2 = wn.c + wn.n * 26.0
			r.p.x = start.x; r.p.y = start.y
			for i in 3: await get_tree().process_frame
			var found: int = r.win_near
			r.t_jump = true
			for i in 30: 
				r.p.hp = 999
				await get_tree().process_frame
			var now := Vector2(r.p.x, r.p.y)
			var side := signf((now - wn.c).dot(wn.n))
			print("FENSTER Sprung: Fenster erkannt=", found >= 0, " vorher außen, jetzt ", "innen" if side < 0 else "außen", " Abstand zur Wand=", snappedf(absf((now - wn.c).dot(wn.n)), 0.1))
		main.raid.end(false, "Test")
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
