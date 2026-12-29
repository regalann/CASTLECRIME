extends NetSessionCase
## Kendi bağlantımız (EnetPeer): Godot 4.8'in ENetMultiplayerPeer'inde odayı düşüren durumlar.

## Oyunumuz olmayan bir programın bağlantısı.
func _stranger(id: int) -> ENetConnection:
	var socket := ENetConnection.new()
	socket.create_host(1)
	socket.connect_to_host("127.0.0.1", port, 0, id)
	return socket

## Beklenen olay gelene dek dinler; gelen olayı, gelmezse boş döndürür.
func _event(socket: ENetConnection, wanted: ENetConnection.EventType) -> Array:
	var end := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < end:
		var event := socket.service()
		if event[0] == wanted:
			return event
		await get_tree().process_frame
	return []

func test_strangers() -> void:
	Net.host("Host")
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	# Yayın sürümünde host'u çökertebilen bağlantılar: geçersiz ve kullanılan numara.
	for id: int in [0, 1, a, 0x7fffffff + 5]:
		var socket := _stranger(id)
		check("%d numarası geri çevrilir" % id, not (await _event(socket, ENetConnection.EVENT_DISCONNECT)).is_empty())
		socket.destroy()
	var silent := _stranger(777)
	var event := await _event(silent, ENetConnection.EVENT_CONNECT)
	check("tanıtılmayan bağlanır", not event.is_empty())
	if event:
		event[1].send(0, PackedByteArray(), ENetPacketPeer.FLAG_RELIABLE)  # boş paket
		silent.flush()
	await _wait(0.5)
	equal("yabancı odaya girmedi", Net.players.keys(), [1, a])
	check("içerideki oynamayı sürdürüyor", await link.ask(a, &"report") != null)
	silent.destroy()

## Host yeni gün haberini yazıp aynı karede kendi şatosunu kurar; haber karenin bitmesini beklememeli.
func test_messages_leave_at_once() -> void:
	var host := EnetPeer.new()
	equal("oda açıldı", host.create_server(port, 4), OK)
	var friend := _stranger(777)
	var connected := func() -> bool:
		host.poll()
		friend.service()
		return host.get_peer(777) != null
	check("bağlandı", await _until(connected, 3.0))
	host.set_target_peer(777)
	for mode: MultiplayerPeer.TransferMode in [MultiplayerPeer.TRANSFER_MODE_RELIABLE, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED]:
		host.transfer_mode = mode
		equal("yazıldı", host.put_packet(PackedByteArray([mode, 5])), OK)
		OS.delay_msec(20)  # kare bitmiyor
		var event := friend.service()
		check("%d kipindeki haber aynı karede ulaştı" % mode, event[0] == ENetConnection.EVENT_RECEIVE)
		if event[0] == ENetConnection.EVENT_RECEIVE:
			equal("içeriği aynı", event[1].get_packet(), PackedByteArray([mode, 5]))

	# Haberini yollayıp hemen çıkan.
	var left: Array[int] = []
	host.peer_disconnected.connect(func(id: int) -> void: left.append(id))
	var me: ENetPacketPeer = friend.get_peers()[0]
	me.send(0, PackedByteArray([9]), ENetPacketPeer.FLAG_RELIABLE)
	friend.flush()
	OS.delay_msec(20)
	host.poll()
	equal("haberi geldi", host.get_available_packet_count(), 1)
	me.peer_disconnect_now()
	OS.delay_msec(20)
	host.poll()
	equal("çıktığı bir kez bildirildi", left, [777] as Array[int])
	equal("çıkanın paketi oyuna verilmiyor", host.get_available_packet_count(), 0)
	host.close()
	friend.destroy()

## "Kabul bitti" haberi kaybolunca hareket paketleri ondan önce varır. Motor her biri için günlüğe hata yazardı.
func test_movement_before_admission() -> void:
	var host := EnetPeer.new()
	var friend := EnetPeer.new()
	equal("oda açıldı", host.create_server(port, 4), OK)
	equal("bağlanıyor", friend.create_client("127.0.0.1", port), OK)
	var happens := func(condition: Callable) -> bool:
		return await _until(func() -> bool:
			host.poll()
			friend.poll()
			return condition.call(), 3.0)
	check("host onu gördü", await happens.call(func() -> bool: return host.get_peer(friend.get_unique_id()) != null))
	check("o da bağlandı", await happens.call(func() -> bool:
		return friend.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED))
	for way: Array in [["arkadaşa", host, friend], ["host'a", friend, host]]:
		var from: EnetPeer = way[1]
		var to: EnetPeer = way[2]
		var arrived := func() -> bool: return to.get_available_packet_count() == 1
		from.set_target_peer(to.get_unique_id())
		for mode: MultiplayerPeer.TransferMode in [MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED,
				MultiplayerPeer.TRANSFER_MODE_UNRELIABLE, MultiplayerPeer.TRANSFER_MODE_RELIABLE]:
			from.transfer_mode = mode
			from.put_packet(PackedByteArray([mode]))
		check("%s bir paket geldi" % way[0], await happens.call(arrived))
		equal("%s gelen, önemli olandı" % way[0], to.get_packet(), PackedByteArray([MultiplayerPeer.TRANSFER_MODE_RELIABLE]))
		to.admit(from.get_unique_id())
		from.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		from.put_packet(PackedByteArray([7]))
		check("odaya alınınca %s hareket de gelir" % way[0], await happens.call(arrived))
	friend.close()
	host.close()

## Oyunu donan arkadaşa bakan olmazsa hareket ve ses kutusunu doldurur, önemli haber dışarıda kalır; açılınca da gecikmesi
## saniyelerce görünür ve ENet haberi ancak dakikaya yakın bir süre sonra yineler. poll() çağrılmaması donmadır.
func test_frozen_game_keeps_the_line() -> void:
	var host := EnetPeer.new()
	var friend := EnetPeer.new()
	equal("oda açıldı", host.create_server(port, 4), OK)
	equal("bağlanıyor", friend.create_client("127.0.0.1", port), OK)
	var me := friend.get_unique_id()
	check("bağlandılar", await _until(func() -> bool:
		host.poll()
		friend.poll()
		return host.get_peer(me) != null and friend.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 3.0))
	friend.admit(1)
	host.set_target_peer(me)
	var news := func(number: int) -> void:
		host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		host.put_packet(PackedByteArray([number]))
	var voice := PackedByteArray()
	voice.resize(400)
	news.call(1)
	for i in 100:
		host.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		for j in 10:
			voice[0] = 100 + i
			host.put_packet(voice)
		if i == 98:
			news.call(2)
		host.poll()
		await _wait(0.02)
	news.call(3)
	await _wait(0.1)
	friend.poll()
	var got: Array = []
	while friend.get_available_packet_count() > 0:
		got.append(friend.get_packet()[0])
	equal("donarken gelen haberlerin hepsi durur, ses paketlerinden sonuncusu", got, [1, 2, 199, 3])
	host.poll()
	check("gecikmesi şişmedi: %s" % [host.quality(me)], host.quality(me)[0] < 200.0)

	# Host donarken biri bağlanıp vazgeçer, içerideki de çıkar.
	var seen: Array = []
	host.peer_connected.connect(func(id: int) -> void: seen.append(["girdi", id]))
	host.peer_disconnected.connect(func(id: int) -> void: seen.append(["çıktı", id]))
	await _wait(0.8)
	var passer := _stranger(777)
	check("donan host'a da bağlanılır", not (await _event(passer, ENetConnection.EVENT_CONNECT)).is_empty())
	passer.get_peers()[0].peer_disconnect_now()
	friend.close()
	await _wait(0.2)
	host.poll()
	equal("vazgeçen hiç görünmez, çıkan bir kez bildirilir", seen, [["çıktı", me]])
	passer.destroy()
	host = null  # kapatılmadan bırakılan da iş parçacığını durdurur

func test_who_may_enter() -> void:
	const VERSION := "application/config/version"
	var before: String = ProjectSettings.get_setting(VERSION, "")
	ProjectSettings.set_setting(VERSION, "2026.12.28-yeni")
	Net.host("Host")
	const REFUSED := "net_version_mismatch"
	equal("aynı paket girer", await _answer_to(["2026.12.28-yeni", "Ada", "", 7]), "")
	equal("başka paket giremez", await _answer_to(["2026.12.27-eski", "Ada", "", 7]), REFUSED)
	equal("tanıtımı kısa olan eski paketler giremez", await _answer_to(["2026.12.28-yeni", "Ada", ""]), REFUSED)
	equal("sürümünü yazmayan ilk paketler giremez", await _answer_to([1, "Ada", "", 7]), REFUSED)
	equal("çok uzun tanıtım okunmadan reddedilir", await _answer_to(["2026.12.28-yeni", "x".repeat(5000), "", 7]), REFUSED)
	ProjectSettings.set_setting(VERSION, before)

## Kendini böyle tanıtana host'un cevabı; boşsa kabul.
func _answer_to(hello: Array) -> String:
	var peer := EnetPeer.new()
	equal("bağlanıyor", peer.create_client("127.0.0.1", port), OK)
	var api := SceneMultiplayer.new()
	var answers: Array[String] = []
	api.auth_callback = func(_id: int, data: PackedByteArray) -> void: answers.append(data.get_string_from_utf8())
	var introduce := func(id: int) -> void: api.send_auth(id, var_to_bytes(hello))
	api.peer_authenticating.connect(introduce)
	api.multiplayer_peer = peer
	await _until(func() -> bool:
		api.poll()
		return not answers.is_empty(), 5.0)
	api.peer_authenticating.disconnect(introduce)  # yoksa api kendini tutar, silinmez
	api.multiplayer_peer = null
	peer.close()
	return answers[0] if answers else "cevap gelmedi"

## İnternet bir an gidince işletim sistemi yollamayı reddeder; ENet bunu her çağrıda hata olarak bildirir.
class CutOffPeer extends EnetPeer:
	var cut := false
	func _next_event() -> Array:
		return [ENetConnection.EVENT_ERROR, null, 0, 0] if cut else super()

class CutOffTransport extends EnetTransport:
	func create_host() -> MultiplayerPeer:
		var peer := CutOffPeer.new()
		return peer if peer.create_server(port, Tuning.MAX_PLAYERS) == OK else null

func test_send_failure_keeps_the_room() -> void:
	Net.host("Host", CutOffTransport.new(port))
	var peer: CutOffPeer = multiplayer.multiplayer_peer
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	var ended: Array = []
	var note := func(reason: StringName) -> void: ended.append(reason)
	EventBus.session_ended.connect(note)
	peer.cut = true
	Net.set_ready(true)
	await _wait(3.0)
	equal("3 sn yollayamayınca oda kapanmaz", [ended, Net.players.keys()], [[], [1, a]])
	peer.cut = false
	var seen: Variant = await link.ask(a, &"report")
	check("kesintide yazılan haber sonradan ulaştı", seen != null and seen.ready[1])
	link.ask(a, &"run", [Vector2(0, -1), 1.0])
	await _wait(1.5)
	check("oyuncu yürüyor", spawner.bodies[a].global_position.distance_to(Vector3(10, 0, 0)) > 3.0)
	NetTestLink.settle(a)
	peer.cut = true
	check("dönmeyince oyuncu düşer", await _until(func() -> bool: return not Net.players.has(a), NetConfig.SILENCE_LIMIT + 3.0))
	equal("host'un odası yine açık", ended, [])
	EventBus.session_ended.disconnect(note)

## Oturum, gelen bir paketin içinde kapatılabilir.
func test_leaving_inside_a_message() -> void:
	Net.host("Host")
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	link.ask(a, &"leave_now")
	equal("istemci kendi çıktı", await _exit_of(pids[0]), NetTestBot.exit_code(&"net_left"))
	check("host öğrendi", await _until(func() -> bool: return Net.players.size() == 1))

	var b := await _join("Bora", port)
	check("ikinci istemci girdi", b != 0)
	EventBus.lobby_changed.connect(Net.leave, CONNECT_ONE_SHOT)
	link.ask(b, &"set_ready", [true])
	equal("host çıkınca nedeni gider", await _exit_of(pids[1]), NetTestBot.exit_code(&"net_host_lost"))
	check("host kapandı", not Net.is_online() and Net.players.is_empty())
	equal("yeniden oda kurulur", Net.host("Host"), OK)
