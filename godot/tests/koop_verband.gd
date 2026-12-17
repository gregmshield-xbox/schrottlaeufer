extends Node
## Koop: Ein Verband heilt Gastgeber und Gäste vollständig, und die anderen sehen das volle Leben.
## ROLE=host|gast, NR, N (zählt Gastgeber mit).
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var r

func say(t) -> void:
	print("[%s%d] %s" % [role, nr, t])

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
	Data.S.lv.panzer = 2
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r):
		r.en.clear()

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "host":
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
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 200, "Raid läuft"): return
	r = main.raid
	r.rein = 1e9
	await wait(1.0)
	var ok := true
	# eigenes Leben auf 10 %, Verband benutzen
	r.p.hp = r.p.mx * 0.1
	r.heals = 1
	r.heal()
	var low_seen := false
	var t0: float = r.t
	while r.heal_t > 0 and r.t - t0 < 10.0:
		await get_tree().process_frame
	var good: bool = is_equal_approx(r.p.hp, r.p.mx)
	say("eigenes Leben nach Verband: %.1f / %.1f %s" % [r.p.hp, r.p.mx, "OK" if good else "FEHLER"])
	ok = ok and good and r.heals == 0
	# die Mitspieler sehen nach kurzer Zeit volles Leben
	await wait(3.0)
	for q in r.co.mates:
		var g2: bool = q.hp >= q.mx - 0.5
		say("Mitspieler %s: %.1f / %.1f %s" % [q.name, q.hp, q.mx, "OK" if g2 else "FEHLER"])
		ok = ok and g2
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 2.0)
	say("FERTIG")
	get_tree().quit()
