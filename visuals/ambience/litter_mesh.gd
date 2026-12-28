class_name LitterMesh
extends RefCounted
## Yere dökülmüş küçük şeylerin mesh'leri: ince, köşeli, birkaç düzine üçgen. Yere yatar, +Y yukarı.

const IVORY := Color("e6dcc4")
const INK := Color("4a4258")

static func build(kind: CastleTheme.Litter) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		CastleTheme.Litter.FISH_BONE: _fish_bone(tool)
		CastleTheme.Litter.FEATHER: _feather(tool)
		CastleTheme.Litter.COG: _cog(tool)
		CastleTheme.Litter.PAGE: _page(tool)
		CastleTheme.Litter.STARFISH: _starfish(tool)
		CastleTheme.Litter.SHARD: _shards(tool)
		CastleTheme.Litter.BLOCK: _blocks(tool)
		CastleTheme.Litter.SPLAT: _splat(tool)
		CastleTheme.Litter.BONE: _bone(tool)
	return tool.commit()

static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	tool.set_color(color)
	tool.set_normal((c - a).cross(b - a).normalized())
	for point: Vector3 in [a, b, c]:
		tool.add_vertex(point)

## Kurabiye gibi: `outline` (x, z) biçiminde, `low` ile `high` arasında, kenarları biraz koyu.
static func _slab(tool: SurfaceTool, outline: PackedVector2Array, low: float, high: float, color: Color) -> void:
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var triangles := Geometry2D.triangulate_polygon(outline)
	for i in range(0, triangles.size(), 3):
		var corners: Array[Vector3] = []
		for k in 3:
			var p := outline[triangles[i + k]]
			corners.append(Vector3(p.x, high, p.y))
		if (corners[2] - corners[0]).cross(corners[1] - corners[0]).y < 0.0:
			corners.reverse()
		_triangle(tool, corners[0], corners[1], corners[2], color)
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		var side := color.darkened(0.25)
		var foot_p := Vector3(p.x, low, p.y)
		var foot_q := Vector3(q.x, low, q.y)
		_triangle(tool, foot_p, foot_q, Vector3(q.x, high, q.y), side)
		_triangle(tool, foot_p, Vector3(q.x, high, q.y), Vector3(p.x, high, p.y), side)

static func _strip(tool: SurfaceTool, from: Vector2, to: Vector2, width: float, low: float, high: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	_slab(tool, PackedVector2Array([from - side, to - side, to + side, from + side]), low, high, color)

## `lobes`: kenarı kaç yerinden dışarı taşar.
static func _disc(center: Vector2, radius: float, points: int, wobble := 0.0, lobes := 3.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points:
		var turn := TAU * i / points
		out.append(center + Vector2.RIGHT.rotated(turn) * radius * (1.0 + wobble * sin(turn * lobes) + wobble * 0.4 * cos(turn * 2.0)))
	return out

static func _fish_bone(tool: SurfaceTool) -> void:
	_strip(tool, Vector2(-0.12, 0), Vector2(0.10, 0), 0.014, 0.0, 0.014, IVORY)
	for i in 4:
		var x := -0.07 + i * 0.045
		_strip(tool, Vector2(x, -0.055 + i * 0.006), Vector2(x + 0.012, 0.055 - i * 0.006), 0.012, 0.002, 0.018, IVORY)
	_slab(tool, PackedVector2Array([Vector2(0.09, -0.042), Vector2(0.175, 0.0), Vector2(0.09, 0.042)]), 0.0, 0.026, IVORY)
	_slab(tool, _disc(Vector2(0.118, 0.0), 0.011, 6), 0.026, 0.029, INK)
	_slab(tool, PackedVector2Array([Vector2(-0.115, 0.0), Vector2(-0.18, -0.048), Vector2(-0.16, 0.0), Vector2(-0.18, 0.048)]), 0.0, 0.016, IVORY)

static func _feather(tool: SurfaceTool) -> void:
	var vane := PackedVector2Array([Vector2(-0.10, 0.0), Vector2(-0.06, -0.030), Vector2(0.03, -0.042), Vector2(0.10, -0.020), Vector2(0.13, 0.015), Vector2(0.06, 0.034), Vector2(0.01, 0.022), Vector2(-0.05, 0.026)])
	_slab(tool, vane, 0.004, 0.010, Color("f4f1ea"))
	_strip(tool, Vector2(-0.16, 0.004), Vector2(0.11, 0.0), 0.009, 0.004, 0.014, Color("c9b98e"))

static func _cog(tool: SurfaceTool) -> void:
	var rim := PackedVector2Array()
	for i in 32:
		rim.append(Vector2.RIGHT.rotated(TAU * i / 32.0) * (0.075 if i % 4 < 2 else 0.056))
	_slab(tool, rim, 0.0, 0.020, Color("7a5638"))
	_slab(tool, _disc(Vector2.ZERO, 0.022, 8), 0.020, 0.022, INK)

static func _page(tool: SurfaceTool) -> void:
	# Ortasından hafif kırık: iki yarısı da yerden kalkar.
	var paper := Color("efe6cf")
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(side * 0.10, 0.028, 0.0)
		var corners: Array[Vector3] = [Vector3(0, 0.006, -0.13), Vector3(0, 0.006, 0.13), edge + Vector3(0, 0, 0.13), edge + Vector3(0, 0, -0.13)]
		if side < 0.0:
			corners.reverse()
		_triangle(tool, corners[0], corners[2], corners[1], paper)
		_triangle(tool, corners[0], corners[3], corners[2], paper)
		for line in 5:
			var z := -0.09 + line * 0.042
			var from := Vector3(side * 0.018, 0.0125, z)
			var to := Vector3(side * 0.084, 0.0275, z)
			var wide := Vector3(0, 0, 0.007)
			var ink: Array[Vector3] = [from - wide, from + wide, to + wide, to - wide]
			if side < 0.0:
				ink.reverse()
			_triangle(tool, ink[0], ink[2], ink[1], INK)
			_triangle(tool, ink[0], ink[3], ink[2], INK)

static func _starfish(tool: SurfaceTool) -> void:
	var outline := Particles.star(0.11, 5, 0.42)
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		_triangle(tool, Vector3(0, 0.042, 0), Vector3(p.x, 0.004, p.y), Vector3(q.x, 0.004, q.y), Color("d8713c") if i % 2 == 0 else Color("c25f30"))

static func _shards(tool: SurfaceTool) -> void:
	for chunk: Array in [[Vector2(0, 0), 0.055, 0.070], [Vector2(0.085, 0.03), 0.032, 0.036], [Vector2(-0.05, 0.075), 0.026, 0.030]]:
		var at: Vector2 = chunk[0]
		var foot := _disc(at, chunk[1], 5, 0.25)
		var top := Vector3(at.x + 0.012, chunk[2], at.y)
		for i in foot.size():
			var p := foot[i]
			var q := foot[(i + 1) % foot.size()]
			_triangle(tool, top, Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Color("d8efff") if i % 2 == 0 else Color("b4daf4"))

static func _blocks(tool: SurfaceTool) -> void:
	_slab(tool, PackedVector2Array([Vector2(-0.05, -0.04), Vector2(0.03, -0.055), Vector2(0.045, 0.025), Vector2(-0.035, 0.04)]), 0.0, 0.082, Color.WHITE)
	_strip(tool, Vector2(0.07, -0.05), Vector2(0.12, 0.075), 0.020, 0.0, 0.020, Color(0.8, 0.8, 0.8))
	_slab(tool, PackedVector2Array([Vector2(0.112, 0.079), Vector2(0.130, 0.072), Vector2(0.131, 0.100)]), 0.0, 0.018, Color(0.55, 0.55, 0.55))

static func _splat(tool: SurfaceTool) -> void:
	_slab(tool, _disc(Vector2.ZERO, 0.110, 24, 0.20, 5.0), 0.0, 0.007, Color(0.72, 0.72, 0.72))
	_slab(tool, _disc(Vector2(-0.008, 0.006), 0.074, 20, 0.20, 5.0), 0.007, 0.012, Color.WHITE)
	_slab(tool, _disc(Vector2(0.165, 0.05), 0.026, 9), 0.0, 0.008, Color(0.72, 0.72, 0.72))
	_slab(tool, _disc(Vector2(-0.07, -0.155), 0.018, 8), 0.0, 0.008, Color(0.72, 0.72, 0.72))

static func _bone(tool: SurfaceTool) -> void:
	_strip(tool, Vector2(-0.085, 0), Vector2(0.085, 0), 0.030, 0.0, 0.028, IVORY)
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:
			_slab(tool, _disc(Vector2(side * 0.095, way * 0.020), 0.026, 7), 0.0, 0.034, IVORY)
