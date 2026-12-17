extends Node
## Schießt auf eine Drohne, die quer zum Schützen fliegt (180 Einheiten/s, Abstand 300).
## ROLE=solo (Einzelspieler) oder ROLE=host/gast mit N=2 (der Gast schießt).
## Ausgabe: wie viel Schaden in 6 Sekunden Dauerfeuer ankam.
var main
var role := OS.get_environment("ROLE")
var r
var e
var shooter
var circ := false
var ang := 0.0

func say(t) -> void:
	print("[%s] %s" % [role, t])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > s * 1000:
			say("FEHLER Zeit abgelaufen")
			get_tree().quit()
			return false
		await get_tree().process_frame
	return true

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.pname = "Gast" if role == "gast" else "Gregor"
	Data.S.load = ["ar", null]
	Data.S.own = ["rf", "ar"]
	Data.S.fpsc = 60
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

## Gastgeber/Einzelspieler: Drohne kreist quer um den Schützen
func _process(dt: float) -> void:
	if not is_instance_valid(r):
		return
	if r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)
	if circ and e and shooter:
		ang += dt * 180.0 / 300.0
		e.x = shooter.x + cos(ang) * 300.0
		e.y = shooter.y + sin(ang) * 300.0
		e.h = 100.0; e.th = 100.0; e.climb = 0.0
		e.spd = 0.0
		e.vx = -sin(ang) * 180.0; e.vy = cos(ang) * 180.0
		e.cd = 99.0

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "solo":
		main.start_raid()
		await until(func(): return main.raid != null and main.raid.en.size() > 0, 30)
	elif role == "host":
		Net.host()
		await until(func(): return Net.peers.size() == 2, 30)
		await until(func(): return Net.all_ready(), 60)
		await wait(0.5)
		main.start_raid()
		await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100)
	else:
		await wait(1.0)
		Net.join("127.0.0.1")
		await until(func(): return Net.active, 15)
		Net.toggle_ready()
		await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100)
	r = main.raid
	r.walls.clear()
	for x in r.en:
		if x.t == "d":
			e = x
			break
	if role != "gast":
		e.hp = 6000.0
		shooter = r.p if role == "solo" else r.co.mates[0]
		await wait(0.5)
		circ = true
	await wait(2.0)
	var hp0: float = e.hp
	if role != "host":
		r.mouse_down = true
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 6000:
			r.p.ang = atan2(e.y - r.p.y, e.x - r.p.x)
			r.p.pitch = clampf(atan2(e.h - 45, r.hyp(e.x - r.p.x, e.y - r.p.y)), -0.6, 0.8)
			if r.ammo[r.cur_w().id] == 0 and r.rel_t <= 0: r.reload()
			await get_tree().process_frame
		r.mouse_down = false
	else:
		await wait(6.0)
	await wait(1.0)
	say("ERGEBNIS Drohne %d: Schaden %d in 6 s (Leben %d -> %d)" % [e.id, hp0 - e.hp, hp0, e.hp])
	await wait(1.0)
	get_tree().quit()
