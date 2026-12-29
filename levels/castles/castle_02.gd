extends LevelLayout
## 2. gün: Kaz Malikânesi. U biçimli çiftlik evi; kazlar ortadaki avluyu bekler.
## Kısa yol avludan ve gıcırdayan koridordan, sessiz yol ahırdan ve odaların içinden geçer.

func _define() -> void:
	title = "Kaz Malikânesi"
	facades = [&"structure/wall_scaffold", &"structure/wall_window_open_scaffold", &"structure/wall"]
	inner_walls = [&"structure/wall_scaffold", &"structure/wall"]
	room("K", &"kitchen", "Çiftlik Mutfağı", TILE)
	room("D", &"dining", "Yemek Odası")
	room("L", &"library", "Çalışma Odası", DARK_WOOD)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("A", &"barn", "Ahır", DIRT)
	room("B", &"loft", "Samanlık")
	room("C", &"corridor", "Gıcırdayan Koridor", DARK_WOOD)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("Q", &"coop", "Kümes", DIRT)
	room("Y", &"yard", "Kaz Avlusu", GRASS).open_sky = true
	room("F", &"front", "Ön Bahçe", GRASS).open_sky = true
	floor_plan(0, [
		"KKKDDDDLLTT",
		"KKKDDDDLLTT",
		"AACCCCCCCTT",
		"AAYYYYYYYOO",
		"AAYYYYYYYOO",
		"AAYYYYYYYGJ",
		"AAYYYYYYYQQ",
		"FFFFFFFFFFF",
		"FFFFFFFFFFF",
		"FFFFFFFFFFF",
	])
	floor_plan(1, [
		".......lltt",
		".......lltt",
		"aa.......tt",
		"aa.........",
		"aa.........",
		"BB.........",
		"BB.........",
	])
	_passages()
	_west()
	_north()
	_east()
	_outside()
	_decor()
	patrol([&"bedroom", &"yard", &"guard", &"coop", &"corridor", &"library", &"treasury", &"dining",
		&"kitchen", &"barn", &"loft"])

func _passages() -> void:
	stairs_up(&"barn", Vector2i(0, 3), Vector2i.DOWN)
	rail(&"loft", &"barn")
	rail_break(&"loft", &"barn", 1)
	door(&"kitchen", &"barn", 1)
	door(&"kitchen", &"corridor")
	door(&"kitchen", &"dining", 1)
	wide(&"dining", &"corridor", 1)
	door(&"dining", &"library", 0)
	door(&"library", &"corridor", 0)
	door(&"treasury", &"library", 1)
	door(&"treasury", &"corridor")
	crawl(&"bedroom", &"treasury", 1)
	door(&"barn", &"corridor")
	door(&"barn", &"yard", 1)
	door(&"barn", &"front", 1)
	wide(&"corridor", &"yard", 3)
	door(&"bedroom", &"yard", 0)
	door(&"yard", &"guard")
	door(&"coop", &"guard")
	cell_door(&"dungeon", &"guard")
	wide(&"yard", &"coop")
	crawl(&"coop", &"front", 1)
	fence(&"yard", &"front")
	wide(&"yard", &"front", 3)

func _west() -> void:
	# Ahır: mısır burada, samanlık merdivenle çıkılır, kırık korkuluktan aşağı atlanır.
	var crate := against(&"furniture/box_large", &"barn", Wall.S, 2.0)
	tool(&"corn", crate)
	against(&"furniture/crates_stacked", &"barn", Wall.E, 14.0)
	against(&"furniture/barrel_small_stack", &"barn", Wall.E, 16.6)
	hide(&"chest", &"barn", Wall.W, 15.0)
	hide(&"wardrobe", &"barn", Wall.W, 2.2)
	shelf_loot(&"helmet_knight", &"barn", Wall.E, 6.0, 2.40)
	torch(&"barn", Wall.E, 4.2)
	torch(&"barn", Wall.W, 17.2)
	hide(&"chest", &"loft", Wall.S, 2.0)
	shelf_loot(&"statue_golden_cat", &"loft", Wall.E, 4.0, 2.20)
	shelf_loot(&"goblet_gold", &"loft", Wall.W, 3.6, 2.40)
	against(&"furniture/barrel_small", &"loft", Wall.S, 6.6)
	torch(&"loft", Wall.S, 4.6)

func _north() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.2)
	on(counter, &"props/cooking_pot", -0.4)
	loot(&"tray_silver", counter, 0.4)
	tool(&"corn", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 6.2))
	shelf_loot(&"jewel_egg", &"kitchen", Wall.N, 9.8, 2.65)
	var table := place(&"furniture/table_rustic_medium", &"kitchen", 5.0, 4.2)
	on(table, &"props/plate_food_a", -0.3)
	on(table, &"props/cheese", 0.4)
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 4.6, 2.20)
	hide(&"wardrobe", &"kitchen", Wall.W, 2.0)
	torch(&"kitchen", Wall.S, 3.6)

	fireplace(&"dining", Wall.N, 8.0)
	var long := place(&"furniture/table_long_tablecloth", &"dining", 8.0, 4.0, 90)
	loot(&"candelabra_silver", long, -0.4, 1.0)
	on(long, &"props/plate_food_b", 0.2, -0.6)
	for x: float in [7.0, 8.2, 9.4]:
		place(&"furniture/chair_rustic", &"dining", x, 2.75, 90)
	wall_loot(&"sword_shield_gold", &"dining", Wall.N, 12.4, 2.30)
	shelf_loot(&"mantel_clock", &"dining", Wall.N, 4.6, 2.20)
	wall_loot(&"painting_landscape", &"dining", Wall.S, 13.4, 2.25)
	loot(&"vase_porcelain", against(&"furniture/cabinet_medium", &"dining", Wall.S, 10.6))
	hide(&"curtain", &"dining", Wall.N, 2.2)
	torch(&"dining", Wall.S, 2.6)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 3.6)
	loot(&"globe", tall)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 5.6)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 4.4, 4.4))
	hide(&"wardrobe", &"library", Wall.W, 4.7)
	wall_loot(&"painting_portrait", &"library", Wall.S, 5.6, 2.40)
	torch(&"library", Wall.S, 4.0)
	shelf_loot(&"necklace", &"library", Wall.E, 2.0, 2.65)
	treasure(&"invitation", &"library", Wall.E, 4.0)

	hide(&"curtain", &"corridor", Wall.N, 17.0)
	shelf_loot(&"goblet_gold", &"corridor", Wall.S, 6.6, 2.20)
	wall_loot(&"painting_cat", &"corridor", Wall.S, 22.0, 2.25)
	for x: float in [3.6, 15.4, 25.8]:
		torch(&"corridor", Wall.N if x < 20.0 else Wall.S, x)
	hazard_area(&"creaky_floor", &"corridor", Rect2(4.0, 0.5, 6.4, 3.0))
	hazard_area(&"creaky_floor", &"corridor", Rect2(17.4, 0.5, 7.2, 3.0))
	hazard_area(&"creaky_floor", &"loft", Rect2(3.4, 0.6, 3.4, 5.4))

func _east() -> void:
	shelf_loot(&"crown", &"treasury", Wall.E, 6.0, 2.85)
	shelf_loot(&"gem_emerald", &"treasury", Wall.E, 8.6, 2.40)
	shelf_loot(&"scepter", &"treasury", Wall.N, 3.0, 2.65)
	loot(&"coin_stack_small", against(&"furniture/pedestal", &"treasury", Wall.W, 2.4))
	hide(&"chest", &"treasury", Wall.S, 3.0)
	torch(&"treasury", Wall.E, 4.2)
	shelf_loot(&"candelabra_silver", &"treasury", Wall.E, 2.0, 2.85)
	shelf_loot(&"ring_box", &"treasury", Wall.E, 10.4, 2.65)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 6.2, 2.85)

	owner_bed(against(&"furniture/bed_double_a", &"bedroom", Wall.E, 4.4))
	against(&"furniture/cabinet_small", &"bedroom", Wall.E, 2.4)
	shelf_loot(&"sword_jeweled", &"bedroom", Wall.S, 3.0, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.W, 6.0)
	place(&"furniture/rug_oval_a", &"bedroom", 3.6, 4.4)
	torch(&"bedroom", Wall.N, 3.0)

	hide(&"curtain", &"guard", Wall.N, 2.0)
	torch(&"guard", Wall.S, 3.2)
	jail(&"dungeon", 2.4, 2.8, -90)
	against(&"furniture/stool_rustic", &"dungeon", Wall.N, 3.0)

	# Altın yumurta kümesin dibindeki sandığın üstünde.
	loot(&"jewel_egg", against(&"furniture/box_small", &"coop", Wall.E, 2.8))
	hide(&"chest", &"coop", Wall.N, 5.2)
	torch(&"coop", Wall.S, 3.8)

func _outside() -> void:
	var geese := hazard(&"geese", &"yard", 14.0, 8.0)
	geese.zone = area(&"yard", 0.5, 0.5, 27.0, 15.0)
	geese.path = PackedVector3Array([spot(&"yard", 8, 5), spot(&"yard", 20, 5), spot(&"yard", 21, 11), spot(&"yard", 7, 11)])
	geese.settings = { "coop": area(&"coop", 0.5, 0.5, 7.0, 3.0) }
	switch(geese, &"yard", Wall.E, 11.7)
	place(&"structure/well", &"yard", 14.0, 8.0)
	place(&"structure/tree", &"yard", 4.4, 12.4)
	for x: float in [19.0, 21.0]:
		place(&"structure/hedge", &"yard", x, 8.0)
	place(&"structure/hedge", &"yard", 8.0, 8.0, 90)
	hide(&"chest", &"yard", Wall.N, 4.0)
	shelf_loot(&"helmet_knight", &"yard", Wall.N, 22.0, 2.40)
	torch(&"yard", Wall.N, 9.4)
	torch(&"yard", Wall.N, 18.4)

	getaway(&"front", 22.0, 9.0)
	place(&"structure/tree", &"front", 5.0, 7.0)
	place(&"structure/tree", &"front", 39.0, 8.0, 120)
	place(&"furniture/barrel_large", &"front", 11.0, 1.6)
	place(&"furniture/crates_stacked", &"front", 33.0, 9.6)
	torch(&"front", Wall.N, 3.6)
	torch(&"front", Wall.N, 38.0)

## Çiftliğin süsleri: saman, yalak, bostan ve korkuluğu.
func _decor() -> void:
	var hay := against(&"decor/hay_bale", &"barn", Wall.N, 3.0)
	on(hay, &"decor/hay_bale", 0.45, 0.0, 0, 8.0)
	against(&"decor/hay_bale", &"barn", Wall.N, 4.2)
	against(&"decor/hay_bale", &"barn", Wall.W, 13.0)
	against(&"decor/trough", &"barn", Wall.E, 8.2)
	on(against(&"decor/hay_bale", &"loft", Wall.W, 6.0), &"decor/hay_bale", 0.1, 0.0, 0, -12.0)
	against(&"decor/hay_bale", &"coop", Wall.S, 2.6)
	against(&"decor/trough", &"yard", Wall.W, 13.0)
	against(&"decor/hay_bale", &"yard", Wall.W, 14.6)

	place(&"decor/scarecrow", &"front", 11.0, 7.4, 20)
	for x: float in [10.0, 12.0]:
		place(&"decor/fence", &"front", x, 5.4)
		place(&"decor/fence", &"front", x, 9.4)
	place(&"decor/fence", &"front", 8.9, 8.3, 90)
	place(&"decor/hay_bale", &"front", 13.4, 8.4, 70)
