extends Node
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.parts = [1, 1, 1, 1, 1, 0]
	Data.S.ausr = 5
	Data.S.cr = 9999
	Data.S.fs = true
	Data.S.snd = false
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5: await get_tree().process_frame
	main.hub._tab("opt", false)
	main.hub._opt("wipeBtn")
	print("nach 1. Klick: parts=", Data.S.parts, " frage=", main.hub._wipe_ask)
	main.hub._opt("wipeBtn")
	print("nach 2. Klick: parts=", Data.S.parts, " ausr=", Data.S.ausr, " cr=", Data.S.cr, " fs=", Data.S.fs, " snd=", Data.S.snd)
	var j = JSON.parse_string(FileAccess.get_file_as_string(Data.SAVE_PATH))
	print("gespeichert: cr=", j.cr, " ausr=", j.ausr)
	get_tree().quit()
