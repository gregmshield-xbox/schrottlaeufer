extends Control
## Startbild: wählt die Grafikschnittstelle (siehe gfx.gd) und öffnet dann das Spiel.

const MAIN := "res://scenes/main.tscn"
var pid := -1
var nonce := ""
var t := 0.0

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#13110e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if Gfx.child:
		# das zweite Fenster; "kind" hat der erste Prozess schon eingetragen
		Gfx.begin(Gfx.st.kind)
		_go()
		return
	var test := OS.has_environment("SL_GFX_TEST")
	if not (OS.has_feature("template") and (OS.get_name() == "Windows" or test)) or DisplayServer.get_name() == "headless" or not Gfx.opengl():
		_go()
		return
	Gfx.check_last()
	var w: String = Gfx.want()
	if test:
		w = "dx12"
	if w == "opengl":
		Gfx.begin("opengl")
		_go()
		return
	nonce = "%d" % (Time.get_unix_time_from_system() * 1000.0)
	Gfx.st.kind = w
	Gfx.write()
	var lg := ProjectSettings.globalize_path(Gfx.LOGF)
	var args := ["--log-file", lg, "--rendering-method", "forward_plus", "--rendering-driver", "d3d12" if w == "dx12" else "vulkan", "--", "--sl-kind=" + nonce]
	if test:
		args = ["--log-file", lg, "--rendering-driver", "opengl3", "--", "--sl-kind=" + nonce]
	pid = OS.create_process(OS.get_executable_path(), args)
	if pid <= 0:
		Gfx.begin("opengl")
		_go()
		return
	var l := Label.new()
	l.text = "Schrottläufer startet …"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color("#a89f8c"))
	add_child(l)

func _process(dt: float) -> void:
	if pid <= 0:
		return
	t += dt
	if FileAccess.file_exists(Gfx.OKF) and FileAccess.get_file_as_string(Gfx.OKF) == nonce or t > 90.0:
		pid = -1
		get_tree().quit()
		return
	if OS.is_process_running(pid):
		return
	pid = -1
	# zweites Fenster ist weg: vom Spieler geschlossen oder abgestürzt?
	var j = JSON.parse_string(FileAccess.get_file_as_string(Gfx.FILE))
	if typeof(j) == TYPE_DICTIONARY and j.get("clean", false) and t > 1.0 and j.get("kind", "") != "" and j.get("seen", "") == nonce:
		get_tree().quit()
		return
	print("Gfx: ", Gfx.st.kind, " ist beim Start abgestürzt, weiter mit OpenGL")
	Gfx.st.bad = true
	Gfx.st.mode = "auto"
	Gfx.note = "Deine Grafikkarte kommt mit DirectX 12 nicht zurecht. Das Spiel läuft jetzt mit OpenGL."
	Gfx.begin("opengl")
	_go()

func _go() -> void:
	get_tree().change_scene_to_file.call_deferred(MAIN)
