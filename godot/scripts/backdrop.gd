extends SubViewportContainer
## Lebender Hintergrund für Startbildschirm und Menüs: zerbombte Straße im
## Abendlicht, Wracks, tote Bäume, treibender Staub und in der Ferne der
## Lichtstrahl eines Aufzugs. Die Kamera fährt langsam die Straße entlang.
## Auflösung und Schatten richten sich nach der Grafikstufe; während eines Raids angehalten.

var vp: SubViewport
var cam: Camera3D
var world: Node3D
var t := 0.0
var beam_m: StandardMaterial3D
var sun: DirectionalLight3D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	seed(4711)
	_env()
	_street()
	cam = Camera3D.new()
	cam.fov = 58
	cam.near = 2
	cam.far = 6000
	world.add_child(cam)
	cam.current = true
	_dust()
	randomize()
	Data.gfx_changed.connect(apply_gfx)
	apply_gfx()

## Grafikstufe und Auflösung sofort übernehmen (auch im Menü sichtbar)
func apply_gfx() -> void:
	var ql := Data.qlvl()
	stretch_shrink = [3, 2, 1, 1][ql]
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][ql]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if ql <= 1 else Viewport.SCREEN_SPACE_AA_SMAA
	if sun:
		sun.shadow_enabled = ql > 0
		sun.directional_shadow_max_distance = [600.0, 900.0, 1400.0, 2200.0][ql]
	var w := get_window()
	vp.scaling_3d_scale = w.scaling_3d_scale
	vp.scaling_3d_mode = w.scaling_3d_mode

## anhalten (Raid läuft) oder weiterlaufen
func set_active(on: bool) -> void:
	visible = on
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)

func _process(dt: float) -> void:
	t += dt
	# langsame Fahrt die Straße hinunter und zurück, leichtes Schwanken
	var z := 160.0 - 260.0 * (0.5 - 0.5 * cos(t * 0.035))
	var x := sin(t * 0.06) * 26.0
	var y := 58.0 + sin(t * 0.11) * 4.0
	cam.position = Vector3(x, y, z)
	cam.rotation = Vector3(0.035 + sin(t * 0.05) * 0.015, sin(t * 0.04) * 0.07, sin(t * 0.07) * 0.006)
	if beam_m:
		beam_m.albedo_color.a = 0.16 + sin(t * 1.7) * 0.03

# ---------- Aufbau ----------
func _toon(col: Color, double := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/toon_double.gdshader" if double else "res://shaders/toon.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("paint", 0.5)
	return m

func _env() -> void:
	var sun_dir := Vector3(-0.35, 0.16, -1.0).normalized()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("top_color", Vector3(0.025, 0.028, 0.035))
	sm.set_shader_parameter("horizon_color", Vector3(0.42, 0.24, 0.12))
	sm.set_shader_parameter("sun_color", Vector3(1.0, 0.55, 0.22))
	sm.set_shader_parameter("sun_dir", sun_dir)
	sm.set_shader_parameter("night", 0.15)
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color(0.5, 0.36, 0.25)
	env.fog_density = 0.00075
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.4
	env.fog_sun_scatter = 0.35
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.15
	env.adjustment_saturation = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.7, 0.45)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 1400.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	world.add_child(sun)
	sun.look_at_from_position(sun_dir * 1000.0, Vector3.ZERO, Vector3.UP)

func _street() -> void:
	# Boden: Erde und dunkle Straße
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	gm.mesh = pm
	gm.material_override = _toon(Color(0.27, 0.23, 0.18))
	world.add_child(gm)
	var road := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(230, 6000)
	road.mesh = rm
	road.position = Vector3(0, 0.5, -2000)
	road.material_override = _toon(Color(0.16, 0.15, 0.14))
	world.add_child(road)
	# Ruinen beidseits der Straße
	var rmat := _toon(Color.WHITE, true)
	rmat.set_shader_parameter("use_vertex_color", true)
	rmat.set_shader_parameter("paint", 0.45)
	rmat.set_shader_parameter("desat", 0.25)
	rmat.set_shader_parameter("grime", 1.0)
	rmat.set_shader_parameter("grime_h", 95.0)
	rmat.set_shader_parameter("brick", 1.0)
	rmat.set_shader_parameter("brick_col", Color(0.48, 0.26, 0.19))
	var facs := [Color(0.62, 0.57, 0.48), Color(0.55, 0.52, 0.47), Color(0.58, 0.5, 0.42), Color(0.5, 0.48, 0.45)]
	for side in [-1.0, 1.0]:
		var z := 140.0
		while z > -2800.0:
			var d := randf_range(150.0, 300.0)
			var wx := randf_range(170.0, 280.0)
			var x0: float = 175.0 + randf_range(0.0, 30.0) if side > 0 else -175.0 - randf_range(0.0, 30.0) - wx
			var w := {"x": x0, "y": z - d, "w": wx, "h": d, "hgt": randf_range(110.0, 300.0)}
			var r := Ruins.new()
			var mi := MeshInstance3D.new()
			mi.mesh = r.build(w, facs[randi() % facs.size()].darkened(0.1), randf() < 0.25)
			mi.material_override = rmat
			world.add_child(mi)
			z -= d + randf_range(40.0, 110.0)
	# Gegenstände
	var pmat := _toon(Color.WHITE)
	pmat.set_shader_parameter("use_vertex_color", true)
	pmat.set_shader_parameter("grime", 0.7)
	pmat.set_shader_parameter("grime_h", 60.0)
	for i in 6:
		var res := Props.car()
		var mi := MeshInstance3D.new()
		mi.mesh = res[0]
		mi.material_override = pmat
		var zz := -200.0 - i * 380.0 + randf_range(-80, 80)
		var xx := randf_range(-90, 90)
		mi.position = Vector3(xx, -float(res[3]), zz)
		mi.rotation = Vector3(float(res[1]), PI / 2 + randf_range(-0.6, 0.6), float(res[2]))
		world.add_child(mi)
	var dead := [Props.dead_tree(1.0), Props.dead_tree(4.0)]
	for i in 8:
		var mi := MeshInstance3D.new()
		mi.mesh = dead[i % 2]
		mi.material_override = pmat
		mi.position = Vector3(randf_range(110, 160) * (1 if i % 2 else -1), 0, -100.0 - i * 330.0)
		mi.rotation.y = randf_range(0, TAU)
		mi.scale = Vector3.ONE * randf_range(0.9, 1.3)
		world.add_child(mi)
	var rocks := [Props.rock(2.0), Props.rock(5.0)]
	var rc := [Color(0.42, 0.4, 0.36), Color(0.5, 0.45, 0.38), Color(0.36, 0.3, 0.25)]
	for i in 70:
		var mi := MeshInstance3D.new()
		mi.mesh = rocks[i % 2]
		var m := pmat.duplicate()
		m.set_shader_parameter("albedo", rc[i % 3])
		mi.material_override = m
		var s := randf_range(0.6, 2.6)
		mi.position = Vector3(randf_range(-170, 170), -s * 2.0, randf_range(-2600, 100))
		mi.scale = Vector3(s, s * randf_range(0.4, 0.8), s)
		mi.rotation.y = randf_range(0, TAU)
		world.add_child(mi)
	# Lichtstrahl eines Aufzugs in der Ferne
	beam_m = StandardMaterial3D.new()
	beam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_m.disable_fog = true
	beam_m.albedo_color = Color(1.0, 0.62, 0.22, 0.16)
	var bm := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 70
	cm.bottom_radius = 14
	cm.height = 2400
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 20
	bm.mesh = cm
	bm.material_override = beam_m
	bm.position = Vector3(40, 1200, -2300)
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(bm)
	var core := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 6
	cm2.bottom_radius = 6
	cm2.height = 2400
	cm2.radial_segments = 10
	core.mesh = cm2
	var cmat := beam_m.duplicate()
	cmat.albedo_color = Color(1.0, 0.75, 0.4, 0.5)
	core.material_override = cmat
	core.position = Vector3(40, 1200, -2300)
	world.add_child(core)

func _dust() -> void:
	var p := CPUParticles3D.new()
	p.amount = 140
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(260, 90, 300)
	p.direction = Vector3(1, 0.15, 0)
	p.spread = 30
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 4
	p.initial_velocity_max = 10
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.8, 0.55, 0.35)
	q.material = m
	p.mesh = q
	p.local_coords = false
	cam_follow = p
	world.add_child(p)

var cam_follow: Node3D

func _physics_process(_dt: float) -> void:
	if cam_follow and cam:
		cam_follow.position = cam.position + Vector3(0, 0, -200)
