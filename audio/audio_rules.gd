class_name AudioRules
extends RefCounted
## Sesin saf hesapları: boy ve şiddet ne kadar yüksek, kalın ve uzaktan duyulur. Durum tutmaz.

enum Layer { CALM, SNEAK, TENSE, CHASE }

const SILENT_DB := -60.0
const STEP_DB := 5.0                  # normal boyda yürüyüşün düzeyi; müziğin üstünde kalmalı
const STEP_RANGE_DB := [-16.0, 8.0]   # en sessiz ve en gürültülü adımın buna göre farkı
const STEP_REACH := [7.0, 45.0]       # m, en sessiz ve en gürültülü adımın duyulduğu uzaklık
const STEP_PITCH := [1.35, 1.0, 0.72] # [en kısa, normal, en uzun]
const HEAVY_FROM := 1.95              # m, bu boydan sonra adımın altına ağır bir gümleme biner
const HEAVY_DB := [-14.0, 0.0]
const IMPACT_DB := [-14.0, 6.0]       # en hafif ve en sert çarpma
const MASKED_DB := -12.0              # çan ya da horlama sayacı örterken; oyuncu örtüldüğünü duysun
const SMALL_ROOM := 40.0              # m2
const LARGE_ROOM := 260.0

## Adımın düzeyi. Oyunun gürültü hesabıyla aynı şiddeti kullanır.
static func step_db(loudness: float) -> float:
	return STEP_DB + clampf(linear_to_db(maxf(loudness, 0.001) / Tuning.STEP_WALK), STEP_RANGE_DB[0], STEP_RANGE_DB[1])

static func step_pitch(height: float) -> float:
	return _by_height(height, STEP_PITCH)

## Kedinin duyduğundan biraz öteden duyulur: oyuncu arkadaşının gürültüsünü önce kendisi fark etsin.
static func step_reach(loudness: float) -> float:
	return clampf(NoiseRules.hear_radius(loudness) * 1.6, STEP_REACH[0], STEP_REACH[1])

## Ağır gümlemenin adıma göre düzeyi; kısa ve normal boyda hiç yok.
static func heavy_db(height: float) -> float:
	if height < HEAVY_FROM:
		return SILENT_DB
	return lerpf(HEAVY_DB[0], HEAVY_DB[1], inverse_lerp(HEAVY_FROM, Tuning.HEIGHT_MAX, minf(height, Tuning.HEIGHT_MAX)))

## Çarpmanın düzeyi; loudness 1'den 25'e kadar gelir.
static func impact_db(loudness: float) -> float:
	var t := clampf(log(maxf(loudness, 1.0)) / log(BodyTuning.IMPACT_LOUDNESS_MAX), 0.0, 1.0)
	return lerpf(IMPACT_DB[0], IMPACT_DB[1], t)

## Odanın yankısı: [oda büyüklüğü, ıslak oran]. Açık havada yankı yok denecek kadar azdır.
static func reverb(area: float, open_sky: bool) -> Vector2:
	if open_sky:
		return Vector2(0.2, 0.02)
	var t := clampf(inverse_lerp(SMALL_ROOM, LARGE_ROOM, area), 0.0, 1.0)
	return Vector2(lerpf(0.35, 0.85, t), lerpf(0.10, 0.24, t))

## Müzik katmanlarının ağırlığı (0-1), `Layer` sırasıyla.
static func music_mix(owner: EventBus.OwnerState, cat_chasing: bool, meter: float) -> Array[float]:
	if owner == EventBus.OwnerState.CHASING or cat_chasing:
		return [0.0, 0.0, 0.0, 1.0]
	if owner == EventBus.OwnerState.SEARCHING:
		return [0.0, 0.0, 1.0, 0.0]
	if owner == EventBus.OwnerState.RETURNING:
		return [0.7, 0.0, 0.4, 0.0]
	var alarm := clampf(inverse_lerp(50.0, 100.0, meter / Tuning.METER_MAX * 100.0), 0.0, 1.0)
	return [1.0, lerpf(0.7, 1.0, clampf(meter / 50.0, 0.0, 1.0)) * (1.0 - alarm), alarm * 0.6, 0.0]

static func _by_height(height: float, v: Array) -> float:
	var h := clampf(height, Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX)
	if h <= Tuning.HEIGHT_BASE:
		return remap(h, Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, v[0], v[1])
	return remap(h, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX, v[1], v[2])
