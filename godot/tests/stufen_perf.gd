extends Node
## Rechenzeit der Spiellogik je Bild bei jeder Schwierigkeit (ohne Grafik). MAPS=5
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "hoch"
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.3).timeout
	if main.story.visible:
		main.close_story()
	var ml := [5]
	if OS.get_environment("MAPS") != "":
		ml = Array(OS.get_environment("MAPS").split(",")).map(func(v): return int(v))
	for m in ml:
		for st in 3:
			Data.S.stufe = st
			Data.S.parts = [1, 1, 1, 1, 1, 0] if m == 5 else [0, 0, 0, 0, 0, 0]
			Data.S.map = m
			main.start_raid()
			for i in 60: await get_tree().process_frame
			var r = main.raid
			var arr := []
			for i in 300:
				if is_instance_valid(r) and not r.over: r.p.hp = 9999
				var f0 := Time.get_ticks_usec()
				await get_tree().process_frame
				arr.append((Time.get_ticks_usec() - f0) / 1000.0)
			arr.sort()
			var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
			print("PERF Karte %d %s: W %d, Gegner %d, Median %.2f ms, 90%% %.2f ms, Objekte %d" % [m, Data.STUFEN[st].n, int(r.W), r.en.size(), arr[arr.size() / 2], arr[int(arr.size() * 0.9)], objs])
			r.end(false, "test")
			await get_tree().process_frame
			main.back_to_hub()
			for i in 5: await get_tree().process_frame
	print("PERF FERTIG")
	get_tree().quit()
