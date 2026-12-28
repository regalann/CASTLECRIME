class_name StretchType
extends RefCounted
## Uzayan harflerle yazı çizer. Çizen düğümün malzemesi StretchType.material() olmalı; yoksa çizgili kazak görünmez.

static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://ui/type/stretch.gdshader")
	return _material


## Türkçede i büyüyünce İ olur.
static func upper(text: String) -> String:
	if TranslationServer.get_locale().begins_with("tr"):
		text = text.replace("i", "İ")
	return text.to_upper()


## size: normal boydaki büyük harfin piksel yüksekliği.
static func width(text: String, size: float, style: StretchStyle, tabular := false) -> float:
	var total := 0.0
	for ch in text:
		total += _advance(ch, size, style, tabular) + style.gap * size / 100.0
	return maxf(total - style.gap * size / 100.0, 0.0)


## at: ilk harfin sol alt köşesi. heights: her harfin boyu, 100 normaldir; tek eleman hepsine uygulanır.
## fills verilirse harfler sırayla bu renkleri alır.
static func draw(item: CanvasItem, text: String, at: Vector2, size: float, style: StretchStyle,
		heights: PackedFloat32Array = [100.0], fills: PackedColorArray = [], tabular := false) -> void:
	var k := size / 100.0
	var edge := PackedVector2Array()
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var shoes := Ink.new(style.edge_width, style.edge)
	var x := at.x
	for i in text.length():
		var ch := text[i]
		var height := heights[mini(i, heights.size() - 1)]
		var fill := style.fill if fills.is_empty() else fills[i % fills.size()]
		var step := _advance(ch, size, style, tabular)
		if height <= 0.5 or ch == " ":
			x += step + style.gap * k
			continue
		if not StretchGlyphs.has(ch):
			_draw_fallback(item, ch, Vector2(x, at.y), size, height, fill, style)
			x += step + style.gap * k
			continue
		var glyph := StretchGlyphs.of(ch, height, style.weight, style.edge_width / k)
		var inset := (step - glyph.width * k) * 0.5
		var place := Transform2D(0.0, Vector2(k, k), 0.0, Vector2(x + inset, at.y))
		edge.append_array(place * glyph.edge)
		points.append_array(place * glyph.fill)
		if style.striped:
			uvs.append_array(Transform2D(Vector2(1.5, 0), Vector2(0, 1), Vector2.ZERO) * glyph.fill_uv if style.vivid else glyph.fill_uv)
		var paint := PackedColorArray()
		paint.resize(glyph.fill.size())
		paint.fill(fill)
		colors.append_array(paint)
		if style.shoes:
			for foot in glyph.feet:
				_shoe(shoes, Vector2(x + inset + foot.x * k, at.y), foot.y, k * style.weight)
		x += step + style.gap * k
	if style.edge_width > 0.0 and not edge.is_empty():
		Ink.triangles(item, edge, [style.edge])
	if not points.is_empty():
		Ink.triangles(item, points, colors, uvs)
	shoes.flush(item)


static func draw_centered(item: CanvasItem, text: String, at: Vector2, size: float, style: StretchStyle,
		heights: PackedFloat32Array = [100.0], fills: PackedColorArray = [], tabular := false) -> void:
	draw(item, text, at - Vector2(width(text, size, style, tabular) * 0.5, 0.0), size, style, heights, fills, tabular)


## Rakamlar sayarken yerinde dursun diye tabular'da hepsi aynı eni kaplar.
static func _advance(ch: String, size: float, style: StretchStyle, tabular: bool) -> float:
	if tabular and ch.is_valid_int():
		return StretchGlyphs.advance("0", style.weight) * size / 100.0
	if StretchGlyphs.has(ch):
		return StretchGlyphs.advance(ch, style.weight) * size / 100.0
	return ThemeDB.fallback_font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _fallback_size(size)).x


static func _fallback_size(size: float) -> int:
	return maxi(roundi(size * 1.35), 1)


## Alfabede olmayan harf (oyuncu adlarında çıkabilir) Godot'nun yazı tipiyle, aynı boya uzatılarak çizilir.
static func _draw_fallback(item: CanvasItem, ch: String, at: Vector2, size: float, height: float, fill: Color,
		style: StretchStyle) -> void:
	item.draw_set_transform(at, 0.0, Vector2(1.0, height / 100.0))
	var font := ThemeDB.fallback_font
	if style.edge_width > 0.0:
		item.draw_char_outline(font, Vector2.ZERO, ch, _fallback_size(size), roundi(style.edge_width * 2.0), style.edge)
	item.draw_char(font, Vector2.ZERO, ch, _fallback_size(size), fill)
	item.draw_set_transform(Vector2.ZERO)


static func _shoe(ink: Ink, at: Vector2, side: float, leg: float) -> void:
	var back := at.x - side * leg * 0.62
	var front := at.x + side * leg * 1.05
	var left := minf(back, front)
	var size := absf(front - back)
	var sole := leg * 0.24
	ink.box(Rect2(left, at.y - sole, size, sole), UiPalette.WHITE)
	var toe := at.x + side * leg * 0.98
	ink.shape([Vector2(back, at.y - sole), Vector2(back, at.y - leg * 0.85), Vector2(at.x + side * leg * 0.55, at.y - leg * 0.85),
		Vector2(toe, at.y - leg * 0.5), Vector2(toe, at.y - sole)], UiPalette.SHOE)
