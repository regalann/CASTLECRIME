extends CreatureTest
## Gün akışı ve ağ: kedi ile sahibin geri kalan oyunla birlikte çalışması.

const SAVE := "user://test_creatures_save.json"

## Gürültüden sahibin uyanmasına, aramadan uyumaya, sayacın sıfırlanmasına kadar gerçek kurallarla.
func test_full_heist_loop() -> void:
	creatures.free()
	level.free()
	level = null
	DirAccess.remove_absolute(SAVE)
	var world := Node3D.new()
	add_child(world)
	var castles := CastleLoader.new()
	castles.name = "Castles"
	world.add_child(castles)
	creatures = load("res://ai/creatures.tscn").instantiate()
	world.add_child(creatures)
	creatures.set_physics_process(false)
	equal("yanındaki şatoyu buldu", creatures.castles, castles)
	var toasts: Array[StringName] = []
	var note := func(key: StringName) -> void: toasts.append(key)
	EventBus.toast_requested.connect(note)
	var director := GameDirector.new()
	director.save_path = SAVE
	director.castles = castles
	world.add_child(director)
	await frames(1)
	director.set_physics_process(false)
	while not director._everyone_loaded():  # şato perdenin arkasında birkaç kare çizilir
		await process_frames()
	level = castles.castle
	equal("kedi doğdu", creatures.cats.size(), 1)
	equal("lobide uyumazlar", creatures.active, false)
	add_thief(Vector3(500, 0, 500))
	EventBus.phase_advance_requested.emit()
	check("soygunda uyanıklar", creatures.active)
	noise(Vector3(20, 0, 19), 150.0)
	director._physics_process(DT)
	equal("sayaç dolunca", creatures.castle_owner.state, EventBus.OwnerState.SEARCHING)
	var passed := 0.0
	while creatures.castle_owner.state != EventBus.OwnerState.SLEEPING and passed < 200.0:
		creatures.tick(DT)
		director._physics_process(DT)
		passed += DT
	equal("sayaç sıfırlandı", director.meter.value, 0.0)
	equal("uyarılar", toasts, [&"TOAST_OWNER_AWAKE", &"TOAST_OWNER_ASLEEP"] as Array[StringName])
	print("  uyanıp yeniden uyuması: %.0f sn" % passed)
	var bed := creatures.castle_owner.global_position
	noise(bed + Vector3(40, 0, 0), 5.0)
	director._physics_process(0.0)
	near("bir kez uyandı, artık uykusu hafif", director.meter.value, 5.0 * NoiseRules.light_sleep(1), 0.01)
	director.meter.reset()
	# Uyuyan sahibe yaklaştıkça aynı ses sayacı daha çok doldurur.
	for row: Array in [[1.0, Tuning.METER_CLOSE_MAX], [5.0, 4.0], [10.0, 2.0], [40.0, 1.0]]:
		noise(bed + Vector3(row[0], 0, 0), 5.0)
		director._physics_process(0.0)
		near("yatağından %.0f m uzakta" % row[0], director.meter.value, 5.0 * row[1], 0.01)
		director.meter.reset()
	# Gürültü değil, kafasına gelen eşya uyandırırsa da sayaç dolar.
	toasts.clear()
	EventBus.owner_struck.emit(1, Vector3(20, 0, 19))
	for i in ceili(CreatureTuning.OWNER_ROUSE_TIME / DT) + 1:
		creatures.tick(DT)
	check("eşya uyandırınca sayaç dolu", director.meter.is_full())
	equal("eşya uyandırınca uyarı", toasts, [&"TOAST_OWNER_AWAKE"] as Array[StringName])
	# Ertesi gün: şato baştan kurulur, eskisinden kimse kalmaz.
	var old := creatures.castle_owner
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await EventBus.castle_ready
	await frames(1)
	check("eski sahip kaldı", old != creatures.castle_owner and creatures.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size() == creatures._all.size())
	EventBus.toast_requested.disconnect(note)
	DirAccess.remove_absolute(SAVE)

func test_everyone_sleeps_on_a_new_day() -> void:
	lord.wake()
	noise(cat.global_position, 4.0)
	add_thief(cat.global_position + Vector3(-4, 0, 0))
	run(1.0)
	log.clear()
	creatures.setup(level)
	equal("kedi", states(&"cat_state_changed"), [EventBus.CatState.SLEEPING])
	equal("sahip", states(&"owner_state_changed"), [EventBus.OwnerState.SLEEPING])

func test_gong_deafens_them() -> void:
	add_thief(cat.global_position + Vector3(-4, 0, 0))
	EventBus.noise_mask_changed.emit(true)
	noise(cat.global_position, 50.0)
	run(0.5)
	equal("çan çalarken", cat.state, EventBus.CatState.SLEEPING)
	EventBus.noise_mask_changed.emit(false)
	noise(cat.global_position, 50.0)
	run(0.5)
	equal("çan susunca", cat.state, EventBus.CatState.CHASING)

func test_rejoining_does_not_clear_jail() -> void:
	EventBus.player_caught.emit(5)
	EventBus.player_left.emit(5)
	EventBus.player_rejoined.emit(5, 9)
	check("çıkıp giren zindandan kurtuldu", not creatures.thieves.is_loose(9))

## İstemci hiçbir karar vermez, yeri ve hareketleri host'tan alır.
func test_client_follows_host() -> void:
	creatures.free()
	var sides: Array[Creatures] = []
	var peers: Array[ENetMultiplayerPeer] = []
	var port := NetTestLink.free_port()
	for side: String in ["Host", "Client"]:
		var root := Node3D.new()
		root.name = side
		add_child(root)
		get_tree().set_multiplayer(SceneMultiplayer.new(), root.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(port) if side == "Host" else peer.create_client("127.0.0.1", port)
		check("%s bağlandı" % side, error == OK)
		root.multiplayer.multiplayer_peer = peer
		peers.append(peer)
		var part: Creatures = load("res://ai/creatures.tscn").instantiate()
		root.add_child(part)
		sides.append(part)
	creatures = sides[0]
	for i in 300:
		if sides.all(func(part: Creatures) -> bool: return not part.multiplayer.get_peers().is_empty()):
			break
		await frames(1)
	for part in sides:
		part.setup(level)
		part.active = true
	var spy := GestureSpy.new()
	sides[1].castle_owner.view.add_sibling(spy)
	sides[1].castle_owner.view = spy
	add_thief(Vector3(500, 0, 500))
	noise(Vector3(20, 0, 19), 30.0)
	EventBus.noise_meter_changed.emit(100.0)
	sides[0].castle_owner._step_left = 0.0  # kalkmasını bekleme
	await frames(60)
	noise(Vector3(35, 0, 14), 30.0)
	await frames(30)
	var gap := sides[0].castle_owner.global_position.distance_to(sides[1].castle_owner.global_position)
	check("host'ta sahip yürümedi", sides[0].castle_owner.flat_distance(level.markers(K.OWNER_BED)[0].position) > 1.0)
	check("istemci %.2f m geride" % gap, gap < 0.6)
	equal("istemcideki durum", sides[1].castle_owner.state, EventBus.OwnerState.SEARCHING)
	check("hareketler gelmedi", spy.calls.has(&"look_at_point"))
	equal("istemci harita kurdu", sides[1]._nav_ready, false)
	# Sersemleyince iki taraf da süreyi duyar; o sırada yeniden katılan yalnızca kalanını.
	log.clear()
	EventBus.owner_struck.emit(1, Vector3(20, 0, 19))
	await frames(30)
	equal("iki tarafa duyuruldu", states(&"owner_dazed"), [CreatureTuning.OWNER_DAZE_TIME, CreatureTuning.OWNER_DAZE_TIME])
	check("yere oturma hareketi gelmedi", spy.calls.has(&"dazed"))
	sides[1].setup(level)
	await frames(30)
	equal("yeniden katılana da duyuruldu", seen_in_log(&"owner_dazed"), 3)
	var left: float = states(&"owner_dazed").back()
	check("kalan süre %.1f sn" % left, left > 0.0 and left < CreatureTuning.OWNER_DAZE_TIME - 0.3)
	for part in sides:
		part.multiplayer.multiplayer_peer = null
	for peer in peers:
		peer.close()

class GestureSpy extends Node3D:
	var calls: Array[StringName] = []
	func look_at_point(_at: Vector3) -> void:
		calls.append(&"look_at_point")
	func dazed(_seconds: float) -> void:
		calls.append(&"dazed")

## Bir adımda vardığı yerden, yakındaki yeni hedefe de yürür.
func test_walks_to_a_near_second_goal() -> void:
	var first := lord.global_position - lord.global_basis.z * 0.1
	var arrive := func(to: Vector3) -> bool:
		for i in 600:
			if lord.travel(to, 2.0, 1.0 / 60.0):
				return true
		return false
	check("ilk yere vardı", arrive.call(first))
	var second := lord.global_position - lord.global_basis.z * 1.2
	check("ikinci yere vardı", arrive.call(second))
	near("ikinci hedefe uzaklığı", lord.flat_distance(second), 0.0, 0.2)
