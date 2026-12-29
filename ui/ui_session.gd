class_name UiSession
extends Node
## Menülerin ağdan istediği her şey. Gerçeği net_session.gd, sahtesi demo/fake_session.gd.

@warning_ignore_start("unused_signal", "unused_parameter")
signal started
signal ended(reason_key: StringName)
signal roster_changed
signal door_changed
signal rooms_changed

## Oda kuranın modemindeki kapı. Açılırsa başka evdekiler ek program kurmadan girer.
enum DoorState { CLOSED, OPENING, OPEN, FAILED }


func host(player_name: String) -> Error:
	return ERR_UNAVAILABLE


func join(address: String, player_name: String) -> Error:
	return ERR_UNAVAILABLE


func leave() -> void:
	pass


## Steam açıksa menüde "Steam'de kur" çıkar.
func has_steam() -> bool:
	return false


func host_steam() -> Error:
	return ERR_UNAVAILABLE


## Oda açıldıktan biraz sonra doğru olur; lobi sürekli sorar.
func can_invite() -> bool:
	return false


## Steam'in arkadaş davet penceresini açar.
func invite() -> void:
	pass


func is_host() -> bool:
	return true


func is_active() -> bool:
	return false


func local_id() -> int:
	return 1


## peer_id -> { name, slot, hat, ready }
func roster() -> Dictionary:
	return {}


func set_ready(ready: bool) -> void:
	pass


func everyone_ready() -> bool:
	return true


## Aynı evdeki arkadaşların yazacağı adres; yalnızca host'ta dolu.
func address() -> String:
	return ""


## Uzaktaki arkadaşların yazacağı adres: Radmin VPN gibi bir sanal ağ açıksa dolu.
func away_address() -> String:
	return ""


## Steam arkadaşlarının girilebilecek odaları: oda -> içindeki arkadaşın adı.
func rooms() -> Dictionary[int, String]:
	return {}


## Sonuç adresle girmedeki gibi `started` ya da `ended` ile gelir.
func join_room(_room: int) -> Error:
	return ERR_UNAVAILABLE


## Oyun Steam'li ama Steam kapalı. Açılınca `has_steam()` menü açıkken de doğruya döner.
func is_steam_closed() -> bool:
	return false


## Steam'de kurduğumuz odadayız; arkadaşlar onu ana ekranlarında görür.
func is_steam_room() -> bool:
	return false


func door() -> DoorState:
	return DoorState.CLOSED


## Başka evdekilerin yazacağı internet adresi; yalnızca kapı açıkken dolu.
func door_address() -> String:
	return ""


## Kapı neden açılmadı? Metni bu adla dil dosyalarındadır.
func door_problem() -> StringName:
	return &""


## Oyundan çıkışın nedeni oyuncunun kendisiyse uyarı gösterilmez.
func is_own_choice(reason_key: StringName) -> bool:
	return reason_key == &"net_left"
