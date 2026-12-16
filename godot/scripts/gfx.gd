extends Node
## Grafikschnittstelle (Autoload "Gfx"): DirectX 12, Vulkan oder OpenGL.
## Die exe startet immer zuerst mit OpenGL, weil das auf praktisch jedem PC läuft. Auf starken PCs
## öffnet boot.tscn dann ein zweites Fenster mit DirectX 12 und schließt das erste, sobald dort
## Bilder zu sehen sind. Stürzt das zweite ab, geht es im ersten einfach mit OpenGL weiter.

const FILE := "user://grafik.json"
## eigenes Protokoll des zweiten Fensters (godot.log gehört noch dem ersten)
const LOGF := "user://logs/spiel.log"
const OKF := "user://grafik_ok.txt"
const MODES := ["auto", "dx12", "vulkan", "opengl"]
const MODE_N := {"auto": "Automatisch", "dx12": "DirectX 12", "vulkan": "Vulkan", "opengl": "OpenGL"}

var st := {"mode": "auto", "bad": false, "kind": "", "clean": true, "n": 0, "seen": ""}
var child := false        ## dieses Programm wurde von boot.tscn gestartet
var nonce := ""
var note := ""            ## einmaliger Hinweis fürs Menü
var _f := 0
var _t := 0.0
var _told := false
## Foto-Boden (seit 1.00050): Gelände und Felsen mit Foto-Texturen. Zum Vergleich abschaltbar mit SL_FOTO=0
var foto := OS.get_environment("SL_FOTO") != "0"

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sl-kind="):
			child = true
			nonce = a.trim_prefix("--sl-kind=")
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if typeof(j) == TYPE_DICTIONARY:
		for k in st:
			if j.has(k) and typeof(j[k]) == typeof(st[k]) or (k == "n" and j.has(k)):
				st[k] = j[k]
	if not st.mode in MODES:
		st.mode = "auto"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(child)

func write() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(st))

func opengl() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

func api_name() -> String:
	return "OpenGL" if opengl() else {"d3d12": "DirectX 12", "vulkan": "Vulkan"}.get(RenderingServer.get_current_rendering_driver_name(), "?")

## Eingebaute Laptop-Grafik (Intel außer Arc, AMD ohne eigene Karte)
static func weak(n: String) -> bool:
	n = n.to_lower()
	if n.contains("intel"):
		return not n.contains("arc")
	return n.contains("radeon(tm) graphics") or n.contains("radeon graphics") or n.contains("vega") or n.contains("basic render") or n.contains("llvmpipe")

func is_weak() -> bool:
	return weak(RenderingServer.get_video_adapter_name())

## Womit soll gespielt werden?
func want() -> String:
	if st.mode != "auto":
		return st.mode
	return "opengl" if st.bad or is_weak() else "dx12"

## Letzte Sitzung auswerten: nach einem Grafikabsturz merkt sich "Automatisch" OpenGL
func check_last() -> void:
	var fine: bool = st.clean or st.kind in ["", "opengl"]
	st.clean = true
	if fine:
		return
	st.n = int(st.n) + 1
	var bad := int(st.n) >= 2 or _gpu_lost()
	if bad:
		st.bad = true
		st.n = 0
		if st.mode != "auto":
			st.mode = "auto"
		note = "Nach einem Grafikabsturz läuft das Spiel jetzt mit OpenGL. Ändern: Mehr → Grafikschnittstelle"
	write()

## Steht im Protokoll der letzten Sitzung, dass die Grafikkarte ausgestiegen ist?
func _gpu_lost() -> bool:
	if not FileAccess.file_exists(LOGF):
		return false
	var t := FileAccess.get_file_as_string(LOGF).to_lower()
	return t.contains("device was lost") or t.contains("0x887a") or t.contains("device removed") or t.contains("device_removed")

func begin(kind: String) -> void:
	st.kind = kind
	st.clean = false
	st.seen = nonce
	write()

func set_mode(m: String) -> void:
	st.mode = m
	st.bad = false
	st.n = 0
	write()

## Läuft das zweite Fenster? Nach einigen gezeichneten Bildern dem ersten Bescheid geben
func _process(dt: float) -> void:
	_f += 1
	_t += dt
	if not _told and _f > 60 and _t > 2.0:
		_told = true
		var f := FileAccess.open(OKF, FileAccess.WRITE)
		if f:
			f.store_string(nonce)
	# eine Weile ohne Absturz: frühere Einzelfälle vergessen
	if _t > 600.0:
		st.n = 0
		write()
		set_process(false)

func _exit_tree() -> void:
	if st.kind != "" and not st.clean and (child or opengl()):
		st.clean = true
		write()
