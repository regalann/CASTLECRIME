class_name StretchStyle
extends RefCounted
## Bir yazının görünüşü. Ölçüler piksel, kalınlık harf birimidir (bkz. StretchGlyphs).

var fill := UiPalette.CREAM
var edge := UiPalette.INK
var edge_width := 4.0
var weight := StretchGlyphs.HEAVY
var gap := 9.0
var striped := false
## Çizgiler canlı renkte. Yalnızca büyük başlık için; okunacak yazıyı yorar.
var vivid := false
var shoes := false


static func big(color := UiPalette.CREAM, jersey := false) -> StretchStyle:
	var s := StretchStyle.new()
	s.fill = color
	s.striped = jersey
	s.shoes = jersey
	s.edge_width = 5.0
	s.gap = 15.0 if jersey else 11.0
	return s


static func small(color := UiPalette.CREAM) -> StretchStyle:
	var s := StretchStyle.new()
	s.fill = color
	s.weight = StretchGlyphs.LIGHT
	s.edge_width = 3.0
	s.gap = 14.0
	return s
