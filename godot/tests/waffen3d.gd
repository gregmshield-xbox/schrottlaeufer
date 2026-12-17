extends Node
## Echte Waffenmodelle (1.00068): Spieler, andere Läufer und Mitspieler tragen die 3D-Modelle.
## Solo: ohne Umgebung (Bilder mit SHOTS=Ordner). Koop: ROLE=host|gast, NR, N (zählt Gastgeber mit).
## Der Gast wechselt auf die Schrotflinte, der Gastgeber muss das Modell bei sich sehen.
var main
var role := OS.get_environment("ROLE")
var nr := int(OS.get_environment("NR"))
var n := int(OS.get_environment("N"))
var shots := OS.get_environment("SHOTS")
var r
var ok := true

func say(t) -> void:
	print("[%s%d] %s" % [role if role != "" else "solo", nr, t])

func check(c: bool, t: String) -> void:
	say(("ok   " if c else "FEHLER ") + t)
	ok = ok and c

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(c: Callable, s: float, what: String) -> bool:
	var f := 0
	while not c.call():
		f += 1
		if f > s * 30:   # nach Bildern zählen, die Cloud ist langsam
			say("FEHLER Zeit abgelaufen: " + what)
			ok = false
			return false
		await get_tree().process_frame
	return true

## Hat der Knoten ein echtes Waffenmodell (Knoten „body“ aus der glb-Datei)?
func modell(nd: Node) -> bool:
	if nd == null:
		return false
	for c in nd.find_children("body", "MeshInstance3D", true, false):
		if c.is_visible_in_tree():
			return true
	return false

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "niedrig" if role != "" else "hoch"
	Data.S.raids = 1
	Data.S.ausr = 3
	Data.S.own = ["ar", "rl", "sg", "sn"]
	Data.S.load = ["ar", "sn"]
	Data.S.pname = ["Gregor", "Alex", "Sam", "Kim"][nr]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func _process(_d: float) -> void:
	if is_instance_valid(r) and r.p.act() and r.p.hp > 0:
		r.p.hp = maxf(r.p.hp, 5000.0)

## Bild von schräg vorn (eigene Kamera neben der Spielfigur), danach wieder die Spielkamera
func shot(nm: String) -> void:
	if shots == "":
		return
	for i in 12:
		await get_tree().process_frame
	var old := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 40
	r.world.add_child(cam)
	for k in 2:
		var pos: Vector3 = r.pm.global_position
		var fw := Vector3(cos(r.p.ang), 0, sin(r.p.ang))
		var sd := Vector3(-fw.z, 0, fw.x)
		cam.global_position = pos + fw * (70.0 if k == 0 else 25.0) + sd * (45.0 if k == 0 else 70.0) + Vector3.UP * 52.0
		cam.look_at(pos + Vector3.UP * 44.0 + fw * 10.0, Vector3.UP)
		cam.current = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [shots, nm, k])
	cam.queue_free()
	if old:
		old.current = true
	say("Bild " + nm)

func run() -> void:
	await wait(0.3)
	main.intro.visible = false
	main.hub.visible = true
	if role == "":
		main.start_raid()
		await until(func(): return main.raid != null, 60, "Raid")
	elif role == "host":
		Net.host()
		if not await until(func(): return Net.peers.size() == n, 60, "alle beigetreten"): return
		if not await until(func(): return Net.all_ready(), 60, "alle bereit"): return
		await wait(0.5)
		main.start_raid()
	else:
		await wait(1.0 + nr * 0.3)
		Net.join("127.0.0.1")
		if not await until(func(): return Net.active, 90, "verbunden"): return
		Net.toggle_ready()
	if role != "":
		if not await until(func(): return main.raid != null and main.raid.co != null and not main.raid.co.wait, 300, "Raid läuft"): return
	r = main.raid
	r.rein = 1e9
	await wait(1.0)
	check(r.figur_foto, "Foto-Look an")
	check(modell(r.gun_node), "eigene Waffe ist ein 3D-Modell (%s)" % r.cur_w().id)
	check(r.mf.position.distance_to(r.gun_muzzle("ar")) < 0.01, "Mündungsfeuer an der Mündung")
	if role == "":
		# alle vier Waffen durchschalten, jeweils Bild von der Seite
		var ids := OS.get_environment("WAFFEN").split(",") if OS.get_environment("WAFFEN") != "" else PackedStringArray(["ar", "sg", "sn", "rl"])
		for id in ids:
			r.slots[1] = id
			if not r.ammo.has(id):
				r.ammo[id] = Data.WP[id].mag
			r.cur = 1
			r._build_gun()
			await get_tree().process_frame
			check(modell(r.gun_node), "%s: 3D-Modell in der Hand, Griffe %s" % [id, r.prun.wid])
			check(r.prun.wid == id, "%s: Griffpunkte passen" % id)
			await shot("waffe_" + id)
		# schießen geht weiter
		r.slots[1] = "sg"; r.cur = 0; r._build_gun()
		var a0: int = r.ammo["ar"]
		r.mouse_down = true
		await until(func(): return r.ammo["ar"] < a0, 10, "Schuss")
		r.mouse_down = false
		check(r.ammo["ar"] < a0, "Sturmgewehr schießt (%d -> %d)" % [a0, r.ammo["ar"]])
		var hs: Array = r.hu.filter(func(e): return e.run != null)
		if hs.size() > 0:
			check(modell(hs[0].run.hand_pt), "andere Läufer tragen ein 3D-Modell")
		else:
			say("keine anderen Läufer auf der Karte")
	else:
		if not await until(func(): return r.co.mates.size() == n - 1, 60, "Mitspieler da"): return
		var q = r.co.mates[0]
		if not await until(func(): return modell(q.gun), 60, "Waffe des Mitspielers"): return
		check(modell(q.gun), "Mitspieler trägt 3D-Modell (%s)" % q.cur_id)
		if role == "gast":
			r.slots = ["ar", "sg"]
			r.cur = 1
			r._build_gun()
			check(modell(r.gun_node) and r.cur_w().id == "sg", "Gast hält jetzt die Schrotflinte")
		else:
			if await until(func(): return q.gun_id == "sg", 60, "Gast wechselt auf Schrotflinte"):
				await wait(0.5)
				check(modell(q.gun) and q.run.wid == "sg", "Gastgeber sieht die Schrotflinte des Gastes")
				check(q.mf.position.distance_to(r.gun_muzzle("sg")) < 0.01, "Mündungsfeuer des Gastes an der Mündung")
	say("ERGEBNIS %s" % ("OK" if ok else "FEHLER"))
	await wait(4.0 if role == "host" else 6.0)
	say("FERTIG")
	get_tree().quit()
