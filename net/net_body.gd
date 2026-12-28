class_name NetBody
extends Node
## Oyuncu gövdesinin (PlayerBody) çocuğu olur. Bizimkini gönderir, uzaktakini yürütür.

## Bakışın yukarı-aşağı açısı; uzaktaki kafayı çevirmek için.
var pitch := 0.0
## Kendi gövdemizde açının okunduğu kamera; olmayabilir.
var camera: Camera3D

var _body: PlayerBody

func _ready() -> void:
	_body = get_parent() as PlayerBody
	# Gövde bu karede yürüdükten sonra çalışsın.
	process_physics_priority = 100
	_body.reset_height(Net.height_of(_body.peer_id))
	if Net.movement.has_position(_body.peer_id):
		_body.position = _body.get_parent().to_local(Net.movement.position_of(_body.peer_id))
	Net.movement.teleported.connect(_on_teleported)
	_body.push_requested.connect(Net.items.push)

func _physics_process(delta: float) -> void:
	if _body.is_multiplayer_authority() and Net.is_online():
		if camera:
			pitch = camera.rotation.x
		Net.movement.submit_local(_body.global_position, _body.rotation.y, pitch, _body.gait)
	elif not _body.is_multiplayer_authority():
		_follow()
		if Net.is_host():
			Net.movement.allow_push(_body.peer_id, _body.outside_push.length(), delta)

func _follow() -> void:
	var s := Net.movement.sample(_body.peer_id)
	if s == null:
		return
	_body.global_position = s.position
	_body.rotation.y = s.yaw
	_body.gait = clampi(s.gait, 0, MovementRules.Gait.size() - 1) as MovementRules.Gait
	pitch = s.pitch

func _on_teleported(id: int, position: Vector3) -> void:
	if id == _body.peer_id:
		_body.teleport(position)
