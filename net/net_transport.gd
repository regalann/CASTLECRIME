class_name NetTransport
extends RefCounted
## Bağlantının alt katmanı. Oyun kodu bunu görmez; Steam gelince yalnızca yeni bir alt sınıf yazılır.
## İki kurucu da başarıda MultiplayerPeer, hatada null döndürür.

func create_host() -> MultiplayerPeer:
	return null

## address: ENet'te "ip" veya "ip:port", Steam'de lobi kimliği.
func create_client(_address: String) -> MultiplayerPeer:
	return null

## Yeni bağlanan taraf için ince ayar (zaman aşımı gibi).
func configure_peer(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass
