class_name FakeSteam
extends RefCounted
## GodotSteam'in kullandığımız kadarının yerine geçer. Lobi kimliği, aynı bilgisayardaki ENet kapısıdır.
## Cevaplar gerçeğindeki gibi çağrının içinde değil, run_callbacks'te gelir.

signal lobby_created(result: int, lobby_id: int)
signal lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int)
signal join_requested(lobby_id: int, friend_id: int)

const MY_ID := 7

var init_status := 0
var create_result := 1
var enter_response := 1
## Doluyken cevaplar bekler.
var silent := false
var left: Array[int] = []
var invited_to: Array[int] = []

var _name: String
var _own_lobby: int
var _callbacks: Array[Callable] = []

func _init(persona := "", own_lobby := 0) -> void:
	_name = persona
	_own_lobby = own_lobby
	FakeSteamPeer.host_port = own_lobby

func steamInitEx(_app_id: int, _embed_callbacks: bool) -> Dictionary:
	return {"status": init_status, "verbal": "deneme"}

func run_callbacks() -> void:
	if silent:
		return
	var due := _callbacks
	_callbacks = []
	for callback in due:
		callback.call()

func getPersonaName() -> String:
	return _name

func getSteamID() -> int:
	return MY_ID

func getLobbyOwner(lobby_id: int) -> int:
	return MY_ID if lobby_id == _own_lobby else lobby_id

func createLobby(_type: int, _max_members: int) -> void:
	_callbacks.append(func() -> void:
		lobby_created.emit(create_result, _own_lobby if create_result == 1 else 0)
		if create_result == 1:
			lobby_joined.emit(_own_lobby, 0, false, 1))

func joinLobby(lobby_id: int) -> void:
	_callbacks.append(func() -> void: lobby_joined.emit(lobby_id, 0, false, enter_response))

func leaveLobby(lobby_id: int) -> void:
	left.append(lobby_id)

func activateGameOverlayInviteDialog(lobby_id: int) -> void:
	invited_to.append(lobby_id)
