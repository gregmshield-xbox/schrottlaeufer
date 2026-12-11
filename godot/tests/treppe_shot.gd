extends Node
## Bilder der Wendetreppe im Turm
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.map = 0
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
	var T: Dictionary = {}
	for L in r.lvls:
		if L.tower: T = L
	var st: Rect2 = T.st
	var tc: Vector2 = r.tower_c
	r.p.x = tc.x + 330; r.p.y = tc.y + 300
	r.pa = -1e9
	r.p.ang = atan2(tc.y - r.p.y, tc.x - r.p.x)
	r.p.pitch = 0.32
	for i in 25: await get_tree().process_frame
	await _snap("turm_neu")
	get_tree().quit()
