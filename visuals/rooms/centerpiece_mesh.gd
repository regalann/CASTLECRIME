class_name CenterpieceMesh
extends RefCounted
## Tavana asılı büyük parçaların mesh'leri: kirişin altı y = 0'dır, boyları X boyuncadır. En çok 1,15 m aşağı inerler.

const BONE := Color("e8dfc8")
const SHADE := Color("cbbf9f")

static func build(kind: RoomSets.Big, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		RoomSets.Big.WHALE: _whale(pen)
		RoomSets.Big.AIRSHIP: _airship(pen, theme)
		RoomSets.Big.PLANETS: _planets(pen)
		RoomSets.Big.DRAGON: _dragon(pen)
	return pen.commit()

## Parçanın tuttuğu yer; gezegenler dönerken her yöne uzanır.
static func reach(kind: RoomSets.Big, mesh: Mesh) -> AABB:
	var box := mesh.get_aabb()
	if kind != RoomSets.Big.PLANETS:
		return box
	var far := maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z))
	return AABB(Vector3(-far, box.position.y, -far), Vector3(far * 2.0, box.size.y, far * 2.0))

static func _at(x: float, y: float, z := 0.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

static func _ropes(pen: LowPoly, spots: Array[Vector2]) -> void:
	for spot in spots:
		pen.place = _at(spot.x, 0.0)
		pen.rope(spot.y, 0.018)

## İki nokta arasında, ucu incelen yuvarlak kemik.
static func _bone(pen: LowPoly, from: Vector3, to: Vector3, thick: float, thin: float, color: Color) -> void:
	var way := to - from
	pen.place = Transform3D(Basis(Quaternion(Vector3.DOWN, way.normalized())), from)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(thick, 0.0), Vector2(thin, -way.length()), Vector2(0.0, -way.length())]), 6, color)

## Balina iskeleti: kocaman çene, omurga, kaburgalar, yüzgeçler ve kuyruk.
static func _whale(pen: LowPoly) -> void:
	_ropes(pen, [Vector2(-1.35, 0.42), Vector2(0.30, 0.34), Vector2(1.75, 0.34)])
	var spine := func(x: float) -> float: return -0.40 + 0.10 * sin((x + 0.6) * 1.1)
	for i in 23:
		var x := -0.95 + i * 0.145
		var size := 0.074 * (1.0 - i * 0.028)
		var y: float = spine.call(x)
		pen.place = _at(x, y)
		pen.box(Rect2(-0.044, -size, 0.088, size * 2.0), -size, size, BONE if i % 2 else SHADE)
		pen.box(Rect2(-0.020, size, 0.040, size * 1.3), -0.014, 0.014, BONE)
	# Kaburgalar: yarım kemerler, ortadakiler en uzun.
	for i in 9:
		var x := -0.85 + i * 0.20
		var long := 0.30 + 0.24 * sin((i + 1.0) / 10.0 * PI)
		var top: float = spine.call(x)
		for side: float in [-1.0, 1.0]:
			var last := Vector3(x, top, side * 0.05)
			for k in 5:
				var t := (k + 1) / 5.0
				var next := Vector3(x - 0.10 * t, top - long * (1.0 - cos(t * PI * 0.62)) * 0.86, side * (0.05 + sin(t * PI * 0.80) * long * 0.92))
				_bone(pen, last, next, 0.030 - k * 0.003, 0.027 - k * 0.003, BONE)
				last = next
	# Kafatası, göz çukurları ve iki kat çene.
	var skull := _at(-1.02, -0.36)
	pen.place = skull
	pen.board(PackedVector2Array([Vector2(0.06, 0.12), Vector2(-0.22, 0.17), Vector2(-0.62, 0.06), Vector2(-1.36, -0.13), Vector2(-1.38, -0.18), Vector2(-0.62, -0.10), Vector2(-0.10, -0.16), Vector2(0.06, -0.10)]), -0.20, 0.20, BONE)
	for side: float in [-1.0, 1.0]:
		pen.place = skull
		pen.board(LowPoly.disc(Vector2(-0.18, 0.015), 0.074, 10), side * 0.205 - 0.006, side * 0.205 + 0.006, Color("5a5164"))
		pen.board(PackedVector2Array([Vector2(-0.02, -0.14), Vector2(-0.10, -0.24), Vector2(-0.66, -0.36), Vector2(-1.30, -0.26), Vector2(-1.32, -0.22), Vector2(-0.66, -0.29), Vector2(-0.10, -0.17)]), side * 0.17 - 0.030, side * 0.17 + 0.030, SHADE)
		# Yüzgeç.
		var shoulder := Vector3(-0.80, -0.46, side * 0.20)
		var elbow := shoulder + Vector3(0.24, -0.20, side * 0.20)
		_bone(pen, shoulder, elbow, 0.040, 0.034, BONE)
		for finger in 4:
			_bone(pen, elbow, elbow + Vector3(0.34 - finger * 0.05, -0.08 - finger * 0.05, side * (0.04 + finger * 0.07)), 0.022, 0.010, BONE)
	var tail := Vector3(2.24, float(spine.call(2.24)), 0.0)
	for side: float in [-1.0, 1.0]:
		pen.place = _at(tail.x, tail.y)
		pen.slab(PackedVector2Array([Vector2(-0.10, side * 0.02), Vector2(0.10, side * 0.30), Vector2(0.34, side * 0.52), Vector2(0.26, side * 0.24), Vector2(0.12, 0.0)]), -0.020, 0.020, BONE)

## Uçar gibi asılmış ejderha iskeleti: boynuzlu kafa, uzun boyun, açık kanatlar, dikenli kuyruk.
static func _dragon(pen: LowPoly) -> void:
	_ropes(pen, [Vector2(-0.95, 0.42), Vector2(0.05, 0.50), Vector2(1.30, 0.50)])
	var spine := func(x: float) -> float: return -0.52 + 0.13 * sin(x * 1.35 + 2.3)
	for i in 30:
		var x := -1.60 + i * 0.140
		var y: float = spine.call(x)
		var size := 0.030 + 0.042 * exp(-pow((x + 0.25) * 1.1, 2.0))
		pen.place = _at(x, y)
		pen.box(Rect2(-0.042, -size, 0.084, size * 2.0), -size, size, BONE if i % 2 else SHADE)
		pen.board(PackedVector2Array([Vector2(-0.030, size), Vector2(0.034, size), Vector2(0.052, size * 2.6)]), -0.010, 0.010, BONE)
	for i in 6:
		var x := -0.70 + i * 0.17
		var long := 0.20 + 0.14 * sin((i + 1.0) / 7.0 * PI)
		for side: float in [-1.0, 1.0]:
			var last := Vector3(x, float(spine.call(x)), side * 0.04)
			for k in 4:
				var t := (k + 1) / 4.0
				var next := Vector3(x + 0.05 * t, float(spine.call(x)) - long * (1.0 - cos(t * PI * 0.62)) * 0.80, side * (0.04 + sin(t * PI * 0.80) * long * 0.85))
				_bone(pen, last, next, 0.022 - k * 0.002, 0.020 - k * 0.002, BONE)
				last = next
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(-0.62, float(spine.call(-0.62)) + 0.02, side * 0.08)
		var elbow := shoulder + Vector3(0.30, 0.10, side * 0.55)
		var wrist := elbow + Vector3(-0.42, 0.05, side * 0.62)
		_bone(pen, shoulder, elbow, 0.036, 0.028, BONE)
		_bone(pen, elbow, wrist, 0.030, 0.022, BONE)
		_bone(pen, wrist, wrist + Vector3(-0.16, 0.02, side * -0.03), 0.018, 0.004, SHADE)
		for finger in 4:
			var tip := wrist + Vector3(0.10 + finger * 0.33, -0.10 - finger * 0.03, side * (0.78 - finger * 0.24))
			var knuckle := wrist.lerp(tip, 0.5) + Vector3.UP * 0.06
			_bone(pen, wrist, knuckle, 0.018, 0.013, BONE)
			_bone(pen, knuckle, tip, 0.013, 0.005, BONE)
		# Bacaklar geriye toplanmış.
		var hip := Vector3(0.38, float(spine.call(0.38)) - 0.03, side * 0.08)
		var knee := hip + Vector3(0.05, -0.24, side * 0.10)
		var foot := knee + Vector3(0.34, -0.02, side * 0.02)
		_bone(pen, hip, knee, 0.030, 0.024, BONE)
		_bone(pen, knee, foot, 0.024, 0.018, BONE)
		for claw in 3:
			_bone(pen, foot, foot + Vector3(0.12, -0.03, (claw - 1) * 0.05), 0.013, 0.003, SHADE)
	# Kafatası: burnu öne inik, boynuzları arkaya.
	var skull := Transform3D(Basis(Vector3.BACK, 0.22), Vector3(-1.62, float(spine.call(-1.60)), 0.0))
	pen.place = skull
	pen.board(PackedVector2Array([Vector2(0.10, 0.02), Vector2(0.02, 0.13), Vector2(-0.16, 0.12), Vector2(-0.34, 0.03), Vector2(-0.58, 0.03), Vector2(-0.60, -0.04), Vector2(-0.14, -0.07), Vector2(0.08, -0.06)]), -0.105, 0.105, BONE)
	for side: float in [-1.0, 1.0]:
		pen.place = skull
		pen.board(LowPoly.disc(Vector2(-0.12, 0.045), 0.040, 8), side * 0.108 - 0.004, side * 0.108 + 0.004, Color("5a5164"))
		pen.board(LowPoly.disc(Vector2(-0.52, 0.004), 0.014, 6), side * 0.108 - 0.004, side * 0.108 + 0.004, Color("5a5164"))
		pen.board(PackedVector2Array([Vector2(0.03, -0.08), Vector2(-0.04, -0.13), Vector2(-0.53, -0.17), Vector2(-0.55, -0.13), Vector2(-0.10, -0.10)]), side * 0.078 - 0.020, side * 0.078 + 0.020, SHADE)
		for tooth in 5:
			var x := -0.20 - tooth * 0.082
			pen.board(PackedVector2Array([Vector2(x - 0.020, -0.050), Vector2(x + 0.020, -0.054), Vector2(x, -0.115)]), side * 0.088 - 0.010, side * 0.088 + 0.010, BONE)
		_bone(pen, skull * Vector3(0.02, 0.10, side * 0.07), skull * Vector3(0.26, 0.20, side * 0.15), 0.030, 0.018, SHADE)
		_bone(pen, skull * Vector3(0.26, 0.20, side * 0.15), skull * Vector3(0.46, 0.18, side * 0.17), 0.018, 0.004, SHADE)
	pen.place = _at(2.50, float(spine.call(2.46)))
	pen.slab(PackedVector2Array([Vector2(-0.06, 0.0), Vector2(0.02, 0.10), Vector2(0.24, 0.0), Vector2(0.02, -0.10)]), -0.018, 0.018, BONE)

## Oyuncak zeplin: çizgili balon, dümen, sepeti ve pervanesi.
static func _airship(pen: LowPoly, theme: CastleTheme) -> void:
	_ropes(pen, [Vector2(-0.75, 0.16), Vector2(0.75, 0.16)])
	var stripes: Array[Color] = [WallPegsMesh.soft(theme.cloth), WallPegsMesh.PAPER, theme.petals[0], WallPegsMesh.PAPER]
	const LONG := 1.55
	const ROUND := 0.31
	const SIDES := 12
	pen.place = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, -0.40, 0))
	for i in SIDES:
		for k in 8:
			var a := PI * k / 8.0
			var b := PI * (k + 1) / 8.0
			var way := Vector2.from_angle(TAU * i / SIDES)
			var next := Vector2.from_angle(TAU * (i + 1) / SIDES)
			var from := Vector2(sin(a) * ROUND, cos(a) * LONG)
			var to := Vector2(sin(b) * ROUND, cos(b) * LONG)
			var corners: Array[Vector3] = [Vector3(way.x * from.x, from.y, way.y * from.x), Vector3(next.x * from.x, from.y, next.y * from.x), Vector3(next.x * to.x, to.y, next.y * to.x), Vector3(way.x * to.x, to.y, way.y * to.x)]
			if k > 0:
				pen.triangle(corners[0], corners[2], corners[1], stripes[i % 4])
			if k < 7:
				pen.triangle(corners[0], corners[3], corners[2], stripes[i % 4])
	for x: float in [-0.75, 0.75]:
		pen.place = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, -0.40, 0))
		pen.lathe(PackedVector2Array([Vector2(0.285, 0.025), Vector2(0.285, -0.025)]), 12, theme.thread)
	pen.place = _at(1.32, -0.40)
	var fin := PackedVector2Array([Vector2(-0.10, 0.10), Vector2(0.22, 0.32), Vector2(0.36, 0.32), Vector2(0.30, 0.03)])
	var low := PackedVector2Array()
	for p in fin:
		low.append(p * Vector2(1, -1))
	pen.board(fin, -0.016, 0.016, stripes[0])
	pen.board(low, -0.016, 0.016, stripes[0])
	pen.slab(fin, -0.016, 0.016, stripes[0])
	pen.slab(low, -0.016, 0.016, stripes[0])
	# Sepet, ipleri ve içinden bakan ayıcık.
	pen.place = _at(-0.10, -0.94)
	pen.box(Rect2(-0.26, -0.10, 0.52, 0.17), -0.11, 0.11, Color("8a5a38"))
	pen.box(Rect2(-0.28, 0.05, 0.56, 0.035), -0.13, 0.13, Color("5d3b26"))
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.10, 0.10]:
			_bone(pen, Vector3(-0.10 + x, -0.87, z), Vector3(-0.10 + x * 1.2, -0.66, z * 1.2), 0.008, 0.008, LowPoly.ROPE)
	pen.place = _at(-0.18, -0.795)
	pen.ball(Vector3.ZERO, 0.075, 8, Color("b98352"))
	for side: float in [-1.0, 1.0]:
		pen.ball(Vector3(0.0, 0.062, side * 0.052), 0.028, 6, Color("a06d40"))
		pen.ball(Vector3(-0.064, 0.016, side * 0.028), 0.011, 5, Color("3c3346"))
	pen.ball(Vector3(-0.066, -0.016, 0), 0.026, 6, Color("e2c49a"))
	pen.place = _at(0.22, -0.95)
	for i in 3:
		var tip := Vector2.from_angle(TAU * i / 3.0 + 0.4) * 0.15
		_bone(pen, Vector3(0.22, -0.93, 0), Vector3(0.22, -0.93 + tip.y * 0.8, tip.x), 0.010, 0.030, theme.thread)

## Tavandan sarkan güneş ve çevresindeki gezegenler; dönerken `Centerpieces` çevirir.
static func _planets(pen: LowPoly) -> void:
	pen.rope(0.44, 0.030, LowPoly.IRON)
	pen.place = _at(0, -0.62)
	pen.ball(Vector3.ZERO, 0.21, 12, Color("f0b04c"))
	for i in 10:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0)
		var side := way.cross(Vector3.UP) * 0.05
		pen.triangle(way * 0.19 + side, way * 0.32, way * 0.19 - side, Color("e8913c"))
		pen.triangle(way * 0.19 - side, way * 0.32, way * 0.19 + side, Color("e8913c"))
	var worlds: Array[Array] = [[0.56, 0.4, 0.075, Color("c98a6a"), 0.12], [0.86, 2.3, 0.100, Color("7fb4d0"), 0.22], [1.18, 4.1, 0.082, Color("c4604a"), 0.10], [1.52, 5.6, 0.150, Color("d8b98a"), 0.26]]
	for world in worlds:
		var far: float = world[0]
		var at := Vector3(far, 0, 0).rotated(Vector3.UP, world[1])
		var arm := -0.36 - far * 0.03
		_bone(pen, Vector3(0, arm, 0), at + Vector3.UP * arm, 0.013, 0.011, LowPoly.IRON)
		pen.place = _at(at.x, arm, at.z)
		pen.rope(world[4], 0.010, LowPoly.ROPE)
		pen.place = _at(at.x, arm - float(world[4]) - float(world[2]) * 0.9, at.z)
		pen.ball(Vector3.ZERO, world[2], 9, world[3])
		if far > 1.4:
			# Halkası.
			pen.place = pen.place * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3.ZERO)
			for i in 18:
				var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 18.0)
				var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 18.0)
				for face in 2:
					var p := [a * 0.19, b * 0.19, b * 0.26, a * 0.26]
					if face == 1:
						p.reverse()
					pen.triangle(p[0], p[1], p[2], Color("b8976a"))
					pen.triangle(p[0], p[2], p[3], Color("b8976a"))
	# Aydaki gibi küçük bir ay, ikinci gezegenin yanında.
	var moon := Vector3(0.86, 0, 0).rotated(Vector3.UP, 2.3) + Vector3(0.15, -0.66, 0.05)
	pen.place = Transform3D(Basis.IDENTITY, moon)
	pen.ball(Vector3.ZERO, 0.030, 6, Color("dcd8e4"))
