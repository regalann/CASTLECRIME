extends NetSessionCase
## Uzak bir arkadaş ve kısa süre tümden kesilen bağlantı. Wi-Fi'da sık olur, oyuncuyu düşürmemeli.

func test_short_blackout() -> void:
	var network := _open_bad_network()
	network.delay_ms = 150.0
	Net.host("Host")
	var a := await _join("Ada", bad_port)
	check("istemci girdi", a != 0)
	if a == 0:
		return
	await _wait(1.5)
	network.loss = 1.0
	await _wait(7.5)
	network.loss = 0.0
	link.ask(a, &"run", [Vector2(0, 1), 2.0])
	check("7,5 sn kesinti oyuncuyu düşürmez", await _until(func() -> bool:
		return Net.players.has(a) and Net.movement.silent_for(a) < 0.3, 3.0))
	equal("istemci de odada kaldı", (await _until(func() -> bool: return not OS.is_process_running(pids[0]), 1.0)), false)
	check("emirler yeniden ulaşıyor", await link.ask(a, &"report", [], 12.0) != null)
	var left: Array[int] = []
	var note := func(id: int) -> void: left.append(id)
	multiplayer.peer_disconnected.connect(note)
	network.loss = 1.0
	check("dönmeyen düşer", await _until(func() -> bool: return not Net.players.has(a), NetConfig.SILENCE_LIMIT + 3.0))
	equal("düştüğü herkese bir kez haber verilir", left, [a])
	equal("istemci de anlar", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_host_lost"))

	# Atıldığı haberi ulaşmayan da çıkar.
	network.loss = 0.0
	var b := await _join("Bora", bad_port)
	check("ikinci istemci girdi", b != 0)
	network.loss = 1.0
	Net.kick(b)
	check("atılan listeden çıkar", await _until(func() -> bool: return not Net.players.has(b), 2.0))
	equal("atılan için de haber verilir", left, [a, b])
	multiplayer.peer_disconnected.disconnect(note)
