class_name KeyHint
extends RefCounted
## Tuş ve ne yaptığı: "[E] AL: TAÇ".

const LETTER := 32.0

static var _key := StretchStyle.small(UiPalette.INK)
static var _text := StretchStyle.small()


static func width(action: StringName, text: String) -> float:
	return _key_width(StretchType.upper(KeyBinds.label(action))) + 16.0 + StretchType.width(StretchType.upper(text), LETTER, _text)


static func _key_width(key: String) -> float:
	return StretchType.width(key, LETTER * 0.8, _key) + 24.0


## at: satırın orta alt noktası. heights: yazının harf boyları (StretchType.draw gibi). Satırın sağ ucunu döndürür.
static func draw(item: CanvasItem, action: StringName, text: String, at: Vector2, heights: PackedFloat32Array,
		fill := UiPalette.CREAM) -> float:
	_key.edge_width = 0.0
	_text.fill = fill
	var wide := width(action, text)
	text = StretchType.upper(text)
	var key := StretchType.upper(KeyBinds.label(action))
	var key_wide := _key_width(key)
	var x := at.x - wide * 0.5
	var ink := Ink.new(4.0)
	var grow := minf(heights[0], 125.0)
	var tall := (LETTER + 18.0) * grow / 100.0
	ink.box(Rect2(x, at.y + 9.0 - tall, key_wide, tall), UiPalette.CREAM, 5.0)
	ink.flush(item)
	StretchType.draw(item, key, Vector2(x + 12.0, at.y - 2.0), LETTER * 0.8, _key, [grow])
	StretchType.draw(item, text, Vector2(x + key_wide + 16.0, at.y), LETTER, _text, heights)
	return x + wide
