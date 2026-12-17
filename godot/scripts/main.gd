extends Node
## Hauptszene: verbindet Intro, Basis, Raid und die Overlays.

const RaidScript := preload("res://scripts/raid.gd")
const CutsceneScript := preload("res://scripts/cutscene.gd")
const CreditsScript := preload("res://scripts/credits.gd")

var ui_layer: CanvasLayer
var over_layer: CanvasLayer
var root_ui: Control
var hub: Control
var intro: Control
var cutscene: Control
var credits: Control
var _cut_from_intro := false
var story: Control
var story_t: Label
var story_b: RichTextLabel
var story_scroll: ScrollContainer
var story_next: Button
var story_close: Button
var story_i := 0
var pause_o: Control
var coop_leave: Button
var give_up: Button
var coop_note: Label
var res_o: Control
var res_t: Label
var res_p: Label
var res_btn: Button
var toast_p: PanelContainer
var toast_l: Label
var toast_tw: Tween
var raid: Node3D = null
var backdrop: SubViewportContainer
var _focus_shown := false

func _ready() -> void:
	Data.apply_window.call_deferred()
	var th := UI.make_theme()
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)
	root_ui = Control.new()
	root_ui.theme = th
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ui)
	backdrop = preload("res://scripts/backdrop.gd").new()
	root_ui.add_child(backdrop)
	hub = preload("res://scripts/hub.gd").new()
	hub.theme = th
	root_ui.add_child(hub)
	hub.start_raid.connect(start_raid)
	hub.open_story.connect(open_story)
	hub.toast_req.connect(toast)
	hub.play_intro.connect(play_cutscene)
	hub.open_credits.connect(open_credits)
	over_layer = CanvasLayer.new()
	over_layer.layer = 5
	add_child(over_layer)
	var ov := Control.new()
	ov.theme = th
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_layer.add_child(ov)
	_build_story(ov)
	_build_pause(ov)
	_build_result(ov)
	_build_toast(ov)
	# Zwischensequenz „Der Auftrag“ liegt direkt unter dem Startbildschirm,
	# damit der Startbildschirm in das Video überblenden kann
	var cl := CanvasLayer.new()
	cl.layer = 9
	add_child(cl)
	cutscene = CutsceneScript.new()
	cutscene.theme = th
	cl.add_child(cutscene)
	cutscene.finished.connect(_cutscene_done)
	credits = CreditsScript.new()
	credits.theme = th
	cl.add_child(credits)
	credits.closed.connect(_credits_closed)
	var il := CanvasLayer.new()
	il.layer = 10
	add_child(il)
	intro = preload("res://scripts/intro.gd").new()
	intro.theme = th
	il.add_child(intro)
	intro.closed.connect(_intro_closed)
	# Menü erst zeigen, wenn der Startbildschirm ausblendet
	hub.visible = false
	intro.closing_started.connect(func():
		if raid != null:
			return
		# nach dem Startbildschirm: erst die Zwischensequenz, dann die Basis
		if cutscene.play():
			_cut_from_intro = true
		else:
			_show_hub_fade())
	UI.show_focus(Sfx.pad_on)
	Input.joy_connection_changed.connect(func(d, c):
		toast("🎮 Verbunden: " + Input.get_joy_name(d).left(40) if c else "🎮 Controller getrennt")
		if c and hub.visible and not _overlay_open():
			hub.focus_first.call_deferred()
		hub.refresh())
	# benutzter Controller weg (Akku leer, Kabel ab): Pause, im Koop nur das Menü
	Sfx.pad_lost.connect(func():
		if raid and not raid.over and not raid.paused:
			set_pause(true))
	get_tree().root.size_changed.connect(_on_resize)
	Net.notice.connect(toast)
	Net.round_start.connect(_coop_start)
	Net.lost.connect(_coop_lost)

## Der Gastgeber hat den Raid gestartet: alles schließen und los
func _coop_start(cfg: Dictionary) -> void:
	if res_o.visible or raid:
		back_to_hub()
		await get_tree().process_frame
	if intro.visible or cutscene.visible:
		intro.visible = false
		cutscene.stop_now()
	credits.visible = false
	pause_o.visible = false
	toast("Raid wird geladen …")
	await get_tree().process_frame
	await get_tree().process_frame
	start_raid(cfg)

func _coop_lost(txt: String) -> void:
	if raid and raid.co and not raid.over:
		pause_o.visible = false
		raid.co.lost_host()
	else:
		toast(txt)

func _on_resize() -> void:
	pass

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if raid and not raid.over and not raid.paused:
				set_pause(true)
			Data.save()
		NOTIFICATION_WM_CLOSE_REQUEST:
			Data.save()

## Android-Zurück-Taste
func _go_back() -> void:
	if intro.visible or cutscene.visible or credits.visible:
		return
	if story.visible:
		close_story()
	elif res_o.visible:
		back_to_hub()
	elif raid and not raid.over:
		set_pause(not raid.paused)
	else:
		Data.save()
		get_tree().quit()

func _show_hub_fade() -> void:
	hub.visible = true
	hub.modulate.a = 0.0
	create_tween().tween_property(hub, "modulate:a", 1.0, 0.6)

func _intro_closed() -> void:
	if cutscene.visible:
		return  # weiter geht es, wenn die Zwischensequenz endet
	_enter_hub()

## Zwischensequenz aus dem Reiter „Mehr“ erneut abspielen
func play_cutscene() -> void:
	if raid and not raid.over:
		return
	_cut_from_intro = false
	if not cutscene.play():
		toast("Video nicht gefunden")

func _cutscene_done() -> void:
	if _cut_from_intro:
		_cut_from_intro = false
		if raid == null:
			_show_hub_fade()
		_enter_hub()
	else:
		Sfx.music_start()
		hub.refresh(false)
		if Sfx.pad_on:
			hub._refocus.call_deferred("introBtn")

## Credits aus dem Reiter „Mehr“
func open_credits() -> void:
	if raid and not raid.over:
		return
	credits.open()

func _credits_closed() -> void:
	hub.refresh(false)
	if Sfx.pad_on:
		hub._refocus.call_deferred("creditsBtn")

func _enter_hub() -> void:
	Sfx.music_start()
	if raid:
		return
	hub.visible = true
	if Gfx.note != "":
		toast(Gfx.note)
		Gfx.note = ""
	if Data.S.seen.is_empty() and not Data.S.raids:
		hub._tab("gesch", false)
		open_story(0)
	elif Sfx.pad_on:
		hub.focus_first()

func _overlay_open() -> bool:
	return story.visible or pause_o.visible or res_o.visible

# ---------- Overlays ----------
func _dim(parent: Control) -> Control:
	var c := ColorRect.new()
	c.color = Color(0.043, 0.04, 0.03, 0.9)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	parent.add_child(c)
	return c

func _panel(parent: Control, w: float) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var p := PanelContainer.new()
	p.theme_type_variation = "CardAcc"
	p.custom_minimum_size.x = w
	cc.add_child(p)
	var v := UI.vbox(10)
	p.add_child(v)
	return v

func _build_story(ov: Control) -> void:
	story = _dim(ov)
	var cc := MarginContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		cc.add_theme_constant_override("margin_" + s, 16)
	story.add_child(cc)
	var center := HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(center)
	var p := PanelContainer.new()
	p.theme_type_variation = "CardAcc"
	p.custom_minimum_size.x = 620
	center.add_child(p)
	var v := UI.vbox(12)
	p.add_child(v)
	story_t = UI.lbl("", "H2")
	story_t.add_theme_font_size_override("font_size", 28)
	v.add_child(story_t)
	story_scroll = ScrollContainer.new()
	story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(story_scroll)
	story_b = UI.rich("", 17)
	story_b.add_theme_constant_override("line_separation", 5)
	story_scroll.add_child(story_b)
	var hb := UI.hbox(8)
	story_close = UI.btn("Schließen", close_story)
	hb.add_child(story_close)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)
	story_next = UI.btn("Nächstes Kapitel", func(): open_story(story_i + 1), "Pri")
	hb.add_child(story_next)
	v.add_child(hb)
	v.add_child(UI.lbl("Controller: rechter Stick blättert · A wählt · B schließt", "Note"))

func open_story(i: int) -> void:
	var c: Dictionary = Data.STORY[i]
	if not Data.chapter_open(i):
		return
	story_i = i
	if not Data.S.seen.has(i):
		Data.S.seen.append(i)
		Data.save()
	story_t.text = ("%s · Kapitel %d · %s" % [c.act, i + 1, c.t]).to_upper()
	story_b.text = "\n\n".join(Data.chapter_text(i))
	story_scroll.scroll_vertical = 0
	var nx = Data.STORY[i + 1] if i + 1 < Data.STORY.size() else null
	story_next.visible = nx != null and Data.chapter_open(i + 1)
	story.visible = true
	(story_next if story_next.visible else story_close).grab_focus.call_deferred()

func close_story() -> void:
	story.visible = false
	hub.refresh(false)
	if Sfx.pad_on:
		hub._refocus.call_deferred("ch%d" % story_i)

func _build_pause(ov: Control) -> void:
	pause_o = _dim(ov)
	pause_o.color.a = 0.8
	var v := _panel(pause_o, 360)
	var t := UI.lbl("PAUSE", "H2")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 28)
	v.add_child(t)
	v.add_child(UI.btn("WEITER", func(): set_pause(false), "Go"))
	give_up = UI.btn("Aufgeben (Tasche verloren)", func():
		pause_o.visible = false
		if raid and not raid.over:
			raid.paused = false
			raid.end(false, "Aufgegeben"))
	v.add_child(give_up)
	coop_leave = UI.btn("Koop-Gruppe verlassen", func():
		pause_o.visible = false
		if raid and raid.co and not raid.over:
			Net.leave()
			raid.co.lost_host())
	v.add_child(coop_leave)
	coop_note = UI.lbl("Koop: Das Spiel läuft weiter, während dieses Menü offen ist.", "Note", true)
	coop_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(coop_note)
	var n := UI.lbl("Controller: A wählen · B weiter", "Note")
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)

func set_pause(on: bool) -> void:
	if raid == null or raid.over:
		return
	raid.paused = on
	pause_o.visible = on
	coop_leave.visible = raid.co != null
	coop_note.visible = raid.co != null
	give_up.text = "Aufgeben (nur noch zuschauen)" if raid.pvp else "Aufgeben (Tasche verloren)"
	coop_leave.text = "Gruppe verlassen" if raid.pvp else "Koop-Gruppe verlassen"
	coop_note.text = ("PvP" if raid.pvp else "Koop") + ": Das Spiel läuft weiter, während dieses Menü offen ist."
	if on:
		Sfx.hush()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_o.get_child(0).get_child(0).get_child(0).get_child(1).grab_focus.call_deferred()

func _build_result(ov: Control) -> void:
	res_o = _dim(ov)
	var v := _panel(res_o, 420)
	res_t = UI.lbl("", "H2")
	res_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_t.add_theme_font_size_override("font_size", 32)
	v.add_child(res_t)
	res_p = UI.lbl("", "", true)
	res_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_p.add_theme_color_override("font_color", Data.C_MUTE)
	v.add_child(res_p)
	res_btn = UI.btn("ZURÜCK ZUR BASIS", back_to_hub, "Go")
	v.add_child(res_btn)

func show_result(ok: bool, title: String, txt: String) -> void:
	res_t.text = title.to_upper()
	res_t.add_theme_color_override("font_color", Data.C_OK if ok else Data.C_BAD)
	res_p.text = txt
	res_o.visible = true
	res_btn.grab_focus.call_deferred()

func back_to_hub() -> void:
	res_o.visible = false
	if raid:
		raid.queue_free()
		raid = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hub.visible = true
	backdrop.set_active(true)
	Net.update_me()
	hub.refresh(false)
	get_tree().create_timer(0.3).timeout.connect(Sfx.music_start)
	if Sfx.pad_on:
		hub.focus_first.call_deferred()
	hub.medal_check.call_deferred()

func _build_toast(ov: Control) -> void:
	toast_p = PanelContainer.new()
	toast_p.theme_type_variation = "Chip"
	toast_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_l = UI.lbl("", "")
	toast_l.add_theme_font_override("font", UI.f_inter_b)
	toast_p.add_child(toast_l)
	toast_p.modulate.a = 0
	ov.add_child(toast_p)

func toast(t: String) -> void:
	toast_l.text = t
	toast_p.reset_size()
	var w := toast_p.get_combined_minimum_size().x
	toast_p.position = Vector2((get_viewport().get_visible_rect().size.x - w) / 2, -50)
	if toast_tw:
		toast_tw.kill()
	toast_tw = create_tween()
	toast_tw.tween_property(toast_p, "position:y", 12.0, 0.3)
	toast_tw.parallel().tween_property(toast_p, "modulate:a", 1.0, 0.2)
	toast_tw.tween_interval(2.3)
	toast_tw.tween_property(toast_p, "position:y", -50.0, 0.3)
	toast_tw.parallel().tween_property(toast_p, "modulate:a", 0.0, 0.3)

# ---------- Raid ----------
func start_raid(cfg := {}) -> void:
	if raid:
		return
	if Net.active and cfg.is_empty():
		if Net.is_host:
			if not Net.start_round() and not Net.in_round:
				var c := Net.ready_count()
				toast("Noch nicht alle bereit (%d von %d)" % [c[0], c[1]])
		else:
			Net.toggle_ready()
		return
	if Net.joining:
		return
	story.visible = false
	Sfx.music_stop()
	hub.visible = false
	backdrop.set_active(false)
	raid = RaidScript.new()
	raid.cfg = cfg
	raid.ended.connect(show_result)
	raid.pause_req.connect(set_pause)
	add_child(raid)
	move_child(raid, 0)

# ---------- Controller in Menüs ----------
func _process(_dt: float) -> void:
	if _focus_shown != Sfx.pad_on:
		_focus_shown = Sfx.pad_on
		UI.show_focus(Sfx.pad_on)
		hub.refresh()
	if Sfx.pad_on and (not raid or raid.over or raid.paused):
		UI.pulse(Time.get_ticks_msec() / 1000.0)
		var fo := get_viewport().gui_get_focus_owner()
		if fo:
			fo.queue_redraw()
	if Sfx.pad_on and Sfx.pad_dev >= 0 and not credits.visible and (not raid or raid.over or raid.paused):
		var ry := Input.get_joy_axis(Sfx.pad_dev, JOY_AXIS_RIGHT_Y)
		if absf(ry) > 0.2:
			var sc: ScrollContainer = story_scroll if story.visible else hub.scroll
			sc.scroll_vertical += int(ry * 16)

## F11 oder Alt+Enter: Vollbild an/aus – überall im Spiel
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F12:
			_screenshot()
			get_viewport().set_input_as_handled()
			return
		if e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed):
			Data.toggle_fullscreen()
			if hub and hub.visible:
				hub.refresh()
			get_viewport().set_input_as_handled()

## F12: Bildschirmfoto als PNG nach C:\Godot\Schrottlaeufer\Screens
## (geht das nicht, landet es im Spielordner unter user://Screens)
const SHOT_DIR := "C:/Godot/Schrottlaeufer/Screens"

func _screenshot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir := SHOT_DIR
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		dir = "user://Screens"
		DirAccess.make_dir_recursive_absolute(dir)
	var d := Time.get_datetime_dict_from_system()
	var name := "Schrottlaeufer_%04d-%02d-%02d_%02d-%02d-%02d.png" % [d.year, d.month, d.day, d.hour, d.minute, d.second]
	var path := dir.path_join(name)
	if img.save_png(path) == OK:
		Sfx.play("beep")
		toast("📷 Screenshot gespeichert: " + name)
	else:
		toast("Screenshot konnte nicht gespeichert werden")

func _unhandled_input(e: InputEvent) -> void:
	if intro.visible or cutscene.visible or credits.visible:
		return
	var in_raid: bool = raid != null and not raid.over
	if e.is_action_pressed("pad_back"):
		if story.visible:
			close_story()
		elif pause_o.visible:
			set_pause(false)
		else:
			return
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pad_pause"):
		if story.visible:
			close_story()
		elif pause_o.visible:
			set_pause(false)
		elif res_o.visible:
			back_to_hub()
		elif hub.visible and not in_raid:
			start_raid()
		else:
			return
		get_viewport().set_input_as_handled()
	elif hub.visible and not _overlay_open() and (e.is_action_pressed("tab_prev") or e.is_action_pressed("tab_next")):
		hub.switch_tab(1 if e.is_action_pressed("tab_next") else -1)
		get_viewport().set_input_as_handled()
	elif (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up")) and get_viewport().gui_get_focus_owner() == null:
		if story.visible:
			(story_next if story_next.visible else story_close).grab_focus()
		elif hub.visible and not _overlay_open():
			hub.focus_first()
		get_viewport().set_input_as_handled()
