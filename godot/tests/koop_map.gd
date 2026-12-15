extends Node
## Koop: gleicher Startwert = gleiche Karte, egal welche Grafikstufe?
func _ready() -> void:
	Data.S = Data.default_state()
	Net.peers = {1: {"name": "A", "slot": 0, "lvl": 1, "cur": 0}}
	Net.is_host = true
	var bad := 0
	for m in 6:
		var f := []
		for q in ["niedrig", "mittel", "hoch", "ultra", "hoch"]:
			Data.S.q = q
			randomize()
			var r = load("res://scripts/raid.gd").new()
			r.cfg = {"map": m, "seed": 1000 + m, "rank": 0, "ids": [1]}
			add_child(r)
			f.append(r.co.fingerprint())
			if f[-1] != f[0]:
				bad += 1
			r.queue_free()
			await get_tree().process_frame
			await get_tree().process_frame
		print("KARTE ", m, " ", f)
	print("KOOP_MAP Abweichungen: ", bad)
	get_tree().quit()
