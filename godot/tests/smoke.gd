extends Node
## Automatischer Rauchtest: Menü durchklicken, Raids spielen, Ende prüfen.

var main: Node
var step := 0
var frames := 0
var log_lines := []

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.mat = {"s": 400, "e": 300, "k": 200}
	Data.S.cr = 500
	Data.S.ok = 10
	Data.S.raids = 10
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func run() -> void:
	await wait(3)
	main.intro.close()
	await wait(50)
	var hub = main.hub
	for t in hub.TABS:
		hub._tab(t, true)
		await wait(2)
	for u in ["waffe", "panzer", "tempo", "drohne"]:
		hub._build_upg(u)
	for w in ["smg", "sg", "sn"]:
		hub._make_wp(w)
	hub._slot(1, "sn")
	hub._trade("s", "k")
	hub._build_ausr()
	for o in ["qBtn", "aaBtn", "afBtn", "tsBtn", "rbBtn", "voxBtn", "musBtn"]:
		hub._opt(o)
	main.open_story(3)
	await wait(2)
	main.close_story()
	print("Hub ok: ", Data.S.lv, " own ", Data.S.own, " load ", Data.S.load)
	for m in range(6):
		Data.S.map = m
		await play_raid(m)
	print("Log-Einträge: ", Data.S.log.size())
	hub._tab("log", false)
	await wait(3)
	print("SMOKE FERTIG")
	get_tree().quit()

func play_raid(m: int) -> void:
	main.start_raid()
	await wait(5)
	var r = main.raid
	print("Raid ", m, " ", r.M.n, ": Wände ", r.walls.size(), " Kisten ", r.crates.size(), " Ernter ", r.en.size(), " Läufer ", r.hu.size())
	Input.action_press("fwd")
	r.mouse_down = true
	for i in 240:
		if i % 60 == 0:
			r.swap_w()
		if i == 30:
			r.heal()
			r.crouch()
		if i == 90:
			r.crouch()
			r.reload()
		# auf den nächsten Ernter zielen
		if r.en.size():
			var e = r.en[0]
			r.p.ang = atan2(e.y - r.p.y, e.x - r.p.x)
		await get_tree().process_frame
	Input.action_release("fwd")
	r.mouse_down = false
	# Teleport zu Ernter, damit KI und Treffer laufen
	if r.en.size():
		r.p.x = r.en[0].x + 150
		r.p.y = r.en[0].y
		r.push_o(r.p, 15)
	r.p.hp = 9999
	for i in 200:
		await get_tree().process_frame
	print("  nach Kampf: Kills ", r.kills, " Kugeln ", r.bul.size(), " Status ", r.stl, " HP ", int(r.p.hp), " fx ", r.fxl.size())
	# Generator und Ausgang
	r.p.x = r.gen.x + 20; r.p.y = r.gen.y
	for i in 200:
		await get_tree().process_frame
	print("  Strom: ", r.strom().on)
	if m % 2 == 0:
		var L = r.lifts[0]
		r.p.x = L.x; r.p.y = L.y
		r.p.hp = 9999
		for i in 900:
			if r.over:
				break
			r.p.x = L.x; r.p.y = L.y
			await get_tree().process_frame
		print("  Ende: over=", r.over, " exit=", r.exit_l)
	else:
		r.p.hp = 0.5
		r.shoot3(r.p.x + 30, r.p.y, 30, r.p.x, r.p.y, 30, 400, 10, false)
		for i in 30:
			await get_tree().process_frame
		if not r.over:
			r.end(false, "Ausgeschaltet")
		print("  Ende: over=", r.over)
	await wait(5)
	print("  Ergebnis: ", main.res_t.text, " | ", main.res_p.text.replace("\n", " / "))
	main.back_to_hub()
	await wait(5)
