extends LevelLayout
## 7. gün: Buz Şatosu. Buzlu avlunun iki yanında iki bina, üst katta aralarında rüzgârlı köprü,
## altta donmuş mağara. Hazine karşı binanın üst katında: ya kapıyı tıkayan penguenlerin arasından,
## ya köprüden, ya da mağaradaki dar yarıktan geçilir; yarığa yalnız kısalar sığar.

const CELLAR := -1

func _define() -> void:
	title = "Buz Şatosu"
	facades = [&"structure/wall", &"structure/wall_archedwindow_open", &"structure/wall_arched"]
	room("C", &"ice_cave", "Buz Mağarası", TILE)
	room("X", &"crystal_cave", "Kristal Mağarası", TILE)
	room("K", &"kitchen", "Mutfak", TILE)
	room("H", &"hall", "Kürk Salonu")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Buz Zindanı", DIRT).dead_end = true
	room("Q", &"sauna", "Sauna")
	room("D", &"cold_store", "Soğuk Hava Deposu", TILE)
	room("S", &"ice_hall", "Buz Salonu", TILE)
	room("E", &"workshop", "Buz Heykeli Atölyesi", TILE)
	room("P", &"pantry", "Balık Kileri", TILE)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("L", &"west", "Batı Köşkü", DARK_WOOD)
	room("U", &"guest", "Misafir Odası")
	room("N", &"library", "Kutup Kitaplığı", DARK_WOOD)
	room("B", &"bridge", "Rüzgârlı Köprü", TILE).open_sky = true
	room("T", &"treasury", "Hazine Odası", TILE)
	room("R", &"east", "Doğu Köşkü", DARK_WOOD)
	room("M", &"museum", "Kutup Müzesi")
	room("V", &"vault", "Kristal Odası", TILE)
	room("A", &"aurora", "Kutup Işığı Kulesi")
	room("Y", &"courtyard", "Buzlu Avlu", TILE).open_sky = true
	floor_plan(CELLAR, [
		".............",
		".............",
		".............",
		".............",
		".............",
		"...CCCCXXX...",
		"...CCCCXXX...",
		"...CCCCXXX...",
	])
	floor_plan(0, [
		"KKKKYYYYYDDDD",
		"KKKKYYYYYDDDD",
		"HHHHYYYYYSSSS",
		"HHHHYYYYYSSSS",
		"HHHHYYYYYSSSS",
		"GGQcYYYYYxEPP",
		"GGQcYYYYYxEPP",
		"JGQQYYYYYEEPP",
		"....YYYYY....",
		"....YYYYY....",
		"....YYYYY....",
	])
	floor_plan(1, [
		"OOOOyyyyyTTTT",
		"OOOOyyyyyTTTT",
		"hhLLBBBBBRRss",
		"hhhLBBBBBRsss",
		"ULLLyyyyyRRRR",
		"UUNNyyyyyMMVV",
		"UUNNyyyyyMMVV",
		"....yyyyy....",
		"....yyyyy....",
		"....yyyyy....",
		"....yyyyy....",
	])
	floor_plan(2, [
		".........tttt",
		".........tttt",
		"AAAAbbbbb....",
		"AAAAbbbbb....",
		"AllA.........",
	])
	_passages()
	_below()
	_west_ground()
	_west_upper()
	_east_ground()
	_east_upper()
	_outside()
	_decor()
	safe(&"ice_hall", Wall.E, 4.8)
	patrol([&"bedroom", &"west", &"library", &"guest", &"aurora", &"hall", &"kitchen", &"sauna", &"guard", &"ice_cave",
		&"ice_hall", &"cold_store", &"workshop", &"pantry", &"crystal_cave", &"east", &"museum", &"vault", &"treasury", &"bridge"])

func _passages() -> void:
	stairs_up(&"hall", Vector2i(0, 2), Vector2i.RIGHT)
	stairs_up(&"ice_hall", Vector2i(12, 2), Vector2i.LEFT)
	stairs_up(&"west", Vector2i(2, 4), Vector2i.LEFT)
	stairs_up(&"ice_cave", Vector2i(3, 6), Vector2i.UP)
	stairs_up(&"crystal_cave", Vector2i(9, 6), Vector2i.UP)
	crawl(&"ice_cave", &"crystal_cave", 1)
	door(&"kitchen", &"hall", 2)
	door(&"kitchen", &"courtyard", 0)
	wide(&"hall", &"courtyard", 1)
	door(&"hall", &"guard", 1)
	door(&"hall", &"sauna")
	door(&"guard", &"sauna", 1)
	door(&"sauna", &"courtyard")
	cell_door(&"guard", &"dungeon")
	# Penguenlerin tıkadığı geniş kapı; iki yanında yalnız kısaların sığdığı buz delikleri.
	wide(&"ice_hall", &"courtyard", 1)
	door(&"ice_hall", &"cold_store", 1)
	door(&"ice_hall", &"workshop")
	door(&"ice_hall", &"pantry", 1)
	door(&"workshop", &"pantry", 2)
	crawl(&"cold_store", &"courtyard", 0)
	crawl(&"workshop", &"courtyard")
	door(&"bedroom", &"west", 1)
	door(&"west", &"library", 1)
	door(&"library", &"guest", 1)
	rail(&"west", &"hall")
	rail(&"east", &"ice_hall")
	wide(&"west", &"bridge", 0)
	wide(&"west", &"bridge", 1)
	wide(&"east", &"bridge", 0)
	wide(&"east", &"bridge", 1)
	door(&"treasury", &"east", 0)
	door(&"east", &"museum", 0)
	door(&"east", &"vault", 1)
	door(&"museum", &"vault", 1)
	# Balkonlardan, kuleden ve köprünün kırık yerlerinden aşağı düşülür.
	rail(&"bridge", &"courtyard")
	rail_break(&"bridge", &"courtyard", 6)
	rail_break(&"bridge", &"courtyard", 8)
	rail(&"aurora", &"west")
	rail(&"aurora", &"bridge")
	rail_break(&"aurora", &"bridge", 1)
	rail_break(&"guest", &"hall")
	for id: StringName in [&"bedroom", &"library", &"treasury", &"museum"]:
		rail_break(id, &"courtyard", 0)

## Donmuş mağara iki binayı alttan bağlar; ortadaki yarıktan boyunu veren geçer.
func _below() -> void:
	place(&"structure/pillar", &"ice_cave", 9.6, 6.2, 0, UNDER_FLOOR)
	shelf_loot(&"gem_emerald", &"ice_cave", Wall.N, 6.4, 2.65)
	shelf_loot(&"gold_bar", &"ice_cave", Wall.S, 9.0, 2.40)
	hide(&"chest", &"ice_cave", Wall.N, 9.2)
	hide(&"wardrobe", &"ice_cave", Wall.S, 4.6)
	torch(&"ice_cave", Wall.N, 11.6)
	torch(&"ice_cave", Wall.S, 6.8)
	place(&"decor/rowboat", &"ice_cave", 12.0, 8.6, 60)
	against(&"decor/snow_pile", &"ice_cave", Wall.E, 2.0)

	shelf_loot(&"goblet_gold", &"crystal_cave", Wall.N, 3.6, 2.65)
	shelf_loot(&"silver_jug", &"crystal_cave", Wall.S, 5.6, 2.40)
	hide(&"chest", &"crystal_cave", Wall.S, 9.0)
	torch(&"crystal_cave", Wall.N, 6.0)
	torch(&"crystal_cave", Wall.S, 3.0)
	against(&"decor/snow_pile", &"crystal_cave", Wall.W, 2.4)
	place(&"decor/snowman", &"crystal_cave", 1.6, 10.2, 130)
	place(&"structure/pillar", &"crystal_cave", 5.4, 5.6, 0, UNDER_FLOOR)

func _west_ground() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.2)
	tool(&"fish", counter)
	on(counter, &"props/cooking_pot", 0.6)
	tool(&"fish", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 6.2))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 5.4, 2.20)
	shelf_loot(&"spice_box", &"kitchen", Wall.N, 12.6, 2.40)
	loot(&"tray_silver", place(&"furniture/table_medium_long", &"kitchen", 6.6, 4.6), 0.4)
	hide(&"wardrobe", &"kitchen", Wall.W, 3.0)
	hide(&"chest", &"kitchen", Wall.S, 14.0)
	torch(&"kitchen", Wall.S, 7.0)
	torch(&"kitchen", Wall.N, 9.6)

	fireplace(&"hall", Wall.W, 7.0)
	place(&"furniture/couch", &"hall", 4.6, 7.0, -90)
	place(&"furniture/rug_oval_a", &"hall", 2.9, 7.0, 90)
	var feast := place(&"furniture/table_medium_long", &"hall", 10.2, 6.8, 90)
	on(feast, &"props/plate_stack", -0.7)
	on(feast, &"props/candle_triple", 0.1)
	on(feast, &"props/plate_food_a", 0.7, 0.3)
	place(&"furniture/chair_rustic", &"hall", 8.8, 6.4, 90)
	place(&"furniture/chair_rustic", &"hall", 11.6, 7.2, -90)
	shelf_loot(&"goblet_gold", &"hall", Wall.W, 9.6, 2.40)
	wall_loot(&"painting_portrait", &"hall", Wall.S, 8.0, 2.40)
	hide(&"wardrobe", &"hall", Wall.S, 2.8)
	loot(&"candelabra_silver", against(&"furniture/cabinet_small", &"hall", Wall.E, 9.4))
	hide(&"curtain", &"hall", Wall.E, 2.2)
	torch(&"hall", Wall.S, 4.4)
	torch(&"hall", Wall.N, 12.4)
	chandelier(&"hall", 7.0, 6.0)

	hide(&"curtain", &"guard", Wall.W, 5.0)
	loot(&"dagger", against(&"furniture/table_small", &"guard", Wall.N, 2.4))
	shelf_loot(&"helmet_knight", &"guard", Wall.W, 2.2, 2.20)
	torch(&"guard", Wall.E, 3.6)
	against(&"furniture/stool_rustic", &"dungeon", Wall.S, 1.4)
	jail(&"dungeon", 1.4, 1.6, 90)

	# Sauna: buz şatosunun tek sıcak odası.
	fireplace(&"sauna", Wall.S, 2.4)
	place(&"props/cloth_bucket", &"sauna", 3.4, 9.6)
	var bench := place(&"furniture/table_low", &"sauna", 2.9, 3.7, 90)
	on(bench, &"props/cloth_folded", -0.5)
	on(bench, &"props/cloth_folded", 0.6, 0.2, 0, 20.0)
	loot(&"coin_pouch", against(&"furniture/stool_rustic", &"sauna", Wall.S, 4.6))
	hide(&"curtain", &"sauna", Wall.W, 9.4)
	torch(&"sauna", Wall.W, 3.6)

func _west_upper() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.4))
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 3.0))
	shelf_loot(&"crown", &"bedroom", Wall.N, 7.0, 2.65)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.S, 9.6, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.S, 4.4)
	hide(&"curtain", &"bedroom", Wall.N, 12.4)
	place(&"furniture/rug_oval_a", &"bedroom", 7.4, 4.0)
	place(&"furniture/armchair", &"bedroom", 10.2, 2.6, -40)
	torch(&"bedroom", Wall.N, 9.4)
	torch(&"bedroom", Wall.S, 6.6)

	against(&"furniture/bookcase_tall", &"west", Wall.N, 5.6)
	hide(&"curtain", &"west", Wall.E, 10.2)
	torch(&"west", Wall.N, 7.4)

	hide(&"wardrobe", &"guest", Wall.W, 6.2)
	against(&"furniture/bed_single_a", &"guest", Wall.W, 9.6)
	shelf_loot(&"necklace", &"guest", Wall.S, 5.4, 2.40)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guest", Wall.S, 3.0))
	torch(&"guest", Wall.E, 6.4)

	vitrine(&"library", 3.2, 3.6, 0, [&"ring_box"])
	against(&"furniture/bookcase_tall", &"library", Wall.S, 2.6)
	against(&"furniture/bookcase_tall", &"library", Wall.S, 4.4)
	floor_loot(&"gramophone", &"library", 7.0, 5.4, -90)
	hide(&"curtain", &"library", Wall.N, 2.6)
	torch(&"library", Wall.S, 6.2)

	# Kutup ışığını seyretmek için kurulmuş kule: ressam sehpası, koltuk, bir de dünya küresi.
	loot(&"globe", place(&"furniture/table_small", &"aurora", 6.0, 3.4))
	place(&"furniture/armchair", &"aurora", 8.2, 4.2, 110)
	place(&"furniture/rug_oval_a", &"aurora", 7.4, 3.8)
	place(&"decor/easel", &"aurora", 13.0, 2.6, -50)
	shelf_loot(&"mantel_clock", &"aurora", Wall.N, 9.6, 2.20)
	shelf_loot(&"figurine", &"aurora", Wall.W, 4.6, 2.65)
	hide(&"wardrobe", &"aurora", Wall.N, 3.0)
	hide(&"curtain", &"aurora", Wall.W, 7.0)
	torch(&"aurora", Wall.N, 6.4)
	torch(&"aurora", Wall.N, 12.0)

func _east_ground() -> void:
	for x: float in [13.4, 11.4]:
		against(&"furniture/shelves", &"cold_store", Wall.N, x)
	against(&"furniture/crates_stacked", &"cold_store", Wall.E, 4.8)
	place(&"structure/pillar", &"cold_store", 8.6, 4.0, 0, UNDER_FLOOR)
	shelf_loot(&"goblet_gold", &"cold_store", Wall.N, 3.0, 2.65)
	loot(&"vase_porcelain", against(&"furniture/barrel_small", &"cold_store", Wall.S, 9.6))
	hide(&"chest", &"cold_store", Wall.S, 12.6)
	hide(&"curtain", &"cold_store", Wall.N, 8.0)
	torch(&"cold_store", Wall.N, 5.0)
	torch(&"cold_store", Wall.S, 11.0)

	place(&"structure/pillar", &"ice_hall", 8.0, 7.6)
	shelf_loot(&"golden_mask", &"ice_hall", Wall.E, 6.0, 2.85)
	shelf_loot(&"bust_marble", &"ice_hall", Wall.E, 9.4, 2.20)
	wall_loot(&"painting_landscape", &"ice_hall", Wall.S, 10.4, 2.25)
	hide(&"wardrobe", &"ice_hall", Wall.W, 2.4)
	hide(&"chest", &"ice_hall", Wall.N, 2.8)
	torch(&"ice_hall", Wall.S, 8.4)
	torch(&"ice_hall", Wall.W, 9.4)
	chandelier(&"ice_hall", 10.0, 6.0)

	# Atölyede yarım kalmış buz heykelleri; yerdeki delikten penguenler girip çıkar.
	shelf_loot(&"silver_jug", &"workshop", Wall.E, 3.6, 2.40)
	place(&"decor/snowman", &"workshop", 7.1, 5.8, -90)
	hide(&"chest", &"workshop", Wall.S, 4.0)
	torch(&"workshop", Wall.S, 6.4)

	against(&"furniture/barrel_small_stack", &"pantry", Wall.E, 3.2)
	against(&"furniture/shelves", &"pantry", Wall.E, 6.0)
	place(&"props/fish_bucket", &"pantry", 5.6, 8.8)
	tool(&"fish", against(&"furniture/barrel_small", &"pantry", Wall.S, 6.4))
	shelf_loot(&"candelabra_silver", &"pantry", Wall.S, 3.2, 2.40)
	hide(&"chest", &"pantry", Wall.W, 5.6)
	torch(&"pantry", Wall.W, 3.0)

func _east_upper() -> void:
	wall_loot(&"sword_shield_gold", &"east", Wall.E, 10.0, 2.30)
	loot(&"coin_stack_medium", against(&"furniture/cabinet_medium", &"east", Wall.S, 7.4))
	hide(&"curtain", &"east", Wall.W, 10.2)
	hide(&"wardrobe", &"east", Wall.S, 10.4)
	torch(&"east", Wall.S, 5.0)
	torch(&"east", Wall.N, 6.0)

	vitrine(&"treasury", 7.4, 3.8, 0, [&"jewel_egg"])
	shelf_loot(&"scepter", &"treasury", Wall.N, 4.6, 2.65)
	shelf_loot(&"crown", &"treasury", Wall.E, 5.6, 2.85)
	treasure(&"dragon_key_1", &"treasury", Wall.N, 7.2)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 10.0, 2.65)
	shelf_loot(&"gold_bar", &"treasury", Wall.N, 13.4, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.W, 6.0, 2.85)
	hide(&"chest", &"treasury", Wall.S, 6.4)
	hide(&"curtain", &"treasury", Wall.S, 12.6)
	torch(&"treasury", Wall.S, 9.6)
	torch(&"treasury", Wall.N, 11.8)

	floor_loot(&"suit_of_armor", &"museum", 6.8, 1.0)
	shelf_loot(&"jewel_egg", &"museum", Wall.S, 6.4, 2.65)
	hide(&"wardrobe", &"museum", Wall.S, 2.8)
	torch(&"museum", Wall.S, 4.8)

	vitrine(&"vault", 3.0, 3.0, 0, [&"gem_emerald"])
	shelf_loot(&"gem_sapphire", &"vault", Wall.N, 2.6, 2.40)
	shelf_loot(&"sword_jeweled", &"vault", Wall.S, 4.0, 2.65)
	hide(&"wardrobe", &"vault", Wall.S, 6.8)
	torch(&"vault", Wall.E, 3.0)

func _outside() -> void:
	# Rüzgâr güneye iter; sütunların güneyi korunaklıdır.
	hazard_area(&"wind", &"bridge", Rect2(0.5, 0.3, 19.0, 7.4))
	for x: float in [4.0, 10.0, 16.0]:
		place(&"structure/pillar", &"bridge", x, 2.4)
	for x: float in [7.0, 13.0]:
		place(&"structure/column", &"bridge", x, 4.6)

	var penguins := hazard(&"penguins", &"courtyard", 17.0, 14.0, -90)
	penguins.path = PackedVector3Array([spot(&"courtyard", 17, 14), spot(&"courtyard", 11, 18), spot(&"courtyard", 9, 6), spot(&"courtyard", 16, 4)])
	penguins.zone = area(&"courtyard", 0.5, 0.5, 19.0, 28.0)
	hide(&"chest", &"courtyard", Wall.N, 10.0)
	place(&"structure/well", &"courtyard", 6.0, 18.4)
	shelf_loot(&"vase_porcelain", &"courtyard", Wall.N, 5.0, 2.40)
	for x: float in [3.0, 17.0]:
		place(&"structure/tree", &"courtyard", x, 37.4, x * 25.0)
	torch(&"courtyard", Wall.W, 17.0)
	torch(&"courtyard", Wall.E, 17.0)
	torch(&"courtyard", Wall.N, 13.6)
	torch(&"courtyard", Wall.W, 27.4)
	torch(&"courtyard", Wall.E, 27.4)
	getaway(&"courtyard", 10.0, 40.6)
	shelf_loot(&"gem_sapphire", &"courtyard", Wall.E, 33.4, 2.85)

## Kar yığınları ve hırsızları izliyormuş gibi duran kardan adamlar.
func _decor() -> void:
	against(&"decor/snow_pile", &"courtyard", Wall.W, 9.0)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 5.0)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 19.4)
	against(&"decor/snow_pile", &"courtyard", Wall.W, 22.4)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 40.6)
	against(&"decor/snow_pile", &"courtyard", Wall.W, 41.0)
	place(&"decor/snowman", &"courtyard", 6.2, 28.0, 40)
	place(&"decor/snowman", &"courtyard", 14.4, 26.4, -30)
	place(&"decor/snowman", &"courtyard", 12.4, 28.6, -50)
	against(&"decor/snow_pile", &"cold_store", Wall.E, 2.0)
	place(&"decor/snowman", &"cold_store", 14.6, 6.6, 180)
