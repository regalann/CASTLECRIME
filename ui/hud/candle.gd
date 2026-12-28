class_name Candle
extends RefCounted
## Köşeli mum. Göstergede süre, menüde imleç.

## foot: mumun oturduğu yer. height: gövde boyu, piksel. Alevin orta noktasını döndürür.
static func draw(ink: Ink, foot: Vector2, height: float, width: float, time: float, lit := true, dish := true) -> Vector2:
	var half := width * 0.5
	var base := foot
	if dish:
		ink.disc(foot + Vector2(width * 1.05, -width * 0.30), Vector2(width * 0.28, width * 0.28), UiPalette.GOLD_DARK, 6)
		ink.shape([foot + Vector2(-width * 1.0, -width * 0.34), foot + Vector2(width * 1.0, -width * 0.34),
			foot + Vector2(width * 0.72, 0), foot + Vector2(-width * 0.72, 0)], UiPalette.GOLD)
		base.y -= width * 0.34
	var top := base.y - height
	if height > 1.0:
		ink.shape([Vector2(foot.x - half, base.y), Vector2(foot.x - half, top + 3), Vector2(foot.x - half * 0.6, top),
			Vector2(foot.x + half * 0.7, top - 2), Vector2(foot.x + half, top + 4), Vector2(foot.x + half, base.y)], UiPalette.CREAM)
		# Akan mum
		var drip := minf(height * 0.45, width * 0.9)
		ink.box(Rect2(foot.x - half - width * 0.08, top + 2, width * 0.26, drip), UiPalette.WHITE, width * 0.1, false)
		ink.box(Rect2(foot.x + half * 0.35, top + 1, width * 0.24, drip * 0.55), UiPalette.WHITE, width * 0.1, false)
	var wick := Vector2(foot.x, top - width * 0.28)
	ink.box(Rect2(foot.x - width * 0.05, wick.y, width * 0.1, width * 0.34), UiPalette.INK, 0.0, false)
	if not lit:
		return wick
	var lean := 0.0
	var stretch := 1.0
	if not UiSettings.reduce_motion:
		lean = (sin(time * 5.3) + sin(time * 11.7) * 0.5) * width * 0.09
		stretch = 1.0 + sin(time * 8.1) * 0.08 + sin(time * 3.1) * 0.06
	for i in 3:
		var k: float = [1.0, 0.66, 0.34][i]
		var w := width * 0.40 * k
		var h := width * 1.35 * k * stretch
		var low := wick + Vector2(0, width * 0.12)
		ink.shape([low, low + Vector2(-w, -h * 0.30), low + Vector2(-w * 0.55 + lean * 0.4 * k, -h * 0.66), low + Vector2(lean * k, -h),
			low + Vector2(w * 0.6 + lean * 0.4 * k, -h * 0.62), low + Vector2(w, -h * 0.28)], UiPalette.FLAME[i], i == 0)
	return wick - Vector2(0, width * 0.5)
