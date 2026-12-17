extends Node
## MG-Geräusch der Ernter verstummt beim Abschuss, beim Gastgeber und bei den Gästen.
## Solo: ohne Umgebung. Koop: ROLE=host|gast, NR=0.., N=Spielerzahl (wie koop_bot).
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var r

func say(t) -> void:
	print("[%s%d] %s" % [role if role != "" else "solo", nr, t])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float, what: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > s * 1000:
			say("FEHLER Zeit abgelaufen: " + what)
			return false
		await get_tree().process_frame
	return true

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	Data.S.load = ["ar", null]
	Data.S.own = ["rf", "ar"]
	Data.S.ausr = 5
	Data.S.fpsc = 60
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "":
		main.start_raid()
		await until(func(): return main.raid != null, 30, "Raid")
		for i in 5:
			await get_tree().process_frame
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
	Data.S.snd = true
	for h in r.hu:
		h.hp = 0
	await wait(1.5)
	if not r.auth:
		# Gast: jedes Wrack mit MG-Geräusch merken und nach dem Abschuss prüfen
		var heard := {}
		var bad := 0
		var done := 0
		var g0: float = r.t
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 300000 and not r.over and done == 0:
			for e in r.en:
				if e.mg_snd and e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop"):
					heard[e.id] = e
			for id in heard.keys():
				var e = heard[id]
				if not e in r.en:
					await wait(0.6)
					var still: bool = e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop")
					say("Ernter %d abgeschossen, MG-Schleife läuft noch: %s" % [id, still])
					if still:
						bad += 1
					heard.erase(id)
					done += 1
			await get_tree().process_frame
		say("ERGEBNIS %s" % ("OK" if done > 0 and bad == 0 else "FEHLER (geprüft %d, falsch %d)" % [done, bad]))
		await wait(2.0)
		say("FERTIG")
		get_tree().quit()
		return
	# Gastgeber/Solo: ein MG-Ernter jagt den Spieler, wird mitten in der Salve abgeschossen
	r.rein = 1e9
	if role != "":
		await wait(10.0)
	var e = null
	for x in r.en:
		if x.wv == "mg" and (x.t == "w" or x.t == "b"):
			e = x
			break
	if e == null:
		say("ERGEBNIS FEHLER: kein MG-Ernter auf der Karte")
		get_tree().quit()
		return
	say("Ernter %d Typ %s" % [e.id, e.t])
	var g0: float = r.t
	var t0 := Time.get_ticks_msec()
	var loop := false
	while r.t - g0 < 60.0 and Time.get_ticks_msec() - t0 < 240000:
		e.x = r.p.x + 260; e.y = r.p.y
		e.st = "hunt"; e.aw = 1.25; e.tq = r.p; e.lx = r.p.x; e.ly = r.p.y
		e.hp = maxf(e.hp, 50.0)
		if e.mg_snd and e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop") and e.mg_n > 3:
			loop = true
			break
		await get_tree().process_frame
	say("MG feuert: %s (nach %.1f s Spielzeit)" % [loop, r.t - g0])
	if not loop:
		say("ERGEBNIS FEHLER: MG hat nicht gefeuert")
		get_tree().quit()
		return
	await wait(1.5 if role != "" else 0.3)
	r.hit_e(e, 1e9, Vector3.ZERO, r.p)
	await wait(1.5)
	var still: bool = e.mg_snd.playing and e.mg_snd.stream == Sfx.streams.get("mg_loop")
	say("nach Abschuss: MG-Schleife läuft noch: %s" % still)
	say("ERGEBNIS %s" % ("FEHLER" if still else "OK"))
	await wait(8.0 if role != "" else 0.5)
	say("FERTIG")
	get_tree().quit()
