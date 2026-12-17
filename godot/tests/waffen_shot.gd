extends Node
## Reiter „Waffen“ mit allen Waffen (Slot 1 fest, Slot 2 wählbar): passt bei 1600 × 900? Bild nach SHOTS.
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.raids = 8
	Data.S.own = ["ar", "sg", "sn"]
	Data.S.load = ["ar", "sn"]
	Data.S.mat = {"s": 40, "e": 12, "k": 4}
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
	main.hub._tab("waff", false)
	for i in 8:
		await get_tree().process_frame
	var sc: ScrollContainer = main.hub.scroll
	var inner: float = main.hub.content.size.y
	print("waff: Inhalt %.0f px, sichtbar %.0f px -> %s" % [inner, sc.size.y, "PASST" if inner <= sc.size.y + 1 else "SCROLLEN"])
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + "waffen.png")
	get_tree().quit()
