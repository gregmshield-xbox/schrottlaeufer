extends Node
## Angriff der Reihe nach: viele jagende Drohnen um jeden Spieler, höchstens 2 greifen je Spieler gleichzeitig an.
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
		if not await until(func(): return Net.active, 15, "verbunden"): return
		Net.toggle_ready()
	if role != "":
		if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100, "Raid läuft"): return
	r = main.raid
	for h in r.hu:
		h.hp = 0
	await wait(1.5)
	if not r.auth:
		# Gast: nur zuschauen, ob Laser und Raketen ankommen
		var seen := {}
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 150000 and not r.over:
			for e in r.en:
				if e.chg > 0.0:
					seen[e.id] = true
			await get_tree().process_frame
		say("Gast sieht %d Ernter, %d verschiedene Drohnen haben Laser geladen" % [r.en.size(), seen.size()])
		await wait(3.0)
		say("FERTIG")
		get_tree().quit()
		return
	# Gastgeber/Solo: alte Ernter weg, je Spieler 8 jagende Drohnen im Kreis
	for e in r.en.duplicate():
		r.hit_e(e, 1e9, Vector3.ZERO, null)
	await wait(1.0)
	r.en = r.en.filter(func(e): return e.hp > 0)
	r.rein = 1e9
	var ps: Array = r.tgts
	say("Spieler: %d" % ps.size())
	var wv := ["laser", "rakete", "flamme"]
	for q in ps:
		for i in 8:
			var a := TAU * i / 8.0
			var e = r.mk(Vector2(q.x + cos(a) * 220, q.y + sin(a) * 220), "d")
			e.wv = wv[i % 3]
			e.h = 90.0; e.th = 90.0
			e.st = "hunt"; e.aw = 1.25; e.tq = q; e.lx = q.x; e.ly = q.y
			r.en.append(e)
			if r.co:
				r.co.ev("sp", [e.id, e.x, e.y, e.h, e.wv])
	var maxs := {}
	var bad := 0
	var turns := {}
	var startc := {}
	var prev := {}
	var t0 := Time.get_ticks_msec()
	var g0: float = r.t
	while r.t - g0 < 40.0 and Time.get_ticks_msec() - t0 < 240000:
		var cnt := {}
		for e in r.en:
			if e.hp <= 0:
				continue
			e.hp = maxf(e.hp, 30.0)
			if e.slot and e.slot_q == e.tq:
				cnt[e.tq] = cnt.get(e.tq, 0) + 1
				turns[e.id] = true
			var busy: bool = e.chg > 0.0 or e.rk_n > 0
			if busy and not prev.get(e.id, false):
				startc[e.id] = startc.get(e.id, 0) + 1
				if not (e.slot and e.slot_q == e.tq):
					bad += 1
			prev[e.id] = busy
		for q in cnt:
			maxs[q.name] = maxi(maxs.get(q.name, 0), cnt[q])
		await get_tree().process_frame
	var att := 0
	for k in startc:
		att += startc[k]
	say("Spielzeit %.1f s in %.1f s echt" % [r.t - g0, (Time.get_ticks_msec() - t0) / 1000.0])
	say("höchstens gleichzeitig je Spieler: %s" % maxs)
	say("Drohnen mit Angriffsplatz: %d von %d, Angriffe gestartet: %d, Angriffe ohne Platz: %d" % [turns.size(), r.en.size(), att, bad])
	var ok := bad == 0 and maxs.values().all(func(v): return v <= 2) and turns.size() > 2 * ps.size() and att > 0
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(4.0)
	say("FERTIG")
	get_tree().quit()
