extends Node
## Tasche im HUD zeigt Schrott, Elektronik und Glutkern einzeln, solo und bei Gästen.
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
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		Net.join("127.0.0.1")
		if not await until(func(): return Net.active, 90, "verbunden"): return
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
	var txt: String = r.hud.pills.pouch.get_parsed_text()
	say("Kisten geöffnet: %d · Tasche %s · Anzeige: %s" % [opened, r.pouch, txt])
	for k in Data.MAT:
		if txt.find("%s %d" % [Data.MN[k], r.pouch[k]]) < 0:
			ok = false
	if txt.find("%d Wert" % r.value()) < 0:
		ok = false
	if opened == 0 or r.value() == 0:
		ok = false
	# Waffe steht in der Stufe-Zeile, das Ziel in der Tasche-Zeile (seit 1.00043)
	var heal: String = r.hud.pills.heal.get_parsed_text()
	say("Stufe-Zeile: %s" % heal)
	if heal.find("Stufe") < 0 or heal.find(r.cur_w().n.split(" ")[0]) < 0:
		ok = false
	if Data.S.lv[Data.S.ziel] < Data.MAX and txt.find("Ziel") < 0:
		ok = false
	if r.hud.pills.has("w") or r.hud.pills.has("ziel"):
		ok = false
	var shot := OS.get_environment("SHOT")
	if shot != "":
		Sfx.pad_on = true
		await wait(0.3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(6.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
