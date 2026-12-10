extends Node
## Prüft Sturmgewehr-Klang: Dauerfeuer = Schleife, Loslassen = Ausklang, Einzeltipp = kein Hängen.
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	Data.S.snd = true
	Data.S.own = ["ar"]; Data.S.load = ["ar", null]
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
	r.en.clear()
	for h in r.hu: h.hp = 0
	r.p.hp = 9999; r.p.mx = 9999
	print("Waffe ", r.cur_w().id, " Munition ", r.ammo["ar"])
	var a0: int = r.ammo["ar"]
	r.mouse_down = true
	for i in 30: await get_tree().process_frame
	var mid: String = r.ar_snd.stream.resource_path.get_file() if r.ar_snd else "-"
	var shots: int = a0 - r.ammo["ar"]
	r.mouse_down = false
	for i in 6: await get_tree().process_frame
	var after: String = r.ar_snd.stream.resource_path.get_file() if r.ar_snd and r.ar_snd.playing else "still"
	for i in 40: await get_tree().process_frame
	var end_: String = r.ar_snd.stream.resource_path.get_file() if r.ar_snd.playing else "still"
	print("ARTEST 1s Dauerfeuer: Schuesse=", shots, " Klang=", mid, " nach Loslassen=", after, " spaeter=", end_)
	get_tree().quit()
