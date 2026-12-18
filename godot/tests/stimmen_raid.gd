extends Node
## Raider sprechen mit Aufnahmen (seit 1.00078), solo und bei Gästen.
## Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit).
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
	Data.S.raids = 1
	Data.S.snd = true
	Data.S.voice = true
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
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
	say("Raid läuft")
	r.rein = 1e9
	for e in r.en:
		e.hp = 0
	await wait(1.0)
	var vs := {}
	for k in Sfx.streams:
		if k.begins_with("v") and k.contains("_"):
			vs[Sfx.streams[k]] = k
	var gehoert := {}
	var h = r.hu[0]
	var t0: float = r.t
	while r.t - t0 < 40.0 and gehoert.size() < 2:
		h.hp = maxf(h.hp, 999.0)
		if role != "gast":
			h.x = r.p.x + 60; h.y = r.p.y
			if r.t - t0 > 1.0 and int(r.t * 30) % 45 == 0:
				r.say_t = 0; h.say_t = 0; h.say_net = 0
				r.say_fx(h, ["Stirb!", "Komm raus!", "Ich bin getroffen!"][int(r.t) % 3])
		else:
			r.p.x = h.x - 60; r.p.y = h.y
		for q in Sfx.pool3d:
			if is_instance_valid(q) and q.playing and vs.has(q.stream):
				gehoert[vs[q.stream]] = true
		await get_tree().process_frame
	say("Raider %s (%s) gehört: %s" % [h.n, "Frau" if Data.FEM.has(h.n) else "Mann", gehoert.keys()])
	var ok := gehoert.size() > 0
	for k in gehoert:
		if k.ends_with("_w") != Data.FEM.has(h.n):
			ok = false
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
