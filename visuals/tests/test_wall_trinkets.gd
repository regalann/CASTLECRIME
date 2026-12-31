extends TestCase
## Şatoların kendi duvar süsleri: boş duvarda, meşalenin yanında, hiçbir şeyin önünde değil; her şatonunki başka.

func _castle(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle.layout

func test_every_castle_has_its_own() -> void:
	var seen: Array[StringName] = []
	for day in range(1, Castles.count() + 1):
		var own := CastleThemes.for_day(day).trinkets
		equal("%d. şatonun duvar süsleri" % day, own.size(), 2)
		for kind in own:
			check("%s iki şatoda birden" % kind, kind not in seen)
			seen.append(kind)
			var box := LowPoly.model(StringName("decor/trinket_%s" % kind)).get_aabb()
			var grown := AABB(box.position * WallTrinkets.SIZE + Vector3.UP * WallTrinkets.MIDDLE * (1.0 - WallTrinkets.SIZE), box.size * WallTrinkets.SIZE)
			var reach := WallTrinkets.REACH
			check("%s ayrılan yerden taşıyor: %s" % [kind, grown], grown.position.x > reach.position.x and grown.end.x < reach.end.x and grown.position.y > reach.position.y and grown.end.y < reach.end.y and grown.end.z < reach.end.z)
	check("üssün duvarı şatonunki gibi süslü", CastleThemes.for_day(Castles.HIDEOUT).trinkets.is_empty())

func test_they_hang_on_free_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day)
		var theme := CastleThemes.for_day(day)
		var spots := WallTrinkets.places(layout, theme)
		var taken := WallTrinkets.in_use(layout, theme)
		var hung: Dictionary[StringName, Array] = {}
		var count := 0
		for kind: StringName in spots:
			for spot: Transform3D in spots[kind]:
				count += 1
				var at := spot * Vector3(0, 1.0, 0.6)
				var room := layout.occupant(floori(at.y / LevelLayout.STOREY), floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))
				var what := "%d. şato, %s, %s" % [day, kind, room.id if room else &"dışarısı"]
				check(what + ": evin içinde değil", not CastleWalls.is_outdoors(room) and not room.dead_end)
				var box := spot * WallTrinkets.REACH
				check(what + ": başka bir şeyin önünde", not taken.any(box.intersects))
				check(what + ": kapının ağzında", not layout.openings.any(func(o: LevelLayout.Opening) -> bool: return box.has_point(o.pos + Vector3.UP * 1.6)))
				if not hung.has(room.id):
					hung[room.id] = []
				check(what + ": iki süs iç içe", not hung[room.id].any(func(other: AABB) -> bool: return other.intersects(box)))
				hung[room.id].append(box)
				check(what + ": oda dolup taşmış", hung[room.id].size() <= WallTrinkets.MOST)
		check("%d. şatoda duvarlar boş: %d" % [day, count], count >= 30 and spots.size() == 2)

## Yalnız bakılan odadakiler çizilir, bir odadakiler hafiftir.
func test_they_stay_light() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day)
		var wall := WallTrinkets.new()
		add_child(wall)
		wall.setup(layout, CastleThemes.for_day(day))
		var paints := {}
		var seen: Dictionary[StringName, int] = {}
		for one: MeshInstance3D in wall.find_children("*", "MeshInstance3D", true, false):
			var room := layout.room_at(one.global_transform * Vector3(0, 1, 0.5))
			seen[room] = seen.get(room, 0) + one.mesh.get_faces().size() / 3
			paints[one.material_override] = true
			check("uzaktan da çiziliyor", one.visibility_range_end > 20.0 and one.visibility_range_end < 50.0)
		var most: int = seen.values().max()
		check("%d. şatoda bir odanın süsleri ağır: %d üçgen" % [day, most], most < 30000)
		equal("%d. şatoda süslerin boyası" % day, paints.size(), 1)
		wall.free()

## Ortası boşluğa açılan ya da tek küçük kilimi olan büyük salonun döşemesi çıplak kalmaz.
func test_vast_halls_are_not_bare() -> void:
	for pair: Array in [[4, &"upper"], [3, &"hall"], [6, &"gate"], [8, &"entrance"], [10, &"east_balcony"]]:
		var layout := _castle(pair[0])
		var room := layout.room_by_id(pair[1])
		var laid := 0.0
		for rug in FloorRugs.places(layout):
			if layout.room_at(rug.origin) == room.id:
				laid += FloorRugs.flat_of(rug).get_area()
		check("%d. şatoda %s çıplak: %.0f m² halı" % [pair[0], pair[1], laid], laid > 20.0)
