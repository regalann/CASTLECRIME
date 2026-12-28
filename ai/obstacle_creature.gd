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

## Host'ta: buna bağlı kol, sürgü veya örtü değişti (switch_changed).
func on_switch(_on: bool, _switch_id: int) -> void:
	pass

func _set_state(value: int) -> void:
	if state != value:
		state = value
		EventBus.obstacle_state_changed.emit(obstacle_id, tag, state)

func _show(scene_path: String, fallback_path: String) -> void:
	_add_view(scene_path, fallback_path)
	view.set(&"obstacle_id", obstacle_id)
	add_child(view)
