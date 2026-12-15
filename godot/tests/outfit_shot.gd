extends Node
## Bild: zwei Spieler im Raid in verschiedenen Outfits (nachgestellter Mitspieler, ein Programm). SHOTS=Ordner
var main
func shot(nm: String) -> void:
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOTS") + nm + ".png")
	print("Foto ", nm)
func _ready() -> void:
	Data.S = Data.default_state(); Data.S.q = "hoch"; Data.S.load = ["ar", null]; Data.S.pname = "Gregor"
	Data.S.rank = 3; Data.S.medals = [{"late": true}, {"late": true}, {"late": true}]; Data.S.outfit = "stahl"
	main = load("res://scenes/main.tscn").instantiate(); add_child(main); run.call_deferred()
func run() -> void:
	main.intro.visible = false
	Net.host()
	Net.peers[1].of = Data.outfit_id()
	Net.peers[2] = {"name": "Alex", "slot": 1, "lvl": 2, "cur": 0, "of": OS.get_environment("MATE") if OS.get_environment("MATE") != "" else "rost", "md": 1}
	main.start_raid({"map": 0, "seed": 4242, "rank": 0, "ids": [1, 2]})
	var r = main.raid
	r.co._wait_t = 0.0
	for i in 3: await get_tree().process_frame
	var a = r.co.mates[0]
	var sa: float = r.p.ang
	a.seen = true; a.hp = 80.0; a.cur_id = "ar"
	a.x = r.p.x + cos(sa) * 80 + cos(sa + PI / 2) * 30; a.y = r.p.y + sin(sa) * 80 + sin(sa + PI / 2) * 30
	a.ang = sa + PI - 0.6
	a.tang = a.ang
	a.tx = a.x; a.ty = a.y; a.fx0 = a.x; a.fy0 = a.y
	r.p.pitch = -0.08
	for i in 40: await get_tree().process_frame
	await shot("koop_zwei_spieler")
	a.down = true; a.run.die()
	for i in 30: await get_tree().process_frame
	await shot("koop_am_boden")
	a.down = false; a.run.revive()
	for i in 30: await get_tree().process_frame
	await shot("koop_aufgerichtet")
	get_tree().quit()
