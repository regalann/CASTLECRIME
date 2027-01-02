extends TestCase
## Şatonun süslerini denetler: flamalar boş duvarda, ay huzmeleri doğru pencerede, kımıldayan parçalar birbiriyle uyumlu.

const VISUALS := preload("res://visuals/visuals.tscn")
const MOON := CastleAir.MOON_ANGLES
const TIMBER := preload("res://visuals/materials/joinery.gdshader")
const FIRST_WOOD := 10.0   # treasure.png'de ilk ahşap şeridi

class Thief extends Node3D:
	var peer_id := 6
	var height := 0.5
	var body_height: float:
		get:
			return height

var atmosphere: CastleAtmosphere

func before_each() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")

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

## Oyundaki yerlerin aynısı çıksın diye tohumu bellidir.
func _random(seed_number: int) -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = seed_number
	return random

func _moon_way() -> Vector3:
	return -Basis.from_euler(MOON * (PI / 180.0)).z

func _dressed(type: String) -> Node:
	return atmosphere.find_children("*", type, true, false)[0]

## Oda oda çizilen süsün kaç ayrı modeli var.
func _kinds(type: String) -> int:
	var seen: Dictionary[Mesh, bool] = {}
	for part: MultiMeshInstance3D in _dressed(type).get_children():
		seen[part.multimesh.mesh] = true
	return seen.size()

func _model(path: String, at: Vector3, parent: Node) -> Node3D:
	var model: Node3D = (load("res://assets/%s.glb" % path) as PackedScene).instantiate()
	parent.add_child(model)
	model.position = at
	return model

## Planın kendi koyduğu sancak ve sancaklı sütun da şatonun rengini taşır; eskiden hepsi kırmızı ya da maviydi.
func test_the_plans_own_banners_wear_the_castle() -> void:
	var flown := 0
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var theme := CastleThemes.for_day(day)
		var placed := castle.layout.pieces.filter(func(p: LevelLayout.Piece) -> bool: return String(p.model).begins_with("props/banner_") or p.model == PillarWraps.DECORATED).size()
		equal("%d. şato: boyanan sancak" % day, WallHangings.fly(castle, theme), placed)
		flown += placed
		for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
			var path := mesh.mesh.resource_path if mesh.mesh else ""
			if not path.begins_with(WallHangings.BANNERS) and not path.begins_with(WallHangings.PILLAR):
				continue
			var paint := mesh.material_override as ShaderMaterial
			for surface in mesh.mesh.get_surface_count():
				paint = mesh.get_surface_override_material(surface) as ShaderMaterial if mesh.get_surface_override_material(surface) else paint
			check("%d. şato: %s boyasız" % [day, path.get_file()], paint != null)
			check("%d. şato: %s mavi kaldı" % [day, path.get_file()], not "_blue" in path)
			if paint:
				equal("%d. şato: kumaşın rengi" % day, paint.get_shader_parameter(&"cloth"), theme.cloth)
		castle.free()
	check("planların hiçbirinde sancak yok", flown >= 10)

func test_every_theme_has_its_banner() -> void:
	var emblems: Dictionary[StringName, bool] = {}
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		check("%d. şatonun flama modeli yok" % day, ResourceLoader.exists("res://assets/props/%s.glb" % theme.banner))
		check("%d. şatonun arması yok" % day, ResourceLoader.exists("res://visuals/materials/emblems/%s.svg" % theme.emblem))
		check("%d. şatonun arması başkasınınki" % day, not emblems.has(theme.emblem))
		check("%d. şatoda arma kumaştan seçilmiyor" % day, absf(theme.cloth.get_luminance() - theme.thread.get_luminance()) > 0.15)
		emblems[theme.emblem] = true

## Bütün şatolarda: flama mobilyanın, rafın veya kapının önüne asılmaz; huzme yalnızca açık pencereden içeri girer.
func test_dressing_fits_every_castle() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		var layout: LevelLayout = castle.layout_script.new()
		var size := LevelKit.bounds(StringName("props/%s" % CastleThemes.for_day(day).banner))
		var banners := WallHangings.banner_spots(layout, size)
		var leaves := DoorLeaf.when_open(layout)
		check("%d. şatoda flama yok" % day, not banners.is_empty())
		for spot in banners:
			var cloth := spot * size
			check("%d. şatoda flama eşyayla iç içe: %s" % [day, spot.origin], not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return cloth.intersects(p.box())))
			check("%d. şatoda açık kapı kanadı flamanın üstüne geliyor: %s" % [day, spot.origin], not leaves.any(cloth.intersects))
			var front := spot * Vector3(0, 1, 1)
			var room := layout.room_at(front)
			check("%d. şatoda flama duvarın içine bakıyor: %s" % [day, front], room != &"" or layout.occupant(0, floori(front.x / LevelLayout.CELL), floori(front.z / LevelLayout.CELL)) != null)
		for shaft in MoonShafts.beams(layout, _moon_way()):
			var start := shaft * Vector3(0, 0, -0.5) + _moon_way() * 0.1
			var room := layout.room_by_id(layout.room_at(start))
			check("%d. şatoda huzme odada başlamıyor" % day, room != null and not room.open_sky)
			check("%d. şatoda huzme aşağı inmiyor" % day, shaft.basis.z.normalized().is_equal_approx(_moon_way()))
			# Balkonlu odada korkuluğun üstünden aşağıdaki odaya da düşer.
			var lands := layout.room_by_id(layout.room_at(shaft * Vector3(0, 0, 0.49)))
			check("%d. şatoda huzme zeminin altına iniyor" % day, lands != null and (shaft * Vector3(0, 0, 0.5)).y > lands.floor_y() - 0.3)
		for face in CastleWalls.faces(layout):
			check("%d. şatoda korkuluk duvar sayılıyor" % day, layout.edges[face.key] != LevelLayout.Edge.RAIL)
		castle.free()

## Halı bütünüyle kendi odasının döşemesindedir; gıcırdayan zemini, merdiveni, saklanma yerini ve başka halıyı örtmez.
func test_rugs_lie_on_free_floor() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		var layout: LevelLayout = castle.layout_script.new()
		var rugs := FloorRugs.places(layout)
		check("%d. şatoda halı az: %d" % [day, rugs.size()], rugs.size() >= 2)
		var laid: Array[AABB] = []
		for rug in rugs:
			var flat := (rug * AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 0, 1))).grow(0.05)
			var room := layout.room_by_id(layout.room_at(rug.origin))
			var where := "%d. şatoda %s odasında halı" % [day, room.id]
			near("%s döşemede değil" % where, rug.origin.y, room.floor_y() + LevelLayout.FLOOR_TOP, 0.02)
			check("%s duvara giriyor" % where, room.rect.grow(-0.5).encloses(Rect2(flat.position.x, flat.position.z, flat.size.x, flat.size.z)))
			for x: float in [flat.position.x, flat.end.x]:
				for z: float in [flat.position.z, flat.end.z]:
					equal("%s boşluğa taşıyor" % where, layout.room_at(Vector3(x, rug.origin.y, z)), room.id)
			check("%s başka halının üstünde" % where, not laid.any(flat.intersects))
			laid.append(flat)
			for p in layout.points:
				check("%s %s alanını örtüyor" % [where, p.tag], p.kind != LevelMarker.Kind.HAZARD or not p.zone.has_volume() or not p.zone.intersects(flat))
			for s in layout.stairs:
				check("%s merdivenin altında" % where, not s.box().intersects(flat))
			for p in layout.pieces:
				check("%s saklanma yerinin altında" % where, "hide_" not in String(p.model) or not p.box().intersects(flat))
		castle.free()

func test_litter_lies_on_free_floor() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var spots := FloorLitter.places(layout, _random(FloorLitter.SEED))
		check("%d. şatoda yere dökülen az: %d" % [day, spots.size()], spots.size() >= 25)
		for spot in spots:
			var room := layout.room_by_id(layout.room_at(spot.origin + Vector3.UP * 0.3))
			check("%d. şatoda döküntü oda dışında: %s" % [day, spot.origin], room != null and not room.open_sky)
			near("%d. şatoda döküntü yerde değil" % day, spot.origin.y, room.floor_y() + LevelLayout.FLOOR_TOP, 0.001)
			check("%d. şatoda döküntü merdivende: %s" % [day, spot.origin], not layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return s.box().has_point(spot.origin + Vector3.UP * 0.1)))
			check("%d. şatoda döküntü kapı ağzında: %s" % [day, spot.origin], not layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(spot.origin) < 1.0))

## Taşlar döşeme modelinin kendisindedir: yerleri modelden okunur, tablodaki eskirse burası söyler.
func test_litter_keeps_off_stones_and_each_other() -> void:
	var bumps: Array[Vector2] = []
	for point in LowPoly.model(LevelLayout.DIRT).get_faces():
		if point.y > LevelLayout.FLOOR_TOP + 0.01:
			bumps.append(Vector2(point.x, point.z) + Vector2.ONE * LevelLayout.CELL * 0.5)
	check("toprak döşemede taş yok", not bumps.is_empty())
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var laid: Array[Vector3] = []
		for spot in FloorLitter.places(layout, _random(FloorLitter.SEED)):
			var at := spot.origin
			var here := Vector2(fposmod(at.x, LevelLayout.CELL), fposmod(at.z, LevelLayout.CELL))
			var dirt := layout.room_by_id(layout.room_at(at + Vector3.UP * 0.3)).floor_model == LevelLayout.DIRT
			check("%d. şatoda döküntü taşın üstünde: %s" % [day, at], not dirt or bumps.all(func(bump: Vector2) -> bool: return bump.distance_to(here) > 0.15))
			check("%d. şatoda iki döküntü üst üste: %s" % [day, at], laid.all(func(other: Vector3) -> bool: return other.distance_to(at) >= FloorLitter.APART))
			laid.append(at)

## Ağ iki duvarla tavanın birleştiği köşeye gerilir: köşenin iki yanı duvar, içi odadır.
func test_webs_hang_in_ceiling_corners() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var webs := Cobwebs.corners(layout)
		check("%d. şatoda boş köşe az: %d" % [day, webs.size()], webs.size() >= 10)
		for web in webs:
			var room := layout.room_by_id(layout.room_at(web * Vector3(1, -1, 1)))
			check("%d. şatoda ağ oda dışında: %s" % [day, web.origin], room != null and not room.open_sky)
			near("%d. şatoda ağ tavandan uzak" % day, web.origin.y, room.floor_y() + room.height, 0.6)
			for way: Vector3 in [web.basis.x, web.basis.z]:
				var wall := web.origin - way.normalized() * Cobwebs.CAP
				check("%d. şatoda ağın tutunduğu duvar yok: %s" % [day, wall], CastleWalls.faces(layout).any(func(f: CastleWalls.Face) -> bool: return AABB(Vector3(-2.1, 0, -0.1), Vector3(4.2, 4, 0.2)).has_point(f.at.affine_inverse() * wall)))

## Sarkanlar kirişin altına asılıdır; mobilyaya, merdivene ve kapıya değmez, boyu uzamamış oyuncunun başına çarpmaz.
func test_hangings_leave_the_way_clear() -> void:
	for kind: CastleTheme.Hanging in CastleTheme.Hanging.values():
		var box := HangingMesh.build(kind).get_aabb()
		check("%d. süs kirişten aşağı sarkmıyor: %s" % [kind, box], absf(box.end.y) < 0.03 and box.size.y > 0.5 and box.size.y < HangingMesh.LONGEST + 0.03)
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var spots: Array[Transform3D] = []
		var rooms := CeilingHangings.rooms_by_kind(layout, CastleThemes.for_day(day))
		for kind: CastleTheme.Hanging in rooms:
			spots.append_array(CeilingHangings.places(layout, _random(CeilingHangings.SEED), HangingMesh.build(kind).get_aabb().size.z, rooms[kind]))
		check("%d. şatoda tavandan sarkan az: %d" % [day, spots.size()], spots.size() >= 15)
		for spot in spots:
			var low := spot * Vector3(0, -HangingMesh.LONGEST, 0)
			var room := layout.room_by_id(layout.room_at(low - Vector3.UP * 0.5))
			check("%d. şatoda süs oda dışında: %s" % [day, low], room != null and not room.open_sky)
			near("%d. şatoda süs kirişe asılı değil" % day, spot.origin.y, room.floor_y() + room.height - CeilingHangings.BEAM, 0.01)
			check("%d. şatoda süs alçakta: %s" % [day, low], low.y - room.floor_y() > Tuning.HEIGHT_BASE + 0.4)
			var body := AABB(low, spot.origin - low).grow(0.15)
			check("%d. şatoda süs eşyayla iç içe: %s" % [day, low], not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return body.intersects(p.box())))
			check("%d. şatoda süs merdivende: %s" % [day, low], not layout.on_stairs(low))
			var top := Vector3i(room.level + roundi(room.height / LevelLayout.STOREY) - 1, floori(spot.origin.x / LevelLayout.CELL), floori(spot.origin.z / LevelLayout.CELL))
			check("%d. şatoda süs gökyüzünden sarkıyor: %s" % [day, spot.origin], top.x == room.level or not layout.opens_to_sky(top))

## Tutsağın bakacağı bir şey olsun: her zindanın boş duvarlarında, hücrenin içine bakan en az üç karalama.
func test_every_cell_has_doodles_on_its_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var spots := CellDoodles.places(layout)
		check("%d. şatonun zindanında %d karalama var" % [day, spots.size()], spots.size() >= 3)
		for spot in spots:
			var room := layout.room_by_id(layout.room_at(spot * Vector3(0, 0.5, 0)))
			check("%d. şatoda karalama zindanın dışında: %s" % [day, spot.origin], room.dead_end and room.rect.grow(0.01).has_point(Vector2(spot.origin.x, spot.origin.z)))
			check("%d. şatoda karalama baş aşağı: %s" % [day, spot.origin], spot.basis.z.dot(Vector3.DOWN) > 0.98)

## Fare evi her şatonun içinde, önü boş bir duvarın dibindedir; su basan, sisli veya kapı ağzı olan yerde değildir.
func test_every_castle_has_a_mouse_house() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var at := MouseHouse.place(layout, CastleThemes.for_day(day).id)
		check("%d. şatoda fare evi yok" % day, at != Transform3D())
		var room := layout.room_by_id(layout.room_at(at * Vector3(0, 0.3, 0.6)))
		check("%d. şatoda fare evi oda dışında: %s" % [day, at.origin], room != null and not room.open_sky and not room.dead_end)
		near("%d. şatoda fare evi yerde değil" % day, at.origin.y, room.floor_y() + LevelLayout.FLOOR_TOP, 0.001)
		var yard := at * AABB(Vector3(-0.7, 0.05, 0.05), Vector3(1.2, 0.3, 1.0))
		check("%d. şatoda fare evinin önü dolu" % day, not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return yard.intersects(p.box())))
		for p in layout.points:
			check("%d. şatoda fare evi %s içinde" % [day, p.tag], p.kind != LevelMarker.Kind.HAZARD or not p.zone.intersects(yard))
		check("%d. şatoda fare evi kapı ağzında" % day, not layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(at.origin) < 1.2))

func test_the_mouse_trusts_only_the_tiny() -> void:
	var house := MouseHouse.new()
	add_child(house)
	house.set_process(false)
	house.setup(_layout(1), CastleThemes.for_day(1))
	var live := func(seconds: float) -> void:
		for i in int(seconds * 20.0):
			house._process(0.05)
	var lit := func() -> bool: return house.find_children("*", "OmniLight3D", true, false)[0].visible
	live.call(1.0)
	check("yalnızken ışığı yanmıyor", lit.call())
	check("kimse yokken el sallıyor", not house.is_greeting())
	var thief := Thief.new()
	thief.add_to_group(&"players")
	add_child(thief)
	thief.global_position = (house.get_child(0) as Node3D).to_global(Vector3(0.2, 0, 1.0))
	thief.height = 0.5
	live.call(3.0)
	check("cüceye çıkıp el sallamıyor", house.is_greeting() and lit.call())
	thief.height = Tuning.HEIGHT_BASE
	live.call(1.0)
	check("iri birinden kaçmıyor", house.is_hiding() and not lit.call())
	thief.global_position.y += 40.0
	live.call(MouseHouse.CALM + 1.0)
	check("korkutan gidince kapısını açmıyor", not house.is_hiding() and lit.call())

## Merdivenin arkasındaki duvar odaya bakar; arkası başka odaya veya duvara dayanan merdivene konmaz.
func test_stairs_show_a_wall_from_behind() -> void:
	var count := 0
	var top := LevelKit.bounds(&"structure/wall").end.y
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for back in StairBacks.places(layout):
			count += 1
			var gap := back.origin.y + LevelLayout.STOREY + LevelLayout.FLOOR_TOP - (back * Vector3(0, top, 0)).y
			check("%d. şatoda duvarın tepesi üst döşemeyle kırpışıyor: %s m" % [day, gap], gap > 0.02 and gap < 0.15)
			var seen_from := back.origin + Vector3.UP - back.basis.z.normalized()
			check("%d. şatoda merdivenin arkası odaya bakmıyor: %s" % [day, seen_from], layout.room_at(seen_from) != &"")
			check("%d. şatoda duvar merdivenin içinde: %s" % [day, back.origin], not layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return s.box().has_point(seen_from)))
	check("arkası giydirilen merdiven az: %d" % count, count >= 10)

func test_door_leaves_fill_their_frame() -> void:
	for edge: LevelLayout.Edge in [LevelLayout.Edge.DOOR, LevelLayout.Edge.WIDE]:
		var wall := (load("res://assets/%s.glb" % LevelLayout.EDGE_MODELS[edge]) as PackedScene).instantiate()
		var hole := 9.0
		for v: Vector3 in (wall.get_child(0) as MeshInstance3D).mesh.get_faces():
			if v.y < 2.0:
				hole = minf(hole, absf(v.x))
		wall.free()
		var door := Door.new()
		door.setup(LevelLayout.PASSAGES[edge][1] as Vector2)
		DoorLeaf.fit(door)
		DoorLeaf.fit(door)   # aynı kapı ikinci kez geçerse yeniden büyümez
		var reach := AABB(Vector3.UP, Vector3.ZERO)
		for hinge in door.get_children():
			for leaf in hinge.get_children():
				if leaf is MeshInstance3D:
					reach = reach.merge((hinge as Node3D).transform * (leaf as MeshInstance3D).transform * (leaf as MeshInstance3D).mesh.get_aabb())
		check("%s kapısı boşluğu doldurmuyor: %s, boşluk %s" % [LevelLayout.Edge.keys()[edge], reach, hole], absf(reach.end.x - hole) < 0.01 and absf(reach.position.x + hole) < 0.01)
		door.free()

func test_the_talking_door_has_planks_behind() -> void:
	for model: String in VoiceDoor.FACES.values() + ["voice_door_pirate"]:
		var leaf: MeshInstance3D = _model("obstacles/%s" % model, Vector3.ZERO, self).find_child(VoiceDoorBack.LEAF, true, false)
		var back := VoiceDoorBack.fit(leaf, Color.WHITE)
		var planks := back.mesh.get_aabb()
		near("%s: tahtalar arka yüzde değil" % model, planks.end.z, VoiceDoorBack.BACK, 0.001)
		check("%s: tahtalar kanattan taşıyor: %s" % [model, planks], leaf.mesh.get_aabb().grow(0.08).encloses(planks))
		check("%s: tahtalar yarım: %s" % [model, planks], planks.size.y > 2.5 and planks.size.x > 1.6)
		check("%s: ikinci kez takılıyor" % model, VoiceDoorBack.fit(leaf, Color.WHITE) == back)

## Duvar modelinin altı açıktır: boşluğun üstünde duran her duvarın altında onu kapatan bir kiriş olmalı.
func test_hanging_walls_have_a_ledge() -> void:
	var beams := 0
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		var layout: LevelLayout = castle.layout_script.new()
		var spots := CastleLedges.spots(layout)
		beams += spots.size()
		for face in CastleWalls.faces(layout):
			if layout.edges.get(face.key - Vector4i(1, 0, 0, 0), LevelLayout.Edge.OPEN) not in CastleWalls.SEE_THROUGH:
				continue
			if not CastleWalls.is_over_void(layout, face.key.x, face.cell):
				continue
			var foot := face.at * Vector3(1.9, -0.05, 0.45)
			check("%d. şatoda duvarın altı açık: %s" % [day, foot], spots.any(func(t: Transform3D) -> bool: return AABB(-Vector3.ONE * 0.5, Vector3.ONE).has_point(t.affine_inverse() * foot)))
		castle.free()
	check("hiç kiriş yok", beams > 50)

## Rafa konan eşya tozda, duvara asılan duvarda iz bırakır; listede unutulanın kartı havada kalırdı.
func test_every_hung_thing_marks_its_wall() -> void:
	for day in range(1, Castles.count() + 1):
		for p in _layout(day).points:
			if p.kind == LevelMarker.Kind.LOOT:
				# Kasadaki külçe duvarda değil, kasanın tabanında durur.
				var hung := p.base > 0.0 and p.piece == null and not p.locked
				equal("%d. şatoda %s duvarda asılı mı" % [day, p.tag], StolenSpot.WALLED.has(p.tag), hung)

func test_furniture_takes_the_castles_fabric() -> void:
	var seen: Array[String] = []
	for day: int in [1, 4, 7]:
		var castle := _castle(day)
		CastlePaint.upholster(castle, CastleThemes.for_day(day))
		for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
			var model := mesh.mesh.resource_path.get_file()
			if model.begins_with("rug_") or CastlePaint.SOFT.any(model.begins_with):
				check("%s kendi renginde kaldı" % model, mesh.material_override is ShaderMaterial)
				seen.append(model)
			elif model.begins_with("hide_"):
				# Yalnızca damar alır: kumaş boyası, saklanılan yatağın ve perdenin kırmızısını değiştirirdi.
				var worn := mesh.get_surface_override_material(0) as ShaderMaterial
				check("saklanma yerinin rengi değişti: %s" % model, mesh.material_override == null and worn and worn.shader == TIMBER)
		castle.free()
	for model: String in CastlePaint.SOFT + ["rug_oval", "rug_rectangle"]:
		check("%s hiç yok" % model, seen.any(func(one: String) -> bool: return one.begins_with(model)))

## Damarın yönü modelin içindedir (assets/_build/treasure_art.py, RUNS): masanın tahtaları boyuna, bacakları yukarı gider.
## Eski düzenle üretilmiş bir modelde bütün damarlar yukarı bakar.
func test_furniture_knows_which_way_its_boards_run() -> void:
	var code := FileAccess.get_file_as_string("res://visuals/materials/joinery.gdshaderinc")
	check("ahşabın şeridi gölgelendiricide başka", "const float WOOD = %.1f;" % FIRST_WOOD in code)
	for model: String in ["furniture/table_long", "furniture/bookcase_tall", "hide_spots/hide_wardrobe", "hide_spots/hide_chest", "hideout/workbench"]:
		var lanes: Array[int] = [0, 0, 0]
		var piece := (load("res://assets/%s.glb" % model) as PackedScene).instantiate()
		var mesh := (piece.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		piece.free()
		for uv: Vector2 in mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
			var strip := uv.x * 32.0 - FIRST_WOOD
			if strip >= 0.0 and strip < 3.0 and uv.y > 0.375:
				var lane := fposmod(strip, 1.0)
				lanes[0 if lane < 0.375 else 2 if lane > 0.625 else 1] += 1
		check("%s: enine %d, yukarı %d, derine %d köşe" % [model, lanes[0], lanes[1], lanes[2]], lanes.min() > 0)

## Örgü gövdenin kenarında başlar: saçağın boyu değişip CastlePaint.FRINGE eski kalırsa desen saçağa taşar.
func test_rug_pattern_stops_at_the_fringe() -> void:
	for model: String in ["rug_rectangle_a", "rug_rectangle_stripes_a"]:
		var mesh := ((load("res://assets/furniture/%s.glb" % model) as PackedScene).instantiate().get_child(0) as MeshInstance3D).mesh
		var body := 0.0
		for point in mesh.get_faces():
			if point.y > 0.04:
				body = maxf(body, point.x)
		var edge := mesh.get_aabb().end.x - CastlePaint.FRINGE
		check("%s: gövde %.3f m'de bitiyor, örgü %.3f m'de başlıyor" % [model, body, edge], body < edge and body > edge - 0.05)

## Mobilyanın üstüne konan eşya havada kalmaz: modelin ortasında, level_kit.gd'nin söylediği yükseklikte gerçekten bir yüz
## vardır. Modeli yeniden çizerken düzeni değişirse bunu yakalar.
func test_furniture_tops_are_where_things_are_put() -> void:
	for key: StringName in LevelKit.SURFACES:
		var model := LevelKit.create(key)
		add_child(model)
		for height: float in LevelKit.SURFACES[key]:
			var from := Vector3(0, height + 0.2, LevelKit.bounds(key).get_center().z)
			var top := -INF
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var way := part.global_transform.affine_inverse()
				var hit := part.mesh.generate_triangle_mesh().intersect_ray(way * from, way.basis * Vector3.DOWN)
				if hit:
					top = maxf(top, (part.global_transform * (hit.position as Vector3)).y)
			check("%s: %.2f m'ye konan eşyanın altı dolu (en yakın yüz %.2f m'de)" % [key, height, top], top > height - 0.1)
		model.queue_free()

## Eşler yalnızca görüntüdür: ölçüleri aynıdır, ganimet konan rafları boştur.
func test_looks_fit_the_same_place() -> void:
	for model in PieceLooks.LOOKS:
		var first := _model(model, Vector3.ZERO, self)
		var loose := 0.03 if model.begins_with("furniture/") else 0.12  # çitin otu
		var size := (first.get_child(0) as MeshInstance3D).get_aabb()
		first.free()
		for look: StringName in PieceLooks.LOOKS[model]:
			var piece := _model(look, Vector3.ZERO, self)
			var box := (piece.get_child(0) as MeshInstance3D).get_aabb()
			check("%s eşiyle aynı ölçüde değil: %s / %s" % [look, box, size], box.position.distance_to(size.position) < loose and box.end.distance_to(size.end) < loose)
			for shelf: float in LevelKit.SURFACES.get(model, []):
				var room := AABB(Vector3(-0.70, shelf + 0.01, -0.16), Vector3(1.40, 0.24, 0.30))
				var inside := Array((piece.get_child(0) as MeshInstance3D).mesh.get_faces()).filter(room.has_point)
				equal("%s ganimet rafında duran bir şey var, yükseklik %.2f" % [look, shelf], inside.size(), 0)
			piece.free()

func test_neighbours_do_not_look_the_same() -> void:
	equal("sırayla dağılmıyor", PieceLooks.share(PackedVector3Array([Vector3(3, 0, 0), Vector3(5, 0, 0), Vector3(7, 0, 0), Vector3(9, 0, 0)]), 3), PackedInt32Array([0, 1, 2, 0]))
	var seen: Dictionary[String, bool] = {}
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		PieceLooks.vary(castle)
		var worn: Dictionary[String, PackedVector3Array] = {}
		for piece: Node3D in castle.find_children("*", "Node3D", true, false):
			if PieceLooks.name_of(piece) not in PieceLooks.LOOKS:
				continue
			var look := (piece.get_child(0) as MeshInstance3D).mesh.resource_path.trim_prefix(PieceLooks.MODELS).get_slice(".", 0)
			for other in worn.get(look, PackedVector3Array()):
				check("%d. şatoda yan yana iki %s aynı" % [day, look], other.distance_to(piece.global_position) > 2.2)
			worn.get_or_add(look, PackedVector3Array()).append(piece.global_position)
			seen[look] = true
			check("%s çarpışmasını kaybetti" % look, not piece.find_children("*", "CollisionShape3D", true, false).is_empty())
		castle.free()
	for model in PieceLooks.LOOKS:
		for look: String in PieceLooks.LOOKS[model]:
			check("%s hiçbir şatoda yok" % look, look in seen)

## Her şatonun ağacı kendinindir, planın ağaç koyduğu yere sığar ve yaprağı şatonun rengindedir. Yürüyenin gözü dala girmesin
## diye baş hizasında gövdeden başka bir şey yoktur.
func test_every_castle_plants_its_own_trees() -> void:
	var first := _model(PieceLooks.TREE, Vector3.ZERO, self)
	var place := (first.get_child(0) as MeshInstance3D).get_aabb().grow(0.08)
	first.free()
	var planted: Dictionary[StringName, int] = {}
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for tree in theme.trees:
			check("%s hem %d. hem %d. şatoda" % [tree, planted.get(tree, 0), day], not planted.has(tree))
			planted[tree] = day
			var model := _model(StringName("structure/" + tree), Vector3.ZERO, self)
			var body := model.get_child(0) as MeshInstance3D
			check("%s yerine sığmıyor: %s / %s" % [tree, body.get_aabb(), place], place.encloses(body.get_aabb()))
			var ahead := Array(body.mesh.get_faces()).filter(func(v: Vector3) -> bool: return v.y > 0.25 and v.y < 1.9 and Vector2(v.x, v.z).length() > 0.52)
			equal("%s yürüyenin önüne dal uzatıyor" % tree, ahead.size(), 0)
			model.free()
		var castle := _castle(day)
		PieceLooks.plant(castle, theme)
		CastlePaint.apply(castle, theme)
		var worn: Dictionary[StringName, bool] = {}
		for piece: Node3D in castle.find_children("*", "Node3D", true, false):
			if PieceLooks.name_of(piece) != PieceLooks.TREE:
				continue
			var body := piece.get_child(0) as MeshInstance3D
			worn[StringName(body.mesh.resource_path.get_file().get_basename())] = true
			check("%d. şatoda ağacın çarpışması gitti" % day, not piece.find_children("*", "CollisionShape3D", true, false).is_empty())
			for paint in _paints(body).filter(func(m: ShaderMaterial) -> bool: return m.shader == preload("res://visuals/materials/castle_leaves.gdshader")):
				equal("%d. şatoda yaprağın rengi" % day, paint.get_shader_parameter(&"grass"), theme.canopy if theme.canopy.a > 0.0 else theme.grass)
		var wanted := theme.trees.duplicate()
		wanted.sort()
		var found: Array = worn.keys()
		found.sort()
		equal("%d. şatoda dikilenler" % day, found, Array(wanted))
		castle.free()

func _pieces(castle: Level, model: StringName) -> Array[Node]:
	return castle.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return PieceLooks.name_of(node) == model)

func _look(piece: Node) -> StringName:
	return StringName((piece.get_child(0) as MeshInstance3D).mesh.resource_path.get_file().get_basename())

## Kuyu ile çit de öyledir: başka şatoda eşi yoktur, çarpışması planınkidir. Çitin tepesinin ortası boştur, oradan bir hayvan
## bakar.
func test_every_castle_has_its_own_well_and_hedges() -> void:
	var home: Dictionary[StringName, int] = {}
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle := _castle(day)
		PieceLooks.plant(castle, theme)
		CastlePaint.apply(castle, theme)
		var hedges := _pieces(castle, PieceLooks.HEDGE)
		var wells := _pieces(castle, PieceLooks.WELL)
		check("%d. şatoda kuyu yok" % day, not wells.is_empty())
		for piece in hedges + wells:
			var look := _look(piece)
			equal("%s başka şatoda da var" % look, home.get_or_add(look, day), day)
			check("%d. şato kendi %s parçasını giymiyor" % [day, look], look == theme.well or look in theme.hedges)
			check("%s çarpışmasını kaybetti" % look, not piece.find_children("*", "CollisionShape3D", true, false).is_empty())
		for hedge in hedges:
			var body := hedge.get_child(0) as MeshInstance3D
			check("%s tepesinde hayvana yer bırakmıyor" % _look(hedge), not Array(body.mesh.get_faces()).any(func(v: Vector3) -> bool: return absf(v.x) < 0.2 and v.y > 1.2))
			var leaves := _paints(body).filter(func(m: ShaderMaterial) -> bool: return m.shader == preload("res://visuals/materials/castle_leaves.gdshader"))
			check("%s yaprağı şatonun çimiyle aynı renkte değil" % _look(hedge), not leaves.is_empty() and leaves.all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter(&"grass") == theme.grass))
		castle.free()

## Oyuncak şatonun çitleri budanmış bir trendir: başında lokomotif, arkasında birbirine ters duran vagonlar.
func test_the_hedge_train_has_one_engine() -> void:
	var castle := _castle(8)
	PieceLooks.plant(castle, CastleThemes.for_day(8))
	var train := _pieces(castle, PieceLooks.HEDGE)
	train.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.to_local(b.global_position).x < 0.0)
	equal("tren", train.map(_look), [&"hedge_abacus", &"hedge_abacus_b", &"hedge_abacus_b"])
	var turns := train.map(func(piece: Node) -> float: return (piece.get_child(0) as MeshInstance3D).rotation.y)
	check("iki vagon aynı duruyor: %s" % [turns], absf(angle_difference(turns[1], turns[2])) > 3.0)
	castle.free()

## Yapı parçalarının boyası renk hücreleridir; `castle_stone.gdshaderinc` bir yüzün rengini köşesinin hücresinden okur.
func test_no_face_reads_two_colours() -> void:
	var seen := 0
	for file in DirAccess.get_files_at(CastlePaint.FOLDER):
		if file.get_extension() != "glb":
			continue
		var model := (load(CastlePaint.FOLDER + file) as PackedScene).instantiate()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for s in part.mesh.get_surface_count():
				var own := part.mesh.surface_get_material(s) as BaseMaterial3D
				if own == null or own.albedo_texture == null or own.resource_name in CastlePaint.KEEP:
					continue
				var arrays := part.mesh.surface_get_arrays(s)
				var at: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				var swatches := CastlePaint.swatches(own.albedo_texture)
				var torn := 0
				for i in range(0, order.size(), 3):
					var swatch := (at[order[i]] * swatches).floor()
					for k in 3:
						var inside := at[order[i + k]] * swatches - swatch
						torn += int(inside != inside.clampf(0.01, 0.99))
				check("%s %d: %d köşe yüzünün renk hücresinden taşıyor" % [file, s, torn], torn == 0)
				seen += 1
		model.free()
	check("yalnızca %d yüzey bakıldı" % seen, seen > 60)

func test_grey_castle_wears_its_dressing() -> void:
	var castle := _castle(1)
	atmosphere.dress(castle, 1)
	check("ay huzmesi yok", (_dressed("MoonShafts") as MoonShafts).multimesh.instance_count > 0)
	equal("buz şatosu dışında buz sarkıyor", _kinds("WallHangings"), 1)
	equal("tavan köşelerinde ağ ve örümcek yok", _kinds("Cobwebs"), 2)
	check("bütün flamalar birlikte çiziliyor", _dressed("WallHangings").get_child_count() > 5)
	check("tavan ayı görüyor", atmosphere.air.moon.light_cull_mask & CastlePaint.CEILING_LAYER == 0)
	var ceilings := castle.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.mesh.resource_path.begins_with(CastlePaint.FOLDER + "ceiling"))
	check("tavan yok", not ceilings.is_empty())
	check("tavan kendi katmanında değil", ceilings.all(func(m: MeshInstance3D) -> bool: return m.layers == CastlePaint.CEILING_LAYER))
	check("tavan ayın gölgesine ayrıca çiziliyor", atmosphere.air.moon.shadow_caster_mask & CastlePaint.CEILING_LAYER == 0)
	check("tavanın örtüsü aya görünmüyor", atmosphere.air.moon.shadow_caster_mask & CastlePaint.OUTER_LAYER != 0)
	check("tavan alevlerin gölgesinden de çıkmış", atmosphere.lights.lamps()[0].shadow_caster_mask & CastlePaint.CEILING_LAYER != 0)
	var roofs := atmosphere.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: MultiMeshInstance3D) -> bool:
		return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and m.multimesh.instance_count == ceilings.size())
	equal("her tavanın üstünde ayı kesen bir örtü yok", roofs.size(), 1)
	var torches := castle.markers(LevelMarker.Kind.LIGHT).filter(func(m: LevelMarker) -> bool: return m.tag == &"torch" and m.model != null)
	check("meşale yok", not torches.is_empty())
	for torch: LevelMarker in torches:
		for mesh: MeshInstance3D in torch.model.find_children("*", "MeshInstance3D", true, false):
			equal("meşalenin kolu gölge düşürüyor", mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	castle.free()
	check("şato kalkınca süsleri kaldı", atmosphere.lights == null)

## Yalnızca ağaçla çalı rüzgârlı malzemeyi giyer; duvarla zemin yerinde durur.
func test_only_leaves_sway() -> void:
	var castle := _castle(1)
	CastlePaint.apply(castle, CastleThemes.for_day(1))
	var swaying: Dictionary[String, bool] = {}
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		var paint := mesh.get_surface_override_material(0) as ShaderMaterial if mesh.get_surface_override_material_count() else null
		if paint and paint.shader == preload("res://visuals/materials/castle_leaves.gdshader"):
			swaying[mesh.mesh.resource_path.get_file().get_slice(".", 0)] = true
			equal("yaprak şatonun çimiyle aynı renkte değil", paint.get_shader_parameter(&"grass"), CastleThemes.for_day(1).grass)
	var models := swaying.keys()
	models.sort()
	equal("rüzgârda salınanlar", models, ["hedge", "tree"])
	castle.free()

## Köşesi TIME ile kıpırdayıp gölge düşüren tek bir parça, yakınındaki alevlerin gölgesini her karede baştan çizdirir:
## avludaki çizim sayısı 290'dan 400'e çıkıyordu. Rüzgârın saatini `LivingPieces` ilerletir.
func test_moving_shapes_do_not_redraw_shadows() -> void:
	for day: int in [1, 7]:
		var castle := _castle(day)
		atmosphere.dress(castle, day)
		var paints: Dictionary[ShaderMaterial, bool] = {}
		for root: Node in [castle, atmosphere]:
			for part: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
				if part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or part.layers & atmosphere.lights.lamps()[0].shadow_caster_mask == 0:
					continue
				for paint in _paints(part):
					paints[paint] = true
		check("%d. şatoda gölge düşüren boya yok" % day, paints.size() > 2)
		for paint in paints:
			var code := paint.shader.code
			if "stone.gdshaderinc" in code:
				code += FileAccess.get_file_as_string("res://visuals/materials/castle_stone.gdshaderinc")
			var moving := "TIME" in code.get_slice("void vertex()", 1).get_slice("\n}", 0)
			check("%d. şatoda kıpırdarken gölge düşürüyor: %s" % [day, paint.shader.resource_path.get_file()], not moving or "shadows_disabled" in code)
		for pieces: LivingPieces in atmosphere.find_children("*", "LivingPieces", true, false):
			pieces._process(0.5)
		var leaves := paints.keys().filter(func(m: ShaderMaterial) -> bool: return m.shader == preload("res://visuals/materials/castle_leaves.gdshader"))
		var hedges := castle.find_children("*", "Node3D", true, false).any(func(piece: Node) -> bool: return PieceLooks.name_of(piece) == &"structure/hedge")
		equal("%d. şatoda yaprak boyası" % day, leaves.size(), 2 if hedges and CastleThemes.for_day(day).canopy.a > 0.0 else 1)
		check("%d. şatoda rüzgârın saati durmuş" % day, leaves.all(func(m: ShaderMaterial) -> bool: return m.get_shader_parameter(&"wind_time") > 0.4))
		castle.free()

func _paints(part: GeometryInstance3D) -> Array[ShaderMaterial]:
	var all: Array[Material] = [part.material_override, part.material_overlay]
	var mesh: Mesh = null
	if part is MeshInstance3D:
		mesh = (part as MeshInstance3D).mesh
		for i in (part as MeshInstance3D).get_surface_override_material_count():
			all.append((part as MeshInstance3D).get_active_material(i))
	elif part is MultiMeshInstance3D and (part as MultiMeshInstance3D).multimesh:
		mesh = (part as MultiMeshInstance3D).multimesh.mesh
		for i in mesh.get_surface_count() if mesh else 0:
			all.append(mesh.surface_get_material(i))
	var out: Array[ShaderMaterial] = []
	out.assign(all.filter(func(m: Material) -> bool: return m is ShaderMaterial))
	return out

func test_snow_castle_has_icicles() -> void:
	var castle := _castle(7)
	atmosphere.dress(castle, 7)
	equal("buz sarkmıyor", _kinds("WallHangings"), 2)
	equal("buz şatosunda örümcek var", _dressed("Cobwebs").get_child_count(), 0)
	castle.free()

## Değen dişliler ters yöne döner; birinin dişi ötekinin boşluğuna girer.
func test_touching_gears_mesh() -> void:
	var gears: Array[LivingPieces.Gear] = []
	var spots: Array[Array] = [[&"gear_large", Vector3.ZERO], [&"gear_medium", Vector3(1.0, 1.412, 0)], [&"gear_small", Vector3(-1.471, 0, 0)], [&"gear_small", Vector3(0, 9, 0)]]
	for spot in spots:
		gears.append(LivingPieces.Gear.new(_model("decor/%s" % spot[0], spot[1], self), spot[0]))
	LivingPieces.mesh(gears)
	equal("dönüş yönleri", gears.map(func(g: LivingPieces.Gear) -> float: return g.way), [1.0, -1.0, -1.0, 1.0])
	for i: int in [1, 2]:
		var phases := gears[0].phase_toward(gears[i].node.global_position) + gears[i].phase_toward(gears[0].node.global_position)
		near("%d. dişli çakışıyor" % i, fposmod(phases, 1.0), 0.5, 0.01)

func test_pieces_come_alive() -> void:
	var castle := Node3D.new()
	add_child(castle)
	var gear := _model("decor/gear_large", Vector3.ZERO, castle)
	var clock := _model("decor/clock_face_large", Vector3(4, 2, 0), castle)
	var stand := _model("decor/candelabra_floor", Vector3(8, 0, 0), castle)
	_model("decor/cauldron", Vector3(12, 0, 0), castle)
	atmosphere.dress_with(castle, 3, [], [])
	var pieces := LivingPieces.new()
	add_child(pieces)
	pieces.setup(castle, atmosphere.lights)
	equal("şamdan yanmıyor", atmosphere.lights.lamps().size(), 1)
	var candles := stand.find_child(PieceLooks.FLAMES, true, false) as MeshInstance3D
	atmosphere.lights.power = 0.0
	equal("kesintide şamdanın mumları yanıyor", candles.layers, 0)
	atmosphere.lights.power = 1.0
	check("şamdanın mumları geri gelmedi", candles.layers != 0)
	check("kazan tütmüyor", pieces.find_children("*", "GPUParticles3D", true, false).size() >= 2)
	var before := gear.rotation.z
	await frames(5)
	check("dişli dönmüyor", not is_equal_approx(gear.rotation.z, before))
	EventBus.heist_time_changed.emit(300)
	await frames(180)
	near("yelkovan soygunun kalanını göstermiyor", (clock.find_child("minute_hand", true, false) as Node3D).rotation.z, TAU * 5.0 / 60.0, 0.01)
	equal("süre bitince yelkovan", LivingPieces.minute_angle(0.0), 0.0)

## Kamyonet modelinin üstüne kurulan, kapıları açılmış gövde.
func _van() -> VanBody:
	var van := VanBody.new()
	add_child(van)
	van.set_process(false)
	van.setup(_model("vehicles/getaway_van", Vector3(4, 0, 7), self))
	return van

func _live(node: Node, seconds: float) -> void:
	for i in int(seconds * 30.0):
		node.call(&"_process", 1.0 / 30.0)

## Kamyonete konmuş eşya, kutusuyla değil üçgenleriyle.
class Solid:
	var parts: Array[Array] = []      # [üçgenler, dünyaya, dünyadan]
	var box := AABB()

	func _init(model: Node3D) -> void:
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var shape := part.mesh.generate_triangle_mesh()
			for corner in part.global_transform * shape.get_faces():
				box = box.expand(corner) if box.size or parts else AABB(corner, Vector3.ONE * 0.0001)
			parts.append([shape, part.global_transform, part.global_transform.affine_inverse()])

	## O noktadaki altı ve üstü (m); orada yoksa boş dizi.
	func span(x: float, z: float) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		for part in parts:
			var shape: TriangleMesh = part[0]
			var back: Transform3D = part[2]
			for y: float in [-1.0, 9.0]:
				var hit := shape.intersect_ray(back * Vector3(x, y, z), back.basis * Vector3(0.0, -signf(y), 0.0))
				if hit:
					out.append(((part[1] as Transform3D) * (hit.position as Vector3)).y)
		out.sort()
		return PackedFloat32Array([out[0], out[-1]]) if out else out

## Eşyanın başkalarının içinde kalan payı ve dört yarısından en havada olanının altındaki boşluk (m).
func _fit(solids: Array[Solid], i: int) -> Vector2:
	const LOOK := 0.05
	const NESTED := 0.04
	var box := solids[i].box
	var near := solids.filter(func(other: Solid) -> bool: return other != solids[i] and other.box.grow(0.01).intersects(AABB(Vector3(box.position.x, -1.0, box.position.z), Vector3(box.size.x, box.end.y + 1.0, box.size.z))))
	var ground := VanHaul.ROOF.position.y if box.end.y > VanHaul.ROOF.position.y + 0.05 else VanHaul.HOLD.position.y
	var looked := 0
	var nested := 0
	var gaps: Array[float] = [INF, INF, INF, INF]
	for ix in ceili(box.size.x / LOOK):
		for iz in ceili(box.size.z / LOOK):
			var x := box.position.x + (ix + 0.5) * LOOK
			var z := box.position.z + (iz + 0.5) * LOOK
			var own := solids[i].span(x, z)
			if own.is_empty():
				continue
			looked += 1
			var under := ground
			var inside := false
			for other: Solid in near:
				if x < other.box.position.x or x > other.box.end.x or z < other.box.position.z or z > other.box.end.z:
					continue
				var its := other.span(x, z)
				if its:
					inside = inside or minf(own[1], its[1]) - maxf(own[0], its[0]) > NESTED
					if its[0] < own[0]:
						under = maxf(under, its[1])
			nested += int(inside)
			for half: int in [0 if x < box.get_center().x else 1, 2 if z < box.get_center().z else 3]:
				gaps[half] = minf(gaps[half], own[0] - under)
	return Vector2(float(nested) / maxi(looked, 1), gaps.max() if gaps.max() < INF else 0.0)

## Bütün şatoların ganimeti: hepsi kasaya, duvarlarına, yanına veya tavanına sığar, iç içe geçmez, havada durmaz.
func test_the_van_holds_everything_a_castle_has() -> void:
	const MOST_NESTED := 0.20
	const MOST_GAP := 0.75
	var worst := Vector2.ZERO
	for day in range(1, Castles.count() + 1):
		var haul := VanHaul.new()
		add_child(haul)
		haul.set_process(false)
		var tags: Array[StringName] = []
		for p in _layout(day).points:
			if p.kind == LevelMarker.Kind.LOOT:
				tags.append(p.tag)
		var models: Array[Node3D] = []
		for tag in tags:
			models.append(ItemCatalog.make_model(tag, false))
			haul.put(models[-1], Vector3(0.5, 1.0, -4.0))
		_live(haul, tags.size() * VanHaul.EVERY + 2.0)
		equal("%d. şatoda yüklenen" % day, haul.count(), tags.size())
		var solids: Array[Solid] = []
		for model in models:
			solids.append(Solid.new(model))
		for i in models.size():
			var where := "%d. şatoda %s" % [day, tags[i]]
			var box := solids[i].box
			var middle := box.get_center()
			var inside := VanHaul.HOLD.grow(0.12).encloses(box)
			var outside := middle.x < -1.0 and middle.y > 1.0
			check("%s kamyonetten taşıyor: %s" % [where, box], inside or outside or box.position.y > VanHaul.ROOF.position.y - 0.05 and absf(middle.x) < 1.0)
			var fit := _fit(solids, i)
			var hung := outside or inside and minf(box.size.x, box.size.z) < 0.20 and box.size.y > 0.35 and box.position.y > 1.0
			check("%s başkasının içinde: yüzde %.0f" % [where, fit.x * 100.0], fit.x < MOST_NESTED)
			check("%s havada: %.2f m" % [where, fit.y], hung or fit.y < MOST_GAP)
			worst = worst.max(Vector2(fit.x, 0.0 if hung else fit.y))
		haul.free()
	print("en iç içe %.2f, en havada %.2f" % [worst.x, worst.y])

## Eşyalar her gece başka sırayla gelir. Kasa ve tavan dolunca da hiçbiri kaybolmaz: 10. şatoda altın sandık açıkta kalıyordu.
func test_the_van_takes_loot_in_any_order() -> void:
	const ORDERS := 30
	var random := _random(5)
	for day in range(1, Castles.count() + 1):
		var sizes: Array[Vector3] = []
		for p in _layout(day).points:
			if p.kind == LevelMarker.Kind.LOOT:
				var model := ItemCatalog.make_model(p.tag, false)
				sizes.append(ItemCatalog.bounds(model).size)
				model.free()
		var lost := 0
		var highest := 0.0
		for order in ORDERS if day == Castles.count() else 3:
			var haul := VanHaul.new()
			add_child(haul)
			for i in range(sizes.size() - 1, 0, -1):
				var other := random.randi_range(0, i)
				var size := sizes[i]
				sizes[i] = sizes[other]
				sizes[other] = size
			for size in sizes:
				if not (haul.call(&"_place", size) as Transform3D).is_finite():
					lost += 1
			for x: float in [-0.7, 0.0, 0.7]:
				for z: float in [-2.2, -1.0, 0.2]:
					highest = maxf(highest, haul.roof_load(Vector2(x, z)))
			haul.free()
		equal("%d. şatoda kamyonete sığmayan" % day, lost, 0)
		check("%d. şatoda tavandaki yük çok yüksek: %.1f m" % [day, highest], highest < 6.0)

func test_the_van_opens_up_and_sinks_under_its_load() -> void:
	var van := _van()
	_live(van, VanBody.OPENS_AFTER * 0.5)
	check("kapılar gün başlamadan açık", not van.is_open())
	_live(van, 4.0)
	check("kapılar açılmadı", van.is_open())
	var rest := van.rig.basis.y.length()
	near("yüksüz kamyonet çökük", rest, 1.0, 0.001)
	van.haul.put(ItemCatalog.make_model(&"globe", false), van.to_global(Vector3(0, 1, -4)))
	_live(van.haul, VanHaul.FLIGHT + 0.1)
	_live(van, 0.1)
	check("eşya konunca yaylanmıyor", van.rig.basis.y.length() < rest - 0.01)
	_live(van, 3.0)
	check("yaylanması bitmiyor", absf(van.rig.basis.y.length() - rest) < 0.005)

## Motoru titrerken gölge düşüren hiçbir şeyi oynatmaz; yoksa yakındaki meşaleler gölgelerini her karede baştan çizer.
func test_the_running_van_keeps_shadows_still() -> void:
	var van := _van()
	_live(van, VanBody.OPENS_AFTER + 1.0)
	for id: StringName in [&"globe", &"armor", &"painting"]:
		van.haul.put(ItemCatalog.make_model(id, false), van.to_global(Vector3(0, 1, -4)))
	_live(van.haul, 3.0)
	EventBus.loot_total_changed.emit(300, 200)
	_live(van, 10.0)
	check("motoru titretmiyor", _moves(van, van.rig))
	var casting := 0
	for part: GeometryInstance3D in van.find_children("*", "GeometryInstance3D", true, false):
		if part.cast_shadow and part.is_visible_in_tree():
			casting += 1
			check("%s meşalelerin gölgesini her karede çizdiriyor" % part.name, not _moves(van, part))
	check("kamyonetin gölgesi yok", casting >= 3)
	near("kapının gölgesi kapıda değil", (van.get(&"_door_shades")[0] as Node3D).position.distance_to((van.get(&"_doors")[0] as Node3D).position), 0.0, 0.001)

func _moves(van: VanBody, part: Node3D) -> bool:
	for i in 4:
		var before := part.global_transform
		_live(van, 0.05)
		if part.global_transform != before:
			return true
	return false

## Eşya taşıyanın elinden çıkar; sonradan katılanın şatosu kurulmadan gelen haber de unutulmaz.
## Farları gözleridir: dururken yarı kapalı, yük binince ve motoru çalışınca açık. Şoförü de onunla uyuklar.
func test_the_van_wakes_with_its_engine() -> void:
	var van := _van()
	van.set(&"_next_blink", 99.0)
	_live(van, 1.0)
	var drowsy := van.eyes()
	check("dururken uyuklamıyor: %.2f" % drowsy, drowsy > 0.3 and drowsy < 0.7)
	equal("dururken şoför", van.driver.mood, VanDriver.Mood.DOZING)
	van.haul.landed.emit(Vector3(0.0, 0.6, -1.0), 1.0)
	_live(van, 0.4)
	check("yük binince bakmıyor", van.eyes() > 0.95)
	_live(van, 2.0)
	near("yeniden uyuklamıyor", van.eyes(), drowsy, 0.02)
	EventBus.loot_total_changed.emit(300, 200)
	_live(van, 0.5)
	check("motoru çalışınca gözü açılmıyor", van.eyes() > 0.95)
	equal("yolda şoför", van.driver.mood, VanDriver.Mood.DRIVING)
	van.set(&"_next_blink", 0.0)
	_live(van, 0.1)
	check("göz kırpmıyor", van.eyes() < 0.3)

## Şoför kaz her halinde kabinin içindedir, kanatları direksiyondadır.
func test_a_goose_sits_at_the_wheel() -> void:
	const CAB := AABB(Vector3(-0.88, 0.62, 0.45), Vector3(1.76, 1.56, 1.10))
	const WHEEL := Vector3(0.42, 1.215, 1.09)
	var van := _van()
	for mood: VanDriver.Mood in VanDriver.Mood.values():
		van.driver.mood = mood
		_live(van.driver, 3.0)
		var bones: Skeleton3D = van.driver.find_children("*", "Skeleton3D", true, false)[0]
		var at := func(bone: String) -> Vector3: return van.to_local((bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone))).origin)
		for bone: String in ["Head", "Beak", "Chest", "Hips"]:
			check("%d. halde %s kabinden taşıyor: %s" % [mood, bone, at.call(bone)], CAB.has_point(at.call(bone)))
		for wing: String in ["LeftWingTip", "RightWingTip"]:
			var away: float = (at.call(wing) as Vector3).distance_to(WHEEL)
			check("%d. halde %s direksiyondan uzak: %.2f m" % [mood, wing, away], away < 0.36)
	near("maskesi ve kasketi başında değil", van.driver.find_child("driver_cap", true, false).get_parent().get_parent().global_position.distance_to(van.to_global(WHEEL)), 0.6, 0.35)

func test_stolen_things_fly_into_the_van() -> void:
	var haul := _van().haul
	haul.set_process(false)
	EventBus.item_secured.emit(41, 200)
	equal("şatoda olmayan eşya", haul.count(), 0)
	for i: int in [41, 42]:
		var shelf := LevelMarker.new()
		shelf.tag = &"crown"
		shelf.value = 200
		add_child(shelf)
		var item := GameItem.new()
		item.name = "Item%d" % i
		item.setup(i, shelf)
		add_child(item)
		item.global_position = Vector3(-60, 0, 0)
	_live(haul, VanHaul.RETRY + 0.1)
	equal("şatosu sonradan kurulan eşya", haul.count(), 1)
	var thief := Thief.new()
	thief.add_to_group(&"players")
	add_child(thief)
	thief.global_position = haul.to_global(Vector3(0.6, 0, -4.4))
	EventBus.item_picked_up.emit(42, thief.peer_id)
	EventBus.item_secured.emit(42, 200)
	equal("cepten yüklenen", haul.count(), 2)
	var model: Node3D = haul.get_child(-1)
	_live(haul, VanHaul.EVERY + 0.04)
	check("eşya taşıyanın elinden çıkmıyor: %s" % model.global_position, model.visible and model.global_position.distance_to(thief.global_position) < 1.3)
	_live(haul, 2.0)
	check("eşya kasaya varmadı: %s" % model.position, VanHaul.HOLD.has_point(model.position + Vector3.UP * 0.05))
	check("tacın parası fışkırmadı", haul.get_children().any(func(n: Node) -> bool: return n is GPUParticles3D and n.amount == 200 / VanHaul.COIN_VALUE))

func test_van_starts_when_the_quota_is_met() -> void:
	var van := VanLights.new()
	add_child(van)
	var lit := func() -> int: return van.find_children("*", "SpotLight3D", true, false).filter(func(l: SpotLight3D) -> bool: return l.is_visible_in_tree()).size()
	EventBus.loot_total_changed.emit(100, 200)
	equal("hedef dolmadan far yandı", lit.call(), 0)
	EventBus.loot_total_changed.emit(200, 200)
	equal("hedef dolunca far yanmadı", lit.call(), 2)
	var fired := func() -> int: return van.get_children().filter(func(n: Node) -> bool: return n is GPUParticles3D).size()
	equal("hedef dolunca konfeti", fired.call(), 2)
	EventBus.loot_total_changed.emit(260, 200)
	equal("konfeti bir kez patlar", fired.call(), 2)
	EventBus.loot_total_changed.emit(0, 300)
	equal("yeni günde far açık kaldı", lit.call(), 0)
