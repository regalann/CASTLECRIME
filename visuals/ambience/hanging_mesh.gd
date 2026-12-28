class_name HangingMesh
extends RefCounted
## Tavandan sarkanların mesh'leri: kirişin altı y = 0'dır, en uzunu 1 m aşağı iner. Kiriş Z boyunca uzanır.

const LONGEST := 1.0

static func build(kind: CastleTheme.Hanging) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		CastleTheme.Hanging.FISH: _fish(pen)
		CastleTheme.Hanging.GARLIC: _garlic(pen)
		CastleTheme.Hanging.CLOCK_WEIGHT: _clock_weight(pen)
		CastleTheme.Hanging.RAGS: _rags(pen)
		CastleTheme.Hanging.SANDBAG: _sandbag(pen)
		CastleTheme.Hanging.FLOATS: _floats(pen)
		CastleTheme.Hanging.ICICLES: _icicles(pen)
		CastleTheme.Hanging.STARS: _stars(pen)
		CastleTheme.Hanging.HERBS: _herbs(pen)
		CastleTheme.Hanging.CAGE: _cage(pen)
	return pen.commit()

## Yassı duran levhayı ayağa kaldırır: x ekseni aşağı bakar, `turn` kadar kendi çevresinde döner.
static func _upright(at: Vector3, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), at)

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

static func _fish(pen: LowPoly) -> void:
	pen.rope(0.50)
	var skins: Array[Color] = [Color("8fb4c6"), Color("c9a27c"), Color("a3bfae")]
	for i in 3:
		var turn := i * TAU / 3.0
		pen.place = _upright(Vector3(sin(turn) * 0.05, -0.44 - i * 0.05, cos(turn) * 0.05), turn)
		pen.slab(PackedVector2Array([Vector2(0.0, -0.055), Vector2(0.035, 0.0), Vector2(0.0, 0.055), Vector2(0.10, 0.018), Vector2(0.10, -0.018)]), -0.012, 0.012, skins[i].darkened(0.2))
		pen.slab(PackedVector2Array([Vector2(0.09, -0.018), Vector2(0.18, -0.062), Vector2(0.27, -0.058), Vector2(0.345, 0.0), Vector2(0.27, 0.058), Vector2(0.18, 0.062), Vector2(0.09, 0.018)]), -0.024, 0.024, skins[i])
		pen.slab(LowPoly.disc(Vector2(0.295, -0.014), 0.013, 6), -0.027, 0.027, LitterMesh.INK)

static func _garlic(pen: LowPoly) -> void:
	pen.rope(0.92, 0.022, Color("b7a468"))
	var head := PackedVector2Array([Vector2(0.0, 0.085), Vector2(0.016, 0.055), Vector2(0.062, 0.0), Vector2(0.048, -0.045), Vector2(0.0, -0.058)])
	for i in 8:
		var turn := i * 2.4
		pen.place = _at(sin(turn) * 0.052, -0.34 - i * 0.072, cos(turn) * 0.052)
		pen.lathe(head, 6, Color("f0e6d4") if i % 3 else Color("dcc0cc"))
	for i in 5:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0)
		pen.place = _at(0, -0.24, 0)
		pen.triangle(way * 0.012, way * 0.10 + Vector3.UP * 0.12, way.rotated(Vector3.UP, 0.9) * 0.02, Color("8aa050"))

static func _clock_weight(pen: LowPoly) -> void:
	pen.chain(0.66)
	pen.place = _upright(Vector3(0, -0.36, 0), 0.6)
	pen.slab(LowPoly.gear(0.15, 9), -0.016, 0.016, Color("8a6234"))
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.050, 9), -0.024, 0.024, Color("6b4a2a"))
	pen.place = _at(0, -0.66, 0)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, -0.02), Vector2(0.05, -0.26), Vector2(0.0, -0.31)]), 8, Color("77705f"))
	pen.lathe(PackedVector2Array([Vector2(0.056, -0.05), Vector2(0.056, -0.09)]), 8, Color("8a6234"))

static func _rags(pen: LowPoly) -> void:
	var lengths: Array[float] = [0.52, 0.94, 0.70, 1.0, 0.44, 0.78]
	for i in lengths.size():
		var z := -0.42 + i * 0.17
		var color := Color("8f88ac").lerp(Color("5d5578"), fmod(i * 0.37, 1.0))
		var before := Vector3(0, 0, z)
		for k in 4:
			var part := (k + 1) / 4.0
			var after := Vector3(sin(part * 5.0 + i) * 0.035, -lengths[i] * part, z + cos(part * 4.0 + i * 2.0) * 0.03)
			var wide := Vector3(0, 0, 0.055 * (1.0 - k / 4.0))
			var narrow := Vector3(0, 0, 0.055 * (1.0 - part))
			pen.triangle(before - wide, before + wide, after + narrow, color)
			if k < 3:
				pen.triangle(before - wide, after + narrow, after - narrow, color)
			before = after

static func _sandbag(pen: LowPoly) -> void:
	pen.rope(0.54, 0.024)
	pen.place = _at(0, -0.50, 0)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, -0.01), Vector2(0.034, -0.06), Vector2(0.115, -0.15), Vector2(0.150, -0.30), Vector2(0.115, -0.42), Vector2(0.0, -0.45)]), 9, Color("b08c5c"))
	pen.lathe(PackedVector2Array([Vector2(0.044, -0.045), Vector2(0.044, -0.078)]), 8, Color("a8283a"))

static func _floats(pen: LowPoly) -> void:
	var glass: Array[Color] = [Color("4fae8c"), Color("4f8fb8"), Color("d99a48")]
	var drops: Array[float] = [0.42, 0.72, 0.56]
	for i in 3:
		var z := (i - 1) * 0.31
		pen.place = _at(0, 0, z)
		pen.rope(drops[i])
		var ball := Vector3(0, -drops[i] - 0.12, 0)
		pen.ball(ball, 0.125, 9, glass[i])
		for lean: Vector3 in [Vector3.ZERO, Vector3(PI / 2.0, 0, 0), Vector3(PI / 2.0, 0, PI / 2.0)]:
			pen.place = Transform3D(Basis.from_euler(lean), Vector3(0, ball.y, z))
			pen.lathe(PackedVector2Array([Vector2(0.131, 0.009), Vector2(0.131, -0.009)]), 9, LowPoly.ROPE)

static func _icicles(pen: LowPoly) -> void:
	for i in 7:
		var long := 0.24 + 0.52 * absf(sin(i * 2.3 + 0.6))
		pen.place = _at(sin(i * 3.1) * 0.05, 0.02, -0.51 + i * 0.17)
		pen.lathe(PackedVector2Array([Vector2(0.050, 0.0), Vector2(0.036, -long * 0.35), Vector2(0.018, -long * 0.75), Vector2(0.0, -long)]), 5, Color("cfe8f8") if i % 2 else Color("b4d8f0"))

static func _stars(pen: LowPoly) -> void:
	var moon := PackedVector2Array()
	for i in 9:
		moon.append(Vector2.from_angle(-1.9 + i * 3.8 / 8.0) * 0.13)
	for i in 7:
		moon.append(Vector2(0.075, 0.0) + Vector2.from_angle(1.75 - i * 3.5 / 6.0) * 0.085)
	var shapes: Array[PackedVector2Array] = [Particles.star(0.135, 5, 0.5), moon, Particles.star(0.105, 5, 0.5)]
	var colors: Array[Color] = [Color("ffd23a"), Color("d6e2ff"), Color("ff8fc0")]
	var drops: Array[float] = [0.46, 0.76, 0.60]
	for i in 3:
		var z := (i - 1) * 0.30
		pen.place = _at(0, 0, z)
		pen.rope(drops[i], 0.010, Color("e8e2f4"))
		# Yıldızların bir ucu yukarı, ayın sırtı yana bakar.
		pen.place = _upright(Vector3(0, -drops[i] - 0.09, z), i * 0.7) * Transform3D(Basis(Vector3.UP, PI / 2.0 if i == 1 else PI), Vector3.ZERO)
		pen.slab(shapes[i], -0.02, 0.02, colors[i])

static func _herbs(pen: LowPoly) -> void:
	pen.rope(0.30)
	pen.place = _at(0, -0.26, 0)
	pen.lathe(PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.036, -0.05)]), 6, Color("c8b070"))
	for i in 14:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		var reach := 0.07 + 0.13 * fmod(i * 0.38, 1.0)
		var tip := way * reach + Vector3.DOWN * (0.40 + 0.18 * fmod(i * 0.61, 1.0))
		var wide := way.cross(Vector3.UP) * 0.034
		var middle := tip * 0.6 + way * 0.03
		pen.place = _at(0, -0.28, 0)
		var green := Color("6f9a48").lerp(Color("4c7a52"), fmod(i * 0.29, 1.0))
		pen.triangle(Vector3.ZERO, middle + wide, middle - wide, green)
		pen.triangle(middle - wide, middle + wide, tip, green)
		if i % 3 == 0:
			pen.ball(tip, 0.030, 5, Color("a066c8"))

static func _cage(pen: LowPoly) -> void:
	var iron := LowPoly.IRON
	pen.chain(0.42)
	pen.place = _at(0, -0.40, 0)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, -0.03), Vector2(0.18, -0.12), Vector2(0.18, -0.145), Vector2(0.0, -0.145)]), 8, iron)
	pen.place = _at(0, -0.90, 0)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.19, -0.03), Vector2(0.0, -0.03)]), 8, iron)
	for i in 8:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0)
		pen.place = _at(way.x * 0.165, -0.54, way.z * 0.165)
		pen.rope(0.37, 0.020, iron)
	# İçinde bir kafatası
	pen.place = _at(0, -0.83, 0)
	pen.ball(Vector3.ZERO, 0.072, 7, LitterMesh.IVORY)
	pen.lathe(PackedVector2Array([Vector2(0.044, -0.045), Vector2(0.038, -0.08)]), 6, LitterMesh.IVORY)
	for side: float in [-1.0, 1.0]:
		pen.ball(Vector3(side * 0.027, 0.004, 0.058), 0.019, 5, LitterMesh.INK)
