class_name TreasuryMesh
extends RefCounted
## Hazine odasının süslerinin mesh'leri: iki halka arasına asılan saçaklı kadife, mumlu taç avize, kapı üstü tacı.

const GOLD := Color("f2b13e")
const SHADE := Color("b9782a")
const PEARL := Color("fff3da")
const WAX := Color("f4e6c8")
const JEWELS: Array[Color] = [Color("e8324f"), Color("2fb070"), Color("3f7cf0"), Color("b452e0")]

## Kadifenin iki halkası arası (m); duvara göre biraz esner.
const SPAN := 1.8
const SAG := Vector2(0.10, 0.58)      # m, üst ve alt kenarın ortada sarktığı
const GATHER := 0.10                  # m, halkada toplanan kumaşın kalınlığı
const FOLDS := 3
const COLUMNS := 8
const FRINGE := 0.09                  # m
const SWAG := AABB(Vector3(-SPAN / 2.0, -0.83, 0.0), Vector3(SPAN, 0.91, 0.20))  # bir kadifenin kapladığı yer

## Avizenin çemberi, altından üstüne; mumların dipleri çemberin üstündedir.
const RADIUS := 0.84
const BAND := 0.22
const POINTS := 8
const CANDLE := 0.20
const TOP := 1.02                     # m, zincirin bağlandığı küre

## Üst kenarı y = 0'da, sırtı z = 0'da, sol ucunda halkası ve sarkan ucu var.
static func swag(cloth: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	for row in FOLDS * 2:
		for column in COLUMNS:
			_quad(pen, _drape(column, row), _drape(column + 1, row), _drape(column + 1, row + 1), _drape(column, row + 1),
					cloth.darkened(0.28) if row % 2 else cloth.lightened(0.06))
	var hem := Vector3.DOWN * FRINGE * 0.45
	for column in COLUMNS:
		var a := _drape(column, FOLDS * 2)
		var b := _drape(column + 1, FOLDS * 2)
		_quad(pen, a, b, b + hem, a + hem, GOLD)
		for k in 2:
			var from := a.lerp(b, k / 2.0) + hem
			var to := a.lerp(b, (k + 1) / 2.0) + hem
			pen.triangle(from, to, from.lerp(to, 0.5) + Vector3.DOWN * FRINGE * 0.6, SHADE)
	_tail(pen, Vector3(-SPAN / 2.0, 0.0, 0.05), cloth)
	return pen.commit()

## Tek başına halka ve sarkan uç: kadifenin boşlukta kalan sağ ucuna. Üstü y = 0'dadır.
static func tail(cloth: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	_tail(pen, Vector3(0.0, 0.0, 0.05), cloth)
	return pen.commit()

## Kumaşın `column` sütunundaki, yukarıdan `row` sırasındaki noktası. Tek sıralar öne çıkar, kat kat görünür.
static func _drape(column: int, row: int) -> Vector3:
	var u := column * 2.0 / COLUMNS - 1.0
	var loose := 1.0 - u * u
	var down := row / (FOLDS * 2.0)
	return Vector3(u * SPAN / 2.0, -down * GATHER - lerpf(SAG.x, SAG.y, down) * loose,
			0.03 + (0.06 * (row % 2) + 0.08 * sin(down * PI)) * lerpf(0.35, 1.0, loose))

static func _tail(pen: LowPoly, top: Vector3, cloth: Color) -> void:
	const STRIPS := 4
	for k in STRIPS:
		var from := (k / float(STRIPS) - 0.5) * 2.0
		var to := ((k + 1) / float(STRIPS) - 0.5) * 2.0
		var near := 0.05 if k % 2 else 0.0
		var a := top + Vector3(from * 0.045, 0.0, near)
		var b := top + Vector3(to * 0.045, 0.0, 0.05 - near)
		var c := top + Vector3(to * 0.15, -0.60 - 0.09 * absf(to), 0.05 - near)
		var d := top + Vector3(from * 0.15, -0.60 - 0.09 * absf(from), near)
		_quad(pen, a, b, c, d, cloth.lightened(0.06) if k % 2 else cloth.darkened(0.18))
		_quad(pen, d, c, c + Vector3.DOWN * 0.055, d + Vector3.DOWN * 0.055, GOLD)
	pen.ball(top + Vector3(0.0, 0.0, 0.045), 0.075, 8, GOLD)

static func _quad(pen: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	pen.triangle(a, b, c, color)
	pen.triangle(a, c, d, color)

## Alt kenarı y = 0'da; `chain` tepesindeki kürenin üstündeki zincirin boyudur (m).
static func crown(velvet: Color, chain: float) -> ArrayMesh:
	var pen := LowPoly.new()
	var sides := POINTS * 3
	pen.lathe(PackedVector2Array([Vector2(0.80, BAND), Vector2(0.88, 0.20), Vector2(0.84, 0.16), Vector2(0.84, 0.06), Vector2(0.89, 0.02), Vector2(0.86, 0.0), Vector2(0.78, 0.0), Vector2(0.78, BAND), Vector2(0.80, BAND)]), sides, GOLD)
	var dome := PackedVector2Array([Vector2(0.0, 0.78), Vector2(0.30, 0.75), Vector2(0.56, 0.62), Vector2(0.71, 0.40), Vector2(0.76, 0.14)])
	pen.lathe(dome, sides / 2, velvet)
	dome.reverse()
	pen.lathe(dome, sides / 2, velvet.darkened(0.2))
	for k in POINTS:
		var way := Basis(Vector3.UP, TAU * k / POINTS)
		_leaf(pen, way)
		pen.place = Transform3D(way, Vector3.ZERO)
		pen.ball(Vector3(0, 0.11, RADIUS), 0.062, 4, JEWELS[k % JEWELS.size()])
		pen.place = Transform3D(Basis(Vector3.UP, TAU * (k + 0.5) / POINTS), Vector3.ZERO)
		pen.ball(Vector3(0, 0.11, RADIUS), 0.032, 6, PEARL)
		pen.place = pen.place.translated_local(Vector3(0, BAND, RADIUS))
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.035), Vector2(0.075, 0.03), Vector2(0.03, -0.01)]), 8, SHADE)
		pen.lathe(PackedVector2Array([Vector2(0.0, CANDLE), Vector2(0.030, CANDLE - 0.01), Vector2(0.034, 0.03)]), 6, WAX)
	for k in 4:
		_arch(pen, Basis(Vector3.UP, TAU * (k + 0.5) / 4.0 + PI / POINTS))
	pen.place = Transform3D.IDENTITY
	pen.ball(Vector3(0, TOP - 0.06, 0), 0.10, 10, GOLD)
	pen.place = Transform3D(Basis.IDENTITY, Vector3.UP * (TOP + chain))
	pen.chain(chain)
	return pen.commit()

## Çemberin üstündeki yaprak ve ucundaki inci. `way`: +Z dışarı.
static func _leaf(pen: LowPoly, way: Basis) -> void:
	pen.place = Transform3D(way * Basis(Vector3.RIGHT, PI / 2.0 - 0.12), way * Vector3(0, BAND - 0.02, RADIUS - 0.02))
	pen.slab(PackedVector2Array([Vector2(-0.17, 0.0), Vector2(-0.06, -0.16), Vector2(-0.14, -0.27), Vector2(0.0, -0.44), Vector2(0.14, -0.27), Vector2(0.06, -0.16), Vector2(0.17, 0.0)]), -0.022, 0.022, GOLD)
	pen.ball(Vector3(0, 0, -0.47), 0.05, 6, PEARL)

static func _arch(pen: LowPoly, way: Basis) -> void:
	var line: Array[Vector2] = [Vector2(0.81, 0.18), Vector2(0.80, 0.46), Vector2(0.68, 0.70), Vector2(0.46, 0.86), Vector2(0.22, 0.92), Vector2(0.0, 0.90)]
	for i in line.size() - 1:
		var step := line[i + 1] - line[i]
		var along := way * Vector3(0, step.y, step.x).normalized()
		var side := way * Vector3.RIGHT
		pen.place = Transform3D(Basis(along, side.cross(along), side), way * Vector3(0, line[i].y, line[i].x))
		pen.slab(PackedVector2Array([Vector2(-0.01, -0.05), Vector2(step.length() + 0.01, -0.05), Vector2(step.length() + 0.01, 0.05), Vector2(-0.01, 0.05)]), -0.018, 0.018, GOLD)

## Mumların fitilleri, avizenin kendi eksenlerinde.
static func wicks() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in POINTS:
		out.append(Basis(Vector3.UP, TAU * (k + 0.5) / POINTS) * Vector3(0, BAND + CANDLE - 0.02, RADIUS))
	return out

## Kapının üstüne asılan yassı taç: ortası başlangıçta, yüzü +Z'ye bakar.
static func door_crown() -> ArrayMesh:
	var pen := LowPoly.new()
	pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	pen.slab(PackedVector2Array([Vector2(-0.24, 0.08), Vector2(-0.31, -0.13), Vector2(-0.15, -0.01), Vector2(0.0, -0.20), Vector2(0.15, -0.01), Vector2(0.31, -0.13), Vector2(0.24, 0.08)]), 0.0, 0.05, GOLD)
	pen.slab(PackedVector2Array([Vector2(-0.27, 0.07), Vector2(0.27, 0.07), Vector2(0.27, 0.17), Vector2(-0.27, 0.17)]), 0.0, 0.075, SHADE)
	for k: int in [-1, 0, 1]:
		pen.ball(Vector3(k * 0.31, 0.03, -0.15 - 0.06 * (1 - absi(k))), 0.036, 6, PEARL)
		pen.ball(Vector3(k * 0.16, 0.07, 0.12), 0.034, 4, JEWELS[k + 1])
	return pen.commit()
