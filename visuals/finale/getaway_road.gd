class_name GetawayRoad
extends Node3D
## Şatodan ormana giden yol ve iki yanı: ağaçlar, ot, şatonun kendine özgü eşyaları, fener direkleri. Birkaç parçadır;
## arkada kalan parça öne taşınır, yol bitmez. Yol +Z'ye gider; kamera -X yanından bakar, uzun şeyler +X yanındadır.

const PART := 24.0         # m, bir parçanın boyu
const PARTS := 7
const BEHIND := 2          # kamyonetin arkasında kalan parça sayısı
const HALF := 2.3          # m, yolun yarı eni
const TREES := 30
const TREE_NEAR := 7.5     # m, yolun ortasına en yakın ağaç; kamera arada kalan yerden bakar
const TREE_FAR := 32.0
const TUFTS := 130
const BUSHES := 9
const PUDDLES := 4         # yağmurda, bir parçada
const BUSH_NEAR := 6.2     # m
const WILD := 24.0         # m, otların üçte biri buraya kadar yayılır
const BLOOMS := 14
const STONES := 26
const PEBBLE := Color("8f8a96")
const POST := Vector3(2.9, 2.05, 6.0)   # m, fener direğinin yeri ve boyu
const POST_WOOD := Color("5a4632")
const AIR := Vector3(26.0, 9.0, 44.0)   # m, kamyonetin çevresinde yağan havanın kutusu
const BREATH := 3.0        # sn, bir kar tanesinin en uzun ömrü
## Yol kenarındaki eşyalar; ilk sıradaki sık, sonraki seyrek çıkar.
const ROADSIDE: Dictionary[StringName, Array] = {
	&"cat_castle": [&"decor/fence", &"decor/hay_bale"],
	&"goose_manor": [&"decor/scarecrow", &"decor/hay_bale", &"decor/fence"],
	&"clock_tower": [&"decor/gear_large", &"decor/clock_face_large", &"decor/gear_medium"],
	&"portrait_house": [&"decor/easel", &"decor/candelabra_floor"],
	&"opera_castle": [&"decor/timpani", &"decor/cello", &"decor/music_stand"],
	&"pirate_fort": [&"decor/rowboat", &"decor/ship_wheel"],
	&"ice_castle": [&"decor/snowman", &"decor/snow_pile"],
	&"toy_castle": [&"decor/toy_train", &"decor/rocking_horse", &"decor/toy_ball", &"decor/toy_block_heart"],
	&"alchemist_castle": [&"decor/cauldron", &"furniture/barrel_large"],
	&"dragon_castle": [&"decor/cannonballs", &"decor/gold_pile_small"],
}

var _theme: CastleTheme
var _parts: Array[Node3D] = []
var _ground: MeshInstance3D
var _way: ArrayMesh
var _weather: CastleWeather
var _tree: Mesh
var _random := RandomNumberGenerator.new()

func setup(theme: CastleTheme) -> void:
	_theme = theme
	_random.seed = theme.id.hash()
	_ground = _land()
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground)
	for i in PARTS:
		var part := Node3D.new()
		add_child(part)
		_parts.append(part)
		part.add_child(_pave())
		_line_with(part)
		_light(part)
	_blow()
	follow(0.0)

## `z`: kamyonetin yolda geldiği yer.
func follow(z: float) -> void:
	var first := floori(z / PART) - BEHIND
	for k in range(first, first + PARTS):
		var part := _parts[posmod(k, PARTS)]
		part.position.z = k * PART
		part.visible = k >= 0
	_ground.position.z = snappedf(z, PART) + 40.0
	if _weather:
		_weather.position.z = z + 8.0

# ---- Ormanda ayrı, denizde ayrı olanlar ---------------------------------------------

## Yolun altındaki geniş zemin.
func _land() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(260.0, 320.0)
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = CastleSurroundings.soil(_theme)
	return node

## Bir parçanın yolu. Bütün parçalarınki birdir.
func _pave() -> MeshInstance3D:
	if _way == null:
		_way = MeadowMesh.road(PackedVector3Array([Vector3(0.0, HALF * 2.0, 0.0), Vector3(0.0, HALF * 2.0, PART)]))
		_way.surface_set_material(0, MeadowMesh.road_paint(_theme, HALF * 2.0))
	var road := MeshInstance3D.new()
	road.mesh = _way
	road.position.y = 0.035
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return road

## Yola saçılan taşlar.
func _stones() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in STONES:
		var at := Vector3(_random.randf_range(-HALF, HALF) * 1.25, 0.03, _random.randf_range(0.4, PART - 0.4))
		out.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.05, 0.15)), at))
	return out

## Yolun iki yanı.
func _line_with(part: Node3D) -> void:
	var bush := DistantCastle.mesh_in(CastleSurroundings.TREE.instantiate())
	var leaves := CastlePaint.material(_theme, (bush.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	var meadow := YardMeadow.paint(_theme)
	meadow.set_shader_parameter(&"feet", YardMeadow.feet(get_tree()))
	var snowy := _theme.weather == CastleTheme.Weather.SNOW
	if _tree == null:
		_tree = CastleSurroundings.tree(_theme)
	part.add_child(LowPoly.many(_tree, _trees(), null, [], true))
	part.add_child(LowPoly.many(bush, _bushes(), leaves))
	part.add_child(LowPoly.many(MeadowMesh.heap() if snowy else MeadowMesh.tuft(), _tufts(TUFTS / (6 if snowy else 1)), meadow, [YardMeadow.SNOW]))
	part.add_child(LowPoly.many(MeadowMesh.bloom(_theme.bloom), _tufts(BLOOMS), meadow, _theme.petals))
	var dirt := YardMeadow.soil(_theme)
	part.add_child(LowPoly.many(MeadowMesh.stone(), _stones(), meadow, [PEBBLE.lerp(dirt, 0.2), PEBBLE.lerp(dirt, 0.45), PEBBLE.lerp(dirt, 0.7)]))
	if _theme.weather == CastleTheme.Weather.DRIZZLE:
		var hollows: Array[Transform3D] = []
		for i in PUDDLES:
			hollows.append(Puddles.pool(Vector3(_random.randf_range(-1.0, 1.0) * HALF, 0.05, (i + _random.randf_range(0.2, 0.8)) * PART / PUDDLES), _random))
		part.add_child(Puddles.pools(hollows))
	for i in 3:
		_stand(part, Vector3(_random.randf_range(4.2, 5.6), 0.0, 9.5 + i * 5.5 + _random.randf_range(-1.2, 1.2)), -PI / 2.0 + _random.randf_range(-0.5, 0.5))

func _trees() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in TREES:
		var side := -1.0 if i % 2 else 1.0
		var away := lerpf(TREE_NEAR, TREE_FAR, pow(_random.randf(), 1.4))
		var size := _random.randf_range(1.0, 1.7) + away * 0.02
		out.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(side * (away + size), 0.0, _random.randf() * PART)))
	return out

## Ağaçların arasındaki çalılar. Kameranın yanındakiler ağaçlar kadar geride durur.
func _bushes() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in BUSHES:
		var side := -1.0 if i % 3 == 0 else 1.0
		var size := _random.randf_range(0.8, 1.35) * CastleHill.BUSH
		var away := (TREE_NEAR if side < 0.0 else BUSH_NEAR) + _random.randf() * 9.0
		out.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(side * away, -CastleHill.BUSH_SUNK * size, _random.randf() * PART)))
	return out

func _tufts(count: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in count:
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(side * (HALF + 0.1 + pow(_random.randf(), 1.8) * (6.0 if i % 3 else WILD)), 0.0, _random.randf() * PART)
		out.append(Transform3D(Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * _random.randf_range(0.9, 1.7)), at))
	return out

# ---- Ortak --------------------------------------------------------------------------

## Yol kenarına şatonun eşyalarından birini koyar.
func _stand(part: Node3D, at: Vector3, turn: float) -> void:
	var choices := ROADSIDE[_theme.id]
	var pick := 0 if _random.randf() < 0.5 else _random.randi() % choices.size()
	var piece := LevelKit.create(choices[pick])
	piece.position = at
	piece.rotation.y = turn
	part.add_child(piece)

## Yolun kenarında, ucundan fener sarkan eğri direk; kamyonet geçerken ışığı üstünden kayar.
func _light(part: Node3D) -> void:
	var pen := LowPoly.new()
	pen.place = Transform3D(Basis(Vector3.BACK, 0.06), Vector3.ZERO)
	pen.lathe(PackedVector2Array([Vector2(0.0, POST.y + 0.3), Vector2(0.055, POST.y + 0.3), Vector2(0.09, -0.1)]), 6, POST_WOOD)
	pen.place = Transform3D(Basis.IDENTITY, Vector3(-0.13, POST.y, 0.0))
	pen.strip(Vector2.ZERO, Vector2(-0.62, 0.0), 0.08, 0.0, 0.08, POST_WOOD)
	var post := MeshInstance3D.new()
	post.mesh = pen.commit()
	post.material_override = LowPoly.paint()
	post.position = Vector3(POST.x, 0.0, POST.z)
	part.add_child(post)
	var lantern: Node3D = OwnerView.LANTERN.instantiate()
	lantern.position = Vector3(-0.68, POST.y - 0.36, 0.0)
	lantern.scale = Vector3.ONE * 1.25
	post.add_child(lantern)
	var lamp := OmniLight3D.new()
	lamp.light_color = _theme.flame
	lamp.light_energy = 1.7
	lamp.omni_range = 7.5
	lamp.position = lantern.position + Vector3.UP * 0.2
	post.add_child(lamp)

## Kar, yağmur ve kor kamyonetin çevresinin her yerinde belirir, kısa yaşar; kamyonet hızlıdır, yukarıdan inmesi beklenmez.
func _blow() -> void:
	if not CastleWeather.KINDS.has(_theme.weather):
		return
	_weather = CastleWeather.new()
	add_child(_weather)
	_weather.setup(_theme, AABB(Vector3(-AIR.x / 2.0, 0.0, 0.0), AIR))
	_weather.position = Vector3(0.0, AIR.y / 2.0, 0.0)
	_weather.lifetime = minf(_weather.lifetime, BREATH)
	_weather.preprocess = _weather.lifetime
	var m: ParticleProcessMaterial = _weather.process_material
	m.emission_box_extents = AIR / 2.0
	m.color_ramp = Particles.ramp([0.0, 0.15, 0.8, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
