class_name StretchGlyphs
extends RefCounted
## Oyunun kendi alfabesi. Harfler karakterler gibi uzar: çizgi kalınlığı ve "baş" bölümü sabit kalır,
## yalnızca bacaklar uzar. BASE altında ise harf yassılır.
## Birim: BASE = normal büyük harf boyu. Taban çizgisi y = 0, yukarısı eksi.

const BASE := 100.0
const HEAVY := 24.0
const LIGHT := 16.0

const _COUNTER := 40.0   # iki dikey çizginin arası (eksenden eksene)
const _WAIST := 50.0     # tepeden bele; uzayınca değişmez
const _CUT := 12.0       # pah
const _CACHE_MAX := 4000

const SUPPORTED := "AÂBCÇDEFGĞHIİÎJKLMNOÖPQRSŞTUÜÛVWXYZ0123456789 .,:;!?'\"-+/%&()<>=_…·×"

static var _cache: Dictionary[Vector4i, StretchGlyphs] = {}

var width := 0.0
var fill := PackedVector2Array()
var fill_uv := PackedVector2Array()
var edge := PackedVector2Array()
## Ayakkabı giyecek bacakların x konumu ve yönü (Vector2(x, -1 veya 1)).
var feet := PackedVector2Array()

var _h := BASE
var _t := HEAVY
var _grow := 0.0


static func has(ch: String) -> bool:
	return SUPPORTED.contains(ch)


static func of(ch: String, height: float, weight: float, edge_width: float) -> StretchGlyphs:
	var key := Vector4i(ch.unicode_at(0), roundi(height * 2.0), roundi(weight * 2.0), roundi(edge_width * 4.0))
	var glyph: StretchGlyphs = _cache.get(key)
	if glyph == null:
		if _cache.size() >= _CACHE_MAX:
			_cache.clear()
		glyph = StretchGlyphs.new()
		glyph._make(ch, height, weight, edge_width)
		_cache[key] = glyph
	return glyph


static func advance(ch: String, weight: float) -> float:
	match ch:
		" ":
			return 30.0
		"I", "İ", "Î", "!":
			return weight
		".", ",", ":", ";", "'", "·":
			return weight * 0.9
		"M":
			return weight + 60.0
		"W":
			return weight + 62.0
		"1", "(", ")":
			return weight + 18.0
		"\"":
			return weight * 1.7
		"…":
			return weight * 3.4
		"%":
			return weight + 56.0
		"&", "Q":
			return weight + 46.0
		"E", "F", "L":
			return weight + 32.0
	return weight + _COUNTER


func _make(ch: String, height: float, weight: float, edge_width: float) -> void:
	_t = weight
	_grow = edge_width
	_h = maxf(height, BASE)
	width = advance(ch, weight)
	_build(ch)
	var move := Transform2D(0.0, Vector2(0.0, -_h))
	if height < BASE:
		move = Transform2D(0.0, Vector2(1.0, height / BASE), 0.0, Vector2(0.0, -height))
	fill = move * fill
	edge = move * edge
	fill_uv.resize(fill.size())
	for i in fill.size():
		fill_uv[i] = Vector2(2.0, -fill[i].y)  # bkz. stretch.gdshader


func _build(ch: String) -> void:
	var h := _h
	var w := width
	var l := _t * 0.5          # sol eksen
	var r := w - l             # sağ eksen
	var x := w * 0.5
	var top := l
	var low := h - l
	var m := _WAIST
	var c := _CUT
	var tip := m - _t * 0.5 - 5.0   # açık uçların bittiği yer
	match ch:
		"A", "Â":
			_line([l, h, l, top + c, l + c, top, r - c, top, r, top + c, r, h])
			_line([l, m, r, m])
			feet = [Vector2(l, -1), Vector2(r, 1)]
			if ch == "Â":
				_roof(x)
		"B":
			_line([l, 0, l, h])
			_line([l, top, r - c - 2, top, r - 3, top + c, r - 3, m - c, r - c - 2, m, l, m])
			_line([l, m, r - c, m, r, m + c, r, low - c, r - c, low, l, low])
		"C", "Ç":
			_line([r, tip + 6, r, top + c, r - c, top, l + c, top, l, top + c, l, low - c, l + c, low, r - c, low, r, low - c, r, h - tip - 6])
			if ch == "Ç":
				_cedilla(x)
		"D":
			_line([l, 0, l, h])
			_line([l, top, r - c * 1.5, top, r, top + c * 1.5, r, low - c * 1.5, r - c * 1.5, low, l, low])
		"E":
			_line([l, 0, l, h])
			_line([l, top, w, top])
			_line([l, m, w - 5, m])
			_line([l, low, w, low])
		"F":
			_line([l, 0, l, h])
			_line([l, top, w, top])
			_line([l, m, w - 5, m])
			feet = [Vector2(l, 1)]
		"G", "Ğ":
			_line([r, tip + 2, r, top + c, r - c, top, l + c, top, l, top + c, l, low - c, l + c, low, r - c, low, r, low - c, r, m + 8, x + 1, m + 8])
			if ch == "Ğ":
				_line([x - 17, -28, x - 9, -16, x + 9, -16, x + 17, -28], _t * 0.62)
		"H":
			_line([l, 0, l, h])
			_line([r, 0, r, h])
			_line([l, m, r, m])
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"I", "Î":
			_line([l, 0, l, h])
			if ch == "Î":
				_roof(l)
			feet = [Vector2(l, 1)]
		"İ":
			_line([l, 0, l, h])
			_dot(l, -_t * 0.5 - 8)
			feet = [Vector2(l, 1)]
		"J":
			_line([r, 0, r, low - c, r - c, low, l + c, low, l, low - c, l, h - tip - 4])
		"K":
			_line([l, 0, l, h])
			_slant(r + 1, 0, l + 3, m + 12)
			_slant(l + 8, m - 14, r, h)
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"L":
			_line([l, 0, l, h])
			_line([l, low, w, low])
		"M":
			_line([l, 0, l, h])
			_line([r, 0, r, h])
			_slant(l + 2, 0, x, m + 16)
			_slant(r - 2, 0, x, m + 16)
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"N":
			_line([l, 0, l, h])
			_line([r, 0, r, h])
			_slant(l + 1, 0, r - 5, m + 34)
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"O", "Ö":
			_ring(l, top, r, low, c * 1.2)
			if ch == "Ö":
				_dots(x)
		"P":
			_line([l, 0, l, h])
			_line([l, top, r - c, top, r, top + c, r, m + 4 - c, r - c, m + 4, l, m + 4])
			feet = [Vector2(l, 1)]
		"Q":
			r = _COUNTER + l
			_ring(l, top, r, low, c * 1.2)
			_slant(r - 14, h - 34, r + 4, h + 4)
		"R":
			_line([l, 0, l, h])
			_line([l, top, r - c, top, r, top + c, r, m - c, r - c, m, l, m])
			_line([x - 4, m, r - c, m, r, m + c, r, h])
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"S", "Ş":
			_line([r, tip, r, top + c, r - c, top, l + c, top, l, top + c, l, m - c, l + c, m, r - c, m, r, m + c, r, low - c, r - c, low, l + c, low, l, low - c, l, h - tip + 2])
			if ch == "Ş":
				_cedilla(x)
		"T":
			_line([0, top, w, top])
			_line([x, top, x, h])
			feet = [Vector2(x, 1)]
		"U", "Ü", "Û":
			_line([l, 0, l, low - c, l + c, low, r - c, low, r, low - c, r, 0])
			if ch == "Ü":
				_dots(x)
			elif ch == "Û":
				_roof(x)
		"V":
			_line([l, 0, l, h - 46])
			_line([r, 0, r, h - 46])
			_slant(l, h - 46.5, x - 1, h)
			_slant(r, h - 46.5, x + 1, h)
		"W":
			_line([l, 0, l, low - c, l + c, low, r - c, low, r, low - c, r, 0])
			_line([x, m - 14, x, low])
		"X":
			_slant(l, 0, x, m + 5)
			_slant(r, 0, x, m + 5)
			_slant(x, m - 5, l, h)
			_slant(x, m - 5, r, h)
			feet = [Vector2(l, -1), Vector2(r, 1)]
		"Y":
			_slant(l, 0, x, m + 8)
			_slant(r, 0, x, m + 8)
			_line([x, m - 6, x, h])
			feet = [Vector2(x, 1)]
		"Z":
			_line([0, top, w, top])
			_line([0, low, w, low])
			_slant(r - 4, _t * 0.6, l + 4, h - _t * 0.6)
		"0":
			_ring(l, top, r, low, c)
		"1":
			_line([r, 0, r, h])
			_shape([r, 0, r, _t, 0, _t + 13, 0, 13])
			feet = [Vector2(r, 1)]
		"2":
			_line([l, tip, l, top + c, l + c, top, r - c, top, r, top + c, r, m - c, r - c, m, l + c, m, l, m + c, l, h])
			_line([l, low, w, low])
		"3":
			_line([l, tip, l, top + c, l + c, top, r - c, top, r, top + c, r, m - c, r - c, m, x - 8, m])
			_line([x - 8, m, r - c, m, r, m + c, r, low - c, r - c, low, l + c, low, l, low - c, l, h - tip + 2])
		"4":
			_line([l, 0, l, m + 8, w, m + 8])
			_line([r - 3, 0, r - 3, h])
			feet = [Vector2(r - 3, 1)]
		"5":
			_line([w, top, l, top, l, m, r - c, m, r, m + c, r, low - c, r - c, low, l + c, low, l, low - c, l, h - tip + 2])
		"6":
			_line([r, tip, r, top + c, r - c, top, l + c, top, l, top + c, l, low - c, l + c, low, r - c, low, r, low - c, r, m + c, r - c, m, l, m])
		"7":
			# Üst köşesi keskin, bacağı solda: yuvarlak hâli soru işareti gibi okunuyordu
			_line([0, top, r, top, r, m - 12, x - 6, m + 20, x - 6, h])
			feet = [Vector2(x - 6, 1)]
		"8":
			_ring(l + 2, top, r - 2, m, c)
			_ring(l, m, r, low, c)
		"9":
			_line([r, m, l + c, m, l, m - c, l, top + c, l + c, top, r - c, top, r, top + c, r, low - c, r - c, low, l + c, low, l, low - c, l, h - tip + 2])
		".":
			_dot(x, h - _t * 0.5)
		"·":
			_dot(x, h - 50.0)
		"…":
			for i in 3:
				_dot(_t * 0.5 + i * _t * 1.2, h - _t * 0.5)
		",":
			_shape([x - _t * 0.5, h - _t, x + _t * 0.5, h - _t, x + _t * 0.5, h, x - _t * 0.1, h + 14, x - _t * 0.5, h + 14])
		":":
			_dot(x, h - _t * 0.5)
			_dot(x, h - 62.0)
		";":
			_dot(x, h - 62.0)
			_shape([x - _t * 0.5, h - _t, x + _t * 0.5, h - _t, x + _t * 0.5, h, x - _t * 0.1, h + 14, x - _t * 0.5, h + 14])
		"!":
			_shape([0, 0, w, 0, w - 3, h - _t - 10, 3, h - _t - 10])
			_dot(x, h - _t * 0.5)
		"?":
			_line([l, tip, l, top + c, l + c, top, r - c, top, r, top + c, r, m - c, r - c, m, x, m + 4, x, h - _t - 10])
			_dot(x, h - _t * 0.5)
		"'":
			_shape([0, 0, w, 0, w - 4, 26, 4, 26])
		"\"":
			var q := _t * 0.7
			_shape([0, 0, q, 0, q - 3, 26, 3, 26])
			_shape([w - q, 0, w, 0, w - 3, 26, w - q + 3, 26])
		"-":
			_line([4, h - 48, w - 4, h - 48])
		"_":
			_line([0, low, w, low])
		"=":
			_line([4, h - 66, w - 4, h - 66], _t * 0.8)
			_line([4, h - 32, w - 4, h - 32], _t * 0.8)
		"+":
			_line([2, h - 48, w - 2, h - 48])
			_line([x, h - 48 - w * 0.5 + 2, x, h - 48 + w * 0.5 - 2])
		"×":
			_slant(l, h - 74, r, h - 22)
			_slant(r, h - 74, l, h - 22)
		"/":
			_slant(r, 0, l, h)
		"%":
			_slant(r - 12, 0, l + 12, h)
			_ring(l * 0.8, top, l * 0.8 + 17, top + 25, 5, _t * 0.62)
			_ring(w - l * 0.8 - 17, low - 25, w - l * 0.8, low, 5, _t * 0.62)
		"&":
			_line([w - 2, h, l + 8, m - 6, l + 8, top + c - 2, l + c + 6, top, r - c - 8, top, r - 8, top + c - 2, r - 8, m - 12, l + c, m + 8, l, m + 8 + c, l, low - c, l + c, low, r - c - 4, low, r + 2, low - 22])
		"(":
			_line([w, top, l + c, top, l, top + c, l, low - c, l + c, low, w, low])
		")":
			_line([0, top, r - c, top, r, top + c, r, low - c, r - c, low, 0, low])
		"<":
			_slant(r, h - 84, l, h - 46)
			_slant(l, h - 50, r, h - 12)
		">":
			_slant(l, h - 84, r, h - 46)
			_slant(r, h - 50, l, h - 12)


## Kapalı halka: iki yarım, üst üste binerek birleşir.
func _ring(l: float, t: float, r: float, b: float, c: float, weight := 0.0) -> void:
	var x := (l + r) * 0.5
	_line([x + 1, t, l + c, t, l, t + c, l, b - c, l + c, b, x + 1, b], weight)
	_line([x - 1, t, r - c, t, r, t + c, r, b - c, r - c, b, x - 1, b], weight)


func _dot(x: float, y: float) -> void:
	var a := _t * 0.5
	var b := _t * 0.28
	_shape([x - b, y - a, x + b, y - a, x + a, y - b, x + a, y + b, x + b, y + a, x - b, y + a, x - a, y + b, x - a, y - b])


func _dots(x: float) -> void:
	var gap := minf(_COUNTER * 0.5, _t * 0.5 + 7.0)
	_dot(x - gap, -_t * 0.5 - 8)
	_dot(x + gap, -_t * 0.5 - 8)


func _roof(x: float) -> void:
	_line([x - 17, -14, x - 4, -28, x + 4, -28, x + 17, -14], _t * 0.62)


## Çengel, harften sarkan tek ayak gibi durur.
func _cedilla(x: float) -> void:
	_line([x, _h - 2, x, _h + 13, x - 15, _h + 13], _t * 0.6)


## Uçları yatay kesilen eğik çizgi.
func _slant(x0: float, y0: float, x1: float, y1: float) -> void:
	var a := _t * 0.54
	_shape([x0 - a, y0, x0 + a, y0, x1 + a, y1, x1 - a, y1])


func _shape(flat: Array) -> void:
	var points := _pairs(flat)
	Ink.fan(points, fill)
	if _grow > 0.0:
		Ink.fan(Ink.grown(points, _grow), edge)


func _line(flat: Array, weight := 0.0) -> void:
	var points := _pairs(flat)
	var half := (weight if weight > 0.0 else _t) * 0.5
	_strip(points, half, 0.0, fill)
	if _grow > 0.0:
		_strip(points, half + _grow, _grow, edge)


static func _pairs(flat: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		points.append(Vector2(flat[i], flat[i + 1]))
	return points


static func _strip(points: PackedVector2Array, half: float, extend: float, out: PackedVector2Array) -> void:
	var last := points.size() - 1
	var before_a := Vector2.ZERO
	var before_b := Vector2.ZERO
	for i in last + 1:
		var into := (points[i] - points[maxi(i - 1, 0)]).normalized()
		var from := (points[mini(i + 1, last)] - points[i]).normalized()
		if i == 0:
			into = from
		elif i == last:
			from = into
		var normal := (into + from).normalized().orthogonal()
		var reach := half / maxf(normal.dot(into.orthogonal()), 0.45)
		var at := points[i]
		if i == 0:
			at -= from * extend
		elif i == last:
			at += into * extend
		var a := at + normal * reach
		var b := at - normal * reach
		if i > 0:
			out.append_array([before_a, before_b, a, a, before_b, b])
		before_a = a
		before_b = b
