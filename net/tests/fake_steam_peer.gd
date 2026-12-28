class_name FakeSteamPeer
extends MultiplayerPeerExtension
## SteamMultiplayerPeer'in yerine geçer: aynı kurucular, altında ENet. Steam kimliği yerine kapı numarası alır.

static var host_port := 0

var _inner := ENetMultiplayerPeer.new()

func _init() -> void:
	_inner.peer_connected.connect(peer_connected.emit)
	_inner.peer_disconnected.connect(peer_disconnected.emit)

func create_host(_virtual_port: int) -> Error:
	return _inner.create_server(host_port)

func create_client(steam_id: int, _virtual_port: int) -> Error:
	return _inner.create_client("127.0.0.1", steam_id)

func _poll() -> void:
	_inner.poll()

func _close() -> void:
	_inner.close()

func _disconnect_peer(peer: int, force: bool) -> void:
	_inner.disconnect_peer(peer, force)

func _get_connection_status() -> ConnectionStatus:
	return _inner.get_connection_status()

func _get_unique_id() -> int:
	return _inner.get_unique_id()

func _is_server() -> bool:
	return _inner.get_unique_id() == 1

func _is_server_relay_supported() -> bool:
	return true

func _get_available_packet_count() -> int:
	return _inner.get_available_packet_count()

func _get_max_packet_size() -> int:
	return 1 << 24

func _get_packet_peer() -> int:
	return _inner.get_packet_peer()

func _get_packet_channel() -> int:
	return _inner.get_packet_channel()

func _get_packet_mode() -> TransferMode:
	return _inner.get_packet_mode()

func _get_packet_script() -> PackedByteArray:
	return _inner.get_packet()

func _put_packet_script(buffer: PackedByteArray) -> Error:
	return _inner.put_packet(buffer)

func _set_target_peer(peer: int) -> void:
	_inner.set_target_peer(peer)

func _set_transfer_channel(channel: int) -> void:
	_inner.transfer_channel = channel

func _get_transfer_channel() -> int:
	return _inner.transfer_channel

func _set_transfer_mode(mode: TransferMode) -> void:
	_inner.transfer_mode = mode

func _get_transfer_mode() -> TransferMode:
	return _inner.transfer_mode

func _set_refuse_new_connections(enable: bool) -> void:
	_inner.refuse_new_connections = enable

func _is_refusing_new_connections() -> bool:
	return _inner.refuse_new_connections
