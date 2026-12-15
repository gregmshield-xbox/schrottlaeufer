extends Control
## Zwischensequenz „Der Auftrag“: Video im Vollbild, jederzeit abbrechbar.
## Läuft nach dem Startbildschirm und lässt sich im Reiter „Mehr“ erneut abspielen.

signal finished

const VIDEO := "res://assets/video/intro_cutscene.ogv"

var player: VideoStreamPlayer
var skip_l: Label
var t := 0.0
var closing := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	player = VideoStreamPlayer.new()
	player.expand = true
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.finished.connect(_close)
	add_child(player)
	skip_l = UI.lbl("Überspringen: beliebige Taste · A", "Note")
	skip_l.add_theme_color_override("font_color", Color("#857b6a"))
	skip_l.modulate.a = 0
	add_child(skip_l)

static func available() -> bool:
	return ResourceLoader.exists(VIDEO)

## Startet die Sequenz. Gibt false zurück, wenn das Video fehlt.
func play() -> bool:
	if not available():
		return false
	player.stream = load(VIDEO)
	# Ton-Einstellung des Spiels beachten
	player.volume_db = 0.0 if Data.S.snd else -80.0
	Sfx.music_stop()
	Sfx.hush()
	get_viewport().gui_release_focus()
	t = 0.0
	closing = false
	modulate.a = 1.0
	visible = true
	player.play()
	return true

func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	var s := size
	skip_l.position = Vector2(s.x - skip_l.size.x - 18, s.y - 34)
	skip_l.modulate.a = clampf((t - 1.0) / 0.6, 0, 1) * (1.0 - clampf((t - 6.0) / 1.0, 0, 1) * 0.6)

func _input(e: InputEvent) -> void:
	if not visible or closing:
		return
	var go := false
	if e is InputEventKey and e.pressed and not e.echo:
		go = true
	elif e is InputEventMouseButton and e.pressed:
		go = true
	elif e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK]:
		go = true
	if not go:
		return
	get_viewport().set_input_as_handled()
	# kurzer Schutz, damit der Tastendruck vom Startbildschirm nicht sofort abbricht
	if t < 0.5:
		return
	_close()

## sofort beenden, ohne Überblendung (ein Koop-Raid beginnt)
func stop_now() -> void:
	closing = true
	player.stop()
	player.stream = null
	visible = false

func _close() -> void:
	if closing:
		return
	closing = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func():
		player.stop()
		player.stream = null
		visible = false
		finished.emit())
