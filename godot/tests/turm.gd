extends Node
## Prüft Turm und mehrstöckige Häuser: hochlaufen über Treppen, oben stehen, Absturz kostet 80 %.
var r

func _walk(to: Vector2) -> void:
	for i in 150:
		var d := to - Vector2(r.p.x, r.p.y)
		if d.length() < 3.0:
			break
		var m := d.normalized() * minf(3.0, d.length())
		r.p.x += m.x
		r.p.y += m.y
		await get_tree().process_frame

## Treppen hinauf: jeden Lauf vom unteren zum oberen Ende, dann in die andere Spur
func _climb(L: Dictionary, levels: int) -> void:
	var first := true
	var maxh := 0.0
	for f in L.fl:
		if int(f.k) >= levels:
			break
		var fr: Rect2 = f.r
		var ax := fr.size.x >= fr.size.y
		var c := fr.get_center()
		var lo: float = (fr.end.x - 6 if f.rev else fr.position.x + 6) if ax else (fr.end.y - 6 if f.rev else fr.position.y + 6)
		var hi2: float = (fr.position.x + 8 if f.rev else fr.end.x - 8) if ax else (fr.position.y + 8 if f.rev else fr.end.y - 8)
		var plo := Vector2(lo, c.y) if ax else Vector2(c.x, lo)
		var phi := Vector2(hi2, c.y) if ax else Vector2(c.x, hi2)
		if first:
			var out := plo + ((Vector2(-20, 0) if not f.rev else Vector2(20, 0)) if ax else (Vector2(0, -20) if not f.rev else Vector2(0, 20)))
			r.p.x = out.x; r.p.y = out.y
			r.pa = -1e9
			await get_tree().process_frame
			first = false
		await _walk(plo)
		var e1: float = r.el
		await _walk(phi)
		maxh = maxf(maxh, r.el)
		print("  Lauf ", f.k, ": unten ", int(e1), " oben ", int(r.el), " ziel ", phi.round(), " ist ", Vector2(r.p.x, r.p.y).round())
	print("STEIGEN max Höhe ", int(maxh), " Leben ", int(r.p.hp), "/", int(r.p.mx), " fällt=", r.falling)

func _ready() -> void:
	Data.S = Data.default_state()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.5).timeout
	main.close_story()
	for mi in [0, 2, 4, 5]:
		Data.S.map = mi
		main.start_raid()
		for i in 3: await get_tree().process_frame
		r = main.raid
		var nt := 0
		var nh := {}
		for L in r.lvls:
			if L.tower: nt += 1
			else: nh[int(L.n) + 1] = nh.get(int(L.n) + 1, 0) + 1
		print("TURM Gebiet ", mi, ": Turm=", nt, " mehrstöckige Häuser (Stockwerke:Anzahl)=", nh)
		if mi == 4:
			for e in r.en: e.hp = 0
			for h in r.hu: h.hp = 0
			r.t = 0.0
			var T: Dictionary = {}
			for L in r.lvls:
				if L.tower: T = L
			await _climb(T, r.TOWER_N)
			var top: float = float(T.base) + r.TOWER_N * Ruins.FH
			print("TURM oben: Höhe über Gelände=", int(r.el), " (Ziel ", int(top - r.gh(r.p.x, r.p.y)), ") fällt=", r.falling)
			# versuchen, oben einfach hinauszulaufen (muss die Kante aufhalten)
			var tcc: Vector2 = r.tower_c
			await _walk(Vector2(tcc.x + 400, r.p.y))
			print("WAND oben: nach Osten gelaufen, x-Abstand zur Mitte=", int(r.p.x - tcc.x), " (Kante bei ", int(r.TOWER_S / 2), ") Höhe=", int(r.el))
			# auf halber Treppe seitlich hinaus (Norden)
			var f0: Dictionary = T.fl[2]
			var fr0: Rect2 = f0.r
			r.p.x = fr0.get_center().x; r.p.y = fr0.get_center().y
			r.pa = float(T.base) + 2.5 * Ruins.FH
			for i in 5: await get_tree().process_frame
			await _walk(Vector2(r.p.x, r.p.y - 400))
			print("WAND Treppe: nach Norden gelaufen, z-Abstand zur Mitte=", int(r.p.y - tcc.y), " (Kante bei ", -int(r.TOWER_S / 2), ") Höhe=", int(r.el), " fällt=", r.falling)
			await _climb(T, r.TOWER_N)
			var tc = null
			for c in r.crates:
				if c.lvl >= 0 and r.lvls[c.lvl].tower: tc = c
			if tc:
				await _walk(Vector2(tc.x + 20, tc.y))
				for i in 30: await get_tree().process_frame
				print("TURM Kiste oben geöffnet=", tc.open)
			# über die Brüstung springen
			var wi := -1
			for i in r.wins.size():
				var wn: Dictionary = r.wins[i]
				if int(wn.lvl) >= 0 and r.lvls[int(wn.lvl)].tower and int(wn.k) == r.TOWER_N and wn.n.y > 0.5:
					wi = i
			var wn2: Dictionary = r.wins[wi]
			await _walk(wn2.c - wn2.n * 20.0)
			for i in 3: await get_tree().process_frame
			var hp0: float = r.p.hp
			print("TURM Brüstung erkannt=", r.win_near == wi)
			r.t_jump = true
			for i in 90: await get_tree().process_frame
			print("TURM nach Sturz: Leben ", int(hp0), " -> ", int(r.p.hp), " (", int(100.0 * r.p.hp / r.p.mx), " %), unten=", int(r.el), " Ende=", r.over)
			# mehrstöckiges Haus
			var H: Dictionary = {}
			for L in r.lvls:
				if not L.tower: H = L
			if not H.is_empty():
				r.p.hp = r.p.mx
				await _climb(H, int(H.n))
				print("HAUS oben: Stockwerk-Höhe=", int(r.el), " Soll≈", int(float(H.base) + int(H.n) * Ruins.FH - r.gh(r.p.x, r.p.y)))
		main.raid.end(false, "Test")
		await get_tree().process_frame
		main.back_to_hub()
		await get_tree().process_frame
	get_tree().quit()
