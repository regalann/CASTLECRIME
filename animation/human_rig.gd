class_name HumanRig
extends PoseRig
## Duruşu (HumanPose) kemiklere çevirir: gövde açılarla, kollar ve bacaklar hedefe uzanarak çözülür.
## Bütün hesap model eksenlerindedir, kemiklerin kendi eksenleri yalnızca en sonda işe girer.
## Kemik aralarını BodyStretch belirler; ölçüler oradan okunur, bu yüzden her boyda aynı duruş tutar.

enum {
	HIPS, SPINE, CHEST, NECK, HEAD,
	L_SHOULDER, L_UPPER_ARM, L_LOWER_ARM, L_HAND,
	R_SHOULDER, R_UPPER_ARM, R_LOWER_ARM, R_HAND,
	L_UPPER_LEG, L_LOWER_LEG, L_FOOT,
	R_UPPER_LEG, R_LOWER_LEG, R_FOOT,
}
const NAMES: Array[StringName] = [
	&"Hips", &"Spine", &"Chest", &"Neck", &"Head",
	&"LeftShoulder", &"LeftUpperArm", &"LeftLowerArm", &"LeftHand",
	&"RightShoulder", &"RightUpperArm", &"RightLowerArm", &"RightHand",
	&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot",
	&"RightUpperLeg", &"RightLowerLeg", &"RightFoot",
]
const PARENTS: Array[int] = [
	-1, HIPS, SPINE, CHEST, NECK,
	CHEST, L_SHOULDER, L_UPPER_ARM, L_LOWER_ARM,
	CHEST, R_SHOULDER, R_UPPER_ARM, R_LOWER_ARM,
	HIPS, L_UPPER_LEG, L_LOWER_LEG,
	HIPS, R_UPPER_LEG, R_LOWER_LEG,
]

## El hedefi: model uzayında nokta ve ağırlığı. Eşyaya veya arkadaşına uzanırken duruşun yerine geçer.
var hand_goal := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var hand_goal_weight := PackedFloat32Array([0.0, 0.0])

## Kolun kökünden kayması, model uzayında: kendi gözünden bakan kısa oyuncunun eli kadraja yetişsin diye.
var arm_shift := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## PALM açılarının ekseni, model uzayında: herkes için gövde, kendi gözünden bakarken kamera.
var palm_frame := Quaternion.IDENTITY
var fingers: FingerRig

var leg_length := 0.0   # kalça ekleminden bileğe
var arm_length := 0.0   # omuzdan bileğe
var hips_height := 0.0  # ayakta dururken
var ankle_height := 0.0

func _init(for_skeleton: Skeleton3D) -> void:
	super(for_skeleton, NAMES, PARENTS)
	fingers = FingerRig.new(for_skeleton)

func measure() -> void:
	super()
	if fingers:
		fingers.measure()
	leg_length = _offset[L_LOWER_LEG].length() + _offset[L_FOOT].length()
	arm_length = _offset[L_LOWER_ARM].length() + _offset[L_HAND].length()
	hips_height = _offset[HIPS].y
	ankle_height = hips_height + _offset[L_UPPER_LEG].y - leg_length

# --- Çözüm sırası: solve_spine, gerekirse shift, solve_arms, solve_leg, write ---

## Kalça, gövde ve baş. hips: kalçanın model uzayındaki yeri.
func solve_spine(pose: PackedVector3Array, hips: Vector3) -> void:
	at[HIPS] = hips
	turn[HIPS] = angles(pose[HumanPose.HIPS_TURN])
	_chain(SPINE, pose[HumanPose.SPINE])
	_chain(CHEST, pose[HumanPose.CHEST])
	# Baş dik kalır: boyun, göğüs ile başın ortasını bulur.
	var free := pose[HumanPose.FREE]
	var head := angles(pose[HumanPose.HEAD])
	var neck := angles(pose[HumanPose.NECK])
	var bent_neck := turn[CHEST] * neck
	turn[NECK] = turn[CHEST].slerp(head, 0.5).slerp(bent_neck, free.y) if free.y < 1.0 else bent_neck
	_follow(NECK)
	turn[HEAD] = (neck * head).slerp(bent_neck * head, free.y)
	_follow(HEAD)

## Kalçayı kendi ekseninde döndürür; yarısını bel karşılar, göğüs ve baş olduğu yöne bakmayı sürdürür.
func turn_hips(yaw: float) -> void:
	turn[HIPS] = turn[HIPS] * Quaternion(Vector3.UP, yaw)
	turn[SPINE] = turn[SPINE] * Quaternion(Vector3.UP, yaw * 0.5)
	for bone: int in [SPINE, CHEST, NECK, HEAD]:
		_follow(bone)

## Gövdeyi duruşunu bozmadan kaydırır.
func shift(by: Vector3) -> void:
	for bone: int in [HIPS, SPINE, CHEST, NECK, HEAD]:
		at[bone] += by

func solve_arms(pose: PackedVector3Array) -> void:
	var frame := Quaternion.IDENTITY.slerp(turn[CHEST], pose[HumanPose.FREE].z)
	_solve_arm(0, pose, frame)
	_solve_arm(1, pose, frame)

func write() -> void:
	super()
	for side in 2:
		var upper := L_UPPER_ARM + side * 4
		var parent := _parents[upper]
		var offset := _offset[upper] + turn[parent].inverse() * arm_shift[side]
		skeleton.set_bone_pose_position(_index[upper], _parent_rest_inverse[upper] * offset)

## Ayak bilekleri model uzayında, açıları model eksenlerine göre.
func solve_leg(side: int, ankle: Vector3, foot: Quaternion, knee: Vector3) -> void:
	var upper := L_UPPER_LEG + side * 3
	_follow(upper)
	_bend(upper, ankle, knee, Vector3.RIGHT)
	turn[upper + 2] = foot

func hip_joint(side: int) -> Vector3:
	return at[HIPS] + turn[HIPS] * _offset[L_UPPER_LEG + side * 3]

## İki omzun ortası; solve_spine'dan sonra geçerlidir.
func shoulders() -> Vector3:
	return at[CHEST] + turn[CHEST] * ((_offset[L_SHOULDER] + _offset[L_UPPER_ARM]) * Vector3(0.0, 1.0, 1.0))

## Bel ve göğüs bu kadar derece öne eğikken, baş dikken başın kökünün kalçaya göre yeri.
func neck_from_hips(spine: float, chest: float) -> Vector3:
	var low := angles(Vector3(spine, 0.0, 0.0))
	var high := angles(Vector3(spine + chest, 0.0, 0.0))
	return _offset[SPINE] + low * _offset[CHEST] + high * _offset[NECK] + high.slerp(Quaternion.IDENTITY, 0.5) * _offset[HEAD]

func shoulder_joint(side: int) -> Vector3:
	return at[L_UPPER_ARM + side * 4]

## Başın tepesi (şapkasız), model uzayında.
func head_top(head_height: float) -> Vector3:
	return at[HEAD] + turn[HEAD] * (Vector3.UP * head_height)

func _solve_arm(side: int, pose: PackedVector3Array, frame: Quaternion) -> void:
	var out := 1.0 - 2.0 * side
	var mirror := Vector3(out, 1.0, 1.0)
	var mirror_turn := Vector3(1.0, out, out)
	var shoulder := L_SHOULDER + side * 4
	_chain(shoulder, pose[HumanPose.L_SHOULDER + side] * mirror_turn)
	var upper := shoulder + 1
	_follow(upper)
	at[upper] += arm_shift[side]
	var target := at[upper] + frame * (pose[HumanPose.L_HAND + side] * mirror * arm_length)
	target.y = maxf(target.y, 0.06)  # el yere batmaz
	target = target.lerp(hand_goal[side], hand_goal_weight[side])
	var elbow := frame * (pose[HumanPose.L_ELBOW + side] * mirror)
	_bend(upper, target, elbow, Vector3(0.0, -out, 0.0))
	turn[upper + 2] = turn[upper + 1] * angles(pose[HumanPose.L_WRIST + side] * mirror_turn)
	var own := clampf(pose[HumanPose.L_LITTLE + side].z, 0.0, 1.0)
	if own > 0.0:
		var palm := palm_frame * angles(pose[HumanPose.L_PALM + side] * mirror_turn)
		turn[upper + 2] = turn[upper + 2].slerp(palm, own)
		_twist(upper + 1, own)

## Bilek burkulup incelmesin diye elin kendi çevresindeki dönüşünün yarısını önkol alır.
func _twist(lower: int, weight: float) -> void:
	var along := _offset[lower + 1].normalized()
	var local := turn[lower].inverse() * turn[lower + 1]
	var about := Vector3(local.x, local.y, local.z).dot(along)
	var angle := wrapf(2.0 * atan2(about, local.w), -PI, PI)
	turn[lower] = turn[lower] * Quaternion(along, angle * 0.5 * weight)
