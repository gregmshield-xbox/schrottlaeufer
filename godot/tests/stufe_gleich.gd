extends Node
## Stufe oben rechts = Ausrüstungsstufe? Leben/Ausdauer im Raid passend? Bild nach SHOTS (z. B. /tmp/shots/).
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.raids = 8
	Data.S.ok = 6
	Data.S.ausr = 1
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.8).timeout
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.5).timeout
	if main.story.visible:
		main.close_story()
	var fehler := 0
	main.hub._tab("ausr", false)
	for i in 6:
		await get_tree().process_frame
	print("oben rechts: Stufe %s · %s" % [main.hub.lvl_big.text, main.hub.lvl_small.text])
	if main.hub.lvl_big.text != "1":
		fehler += 1
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "stufe_ausr1.png")
	# Ausbauen auf 2: Anzeige folgt
	Data.S.mat = {"s": 99, "e": 99, "k": 9}
	main.hub._build_ausr()
	for i in 4:
		await get_tree().process_frame
	print("nach Ausbau: Stufe %s · %s" % [main.hub.lvl_big.text, main.hub.lvl_small.text])
	if main.hub.lvl_big.text != "2":
		fehler += 1
	# Raid: Leben und Ausdauer
	Data.S.map = Data.cur_map()
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	print("Raid: Leben %d, Ausdauer %d (erwartet %d / %d)" % [int(r.p.mx), int(r.sta_max), 100 + Data.S.lv.panzer * 25 + 2 * Data.LV_HP, 100 + 2 * Data.LV_ST])
	if int(r.p.mx) != 100 + Data.S.lv.panzer * 25 + 2 * Data.LV_HP or int(r.sta_max) != 100 + 2 * Data.LV_ST:
		fehler += 1
	print("STUFE_GLEICH " + ("OK" if fehler == 0 else "FEHLER %d" % fehler))
	get_tree().quit()
