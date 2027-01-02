class_name FlowerFigures
extends RefCounted
## Avludaki tarha çiçeklerle yazılan resimler: uyuyan kedi, kaz, gülen saat, aydaki yarasa, tiyatro maskesi, ahtapot, kar
## tanesi, ayıcık, kurbağa, alev. Her resim birbirinin üstüne boyanan düz şekillerdir (m; x sağa, y yukarı, ortası sıfır);
## çiçek, altına düşen en üstteki şeklin rengini alır.

const ORANGE := Color("ff8a2a")
const WHITE := Color("fdf6e8")
const PINK := Color("ff9db4")
const RED := Color("e2323c")
const DARK := Color("3a1c2c")
const YELLOW := Color("ffcf3a")
const BLUE := Color("4f8ff0")
const PURPLE := Color("8a4fd8")
const GREEN := Color("5fd04a")
const TAN := Color("d08a4a")
const GREY := Color("b8c0cc")

## Çiçeğin dikildiği boş yer: resmin arkası.
const GROUNDS: Dictionary[StringName, Color] = {
	&"cat": Color("5a6fd0"), &"goose": Color("3f8f3c"), &"gears": Color("2f8a86"), &"bat": Color("2c2a66"), &"lyre": Color("9c1f48"),
	&"helm": Color("2f8fa8"), &"frost": Color("3f74c8"), &"abacus": Color("ffc23a"), &"flasks": Color("f0e0b8"), &"flames": Color("3c2036"),
}
## Kenarı dolanan iki sıranın renkleri.
const RIMS: Dictionary[StringName, Array] = {
	&"cat": [WHITE, PINK], &"goose": [YELLOW, RED], &"gears": [ORANGE, WHITE], &"bat": [WHITE, PURPLE], &"lyre": [YELLOW, WHITE],
	&"helm": [WHITE, BLUE], &"frost": [WHITE, Color("8fd8f0")], &"abacus": [RED, BLUE], &"flasks": [PINK, PURPLE], &"flames": [YELLOW, RED],
}

var _colors: Array[Color] = []
var _shapes: Array[PackedVector2Array] = []

static func has(name: StringName) -> bool:
	return GROUNDS.has(name)

## `at` noktasındaki çiçeğin rengi; resmin dışında `GROUNDS`.
func color_at(at: Vector2, otherwise: Color) -> Color:
	for i in range(_shapes.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(at, _shapes[i]):
			return _colors[i]
	return otherwise

func _init(name: StringName) -> void:
	match name:
		&"cat": _cat()
		&"goose": _goose()
		&"gears": _clock()
		&"bat": _bat()
		&"lyre": _mask()
		&"helm": _octopus()
		&"frost": _snowflake()
		&"abacus": _teddy()
		&"flasks": _frog()
		&"flames": _fire()

func _add(color: Color, shape: PackedVector2Array) -> void:
	_colors.append(color)
	_shapes.append(shape)

func _round(color: Color, x: float, y: float, wide: float, tall := 0.0) -> void:
	var shape := PackedVector2Array()
	for k in 24:
		shape.append(Vector2(x + cos(TAU * k / 24.0) * wide, y + sin(TAU * k / 24.0) * (tall if tall > 0.0 else wide)))
	_add(color, shape)

## Aynı şekil sağda ve solda.
func _pair(color: Color, points: Array[Vector2]) -> void:
	_add(color, PackedVector2Array(points))
	_add(color, PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y))))

func _rounds(color: Color, x: float, y: float, wide: float, tall := 0.0) -> void:
	_round(color, x, y, wide, tall)
	_round(color, -x, y, wide, tall)

func _line(color: Color, points: Array[Vector2], wide: float) -> void:
	for p in points:
		_round(color, p.x, p.y, wide / 2.0)
	for i in points.size() - 1:
		var side := (points[i + 1] - points[i]).orthogonal().normalized() * wide / 2.0
		_add(color, PackedVector2Array([points[i] + side, points[i + 1] + side, points[i + 1] - side, points[i] - side]))

func _lines(color: Color, points: Array[Vector2], wide: float) -> void:
	_line(color, points, wide)
	var other: Array[Vector2] = []
	other.assign(points.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y)))
	_line(color, other, wide)

static func _turned(at: Vector2, angle: float) -> Vector2:
	return at.rotated(angle)

func _cat() -> void:
	_pair(ORANGE, [Vector2(0.28, 0.95), Vector2(1.02, 0.55), Vector2(1.02, 1.55)])
	_round(ORANGE, 0.0, 0.0, 1.20, 1.06)
	_pair(PINK, [Vector2(0.52, 0.98), Vector2(0.86, 0.78), Vector2(0.86, 1.20)])
	_rounds(WHITE, 0.24, -0.46, 0.34, 0.28)
	_lines(DARK, [Vector2(0.28, 0.22), Vector2(0.50, 0.08), Vector2(0.74, 0.22)], 0.14)
	_lines(DARK, [Vector2(0.30, 1.0), Vector2(0.26, 0.66)], 0.12)
	_line(DARK, [Vector2(0.0, 1.05), Vector2(0.0, 0.62)], 0.12)
	_round(RED, 0.0, -0.18, 0.15, 0.12)

func _goose() -> void:
	_line(ORANGE, [Vector2(-0.25, -0.95), Vector2(-0.25, -1.35), Vector2(-0.02, -1.38)], 0.15)
	_line(ORANGE, [Vector2(0.25, -0.95), Vector2(0.25, -1.35), Vector2(0.48, -1.38)], 0.15)
	_add(ORANGE, [Vector2(0.98, 1.16), Vector2(1.58, 0.90), Vector2(1.00, 0.74)])
	_add(WHITE, [Vector2(-1.42, 0.18), Vector2(-0.75, 0.0), Vector2(-0.20, 0.12), Vector2(0.22, 0.22), Vector2(0.30, 0.80), Vector2(0.42, 1.14), Vector2(0.72, 1.28), Vector2(1.00, 1.18), Vector2(1.10, 0.92), Vector2(0.92, 0.64), Vector2(0.84, 0.10), Vector2(0.72, -0.52), Vector2(0.20, -0.96), Vector2(-0.60, -0.92), Vector2(-1.14, -0.48)])
	_add(BLUE, [Vector2(0.24, 0.46), Vector2(0.90, 0.38), Vector2(0.88, 0.14), Vector2(0.24, 0.20)])
	_add(GREY, [Vector2(-0.85, -0.18), Vector2(-0.20, -0.06), Vector2(0.28, -0.26), Vector2(0.0, -0.56), Vector2(-0.60, -0.52)])
	_round(DARK, 0.78, 0.98, 0.11)

func _clock() -> void:
	var teeth := PackedVector2Array()
	for k in 10:
		for tooth: Vector2 in [Vector2(-0.17, 1.14), Vector2(-0.12, 1.50), Vector2(0.12, 1.50), Vector2(0.17, 1.14)]:
			teeth.append(Vector2.UP.rotated(TAU * k / 10.0 + tooth.x) * tooth.y)
	_add(YELLOW, teeth)
	_round(ORANGE, 0.0, 0.0, 1.02)
	_round(WHITE, 0.0, 0.0, 0.88)
	for k in 12:
		var mark := Vector2.UP.rotated(TAU * k / 12.0) * 0.72
		_round(BLUE, mark.x, mark.y, 0.09)
	_line(DARK, [Vector2.ZERO, Vector2(-0.28, 0.36)], 0.16)
	_line(DARK, [Vector2.ZERO, Vector2(0.44, 0.34)], 0.14)
	_round(RED, 0.0, 0.0, 0.14)

func _bat() -> void:
	_round(YELLOW, 0.0, 0.0, 1.56)
	_pair(PURPLE, [Vector2(0.20, 0.05), Vector2(0.52, 0.42), Vector2(0.80, 0.62), Vector2(1.42, 0.50), Vector2(1.30, 0.08), Vector2(1.20, -0.34), Vector2(0.98, -0.02), Vector2(0.78, -0.42), Vector2(0.60, -0.06), Vector2(0.20, -0.40)])
	_round(PURPLE, 0.0, -0.05, 0.46, 0.56)
	_pair(PURPLE, [Vector2(0.04, 0.36), Vector2(0.44, 0.10), Vector2(0.40, 0.98)])
	_rounds(WHITE, 0.18, 0.08, 0.15)
	_rounds(DARK, 0.15, 0.06, 0.07)
	_line(DARK, [Vector2(-0.16, -0.26), Vector2(0.16, -0.26)], 0.11)

func _mask() -> void:
	var rays := PackedVector2Array()
	for k in 32:
		rays.append(Vector2.UP.rotated(TAU * k / 32.0) * (1.56 if k % 2 else 1.12))
	_add(YELLOW, rays)
	_add(WHITE, [Vector2(0, 1.02), Vector2(0.72, 0.95), Vector2(0.92, 0.50), Vector2(0.84, -0.20), Vector2(0.48, -0.86), Vector2(0, -1.14), Vector2(-0.48, -0.86), Vector2(-0.84, -0.20), Vector2(-0.92, 0.50), Vector2(-0.72, 0.95)])
	_rounds(PINK, 0.60, -0.06, 0.17)
	_lines(DARK, [Vector2(0.20, 0.34), Vector2(0.42, 0.50), Vector2(0.64, 0.34)], 0.14)
	_add(DARK, [Vector2(-0.58, -0.28), Vector2(-0.20, -0.42), Vector2(0.20, -0.42), Vector2(0.58, -0.28), Vector2(0.34, -0.72), Vector2(0, -0.86), Vector2(-0.34, -0.72)])

func _octopus() -> void:
	_lines(RED, [Vector2(0.25, -0.20), Vector2(0.62, -0.42), Vector2(1.05, -0.28), Vector2(1.40, -0.44), Vector2(1.48, -0.10)], 0.27)
	_lines(RED, [Vector2(0.20, -0.30), Vector2(0.55, -0.78), Vector2(0.98, -0.86), Vector2(1.16, -1.16)], 0.27)
	_lines(RED, [Vector2(0.08, -0.35), Vector2(0.20, -0.90), Vector2(0.50, -1.20), Vector2(0.42, -1.50)], 0.27)
	_round(RED, 0.0, 0.50, 0.86, 0.84)
	_round(RED, 0.0, 0.0, 0.62, 0.50)
	_round(ORANGE, -0.48, 0.98, 0.12)
	_round(ORANGE, 0.10, 1.14, 0.11)
	_round(ORANGE, 0.56, 0.90, 0.12)
	_rounds(WHITE, 0.32, 0.42, 0.25)
	_round(DARK, 0.30, 0.38, 0.12)
	_round(DARK, -0.28, 0.38, 0.12)
	_line(DARK, [Vector2(-0.20, 0.0), Vector2(0.0, -0.07), Vector2(0.20, 0.0)], 0.10)

func _snowflake() -> void:
	for k in 6:
		var turn := TAU * k / 6.0
		_line(WHITE, [Vector2.ZERO, Vector2(0.0, 1.55).rotated(turn)], 0.20)
		for side: float in [-1.0, 1.0]:
			_line(WHITE, [Vector2(0.0, 0.62).rotated(turn), Vector2(side * 0.32, 0.90).rotated(turn)], 0.17)
			_line(WHITE, [Vector2(0.0, 1.08).rotated(turn), Vector2(side * 0.27, 1.32).rotated(turn)], 0.17)
	_round(Color("8fd8f0"), 0.0, 0.0, 0.20)

func _teddy() -> void:
	_rounds(TAN, 0.90, 0.88, 0.48)
	_rounds(PINK, 0.90, 0.88, 0.25)
	_round(TAN, 0.0, -0.05, 1.16, 1.06)
	_round(WHITE, 0.0, -0.42, 0.52, 0.42)
	_round(DARK, -0.46, 0.22, 0.17)
	_round(DARK, 0.0, -0.24, 0.20, 0.13)
	_line(DARK, [Vector2(-0.20, -0.56), Vector2(0.0, -0.66), Vector2(0.20, -0.56)], 0.10)
	_round(RED, 0.46, 0.22, 0.25)
	_round(WHITE, 0.46, 0.22, 0.10)

func _frog() -> void:
	_rounds(GREEN, 0.70, 0.66, 0.46)
	_round(GREEN, 0.0, -0.18, 1.32, 0.92)
	_rounds(YELLOW, 0.70, 0.70, 0.31)
	_rounds(DARK, 0.70, 0.70, 0.20, 0.11)
	_rounds(PINK, 0.95, -0.10, 0.19, 0.14)
	_round(RED, 0.42, -0.76, 0.17, 0.21)
	_line(DARK, [Vector2(-0.86, -0.28), Vector2(-0.45, -0.52), Vector2(0.0, -0.60), Vector2(0.45, -0.52), Vector2(0.86, -0.28)], 0.13)

func _fire() -> void:
	var fire: Array[Vector2] = [Vector2(0, -1.35), Vector2(0.72, -1.18), Vector2(1.08, -0.62), Vector2(1.00, 0.02), Vector2(0.66, 0.60), Vector2(0.56, 0.16), Vector2(0.34, 0.66), Vector2(0.06, 1.60), Vector2(-0.30, 0.86), Vector2(-0.50, 0.28), Vector2(-0.74, 0.70), Vector2(-1.06, -0.05), Vector2(-1.06, -0.64), Vector2(-0.72, -1.18)]
	for layer: Array in [[RED, 1.0, 0.0], [ORANGE, 0.68, -0.42], [YELLOW, 0.38, -0.78]]:
		var size: float = layer[1]
		var low: float = layer[2]
		_add(layer[0] as Color, PackedVector2Array(fire.map(func(p: Vector2) -> Vector2: return p * size + Vector2(0.0, low))))
