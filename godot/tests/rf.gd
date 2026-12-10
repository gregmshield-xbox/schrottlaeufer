extends Node
## Test: Startgewehr, Sturmgewehr ersetzt es, Sondermunition, Zurücksetzen alter Spielstände.
func _ready() -> void:
	# alter Spielstand (ohne sv) mit Fortschritt und Einstellungen
	var old := Data.default_state()
	old.erase("sv")
	old.own = ["ar", "sg", "sn"]
	old.load = ["ar", "sn"]
	old.mat = {"s": 99, "e": 50, "k": 9}
	old.raids = 12
	old.snd = false
	old.ts = "hoch"
	var f := FileAccess.open(Data.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	Data.load_state()
	print("Nach Laden: Waffen %s, Auswahl %s, Material %s, Raids %d, Ton %s, ts %s, sv %d" % [str(Data.S.own), str(Data.S.load), str(Data.S.mat), Data.S.raids, str(Data.S.snd), Data.S.ts, Data.S.sv])
	Data.save()
	Data.load_state()
	print("Zweites Laden bleibt: sv %d, Waffen %s" % [Data.S.sv, str(Data.S.own)])
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	Data.S.mat = {"s": 200, "e": 100, "k": 30}
	main.hub._make_wp("sg")
	main.hub._make_wp("ar")
	print("Nach Bau: Waffen %s, Auswahl %s" % [str(Data.S.own), str(Data.S.load)])
	Data.S.own = ["rf", "sg"]
	Data.S.load = ["rf", "sg"]
	Data.S.ausr = 2
	Data.S.ok = 10
	Data.S.map = 0
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	print("Raid: Magazine %s, Patronen %d, Sondermunition %d" % [str(r.ammo), r.res, r.res_s])
	print("Startgewehr Einzelschuss: ", Data.WP.rf.get("semi", false))
	get_tree().quit()
