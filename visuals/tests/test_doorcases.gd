extends TestCase
## Her şatonun kendi oda kapısı ve kapı çerçevesi: kanat boşluğu doldurur, iki yüzü aynıdır; çerçeve duvarın iki yüzünde
## durur, açılan kanada, tavan kirişine, mobilyaya, asılı süslere değmez. Kilitli kapılar ve üs kendi kapısını korur.

const E := LevelLayout.Edge
const EDGES: Array[LevelLayout.Edge] = [E.DOOR, E.WIDE]
const BEAM := 3.57            # m, tavan kirişlerinin altı
const LEAF_LIGHT := 3200      # üçgen
const CASE_LIGHT := 2300

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _layout(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	return layout

func _hole(edge: LevelLayout.Edge) -> Vector2:
	return LevelLayout.PASSAGES[edge][1]

func _door(edge: LevelLayout.Edge, theme: CastleTheme = null) -> Door:
	var door := Door.new()
	door.setup(_hole(edge))
	add_child(door)
	DoorLeaf.fit(door, theme)
	return door

func _leaves(door: Door) -> Array[Node]:
	return door.find_children("*", "MeshInstance3D", true, false)

## Kanadın kapıya göre kutusu; kapı başlangıçta, çevrilmeden durur.
func _box(leaf: MeshInstance3D) -> AABB:
	return leaf.global_transform * leaf.mesh.get_aabb()

func test_every_castle_has_its_own() -> void:
	var seen: Array[StringName] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		check("%d. şatonun kapısı yok" % day, theme.door != &"")
		check("%s iki şatoda birden" % theme.door, theme.door not in seen)
		seen.append(theme.door)
		for edge in EDGES:
			for key: StringName in [DoorLeaf.part(theme, edge == E.WIDE), Doorcases.part(theme, edge)]:
				check("%s çizilmemiş" % key, LevelKit.exists(key))
	check("üssün kapısı düz kalır", CastleThemes.for_day(Castles.HIDEOUT).door == &"")

func test_the_leaves_fill_the_hole() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for edge in EDGES:
			var door := _door(edge, theme)
			var what := "%s, %s kapı" % [theme.door, "çift" if edge == E.WIDE else "tek"]
			var leaves := _leaves(door)
			equal(what + ": kanat", leaves.size(), 2 if edge == E.WIDE else 1)
			var whole := _box(leaves[0])
			var wide := 0.0
			for leaf: MeshInstance3D in leaves:
				equal(what + ": modeli", leaf.mesh, LowPoly.model(DoorLeaf.part(theme, edge == E.WIDE)))
				near(what + ": iki yüzü aynı", leaf.mesh.get_aabb().get_center().z, 0.0, 0.001)
				whole = whole.merge(_box(leaf))
				wide += leaf.mesh.get_aabb().size.x
			near(what + ": eni", whole.size.x, _hole(edge).x + DoorLeaf.GAP * 2.0, 0.08)
			near(what + ": ortada", whole.get_center().x, 0.0, 0.02)
			near(what + ": kanatlar üst üste binmez", wide, whole.size.x, 0.05)
			near(what + ": eşikte durur", whole.position.y, 0.0, 0.001)
			# Tek kapının tepesi kemerlidir, kanat kemerin taşına girer; geniş geçidinki düzdür.
			check("%s: tepesi %.2f" % [what, whole.end.y], whole.end.y > _hole(edge).y + (0.1 if edge == E.DOOR else -0.02) and whole.end.y < _hole(edge).y + 0.13)
			check("%s duvardan taşıyor: %s" % [what, whole], whole.position.z > -Doorcases.FACE and whole.end.z < Doorcases.FACE)
			var before := leaves.map(func(leaf: MeshInstance3D) -> Array: return [leaf.mesh, leaf.transform])
			DoorLeaf.fit(door, theme)
			check(what + ": ikinci kez geçince değişiyor", before == leaves.map(func(leaf: MeshInstance3D) -> Array: return [leaf.mesh, leaf.transform]))
			door.free()

## Teması kapı söylemeyen yerde (üs) bölümün kanadı durur; kilitli kapıların kendi kanadına dokunulmaz.
func test_the_others_keep_theirs() -> void:
	for edge in EDGES:
		var door := _door(edge, CastleThemes.for_day(Castles.HIDEOUT))
		for leaf: MeshInstance3D in _leaves(door):
			check("üssün kanadı değişti: %s" % leaf.mesh.resource_path, leaf.mesh.resource_path.begins_with(DoorLeaf.MODEL))
		door.free()
	var gate := HeightGate.new()
	gate.wanted = 1.6
	gate.setup(_hole(E.DOOR))
	gate.set_physics_process(false)   # kapıyı ağa bağlayan etkileşim burada yok
	add_child(gate)
	var before := _leaves(gate).map(func(leaf: MeshInstance3D) -> Mesh: return leaf.mesh)
	DoorLeaf.fit(gate, CastleThemes.for_day(8))
	check("boy kapısının kanadı değişti", before == _leaves(gate).map(func(leaf: MeshInstance3D) -> Mesh: return leaf.mesh))

func test_a_frame_stands_on_both_faces() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var wanted := 0
		var placed := 0
		for edge in EDGES:
			var spots := Doorcases.places(layout, edge)
			placed += spots.size()
			for o in layout.openings:
				if o.edge != edge:
					continue
				var here := spots.filter(func(spot: Transform3D) -> bool: return spot.origin.distance_to(o.pos) < 0.5)
				if o.lock != &"":
					check("%d. şatoda kilitli kapıya çerçeve: %s" % [day, o.pos], here.is_empty())
					continue
				wanted += 2
				for spot: Transform3D in here:
					near("%d. şatoda çerçeve duvarın yüzünde: %s" % [day, o.pos], spot.origin.distance_to(o.pos), Doorcases.FACE, 0.001)
					check("%d. şatoda çerçeve duvarın içine bakıyor: %s" % [day, o.pos], spot.basis.z.dot(spot.origin - o.pos) > 0.0)
		check("%d. şatoda çerçevesiz kapı çok: %d yüzün %d tanesi" % [day, wanted, placed], placed >= wanted * 0.85)

## Köşede yan yana iki kapı: birinin açılan kanadı ötekinin çerçevesinin içinden geçmez.
func test_no_leaf_swings_into_another_doors_frame() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for edge in EDGES:
			for spot in Doorcases.places(layout, edge):
				for o in layout.openings:
					if spot.origin.distance_to(o.pos) < Doorcases.FACE + 0.01:
						continue   # kendi kapısı
					for leaf in DoorLeaf.swing(o):
						check("%d. şatoda %s çerçevesine %s kapısının kanadı çarpıyor" % [day, spot.origin, o.pos], not Doorcases.boxes(spot, edge).any(leaf.intersects))

## Direkler geçidin dışında, alınlık kanadın üstünde ve kirişin altındadır. Açık kanat direğin önünde durur.
func test_the_frame_keeps_off_the_swing_and_the_beam() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for edge in EDGES:
			var key := Doorcases.part(theme, edge)
			var leaf := LowPoly.model(DoorLeaf.part(theme, edge == E.WIDE))
			var half := _hole(edge).x / 2.0
			var inner := INF
			var low := INF
			var high := 0.0
			for v in LowPoly.model(key).get_faces():
				high = maxf(high, v.y)
				if absf(v.x) > half:
					inner = minf(inner, absf(v.x))
				else:
					low = minf(low, v.y)
			check("%s açılan kanada değiyor: alınlığın dibi %.3f, kanat %.3f" % [key, low, leaf.get_aabb().end.y], low > leaf.get_aabb().end.y)
			check("%s tavan kirişine giriyor: %.3f" % [key, high], high < BEAM)
			# Menteşeden duvarın yüzüne ve direğin önüne kadar olan dilimde kanadın en kalın yeri.
			var near_post := Vector2(Doorcases.FACE, Doorcases.FACE + Doorcases.POST.size.z) + Vector2.ONE * DoorLeaf.GAP
			var faces := leaf.get_faces()
			var thick := 0.0
			for i in range(0, faces.size(), 3):
				var x := Vector3(faces[i].x, faces[i + 1].x, faces[i + 2].x)
				if x[x.max_axis_index()] > near_post.x and x[x.min_axis_index()] < near_post.y:
					thick = maxf(thick, maxf(absf(faces[i].z), maxf(absf(faces[i + 1].z), absf(faces[i + 2].z))))
			var open := half + thick - (DoorLeaf.CLEAR if edge == E.WIDE else 0.0)
			check("%s: açık kanat direğin içinde: kanat %.3f, direk %.3f" % [key, open, inner], open < inner)

func test_nothing_hangs_over_a_frame() -> void:
	var random := RandomNumberGenerator.new()
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var views := Doorcases.views(layout)
		var posts := Doorcases.posts(layout)
		var hung: Dictionary[String, Array] = { "ipte asılı": [], "tavandan sarkan": [], "buz": [], "kadife": [], "flama": [] }
		for cord in RoomLines.places(layout, theme):
			check("%d. şatoda alınlığın önünde ip: %s" % [day, cord.from], not views.any(RoomLines._reach(cord).intersects))
			# İpin ucu direğin başının üstünden geçer; dizilenler duvardan bu kadar uzakta başlar.
			var bare := (cord.to - cord.from).normalized() * RoomLineMesh.FROM_END
			cord.from += bare
			cord.to -= bare
			hung["ipte asılı"].append(RoomLines._reach(cord))
		var rooms := CeilingHangings.rooms_by_kind(layout, theme)
		for kind in rooms:
			for spot in CeilingHangings.places(layout, random, 0.6, rooms[kind]):
				hung["tavandan sarkan"].append(AABB(spot.origin - Vector3(0.25, 0.5, 0.25), Vector3(0.5, 0.5, 0.5)))
		if theme.weather == CastleTheme.Weather.SNOW:
			for spot in WallHangings.icicle_spots(layout):
				hung["buz"].append(AABB(spot.origin, Vector3.ZERO).grow(0.1))
		for spot in Treasury.swags(layout):
			hung["kadife"].append(AABB(spot.origin, Vector3.ZERO).grow(0.1))
		var flag := LevelKit.bounds(StringName("props/%s" % theme.banner))
		for spot in WallHangings.banner_spots(layout, flag):
			hung["flama"].append(spot * flag)
		for what in hung:
			for box: AABB in hung[what]:
				check("%d. şatoda alınlığın önünde %s: %s" % [day, what, box.position], not views.any(box.intersects))
				check("%d. şatoda direğin içinde %s: %s" % [day, what, box.position], not posts.any(box.intersects))

## İki kanatlı geçidin köşelerindeki çapraz destekler kapalı kanadın içinden geçerdi; duvarın gerisi olduğu gibi kalır.
func test_only_the_braces_are_taken_from_the_wall() -> void:
	var scene := (load("res://assets/%s.glb" % Doorcases.SCAFFOLD) as PackedScene).instantiate()
	var wall: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var bare := Doorcases.without(wall.mesh, Doorcases.BRACE)
	check("duvarın boyu değişti: %s, %s" % [wall.mesh.get_aabb(), bare.get_aabb()], wall.mesh.get_aabb().is_equal_approx(bare.get_aabb()))
	equal("yüzeyleri", bare.get_surface_count(), wall.mesh.get_surface_count())
	equal("boyası", bare.surface_get_material(0), wall.mesh.surface_get_material(0))
	equal("atılan üçgen", (wall.mesh.get_faces().size() - bare.get_faces().size()) / 3, 32)
	var hole := AABB(Vector3(-1.6, 0.5, -0.2), Vector3(3.2, 2.6, 0.4))
	check("geçitte hâlâ destek var", not Array(bare.get_faces()).any(hole.has_point))
	scene.free()
	for day: int in [5, Castles.HIDEOUT]:
		var castle: Level = (load(CastleList.scene_for_day(day) if day != Castles.HIDEOUT else CastleList.HIDEOUT) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var bodies := castle.find_children("*", "CollisionShape3D", true, false).size()
		var cases := Doorcases.new()
		cases.castle = castle
		add_child(cases)
		cases.setup(castle.layout, CastleThemes.for_day(day))
		var walls := castle.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) == Doorcases.SCAFFOLD)
		var meshes: Dictionary[Mesh, bool] = {}
		for piece: Node in walls:
			for m: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
				meshes[m.mesh] = true
				check("%d: destek duruyor" % day, m.mesh.get_faces().size() == bare.get_faces().size())
		equal("%d: desteksiz duvarlar aynı modeli paylaşır" % day, meshes.size(), mini(walls.size(), 1))
		equal("%d: çarpışma" % day, castle.find_children("*", "CollisionShape3D", true, false).size(), bodies)
		equal("%d: çerçeve" % day, cases.get_child_count(), 0 if day == Castles.HIDEOUT else Doorcases.places(castle.layout, E.DOOR).size() + Doorcases.places(castle.layout, E.WIDE).size())
		cases.free()
		castle.free()

func test_they_stay_light() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for edge in EDGES:
			for key: StringName in [DoorLeaf.part(theme, edge == E.WIDE), Doorcases.part(theme, edge)]:
				var mesh := LowPoly.model(key)
				var heavy := mesh.get_faces().size() / 3
				check("%s ağır: %d üçgen" % [key, heavy], heavy <= (CASE_LIGHT if "case" in key else LEAF_LIGHT))
				equal("%s tek seferde çizilir" % key, mesh.get_surface_count(), 1)
	var castle := _castle(3)
	var cases := Doorcases.new()
	cases.castle = castle
	add_child(cases)
	cases.setup(castle.layout, CastleThemes.for_day(3))
	var skins: Dictionary[Material, bool] = {}
	for one: MeshInstance3D in cases.get_children():
		skins[one.material_override] = true
		equal("çerçeve gölge düşürmez", one.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	equal("çerçevelerin boyası tektir", skins.size(), 1)
	check("çerçevede çarpışma var", cases.find_children("*", "CollisionShape3D", true, false).is_empty())
