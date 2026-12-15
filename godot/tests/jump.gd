extends Node
## Test: Springen (Höhe, Dauer, Landung) und Menü-Bereich Waffen.

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	Data.S.mat = {"s": 40, "e": 12, "k": 3}
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	var out := OS.get_environment("SHOTS")
	main.hub._tab("waff", false)
	for i in 4:
		await get_tree().process_frame
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "waffen.png")
	Data.S.map = 0
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.en.clear()
	r.p.hp = 99999
	r.p.ang = 0.3
	r.p.pitch = 0.05
	for i in 10:
		await get_tree().process_frame
	print("vor: sta ", r.sta, " heal ", r.heal_t, " paused ", r.paused, " over ", r.over)
	Input.action_press("jump")
	await get_tree().process_frame
	Input.action_release("jump")
	var mx := 0.0
	var t := 0.0
	var shot := false
	for i in 60:
		await get_tree().process_frame
		t += 1.0 / 30.0
		mx = maxf(mx, r.jz)
		if not shot and r.jv < 0 and out != "":
			shot = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out + "jump.png")
		if r.jz <= 0.0 and r.jv == 0.0 and t > 0.1:
			break
	print("Sprung: höchster Punkt ", snappedf(mx, 0.1), " Einheiten (", snappedf(mx / 27.6, 0.01), " m), Dauer ", snappedf(t, 0.01), " s")
	# Sprung-Puffer: kurz vor der Landung drücken, dann springt die Figur direkt wieder ab
	for i in 10:
		await get_tree().process_frame
	Input.action_press("jump")
	await get_tree().process_frame
	Input.action_release("jump")
	var pressed := false
	var again := false
	var dip := 0.0
	for i in 60:
		await get_tree().process_frame
		dip = maxf(dip, r.land_off())
		if not pressed and r.jv < 0.0 and r.jz < 8.0:
			pressed = true
			Input.action_press("jump")
			await get_tree().process_frame
			Input.action_release("jump")
		elif pressed and r.jv > 0.0:
			again = true
			break
	print("Sprung-Puffer: ", "OK" if again else "FEHLER", ", Landewippen ", snappedf(dip, 0.1))
	for i in 40:
		await get_tree().process_frame
	# Kanten-Gnade: gerade über eine Kante gelaufen, Sprung zählt noch
	r.pa += 40.0
	await get_tree().process_frame
	await get_tree().process_frame
	var fell: bool = r.falling
	Input.action_press("jump")
	await get_tree().process_frame
	Input.action_release("jump")
	await get_tree().process_frame
	print("Kanten-Gnade: ", "OK" if fell and r.jv > 0.0 else "FEHLER (fällt %s, jv %s)" % [fell, r.jv])
	for i in 60:
		await get_tree().process_frame
	# im tiefen Fall dagegen kein Sprung mehr
	r.pa += 300.0
	for i in 12:
		await get_tree().process_frame
	Input.action_press("jump")
	await get_tree().process_frame
	Input.action_release("jump")
	await get_tree().process_frame
	print("Kein Sprung im Fall: ", "OK" if r.falling and r.jv <= 0.0 else "FEHLER")
	get_tree().quit()
