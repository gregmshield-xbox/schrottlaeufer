extends Node
## Bereit-Meldung in der Koop-Lobby: Gastgeber kann erst starten, wenn alle Gäste bereit sind.
## ROLE=host|gast, NR, N (zählt Gastgeber mit). SHOT=Ordner speichert Bilder des Koop-Reiters.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var fails := 0

func say(t) -> void:
	print("[%s%d] %s" % [role, nr, t])

func check(ok: bool, t: String) -> void:
	say(("ok    " if ok else "FEHLER ") + t)
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float, what: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > s * 1000:
			check(false, "Zeit abgelaufen: " + what)
			return false
		await get_tree().process_frame
	return true

func shot(name: String) -> void:
	if not OS.has_environment("SHOT"):
		return
	await wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT").path_join(name + ".png"))

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.ausr = nr + 1   # Stufe = Ausrüstungsstufe, je Spieler anders
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func run() -> void:
	await wait(0.3)
	main.intro.close()
	if main.cutscene:
		main.cutscene.stop_now()
		main._cutscene_done()
	await wait(0.3)
	if main.story.visible:
		main.close_story()
	main.hub.visible = true
	main.hub._tab("koop", false)
	Net.notice.connect(func(t): say("Meldung: " + t))
	Net.changed.connect(func(): say("Lobby: %d Spieler, Runde=%s, Raid=%s" % [Net.peers.size(), Net.in_round, main.raid != null]))
	if role == "host":
		Net.host()
		if not await until(func(): return Net.peers.size() == n, 240, "alle beigetreten"): _end(); return
		await wait(1.0)
		check(not Net.all_ready(), "frisch beigetreten: nicht bereit")
		check(main.hub.startbar.disabled, "Startknopf gesperrt: " + main.hub.startbar.text)
		main.start_raid()
		await wait(0.5)
		check(main.raid == null and not Net.in_round, "Start ohne Bereit wird abgelehnt")
		await shot("gastgeber_wartet")
		if not await until(func(): return Net.all_ready(), 240, "alle bereit"): _end(); return
		await wait(0.3)
		check(not main.hub.startbar.disabled, "Startknopf frei: " + main.hub.startbar.text)
		await shot("gastgeber_alle_bereit")
		# Gast 1 nimmt zurück, dann wieder bereit
		if not await until(func(): return not Net.all_ready(), 60, "Gast nimmt zurück"): _end(); return
		check(main.hub.startbar.disabled, "nach Zurücknehmen wieder gesperrt")
		if not await until(func(): return Net.all_ready(), 60, "wieder bereit"): _end(); return
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		# Gastgeber startet unter Umständen langsamer: Beitritt wiederholen, bis es klappt
		var t0 := Time.get_ticks_msec()
		while not (Net.active and Net.peers.has(Net.me)):
			if not Net.joining and not Net.active:
				Net.join("127.0.0.1")
			if Time.get_ticks_msec() - t0 > 240000:
				check(false, "verbunden"); _end(); return
			await wait(0.5)
		await wait(0.5)
		check(not main.hub.startbar.disabled and main.hub.startbar.text.begins_with("BEREIT MELDEN"), "Gast-Knopf: " + main.hub.startbar.text)
		await shot("gast_vorher")
		await wait(2.0)
		main.start_raid()   # wie Klick auf den Knopf
		if not await until(func(): return Net.is_ready(Net.me), 30, "eigene Bereit-Meldung angekommen"): _end(); return
		await wait(0.3)
		check(main.hub.startbar.text.begins_with("✓ BEREIT"), "Gast-Knopf danach: " + main.hub.startbar.text)
		await shot("gast_bereit")
		if nr == 1:
			await wait(3.0)
			main.start_raid()
			if not await until(func(): return not Net.is_ready(Net.me), 30, "zurückgenommen"): _end(); return
			await wait(2.0)
			main.start_raid()
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 300, "Raid läuft"): _end(); return
	check(true, "Raid läuft bei allen, Spieler %d" % main.raid.co.all_p.size())
	var rc := Net.ready_count()
	check(rc[0] == 0, "Bereit nach Start zurückgesetzt (%d von %d)" % rc)
	check(int(main.raid.p.mx) == 100 + Data.S.lv.panzer * 25 + Data.r_lvl() * Data.LV_HP, "Leben passt zur Ausrüstungsstufe %d: %d" % [Data.r_lvl(), int(main.raid.p.mx)])
	if role == "host":
		for id in Net.peers:
			check(int(Net.peers[id].lvl) == ["Gregor", "Alex", "Sam", "Kim"].find(Net.peers[id].name) + 1, "Lobby-Stufe von %s: %d" % [Net.peers[id].name, int(Net.peers[id].lvl)])
	await wait(2.0)
	_end()

func _end() -> void:
	say("ERGEBNIS %s (%d Fehler)" % ["OK" if fails == 0 else "FEHLER", fails])
	await wait(1.0)
	get_tree().quit()
