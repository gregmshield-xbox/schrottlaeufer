extends "res://tests/koop_bot.gd"
## Koop-Sonderfälle. FALL = kampf | bombe | sieg | hostweg | gastweg | allebod
var fall := OS.get_environment("FALL")
var low := 1e9
var god_on := true

func _process(d: float) -> void:
	if god_on:
		super(d)

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if OS.has_environment("KARTE"): Data.S.parts = [1, 1, 1, 1, 1, 1].slice(0, int(OS.get_environment("KARTE"))) + [0, 0, 0, 0, 0, 0].slice(int(OS.get_environment("KARTE")))
	else: Data.S.parts = [1, 1, 1, 1, 1, 0] if fall in ["sieg", "kampf"] else [0, 0, 0, 0, 0, 0]
	Net.notice.connect(func(t): say("Meldung: " + t))
	if role == "host":
		Net.host()
		if not await until(func(): return Net.peers.size() == n, 30, "alle da"): return
		if not await until(func(): return Net.all_ready(), 60, "alle bereit"): return
		await wait(0.3)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		Net.join(OS.get_environment("ADDR") if OS.has_environment("ADDR") else "127.0.0.1")
		if not await until(func(): return Net.active, 15, "verbunden"): return
		Net.toggle_ready()
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100, "Raid läuft"): get_tree().quit(); return
	r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	await wait(1.0)
	match fall:
		"kampf": await kampf()
		"bombe":
			if role == "host": r.t = 588.0
			await until(func(): return r.nuke_t > 0.0, 25, "Bombe")
			say("Bombe fällt bei t=%.1f" % r.t)
		"sieg": await sieg()
		"hostweg":
			r.pouch.s = 7
			if role == "host":
				await wait(1.5); say("Programm wird hart beendet"); OS.kill(OS.get_process_id())
			var t0 := Time.get_ticks_msec()
			await until(func(): return main.res_o.visible, 40, "Abbruch erkannt")
			say("erkannt nach %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
		"gastweg":
			if nr == 1:
				var t2 := Time.get_ticks_msec()
				while not r.carry and Time.get_ticks_msec() - t2 < 9000:
					tp(r.part_p.x + 10, r.part_p.y); await get_tree().process_frame
				await wait(0.7)
				say("trage Teil=%s, gehe jetzt" % r.carry); Net.leave(); await wait(0.5); get_tree().quit(); return
			await until(func(): return r.part_gone, 20, "Teil weg")
			await until(func(): return not r.part_gone, 30, "Teil wieder frei")
			say("Teil frei=%s, Mitspieler %d" % [not r.part_gone, r.co.mates.size()])
			r.end(false, "Aufgegeben")
		"leitung":
			# Laufen im Kreis: springt die Figur des anderen? Dazu Datenmenge messen
			Net._peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
			Input.action_press("fwd")
			var q = r.co.mates[0]
			var lx: float = q.x; var ly: float = q.y
			var mx := 0.0; var jump := 0; var fr := 0
			var t3 := Time.get_ticks_msec()
			var lt := t3
			while Time.get_ticks_msec() - t3 < 10000:
				r.p.ang += 0.8 * get_process_delta_time()
				await get_tree().process_frame
				var nt := Time.get_ticks_msec()
				var v: float = r.hyp(q.x - lx, q.y - ly) / maxf(0.001, (nt - lt) / 1000.0)
				if nt > lt:
					fr += 1
					mx = maxf(mx, v)
					if v > 600.0 and r.hyp(q.x - lx, q.y - ly) > 12.0: jump += 1
				lx = q.x; ly = q.y; lt = nt
			Input.action_release("fwd")
			say("10 s Laufen: Bilder %d, Sprünge %d, gesendet %.1f KB/s, Ping %d ms" % [fr, jump, Net._peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) / 10240.0, Net._peer.get_peer(Net.multiplayer.get_peers()[0]).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)])
			await wait(1.5)
			say("Endstand ich=%d/%d anderer=%d/%d" % [r.p.x, r.p.y, q.x, q.y])
			r.end(false, "Aufgegeben")
		"lang":
			# langer Raid: alle laufen umher und schießen, Verstärkung kommt dazu
			var t4 := Time.get_ticks_msec()
			var last := 0
			r.mouse_down = true
			Input.action_press("fwd")
			while Time.get_ticks_msec() - t4 < 130000 and not r.over:
				r.p.ang += 0.5 * get_process_delta_time()
				r.heals = 5
				r.res = 400
				var sec := int((Time.get_ticks_msec() - t4) / 10000)
				if sec != last:
					last = sec
					if r.en.size(): tp(r.en[(sec * 7) % r.en.size()].x + 120, r.en[(sec * 7) % r.en.size()].y)
					say("t=%.0f Ernter %d Kugeln %d Raketen %d Kisten %d Knoten %d Mitspieler %d Leben %d" % [r.t, r.en.size(), r.bul.size(), r.rkts.size(), r.crates.size(), get_tree().get_node_count(), r.co.mates.size(), r.p.hp])
				await get_tree().process_frame
			r.mouse_down = false
			r.end(false, "Aufgegeben")
		"wild":
			# wie ein echter Spieler: alle Aktionen durcheinander, Häuser, Kisten, Fallen, Sterben
			var t5 := Time.get_ticks_msec()
			var nx := 0
			var kk := 0
			god_on = false
			r.slots = ["ar", "sn"]; r.ammo = {"ar": 30, "sn": 5}
			while Time.get_ticks_msec() - t5 < int(OS.get_environment("DAUER")) * 1000 and not r.over:
				r.p.ang += randf_range(-4, 4) * get_process_delta_time()
				r.res = 400; r.res_s = 90
				if r.p.act() and r.p.hp < 20 and randf() < 0.9: r.p.hp = r.p.mx
				if Time.get_ticks_msec() > nx:
					nx = Time.get_ticks_msec() + 350
					for a in ["fwd", "left", "right", "sprint"]:
						if randf() < 0.5: Input.action_press(a)
						else: Input.action_release(a)
					r.mouse_down = randf() < 0.6
					r.mouse_ads = randf() < 0.3
					kk += 1
					match randi() % 12:
						0: r.heals = 5; r.p.hp = minf(r.p.hp, 60.0); r.heal()
						1: r.crouch()
						2: r.reload()
						3: r.swap_w()
						4: r.scan()
						5: r.t_jump = true
						6:
							var c = r.crates[randi() % r.crates.size()]
							if r.p.act(): tp(c.x + 20, c.y)
						7:
							if r.en.size() and r.p.act():
								var e = r.en[randi() % r.en.size()]; tp(e.x + 90, e.y)
						8:
							if r.hu.size() and r.p.act():
								var h = r.hu[randi() % r.hu.size()]; tp(h.x + 60, h.y)
						9:
							if r.p.act() and r.co.mates.size() and r.co.mates[0].down: tp(r.co.mates[0].x + 20, r.co.mates[0].y)
						10:
							if r.p.act() and r.wins.size(): var w = r.wins[randi() % r.wins.size()]; tp(w.c.x + w.n.x * 25, w.c.y + w.n.y * 25)
						11: main.set_pause(not r.paused)
					if kk % 20 == 0: say("t=%.0f Aktionen %d down=%s out=%d Ernter %d" % [r.t, kk, r.p.down, r.p.out, r.en.size()])
				await get_tree().process_frame
			for a in ["fwd", "left", "right", "sprint"]: Input.action_release(a)
			r.mouse_down = false
			if not r.over: r.end(false, "Aufgegeben"); if r.p.down: r.end(false, "Aufgegeben")
		"allebod":
			god_on = false
			await wait(nr * 1.0)
			r.p.hp = 0.0; r.end(false, "Ausgeschaltet")
			say("down=%s out=%d" % [r.p.down, r.p.out])
	await until(func(): return main.res_o.visible, 45, "Ergebnis")
	say("ERGEBNIS %s | %s" % [main.res_t.text, main.res_p.text.replace("\n", " / ")])
	say("Rang %d Teile %s Material %s" % [Data.S.rank, Data.S.parts, Data.S.mat])
	main.back_to_hub()
	await wait(1.5)
	say("danach: aktiv=%s Spieler=%d %s" % [Net.active, Net.peers.size(), Net.last_err])
	await wait(1.0 + (2.0 if role == "host" else 0.0))
	get_tree().quit()

func kampf() -> void:
	# Gast steht zwischen den Ernter-Wachen, der Gastgeber weit weg: greifen sie den Gast an?
	if role == "host":
		tp(260, 260)
		for i in 6:
			await wait(3.0)
			var hunt = r.en.filter(func(e): return e.st == "hunt")
			say("jagend %d, davon auf Gast %d, Kugeln %d Raketen %d" % [hunt.size(), hunt.filter(func(e): return e.tq and e.tq.id != 1).size(), r.bul.size(), r.rkts.size()])
		say("Spieler %s" % [r.co.mates.map(func(q): return "%s down=%s out=%d" % [q.name, q.down, q.out])])
		god_on = false
		r.end(false, "Aufgegeben")
		return
	god_on = false
	r.p.mx = 4000.0; r.p.hp = 4000.0
	var kinds := {}
	for s in 5:
		tp(r.part_p.x + 90, r.part_p.y + 40)
		var h0: float = r.p.hp
		for i in 90:
			for q in r.rkts: kinds["rakete"] = true
			for e in r.en:
				if e.chg > 0: kinds["laser"] = true
				if e.net_fl: kinds["flamme"] = true
			for b in r.bul:
				if b.gh: kinds["kugel"] = true
			await get_tree().process_frame
		say("Leben %d (-%d) stl=%d t=%.1f gesehen %s" % [r.p.hp, h0 - r.p.hp, r.stl, r.t, kinds.keys()])
	var vis = r.en.filter(func(e): return r.dist_p(e) < 500).slice(0, 3).map(func(e): return "%d:%d/%d hp%d" % [e.id, e.x, e.y, e.hp])
	say("nah: %s" % [vis])
	r.p.hp = 5.0
	await until(func(): return r.p.down or r.p.out > 0, 15, "stirbt am Feuer")
	say("gefallen: down=%s out=%d" % [r.p.down, r.p.out])

func sieg() -> void:
	if nr == 0:
		var t1 := Time.get_ticks_msec()
		while not r.carry and Time.get_ticks_msec() - t1 < 9000:
			tp(r.part_p.x + 10, r.part_p.y); await get_tree().process_frame
	else:
		await until(func(): return r.part_gone, 15, "Teil")
	var L = r.lifts[0]
	while r.p.out == 0:
		if r.beam_t <= 0: tp(L.x, L.y)
		await get_tree().process_frame
	await until(func(): return r.emp_t > 0.0, 15, "EMP-Sequenz")
	say("EMP läuft=%s" % (r.emp_t > 0.0))
