extends NetSessionCase
## Yavaş bilgisayar bir şatoyu ilk kez çizerken uzun uzun donar. Ağ kesilince iki taraf da ötekini donmuş görür.

const FREEZE := NetConfig.SILENCE_LIMIT + 2.0

func test_frozen_on_arrival() -> void:
	var network := _open_bad_network()
	network.loss = 0.0
	Net.host("Host")
	var ada := await _join("Ada", bad_port)
	var bora := await _join("Bora", bad_port)
	check("ikisi de girdi", ada != 0 and bora != 0)
	if ada == 0 or bora == 0:
		return
	check("Ada çoktan odada", await _settle(ada))
	check("Bora da girdiğini biliyor", await link.ask(bora, &"report") != null)
	await _freeze(network)
	equal("çoktan odada olan düşer, yeni gelen kalır", Net.players.keys(), [1, bora])
	equal("Ada host'un gittiğini anlar", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_host_lost"))
	check("Bora odayı bırakmadı", OS.is_process_running(pids[1]))

	check("Bora da çoktan odada", await _settle(bora))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	check("Bora yeni şatoya geçti", await link.ask(bora, &"report") != null)
	await _freeze(network)
	equal("yeni şatoya geçen de kalır", Net.players.keys(), [1, bora])
	check("Bora yine odada", OS.is_process_running(pids[1]) and await link.ask(bora, &"report", [], 16.0) != null)

## Donan oyun yaşadığını ayrı bir iş parçacığından bildirir: süresi dolmuş bile olsa beklenir, çökenle karışmaz.
func test_frozen_is_not_crashed() -> void:
	Net.host("Host")
	var ada := await _join("Ada", port)
	var bora := await _join("Bora", port)
	check("ikisi de çoktan odada", ada != 0 and bora != 0 and await _settle(ada) and await _settle(bora))
	if ada == 0 or bora == 0:
		return
	link.ask(ada, &"freeze", [int(FREEZE * 1000.0)])
	link.ask(bora, &"freeze", [60000])
	await _wait(3.0)
	OS.kill(pids.pop_back())
	await _wait(FREEZE - 3.5)
	check("donan odada", Net.players.has(ada) and Net.movement.silent_for(ada) > NetConfig.SILENCE_LIMIT)
	check("donmuşken çöken düşer", await _until(func() -> bool: return not Net.players.has(bora), 4.0))
	check("açılınca sürer", await _until(func() -> bool: return Net.movement.silent_for(ada) < 0.5, 5.0))

	check("Ada çoktan odada", await _settle(ada))
	OS.delay_msec(int(FREEZE * 1000.0))
	check("host donunca arkadaşı bekler", await link.ask(ada, &"report") != null)

	link.ask(ada, &"freeze", [60000])
	await _wait(3.0)
	Net.movement._silence[ada] = NetConfig.FROZEN_LIMIT
	check("hiç açılmayan sonunda düşer", await _until(func() -> bool: return not Net.players.has(ada), 1.0))

func _freeze(network: BadNetwork) -> void:
	network.loss = 1.0
	await _wait(FREEZE)
	network.loss = 0.0
	await _wait(0.5)

## Üssün ilk çizimi iki donmadır: 54 saniye, sonra 9 saniye daha. İkincisi bir dakika dolduktan sonra başlayabilir.
func test_two_freezes_on_arrival() -> void:
	var movement := MovementSync.new()
	movement.expect(7)
	_pass(movement, 57.0)
	check("ilk donmada beklenir", not movement.is_lost(7))
	movement._hear(7)
	_pass(movement, 5.0, true)
	_pass(movement, FREEZE)
	check("arkasından gelen ikinci donmada da", not movement.is_lost(7))
	movement._hear(7)
	_pass(movement, NetConfig.FIRST_RUN_LIMIT, true)
	_pass(movement, FREEZE)
	check("bir dakika uyanık kaldıktan sonra susan kopmuştur", movement.is_lost(7))
	movement.free()

func _pass(movement: MovementSync, seconds: float, awake := false) -> void:
	for clock: Dictionary in [movement._silence, movement._castle_ages]:
		clock[7] += seconds
	if awake:
		movement._silence[7] = 0.0
