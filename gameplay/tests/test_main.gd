extends TestCase
## Asıl oyun baştan sona: test host olur, arkadaşı aynı oyunu açan ayrı bir Godot sürecidir.

const SAVE := "user://test_main_save.json"

var main: GameMain
var link: NetTestLink
var port := 0
var pid := 0

func before_each() -> void:
	port = NetTestLink.free_port()
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await frames(2)

func after_each() -> void:
	Net.leave()
	if pid and OS.is_process_running(pid):
		OS.kill(pid)
	pid = 0
	main.queue_free()
	link.queue_free()
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(1)

func _until(condition: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func _host() -> void:
	equal("oda kuruldu", Net.host("Ada"), OK)
	check("host üste", await _until(func() -> bool: return not main.world.is_waiting()))

func _start_heist() -> void:
	check("soygun başladı", await MainBot.start_heist(main))

## Arkadaşın peer_id'si; gelemezse 0.
func _friend_joins() -> int:
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), "res://gameplay/tests/main_bot.tscn", "--",
			"--bot-port=%d" % port])
	if not await _until(func() -> bool: return Net.players.size() == 2):
		return 0
	return Net.players.keys().back()

## Arkadaşın raporu; doğma yerine konana kadar bekler.
func _friend_placed(id: int) -> Dictionary:
	var end := Time.get_ticks_msec() + 20000
	var report: Dictionary = {}
	while Time.get_ticks_msec() < end:
		var answer: Variant = await link.ask(id, &"report")
		if answer is Dictionary:
			report = answer
			if not report.waiting:
				break
	return report

func _near_a_spawn(position: Vector3) -> bool:
	return main.world.castles.castle.markers(LevelMarker.Kind.PLAYER_SPAWN).any(
			func(m: LevelMarker) -> bool: return m.global_position.distance_to(position) < 0.6)

## Üste buluşur, boy vermeyi dener, birlikte yola çıkarlar. Soyguna herkes kendi boyuyla başlar.
func test_two_friends_meet_in_the_hideout_and_start_a_heist() -> void:
	await _host()
	var id := await _friend_joins()
	if id == 0:
		check("arkadaş katıldı", false)
		return
	await _both_at_the_spawns(id, Castles.HIDEOUT)
	check("üs çizilir", not get_viewport().disable_3d)
	await _share_height(id)

	await _start_heist()
	await _both_at_the_spawns(id, 1)
	equal("üste denenen boylar soyguna taşınmaz", [Net.height_of(1), Net.height_of(id)], [Tuning.HEIGHT_BASE, Tuning.HEIGHT_BASE])
	await _share_height(id)

func _both_at_the_spawns(id: int, day: int) -> void:
	var friend := await _friend_placed(id)
	check("%d: arkadaş yerine kondu" % day, not friend.get("waiting", true))
	equal("%d: ikisi de aynı yerde" % day, [main.world.castles.day, friend.get("day")], [day, day])
	var here := main.world.players.bodies[1].global_position
	var there: Vector3 = friend.get("position", Vector3.INF)
	check("%d: host doğma yerinde" % day, _near_a_spawn(here))
	check("%d: arkadaş doğma yerinde" % day, _near_a_spawn(there))
	check("%d: üst üste doğmadılar" % day, here.distance_to(there) > 0.8)

func _share_height(id: int) -> void:
	Net.movement.teleport(id, main.world.players.bodies[1].global_position + Vector3(1.0, 0, 0))
	await frames(20)
	await link.ask(id, &"give", [1])
	check("host uzadı", await _until(func() -> bool: return Net.height_of(1) > Tuning.HEIGHT_BASE + 0.1, 5.0))
	await link.ask(id, &"give", [0])
	await frames(20)
	near("toplam boy değişmedi", Net.height_of(1) + Net.height_of(id), 2.0 * Tuning.HEIGHT_BASE, 0.001)
	var friend: Dictionary = await link.ask(id, &"report")
	near("arkadaşın gördüğü boy aynı", friend.heights[0], Net.height_of(1), 0.001)

## Hareket herkeste başlar ve biter. Twerk yapan kendini dışarıdan görür; yürüyünce ya da kucağına büyük eşya alınca biter.
func test_emotes_are_seen_by_everyone() -> void:
	var seen: Dictionary[int, StringName] = {}
	var on_emote := func(who: int, emote: StringName) -> void: seen[who] = emote
	EventBus.player_emoted.connect(on_emote)
	await _host()
	var id := await _friend_joins()
	await _friend_placed(id)
	await _start_heist()
	await _friend_placed(id)
	await link.ask(id, &"emote", [&"twerk"])
	check("host arkadaşının twerkini görür", await _until(func() -> bool: return seen.get(id) == &"twerk", 5.0))
	await frames(40)
	var friend: Dictionary = await link.ask(id, &"report")
	equal("yapan da kendi hareketini duyar", friend.emotes.get(id), &"twerk")
	check("yapan kendini dışarıdan görür", friend.outside)
	await link.ask(id, &"hold_key", [Controls.MOVE_FORWARD, true])
	check("yürüyünce host'ta biter", await _until(func() -> bool: return seen.get(id) == &"", 5.0))
	await link.ask(id, &"hold_key", [Controls.MOVE_FORWARD, false])
	EventBus.emote_requested.emit(1, &"middle_finger")
	await frames(45)
	friend = await link.ask(id, &"report")
	equal("arkadaş host'un hareketini görür", friend.emotes.get(1), &"middle_finger")
	equal("yürüyenin twerki onda da bitti", friend.emotes.get(id), &"")
	check("kamerası gözüne döndü", not friend.outside)
	check("süresi dolunca biter", await _until(func() -> bool: return seen.get(1) == &"", 5.0))
	await link.ask(id, &"emote", [&"twerk"])
	check("yeniden twerk", await _until(func() -> bool: return seen.get(id) == &"twerk", 5.0))
	var items := (main.world.get_node("Interaction") as Interaction).items
	items.take(id, items.all().filter(func(i: GameItem) -> bool: return i.large)[0])
	check("kucağına büyük eşya alınca biter", await _until(func() -> bool: return seen.get(id) == &"", 5.0))
	await link.ask(id, &"emote", [&"fig"])
	await frames(30)
	friend = await link.ask(id, &"report")
	equal("büyük eşyayla yapamaz", [seen.get(id), friend.emotes.get(id)], [&"", &""])
	EventBus.player_emoted.disconnect(on_emote)

## Hedef dolunca günü host olmayan oyuncu da şoför kapısından bitirir; dolduktan sonra katılan da bunu bilir.
func test_friend_ends_the_day_at_the_drivers_door() -> void:
	await _host()
	await _start_heist()
	var director: GameDirector = main.world.get_node("Director")
	EventBus.item_secured.emit(9999, director.state.quota())
	var id := await _friend_joins()
	var friend := await _friend_placed(id) if id else {}
	check("arkadaş şatoda", not friend.get("waiting", true))
	equal("uzaktan önerilmez", await link.ask(id, &"use", [&"van_door"]), [])
	await frames(10)
	equal("soygun sürüyor", director.state.phase, EventBus.Phase.HEIST)
	var door := (main.world.get_node("Interaction") as Interaction).thing(&"van_door")
	Net.movement.teleport(id, door.global_transform * Vector3(0.0, 0.05, 0.8))
	await frames(20)
	equal("kapının önünde", await link.ask(id, &"use", [&"van_door"]), [InteractOffer.END_DAY, &""])
	check("gün bitti", await _until(func() -> bool: return director.state.phase == EventBus.Phase.RESULTS, 5.0))

func test_joining_during_a_heist() -> void:
	await _host()
	await _start_heist()
	EventBus.emote_requested.emit(1, &"twerk")
	var id := await _friend_joins()
	var friend := await _friend_placed(id) if id else {}
	check("geç gelen şatoda", not friend.get("waiting", true))
	check("geç gelen doğma yerinde", _near_a_spawn(friend.get("position", Vector3.INF)))
	equal("geç gelen, host'un süren twerkini görür", friend.get("emotes", {}).get(1), &"twerk")

## Ekip yoldayken gelen arkadaş da şatoyu kurar; soygun onu bekler, ikisine birlikte açılır.
func test_joining_on_the_road() -> void:
	await _host()
	var director: GameDirector = main.world.get_node(^"Director")
	director.travel_time = 60.0
	EventBus.phase_advance_requested.emit()
	await main.world.castles.loaded
	var id := await _friend_joins()
	check("yolda katıldı", id != 0)
	if id == 0:
		return
	director.travel_time = 0.0
	check("soygun başladı", await _until(func() -> bool: return director.state.phase == EventBus.Phase.HEIST))
	await _both_at_the_spawns(id, 1)

## Dönen oyuncunun şatosu kurulunca yerleşme isteği gelir; tutsağı doğma yerine değil hücresine koymalı.
func test_rejoining_does_not_escape_the_dungeon() -> void:
	await _host()
	var id := await _friend_joins()
	if id == 0:
		check("arkadaş katıldı", false)
		return
	await _friend_placed(id)
	await _start_heist()
	EventBus.player_caught.emit(id)
	await frames(20)
	check("yakalanan hücrede", _in_cell((await link.ask(id, &"report")).position))
	link.ask(id, &"leave", [], 0.1)
	check("arkadaş çıktı", await _until(func() -> bool: return Net.players.size() == 1))
	id = await _friend_joins()
	var friend := await _friend_placed(id) if id else {}
	check("arkadaş döndü, şatosu kuruldu", not friend.get("waiting", true))
	check("hâlâ tutsak", (main.world.get_node("Interaction") as Interaction).jail.has(id))
	await frames(20)
	friend = await link.ask(id, &"report")
	check("kendi oyununda da hücrede: %s" % friend.position, _in_cell(friend.position))
	check("host'ta da hücrede", _in_cell(Net.movement.position_of(id)))

func _in_cell(position: Vector3) -> bool:
	var castle := main.world.castles.castle
	return castle.room_at(position) == castle.markers(LevelMarker.Kind.CELL)[0].room

func test_leaving_returns_to_the_menu_and_a_new_room_opens() -> void:
	check("menüde oyun yok", main.world == null)
	check("menüde mikrofon kapalı", not main.voice.mic_enabled)
	await _host()
	check("oyunda mikrofon açık", main.voice.mic_enabled)
	check("üste kontroller açık", main.world.rig().controls_enabled)
	await _start_heist()
	(main.get_node(^"Visuals/Finale") as Finale).skip()   # şatoya varış filmi
	await get_tree().process_frame
	await get_tree().process_frame
	check("soygunda şato çizilir", not get_viewport().disable_3d)
	check("soygunda kontroller açık", main.world.rig().controls_enabled)
	main.ui.set_paused(true)
	check("menü açıkken kontroller kapalı", not main.world.rig().controls_enabled)
	var path := main.world.get_path()

	Net.leave()
	check("çıkınca oyun silindi", main.world == null and not has_node(path))
	check("çıkınca menü çizilir", not get_viewport().disable_3d)
	check("çıkınca mikrofon kapandı", not main.voice.mic_enabled)
	check("menü kamerası", main.get_viewport().get_camera_3d() == main.get_node("MenuCamera"))
	await frames(1)
	await _host()
	# Yol değişirse istemciler host'u bulamaz.
	equal("yeni odanın yolu aynı", main.world.get_path(), path)

## Üs de şato da kurulurken perde kapalıdır, gövde boşluğa düşmez. Yolda şatosu önce kurulan ötekileri bekler.
func test_curtain_between_the_hideout_and_the_castle() -> void:
	await _host()
	var body := main.world.players.local_body()
	EventBus.height_changed.emit(1, 3.0)
	await _until(func() -> bool: return body.body_height > 2.9, 5.0)
	body.teleport(Vector3(200, 5, 0))
	main.world.rig()._add_look(Vector2(0.0, 300.0))
	EventBus.player_stunned.emit(1, 0, 60.0)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 2)
	check("yola çıkınca perde kapanır", _is_held(body))
	check("ikinci günün şatosu kuruldu", await _until(func() -> bool: return main.world.castles.is_loaded(2)))
	await main.world.castles.loaded
	await frames(2)
	check("soygun açılana kadar bekler", _is_held(body))
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	check("soygun açılınca perde açılır", not main.world.is_waiting() and not body.waiting)
	check("şatonun doğma yerinde", _near_a_spawn(body.global_position))
	var ahead := main.world.players.spawn_points[0].global_basis.z
	near("doğma noktasının gösterdiği yöne, karşıya bakar", main.world.rig().look_direction().angle_to(ahead), 0.0, 0.01)
	near("dev yolda normal boyuna döner", body.body_height, Tuning.HEIGHT_BASE, 0.001)
	check("yolda ayılır", not body.is_stunned())

	body.teleport(Vector3(200, 5, 0))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	check("üs kurulurken perde kapalı", _is_held(body))
	check("üs yeniden kuruldu", await _until(func() -> bool: return main.world.castles.is_loaded(Castles.HIDEOUT)))
	check("ilk kareler perdenin arkasında çizilir", _is_held(body))
	await main.world.castles.loaded
	check("çizilince perde açılır, gövde yeniden hareketli", not main.world.is_waiting() and not body.waiting)
	check("üssün doğma yerinde", _near_a_spawn(body.global_position))

func _is_held(body: PlayerBody) -> bool:
	return main.world.is_waiting() and body.waiting and body.velocity.is_zero_approx() \
			and not main.world.rig().controls_enabled
