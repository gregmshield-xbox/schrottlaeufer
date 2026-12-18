extends Node
## Aufgaben je Gebiet (seit 1.00077). Solo: MAP=0..5, STUFE=0..2.
## HALF=1: nur den ersten Schritt erledigen, dann entkommen (DIE=1: stattdessen sterben) und prüfen, was gespeichert ist.
## KEEP=1: Spielstand von der Platte laden (zweiter Lauf nach HALF=1), Rest erledigen, Teil holen, entkommen.
## Koop: ROLE=host|gast, NR, N; Gast 1 erledigt die Aufgabe, der Gastgeber holt das Teil. SHOT=Ordner für Bilder.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var shot := OS.get_environment("SHOT")
var half := OS.get_environment("HALF") == "1"
var die := OS.get_environment("DIE") == "1"
var keep := OS.get_environment("KEEP") == "1"
var m := int(OS.get_environment("MAP"))
var stufe := int(OS.get_environment("STUFE"))
var r
var ok := true
var god := true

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
	if keep:
		Data.load_state()
	else:
		Data.S = Data.default_state()
		var pp := [0, 0, 0, 0, 0, 0]
		for i in m: pp[i] = 1
		Data.S.parts = pp
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.stufe = stufe
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	Data.S.map = m
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if god and is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

func _shot(name: String) -> void:
	if shot == "":
		return
	await wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot.path_join("%s_%d.png" % [name, m]))

## an einer Station stehen bleiben, bis sie erledigt ist (oder cond erfüllt)
func at(x: float, y: float, cond: Callable, what: String, s := 25.0) -> bool:
	var t0: float = r.t
	while not cond.call() and r.t - t0 < s:
		r.p.x = x + 6.0; r.p.y = y; r.el = 0.0
		await get_tree().process_frame
	check(cond.call(), what)
	return cond.call()

func sta(k: String, i: int):
	return r.auf.sta(k, i)

func _kill(e) -> void:
	if r.auth:
		r.hit_e(e, 99999.0, Vector3(1, 0, 0), r.p)
	else:
		r.co.hit("e", e.id, 99999.0, Vector3(1, 0, 0))

## Schritte der Aufgabe; nur der erste, wenn first
func task(first: bool) -> void:
	var A = r.auf
	match m:
		0:
			var want := 2 if first else 5
			var tries := 0
			while r.gate_pts < want and tries < 30:
				tries += 1
				var ds: Array = r.en.filter(func(e): return e.t == "d" and e.hp > 0)
				var b: int = r.gate_pts
				_kill(ds[0])
				await until(func(): return r.gate_pts > b, 20, "Drohne gezählt")
			check(r.gate_pts >= want, "Maschinen %d" % r.gate_pts)
		1:
			for i in 3:
				var s = sta("key", i)
				if s.ok: continue
				await at(s.x, s.y, func(): return s.ok, "Weichenschlüssel %d" % (i + 1))
				if first: return
			var w = sta("stw", 0)
			await at(w.x, w.y, func(): return w.ok, "Stellwerk umgestellt")
		2:
			var cnt := 0
			for i in 4:
				if A.bits(A.g("hs")) >= 3: break
				var s = sta("saeule", i)
				if s.ok: continue
				var k = sta("kern", i)
				await at(k.x, k.y, func(): return A.carry == "kern", "Wärmekern %d aufgenommen" % (i + 1))
				check(r.p.spd * 0.8 > 0, "trägt Kern")
				await at(s.x, s.y, func(): return s.ok, "Heizsäule %d läuft" % (i + 1))
				cnt += 1
				if first: return
		3:
			for i in 2:
				var b = sta("bunker", i)
				if not b.ok:
					await at(b.x, b.y, func(): return b.ok, "Bunker %d gesprengt" % (i + 1))
				if first: return
				var c = sta("code", i)
				await at(c.x, c.y, func(): return c.ok, "Codehälfte %d" % (i + 1))
		4:
			# ohne Kanister springt der Generator nicht an
			var t0: float = r.t
			while r.t - t0 < 4.0 and A.bits(A.g("fu")) < 2:
				r.p.x = r.gen.x + 6.0; r.p.y = r.gen.y
				await get_tree().process_frame
			if A.bits(A.g("fu")) < 2:
				check(not r.strom().on, "Generator ohne Kanister aus")
			for i in 2:
				var s = sta("tank", i)
				if s.ok: continue
				await at(s.x, s.y, func(): return A.carry == "tank", "Kanister %d aufgenommen" % (i + 1))
				await at(r.gen.x, r.gen.y, func(): return s.ok, "Kanister %d eingefüllt" % (i + 1))
				if first: return
			await at(r.gen.x, r.gen.y, func(): return r.strom().on, "Generator läuft")
		5:
			for i in 3:
				var s = sta("sender", i)
				if s.ok: continue
				await at(s.x, s.y, func(): return s.ok, "Störsender %d zerstört" % (i + 1))
				if first: return
			var b = A.boss
			check(b != null and not b.has_meta("sleep"), "Koloss erwacht")
			var tk: float = r.t
			while b and A.g("ko") == 0 and r.t - tk < 30.0:
				_kill(b)   # Gast: höchstens 600 Schaden je Meldung
				await wait(0.3)
			check(A.g("ko") == 1, "Koloss besiegt")

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "":
		main.start_raid()
		await until(func(): return main.raid != null, 30, "Raid")
	elif role == "host":
		Net.host()
		Net.map = m
		Net.stufe = stufe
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
	check(r.map_i == m and r.auf != null, "Gebiet %d, Aufgabe da" % r.map_i)
	say("Aufgabe: " + r.auf.hud_txt() + " · gespeichert vorher " + str(Data.auf_saved(m)))
	if keep:
		check(Data.auf_saved(m).size() > 0 and not r.gate_open(), "Fortschritt aus dem letzten Raid geladen: " + str(r.auf.pr))
	else:
		check(not r.gate_open(), "Senderteil gesperrt")
	await wait(0.3)
	await _shot("start")
	var actor := role == "" or (role == "gast" and nr == 1)
	if actor:
		await task(half)
	if half:
		await wait(0.5)
		var prz: Dictionary = r.auf.save_pr()
		say("nach dem ersten Schritt: " + str(prz) + " · " + r.auf.hud_txt())
		await _shot("halb")
		if die:
			god = false
			r.end(false, "Ausgeschaltet")
		else:
			var L = r.lifts[0]
			var t2: float = r.t
			while not r.over and r.t - t2 < 120.0:
				if r.beam_t <= 0:
					r.p.x = L.x; r.p.y = L.y; r.pa = -1e9; r.el = 0.0
				await get_tree().process_frame
		await wait(0.5)
		var sv := Data.auf_saved(m)
		var want_keep: bool = stufe == 0 or (stufe == 1 and not die)
		check((sv.size() > 0) == want_keep, "Stufe %d, %s: gespeichert %s (erwartet %s)" % [stufe, "tot" if die else "entkommen", sv, "ja" if want_keep else "nein"])
		say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
		say("FERTIG")
		get_tree().quit()
		return
	if not actor:
		await until(func(): return r.gate_open(), 300, "Freigabe beim Mitspieler")
	check(r.gate_open(), "Aufgabe erfüllt, Senderteil frei: " + r.auf.hud_txt())
	await wait(0.6)
	await _shot("frei")
	if role == "host" or role == "":
		var t1: float = r.t
		while not r.part_gone and r.t - t1 < 15.0:
			r.p.x = r.part_p.x + 20; r.p.y = r.part_p.y
			await get_tree().process_frame
		check(r.carry, "Teil aufgenommen")
		var L = r.lifts[0]
		var t2: float = r.t
		var rk0 := Data.rank()
		while not r.over and r.p.out == 0 and r.t - t2 < 120.0:
			if r.beam_t <= 0:
				r.p.x = L.x; r.p.y = L.y; r.pa = -1e9; r.el = 0.0
			await get_tree().process_frame
		if role == "":
			await wait(0.5)
			if m == 5:
				check(Data.rank() == rk0 + 1 and Data.auf_saved(m).is_empty(), "Sieg: Rang %d, Aufgaben leer %s" % [Data.rank(), Data.S.get("auf")])
			else:
				check(Data.part_done(m) and Data.auf_saved(m).is_empty(), "Teil gesichert, Aufgabe gelöscht · Teile %s · over=%s out=%d" % [Data.S.parts, r.over, r.p.out])
	else:
		await until(func(): return r.part_gone, 60, "Teil beim Gastgeber")
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
