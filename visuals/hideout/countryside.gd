class_name Countryside
extends Node3D
## Değirmenin çevresi: avludan çıkıp uzaklaşan yol, buğday tarlası, korular, uzak tepeler ve yolun ucundaki tepede
## haritadan seçilen şato. Çarpışması yoktur; avludan çıkılmadığı için hep uzaktan görünür.

const GROUND := CastleSurroundings.GROUND_Y
const ROAD_WIDE := 4.6     # m
const ROAD_STEP := 2.5
const TREES := 90
const OPEN := 9.0          # m, yolun iki yanında ağaçsız kalan yer
const TUFTS := 520
const BLOOMS := 130
const FIELD := Rect2(8.0, -12.0, 26.0, 30.0)   # m, tarla; avlunun güneydoğu köşesinden
const ROWS := 1.15         # m, tarlanın sıraları
const WHEAT := Color("d9a840")
const HILLS := 11
const FAR_CASTLE := Vector2(-20.0, 96.0)       # m, avlunun çıkışından
const FAR_SIZE := 30.0     # m
const FAR_HILL := 9.0

var _theme: CastleTheme
var _road := PackedVector3Array()
var _yard: Rect2
var _castle: Node3D
var _day := 0

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_theme = theme
	var random := RandomNumberGenerator.new()
	random.seed = theme.id.hash()
	_yard = YardMeadow.yards(layout)[0].rect
	var house := _yard
	for room in layout.rooms:
		house = house.merge(room.rect)
	var gate := gate_of(layout, _yard)
	_road = road(gate)
	_lay_road(random)
	_raise_hills(gate, random)
	_plant(house, gate, random)
	_grow(house, random)
	_sow(random)
	_fence()
	_castle = Node3D.new()
	_castle.position = Vector3(gate.x + FAR_CASTLE.x, GROUND + FAR_HILL - 0.8, gate.y + FAR_CASTLE.y)
	add_child(_castle)
	EventBus.hideout_changed.connect(func(state: Dictionary) -> void: show_castle(state.get("castle", 0)))

## Avlunun çitsiz kenarının ortası.
static func gate_of(layout: LevelLayout, yard: Rect2) -> Vector2:
	for key in layout.edges:
		if layout.edges[key] == LevelLayout.Edge.ROAD:
			var at := layout.edge_position(key)
			return Vector2(at.x, at.z)
	return Vector2(yard.get_center().x, yard.end.y)

## Uzaktaki şatoya kıvrılarak giden yol; y enidir.
static func road(gate: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var target := gate + FAR_CASTLE
	var bend := gate + Vector2(10.0, 34.0)
	var turn := gate + Vector2(-26.0, 52.0)
	var count := ceili(gate.distance_to(target) * 1.15 / ROAD_STEP)
	for i in count + 1:
		var spot := gate.bezier_interpolate(bend, turn, target, float(i) / count)
		out.append(Vector3(spot.x, ROAD_WIDE, spot.y))
	return out

func _lay_road(random: RandomNumberGenerator) -> void:
	var dirt := YardMeadow.DIRT.lerp(_theme.grass, 0.25)
	var node := MeshInstance3D.new()
	node.mesh = MeadowMesh.road([_road], dirt, dirt.lerp(_theme.grass.darkened(0.3), 0.5), random)
	node.material_override = LowPoly.earth()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.y = GROUND + 0.02
	add_child(node)

func _is_near_road(spot: Vector2, gap: float) -> bool:
	for point in _road:
		if Vector2(point.x, point.z).distance_to(spot) < gap:
			return true
	return false

## Ufka doğru alçalan yuvarlak tepeler; en önemlisinin üstünde şato durur.
func _raise_hills(gate: Vector2, random: RandomNumberGenerator) -> void:
	var pen := LowPoly.new()
	var middle := _yard.get_center()
	_mound(pen, gate + FAR_CASTLE, 30.0, FAR_HILL, 0.0, random)
	for i in HILLS:
		var way := Vector2.from_angle(TAU * (i + random.randf_range(-0.2, 0.2)) / HILLS)
		var at := middle + way * random.randf_range(78.0, 100.0)
		var wide := random.randf_range(20.0, 34.0)
		if at.distance_to(gate + FAR_CASTLE) > wide + 22.0:
			_mound(pen, at, wide, random.randf_range(4.0, 8.5), random.randf_range(0.0, 0.12), random)
	var node := MeshInstance3D.new()
	node.mesh = pen.commit()
	node.material_override = LowPoly.earth()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _mound(pen: LowPoly, at: Vector2, wide: float, high: float, shade: float, random: RandomNumberGenerator) -> void:
	var line := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		line.append(Vector2(wide * t, high * (0.5 + 0.5 * cos(PI * t))))
	pen.place = Transform3D(Basis(Vector3.UP, random.randf() * TAU), Vector3(at.x, GROUND - 0.05, at.y))
	pen.lathe(line, 18, _theme.grass.darkened(0.30 + shade))
	pen.place = Transform3D.IDENTITY

## Korular: evin arkasında sık, yolun iki yanında seyrek; uzaktaki şatonun önü açıktır.
func _plant(house: Rect2, gate: Vector2, random: RandomNumberGenerator) -> void:
	var spots: Array[Transform3D] = []
	var view := FAR_CASTLE.angle()
	var middle := house.get_center()
	var groves: Array[Vector2] = []
	for i in 14:
		groves.append(middle + Vector2.from_angle(random.randf() * TAU) * random.randf_range(34.0, 62.0))
	for i in TREES * 6:
		if spots.size() == TREES:
			break
		var at := groves[i % groves.size()] + Vector2.from_angle(random.randf() * TAU) * random.randf_range(1.0, 9.0)
		if i % 3 == 0:
			at = middle + Vector2.from_angle(random.randf_range(PI * 1.05, PI * 1.95)) * random.randf_range(24.0, 60.0)
		var ahead := at - gate
		if house.grow(6.0).has_point(at) or _is_near_road(at, OPEN) or _field().grow(2.0).has_point(at):
			continue
		if ahead.y > 0.0 and absf(angle_difference(ahead.angle(), view)) < 0.24:
			continue
		spots.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(1.0, 1.9)), Vector3(at.x, GROUND, at.y)))
	var tree := DistantCastle.mesh_in(CastleSurroundings.TREE.instantiate())
	add_child(LowPoly.many(tree, spots, CastlePaint.material(_theme, (tree.surface_get_material(0) as BaseMaterial3D).albedo_texture)))

func _paint() -> ShaderMaterial:
	var paint := YardMeadow.paint(_theme)
	paint.set_shader_parameter(&"feet", YardMeadow.feet(get_tree()))
	return paint

## Çitin hemen ardındaki otlar ve kır çiçekleri; uzaklaştıkça seyrekleşir.
func _grow(house: Rect2, random: RandomNumberGenerator) -> void:
	var tufts: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	while tufts.size() < TUFTS or blooms.size() < BLOOMS:
		var side := random.randi() % 3        # doğu, güney, batı: kuzeyde evin arkası var
		var away := 0.5 + pow(random.randf(), 1.7) * 24.0
		var along := random.randf()
		var at := Vector2(lerpf(_yard.position.x - 14.0, _yard.end.x + 14.0, along), _yard.end.y + away)
		if side != 1:
			at = Vector2(_yard.end.x + away if side == 0 else _yard.position.x - away, lerpf(_yard.position.y, _yard.end.y + 10.0, along))
		if house.has_point(at) or _is_near_road(at, ROAD_WIDE * 0.5) or _field().has_point(at):
			continue
		var stand := Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.9, 1.8)), Vector3(at.x, GROUND, at.y))
		if blooms.size() < BLOOMS and random.randf() < 0.25:
			blooms.append(stand)
		elif tufts.size() < TUFTS:
			tufts.append(stand)
	add_child(LowPoly.many(MeadowMesh.tuft(), tufts, _paint(), [Color.WHITE]))
	add_child(LowPoly.many(MeadowMesh.bloom(_theme.bloom), blooms, _paint(), _theme.petals))

func _field() -> Rect2:
	return Rect2(_yard.end + FIELD.position, FIELD.size)

## Sıra sıra buğday, ortasında korkuluk, biçilen kenarında saman balyaları.
func _sow(random: RandomNumberGenerator) -> void:
	var field := _field()
	var spots: Array[Transform3D] = []
	for row in floori(field.size.x / ROWS):
		for k in floori(field.size.y / 0.8):
			var at := field.position + Vector2(row * ROWS + random.randf_range(-0.15, 0.15), k * 0.8 + random.randf_range(-0.2, 0.2))
			var size := Vector3(1.5, random.randf_range(2.3, 3.1), 1.5)
			spots.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU) * Basis.from_scale(size), Vector3(at.x, GROUND, at.y)))
	var wheat := _paint()
	wheat.set_shader_parameter(&"grass", WHEAT)
	add_child(LowPoly.many(MeadowMesh.tuft(), spots, wheat, [Color.WHITE]))
	_stand(&"decor/scarecrow", field.position + field.size * Vector2(0.22, 0.42), -1.9, 1.35)
	for spot: Vector2 in [Vector2(-3.0, 4.0), Vector2(-4.4, 8.5), Vector2(-2.4, 14.0)]:
		_stand(&"decor/hay_bale", field.position + spot, random.randf() * TAU, 1.3)

func _stand(model: StringName, at: Vector2, turn: float, size: float) -> void:
	var piece := LevelKit.create(model)
	piece.position = Vector3(at.x, GROUND, at.y)
	piece.rotation.y = turn
	piece.scale = Vector3.ONE * size
	add_child(piece)

## Yolun iki yanında avludan uzaklaşan çit; bazı parçaları eksiktir.
func _fence() -> void:
	var spots: Array[Transform3D] = []
	for i in range(3, 20):
		var here := Vector2(_road[i].x, _road[i].z)
		var way := (Vector2(_road[i + 1].x, _road[i + 1].z) - here).normalized()
		for side: float in [-1.0, 1.0]:
			if (i * 7 + int(side)) % 6 == 0:
				continue
			var at := here + way.orthogonal() * side * (ROAD_WIDE * 0.5 + 1.1)
			spots.append(Transform3D(Basis(Vector3.UP, -way.angle()).scaled(Vector3(ROAD_STEP / 2.0, 1.0, 1.0)), Vector3(at.x, GROUND, at.y)))
	var rail := DistantCastle.mesh_in(LevelKit.create(&"decor/fence"))
	add_child(LowPoly.many(rail, spots, CastlePaint.material(_theme, (rail.surface_get_material(0) as BaseMaterial3D).albedo_texture)))

## Haritadan seçilen şato yolun ucundaki tepede görünür, pencereleri yanar.
func show_castle(day: int) -> void:
	if day == _day or day < 1:
		return
	_day = day
	for old in _castle.get_children():
		old.queue_free()
	var theme := CastleThemes.for_day(day)
	var shape := CastleModelMesh.new(DistantCastle.plan_of(day), theme)
	var size := FAR_SIZE / CastleModelMesh.CASTLE
	for lit: bool in [false, true]:
		var part := MeshInstance3D.new()
		part.mesh = shape.panes() if lit else shape.keep()
		part.material_override = CastleModel.lit_glass(theme) if lit else LowPoly.paint()
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.scale = Vector3.ONE * size
		part.position.y = -CastleModelMesh.LAND * size
		_castle.add_child(part)
	# Önü yola bakar.
	_castle.rotation.y = Vector2(0.0, -1.0).angle_to(FAR_CASTLE) * -1.0
