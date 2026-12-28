extends Node
## godot --headless --path . res://rules/tests/test_rules.tscn
## Sahne olarak çalışır, çünkü EventBus autoload'u --script kipinde hazır olmaz.

const SAVE := "user://test_rules_save.json"
const PORT := 24817
const Phase := EventBus.Phase

var failed := 0
var count := 0
var log: Array[String] = []


func check(what: String, ok: bool) -> void:
	count += 1
	if not ok:
		failed += 1
		printerr("HATA: ", what)


func _ready() -> void:
	EventBus.phase_changed.connect(func(p: Phase, d: int) -> void: log.append("%s %d" % [Phase.keys()[p], d]))
	EventBus.toast_requested.connect(func(key: StringName) -> void: log.append(key))
	_test_day_flow()
	_test_jail()
	_test_meter()
	_test_save()
	_test_director()
	await _test_two_players()
	_clean()
	print("%d kontrol, %d hata" % [count, failed])
	get_tree().quit(1 if failed else 0)


func _test_day_flow() -> void:
	var s := RunState.new()
	check("lobide eşya sayılmaz", not s.secure_item(1, 100))
	check("lobide süre işlemez", not s.tick(9999.0) and s.phase == Phase.LOBBY)
	s.advance()
	check("soygun başlar", s.phase == Phase.HEIST and s.time_left == Tuning.HEIST_TIME)
	check("hedefsiz erken bitmez", not s.advance() and s.phase == Phase.HEIST)
	check("eşya sayılır", s.secure_item(1, 200) and s.total == 200)
	check("aynı eşya iki kez sayılmaz", not s.secure_item(1, 200) and s.total == 200)
	check("değersiz eşya sayılmaz", not s.secure_item(2, -50) and s.total == 200)
	s.secure_item(3, s.quota() - 200)
	check("tam hedef yeter", s.quota_met())
	check("süre bitmeden gün bitmez", not s.tick(Tuning.HEIST_TIME - 1.0))
	check("süre bitince başarı", s.tick(1.0) and s.phase == Phase.RESULTS and s.run_total == 500)
	check("sonuçta eşya sayılmaz", not s.secure_item(4, 100))
	s.advance()
	check("ertesi gün, hedef artar, toplam sıfır", s.day == 2 and s.phase == Phase.LOBBY and s.total == 0 and s.quota() > 500)
	s.advance()
	check("eşya kimliği ertesi gün yeniden sayılır", s.secure_item(1, s.quota() - 1))
	s.tick(Tuning.HEIST_TIME)
	check("1 eksikle oyun biter", s.phase == Phase.GAME_OVER)
	s.advance()
	check("1. güne dönülür, rekor kalır", s.day == 1 and s.run_total == 0 and s.best_day == 2)
	s.advance()
	s.secure_item(1, s.quota())
	check("hedefe ulaşınca erken bitirilir", s.advance() and s.phase == Phase.RESULTS)


func _test_jail() -> void:
	var s := RunState.new()
	s.advance()
	s.jail(1)
	check("biri zindandayken sürer", not s.end_if_all_jailed([1, 2]))
	s.free_player(1)
	s.jail(2)
	check("kurtarılan sayılmaz", not s.end_if_all_jailed([1, 2]))
	s.jail(1)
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


func _test_meter() -> void:
	var m := NoiseMeter.new()
	m.add(10.0, EventBus.NoiseKind.ITEM, 1)
	m.add(10.0, EventBus.NoiseKind.STEP, 1)
	m.tick(0.0)
	check("aynı karedeki gürültüler toplanır", is_equal_approx(m.value, 20.0))
	m.tick(2.0)
	check("sessizlikte azalır", is_equal_approx(m.value, 20.0 - 2.0 * Tuning.METER_DECAY))
	m.tick(100.0)
	check("sıfırın altına inmez", m.value == 0.0)
	m.add(500.0, EventBus.NoiseKind.ITEM, 1)
	check("dolduğunu bir kez bildirir", m.tick(0.1) and not m.tick(0.1))
	m.tick(60.0)
	check("dolunca kilitli kalır", m.is_full())
	m.reset()
	m.tick(0.1)
	check("sıfırlanır", m.value == 0.0)
	var slow := _voice_fill_time(Tuning.VOICE_SHOUT, 1)
	var fast := _voice_fill_time(Tuning.VOICE_SHOUT, 20)
	print("bağırınca dolma: saniyede 1 ölçüm %.1f sn, 20 ölçüm %.1f sn" % [slow, fast])
	check("bağırma yaklaşık 20 sn'de doldurur", absf(slow - 20.0) < 2.0)
	check("ölçüm sıklığı sonucu değiştirmez", absf(slow - fast) < 3.0)
	m.add(1.0, EventBus.NoiseKind.VOICE, 1)
	m.add(1.0, EventBus.NoiseKind.VOICE, 2)
	m.tick(0.0)
	check("iki konuşan ayrı sayılır", is_equal_approx(m.value, 2.0))


func _write_raw(text: String) -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _test_save() -> void:
	_clean()
	var store := SaveStore.new(SAVE)
	check("kayıt yokken boş", store.read().is_empty())
	var s := RunState.new()
	s.advance()
	s.secure_item(1, 700)
	check("soygun ortasında kayıt aynı gün", s.to_save().day == 1 and s.to_save().run_total == 0)
	s.advance()
	check("yazılır", store.write(s.to_save()) == OK)
	check("üstüne yazılır", store.write(s.to_save()) == OK)
	var loaded := RunState.from_save(store.read())
	check("sonuçta çıkan ertesi günden başlar", loaded.day == 2 and loaded.run_total == 700 and loaded.phase == Phase.LOBBY)
	loaded.advance()
	loaded.tick(Tuning.HEIST_TIME)
	check("yenilgi kaydı 1. gün", loaded.to_save() == { "day": 1, "run_total": 0, "best_day": 2 })
	for bad: String in ["", "{yarım", "[]", '{"version":1}', '{"version":99,"day":1,"run_total":0,"best_day":1}',
			'{"version":1,"day":"üç","run_total":0,"best_day":1}', '{"version":1,"day":-4,"run_total":0,"best_day":1}']:
		_write_raw(bad)
		check("bozuk kayıt: " + bad, store.read().is_empty() and not FileAccess.file_exists(SAVE))


func _director(parent: Node) -> GameDirector:
	var d := GameDirector.new()
	d.save_path = SAVE
	parent.add_child(d)
	d.set_physics_process(false)  # zamanı test ilerletir
	return d


func _noise(loudness: float) -> void:
	EventBus.noise_made.emit(Vector3.ZERO, loudness, EventBus.NoiseKind.ITEM, 1)


func _test_director() -> void:
	_clean()
	var meters: Array[float] = []
	var times: Array[int] = []
	var loot: Array = []
	EventBus.noise_meter_changed.connect(func(v: float) -> void: meters.append(v))
	EventBus.heist_time_changed.connect(func(t: int) -> void: times.append(t))
	EventBus.loot_total_changed.connect(func(t: int, q: int) -> void: loot.append([t, q]))
	log.clear()
	var d := _director(self)
	d._physics_process(0.1)
	check("açılışta lobi ve hedef duyurulur", log == ["LOBBY 1"] and loot == [[0, 500]])
	_noise(50.0)
	EventBus.phase_advance_requested.emit()
	d._physics_process(0.1)
	check("lobideki gürültü sayılmaz", d.meter.value == 0.0)
	for i in 20:
		d._physics_process(0.1)
	check("süre saniyede bir yayılır", times == [600, 599, 598])
	_noise(500.0)
	d._physics_process(0.01)
	check("dolunca hemen 100 yayılır", meters == [100.0] and log.back() == "TOAST_OWNER_AWAKE")
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
	d._physics_process(5.0)
	check("sahip ararken dolu kalır", meters == [100.0])
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("sahip uyuyunca sıfırlanır ve uyarı çıkar", meters == [100.0, 0.0] and log.back() == "TOAST_OWNER_ASLEEP")
	var before := log.size()
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	check("ikinci uyku bildirimi uyarı üretmez", log.size() == before)
	EventBus.item_secured.emit(1, 500)
	EventBus.item_secured.emit(2, 100)
	check("hedef uyarısı bir kez", log.count("TOAST_QUOTA_REACHED") == 1 and loot.back() == [600, 500])
	EventBus.phase_advance_requested.emit()
	check("erken bitirme sonuç ekranı", log.back() == "RESULTS 1")
	d.free()
	log.clear()
	d = _director(self)
	d._physics_process(0.1)
	check("yeniden açılınca 2. gün", log == ["LOBBY 2"])
	EventBus.phase_advance_requested.emit()
	EventBus.player_caught.emit(1)
	check("tek oyuncu yakalanınca biter", log.back() == "GAME_OVER 2")
	d.free()


## Aynı süreçte gerçek ENet ile bir host, bir istemci.
func _test_two_players() -> void:
	_clean()
	var sides: Array[Node] = []
	var peers: Array[ENetMultiplayerPeer] = []
	for side: String in ["Host", "Client"]:
		var node := Node.new()
		node.name = side
		add_child(node)
		get_tree().set_multiplayer(SceneMultiplayer.new(), node.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(PORT) if side == "Host" else peer.create_client("127.0.0.1", PORT)
		check("%s bağlantısı kuruldu" % side, error == OK)
		node.multiplayer.multiplayer_peer = peer
		sides.append(node)
		peers.append(peer)
	var host := _director(sides[0])
	var client := _director(sides[1])
	check("istemci bağlandı", await _until(func() -> bool: return not host.multiplayer.get_peers().is_empty()))
	log.clear()
	host._physics_process(0.1)
	client._physics_process(0.1)
	check("yalnızca host duyurur", log == ["LOBBY 1"])
	EventBus.phase_advance_requested.emit()
	check("yalnızca host başlatır", log == ["LOBBY 1", "HEIST 1"] and client.state.phase == Phase.LOBBY)
	EventBus.player_caught.emit(1)
	check("istemci dışarıdayken sürer", host.state.phase == Phase.HEIST)
	peers[1].close()
	check("dışarıdaki tek oyuncu ayrılınca gün biter", await _until(func() -> bool: return host.state.phase == Phase.GAME_OVER))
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
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
