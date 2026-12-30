class_name PeeperMesh
extends RefCounted
## Karanlıktan bakan hayvanın başı, boynu ve eşiğe dayadığı patileri. +Z bakana döner; sıfır noktası patilerin 17 cm
## üstüdür. Köşenin saydamlığı ne olduğunu söyler (`peeper.gdshader`): kürk, kulak, gözün çevresi, bebeği, parlayan göz.

const EAR := 0.875
## Gözün koyu çevresi; onunla kapanır ama bebek gibi kaymaz.
const RIM := 0.75
const PUPIL := 0.625
const EYE := 0.375
## Göz bebeğinin üstündeki ışık; onunla kapanır, kendi rengindedir.
const GLINT := 0.125
const PINK := Color("e58aa4")
const INK := Color("17131f")

## Gözlerin kırpılırken kapandığı yükseklik.
static func eye_level(kind: CastleTheme.Peeper) -> float:
	return 0.10 if kind == CastleTheme.Peeper.OWL else 0.085

static func build(kind: CastleTheme.Peeper, snowy := false) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		CastleTheme.Peeper.OWL: _owl(pen, Color("dfe6ee") if snowy else Color("7a5638"))
		CastleTheme.Peeper.BAT: _bat(pen, Color("5b4680"))
		CastleTheme.Peeper.RABBIT: _rabbit(pen, Color("b9a9b8"))
		CastleTheme.Peeper.IMP: _imp(pen, Color("8c2f2a"))
		CastleTheme.Peeper.PIRATE: _cat(pen, Color("c47a3a"), true)
		_: _cat(pen, Color("55506a"), false)
	return pen.commit()

static func _cat(pen: LowPoly, fur: Color, pirate: bool) -> void:
	var pale := fur.lerp(Color("fff2e0"), 0.6)
	_head(pen, Vector3(0.235, 0.190, 0.195), fur)
	_neck(pen, 0.17, fur.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		_ear(pen, side, Vector3(0.135, 0.165, 0.02), Vector3(0.195, 0.385, 0.0), 0.085, fur)
		_puff(pen, Vector3(side * 0.050, -0.030, 0.175), Vector3(0.066, 0.052, 0.050), pale)
		if not pirate or side > 0.0:
			_eye(pen, Vector3(side * 0.098, 0.085, 0.165), Vector2(0.058, 0.064), Vector2(0.015, 0.050), side * 0.42)
		for i in 3:
			var from := Vector3(side * 0.085, -0.020 - i * 0.014, 0.205)
			_hair(pen, from, from + Vector3(side * 0.17, 0.030 - i * 0.030, -0.03), Color("e8e0ee"))
		_paw(pen, side * 0.150, pale)
	FlyerMesh.gem(pen, Vector3(0, 0.008, 0.228), 0.022, PINK)
	if pirate:
		_scarf(pen)
		return
	for i: int in [-1, 0, 1]:
		pen.triangle(Vector3(i * 0.050 - 0.016, 0.195, 0.135), Vector3(i * 0.050 + 0.016, 0.195, 0.135), Vector3(i * 0.038, 0.128, 0.190), fur.darkened(0.45))

## Korsan kedinin kırmızı bandanası ve göz bandı.
static func _scarf(pen: LowPoly) -> void:
	const CLOTH := Color("c23a36")
	var before := pen.place
	pen.place = before * Transform3D(Basis.from_scale(Vector3(0.246, 0.200, 0.206)), Vector3(0, 0.025, 0))
	pen.lathe(PackedVector2Array([Vector2(0.0, 1.0), Vector2(0.55, 0.86), Vector2(0.84, 0.58)]), 10, CLOTH)
	pen.place = before
	for i in 5:
		var turn := lerpf(0.5, PI - 0.5, i / 4.0)
		FlyerMesh.gem(pen, Vector3(cos(turn) * 0.165, 0.178, sin(turn) * 0.150), 0.014, Color.WHITE)
	pen.place = before * Transform3D(Basis(Vector3.UP, -0.42), Vector3(-0.098, 0.085, 0.172))
	pen.board(LowPoly.disc(Vector2.ZERO, 0.070, 8), 0.0, 0.016, INK)
	pen.place = before
	_hair(pen, Vector3(-0.15, 0.115, 0.160), Vector3(-0.235, 0.120, 0.02), INK, 0.016)
	_hair(pen, Vector3(-0.05, 0.120, 0.200), Vector3(0.06, 0.150, 0.185), INK, 0.016)

static func _owl(pen: LowPoly, fur: Color) -> void:
	var pale := fur.lerp(Color("fff0d8"), 0.62)
	_head(pen, Vector3(0.235, 0.215, 0.190), fur)
	_neck(pen, 0.205, fur)
	for side: float in [-1.0, 1.0]:
		FlyerMesh.cone(pen, Vector3(side * 0.125, 0.190, 0.04), Vector3(side * 0.215, 0.325, 0.03), 0.060, fur.darkened(0.2))
		var before := pen.place
		pen.place = before * Transform3D(Basis(Vector3.UP, side * 0.42), Vector3(side * 0.098, 0.095, 0.152))
		pen.board(LowPoly.disc(Vector2.ZERO, 0.116, 11, 0.05, 5.0), 0.0, 0.016, pale)
		pen.place = before
		_eye(pen, Vector3(side * 0.095, 0.100, 0.176), Vector2(0.074, 0.074), Vector2(0.036, 0.040), side * 0.42)
		for i in 3:
			FlyerMesh.cone(pen, Vector3(side * 0.13 + (i - 1) * 0.034, -0.150, 0.215), Vector3(side * 0.13 + (i - 1) * 0.040, -0.178, 0.270), 0.016, Color("e8a83a"))
	FlyerMesh.cone(pen, Vector3(0, 0.055, 0.195), Vector3(0, -0.015, 0.262), 0.034, Color("e8a83a"))
	# Göğsünün açık renkli tüyleri, sıra sıra.
	for row in 3:
		for i in 4 - row % 2:
			var x := (i - (3 - row % 2) / 2.0) * 0.085
			var y := -0.105 - row * 0.050
			var z := 0.222 - absf(x) * 0.35
			pen.triangle(Vector3(x - 0.034, y + 0.022, z), Vector3(x + 0.034, y + 0.022, z), Vector3(x, y - 0.030, z + 0.012), pale)

static func _bat(pen: LowPoly, fur: Color) -> void:
	_head(pen, Vector3(0.205, 0.180, 0.180), fur)
	_neck(pen, 0.20, fur.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		_ear(pen, side, Vector3(0.125, 0.140, 0.02), Vector3(0.290, 0.440, 0.0), 0.120, fur)
		_eye(pen, Vector3(side * 0.082, 0.085, 0.158), Vector2(0.050, 0.052), Vector2(0.024, 0.030), side * 0.40)
		FlyerMesh.cone(pen, Vector3(side * 0.030, -0.052, 0.186), Vector3(side * 0.030, -0.100, 0.198), 0.014, Color.WHITE)
		_puff(pen, Vector3(side * 0.034, -0.030, 0.165), Vector3(0.050, 0.036, 0.040), fur.lightened(0.22))
		# Eşiğe tutunan kanat başparmağı ve sarkan zarı
		_paw(pen, side * 0.175, fur.darkened(0.25))
		FlyerMesh.cone(pen, Vector3(side * 0.175, -0.130, 0.250), Vector3(side * 0.175, -0.165, 0.300), 0.016, Color("efe2c4"))
	_puff(pen, Vector3(0, 0.018, 0.180), Vector3(0.036, 0.030, 0.036), PINK.darkened(0.15))

static func _rabbit(pen: LowPoly, fur: Color) -> void:
	var pale := fur.lerp(Color.WHITE, 0.6)
	_head(pen, Vector3(0.200, 0.190, 0.190), fur)
	_neck(pen, 0.165, fur.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		_long_ear(pen, side, fur)
		_eye(pen, Vector3(side * 0.108, 0.085, 0.142), Vector2(0.052, 0.062), Vector2(0.024, 0.036), side * 0.62)
		_puff(pen, Vector3(side * 0.052, -0.040, 0.158), Vector3(0.068, 0.056, 0.054), pale)
		_paw(pen, side * 0.120, pale)
		pen.box(Rect2(side * 0.013 - 0.012, -0.112, 0.024, 0.045), 0.185, 0.198, Color.WHITE)
		for i in 2:
			var from := Vector3(side * 0.085, -0.030 - i * 0.018, 0.195)
			_hair(pen, from, from + Vector3(side * 0.15, 0.022 - i * 0.034, -0.03), Color.WHITE)
	FlyerMesh.gem(pen, Vector3(0, -0.004, 0.212), 0.024, PINK)

static func _imp(pen: LowPoly, skin: Color) -> void:
	_head(pen, Vector3(0.215, 0.185, 0.180), skin)
	_neck(pen, 0.14, skin.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		# Yana uzanan sivri kulak ve kıvrık boynuz
		_ear(pen, side, Vector3(0.180, 0.050, 0.0), Vector3(0.370, 0.130, -0.03), 0.070, skin)
		FlyerMesh.cone(pen, Vector3(side * 0.100, 0.165, 0.06), Vector3(side * 0.170, 0.300, 0.07), 0.042, Color("ead6a8"))
		FlyerMesh.cone(pen, Vector3(side * 0.160, 0.275, 0.07), Vector3(side * 0.130, 0.385, 0.08), 0.022, Color("ead6a8"))
		_eye(pen, Vector3(side * 0.090, 0.085, 0.155), Vector2(0.056, 0.054), Vector2(0.014, 0.044), side * 0.42)
		pen.place = Transform3D(Basis(Vector3.BACK, side * 0.38), Vector3(side * 0.090, 0.150, 0.0))
		pen.box(Rect2(-0.066, -0.013, 0.132, 0.026), 0.150, 0.192, skin.darkened(0.5))
		pen.place = Transform3D.IDENTITY
		_paw(pen, side * 0.150, skin.darkened(0.1))
	FlyerMesh.cone(pen, Vector3(0, 0.035, 0.170), Vector3(0, 0.012, 0.250), 0.034, skin.lightened(0.12))
	# Sırıtışı
	pen.board(PackedVector2Array([Vector2(-0.110, -0.030), Vector2(-0.050, -0.052), Vector2(0.050, -0.052), Vector2(0.110, -0.030), Vector2(0.060, -0.098), Vector2(-0.060, -0.098)]), 0.150, 0.178, INK)
	for i in 5:
		var x := (i - 2) * 0.034
		pen.triangle(Vector3(x - 0.015, -0.050, 0.181), Vector3(x + 0.015, -0.050, 0.181), Vector3(x, -0.080, 0.183), Color.WHITE)

# ---- Parçalar ---------------------------------------------------------------------

static func _head(pen: LowPoly, half: Vector3, color: Color) -> void:
	_puff(pen, Vector3(0, 0.025, 0), half, color, 10)

## Ezilmiş top.
static func _puff(pen: LowPoly, at: Vector3, half: Vector3, color: Color, sides := 7) -> void:
	var before := pen.place
	pen.place = before * Transform3D(Basis.from_scale(half), at)
	pen.ball(Vector3.ZERO, 1.0, sides, color)
	pen.place = before

## Eşiğin altına inen boyun ve gövde.
static func _neck(pen: LowPoly, wide: float, color: Color) -> void:
	pen.lathe(PackedVector2Array([Vector2(wide * 0.72, -0.03), Vector2(wide, -0.17), Vector2(wide * 0.75, -0.30), Vector2(wide * 0.6, -0.62)]), 9, color)

static func _paw(pen: LowPoly, x: float, color: Color) -> void:
	_puff(pen, Vector3(x, -0.138, 0.225), Vector3(0.052, 0.036, 0.062), color)
	for i: int in [-1, 0, 1]:
		_puff(pen, Vector3(x + i * 0.030, -0.146, 0.272), Vector3(0.019, 0.024, 0.024), color.lightened(0.1), 5)

## Dört yüzlü kulak; ön yüzünde pembe içi.
static func _ear(pen: LowPoly, side: float, root: Vector3, tip: Vector3, wide: float, fur: Color) -> void:
	var from := Vector3(side * root.x, root.y, root.z)
	var to := Vector3(side * tip.x, tip.y, tip.z)
	var across := Vector3(-(to - from).y, (to - from).x, 0.0).normalized() * wide
	var middle := (from + to) / 2.0
	var ring: Array[Vector3] = [from + across, from + Vector3(0, 0, 0.055), from - across, from - Vector3(0, 0, 0.055)]
	for i in 4:
		FlyerMesh.facet(pen, ring[i], ring[(i + 1) % 4], to, middle, Color(fur.darkened(0.10 * (i % 2)), EAR))
	var ahead := Vector3(0, 0.02, 0.058)
	pen.triangle(from + across * 0.62 + ahead * 0.55, to.lerp(from, 0.22) + Vector3(0, 0, 0.022), from + ahead * 1.05, Color(PINK.lerp(fur, 0.25), EAR))
	pen.triangle(from + ahead * 1.05, to.lerp(from, 0.22) + Vector3(0, 0, 0.022), from - across * 0.62 + ahead * 0.55, Color(PINK.lerp(fur, 0.35), EAR))

## Tavşanın uzun kulağı; soldakinin ucu öne kırılır.
static func _long_ear(pen: LowPoly, side: float, fur: Color) -> void:
	var points: Array[Vector3] = [Vector3(side * 0.070, 0.160, 0.0), Vector3(side * 0.095, 0.330, -0.01), Vector3(side * 0.125, 0.480, 0.0), Vector3(side * 0.150, 0.600, 0.01)]
	if side < 0.0:
		points[3] = Vector3(side * 0.200, 0.415, 0.10)
	const HALF: Array[float] = [0.045, 0.066, 0.056, 0.0]
	for i in 3:
		var a := points[i]
		var b := points[i + 1]
		var middle := (a + b) / 2.0
		for face: float in [1.0, -1.0]:
			var out := Vector3(0, 0, 0.022 * face)
			for way: float in [1.0, -1.0]:
				var low := Vector3(HALF[i] * way, 0, 0)
				var high := Vector3(HALF[i + 1] * way, 0, 0)
				FlyerMesh.facet(pen, a + low, b + high, b + out * signf(HALF[i + 1]), middle, Color(fur, EAR))
				FlyerMesh.facet(pen, a + low, b + out * signf(HALF[i + 1]), a + out, middle, Color(fur, EAR))
				if face > 0.0 and i < 2:
					var up := Vector3(0, 0, 0.006)
					FlyerMesh.facet(pen, a + low * 0.6 + out * 0.5 + up, b + high * 0.6 + out * 0.5 + up, b + out + up, middle, Color(PINK, EAR))
					FlyerMesh.facet(pen, a + low * 0.6 + out * 0.5 + up, b + out + up, a + out + up, middle, Color(PINK, EAR))

## Parlayan göz, bebeği ve ışığı; yüzün eğimine `turn` kadar döner.
static func _eye(pen: LowPoly, at: Vector3, half: Vector2, pupil: Vector2, turn: float) -> void:
	var before := pen.place
	pen.place = before * Transform3D(Basis(Vector3.UP, turn), at)
	_oval(pen, half * 1.16, 0.000, Color(INK, RIM))
	_oval(pen, half, 0.006, Color(Color.WHITE, EYE))
	_oval(pen, pupil, 0.012, Color(INK, PUPIL))
	pen.place = pen.place * Transform3D(Basis.IDENTITY, Vector3(half.x * 0.32, half.y * 0.38, 0.018))
	_oval(pen, Vector2.ONE * half.x * 0.20, 0.0, Color(Color.WHITE, GLINT))
	pen.place = before

static func _oval(pen: LowPoly, half: Vector2, z: float, color: Color) -> void:
	const SIDES := 10
	for i in SIDES:
		var one := Vector2.from_angle(TAU * i / SIDES) * half
		var two := Vector2.from_angle(TAU * (i + 1) / SIDES) * half
		pen.triangle(Vector3(0, 0, z), Vector3(two.x, two.y, z), Vector3(one.x, one.y, z), color)

static func _hair(pen: LowPoly, from: Vector3, to: Vector3, color: Color, wide := 0.006) -> void:
	var up := Vector3.UP * wide / 2.0
	pen.triangle(from + up, from - up, to - up, color)
	pen.triangle(from + up, to - up, to + up, color)
