extends NetSessionCase
## Kötü ağda odaya girmek: haber kaybolunca istemci ENet'in seyrelen denemelerini beklemez, baştan bağlanır.

## Bu bağlantı, koşul ilk kez doğru olduğunda iki yönde de ölür. Ötekilerde kayıp yoktur.
func _cut(network: BadNetwork, which: int, condition: Callable) -> void:
	var dead := [false]
	network.loses = func(number: int, _from_host: bool) -> bool:
		dead[0] = dead[0] or condition.call()
		return number == which and dead[0]

## Sanal ağ programı iki bilgisayarı birbirine bağlarken ilk paketler saniyelerce ulaşmayabilir.
func test_first_packets_lost() -> void:
	_cut(_open_bad_network(), 0, func() -> bool: return true)
	Net.host("Host")
	check("ilk denemesi hiç ulaşmayan yine girer", await _join("Ada", bad_port) != 0)

## İlk denemesi host'a varmış ama cevabı kaybolmuş. Son boş yere gelen, kendi eski denemesi yüzünden dışarıda kalmamalı.
func test_answer_lost_at_the_last_seat() -> void:
	var network := _open_bad_network()
	Net.host("Host")
	for bot_name: String in ["Bora", "Can", "Defne"]:
		check("%s girdi" % bot_name, await _join(bot_name, port) != 0)
	var seen: Array = []
	var on_joined := func(id: int) -> void: seen.append(["girdi", id])
	var on_left := func(id: int) -> void: seen.append(["çıktı", id])
	var on_rejoined := func(old_id: int, new_id: int) -> void: seen.append(["döndü", old_id, new_id])
	EventBus.player_joined.connect(on_joined)
	EventBus.player_left.connect(on_left)
	EventBus.player_rejoined.connect(on_rejoined)

	_cut(network, 0, func() -> bool: return not Net._admitted.is_empty())
	var a := await _join("Ada", bad_port)
	check("kabul edildiğini duymayan yine girer", a != 0)
	equal("öteki denemesi odada hiç görünmedi", seen, [["girdi", a]])
	await link.ask(a, &"leave", [], 0.1)
	await _until(func() -> bool: return Net.players.size() == 4)

	seen.clear()
	_cut(network, 2, func() -> bool: return Net.players.size() == Tuning.MAX_PLAYERS)
	var b := await _join("Ece", bad_port)
	check("listeye yazıldığını duymayan yine girer", b != 0)
	var first: int = seen[0][1] if seen else 0
	equal("eskisi çıktı, yerine yenisi geçti", seen, [["girdi", first], ["çıktı", first], ["döndü", first, b], ["girdi", b]])
	if b:
		var report: Dictionary = await link.ask(b, &"report")
		equal("odada bir kez var", report.names.values().filter(func(n: String) -> bool: return n.begins_with("Ece")), ["Ece"])
	EventBus.player_joined.disconnect(on_joined)
	EventBus.player_left.disconnect(on_left)
	EventBus.player_rejoined.disconnect(on_rejoined)

## Odayı kuran yavaş bilgisayar yeni geleni eklerken donabilir. İstemci o arada baştan bağlansa her seferinde yeniden
## donar, kimse giremezdi.
func test_slow_host() -> void:
	Net.host("Host")
	var joined: Array[int] = []
	var on_joined := func(id: int) -> void:
		joined.append(id)
		OS.delay_msec(4000)
	EventBus.player_joined.connect(on_joined)
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	equal("tek denemede", joined, [a] as Array[int])
	EventBus.player_joined.disconnect(on_joined)

## Oyunu ilk kez açan yavaş bilgisayar, odayı kurunca art arda uzun uzun donar. O sırada kapıyı çalan arkadaşı 10
## saniyede vazgeçmez, ENet de cevapsız kalan bağlantıyı 5 saniyede kesmez.
func test_host_frozen_for_long() -> void:
	Net.host("Host")
	var freeze := func(_id: int) -> void: OS.delay_msec(7500)
	get_tree().process_frame.connect(OS.delay_msec.bind(12000), CONNECT_ONE_SHOT)
	(multiplayer as SceneMultiplayer).peer_authenticating.connect(freeze, CONNECT_ONE_SHOT)
	EventBus.player_joined.connect(freeze, CONNECT_ONE_SHOT)
	check("27 sn donan host'un arkadaşı girdi", await _join("Ada", port, 45.0) != 0)

## Üssü ilk kez çizen host 54 saniye, cevap verdikten hemen sonra 9 saniye daha dondu. Kapıda bir dakikayı dolduran
## arkadaşı tam o arada vazgeçmemeli.
func test_host_freezes_again_after_answering() -> void:
	Net.host("Host")
	(multiplayer as SceneMultiplayer).peer_authenticating.connect(func(_id: int) -> void: OS.delay_msec(9000), CONNECT_ONE_SHOT)
	var knocking := NetConfig.FIRST_RUN_LIMIT - 4.0
	check("yeni cevap alan bekler", await _join("Ada", port, 25.0, ["--knocking=%s" % knocking]) != 0)

## Ekran kartı olmayan bilgisayar üssü çizerken 107 saniye dondu. Kapıyı açtıktan sonra donan host'un yaşadığı bilinir:
## bir dakikayı dolduran arkadaşı da beklemeyi sürdürür.
func test_friend_outwaits_the_first_minute() -> void:
	Net.host("Host")
	get_tree().process_frame.connect(OS.delay_msec.bind(10000), CONNECT_ONE_SHOT)
	check("host uyanınca girdi", await _join("Ada", port, 25.0, ["--waited=%s" % (NetConfig.FIRST_RUN_LIMIT - 2.0)]) != 0)
