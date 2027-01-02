class_name Puddles
extends Node3D
## Çukurlarda biriken su: yağmurlu avluda göğü ve şimşeği yansıtır, içine düşen damlaların halkaları yayılır; denizin
## bastığı mahzende sular çekilince geride kalır. Basanın ayağından sıçrar. Yerlerini plandan bulur. Yalnız görüntüdür:
## kaydırmaz, sesi adımın kendi sesidir.

const EVERY := 34.0               # m², avlunun bu kadarına bir birikinti
const WIDE := Vector2(1.5, 3.2)   # m, eni
const NARROW := Vector2(0.5, 0.8) # boyunun enine oranı
const APART := 3.0                # m
const LIFT := 0.012               # m, çimin üstünde
const SHORE := 0.80               # suyun kenarı, yarı boyunun payı; puddle.gdshader içindekiyle aynıdır
const DROPS := 1.1                # m² başına, yere çarpıp sıçrayan damla
const DROPS_MOST := 700
const DROP := Color(0.78, 0.88, 1.0, 0.55)
## Mahzende kalanlar.
const LEFT_EVERY := 11.0            # m², bir birikinti
const LEFT_FROM_WALL := 1.35        # m, kıyısı duvarın ortasından; dibindeki mercanın altına girmez
const LEFT_DRIPS := 0.10            # tavandan tek tük damlar

## Mahzende kalan birikintilerin boyası; deniz yükselince solarlar.
var sea_paint: ShaderMaterial

var _spots: Array[Transform3D] = []

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = theme.id.hash()
	var sea_rooms := flooded(layout)
	if not sea_rooms.is_empty():
		var heaps := RoomHeaps.places(layout, theme)
		var full := FloorWorks.boxes(FloorWorks.places(layout, heaps))
		for heap: Transform3D in heaps.get(RoomSets.Heap.CORAL, []):
			full.append(heap * RoomHeapMesh.BOX)
		for room in sea_rooms:
			_spots.append_array(left_behind(layout, room, random, full))
	if not _spots.is_empty():
		var sea := pools(_spots)
		sea_paint = sea.material_override
		sea_paint.set_shader_parameter(&"drips", LEFT_DRIPS)
		sea_paint.set_shader_parameter(&"sea", 1.0)
		add_child(sea)
	if theme.weather != CastleTheme.Weather.DRIZZLE:
		return
	var rained: Array[Transform3D] = []
	if Gargoyles.is_spouting(theme):
		rained.append_array(Gargoyles.pools(layout))
	for yard in YardMeadow.yards(layout):
		rained.append_array(spots(layout, yard, random, rained))
		add_child(_patter(yard))
	add_child(pools(rained))
	_spots.append_array(rained)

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

## Birikintilerin yerleri: çoğu patikaların çukurunda, gerisi çimin ortasında; `others`a yaklaşmazlar.
static func spots(layout: LevelLayout, yard: LevelLayout.Room, random: RandomNumberGenerator, others: Array[Transform3D] = []) -> Array[Transform3D]:
	var hollows: Array[Vector2] = []
	var roads := YardMeadow.paths(layout, yard)
	var height := yard.floor_y() + YardMeadow.top(yard) + LIFT
	for road in roads:
		for i in range(3, road.size() - 2, 4):
			hollows.append(Vector2(road[i].x, road[i].z) + Vector2.from_angle(random.randf() * TAU) * 0.5)
	for i in int(yard.rect.get_area() / 6.0):
		hollows.append(yard.rect.position + yard.rect.size * Vector2(random.randf(), random.randf()))
	var beds := FlowerBeds.as_roads(layout, yard)
	var out: Array[Transform3D] = []
	for hollow in hollows:
		if out.size() >= int(yard.rect.get_area() / EVERY):
			break
		var next := pool(Vector3(hollow.x, height, hollow.y), random)
		if YardMeadow.is_free(layout, yard, hollow, beds, next.basis.x.length() * 0.45) and out.all(func(o: Transform3D) -> bool: return o.origin.distance_to(next.origin) > APART) and others.all(func(o: Transform3D) -> bool: return o.origin.distance_to(next.origin) > APART):
			out.append(next)
	return out

## Gel-gitin bastığı odalar.
static func flooded(layout: LevelLayout) -> Array[LevelLayout.Room]:
	var out: Array[LevelLayout.Room] = []
	for p in layout.points:
		if p.tag == &"tide" and p.zone.has_volume():
			for room in layout.rooms:
				var middle := room.rect.get_center()
				if p.zone.has_point(Vector3(middle.x, room.floor_y() + 0.5, middle.y)):
					out.append(room)
	return out

## Sular çekilince odada kalan birikintiler: eşyaların ve `full` yığınlarının arasında, duvarlardan uzakta.
static func left_behind(layout: LevelLayout, room: LevelLayout.Room, random: RandomNumberGenerator, full: Array[AABB] = []) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var ground := room.rect.grow(-LEFT_FROM_WALL)
	var taken := full.duplicate()
	for p in layout.pieces:
		if p.room == room.id:
			taken.append(p.box())
	for s in layout.stairs:
		taken.append(s.box())
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LOOT and p.room == room.id:
			taken.append(AABB(p.pos, Vector3.ZERO).grow(0.4))
	for i in int(room.rect.get_area()):
		if out.size() >= int(room.rect.get_area() / LEFT_EVERY):
			break
		var next := pool(Vector3(random.randf_range(ground.position.x, ground.end.x), room.floor_y() + LevelLayout.FLOOR_TOP + LIFT, random.randf_range(ground.position.y, ground.end.y)), random)
		var covers := next * AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.3, 1.0))
		var flat := Rect2(covers.position.x, covers.position.z, covers.size.x, covers.size.z)
		if not ground.encloses(flat) or not FloorRugs.is_floor(layout, room, flat) or taken.any(covers.intersects):
			continue
		if out.all(func(o: Transform3D) -> bool: return o.origin.distance_to(next.origin) > APART):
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
