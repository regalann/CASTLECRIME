class_name PaceWatch
extends RefCounted
## Oyuncuların yatay hızı, yerlerinden ölçülür: uzaktaki oyuncunun gövdesi host'ta hız taşımaz.

const TELEPORT_SPEED := 20.0  # m/sn; bundan hızlısı ışınlanmadır

var _seen: Dictionary[int, Vector4] = {}  # oyuncu -> son yeri ve yumuşatılmış hızı

func measure(bodies: Array[PlayerBody], delta: float) -> void:
	var here: Dictionary[int, bool] = {}
	for body in bodies:
		var at := body.global_position
		var last: Vector4 = _seen.get(body.peer_id, Vector4(at.x, at.y, at.z, 0.0))
		var speed := Vector2(at.x - last.x, at.z - last.z).length() / delta
		if speed > TELEPORT_SPEED:
			speed = 0.0
		here[body.peer_id] = true
		_seen[body.peer_id] = Vector4(at.x, at.y, at.z, lerpf(last.w, speed, 1.0 - exp(-8.0 * delta)))
	for id: int in _seen.keys():
		if not here.has(id):
			_seen.erase(id)

func speed_of(peer_id: int) -> float:
	return _seen.get(peer_id, Vector4.ZERO).w

func is_running(body: PlayerBody) -> bool:
	return speed_of(body.peer_id) > MovementRules.top_speed(MovementRules.Gait.WALK, body.height) * CreatureTuning.RUN_MARGIN
