extends Node
## Sichtprüfung: Auswahlrahmen im Menü (Controller)
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	Data.S = Data.default_state()
	Data.S.ok = 3
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.8).timeout
	main.close_story()
	Sfx.pad_on = true
	for i in 10:
		await get_tree().process_frame
	main.hub.focus_first()
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "f1_fokus.png")
	var fo := get_viewport().gui_get_focus_owner()
	print("Fokus: ", fo, " ", fo.text if fo is Button else "")
	var nx = fo.find_valid_focus_neighbor(SIDE_BOTTOM) if fo else null
	if nx:
		nx.grab_focus()
	for i in 9:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "f2_fokus.png")
	get_tree().quit()
