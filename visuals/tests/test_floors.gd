extends TestCase
## Döşemelerin ve tavanların ayrıntısı: her parça odasının kaplamasını giyer, duvar dibindeki toz kare sınırında kesilmez.

const HALF := LevelLayout.CELL / 2.0

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func test_every_floor_stair_and_ceiling_wears_its_room() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var theme := CastleThemes.for_day(day)
		CastlePaint.apply(castle, theme)
		var dressed := RoomFloors.apply(castle, castle.layout, theme)
		var expected := 0
		for room in castle.layout.rooms:
			expected += room.cells.size()
		var ceilings := castle.get_node(^"Ceilings").get_children()
		equal("%d. şatoda boyanan döşeme, merdiven ve tavan" % day, dressed, expected + castle.layout.stairs.size() + ceilings.size())
		for piece: Node3D in ceilings:
			# Tavan, altındaki odanın kaplamasını giyer; üstündekinin değil.
			var under := castle.layout.room_by_id(castle.layout.room_at(piece.position + Vector3.DOWN * 0.5))
			var boards: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
			var worn: Vector2i = boards.get_instance_shader_parameter(&"laid")
			if under == null or worn != Vector2i(RoomFloors.CEILING, RoomWalls.coat_of(under)):
				check("%d. şatoda %s tavanı başka odanınkini giymiş: %s" % [day, under.id if under else &"boşluk", worn], false)
		for stairs in castle.layout.stairs:
			var piece: Node3D = castle.get_node(^"Stairs").get_children().filter(func(n: Node3D) -> bool: return n.position.is_equal_approx(stairs.pos))[0]
			var steps: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
			var laid: Vector2i = steps.get_instance_shader_parameter(&"laid")
			equal("%d. şatoda %s merdiveni" % [day, stairs.room], laid, Vector2i(4, RoomWalls.coat_of(castle.layout.room_by_id(stairs.room))))
		castle.free()

## Yan yana iki karenin ortak kenarında duvara uzaklık iki yandan da aynı çıkar; çıkmazsa zeminde düz bir çizgi görünür.
func test_dust_by_the_walls_runs_on() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var layout := castle.layout
		var walled := 0
		var cut := ""
		for room in layout.rooms:
			for cell: Vector2i in room.cells:
				var rim := RoomFloors.rim_of(layout, room.level, cell)
				walled += int(rim != 0)
				for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					if RoomFloors._is_walled(layout, room.level, cell, way):
						continue
					var other := RoomFloors.rim_of(layout, room.level, cell + way)
					for along: float in [-1.9, -1.0, 0.0, 1.0, 1.9]:
						var at := Vector2(way) * HALF + Vector2(way.y, way.x) * along
						if absf(_from_wall(rim, at) - _from_wall(other, at - Vector2(way) * LevelLayout.CELL)) > 0.001:
							cut = "%s %s %s" % [room.id, cell, way]
		check("%d. şatoda toz kare sınırında kesiliyor: %s" % [day, cut], cut == "")
		check("%d. şatoda duvar dibi yok" % day, walled > 20)
		castle.free()

## Gölgelendiricideki `from_wall`; toz duvardan 1,7 m ötede bittiği için ötesi bir sayılır.
func _from_wall(rim: int, at: Vector2) -> float:
	var left := [at.x + HALF, HALF - at.x, at.y + HALF, HALF - at.y]
	var near := 2.0
	for i in 4:
		if rim & 1 << i:
			near = minf(near, left[i])
		if rim & 16 << i:
			near = minf(near, Vector2(left[i & 1], left[2 + (i >> 1)]).length())
	return near

## Kirişlerde şatonun kendi deseni boyalıdır. Uzakta karıncalanmasın diye küçülmüş eşleri de içeri alınmıştır.
func test_every_castle_paints_its_own_beams() -> void:
	var seen: Array[Texture2D] = []
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var theme := CastleThemes.for_day(day)
		CastlePaint.apply(castle, theme)
		RoomFloors.apply(castle, castle.layout, theme)
		var boards: MeshInstance3D = castle.get_node(^"Ceilings").find_children("*", "MeshInstance3D", true, false)[0]
		var folk: Texture2D = (boards.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"folk")
		check("%d. şatonun kirişi çıplak ya da başkasınınki" % day, folk != null and folk not in seen)
		check("%d. şatonun deseni uzakta karıncalanır" % day, folk.get_image().has_mipmaps())
		seen.append(folk)
		castle.free()

func test_shader_knows_the_same_beds_and_coats() -> void:
	var code := FileAccess.get_file_as_string("res://visuals/materials/room_floor.gdshaderinc")
	for line: String in ["BOARDS = %d;" % RoomFloors.BEDS[LevelLayout.WOOD], "STONES = %d;" % RoomFloors.BEDS[LevelLayout.TILE],
			"EARTH = %d;" % RoomFloors.BEDS[LevelLayout.DIRT], "STEPS = %d;" % RoomFloors.BEDS[&"structure/stairs_4m"],
			"CEILING = %d;" % RoomFloors.CEILING]:
		check("gölgelendiricide yok: " + line, line in code)
	for coat: String in ["BARE", "PANEL", "PAPER", "TILES", "DAMP", "RICH"]:
		check("kaplamanın sırası başka: " + coat, "const int %s = %d;" % [coat, RoomWalls.Coat[coat]] in code)
	for i in RoomFloors.STONES.size():
		var stone := RoomFloors.STONES[i]
		var line := "vec3(%s, %s, %s)" % [String.num(stone.x, 2), String.num(stone.y, 2), String.num(stone.z, 2)]
		check("taşın yeri gölgelendiricide başka: " + line, line in code.get_slice("ROCKS[%d] = {" % RoomFloors.STONES.size(), 1).get_slice("};", 0))

## Tek bir bozuk nokta (sonsuz ya da sayı olmayan renk) parıltıyla büyüyüp havada beyaz bir top oluyordu.
func test_floors_walls_and_wood_never_shine_a_broken_dot() -> void:
	for shader: String in ["castle_stone.gdshaderinc", "floor_work.gdshader"]:
		check("%s bozuk noktayı ayıklamıyor" % shader, "ALBEDO = whole(" in FileAccess.get_file_as_string("res://visuals/materials/" + shader))
	check("damarlı ahşap bozuk noktayı ayıklamıyor", "whole(" in FileAccess.get_file_as_string("res://visuals/materials/joinery.gdshaderinc"))

## Toprak modeli tahtadan alçaktır; yükselince eşyanın bastığı yere gelir, üstüne çıkmaz.
func test_earth_rises_to_where_things_stand() -> void:
	var code := FileAccess.get_file_as_string("res://visuals/materials/room_floor.gdshaderinc")
	var ground := code.get_slice("float risen(float y)", 1).get_slice("mix(", 1).get_slice(",", 0).to_float()
	check("toprak döşemenin üstünde: %.3f" % ground, ground < LevelLayout.FLOOR_TOP)
	check("toprak eşyadan alçakta: %.3f" % ground, ground > LevelLayout.FLOOR_TOP - 0.006)

## Eşyanın, merdivenin ve serilenlerin içinden taş çıkmaz; boşta duran taşlar yerinde kalır.
func test_stones_do_not_poke_through_things() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var layout := castle.layout
		var laid := FloorWorks.boxes(FloorWorks.places(layout, RoomHeaps.places(layout, CastleThemes.for_day(day))))
		RoomFloors.clear_ground(castle, layout, laid)
		var full := laid.duplicate()
		for p in layout.pieces:
			full.append(p.box())
		var seen := 0
		for tile: Node3D in castle.get_node(^"Floors").get_children():
			if PieceLooks.name_of(tile) != LevelLayout.DIRT:
				continue
			var mesh: MeshInstance3D = tile.find_children("*", "MeshInstance3D", true, false)[0]
			var sunk: int = mesh.get_instance_shader_parameter(&"sunk")
			for i in RoomFloors.STONES.size():
				if sunk >> i & 1:
					continue
				seen += 1
				var stone := tile.position + Vector3(RoomFloors.STONES[i].x, 0.08, RoomFloors.STONES[i].y)
				for box in full:
					if box.has_point(stone):
						check("%d. şatoda %s taşı %s kutusunun içinden çıkıyor" % [day, stone, box], false)
		check("%d. şatonun toprağında taş kalmamış" % day, seen > 5)
		castle.free()
