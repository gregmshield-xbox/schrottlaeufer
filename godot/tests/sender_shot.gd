extends Node
## Bilder: Senderteil im Gebiet, Banner nach dem Fund, EMP-Welle, Hauptmenü mit Übersicht
var main
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.ok = 3
	Data.S.parts = [1, 1, 0, 0, 0, 0]
	Data.S.rank = 1
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	main.hub._tab("raid", false)
	for i in 10: await get_tree().process_frame
	await _snap("menu")
	Data.S.parts = [1, 1, 1, 1, 1, 0]
	main.start_raid()
	for i in 5: await get_tree().process_frame
	var r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	r.paused = false
	var a := 0.8
	r.p.x = r.part_p.x + cos(a) * 330; r.p.y = r.part_p.y + sin(a) * 330
	r.p.ang = atan2(r.part_p.y - r.p.y, r.part_p.x - r.p.x)
	for e in r.en:
		e.aw = 0; e.st = "patrol"
	for i in 45:
		r.p.hp = 9999; r.p.ang = atan2(r.part_p.y - r.p.y, r.part_p.x - r.p.x)
		for e in r.en: e.aw = 0
		await get_tree().process_frame
	await _snap("teil")
	r.p.x = r.part_p.x + 30; r.p.y = r.part_p.y + 30
	for i in 70:
		r.p.hp = 9999
		await get_tree().process_frame
	await _snap("banner")
	r.start_beam(r.lifts[0])
	for i in 30 * 7: 
		r.p.hp = 9999
		await get_tree().process_frame
	await _snap("emp1")
	for i in 30 * 2: await get_tree().process_frame
	await _snap("emp2")
	for i in 30 * 5: await get_tree().process_frame
	await _snap("emp3")
	get_tree().quit()
