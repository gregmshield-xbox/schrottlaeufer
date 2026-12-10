extends Node
## Prüft das Ernter-MG: Schleife während des Feuerstoßes, danach Nachhall, keine hängende Schleife.
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	Data.S.snd = true
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	Data.S.map = 0
	main.start_raid()
	for i in 5: await get_tree().process_frame
	var r = main.raid
	for h in r.hu: h.hp = 0
	r.en.clear()
	var pos := Vector2(r.p.x, r.p.y)
	var e = r.mk(pos + Vector2(220, 30), "w")
	e.st = "hunt"; e.aw = 1.25
	r.en.append(e)
	var loop := 0; var tail := 0; var bursts := 0; var was := false
	for i in 30 * 10:
		r.p.x = pos.x; r.p.y = pos.y; r.p.hp = 9999; r.p.mx = 9999; e.aw = 1.25
		await get_tree().process_frame
		if e.mg_snd and e.mg_snd.playing:
			var nm: String = e.mg_snd.stream.resource_path.get_file()
			if nm == "mg_loop.wav":
				loop += 1
				if not was: bursts += 1
				was = true
			else:
				was = false
				if nm == "mg_tail.wav": tail += 1
		else:
			was = false
	e.st = "patrol"; e.vis = 0.0; e.aw = 0.0
	r.p.x = pos.x + 5000
	for i in 30: await get_tree().process_frame
	var hang: bool = e.mg_snd != null and e.mg_snd.playing and e.mg_snd.stream.resource_path.get_file() == "mg_loop.wav"
	print("MGTEST Feuerstoesse=", bursts, " Schleifen-Bilder=", loop, " Nachhall-Bilder=", tail, " haengt=", hang)
	get_tree().quit()
