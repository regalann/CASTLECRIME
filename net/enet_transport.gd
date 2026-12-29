class_name EnetTransport
extends NetTransport
## Doğrudan IP ile bağlantı. Geliştirme ve yerel ağ için.

## Fazladan bağlantı yeri. Dolu odaya gelen "oda dolu" cevabını alabilsin diye; bir de yarım kalan her deneme,
## ENet vazgeçene kadar yarım dakika yer tutar. Oda 25 saniye donarken dört arkadaş 36 kez dener; 28 yetmedi, host
## uyanınca kimse giremedi.
const SPARE_CONNECTIONS := 120

var port: int

func _init(p_port: int = NetConfig.DEFAULT_PORT) -> void:
	port = p_port
	retry_after = NetConfig.JOIN_RETRY

func create_host() -> MultiplayerPeer:
	var peer := EnetPeer.new()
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
	var peer := EnetPeer.new()
	if peer.create_client(host, target_port) != OK:
		return null
	return peer

func configure_peer(peer: MultiplayerPeer, peer_id: int) -> void:
	(peer as EnetPeer).admit(peer_id)
	var enet_peer := (peer as EnetPeer).get_peer(peer_id)
	if enet_peer:
		# ENet gecikme oynayınca hareket ve ses paketlerini kendiliğinden atar, sonra 5 saniyede bir azar azar açılır.
		# Gönderdiğimiz az ve sabit olduğu için kısmanın yararı yok: yavaşlama 0.
		enet_peer.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)

func quality(peer: MultiplayerPeer, peer_id: int) -> String:
	var enet_peer := (peer as EnetPeer).get_peer(peer_id)
	if enet_peer == null:
		return ""
	var loss := enet_peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / ENetPacketPeer.PACKET_LOSS_SCALE
	return "%d ms, kayıp %%%.1f" % [enet_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), loss * 100.0]
