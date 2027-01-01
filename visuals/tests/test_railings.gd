extends TestCase
## Her şatonun kendi korkuluğu: bölümün koyduğu korkulukların yerinde ve kutusunda durur, yan yana gelince tek parça
## görünür, duvara dayanmadan biten her ucunda ve köşesinde bir direk vardır.

const E := LevelLayout.Edge
const SLACK := 0.02           # m, yuvarlak borunun çarpışma kutusundan taşan payı
const STAIRS_SIDE := 0.24     # m, merdiven korkuluğunun ortasından; asılı süsler dahil
const EYE_ROOM := 0.13        # m, direğin ortasından oyuncunun gözünün gelebildiği en yakın yere
const LIGHT: Dictionary[String, int] = { "": 2900, "_stairs": 7700, "_post": 2700 }   # üçgen

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _rails(castle: Level) -> Array[Node]:
	return castle.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) in Railings.KINDS)

func _mesh(piece: Node) -> MeshInstance3D:
	return piece.find_children("*", "MeshInstance3D", true, false)[0]

func test_every_castle_has_its_own() -> void:
	var seen: Array[StringName] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle := _castle(day)
		equal("%d. şatoda korkuluk varsa deseni de var" % day, theme.rail != &"", not _rails(castle).is_empty())
		if theme.rail == &"":
			continue
		check("%s iki şatoda birden" % theme.rail, theme.rail not in seen)
		seen.append(theme.rail)
		for kind in LIGHT:
			check("%s%s çizilmemiş" % [theme.rail, kind], LevelKit.exists(Railings.part(theme, kind)))
	equal("desen", seen.size(), 9)
	check("üssün korkuluğu düz kalır", CastleThemes.for_day(Castles.HIDEOUT).rail == &"")

## Yalnız görünüşü değişir: parçanın yeri de çarpışması da bölümün koyduğudur, yenisi eskisinin kutusuna sığar.
func test_only_the_look_changes() -> void:
	for day in range(2, Castles.count() + 1):
		var castle := _castle(day)
		var theme := CastleThemes.for_day(day)
		var before: Dictionary[Node, AABB] = {}
		for piece in _rails(castle):
			before[piece] = _mesh(piece).get_aabb()
		var bodies := castle.find_children("*", "CollisionShape3D", true, false).size()
		var rails := Railings.new()
		rails.castle = castle
		add_child(rails)
		rails.setup(castle.layout, theme)
		equal("%d. şatoda çarpışma" % day, castle.find_children("*", "CollisionShape3D", true, false).size(), bodies)
		check("%d. şatoda direk çarpışıyor" % day, rails.find_children("*", "CollisionShape3D", true, false).is_empty())
		var skins: Dictionary[Material, bool] = {}
		for piece: Node3D in before:
			var model := PieceLooks.name_of(piece)
			var mesh := _mesh(piece)
			var what := "%d. şato, %s" % [day, piece.name]
			equal(what, mesh.mesh, LowPoly.model(Railings.part(theme, Railings.KINDS[model])))
			skins[mesh.material_override] = true
			if model == &"structure/stairs_rail_4m":
				continue
			check("%s kutusundan taşıyor: %s" % [what, mesh.get_aabb()], before[piece].grow(SLACK).encloses(mesh.get_aabb()))
		equal("%d. şatoda korkuluk boyası" % day, skins.size(), 1)
		rails.free()
		castle.free()

## Düz parçanın iki ucunda aynı kesit vardır; yan yana gelenlerin arasında basamak ya da boşluk kalmaz.
func test_neighbours_meet_without_a_seam() -> void:
	for day in range(2, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var mesh := LowPoly.model(Railings.part(theme, ""))
		var box := mesh.get_aabb()
		near("%s solda tam biter" % theme.rail, box.position.x, -LevelLayout.CELL / 2.0, 0.002)
		near("%s sağda tam biter" % theme.rail, box.end.x, LevelLayout.CELL / 2.0, 0.002)
		var ends: Array[Dictionary] = [{}, {}]
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in points:
			if absf(absf(p.x) - LevelLayout.CELL / 2.0) < 0.002:
				ends[int(p.x > 0.0)][Vector2i(roundi(p.y * 200.0), roundi(p.z * 200.0))] = true
		check("%s ucunda kesit yok" % theme.rail, ends[0].size() >= 8)
		for side in 2:
			for p: Vector2i in ends[side]:
				var found := false
				for other: Vector2i in ends[1 - side]:
					found = found or (absi(other.x - p.x) <= 1 and absi(other.y - p.y) <= 1)
				check("%s uçları birbirini tutmuyor: %s" % [theme.rail, Vector2(p) / 200.0], found)

func test_loose_ends_and_corners_get_a_post() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var layout := castle.layout
		var posts := Railings.posts(layout)
		var size := Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
		var needed := 0
		for key in layout.edges:
			if layout.edges[key] != E.RAIL:
				continue
			var middle := layout.edge_position(key)
			var along := Vector3(1, 0, 0) if key.y == 0 else Vector3(0, 0, 1)
			for way: float in [-1.0, 1.0]:
				var end := middle + along * way * LevelLayout.CELL / 2.0
				var here := posts.filter(func(p: Transform3D) -> bool: return p.origin.distance_to(end) < 0.01)
				check("%d. şatoda aynı yerde iki direk: %s" % [day, end], here.size() <= 1)
				# Ucun hemen ötesinde, duvarın ya da düz giden korkuluğun olup olmadığına fizik sormadan plandan bakılır.
				var next := key + (Vector4i(0, 0, 0, int(way)))
				var goes_on: bool = layout.edges.get(next, E.OPEN) == E.RAIL
				var walled := false
				for other in layout.edges:
					if other.x == key.x and layout.edges[other] not in [E.OPEN, E.RAIL]:
						var half := (Vector3(1, 0, 0) if other.y == 0 else Vector3(0, 0, 1)) * LevelLayout.CELL / 2.0
						var at := layout.edge_position(other)
						walled = walled or at.distance_to(end + half) < 0.01 or at.distance_to(end - half) < 0.01
				if walled:
					check("%d. şatoda direk duvarın içinde: %s" % [day, end], here.is_empty())
				elif not goes_on:
					needed += 1
					check("%d. şatoda korkuluğun ucu boşta: %s" % [day, end], here.size() == 1)
				for post: Transform3D in here:
					check("%d. şatoda direk korkuluğa bakıyor: %s" % [day, end], post.basis.z.dot(middle - end) < 0.01)
		check("%d. şatoda direk fazla: %d, uç %d" % [day, posts.size(), needed], posts.size() <= needed)
		for post in posts:
			near("%d. şatoda direk kat döşemesinde durur" % day, fposmod(post.origin.y, size.y), 0.0, 0.001)
		castle.free()

func test_they_stay_light_and_out_of_the_way() -> void:
	for day in range(2, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for kind in LIGHT:
			var key := Railings.part(theme, kind)
			var mesh := LowPoly.model(key)
			var heavy := mesh.get_faces().size() / 3
			check("%s ağır: %d üçgen" % [key, heavy], heavy <= LIGHT[kind])
			equal("%s tek seferde çizilir" % key, mesh.get_surface_count(), 1)
			var box := mesh.get_aabb()
			if kind == "_stairs":
				check("%s merdivene taşıyor: %s" % [key, box], box.position.x > -STAIRS_SIDE and box.end.x < STAIRS_SIDE)
			elif kind == "_post":
				check("%s yola taşıyor: %s" % [key, box], Rect2(-0.25, -0.25, 0.5, 0.5).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)))
				check("%s boyu: %.2f" % [key, box.end.y], box.end.y > 1.3 and box.end.y < 1.6)

## Yarım metrelik oyuncunun gözü korkuluğun köşesinde direğin dibine kadar gelir; direk orada incedir ki içini görmesin.
func test_tiny_players_never_look_into_a_post() -> void:
	for day in range(2, Castles.count() + 1):
		var key := Railings.part(CastleThemes.for_day(day), "_post")
		var faces := LowPoly.model(key).get_faces()
		for tall: float in [0.32, 0.38, 0.44, 0.50, 0.56, 0.62]:
			var thick := 0.0
			for i in faces.size():
				var a := faces[i]
				var b := faces[i - i % 3 + (i + 1) % 3]
				if (a.y - tall) * (b.y - tall) < 0.0:
					var on := a.lerp(b, (tall - a.y) / (b.y - a.y))
					thick = maxf(thick, Vector2(on.x, on.z).length())
			check("%s %.2f m yukarıda %.3f m kalın" % [key, tall, thick], thick > 0.05 and thick < EYE_ROOM)
