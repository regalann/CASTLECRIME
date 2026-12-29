class_name WallPegsMesh
extends RefCounted
## Duvara asılan gündelik şeylerin mesh'leri. Başlangıç duvarın dibinin ortası, +Z odaya doğru, z = 0 duvarın yüzü.
## Çalınacak eşyaya benzemesin diye altın, gümüş, çerçeve ve parlak metal yoktur.

const RAIL_Y := 2.12          # m, askı çıtasının ortası
const PEGS: Array[float] = [-0.50, -0.25, 0.0, 0.25, 0.50]
const PEG_OUT := 0.10         # m
const BRICK := 0.08           # m, duvardan çıkan taşların payı; çıtanın takozları bu boşluğu doldurur
const WOOD := Color("8a5a38")
const DARK := Color("5d3b26")
const PAPER := Color("efe6cf")
const INK := Color("4a4258")
const LEAF := Color("6f8f4a")

static func build(kind: WallPegs.Kind, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		WallPegs.Kind.LADLES: _ladles(pen)
		WallPegs.Kind.HERBS: _herbs(pen)
		WallPegs.Kind.HATS: _hats(pen, theme)
		WallPegs.Kind.SHEETS: _sheets(pen, theme)
		WallPegs.Kind.TOOLS: _tools(pen)
		WallPegs.Kind.TROPHY: _trophy(pen, theme)
		WallPegs.Kind.BUNTING: _bunting(pen, theme)
	return pen.commit()

# ---- Kalem --------------------------------------------------------------------------

## Duvara paralel levha. `outline`: (x, y), yukarısı +Y.
static func _board(pen: LowPoly, outline: PackedVector2Array, near: float, far: float, color: Color) -> void:
	var before := pen.place
	pen.place = before * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	var flat := PackedVector2Array()
	for p in outline:
		flat.append(Vector2(p.x, -p.y))
	pen.slab(flat, near, far, color)
	pen.place = before

static func _box(pen: LowPoly, rect: Rect2, near: float, far: float, color: Color) -> void:
	_board(pen, PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), near, far, color)

static func _bar(pen: LowPoly, from: Vector2, to: Vector2, width: float, near: float, far: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * width / 2.0
	_board(pen, PackedVector2Array([from - side, to - side, to + side, from + side]), near, far, color)

static func _at(pen: LowPoly, at: Vector3, tilt: float, draw: Callable) -> void:
	var before := pen.place
	pen.place = before * Transform3D(Basis(Vector3.BACK, tilt), at)
	draw.call()
	pen.place = before

## Çıta, takozları ve kancaları.
static func _rail(pen: LowPoly) -> void:
	_box(pen, Rect2(-0.64, RAIL_Y - 0.055, 1.28, 0.11), 0.0, 0.028, WOOD)
	for x: float in [-0.52, 0.52]:
		_box(pen, Rect2(x - 0.05, RAIL_Y - 0.045, 0.10, 0.09), -BRICK, 0.0, DARK)
	for x in PEGS:
		_box(pen, Rect2(x - 0.014, RAIL_Y - 0.016, 0.028, 0.028), 0.028, PEG_OUT, DARK)
		_box(pen, Rect2(x - 0.018, RAIL_Y - 0.012, 0.036, 0.042), PEG_OUT, PEG_OUT + 0.016, DARK)

## Kancadan sarkan şeyin başladığı yer.
static func _peg(i: int) -> Vector3:
	return Vector3(PEGS[i], RAIL_Y - 0.012, 0.07)

# ---- Mutfak -------------------------------------------------------------------------

static func _ladles(pen: LowPoly) -> void:
	_rail(pen)
	var iron := LowPoly.IRON
	_at(pen, _peg(0), 0.05, func() -> void:
		_bar(pen, Vector2(0, 0.02), Vector2(0, -0.42), 0.022, -0.006, 0.008, iron)
		pen.place = pen.place.translated_local(Vector3(0, -0.44, 0.02))
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.015), Vector2(0.072, 0.03), Vector2(0.066, -0.02), Vector2(0.036, -0.055), Vector2(0.0, -0.062)]), 9, iron))
	_at(pen, _peg(1), -0.04, func() -> void:
		_bar(pen, Vector2(0, 0.02), Vector2(0, -0.30), 0.026, -0.006, 0.010, WOOD)
		_board(pen, LowPoly.disc(Vector2(0, -0.37), 0.062, 10, 0.12, 2.0), -0.008, 0.014, WOOD))
	# Tava: ters asılı, içi karanlık.
	_at(pen, _peg(2), 0.0, func() -> void:
		_bar(pen, Vector2(0, 0.02), Vector2(0, -0.26), 0.030, -0.004, 0.010, DARK)
		_board(pen, LowPoly.disc(Vector2(0, -0.41), 0.158, 14), -0.030, 0.018, iron)
		_board(pen, LowPoly.disc(Vector2(0, -0.41), 0.132, 14), 0.018, 0.021, iron.darkened(0.35)))
	_at(pen, _peg(3), 0.06, func() -> void:
		_bar(pen, Vector2(0, 0.02), Vector2(0, -0.28), 0.024, -0.006, 0.008, WOOD)
		_box(pen, Rect2(-0.055, -0.44, 0.110, 0.17), -0.004, 0.006, iron)
		for x: float in [-0.028, 0.0, 0.028]:
			_box(pen, Rect2(x - 0.006, -0.415, 0.012, 0.11), 0.006, 0.008, iron.darkened(0.45)))
	# Oklava.
	_at(pen, _peg(4), -0.05, func() -> void:
		pen.place = pen.place.translated_local(Vector3(0, 0, 0.0))
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.020, 0.0), Vector2(0.018, -0.07), Vector2(0.046, -0.08), Vector2(0.046, -0.40), Vector2(0.018, -0.41), Vector2(0.020, -0.48), Vector2(0.0, -0.50)]), 8, Color("c08a58")))

# ---- Kiler --------------------------------------------------------------------------

static func _herbs(pen: LowPoly) -> void:
	_rail(pen)
	_at(pen, _peg(0), 0.03, func() -> void: _bunch(pen, LEAF, Color("b48ad0")))
	_at(pen, _peg(2), -0.04, func() -> void: _bunch(pen, Color("5b7d52"), LEAF))
	# Soğan örgüsü.
	_at(pen, _peg(1), 0.0, func() -> void:
		pen.rope(0.52, 0.020)
		for i in 7:
			var side := -1.0 if i % 2 else 1.0
			pen.ball(Vector3(side * 0.034, -0.12 - i * 0.062, 0.014 + 0.012 * (i % 3)), 0.047 + 0.004 * (i % 3), 7, Color("c9803f") if i % 3 else Color("a8567a")))
	# Sucuk dizisi iki kanca arasında sarkar.
	var last := Vector2(PEGS[3], RAIL_Y - 0.01)
	for i in 6:
		var t := (i + 1) / 6.0
		var next := Vector2(lerpf(PEGS[3], PEGS[4], t), RAIL_Y - 0.01 - sin(t * PI) * 0.40)
		_sausage(pen, last, next)
		last = next

static func _bunch(pen: LowPoly, leaves: Color, tips: Color) -> void:
	pen.rope(0.07, 0.014)
	pen.place = pen.place.translated_local(Vector3(0, -0.06, 0))
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.018, -0.01), Vector2(0.016, -0.08)]), 6, LEAF.darkened(0.2))
	pen.lathe(PackedVector2Array([Vector2(0.026, -0.05), Vector2(0.026, -0.072)]), 6, LowPoly.ROPE)
	for i in 7:
		var lean := (i - 3) * 0.13
		var way := Vector2.DOWN.rotated(lean) * Vector2(1.0, -1.0)
		var long := 0.36 - absf(lean) * 0.20
		var root := Vector2(0, -0.07)
		var z := 0.018 * ((i * 2) % 3 - 1)
		_bar(pen, root, root + way * long * 0.8, 0.010, z, z + 0.008, leaves.darkened(0.2))
		for k in 3:
			var at := root + way * long * (0.45 + 0.25 * k)
			_board(pen, LowPoly.disc(at, 0.030 - 0.003 * k, 6, 0.2, 2.0), z - 0.002, z + 0.012 + 0.004 * k, tips if k == 2 else leaves)

static func _sausage(pen: LowPoly, from: Vector2, to: Vector2) -> void:
	var before := pen.place
	var way := to - from
	pen.place = before * Transform3D(Basis(Vector3.BACK, way.angle() + PI / 2.0), Vector3(from.x, from.y, 0.075))
	var long := way.length()
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.024, -long * 0.16), Vector2(0.030, -long * 0.5), Vector2(0.024, -long * 0.84), Vector2(0.0, -long)]), 7, Color("9c4a3c"))
	pen.place = before

# ---- Girişler ve yatak odaları ------------------------------------------------------

static func _hats(pen: LowPoly, theme: CastleTheme) -> void:
	_rail(pen)
	var cloth := soft(theme.cloth)
	# Atkı: kancaya dolanmış, iki ucu ayrı boyda.
	_at(pen, _peg(0), 0.0, func() -> void:
		_box(pen, Rect2(-0.055, -0.07, 0.11, 0.10), -0.03, 0.035, cloth)
		for end: Array in [[-0.030, 0.62, 0.05], [0.034, 0.44, -0.04]]:
			var x: float = end[0]
			var foot := Vector2(x + float(end[2]) * 0.6, -float(end[1]))
			_bar(pen, Vector2(x, -0.05), foot, 0.088, -0.016, 0.012, cloth)
			for k in 2:
				var at := Vector2(x, -0.05).lerp(foot, 0.74 + 0.14 * k)
				_bar(pen, at, at.lerp(foot, 0.3), 0.092, -0.018, 0.015, theme.thread)
			for k in 4:
				var x0 := foot.x + (k - 1.5) * 0.024
				_bar(pen, Vector2(x0, foot.y), Vector2(x0, foot.y - 0.045), 0.008, -0.004, 0.004, theme.thread))
	# Geniş kenarlı şapka, tepesi odaya bakar.
	var before := pen.place
	pen.place = before * Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.28), _peg(1) + Vector3(0.05, -0.06, 0.03))
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.135), Vector2(0.058, 0.128), Vector2(0.088, 0.02)]), 10, Color("7c5a3c"))
	pen.lathe(PackedVector2Array([Vector2(0.091, 0.050), Vector2(0.094, 0.014)]), 10, cloth)
	pen.lathe(PackedVector2Array([Vector2(0.086, 0.016), Vector2(0.185, -0.004), Vector2(0.182, -0.012), Vector2(0.0, 0.004)]), 12, Color("7c5a3c"))
	pen.place = before
	# Kapalı şemsiye.
	_at(pen, _peg(3), -0.03, func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.013, 0.01), Vector2(0.013, -0.12), Vector2(0.040, -0.14), Vector2(0.052, -0.24), Vector2(0.014, -0.66), Vector2(0.006, -0.72), Vector2(0.0, -0.73)]), 8, cloth.darkened(0.15))
		pen.lathe(PackedVector2Array([Vector2(0.055, -0.225), Vector2(0.054, -0.262)]), 8, theme.thread))
	# Ponponlu uyku külahı.
	_at(pen, _peg(4), 0.10, func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.03), Vector2(0.030, -0.06), Vector2(0.070, -0.22), Vector2(0.084, -0.26), Vector2(0.0, -0.25)]), 9, PAPER.lerp(cloth, 0.35))
		pen.lathe(PackedVector2Array([Vector2(0.090, -0.235), Vector2(0.094, -0.285), Vector2(0.0, -0.28)]), 9, PAPER)
		pen.ball(Vector3(-0.035, -0.045, 0.062), 0.036, 7, theme.thread))

## Bayrağı simsiyah olan şatoda da kumaşın kıvrımı seçilsin.
static func soft(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * 0.85, clampf(color.v, 0.38, 0.72))

# ---- Pano ---------------------------------------------------------------------------

const PANE := Rect2(-0.66, 1.74, 1.32, 0.80)

static func _sheets(pen: LowPoly, theme: CastleTheme) -> void:
	_box(pen, PANE, -BRICK, 0.016, Color("b98f5e"))
	for edge: Rect2 in [Rect2(-0.69, 1.71, 1.38, 0.05), Rect2(-0.69, 2.52, 1.38, 0.05), Rect2(-0.69, 1.76, 0.05, 0.76), Rect2(0.64, 1.76, 0.05, 0.76)]:
		_box(pen, edge, -BRICK, 0.034, DARK)
	var pins: Array[Color] = [soft(theme.cloth), theme.thread, Color("c8553d")]
	# Boy boy adamlar: ev sahibi kimin büyüdüğünü çizmeye çalışmış.
	_sheet(pen, Vector2(-0.38, 2.16), Vector2(0.40, 0.52), 0.05, pins[0], func() -> void:
		_figure(pen, Vector2(-0.10, -0.17), 0.12)
		_figure(pen, Vector2(0.06, -0.17), 0.30)
		_bar(pen, Vector2(-0.10, 0.02), Vector2(-0.10, 0.12), 0.012, 0.004, 0.006, Color("c8553d"))
		_board(pen, PackedVector2Array([Vector2(-0.13, 0.11), Vector2(-0.07, 0.11), Vector2(-0.10, 0.16)]), 0.004, 0.006, Color("c8553d")))
	_sheet(pen, Vector2(0.06, 2.26), Vector2(0.32, 0.38), -0.07, pins[1], func() -> void: _lines(pen, 6, 0.24))
	# Ganimet torbasının üstü çizili.
	_sheet(pen, Vector2(0.42, 2.10), Vector2(0.30, 0.36), 0.04, pins[2], func() -> void:
		_board(pen, LowPoly.disc(Vector2(0, -0.045), 0.072, 9, 0.10, 2.0), 0.004, 0.006, INK)
		_board(pen, PackedVector2Array([Vector2(-0.042, 0.055), Vector2(0.042, 0.055), Vector2(0.018, 0.015), Vector2(-0.018, 0.015)]), 0.004, 0.006, INK)
		for way: float in [-1.0, 1.0]:
			_bar(pen, Vector2(-0.10 * way, -0.13), Vector2(0.10 * way, 0.09), 0.018, 0.006, 0.008, Color("c8553d")))
	_sheet(pen, Vector2(0.03, 1.91), Vector2(0.28, 0.20), 0.09, pins[0], func() -> void: _lines(pen, 2, 0.18))

static func _sheet(pen: LowPoly, at: Vector2, size: Vector2, tilt: float, pin: Color, draw: Callable) -> void:
	_at(pen, Vector3(at.x, at.y, 0.018), tilt, func() -> void:
		_box(pen, Rect2(-size / 2.0, size), 0.0, 0.004, PAPER)
		draw.call()
		_board(pen, LowPoly.disc(Vector2(0, size.y / 2.0 - 0.032), 0.017, 7), 0.004, 0.022, pin))

static func _lines(pen: LowPoly, count: int, wide: float) -> void:
	for i in count:
		var y := (count - 1) * 0.024 - i * 0.048 - 0.015
		var short := wide * (0.62 if i == count - 1 else 1.0 - 0.06 * (i % 3))
		_box(pen, Rect2(-wide / 2.0, y - 0.006, short, 0.012), 0.004, 0.005, INK)

static func _figure(pen: LowPoly, foot: Vector2, tall: float) -> void:
	var hip := foot + Vector2(0, tall * 0.38)
	var neck := foot + Vector2(0, tall * 0.72)
	var w := 0.010
	_bar(pen, foot - Vector2(tall * 0.14, 0), hip, w, 0.004, 0.006, INK)
	_bar(pen, foot + Vector2(tall * 0.14, 0), hip, w, 0.004, 0.006, INK)
	_bar(pen, hip, neck, w, 0.004, 0.006, INK)
	_bar(pen, neck - Vector2(tall * 0.17, tall * 0.14), neck + Vector2(tall * 0.17, -tall * 0.02), w, 0.004, 0.006, INK)
	_board(pen, LowPoly.disc(foot + Vector2(0, tall * 0.86), tall * 0.13, 8), 0.004, 0.006, INK)

# ---- Aletler ------------------------------------------------------------------------

static func _tools(pen: LowPoly) -> void:
	_rail(pen)
	# İp kangalı.
	for ring in 3:
		var radius := 0.150 - ring * 0.014
		_loop(pen, Vector3(PEGS[0], RAIL_Y - 0.02 - radius * 1.25, 0.045 + ring * 0.018), radius, 0.021, LowPoly.ROPE.lightened(0.07 * ring))
	# El testeresi.
	_at(pen, _peg(2), 0.0, func() -> void:
		_board(pen, PackedVector2Array([Vector2(-0.055, -0.11), Vector2(0.055, -0.11), Vector2(0.026, -0.60), Vector2(-0.030, -0.60)]), -0.003, 0.004, LowPoly.IRON.lightened(0.18))
		for i in 9:
			var y := -0.13 - i * 0.05
			var x := lerpf(0.055, 0.028, i / 9.0)
			_board(pen, PackedVector2Array([Vector2(x - 0.004, y), Vector2(x + 0.013, y - 0.025), Vector2(x - 0.006, y - 0.05)]), -0.003, 0.004, LowPoly.IRON.lightened(0.18))
		_box(pen, Rect2(-0.062, -0.13, 0.124, 0.05), -0.016, 0.018, WOOD)
		_box(pen, Rect2(-0.062, -0.01, 0.124, 0.035), -0.016, 0.018, WOOD)
		for x: float in [-0.062, 0.034]:
			_box(pen, Rect2(x, -0.10, 0.028, 0.11), -0.016, 0.018, WOOD))
	# Nal ve çekiç.
	var shoe := PackedVector2Array()
	for i in 11:
		shoe.append(Vector2(0, 0.098).rotated(lerpf(-2.45, 2.45, i / 10.0)) * Vector2(0.86, 1.0))
	for i in 11:
		shoe.append(Vector2(0, 0.062).rotated(lerpf(2.45, -2.45, i / 10.0)) * Vector2(0.82, 1.0))
	_at(pen, _peg(3) + Vector3(0, -0.06, -0.01), 0.08, func() -> void: _board(pen, shoe, -0.008, 0.012, LowPoly.IRON))
	_at(pen, _peg(4), -0.04, func() -> void:
		_bar(pen, Vector2(0, -0.03), Vector2(0, -0.44), 0.032, -0.014, 0.014, WOOD)
		_board(pen, PackedVector2Array([Vector2(-0.082, -0.055), Vector2(0.070, -0.050), Vector2(0.070, 0.010), Vector2(-0.082, 0.004)]), -0.026, 0.026, LowPoly.IRON))

static func _loop(pen: LowPoly, at: Vector3, radius: float, thick: float, color: Color) -> void:
	var outer := LowPoly.disc(Vector2(at.x, 0.0), radius, 14)
	var inner := LowPoly.disc(Vector2(at.x, 0.0), radius - thick, 14)
	for i in 14:
		var k := (i + 1) % 14
		var part := PackedVector2Array([outer[i], outer[k], inner[k], inner[i]])
		for p in part.size():
			part[p] = Vector2(part[p].x, part[p].y * 1.25 + at.y)
		_board(pen, part, at.z - 0.009, at.z + 0.009, color)

# ---- Av hatırası --------------------------------------------------------------------

static func _trophy(pen: LowPoly, theme: CastleTheme) -> void:
	if theme.hanging in [CastleTheme.Hanging.FISH, CastleTheme.Hanging.FLOATS]:
		_big_fish(pen, theme)
		return
	var plaque := PackedVector2Array([Vector2(-0.19, 2.34), Vector2(0.0, 2.40), Vector2(0.19, 2.34), Vector2(0.20, 2.08), Vector2(0.11, 1.90), Vector2(0.0, 1.83), Vector2(-0.11, 1.90), Vector2(-0.20, 2.08)])
	_board(pen, plaque, -BRICK, 0.030, DARK)
	var inner := PackedVector2Array()
	for p in plaque:
		inner.append((p - Vector2(0, 2.12)) * 0.80 + Vector2(0, 2.12))
	_board(pen, inner, 0.030, 0.042, WOOD)
	var horn := Color("d9cba8")
	for side: float in [-1.0, 1.0]:
		var path: Array[Vector2] = [Vector2(0.035, 2.16), Vector2(0.17, 2.24), Vector2(0.33, 2.38), Vector2(0.38, 2.60), Vector2(0.33, 2.78)]
		for i in path.size() - 1:
			_bar(pen, path[i] * Vector2(side, 1), path[i + 1] * Vector2(side, 1), 0.052 - i * 0.008, 0.045, 0.082, horn)
		for tine: Array in [[Vector2(0.17, 2.24), Vector2(0.16, 2.42)], [Vector2(0.33, 2.38), Vector2(0.24, 2.58)], [Vector2(0.38, 2.60), Vector2(0.50, 2.74)]]:
			_bar(pen, (tine[0] as Vector2) * Vector2(side, 1), (tine[1] as Vector2) * Vector2(side, 1), 0.026, 0.050, 0.076, horn)
	# Boynuza atılmış bir atkı.
	var cloth := soft(theme.cloth)
	_bar(pen, Vector2(0.27, 2.36), Vector2(0.36, 2.44), 0.09, 0.035, 0.095, cloth)
	_bar(pen, Vector2(0.30, 2.38), Vector2(0.33, 1.98), 0.085, 0.078, 0.096, cloth)
	_bar(pen, Vector2(0.327, 2.06), Vector2(0.33, 2.015), 0.089, 0.076, 0.099, theme.thread)

## Levhaya çakılmış, kendine şaşan balık.
static func _big_fish(pen: LowPoly, theme: CastleTheme) -> void:
	var plate := PackedVector2Array()
	for p in LowPoly.disc(Vector2.ZERO, 1.0, 18):
		plate.append(p * Vector2(0.56, 0.25) + Vector2(0, 2.12))
	_board(pen, plate, -BRICK, 0.030, DARK)
	var body := PackedVector2Array([Vector2(-0.44, 2.13), Vector2(-0.36, 2.20), Vector2(-0.16, 2.27), Vector2(0.10, 2.24), Vector2(0.30, 2.15), Vector2(0.30, 2.10), Vector2(0.10, 2.02), Vector2(-0.16, 1.98), Vector2(-0.36, 2.04), Vector2(-0.38, 2.10)])
	var scales := Color("6f93a8")
	_board(pen, body, 0.030, 0.095, scales)
	_board(pen, PackedVector2Array([Vector2(-0.34, 2.05), Vector2(-0.16, 2.0), Vector2(0.10, 2.04), Vector2(0.28, 2.105), Vector2(0.0, 2.08), Vector2(-0.22, 2.07)]), 0.095, 0.101, scales.lightened(0.4))
	_board(pen, PackedVector2Array([Vector2(0.27, 2.12), Vector2(0.46, 2.28), Vector2(0.41, 2.12), Vector2(0.46, 1.97)]), 0.040, 0.080, scales.darkened(0.2))
	_board(pen, PackedVector2Array([Vector2(-0.18, 2.26), Vector2(-0.02, 2.36), Vector2(0.10, 2.24)]), 0.045, 0.075, scales.darkened(0.2))
	_board(pen, PackedVector2Array([Vector2(-0.10, 2.10), Vector2(0.06, 2.12), Vector2(0.03, 2.04)]), 0.095, 0.112, scales.darkened(0.25))
	_board(pen, LowPoly.disc(Vector2(-0.29, 2.165), 0.036, 10), 0.095, 0.108, PAPER)
	_board(pen, LowPoly.disc(Vector2(-0.283, 2.168), 0.017, 8), 0.108, 0.112, INK)
	_box(pen, Rect2(-0.10, 1.895, 0.20, 0.04), 0.030, 0.036, theme.thread)

# ---- Çocuk odası --------------------------------------------------------------------

static func _bunting(pen: LowPoly, theme: CastleTheme) -> void:
	var colors: Array[Color] = [soft(theme.cloth), theme.thread, theme.petals[0], theme.petals[theme.petals.size() - 1]]
	const HALF := 1.08
	const FLAGS := 9
	var last := Vector2(-HALF, 2.72)
	for x: float in [-HALF, HALF]:
		_board(pen, LowPoly.disc(Vector2(x, 2.72), 0.022, 7), -BRICK, 0.05, DARK)
	for i in FLAGS:
		var t := (i + 1.0) / FLAGS
		var next := Vector2(lerpf(-HALF, HALF, t), 2.72 - sin(t * PI) * 0.30)
		_bar(pen, last, next, 0.012, 0.020, 0.030, LowPoly.ROPE)
		var a := last.lerp(next, 0.12)
		var b := last.lerp(next, 0.88)
		_board(pen, PackedVector2Array([a, b, (a + b) / 2.0 - Vector2(0, 0.27)]), 0.022, 0.028, colors[i % colors.size()])
		last = next
