extends TestCase
## "Devam et" ve "Yeni oyun" asıl oyunda: menüde tuşla seçilir, üs o kayıtla açılır.

const SAVE := "user://test_new_game.json"

var main: GameMain
var _settings := UiSettings.path


func before_each() -> void:
	UiSettings.path = "user://test_new_game.cfg"
	Net.transport = EnetTransport.new(NetTestLink.free_port())
	SaveStore.new(SAVE).write({ "day": 4, "run_total": 900, "best_day": 4, "hideout": { "money": 500, "upgrades": { "felt_soles": 1 } } })
	main = MainBot.open_main(get_tree())
	main.save_path = SAVE
	await process_frames(UiRoot.NIGHT_PATIENCE + 2)


func after_each() -> void:
	Net.leave()
	main.queue_free()
	Net.transport = EnetTransport.new()
	SaveStore.new(SAVE).erase()
	DirAccess.remove_absolute(UiSettings.path)
	UiSettings.path = _settings
	await frames(1)


func _press(code: Key) -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		await process_frames(1)


## Oyunun gerçekten başladığı ilerleme.
func _started_from() -> RunState:
	check("üs açıldı", main.world != null)
	await frames(3)
	return (main.world.get_node(^"Director") as GameDirector).state


func test_enter_continues_where_the_crew_left_off() -> void:
	# Dördüncü şatonun kapısı, üste olmayan bir eşya ister
	var promised := main.ui.main_menu._saved.day
	await _press(KEY_ENTER)
	var state := await _started_from()
	equal("menüde yazan şato", state.day, promised)
	check("açılan şatolar, kasa ve geliştirme yerinde", state.best_day == 4 and state.hideout.money == 500 and state.hideout.level(&"felt_soles") == 1)


func test_new_game_starts_from_the_first_castle() -> void:
	var menu := main.ui.main_menu
	await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	check("aceleyle basılan kaydı silmez", main.world == null and FileAccess.file_exists(SAVE))
	menu._words_changed -= MainMenu.DEAF
	await _press(KEY_ENTER)
	var state := await _started_from()
	check("her şey baştan", state.day == 1 and state.best_day == 1 and state.hideout.money == 0 and state.hideout.level(&"felt_soles") == 0)
	check("eski kayıt silindi", not FileAccess.file_exists(SAVE))
	Net.leave()
	await process_frames(2)
	equal("oynanmadan çıkılınca devam edilecek bir şey yok", menu.menu.selected(), &"MENU_HOST")
