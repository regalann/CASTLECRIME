class_name DayStairs
extends Control
## On gün, on basamak: her günün rakamı o günün hedefi kadar uzundur. Bölümler arasında boşluk vardır.
## Düğümün alt kenarı rafın üstüdür.

const LETTER := 34.0

var day := 1:
	set(value):
		day = value
		queue_redraw()

var _style := StretchStyle.big()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_style.edge_width = 4.0
	_style.gap = 6.0


static func height_of(for_day: int) -> float:
	var first := float(DayRules.quota(1))
	return 80.0 + 300.0 * (DayRules.quota(for_day) - first) / (DayRules.quota(Castles.count()) - first)


func _draw() -> void:
	var x := 0.0
	for i in range(1, Castles.count() + 1):
		if i > 1 and Castles.CHAPTER_STARTS.has(i):
			x += 20.0
		_style.fill = UiPalette.CREAM
		if i < day:
			_style.fill = UiPalette.GOLD
		elif i > day:
			_style.fill = UiPalette.CREAM_DIM.darkened(0.25)
		else:
			_style.fill = UiPalette.CREAM
		var text := str(i)
		StretchType.draw(self, text, Vector2(x, size.y), LETTER, _style, [height_of(i)])
		var wide := StretchType.width(text, LETTER, _style)
		if i == day:
			var ink := Ink.new(4.0)
			var tip := Vector2(x + wide * 0.5, size.y - height_of(i) * LETTER / 100.0)
			Candle.draw(ink, tip + Vector2(0, -4), 0.0, 26.0, 0.0, true, false)
			ink.flush(self)
		x += wide + 12.0
