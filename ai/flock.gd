class_name Flock
extends RefCounted
## Birlikte karar veren canlılar: kazlar, penguenler, askerler. Üyelerin hepsi aynı kimliği ve durumu taşır.

var obstacle_id := 0
var tag: StringName
var state := 0
var members: Array[ObstacleCreature] = []

var _world: Creatures
var _zone: AABB
var _rounds: Array[Vector3] = []   # devriye noktaları
var _stop := 0                     # sıradaki devriye noktası
var _yaw := 0.0                    # noktanın baktığı yön

func _init(world: Creatures, marker: LevelMarker) -> void:
	_world = world
	obstacle_id = marker.id
	tag = marker.tag
	_yaw = marker.global_rotation.y + PI
	var place := world.level.global_transform
	_zone = place * marker.zone
	for point in marker.path:
		_rounds.append(place * point)

## Üyeleri oluşturur; sahneye Creatures ekler.
func hatch() -> Array[ObstacleCreature]:
	return members

## Başlangıç yerleri; her makinede aynı hesaplanır.
func line_up() -> void:
	pass

## Host'ta her adımda, üyelerden önce.
func think(_delta: float) -> void:
	pass

func on_switch(_on: bool, _switch_id: int) -> void:
	pass

func show_state(value: int) -> void:
	state = value
	for member in members:
		member.state = value

func _set_state(value: int) -> void:
	if state != value:
		show_state(value)
		EventBus.obstacle_state_changed.emit(obstacle_id, tag, value)

func _find_bait(kind: StringName, from: Vector3, reach: float, area := AABB()) -> int:
	for id in _world.baits:
		var bait: Dictionary = _world.baits[id]
		if bait.kind == kind and from.distance_to(bait.position) <= reach \
				and (not area.has_volume() or _inside(area, bait.position)):
			return id
	return 0

func _center() -> Vector3:
	var sum := Vector3.ZERO
	for member in members:
		sum += member.global_position
	return sum / members.size()

func _inside(box: AABB, at: Vector3) -> bool:
	return box.has_point(Vector3(at.x, box.get_center().y, at.z)) and absf(at.y - box.position.y) < box.size.y

func _keep_in(at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, _zone.position.x + 0.3, _zone.end.x - 0.3), at.y, clampf(at.z, _zone.position.z + 0.3, _zone.end.z - 0.3))
