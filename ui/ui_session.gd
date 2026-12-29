class_name UiSession
extends Node
## Menülerin ağdan istediği her şey. Gerçeği net_session.gd, sahtesi demo/fake_session.gd.

@warning_ignore_start("unused_signal", "unused_parameter")
signal started
signal ended(reason_key: StringName)
signal roster_changed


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


## Oyundan çıkışın nedeni oyuncunun kendisiyse uyarı gösterilmez.
func is_own_choice(reason_key: StringName) -> bool:
	return reason_key == &"net_left"
