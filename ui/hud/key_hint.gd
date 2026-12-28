class_name KeyHint
extends RefCounted
## Tuş ve ne yaptığı: "[E] AL: TAÇ".

const LETTER := 26.0

static var _key := StretchStyle.small(UiPalette.INK)
static var _text := StretchStyle.small()


## at: satırın orta alt noktası. heights: yazının harf boyları (StretchType.draw gibi). Satırın sağ ucunu döndürür.
static func draw(item: CanvasItem, action: StringName, text: String, at: Vector2, heights: PackedFloat32Array) -> float:
	_key.edge_width = 0.0
	text = StretchType.upper(text)
	var key := StretchType.upper(KeyBinds.label(action))
	var key_wide := StretchType.width(key, LETTER * 0.8, _key) + 24.0
	var wide := key_wide + 16.0 + StretchType.width(text, LETTER, _text)
	var x := at.x - wide * 0.5
	var ink := Ink.new(4.0)
	var grow := minf(heights[0], 125.0)
	var tall := (LETTER + 18.0) * grow / 100.0
	ink.box(Rect2(x, at.y + 9.0 - tall, key_wide, tall), UiPalette.CREAM, 5.0)
	ink.flush(item)
	StretchType.draw(item, key, Vector2(x + 12.0, at.y - 2.0), LETTER * 0.8, _key, [grow])
	StretchType.draw(item, text, Vector2(x + key_wide + 16.0, at.y), LETTER, _text, heights)
	return x + wide
