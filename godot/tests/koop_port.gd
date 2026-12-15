extends Node
## Koop: Port-Prüfung. Mit SL_STUN=Port antwortet ein nachgestellter Server.
func _ready() -> void:
	Data.S = Data.default_state()
	# Test nutzt lokale Adressen, die sonst als privat gelten
	print("host ", Net.host())
	var t0 := Time.get_ticks_msec()
	while Net.upnp_state == "such" and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	print("PORT Zustand=%s Adresse=%s nach %.1f s, Peers %d" % [Net.upnp_state, Net.ext_ip, (Time.get_ticks_msec() - t0) / 1000.0, Net.peers.size()])
	Net._wait_task()
	print("SELBSTTEST 127.0.0.1 offen=", await _bg("127.0.0.1"), " / 127.0.0.1 zu=", await _closed())
	get_tree().quit()
func _bg(ip: String) -> bool:
	var r := [null]
	var id := WorkerThreadPool.add_task(func(): r[0] = Net._self_test(ip))
	while not WorkerThreadPool.is_task_completed(id): await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	for i in 5: await get_tree().process_frame
	return r[0]
func _closed() -> bool:
	Net.leave()
	return await _bg("127.0.0.1")
