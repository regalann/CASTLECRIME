class_name AudioRules
extends RefCounted
## Sesin saf hesapları: boy ve şiddet ne kadar yüksek, kalın ve uzaktan duyulur. Durum tutmaz.

enum Layer { CALM, SNEAK, TENSE, CHASE }

const SILENT_DB := -60.0
const STEP_DB := 5.0                  # normal boyda yürüyüşün düzeyi; müziğin üstünde kalmalı
## Koşma > yürüme > sessiz yürüme. Asıl fark kayıtlardadır (`_build/sfx_house.py`), bu onun üstüne biner: böylece
## yakındaki adım tavana dayansa da, dev de yürüse cüce de, üçü birbirinden aynı kadar ayrı duyulur.
const GAIT_DB: Dictionary[MovementRules.Gait, float] = {
	MovementRules.Gait.CROUCH: -1.5, MovementRules.Gait.SNEAK: -1.5, MovementRules.Gait.WALK: 0.0, MovementRules.Gait.RUN: 1.5,
}
## Gümlemenin, titremenin ve gıcırtının yürüyüşe göre ayrı kaydı yoktur; fark hem düzeylerine hem tavanlarına biner.
const GAIT_LAYER_DB: Dictionary[MovementRules.Gait, float] = {
	MovementRules.Gait.CROUCH: -8.0, MovementRules.Gait.SNEAK: -8.0, MovementRules.Gait.WALK: 0.0, MovementRules.Gait.RUN: 5.0,
}
const LAYER_CEILING_DB := 0.0         # yürüyenin gümlemesi yakında en çok bu kadar
# Kendi ayağı kulağa çok yakındır, uzaklıkla hesaplansa yürüyüş de koşu da tavana dayanır, cüce de gümbürderdi.
const OWN_STEP_DB := 1.5              # normal boyda yürüyenin kendi adımının kulaktaki düzeyi
const OWN_SQUEEZE := 0.75             # sessiz ve gürültülü adımın buna uzaklığı bu oranla küçülür
const STEP_LOWEST_DB := -22.0         # en sessiz adımın buna göre farkı
const STEP_KNEE_DB := 8.0             # normalden bu kadar gürültülü adımın fazlası dörtte bir duyulur: dev altında yürüyünce kulak acımasın
const STEP_REACH := [7.0, 60.0]       # m, en sessiz ve en gürültülü adımın duyulduğu uzaklık
# Beş değer şu boylar içindir: [0,50 m, 1,00 m, 1,85 m, 2,70 m, 7,25 m]
const STEP_PITCH := [1.8, 1.35, 1.0, 0.72, 0.5]
const HEAVY_FROM := 1.95              # m, bu boydan sonra adımın altına ağır bir gümleme biner
const HEAVY_DB := [-14.0, 0.0, 1.0]   # [HEAVY_FROM, HEIGHT_TALL, HEIGHT_MAX]
const QUAKE_FROM := 3.2               # m, bu boydan sonra her adımda yer titrer, tabaklar şıngırdar
const QUAKE_DB := [-14.0, 0.0]        # [QUAKE_FROM, HEIGHT_MAX]
const JINGLE_DB := [-13.0, -2.0]      # cepteki ganimetin şıngırtısı, adımın kendisine göre: [tek eşya, dolu cepler]
const NEAR_CEILING_DB := 3.0          # oynatıcı yakındaki sesi bundan yükseğe çıkarmaz (AudioStreamPlayer3D.max_db)
const IMPACT_DB := [-14.0, 6.0]       # en hafif ve en sert çarpma
const MASKED_DB := -12.0              # çan ya da horlama sayacı örterken; oyuncu örtüldüğünü duysun
const SMALL_ROOM := 40.0              # m2
const LARGE_ROOM := 260.0

## Adımın düzeyi. Oyunun gürültü hesabıyla aynı şiddeti kullanır; boy ve zemin eğriden, yürüyüş GAIT_DB'den gelir.
static func step_db(loudness: float, gait := MovementRules.Gait.WALK) -> float:
	var usual := Tuning.STEP_WALK
	if GAIT_DB.has(gait):
		usual = MovementRules.step_loudness(gait, Tuning.HEIGHT_BASE)
	var db := linear_to_db(maxf(loudness, 0.001) / usual)
	return STEP_DB + GAIT_DB.get(gait, 0.0) + maxf(minf(db, STEP_KNEE_DB) + maxf(db - STEP_KNEE_DB, 0.0) * 0.25, STEP_LOWEST_DB)

## Kendi adımının kulaktaki düzeyi; step: aynı adımın `step_db` düzeyi.
static func own_step_db(step: float) -> float:
	return OWN_STEP_DB + (step - STEP_DB) * OWN_SQUEEZE

static func step_pitch(height: float) -> float:
	return HeightRules.curve(height, STEP_PITCH)

## Kedinin duyduğundan biraz öteden duyulur: oyuncu arkadaşının gürültüsünü önce kendisi fark etsin.
static func step_reach(loudness: float) -> float:
	return clampf(NoiseRules.hear_radius(loudness) * 1.6, STEP_REACH[0], STEP_REACH[1])

## Ağır gümlemenin adıma göre düzeyi; kısa ve normal boyda hiç yok.
static func heavy_db(height: float) -> float:
	if height < HEAVY_FROM:
		return SILENT_DB
	if height < Tuning.HEIGHT_TALL:
		return remap(height, HEAVY_FROM, Tuning.HEIGHT_TALL, HEAVY_DB[0], HEAVY_DB[1])
	return remap(minf(height, Tuning.HEIGHT_MAX), Tuning.HEIGHT_TALL, Tuning.HEIGHT_MAX, HEAVY_DB[1], HEAVY_DB[2])

## Devin adımında titreyen yerin düzeyi. Adımın kendisi yakında tavana dayandığı için ona göre değil,
## tavana göre verilir: yoksa 3,5 metrelik de 7 metrelik de aynı gürlükte titretirdi.
static func quake_db(height: float, step_volume: float) -> float:
	if height < QUAKE_FROM:
		return SILENT_DB
	var by_height := remap(minf(height, Tuning.HEIGHT_MAX), QUAKE_FROM, Tuning.HEIGHT_MAX, QUAKE_DB[0], QUAKE_DB[1])
	return minf(step_volume, NEAR_CEILING_DB) + by_height

## Cebinde ganimet taşıyanın her adımına binen şıngırtı.
static func jingle_db(items: int) -> float:
	if items <= 0:
		return SILENT_DB
	return remap(clampi(items, 1, InteractTuning.POCKETS), 1, InteractTuning.POCKETS, JINGLE_DB[0], JINGLE_DB[1])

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
