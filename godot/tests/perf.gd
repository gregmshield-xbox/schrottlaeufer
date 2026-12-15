extends Node
## Misst CPU-Zeit pro Bild und zählt, was in einem Raid gezeichnet wird.
func _count(n: Node, st: Dictionary) -> void:
	if n is MeshInstance3D:
		st.mesh += 1
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: st.mesh_sh += 1
		if n.visibility_range_end > 0.0: st.fern_aus += 1
	elif n is MultiMeshInstance3D:
		st.mm += 1
		if n.multimesh: st.mm_inst += n.multimesh.instance_count
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: st.mm_sh += 1
	elif n is OmniLight3D or n is SpotLight3D:
		st.lights += 1
		if n.shadow_enabled: st.lights_sh += 1
	elif n is GPUParticles3D or n is CPUParticles3D:
		st.part += 1
		st.part_n += n.amount
	elif n is Label3D or n is Sprite3D:
		st.spr += 1
	st.nodes += 1
	for c in n.get_children(): _count(c, st)

func _ready() -> void:
	Data.S = Data.default_state()
	Data.S.q = "hoch"
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.intro.close()
	await get_tree().create_timer(0.3).timeout
	for m in [4]:
		Data.S.map = m
		main.start_raid()
		for i in 30: await get_tree().process_frame
		var r = main.raid
		for i in 120: await get_tree().process_frame
		r.prof.clear()
		var tp := 0.0; var tph := 0.0; var n := 0; var hud_t := 0; var draw_t := 0
		var arr := []
		for i in 240:
			if is_instance_valid(r) and not r.over: r.p.hp = 9999
			await get_tree().process_frame
			tp += Performance.get_monitor(Performance.TIME_PROCESS)
			arr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			tph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)

			n += 1
		var st := {"fern_aus": 0, "mesh": 0, "mesh_sh": 0, "mm": 0, "mm_inst": 0, "mm_sh": 0, "lights": 0, "lights_sh": 0, "part": 0, "part_n": 0, "spr": 0, "nodes": 0}
		_count(r, st)
		var cp: Vector3 = r.cam.global_position
		var drawn := 0
		var drawn_sh := 0
		for mi in r.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree(): continue
			var d := cp.distance_to(mi.global_transform * mi.get_aabb().get_center())
			if mi.visibility_range_end <= 0.0 or d < mi.visibility_range_end:
				drawn += 1
				if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: drawn_sh += 1
		st["gezeichnet"] = drawn
		st["gezeichnet_schatten"] = drawn_sh
		r._pm("ENDE")
		r.prof.erase("ENDE")
		var ks: Array = r.prof.keys()
		ks.sort_custom(func(a, b): return r.prof[a] > r.prof[b])
		var tot := 0
		for k in ks: tot += r.prof[k]
		print("   Summe Raid-Skript %.2f ms/Bild" % (tot / 1000.0 / n))
		for k in ks.slice(0, 12):
			print("   ", k, "  %.2f ms/Bild" % (r.prof[k] / 1000.0 / n))
		var q0 := Time.get_ticks_usec()
		for i in 200: r.aim_t(r.rig_c())
		var q1 := Time.get_ticks_usec()
		for i in 200: r.hud.queue_redraw()
		var q2 := Time.get_ticks_usec()
		for i in 200: r._ai_enemy(r.en[0], 0.016, 42.0, false, false)
		var q3 := Time.get_ticks_usec()
		print("   aim_t: %.3f ms, queue_redraw: %.3f ms, 1x ai: %.3f ms, gegner=%d" % [(q1 - q0) / 200000.0, (q2 - q1) / 200000.0, (q3 - q2) / 200000.0, r.en.size()])
		var ty := {}
		for e in r.en: ty[e.t] = ty.get(e.t, 0) + 1
		print("   Gegnertypen: ", ty)
		arr.sort()
		print("   Median Spiellogik: %.1f ms" % arr[arr.size() / 2])
		print("KARTE ", m, ": process %.2f ms, physics %.2f ms | " % [tp / n * 1000, tph / n * 1000], st, " objekte=", Performance.get_monitor(Performance.OBJECT_COUNT))
		r.end(false, "test")
		await get_tree().process_frame
		main.back_to_hub()
		for i in 5: await get_tree().process_frame
	print("PERF FERTIG")
	get_tree().quit()
