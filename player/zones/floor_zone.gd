class_name FloorZone
extends BodyZone
## Üstündeki adımı daha gürültülü yapan zemin. Boyla ilgisi `ObstacleRules` içindedir.

## `creaky_floor` veya `gold_floor`; core/castles.gd'deki etiketler.
@export var tag := &"creaky_floor"

func step_mult(height: float) -> float:
	match tag:
		&"creaky_floor":
			return ObstacleRules.creak_mult(height)
		&"gold_floor":
			return CastleTuning.GOLD_MULT
	return 1.0
