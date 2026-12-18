extends Node
## Schritte und Sprung aus Gregs Aufnahmen (seit 1.00080), solo und im Koop.
## Solo: ohne Umgebung. Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit).
## Jeder geht, rennt, steht still und springt; im Koop hört jeder auch die anderen (3D).
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var r
var seen := {}   # Player -> [stream, pos]
var cnt := {"step2": 0, "jump2": 0, "step3": 0, "jump3": 0}

func say(t) -> void:
	print("[%s%d] %s" % [role if role != "" else "solo", nr, t])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func gwait(s: float) -> void:
	var t0: float = r.t
	while r.t - t0 < s:
		await get_tree().process_frame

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
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _kind(s) -> String:
	if s == null:
		return ""
	if s == Sfx.streams.get("jump"):
		return "jump"
	for i in Sfx.STEPS:
		if s == Sfx.streams.get("step_%d" % i):
			return "step"
	return ""

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)
	var all: Array = []
	for p in Sfx.pool:
		all.append([p, "2"])
	for p in Sfx.pool3d:
		if is_instance_valid(p):
			all.append([p, "3"])
	for e in all:
		var p = e[0]
		if not p.playing:
			continue
		var k := _kind(p.stream)
		var pos: float = p.get_playback_position()
		var old = seen.get(p)
		if k == "jump" and (old == null or old[0] != p.stream or pos + 0.001 < old[1]):
			cnt[k + e[1]] += 1
		seen[p] = [p.stream, pos]
	cnt.step2 = Sfx.n_step
	cnt.step3 = Sfx.n_step_at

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
	await gwait(2.0)
	var ok := true
	for k in ["jump"] + range(Sfx.STEPS).map(func(i): return "step_%d" % i):
		if not Sfx.streams.has(k):
			say("FEHLER Klang fehlt: " + k)
			ok = false
	Sfx.n_step = 0
	Sfx.n_step_at = 0
	cnt = {"step2": 0, "jump2": 0, "step3": 0, "jump3": 0}
	# Gehen
	Input.action_press("fwd")
	for i in 4:
		await gwait(1.0)
		if OS.get_environment("DBG") != "":
			say("dbg falling=%s paused=%s jz=%.1f vault=%.2f step_t=%.2f mov=%s pos=%.0f,%.0f" % [r.falling, r.paused, r.jz, r.vault_t, r.step_t, r.p.mov, r.p.x, r.p.y])
	var walk: int = cnt.step2
	# Rennen
	Input.action_press("sprint")
	await gwait(3.0)
	var run_n: int = cnt.step2 - walk
	Input.action_release("sprint")
	Input.action_release("fwd")
	await gwait(0.5)
	# Stillstand: keine Schritte
	var s0: int = cnt.step2
	await gwait(2.0)
	var still: int = cnt.step2 - s0
	# Springen
	r.sta = 100
	var j0: int = cnt.jump2
	var l0: int = cnt.step2
	Input.action_press("jump")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("jump")
	await gwait(1.5)
	var jumped: int = cnt.jump2 - j0
	var landed: int = cnt.step2 - l0
	say("Gehen 4 s: %d Schritte · Rennen 3 s: %d · Stehen 2 s: %d · Sprung: %d · Landung: %d" % [walk, run_n, still, jumped, landed])
	ok = ok and walk >= 6 and walk <= 12 and run_n >= 7 and run_n <= 13 and still == 0 and jumped == 1 and landed >= 1
	if role != "":
		# die anderen gehen und springen zur selben Zeit: hier als 3D-Klang zu hören
		await gwait(1.0)
		say("Mitspieler gehört: %d Schritte, %d Sprünge" % [cnt.step3, cnt.jump3])
		ok = ok and cnt.step3 >= 8 and cnt.jump3 >= 1
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(4.0 if role == "host" else 1.0)
	say("FERTIG")
	get_tree().quit()
