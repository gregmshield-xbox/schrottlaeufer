extends Node
## Prüft, ob Schießen, Treffer, Beute und Kisten funktionieren.

func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.1).timeout
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	var e = r.en[0]
	r.p.x = e.x - 160
	r.p.y = e.y
	r.walls.clear()
	r.p.hp = 9999
	var hp0: float = e.hp
	r.mouse_down = true
	for i in 120:
		if e.hp > 0:
			r.p.ang = atan2(e.y - r.p.y, e.x - r.p.x)
			r.p.pitch = atan2(e.h - 52, 160.0)
		await get_tree().process_frame
	r.mouse_down = false
	print("bul mine: ", r.bul.filter(func(b): return b.mine).size(), " hm ", r.hm, " hmk ", r.hm_k)
	print("Ernter ", e.t, " HP ", hp0, " -> ", e.hp, " | Kills ", r.kills, " | Munition ", r.ammo, " | Tasche ", r.pouch)
	var c = r.crates[0]
	r.p.x = c.x; r.p.y = c.y
	for i in 60:
		await get_tree().process_frame
	print("Kiste offen: ", c.open, " Tasche ", r.pouch, " fx ", r.fxl.size())
	get_tree().quit()
