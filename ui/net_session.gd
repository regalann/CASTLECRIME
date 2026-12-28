class_name NetSession
extends UiSession
## Menüleri Net'e bağlar.


func _ready() -> void:
	EventBus.session_started.connect(func() -> void: started.emit())
	EventBus.session_ended.connect(func(reason: StringName) -> void: ended.emit(reason))
	EventBus.lobby_changed.connect(func() -> void: roster_changed.emit())


func host(player_name: String) -> Error:
	return Net.host(player_name)


func join(address: String, player_name: String) -> Error:
	return Net.join(address, player_name)


func leave() -> void:
	Net.leave()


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
		out[id] = { "name": player.name, "slot": player.slot, "ready": player.ready }
	return out


func set_ready(ready: bool) -> void:
	Net.set_ready(ready)


func everyone_ready() -> bool:
	return Net.everyone_ready()


func address() -> String:
	if not Net.is_host():
		return ""
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10.") or ip.begins_with("172."):
			return ip
	return ""
