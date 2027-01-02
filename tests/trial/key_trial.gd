extends Node
## Tuş denemesi: iki gerçek oyun, menüden başlayıp üsse, oradan şatoya gidip üsse dönene kadar yalnızca klavye ve
## fare olaylarıyla oynar. tests/trial.sh --keys çalıştırır. heist_trial.gd istekleri doğrudan yapar; menüleri, tuş düzenini, nişanı ve
## ipuçlarını burası dener. Her iş iki makinede de yapılır, çünkü istemcinin isteği başka yoldan gider.
## Yalnızca ikisinin buluşması tuşla değildir: oyuncular odayı Steam'de kurar, burada Steam yoktur.

const LOAD_LIMIT := 60.0      # sn, oyunun açılıp şatoyu kurması
const ANSWER_LIMIT := 2.0     # sn, tuşun işini yapması
const WALK_LIMIT := 40.0      # sn
const STUCK_AFTER := 1.2      # sn
const CORNER := 0.5           # m
const STEP_CLOSER := 2.0      # m; yolun bittiği yerden bu kadar uzaktakine sokularak yetişilir
const RESULT_LIMIT := 20.0    # sn, soygunun sonu sahnesiyle birlikte
const TURN_LIMIT := 40.0      # sn, kâğıt masasında sıranın gelmesi
const SAVINGS := 1000         # üssün kasasında; tezgâhtan bir şey alınabilsin
const UPGRADE := &"felt_soles"
const TOOL := &"cloth"
const MILK := 1000            # interact/item_world.gd: bundan sonraki numaralar ganimet değildir

var _main: GameMain
var _link: NetTestLink
var _offer: Array = [&"", &""]   # ekrandaki ipucu: [eylem, engel]
var _seen: Dictionary[StringName, int] = {}
var _quota := 0
var _day := 0
var _pid := 0
var _done := false
var _may_leave := false          # arkadaş yola çıkabilir
var _steps := 0
var _problems: Array[String] = []
var _errors := ErrorCatcher.new()

func _ready() -> void:
	var options: Dictionary[String, String] = {}
	for arg in OS.get_cmdline_user_args():
		options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not options.has("--keys"):
		return
	OS.add_logger(_errors)
	_link = NetTestLink.open(get_tree(), self)
	await get_tree().process_frame
	for event: StringName in [&"height_flow_started", &"height_flow_stopped", &"player_shoved", &"humming_changed", &"player_emoted"]:
		EventBus.connect(event, func(..._args: Array) -> void: _seen[event] = _seen.get(event, 0) + 1)
	EventBus.interact_target_changed.connect(
			func(action: StringName, _subject: StringName, _value: int, blocker: StringName, _height: float) -> void:
				_offer = [action, blocker])
	EventBus.loot_total_changed.connect(func(_total: int, quota: int) -> void: _quota = quota)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, day: int) -> void: _day = day)
	_main = MainBot.open_main(get_tree())
	if options.has("--join"):
		await _be_the_friend(options["--join"])
	else:
		await _hold_trial(options.get("--day", "1").to_int(), options.has("--homes"))

func _exit_tree() -> void:
	if _link:
		OS.remove_logger(_errors)

# --- Oyunun akışı ---

func _hold_trial(day: int, homes: bool) -> void:
	var port := NetConfig.DEFAULT_PORT if homes else NetTestLink.free_port()
	var save := "user://key_trial_%d.json" % port
	SaveStore.new(save).write({ "day": day, "run_total": 0, "best_day": day, "hideout": { "money": SAVINGS } })
	_main.save_path = save  # menü kaydı burada okur
	await _write_name("Ada")
	await _look_in_alone()
	Net.host(_main.ui.main_menu.name_edit.text, EnetTransport.new(port))
	if await _check("oda kuruldu, üs açıldı", is_in_hideout, LOAD_LIMIT):
		# Arkadaş başka bir evdedir: kendi ayarları, kendi kimliği.
		OS.set_environment("XDG_DATA_HOME", OS.get_user_data_dir().path_join("friend"))
		var command: Array[String] = [OS.get_executable_path(), "--headless", "--max-fps", "60", "--path",
				ProjectSettings.globalize_path("res://"), scene_file_path, "--", "--keys", "--join=127.0.0.1:%d" % port]
		if homes:
			command[-1] = "--join=%s:%d" % [OS.get_environment("HOST_ADDRESS"), port]
			command = (["ip", "netns", "exec", "ev2"] as Array[String]) + command
		_pid = OS.create_process(command[0], command.slice(1))
		if await _check("arkadaş girdi", func() -> bool: return Net.players.size() == 2, LOAD_LIMIT):
			await _play_together(day)
	Net.leave()
	if _pid and not await _until(func() -> bool: return not OS.is_process_running(_pid), 5.0):
		OS.kill(_pid)  # odaya hiç girememiştir; açık kalırsa sonraki testlerin kapısını tutar
	DirAccess.remove_absolute(_main.save_path)
	for error in _errors.take():
		_problems.append("motor hatası: " + error)
	print("DENEME tuşlarla: %d iş denendi, %d sorun." % [_steps, _problems.size()])
	for problem in _problems:
		print("HATA: ", problem)
	get_tree().quit(1 if _problems else 0)

func _play_together(day: int) -> void:
	var friend: int = Net.players.keys().filter(func(id: int) -> bool: return id != Net.my_id())[0]
	await _shop()
	await _throw_darts()
	await _play_cards(0, friend)
	await _until_there(friend, &"is_done")
	await _link.ask(friend, &"leave_hideout")
	if not await _check("arkadaş yola çıkardı, soygun başladı", is_heist_open, LOAD_LIMIT):
		return
	(_main.world.get_node(^"Creatures") as Creatures).active = false  # yakalanan oyuncu işini bitiremez
	await _play_alone(0)
	await _until_there(friend, &"is_done")
	await _play_with(_main.world.players.bodies[friend])
	await _end_the_day()
	await _check("sonuç ekranı açıldı", is_at_results, RESULT_LIMIT)
	await _until_there(friend, &"is_at_results")
	await _wait(1.0)  # ekran, açıldığı anda basılan tuşu saymaz
	await _choose(_main.ui.results, &"MENU_HIDEOUT")
	await _check("üsse dönüldü, haritada sıradaki şato açık",
			func() -> bool: return is_in_hideout() and _day == day + 1 and _hub().stations.open == day + 1, LOAD_LIMIT)
	await _until_there(friend, &"is_in_hideout")
	var theirs: Variant = await _link.ask(friend, &"report")
	if theirs is Array:
		_steps += theirs[0]
		for problem: String in theirs[1]:
			_problems.append("istemcide: " + problem)
	else:
		_problems.append("arkadaş cevap vermedi")

## Arkadaşı gelmeden tek başına üsse girip Esc'den menüye döner.
func _look_in_alone() -> void:
	var menu := _main.ui.main_menu
	await _choose(menu, &"MENU_CONTINUE")
	if await _check("tek başına oynayınca üs açıldı", is_in_hideout, LOAD_LIMIT):
		await _tap(KEY_ESCAPE)
		await _choose(_main.ui.pause, &"MENU_LEAVE")
		await _check("çıkınca menüye döndü", func() -> bool: return menu.is_visible_in_tree() and not Net.is_online())

func _be_the_friend(address: String) -> void:
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	await _write_name("Şükrü")
	Net.join(address, _main.ui.main_menu.name_edit.text, EnetTransport.new())
	if not await _check("odaya girdi, üs açıldı", is_in_hideout, LOAD_LIMIT):
		return
	var me: NetPlayer = Net.players[Net.my_id()]
	await _check("adı görünüyor (%s)" % me.name, func() -> bool: return me.name == "Şükrü")
	await _pack_tools()
	await _play_cards(1, Net.HOST_ID)
	await _pause()
	_done = true
	await _until(func() -> bool: return _may_leave, LOAD_LIMIT)
	_done = false
	await _drive_away()
	if await _check("yola çıkardı, soygun başladı", is_heist_open, LOAD_LIMIT):
		await _play_alone(1)
	_done = true

func _write_name(text: String) -> void:
	var edit := _main.ui.main_menu.name_edit
	await get_tree().process_frame  # menü bu karede uyur, arkasındaki gece hazır olunca kelimeleri çıkar
	await _until(edit.is_visible_in_tree, ANSWER_LIMIT)
	await _click(MOUSE_BUTTON_LEFT, 0.07, edit.get_global_transform_with_canvas() * (edit.size / 2.0))
	await _check("tıklanan ad kutusu yazmaya hazır", edit.is_editing)
	await _type(text)

func _play_alone(turn: int) -> void:
	await _until(func() -> bool: return _nearest_item(turn) != null, ANSWER_LIMIT)  # yollar soygunla birlikte açılır
	var item := _nearest_item(turn)
	await _take(item, "eşyayı aldı")
	await _tap(KEY_G)
	await _check("G ile bıraktı", item.is_free)
	await _wait(0.6)
	await _take(item, "bıraktığını yeniden aldı")
	await _use_slots()
	await _load_van(item)
	await _move_about()
	await _hide(turn)
	await _pause()

func is_in_hideout() -> bool:
	return _main.world != null and not _main.world.is_waiting() and _hub().is_open and _hub().in_hideout()

func is_heist_open() -> bool:
	return _main.world != null and not _main.world.is_waiting() and _hub().is_open and not _hub().in_hideout()

func leave_hideout() -> void:
	_may_leave = true

func is_at_results() -> bool:
	return _main.ui.results.visible

func is_done() -> bool:
	return _done

func report() -> Array:
	for error in _errors.take():
		_problems.append("motor hatası: " + error)
	return [_steps, _problems]

# --- Üste ---

func _shop() -> void:
	var stations := _hub().stations
	var bench: BenchPiece = _find(func(thing: Interactable) -> bool: return thing is BenchPiece and thing.id == UPGRADE)
	var price := HideoutCatalog.upgrade_price(UPGRADE, 0)
	await _go_to(bench, InteractOffer.BUY)
	await _tap(KEY_E, InteractTuning.BUY_TIME + 0.3)
	await _check("E'yi basılı tutup tezgâhtan aldı",
			func() -> bool: return stations.level(UPGRADE) == 1 and stations.money <= SAVINGS - price)

	var hat := (Net.players[Net.my_id()].hat + 1) % ThiefView.HATS.size()
	await _go_to(_find(func(thing: Interactable) -> bool: return thing is HatPiece and thing.hat == hat), InteractOffer.WEAR)
	await _tap(KEY_E)
	await _check("E ile askıdan şapka taktı", func() -> bool: return Net.players[Net.my_id()].hat == hat)

func _throw_darts() -> void:
	var darts := _hub().darts
	await _walk(darts.to_global(Vector3(0.0, 0.0, darts._line + 0.5)), 0.3)
	var bull := func() -> Vector3: return darts.global_position
	await _look_for(bull, InteractOffer.TAKE)
	await _tap(KEY_E)
	await _check("E ile üç ok aldı", func() -> bool: return darts.thrower == Net.my_id() and darts.darts_left() == Darts.DARTS)
	for i in Darts.DARTS:
		await _aim(bull)
		await _click(MOUSE_BUTTON_LEFT)
		await _check("sol tık %d. oku attı" % (i + 1), func() -> bool: return darts.throws.size() == i + 1)
		await _wait(Darts.REST + 0.1)
	await _check("eli kara tahtaya yazıldı", func() -> bool: return darts.best.has(Net.my_id()) and darts.thrower == 0, 5.0)

func _pack_tools() -> void:
	var stations := _hub().stations
	var rack: RackPiece = _find(func(thing: Interactable) -> bool: return thing is RackPiece and thing.tag == TOOL)
	await _go_to(rack, InteractOffer.PACK)
	await _tap(KEY_E)
	await _check("E ile raftan alet aldı", func() -> bool: return stations.tools == [TOOL])
	var packed: PackedPiece = _find(func(thing: Interactable) -> bool: return thing is PackedPiece and thing.index == 0)
	await _go_to(packed, InteractOffer.PUT_BACK)
	await _tap(KEY_E)
	await _check("E ile geri koydu", func() -> bool: return stations.tools.is_empty())

## Yan yana oturup pişti oynarlar, ikisi de birer kâğıt atınca kalkar.
func _play_cards(chair: int, friend: int) -> void:
	var seats := _hub().seats
	var cards := _main.ui.hud.cards
	var me := Net.my_id()
	await _go_to(_hub().thing(StringName("seat:%d" % chair)), InteractOffer.SIT)
	await _tap(KEY_E)
	await _check("E ile masaya oturdu", func() -> bool: return seats.chair_of(me) == chair and cards.is_visible_in_tree())
	await _check("arkadaşı da oturdu", func() -> bool: return seats.is_seated(friend), LOAD_LIMIT)
	if chair == 0:
		await _wait(1.0)
		await _click_card(cards)
	await _check("tıklayınca oyun başladı", cards.is_playing, ANSWER_LIMIT + 2.0)
	if await _check("kâğıtta sıra geldi", cards.my_turn, TURN_LIMIT):
		var before := cards.choices().size()
		await _click_card(cards)
		await _check("tıkladığı kâğıdı attı", func() -> bool: return cards.table.view.counts[cards.table.view.me] == before - 1)
	await _wait(1.0)
	await _tap(KEY_E)
	await _check("E ile masadan kalktı", func() -> bool: return not seats.is_seated(me) and _me()._can_move())

## İlk seçeneğe ya da eldeki ilk kâğıda tıklar.
func _click_card(cards: CardScreen) -> void:
	if cards.rects():
		await _click(MOUSE_BUTTON_LEFT, 0.07, cards.get_global_transform_with_canvas() * cards.rects()[0].get_center())

func _drive_away() -> void:
	await _go_to(_hub().thing(&"van_door"), InteractOffer.DEPART)
	await _tap(KEY_E, InteractTuning.END_DAY_TIME + 0.3)

# --- İşler ---

func _find(fits: Callable) -> Interactable:
	return _hub()._things.values().filter(fits)[0]

## Yanına yürüyüp ipucu çıkana kadar bakar.
func _go_to(thing: Interactable, action: StringName) -> void:
	await _walk(thing.global_position)
	await _look_for(func() -> Vector3:
		var offer := thing.offer(_me(), 5.0)
		return offer.aim_at if offer else thing.global_position + Vector3.UP * 0.3, action)

func _nearest_item(turn: int) -> GameItem:
	var best: GameItem = null
	var least := INF
	for item in _hub().items.all():
		if item.item_id >= MILK or item.item_id % 2 != turn or item.large or not item.is_free() \
				or item.grab_point().y > item.marker.floor_y + _me().reach() * 0.9:
			continue
		var far := _path_length(item.global_position)
		if far < least:
			least = far
			best = item
	return best

func _take(item: GameItem, what: String) -> void:
	await _walk(item.global_position)
	await _look_for(func() -> Vector3: return item.global_transform * Vector3(0.0, item.size.y * 0.5, 0.0), InteractOffer.TAKE)
	await _tap(KEY_E)
	await _check("E ile %s (%s, ipucu %s)" % [what, item.tag, _offer], func() -> bool: return item.holder == Net.my_id())

func _use_slots() -> void:
	var items := _hub().items
	var me := Net.my_id()
	await _tap(KEY_3)
	await _check("3 ile üçüncü cep", func() -> bool: return items.active_slot(me) == 2)
	await _click(MOUSE_BUTTON_WHEEL_DOWN)
	await _check("tekerlekle sonraki cep", func() -> bool: return items.active_slot(me) == 3)
	await _click(MOUSE_BUTTON_WHEEL_UP)
	await _check("tekerlekle önceki cep", func() -> bool: return items.active_slot(me) == 2)

func _load_van(item: GameItem) -> void:
	var zone: Node3D = get_tree().get_first_node_in_group(&"level_extraction").get_child(0)
	await _walk(zone.global_position)
	await _look_for(func() -> Vector3: return zone.global_position + Vector3.UP, InteractOffer.LOAD)
	await _tap(KEY_E)
	await _check("E ile arabaya yükledi", func() -> bool: return item.state == GameItem.State.SECURED)

func _move_about() -> void:
	var body := _me()
	_key(KEY_W, true)
	_key(KEY_SHIFT, true)
	await _check("Shift ile koştu", func() -> bool: return body.gait == MovementRules.Gait.RUN)
	_key(KEY_SHIFT, false)
	_key(KEY_C, true)
	await _check("C ile ayakta sessiz yürüdü", func() -> bool: return body.gait == MovementRules.Gait.SNEAK and not body.is_bent())
	_key(KEY_C, false)
	_key(KEY_W, false)
	await _wait(0.5)
	_key(KEY_CTRL, true)
	await _check("Ctrl ile çömeldi", func() -> bool: return body.gait == MovementRules.Gait.CROUCH)
	_key(KEY_CTRL, false)
	await _wait(0.5)
	_key(KEY_SPACE, true)
	await _check("boşlukla zıpladı", func() -> bool: return not body.is_on_floor())
	_key(KEY_SPACE, false)
	_seen.clear()
	_key(KEY_H, true)
	await _check("H ile mırıldandı", func() -> bool: return _seen.has(&"humming_changed"))
	_key(KEY_H, false)
	_seen.clear()
	await _tap(KEY_T)
	await _check("T ile hareket çekti", func() -> bool: return _seen.has(&"player_emoted"))

func _hide(turn: int) -> void:
	var spots: Array[Interactable] = _hub()._things.values().filter(
			func(thing: Interactable) -> bool: return thing is HideSpot and thing.has_door() and thing.max_height > _me().body_height)
	spots.sort_custom(func(a: HideSpot, b: HideSpot) -> bool: return _path_length(a.doorstep(0.35)) < _path_length(b.doorstep(0.35)))
	var spot: HideSpot = spots[turn]
	var hiding := _hub().hiding
	await _walk(spot.doorstep(0.35))
	var offer := spot.offer(_me())
	await _look_for(func() -> Vector3: return offer.aim_at if offer else spot.global_position + Vector3.UP, InteractOffer.HIDE)
	await _tap(KEY_E)
	await _check("E ile saklandı", func() -> bool: return hiding.is_hidden(Net.my_id()))
	await _wait(0.6)
	_key(KEY_W, true)
	await _check("W ile kapağı araladı", func() -> bool: return spot.state & HideSpot.AJAR != 0)
	_key(KEY_W, false)
	await _wait(0.3)
	_key(KEY_SPACE, true)
	await _check("boşlukla nefesini tuttu", func() -> bool: return spot.state & HideSpot.HOLDING != 0)
	_key(KEY_SPACE, false)
	await _wait(0.3)
	await _tap(KEY_E)
	await _check("E ile çıktı", func() -> bool: return not hiding.is_hidden(Net.my_id()))
	await _wait(0.6)

func _pause() -> void:
	await _tap(KEY_ESCAPE)
	await _check("Esc ile durdu", func() -> bool: return _main.ui.pause.visible and not _rig().controls_enabled)
	await _choose(_main.ui.pause, &"MENU_RESUME")
	await _check("oyuna döndü", func() -> bool: return not _main.ui.pause.visible and _rig().controls_enabled)

func _play_with(friend: PlayerBody) -> void:
	var chest := func() -> Vector3: return friend.global_position + Vector3.UP * friend.body_height * 0.6
	await _walk(friend.global_position, 1.2)
	await _aim(chest)
	_seen.clear()
	_click(MOUSE_BUTTON_RIGHT, 1.0)
	await _check("sağ tuşla boy verdi", func() -> bool: return Net.height_of(friend.peer_id) > Tuning.HEIGHT_BASE + 0.1)
	await _check("tuşu bırakınca durdu", func() -> bool: return _seen.has(&"height_flow_stopped"))
	await _tap(KEY_1)
	await _aim(chest)
	await _click(MOUSE_BUTTON_LEFT)
	await _check("boş elle sol tuş itti", func() -> bool: return _seen.has(&"player_shoved"))

## Hedefi toplamak uzun sürer, dolmuş sayılır.
func _end_the_day() -> void:
	var state := (_main.world.get_node(^"Director") as GameDirector).state
	state.total = state.quota()
	EventBus.loot_total_changed.emit(state.total, state.quota())
	await _go_to(_hub().thing(&"van_door"), InteractOffer.END_DAY)
	await _tap(KEY_E, InteractTuning.END_DAY_TIME + 0.3)

# --- Klavye ve fare ---

func _key(code: Key, on: bool, letter := 0) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.unicode = letter
	event.pressed = on
	Input.parse_input_event(event)

func _tap(code: Key, hold := 0.07, letter := 0) -> void:
	_key(code, true, letter)
	await _wait(hold)
	_key(code, false, letter)
	await _wait(0.05)

## Yazıyı yazar, Enter'a basar.
func _type(text: String) -> void:
	for letter in text:
		await _tap(KEY_NONE, 0.0, letter.unicode_at(0))
	await _tap(KEY_ENTER)

func _click(button: MouseButton, hold := 0.07, at := get_viewport().get_visible_rect().get_center()) -> void:
	for on: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = on
		event.position = at
		Input.parse_input_event(event)
		await _wait(hold)

## Menüde sağ okla kelimeye gelip Enter'a basar.
func _choose(screen: MenuScreen, item: StringName) -> void:
	await _until(func() -> bool: return screen.visible and not screen.menu.selected().is_empty(), ANSWER_LIMIT)
	for i in 8:
		if screen.menu.selected() == item:
			break
		await _tap(KEY_RIGHT)
	if screen.menu.selected() == item:
		await _tap(KEY_ENTER)
	else:
		_problems.append("menüde bulunamadı: %s" % item)

## Kamerayı hedefe çevirir, kalan açıyı (derece) döndürür. Ekransız çalışan oyun fareyi yakalayamaz; bu yüzden
## hareket olay olarak değil, olayın çağırdığı fonksiyonla verilir.
func _turn_to(at: Vector3, level := false) -> float:
	var to := at - _rig().camera.global_position
	var look := _rig().look_direction()
	var yaw := angle_difference(atan2(-look.x, -look.z), atan2(-to.x, -to.z))
	var pitch := (0.0 if level else atan2(to.y, Vector2(to.x, to.z).length())) - asin(clampf(look.y, -1.0, 1.0))
	_rig()._add_look(Vector2(_rig()._turn_left - yaw, -pitch) * 0.5)
	return rad_to_deg(maxf(absf(yaw), absf(pitch)))

func _aim(at: Callable) -> void:
	var limit := Time.get_ticks_msec() + ANSWER_LIMIT * 1000.0
	while _turn_to(at.call()) > 1.0 and Time.get_ticks_msec() < limit:
		await get_tree().process_frame

## Baktığı şeyin ipucu çıkana kadar ona sokulur.
func _look_for(at: Callable, action: StringName) -> void:
	await _aim(at)
	if not await _until(func() -> bool: return _offer[0] == action, 0.3):
		_key(KEY_W, true)
		await _until(func() -> bool:
			_turn_to(at.call())
			return _offer[0] == action, ANSWER_LIMIT)
		_key(KEY_W, false)
		await _aim(at)
	if _offer != [action, &""]:
		_problems.append("beklenen ipucu %s, ekrandaki %s" % [action, _offer])

## W basılı, dönerek yürür; önüne kapalı kapı çıkarsa açar, takılırsa yana kayıp zıplar.
func _walk(goal: Vector3, near := 0.6) -> void:
	var body := _me()
	var path := _path_to(goal)
	var corner := 1
	var limit := Time.get_ticks_msec() + WALK_LIMIT * 1000.0
	var last := body.global_position
	var since := 0.0
	var side := KEY_A
	while corner < path.size() and Time.get_ticks_msec() < limit:
		if InteractRules.flat_distance(path[corner], body.global_position) < (near if corner == path.size() - 1 else CORNER):
			corner += 1
			continue
		_key(KEY_W, _turn_to(path[corner], true) < 60.0)
		if _offer == [InteractOffer.OPEN, &""] and since > 0.3:
			await _tap(KEY_E)
			await _wait(0.4)
			since = 0.0
		await get_tree().process_frame
		since += get_process_delta_time()
		if since > STUCK_AFTER:
			if body.global_position.distance_to(last) < CORNER:
				_key(KEY_W, false)
				await _tap(side, 0.45)
				side = KEY_D if side == KEY_A else KEY_A
				_key(KEY_W, true)
				await _tap(KEY_SPACE)
				path = _path_to(goal)
				corner = 1
			last = body.global_position
			since = 0.0
	_key(KEY_W, false)

func _path_to(goal: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_me().get_world_3d().navigation_map, _me().global_position, goal, true)

func _path_length(goal: Vector3) -> float:
	var path := _path_to(goal)
	if path.is_empty() or InteractRules.flat_distance(path[-1], goal) > STEP_CLOSER:
		return INF
	var out := 0.0
	for i in range(1, path.size()):
		out += path[i].distance_to(path[i - 1])
	return out

# --- Yardımcılar ---

func _hub() -> Interaction:
	return _main.world.get_node(^"Interaction")

func _me() -> PlayerBody:
	return _main.world.players.local_body()

func _rig() -> PlayerRig:
	return _main.world.rig()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func _until_there(friend: int, question: StringName) -> void:
	var end := Time.get_ticks_msec() + LOAD_LIMIT * 1000.0
	while Time.get_ticks_msec() < end:
		if await _link.ask(friend, question) == true:
			return
		await _wait(0.2)
	_problems.append("arkadaşta olmadı: %s" % question)

func _check(what: String, condition: Callable, seconds := ANSWER_LIMIT) -> bool:
	_steps += 1
	var fine := await _until(condition, seconds)
	if not fine:
		_problems.append("olmadı: " + what)
	return fine
