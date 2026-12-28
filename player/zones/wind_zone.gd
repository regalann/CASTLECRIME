class_name WindZone
extends BodyZone
## Esinti düğümün önüne doğru (-Z) eser. Boyun etkisi `ObstacleRules.wind_factor`.

@export var active := false

func direction() -> Vector3:
	var ahead := -global_basis.z
	ahead.y = 0.0
	return ahead.normalized()

## Bu oyuncuya eklenen hız (m/sn).
func push_on(body: PlayerBody) -> Vector3:
	if not active:
		return Vector3.ZERO
	var strength := ObstacleRules.wind_factor(body.height)
	if strength <= 0.0 or _behind_friend(body) or _behind_wall(body):
		return Vector3.ZERO
	return direction() * CastleTuning.WIND_PUSH * strength

## Rüzgârın kıpırdatamadığı bir arkadaşın hemen arkasında mı?
func _behind_friend(body: PlayerBody) -> bool:
	for friend: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		if friend == body or friend.height < CastleTuning.TALL:
			continue
		var gap := body.global_position - friend.global_position
		if absf(gap.y) > friend.body_height:
			continue
		gap.y = 0.0
		var behind := gap.dot(direction())
		var aside := (gap - direction() * behind).length()
		if behind > 0.0 and behind <= CastleTuning.WIND_SHELTER and aside <= BodyTuning.WIND_SHELTER_ASIDE:
			return true
	return false

func _behind_wall(body: PlayerBody) -> bool:
	var chest := body.global_position + Vector3.UP * body.body_height * 0.5
	var ray := PhysicsRayQueryParameters3D.create(
			chest, chest - direction() * CastleTuning.WIND_SHELTER, BodyTuning.SOLID)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
