class_name RoomLineMesh
extends RefCounted
## Gerili ip ve ona dizilenler. x ip boyunca, y yukarı; başlangıç ipin duvardaki ucudur.
## Köşelerin saydamlığı ipten ne kadar aşağıda olduklarını taşır (`line.gdshader`).

const PIECE := 0.5            # m, ipin bir parçası
const SAG := 0.022            # boyunun katı
const MOST_SAG := 0.24        # m
const FROM_END := 0.55        # m, ipin ucuyla ilk parça arası
const LINEN := Color("ece4d6")
const PEG := Color("b98f5e")
const SEED := 5

static func build(kind: RoomSets.Line, cords: Array, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var colors: Array[Color] = [WallPegsMesh.soft(theme.cloth), theme.thread, WallPegsMesh.soft(theme.petals[-1]), LINEN]
	var turn := 0
	for cord: RoomLines.Cord in cords:
		var way := (cord.to - cord.from).normalized()
		var long := cord.from.distance_to(cord.to)
		var frame := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), cord.from)
		pen.hung_at = cord.from.y
		pen.place = frame
		_rope(pen, long)
		var x := FROM_END
		while true:
			var wide := _width(kind, turn)
			if x + wide > long - FROM_END:
				break
			var at := x + wide / 2.0
			pen.place = frame * Transform3D(Basis(Vector3.BACK, random.randf_range(-0.05, 0.05)), Vector3(at, height(at, long), 0))
			_draw(pen, kind, turn, colors)
			x += wide + _gap(kind) * random.randf_range(0.8, 1.3)
			turn += 1
	return pen.commit()

## İpin `x` metresindeki sarkması.
static func height(x: float, long: float) -> float:
	var t := x / long
	return -minf(long * SAG, MOST_SAG) * 4.0 * t * (1.0 - t)

static func _rope(pen: LowPoly, long: float) -> void:
	var parts := ceili(long / PIECE)
	for i in parts:
		var a := Vector2(long * i / parts, height(long * i / parts, long))
		var b := Vector2(long * (i + 1) / parts, height(long * (i + 1) / parts, long))
		pen.bar(a, b, 0.016, -0.008, 0.008, LowPoly.ROPE)
	for x: float in [0.0, long]:
		pen.board(LowPoly.disc(Vector2(x, 0), 0.045, 8), -0.045, 0.045, LowPoly.IRON)

static func _width(kind: RoomSets.Line, turn: int) -> float:
	match kind:
		RoomSets.Line.GARMENTS: return [0.80, 0.40, 0.46, 0.68, 0.60][turn % 5]
		RoomSets.Line.TOWELS: return 0.46
		RoomSets.Line.PENNANTS: return 0.30
		RoomSets.Line.SWEETS: return 0.24
		RoomSets.Line.NOTES: return [0.18, 0.36, 0.20][turn % 3]
	return 0.10

static func _gap(kind: RoomSets.Line) -> float:
	match kind:
		RoomSets.Line.GARMENTS: return 0.16
		RoomSets.Line.TOWELS: return 0.22
		RoomSets.Line.PENNANTS: return 0.05
		RoomSets.Line.SWEETS: return 0.22
	return 0.30

static func _draw(pen: LowPoly, kind: RoomSets.Line, turn: int, colors: Array[Color]) -> void:
	match kind:
		RoomSets.Line.GARMENTS:
			match turn % 5:
				0: _shirt(pen, colors[turn / 5 % 3])
				1: _long_johns(pen)
				2: _socks(pen, colors[(turn / 5 + 1) % 3])
				3: _drawers(pen, colors[(turn / 5 + 2) % 3])
				4: _sheet(pen, Vector2(0.60, 0.56), LINEN, colors[0])
		RoomSets.Line.TOWELS: _sheet(pen, Vector2(0.44, 0.40 + 0.12 * (turn % 3)), LINEN if turn % 2 else colors[0].lightened(0.25), colors[0] if turn % 2 else LINEN)
		RoomSets.Line.PENNANTS: _pennant(pen, colors[turn % 4], colors[(turn + 1) % 4])
		RoomSets.Line.SWEETS: _sweet(pen, turn)
		RoomSets.Line.NOTES: _note(pen, turn % 3, LINEN if turn % 2 else colors[1])
		RoomSets.Line.BULBS: _bulb(pen)

static func _pegs(pen: LowPoly, half: float) -> void:
	for x: float in [-half, half]:
		pen.box(Rect2(x - 0.011, -0.045, 0.022, 0.085), -0.020, 0.020, PEG)

## Kumaşın iki yüzünde de görünen desen.
static func _stripe(pen: LowPoly, rect: Rect2, color: Color) -> void:
	pen.box(rect, -0.010, 0.010, color)

static func _shirt(pen: LowPoly, color: Color) -> void:
	pen.board(PackedVector2Array([Vector2(-0.09, -0.02), Vector2(0.0, -0.07), Vector2(0.09, -0.02), Vector2(0.21, -0.045), Vector2(0.39, -0.34), Vector2(0.30, -0.40), Vector2(0.205, -0.25), Vector2(0.215, -0.64), Vector2(-0.215, -0.64), Vector2(-0.205, -0.25), Vector2(-0.30, -0.40), Vector2(-0.39, -0.34), Vector2(-0.21, -0.045)]), -0.008, 0.008, LINEN)
	for i in 4:
		_stripe(pen, Rect2(-0.205, -0.60 + i * 0.115, 0.41, 0.050), color)
	for side: float in [-1.0, 1.0]:
		pen.bar(Vector2(side * 0.285, -0.325), Vector2(side * 0.365, -0.285), 0.045, -0.010, 0.010, color)
	_pegs(pen, 0.15)

## Paçalı uzun don.
static func _long_johns(pen: LowPoly) -> void:
	var red := Color("c4685a")
	pen.board(PackedVector2Array([Vector2(-0.16, 0.0), Vector2(0.16, 0.0), Vector2(0.19, -0.30), Vector2(0.15, -0.70), Vector2(0.035, -0.70), Vector2(0.0, -0.31), Vector2(-0.035, -0.70), Vector2(-0.15, -0.70), Vector2(-0.19, -0.30)]), -0.008, 0.008, red)
	_stripe(pen, Rect2(-0.165, -0.045, 0.33, 0.045), LINEN)
	for side: float in [-1.0, 1.0]:
		_stripe(pen, Rect2(side * 0.093 - 0.060, -0.70, 0.120, 0.045), LINEN)
	# Dizinde yama.
	_stripe(pen, Rect2(0.055, -0.50, 0.095, 0.095), Color("e0b46a"))
	_pegs(pen, 0.12)

static func _socks(pen: LowPoly, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * 0.12
		var foot := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.050, 0.0), Vector2(0.050, 0.0), Vector2(0.050, -0.25), Vector2(0.130, -0.30), Vector2(0.135, -0.36), Vector2(0.02, -0.375), Vector2(-0.050, -0.31)]:
			foot.append(p + Vector2(x, 0))
		pen.board(foot, -0.008, 0.008, LINEN if side < 0.0 else color)
		for i in 3:
			_stripe(pen, Rect2(x - 0.050, -0.055 - i * 0.075, 0.100, 0.032), color if side < 0.0 else LINEN)
		pen.box(Rect2(x - 0.011, -0.045, 0.022, 0.085), -0.020, 0.020, PEG)

## Ev sahibinin puantiyeli kocaman donu.
static func _drawers(pen: LowPoly, color: Color) -> void:
	pen.board(PackedVector2Array([Vector2(-0.27, 0.0), Vector2(0.27, 0.0), Vector2(0.33, -0.42), Vector2(0.06, -0.42), Vector2(0.0, -0.27), Vector2(-0.06, -0.42), Vector2(-0.33, -0.42)]), -0.008, 0.008, LINEN)
	_stripe(pen, Rect2(-0.275, -0.05, 0.55, 0.05), color)
	for at: Vector2 in [Vector2(-0.18, -0.13), Vector2(0.0, -0.15), Vector2(0.18, -0.13), Vector2(-0.22, -0.28), Vector2(-0.10, -0.25), Vector2(0.10, -0.25), Vector2(0.22, -0.28), Vector2(-0.17, -0.375), Vector2(0.17, -0.375)]:
		pen.board(LowPoly.disc(at, 0.032, 8), -0.010, 0.010, color)
	_pegs(pen, 0.22)

static func _sheet(pen: LowPoly, size: Vector2, cloth: Color, band: Color) -> void:
	pen.box(Rect2(-size.x / 2.0, -size.y, size.x, size.y + 0.012), -0.009, 0.009, cloth)
	for y: float in [0.055, 0.125]:
		_stripe(pen, Rect2(-size.x / 2.0, y - size.y, size.x, 0.034), band)
	_pegs(pen, size.x / 2.0 - 0.06)

static func _pennant(pen: LowPoly, color: Color, spot: Color) -> void:
	pen.board(PackedVector2Array([Vector2(-0.15, 0.008), Vector2(0.15, 0.008), Vector2(0.0, -0.36)]), -0.005, 0.005, color)
	pen.board(LowPoly.disc(Vector2(0.0, -0.105), 0.045, 9), -0.007, 0.007, spot)

## Sırayla: sarılı şeker, baston şeker, lolipop.
static func _sweet(pen: LowPoly, turn: int) -> void:
	var candy: Array[Color] = [Color("e07a96"), Color("6db7a4"), Color("e9b95c"), Color("a488cf")]
	var color := candy[turn % 4]
	if turn % 3 == 1:
		# Baston şeker ipe kendi kancasıyla takılır.
		var path := PackedVector2Array([Vector2(-0.105, -0.075)])
		for i in 7:
			path.append(Vector2(-0.052, -0.045) + Vector2.from_angle(PI - PI * i / 6.0) * 0.052)
		for i in 6:
			path.append(Vector2(0.0, -0.045 - 0.062 * (i + 1)))
		for i in path.size() - 1:
			pen.bar(path[i], path[i + 1].lerp(path[i], -0.08), 0.040, -0.020, 0.020, Color("d95a5f") if i % 2 else LINEN)
		return
	pen.bar(Vector2(0, 0), Vector2(0, -0.16), 0.008, -0.004, 0.004, LowPoly.ROPE)
	if turn % 3 == 0:
		pen.board(LowPoly.disc(Vector2(0, -0.235), 0.080, 11), -0.045, 0.045, color)
		pen.board(LowPoly.disc(Vector2(0, -0.235), 0.045, 9), -0.052, 0.052, color.lightened(0.45))
		for side: float in [-1.0, 1.0]:
			pen.board(PackedVector2Array([Vector2(side * 0.070, -0.235), Vector2(side * 0.165, -0.180), Vector2(side * 0.140, -0.235), Vector2(side * 0.165, -0.290)]), -0.010, 0.010, color.lightened(0.3))
	else:
		pen.bar(Vector2(0, -0.30), Vector2(0, -0.50), 0.018, -0.009, 0.009, LINEN)
		pen.board(LowPoly.disc(Vector2(0, -0.235), 0.100, 14), -0.016, 0.016, color)
		for i in 9:
			var a := i * 0.85
			pen.bar(Vector2(0, -0.235) + Vector2.from_angle(a) * (0.012 + i * 0.009), Vector2(0, -0.235) + Vector2.from_angle(a + 0.85) * (0.021 + i * 0.009), 0.020, -0.019, 0.019, LINEN)

## Tahtadan kesilmiş notalar.
static func _note(pen: LowPoly, kind: int, color: Color) -> void:
	var drop := 0.10 + 0.07 * kind
	if kind == 1:
		for side: float in [-1.0, 1.0]:
			pen.bar(Vector2(side * 0.10, 0.0), Vector2(side * 0.10, -drop), 0.008, -0.004, 0.004, LowPoly.ROPE)
			pen.bar(Vector2(side * 0.10, -drop), Vector2(side * 0.10, -drop - 0.27), 0.024, -0.012, 0.012, color)
			_head(pen, Vector2(side * 0.10 - 0.046, -drop - 0.275), color)
		pen.bar(Vector2(-0.112, -drop - 0.02), Vector2(0.112, -drop - 0.02), 0.052, -0.013, 0.013, color)
		return
	pen.bar(Vector2(0.03, 0.0), Vector2(0.03, -drop), 0.008, -0.004, 0.004, LowPoly.ROPE)
	pen.bar(Vector2(0.03, -drop), Vector2(0.03, -drop - 0.27), 0.024, -0.012, 0.012, color)
	_head(pen, Vector2(-0.016, -drop - 0.275), color)
	if kind == 2:
		pen.board(PackedVector2Array([Vector2(0.03, -drop), Vector2(0.115, -drop - 0.085), Vector2(0.100, -drop - 0.165), Vector2(0.030, -drop - 0.075)]), -0.010, 0.010, color)

static func _head(pen: LowPoly, at: Vector2, color: Color) -> void:
	var oval := PackedVector2Array()
	for p in LowPoly.disc(Vector2.ZERO, 0.060, 11):
		oval.append((p * Vector2(1.0, 0.72)).rotated(0.35) + at)
	pen.board(oval, -0.018, 0.018, color)

static func _bulb(pen: LowPoly) -> void:
	pen.place = pen.place.translated_local(Vector3(0, 0.004, 0))
	pen.lathe(PackedVector2Array([Vector2(0.022, 0.0), Vector2(0.026, -0.045)]), 7, LowPoly.IRON)
	pen.lathe(PackedVector2Array([Vector2(0.024, -0.042), Vector2(0.050, -0.090), Vector2(0.046, -0.125), Vector2(0.0, -0.150)]), 8, Color(1.0, 0.90, 0.64))
