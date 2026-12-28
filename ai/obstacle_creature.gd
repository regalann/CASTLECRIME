class_name ObstacleCreature
extends Creature
## Kedi ve sahip dışındaki canlılar. Durumları obstacle_state_changed ile yayılır; bir sürünün
## bütün üyeleri aynı kimliği ve durumu taşır.

## `obstacle_state_changed` ile aynı kimlik ve etiket (core/castles.gd).
var obstacle_id := 0
var tag: StringName
## Anlamı ai/README.md içinde.
var state := 0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	obstacle_id = marker.id
	tag = marker.tag
	add_to_group(&"obstacles")
