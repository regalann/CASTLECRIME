extends NetSessionCase
## Hareket ve eşyalar.

func test_five_players_move_and_items() -> void:
	var clients := await _full_room()
	if clients.is_empty():
		return
	var a: int = clients[0]
	var b: int = clients[1]
	var c: int = clients[2]
	var d: int = clients[3]

	var item: LootBody = spawner.get_node("Item")
	for id: int in clients:
		check("%d önceden taşınmış eşyayı yerinde buldu" % id, await _until_sees_item(id, item))

	# Hareket. Host düşük kare hızında: bir karede birkaç fizik adımı çalışır, arkadaşın adımları yine sayılmalı.
	noises.clear()
	Engine.max_fps = 25
	const RUN_TIME := 6.0
	link.ask(a, &"run", [Vector2(0, 1), RUN_TIME])
	# Emir kötü ağda kaybolup bir saniye geç varabilir; ölçüm koşu başlayınca başlar.
	check("koşu başladı", await _until(func() -> bool: return spawner.bodies[a].global_position.z > 1.0))
	await _wait(0.5)
	# Üç paketin art arda kaybolduğu saniyede sıçrama kaçınılmazdır; ortanca, olağan görüntüyü ölçer.
	var jumps: Array[float] = []
	for i in 3:
		var watched: Dictionary = await link.ask(b, &"watch", [a, Tuning.SPEED_RUN, 1.0])
		jumps.append(watched.worst)
		check("koşan arkadaş %.1f sn'de ilerliyor: %.1f m" % [watched.seconds, watched.distance],
				absf(watched.distance - Tuning.SPEED_RUN * watched.seconds) < 1.5)
	jumps.sort()
	check("koşan arkadaş akıcı görünür, saniyelerin en büyük sıçraması: %s m" % [jumps], jumps[1] < 0.4)
	await _wait(2.5)
	var own: Dictionary = await link.ask(a, &"report")
	var ran: float = own.positions[a].z
	check("geri çekilmeden koştu: %.1f m" % ran, ran > Tuning.SPEED_RUN * (RUN_TIME - 0.3))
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
	await _wait(2.5)
	for id: int in clients:
		check("%d eşyayı aynı yerde görüyor" % id, await _until_sees_item(id, item))
	var hits := noises.filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.ITEM).size()
	check("eşya düştü ve ses çıkardı", item.global_position.y < 0.5 and hits > 0)
	for id: int in clients:
		var view: Dictionary = await link.ask(id, &"report")
		equal("%d çarpmaları bir kez duydu" % id, view.events.filter(func(e: Array) -> bool:
			return e[0] == &"noise_made" and e[1][2] == EventBus.NoiseKind.ITEM).size(), hits)

	# İstemci eşyayı iter: eşya host'ta yürür. Yüklü makinede yavaş gider; süreye değil sonuca bakılır.
	item.release(Vector3(100, 0.3, 0))
	Net.movement.teleport(a, Vector3(100, 0, -1))
	await _wait(1.0)
	link.ask(a, &"run", [Vector2(0, 1), 30.0])
	check("istemci eşyayı itti", await _until(func() -> bool: return item.global_position.z > 2.0))
	await link.ask(a, &"run", [Vector2.ZERO, 0.0])

	# Host'un oyunu bir an donarsa birikmiş itmeler aynı karede işlenir; eşya yine iteninden hızlı gitmez.
	item.release(Vector3(120, 0.3, 0))
	Net.movement.teleport(c, Vector3(120, 0, -1))
	await _wait(1.0)
	link.ask(c, &"push_item")
	await _wait(0.1)
	OS.delay_msec(700)
	var fastest := 0.0
	for i in 60:
		await get_tree().physics_frame
		fastest = maxf(fastest, item.linear_velocity.z)
	check("topluca gelen itmeler eşyayı fırlatmaz: %.1f m/sn" % fastest, fastest > 1.0 and fastest < Net.movement.top_speed(c) * 1.05)
	Net.movement.teleport(b, Vector3(120, 0, -20))
	check("bırakılan eşya durdu", await _until(func() -> bool: return item.linear_velocity.length() < 0.001))
	var rest := item.global_position
	await link.ask(b, &"push_item")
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
	check("bırakılan eşya yeni yerinde", await _until_sees_item(a, item))

## Kötü ağda kaybolan paket yeniden gönderilene kadar saniyeler geçebilir; önemli olan sonunda varması.
func _until_sees_item(id: int, item: LootBody) -> bool:
	var deadline := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < deadline:
		var view: Variant = await link.ask(id, &"report")
		if view != null and view.item.distance_to(item.global_position) < 0.02:
			return true
		await _wait(0.1)
	return false

## Yavaş bilgisayarda bir karede birkaç fizik adımı art arda çalışır; arkadaşları onu yine düzgün görmeli.
func test_slow_computer() -> void:
	Net.host("Host")
	var slow := await _join("Yavaş", port)
	var other := await _join("Ada", port)
	check("iki istemci girdi", slow != 0 and other != 0)
	if slow == 0 or other == 0:
		return
	await link.ask(slow, &"set_fps", [10])
	link.ask(slow, &"run", [Vector2(0, 1), 6.0])
	await _wait(1.0)
	for frozen: bool in [false, true]:
		var how := "izleyen bir an donunca" if frozen else "izlerken"
		if frozen:
			get_tree().create_timer(0.3).timeout.connect(func() -> void: link.ask(other, &"freeze", [1100]))
		var seen: Dictionary = await link.ask(other, &"watch", [slow, Tuning.SPEED_RUN, 1.0])
		check("%s yavaş bilgisayardaki arkadaş ileri zıplamaz: %.2f m" % [how, seen.worst], seen.worst < 0.6)
		check("%s ilerlemesi doğru, %.1f sn'de %.1f m" % [how, seen.seconds, seen.distance],
				absf(seen.distance - Tuning.SPEED_RUN * seen.seconds) < 1.5)

## Şato yüklerken donan veya gecikmesi oynayan arkadaşa hareket ve ses yine de tam gitmeli.
func test_packets_after_freeze() -> void:
	_open_bad_network()
	Net.host("Host")
	for entry: Array in [["Ada", port], ["Bora", bad_port]]:
		var id := await _join(entry[0], entry[1])
		check("%s girdi" % entry[0], id != 0)
		if id == 0:
			return
		await _wait(0.5)
		link.ask(id, &"freeze", [1200])
		await _wait(1.4)
		var got: Variant = await link.ask(id, &"count_moves", [1, 2.0])
		var expected := NetConfig.MOVE_SEND_RATE * 2.0
		check("%s donduktan sonra paketlerin çoğunu aldı: %s / %d" % [entry[0], got, expected], got != null and got > expected * 0.8)

## Yer değiştiren iki oyuncudan biri, öteki daha gitmemişken konur; motor onu ilk adımda yarım metre dışarı iter.
## Host bunu hile sanıp geri çekerse oyuncu titrer.
func test_landing_where_a_friend_was() -> void:
	Net.host("Host")
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	if a == 0:
		return
	var placed: Array[int] = []
	var count := func(id: int, _position: Vector3) -> void: placed.append(id)
	Net.movement.teleported.connect(count)
	for height: float in [Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL]:
		for id: int in Net.players:
			EventBus.height_changed.emit(id, height)
		await _wait(1.2)
		for friend_first: bool in [true, false]:
			var here := Vector3(randf_range(40.0, 60.0), 0.0, 40.0)
			Net.movement.teleport(1, here)
			await _wait(0.4)
			placed.clear()
			for id: int in ([1, a] if friend_first else [a, 1]):
				Net.movement.teleport(id, here if id == a else here + Vector3(5, 0, 0))
			await _wait(0.6)
			equal("%.2f m boyunda konan geri çekilmez (arkadaşı %s)" % [height, "önce gitti" if friend_first else "sonra gitti"],
					placed.count(a), 1)
	Net.movement.teleported.disconnect(count)

	# O yarım metrelik pay yalnızca host koyunca verilir. Geri çekilene de verilse hile yapan onu her seferinde alırdı.
	Net.movement.teleport(a, Vector3(40, 0, 60))
	var began := Time.get_ticks_msec()
	await link.ask(a, &"dash", [0.7, 2.5])
	var most := Net.movement.max_speed(a) * (Time.get_ticks_msec() - began) / 1000.0 + NetConfig.LANDING_ROOM
	var got := Net.movement.position_of(a).distance_to(Vector3(40, 0, 60))
	check("hızlı atlayan, koşandan uzağa gidemez: %.1f / %.1f m" % [got, most], got > 5.0 and got <= most)

## Rüzgârı arkasına alan, tek başına koşanın sınırını aşar; esinti iki makinede aynı anda başlayıp bitmez.
## Süreye değil sonuca bakar: komutlar kötü ağda geç ulaşır, yavaş makinede oyun ağır akar.
func test_run_with_wind() -> void:
	_open_bad_network()
	Net.host("Host")
	var a := await _join("Ada", bad_port)
	check("istemci girdi", a != 0)
	if a == 0:
		return
	await _wait(0.5)
	EventBus.height_changed.emit(a, CastleTuning.WIND_FULL_HEIGHT)
	# Cevap, aynı hattan önce giden boydan sonra gelir.
	await link.ask(a, &"report")
	var pulled_back: Array = []
	var count := func(id: int, position: Vector3) -> void: pulled_back.append([id, position])
	Net.movement.teleported.connect(count)
	var start := Net.movement.position_of(a)
	link.ask(a, &"run", [Vector2(0, 1), 30.0])
	check("koşmaya başladı", await _until(func() -> bool: return start.distance_to(Net.movement.position_of(a)) > 2.0))

	NetTestBot.set_wind(spawner, true)
	await link.ask(a, &"wind", [true])
	# Denetim en çok SPEED_BUDGET_TIME kadar yol biriktirir. Esinti başladığından beri bundan fazlasını
	# ancak savrulan gider; rüzgâr payı verilmese host onu o noktaya varmadan geri çekerdi.
	var from := Net.movement.position_of(a)
	var began := Time.get_ticks_msec()
	var limit := MovementSync.speed_limit(CastleTuning.WIND_FULL_HEIGHT)
	var beyond := func() -> bool:
		var seconds := (Time.get_ticks_msec() - began) / 1000.0
		return from.distance_to(Net.movement.position_of(a)) > limit * (seconds + NetConfig.SPEED_BUDGET_TIME)
	check("rüzgâr, tek başına koşanın gidemeyeceği kadar götürdü", await _until(beyond))
	print("  rüzgârla %.1f sn'de %.1f m" % [(Time.get_ticks_msec() - began) / 1000.0, from.distance_to(Net.movement.position_of(a))])

	# Esinti host'ta önce biter; istemci bir süre daha savrulur.
	NetTestBot.set_wind(spawner, false)
	link.ask(a, &"wind", [false])
	await _wait(1.5)
	Net.movement.teleported.disconnect(count)
	equal("rüzgârda koşan geri çekilmez", pulled_back, [])
