class_name UI
extends RefCounted
## Gemeinsame Bausteine für Menüs: Schriften, Theme, Karten, Knöpfe.

static var f_inter: FontVariation
static var f_inter_b: FontVariation
static var f_bar: FontFile
static var f_bar_b: FontFile
static var f_bar_x: FontFile
static var f_stencil: FontVariation
static var f_chakra: FontFile
static var theme: Theme
static var focus_box: StyleBoxFlat
static var no_focus := StyleBoxEmpty.new()

static func fonts() -> void:
	if f_inter:
		return
	var inter: FontFile = load("res://assets/fonts/Inter.ttf")
	f_inter = FontVariation.new()
	f_inter.base_font = inter
	f_inter.variation_opentype = {"wght": 400}
	f_inter_b = FontVariation.new()
	f_inter_b.base_font = inter
	f_inter_b.variation_opentype = {"wght": 600}
	f_bar = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	f_bar_b = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	f_bar_x = load("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
	f_stencil = FontVariation.new()
	f_stencil.base_font = load("res://assets/fonts/BigShouldersStencilDisplay.ttf")
	f_stencil.variation_opentype = {"wght": 800}
	f_chakra = load("res://assets/fonts/ChakraPetch-Bold.ttf")

static func box(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 6, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + 4
	s.content_margin_right = pad + 4
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.anti_aliasing = true
	return s

static func make_theme() -> Theme:
	fonts()
	var t := Theme.new()
	t.default_font = f_inter
	t.default_font_size = 15
	t.set_color("font_color", "Label", Data.C_INK)
	# Knöpfe
	var n := box(Color("#241f1a"), Data.C_LINE, 1, 3, 6)
	var hv := box(Color("#2e2720"), Data.C_LINE, 1, 3, 6)
	var pr := box(Color("#382e23"), Data.C_ACC, 1, 3, 6)
	var ds := box(Color("#241f1a99"), Color("#3d332899"), 1, 3, 6)
	# Auswahl mit dem Controller: heller Rahmen, leichte Füllung, Leuchten (pulsiert, siehe pulse)
	focus_box = StyleBoxFlat.new()
	focus_box.draw_center = true
	focus_box.bg_color = Color(1.0, 0.86, 0.55, 0.16)
	focus_box.border_color = Color("#fff1cf")
	focus_box.set_border_width_all(3)
	focus_box.set_corner_radius_all(5)
	focus_box.shadow_color = Color(1.0, 0.7, 0.25, 0.55)
	focus_box.shadow_size = 12
	focus_box.anti_aliasing = true
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		focus_box.set_expand_margin(side, 4)
	for st in [["normal", n], ["hover", hv], ["pressed", pr], ["disabled", ds], ["focus", focus_box]]:
		t.set_stylebox(st[0], "Button", st[1])
	t.set_font("font", "Button", f_inter_b)
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", Data.C_INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#e6e1d366"))
	t.set_constant("h_separation", "Button", 6)
	# Hauptknopf (Bernstein)
	_variation(t, "Pri", "Button", Color("#e8a33a"), Color("#f0b24c"), Color("#1a1206"))
	_variation(t, "Ziel", "Button", Color("#241f1a"), Data.C_S4, Data.C_S4)
	var go := t.get_stylebox("normal", "Pri").duplicate() as StyleBoxFlat
	t.set_type_variation("Go", "Button")
	for s in ["normal", "hover", "pressed"]:
		var b := go.duplicate() as StyleBoxFlat
		b.content_margin_top = 12
		b.content_margin_bottom = 12
		if s != "normal":
			b.bg_color = Color("#f0b24c")
		b.shadow_color = Color("#e8a33a40")
		b.shadow_size = 14
		t.set_stylebox(s, "Go", b)
	t.set_stylebox("disabled", "Go", go)
	t.set_font("font", "Go", f_bar_b)
	t.set_font_size("font_size", "Go", 24)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Go", Color("#1a1206"))
	# Reiter
	t.set_type_variation("Tab", "Button")
	t.set_stylebox("normal", "Tab", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, 8))
	t.set_stylebox("hover", "Tab", box(Color("#241f1a"), Color(0, 0, 0, 0), 0, 3, 8))
	t.set_stylebox("pressed", "Tab", box(Color("#241f1a"), Color(0, 0, 0, 0), 0, 3, 8))
	t.set_font("font", "Tab", f_bar_b)
	t.set_font_size("font_size", "Tab", 16)
	t.set_color("font_color", "Tab", Data.C_MUTE)
	t.set_type_variation("TabOn", "Button")
	var on := box(Color("#241f1a"), Data.C_ACC, 0, 3, 8)
	on.border_width_bottom = 3
	for s in ["normal", "hover", "pressed"]:
		t.set_stylebox(s, "TabOn", on)
	t.set_font("font", "TabOn", f_bar_b)
	t.set_font_size("font_size", "TabOn", 16)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "TabOn", Data.C_ACC)
	# Karten
	t.set_type_variation("Card", "PanelContainer")
	var card := box(Color("#1a1612e0"), Data.C_LINE, 1, 3, 12)
	card.border_width_left = 3
	card.border_color = Data.C_LINE
	card.shadow_color = Color(0, 0, 0, 0.4)
	card.shadow_size = 10
	t.set_stylebox("panel", "Card", card)
	# Tooltips: dunkle Karte, kleine Schrift
	var tp := box(Color("#14110ef2"), Data.C_ACC, 1, 3, 6)
	tp.shadow_color = Color(0, 0, 0, 0.5)
	tp.shadow_size = 8
	t.set_stylebox("panel", "TooltipPanel", tp)
	t.set_font("font", "TooltipLabel", f_inter)
	t.set_font_size("font_size", "TooltipLabel", 12)
	t.set_color("font_color", "TooltipLabel", Data.C_INK)
	# kompakte Karte fürs Basis-Menü
	t.set_type_variation("CardS", "PanelContainer")
	var cs := box(Color("#1a1612b8"), Data.C_LINE, 1, 3, 7)
	cs.border_width_left = 3
	cs.shadow_color = Color(0, 0, 0, 0.35)
	cs.shadow_size = 6
	t.set_stylebox("panel", "CardS", cs)
	t.set_type_variation("CardAcc", "PanelContainer")
	var ca := card.duplicate() as StyleBoxFlat
	ca.border_color = Data.C_ACC
	ca.border_width_top = 1
	ca.border_width_right = 1
	ca.border_width_bottom = 1
	t.set_stylebox("panel", "CardAcc", ca)
	t.set_type_variation("Chip", "PanelContainer")
	t.set_stylebox("panel", "Chip", box(Color("#1b1814e0"), Data.C_LINE, 1, 3, 6))
	t.set_type_variation("Pill", "PanelContainer")
	t.set_stylebox("panel", "Pill", box(Color("#0d0c0acc"), Color("#ffffff20"), 1, 9, 3))
	# Texte
	_label(t, "H1", f_stencil, 44, Data.C_INK)
	_label(t, "H2", f_bar_b, 19, Data.C_INK)
	_label(t, "H3", f_bar, 17, Data.C_INK)
	_label(t, "Note", f_inter, 13, Data.C_MUTE)
	_label(t, "Big", f_bar_b, 24, Data.C_INK)
	_label(t, "Sub", f_bar, 12, Data.C_ACC)
	t.set_color("font_color", "RichTextLabel", Data.C_INK)
	t.set_font("normal_font", "RichTextLabel", f_inter)
	t.set_font("bold_font", "RichTextLabel", f_inter_b)
	t.set_font_size("normal_font_size", "RichTextLabel", 15)
	t.set_font_size("bold_font_size", "RichTextLabel", 15)
	# Scrollbalken schlank
	var sb := box(Color("#3d3328"), Color(0, 0, 0, 0), 0, 3, 0)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	theme = t
	return t

static func _variation(t: Theme, name: String, base: String, bg: Color, border: Color, fc: Color) -> void:
	t.set_type_variation(name, base)
	var n := box(bg, border, 1, 3, 6)
	var h := box(bg.lightened(0.12), border, 1, 3, 6)
	var d := box(Color(bg, 0.4), Color(border, 0.4), 1, 3, 6)
	t.set_stylebox("normal", name, n)
	t.set_stylebox("hover", name, h)
	t.set_stylebox("pressed", name, h)
	t.set_stylebox("disabled", name, d)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, name, fc)
	t.set_color("font_disabled_color", name, Color(fc, 0.5))

static func _label(t: Theme, name: String, f: Font, size: int, col: Color) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, f)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, col)

## Fokusrahmen pulsieren lassen, damit die Auswahl sofort ins Auge fällt
static func pulse(t: float) -> void:
	if focus_box == null:
		return
	var k := 0.5 + 0.5 * sin(t * 5.0)
	focus_box.border_color = Color("#fff1cf").lerp(Color("#ffb347"), k * 0.6)
	focus_box.shadow_color = Color(1.0, 0.7, 0.25, 0.35 + 0.35 * k)
	focus_box.shadow_size = int(8 + 8 * k)
	focus_box.bg_color = Color(1.0, 0.86, 0.55, 0.1 + 0.1 * k)

## Fokusrahmen nur zeigen, wenn ein Controller benutzt wird
static func show_focus(on: bool) -> void:
	if theme == null:
		return
	for ty in ["Button", "Pri", "Ziel", "Go", "Tab", "TabOn"]:
		theme.set_stylebox("focus", ty, focus_box if on else no_focus)

# ---------- Bausteine ----------
static func lbl(text: String, variation := "", wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	if variation != "":
		l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func btn(text: String, cb: Callable, variation := "", key := "") -> Button:
	var b := Button.new()
	b.text = text
	if variation != "":
		b.theme_type_variation = variation
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size.y = 40
	if cb.is_valid():
		b.pressed.connect(cb)
	if key != "":
		b.set_meta("key", key)
	return b

static func vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

## Karte mit Überschrift; gibt den Inhalts-Container zurück
static func card(parent: Control, title: String, variation := "Card") -> VBoxContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	parent.add_child(p)
	var v := vbox(6)
	p.add_child(v)
	if title != "":
		v.add_child(lbl(title.to_upper(), "H2"))
	return v

static func sep() -> HSeparator:
	var s := HSeparator.new()
	var st := StyleBoxLine.new()
	st.color = Data.C_LINE
	st.thickness = 1
	s.add_theme_stylebox_override("separator", st)
	return s

static func chip(parent: Control, big: String, small: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "Chip"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := vbox(0)
	p.add_child(v)
	var b := lbl(big, "Big")
	b.add_theme_font_size_override("font_size", 22)
	v.add_child(b)
	v.add_child(lbl(small, "Note"))
	parent.add_child(p)

static func pips(n: int, on: int, col := Data.C_ACC, w := 12, h := 6) -> Control:
	var hb := hbox(3)
	for i in n:
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(w, h)
		r.color = col if i < on else Color("#3d3328")
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(r)
	return hb

## Schrift für den Spieltitel: Barlow Condensed (wie die Kartentitel, z. B. „Einsatzgebiet“), leicht gesperrt
static func title_font(spacing := 2, bold := true) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = f_bar_x if bold else f_bar_b
	f.spacing_glyph = spacing
	return f

static func emblem(size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/textures/emblem.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	return t

## Schriftzug-Logo (Emblem + SCHROTTLÄUFER + TIEFSTADT), Höhe in Pixeln
static func logo(h: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/textures/logo.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(h * 1100.0 / 380.0, h)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Farbiger Text mit BBCode
static func rich(text: String, size := 14) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.text = text
	return r
