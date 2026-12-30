extends LevelLayout
## 2. gün: Kaz Malikânesi. U biçimli çiftlik evi; kazlar ortadaki avluyu bekler.
## Kısa yol avludan ve gıcırdayan koridordan, sessiz yol ahırdan, samanlıktan ve üst kat odalarından geçer.

func _define() -> void:
	title = "Kaz Malikânesi"
	facades = [&"structure/wall_scaffold", &"structure/wall_window_open_scaffold", &"structure/wall"]
	inner_walls = [&"structure/wall_scaffold", &"structure/wall"]
	room("N", &"dairy", "Süthane", TILE)
	room("K", &"kitchen", "Çiftlik Mutfağı", TILE)
	room("D", &"dining", "Yemek Odası")
	room("L", &"library", "Çalışma Odası", DARK_WOOD)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("A", &"barn", "Ahır", DIRT)
	room("W", &"granary", "Tahıl Ambarı", DIRT)
	room("B", &"loft", "Samanlık")
	room("M", &"maid", "Hizmetçi Odası")
	room("S", &"attic", "Tavan Arası", DARK_WOOD)
	room("C", &"corridor", "Gıcırdayan Koridor", DARK_WOOD)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("Q", &"coop", "Kümes", DIRT)
	room("E", &"shed", "Bahçıvan Kulübesi")
	room("Y", &"yard", "Kaz Avlusu", GRASS).open_sky = true
	room("F", &"front", "Ön Bahçe", GRASS).open_sky = true
	floor_plan(0, [
		"NNKKKDDDDLLLTT",
		"NNKKKDDDDLLLTT",
		"AAACCCCCCCCCTT",
		"AAAYYYYYYYYOOO",
		"AAAYYYYYYYYOOO",
		"AAAYYYYYYYYGGJ",
		"AAAYYYYYYYYQQQ",
		"WWWYYYYYYYYQQQ",
		"WWWYYYYYYYYEEE",
		"FFFFFFFFFFFFFF",
		"FFFFFFFFFFFFFF",
		"FFFFFFFFFFFFFF",
	])
	floor_plan(1, [
		"SSMMMdd..llltt",
		"SSMMM....llltt",
		"aaB.........tt",
		"aaB...........",
		"aaB...........",
		"BBB...........",
		"BBB...........",
		"BBB...........",
		"BBB...........",
	])
	_passages()
	_barn()
	_north()
	_upstairs()
	_east()
	_outside()
	_decor()
	safe(&"library", Wall.N, 10.0)
	patrol([&"bedroom", &"yard", &"guard", &"coop", &"shed", &"corridor", &"library", &"treasury", &"dining",
		&"maid", &"attic", &"loft", &"barn", &"granary", &"dairy", &"kitchen"])

func _passages() -> void:
	stairs_up(&"barn", Vector2i(0, 3), Vector2i.DOWN)
	stairs_up(&"dining", Vector2i(6, 0), Vector2i.LEFT)
	# Üst kat halkası: ahırın merdiveni, samanlık, hizmetçi odası, yemek odasının merdiveni.
	door(&"maid", &"loft")
	door(&"maid", &"attic", 1)
	rail(&"loft", &"barn")
	rail_break(&"loft", &"barn", 4)
	rail(&"attic", &"barn")
	rail_break(&"attic", &"barn", 0)
	door(&"dairy", &"barn", 0)
	door(&"dairy", &"kitchen", 1)
	door(&"kitchen", &"barn")
	door(&"kitchen", &"corridor", 0)
	door(&"kitchen", &"dining", 1)
	wide(&"dining", &"corridor", 2)
	door(&"dining", &"library", 1)
	door(&"library", &"corridor", 1)
	door(&"treasury", &"library", 1)
	door(&"treasury", &"corridor")
	crawl(&"bedroom", &"treasury", 1)
	door(&"barn", &"corridor")
	door(&"barn", &"yard", 1)
	door(&"barn", &"granary", 1)
	door(&"granary", &"yard", 0)
	door(&"granary", &"front", 1)
	wide(&"corridor", &"yard", 3)
	door(&"bedroom", &"yard", 0)
	door(&"yard", &"guard")
	door(&"coop", &"guard", 0)
	cell_door(&"dungeon", &"guard")
	wide(&"yard", &"coop", 0)
	door(&"shed", &"coop", 2)
	door(&"shed", &"yard")
	crawl(&"shed", &"front", 0)
	fence(&"yard", &"front")
	wide(&"yard", &"front", 4)

func _barn() -> void:
	# Ahır: mısır burada, samanlık merdivenle çıkılır, kırık korkuluktan aşağı atlanır.
	var crate := against(&"furniture/box_large", &"barn", Wall.S, 2.0)
	tool(&"corn", crate)
	against(&"furniture/crates_stacked", &"barn", Wall.E, 14.0)
	against(&"furniture/barrel_small_stack", &"barn", Wall.E, 16.8)
	hide(&"chest", &"barn", Wall.W, 15.0)
	hide(&"wardrobe", &"barn", Wall.W, 2.8)
	hide(&"chest", &"barn", Wall.S, 9.6)
	shelf_loot(&"helmet_knight", &"barn", Wall.E, 6.4, 2.40)
	torch(&"barn", Wall.E, 4.4)
	torch(&"barn", Wall.W, 17.2)
	torch(&"barn", Wall.S, 4.0)
	# Ambar: çuvallar, fıçılar ve kazların en sevdiği mısır.
	tool(&"corn", against(&"furniture/crates_stacked", &"granary", Wall.W, 3.0))
	against(&"furniture/box_large", &"granary", Wall.W, 5.0)
	against(&"furniture/barrel_large", &"granary", Wall.N, 2.4)
	for at: Vector2 in [Vector2(3.0, 6.9), Vector2(3.6, 6.9), Vector2(3.3, 6.3)]:
		place(&"props/corn_sack", &"granary", at.x, at.y)
	shelf_loot(&"figurine", &"granary", Wall.N, 9.0, 2.65)
	loot(&"coin_pouch", against(&"furniture/barrel_small", &"granary", Wall.S, 9.4))
	hide(&"wardrobe", &"granary", Wall.E, 5.6)
	torch(&"granary", Wall.S, 4.0)
	torch(&"granary", Wall.N, 4.2)

func _north() -> void:
	var cheeses := against(&"furniture/shelves", &"dairy", Wall.N, 3.0)
	for x: float in [-0.5, 0.0, 0.5]:
		on(cheeses, &"props/cheese", x)
	on(cheeses, &"props/cheese", 0.2, 0.0, 1)
	against(&"furniture/keg", &"dairy", Wall.W, 2.6)
	loot(&"silver_jug", against(&"furniture/kitchen_counter", &"dairy", Wall.N, 5.6), 0.3)
	shelf_loot(&"spice_box", &"dairy", Wall.E, 3.6, 2.20)
	hide(&"chest", &"dairy", Wall.S, 4.1)
	torch(&"dairy", Wall.W, 5.0)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.2)
	on(counter, &"props/cooking_pot", -0.4)
	loot(&"tray_silver", counter, 0.4)
	tool(&"corn", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 6.2))
	shelf_loot(&"jewel_egg", &"kitchen", Wall.N, 9.8, 2.65)
	var table := place(&"furniture/table_rustic_medium", &"kitchen", 6.2, 4.0)
	on(table, &"props/plate_food_a", -0.3)
	on(table, &"props/cheese", 0.4)
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 4.4, 2.20)
	hide(&"wardrobe", &"kitchen", Wall.W, 2.0)
	shelf_loot(&"golden_ladle", &"kitchen", Wall.E, 3.0, 2.40)
	torch(&"kitchen", Wall.S, 9.0)
	torch(&"kitchen", Wall.S, 4.0)

	fireplace(&"dining", Wall.N, 11.6)
	var long := place(&"furniture/table_long_tablecloth", &"dining", 11.6, 4.2, 90)
	loot(&"candelabra_silver", long, -0.4, 1.0)
	on(long, &"props/plate_food_b", 0.2, -0.6)
	for x: float in [10.6, 11.8, 13.0]:
		place(&"furniture/chair_rustic", &"dining", x, 2.95, 90)
	wall_loot(&"sword_shield_gold", &"dining", Wall.N, 14.6, 2.30)
	shelf_loot(&"mantel_clock", &"dining", Wall.S, 6.4, 2.20)
	loot(&"vase_porcelain", against(&"furniture/cabinet_medium", &"dining", Wall.S, 12.6))
	hide(&"curtain", &"dining", Wall.S, 3.8)
	torch(&"dining", Wall.S, 7.4)
	torch(&"dining", Wall.N, 9.4)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 3.6)
	loot(&"globe", tall)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 5.4)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 7.2)
	var desk := place(&"furniture/table_medium", &"library", 5.4, 3.7)
	loot(&"coin_stack_medium", desk, -0.3)
	on(desk, &"props/book_set", 0.4, 0.2, 0, 20)
	place(&"furniture/chair_a", &"library", 5.4, 5.0, 180)
	hide(&"wardrobe", &"library", Wall.W, 3.2)
	hide(&"chest", &"library", Wall.S, 3.6)
	wall_loot(&"painting_portrait", &"library", Wall.S, 9.4, 2.40)
	torch(&"library", Wall.S, 7.6)
	chandelier(&"library", 6.0, 4.0)
	shelf_loot(&"necklace", &"library", Wall.E, 2.0, 2.65)
	treasure(&"invitation", &"library", Wall.E, 4.0)

	hide(&"curtain", &"corridor", Wall.N, 9.0)
	hide(&"wardrobe", &"corridor", Wall.S, 30.4)
	hide(&"chest", &"corridor", Wall.N, 25.0)
	shelf_loot(&"goblet_gold", &"corridor", Wall.S, 6.6, 2.20)
	wall_loot(&"painting_cat", &"corridor", Wall.S, 22.0, 2.25)
	for x: float in [5.0, 13.6, 22.4, 33.6]:
		torch(&"corridor", Wall.N, x)
	hazard_area(&"creaky_floor", &"corridor", Rect2(4.0, 0.5, 7.6, 3.0))
	hazard_area(&"creaky_floor", &"corridor", Rect2(17.4, 0.5, 9.2, 3.0))

## Üst kat: samanlık, ahırın üstündeki ince yol, hizmetçi odası ve unutulmuşlarla dolu tavan arası.
func _upstairs() -> void:
	hide(&"chest", &"loft", Wall.S, 2.0)
	hide(&"chest", &"loft", Wall.E, 14.0)
	shelf_loot(&"statue_golden_cat", &"loft", Wall.E, 18.0, 2.20)
	shelf_loot(&"goblet_gold", &"loft", Wall.W, 18.0, 2.40)
	against(&"furniture/barrel_small", &"loft", Wall.S, 6.6)
	torch(&"loft", Wall.S, 4.6)
	torch(&"loft", Wall.E, 8.0)
	hazard_area(&"creaky_floor", &"loft", Rect2(3.4, 14.0, 5.6, 9.0))

	for z: float in [2.0]:
		against(&"furniture/bed_single_a", &"maid", Wall.W, z)
	hide(&"bed", &"maid", Wall.N, 5.0)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"maid", Wall.N, 7.4))
	shelf_loot(&"ring_box", &"maid", Wall.E, 6.0, 2.20)
	hide(&"wardrobe", &"maid", Wall.S, 6.0)
	place(&"furniture/rug_oval_a", &"maid", 6.0, 4.4)
	torch(&"maid", Wall.S, 8.4)

	floor_loot(&"gramophone", &"attic", 5.4, 1.2)
	against(&"furniture/trunk_large_a", &"attic", Wall.N, 1.6)
	against(&"furniture/trunk_medium_a", &"attic", Wall.N, 3.0)
	place(&"decor/rocking_horse", &"attic", 2.4, 4.4, 40)
	shelf_loot(&"bust_marble", &"attic", Wall.E, 3.4, 2.40)
	hide(&"chest", &"attic", Wall.W, 3.6)
	torch(&"attic", Wall.N, 4.2)

func _east() -> void:
	shelf_loot(&"crown", &"treasury", Wall.E, 6.0, 2.85)
	shelf_loot(&"gem_emerald", &"treasury", Wall.E, 8.6, 2.40)
	shelf_loot(&"scepter", &"treasury", Wall.N, 3.0, 2.65)
	loot(&"coin_stack_small", place(&"furniture/table_small", &"treasury", 4.0, 7.0))
	hide(&"wardrobe", &"treasury", Wall.S, 3.2)
	hide(&"wardrobe", &"treasury", Wall.W, 3.4)
	torch(&"treasury", Wall.E, 4.2)
	shelf_loot(&"candelabra_silver", &"treasury", Wall.E, 2.0, 2.85)
	shelf_loot(&"gold_bar", &"treasury", Wall.W, 8.0, 2.65)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 6.2, 2.85)

	owner_bed(against(&"furniture/bed_double_a", &"bedroom", Wall.E, 4.4))
	against(&"furniture/cabinet_small", &"bedroom", Wall.E, 6.4)
	shelf_loot(&"sword_jeweled", &"bedroom", Wall.S, 3.0, 2.65)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.N, 7.2, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.W, 6.0)
	hide(&"curtain", &"bedroom", Wall.S, 6.0)
	place(&"furniture/rug_oval_a", &"bedroom", 6.4, 4.4)
	place(&"furniture/armchair", &"bedroom", 4.0, 2.2, 30)
	torch(&"bedroom", Wall.N, 3.0)
	torch(&"bedroom", Wall.S, 8.6)

	hide(&"curtain", &"guard", Wall.N, 2.4)
	on(against(&"furniture/table_small", &"guard", Wall.N, 5.6), &"props/keyring")
	torch(&"guard", Wall.S, 4.4)
	jail(&"dungeon", 2.4, 2.8, -90)
	against(&"furniture/stool_rustic", &"dungeon", Wall.N, 3.0)

	# Altın yumurta kümesin dibindeki sandığın üstünde.
	loot(&"egg_golden", against(&"furniture/box_small", &"coop", Wall.E, 4.8))
	hide(&"chest", &"coop", Wall.N, 5.4)
	hide(&"wardrobe", &"coop", Wall.W, 6.4)
	torch(&"coop", Wall.S, 6.0)
	torch(&"coop", Wall.N, 9.0)

	# Bahçıvan kulübesi: ön bahçeden yalnızca küçükler girer.
	var pots := against(&"furniture/shelves", &"shed", Wall.N, 4.0)
	on(pots, &"props/cloth_bucket", 0.4)
	on(pots, &"props/potion_green", -0.4)
	loot(&"dagger", against(&"furniture/table_small", &"shed", Wall.S, 5.2))
	shelf_loot(&"mantel_clock", &"shed", Wall.E, 2.0, 2.20)
	hide(&"wardrobe", &"shed", Wall.S, 8.6)
	torch(&"shed", Wall.N, 6.4)

func _outside() -> void:
	var geese := hazard(&"geese", &"yard", 16.0, 9.0)
	geese.zone = area(&"yard", 0.5, 0.5, 31.0, 23.0)
	geese.path = PackedVector3Array([spot(&"yard", 8, 5), spot(&"yard", 23, 5), spot(&"yard", 25, 13), spot(&"yard", 19, 18), spot(&"yard", 7, 16)])
	geese.settings = { "coop": area(&"coop", 0.5, 0.5, 11.0, 7.0) }
	switch(geese, &"yard", Wall.E, 11.7)
	place(&"structure/well", &"yard", 16.0, 10.0)
	place(&"structure/tree", &"yard", 4.4, 13.4)
	place(&"structure/tree", &"yard", 26.0, 20.0, 80)
	for x: float in [21.0, 23.0]:
		place(&"structure/hedge", &"yard", x, 9.0)
	for x: float in [10.0, 12.0]:
		place(&"structure/hedge", &"yard", x, 18.4)
	place(&"structure/hedge", &"yard", 9.0, 9.0, 90)
	hide(&"chest", &"yard", Wall.N, 4.4)
	hide(&"chest", &"yard", Wall.E, 17.4)
	shelf_loot(&"helmet_knight", &"yard", Wall.N, 25.0, 2.40)
	torch(&"yard", Wall.N, 10.4)
	torch(&"yard", Wall.N, 19.4)
	torch(&"yard", Wall.W, 15.4)

	getaway(&"front", 28.0, 9.0)
	place(&"structure/tree", &"front", 5.0, 7.0)
	place(&"structure/tree", &"front", 51.0, 8.0, 120)
	place(&"structure/tree", &"front", 41.0, 9.4, 30)
	place(&"furniture/barrel_large", &"front", 14.0, 1.6)
	place(&"furniture/crates_stacked", &"front", 45.6, 9.6)
	torch(&"front", Wall.N, 3.6)
	torch(&"front", Wall.N, 50.0)

## Çiftliğin süsleri: saman, yalak, bostan ve korkuluğu.
func _decor() -> void:
	var hay := against(&"decor/hay_bale", &"barn", Wall.N, 5.0)
	on(hay, &"decor/hay_bale", 0.45, 0.0, 0, 8.0)
	against(&"decor/hay_bale", &"barn", Wall.N, 6.2)
	against(&"decor/hay_bale", &"barn", Wall.W, 13.2)
	against(&"decor/trough", &"barn", Wall.W, 18.4)
	place(&"decor/hay_bale", &"barn", 6.2, 14.6, 25)
	on(against(&"decor/hay_bale", &"loft", Wall.W, 21.0), &"decor/hay_bale", 0.1, 0.0, 0, -12.0)
	against(&"decor/hay_bale", &"loft", Wall.W, 22.4)
	place(&"decor/hay_bale", &"loft", 9.6, 24.0, 60)
	var stack := place(&"decor/hay_bale", &"loft", 6.0, 18.2, 8)
	place(&"decor/hay_bale", &"loft", 6.1, 19.0, 4)
	on(stack, &"decor/hay_bale", 0.05, 0.3, 0, 84.0)
	place(&"decor/scarecrow", &"loft", 2.6, 14.2, 130)
	place(&"decor/trough", &"barn", 7.4, 6.0)
	place(&"decor/hay_bale", &"barn", 7.6, 7.0, 12)
	against(&"decor/hay_bale", &"granary", Wall.E, 6.85)
	against(&"decor/hay_bale", &"coop", Wall.S, 2.6)
	against(&"decor/hay_bale", &"coop", Wall.S, 4.0)
	against(&"decor/trough", &"coop", Wall.E, 2.4)
	against(&"decor/trough", &"yard", Wall.W, 8.2)
	against(&"decor/hay_bale", &"yard", Wall.W, 11.0)

	# Bostan.
	place(&"decor/scarecrow", &"front", 14.0, 7.4, 20)
	for x: float in [12.0, 14.0, 16.0]:
		place(&"decor/fence", &"front", x, 5.4)
		place(&"decor/fence", &"front", x, 9.4)
	for z: float in [6.3, 8.3]:
		place(&"decor/fence", &"front", 10.9, z, 90)
	place(&"decor/hay_bale", &"front", 18.6, 8.4, 70)
