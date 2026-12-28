class_name GhostRig
extends PoseRig
## Hayaletin iskeleti: gövde açılarla, kollar hedefe uzanarak, etek dışarıdan verilen açılarla çözülür.

enum {
	HIPS, CHEST, HEAD, JAW, L_ARM, L_FOREARM, L_HAND, R_ARM, R_FOREARM, R_HAND, TRAIL_1, TRAIL_2, TRAIL_3,
}
const NAMES: Array[StringName] = [
	&"Hips", &"Chest", &"Head", &"Jaw", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
	&"RightUpperArm", &"RightLowerArm", &"RightHand", &"Trail1", &"Trail2", &"Trail3",
]
const PARENTS: Array[int] = [
	-1, HIPS, CHEST, HEAD, CHEST, L_ARM, L_FOREARM, CHEST, R_ARM, R_FOREARM, HIPS, TRAIL_1, TRAIL_2,
]

var arm_length := 0.0

func _init(for_skeleton: Skeleton3D) -> void:
	super(for_skeleton, NAMES, PARENTS)
	arm_length = _offset[L_FOREARM].length() + _offset[L_HAND].length()

func hips_rest() -> Vector3:
	return _offset[HIPS]

## trail: üç etek kemiğinin öne arkaya ve yana açısı (derece).
func solve(pose: PackedVector3Array, hips: Vector3, trail: PackedVector3Array) -> void:
	at[HIPS] = hips
	turn[HIPS] = angles(pose[GhostPose.BODY_TURN])
	_chain(CHEST, pose[GhostPose.CHEST])
	_follow(HEAD)
	turn[HEAD] = turn[HIPS].slerp(Quaternion.IDENTITY, 0.6) * angles(pose[GhostPose.HEAD])
	_chain(JAW, Vector3(pose[GhostPose.JAW].x, 0.0, 0.0))
	for i in 3:
		_chain(TRAIL_1 + i, trail[i])
	for side in 2:
		var upper := L_ARM + side * 3
		var out := 1.0 - 2.0 * side
		var mirror := Vector3(out, 1.0, 1.0)
		_follow(upper)
		var target := at[upper] + turn[CHEST] * (pose[GhostPose.L_HAND + side] * mirror * arm_length)
		_bend(upper, target, turn[CHEST] * (pose[GhostPose.L_ELBOW + side] * mirror), Vector3(0.0, -out, 0.0))
		turn[upper + 2] = turn[upper + 1] * angles(pose[GhostPose.L_WRIST + side] * Vector3(1.0, out, out))
