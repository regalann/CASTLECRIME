extends TestCase
## Duvar askıları, perdeler, masa örtüleri, sarmaşık ve pencere kutuları: yerlerini plandan bulur, hiçbir şeyin önünü kapatmaz.

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func test_pegs_hang_on_free_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var theme := CastleThemes.for_day(day)
		var spots := WallPegs.places(layout, theme)
		var flags := WallHangings.banner_spots(layout, LevelKit.bounds(StringName("props/%s" % theme.banner)))
		var kept := WallHangings.kept_clear(layout)
		var count := 0
		for kind: WallPegs.Kind in spots:
			for spot: Transform3D in spots[kind]:
				count += 1
				var room := layout.occupant(floori(spot.origin.y / LevelLayout.STOREY), floori((spot * Vector3(0, 0, 1)).x / LevelLayout.CELL), floori((spot * Vector3(0, 0, 1)).z / LevelLayout.CELL))
				var what := "%d. şato, %s, %s" % [day, WallPegs.Kind.keys()[kind], room.id if room else &"dışarısı"]
				check(what + ": bu odaya yakışmıyor", room != null and kind in WallPegs.kinds_of(room))
				var box := spot * AABB(Vector3(-0.7, 1.4, 0.0), Vector3(1.4, 1.2, 0.2))
				check(what + ": eşyanın, kolun ya da mobilyanın üstünde", not kept.any(func(b: AABB) -> bool: return b.intersects(box)))
				check(what + ": flamayla üst üste", not flags.any(func(flag: Transform3D) -> bool: return flag.origin.distance_to(spot.origin) < 1.5))
		check("%d. şatoda duvarlar boş: %d" % [day, count], count >= 4)

## Eşyalar her gece yer değiştirir: o gece duvarın dibine gelen sarkaçlı saat, askının ve flamanın önünde durmaz.
func test_tall_loot_never_stands_before_the_walls_things() -> void:
	var tall := 0
	for day: int in [1, 3, 9, 10]:
		var theme := CastleThemes.for_day(day)
		var flag := LevelKit.bounds(StringName("props/%s" % theme.banner))
		var layout := _castle(day).layout
		for night in 3:
			layout.shuffle_loot(night + 1)
			var hung: Array[AABB] = []
			var pegs := WallPegs.places(layout, theme)
			for kind: WallPegs.Kind in pegs:
				for spot: Transform3D in pegs[kind]:
					hung.append(spot * AABB(Vector3(-0.8, 1.2, 0.0), Vector3(1.6, 1.4, 0.4)))
			for spot in WallHangings.banner_spots(layout, flag):
				hung.append(spot * flag.grow(0.1))
			for p in layout.points:
				if p.kind != LevelMarker.Kind.LOOT or p.base > 0.0:
					continue
				var size := LevelKit.bounds(StringName("loot/%s" % p.tag))
				if size.end.y < 1.3 or p.support:
					continue
				tall += 1
				var body := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), p.pos - Vector3.UP * LevelMarker.GRIP) * size
				check("%d. şato, %d. gece: %s duvardakinin önünde, %s" % [day, night + 1, p.tag, p.pos.snappedf(0.1)], not hung.any(body.intersects))
	check("hiç boylu eşya yok", tall > 5)

func test_pegs_are_thin_and_out_of_the_way() -> void:
	var theme := CastleThemes.for_day(1)
	for kind: WallPegs.Kind in WallPegs.Kind.values():
		for day: int in [1, 7]:
			var box := WallPegsMesh.build(kind, CastleThemes.for_day(day)).get_aabb()
			var what: String = WallPegs.Kind.keys()[kind]
			check("%s duvardan çok çıkıyor: %.2f" % [what, box.end.z], box.end.z < (0.45 if kind == WallPegs.Kind.CRYSTALS else 0.29))
			check("%s yere iniyor: %.2f" % [what, box.position.y], box.position.y > 1.2)
			check("%s tavana giriyor: %.2f" % [what, box.end.y], box.end.y < 2.85)
			check("%s duvardan geniş: %s" % [what, box], box.size.x < 2.6)
	check("bayrağı siyah olan şatonun kumaşı seçilmiyor", WallPegsMesh.soft(CastleThemes.for_day(10).cloth).v > 0.35)
	check("rengi değişti", absf(WallPegsMesh.soft(theme.cloth).h - theme.cloth.h) < 0.01)

func test_curtains_frame_the_windows_of_lived_in_rooms() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var theme := CastleThemes.for_day(day)
		var tones := RoomWalls.paints(layout, theme)
		var kept := WallHangings.kept_clear(layout)
		var faces := WindowCurtains.windows(layout)
		check("%d. şatoda perde yok" % day, not faces.is_empty())
		for face in faces:
			var what := "%d. şato, %s" % [day, face.front.id if face.front else &"dışarısı"]
			check(what + ": perde avluya asılmış", not CastleWalls.is_outdoors(face.front))
			check(what + ": pencere olmayan duvara asılmış: %s" % face.model, String(face.model).contains("window"))
			var box := face.at * WindowCurtains.REACH
			check(what + ": perde eşyanın ya da mobilyanın içinde", not kept.any(func(b: AABB) -> bool: return b.intersects(box)))
			var dye := WindowCurtains.dye(tones[face.front.id], theme)
			# Kırmızı perdenin arkasına saklanılır; bunlarınki sanılmasın.
			check(what + ": perde kırmızı: %s" % dye.to_html(false), not WindowCurtains.is_red(dye))
			check(what + ": perde duvarla aynı renk", dye == WindowCurtains.LINEN or WindowCurtains.hue_gap(dye, tones[face.front.id]) > WindowCurtains.APART)

## Açık pencereden eşya fırlatılır: kumaş açıklığın önüne sarkmaz.
func test_curtains_leave_the_opening_free() -> void:
	var mesh := WindowCurtains.build(CastleThemes.for_day(1))
	var box := mesh.get_aabb()
	check("perde duvar parçasından taşıyor: %s" % box, box.position.x > -1.5 and box.end.x < 1.5 and box.end.y < 3.2)
	check("perde yere değiyor: %.2f" % box.position.y, box.position.y > 0.9)
	check("perde odaya çok çıkıyor: %.2f" % box.end.z, box.end.z < 0.08)
	var inside := 0
	for point in mesh.get_faces():
		inside += int(absf(point.x) < 0.84 and point.y < 2.6)
	equal("açıklığın önündeki köşeler", inside, 0)

## Eşya örtünün içine girmiş gibi durmasın.
func test_runners_lie_flat_on_the_table() -> void:
	for model: StringName in TableRunners.TABLES:
		var table := LevelKit.bounds(StringName("furniture/%s" % model))
		var box := TableRunners.build(table, CastleThemes.for_day(3)).get_aabb()
		check("%s: örtü kalın, %.3f m" % [model, box.end.y - table.end.y], box.end.y - table.end.y < 0.012)
		check("%s: örtü masanın altında kaldı" % model, box.end.y > table.end.y)
		check("%s: örtü yere değiyor" % model, box.position.y > 0.03)
		var over := box.size - table.size
		check("%s: örtü masadan taşıyor: %s" % [model, over], maxf(over.x, over.z) < 0.08)
		check("%s: örtü masayı bütünüyle kapatıyor" % model, minf(over.x, over.z) < -0.2)

func test_ivy_and_boxes_stay_in_the_yard() -> void:
	var climbed := 0
	var planted := 0
	var indoors := 0
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var theme := CastleThemes.for_day(day)
		var random := RandomNumberGenerator.new()
		random.seed = day
		var ivy := YardWalls.ivy_spots(layout, theme, random)
		climbed += ivy.size()
		var boxes := YardWalls.box_spots(layout)
		planted += boxes.size()
		for spot in ivy + boxes:
			var at := spot * Vector3(0, 1.5, 1.0)
			var below := layout.occupant(0, floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))
			var room := layout.room_at(at)
			var garden := room != &"" and RoomSets.has_ivy(layout.room_by_id(room), theme)
			check("%d. şatoda bitki evin içinde: %s" % [day, at], garden or (below != null and below.open_sky))
			indoors += 1 if garden else 0
	check("hiçbir duvara sarmaşık tırmanmamış: %d" % climbed, climbed >= 10)
	check("pencerelerde çiçek yok: %d" % planted, planted >= 20)
	check("seraya sarmaşık girmemiş: %d" % indoors, indoors >= 4)

func test_cold_castle_has_no_ivy() -> void:
	for day: int in [1, 7]:
		var walls := YardWalls.new()
		add_child(walls)
		walls.setup(_castle(day).layout, CastleThemes.for_day(day))
		var kinds: Dictionary[Mesh, bool] = {}
		for part: MultiMeshInstance3D in walls.get_children():
			kinds[part.multimesh.mesh] = true
		equal("%d. şatoda sarmaşık parçaları" % day, kinds.size() > 2, day != 7)

func test_details_stay_light() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var triangles := 0
		for part: Node3D in [WindowCurtains.new(), TableRunners.new(), YardWalls.new()]:
			add_child(part)
			part.call(&"setup", castle.layout, CastleThemes.for_day(day))
			for many: MultiMeshInstance3D in part.find_children("*", "MultiMeshInstance3D", true, false):
				triangles += many.multimesh.mesh.get_faces().size() / 3 * many.multimesh.instance_count
			part.free()
		check("%d. şatoda küçük süsler ağır: %d üçgen" % [day, triangles], triangles < 60000)

## Duvardakiler model olduğundan her biri ayrı durur: bakılmayan odanınki çizilmez, bir odadakiler hafiftir.
func test_pegs_are_drawn_one_by_one() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _castle(day).layout
		var pegs := WallPegs.new()
		add_child(pegs)
		pegs.setup(layout, CastleThemes.for_day(day))
		equal("%d. şatoda duvar süsleri odadan odaya birleşmiş" % day, pegs.find_children("*", "MultiMeshInstance3D", true, false).size(), 0)
		var seen: Dictionary[StringName, int] = {}
		for one: MeshInstance3D in pegs.find_children("*", "MeshInstance3D", true, false):
			var room := layout.room_at(one.global_transform * Vector3(0, 1, 0.5))
			seen[room] = seen.get(room, 0) + one.mesh.get_faces().size() / 3
		var most: int = seen.values().max()
		check("%d. şatoda bir odanın duvar süsleri ağır: %d üçgen" % [day, most], most < 20000)
		pegs.free()

## Kumaşlar şatonun rengine boyanır; gölgelendirici onları resimdeki iki şeridin yerinden tanır.
func test_dyed_strips_are_red_and_purple() -> void:
	var own := WallPegsMesh.build(WallPegs.Kind.HATS, CastleThemes.for_day(1)).surface_get_material(0) as BaseMaterial3D
	var image := own.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	for strip: Array in [[15, 0.0, "kırmızı"], [24, 0.76, "mor"]]:
		var color := image.get_pixel(int((strip[0] + 0.5) / 32.0 * image.get_width()), image.get_height() / 2)
		check("%s şeridi yerinde değil: %s" % [strip[2], color], color.s > 0.12 and absf(angle_difference(color.h * TAU, strip[1] * TAU)) < 0.4)
