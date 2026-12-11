extends Node
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.rank = 1
	Data.S.raids = 3
	Data.S.cr = 195
	Data.S.mat = {"s": 20, "e": 4, "k": 1}
	Data.S.seen = [0, 1, 2, 3, 4, 5]
	Data.S.parts = [1, 0, 0, 0, 0, 0]
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	if main.story.visible:
		main.close_story()
	main.hub._tab("werk", false)
	for i in 10: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/werk.png")
	print("BILD")
	get_tree().quit()
