extends NetSessionCase
## Kişi sayısı ve ona bağlı raf yükseklikleri; cüceden deve kadar bütün boylar.

## Alçak, tek arkadaşlık ve en yüksek raf: şato planında yazan boylar.
const PLANNED: Array[float] = [1.2, 2.00, 2.20, 2.45, 2.65]

func _crew_events(seen: Dictionary) -> Array:
	return seen.events.filter(func(e: Array) -> bool: return e[0] == &"crew_size_changed").map(func(e: Array) -> int: return e[1][0])

func _shelves(players: int) -> Array:
	return PLANNED.map(func(planned: float) -> float: return HeightRules.needed_height(planned, players))

## Her makine rafları duyduğu son sayıdan kendisi hesaplar; hepsi host'unkiyle aynı çıkmalı.
func _check_shelves(when: String, ids: Array, players: int) -> void:
	await _wait(0.3)
	for id: int in ids:
		equal("%s: %d rafları aynı yükseklikte görüyor" % [when, id],
				_shelves(_crew_events(await link.ask(id, &"report")).back()), _shelves(players))

func test_two_machines_crew_size() -> void:
	# Oda açılmadan bildirilen sayı da sonradan gelene ulaşır.
	EventBus.crew_size_changed.emit(1)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	Net.host("Host")
	var a := await _join("Ada", port)
	check("girdi", a != 0)
	if a == 0:
		return
	EventBus.crew_size_changed.emit(2)
	await _check_shelves("lobiye biri girdi", [a], 2)
	equal("sayılar sırasıyla geldi", _crew_events(await link.ask(a, &"report")), [1, 2])

func test_five_machines_crew_size() -> void:
	Net.host("Host")
	EventBus.crew_size_changed.emit(1)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	var ids := []
	for bot_name: String in ["Ada", "Bora", "Can", "Defne"]:
		ids.append(await _join(bot_name, port))
		EventBus.crew_size_changed.emit(Net.players.size())
	check("beş kişi içeride", Net.players.size() == 5 and 0 not in ids)
	if Net.players.size() != 5:
		return
	await _check_shelves("lobide beş kişi", ids, 5)

	# Soygunda biri çıkar: raflar iner.
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
	await link.ask(ids[0], &"leave", [], 0.1)
	check("ayrılan düştü", await _until(func() -> bool: return Net.players.size() == 4, 3.0))
	EventBus.crew_size_changed.emit(4)
	await _check_shelves("soygunda biri çıktı", ids.slice(1), 4)

	# Soygunda biri girer: raflar yükselmez, sayı yeniden bildirilmez. Gelen sayıyı evreden önce öğrenir.
	var late := await _join("Ece", port)
	check("soyguna girdi", late != 0)
	if late == 0:
		return
	await _check_shelves("soyguna biri girdi", ids.slice(1) + [late], 4)
	var order: Array = (await link.ask(late, &"report")).events.map(func(e: Array) -> StringName: return e[0])
	check("sayıyı evreden önce öğrendi", order.find(&"crew_size_changed") < order.find(&"phase_changed"))

## Dört arkadaş bütün boyunu birine verir. Hız denetimi cüceyi de devi de geri çekmemeli.
func test_dwarfs_and_giant() -> void:
	Net.host("Host")
	var ids := []
	for bot_name: String in ["Ada", "Bora", "Can", "Defne"]:
		ids.append(await _join(bot_name, port))
	check("beş kişi içeride", Net.players.size() == 5 and 0 not in ids)
	if Net.players.size() != 5:
		return
	var giant: int = ids[3]
	for i in 5:
		Net.movement.teleport(Net.players.keys()[i], Vector3(0.9, 0, 0).rotated(Vector3.UP, i * TAU / 5))
	await _wait(0.6)
	EventBus.height_give_requested.emit(1, giant)
	for id: int in ids.slice(0, 3):
		await link.ask(id, &"give", [giant])
	await _until(func() -> bool: return Net.height_of(giant) > Tuning.HEIGHT_MAX - 0.001, 12.0)
	near("dev, dört arkadaşın bütün boyunu aldı", Net.height_of(giant), Tuning.HEIGHT_MAX, 0.001)
	check("ötekiler cüce", _heights().values().filter(func(h: float) -> bool: return is_equal_approx(h, Tuning.HEIGHT_MIN)).size() == 4)
	near("toplam aynı", _total(), Tuning.HEIGHT_BASE * 5, 0.001)
	await _wait(0.3)
	await _check_same_heights("dev ve cüceler", ids)

	var epochs := {}
	var starts := {}
	for i in 2:
		var id: int = [giant, ids[0]][i]
		Net.movement.teleport(id, Vector3(-20 + i * 40, 0, 0))
	await _wait(0.5)
	for id: int in [giant, ids[0]]:
		epochs[id] = Net.movement._epochs[id]
		starts[id] = Net.movement.position_of(id)
		link.ask(id, &"run", [Vector2(0, -1), 2.0])
	await _wait(2.6)
	for id: int in [giant, ids[0]]:
		var expected := Tuning.SPEED_RUN * HeightRules.speed_mult(Net.height_of(id)) * 2.0
		var distance := starts[id].distance_to(Net.movement.position_of(id)) as float
		equal("%.2f m boyunda koşan geri çekilmedi" % Net.height_of(id), Net.movement._epochs[id], epochs[id])
		check("%.2f m boyunda koştu: %.1f / %.1f m" % [Net.height_of(id), distance, expected], distance > expected * 0.6 and distance < expected * 1.15)
