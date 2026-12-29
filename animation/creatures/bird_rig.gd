class_name BirdRig
extends PoseRig
## Kuş iskeletini (kaz, guguk, papağan, penguen) duruştan kemiğe çevirir.
## Çözüm sırası: solve_body, solve_leg, write. Boyun bir veya üç kemiktir.

enum {
	HIPS, CHEST, TAIL, L_WING, L_TIP, R_WING, R_TIP,
	L_LEG, L_LOWER, L_FOOT, R_LEG, R_LOWER, R_FOOT, NECK,
}
const NAMES: Array[StringName] = [
	&"Hips", &"Chest", &"Tail", &"LeftWing", &"LeftWingTip", &"RightWing", &"RightWingTip",
	&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", &"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]
const PARENTS: Array[int] = [
	-1, HIPS, HIPS, CHEST, L_WING, CHEST, R_WING,
	HIPS, L_LEG, L_LOWER, HIPS, R_LEG, R_LOWER,
]

var leg_length := 0.0
var ankle_height := 0.0
var foot_spread := 0.0
var head := 0
var beak := 0

## Kapalı kanadı yana, düz açan dönüş (sol, sağ).
var _open: Array[Quaternion] = []

func _init(for_skeleton: Skeleton3D) -> void:
	var names := NAMES.duplicate()
	var parents := PARENTS.duplicate()
	var last := CHEST
	for bone: StringName in [&"Neck1", &"Neck2", &"Neck3", &"Head", &"Beak"]:
		if for_skeleton.find_bone(bone) >= 0:
			names.append(bone)
			parents.append(last)
			last = names.size() - 1
	head = names.size() - 2
	beak = names.size() - 1
	super(for_skeleton, names, parents)
	leg_length = _offset[L_LOWER].length() + _offset[L_FOOT].length()
	var foot := _offset[HIPS] + _offset[L_LEG] + _offset[L_LOWER] + _offset[L_FOOT]
	ankle_height = foot.y
	foot_spread = foot.x
	for side: float in [1.0, -1.0]:
		var along := _offset[L_TIP if side > 0.0 else R_TIP].normalized()
		var outside := (Vector3.RIGHT * side - along * along.x * side).normalized()
		var folded := Basis(along, outside, along.cross(outside))
		var opened := Basis(Vector3.RIGHT * side, Vector3.UP, (Vector3.RIGHT * side).cross(Vector3.UP))
		_open.append((opened * folded.inverse()).get_rotation_quaternion())

func hips_rest() -> Vector3:
	return _offset[HIPS]

func solve_body(pose: PackedVector3Array, hips: Vector3) -> void:
	at[HIPS] = hips
	turn[HIPS] = angles(pose[BirdPose.BODY_TURN])
	_chain(CHEST, pose[BirdPose.CHEST])
	_chain(TAIL, pose[BirdPose.TAIL])
	for i in head - NECK:
		_chain(NECK + i, pose[BirdPose.NECK_1 + i])
	_follow(head)
	var free := pose[BirdPose.FREE].y
	var look := angles(pose[BirdPose.HEAD])
	turn[head] = look.slerp(turn[head - 1] * look, free)
	_chain(beak, Vector3(pose[BirdPose.BEAK].x, 0.0, 0.0))
	for i in 2:
		_wing(i, pose[BirdPose.L_WING + i])

func _wing(side: int, value: Vector3) -> void:
	var wing := L_WING + side * 2
	var mirror := 1.0 - 2.0 * side
	_follow(wing)
	var flap := Quaternion(Vector3.BACK, deg_to_rad(value.y) * mirror)
	turn[wing] = turn[CHEST] * flap * Quaternion.IDENTITY.slerp(_open[side], value.x)
	_follow(wing + 1)
	turn[wing + 1] = turn[CHEST] * Quaternion(Vector3.BACK, deg_to_rad(value.z) * mirror) \
			* turn[CHEST].inverse() * turn[wing]

## Kanadı kol gibi kullanır: iki parçasını göğse göre verilen yönlere çevirir. solve_body'den sonra çağrılır.
func reach_wing(side: int, arm: Vector3, hand: Vector3, weight: float) -> void:
	var wing := L_WING + side * 2
	var along := _offset[wing + 1].normalized()
	turn[wing] = turn[wing].slerp(turn[CHEST] * Quaternion(along, arm.normalized()), weight)
	_follow(wing + 1)
	turn[wing + 1] = turn[wing + 1].slerp(turn[CHEST] * Quaternion(along, hand.normalized()), weight)

## Kuşun görünen dizi aslında bileğidir, geriye bükülür.
func solve_leg(leg: int, ankle: Vector3, foot: Quaternion) -> void:
	var upper := L_LEG + leg * 3
	_follow(upper)
	_bend(upper, ankle, turn[HIPS] * Vector3(0.0, 0.0, -1.0), Vector3.LEFT)
	turn[upper + 2] = foot

func leg_joint(leg: int) -> Vector3:
	return at[HIPS] + turn[HIPS] * _offset[L_LEG + leg * 3]
