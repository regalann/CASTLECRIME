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
