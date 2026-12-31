extends NetSessionCase
## Boylar, kopma ve geri dönme.

## Host eskisini daha düşürmemişken aynı kişi yeniden bağlanır.
func _join_again(bot_name: String, to_port: int, old: int) -> int:
	var before := Net.players.keys()
	_bot(bot_name, to_port)
	await _until(func() -> bool: return not Net.players.has(old) and Net.players.size() == before.size())
	return Net.players.keys().filter(func(id: int) -> bool: return id not in before).back() if Net.players.keys() != before else 0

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
	near("iki kişiden alan, onların verdiği kadar uzadı", Net.height_of(d), Tuning.HEIGHT_BASE * 3 - Net.height_of(a) - Net.height_of(b), 0.01)
	check("iki kişiden alan 2,70 m'yi geçti", Net.height_of(d) > Tuning.HEIGHT_TALL)
	await _wait(0.6)
	await _check_same_heights("üç aktarım sonrası", clients)

	# Kısalan oyuncunun bilgisayarı çöker. Boyu kimseye dağılmaz, dönünce geri alır.
	var short := Net.height_of(a)
	check("veren kısaldı: %.2f" % short, short < Tuning.HEIGHT_BASE - 0.1)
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
	NetTestLink.settle(b)
	link.ask(b, &"crash", [], 0.1)
	var started := Time.get_ticks_msec()
	check("çöken fark edildi", await _until(func() -> bool: return not Net.players.has(b), 25.0))
	print("  çöken oyuncu %.1f sn'de düştü" % ((Time.get_ticks_msec() - started) / 1000.0))
	# Kendi isteğiyle çıkan hemen düşer, o da geri gelebilir.
	await link.ask(c, &"leave", [], 0.1)
	check("ayrılan hemen düştü", await _until(func() -> bool: return not Net.players.has(c), 3.0))
	var c_again := await _join("Can", port)
	await _wait(0.6)
	# Ayrılan, arkadaşlarından aldığı boyu geride bırakır; dönünce normal boyundadır, verenler eksiklerini geri alır.
	check("ayrılan boy almıştı: %.2f" % others[c], others[c] > Tuning.HEIGHT_BASE + 0.1)
	near("ayrılıp dönen, aldığı boyu geride bıraktı", Net.height_of(c_again), Tuning.HEIGHT_BASE, 0.001)
	near("toplam boy değişmedi", spawner.get_node("HeightTransfer").total_height(), Tuning.HEIGHT_BASE * 5, 0.001)

	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 4)
	check("yeni günde herkes normal boyda", _heights().values().all(func(h: float) -> bool: return h == Tuning.HEIGHT_BASE))
	await _wait(0.5)
	await _check_same_heights("yeni gün", [c_again, d])

## İki oyun aynı bilgisayarda açıksa kimlikleri aynıdır. Biri donmuşken giren öteki, onun kopup dönmüş hâli değildir.
func test_second_game_beside_a_frozen_one() -> void:
	Net.host("Host")
	var first := await _join("Ada", port)
	check("birinci oyun girdi", first != 0)
	link.ask(first, &"freeze", [60000])
	check("donmuş", await _until(func() -> bool: return Net.movement.silent_for(first) > NetConfig.GHOST_AFTER, 5.0))
	var second := await _join("Ada", port)
	equal("ikisi de odada", Net.players.keys(), [1, first, second])
	NetTestLink.settle(second)

	# Donan oyun kapatılıp yeniden açılır.
	OS.kill(pids.pop_front())
	await _wait(NetConfig.SIGN_LATE)
	check("kapanan henüz listede", Net.players.has(first))
	var third := await _join_again("Ada", port, first)
	equal("kapatıp açan eski yerini alır, öteki kalır", Net.players.keys(), [1, second, third])

## İnterneti gidip gelen, döndükten sonra daha ilk haberi varmadan yeniden kopabilir.
func test_drops_again_before_first_news() -> void:
	Net.host("Host")
	EventBus.player_joined.connect(func(_id: int) -> void: OS.kill(pids.pop_back()), CONNECT_ONE_SHOT)
	_bot("Ada", port)
	check("istemci girdi", await _until(func() -> bool: return Net.players.size() == 2))
	var first: int = Net.players.keys().back()
	var rejoined: Array = []
	var note := func(old_id: int, new_id: int) -> void: rejoined.append([old_id, new_id])
	EventBus.player_rejoined.connect(note)

	Net.movement._silence[first] += 3.0
	var second := await _join("Ada", port)
	check("3 sn susan daha yükleniyor olabilir, aynı bilgisayardaki ikinci oyun onu atmaz", second != 0 and Net.players.has(first))
	Net.movement._silence[first] += 7.5
	var third := await _join_again("Ada", port, first)
	equal("10 sn sonra dönen eski yerini alır", rejoined, [[first, third]])
	check("öteki oyun odada kaldı", Net.players.has(second))
	EventBus.player_rejoined.disconnect(note)
