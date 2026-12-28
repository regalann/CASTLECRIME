class_name MovementRules
extends RefCounted
## Hareketin saf hesapları. Durum tutmaz; host, istemcinin hızını da bununla denetler.

enum Gait { CROUCH, WALK, RUN, SWIM }

## Boya göre [en kısa, normal, en uzun] arasında değer.
static func by_height(height: float, v: Array) -> float:
	var h := clampf(height, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	if h <= Tuning.HEIGHT_BASE:
		return remap(h, Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, v[0], v[1])
	return remap(h, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX, v[1], v[2])

static func carry_mult(carried_mass: float) -> float:
	return maxf(1.0 - carried_mass * BodyTuning.CARRY_SLOW_PER_KG, BodyTuning.CARRY_MULT_MIN)

static func top_speed(gait: Gait, height: float, carried_mass := 0.0) -> float:
	var base: float = [Tuning.SPEED_CROUCH, Tuning.SPEED_WALK, Tuning.SPEED_RUN, BodyTuning.SPEED_SWIM][gait]
	return base * HeightRules.speed_mult(height) * carry_mult(carried_mass)

## Suda yürürken hızın kaçta kaçı kalır. submerged: gövdenin su altındaki oranı.
static func wade_mult(submerged: float) -> float:
	return lerpf(1.0, BodyTuning.WADE_MULT_MIN, clampf(submerged, 0.0, 1.0))

static func jump_height(height: float) -> float:
	return by_height(height, BodyTuning.JUMP_HEIGHT)

static func stride(gait: Gait) -> float:
	return [BodyTuning.STRIDE_CROUCH, BodyTuning.STRIDE_WALK, BodyTuning.STRIDE_RUN, BodyTuning.STRIDE_SWIM][gait]

static func step_loudness(gait: Gait, height: float) -> float:
	var base: float = [Tuning.STEP_CROUCH, Tuning.STEP_WALK, Tuning.STEP_RUN, BodyTuning.STEP_SWIM][gait]
	return base * HeightRules.step_noise_mult(height)

static func impact_loudness(mass: float, speed: float) -> float:
	if speed < BodyTuning.IMPACT_MIN_SPEED:
		return 0.0
	return minf(BodyTuning.IMPACT_LOUDNESS * speed * sqrt(mass), BodyTuning.IMPACT_LOUDNESS_MAX)
