extends Node
## Test: Schadensmodell, Drohnen-Absturz, Wracks, Schadenszahlen.

var out := ""

func shot(n: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + n + ".png")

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
	Data.S.map = 0
	main.start_raid()
	for i in 5:
		await get_tree().process_frame
	var r = main.raid
	r.p.hp = 99999
	r.en.clear()
	for h in r.hu:
		h.hp = 0
	var pos := Vector2(r.p.x, r.p.y)
	r.p.ang = 0.0
	r.p.pitch = 0.05
	var wk = r.mk(pos + Vector2(230, 75), "w")
	var dr = r.mk(pos + Vector2(170, -10), "d")
	r.en.append(wk)
	r.en.append(dr)
	for i in 6:
		wk.x = pos.x + 190; wk.y = pos.y + 75; wk.st = "patrol"; wk.tx = wk.x; wk.ty = wk.y
		dr.x = pos.x + 170; dr.y = pos.y - 10; dr.st = "patrol"; dr.tx = dr.x; dr.ty = dr.y
		await get_tree().process_frame
	print("Platten Läufer: ", wk.plates.size(), " Drohne: ", dr.plates.size(), " Meshes: ", wk.ov.size())
	# Läufer schrittweise beschädigen
	for f in [0.7, 0.45, 0.2]:
		wk.hp = wk.mx * f
		r.enemy_hit(wk, Vector3(-1, 0, 0))
		r.dmg_num(wk.x, wk.y, wk.h, 18, "#ffffff")
		print("Leben %.0f%% -> Stufe %d, Platten ab %d, Rauch %s, Feuer %s, Hinken %.2f" % [f * 100, wk.dlv, wk.p_off, wk.smoke != null, wk.fire != null, wk.limp])
	dr.hp = dr.mx * 0.4
	r.enemy_hit(dr, Vector3(-1, 0, 0))
	for i in 40:
		wk.x = pos.x + 190; wk.y = pos.y + 75; wk.tx = wk.x; wk.ty = wk.y
		dr.x = pos.x + 170; dr.y = pos.y - 10; dr.tx = dr.x; dr.ty = dr.y
		await get_tree().process_frame
	await shot("dmg1_beschaedigt")
	for i in 4:
		r.dmg_num(wk.x, wk.y, wk.h + i * 8, 14 + i * 3, "#ffffff" if i < 3 else "#f5c51a")
	r.enemy_hit(wk, Vector3(-1, 0, 0))
	await get_tree().process_frame
	await shot("dmg0_treffer")
	# Drohne abschießen
	dr.hp = 0
	r.enemy_die(dr, Vector3(-1, 0, 0.2))
	print("Trümmer nach Drohne: ", r.debs.size())
	for i in 9:
		await get_tree().process_frame
	await shot("dmg2_drohne_faellt")
	for i in 60:
		await get_tree().process_frame
	var dd = null
	for d in r.debs:
		if d.boom == false and d.sm.size() > 0:
			dd = d
	print("Drohnen-Wrack liegt: ", dd != null and dd.rest)
	# Läufer zerstören
	wk.hp = 0
	r.enemy_die(wk, Vector3(-1, 0, 0))
	for i in 45:
		await get_tree().process_frame
	await shot("dmg3_wracks")
	# echter Abschuss mit Kugeln
	var d2 = r.mk(pos + Vector2(140, 0), "d")
	r.en.append(d2)
	var n := 0
	while d2.hp > 0 and n < 60:
		d2.x = pos.x + 140; d2.y = pos.y
		r.shoot3(pos.x, pos.y, d2.h, d2.x, d2.y, d2.h, 1400, 12, true)
		n += 1
		for i in 3:
			await get_tree().process_frame
	print("Drohne per Kugel: Schüsse ", n, " tot ", d2.hp <= 0, " Kills ", r.kills, " Zahlen ", r.dnum.size(), " Trümmer ", r.debs.size())
	print("Gegner übrig: ", r.en.size(), " Trümmer: ", r.debs.size())
	get_tree().quit()
