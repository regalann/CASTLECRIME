class_name RoomHeapMesh
extends RefCounted
## Gevşek yığınların mesh'leri. Başlangıç yığının ortası, yerde; -Z duvara bakar.

const WIDE := 0.78            # m, yarı eni
const DEEP := 0.60            # m, odaya doğru
const BACK := 0.32            # m, duvara doğru
const HIGH := 0.24
## Yığının tuttuğu yer.
const BOX := AABB(Vector3(-WIDE, 0.0, -BACK), Vector3(WIDE * 2.0, HIGH, BACK + DEEP))
const RINGS := 4
const SIDES := 16

static func build(kind: RoomSets.Heap) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		RoomSets.Heap.COAL: _lumps(pen, Color("3b3846"), Color("565268"), 34)
		RoomSets.Heap.GRAIN: _mound(pen, Color("d8b668"), Color("c69c4c"), 0.03)
		RoomSets.Heap.STRAW: _straw(pen)
		RoomSets.Heap.SHAVINGS: _shavings(pen)
		RoomSets.Heap.SAND: _mound(pen, Color("dcc088"), Color("cba86c"), 0.02)
		RoomSets.Heap.SNOW: _mound(pen, Color("f0f6fc"), Color("d4e2f0"), 0.10)
	if kind == RoomSets.Heap.GRAIN:
		_scoop(pen)
	return pen.commit()

## Yığının `turn` yönünde, ortasından `far` (0-1) uzaktaki noktası.
static func _point(turn: float, far: float, rough: float) -> Vector3:
	var way := Vector2.from_angle(turn)
	var reach := 1.0 + 0.10 * sin(turn * 3.0 + 1.0) + 0.05 * sin(turn * 5.0)
	var flat := way * Vector2(WIDE, DEEP if way.y > 0.0 else BACK) * far * reach
	var high := HIGH * pow(maxf(1.0 - far * far, 0.0), 1.15) * (1.0 + rough * sin(turn * 4.0 + far * 9.0))
	return Vector3(flat.x, high, flat.y)

static func _mound(pen: LowPoly, light: Color, dark: Color, rough: float) -> void:
	for ring in RINGS:
		for i in SIDES:
			var a := TAU * i / SIDES
			var b := TAU * (i + 1) / SIDES
			var near := float(ring) / RINGS
			var far := float(ring + 1) / RINGS
			var color := light.lerp(dark, 0.25 * ring + 0.12 * ((i + ring) % 3))
			pen.triangle(_point(a, near, rough), _point(a, far, rough), _point(b, far, rough), color)
			if ring > 0:
				pen.triangle(_point(a, near, rough), _point(b, far, rough), _point(b, near, rough), color)

static func _lumps(pen: LowPoly, dark: Color, light: Color, count: int) -> void:
	_mound(pen, dark, dark.darkened(0.2), 0.0)
	for i in count:
		var far := sqrt((i + 0.5) / count) * 1.08
		var at := _point(i * 2.4, minf(far, 0.98), 0.0)
		var size := 0.050 + 0.035 * fmod(i * 0.38, 1.0)
		pen.place = Transform3D(Basis.from_euler(Vector3(i, i * 1.7, i * 0.6)), at + Vector3.UP * size * 0.2)
		pen.ball(Vector3.ZERO, size, 5, dark.lerp(light, fmod(i * 0.29, 1.0)))
	pen.place = Transform3D.IDENTITY

static func _straw(pen: LowPoly) -> void:
	_mound(pen, Color("d8b566"), Color("bf9648"), 0.12)
	for i in 70:
		var turn := i * 2.4
		var root := _point(turn, sqrt((i + 0.5) / 70.0), 0.12)
		var way := (Vector3(cos(turn * 1.9), 0.35 + 0.5 * fmod(i * 0.38, 1.0), sin(turn * 1.9))).normalized() * (0.10 + 0.12 * fmod(i * 0.29, 1.0))
		var side := way.cross(Vector3.UP).normalized() * 0.008
		var color := Color("ecd084") if i % 3 else Color("c79f50")
		for face: float in [1.0, -1.0]:
			pen.triangle(root - side * face - way * 0.3, root + way, root + side * face - way * 0.3, color)

static func _shavings(pen: LowPoly) -> void:
	_mound(pen, Color("dcb27a"), Color("c4925a"), 0.10)
	for i in 26:
		var at := _point(i * 2.4, sqrt((i + 0.5) / 26.0) * 1.05, 0.10)
		var radius := 0.030 + 0.022 * fmod(i * 0.38, 1.0)
		pen.place = Transform3D(Basis.from_euler(Vector3(0.4 * sin(i), i * 1.3, 0.5)), at + Vector3.UP * 0.01)
		var color := Color("efca92") if i % 2 else Color("d8a86c")
		for k in 7:
			var a := k * 0.75
			var p := Vector3(cos(a) * radius, sin(a) * radius + radius * 0.6, k * 0.009)
			var q := Vector3(cos(a + 0.75) * radius, sin(a + 0.75) * radius + radius * 0.6, k * 0.009 + 0.009)
			var wide := Vector3(0, 0, 0.022)
			for face: float in [1.0, -1.0]:
				pen.triangle(p - wide * face, q - wide * face, q + wide * face, color)
				pen.triangle(p - wide * face, q + wide * face, p + wide * face, color)
	pen.place = Transform3D.IDENTITY

## Tahıla saplanmış tahta kepçe.
static func _scoop(pen: LowPoly) -> void:
	pen.place = Transform3D(Basis.from_euler(Vector3(0.9, 0.5, 0.0)), Vector3(0.18, 0.19, 0.14))
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.34), Vector2(0.020, 0.33), Vector2(0.016, 0.10), Vector2(0.060, 0.08), Vector2(0.070, -0.10)]), 8, Color("8a5a38"))
	pen.place = Transform3D.IDENTITY
