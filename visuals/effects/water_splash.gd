class_name WaterSplash
extends RefCounted
## Suya basan ayağın, kulaç atanın ve suya düşen eşyanın sıçrattığı su.

const DROPS := Color(0.86, 0.98, 1.0, 0.9)
const SPRAY := Color(0.90, 1.0, 0.98, 0.16)
const LOUDEST := 6.0   # bundan gürültülüsü daha büyük sıçratmaz

## `at` yüzeydeki nokta, `loudness` gürültünün şiddetidir: orta boylunun adımı 1 civarındadır.
static func burst(parent: Node, at: Vector3, loudness: float) -> void:
	# Yuvarlanır: aynı şiddetteki sıçramalar aynı hazır parçayı kullanır.
	var force := snappedf(sqrt(clampf(loudness, 0.1, LOUDEST)), 0.5)
	Particles.burst(parent, at, roundi(8.0 + 10.0 * force), 0.6, Particles.puff_mesh(0.018 + 0.012 * force), DROPS, 1.5 + 1.3 * force, 9.0)
	Particles.puff(parent, at, 8, 0.25 + 0.25 * force, SPRAY, 0.5 + 0.5 * force)
