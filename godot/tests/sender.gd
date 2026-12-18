extends Node
## Prüft das Senderteil: Platz, Wachen, Aufnehmen, Sichern, Verlieren, Sieg mit EMP und neuem Durchgang.
var main
var res_ok := false
var res_title := ""
var res_txt := ""

func _start(map_parts: Array) -> Object:
	Data.S.parts = map_parts
	Data.S.map = Data.cur_map()
	main.start_raid()
	for i in 5: await get_tree().process_frame
	var r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	r.ended.connect(func(ok, ti, tx): res_ok = ok; res_title = ti; res_txt = tx)
	return r

func _hold(r, frames: int) -> void:
	for i in frames:
		if is_instance_valid(r) and not r.over:
			r.p.hp = 9999; r.p.mx = 9999
		await get_tree().process_frame

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 3
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	# 1) Gebiet 1: Teil, Wachen
	var r = await _start([0, 0, 0, 0, 0, 0])
	var guards := 0
	for e in r.en:
		if e.gx >= 0.0: guards += 1
	var c := Vector2(r.W / 2, r.W / 2)
	print("SENDER Gebiet=", Data.S.map, " Teil=", r.part_p.round(), " Abstand Mitte=", int(r.part_p.distance_to(c)), " in Wand=", r.in_wall(r.part_p.x, r.part_p.y, 40), " Wachen=", guards, " Modell=", r.part_n != null)
	# Aufnehmen
	r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
	await _hold(r, 60)
	var hunting := 0
	for e in r.en:
		if e.gx >= 0.0 and e.st == "hunt": hunting += 1
	print("SENDER aufgenommen=", r.carry, " Wachen jagen=", hunting, "/", guards, " Banner=", snappedf(r.part_banner, 0.1))
	# Extraktion
	r.start_beam(r.lifts[0])
	await _hold(r, 30 * 8)
	print("SENDER gesichert: ok=", res_ok, " Teile=", Data.S.parts, " neues Gebiet=", Data.cur_map(), " Text=", res_txt.replace("\n", " | "))
	main.back_to_hub()
	await get_tree().process_frame
	# 2) Tod mit Teil: bleibt offen
	r = await _start(Data.S.parts)
	r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
	await _hold(r, 60)
	var had: bool = r.carry
	r.p.hp = 0
	r.end(false, "Ausgeschaltet")
	await get_tree().process_frame
	print("SENDER Tod mit Teil: trug=", had, " Teile=", Data.S.parts, " Text=", res_txt.replace("\n", " | "))
	main.back_to_hub()
	await get_tree().process_frame
	# 3) letztes Teil: Sieg
	Data.S.mat = {"s": 50, "e": 20, "k": 5}
	Data.S.lv.waffe = 3
	r = await _start([1, 1, 1, 1, 1, 0])
	print("SENDER letztes Gebiet=", Data.S.map, " Schaden×", Data.dmg_mul())
	r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
	await _hold(r, 60)
	r.start_beam(r.lifts[0])
	await _hold(r, 30 * 7)
	print("SENDER EMP läuft=", r.emp_t > 0.0)
	await _hold(r, 30 * 9)
	var alive := 0
	for e in r.en:
		if e.hp > 0: alive += 1
	print("SENDER nach Welle: Maschinen aktiv=", alive, " von ", r.en.size())
	await _hold(r, 30 * 12)
	print("SENDER Sieg: ok=", res_ok, " Titel=", res_title, " Rang=", Data.rank(), " Teile=", Data.S.parts, " Gebiet=", Data.cur_map(), " Material=", Data.S.mat, " Waffe-Stufe=", Data.S.lv.waffe, " Schaden×", Data.dmg_mul(), " Angriff×", Data.aggr())
	print("SENDER Text: ", res_txt.replace("\n", " | "))
	get_tree().quit()
