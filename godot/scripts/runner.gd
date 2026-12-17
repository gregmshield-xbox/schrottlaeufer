class_name Runner
extends Node3D
## Animierte Spielfigur aus den Quaternius-Paketen (Universal Base Characters +
## Universal Animation Library). Kleidung über eine Maske, Ausrüstung an Knochen.
## Blickrichtung +x wie im übrigen Spiel, Maße in Spieleinheiten (1 m ≈ 27,6).

const S := 27.6
const UPPER := ["spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r",
	"lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]
const FINGERS := ["index", "middle", "pinky", "ring", "thumb"]

static var _lib: AnimationLibrary
static var _scenes := {}
static var _tex := {}
static var _char_sh: Shader
static var _fig_sh: Shader
static var _outline: ShaderMaterial
static var _eye: ShaderMaterial
static var _brow: ShaderMaterial

var ch: Node3D
var sk: Skeleton3D
var tree: AnimationTree
var body: ShaderMaterial
var head_pt: Node3D   ## Ausrüstung am Kopf (Spieleinheiten, +x vorne, +y oben, +z rechts)
var back_pt: Node3D   ## am Rücken (spine_03)
var neck_pt: Node3D   ## am Hals
var hand_pt: Node3D   ## Waffe in der rechten Hand, Lauf zeigt nach +x
var hip_pt: Node3D    ## am Becken (Gürtel, Taschen)
var gait := 0.0
var dead := false
var _hit := false

static func _load(path: String):
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]

func setup(female: bool, cols: Dictionary) -> void:
	var key := "f" if female else "m"
	if not _scenes.has(key):
		_scenes[key] = load("res://assets/characters/runner_%s.glb" % key)
	if _lib == null:
		_lib = load("res://assets/characters/anims.res")
		_char_sh = load("res://shaders/toon_char.gdshader")
		_outline = ShaderMaterial.new()
		_outline.shader = load("res://shaders/outline.gdshader")
		_outline.set_shader_parameter("thickness", 0.011)
		_eye = ShaderMaterial.new()
		_eye.shader = load("res://shaders/toon.gdshader")
		_eye.set_shader_parameter("use_tex", true)
		_eye.set_shader_parameter("albedo_tex", _load("res://assets/characters/eye.png"))
		_eye.set_shader_parameter("rim_strength", 0.0)
		_brow = ShaderMaterial.new()
		_brow.shader = load("res://shaders/toon.gdshader")
		_brow.set_shader_parameter("albedo", Color("#3a2a1e"))
	ch = _scenes[key].instantiate()
	ch.scale = Vector3.ONE * S
	ch.rotation.y = PI / 2
	add_child(ch)
	sk = ch.get_node("Armature/Skeleton3D")
	body = ShaderMaterial.new()
	var foto := Gfx.foto and OS.get_environment("SL_FIGUR") != "0"
	if foto:
		# Foto-Look: echte Licht-Berechnung, Stoff und Leder mit Relief, Dreck unten, keine Comic-Kontur
		if _fig_sh == null:
			_fig_sh = load("res://shaders/figur.gdshader")
		body.shader = _fig_sh
		body.set_shader_parameter("stoff_alb", _load("res://assets/textures/foto/denim_fabric_03_alb.webp"))
		body.set_shader_parameter("stoff_nrm", _load("res://assets/textures/foto/denim_fabric_03_nrm.webp"))
		body.set_shader_parameter("leder_nrm", _load("res://assets/textures/foto/brown_leather_nrm.webp"))
	else:
		body.shader = _char_sh
	body.set_shader_parameter("skin_tex", _load("res://assets/characters/skin_%s.png" % key))
	body.set_shader_parameter("mask_tex", _load("res://assets/characters/mask_%s.png" % key))
	for k in ["jacket", "pants", "boots", "gloves", "skin_tint"]:
		if cols.has(k):
			body.set_shader_parameter(k, cols[k])
	body.set_shader_parameter("cam_fill", 0.1 if foto else 0.16)
	if not foto:
		body.next_pass = _outline
	for mi in sk.get_children():
		if mi is MeshInstance3D:
			var n := String(mi.name).to_lower()
			mi.material_override = _eye if n.contains("eye") and not n.contains("brow") else (_brow if n.contains("brow") else body)
	# Haltung der Hände beim Zielen bestimmen, damit die Waffe richtig in der Hand liegt
	var ap := AnimationPlayer.new()
	ch.add_child(ap)
	ap.add_animation_library("", _lib)
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.15, true)
	var hand_pose := sk.get_bone_global_pose(sk.find_bone("hand_r"))
	ap.stop()
	ch.remove_child(ap)
	ap.free()
	sk.reset_bone_poses()
	var gear_basis := Basis.from_euler(Vector3(0, -PI / 2, 0)).scaled(Vector3.ONE / S)
	head_pt = _attach("Head", Transform3D(gear_basis, Vector3.ZERO))
	back_pt = _attach("spine_03", Transform3D(gear_basis, Vector3.ZERO))
	neck_pt = _attach("neck_01", Transform3D(gear_basis, Vector3.ZERO))
	if sk.find_bone("pelvis") >= 0:
		hip_pt = _attach("pelvis", Transform3D(gear_basis, Vector3.ZERO))
	var d := Transform3D(gear_basis, hand_pose.origin + Vector3(0, 0.06, 0.01))
	hand_pt = _attach("hand_r", hand_pose.affine_inverse() * d)
	_build_tree()

func _attach(bone: String, local: Transform3D) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	var n := Node3D.new()
	n.transform = local
	ba.add_child(n)
	return n

func _anim(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = n
	return a

func _filter(node: AnimationNode) -> void:
	node.filter_enabled = true
	for b in sk.get_bone_count():
		var bn := sk.get_bone_name(b)
		var up := UPPER.has(bn)
		for f in FINGERS:
			if bn.begins_with(f):
				up = true
		if up:
			node.set_filter_path(NodePath("Armature/Skeleton3D:" + bn), true)

func _build_tree() -> void:
	var bt := AnimationNodeBlendTree.new()
	var move := AnimationNodeBlendSpace1D.new()
	move.min_space = 0
	move.max_space = 3
	move.sync = true
	move.add_blend_point(_anim("Idle"), 0, -1, "Idle")
	move.add_blend_point(_anim("Walk"), 1, -1, "Walk")
	move.add_blend_point(_anim("Jog_Fwd"), 2, -1, "Jog_Fwd")
	move.add_blend_point(_anim("Sprint"), 3, -1, "Sprint")
	bt.add_node("move", move)
	var cmove := AnimationNodeBlendSpace1D.new()
	cmove.min_space = 0
	cmove.max_space = 1
	cmove.add_blend_point(_anim("Crouch_Idle"), 0, -1, "Crouch_Idle")
	cmove.add_blend_point(_anim("Crouch_Fwd"), 1, -1, "Crouch_Fwd")
	bt.add_node("cmove", cmove)
	bt.add_node("ms", AnimationNodeTimeScale.new())
	bt.add_node("cs", AnimationNodeTimeScale.new())
	bt.connect_node("ms", 0, "move")
	bt.connect_node("cs", 0, "cmove")
	bt.add_node("crouch", AnimationNodeBlend2.new())
	bt.connect_node("crouch", 0, "ms")
	bt.connect_node("crouch", 1, "cs")
	# Sprung: Ganzkörper-Pose in der Luft
	bt.add_node("air", AnimationNodeBlend2.new())
	bt.add_node("jumpanim", _anim("Jump"))
	bt.connect_node("air", 0, "crouch")
	bt.connect_node("air", 1, "jumpanim")
	var up := AnimationNodeBlend2.new()
	_filter(up)
	bt.add_node("up", up)
	bt.add_node("aim", _anim("Pistol_Aim_Neutral"))
	bt.connect_node("up", 0, "air")
	bt.connect_node("up", 1, "aim")
	var rel := AnimationNodeOneShot.new()
	rel.fadein_time = 0.15
	rel.fadeout_time = 0.2
	_filter(rel)
	bt.add_node("reload", rel)
	bt.add_node("relanim", _anim("Pistol_Reload"))
	bt.connect_node("reload", 0, "up")
	bt.connect_node("reload", 1, "relanim")
	var hit := AnimationNodeOneShot.new()
	hit.fadein_time = 0.05
	hit.fadeout_time = 0.15
	_filter(hit)
	bt.add_node("hit", hit)
	bt.add_node("hitanim", _anim("Hit_Chest"))
	bt.connect_node("hit", 0, "reload")
	bt.connect_node("hit", 1, "hitanim")
	bt.add_node("die", AnimationNodeBlend2.new())
	bt.add_node("dseek", AnimationNodeTimeSeek.new())
	bt.add_node("death", _anim("Death01"))
	bt.connect_node("dseek", 0, "death")
	bt.connect_node("die", 0, "hit")
	bt.connect_node("die", 1, "dseek")
	bt.connect_node("output", 0, "die")
	tree = AnimationTree.new()
	tree.add_animation_library("", _lib)
	tree.tree_root = bt
	ch.add_child(tree)
	tree.root_node = NodePath("..")
	tree.active = true
	tree.set("parameters/up/blend_amount", 1.0)

## speed in Einheiten/s; fwd < 0 = rückwärts; aim 0..1 (Waffe im Anschlag)
func update(speed: float, fwd: float, sprint: bool, crouch: float, aim: float, dt: float) -> void:
	if dead:
		return
	var target := 0.0
	var sc := 1.0
	if speed > 4.0:
		if sprint:
			target = 3.0
			sc = clampf(speed / 210.0, 0.8, 1.5)
		elif speed < 75.0:
			target = 1.0
			sc = clampf(speed / 42.0, 0.7, 1.6)
		else:
			target = 2.0
			sc = clampf(speed / 115.0, 0.8, 1.6)
	gait = move_toward(gait, target, dt * 6.0)
	if fwd < -0.2 and not sprint:
		sc = -sc
	tree.set("parameters/move/blend_position", gait)
	tree.set("parameters/ms/scale", sc)
	tree.set("parameters/cmove/blend_position", clampf(speed / 40.0, 0.0, 1.0))
	tree.set("parameters/cs/scale", clampf(speed / 50.0, 0.7, 1.8) * (-1.0 if fwd < -0.2 else 1.0))
	tree.set("parameters/crouch/blend_amount", crouch)
	tree.set("parameters/up/blend_amount", aim)

## 0 = am Boden, 1 = in der Luft
func set_air(a: float) -> void:
	if tree and not dead:
		tree.set("parameters/air/blend_amount", clampf(a, 0.0, 1.0))

func reload() -> void:
	if tree and not dead:
		tree.set("parameters/reload/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

var _hit_t := 0

func hit() -> void:
	var now := Time.get_ticks_msec()
	if tree and not dead and now - _hit_t > 1200:
		_hit_t = now
		tree.set("parameters/hit/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func die() -> void:
	if dead or tree == null:
		return
	dead = true
	tree.set("parameters/dseek/seek_request", 0.0)
	tree.set("parameters/die/blend_amount", 1.0)

## Wieder aufstehen (Koop)
func revive() -> void:
	dead = false
	if tree:
		tree.set("parameters/die/blend_amount", 0.0)

func set_hit(on: bool) -> void:
	if on == _hit:
		return
	_hit = on
	body.set_shader_parameter("emission", Color("#661111"))
	body.set_shader_parameter("emission_energy", 1.0 if on else 0.0)

func set_color(k: String, c: Color) -> void:
	body.set_shader_parameter(k, c)
