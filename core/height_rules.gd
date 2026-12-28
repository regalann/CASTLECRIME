class_name HeightRules
extends RefCounted
## Boy ile ilgili saf hesaplar. Durum tutmaz; host ve istemci aynı sonucu alır.

## Boya bağlı değer. Üç değerli dizi [HEIGHT_SMALL, HEIGHT_BASE, HEIGHT_TALL] noktalarını verir, dışında sabit kalır.
## Beş değerli dizi [HEIGHT_MIN, HEIGHT_SMALL, HEIGHT_BASE, HEIGHT_TALL, HEIGHT_MAX] noktalarını verir.
static func curve(height: float, v: Array) -> float:
	var knots := [Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL] if v.size() == 3 \
			else [Tuning.HEIGHT_MIN, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, Tuning.HEIGHT_MAX]
	var h := clampf(height, knots[0], knots[-1])
	for i in range(1, knots.size()):
		if h <= knots[i]:
			return remap(h, knots[i - 1], knots[i], v[i - 1], v[i])
	return v[-1]

static func speed_mult(height: float) -> float:
	return curve(height, Tuning.SPEED_MULT)

static func step_noise_mult(height: float) -> float:
	return curve(height, Tuning.STEP_NOISE_MULT)

static func voice_pitch(height: float) -> float:
	return curve(height, Tuning.VOICE_PITCH)

static func reach(height: float) -> float:
	return height + Tuning.REACH_ABOVE_HEAD

static func scares_cat(height: float) -> bool:
	return height >= Tuning.CAT_SCARE_HEIGHT

## Yeni [veren, alan] boylarını döndürür. Toplam boy hiç değişmez; alanın üst sınırı yoktur.
static func transfer(giver: float, receiver: float, amount: float) -> Array[float]:
	var moved := minf(amount, giver - Tuning.HEIGHT_MIN)
	moved = maxf(moved, 0.0)
	return [giver - moved, receiver + moved]

## Bu kadar kişilik ekipte bir oyuncunun çıkabileceği en büyük boy; ötekiler en kısa hâline iner.
static func tallest_possible(players: int) -> float:
	return Tuning.HEIGHT_BASE + maxi(players - 1, 0) * (Tuning.HEIGHT_BASE - Tuning.HEIGHT_MIN)

## Şato planında yazan boyun (en çok PLAN_TOP_HEIGHT), ekipteki kişi sayısına göre karşılığı.
## Normal boyla alınan eşya hiç yükselmez, ONE_GIVER_HEIGHT isteyen her ekipte tek arkadaşla alınır.
## `ceiling` tutma noktasının çıkabileceği en büyük yüksekliktir.
static func needed_height(planned: float, players: int, ceiling := INF) -> float:
	if planned <= Tuning.HEIGHT_BASE:
		return planned
	var top: float = Tuning.TOP_NEEDED_HEIGHT[clampi(players, 1, Tuning.MAX_PLAYERS) - 1]
	var needed := minf(planned, top)
	if players > 1 and planned > Tuning.ONE_GIVER_HEIGHT:
		needed = remap(planned, Tuning.ONE_GIVER_HEIGHT, Tuning.PLAN_TOP_HEIGHT, Tuning.ONE_GIVER_HEIGHT, top)
	return minf(needed, ceiling - Tuning.REACH_ABOVE_HEAD)
