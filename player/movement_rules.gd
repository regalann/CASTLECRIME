class_name MovementRules
extends RefCounted
## Hareketin saf hesapları. Durum tutmaz; host, istemcinin hızını da bununla denetler.

enum Gait { CROUCH, WALK, RUN }

## Boya göre [en kısa, normal, en uzun] arasında değer.
static func by_height(height: float, v: Array) -> float:
	var h := clampf(height, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	if h <= Tuning.HEIGHT_BASE:
		return remap(h, Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, v[0], v[1])
	return remap(h, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX, v[1], v[2])

static func carry_mult(carried_mass: float) -> float:
	return maxf(1.0 - carried_mass * BodyTuning.CARRY_SLOW_PER_KG, BodyTuning.CARRY_MULT_MIN)

static func top_speed(gait: Gait, height: float, carried_mass := 0.0) -> float:
	var base: float = [Tuning.SPEED_CROUCH, Tuning.SPEED_WALK, Tuning.SPEED_RUN][gait]
	return base * HeightRules.speed_mult(height) * carry_mult(carried_mass)

static func jump_height(height: float) -> float:
	return by_height(height, BodyTuning.JUMP_HEIGHT)

static func stride(gait: Gait) -> float:
	return [BodyTuning.STRIDE_CROUCH, BodyTuning.STRIDE_WALK, BodyTuning.STRIDE_RUN][gait]

static func step_loudness(gait: Gait, height: float) -> float:
	var base: float = [Tuning.STEP_CROUCH, Tuning.STEP_WALK, Tuning.STEP_RUN][gait]
	return base * HeightRules.step_noise_mult(height)

static func impact_loudness(mass: float, speed: float) -> float:
	if speed < BodyTuning.IMPACT_MIN_SPEED:
		return 0.0
	return minf(BodyTuning.IMPACT_LOUDNESS * speed * sqrt(mass), BodyTuning.IMPACT_LOUDNESS_MAX)
