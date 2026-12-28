class_name LookRules
extends RefCounted
## Bakış ve kamera ile ilgili saf hesaplar. Açılar radyandır.

static func head_bob(height: float) -> float:
	return HeightRules._curve(height, Tuning.HEAD_BOB)

static func stride(height: float) -> float:
	return HeightRules._curve(height, Tuning.STRIDE_LENGTH)

## Farenin istediği dönüşten (backlog) bu karede gövdenin yapacağı kısım.
## Kısa ve normal boyda hemen, uzadıkça gecikerek ve sınırlı hızda döner.
static func turn_step(backlog: float, height: float, delta: float) -> float:
	var lag := HeightRules._curve(height, Tuning.TURN_LAG)
	var step := backlog if lag <= 0.0 else backlog * (1.0 - exp(-delta / lag))
	var cap := deg_to_rad(HeightRules._curve(height, Tuning.TURN_RATE_MAX)) * delta
	return clampf(step, -cap, cap)
