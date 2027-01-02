extends TestCase
## UiRoot sahte ağla: hangi evrede hangi ekran, fare, uyarılar ve göstergeler.

const FRIEND := 2

var ui: UiRoot
var session: FakeSession
var open_changes: Array[bool] = []
var _path := UiSettings.path


func before_each() -> void:
	UiSettings.path = "user://ui_flow_test.cfg"
	open_changes.clear()
	session = FakeSession.new()
	add_child(session)
	ui = UiRoot.new()
	ui.session = session
	ui.captures_mouse = false
	ui.menu_open_changed.connect(func(open: bool) -> void: open_changes.append(open))
	add_child(ui)
	await frames(1)


func after_each() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	ui.free()
	session.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiSettings.path))
	SaveStore.new(SAVE).erase()
	UiSettings.path = _path
	UiSettings.keys = {}
	KeyBinds.apply({})


func _heist() -> void:
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)


func _shown() -> Array[Control]:
	var out: Array[Control] = []
	for screen: Control in [ui.main_menu, ui.lobby, ui.results, ui.pause, ui.hud, ui.settings, ui.keys]:
		if screen.visible:
			out.append(screen)
	return out


func test_each_phase_has_its_screen() -> void:
	equal("açılış", _shown(), [ui.main_menu] as Array[Control])
	session.host("Mert")
	equal("lobi", _shown(), [ui.lobby] as Array[Control])
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	equal("soygun", _shown(), [ui.hud] as Array[Control])
	check("soygunda menü kapalı", not ui.menu_open)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	equal("sonuç", _shown(), [ui.results] as Array[Control])
	EventBus.phase_changed.emit(EventBus.Phase.VICTORY, 10)
	equal("zafer", _shown(), [ui.results] as Array[Control])
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	equal("yeni gün", _shown(), [ui.lobby] as Array[Control])
	equal("menü değişimleri", open_changes, [false, true] as Array[bool])


## Gün sonu filmini oynatan düğümün (visuals/finale/finale.gd) arayüzün gördüğü yanı.
class FakeFinale extends CanvasLayer:
	var left := 6.0

	func seconds_left() -> float:
		return left

	func skip() -> void:
		left = 0.0


func _finale() -> FakeFinale:
	var finale := FakeFinale.new()
	finale.add_to_group(UiRoot.FINALE)
	ui.add_child(finale)
	return finale


func test_results_wait_for_the_last_scene() -> void:
	var finale := _finale()
	_heist()
	EventBus.loot_total_changed.emit(1200, 1000)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	equal("film sürerken arayüz boş", _shown(), [] as Array[Control])
	check("uyarılar da gizli", not ui.toast.visible)
	check("oyuncu yürüyemez", ui.menu_open)
	await frames(2)
	check("film bitmeden açılmaz", not ui.results.visible)
	finale.left = 0.0
	await frames(2)
	equal("film bitince sonuç", _shown(), [ui.results] as Array[Control])
	check("sahne arkada görünür", ui.results.backdrop.see_through)
	check("ekip iki kez çizilmez", not ui.results.row.visible)
	check("para baştan sayılır", ui.results.loot._shown < 1200.0)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	equal("yeni gün", _shown(), [ui.lobby] as Array[Control])
	finale.hide()
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 2)
	await frames(2)
	check("sahne yoksa duvar kapalı", ui.results.visible and not ui.results.backdrop.see_through)
	check("ekip rafta", ui.results.row.visible)


func test_any_key_skips_the_last_scene() -> void:
	var finale := _finale()
	_heist()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var talk: InputEvent = InputMap.action_get_events(Controls.PUSH_TO_TALK)[0].duplicate()
	talk.set(&"pressed", true)
	for event: InputEvent in [_press(KEY_SPACE), click]:
		finale.left = 6.0
		EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
		await frames(1)
		get_viewport().push_input(event)
		equal("soygunun son tuşu geçmez", finale.left, 6.0)
		ui._film_time = UiRoot.SKIP_AFTER
		get_viewport().push_input(talk)
		equal("konuşma tuşu geçmez", finale.left, 6.0)
		get_viewport().push_input(event)
		equal("tuş filmi geçer", finale.left, 0.0)
		await frames(2)
		check("sonuç açılır", ui.results.visible)


func test_arrival_scene_hides_the_hud() -> void:
	var finale := _finale()
	finale.hide()
	# Film düğümü evreyi arayüzden önce de duyabilir, sonra da.
	for finale_first: bool in [true, false]:
		session.host("Mert")
		EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
		if finale_first:
			finale.show()
		EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
		finale.show()
		equal("varışta gösterge yok", _shown(), [] as Array[Control])
		check("şatonun adı yazar", ui.castle_card.visible)
		equal("saat kulesi", ui.castle_card._castle(), StretchType.upper(tr(&"CASTLE_CLOCK_TOWER")))
		check("oyuncu yürüyebilir", not ui.menu_open)
		get_viewport().push_input(_action(Controls.PAUSE))
		check("Esc duraklatmaz", not ui.pause.visible)
		finale.hide()
		equal("bitince gösterge gelir", _shown(), [ui.hud] as Array[Control])
		check("ad gider", not ui.castle_card.visible)
	get_viewport().push_input(_action(Controls.PAUSE))
	check("sonra Esc duraklatır", ui.pause.visible)


## Yolun sahnesi açıksa arayüz yalnızca nereye gidildiğini yazar. Sahne haberi arayüzden önce de duyabilir, sonra da.
func test_travel_text_sits_on_the_road_scene() -> void:
	var finale := _finale()
	for finale_first: bool in [true, false]:
		finale.hide()
		session.host("Mert")
		ui.hideout = true
		EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
		if finale_first:
			finale.show()
		EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 3)
		finale.show()
		equal("yolda başka ekran yok", _shown(), [] as Array[Control])
		check("yazılar açık", ui.travel.visible and ui.travel.over_scene)
		check("ekip ve kamyonet iki kez çizilmez", not ui.travel.crew.visible and not ui.travel._van.visible)
		await frames(2)
		check("tuş yolu geçmez", not ui._in_film and finale.left > 0.0)
		if finale_first:
			finale.hide()
		EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
		finale.hide()
		check("şatoda yazı gider", not ui.travel.visible and not ui.castle_card.visible)
		equal("göstergeler gelir", _shown(), [ui.hud] as Array[Control])
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 3)
	check("sahne yoksa yol çizilir", not ui.travel.over_scene and ui.travel.crew.visible and ui.travel._van.visible)


## Gece ilk kez hazırlanırken menü açılış resmi gibi durur; gece gelince ya da çok gecikince kelimeler çıkar.
func test_menu_looks_like_the_splash_until_the_night_is_ready() -> void:
	var menu := ui.main_menu
	ui._wake_menu()
	check("gece yoksa beklenmez", not menu.asleep and menu.menu.visible)
	var night := FakeNight.new()
	night.add_to_group(UiRoot.MENU_VIEW)
	night.hide()
	ui.add_child(night)
	for comes: bool in [true, false]:
		night.hide()
		ui._wake_menu()
		check("kelimeler yok", menu.asleep and not menu.menu.visible and not menu.name_edit.visible and not menu.language.visible)
		check("ad ve duvar durur", menu.title.visible and menu.backdrop.wall == 1.0)
		await process_frames(3)
		if comes:
			night.show()
			await process_frames(2)
		else:
			check("sabırla bekler", menu.asleep)
			await process_frames(UiRoot.NIGHT_PATIENCE)
		check("menü uyandı", not menu.asleep and menu.menu.visible and menu.name_edit.visible and menu.language.visible)
		check("seçim klavyede", menu.menu.has_focus())


## Bağlanamama nedenleri iki dilde de ekip ile şatonun arasına sığar.
func test_menu_messages_fit_between_the_crew_and_the_castle() -> void:
	var menu := ui.main_menu
	var before := UiSettings.language
	for code in UiSettings.LANGUAGES:
		TranslationServer.set_locale(code)
		for key: StringName in [&"MENU_STEAM_CLOSED", &"MENU_CONNECTING", &"MENU_HOST_FAILED", &"net_version_mismatch", &"net_kicked",
				&"net_full", &"net_connect_failed", &"net_host_lost"]:
			menu.show_message(key)
			check("%s çevrilmiş (%s)" % [key, code], tr(key) != String(key))
			for line in menu.message_lines():
				check("%s sığar (%s): %s" % [key, code, line], StretchType.width(line, MainMenu.MESSAGE, menu._note) <= MainMenu.MESSAGE_WIDE)
	menu.show_message(&"")
	equal("neden yoksa yazı yok", menu.message_lines(), PackedStringArray([""]))
	UiSettings.language = before
	UiSettings.apply_language()


## Menünün arkasındaki gecenin arayüzün gördüğü yanı.
class FakeNight extends CanvasLayer:
	var heard: Array[StringName] = []

	func raise() -> void:
		heard.append(&"raise")

	func lower() -> void:
		heard.append(&"lower")
		hide()


## Menünün gecesi hazır olunca duvar silinir, raf iplere asılır. Gece yoksa ya da kapanınca duvar kalır.
func test_menu_wall_gives_way_to_the_night() -> void:
	var menu := ui.main_menu
	equal("gece yoksa duvar", menu.backdrop.wall, 1.0)
	var night := FakeNight.new()
	night.add_to_group(UiRoot.MENU_VIEW)
	night.hide()
	ui.add_child(night)
	ui._call_menu_view()
	equal("menü ekranda", night.heard, [&"raise"] as Array[StringName])
	equal("hazır olana kadar duvar", menu.backdrop.wall, 1.0)
	night.show()
	await get_tree().create_timer(MainMenu.WALL_FADE + 0.2).timeout
	equal("duvar silindi", menu.backdrop.wall, 0.0)
	menu.settings_requested.emit()
	check("ayarlar perdeyle açılır", ui.settings.visible and ui.settings._backdrop.see_through)
	equal("menünün kelimeleri araya karışmaz", menu.modulate.a, 0.0)
	ui.settings.close()
	equal("kelimeler döner", menu.modulate.a, 1.0)
	check("menüde kalındı", menu.menu.has_focus())
	equal("ayarlar geceyi kapatmaz", night.heard, [&"raise"] as Array[StringName])
	session.host("Mert")
	await get_tree().process_frame
	equal("oda açılınca gece biter", night.heard, [&"raise", &"lower"] as Array[StringName])
	equal("gece kapanınca duvar", menu.backdrop.wall, 1.0)
	check("odadaki ayarların duvarı", not ui.settings._backdrop.see_through)
	session.leave()
	await get_tree().process_frame
	equal("menüye dönünce yeniden", night.heard, [&"raise", &"lower", &"raise"] as Array[StringName])


func test_toasts_stay_off_the_arrival_scene() -> void:
	var finale := _finale()
	session.host("Mert")
	EventBus.toast_requested.emit(&"TOAST_STILL_LOADING")
	await get_tree().process_frame
	await get_tree().process_frame
	equal("lobide uyarı", ui.toast.current(), &"TOAST_STILL_LOADING")
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	equal("eskiyen uyarı silinir", ui.toast.current(), &"")
	EventBus.toast_requested.emit(&"TOAST_OWNER_AWAKE")
	await get_tree().process_frame
	await get_tree().process_frame
	check("filmin üstüne yazılmaz", not ui.toast.visible)
	finale.hide()
	await get_tree().process_frame
	await get_tree().process_frame
	check("film bitince görünür", ui.toast.visible)
	equal("filmde gelen uyarı bekler", ui.toast.current(), &"TOAST_OWNER_AWAKE")


## Gözde varış filmi bitince okunur; soygunun ortasında katılan da, şatosu evreden sonra kurulsa da görür.
func test_star_of_the_night_is_announced() -> void:
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	EventBus.night_star_chosen.emit(&"crown")
	await process_frames(2)
	equal("yolda yazmaz", ui.toast.current(), &"")
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await process_frames(2)
	equal("soygunda yazar", ui.toast.current(), &"TOAST_NIGHT_STAR")
	check("adıyla: %s" % ui.toast._text(), ui.toast._text().contains(StretchType.upper(tr(&"ITEM_CROWN"))))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	EventBus.night_star_chosen.emit(&"")
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await process_frames(2)
	equal("gözde yoksa yazmaz", ui.toast.current(), &"")
	EventBus.night_star_chosen.emit(&"scepter")
	await process_frames(2)
	equal("sonradan katılan da görür", ui.toast.current(), &"TOAST_NIGHT_STAR")


func test_castle_name_leaves_before_the_scene_changes() -> void:
	ui.castle_card.play(1)
	ui.castle_card._process(CastleCard.RISES)
	for i in 40:
		ui.castle_card._process(1.0 / 60.0)
	check("harfler ayakta", ui.castle_card._name.value[0] > 85.0)
	for i in 80:
		ui.castle_card._process(1.0 / 60.0)
	check("yazı gitti", not ui.castle_card.visible)


func test_leaving_during_the_last_scene_opens_the_menu() -> void:
	_finale()
	_heist()
	EventBus.phase_changed.emit(EventBus.Phase.VICTORY, 10)
	session.leave()
	await frames(2)
	equal("ana menü", _shown(), [ui.main_menu] as Array[Control])


## Kaybedince de onuncu şatodan sonra da üsse dönülür; düğme her şey silinecekmiş gibi konuşmaz.
func test_every_result_leads_back_to_the_hideout() -> void:
	_heist()
	for phase: EventBus.Phase in [EventBus.Phase.RESULTS, EventBus.Phase.GAME_OVER, EventBus.Phase.VICTORY]:
		EventBus.phase_changed.emit(phase, 10)
		equal("%s: düğmeler" % EventBus.Phase.find_key(phase), ui.results.menu._keys, [&"MENU_HIDEOUT", &"MENU_LEAVE"] as Array[StringName])


## Zıplarken ya da filmi geçerken üst üste basılan tuş, konuğu odadan çıkarmasın.
func test_results_menu_ignores_the_first_moment() -> void:
	_heist()
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	ui.results.menu.chosen.emit(&"MENU_LEAVE")
	check("hemen basılan sayılmaz", session.is_active())
	ui.results._open_for = ResultScreen.DEAF
	ui.results.menu.chosen.emit(&"MENU_LEAVE")
	check("sonra ayrılır", not session.is_active())


func test_pause_keeps_owner_visible_and_closes_with_phase() -> void:
	_heist()
	ui.set_paused(true)
	check("menü açık", ui.menu_open)
	check("duraklatma açık", ui.pause.visible)
	check("sahibin yüzü görünür", ui.hud.owner_face.is_visible_in_tree())
	check("cepler gizli", not ui.hud.pockets.is_visible_in_tree())
	ui.set_paused(false)
	check("cepler geri geldi", ui.hud.pockets.is_visible_in_tree())
	ui.set_paused(true)
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 1)
	equal("soygun bitince duraklatma kapanır", _shown(), [ui.results] as Array[Control])
	ui.set_paused(true)
	check("soygun dışında duraklatılamaz", not ui.pause.visible)


func test_lost_session_returns_to_menu_with_reason() -> void:
	_heist()
	session.leave()
	equal("ana menü", _shown(), [ui.main_menu] as Array[Control])
	check("menü açık", ui.menu_open)
	session.host("Mert")
	session._active = false
	session.ended.emit(&"net_host_lost")
	check("nedeni ekranda", ui.main_menu._message == &"net_host_lost")


func test_menu_shows_the_package_version() -> void:
	const SETTING := "application/config/version"
	var before: Variant = ProjectSettings.get_setting(SETTING, "")
	ProjectSettings.set_setting(SETTING, "")
	equal("kaynaktan çalışınca boş", MainMenu.version_text(), "")
	ProjectSettings.set_setting(SETTING, "2026.12.28-d5ade39")
	check("pakette görünür", MainMenu.version_text().contains("2026.12.28-d5ade39"))
	ProjectSettings.set_setting(SETTING, before)


## Tuş Input'tan geçer: Godot kutuyu yazmaya açıp açmayacağına o an basılı oka bakarak karar verir.
func _tap(code: Key, letter := "") -> void:
	var event := _press(code)
	event.unicode = letter.unicode_at(0) if letter != "" else 0
	Input.parse_input_event(event)
	await frames(1)
	var up: InputEventKey = event.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await frames(1)


func test_name_box_takes_letters_right_after_the_arrow() -> void:
	var edit := ui.main_menu.name_edit
	edit.text = ""
	await frames(2)
	await _tap(KEY_UP)
	await _tap(KEY_A, "a")
	equal("okla geçince yazılır", edit.text, "a")
	await _tap(KEY_DOWN)
	check("aşağı ok menüye döner", ui.main_menu.menu.has_focus())
	await _tap(KEY_UP)
	await _tap(KEY_UP)
	check("yukarı ok dile çıkar", ui.main_menu.language.has_focus())
	await _tap(KEY_DOWN)
	await _tap(KEY_B, "b")
	equal("dilden inince de yazılır", edit.text.length(), 2)
	await _tap(KEY_ESCAPE)
	check("Esc menüye döner", ui.main_menu.menu.has_focus())
	await _tap(KEY_UP)
	await _tap(KEY_ENTER)
	check("Enter menüye döner", ui.main_menu.menu.has_focus())
	check("oda kurulmaz", not session.is_active())


func test_settings_return_focus() -> void:
	ui.main_menu.settings_requested.emit()
	await frames(2)
	check("ayarlar odakta", ui.settings.has_focus())
	ui.settings.keys_requested.emit()
	await frames(2)
	check("tuşlar odakta", ui.keys.has_focus())
	ui.keys.close()
	check("ayarlara döner", ui.settings.has_focus())
	ui.settings.close()
	check("menüye döner", ui.main_menu.menu.has_focus())


func test_settings_change_and_survive() -> void:
	ui.settings.open()
	for row in ui.settings.rows():
		var before: Variant = row.read.call()
		if row.options.is_empty():
			row.write.call(0.3)
			near("%s düzeyi" % row.key, row.read.call(), 0.3, 0.01)
		elif row.options.size() > 1:
			row.write.call(1)
			equal("%s seçimi" % row.key, row.read.call(), 1)
		row.write.call(before)
	UiSettings.player_name = "Ayşe"
	UiSettings.write()
	UiSettings.player_name = ""
	UiSettings.read()
	equal("ad saklandı", UiSettings.player_name, "Ayşe")
	UiSettings.player_name = ""


## Dil ayarlara girmeden, ana menünün köşesinden değişir ve saklanır.
func test_language_changes_from_the_main_menu() -> void:
	var before := UiSettings.language
	var pick := ui.main_menu.language
	UiSettings.language = "tr"
	UiSettings.apply_language()
	equal("Türkçe seçili", pick.current(), 0)
	equal("menü Türkçe", ui.main_menu.menu._word(0), "TEK BAŞINA")
	pick.grab_focus()
	pick._gui_input(_action(&"ui_right"))
	equal("sağ ok İngilizceye geçer", TranslationServer.get_locale(), "en")
	equal("menü İngilizce", ui.main_menu.menu._word(0), "ALONE")
	UiSettings.language = ""
	UiSettings.read()
	equal("seçim saklandı", UiSettings.language, "en")
	pick._gui_input(_action(&"ui_accept"))
	equal("onay öteki dile geçer", UiSettings.language, "tr")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = pick.rects()[1].get_center()
	pick._gui_input(click)
	equal("tıklanan dil seçilir", UiSettings.language, "en")
	ui.settings.open()
	equal("ayarlardaki satır aynı dili gösterir", ui.settings.rows()[0].read.call(), 1)
	ui.settings.close()
	equal("addan yukarı çıkınca dile gelinir", ui.main_menu.name_edit.get_node(ui.main_menu.name_edit.focus_neighbor_top), pick)
	equal("dilden aşağı inince ada gelinir", pick.get_node(pick.focus_neighbor_bottom), ui.main_menu.name_edit)
	UiSettings.language = before
	UiSettings.apply_language()


## Köşedeki dil seçimi her pencerede başlığın üstünde ve ekranın içinde kalır.
func test_language_pick_fits_every_window() -> void:
	var pick := ui.main_menu.language
	var before := TranslationServer.get_locale()
	for code: String in UiSettings.LANGUAGES:
		TranslationServer.set_locale(code)
		for wide: float in [4.0 / 3.0, 1.6, 16.0 / 9.0, 21.0 / 9.0]:
			var stage := UiRoot.stage_size(Vector2(1080.0 * wide, 1080.0))
			ui.main_menu.size = stage
			var spots := pick.rects()
			var right := pick.position.x + spots[-1].end.x
			check("yazı kutusuna sığar (%s)" % code, spots[-1].end.x <= pick.size.x)
			check("ekranın içinde (%s, %.2f)" % [code, wide], pick.position.x >= 0.0 and right <= stage.x)
			check("başlığın üstünde (%s, %.2f)" % [code, wide], pick.position.y + pick.size.y <= ui.main_menu.title.position.y + 60.0)
			for watcher: Vector2 in Backdrop.WATCHERS:
				var eye := stage * watcher
				check("gözlerin üstüne binmez (%s, %.2f)" % [code, wide],
					not Rect2(pick.position, Vector2(spots[-1].end.x, pick.size.y)).grow(8.0).intersects(Rect2(eye - Vector2(26, 12), Vector2(52, 24))))
	check("en az 24 piksel", LanguagePick.LETTER >= 24.0)
	TranslationServer.set_locale(before)


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _press(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func test_last_row_stays_above_the_button() -> void:
	for screen: SettingsScreen in [ui.settings, ui.keys]:
		screen.open()
		await frames(1)
		var lowest: float = screen.rows().map(func(row: SettingsScreen.Row) -> float: return screen._origin(row).y).max()
		check("%s: son satır %.0f, düğme %.0f" % [screen.title_key, lowest, screen.size.y], lowest <= screen.size.y - SettingsScreen.BOTTOM + 0.5)
		screen.close()


func test_key_can_be_changed() -> void:
	ui.keys.open()
	var row := ui.keys.rows()[KeyBinds.actions().find(Controls.INTERACT)]
	row.write.call(0)
	equal("tuş bekliyor", ui.keys.waiting_for(), Controls.INTERACT)
	ui.keys._gui_input(_press(KEY_ESCAPE))
	equal("Esc vazgeçer", ui.keys.waiting_for(), &"")
	check("E duruyor", _press(KEY_E).is_action(Controls.INTERACT))
	row.write.call(0)
	ui.keys._gui_input(_press(KEY_G))
	check("G artık al", _press(KEY_G).is_action(Controls.INTERACT))
	check("E artık bırak", _press(KEY_E).is_action(Controls.DROP_ITEM))
	check("E al değil", not _press(KEY_E).is_action(Controls.INTERACT))
	# Oyun yeniden açılınca
	UiSettings.write()
	UiSettings.keys = {}
	KeyBinds.apply({})
	check("varsayılan geri geldi", _press(KEY_E).is_action(Controls.INTERACT))
	UiSettings.read()
	KeyBinds.apply(UiSettings.keys)
	check("kayıttan okundu", _press(KEY_G).is_action(Controls.INTERACT))


func test_toasts_wait_in_line_but_owner_goes_first() -> void:
	_heist()
	EventBus.toast_requested.emit(&"TOAST_QUOTA_REACHED")
	# Uyarı çizim karesinde ilerler; yavaş karede iki fizik adımı tek çizim karesine sığabilir
	await get_tree().process_frame
	await get_tree().process_frame
	equal("ilk uyarı", ui.toast.current(), &"TOAST_QUOTA_REACHED")
	EventBus.toast_requested.emit(&"TOAST_OWNER_ASLEEP")
	EventBus.toast_requested.emit(&"TOAST_OWNER_AWAKE")
	for i in 240:
		if ui.toast.current() == &"TOAST_OWNER_AWAKE":
			break
		await frames(1)
	equal("sahip uyandı öne geçer", ui.toast.current(), &"TOAST_OWNER_AWAKE")


## Gün arabanın şoför kapısından biter: menü bitirmez, hedef dolunca ekran kapıyı söyler.
func test_day_ends_at_the_van_not_in_the_menu() -> void:
	_heist()
	EventBus.loot_total_changed.emit(500, 200)
	ui.set_paused(true)
	equal("duraklatma menüsü", ui.pause.menu._keys, [&"MENU_RESUME", &"MENU_SETTINGS", &"MENU_LEAVE"] as Array[StringName])
	check("sonuç ekranı kapıyı göstermez", ui.hud.loot.shows_way_out and not ui.results.loot.shows_way_out)
	check("satır eldeki eşyanın adına binmez", ui.hud.loot.way_out_foot() > Pockets.name_top() + 10.0)


func test_loot_reaches_the_shelf() -> void:
	near("boş kese", LootReach.height_for(0, 200), LootReach.LOW)
	check("hedefe bir kala değmez", LootReach.height_for(199, 200) < LootReach.TOUCH)
	near("hedefte değer", LootReach.height_for(200, 200), LootReach.TOUCH)
	check("fazlası aşar", LootReach.height_for(260, 200) > LootReach.TOUCH)
	near("hedef yokken", LootReach.height_for(50, 0), LootReach.LOW)


func test_candle_burns_from_the_first_time() -> void:
	_heist()
	EventBus.heist_time_changed.emit(400)
	near("tam mum", ui.hud.candle.fraction(), 1.0)
	EventBus.heist_time_changed.emit(100)
	near("çeyrek mum", ui.hud.candle.fraction(), 0.25)
	equal("saat", CandleClock.clock_text(65), "1:05")


func test_noise_opens_the_owners_ears() -> void:
	_heist()
	EventBus.noise_meter_changed.emit(0.0)
	await frames(60)
	var quiet := ui.hud.owner_face.ear_length()
	EventBus.noise_meter_changed.emit(90.0)
	await frames(60)
	check("gürültüde kulak uzar", ui.hud.owner_face.ear_length() > quiet + 50.0)


## Uyandırılıp yeniden uyuyan sahibin uykusu hafiftir: tek gözü aralık kalır. Yeni gün derin uykuyla başlar.
func test_light_sleeper_keeps_one_eye_open() -> void:
	_heist()
	var face: OwnerFace = ui.hud.owner_face
	equal("derin uykuda gözü kapalı", face.peek(), 0.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	EventBus.owner_sleep_changed.emit(1)
	var once := face.peek()
	check("bir kez uyandıysa gözü aralık", once > 0.0)
	EventBus.owner_sleep_changed.emit(2)
	check("iki kez uyandıysa daha aralık", face.peek() > once)
	EventBus.noise_mask_changed.emit(true)
	equal("çan çalarken duymaz, gözü kapalı", face.peek(), 0.0)
	EventBus.noise_mask_changed.emit(false)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	equal("yeni gün derin uyur", face.peek(), 0.0)


## Kendiliğinden kalkıp gezinen uyanmış sayılmaz. Uykusu kaçanın gözleri aradıkça kapanmaz.
func test_strolling_and_sleepless_owner() -> void:
	_heist()
	var face: OwnerFace = ui.hud.owner_face
	equal("uyurken yazı yok", face.note(), "")
	EventBus.noise_meter_changed.emit(40.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	equal("gezinirken", face.note(), tr(&"OWNER_STROLL"))
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	equal("ararken", face.note(), "")
	face._process(Tuning.OWNER_SEARCH_TIME)
	check("aradıkça uykusu gelir", face.openness() < 0.6)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	equal("aramadan dönerken", face.note(), "")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	EventBus.owner_sleepless.emit()
	face._process(Tuning.OWNER_SEARCH_TIME)
	check("uykusu kaçınca gözü açık arar", face.openness() > 0.9)
	equal("altında yazar", face.note(), tr(&"OWNER_SLEEPLESS"))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	equal("yeni güne taşınmaz", face.note(), "")


## Sersemken yüz arıyormuş gibi bakmaz; süre bitince ya da kovalamaya başlayınca eski hâline döner.
func test_dazed_owner_counts_down() -> void:
	_heist()
	var face: OwnerFace = ui.hud.owner_face
	EventBus.owner_dazed.emit(10.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	near("arama durumu sersemliği bozmaz", face.daze_left(), 10.0, 0.2)
	face._process(4.0)
	near("duran ekranda da sayar", face.daze_left(), 6.0, 0.3)
	face._process(7.0)
	equal("ayıldı", face.daze_left(), 0.0)
	check("gözleri açıldı", face.openness() > 0.9)
	EventBus.owner_dazed.emit(2.4)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	equal("kovalıyorsa sersem değildir", face.daze_left(), 0.0)
	EventBus.owner_dazed.emit(10.0)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	equal("yeni güne taşınmaz", face.daze_left(), 0.0)


func test_keys_to_hold_are_told() -> void:
	_heist()
	EventBus.interact_target_changed.emit(&"ACTION_END_DAY", &"VAN_DOOR", 0, &"", 0.0)
	equal("günü bitirmek basılı tutulur", ui.hud.interact.note(), &"HUD_HOLD_KEY")
	EventBus.interact_target_changed.emit(&"ACTION_END_DAY", &"VAN_DOOR", 0, &"BLOCK_QUOTA_LEFT", 0.0)
	equal("engelliyken yazmaz", ui.hud.interact.note(), &"")
	EventBus.interact_target_changed.emit(&"ACTION_TAKE", &"ITEM_CROWN", 250, &"", 0.0)
	equal("tek basışta yazmaz", ui.hud.interact.note(), &"")


func test_missing_height_is_told_in_centimetres() -> void:
	_heist()
	EventBus.height_changed.emit(session.local_id(), 1.85)
	EventBus.interact_target_changed.emit(&"ACTION_TAKE", &"ITEM_CROWN", 250, &"BLOCK_TOO_HIGH", 2.25)
	equal("eksik", ui.hud.interact.missing_cm(), 40)
	EventBus.interact_target_changed.emit(&"ACTION_HIDE", &"HIDE_CHEST", 0, &"BLOCK_TOO_TALL", 1.30)
	equal("fazla", ui.hud.interact.missing_cm(), -55)
	EventBus.interact_target_changed.emit(&"ACTION_TAKE", &"ITEM_CROWN", 250, &"BLOCK_POCKETS_FULL", 0.0)
	equal("boyla ilgisiz", ui.hud.interact.missing_cm(), 0)
	EventBus.interact_target_changed.emit(&"ACTION_MEASURE", &"HEIGHT_GATE", 0, &"BLOCK_WRONG_HEIGHT", 2.00)
	equal("kapı uzamanı istiyor", ui.hud.interact.missing_cm(), 15)
	EventBus.interact_target_changed.emit(&"ACTION_MEASURE", &"HEIGHT_GATE", 0, &"BLOCK_WRONG_HEIGHT", 1.60)
	equal("kapı kısalmanı istiyor", ui.hud.interact.missing_cm(), -25)
	EventBus.interact_target_changed.emit(&"ACTION_OPEN", &"VOICE_DOOR", 0, &"BLOCK_NEEDS_DEEP_VOICE", 2.20)
	equal("kalın ses için", ui.hud.interact.missing_cm(), 35)


func test_pockets_show_only_my_items() -> void:
	_heist()
	EventBus.inventory_changed.emit(FRIEND, [&"ITEM_CROWN", &"", &"", &"", &"", &""] as Array[StringName], 0)
	equal("arkadaşınki karışmaz", ui.hud.pockets.items()[0], &"")
	EventBus.inventory_changed.emit(session.local_id(), [&"", &"milk", &"", &"", &"crown", &"grandfather_clock"] as Array[StringName], Pockets.HAND)
	equal("cepteki süt", ui.hud.pockets.items()[1], &"ITEM_MILK")
	equal("beşinci cepteki taç", ui.hud.pockets.items()[4], &"ITEM_CROWN")
	equal("eldeki saat", ui.hud.pockets.items()[Pockets.HAND], &"ITEM_GRANDFATHER_CLOCK")
	check("sütün resmi var", ui.hud.pockets._icons[&"ITEM_MILK"] != null)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	equal("yeni günde boşalır", ui.hud.pockets.items()[1], &"")


func test_every_loot_model_has_an_icon() -> void:
	for file in ResourceLoader.list_directory("res://assets/loot/"):
		if file.ends_with(".glb"):
			var icon := ItemIcon.create(StringName("ITEM_" + file.get_basename().to_upper()))
			check("resmi var: " + file, icon != null)
			if icon != null:
				icon.free()
	var milk := ItemIcon.create(&"ITEM_MILK")
	check("süt şişesi", milk != null)
	if milk != null:
		milk.free()


func test_giving_height() -> void:
	_heist()
	var me := session.local_id()
	EventBus.height_flow_started.emit(FRIEND, 3)
	equal("başkalarının akışı bana görünmez", ui.hud.give.my_flow(), Vector2i.ZERO)
	EventBus.height_flow_started.emit(me, FRIEND)
	equal("benim akışım", ui.hud.give.my_flow(), Vector2i(me, FRIEND))
	EventBus.height_flow_stopped.emit(me, FRIEND, EventBus.HeightStop.GIVER_AT_MIN)
	equal("neden durdu", ui.hud.give.note(), &"GIVE_GIVER_MIN")


func test_shortest_player_is_not_asked_to_give() -> void:
	_heist()
	var me := session.local_id()
	EventBus.height_changed.emit(me, Tuning.HEIGHT_BASE)
	EventBus.height_target_changed.emit(FRIEND)
	check("normal boyda verebilir", ui.hud.give.can_give())
	EventBus.height_changed.emit(me, Tuning.HEIGHT_MIN)
	check("0,50 m'de veremez", not ui.hud.give.can_give())
	EventBus.height_changed.emit(me, Tuning.HEIGHT_MIN + 0.1)
	check("arkadaşı boy verince yine verebilir", ui.hud.give.can_give())


func test_empty_hand_can_shove() -> void:
	_heist()
	var me := session.local_id()
	check("yanında kimse yok", not ui.hud.give.can_shove())
	EventBus.shove_target_changed.emit(FRIEND)
	check("arkadaşı itebilir", ui.hud.give.can_shove())
	EventBus.height_flow_started.emit(me, FRIEND)
	check("boy akarken ipucu çekilir", not ui.hud.give.can_shove())
	EventBus.height_flow_stopped.emit(me, FRIEND, EventBus.HeightStop.RELEASED)
	check("akış bitince döner", ui.hud.give.can_shove())
	EventBus.shove_target_changed.emit(0)
	check("arkadaşı gidince kalkar", not ui.hud.give.can_shove())


func test_giant_and_dwarfs() -> void:
	_heist()
	var me := session.local_id()
	near("aradaki boylar gerçek oranında", ui.hud.crew.shown_height(1.35), 1.35)
	check("dev herkesten çok uzun", ui.hud.crew.shown_height(Tuning.HEIGHT_MAX) > ui.hud.crew.shown_height(Tuning.HEIGHT_TALL) * 1.5)
	check("dev ekranın yarısını geçmez", ui.hud.crew.shown_height(Tuning.HEIGHT_MAX) * ui.hud.crew.per_metre < UiRoot.DESIGN_HEIGHT * 0.5)
	check("cücenin kazağı görünür", ui.hud.crew.shown_height(Tuning.HEIGHT_MIN) >= 0.65)
	EventBus.interact_target_changed.emit(&"ACTION_TAKE", &"ITEM_CROWN", 900, &"BLOCK_TOO_HIGH", 5.80)
	equal("üç arkadaş gerekir", ui.book.friends_needed(5.80), 3)
	equal("bir arkadaş yeter", ui.book.friends_needed(3.20), 1)
	equal("ekip yetmez", ui.book.friends_needed(8.0), 0)
	equal("santimle", ui.hud.interact.gap_text(40).contains("40 cm"), true)
	equal("metreyle", ui.hud.interact.gap_text(ui.hud.interact.missing_cm()).contains("3%s95 m" % ("," if UiText._turkish() else ".")), true)
	# Dev odadan çıkamaz: akış durunca söylenir
	EventBus.height_flow_started.emit(FRIEND, me)
	EventBus.height_changed.emit(me, 4.5)
	EventBus.height_flow_stopped.emit(FRIEND, me, EventBus.HeightStop.RELEASED)
	equal("çömelince geçer", ui.hud.give.note(), &"")
	EventBus.height_changed.emit(me, 6.0)
	EventBus.height_flow_stopped.emit(FRIEND, me, EventBus.HeightStop.RELEASED)
	equal("kapıya sığmaz", ui.hud.give.note(), &"GIANT_STUCK")


func test_crew_marks_follow_events() -> void:
	_heist()
	EventBus.player_caught.emit(FRIEND)
	EventBus.hide_entered.emit(1, 3)
	EventBus.talking_changed.emit(4, true)
	check("zindanda", ui.book.by_id(FRIEND).caught)
	check("saklandı", ui.book.by_id(3).hidden)
	check("konuşuyor", ui.book.by_id(4).talking)
	EventBus.player_freed.emit(FRIEND)
	check("kurtuldu", not ui.book.by_id(FRIEND).caught)


## Saklanırken nefes ve kapak tuşları yazar; sahip kapağı tutunca yalnızca çarpma tuşu kalır.
func test_hiding_shows_breath_and_door_keys() -> void:
	_heist()
	var view: HideView = ui.hud.hiding
	check("dışarıda kapalı", not view.is_open())
	EventBus.hide_entered.emit(3, FRIEND)
	EventBus.interact_target_changed.emit(&"ACTION_HIDE", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("arkadaşın saklanması açmaz", not view.is_open())
	EventBus.hide_entered.emit(4, ui.book.local_id)
	EventBus.interact_target_changed.emit(&"ACTION_LEAVE_HIDE", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("saklanınca açılır", view.is_open())
	EventBus.breath_changed.emit(1.0, false, 0.3)
	equal("ciğer dolu", view.bubbles(), 8)
	check("sahip uzakta", not view.is_heard())
	EventBus.breath_changed.emit(1.0, false, 1.0)
	check("sahip dibinde, nefesi duyulur", view.is_heard())
	EventBus.breath_changed.emit(0.5, true, 1.0)
	equal("yarısı kaldı", view.bubbles(), 4)
	check("tutunca duyulmaz", not view.is_heard())
	EventBus.interact_target_changed.emit(&"ACTION_SLAM", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("sahip tutunca yalnızca çarpmak kalır", not view.is_open())
	equal("acele ettirir", ui.hud.interact.note(), &"HIDE_NOW")
	EventBus.interact_target_changed.emit(&"", &"", 0, &"", 0.0)
	check("kapak açılınca tuş kalmaz", not view.is_open())
	EventBus.interact_target_changed.emit(&"ACTION_LEAVE_HIDE", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("kapağı aralayabilir", view.can_peek())
	EventBus.interact_target_changed.emit(&"ACTION_FORCE_OUT", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("arkadaşı kapağı tutarken nefesini yine tutar ama aralayamaz", view.is_open() and not view.can_peek())
	equal("zorlamak basılı tutmaktır", ui.hud.interact.note(), &"HUD_HOLD_KEY")
	EventBus.hide_exited.emit(4, ui.book.local_id)
	EventBus.interact_target_changed.emit(&"ACTION_LEAVE_HIDE", &"HIDE_WARDROBE", 0, &"", 0.0)
	check("çıkınca kapanır", not view.is_open())


## Kapağı tutan, içerideki yüklenince ne zaman bırakacağını okur.
func test_holding_a_friends_lid() -> void:
	_heist()
	EventBus.interact_target_changed.emit(&"ACTION_HOLD_SHUT", &"HIDE_WARDROBE", 0, &"", 0.0)
	equal("önce", ui.hud.interact.note(), &"HUD_HOLD_KEY")
	EventBus.hide_held.emit(3, ui.book.local_id, Vector3.ZERO)
	EventBus.hide_state_changed.emit(4, HideSpot.PUSHING)
	equal("başka kapak", ui.hud.interact.note(), &"HUD_HOLD_KEY")
	EventBus.hide_state_changed.emit(3, HideSpot.PUSHING)
	equal("içerideki yükleniyor", ui.hud.interact.note(), &"HIDE_PUSHED")
	EventBus.hide_state_changed.emit(3, 0)
	equal("durdu", ui.hud.interact.note(), &"HUD_HOLD_KEY")
	EventBus.hide_state_changed.emit(3, HideSpot.PUSHING)
	EventBus.hide_held.emit(3, 0, Vector3.ZERO)
	equal("bıraktı", ui.hud.interact.note(), &"HUD_HOLD_KEY")


func _hideout(money: int, more := {}) -> void:
	var state := { "money": money, "upgrades": {}, "tools": [], "castle": 1, "open": 1 }
	state.merge(more, true)
	EventBus.hideout_changed.emit(state)


## Üs kuruluysa lobi ekranı açılmaz: ekip üste gezer, soygun göstergeleri yerine kasa görünür.
func test_hideout_replaces_the_lobby_screen() -> void:
	ui.hideout = true
	equal("odaya girmeden menü", _shown(), [ui.main_menu] as Array[Control])
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	equal("lobi ekranı yok", _shown(), [ui.hud] as Array[Control])
	check("kontroller açık", not ui.menu_open)
	check("kasa görünür, soygun göstergeleri görünmez",
		ui.hud.hideout.visible and not ui.hud.loot.visible and not ui.hud.candle.visible and not ui.hud.owner_face.visible)
	ui.set_paused(true)
	check("mola üste de açılır", ui.pause.visible and ui.menu_open and not ui.hud.hideout.visible)
	check("arkadaşların nereden gireceği molada", ui.pause.friends_note.visible)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	equal("yolda başka ekran yok", _shown(), [] as Array[Control])
	check("yol ekranı ve kapalı kontroller", ui.travel.visible and ui.menu_open)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	check("soygunda yol biter, göstergeler döner", not ui.travel.visible and ui.hud.loot.visible and not ui.hud.hideout.visible)
	ui.set_paused(true)
	check("soygunda molada yok", not ui.pause.friends_note.visible)
	session.leave()
	equal("ayrılınca menü", _shown(), [ui.main_menu] as Array[Control])


## Oda kuran, arkadaşlarının nereden gireceğini menü açmadan okur. Üs haberi lobi haberinden sonra da gelebilir.
func test_lone_steam_host_reads_how_friends_get_in() -> void:
	session.crew = 1
	session.host_steam()
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	equal("üs haberi gelmeden lobi", _shown(), [ui.lobby] as Array[Control])
	equal("lobide yazar", ui.lobby.friends_note.text(), tr(&"LOBBY_STEAM_ROOM"))
	equal("arkadaş beklenir", ui.lobby._status(), tr(&"LOBBY_ALONE"))
	ui.hideout = true
	equal("haber gelince üs", _shown(), [ui.hud] as Array[Control])
	check("önünde yazar", ui.hud.friends_note.visible)
	equal("ne yazar", ui.hud.friends_note.text(), tr(&"LOBBY_STEAM_ROOM"))
	ui.set_paused(true)
	check("molada tek satır", not ui.hud.friends_note.visible and ui.pause.friends_note.visible)
	ui.set_paused(false)
	session.crew = 2
	session.roster_changed.emit()
	check("arkadaş gelince üstten kalkar", not ui.hud.friends_note.visible)
	equal("molada durur", ui.pause.friends_note.text(), tr(&"LOBBY_STEAM_ROOM"))
	session.crew = Tuning.MAX_PLAYERS
	session.roster_changed.emit()
	equal("oda dolunca susar", ui.pause.friends_note.text(), "")


## Geçen sefer "Ayrıl" ile çıkan, yeni oyunda molaya basınca yine "Ayrıl"ın üstünde bulmasın kendini.
func test_menus_open_on_their_first_word() -> void:
	ui.hideout = true
	for i in 2:
		session.host("Mert")
		EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
		ui.set_paused(true)
		equal("%d. açılış" % (i + 1), ui.pause.menu.selected(), &"MENU_RESUME")
		ui.pause.menu.select(&"MENU_SETTINGS")
		ui.pause._on_chosen(&"MENU_SETTINGS")
		ui.settings.close()
		equal("ayarlardan dönünce yerinde", ui.pause.menu.selected(), &"MENU_SETTINGS")
		ui.pause.menu.select(&"MENU_LEAVE")
		ui.pause._on_chosen(&"MENU_LEAVE")
		equal("ayrılınca menü", _shown(), [ui.main_menu] as Array[Control])
	ui.hideout = false
	for i in 2:
		session.host("Mert")
		equal("lobi de (%d)" % (i + 1), ui.lobby.menu.selected(), &"MENU_START")
		ui.lobby.menu.select(&"MENU_LEAVE")
		ui.lobby._on_chosen(&"MENU_LEAVE")


## Tek başına oynayana arkadaş, davet ya da Steam lafı edilmez.
func test_playing_alone_mentions_no_friends() -> void:
	session.crew = 1
	ui.main_menu._on_chosen(&"MENU_HOST")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	equal("lobide susar", [ui.lobby.friends_note.text(), ui.lobby._status()], ["", ""])
	check("davet yok", not ui.lobby.menu._keys.has(&"MENU_INVITE"))
	ui.hideout = true
	equal("üste susar", ui.hud.friends_note.text(), "")
	ui.set_paused(true)
	equal("molada da", ui.pause.friends_note.text(), "")
	equal("mola menüsü", ui.pause.menu._keys, [&"MENU_RESUME", &"MENU_SETTINGS", &"MENU_LEAVE"] as Array[StringName])


## Oyunu ilk açan, yola nereden çıkılacağını okur; bir kez çıkınca satır kalkar, yeni odada geri gelir.
func test_way_out_is_told_until_the_first_trip() -> void:
	ui.hideout = true
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	check("ilk gece yazar", ui.hud.hideout.shows_way_out)
	for phase: EventBus.Phase in [EventBus.Phase.TRAVEL, EventBus.Phase.HEIST, EventBus.Phase.RESULTS, EventBus.Phase.LOBBY]:
		EventBus.phase_changed.emit(phase, 1)
	check("dönünce yazmaz", not ui.hud.hideout.shows_way_out)
	session.leave()
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	check("yeni odada yine yazar", ui.hud.hideout.shows_way_out)


## Askıdan şapka seçen, göstergelerde de onunla görünür; kazağının rengi değişmez.
func test_chosen_hat_reaches_the_crew_book() -> void:
	_heist()
	equal("seçmeyen kendi sırasının şapkasını takar", ui.book.local().hat, ui.book.local().slot)
	session.hats[1] = 4
	session.roster_changed.emit()
	equal("seçilen şapka", ui.book.local().hat, 4)
	equal("kazak aynı", ui.book.local().slot, 0)
	Net.players[7] = NetPlayer.new(7, "Ada", 3, false, 1)
	var roster := NetSession.new()
	equal("gerçek ağdan da gelir", [roster.roster()[7].slot, roster.roster()[7].hat], [3, 1])
	Net.players.erase(7)
	roster.free()


func test_result_tells_what_the_stash_got() -> void:
	_heist()
	_hideout(200)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	equal("kasa haberi gelmeden yazmaz", ui.results.safe_text(), "")
	_hideout(518)
	check("hedefi aşan", ui.results.safe_text().ends_with(": +318"))
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	_hideout(218)
	equal("üste harcanan sonuç değildir", ui.hideout_book.gained, 0)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	_hideout(218)
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 2)
	_hideout(175)
	check("kefalet", ui.results.safe_text().ends_with(": -43"))
	session.leave()
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	_hideout(900)
	equal("başka odanın kasasıyla karşılaştırmaz", ui.results.safe_text(), "")


## Durakların altındaki açıklama kataloğun sayılarını söyler.
func test_hideout_stops_explain_themselves() -> void:
	ui.hideout = true
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	_hideout(1000, { "upgrades": { &"felt_soles": 1 }, "tools": [&"milk"], "castle": 3, "open": 3 })
	var view: InteractView = ui.hud.interact
	var show := func(subject: StringName) -> String:
		EventBus.interact_target_changed.emit(&"ACTION_TAKE", subject, 900, &"", 0.0)
		return view.stop_note()
	var soles: String = show.call(&"UPGRADE_FELT_SOLES")
	check("sıradaki basamak ve etkisi: " + soles, soles.contains("2/3") and soles.contains("20"))
	for id: StringName in HideoutCatalog.UPGRADES:
		var text: String = show.call(StringName("UPGRADE_" + String(id).to_upper()))
		check("%s açıklanır" % id, text.contains(": "))
	check("kamyonette kaç alet", (show.call(&"ITEM_MILK") as String).contains("1/2"))
	var first := "CASTLE_" + String(Castles.for_day(1).id).to_upper()
	var third := "CASTLE_" + String(Castles.for_day(3).id).to_upper()
	check("soyulmuş şatonun sahibi tetikte", (show.call(StringName(first)) as String).contains(tr(&"HIDEOUT_ROBBED")))
	check("sıradaki şatonun hedefi", (show.call(StringName(third)) as String).contains(UiText.money(DayRules.quota(3, ui.book.members.size()))))
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
	equal("soygunda açıklama yok", show.call(&"ITEM_MILK"), "")


## Odaya girince gelen ilk kasa haberi kazanç değildir; sonrakiler üstünde "+" ile yazar.
func test_first_stash_news_is_not_a_gain() -> void:
	ui.hideout = true
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	_hideout(700)
	check("ilk haber", ui.hud.hideout._change_left <= 0.0)
	_hideout(400)
	check("harcama", ui.hud.hideout._change_left > 0.0 and ui.hud.hideout._change == -300)
	session.leave()
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	_hideout(50)
	check("yeni odanın ilk haberi", ui.hud.hideout._change_left <= 0.0)


func _table() -> CardTable:
	ui.hideout = true
	session.host("Mert")
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	var table := CardTable.new()
	table._rng.seed = 5
	ui.add_child(table)
	EventBus.castle_ready.emit(Castles.HIDEOUT)
	return table


## Masaya oturunca ekran kendiliğinden açılır; masanın dışındaki göstergeler ve ortadaki ipucu çekilir.
func test_sitting_at_the_card_table() -> void:
	var table := _table()
	var screen: CardScreen = ui.hud.cards
	equal("masayı bulur", screen.table, table)
	check("ayaktayken kapalı", not screen.visible and ui.hud.interact.visible)
	table.answer(3, &"sit", 1)
	check("arkadaşın oturması açmaz", not screen.visible)
	table.ask(&"sit", 0)
	check("oturunca açılır", screen.visible and not ui.hud.interact.visible and not ui.hud.hideout.visible)
	check("kontroller açık kalır", not ui.menu_open)
	equal("iki oyun önerir", screen.choices().size(), 2)
	ui.set_paused(true)
	check("molada kapanır", not screen.visible)
	ui.set_paused(false)
	table.ask(&"stand")
	check("kalkınca göstergeler döner", not screen.visible and ui.hud.interact.visible and ui.hud.hideout.visible)
	table.ask(&"sit", 0)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	check("yola çıkınca kapanır", not ui.hud.visible)
	session.leave()
	equal("odadan çıkınca masa bırakılır", screen.table, null)


## Seçilenle oynanan aynıdır: tıklanan her yer kendi kâğıdını atar, oyun sonuna kadar gider.
func test_playing_cards_by_pointing() -> void:
	var table := _table()
	var screen: CardScreen = ui.hud.cards
	table.ask(&"sit", 0)
	await frames(1)
	for game: StringName in CardTable.GAMES:
		screen._pick = screen.choices().find(game)
		screen.play_picked()
		equal("%s başladı" % game, table.view.game, game)
		var guard := 0
		while screen.is_playing() and guard < 300:
			guard += 1
			if not screen.my_turn():
				table._play(table._game.suggest())
				table._send_all()
				continue
			var all := screen.choices()
			equal("her hamle seçilebilir (%s)" % game, all.size(), table.view.moves.size())
			var places := screen.rects()
			var i := guard % all.size()
			screen._point_at(places[i].get_center())
			equal("tıklanan yer (%s)" % game, screen._pick, i)
			var before: Array = table.view.hand
			screen._process(0.1)
			screen.play_picked()
			if screen.is_playing() and before.has(all[i]) and screen._stage() == Batak.Stage.PLAY and table.view.hand.size() < before.size():
				check("atılan kâğıt elde kalmaz", not table.view.hand.has(all[i]))
		check("%s bitti, kazanan var" % game, not table.view.winners.is_empty())
		equal("yeniden oynanabilir", screen.choices().size(), 2)


## Emote çarkı açıkken masadaki tık çarkındır: imlecin altındaki kâğıt atılmaz.
func test_emote_wheel_takes_the_click_at_the_card_table() -> void:
	var table := _table()
	var screen: CardScreen = ui.hud.cards
	table.ask(&"sit", 0)
	table.ask(&"pisti")
	while not screen.my_turn():
		table._play(table._game.suggest())
		table._send_all()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen.get_global_transform_with_canvas() * screen.rects()[0].get_center()
	var held: int = table.view.hand.size()
	EventBus.emote_wheel_changed.emit(true, -1)
	check("eli görünür kalır", screen.visible)
	get_viewport().push_input(click, true)
	equal("kâğıt atılmaz", table.view.hand.size(), held)
	EventBus.emote_wheel_changed.emit(false, -1)
	get_viewport().push_input(click, true)
	equal("çark kapanınca atılır", table.view.hand.size(), held - 1)


## İhale sayıları dar pencerede ve büyük göstergede de yanımdakilerin üstüne binmez.
func test_bids_fit_between_the_players() -> void:
	var table := _table()
	var screen: CardScreen = ui.hud.cards
	table.ask(&"sit", 0)
	table.ask(&"batak")
	while not screen.my_turn():
		table._play(Batak.PASS)
		table._send_all()
	equal("pas ve 5-13", screen.choices().size(), 10)
	for wide: float in [4.0 / 3.0, 16.0 / 9.0, 21.0 / 9.0]:
		for scale_by: float in UiSettings.HUD_SCALES:
			ui.hud.size = UiRoot.stage_size(Vector2(1080.0 * wide, 1080.0)) / scale_by
			var places := screen.rects()
			var gap := places[0].position.x - (screen.badge_at(3).x + CardScreen.BADGE)
			check("solda yer kalır (%.2f, %.1f)" % [wide, scale_by], gap >= 0.0)
			check("sağda yer kalır (%.2f, %.1f)" % [wide, scale_by], places[-1].end.x <= screen.badge_at(1).x - CardScreen.BADGE)


func test_darts_are_thrown_with_the_mouse() -> void:
	ui.hideout = true
	session.host("Mert")
	EventBus.interact_target_changed.emit(&"ACTION_TAKE", &"DARTS", 0, &"", 0.0)
	equal("oku almak", ui.hud.interact.key(), Controls.INTERACT)
	EventBus.interact_target_changed.emit(&"ACTION_THROW_DART", &"DARTS_2", 0, &"", 0.0)
	equal("oku atmak", ui.hud.interact.key(), Controls.USE_ITEM)


func test_stash_grows_with_money() -> void:
	equal("boş kasa", HideoutView.coins(0), 0)
	var before := 0
	for money: int in [40, 300, 900, 2400, 6000]:
		check("%d daha uzun" % money, HideoutView.coins(money) > before)
		before = HideoutView.coins(money)
	check("ekrandan taşmaz", HideoutView.coins(100000) <= HideoutView.COINS_MAX)


func test_emote_wheel_follows_the_controls() -> void:
	_heist()
	var wheel: EmoteWheel = ui.hud.wheel
	check("kapalı başlar", not wheel.is_open())
	EventBus.emote_wheel_changed.emit(true, -1)
	check("açılır, seçim yok", wheel.is_open() and wheel.picked() == &"")
	check("ortadaki ipuçları çekilir", not ui.hud.interact.visible and not ui.hud.give.visible)
	EventBus.emote_wheel_changed.emit(true, 2)
	equal("seçilen", wheel.picked(), Emotes.ALL[2])
	check("seçilen dilim uzar, yanındaki kısalır, uzaktaki aynı kalır",
		wheel._slices.goal[2] > 100.0 and wheel._slices.goal[1] < 100.0 and wheel._slices.goal[3] < 100.0 and wheel._slices.goal[6] == 100.0)
	EventBus.emote_wheel_changed.emit(true, 0)
	check("çember kapanır: ilk dilimin komşusu sonuncudur", wheel._slices.goal[Emotes.ALL.size() - 1] < 100.0)
	check("ilk dilim tepede, sıra saat yönünde", EmoteWheel.direction(0).is_equal_approx(Vector2.UP) and EmoteWheel.direction(2).is_equal_approx(Vector2.RIGHT))
	ui.set_paused(true)
	check("duraklatınca görünmez", not wheel.visible)
	ui.set_paused(false)
	EventBus.emote_wheel_changed.emit(false, -1)
	check("kapanınca ipuçları döner", not wheel.is_open() and ui.hud.interact.visible and ui.hud.give.visible)
	EventBus.emote_wheel_changed.emit(true, 1)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	check("soygun bitince kapanır", not wheel.is_open())


## Her dilimin resmi, adı ve ayarlarda tuşu olur; ad dilimine sığar.
func test_every_emote_has_a_name_that_fits() -> void:
	_heist()
	for language: String in ["tr", "en"]:
		TranslationServer.set_locale(language)
		for i in Emotes.ALL.size():
			var key := Emotes.text_key(Emotes.ALL[i])
			check("%s adı var (%s)" % [key, language], tr(key) != String(key))
			var lines := ui.hud.wheel._lines(i)
			check("en çok iki satır (%s)" % key, lines.size() <= 2)
			for line in lines:
				check("%s sığar (%s)" % [line, language], StretchType.width(line, EmoteWheel.NAME, StretchStyle.small()) <= EmoteWheel.ONE_LINE)
	TranslationServer.set_locale(UiSettings.language)
	check("ayarlarda tuşu var", KeyBinds.ACTIONS.has(&"emote"))


## Tutulan oyuncunun uyarısı host'tan arkadaşlarına gitmez.
func test_grabbed_toast_stays_on_this_machine() -> void:
	_heist()
	var sent: Array[StringName] = []
	var note := func(key: StringName) -> void: sent.append(key)
	EventBus.toast_requested.connect(note)
	EventBus.player_grabbed.emit(FRIEND, 0)
	await frames(2)
	equal("arkadaş tutulunca uyarı yok", ui.toast.current(), &"")
	EventBus.player_grabbed.emit(ui.book.local_id, 0)
	await frames(2)
	equal("kendisi görür", ui.toast.current(), &"TOAST_GRABBED")
	equal("herkese yayılmaz", sent, [] as Array[StringName])
	EventBus.toast_requested.disconnect(note)


func test_joining_friend_shows_up() -> void:
	session.host("Mert")
	equal("beş kişi", ui.book.members.size(), 5)
	check("renkler ayrı", CrewBook.color(0) != CrewBook.color(1))
	session.leave()
	equal("liste boşalır", ui.book.members.size(), 0)


## 4:3'ten 21:9'a ve bütün gösterge boylarında yan yana duranlar birbirine binmez.
func test_layout_fits_every_window() -> void:
	_heist()
	for wide: float in [4.0 / 3.0, 1.6, 16.0 / 9.0, 21.0 / 9.0]:
		var stage := UiRoot.stage_size(Vector2(1080.0 * wide, 1080.0))
		check("sahne yeterince geniş (%.2f)" % wide, stage.x >= UiRoot.DESIGN_WIDTH_MIN - 1.0 and stage.y >= UiRoot.DESIGN_HEIGHT - 1.0)
		for scale_by: float in UiSettings.HUD_SCALES:
			ui.hud.size = stage / scale_by
			var bag := ui.hud.pockets.get_rect()
			check("eldeki eşya paraya değmez (%.2f, %.1f)" % [wide, scale_by], bag.end.x <= ui.hud.loot.position.x + 1.0)
			check("cepler ekibe değmez (%.2f, %.1f)" % [wide, scale_by], bag.position.x >= ui.hud.crew.position.x + ui.hud.crew.size.x - 1.0)
			check("cepler okunur boyda (%.2f, %.1f)" % [wide, scale_by], ui.hud.pockets.scale.x * scale_by >= 0.8)


func test_settings_rows_stay_in_their_column() -> void:
	for language: String in UiSettings.LANGUAGES:
		UiSettings.language = language
		UiSettings.apply_language()
		for wide: float in [4.0 / 3.0, 16.0 / 9.0]:
			ui.settings.size = UiRoot.stage_size(Vector2(1080.0 * wide, 1080.0))
			ui.settings.open()
			var second := 0.0
			for row in ui.settings.rows():
				if row.column == 1:
					second = ui.settings._origin(row).x
			for row in ui.settings.rows():
				if row.options.is_empty():
					continue
				var limit := second - 16.0 if row.column == 0 else ui.settings.size.x - 40.0
				check("%s sığar (%s, %.2f)" % [row.key, language, wide], ui.settings._option_rects(row)[-1].end.x <= limit)
	UiSettings.language = ""
	UiSettings.apply_language()


func test_quality_choice_reaches_the_castle() -> void:
	var air := CastleAtmosphere.new()
	add_child(air)
	UiSettings.quality = 1 + CastleAtmosphere.Quality.LOW
	UiSettings.apply_quality(get_tree())
	check("seçim sabitlenir", not air.auto_quality)
	equal("düşük", air.quality, CastleAtmosphere.Quality.LOW)
	UiSettings.quality = 1 + CastleAtmosphere.Quality.HIGH
	EventBus.castle_ready.emit(2)
	equal("yeni şatoda da yüksek", air.quality, CastleAtmosphere.Quality.HIGH)
	UiSettings.quality = 0
	UiSettings.apply_quality(get_tree())
	check("otomatik yeniden açılır", air.auto_quality)
	air.free()


func test_friends_are_played_with_only_on_steam() -> void:
	equal("Steam'siz pakette yalnız tek başına", ui.main_menu.menu._keys, [&"MENU_HOST", &"MENU_SETTINGS", &"MENU_QUIT"] as Array[StringName])
	session.steam = true
	ui.main_menu.show_message(&"")
	equal("Steam'le arkadaşlar başta", ui.main_menu.menu._keys, [&"MENU_HOST_STEAM", &"MENU_HOST", &"MENU_SETTINGS", &"MENU_QUIT"] as Array[StringName])
	session.steam = false
	ui.main_menu._on_chosen(&"MENU_HOST_STEAM")
	equal("lobi", _shown(), [ui.lobby] as Array[Control])
	check("Steam odası hazır değilken davet yok", not ui.lobby.menu._keys.has(&"MENU_INVITE"))
	ui.lobby.menu.select(&"MENU_SETTINGS")
	session.steam = true
	ui.lobby._process(0.016)
	check("oda hazır olunca davet çıkar", ui.lobby.menu._keys.has(&"MENU_INVITE"))
	equal("seçim yerinde kalır", ui.lobby.menu.selected(), &"MENU_SETTINGS")
	ui.lobby._on_chosen(&"MENU_INVITE")
	equal("davet penceresi", session.invites, 1)


## Arkadaşın odası ana ekranda görünür, davet gerekmeden girilir.
func test_friends_rooms_hang_under_the_name_plate() -> void:
	var menu := ui.main_menu
	check("oda yoksa hiçbir şey görünmez", not menu.rooms.visible)
	session.steam = true
	menu._process(0.016)
	check("Steam sonradan açılınca düğmesi çıkar", menu.menu._keys.has(&"MENU_HOST_STEAM"))
	session.set_friends({ 11: "Ada", 12: "Bora" } as Dictionary[int, String])
	check("odalar görünür", menu.rooms.visible)
	check("adıyla", menu.rooms.label(11).contains("ADA"))
	check("levha klavyeyi kapmaz", menu.menu.has_focus())
	await _tap(KEY_UP)
	check("okla levhaya çıkılır", menu.rooms.has_focus())
	await _tap(KEY_DOWN)
	equal("sıradaki oda", menu.rooms.selected(), 12)
	session.set_friends({ 13: "Can", 12: "Bora" } as Dictionary[int, String])
	equal("sıra değişse de seçilen aynı", menu.rooms.selected(), 12)
	await _tap(KEY_ENTER)
	equal("o odaya girilir", session.joined_room, 12)
	check("bağlanırken levhalar kalkar", not menu.rooms.visible)
	equal("vazgeçilebilir", menu.menu._keys, [&"MENU_CANCEL"] as Array[StringName])
	check("seçim klavyede", menu.menu.has_focus())
	await _tap(KEY_ENTER)
	equal("üst üste Enter iptal etmez", menu._message, &"MENU_CONNECTING")
	menu._words_changed -= MainMenu.DEAF
	await _tap(KEY_ENTER)
	check("sonra iptal edilir", menu._message != &"MENU_CONNECTING" and menu.rooms.visible)
	session.ended.emit(&"net_full")
	check("giremeyince levhalar nedenin altında", menu.rooms.visible and menu.rooms.position.y > MainMenu.SHELF + 208.0)
	menu.rooms.grab_focus()
	session.set_friends({} as Dictionary[int, String])
	check("oda kapanınca seçim menüye döner", not menu.rooms.visible and menu.menu.has_focus())


func test_friends_room_is_joined_with_a_click() -> void:
	session.set_friends({ 11: "Ada", 12: "Bora", 13: "Can", 14: "Derya" } as Dictionary[int, String])
	var rooms := ui.main_menu.rooms
	equal("üç levha sığar, dördüncü sırada", rooms.size.y, 3 * FriendRooms.TALL + 2 * FriendRooms.GAP)
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 5:
		rooms._gui_input(wheel)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(50.0, FriendRooms.TALL + FriendRooms.GAP * 0.5)
	rooms._gui_input(click)
	equal("iki levhanın arası boş", session.joined_room, 0)
	click.position.y = rooms.size.y - 10.0
	rooms._gui_input(click)
	equal("kaydırınca sonuncu en altta", session.joined_room, 14)


## Steam adı 32 harfe kadar uzar ve içinde her şey olabilir.
func test_long_steam_names_fit_the_plate() -> void:
	var rooms := ui.main_menu.rooms
	var before := UiSettings.language
	for code in UiSettings.LANGUAGES:
		TranslationServer.set_locale(code)
		for name: String in ["Ada", "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW", "%s %d 100%", "xX_Karanlıkların_Efendisi_2009_Xx", "雪の城の泥棒たち", ""]:
			session.set_friends({ 11: name } as Dictionary[int, String])
			var words := rooms.label(11)
			check("sığar (%s): %s" % [code, words], StretchType.width(words, FriendRooms.SMALLEST, rooms._text) <= rooms.size.x - 48.0)
			check("katıl sözü durur (%s): %s" % [code, words], words.begins_with(StretchType.upper(tr(&"MENU_FRIEND_ROOM").left(4))))
	UiSettings.language = before
	UiSettings.apply_language()


func test_closed_steam_is_asked_for() -> void:
	var menu := ui.main_menu
	equal("Steam'siz pakette söz edilmez", menu.message_lines(), PackedStringArray([""]))
	session.steam_closed = true
	menu._process(0.016)
	equal("aç denir", " ".join(menu.message_lines()), StretchType.upper(tr(&"MENU_STEAM_CLOSED")))
	menu.show_message(&"net_host_lost")
	check("neden önce gelir", not menu.message_lines()[0].contains("STEAM"))
	menu.show_message(&"")
	check("düğmesi yine durur", menu.menu._keys.has(&"MENU_HOST_STEAM"))
	menu._on_chosen(&"MENU_HOST_STEAM")
	check("oda kurulmaz", not session.is_active())
	equal("basınca neden altın olur", menu._message, &"MENU_STEAM_CLOSED")
	session.steam_closed = false
	session.steam = true
	menu._process(0.016)
	equal("açılınca yazı gider", menu.message_lines(), PackedStringArray([""]))
	menu._on_chosen(&"MENU_HOST_STEAM")
	check("oda kurulur", session.is_steam_room())


const SAVE := "user://ui_flow_save.json"


func _give_save(day: int, money: int) -> void:
	var store := SaveStore.new(SAVE)
	store.write({ "day": day, "run_total": 0, "best_day": day, "hideout": { "money": money } })
	ui.save = store


## Oyuncu yeni kelimeleri okuyup basar.
func _pick(key: StringName) -> void:
	ui.main_menu._words_changed = -MainMenu.DEAF
	check("menüde var: %s" % key, ui.main_menu.menu._keys.has(key))
	ui.main_menu._on_chosen(key)


func _said() -> String:
	return " ".join(ui.main_menu.message_lines())


func test_saved_game_is_continued_or_started_over() -> void:
	var menu := ui.main_menu
	check("kayıt yokken sorulmaz", not menu.menu._keys.has(&"MENU_CONTINUE"))
	_give_save(3, 1450)
	equal("önce devam", menu.menu._keys, [&"MENU_CONTINUE", &"MENU_NEW_GAME", &"MENU_SETTINGS", &"MENU_QUIT"] as Array[StringName])
	equal("seçili gelen devam", menu.menu.selected(), &"MENU_CONTINUE")
	check("nerede kaldığı yazar", _said().contains(StretchType.upper(tr(&"CASTLE_CLOCK_TOWER"))) and _said().contains(UiText.money(1450)))
	_pick(&"MENU_CONTINUE")
	check("Steam yoksa hemen açılır", session.is_active() and not session.is_steam_room())
	check("devam eden kaydını kaybetmez", FileAccess.file_exists(SAVE))
	session.leave()
	_pick(&"MENU_NEW_GAME")
	check("önce sorar, neyin gideceğini söyler", FileAccess.file_exists(SAVE) and _said().contains(UiText.money(1450)))
	equal("seçili gelen vazgeç", menu.menu.selected(), &"MENU_CANCEL")
	menu._on_chosen(&"MENU_START_OVER")
	check("çift tıkın ikincisi silmez", not session.is_active() and FileAccess.file_exists(SAVE))
	_pick(&"MENU_CANCEL")
	equal("vazgeçince ana ekran", menu.menu.selected(), &"MENU_CONTINUE")
	_pick(&"MENU_NEW_GAME")
	_pick(&"MENU_START_OVER")
	check("baştan başlayınca eski kayıt gider", session.is_active() and not FileAccess.file_exists(SAVE))
	session.leave()
	check("kayıt kalmayınca sorulmaz", not menu.menu._keys.has(&"MENU_CONTINUE"))


func test_company_is_chosen_after_the_save() -> void:
	var menu := ui.main_menu
	session.steam = true
	session.set_friends({ 11: "Ada" } as Dictionary[int, String])
	_give_save(3, 1450)
	check("arkadaşın odası ana ekranda, yazının altında", menu.rooms.visible and menu.rooms.offset_top > MainMenu.SHELF + 240.0)
	_pick(&"MENU_NEW_GAME")
	check("soru sorulurken oda yok", not menu.rooms.visible)
	_pick(&"MENU_START_OVER")
	equal("kiminle", menu.menu._keys, [&"MENU_HOST_STEAM", &"MENU_HOST", &"MENU_BACK"] as Array[StringName])
	equal("baştan başlandığı yazar", _said(), StretchType.upper(tr(&"MENU_FROM_START")))
	check("daha silinmedi", FileAccess.file_exists(SAVE))
	menu._unhandled_input(_action(&"ui_cancel"))
	equal("Esc ana ekrana döner", menu.menu.selected(), &"MENU_CONTINUE")
	_pick(&"MENU_CONTINUE")
	_pick(&"MENU_HOST_STEAM")
	check("geri dönüp devam eden kaydını kaybetmez", session.is_steam_room() and FileAccess.file_exists(SAVE))
	session.leave()
	_pick(&"MENU_NEW_GAME")
	_pick(&"MENU_START_OVER")
	session._host = false
	session._start()
	check("davetle arkadaşına giden kaydını kaybetmez", FileAccess.file_exists(SAVE))
	session.leave()
	_pick(&"MENU_CONTINUE")
	session.steam = false
	session.steam_closed = true
	menu._process(0.016)
	equal("Steam kapalıysa burada istenir", _said(), StretchType.upper(tr(&"MENU_STEAM_CLOSED")))
	_pick(&"MENU_BACK")
	check("ana ekranda yine kayıt yazar", _said().contains(UiText.money(1450)))


## En uzun şato adı ve dolu kasa da iki dilde ekip ile şatonun arasına sığar.
func test_saved_place_fits_between_the_crew_and_the_castle() -> void:
	var menu := ui.main_menu
	var before := UiSettings.language
	session.steam = true
	for code in UiSettings.LANGUAGES:
		TranslationServer.set_locale(code)
		for day in range(1, Castles.count() + 1):
			_give_save(day, 99999)
			for key: StringName in [&"", &"MENU_NEW_GAME", &"MENU_START_OVER"]:
				if key:
					_pick(key)
				for line in menu.message_lines():
					check("sığar (%s): %s" % [code, line], StretchType.width(line, MainMenu.MESSAGE, menu._note) <= MainMenu.MESSAGE_WIDE)
	UiSettings.language = before
	UiSettings.apply_language()


## Davet hiçbir düğmeye basılmamışken de gelebilir.
func test_invited_player_leaves_the_menu_by_itself() -> void:
	ui.settings.open()
	session.host("Mert")
	check("lobi açıldı", ui.lobby.visible)
	check("ana menü kapandı", not ui.main_menu.visible)


func test_heist_starting_behind_settings_keeps_menu_open() -> void:
	session.host("Mert")
	ui.settings.open()
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	check("ayarlar açıkken kontroller kapalı", ui.menu_open)
	ui.settings.close()
	check("kapatınca oyun başlar", not ui.menu_open)


func test_microphone_choice_survives_joining_a_room() -> void:
	var voice := VoiceChat.new()
	voice.mic_enabled = false
	add_child(voice)
	ui.voice = voice
	# Oyun sahnesi odaya girince mikrofonu açar
	var open_mic := func() -> void: voice.mic_enabled = true
	session.started.connect(open_mic)
	UiSettings.mic = UiSettings.Mic.OFF
	session.host("Mert")
	await frames(2)
	check("kapalı seçen odada da kapalı", not voice.mic_enabled)
	UiSettings.mic = UiSettings.Mic.PUSH_TO_TALK
	UiSettings.mic_gain = 6.0
	UiSettings.apply_voice(voice, true)
	check("bas-konuşta mikrofon açık", voice.mic_enabled)
	equal("bas-konuş", voice.mode, VoiceChat.Mode.PUSH_TO_TALK)
	near("mikrofon seviyesi geri yazıldı", voice.sender.gain_db, 6.0)
	session.leave()
	await frames(2)
	check("menüde mikrofon kapalı", not voice.mic_enabled)
	UiSettings.mic = UiSettings.Mic.OPEN
	UiSettings.mic_gain = 0.0
	ui.voice = null
	voice.free()
