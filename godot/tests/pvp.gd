extends Node
## PvP (1.00069): Lobby-Modus über den Reiter, Runde mit Erntern, Treffer zwischen Spielern,
## Abschuss, Wiederaufstehen, Senderteil fällt beim Tod, Sieg durch Extraktion, danach zurück auf PvE.
## ROLE=host|gast, NR, N (zählt Gastgeber mit). Gast 1 schießt auf den Gastgeber. SHOT=Ordner für Bilder.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var fails := 0
var r
var kill_mode := OS.get_environment("WIN") == "kill"   ## Sieg durch Ausschalten aller Gegner (N=2)

func say(t) -> void:
	print("[%s%d] %s" % [role, nr, t])

func check(ok: bool, t: String) -> void:
	say(("ok    " if ok else "FEHLER ") + t)
	if not ok:
		fails += 1

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float, what: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not c.call():
		if Time.get_ticks_msec() - t0 > s * 1000:
			check(false, "Zeit abgelaufen: " + what)
			return false
		await get_tree().process_frame
	return true

func shot(name: String) -> void:
	if not OS.has_environment("SHOT"):
		return
	await wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT").path_join("%s_%s%d.png" % [name, role, nr]))

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig"
	Data.S.raids = 1
	Data.S.ausr = nr   # unterschiedliche Ausrüstung: im PvP trotzdem gleiche Werte
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	if nr == 1:
		Data.S.own = ["ar", "sn"]
		Data.S.load = ["ar", "sn"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func go_part() -> void:
	for k in 3:
		r.p.x = r.part_p.x + 10.0
		r.p.y = r.part_p.y
		r.el = 0.0
		if await until(func(): return r.carry, 30, "Senderteil aufgenommen"):
			break
	check(r.carry, "Senderteil aufgenommen")

## Fadenkreuz über die ganze Figur führen (Kopf, Beine, Ränder): jeder Punkt auf der Figur muss treffen
func edge_check(h) -> void:
	var a0: float = r.p.ang
	var p0: float = r.p.pitch
	var on := 0
	var hit := 0
	for i in range(-12, 13):
		for j in range(-12, 13):
			r.p.ang = a0 + i * 0.006
			r.p.pitch = p0 + j * 0.012
			var rc: Dictionary = r.rig_c()
			var c: Vector3 = rc.cam
			var d: Vector3 = rc.dir
			# liegt das Fadenkreuz auf der Figur? (etwas kleiner als die Trefferfläche)
			var o := Vector2(c.x - h.x, c.z - h.y)
			var d2 := Vector2(d.x, d.z)
			var tt := -o.dot(d2) / d2.length_squared()
			var cl := o + d2 * tt
			var hy: float = c.y + d.y * tt
			if cl.length() > 11.0 or hy < h.el + 4.0 or hy > h.el + 54.0:
				continue
			on += 1
			var ap: Vector3 = r.aim_t(rc).p
			var ca := cos(r.p.ang)
			var sa := sin(r.p.ang)
			var w: Dictionary = Data.WP.ar
			var L: float = 8 + w.mz
			var x0: float = r.p.x + ca * L - sa * 2.2
			var z0: float = r.p.y + sa * L + ca * 2.2
			var h0: float = 34 - 12 * r.cr + r.jz + r.el
			var dv := Vector3(ap.x - x0, ap.y - h0, ap.z - z0).normalized()
			if r._trace_shot(x0, z0, h0, dv, w.range).e == h:
				hit += 1
	r.p.ang = a0
	r.p.pitch = p0
	check(on > 20 and hit == on, "Fadenkreuz auf der Figur trifft überall: %d von %d Punkten" % [hit, on])

func host_pl():
	return r.co.all_p.get(1)

func run() -> void:
	await wait(0.3)
	main.intro.close()
	if main.cutscene:
		main.cutscene.stop_now()
		main._cutscene_done()
	await wait(0.3)
	if main.story.visible:
		main.close_story()
	main.hub.visible = true
	check(main.hub.TAB_N.koop == "PvE" and main.hub.TABS.has("pvp"), "Reiter heißen PvE und PvP")
	main.hub._tab("pvp", false)
	if role == "host":
		Net.host()
		main.hub._tab("pvp", false)
		check(Net.mode == "pvp", "Gastgeber im Reiter PvP: Modus pvp")
		Net.set_map(5)
		check(Net.map == 5, "PvP: jedes Gebiet wählbar (Sendeanlage), auch ohne Fortschritt")
		await shot("lobby")
		if not await until(func(): return Net.peers.size() == n, 240, "alle beigetreten"): _end(); return
		if not await until(func(): return Net.all_ready(), 240, "alle bereit"): _end(); return
		await wait(0.5)
		check(not main.hub.startbar.disabled and main.hub.startbar.text.begins_with("PVP"), "Startknopf: " + main.hub.startbar.text)
		Net.set_map(0)   # kleinste Karte für den Test
		await wait(0.3)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.4)
		main.hub._tab("koop", false)
		Net.join("127.0.0.1")
		if not await until(func(): return Net.active and Net.mode == "pvp", 90, "verbunden, Modus pvp"): _end(); return
		await wait(0.3)
		check(main.hub.cur_tab == "pvp", "Gast folgt dem Gastgeber in den Reiter PvP")
		await shot("lobby")
		Net.toggle_ready()
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 300, "Runde läuft"): _end(); return
	r = main.raid
	check(r.pvp, "Raid im PvP-Modus")
	check(r.en.size() > 0, "Ernter sind da (%d)" % r.en.size())
	check(r.part_n != null and not r.part_gone, "Senderteil liegt in der Mitte")
	check(r.p.mx == Data.PVP_HP and r.p.hp == Data.PVP_HP, "Leben %d" % r.p.mx)
	check(r.slots[0] == "ar" and r.slots[1] == ("sn" if nr == 1 else "sg"), "Waffen %s" % [r.slots])
	check(r.res + r.ammo["ar"] == Data.PVP_AMMO, "Patronen %d" % (r.res + r.ammo["ar"]))
	check(not r.avail(r.lifts[0]) and r.lock_txt(r.lifts[0]) == "Nur mit dem Senderteil", "Ausgang ohne Senderteil zu")
	if role == "host":
		# Ernter für den Test aus dem Weg räumen (meldet es den Gästen)
		r.rein = 1e9
		for e in r.en.duplicate():
			if e.hp > 0:
				r.hit_e(e, 1e6, Vector3.ZERO, null)
	await wait(1.5)
	var mind := 1e9
	for q in r.co.mates:
		mind = minf(mind, r.dist_p(q))
	check(mind > 600.0, "Startplätze weit auseinander (%.0f)" % mind)
	await shot("start")
	check(Sfx.pvp_mus.playing and Sfx.pvp_mus.stream != null, "PvP-Musik läuft")
	check(not Sfx.music.playing or Sfx.music.volume_db < -30.0, "Menümusik aus")
	if role == "host" and kill_mode:
		if not await until(func(): return r.p.down, 300, "1. Mal ausgeschaltet"): _end(); return
		if not await until(func(): return not r.p.down, 120, "wieder auf"): _end(); return
		check(r.co.lives_left(Net.me) == 1, "noch 1 Leben")
		if not await until(func(): return r.p.out == 2, 300, "2. Mal: ausgeschieden"): _end(); return
		check(true, "nach dem 2. Tod ausgeschieden, schaut zu")
	elif role == "host":
		# warten, bis Gast 1 getroffen, ausgeschaltet und ich wieder aufgestanden bin
		if not await until(func(): return r.p.hp < Data.PVP_HP, 240, "Treffer vom Gast"): _end(); return
		say("Leben nach Treffer: %.0f" % r.p.hp)
		var p0 := Vector2(r.p.x, r.p.y)
		if not await until(func(): return r.p.down, 240, "ausgeschaltet"): _end(); return
		check(r.co.deaths[1] == 1, "Tod gezählt")
		await shot("tot")
		if not await until(func(): return not r.p.down, 240, "wieder aufgestanden"): _end(); return
		check(r.p.hp == r.p.mx and r.ammo["ar"] == Data.WP.ar.mag, "volles Leben und Magazin nach dem Aufstehen")
		check(Vector2(r.p.x, r.p.y).distance_to(p0) > 50.0, "neuer Platz (%.0f entfernt)" % Vector2(r.p.x, r.p.y).distance_to(p0))
		check(r.co.safe_t > 0.0, "kurzer Schutz nach dem Aufstehen")
		# Gast 1 holt das Senderteil, ich schalte ihn aus: das Teil fällt
		if not await until(func(): return r.co.mates.any(func(q): return q.part), 240, "Gast trägt das Senderteil"): _end(); return
		check(not r.avail(r.lifts[0]), "Gastgeber ohne Teil: Ausgang zu")
		await shot("traeger")
		var c = r.co.mates.filter(func(q): return q.part)[0]
		r.co.pvp_hit(c, 999.0)
		if not await until(func(): return not r.part_gone, 60, "Senderteil fällt"): _end(); return
		check(r.co.kills[1] == 1, "mein Abschuss gezählt")
		check(r.co.streak == 1, "Kill-Klang (Serie 1 nach eigenem Tod)")
		check(r.part_p.distance_to(Vector2(c.x, c.y)) < 80.0, "Teil liegt beim Gefallenen")
	elif nr == 1:
		if not await until(func(): return host_pl() != null and host_pl().seen, 120, "Gastgeber zu sehen"): _end(); return
		var h = host_pl()
		await wait(1.0)
		# vor den Gastgeber stellen (Platz mit freier Sicht) und mit dem Sturmgewehr schießen
		var ang := 0.0
		for k in 24:
			ang = TAU * k / 24.0
			var px: float = h.x + cos(ang) * 160.0
			var py: float = h.y + sin(ang) * 160.0
			if not r.in_wall(px, py, 20) and r.los(px, py, 34.0, h.x, h.y, 34.0):
				break
		r.p.x = h.x + cos(ang) * 160.0
		r.p.y = h.y + sin(ang) * 160.0
		r.el = h.el
		r.p.ang = ang + PI
		r.cur = 0
		r._build_gun()
		r.p.pitch = -0.08
		# Kamera nach dem Versetzen erst einschwingen lassen
		await wait(1.5)
		edge_check(h)
		for i in 6:
			r.fire_p(Data.WP.ar)
			await wait(0.1)
		if not await until(func(): return h.hp < Data.PVP_HP - 1.0, 60, "Gastgeber verliert Leben"): _end(); return
		check(true, "Schuss trifft den Gastgeber: %.0f Leben" % h.hp)
		var hp1: float = h.hp
		r._rl_blast(h.x + 30.0, h.y, 30.0, Data.WP.rl.dmg, Data.WP.rl.rk)
		if not await until(func(): return h.hp < hp1 - 20.0 or h.down, 60, "Druckwelle trifft"): _end(); return
		check(true, "Druckwelle trifft den Gastgeber: %.0f Leben" % h.hp)
		r.co.pvp_hit(h, 999.0)
		if not await until(func(): return r.co.kills[Net.me] == 1, 60, "Abschuss gezählt"): _end(); return
		check(r.co.streak == 1, "Serie 1: Kill-Klang")
		await shot("abschuss")
		if kill_mode:
			if not await until(func(): return not h.down and h.seen, 120, "Gastgeber wieder da"): _end(); return
			await wait(Data.PVP_SAFE + 1.5)
			r.co.pvp_hit(h, 999.0)
			if not await until(func(): return r.co.kills[Net.me] == 2, 60, "2. Abschuss"): _end(); return
			check(r.co.streak == 2, "Serie 2: Double-Kill")
	if nr == 1 and not kill_mode:
		var h = host_pl()
		if not await until(func(): return not h.down, 120, "Gastgeber wieder da"): _end(); return
		# Senderteil holen
		await go_part()
		check(r.carry and r.avail(r.lifts[0]), "mit Teil: Ausgang offen")
		if not await until(func(): return r.p.down, 240, "vom Gastgeber ausgeschaltet"): _end(); return
		check(r.co.streak == 0, "eigener Tod setzt die Serie zurück")
		if not await until(func(): return not r.part_gone and not r.carry, 60, "Teil fallen gelassen"): _end(); return
		check(true, "Teil liegt wieder (%.0f, %.0f)" % [r.part_p.x, r.part_p.y])
		if not await until(func(): return not r.p.down, 120, "wieder aufgestanden"): _end(); return
		await go_part()
		var L = r.lifts.filter(func(l): return l.t == "offen")[0]
		r.p.x = L.x + 20.0
		r.p.y = L.y
		r.el = 0.0
		say("am Ausgang %s" % L.n)
	if not await until(func(): return r.over, 400, "Rundenende"): _end(); return
	await wait(0.5)
	var title: String = main.res_t.text
	say("Ergebnis: %s | %s" % [title, main.res_p.text.replace("\n", " / ")])
	if nr == 1:
		check(title == "SIEG!", "Gast 1 gewinnt")
		check(main.res_p.text.contains("ausgeschaltet" if kill_mode else "Senderteil"), "Grund des Siegs")
	else:
		check(title == "NIEDERLAGE", "die anderen verlieren: " + title)
	check(Data.S.raids == 1 and Data.S.log.is_empty() and Data.parts_found() == 0, "Spielstand unverändert")
	await shot("ende")
	main.back_to_hub()
	if not await until(func(): return not Net.in_round, 60, "Runde in der Lobby beendet"): _end(); return
	await wait(2.0)
	check(not Sfx.pvp_mus.playing, "PvP-Musik nach der Runde aus")
	var bd: Dictionary = Net.board
	say("Rangliste: %s" % [Net.board_rows()])
	check(bd.has("Alex") and int(bd.Alex.w) == 1, "Rangliste: Alex 1 Sieg")
	check(bd.has("Gregor") and int(bd.Gregor.d) == (2 if kill_mode else 1), "Rangliste: Gregors Tode")
	main.hub._tab("pvp", false)
	await shot("rangliste")
	if role == "host":
		await wait(1.0)
		main.hub._tab("koop", false)
		check(Net.mode == "pve", "zurück auf PvE")
		await wait(3.0)
	else:
		if not await until(func(): return Net.mode == "pve", 60, "Gast sieht PvE"): _end(); return
		await wait(0.3)
		check(main.hub.cur_tab == "koop", "Gast folgt in den Reiter PvE")
	_end()

func _end() -> void:
	say("ENDE fails=%d" % fails)
	await wait(1.0)
	get_tree().quit(1 if fails else 0)
