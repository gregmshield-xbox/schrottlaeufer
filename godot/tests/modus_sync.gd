extends Node
## Gastgeber: der Reiter PvE/PvP bestimmt den Modus, auch wenn er während einer laufenden Runde
## gewechselt wurde (1.00072). Ein Programm genügt (Gruppe ohne Gäste).
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.raids = 3
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.8).timeout
	main.cutscene.stop_now()
	main._cutscene_done()
	await get_tree().create_timer(0.5).timeout
	if main.story.visible:
		main.close_story()
	var h = main.hub
	var ok := true
	h._tab("koop", false)
	ok = ok and Net.host()
	await get_tree().process_frame
	print("Gruppe im Reiter PvE: ", Net.mode)
	ok = ok and Net.mode == "pve"
	h._tab("pvp", false)
	await get_tree().process_frame
	print("Reiter PvP: ", Net.mode, " / ", h.startbar.text)
	ok = ok and Net.mode == "pvp" and h.startbar.text.begins_with("WARTE")
	# Runde läuft noch, Gastgeber wechselt auf PvE: Modus bleibt erst stehen
	Net.in_round = true
	h._tab("koop", false)
	await get_tree().process_frame
	print("während der Runde auf PvE: ", Net.mode)
	ok = ok and Net.mode == "pvp"
	Net.round_over()
	for i in 4:
		await get_tree().process_frame
	print("nach der Runde: ", Net.mode, " (Reiter ", h.cur_tab, ")")
	ok = ok and Net.mode == "pve"
	# dasselbe umgekehrt
	Net.in_round = true
	h._tab("pvp", false)
	Net.round_over()
	for i in 4:
		await get_tree().process_frame
	print("nach der Runde im Reiter PvP: ", Net.mode)
	ok = ok and Net.mode == "pvp"
	# andere Reiter ändern nichts
	h._tab("raid", false)
	for i in 4:
		await get_tree().process_frame
	ok = ok and Net.mode == "pvp"
	Net.leave()
	print("MODUS ", "OK" if ok else "FEHLER")
	get_tree().quit()
