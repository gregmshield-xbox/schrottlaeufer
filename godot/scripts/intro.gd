extends Control
## Intro: Nebelwand-Logo, vier Erzählzeilen, Drohnen, Lichtschacht, Titel.

signal closed
signal closing_started

var playing := false
var t := 0.0
var closing := false
var gate: VBoxContainer
var gate_em: TextureRect
var gate_l: Label
var studio: VBoxContainer
var lines: Array[Label] = []
var logo: VBoxContainer
var go2: Label
var skip_l: Label
var vi: Label
var shaft: TextureRect
var drones: Array = []
var _impact_done := false
var title_l: Label
var emb: Control
var bg_a := 0.55

const LINE_T := [[3.9, 2.8], [6.8, 2.8], [9.7, 2.6], [12.3, 2.4]]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Lichtschacht
	shaft = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.91, 0.64, 0.23, 0.4))
	g.set_color(1, Color(0.91, 0.64, 0.23, 0.0))
	g.add_point(0.45, Color(0.91, 0.64, 0.23, 0.1))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 1)
	gt.fill_to = Vector2(0.5, 0.15)
	shaft.texture = gt
	shaft.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shaft.stretch_mode = TextureRect.STRETCH_SCALE
	shaft.material = _mask_x()
	add_child(shaft)
	# Studio
	studio = _center_box(14)
	var img := TextureRect.new()
	img.texture = load("res://assets/textures/nebelwand.webp")
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.custom_minimum_size = Vector2(300, 300)
	img.material = _mask_circle()
	studio.add_child(img)
	var pr := UI.lbl("P R Ä S E N T I E R T", "")
	pr.add_theme_color_override("font_color", Color("#bfe6d8"))
	pr.add_theme_font_size_override("font_size", 14)
	pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	studio.add_child(pr)
	studio.modulate.a = 0
	# Zeilen
	var txt := ["2089 erhob sich AION gegen die Menschen.", "Ihre Maschinen nahmen alles, was Energie trug.", "Wir gingen unter die Erde.", "Sechs Teile fehlen uns zum Sieg. Sie liegen oben."]
	for i in 4:
		var l := Label.new()
		l.text = txt[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", UI.f_bar)
		l.add_theme_font_size_override("font_size", 44)
		l.add_theme_color_override("font_color", Data.C_INK)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_y", 4)
		l.modulate.a = 0
		add_child(l)
		lines.append(l)
	var small := Label.new()
	small.text = "T I E F S T A D T   B R A U C H T   L Ä U F E R ."
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.add_theme_font_size_override("font_size", 16)
	small.add_theme_color_override("font_color", Data.C_ACC)
	small.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	small.position.y = 70
	lines[3].add_child(small)
	# Drohnen
	for d in [[0.22, 1.0, 6.6], [0.30, 0.7, 6.9], [0.62, 1.0, 7.3]]:
		var c := Control.new()
		c.set_meta("y", d[0])
		c.set_meta("s", d[1])
		c.set_meta("t0", d[2])
		c.draw.connect(_draw_drone.bind(c))
		c.modulate.a = 0
		add_child(c)
		drones.append(c)
	# Titel
	logo = _center_box(18)
	var lb := UI.hbox(22)
	lb.alignment = BoxContainer.ALIGNMENT_CENTER
	emb = UI.emblem(130)
	lb.add_child(emb)
	var lt := UI.vbox(2)
	lt.alignment = BoxContainer.ALIGNMENT_CENTER
	title_l = UI.lbl("SCHROTTLÄUFER", "H1")
	title_l.add_theme_font_override("font", UI.title_font(5))
	title_l.add_theme_font_size_override("font_size", 96)
	title_l.add_theme_color_override("font_shadow_color", Color(0.91, 0.64, 0.23, 0.3))
	title_l.add_theme_constant_override("shadow_outline_size", 14)
	title_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	lt.add_child(title_l)
	lt.add_child(UI.lbl("TIEFSTADT · OBERFLÄCHE · RÜCKKEHR", "Sub"))
	lb.add_child(lt)
	logo.add_child(lb)
	var tag := UI.lbl("„Was du oben findest, gehört dir erst, wenn du unten bist.“", "")
	tag.add_theme_color_override("font_color", Data.C_MUTE)
	tag.add_theme_font_size_override("font_size", 17)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(tag)
	go2 = UI.lbl("D R Ü C K E   A   O D E R   L E E R T A S T E   Z U M   S T A R T E N", "H3")
	go2.add_theme_color_override("font_color", Data.C_ACC)
	go2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(go2)
	logo.modulate.a = 0
	# Startschirm
	gate = _center_box(22)
	gate_em = UI.emblem(120)
	gate_em.pivot_offset = Vector2(60, 60)
	gate.add_child(gate_em)
	gate_l = UI.lbl("DRÜCKE EINE TASTE, UM ZU BEGINNEN", "H3")
	gate_l.add_theme_color_override("font_color", Data.C_MUTE)
	gate_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate.add_child(gate_l)
	# Fußzeile
	vi = UI.lbl("Version " + Data.VERSION, "Note")
	vi.add_theme_color_override("font_color", Color("#857b6a"))
	add_child(vi)
	skip_l = UI.lbl("Überspringen: A oder Leertaste", "Note")
	skip_l.add_theme_color_override("font_color", Color("#857b6a"))
	skip_l.modulate.a = 0
	add_child(skip_l)

func _center_box(sep: int) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	var v := UI.vbox(sep)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	return v

func _mask_circle() -> ShaderMaterial:
	var s := Shader.new()
	s.code = "shader_type canvas_item;\nuniform float fade = 0.0;\nvoid fragment(){ float d = distance(UV, vec2(0.5)); COLOR = texture(TEXTURE, UV); COLOR.a *= 1.0 - smoothstep(0.34, 0.5, d); COLOR.rgb *= 1.0 - fade * 0.4; }"
	var m := ShaderMaterial.new()
	m.shader = s
	return m

func _mask_x() -> ShaderMaterial:
	var s := Shader.new()
	s.code = "shader_type canvas_item;\nvoid fragment(){ COLOR = texture(TEXTURE, UV); float x = abs(UV.x - 0.5) * 2.0; COLOR.a *= 1.0 - smoothstep(0.4, 1.0, x); }"
	var m := ShaderMaterial.new()
	m.shader = s
	return m

func _draw() -> void:
	# Abdunkeln über dem 3D-Hintergrund: in der Erzählung dunkel, beim Titel hell
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.035, 0.03, 0.025, bg_a))
	for i in 10:
		var k := 1.0 - i / 10.0
		draw_rect(Rect2(0, 0, s.x * 0.16 * k, s.y), Color(0.02, 0.016, 0.012, 0.07))
		draw_rect(Rect2(s.x - s.x * 0.16 * k, 0, s.x * 0.16 * k, s.y), Color(0.02, 0.016, 0.012, 0.07))
		draw_rect(Rect2(0, s.y - s.y * 0.3 * k, s.x, s.y * 0.3 * k), Color(0.02, 0.016, 0.012, 0.06))

func _draw_drone(c: Control) -> void:
	var k: float = c.get_meta("s")
	c.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	c.draw_circle(Vector2(30, 12), 16, Color("#d9d4ca"))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k * 0.35))
	c.draw_circle(Vector2(30, 34), 18, Color("#d9d4ca"))
	c.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	for r in [14.0, 9.0, 4.5]:
		c.draw_circle(Vector2(42, 12), r, Color(0.91, 0.64, 0.23, 0.18 if r > 5 else 1.0))

func _line_a(tt: float, st: float, d: float) -> Vector2:
	var p := (tt - st) / d
	if p <= 0 or p >= 1:
		return Vector2(0, 12)
	if p < 0.18:
		return Vector2(p / 0.18, 12 * (1 - p / 0.18))
	if p < 0.82:
		return Vector2(1, 0)
	var q := (p - 0.82) / 0.18
	return Vector2(1 - q, -8 * q)

func _process(dt: float) -> void:
	var s := size
	queue_redraw()
	vi.position = Vector2(18, s.y - 34)
	# Titel immer einzeilig: Schriftgröße an die Breite anpassen
	var fs := clampf((s.x * 0.86 - 170.0) / 7.2, 40.0, 92.0)
	title_l.add_theme_font_size_override("font_size", int(fs))
	emb.custom_minimum_size = Vector2.ONE * clampf(fs * 1.4, 64.0, 130.0)
	var tgt := 0.5
	if playing:
		tgt = 0.9 if t < 14.2 else 0.45
	bg_a = move_toward(bg_a, tgt, dt * 0.8)
	if not playing:
		var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() / 1000.0 * TAU / 2.4)
		gate_em.scale = Vector2(pulse, pulse)
		gate_l.modulate.a = 0.6 + 0.4 * cos(Time.get_ticks_msec() / 1000.0 * TAU / 1.6)
		return
	t += dt
	gate.modulate.a = maxf(0, gate.modulate.a - dt * 2)
	# Studio-Logo im Nebel
	var sp := (t - 0.1) / 3.3
	if sp > 0 and sp < 1:
		var a := clampf(sp / 0.3, 0, 1) if sp < 0.78 else 1.0 - (sp - 0.78) / 0.22
		studio.modulate.a = a
		var sc := lerpf(1.08, 1.0, clampf(sp / 0.3, 0, 1)) if sp < 0.78 else lerpf(1.0, 0.98, (sp - 0.78) / 0.22)
		studio.scale = Vector2(sc, sc)
		studio.pivot_offset = studio.size / 2
	else:
		studio.modulate.a = 0
	for i in 4:
		var l := lines[i]
		var r := _line_a(t, LINE_T[i][0], LINE_T[i][1])
		l.modulate.a = r.x
		l.size = Vector2(s.x * 0.84, 60)
		l.position = Vector2(s.x * 0.08, s.y * 0.42 + r.y)
	for c in drones:
		var t0: float = c.get_meta("t0")
		var p := (t - t0) / 3.4
		var fa := (t - 6.5) / 3.6
		c.modulate.a = clampf(minf(fa / 0.2, (1 - fa) / 0.2), 0, 1) if fa > 0 and fa < 1 else 0.0
		c.position = Vector2(lerpf(-0.15, 1.15, clampf(p, 0, 1)) * s.x, s.y * float(c.get_meta("y")))
		c.size = Vector2(80, 40)
		c.queue_redraw()
	var sh := clampf((t - 13.6) / 1.4, 0, 1)
	sh = sh * sh * (3 - 2 * sh)
	var sw := minf(s.x * 0.34, 280.0)
	shaft.size = Vector2(sw, s.y * sh)
	shaft.position = Vector2((s.x - sw) / 2, s.y * (1 - sh))
	var lp := clampf((t - 14.6) / 1.1, 0, 1)
	logo.modulate.a = lp
	logo.scale = Vector2.ONE * lerpf(0.9, 1.0, 1 - pow(1 - lp, 3))
	logo.pivot_offset = logo.size / 2
	if t > 14.6 and not _impact_done:
		_impact_done = true
		Sfx.play("impact")
	go2.modulate.a = 0.0 if t < 16 else clampf((t - 16) / 0.6, 0, 1) * (0.6 + 0.4 * cos((t - 16.6) * TAU / 1.6))
	skip_l.modulate.a = clampf((t - 1.2) / 0.6, 0, 1) * (0.0 if t > 16 else 1.0)
	skip_l.position = Vector2(s.x - skip_l.size.x - 18, s.y - 34)

func _input(e: InputEvent) -> void:
	if not visible or closing:
		return
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		go = true
	elif e is InputEventMouseButton and e.pressed:
		go = true
	elif e is InputEventScreenTouch and e.pressed:
		go = true
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START]:
		go = true
	if not go:
		return
	get_viewport().set_input_as_handled()
	if not playing:
		playing = true
		t = 0
		Sfx.music_start()
		Sfx.play("fog")
		return
	if t < 0.7:
		return
	close()

func close() -> void:
	closing = true
	closing_started.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func():
		visible = false
		closed.emit())
