class_name SoldierClips
extends RefCounted
## Kurmalı askerin hareketleri: sert, kesik, oyuncak gibi. Sayıların anlamı: HumanPose.

static var _made: Dictionary[StringName, PoseClip] = {}

static func find(clip_name: StringName) -> PoseClip:
	if clip_name not in _made:
		assert(SoldierClips.new().has_method(clip_name), "Böyle bir hareket yok: %s" % clip_name)
		_made[clip_name] = SoldierClips.new().call(clip_name)
	return _made[clip_name]

## Kollar düz, omuz hizasına kadar; yürürken ve yerinde sayarken aynı.
func _arms(side: float) -> Dictionary:
	return {
		HumanPose.L_HAND: Vector3(0.05, -0.62 if side < 0.0 else -0.94, 0.74 if side < 0.0 else -0.28),
		HumanPose.R_HAND: Vector3(0.05, -0.62 if side > 0.0 else -0.94, 0.74 if side > 0.0 else -0.28),
		HumanPose.ELBOWS: Vector3(0.4, -0.4, -1), HumanPose.WRISTS: Vector3.ZERO,
	}

## Müzik çalarken yerinde sayar: bir diz yukarı, öbür kol öne.
func march() -> PoseClip:
	var clip := PoseClip.new(1.0, true).with_fade(0.12)
	for i in 2:
		var side := 1.0 - 2.0 * i
		var up := Vector3(0.0, -0.62, 0.46)
		var down := Vector3(0.0, -0.99, 0.0)
		var pose := _arms(side).merged({
			HumanPose.HIPS: Vector3(-0.03 * side, 0.02, 0), HumanPose.HIPS_TURN: Vector3(0, 0, -2.0 * side), HumanPose.CHEST: Vector3(-4, side * 5.0, 0),
			HumanPose.HEAD: Vector3(-3, 0, side * 3.0), HumanPose.FREE: Vector3(1, 0, 0),
			HumanPose.L_FOOT: up if side > 0.0 else down, HumanPose.R_FOOT: up if side < 0.0 else down,
			HumanPose.L_ANKLE: Vector3(18 if side > 0.0 else 0, 0, 0), HumanPose.R_ANKLE: Vector3(18 if side < 0.0 else 0, 0, 0),
		})
		clip.key(0.5 * i + 0.14, pose).key(0.5 * i + 0.34, pose)
		clip.key(0.5 * i + 0.46, {HumanPose.HIPS: Vector3(0, -0.02, 0), HumanPose.L_FOOT: down, HumanPose.R_FOOT: down, HumanPose.L_ANKLE: Vector3.ZERO, HumanPose.R_ANKLE: Vector3.ZERO})
	return clip

## Müzik sustu: elini gözüne siper eder, başı bir saat gibi tık tık döner.
func watch() -> PoseClip:
	var clip := PoseClip.new(3.2, true).with_fade(0.07)
	var stops: Array[float] = [-48.0, -24.0, 0.0, 24.0, 48.0, 24.0, 0.0, -24.0]
	for i in stops.size():
		clip.key(0.4 * i, _scanning(stops[i])).key(0.4 * i + 0.32, _scanning(stops[i]))
	return clip

func _scanning(yaw: float) -> Dictionary:
	return {
		HumanPose.HIPS: Vector3.ZERO, HumanPose.HIPS_TURN: Vector3.ZERO, HumanPose.SPINE: Vector3.ZERO, HumanPose.CHEST: Vector3(2, yaw * 0.25, 0), HumanPose.HEAD: Vector3(4, yaw, 0),
		HumanPose.R_HAND: Vector3(0.03 - yaw * 0.004, 0.86, 0.48 - absf(yaw) * 0.001), HumanPose.R_ELBOW: Vector3(1, -0.1, 0), HumanPose.R_WRIST: Vector3(-30, -65, 0),
		HumanPose.L_HAND: Vector3(0.05, -0.97, 0.0), HumanPose.L_ELBOW: Vector3(0.4, -0.4, -1), HumanPose.L_WRIST: Vector3.ZERO, HumanPose.FACE: Vector3(0, 0, 0.6),
	}

## Kıpırdayanı gördü: borusunu ağzına götürüp öttürür.
func trumpet() -> PoseClip:
	return PoseClip.new(0.7, true).with_fade(0.12) \
		.key(0.0, _blowing(0.0)).key(0.12, _blowing(1.0)).key(0.45, _blowing(0.8)).key(0.6, _blowing(0.1))

func trumpet_once() -> PoseClip:
	return PoseClip.new(1.0).with_fade(0.12) \
		.key(0.0, _blowing(0.0)).key(0.2, _blowing(1.0)).key(0.75, _blowing(0.8)).key(0.9, _blowing(0.1))

func _blowing(push: float) -> Dictionary:
	return {
		HumanPose.HIPS: Vector3(0, 0.01 * push, 0), HumanPose.HIPS_TURN: Vector3.ZERO, HumanPose.SPINE: Vector3(-5.0 * push, 0, 0), HumanPose.CHEST: Vector3(-6.0 - 4.0 * push, 0, 0),
		HumanPose.HEAD: Vector3(-6.0 - 6.0 * push, 0, 0),
		HumanPose.R_HAND: Vector3(-0.30, 0.16 + 0.02 * push, 0.66), HumanPose.R_ELBOW: Vector3(1, -0.4, 0), HumanPose.R_WRIST: Vector3(0, 0, -8),
		HumanPose.L_HAND: Vector3(0.20, -0.42, 0.10), HumanPose.L_ELBOW: Vector3(1, 0, -0.5), HumanPose.L_WRIST: Vector3(0, 0, -30),
		HumanPose.FACE: Vector3(0.75 * push, 0, 1),
	}

## Kurması bitti: beli kırılır, kolları sallanıp durur.
func unwound() -> PoseClip:
	return PoseClip.new(3.0, true).with_fade(0.6) \
		.key(0.0, _slumped(1.0)).key(1.5, _slumped(-1.0))

func _slumped(side: float) -> Dictionary:
	return {
		HumanPose.HIPS: Vector3(0, -0.10, -0.05), HumanPose.HIPS_TURN: Vector3(10, 0, 0), HumanPose.SPINE: Vector3(26, 0, 0), HumanPose.CHEST: Vector3(24, 0, 0),
		HumanPose.HEAD: Vector3(40, 0, side * 2.0), HumanPose.NECK: Vector3(10, 0, 0), HumanPose.FREE: Vector3(0, 0.9, 0),
		HumanPose.L_HAND: Vector3(0.02, -0.95, 0.10 + 0.05 * side), HumanPose.R_HAND: Vector3(0.02, -0.95, 0.10 - 0.05 * side),
		HumanPose.ELBOWS: Vector3(0.4, 0, -1), HumanPose.WRISTS: Vector3(0, 0, -10), HumanPose.FACE: Vector3(0.8, 0, 1),
	}
