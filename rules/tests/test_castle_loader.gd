extends TestCase
## Üs ve şato geçişi: gün değişince yeni şato, herkes yükleyince soygun.

const ROOM := "res://levels/small_room.tscn"
const Phase := EventBus.Phase

## Süreç numarası adda durur: yan yana çalışan iki test takımı aynı kaydı kullanmasın.
var save_path := "user://test_castles_save_%d.json" % OS.get_process_id()

var ready_days: Array[int] = []
var phases: Array[Phase] = []
var toasts: Array[StringName] = []


func before_each() -> void:
	_clean()
	EventBus.castle_ready.connect(func(day: int) -> void: ready_days.append(day))
	EventBus.phase_changed.connect(func(phase: Phase, _day: int) -> void: phases.append(phase))
	EventBus.toast_requested.connect(func(key: StringName) -> void: toasts.append(key))


func after_each() -> void:
	_clean()


func _loader(parent: Node) -> CastleLoader:
	var l := CastleLoader.new()
	l.name = "Castles"
	l.scene_for_day = func(_day: int) -> String: return ROOM
	parent.add_child(l)
	return l


func _director(parent: Node, castles: CastleLoader) -> GameDirector:
	var d := GameDirector.new()
	d.name = "GameDirector"
	d.save_path = save_path
	d.castles = castles
	d.travel_time = 0.5
	parent.add_child(d)
	return d


func test_new_day_brings_new_castle() -> void:
	var l := _loader(self)
	EventBus.phase_changed.emit(Phase.LOBBY, 1)
	var first := l.castle
	check("şato hemen sahnede", first != null and first.is_inside_tree() and first.day == 1)
	check("hazır olmadan hazır demez", not l.is_loaded(1) and ready_days.is_empty())
	check("yüklenince duyurur", await _until(func() -> bool: return ready_days == [1]) and l.is_loaded(1))
	EventBus.phase_changed.emit(Phase.HEIST, 1)
	EventBus.phase_changed.emit(Phase.RESULTS, 1)
	check("gün içinde şato değişmez", l.castle == first)
	EventBus.phase_changed.emit(Phase.LOBBY, 2)
	check("ertesi gün yeni şato", l.castle != first and l.castle.day == 2 and not l.is_loaded(1))
	check("eski şato sahneden çıktı", l.get_child_count() == 1)
	check("yeni gün duyurulur", await _until(func() -> bool: return ready_days == [1, 2]))
	check("eski şato silindi", not is_instance_valid(first))
	var second := l.castle
	EventBus.phase_changed.emit(Phase.LOBBY, 2)
	check("aynı güne dönünce şato baştan kurulur", l.castle != second)


## Host soygunu "loaded" haberiyle başlatır; castle_ready'de istenen yerleşme ondan önce yola çıkmış olmalı.
func test_loaded_is_announced_after_castle_ready() -> void:
	var l := _loader(self)
	var order: Array[StringName] = []
	EventBus.castle_ready.connect(func(_day: int) -> void: order.append(&"castle_ready"))
	l.loaded.connect(func(_day: int) -> void: order.append(&"loaded"))
	EventBus.phase_changed.emit(Phase.LOBBY, 1)
	await _until(func() -> bool: return order.size() == 2)
	equal("sıra", order, [&"castle_ready", &"loaded"] as Array[StringName])


## Kendi sahnemizle değil, gerçek şato listesiyle.
func test_real_castles_load() -> void:
	var l := CastleLoader.new()
	add_child(l)
	for day in [1, 2, 10, 11]:
		EventBus.phase_changed.emit(Phase.LOBBY, day)
		check("%d. günün şatosu yüklenir" % day, await _until(func() -> bool: return l.is_loaded(day)))
		equal("%d. günün şatosu doğru sahne" % day, l.castle.scene_file_path, CastleList.scene_for_day(day))


## Hedef ile şatodaki ganimet birlikte büyümeli: gün kazanılabilir, ama boy aktarmadan kazanılamaz.
func test_every_day_can_be_won() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = load(CastleList.scene_for_day(day)).instantiate()
		castle.day = day
		add_child(castle)
		var total := 0
		var easy := 0
		for m in castle.markers(LevelMarker.Kind.LOOT):
			total += m.value
			if not m.needs_transfer():
				easy += m.value
		check("%d. gün ganimet yetersiz: %d" % [day, total], total >= Castles.loot_total(day) * 0.95)
		check("%d. gün boy aktarmadan kazanılıyor: %d" % [day, easy], easy <= DayRules.quota(day) * CastleTuning.LOOT_EASY_MAX)
		castle.free()


## Raflar kişi sayısına göre: yeni şato doğru yükseklikle kurulur, kurulu şato sayı değişince uyar.
func test_castle_fits_crew() -> void:
	var l := CastleLoader.new()
	add_child(l)
	var highest := func() -> float:
		return l.castle.markers(LevelMarker.Kind.LOOT).map(func(m: LevelMarker) -> float: return m.position.y).max()
	EventBus.crew_size_changed.emit(5)
	EventBus.phase_changed.emit(Phase.LOBBY, 1)
	var five: float = highest.call()
	equal("beş kişilik şato", l.castle.players, 5)
	EventBus.crew_size_changed.emit(2)
	var two: float = highest.call()
	check("sayı düşünce raflar iner", l.castle.players == 2 and two < five - 1.0)
	EventBus.phase_changed.emit(Phase.LOBBY, 2)
	equal("ertesi günün şatosu son sayıyla kurulur", l.castle.players, 2)


func test_late_joiner_loads_during_heist() -> void:
	var l := _loader(self)
	EventBus.phase_changed.emit(Phase.HEIST, 3)
	check("soygunda katılan günün şatosunu yükler", l.castle != null and l.castle.day == 3)


## Yüklenmesi bitmeden gün değişirse yalnızca sonuncusu duyurulur.
func test_quick_day_change() -> void:
	var l := _loader(self)
	EventBus.phase_changed.emit(Phase.LOBBY, 1)
	EventBus.phase_changed.emit(Phase.LOBBY, 2)
	check("son şato hazır", await _until(func() -> bool: return l.is_loaded(2)))
	await frames(30)
	equal("tek duyuru", ready_days, [2] as Array[int])


func test_solo_start_waits_for_castle() -> void:
	var d := _director(self, _loader(self))
	check("lobi açıldı", await _until(func() -> bool: return phases == [Phase.LOBBY]))
	EventBus.phase_advance_requested.emit()
	check("şato yüklenmeden başlamaz", d.state.phase == Phase.LOBBY and toasts == [&"TOAST_STILL_LOADING"])
	await d.castles.loaded
	EventBus.phase_advance_requested.emit()
	check("yüklenince başlar", d.state.phase == Phase.HEIST)
	EventBus.player_caught.emit(1)
	EventBus.phase_advance_requested.emit()
	EventBus.phase_advance_requested.emit()
	check("1. günü kaybedince de yeniden yükleme beklenir", d.state.phase == Phase.LOBBY and toasts.size() == 2)


## Yükleyici yolda da şatoyu kurduktan sonra da birkaç kare bekler; o sırada odadan çıkılabilir.
func test_leaving_the_room_on_the_road() -> void:
	for built: bool in [false, true]:
		var l := _loader(self)
		EventBus.phase_changed.emit(Phase.TRAVEL, 1)
		if built:
			await _until(func() -> bool: return l.is_loaded(1))
		else:
			await process_frames(1)
		l.loaded.connect(func(_day: int) -> void: check("odadan çıkana haber gelmez", false))
		remove_child(l)
		await process_frames(10)
		equal("çıkınca şato kurulmaz", ready_days.size(), int(built))
		l.free()


## Aynı süreçte gerçek ENet ile bir host, bir istemci; her birinin kendi 3B dünyası var. Boş portu işletim sistemi seçer.
func _open_sides() -> Array[SubViewport]:
	var sides: Array[SubViewport] = []
	var port := 0
	for side: String in ["Host", "Client"]:
		var view := SubViewport.new()
		view.name = side
		view.own_world_3d = true
		add_child(view)
		get_tree().set_multiplayer(SceneMultiplayer.new(), view.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(port) if side == "Host" else peer.create_client("127.0.0.1", port)
		check("%s bağlantısı kuruldu" % side, error == OK)
		port = peer.host.get_local_port()
		view.multiplayer.multiplayer_peer = peer
		sides.append(view)
	var client_id := sides[1].multiplayer.get_unique_id()
	check("istemci bağlandı", await _until(func() -> bool: return client_id in sides[0].multiplayer.get_peers()))
	return sides


func _close_sides(sides: Array[SubViewport]) -> void:
	for view in sides:
		view.multiplayer.multiplayer_peer.close()
		view.multiplayer.multiplayer_peer = null


func test_start_waits_for_every_player() -> void:
	var sides := await _open_sides()
	var host := _director(sides[0], _loader(sides[0]))
	var client := _director(sides[1], _loader(sides[1]))
	EventBus.phase_changed.disconnect(client.castles._on_phase_changed)  # istemci geç yüklesin
	await _until(func() -> bool: return host.castles.is_loaded(1))
	EventBus.phase_advance_requested.emit()
	check("istemci yüklemeden başlamaz", host.state.phase == Phase.LOBBY and toasts == [&"TOAST_STILL_LOADING"])
	client.castles._on_phase_changed(Phase.LOBBY, 1)
	check("istemcinin haberi host'a ulaşır", await _until(func() -> bool: return host._everyone_loaded()))
	EventBus.phase_advance_requested.emit()
	check("herkes yükleyince başlar", host.state.phase == Phase.HEIST)
	check("istemci kendi günü yürütmez", client.state.phase == Phase.LOBBY)
	_close_sides(sides)


## Host her gece yeni sayı seçer, şato onunla kurulur ve sayı soygun boyunca değişmez.
func test_every_night_has_its_own_number() -> void:
	SaveStore.new(save_path).write({ "day": 1, "run_total": 0, "best_day": 1 })
	var rolled: Array[int] = []
	var stars: Array[StringName] = []
	EventBus.night_rolled.connect(func(night_seed: int) -> void: rolled.append(night_seed))
	EventBus.night_star_chosen.connect(func(tag: StringName) -> void: stars.append(tag))
	var l := CastleLoader.new()
	l.name = "Castles"
	l.hideout_scene = CastleList.HIDEOUT
	add_child(l)
	var d := _director(self, l)
	var nights: Array[int] = []
	for night in 2:
		await _until(func() -> bool: return l.is_loaded(Castles.HIDEOUT))
		equal("üste gözde yok", stars.back(), &"")
		EventBus.phase_advance_requested.emit()
		check("soygun başlar", await _until(func() -> bool: return d.state.phase == Phase.HEIST))
		equal("şato son sayıyla kuruldu", l.castle.night_seed, rolled.back())
		check("gözde duyuruldu", stars.back() != &"" and stars.back() == l.castle.star())
		nights.append(l.castle.night_seed)
		EventBus.player_caught.emit(1)
		equal("soygunda ve sonuçta sayı değişmez", rolled.back(), nights.back())
		EventBus.phase_advance_requested.emit()
	check("iki gecenin sayısı ayrı ve sıfır değil", nights[0] != nights[1] and 0 not in rolled)


## Üs varsa lobide üs kurulur; şato ancak yola çıkınca kurulur ve soygun kendiliğinden başlar.
func test_travel_from_hideout() -> void:
	SaveStore.new(save_path).write({ "day": 2, "run_total": 0, "best_day": 2 })
	var l := _loader(self)
	l.hideout_scene = ROOM
	var d := _director(self, l)
	check("lobide üs kurulur", await _until(func() -> bool: return l.is_loaded(Castles.HIDEOUT)) and phases == [Phase.LOBBY])
	EventBus.hideout_castle_requested.emit(1)
	EventBus.phase_advance_requested.emit()
	var departed := Time.get_ticks_msec()
	check("yola çıkılır, üs yol ekranı çizilene kadar durur", phases == [Phase.LOBBY, Phase.TRAVEL] and l.day == Castles.HIDEOUT)
	EventBus.phase_advance_requested.emit()
	equal("yolda başlat düğmesi işlemez", d.state.phase, Phase.TRAVEL)
	check("şato kurulunca soygun başlar", await _until(func() -> bool: return d.state.phase == Phase.HEIST))
	check("hızlı bilgisayarda da yol ekranı görünür", Time.get_ticks_msec() - departed >= 500)
	check("süre yolda işlemedi", d.state.time_left > Tuning.HEIST_TIME - 1.0 and l.is_loaded(1))
	EventBus.player_caught.emit(1)
	EventBus.phase_advance_requested.emit()
	check("sonuçtan sonra üsse dönülür", await _until(func() -> bool: return l.is_loaded(Castles.HIDEOUT)))
	equal("kurulanlar sırasıyla", ready_days, [Castles.HIDEOUT, 1, Castles.HIDEOUT] as Array[int])


func test_travel_waits_for_every_player() -> void:
	var sides := await _open_sides()
	var loaders: Array[CastleLoader] = []
	for view in sides:
		loaders.append(_loader(view))
		loaders[-1].hideout_scene = ROOM
	var host := _director(sides[0], loaders[0])
	_director(sides[1], loaders[1]).set_physics_process(false)  # bağlantısı kopunca kendini host sanmasın
	EventBus.phase_changed.disconnect(loaders[1]._on_phase_changed)  # istemci yolda takılsın
	await _until(func() -> bool: return loaders[0].is_loaded(Castles.HIDEOUT))
	EventBus.phase_advance_requested.emit()
	await _until(func() -> bool: return loaders[0].is_loaded(1))
	await frames(10)
	equal("şatoyu kurmayan beklenir", host.state.phase, Phase.TRAVEL)
	loaders[1]._on_phase_changed(Phase.TRAVEL, 1)
	check("o da kurunca başlar", await _until(func() -> bool: return host.state.phase == Phase.HEIST))
	EventBus.player_caught.emit(1)
	EventBus.player_caught.emit(sides[1].multiplayer.get_unique_id())
	EventBus.phase_advance_requested.emit()
	EventBus.phase_advance_requested.emit()
	await _until(func() -> bool: return loaders[0].is_loaded(1))
	equal("ertesi gece de beklenir", host.state.phase, Phase.TRAVEL)
	sides[1].multiplayer.multiplayer_peer.close()
	check("yolda takılan ayrılınca kalanlar başlar", await _until(func() -> bool: return host.state.phase == Phase.HEIST))
	_close_sides(sides)


## Yola çıkar çıkmaz oda kapanıp yeniden kurulursa bekleyen şato üssün üstüne yüklenmez.
func test_travel_is_cancelled_by_a_new_day() -> void:
	var l := _loader(self)
	l.hideout_scene = ROOM
	l._on_phase_changed(Phase.TRAVEL, 1)
	l._on_phase_changed(Phase.LOBBY, 1)
	await _until(func() -> bool: return l.is_loaded(Castles.HIDEOUT))
	await process_frames(CastleLoader.FRAMES_TO_DRAW_TRAVEL + 2)
	equal("yalnızca üs kurulur", ready_days, [Castles.HIDEOUT] as Array[int])


func _until(condition: Callable) -> bool:
	for i in 300:
		if condition.call():
			return true
		await get_tree().physics_frame
	return false


func _clean() -> void:
	for suffix: String in ["", ".tmp", ".bad"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(save_path + suffix)
