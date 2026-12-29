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
	# Host onu listeye aldı, ama bunu bildiren paket kaybolmuş olabilir. Haber varmadan ağ kesilirse istemci giremez.
	check("istemci de girdiğini biliyor", await link.ask(a, &"report") != null)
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

## Yakındaki arkadaşta ENet denemelerini çabuk tüketir ve ağ döndükten sonra bile düşürebilir.
func test_blackout_on_a_fast_network() -> void:
	var network := _open_bad_network()
	network.delay_ms = 1.0
	network.jitter_ms = 2.0
	network.loss = 0.0
	Net.host("Host")
	var a := await _join("Ada", bad_port)
	check("istemci girdi", a != 0)
	if a == 0:
		return
	for i in 40:
		await link.ask(a, &"steam_lobby")  # ENet gecikmenin kısa olduğunu öğrensin
	network.loss = 1.0
	link.ask(a, &"set_ready", [true])
	await _wait(8.0)
	network.loss = 0.0
	check("hareketi hemen sürüyor", await _until(func() -> bool:
		return Net.players.has(a) and Net.movement.silent_for(a) < 0.3, 2.0))
	check("kesintide verilen emir de ulaştı", await _until(func() -> bool:
		return Net.players.has(a) and Net.players[a].ready, 10.0))
	check("istemci odada kaldı", OS.is_process_running(pids[0]))

## Oyunu ilk kez yüklerken çöken hiç hareket yollamaz. Yavaş bilgisayara süre tanınır, ama o da düşer.
func test_player_who_never_moved() -> void:
	Net.host("Host")
	EventBus.player_joined.connect(func(_id: int) -> void: OS.kill(pids.pop_back()), CONNECT_ONE_SHOT)
	_bot("Ada", port)
	check("istemci girdi", await _until(func() -> bool: return Net.players.size() == 2))
	var a: int = Net.players.keys().back()
	near("ilk hareketine kadar tanınan süre", NetConfig.SILENCE_LIMIT - Net.movement.silent_for(a), NetConfig.FIRST_MOVE_LIMIT, 1.0)
	Net.movement._silence[a] = NetConfig.SILENCE_LIMIT - 0.5
	check("süresi dolunca düşer", await _until(func() -> bool: return not Net.players.has(a), 2.0))
	var socket := (multiplayer.multiplayer_peer as EnetPeer)._socket
	check("cevap vermese de bağlantı yeri boşalır", await _until(func() -> bool:
		return socket.get_peers().is_empty(), NetConfig.GOODBYE_MS / 1000.0 + 5.0))

## Gövdesi henüz açılmamış oyuncu ile host da yaşadığını bildirir; yoksa ikisi de 30 saniyede kopmuş sayılır.
func test_alive_without_a_body() -> void:
	spawner.free()
	Net.host("Host")
	_bot("Ada", port, ["--no-body=1"])
	check("istemci girdi", await _until(func() -> bool: return Net.players.size() == 2))
	var a: int = Net.players.keys().back()
	# Yeni gelenin sessizliği eksiden başlar, ilk haberiyle sıfırlanır.
	check("host oyuncunun yaşadığını biliyor", await _until(func() -> bool: return Net.movement.silent_for(a) >= 0.0, 5.0))
	var silence: Variant = await link.ask(a, &"host_silence")
	check("oyuncu host'un yaşadığını biliyor: %s" % [silence], silence != null and silence >= 0.0 and silence < 2.0)
