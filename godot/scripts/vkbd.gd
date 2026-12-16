extends Control
## Bildschirmtastatur für Textfelder (Name, Koop-Code).
## Geht auf, wenn man im Textfeld A drückt, auf dem Steam Deck auch beim Antippen.
## Bedienung: Steuerkreuz/Stick + A tippen, B löscht, Y Leerzeichen, Start = fertig.
## Eine echte Tastatur (auch die Steam-Tastatur über STEAM + X) tippt ebenfalls hinein.

const ROWS := ["1234567890", "QWERTZUIOP", "ASDFGHJKL-", "YXCVBNM_.!"]

var _buf := ""
var _maxl := 24
var _upper := true
var _caps_only := false
var _done: Callable
var _back_to: Control
var _shown: Label
var _keys: Array = []       ## Zeilen mit Knöpfen
var _shift_b: Button
var _letter_bs: Array = []

## Auf dem Steam Deck (Spielmodus) setzt Steam diese Variable, auch unter Proton.
static func on_deck() -> bool:
	return OS.get_environment("SteamDeck") == "1"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 50
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.025, 0.02, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Data.C_PANEL, Data.C_ACC, 1, 6, 16))
	cc.add_child(p)
	var v := UI.vbox(8)
	p.add_child(v)
	_shown = Label.new()
	_shown.add_theme_font_size_override("font_size", 24)
	_shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shown.custom_minimum_size = Vector2(0, 44)
	var sbox := PanelContainer.new()
	sbox.add_theme_stylebox_override("panel", UI.box(Color("#0f0d0b"), Data.C_LINE, 1, 4, 8))
	sbox.add_child(_shown)
	v.add_child(sbox)
	for r in ROWS:
		var h := UI.hbox(6)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		var row: Array = []
		for ch in r:
			var b := _key(h, ch, 52, _type.bind(ch))
			if ch.to_lower() != ch.to_upper():
				_letter_bs.append(b)
			row.append(b)
		_keys.append(row)
	var h2 := UI.hbox(6)
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h2)
	_shift_b = _key(h2, "⇧ abc", 110, _toggle_case)
	_keys.append([_shift_b, _key(h2, "Leerzeichen (Y)", 190, _type.bind(" ")),
		_key(h2, "⌫ Löschen (B)", 150, _bs), _key(h2, "✓ Fertig (Start)", 160, close)])
	var hint := UI.lbl("Steuerkreuz oder Stick wählen, A tippt · B löscht · Y Leerzeichen · Start fertig", "", false)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Data.C_MUTE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	_link()

func _key(parent: Control, t: String, w: int, cb: Callable) -> Button:
	var b := UI.btn(t, cb)
	b.custom_minimum_size = Vector2(w, 48)
	b.add_theme_font_size_override("font_size", 18)
	parent.add_child(b)
	return b

## Nachbarn fest setzen, damit der Controller die Tastatur nicht verlässt
func _link() -> void:
	for y in _keys.size():
		var row: Array = _keys[y]
		for x in row.size():
			var b: Button = row[x]
			b.focus_neighbor_left = b.get_path_to(row[(x - 1 + row.size()) % row.size()])
			b.focus_neighbor_right = b.get_path_to(row[(x + 1) % row.size()])
			b.focus_neighbor_top = b.get_path_to(_near(y - 1, x, row.size()))
			b.focus_neighbor_bottom = b.get_path_to(_near(y + 1, x, row.size()))
			b.focus_previous = b.focus_neighbor_left
			b.focus_next = b.focus_neighbor_right

func _near(y: int, x: int, n: int) -> Button:
	var row: Array = _keys[(y + _keys.size()) % _keys.size()]
	var i := clampi(int(round(float(x) / maxf(1.0, n - 1) * (row.size() - 1))), 0, row.size() - 1)
	return row[i]

## Öffnen: text = aktueller Inhalt, done(neuer_text) wird beim Schließen gerufen
func open(text: String, maxl: int, caps_only: bool, done: Callable, back_to: Control = null) -> void:
	_buf = text.left(maxl)
	_maxl = maxl
	_caps_only = caps_only
	_upper = true
	_done = done
	_back_to = back_to
	_shift_b.visible = not caps_only
	_case()
	_show()
	visible = true
	move_to_front()
	(_keys[1][0] as Button).grab_focus()
	Sfx.play("beep", 0.5)

func close() -> void:
	if not visible:
		return
	visible = false
	var t := _buf
	if _done.is_valid():
		_done.call(t)
	if _back_to and is_instance_valid(_back_to) and _back_to.is_inside_tree():
		_back_to.grab_focus()

func _type(ch: String) -> void:
	if _buf.length() >= _maxl:
		return
	_buf += ch.to_upper() if (_upper or _caps_only) else ch.to_lower()
	_show()

func _bs() -> void:
	_buf = _buf.left(maxi(0, _buf.length() - 1))
	_show()

func _toggle_case() -> void:
	_upper = not _upper
	_case()

func _case() -> void:
	var up := _upper or _caps_only
	for b in _letter_bs:
		b.text = b.text.to_upper() if up else b.text.to_lower()
	_shift_b.text = "⇧ abc" if up else "⇧ ABC"

func _show() -> void:
	_shown.text = _buf + "▏"

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if not is_visible_in_tree():
		visible = false   # Menü wurde ausgeblendet (z. B. Koop-Raid startet)
		return
	var vp := get_viewport()
	if e.is_action_pressed("pad_pause") or e.is_action_pressed("ui_cancel"):
		close()
		vp.set_input_as_handled()
	elif e.is_action_pressed("pad_back"):
		_bs()
		vp.set_input_as_handled()
	elif e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y:
		_type(" ")
		vp.set_input_as_handled()
	elif e.is_action_pressed("tab_prev") or e.is_action_pressed("tab_next"):
		vp.set_input_as_handled()
	elif e is InputEventKey and e.pressed:
		# echte Tastatur oder Steam-Tastatur tippt direkt hinein
		if e.keycode == KEY_BACKSPACE:
			_bs()
		elif e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER:
			close()
		elif e.unicode >= 32:
			var ch := String.chr(e.unicode)
			if _buf.length() < _maxl:
				_buf += ch.to_upper() if _caps_only else ch
				_show()
		else:
			return
		vp.set_input_as_handled()
