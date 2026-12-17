extends Node
## Credits pro Raid (seit 1.00061): 1 je Schrott, 1 je Elektronik, 3 je Glutkern, +1 je besiegtem Gegner.
## Solo: ohne Umgebung (prüft auch Extraktion und verlorenen Raid). Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit).
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var r
var txt := ""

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
	Data.S.raids = 1
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func run() -> void:
	var ok := true
	# Formel
	if Data.value({"s": 10, "e": 4, "k": 2}, 3) != 10 + 4 + 6 + 3:
		say("FEHLER Formel %d" % Data.value({"s": 10, "e": 4, "k": 2}, 3)); ok = false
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
	if role == "host":
		# der Gastgeber zerstört für jeden Spieler einen Ernter (Gäste über das Netz)
		var ps: Array = r.co.all_p.values()
		ps.sort_custom(func(a, b): return a.id < b.id)
		var i := 0
		for q in ps:
			var e = r.en.filter(func(x): return x.hp > 0)[i]
			r.hit_e(e, 99999.0, Vector3.ZERO, q)
			i += 1
		say("Ernter zerstört für %d Spieler, eigene kills=%d" % [ps.size(), r.kills])
	elif role == "":
		var e = r.en[0]
		r.hit_e(e, 99999.0, Vector3.ZERO, r.p)
	if not await until(func(): return r.kills >= 1, 60, "eigener Abschuss gezählt"):
		ok = false
	r.pouch = {"s": 10, "e": 4, "k": 2}
	var want: int = 10 + 4 + 6 + r.kills + r.pk
	say("kills=%d pk=%d value=%d erwartet=%d" % [r.kills, r.pk, r.value(), want])
	if r.value() != want:
		ok = false
	if role == "":
		var cr0 := int(Data.S.cr)
		r.ended.connect(func(_o, _ti, tx): txt = tx)
		r.end(true)
		await wait(0.5)
		say("Credits %d -> %d · %s" % [cr0, Data.S.cr, txt.replace("\n", " | ")])
		if Data.S.cr - cr0 != want or not "besiegte" in txt:
			ok = false
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
