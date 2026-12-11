extends Node
func _ready() -> void:
	Data.load_state()
	print("TP lv=", Data.S.lv, " ausr=", Data.S.ausr, " own=", Data.S.own, " parts=", Data.S.parts, " map=", Data.S.map, " stufe=", Data.r_lvl(), " datei noch da=", FileAccess.file_exists("res://testpaket.json"))
	get_tree().quit()
