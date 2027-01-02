extends TestCase
## Gün akışı, sayaç, kayıt ve iki oyunculu ağ. Çalıştırma: tests/run.sh rules

const Phase := EventBus.Phase
## Sayılar tuning.gd'den okunur; denge değişince testler bozulmaz.
var quota := DayRules.quota(1)

## Süreç numarası adda durur: yan yana çalışan iki test takımı aynı kaydı kullanmasın.
var save_path := "user://test_rules_save_%d.json" % OS.get_process_id()

var log: Array[String] = []
var meters: Array[float] = []
var times: Array[int] = []
var loot: Array = []
var crews: Array[int] = []
var sleeps: Array[int] = []


func before_each() -> void:
	_clean()
	EventBus.phase_changed.connect(func(p: Phase, d: int) -> void: log.append("%s %d" % [Phase.keys()[p], d]))
	EventBus.toast_requested.connect(func(key: StringName) -> void: log.append(key))
	EventBus.noise_meter_changed.connect(func(v: float) -> void: meters.append(v))
	EventBus.heist_time_changed.connect(func(t: int) -> void: times.append(t))
	EventBus.crew_size_changed.connect(func(players: int) -> void:
		crews.append(players)
		log.append("CREW %d" % players))
	EventBus.loot_total_changed.connect(func(t: int, q: int) -> void: loot.append([t, q]))
	EventBus.owner_sleep_changed.connect(func(wakings: int) -> void: sleeps.append(wakings))


func after_each() -> void:
	_clean()


func test_day_flow() -> void:
	var s := RunState.new()
	check("lobide eşya sayılmaz", not s.secure_item(1, 100))
	check("lobide süre işlemez", not s.tick(9999.0) and s.phase == Phase.LOBBY)
	s.advance()
	check("soygun başlar", s.phase == Phase.HEIST and s.time_left == Tuning.HEIST_TIME)
	check("hedefsiz erken bitmez", not s.advance() and s.phase == Phase.HEIST)
	check("eşya sayılır", s.secure_item(1, 10) and s.total == 10)
	check("aynı eşya iki kez sayılmaz", not s.secure_item(1, 10) and s.total == 10)
	check("değersiz eşya sayılmaz", not s.secure_item(2, -50) and s.total == 10)
	s.secure_item(3, quota - 10)
	check("tam hedef yeter", s.quota_met())
	check("süre bitmeden gün bitmez", not s.tick(Tuning.HEIST_TIME - 1.0))
	check("süre bitince başarı", s.tick(1.0) and s.phase == Phase.RESULTS and s.run_total == quota)
	check("sonuçta eşya sayılmaz", not s.secure_item(4, 100))
	s.advance()
	check("ertesi gün, hedef artar, toplam sıfır", s.day == 2 and s.phase == Phase.LOBBY and s.total == 0 and s.quota() > quota)
	s.advance()
	check("eşya kimliği ertesi gün yeniden sayılır", s.secure_item(1, s.quota() - 1))
	s.tick(Tuning.HEIST_TIME)
	check("1 eksikle oyun biter", s.phase == Phase.GAME_OVER)
	s.advance()
	check("kaybeden aynı şatoda kalır, açılan kapanmaz", s.day == 2 and s.run_total == quota and s.best_day == 2)
	s.advance()
	s.secure_item(1, s.quota())
	check("hedefe ulaşınca erken bitirilir", s.advance() and s.phase == Phase.RESULTS)


func _win(s: RunState) -> void:
	s.advance()
	s.secure_item(1, s.quota())
	s.advance()


func test_all_days_to_victory() -> void:
	var s := RunState.new()
	var expected := 0
	for day in range(1, Castles.count() + 1):
		equal("sıradaki gün", s.day, day)
		expected += s.quota()
		_win(s)
		if day < Castles.count():
			check("%d. gün kazanılır" % day, s.phase == Phase.RESULTS)
			s.advance()
	check("son şatodan sonra zafer", s.phase == Phase.VICTORY and s.run_total == expected)
	s.advance()
	check("zaferden sonra ilk şato seçili, hepsi açık", s.phase == Phase.LOBBY and s.day == 1 and s.last_open() == Castles.count())
	check("son şato da artık soyulmuş sayılır", s.choose_castle(Castles.count()) and s.is_robbed())
	equal("kayıttaki gün son şatoyu aşmaz", RunState.from_save({ "day": 40 }).day, Castles.count())


func test_choosing_a_castle() -> void:
	var s := RunState.from_save({ "day": 3, "run_total": 0, "best_day": 3 })
	check("sıradaki kapalı", not s.choose_castle(4) and s.day == 3)
	check("0 ve eksi gün yok", not s.choose_castle(0) and not s.choose_castle(-1))
	check("sıradaki şato soyulmamış", not s.is_robbed())
	check("eskisi seçilir", s.choose_castle(1) and s.quota() == quota and s.is_robbed())
	check("aynısı değişiklik değildir", not s.choose_castle(1))
	check("yola çıkılır", s.depart() and s.phase == Phase.TRAVEL and not s.depart())
	check("yolda şato değişmez", not s.choose_castle(2))
	s.set_player_count(2)
	equal("yolda katılan da ayrılan da hedefi değiştirir", s.quota(), DayRules.quota(1, 2))
	s.advance()
	check("varınca soygun başlar", s.phase == Phase.HEIST and s.time_left == Tuning.HEIST_TIME)
	check("soygunda şato değişmez", not s.choose_castle(2))
	s.secure_item(1, s.quota())
	s.advance()
	s.advance()
	check("eski şatoyu geçmek yeni şato açmaz, geçilmemiş olan seçili gelir", s.day == 3 and s.best_day == 3)


func test_quota_follows_player_count() -> void:
	var s := RunState.new()
	check("lobide kişi sayısıyla değişir", s.set_player_count(3) and s.quota() == DayRules.quota(1, 3))
	check("aynı sayı değişiklik değildir", not s.set_player_count(3))
	s.advance()
	check("soygunda katılan artırmaz", not s.set_player_count(4) and s.quota() == DayRules.quota(1, 3))
	equal("soygunda katılan rafları yükseltmez", s.crew, 3)
	check("ayrılan düşürür", s.set_player_count(2) and s.quota() == DayRules.quota(1, 2))
	equal("ayrılınca raflar iner", s.crew, 2)
	check("dönen eski hedefi getirir", s.set_player_count(3) and s.quota() == DayRules.quota(1, 3))
	equal("dönünce raflar yükselmez", s.crew, 2)
	s.secure_item(1, s.quota())
	s.advance()
	check("sonuç ekranında değişmez", not s.set_player_count(5) and s.quota_met())
	s.advance()
	equal("ertesi gün yeni sayıyla başlar", s.quota(), DayRules.quota(2, 5))
	equal("ertesi gün raflar da yeni sayıya göre", s.crew, 5)
	s.set_player_count(2)
	equal("lobide raflar iner", s.crew, 2)
	s.set_player_count(4)
	equal("lobide raflar yükselir", s.crew, 4)


func test_jail() -> void:
	var s := RunState.new()
	s.advance()
	s.jail(1)
	check("biri zindandayken sürer", not s.end_if_all_jailed([1, 2]))
	s.free_player(1)
	s.jail(2)
	check("kurtarılan sayılmaz", not s.end_if_all_jailed([1, 2]))
	s.move_player(2, 9)
	s.move_player(5, 6)
	s.jail(1)
	check("dönen oyuncu zindanda kalır, serbest olan serbest döner", s._jailed.has_all([1, 9]) and s._jailed.size() == 2)
	s.move_player(9, 2)
	check("oyuncu listesi boşken bitmez", not s.end_if_all_jailed([]))
	check("herkes zindanda, gün biter", s.end_if_all_jailed([1, 2]) and s.phase == Phase.GAME_OVER)
	s.advance()
	s.advance()
	check("ertesi soygunda zindan boş", not s.end_if_all_jailed([1, 2]))


## Saniyede hz kez ölçülen konuşmayla sayacın dolma süresi.
func _voice_fill_time(loudness: float, hz: int) -> float:
	var m := NoiseMeter.new()
	for frame in 60 * 120:
		if frame % (60 / hz) == 0:
			m.add(loudness, EventBus.NoiseKind.VOICE, 1)
		if m.tick(1.0 / 60.0):
			return frame / 60.0
	return INF


func test_meter() -> void:
	var m := NoiseMeter.new()
	m.add(10.0, EventBus.NoiseKind.ITEM, 1)
	m.add(10.0, EventBus.NoiseKind.STEP, 1)
	m.tick(0.0)
	check("aynı karedeki gürültüler toplanır", is_equal_approx(m.value, 20.0))
	m.tick(2.0)
	check("sessizlikte azalır", is_equal_approx(m.value, 20.0 - 2.0 * NoiseRules.meter_decay(Tuning.MAX_PLAYERS)))
	m.tick(100.0)
	check("sıfırın altına inmez", m.value == 0.0)
	m.add(Tuning.METER_MAX * 5.0, EventBus.NoiseKind.ITEM, 1)
	check("dolduğunu bir kez bildirir", m.tick(0.1) and not m.tick(0.1))
	m.tick(60.0)
	check("dolunca kilitli kalır", m.is_full())
	m.reset()
	m.tick(0.1)
	check("sıfırlanır", m.value == 0.0)
	var slow := _voice_fill_time(Tuning.VOICE_SHOUT, 1)
	var fast := _voice_fill_time(Tuning.VOICE_SHOUT, 20)
	print("bağırınca dolma: saniyede 1 ölçüm %.1f sn, 20 ölçüm %.1f sn" % [slow, fast])
	var expected := Tuning.METER_MAX / (Tuning.VOICE_SHOUT - NoiseRules.meter_decay(Tuning.MAX_PLAYERS))
	check("bağırma hesaplanan sürede doldurur", absf(slow - expected) < expected * 0.1)
	check("ölçüm sıklığı sonucu değiştirmez", absf(slow - fast) < expected * 0.15)
	m.add(1.0, EventBus.NoiseKind.VOICE, 1)
	m.add(1.0, EventBus.NoiseKind.VOICE, 2)
	m.tick(0.0)
	check("iki konuşan ayrı sayılır", is_equal_approx(m.value, 2.0))


## Uyuyan sahibe yaklaştıkça artar, uzakta olduğu gibi kalır.
func test_closeness() -> void:
	var last := INF
	for distance: float in [0.0, 1.0, 3.0, 5.0, 10.0, Tuning.METER_FAR, 60.0]:
		var now := NoiseRules.closeness(distance)
		check("%.0f m: %.2f kat" % [distance, now], now <= last and now >= 1.0 and now <= Tuning.METER_CLOSE_MAX)
		last = now
	equal("başucunda", NoiseRules.closeness(0.0), Tuning.METER_CLOSE_MAX)
	equal("uzakta", NoiseRules.closeness(Tuning.METER_FAR), 1.0)
	var shout := Tuning.METER_MAX / (Tuning.VOICE_SHOUT * Tuning.METER_CLOSE_MAX)
	check("başucunda bağıran %.1f sn'de uyandırır" % shout, shout < 2.0)
	var sneak := Tuning.STEP_CROUCH * Tuning.METER_CLOSE_MAX * Tuning.SPEED_CROUCH / BodyTuning.STRIDE_CROUCH
	for players in range(1, Tuning.MAX_PLAYERS + 1):
		var decay := NoiseRules.meter_decay(players)
		check("%d kişi: çömelip yanına sokulan uyandırmaz" % players, sneak < decay)
		var lightest := Tuning.METER_MAX / maxf(sneak * NoiseRules.light_sleep(99) - decay, 0.001)
		check("%d kişi: uykusu en hafifken başucunda %.0f sn kalınır" % [players, lightest], lightest > 45.0)


## Küçük ekipte sayaç daha yavaş iner: iki kişi de yürüyüp durmadan konuşursa uyandırır, sessizce yürürse uyandırmaz.
func test_meter_and_crew_size() -> void:
	var walker := Tuning.STEP_WALK * Tuning.SPEED_WALK / BodyTuning.STRIDE_WALK
	for players in range(2, Tuning.MAX_PLAYERS + 1):
		var decay := NoiseRules.meter_decay(players)
		check("%d kişide daha yavaş inmiyor" % (players - 1), NoiseRules.meter_decay(players - 1) <= decay)
		check("%d kişi: yürümek uyandırır" % players, players * walker <= decay + 0.001)
		check("%d kişi: yürüyüp konuşmak hiç uyandırmıyor" % players, players * (walker + Tuning.VOICE_NORMAL) > decay)
	var m := NoiseMeter.new()
	for players: int in [2, 5]:
		m.reset()
		m.players = players
		m.add(80.0, EventBus.NoiseKind.ITEM, 1)
		m.tick(10.0)
		near("%d kişide 10 saniyede inişi" % players, 80.0 - m.value, 10.0 * NoiseRules.meter_decay(players), 0.001)


## Uyandırılıp yeniden uyuyan sahip daha kolay uyanır; yeni gece derin uykuda başlar.
func test_light_sleep() -> void:
	var m := NoiseMeter.new()
	var times := PackedFloat32Array()
	for waking in 4:
		var before := NoiseRules.light_sleep(waking - 1)
		check("%d. uykusunda %.0f kat" % [waking + 1, NoiseRules.light_sleep(waking)], NoiseRules.light_sleep(waking) >= before)
		var seconds := 0.0
		while not m.is_full() and seconds < 60.0:
			m.add(Tuning.VOICE_SHOUT / 10.0, EventBus.NoiseKind.ITEM, 1)
			m.tick(0.1)
			seconds += 0.1
		times.append(seconds)
		m.doze()
		check("uyuyunca sayaç boşalır", m.value == 0.0 and m.wakings == waking + 1)
	print("uzaktan bağırınca uyanma: %s sn" % [times])
	check("ikinci uykusunda en az iki kat çabuk uyanır", times[1] < times[0] * 0.5)
	check("üçüncüde daha da çabuk", times[2] < times[1])
	equal("sonrası üçüncü gibi", times[3], times[2])
	m.reset()
	m.add(10.0, EventBus.NoiseKind.ITEM, 1)
	m.tick(0.0)
	check("yeni gece derin uykuda", m.wakings == 0 and is_equal_approx(m.value, 10.0))


func _write_raw(text: String) -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_save() -> void:
	var store := SaveStore.new(save_path)
	check("kayıt yokken boş", store.read().is_empty())
	var s := RunState.new()
	s.advance()
	s.secure_item(1, quota + 200)
	check("soygun ortasında kayıt aynı gün", s.to_save().day == 1 and s.to_save().run_total == 0)
	s.advance()
	check("yazılır", store.write(s.to_save()) == OK)
	check("üstüne yazılır", store.write(s.to_save()) == OK)
	var loaded := RunState.from_save(store.read())
	check("sonuçta çıkan ertesi günden başlar", loaded.day == 2 and loaded.run_total == quota + 200 and loaded.phase == Phase.LOBBY)
	loaded.advance()
	loaded.tick(Tuning.HEIST_TIME)
	equal("yenilen aynı şatodan başlar", loaded.to_save().day, 2)
	check("silinir", store.erase() == OK and store.read().is_empty())
	equal("olmayan kaydı silmek hata değil", store.erase(), OK)
	for bad: String in ["", "{yarım", "[]", '{"version":1}', '{"version":99,"day":1,"run_total":0,"best_day":1}',
			'{"version":1,"day":"üç","run_total":0,"best_day":1}', '{"version":1,"day":-4,"run_total":0,"best_day":1}']:
		_write_raw(bad)
		check("bozuk kayıt: " + bad, store.read().is_empty() and not FileAccess.file_exists(save_path))


func _director(parent: Node) -> GameDirector:
	var d := GameDirector.new()
	d.save_path = save_path
	parent.add_child(d)
	d.set_physics_process(false)  # zamanı test ilerletir
	return d


func _noise(loudness: float) -> void:
	EventBus.noise_made.emit(Vector3.ZERO, loudness, EventBus.NoiseKind.ITEM, 1)


func test_director() -> void:
	quota = DayRules.quota(1, 1)  # tek kişi
	var d := _director(self)
	d._physics_process(0.1)
	check("açılışta lobi ve hedef duyurulur", log == ["CREW 1", "LOBBY 1"] and loot == [[0, quota]])
	_noise(50.0)
	EventBus.phase_advance_requested.emit()
	d._physics_process(0.1)
	check("lobideki gürültü sayılmaz", d.meter.value == 0.0)
	for i in 20:
		d._physics_process(0.1)
	var heist := ceili(Tuning.HEIST_TIME)
	check("süre saniyede bir yayılır", times == [heist, heist - 1, heist - 2])
	_noise(Tuning.METER_MAX * 5.0)
	d._physics_process(0.01)
	check("dolunca hemen yayılır", meters == [Tuning.METER_MAX] and log.back() == "TOAST_OWNER_AWAKE")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	d._physics_process(5.0)
	check("sahip ararken dolu kalır", meters == [Tuning.METER_MAX])
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("sahip uyuyunca sıfırlanır ve uyarı çıkar", meters == [Tuning.METER_MAX, 0.0] and log.back() == "TOAST_OWNER_ASLEEP")
	equal("uykusunun hafiflediği bir kez duyurulur", sleeps, [1])
	var before := log.size()
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("ikinci uyku bildirimi uyarı üretmez", log.size() == before)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	check("gürültüsüz uyanınca da dolar", meters.back() == Tuning.METER_MAX and log.back() == "TOAST_OWNER_AWAKE")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	equal("ikinci uyanıştan sonra", sleeps, [1, 2])
	_noise(20.0)
	d.meter.tick(0.0)
	near("aynı gürültü daha çok doldurur", d.meter.value, 20.0 * NoiseRules.light_sleep(2))
	EventBus.item_secured.emit(1, quota)
	EventBus.item_secured.emit(2, 100)
	check("hedef uyarısı bir kez", log.count("TOAST_QUOTA_REACHED") == 1 and loot.back() == [quota + 100, quota])
	EventBus.phase_advance_requested.emit()
	check("erken bitirme sonuç ekranı", log.back() == "RESULTS 1")
	d.free()
	log.clear()
	d = _director(self)
	d._physics_process(0.1)
	check("yeniden açılınca 2. gün", log == ["CREW 1", "LOBBY 2"])
	equal("yeni gün derin uykuyla başlar", d.meter.wakings, 0)
	EventBus.phase_advance_requested.emit()
	EventBus.player_caught.emit(1)
	check("tek oyuncu yakalanınca biter", log.back() == "GAME_OVER 2")
	d.free()


## Kendiliğinden kalkan sahip uyandırılmış sayılmaz; gezerken hırsız görürse sayılır.
func test_stroll() -> void:
	var d := _director(self)
	d._physics_process(0.1)
	EventBus.phase_advance_requested.emit()
	_noise(30.0)
	d.meter.tick(0.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	check("gezinti söylenir, sayaç olduğu gibi kalır", log.back() == "TOAST_OWNER_STROLL" and d.meter.value == 30.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("yattığı söylenir, uykusu hafiflemez", log.back() == "TOAST_OWNER_ASLEEP" and sleeps.is_empty() and d.meter.value == 30.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	check("gezerken hırsız gördü", log.back() == "TOAST_OWNER_AWAKE" and d.meter.is_full())
	var before := log.size()
	EventBus.owner_state_changed.emit(EventBus.OwnerState.RETURNING)
	equal("aramadan dönüş gezinti sayılmaz", log.size(), before)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	equal("uykusu hafifler", sleeps, [1])
	d.free()


## Aynı gece üçüncü kez uyandırılan bir daha yatmaz. Soyulmuş şatonun sahibi hafif uyur ama üç kez uyandırılması gerekir.
func test_third_waking() -> void:
	var told: Array[int] = []
	var note := func() -> void: told.append(log.size())
	EventBus.owner_sleepless.connect(note)
	for robbed: bool in [false, true]:
		var d := _director(self)
		d._physics_process(0.1)
		if robbed:
			d.state.best_day = d.state.day + 1
		EventBus.phase_advance_requested.emit()
		equal("ilk uykusu", d.meter.wakings, 1 if robbed else 0)
		told.clear()
		for waking in range(1, Tuning.OWNER_SLEEPLESS_AT + 1):
			var last := waking == Tuning.OWNER_SLEEPLESS_AT
			if waking % 2:
				_noise(Tuning.METER_MAX)
				d._physics_process(0.01)
				EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
			else:  # kafasına eşya geldi
				EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
			equal("%d. uyanış" % waking, log.back(), "TOAST_OWNER_SLEEPLESS" if last else "TOAST_OWNER_AWAKE")
			equal("%d. uyanışta uykusu kaçtı mı" % waking, told.size(), 1 if last else 0)
			if not last:
				EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
		d.free()
		_clean()
	EventBus.owner_sleepless.disconnect(note)


## Aynı süreçte gerçek ENet ile bir host, bir istemci. Boş portu işletim sistemi seçer.
func test_two_players() -> void:
	var sides: Array[Node] = []
	var peers: Array[ENetMultiplayerPeer] = []
	var port := 0
	for side: String in ["Host", "Client"]:
		var node := Node.new()
		node.name = side
		add_child(node)
		get_tree().set_multiplayer(SceneMultiplayer.new(), node.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(port) if side == "Host" else peer.create_client("127.0.0.1", port)
		check("%s bağlantısı kuruldu" % side, error == OK)
		port = peer.host.get_local_port()
		node.multiplayer.multiplayer_peer = peer
		sides.append(node)
		peers.append(peer)
	var host := _director(sides[0])
	var client := _director(sides[1])
	check("istemci bağlandı", await _until(func() -> bool: return not host.multiplayer.get_peers().is_empty()))
	log.clear()
	host._physics_process(0.1)
	client._physics_process(0.1)
	check("yalnızca host duyurur, kişi sayısı evreden önce", log == ["CREW 2", "LOBBY 1"])
	equal("hedef iki kişiye göre", loot.back(), [0, DayRules.quota(1, 2)])
	EventBus.phase_advance_requested.emit()
	check("yalnızca host başlatır", log == ["CREW 2", "LOBBY 1", "HEIST 1"] and client.state.phase == Phase.LOBBY)
	EventBus.player_caught.emit(1)
	check("istemci dışarıdayken sürer", host.state.phase == Phase.HEIST)
	EventBus.item_secured.emit(1, 10)
	peers[1].close()
	check("dışarıdaki tek oyuncu ayrılınca gün biter", await _until(func() -> bool: return host.state.phase == Phase.GAME_OVER))
	equal("ayrılınca raflar iner", crews.back(), 1)
	check("ayrılınca hedef düşer", [10, DayRules.quota(1, 1)] in loot)
	for node in sides:
		node.multiplayer.multiplayer_peer = null
		node.queue_free()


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
