extends TestCase
## Üssün görünümünü denetler: haritadaki maketler, değirmenin kanatları ve çatıları, çevresindeki kır, ip ışıkları.

const VISUALS := preload("res://visuals/visuals.tscn")
const SCENE := "res://levels/castles/hideout.tscn"

func _hideout() -> Level:
	var base: Level = (load(SCENE) as PackedScene).instantiate()
	base.day = Castles.HIDEOUT
	return base

func _layout() -> LevelLayout:
	var base := _hideout()
	var layout: LevelLayout = base.layout_script.new()
	base.free()
	return layout

func _dressed() -> CastleAtmosphere:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	var atmosphere: CastleAtmosphere = visuals.get_node(^"Atmosphere")
	var base := _hideout()
	add_child(base)
	EventBus.castle_ready.emit(Castles.HIDEOUT)
	return atmosphere

func _part(root: Node, type: String) -> Node:
	var found := root.find_children("*", type, true, false)
	return found[0] if found else null

## Görünen parçaların kutusu, maketin kendi yerinde.
func _box(model: CastleModel) -> AABB:
	var out := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.is_visible_in_tree():
			var box := model.global_transform.affine_inverse() * part.global_transform * part.get_aabb()
			out = out.merge(box) if out.has_volume() else box
	return out

# ---- Maketler -----------------------------------------------------------------------

func test_every_castle_has_a_model() -> void:
	for day in range(1, Castles.count() + 1):
		var model := CastleModel.of(day)
		add_child(model)
		var box := _box(model)
		var half := CastleModelMesh.BOARD / 2.0
		check("%d. maket masaya basmıyor: %.3f" % [day, box.position.y], absf(box.position.y) < 0.002)
		check("%d. maket komşusuna taşıyor: %s" % [day, box], box.position.x > -half - 0.03 and box.end.x < half + 0.03 and box.position.z > -half - 0.03 and box.end.z < half + 0.03)
		check("%d. maket çok alçak ya da çok yüksek: %.2f" % [day, box.end.y], box.end.y > 0.08 and box.end.y < 0.30)
		check("%d. maketin bekçisi yok" % day, CastleModel.GUARDS.has(Castles.for_day(day).id))
		model.free()

func test_the_cover_drapes_over_the_castle() -> void:
	for day in range(1, Castles.count() + 1):
		var shape := CastleModelMesh.new(DistantCastle.plan_of(day), CastleThemes.for_day(day))
		var cloth := shape.cover(Vector3(CastleModel.GUARD_AT.x, 0.08, CastleModel.GUARD_AT.y))
		var hill := cloth.create_trimesh_shape()
		var ground := StaticBody3D.new()
		var solid := CollisionShape3D.new()
		hill.backface_collision = true
		solid.shape = hill
		ground.add_child(solid)
		add_child(ground)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space := get_tree().root.world_3d.direct_space_state
		var tallest := shape.flag_foot() - Vector3.UP * 0.030
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(tallest + Vector3.UP * 0.5, tallest - Vector3.UP * 0.2))
		# Şato örtünün altında çizilmez; bezin yalnızca onun boyunda kabarması gerekir.
		check("%d. örtü şatonun boyunda kabarmıyor" % day, not hit.is_empty() and absf((hit.position as Vector3).y - tallest.y) < 0.025)
		ground.free()

func test_models_follow_the_map() -> void:
	var models: Array[CastleModel] = []
	for day: int in [1, 3, 4]:
		models.append(CastleModel.of(day))
		add_child(models[-1])
	models[2].show_state({ "castle": 3, "open": 3 }, true)
	check("kapalı şato örtülü değil", models[2].look == CastleModel.Look.COVERED)
	EventBus.hideout_changed.emit({ "castle": 3, "open": 3 })
	check("soyulan şatonun altını yok", models[0].robbed and models[0].look == CastleModel.Look.OPEN)
	check("seçilen şato yanmıyor", models[1].look == CastleModel.Look.CHOSEN and not models[1].robbed)
	check("kapalı şato açıldı", models[2].look == CastleModel.Look.COVERED)
	EventBus.hideout_changed.emit({ "castle": 1, "open": 4 })
	check("seçim ilk şatoya geçmedi", models[0].look == CastleModel.Look.CHOSEN and models[1].look == CastleModel.Look.OPEN)
	check("örtü göz önünde uçmuyor", models[2]._cover.visible and models[2]._castle.visible)
	await get_tree().create_timer(CastleModel.SWEEP + 0.2).timeout
	check("örtü yerinde kaldı", not models[2]._cover.visible)

func test_a_fresh_model_skips_the_show() -> void:
	var model := CastleModel.of(2)
	add_child(model)
	model.show_state({ "castle": 1, "open": 1 }, true)
	model.show_state({ "castle": 2, "open": 2 }, true)
	check("üs kurulurken örtü uçuyor", not model._cover.visible)

func test_a_barred_castle_wears_a_lock() -> void:
	var model := CastleModel.of(4)
	add_child(model)
	model.show_state({ "castle": 3, "open": 4, "needs": [&"invitation"] }, true)
	check("eşya isteyen şato açık görünüyor", model.look == CastleModel.Look.COVERED and model._lock.visible)
	model.show_state({ "castle": 4, "open": 4, "needs": [] }, true)
	check("eşyası gelen şato kilitli kaldı", model.look == CastleModel.Look.CHOSEN and not model._lock.visible)
	model.show_state({ "castle": 6, "open": 6, "needs": [&"treasure_map"] }, true)
	check("soyulmuş şato kilitlendi", model.look == CastleModel.Look.OPEN and not model._lock.visible)

# ---- Değirmen -----------------------------------------------------------------------

func test_the_hideout_is_not_a_castle() -> void:
	var atmosphere := _dressed()
	check("üssün kendi havası yok", atmosphere.theme.id == &"hideout")
	check("üssün arması yok", ResourceLoader.exists("res://visuals/materials/emblems/%s.svg" % atmosphere.theme.emblem))
	for type: String in ["MillHouse", "Countryside", "FairyLights", "YardMeadow", "MoonShafts"]:
		check("üste %s yok" % type, _part(atmosphere, type) != null)
	for type: String in ["CastleSkyline", "Treasury", "CellDoodles", "WantedPosters"]:
		check("üste şatonun %s parçası var" % type, _part(atmosphere, type) == null)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	await get_tree().process_frame
	check("üs kalkınca süsleri kaldı", _part(atmosphere, "MillHouse") == null)

func test_sails_clear_the_door() -> void:
	var layout := _layout()
	var mill := layout.room_by_id(MillHouse.MILL)
	var tip := MillHouse.HUB - MillMesh.SAIL
	check("kanat kapıdan geçenin başına değiyor: %.1f" % tip, tip > LevelLayout.PASSAGES[LevelLayout.Edge.WIDE][1].y + 0.5)
	check("mil tavanın üstünde", MillHouse.HUB < mill.floor_y() + mill.height - 1.0)
	var box := MillMesh.sails().get_aabb()
	check("kanat duvara giriyor: %.2f" % box.position.z, MillHouse.REACH + box.position.z > 0.2)

func test_sails_turn_smoothly() -> void:
	var before := MillHouse.angle(0.0)
	for i in range(1, 600):
		var now := MillHouse.angle(i * 0.05)
		var step := angle_difference(before, now)
		if step <= 0.0 or step > TAU / MillHouse.TURN * 0.05 * 2.0:
			check("kanat sıçrıyor: %.2f sn, %.4f" % [i * 0.05, step], false)
			return
		before = now
	check("kanat düzgün dönüyor", true)

func test_roofs_stay_out_of_the_mill() -> void:
	var layout := _layout()
	var mill := layout.room_by_id(MillHouse.MILL)
	var wings := MillHouse.wings(layout)
	check("yan evlerin çatısı eksik: %d" % wings.size(), wings.size() == 2)
	var theme := CastleThemes.for_day(Castles.HIDEOUT)
	var house := MillHouse.new()
	add_child(house)
	house.setup(layout, theme)
	var inside := AABB(Vector3(mill.rect.position.x, mill.floor_y(), mill.rect.position.y), Vector3(mill.rect.size.x, mill.height, mill.rect.size.y)).grow(-LevelLayout.WALL)
	for part: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		var within := 0
		for point in part.mesh.get_faces():
			within += int(inside.has_point(part.global_transform * point))
		check("%s odaya giriyor: %d köşe" % [part.name, within], within == 0)

func test_the_road_leads_to_the_chosen_castle() -> void:
	var atmosphere := _dressed()
	var land: Countryside = _part(atmosphere, "Countryside")
	var layout := _layout()
	var gate := Countryside.gate_of(layout, YardMeadow.yards(layout)[0].rect)
	var road := Countryside.road(gate)
	check("yol avludan başlamıyor", Vector2(road[0].x, road[0].z).distance_to(gate) < 0.1)
	check("yol şatonun düzlüğüne varmıyor", Vector2(road[-1].x, road[-1].z).distance_to(gate + Countryside.FAR_CASTLE) < Countryside.FAR_HILL.x)
	EventBus.hideout_changed.emit({ "castle": 6, "open": 7 })
	await get_tree().process_frame
	check("seçilen şato ufukta yok", land._castle.find_children("*", "MeshInstance3D", true, false).size() == 2)
	EventBus.hideout_changed.emit({ "castle": 2, "open": 7 })
	await get_tree().process_frame
	check("eski şato ufukta kaldı", land._castle.find_children("*", "MeshInstance3D", true, false).size() == 2)

## Uzaktaki her şato tepesinin düzlüğüne sığar, yol kapısında biter.
func test_every_far_castle_fits_its_hill() -> void:
	var land: Countryside = _part(_dressed(), "Countryside")
	for day in range(1, Castles.count() + 1):
		land.show_castle(day)
		var castle: CastleModel.Afar = land._castle.get_child(-1)
		var keep: MeshInstance3D = castle.get_child(0)
		var hangs := 0.0
		for point in keep.mesh.get_faces():
			var at := keep.global_transform * point
			if at.y < land._castle.global_position.y + 0.2:
				hangs = maxf(hangs, at.y - land._hill.global_position.y - land._climb(Vector2(at.x, at.z)))
		check("%d. şatonun köşesi havada: %.2f m" % [day, hangs], hangs < 0.25)
		var door := castle.to_global(castle.gate)
		var gap := INF
		for point in land._approach.mesh.get_faces():
			gap = minf(gap, Vector2(door.x, door.z).distance_to(Vector2(land._hill.position.x + point.x, land._hill.position.z + point.z)))
		check("%d. şatoda yol kapıya varmıyor: %.1f m" % [day, gap], gap < CastleHill.WAY)

func test_nothing_grows_in_the_yard_or_on_the_road() -> void:
	var atmosphere := _dressed()
	var land: Countryside = _part(atmosphere, "Countryside")
	var yard := YardMeadow.yards(_layout())[0].rect
	for many: MultiMeshInstance3D in land.find_children("*", "MultiMeshInstance3D", true, false):
		var wrong := 0
		for i in many.multimesh.instance_count:
			var at := many.multimesh.get_instance_transform(i).origin
			wrong += int(yard.has_point(Vector2(at.x, at.z)))
		check("avluya kırdan %d parça taşmış" % wrong, wrong == 0)

func test_lights_hang_on_something() -> void:
	var layout := _layout()
	var yard := YardMeadow.yards(layout)[0]
	var hooks := FairyLights.around_yard(layout, yard)
	for end: int in [0, -1]:
		var cell := Vector2i(floori(hooks[end].x / LevelLayout.CELL), floori((hooks[end].z - LevelLayout.WALL - 0.1) / LevelLayout.CELL))
		var room := layout.occupant(0, cell.x, cell.y)
		check("ip boşluğa asılı: %s" % hooks[end], room != null and not CastleWalls.is_outdoors(room))
	for hook in hooks.slice(1, -1):
		var flat := Vector2(hook.x, hook.z)
		check("direk avlunun ortasında: %s" % flat, yard.rect.has_point(flat) and not yard.rect.grow(-0.5).has_point(flat))

func test_lights_keep_out_of_the_trees() -> void:
	var layout := _layout()
	var hooks := FairyLights.around_yard(layout, YardMeadow.yards(layout)[0])
	var trees := layout.pieces.filter(func(piece: LevelLayout.Piece) -> bool: return piece.model == &"structure/tree")
	check("üssün bahçesinde ağaç yok", trees.size() >= 2)
	for tree: LevelLayout.Piece in trees:
		var trunk := Vector2(tree.pos.x, tree.pos.z)
		for i in range(1, hooks.size()):
			var near := Geometry2D.get_closest_point_to_segment(trunk, Vector2(hooks[i - 1].x, hooks[i - 1].z), Vector2(hooks[i].x, hooks[i].z))
			check("ip %s ağacının dallarından geçiyor: %.1f m" % [trunk, near.distance_to(trunk)], near.distance_to(trunk) > 2.2)
