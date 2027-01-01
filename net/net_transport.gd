class_name NetTransport
extends RefCounted
## Bağlantının alt katmanı. Oyun kodu bunu görmez: tek başına (SoloTransport), Steam
## (SteamTransport) ya da testlerde doğrudan adres (EnetTransport).
## İki kurucu da başarıda MultiplayerPeer, hatada null döndürür.

## create_client null döndürünce session_ended ile bildirilecek neden.
var failure := &"net_connect_failed"
## Girerken host'tan bu kadar sn haber gelmezse bağlantı baştan kurulur. 0 ise kurulmaz.
var retry_after := 0.0
## Host bağlantıyı açtıktan sonra da baştan kurulabilir mi?
var retry_when_open := true
## Host'tan hiç cevap gelmezse bu kadar sn sonra vazgeçilir.
var give_up_after := NetConfig.JOIN_TIMEOUT

func create_host() -> MultiplayerPeer:
	return null

## address: ENet'te "ip" veya "ip:port", Steam'de lobi kimliği. Cevabı bekleyebilir, `await` ile çağrılır.
func create_client(_address: String) -> MultiplayerPeer:
	return null

## Yeni bağlanan taraf için ince ayar (zaman aşımı gibi).
func configure_peer(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass

## Susan oyuncunun oyunu donmuş ama bağlantısı son `within` saniyede ayakta mıydı?
func is_frozen(_peer: MultiplayerPeer, _peer_id: int, _within: float) -> bool:
	return false

## Bağlantının gecikmesi ve kaybı, günlük için. Bilinmiyorsa boş.
func quality(_peer: MultiplayerPeer, _peer_id: int) -> String:
	return ""

## Oturum bitti veya katılmaktan vazgeçildi.
func close() -> void:
	pass
