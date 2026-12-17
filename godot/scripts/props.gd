class_name Props
## Gegenstände auf der Karte, aus Code gebaut: Autowracks, Güterwaggons,
## Kisten, Fässer, Felsen, Büsche, Grasbüschel und Bäume.
##
## Maßstab: 1 Meter = 27,6 Einheiten (Spielfigur ca. 1,8 m = 50 Einheiten).
## Alle Teile tragen Vertex-Farben; ein Toon-Material mit use_vertex_color färbt sie.

const M := 27.6

var st := SurfaceTool.new()
## Foto-Boden: Felsen weich schattiert statt kantig
static var smooth := false
var _soft := false

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func done() -> ArrayMesh:
	return st.commit()

# ---------- Grundbausteine ----------

## Primitive Form mit Transformation und Farbe anhängen (kantig schattiert).
func prim(m: PrimitiveMesh, xf: Transform3D, col: Color, jitter := 0.0, seed := 0.0) -> void:
	var arr := m.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var cols: Array = []
	if jitter > 0.0:
		var vv := PackedVector3Array()
		for v in vs:
			var k := _hash3(v.snapped(Vector3.ONE * 0.01) + Vector3(seed, seed * 0.7, seed * 1.3))
			vv.append(v * (1.0 + (k - 0.5) * 2.0 * jitter))
		vs = vv
	var tri := PackedVector3Array()
	var tn := PackedVector3Array()
	var nb := xf.basis.inverse().transposed()
	if idx.size() > 0:
		for i in idx:
			tri.append(xf * vs[i])
			if _soft:
				tn.append((nb * nrm[i]).normalized())
	else:
		for i in vs.size():
			tri.append(xf * vs[i])
			if _soft:
				tn.append((nb * nrm[i]).normalized())
	for i in range(0, tri.size(), 3):
		var a := tri[i]
		var b := tri[i + 1]
		var c := tri[i + 2]
		var n := (c - a).cross(b - a)
		if n.length() < 1e-6:
			continue
		n = n.normalized()
		if _soft:
			# weich: Normalen der runden Grundform, leicht zur Fläche gezogen
			for k in 3:
				st.set_normal(tn[i + k].lerp(n, 0.3).normalized())
				st.set_color(col)
				st.add_vertex(tri[i + k])
			continue
		st.set_normal(n)
		st.set_color(col)
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)

## Quader mit acht Eckpunkten (für verjüngte Formen). Reihenfolge:
## unten v0..v3, oben v4..v7, jeweils gegen den Uhrzeigersinn von oben gesehen.
func hexa(p: Array, col: Color) -> void:
	var faces := [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
	for f in faces:
		var a: Vector3 = p[f[0]]
		var b: Vector3 = p[f[1]]
		var c: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		_tri(a, c, b, col)
		_tri(a, d, c, col)

func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length() < 1e-6:
		return
	st.set_normal(n.normalized())
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

## Quader von min bis max
func box(mn: Vector3, mx: Vector3, col: Color) -> void:
	hexa([Vector3(mn.x, mn.y, mn.z), Vector3(mx.x, mn.y, mn.z), Vector3(mx.x, mn.y, mx.z), Vector3(mn.x, mn.y, mx.z),
		Vector3(mn.x, mx.y, mn.z), Vector3(mx.x, mx.y, mn.z), Vector3(mx.x, mx.y, mx.z), Vector3(mn.x, mx.y, mx.z)], col)

## Stab zwischen zwei Punkten
func rod(a: Vector3, b: Vector3, th: float, col: Color, seg := 6) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var c := CylinderMesh.new()
	c.top_radius = th / 2
	c.bottom_radius = th / 2
	c.height = l
	c.radial_segments = seg
	c.rings = 1
	prim(c, Transform3D(_basis_to(d / l), (a + b) / 2), col)

## Kegelstumpf zwischen zwei Punkten (Äste, Stämme)
func taper(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg := 6) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var c := CylinderMesh.new()
	c.top_radius = rb
	c.bottom_radius = ra
	c.height = l
	c.radial_segments = seg
	c.rings = 1
	prim(c, Transform3D(_basis_to(d / l), (a + b) / 2), col)

static func _basis_to(d: Vector3) -> Basis:
	var ax := Vector3.UP.cross(d)
	if ax.length() < 1e-5:
		return Basis.IDENTITY if d.y > 0 else Basis(Vector3.RIGHT, PI)
	return Basis(ax.normalized(), Vector3.UP.angle_to(d))

static func _hash3(v: Vector3) -> float:
	var h := sin(v.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453
	return h - floor(h)

static func cyl(rt: float, rb: float, h: float, seg := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

static func sphere(r: float, seg := 8, rings := 5, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = seg
	s.rings = rings
	s.is_hemisphere = hemi
	return s

static func torus(r: float, tube: float, rs := 16, ring := 6) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = rs
	t.ring_segments = ring
	return t

static func T(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot).scaled(scl), pos)

static func vary(c: Color, amt: float) -> Color:
	var k := 1.0 + randf_range(-amt, amt)
	return Color(c.r * k, c.g * k, c.b * k, 1.0)

# ---------- Autowrack ----------
## Limousine der 1940er, ca. 4,2 x 1,7 x 1,5 m (116 x 46 x 42 Einheiten).
## Ursprung: Boden, Mitte. x = Fahrtrichtung. Gibt [mesh, neigung_x, neigung_z, absenkung] zurück.
static func car() -> Array:
	var p := Props.new()
	var burnt := randf() < 0.35
	var paints := [Color(0.16, 0.16, 0.15), Color(0.25, 0.29, 0.21), Color(0.4, 0.41, 0.38), Color(0.33, 0.15, 0.13), Color(0.55, 0.5, 0.4), Color(0.32, 0.33, 0.22)]
	var body: Color = pick_c(paints)
	if burnt:
		body = Color(0.2, 0.13, 0.09)
	var rust := Color(0.45, 0.22, 0.12)
	var dark := Color(0.07, 0.07, 0.07)
	var glass := Color(0.05, 0.06, 0.065)
	var chrome := Color(0.45, 0.44, 0.42) if not burnt else Color(0.22, 0.18, 0.15)
	var c_body := func() -> Color: return vary(body.lerp(rust, randf_range(0.0, 0.45 if not burnt else 0.6)), 0.06)
	# Räder: manche fehlen (nur Felge), manche platt
	var tilt_x := 0.0
	var tilt_z := 0.0
	var drop := 0.0
	for wx in [38.0, -38.0]:
		for wz in [19.0, -19.0]:
			var state := randf()
			if burnt or state < 0.2:
				# nur rostige Felge
				p.prim(cyl(6, 6, 5, 10), T(Vector3(wx, 6, wz), Vector3(PI / 2, 0, 0)), rust.darkened(0.2))
				tilt_x += 0.025 * signf(wz)
				tilt_z -= 0.018 * signf(wx)
				drop += 0.8
			else:
				var r := 9.5 if state > 0.45 else 8.0
				p.prim(cyl(r, r, 7, 12), T(Vector3(wx, r, wz), Vector3(PI / 2, 0, 0), Vector3(1, 1, 0.85 if r < 9 else 1.0)), dark)
				p.prim(cyl(4.5, 4.5, 7.6, 8), T(Vector3(wx, r, wz), Vector3(PI / 2, 0, 0)), chrome)
	# Kotflügel
	for wx in [38.0, -38.0]:
		for wz in [1.0, -1.0]:
			var z0: float = wz * 14.0
			var z1: float = wz * 23.5
			var zl: float = minf(z0, z1)
			var zh: float = maxf(z0, z1)
			# Bogen über dem Rad: vorne und hinten schräg, oben flach
			p.hexa([Vector3(wx - 15, 13, zl), Vector3(wx + 15, 13, zl), Vector3(wx + 15, 13, zh), Vector3(wx - 15, 13, zh),
				Vector3(wx - 9, 22, zl), Vector3(wx + 9, 22, zl), Vector3(wx + 9, 22, zh), Vector3(wx - 9, 22, zh)], c_body.call())
	# Unterbau und Trittbretter
	p.box(Vector3(-54, 13, -20), Vector3(54, 24, 20), c_body.call())
	p.box(Vector3(-24, 8, -17), Vector3(24, 13, 17), Color(0.1, 0.09, 0.08))
	p.box(Vector3(-28, 8, -23), Vector3(28, 10, 23), dark)
	# Motorhaube (manchmal offen)
	var hood_open := randf() < 0.25 and not burnt
	if hood_open:
		var hb := Basis(Vector3(0, 0, 1), 0.75)
		var o := Vector3(20, 30, 0)
		p.hexa([o + hb * Vector3(0, 0, -17), o + hb * Vector3(34, 0, -17), o + hb * Vector3(34, 0, 17), o + hb * Vector3(0, 0, 17),
			o + hb * Vector3(0, 2.5, -17), o + hb * Vector3(34, 2.5, -17), o + hb * Vector3(34, 2.5, 17), o + hb * Vector3(0, 2.5, 17)], c_body.call())
		p.box(Vector3(24, 18, -12), Vector3(48, 26, 12), Color(0.2, 0.18, 0.16))
	else:
		p.hexa([Vector3(18, 24, -18), Vector3(54, 24, -15), Vector3(54, 24, 15), Vector3(18, 24, 18),
			Vector3(18, 31, -16), Vector3(52, 29, -12), Vector3(52, 29, 12), Vector3(18, 31, 16)], c_body.call())
	# Kühlergrill und Scheinwerfer
	p.box(Vector3(54, 12, -11), Vector3(57, 28, 11), chrome.darkened(0.2))
	for zz in [-15.0, 15.0]:
		if randf() < 0.7:
			p.prim(sphere(3.6, 8, 5), T(Vector3(54, 27, zz)), Color(0.6, 0.6, 0.55) if not burnt else dark)
	# Stoßstangen
	p.box(Vector3(56, 9, -22), Vector3(59, 13, 22), chrome)
	p.box(Vector3(-59, 9, -22), Vector3(-56, 13, 22), chrome)
	# Kofferraum
	p.hexa([Vector3(-56, 24, -18), Vector3(-26, 24, -19), Vector3(-26, 24, 19), Vector3(-56, 24, 18),
		Vector3(-52, 32, -15), Vector3(-26, 34, -17), Vector3(-26, 34, 17), Vector3(-52, 32, 15)], c_body.call())
	# Fahrgastraum: dunkle Scheiben, Säulen, Dach
	var lo := [Vector3(-26, 24, -20), Vector3(18, 24, -20), Vector3(18, 24, 20), Vector3(-26, 24, 20)]
	var hi := [Vector3(-20, 40, -16), Vector3(10, 40, -16), Vector3(10, 40, 16), Vector3(-20, 40, 16)]
	p.hexa([lo[0], lo[1], lo[2], lo[3], hi[0], hi[1], hi[2], hi[3]], glass)
	for i in 4:
		p.rod(lo[i], hi[i], 3.2, c_body.call(), 4)
	for zz in [-20.0, 20.0]:
		p.rod(Vector3(-4, 24, zz), Vector3(-5, 40, zz * 0.8), 3.0, c_body.call(), 4)
		p.box(Vector3(-26, 24, zz - 1.5 if zz > 0 else zz), Vector3(18, 29, zz + (0.0 if zz > 0 else 1.5)), c_body.call())
	if randf() < 0.8 or burnt:
		p.hexa([hi[0] + Vector3(-1, 0, -1), hi[1] + Vector3(1, 0, -1), hi[2] + Vector3(1, 0, 1), hi[3] + Vector3(-1, 0, 1),
			hi[0] + Vector3(1, 2.5, 1), hi[1] + Vector3(-1, 2.5, 1), hi[2] + Vector3(-1, 2.5, -1), hi[3] + Vector3(1, 2.5, -1)], c_body.call())
	# Reserverad hinten
	if randf() < 0.5 and not burnt:
		p.prim(cyl(8, 8, 4, 10), T(Vector3(-58, 22, 0), Vector3(0, 0, PI / 2 - 0.2)), dark)
	return [p.done(), tilt_x, tilt_z, drop]

static func pick_c(a: Array) -> Color:
	return a[randi() % a.size()]

# ---------- Güterwaggon ----------
## Gedeckter Güterwagen, ca. 7,2 x 2,25 x 2,9 m (200 x 62 x 80 Einheiten).
## Ursprung: Schienenoberkante, Mitte. x = Längsrichtung.
static func wagon() -> ArrayMesh:
	var p := Props.new()
	var cols := [Color(0.42, 0.2, 0.15), Color(0.36, 0.36, 0.33), Color(0.33, 0.26, 0.2), Color(0.29, 0.33, 0.25)]
	var body: Color = pick_c(cols)
	var dark := Color(0.08, 0.075, 0.07)
	var steel := Color(0.22, 0.21, 0.2)
	var rust := Color(0.42, 0.22, 0.13)
	# Drehgestelle mit Rädern (Spur 1,435 m = 40 Einheiten)
	for bx in [-68.0, 68.0]:
		p.box(Vector3(bx - 22, 6, -24), Vector3(bx + 22, 12, 24), steel)
		for wx in [-13.0, 13.0]:
			for wz in [-20.0, 20.0]:
				p.prim(cyl(8, 8, 3, 12), T(Vector3(bx + wx, 8, wz), Vector3(PI / 2, 0, 0)), dark)
				p.prim(cyl(3, 3, 4, 8), T(Vector3(bx + wx, 8, wz), Vector3(PI / 2, 0, 0)), rust)
	# Untergestell und Puffer
	p.box(Vector3(-100, 13, -28), Vector3(100, 19, 28), dark)
	for xx in [-1.0, 1.0]:
		for zz in [-17.0, 17.0]:
			p.prim(cyl(3.2, 3.2, 8, 8), T(Vector3(xx * 104, 16, zz), Vector3(0, 0, PI / 2)), steel)
			p.prim(cyl(5, 5, 1.5, 10), T(Vector3(xx * 108, 16, zz), Vector3(0, 0, PI / 2)), steel)
	# Wagenkasten mit Brettern und Rippen
	var c_b := func() -> Color: return vary(body.lerp(rust, randf_range(0.0, 0.3)), 0.07)
	p.box(Vector3(-98, 19, -30), Vector3(98, 70, 30), c_b.call())
	var x := -98.0
	while x <= 98.0:
		for zz in [-1.0, 1.0]:
			p.box(Vector3(x - 1.4, 19, zz * 30 - (0.0 if zz > 0 else 1.2)), Vector3(x + 1.4, 70, zz * 30 + (1.2 if zz > 0 else 0.0)), steel)
		x += 24.5
	for xx in [-98.0, 98.0]:
		p.box(Vector3(xx - 1.5, 19, -31), Vector3(xx + 1.5, 70, 31), steel)
	# Dach (gewölbt)
	p.hexa([Vector3(-100, 70, -32), Vector3(100, 70, -32), Vector3(100, 70, 0), Vector3(-100, 70, 0),
		Vector3(-100, 74, -32), Vector3(100, 74, -32), Vector3(100, 79, 0), Vector3(-100, 79, 0)], body.darkened(0.25))
	p.hexa([Vector3(-100, 70, 0), Vector3(100, 70, 0), Vector3(100, 70, 32), Vector3(-100, 70, 32),
		Vector3(-100, 79, 0), Vector3(100, 79, 0), Vector3(100, 74, 32), Vector3(-100, 74, 32)], body.darkened(0.25))
	# Schiebetüren (eine Seite manchmal offen)
	for zz in [-1.0, 1.0]:
		var open := randf() < 0.35
		var dz: float = zz * 31.5
		if open:
			p.box(Vector3(-20, 22, dz - 0.6), Vector3(20, 66, dz + 0.6), dark)
			p.box(Vector3(22, 21, dz - 1.6 if zz < 0 else dz), Vector3(62, 67, dz + 1.6 if zz > 0 else dz), c_b.call())
		else:
			p.box(Vector3(-21, 21, dz - 1.6 if zz < 0 else dz), Vector3(21, 67, dz + 1.6 if zz > 0 else dz), c_b.call())
		p.box(Vector3(-24, 67, dz - 2.4 if zz < 0 else dz), Vector3(64, 69, dz + 2.4 if zz > 0 else dz), steel)
	# Leiter
	for k in 6:
		p.box(Vector3(95, 24 + k * 8, 30), Vector3(97, 25.4 + k * 8, 34), steel)
	return p.done()

# ---------- Kisten ----------
## Holzkiste (Nachschub) oder Metallkoffer (selten). Rumpf ohne Deckel.
## 30 x 18 x 22 Einheiten (1,1 x 0,65 x 0,8 m). Ursprung: Boden, Mitte.
static func crate_body(rare: bool) -> ArrayMesh:
	var p := Props.new()
	if rare:
		var steel := Color(0.27, 0.36, 0.42)
		var rib := Color(0.18, 0.24, 0.28)
		p.box(Vector3(-15, 0.5, -11), Vector3(15, 18, 11), steel)
		for xx in [-10.0, 0.0, 10.0]:
			p.box(Vector3(xx - 1, 0.5, -11.6), Vector3(xx + 1, 18, 11.6), rib)
		for xx in [-15.6, 15.6]:
			p.box(Vector3(xx - 0.6, 2, -9), Vector3(xx + 0.6, 16, 9), rib)
		for zz in [-11.8, 11.8]:
			p.box(Vector3(-4, 14, zz - 0.8), Vector3(4, 17, zz + 0.8), Color(0.85, 0.65, 0.15))
		p.box(Vector3(-16, 0, -12), Vector3(16, 1.5, 12), rib)
	else:
		var wood := Color(0.42, 0.36, 0.22)
		var paint := Color(0.3, 0.33, 0.2)
		for k in 3:
			var y0 := 0.5 + k * 5.9
			p.box(Vector3(-15, y0, -11), Vector3(15, y0 + 5.5, 11), vary(paint.lerp(wood, randf_range(0.0, 0.5)), 0.06))
		for xx in [-15.0, 15.0]:
			for zz in [-11.0, 11.0]:
				p.box(Vector3(xx - 1.8, 0, zz - 1.8), Vector3(xx + 1.8, 18, zz + 1.8), paint.darkened(0.25))
				p.box(Vector3(xx - 2.1, 15.5, zz - 2.1), Vector3(xx + 2.1, 18.2, zz + 2.1), Color(0.3, 0.29, 0.27))
		for xx in [-15.6, 15.6]:
			p.prim(torus(3.2, 0.7, 10, 4), T(Vector3(xx, 10, 0), Vector3(0, 0, PI / 2), Vector3(1, 1, 0.6)), Color(0.5, 0.43, 0.3))
		# Schablonenschrift-Streifen
		for zz in [-11.3, 11.3]:
			p.box(Vector3(-8, 8, zz - 0.3), Vector3(8, 10.5, zz + 0.3), Color(0.72, 0.68, 0.55))
	return p.done()

static func crate_lid(rare: bool) -> ArrayMesh:
	var p := Props.new()
	if rare:
		p.box(Vector3(-16, -2, -12), Vector3(16, 2, 12), Color(0.24, 0.32, 0.37))
		for xx in [-10.0, 0.0, 10.0]:
			p.box(Vector3(xx - 1, 2, -12), Vector3(xx + 1, 3, 12), Color(0.18, 0.24, 0.28))
	else:
		for k in 4:
			var z0 := -12.0 + k * 6.0
			p.box(Vector3(-16, -2, z0 + 0.2), Vector3(16, 2, z0 + 5.8), vary(Color(0.32, 0.34, 0.21), 0.07))
		for xx in [-12.0, 12.0]:
			p.box(Vector3(xx - 1.5, 2, -12), Vector3(xx + 1.5, 3, 12), Color(0.26, 0.28, 0.17))
	return p.done()

# ---------- Fass ----------
## Ölfass, 0,6 m x 0,88 m (r 8, h 24). Ursprung: Boden, Mitte. Weiß, wird pro Instanz gefärbt.
static func barrel() -> ArrayMesh:
	var p := Props.new()
	p.prim(cyl(8, 8, 23, 14), T(Vector3(0, 11.5, 0)), Color(0.9, 0.9, 0.9))
	for y in [7.5, 15.5]:
		p.prim(torus(8.15, 0.8, 14, 4), T(Vector3(0, y, 0)), Color(0.72, 0.72, 0.72))
	p.prim(torus(7.7, 0.9, 14, 4), T(Vector3(0, 23.2, 0)), Color(0.75, 0.75, 0.75))
	p.prim(cyl(1.6, 1.6, 1.2, 8), T(Vector3(4, 23.2, 2)), Color(0.4, 0.4, 0.4))
	return p.done()

# ---------- Felsen ----------
static func rock(seed: float) -> ArrayMesh:
	var p := Props.new()
	p._soft = smooth
	p.prim(sphere(12, 9, 6), T(Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.0, 0.7, 0.85)), Color(1, 1, 1), 0.28, seed)
	return p.done()

# ---------- Busch ----------
## Mehrere unregelmäßige Laubballen, unten dunkler. Radius ca. 13, Höhe ca. 18.
static func bush(seed: float) -> ArrayMesh:
	var p := Props.new()
	var n := 5
	for i in n:
		var a := i / float(n) * TAU + seed
		var rr := 5.0 if i > 0 else 0.0
		var r := randf_range(7.0, 10.0)
		var pos := Vector3(cos(a) * rr * randf_range(0.8, 1.6), r * 0.75 + randf_range(0, 4), sin(a) * rr * randf_range(0.8, 1.6))
		var shade := 0.72 + 0.28 * clampf(pos.y / 16.0, 0.0, 1.0)
		p.prim(sphere(r, 7, 4), T(pos), Color(shade, shade, shade), 0.22, seed + i)
	return p.done()

# ---------- Grasbüschel ----------
## Sieben schmale Halme, unten dunkel, Spitze hell. Höhe 9-15.
static func grass(seed: float) -> ArrayMesh:
	var p := Props.new()
	for i in 7:
		var a := i / 7.0 * TAU + seed + randf_range(-0.3, 0.3)
		var r0 := randf_range(0.3, 1.8)
		var base := Vector3(cos(a) * r0, 0, sin(a) * r0)
		var side := Vector3(-sin(a), 0, cos(a)) * randf_range(1.0, 1.4)
		var h := randf_range(9.0, 15.0)
		var tip := base + Vector3(cos(a), 0, sin(a)) * randf_range(2.5, 6.0) + Vector3(0, h, 0)
		var dark := Color(0.55, 0.55, 0.55)
		var light := Color(1.0, 1.0, 1.0)
		# Halm als zwei Dreiecke mit Verlauf
		var mid := base.lerp(tip, 0.5)
		st_tri_grad(p, base - side, base + side, mid + side * 0.5, dark, dark, light.lerp(dark, 0.4))
		st_tri_grad(p, base - side, mid + side * 0.5, mid - side * 0.5, dark, light.lerp(dark, 0.4), light.lerp(dark, 0.4))
		st_tri_grad(p, mid - side * 0.5, mid + side * 0.5, tip, light.lerp(dark, 0.4), light.lerp(dark, 0.4), light)
	return p.done()

static func st_tri_grad(p: Props, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var n := (c - a).cross(b - a)
	if n.length() < 1e-6:
		return
	n = n.normalized()
	# Gras soll von oben beleuchtet wirken
	n = (n * 0.4 + Vector3.UP * 0.6).normalized()
	for q in [[a, ca], [b, cb], [c, cc]]:
		p.st.set_normal(n)
		p.st.set_color(q[1])
		p.st.add_vertex(q[0])

# ---------- Bäume ----------
## Kiefer, ca. 9-10 m hoch. Ursprung: Stammfuß.
static func pine(seed: float, snowy := false) -> ArrayMesh:
	var p := Props.new()
	var bark := Color(0.3, 0.22, 0.15)
	p.taper(Vector3(0, -6, 0), Vector3(0, 150, 0), 6.0, 2.5, bark, 7)
	var layers := 5
	for i in layers:
		var t := i / float(layers - 1)
		var y := lerpf(70.0, 215.0, t)
		var r := lerpf(46.0, 14.0, t) * randf_range(0.9, 1.1)
		var h := lerpf(62.0, 44.0, t)
		var g := lerpf(0.62, 1.0, t)
		var c := Color(0.22 * g, 0.33 * g, 0.18 * g)
		var off := Vector3(randf_range(-3, 3), y + h / 2, randf_range(-3, 3))
		var rot := Vector3(0, randf_range(0, 1), 0)
		p.prim(cyl(0, r, h, 8), T(off, rot), c, 0.18, seed + i)
		if snowy:
			# Schneehaube auf jeder Lage
			p.prim(cyl(0, r * 0.82, h * 0.55, 8), T(off + Vector3(0, h * 0.25, 0), rot), Color(0.92, 0.94, 0.98), 0.15, seed + i)
	return p.done()

## Laubbaum, ca. 8 m hoch, mit mehreren Kronenballen.
static func broadleaf(seed: float) -> ArrayMesh:
	var p := Props.new()
	var bark := Color(0.33, 0.26, 0.19)
	var top := Vector3(randf_range(-6, 6), 105, randf_range(-6, 6))
	p.taper(Vector3(0, -6, 0), top, 8.0, 5.0, bark, 7)
	var tips := []
	for i in 3:
		var a := i / 3.0 * TAU + seed
		var tp := top + Vector3(cos(a) * 34, randf_range(28, 50), sin(a) * 34)
		p.taper(top, tp, 4.5, 2.0, bark, 5)
		tips.append(tp)
	tips.append(top + Vector3(0, 70, 0))
	for i in tips.size():
		var c: Vector3 = tips[i]
		var r := randf_range(32.0, 42.0)
		var g := 0.7 + 0.3 * clampf((c.y - 120.0) / 60.0, 0.0, 1.0)
		p.prim(sphere(r, 8, 5), T(c + Vector3(0, 8, 0), Vector3.ZERO, Vector3(1, 0.8, 1)), Color(0.34 * g, 0.42 * g, 0.2 * g), 0.25, seed + i * 3.1)
	return p.done()

## Toter, kahler Baum (Kriegslandschaft), ca. 6-7 m.
static func dead_tree(seed: float) -> ArrayMesh:
	var p := Props.new()
	var bark := Color(0.24, 0.21, 0.18)
	var top := Vector3(randf_range(-10, 10), 165, randf_range(-10, 10))
	p.taper(Vector3(0, -6, 0), top, 7.0, 1.5, bark, 6)
	for i in randi_range(4, 6):
		var t := randf_range(0.35, 0.85)
		var a := randf_range(0, TAU)
		var st0 := Vector3.ZERO.lerp(top, t)
		var en := st0 + Vector3(cos(a) * randf_range(30, 55), randf_range(20, 50), sin(a) * randf_range(30, 55))
		p.taper(st0, en, 3.0 * (1.0 - t * 0.5), 0.8, bark, 5)
		if randf() < 0.6:
			var en2 := en + Vector3(cos(a + 0.8) * 15, randf_range(8, 20), sin(a + 0.8) * 15)
			p.taper(en, en2, 0.9, 0.4, bark, 4)
	return p.done()

# ---------- Möbel (in begehbaren Häusern) ----------
## Tisch, 1,2 x 0,8 m, 0,75 m hoch, manchmal umgekippt wirkt durch Drehung im Spiel
static func table() -> ArrayMesh:
	var p := Props.new()
	var wood := Color(0.36, 0.26, 0.17)
	p.box(Vector3(-17, 19, -11), Vector3(17, 21.5, 11), wood)
	for x in [-14.5, 14.5]:
		for z in [-8.5, 8.5]:
			p.box(Vector3(x - 1.2, 0, z - 1.2), Vector3(x + 1.2, 19, z + 1.2), wood.darkened(0.2))
	# Stuhl daneben, umgefallen
	p.box(Vector3(18, 0, -6), Vector3(30, 2, 6), wood)
	p.box(Vector3(28, 0, -6), Vector3(30, 12, 6), wood.darkened(0.1))
	# Kram auf dem Tisch
	p.prim(cyl(2.2, 2.2, 4, 8), T(Vector3(-6, 23.5, 3)), Color(0.5, 0.48, 0.44, 0.0))
	p.box(Vector3(4, 21.5, -6), Vector3(12, 22.6, 2), Color(0.75, 0.72, 0.62, 0.0))
	return p.done()

## Regal, 1 m breit, 1,8 m hoch, mit Kisten und Dosen
static func shelf() -> ArrayMesh:
	var p := Props.new()
	var wood := Color(0.32, 0.24, 0.16)
	for x in [-14.0, 14.0]:
		p.box(Vector3(x - 1.2, 0, -6), Vector3(x + 1.2, 50, 6), wood.darkened(0.15))
	for k in 4:
		var y := 4.0 + k * 14.0
		p.box(Vector3(-14, y, -6), Vector3(14, y + 1.6, 6), wood)
		var x := -11.0
		while x < 10.0:
			var w2 := randf_range(3.0, 7.0)
			if randf() < 0.7:
				var hh := randf_range(4.0, 10.0)
				var col := pick_c([Color(0.55, 0.45, 0.3), Color(0.4, 0.42, 0.38), Color(0.6, 0.3, 0.2), Color(0.3, 0.35, 0.4)])
				p.box(Vector3(x, y + 1.6, -4), Vector3(x + w2, y + 1.6 + hh, 4), col)
			x += w2 + 1.0
	return p.done()

## Schrank, 0,9 x 0,5 m, 1,9 m hoch, Tür hängt schief
static func cabinet() -> ArrayMesh:
	var p := Props.new()
	var wood := Color(0.3, 0.22, 0.15)
	p.box(Vector3(-12, 0, -7), Vector3(12, 52, 7), wood)
	p.box(Vector3(-12.5, 50, -7.5), Vector3(12.5, 53, 7.5), wood.darkened(0.2))
	var hb := Basis(Vector3.UP, -0.7)
	var o := Vector3(-12, 3, 7)
	p.hexa([o, o + hb * Vector3(12, 0, 0), o + hb * Vector3(12, 0, 1.2), o + hb * Vector3(0, 0, 1.2),
		o + Vector3(0, 46, 0), o + hb * Vector3(12, 0, 0) + Vector3(0, 46, 0), o + hb * Vector3(12, 0, 1.2) + Vector3(0, 46, 0), o + hb * Vector3(0, 0, 1.2) + Vector3(0, 46, 0)], wood.lightened(0.08))
	p.box(Vector3(0, 3, 6.5), Vector3(11.5, 49, 7.6), Color(0.08, 0.07, 0.06))
	return p.done()

## Eisenbett, 2 x 0,9 m, mit fleckiger Matratze und verrutschter Decke
## (Vertex-Alpha 0 = kein Holz, für das Möbel-Material)
static func bed() -> ArrayMesh:
	var p := Props.new()
	var iron := Color(0.2, 0.19, 0.18, 0.0)
	var mat := Color(0.55, 0.5, 0.42, 0.0)
	var blanket := Color(0.3, 0.32, 0.26, 0.0)
	# Kopf- und Fußteil aus Rohr
	for x in [-28.0, 28.0]:
		var hh := 30.0 if x < 0.0 else 22.0
		for z in [-12.5, 12.5]:
			p.rod(Vector3(x, 0, z), Vector3(x, hh, z), 1.6, iron)
		p.rod(Vector3(x, hh, -12.5), Vector3(x, hh, 12.5), 1.6, iron)
		p.rod(Vector3(x, hh - 9, -12.5), Vector3(x, hh - 9, 12.5), 1.2, iron)
		var z2 := -9.0
		while z2 < 10.0:
			p.rod(Vector3(x, 10, z2), Vector3(x, hh - 9, z2), 0.8, iron)
			z2 += 4.5
	for z in [-12.5, 12.5]:
		p.rod(Vector3(-28, 10, z), Vector3(28, 10, z), 1.4, iron)
	# Matratze, etwas durchgesackt, Decke halb heruntergerutscht
	p.hexa([Vector3(-27, 10, -12), Vector3(27, 10, -12), Vector3(27, 10, 12), Vector3(-27, 10, 12),
		Vector3(-27, 15, -12), Vector3(27, 15, -12), Vector3(27, 15, 12), Vector3(-27, 14, 12)], mat)
	p.hexa([Vector3(-6, 15, -12.5), Vector3(24, 15, -12.5), Vector3(24, 15, 12.5), Vector3(-6, 15, 12.5),
		Vector3(-6, 16, -12.5), Vector3(24, 16, -12.5), Vector3(24, 16, 12.5), Vector3(-6, 16, 12.5)], blanket)
	p.hexa([Vector3(-6, 0, 12.5), Vector3(24, 0, 12.5), Vector3(24, 0, 14), Vector3(-6, 0, 14),
		Vector3(-6, 16, 12.5), Vector3(24, 16, 12.5), Vector3(24, 16, 14), Vector3(-6, 16, 14)], blanket.darkened(0.1))
	p.box(Vector3(-25, 15, -8), Vector3(-17, 18, 8), Color(0.62, 0.58, 0.5, 0.0))
	return p.done()

## Kohleofen aus Gusseisen mit Ofenrohr zur Wand, 0,5 m breit
static func stove() -> ArrayMesh:
	var p := Props.new()
	var iron := Color(0.14, 0.13, 0.13, 0.0)
	var rust := Color(0.32, 0.2, 0.13, 0.0)
	for x in [-8.0, 8.0]:
		for z in [-6.0, 6.0]:
			p.box(Vector3(x - 1.2, 0, z - 1.2), Vector3(x + 1.2, 4, z + 1.2), iron)
	p.box(Vector3(-10, 4, -8), Vector3(10, 28, 8), iron)
	p.box(Vector3(-11, 28, -9), Vector3(11, 30, 9), rust)
	p.box(Vector3(-6, 8, 8), Vector3(6, 16, 8.8), Color(0.05, 0.045, 0.04, 0.0))
	p.rod(Vector3(0, 30, 0), Vector3(0, 52, 0), 6.0, iron, 10)
	p.rod(Vector3(0, 52, 0), Vector3(0, 56, -16), 6.0, rust, 10)
	# Kohleneimer daneben
	p.prim(cyl(4.5, 3.8, 9, 10), T(Vector3(15, 4.5, 2)), rust)
	return p.done()

# ---------- Palme, Farn, Panzersperre ----------
## Palme, ca. 8 m, gebogener Stamm aus Ringen, Wedel als Blattstreifen
static func palm(seed: float) -> ArrayMesh:
	var p := Props.new()
	var bark := Color(0.42, 0.34, 0.24)
	var lean := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(0.2, 0.45)
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(0, t * 210.0, 0) + lean * t * t * 120.0)
	for i in 8:
		p.taper(pts[i], pts[i + 1], 6.5 - i * 0.35, 6.2 - i * 0.35, bark.lerp(Color(0.3, 0.24, 0.16), float(i % 2)), 7)
	var top: Vector3 = pts[8]
	for k in 9:
		var a := k / 9.0 * TAU + seed
		var dir := Vector3(cos(a), randf_range(0.15, 0.45), sin(a)).normalized()
		var seg := 6
		var prev := top
		for j in seg:
			var t := (j + 1.0) / seg
			var pos := top + dir * t * 95.0 + Vector3(0, -t * t * 70.0, 0)
			var side := dir.cross(Vector3.UP).normalized() * (13.0 * sin(t * PI) + 2.0)
			var g := 0.75 + 0.25 * t
			var col := Color(0.25 * g, 0.42 * g, 0.16 * g)
			p._tri(prev, pos - side, pos + side, col)
			p._tri(prev, pos + side, pos - side, col)
			prev = pos
	return p.done()

## Farn, flache Wedel am Boden, ca. 0,8 m
static func fern(seed: float) -> ArrayMesh:
	var p := Props.new()
	for k in 7:
		var a := k / 7.0 * TAU + seed + randf_range(-0.2, 0.2)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var prev := Vector3(0, 1, 0)
		for j in 4:
			var t := (j + 1.0) / 4.0
			var pos := dir * t * 26.0 + Vector3(0, 14.0 * sin(t * PI * 0.8), 0)
			var side := dir.cross(Vector3.UP).normalized() * (6.0 * sin(t * PI) + 0.8)
			var g := 0.6 + 0.4 * t
			p._tri(prev, pos - side, pos + side, Color(0.24 * g, 0.48 * g, 0.18 * g))
			p._tri(prev, pos + side, pos - side, Color(0.24 * g, 0.48 * g, 0.18 * g))
			prev = pos
	return p.done()

## Panzersperre („Tschechenigel“): drei gekreuzte Stahlträger, ca. 1,6 m
static func hedgehog() -> ArrayMesh:
	var p := Props.new()
	var steel := Color(0.3, 0.27, 0.24)
	var l := 48.0
	for ax in [Vector3(1, 1, 0), Vector3(-1, 1, 0.2), Vector3(0, 1, -1)]:
		var d: Vector3 = ax.normalized()
		var c := Vector3(0, 20, 0)
		p.box_along(c - d * l / 2, c + d * l / 2, 4.5, steel)
	return p.done()

## Stab mit quadratischem Querschnitt (Träger)
func box_along(a: Vector3, b: Vector3, th: float, col: Color) -> void:
	var d := (b - a).normalized()
	var up := Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT
	var sx := d.cross(up).normalized() * th / 2
	var sy := d.cross(sx).normalized() * th / 2
	hexa([a - sx - sy, a + sx - sy, a + sx + sy, a - sx + sy, b - sx - sy, b + sx - sy, b + sx + sy, b - sx + sy], col)

# ---------- Bahnhofshalle ----------
## Halle über einem Gleis: Gusseisensäulen, Bogenbinder, teils zerstörtes
## Glasdach, Bahnsteige auf beiden Seiten. Länge len (x), Breite wid (z).
## Ursprung: Mitte, Boden. Gibt [mesh, säulen (Vector2 lokal)] zurück.
static func station_hall(len: float, wid: float) -> Array:
	var p := Props.new()
	var iron := Color(0.22, 0.23, 0.24)
	var rust := Color(0.38, 0.22, 0.14)
	var glass := Color(0.32, 0.38, 0.4)
	var plat := Color(0.55, 0.53, 0.5)
	var hh := 230.0
	var cols := []
	var x := -len / 2
	var bays := int(len / 150.0)
	var bay := len / bays
	for i in bays + 1:
		var cx := -len / 2 + i * bay
		for sz in [-1.0, 1.0]:
			var z: float = sz * wid / 2
			p.prim(cyl(4.5, 6, hh, 8), T(Vector3(cx, hh / 2, z)), iron)
			p.prim(cyl(8, 8, 6, 8), T(Vector3(cx, hh, z)), iron)
			cols.append(Vector2(cx, z))
		# Bogenbinder
		var prev := Vector3(cx, hh, -wid / 2)
		for k in 12:
			var t := (k + 1) / 12.0
			var a := PI * t
			var pos := Vector3(cx, hh + sin(a) * wid * 0.32, -cos(a) * wid / 2)
			p.box_along(prev, pos, 4.0, iron if randf() < 0.85 else rust)
			prev = pos
	# Dach: Glasfelder (manche fehlen) und Längsträger
	for i in bays:
		var xa := -len / 2 + i * bay
		var xb := xa + bay
		for k in 12:
			var t0 := k / 12.0
			var t1 := (k + 1) / 12.0
			var za := -cos(PI * t0) * wid / 2
			var zb := -cos(PI * t1) * wid / 2
			var ya := hh + sin(PI * t0) * wid * 0.32
			var yb := hh + sin(PI * t1) * wid * 0.32
			if randf() < 0.55:
				var c := glass if randf() < 0.7 else iron.lightened(0.1)
				p._tri(Vector3(xa, ya, za), Vector3(xb, ya, za), Vector3(xb, yb, zb), c)
				p._tri(Vector3(xa, ya, za), Vector3(xb, yb, zb), Vector3(xa, yb, zb), c)
			if k % 3 == 0:
				p.box_along(Vector3(xa, ya, za), Vector3(xb, ya, za), 3.0, iron)
	# Bahnsteige (niedrig, begehbar) mit Kante
	for sz in [-1.0, 1.0]:
		var z0: float = sz * 38.0
		var z1: float = sz * (wid / 2 + 10.0)
		p.box(Vector3(-len / 2, 0, minf(z0, z1)), Vector3(len / 2, 6, maxf(z0, z1)), plat)
		p.box(Vector3(-len / 2, 6, minf(z0, z0 + sz * 4)), Vector3(len / 2, 6.6, maxf(z0, z0 + sz * 4)), Color(0.85, 0.8, 0.4))
	# Bahnhofsuhr in der Mitte
	p.prim(cyl(16, 16, 4, 16), T(Vector3(0, hh - 30, 0), Vector3(PI / 2, 0, 0)), Color(0.85, 0.83, 0.78))
	p.prim(cyl(17.5, 17.5, 3, 16), T(Vector3(0, hh - 30, -0.6), Vector3(PI / 2, 0, 0)), iron)
	p.rod(Vector3(0, hh - 14, 0), Vector3(0, hh, 0), 2.0, iron)
	return [p.done(), cols]
