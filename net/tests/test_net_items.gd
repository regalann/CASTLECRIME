extends NetSessionCase
## Eşyanın yeri ile alındı ve bırakıldı haberlerinin sırası.

## Bir haber yolda kaybolunca, ENet onu yineleyene kadar aynı kanaldaki sonrakiler de bekler; öteki kanallar akar.
class StalledPeer extends EnetPeer:
	var _waiting: Array[Array] = []
	var stalled := false:
		set(value):
			stalled = value
			while not stalled and _waiting:
				_send.callv(_waiting.pop_front())

	func _send(peer: ENetPacketPeer, channel: int, data: PackedByteArray, flags: int) -> void:
		if stalled and channel == 0:
			_waiting.append([peer, channel, data, flags])
		else:
			super(peer, channel, data, flags)

class StalledTransport extends EnetTransport:
	func create_host() -> MultiplayerPeer:
		var peer := StalledPeer.new()
		return peer if peer.create_server(port, Tuning.MAX_PLAYERS) == OK else null

## Arkadaşın interneti takılırken eşya alınır, atılır ve durur. Durduğu yer alındı ve bırakıldı haberlerini geçerse
## onlarla silinir; duran eşya bir daha gönderilmediği için arkadaşta elin hizasında, havada kalırdı.
func test_thrown_while_the_line_stalls() -> void:
	Net.host("Host", StalledTransport.new(port))
	var peer: StalledPeer = multiplayer.multiplayer_peer
	var item: LootBody = spawner.get_node("Item")
	var net_item: NetItemBody = item.find_children("*", "NetItemBody", true, false)[0]
	var a := await _join("Ada", port)
	check("istemci girdi", a != 0)
	for i in 3:
		var hand := Vector3(i * 5.0, 1.5, -20.0)
		peer.stalled = true
		link.ask(a, &"set_item_synced", [false])
		net_item.synced = false
		link.ask(a, &"drop_item", [hand])
		net_item.synced = true
		item.release(hand, Vector3(3, 2, 0))
		await _wait(0.2)
		check("eşya uçtu ve durdu", await _until(func() -> bool: return item.linear_velocity.length() < 0.001, 5.0))
		await _wait(0.3)
		peer.stalled = false
		check("%d. atış: arkadaş eşyayı durduğu yerde görüyor" % (i + 1), await _until_sees_item(a, item))
