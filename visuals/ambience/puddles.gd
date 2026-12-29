class_name Puddles
extends Node3D
## Yağmurlu avluda çukurlarda biriken su: göğü ve şimşeği yansıtır, içine düşen damlaların halkaları yayılır, basanın
## ayağından sıçrar. Yerlerini plandan bulur. Yalnız görüntüdür: kaydırmaz, sesi adımın kendi sesidir.

const EVERY := 34.0               # m², avlunun bu kadarına bir birikinti
const WIDE := Vector2(1.5, 3.2)   # m, eni
const NARROW := Vector2(0.5, 0.8) # boyunun enine oranı
const APART := 3.0                # m
const LIFT := 0.006               # m, çimin ve en üstteki patikanın üstünde
const SHORE := 0.80               # suyun kenarı, yarı boyunun payı; puddle.gdshader içindekiyle aynıdır
const DROPS := 1.1                # m² başına, yere çarpıp sıçrayan damla
const DROPS_MOST := 700
const DROP := Color(0.78, 0.88, 1.0, 0.55)

var _spots: Array[Transform3D] = []

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if theme.weather != CastleTheme.Weather.DRIZZLE:
		return
	var random := RandomNumberGenerator.new()
	random.seed = theme.id.hash()
	for yard in YardMeadow.yards(layout):
		_spots.append_array(spots(layout, yard, random))
		add_child(_patter(yard))
	add_child(pools(_spots))

static func pools(where: Array[Transform3D]) -> MultiMeshInstance3D:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = preload("puddle.gdshader")
	return LowPoly.many(sheet, where, paint)

## Ortası `at` olan, rastgele boyda ve yönde bir birikinti.
static func pool(at: Vector3, random: RandomNumberGenerator) -> Transform3D:
	var wide := random.randf_range(WIDE.x, WIDE.y)
	return Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled_local(Vector3(wide, 1.0, wide * random.randf_range(NARROW.x, NARROW.y))), at)

## Birikintilerin yerleri: çoğu patikaların çukurunda, gerisi çimin ortasında.
static func spots(layout: LevelLayout, yard: LevelLayout.Room, random: RandomNumberGenerator) -> Array[Transform3D]:
	var hollows: Array[Vector2] = []
	var roads := YardMeadow.paths(layout, yard)
	var height := yard.floor_y() + YardMeadow.top(yard) + MeadowMesh.road_lift(roads.size()) + LIFT
	for road in roads:
		for i in range(3, road.size() - 2, 4):
			hollows.append(Vector2(road[i].x, road[i].z) + Vector2.from_angle(random.randf() * TAU) * 0.5)
	for i in int(yard.rect.get_area() / 6.0):
		hollows.append(yard.rect.position + yard.rect.size * Vector2(random.randf(), random.randf()))
	var out: Array[Transform3D] = []
	for hollow in hollows:
		if out.size() >= int(yard.rect.get_area() / EVERY):
			break
		var next := pool(Vector3(hollow.x, height, hollow.y), random)
		if YardMeadow.is_free(layout, yard, hollow, [], next.basis.x.length() * 0.45) and out.all(func(o: Transform3D) -> bool: return o.origin.distance_to(next.origin) > APART):
			out.append(next)
	return out

## Yere çarpan damlalar: bir an belirip sönen küçük parıltılar.
func _patter(yard: LevelLayout.Room) -> GPUParticles3D:
	var drops := Particles.smoke(clampi(roundi(yard.rect.get_area() * DROPS), 8, DROPS_MOST), 0.22, 0.07, DROP, 0.6)
	drops.preprocess = drops.lifetime
	var motion: ParticleProcessMaterial = drops.process_material
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(yard.rect.size.x / 2.0, 0.0, yard.rect.size.y / 2.0)
	var middle := yard.rect.get_center()
	drops.position = Vector3(middle.x, yard.floor_y() + YardMeadow.top(yard) + 0.04, middle.y)
	drops.visibility_aabb = AABB(Vector3(-yard.rect.size.x / 2.0, -0.2, -yard.rect.size.y / 2.0), Vector3(yard.rect.size.x, 0.6, yard.rect.size.y))
	return drops

## Şatonun kendi konumundaki bu noktada su var mı?
func is_wet(at: Vector3) -> bool:
	return _spots.any(func(spot: Transform3D) -> bool:
		var inside := spot.affine_inverse() * at
		return Vector2(inside.x, inside.z).length() * 2.0 < SHORE)
