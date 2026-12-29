class_name DartFace
extends RefCounted
## dart_board modelinin üstündeki çizim: nereye saplanan ok kaç puandır.
## Yerler tahtanın bull düğümüne göredir (m); x sağa, y yukarıdır.

## Dilimler, tepedekinden başlayıp saat yönünde.
const SECTORS: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Yarıçaplar (m). İkili halkanın dışında rakamların yazdığı puansız kenar vardır; tahta RIM'de biter.
const BULL := 0.035
const OUTER_BULL := 0.075
const TRIPLE := Vector2(0.180, 0.215)
const DOUBLE := Vector2(0.300, 0.340)
const RIM := 0.450

## Ortası 50, çevresi 25; üçlü halka dilimin üç, ikili halka iki katı. Çizimin dışı 0'dır.
static func score(at: Vector2) -> int:
	var far := at.length()
	if far <= BULL:
		return 50
	if far <= OUTER_BULL:
		return 25
	if far > DOUBLE.y:
		return 0
	var points := sector(at)
	if far >= TRIPLE.x and far <= TRIPLE.y:
		return points * 3
	return points * 2 if far >= DOUBLE.x else points

## Yerin düştüğü dilimin sayısı, halkaya bakmadan.
static func sector(at: Vector2) -> int:
	var turn := fposmod(atan2(at.x, at.y), TAU) / TAU
	return SECTORS[roundi(turn * SECTORS.size()) % SECTORS.size()]
