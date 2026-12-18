extends Node
## Schwierigkeit im Raid-Reiter und in der Koop-Gruppe: passt auf eine Seite (1600 × 900),
## Knöpfe wählen die Stufe. Bilder nach SHOTS (z. B. /tmp/shots/).
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.raids = 8
	Data.S.parts = [1, 1, 0, 0, 0, 0]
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
	main.hub._tab("raid", false)
	for i in 6:
		await get_tree().process_frame
	for st in [1, 2, 0]:
		var b := _knopf(main.hub, "stufe%d" % st)
		if b == null:
			print("Knopf stufe%d fehlt" % st)
			fehler += 1
			continue
		b.pressed.emit()
		for i in 6:
			await get_tree().process_frame
		var sc: ScrollContainer = main.hub.scroll
		var inner: float = main.hub.content.size.y
		var passt := inner <= sc.size.y + 1
		print("Raid %s: S.stufe=%d, Inhalt %.0f px, sichtbar %.0f px -> %s | %s" % [Data.STUFEN[st].n, Data.S.stufe, inner, sc.size.y, "PASST" if passt else "SCROLLEN", main.hub.startbar.text])
		if not passt or Data.S.stufe != st:
			fehler += 1
		if out != "" and st == 1:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "raid_schwierigkeit.png")
	# Koop-Gruppe als Gastgeber (ohne Netz)
	Net.active = true
	Net.is_host = true
	Net.me = 1
	Net.peers = {1: Net._info(0), 2: {"name": "Gast", "slot": 1, "lvl": 2, "cur": 1}}
	Net.stufe = 2
	main.hub._tab("koop", false)
	for i in 6:
		await get_tree().process_frame
	var inner2: float = main.hub.content.size.y
	print("Koop: Inhalt %.0f px, sichtbar %.0f px | %s" % [inner2, main.hub.scroll.size.y, main.hub.startbar.text])
	if inner2 > main.hub.scroll.size.y + 1:
		fehler += 1
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "koop_schwierigkeit.png")
	# PvP-Gruppe als Gastgeber mit vollem Code-Block und 4 Spielern
	Net.peers = {1: Net._info(0), 2: {"name": "Alex", "slot": 1, "lvl": 2, "cur": 1, "rdy": true}, 3: {"name": "Sam", "slot": 2, "lvl": 2, "cur": 1}, 4: {"name": "Kim", "slot": 3, "lvl": 0, "cur": 0, "rdy": true}}
	Net.upnp_state = "unklar"
	Net.ext_ip = "1.2.3.4"
	Net.mode = "pvp"
	Net.board = {"Spieler": {"w": 2, "k": 9, "d": 3}, "Alex": {"w": 1, "k": 7, "d": 4}, "Sam": {"w": 0, "k": 3, "d": 5}, "Kim": {"w": 0, "k": 1, "d": 6}}
	main.hub.cur_tab = "pvp"
	main.hub.refresh(false)
	for i in 6:
		await get_tree().process_frame
	var inner3: float = main.hub.content.size.y
	print("PvP: Inhalt %.0f px, sichtbar %.0f px | %s" % [inner3, main.hub.scroll.size.y, main.hub.startbar.text])
	if inner3 > main.hub.scroll.size.y + 1:
		fehler += 1
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "pvp_lobby.png")
	Net.mode = "pve"
	Net.board = {}
	Net.active = false
	Net.peers = {}
	print("STUFE_MENU Fehler: ", fehler)
	get_tree().quit()

func _knopf(hub: Node, key: String) -> Button:
	for b in hub.buttons():
		if b.get_meta("key", "") == key:
			return b
	return null
