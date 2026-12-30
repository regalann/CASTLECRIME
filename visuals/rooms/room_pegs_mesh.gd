class_name RoomPegsMesh
extends RefCounted
## Tek bir işi olan odaların duvarındakiler: makyaj aynası, peruklar, harita, peynir rafı, huş dalı, tören
## şapkaları, kristaller. Ölçüleri `WallPegsMesh`inkiyle aynıdır: başlangıç duvarın dibi, +Z odaya doğru.

const RAIL_Y := WallPegsMesh.RAIL_Y
const WOOD := WallPegsMesh.WOOD
const DARK := WallPegsMesh.DARK
const PAPER := WallPegsMesh.PAPER
const INK := WallPegsMesh.INK
const BRICK := WallPegsMesh.BRICK
## Makyaj aynasının camı (m) ve ortası. Yüksekte asılıdır; karşısındaki yüzünü görsün diye öne eğilir.
const GLASS := Vector2(0.72, 0.70)
const GLASS_AT := Vector3(0.0, 2.13, 0.042)
const GLASS_LEAN := 0.16    # radyan
const GLASS_FOOT := Vector3(0.0, 1.66, 0.0)

static func draw(pen: LowPoly, kind: WallPegs.Kind, theme: CastleTheme) -> void:
	match kind:
		WallPegs.Kind.MIRROR: _mirror(pen)
		WallPegs.Kind.WIGS: _wigs(pen, theme)
		WallPegs.Kind.MAPS: _map(pen, theme)
		WallPegs.Kind.CHEESES: _cheeses(pen)
		WallPegs.Kind.WHISKS: _whisks(pen, theme)
		WallPegs.Kind.BUSBIES: _busbies(pen, theme)
		WallPegs.Kind.CRYSTALS: _crystals(pen, theme)
		WallPegs.Kind.CUPS: _cups(pen, theme)

## Duvara çakılı raf ve iki payandası.
static func _shelf(pen: LowPoly, y: float, half: float, deep: float) -> void:
	pen.box(Rect2(-half, y - 0.036, half * 2.0, 0.036), -BRICK, deep, WOOD)
	for x: float in [-half + 0.14, half - 0.14]:
		pen.box(Rect2(x - 0.018, y - 0.15, 0.036, 0.115), -BRICK, deep * 0.55, DARK)

static func _stand(pen: LowPoly, at: Vector3, draw_it: Callable) -> void:
	var before := pen.place
	pen.place = before.translated_local(at)
	draw_it.call()
	pen.place = before

## Makyaj aynasının dibinden öne eğilmesi.
static func leaning() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, GLASS_LEAN), GLASS_FOOT).translated_local(-GLASS_FOOT)

## Çevresi ampullü ayna, altında pudra kutusu ve fırça duran raf. Yansıtan camını `WallPegs` üstüne takar.
static func _mirror(pen: LowPoly) -> void:
	for x: float in [-0.34, 0.34]:
		pen.box(Rect2(x - 0.02, 2.38, 0.04, 0.04), -BRICK, 0.12, WOOD)
	var before := pen.place
	pen.place = before * leaning()
	pen.box(Rect2(-0.50, 1.66, 1.0, 0.92), -0.010, 0.030, DARK)
	pen.box(Rect2(GLASS_AT.x - GLASS.x / 2.0, GLASS_AT.y - GLASS.y / 2.0, GLASS.x, GLASS.y), 0.030, 0.036, Color("9db8c8"))
	for i in 4:
		for side: float in [-1.0, 1.0]:
			pen.ball(Vector3(side * 0.43, 1.84 + i * 0.195, 0.055), 0.040, 7, Color("ffe6a8"))
	for x: float in [-0.21, 0.0, 0.21]:
		pen.ball(Vector3(x, 2.53, 0.055), 0.040, 7, Color("ffe6a8"))
	pen.place = before
	_shelf(pen, 1.62, 0.54, 0.17)
	_stand(pen, Vector3(-0.28, 1.62, 0.09), func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.075), Vector2(0.062, 0.066), Vector2(0.066, 0.0)]), 10, Color("d98fa6"))
		pen.ball(Vector3(0, 0.10, 0), 0.042, 7, Color("f6e4ea")))
	_stand(pen, Vector3(0.10, 1.62, 0.09), func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.040, 0.10), Vector2(0.034, 0.0)]), 9, Color("7fa8b8"))
		for i in 3:
			var lean := (i - 1) * 0.35
			pen.bar(Vector2((i - 1) * 0.012, 0.08), Vector2((i - 1) * 0.012, 0.08) + Vector2(sin(lean), cos(lean)) * 0.12, 0.011, -0.005, 0.005, WOOD)
			pen.board(LowPoly.disc(Vector2((i - 1) * 0.012, 0.08) + Vector2(sin(lean), cos(lean)) * 0.145, 0.022, 7), -0.012, 0.012, Color("c25a4c")))
	_stand(pen, Vector3(0.34, 1.62, 0.09), func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.016, 0.118), Vector2(0.020, 0.075), Vector2(0.026, 0.070), Vector2(0.026, 0.0)]), 8, Color("b5404a")))

## Tahta başlarda üç peruk: pudralı bukleler, kızıl kıvırcık, kule gibi topuz.
static func _wigs(pen: LowPoly, theme: CastleTheme) -> void:
	const SHELF := 1.72
	_shelf(pen, SHELF, 0.66, 0.24)
	for i in 3:
		var before := pen.place
		pen.place = before.translated_local(Vector3((i - 1) * 0.42, SHELF, 0.13))
		pen.lathe(PackedVector2Array([Vector2(0.036, 0.10), Vector2(0.036, 0.02), Vector2(0.075, 0.0)]), 8, DARK)
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.34), Vector2(0.070, 0.32), Vector2(0.092, 0.24), Vector2(0.070, 0.14), Vector2(0.036, 0.09)]), 9, Color("d8a878"))
		match i:
			0: _powdered(pen, WallPegsMesh.soft(theme.cloth))
			1: _curly(pen)
			2: _tower(pen, theme.thread)
		pen.place = before

static func _powdered(pen: LowPoly, bow: Color) -> void:
	var powder := Color("efe9e2")
	pen.ball(Vector3(0, 0.31, -0.015), 0.108, 9, powder)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			pen.ball(Vector3(side * (0.105 - k * 0.006), 0.27 - k * 0.075, 0.0), 0.046, 7, powder.darkened(0.05 * k))
	pen.box(Rect2(-0.035, 0.14, 0.07, 0.035), 0.085, 0.10, bow)

static func _curly(pen: LowPoly) -> void:
	for k in 13:
		var way := Vector3(sin(k * 2.4), 0.0, cos(k * 2.4)) * (0.055 + 0.05 * fmod(k * 0.38, 1.0))
		if way.z < 0.065:
			pen.ball(Vector3(0, 0.30 + 0.07 * fmod(k * 0.61, 1.0), -0.01) + way, 0.056, 6, Color("b8552f").lightened(0.08 * (k % 3)))

static func _tower(pen: LowPoly, pin: Color) -> void:
	var night := Color("4b3a58")
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.66), Vector2(0.055, 0.64), Vector2(0.092, 0.54), Vector2(0.104, 0.40), Vector2(0.112, 0.30), Vector2(0.098, 0.27)]), 10, night)
	for k in 3:
		pen.lathe(PackedVector2Array([Vector2(0.112 - k * 0.014, 0.40 + k * 0.085), Vector2(0.112 - k * 0.014, 0.425 + k * 0.085)]), 10, night.lightened(0.18))
	pen.ball(Vector3(0.03, 0.665, 0.02), 0.030, 6, pin)

## Çıtalara gerili büyük harita: kıyılar, kesik çizgili yol, kırmızı çarpı.
static func _map(pen: LowPoly, theme: CastleTheme) -> void:
	pen.box(Rect2(-0.72, 1.62, 1.44, 0.90), -0.02, 0.008, PAPER)
	for y: float in [1.60, 2.54]:
		pen.box(Rect2(-0.78, y - 0.022, 1.56, 0.044), -BRICK, 0.036, DARK)
	var sea := Color("8fb0b4")
	pen.box(Rect2(-0.68, 1.67, 1.36, 0.80), 0.008, 0.010, sea)
	var lands: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-0.62, 2.42), Vector2(-0.30, 2.44), Vector2(-0.12, 2.32), Vector2(-0.20, 2.16), Vector2(-0.06, 2.02), Vector2(-0.22, 1.86), Vector2(-0.46, 1.92), Vector2(-0.60, 2.10)]),
		PackedVector2Array([Vector2(0.10, 2.40), Vector2(0.44, 2.44), Vector2(0.62, 2.28), Vector2(0.52, 2.06), Vector2(0.28, 2.12), Vector2(0.14, 2.26)]),
		PackedVector2Array([Vector2(0.16, 1.92), Vector2(0.36, 1.96), Vector2(0.48, 1.82), Vector2(0.30, 1.72), Vector2(0.12, 1.78)]),
	]
	for i in lands.size():
		pen.board(lands[i], 0.010, 0.013, Color("d6c08a") if i != 1 else Color("b7bd84"))
	# Kesik çizgili yol, ucunda çarpı.
	var road: Array[Vector2] = [Vector2(-0.46, 2.28), Vector2(-0.30, 2.12), Vector2(-0.10, 1.90), Vector2(0.10, 2.02), Vector2(0.30, 2.28)]
	for i in road.size() - 1:
		for k in 3:
			pen.bar(road[i].lerp(road[i + 1], k / 3.0), road[i].lerp(road[i + 1], k / 3.0 + 0.19), 0.016, 0.013, 0.015, INK)
	for way: float in [-1.0, 1.0]:
		pen.bar(Vector2(0.36 - way * 0.055, 2.24), Vector2(0.36 + way * 0.055, 2.35), 0.024, 0.013, 0.017, Color("b8433a"))
	# Pusula gülü.
	for i in 4:
		var tip := Vector2(-0.52, 1.80) + Vector2.UP.rotated(i * PI / 2.0) * 0.095
		pen.board(PackedVector2Array([tip, Vector2(-0.52, 1.80) + Vector2.UP.rotated(i * PI / 2.0 + 0.8) * 0.026, Vector2(-0.52, 1.80) + Vector2.UP.rotated(i * PI / 2.0 - 0.8) * 0.026]), 0.010, 0.014, INK if i % 2 else Color("b8433a"))
	# Toplu iğneli küçük bayraklar.
	for at: Vector2 in [Vector2(-0.46, 2.28), Vector2(0.26, 1.84), Vector2(0.50, 2.20)]:
		pen.bar(at, at + Vector2(0, 0.10), 0.009, 0.013, 0.026, DARK)
		pen.board(PackedVector2Array([at + Vector2(0, 0.10), at + Vector2(0.075, 0.075), at + Vector2(0, 0.05)]), 0.018, 0.024, WallPegsMesh.soft(theme.cloth))

## İki rafta tekerlek peynirler; birinden dilim kesilmiş.
static func _cheeses(pen: LowPoly) -> void:
	var rinds: Array[Color] = [Color("e2b65a"), Color("c9774a"), Color("e8d49a")]
	for row in 2:
		var y := 1.62 + row * 0.44
		_shelf(pen, y, 0.62, 0.24)
		for i in 3:
			var radius := 0.105 + 0.012 * ((i + row) % 3)
			var color := rinds[(i + row * 2) % 3]
			_stand(pen, Vector3((i - 1) * 0.38 + 0.03 * row, y, 0.125), func() -> void:
				if (i + row) % 3 == 1:
					# Yan yatmış, kesik yüzü odaya bakan peynir.
					_cut_wheel(pen, radius, color)
				else:
					pen.lathe(PackedVector2Array([Vector2(0.0, 0.105), Vector2(radius * 0.92, 0.105), Vector2(radius, 0.085), Vector2(radius, 0.018), Vector2(radius * 0.92, 0.0)]), 12, color)
					pen.lathe(PackedVector2Array([Vector2(0.0, 0.190), Vector2(radius * 0.66, 0.190), Vector2(radius * 0.72, 0.175), Vector2(radius * 0.72, 0.105)]), 11, color.lightened(0.14)))

static func _cut_wheel(pen: LowPoly, radius: float, color: Color) -> void:
	var rim := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		rim.append(Vector2.from_angle(lerpf(PI * 0.5 + 0.45, PI * 2.5 - 0.45, i / 12.0)) * radius)
	pen.slab(rim, 0.0, 0.115, color)
	var inside := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		inside.append(Vector2.from_angle(lerpf(PI * 0.5 + 0.45, PI * 2.5 - 0.45, i / 12.0)) * radius * 0.90)
	pen.slab(inside, 0.115, 0.118, color.lightened(0.35))
	for edge: int in [1, 13]:
		pen.strip(Vector2.ZERO, rim[edge], 0.008, 0.004, 0.116, color.lightened(0.45))
	for hole: Vector2 in [Vector2(-0.05, -0.03), Vector2(0.045, -0.055), Vector2(-0.01, -0.075)]:
		pen.slab(LowPoly.disc(hole, 0.013, 7), 0.118, 0.120, color.darkened(0.15))

## Saunada: askıda huş dalı demeti, tahta kova, kepçe ve havlu.
static func _whisks(pen: LowPoly, theme: CastleTheme) -> void:
	WallPegsMesh.rail(pen)
	for k in 2:
		WallPegsMesh.hang(pen, WallPegsMesh.peg(k * 4), 0.05 - k * 0.1, func() -> void:
			pen.lathe(PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.024, 0.0), Vector2(0.020, -0.19)]), 7, Color("d9cdb4"))
			pen.lathe(PackedVector2Array([Vector2(0.027, -0.13), Vector2(0.027, -0.17)]), 7, LowPoly.ROPE)
			for i in 15:
				var lean := (fmod(i * 0.618, 1.0) - 0.5) * 0.9
				var long := 0.08 + 0.024 * i
				var at := Vector2(sin(lean), -cos(lean)) * long + Vector2(0, -0.19)
				pen.board(LowPoly.disc(at, 0.042, 6, 0.25, 2.0), -0.020 + 0.010 * (i % 5), -0.004 + 0.010 * (i % 5), Color("6f9a52").lightened(0.05 * (i % 4))))
	WallPegsMesh.hang(pen, WallPegsMesh.peg(1), 0.0, func() -> void:
		pen.bar(Vector2(-0.085, -0.17), Vector2(0.0, 0.01), 0.012, -0.006, 0.006, LowPoly.IRON)
		pen.bar(Vector2(0.085, -0.17), Vector2(0.0, 0.01), 0.012, -0.006, 0.006, LowPoly.IRON)
		pen.place = pen.place.translated_local(Vector3(0, -0.16, 0.055))
		pen.lathe(PackedVector2Array([Vector2(0.0, -0.03), Vector2(0.088, -0.03), Vector2(0.105, 0.0), Vector2(0.090, -0.20), Vector2(0.0, -0.20)]), 10, Color("c08a58"))
		for y: float in [-0.05, -0.15]:
			pen.lathe(PackedVector2Array([Vector2(0.106, y), Vector2(0.103, y - 0.022)]), 10, LowPoly.IRON))
	WallPegsMesh.hang(pen, WallPegsMesh.peg(3), 0.02, func() -> void:
		var cloth := WallPegsMesh.soft(theme.cloth)
		pen.board(PackedVector2Array([Vector2(-0.02, 0.02), Vector2(0.02, 0.02), Vector2(0.085, -0.10), Vector2(0.10, -0.46), Vector2(-0.10, -0.46), Vector2(-0.085, -0.10)]), -0.022, 0.014, PAPER)
		for y: float in [-0.40, -0.34]:
			pen.box(Rect2(-0.10, y, 0.20, 0.026), -0.024, 0.017, cloth))

## Kurşun askerlerin uzun tüylü şapkaları.
static func _busbies(pen: LowPoly, theme: CastleTheme) -> void:
	WallPegsMesh.rail(pen)
	for i in 3:
		WallPegsMesh.hang(pen, WallPegsMesh.peg(i * 2) + Vector3(0, -0.02, 0.055), 0.04 * (i - 1), func() -> void:
			var fur := Color("4a4356")
			pen.lathe(PackedVector2Array([Vector2(0.0, 0.05), Vector2(0.062, 0.035), Vector2(0.096, -0.03), Vector2(0.104, -0.14), Vector2(0.090, -0.27), Vector2(0.0, -0.26)]), 10, fur)
			for k in 12:
				var way := Vector3.RIGHT.rotated(Vector3.UP, k * 2.4)
				var root := way * 0.092 + Vector3.UP * (-0.02 - 0.20 * fmod(k * 0.38, 1.0))
				var side := way.cross(Vector3.UP) * 0.034
				pen.triangle(root + side, root - side, root + way * 0.022 + Vector3.DOWN * 0.065, fur.lightened(0.10))
			pen.lathe(PackedVector2Array([Vector2(0.095, -0.245), Vector2(0.093, -0.285)]), 10, theme.thread)
			pen.box(Rect2(-0.030, -0.15, 0.060, 0.060), 0.098, 0.116, WallPegsMesh.soft(theme.cloth))
			# Yanındaki sorguç.
			pen.place = pen.place * Transform3D(Basis(Vector3.BACK, -0.12), Vector3(0.105, -0.06, 0.0))
			pen.lathe(PackedVector2Array([Vector2(0.0, 0.17), Vector2(0.026, 0.12), Vector2(0.020, 0.02), Vector2(0.0, 0.0)]), 7, Color("c4564c")))

## Duvardan fışkıran kristal öbeği.
static func _crystals(pen: LowPoly, theme: CastleTheme) -> void:
	const COUNT := 22
	var tones: Array[Color] = [Color("8fd4f0"), Color("b8a4ee"), Color("c9f0f4")]
	pen.board(LowPoly.disc(Vector2(0, 2.0), 0.58, 13, 0.20, 4.0), -BRICK, 0.030, theme.stone.lerp(Color("6f7f98"), 0.75))
	for i in COUNT:
		var turn := i * 2.4
		var far := 0.50 * sqrt(float(i) / COUNT)
		var long := 0.36 * (1.0 - far * 1.2) + 0.05 * (i % 3)
		var way := Vector3(cos(turn) * far * 1.9, sin(turn) * far * 1.9 + 0.10, 0.66).normalized()
		var wide := 0.044 + 0.016 * (i % 3)
		var before := pen.place
		pen.place = before * Transform3D(Basis(Quaternion(Vector3.UP, way)), Vector3(cos(turn) * far, 2.0 + sin(turn) * far, 0.0))
		pen.lathe(PackedVector2Array([Vector2(0.0, long), Vector2(wide, long * 0.72), Vector2(wide * 0.82, 0.0)]), 6, tones[i % 3])
		pen.place = before

## Çay rafı: üstünde benekli demlik ve kurabiye kavanozu, altındaki kancalarda fincanlar.
static func _cups(pen: LowPoly, theme: CastleTheme) -> void:
	const SHELF := 2.04
	_shelf(pen, SHELF, 0.62, 0.21)
	var glaze := Color("eee5d6")
	var cloth := WallPegsMesh.soft(theme.cloth)
	for i in 4:
		var x := (i - 1.5) * 0.27
		pen.box(Rect2(x - 0.007, SHELF - 0.085, 0.014, 0.055), 0.11, 0.124, DARK)
		_stand(pen, Vector3(x, SHELF - 0.20, 0.117), func() -> void:
			pen.place = pen.place * Transform3D(Basis(Vector3.BACK, 0.35), Vector3.ZERO)
			pen.lathe(PackedVector2Array([Vector2(0.050, 0.045), Vector2(0.058, 0.045), Vector2(0.052, -0.020), Vector2(0.028, -0.052), Vector2(0.0, -0.052)]), 9, glaze if i % 2 else cloth.lightened(0.25))
			pen.lathe(PackedVector2Array([Vector2(0.0, 0.030), Vector2(0.050, 0.045)]), 9, DARK)
			pen.lathe(PackedVector2Array([Vector2(0.0595, 0.022), Vector2(0.0575, 0.004)]), 9, cloth if i % 2 else glaze)
			WallPegsMesh.ring(pen, Vector3(0.0, 0.088, 0.0), 0.040, 0.013, glaze if i % 2 else cloth.lightened(0.25)))
	_stand(pen, Vector3(-0.30, SHELF, 0.105), func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.215), Vector2(0.018, 0.205), Vector2(0.014, 0.185), Vector2(0.050, 0.170), Vector2(0.086, 0.110), Vector2(0.080, 0.040), Vector2(0.050, 0.0)]), 11, glaze)
		pen.lathe(PackedVector2Array([Vector2(0.0885, 0.120), Vector2(0.0885, 0.098)]), 11, cloth)
		pen.bar(Vector2(0.075, 0.080), Vector2(0.150, 0.160), 0.030, -0.014, 0.014, glaze)
		WallPegsMesh.ring(pen, Vector3(-0.092, 0.100, 0.0), 0.048, 0.015, glaze))
	_stand(pen, Vector3(0.08, SHELF, 0.105), func() -> void:
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.195), Vector2(0.022, 0.185), Vector2(0.018, 0.168), Vector2(0.062, 0.160), Vector2(0.062, 0.142)]), 10, WOOD)
		pen.lathe(PackedVector2Array([Vector2(0.056, 0.142), Vector2(0.074, 0.120), Vector2(0.074, 0.0)]), 10, cloth.lightened(0.15)))
	_stand(pen, Vector3(0.36, SHELF, 0.105), func() -> void:
		for k in 3:
			pen.lathe(PackedVector2Array([Vector2(0.0, 0.016 + k * 0.022), Vector2(0.088, 0.020 + k * 0.022), Vector2(0.050, 0.0 + k * 0.022)]), 11, glaze.darkened(0.05 * k)))
