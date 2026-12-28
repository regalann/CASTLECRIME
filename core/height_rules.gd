class_name HeightRules
extends RefCounted
## Boy ile ilgili saf hesaplar. Durum tutmaz; host ve istemci aynı sonucu alır.

## Normal boyda ortadaki değeri, uçlarda ilk ve son değeri verir.
static func _curve(height: float, v: Array) -> float:
	var h := clampf(height, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	if h <= Tuning.HEIGHT_BASE:
		return remap(h, Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, v[0], v[1])
	return remap(h, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX, v[1], v[2])

static func speed_mult(height: float) -> float:
	return _curve(height, Tuning.SPEED_MULT)

static func step_noise_mult(height: float) -> float:
	return _curve(height, Tuning.STEP_NOISE_MULT)

static func voice_pitch(height: float) -> float:
	return _curve(height, Tuning.VOICE_PITCH)

static func reach(height: float) -> float:
	return height + Tuning.REACH_ABOVE_HEAD

static func scares_cat(height: float) -> bool:
	return height >= Tuning.CAT_SCARE_HEIGHT

## Yeni [veren, alan] boylarını döndürür. Toplam boy hiç değişmez.
static func transfer(giver: float, receiver: float, amount: float) -> Array[float]:
	var moved := minf(amount, minf(giver - Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX - receiver))
	moved = maxf(moved, 0.0)
	return [giver - moved, receiver + moved]
