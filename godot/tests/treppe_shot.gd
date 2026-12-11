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
	# unten im Turm, Blick auf die Treppe
	r.p.x = st.get_center().x + 10; r.p.y = st.end.y + 50
	r.pa = -1e9
	r.p.ang = -PI / 2 - 0.5
	r.p.pitch = 0.35
	for i in 25: await get_tree().process_frame
	await _snap("treppe_unten")
	# auf Plattform 2 neben dem Treppenloch
	r.p.x = st.end.x + 6; r.p.y = st.end.y + 30
	r.pa = float(T.base) + 2 * Ruins.FH
	r.p.ang = -PI + 0.6
	r.p.pitch = -0.35
	for i in 25: await get_tree().process_frame
	await _snap("treppe_oben")
	get_tree().quit()
