class_name EnetPeer
extends MultiplayerPeerExtension
## Godot'nun ENetMultiplayerPeer'inin yerine geçen kendi bağlantımız; altındaki ENet ve paket biçimi aynıdır.
## Godot 4.8'deki iki hata yüzünden var (ikisi de yayın sürümünde denendi):
## - Geçersiz ya da kullanılan numarayla gelen bağlantıda host çöküyor (godot #125744).
##   Sebep reset(); burada reset() ve oda açıkken peer_disconnect_now() çağrılmaz.
## - Tek bir paket yollanamayınca (host'un interneti bir an gidince) oda kapanıp herkes atılıyor (godot #115890).

## Godot'nun ayırdığı kanallar: 0 güvenli, 1 güvensiz. Bizim 1. kanalımız ENet'te 2'dir.
const RESERVED_CHANNELS := 2
## Bir karede işlenecek en çok olay; paket yağdıran biri oyunu donduramaz.
const MAX_EVENTS := 4096
## Yollama hatasından sonra bu kadar ms her yazılanda yollama denenmez, yalnızca karede bir.
const SEND_PAUSE_MS := 100
const NO_ID := 0
const ID_KEY := &"enet_id"
const ADMITTED_KEY := &"admitted"

var _socket: ENetConnection
var _peers: Dictionary[int, ENetPacketPeer] = {}
var _packets: Array[Array] = []  # [gönderen, kanal, kip, veri]
var _status := CONNECTION_DISCONNECTED
var _my_id := NO_ID
var _target := 0
var _channel := 0
var _mode := TRANSFER_MODE_RELIABLE
var _send_failed_at := -SEND_PAUSE_MS

func create_server(port: int, max_clients: int) -> Error:
	if _socket:
		return ERR_ALREADY_IN_USE
	var socket := ENetConnection.new()
	var error := socket.create_host_bound("*", port, max_clients)
	if error == OK:
		_socket = socket
		_my_id = TARGET_PEER_SERVER
		_status = CONNECTION_CONNECTED
	return error

func create_client(address: String, port: int) -> Error:
	if _socket:
		return ERR_ALREADY_IN_USE
	var socket := ENetConnection.new()
	var error := socket.create_host(1)
	if error != OK:
		return error
	_my_id = generate_unique_id()
	var server := socket.connect_to_host(address, port, 0, _my_id)
	if server == null:
		socket.destroy()
		return ERR_CANT_CREATE
	server.set_meta(ID_KEY, TARGET_PEER_SERVER)
	_socket = socket
	_peers[TARGET_PEER_SERVER] = server
	_status = CONNECTION_CONNECTING
	return OK

## Yoksa null.
func get_peer(id: int) -> ENetPacketPeer:
	return _peers.get(id)

## Odaya alma bitti, ondan gelen hareket ve ses paketleri artık geçer. "Kabul bitti" haberi yolda kaybolursa bunlar
## daha önce varır. Motor o ana kadar gelenleri zaten atar, ama her biri için günlüğe bir hata yazar; onun yerine
## burada atılırlar.
func admit(id: int) -> void:
	if _peers.has(id):
		_peers[id].set_meta(ADMITTED_KEY, true)

func _poll() -> void:
	var failures := 0
	for i in MAX_EVENTS:
		# Sinyali dinleyen, bağlantıyı kapatmış olabilir.
		if _socket == null:
			return
		var event := _next_event()
		var peer: ENetPacketPeer = event[1]
		match event[0]:
			ENetConnection.EVENT_CONNECT:
				_on_connect(peer, event[2])
			ENetConnection.EVENT_DISCONNECT:
				_on_disconnect(peer)
			ENetConnection.EVENT_RECEIVE:
				_on_receive(peer, event[3])
			ENetConnection.EVENT_ERROR:
				if _status == CONNECTION_CONNECTING:
					_close()
					return
				# Paket kaybolmuş sayılır, ENet önemlileri yeniden yollar. Hatada ENet ne sıradaki oyuncuya yollar
				# ne de gelenleri okur; yeniden çağırınca kaldığı yerden sürer.
				_send_failed_at = Time.get_ticks_msec()
				failures += 1
				if failures > _peers.size() * 2:
					return
			_:
				return

## Testler yollama hatasını buradan taklit eder.
func _next_event() -> Array:
	return _socket.service()

func _on_connect(peer: ENetPacketPeer, id: int) -> void:
	# ENet'in kendi sınırı yakındaki arkadaşta 5 saniyedir; host odaya alırken ondan uzun donabilir.
	peer.set_timeout(0, NetConfig.PEER_TIMEOUT_MS, NetConfig.PEER_TIMEOUT_MS)
	if not _is_server():
		_status = CONNECTION_CONNECTED
		peer_connected.emit(TARGET_PEER_SERVER)
	elif refuse_new_connections or id < 2 or id > 0x7fffffff or _peers.has(id):
		_say_goodbye(peer)
	else:
		peer.set_meta(ID_KEY, id)
		_peers[id] = peer
		peer_connected.emit(id)

func _on_disconnect(peer: ENetPacketPeer) -> void:
	var id: int = peer.get_meta(ID_KEY, NO_ID)
	# Reddedilen ve bizim çıkardığımız listede yoktur; numarası başkasına geçmiş olabilir.
	if _peers.get(id) != peer:
		return
	var was_connected := _status == CONNECTION_CONNECTED
	_forget(id)
	if was_connected:
		peer_disconnected.emit(id)
	if _my_id != TARGET_PEER_SERVER:
		_close()

## Çıkanın sırada bekleyen paketi oyuna ulaşmaz, yalnızca motora hata yazdırır.
func _forget(id: int) -> void:
	_peers.erase(id)
	_packets = _packets.filter(func(packet: Array) -> bool: return packet[0] != id)

func _on_receive(peer: ENetPacketPeer, channel: int) -> void:
	var flags := peer.get_packet_flags()
	var data := peer.get_packet()
	var id: int = peer.get_meta(ID_KEY, NO_ID)
	# Boş paket MultiplayerPeerExtension'da hata sayılır ve arkasındakileri bekletir.
	if _peers.get(id) != peer or data.is_empty():
		return
	var mode := TRANSFER_MODE_UNRELIABLE_ORDERED
	if flags & ENetPacketPeer.FLAG_RELIABLE:
		mode = TRANSFER_MODE_RELIABLE
	elif flags & ENetPacketPeer.FLAG_UNSEQUENCED:
		mode = TRANSFER_MODE_UNRELIABLE
	if mode != TRANSFER_MODE_RELIABLE and not peer.has_meta(ADMITTED_KEY):
		return
	_packets.append([id, maxi(channel - RESERVED_CHANNELS + 1, 0), mode, data])

func _put_packet_script(data: PackedByteArray) -> Error:
	if _status != CONNECTION_CONNECTED:
		return ERR_UNCONFIGURED
	var flags := ENetPacketPeer.FLAG_RELIABLE
	match _mode:
		TRANSFER_MODE_UNRELIABLE:
			flags = ENetPacketPeer.FLAG_UNSEQUENCED | ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT
		TRANSFER_MODE_UNRELIABLE_ORDERED:
			flags = ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT
	var channel := 0 if _mode == TRANSFER_MODE_RELIABLE else 1
	if _channel > 0:
		channel = RESERVED_CHANNELS + _channel - 1
	if _target > 0:
		# Az önce ayrılmışsa söylenecek kimse yok, hata değil.
		_send(_peers.get(_target), channel, data, flags)
	else:
		for id in _peers:
			if id != -_target:
				_send(_peers[id], channel, data, flags)
	# Kare sonu beklenmez: yeni gün haberini yazan host, hemen ardından şatosunu kurarken yarım saniye donabilir.
	if Time.get_ticks_msec() - _send_failed_at >= SEND_PAUSE_MS:
		_socket.flush()
	return OK

## Ayrılmakta olana yollamak motor hatası verir ve belleği geri bırakmaz (godot #126923).
func _send(peer: ENetPacketPeer, channel: int, data: PackedByteArray, flags: int) -> void:
	if peer and peer.get_state() == ENetPacketPeer.STATE_CONNECTED:
		peer.send(channel, data, flags)

func _disconnect_peer(id: int, _force: bool) -> void:
	var peer := get_peer(id)
	if peer == null:
		return
	_forget(id)
	_say_goodbye(peer)
	if not _is_server():
		_close()

func _say_goodbye(peer: ENetPacketPeer) -> void:
	peer.peer_disconnect()
	peer.set_timeout(0, NetConfig.GOODBYE_MS, NetConfig.GOODBYE_MS)
	_socket.flush()

func _close() -> void:
	if _socket == null:
		return
	_socket.flush()
	for id in _peers:
		if _peers[id].get_state() == ENetPacketPeer.STATE_CONNECTED:
			_peers[id].peer_disconnect_now()
	_socket.destroy()
	_socket = null
	_peers.clear()
	_packets.clear()
	_status = CONNECTION_DISCONNECTED
	_my_id = NO_ID

func _get_available_packet_count() -> int:
	return _packets.size()

func _get_packet_peer() -> int:
	return _packets[0][0]

func _get_packet_channel() -> int:
	return _packets[0][1]

func _get_packet_mode() -> TransferMode:
	return _packets[0][2]

func _get_packet_script() -> PackedByteArray:
	return _packets.pop_front()[3]

func _get_max_packet_size() -> int:
	return 1 << 24

func _set_target_peer(id: int) -> void:
	_target = id

func _set_transfer_channel(channel: int) -> void:
	_channel = channel

func _get_transfer_channel() -> int:
	return _channel

func _set_transfer_mode(mode: TransferMode) -> void:
	_mode = mode

func _get_transfer_mode() -> TransferMode:
	return _mode

func _get_connection_status() -> ConnectionStatus:
	return _status

func _get_unique_id() -> int:
	return _my_id

func _is_server() -> bool:
	return _my_id == TARGET_PEER_SERVER

func _is_server_relay_supported() -> bool:
	return true
