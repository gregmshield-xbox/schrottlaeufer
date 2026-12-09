class_name Ruins
## Zerbombte Häuser im Stil des Zweiten Weltkriegs, aus Code gebaut.
##
## Maßstab: 1 Meter = 27,6 Einheiten (wie die Spielfigur, ca. 1,8 m = 50 Einheiten).
## Die Kollision bleibt der Block w (x, y, w, h, hgt). Die Ruine reicht nie
## über w.hgt hinaus; abgebrochene Kanten und eingestürzte Ecken liegen darunter.

const M := 27.6
const FH := 3.4 * M      # Stockwerkshöhe
const WW := 1.1 * M      # Fensterbreite
const WH := 1.6 * M      # Fensterhöhe
const SILL := 0.95 * M   # Brüstung
const WSP := 2.7 * M     # Fensterabstand
const DW := 1.25 * M     # Türbreite
const DH := 2.4 * M      # Türhöhe
const TH := 0.45 * M     # Mauerstärke
const PL := 0.6 * M      # Sockel aus Naturstein
const DOWN := 26.0       # Sockel reicht unter den Boden (Hang)

# Farben (Alpha: 1 = Putz mit abgeplatzten Stellen, 0.75 = reiner Backstein, 0 = sonst)
var c_wall: Color
var c_stone := Color(0.52, 0.5, 0.46, 0.0)
var c_dark := Color(0.055, 0.05, 0.045, 0.0)
var c_reveal := Color(0.5, 0.36, 0.28, 0.75)
var c_brk := Color(0.42, 0.27, 0.2, 0.0)
var c_inner := Color(0.3, 0.27, 0.23, 0.0)
var c_cap := Color(0.26, 0.24, 0.21, 0.0)
var c_wood := Color(0.24, 0.17, 0.11, 0.0)
var c_ledge := Color(0.6, 0.57, 0.52, 0.0)

var st := SurfaceTool.new()
var tops := []           # Oberkanten aller Fassaden (für den Schuttboden innen)
var extra_rubble := []   # Schutthaufen (lokale Positionen)

## Baut die Ruine für Block w. fac = Putzfarbe, brick_only = nur Backstein.
## Gibt das Mesh in lokalen Koordinaten zurück (x/z absolut, y ab Bodenhöhe).
func build(w, fac: Color, brick_only: bool) -> ArrayMesh:
	var hgt: float = w.hgt
	c_wall = fac
	c_wall.a = 0.75 if brick_only else 1.0
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x0: float = w.x
	var z0: float = w.y
	var x1: float = w.x + w.w
	var z1: float = w.y + w.h
	var fac_list := [
		[Vector3(x0, 0, z0), Vector3(1, 0, 0), Vector3(0, 0, -1), float(w.w)],
		[Vector3(x1, 0, z0), Vector3(0, 0, 1), Vector3(1, 0, 0), float(w.h)],
		[Vector3(x1, 0, z1), Vector3(-1, 0, 0), Vector3(0, 0, 1), float(w.w)],
		[Vector3(x0, 0, z1), Vector3(0, 0, -1), Vector3(-1, 0, 0), float(w.h)],
	]
	# eingestürzte Ecken: Tiefe und Reichweite je Ecke
	var corner := []
	for i in 4:
		if randf() < 0.45 and hgt > 1.2 * M * 3:
			corner.append([hgt * randf_range(0.22, 0.42), randf_range(1.8, 5.0) * M])
		else:
			corner.append([0.0, 1.0])
	# eine Tür an einer Seite
	var door_side := randi() % 4
	var profiles := []
	for i in 4:
		profiles.append(_profile(fac_list[i][3], hgt, corner[i], corner[(i + 1) % 4]))
	var cap_y := hgt
	for pr in profiles:
		for seg in pr:
			cap_y = minf(cap_y, seg[2])
	cap_y = maxf(cap_y - 10.0, 0.0)
	for i in 4:
		var f: Array = fac_list[i]
		_facade(f[0], f[1], f[2], f[3], hgt, profiles[i], i == door_side, cap_y)
	# Schuttboden innen
	var a := Vector3(x0 + TH, cap_y, z0 + TH)
	var b := Vector3(x1 - TH, cap_y, z1 - TH)
	_quad(Vector3(a.x, cap_y, a.z), Vector3(b.x, cap_y, a.z), Vector3(b.x, cap_y, b.z), Vector3(a.x, cap_y, b.z), Vector3.UP, c_cap)
	for k in randi_range(2, 5):
		extra_rubble.append(Vector3(randf_range(a.x + 10, b.x - 10), cap_y, randf_range(a.z + 10, b.z - 10)))
	# Deckenbalken ragen aus der Bruchkante in die eingestürzte Ecke
	for i in 4:
		var d: float = corner[i][0]
		if d <= 0.0:
			continue
		# Fassade i beginnt an Ecke i (läuft weg von ihr), Fassade i-1 endet dort
		for side in [[i, false], [(i + 3) % 4, true]]:
			var f: Array = fac_list[side[0]]
			var pr: Array = profiles[side[0]]
			var L: float = f[3]
			var k := 1
			while k * FH < hgt:
				var y := k * FH
				# erste Stelle von der Ecke aus, an der die Mauer über der Decke steht
				var sw := -1.0
				for step in range(0, int(L / 6.0)):
					var ss := step * 6.0
					var s_here := L - ss if side[1] else ss
					if _top_at(pr, s_here) > y + 12:
						sw = s_here
						break
				if sw > 0.0 and sw < L - 1.0 and sw > 1.0 and randf() < 0.75:
					var o: Vector3 = f[0]
					var u: Vector3 = f[1]
					var n: Vector3 = f[2]
					var toward: Vector3 = u if side[1] else -u
					for bi in randi_range(1, 2):
						var len := randf_range(1.2, 2.6) * M
						var dir := (toward + Vector3(0, randf_range(-0.45, 0.05), 0) + n * randf_range(-0.2, 0.15)).normalized()
						var start := _p(o, u, n, sw, y - 6, TH + randf_range(4, 1.6 * M))
						_beam(start + dir * len * 0.5, dir, len, 0.22 * M)
				k += 1
	return st.commit()

## Oberkante einer Fassade: Liste [s_von, s_bis, höhe]
func _profile(L: float, hgt: float, c_start: Array, c_end: Array) -> Array:
	var out := []
	var s := 0.0
	var jit := minf(1.1 * M, hgt * 0.18)
	while s < L - 0.1:
		var wdt := randf_range(0.5, 1.5) * M
		if L - (s + wdt) < 0.4 * M:
			wdt = L - s
		var mid := s + wdt / 2
		var t := hgt - randf() * jit
		if c_start[0] > 0.0:
			t -= c_start[0] * clampf(1.0 - mid / c_start[1], 0.0, 1.0) * randf_range(0.8, 1.15)
		if c_end[0] > 0.0:
			t -= c_end[0] * clampf(1.0 - (L - mid) / c_end[1], 0.0, 1.0) * randf_range(0.8, 1.15)
		t = clampf(snappedf(t, 4.0), minf(hgt, 0.75 * M), hgt)
		out.append([s, s + wdt, t])
		s += wdt
	return out

func _top_at(pr: Array, s: float) -> float:
	for seg in pr:
		if s >= seg[0] - 0.01 and s <= seg[1] + 0.01:
			return seg[2]
	return pr[-1][2]

func _min_top(pr: Array, a: float, b: float) -> float:
	var m := 1e9
	for seg in pr:
		if seg[1] > a and seg[0] < b:
			m = minf(m, seg[2])
	return m

## Eine Fassade mit Fensterhöhlen, Tür, Gesimsen, Sockel und gezackter Kante.
func _facade(o: Vector3, u: Vector3, n: Vector3, L: float, hgt: float, pr: Array, has_door: bool, cap_y: float) -> void:
	# Öffnungen sammeln: [s0, s1, y0, y1, art]  art: 0 Fenster, 1 Tür
	var opens := []
	var nwin := int(floor((L - 0.9 * M) / WSP)) + 1
	if L < WW + 1.2 * M:
		nwin = 0
	var start := (L - (nwin - 1) * WSP) / 2.0
	var door_i := randi() % maxi(nwin, 1)
	var floors := int(ceil(hgt / FH))
	for k in floors:
		for j in nwin:
			var sc := start + j * WSP
			if k == 0 and has_door and j == door_i:
				opens.append([sc - DW / 2, sc + DW / 2, PL, PL + DH, 1])
			else:
				var y0 := k * FH + SILL + (PL * 0.5 if k == 0 else 0.0)
				opens.append([sc - WW / 2, sc + WW / 2, y0, y0 + WH, 0])
	# Öffnung einordnen: weg (über der Kante), Kerbe (bis zur Kante offen) oder ganz
	var kept := []
	for op in opens:
		var mt := _min_top(pr, op[0], op[1])
		if op[2] > mt - 0.35 * M:
			continue
		var notch: bool = op[3] > mt - 0.3 * M
		kept.append([op[0], op[1], op[2], op[3], op[4], notch])
	# Bruchstellen entlang der Fassade
	var cuts := [0.0, L]
	for seg in pr:
		cuts.append(seg[0])
	for op in kept:
		cuts.append(op[0])
		cuts.append(op[1])
	cuts.sort()
	var tops_i := []
	var prev_top := -1.0
	for ci in cuts.size() - 1:
		var a: float = cuts[ci]
		var b: float = cuts[ci + 1]
		if b - a < 0.05:
			continue
		var mid := (a + b) / 2
		var tp := _top_at(pr, mid)
		# senkrechte Lücken in diesem Streifen
		var holes := []
		for op in kept:
			if mid > op[0] and mid < op[1]:
				holes.append([op[2], tp if op[5] else op[3]])
		holes.sort_custom(func(p, q): return p[0] < q[0])
		var y := 0.0
		var top_here := tp
		for hl in holes:
			if hl[0] > y:
				_wquad(o, u, n, a, b, y, hl[0], 0.0, c_wall)
			y = maxf(y, hl[1])
		if y < tp - 0.01:
			_wquad(o, u, n, a, b, y, tp, 0.0, c_wall)
		else:
			# Kerbe bis oben: Oberkante ist die Brüstung
			top_here = holes[-1][0] if holes.size() > 0 else tp
		# Mauerkrone
		_hquad(o, u, n, a, b, top_here, 0.0, TH, c_brk)
		# Innenseite der Mauer bis zum Schuttboden
		if top_here > cap_y + 0.5:
			_wquad(o, u, n, a, b, cap_y, top_here, TH, c_inner, true)
		# Stufe zur Nachbarkrone
		if prev_top >= 0.0 and absf(prev_top - top_here) > 0.5:
			_side(o, u, n, a, minf(prev_top, top_here), maxf(prev_top, top_here), 0.0, TH, c_brk)
		prev_top = top_here
		tops_i.append([a, b, top_here])
		# Gesimse an den Geschossdecken
		var k := 1
		while k * FH < top_here - 0.3 * M:
			var gy := k * FH - 0.12 * M
			var crosses := false
			for op in kept:
				if mid > op[0] and mid < op[1] and op[2] < gy + 8 and (op[3] if not op[5] else tp) > gy:
					crosses = true
			if not crosses:
				_ledge(o, u, n, a, b, gy, 0.25 * M, 0.14 * M)
			k += 1
	# Sockel über die ganze Länge
	_wquad(o, u, n, 0.0, L, -DOWN, PL, -2.0, c_stone)
	_hquad(o, u, n, 0.0, L, PL, -2.0, 0.0, c_stone)
	# Laibungen, Rückwand, Rahmen, Bretter
	for op in kept:
		var s0: float = op[0]
		var s1: float = op[1]
		var y0: float = op[2]
		var y1: float = _min_top(pr, s0, s1) if op[5] else float(op[3])
		_wquad(o, u, n, s0, s1, y0, y1, TH, c_dark)
		_side(o, u, n, s0, y0, y1, 0.0, TH, c_reveal)
		_side(o, u, n, s1, y0, y1, 0.0, TH, c_reveal)
		_hquad(o, u, n, s0, s1, y0, 0.0, TH, c_reveal if op[4] == 0 else c_stone)
		if not op[5]:
			_hquad(o, u, n, s0, s1, y1, 0.0, TH, c_reveal)
			# Fensterbank aus Stein
			if op[4] == 0:
				_ledge(o, u, n, s0 - 3, s1 + 3, y0 - 0.08 * M, 0.08 * M, 0.12 * M)
			var r := randf()
			if op[4] == 0 and y0 < FH and r < 0.25:
				# vernagelte Bretter im Erdgeschoss
				var yy := y0 + 5
				while yy < y1 - 6:
					var hh := randf_range(0.18, 0.26) * M
					_wquad(o, u, n, s0 - randf_range(0, 3), s1 + randf_range(0, 3), yy, minf(yy + hh, y1), -1.5, c_wood)
					yy += hh + randf_range(1.5, 4.0)
			elif op[4] == 0 and r < 0.6:
				# Reste des Fensterkreuzes
				var sm := (s0 + s1) / 2
				_wquad(o, u, n, sm - 1.6, sm + 1.6, y0, y1, TH * 0.4, c_wood)
				var ym := y0 + (y1 - y0) * 0.62
				_wquad(o, u, n, s0, s1, ym - 1.6, ym + 1.6, TH * 0.4, c_wood)
		elif op[4] == 0 and randf() < 0.5:
			_ledge(o, u, n, s0 - 3, s1 + 3, y0 - 0.08 * M, 0.08 * M, 0.12 * M)
	tops.append(tops_i)

# ---------- Grundformen ----------
func _p(o: Vector3, u: Vector3, n: Vector3, s: float, y: float, depth: float) -> Vector3:
	return o + u * s - n * depth + Vector3(0, y, 0)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(nrm)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)

## senkrechte Fläche parallel zur Fassade (depth > 0 = nach innen)
func _wquad(o, u, n, s0, s1, y0, y1, depth, col, inward := false) -> void:
	_quad(_p(o, u, n, s0, y0, depth), _p(o, u, n, s0, y1, depth), _p(o, u, n, s1, y1, depth), _p(o, u, n, s1, y0, depth), -n if inward else n, col)

## waagerechte Fläche von depth d0 bis d1
func _hquad(o, u, n, s0, s1, y, d0, d1, col) -> void:
	_quad(_p(o, u, n, s0, y, d0), _p(o, u, n, s1, y, d0), _p(o, u, n, s1, y, d1), _p(o, u, n, s0, y, d1), Vector3.UP, col)

## senkrechte Fläche quer zur Fassade an Stelle s
func _side(o, u, n, s, y0, y1, d0, d1, col) -> void:
	_quad(_p(o, u, n, s, y0, d0), _p(o, u, n, s, y1, d0), _p(o, u, n, s, y1, d1), _p(o, u, n, s, y0, d1), u, col)

## Gesims oder Fensterbank: kleiner Kasten vor der Wand
func _ledge(o, u, n, s0, s1, y, h, out) -> void:
	_wquad(o, u, n, s0, s1, y, y + h, -out, c_ledge)
	_hquad(o, u, n, s0, s1, y + h, -out, 0.0, c_ledge)
	_quad(_p(o, u, n, s0, y, -out), _p(o, u, n, s1, y, -out), _p(o, u, n, s1, y, 0.0), _p(o, u, n, s0, y, 0.0), Vector3.DOWN, c_ledge.darkened(0.3))
	_side(o, u, n, s0, y, y + h, -out, 0.0, c_ledge)
	_side(o, u, n, s1, y, y + h, -out, 0.0, c_ledge)

## Balken als Quader entlang dir
func _beam(center: Vector3, dir: Vector3, len: float, thick: float) -> void:
	var up := Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT
	var sx := dir.cross(up).normalized() * thick / 2
	var sy := dir.cross(sx).normalized() * thick / 2
	var hz := dir * len / 2
	var c := [center - hz, center + hz]
	var faces := [[sx, sy], [sy, -sx], [-sx, -sy], [-sy, sx]]
	for f in faces:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		_quad(c[0] + a + b, c[1] + a + b, c[1] + a - b, c[0] + a - b, a.normalized(), c_wood)
	for e in [[c[1], dir], [c[0], -dir]]:
		var p: Vector3 = e[0]
		_quad(p + sx + sy, p - sx + sy, p - sx - sy, p + sx - sy, e[1], c_wood.darkened(0.4))
