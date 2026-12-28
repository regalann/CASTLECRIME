class_name PoseRig
extends RefCounted
## İskelet çözücülerinin ortak bölümü (HumanRig, QuadRig). Dönüşler model eksenlerinde,
## dinlenme duruşuna göre tutulur; kemiklerin kendi eksenleri yalnızca write() içinde işe girer.

## Diz ve dirsek hiçbir zaman tam kilitlenmez.
const STRAIGHT := 0.998

var skeleton: Skeleton3D
## Kemik başlarının model uzayındaki yeri ve dinlenme duruşuna göre dönüşü.
var at := PackedVector3Array()
var turn: Array[Quaternion] = []

var _names: Array[StringName]
var _parents: Array[int]
var _index := PackedInt32Array()
var _rest: Array[Quaternion] = []
var _parent_rest_inverse: Array[Quaternion] = []
var _offset := PackedVector3Array()

func _init(for_skeleton: Skeleton3D, names: Array[StringName], parents: Array[int]) -> void:
	skeleton = for_skeleton
	_names = names
	_parents = parents
	at.resize(names.size())
	_offset.resize(names.size())
	for i in names.size():
		var bone := skeleton.find_bone(names[i])
		assert(bone >= 0, "Eksik kemik: %s" % names[i])
		_index.append(bone)
		turn.append(Quaternion.IDENTITY)
		_rest.append(skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())
		_parent_rest_inverse.append(_rest[parents[i]].inverse() if parents[i] >= 0 else Quaternion.IDENTITY)
	measure()

## Kemik araları değişince (boy değişimi) çağrılır.
func measure() -> void:
	for i in _names.size():
		_offset[i] = _parent_rest_inverse[i].inverse() * skeleton.get_bone_pose_position(_index[i])

static func angles(degrees: Vector3) -> Quaternion:
	return Quaternion.from_euler(degrees * (PI / 180.0))

func bone_transform(bone: int) -> Transform3D:
	return Transform3D(Basis(turn[bone]), at[bone])

## Kök kemik 0'dır; yalnızca onun yeri yazılır, ötekilerin arası iskeletten gelir.
func write() -> void:
	skeleton.set_bone_pose_position(_index[0], at[0])
	for i in _names.size():
		var parent := _parents[i]
		var local := turn[parent].inverse() * turn[i] if parent >= 0 else turn[i]
		skeleton.set_bone_pose_rotation(_index[i], (_parent_rest_inverse[i] * local * _rest[i]).normalized())

func _chain(bone: int, degrees: Vector3) -> void:
	_follow(bone)
	turn[bone] = turn[_parents[bone]] * angles(degrees)

func _follow(bone: int) -> void:
	var parent := _parents[bone]
	at[bone] = at[parent] + turn[parent] * _offset[bone]

## İki kemikle (upper, upper + 1) hedefe uzanır. pole: eklemin baktığı yön, hinge: dinlenirkenki dönme ekseni.
func _bend(upper: int, target: Vector3, pole: Vector3, hinge: Vector3) -> void:
	var lower := upper + 1
	var first := _offset[lower].length()
	var second := _offset[upper + 2].length()
	var way := target - at[upper]
	var reach := clampf(way.length(), absf(first - second) + 0.02 * first, (first + second) * STRAIGHT)
	way = way.normalized() if way.length_squared() > 1e-8 else Vector3.DOWN
	var side := pole - way * pole.dot(way)
	side = side.normalized() if side.length_squared() > 1e-8 else _any_side(way)
	var along_way := (first * first + reach * reach - second * second) / (2.0 * reach)
	var joint := way * along_way + side * sqrt(maxf(first * first - along_way * along_way, 0.0))
	var normal := side.cross(way)
	turn[upper] = _frame(joint.normalized(), normal, _offset[lower].normalized(), hinge)
	turn[lower] = _frame((way * reach - joint).normalized(), normal, _offset[upper + 2].normalized(), hinge)
	at[lower] = at[upper] + joint
	at[upper + 2] = at[upper] + way * reach

## along ve hinge yönlerini way ve normal'e taşıyan dönüş.
static func _frame(way: Vector3, normal: Vector3, along: Vector3, hinge: Vector3) -> Quaternion:
	var rest := Basis(along, hinge, along.cross(hinge))
	return (Basis(way, normal, way.cross(normal)) * rest.inverse()).get_rotation_quaternion()

static func _any_side(way: Vector3) -> Vector3:
	return way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
