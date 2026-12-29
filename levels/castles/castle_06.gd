extends LevelLayout
## 6. gün: Korsan Kalesi. Avlunun altında denizle dolup boşalan bir mahzen.
## Hazineye ya sesli kapıdan ya da su çekilince mahzendeki merdivenden çıkılır.

const CELLAR := -1

func _define() -> void:
	title = "Korsan Kalesi"
	facades = [&"structure/wall", &"structure/wall_archedwindow_gated", &"structure/wall_cracked", &"structure/wall_archedwindow_open"]
	inner_walls = [&"structure/wall", &"structure/wall_scaffold", &"structure/wall_cracked"]
	room("M", &"cellar", "Batık Mahzen", DIRT)
	room("W", &"cave", "Deniz Mağarası", DIRT)
	room("E", &"rum", "Fıçı Mahzeni", DIRT)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("H", &"mess", "Kaptanın Sofrası")
	room("O", &"bedroom", "Kaptanın Kamarası")
	room("A", &"armory", "Topçu Odası", TILE)
	room("I", &"ward", "İç Avlu", DIRT).open_sky = true
	room("K", &"kitchen", "Kambuz", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("L", &"gate", "Kapı Salonu", TILE)
	room("P", &"pantry", "Erzak Odası", TILE)
	room("Y", &"courtyard", "İskele", GRASS).open_sky = true
	floor_plan(CELLAR, [
		".MMMMMMMM.",
		".MMMMMMMM.",
		".WWWWEEEE.",
		".WWWWEEEE.",
		".WWWWEEEE.",
	])
	floor_plan(0, [
		"TTHHHHHHOO",
		"TTmmmmHHOO",
		"AAIIIIIIKK",
		"AAIIIIIIKK",
		"AAwwIIeeKK",
		"GJLLLLLLPP",
		"GJLLLLLLPP",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
	])
	floor_plan(1, [
		"tthhhhhh..",
		"tt....hh..",
	])
	_passages()
	_below()
	_north()
	_sides()
	_south()
	_decor()
	patrol([&"bedroom", &"mess", &"ward", &"gate", &"pantry", &"kitchen", &"rum", &"cave", &"cellar",
		&"treasury", &"armory", &"guard"])

func _passages() -> void:
	# Mahzenden çıkan dört merdiven: hazine, sofra, topçu odası, kambuz. Yüzen de bunlardan çıkar.
	stairs_up(&"cellar", Vector2i(3, 1), Vector2i.LEFT)
	stairs_up(&"cellar", Vector2i(4, 1), Vector2i.RIGHT)
	stairs_up(&"cave", Vector2i(3, 4), Vector2i.LEFT)
	stairs_up(&"rum", Vector2i(6, 4), Vector2i.RIGHT)
	rail(&"mess", &"cellar")
	rail(&"ward", &"cave")
	rail(&"ward", &"rum")
	wide(&"cellar", &"cave", 0)
	wide(&"cellar", &"rum", 3)
	wide(&"cave", &"rum", 0)
	locked_door(&"voice_door", &"mess", &"treasury", 0, { "voice": &"deep" })
	# Kaptan yarıktan sığmaz, sofraya kambuzdan ve avludan dolaşır.
	gap(&"mess", &"bedroom", 0)
	wide(&"mess", &"ward", 1)
	door(&"bedroom", &"kitchen", 0)
	door(&"armory", &"ward", 0)
	door(&"kitchen", &"ward", 1)
	door(&"kitchen", &"pantry", 1)
	door(&"armory", &"guard", 0)
	cell_door(&"guard", &"dungeon", 1)
	door(&"guard", &"courtyard")
	wide(&"gate", &"ward", 0)
	wide(&"gate", &"ward", 1)
	door(&"pantry", &"gate", 0)
	wide(&"gate", &"courtyard", 2)
	crawl(&"pantry", &"courtyard", 1)

func _below() -> void:
	var tide := hazard(&"tide", &"cellar", 16.0, 2.0)
	tide.zone = area(&"cellar", 0.5, 0.5, 31.0, 19.0, CastleTuning.TIDE_DEPTH)
	# Batık ganimet: su varken yüzen toplar ama büyük eşyayı ancak su çekilince çıkarır.
	shelf_loot(&"goblet_gold", &"cellar", Wall.N, 7.0, 2.40)
	shelf_loot(&"gem_emerald", &"cellar", Wall.N, 24.0, 2.65)
	against(&"furniture/barrel_large", &"cellar", Wall.N, 11.0)
	against(&"furniture/crates_stacked", &"cellar", Wall.N, 19.0)
	against(&"furniture/barrel_small_stack", &"cellar", Wall.E, 3.0)
	hide(&"wardrobe", &"cellar", Wall.N, 28.6)
	torch(&"cellar", Wall.N, 14.6)
	torch(&"cellar", Wall.N, 21.4)
	place(&"structure/pillar", &"cave", 8.0, 4.0)
	floor_loot(&"statue_golden_cat", &"cave", 1.2, 3.0, 90)
	shelf_loot(&"necklace", &"cave", Wall.W, 5.4, 2.40)
	against(&"furniture/crates_stacked", &"cave", Wall.S, 13.6)
	hide(&"chest", &"cave", Wall.W, 9.4)
	torch(&"cave", Wall.N, 5.0)
	place(&"structure/pillar", &"rum", 7.0, 4.6)
	for z: float in [2.9, 4.6]:
		against(&"furniture/keg", &"rum", Wall.E, z)
	against(&"furniture/barrel_large", &"rum", Wall.S, 2.0)
	shelf_loot(&"jewel_egg", &"rum", Wall.N, 4.0, 2.65)
	hide(&"chest", &"rum", Wall.E, 6.4)
	torch(&"rum", Wall.N, 9.0)

func _north() -> void:
	shelf_loot(&"crown", &"treasury", Wall.N, 4.4, 2.85)
	shelf_loot(&"sword_jeweled", &"treasury", Wall.W, 5.4, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 2.6, 2.40)
	hide(&"chest", &"treasury", Wall.S, 4.2)
	torch(&"treasury", Wall.N, 6.4)
	shelf_loot(&"chest_gold", &"treasury", Wall.S, 2.0, 2.65)

	fireplace(&"mess", Wall.N, 8.0)
	var table := place(&"furniture/table_long", &"mess", 19.6, 4.6)
	loot(&"coin_stack_medium", table, 0.4, -0.8)
	on(table, &"props/plate_food_a", 0.0, 0.8)
	for z: float in [3.8, 5.4]:
		place(&"furniture/chair_rustic", &"mess", 18.4, z, 180)
	wall_loot(&"painting_portrait", &"mess", Wall.S, 18.0, 2.40)
	wall_loot(&"sword_shield_gold", &"mess", Wall.N, 16.0, 2.30)
	hide(&"curtain", &"mess", Wall.N, 21.6)
	torch(&"mess", Wall.N, 5.6)
	# Papağan kafesi duvarda asılı; örtüsü kafesin üstünde.
	var parrot := wall_hazard(&"parrot", &"mess", Wall.N, 3.4, 1.9)
	switch(parrot, &"mess", Wall.N, 3.4)
	shelf_loot(&"chest_gold", &"mess", Wall.N, 12.0, 2.85)
	hide(&"wardrobe", &"mess", Wall.N, 14.0)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.E, 3.0))
	tool(&"cloth", against(&"furniture/trunk_medium_a", &"bedroom", Wall.E, 5.4))
	loot(&"globe", against(&"furniture/table_small", &"bedroom", Wall.N, 4.0))
	shelf_loot(&"scepter", &"bedroom", Wall.W, 5.6, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.N, 2.4)
	torch(&"bedroom", Wall.S, 5.4)

func _sides() -> void:
	against(&"furniture/armor_stand", &"armory", Wall.W, 2.0)
	against(&"furniture/crates_stacked", &"armory", Wall.W, 4.6)
	loot(&"helmet_knight", against(&"furniture/barrel_small", &"armory", Wall.S, 5.6))
	shelf_loot(&"sword_jeweled", &"armory", Wall.N, 3.6, 2.40)
	hide(&"wardrobe", &"armory", Wall.W, 7.0)
	torch(&"armory", Wall.E, 4.4)

	# Avlunun ortasında gemi direği gibi bir sütun; iki yanda merdiven ağızları.
	place(&"structure/pillar_decorated", &"ward", 12.0, 5.0)
	place(&"furniture/crates_stacked", &"ward", 3.0, 6.0)
	place(&"furniture/barrel_large", &"ward", 20.4, 5.4)
	hide(&"chest", &"ward", Wall.N, 3.6)
	torch(&"ward", Wall.N, 14.4)
	torch(&"ward", Wall.N, 9.0)
	shelf_loot(&"goblet_gold", &"ward", Wall.N, 18.4, 2.40)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.0)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.2)
	tool(&"biscuit", counter)
	on(counter, &"props/frying_pan", 0.6)
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 6.2))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 2.2, 2.20)
	hide(&"wardrobe", &"kitchen", Wall.N, 5.4)
	torch(&"kitchen", Wall.W, 3.6)

	hide(&"curtain", &"guard", Wall.W, 4.0)
	torch(&"guard", Wall.N, 3.3)
	against(&"furniture/bed_floor", &"dungeon", Wall.N, 2.6)
	jail(&"dungeon", 2.4, 5.2, -90)

func _south() -> void:
	loot(&"candelabra_silver", against(&"furniture/barrel_small", &"gate", Wall.S, 6.4))
	wall_loot(&"painting_landscape", &"gate", Wall.N, 3.4, 2.25)
	wall_loot(&"painting_cat", &"gate", Wall.N, 21.0, 2.20)
	floor_loot(&"vase_tall", &"gate", 1.0, 3.0, 90)
	shelf_loot(&"goblet_gold", &"gate", Wall.S, 17.0, 2.85)
	place(&"furniture/rug_rectangle_stripes_a", &"gate", 10.0, 4.0, 90)
	hide(&"curtain", &"gate", Wall.S, 3.0)
	hide(&"wardrobe", &"gate", Wall.N, 6.4)
	torch(&"gate", Wall.S, 13.0)
	torch(&"gate", Wall.N, 18.4)
	var parrot := wall_hazard(&"parrot", &"gate", Wall.S, 20.4, 1.9)
	switch(parrot, &"gate", Wall.S, 20.4)

	against(&"furniture/shelves", &"pantry", Wall.E, 2.6)
	against(&"furniture/barrel_small_stack", &"pantry", Wall.E, 5.0)
	tool(&"biscuit", against(&"furniture/barrel_small", &"pantry", Wall.S, 2.2))
	shelf_loot(&"ring_box", &"pantry", Wall.W, 5.0, 2.40)
	hide(&"chest", &"pantry", Wall.N, 3.7)
	torch(&"pantry", Wall.S, 4.0)

	getaway(&"courtyard", 18.0, 8.8)
	place(&"furniture/crates_stacked", &"courtyard", 30.0, 3.0)
	place(&"furniture/barrel_large", &"courtyard", 32.4, 3.2)
	place(&"furniture/barrel_small_stack", &"courtyard", 7.0, 5.4, 30)
	place(&"structure/tree", &"courtyard", 36.0, 8.0)
	place(&"structure/tree", &"courtyard", 4.0, 9.0, 80)
	torch(&"courtyard", Wall.N, 15.2)
	torch(&"courtyard", Wall.N, 21.0)

## Korsanların topları, çapası, sandalı ve duvara asılmış dümenler.
func _decor() -> void:
	against(&"decor/cannon", &"armory", Wall.E, 6.2)
	against(&"decor/cannonballs", &"armory", Wall.E, 7.4)
	against(&"decor/cannon", &"armory", Wall.W, 8.6)
	against(&"decor/cannonballs", &"armory", Wall.W, 9.4)
	hang(&"decor/ship_wheel", &"bedroom", Wall.N, 6.0, 2.3)
	hang(&"decor/ship_wheel", &"gate", Wall.N, 17.0, 2.4)
	against(&"decor/anchor", &"cave", Wall.N, 12.0)

	# İskele: denize bakan iki top, sandal ve paslı çapa.
	for x: float in [11.0, 25.0]:
		place(&"decor/cannon", &"courtyard", x, 8.6)
		place(&"decor/cannonballs", &"courtyard", x + 1.0, 8.0)
	place(&"decor/rowboat", &"courtyard", 26.6, 4.6, 65)
	against(&"decor/anchor", &"courtyard", Wall.N, 10.0)
