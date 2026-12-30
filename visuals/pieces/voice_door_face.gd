class_name VoiceDoorFace
extends Node
## Konuşan kapının gözleri: önündeki en yakın hırsıza bakar, arada kırpar. Dinlerken gözleri irileşir, sesi beğenmeyince
## gözlerini devirir, açılınca memnun kısılır. Modelde `eye_*` gözbebeği, `lid_*` üst kapaktır; ikisi de göz yuvarlağının
## ortasında döner.

const NEAR := 9.0                    # m, bundan uzaktakine bakmaz
const SEEN := 16.0                   # m, bundan uzaktaki oyuncuya görünmez; kıpırdamaz
const YAW := 0.62                    # rad
const PITCH := 0.36
const FOLLOW := 7.0                  # 1/sn
const SHUT := 1.12                   # rad, kapak bu kadar inince göz kapanır
const LIDS: Dictionary[int, float] = { LockedDoor.LISTENING: -0.24, LockedDoor.REFUSING: 0.42, LockedDoor.UNLOCKED: 0.36 }
const BLINK := 0.17                  # sn
const REST := Vector2(1.4, 5.5)      # sn, iki kırpmanın arası
const ROLL := 1.3                    # sn, gözlerini bir kez devirmesi

var _leaf: Node3D
var _door: LockedDoor
var _eyes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _look := Vector2.ZERO            # rad, (yan, yukarı)
var _droop := 0.0                    # rad
var _blink := 0.0                    # sn, kırpmanın kalanı
var _wait := REST.x
var _rolled := 0.0                   # sn

static func fit(leaf: MeshInstance3D) -> VoiceDoorFace:
	for child in leaf.get_children():
		if child is VoiceDoorFace:
			return child
	var face := VoiceDoorFace.new()
	face._leaf = leaf
	for part: MeshInstance3D in leaf.find_children("eye_*", "MeshInstance3D", true, false):
		face._eyes.append(part)
	for part: MeshInstance3D in leaf.find_children("lid_*", "MeshInstance3D", true, false):
		face._lids.append(part)
	for part: MeshInstance3D in face._eyes + face._lids:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # kıpırdayan gölge ışıkları yorar
	var node := leaf.get_parent()
	while node and node is not LockedDoor:
		node = node.get_parent()
	face._door = node
	leaf.add_child(face)
	return face

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(_leaf.global_position) > SEEN:
		return
	var state := _door.state if _door else 0
	var goal := Vector2.ZERO
	var who := _nearest()
	if who:
		goal = toward(who.global_position + Vector3.UP * who.eye_height())
	_rolled = _rolled + delta if state == LockedDoor.REFUSING else 0.0
	if _rolled > 0.0 and _rolled < ROLL:
		var turn := _rolled / ROLL * TAU
		goal = Vector2(-sin(turn) * YAW, (1.0 - cos(turn)) * 0.5 * PITCH)
	_look = _look.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(REST.x, REST.y)
		_blink = BLINK
	_blink = maxf(_blink - delta, 0.0)
	_droop = lerpf(_droop, LIDS.get(state, 0.0), 1.0 - exp(-FOLLOW * delta))
	_pose(sin(_blink / BLINK * PI))

## Gözün dünyada `point`e bakması için dönmesi gereken açı (yan, yukarı).
func toward(point: Vector3) -> Vector2:
	var middle := Vector3.ZERO
	for eye in _eyes:
		middle += eye.position / _eyes.size()
	var way := _leaf.to_local(point) - middle
	return Vector2(atan2(way.x, maxf(way.z, 0.01)), atan2(way.y, Vector2(way.x, way.z).length())).clamp(Vector2(-YAW, -PITCH), Vector2(YAW, PITCH))

func _pose(closed: float) -> void:
	for eye in _eyes:
		eye.basis = Basis.from_euler(Vector3(-_look.y, _look.x, 0.0))
	# Kapak bakışla birlikte biraz iner ve kalkar.
	var lid := lerpf(_droop - _look.y * 0.45, SHUT, closed)
	for part in _lids:
		part.basis = Basis(Vector3.RIGHT, lid)

func _nearest() -> PlayerBody:
	var best: PlayerBody = null
	var least := NEAR
	for who: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		var at := _leaf.to_local(who.global_position)
		if at.z > 0.0 and absf(at.y) < 3.0 and at.length() < least:
			least = at.length()
			best = who
	return best
