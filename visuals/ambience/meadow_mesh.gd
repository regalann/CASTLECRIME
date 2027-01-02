class_name MeadowMesh
extends RefCounted
## Avluda biten şeylerin köşeli mesh'leri ve patika. Köşe rengi boya değil bilgidir (`meadow.gdshader`):
## R hangi parça olduğu (aşağıda), G açıklık koyuluk, B yerden yükseklik payı (rüzgârda o kadar sallanır).

const LEAF := 0.0
const CHAR := 0.2     # kömürleşmiş taş
const STALK := 0.4    # mantarın sapı
const HEART := 0.6    # çiçeğin göbeği
const PETAL := 1.0    # çiçeğin kendi rengi

static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool

static func _triangle(tool: SurfaceTool, points: Array[Vector3], part: float, shades: Array[float], tall: float) -> void:
	tool.set_normal((points[2] - points[0]).cross(points[1] - points[0]).normalized())
	for i in 3:
		tool.set_color(Color(part, shades[i], clampf(points[i].y / tall, 0.0, 1.0)))
		tool.add_vertex(points[i])

static func _around(radius: float, y: float, turn: float) -> Vector3:
	return Vector3(cos(turn) * radius, y, sin(turn) * radius)

## Yedi bıçaklı ot öbeği.
static func tuft() -> ArrayMesh:
	var tool := _begin()
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in 7:
		var turn := TAU * i / 7.0 + random.randf_range(-0.3, 0.3)
		var root := _around(random.randf_range(0.02, 0.10), 0.0, turn)
		var side := _around(random.randf_range(0.030, 0.045), 0.0, turn + PI / 2.0)
		var tip := root + _around(random.randf_range(0.05, 0.16), random.randf_range(0.18, 0.38), turn)
		_triangle(tool, [root - side, tip, root + side], LEAF, [0.42, 0.95, 0.42], 0.38)
	return tool.commit()

## Kısa çimin bir tutamı: üç bıçak. Dipleri yerin tonundadır ki çimden ayrı durmasın.
static func blades() -> ArrayMesh:
	var tool := _begin()
	for i in 3:
		var turn := TAU * i / 3.0 + 0.4
		var root := _around(0.040, 0.0, turn)
		var side := _around(0.021, 0.0, turn + PI / 2.0)
		var tip := root + _around(0.045 + 0.015 * i, 0.130 - 0.022 * i, turn + 0.3)
		_triangle(tool, [root - side, tip, root + side], LEAF, [0.62, 1.30, 0.62], 0.13)
	return tool.commit()

## Yola saçılan yassı taş; yarıçapı 1 m, boyu yerinde verilir.
static func stone() -> ArrayMesh:
	var tool := _begin()
	for i in 6:
		var here := TAU * i / 6.0
		var next := TAU * (i + 1) / 6.0
		var wide := 0.85 + 0.15 * (i % 2)
		var then := 0.85 + 0.15 * ((i + 1) % 2)
		var foot: Array[Vector3] = [_around(wide, -0.2, here), _around(then, -0.2, next)]
		var edge: Array[Vector3] = [_around(wide * 0.72, 0.42, here), _around(then * 0.72, 0.42, next)]
		_triangle(tool, [foot[0], edge[0], edge[1]], PETAL, [0.66, 0.92, 0.92], INF)
		_triangle(tool, [foot[0], edge[1], foot[1]], PETAL, [0.66, 0.92, 0.66], INF)
		_triangle(tool, [Vector3(0.0, 0.50, 0.0), edge[1], edge[0]], PETAL, [1.05, 0.98, 0.98], INF)
	return tool.commit()

static func _stem(tool: SurfaceTool, height: float, width: float, tall: float) -> void:
	for turn: float in [0.0, PI / 2.0]:
		var side := _around(width / 2.0, 0.0, turn)
		var top := Vector3.UP * height
		_triangle(tool, [-side, top - side * 0.6, top + side * 0.6], LEAF, [0.45, 0.70, 0.70], tall)
		_triangle(tool, [-side, top + side * 0.6, side], LEAF, [0.45, 0.70, 0.45], tall)

## Tarhın bodur çiçeği: altı yaprak, ortasında göbeği, dibinde iki yaprak.
static func posy() -> ArrayMesh:
	var tool := _begin()
	const TALL := 0.20   # alçaktır, rüzgârda az oynar
	for i in 6:
		var turn := TAU * i / 6.0
		_triangle(tool, [Vector3(0.0, 0.040, 0.0), _around(0.066, 0.058, turn - 0.44), _around(0.066, 0.058, turn + 0.44)], PETAL, [0.62, 1.0, 1.0], TALL)
	for i in 3:
		_triangle(tool, [_around(0.017, 0.052, TAU * i / 3.0), _around(0.017, 0.052, TAU * (i + 1) / 3.0), Vector3(0.0, 0.056, 0.0)], HEART, [0.9, 0.9, 1.0], TALL)
	return tool.commit()

static func bloom(kind: CastleTheme.Bloom) -> ArrayMesh:
	match kind:
		CastleTheme.Bloom.TULIP: return _tulip()
		CastleTheme.Bloom.MUSHROOM: return _mushroom()
		CastleTheme.Bloom.CRYSTAL: return _crystal()
		CastleTheme.Bloom.COAL: return _coal()
	return _daisy()

static func _daisy() -> ArrayMesh:
	var tool := _begin()
	const TALL := 0.36
	_stem(tool, 0.30, 0.035, TALL)
	var head := Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, 0.30, 0.0))
	for i in 6:
		var turn := TAU * i / 6.0
		var a := head * _around(0.045, 0.0, turn - 0.35)
		var b := head * _around(0.045, 0.0, turn + 0.35)
		var c := head * _around(0.135, 0.025, turn - 0.30)
		var d := head * _around(0.135, 0.025, turn + 0.30)
		_triangle(tool, [a, c, d], PETAL, [0.75, 1.0, 1.0], TALL)
		_triangle(tool, [a, d, b], PETAL, [0.75, 1.0, 0.75], TALL)
		_triangle(tool, [head * Vector3(0, 0.045, 0), head * _around(0.055, 0.012, turn), head * _around(0.055, 0.012, turn + TAU / 6.0)], HEART, [1.0, 0.8, 0.8], TALL)
	for side: float in [-1.0, 1.0]:
		_triangle(tool, [Vector3(0, 0.05, 0), Vector3(side * 0.07, 0.14, 0.03), Vector3(side * 0.13, 0.11, 0.0)], LEAF, [0.5, 0.8, 0.9], TALL)
	return tool.commit()

static func _tulip() -> ArrayMesh:
	var tool := _begin()
	const TALL := 0.46
	_stem(tool, 0.32, 0.04, TALL)
	for i in 5:
		var turn := TAU * i / 5.0
		var next := TAU * (i + 1) / 5.0
		var low := Vector3(0, 0.30, 0)
		var a := _around(0.072, 0.36, turn)
		var b := _around(0.072, 0.36, next)
		_triangle(tool, [low, a, b], PETAL, [0.6, 0.8, 0.8], TALL)
		_triangle(tool, [a, _around(0.082, 0.46, (turn + next) / 2.0), b], PETAL, [0.8, 1.1, 0.8], TALL)
	for side: float in [-1.0, 1.0]:
		_triangle(tool, [Vector3(side * 0.01, 0.0, 0.02), Vector3(side * 0.10, 0.24, 0.02), Vector3(side * 0.05, 0.05, -0.03)], LEAF, [0.45, 0.9, 0.6], TALL)
	return tool.commit()

static func _mushroom() -> ArrayMesh:
	var tool := _begin()
	# Mantar rüzgârda sallanmaz: yüksekliği yokmuş gibi yazılır.
	const STILL := 1000.0
	for i in 6:
		var turn := TAU * i / 6.0
		var next := TAU * (i + 1) / 6.0
		var a := _around(0.045, 0.0, turn)
		var b := _around(0.045, 0.0, next)
		var up := Vector3.UP * 0.16
		_triangle(tool, [a, a * 0.7 + up, b * 0.7 + up], STALK, [0.7, 1.0, 1.0], STILL)
		_triangle(tool, [a, b * 0.7 + up, b], STALK, [0.7, 1.0, 0.7], STILL)
		var c := _around(0.150, 0.150, turn)
		var d := _around(0.150, 0.150, next)
		var e := _around(0.095, 0.225, turn)
		var f := _around(0.095, 0.225, next)
		_triangle(tool, [c, e, f], PETAL, [0.72, 0.95, 0.95], STILL)
		_triangle(tool, [c, f, d], PETAL, [0.72, 0.95, 0.72], STILL)
		_triangle(tool, [e, Vector3(0, 0.255, 0), f], PETAL, [0.95, 1.1, 0.95], STILL)
		_triangle(tool, [c, d, Vector3(0, 0.145, 0)], STALK, [0.5, 0.5, 0.35], STILL)
	return tool.commit()

## Yerden çıkan üç buz kristali.
static func _crystal() -> ArrayMesh:
	var tool := _begin()
	for one: Array in [[Vector3(0, 0, 0), 0.42, 0.075, Vector3(0.05, 0, 0.02)], [Vector3(0.10, 0, 0.05), 0.26, 0.055, Vector3(0.13, 0, 0.04)], [Vector3(-0.08, 0, 0.06), 0.20, 0.05, Vector3(-0.10, 0, 0.05)]]:
		var root: Vector3 = one[0]
		var height: float = one[1]
		var radius: float = one[2]
		var lean: Vector3 = one[3]
		for i in 5:
			var turn := TAU * i / 5.0
			var next := TAU * (i + 1) / 5.0
			var waist := root + lean * 0.6 + Vector3.UP * height * 0.62
			var a := root + _around(radius * 0.7, 0.0, turn)
			var b := root + _around(radius * 0.7, 0.0, next)
			var c := waist + _around(radius, 0.0, turn)
			var d := waist + _around(radius, 0.0, next)
			var shade := 0.75 + 0.3 * (i % 2)
			_triangle(tool, [a, c, d], PETAL, [shade * 0.6, shade, shade], 1000.0)
			_triangle(tool, [a, d, b], PETAL, [shade * 0.6, shade, shade * 0.6], 1000.0)
			_triangle(tool, [c, root + lean + Vector3.UP * height, d], PETAL, [shade, shade * 1.15, shade], 1000.0)
	return tool.commit()

## Çatlağından kor görünen kömürleşmiş taş.
static func _coal() -> ArrayMesh:
	var tool := _begin()
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for i in 6:
		low.append(_around(random.randf_range(0.13, 0.19), 0.0, TAU * i / 6.0))
		high.append(_around(random.randf_range(0.07, 0.11), random.randf_range(0.09, 0.15), TAU * i / 6.0))
	for i in 6:
		var k := (i + 1) % 6
		var part := PETAL if i % 3 == 0 else CHAR
		_triangle(tool, [low[i], high[i], high[k]], part, [1.0, 0.9, 0.9], 1000.0)
		_triangle(tool, [low[i], high[k], low[k]], CHAR, [0.8, 1.0, 0.8], 1000.0)
		_triangle(tool, [high[i], Vector3(0, 0.13, 0), high[k]], PETAL if i % 3 == 1 else CHAR, [1.0, 1.1, 1.0], 1000.0)
	return tool.commit()

## Dibi duvarda, +Z'ye doğru alçalan 2,8 m'lik kar yığını. Uçları alçalır ama bitmez: yan yana gelince birleşirler.
static func drift() -> ArrayMesh:
	var tool := _begin()
	const PIECES := 7
	const ROWS: Array[Vector2] = [Vector2(-0.05, 0.36), Vector2(0.26, 0.31), Vector2(0.52, 0.17), Vector2(0.72, -0.03)]   # derinlik, yükseklik
	var at := func(i: int, row: int) -> Vector3:
		var t := float(i) / PIECES
		var swell := 0.30 + 0.70 * sin(PI * t) * (0.88 + 0.12 * sin(i * 2.4))
		return Vector3((t - 0.5) * 2.8, ROWS[row].y * swell, ROWS[row].x * swell)
	for row in ROWS.size() - 1:
		for i in PIECES:
			_triangle(tool, [at.call(i, row), at.call(i + 1, row), at.call(i + 1, row + 1)], PETAL, [1.0, 1.0, 0.97], 1000.0)
			_triangle(tool, [at.call(i, row), at.call(i + 1, row + 1), at.call(i, row + 1)], PETAL, [1.0, 0.97, 0.97], 1000.0)
		for end: int in [0, PIECES]:
			_triangle(tool, [at.call(end, row), at.call(end, row + 1), at.call(end, 0) * Vector3(1, 0, 1)], PETAL, [0.9, 0.9, 0.85], 1000.0)
	return tool.commit()

## Karlı kırın ortasındaki yumuşak kar öbeği; yarıçapı 1 m kadardır. Eteği yerin tonundadır ki kenarı kesik durmasın.
static func heap() -> ArrayMesh:
	var tool := _begin()
	const SIDES := 14
	const RINGS: Array[Vector3] = [Vector3(1.0, -0.04, 0.70), Vector3(0.72, 0.07, 0.80), Vector3(0.36, 0.14, 0.93)]   # yarıçap, yükseklik, açıklık
	var at := func(k: int, ring: int) -> Vector3:
		var turn := TAU * k / SIDES
		return _around(RINGS[ring].x * (1.0 + 0.14 * sin(turn * 2.0 + 0.6) + 0.07 * sin(turn * 3.0)), RINGS[ring].y, turn)
	for k in SIDES:
		var next := (k + 1) % SIDES
		for ring in RINGS.size() - 1:
			var low := RINGS[ring].z
			var high := RINGS[ring + 1].z
			_triangle(tool, [at.call(k, ring), at.call(k, ring + 1), at.call(next, ring + 1)], PETAL, [low, high, high], 1000.0)
			_triangle(tool, [at.call(k, ring), at.call(next, ring + 1), at.call(next, ring)], PETAL, [low, high, low], 1000.0)
		_triangle(tool, [at.call(k, RINGS.size() - 1), Vector3(0.0, 0.17, 0.0), at.call(next, RINGS.size() - 1)], PETAL, [RINGS[-1].z, 1.0, RINGS[-1].z], 1000.0)
	return tool.commit()

## Kır yolunun şeridi; boyası `country.gdshader`. Yolun noktalarında y enidir. UV metredir: x ortadan yana, y yol boyunca.
## Yer düz değilse `ground` o yerin (x, z) yüksekliğini verir.
static func road(points: PackedVector3Array, ground := Callable()) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var gone := 0.0
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := Vector3(-ahead.z, 0.0, ahead.x).normalized() * points[i].y / 2.0
		var middle := Vector3(points[i].x, 0.0, points[i].z)
		if i > 0:
			gone += middle.distance_to(Vector3(points[i - 1].x, 0.0, points[i - 1].z))
		for half: float in [1.0, -1.0]:
			var at := middle + side * half
			tool.set_normal(Vector3.UP)
			if ground.is_valid():
				at.y = ground.call(Vector2(at.x, at.z))
				tool.set_normal(Vector3(at.y - float(ground.call(Vector2(at.x + 1.0, at.z))), 1.0, at.y - float(ground.call(Vector2(at.x, at.z + 1.0)))).normalized())
			tool.set_uv(Vector2(half * points[i].y / 2.0, gone))
			tool.add_vertex(at)
	return tool.commit()

static func road_paint(theme: CastleTheme, wide: float) -> ShaderMaterial:
	var paint := CastleSurroundings.soil(theme)
	paint.set_shader_parameter(&"soil", YardMeadow.soil(theme))
	paint.set_shader_parameter(&"gravel", theme.stone)
	paint.set_shader_parameter(&"half_width", wide / 2.0)
	return paint
