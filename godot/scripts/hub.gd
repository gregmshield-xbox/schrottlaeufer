extends Control
## Die Basis in Tiefstadt: Raid-Auswahl, Werkstatt, Story, Protokoll, Einstellungen.

signal start_raid
signal open_story(i: int)
signal play_intro
var _wipe_ask := false
signal open_credits

const TABS := ["koop", "pvp", "raid", "werk", "waff", "ausr", "med", "gesch", "log", "opt"]
const TAB_N := {"raid": "Raid", "koop": "PvE", "pvp": "PvP", "werk": "Werkstatt", "waff": "Waffen", "ausr": "Ausrüstung", "med": "Medaillen", "gesch": "Story", "log": "Log", "opt": "Mehr"}

var cur_tab := "raid"
var col: VBoxContainer
var head_title: Label
var lvl_big: Label
var lvl_small: Label
var stash: HBoxContainer
var meta_l: Label
var medal_box: HBoxContainer
var pad_l: Label
var tabs_box: HBoxContainer
var scroll: ScrollContainer
var content: VBoxContainer
var startbar: Button
var pad_diag: RichTextLabel
var del_arm := false
var _diag_t := 0.0
var _bg_t := 0.0
var raider_tex: Texture2D = load("res://assets/ui/raider_outline.png") if ResourceLoader.exists("res://assets/ui/raider_outline.png") else null
# Tooltip für Controller: erscheint am ausgewählten Knopf
var tipbox: PanelContainer
var tiplbl: Label
var _tip_for: Control
var _tip_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	kbd = preload("res://scripts/vkbd.gd").new()
	add_child(kbd)
	refresh()
	Net.changed.connect(func():
		_follow_mode()
		if is_inside_tree() and not (kbd and kbd.visible) and not (code_in and is_instance_valid(code_in) and code_in.has_focus() and not Net.active):
			refresh())

func _draw() -> void:
	# Abdunkeln über dem 3D-Hintergrund, Mitte heller, Ränder dunkel
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.043, 0.035, 0.5))
	var bands := 12
	for i in bands:
		var k := float(i) / bands
		var w := s.x * 0.18 * (1.0 - k)
		var a := 0.06
		draw_rect(Rect2(0, 0, w, s.y), Color(0.03, 0.025, 0.02, a))
		draw_rect(Rect2(s.x - w, 0, w, s.y), Color(0.03, 0.025, 0.02, a))
		draw_rect(Rect2(0, s.y - s.y * 0.25 * (1.0 - k), s.x, s.y * 0.25 * (1.0 - k)), Color(0.03, 0.025, 0.02, a))
	# Umriss eines Raiders im Hintergrund (rechts, groß, bernsteinfarben)
	if raider_tex:
		var h := s.y * 0.98
		var w := h * raider_tex.get_width() / raider_tex.get_height()
		var x := s.x * 0.72 - w * 0.5
		draw_texture_rect(raider_tex, Rect2(x, s.y - h, w, h), false, Color(0.93, 0.64, 0.23, 0.55))

func _build() -> void:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	add_child(m)
	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_child(center)
	col = UI.vbox(6)
	col.custom_minimum_size.x = 0
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(col)
	# Kopf: eine schlanke Zeile (Emblem, Titel, Lager, Läuferstufe)
	var hd := UI.hbox(10)
	col.add_child(hd)
	hd.add_child(UI.logo(52))
	# Medaillen neben dem Logo (Klick öffnet den Reiter „Medaillen“)
	medal_box = UI.hbox(2)
	medal_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(medal_box)
	meta_l = UI.lbl("", "Note")
	meta_l.visible = false
	hd.add_child(meta_l)
	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(spc)
	stash = UI.hbox(5)
	stash.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hd.add_child(stash)
	var lp := PanelContainer.new()
	lp.theme_type_variation = "Chip"
	lp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lh := UI.hbox(7)
	lp.add_child(lh)
	lvl_big = UI.lbl("1", "Big")
	lvl_big.add_theme_font_size_override("font_size", 22)
	lvl_big.add_theme_color_override("font_color", Data.C_ACC)
	lh.add_child(lvl_big)
	var lv := UI.vbox(-3)
	var lt := UI.lbl("Stufe", "H3")
	lt.add_theme_font_size_override("font_size", 13)
	lv.add_child(lt)
	lvl_small = UI.lbl("", "Note")
	lvl_small.add_theme_font_size_override("font_size", 10)
	lv.add_child(lvl_small)
	lh.add_child(lv)
	hd.add_child(lp)
	pad_l = UI.lbl("", "Note")
	# Reiter, rechts Version
	var tp := PanelContainer.new()
	tp.theme_type_variation = "Chip"
	var trow := UI.hbox(6)
	tp.add_child(trow)
	tabs_box = UI.hbox(2)
	tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tabs_box)
	var ver := UI.lbl("v" + Data.VERSION, "Note")
	ver.add_theme_font_size_override("font_size", 10)
	ver.modulate.a = 0.6
	ver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(ver)
	col.add_child(tp)
	# Inhalt
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	content = UI.vbox(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	# Hinweisleiste unten: feste Stelle, verdeckt nie einen Text
	tipbox = PanelContainer.new()
	tipbox.theme_type_variation = "TooltipPanel"
	tipbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tipbox.custom_minimum_size.y = 24
	tipbox.add_theme_stylebox_override("panel", UI.box(Color("#14110ee0"), Data.C_LINE, 1, 3, 5))
	tiplbl = Label.new()
	tiplbl.theme_type_variation = "TooltipLabel"
	tiplbl.add_theme_font_size_override("font_size", 11)
	tiplbl.max_lines_visible = 1
	tiplbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tiplbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tiplbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tipbox.add_child(tiplbl)
	col.add_child(tipbox)
	_tip_set("")
	startbar = UI.btn("RAID STARTEN", func(): start_raid.emit(), "Go", "go")
	startbar.custom_minimum_size.y = 46
	col.add_child(startbar)

func _process(dt: float) -> void:
	var w := minf(size.x - 20, 1180.0)
	if absf(col.custom_minimum_size.x - w) > 1:
		col.custom_minimum_size.x = w
	_diag_t -= dt
	if _diag_t <= 0 and pad_diag and is_instance_valid(pad_diag) and is_visible_in_tree():
		_diag_t = 0.2
		pad_diag.text = _diag_text()
	pad_l.text = "🎮 LB/RB wechselt den Bereich" if Sfx.pad_on else ""
	# Story-Text mit dem rechten Stick blättern
	if cur_tab == "gesch" and is_instance_valid(story_scroll) and story_scroll.is_visible_in_tree():
		var ax := Input.get_joy_axis(Sfx.pad_dev, JOY_AXIS_RIGHT_Y) if Sfx.pad_dev >= 0 else 0.0
		if absf(ax) > 0.2:
			story_scroll.scroll_vertical += int(ax * 900.0 * dt)
	_tips(dt)
	_pv_step(dt)

## Hinweise (Tooltips) selbst steuern: Maus = Element unter dem Zeiger, Controller = ausgewählter
## Knopf. Es zählt, was zuletzt benutzt wurde. Erscheinen nach kurzer Zeit und verschwinden nach 10 Sekunden.
const TIP_DELAY := 0.45
const TIP_SHOW := 10.0
var _tip_shown := 0.0
var _tip_key := ""

func _tips(dt: float) -> void:
	var src: Control = null
	if is_visible_in_tree():
		if Sfx.last_pad:
			src = get_viewport().gui_get_focus_owner()
		else:
			src = get_viewport().gui_get_hovered_control()
	# eingebaute Tooltips nie zeigen (auch an nachträglich gesetzten Texten)
	if src and src.tooltip_text != "":
		src.set_meta("tip", src.tooltip_text)
		src.tooltip_text = ""
	# Besitzer des Hinweises suchen: das nächste Element mit Hinweistext
	var owner_n: Node = null
	var tt := ""
	if src != null and is_ancestor_of(src):
		var n: Node = src
		for i in 6:
			if n == null or n == self:
				break
			if n is Control and (n as Control).tooltip_text != "":
				n.set_meta("tip", (n as Control).tooltip_text)
				(n as Control).tooltip_text = ""
			if n.has_meta("tip") and str(n.get_meta("tip")) != "":
				tt = str(n.get_meta("tip"))
				owner_n = n
				break
			n = n.get_parent()
	# gleicher Hinweis wie eben (auch wenn das Menü neu aufgebaut wurde): Zeit läuft weiter
	if owner_n == null:
		_tip_for = null
		_tip_key = ""
		_tip_set("")
		return
	if tt != _tip_key:
		_tip_key = tt
		_tip_t = 0.0
		_tip_shown = 0.0
		_tip_set("")
	_tip_for = src
	_tip_t += dt
	if _tip_t < TIP_DELAY:
		return
	_tip_shown += dt
	_tip_set(tt if _tip_shown < TIP_SHOW else "")

const TIP_IDLE := "Zeige mit der Maus auf einen Eintrag, dann erscheint hier ein Hinweis."
var _tip_now := "-"
var _tip_pad := false

func _tip_set(t: String) -> void:
	if t == _tip_now and (t != "" or _tip_pad == Sfx.last_pad):
		return
	_tip_now = t
	_tip_pad = Sfx.last_pad
	if t == "":
		tiplbl.text = TIP_IDLE if not Sfx.last_pad else "Wähle einen Eintrag aus, dann erscheint hier ein Hinweis."
		tiplbl.add_theme_color_override("font_color", Color(Data.C_MUTE, 0.7))
	else:
		tiplbl.text = t.replace("\n\n", "\n").replace("\n", "  ·  ")
		tiplbl.add_theme_color_override("font_color", Data.C_INK)

## eingebaute Tooltips abschalten, Text als eigenen Hinweis merken
func _take_tips(n: Node) -> void:
	if n is Control and (n as Control).tooltip_text != "":
		n.set_meta("tip", (n as Control).tooltip_text)
		(n as Control).tooltip_text = ""
	for c in n.get_children():
		_take_tips(c)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()

# ---------- Aktualisieren ----------
func refresh(keep_focus := true) -> void:
	var fk := ""
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if keep_focus and f and f.has_meta("key") and is_ancestor_of(f):
		fk = f.get_meta("key")
	_sync_mode()
	var S := Data.S
	var L := Data.r_lvl()
	var hp: int = 100 + S.lv.panzer * 25 + L * Data.LV_HP
	var st: int = 100 + L * Data.LV_ST
	lvl_big.text = str(L)
	lvl_small.text = "%d Leben · %d Ausdauer%s" % [hp, st, (" · Rang %d" % Data.rank()) if Data.rank() > 0 else ""]
	_medal_strip()
	for c in stash.get_children():
		c.queue_free()
	for k in Data.MAT:
		_mini_chip(stash, str(S.mat[k]), Data.MN[k])
	_mini_chip(stash, str(S.cr), "Credits")
	stash.get_child(stash.get_child_count() - 1).tooltip_text = "Credits gibt es nach jeder Extraktion: 1 je Schrott, 1 je Elektronik, 3 je Glutkern und 1 je besiegtem Gegner.\nAusgeben kannst du sie beim Händler (Werkstatt, Waffen, Ausrüstung)."
	meta_l.visible = false
	(lvl_big.get_parent().get_parent() as Control).tooltip_text = "%d Leben · %d Ausdauer\n%s" % [hp, st, ("%d von %d Raids überlebt" % [S.ok, S.raids]) if S.raids else "Noch kein Raid gelaufen"]
	for c in tabs_box.get_children():
		c.queue_free()
	if Sfx.pad_on:
		tabs_box.add_child(UI.lbl(" LB ", "Note"))
	for t in TABS:
		var b := UI.btn(TAB_N[t], _tab.bind(t, false), "TabOn" if t == cur_tab else "Tab", "tab_" + t)
		b.custom_minimum_size.y = 32
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		tabs_box.add_child(b)
	if Sfx.pad_on:
		tabs_box.add_child(UI.lbl(" RB ", "Note"))
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	pad_diag = null
	match cur_tab:
		"raid": _raid_tab()
		"koop": _koop_tab()
		"pvp": _pvp_tab()
		"werk": _werk_tab()
		"waff": _waff_tab()
		"ausr": _ausr_tab()
		"med": _med_tab()
		"gesch": _story_tab()
		"log": _log_tab()
		"opt": _opt_tab()
	_take_tips(content)
	_take_tips(lvl_big.get_parent().get_parent())
	_tip_for = null
	startbar.visible = cur_tab == "raid"
	S.map = Data.cur_map()
	startbar.text = "RAID STARTEN  ·  " + Data.MAPS[S.map].n + _stufe_txt(Data.stufe())
	startbar.disabled = false
	if Net.active:
		var pv := Net.mode == "pvp"
		startbar.visible = cur_tab == "pvp" if pv else (cur_tab == "raid" or cur_tab == "koop")
		var ziel: String = Data.MAPS[Net.map].n + ("" if pv else _stufe_txt(Net.stufe))
		if Net.in_round:
			startbar.text = "PVP-RUNDE LÄUFT NOCH …" if pv else "RAID DER GRUPPE LÄUFT NOCH …"
		elif Net.is_host:
			var rc := Net.ready_count()
			if pv and Net.peers.size() < Net.PVP_MIN:
				startbar.text = "WARTE AUF MITSPIELER  ·  PvP braucht mindestens %d Spieler" % Net.PVP_MIN
			elif Net.all_ready():
				startbar.text = "%s  ·  %s  ·  %d Spieler" % ["PVP-RUNDE STARTEN" if pv else "PVE-RAID STARTEN", ziel, Net.peers.size()]
			else:
				startbar.text = "WARTE AUF MITSPIELER  ·  %d von %d bereit" % [rc[0], rc[1]]
		elif Net.is_ready(Net.me):
			startbar.text = "✓ BEREIT  ·  WARTE AUF DEN GASTGEBER"
		else:
			startbar.text = "BEREIT MELDEN  ·  %s%s" % ["PvP · " if pv else "", ziel]
		startbar.disabled = Net.in_round or (Net.is_host and not Net.can_start())
	if fk != "":
		_refocus.call_deferred(fk)

# ---------- Koop ----------
var name_in: LineEdit
var code_in: LineEdit
var _code_txt := ""
var kbd   ## Bildschirmtastatur (scripts/vkbd.gd)

func _edit(parent: Control, text: String, ph: String, maxl: int, caps := false, done := Callable()) -> LineEdit:
	var e := LineEdit.new()
	# Controller (A) oder Antippen auf dem Steam Deck: eigene Bildschirmtastatur.
	# Das Feld kann beim Tippen neu gebaut werden, darum nur über done/refresh zurückschreiben.
	e.gui_input.connect(func(ev: InputEvent):
		var tap: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
		var pad: bool = ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_A
		if pad or (tap and kbd.on_deck()):
			e.accept_event()
			var code := e == code_in
			kbd.open(e.text, maxl, caps, func(t: String):
				if done.is_valid():
					done.call(t)
				refresh()
				_focus_field.call_deferred(code)))
	e.text = text
	e.placeholder_text = ph
	e.max_length = maxl
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size.y = 36
	e.add_theme_font_size_override("font_size", 16)
	e.add_theme_stylebox_override("normal", UI.box(Color("#0f0d0b"), Data.C_LINE, 1, 4, 8))
	e.add_theme_stylebox_override("focus", UI.box(Color("#0f0d0b"), Data.C_ACC, 1, 4, 8))
	parent.add_child(e)
	return e

func _focus_field(code: bool) -> void:
	var f: LineEdit = code_in if code else name_in
	if f and is_instance_valid(f) and f.is_inside_tree():
		f.grab_focus()

func _save_name(t: String) -> void:
	Data.S.pname = Net.clean_name(t)
	Data.save()
	Net.update_me()

func _para(parent: Control, t: String, c := Data.C_MUTE) -> void:
	var l := UI.lbl(t, "", true)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)

func _koop_tab() -> void:
	name_in = null
	code_in = null
	if not Net.active:
		_koop_start()
	else:
		_koop_lobby()

## Reiter PvP: dieselbe Gruppe wie bei PvE, nur spielt jeder gegen jeden
func _pvp_tab() -> void:
	name_in = null
	code_in = null
	if not Net.active:
		_koop_start(true)
	else:
		_pvp_lobby()

## Gastgeber: steht er im Reiter PvE oder PvP, gilt immer dieser Modus. Auch wenn er den Reiter
## gewechselt hat, während noch eine Runde lief (dann konnte der Modus nicht wechseln). (1.00072)
func _sync_mode() -> void:
	if not Net.active or not Net.is_host or Net.in_round or not cur_tab in ["koop", "pvp"]:
		return
	var want := "pvp" if cur_tab == "pvp" else "pve"
	if Net.mode != want:
		Net.set_mode.call_deferred(want)

## Der Gastgeber bestimmt mit dem Reiter, ob PvE oder PvP gespielt wird; Gäste folgen ihm
func _follow_mode() -> void:
	if not Net.active or Net.is_host or not cur_tab in ["koop", "pvp"]:
		return
	cur_tab = "pvp" if Net.mode == "pvp" else "koop"

func _koop_start(pvp := false) -> void:
	var c := _cols(3)
	var a := _card(c[0], "Dein Name")
	name_in = _edit(a, Net.my_name() if str(Data.S.get("pname", "")) != "" else "", "Spieler", 14, false, func(t: String): _save_name(t))
	name_in.text_changed.connect(func(t): Data.S.pname = Net.clean_name(t))
	name_in.focus_exited.connect(func(): Data.save())
	_para(a, "So sehen dich deine Mitspieler.")
	if pvp:
		_para(a, "PvP ist für 2 bis 4 Spieler, jeder gegen jeden, dazu die Ernter. Wer das Senderteil hinausbringt, gewinnt.")
		_para(a, "Alle haben gleich viel Leben und Munition. Wer fällt, steht nach 5 Sekunden woanders wieder auf. Fortschritt, Beute und Ausrüstung bleiben unberührt.")
	else:
		_para(a, "PvE ist für 2 bis 4 Spieler, gemeinsam gegen die Ernter. Jeder bringt seine eigene Ausrüstung mit und behält seinen eigenen Fortschritt und seine eigene Beute.")
		_para(a, "Wer zu Boden geht, kann von Mitspielern aufgerichtet werden: einfach 3,5 Sekunden danebenstehen.")
	var b := _card(c[1], "Gruppe eröffnen")
	_para(b, "Du bist der Gastgeber. Du bekommst einen Code, den du deinen Freunden schickst.")
	b.add_child(UI.btn("GRUPPE ERÖFFNEN", func():
		Data.save()
		if Net.host() and pvp:
			Net.set_mode("pvp"), "Pri", "hostBtn"))
	_para(b, "Beim ersten Mal fragt Windows, ob das Spiel ins Netzwerk darf. Bitte zulassen.")
	var d := _card(c[2], "Beitreten")
	_para(d, "Gib den Code ein, den du bekommen hast.")
	code_in = _edit(d, _code_txt, "ABCDE-FGHJK", 24, true, func(t: String): _code_txt = t)
	code_in.text_changed.connect(func(t): _code_txt = t)
	code_in.text_submitted.connect(func(_t): _do_join())
	var j := UI.btn("VERBINDE …" if Net.joining else "BEITRETEN", _do_join, "Pri", "joinBtn")
	j.disabled = Net.joining
	d.add_child(j)
	d.add_child(UI.btn("Code aus der Zwischenablage", func():
		_code_txt = DisplayServer.clipboard_get().strip_edges().left(24)
		_do_join(), "", "pasteBtn"))
	if Net.last_err != "":
		_para(d, Net.last_err, Data.C_BAD)
	if Net.crashed:
		_para(d, "Ein Raid wurde unerwartet beendet. Schick das Protokoll bitte an den Entwickler.", Data.C_WARN)
		d.add_child(UI.btn("Absturzprotokoll kopieren", func():
			DisplayServer.clipboard_set(Net.crash_text())
			toast_req.emit("Protokoll kopiert – jetzt z. B. in eine Nachricht einfügen"), "", "crashBtn"))

func _do_join() -> void:
	if Net.joining:
		return
	if code_in and is_instance_valid(code_in):
		code_in.release_focus()
	Data.save()
	Net.join(_code_txt)

func _code_row(parent: Control, title: String, code: String, key: String) -> void:
	var hb := UI.hbox(8)
	var v := UI.vbox(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UI.lbl(title, "Note"))
	var l := UI.lbl(code, "Big")
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Data.C_ACC)
	v.add_child(l)
	hb.add_child(v)
	hb.add_child(_sbtn("Kopieren", func():
		DisplayServer.clipboard_set(code)
		toast_req.emit("Code kopiert"), "", key))
	parent.add_child(hb)

func _koop_lobby() -> void:
	var c := _cols(2)
	_lobby_list(c[0], false)
	var b := _card(c[1], "Einsatz")
	_map_row(b, false)
	# Schwierigkeit: wählt der Gastgeber, gilt für alle
	var hb3 := UI.hbox(8)
	if Net.is_host and not Net.in_round:
		var sl := _sbtn("◀", func(): Net.set_stufe(Net.stufe - 1), "", "stL")
		sl.disabled = Net.stufe <= 0
		hb3.add_child(sl)
	var stl := UI.lbl("Schwierigkeit: " + Data.STUFEN[Net.stufe].n, "H3")
	stl.add_theme_font_size_override("font_size", 17)
	stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb3.add_child(stl)
	if Net.is_host and not Net.in_round:
		var sr := _sbtn("▶", func(): Net.set_stufe(Net.stufe + 1), "", "stR")
		sr.disabled = Net.stufe >= Data.STUFEN.size() - 1
		hb3.add_child(sr)
	b.add_child(hb3)
	_para(b, Data.STUFEN[Net.stufe].d)
	_para(b, "Aufgabe für das Senderteil: %s Stand des Gastgebers: %s. Die Gruppe arbeitet zusammen. Das Teil zählt für alle, die damit entkommen und dieses Gebiet gerade brauchen." % [Data.AUF_D[Net.map], Data.auf_stand(Net.map, Data.auf_saved(Net.map)) if Net.is_host else "wird beim Start übernommen"])
	if not Net.is_host:
		_para(b, "Der Gastgeber wählt Gebiet und Schwierigkeit und startet den Raid, sobald alle bereit sind. Melde dich mit dem Knopf unten bereit; noch einmal drücken nimmt es zurück.")
		return
	b.add_child(UI.sep())
	_codes(b)

## Codes für Freunde (nur Gastgeber)
func _codes(b: Control) -> void:
	match Net.upnp_state:
		"such":
			_para(b, "Internet-Verbindung wird geprüft …", Data.C_WARN)
		"ok":
			_code_row(b, "Code für Freunde im Internet", Net.encode(Net.ext_ip), "cpNet")
			_para(b, "✓ Port %d ist offen. Deine Freunde können beitreten." % Net.PORT, Data.C_OK)
			_para(b, "Der Code enthält deine IP-Adresse. Gib ihn nur Freunden.")
		"privat":
			_para(b, "Dein Anschluss hat keine eigene öffentliche IPv4-Adresse. Über das Internet kann dir deshalb niemand beitreten. Lass einen Freund die Gruppe eröffnen.", Data.C_BAD)
		"unklar":
			_code_row(b, "Code für Freunde im Internet", Net.encode(Net.ext_ip), "cpNet")
			_para(b, "Der Selbsttest kam nicht durch. Prüfe die Freigabe: UDP %d für das Gerät %s, dazu die Windows-Firewall. Manche Router lassen den Test nicht zu, dann klappt der Code trotzdem." % [Net.PORT, Net.lan_ip()], Data.C_WARN)
		_:
			_para(b, "Deine öffentliche Adresse war nicht zu ermitteln. Gib im Router UDP %d für das Gerät %s frei und schick deinen Freunden deine öffentliche IPv4-Adresse." % [Net.PORT, Net.lan_ip()], Data.C_WARN)
	if Net.upnp_state in ["unklar", "zu", "privat"]:
		b.add_child(UI.btn("Erneut prüfen", func(): Net.recheck(), "", "recheckBtn"))
	var lan := Net.lan_ip()
	if lan != "":
		_code_row(b, "Code im selben Heimnetz", Net.encode(lan), "cpLan")

## Gebietswahl (◀ Name ▶); PvP: alle sechs Gebiete
func _map_row(b: Control, pvp: bool) -> void:
	var hb2 := UI.hbox(8)
	if Net.is_host and not Net.in_round:
		var pv := _sbtn("◀", func(): Net.set_map(Net.map - 1), "", "mapL")
		pv.disabled = Net.map <= 0
		hb2.add_child(pv)
	var ml := UI.lbl(Data.MAPS[Net.map].n, "H2")
	ml.add_theme_font_size_override("font_size", 22)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb2.add_child(ml)
	if Net.is_host and not Net.in_round:
		var nx := _sbtn("▶", func(): Net.set_map(Net.map + 1), "", "mapR")
		nx.disabled = Net.map >= (Data.MAPS.size() - 1 if pvp else Data.cur_map())
		hb2.add_child(nx)
	b.add_child(hb2)

## PvP-Lobby: Spieler, Gebiet, Regeln, Code
func _pvp_lobby() -> void:
	var c := _cols(2)
	_lobby_list(c[0], true)
	var b := _card(c[1], "PvP · jeder gegen jeden")
	_map_row(b, true)
	# Maschinen-Gegner an oder aus: wählt der Gastgeber, gilt für alle (1.00074)
	var hm := UI.hbox(8)
	var mlb := UI.lbl("Maschinen-Gegner: " + ("aus" if Net.no_mach else "an"), "H3")
	mlb.add_theme_font_size_override("font_size", 17)
	mlb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mlb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hm.add_child(mlb)
	if Net.is_host and not Net.in_round:
		hm.add_child(_sbtn("Einschalten" if Net.no_mach else "Ausschalten", func(): Net.set_no_mach(not Net.no_mach), "", "machBtn"))
	b.add_child(hm)
	_para(b, ("Jeder gegen jeden, ohne Ernter, Drohnen, Geschütze und andere Menschen." if Net.no_mach else "Jeder gegen jeden, dazu die Ernter.") + " Es gewinnt, wer das Senderteil durch einen Ausgang bringt oder als Letzter übrig ist. Jeder hat %d Leben." % Data.PVP_LIVES)
	b.get_child(b.get_child_count() - 1).tooltip_text = "Für alle gleich: %d Lebenspunkte, Sturmgewehr plus Waffe aus Slot 2.\nAusgänge öffnen sich nur für den, der das Senderteil trägt. Wer damit fällt, lässt es liegen.\nIn den Kisten liegen Munition und Verbände. Wer fällt, steht nach %d Sekunden woanders wieder auf, solange er noch ein Leben hat.\nNach %d Minuten ist Schluss, dann gewinnt niemand. Dein Fortschritt bleibt unberührt." % [int(Data.PVP_HP), int(Data.PVP_RESPAWN), int(Data.PVP_T / 60.0)]
	b.get_child(b.get_child_count() - 1).mouse_filter = Control.MOUSE_FILTER_PASS
	if not Net.is_host:
		_para(b, "Der Gastgeber wählt das Gebiet und die Maschinen und startet, sobald alle bereit sind. Melde dich mit dem Knopf unten bereit.")
		return
	b.add_child(UI.sep())
	_codes(b)

## Liste der Spieler in der Gruppe
## PvP: zugleich die Rangliste dieser Sitzung (Siege, Abschüsse, Tode), sortiert nach Siegen.
## Sie gilt nur, solange die Gruppe besteht.
func _lobby_list(parent: Control, pvp: bool) -> void:
	var a := _card(parent, ("Gruppe und Rangliste  ·  %d von %d" if pvp else "Gruppe  ·  %d von %d") % [Net.peers.size(), Net.MAX_PL])
	var ids := Net.peers.keys()
	ids.sort_custom(func(x, y): return Net.peers[x].slot < Net.peers[y].slot)
	if pvp:
		var order := {}
		var i := 0
		for r in Net.board_rows():
			order[r[0]] = i
			i += 1
		ids.sort_custom(func(x, y): return order.get(Net.peers[x].name, 99) < order.get(Net.peers[y].name, 99))
		var head := UI.hbox(10)
		var hl := UI.lbl("Rangliste dieser Sitzung", "Note")
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(hl)
		for t in ["Siege", "Kills", "Tode"]:
			var l := UI.lbl(t, "Note")
			l.custom_minimum_size.x = 56
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			head.add_child(l)
		var sp := UI.lbl("", "Note")
		sp.custom_minimum_size.x = 96
		head.add_child(sp)
		a.add_child(head)
	for id in ids:
		var q: Dictionary = Net.peers[id]
		var hb := UI.hbox(10)
		hb.custom_minimum_size.y = 38
		var dot := ColorRect.new()
		dot.color = Data.hexcol(Net.COLORS[q.slot])
		dot.custom_minimum_size = Vector2(8, 30)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(dot)
		var md := int(q.get("md", 0))
		if md > 0:
			var mi := MedalIcon.new(mini(md, Data.MEDALS.size()) - 1, 30)
			mi.tooltip_text = "%d Sieg%s" % [md, "" if md == 1 else "e"]
			mi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(mi)
			if md > Data.MEDALS.size():
				hb.add_child(UI.lbl("× %d" % (md - Data.MEDALS.size() + 1), "Note"))
		var n := UI.lbl(q.name, "H3")
		n.add_theme_font_size_override("font_size", 18)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(n)
		if pvp:
			var r: Dictionary = Net.board.get(q.name, {"w": 0, "k": 0, "d": 0})
			for k in ["w", "k", "d"]:
				var v := UI.lbl(str(r[k]), "H3")
				v.add_theme_font_size_override("font_size", 18)
				v.custom_minimum_size.x = 56
				v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				hb.add_child(v)
		else:
			hb.add_child(UI.lbl("%sStufe %d · braucht Teil aus %s" % ["Gastgeber · " if id == 1 else "", q.lvl, Data.MAPS[q.cur].n], "Note"))
		if id == 1 and pvp:
			var gh := UI.lbl("Gastgeber", "Note")
			gh.custom_minimum_size.x = 96
			gh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hb.add_child(gh)
		if id != 1:
			var rd := UI.lbl("✓ bereit" if Net.is_ready(id) else "nicht bereit", "Note")
			rd.add_theme_color_override("font_color", Data.C_OK if Net.is_ready(id) else Data.C_WARN)
			rd.custom_minimum_size.x = 96
			rd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hb.add_child(rd)
		a.add_child(hb)
	if not pvp:
		for i in Net.MAX_PL - Net.peers.size():
			_para(a, "freier Platz")
	a.add_child(UI.btn("Gruppe verlassen" if not Net.is_host else "Gruppe auflösen", func(): Net.leave(), "", "leaveBtn"))

## kleine Lager-Anzeige: Zahl und Name in einer Zeile
func _mini_chip(parent: Control, big: String, small: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = "Chip"
	var h := UI.hbox(5)
	p.add_child(h)
	var b := UI.lbl(big, "Big")
	b.add_theme_font_size_override("font_size", 17)
	h.add_child(b)
	var l := UI.lbl(small, "Note")
	l.add_theme_font_size_override("font_size", 11)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	parent.add_child(p)

## Inhalt in n gleich breite Spalten teilen (damit alles auf eine Seite passt)
func _cols(n: int) -> Array:
	var hb := UI.hbox(8)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(hb)
	var out := []
	for i in n:
		var v := UI.vbox(8)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(v)
		out.append(v)
	return out

## Karte im kompakten Stil; füllt die Spalte, damit alle Karten einer Seite gleich groß sind
func _card(parent: Control, title: String) -> VBoxContainer:
	var v := UI.card(parent, title, "CardS")
	v.add_theme_constant_override("separation", 8)
	(v.get_parent() as Control).size_flags_vertical = Control.SIZE_EXPAND_FILL
	return v

## Raster für gleich aufgebaute Zeilen
func _grid(parent: Control, cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g

## Tooltip-Text auf Zeilen von etwa 56 Zeichen umbrechen
func _tip(t: String) -> String:
	var out := []
	for para in t.split("\n"):
		var line := ""
		for w in para.split(" "):
			if line.length() + w.length() > 56 and line != "":
				out.append(line)
				line = w
			else:
				line = (line + " " + w) if line != "" else w
		out.append(line)
	return "\n".join(out)

## Einheitliche Zeile: Name (+ Stufenbalken), darunter eine kurze Statuszeile, rechts Knöpfe.
## Erklärungen stehen nur im Tooltip.
func _row(parent: Control, title: String, extra: Control, sub: String, btns: Array, tip := "") -> HBoxContainer:
	var hb := UI.hbox(8)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.custom_minimum_size.y = 40
	if parent is GridContainer:
		# gleich breite Spalten im Raster
		var gc := parent as GridContainer
		hb.custom_minimum_size.x = floorf((col.custom_minimum_size.x - 44.0 - 22.0 * (gc.columns - 1)) / gc.columns)
	hb.mouse_filter = Control.MOUSE_FILTER_PASS
	if tip != "":
		hb.tooltip_text = _tip(tip)
	var tv := UI.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := UI.hbox(8)
	th.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := UI.lbl(title, "H3")
	tl.add_theme_font_size_override("font_size", 15)
	th.add_child(tl)
	if extra:
		extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		th.add_child(extra)
	tv.add_child(th)
	if sub != "":
		var r := UI.rich(sub, 11)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(r)
	hb.add_child(tv)
	for b in btns:
		if tip != "" and b.tooltip_text == "":
			b.tooltip_text = hb.tooltip_text
		hb.add_child(b)
	parent.add_child(hb)
	return hb

## kompaktere Zeile (kleinere Schrift), z. B. für die Sender-Übersicht
func _small_row(hb: HBoxContainer) -> void:
	hb.custom_minimum_size.y = 32
	for l in hb.find_children("*", "Label", true, false):
		if (l as Label).text.length() > 1:
			l.add_theme_font_size_override("font_size", 13)
	for r in hb.find_children("*", "RichTextLabel", true, false):
		r.add_theme_font_size_override("normal_font_size", 10)
		r.add_theme_font_size_override("bold_font_size", 10)

func _mute(t: String) -> String:
	return "[color=#a89f8c]%s[/color]" % t

## kleiner Knopf für Listenzeilen
func _sbtn(text: String, cb: Callable, variation := "", key := "") -> Button:
	var b := UI.btn(text, cb, variation, key)
	b.custom_minimum_size = Vector2(96, 30)
	b.add_theme_font_size_override("font_size", 13)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _refocus(key: String) -> void:
	var l := buttons()
	for b in l:
		if b.get_meta("key", "") == key:
			b.grab_focus()
			return
	if l.size():
		l[0].grab_focus()

func buttons() -> Array:
	var out := []
	_collect(content, out)
	if startbar.visible:
		out.append(startbar)
	return out

func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and not c.disabled and c.visible and not c.is_queued_for_deletion():
			out.append(c)
		_collect(c, out)

func focus_first() -> void:
	var l := buttons()
	if l.size():
		l[0].grab_focus()

func _tab(t: String, focus: bool) -> void:
	cur_tab = t
	# Gastgeber: der Reiter bestimmt, ob die Gruppe PvE oder PvP spielt
	if Net.active and Net.is_host and t in ["koop", "pvp"]:
		Net.set_mode("pvp" if t == "pvp" else "pve")
	_follow_mode()
	scroll.scroll_vertical = 0
	refresh(false)
	if focus:
		focus_first.call_deferred()

func switch_tab(d: int) -> void:
	var i := (TABS.find(cur_tab) + d + TABS.size()) % TABS.size()
	_tab(TABS[i], true)

func _act() -> void:
	Data.save()
	refresh()

# ---------- Reiter: Medaillen und Outfit ----------
## Medaille: Band mit Streifen, Scheibe aus glänzendem Metall mit Prägung.
## Jede Stufe sieht anders aus (Zahnrad, Lorbeer, Stern, Strahlen), über die
## Scheibe läuft immer wieder ein Lichtreflex, die Glutkern-Medaille glüht.
class MedalIcon extends Control:
	var tier := 0
	var dim := false
	var t := 0.0
	var big := false        ## große Medaille bei der Verleihung: mehr Funkeln
	func _init(ti: int, sz: float, dm := false) -> void:
		tier = clampi(ti, 0, Data.MEDALS.size() - 1)
		dim = dm
		big = sz >= 120
		custom_minimum_size = Vector2(sz * 0.8, sz)
		mouse_filter = Control.MOUSE_FILTER_PASS
		t = tier * 1.37
		set_process(not dm)
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()

	static func _circle(ce: Vector2, r: float, n := 40) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in n:
			var a := TAU * i / n
			p.append(ce + Vector2(cos(a), sin(a)) * r)
		return p

	static func _star(ce: Vector2, ro: float, ri: float, n: int, rot := -PI / 2) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in n * 2:
			var a := rot + PI * i / n
			p.append(ce + Vector2(cos(a), sin(a)) * (ro if i % 2 == 0 else ri))
		return p

	## Metall mit Verlauf: dunkler Rand, helle Mitte oben links
	func _metal(ce: Vector2, r: float, c: Color) -> void:
		var steps := 9
		for i in steps:
			var f := float(i) / (steps - 1)
			var col := c.darkened(0.42).lerp(c.lightened(0.32), f)
			draw_circle(ce + Vector2(-0.22, -0.26) * r * f, r * (1.0 - f * 0.82), col)

	## Lorbeerkranz links und rechts der Scheibe
	func _laurel(ce: Vector2, r: float, col: Color) -> void:
		for sd: float in [-1.0, 1.0]:
			for i in 7:
				var a := PI * 0.5 + sd * (0.35 + i * 0.36)
				var p := ce + Vector2(cos(a), sin(a)) * r * 1.12
				var tg := Vector2(-sin(a), cos(a)) * sd
				var nrm := (p - ce).normalized()
				var lf := PackedVector2Array([p - tg * r * 0.16, p + nrm * r * 0.1, p + tg * r * 0.2, p - nrm * r * 0.08])
				draw_colored_polygon(lf, col.darkened(0.15 * (i % 2)))
				draw_line(p - tg * r * 0.14, p + tg * r * 0.16, col.darkened(0.45), maxf(1.0, r * 0.025))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var md: Dictionary = Data.MEDALS[tier]
		var c := Data.hexcol(md.c)
		var rc := Data.hexcol(md.r)
		var glut := tier == Data.MEDALS.size() - 1
		if dim:
			c = Color(0.25, 0.235, 0.21)
			rc = Color(0.17, 0.155, 0.14)
			glut = false
		var pu := 0.5 + 0.5 * sin(t * 2.6)
		var ce := Vector2(w * 0.5, h * 0.66)
		var r := minf(w * 0.36, h * 0.27)
		# Band: zwei Bahnen mit Streifen in der Metallfarbe, Falz in der Mitte
		var bt := h * 0.47
		var lb := PackedVector2Array([Vector2(w * 0.16, 0), Vector2(w * 0.5, 0), Vector2(w * 0.56, bt), Vector2(w * 0.38, bt)])
		var rb := PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w * 0.84, 0), Vector2(w * 0.62, bt), Vector2(w * 0.44, bt)])
		draw_colored_polygon(lb, rc.darkened(0.12))
		draw_colored_polygon(rb, rc)
		var sc := c if not dim else rc.lightened(0.15)
		draw_line(Vector2(w * 0.33, 0), Vector2(w * 0.47, bt), sc.darkened(0.1), maxf(1.0, w * 0.05))
		draw_line(Vector2(w * 0.67, 0), Vector2(w * 0.53, bt), sc, maxf(1.0, w * 0.05))
		draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.5, bt * 0.95), rc.darkened(0.4), maxf(1.0, w * 0.015))
		# Öse
		draw_circle(Vector2(w * 0.5, ce.y - r * 1.05), maxf(1.5, r * 0.16), c.darkened(0.3))
		# Hintergrund-Glühen und Strahlen (Glutkern)
		if glut:
			for i in 5:
				draw_circle(ce, r * (1.9 - i * 0.16), Color(1.0, 0.42, 0.08, 0.05 + 0.05 * pu))
			for i in 12:
				var a := TAU * i / 12.0 + t * 0.25
				var d := Vector2(cos(a), sin(a))
				var q := Vector2(-d.y, d.x)
				draw_colored_polygon(PackedVector2Array([ce + q * r * 0.12, ce + d * r * (1.75 + 0.15 * pu), ce - q * r * 0.12]), Color(1.0, 0.6, 0.2, 0.35))
		# Form je Stufe
		var dk := c.darkened(0.45)
		if tier >= 2:
			# Stern hinter der Scheibe (Stahl: 8 Zacken, Silber und Glutkern: 12)
			var n := 8 if tier == 2 else 12
			draw_colored_polygon(_star(ce, r * 1.32, r * 0.9, n, -PI / 2 + PI / n), dk)
			draw_colored_polygon(_star(ce, r * 1.24, r * 0.86, n, -PI / 2 + PI / n), c.darkened(0.1))
			var hp := _star(ce, r * 1.24, r * 0.86, n, -PI / 2 + PI / n)
			for i in range(0, hp.size(), 2):
				draw_line(ce + (hp[i] - ce) * 0.75, hp[i], c.lightened(0.35), maxf(1.0, r * 0.035))
		else:
			# Zahnkranz mit Nieten
			for i in 12:
				var a := TAU * i / 12.0 + 0.26
				var d := Vector2(cos(a), sin(a))
				draw_line(ce + d * r * 0.85, ce + d * r * 1.18, dk, r * 0.3)
		if tier == 1 or tier == 3:
			_laurel(ce, r, (Color(0.32, 0.6, 0.45) if tier == 1 else Color(0.82, 0.8, 0.72)) if not dim else c.darkened(0.15))
		draw_circle(ce, r * 1.0, dk)
		_metal(ce, r * 0.93, c)
		# Prägung: Ring, Stern in der Mitte (Glutkern: glühender Kern)
		draw_arc(ce, r * 0.72, 0, TAU, 40, c.darkened(0.3), maxf(1.0, r * 0.06))
		draw_arc(ce, r * 0.76, PI * 1.05, PI * 1.6, 12, c.lightened(0.5), maxf(1.0, r * 0.05))
		if glut:
			draw_circle(ce, r * 0.55, Color(0.55, 0.16, 0.03))
			draw_circle(ce, r * 0.46, Color(1.0, 0.5 + 0.15 * pu, 0.14))
			draw_circle(ce, r * 0.3, Color(1.0, 0.78 + 0.1 * pu, 0.45))
			draw_circle(ce, r * 0.15, Color(1.0, 0.97, 0.85))
		else:
			var st := _star(ce, r * 0.5, r * 0.21, 5)
			draw_colored_polygon(_star(ce + Vector2(r * 0.04, r * 0.05), r * 0.5, r * 0.21, 5), c.darkened(0.5))
			draw_colored_polygon(st, c.lightened(0.12) if not dim else c.lightened(0.05))
			for i in range(0, st.size(), 2):
				draw_line(ce, st[i], c.lightened(0.4) if i < 4 else c.darkened(0.2), maxf(1.0, r * 0.03))
		if dim:
			return
		# Lichtreflex: ein schräger Streifen läuft alle paar Sekunden über die Scheibe
		var per := 2.6 if big else 4.2
		var ph := fmod(t, per) / 1.1
		if ph < 1.0:
			var x := lerpf(-1.6, 1.6, ph) * r
			var dir := Vector2(1, -1).normalized()
			var nrm := Vector2(1, 1).normalized()
			var c0 := ce + nrm * x
			var bw := r * 0.28
			var band := PackedVector2Array([c0 - nrm * bw + dir * r * 3, c0 + nrm * bw + dir * r * 3, c0 + nrm * bw - dir * r * 3, c0 - nrm * bw - dir * r * 3])
			for poly in Geometry2D.intersect_polygons(band, _circle(ce, r * 0.93)):
				draw_colored_polygon(poly, Color(1, 1, 1, 0.38))
			var thin := PackedVector2Array([c0 + nrm * (bw * 1.6) + dir * r * 3, c0 + nrm * (bw * 2.0) + dir * r * 3, c0 + nrm * (bw * 2.0) - dir * r * 3, c0 + nrm * (bw * 1.6) - dir * r * 3])
			for poly in Geometry2D.intersect_polygons(thin, _circle(ce, r * 0.93)):
				draw_colored_polygon(poly, Color(1, 1, 1, 0.25))
		# Funkeln: kleine Lichtsterne am Rand
		var nsp := 3 if big else 1
		for k in nsp:
			var tt := fmod(t * (0.8 + k * 0.23) + k * 0.7, 2.0)
			if tt < 0.6:
				var a2 := -PI * 0.75 + k * 2.1 + floorf(t * (0.8 + k * 0.23) / 2.0) * 1.3
				var sp := ce + Vector2(cos(a2), sin(a2)) * r * (0.95 if tier < 2 else 1.15)
				var s := sin(tt / 0.6 * PI) * r * 0.42
				var col := Color(1, 0.95, 0.8, 0.95)
				if s > 0.5:
					draw_colored_polygon(_star(sp, s, s * 0.16, 4, 0.0), col)
					draw_circle(sp, maxf(1.0, s * 0.14), Color(1, 1, 1))

## Verleihung einer neuen Medaille nach dem Sieg: dunkler Hintergrund,
## drehende Lichtstrahlen, die Medaille fällt mit Wucht herein, Funken sprühen.
class MedalShow extends Control:
	var tier := 0
	var t := 0.0
	var flash := 0.0
	var sparks := []   ## [pos, vel, life, max]
	var col := Color.WHITE
	var medal: Control
	signal done
	func _init(ti: int) -> void:
		tier = ti
		col = Data.hexcol(Data.MEDALS[ti].c)
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	func burst(n: int) -> void:
		var ce := _ce()
		for i in n:
			var a := randf() * TAU
			var v := randf_range(180, 620)
			sparks.append([ce + Vector2(cos(a), sin(a)) * 60, Vector2(cos(a), sin(a)) * v, 0.0, randf_range(0.6, 1.5)])
	func _ce() -> Vector2:
		if is_instance_valid(medal) and medal.size.x > 0:
			return medal.global_position - global_position + medal.size * Vector2(0.5, 0.66)
		return Vector2(size.x * 0.5, size.y * 0.4)
	func _process(dt: float) -> void:
		t += dt
		flash = maxf(0.0, flash - dt * 2.2)
		if randf() < dt * 14.0:
			var ce := _ce()
			sparks.append([ce + Vector2(randf_range(-260, 260), randf_range(80, 220)), Vector2(randf_range(-20, 20), randf_range(-90, -40)), 0.0, randf_range(1.5, 3.0)])
		for s in sparks:
			s[2] += dt
			s[1].y += 260.0 * dt * (1.0 if s[3] < 1.6 else -0.1)
			s[1] *= 1.0 - dt * 0.8
			s[0] += s[1] * dt
		sparks = sparks.filter(func(s): return s[2] < s[3])
		queue_redraw()
	func _draw() -> void:
		var ce := _ce()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.02, 0.9 * modulate.a))
		var glut := tier == Data.MEDALS.size() - 1
		var rc := Color(1.0, 0.55, 0.2) if glut else col.lightened(0.3)
		var rl := size.length()
		for i in 18:
			var a := TAU * i / 18.0 + t * 0.12
			var d := Vector2(cos(a), sin(a))
			var q := Vector2(-d.y, d.x)
			draw_polygon(PackedVector2Array([ce, ce + d * rl + q * rl * 0.09, ce + d * rl - q * rl * 0.09]),
				PackedColorArray([Color(rc, 0.22), Color(rc, 0.0), Color(rc, 0.0)]))
		for i in 6:
			draw_circle(ce, 260.0 - i * 38.0, Color(rc, 0.035))
		for s in sparks:
			var f: float = 1.0 - s[2] / s[3]
			var v: Vector2 = s[1]
			draw_line(s[0], s[0] - v * 0.03, Color(1.0, 0.75 + 0.2 * f, 0.4, f), 2.0)
		if flash > 0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 0.85, flash * 0.6))

## Nach einem Sieg: die neue Medaille feierlich überreichen (einmal, dann gelöscht)
func medal_check() -> void:
	var n := int(Data.S.get("medal_neu", 0))
	if n <= 0:
		return
	Data.S.erase("medal_neu")
	Data.save()
	medal_show(n)

## Verleihung der Medaille des n-ten Siegs
func medal_show(n: int) -> void:
	var ti := clampi(n, 1, Data.MEDALS.size()) - 1
	var ov := MedalShow.new(ti)
	ov.z_index = 50
	add_child(ov)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(cc)
	var v := UI.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(v)
	var mi := MedalIcon.new(ti, 230)
	mi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(mi)
	ov.medal = mi
	var sp := Control.new()
	sp.custom_minimum_size.y = 26
	v.add_child(sp)
	var texts: Array[Control] = []
	var l1 := UI.lbl("NEUE MEDAILLE", "H3")
	l1.add_theme_color_override("font_color", Data.C_ACC)
	l1.add_theme_font_size_override("font_size", 18)
	texts.append(l1)
	var nm: String = Data.MEDALS[ti].n
	if n > Data.MEDALS.size():
		nm += "  × %d" % (n - Data.MEDALS.size() + 1)
	var l2 := UI.lbl(nm.to_upper(), "H2")
	l2.add_theme_font_override("font", UI.title_font(3))
	l2.add_theme_font_size_override("font_size", 50)
	l2.add_theme_color_override("font_color", Data.hexcol(Data.MEDALS[ti].c).lightened(0.15))
	l2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l2.add_theme_constant_override("shadow_offset_y", 3)
	texts.append(l2)
	var md: Array = Data.S.get("medals", [])
	var sub := "%d. Sieg" % n
	if not md.is_empty():
		var wh := _medal_when(md[-1])
		if wh != "":
			sub += " · " + wh
	texts.append(UI.lbl(sub, "Note"))
	var o: Dictionary = Data.outfit_of_win(n)
	if not o.is_empty():
		var lo := UI.lbl("Neues Outfit freigeschaltet: %s" % o.n, "H3")
		lo.add_theme_font_size_override("font_size", 17)
		texts.append(lo)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var sp2 := Control.new()
	sp2.custom_minimum_size.y = 14
	texts.append(sp2)
	texts.append(bh)
	var close := func(to_tab: bool):
		if not is_instance_valid(ov) or ov.get_meta("closing", false):
			return
		ov.set_meta("closing", true)
		var tw := ov.create_tween()
		tw.tween_property(ov, "modulate:a", 0.0, 0.3)
		tw.tween_callback(ov.queue_free)
		if to_tab:
			_tab("med", false)
		elif Sfx.pad_on:
			focus_first.call_deferred()
	var wb := UI.btn("WEITER", func(): close.call(false), "Go")
	wb.custom_minimum_size.x = 200
	if not o.is_empty():
		var ob := UI.btn("Outfit anziehen", func():
			_pick_outfit(o.id)
			close.call(true))
		ob.custom_minimum_size.x = 200
		bh.add_child(ob)
	bh.add_child(wb)
	for c in texts:
		if c is Label:
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.modulate.a = 0.0
		v.add_child(c)
	# Ablauf: abdunkeln, Medaille fällt herein, Aufprall mit Blitz und Funken, Texte
	ov.modulate.a = 0.0
	mi.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(ov):
		return
	mi.pivot_offset = mi.size * Vector2(0.5, 0.66)
	mi.scale = Vector2(3.4, 3.4)
	mi.rotation = -0.55
	var tw := ov.create_tween()
	tw.tween_property(ov, "modulate:a", 1.0, 0.3)
	tw.tween_property(mi, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(mi, "scale", Vector2(0.9, 0.9), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "rotation", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		ov.flash = 1.0
		ov.burst(110)
		Sfx.play("impact")
		Sfx.play("fanfare")
		Sfx.rumble(0.6, 0.8, 350))
	tw.tween_property(mi, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in texts.size():
		tw.parallel().tween_property(texts[i], "modulate:a", 1.0, 0.35).set_delay(0.15 + i * 0.12)
	tw.tween_callback(func():
		if Sfx.pad_on:
			wb.grab_focus())

## Text zu einer Medaille: wann und mit wem (fehlt bei nachträglich vergebenen)
func _medal_when(m: Dictionary) -> String:
	if m.get("late", false) or not m.has("at"):
		return ""
	var bias: int = Time.get_time_zone_from_system().get("bias", 0) * 60
	var d := Time.get_datetime_dict_from_unix_time(int(m.at) + bias)
	var t := "%02d.%02d.%d, %02d:%02d Uhr" % [d.day, d.month, d.year, d.hour, d.minute]
	var w: Array = m.get("with", [])
	if w.is_empty():
		return t + " · allein"
	if w.size() == 1:
		return t + " · mit " + str(w[0])
	return t + " · mit " + ", ".join(w.slice(0, w.size() - 1)) + " und " + str(w[-1])

## Medaillen im Kopf neben dem Logo
func _medal_strip() -> void:
	for c in medal_box.get_children():
		c.queue_free()
	var md: Array = Data.S.get("medals", [])
	for i in mini(md.size(), Data.MEDALS.size()):
		var mi := MedalIcon.new(i, 42)
		var tx := "%s · %d. Sieg" % [Data.MEDALS[i].n, i + 1]
		var wh := _medal_when(md[i] if i < Data.MEDALS.size() - 1 else md[-1])
		if wh != "":
			tx += "\n" + ("zuletzt: " if i == Data.MEDALS.size() - 1 and md.size() > Data.MEDALS.size() else "") + wh
		mi.tooltip_text = tx
		mi.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mi.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_tab("med", false))
		medal_box.add_child(mi)
	if md.size() > Data.MEDALS.size():
		var l := UI.lbl("×%d" % (md.size() - Data.MEDALS.size() + 1), "Big")
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", Color("#ff8a3a"))
		medal_box.add_child(l)
	_take_tips(medal_box)

var _pv_r: Node            ## Hilfsobjekt aus raid.gd zum Anziehen der Vorschau-Figur
var _pv_pm: Node3D
var _pv_run: Runner

func _med_tab() -> void:
	var md: Array = Data.S.get("medals", [])
	var c := _cols(2)
	var a := _card(c[0], "Medaillen  ·  %d Sieg%s" % [md.size(), "" if md.size() == 1 else "e"])
	for i in Data.MEDALS.size():
		var hb := UI.hbox(14)
		hb.custom_minimum_size.y = 44
		var got := i < md.size()
		var mi := MedalIcon.new(i, 44, not got)
		mi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(mi)
		var tv := UI.vbox(-2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.mouse_filter = Control.MOUSE_FILTER_PASS
		var title: String = Data.MEDALS[i].n
		var last := i == Data.MEDALS.size() - 1
		if last and md.size() > Data.MEDALS.size():
			title += "  × %d" % (md.size() - Data.MEDALS.size() + 1)
		var tl := UI.lbl(title, "H3")
		tl.add_theme_font_size_override("font_size", 16)
		if not got:
			tl.add_theme_color_override("font_color", Data.C_MUTE)
		tv.add_child(tl)
		var sub := ""
		if got:
			var wh := _medal_when(md[-1] if last else md[i])
			if last and md.size() > Data.MEDALS.size():
				sub = "%d. bis %d. Sieg" % [i + 1, md.size()]
				if wh != "":
					sub += " · zuletzt " + wh
			else:
				sub = "%d. Sieg" % (i + 1)
				if wh != "":
					sub += " · " + wh
			hb.tooltip_text = sub + "\nBelohnung: Outfit %s" % Data.OUTFITS[i + 1].n
		else:
			sub = "kommt mit dem %d. Sieg · Outfit %s" % [i + 1, Data.OUTFITS[i + 1].n]
		var sl := UI.lbl(sub, "Note")
		sl.add_theme_font_size_override("font_size", 12)
		sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sl.custom_minimum_size.x = 1
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tl.custom_minimum_size.x = 1
		tv.add_child(sl)
		hb.add_child(tv)
		a.add_child(hb)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	a.add_child(sp)
	_para(a, "Jeder Sieg bringt eine Medaille, die ersten fünf auch ein Outfit. Sie bleiben beim Neustart nach dem Sieg, nur „Spielstand zurücksetzen“ löscht sie.")
	# Outfit: Vorschau links, Auswahl rechts
	var b := _card(c[1], "Outfit")
	var row := UI.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(row)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.box(Color("#0f0d0bd0"), Data.C_LINE, 1, 4, 0))
	pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pp.add_child(_preview(Data.outfit_id()))
	row.add_child(pp)
	var lv := UI.vbox(6)
	lv.custom_minimum_size.x = 250
	row.add_child(lv)
	var cur := Data.outfit_id()
	for i in Data.OUTFITS.size():
		var o: Dictionary = Data.OUTFITS[i]
		var open := Data.outfit_open(i)
		var txt: String = ("✓  " if o.id == cur else "") + o.n
		if not open:
			txt = "🔒  %s  ·  %d. Sieg" % [o.n, i]
		var bt := _sbtn(txt, _pick_outfit.bind(o.id), "Pri" if o.id == cur else "", "of_" + o.id)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.custom_minimum_size.y = 38
		bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bt.disabled = not open
		bt.tooltip_text = ("Standard-Outfit, wie bisher." if i == 0 else "Belohnung für den %d. Sieg (%s)." % [i, Data.MEDALS[i - 1].n]) + " Reine Optik: kein Einfluss auf Leben, Schaden oder wie gut dich die Ernter sehen."
		# Farbfelder: Jacke, Hose, Helm, Weste
		var sw := UI.hbox(2)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		sw.position.x -= 76
		sw.visible = open
		for k in [0, 1, 4, 6]:
			var cr := ColorRect.new()
			cr.color = Data.hexcol(o.c[k])
			cr.custom_minimum_size = Vector2(14, 14)
			cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sw.add_child(cr)
		bt.add_child(sw)
		lv.add_child(bt)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sp2)
	_para(lv, "Halstuch und Schlafrolle zeigen im Koop deine Spielerfarbe.")

func _pick_outfit(id: String) -> void:
	if not Data.outfit_open(Data.outfit_idx(id)):
		return
	Data.S.outfit = id
	Data.save()
	Net.update_me()
	refresh()

## 3D-Vorschau der Spielfigur im Outfit, dreht sich langsam
func _preview(outfit: String) -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(200, 300)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	svc.add_child(sv)
	var w := Node3D.new()
	sv.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c9b89a")
	env.environment.ambient_light_energy = 0.6
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffe2b8")
	sun.light_energy = 1.8
	w.add_child(sun)
	sun.look_at_from_position(Vector3(120, 160, 160), Vector3.ZERO, Vector3.UP)
	if _pv_r == null:
		_pv_r = load("res://scripts/raid.gd").new()
	_pv_r.world = w
	_pv_pm = Node3D.new()
	w.add_child(_pv_pm)
	_pv_run = Runner.new()
	_pv_pm.add_child(_pv_run)
	_pv_r.dress(_pv_run, outfit, 0x733826, 0xa8352a)
	_pv_pm.rotation.y = _pv_ang
	var cam := Camera3D.new()
	cam.fov = 24
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 30, 178), Vector3(0, 25, 0), Vector3.UP)
	cam.current = true
	return svc

var _pv_ang := -0.6

func _pv_step(dt: float) -> void:
	if not is_instance_valid(_pv_pm) or not _pv_pm.is_inside_tree():
		return
	_pv_ang += dt * 0.5
	_pv_pm.rotation.y = _pv_ang
	_pv_run.update(0.0, 0.0, false, 0.0, 0.0, dt)

# ---------- Reiter: Raid ----------
func _raid_tab() -> void:
	Data.S.map = Data.cur_map()
	var cs := _cols(2)
	var v := _card(cs[0], "Einsatzgebiet")
	v.add_theme_constant_override("separation", 6)   # sechs Gebiete passen so ohne Scrollen
	v.get_parent().tooltip_text = "Du bleibst im selben Gebiet, bis du sein Senderteil nach Tiefstadt gebracht hast. Dann ist das Gebiet geschafft und das nächste beginnt.\nDas Senderteil wird erst frei, wenn die Aufgabe des Gebiets erfüllt ist (Gebiet 1: 5 Maschinen zerstören; Drohnen und Geschütze zählen 1, Ernter-Läufer und Koloss 2). Der Fortschritt bleibt bei Normal immer, bei Schwer nur wenn du entkommst, bei Albtraum beginnt jeder Raid von vorn.\nJeder Raid dauert höchstens 10 Minuten – danach fällt die Bombe."
	var g := v
	var cur := Data.cur_map()
	for i in Data.MAPS.size():
		var m: Dictionary = Data.MAPS[i]
		var o := Data.map_open(i)
		var sub: String
		var bt: String
		var var_ := ""
		if i == cur:
			sub = "[color=#f2c46b]Dein Gebiet[/color] · [color=#f2a33a]Aufgabe: %s[/color]" % Data.auf_txt(i)
			bt = "Einsatz ✓"
			var_ = "Ziel"
		elif Data.part_done(i):
			sub = "[color=#3fd0b8]Geschafft[/color] · " + _mute("Senderteil gesichert")
			bt = "✓"
		else:
			sub = _mute("🔒 nach %s" % Data.MAPS[i - 1].n)
			bt = "🔒"
		var b := _sbtn(bt, Callable(), var_, "map%d" % i)
		b.disabled = i != cur
		_row(g, m.n if o else "Gesperrtes Gebiet", UI.pips(5, m.diff, Data.C_ACC, 8, 8), sub, [b], (m.d + "\nAufgabe für das Senderteil: " + Data.AUF_D[i] if o else "Wird frei, sobald das Senderteil im Gebiet davor gesichert ist."))
	# Sender: Übersicht über gefundene und offene Teile
	var n := Data.parts_found()
	var sv := _card(cs[1], "Sender Prometheus · %d von %d Teilen" % [n, Data.PARTS.size()])
	var rk := Data.rank()
	sv.get_parent().tooltip_text = "Projekt Prometheus: Mara und ihr Team bauen in Tiefstadt einen Sender, dessen elektromagnetischer Impuls AION und alle ihre Maschinen abschaltet. In der Mitte jedes Gebiets liegt ein Teil, bewacht von Drohnen. Wer mit dem Teil fällt, verliert es wieder.\nSind alle Teile da, ist das Spiel gewonnen – doch AION startet neu: Du steigst einen Rang auf und alles beginnt von vorn, mit härteren Maschinen."
	var ph := UI.hbox(12)
	var sp := UI.pips(Data.PARTS.size(), n, Data.C_OK, 22, 8)
	sp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(sp)
	sv.add_child(ph)
	# Teile in zwei Spalten, damit darunter die Schwierigkeit Platz hat
	var sg := _grid(sv, 2)
	sg.add_theme_constant_override("v_separation", 4)
	for i in Data.PARTS.size():
		var pt: Dictionary = Data.PARTS[i]
		var st: String
		if Data.part_done(i):
			st = "[color=#3fd0b8]✓ gefunden[/color] · " + _mute(Data.MAPS[i].n)
		elif i == cur:
			st = "[color=#f2c46b]◆ liegt in der Mitte von %s[/color]" % Data.MAPS[i].n
		else:
			st = _mute("noch offen")
		var ic := UI.lbl("◆" if Data.part_done(i) else "◇", "Big")
		ic.add_theme_font_size_override("font_size", 14)
		ic.add_theme_color_override("font_color", Data.C_OK if Data.part_done(i) else (Data.C_S3 if i == cur else Data.C_MUTE))
		var pr := _row(sg, pt.n, ic, st, [], pt.d)
		pr.custom_minimum_size.x = 0
		_small_row(pr)
	_stufe_card(cs[1])
	var rl := UI.rich("[color=#a89f8c]Rang [/color][b][color=#e8a33a]%d[/color][/b]%s" % [rk, ("[color=#a89f8c] · Maschinen +%d %% Schaden, angriffslustiger[/color]" % (rk * 10)) if rk > 0 else "[color=#a89f8c] · gewinne, um aufzusteigen[/color]"], 11)
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(rl)

## Schwierigkeit für den nächsten Raid (Normal, Schwer, Albtraum)
func _stufe_card(parent: Control) -> void:
	var v := UI.card(parent, "Schwierigkeit", "CardS")
	v.add_theme_constant_override("separation", 6)
	v.get_parent().tooltip_text = "Gilt für den nächsten Raid und kommt zum Rang dazu. Größere Karte, mehr und stärkere Maschinen, dafür mehr Beute. Im Koop wählt der Gastgeber für alle."
	var hb := UI.hbox(8)
	var cur := Data.stufe()
	for i in Data.STUFEN.size():
		var b := UI.btn(Data.STUFEN[i].n, _pick_stufe.bind(i), "Ziel" if i == cur else "", "stufe%d" % i)
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == cur:
			b.text += " ✓"
		b.disabled = Net.active and not Net.is_host
		hb.add_child(b)
	v.add_child(hb)
	var d := UI.rich(_mute(Data.STUFEN[cur].d), 11)
	v.add_child(d)

func _pick_stufe(i: int) -> void:
	if Net.active and not Net.is_host:
		return
	Data.S.stufe = i
	Data.save()
	if Net.active and Net.is_host:
		Net.set_stufe(i)
	refresh()

## Zusatz für die Startleiste, nur wenn nicht „Normal“
func _stufe_txt(i: int) -> String:
	return "" if i <= 0 else "  ·  " + String(Data.STUFEN[i].n).to_upper()

func _pick_map(i: int) -> void:
	if Data.map_open(i):
		Data.S.map = i
	_act()

# ---------- Reiter: Werkstatt ----------
func _cost_txt(c: Dictionary) -> String:
	var parts := []
	for k in Data.MAT:
		if c[k]:
			var ok: bool = Data.S.mat[k] >= c[k]
			parts.append("[color=%s]%d/%d[/color] %s" % ["#3fd0b8" if ok else "#ff5a4d", Data.S.mat[k], c[k], Data.MN[k]])
	return "[color=#a89f8c]" + " · ".join(parts) + "[/color]"

func _werk_tab() -> void:
	var S := Data.S
	var cs := _cols(2)
	var v := _card(cs[0], "Werkbank")
	for u in Data.UPG:
		var l: int = S.lv[u.id]
		var c := Data.cost(l)
		var mx := l >= Data.MAX
		var btns := []
		if not mx:
			var bb := _sbtn("Bauen", _build_upg.bind(u.id), "Pri", "b_" + u.id)
			bb.disabled = not Data.can_pay(c)
			btns.append(bb)
		_row(v, u.n, UI.pips(Data.MAX, l, Data.C_ACC, 10, 5), _mute("Maximal") if mx else _cost_txt(c), btns, u.d)
	_haendler(cs[1])

## Händler: Material tauschen (3 : 1) oder mit Credits kaufen.
## Steht in Werkstatt, Waffen und Ausrüstung.
func _haendler(parent: Control) -> void:
	var S := Data.S
	var h := _card(parent, "Händler")
	h.get_parent().tooltip_text = "Tauschen 3 : 1 oder Material mit Credits kaufen.\nCredits gibt es nach jeder Extraktion: 1 je Schrott, 1 je Elektronik, 3 je Glutkern und 1 je besiegtem Gegner."
	h.add_child(_sub("Tauschen · 3 : 1"))
	var g := _grid(h, 2)
	g.add_theme_constant_override("v_separation", 6)
	g.add_theme_constant_override("h_separation", 8)
	for pr in [["s", "e"], ["s", "k"], ["e", "s"], ["e", "k"], ["k", "s"], ["k", "e"]]:
		var b := _sbtn("3 %s → 1 %s" % [Data.MN[pr[0]], Data.MN[pr[1]]], _trade.bind(pr[0], pr[1]), "", "t" + pr[0] + pr[1])
		b.disabled = S.mat[pr[0]] < 3
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Tausch 3 : 1"
		g.add_child(b)
	h.add_child(_sub("Kaufen · du hast %d Credits" % S.cr))
	var g2 := _grid(h, 1)
	g2.add_theme_constant_override("v_separation", 6)
	for k in Data.MAT:
		var o: Dictionary = Data.BUY[k]
		var b := _sbtn("%d %s kaufen · %d Credits" % [o.n, Data.MN[k], o.cr], _buy.bind(k), "", "buy" + k)
		b.disabled = S.cr < o.cr
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Credits gibt es nach jeder Extraktion: 1 je Schrott, 1 je Elektronik, 3 je Glutkern und 1 je besiegtem Gegner."
		g2.add_child(b)

func _sub(t: String) -> Label:
	var l := UI.lbl(t, "H3")
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Data.C_MUTE)
	return l

func _buy(k: String) -> void:
	var o: Dictionary = Data.BUY[k]
	if Data.S.cr >= o.cr:
		Data.S.cr -= o.cr
		Data.S.mat[k] += o.n
		Sfx.play("loot")
	_act()

func _waff_tab() -> void:
	var S := Data.S
	var cs := _cols(2)
	var v := _card(cs[0], "Waffen")
	v.get_parent().tooltip_text = "Slot 1: immer Start- bzw. Sturmgewehr. Slot 2: Schrotflinte, Präzisionsgewehr oder Raketenwerfer. Im Raid mit Y wechseln."
	var g := v
	# Anzeige: oben Slot 1 (fest), deutlich abgetrennt darunter Slot 2 in fester Reihenfolge
	# (Schrotflinte, Präzisionsgewehr, Raketenwerfer). Data.WP_ORDER bleibt unverändert (Koop-Nummern).
	v.add_child(_sub("Slot 1 · immer dabei"))
	for id in ["rf", "ar"] + Data.WP_SLOT2:
		# Startgewehr nur, solange man es hat; das Sturmgewehr ersetzt es
		if id == "rf" and not S.own.has(id):
			continue
		if id == Data.WP_SLOT2[0]:
			var sp := Control.new()
			sp.custom_minimum_size.y = 4
			v.add_child(sp)
			v.add_child(UI.sep())
			v.add_child(_sub("Slot 2 · eine Waffe wählen"))
		var wp: Dictionary = Data.WP[id]
		var own: bool = S.own.has(id)
		var am: String = Data.AM_N[wp.get("am", "n")]
		var stats := "Schaden %d%s · %s · Magazin %d · %s" % [wp.dmg, (" × %d" % wp.pel) if wp.pel > 1 else "", "Einzelschuss" if wp.get("semi", false) else "%d Schuss/min" % round(60.0 / wp.rate), wp.mag, am]
		var btns := []
		if own and not Data.WP_SLOT2.has(id):
			# Start- bzw. Sturmgewehr liegt immer in Slot 1
			var b := _sbtn("Slot 1 ✓", Callable(), "Ziel", "ws0" + id)
			b.disabled = true
			b.tooltip_text = "Liegt immer in Slot 1."
			b.custom_minimum_size.x = 70
			btns.append(b)
		elif own:
			var on: bool = S.load[1] == id
			var b := _sbtn("Slot 2%s" % (" ✓" if on else ""), _slot.bind(1, id), "Ziel" if on else "", "ws1" + id)
			b.custom_minimum_size.x = 70
			btns.append(b)
		else:
			var b := _sbtn("Herstellen", _make_wp.bind(id), "Pri", "wm" + id)
			b.disabled = not Data.can_pay(wp.cost)
			btns.append(b)
		_row(g, wp.n, null, _mute(am) if own else _cost_txt(wp.cost), btns, wp.d + "\n" + stats)
	_haendler(cs[1])

func _build_upg(id: String) -> void:
	var S := Data.S
	var c := Data.cost(S.lv[id])
	if Data.can_pay(c):
		Data.pay(c)
		S.lv[id] += 1
		Sfx.play("loot")
	_act()

## Slot 2 wählen; nochmal anklicken nimmt die Waffe wieder heraus. Slot 1 bleibt fest.
func _slot(_i: int, id: String) -> void:
	var S := Data.S
	S.load[1] = null if S.load[1] == id else id
	Data.fix_load()
	Sfx.play("swap")
	_act()

func _make_wp(id: String) -> void:
	var S := Data.S
	var c = Data.WP[id].cost
	if Data.can_pay(c):
		Data.pay(c)
		if id == "ar" and S.own.has("rf"):
			# Sturmgewehr ersetzt das Startgewehr
			S.own[S.own.find("rf")] = "ar"
		else:
			S.own.append(id)
			if S.load[1] == null and Data.WP_SLOT2.has(id):
				S.load[1] = id
		Data.fix_load()
		Sfx.play("loot")
	_act()

func _trade(a: String, b: String) -> void:
	if Data.S.mat[a] >= 3:
		Data.S.mat[a] -= 3
		Data.S.mat[b] += 1
	_act()

# ---------- Reiter: Ausrüstung ----------
func _ausr_tab() -> void:
	var S := Data.S
	var lv: int = clampi(int(S.get("ausr", 0)), 0, Data.AUSR.size() - 1)
	var A: Dictionary = Data.AUSR[lv]
	var cs := _cols(2)
	var v := _card(cs[0], "Ausrüstung")
	var tip := "So viel nimmst du in jeden Raid mit.\nPatronen: Start- und Sturmgewehr. Sondermunition: Schrotflinte, Präzisionsgewehr, Raketenwerfer (5 je Rakete). Geladene Magazine zählen mit. Kisten füllen nach, aber nie über die Grenze.\nAb Stufe 1 hast du in jedem Raid einen Notluken-Schlüssel dabei: Er öffnet die Notluke sofort.\nDie Ausrüstungsstufe ist auch deine Stufe oben rechts: jede Stufe +%d Leben, +%d Ausdauer." % [Data.LV_HP, Data.LV_ST]
	v.get_parent().tooltip_text = _tip(tip)
	var big := UI.hbox(6)
	_mini_chip(big, str(A.ammo), "Patronen")
	_mini_chip(big, str(A.sp), "Sondermun.")
	_mini_chip(big, str(A.med), "Verband" if A.med == 1 else "Verbände")
	_mini_chip(big, "✓" if int(A.get("key", 0)) > 0 else "–", "Lukenschlüssel")
	_row(v, "Stufe %d" % lv, UI.pips(Data.AUSR.size() - 1, lv, Data.C_ACC, 14, 6), "", [], tip)
	v.add_child(big)
	if lv < Data.AUSR.size() - 1:
		var nx: Dictionary = Data.AUSR[lv + 1]
		var ab := _sbtn("Ausbauen", _build_ausr, "Pri", "b_ausr")
		ab.disabled = not Data.can_pay(nx.cost)
		_row(v, "Nächste: Stufe %d" % (lv + 1), null, _cost_txt(nx.cost), [ab], "Stufe %d: %d Patronen · %d Sondermunition · %d %s%s" % [lv + 1, nx.ammo, nx.sp, nx.med, "Verband" if nx.med == 1 else "Verbände", " · Notluken-Schlüssel" if int(nx.get("key", 0)) > 0 else ""])
	else:
		_row(v, "Maximal ausgebaut", null, "", [], "")
	var t := _card(cs[0], "Alle Stufen")
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 3)
	for hdr in ["Stufe", "Patronen", "Sondermun.", "Verbände", "Schlüssel"]:
		var l := UI.lbl(hdr, "H3")
		l.add_theme_font_size_override("font_size", 13)
		g.add_child(l)
	for i in Data.AUSR.size():
		var a: Dictionary = Data.AUSR[i]
		var vals := [str(i), str(a.ammo), str(a.sp), str(a.med), "✓" if int(a.get("key", 0)) > 0 else "–"]
		for k in vals.size():
			var l := UI.lbl(vals[k] + ("  ◀" if i == lv and k == 0 else ""), "Note")
			l.add_theme_font_size_override("font_size", 12)
			if i == lv:
				l.add_theme_color_override("font_color", Data.C_ACC)
			elif i < lv:
				l.add_theme_color_override("font_color", Data.C_INK)
			g.add_child(l)
	t.add_child(g)
	_haendler(cs[1])

func _build_ausr() -> void:
	var S := Data.S
	var lv: int = clampi(int(S.get("ausr", 0)), 0, Data.AUSR.size() - 1)
	if lv >= Data.AUSR.size() - 1:
		return
	var c: Dictionary = Data.AUSR[lv + 1].cost
	if Data.can_pay(c):
		Data.pay(c)
		S.ausr = lv + 1
		Sfx.play("loot")
	_act()

# ---------- Reiter: Story ----------
var story_sel := -1
var story_scroll: ScrollContainer

## Story: links die Kapitel (wie die Gebiete im Raid-Reiter), rechts der Text des gewählten Kapitels
func _story_tab() -> void:
	var S := Data.S
	var n := Data.STORY.size()
	if story_sel < 0 or story_sel >= n or not Data.chapter_open(story_sel):
		# neuestes freies Kapitel zeigen
		story_sel = 0
		for i in n:
			if Data.chapter_open(i):
				story_sel = i
	if not S.seen.has(story_sel):
		S.seen.append(story_sel)
		Data.save()
	var cs := _cols(2)
	var v := _card(cs[0], "Kapitel")
	v.get_parent().tooltip_text = "Projekt Prometheus: Jedes Kapitel gehört zu einem Gebiet und wird frei, sobald das Gebiet frei wird – also mit jedem gesicherten Senderteil. Nach dem Sieg bekommt Kapitel 6 sein Ende.\nStufe %d/%d (wie die Ausrüstung) · %d erfolgreiche Raids · jede Stufe +%d Leben, +%d Ausdauer" % [Data.r_lvl(), Data.max_lvl(), S.ok, Data.LV_HP, Data.LV_ST]
	for i in n:
		var c: Dictionary = Data.STORY[i]
		var o := Data.chapter_open(i)
		var sub: String
		if not o:
			sub = _mute("🔒 %s" % Data.chapter_lock(i))
		elif i == story_sel:
			sub = "[color=#f2c46b]Wird gelesen[/color] · " + _mute("%s · %s" % [c.act, Data.MAPS[i].n])
		else:
			sub = ("[color=#3fd0b8]Neu[/color] · " if not S.seen.has(i) else "") + _mute("%s · %s" % [c.act, Data.MAPS[i].n])
		var bt := ("Lesen ✓" if i == story_sel else "Lesen") if o else "🔒"
		var b := _sbtn(bt, _pick_chapter.bind(i), "Ziel" if i == story_sel else "", "ch%d" % i)
		b.disabled = not o
		_row(v, ("%d · %s" % [i + 1, c.t]) if o else "Gesperrtes Kapitel", UI.pips(n, i + 1, Data.C_ACC, 8, 8), sub, [b], ("%s · %s" % [c.act, c.t]) if o else "Wird frei, sobald %s geschafft ist." % Data.MAPS[i - 1].n)
	# rechts: Text
	var c2: Dictionary = Data.STORY[story_sel]
	var r := _card(cs[1], "Kapitel %d · %s" % [story_sel + 1, c2.t])
	r.get_parent().tooltip_text = "%s · %s" % [c2.act, Data.MAPS[story_sel].n]
	r.add_child(UI.rich("[color=#e8a33a]%s[/color][color=#a89f8c] · %s[/color]" % [c2.act, Data.MAPS[story_sel].n], 13))
	story_scroll = ScrollContainer.new()
	story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_scroll.custom_minimum_size.y = 120
	r.add_child(story_scroll)
	var txt := ""
	for para in Data.chapter_text(story_sel):
		var ps: String = para
		if ps == ps.to_upper() and ps.length() < 60:
			txt += "[center][b][color=#e8a33a]%s[/color][/b][/center]\n\n" % ps
		else:
			txt += ps + "\n\n"
	var tl := UI.rich(txt.strip_edges(), 13)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.fit_content = true
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_constant_override("line_separation", 2)
	var mc := MarginContainer.new()
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_theme_constant_override("margin_right", 14)
	mc.add_child(tl)
	story_scroll.add_child(mc)

func _pick_chapter(i: int) -> void:
	story_sel = i
	refresh(false)
	if Sfx.pad_on:
		_refocus.call_deferred("ch%d" % i)

# ---------- Reiter: Log ----------
func _fmt_t(t: int) -> String:
	return "%d:%02d" % [t / 60, t % 60]

func _log_tab() -> void:
	var S := Data.S
	var L: Array = S.log
	var ok := L.filter(func(x): return x.get("ok", false))
	var val := 0
	for x in ok:
		val += int(x.v)
	var kills := 0
	for x in L:
		kills += int(x.get("kills", 0))
	var v := _card(content, "Raid-Protokoll")
	var sum := UI.hbox(6)
	_mini_chip(sum, str(L.size()), "Raids")
	_mini_chip(sum, ("%d %%" % round(ok.size() * 100.0 / L.size())) if L.size() else "–", "überlebt")
	_mini_chip(sum, str(val), "Wert")
	_mini_chip(sum, str(kills), "Ernter")
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum.add_child(sp)
	var db := _sbtn("Sicher? Nochmal" if del_arm else "Löschen", _del_log, "", "logDel")
	db.disabled = L.is_empty()
	db.tooltip_text = "Protokoll löschen"
	sum.add_child(db)
	v.add_child(sum)
	if L.is_empty():
		return
	var g := _grid(v, 1)
	var bias: int = Time.get_time_zone_from_system().get("bias", 0) * 60
	for x in L.slice(0, mini(6, L.size())):
		var why: String = str(x.get("why", ""))
		var good: bool = x.get("ok", false)
		var ttl: String = "Entkommen" if good else (why if why != "" else "Verloren")
		var d := Time.get_datetime_dict_from_unix_time(int(x.get("at", 0)) + bias)
		var lo: Dictionary = x.get("loot", {"s": 0, "e": 0, "k": 0})
		var wn := []
		for id in x.get("ws", []):
			wn.append(Data.WP[id].n.split(" ")[0] if Data.WP.has(id) else str(id))
		var heals: int = int(x.get("heals", 0))
		var tip := "%s%02d.%02d. %02d:%02d · %s min\n%d Ernter%s · %d %s · %s\n%d Schrott · %d Elektronik · %d Kern%s" % [
			(str(x.map) + " · ") if x.get("map") else "", d.day, d.month, d.hour, d.minute, _fmt_t(int(x.get("t", 0))), int(x.get("kills", 0)),
			(" · %d Läufer" % x.pk) if x.get("pk") else "", heals, "Verband" if heals == 1 else "Verbände", " + ".join(wn), lo.s, lo.e, lo.k, "" if good else " (verloren)"]
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(5, 14)
		bar.color = Data.C_S4 if good else (Data.C_S3 if why == "Aufgegeben" else Data.C_S1)
		var vl := UI.lbl(str(x.v) if good else "0", "Big")
		vl.add_theme_font_size_override("font_size", 18)
		vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not good:
			vl.add_theme_color_override("font_color", Data.C_MUTE)
		var r := _row(g, ttl, bar, _mute("%s · %02d.%02d. %02d:%02d" % [str(x.get("map", "")), d.day, d.month, d.hour, d.minute]), [], tip)
		r.add_child(vl)

func _del_log() -> void:
	if del_arm:
		Data.S.log = []
		del_arm = false
	else:
		del_arm = true
		get_tree().create_timer(3.0).timeout.connect(func():
			if del_arm:
				del_arm = false
				refresh())
	_act()

# ---------- Reiter: Mehr ----------
func _opt_tab() -> void:
	var S := Data.S
	var cs := _cols(4)
	var gr := _card(cs[0], "Grafik")
	var rn := Data.res_name(S.get("res", "") if S.get("res", "") in Data.res_list() else "")
	var fc := int(S.get("fpsc", 0))
	var gitems := [
		["qBtn", "Qualität: " + Data.QL[Data.qlvl()], "Niedrig = am flüssigsten, ohne Schatten · Mittel · Hoch = weiche Schatten und Nebel · Ultra = maximale Details. Gilt ab dem nächsten Raid."],
		["apiBtn", "Grafikschnittstelle: " + Gfx.MODE_N[Gfx.st.mode], "Läuft gerade mit %s. Automatisch = DirectX 12, auf Laptop-Grafik und nach Abstürzen OpenGL. Gilt nach dem Neustart des Spiels." % Gfx.api_name()],
		["resBtn", "Auflösung: " + rn, "Im Fenster: Fenstergröße. Im Vollbild: Auflösung der 3D-Welt – kleiner = flüssiger, Menüs bleiben scharf."],
		["fsBtn", "Vollbild: " + ("An" if S.get("fs", false) else "Aus"), "Spiel bildschirmfüllend oder im Fenster. Schneller Wechsel: F11 oder Alt+Enter."],
		["vsBtn", "VSync: " + ("An" if S.get("vs", true) else "Aus"), "An = kein Bildzerreißen, Bildrate wie der Monitor · Aus = so viele Bilder wie möglich, evtl. Streifen."],
		["fpscBtn", "Bildrate: " + ("Unbegrenzt" if fc == 0 else "max. %d" % fc), "Obergrenze für Bilder pro Sekunde. Niedriger = leiser und kühler, spart Akku."],
		["fpsvBtn", "FPS-Anzeige: " + ("An" if S.get("fpsv", false) else "Aus"), "Zeigt oben rechts, wie viele Bilder pro Sekunde gerade berechnet werden."],
	]
	for it in gitems:
		var b := _sbtn(it[1], _opt.bind(it[0]), "", it[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = it[2]
		gr.add_child(b)
	if Data.embedded():
		var en := UI.lbl("Läuft eingebettet im Godot-Editor: Auflösung und Vollbild wirken hier nicht – nur in der exe.", "Note")
		en.add_theme_font_size_override("font_size", 10)
		en.add_theme_color_override("font_color", Data.C_ACC)
		en.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gr.add_child(en)
	var v := _card(cs[1], "Spiel")
	var items := [
		["sndBtn", "Ton: " + ("An" if S.snd else "Aus"), ""],
		["musBtn", "Menümusik: " + ("Aus" if S.mus == false else "An"), ""],
		["voxBtn", "Sprachausgabe: " + ("Aus" if S.voice == false else "An"), "" if Sfx.voice_ok() else "Auf diesem Gerät nicht unterstützt."],
		["aaBtn", "Zielhilfe: " + {"aus": "Aus", "normal": "Normal", "stark": "Stark"}[Data.aim_assist()], ""],
		["rbBtn", "Vibration: " + {"aus": "Aus", "normal": "Normal", "stark": "Stark"}[S.get("rb", "normal")], "Schüsse, Treffer, Explosionen, Sprint und Flucht."],
		["rbTest", "Vibration testen", ""],
	]
	for it in items:
		var b := _sbtn(it[1], _opt.bind(it[0]), "", it[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = it[2]
		v.add_child(b)
	var wb := _sbtn("Spielstand zurücksetzen…" if not _wipe_ask else "Wirklich? Nochmal klicken", _opt.bind("wipeBtn"), "", "wipeBtn")
	wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb.tooltip_text = "Fängt ganz von vorn an: Material, Ausbauten, Waffen, Senderteile, Rang, Medaillen und Outfits werden gelöscht. Einstellungen bleiben."
	if _wipe_ask:
		wb.add_theme_color_override("font_color", Data.C_BAD)
		wb.add_theme_color_override("font_hover_color", Data.C_BAD)
	v.add_child(wb)
	var qb := _sbtn("Spiel beenden", _opt.bind("quitBtn"), "", "quitBtn")
	qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qb.tooltip_text = "Speichert und schließt das Spiel."
	v.add_child(qb)
	var c := _card(cs[2], "Controller")
	c.get_parent().tooltip_text = "Bei mehreren Controllern wird automatisch der genommen, an dem du gerade drückst."
	pad_diag = UI.rich(_diag_text(), 11)
	c.add_child(pad_diag)
	for it in [
		["psBtn", "Stick-Tempo: " + str(S.get("ps", "normal")).capitalize(), "Wie schnell du dich im Raid mit dem rechten Stick umsiehst."],
		["pinvBtn", "Blick hoch/runter: " + ("Umgekehrt" if S.get("pinv", false) else "Normal"), "Normal = Stick nach oben, Blick nach oben. Umgekehrt = Stick nach oben, Blick nach unten. Gilt nur für den Controller."],
	]:
		var pb := _sbtn(it[1], _opt.bind(it[0]), "", it[0])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.tooltip_text = it[2]
		c.add_child(pb)
	var a := _card(cs[2], "Über das Spiel")
	a.add_child(UI.lbl("Schrottläufer · Nebelwand", "Note"))
	var vl := UI.lbl("Version " + Data.VERSION, "Big")
	vl.add_theme_color_override("font_color", Data.C_S3)
	vl.add_theme_font_size_override("font_size", 16)
	a.add_child(vl)
	if ResourceLoader.exists("res://assets/video/intro_cutscene.ogv"):
		var ib := _sbtn("Briefing", func(): play_intro.emit(), "", "introBtn")
		ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ib.tooltip_text = "Briefing im Schutzraum: der Auftrag mit den sechs Senderteilen. Abbrechen mit jeder Taste oder A."
		a.add_child(ib)
	var cb := _sbtn("Credits", func(): open_credits.emit(), "", "creditsBtn")
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.tooltip_text = "Wer das Spiel gemacht hat und welche Bausteine darin stecken."
	a.add_child(cb)
	var r := _card(cs[3], "Hilfe")
	var rules := [
		["Ziel", "Projekt Prometheus: In der Mitte jedes Gebiets liegt ein Senderteil, bewacht von Drohnen. Es wird erst frei, wenn die Aufgabe des Gebiets erfüllt ist (im ersten Gebiet: 5 Maschinen zerstören). Der Fortschritt bleibt bei Normal, bei Schwer nur nach dem Entkommen, bei Albtraum beginnt jeder Raid von vorn. Nimm es auf und entkomme über einen Ausgang – erst dann ist das Gebiet geschafft. Fällst du mit dem Teil, ist es wieder weg. Mit allen 6 Teilen zündet Mara den Sender und schaltet AION ab: Sieg. Doch AION startet neu – du steigst einen Rang auf und alles beginnt von vorn, mit härteren Maschinen."],
		["Beute", "Kisten plündern und über einen Ausgang entkommen. Was du oben findest, gehört dir erst, wenn du unten bist."],
		["Ausgänge", "A immer offen · B nach 75 s · C braucht Strom · Notluke braucht einen Schlüssel (gibt es ab Ausrüstung Stufe 1). Der Ruf lockt Ernter an."],
		["Verstecken", "Geduckt direkt an einem Busch fast unsichtbar. Blau = ruhig, Gelb = misstrauisch, Rot = Jagd."],
		["Treffer", "Roter Bogen am Bildrand zeigt, woher geschossen wird. Der Schütze wird markiert."],
		["Läufer", "Grün ✓ hilft dir, Rot ✖ greift an. Besiegte lassen einen Beutesack fallen."],
		["Controller", "L3 Sprint · R3 Ducken · A Springen · LT Zielen · RT/RB Feuer · LT+RB Markieren · X Laden · Y Waffe · B Verband · Start Pause · LB/RB Menü"],
		["PC", "WASD · Maus · Shift Sprint · Leertaste Springen · F/Mausrad Markieren · C Ducken · R Laden · 1/2 Waffe · H Verband · P Pause · F11 Vollbild · F12 Screenshot"],
	]
	var g := _grid(r, 1)
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for x in rules:
		var b := _sbtn(x[0], Callable(), "", "help_" + x[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = _tip(x[1])
		g.add_child(b)

func _opt(id: String) -> void:
	var S := Data.S
	match id:
		"qBtn":
			S.q = Data.QN[(Data.qlvl() + 1) % 4]
			Data.apply_window()
		"apiBtn":
			Gfx.set_mode(Gfx.MODES[(Gfx.MODES.find(Gfx.st.mode) + 1) % Gfx.MODES.size()])
			toast_req.emit("Gilt nach dem Neustart des Spiels")
		"resBtn":
			var rl := Data.res_list()
			var cur: String = S.get("res", "")
			S.res = rl[(rl.find(cur) + 1) % rl.size()] if cur in rl else rl[0]
			Data.apply_window()
		"vsBtn":
			S.vs = not S.get("vs", true)
			Data.apply_window()
		"fpscBtn":
			var fl: Array = Data.FPS_CAP
			S.fpsc = fl[(fl.find(int(S.get("fpsc", 0))) + 1) % fl.size()]
			Data.apply_window()
		"fpsvBtn":
			S.fpsv = not S.get("fpsv", false)
			Data.apply_window()
		"fsBtn":
			S.fs = not S.get("fs", false)
			Data.apply_window()
		"quitBtn":
			Data.save()
			get_tree().quit()
			return
		"wipeBtn":
			if not _wipe_ask:
				_wipe_ask = true
				refresh()
				get_tree().create_timer(5.0).timeout.connect(func():
					if _wipe_ask:
						_wipe_ask = false
						if visible:
							refresh())
				return
			_wipe_ask = false
			Data.wipe_progress()
			toast_req.emit("Spielstand zurückgesetzt – neuer Anfang")
			refresh()
			return
		"sndBtn":
			S.snd = not S.snd
			Sfx.apply_sound()
			if S.snd:
				Sfx.music_start()
			else:
				Sfx.music_stop()
		"musBtn":
			S.mus = S.mus == false
			if S.mus:
				Sfx.music_start()
			else:
				Sfx.music_stop()
		"voxBtn":
			S.voice = S.voice == false
			Sfx.hush()
		"aaBtn": S.aa = {"aus": "normal", "normal": "stark", "stark": "aus"}[Data.aim_assist()]
		"psBtn":
			var pl := Data.PAD_S.keys()
			S.ps = pl[(pl.find(S.get("ps", "normal")) + 1) % pl.size()]
		"pinvBtn": S.pinv = not S.get("pinv", false)
		"afBtn": S.af = S.af == false
		"tsBtn": S.ts = {"langsam": "normal", "normal": "schnell", "schnell": "langsam"}[S.get("ts", "normal")]
		"rbBtn":
			S.rb = {"aus": "normal", "normal": "stark", "stark": "aus"}[S.get("rb", "normal")]
			Sfx.rumble(0.4, 0.6, 250)
		"rbTest":
			if not Sfx.pad_on:
				toast_req.emit("Kein Controller erkannt")
				return
			Sfx.rumble(0.3, 0.8, 300)
			get_tree().create_timer(0.4).timeout.connect(func(): Sfx.rumble(0.0, 0.0, 10))
			get_tree().create_timer(0.9).timeout.connect(func(): Sfx.rumble(0.8, 0.2, 250))
			return
	_act()

signal toast_req(t: String)

const BN := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→", JOY_BUTTON_GUIDE: "Home"}

func _diag_text() -> String:
	var l := Input.get_connected_joypads()
	if l.is_empty():
		return "[b][color=#ffc21a]Kein Controller gefunden.[/color][/b]\nController verbinden und eine Taste drücken."
	var out := []
	for d in l:
		var on: bool = d == Sfx.pad_dev
		var pr := []
		for b in BN:
			if Input.is_joy_button_pressed(d, b):
				pr.append(BN[b])
		var lt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
		var rt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
		if lt > 0.3:
			pr.append("LT")
		if rt > 0.3:
			pr.append("RT")
		var ax := []
		for a in 4:
			ax.append("%.1f" % Input.get_joy_axis(d, a))
		out.append("[b][color=%s]%s[/color][/b] %s\n[color=#a89f8c]Layout: %s%s · Sticks %s[/color]" % [
			"#3db54a" if on else "#a89f8c", "✓ aktiv" if on else "○", Input.get_joy_name(d).left(60),
			"Standard" if Input.is_joy_known(d) else "unbekannt", (" · gedrückt: [b]%s[/b]" % " ".join(pr)) if pr.size() else "", " ".join(ax)])
	return "\n".join(out)
