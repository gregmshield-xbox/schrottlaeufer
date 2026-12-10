extends Node
## Test: Zeitlimit, Warnungen, Atombomben-Sequenz, Raid verloren; Gebiet nach Stufe.
var out := ""
func shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + n + ".png")
		print("Bild ", n)

func _ready() -> void:
	out = OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.ok = 2
	print("Stufe ", Data.r_lvl(), " -> Gebiet ", Data.cur_map(), " ", Data.MAPS[Data.cur_map()].n)
	Data.S.ok = 0
	print("Stufe ", Data.r_lvl(), " -> Gebiet ", Data.cur_map())
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	var got := [false, "", ""]
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.ended.connect(func(ok, ti, tx): got[0] = ok; got[1] = ti; got[2] = tx)
	r.p.hp = 9999
	r.t = 555.0
	for i in 60:
		await get_tree().process_frame
	print("Warnstufe nach 2 s bei 45 s Rest: ", r.warn_lvl)
	r.t = 599.5
	var fr := 0
	var shots := {}
	while not r.over and fr < 600:
		await get_tree().process_frame
		fr += 1
		if r.nuke_t > 0.0:
			var k: float = r.NUKE_T - r.nuke_t
			if k > 1.6 and not shots.has(1):
				shots[1] = 1; await shot("nuke1_fall")
			if k > 3.0 and not shots.has(2):
				shots[2] = 1; await shot("nuke2_blitz")
			if k > 6.5 and not shots.has(3):
				shots[3] = 1; await shot("nuke3_pilz")
	print("Raid vorbei: ", r.over, " nach ", fr, " Bildern; ok=", got[0], " Titel=", got[1], " Text=", got[2])
	var alive := 0
	for e in r.en:
		if e.hp > 0:
			alive += 1
	print("Gegner lebend: ", alive, " Spieler-HP: ", r.p.hp)
	get_tree().quit()
