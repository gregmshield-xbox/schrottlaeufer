extends "res://tests/koop_bot.gd"
## Koop: Outfits und Medaillen. Gastgeber (2 Siege, Grünspan, alle 5 Teile) und Gast (1 Sieg, Rost,
## nur 4 Teile). Prüft: jeder sieht den anderen im richtigen Outfit, auch nach Umfallen und Aufrichten;
## nach dem Sieg bekommt nur der Gastgeber eine Medaille. SHOTS=Ordner für Bilder.
const OF := ["gruen", "rost", "stahl", "asche"]

func _ready() -> void:
	super()
	var w: int = [2, 1, 3, 4][nr]
	Data.S.rank = w
	Data.S.medals = []
	for i in w:
		Data.S.medals.append({"late": true})
	Data.S.outfit = OF[nr]
	Data.S.q = "niedrig"
	Data.S.parts = [1, 1, 1, 1, 1, 0] if nr == 0 else [1, 1, 1, 1, 0, 0]

func _jacket(q) -> String:
	return (q.run.body.get_shader_parameter("jacket") as Color).to_html(false) if q.node else "keine Figur"

func _check(when: String) -> void:
	for q in r.co.mates:
		# ALT=1: Gast mit 1.00038 schickt kein Outfit -> Standard
		var want: String = Data.hexcol(Data.OUTFITS[Data.outfit_idx("std" if OS.get_environment("ALT") != "" else OF[q.slot])].c[0]).to_html(false)
		say("OUTFIT %s: %s Jacke=%s erwartet=%s -> %s" % [when, q.name, _jacket(q), want, "OK" if _jacket(q) == want else "FEHLER"])
	say("OUTFIT %s: ich Jacke=%s" % [when, r.prun.body.get_shader_parameter("jacket").to_html(false)])

func _shot(nm: String) -> void:
	var out := OS.get_environment("SHOTS")
	if out == "" or role != "host":
		return
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + nm + ".png")

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "host":
		Net.host()
		if not await until(func(): return Net.peers.size() == n, 30, "alle da"): return
		await wait(0.5)
		say("LOBBY %s" % [Net.peers.values().map(func(q): return "%s of=%s md=%d" % [q.name, q.get("of", "-"), q.get("md", -1)])])
		main.hub._tab("koop", false)
		await wait(0.5)
		await _shot("koop_lobby")
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		Net.join("127.0.0.1")
		await until(func(): return Net.active, 15, "verbunden")
		Net.toggle_ready()
		await wait(1.0)
		say("LOBBY %s" % [Net.peers.values().map(func(q): return "%s of=%s md=%d" % [q.name, q.get("of", "-"), q.get("md", -1)])])
	if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 100, "Raid läuft"): get_tree().quit(); return
	r = main.raid
	if r.auf: r.auf.skip()   # Senderteil sofort freigeben (seit 1.00073/1.00077 erst nach der Aufgabe)
	await wait(2.0)
	await until(func(): return r.co.mates.all(func(q): return q.node != null), 10, "Figuren da")
	_check("Start")
	# Gast stellt sich vor die Kamera des Gastgebers, mit dem Gesicht zu ihm
	var h = null
	if role != "host":
		h = r.co.all_p[1]
		var a: float = h.ang
		tp(h.x + cos(a) * 95 + cos(a + PI / 2) * 22, h.y + sin(a) * 95 + sin(a + PI / 2) * 22)
		r.p.ang = a + PI - 0.5
	else:
		r.p.pitch = -0.05
	await wait(2.5)
	await _shot("koop_raid")
	# Gast fällt um, der Gastgeber richtet ihn auf
	if role != "host":
		god_off = true
		r.p.hp = 0.0
		r.end(false, "Ausgeschaltet")
		await wait(1.0)
		say("am Boden=%s" % r.p.down)
		await until(func(): return not r.p.down, 60, "aufgerichtet")
		say("aufgerichtet, Leben %d" % r.p.hp)
		god_off = false
	else:
		await until(func(): return r.co.mates[0].down, 15, "Gast am Boden")
		_check("am Boden")
		await _shot("koop_am_boden")
		var q = r.co.mates[0]
		var t2 := Time.get_ticks_msec()
		var k := 0
		while q.down and Time.get_ticks_msec() - t2 < 240000:
			if r.hyp(r.p.x - q.x, r.p.y - q.y) > 40: tp(q.x + 20, q.y)
			k += 1
			if k % 30 == 0: say("aufrichten: Abstand %d el %.0f/%.0f Fortschritt %.1f wer=%s act=%s" % [r.hyp(r.p.x - q.x, r.p.y - q.y), q.el, r.el, r.rev_prog, r.rev_who != null, r.p.act()])
			await get_tree().process_frame
		say("Gast steht wieder=%s" % (not q.down))
	await wait(1.5)
	_check("nach Aufrichten")
	# Sieg: Gastgeber holt das Teil, beide gehen raus
	god_off = false
	if role == "host":
		var f := 0
		while not r.carry and f < 900:
			tp(r.part_p.x + 10, r.part_p.y); await get_tree().process_frame
			f += 1
		say("trage Teil=%s" % r.carry)
	else:
		await until(func(): return r.part_gone, 120, "Teil aufgenommen")
	r.en.clear()
	var L = r.lifts[0]
	while r.p.out == 0:
		if r.beam_t <= 0: tp(L.x, L.y)
		await get_tree().process_frame
	await until(func(): return main.res_o.visible, 600, "Ergebnis")
	say("ERGEBNIS %s | %s" % [main.res_t.text, main.res_p.text.replace("\n", " / ")])
	say("MEDAILLEN Rang %d Siege %d letzte=%s Teile %s" % [Data.rank(), Data.wins(), Data.S.medals[-1], Data.S.parts])
	var neu := Data.S.has("medal_neu")
	main.back_to_hub()
	await wait(3.0)
	var show: bool = main.hub.get_children().filter(func(c): return c.get("medal") != null).size() > 0
	say("VERLEIHUNG erwartet=%s gezeigt=%s -> %s" % [neu, show, "OK" if neu == show else "FEHLER"])
	if show and OS.get_environment("SHOTS") != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + "verleihung_%s.png" % role)
	get_tree().quit()

var god_off := false
func _process(d: float) -> void:
	if not god_off:
		super(d)
