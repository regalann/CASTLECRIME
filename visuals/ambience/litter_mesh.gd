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
		CastleTheme.Litter.COAL: _coal(pen)
		CastleTheme.Litter.STRAW: _straw(pen)
		CastleTheme.Litter.SHAVING: _shaving(pen)
		CastleTheme.Litter.SOCK: _sock(pen)
		CastleTheme.Litter.EGGSHELL: _eggshell(pen)
		CastleTheme.Litter.LEAF: _leaf(pen)
		CastleTheme.Litter.SWEET: _sweet(pen)
		CastleTheme.Litter.YARN: _yarn(pen)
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

static func _coal(pen: LowPoly) -> void:
	for lump: Array in [[Vector3(0, 0.022, 0), 0.052], [Vector3(0.10, 0.014, 0.05), 0.034], [Vector3(-0.07, 0.012, 0.09), 0.028]]:
		pen.ball(lump[0], lump[1], 5, Color("3d3a48"))
	pen.slab(LowPoly.disc(Vector2(0.01, 0.03), 0.17, 11, 0.22), 0.0, 0.002, Color("4d4650"))

static func _straw(pen: LowPoly) -> void:
	for i in 9:
		var turn := i * 2.4
		var middle := Vector2.from_angle(turn * 1.7) * 0.07 * fmod(i * 0.61, 1.0)
		var half := Vector2.from_angle(turn) * (0.07 + 0.05 * fmod(i * 0.38, 1.0))
		pen.strip(middle - half, middle + half, 0.010, 0.002 + i * 0.002, 0.007 + i * 0.002, Color("dcbd6c") if i % 3 else Color("c49e4e"))

## Rende talaşı: yere kıvrılmış ince şerit.
static func _shaving(pen: LowPoly) -> void:
	for curl: Array in [[Vector3(-0.05, 0, 0), 0.045, Color("e0b67c")], [Vector3(0.07, 0, 0.05), 0.032, Color("cf9d62")]]:
		var at: Vector3 = curl[0]
		for i in 9:
			var a := i * 0.62
			var b := (i + 1) * 0.62
			var radius: float = curl[1]
			var p := at + Vector3(cos(a) * radius * (1.0 - i * 0.05), sin(a) * radius * (1.0 - i * 0.05) + radius, i * 0.011)
			var q := at + Vector3(cos(b) * radius * (0.95 - i * 0.05), sin(b) * radius * (0.95 - i * 0.05) + radius, i * 0.011 + 0.011)
			var wide := Vector3(0, 0, 0.034)
			for way: float in [1.0, -1.0]:
				pen.triangle(p - wide * way, q - wide * way, q + wide * way, curl[2])
				pen.triangle(p - wide * way, q + wide * way, p + wide * way, curl[2])

## Eşi kaybolmuş çizgili çorap.
static func _sock(pen: LowPoly) -> void:
	pen.slab(PackedVector2Array([Vector2(-0.038, -0.13), Vector2(0.038, -0.13), Vector2(0.040, 0.03), Vector2(0.10, 0.075), Vector2(0.115, 0.11), Vector2(0.085, 0.135), Vector2(-0.005, 0.105), Vector2(-0.040, 0.05)]), 0.0, 0.016, Color("efe6d6"))
	for i in 3:
		pen.strip(Vector2(-0.040, -0.085 + i * 0.045), Vector2(0.040, -0.085 + i * 0.045), 0.020, 0.016, 0.018, Color("c25a4c"))
	pen.slab(LowPoly.disc(Vector2(0.088, 0.106), 0.027, 7), 0.016, 0.018, Color("c25a4c"))

static func _eggshell(pen: LowPoly) -> void:
	for half: Array in [[Vector3(-0.045, 0.0, 0.0), 0.055, 0.0], [Vector3(0.075, 0.0, 0.055), 0.042, 0.8]]:
		var at: Vector3 = half[0]
		var radius: float = half[1]
		for i in 9:
			var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 9.0 + float(half[2]))
			var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 9.0 + float(half[2]))
			var rim_a := at + a * radius + Vector3.UP * radius * (0.75 if i % 2 else 1.15)
			var rim_b := at + b * radius + Vector3.UP * radius * (1.15 if i % 2 else 0.75)
			var foot_a := at + a * radius * 0.45
			var foot_b := at + b * radius * 0.45
			pen.triangle(foot_a, rim_b, rim_a, Color("eadfc8"))
			pen.triangle(foot_a, foot_b, rim_b, Color("eadfc8"))
			pen.triangle(foot_a, rim_a, rim_b, Color("b8ad9c"))
			pen.triangle(foot_a, rim_b, foot_b, Color("b8ad9c"))

static func _leaf(pen: LowPoly) -> void:
	for leaf: Array in [[Vector2(-0.03, 0.0), 0.4, Color("7f9a4c")], [Vector2(0.08, 0.07), 2.3, Color("b58a3e")], [Vector2(-0.06, 0.11), 4.0, Color("5f8a4a")]]:
		var turn: float = leaf[1]
		var middle: Vector2 = leaf[0]
		var outline := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.075, 0), Vector2(-0.03, -0.030), Vector2(0.03, -0.028), Vector2(0.080, 0), Vector2(0.03, 0.028), Vector2(-0.03, 0.030)]:
			outline.append(middle + p.rotated(turn))
		pen.slab(outline, 0.001, 0.008, leaf[2])
		pen.strip(middle + Vector2(-0.105, 0).rotated(turn), middle + Vector2(0.06, 0).rotated(turn), 0.007, 0.008, 0.010, (leaf[2] as Color).darkened(0.25))

## Kâğıdına sarılı şeker.
static func _sweet(pen: LowPoly) -> void:
	pen.ball(Vector3(0, 0.030, 0), 0.034, 7, Color("d9678a"))
	for side: float in [-1.0, 1.0]:
		pen.slab(PackedVector2Array([Vector2(side * 0.026, 0.0), Vector2(side * 0.085, -0.038), Vector2(side * 0.072, 0.0), Vector2(side * 0.085, 0.038)]), 0.012, 0.024, Color("f2dfe2"))
	pen.ball(Vector3(0.10, 0.020, 0.09), 0.022, 6, Color("6fae9c"))

## Yarısı çözülmüş yün yumağı.
static func _yarn(pen: LowPoly) -> void:
	var wool := Color("c9607a")
	pen.ball(Vector3(0, 0.058, 0), 0.062, 9, wool)
	for i in 3:
		pen.place = Transform3D(Basis.from_euler(Vector3(0.5 + i * 0.9, i * 1.1, 0.4)), Vector3(0, 0.058, 0))
		pen.lathe(PackedVector2Array([Vector2(0.0635, 0.010), Vector2(0.0635, -0.010)]), 12, wool.lightened(0.22))
	pen.place = Transform3D.IDENTITY
	var last := Vector2(0.05, 0.02)
	for i in 9:
		var next := Vector2(0.075 + i * 0.030, 0.045 * sin(i * 1.1))
		pen.strip(last, next, 0.011, 0.001, 0.009, wool.lightened(0.10))
		last = next
