extends Node
## Story-Reiter ansehen; Freischaltung wie die Gebiete prüfen
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.ok = 3
	Data.S.raids = 5
	var line := ""
	for np in [0, 1, 2, 5]:
		var a := []
		for i in 6: a.append(1 if i < np else 0)
		Data.S.parts = a
		var o := []
		for i in Data.STORY.size(): o.append(1 if Data.chapter_open(i) else 0)
		line += " %d Teile:%s" % [np, str(o)]
	print("STORY Kapitel=", Data.STORY.size(), line, " Stufe=", Data.r_lvl(), "/", Data.max_lvl(), " Text6 vor Sieg=", Data.chapter_text(5).size())
	Data.S.parts = [1, 1, 0, 0, 0, 0]
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	main.hub._tab("gesch", false)
	for i in 10: await get_tree().process_frame
	await _snap("story_tab")
	main.hub._pick_chapter(0)
	for i in 10: await get_tree().process_frame
	await _snap("story_k1")
	Data.S.rank = 1
	main.hub.story_sel = 5
	main.hub.refresh(false)
	print("STORY Text6 nach Sieg=", Data.chapter_text(5).size())
	for i in 10: await get_tree().process_frame
	main.hub.story_scroll.scroll_vertical = 400
	for i in 5: await get_tree().process_frame
	await _snap("story_k6")
	get_tree().quit()
