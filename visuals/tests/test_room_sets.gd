extends TestCase
## Odaların kendi süsü (`rooms/`): ipler, yığınlar, büyük parçalar ve duvardakiler. Yolu kapatmaz, eşyaya değmez.

const NAMED: Array[StringName] = [&"laundry", &"makeup", &"granary", &"candy", &"observatory", &"trophies", &"forge", &"sauna", &"bedroom", &"guest", &"armory", &"guard", &"nursery", &"dungeon"]

func _layout(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle.layout

func _days() -> Array:
	return range(1, Castles.count() + 1)

## Tabloda adı geçen her oda bir şatoda vardır: adı değişen oda sessizce süssüz kalmasın.
func test_every_named_room_exists() -> void:
	var words: Dictionary[String, bool] = {}
	for day: int in _days():
		for room in _layout(day).rooms:
			for word: String in [String(room.id)] + Array(String(room.id).split("_")):
				words[word] = true
	for name: String in RoomSets.BY_NAME.keys() + RoomSets.IN_SNOW.keys():
		check("hiçbir şatoda '%s' odası yok" % name, words.has(name))

func test_named_rooms_get_their_own_things() -> void:
	var dressed: Dictionary[StringName, bool] = {}
	for day: int in _days():
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		for cord in RoomLines.places(layout, theme):
			dressed[cord.room.id] = true
		var heaps := RoomHeaps.places(layout, theme)
		for kind: RoomSets.Heap in heaps:
			for spot: Transform3D in heaps[kind]:
				dressed[layout.room_at(spot.origin + Vector3.UP * 0.3)] = true
		for room in layout.rooms:
			var big := RoomSets.big_of(room, theme)
			if big != RoomSets.Big.NONE and Centerpieces.place(layout, room, CenterpieceMesh.reach(big, CenterpieceMesh.build(big))).origin != Vector3.INF:
				dressed[room.id] = true
	for id in NAMED:
		check("%s odasında kendi süsü yok" % id, dressed.has(id))

## İp duvardan duvaradır; altından uzamamış oyuncu geçer, rafa, avizeye, eşyaya ve merdivene değmez.
func test_lines_hang_clear_of_everything() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var cords := RoomLines.places(layout, theme)
		for cord in cords:
			var what := "%d. şato, %s" % [day, cord.room.id]
			var long := cord.from.distance_to(cord.to)
			check(what + ": ip çok kısa ya da uzun: %.1f" % long, long > 2.0 and long < 12.5)
			for i in 11:
				var at := cord.from.lerp(cord.to, 0.05 + i * 0.09)
				equal(what + ": ip odadan çıkıyor", layout.room_at(at - Vector3.UP * 2.0), cord.room.id)
			var box := AABB(cord.from, cord.to - cord.from)
			var things := RoomLineMesh.lay(RoomSets.line_of(cord.room, theme), [cord])
			for thing in things:
				var own := RoomLineMesh.build(thing).get_aabb()
				for spot: Transform3D in things[thing]:
					box = box.merge(spot * own)
			check(what + ": ipteki alçakta: %.2f" % (box.position.y - cord.room.floor_y()), box.position.y - cord.room.floor_y() > Tuning.HEIGHT_BASE + 0.4)
			check(what + ": ip kirişe giriyor", box.end.y < cord.room.floor_y() + LevelLayout.CEILING - CeilingHangings.BEAM)
			for piece in layout.pieces:
				check(what + ": ip %s ile iç içe" % piece.model, not piece.box().intersects(box))
			for other in cords:
				check(what + ": iki ip iç içe", other == cord or other.room != cord.room or other.from.distance_to(cord.from) >= RoomLines.APART - 0.01)

## Yığın alçaktır, duvarın dibindedir; mobilyanın, merdivenin, halının ve kapının altında kalmaz.
func test_heaps_lie_low_by_the_walls() -> void:
	for kind: RoomSets.Heap in RoomSets.Heap.values().slice(1):
		var box := RoomHeapMesh.build(kind).get_aabb()
		check("%d. yığın yüksek: %.2f" % [kind, box.end.y], box.end.y < 0.45)
	for day: int in _days():
		var layout := _layout(day)
		var spots := RoomHeaps.places(layout, CastleThemes.for_day(day))
		for kind: RoomSets.Heap in spots:
			for spot: Transform3D in spots[kind]:
				var room := layout.room_by_id(layout.room_at(spot * Vector3(0, 0.3, 0.3)))
				var what := "%d. şato, %s: yığın %s" % [day, room.id, spot.origin.snappedf(0.1)]
				equal(what + " yanlış odada", RoomSets.heap_of(room, CastleThemes.for_day(day)), kind)
				var body := (spot * RoomHeapMesh.BOX).grow(-0.05)
				for piece in layout.pieces:
					check(what + " %s ile iç içe" % piece.model, not piece.box().intersects(body))
				check(what + " merdivende", not layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return s.box().intersects(body)))
				for point in layout.points:
					check(what + " yakalananın ayağının altında", point.kind != LevelMarker.Kind.CELL or not body.grow(0.2).has_point(point.pos + Vector3.UP * 0.1))
				for opening in layout.openings:
					check(what + " kapının ağzında", opening.pos.distance_to(spot.origin) > 1.4)
				var own := CastleWalls.faces(layout).filter(func(f: CastleWalls.Face) -> bool: return f.front == room)
				if kind >= RoomSets.Heap.VEGETABLES:
					for x: float in [RoomHeapMesh.BOX.position.x, RoomHeapMesh.BOX.end.x]:
						var corner := spot * Vector3(x, 0.3, RoomHeapMesh.BOX.position.z)
						equal(what + ": ucu yan duvarın içinde", layout.room_at(spot * Vector3(x, 0.3, 0.3) + spot.basis.x.normalized() * signf(x) * 0.45), room.id)
						for face: CastleWalls.Face in own:
							var local := face.at.affine_inverse() * corner
							check(what + ": köşesi duvarın dibine giriyor", absf(local.x) > 2.0 or absf(local.y) > 1.0 or local.z > RoomHeaps.PLINTH - 0.01 or local.z < 0.0)
				check(what + " duvardan uzakta", own.any(func(f: CastleWalls.Face) -> bool: return absf((f.at.affine_inverse() * (spot * Vector3(0, 0, RoomHeapMesh.BOX.position.z))).z) < (0.75 if kind >= RoomSets.Heap.VEGETABLES else 0.4)))

func test_big_pieces_leave_head_room() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var kinds: Dictionary[RoomSets.Big, bool] = {}
		for room in layout.rooms:
			var kind := RoomSets.big_of(room, theme)
			if kind == RoomSets.Big.NONE:
				continue
			kinds[kind] = true
			var what := "%d. şato, %s" % [day, room.id]
			var reach := CenterpieceMesh.reach(kind, CenterpieceMesh.build(kind))
			var spot := Centerpieces.place(layout, room, reach)
			check(what + ": büyük parça sığmadı", spot.origin != Vector3.INF)
			var box := spot * reach
			check(what + ": başa değiyor, altı %.2f" % (box.position.y - room.floor_y()), box.position.y - room.floor_y() > Tuning.HEIGHT_BASE + 0.4)
			check(what + ": odadan taşıyor", room.rect.grow(-0.3).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)))
			for piece in layout.pieces:
				check(what + ": %s ile iç içe" % piece.model, not piece.box().intersects(box))
		check("%d. şatoda iki tür büyük parça tek boyayı paylaşıyor" % day, kinds.size() <= 1)

## Kirişinde ipi ya da büyük parçası olan odada başka sarkan yoktur; ikisi birbirine dolanmasın.
func test_busy_ceilings_hold_nothing_else() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var rooms := CeilingHangings.rooms_by_kind(layout, theme)
		for kind: CastleTheme.Hanging in rooms:
			for room: LevelLayout.Room in rooms[kind]:
				check("%d. şato, %s: ipin arasında sarkan var" % [day, room.id], not RoomSets.has_busy_ceiling(room, theme))
				equal("%d. şato, %s: yanlış sarkan" % [day, room.id], RoomSets.hanging_of(room, theme), kind)

func test_litter_stays_out_of_the_heaps() -> void:
	var tried := 0
	for day: int in _days():
		var heaps := RoomHeaps.places(_layout(day), CastleThemes.for_day(day))
		for own: Array in heaps.values():
			for heap: Transform3D in own:
				tried += 1
				check("%d. şatoda yığının ortası boş sayılıyor" % day, FloorLitter.in_heap(heaps, heap.origin))
				check("%d. şatoda yığından uzağı dolu sayılıyor" % day, not FloorLitter.in_heap(heaps, heap * Vector3(0, 0, 5.0) + Vector3.UP * 2.0))
	check("hiç yığın yok", tried > 5)

## Sarkanlar tek gölgelendiriciyi paylaşır; resmi verilmeyen bembeyaz kalır.
func test_everything_hanging_keeps_its_colors() -> void:
	for day: int in _days():
		var layout := _layout(day)
		for part: Node3D in [CeilingHangings.new(), Centerpieces.new(), RoomLines.new()]:
			add_child(part)
			part.call(&"setup", layout, CastleThemes.for_day(day))
			for many: MultiMeshInstance3D in part.find_children("*", "MultiMeshInstance3D", true, false):
				var paint := many.material_override as ShaderMaterial
				if paint == null:
					continue     # kımıldamayan ip kendi boyasındadır
				check("%d. şatoda sarkanın rengi yok" % day, paint.get_shader_parameter(&"atlas") is Texture2D)
				check("%d. şatoda sarkanın resimde yeri yok" % day, many.multimesh.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV != 0)
			part.free()

## Her odanın süsü ayrı parçadır, bakılmayan odanınki çizilmez: sınır şatonun toplamına değil, odaya konur.
func test_room_sets_stay_light() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var calls := 0
		for part: Node3D in [RoomLines.new(), RoomHeaps.new(), Centerpieces.new(), FloorLitter.new()]:
			add_child(part)
			part.call(&"setup", layout, CastleThemes.for_day(day))
			for one in part.get_children():
				var own := [one] if one is GeometryInstance3D else one.get_children()
				var triangles := 0
				for many: MultiMeshInstance3D in own:
					triangles += many.multimesh.mesh.get_faces().size() / 3 * many.multimesh.instance_count
				check("%d. şatoda bir odanın süsü ağır: %d üçgen" % [day, triangles], triangles < (24000 if one is GeometryInstance3D else 45000))
				check("%d. şatoda bir odanın ipi %d ayrı çizim" % [day, own.size()], own.size() <= RoomLineMesh.THINGS[RoomSets.Line.GARMENTS].size() + 2)
				calls += 1
			part.free()
		check("%d. şatoda oda süsleri %d ayrı çizim" % [day, calls], calls <= layout.rooms.size() * 3)

func test_pieces_are_split_by_room() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var random := RandomNumberGenerator.new()
		random.seed = FloorLitter.SEED
		var spots := FloorLitter.places(layout, random)
		var count := 0
		for own: Array[Transform3D] in LowPoly.by_room(layout, spots):
			var rooms := own.map(func(spot: Transform3D) -> StringName: return layout.room_at(spot.origin + Vector3.UP * 0.3))
			check("%d. şatoda iki odanın döküntüsü birlikte çiziliyor: %s" % [day, rooms], rooms.count(rooms[0]) == rooms.size())
			var reach := AABB(own[0].origin, Vector3.ZERO)
			for spot in own:
				reach = reach.expand(spot.origin)
			check("%d. şatoda birlikte çizilen döküntü %.1f m'ye yayılmış" % [day, reach.get_longest_axis_size()], reach.get_longest_axis_size() <= LowPoly.PATCH)
			count += own.size()
		equal("%d. şatoda döküntü kayboldu" % day, count, spots.size())

## Sarkanlar model olduğundan toplamları değil, bir odada birden görülebilenleri sınırlıdır: her sıra kendi odasındadır,
## bakılmayan odanınki çizilmez.
func test_hangings_are_drawn_room_by_room() -> void:
	for day: int in _days():
		var layout := _layout(day)
		var random := RandomNumberGenerator.new()
		random.seed = CeilingHangings.SEED
		var seen: Dictionary[StringName, int] = {}
		var calls := 0
		var kinds := CeilingHangings.rooms_by_kind(layout, CastleThemes.for_day(day))
		for kind: CastleTheme.Hanging in kinds:
			var mesh := HangingMesh.build(kind)
			for row in CeilingHangings.rows(CeilingHangings.places(layout, random, mesh.get_aabb().size.z, kinds[kind])):
				var rooms: Array = row.map(func(spot: Transform3D) -> StringName: return layout.room_at(spot.origin - Vector3.UP * 1.5))
				check("%d. şatoda bir sıra birden çok odaya yayılmış: %s" % [day, rooms], rooms.count(rooms[0]) == rooms.size())
				seen[rooms[0]] = seen.get(rooms[0], 0) + mesh.get_faces().size() / 3 * row.size()
				calls += 1
		var most: int = seen.values().max()
		check("%d. şatoda bir odanın tavanı ağır: %d üçgen" % [day, most], most < 40000)
		check("%d. şatoda sarkanlar %d ayrı çizim" % [day, calls], calls <= 48)

## Odanın ortasına serilen bütünüyle o odanın boş döşemesindedir; halının, yığının, merdivenin, gıcırdayan zeminin ve
## saklanma yerinin üstüne gelmez. Döşemeye kakılan (`INLAID`) eşyanın tam altındadır, her heykele bir tane düşebilir.
func test_floor_works_lie_on_free_floor() -> void:
	var used: Dictionary[RoomSets.Ground, int] = {}
	for day: int in _days():
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var heaps := RoomHeaps.places(layout, theme)
		var works := FloorWorks.places(layout, heaps)
		var rugs := FloorRugs.places(layout)
		var dressed: Dictionary[StringName, bool] = {}
		for kind: RoomSets.Ground in works:
			used[kind] = used.get(kind, 0) + works[kind].size()
			var half := Vector3(FloorWorks.SPAN[kind].x / 2.0, 0.0, FloorWorks.SPAN[kind].y / 2.0)
			for spot: Transform3D in works[kind]:
				var room := layout.room_by_id(layout.room_at(spot.origin + Vector3.UP * 0.3))
				var what := "%d. şato, %s" % [day, room.id]
				var beside := RoomSets.beside_of(room) == kind
				check(what + ": başka odanın parçası", beside or RoomSets.ground_of(room) == kind)
				for other: RoomSets.Ground in works:
					check(what + ": yanındakinin üstünde", other == kind or not works[other].any(func(near_by: Transform3D) -> bool:
						return near_by.origin.distance_to(spot.origin) < (minf(FloorWorks.SPAN[other].x, FloorWorks.SPAN[other].y) + minf(FloorWorks.SPAN[kind].x, FloorWorks.SPAN[kind].y)) * 0.5 * spot.basis.x.length()))
				var others: Array[Transform3D] = []
				others.assign(works[kind].filter(func(other: Transform3D) -> bool: return other != spot))
				check(what + ": iki parça üst üste", beside or not dressed.has(room.id) if not FloorWorks.INLAID.has(kind) else others.all(func(other: Transform3D) -> bool:
					return other.origin.distance_to(spot.origin) >= FloorWorks.SPAN[kind].x / 2.0 * (spot.basis.x.length() + other.basis.x.length())))
				dressed[room.id] = true
				if FloorWorks.INLAID.has(kind):
					_check_inlay(what, layout, room, kind, spot)
				near(what + ": döşemede değil", spot.origin.y, room.floor_y() + LevelLayout.FLOOR_TOP, 0.001)
				var flat := spot * AABB(-half, half * 2.0)
				check(what + ": duvara giriyor", room.rect.grow(-0.5).encloses(Rect2(flat.position.x, flat.position.z, flat.size.x, flat.size.z)))
				for x: float in [flat.position.x, flat.end.x]:
					for z: float in [flat.position.z, flat.end.z]:
						equal(what + ": odadan taşıyor", layout.room_at(Vector3(x, spot.origin.y + 0.1, z)), room.id)
				flat = flat.grow(0.05)
				check(what + ": halının üstünde", not rugs.any(func(rug: Transform3D) -> bool: return flat.intersects(rug * AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 0, 1)))))
				for own: Array in heaps.values():
					check(what + ": yığının altında", not own.any(func(heap: Transform3D) -> bool: return flat.intersects(heap * RoomHeapMesh.BOX)))
				for p in layout.points:
					check("%s: %s alanını örtüyor" % [what, p.tag], p.kind != LevelMarker.Kind.HAZARD or p.tag in FloorWorks.PASSING or not p.zone.has_volume() or not p.zone.intersects(flat))
				check(what + ": merdivenin altında", not layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return s.box().intersects(flat)))
				check(what + ": saklanma yerinin altında", not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return "hide_" in String(p.model) and p.box().intersects(flat)))
				check(what + ": ortası örtülü sayılmıyor", FloorWorks.covers(works, spot.origin))
		check("%d. şatoda zemin süsü yok" % day, not dressed.is_empty())
	for kind: RoomSets.Ground in FloorWorks.MODELS:
		check("hiçbir odaya serilmedi: %s" % FloorWorks.MODELS[kind], used.has(kind))

## Yuvarlak kakma: ortasında eşyası durur, kenarı sütuna ve kilime değmez.
func _check_inlay(what: String, layout: LevelLayout, room: LevelLayout.Room, kind: RoomSets.Ground, spot: Transform3D) -> void:
	var middle := Vector2(spot.origin.x, spot.origin.z)
	var reach := FloorWorks.SPAN[kind].x / 2.0 * spot.basis.x.length()
	if FloorWorks.INLAID[kind] == &"":
		check(what + ": odanın ortasında değil", middle.distance_to(room.rect.get_center()) < 0.01)
	else:
		check(what + ": üstünde %s yok" % FloorWorks.INLAID[kind], layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.model == FloorWorks.INLAID[kind] and p.pos.distance_to(spot.origin) < 0.1))
	for p in layout.pieces:
		if p.room == room.id and FloorWorks.ROOTED.any(func(part: String) -> bool: return part in String(p.model)):
			var box := p.box()
			check("%s: %s ile iç içe" % [what, p.model], middle.distance_to(middle.clamp(Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.end.z))) >= reach)

## Üstüne basılır ve eşya düşer: ayak izi de yere düşen kolye de gömülmez. Yerini bulan ölçü modelinkidir.
func test_floor_works_are_thin_and_as_big_as_they_say() -> void:
	for kind: RoomSets.Ground in FloorWorks.MODELS:
		var box := LowPoly.model(FloorWorks.MODELS[kind]).get_aabb()
		var name := FloorWorks.MODELS[kind]
		check("%s kalın: %.3f" % [name, box.end.y], box.end.y < Footprints.OVER_FLOOR)
		var span := FloorWorks.SPAN[kind]
		check("%s ölçüsü başka: %s" % [name, box.size], box.size.x <= span.x + 0.02 and box.size.z <= span.y + 0.02 and box.size.x > span.x - 0.25 and box.size.z > span.y - 0.25)
