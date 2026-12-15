extends Node
## Prüft die flüssigere Bewegung: an kleinen Hindernissen vorbeigleiten,
## niedriges Zeug übersteigen, im Sprung über Kniehohes hüpfen, nie in etwas hineingeraten.
func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.3).timeout
	var fehler := 0
	for m in [0, 2, 4]:
		Data.S.map = m
		main.start_raid()
		for i in 10: await get_tree().process_frame
		var r = main.raid
		r.paused = true
		r.en.clear()
		var pw: Array = r.walls.filter(func(w): return w.prop and w.y0 == 0.0)
		var rund := 0
		var vorbei := 0
		var drin := 0
		var ueber := 0
		var hop_n := 0
		var hop_ok := 0
		for w in pw:
			var cx: float = w.x + w.w / 2
			var cz: float = w.y + w.h / 2
			var start := Vector2(cx - w.w / 2 - 30, cz + 0.5)
			if not r._pl_free(start.x, start.y):
				continue
			r.el = 0.0
			r.jz = 0.0
			r.vault_t = 0.0
			var tall: bool = w.hgt > r.STEP_OVER
			if tall and r._pl_round(w):
				# frontal anlaufen: man soll vorbeigleiten
				rund += 1
				r.p.x = start.x; r.p.y = start.y
				var inside := false
				for i in 80:
					r.p.hp = 9999
					r._move_player(4.0, 0.0)
					if hyp(r.p.x - cx, r.p.y - cz) < maxf(w.w, w.h) * 0.5 + r.PR - 1.0:
						inside = true
				if inside:
					drin += 1
					if drin < 3: print("   drin: w=%.0f hgt=%.0f mitte=%.0f,%.0f spieler=%.1f,%.1f" % [w.w, w.hgt, cx, cz, r.p.x, r.p.y])
				if r.p.x > w.x + w.w: vorbei += 1
				elif rund - vorbei < 3:
					print("   haengt: w=%.0f h=%.0f hgt=%.0f mitte=%.0f,%.0f spieler=%.1f,%.1f frei=%s" % [w.w, w.h, w.hgt, cx, cz, r.p.x, r.p.y, r._pl_free(r.p.x + 4, r.p.y)])
			elif not tall:
				r.p.x = start.x; r.p.y = start.y
				for i in 40: r._move_player(4.0, 0.0)
				if r.p.x > w.x + w.w: ueber += 1
			if tall and w.hgt <= r.HOP_MAX:
				# im Sprung dagegen: kurzer Satz drüber
				r.p.x = start.x; r.p.y = start.y
				r.jz = 12.0
				r.vault_t = 0.0
				for i in 20:
					r._move_player(4.0, 0.0)
					if r.vault_t > 0.0: break
				hop_n += 1
				if r.vault_t > 0.0 and r.vault_b.x > w.x + w.w and r._pl_free(r.vault_b.x, r.vault_b.y):
					hop_ok += 1
				r.vault_t = 0.0
				r.jz = 0.0
		print("Karte ", m, ": rund+hoch ", rund, " vorbeigeglitten ", vorbei, " hineingeraten ", drin, " | niedrig überstiegen ", ueber, " | Sprung drüber ", hop_ok, " von ", hop_n)
		if drin > rund * 0.02 or vorbei < rund * 0.8 or hop_ok < hop_n * 0.8:
			fehler += 1
			print("FEHLER Karte ", m)
		var hid := 0
		for b in r.bushes.slice(0, 20):
			r.p.x = b.x - b.r - 40
			r.p.y = b.y + 6.0
			# bis zur Berührung heranlaufen, dann stehen bleiben
			for i in 30:
				var x0: float = r.p.x
				r.p.x += 4.0
				r._push_player(Vector2.RIGHT)
				if r.p.x - x0 < 3.0:
					break
			if r.in_bush(r.p.x, r.p.y): hid += 1
		print("   an Busch gedrückt und versteckt: ", hid, " von ", mini(20, r.bushes.size()))
		r.end(false, "test")
		await get_tree().process_frame
		main.back_to_hub()
		for i in 5: await get_tree().process_frame
	print("BEWEGUNG FERTIG fehler=", fehler)
	get_tree().quit()

func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)
