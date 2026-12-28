class_name MouseHouseMesh
extends RefCounted
## Fare evinin parçaları (m). Başlangıç noktası süpürgeliğin dibidir: +Z odaya, +Y yukarı bakar.

const DOOR := Vector2(0.062, 0.155)      # kapının yarı eni ve boyu
const WINDOW := Vector3(0.19, 0.108, 0.0)
const LAMP := Vector3(0.0, 0.205, 0.045)
const CHIMNEY := Vector3(0.24, 0.375, -0.07)   # bacanın ağzı
const DARK := Color("2a1a18")
const WOOD := Color("7a5236")
const STONE := Color("b9ac98")
const WARM := Color("ffb950")
const FUR := Color("9a8478")
const PINK := Color("f2a0a6")

## Duvara yapışık ve önünde duran her şey; ışığı yanan yerler `glow`'dadır.
static func house(petals: Array[Color]) -> ArrayMesh:
	var pen := LowPoly.new()
	_on_wall(pen, Vector3.ZERO)
	pen.slab(_arch(DOOR, 1.0), -0.01, 0.002, DARK)
	pen.slab(LowPoly.disc(Vector2(-WINDOW.x, WINDOW.y), 0.045, 10), -0.01, 0.002, DARK)
	# Kapının taş kemeri, pencerenin çerçevesi ve çıtası
	_trim(pen, _arch(DOOR, 1.16), 0.026, 0.016, STONE, false)
	_trim(pen, LowPoly.disc(Vector2(-WINDOW.x, WINDOW.y), 0.047, 10), 0.014, 0.012, WOOD, true)
	pen.strip(Vector2(-WINDOW.x, WINDOW.y - 0.042), Vector2(-WINDOW.x, WINDOW.y + 0.042), 0.008, 0.0, 0.009, WOOD)
	pen.strip(Vector2(-WINDOW.x - 0.042, WINDOW.y), Vector2(-WINDOW.x + 0.042, WINDOW.y), 0.008, 0.0, 0.009, WOOD)
	pen.place = Transform3D.IDENTITY
	_box(pen, Vector3(0, 0.006, 0.03), Vector3(0.18, 0.012, 0.06), STONE)
	# Paspas ve taş yol
	_box(pen, Vector3(0, 0.004, 0.115), Vector3(0.13, 0.008, 0.07), Color("b8483e"))
	for x: float in [-0.045, 0.045]:
		_box(pen, Vector3(x, 0.005, 0.115), Vector3(0.012, 0.008, 0.07), Color("f3e2c0"))
	for i in 5:
		pen.slab(LowPoly.disc(Vector2(sin(i * 2.4) * 0.03, 0.19 + i * 0.062), 0.024 - i * 0.002, 6, 0.1), 0.0, 0.005, STONE.darkened(0.12 * (i % 2)))
	# Pencerenin önünde çiçeklik
	_box(pen, WINDOW + Vector3(0, -0.066, 0.016), Vector3(0.10, 0.022, 0.032), WOOD.lightened(0.15))
	for i in 3:
		var at := WINDOW + Vector3((i - 1) * 0.03, -0.055, 0.018)
		pen.ball(at + Vector3(0, 0.012, 0), 0.011, 5, Color("5c9a4a"))
		pen.ball(at + Vector3(0, 0.027, 0.003), 0.010, 5, petals[i % petals.size()])
	# Kapının üstünde fener kolu; eğimli süpürgeliğin üstünde baca
	_box(pen, LAMP + Vector3(0, 0.014, -0.022), Vector3(0.006, 0.006, 0.05), LowPoly.IRON)
	_box(pen, CHIMNEY - Vector3(0, 0.09, 0), Vector3(0.05, 0.16, 0.05), Color("a5523f"))
	_box(pen, CHIMNEY - Vector3(0, 0.008, 0), Vector3(0.066, 0.016, 0.066), Color("7c3a30"))
	# Posta kutusu
	_box(pen, Vector3(-0.15, 0.045, 0.13), Vector3(0.010, 0.09, 0.010), WOOD)
	_box(pen, Vector3(-0.15, 0.105, 0.135), Vector3(0.04, 0.035, 0.06), Color("4a78b0"))
	_box(pen, Vector3(-0.127, 0.128, 0.115), Vector3(0.004, 0.04, 0.008), Color("e0483c"))
	_box(pen, Vector3(-0.127, 0.142, 0.126), Vector3(0.004, 0.014, 0.022), Color("e0483c"))
	_laundry(pen)
	# Tabakta peynir
	pen.place = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.40, 0.0, 0.13))
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.062, 10), 0.0, 0.007, Color("e8e2d6"))
	pen.slab(PackedVector2Array([Vector2(-0.045, -0.022), Vector2(0.045, 0.0), Vector2(-0.045, 0.022)]), 0.007, 0.05, Color("ffd24a"))
	for hole: Vector3 in [Vector3(-0.02, 0.034, 0.016), Vector3(0.008, 0.022, 0.009), Vector3(-0.046, 0.026, 0.004)]:
		pen.ball(hole, 0.007, 5, Color("d9962a"))
	return pen.commit()

## İçeriden vuran ışık: kapı ağzı, pencere, fener.
static func glow() -> ArrayMesh:
	var pen := LowPoly.new()
	_on_wall(pen, Vector3.ZERO)
	pen.slab(_arch(DOOR, 0.96), 0.0, 0.003, WARM)
	pen.slab(LowPoly.disc(Vector2(-WINDOW.x, WINDOW.y), 0.042, 10), 0.0, 0.003, WARM)
	pen.place = Transform3D.IDENTITY
	pen.ball(LAMP, 0.017, 6, Color("ffe08a"))
	return pen.commit()

## Menteşesi başlangıç noktasında, sağa doğru uzanan kapı kanadı.
static func door(color: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	_on_wall(pen, Vector3(DOOR.x, 0, 0))
	pen.slab(_arch(DOOR, 0.97), 0.0, 0.010, color)
	for y: float in [0.04, 0.115]:
		pen.strip(Vector2(-DOOR.x * 0.85, y), Vector2(DOOR.x * 0.85, y), 0.010, 0.0, 0.013, color.darkened(0.35))
	pen.place = Transform3D.IDENTITY
	pen.ball(Vector3(DOOR.x * 1.7, 0.075, 0.014), 0.008, 6, Color("ffd24a"))
	return pen.commit()

## Ayakları başlangıç noktasında duran, +Z'ye bakan fare: çizgili kazağı ve göz maskesiyle o da hırsızdır.
static func mouse() -> ArrayMesh:
	var pen := LowPoly.new()
	var red := Color("d8433f")
	var bands: Array[Vector2] = [Vector2(0.0, 0.080), Vector2(0.021, 0.076), Vector2(0.030, 0.062), Vector2(0.036, 0.047), Vector2(0.038, 0.032), Vector2(0.034, 0.016), Vector2(0.0, 0.008)]
	for i in bands.size() - 1:
		pen.lathe(PackedVector2Array([bands[i], bands[i + 1]]), 9, FUR if i == bands.size() - 2 else (red if i % 2 else Color("f3ead8")))
	for side: float in [-1.0, 1.0]:
		pen.ball(Vector3(side * 0.018, 0.007, 0.012), 0.012, 6, PINK)
		pen.place = Transform3D(Basis(Vector3.UP, side * -0.35) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.031, 0.140, -0.002))
		pen.slab(LowPoly.disc(Vector2.ZERO, 0.025, 9), -0.004, 0.0, FUR)
		pen.slab(LowPoly.disc(Vector2.ZERO, 0.017, 8), 0.0, 0.003, PINK)
		pen.place = Transform3D.IDENTITY
		pen.ball(Vector3(side * 0.013, 0.113, 0.031), 0.0085, 6, Color.WHITE)
		pen.ball(Vector3(side * 0.012, 0.113, 0.038), 0.0045, 5, Color("15121c"))
	pen.ball(Vector3(0, 0.106, 0.004), 0.034, 9, FUR)
	pen.ball(Vector3(0, 0.097, 0.034), 0.016, 7, FUR.lightened(0.2))
	pen.ball(Vector3(0, 0.101, 0.049), 0.007, 6, PINK.darkened(0.1))
	pen.lathe(PackedVector2Array([Vector2(0.0335, 0.121), Vector2(0.0355, 0.113), Vector2(0.0345, 0.105)]), 9, Color("211c2b"))
	pen.place = Transform3D(Basis.IDENTITY, Vector3(0, 0.014, -0.034))
	for i in 5:
		pen.strip(Vector2(sin(i * 0.9) * 0.012, -i * 0.017), Vector2(sin((i + 1) * 0.9) * 0.012, -(i + 1) * 0.017), 0.007 - i * 0.001, i * i * 0.0012, i * i * 0.0012 + 0.006, PINK)
	return pen.commit()

## Omzundan (başlangıç noktası) +Y'ye uzanan kol.
static func arm() -> ArrayMesh:
	var pen := LowPoly.new()
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.036), Vector2(0.008, 0.034), Vector2(0.010, 0.0), Vector2(0.0, -0.004)]), 6, Color("f3ead8"))
	pen.ball(Vector3(0, 0.041, 0), 0.011, 6, PINK)
	return pen.commit()

## İki kibrit arasında kurutulan minik hırsız kazakları.
static func _laundry(pen: LowPoly) -> void:
	var ends: Array[Vector3] = [Vector3(-0.27, 0.0, 0.10), Vector3(-0.62, 0.0, 0.13)]
	for foot in ends:
		_box(pen, foot + Vector3(0, 0.085, 0), Vector3(0.010, 0.17, 0.010), Color("e2c48c"))
		pen.ball(foot + Vector3(0, 0.176, 0), 0.011, 6, Color("c23b32"))
	const PARTS := 8
	var hangs: Array[Vector3] = []
	for i in PARTS + 1:
		var k := float(i) / PARTS
		hangs.append(ends[0].lerp(ends[1], k) + Vector3(0, 0.162 - 0.024 * sin(PI * k), 0))
	for i in PARTS:
		var middle := (hangs[i] + hangs[i + 1]) / 2.0
		var way := hangs[i + 1] - hangs[i]
		pen.place = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), middle)
		pen.lathe(PackedVector2Array([Vector2(0.0025, way.length() / 2.0), Vector2(0.0025, -way.length() / 2.0)]), 4, LowPoly.ROPE)
	for i in 3:
		var at := hangs[2 + i * 2]
		pen.place = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP).rotated(Vector3.UP, 0.09), at + Vector3(0, -0.062, 0))
		var color: Color = ThiefView.COLORS[[0, 1, 3][i]]
		pen.slab(PackedVector2Array([Vector2(-0.022, 0.0), Vector2(0.022, 0.0), Vector2(0.022, 0.034), Vector2(0.040, 0.026), Vector2(0.044, 0.040), Vector2(0.024, 0.062), Vector2(-0.024, 0.062), Vector2(-0.044, 0.040), Vector2(-0.040, 0.026), Vector2(-0.022, 0.034)]), -0.004, 0.004, Color("f3ead8"))
		for y: float in [0.006, 0.026, 0.046]:
			pen.strip(Vector2(-0.022, y), Vector2(0.022, y), 0.010, -0.0052, 0.0052, color)
	pen.place = Transform3D.IDENTITY

## Duvarın yüzüne çizim: levhanın (x, z) noktası duvarda (-x, y) olur, kalınlığı odaya bakar.
static func _on_wall(pen: LowPoly, at: Vector3) -> void:
	pen.place = Transform3D(Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP), at)

static func _arch(half: Vector2, grown: float) -> PackedVector2Array:
	var wide := half.x * grown
	var tall := half.y + half.x * (grown - 1.0)
	var out := PackedVector2Array([Vector2(wide, 0.0)])
	for i in 7:
		out.append(Vector2(0.0, tall - wide) + Vector2.RIGHT.rotated(PI * i / 6.0) * wide)
	out.append(Vector2(-wide, 0.0))
	return out

static func _trim(pen: LowPoly, path: PackedVector2Array, width: float, high: float, color: Color, closed: bool) -> void:
	for i in path.size() - (0 if closed else 1):
		pen.strip(path[i], path[(i + 1) % path.size()], width, 0.0, high * (1.0 if i % 2 else 0.8), color.darkened(0.10 * (i % 2)))

static func _box(pen: LowPoly, at: Vector3, size: Vector3, color: Color) -> void:
	var before := pen.place
	pen.place = before.translated_local(at)
	var half := size / 2.0
	pen.slab(PackedVector2Array([Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)]), -half.y, half.y, color)
	pen.place = before
