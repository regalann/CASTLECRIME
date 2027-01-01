class_name SteamTransport
extends NetTransport
## Steam üzerinden bağlantı. Modem ayarı gerekmez; adres, lobinin kimliğidir. Her oturuma yenisi açılır.

var _link: SteamLink
var _host_id := 0  # bağlandığımız

func _init(link: SteamLink) -> void:
	_link = link
	retry_after = NetConfig.STEAM_JOIN_RETRY
	retry_when_open = false  # açılan bağlantıyı Steam, oyun donarken de tutar
	# Lobi, kuranın oyunu kapanınca sahip değiştirir; değişmediyse oyun açıktır, donmuşsa uyanması beklenir.
	give_up_after = NetConfig.FIRST_RUN_LIMIT

func create_host() -> MultiplayerPeer:
	var peer: Variant = _link.new_peer()
	if peer.create_host(0) != OK:
		return null
	_link.open_lobby()
	return peer

func create_client(address: String) -> MultiplayerPeer:
	var host_id := await _link.enter_lobby(address.to_int())
	if host_id == 0 or _host_id not in [0, host_id]:
		if _link.last_answer == SteamLink.ENTER_FULL:
			failure = &"net_full"
		return null
	_host_id = host_id
	var peer: Variant = _link.new_peer()
	return peer if peer.create_client(host_id, 0) == OK else null

## Steam bağlantıya kendi iş parçacığından bakar, oyun donunca da cevap verir. Çökeni ve ağı gideni 10 saniyede kendisi
## düşürür; hâlâ bağlı görünen, donmuştur. Daha kısasını bilemeyiz.
func is_frozen(_peer: MultiplayerPeer, _peer_id: int, within: float) -> bool:
	return within >= NetConfig.SILENCE_LIMIT

func close() -> void:
	_link.leave_lobby()
