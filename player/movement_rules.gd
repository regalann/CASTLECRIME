class_name MovementRules
extends RefCounted
## Hareketin saf hesapları. Durum tutmaz; host, istemcinin hızını da bununla denetler.

## SNEAK: ayakta sessiz yürüyüş; çömelen kadar yavaş ve sessizdir, ama boyu kısalmaz.
enum Gait { CROUCH, WALK, RUN, SWIM, SNEAK }

## Boya göre değer; dizinin anlamı HeightRules.curve'dedir.
static func by_height(height: float, v: Array) -> float:
	return HeightRules.curve(height, v)

static func carry_mult(carried_mass: float) -> float:
	return maxf(1.0 - carried_mass * BodyTuning.CARRY_SLOW_PER_KG, BodyTuning.CARRY_MULT_MIN)

static func top_speed(gait: Gait, height: float, carried_mass := 0.0) -> float:
	var base: float = [Tuning.SPEED_CROUCH, Tuning.SPEED_WALK, Tuning.SPEED_RUN, BodyTuning.SPEED_SWIM, Tuning.SPEED_CROUCH][gait]
	return base * HeightRules.speed_mult(height) * carry_mult(carried_mass)

## Suda yürürken hızın kaçta kaçı kalır. submerged: gövdenin su altındaki oranı.
static func wade_mult(submerged: float) -> float:
	return lerpf(1.0, BodyTuning.WADE_MULT_MIN, clampf(submerged, 0.0, 1.0))

static func jump_height(height: float) -> float:
	return by_height(height, BodyTuning.JUMP_HEIGHT)

## Tam o yüksekliğe çıkaran ilk hız. Motor hızı adım adım azaltır; yarım adımlık fazlası burada düşülür.
static func jump_speed(height: float, gravity: float, delta: float) -> float:
	return gravity * (sqrt(delta * delta * 0.25 + 2.0 * jump_height(height) / gravity) - delta * 0.5)

## İnişin sertliği: kendi zıplamasından inen 1, alçak sekip inen daha az, yüksekten düşen daha çok.
static func landing_mult(height: float, drop: float) -> float:
	return minf(sqrt(maxf(drop, 0.0) / jump_height(height)), BodyTuning.LAND_MULT_MAX)

static func stride(gait: Gait) -> float:
	return [BodyTuning.STRIDE_CROUCH, BodyTuning.STRIDE_WALK, BodyTuning.STRIDE_RUN, BodyTuning.STRIDE_SWIM, BodyTuning.STRIDE_CROUCH][gait]

static func step_loudness(gait: Gait, height: float) -> float:
	var base: float = [Tuning.STEP_CROUCH, Tuning.STEP_WALK, Tuning.STEP_RUN, BodyTuning.STEP_SWIM, Tuning.STEP_CROUCH][gait]
	return base * HeightRules.step_noise_mult(height)

## Cepteki ganimet bu yürüyüşte şıngırdar mı? Çömelen ve sessiz yürüyen çantasını tutar, yüzeninki suyun içindedir.
static func jingles(gait: Gait) -> bool:
	return gait == Gait.WALK or gait == Gait.RUN

static func impact_loudness(mass: float, speed: float) -> float:
	if speed < BodyTuning.IMPACT_MIN_SPEED:
		return 0.0
	return minf(BodyTuning.IMPACT_LOUDNESS * speed * sqrt(mass), BodyTuning.IMPACT_LOUDNESS_MAX)
