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
var knee_pts: Array[Node3D] = []  ## an den Knien (Knieschoner), nur im Foto-Look
var thigh_pts: Array[Node3D] = [] ## an den Oberschenkeln (Beintaschen), nur im Foto-Look
var gait := 0.0
var dead := false
var _hit := false
## Waffenhaltung: Gewehr mit beiden Händen (Anschlag oder vor der Brust), Hände per IK an den Griffen
var arms: ArmIK
var aim_v := 1.0
var wid := "ar"
var rel_t := 0.0
var rel_d := 1.8

## Griffpunkte je Waffe in Spieleinheiten der Waffe (+x Lauf, +y oben): r = rechte Hand, l = linke Hand, b = Kolbenende
const GRIPS := {
	"ar": {"r": Vector3(-0.3, -1.0, 0), "l": Vector3(10.5, -0.3, 0), "b": -9.7},
	"rf": {"r": Vector3(0, -0.4, 0), "l": Vector3(5.5, -1.8, 0), "b": -16.0},
	"sg": {"r": Vector3(-0.5, -1.0, 0), "l": Vector3(9.4, -2.5, 0), "b": -8.7},
	"sn": {"r": Vector3(0, -0.3, 0), "l": Vector3(8.3, 0.3, 0), "b": -6.7},
	"rl": {"r": Vector3(11, -3.0, 0), "l": Vector3(14.8, -1.0, 0), "b": -14.5, "rohr": true},
	"npc": {"r": Vector3(0, 0, 0), "l": Vector3(8.0, -1.4, 0), "b": -7.0},
}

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
			# Foto-Look: Gesicht liegt hinter Schutzbrille und Tuch, die Comic-Augen entfallen
			if foto and (n.contains("eye") or n.contains("brow")):
				mi.visible = false
	# Haltung der Hände beim Zielen bestimmen, damit die Waffe richtig in der Hand liegt
	var ap := AnimationPlayer.new()
	ch.add_child(ap)
	ap.add_animation_library("", _lib)
	ap.play("Pistol_Aim_Neutral")
	ap.seek(0.15, true)
	var hand_pose := sk.get_bone_global_pose(sk.find_bone("hand_r"))
	var hand_pose_l := sk.get_bone_global_pose(sk.find_bone("hand_l"))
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
	if foto:
		# Beine: Knochen zeigen nach unten, darum aus der Ruhelage umrechnen (+x vorne, +y oben wie überall)
		for sd in ["l", "r"]:
			for pr in [["calf_", knee_pts], ["thigh_", thigh_pts]]:
				var bi := sk.find_bone(pr[0] + sd)
				if bi >= 0:
					var gr := sk.get_bone_global_rest(bi)
					pr[1].append(_attach(pr[0] + sd, gr.affine_inverse() * Transform3D(gear_basis, gr.origin)))
	if foto:
		# Waffe liegt frei am Körper (Anschlag oder vor der Brust), beide Hände greifen per IK zu
		hand_pt = Node3D.new()
		sk.add_child(hand_pt)
		hand_pt.transform = Transform3D(gear_basis, hand_pose.origin + Vector3(0, 0.06, 0.01))
		arms = ArmIK.new()
		arms.run = self
		var g0 := Basis.from_euler(Vector3(0, -PI / 2, 0))
		arms.r_rel = g0.inverse() * hand_pose.basis.orthonormalized()
		arms.l_rel = g0.inverse() * hand_pose_l.basis.orthonormalized()
		arms.r_off = g0.inverse() * Vector3(0, 0.06, 0.01)
		arms.l_off = sk.get_bone_rest(sk.find_bone("middle_01_l")).origin * 0.55
		sk.add_child(arms)
		arms.prep(sk)
	else:
		var d := Transform3D(gear_basis, hand_pose.origin + Vector3(0, 0.06, 0.01))
		hand_pt = _attach("hand_r", hand_pose.affine_inverse() * d)
	hand_pt.set_meta("runner", self)
	_build_tree()

## Welche Waffe die Figur trägt (bestimmt die Griffpunkte)
func set_weapon(id: String) -> void:
	wid = id if GRIPS.has(id) else "npc"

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
	aim_v = move_toward(aim_v, aim, dt * 4.0)
	if rel_t > 0.0:
		rel_t = maxf(rel_t - dt, 0.0)

## 0 = am Boden, 1 = in der Luft
func set_air(a: float) -> void:
	if tree and not dead:
		tree.set("parameters/air/blend_amount", clampf(a, 0.0, 1.0))

func reload(dur := 1.8) -> void:
	if tree and not dead:
		if arms:
			# Magazinwechsel mit der linken Hand (in ArmIK), keine Pistolen-Animation
			rel_d = maxf(dur, 0.6)
			rel_t = rel_d
		else:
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
	if arms:
		arms.on_death()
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


## Arme per IK an die Waffe: zuerst die Waffe an Schulter bzw. Brust ausrichten, dann Ober-/Unterarm
## und Hand so drehen, dass die Hände an den Griffen liegen. Läuft nach der Animation.
class ArmIK extends SkeletonModifier3D:
	var run: Runner
	var r_rel: Basis   ## Hand gegenüber Waffe (aus der Zielhaltung)
	var l_rel: Basis
	var r_off: Vector3 ## Griff gegenüber Handgelenk
	var l_off: Vector3
	var b := {}
	var lu := {}
	var dead_rel := Transform3D.IDENTITY

	func prep(sk: Skeleton3D) -> void:
		for n in ["upperarm_r", "lowerarm_r", "hand_r", "upperarm_l", "lowerarm_l", "hand_l", "spine_03", "pelvis"]:
			b[n] = sk.find_bone(n)
		for sd in ["r", "l"]:
			lu[sd] = [sk.get_bone_rest(b["lowerarm_" + sd]).origin.length(), sk.get_bone_rest(b["hand_" + sd]).origin.length()]

	func on_death() -> void:
		var sk := get_skeleton()
		dead_rel = sk.get_bone_global_pose(b.hand_r).affine_inverse() * run.hand_pt.transform

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or run == null:
			return
		if run.dead:
			# Waffe bleibt in der rechten Hand liegen, Arme folgen der Sturz-Animation
			run.hand_pt.transform = sk.get_bone_global_pose(b.hand_r) * dead_rel
			return
		var inv := sk.global_transform.basis.inverse()
		var up := (inv * Vector3.UP).normalized()
		var f := (inv * run.global_transform.basis.x)
		f = (f - up * f.dot(up)).normalized()
		var rt := f.cross(up).normalized()
		var g: Dictionary = GRIPS[run.wid]
		var s := 1.0 / S
		var sh := sk.get_bone_global_pose(b.upperarm_r).origin
		var chest := sk.get_bone_global_pose(b.spine_03).origin
		var aim_b := Basis(f, up, rt)
		var aim_o: Vector3
		var low_b: Basis
		var low_o: Vector3
		if g.get("rohr", false):
			# Raketenrohr liegt auf der rechten Schulter
			aim_o = sh + up * 0.11 + f * 0.02 + rt * 0.02
			low_b = aim_b.rotated(rt, -0.25)
			low_o = aim_o - up * 0.02
		else:
			# Kolben in der Schulter, Visier vor dem Auge
			aim_o = sh + f * (0.04 - g.b * s) - rt * 0.075 + up * 0.035
			# Vor der Brust: Mündung schräg nach links unten
			low_b = aim_b.rotated(up, 0.6)
			low_b = low_b.rotated(low_b.z, -0.5)
			low_o = chest + f * 0.24 + rt * 0.07 - up * 0.06
		var t := clampf(run.aim_v, 0.0, 1.0)
		var gb := low_b.slerp(aim_b, t)
		var go := low_o.lerp(aim_o, t)
		# Nachladen: Waffe etwas kippen, linke Hand holt ein neues Magazin vom Gürtel
		var lp: Vector3 = g.l
		var rel := 0.0
		if run.rel_t > 0.0:
			rel = 1.0 - run.rel_t / run.rel_d
			var tilt := sin(clampf(rel, 0.0, 1.0) * PI)
			gb = gb.rotated(gb.x, -0.45 * tilt)
			gb = gb.rotated(rt, -0.18 * tilt)
			go += -up * 0.05 * tilt - f * 0.03 * tilt
		run.hand_pt.transform = Transform3D(gb.scaled(Vector3.ONE * s), go)
		var gt := Transform3D(gb, go)
		var mag: Vector3 = gt * (Vector3(2.5, -4.5, 0) * s) if not g.get("rohr", false) else gt * (Vector3(-14.0, 0.0, 0) * s)
		var pouch := chest - up * 0.32 + f * 0.13 - rt * 0.12
		var lt := gt * (lp * s)
		if rel > 0.0:
			var k := 0.0
			var a: Vector3
			var c: Vector3
			if rel < 0.2:
				a = lt; c = mag; k = rel / 0.2
			elif rel < 0.45:
				a = mag; c = pouch; k = (rel - 0.2) / 0.25
			elif rel < 0.7:
				a = pouch; c = mag; k = (rel - 0.45) / 0.25
			else:
				a = mag; c = lt; k = (rel - 0.7) / 0.3
			k = k * k * (3.0 - 2.0 * k)
			lt = a.lerp(c, k)
		var rhb := gb * r_rel
		var lhb := gb * l_rel
		var gr: Vector3 = g.r
		var rtg := gt * (gr * s) - gb * r_off
		var ltg := lt - lhb * l_off
		_arm(sk, "r", rtg, rhb, -up + rt * 0.7 - f * 0.25)
		_arm(sk, "l", ltg, lhb, -up - rt * 0.5 - f * 0.1)

	## Superhelden-Arme des Grundmodells schmaler machen (quer zum Knochen, Knochen zeigt entlang y)
	func _slim(bs: Basis, k: float) -> Basis:
		var o := bs.orthonormalized()
		return Basis(o.x * k, o.y, o.z * k)

	func _arm(sk: Skeleton3D, sd: String, target: Vector3, hb: Basis, pole: Vector3) -> void:
		var iu: int = b["upperarm_" + sd]
		var il: int = b["lowerarm_" + sd]
		var ih: int = b["hand_" + sd]
		var l1: float = lu[sd][0]
		var l2: float = lu[sd][1]
		var gu := sk.get_bone_global_pose(iu)
		var a := gu.origin
		var dv := target - a
		var d := clampf(dv.length(), 0.05, (l1 + l2) * 0.999)
		var dir := dv.normalized()
		var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
		var hgt := sqrt(maxf(l1 * l1 - x * x, 0.0))
		var pp := (pole - dir * pole.dot(dir)).normalized()
		var elbow := a + dir * x + pp * hgt
		var wrist := a + dir * d
		# Oberarm: Richtung zum Ellbogen
		var gl := sk.get_bone_global_pose(il)
		var q := Quaternion((gl.origin - a).normalized(), (elbow - a).normalized())
		gu.basis = _slim(Basis(q) * gu.basis, 0.84)
		sk.set_bone_global_pose(iu, gu)
		# Unterarm: Richtung zum Handgelenk
		gl = sk.get_bone_global_pose(il)
		var gh := sk.get_bone_global_pose(ih)
		q = Quaternion((gh.origin - gl.origin).normalized(), (wrist - gl.origin).normalized())
		gl.basis = _slim(Basis(q) * gl.basis, 0.9)
		sk.set_bone_global_pose(il, gl)
		gh = sk.get_bone_global_pose(ih)
		sk.set_bone_global_pose(ih, Transform3D(hb, gh.origin))
