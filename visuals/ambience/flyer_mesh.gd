class_name FlyerMesh
extends RefCounted
## Uçanların mesh'leri, boyası ve sürüsü. +Z ileri, kanatlar ±X. Köşeler kendi rengini taşır; saydamlığı 0 olan alev,
## yarım olan ise parlayan gözdür.

const FIRE := Color(1.0, 1.0, 1.0, 0.0)
const GLOW := 0.5
const MOUTH := Vector3(0, 0.15, 0.98)
const INK := Color("1a1722")
const ORANGE := Color("f08a24")
## Ejderha yarasanın kanadını bu kadar büyük takar.
const DRAKE_WINGS := 2.1

static func build(kind: CastleTheme.Flyer, coat: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	match kind:
		CastleTheme.Flyer.GULL: _gull(pen, coat)
		CastleTheme.Flyer.GOOSE: _goose(pen, coat)
		CastleTheme.Flyer.DRAKE: _drake(pen, coat)
		CastleTheme.Flyer.BALLOON: _balloon(pen)
		_: _bat(pen, coat)
	return pen.commit()

static func moth() -> ArrayMesh:
	var pen := LowPoly.new()
	var dust := Color("e6d6ac")
	trunk(pen, [Vector4(0.0, 0.0, 0.024, 0.0), Vector4(0.005, 0.005, 0.010, 0.0), Vector4(0.0, 0.0, -0.026, 0.0)], 4, dust.darkened(0.45), dust.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		leaf(pen, Vector3(0, 0, 0.012), Vector3(side * 0.050, 0, 0.034), Vector3(side * 0.040, 0, -0.002), dust)
		leaf(pen, Vector3(0, 0, 0.004), Vector3(side * 0.034, 0, -0.004), Vector3(side * 0.022, 0, -0.030), dust.darkened(0.15))
		leaf(pen, Vector3(side * 0.030, 0.001, 0.018), Vector3(side * 0.040, 0.001, 0.018), Vector3(side * 0.035, 0.001, 0.008), dust.darkened(0.6))
	return pen.commit()

## Başın çevresinde dönen tombul civciv.
static func chick() -> ArrayMesh:
	var pen := LowPoly.new()
	var fluff := Color("ffdc3c")
	trunk(pen, [Vector4(0.0, 0.0, 0.052, -0.004), Vector4(0.036, 0.034, 0.036, -0.002), Vector4(0.050, 0.046, 0.002, 0.0), Vector4(0.040, 0.036, -0.034, 0.006), Vector4(0.012, 0.012, -0.062, 0.022), Vector4(0.0, 0.0, -0.076, 0.034)], 8, fluff, Color("fff0a0"))
	pen.ball(Vector3(0, 0.050, 0.030), 0.037, 8, fluff)
	for side: float in [-1.0, 1.0]:
		gem(pen, Vector3(side * 0.020, 0.058, 0.058), 0.008, INK)
		gem(pen, Vector3(side * 0.026, 0.045, 0.056), 0.007, Color("ff9a70"))
		leaf(pen, Vector3(side * 0.040, 0.012, 0.022), Vector3(side * 0.118, 0.018, 0.006), Vector3(side * 0.040, 0.008, -0.034), fluff.darkened(0.12))
		leaf(pen, Vector3(side * 0.010, -0.040, 0.0), Vector3(side * 0.018, -0.062, 0.018), Vector3(side * 0.018, -0.062, -0.006), ORANGE)
	cone(pen, Vector3(0, 0.048, 0.062), Vector3(0, 0.043, 0.088), 0.012, ORANGE)
	leaf(pen, Vector3(0, 0.084, 0.036), Vector3(0.004, 0.106, 0.018), Vector3(0, 0.084, 0.022), fluff.darkened(0.1))
	return pen.commit()

## Boş sürü; her örneğin yeri, rengi ve uçuşu (`custom_data`, anlamı `flyer.gdshader` içinde) sonra verilir.
static func swarm(parent: Node, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_custom_data = true
	node.multimesh.use_colors = true
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## `elbow`: kanadın ortadan bükülen eklemi (m); 0 ise kanat tek parça çırpılır.
static func wings(size: float, flap: float, glide: float, jitter: float, rise: float, elbow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("flyer.gdshader")
	m.set_shader_parameter(&"size", size)
	m.set_shader_parameter(&"flap", flap)
	m.set_shader_parameter(&"glide", glide)
	m.set_shader_parameter(&"jitter", jitter)
	m.set_shader_parameter(&"rise", rise)
	m.set_shader_parameter(&"elbow", elbow)
	m.set_shader_parameter(&"mouth", MOUTH)
	return m

# ---- Kalem ------------------------------------------------------------------------

## Yüzü yukarı bakan tek yaprak; boya iki yanını da gösterir.
static func leaf(pen: LowPoly, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	if (c - a).cross(b - a).y < 0.0:
		pen.triangle(a, c, b, color)
	else:
		pen.triangle(a, b, c, color)

## Dışı `middle` noktasından uzağa bakan yüz; alanı olmayan çizilmez.
static func facet(pen: LowPoly, a: Vector3, b: Vector3, c: Vector3, middle: Vector3, color: Color) -> void:
	var out := (c - a).cross(b - a)
	if out.length() < 1e-9:
		return
	if out.dot(a + b + c - middle * 3.0) < 0.0:
		pen.triangle(a, c, b, color)
	else:
		pen.triangle(a, b, c, color)

## Burundan kuyruğa halkalardan geçen gövde. Halka: yarı en, yarı boy, z, ortasının yüksekliği. Altı `belly` rengidir.
static func trunk(pen: LowPoly, rings: Array[Vector4], sides: int, back: Color, belly: Color) -> void:
	for i in rings.size() - 1:
		var front := rings[i]
		var rear := rings[i + 1]
		var middle := Vector3(0, (front.w + rear.w) / 2.0, (front.z + rear.z) / 2.0)
		for k in sides:
			var one := Vector2.from_angle(TAU * k / sides)
			var two := Vector2.from_angle(TAU * (k + 1) / sides)
			var color := belly if one.y + two.y < -0.8 else back
			var a := Vector3(one.x * front.x, front.w + one.y * front.y, front.z)
			var b := Vector3(two.x * front.x, front.w + two.y * front.y, front.z)
			var c := Vector3(two.x * rear.x, rear.w + two.y * rear.y, rear.z)
			var d := Vector3(one.x * rear.x, rear.w + one.y * rear.y, rear.z)
			facet(pen, a, b, c, middle, color)
			facet(pen, a, c, d, middle, color)

## Sekiz yüzlü minik taş: göz, burun, pençe.
static func gem(pen: LowPoly, at: Vector3, radius: float, color: Color) -> void:
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				facet(pen, at + Vector3(x * radius, 0, 0), at + Vector3(0, y * radius, 0), at + Vector3(0, 0, z * radius), at, color)

## Dört yüzlü sivri uç: gaga, boynuz, diş.
static func cone(pen: LowPoly, from: Vector3, tip: Vector3, radius: float, color: Color) -> void:
	var way := (tip - from).normalized()
	var one := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * radius
	var two := way.cross(one)
	var ring: Array[Vector3] = [from + one, from + two, from - one, from - two]
	for i in 4:
		facet(pen, ring[i], ring[(i + 1) % 4], tip, from, color.darkened(0.12 * (i % 2)))

## Kanadın kemiği: iki yüzden de görünen ince çıta.
static func _rib(pen: LowPoly, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var side := (to - from).cross(Vector3.UP).normalized() * width / 2.0
	for lift: Vector3 in [Vector3.UP * width * 0.5, Vector3.DOWN * width * 0.5]:
		leaf(pen, from - side + lift, from + side + lift, to + lift * 0.4, color)

# ---- Uçanlar ----------------------------------------------------------------------

static func _bat(pen: LowPoly, coat: Color) -> void:
	var fur := coat.lightened(0.16)
	trunk(pen, [Vector4(0.0, 0.0, 0.12, 0.03), Vector4(0.062, 0.060, 0.07, 0.02), Vector4(0.082, 0.078, 0.0, 0.01), Vector4(0.058, 0.055, -0.09, 0.0), Vector4(0.0, 0.0, -0.17, 0.0)], 7, fur, fur.lightened(0.18))
	pen.ball(Vector3(0, 0.050, 0.135), 0.068, 7, fur)
	cone(pen, Vector3(0, 0.034, 0.185), Vector3(0, 0.036, 0.222), 0.026, fur.lightened(0.2))
	for side: float in [-1.0, 1.0]:
		var ear := Vector3(side * 0.088, 0.215, 0.105)
		cone(pen, Vector3(side * 0.045, 0.085, 0.115), ear, 0.040, fur)
		pen.triangle(Vector3(side * 0.045 + 0.022, 0.095, 0.158), ear + Vector3(0, -0.03, 0.006), Vector3(side * 0.045 - 0.022, 0.095, 0.158), Color("d88aa8"))
		gem(pen, Vector3(side * 0.030, 0.066, 0.188), 0.015, Color(Color("ffe08a"), GLOW))
		cone(pen, Vector3(side * 0.014, 0.022, 0.192), Vector3(side * 0.014, -0.004, 0.196), 0.007, Color.WHITE)
	_leather(pen, 1.0, coat, coat.lerp(Color("a45c8c"), 0.38))

## Yarasa kanadı: bilekten açılan üç parmak, aralarında kenarı oyuk zar.
static func _leather(pen: LowPoly, size: float, bone: Color, skin: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(side * x, y, z) * size
		var shoulder: Vector3 = at.call(0.04, 0.03, 0.07)
		var wrist: Vector3 = at.call(0.30, 0.06, 0.17)
		var ankle: Vector3 = at.call(0.04, 0.0, -0.13)
		var rim: Array[Vector3] = [at.call(0.63, 0.0, 0.05), at.call(0.50, 0.02, -0.01), at.call(0.52, 0.0, -0.14), at.call(0.38, 0.02, -0.10), at.call(0.32, 0.0, -0.23), at.call(0.19, 0.02, -0.13), ankle]
		for i in rim.size() - 1:
			leaf(pen, wrist, rim[i], rim[i + 1], skin.darkened(0.16 * (i % 2)))
		leaf(pen, wrist, ankle, shoulder, skin)
		_rib(pen, shoulder, wrist, 0.026 * size, bone)
		for i: int in [0, 2, 4]:
			_rib(pen, wrist, rim[i], 0.018 * size, bone)
		cone(pen, wrist, wrist + at.call(0.01, 0.015, 0.045), 0.010 * size, Color("e8dcc0"))

static func _gull(pen: LowPoly, coat: Color) -> void:
	trunk(pen, [Vector4(0.0, 0.0, 0.375, 0.070), Vector4(0.044, 0.044, 0.350, 0.072), Vector4(0.060, 0.060, 0.290, 0.076), Vector4(0.050, 0.050, 0.225, 0.060), Vector4(0.086, 0.080, 0.110, 0.028), Vector4(0.102, 0.096, 0.0, 0.012), Vector4(0.080, 0.070, -0.14, 0.010), Vector4(0.028, 0.026, -0.29, 0.020)], 8, coat, coat.lightened(0.3))
	var yellow := Color("f6c22e")
	cone(pen, Vector3(0, 0.070, 0.345), Vector3(0, 0.050, 0.455), 0.026, yellow)
	gem(pen, Vector3(0, 0.040, 0.420), 0.011, Color("d8402a"))
	_eyes(pen, Vector3(0.046, 0.092, 0.322), 0.013)
	_fan(pen, Vector3(0, 0.022, -0.25), 0.24, 0.62, coat, coat.lerp(INK, 0.75))
	_feathered(pen, 0.80, 0.27, coat.lerp(Color("7f8a9c"), 0.55), INK, 0.62)

static func _goose(pen: LowPoly, coat: Color) -> void:
	trunk(pen, [Vector4(0.0, 0.0, 0.70, 0.150), Vector4(0.040, 0.042, 0.675, 0.150), Vector4(0.054, 0.056, 0.615, 0.150), Vector4(0.036, 0.038, 0.545, 0.130), Vector4(0.032, 0.036, 0.40, 0.090), Vector4(0.048, 0.054, 0.27, 0.062), Vector4(0.108, 0.100, 0.13, 0.020), Vector4(0.132, 0.125, -0.03, 0.0), Vector4(0.100, 0.090, -0.20, 0.008), Vector4(0.032, 0.030, -0.36, 0.030)], 8, coat, coat.lightened(0.3))
	cone(pen, Vector3(0, 0.146, 0.665), Vector3(0, 0.122, 0.80), 0.032, ORANGE)
	_eyes(pen, Vector3(0.042, 0.170, 0.645), 0.012)
	_fan(pen, Vector3(0, 0.030, -0.32), 0.20, 0.55, coat, coat.lerp(INK, 0.35))
	for side: float in [-1.0, 1.0]:
		leaf(pen, Vector3(side * 0.045, -0.075, -0.18), Vector3(side * 0.030, -0.060, -0.42), Vector3(side * 0.085, -0.060, -0.40), ORANGE)
	_feathered(pen, 0.92, 0.32, coat.lerp(Color("8f95a0"), 0.28), Color("3a3c48"), 0.72)

static func _eyes(pen: LowPoly, at: Vector3, radius: float) -> void:
	for side: float in [-1.0, 1.0]:
		gem(pen, Vector3(side * at.x, at.y, at.z), radius, INK)

## Yelpaze kuyruk, ucu koyu.
static func _fan(pen: LowPoly, root: Vector3, length: float, spread: float, color: Color, edge: Color) -> void:
	for i in 5:
		var one := root + Vector3(sin((i - 2.5) / 2.5 * spread), 0, -cos((i - 2.5) / 2.5 * spread)) * length
		var two := root + Vector3(sin((i - 1.5) / 2.5 * spread), 0, -cos((i - 1.5) / 2.5 * spread)) * length
		var shade := color.darkened(0.10 * (i % 2))
		leaf(pen, root, one.lerp(root, 0.25), two.lerp(root, 0.25), shade)
		leaf(pen, one.lerp(root, 0.25), one.lerp(two, 0.5), two.lerp(root, 0.25), edge)

## Kuş kanadı: omuz, bilek ve el boyunca dizilen tüyler; üstünü örtü tüyleri kapatır. `dark` uçtaki tüylerin rengi,
## `from` kanadın neresinden sonra başladığı (0-1).
static func _feathered(pen: LowPoly, span: float, chord: float, color: Color, dark: Color, from: float) -> void:
	const FEATHERS := 11
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.06, 0.035, 0.12)
		var wrist := Vector3(side * span * 0.43, 0.080, 0.19)
		var hand := Vector3(side * span * 0.74, 0.060, 0.11)
		var along := func(t: float) -> Vector3: return shoulder.lerp(wrist, t * 2.0) if t < 0.5 else wrist.lerp(hand, t * 2.0 - 1.0)
		for i in FEATHERS:
			var t := (i + 0.5) / FEATHERS
			var turn := lerpf(-0.10, 1.05, smoothstep(0.35, 1.0, t))
			var way := Vector3(side * sin(turn), -0.05, -cos(turn))
			var root: Vector3 = along.call(t)
			var across := (along.call(minf(t + 0.05, 1.0)) - along.call(maxf(t - 0.05, 0.0)) as Vector3).normalized() * span * 0.066
			var long := chord * (1.0 + 0.16 * sin(t * PI))
			var tone := (dark if t > from else color).darkened(0.12 * (i % 2))
			var low := Vector3.DOWN * 0.004 * (i % 2)
			var end := root + way * long + low
			leaf(pen, root - across + low, root + across + low, end - across * 0.9, tone)
			leaf(pen, root + across + low, end + across * 0.9, end - across * 0.9, tone)
			leaf(pen, end - across * 0.9, end + across * 0.9, end + way * chord * 0.12, tone)
		# Örtü: ön kenarı kalın, arkası tüylerin üstüne iner.
		for i in 4:
			var one: Vector3 = along.call(i / 4.0)
			var two: Vector3 = along.call((i + 1) / 4.0)
			var back := Vector3(0, 0.0, -chord * 0.46)
			var shade := color.lightened(0.18 - 0.07 * (i % 2))
			for lift: float in [0.014, -0.014]:
				var up := Vector3.UP * lift
				leaf(pen, one, two, one + back + up, shade)
				leaf(pen, two, two + back + up, one + back + up, shade)

static func _drake(pen: LowPoly, coat: Color) -> void:
	var back := coat.lightened(0.10)
	var belly := coat.lerp(Color("f0a860"), 0.55)
	trunk(pen, [Vector4(0.0, 0.0, 1.02, 0.150), Vector4(0.040, 0.030, 1.00, 0.150), Vector4(0.056, 0.044, 0.90, 0.160), Vector4(0.088, 0.078, 0.78, 0.185), Vector4(0.080, 0.080, 0.69, 0.190), Vector4(0.052, 0.058, 0.60, 0.160), Vector4(0.062, 0.070, 0.42, 0.085), Vector4(0.115, 0.115, 0.24, 0.035), Vector4(0.155, 0.150, 0.02, 0.015), Vector4(0.125, 0.115, -0.20, 0.010), Vector4(0.070, 0.066, -0.45, 0.025), Vector4(0.042, 0.040, -0.75, 0.050), Vector4(0.018, 0.018, -1.10, 0.050), Vector4(0.0, 0.0, -1.20, 0.050)], 8, back, belly)
	for side: float in [-1.0, 1.0]:
		cone(pen, Vector3(side * 0.050, 0.245, 0.74), Vector3(side * 0.090, 0.375, 0.58), 0.024, Color("f0dcb4"))
		cone(pen, Vector3(side * 0.078, 0.200, 0.70), Vector3(side * 0.175, 0.240, 0.62), 0.030, back)
		gem(pen, Vector3(side * 0.066, 0.222, 0.825), 0.022, Color(Color("ffd84a"), GLOW))
		gem(pen, Vector3(side * 0.020, 0.185, 0.985), 0.010, INK)
		gem(pen, Vector3(side * 0.095, -0.110, -0.08), 0.062, back.darkened(0.15))
		leaf(pen, Vector3(0, 0.05, -1.06), Vector3(side * 0.150, 0.05, -1.16), Vector3(0, 0.05, -1.40), belly)
	# Sırt dikenleri, başın arkasından kuyruğa doğru küçülür.
	const SPINE: Array[Vector2] = [Vector2(0.62, 0.215), Vector2(0.47, 0.170), Vector2(0.32, 0.165), Vector2(0.14, 0.170), Vector2(-0.04, 0.155), Vector2(-0.22, 0.120), Vector2(-0.42, 0.090), Vector2(-0.62, 0.085), Vector2(-0.82, 0.080)]
	for i in SPINE.size():
		var tall := 0.075 - 0.005 * i
		cone(pen, Vector3(0, SPINE[i].y, SPINE[i].x), Vector3(0, SPINE[i].y + tall, SPINE[i].x - tall * 0.8), tall * 0.42, belly)
	pen.place = Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0.0))
	_leather(pen, DRAKE_WINGS, back, coat.lerp(Color("f07a3a"), 0.42))
	pen.place = Transform3D(Basis.IDENTITY, MOUTH)
	trunk(pen, [Vector4(0.0, 0.0, 0.85, -0.05), Vector4(0.13, 0.13, 0.52, -0.03), Vector4(0.09, 0.09, 0.22, 0.0), Vector4(0.0, 0.0, 0.0, 0.0)], 6, FIRE, FIRE)

## Rengi örneğinden gelir; burada yalnız gölgesi, düğümü ve kıvrılan ipi.
static func _balloon(pen: LowPoly) -> void:
	const RINGS: Array[Vector2] = [Vector2(0.0, 0.40), Vector2(0.15, 0.37), Vector2(0.26, 0.27), Vector2(0.32, 0.12), Vector2(0.31, -0.03), Vector2(0.23, -0.20), Vector2(0.11, -0.34), Vector2(0.025, -0.41)]
	const SIDES := 11
	for i in RINGS.size() - 1:
		pen.lathe(PackedVector2Array([RINGS[i], RINGS[i + 1]]), SIDES, Color.WHITE.darkened(0.05 * i))
	pen.lathe(PackedVector2Array([Vector2(0.020, -0.405), Vector2(0.050, -0.455), Vector2(0.0, -0.445)]), 6, Color(0.72, 0.72, 0.72))
	var last := Vector3(0, -0.45, 0)
	for i in range(1, 9):
		var next := Vector3(sin(i * 1.1) * 0.035, -0.45 - i * 0.115, cos(i * 1.3) * 0.030)
		for thick: Vector3 in [Vector3(0.008, 0, 0), Vector3(0, 0, 0.008)]:
			pen.triangle(last - thick, last + thick, next + thick, Color(0.9, 0.9, 0.9))
			pen.triangle(last - thick, next + thick, next - thick, Color(0.9, 0.9, 0.9))
		last = next
