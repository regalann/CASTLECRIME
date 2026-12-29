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
