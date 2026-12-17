extends Node3D
## Schnelle Nahbilder der Spielfigur ohne Raid. Umgebung: OUT (Ordner), POSE (stand|lauf|sprint|zielen|nachladen|alle), W (Waffe)
var out := OS.get_environment("OUT")

func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute(out)
	Data.S = Data.default_state()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2000, 2000)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#6b6248")
	ground.material_override = gm
	add_child(ground)
	var r = load("res://scripts/raid.gd").new()
	r.world = self
	r.G.gun = r.fig(0x262626, 0.8)
	r.G.wood = r.fig(0x7a4a2a)
	var poses := ["stand", "lauf", "zielen", "nachladen", "sprint", "rl", "tot"] if OS.get_environment("POSE") in ["", "alle"] else [OS.get_environment("POSE")]
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	var i := 0
	for pose in poses:
		var pn := Node3D.new()
		add_child(pn)
		var run := Runner.new()
		pn.add_child(run)
		r.dress(run, Data.outfit_id(), 0x733826, 0xa8352a)
		var gn := Node3D.new()
		run.hand_pt.add_child(gn)
		var w: Dictionary = Data.WP["rl" if pose == "rl" else (OS.get_environment("W") if OS.get_environment("W") != "" else "ar")]
		r.gun_mesh(gn, w)
		if run.has_method("set_weapon"):
			run.set_weapon(w.id)
		pn.rotation.y = -0.6
		var sp: float = {"stand": 0.0, "lauf": 115.0, "sprint": 220.0, "zielen": 0.0, "nachladen": 0.0, "tot": 0.0, "rl": 0.0}[pose]
		var aim: float = 1.0 if pose in ["zielen", "nachladen", "stand"] else (0.0 if pose == "sprint" else 1.0)
		for f in 50:
			run.update(sp, 1.0, pose == "sprint", 0.0, aim, 1.0 / 30.0)
			if pose == "nachladen" and f == 10:
				run.reload()
			if pose == "tot" and f == 5:
				run.die()
			await get_tree().process_frame
		for v in [["vorn", Vector3(70, 46, 25)], ["seite", Vector3(8, 44, 75)], ["hinten", Vector3(-62, 52, -30)]]:
			var nah := OS.get_environment("NAH") == "1"
			var vv: Vector3 = v[1] * (0.32 if nah else 1.0) + (Vector3(0, 32, 0) if nah else Vector3.ZERO)
			cam.global_position = pn.global_position + vv.rotated(Vector3.UP, pn.rotation.y)
			cam.look_at(pn.global_position + Vector3(0, 46 if nah else 34, 0), Vector3.UP)
			await RenderingServer.frame_post_draw
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%d_%s_%s.png" % [out, i, pose, v[0]])
		pn.queue_free()
		i += 1
	print("FERTIG")
	r.free()
	get_tree().quit()
