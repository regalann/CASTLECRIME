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

## Gövdenin yarı kalınlığı (x yana, y öne): kalçada, belde, göğüste ve boynun kökünde. Normal boyda metre.
const TORSO: Array[Vector2] = [Vector2(0.184, 0.143), Vector2(0.196, 0.16), Vector2(0.205, 0.16), Vector2(0.18, 0.15)]
const THIGH := 0.083
const FOREARM := 0.055
const HAND := 0.045
const HANDS_APART := 0.06
const PALM_AT := 0.07  # avcun ortasının bilekten uzaklığı

## Kalınlığın normal boya göre katı.
var girth := 1.0
## Gövdeye değecek kolun bu karede ne kadar çekileceği (0-1).
var settle := 1.0
## Kolun bu karede en çok ne kadar savrulabileceği (radyan). En hızlı kol bile bir anda yer değiştirmez.
var haste := INF
var leg_length := 0.0   # kalça ekleminden bileğe
var arm_length := 0.0   # omuzdan bileğe
var hips_height := 0.0  # ayakta dururken
var ankle_height := 0.0

var _reached := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])  # elin omuza göre önceki karedeki yeri
var _elbow_way := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _wrist: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]  # elin önkola göre önceki karedeki açısı
var _hand_off := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _apart := Vector3.ZERO  # sol elin sağ elden çekildiği yol; sağ el tersine çekilir
var _elbow_off := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])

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

## Kalçayı kendi ekseninde döndürür. Omurga dönüşü paylaşır: göğüs biraz uyar, baş olduğu yöne bakmayı sürdürür.
func turn_hips(yaw: float) -> void:
	turn[HIPS] = turn[HIPS] * Quaternion(Vector3.UP, yaw)
	turn[SPINE] = turn[SPINE] * Quaternion(Vector3.UP, yaw * 0.6)
	turn[CHEST] = Quaternion(Vector3.UP, yaw * 0.25) * turn[CHEST]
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
	_part_hands()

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

## Bileğin bükülmesi, derece. x: ayak ucu baldıra doğru kalkık (eksi: parmak ucunda), y: ayak içe yatık.
func ankle_bend(side: int) -> Vector2:
	var foot := L_FOOT + side * 3
	var up := turn[foot].inverse() * (at[foot - 1] - at[foot])
	return Vector2(rad_to_deg(atan2(up.z, up.y)), rad_to_deg(atan2(up.x * (1.0 - 2.0 * side), up.y)))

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
	target = at[upper] + _swing_to(_reached[side], target - at[upper])
	_reached[side] = target - at[upper]
	target += _apart * out
	target.y = maxf(target.y, 0.06)  # el yere batmaz
	target = target.lerp(hand_goal[side], hand_goal_weight[side])
	var elbow := _swing_elbow(side, frame * (pose[HumanPose.L_ELBOW + side] * mirror), (target - at[upper]).normalized())
	var wrist := angles(pose[HumanPose.L_WRIST + side] * mirror_turn)
	var hinge := Vector3(0.0, -out, 0.0)
	_bend(upper, target, elbow, hinge)
	turn[upper + 2] = turn[upper + 1] * wrist
	if arm_shift[side] == Vector3.ZERO:
		_clear_arm(side, target, elbow, wrist)
	var own := clampf(pose[HumanPose.L_LITTLE + side].z, 0.0, 1.0)
	if own > 0.0:
		var palm := palm_frame * angles(pose[HumanPose.L_PALM + side] * mirror_turn)
		turn[upper + 2] = turn[upper + 2].slerp(palm, own)
		_ease_wrist(side)
		_twist(upper + 1, own)
	else:
		_ease_wrist(side)

## Omuzdan bakınca elin bu karede varabildiği yer.
func _swing_to(from: Vector3, to: Vector3) -> Vector3:
	if from.length_squared() < 1e-6 or to.length_squared() < 1e-6:
		return to
	var turn_by := from.angle_to(to)
	if turn_by <= haste:
		return to
	var axis := from.cross(to)
	axis = axis.normalized() if axis.length_squared() > 1e-8 else _any_side(from)
	return from.normalized().rotated(axis, haste) * lerpf(from.length(), to.length(), haste / turn_by)

## Dirseğin bu karede bakabildiği yön: kol, hedefine giderken dirseğini bir anda öbür yana çevirmez.
func _swing_elbow(side: int, pole: Vector3, way: Vector3) -> Vector3:
	var was := _elbow_way[side] - way * _elbow_way[side].dot(way)
	var goal := pole - way * pole.dot(way)
	if was.length_squared() > 1e-4 and goal.length_squared() > 1e-6:
		var turn_by := was.signed_angle_to(goal, way)
		if absf(turn_by) > haste:
			goal = was.rotated(way, signf(turn_by) * haste)
	elif was.length_squared() > 1e-4:
		goal = was
	_elbow_way[side] = goal.normalized()
	return _elbow_way[side]

## Kol gövdenin ve uylukların içinden geçmez: girecekse el dışarı kayar, dirsek yana açılır.
## Eşyaya uzanan el yerinden oynamaz, yalnızca dirseği açılır.
func _clear_arm(side: int, target: Vector3, elbow: Vector3, wrist: Quaternion) -> void:
	var out := 1.0 - 2.0 * side
	var upper := L_UPPER_ARM + side * 4
	var hinge := Vector3(0.0, -out, 0.0)
	var free := 1.0 - hand_goal_weight[side]
	var moved := Vector3.ZERO
	var pole := elbow.normalized()
	for i in 3:
		var hand_off := (_off_body(at[upper + 2], HAND) + _off_body(_palm(side), HAND)) * 0.7 * free
		var middle := (at[upper + 1] + at[upper + 2]) * 0.5
		var arm_off := _off_body(at[upper + 1], FOREARM) + _off_body(middle, FOREARM) * 1.5
		if hand_off.length_squared() + arm_off.length_squared() < 1e-6:
			break
		moved += hand_off
		pole = (at[upper + 1] + arm_off * 1.5 + hand_off * 0.5 - at[upper]).normalized()
		_bend(upper, target + moved, pole, hinge)
		turn[upper + 2] = turn[upper + 1] * wrist
	# Değip değmeme sınırında kol titremesin diye çekilme bir anda değil, yumuşakça olur.
	_hand_off[side] = _hand_off[side].lerp(moved, settle)
	_elbow_off[side] = _elbow_off[side].lerp(pole - elbow.normalized(), settle)
	_bend(upper, target + _hand_off[side] * free, elbow.normalized() + _elbow_off[side], hinge)
	turn[upper + 2] = turn[upper + 1] * wrist

## İki el birbirinin içine girmez; aynı yere uzanırlarsa gelecek karede yan yana dururlar.
func _part_hands() -> void:
	var back := _apart * (2.0 - hand_goal_weight[0] - hand_goal_weight[1])
	var near := Geometry3D.get_closest_points_between_segments(at[L_HAND] - back, _palm(0, 0.12) - back, at[R_HAND], _palm(1, 0.12))
	var between := near[0] - near[1]
	var short := HANDS_APART * girth - between.length()
	var need := Vector3.ZERO
	if short > 0.0:
		need = (between.normalized() if between.length() > 0.01 * girth else Vector3.RIGHT) * short * 0.5
	_apart = _apart.lerp(need, settle)

func _palm(side: int, along := PALM_AT) -> Vector3:
	var hand := L_HAND + side * 4
	return at[hand] + turn[hand] * Vector3((1.0 - 2.0 * side) * along * girth, 0.0, 0.0)

## radius yarıçaplı bir şeyin, bu noktada gövdeye girmemesi için itilmesi gereken yol.
func _off_body(point: Vector3, radius: float) -> Vector3:
	var off := Vector3.ZERO
	for bone: int in [HIPS, SPINE, CHEST]:
		var along := at[bone + 1] - at[bone]
		var part := (point - at[bone]).dot(along) / along.length_squared()
		var beyond := maxf(-part, part - 1.0) * along.length() / girth
		if beyond > 0.0 and (bone == SPINE or beyond > (0.12 if part < 0.0 else 0.0) or (bone == CHEST and part < 0.0) or (bone == HIPS and part > 1.0)):
			continue
		var share := clampf(part, 0.0, 1.0)
		var size := (TORSO[bone].lerp(TORSO[bone + 1], share) + Vector2.ONE * radius) * girth
		size *= 1.0 - smoothstep(0.05, 0.12, beyond)
		var frame := turn[bone].slerp(turn[bone + 1], share)
		var local := frame.inverse() * (point - at[bone] - along * share)
		var deep := Vector2(local.x / size.x, local.z / size.y).length()
		if deep < 1.0:
			var way := Vector2(local.x, local.z) if deep > 0.05 else Vector2(signf(point.x) * 0.05 * size.x, 0.0)
			deep = maxf(deep, 0.05)
			off = frame * (Vector3(way.x, 0.0, way.y) * (1.0 / deep - 1.0))
	for side in 2:
		var hip := L_UPPER_LEG + side * 3
		var near := Geometry3D.get_closest_point_to_segment(point, at[hip], at[hip + 1])
		var away := point - near
		var least := (THIGH + radius) * girth
		if away.length() < least and away.length() > 0.001:
			off += away.normalized() * (least - away.length())
	return off

## El, önkola göre bir karede ters dönmez. Eşya tutan el eşyayla birlikte döner, geri kalmaz.
func _ease_wrist(side: int) -> void:
	var hand := L_HAND + side * 4
	var bent := turn[hand - 1].inverse() * turn[hand]
	var turn_by := _wrist[side].angle_to(bent)
	var most := haste / maxf(1.0 - hand_goal_weight[side], 0.001)
	if turn_by > most:
		bent = _wrist[side].slerp(bent, most / turn_by)
		turn[hand] = turn[hand - 1] * bent
	_wrist[side] = bent

## Bilek burkulup incelmesin diye elin kendi çevresindeki dönüşünün yarısını önkol alır.
func _twist(lower: int, weight: float) -> void:
	var along := _offset[lower + 1].normalized()
	var local := turn[lower].inverse() * turn[lower + 1]
	var about := Vector3(local.x, local.y, local.z).dot(along)
	var angle := wrapf(2.0 * atan2(about, local.w), -PI, PI)
	turn[lower] = turn[lower] * Quaternion(along, angle * 0.5 * weight)
