extends Node
## Medaillen-Verleihung und Reiter „Medaillen“ als Bilder (1600 × 900). SHOTS=/tmp/shots/
## STUFE = Nummer des Siegs (1 bis 6), ohne STUFE alle Bilder.
func _shot(out: String, n: String) -> void:
	await RenderingServer.frame_post_draw
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + n + ".png")

func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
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
	# Verleihung über den echten Weg: add_medal setzt die Markierung, back_to_hub zeigt sie
	for n in [1, 2, 3, 4, 5, 6]:
		Data.add_medal(["Tom"] if n % 2 == 0 else [])
		if int(Data.S.get("medal_neu", 0)) != n:
			print("SHOW Markierung falsch bei ", n); fehler += 1
		main.back_to_hub()
		for i in 3: await get_tree().process_frame
		var ov = null
		for c in main.hub.get_children():
			if c.get_class() == "Control" and c.get("medal") != null:
				ov = c
		if ov == null:
			print("SHOW keine Verleihung bei ", n); fehler += 1
			continue
		if Data.S.has("medal_neu"):
			print("SHOW Markierung nicht gelöscht"); fehler += 1
		for i in 20: await get_tree().process_frame
		if n == 1: await _shot(out, "verleihung_1_fall")
		for i in 40: await get_tree().process_frame
		await _shot(out, "verleihung_%d" % n)
		# schließen: Outfit anziehen (falls da) sonst Weiter
		var knoepfe: Array = ov.find_children("*", "Button", true, false)
		knoepfe[0].pressed.emit()
		for i in 20: await get_tree().process_frame
		if is_instance_valid(ov):
			print("SHOW nicht geschlossen bei ", n); fehler += 1
		if n == 2 and Data.outfit_id() != "gruen":
			print("SHOW Outfit nicht angezogen: ", Data.outfit_id()); fehler += 1
	# zweiter Blick ins Menü: keine neue Verleihung
	main.back_to_hub()
	for i in 3: await get_tree().process_frame
	for c in main.hub.get_children():
		if c.get("medal") != null:
			print("SHOW Verleihung doppelt"); fehler += 1
	main.hub._tab("med", false)
	for i in 10: await get_tree().process_frame
	var inner: float = main.hub.content.size.y
	print("SHOW Reiter med: Inhalt %.0f, sichtbar %.0f" % [inner, main.hub.scroll.size.y])
	if inner > main.hub.scroll.size.y + 1: fehler += 1
	await _shot(out, "reiter_medaillen")
	Data.S.medals = Data.S.medals.slice(0, 2)
	main.hub.refresh()
	for i in 10: await get_tree().process_frame
	await _shot(out, "reiter_medaillen_2")
	print("SHOW " + ("OK" if fehler == 0 else "FEHLER %d" % fehler))
	get_tree().quit()
