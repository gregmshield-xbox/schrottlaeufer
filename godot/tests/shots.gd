extends Node
## Bildschirmfotos für die Sichtprüfung.

var main: Node
var out := "user://shots/"

func _ready() -> void:
	out = OS.get_environment("SHOTS") if OS.get_environment("SHOTS") != "" else out
	DirAccess.make_dir_recursive_absolute(out)
	Data.S = Data.default_state()
	Data.S.mat = {"s": 40, "e": 12, "k": 3}
	Data.S.ok = 3
	Data.S.raids = 4
	Data.S.own = ["ar", "sg"]
	Data.S.load = ["ar", "sg"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	run.call_deferred()

func wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("Bild: ", name)

func run() -> void:
	await wait(10)
	await shot("01_gate")
	main.intro.playing = true
	main.intro.t = 1.6
	await wait(3)
	await shot("02_studio")
	main.intro.t = 7.9
	await wait(3)
	await shot("03_zeile")
	main.intro.t = 16.5
	await wait(3)
	await shot("04_logo")
	main.intro.close()
	await wait(50)
	for tb in ["raid", "werk", "waff", "gesch", "log", "opt"]:
		main.hub._tab(tb, false)
		await wait(4)
		await shot("10_hub_" + tb)
	main.open_story(2)
	await wait(4)
	await shot("20_story")
	main.close_story()
	for m in [0, 3, 5]:
		Data.S.map = m
		Data.S.ok = 10
		main.start_raid()
		await wait(20)
		var r = main.raid
		# Blick auf den Generator in der Mitte
		r.p.ang = atan2(r.gen.y - r.p.y, r.gen.x - r.p.x)
		await wait(10)
		await shot("30_raid_%d_a" % m)
		# zum nächsten Ernter laufen und zielen
		if r.en.size():
			var e = r.en[0]
			for k in r.en:
				if k.t == "w":
					e = k
					break
			r.p.x = e.x - 220
			r.p.y = e.y
			r.push_o(r.p, 15)
			r.p.ang = atan2(e.y - r.p.y, e.x - r.p.x)
			r.p.pitch = 0.05
			e.st = "sus"
			e.aw = 0.6
			await wait(6)
			await shot("31_raid_%d_ernter" % m)
		if m == 0:
			r.ads_t = true
			r.cur = 1
			await wait(20)
			await shot("32_raid_ads")
			r.ads_t = false
			r.p.hp = 20
			r.dmg_list.append({"x": r.p.x + 100, "y": r.p.y + 100, "t": 1.5})
			r.dmg_f = 0.3
			var L = r.lifts[0]
			r.p.x = L.x + 10
			r.p.y = L.y
			r.p.ang += 2.5
			await wait(30)
			await shot("33_raid_aufzug")
			var h = r.hu[0]
			h.rev = true
			h.x = r.p.x + 120 * cos(r.p.ang)
			h.y = r.p.y + 120 * sin(r.p.ang)
			await wait(5)
			await shot("34_raid_laeufer")
		r.end(true)
		await wait(10)
		await shot("39_result_%d" % m)
		main.back_to_hub()
		await wait(5)
	get_tree().quit()
