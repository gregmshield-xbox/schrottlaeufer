extends Node
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.q = "hoch"
	Data.S.map = 2
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.3).timeout
	main.start_raid()
	var r = main.raid
	for i in 90:
		r.p.hp = 9999
		await get_tree().process_frame
	# Blick zur nächsten Drohne
	var best = null
	var bd := 1e9
	for e in r.en:
		var d: float = r.hyp(e.x - r.p.x, e.y - r.p.y)
		if e.t == "d" and d < bd and d > 150:
			bd = d; best = e
	if best:
		r.p.ang = atan2(best.y - r.p.y, best.x - r.p.x)
		print("Drohne in ", int(bd))
	for i in 20: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/raid_hoch.png")
	print("BILD")
	get_tree().quit()
