class_name StrideRules
extends RefCounted
## Adımın saf hesapları. Bacak boyundan ve hızdan adım uzunluğu, sıklığı ve yerde kalma payı çıkar.
## Uzun oyuncu ağır ve geniş, kısa oyuncu sık ve küçük adım atar; ayrı ayrı animasyon gerekmez.

const GRAVITY := 9.8
const MAX_FREQUENCY := 4.5  # /sn, bundan hızlı bacak yalnızca bulanıklık olur; saniyede 9 basış

## Hızın bacağa göre büyüklüğü. Aynı sayı, her boyda aynı yürüyüş biçimi demektir (Froude).
static func pace(speed: float, leg: float) -> float:
	return speed / sqrt(GRAVITY * leg)

## Bir ayağın döngünün kaçta kaçında yerde kaldığı. 0,5'in altı koşudur: iki ayak birden havalanır.
static func ground_share(p: float) -> float:
	if p < 0.6:
		return remap(p, 0.0, 0.6, 0.68, 0.58)
	if p < 1.3:
		return remap(p, 0.6, 1.3, 0.58, 0.42)
	return maxf(remap(p, 1.3, 3.0, 0.42, 0.30), 0.28)

## Bu hızda ve bu bacakla yerde kalma payı. Adım sıklığı sınıra dayandıysa (cüce) ayak, bacağın yettiğinden
## uzun süre yerde kalmaz; aradaki yolu gövde iki ayağı da havadayken alır.
static func ground_share_at(speed: float, leg: float) -> float:
	var share := ground_share(pace(speed, leg))
	if speed <= 0.0:
		return share
	return minf(share, ground_travel(speed, leg) * frequency(speed, leg) / speed)

## Yerdeki bacağın dikeyden en çok kaç radyan açıldığı.
static func leg_swing(p: float) -> float:
	return deg_to_rad(lerpf(14.0, 40.0, clampf(p / 1.6, 0.0, 1.0)))

## Bir ayak yerdeyken gövdenin aldığı yol (m).
static func ground_travel(speed: float, leg: float) -> float:
	return 2.0 * leg * sin(leg_swing(pace(speed, leg)))

## Saniyedeki çift adım.
static func frequency(speed: float, leg: float) -> float:
	var cycle := ground_travel(speed, leg) / ground_share(pace(speed, leg))
	return minf(speed / cycle, MAX_FREQUENCY)
