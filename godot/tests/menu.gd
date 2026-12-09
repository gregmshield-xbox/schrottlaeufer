extends Node
## Sichtprüfung Startbildschirm und Menüs.
var main: Node
var out := ""

func _ready() -> void:
	out = OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.mat = {"s": 40, "e": 12, "k": 3}
	Data.S.ok = 3
	Data.S.raids = 4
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
	await wait(20)
	await shot("m01_start")
	main.intro.playing = true
	main.intro.t = 9.0
	await wait(40)
	await shot("m02_zeile")
	main.intro.t = 16.8
	await wait(45)
	await shot("m03_titel")
	main.intro.close()
	await wait(40)
	for tb in ["raid", "werk", "waff"]:
		main.hub._tab(tb, false)
		await wait(6)
		await shot("m10_" + tb)
	get_tree().quit()
