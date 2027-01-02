class_name UiRoot
extends CanvasLayer
## Oyunun bütün arayüzü. Oyun sahnesine bir tane konur; hangi ekranın görüneceğine kendisi karar verir.
## Bağlantı: ui/README.md

signal menu_open_changed(open: bool)
## Menüde Çık seçildi; oyunu kapatmak ana sahnenin işidir.
signal quit_requested

## Tasarım 1080 satıra göredir; pencereye oranla ölçeklenir.
const DESIGN_HEIGHT := 1080.0
## Bundan dar ekranda (4:3, 16:10) yanlar sığsın diye her şey biraz küçülür.
const DESIGN_WIDTH_MIN := 1900.0
## Gecenin başındaki varış ve gün sonu filmini oynatan düğümün grubu (visuals/finale/finale.gd). Film sürerken
## görünürdür. Yoksa gösterge ve sonuç ekranı hemen açılır.
const FINALE := &"finale"
## Ana menünün arkasındaki gecenin grubu (visuals/). Menü açılınca raise(), kapanınca lower() duyar; sahnesi hazır
## olunca görünür.
const MENU_VIEW := &"menu_view"
const NIGHT_PATIENCE := 20   # kare; gece bu kadar gecikirse menü onu beklemeden açılır
## Soygun biterken basılan son tuşlar filmi geçmesin.
const SKIP_AFTER := 0.7   # sn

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

## Bu bilgisayardaki ilerleme; oyun sahnesi verir. Verilmezse menü "Devam et" ve "Yeni oyun" demez.
var save: SaveStore:
	set(value):
		save = value
		main_menu.save = value

## Üs sahnesi kurulu mu (CastleLoader.hideout_scene); oyun sahnesi verir. Kuruluysa lobi ekranı açılmaz,
## ekip soygunlar arasında üste gezer.
var hideout := false:
	set(value):
		hideout = value
		if is_node_ready():
			_find_table()
			_show_screen()

## Menü açıkken oyuncu kontrolleri kapanmalıdır. Menüyü kapatan tuş bırakılana kadar açık sayılır.
var menu_open := true

var book := CrewBook.new()
var hideout_book := HideoutBook.new()
var hud := Hud.new()
var castle_card := CastleCard.new()
var toast := Toast.new()
var main_menu := MainMenu.new()
var lobby := LobbyScreen.new()
var results := ResultScreen.new()
var pause := PauseScreen.new()
var travel := TravelScreen.new()
var settings := SettingsScreen.new()
var keys := KeysScreen.new()

var _stage := Control.new()
var _phase := EventBus.Phase.LOBBY
var _day := 1
var _paused := false
var _menu_wanted := true
## Menüyü kapatan tuşun basılı görüldüğü son fizik adımı.
var _key_step := -2
## Gün bitti, sonuç ekranı filmin bitmesini bekliyor.
var _in_film := false
var _film_time := 0.0
## Soygun başladı, ekranda şatoya varış filmi var. Kontroller açıktır.
var _arriving := false


func _ready() -> void:
	Controls.ensure_actions()
	MenuKeys.add_pad()
	UiSettings.read()
	UiSettings.apply()
	_apply_window()
	get_viewport().msaa_2d = Viewport.MSAA_4X
	if session == null:
		session = NetSession.new()
		add_child(session)
	add_child(book)
	add_child(hideout_book)
	add_child(_stage)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for screen: Control in [main_menu, lobby, results, pause, hud, castle_card, travel, toast, settings, keys]:
		_stage.add_child(screen)
	toast.anchor_right = 1.0
	toast.offset_top = 230.0
	toast.offset_bottom = 400.0

	hud.setup(session, book, hideout_book)
	hud.own_toast.connect(toast.show_toast)
	main_menu.setup(session)
	lobby.setup(session, book)
	results.setup(session, book, hideout_book)
	pause.setup(session, book)
	travel.setup(book)

	session.started.connect(_on_session_started)
	session.ended.connect(_on_session_ended)
	session.roster_changed.connect(_sync_roster)
	EventBus.phase_changed.connect(_on_phase_changed)
	main_menu.settings_requested.connect(settings.open)
	main_menu.quit_requested.connect(quit_requested.emit)
	lobby.settings_requested.connect(settings.open)
	pause.settings_requested.connect(settings.open)
	pause.resumed.connect(set_paused.bind(false))
	settings.closed.connect(_on_settings_closed)
	settings.keys_requested.connect(keys.open)
	keys.closed.connect(settings.grab_focus)
	get_viewport().size_changed.connect(_fit)
	# Şatonun havası bu düğümden sonra kurulmuş olabilir
	UiSettings.apply_quality.call_deferred(get_tree())
	EventBus.castle_ready.connect(func(_day: int) -> void:
		UiSettings.apply_quality(get_tree())
		_find_table())
	EventBus.night_star_chosen.connect(_on_night_star_chosen)
	hud.cards.seated_changed.connect(_show_screen)

	settings.visibility_changed.connect(_watch_menu_view)
	_fit()
	_sync_roster()
	_show_screen()
	# Gecenin düğümü bu düğümden sonra kurulmuş olabilir
	_wake_menu.call_deferred()
	main_menu.visibility_changed.connect(_call_menu_view, CONNECT_DEFERRED)


## Pencere kipi değişince açılış resmi silinir. Menünün uzun süren ilk karesi çizilmeden değiştirilirse
## oyuncu saniyelerce boş ekrana bakar.
func _apply_window() -> void:
	await RenderingServer.frame_post_draw
	UiSettings.apply_window()


## Kâğıt masası oyun sahnesinin içindedir ve oda açık kaldıkça durur.
func _find_table() -> void:
	if hideout and not is_instance_valid(hud.cards.table):
		hud.cards.table = get_tree().root.find_children("*", "CardTable", true, false).pop_front()


func set_paused(on: bool) -> void:
	_paused = on and _in_game()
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


## Üste gezerken: kontroller açık, soygun göstergeleri yok.
func _in_hideout() -> bool:
	return session.is_active() and hideout and _phase == EventBus.Phase.LOBBY


func _in_game() -> bool:
	return _in_heist() or _in_hideout()


func _travelling() -> bool:
	return session.is_active() and _phase == EventBus.Phase.TRAVEL


func _finale() -> CanvasLayer:
	return get_tree().get_first_node_in_group(FINALE) as CanvasLayer


func _process(delta: float) -> void:
	if menu_open and not _menu_wanted:
		_tell_menu()
	if not _in_film:
		return
	_film_time += delta
	var finale := _finale()
	if finale == null or finale.call(&"seconds_left") <= 0.0:
		_in_film = false
		_show_screen()
		_play_results()


## Yol sahnesi ve varış filmi açılınca, bitince. Film düğümü odayla birlikte kurulur, o yüzden evre değişirken aranır.
func _watch_finale() -> void:
	var finale := _finale()
	if finale and not finale.visibility_changed.is_connected(_show_screen):
		finale.visibility_changed.connect(_show_screen)


## Oyun açılırken gece hazır olana kadar açılış resmi durur gibi görünür.
func _wake_menu() -> void:
	_call_menu_view()
	if not main_menu.visible or get_tree().get_first_node_in_group(MENU_VIEW) == null:
		return
	main_menu.asleep = true
	for i in NIGHT_PATIENCE:
		await get_tree().process_frame
		if main_menu.over_scene or not main_menu.visible:
			break
	main_menu.asleep = false


func _call_menu_view() -> void:
	_watch_menu_view()
	get_tree().call_group(MENU_VIEW, &"raise" if main_menu.visible else &"lower")


## Duvarın yerine geçen gece. Ayarlar onun üstüne perdeyle açılır, o sırada menünün kelimeleri araya karışmaz.
func _watch_menu_view() -> void:
	var view := get_tree().get_first_node_in_group(MENU_VIEW) as CanvasLayer
	if view and not view.visibility_changed.is_connected(_watch_menu_view):
		view.visibility_changed.connect(_watch_menu_view)
	var over := view != null and view.visible
	main_menu.over_scene = over
	settings.over_scene = over
	keys.over_scene = over
	main_menu.modulate.a = 0.0 if over and settings.visible else 1.0


func _show_arrival() -> void:
	var finale := _finale()
	var arriving := _in_heist() and finale != null and finale.visible
	if arriving and not _arriving:
		castle_card.play(_day)
	elif not arriving:
		castle_card.stop()
	_arriving = arriving


func _show_screen() -> void:
	_show_arrival()
	var wanted: Control = main_menu
	if session.is_active():
		match _phase:
			EventBus.Phase.LOBBY:
				wanted = lobby if not hideout else pause if _paused else null
			EventBus.Phase.HEIST:
				wanted = pause if _paused else null
			EventBus.Phase.TRAVEL:
				wanted = null
			_:
				wanted = null if _in_film else results
	pause.in_hideout = _in_hideout()
	hud.visible = _in_game() and not _arriving
	hud.in_hideout = _in_hideout()
	hud.set_paused(_paused)
	if _travelling():
		var road := _finale()
		travel.over_scene = road != null and road.visible
		travel.play(_day)
	else:
		travel.stop()
	# Lobide "şato daha hazır değil" gibi uyarılar da çıkar.
	toast.visible = _in_game() and not _paused and not _arriving or wanted == lobby
	# Film sırasında gelen uyarı kaybolmaz, film bitince çıkar.
	toast.set_process(not _arriving)
	for screen: MenuScreen in [main_menu, lobby, results, pause]:
		if screen == wanted:
			screen.open()
		else:
			screen.close()
	# Ayarlar açıkken soygun başlarsa oyuncu kapatana kadar menüdedir.
	_set_menu_open(not _in_game() or _paused or settings.visible)


func _play_results() -> void:
	if results.visible:
		var finale := _finale()
		results.show_result(_phase, _day, finale != null and finale.visible)


func _set_menu_open(open: bool) -> void:
	if captures_mouse and DisplayServer.get_name() != "headless":
		if (_in_film or _travelling()) and not settings.visible:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open or hud.at_table() else Input.MOUSE_MODE_CAPTURED
	_menu_wanted = open
	_tell_menu()


## "Devam"ı seçen boşluk ya da tık oyunda zıplatmasın, eldekini attırmasın.
func _tell_menu() -> void:
	var step := Engine.get_physics_frames()
	if MenuKeys.are_held():
		_key_step = step
	# Basış ile bırakış aynı kareye gelebilir; oyun basışı sonraki fizik adımında da yeni sayar
	if menu_open != _menu_wanted and (_menu_wanted or step > _key_step + 1):
		menu_open = _menu_wanted
		menu_open_changed.emit(menu_open)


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
	_in_film = false
	hideout_book.reset()
	hud.hideout.shows_way_out = true
	hud.cards.table = null
	_sync_roster()
	main_menu.show_message(&"" if session.is_own_choice(reason) else reason)
	_show_screen()


func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_phase = phase
	_day = day
	_paused = false
	# Film bu haberi arayüzden sonra alabilir; süresine _process bakar.
	_in_film = _finale() != null and phase in [EventBus.Phase.RESULTS, EventBus.Phase.GAME_OVER, EventBus.Phase.VICTORY]
	_film_time = 0.0
	toast.clear()
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		toast.star = &""
	_announce_star()
	_watch_finale()
	_show_screen()
	_play_results()


func _on_night_star_chosen(tag: StringName) -> void:
	toast.star = tag
	_announce_star()


## Soygun başlayınca, varış filmi bitince okunur. Soygunun ortasında katılanın şatosu evreden sonra kurulur; o da görsün.
func _announce_star() -> void:
	if _phase == EventBus.Phase.HEIST and toast.star:
		toast.show_toast(&"TOAST_NIGHT_STAR")


func _on_settings_closed() -> void:
	_fit()
	_set_menu_open(not _in_game() or _paused)
	for screen: MenuScreen in [main_menu, lobby, results, pause]:
		if screen.visible:
			screen.menu.grab_focus()


## Tuş ya da tık. Konuşma tuşu sayılmaz: arkadaşlar filmin üstüne konuşur.
func _skips_film(event: InputEvent) -> bool:
	if not _in_film or _film_time < SKIP_AFTER or settings.visible or keys.visible:
		return false
	if not event.is_pressed() or event.is_echo() or event.is_action(Controls.PUSH_TO_TALK):
		return false
	return event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton


func _unhandled_input(event: InputEvent) -> void:
	if _skips_film(event):
		_finale().call(&"skip")
		get_viewport().set_input_as_handled()
		return
	# Varış filminde Esc yalnızca filmi geçer.
	var back := _paused and MenuKeys.pressed(event, &"ui_cancel")
	if (back or event.is_action_pressed(Controls.PAUSE)) and _in_game() and not _arriving and not settings.visible:
		set_paused(not _paused)
		get_viewport().set_input_as_handled()
