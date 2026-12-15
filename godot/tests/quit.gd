extends Node
func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.cr = 4242
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5: await get_tree().process_frame
	main.hub._tab("opt", false)
	print("Knopf da: ", main.hub.buttons().any(func(b): return b.has_meta("key") and str(b.get_meta("key")) == "quitBtn"))
	main.hub._opt("quitBtn")
	var j = JSON.parse_string(FileAccess.get_file_as_string(Data.SAVE_PATH))
	print("gespeichert cr=", j.cr, " -> beendet")
