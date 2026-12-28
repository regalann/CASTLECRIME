extends TestCase
## On günün hepsi, asıl oyunda, en az ve en çok kişiyle: her şatoda hedef tutar, en yüksek eşyaya yetişilir,
## gün biter, sıradaki şato gelir, sonunda zafer.
## Her arkadaş ayrı bir süreçtir, yalnızca boy verir. Host eşyaların yanına ışınlanır, canlılar ve engeller karışmaz;
## burada denenen gün akışı, boyla yetişilen eşyalar, kişi sayısına göre yükselen raflar ve hedeftir.

const SAVE := "user://test_campaign_save.json"

var main: GameMain
var stage: HeistStage
var link: NetTestLink
var pids: Array[int] = []
var friends: Array[int] = []

func before_each() -> void:
	# Yarıda kesilen bir denemeden kalan kayıt, oyunu başka günden başlatır.
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	link = NetTestLink.open(get_tree())
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE

func after_each() -> void:
	Net.leave()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	pids.clear()
	friends.clear()
	link.queue_free()
	main.queue_free()
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(1)

func _open_room(players: int) -> bool:
	var port := randi_range(20000, 40000)
	Net.transport = EnetTransport.new(port)
	await frames(2)
	Net.host("Ada")
	for i in players - 1:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"res://gameplay/tests/main_bot.tscn", "--", "--bot-port=%d" % port]))
	var joined := await _until(func() -> bool: return Net.players.size() == players, 40.0)
	check("%d kişi odada, beklenen %d" % [Net.players.size(), players], joined)
	friends.assign(Net.players.keys().filter(func(id: int) -> bool: return id != Net.my_id()))
	return joined

func _until(condition: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func test_two_players_win_all_ten_days() -> void:
	await _win_all_days(2)

func test_five_players_win_all_ten_days() -> void:
	await _win_all_days(5)

## Herkes boyunu bir arkadaşa verdi, dev olan oyundan çıktı: kalanlar normal boya döner, raflar iner,
## en yüksek eşya hâlâ alınabilir.
func test_giant_leaves_during_the_heist() -> void:
	if not await _open_room(3):
		return
	var director: GameDirector = main.world.get_node("Director")
	if not await _start_heist(director, 1):
		return
	_enter_castle()
	var giant: int = friends[0]
	var other: int = friends[1]
	var highest: GameItem = _loot().back()
	var before := stage.marker_of(highest).needed_height()
	_go_to_van()
	await frames(5)
	var at := main.world.players.local_body().global_position
	Net.movement.teleport(giant, at + Vector3(0, 0, 1))
	Net.movement.teleport(other, at + Vector3(0.75, 0, 0.75))
	await frames(15)
	EventBus.height_give_requested.emit(1, giant)
	await link.ask(other, &"give", [giant])
	var all_given := await _until(func() -> bool:
		return Net.height_of(giant) >= HeightRules.tallest_possible(3) - 0.001, 15.0)
	check("iki cüce bir dev yaptı: %.2f m" % Net.height_of(giant), all_given)
	link.ask(giant, &"leave", [], 0.1)
	check("dev çıktı", await _until(func() -> bool: return Net.players.size() == 2))
	friends.erase(giant)
	await frames(10)
	near("host normal boyuna döndü", Net.height_of(1), Tuning.HEIGHT_BASE, 0.001)
	near("arkadaş normal boyuna döndü", Net.height_of(other), Tuning.HEIGHT_BASE, 0.001)
	var needed := stage.marker_of(highest).needed_height()
	check("raf indi: %.2f m yerine %.2f m boy ister" % [before, needed],
			needed < before and needed <= HeightRules.tallest_possible(2))
	_check_items_on_shelves()
	equal("kalan iki kişi en yüksek eşyayı alır", await _steal(main.world.players.local_body(), highest), &"")
	stage.queue_free()

func _start_heist(director: GameDirector, day: int) -> bool:
	check("%d. gün: şato kuruldu" % day, await _until(func() -> bool:
		return main.world.castles.is_loaded(day) and not main.world.is_waiting()))
	# Host'un isteği, arkadaş da şatoyu yükleyene kadar geri çevrilir.
	var started := await _until(func() -> bool:
		EventBus.phase_advance_requested.emit()
		return director.state.phase == EventBus.Phase.HEIST)
	check("%d. gün: soygun başladı" % day, started and director.state.day == day)
	return started

func _win_all_days(players: int) -> void:
	if not await _open_room(players):
		return
	var director: GameDirector = main.world.get_node("Director")
	var days := CastleList.PATHS.size()
	for day in range(1, days + 1):
		if not await _start_heist(director, day):
			return
		await _steal_until_quota(director)
		var won := director.state.quota_met()
		check("%d. gün: hedef tutar (%d / %d)" % [day, director.state.total, director.state.quota()], won)
		if not won:
			return
		await _leave_by_van()
		equal("%d. gün: sonuç" % day, director.state.phase,
				EventBus.Phase.VICTORY if day == days else EventBus.Phase.RESULTS)
		EventBus.phase_advance_requested.emit()
	equal("zaferden sonra baştan", director.state.day, 1)

func _enter_castle() -> void:
	(main.world.get_node("Creatures") as Creatures).active = false
	stage = HeistStage.new()
	stage.adopt(main.world)
	add_child(stage)
	stage.open_glass_cases()

## Ganimet, istediği boya göre: önce boy istemeyenler. Yem, örtü, anahtar gibi araçların değeri yoktur;
## cepte yer tutmasınlar.
func _loot() -> Array:
	var loot := stage.interaction.items.all().filter(func(i: GameItem) -> bool: return i.value > 0)
	loot.sort_custom(func(a: GameItem, b: GameItem) -> bool:
		return stage.marker_of(a).needed_height() < stage.marker_of(b).needed_height())
	return loot

## Şato bir kişiyle kurulur, arkadaşlar sonra katılır veya çıkar; eşyalar raflarıyla birlikte taşınmış olmalı.
func _check_items_on_shelves() -> void:
	for i: GameItem in _loot():
		near("%s rafında durur" % i.name, i.grab_point().y, stage.marker_of(i).global_position.y, 0.02)

func _steal_until_quota(director: GameDirector) -> void:
	_enter_castle()
	_check_items_on_shelves()
	var me := main.world.players.local_body()
	var loot := _loot()
	var highest: GameItem = loot.back()
	for i: GameItem in loot:
		if i != highest and not director.state.quota_met():
			await _steal(me, i)
	var needed := stage.marker_of(highest).needed_height()
	var crew := Net.players.size()
	check("%d. gün: en yüksek eşya %d kişiye göre (%.2f m boy ister)" % [director.state.day, crew, needed],
			needed <= HeightRules.tallest_possible(crew) and (crew < 3 or needed > HeightRules.tallest_possible(2)))
	equal("%d. gün: %.2f m boy isteyen en yüksek eşya alınır" % [director.state.day, needed], await _steal(me, highest), &"")
	stage.queue_free()

## Alamadıysa engelin adını döndürür.
func _steal(me: PlayerBody, i: GameItem) -> StringName:
	await _grow_to(me, minf(stage.marker_of(i).needed_height() + 0.03, HeightRules.tallest_possible(Net.players.size()) - 0.001))
	var blocker := await stage.grab(me, i)
	if blocker == &"":
		_go_to_van()
		await frames(5)
		stage.interaction.request_interact(1, &"van:0")
		await frames(3)
	return blocker

## Gün, oyuncunun yaptığı gibi arabanın şoför kapısından biter.
func _leave_by_van() -> void:
	var interaction: Interaction = main.world.get_node(^"Interaction")
	var door := interaction.thing(&"van_door")
	interaction.move_player(1, door.global_transform * Vector3(0.0, 0.05, 0.8))
	await frames(5)
	interaction.request_interact(1, door.key)
	await frames(3)

func _go_to_van() -> void:
	var area := stage.level.layout.extraction
	stage.interaction.move_player(1, stage.level.to_global(
			Vector3(area.end.x - 0.3, area.position.y + 0.05, area.get_center().z)))

func _grow_to(me: PlayerBody, height: float) -> void:
	if Net.height_of(1) >= height:
		return
	_go_to_van()
	await frames(5)
	# Batıda araba durur; arkadaşlar öteki yanlara dizilir.
	const SIDES := [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0.75, 0, -0.75), Vector3(0.75, 0, 0.75)]
	for i in friends.size():
		Net.movement.teleport(friends[i], me.global_position + SIDES[i])
	await frames(15)
	for id in friends:
		await link.ask(id, &"give", [1])
	await _until(func() -> bool: return Net.height_of(1) >= height, 10.0)
	for id in friends:
		await link.ask(id, &"give", [0])
	check("arkadaşları %.2f m yaptı, gelen %.2f" % [height, Net.height_of(1)], Net.height_of(1) >= height)
	var total: float = friends.reduce(func(sum: float, id: int) -> float: return sum + Net.height_of(id), Net.height_of(1))
	near("toplam boy değişmedi", total, Net.players.size() * Tuning.HEIGHT_BASE, 0.001)
