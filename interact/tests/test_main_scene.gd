extends TestCase
## Etkileşim asıl oyunun içinde: gerçek oda, kurallar ve doğan oyuncular. Arkadaş, oyunu açan ayrı bir süreçtir;
## o olmasa ilk yakalanmada herkes yakalanmış sayılır ve soygun biterdi.

const SAVE := "user://test_interact_main_save.json"

var main: GameMain
var stage: HeistStage
var me: PlayerBody
var link: NetTestLink
var pid := 0
var friend := 0

func before_each() -> void:
	var port := randi_range(20000, 40000)
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await frames(2)
	Net.host("Ada")
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"res://gameplay/tests/main_bot.tscn", "--", "--bot-port=%d" % port])
	await _until(func() -> bool: return not main.world.is_waiting() and main.world.players.bodies.size() == 2)
	friend = Net.players.keys().back()
	while (await link.ask(friend, &"report")).waiting:
		pass
	EventBus.phase_advance_requested.emit()
	await frames(5)
	stage = HeistStage.new()
	stage.adopt(main.world)
	add_child(stage)
	me = main.world.players.local_body()

func after_each() -> void:
	Net.leave()
	if pid and OS.is_process_running(pid):
		OS.kill(pid)
	main.queue_free()
	link.queue_free()
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(1)

func _until(condition: Callable, seconds := 20.0) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame

func test_steal_load_hide_and_get_caught() -> void:
	check("soygun başladı", stage.interaction.is_open)
	check("ipucu kendi gövdesini buldu", stage.interaction.input.camera_of(me) != null)
	var totals: Array[int] = []
	var on_total := func(total: int, _quota: int) -> void: totals.append(total)
	EventBus.loot_total_changed.connect(on_total)

	var loot := stage.low_item()
	equal("eşya alınır", await stage.grab(me, loot), &"")
	var area := stage.level.layout.extraction
	stage.interaction.move_player(1, stage.level.to_global(area.get_center() * Vector3(1, 0, 1)
			+ Vector3(area.size.x * 0.5 - 0.3, 0.05, 0.0)))
	await frames(5)
	stage.interaction.request_interact(1, &"van:0")
	await frames(5)
	equal("ganimet hedefe sayıldı", totals.back() if totals else 0, loot.value)
	EventBus.loot_total_changed.disconnect(on_total)

	var cell := stage.interaction.jail.door
	EventBus.player_caught.emit(friend)
	await frames(20)
	var report: Dictionary = await link.ask(friend, &"report")
	check("arkadaş kendi oyununda da hücrede: %s" % report.position, _in_cell(report.position))
	check("hücrenin önünde yer var", await stage.stand_by(me, cell.global_transform * Vector3(0, 1, 0.8), 0.1, 0.8))
	stage.interaction.request_interact(1, cell.key)
	check("arkadaş kurtuldu", stage.interaction.jail.is_empty())
	equal("hücrenin kapısı açıldı", cell.state, Door.OPEN)

	var second := stage.low_item()
	equal("ikinci eşya alınır", await stage.grab(me, second), &"")
	var curtain := stage.spot(&"curtain")
	stage.interaction.move_player(1, curtain.global_position + curtain.global_basis.z * 0.9 + Vector3.UP * 0.05)
	await frames(5)
	stage.interaction.request_interact(1, curtain.key)
	await frames(5)
	check("saklandı", stage.interaction.hiding.is_hidden(1) and not me.visible)

	EventBus.player_caught.emit(1)
	await frames(10)
	check("saklandığı yerden çıktı", not stage.interaction.hiding.is_hidden(1) and me.visible)
	equal("eşyası düştü", second.state, GameItem.State.LOOSE)
	check("hücrede: %s" % me.global_position, _in_cell(me.global_position))
	equal("kapı üstüne kapandı", cell.state, Door.CLOSED)

## Hücre işareti hücrenin içindedir.
func _in_cell(at: Vector3) -> bool:
	return at.distance_to(stage.level.markers(LevelMarker.Kind.CELL)[0].global_position) < 1.0
