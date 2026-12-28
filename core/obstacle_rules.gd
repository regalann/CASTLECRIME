class_name ObstacleRules
extends RefCounted
## Engellerin boy ve sesle ilgili saf hesapları. Durum tutmaz; davranışı ai/ ve interact/ yazar.

static func reaches_high_part(height: float) -> bool:
	return height >= CastleTuning.TALL

static func is_deep_voice(height: float) -> bool:
	return height >= CastleTuning.DEEP_VOICE

static func is_thin_voice(height: float) -> bool:
	return height <= CastleTuning.THIN_VOICE

static func herds_geese(height: float) -> bool:
	return height <= CastleTuning.GOOSE_HERD_HEIGHT

## Gıcırdayan tahtada adım sesinin çarpanı.
static func creak_mult(height: float) -> float:
	return CastleTuning.CREAK_MULT if height > CastleTuning.CREAK_HEIGHT else 1.0

## Tablo yalnızca kendi göz hizasındakini görür. `eye` yerden göz yüksekliğidir; çömelince alçalır.
static func portrait_sees(eye: float) -> bool:
	return eye >= CastleTuning.PORTRAIT_EYE_MIN and eye <= CastleTuning.PORTRAIT_EYE_MAX

## Suda yürüyebilir mi? Yürüyemeyen yüzer: ses çıkarır, büyük eşya taşıyamaz.
static func can_wade(height: float, depth: float) -> bool:
	return height >= depth + CastleTuning.TIDE_WADE_MARGIN

## Rüzgârın itişi: 1 tam savrulur, 0 hiç etkilenmez.
static func wind_factor(height: float) -> float:
	return clampf(inverse_lerp(CastleTuning.TALL, CastleTuning.WIND_FULL_HEIGHT, height), 0.0, 1.0)

static func gate_accepts(height: float, wanted: float) -> bool:
	return absf(height - wanted) <= CastleTuning.GATE_TOLERANCE + 0.0001

## Sisin içinde mi? `head` yerden baş yüksekliğidir; çömelince alçalır.
static func coughs(head: float) -> bool:
	return head < CastleTuning.FOG_TOP

## Penguenlerin peşine takılacağı oyuncu; en uzun belli değilse 0.
static func penguin_leader(heights: Dictionary[int, float]) -> int:
	var leader := 0
	var tallest := 0.0
	var second := 0.0
	for id in heights:
		if heights[id] > tallest:
			second = tallest
			tallest = heights[id]
			leader = id
		else:
			second = maxf(second, heights[id])
	return leader if tallest - second >= CastleTuning.PENGUIN_HEIGHT_GAP - 0.0001 else 0

## Dönemli engeller (çan, gelgit, rüzgâr, asker müziği, horlama) için ortak saat.
## Her dönem kapalı başlar ve son `on_time` saniyede açık olur.
static func cycle_on(elapsed: float, period: float, on_time: float) -> bool:
	return fposmod(elapsed, period) >= period - on_time
