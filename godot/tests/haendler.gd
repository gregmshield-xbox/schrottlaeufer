extends Node
## Händler in Werkstatt, Waffen und Ausrüstung: passt alles auf eine Seite (1600 × 900)
## und funktionieren Tausch und Kauf in jedem Reiter? Bilder nach SHOTS (z. B. /tmp/shots/).
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.raids = 8
	Data.S.cr = 100
	Data.S.mat = {"s": 30, "e": 12, "k": 3}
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
	for t in ["werk", "waff", "ausr"]:
		main.hub._tab(t, false)
		for i in 6:
			await get_tree().process_frame
		var sc: ScrollContainer = main.hub.scroll
		var inner: float = main.hub.content.size.y
		var passt := inner <= sc.size.y + 1
		print("%s: Inhalt %.0f px, sichtbar %.0f px -> %s" % [t, inner, sc.size.y, "PASST" if passt else "SCROLLEN"])
		if not passt:
			fehler += 1
		# Tausch und Kauf über die Knöpfe des Reiters
		var s0: int = Data.S.mat.s
		var e0: int = Data.S.mat.e
		var cr0: int = Data.S.cr
		var tb := _knopf(main.hub, "tse")
		var bb := _knopf(main.hub, "buys")
		if tb == null or bb == null:
			print("%s: Händler-Knöpfe fehlen" % t)
			fehler += 1
		else:
			tb.pressed.emit()
			await get_tree().process_frame
			if Data.S.mat.s != s0 - 3 or Data.S.mat.e != e0 + 1:
				print("%s: Tausch falsch" % t)
				fehler += 1
			_knopf(main.hub, "buys").pressed.emit()
			await get_tree().process_frame
			if Data.S.cr != cr0 - Data.BUY.s.cr or Data.S.mat.s != s0 - 3 + Data.BUY.s.n:
				print("%s: Kauf falsch" % t)
				fehler += 1
			if main.hub.cur_tab != t:
				print("%s: Reiter gewechselt" % t)
				fehler += 1
		if out != "":
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "haendler_" + t + ".png")
	print("HAENDLER " + ("OK" if fehler == 0 else "FEHLER %d" % fehler))
	get_tree().quit()

func _knopf(hub: Node, key: String) -> Button:
	for b in hub.buttons():
		if b.get_meta("key", "") == key:
			return b
	return null
