extends Node
## Medaillen und Outfits. PHASE=sieg: Sieg mit testpaket.json (vorher ins Projekt legen, Spielstand löschen).
## PHASE=nachher: nach Neustart des Spiels noch da? Outfit wählen, Bilder. PHASE=alt: alter Spielstand mit Rang.
var main
var res_txt := ""

func _hold(r, frames: int) -> void:
	for i in frames:
		if is_instance_valid(r) and not r.over:
			r.p.hp = 9999; r.p.mx = 9999
		await get_tree().process_frame

func _ready() -> void:
	var ph := OS.get_environment("PHASE")
	var out := OS.get_environment("SHOTS")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	if main.get("cutscene"):
		main.cutscene.stop_now()
		main._cutscene_done()
	await get_tree().create_timer(0.8).timeout
	if main.story.visible:
		main.close_story()
	match ph:
		"sieg":
			print("MED vorher: Teile=", Data.S.parts, " Rang=", Data.rank(), " Medaillen=", Data.wins(), " Outfit=", Data.outfit_id())
			main.start_raid()
			for i in 5: await get_tree().process_frame
			var r = main.raid
			if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
			r.ended.connect(func(ok, ti, tx): res_txt = tx)
			print("MED Spielerfarben Jacke=", r.prun.body.get_shader_parameter("jacket").to_html(false))
			r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
			await _hold(r, 60)
			r.en.clear()
			r.start_beam(r.lifts[0])
			await _hold(r, 30 * 30)
			print("MED nachher: Rang=", Data.rank(), " Medaillen=", Data.wins(), " ", Data.S.medals, " Outfit offen=", Data.outfit_open(1), "/", Data.outfit_open(2))
			print("MED Text: ", res_txt.replace("\n", " | "))
		"nachher":
			print("MED nach Neustart: Rang=", Data.rank(), " Medaillen=", Data.S.medals, " Outfit=", Data.outfit_id())
			main.hub._tab("raid", false)
			for i in 10: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if out != "": get_viewport().get_texture().get_image().save_png(out + "hauptmenue.png")
			main.hub._tab("med", false)
			main.hub._pick_outfit("rost")
			main.hub._pick_outfit("stahl")   # gesperrt: darf nichts ändern
			var j = JSON.parse_string(FileAccess.get_file_as_string(Data.SAVE_PATH))
			print("MED Outfit gewählt=", Data.outfit_id(), " gespeichert=", j.get("outfit"))
			for i in 30: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if out != "": get_viewport().get_texture().get_image().save_png(out + "outfits.png")
		"voll":
			# sechs Siege, teils im Koop: alle Reiter müssen bei 1600 × 900 passen
			Data.S.rank = 6
			Data.S.medals = [{"late": true}, {"late": true}, {"at": 1797300000, "with": ["Tom"]}, {"at": 1797310000, "with": []}, {"at": 1797320000, "with": ["Tom", "Max"]}, {"at": 1797374679, "with": ["Tom", "Max", "Lena"]}]
			Data.S.outfit = "glut"
			main.hub.refresh()
			for t in main.hub.TABS:
				main.hub._tab(t, false)
				for i in 8: await get_tree().process_frame
				var inner: float = main.hub.content.size.y
				if t == "raid" and out != "":
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(out + "hauptmenue_voll.png")
				print("MED Reiter %s: Inhalt %.0f px, sichtbar %.0f px -> %s" % [t, inner, main.hub.scroll.size.y, "PASST" if inner <= main.hub.scroll.size.y + 1 else "SCROLLEN"])
			main.hub._tab("med", false)
			for i in 30: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if out != "": get_viewport().get_texture().get_image().save_png(out + "outfits_voll.png")
		"alt":
			print("MED alter Spielstand: Rang=", Data.rank(), " Medaillen=", Data.S.medals, " offen=", [Data.outfit_open(1), Data.outfit_open(2), Data.outfit_open(3), Data.outfit_open(4)])
			main.hub._tab("med", false)
			for i in 30: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if out != "": get_viewport().get_texture().get_image().save_png(out + "outfits_alt.png")
			Data.wipe_progress()
			print("MED nach Zurücksetzen: Rang=", Data.rank(), " Medaillen=", Data.S.medals, " Outfit=", Data.outfit_id())
	get_tree().quit()
