class_name ToySoldier
extends ObstacleCreature
## Kurmalı asker. Kararı SoldierSquad verir. Anahtarı çekilen tek tek durur, bu yüzden kendi üye kimliği vardır.

const VIEW := "res://animation/soldier_view.tscn"
const MODEL := "res://assets/characters/toy_soldier.glb"
const EYE := 1.5

var index := 0
## Tören turunun neresinde olduğu, metre.
var lap := 0.0
## obstacle_state_changed ile yalnızca bu askerin durduğunu bildiren kimlik; nokta kimlikleriyle çakışmaz.
var member_id := 0
var unwound := false

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	name = "Soldier%d_%d" % [marker.id, index]
	member_id = member_id_of(marker.id, index)
	_show(VIEW, MODEL)

static func member_id_of(id: int, member: int) -> int:
	return 1000 + id * 10 + member

## Anahtar arkadan çekilir. interact/ önerirken, host uygularken aynı hesabı kullanır.
func can_pull_key(from: Vector3) -> bool:
	return not unwound and flat_distance(from) <= CreatureTuning.SOLDIER_KEY_RANGE and angle_to(from) > CreatureTuning.SOLDIER_KEY_ANGLE
