extends Node
## Sichtprüfung: alle Reiter der Basis bei 1600 × 900; meldet, ob gescrollt werden muss.
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.ok = 6
	Data.S.raids = 8
	Data.S.mat = {"s": 30, "e": 12, "k": 3}
	for i in 6:
		Data.S.log.push_front({"why": "Ausgeschaltet", "at": 1796900000 + i * 3600, "t": 400, "loot": {"s": 5, "e": 2, "k": 1}, "v": 40, "kills": 3, "pk": 1, "heals": 1, "ws": ["rf"], "ok": i % 2 == 0, "map": "Vorstadt Ostfeld"})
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
	for t in main.hub.TABS:
		main.hub._tab(t, false)
		for i in 6:
			await get_tree().process_frame
		var sc: ScrollContainer = main.hub.scroll
		var inner: float = main.hub.content.size.y
		print("%s: Inhalt %.0f px, sichtbar %.0f px -> %s" % [t, inner, sc.size.y, "PASST" if inner <= sc.size.y + 1 else "SCROLLEN"])
		if t == "werk":
			Sfx.pad_on = true
			Sfx.last_pad = true
			main.hub.buttons()[2].grab_focus()
			await get_tree().create_timer(0.7).timeout
		if out != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "tab_" + t + ".png")
		Sfx.pad_on = false
		Sfx.last_pad = false
	get_tree().quit()
