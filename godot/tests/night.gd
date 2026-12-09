extends Node
## Sichtprüfung: Spielfigur, Suchscheinwerfer, Ausgang, Heilen, Hochbeamen, Drohnen an Häusern.

var out := ""
var r

func shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + n + ".png")
		print("Bild ", n)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.ok = 10
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(1.0).timeout
	main.close_story()
	out = OS.get_environment("SHOTS")
	Data.S.map = int(OS.get_environment("MAP")) if OS.get_environment("MAP") != "" else 0
	main.start_raid()
	await frames(5)
	r = main.raid
	r.p.hp = 99999
	r.p.mx = 99999
	for h in r.hu:
		h.hp = 0
	# Drohnen an Häusern: Drohne vor einem Gebäude, Ziel dahinter
	var hb = null
	for w in r.walls:
		if w.hgt > 150 and w.w > 80 and w.h > 80 and not w.mast:
			hb = w
			break
	if hb and OS.get_environment("NODRONE") == "":
		var dr = r.mk(Vector2(hb.x + hb.w / 2, hb.y - 60), "d")
		dr.h = 60; dr.th = 60
		dr.tx = hb.x + hb.w / 2; dr.ty = hb.y + hb.h + 120
		r.en.append(dr)
		var t0 := 0.0
		var ok := false
		var maxh := 0.0
		for i in 300:
			dr.st = "patrol"
			dr.aw = 0
			await get_tree().process_frame
			t0 += 1.0 / 30.0
			maxh = maxf(maxh, dr.h)
			if dr.y > hb.y + hb.h + 20:
				ok = true
				break
		print("Drohne über Haus (Höhe %.0f): %s nach %.1f s, max. Flughöhe %.0f, Weg %.0f/%.0f" % [hb.hgt, ok, t0, maxh, dr.y - (hb.y - 60), hb.h + 80])
		r.en.erase(dr)
		if dr.node:
			dr.node.queue_free()
	if OS.get_environment("ONLYDRONE") != "":
		get_tree().quit()
		return
	r.en.clear()
	if OS.get_environment("LIFTONLY") == "":
		await _figur()
	await _ausgang()

func _figur() -> void:
	# Spielfigur von hinten mit Drohne und Suchscheinwerfer
	var pos := Vector2(r.p.x, r.p.y)
	r.p.ang = 0.0
	r.p.pitch = 0.05
	var d2 = r.mk(pos + Vector2(260, 30), "d")
	d2.h = 120; d2.th = 120
	r.en.append(d2)
	for i in 30:
		d2.x = pos.x + 260; d2.y = pos.y + 30; d2.tx = d2.x + 5; d2.ty = d2.y; d2.st = "patrol"; d2.aw = 0
		await get_tree().process_frame
	await shot("n1_hinten")
	# Figur von vorn (Kamera frei)
	r.set_process(false)
	var gp: float = r.gh(r.p.x, r.p.y)
	r.cam.look_at_from_position(Vector3(r.p.x + 75, gp + 52, r.p.y - 20), Vector3(r.p.x, gp + 32, r.p.y), Vector3.UP)
	r.cam.fov = 40
	await frames(2)
	await shot("n2_vorn")
	r.cam.look_at_from_position(Vector3(r.p.x - 60, gp + 55, r.p.y + 40), Vector3(r.p.x, gp + 34, r.p.y), Vector3.UP)
	await frames(2)
	await shot("n2_hinten_nah")
	r.set_process(true)
	r.en.clear()
	if d2.node:
		d2.node.queue_free()
	# Heilen
	r.p.hp = 30000
	r.heal()
	await frames(14)
	await shot("n4_heilen")
	await frames(40)

func _ausgang() -> void:
	# Ausgang ansehen
	var L = r.lifts[0]
	for l in r.lifts:
		if l.t == "offen":
			L = l
	r.p.x = L.x - 260; r.p.y = L.y
	r.p.ang = 0.0
	r.p.pitch = 0.18
	await frames(10)
	await shot("n3_aufzug")
	var lk = null
	for l in r.lifts:
		if l.t == "luke":
			lk = l
	if lk:
		r.p.x = lk.x - 170; r.p.y = lk.y
		await frames(10)
		await shot("n3_luke")
	# Hochbeamen
	r.p.x = L.x; r.p.y = L.y
	r.p.ang = 0.0
	r.p.pitch = 0.1
	await frames(3)
	r.start_beam(L)
	await frames(27)
	await shot("n5_beam_mitte")
	await frames(20)
	await shot("n5_beam_spaet")
	await frames(20)
	print("Ende nach Beam: ", r.over)
	get_tree().quit()
