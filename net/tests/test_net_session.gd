extends NetSessionCase
## Girme, çıkma, lobi ve olaylar.

func test_two_players() -> void:
	equal("oda açılır", Net.host("Ada"), OK)
	equal("ikinci kez açılmaz", Net.host("Ada"), ERR_ALREADY_IN_USE)
	var a := await _join("Ada", port)
	check("ikinci oyuncu girdi", a != 0)
	if a == 0:
		return
	var seen: Dictionary = await link.ask(a, &"report")
	equal("aynı adlar ayrışır", seen.names, {1: "Ada", a: "Ada 2"})
	check("kendi doğma noktasında", seen.positions[a].distance_to(Vector3(10, 0, 0)) < 0.01)

	await link.ask(a, &"set_ready", [true])
	check("herkes hazır değil", not Net.everyone_ready())
	Net.set_ready(true)
	check("herkes hazır", Net.everyone_ready())

	# Uzaktayken boy geçmez.
	await link.ask(a, &"give", [1])
	await _wait(0.5)
	near("uzaktan verilmez", Net.height_of(1), Tuning.HEIGHT_BASE)
	# Yaklaşınca geçer, bırakınca durur.
	Net.movement.teleport(1, Vector3(10, 0, 1.5))
	await _wait(0.3)
	await link.ask(a, &"give", [1])
	await _wait(1.0)
	await link.ask(a, &"give", [0])
	var given := Net.height_of(1) - Tuning.HEIGHT_BASE
	near("saniyede 25 cm", given, 0.25, 0.08)
	near("toplam aynı", _total(), Tuning.HEIGHT_BASE * 2)
	await _wait(0.3)
	near("bırakınca durdu", Net.height_of(1) - Tuning.HEIGHT_BASE, given, 0.03)
	await _check_same_heights("iki oyuncu", [a])

	# Yeni şato: host kurunca herkes yeni noktalara geçer; geç kuran istemci bir kez daha konur, sonra konmaz.
	NetTestBot.build_castle(spawner, 2)
	await _wait(0.3)
	near("host yeni noktasında", spawner.bodies[1].global_position.distance_to(Vector3(0, 0, -30)), 0.0, 0.05)
	near("istemci yeni noktasında", Net.movement.position_of(a).distance_to(Vector3(4, 0, -30)), 0.0, 0.05)
	Net.movement.teleport(a, Vector3(50, 0, 0))
	await link.ask(a, &"use_castle", [2])
	await _wait(0.3)
	near("geç kuran yerine kondu", Net.movement.position_of(a).distance_to(Vector3(4, 0, -30)), 0.0, 0.05)
	Net.movement.teleport(a, Vector3(50, 0, 0))
	await link.ask(a, &"use_castle", [2])
	await _wait(0.3)
	near("aynı şatoda ikinci kez konmaz", Net.movement.position_of(a).distance_to(Vector3(50, 0, 0)), 0.0, 0.05)

	Net.kick(a)
	equal("atılan nedenini öğrenir", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_kicked"))
	await _until(func() -> bool: return Net.players.size() == 1)
	equal("listeden çıktı", Net.players.size(), 1)
	check("gövdesi silindi", not spawner.bodies.has(a))

func test_five_players_lobby_and_events() -> void:
	# Oda açılmadan önceki durum da sonradan gelene ulaşmalı.
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	Net.host("Host")
	var a := await _join("Ada", port)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
	EventBus.cat_state_changed.emit(7, EventBus.CatState.STIRRING)
	EventBus.cat_state_changed.emit(7, EventBus.CatState.CHASING)
	EventBus.item_picked_up.emit(4, a)
	EventBus.hide_entered.emit(2, a)
	EventBus.hide_exited.emit(2, a)
	EventBus.noise_meter_changed.emit(42.0)
	EventBus.toast_requested.emit(&"TEST")
	await _join("Bora", port)
	await _join("Can", port)
	var d := await _join("Defne", port)
	check("beş kişi içeride", Net.players.size() == 5 and d != 0)
	if d == 0:
		return
	equal("altıncı: oda dolu", await _exit_of(_bot("Ece", port)), NetTestBot.exit_code(&"net_full"))
	equal("başka paketi açan giremez", await _exit_of(_bot("Eski", port, ["--version=2026.12.27-eski"])), NetTestBot.exit_code(&"net_version_mismatch"))
	equal("listede hâlâ beş kişi", Net.players.size(), 5)

	var early: Dictionary = await link.ask(a, &"report")
	var late: Dictionary = await link.ask(d, &"report")
	check("içerideki iki kedi olayını da gördü",
			early.events.filter(func(e: Array) -> bool: return e[0] == &"cat_state_changed").size() == 2)
	check("uyarı içeridekine ulaştı", early.events.has([&"toast_requested", [&"TEST"]]))
	var state: Array = late.events
	equal("sonradan gelen önce evreyi öğrenir", state[0], [&"phase_changed", [EventBus.Phase.HEIST, 3]])
	check("sonradan gelen kedinin son hâlini bilir", state.has([&"cat_state_changed", [7, EventBus.CatState.CHASING]])
			and not state.has([&"cat_state_changed", [7, EventBus.CatState.STIRRING]]))
	check("sonradan gelen eşyayı ve sayacı bilir", state.has([&"item_picked_up", [4, a]]) and state.has([&"noise_meter_changed", [42.0]]))
	check("bitmiş saklanma anlatılmaz", state.filter(func(e: Array) -> bool: return e[0] in [&"hide_entered", &"hide_exited"]).is_empty())
	check("eski uyarı gösterilmez", not state.has([&"toast_requested", [&"TEST"]]))

	# On şato planının sinyalleri (docs/satolar.md) EventBus'a girince bu bölüm de çalışır.
	if EventBus.has_signal(&"humming_changed"):
		EventBus.emit_signal(&"player_grabbed", d, 3)
		EventBus.emit_signal(&"obstacle_state_changed", 3, &"mimic", 1)
		EventBus.noise_made.emit(Vector3.ZERO, 5.0, 4, 0)
		EventBus.emit_signal(&"noise_mask_changed", true)
		await link.ask(a, &"hum", [true])
		await link.ask(a, &"hum", [false])
		await _wait(0.3)
		for id: int in [a, d]:
			var seen: Array = (await link.ask(id, &"report")).events
			equal("%d mırıldanmayı sırasıyla ve bir kez duydu" % id,
					seen.filter(func(e: Array) -> bool: return e[0] == &"humming_changed"),
					[[&"humming_changed", [a, true]], [&"humming_changed", [a, false]]])
			check("%d engeli, tutulanı ve gürültüsünü öğrendi" % id, seen.has([&"player_grabbed", [d, 3]])
					and seen.has([&"obstacle_state_changed", [3, &"mimic", 1]])
					and seen.has([&"noise_made", [Vector3.ZERO, 5.0, 4, 0]])
					and seen.has([&"noise_mask_changed", [true]]))

	Net.leave()
	equal("host çıkınca istemci nedenini öğrenir", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_host_lost"))
	check("host tarafı temizlendi", Net.players.is_empty() and spawner.bodies.is_empty() and not Net.is_online())
	equal("aynı kapıda yeniden açılır", Net.host("Host"), OK)

## Uzakta giremeyen arkadaşın sorunu yalnızca günlükten okunabilir.
func test_log_tells_what_happened() -> void:
	var log := LogCatcher.new()
	OS.add_logger(log)
	NetLog.enabled = true
	Net.host("Ev")
	await _exit_of(_bot("Eski", port, ["--version=2026.12.27-eski"]))
	var a := await _join("Ada", port)
	Net._since_note = NetConfig.NOTE_INTERVAL
	await frames(5)
	Net.kick(a)
	await _until(func() -> bool: return Net.players.size() == 1)
	Net.leave()
	equal("adres bozuksa", Net.join("127.0.0.1:abc", "Ev"), ERR_CANT_CONNECT)
	NetLog.enabled = false
	OS.remove_logger(log)
	var lines := log.lines
	for expected: String in ["Oda kuruldu. Sürüm: ", "alınmadı: net_version_mismatch, sürümü: 2026.12.27-eski", "Ada girdi (%d)" % a,
			"kare/sn, Ada: ", "Ada çıktı", "Oturum bitti: net_left", "Bağlanılıyor: 127.0.0.1:abc"]:
		var at := lines.find_custom(func(line: String) -> bool: return expected in line)
		check("sırasıyla yazar: %s (%s)" % [expected, log.lines], at >= 0)
		lines = lines.slice(at + 1)

class LogCatcher extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, _error: bool) -> void:
		lines.append(message)

func test_nobody_there() -> void:
	var pid := _bot("Ada", port)
	equal("oda yoksa vazgeçer", await _exit_of(pid, NetConfig.JOIN_TIMEOUT + 5.0),
			NetTestBot.exit_code(&"net_connect_failed"))
	check("bozuk adres hemen döner", Net.join("127.0.0.1:abc", "Ada") == ERR_CANT_CONNECT and Net.state == Net.State.OFFLINE)

## Steam'in yerine aynı bilgisayarda ENet açan sahtesi durur; geri kalan yol gerçektir.
func test_steam_room() -> void:
	var steam := FakeSteam.new("Ev Sahibi", port)
	Net.steam.start(steam, FakeSteamPeer.new)
	equal("Steam odası açılır", Net.steam.host(), OK)
	check("davet edilebilir", await _until(Net.steam.can_invite))
	_bot("Ada", port, ["--steam"])
	check("arkadaş lobiden girdi", await _until(func() -> bool: return Net.players.size() == 2))
	if Net.players.size() != 2:
		return
	var a: int = Net.players.keys().back()
	equal("Steam adları", Net.players.values().map(func(p: NetPlayer) -> String: return p.name), ["Ev Sahibi", "Ada"])
	equal("aynı lobide", await link.ask(a, &"steam_lobby"), port)
	link.ask(a, &"run", [Vector2(0, -1), 1.0])
	await _wait(1.2)
	check("hareketi geliyor", spawner.bodies[a].global_position.distance_to(Vector3(10, 0, 0)) > 3.0)
	Net.leave()
	equal("host kapatınca nedeni gelir", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_host_lost"))
	equal("lobi de kapandı", steam.left, [port])

## İki pencere aynı bilgisayarda aynı kimliği taşır; ikisi de içeride kalmalı.
func test_same_computer_twice() -> void:
	Net.host("Host")
	_bot("Bir", port, ["--token=ayni"])
	await _until(func() -> bool: return Net.players.size() == 2)
	_bot("Iki", port, ["--token=ayni"])
	check("ikisi de içeride", await _until(func() -> bool: return Net.players.size() == 3))
	await _wait(3.0)
	equal("kimse kimseyi düşürmedi", Net.players.size(), 3)
