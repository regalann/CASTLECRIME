extends CastleCase
## Üs: bütün duraklar yerinde, önleri ve üstleri boş, herkes her yere varır, kimse avludan dışarı çıkamaz.

## Bir yüzeyin üstünde duran duraklar ve duvardakiler.
const TOPS: Array[StringName] = [&"map", &"bench", &"rack", &"cards"]
const WALLS: Array[StringName] = [&"dart", &"trophies", &"hats", &"scores"]

func test_every_station_is_there() -> void:
	await open(CastleList.HIDEOUT, 0)
	var tags := level.markers(K.STATION).map(func(m: LevelMarker) -> StringName: return m.tag)
	tags.sort()
	var wanted: Array = TOPS + WALLS
	wanted.sort()
	equal("duraklar", tags, wanted)
	equal("durak grubu", get_tree().get_nodes_in_group(&"level_station").size(), wanted.size())
	for m in level.markers(K.STATION):
		equal("%s durağının odası" % m.tag, level.room_at(m.position), m.room)

## Üssün ötesi şatodur: eşya, engel, sahip ve zindan orada kalır.
func test_nothing_from_the_castles() -> void:
	await open(CastleList.HIDEOUT, 0)
	for kind: K in [K.LOOT, K.HIDE, K.OWNER_BED, K.HAZARD, K.SWITCH, K.TOOL, K.CELL, K.TREASURE, K.SAFE]:
		equal("üste %s noktası" % K.find_key(kind), level.markers(kind).size(), 0)

func test_everyone_can_walk_everywhere() -> void:
	await open(CastleList.HIDEOUT, 0)
	check_furniture()
	equal("doğma yeri", level.markers(K.PLAYER_SPAWN).size(), Tuning.MAX_PLAYERS)
	check("araba alanı yok", level.layout.extraction.has_volume())
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	check("şoför kapısına gidilemiyor", reaches(start, level.layout.driver_door, 0.6))
	for m in level.markers(K.PLAYER_SPAWN) + level.markers(K.PATROL):
		check("%s (%s) noktasına gidilemiyor" % [m.name, m.room], reaches(start, m.position, 0.3))
	for m in level.markers(K.STATION):
		if m.tag != &"cards":
			check("%s durağının önüne gidilemiyor" % m.tag, reaches(start, _front(m), 0.4))
	var seats: PackedVector3Array = level.tagged(K.STATION, &"cards")[0].settings["seats"]
	equal("sandalye", seats.size(), 4)
	for seat in seats:
		check("sandalyeye gidilemiyor: %s" % seat, reaches(start, seat, ARM))
	for r in level.layout.rooms:
		check("%s tek çıkışlı" % r.title, _exits(r) >= 2)
	check_tallest_player()

## Üste gelen, ilk bakışta kapıyı ve kulenin kanatlarını görür.
func test_arrivals_see_the_whole_mill() -> void:
	await open(CastleList.HIDEOUT, 0)
	var space := level.get_world_3d().direct_space_state
	var mill := level.layout.room_by_id(&"mill").rect
	for m in level.markers(K.PLAYER_SPAWN):
		var eye := m.position + Vector3.UP * 1.65
		for y: float in [2.0, 10.0]:
			var target := Vector3(mill.get_center().x, y, mill.end.y + 1.0)
			var way := target - eye
			check("%s kanatlara sırtını dönmüş" % m.name, m.basis.z.dot((way * Vector3(1, 0, 1)).normalized()) > 0.99)
			check("%s, kuleye çok yakın" % m.name, Vector2(way.x, way.z).length() > 8.0)
			if y > 3.0:
				check("%s kanatları göremiyor" % m.name, space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, target)).is_empty())

## Durakların üstüne ve önüne `interact/` eşya dizer: ayrılan yerde başka mobilya durmaz.
func test_stations_are_clear() -> void:
	await open(CastleList.HIDEOUT, 0)
	for p in level.layout.points:
		if p.kind != K.STATION:
			continue
		var m := level.tagged(K.STATION, p.tag)[0]
		check("%s durağının mobilyası yok" % m.tag, m.model != null and level.is_ancestor_of(m.model))
		var size: Vector2 = m.settings["size"]
		var room := AABB(Vector3(-size.x / 2.0, 0.02, -size.y / 2.0), Vector3(size.x, 0.9, size.y))
		if m.tag in WALLS:
			room = AABB(Vector3(-size.x / 2.0, -size.y / 2.0, 0.02), Vector3(size.x, size.y, 0.4))
		else:
			var at := m.position + m.basis.x * 0.2  # iki gözün arasındaki tahta değil
			var under := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.05, at + Vector3.DOWN * 0.1)
			check("%s bir yüzeyde durmuyor" % m.tag, not level.get_world_3d().direct_space_state.intersect_ray(under).is_empty())
			var top := m.position.y - m.floor_y
			check("%s cüceye yüksek: %.2f" % [m.tag, top], top >= 0.5 and top <= 1.2)
		_check_clear(String(m.tag), m.transform * room, p.piece)
		for o in level.layout.openings:
			for free in o.clearance():
				check("%s, %s|%s geçişinin önünde" % [m.tag, o.a, o.b], not free.intersects(m.transform * room))
	var dart := level.tagged(K.STATION, &"dart")[0]
	var line: float = dart.settings["line"]
	var foot := Vector3(-0.6, 0.15 - dart.position.y, 0.02)
	_check_clear("atış yolu", dart.transform * AABB(foot, Vector3(1.2, 2.2, line + 0.8)), _piece(&"hideout/dart_board"))
	near("atış çizgisi", _piece(&"hideout/dart_line").pos.distance_to(Vector3(dart.position.x, dart.floor_y, dart.position.z)), line, 0.01)

## Dişliler taşlara ve kanatların duvarına tam oturur; şoför kapısının yanı alet rafına boştur.
func test_the_mill_works() -> void:
	await open(CastleList.HIDEOUT, 0)
	var mill := level.layout.room_by_id(&"mill").rect
	equal("kule kare olmalı", mill.size, Vector2(12, 12))
	var gears := _piece(&"hideout/mill_gears")
	var whole := gears.transform() * LevelKit.bounds(gears.model)
	near("kanat mili duvara dayanır", whole.end.z, mill.end.y - LevelLayout.WALL, 0.02)
	near("kanat mili kulenin ortasındadır", gears.pos.x, mill.get_center().x, 0.001)
	check("dişliler tavandan taşıyor", whole.end.y < level.layout.room_by_id(&"mill").height)
	near("taşlar yan milin ucunda", (_piece(&"hideout/millstones").pos - gears.pos).distance_to(Vector3(4.6, 0, 0)), 0.0, 0.001)
	for p in level.layout.pieces:
		if p.model in [&"props/chandelier_long", &"hideout/map_table"]:
			check("%s kanat miline değiyor" % p.model, not p.box().intersects(AABB(Vector3(gears.pos.x - 0.3, 9.4, gears.pos.z), Vector3(0.6, 1.2, 6.1))))
	var door := level.layout.driver_door
	_check_clear("şoför kapısının", AABB(door + Vector3(0.5, 0.1, -1.0), Vector3(1.2, 2.0, 2.0)))
	for key in level.layout.edges:
		var at := level.layout.edge_position(key)
		if key.x > 0 and key.y == 0 and is_equal_approx(at.z, mill.end.y) and at.x > mill.position.x and at.x < mill.end.x:
			var model := String(level.layout.edge_model(key))
			check("kanatların duvarında açıklık var: %s" % model, not model.contains("window") and not model.contains("door"))

func _piece(model: StringName) -> LevelLayout.Piece:
	return level.layout.pieces.filter(func(p: LevelLayout.Piece) -> bool: return p.model == model)[0]

func _check_clear(what: String, room: AABB, own: LevelLayout.Piece = null) -> void:
	for p in level.layout.pieces:
		if p.box().size.y > 0.12 and p != own:
			check("%s yerinde %s duruyor" % [what, p.model], not room.intersects(p.box()))

func _front(m: LevelMarker) -> Vector3:
	var depth: float = 0.0 if m.tag in WALLS else m.settings["size"].y / 2.0
	var at := m.position + m.basis.z * (depth + 0.9)
	return Vector3(at.x, m.floor_y, at.z)

## Beş kişinin bütün boyunu alan dev, harita masasıyla dart tahtası arasında çömelmeden gezer.
func test_the_tallest_giant_stands_up() -> void:
	await open(CastleList.HIDEOUT, 0)
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_active(map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_navigation_mesh(region, level.bake_navigation(TALL_RADIUS, HeightRules.tallest_possible(Tuning.MAX_PLAYERS)))
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.map_force_update(map)
	var from := _front(level.tagged(K.STATION, &"map")[0])
	for tag: StringName in [&"dart", &"cards", &"trophies", &"hats"]:
		var to := _front(level.tagged(K.STATION, tag)[0])
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		check("dev %s durağına varamıyor" % tag, not path.is_empty() and path[-1].distance_to(to) < 1.0)
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)

## Çit alçaktır ama arkası kapalıdır; arabanın çıktığı yol da.
func test_nobody_leaves_the_yard() -> void:
	await open(CastleList.HIDEOUT, 0)
	await frames(1)
	var yard := level.layout.room_by_id(&"yard").rect
	var space := level.get_world_3d().direct_space_state
	var checked := 0
	for key in level.layout.edges:
		if level.layout.edges[key] not in [LevelLayout.Edge.FENCE, LevelLayout.Edge.ROAD]:
			continue
		var middle := level.layout.edge_position(key)
		var inside := Vector3(yard.get_center().x, 0, middle.z) if key.y == 1 else Vector3(middle.x, 0, yard.get_center().y)
		var out := (middle - inside).normalized()
		for side: float in [-1.9, 0.0, 1.9]:
			for y: float in [0.4, 1.6, 3.0, 7.0]:
				var at := middle + out.cross(Vector3.UP) * side + Vector3.UP * y
				var ray := PhysicsRayQueryParameters3D.create(at - out * 0.6, at + out * 0.6)
				check("avlu açık: %s" % at, not space.intersect_ray(ray).is_empty())
				checked += 1
	check("çit yok", checked > 100)
