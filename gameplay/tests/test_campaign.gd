extends TestCase
## On günün hepsi, asıl oyunda, iki kişiyle: her şatoda hedef tutar, gün biter, sıradaki şato gelir, sonunda zafer.
## Arkadaş ayrı bir süreçtir, yalnızca boy verir. Host eşyaların yanına ışınlanır, canlılar ve engeller karışmaz;
## burada denenen gün akışı, boyla yetişilen eşyalar ve hedeftir.

const SAVE := "user://test_campaign_save.json"

var main: GameMain
var stage: HeistStage
var link: NetTestLink
var pid := 0
var friend := 0

func before_each() -> void:
	var port := randi_range(20000, 40000)
	link = NetTestLink.open(get_tree())
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	Net.transport = EnetTransport.new(port)
	await frames(2)
	Net.host("Ada")
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"res://gameplay/tests/main_bot.tscn", "--", "--bot-port=%d" % port])
	if await _until(func() -> bool: return Net.players.size() == 2):
		friend = Net.players.keys().back()

func after_each() -> void:
	Net.leave()
	if pid and OS.is_process_running(pid):
		OS.kill(pid)
	link.queue_free()
	main.queue_free()
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(1)

func _until(condition: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func test_two_friends_win_all_ten_days() -> void:
	check("arkadaş katıldı", friend != 0)
	if friend == 0:
		return
	var director: GameDirector = main.world.get_node("Director")
	var days := CastleList.PATHS.size()
	for day in range(1, days + 1):
		check("%d. gün: şato kuruldu" % day, await _until(func() -> bool:
			return main.world.castles.is_loaded(day) and not main.world.is_waiting()))
		# Host'un isteği, arkadaş da şatoyu yükleyene kadar geri çevrilir.
		var started := await _until(func() -> bool:
			EventBus.phase_advance_requested.emit()
			return director.state.phase == EventBus.Phase.HEIST)
		check("%d. gün: soygun başladı" % day, started and director.state.day == day)
		if not started:
			return
		await _steal_until_quota(director)
		var won := director.state.quota_met()
		check("%d. gün: hedef tutar (%d / %d)" % [day, director.state.total, director.state.quota()], won)
		if not won:
			return
		EventBus.phase_advance_requested.emit()
		equal("%d. gün: sonuç" % day, director.state.phase,
				EventBus.Phase.VICTORY if day == days else EventBus.Phase.RESULTS)
		EventBus.phase_advance_requested.emit()
	equal("zaferden sonra baştan", director.state.day, 1)

func _steal_until_quota(director: GameDirector) -> void:
	(main.world.get_node("Creatures") as Creatures).active = false
	stage = HeistStage.new()
	stage.adopt(main.world)
	add_child(stage)
	stage.open_glass_cases()
	var me := main.world.players.local_body()
	# Yem, örtü, anahtar gibi araçların değeri yoktur; cepte yer tutmasınlar.
	var loot := stage.interaction.items.all().filter(func(i: GameItem) -> bool: return i.value > 0)
	# Önce boy istemeyenler: arkadaştan ancak gerektiği kadar istenir.
	loot.sort_custom(func(a: GameItem, b: GameItem) -> bool:
		return stage.marker_of(a).needed_height() < stage.marker_of(b).needed_height())
	for i: GameItem in loot:
		if director.state.quota_met():
			break
		await _grow_to(me, minf(stage.marker_of(i).needed_height() + 0.03, Tuning.HEIGHT_MAX))
		if await stage.grab(me, i) == &"":
			_go_to_van()
			await frames(5)
			stage.interaction.request_interact(1, &"van:0")
			await frames(3)
	stage.queue_free()

func _go_to_van() -> void:
	var area := stage.level.layout.extraction
	stage.interaction.move_player(1, stage.level.to_global(
			Vector3(area.end.x - 0.3, area.position.y + 0.05, area.get_center().z)))

func _grow_to(me: PlayerBody, height: float) -> void:
	if Net.height_of(1) >= height:
		return
	_go_to_van()
	await frames(5)
	# Arabanın öteki yanı: araba tarafına ışınlanan arkadaş kasanın içinde kalır, araya duvar girmiş sayılır.
	Net.movement.teleport(friend, me.global_position + Vector3(1.0, 0.0, 0.0))
	await frames(15)
	await link.ask(friend, &"give", [1])
	await _until(func() -> bool: return Net.height_of(1) >= height, 5.0)
	await link.ask(friend, &"give", [0])
	check("arkadaşı %.2f m yaptı, gelen %.2f" % [height, Net.height_of(1)], Net.height_of(1) >= height)
	near("toplam boy değişmedi", Net.height_of(1) + Net.height_of(friend), 2.0 * Tuning.HEIGHT_BASE, 0.001)
