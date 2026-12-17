extends Node
## Hauptmenü: Reiter „Koop“ steht vor „Raid“, beim Start ist „Raid“ ausgewählt.
## Bild nach SHOTS (z. B. /tmp/shots/), wenn gesetzt.
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.raids = 3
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
	for i in 6:
		await get_tree().process_frame
	var namen: Array = []
	for c in main.hub.tabs_box.get_children():
		if c is Button:
			namen.append(c.text)
	print("Reiter: ", namen)
	var ok: bool = namen.size() >= 2 and namen[0] == "Koop" and namen[1] == "Raid" and main.hub.cur_tab == "raid"
	print("ausgewählt: ", main.hub.cur_tab, " Startleiste sichtbar: ", main.hub.startbar.visible)
	# LB/RB blättern: von Raid nach links landet man auf Koop
	main.hub.switch_tab(-1)
	print("LB von Raid aus: ", main.hub.cur_tab)
	ok = ok and main.hub.cur_tab == "koop"
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		main.hub._tab("raid", false)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("menu_reiter.png"))
	print("REITER ", "OK" if ok else "FEHLER")
	get_tree().quit()
