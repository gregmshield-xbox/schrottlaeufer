extends Node
## Startet je einen Raid in allen vier Grafikstufen und prüft Einstellungen/Auflösung.
func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	for q in Data.QN:
		Data.S.q = q
		Data.S.map = 3
		main.start_raid()
		for i in 20: await get_tree().process_frame
		var r = main.raid
		print("Stufe ", q, ": ql=", r.ql, " schatten=", r.sun.shadow_enabled, " msaa=", get_viewport().msaa_3d, " baeume/gras ok")
		r.end(false, "test")
		await get_tree().process_frame
		main.back_to_hub()
		for i in 5: await get_tree().process_frame
	print("Auflösungen: ", Data.res_list(), " -> ", Data.res_name(""))
	for k in ["resBtn", "resBtn", "vsBtn", "fpscBtn", "fpsvBtn", "fsBtn", "resBtn"]:
		main.hub._opt(k)
	print("res=", Data.S.res, " vs=", Data.S.vs, " fpsc=", Data.S.fpsc, " fpsv=", Data.S.fpsv, " max_fps=", Engine.max_fps, " scale=", get_window().scaling_3d_scale)
	print("QUAL FERTIG")
	get_tree().quit()
