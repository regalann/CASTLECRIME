extends TestCase
## Gerçek oturumlar: test host olur, her istemci ayrı bir Godot sürecidir.

const BOT := "res://net/tests/net_test_bot.tscn"

var port := 0
var bad_port := 0
var pids: Array[int] = []
var link: NetTestLink
var spawner: NetPlayerSpawner
var noises: Array = []

func before_each() -> void:
	port = randi_range(20000, 40000)
	bad_port = port + 1
	Net.transport = EnetTransport.new(port)
	link = NetTestLink.open(get_tree())
	spawner = NetTestBot.make_spawner()
	add_child(spawner)
	EventBus.noise_made.connect(_on_noise)
	await frames(2)

func after_each() -> void:
	Engine.max_fps = 0
	EventBus.noise_made.disconnect(_on_noise)
	Net.leave()
	for pid in pids:
		if OS.is_process_running(pid):
			OS.kill(pid)
	link.queue_free()
	Net.transport = EnetTransport.new()

func _on_noise(position: Vector3, loudness: float, kind: int, peer_id: int) -> void:
	noises.append([position, loudness, kind, peer_id])

func _bot(bot_name: String, to_port: int, extra: Array = []) -> int:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), BOT, "--",
			"--address=127.0.0.1:%d" % to_port, "--name=" + bot_name]
	args.append_array(extra)
	var pid := OS.create_process(OS.get_executable_path(), args)
	pids.append(pid)
	return pid

func _until(condition: Callable, seconds := 15.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _exit_of(pid: int) -> int:
	await _until(func() -> bool: return not OS.is_process_running(pid))
	return OS.get_process_exit_code(pid)

func _join(bot_name: String, to_port: int) -> int:
	var before := Net.players.keys()
	_bot(bot_name, to_port)
	if not await _until(func() -> bool: return Net.players.size() > before.size()):
		return 0
	return Net.players.keys().back()

## Host eskisini daha düşürmemişken aynı kişi yeniden bağlanır.
func _join_again(bot_name: String, to_port: int, old: int) -> int:
	var before := Net.players.keys()
	_bot(bot_name, to_port)
	await _until(func() -> bool: return not Net.players.has(old) and Net.players.size() == before.size())
	return Net.players.keys().filter(func(id: int) -> bool: return id not in before).back() if Net.players.keys() != before else 0

func _total() -> float:
	var t := 0.0
	for id: int in Net.players:
		t += Net.height_of(id)
	return t

func _heights() -> Dictionary:
	var result := {}
	for id: int in Net.players:
		result[id] = Net.height_of(id)
	return result

## Her istemcinin gördüğü boylar host'unkiyle aynı mı?
func _check_same_heights(when: String, ids: Array) -> void:
	for id: int in ids:
		var seen: Variant = await link.ask(id, &"report")
		var same: bool = seen != null and seen.heights.size() == Net.players.size()
		for other: int in Net.players:
			same = same and absf(seen.heights[other] - Net.height_of(other)) < 0.001
		check("%s: %d aynı boyları görüyor" % [when, id], same)

func test_two_players() -> void:
	equal("oda açılır", Net.host("Ada"), OK)
	equal("ikinci kez açılmaz", Net.host("Ada"), ERR_ALREADY_IN_USE)
	var a := await _join("Ada", port)
	check("ikinci oyuncu girdi", a != 0)
	if a == 0:
		return
	var seen: Dictionary = await link.ask(a, &"report")
	equal("aynı adlar ayrışır", seen.names, {1: "Ada", a: "Ada 2"})
	check("kendi doğma noktasında", seen.positions[a].distance_to(Vector3(10, 0, 0)) < 0.01)

	await link.ask(a, &"set_ready", [true])
	check("herkes hazır değil", not Net.everyone_ready())
	Net.set_ready(true)
	check("herkes hazır", Net.everyone_ready())

	# Uzaktayken boy geçmez.
	await link.ask(a, &"give", [1])
	await _wait(0.5)
	near("uzaktan verilmez", Net.height_of(1), Tuning.HEIGHT_BASE)
	# Yaklaşınca geçer, bırakınca durur.
	Net.movement.teleport(1, Vector3(10, 0, 1.5))
	await _wait(0.3)
	await link.ask(a, &"give", [1])
	await _wait(1.0)
	await link.ask(a, &"give", [0])
	var given := Net.height_of(1) - Tuning.HEIGHT_BASE
	near("saniyede 25 cm", given, 0.25, 0.08)
	near("toplam aynı", _total(), Tuning.HEIGHT_BASE * 2)
	await _wait(0.3)
	near("bırakınca durdu", Net.height_of(1) - Tuning.HEIGHT_BASE, given, 0.03)
	await _check_same_heights("iki oyuncu", [a])

	# Yeni şato: host kurunca herkes yeni noktalara geçer; geç kuran istemci bir kez daha konur, sonra konmaz.
	NetTestBot.build_castle(spawner, 2)
	await _wait(0.3)
	near("host yeni noktasında", spawner.bodies[1].global_position.distance_to(Vector3(0, 0, -30)), 0.0, 0.05)
	near("istemci yeni noktasında", Net.movement.position_of(a).distance_to(Vector3(4, 0, -30)), 0.0, 0.05)
	Net.movement.teleport(a, Vector3(50, 0, 0))
	await link.ask(a, &"use_castle", [2])
	await _wait(0.3)
	near("geç kuran yerine kondu", Net.movement.position_of(a).distance_to(Vector3(4, 0, -30)), 0.0, 0.05)
	Net.movement.teleport(a, Vector3(50, 0, 0))
	await link.ask(a, &"use_castle", [2])
	await _wait(0.3)
	near("aynı şatoda ikinci kez konmaz", Net.movement.position_of(a).distance_to(Vector3(50, 0, 0)), 0.0, 0.05)

	Net.kick(a)
	equal("atılan nedenini öğrenir", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_kicked"))
	await _until(func() -> bool: return Net.players.size() == 1)
	equal("listeden çıktı", Net.players.size(), 1)
	check("gövdesi silindi", not spawner.bodies.has(a))

## Dört istemci: üçü kötü ağdan, biri düz. Katılamayan olursa boş döner.
func _full_room() -> Array:
	var network := BadNetwork.new()
	add_child(network)
	equal("kötü ağ açıldı", network.start(bad_port, port), OK)
	Net.host("Host")
	spawner.get_node("Item").release(Vector3(-15, 0.3, -20))
	await _wait(0.5)
	var ids := []
	for entry: Array in [["Ada", bad_port], ["Bora", bad_port], ["Can", port], ["Defne", bad_port]]:
		ids.append(await _join(entry[0], entry[1]))
	check("beş kişi içeride", Net.players.size() == 5 and 0 not in ids)
	return ids if Net.players.size() == 5 else []

func test_five_players_lobby_and_events() -> void:
	# Oda açılmadan önceki durum da sonradan gelene ulaşmalı.
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 3)
	Net.host("Host")
	var a := await _join("Ada", port)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 3)
	EventBus.cat_state_changed.emit(7, EventBus.CatState.STIRRING)
	EventBus.cat_state_changed.emit(7, EventBus.CatState.CHASING)
	EventBus.item_picked_up.emit(4, a)
	EventBus.hide_entered.emit(2, a)
	EventBus.hide_exited.emit(2, a)
	EventBus.noise_meter_changed.emit(42.0)
	EventBus.toast_requested.emit(&"TEST")
	await _join("Bora", port)
	await _join("Can", port)
	var d := await _join("Defne", port)
	check("beş kişi içeride", Net.players.size() == 5 and d != 0)
	if d == 0:
		return
	equal("altıncı: oda dolu", await _exit_of(_bot("Ece", port)), NetTestBot.exit_code(&"net_full"))
	equal("eski sürüm giremez", await _exit_of(_bot("Eski", port, ["--old-version=1"])), NetTestBot.exit_code(&"net_version_mismatch"))
	equal("listede hâlâ beş kişi", Net.players.size(), 5)

	var early: Dictionary = await link.ask(a, &"report")
	var late: Dictionary = await link.ask(d, &"report")
	check("içerideki iki kedi olayını da gördü",
			early.events.filter(func(e: Array) -> bool: return e[0] == &"cat_state_changed").size() == 2)
	check("uyarı içeridekine ulaştı", early.events.has([&"toast_requested", [&"TEST"]]))
	var state: Array = late.events
	equal("sonradan gelen önce evreyi öğrenir", state[0], [&"phase_changed", [EventBus.Phase.HEIST, 3]])
	check("sonradan gelen kedinin son hâlini bilir", state.has([&"cat_state_changed", [7, EventBus.CatState.CHASING]])
			and not state.has([&"cat_state_changed", [7, EventBus.CatState.STIRRING]]))
	check("sonradan gelen eşyayı ve sayacı bilir", state.has([&"item_picked_up", [4, a]]) and state.has([&"noise_meter_changed", [42.0]]))
	check("bitmiş saklanma anlatılmaz", state.filter(func(e: Array) -> bool: return e[0] in [&"hide_entered", &"hide_exited"]).is_empty())
	check("eski uyarı gösterilmez", not state.has([&"toast_requested", [&"TEST"]]))

	# On şato planının sinyalleri (docs/satolar.md) EventBus'a girince bu bölüm de çalışır.
	if EventBus.has_signal(&"humming_changed"):
		EventBus.emit_signal(&"player_grabbed", d, 3)
		EventBus.emit_signal(&"obstacle_state_changed", 3, &"mimic", 1)
		EventBus.noise_made.emit(Vector3.ZERO, 5.0, 4, 0)
		EventBus.emit_signal(&"noise_mask_changed", true)
		await link.ask(a, &"hum", [true])
		await link.ask(a, &"hum", [false])
		await _wait(0.3)
		for id: int in [a, d]:
			var seen: Array = (await link.ask(id, &"report")).events
			equal("%d mırıldanmayı sırasıyla ve bir kez duydu" % id,
					seen.filter(func(e: Array) -> bool: return e[0] == &"humming_changed"),
					[[&"humming_changed", [a, true]], [&"humming_changed", [a, false]]])
			check("%d engeli, tutulanı ve gürültüsünü öğrendi" % id, seen.has([&"player_grabbed", [d, 3]])
					and seen.has([&"obstacle_state_changed", [3, &"mimic", 1]])
					and seen.has([&"noise_made", [Vector3.ZERO, 5.0, 4, 0]])
					and seen.has([&"noise_mask_changed", [true]]))

	Net.leave()
	equal("host çıkınca istemci nedenini öğrenir", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_host_lost"))
	check("host tarafı temizlendi", Net.players.is_empty() and spawner.bodies.is_empty() and not Net.is_online())
	equal("aynı kapıda yeniden açılır", Net.host("Host"), OK)

func test_five_players_move_and_items() -> void:
	var clients := await _full_room()
	if clients.is_empty():
		return
	var a: int = clients[0]
	var b: int = clients[1]
	var c: int = clients[2]
	var d: int = clients[3]

	var item: LootBody = spawner.get_node("Item")
	await _wait(1.5)
	for id: int in clients:
		var view: Dictionary = await link.ask(id, &"report")
		check("%d önceden taşınmış eşyayı yerinde buldu" % id, view.item.distance_to(item.global_position) < 0.02)

	# Hareket. Host düşük kare hızında: bir karede birkaç fizik adımı çalışır, arkadaşın adımları yine sayılmalı.
	noises.clear()
	Engine.max_fps = 25
	link.ask(a, &"run", [Vector2(0, 1), 2.0])
	await _wait(0.8)
	var watched: Dictionary = await link.ask(b, &"watch", [a, Tuning.SPEED_RUN, 1.0])
	check("koşan arkadaş akıcı görünür: en büyük sıçrama %.2f m" % watched.worst, watched.worst < 0.4)
	check("koşan arkadaş ilerliyor: %.1f m" % watched.distance, absf(watched.distance - Tuning.SPEED_RUN) < 1.5)
	await _wait(1.0)
	var own: Dictionary = await link.ask(a, &"report")
	var ran: float = own.positions[a].z
	check("geri çekilmeden koştu: %.1f m" % ran, ran > Tuning.SPEED_RUN * 1.7)
	for id: int in [b, c, d]:
		var view: Dictionary = await link.ask(id, &"report")
		check("%d onu doğru yerde görüyor" % id, view.positions[a].distance_to(own.positions[a]) < 0.05)
	check("host'taki kopya koşuyor", spawner.bodies[a].gait == MovementRules.Gait.RUN)
	var steps := noises.filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.STEP and n[3] == a).size()
	near("adımları host'ta bir kez sayıldı", steps, ran / MovementRules.stride(MovementRules.Gait.RUN), 1.5)
	Engine.max_fps = 0
	await link.ask(c, &"jump_to", [Vector3(200, 0, 200)])
	await _wait(0.8)
	var cheater: Dictionary = await link.ask(c, &"report")
	check("ışınlanan geri çekildi", cheater.positions[c].distance_to(Vector3(30, 0, 0)) < 0.1)

	# Eşya: host'ta düşer, herkes aynı yerde görür ve çarpmayı bir kez duyar.
	noises.clear()
	item.release(Vector3(3, 2.5, -20), Vector3(2, 0, 0))
	await _wait(3.0)
	var hits := noises.filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.ITEM).size()
	check("eşya düştü ve ses çıkardı", item.global_position.y < 0.5 and hits > 0)
	for id: int in clients:
		var view: Dictionary = await link.ask(id, &"report")
		check("%d eşyayı aynı yerde görüyor" % id, view.item.distance_to(item.global_position) < 0.02)
		equal("%d çarpmaları bir kez duydu" % id, view.events.filter(func(e: Array) -> bool:
			return e[0] == &"noise_made" and e[1][2] == EventBus.NoiseKind.ITEM).size(), hits)

	# İstemci eşyayı iter: eşya host'ta yürür, iteninden hızlı gitmez.
	item.release(Vector3(100, 0.3, 0))
	Net.movement.teleport(a, Vector3(100, 0, -1))
	await _wait(1.0)
	await link.ask(a, &"run", [Vector2(0, 1), 2.0])
	var pushed := item.global_position.z
	check("istemci eşyayı itti: %.1f m" % pushed, pushed > 1.0 and pushed < Tuning.SPEED_RUN * 2.2)
	Net.movement.teleport(b, Vector3(100, 0, -20))
	await _wait(1.5)
	var rest := item.global_position
	await link.ask(b, &"push_from_afar", [])
	await _wait(0.3)
	check("uzaktaki eşya itilemez", item.global_position.distance_to(rest) < 0.05)

	# Elde taşınırken eşitleme durur; bırakılınca host'taki yer yine herkese gider.
	await link.ask(a, &"set_item_synced", [false])
	var net_item: NetItemBody = item.find_children("*", "NetItemBody", true, false)[0]
	net_item.synced = false
	item.release(Vector3(-5, 0.3, -10))
	net_item.synced = true
	await _wait(1.0)
	await link.ask(a, &"set_item_synced", [true])
	await _wait(0.3)
	var after: Dictionary = await link.ask(a, &"report")
	check("bırakılan eşya yeni yerinde", after.item.distance_to(item.global_position) < 0.02)

func test_five_players_heights_and_reconnect() -> void:
	var clients := await _full_room()
	if clients.is_empty():
		return
	var a: int = clients[0]
	var b: int = clients[1]
	var c: int = clients[2]
	var d: int = clients[3]

	# Boy: aynı anda üç aktarım, toplam hep aynı.
	for i in 5:
		Net.movement.teleport(Net.players.keys()[i], Vector3(0.9, 0, 0).rotated(Vector3.UP, i * TAU / 5))
	await _wait(0.6)
	link.ask(a, &"give", [d])
	link.ask(b, &"give", [d])
	EventBus.height_give_requested.emit(1, c)
	var worst_total := 0.0
	for i in 180:
		await get_tree().physics_frame
		worst_total = maxf(worst_total, absf(spawner.get_node("HeightTransfer").total_height() - Tuning.HEIGHT_BASE * 5))
	check("aktarım sürerken toplam değişmedi (sapma %.5f)" % worst_total, worst_total < 0.0002)
	EventBus.height_give_requested.emit(1, 0)
	await link.ask(a, &"give", [0])
	await link.ask(b, &"give", [0])
	near("iki kişiden alan sınırda durdu", Net.height_of(d), Tuning.HEIGHT_MAX, 0.01)
	await _wait(0.6)
	await _check_same_heights("üç aktarım sonrası", clients)

	# Kısalan oyuncunun bilgisayarı çöker. Boyu kimseye dağılmaz, dönünce geri alır.
	var short := Net.height_of(a)
	check("veren kısaldı: %.2f" % short, short < 1.5)
	var others := _heights()
	others.erase(a)
	link.ask(a, &"crash", [], 0.1)
	await _wait(NetConfig.GHOST_AFTER + 0.5)
	check("çöken henüz listede", Net.players.has(a))
	var back := await _join_again("Ada", bad_port, a)
	check("çöken hemen geri girebildi", back != 0 and Net.players.size() == 5 and not Net.players.has(a))
	equal("aynı adla", Net.players[back].name if back else "", "Ada")
	await _wait(0.6)
	near("boyunu geri aldı", Net.height_of(back), short, 0.001)
	for id: int in others:
		near("%d boyu değişmedi" % id, Net.height_of(id), others[id], 0.001)
	await _check_same_heights("dönüş sonrası", [back, b, c, d])

	# Dönmeyen, zaman aşımıyla düşer.
	link.ask(b, &"crash", [], 0.1)
	var started := Time.get_ticks_msec()
	check("çöken fark edildi", await _until(func() -> bool: return not Net.players.has(b), 25.0))
	print("  çöken oyuncu %.1f sn'de düştü" % ((Time.get_ticks_msec() - started) / 1000.0))
	# Kendi isteğiyle çıkan hemen düşer, o da geri gelebilir.
	await link.ask(c, &"leave", [], 0.1)
	check("ayrılan hemen düştü", await _until(func() -> bool: return not Net.players.has(c), 3.0))
	var c_again := await _join("Can", port)
	await _wait(0.6)
	near("ayrılıp dönen boyunu değiştiremedi", Net.height_of(c_again), others[c], 0.001)

	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 4)
	check("yeni günde herkes normal boyda", _heights().values().all(func(h: float) -> bool: return h == Tuning.HEIGHT_BASE))
	await _wait(0.5)
	await _check_same_heights("yeni gün", [c_again, d])

func test_nobody_there() -> void:
	var pid := _bot("Ada", port)
	equal("oda yoksa vazgeçer", await _exit_of(pid), NetTestBot.exit_code(&"net_connect_failed"))
	check("bozuk adres hemen döner", Net.join("127.0.0.1:abc", "Ada") == ERR_CANT_CONNECT and Net.state == Net.State.OFFLINE)

## İki pencere aynı bilgisayarda aynı kimliği taşır; ikisi de içeride kalmalı.
func test_same_computer_twice() -> void:
	Net.host("Host")
	_bot("Bir", port, ["--token=ayni"])
	await _until(func() -> bool: return Net.players.size() == 2)
	_bot("Iki", port, ["--token=ayni"])
	check("ikisi de içeride", await _until(func() -> bool: return Net.players.size() == 3))
	await _wait(3.0)
	equal("kimse kimseyi düşürmedi", Net.players.size(), 3)
