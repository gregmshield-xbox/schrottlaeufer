extends Node
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10: await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.cutscene.call("_close")
	main.hub.visible = true
	main.hub.modulate.a = 1.0
	main.hub._tab("opt", false)
	for q in ["niedrig", "ultra"]:
		Data.S.q = Data.QN[(Data.QN.find(q) + 3) % 4]
		main.hub._opt("qBtn")
		print(q, ": shrink=", main.backdrop.stretch_shrink, " schatten=", main.backdrop.sun.shadow_enabled)
		if main.story.visible:
			main.close_story()
		main.hub.visible = false
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/gfx_%s.png" % q)
		main.hub.visible = true
	print("BILD")
	get_tree().quit()
