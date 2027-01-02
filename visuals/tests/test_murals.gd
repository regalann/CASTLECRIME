extends TestCase
## Duvar resimleri: her şatonun kendi masalı, boş ve düz duvarda; önünde hiçbir şey asılı değil, sayısı odaya göre.

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.HIDEOUT if day == Castles.HIDEOUT else CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _room(layout: LevelLayout, at: Transform3D) -> LevelLayout.Room:
	var spot := at * Vector3(0.0, 1.0, 1.0)
	return layout.occupant(floori(spot.y / LevelLayout.STOREY), floori(spot.x / LevelLayout.CELL), floori(spot.z / LevelLayout.CELL))

func test_every_castle_tells_its_own_story() -> void:
	var seen: Dictionary[String, int] = {}
	for day in range(1, Castles.count() + 1):
		var sheet := Murals.sheet(CastleThemes.for_day(day))
		var picture := sheet.get_image()
		check("%d. şatonun resmi uzakta titrer: küçültülmüşleri yok" % day, picture.has_mipmaps())
		near("%d. şatonun resmi duvarda uzar ya da basılır" % day, picture.get_width() / (picture.get_height() / float(Murals.SCENES)), Murals.ON_WALL.size.x / Murals.ON_WALL.size.y, 0.02)
		var print_of := hash(picture.get_data())
		check("%d. şatonun resmi başka şatonunki: %s" % [day, sheet.resource_path], print_of not in seen.values())
		seen[sheet.resource_path] = print_of
	var hideout := CastleThemes.for_day(Castles.HIDEOUT)
	check("üssün duvarında şato resmi", Murals.sheet(hideout) == null and Murals.places(_castle(Castles.HIDEOUT).layout, hideout).is_empty())

## Gölgelendiricinin boyadığı yer, burada boş bırakılan yerdir.
func test_the_shader_paints_where_the_wall_is_kept_free() -> void:
	var code := FileAccess.get_file_as_string("res://visuals/materials/room_wall.gdshaderinc")
	var box := Murals.ON_WALL
	check("resmin yüksekliği ayrı", "STORY_AT = %.2f;" % box.get_center().y in code)
	check("resmin boyu ayrı", "STORY = vec2(%.2f, %.2f);" % [box.size.x / 2.0, box.size.y / 2.0] in code)

func test_nothing_hangs_over_a_mural() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var theme := CastleThemes.for_day(day)
		var murals := Murals.places(layout, theme)
		check("%d. şatoda resim az: %d" % [day, murals.size()], murals.size() >= 5)
		check("%d. şatoda resimlerin biri hiç yok" % day, murals.values().has(1) and murals.values().has(2))
		var hung := Murals.before(layout, theme)
		for row: Array in WallPegs.places(layout, theme).values():
			for peg: Transform3D in row:
				hung.append(peg * AABB(Vector3(-1.0, 1.1, 0.0), Vector3(2.0, 1.9, 0.4)))
		for row: Array in WallTrinkets.places(layout, theme).values():
			for trinket: Transform3D in row:
				hung.append(trinket * WallTrinkets.REACH)
		var random := RandomNumberGenerator.new()
		for seed_ in 3:
			random.seed = seed_
			for ivy in YardWalls.ivy_spots(layout, theme, random):
				hung.append(AABB(Vector3(ivy.origin.x, floorf(ivy.origin.y / LevelLayout.STOREY) * LevelLayout.STOREY, ivy.origin.z), Vector3.ZERO).grow(0.5).expand(ivy.origin + Vector3.UP * 3.0))
		var rooms: Dictionary[StringName, Array] = {}
		for at in murals:
			var room := _room(layout, at)
			var what := "%d. şato, %s" % [day, room.id]
			check(what + ": kâğıdın, yaldızın ya da avlunun üstünde", Murals.suits(room))
			check(what + ": önünde bir şey asılı", not hung.any((at * Murals.ON_WALL).intersects))
			check(what + ": yan yana iki resim", not rooms.get(room.id, []).any(func(other: Vector3) -> bool: return other.distance_to(at.origin) < Murals.APART))
			rooms.get_or_add(room.id, []).append(at.origin)
			check(what + ": oda resim dolu", rooms[room.id].size() <= Murals.MOST)

## Plandaki her resim sahnedeki duvarın doğru yüzüne düşer.
func test_the_walls_wear_them() -> void:
	for day: int in [1, 4, 9]:
		var castle := _castle(day)
		castle.position = Vector3(3.0, 0.0, -7.0)
		var theme := CastleThemes.for_day(day)
		CastlePaint.apply(castle, theme)
		RoomWalls.apply(castle, castle.layout, theme)
		var left := Murals.places(castle.layout, theme)
		for mesh in RoomWalls.walls(castle):
			var story: Variant = mesh.get_instance_shader_parameter(&"story_on")
			if story == null:
				continue
			var place := castle.global_transform.affine_inverse() * mesh.global_transform
			for side in 2:
				var scene: int = story[side]
				if scene == 0:
					continue
				var face := place.rotated_local(Vector3.UP, PI * side)
				var found := left.keys().filter(func(at: Transform3D) -> bool: return at.origin.distance_to(face.origin) < 0.1 and at.basis.z.dot(face.basis.z) > 0.9)
				equal("%d. şatoda plansız resim: %s" % [day, face.origin], found.size(), 1)
				if found:
					equal("%d. şatoda başka resim" % day, scene, left[found[0]])
					left.erase(found[0])
				check("%d. şatoda resim kapılı duvarda" % day, mesh.mesh.resource_path.get_file().begins_with("wall."))
			check("%d. şatoda duvarın resim kâğıdı yok" % day, (mesh.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"stories") == Murals.sheet(theme))
		check("%d. şatoda duvara geçmeyen resim: %d" % [day, left.size()], left.is_empty())
