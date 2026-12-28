extends TestCase
## Asıl oyun, iki ayrı süreç: soygun sürerken katılan arkadaş kediyi ve sahibi host'taki gibi görür.

const SAVE := "user://test_two_machines_save.json"

var main: GameMain
var link: NetTestLink
var port := 0
var pid := 0

func before_each() -> void:
	port = randi_range(20000, 40000)
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())

func after_each() -> void:
	Net.leave()
	if pid and OS.is_process_running(pid):
		OS.kill(pid)
	main.queue_free()
	link.queue_free()
	Net.transport = EnetTransport.new()
	DirAccess.remove_absolute(SAVE)
	await frames(1)

func _until(condition: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

## Oyunu o günden açar, soygunu başlatır.
func _host_on(day: int) -> Creatures:
	SaveStore.new(SAVE).write({ "day": day, "run_total": 0, "best_day": day })
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await frames(2)
	Net.host("Ada")
	check("host şatoda", await _until(func() -> bool: return not main.world.is_waiting()))
	EventBus.phase_advance_requested.emit()
	return main.world.get_node("Creatures")

## Arkadaşın oyununu açar; canlıları kurunca gördüklerini döndürür, olmazsa boş.
func _friend_joins() -> Dictionary:
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "res://ai/tests/creature_bot.tscn", "--", "--bot-port=%d" % port])
	if not await _until(func() -> bool: return Net.players.size() == 2):
		check("arkadaş katıldı", false)
		return {}
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end:
		var seen: Variant = await _ask()
		if seen is Dictionary and not seen.is_empty():
			return seen
		await frames(10)
	check("arkadaş canlıları kurdu", false)
	return {}

func _ask() -> Variant:
	return await link.ask(Net.players.keys().back(), &"creatures")

func test_friend_joining_during_a_search() -> void:
	var creatures := await _host_on(1)
	EventBus.noise_made.emit(Vector3(3.5, 0, 5), Tuning.METER_MAX + 10.0, EventBus.NoiseKind.ITEM, 0)
	await frames(3)
	equal("sayaç dolunca sahip kalktı", creatures.castle_owner.state, EventBus.OwnerState.SEARCHING)
	var seen := await _friend_joins()
	if seen.is_empty():
		return
	equal("arkadaşın gördüğü sahip", seen.owner_state, creatures.castle_owner.state)
	equal("arkadaşın gördüğü kedi", seen.cat_state, creatures.cats[0].state)
	EventBus.bait_placed.emit(1, &"milk", creatures.cats[0].global_position + Vector3(-1.5, 0, 0.5))
	await frames(60)
	seen = await _ask()
	equal("süt içen kedi", seen.cat_state, EventBus.CatState.DRINKING)
	near("kedinin yeri", creatures.cats[0].global_position.distance_to(seen.cat_at), 0.0, 0.5)
	near("sahibin yeri", creatures.castle_owner.global_position.distance_to(seen.owner_at), 0.0, 1.0)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])

func test_friend_sees_the_geese() -> void:
	var creatures := await _host_on(2)
	var flock := creatures.flocks[0]
	await frames(3)
	EventBus.bait_placed.emit(1, &"corn", flock.geese[0].global_position + Vector3(3, 0, 0))
	await frames(3)
	equal("mısır", flock.state, GooseFlock.State.EATING)
	var seen := await _friend_joins()
	if seen.is_empty():
		return
	equal("katılınca gördüğü sürü", seen.geese_state, GooseFlock.State.EATING)
	EventBus.item_picked_up.emit(1, 1)
	await frames(60)
	seen = await _ask()
	equal("mısır gidince", seen.geese_state, GooseFlock.State.GUARD)
	for goose in flock.geese:
		near("%d. kazın yeri" % goose.index, goose.global_position.distance_to(seen.geese_at[goose.index]), 0.0, 0.5)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])
