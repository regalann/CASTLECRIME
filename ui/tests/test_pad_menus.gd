extends TestCase
## Menüler oyun koluyla, asıl oyunda: ana menüden üsse girilir, molaya çıkılıp dönülür. Menüyü kapatan tuş oyuna geçmez.

const SAVE := "user://test_pad_menus.json"
const SECOND_PAD := 1

var main: GameMain
var _settings := UiSettings.path


func before_each() -> void:
	UiSettings.path = "user://test_pad_menus.cfg"
	Net.transport = EnetTransport.new(NetTestLink.free_port())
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


func _button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	event.device = SECOND_PAD
	Input.parse_input_event(event)


func _tap(button: JoyButton) -> void:
	_button(button, true)
	await process_frames(2)
	_button(button, false)
	await process_frames(2)


func _push_stick(x: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = x
	event.device = SECOND_PAD
	Input.parse_input_event(event)


func _until(condition: Callable) -> bool:
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()


func _body() -> PlayerBody:
	return main.world.players.local_body()


## Üs kurulup gövde yere basana kadar.
func _enter() -> void:
	await _tap(JOY_BUTTON_A)
	check("A ana menüden üsse sokar", await _until(func() -> bool:
		return main.world != null and not main.world.is_waiting() and _body() != null and _body().is_on_floor()))


func test_menus_are_walked_with_the_pad() -> void:
	var words := main.ui.main_menu.menu
	for push: float in [0.3, 0.6, 0.7, 0.9, 1.0, 0.95, 1.0]:
		_push_stick(push)
		await process_frames(1)
	equal("çubuğun bir itişi bir adım", words.selected(), &"MENU_SETTINGS")
	_push_stick(0.0)
	await process_frames(1)
	await _tap(JOY_BUTTON_A)
	check("A ayarları açar", main.ui.settings.visible)
	await _tap(JOY_BUTTON_B)
	check("B kapatır", not main.ui.settings.visible and words.has_focus())
	await _tap(JOY_BUTTON_DPAD_UP)
	check("yukarıda ad var", main.ui.main_menu.name_edit.has_focus())
	await _tap(JOY_BUTTON_A)
	check("A addan kelimelere iner", words.has_focus() and main.world == null)
	await _tap(JOY_BUTTON_DPAD_LEFT)
	await _enter()
	await _tap(JOY_BUTTON_START)
	check("Start molayı açar", main.ui.pause.visible)
	await _tap(JOY_BUTTON_B)
	await frames(3)
	check("B oyuna döndürür", not main.ui.pause.visible and not main.ui.menu_open)


func test_key_that_closes_the_menu_does_not_reach_the_game() -> void:
	await _enter()
	var rig := main.world.rig()
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B]:
		await _tap(JOY_BUTTON_START)
		_button(button, true)
		for i in 10:
			await frames(1)
			check("basılıyken zıplamaz, çömelmez", _body().velocity.y <= 0.0 and not _body().wants_jump and not _body().wants_crouch)
		check("menü kapandı", not main.ui.pause.visible)
		_button(button, false)
		await frames(3)
		check("bırakınca kontroller açılır", rig.controls_enabled and not _body().wants_jump and not _body().wants_crouch)
	await _tap(JOY_BUTTON_START)
	_button(JOY_BUTTON_A, true)
	_button(JOY_BUTTON_A, false)   # yavaş bilgisayarda ikisi aynı kareye gelir
	for i in 10:
		await frames(1)
		check("kısacık basış da zıplatmaz", _body().velocity.y <= 0.0 and not _body().wants_jump)
	check("kontroller açıldı", rig.controls_enabled)
	_button(JOY_BUTTON_A, true)
	await frames(2)
	check("sonraki A zıplatır", _body().wants_jump or _body().velocity.y > 0.0)
	_button(JOY_BUTTON_A, false)
	await frames(1)
