class_name FakeSession
extends UiSession
## Ağ olmadan menüleri denemek için: dört sahte arkadaş, birkaç saniyelik sahte bağlantı.

const NAMES: Array[String] = ["Mert", "Ayşe", "Can", "Zeynep", "Deniz"]

## Steam düğmelerini denemek için.
@export var steam := false
var steam_closed := false
var friends: Dictionary[int, String] = {}
## Son girilen arkadaş odası.
var joined_room := 0

## Odadaki kişi sayısı; lobiyi denemek için.
var crew := NAMES.size()
var invites := 0
## Askıdan şapka seçenler: kimlik -> şapka.
var hats: Dictionary[int, int] = {}
var _active := false
var _host := true
var _steam_room := false
var _name := NAMES[0]
var _ready_ids: Dictionary[int, bool] = {}


func host(player_name: String) -> Error:
	_name = player_name
	_host = true
	_steam_room = false
	_start()
	return OK


func leave() -> void:
	_active = false
	ended.emit(&"net_left")


func has_steam() -> bool:
	return steam


func host_steam() -> Error:
	var answer := host("Steam")
	_steam_room = true
	return answer


func rooms() -> Dictionary[int, String]:
	return friends


func set_friends(rooms: Dictionary[int, String]) -> void:
	friends = rooms
	rooms_changed.emit()


func join_room(room: int) -> Error:
	if not friends.has(room):
		return ERR_CANT_CONNECT
	joined_room = room
	_name = "Steam"
	_host = false
	get_tree().create_timer(1.5).timeout.connect(_start)
	return OK


func is_steam_closed() -> bool:
	return steam_closed


func is_steam_room() -> bool:
	return _steam_room and _active and _host


func can_invite() -> bool:
	return steam and _active


func invite() -> void:
	invites += 1


func is_host() -> bool:
	return _host


func is_active() -> bool:
	return _active


func roster() -> Dictionary:
	var out := {}
	if _active:
		for i in crew:
			out[i + 1] = { "name": _name if i == 0 else NAMES[i], "slot": i, "hat": hats.get(i + 1, i), "ready": _ready_ids.get(i + 1, i % 2 == 0) }
	return out


func set_ready(ready: bool) -> void:
	_ready_ids[1] = ready
	roster_changed.emit()


func everyone_ready() -> bool:
	return false


func _start() -> void:
	_active = true
	started.emit()
