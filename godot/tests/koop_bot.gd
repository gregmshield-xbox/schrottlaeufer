extends Node
## Koop-Test mit mehreren echten Programmen. Umgebung: ROLE=host|gast, NR=0.., N=Spielerzahl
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
	Data.S.q = "niedrig" if OS.get_environment("LOWQ") != "" else ["hoch", "niedrig", "mittel", "ultra"][nr]
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	Data.S.load = ["ar", null]
	Data.S.own = ["rf", "ar"]
	Data.S.ausr = 5
	Data.S.fpsc = 60
	# Schwierigkeit: nur der Gastgeber wählt (STUFE), Gäste haben absichtlich eine andere eigene Wahl
	Data.S.stufe = int(OS.get_environment("STUFE")) if role == "host" and OS.get_environment("STUFE") != "" else 0
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func alive() -> bool:
	return is_instance_valid(r) and not r.over

func god() -> void:
	pass

## Testspieler bleiben am Leben, bis der Test sie absichtlich fällt
func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func tp(x, y) -> void:
	r.p.x = x; r.p.y = y; r.pa = -1e9; r.el = 0.0

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	Net.notice.connect(func(t): say("Meldung: " + t))
	if role == "host":
		say("host() = %s" % Net.host())
		if not await until(func(): return Net.peers.size() == n, 30, "alle beigetreten"): return
		if not await until(func(): return Net.all_ready(), 60, "alle bereit"): return
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		say("join() = %s" % Net.join(OS.get_environment("ADDR") if OS.has_environment("ADDR") else "127.0.0.1"))
		if not await until(func(): return Net.active, 15, "verbunden: " + Net.last_err): return
		Net.toggle_ready()
		say("Lobby: %s" % [Net.peers.values().map(func(q): return "%s/%d" % [q.name, q.slot])])
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100, "Raid läuft"): return
	r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	say("los: Karte %d, Stufe %s, W %d, Prüfsumme gleich=%s, Spieler %d, Ernter %d mit Leben %d, Schaden× %.2f" % [r.map_i, Data.mach_stufe().n, int(r.W), not r.co.map_bad, r.co.all_p.size(), r.en.size(), r.en[0].hp, Data.dmg_mul()])
	await wait(1.0)
	# 1. Bewegung: alle laufen, Positionen vergleichen
	Input.action_press("fwd")
	await wait(1.0)
	Input.action_release("fwd")
	await wait(2.5)
	say("POS ich=%d/%d  %s" % [r.p.x, r.p.y, r.co.mates.map(func(q): return "%s=%d/%d" % [q.name, q.x, q.y])])
	var es = r.en.slice(0, 4).map(func(e): return "%d:%d/%d" % [e.id, e.x, e.y])
	say("ERNTER t=%.1f %s" % [r.t, es])
	# 2. Gast 1 schießt auf einen Ernter
	var e0 = r.en[0]
	var id0: int = e0.id
	if nr == 1:
		var a := 0.0
		for i in 16:
			a = i * TAU / 16
			if r.los(e0.x, e0.y, e0.h, e0.x + cos(a) * 130, e0.y + sin(a) * 130, 34) and not r.in_wall(e0.x + cos(a) * 130, e0.y + sin(a) * 130, 16):
				break
		tp(e0.x + cos(a) * 130, e0.y + sin(a) * 130)
		r.mouse_down = true
		var t0 := Time.get_ticks_msec()
		while r.co._eid.has(id0) and Time.get_ticks_msec() - t0 < 20000:
			god()
			r.p.ang = atan2(e0.y - r.p.y, e0.x - r.p.x)
			r.p.pitch = clampf(atan2(e0.h - 45, r.hyp(e0.x - r.p.x, e0.y - r.p.y)), -0.6, 0.8)
			if r.ammo[r.cur_w().id] == 0 and r.rel_t <= 0: r.reload()
			await get_tree().process_frame
		r.mouse_down = false
		say("Ernter %d weg=%s nach %.1f s, Kills %d, Beute %s" % [id0, not r.co._eid.has(id0), (Time.get_ticks_msec() - t0) / 1000.0, r.kills, r.pouch])
	else:
		var t0 := Time.get_ticks_msec()
		while r.co._eid.has(id0) and r.en.has(e0) and Time.get_ticks_msec() - t0 < 21000:
			god()
			await get_tree().process_frame
		say("sehe Ernter %d tot=%s, Kills %d, Beute %s" % [id0, not r.en.has(e0), r.kills, r.pouch])
	for i in 60:
		god()
		await get_tree().process_frame
	# 3. Gast 1 geht zu Boden, Gastgeber richtet ihn auf
	if nr == 1:
		tp(r.W / 2 + 300, 200)
		await wait(0.3)
		r.p.hp = 0.0
		r.end(false, "Ausgeschaltet")
		say("am Boden=%s out=%d" % [r.p.down, r.p.out])
		await until(func(): return not r.p.down, 20, "aufgerichtet")
		say("aufgerichtet: down=%s Leben=%d" % [r.p.down, r.p.hp])
	elif role == "host":
		await until(func(): return r.co.mates.any(func(q): return q.down), 25, "sehe Mitspieler am Boden")
		var q = r.co.mates.filter(func(x): return x.down)[0]
		var t1 := Time.get_ticks_msec()
		while q.down and Time.get_ticks_msec() - t1 < 15000:
			god()
			tp(q.x + 20, q.y)
			await get_tree().process_frame
		say("habe %s aufgerichtet: %s" % [q.name, not q.down])
	else:
		for i in 400:
			god()
			await get_tree().process_frame
	# 4. Gast 1 nimmt das Senderteil und stirbt endgültig; der Gastgeber holt es und entkommt
	if nr == 1:
		tp(r.part_p.x + 10, r.part_p.y)
		var t1 := Time.get_ticks_msec()
		while not r.part_gone and Time.get_ticks_msec() - t1 < 8000:
			god()
			tp(r.part_p.x + 10, r.part_p.y)
			await get_tree().process_frame
		say("trage Teil=%s" % r.carry)
		await wait(0.5)
		r.end(false, "Aufgegeben")
		say("ausgeschieden out=%d, schaue zu: %s" % [r.p.out, r.view_p().name])
	else:
		if not await until(func():
			god()
			return r.part_gone, 40, "Teil aufgenommen gesehen"): return
		await until(func():
			god()
			return not r.part_gone, 10, "Teil wieder da")
		say("Teil liegt bei %d/%d" % [r.part_p.x, r.part_p.y])
	if role == "host":
		var t1 := Time.get_ticks_msec()
		while not r.carry and Time.get_ticks_msec() - t1 < 8000:
			god()
			tp(r.part_p.x + 10, r.part_p.y)
			await get_tree().process_frame
		say("Gastgeber trägt Teil=%s" % r.carry)
	if nr != 1:
		await wait(1.0 if role == "host" else 2.0)
		var L = r.lifts[0]
		var t1 := Time.get_ticks_msec()
		while r.p.out == 0 and Time.get_ticks_msec() - t1 < 30000:
			god()
			if r.beam_t <= 0: tp(L.x, L.y)
			await get_tree().process_frame
		say("Ausgang: out=%d" % r.p.out)
	await until(func(): return main.res_o.visible, 40, "Ergebnis")
	say("ERGEBNIS %s | %s" % [main.res_t.text, main.res_p.text.replace("\n", " / ")])
	say("Teile: %s  Material %s" % [Data.S.parts, Data.S.mat])
	main.back_to_hub()
	await wait(1.5)
	say("Lobby danach: aktiv=%s, %d Spieler, Runde=%s" % [Net.active, Net.peers.size(), Net.in_round])
	await wait(1.0)
	if role == "host":
		await wait(1.5)
	say("FERTIG")
	get_tree().quit()
