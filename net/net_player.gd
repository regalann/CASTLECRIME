class_name NetPlayer
extends RefCounted
## Odadaki bir oyuncunun kimlik bilgisi.

var peer_id: int
var name: String
var slot: int  ## 0-4; renk ve doğma noktası için. Ayrılanın yeri yeni gelene geçer.
var ready: bool
var hat: int   ## ThiefView.HATS'taki sırası. Askıdan seçene kadar slot'un şapkasıdır.

func _init(p_peer_id: int, p_name: String, p_slot: int, p_ready := false, p_hat := p_slot) -> void:
	peer_id = p_peer_id
	name = p_name
	slot = p_slot
	ready = p_ready
	hat = p_hat

func to_array() -> Array:
	return [peer_id, name, slot, ready, hat]

static func from_array(a: Array) -> NetPlayer:
	return NetPlayer.new(a[0], a[1], a[2], a[3], a[4])
