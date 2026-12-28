class_name Penguin
extends ObstacleCreature
## Sürüdeki bir penguen. Kararı PenguinFlock verir. Durduğu yerde gövdesi yolu kapatır; yürürken içinden geçilir,
## yoksa peşindekiler annelerini köşeye sıkıştırırdı.

const VIEW := "res://animation/penguin_view.tscn"
const MODEL := "res://assets/characters/penguin.glb"
const RADIUS := 0.32
const TALL := 0.9

var index := 0
var stride := 0.0

var _block := StaticBody3D.new()
var _still := 0.0
var _was_at := Vector3.INF

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	small = true
	name = "Penguin%d_%d" % [marker.id, index]
	stride = index * CreatureTuning.PENGUIN_STRIDE / CastleTuning.PENGUIN_COUNT
	_show(VIEW, MODEL)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = RADIUS
	shape.shape.height = TALL
	shape.position.y = TALL * 0.5
	_block.collision_layer = 0
	_block.collision_mask = 0
	_block.add_child(shape)
	add_child(_block)

## Her makinede: yolu kapatmak yerel çarpışmadır, gövdenin durduğu yerden anlaşılır.
func _physics_process(delta: float) -> void:
	var moved := _was_at == Vector3.INF or global_position.distance_to(_was_at) > 0.2 * delta
	_was_at = global_position
	_still = 0.0 if moved else _still + delta
	var solid := _still > CreatureTuning.PENGUIN_BLOCK_AFTER
	if solid and _block.collision_layer == 0 and _someone_inside():
		return
	_block.collision_layer = BodyTuning.LAYER_DOOR if solid else 0

func _someone_inside() -> bool:
	for body in world.thieves.bodies():
		if flat_distance(body.global_position) < RADIUS + 0.45 and absf(body.global_position.y - global_position.y) < 2.0:
			return true
	return false
