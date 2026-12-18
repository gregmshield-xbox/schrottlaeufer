extends Control
## Anzeigen im Raid: Leben, Ausdauer, Infos, Symbolleiste unten links, Fadenkreuz, Markierungen, Minikarte, Touch-Knöpfe.

var raid  ## raid.gd
var hp_bar: ColorRect
var hp_bg: Panel
var st_bar: ColorRect
var st_bg: Panel
var pills := {}
var mini: Control  ## runde Minikarte: Rand, Symbole, eigener Pfeil (oben)
var mini_clip: Control  ## Kreis-Maske, schneidet die Karte rund
var mini_map: Control  ## Wände und Boden, gedreht mit der Blickrichtung
const MINI_R := 650.0  ## Spielwelt-Radius, den die Minikarte zeigt
var prompt: PanelContainer
var p_txt: Label
var p_bar: ColorRect
var pad_hud: PanelContainer
var vig: GradientTexture2D
var font: Font
var _fs := 0
var kit: Control  ## Symbolleiste unten links

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = UI.f_inter_b
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.32))
	g.add_point(0.55, Color(0, 0, 0, 0))
	vig = GradientTexture2D.new()
	vig.gradient = g
	vig.fill = GradientTexture2D.FILL_RADIAL
	vig.fill_from = Vector2(0.5, 0.5)
	vig.fill_to = Vector2(1.05, 1.05)
	var v := UI.vbox(5)
	v.position = Vector2(10, 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	hp_bg = _bar_bg(180, 12)
	v.add_child(hp_bg)
	hp_bar = _bar_fill(hp_bg, Data.C_OK)
	st_bg = _bar_bg(150, 7)
	v.add_child(st_bg)
	st_bar = _bar_fill(st_bg, Color("#f5c51a"))
	for k in ["heal", "st", "tor"]:
		var p := PanelContainer.new()
		p.theme_type_variation = "Pill"
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var r := UI.rich("", 13)
		r.fit_content = true
		r.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.custom_minimum_size.x = 10
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(r)
		v.add_child(p)
		pills[k] = r
	mini_clip = Control.new()
	mini_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	mini_clip.draw.connect(func(): mini_clip.draw_circle(mini_clip.size / 2, mini_clip.size.x / 2, Color("#0d0c0ae6")))
	add_child(mini_clip)
	mini_map = Control.new()
	mini_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_map.draw.connect(_draw_mini_map)
	mini_clip.add_child(mini_map)
	mini = Control.new()
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.draw.connect(_draw_mini)
	add_child(mini)
	kit = Control.new()
	kit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kit.size = Vector2(420, 86)
	kit.draw.connect(_draw_kit)
	add_child(kit)
	prompt = PanelContainer.new()
	prompt.theme_type_variation = "Pill"
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pv := UI.vbox(4)
	p_txt = UI.lbl("", "")
	p_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(p_txt)
	var pb := Panel.new()
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.custom_minimum_size = Vector2(340, 8)
	var sb := UI.box(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0, 4, 0)
	pb.add_theme_stylebox_override("panel", sb)
	p_bar = ColorRect.new()
	p_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_bar.color = Data.C_OK
	p_bar.size = Vector2(0, 8)
	pb.add_child(p_bar)
	pv.add_child(pb)
	prompt.add_child(pv)
	prompt.visible = false
	add_child(prompt)
	pad_hud = PanelContainer.new()
	pad_hud.theme_type_variation = "Pill"
	pad_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Steuerungsleiste oben: klein und zurückhaltend
	pad_hud.add_theme_stylebox_override("panel", UI.box(Color("#0d0c0a99"), Color("#ffffff14"), 1, 7, 1))
	var pl := UI.lbl("🎮 L3 Sprint · R3 Ducken · A Springen · LT Zielen · RT Feuer · LT+RB Markieren · B Heilen", "")
	pl.add_theme_font_size_override("font_size", 9)
	pl.add_theme_color_override("font_color", Color("#efe8dacc"))
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad_hud.add_child(pl)
	add_child(pad_hud)

func _bar_bg(w: float, h: float) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(w, h)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UI.box(Color(0, 0, 0, 0.5), Color(1, 1, 1, 0.19), 1, int(h / 2), 0)
	p.add_theme_stylebox_override("panel", s)
	p.clip_contents = true
	return p

func _bar_fill(bg: Panel, c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(r)
	return r

# ---------- Positionen der Touch-Knöpfe ----------
func _vs() -> Vector2:
	return get_viewport().get_visible_rect().size

func _by() -> float:
	return maxf(_vs().y * 0.38, 196.0)

func hb() -> Vector2:
	return Vector2(_vs().x - 34, _by())

func wb() -> Vector2:
	return Vector2(_vs().x - 34, _by() + 56)

func cb() -> Vector2:
	return Vector2(_vs().x - 34, _by() + 112)

func jb() -> Vector2:
	return Vector2(_vs().x - 34, _by() + 168)

func fbp() -> Vector2:
	return Vector2(_vs().x - 76, _vs().y - 74)

func show_fire() -> bool:
	return Data.S.af == false

# ---------- Infos ----------
func _process(_dt: float) -> void:
	if raid == null:
		return
	var vs := _vs()
	var small := Data.touch_dev
	var p = raid.p
	var w: Dictionary = raid.cur_w()
	mini.size = Vector2(110, 110) if small else Vector2(150, 150)
	# Karte unten rechts, rund
	mini.position = Vector2(vs.x - mini.size.x - 14, vs.y - mini.size.y - 14)
	mini_clip.size = mini.size
	mini_clip.position = mini.position
	mini_map.size = mini.size
	var hpw := 130.0 if small else 180.0
	hp_bg.custom_minimum_size.x = hpw
	hp_bar.size = Vector2(hpw * clampf(p.hp / p.mx, 0, 1), 12)
	hp_bar.color = Color("#5fe08a").lerp(Color.WHITE, 0.3 + 0.3 * sin(raid.t * 9.0)) if raid.heal_t > 0 else (Data.C_BAD if p.hp / p.mx < 0.3 else Data.C_OK)
	var stw: float = (110.0 if small else 150.0) * raid.sta_max / 100.0
	st_bg.custom_minimum_size.x = stw
	st_bar.size = Vector2(stw * raid.sta / raid.sta_max, 7)
	st_bar.color = (Data.C_BAD if sin(raid.t * 10) > 0 else Color("#aa3333")) if raid.exh else Color("#f5c51a")
	var fs := 11 if small else 13
	if fs != _fs:
		_fs = fs
		for k in pills:
			pills[k].add_theme_font_size_override("normal_font_size", fs)
			pills[k].add_theme_font_size_override("bold_font_size", fs)
	if raid.pvp:
		_setp("heal", "[b][color=#f5c51a]PvP[/color][/b]")
		var mk: int = raid.co.kills.get(Net.me, 0)
		_setp("st", "[b][color=#efe8da]⚔ %d %s[/color][/b]%s" % [mk, "Abschuss" if mk == 1 else "Abschüsse", " · [color=#5ad8ff]◆ du trägst das Senderteil[/color]" if raid.carry else ""])
	else:
		_setp("heal", "[b][color=#f5c51a]Stufe %d[/color][/b]" % Data.r_lvl())
	var st: Array = [["Unentdeckt", "#5ad8ff"], ["Verdacht", "#ffc21a"], ["Gejagt", "#ff8a2a"], ["Entdeckt!", "#ff3b2a"]][raid.stl]
	var hid: bool = p.crouch and raid.in_bush(p.x, p.y)
	var hidden: bool = hid and raid.stl == 0
	# Freigabe des Senderteils (nicht im PvP)
	var tor_on: bool = not raid.pvp and not raid.part_gone and raid.part_n != null
	pills["tor"].get_parent().visible = tor_on
	if tor_on:
		if raid.gate_open():
			_setp("tor", "[b][color=#5ad8ff]◆ Senderteil freigegeben · hol es dir![/color][/b]")
		else:
			_setp("tor", "[b][color=#f2a33a]◆ Aufgabe: %s[/color][/b]" % raid.auf.hud_txt())
	if not raid.pvp: _setp("st", "[b][color=%s]%s[/color][/b]%s" % ["#3db54a" if hidden else st[1], "Versteckt" if hidden else st[0], " · geduckt" if p.crouch else ""])
	kit.position = Vector2(12, vs.y - kit.size.y - 12)
	kit.queue_redraw()
	# Ausgang / Generator
	var L = raid.at
	if raid.co and raid.co.wait:
		prompt.visible = true
		p_txt.text = "Warte auf Mitspieler …"
		p_bar.size.x = 340 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0))
	elif raid.p.out > 0:
		prompt.visible = raid.nuke_t <= 0.0 and raid.emp_t <= 0.0
		var vw = raid.view_p()
		p_txt.text = ("Entkommen! " if raid.p.out == 1 else "Ausgeschieden. ") + ("Du siehst %s zu · wechseln: %s" % [vw.name, "A" if Sfx.pad_on else "Leertaste"] if vw != raid.p else "Warte auf das Ende des Raids …")
		p_bar.size.x = 0
	elif raid.pvp and raid.p.down:
		prompt.visible = true
		p_txt.text = "AUSGESCHALTET · du stehst in %d s woanders wieder auf · noch %d Leben" % [ceili(maxf(0.0, raid.co.respawn)), raid.co.lives_left(Net.me)]
		p_bar.size.x = 340 * clampf(1.0 - raid.co.respawn / Data.PVP_RESPAWN, 0.0, 1.0)
	elif raid.pvp and raid.co.safe_t > 0.0:
		prompt.visible = true
		p_txt.text = "Geschützt · noch %.1f s" % raid.co.safe_t
		p_bar.size.x = 340 * raid.co.safe_t / Data.PVP_SAFE
	elif raid.p.down:
		prompt.visible = true
		p_txt.text = "AM BODEN · ein Mitspieler kann dich aufrichten · %d s" % ceili(raid.co.bleed)
		p_bar.size.x = 340 * raid.co.bleed / raid.co.BLEED
	elif raid.rev_who != null and raid.rev_prog > 0.0:
		prompt.visible = true
		p_txt.text = "Du richtest %s auf …" % raid.rev_who.name
		p_bar.size.x = 340 * minf(1.0, raid.rev_prog / raid.co.REVIVE)
	elif L:
		prompt.visible = true
		if raid.avail(L):
			var n: float = raid.need(L)
			p_txt.text = "%s · %.1f s" % ["Notluke" if L.t == "luke" else "Aufzug " + L.n, maxf(0, n - L.prog)]
			p_bar.size.x = 340 * minf(1, L.prog / n)
		else:
			p_txt.text = raid.lock_txt(L)
			p_bar.size.x = 340 * (minf(1, raid.t / L.at) if L.t == "zeit" else 0.0)
	elif not raid.part_gone and raid.part_n != null and raid.part_prog > 0.0:
		prompt.visible = true
		p_txt.text = "Senderteil aufnehmen …"
		p_bar.size.x = 340 * minf(1.0, raid.part_prog / 1.5)
	elif raid.auf and raid.auf.prompt != "":
		prompt.visible = true
		p_txt.text = raid.auf.prompt
		p_bar.size.x = 340 * raid.auf.prompt_f
	elif not raid.pvp and not raid.part_gone and raid.part_n != null and not raid.gate_open() and raid.hyp(raid.part_p.x - p.x, raid.part_p.y - p.y) < 90:
		prompt.visible = true
		p_txt.text = "Senderteil gesperrt · erst die Aufgabe: " + raid.auf.hud_txt()
		p_bar.size.x = 0
	elif raid.win_near >= 0 and raid.vault_t <= 0.0:
		prompt.visible = true
		var wn: Dictionary = raid.wins[raid.win_near]
		var key := "A" if Sfx.pad_on else "Leertaste"
		var hoch: bool = raid.el > 30.0
		if wn.get("br", false):
			p_txt.text = "Über die Brüstung springen: %s · ABSTURZ!" % key
		else:
			p_txt.text = ("Aus dem Fenster springen: %s · ABSTURZ!" if hoch else "Durchs Fenster springen: %s") % key
		p_bar.size.x = 0
	elif raid.hyp(raid.gen.x - p.x, raid.gen.y - p.y) < 60 and not raid.strom().on:
		prompt.visible = true
		p_txt.text = "Generator startet …"
		p_bar.size.x = 340 * raid.gen.prog / 3.0
	else:
		prompt.visible = false
	if prompt.visible:
		prompt.reset_size()
		prompt.position = Vector2((vs.x - prompt.size.x) / 2, vs.y - prompt.size.y - 74)
	pad_hud.visible = Sfx.pad_on and not raid.over and not raid.paused and not small
	pad_hud.reset_size()
	pad_hud.position = Vector2((vs.x - pad_hud.size.x) / 2, 6)
	mini.queue_redraw()
	mini_map.queue_redraw()
	mini_clip.queue_redraw()

func _setp(k: String, txt: String) -> void:
	if pills[k].text != txt:
		pills[k].text = txt

static func mini_(a: int, b: int) -> int:
	return mini(a, b)

# ---------- Zeichnen ----------
func _txt(pos: Vector2, t: String, size: int, col: Color, shadow := true) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := pos - Vector2(w / 2, -size * 0.35)
	if shadow:
		draw_string(font, at + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, col.a))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _ring(c: Vector2, r: float, frac: float, col: Color, w: float) -> void:
	if frac <= 0:
		return
	draw_arc(c, r, -PI / 2, -PI / 2 + TAU * minf(1, frac), maxi(8, int(48 * frac)), col, w, true)

func _draw() -> void:
	if raid == null or raid.cam == null:
		return
	var R = raid
	var vs := _vs()
	var dt := minf(0.05, get_process_delta_time())
	var p = R.p
	var cx := vs / 2
	for c in R.crates:
		if c.prog > 0 and not c.open:
			var s: Dictionary = R.proj(c.x, 36, c.y)
			if s.ok:
				_ring(s.p, 20, c.prog / 0.7, Color.WHITE, 3)
	# Senderteil: Fortschrittsring beim Aufnehmen, sonst Markierung mit Entfernung über dem Sockel
	if not R.part_gone and R.part_n != null:
		var sp: Dictionary = R.proj(R.part_p.x, 150, R.part_p.y)
		if sp.ok:
			var lk: bool = not R.gate_open()
			var pc := Color("#f2a33a") if lk else Color("#5ad8ff")
			var pul := 0.75 + 0.25 * sin(R.t * 4.0)
			var dp := Vector2(sp.p)
			var dia := PackedVector2Array([dp + Vector2(0, -13), dp + Vector2(10, 0), dp + Vector2(0, 13), dp + Vector2(-10, 0)])
			draw_colored_polygon(dia, Color(pc, 0.85 * pul))
			draw_polyline(dia + PackedVector2Array([dia[0]]), Color(1, 1, 1, 0.8), 1.5)
			var dm: float = R.hyp(R.part_p.x - p.x, R.part_p.y - p.y) / 27.6
			if lk:
				_txt(dp + Vector2(0, 26), "SENDERTEIL GESPERRT · %d m" % int(dm), 14, pc)
				_txt(dp + Vector2(0, 44), Data.auf_stand(R.map_i, R.auf.save_pr()), 13, pc)
			else:
				_txt(dp + Vector2(0, 26), "SENDERTEIL · %d m" % int(dm), 14, pc)
		if R.part_prog > 0.0:
			var s2: Dictionary = R.proj(R.part_p.x, 40, R.part_p.y)
			if s2.ok:
				_ring(s2.p, 30, minf(1.0, R.part_prog / 1.5), Color("#5ad8ff"), 5)
	# Aufgabe: Stationen markieren (Raute, Name, Entfernung)
	if R.auf:
		# Namen nur am nächsten Ziel und in der Nähe, sonst nur die Raute (weniger Gedränge)
		var near_d := 1e9
		for mk in R.auf.marks():
			near_d = minf(near_d, R.hyp(mk[0] - p.x, mk[1] - p.y))
		for mk in R.auf.marks():
			var sm: Dictionary = R.proj(mk[0], 110, mk[1])
			if not sm.ok:
				continue
			var mp := Vector2(sm.p)
			var mc: Color = mk[3]
			var dia2 := PackedVector2Array([mp + Vector2(0, -9), mp + Vector2(7, 0), mp + Vector2(0, 9), mp + Vector2(-7, 0)])
			draw_colored_polygon(dia2, Color(mc, 0.85 * mc.a))
			draw_polyline(dia2 + PackedVector2Array([dia2[0]]), Color(1, 1, 1, 0.6 * mc.a), 1.2)
			var dd: float = R.hyp(mk[0] - p.x, mk[1] - p.y)
			if dd <= near_d + 1.0 or dd < 700.0:
				_txt(mp + Vector2(0, 22), "%s · %d m" % [mk[2], int(dd / 27.6)], 12, mc)
		if R.auf.prog > 0.0 and R.auf.prog_s != null and R.auf.prog_s.has("x"):
			var s3: Dictionary = R.proj(R.auf.prog_s.x, 40, R.auf.prog_s.y)
			if s3.ok:
				_ring(s3.p, 24, R.auf.prompt_f, Color("#f2c94c"), 4)
	# großes Banner nach dem Fund
	if R.part_banner > 0.0:
		var al := minf(1.0, R.part_banner / 0.6) * minf(1.0, (5.0 - R.part_banner) / 0.25)
		var by := vs.y * 0.24
		var bw := minf(vs.x * 0.7, 760.0)
		var bh := 96.0
		var bx := vs.x / 2 - bw / 2
		draw_rect(Rect2(bx, by, bw, bh), Color(0.03, 0.06, 0.08, 0.82 * al))
		draw_rect(Rect2(bx, by, bw, 4), Color(0.35, 0.85, 1.0, al))
		draw_rect(Rect2(bx, by + bh - 4, bw, 4), Color(0.35, 0.85, 1.0, al))
		var fl := 0.5 + 0.5 * sin(R.t * 10.0)
		_txt(Vector2(vs.x / 2, by + 34), "◆ SENDERTEIL GEFUNDEN ◆", 34, Color(Color("#5ad8ff").lerp(Color.WHITE, 0.35 * fl), al))
		_txt(Vector2(vs.x / 2, by + 72), ("%s · Bring es zu einem Ausgang! Die Wachen jagen dich." if R.carry else ("%s · Ein Gegner trägt es. Holt es euch!" if R.pvp else "%s · Dein Mitspieler trägt es. Gebt ihm Deckung!")) % Data.PARTS[R.map_i].n, 17, Color(0.94, 0.91, 0.85, al))
	# Banner, sobald das Senderteil freigegeben ist
	if R.gate_banner > 0.0 and R.part_banner <= 0.0:
		var al := minf(1.0, R.gate_banner / 0.6) * minf(1.0, (5.0 - R.gate_banner) / 0.25)
		var by := vs.y * 0.24
		var bw := minf(vs.x * 0.7, 760.0)
		var bh := 96.0
		var bx := vs.x / 2 - bw / 2
		draw_rect(Rect2(bx, by, bw, bh), Color(0.03, 0.06, 0.08, 0.82 * al))
		draw_rect(Rect2(bx, by, bw, 4), Color(0.35, 0.85, 1.0, al))
		draw_rect(Rect2(bx, by + bh - 4, bw, 4), Color(0.35, 0.85, 1.0, al))
		var fl := 0.5 + 0.5 * sin(R.t * 10.0)
		_txt(Vector2(vs.x / 2, by + 34), "◆ SENDERTEIL FREIGEGEBEN ◆", 34, Color(Color("#5ad8ff").lerp(Color.WHITE, 0.35 * fl), al))
		_txt(Vector2(vs.x / 2, by + 72), "%s · Jetzt kannst du es in der Mitte des Gebiets einsammeln." % Data.PARTS[R.map_i].n, 17, Color(0.94, 0.91, 0.85, al))
	if not R.strom().on and R.gen.prog > 0:
		var s: Dictionary = R.proj(R.gen.x, 55, R.gen.y)
		if s.ok:
			_ring(s.p, 26, R.gen.prog / 3.0, Data.C_WARN, 5)
	# Countdown bis zum Bombenabwurf (PvP: bis zum Rundenende): unten in der Mitte
	if R.nuke_t <= 0.0 and not R.over:
		var left: float = maxf(0.0, (Data.PVP_T if R.pvp else Data.RAID_T) - R.t)
		var tc := Color("#efe8da") if left > 120.0 else (Color("#f2c94c") if left > 60.0 else Color("#ff4a3a"))
		var blink := left <= 60.0 and int(R.t * 2.0) % 2 == 0
		var ts := "%s %d:%02d" % ["⚔" if R.pvp else "☢", int(ceil(left)) / 60, int(ceil(left)) % 60]
		var fs := 26
		var tw := font.get_string_size(ts, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var box := Rect2(vs.x / 2 - tw / 2 - 16, vs.y - fs - 16 - 12, tw + 32, fs + 16)
		draw_rect(box, Color(0.05, 0.043, 0.035, 0.72))
		draw_rect(box, Color(tc, 0.85 if blink else 0.45), false, 2.0)
		_txt(Vector2(vs.x / 2, box.position.y + (fs + 16) / 2.0 - 2), ts, fs, Color(tc, 1.0 if not blink or left > 60.0 else 0.75))
	# Infotafel zum markierten Ziel
	if R.scan_t > 0.0 and not R.scan_info.is_empty():
		var al := minf(1.0, R.scan_t / 0.4)
		var lines: Array = R.scan_info.lines
		var bw := minf(_vs().x * 0.36, 340.0)
		var bh := 32.0 + lines.size() * 16.0
		var bp := Vector2(18, 300)
		var col: Color = R.scan_info.col
		draw_rect(Rect2(bp, Vector2(bw, bh)), Color(0.07, 0.06, 0.05, 0.86 * al))
		draw_rect(Rect2(bp, Vector2(4, bh)), Color(col, al))
		draw_rect(Rect2(bp, Vector2(bw, bh)), Color(col, 0.5 * al), false, 1.0)
		draw_string(font, bp + Vector2(14, 21), String(R.scan_info.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(col, al))
		for i in lines.size():
			draw_string(font, bp + Vector2(14, 40 + i * 16), String(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, bw - 20, 11, Color(0.92, 0.89, 0.82, al))
	# Lebensbalken des Koloss oben, sobald er kämpft oder getroffen ist
	for e in R.en:
		if e.t == "b" and e.hp > 0 and (e.st == "hunt" or e.hp < e.mx):
			var bw := minf(_vs().x * 0.42, 520.0)
			var bp := Vector2(_vs().x / 2 - bw / 2, 26)
			draw_rect(Rect2(bp - Vector2(3, 3), Vector2(bw + 6, 17)), Color(0, 0, 0, 0.72))
			draw_rect(Rect2(bp, Vector2(bw * e.hp / e.mx, 11)), Data.C_BAD)
			_txt(Vector2(_vs().x / 2, bp.y + 30), "KOLOSS", 17, Color("#f5c51a"))
			break
	for e in R.en:
		if e.hp < e.mx:
			var s: Dictionary = R.proj(e.x, e.h + R.top_h(e) - 4, e.y)
			if s.ok and e.t != "b":
				draw_rect(Rect2(s.p.x - 20, s.p.y, 40, 5), Color(0, 0, 0, 0.67))
				draw_rect(Rect2(s.p.x - 20, s.p.y, 40 * e.hp / e.mx, 5), Data.C_BAD)
	for e in R.en:
		if e.aw < 0.05 and e.st == "patrol":
			continue
		var s: Dictionary = R.proj(e.x, e.h + R.top_h(e), e.y)
		if not s.ok:
			continue
		var hn: bool = e.st == "hunt"
		var col := Color("#ff3b2a") if hn else Color("#ffc21a")
		draw_circle(s.p, 12, Color(0, 0, 0, 0.67))
		_ring(s.p, 12, 1.0 if hn else e.aw, col, 3)
		_txt(s.p, "!" if hn else "?", 15, col, false)
	for f in R.fxl:
		var s: Dictionary = R.proj(f.x, 60, f.y)
		if s.ok:
			var c: Color = f.col
			c.a = minf(1, f.life)
			_txt(s.p, f.txt, 16, c)
	# Schadenszahlen
	for n in R.dnum:
		var s: Dictionary = R.proj(n.x, n.h, n.y)
		if s.ok:
			var c: Color = n.col
			c.a = minf(1.0, n.life * 2.5)
			var pop := 1.0 + maxf(0.0, n.life - 0.6) * 3.0
			_txt(s.p, n.txt, roundi(13.0 * pop), c)
	if R.pvp:
		_draw_pvp()
	elif R.co:
		_draw_mates()
	# Treffer-Richtung
	var rr := minf(vs.x, vs.y) * 0.3
	var keep := []
	for q in R.dmg_list:
		q.t -= dt
		if q.t > 0:
			keep.append(q)
			var a: float = atan2(q.y - p.y, q.x - p.x) - p.ang - PI / 2
			var al := minf(1, q.t / 0.8)
			var col := Color(1, 0.165, 0.1, al)
			draw_arc(cx, rr, a - 0.32, a + 0.32, 16, col, 10, true)
			var tp := cx + Vector2(cos(a), sin(a)) * (rr + 16)
			draw_colored_polygon(PackedVector2Array([tp + Vector2(cos(a), sin(a)) * 14, tp + Vector2(cos(a + 2.3), sin(a + 2.3)) * 10, tp + Vector2(cos(a - 2.3), sin(a - 2.3)) * 10]), col)
	R.dmg_list = keep
	if R.dmg_f > 0:
		R.dmg_f -= dt
	for e in R.en + R.hu:
		if e.mark <= 0 or e.hp <= 0:
			continue
		e.mark -= dt
		var s: Dictionary = R.proj(e.x, (e.h if e.t != "h" else 48.0) + (26.0 if e.t == "h" else R.top_h(e) + 8.0), e.y)
		if not s.ok:
			continue
		var col := Color(1, 0.165, 0.1, minf(1, e.mark))
		var sp: Vector2 = s.p
		draw_colored_polygon(PackedVector2Array([sp + Vector2(0, 12), sp + Vector2(-10, -6), sp + Vector2(10, -6)]), col)
		draw_arc(sp + Vector2(0, 30), 24, 0, TAU, 32, col, 2, true)
	if R.hm > 0 or R.hm_k > 0:
		var k: bool = R.hm_k > 0
		var z := 13.0 if k else 9.0
		var g2 := 5.0
		var col := Color("#ff3b2a") if k else Color.WHITE
		for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			draw_line(cx + d * g2, cx + d * (g2 + z), col, 3.5 if k else 2.5, true)
		R.hm -= dt
		R.hm_k -= dt
	if R.aa_t:
		var at = R.aa_t
		var ah := 34.0
		if at.get("t") != null:
			ah = 34.0 if at.t == "h" else at.h
		elif at.get("jz") != null:
			ah = 34.0 + at.jz + at.el   # PvP: anderer Spieler
		var s: Dictionary = R.proj(at.x, ah, at.y)
		if s.ok:
			var z := 16.0
			var col := Color("#ff5a2a")
			for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var sp: Vector2 = s.p
				draw_polyline(PackedVector2Array([sp + Vector2(d.x * z, d.y * (z - 7)), sp + d * z, sp + Vector2(d.x * (z - 7), d.y * z)]), col, 2.5, true)
	# Fadenkreuz
	if not p.act():
		return
	var lock: bool = R.aim_lock
	var ccol := Color("#ff5a2a") if lock else Color(1, 1, 1, 0.94)
	var g3: float = 5 - 2 * R.ads
	var l2: float = 14 - 5 * R.ads
	for q in [[-l2, 0, -g3, 0], [g3, 0, l2, 0], [0, -l2, 0, -g3], [0, g3, 0, l2]]:
		draw_line(cx + Vector2(q[0], q[1]), cx + Vector2(q[2], q[3]), ccol, 2, true)
	if R.ads > 0.05:
		var c2 := ccol
		c2.a *= R.ads
		draw_arc(cx, 20, 0, TAU, 40, c2, 2, true)
		draw_circle(cx, 1.8, c2)
	if R.cur_w().id == "sn" and R.ads > 0.6:
		var r := minf(vs.x, vs.y) * 0.42
		var al := minf(1, (R.ads - 0.6) * 3)
		var bk := Color(0.02, 0.02, 0.02, al)
		var pts := PackedVector2Array()
		for i in 65:
			var a := TAU * i / 64.0
			pts.append(cx + Vector2(cos(a), sin(a)) * r)
		draw_rect(Rect2(0, 0, cx.x - r + 1, vs.y), bk)
		draw_rect(Rect2(cx.x + r - 1, 0, vs.x - cx.x - r + 1, vs.y), bk)
		var thick := r * 0.6
		draw_arc(cx, r + thick / 2, 0, TAU, 96, bk, thick + 2, true)
		var lc := Color(0, 0, 0, al)
		draw_line(Vector2(cx.x - r, cx.y), Vector2(cx.x - 8, cx.y), lc, 2)
		draw_line(Vector2(cx.x + 8, cx.y), Vector2(cx.x + r, cx.y), lc, 2)
		draw_line(Vector2(cx.x, cx.y + 8), Vector2(cx.x, cx.y + r), lc, 2)
	if R.heal_t > 0:
		var hk := 0.45 + 0.25 * sin(R.t * 9.0)
		draw_rect(Rect2(5, 5, vs.x - 10, vs.y - 10), Color(0.33, 0.9, 0.45, hk), false, 10)
		_txt(Vector2(vs.x / 2, vs.y * 0.68), "✚ HEILT", 18, Color(0.45, 1.0, 0.55, 0.9))
	# Touch
	if R.touch_ui():
		if show_fire():
			var f := fbp()
			var on: bool = R.am != null and R.am.fire
			draw_circle(f, 36, Color(1, 0.54, 0.16, 0.73 if on else 0.27))
			draw_arc(f, 36, 0, TAU, 40, Color("#ff8a2a"), 2, true)
			_txt(f, "Feuer", 13, Color.WHITE, false)
		var btns := [[hb(), "✚%d" % R.heals, R.heal_t > 0], [cb(), "⤓", p.crouch], [jb(), "⤒", R.jz > 0.0]]
		if R.slots.size() > 1:
			btns.append([wb(), "⇄", false])
		for b in btns:
			draw_circle(b[0], 24, Color(0.247, 0.816, 0.722, 0.67) if b[2] else Color(0.05, 0.047, 0.04, 0.47))
			draw_arc(b[0], 24, 0, TAU, 32, Color(1, 1, 1, 0.33), 1.5, true)
			_txt(b[0], b[1], 15, Color.WHITE, false)
		if R.t < 6:
			var al := minf(1, (6 - R.t) / 1.5)
			var tip := "Links laufen · rechts ziehen = umsehen · tippen = schießen" if Data.S.af == false else "Links laufen · rechts ziehen = umsehen · Feuer automatisch auf Ziele"
			var tw := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 24
			draw_rect(Rect2(vs.x / 2 - tw / 2, vs.y - 104, tw, 30), Color(0.05, 0.047, 0.04, 0.8 * al))
			_txt(Vector2(vs.x / 2, vs.y - 89), tip, 13, Color(1, 1, 1, al), false)
	for o in [R.mv, R.am]:
		if o and not o.fire:
			var oc := Vector2(o.ox, o.oy)
			draw_arc(oc, 55, 0, TAU, 48, Color(1, 1, 1, 0.38), 3, true)
			var d := Vector2(o.x, o.y) - oc
			if d.length() > 55:
				d = d.normalized() * 55
			draw_circle(oc + d, 24, Color(1, 0.54, 0.16, 0.53) if o == R.am else Color(1, 1, 1, 0.4))

## Mitspieler: Name und Leben über dem Kopf, dazu eine Liste am linken Rand
func _draw_mates() -> void:
	var R = raid
	var i := 0
	for q in R.co.mates:
		var c: Color = R.co.col(q.slot)
		var y := 190.0 + i * 30.0
		i += 1
		draw_rect(Rect2(10, y, 168, 26), Color(0.05, 0.043, 0.035, 0.72))
		draw_rect(Rect2(10, y, 4, 26), c)
		var st: String = {1: "entkommen", 2: "ausgeschieden"}.get(q.out, "AM BODEN" if q.down else "")
		draw_string(font, Vector2(20, y + 13), q.name + (" ◆" if q.part and q.out == 0 else ""), HORIZONTAL_ALIGNMENT_LEFT, 100, 12, Color.WHITE if q.out == 0 else Data.C_MUTE)
		if st != "":
			draw_string(font, Vector2(20, y + 23), st, HORIZONTAL_ALIGNMENT_LEFT, 150, 9, Data.C_BAD if q.down else Data.C_MUTE)
		else:
			draw_rect(Rect2(20, y + 18, 120, 4), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(20, y + 18, 120 * clampf(q.hp / q.mx, 0, 1), 4), Data.C_BAD if q.hp / q.mx < 0.3 else Data.C_OK)
		if q.out == 0:
			draw_string(font, Vector2(130, y + 13), "%d m" % int(R.dist_p(q) / 27.6), HORIZONTAL_ALIGNMENT_RIGHT, 42, 10, Data.C_MUTE)
		if q.out > 0 or q == R.view_p():
			continue
		var s: Dictionary = R.proj(q.x, 70.0 + q.el + q.jz if not q.down else 34.0 + q.el, q.y)
		if not s.ok:
			continue
		_txt(s.p, ("✚ " if q.down else "") + q.name, 14, Data.C_BAD if q.down else c)
		if q.down:
			_ring(s.p + Vector2(0, 26), 14, 0.5 + 0.5 * sin(R.t * 5.0), Data.C_BAD, 3)

## PvP: Rangliste links, Namen über Gegnern nur bei freier Sicht, Abschussmeldungen oben rechts
func _draw_pvp() -> void:
	var R = raid
	var co = R.co
	var rows: Array = co.pvp_rows()
	var y := 190.0
	draw_rect(Rect2(10, y - 22, 168, 20), Color(0.05, 0.043, 0.035, 0.72))
	draw_string(font, Vector2(18, y - 8), "PvP · Senderteil rausbringen", HORIZONTAL_ALIGNMENT_LEFT, 160, 11, Color("#f2c94c"))
	for r in rows:
		var q = co.all_p.get(r.id)
		if q == null:
			continue
		var c: Color = co.col(q.slot)
		var me: bool = q == R.p
		draw_rect(Rect2(10, y, 168, 24), Color(0.12, 0.1, 0.07, 0.85) if me else Color(0.05, 0.043, 0.035, 0.72))
		draw_rect(Rect2(10, y, 4, 24), c)
		var st: String = ((" ◆" if q.part else "") + " " + "♥".repeat(co.lives_left(q.id))) if q.out == 0 else (" (entkommen)" if q.out == 1 else " (raus)")
		draw_string(font, Vector2(20, y + 16), String(q.name) + st, HORIZONTAL_ALIGNMENT_LEFT, 100, 12, Color.WHITE if q.out == 0 and not q.down else Data.C_MUTE)
		draw_string(font, Vector2(120, y + 16), "%d / %d" % [r.k, r.d], HORIZONTAL_ALIGNMENT_RIGHT, 52, 12, Color("#f2c94c") if me else Color.WHITE)
		y += 27.0
	draw_string(font, Vector2(14, y + 10), "Abschüsse / gefallen", HORIZONTAL_ALIGNMENT_LEFT, 160, 9, Data.C_MUTE)
	# Namen über den anderen Spielern: nur wenn man sie wirklich sieht
	var cam: Vector3 = R.cam.global_position
	for q in co.mates:
		if q.out > 0 or q.down:
			continue
		var top: float = 70.0 + q.el + q.jz
		if R.dist_p(q) > 1400.0 or not R.los(cam.x, cam.z, cam.y - R.gh(cam.x, cam.z), q.x, q.y, 50.0 + q.el + q.jz):
			continue
		var s: Dictionary = R.proj(q.x, top, q.y)
		if not s.ok:
			continue
		_txt(s.p, q.name, 13, co.col(q.slot))
	# Abschussmeldungen
	var dt := minf(0.05, get_process_delta_time())
	var vs := _vs()
	var fy := 70.0
	var keep := []
	for f in co.feed:
		f.t -= dt
		if f.t <= 0.0:
			continue
		keep.append(f)
		var al := minf(1.0, f.t)
		var tw := font.get_string_size(f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_rect(Rect2(vs.x - tw - 30, fy - 15, tw + 18, 22), Color(0.05, 0.043, 0.035, 0.7 * al))
		draw_string(font, Vector2(vs.x - tw - 21, fy), f.txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.94, 0.91, 0.85, al))
		fy += 26.0
	co.feed = keep

## Minikarte: Spieler in der Mitte, Blickrichtung zeigt immer nach oben (wie die Figur im Spiel).
## Welt (x, y) -> Karte: um den Spieler verschieben, so drehen, dass p.ang nach oben zeigt, verkleinern.
func mini_rot() -> float:
	return -PI / 2 - raid.p.ang

func mini_pt(x: float, y: float, clamp_edge := false) -> Vector2:
	var sz := mini.size.x
	var r := sz / 2
	var v := (Vector2(x - raid.p.x, y - raid.p.y) * (r / MINI_R)).rotated(mini_rot())
	if clamp_edge and v.length() > r - 14:
		v = v.normalized() * (r - 14)
	return Vector2(r, r) + v

func _draw_mini_map() -> void:
	var R = raid
	if R == null:
		return
	var c := mini_map
	var sz := mini.size.x
	var r := sz / 2
	var s := r / MINI_R
	var rot := mini_rot()
	c.draw_set_transform(Vector2(r, r) - (Vector2(R.p.x, R.p.y) * s).rotated(rot), rot, Vector2(s, s))
	# Kartenrand
	c.draw_rect(Rect2(0, 0, R.W, R.W), Color(1, 1, 1, 0.06))
	for w in R.walls:
		if w.prop:
			continue
		if absf(w.x + w.w / 2 - R.p.x) > MINI_R + w.w or absf(w.y + w.h / 2 - R.p.y) > MINI_R + w.h:
			continue
		c.draw_rect(Rect2(w.x, w.y, maxf(1.0 / s, w.w), maxf(1.0 / s, w.h)), Color("#8a7458") if w.car else Color("#7a7060"))
	c.draw_set_transform(Vector2.ZERO)

func _draw_mini() -> void:
	var R = raid
	var sz := mini.size.x
	var r := sz / 2
	var c := mini
	var cc := Vector2(r, r)
	var k := sz / 270.0
	# Rand
	c.draw_arc(cc, r - 1, 0, TAU, 64, Color(1, 1, 1, 0.22), 2.0, true)
	# Norden am Rand, dreht sich mit
	var nd := Vector2(0, -1).rotated(mini_rot())
	var np := cc + nd * (r - 1)
	c.draw_circle(np, 8, Color("#0d0c0a"))
	c.draw_arc(np, 8, 0, TAU, 20, Color(1, 1, 1, 0.3), 1.0, true)
	var nw := UI.f_chakra.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	c.draw_string(UI.f_chakra, np + Vector2(-nw / 2, 4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff5a4d"))
	for L in R.lifts:
		var ok: bool = R.avail(L)
		var col := Data.C_OK if ok else (Data.C_WARN if L.t == "zeit" else Color("#6b655a"))
		var pp := mini_pt(L.x, L.y, true)
		c.draw_circle(pp, 15 * k, col)
		var fs := int(26 * k)
		var tw := UI.f_chakra.get_string_size(L.n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		c.draw_string(UI.f_chakra, pp + Vector2(-tw / 2, fs * 0.36), L.n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#13120f"))
	var on: bool = R.strom().on
	var gp := mini_pt(R.gen.x, R.gen.y, true)
	if true:
		c.draw_rect(Rect2(gp.x - 7 * k, gp.y - 7 * k, 14 * k, 14 * k), Data.C_WARN if on else Color("#6b655a"))
	# Senderteil: pulsierende Raute
	if not R.part_gone and R.part_n != null:
		var q := mini_pt(R.part_p.x, R.part_p.y, true)
		var rs := (17.0 + 4.0 * sin(R.t * 5.0)) * k
		var mc := Color("#5ad8ff") if R.gate_open() else Color("#f2a33a")
		c.draw_circle(q, rs * 1.5, Color(mc, 0.18))
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -rs), q + Vector2(rs * 0.75, 0), q + Vector2(0, rs), q + Vector2(-rs * 0.75, 0)]), mc)
	if R.auf:
		for mk in R.auf.marks():
			var mq := mini_pt(mk[0], mk[1], true)
			var ms := 9.0 * k
			c.draw_colored_polygon(PackedVector2Array([mq + Vector2(0, -ms), mq + Vector2(ms * 0.75, 0), mq + Vector2(0, ms), mq + Vector2(-ms * 0.75, 0)]), mk[3])
	var p = R.p
	var rot := mini_rot()
	for h in R.hu:
		if h.hp <= 0:
			continue
		if not h.rev and R.dist_p(h) > 450:
			continue
		var hp := mini_pt(h.x, h.y)
		if hp.distance_to(cc) > r - 4:
			continue
		var col := (Color("#5fe08a") if h.disp == "freund" else Data.C_BAD) if h.rev else Color("#d8d2c4")
		c.draw_circle(hp, 7 * k, col)
	if R.pvp:
		# PvP: nur wer das Senderteil trägt, ist auf der Karte zu sehen
		for q in R.co.mates:
			if q.out == 0 and q.part and not q.down:
				var mp2 := mini_pt(q.x, q.y, true)
				var rs2 := (14.0 + 4.0 * sin(R.t * 6.0)) * k
				c.draw_colored_polygon(PackedVector2Array([mp2 + Vector2(0, -rs2), mp2 + Vector2(rs2 * 0.75, 0), mp2 + Vector2(0, rs2), mp2 + Vector2(-rs2 * 0.75, 0)]), Data.C_BAD)
	if R.co and not R.pvp:
		for q in R.co.mates:
			if q.out == 0:
				var mp := mini_pt(q.x, q.y, true)
				var qc: Color = R.co.col(q.slot)
				c.draw_line(mp, mp + Vector2(cos(q.ang), sin(q.ang)).rotated(rot) * 22 * k, qc, 4 * k)
				c.draw_circle(mp, (11 if q.down and int(R.t * 4.0) % 2 == 0 else 8) * k, Data.C_BAD if q.down else qc)
	# Spieler: Pfeil in der Mitte, zeigt immer nach oben = Blickrichtung
	var a := 14.0 * k * 1.6
	c.draw_colored_polygon(PackedVector2Array([cc + Vector2(0, -a), cc + Vector2(a * 0.7, a * 0.75), cc + Vector2(0, a * 0.35), cc + Vector2(-a * 0.7, a * 0.75)]), Color("#ff8a2a"))


# ---------- Symbolleiste unten links: Tasche, Munition, Verbände, Schlüssel ----------
const K_INK := Color("#efe8da")
const K_MUTE := Color("#a89f8c")
const K_OK := Color("#3fd0b8")
const K_MAT := {"s": Color("#b9b2a4"), "e": Color("#5ad8ff"), "k": Color("#ff9a3a")}

func _kt(c: Control, pos: Vector2, t: String, size: int, col: Color) -> float:
	c.draw_string(font, pos + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8 * col.a))
	c.draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _tile(c: Control, r: Rect2) -> void:
	var sb := UI.box(Color("#0d0c0acc"), Color("#ffffff20"), 1, 9, 0)
	c.draw_style_box(sb, r)

func _ico_bag(c: Control, o: Vector2, col: Color) -> void:
	# Rucksack: Tragegriff, Körper, Deckel, Außentasche
	c.draw_arc(o + Vector2(0, -8), 4, PI, TAU, 10, col, 2.0, true)
	c.draw_style_box(UI.box(col, Color(0, 0, 0, 0), 0, 4, 0), Rect2(o + Vector2(-9, -8), Vector2(18, 19)))
	c.draw_style_box(UI.box(col.darkened(0.3), Color(0, 0, 0, 0), 0, 3, 0), Rect2(o + Vector2(-9, -8), Vector2(18, 7)))
	c.draw_style_box(UI.box(col.darkened(0.3), Color(0, 0, 0, 0), 0, 2, 0), Rect2(o + Vector2(-5, 3), Vector2(10, 6)))

func _ico_mat(c: Control, o: Vector2, k: String) -> void:
	var col: Color = K_MAT[k]
	match k:
		"s":  # Zahnrad
			for i in 8:
				var a := i * TAU / 8.0
				c.draw_line(o, o + Vector2(cos(a), sin(a)) * 7.5, col, 3.0, true)
			c.draw_circle(o, 5.5, col)
			c.draw_circle(o, 2.2, Color("#0d0c0a"))
		"e":  # Chip
			for i in 3:
				var d := -3.0 + i * 3.0
				c.draw_line(o + Vector2(d, -8), o + Vector2(d, 8), col, 1.2)
				c.draw_line(o + Vector2(-8, d), o + Vector2(8, d), col, 1.2)
			c.draw_rect(Rect2(o - Vector2(5, 5), Vector2(10, 10)), col, true)
			c.draw_rect(Rect2(o - Vector2(2, 2), Vector2(4, 4)), Color("#0d0c0a"), true)
		"k":  # Glutkern
			c.draw_circle(o, 8.0, Color(col, 0.25))
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -7), o + Vector2(5.5, 0), o + Vector2(0, 7), o + Vector2(-5.5, 0)]), col)
			c.draw_circle(o, 1.8, Color("#fff3c0"))

func _ico_ammo(c: Control, o: Vector2, col: Color) -> void:
	for i in 3:
		var x := o.x - 7 + i * 7
		c.draw_rect(Rect2(Vector2(x - 2.5, o.y - 3), Vector2(5, 12)), col, true)
		c.draw_circle(Vector2(x, o.y - 3), 2.5, col)
		c.draw_rect(Rect2(Vector2(x - 2.5, o.y + 6), Vector2(5, 2)), col.darkened(0.4), true)

func _ico_med(c: Control, o: Vector2, col: Color) -> void:
	c.draw_rect(Rect2(o - Vector2(10, 7), Vector2(20, 14)), col.darkened(0.55), true)
	c.draw_rect(Rect2(o - Vector2(2.5, 6), Vector2(5, 12)), col, true)
	c.draw_rect(Rect2(o - Vector2(6, 2.5), Vector2(12, 5)), col, true)

func _ico_key(c: Control, o: Vector2, col: Color) -> void:
	c.draw_arc(o + Vector2(-6, 0), 4.5, 0, TAU, 16, col, 2.5, true)
	c.draw_line(o + Vector2(-1.5, 0), o + Vector2(10, 0), col, 2.5)
	c.draw_line(o + Vector2(6, 0), o + Vector2(6, 4.5), col, 2.5)
	c.draw_line(o + Vector2(9.5, 0), o + Vector2(9.5, 4), col, 2.5)

func _kw(t: String, size: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## Je Stoff [Kürzel, gefunden im Raid]
func tasche_info() -> Array:
	var out := []
	for k in Data.MAT:
		out.append([k, int(raid.pouch[k])])
	return out

func _draw_kit() -> void:
	if raid == null:
		return
	var c := kit
	var h := 40.0  # Höhe einer Zeile; oben Tasche, darunter Munition, Verband, Schlüssel
	var ty := h / 2 + 6
	var x := 0.0
	# Tasche: je Stoff, was du in diesem Raid gefunden hast
	var parts := tasche_info()
	var w := 40.0
	for pa in parts:
		w += 24.0 + _kw(str(pa[1]), 16) + 12
	_tile(c, Rect2(x, 0, w, h))
	_ico_bag(c, Vector2(x + 20, h / 2), K_INK)
	var tx := x + 40
	for pa in parts:
		_ico_mat(c, Vector2(tx + 9, h / 2), pa[0])
		var a := _kt(c, Vector2(tx + 22, ty), str(pa[1]), 16, K_INK)
		tx += 24.0 + a + 12
	if raid.carry:
		_kt(c, Vector2(4, -8), "◆ Senderteil", 13, Color("#5ad8ff") if int(raid.t * 2.0) % 2 == 0 else Color("#a8ecff"))
	x = 0.0
	c.draw_set_transform(Vector2(0, h + 6))
	# Munition: Magazin / Vorrat, dahinter klein die Waffe
	var wp: Dictionary = raid.cur_w()
	var rel: bool = raid.rel_t > 0
	var am: int = raid.ammo[wp.id]
	var pool: int = raid.pool_of(wp)
	var wn: String = "lädt …" if rel else wp.n.split(" ")[0]
	var aw := 40.0 + _kw("%d/%d" % [am, pool], 16) + 8 + _kw(wn, 11) + 12
	_tile(c, Rect2(x, 0, aw, h))
	_ico_ammo(c, Vector2(x + 20, h / 2 - 2), Color("#f2c94c") if not rel else Color("#f2c94c", 0.4 + 0.4 * sin(raid.t * 12)))
	var a2 := _kt(c, Vector2(x + 38, ty), str(am), 16, K_INK if am else Color("#ff5a4d"))
	a2 += _kt(c, Vector2(x + 38 + a2, ty), "/%d" % pool, 16, K_MUTE if pool else Color("#ff5a4d"))
	_kt(c, Vector2(x + 38 + a2 + 8, ty - 1), wn, 11, Color("#f2c94c") if rel else K_MUTE)
	x += aw + 6
	# Verbände
	var mt := "%d" % raid.heals
	var mw := 40.0 + _kw(mt, 16) + 12
	_tile(c, Rect2(x, 0, mw, h))
	_ico_med(c, Vector2(x + 20, h / 2), Color("#5fe08a") if raid.heal_t > 0 else K_OK)
	_kt(c, Vector2(x + 38, ty), mt, 16, K_INK if raid.heals else Color("#ff5a4d"))
	x += mw + 6
	# Schlüssel: nur hell, wenn du einen hast
	_tile(c, Rect2(x, 0, 40, h))
	_ico_key(c, Vector2(x + 20, h / 2 - 1), Color("#f5c51a") if raid.has_key else Color(1, 1, 1, 0.16))
	c.draw_set_transform(Vector2.ZERO)
