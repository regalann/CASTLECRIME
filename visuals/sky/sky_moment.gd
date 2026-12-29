class_name SkyMoment
extends RefCounted
## Gökte arada bir olanların (kayan yıldız, uzak şimşek) anı. Şatodan ve soygunun saatinden çıkar: ağdan bir şey
## geçmeden bütün oyuncular aynısını aynı anda görür.

const LAST := CastleAtmosphere.DAWN_TIME / 2.0   # sn, gün ağarırken artık olmaz

## Beklenen an geldiyse yerini seçecek zar, gelmediyse null. `every` saniyede bir kez gelir.
static func roll(castle: StringName, every: int, seconds_left: int) -> RandomNumberGenerator:
	if seconds_left < LAST:
		return null
	var random := RandomNumberGenerator.new()
	random.seed = ("%s %d" % [castle, seconds_left / every]).hash()
	return random if random.randi_range(0, every - 1) == seconds_left % every else null
