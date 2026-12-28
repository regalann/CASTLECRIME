class_name GhostClips
extends RefCounted
## Hayaletin hareketleri. Sayıların anlamı: GhostPose.

const BODY := GhostPose.BODY
const BODY_TURN := GhostPose.BODY_TURN
const CHEST := GhostPose.CHEST
const HEAD := GhostPose.HEAD
const JAW := GhostPose.JAW
const FACE := GhostPose.FACE

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		assert(GhostClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = GhostClips.new().call(clip_name)
	return _made[clip_name]

## Ellerini öne sarkıtmış, parmak ucunda gibi sessizce sokulur.
func approach() -> PoseClip:
	return PoseClip.new(1.6, true).with_fade(0.35) \
		.key(0.0, _sneaking(1.0)).key(0.8, _sneaking(-1.0))

func _sneaking(side: float) -> Dictionary:
	return {
		BODY: Vector3(0, -0.06, 0), BODY_TURN: Vector3(20, side * 4.0, 0), CHEST: Vector3(12, 0, side * 4.0),
		HEAD: Vector3(-6, 0, side * -7.0), JAW: Vector3(12, 0, 0), FACE: Vector3(0.25, 0, 0),
		GhostPose.L_HAND: Vector3(0.10, 0.16 + 0.12 * side, 0.86), GhostPose.R_HAND: Vector3(0.10, 0.16 - 0.12 * side, 0.86),
		GhostPose.L_ELBOW: Vector3(0.7, 0.4, 0), GhostPose.R_ELBOW: Vector3(0.7, 0.4, 0),
		GhostPose.L_WRIST: Vector3(0, 0, -62), GhostPose.R_WRIST: Vector3(0, 0, -62),
	}

## Yakalandı! Utançtan elleriyle yüzünü kapatır, donup kalır; parmaklarının arasından bakar.
func frozen() -> PoseClip:
	return PoseClip.new(4.0, true).with_fade(0.12) \
		.key(0.0, _shy(0.0)).key(2.2, _shy(0.0)).key(2.5, _shy(1.0)).key(3.1, _shy(1.0)).key(3.3, _shy(0.0))

func _shy(peek: float) -> Dictionary:
	return {
		BODY: Vector3(0, -0.10, 0), BODY_TURN: Vector3(4, 16, 0), CHEST: Vector3(14, 8, 0),
		HEAD: Vector3(44.0 - 8.0 * peek, -4, 0), JAW: Vector3.ZERO, FACE: Vector3(0.9 - 0.7 * peek, 0, 1),
		GhostPose.L_HAND: Vector3(-0.24, 0.34, 0.80), GhostPose.R_HAND: Vector3(-0.24 + 0.14 * peek, 0.34 - 0.34 * peek, 0.80),
		GhostPose.L_ELBOW: Vector3(0.8, -1, 0), GhostPose.R_ELBOW: Vector3(0.8, -1, 0),
		GhostPose.L_WRIST: Vector3(0, 0, 0), GhostPose.R_WRIST: Vector3(0, 0, 0),
	}

## Aldığını göğsüne bastırmış, sevinçten sallanır.
func carry() -> PoseClip:
	return PoseClip.new(1.0, true).with_fade(0.25) \
		.key(0.0, _hugging(1.0)).key(0.5, _hugging(-1.0))

func _hugging(side: float) -> Dictionary:
	return {
		BODY: Vector3(0, 0.05, 0), BODY_TURN: Vector3(6, 0, side * 7.0), CHEST: Vector3(-4, side * 6.0, 0),
		HEAD: Vector3(-4, 0, side * 9.0), JAW: Vector3(16, 0, 0), FACE: Vector3(0.45, 0, 0),
		GhostPose.L_HAND: Vector3(-0.28, -0.16, 0.72), GhostPose.R_HAND: Vector3(-0.28, -0.16, 0.72),
		GhostPose.L_ELBOW: Vector3(1, -0.6, 0), GhostPose.R_ELBOW: Vector3(1, -0.6, 0),
		GhostPose.L_WRIST: Vector3(0, 0, 0), GhostPose.R_WRIST: Vector3(0, 0, 0),
	}

## Işıktan kaçar: kollar havada, ağzı açık.
func flee() -> PoseClip:
	return PoseClip.new(0.44, true).with_fade(0.15) \
		.key(0.0, _screaming(1.0)).key(0.22, _screaming(-1.0))

func _screaming(side: float) -> Dictionary:
	return {
		BODY: Vector3(0, 0.12, 0), BODY_TURN: Vector3(26, 0, side * 5.0), CHEST: Vector3(-6, 0, -side * 5.0),
		HEAD: Vector3(-16, side * 12.0, 0), JAW: Vector3(40, 0, 0), FACE: Vector3(0, 0, 0.6),
		GhostPose.L_HAND: Vector3(0.42 + 0.14 * side, 0.82, 0.10), GhostPose.R_HAND: Vector3(0.42 - 0.14 * side, 0.82, 0.10),
		GhostPose.L_ELBOW: Vector3(1, 0, -0.4), GhostPose.R_ELBOW: Vector3(1, 0, -0.4),
		GhostPose.L_WRIST: Vector3(0, 0, 30.0 * side), GhostPose.R_WRIST: Vector3(0, 0, -30.0 * side),
	}

## Uzanıp elindekini kapar.
func snatch() -> PoseClip:
	return PoseClip.new(0.7).with_fade(0.08) \
		.key(0.0, _swipe(-8.0, Vector3(0.45, 0.30, 0.10), 6.0)).key(0.16, _swipe(28.0, Vector3(0.0, -0.02, 0.98), 36.0)) \
		.key(0.30, _swipe(26.0, Vector3(-0.16, -0.06, 0.94), 34.0)).key(0.6, _swipe(0.0, Vector3(-0.26, -0.16, 0.70), 14.0))

func _swipe(lean: float, hand: Vector3, open: float) -> Dictionary:
	return {BODY_TURN: Vector3(lean, 0, 0), HEAD: Vector3(-lean * 0.4, 0, 0), JAW: Vector3(open, 0, 0), FACE: Vector3(0, 0, 0.5)} \
			.merged(GhostPose.hands(hand, Vector3(1, -0.5, 0)))
