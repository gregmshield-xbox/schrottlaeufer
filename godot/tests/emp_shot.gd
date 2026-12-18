extends Node
## Bilder der EMP-Sequenz
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	print("BILD ", n)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shots")
	Data.S = Data.default_state()
	Data.S.parts = [1, 1, 1, 1, 1, 0]
	Data.S.map = 5
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	main.start_raid()
	for i in 3: await get_tree().process_frame
	var r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	r.carry = true
	r.pm.visible = false
	r.start_emp()
	var marks := {3.0: "emp0", 11.5: "emp3"}
	var k := 0.0
	while k < 12.0:
		await get_tree().process_frame
		k = r.EMP_T - r.emp_t
		for m in marks.keys():
			if k >= m:
				await _snap(marks[m])
				marks.erase(m)
	get_tree().quit()
