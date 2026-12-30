class_name WatchingEyes
extends Node
## Kapıdaki bir yüzün gözleri: önündeki en yakın hırsıza bakar, arada kırpar. Modelde `eye_*` gözbebeği, `lid_*` üst
## kapaktır; ikisi de göz yuvarlağının ortasında döner. Yüzün kendisi kapının hâline göre davranır (bkz. `_act`).

const NEAR := 9.0                    # m, bundan uzaktakine bakmaz
const SEEN := 16.0                   # m, bundan uzaktaki oyuncuya görünmez; kıpırdamaz
const TURN := Vector2(0.62, 0.36)    # rad, gözlerin yana ve yukarı en çok dönüşü
const FOLLOW := 7.0                  # 1/sn
const BLINK := 0.17                  # sn
const REST := Vector2(1.4, 5.5)      # sn, iki kırpmanın arası

var _face: Node3D                    # gözlerin bağlı olduğu parça; +Z'ye bakar
var _door: LockedDoor
var _shut := 1.12                    # rad, kapak bu kadar inince göz kapanır
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _look := Vector2.ZERO            # rad, (yan, yukarı)
var _droop := 0.0                    # rad
var _blink := 0.0                    # sn, kırpmanın kalanı
var _wait := REST.x

func _watch(face: Node3D) -> void:
	_face = face
	for part: MeshInstance3D in face.find_children("eye_*", "MeshInstance3D", true, false):
		_eyes.append(part)
	for part: MeshInstance3D in face.find_children("lid_*", "MeshInstance3D", true, false):
		_lids.append(part)
	_no_shadow(_eyes + _lids)
	var node := face.get_parent()
	while node and node is not LockedDoor:
		node = node.get_parent()
	_door = node

## Kıpırdayan gölge ışıkları yorar.
static func _no_shadow(parts: Array[Node3D]) -> void:
	for part in parts:
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(_face.global_position) < SEEN:
		_act(delta, _door.state if _door else 0)

func _act(delta: float, state: int) -> void:
	_look = _look.lerp(_aim(delta, state), 1.0 - exp(-FOLLOW * delta))
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(REST.x, REST.y)
		_blink = BLINK
	_blink = maxf(_blink - delta, 0.0)
	_droop = lerpf(_droop, _lid(state), 1.0 - exp(-FOLLOW * delta))
	_pose(sin(_blink / BLINK * PI))

## Gözlerin döneceği yer (yan, yukarı).
func _aim(_delta: float, _state: int) -> Vector2:
	var who := nearest(_face)
	return toward(_eyes_of(who)) if who else Vector2.ZERO

## Kapağın o hâldeki inişi (rad); eksi değer gözü irileştirir.
func _lid(_state: int) -> float:
	return 0.0

static func _eyes_of(who: PlayerBody) -> Vector3:
	return who.global_position + Vector3.UP * who.eye_height()

## Gözün dünyada `point`e bakması için dönmesi gereken açı (yan, yukarı).
func toward(point: Vector3) -> Vector2:
	var middle := Vector3.ZERO
	for eye in _eyes:
		middle += eye.position / _eyes.size()
	return angle_to(_face.to_local(point) - middle, TURN)

## +Z'den `way` yönüne açı (yan, yukarı), en çok `most` kadar.
static func angle_to(way: Vector3, most: Vector2) -> Vector2:
	return Vector2(atan2(way.x, maxf(way.z, 0.01)), atan2(way.y, Vector2(way.x, way.z).length())).clamp(-most, most)

func _pose(closed: float) -> void:
	for eye in _eyes:
		eye.basis = Basis.from_euler(Vector3(-_look.y, _look.x, 0.0))
	# Kapak bakışla birlikte biraz iner ve kalkar.
	var lid := lerpf(_droop - _look.y * 0.45, _shut, closed)
	for part in _lids:
		part.basis = Basis(Vector3.RIGHT, lid)

## `from`un önündeki en yakın hırsız.
func nearest(from: Node3D) -> PlayerBody:
	var best: PlayerBody = null
	var least := NEAR
	for who: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		var at := from.to_local(who.global_position)
		if at.z > 0.0 and absf(at.y) < 3.0 and at.length() < least:
			least = at.length()
			best = who
	return best
