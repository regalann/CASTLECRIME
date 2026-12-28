class_name NoiseRules
extends RefCounted
## Gürültü ile ilgili saf hesaplar. Sayaç yalnızca host'ta tutulur.

static func hear_radius(loudness: float) -> float:
	return loudness * Tuning.HEAR_RADIUS_PER_LOUDNESS

## Bir dinleyicinin (kedi) duyduğu şiddet; yarıçapın dışında 0.
static func perceived(loudness: float, distance: float) -> float:
	var r := hear_radius(loudness)
	if r <= 0.0 or distance >= r:
		return 0.0
	return loudness * (1.0 - distance / r)

## Sayaca eklenen gürültü, uyuyan sahibe uzaklığına göre bu katla çarpılır: uzakta 1, başucunda METER_CLOSE_MAX.
static func closeness(distance: float) -> float:
	return clampf(Tuning.METER_FAR / maxf(distance, 0.01), 1.0, Tuning.METER_CLOSE_MAX)

static func meter_after(meter: float, added: float, delta: float) -> float:
	return clampf(meter + added - Tuning.METER_DECAY * delta, 0.0, Tuning.METER_MAX)

