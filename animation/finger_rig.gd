class_name FingerRig
extends RefCounted
## Parmakları duruştan (HumanPose: FINGERS, LITTLE, THUMB) büker. Her parmak iki kemiktir.
## Modelinde parmak kemiği olmayan karakterde (şato sahibi) hiçbir şey yapmaz.
## Dönüşler model eksenlerinde, kollar iki yana açık ve avuçlar yere bakarkenki duruşa göredir.

const LONG: Array[String] = ["Index", "Middle", "Ring", "Little"]
## Tam kapanınca (1) kökün ve orta eklemin dönüşü, derece.
const CURL := Vector2(82.0, 98.0)
## Tam açılınca (1) her parmağın yana dönüşü, derece; işaret parmağı başparmağa, serçe dışa gider.
const SPREAD: Array[float] = [-15.0, -4.0, 8.0, 20.0]

var ready := false

var _skeleton: Skeleton3D
var _thumbs := PackedVector3Array()       # başparmak köklerinin ele göre yeri
var _size := 1.0
var _bones := PackedInt32Array()          # el sırasıyla: dört uzun parmak, başparmak; her birinde kök ve uç
var _before: Array[Quaternion] = []       # model eksenindeki dönüşü kemiğin eksenine çeviren çarpanlar
var _after: Array[Quaternion] = []

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	for side: String in ["Left", "Right"]:
		for finger: String in LONG + ["Thumb"]:
			for part: String in ["Proximal", "Distal"]:
				var bone := skeleton.find_bone(side + finger + part)
				if bone < 0:
					return
				_bones.append(bone)
				_before.append(_rest(skeleton.get_bone_parent(bone)).inverse())
				_after.append(_rest(bone))
	ready = true
	measure()

## Boy değişince elin ölçüsü de değişir.
func measure() -> void:
	if not ready:
		return
	_thumbs.clear()
	for i: int in [8, 18]:
		_thumbs.append(_skeleton.get_bone_pose_position(_bones[i]))
	_size = _thumbs[0].length() / _skeleton.get_bone_rest(_bones[8]).origin.length()

func _rest(bone: int) -> Quaternion:
	return _skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()

func write(pose: PackedVector3Array) -> void:
	if not ready:
		return
	for side in 2:
		var mirror := Vector3(1.0, 1.0 - 2.0 * side, 1.0 - 2.0 * side)
		var curl := pose[HumanPose.L_FINGERS + side]
		var little := pose[HumanPose.L_LITTLE + side]
		var thumb := pose[HumanPose.L_THUMB + side]
		for finger in LONG.size():
			var shut: float = little.x if finger == 3 else curl[finger]
			var bent := clampf(shut, 0.0, 1.0)
			var fan := SPREAD[finger] * little.y
			# Kapalı parmak yere bakar; yana açılması başka eksendedir.
			_turn(side, finger, 0, Vector3(fan * bent, fan * (1.0 - bent), -CURL.x * shut) * mirror)
			_turn(side, finger, 1, Vector3(0.0, 0.0, -CURL.y * maxf(shut, 0.0)) * mirror)
		var root := pose[HumanPose.L_THUMB_ROOT + side] * Vector3(mirror.y, 1.0, 1.0) * _size
		_skeleton.set_bone_pose_position(_bones[side * 10 + 8], _thumbs[side] + _before[side * 10 + 8] * root)
		_turn(side, 4, 0, Vector3(thumb.x, thumb.y, 0.0) * mirror)
		_turn(side, 4, 1, Vector3(0.0, thumb.z, 0.0) * mirror)

func _turn(side: int, finger: int, part: int, degrees: Vector3) -> void:
	var i := (side * 5 + finger) * 2 + part
	_skeleton.set_bone_pose_rotation(_bones[i], (_before[i] * PoseRig.angles(degrees) * _after[i]).normalized())
