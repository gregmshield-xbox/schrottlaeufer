extends Node3D
func _ready() -> void:
	var out := OS.get_environment("SHOTS")
	var names := ["building-garage", "building-small-a", "building-small-b", "building-small-c", "building-small-d"]
	for i in names.size():
		var n: Node3D = (load("res://assets/buildings/%s.glb" % names[i]) as PackedScene).instantiate()
		n.position = Vector3(0, 0, i * 2.0)
		add_child(n)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation = Vector3(-0.8, 0.6, 0)
	var we := WorldEnvironment.new(); we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	add_child(we)
	var cam := Camera3D.new(); add_child(cam); cam.current = true
	cam.fov = 40
	var dirs := {"pz": Vector3(0, 0.6, 1), "px": Vector3(1, 0.6, 0), "nz": Vector3(0, 0.6, -1), "nx": Vector3(-1, 0.6, 0)}
	for k in dirs:
		var c := Vector3(0, 0.7, 4)
		var d: Vector3 = dirs[k]
		var dist := 14.0 if k.ends_with("z") else 8.0
		cam.look_at_from_position(c + d * dist, c, Vector3.UP)
		for f in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "sides_%s.png" % k)
	get_tree().quit()
