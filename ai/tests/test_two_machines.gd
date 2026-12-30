extends TestCase
## Asıl oyun, iki ayrı süreç: soygun sürerken katılan arkadaş kediyi ve sahibi host'taki gibi görür.

const CreatureBot := preload("res://ai/tests/creature_bot.gd")
const SAVE := "user://test_two_machines_save.json"

var main: GameMain
var link: NetTestLink
var port := 0
var pid := 0

func before_each() -> void:
	port = NetTestLink.free_port()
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
	check("soygun başladı", await MainBot.start_heist(main))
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

## Canlıları durdurur, arkadaştaki kopyalar host'takilerin yanına gelene kadar sorar. Yer paketleri
## güvenilmez gider; arkadaş şatoyu yüklerken takıldıysa ENet ilk saniyelerde çoğunu atar.
func _ask_standing(creatures: Creatures) -> Dictionary:
	creatures.active = false
	var here := CreatureBot.described(creatures)
	var errors: Array[String] = []
	var seen: Dictionary
	for i in 40:
		seen = await _ask()
		errors.append_array(seen.errors)
		if _apart(here, seen) < 0.3:
			break
		await get_tree().create_timer(0.25).timeout
	seen.errors = errors
	return seen

func _apart(here: Dictionary, seen: Dictionary) -> float:
	var most := maxf(here.owner_at.distance_to(seen.owner_at), here.cat_at.distance_to(seen.cat_at))
	for i in here.obstacles.size():
		most = maxf(most, here.obstacles[i][1].distance_to(seen.obstacles[i][1]))
	return most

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
	seen = await _ask_standing(creatures)
	equal("süt içen kedi", seen.cat_state, EventBus.CatState.DRINKING)
	near("kedinin yeri", creatures.cats[0].global_position.distance_to(seen.cat_at), 0.0, 0.5)
	near("sahibin yeri", creatures.castle_owner.global_position.distance_to(seen.owner_at), 0.0, 0.5)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])

## Üç kez uyandırılmış, bir daha yatmayacak sahip; sonra kendiliğinden kalkıp gezinen sahip.
func test_friend_hears_about_his_sleep() -> void:
	var creatures := await _host_on(1)
	var lord := creatures.castle_owner
	for i in Tuning.OWNER_SLEEPLESS_AT:
		lord._set_state(EventBus.OwnerState.SLEEPING)
		lord.wake()
	check("host'ta uykusu kaçtı", is_inf(lord._time_left))
	var seen := await _friend_joins()
	if seen.is_empty():
		return
	equal("arkadaşta da arıyor", seen.owner_state, EventBus.OwnerState.SEARCHING)
	equal("yüzünün altında yazar", seen.owner_note, tr(&"OWNER_SLEEPLESS"))
	lord._set_state(EventBus.OwnerState.SLEEPING)
	lord.stroll()
	await get_tree().create_timer(CreatureTuning.OWNER_WAKE_TIME + 1.0).timeout
	seen = await _ask_standing(creatures)
	equal("gezinirken", seen.owner_state, EventBus.OwnerState.RETURNING)
	equal("altında yazar", seen.owner_note, tr(&"OWNER_STROLL"))
	near("sahibin yeri", lord.global_position.distance_to(seen.owner_at), 0.0, 0.5)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])

func test_friend_sees_the_geese() -> void:
	var creatures := await _host_on(2)
	var flock := creatures.flocks[0]
	await frames(3)
	EventBus.bait_placed.emit(1, &"corn", flock.members[0].global_position + Vector3(3, 0, 0))
	await frames(3)
	equal("mısır", flock.state, GooseFlock.State.EATING)
	var seen := await _friend_joins()
	if seen.is_empty():
		return
	equal("katılınca gördüğü sürü", seen.obstacles[0][0], GooseFlock.State.EATING)
	EventBus.item_picked_up.emit(1, 1)
	await frames(60)
	seen = await _ask_standing(creatures)
	equal("mısır gidince", seen.obstacles[0][0], GooseFlock.State.GUARD)
	for goose: Goose in flock.members:
		near("%d. kazın yeri" % goose.index, goose.global_position.distance_to(seen.obstacles[goose.index][1]), 0.0, 0.5)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])

func test_friend_sees_which_soldier_stopped() -> void:
	var creatures := await _host_on(8)
	await frames(3)
	var squad := creatures.flocks[0] as SoldierSquad
	EventBus.key_pulled.emit(squad.obstacle_id, (squad.members[2] as ToySoldier).member_id)
	var seen := await _friend_joins()
	if seen.is_empty():
		return
	seen = await _ask_standing(creatures)
	for soldier: ToySoldier in squad.members:
		equal("%d. asker" % soldier.index, seen.obstacles[soldier.index][0], soldier.state)
		near("%d. askerin yeri" % soldier.index, soldier.global_position.distance_to(seen.obstacles[soldier.index][1]), 0.0, 0.5)
	equal("yalnızca biri durdu", squad.members.filter(func(m: ToySoldier) -> bool: return m.unwound).size(), 1)
	equal("arkadaştaki hatalar", seen.errors, [] as Array[String])
