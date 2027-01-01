extends TestCase
## Odaların duvar kaplaması: her yüz baktığı odanınkini giyer, ev tek renge boğulmaz, kırmızı duvar olmaz.

const C := RoomWalls.Coat

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.HIDEOUT if day == Castles.HIDEOUT else CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _room(id: StringName, floor_model := LevelLayout.TILE, level := 0) -> LevelLayout.Room:
	var room := LevelLayout.Room.new()
	room.id = id
	room.floor_model = floor_model
	room.level = level
	return room

func test_the_name_picks_the_coat() -> void:
	equal("yatak odası", RoomWalls.coat_of(_room(&"bedroom")), C.PAPER)
	equal("sol localar", RoomWalls.coat_of(_room(&"left_boxes")), C.PAPER)
	equal("çalgı odasında rom mahzeni", RoomWalls.coat_of(_room(&"instruments", LevelLayout.WOOD)), C.PANEL)
	equal("soğuk depo", RoomWalls.coat_of(_room(&"cold_store")), C.TILES)
	equal("adı bilinmeyen ahşap oda", RoomWalls.coat_of(_room(&"yeni_oda", LevelLayout.DARK_WOOD)), C.PANEL)
	equal("adı bilinmeyen taş oda", RoomWalls.coat_of(_room(&"yeni_oda")), C.BAND)
	equal("adı bilinmeyen bodrum", RoomWalls.coat_of(_room(&"yeni_oda", LevelLayout.TILE, -1)), C.DAMP)
	var yard := _room(&"kitchen")
	yard.open_sky = true
	equal("üstü açık yer", RoomWalls.coat_of(yard), C.BARE)
	equal("dışarısı", RoomWalls.coat_of(null), C.BARE)

func test_every_castle_wears_several_coats() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var worn: Dictionary[RoomWalls.Coat, bool] = {}
		for room in layout.rooms:
			worn[RoomWalls.coat_of(room)] = true
		check("%d. şatoda az çeşit: %s" % [day, worn.keys()], worn.size() >= 5)

func test_each_side_wears_its_own_room() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		castle.position = Vector3(3.0, 0.0, -7.0)   # şatonun yeri sonucu değiştirmez
		var theme := CastleThemes.for_day(day)
		CastlePaint.apply(castle, theme)
		var dressed := RoomWalls.apply(castle, castle.layout, theme)
		check("%d. şatoda giydirilen duvar az: %d" % [day, dressed], dressed >= 40)
		var tones := RoomWalls.paints(castle.layout, theme)
		for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
			var paint := mesh.get_surface_override_material(0) as ShaderMaterial if mesh.get_surface_override_material_count() else null
			if paint == null or not paint.shader.resource_path.ends_with("castle_wall.gdshader"):
				continue
			var sides: Vector4 = mesh.get_instance_shader_parameter(&"sides")
			var place := castle.global_transform.affine_inverse() * mesh.global_transform
			for front: bool in [true, false]:
				var room := RoomWalls._room(castle.layout, place * Vector3(0.0, 0.5, 1.0 if front else -1.0))
				var what := "%d. şato, %s, %s" % [day, mesh.mesh.resource_path.get_file(), room.id if room else &"dışarısı"]
				equal(what, int(sides.x if front else sides.z), int(RoomWalls.coat_of(room)))
				if room:
					equal(what + ": boya", mesh.get_instance_shader_parameter(&"paint_front" if front else &"paint_back"), tones[room.id])
					check(what + ": desen odanın zemininden başlamıyor", fposmod(sides.y if front else sides.w, LevelLayout.STOREY) < 0.01)

## Arasında duvar olmayan odaların boyası düz duvarın ortasında değişmez.
func test_rooms_without_a_wall_between_share_their_paint() -> void:
	var joined := 0
	for day: int in range(1, Castles.count() + 1) + [Castles.HIDEOUT]:
		var layout := _castle(day).layout
		var tones := RoomWalls.paints(layout, CastleThemes.for_day(day))
		for key in layout.edges:
			var rooms := layout.edge_rooms(key)
			if layout.edges[key] != LevelLayout.Edge.OPEN or null in rooms or rooms[0].level != rooms[1].level:
				continue
			if RoomWalls.coat_of(rooms[0]) == RoomWalls.coat_of(rooms[1]):
				joined += 1
				equal("%d. şato: %s ile %s" % [day, rooms[0].id, rooms[1].id], tones[rooms[0].id], tones[rooms[1].id])
	check("birleşen oda bulunamadı", joined > 0)

## Saklanılan perde ve yatak kırmızıdır.
func test_no_wall_is_red() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var seen: Array[Color] = []
		for turn in RoomWalls.TURNS.size():
			var paint := RoomWalls.paint(theme, turn)
			check("%d. şatoda kırmızı duvar: %s" % [day, paint], paint.h > 0.04 and paint.h < 0.97 or paint.s < 0.2)
			if turn > 0:
				check("%d. şatoda mum ışığında kırmızıya dönen duvar: %s" % [day, paint], paint.h < 0.80 or paint.s < 0.2)
			check("%d. şatoda duvar çok parlak ya da karanlık: %s" % [day, paint], paint.get_luminance() > 0.08 and paint.get_luminance() < 0.60)
			if seen.all(func(other: Color) -> bool: return Vector3(other.r - paint.r, other.g - paint.g, other.b - paint.b).length() > 0.06):
				seen.append(paint)
		check("%d. şatoda odalar aynı renk: %d" % [day, seen.size()], seen.size() >= 3)

## Merdivenin başında alt katın duvarı basamağın üstüne taşmaz.
func test_no_wall_sticks_out_of_a_step() -> void:
	var cut := 0
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		castle.position = Vector3(3.0, 0.0, -7.0)
		var theme := CastleThemes.for_day(day)
		CastlePaint.apply(castle, theme)
		RoomWalls.apply(castle, castle.layout, theme)
		cut += WallNotches.cut(castle, castle.layout)
		for mesh: MeshInstance3D in castle.get_node(^"Walls").find_children("*", "MeshInstance3D", true, false):
			if not mesh.get_parent().name.begins_with("wall"):
				continue   # köşedeki sütunlar basamağın yanındadır
			var place := castle.global_transform.affine_inverse() * mesh.global_transform
			for stairs in castle.layout.stairs:
				var from_stairs := place.affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(stairs.yaw)), stairs.pos)
				if (from_stairs * WallNotches.MIDDLE).intersects(mesh.mesh.get_aabb()):
					var step := from_stairs * WallNotches.HOLE.grow(-0.01)
					near("%d. şatoda %s merdivenin üstüne taşıyor: %s" % [day, mesh.get_parent().name, stairs.pos], _area_in(mesh.mesh, step), 0.0, 0.001)
			if mesh.mesh.resource_path == "":
				check("%d. şatoda kesilen duvar boyasız" % day, mesh.get_surface_override_material(0) is ShaderMaterial and mesh.mesh.get_surface_count() == 1)
	check("hiçbir duvar kesilmedi", cut > 0)

func test_a_notch_takes_only_its_box() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 2.0
	var left := WallNotches.carved(cube, AABB(Vector3.ZERO, Vector3.ONE * 3.0))
	near("köşesi alınan küpün yüzü", _area_in(left, AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)), 21.0, 0.01)
	near("kesiğin içi", _area_in(left, AABB(Vector3.ONE * 0.01, Vector3.ONE * 3.0)), 0.0, 0.001)
	equal("küpün boyu", left.get_aabb(), cube.get_aabb())
	near("değmeyen kutu", _area_in(WallNotches.carved(cube, AABB(Vector3.ONE * 5.0, Vector3.ONE)), AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)), 24.0, 0.01)

## Mesh'in kutunun içinde kalan yüzü, m².
func _area_in(mesh: Mesh, box: AABB) -> float:
	var area := 0.0
	var faces := mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var part := PackedVector3Array([faces[i], faces[i + 1], faces[i + 2]])
		for axis in 3:
			var way := Vector3.ZERO
			way[axis] = 1.0
			for side: Plane in [Plane(way, box.end[axis]), Plane(-way, -box.position[axis])]:
				if part.size() >= 3:
					part = Geometry3D.clip_polygon(part, side)
		for k in range(1, part.size() - 1):
			area += (part[k] - part[0]).cross(part[k + 1] - part[0]).length() / 2.0
	return area

## Parmaklığın taşı şatonun taşıyla boyanır, demiri demir kalır. Demirler ince durur ki yanına sokulanın gözüne girmesin.
func test_bars_stay_iron() -> void:
	var theme := CastleThemes.for_day(1)
	for name_: String in ["wall_gated", "wall_archedwindow_gated"]:
		var wall := (load("res://assets/structure/%s.glb" % name_) as PackedScene).instantiate()
		add_child(wall)
		equal("%s: boyanan yüzey" % name_, CastlePaint.apply(wall, theme), 1)
		var mesh: MeshInstance3D = wall.find_children("*", "MeshInstance3D", true, false)[0]
		var iron := range(mesh.mesh.get_surface_count()).filter(func(i: int) -> bool: return mesh.get_surface_override_material(i) == null)
		equal("%s: demir yüzey" % name_, iron.size(), 1)
		for i: int in iron:
			var thick := 0.0
			for at: Vector3 in mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				thick = maxf(thick, absf(at.z))
			check("%s: demiri duvarın ortasından %.3f m çıkıyor" % [name_, thick], thick < 0.10)
		wall.free()
