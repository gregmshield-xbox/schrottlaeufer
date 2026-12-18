extends Node
## Senderteil erst nach zerstörten Maschinen (seit 1.00073): gesperrt, Zähler, Freigabe-Meldung, dann Aufnehmen.
## Solo: MAP=0..5, SHOT=Ordner für Bilder. Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit); Gast 1 zerstört und holt das Teil.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var shot := OS.get_environment("SHOT")
var r
var ok := true

func say(t) -> void:
	print("[%s%d] %s" % [role if role != "" else "solo", nr, t])

func check(c: bool, what: String) -> void:
	say(("ok     " if c else "FEHLER ") + what)
	if not c:
		ok = false

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float, what: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > s * 1000:
			say("FEHLER Zeit abgelaufen: " + what)
			ok = false
			return false
		await get_tree().process_frame
	return true

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	var m := int(OS.get_environment("MAP")) if OS.get_environment("MAP") != "" else 0
	var pp := [0, 0, 0, 0, 0, 0]
	for i in m: pp[i] = 1
	Data.S.parts = pp
	Data.S.map = m
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func _shot(name: String) -> void:
	if shot == "":
		return
	await wait(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot.path_join(name))

## Maschine zerstören wie durch einen eigenen Treffer (Gast: über den Gastgeber)
func _kill(e) -> void:
	if r.auth:
		r.hit_e(e, 99999.0, Vector3(1, 0, 0), r.p)
	else:
		r.co.hit("e", e.id, 600.0, Vector3(1, 0, 0))

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "":
		main.start_raid()
		await until(func(): return main.raid != null, 30, "Raid")
	elif role == "host":
		Net.host()
		if not await until(func(): return Net.peers.size() == n, 30, "alle beigetreten"): return
		if not await until(func(): return Net.all_ready(), 60, "alle bereit"): return
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		Net.join("127.0.0.1")
		if not await until(func(): return Net.active, 90, "verbunden"): return
		Net.toggle_ready()
	if role != "":
		if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 200, "Raid läuft"): return
	r = main.raid
	r.rein = 1e9
	await wait(1.0)
	var need: int = r.gate_need()
	check(need == [3, 5, 7, 9, 11, 13][r.map_i], "Gebiet %d verlangt %d Maschinen" % [r.map_i, need])
	check(r.gate_pts == 0 and not r.gate_open(), "Zähler beginnt bei 0, Teil gesperrt")
	var actor := role == "" or (role == "gast" and nr == 1)
	if actor:
		# am gesperrten Teil stehen: nichts passiert, Hinweis erscheint
		var t0: float = r.t
		while r.t - t0 < 3.0:
			r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
			await get_tree().process_frame
		check(not r.part_gone and r.part_prog == 0.0, "gesperrtes Teil lässt sich nicht aufnehmen")
		check(r.hud.prompt.visible and "gesperrt" in r.hud.p_txt.text, "Hinweis: " + r.hud.p_txt.text)
		check(r.hud.pills["tor"].get_parent().visible and "0/%d" % need in r.hud.pills["tor"].text, "HUD: " + r.hud.pills["tor"].text)
		await _shot("gesperrt.png")
		# großer Ernter (Läufer) zählt 2
		var big: Array = r.en.filter(func(e): return e.t == "w" and e.hp > 0)
		if big.size() > 0:
			_kill(big[0])
			await until(func(): return r.gate_pts > 0, 20, "Läufer gezählt")
			check(r.gate_pts == 2, "Ernter-Läufer zählt 2 (Zähler %d)" % r.gate_pts)
		# Drohnen, bis es reicht
		var tries := 0
		while not r.gate_open() and tries < 40:
			tries += 1
			var ds: Array = r.en.filter(func(e): return e.t == "d" and e.hp > 0 and e.gx < 0.0)
			if ds.is_empty():
				ds = r.en.filter(func(e): return e.t != "b" and e.hp > 0)
			var before: int = r.gate_pts
			_kill(ds[0])
			await until(func(): return r.gate_pts > before, 20, "Drohne gezählt")
			if not r.gate_open():
				check(r.part_n != null and not r.part_gone, "noch gesperrt bei %d/%d" % [r.gate_pts, need])
		check(r.gate_open(), "freigegeben bei %d/%d" % [r.gate_pts, need])
	else:
		await until(func(): return r.gate_open(), 120, "Freigabe beim Mitspieler")
		check(true, "Freigabe auch hier, Zähler %d/%d" % [r.gate_pts, need])
	check(r.gate_banner > 0.0, "Meldung „Senderteil freigegeben“ läuft")
	await wait(0.6)
	check("freigegeben" in r.hud.pills["tor"].text, "HUD: " + r.hud.pills["tor"].text)
	await _shot("frei.png")
	if actor:
		var t1: float = r.t
		while not r.part_gone and r.t - t1 < 15.0:
			r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
			await get_tree().process_frame
		check(r.carry, "Teil aufgenommen")
		await wait(0.5)
		check(not r.hud.pills["tor"].get_parent().visible, "Anzeige verschwindet nach dem Aufnehmen")
		if role == "":
			var L = r.lifts[0]
			var res_ok := [false]
			r.ended.connect(func(o, _ti, _tx): res_ok[0] = o)
			var t2 := Time.get_ticks_msec()
			while not r.over and Time.get_ticks_msec() - t2 < 120000:
				if r.beam_t <= 0:
					r.p.x = L.x; r.p.y = L.y; r.pa = -1e9; r.el = 0.0
				await get_tree().process_frame
			check(res_ok[0] and Data.S.parts[r.map_i] == 1, "Extraktion mit Senderteil, Teile %s" % [Data.S.parts])
	else:
		await until(func(): return r.part_gone, 60, "Teil beim Mitspieler aufgenommen")
		check(not r.carry, "Mitspieler trägt das Teil")
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
