extends Node
## Story-Reiter und ein Kapitel ansehen; Freischaltung nach Teilen prüfen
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
	for np in [0, 1, 3, 5, 6]:
		var a := []
		for i in 6: a.append(1 if i < np else 0)
		Data.S.parts = a
		var o := []
		for i in Data.STORY.size(): o.append(1 if Data.chapter_open(i) else 0)
		line += " %d Teile:%s" % [np, str(o)]
	Data.S.rank = 1
	var o2 := []
	for i in Data.STORY.size(): o2.append(1 if Data.chapter_open(i) else 0)
	print("STORY", line, " | Rang 1:", o2, " | Stufe bei 3 Raids=", Data.r_lvl(), "/", Data.max_lvl())
	Data.S.rank = 0
	Data.S.parts = [1, 1, 1, 0, 0, 0]
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	main.hub._tab("gesch", false)
	for i in 10: await get_tree().process_frame
	await _snap("story_tab")
	main.open_story(2)
	for i in 10: await get_tree().process_frame
	await _snap("story_kap")
	get_tree().quit()
