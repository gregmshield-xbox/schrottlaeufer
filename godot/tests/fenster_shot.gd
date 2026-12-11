extends Node
## Bild: Läufer springt durch ein Fenster
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	main.start_raid()
	for i in 3: await get_tree().process_frame
	var r = main.raid
	for e in r.en: e.hp = 0
	var wn: Dictionary = r.wins[7]
	var start: Vector2 = wn.c + wn.n * 26.0
	r.p.x = start.x; r.p.y = start.y
	r.p.ang = atan2(-wn.n.y, -wn.n.x)
	for i in 20: await get_tree().process_frame
	r.t_jump = true
	for i in 30: await get_tree().process_frame
	await _snap("fenster2")
	get_tree().quit()
