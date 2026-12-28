class_name QuadRig
extends PoseRig
## Dört ayaklı iskeleti (kedi) duruştan kemiğe çevirir. Çözüm sırası: solve_body, solve_leg, write.

enum {
	HIPS, SPINE, CHEST, NECK, HEAD, TAIL_1, TAIL_2, TAIL_3, TAIL_4,
	L_FRONT, L_FRONT_LOWER, L_FRONT_PAW, R_FRONT, R_FRONT_LOWER, R_FRONT_PAW,
	L_BACK, L_BACK_LOWER, L_BACK_PAW, R_BACK, R_BACK_LOWER, R_BACK_PAW,
}
const NAMES: Array[StringName] = [
	&"Hips", &"Spine", &"Chest", &"Neck", &"Head", &"Tail1", &"Tail2", &"Tail3", &"Tail4",
	&"LeftFrontUpperLeg", &"LeftFrontLowerLeg", &"LeftFrontPaw",
	&"RightFrontUpperLeg", &"RightFrontLowerLeg", &"RightFrontPaw",
	&"LeftBackUpperLeg", &"LeftBackLowerLeg", &"LeftBackPaw",
	&"RightBackUpperLeg", &"RightBackLowerLeg", &"RightBackPaw",
]
const PARENTS: Array[int] = [
	-1, HIPS, SPINE, CHEST, NECK, HIPS, TAIL_1, TAIL_2, TAIL_3,
	CHEST, L_FRONT, L_FRONT_LOWER, CHEST, R_FRONT, R_FRONT_LOWER,
	HIPS, L_BACK, L_BACK_LOWER, HIPS, R_BACK, R_BACK_LOWER,
]

func _init(for_skeleton: Skeleton3D) -> void:
	super(for_skeleton, NAMES, PARENTS)

func hips_rest() -> Vector3:
	return _offset[HIPS]

func solve_body(pose: PackedVector3Array, hips: Vector3) -> void:
	at[HIPS] = hips
	turn[HIPS] = angles(pose[QuadPose.BODY_TURN])
	_chain(SPINE, pose[QuadPose.SPINE])
	_chain(CHEST, pose[QuadPose.CHEST])
	var loose := pose[QuadPose.FREE].y
	var head := angles(pose[QuadPose.HEAD])
	_chain(NECK, pose[QuadPose.NECK])
	turn[NECK] = turn[CHEST].slerp(head, 0.5).slerp(turn[NECK], loose) * angles(pose[QuadPose.NECK] * (1.0 - loose))
	_follow(HEAD)
	turn[HEAD] = head.slerp(turn[NECK] * head, loose)
	for i in 4:
		_chain(TAIL_1 + i, pose[QuadPose.TAIL_1 + i])

func shift(by: Vector3) -> void:
	for bone in range(HIPS, TAIL_4 + 1):
		at[bone] += by

## leg: 0 sol ön, 1 sağ ön, 2 sol arka, 3 sağ arka. Dirsek geriye, diz öne bükülür.
func solve_leg(leg: int, ankle: Vector3, paw: Quaternion) -> void:
	var upper := L_FRONT + leg * 3
	var front := leg < 2
	_follow(upper)
	var pole := turn[_parents[upper]] * Vector3(0.25 * (1.0 - 2.0 * (leg % 2)), 0.0, -1.0 if front else 1.0)
	_bend(upper, ankle, pole, Vector3.LEFT if front else Vector3.RIGHT)
	turn[upper + 2] = paw

func leg_joint(leg: int) -> Vector3:
	var upper := L_FRONT + leg * 3
	var parent := _parents[upper]
	return at[parent] + turn[parent] * _offset[upper]
