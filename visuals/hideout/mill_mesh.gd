class_name MillMesh
extends RefCounted
## Değirmenin göğe bakan parçaları: kulenin üstündeki ahşap gövde ve kubbe, yan evlerin beşik çatısı, dönen kanatlar.
## Tabanları duvarın tepesindedir (y = 0); renklerini köşelerinde taşırlar.

const PLASTER := Color("e6d6b8")
const BEAM := Color("5c402b")
const CANVAS := Color("f1e7cf")
const PATCHES: Array[Color] = [Color("c9583f"), Color("4f7f8f"), Color("d9a441")]
const SIDES := 8
const DECK := 0.34         # m, balkonun kalınlığı
const DRUM := 3.6          # m, ahşap gövdenin boyu
const DRUM_WIDE := Vector2(5.3, 4.5)   # m, gövdenin alttaki ve üstteki yarıçapı
const DOME := 4.4          # m
const EAVE := 0.75         # m, kubbenin ve çatının saçağı
const ROWS := 6            # kiremit sırası
const SLOPE := 0.72        # beşik çatının eğimi
const SAIL := 6.0          # m, bir kanadın boyu
const SAIL_WIDE := 1.45
const LATH := 0.62         # m, kanadın çıtalarının arası

static func box(pen: LowPoly, low: Vector3, high: Vector3, color: Color) -> void:
	pen.slab(PackedVector2Array([Vector2(low.x, low.z), Vector2(high.x, low.z), Vector2(high.x, high.z), Vector2(low.x, high.z)]), low.y, high.y, color)

## `a`dan `b`ye giden kalas.
static func beam(pen: LowPoly, a: Vector3, b: Vector3, width: float, color := BEAM) -> void:
	var before := pen.place
	var up := (b - a).normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	pen.place = before * Transform3D(Basis(side, up, side.cross(up)), a)
	var half := width / 2.0
	box(pen, Vector3(-half, 0.0, -half), Vector3(half, a.distance_to(b), half), color)
	pen.place = before

## İki yüzü de görünen dörtgen.
static func _sheet(pen: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, back: Color) -> void:
	pen.triangle(a, b, c, color)
	pen.triangle(a, c, d, color)
	pen.triangle(a, c, b, back)
	pen.triangle(a, d, c, back)

## Sekizgenin `k`. köşesi; bir yüzü tam güneye bakar.
static func _corner(k: float, radius: float, y: float) -> Vector3:
	var way := Vector2.RIGHT.rotated(TAU * (k + 0.5) / SIDES)
	return Vector3(way.x * radius, y, way.y * radius)

# ---- Kule ---------------------------------------------------------------------------

## Kulenin tepesi. `half`: duvarın dış yüzünün ortadan uzaklığı.
static func crown(half: float, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var wide := half + 0.55
	box(pen, Vector3(-wide, 0.0, -wide), Vector3(wide, DECK, wide), BEAM.lightened(0.12))
	var posts := ceili(wide * 2.0 / 1.7)
	for side in 4:
		pen.place = Transform3D(Basis(Vector3.UP, PI / 2.0 * side), Vector3.ZERO)
		var line := wide - 0.14
		for i in posts:
			var x := lerpf(-line, line, float(i) / posts)
			box(pen, Vector3(x - 0.07, DECK, line - 0.07), Vector3(x + 0.07, DECK + 1.0, line + 0.07), BEAM)
			# Balkonu taşıyan payandalar.
			beam(pen, Vector3(x, -0.95, half - 0.05), Vector3(x, 0.02, wide - 0.15), 0.16, BEAM.darkened(0.15))
		for y: float in [0.55, 0.98]:
			box(pen, Vector3(-line, DECK + y - 0.05, line - 0.04), Vector3(line, DECK + y + 0.05, line + 0.04), BEAM.lightened(0.06))
	pen.place = Transform3D(Basis(Vector3.UP, PI / SIDES), Vector3.ZERO)
	pen.lathe(PackedVector2Array([Vector2(DRUM_WIDE.y, DECK + DRUM), Vector2(DRUM_WIDE.x, DECK)]), SIDES, PLASTER)
	pen.place = Transform3D.IDENTITY
	for k in SIDES:
		beam(pen, _corner(k, DRUM_WIDE.x, DECK), _corner(k, DRUM_WIDE.y, DECK + DRUM), 0.30)
		for y: float in [0.12, 0.62]:
			var radius := lerpf(DRUM_WIDE.x, DRUM_WIDE.y, y) + 0.02
			beam(pen, _corner(k, radius, DECK + DRUM * y), _corner(k + 1, radius, DECK + DRUM * y), 0.20)
		if k % 2 == 0:
			beam(pen, _corner(k, lerpf(DRUM_WIDE.x, DRUM_WIDE.y, 0.12), DECK + DRUM * 0.12), _corner(k + 1, lerpf(DRUM_WIDE.x, DRUM_WIDE.y, 0.62), DECK + DRUM * 0.62), 0.16)
	_dome(pen, theme)
	return pen.commit()

## Kubbe: sıra sıra kiremit, tepesinde topuz.
static func _dome(pen: LowPoly, theme: CastleTheme) -> void:
	pen.place = Transform3D(Basis(Vector3.UP, PI / SIDES), Vector3(0.0, DECK + DRUM - 0.15, 0.0))
	var reach := DRUM_WIDE.y + EAVE
	pen.lathe(PackedVector2Array([Vector2(reach, 0.0), Vector2(DRUM_WIDE.y * 0.9, 0.12)]), SIDES, theme.roof.darkened(0.6))
	for i in ROWS:
		var low := Vector2(reach * cos(PI / 2.0 * i / ROWS) * (1.0 if i == 0 else 1.05), DOME * pow(float(i) / ROWS, 1.12))
		var high := Vector2(maxf(reach * cos(PI / 2.0 * (i + 1) / ROWS), 0.10), DOME * pow(float(i + 1) / ROWS, 1.12))
		pen.lathe(PackedVector2Array([high, low]), SIDES, theme.roof if i % 2 == 0 else theme.roof_band)
		if i > 0:
			pen.lathe(PackedVector2Array([low, Vector2(low.x * 0.93, low.y)]), SIDES, theme.roof.darkened(0.6))
	pen.ball(Vector3(0.0, DOME + 0.1, 0.0), 0.26, 8, theme.thread)
	pen.place = Transform3D.IDENTITY

## Direğin dibi.
static func crown_top() -> float:
	return DECK + DRUM + DOME

# ---- Yan evler ----------------------------------------------------------------------

## Sırtı Z boyunca uzanan beşik çatı. `size`: evin eni ve boyu; `out`: sol ve sağ saçak, ev kuleye yaslanıyorsa 0.
static func gable(size: Vector2, out: Vector2, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var half := size.x / 2.0
	var ridge := (half + LevelLayout.WALL) * SLOPE + 0.35
	var length := size.y / 2.0 + LevelLayout.WALL + EAVE * 0.7
	for side: int in [-1, 1]:
		var reach := half + (out.x if side < 0 else out.y)
		var rows := ROWS + 1
		for row in rows:
			# Her sıra üsttekinin altına biraz girer, aradan ışık sızmaz.
			var a := maxf(reach * float(row) / rows - 0.14, 0.0)
			var b := reach * float(row + 1) / rows
			var lift := 0.09
			var color := theme.roof if row % 2 == 0 else theme.roof_band
			var high := ridge - a * SLOPE - (0.03 if row > 0 else 0.0)
			var low := ridge - b * SLOPE + lift
			var corners: Array[Vector3] = [Vector3(side * a, high, -length), Vector3(side * b, low, -length), Vector3(side * b, low, length), Vector3(side * a, high, length)]
			if side > 0:
				corners.reverse()
			_sheet(pen, corners[0], corners[1], corners[2], corners[3], color, theme.roof.darkened(0.6))
			for end: float in [-length, length]:
				beam(pen, Vector3(side * a, high - 0.10, end), Vector3(side * b, low - 0.10, end), 0.18)
	box(pen, Vector3(-0.14, ridge - 0.08, -length - 0.05), Vector3(0.14, ridge + 0.12, length + 0.05), theme.roof.darkened(0.35))
	# Alınlıklar; kuleye yaslanan uçları duvarın içinde biter.
	var ends := Vector2(half + minf(out.x, LevelLayout.WALL), half + minf(out.y, LevelLayout.WALL))
	var top := ridge - 0.12
	var face := size.y / 2.0 + LevelLayout.WALL
	for back: bool in [false, true]:
		pen.place = Transform3D(Basis(Vector3.UP, PI if back else 0.0), Vector3.ZERO)
		var left := ends.y if back else ends.x
		var right := ends.x if back else ends.y
		pen.triangle(Vector3(0.0, top, face), Vector3(right, top - right * SLOPE, face), Vector3(-left, top - left * SLOPE, face), PLASTER)
		box(pen, Vector3(-left, -0.05, face - 0.06), Vector3(right, 0.22, face + 0.10), BEAM)
		beam(pen, Vector3(0.0, 0.1, face), Vector3(0.0, top - 0.1, face), 0.22)
		for foot: float in [-left, right]:
			beam(pen, Vector3(foot * 0.55, 0.1, face), Vector3(0.0, top * 0.55, face), 0.18)
	pen.place = Transform3D.IDENTITY
	return pen.commit()

# ---- Kanatlar -----------------------------------------------------------------------

## Dört kanat; Z çevresinde döner, önü +Z'dir. Bezleri yamalıdır.
static func sails() -> ArrayMesh:
	var pen := LowPoly.new()
	for k in 4:
		pen.place = Transform3D(Basis(Vector3.BACK, PI / 2.0 * k) * Basis(Vector3.UP, 0.14), Vector3.ZERO)
		box(pen, Vector3(-0.13, 0.0, -0.13), Vector3(0.13, SAIL, 0.13), BEAM)
		var foot := 1.25
		for x: float in [-0.32, SAIL_WIDE]:
			box(pen, Vector3(x - 0.05, foot, 0.02), Vector3(x + 0.05, SAIL - 0.1, 0.12), BEAM.lightened(0.10))
		var laths := floori((SAIL - 0.1 - foot) / LATH)
		for i in laths + 1:
			var y := foot + i * LATH
			box(pen, Vector3(-0.32, y - 0.04, 0.0), Vector3(SAIL_WIDE, y + 0.04, 0.10), BEAM.lightened(0.10))
		# Bez her kanatta başka yere kadar açılmıştır; toplanan ucu çıtaya sarılır.
		var open: int = laths - [0, 2, 1, 0][k]
		for i in open:
			var y := foot + i * LATH
			var belly := 0.17 + 0.05 * (i % 2)
			var tone := CANVAS.darkened(0.05 * (i % 2))
			var middle := (SAIL_WIDE + 0.12) / 2.0
			_sheet(pen, Vector3(0.12, y + LATH, 0.12), Vector3(middle, y + LATH, belly), Vector3(middle, y, belly), Vector3(0.12, y, 0.12), tone, tone.darkened(0.2))
			_sheet(pen, Vector3(middle, y + LATH, belly), Vector3(SAIL_WIDE, y + LATH, 0.12), Vector3(SAIL_WIDE, y, 0.12), Vector3(middle, y, belly), tone.darkened(0.04), tone.darkened(0.2))
			if i == 1 + k:
				var patch := PATCHES[k % PATCHES.size()]
				_sheet(pen, Vector3(0.45, y + LATH * 0.9, belly + 0.05), Vector3(1.05, y + LATH * 0.8, belly + 0.05), Vector3(1.0, y + 0.02, belly + 0.05), Vector3(0.38, y + 0.10, belly + 0.05), patch, patch.darkened(0.2))
		if open < laths:
			beam(pen, Vector3(0.12, foot + open * LATH + 0.08, 0.16), Vector3(SAIL_WIDE, foot + open * LATH + 0.08, 0.16), 0.20, CANVAS.darkened(0.12))
	pen.place = Transform3D.IDENTITY
	box(pen, Vector3(-0.36, -0.36, -0.22), Vector3(0.36, 0.36, 0.26), BEAM.darkened(0.2))
	pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, 0.26))
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.34), Vector2(0.16, 0.22), Vector2(0.24, 0.0)]), 8, LowPoly.IRON.lightened(0.15))
	return pen.commit()

## Milin duvardan çıktığı yer: kalas yatak ve iki payanda. Duvarın dış yüzü z = 0'dır; kanatlar `reach` kadar öndedir.
static func bearing(reach: float) -> ArrayMesh:
	var pen := LowPoly.new()
	box(pen, Vector3(-0.95, -0.95, -0.05), Vector3(0.95, 0.95, 0.16), BEAM.lightened(0.08))
	box(pen, Vector3(-0.60, -0.60, 0.10), Vector3(0.60, 0.60, 0.34), BEAM.darkened(0.12))
	for x: float in [-0.62, 0.62]:
		beam(pen, Vector3(x, -1.7, 0.05), Vector3(x * 0.4, -0.35, reach * 0.6), 0.17)
	box(pen, Vector3(-0.34, -0.38, reach * 0.42), Vector3(0.34, -0.14, reach * 0.72), BEAM)
	pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	pen.lathe(PackedVector2Array([Vector2(0.16, reach), Vector2(0.16, 0.02 - LevelLayout.WALL * 2.0)]), 8, BEAM.lightened(0.16))
	return pen.commit()
