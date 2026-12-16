extends Node
## Schwierigkeit: Kartengröße, Anzahl, Aufbauzeit; Koop: gleiche Karte bei jeder Grafikstufe.
## Umgebung: MAPS=0,3,5  QS=niedrig,ultra
func _ready() -> void:
	Data.S = Data.default_state()
	Net.peers = {1: {"name": "A", "slot": 0, "lvl": 1, "cur": 0}}
	Net.is_host = true
	var ml := [0, 1, 2, 3, 4, 5]
	if OS.get_environment("MAPS") != "":
		ml = Array(OS.get_environment("MAPS").split(",")).map(func(v): return int(v))
	var qs := ["niedrig", "ultra"]
	if OS.get_environment("QS") != "":
		qs = Array(OS.get_environment("QS").split(","))
	var bad := 0
	for m in ml:
		for st in 3:
			var f := []
			for q in qs:
				Data.S.q = q
				randomize()
				var t0 := Time.get_ticks_msec()
				var r = load("res://scripts/raid.gd").new()
				r.cfg = {"map": m, "seed": 500 + m, "rank": 0, "stufe": st, "ids": [1]}
				add_child(r)
				var ms := Time.get_ticks_msec() - t0
				f.append(r.co.fingerprint())
				if f[-1] != f[0]:
					bad += 1
				var nd := 0; var nw := 0; var nt := 0
				for e in r.en:
					if e.t == "d": nd += 1
					elif e.t == "w": nw += 1
					elif e.t == "t": nt += 1
				print("KARTE %d %s %s: W %d (%d m), Häuser %d, Kisten %d, Drohnen %d, Wächter %d, Türme %d, Läufer %d, Büsche %d, Drohne-LP %d, Beute x%.2f, Aufbau %d ms" % [m, Data.STUFEN[st].n, q, int(r.W), int(r.W / 27.6), r.houses.size(), r.crates.size(), nd, nw, nt, r.hu.size(), r.bushes.size(), int(r.en[r.en.size() - 1].mx), r.M.loot, ms])
				r.queue_free()
				await get_tree().process_frame
				await get_tree().process_frame
		print("")
	print("STUFEN Abweichungen: ", bad)
	get_tree().quit()
