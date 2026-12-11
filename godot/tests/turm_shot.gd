extends Node
## Bilder: Turm von außen, Blick vom Turm, mehrstöckiges Haus innen
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.map = 2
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
	var H: Dictionary = {}
	for L in r.lvls:
		if L.tower: T = L
		elif H.is_empty(): H = L
	if not H.is_empty():
		var st: Rect2 = H.st
		var rr: Rect2 = H.r
		var stc := st.get_center()
		r.p.x = rr.get_center().x * 0.4 + stc.x * 0.6; r.p.y = rr.get_center().y * 0.4 + stc.y * 0.6 + (40.0 if stc.y < rr.get_center().y else -40.0)
		r.pa = -1e9
		r.p.ang = atan2(st.get_center().y - r.p.y, st.get_center().x - r.p.x)
		r.p.pitch = 0.1
		for i in 25: await get_tree().process_frame
		await _snap("haus_innen")
	get_tree().quit()
