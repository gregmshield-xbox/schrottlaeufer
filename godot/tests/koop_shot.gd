extends Node
## Bildschirmfotos der Koop-Anzeigen mit nachgestelltem Mitspieler (ein Programm)
const D := "/home/claude/work/shots/"
var main
func shot(nm: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(D + nm + ".png")
	print("Foto ", nm)
func _ready() -> void:
	Data.S = Data.default_state(); Data.S.q = "niedrig"; Data.S.load = ["ar", null]; Data.S.pname = "Gregor"
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); run.call_deferred()
func run() -> void:
	main.intro.visible = false
	Net.host()
	Net.peers[2] = {"name": "Alex", "slot": 1, "lvl": 2, "cur": 0}
	Net.peers[3] = {"name": "Sam", "slot": 2, "lvl": 1, "cur": 0}
	main.start_raid({"map": 0, "seed": 4242, "rank": 0, "ids": [1, 2, 3]})
	var r = main.raid
	r.co._wait_t = 0.0
	for i in 3: await get_tree().process_frame
	var a = r.co.mates[0]; var b = r.co.mates[1]
	var sa: float = r.p.ang
	for q in [a, b]: q.seen = true; q.hp = 80.0; q.cur_id = "ar"
	a.x = r.p.x + cos(sa) * 45; a.y = r.p.y + sin(sa) * 45; b.x = r.p.x + cos(sa + .5) * 160; b.y = r.p.y + sin(sa + .5) * 160
	for q in [a, b]: q.tx = q.x; q.ty = q.y; q.fx0 = q.x; q.fy0 = q.y
	await get_tree().process_frame
	a.down = true; a.run.die(); r.p.pitch = -0.25
	for i in 22: await get_tree().process_frame
	await shot("5_aufrichten")
	a.down = false; a.run.revive()
	r.p.hp = 0.0; r.end(false, "Ausgeschaltet")
	for i in 18: await get_tree().process_frame
	await shot("7_am_boden")
	r.end(false, "Aufgegeben")
	for i in 8: await get_tree().process_frame
	await shot("6_zuschauen")
	get_tree().quit()
