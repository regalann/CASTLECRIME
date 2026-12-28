class_name UiRoot
extends CanvasLayer
## Oyunun bütün arayüzü. Oyun sahnesine bir tane konur; hangi ekranın görüneceğine kendisi karar verir.
## Bağlantı: ui/README.md

signal menu_open_changed(open: bool)

## Tasarım 1080 satıra göredir; pencereye oranla ölçeklenir.
const DESIGN_HEIGHT := 1080.0
## Bundan dar ekranda (4:3, 16:10) yanlar sığsın diye her şey biraz küçülür.
const DESIGN_WIDTH_MIN := 1900.0

## Boş bırakılırsa gerçek ağa bağlanır. Deneme sahnesi buraya sahtesini koyar.
@export var session: UiSession
## Kapalıysa fareye dokunmaz (deneme sahnesi ve testler).
@export var captures_mouse := true

## Mikrofon ayarları için; oyun sahnesi verir.
var voice: VoiceChat:
	set(value):
		voice = value
		settings.voice = value
		_apply_voice()

## Menü açıkken oyuncu kontrolleri kapanmalıdır.
var menu_open := true

var book := CrewBook.new()
var hud := Hud.new()
var toast := Toast.new()
var main_menu := MainMenu.new()
var lobby := LobbyScreen.new()
var results := ResultScreen.new()
var pause := PauseScreen.new()
var settings := SettingsScreen.new()
var keys := KeysScreen.new()

var _stage := Control.new()
var _phase := EventBus.Phase.LOBBY
var _day := 1
var _paused := false


func _ready() -> void:
	Controls.ensure_actions()
	UiSettings.read()
	UiSettings.apply()
	UiSettings.apply_window()
	get_viewport().msaa_2d = Viewport.MSAA_4X
	if session == null:
		session = NetSession.new()
		add_child(session)
	add_child(book)
	add_child(_stage)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for screen: Control in [main_menu, lobby, results, pause, hud, toast, settings, keys]:
		_stage.add_child(screen)
	toast.anchor_right = 1.0
	toast.offset_top = 230.0
	toast.offset_bottom = 400.0

	hud.setup(book)
	main_menu.setup(session)
	lobby.setup(session, book)
	results.setup(session, book)
	pause.setup(session)

	session.started.connect(_on_session_started)
	session.ended.connect(_on_session_ended)
	session.roster_changed.connect(_sync_roster)
	EventBus.phase_changed.connect(_on_phase_changed)
	main_menu.settings_requested.connect(settings.open)
	main_menu.quit_requested.connect(func() -> void: get_tree().quit())
	lobby.settings_requested.connect(settings.open)
	pause.settings_requested.connect(settings.open)
	pause.resumed.connect(set_paused.bind(false))
	settings.closed.connect(_on_settings_closed)
	settings.keys_requested.connect(keys.open)
	keys.closed.connect(settings.grab_focus)
	get_viewport().size_changed.connect(_fit)
	# Şatonun havası bu düğümden sonra kurulmuş olabilir
	UiSettings.apply_quality.call_deferred(get_tree())
	EventBus.castle_ready.connect(func(_day: int) -> void: UiSettings.apply_quality(get_tree()))

	_fit()
	_sync_roster()
	_show_screen()


func set_paused(on: bool) -> void:
	_paused = on and _in_heist()
	_show_screen()


## Pencerenin tasarım birimiyle ölçüsü.
static func stage_size(view: Vector2) -> Vector2:
	return view / minf(view.y / DESIGN_HEIGHT, view.x / DESIGN_WIDTH_MIN)


func _fit() -> void:
	var view := get_viewport().get_visible_rect().size
	_stage.size = stage_size(view)
	_stage.scale = Vector2.ONE * (view.x / _stage.size.x)
	# Gösterge boyu ayarı yalnızca oyun içi ekranı etkiler.
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.scale = Vector2.ONE * UiSettings.hud_scale
	hud.size = _stage.size / UiSettings.hud_scale


func _in_heist() -> bool:
	return session.is_active() and _phase == EventBus.Phase.HEIST


func _show_screen() -> void:
	var wanted: Control = main_menu
	if session.is_active():
		match _phase:
			EventBus.Phase.LOBBY:
				wanted = lobby
			EventBus.Phase.HEIST:
				wanted = pause if _paused else null
			_:
				wanted = results
	hud.visible = _in_heist()
	hud.set_paused(_paused)
	# Lobide "şato daha hazır değil" gibi uyarılar da çıkar.
	toast.visible = session.is_active() and (wanted == null or wanted == lobby)
	for screen: MenuScreen in [main_menu, lobby, results, pause]:
		if screen == wanted:
			screen.open()
		else:
			screen.close()
	# Ayarlar açıkken soygun başlarsa oyuncu kapatana kadar menüdedir.
	_set_menu_open(wanted != null or settings.visible)


func _set_menu_open(open: bool) -> void:
	if captures_mouse and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if menu_open != open:
		menu_open = open
		menu_open_changed.emit(open)


func _sync_roster() -> void:
	book.set_roster(session.roster(), session.local_id())


## Oyun sahnesi odaya girince mikrofonu açar; oyuncunun seçimi ondan sonra, aynı karede uygulanır.
func _apply_voice() -> void:
	settings.in_room = session != null and session.is_active()
	UiSettings.apply_voice(voice, settings.in_room)


func _on_session_started() -> void:
	_apply_voice.call_deferred()
	main_menu.show_message(&"")
	_sync_roster()
	_show_screen()


func _on_session_ended(reason: StringName) -> void:
	_apply_voice.call_deferred()
	_phase = EventBus.Phase.LOBBY
	_paused = false
	_sync_roster()
	main_menu.show_message(&"" if session.is_own_choice(reason) else reason)
	_show_screen()


func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_phase = phase
	_day = day
	_paused = false
	_show_screen()
	if results.visible:
		results.show_result(phase, day)


func _on_settings_closed() -> void:
	_fit()
	_set_menu_open(not _in_heist() or _paused)
	for screen: MenuScreen in [main_menu, lobby, results, pause]:
		if screen.visible:
			screen.menu.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.PAUSE) and _in_heist() and not settings.visible:
		set_paused(not _paused)
		get_viewport().set_input_as_handled()
