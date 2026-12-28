class_name DragonClips
extends RefCounted
## Ejderhanın hareketleri. Sayıların anlamı: DragonPose.

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		assert(DragonClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = DragonClips.new().call(clip_name)
	return _made[clip_name]

const TAIL_PITCH: Array[float] = [-23.0, 11.0, 22.0, 12.0, 1.0, -6.0]
const TAIL_YAW: Array[float] = [-24.0, -58.0, -92.0, -122.0, -148.0, -168.0]

## Hazinenin üstüne kıvrılmış: başı ve kuyruğu sol yanında buluşur.
## breath: göğsün doluluğu, lift: başın yerden kalkması (0-1).
func _curled(breath: float, lift := 0.0) -> Dictionary:
	var out := {
		DragonPose.BODY: Vector3(0, -0.26 + 0.05 * breath, 0), DragonPose.BODY_TURN: Vector3(8.0 - 2.0 * breath, 0, 0),
		DragonPose.SPINE: Vector3(3.0 - breath, 6, 0), DragonPose.CHEST: Vector3(2.0 - 2.0 * breath, 8, 0),
		DragonPose.NECK_1: Vector3(62.0 - 26.0 * lift, 22, 0), DragonPose.NECK_2: Vector3(103.0 - 46.0 * lift, 50, 0),
		DragonPose.NECK_3: Vector3(114.0 - 54.0 * lift, 84.0 - 14.0 * lift, 0),
		DragonPose.NECK_4: Vector3(80.0 - 28.0 * lift, 114.0 - 34.0 * lift, 0),
		DragonPose.HEAD: Vector3(2, 130.0 - 60.0 * lift, 0), DragonPose.JAW: Vector3.ZERO,
		DragonPose.WINGS: Vector3(1, 2.0 * breath, 0), DragonPose.FREE: Vector3(1, 0, 1), DragonPose.FACE: Vector3(1, 0, 0),
		DragonPose.L_FRONT: Vector3(0.02, 0, 0.42), DragonPose.R_FRONT: Vector3(0.10, 0, 0.46),
		DragonPose.L_BACK: Vector3(0.22, 0, 0.45), DragonPose.R_BACK: Vector3(0.22, 0, 0.45),
	}
	for i in 6:
		out[DragonPose.TAIL_1 + i] = Vector3(TAIL_PITCH[i], TAIL_YAW[i], 0)
	return out

## Hafif uyku: ağır ağır nefes alır; bu sırada her şeyi duyar.
func breathe() -> PoseClip:
	return PoseClip.new(5.0, true).with_fade(0.8) \
		.key(0.0, _curled(0.0)).key(2.2, _curled(0.55)).key(4.4, _curled(0.0))

## Derin horultu: göğsü şişer, verirken çenesi zangırdar.
func snore() -> PoseClip:
	var clip := PoseClip.new(2.0, true).with_fade(0.5) \
		.key(0.0, _curled(0.0).merged({DragonPose.JAW: Vector3(4, 0, 0)}, true)) \
		.key(0.85, _curled(1.5, 0.10).merged({DragonPose.JAW: Vector3(20, 0, 0)}, true))
	for i in 5:
		clip.key(1.05 + 0.15 * i, _curled(1.2 - 0.27 * i, 0.06 - 0.015 * i).merged({DragonPose.JAW: Vector3(14.0 - 2.0 * i + 5.0 * (i % 2), 0, 0)}, true))
	return clip

## Başını biraz kaldırıp tek gözünü açar.
func stir() -> PoseClip:
	return PoseClip.new(3.2, true).with_fade(0.45) \
		.key(0.0, _peeking(0.0)).key(0.9, _peeking(12.0)).key(1.9, _peeking(-12.0)).key(2.8, _peeking(-4.0))

func _peeking(yaw: float) -> Dictionary:
	var out := _curled(0.4, 0.55)
	out[DragonPose.FACE] = Vector3(0.12, 1, 0)
	out[DragonPose.HEAD] += Vector3(0, yaw, 6)
	out[DragonPose.TAIL_6] = Vector3(24, -168.0 + yaw * 2.0, 0)
	return out

## Ayağa dikilip kükrer. Uyanınca bir kez oynar.
func roar() -> PoseClip:
	return PoseClip.new(2.6).with_fade(0.45) \
		.key(0.0, _rearing(-0.10, 0.0, 0.75, 0.0)).key(0.55, _rearing(-0.16, -14.0, 0.55, 6.0)) \
		.key(0.85, _rearing(0.02, 18.0, 0.0, 44.0)).key(1.15, _rearing(0.0, 15.0, 0.0, 38.0)) \
		.key(1.45, _rearing(0.02, 19.0, 0.0, 44.0)).key(1.75, _rearing(0.0, 14.0, 0.05, 36.0)) \
		.key(2.2, _rearing(0.0, 0.0, 0.2, 6.0))

## ahead: boynun öne atılması (derece), fold: kanatların kapalılığı, open: çene.
func _rearing(height: float, ahead: float, fold: float, open: float) -> Dictionary:
	return {
		DragonPose.BODY: Vector3(0, height, 0), DragonPose.BODY_TURN: Vector3(-3.0 - open * 0.05, 0, 0),
		DragonPose.SPINE: Vector3.ZERO, DragonPose.CHEST: Vector3(-3, 0, 0),
		DragonPose.NECK_1: Vector3(ahead * 0.8, 0, 0), DragonPose.NECK_2: Vector3(ahead * 1.5, 0, 0), DragonPose.NECK_3: Vector3(ahead * 2.0, 0, 0),
		DragonPose.NECK_4: Vector3(ahead * 2.3, 0, 0), DragonPose.HEAD: Vector3(ahead * 0.6 - open * 0.25, 0, 0),
		DragonPose.JAW: Vector3(open, 0, 0), DragonPose.WINGS: Vector3(fold, open * 0.7, 0), DragonPose.FREE: Vector3.ZERO,
		DragonPose.FACE: Vector3(0.3 if open > 20.0 else 0.0, 0, 0),
	}

## Uyanık: kanatlarını yarı açık tutup öfkeyle solur, arada dişlerini gösterir.
func awake() -> PoseClip:
	return PoseClip.new(4.2, true).with_fade(0.5) \
		.key(0.0, _angry(0.0, 5.0, 0.0)).key(1.0, _angry(1.0, 9.0, 4.0)).key(2.0, _angry(0.0, 5.0, 0.0)) \
		.key(2.7, _angry(1.0, 22.0, 9.0)).key(3.1, _angry(0.8, 26.0, 8.0)).key(3.6, _angry(0.2, 8.0, 2.0))

func _angry(breath: float, open: float, ahead: float) -> Dictionary:
	return {
		DragonPose.BODY: Vector3(0, -0.05 + 0.04 * breath, 0), DragonPose.CHEST: Vector3(2.0 - 3.0 * breath, 0, 0),
		DragonPose.NECK_1: Vector3(12.0 + ahead, 0, 0), DragonPose.NECK_2: Vector3(20.0 + ahead * 1.5, 0, 0),
		DragonPose.NECK_3: Vector3(20.0 + ahead * 1.5, 0, 0), DragonPose.NECK_4: Vector3(20.0 + ahead * 1.5, 0, 0),
		DragonPose.HEAD: Vector3(10.0 + ahead * 0.2, 0, 0), DragonPose.JAW: Vector3(open, 0, 0),
		DragonPose.WINGS: Vector3(0.30 - 0.08 * breath, 8.0 * breath, 0), DragonPose.FACE: Vector3(0.28, 0, 0),
	}
