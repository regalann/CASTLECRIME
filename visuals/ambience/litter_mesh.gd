class_name LitterMesh
extends RefCounted
## Yere dökülmüş küçük şeylerin mesh'leri: ince, köşeli, birkaç düzine üçgen. Yere yatar, +Y yukarı.

const IVORY := Color("e6dcc4")
const INK := Color("4a4258")

static func build(kind: CastleTheme.Litter) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		CastleTheme.Litter.FISH_BONE: _fish_bone(pen)
		CastleTheme.Litter.FEATHER: _feather(pen)
		CastleTheme.Litter.COG: _cog(pen)
		CastleTheme.Litter.PAGE: _page(pen)
		CastleTheme.Litter.STARFISH: _starfish(pen)
		CastleTheme.Litter.SHARD: _shards(pen)
		CastleTheme.Litter.BLOCK: _blocks(pen)
		CastleTheme.Litter.SPLAT: _splat(pen)
		CastleTheme.Litter.BONE: _bone(pen)
	return pen.commit()

static func _fish_bone(pen: LowPoly) -> void:
	pen.strip(Vector2(-0.12, 0), Vector2(0.10, 0), 0.014, 0.0, 0.014, IVORY)
	for i in 4:
		var x := -0.07 + i * 0.045
		pen.strip(Vector2(x, -0.055 + i * 0.006), Vector2(x + 0.012, 0.055 - i * 0.006), 0.012, 0.002, 0.018, IVORY)
	pen.slab(PackedVector2Array([Vector2(0.09, -0.042), Vector2(0.175, 0.0), Vector2(0.09, 0.042)]), 0.0, 0.026, IVORY)
	pen.slab(LowPoly.disc(Vector2(0.118, 0.0), 0.011, 6), 0.026, 0.029, INK)
	pen.slab(PackedVector2Array([Vector2(-0.115, 0.0), Vector2(-0.18, -0.048), Vector2(-0.16, 0.0), Vector2(-0.18, 0.048)]), 0.0, 0.016, IVORY)

static func _feather(pen: LowPoly) -> void:
	var vane := PackedVector2Array([Vector2(-0.10, 0.0), Vector2(-0.06, -0.030), Vector2(0.03, -0.042), Vector2(0.10, -0.020), Vector2(0.13, 0.015), Vector2(0.06, 0.034), Vector2(0.01, 0.022), Vector2(-0.05, 0.026)])
	pen.slab(vane, 0.004, 0.010, Color("f4f1ea"))
	pen.strip(Vector2(-0.16, 0.004), Vector2(0.11, 0.0), 0.009, 0.004, 0.014, Color("c9b98e"))

static func _cog(pen: LowPoly) -> void:
	pen.slab(LowPoly.gear(0.075, 8), 0.0, 0.020, Color("7a5638"))
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.022, 8), 0.020, 0.022, INK)

static func _page(pen: LowPoly) -> void:
	# Ortasından hafif kırık: iki yarısı da yerden kalkar.
	var paper := Color("efe6cf")
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(side * 0.10, 0.028, 0.0)
		var corners: Array[Vector3] = [Vector3(0, 0.006, -0.13), Vector3(0, 0.006, 0.13), edge + Vector3(0, 0, 0.13), edge + Vector3(0, 0, -0.13)]
		if side < 0.0:
			corners.reverse()
		pen.triangle(corners[0], corners[2], corners[1], paper)
		pen.triangle(corners[0], corners[3], corners[2], paper)
		for line in 5:
			var z := -0.09 + line * 0.042
			var from := Vector3(side * 0.018, 0.0125, z)
			var to := Vector3(side * 0.084, 0.0275, z)
			var wide := Vector3(0, 0, 0.007)
			var ink: Array[Vector3] = [from - wide, from + wide, to + wide, to - wide]
			if side < 0.0:
				ink.reverse()
			pen.triangle(ink[0], ink[2], ink[1], INK)
			pen.triangle(ink[0], ink[3], ink[2], INK)

static func _starfish(pen: LowPoly) -> void:
	var outline := Particles.star(0.11, 5, 0.42)
	for i in outline.size():
		var p := outline[i]
		var q := outline[(i + 1) % outline.size()]
		pen.triangle(Vector3(0, 0.042, 0), Vector3(p.x, 0.004, p.y), Vector3(q.x, 0.004, q.y), Color("d8713c") if i % 2 == 0 else Color("c25f30"))

static func _shards(pen: LowPoly) -> void:
	for chunk: Array in [[Vector2(0, 0), 0.055, 0.070], [Vector2(0.085, 0.03), 0.032, 0.036], [Vector2(-0.05, 0.075), 0.026, 0.030]]:
		var at: Vector2 = chunk[0]
		var foot := LowPoly.disc(at, chunk[1], 5, 0.25)
		var top := Vector3(at.x + 0.012, chunk[2], at.y)
		for i in foot.size():
			var p := foot[i]
			var q := foot[(i + 1) % foot.size()]
			pen.triangle(top, Vector3(p.x, 0, p.y), Vector3(q.x, 0, q.y), Color("d8efff") if i % 2 == 0 else Color("b4daf4"))

static func _blocks(pen: LowPoly) -> void:
	pen.slab(PackedVector2Array([Vector2(-0.05, -0.04), Vector2(0.03, -0.055), Vector2(0.045, 0.025), Vector2(-0.035, 0.04)]), 0.0, 0.082, Color.WHITE)
	pen.strip(Vector2(0.07, -0.05), Vector2(0.12, 0.075), 0.020, 0.0, 0.020, Color(0.8, 0.8, 0.8))
	pen.slab(PackedVector2Array([Vector2(0.112, 0.079), Vector2(0.130, 0.072), Vector2(0.131, 0.100)]), 0.0, 0.018, Color(0.55, 0.55, 0.55))

static func _splat(pen: LowPoly) -> void:
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.110, 24, 0.20, 5.0), 0.0, 0.007, Color(0.72, 0.72, 0.72))
	pen.slab(LowPoly.disc(Vector2(-0.008, 0.006), 0.074, 20, 0.20, 5.0), 0.007, 0.012, Color.WHITE)
	pen.slab(LowPoly.disc(Vector2(0.165, 0.05), 0.026, 9), 0.0, 0.008, Color(0.72, 0.72, 0.72))
	pen.slab(LowPoly.disc(Vector2(-0.07, -0.155), 0.018, 8), 0.0, 0.008, Color(0.72, 0.72, 0.72))

static func _bone(pen: LowPoly) -> void:
	pen.strip(Vector2(-0.085, 0), Vector2(0.085, 0), 0.030, 0.0, 0.028, IVORY)
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:
			pen.slab(LowPoly.disc(Vector2(side * 0.095, way * 0.020), 0.026, 7), 0.0, 0.034, IVORY)
