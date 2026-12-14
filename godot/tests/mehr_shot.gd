extends Node
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.raids = 3
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 10: await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	if main.cutscene and main.cutscene.visible:
		main.cutscene.call("_close")
	main.hub.visible = true
	main.hub.modulate.a = 1.0
	main.hub._tab("opt", false)
	main.hub._opt("fsBtn")
	print("Modus nach Schalter: ", get_window().mode, " fs=", Data.S.fs)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/mehr.png")
	main.hub._opt("fsBtn")
	print("Modus zurück: ", get_window().mode, " fs=", Data.S.fs)
	print("BILD")
	get_tree().quit()
