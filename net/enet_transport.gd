class_name EnetTransport
extends NetTransport
## Doğrudan IP ile bağlantı. Geliştirme ve yerel ağ için.

## Dolu odaya gelen, "oda dolu" cevabını alabilsin diye fazladan bağlantı yeri.
const SPARE_CONNECTIONS := 4

var port: int

func _init(p_port: int = NetConfig.DEFAULT_PORT) -> void:
	port = p_port

func create_host() -> MultiplayerPeer:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, Tuning.MAX_PLAYERS - 1 + SPARE_CONNECTIONS) != OK:
		return null
	return peer

func create_client(address: String) -> MultiplayerPeer:
	var host := address.strip_edges()
	var target_port := port
	if host.count(":") == 1:
		var port_text := host.get_slice(":", 1)
		host = host.get_slice(":", 0)
		if not port_text.is_valid_int():
			return null
		target_port = port_text.to_int()
	if host.is_empty() or target_port < 1 or target_port > 65535:
		return null
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(host, target_port) != OK:
		return null
	return peer

func configure_peer(peer: MultiplayerPeer, peer_id: int) -> void:
	var enet_peer := (peer as ENetMultiplayerPeer).get_peer(peer_id)
	if enet_peer:
		enet_peer.set_timeout(NetConfig.PEER_TIMEOUT_TRIES, NetConfig.PEER_TIMEOUT_MIN_MS, NetConfig.PEER_TIMEOUT_MAX_MS)
		# ENet gecikme oynayınca hareket ve ses paketlerini kendiliğinden atar, sonra 5 saniyede bir azar azar açılır.
		# Gönderdiğimiz az ve sabit olduğu için kısmanın yararı yok: yavaşlama 0.
		enet_peer.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
