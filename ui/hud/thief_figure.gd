class_name ThiefFigure
extends RefCounted
## Karakter modelinin arayüzdeki hâli. Oranlar assets/characters/body_stretch.gd ile aynıdır:
## baş ve ayak sabit kalır, gövde ve bacaklar uzar.

const TROUSERS := Color("5b5870")
const _HEAD := 0.40
const _ANKLE := 0.10


## foot: iki ayağın ortası. mouth: 0 kapalı, 1 açık. look: bakış yönü, -1..1.
static func draw(ink: Ink, foot: Vector2, per_metre: float, height: float, slot: int, hat: int,
		mouth := 0.0, look := Vector2.ZERO, blink := false) -> void:
	var k := (height - _HEAD - _ANKLE) / (Tuning.HEIGHT_BASE - _HEAD - _ANKLE)
	var at := Transform2D(0.0, Vector2(per_metre, -per_metre), 0.0, foot)
	var y := func(v: float) -> float: return _ANKLE + (v - _ANKLE) * k
	var jersey := CrewBook.color(slot)

	for side: float in [-1.0, 1.0]:
		# Kol, gövdenin arkasında
		var shoulder: float = y.call(1.29)
		var hand := shoulder - 0.44 * lerpf(1.0, k, 0.7)
		ink.shape(at * PackedVector2Array([Vector2(side * 0.13, shoulder), Vector2(side * 0.24, shoulder - 0.03),
			Vector2(side * 0.36, hand + 0.05), Vector2(side * 0.24, hand + 0.02)]), jersey)
		ink.disc(at * Vector2(side * 0.31, hand), Vector2(0.075, 0.075) * per_metre, UiPalette.CHARCOAL, 6)
		ink.shape(at * PackedVector2Array([Vector2(side * 0.10 - 0.075, 0.06), Vector2(side * 0.10 + 0.075, 0.06),
			Vector2(side * 0.10 + 0.08, y.call(0.80)), Vector2(side * 0.10 - 0.08, y.call(0.80))]), TROUSERS)
		var toe := side * 0.05
		ink.box(_rect(at, side * 0.11 + toe - 0.12, 0.0, 0.24, 0.05), UiPalette.WHITE)
		ink.box(_rect(at, side * 0.11 + toe - 0.105, 0.04, 0.21, 0.08), UiPalette.SHOE, 0.02 * per_metre)

	ink.box(_rect(at, -0.195, y.call(0.72), 0.39, y.call(0.91) - y.call(0.72)), TROUSERS)
	ink.box(_rect(at, -0.205, y.call(0.885), 0.41, 0.055), UiPalette.BELT)
	var ring: Array[Vector2] = [Vector2(0.198, 0.92), Vector2(0.20, 1.00), Vector2(0.206, 1.08), Vector2(0.212, 1.16),
		Vector2(0.212, 1.24), Vector2(0.185, 1.31), Vector2(0.10, 1.365)]
	for i in ring.size() - 1:
		var a := ring[i]
		var b := ring[i + 1]
		ink.shape(at * PackedVector2Array([Vector2(-a.x, y.call(a.y)), Vector2(a.x, y.call(a.y)),
			Vector2(b.x, y.call(b.y)), Vector2(-b.x, y.call(b.y))]), jersey if i % 2 == 0 else UiPalette.CREAM)
	ink.box(_rect(at, -0.075, y.call(1.33), 0.15, maxf(y.call(1.45) - y.call(1.33), 0.02) + 0.03), UiPalette.SKIN)

	head(ink, at * Vector2(0.0, height - _HEAD), per_metre, hat, mouth, look, blink)


## chin: çenenin orta noktası. hat: CrewBook.Member.hat.
static func head(ink: Ink, chin: Vector2, per_metre: float, hat: int, mouth := 0.0, look := Vector2.ZERO,
		blink := false) -> void:
	var at := Transform2D(0.0, Vector2(per_metre, -per_metre), 0.0, chin)
	for side: float in [-1.0, 1.0]:
		ink.disc(at * Vector2(side * 0.20, 0.20), Vector2(0.035, 0.06) * per_metre, UiPalette.SKIN, 6)
	ink.box(_rect(at, -0.19, 0.0, 0.38, 0.40), UiPalette.SKIN, 0.09 * per_metre)
	ink.box(_rect(at, -0.198, 0.185, 0.396, 0.135), UiPalette.INK, 0.0, false)
	for side: float in [-1.0, 1.0]:
		var eye := at * Vector2(side * 0.08, 0.25)
		if blink:
			ink.box(Rect2(eye - Vector2(0.06, 0.012) * per_metre, Vector2(0.12, 0.024) * per_metre), UiPalette.WHITE, 0.0, false)
			continue
		ink.disc(eye, Vector2(0.062, 0.07) * per_metre, UiPalette.WHITE, 8, false)
		ink.disc(eye + Vector2(look.x * 0.03, look.y * 0.03) * per_metre, Vector2(0.026, 0.034) * per_metre,
			UiPalette.INK, 6, false)
	var open := 0.012 + 0.06 * mouth
	ink.box(_rect(at, -0.06, 0.075 - open, 0.12, open * 2.0), UiPalette.SHOE, open * per_metre * 0.6, false)
	ink.disc(at * Vector2(0.0, 0.165), Vector2(0.045, 0.04) * per_metre, UiPalette.SKIN_DARK, 6, false)
	_hat(ink, at, per_metre, hat)


static func _hat(ink: Ink, at: Transform2D, per_metre: float, hat: int) -> void:
	match posmod(hat, 5):
		0:  # bere
			ink.shape(at * PackedVector2Array([Vector2(-0.19, 0.40), Vector2(0.19, 0.40), Vector2(0.15, 0.51),
				Vector2(0.06, 0.55), Vector2(-0.06, 0.55), Vector2(-0.15, 0.51)]), UiPalette.CHARCOAL)
			ink.box(_rect(at, -0.21, 0.34, 0.42, 0.085), TROUSERS, 0.02 * per_metre)
		1:  # melon
			ink.shape(at * PackedVector2Array([Vector2(-0.17, 0.38), Vector2(0.17, 0.38), Vector2(0.15, 0.49),
				Vector2(0.08, 0.54), Vector2(-0.08, 0.54), Vector2(-0.15, 0.49)]), TROUSERS)
			ink.box(_rect(at, -0.17, 0.385, 0.34, 0.05), UiPalette.CREW[0], 0.0, false)
			ink.box(_rect(at, -0.27, 0.34, 0.54, 0.045), TROUSERS)
		2:  # silindir
			ink.shape(at * PackedVector2Array([Vector2(-0.16, 0.38), Vector2(0.16, 0.38), Vector2(0.19, 0.70),
				Vector2(-0.19, 0.70)]), UiPalette.CHARCOAL)
			ink.box(_rect(at, -0.165, 0.385, 0.33, 0.06), UiPalette.CREW[4], 0.0, false)
			ink.box(_rect(at, -0.27, 0.34, 0.54, 0.045), UiPalette.CHARCOAL)
		3:  # bandana
			ink.shape(at * PackedVector2Array([Vector2(0.17, 0.34), Vector2(0.31, 0.27), Vector2(0.29, 0.38), Vector2(0.17, 0.41)]),
				UiPalette.CREW[0])
			ink.shape(at * PackedVector2Array([Vector2(-0.20, 0.33), Vector2(0.20, 0.33), Vector2(0.18, 0.44),
				Vector2(0.10, 0.48), Vector2(-0.10, 0.48), Vector2(-0.18, 0.44)]), UiPalette.CREW[0])
			for x: float in [-0.12, 0.0, 0.12]:
				ink.disc(at * Vector2(x, 0.385), Vector2(0.018, 0.018) * per_metre, UiPalette.WHITE, 4, false)
		4:  # pervaneli
			ink.box(_rect(at, 0.05, 0.34, 0.26, 0.04), UiPalette.CREW[1])
			ink.shape(at * PackedVector2Array([Vector2(-0.19, 0.35), Vector2(0.0, 0.35), Vector2(0.0, 0.53),
				Vector2(-0.08, 0.52), Vector2(-0.16, 0.46)]), UiPalette.CREW[1])
			ink.shape(at * PackedVector2Array([Vector2(0.0, 0.35), Vector2(0.19, 0.35), Vector2(0.16, 0.46),
				Vector2(0.08, 0.52), Vector2(0.0, 0.53)]), UiPalette.CREW[2])
			ink.box(_rect(at, -0.012, 0.53, 0.024, 0.06), UiPalette.CREAM)
			ink.box(_rect(at, -0.13, 0.585, 0.26, 0.03), UiPalette.CREW[3])


static func _rect(at: Transform2D, x: float, y: float, width: float, height: float) -> Rect2:
	return (at * Rect2(x, y, width, height)).abs()
