extends Node
## Raketenwerfer (1.00063): Slots, alter Spielstand mit MP, Druckwelle zerstört zwei Drohnen.
## Solo: ohne Umgebung. Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit). Im Koop schießt der Gast,
## der Gastgeber setzt die Drohnen und rechnet den Schaden.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var r
var ok := true
var saw_pr := false   ## Rakete eines Mitspielers gesehen

func say(t) -> void:
	print("[%s%d] %s" % [role if role != "" else "solo", nr, t])

func check(c: bool, t: String) -> void:
	say(("ok   " if c else "FEHLER ") + t)
	ok = ok and c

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
	# alter Spielstand: MP in Slot 1, Präzisionsgewehr in Slot 2
	var S := Data.default_state()
	S.own = ["ar", "smg", "sn"]
	S.load = ["smg", "sn"]
	Data.S = S
	Data._fix_weapons()
	check(Data.S.own == ["ar", "rl", "sn"], "MP wird Raketenwerfer: %s" % [Data.S.own])
	check(Data.S.load == ["ar", "sn"], "Slot 1 Sturmgewehr, Slot 2 bleibt: %s" % [Data.S.load])
	S.own = ["rf", "smg"]; S.load = ["smg", null]
	Data._fix_weapons()
	check(Data.S.load == ["rf", "rl"], "MP aus Slot 1 wandert als Raketenwerfer in Slot 2: %s" % [Data.S.load])
	S.own = ["rf"]; S.load = ["rf", "rf"]
	Data._fix_weapons()
	check(Data.S.load == ["rf", null], "nur Startgewehr: %s" % [Data.S.load])
	check(Data.WP.ar.n.contains("Stahlgewitter"), "Name: " + Data.WP.ar.n)
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.ausr = 3
	Data.S.own = ["ar", "rl", "sg", "sn"]
	Data.S.load = ["ar", "rl"]
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)
	if is_instance_valid(r):
		for k in r.rkts:
			if k.pl and not k.mine:
				saw_pr = true

func drones() -> Array:
	return r.en.filter(func(e): return e.hp > 0 and e.t == "d")

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "":
		# Werkstatt: Slot-Knöpfe
		var hub = main.hub
		hub._slot(1, "sg")
		check(Data.S.load == ["ar", "sg"], "Slot 2 auf Schrotflinte: %s" % [Data.S.load])
		hub._slot(1, "sg")
		check(Data.S.load == ["ar", null], "Slot 2 leer: %s" % [Data.S.load])
		hub._slot(0, "rl")
		check(Data.S.load == ["ar", "rl"], "Slot 1 bleibt fest: %s" % [Data.S.load])
		main.start_raid()
		await until(func(): return main.raid != null, 60, "Raid")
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
	check(r.slots == ["ar", "rl"], "Slots im Raid: %s" % [r.slots])
	check(r.ammo["rl"] == 1 and r.pool_of(Data.WP.rl) == (150 - 5) / 5, "Raketen: %d im Rohr, %d Vorrat" % [r.ammo["rl"], r.pool_of(Data.WP.rl)])
	if role != "gast":
		for e in r.en.duplicate():
			if e.t == "d" and e.hp > 0:
				r.hit_e(e, 1e6, Vector3.ZERO, null)   # meldet es auch den Gästen
		await wait(1.0)
	# Drohnen neben den Schützen setzen (beim Gastgeber, Gäste bekommen sie gemeldet)
	var shooter = r.p
	if role == "host":
		if not await until(func(): return r.co.mates.size() > 0, 30, "Gast da"): return
		shooter = r.co.mates[0]
	if role != "gast":
		var c := Vector2(shooter.x + cos(shooter.ang) * 260.0, shooter.y + sin(shooter.ang) * 260.0)
		for k in 2:
			var e = r.mk(c + Vector2(0, -45 + 90 * k), "d")
			e.h = 60.0; e.th = 60.0; e.spd = 0.0; e.st = "patrol"
			r.en.append(e)
			if r.co:
				r.co.ev("sp", [e.id, e.x, e.y, e.h, e.wv])
		say("Drohnen gesetzt, Leben %.0f" % r.en[-1].hp)
	if role == "host":
		var t0: float = r.t
		await until(func(): return drones().size() == 2, 20, "Drohnen da")
		await until(func(): return drones().size() == 0, 120, "beide Drohnen durch die Rakete des Gastes zerstört")
		await until(func(): return saw_pr, 120, "Rakete des Gastes zu sehen")
		check(saw_pr, "Gastgeber sieht die Rakete des Gastes fliegen")
		check(drones().size() == 0, "Gastgeber: Rakete des Gastes zerstört beide Drohnen (nach %.1f s Spielzeit)" % (r.t - t0))
	else:
		if not await until(func(): return drones().size() == 2, 120, "genau die zwei neuen Drohnen sichtbar"): return
		var ds := drones()
		var a = ds[0]
		var b = ds[1]
		var tg := Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
		tg.y = r.gh(tg.x, tg.z) + a.h
		# echter Schuss über die Waffe: auf die Mitte zielen
		r.cur = 1
		r._build_gun()
		check(r.cur_w().id == "rl", "Raketenwerfer in der Hand")
		var nb: int = r.rkts.size()
		r.prk(Vector3(r.p.x, r.gh(r.p.x, r.p.y) + 34.0, r.p.y), tg, true)
		check(r.rkts.size() == nb + 1, "Rakete fliegt")
		await until(func(): return drones().size() == 0, 60, "Drohnen zerstört")
		check(drones().size() == 0, "Druckwelle zerstört beide Drohnen")
		# einmal über den normalen Abzug schießen
		r.ammo["rl"] = 1
		var pool0: int = r.res_s
		r.mouse_down = true
		await until(func(): return r.ammo["rl"] == 0, 10, "Abzug")
		r.mouse_down = false
		check(r.rel_t > 3.0, "lädt lange nach (%.1f s)" % r.rel_t)
		var f := 0
		while r.rel_t > 0.0 and f < 900:   # nach Bildern zählen, die Cloud ist langsam
			await get_tree().process_frame
			f += 1
		check(r.ammo["rl"] == 1 and pool0 - r.res_s == 5, "Nachladen kostet 5 Sondermunition (%d)" % (pool0 - r.res_s))
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(4.0 if role == "host" else 2.0)
	say("FERTIG")
	get_tree().quit()
