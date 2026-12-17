extends Node
## Symbolleiste unten links: Tasche (gefunden/Ziel je Stoff), Munition, Verbände, Schlüssel, solo und bei Gästen.
## Solo: ohne Umgebung (SHOT=Pfad speichert ein Bild). Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit).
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
	r.rein = 1e9
	for e in r.en:
		e.hp = 0
	await wait(1.0)
	# drei Kisten am Boden ansteuern und öffnen lassen (der normale Weg)
	var ok := true
	var opened := 0
	var list: Array = r.crates.filter(func(c): return not c.open and c.h < 1.0)
	list.sort_custom(func(a, b): return r.hyp(a.x - r.p.x, a.y - r.p.y) < r.hyp(b.x - r.p.x, b.y - r.p.y))
	for c in list.slice(0, 3):
		var t0: float = r.t
		while not c.open and r.t - t0 < 6.0:
			r.p.x = c.x; r.p.y = c.y
			await get_tree().process_frame
		if c.open:
			opened += 1
	await wait(0.5)
	# Symbolleiste unten links: Tasche als Bruch gefunden / Ziel (seit 1.00044)
	var info: Array = r.hud.tasche_info()
	say("Kisten geöffnet: %d · Tasche %s · Anzeige: %s" % [opened, r.pouch, info])
	for pa in info:
		if pa[1] != r.pouch[pa[0]]:
			ok = false
		if pa[3] and pa[2] != int(Data.ziel_cost()[pa[0]]):
			ok = false
	# ohne Ziel: keine Bedarfszahl (seit 1.00046)
	var zz: String = Data.S.ziel
	Data.S.ziel = ""
	for pa in r.hud.tasche_info():
		if pa[3]:
			ok = false
	Data.S.ziel = zz
	if opened == 0 or r.value() == 0:
		ok = false
	if not r.hud.kit.visible or r.hud.pills.has("pouch") or r.hud.pills.has("w") or r.hud.pills.has("ziel"):
		ok = false
	# Minikarte: was genau vor der Figur liegt, steht auf der Karte über der Mitte (seit 1.00045)
	for a in [0.0, 1.3, 2.9, -2.0]:
		r.p.ang = a
		var ahead: Vector2 = r.hud.mini_pt(r.p.x + cos(a) * 300.0, r.p.y + sin(a) * 300.0)
		var right: Vector2 = r.hud.mini_pt(r.p.x - sin(a) * 300.0, r.p.y + cos(a) * 300.0)
		var mc: Vector2 = r.hud.mini.size / 2
		if not (ahead.y < mc.y - 20 and absf(ahead.x - mc.x) < 1.0 and right.x > mc.x + 20 and absf(right.y - mc.y) < 1.0):
			say("FEHLER Minikarte bei Blickwinkel %.1f: vorn %s rechts %s Mitte %s" % [a, ahead, right, mc])
			ok = false
	r.p.ang = 2.2
	var shot := OS.get_environment("SHOT")
	if shot != "":
		Sfx.pad_on = true
		r.heals = 2
		r.has_key = true
		# wie in Gregs Beispiel: Waffenmodifikation als Ziel, Lager 27/6/14
		Data.S.ziel = "waffe"
		Data.S.lv["waffe"] = 4
		Data.S.mat = {"s": 27, "e": 6, "k": 14}
		await wait(0.3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
