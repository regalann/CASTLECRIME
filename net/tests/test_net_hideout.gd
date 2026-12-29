extends NetSessionCase
## Üste: emote'lar, şapkalar ve doğma yerleri.

var _asked: Array = []

func _on_asked(peer_id: int, emote: StringName) -> void:
	_asked.append([peer_id, emote])

func _seen(id: int) -> Array:
	var report: Dictionary = await link.ask(id, &"report")
	return report.events.filter(func(e: Array) -> bool: return e[0] == &"player_emoted").map(func(e: Array) -> Array: return e[1])

func test_emotes() -> void:
	EventBus.emote_requested.connect(_on_asked)
	Net.host("Host")
	var a := await _join("Ada", port)
	var b := await _join("Bora", port)
	await link.ask(a, &"emote", [[&"twerk", &"", &"yok_boyle", &"fig"]])
	await link.ask(a, &"emote", [[&"loser"], b])
	equal("istek host'a sırasıyla gelir, uydurma ad ve başkası adına istenen gelmez", _asked,
			[[a, &"twerk"], [a, &""], [a, &"fig"]])
	_asked.clear()
	var many: Array = []
	many.resize(50)
	many.fill(&"fig")
	await link.ask(b, &"emote", [many + [&""]])
	check("yağdıranın isteği sınırlanır: %d" % _asked.size(), _asked.size() <= EventRelay.MAX_EMOTES * 2 + 1)
	equal("bırakması yine de geçer", _asked.back(), [b, &""])

	EventBus.player_emoted.emit(a, &"twerk")
	EventBus.player_emoted.emit(b, &"fig")
	EventBus.player_emoted.emit(b, &"")
	var c := await _join("Can", port)
	for id: int in [a, b]:
		equal("içerideki hepsini görür", await _seen(id), [[a, &"twerk"], [b, &"fig"], [b, &""]])
	equal("sonradan gelen yalnızca süreni görür", await _seen(c), [[a, &"twerk"]])
	await link.ask(a, &"leave", [], 0.1)
	await _until(func() -> bool: return not Net.players.has(a))
	equal("çıkanın emote'u anlatılmaz", Net.events.last(&"emote", a, []), [])
	EventBus.emote_requested.disconnect(_on_asked)

func _hats() -> Dictionary:
	var out := {}
	for id: int in Net.players:
		out[id] = Net.players[id].hat
	return out

func test_hats() -> void:
	Net.host("Host")
	var a := await _join("Ada", port)
	var b := await _join("Bora", port)
	equal("seçene kadar herkeste sırasının şapkası", _hats(), {1: 0, a: 1, b: 2})
	EventBus.hat_requested.emit(a, 2)
	EventBus.hat_requested.emit(1, 3)
	EventBus.hat_requested.emit(777, 3)
	equal("aynı şapkayı iki kişi takabilir", _hats(), {1: 3, a: 2, b: 2})
	var c := await _join("Can", port)
	for id: int in [a, b, c]:
		equal("herkes görür, sonradan gelen de", (await link.ask(id, &"report")).hats, {1: 3, a: 2, b: 2, c: 3})

	await link.ask(a, &"leave", [], 0.1)
	await _until(func() -> bool: return not Net.players.has(a))
	var d := await _join("Deniz", port)
	equal("çıkanın yerine gelen onun şapkasını devralmaz", [Net.players[d].slot, Net.players[d].hat], [1, 1])
	a = await _join("Ada", port)
	equal("çıkıp dönen seçtiği şapkayla gelir", [Net.players[a].slot, Net.players[a].hat], [4, 2])
	await _wait(0.3)
	equal("dönüşünü herkes öyle görür", (await link.ask(b, &"report")).hats, {1: 3, b: 2, c: 3, d: 1, a: 2})

	Net.leave()
	Net.host("Host")
	equal("yeni odada seçimler unutulur", _hats(), {1: 0})

## Üs, şatolar arasındadır. Orada olan şatoya, şatoda olan üsse kalmamalı.
func test_spawning_in_the_hideout() -> void:
	Net.host("Host")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	NetTestBot.build_castle(spawner, Castles.HIDEOUT)
	EventBus.item_picked_up.emit(4, 1)
	var a := await _join("Ada", port)
	var home := spawner.spawn_position(Net.players[a].slot)
	Net.movement.teleport(a, Vector3(50, 0, 50))
	await link.ask(a, &"use_castle", [Castles.HIDEOUT])
	await _wait(0.5)
	check("üssünü kuran doğma yerine konur", spawner.bodies[a].global_position.distance_to(home) < 0.5)
	check("sonradan gelen üste olanı bilir", (await link.ask(a, &"report")).events.has([&"item_picked_up", [4, 1]]))

	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	var b := await _join("Bora", port)
	var told: Array = (await link.ask(b, &"report")).events
	check("yolda katılan yolda olduğunu bilir", told.has([&"phase_changed", [EventBus.Phase.TRAVEL, 1]]))
	check("ona üsteki eşya anlatılmaz", not told.has([&"item_picked_up", [4, 1]]))
