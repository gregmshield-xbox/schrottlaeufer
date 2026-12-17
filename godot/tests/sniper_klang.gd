extends Node
## Präzisionsgewehr spielt den neuen Schuss (gun_sn aus sniper_vorlage.mp3), solo und bei Gästen.
## Solo: ohne Umgebung. Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit). Der Gastgeber schießt.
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
	Data.S.own = ["rf", "sn"]
	Data.S.load = ["sn", "rf"]
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func plays_2d() -> bool:
	for p in Sfx.pool:
		if p.playing and p.stream == Sfx.streams.get("gun_sn"):
			return true
	return false

func plays_3d() -> bool:
	for p in Sfx.pool3d:
		if is_instance_valid(p) and p.playing and p.stream == Sfx.streams.get("gun_sn"):
			return true
	return false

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
	for e in r.en:
		e.hp = 0
	await wait(2.0)
	var ok := true
	var s: AudioStreamWAV = Sfx.streams.get("gun_sn")
	var len := s.get_length() if s else 0.0
	say("gun_sn geladen: %s · Länge %.2f s" % [s != null, len])
	if s == null or len < 2.5 or len > 3.0:
		ok = false
	if role == "gast":
		ok = ok and await until(plays_3d, 60, "Schuss des Gastgebers mit dem Falken zu hören")
		say("Gast hört Falken-Schuss: %s" % ok)
	else:
		say("Waffe: %s" % r.cur_w().id)
		if r.cur_w().id != "sn":
			ok = false
		var heard := false
		for k in 6:   # mehrmals schießen, damit die Gäste es sicher mitbekommen
			r.ammo["sn"] = 5
			r.mouse_down = true
			var t0: float = r.t
			while r.t - t0 < 0.3:
				heard = heard or plays_2d()
				await get_tree().process_frame
			r.mouse_down = false
			await wait(1.5)
		say("Eigener Schuss zu hören: %s" % heard)
		ok = ok and heard
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(4.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
