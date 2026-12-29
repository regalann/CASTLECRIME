class_name SeatPose
extends RefCounted
## Kâğıt masasında oturan hırsızın duruşu. Model uzayında: başlangıç sandalyenin altındaki yer, +Z masaya bakar.
## Kısanın ayakları sandalyeden sarkıp sallanır, dev dizlerini iki yana açıp kurbağa gibi oturur.
## Oturunca gözü masayı aşmayan cüce sandalyede ayakta durur; onun başlangıcı oturma yeridir.

const SEAT := 0.45          # m, oturma yerinin yerden yüksekliği
const SEAT_FRONT := 0.30    # m, oturma yerinin ortasından ön kenarına
const TABLE_TOP := 0.81     # m
const TABLE_EDGE := 0.40    # m, oturma yerinin ortasından yuvarlak masanın en yakın kenarına
const TABLE_RADIUS := 0.75  # m
## Bu boydan kısa olan ayakta durur; sınırda gidip gelen boy onu oturtup kaldırmasın diye iki sayı.
const STANDS := Vector2(0.86, 0.94)
const STAND_AHEAD := 0.19   # m, ayakta duran masaya bu kadar yakındır
const BUTT := 0.10          # m, kalça ekleminin altındaki kalınlık, girth katı
const FACE_AHEAD := 0.14    # m, gözün boyundan öne uzaklığı, girth katı
const EYE_BELOW_TOP := 0.12 # m, PlayerBody.eye_height ile aynı

## Ayakta duranın gözü masanın bu kadar üstünde kalsın diye en küçükler bir kitabın üstüne çıkar.
const SEES_OVER := 0.18     # m

## Kitabın kalınlığı, m.
static func book(height: float) -> float:
	return maxf(TABLE_TOP + SEES_OVER + EYE_BELOW_TOP - SEAT - height, 0.0)

## Modelin başlangıcının yerden yüksekliği.
static func lift(height: float, stands: float) -> float:
	return (SEAT + book(height)) * stands

## Kalça ekleminin yeri. stands: 1 ayakta, 0 oturuyor.
static func hips(rig: HumanRig, girth: float, stands: float) -> Vector3:
	# Baldırı oturma yerinden kısa olan öne kayar ki dizleri kenardan bükülsün.
	var edge := clampf(SEAT_FRONT + 0.02 - rig.leg_length * 0.5, 0.0, 0.22)
	return Vector3(0.0, SEAT + BUTT * girth, edge).lerp(Vector3(0.0, rig.hips_height - rig.leg_length * 0.03, STAND_AHEAD), stands)

## Bacağı uzadıkça: ayağı yere değer (x), dizleri masaya sığmayıp iki yana açılır (y).
static func _reach(rig: HumanRig) -> Vector2:
	return Vector2(smoothstep(0.58, 0.70, rig.leg_length), smoothstep(1.20, 1.70, rig.leg_length))

## Belin ve göğsün öne eğilmesi, derece. Dev masaya eğilir.
static func _bow(rig: HumanRig, stands: float) -> Vector2:
	return Vector2(3.0, 5.0).lerp(Vector2(12.0, 12.0), _reach(rig).y) * (1.0 - stands)

## Oturanın gözü, soluk alırken oynamasın diye duruştan değil ölçüden.
static func eye(rig: HumanRig, girth: float, head_height: float, stands: float) -> Vector3:
	var bow := _bow(rig, stands)
	return hips(rig, girth, stands) + rig.neck_from_hips(bow.x, bow.y) \
			+ Vector3(0.0, head_height - EYE_BELOW_TOP, FACE_AHEAD * girth)

## Duruşu yazar. weight: oturma oranı, clock: saniye.
static func write(pose: PackedVector3Array, rig: HumanRig, girth: float, stands: float, weight: float, clock: float) -> void:
	var leg := rig.leg_length
	var at := hips(rig, girth, stands)
	var reach := _reach(rig)
	var bow := _bow(rig, stands)
	var breath := pose[HumanPose.SPINE].x * 0.3
	HumanPose.blend(pose, HumanPose.GROUND, Vector3(1.0, at.y / girth, 0.0), weight)
	HumanPose.blend(pose, HumanPose.HIPS, Vector3(0.0, 0.0, at.z / leg), weight)
	HumanPose.blend(pose, HumanPose.HIPS_TURN, Vector3.ZERO, weight)
	HumanPose.blend(pose, HumanPose.SPINE, Vector3(bow.x + breath, 0.0, 0.0), weight)
	HumanPose.blend(pose, HumanPose.CHEST, Vector3(bow.y, 0.0, 0.0), weight)
	HumanPose.blend(pose, HumanPose.FREE, Vector3(1.0, 0.0, 0.0), weight)
	var shin := leg * 0.5
	# Uzunca olan bacaklarını masanın altına uzatır; dizini dikse tablaya çarpardı.
	var ahead := lerpf(shin * 1.05, leg * 0.88, smoothstep(0.75, 1.05, leg))
	for side in 2:
		var swing := (0.22 + 0.30 * sin(clock * 3.1 + side * 2.4)) * (1.0 - reach.x)
		var hanging := Vector3(0.0, -0.01 - shin * cos(swing), shin * 0.98 + shin * sin(swing))
		var planted := Vector3(0.03 * girth, rig.ankle_height - at.y, ahead)
		var beside := Vector3(SEAT_FRONT + 0.04 * girth, rig.ankle_height - at.y, 0.10)
		var foot := hanging.lerp(planted, reach.x).lerp(beside, reach.y)
		foot = foot.lerp(Vector3(0.02 * girth, rig.ankle_height - at.y, 0.0), stands)
		HumanPose.blend(pose, HumanPose.L_FOOT + side, foot / leg, weight)
		HumanPose.blend(pose, HumanPose.L_ANKLE + side, Vector3(-18.0 * (1.0 - reach.x) * (1.0 - stands), 8.0 + 26.0 * reach.y, 0.0), weight)
		# Dizler yukarı, devde iki yana.
		var knee := Vector3(0.0, 0.9 * reach.x, 0.0).lerp(Vector3(1.0, 0.85, -0.9), reach.y) * (1.0 - stands)
		HumanPose.blend(pose, HumanPose.L_KNEE + side, knee, weight)
		# Masaya yetişmeyen eller uylukların yanında durur.
		HumanPose.blend(pose, HumanPose.L_HAND + side, Vector3(0.22, -0.80, 0.36), weight * (1.0 - stands))

## Masada duran elin bileği. lifted: lift() sonucu.
static func table_hand(side: int, girth: float, lifted: float) -> Vector3:
	var out := 0.21 * minf(girth, 1.5)
	# Masa yuvarlak: ortadan uzaklaştıkça kenarı da uzaklaşır.
	var edge := TABLE_EDGE + TABLE_RADIUS - sqrt(TABLE_RADIUS * TABLE_RADIUS - out * out)
	return Vector3((1.0 - 2.0 * side) * out, TABLE_TOP - lifted + 0.035 * girth, edge + 0.02 * girth)

## Sol elin kâğıtları tuttuğu yer: göğsün önünde, masanın üstünde.
static func card_hand(rig: HumanRig, girth: float, lifted: float) -> Vector3:
	var chest := rig.shoulders()
	var low := TABLE_TOP - lifted + 0.05 * girth
	var wanted := chest.y - rig.arm_length * 0.25
	# Masa çenesine geliyorsa kâğıtlar yüzünün önünde değil yanında durur.
	var beside := smoothstep(-0.05, 0.12, (low - wanted) / girth)
	return Vector3(lerpf(0.13, 0.33, beside) * girth, maxf(wanted, low), chest.z + rig.arm_length * lerpf(0.60, 0.75, beside))
