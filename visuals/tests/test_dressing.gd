extends TestCase
## Şatonun süslerini denetler: flamalar boş duvarda, ay huzmeleri doğru pencerede, kımıldayan parçalar birbiriyle uyumlu.

const VISUALS := preload("res://visuals/visuals.tscn")
const MOON := CastleAir.MOON_ANGLES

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

func _model(path: String, at: Vector3, parent: Node) -> Node3D:
	var model: Node3D = (load("res://assets/%s.glb" % path) as PackedScene).instantiate()
	parent.add_child(model)
	model.position = at
	return model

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
		check("%d. şatoda flama yok" % day, not banners.is_empty())
		for spot in banners:
			var cloth := spot * size
			check("%d. şatoda flama eşyayla iç içe: %s" % [day, spot.origin], not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return cloth.intersects(p.box())))
			var front := spot * Vector3(0, 1, 1)
			var room := layout.room_at(front)
			check("%d. şatoda flama duvarın içine bakıyor: %s" % [day, front], room != &"" or layout.occupant(0, floori(front.x / LevelLayout.CELL), floori(front.z / LevelLayout.CELL)) != null)
		for shaft in MoonShafts.beams(layout, _moon_way()):
			var start := shaft * Vector3(0, 0, -0.5) + _moon_way() * 0.1
			var room := layout.room_by_id(layout.room_at(start))
			check("%d. şatoda huzme odada başlamıyor" % day, room != null and not room.open_sky)
			check("%d. şatoda huzme aşağı inmiyor" % day, shaft.basis.z.normalized().is_equal_approx(_moon_way()))
			check("%d. şatoda huzme zeminin altına iniyor" % day, (shaft * Vector3(0, 0, 0.5)).y > room.floor_y() - 0.3)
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
		var long := HangingMesh.build(CastleThemes.for_day(day).hanging).get_aabb().size.z
		var spots := CeilingHangings.places(layout, _random(CeilingHangings.SEED), long)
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

func test_furniture_takes_the_castles_fabric() -> void:
	var seen: Array[String] = []
	for day: int in [1, 4]:
		var castle := _castle(day)
		CastlePaint.upholster(castle, CastleThemes.for_day(day))
		for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
			var model := mesh.mesh.resource_path.get_file()
			if model.begins_with("rug_") or CastlePaint.SOFT.any(model.begins_with):
				check("%s kendi renginde kaldı" % model, mesh.material_override is ShaderMaterial)
				seen.append(model)
			elif model.begins_with("hide_"):
				check("saklanma yerinin rengi değişti: %s" % model, mesh.material_override == null)
		castle.free()
	for model: String in CastlePaint.SOFT + ["rug_oval", "rug_rectangle"]:
		check("%s hiç yok" % model, seen.any(func(one: String) -> bool: return one.begins_with(model)))

func test_grey_castle_wears_its_dressing() -> void:
	var castle := _castle(1)
	atmosphere.dress(castle, 1)
	check("ay huzmesi yok", (_dressed("MoonShafts") as MoonShafts).multimesh.instance_count > 0)
	equal("buz şatosu dışında buz sarkıyor", _dressed("WallHangings").get_child_count(), 1)
	equal("tavan köşelerinde ağ ve örümcek yok", _dressed("Cobwebs").get_child_count(), 2)
	check("tavan ayı görüyor", atmosphere.air.moon.light_cull_mask & CastlePaint.CEILING_LAYER == 0)
	var ceilings := castle.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.mesh.resource_path.begins_with(CastlePaint.FOLDER + "ceiling"))
	check("tavan yok", not ceilings.is_empty())
	check("tavan kendi katmanında değil", ceilings.all(func(m: MeshInstance3D) -> bool: return m.layers == CastlePaint.CEILING_LAYER))
	var torches := castle.markers(LevelMarker.Kind.LIGHT).filter(func(m: LevelMarker) -> bool: return m.tag == &"torch" and m.model != null)
	check("meşale yok", not torches.is_empty())
	for torch: LevelMarker in torches:
		for mesh: MeshInstance3D in torch.model.find_children("*", "MeshInstance3D", true, false):
			equal("meşalenin kolu gölge düşürüyor", mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	castle.free()
	check("şato kalkınca süsleri kaldı", atmosphere.lights == null)

func test_snow_castle_has_icicles() -> void:
	var castle := _castle(7)
	atmosphere.dress(castle, 7)
	equal("buz sarkmıyor", _dressed("WallHangings").get_child_count(), 2)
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
	_model("decor/candelabra_floor", Vector3(8, 0, 0), castle)
	_model("decor/cauldron", Vector3(12, 0, 0), castle)
	atmosphere.dress_with(castle, 3, [], [])
	var pieces := LivingPieces.new()
	add_child(pieces)
	pieces.setup(castle, atmosphere.lights)
	equal("şamdan yanmıyor", atmosphere.lights.lamps().size(), 1)
	check("kazan tütmüyor", pieces.find_children("*", "GPUParticles3D", true, false).size() >= 2)
	var before := gear.rotation.z
	await frames(5)
	check("dişli dönmüyor", not is_equal_approx(gear.rotation.z, before))
	EventBus.heist_time_changed.emit(300)
	await frames(180)
	near("yelkovan soygunun kalanını göstermiyor", (clock.find_child("minute_hand", true, false) as Node3D).rotation.z, TAU * 5.0 / 60.0, 0.01)
	equal("süre bitince yelkovan", LivingPieces.minute_angle(0.0), 0.0)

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
