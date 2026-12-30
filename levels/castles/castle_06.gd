extends LevelLayout
## 6. gün: Korsan Kalesi. Avlunun altında denizle dolup boşalan bir mahzen.
## Hazineye ya sesli kapıdan ya da su çekilince mahzendeki merdivenden çıkılır.
## İskeledeki kaçakçı tüneli mahzene, surların üstü komuta odasına bağlanır.

const CELLAR := -1

func _define() -> void:
	title = "Korsan Kalesi"
	facades = [&"structure/wall", &"structure/wall_archedwindow_gated", &"structure/wall_cracked", &"structure/wall_archedwindow_open"]
	inner_walls = [&"structure/wall", &"structure/wall_scaffold", &"structure/wall_cracked"]
	room("M", &"cellar", "Batık Mahzen", DIRT)
	room("W", &"cave", "Deniz Mağarası", DIRT)
	room("E", &"rum", "Fıçı Mahzeni", DIRT)
	room("N", &"tunnel", "Kaçakçı Tüneli", DIRT)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("H", &"mess", "Kaptanın Sofrası")
	room("O", &"bedroom", "Kaptanın Kamarası")
	room("C", &"charts", "Harita Odası", DARK_WOOD)
	room("A", &"armory", "Topçu Odası", TILE)
	room("R", &"crew", "Tayfa Koğuşu")
	room("I", &"ward", "İç Avlu", DIRT).open_sky = true
	room("K", &"kitchen", "Kambuz", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("L", &"gate", "Kapı Salonu", TILE)
	room("P", &"pantry", "Erzak Odası", TILE)
	room("B", &"command", "Komuta Odası")
	room("S", &"rampart", "Sur Yolu", TILE).open_sky = true
	room("Y", &"courtyard", "İskele", GRASS).open_sky = true
	floor_plan(CELLAR, [
		"..MMMMMMMM...",
		"..MMMMMMMM...",
		"..WWWWEEEE...",
		"..WWWWEEEE...",
		"..WWWWEEEE...",
		"..WWWWEEEE...",
		".....NN......",
		".....NN......",
		".NNNNNN......",
	])
	floor_plan(0, [
		"TTTHHHHHHHOOO",
		"TTTmmmmHHHOOO",
		"AAAIIIIIIICCC",
		"AAAIIIIIIICCC",
		"RRRIIIIIIIKKK",
		"RRRwwIIIeeKKK",
		"GGJLLLLLLLPPP",
		"GGJLLLLLLLPPP",
		"YnnYYYYYYYYYY",
		"YYYYYYYYYYYYY",
		"YYYYYYYYYYYYY",
	])
	floor_plan(1, [
		"ttthhhhhhh...",
		"ttt....hhh...",
		"...iiiiiii...",
		"SSSiiiiiii...",
		"rSSiiiiiii...",
		"rSSiiiiiii...",
		"SSSBBBBllB...",
		"SSSBBBBBBB...",
	])
	_passages()
	_below()
	_north()
	_sides()
	_south()
	_upstairs()
	_decor()
	safe(&"mess", Wall.E, 5.4)
	patrol([&"bedroom", &"charts", &"mess", &"ward", &"gate", &"pantry", &"kitchen", &"rum", &"cave", &"tunnel",
		&"cellar", &"treasury", &"armory", &"crew", &"guard", &"rampart", &"command"])

func _passages() -> void:
	# Mahzenden çıkan beş merdiven: hazine, sofra, koğuş, kambuz ve iskele. Yüzen de bunlardan çıkar.
	stairs_up(&"cellar", Vector2i(4, 1), Vector2i.LEFT)
	stairs_up(&"cellar", Vector2i(5, 1), Vector2i.RIGHT)
	stairs_up(&"cave", Vector2i(4, 5), Vector2i.LEFT)
	stairs_up(&"rum", Vector2i(8, 5), Vector2i.RIGHT)
	stairs_up(&"tunnel", Vector2i(2, 8), Vector2i.LEFT)
	stairs_up(&"crew", Vector2i(0, 5), Vector2i.UP)
	stairs_up(&"gate", Vector2i(8, 6), Vector2i.LEFT)
	rail(&"mess", &"cellar")
	rail(&"ward", &"cave")
	rail(&"ward", &"rum")
	rail(&"courtyard", &"tunnel")
	wide(&"cellar", &"cave", 0)
	wide(&"cellar", &"rum", 3)
	wide(&"cave", &"rum", 1)
	wide(&"cave", &"tunnel")
	door(&"rum", &"tunnel")
	locked_door(&"voice_door", &"mess", &"treasury", 0, { "voice": &"deep" })
	# Kaptan yarıktan sığmaz, sofraya harita odasından ve avludan dolaşır.
	gap(&"mess", &"bedroom", 0)
	wide(&"mess", &"ward", 1)
	door(&"bedroom", &"charts")
	door(&"charts", &"ward", 0)
	door(&"charts", &"kitchen", 1)
	door(&"armory", &"ward", 0)
	door(&"armory", &"crew", 1)
	door(&"crew", &"ward", 0)
	door(&"crew", &"guard", 1)
	door(&"kitchen", &"ward", 0)
	door(&"kitchen", &"pantry", 1)
	cell_door(&"guard", &"dungeon", 1)
	door(&"guard", &"courtyard", 0)
	wide(&"gate", &"ward", 0)
	wide(&"gate", &"ward", 1)
	door(&"pantry", &"gate", 0)
	wide(&"gate", &"courtyard", 3)
	crawl(&"pantry", &"courtyard", 1)
	# Surların üstü: komuta odasıyla koğuşu bağlar, kırık korkuluklardan avluya atlanır.
	door(&"rampart", &"command", 0)
	open_view(&"rampart")
	rail(&"rampart", &"crew")
	rail(&"rampart", &"ward")
	rail_break(&"rampart", &"ward", 1)
	rail(&"command", &"gate")
	rail(&"command", &"ward")
	rail_break(&"command", &"ward", 2)

func _below() -> void:
	var tide := hazard(&"tide", &"cellar", 16.0, 2.0)
	tide.zone = area(&"cellar", -3.5, 0.5, 35.0, 34.5, CastleTuning.TIDE_DEPTH)
	against(&"obstacles/tide_gauge", &"cellar", Wall.N, 16.6)
	# Batık ganimet: su varken yüzen toplar ama büyük eşyayı ancak su çekilince çıkarır.
	shelf_loot(&"goblet_gold", &"cellar", Wall.N, 7.0, 2.40)
	shelf_loot(&"gem_emerald", &"cellar", Wall.N, 24.0, 2.65)
	against(&"furniture/barrel_large", &"cellar", Wall.N, 11.0)
	against(&"furniture/crates_stacked", &"cellar", Wall.N, 19.0)
	against(&"furniture/barrel_small_stack", &"cellar", Wall.E, 3.0)
	hide(&"wardrobe", &"cellar", Wall.N, 28.6)
	torch(&"cellar", Wall.N, 14.6)
	torch(&"cellar", Wall.N, 21.4)

	place(&"structure/pillar", &"cave", 8.0, 6.0, 0, UNDER_FLOOR)
	floor_loot(&"statue_golden_cat", &"cave", 1.2, 3.0, 90)
	shelf_loot(&"necklace", &"cave", Wall.W, 5.4, 2.40)
	against(&"furniture/crates_stacked", &"cave", Wall.N, 8.4)
	hide(&"chest", &"cave", Wall.W, 9.4)
	torch(&"cave", Wall.N, 5.0)
	torch(&"cave", Wall.E, 10.6)

	place(&"structure/pillar", &"rum", 7.6, 6.0, 0, UNDER_FLOOR)
	for z: float in [2.9, 4.6, 6.3]:
		against(&"furniture/keg", &"rum", Wall.E, z)
	against(&"furniture/barrel_large", &"rum", Wall.S, 5.0)
	place(&"furniture/barrel_large", &"rum", 4.6, 9.6)
	place(&"furniture/barrel_small_stack", &"rum", 6.6, 10.8, 35)
	loot(&"silver_jug", against(&"furniture/barrel_small", &"rum", Wall.W, 10.6))
	shelf_loot(&"jewel_egg", &"rum", Wall.N, 4.0, 2.65)
	hide(&"chest", &"rum", Wall.E, 8.4)
	torch(&"rum", Wall.N, 9.0)
	torch(&"rum", Wall.E, 10.4)

	# Tünel: iskeleden inilir, kaçakçının son yükü köşede bekler.
	against(&"furniture/crates_stacked", &"tunnel", Wall.E, 3.7)
	loot(&"coin_stack_medium", against(&"furniture/barrel_small", &"tunnel", Wall.S, 20.6))
	shelf_loot(&"spice_box", &"tunnel", Wall.S, 14.0, 2.40)
	hide(&"chest", &"tunnel", Wall.E, 6.0)
	torch(&"tunnel", Wall.S, 11.0)
	torch(&"tunnel", Wall.E, 9.0)

func _north() -> void:
	shelf_loot(&"crown", &"treasury", Wall.N, 5.0, 2.85)
	shelf_loot(&"sword_jeweled", &"treasury", Wall.W, 4.2, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 3.2, 2.40)
	shelf_loot(&"gold_bar", &"treasury", Wall.N, 8.6, 2.65)
	hide(&"chest", &"treasury", Wall.W, 1.6)
	hide(&"curtain", &"treasury", Wall.S, 7.0)
	torch(&"treasury", Wall.N, 6.8)
	shelf_loot(&"chest_gold", &"treasury", Wall.S, 2.0, 2.65)

	fireplace(&"mess", Wall.N, 8.0)
	var table := place(&"furniture/table_long", &"mess", 22.0, 3.8, 90)
	loot(&"coin_stack_medium", table, 0.4, 0.0)
	on(table, &"props/plate_food_a", 0.0, 0.8)
	for x: float in [20.8, 23.2]:
		place(&"furniture/chair_rustic", &"mess", x, 2.6, 90)
	wall_loot(&"painting_portrait", &"mess", Wall.S, 18.0, 2.40)
	wall_loot(&"sword_shield_gold", &"mess", Wall.N, 16.0, 2.30)
	hide(&"curtain", &"mess", Wall.N, 24.4)
	hide(&"wardrobe", &"mess", Wall.S, 26.0)
	torch(&"mess", Wall.N, 5.6)
	torch(&"mess", Wall.N, 20.0)
	# Papağan kafesi duvarda asılı; örtüsü kafesin üstünde.
	var parrot := wall_hazard(&"parrot", &"mess", Wall.N, 3.4, 1.9)
	switch(parrot, &"mess", Wall.N, 3.4)
	shelf_loot(&"chest_gold", &"mess", Wall.N, 12.0, 2.85)
	hide(&"wardrobe", &"mess", Wall.N, 14.0)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.E, 3.0))
	tool(&"cloth", against(&"furniture/trunk_medium_a", &"bedroom", Wall.E, 5.4))
	loot(&"globe", against(&"furniture/table_small", &"bedroom", Wall.N, 4.0))
	shelf_loot(&"scepter", &"bedroom", Wall.W, 5.6, 2.65)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.S, 10.4, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.N, 2.4)
	place(&"furniture/rug_rectangle_a", &"bedroom", 6.2, 4.4)
	torch(&"bedroom", Wall.S, 3.4)

func _sides() -> void:
	against(&"furniture/armor_stand", &"armory", Wall.W, 2.0)
	against(&"furniture/crates_stacked", &"armory", Wall.W, 4.2)
	loot(&"helmet_knight", against(&"furniture/barrel_small", &"armory", Wall.S, 3.4))
	shelf_loot(&"sword_jeweled", &"armory", Wall.N, 4.6, 2.40)
	shelf_loot(&"dagger", &"armory", Wall.N, 2.2, 2.20)
	hide(&"wardrobe", &"armory", Wall.W, 6.4)
	torch(&"armory", Wall.E, 4.4)

	# Tayfa koğuşu: yer yatakları, ortada zar masası.
	hide(&"bed", &"crew", Wall.E, 5.4)
	against(&"furniture/bed_floor", &"crew", Wall.N, 8.4)
	loot(&"coin_pouch", place(&"furniture/table_rustic_small", &"crew", 6.0, 4.2))
	for x: float in [5.0, 7.0]:
		place(&"furniture/stool_rustic", &"crew", x, 4.2)
	torch(&"crew", Wall.S, 11.2)
	torch(&"crew", Wall.S, 8.4)

	# Harita odası: masada yarım rota, duvarda dümen.
	var maps := place(&"furniture/table_medium_long", &"charts", 5.6, 4.0)
	on(maps, &"props/book_set", 0.7)
	on(maps, &"props/lantern", -0.8, 0.3)
	loot(&"globe", against(&"furniture/cabinet_medium", &"charts", Wall.E, 3.0))
	against(&"furniture/bookcase_tall", &"charts", Wall.N, 9.0)
	wall_loot(&"painting_landscape", &"charts", Wall.W, 5.4, 2.40)
	shelf_loot(&"figurine", &"charts", Wall.E, 5.6, 2.65)
	hide(&"wardrobe", &"charts", Wall.N, 3.6)
	hide(&"chest", &"charts", Wall.S, 9.6)
	torch(&"charts", Wall.N, 7.7)
	torch(&"charts", Wall.S, 3.0)

	# Avlunun ortasında gemi direği gibi bir sütun; iki yanda merdiven ağızları.
	place(&"structure/pillar_decorated", &"ward", 14.0, 7.0)
	place(&"furniture/crates_stacked", &"ward", 4.0, 8.4)
	place(&"furniture/barrel_large", &"ward", 23.4, 7.4)
	place(&"decor/cannon", &"ward", 8.4, 5.4, -40)
	place(&"structure/well", &"ward", 19.4, 4.8)
	hide(&"chest", &"ward", Wall.N, 3.6)
	torch(&"ward", Wall.N, 18.4)
	torch(&"ward", Wall.N, 9.0)
	torch(&"ward", Wall.E, 6.4)
	shelf_loot(&"goblet_gold", &"ward", Wall.N, 25.4, 2.40)
	shelf_loot(&"golden_mask", &"ward", Wall.N, 13.0, 2.85)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.0)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.2)
	tool(&"biscuit", counter)
	on(counter, &"props/frying_pan", 0.6)
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 6.2))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.N, 2.8, 2.20)
	hide(&"wardrobe", &"kitchen", Wall.N, 9.0)
	on(place(&"furniture/table_medium", &"kitchen", 6.6, 3.8), &"props/fish")
	torch(&"kitchen", Wall.W, 3.6)

	hide(&"curtain", &"guard", Wall.W, 4.0)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 3.0))
	torch(&"guard", Wall.N, 4.4)
	against(&"furniture/bed_floor", &"dungeon", Wall.N, 2.6)
	jail(&"dungeon", 2.4, 5.2, -90)

func _south() -> void:
	loot(&"candelabra_silver", against(&"furniture/barrel_small", &"gate", Wall.S, 6.4))
	wall_loot(&"painting_landscape", &"gate", Wall.N, 3.4, 2.25)
	wall_loot(&"painting_cat", &"gate", Wall.S, 25.4, 2.20)
	floor_loot(&"vase_tall", &"gate", 1.0, 3.0, 90)
	shelf_loot(&"goblet_gold", &"gate", Wall.S, 18.0, 2.85)
	place(&"furniture/rug_rectangle_stripes_a", &"gate", 14.0, 4.6, 90)
	place(&"decor/cannon", &"gate", 9.0, 3.6, 70)
	place(&"decor/cannonballs", &"gate", 8.0, 4.7)
	hide(&"curtain", &"gate", Wall.S, 3.0)
	hide(&"wardrobe", &"gate", Wall.N, 6.4)
	hide(&"wardrobe", &"gate", Wall.E, 5.6)
	torch(&"gate", Wall.S, 10.6)
	torch(&"gate", Wall.S, 16.6)
	var parrot := wall_hazard(&"parrot", &"gate", Wall.S, 21.4, 1.9)
	switch(parrot, &"gate", Wall.S, 21.4)

	against(&"furniture/shelves", &"pantry", Wall.E, 2.6)
	against(&"furniture/barrel_small_stack", &"pantry", Wall.E, 5.0)
	against(&"furniture/crates_stacked", &"pantry", Wall.N, 9.4)
	for at: Vector2 in [Vector2(9.6, 6.8), Vector2(10.2, 6.9), Vector2(9.9, 6.3)]:
		place(&"props/corn_sack", &"pantry", at.x, at.y)
	tool(&"biscuit", against(&"furniture/barrel_small", &"pantry", Wall.S, 2.2))
	shelf_loot(&"ring_box", &"pantry", Wall.W, 5.0, 2.40)
	hide(&"chest", &"pantry", Wall.N, 3.7)
	torch(&"pantry", Wall.S, 4.0)

	getaway(&"courtyard", 26.0, 8.8)
	place(&"furniture/crates_stacked", &"courtyard", 40.0, 3.0)
	place(&"furniture/barrel_large", &"courtyard", 42.4, 3.2)
	place(&"furniture/barrel_small_stack", &"courtyard", 14.6, 6.4, 30)
	place(&"structure/tree", &"courtyard", 48.0, 8.0)
	place(&"structure/tree", &"courtyard", 4.0, 9.0, 80)
	torch(&"courtyard", Wall.N, 23.2)
	torch(&"courtyard", Wall.N, 29.0)

## Komuta odası iskeleye ve avluya bakar; sur yolunda toplar denize çevrili.
func _upstairs() -> void:
	var war := place(&"furniture/table_long", &"command", 8.0, 4.6, 90)
	on(war, &"props/candle_triple", 0.0, -1.0)
	on(war, &"props/book_single", 0.2, 0.9)
	loot(&"coin_stack_small", war, 0.4, -0.4)
	for x: float in [7.0, 9.0]:
		place(&"furniture/chair_a", &"command", x, 6.0, 180)
	shelf_loot(&"mantel_clock", &"command", Wall.W, 5.6, 2.20)
	wall_loot(&"painting_portrait", &"command", Wall.S, 14.4, 2.40)
	shelf_loot(&"sword_jeweled", &"command", Wall.E, 4.6, 2.65)
	hide(&"wardrobe", &"command", Wall.S, 4.0)
	hide(&"curtain", &"command", Wall.S, 20.0)
	hide(&"chest", &"command", Wall.S, 25.0)
	torch(&"command", Wall.S, 11.6)
	torch(&"command", Wall.S, 17.0)

	for z: float in [9.8, 16.4]:
		place(&"decor/cannon", &"rampart", 2.0 if z > 12.0 else 6.4, z, 90)
	place(&"decor/cannonballs", &"rampart", 3.4, 17.6)
	loot(&"dagger", place(&"furniture/barrel_small", &"rampart", 3.0, 1.6))
	place(&"props/lantern", &"rampart", 5.4, 1.4)
	hide(&"chest", &"rampart", Wall.E, 17.6)
	torch(&"rampart", Wall.E, 15.9)

## Korsanların topları, çapası, sandalı ve duvara asılmış dümenler.
func _decor() -> void:
	against(&"decor/cannon", &"armory", Wall.E, 6.2)
	against(&"decor/cannonballs", &"armory", Wall.E, 7.2)
	against(&"decor/cannon", &"armory", Wall.N, 8.4)
	against(&"decor/cannonballs", &"armory", Wall.N, 9.4)
	hang(&"decor/ship_wheel", &"bedroom", Wall.N, 6.0, 2.3)
	hang(&"decor/ship_wheel", &"charts", Wall.S, 7.9, 2.4)
	hang(&"decor/ship_wheel", &"command", Wall.S, 8.0, 2.4)
	against(&"decor/anchor", &"cave", Wall.N, 12.0)
	place(&"decor/rowboat", &"cave", 12.4, 8.6, 20)

	# İskele: denize bakan iki top, sandal ve paslı çapa.
	for x: float in [18.0, 34.0]:
		place(&"decor/cannon", &"courtyard", x, 8.6)
		place(&"decor/cannonballs", &"courtyard", x + 1.0, 8.0)
	place(&"decor/rowboat", &"courtyard", 36.6, 4.6, 65)
	against(&"decor/anchor", &"courtyard", Wall.N, 16.0)
