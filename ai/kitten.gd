class_name Kitten
extends ObstacleCreature
## Yavru kedi. Kararı KittenLitter verir.

const VIEW := "res://animation/kitten_view.tscn"
const MODEL := "res://assets/characters/cat.glb"

var index := 0
var litter: KittenLitter

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	small = true
	name = "Kitten%d" % index
	obstacle_id = KittenLitter.ID
	tag = KittenLitter.TAG
	_show(VIEW, MODEL)

func on_noise(_position: Vector3, heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	# Üçü yan yana uyur; biri hepsinin yerine dinler.
	if index == 0:
		litter.hear(heard, kind, peer_id)
