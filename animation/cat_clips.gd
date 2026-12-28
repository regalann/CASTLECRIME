class_name CatClips
extends RefCounted
## Kedinin kısa hareketleri. Sayıların anlamı: QuadPose.

const BODY := QuadPose.BODY
const BODY_TURN := QuadPose.BODY_TURN
const SPINE := QuadPose.SPINE
const CHEST := QuadPose.CHEST
const NECK := QuadPose.NECK
const HEAD := QuadPose.HEAD
const FREE := QuadPose.FREE
const FACE := QuadPose.FACE
const GROUND := QuadPose.GROUND

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		assert(CatClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = CatClips.new().call(clip_name)
	return _made[clip_name]

## Kuyruk: rise yerden açısı (0 düz arkada, 90 dik), side ile yana, curl ile ucu bükülür.
static func tail(rise: float, side := 0.0, curl := 0.0) -> Dictionary:
	var out := {}
	for i in 4:
		out[QuadPose.TAIL_1 + i] = Vector3(QuadPose.TAIL_FLAT[i] + (rise if i == 0 else curl), side, 0)
	return out

func _pose(channels: Dictionary, with_tail: Dictionary) -> Dictionary:
	return channels.merged(with_tail, true)

func _paws(front: Vector3, back: Vector3) -> Dictionary:
	return {
		QuadPose.L_FRONT: front, QuadPose.R_FRONT: front, QuadPose.L_BACK: back, QuadPose.R_BACK: back,
	}

# --- Uyku ---

## Kıvrılmış uyur: baş ve kuyruk aynı yanda buluşur.
func sleep() -> PoseClip:
	return PoseClip.new(3.6, true).with_fade(0.45) \
		.key(0.0, _curled(0.0)).key(1.5, _curled(1.0)).key(3.0, _curled(0.0))

func _curled(breath: float) -> Dictionary:
	return _pose({
		GROUND: Vector3(1, 0.105 + 0.006 * breath, 0), BODY: Vector3(-0.07, 0, 0.09),
		BODY_TURN: Vector3(0, -28, 0), SPINE: Vector3(-1.5 * breath, 34, 0), CHEST: Vector3(1.5, 36, 0),
		NECK: Vector3(50, 30, 0), HEAD: Vector3(-14, 24, 10), FREE: Vector3(1, 1, 1), FACE: Vector3(1, 0, 1),
	}.merged(_paws(Vector3(-0.03, -0.06, 0.08), Vector3(0.0, -0.06, 0.08)), true), tail(-22, -58, 2))

## Yattığı yerde başını kaldırıp dinler; kuyruğunun ucu oynar.
func stir() -> PoseClip:
	return PoseClip.new(2.4, true).with_fade(0.35) \
		.key(0.0, _listening(-26.0, 0.0)).key(0.5, _listening(-24.0, 22.0)).key(0.8, _listening(-26.0, 0.0)) \
		.key(1.3, _listening(28.0, 0.0)).key(1.8, _listening(30.0, 24.0)).key(2.0, _listening(26.0, 0.0))

func _listening(yaw: float, flick: float) -> Dictionary:
	var out := _curled(0.5)
	out.merge({
		SPINE: Vector3(0, 30, 0), CHEST: Vector3(-10, 30, 0), NECK: Vector3(-12, 0, 0),
		HEAD: Vector3(-4, yaw + 20.0, 5), FREE: Vector3(1, 0, 1), FACE: Vector3(0.5, 0, 0),
	}, true)
	out[QuadPose.TAIL_4] += Vector3(flick, 0, 0)
	return out

## Zıplayarak uyanır, sırtını kabartır, gerinir gibi öne eğilir.
func wake() -> PoseClip:
	return PoseClip.new(0.7).with_fade(0.08) \
		.key(0.0, _arched(0.0, 0.3)).key(0.16, _arched(0.09, 1.0)).key(0.32, _arched(0.0, 1.0)) \
		.key(0.5, _stretched()).key(0.7, _arched(0.0, 0.0))

func _arched(jump: float, k: float) -> Dictionary:
	return _pose({
		GROUND: Vector3.ZERO, BODY: Vector3(0, jump + 0.02 * k, 0), BODY_TURN: Vector3(-24.0 * k, 0, 0), SPINE: Vector3(26.0 * k, 0, 0),
		CHEST: Vector3(24.0 * k, 0, 0), NECK: Vector3.ZERO, HEAD: Vector3(-4, 0, 0),
		FREE: Vector3(minf(jump * 12.0, 1.0), 0, minf(jump * 12.0, 1.0)), FACE: Vector3(0, 0.8 * k, 0),
	}, tail(25.0 + 65.0 * k))

func _stretched() -> Dictionary:
	return _pose({
		GROUND: Vector3.ZERO, BODY: Vector3(0, 0.01, -0.03), BODY_TURN: Vector3(24, 0, 0), SPINE: Vector3(4, 0, 0), CHEST: Vector3(-8, 0, 0),
		NECK: Vector3(-10, 0, 0), HEAD: Vector3(-12, 0, 0), FREE: Vector3.ZERO, FACE: Vector3(0.6, 0.9, 0),
	}, tail(70))

# --- Uyanıkken ---

## Köşeye sinmiş: sırt kabarık, kuyruk dimdik, tıslar.
func cower() -> PoseClip:
	return PoseClip.new(0.5, true).with_fade(0.2).key(0.0, _hiss(0.0)).key(0.25, _hiss(1.0))

func _hiss(k: float) -> Dictionary:
	return _pose({
		BODY: Vector3(0.004 * k, 0.012, 0.0), BODY_TURN: Vector3(-38, 0, 0), SPINE: Vector3(42, 0, 0), CHEST: Vector3(40, 0, 0),
		HEAD: Vector3(8, 0, 0), FACE: Vector3(0, 0.7 + 0.3 * k, 0),
	}, tail(124, 0, 3.0 * k))

## Kaptan süt içer: baş aşağıda, dil hızlı, kuyruk keyifle sallanır.
func drink() -> PoseClip:
	return PoseClip.new(0.34, true).with_fade(0.3).key(0.0, _lap(0.0)).key(0.17, _lap(1.0))

func _lap(k: float) -> Dictionary:
	return {
		BODY: Vector3(0, -0.012, -0.02), BODY_TURN: Vector3(14, 0, 0), SPINE: Vector3(10, 0, 0), CHEST: Vector3(16, 0, 0),
		NECK: Vector3(38, 0, 0), HEAD: Vector3(40.0 + 5.0 * k, 0, 0), FACE: Vector3(0.6, 0.45 * k, 1),
	}

## Hırsızın üstüne atlar.
func pounce() -> PoseClip:
	return PoseClip.new(0.65).with_fade(0.06) \
		.key(0.0, _leap(-0.05, 8.0, 0.0, Vector3(0, -0.19, 0))) \
		.key(0.10, _leap(-0.07, 6.0, 0.0, Vector3(0, -0.19, 0))) \
		.key(0.28, _leap(0.24, -32.0, 1.0, Vector3(0.03, 0.02, 0.19))) \
		.key(0.42, _leap(0.16, -4.0, 1.0, Vector3(0.0, -0.12, 0.15))) \
		.key(0.55, _leap(-0.04, 6.0, 0.0, Vector3(0, -0.19, 0))) \
		.key(0.65, _leap(0.0, 0.0, 0.0, Vector3(0, -0.19, 0)))

func _leap(up: float, pitch: float, air: float, front: Vector3) -> Dictionary:
	return _pose({
		BODY: Vector3(0, up, 0), BODY_TURN: Vector3(pitch, 0, 0), SPINE: Vector3.ZERO, CHEST: Vector3(-6.0 * air, 0, 0),
		HEAD: Vector3(-6.0 * air, 0, 0), FREE: Vector3(air, 0, air), FACE: Vector3(0, air, 0),
	}.merged(_paws(front, Vector3(0.0, -0.16, -0.12)), true), tail(20.0 + 30.0 * air))
