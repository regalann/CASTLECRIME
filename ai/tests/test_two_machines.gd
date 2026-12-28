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
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await frames(2)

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

func test_friend_joining_during_a_search() -> void:
	Net.host("Ada")
	check("host şatoda", await _until(func() -> bool: return not main.world.is_waiting()))
	var creatures: Creatures = main.world.get_node("Creatures")
	EventBus.phase_advance_requested.emit()
	EventBus.noise_made.emit(Vector3(3.5, 0, 5), Tuning.METER_MAX + 10.0, EventBus.NoiseKind.ITEM, 0)
	await frames(3)
	equal("sayaç dolunca sahip kalktı", creatures.castle_owner.state, EventBus.OwnerState.SEARCHING)
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "res://ai/tests/creature_bot.tscn", "--", "--bot-port=%d" % port])
	check("arkadaş katıldı", await _until(func() -> bool: return Net.players.size() == 2))
	if Net.players.size() < 2:
		return
	var id: int = Net.players.keys().back()
	var seen: Dictionary = {}
	var end := Time.get_ticks_msec() + 20000
	while seen.is_empty() and Time.get_ticks_msec() < end:
		var answer: Variant = await link.ask(id, &"creatures")
		if answer is Dictionary:
			seen = answer
		await frames(10)
	if seen.is_empty():
		check("arkadaş canlıları kurdu", false)
		return
	equal("arkadaşın gördüğü sahip", seen.owner_state, creatures.castle_owner.state)
	equal("arkadaşın gördüğü kedi", seen.cat_state, creatures.cats[0].state)
	EventBus.bait_placed.emit(1, &"milk", creatures.cats[0].global_position + Vector3(-1.5, 0, 0.5))
	await frames(60)
	seen = await link.ask(id, &"creatures")
	equal("süt içen kedi", seen.cat_state, EventBus.CatState.DRINKING)
	near("kedinin yeri", creatures.cats[0].global_position.distance_to(seen.cat_at), 0.0, 0.5)
	near("sahibin yeri", creatures.castle_owner.global_position.distance_to(seen.owner_at), 0.0, 1.0)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])
