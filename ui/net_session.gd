class_name NetSession
extends UiSession
## Menüleri Net'e bağlar.

var _on_steam := false


func _ready() -> void:
	EventBus.session_started.connect(func() -> void: started.emit())
	EventBus.session_ended.connect(func(reason: StringName) -> void: ended.emit(reason))
	EventBus.lobby_changed.connect(func() -> void: roster_changed.emit())
	EventBus.internet_door_changed.connect(func() -> void: door_changed.emit())
	Net.steam.rooms_changed.connect(func() -> void: rooms_changed.emit())


func host(player_name: String) -> Error:
	_on_steam = false
	return Net.host(player_name)


func join(address: String, player_name: String) -> Error:
	return Net.join(address, player_name)


func leave() -> void:
	Net.leave()


func has_steam() -> bool:
	return Net.steam.is_ready()


func host_steam() -> Error:
	_on_steam = true
	return Net.steam.host()


func can_invite() -> bool:
	return Net.steam.can_invite()


func invite() -> void:
	Net.steam.invite()


func is_host() -> bool:
	return Net.is_host()


func is_active() -> bool:
	return Net.is_online()


func local_id() -> int:
	return Net.my_id()


func roster() -> Dictionary:
	var out := {}
	for id: int in Net.players:
		var player: NetPlayer = Net.players[id]
		out[id] = { "name": player.name, "slot": player.slot, "hat": player.hat, "ready": player.ready }
	return out


func set_ready(ready: bool) -> void:
	Net.set_ready(ready)


func everyone_ready() -> bool:
	return Net.everyone_ready()


func address() -> String:
	return NetAddress.home() if _joined_by_address() else ""


func away_address() -> String:
	return NetAddress.away() if _joined_by_address() else ""


func rooms() -> Dictionary[int, String]:
	return Net.steam.rooms


func join_room(room: int) -> Error:
	return Net.steam.join(room)


func is_steam_closed() -> bool:
	return Net.steam.is_closed()


func is_steam_room() -> bool:
	return Net.is_host() and _on_steam


func door() -> DoorState:
	match Net.door.state:
		NetDoor.State.OPENING:
			return DoorState.OPENING
		NetDoor.State.OPEN:
			return DoorState.OPEN
		NetDoor.State.FAILED:
			return DoorState.FAILED
	return DoorState.CLOSED


func door_address() -> String:
	return Net.door.address


func door_problem() -> StringName:
	return Net.door.problem


## Steam odasına adresle girilmez.
func _joined_by_address() -> bool:
	return Net.is_host() and not _on_steam
