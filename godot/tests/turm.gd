extends Node
## Prüft Turm und mehrstöckige Häuser: hochlaufen über Treppen, oben stehen, Absturz kostet 80 %.
var r

func _walk(to: Vector2) -> void:
	for i in 400:
		var d := to - Vector2(r.p.x, r.p.y)
		if d.length() < 3.0:
			break
		var m := d.normalized() * minf(3.0, d.length())
		r.p.x += m.x
		r.p.y += m.y
		r.p.hp = r.p.mx if r.p.hp > 0 else r.p.hp
		await get_tree().process_frame

func _climb(L: Dictionary, levels: int) -> void:
	var st: Rect2 = L.st
	var ax := st.size.x >= st.size.y
	# Punkte in Treppenrichtung (a) und quer dazu (b)
	var P := func(a: float, b: float) -> Vector2:
		return Vector2(a, b) if ax else Vector2(b, a)
	var a0 := st.position.x if ax else st.position.y
	var a1 := st.end.x if ax else st.end.y
	var bm := (st.position.y + st.size.y / 2) if ax else (st.position.x + st.size.x / 2)
	var bo := (st.end.y + 24) if ax else (st.end.x + 24)
	var bo2 := (st.position.y - 24) if ax else (st.position.x - 24)
	var rr: Rect2 = L.r
	if not rr.has_point(P.call(a0, bo)):
		bo = bo2
	var s0: Vector2 = P.call(a0 - 12, bm)
	r.p.x = s0.x; r.p.y = s0.y
	r.pa = -1e9
	await get_tree().process_frame
	for k in levels:
		await _walk(P.call(a0 + 4, bm))
		await _walk(P.call(a1 - 2, bm))
		await _walk(P.call(a1 + 14, bm))
		if k < levels - 1:
			await _walk(P.call(a1 + 14, bo))
			await _walk(P.call(a0 - 14, bo))
			await _walk(P.call(a0 - 14, bm))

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
