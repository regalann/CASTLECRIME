class_name EnetTransport
extends NetTransport
## Doğrudan IP ile bağlantı. Yalnızca testler ve denemeler için: oyuncu bunu menüden açamaz.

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

func is_frozen(peer: MultiplayerPeer, peer_id: int, within: float) -> bool:
	return (peer as EnetPeer).is_frozen(peer_id, within)

func quality(peer: MultiplayerPeer, peer_id: int) -> String:
	var numbers := (peer as EnetPeer).quality(peer_id)
	return "%d ms, kayıp %%%.1f" % [numbers[0], numbers[1] * 100.0] if numbers else ""
