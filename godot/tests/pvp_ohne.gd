extends Node
## PvP ohne Maschinen (1.00074): Gastgeber schaltet die Maschinen-Gegner ab, Gäste sehen die Wahl,
## im Raid gibt es bei allen keine Ernter, Drohnen, Geschütze, keinen Nachschub und keine anderen Menschen (1.00075); Karte gleich.
## ROLE=host|gast, NR, N (zählt Gastgeber mit). SHOT=Ordner für Bilder.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var fails := 0
var r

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
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT").path_join("%s_%s%d.png" % [name, role, nr]))

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func lobby_txt() -> String:
	var s := ""
	for l in main.hub.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			s += l.text + "\n"
	return s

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
	main.hub._tab("pvp", false)
	if role == "host":
		Net.host()
		main.hub._tab("pvp", false)
		await wait(0.3)
		check(lobby_txt().contains("Maschinen-Gegner: an"), "Lobby zeigt: Maschinen an")
		check(not Net.no_mach, "Grundeinstellung: mit Maschinen")
		var btn = main.hub.buttons().filter(func(b): return b.get_meta("key", "") == "machBtn")
		check(btn.size() == 1 and btn[0].text == "Ausschalten", "Knopf Ausschalten da")
		btn[0].pressed.emit()
		await wait(0.3)
		check(Net.no_mach and lobby_txt().contains("Maschinen-Gegner: aus"), "nach Klick: Maschinen aus")
		await shot("lobby")
		if not await until(func(): return Net.peers.size() == n, 240, "alle beigetreten"): _end(); return
		if not await until(func(): return Net.all_ready(), 240, "alle bereit"): _end(); return
		Net.set_map(0)
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.4)
		main.hub._tab("koop", false)
		Net.join("127.0.0.1")
		if not await until(func(): return Net.active and Net.mode == "pvp" and Net.no_mach, 120, "verbunden, PvP ohne Maschinen"): _end(); return
		await wait(0.5)
		check(lobby_txt().contains("Maschinen-Gegner: aus"), "Gast sieht: Maschinen aus")
		check(main.hub.buttons().filter(func(b): return b.get_meta("key", "") == "machBtn").is_empty(), "Gast hat keinen Knopf")
		await shot("lobby")
		Net.toggle_ready()
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 300, "Runde läuft"): _end(); return
	r = main.raid
	check(r.pvp and r.nomach, "Raid: PvP ohne Maschinen")
	check(r.en.is_empty(), "keine Maschinen (%d)" % r.en.size())
	check(r.hu.is_empty(), "keine anderen Menschen (%d)" % r.hu.size())
	check(r.part_n != null and not r.part_gone, "Senderteil liegt da")
	say("Karte: Wände %d, Kisten %d, Teil (%.0f, %.0f)" % [r.walls.size(), r.crates.size(), r.part_p.x, r.part_p.y])
	if role == "host":
		r.rein = 0.0   # Nachschub wäre jetzt fällig
	var t0: float = r.t
	if not await until(func(): return r.t > t0 + 8.0, 300, "8 s Spielzeit"): _end(); return
	check(r.en.is_empty(), "nach 8 s weiter keine Maschinen, kein Nachschub (%d)" % r.en.size())
	await shot("raid")
	if nr == 1:
		for k in 3:
			r.p.x = r.part_p.x + 10.0
			r.p.y = r.part_p.y
			r.el = 0.0
			if await until(func(): return r.carry, 30, "Senderteil aufgenommen"):
				break
		var L = r.lifts.filter(func(l): return l.t == "offen")[0]
		r.p.x = L.x + 20.0
		r.p.y = L.y
		r.el = 0.0
	if not await until(func(): return r.over, 400, "Rundenende"): _end(); return
	await wait(0.5)
	say("Ergebnis: %s" % main.res_t.text)
	check(main.res_t.text == ("SIEG!" if nr == 1 else "NIEDERLAGE"), "Ergebnis passt")
	_end()

func _end() -> void:
	say("FERTIG fails=%d" % fails)
	await wait(1.0)
	Net.leave()
	get_tree().quit(1 if fails else 0)
