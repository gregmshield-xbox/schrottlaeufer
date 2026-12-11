extends Node
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.raids = 3
	Data.S.cr = 195
	Data.S.mat = {"s": 20, "e": 4, "k": 1}
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/l_gate.png")
	main.intro.playing = true
	main.intro.t = 16.5
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/l_intro.png")
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	if main.story.visible:
		main.close_story()
	for tb in ["raid", "werk", "ausr"]:
		main.hub._tab(tb, false)
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/l_%s.png" % tb)
	# Hinweis zeigen: Maus über einen Knopf
	main.hub._tab("werk", false)
	for i in 4: await get_tree().process_frame
	var b: Control = null
	for c in main.hub.buttons():
		if c.has_meta("key") and str(c.get_meta("key")) == "buys":
			b = c
	if b:
		get_viewport().warp_mouse(b.get_global_rect().get_center())
		Input.warp_mouse(b.get_global_rect().get_center())
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/l_tip.png")
	print("BILD")
	get_tree().quit()
