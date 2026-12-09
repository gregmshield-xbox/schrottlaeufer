extends Node3D
## Schaukasten: alle Gegenstände nebeneinander.
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	seed(7)
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/toon.gdshader")
	mt.set_shader_parameter("use_vertex_color", true)
	mt.set_shader_parameter("paint", 0.5)
	var items := []
	for i in 3:
		items.append([Props.car()[0], Vector3(i * 130 - 130, 0, 0), 0.4])
	items.append([Props.crate_body(false), Vector3(-160, 0, 90), 0.5])
	items.append([Props.crate_lid(false), Vector3(-160, 20, 90), 0.5])
	items.append([Props.crate_body(true), Vector3(-110, 0, 90), 0.3])
	items.append([Props.crate_lid(true), Vector3(-110, 20, 90), 0.3])
	items.append([Props.barrel(), Vector3(-60, 0, 90), 0.0])
	items.append([Props.barrel(), Vector3(-38, 0, 95), 0.0])
	items.append([Props.rock(1.0), Vector3(0, 0, 90), 0.0])
	items.append([Props.bush(0.0), Vector3(50, 0, 90), 0.0])
	items.append([Props.wagon(), Vector3(0, 0, -150), 0.0])
	for it in items:
		var mi := MeshInstance3D.new()
		mi.mesh = it[0]
		mi.material_override = mt
		mi.position = it[1]
		mi.rotation.y = it[2]
		add_child(mi)
	# Figur zum Vergleich: Kasten 50 hoch
	var fg := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(14, 50, 14)
	fg.mesh = bm; fg.position = Vector3(100, 25, 90)
	add_child(fg)
	var l := DirectionalLight3D.new(); add_child(l); l.rotation = Vector3(-0.9, 0.7, 0); l.shadow_enabled = true
	var we := WorldEnvironment.new(); we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.62, 0.7)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.55, 0.55)
	add_child(we)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1200, 1200); fl.mesh = pm; add_child(fl)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 45
	cam.look_at_from_position(Vector3(40, 190, 330), Vector3(-10, 10, 10), Vector3.UP)
	for f in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "show.png")
	get_tree().quit()
