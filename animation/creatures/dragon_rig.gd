class_name DragonRig
extends PoseRig
## Ejderha iskeletini duruştan kemiğe çevirir. Çözüm sırası: solve_body, solve_leg, write.

enum {
	HIPS, SPINE, CHEST, NECK_1, NECK_2, NECK_3, NECK_4, HEAD, JAW,
	TAIL_1, TAIL_2, TAIL_3, TAIL_4, TAIL_5, TAIL_6,
	L_WING_1, L_WING_2, L_WING_3, R_WING_1, R_WING_2, R_WING_3,
	L_FRONT, L_FRONT_LOWER, L_FRONT_PAW, R_FRONT, R_FRONT_LOWER, R_FRONT_PAW,
	L_BACK, L_BACK_LOWER, L_BACK_PAW, R_BACK, R_BACK_LOWER, R_BACK_PAW,
}
const NAMES: Array[StringName] = [
	&"Hips", &"Spine", &"Chest", &"Neck1", &"Neck2", &"Neck3", &"Neck4", &"Head", &"Jaw",
	&"Tail1", &"Tail2", &"Tail3", &"Tail4", &"Tail5", &"Tail6",
	&"LeftWing1", &"LeftWing2", &"LeftWing3", &"RightWing1", &"RightWing2", &"RightWing3",
	&"LeftFrontUpperLeg", &"LeftFrontLowerLeg", &"LeftFrontPaw",
	&"RightFrontUpperLeg", &"RightFrontLowerLeg", &"RightFrontPaw",
	&"LeftBackUpperLeg", &"LeftBackLowerLeg", &"LeftBackPaw",
	&"RightBackUpperLeg", &"RightBackLowerLeg", &"RightBackPaw",
]
const PARENTS: Array[int] = [
	-1, HIPS, SPINE, CHEST, NECK_1, NECK_2, NECK_3, NECK_4, HEAD,
	HIPS, TAIL_1, TAIL_2, TAIL_3, TAIL_4, TAIL_5,
	CHEST, L_WING_1, L_WING_2, CHEST, R_WING_1, R_WING_2,
	CHEST, L_FRONT, L_FRONT_LOWER, CHEST, R_FRONT, R_FRONT_LOWER,
	HIPS, L_BACK, L_BACK_LOWER, HIPS, R_BACK, R_BACK_LOWER,
]
## Kapalı kanadın kemikleri nereye bakar (sol): yukarı-arkaya, sonra gövde boyunca aşağı.
const FOLDED: Array[Vector3] = [Vector3(0.30, 0.50, -0.80), Vector3(0.10, -0.12, -1.0), Vector3(0.0, -0.30, -1.0)]
## Kanat ucunun dinlenirken baktığı yön (sol); ondan sonra kemik yoktur.
const WING_TIP := Vector3(0.70, -0.45, -0.65)

var paw_height := 0.0

var _fold: Array[Quaternion] = []

func _init(for_skeleton: Skeleton3D) -> void:
	super(for_skeleton, NAMES, PARENTS)
	paw_height = skeleton.get_bone_global_rest(_index[L_BACK_PAW]).origin.y
	for side: float in [1.0, -1.0]:
		var mirror := Vector3(side, 1.0, 1.0)
		for i in 3:
			var along := (_offset[L_WING_2 + i] if i < 2 else WING_TIP) * (mirror if side < 0.0 and i == 2 else Vector3.ONE)
			if side < 0.0 and i < 2:
				along = _offset[R_WING_2 + i]
			# Zar açıkken arkaya aşağı, kapalıyken gövdenin yanından düz aşağı sarkar.
			_fold.append(_carry(along, Vector3(0.0, -0.75, -0.65), FOLDED[i] * mirror, Vector3(0.35 * side, -1.0, 0.0)))

## along ve trail yönlerini to_along ve to_trail'e taşıyan dönüş.
static func _carry(along: Vector3, trail: Vector3, to_along: Vector3, to_trail: Vector3) -> Quaternion:
	return (_axes(to_along, to_trail) * _axes(along, trail).inverse()).get_rotation_quaternion()

static func _axes(along: Vector3, trail: Vector3) -> Basis:
	var x := along.normalized()
	var y := (trail - x * x.dot(trail)).normalized()
	return Basis(x, y, x.cross(y))

func hips_rest() -> Vector3:
	return _offset[HIPS]

func solve_body(pose: PackedVector3Array, hips: Vector3) -> void:
	at[HIPS] = hips
	turn[HIPS] = angles(pose[DragonPose.BODY_TURN])
	_chain(SPINE, pose[DragonPose.SPINE])
	_chain(CHEST, pose[DragonPose.CHEST])
	for i in 5:
		_follow(NECK_1 + i)
		turn[NECK_1 + i] = angles(pose[DragonPose.NECK_1 + i])
	_chain(JAW, Vector3(pose[DragonPose.JAW].x, 0.0, 0.0))
	for i in 6:
		_follow(TAIL_1 + i)
		turn[TAIL_1 + i] = angles(pose[DragonPose.TAIL_1 + i])
	var folded := pose[DragonPose.WINGS].x
	for side in 2:
		var out := 1.0 - 2.0 * side
		var flap := Quaternion(Vector3.BACK, deg_to_rad(pose[DragonPose.WINGS].y) * out)
		var beat := Quaternion.IDENTITY
		for i in 3:
			var bone := L_WING_1 + side * 3 + i
			_follow(bone)
			beat = beat * Quaternion.IDENTITY.slerp(flap, 1.0 if i == 0 else 0.35)
			turn[bone] = turn[CHEST] * beat * Quaternion.IDENTITY.slerp(_fold[side * 3 + i], folded)

## leg: 0 sol ön, 1 sağ ön, 2 sol arka, 3 sağ arka.
func solve_leg(leg: int, ankle: Vector3, paw: Quaternion) -> void:
	var upper := L_FRONT + leg * 3
	var front := leg < 2
	_follow(upper)
	var pole := turn[_parents[upper]] * Vector3(0.7 * (1.0 - 2.0 * (leg % 2)), 0.5, -1.0 if front else 1.0)
	_bend(upper, ankle, pole, Vector3.LEFT)
	turn[upper + 2] = paw

func leg_joint(leg: int) -> Vector3:
	var upper := L_FRONT + leg * 3
	var parent := _parents[upper]
	return at[parent] + turn[parent] * _offset[upper]

func paw_rest(leg: int) -> Vector3:
	return skeleton.get_bone_global_rest(_index[L_FRONT_PAW + leg * 3]).origin
