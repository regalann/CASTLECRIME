class_name CastleHill
extends Node3D
## Uzaktan bakılan şatonun (`CastleModel.from_afar`) tepesi: üstü şato kadar düz, yamacı eğri büğrü. Yamacında koru, çalı
## ve kaya vardır, kapıya çıkan yolun kenarında fenerler yanar. Denizdeki şatonunki kumsallı bir adadır.
## Kökü tepenin ortasında, ovanın yüzündedir. Çarpışması yoktur.

const AROUND := 54         # dilim
const RINGS := 14
const WAY := 3.2           # m, tırmanan yolun eni
const WAY_LIFT := 0.05     # m, yolun yerden yüksekliği
const TREES := 64
const BUSHES := 34
const ROCKS := 30
const LAMP_EVERY := 8.5    # m
const POOLS := 5           # yamaçta yeri aydınlatan fener; ötekiler yalnız parlar
const FRONT := 0.95        # rad, bakanın önündeki yamaç: ağaç şatonun önünü kapatmaz
const SAND := Color("d8c08c")
const SHORE := 0.9         # m, kumsalın üstü
const ROCK := Color("8a8794")
const TREE_TALL := 4.4     # m
const BUSH := 0.46         # ağacın yaprağı yere kadar gömülür, çalı olur
const BUSH_SUNK := 2.55    # m, ağacın boyunda

var top := 0.0             # m, düzlüğün yarıçapı
var wide := 0.0            # m, tepenin yarıçapı
var high := 0.0
var way := PackedVector2Array()      # kapıya çıkan yol
var trees: Array[Transform3D] = []
var bushes: Array[Transform3D] = []
var rocks: Array[Transform3D] = []
var lamps: Array[Transform3D] = []

var _theme: CastleTheme
var _at_sea := false
var _turn := 0.0
var _random := RandomNumberGenerator.new()

## `size`: düzlüğün ve tepenin yarıçapı, tepenin boyu (m). `climb`: yolun noktaları, tepenin ortasına göre (x, z), aşağıdan
## yukarıya; üstü boş kalır, kenarına fenerler dizilir, şeridini `lay` serer. `seen_from`: bakanın yönü.
func setup(theme: CastleTheme, size: Vector3, climb: PackedVector2Array, seen_from: Vector2) -> void:
	_theme = theme
	way = climb
	_at_sea = theme.outside == CastleTheme.Outside.SEA
	top = size.x
	wide = size.y
	high = size.z
	_random.seed = theme.id.hash()
	_turn = _random.randf() * TAU
	_raise()
	_scatter(seen_from.angle())
	_light()

## Yamacın o yerdeki yüksekliği (m).
func height(at: Vector2) -> float:
	var angle := at.angle()
	var reach := wide * (1.0 + 0.08 * sin(angle * 3.0 + _turn) + 0.05 * sin(angle * 5.0 + _turn * 2.0))
	var t := clampf((at.length() - top) / (reach - top), 0.0, 1.0)
	var bump := 0.055 * sin(at.x * 0.36 + _turn) * sin(at.y * 0.31) * sin(PI * t)
	return high * (0.5 + 0.5 * cos(PI * pow(t, 0.82)) + bump)

## Yolun bir parçası; yamacı izler.
func lay(points: PackedVector2Array) -> MeshInstance3D:
	var line := PackedVector3Array()
	for point in points:
		line.append(Vector3(point.x, WAY, point.y))
	var node := MeshInstance3D.new()
	node.mesh = MeadowMesh.road(line, height)
	node.material_override = MeadowMesh.road_paint(_theme, WAY)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = WAY_LIFT
	add_child(node)
	return node

## Köşelerden geçen yumuşak yol; noktaları `step` metre aralıklıdır.
static func bend(corners: PackedVector2Array, step := 2.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners.size() - 1:
		var before := corners[maxi(i - 1, 0)]
		var after := corners[mini(i + 2, corners.size() - 1)]
		var pieces := ceili(corners[i].distance_to(corners[i + 1]) / step)
		for k in pieces:
			out.append(corners[i].cubic_interpolate(corners[i + 1], before, after, float(k) / pieces))
	out.append(corners[-1])
	return out

func _raise() -> void:
	var points := PackedVector3Array([Vector3(0.0, height(Vector2.ZERO), 0.0)])
	for ring in RINGS:
		# Düzlük tek halkadır, gerisi yamaçta.
		var away := top if ring == 0 else lerpf(top, wide * 1.14, float(ring) / (RINGS - 1))
		for k in AROUND:
			var spot := Vector2.from_angle(TAU * k / AROUND) * away
			points.append(Vector3(spot.x, height(spot), spot.y))
	var faces := PackedInt32Array()
	for k in AROUND:
		var next := (k + 1) % AROUND
		faces.append_array([0, 1 + k, 1 + next])
		for ring in RINGS - 1:
			var here := 1 + ring * AROUND
			var out := here + AROUND
			faces.append_array([here + k, out + k, out + next, here + k, out + next, here + next])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in points:
		tool.set_smooth_group(0)
		tool.set_color(_tint(point.y))
		tool.add_vertex(point)
	for corner in faces:
		tool.add_index(corner)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = CastleSurroundings.soil(_theme)
	if _at_sea:
		(node.material_override as ShaderMaterial).set_shader_parameter(&"grass", SAND)
		(node.material_override as ShaderMaterial).set_shader_parameter(&"snowy", true)   # kumda ot çizgisi yoktur
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

## Adanın kumu yukarıda ota döner; köşe rengi kumunkiyle çarpılır.
func _tint(y: float) -> Color:
	if not _at_sea:
		return Color.WHITE
	var green := _theme.grass.darkened(0.25)
	return Color.WHITE.lerp(Color(green.r / SAND.r, green.g / SAND.g, green.b / SAND.b), smoothstep(SHORE, SHORE * 2.2, y))

func _scatter(front: float) -> void:
	var groves: Array[float] = []
	for i in 9:
		groves.append(front + (_random.randf_range(FRONT, TAU - FRONT) if i % 3 else (1.0 if i % 2 else -1.0) * _random.randf_range(0.3, FRONT)))
	for i in 900:
		if trees.size() == TREES and bushes.size() == BUSHES and rocks.size() == ROCKS:
			break
		var kind := i % 3
		var angle := front + (_random.randf_range(-FRONT, FRONT) if i % 2 else _random.randf() * TAU)
		if kind == 0:
			angle = groves[i % groves.size()] + _random.randf_range(-0.22, 0.22)
		var spot := Vector2.from_angle(angle) * lerpf(top + 1.5, wide * 0.95, sqrt(_random.randf()) if kind == 0 else _random.randf())
		var y := height(spot)
		if _is_near_way(spot, WAY * 0.5 + (2.2 if kind == 0 else 1.1)) or (_at_sea and y < SHORE * 1.4 and kind < 2):
			continue
		var turn := Basis(Vector3.UP, _random.randf() * TAU)
		var size := _random.randf_range(0.65, 1.15)
		match kind:
			0:
				var ahead := absf(angle_difference(front, angle)) < FRONT
				if trees.size() < TREES and not (ahead and y + size * TREE_TALL > high + 0.8):
					trees.append(Transform3D(turn.scaled(Vector3.ONE * size), Vector3(spot.x, y - 0.1, spot.y)))
			1:
				if bushes.size() < BUSHES:
					bushes.append(Transform3D(turn.scaled(Vector3.ONE * size * BUSH), Vector3(spot.x, y - BUSH_SUNK * size * BUSH, spot.y)))
			2:
				if rocks.size() < ROCKS:
					rocks.append(Transform3D(turn.scaled(Vector3(1.0, _random.randf_range(0.7, 1.2), 1.0) * size * 1.25), Vector3(spot.x, y, spot.y)))
	var bush := DistantCastle.mesh_in(CastleSurroundings.TREE.instantiate())
	add_child(LowPoly.many(CastleSurroundings.tree(_theme), trees, null))
	add_child(LowPoly.many(bush, bushes, CastlePaint.material(_theme, (bush.surface_get_material(0) as BaseMaterial3D).albedo_texture)))
	add_child(LowPoly.many(rock(ROCK * _theme.stone, _cap()), rocks))

func _is_near_way(spot: Vector2, gap: float) -> bool:
	for point in way:
		if point.distance_to(spot) < gap:
			return true
	return false

## Kayanın üstünde biten: kar, yosun ya da otun kendisi.
func _cap() -> Color:
	return CastleModelMesh.SNOW if _theme.cold else (ROCK * _theme.stone).lerp(_theme.grass, 0.55)

## Yarısı gömülü, köşeli kaya; yarıçapı 1 m kadardır, üstü `cap` rengindedir.
static func rock(stone: Color, cap: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	var random := RandomNumberGenerator.new()
	random.seed = 4
	const SIDES := 7
	var rings: Array[PackedVector3Array] = []
	for level: Vector2 in [Vector2(1.0, -0.3), Vector2(0.92, 0.35), Vector2(0.55, 0.78)]:
		var ring := PackedVector3Array()
		for k in SIDES:
			var way := Vector2.from_angle(TAU * (k + random.randf_range(-0.22, 0.22)) / SIDES) * level.x * random.randf_range(0.80, 1.12)
			ring.append(Vector3(way.x, level.y + random.randf_range(-0.10, 0.10), way.y * 0.82))
		rings.append(ring)
	for i in 2:
		for k in SIDES:
			var next := (k + 1) % SIDES
			var shade := stone.darkened(random.randf_range(0.0, 0.16)) if i == 0 else stone.lightened(random.randf_range(0.0, 0.10))
			pen.triangle(rings[i + 1][k], rings[i + 1][next], rings[i][next], shade)
			pen.triangle(rings[i + 1][k], rings[i][next], rings[i][k], shade)
	for k in range(1, SIDES - 1):
		pen.triangle(rings[2][0], rings[2][k + 1], rings[2][k], cap)
	return pen.commit()

## Yolun kenarındaki fenerler; yukarıdakiler yeri de aydınlatır.
func _light() -> void:
	var gone := LAMP_EVERY * 0.6
	for i in range(1, way.size() - 1):
		gone += way[i].distance_to(way[i - 1])
		if gone < LAMP_EVERY:
			continue
		gone = 0.0
		var side := (way[i + 1] - way[i]).normalized().orthogonal() * (WAY * 0.5 + 0.35) * (1.0 if lamps.size() % 2 else -1.0)
		var at := way[i] + side
		lamps.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU), Vector3(at.x, height(at), at.y)))
	var pole := LowPoly.new()
	pole.lathe(PackedVector2Array([Vector2(0.07, 1.25), Vector2(0.11, -0.4)]), 5, GetawayRoad.POST_WOOD)
	pole.lathe(PackedVector2Array([Vector2(0.0, 1.98), Vector2(0.30, 1.72), Vector2(0.0, 1.72)]), 5, LowPoly.IRON)
	pole.lathe(PackedVector2Array([Vector2(0.0, 1.29), Vector2(0.22, 1.29), Vector2(0.0, 1.20)]), 5, LowPoly.IRON)
	add_child(LowPoly.many(pole.commit(), lamps))
	var flame := LowPoly.new()
	flame.lathe(PackedVector2Array([Vector2(0.20, 1.72), Vector2(0.17, 1.29)]), 5, Color.WHITE)
	add_child(LowPoly.many(flame.commit(), lamps, CastleModel.lit_glass(_theme)))
	for i in mini(POOLS, lamps.size()):
		var lamp := OmniLight3D.new()
		lamp.light_color = _theme.flame
		lamp.light_energy = 3.2
		lamp.light_specular = 0.0
		lamp.omni_range = 8.5
		lamp.position = lamps[-1 - i].origin + Vector3.UP * 1.6
		add_child(lamp)
