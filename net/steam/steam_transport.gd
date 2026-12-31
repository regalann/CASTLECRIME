class_name SteamTransport
extends NetTransport
## Steam üzerinden bağlantı. Modem ayarı gerekmez; adres, lobinin kimliğidir. Her oturuma yenisi açılır.

var _link: SteamLink

func _init(link: SteamLink) -> void:
	_link = link

func create_host() -> MultiplayerPeer:
	var peer: Variant = _link.new_peer()
	if peer.create_host(0) != OK:
		return null
	_link.open_lobby()
	return peer

func create_client(address: String) -> MultiplayerPeer:
	var host_id := await _link.enter_lobby(address.to_int())
	if host_id == 0:
		if _link.last_answer == SteamLink.ENTER_FULL:
			failure = &"net_full"
		return null
	var peer: Variant = _link.new_peer()
	return peer if peer.create_client(host_id, 0) == OK else null

## Steam bağlantıya kendi iş parçacığından bakar, oyun donunca da cevap verir. Çökeni ve ağı gideni 10 saniyede kendisi
## düşürür; hâlâ bağlı görünen, donmuştur. Daha kısasını bilemeyiz.
func is_frozen(_peer: MultiplayerPeer, _peer_id: int, within: float) -> bool:
	return within >= NetConfig.SILENCE_LIMIT

func close() -> void:
	_link.leave_lobby()
