class_name LookRules
extends RefCounted
## Bakış ve kamera ile ilgili saf hesaplar. Açılar radyandır.

static func head_bob(height: float) -> float:
	return HeightRules.curve(height, Tuning.HEAD_BOB)

static func stride(height: float) -> float:
	return HeightRules.curve(height, Tuning.STRIDE_LENGTH)

## Kafasına eşya gelenin gözü (yukarı-aşağı, sağ-sol, yana yatma). after: çarpmadan beri, left: ayılmasına kalan sn.
## Başı önce öne düşer, sonra dünya döner ve ayıldıkça durulur.
static func dizziness(after: float, left: float) -> Vector3:
	var nod := minf(after / 0.05, 1.0) * exp(-after * 5.0)
	var spin := smoothstep(0.0, 0.25, after) * smoothstep(0.0, 1.0, left)
	return Vector3(sin(after * 2.9) * Tuning.DIZZY_SWAY * spin - Tuning.DIZZY_NOD * nod,
			sin(after * 2.1) * Tuning.DIZZY_SWAY * spin, sin(after * 4.2) * Tuning.DIZZY_ROLL * spin) * (PI / 180.0)

## Farenin istediği dönüşten (backlog) bu karede gövdenin yapacağı kısım.
## Kısa ve normal boyda hemen, uzadıkça gecikerek ve sınırlı hızda döner.
static func turn_step(backlog: float, height: float, delta: float) -> float:
	var lag := HeightRules.curve(height, Tuning.TURN_LAG)
	var step := backlog if lag <= 0.0 else backlog * (1.0 - exp(-delta / lag))
	var cap := deg_to_rad(HeightRules.curve(height, Tuning.TURN_RATE_MAX)) * delta
	return clampf(step, -cap, cap)
