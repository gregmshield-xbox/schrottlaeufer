extends Node
## Rendert den Spieler-Raider als schwarze Silhouette (transparenter Hintergrund) für den Menü-Umriss.
func _ready() -> void:
	var out := OS.get_environment("OUT")
	get_viewport().transparent_bg = true
	var w := Node3D.new()
	add_child(w)
	var R = load("res://scripts/raid.gd").new()
	R.world = w
	var pm := Node3D.new()
	w.add_child(pm)
	R.G.gun = R.fig(0x262626, 0.8)
	R.G.wood = R.fig(0x7a4a2a)
	var r := Runner.new()
	pm.add_child(r)
	r.setup(false, {"jacket": Color.BLACK, "pants": Color.BLACK, "boots": Color.BLACK, "gloves": Color.BLACK})
	R._gear(r, 0, 0, 0, 0, true)
	# Gewehr in der Hand (Lauf nach +x)
	var gm = R.fig(0)
	R.addm(R.bx(14, 3.6, 2.6), gm, 4, 0, 0, r.hand_pt)
	R.addm(R.bx(10, 1.6, 1.6), gm, 15.5, 0.6, 0, r.hand_pt)
	R.addm(R.bx(2.4, 6, 2), gm, 4, -4, 0, r.hand_pt).rotation.z = -0.25
	R.addm(R.bx(8, 3.4, 2.4), gm, -6, -0.8, 0, r.hand_pt)
	R.addm(R.bx(5, 1.6, 1.6), gm, 5, 2.6, 0, r.hand_pt)
	pm.rotation.y = deg_to_rad(float(OS.get_environment("YAW") if OS.get_environment("YAW") != "" else "-35"))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 66
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 27, 200), Vector3(0, 27, 0), Vector3.UP)
	cam.current = true
	for i in 40:
		r.update(0.0, 0.0, false, 0.0, 1.0, 1.0 / 30.0)
		await get_tree().process_frame
	# alles schwarz und unbeleuchtet
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	var stack := [pm]
	while stack.size():
		var n = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			n.material_override = black
			n.material_overlay = null
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).material_overlay = null
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("gespeichert ", out)
	get_tree().quit()
