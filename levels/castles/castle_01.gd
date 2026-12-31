extends LevelLayout
## 1. gün: Miskin Kedi Şatosu. Öğrenme şatosu; tek kat, tek engel.
## Salon ortada, servis koridoru arkada, kış bahçesi batıda: üç halka iç içedir, kaçan çıkmaza girmez.
## Hazineye üç yol vardır: kediyi kaçırmak, kediyi oyalamak, sahibin yatak odasından sürünmek.

func _define() -> void:
	title = "Miskin Kedi Şatosu"
	room("X", &"laundry", "Çamaşırhane", TILE)
	room("P", &"pantry", "Kiler", TILE)
	room("K", &"kitchen", "Mutfak", TILE)
	room("D", &"dining", "Yemek Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("C", &"corridor", "Servis Koridoru", DARK_WOOD)
	room("A", &"armory", "Silah Odası", TILE)
	room("W", &"conservatory", "Kış Bahçesi", GRASS)
	room("E", &"entrance", "Giriş Holü", TILE)
	room("U", &"guest", "Misafir Odası")
	room("Z", &"cat_room", "Kedinin Odası")
	room("H", &"hall", "Büyük Salon")
	room("L", &"library", "Kütüphane", DARK_WOOD)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("V", &"gallery", "Galeri")
	room("T", &"treasury", "Hazine Odası", TILE)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"XXPPKKKDDDDGJ",
		"XXPPKKKDDDDGJ",
		"CCCCCCCCCCCCC",
		"AAAHHHHHLLLOO",
		"AAAHHHHHLLLOO",
		"WWWHHHHHVVVOO",
		"WWWHHHHHVVVTT",
		"WWWEEEUUZZZTT",
		"WWWEEEUUZZZTT",
		"YYYYYYYYYYYYY",
		"YYYYYYYYYYYYY",
		"YYYYYYYYYYYYY",
	])
	floor_plan(1, [
		".......dddd..",
		".......dddd..",
		".............",
		"...hhhhh.....",
		"...hhhhh.....",
		"wwwhhhhh.....",
		"wwwhhhhh...tt",
		"www........tt",
		"www........tt",
	])
	_passages()
	_north()
	_middle()
	_south()
	safe(&"hall", Wall.N, 6.6)
	patrol([&"bedroom", &"library", &"gallery", &"treasury", &"cat_room", &"guest", &"entrance", &"conservatory",
		&"hall", &"armory", &"corridor", &"laundry", &"pantry", &"kitchen", &"dining", &"guard"])

func _passages() -> void:
	door(&"laundry", &"corridor", 0)
	door(&"laundry", &"pantry", 1)
	door(&"pantry", &"corridor", 1)
	door(&"pantry", &"kitchen", 1)
	door(&"kitchen", &"corridor", 1)
	door(&"kitchen", &"dining", 1)
	wide(&"dining", &"corridor", 0)
	gap(&"dining", &"guard", 0)
	door(&"guard", &"corridor")
	cell_door(&"guard", &"dungeon", 1)
	door(&"armory", &"corridor", 1)
	door(&"armory", &"hall", 1)
	door(&"armory", &"conservatory", 0)
	wide(&"hall", &"corridor", 2)
	door(&"library", &"corridor", 0)
	door(&"bedroom", &"corridor", 1)
	door(&"library", &"hall", 0)
	door(&"library", &"gallery", 0)
	wide(&"gallery", &"hall", 1)
	# Kış bahçesi salonla giriş holünü batıdan bağlar.
	wide(&"conservatory", &"hall", 0)
	door(&"conservatory", &"entrance", 1)
	door(&"conservatory", &"courtyard", 0)
	wide(&"entrance", &"hall", 1)
	wide(&"entrance", &"courtyard", 1)
	door(&"guest", &"entrance", 0)
	door(&"guest", &"hall", 1)
	door(&"guest", &"cat_room", 1)
	crawl(&"guest", &"courtyard", 0)
	door(&"cat_room", &"gallery", 0)
	# Sahip bu yarıktan sığmaz: yüksek odalara koridordan dolaşır, dev olan boyunu verip saklanacak zaman bulur.
	gap(&"bedroom", &"library", 1)
	door(&"treasury", &"gallery", 0)
	crawl(&"bedroom", &"treasury", 0)

func _north() -> void:
	# Çamaşırhane: birinin cebinden kese çıkmış, kurusun diye rafa konmuş.
	var tub := against(&"furniture/kitchen_counter", &"laundry", Wall.N, 2.2)
	on(tub, &"props/cloth_bucket", -0.5)
	loot(&"coin_pouch", tub, 0.5)
	var linen := against(&"furniture/shelves", &"laundry", Wall.N, 5.4)
	for x: float in [-0.5, 0.0, 0.5]:
		on(linen, &"props/cloth_folded", x)
	on(linen, &"props/cloth_folded", -0.3, 0.0, 1)
	against(&"furniture/barrel_large", &"laundry", Wall.W, 4.6)
	hide(&"wardrobe", &"laundry", Wall.W, 2.4)
	var folding := place(&"furniture/table_medium_long", &"laundry", 4.6, 4.2)
	on(folding, &"props/cloth_folded", -0.7, 0.2)
	on(folding, &"props/cloth_folded", 0.1, -0.2, 0, 90)
	place(&"props/cloth_bucket", &"laundry", 6.9, 1.2)
	shelf_loot(&"figurine", &"laundry", Wall.E, 3.0, 2.40)
	torch(&"laundry", Wall.S, 4.4)

	var shelves := against(&"furniture/shelves", &"pantry", Wall.N, 3.0)
	on(shelves, &"props/cheese", 0.3)
	loot(&"teapot_silver", shelves, -0.3)
	against(&"furniture/keg", &"pantry", Wall.W, 4.0)
	shelf_loot(&"goblet_gold", &"pantry", Wall.E, 3.2, 2.40)
	hide(&"chest", &"pantry", Wall.N, 5.6)
	against(&"furniture/barrel_small_stack", &"pantry", Wall.S, 2.6)
	torch(&"pantry", Wall.S, 4.2)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.6)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.5)
	on(counter, &"props/cooking_pot", -0.5)
	loot(&"tray_silver", counter, 0.4)
	var counter_b := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 6.5)
	tool(&"milk", counter_b)
	shelf_loot(&"jewel_egg", &"kitchen", Wall.N, 10.0, 2.65)
	var table := place(&"furniture/table_medium_long", &"kitchen", 6.0, 4.2)
	tool(&"milk", table, 0.6)
	on(table, &"props/plate_food_a", -0.6)
	hide(&"wardrobe", &"kitchen", Wall.W, 1.8)
	against(&"furniture/barrel_small", &"kitchen", Wall.S, 9.0)
	shelf_loot(&"golden_ladle", &"kitchen", Wall.E, 3.0, 2.20)
	torch(&"kitchen", Wall.S, 2.8)
	torch(&"kitchen", Wall.S, 10.4)

	fireplace(&"dining", Wall.N, 8.0)
	var left := place(&"furniture/table_long_tablecloth", &"dining", 6.4, 4.2, 90)
	var right := place(&"furniture/table_long_tablecloth", &"dining", 9.6, 4.2, 90)
	loot(&"candelabra_silver", left, 0.0, -1.2)
	on(right, &"props/plate_food_b", 0.2, -0.3)
	on(left, &"props/plate", 0.2, 0.5)
	on(right, &"props/plate", -0.3, 0.9)
	for x: float in [5.6, 7.2, 8.8, 10.4]:
		place(&"furniture/chair_rustic", &"dining", x, 2.95, 90)
		place(&"furniture/chair_rustic", &"dining", x, 5.45, -90)
	shelf_loot(&"goblet_gold", &"dining", Wall.E, 5.4, 2.85)
	shelf_loot(&"mantel_clock", &"dining", Wall.N, 1.8, 2.20)
	loot(&"silver_jug", against(&"furniture/cabinet_medium", &"dining", Wall.N, 5.0))
	hide(&"wardrobe", &"dining", Wall.S, 12.8)
	hide(&"curtain", &"dining", Wall.N, 12.2)
	hide(&"curtain", &"dining", Wall.W, 2.6)
	torch(&"dining", Wall.S, 9.0)
	torch(&"dining", Wall.S, 4.4)
	shelf_loot(&"bust_marble", &"corridor", Wall.W, 2.0, 2.40)
	chandelier(&"dining", 8.0, 4.2)

	var desk := against(&"furniture/table_small", &"guard", Wall.N, 2.7)
	loot(&"coin_stack_small", desk)
	hide(&"chest", &"guard", Wall.W, 4.5)
	torch(&"guard", Wall.N, 2.9)
	against(&"furniture/bed_floor", &"dungeon", Wall.N, 2.6)
	jail(&"dungeon", 2.0, 5.2, -90)

	# Uzun koridorda sığınaklar aralıklıdır; ortadaki geniş geçit salona bakar.
	hide(&"wardrobe", &"corridor", Wall.N, 25.6)
	hide(&"curtain", &"corridor", Wall.E, 2.0)
	hide(&"wardrobe", &"corridor", Wall.S, 38.4)
	hide(&"chest", &"corridor", Wall.N, 5.0)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"corridor", Wall.S, 11.0))
	wall_loot(&"painting_landscape", &"corridor", Wall.S, 44.4, 2.25)
	against(&"furniture/armor_stand", &"corridor", Wall.S, 18.6)
	against(&"furniture/armor_stand", &"corridor", Wall.S, 25.4)
	against(&"furniture/cabinet_small", &"corridor", Wall.N, 35.4)
	against(&"props/banner_red", &"corridor", Wall.N, 10.0)
	against(&"props/banner_blue", &"corridor", Wall.S, 29.0)
	for x: float in [7.6, 17.4, 33.0, 43.0]:
		torch(&"corridor", Wall.N, x)

func _middle() -> void:
	against(&"furniture/armor_stand", &"armory", Wall.W, 2.0)
	against(&"furniture/armor_stand", &"armory", Wall.W, 5.8)
	shelf_loot(&"sword_jeweled", &"armory", Wall.W, 3.9, 2.65)
	against(&"furniture/box_small", &"armory", Wall.S, 5.0)
	against(&"props/sword_shield", &"armory", Wall.S, 5.1, 1.9)
	hide(&"wardrobe", &"armory", Wall.N, 2.4)
	floor_loot(&"suit_of_armor", &"armory", 11.1, 3.6, -90)
	loot(&"dagger", place(&"furniture/table_medium", &"armory", 5.4, 4.2))
	against(&"furniture/armor_stand", &"armory", Wall.N, 9.4)
	hide(&"chest", &"armory", Wall.S, 7.0)
	torch(&"armory", Wall.E, 2.0)
	torch(&"armory", Wall.S, 9.2)

	hide(&"bed", &"guest", Wall.S, 4.6)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.W, 5.4))
	hide(&"chest", &"guest", Wall.E, 3.7)
	place(&"furniture/rug_oval_a", &"guest", 4.4, 3.6)
	torch(&"guest", Wall.W, 3.9)

	# Dört sütun, ortada oturma köşesi; kapılardan bakan sahip salonun tamamını göremez.
	for x: float in [4.4, 15.6]:
		for z: float in [4.6, 11.4]:
			place(&"structure/pillar", &"hall", x, z)
			place(&"structure/pillar", &"hall", x, z, 0, STOREY - FLOOR_TOP)
	place(&"furniture/rug_rectangle_stripes_a", &"hall", 10.0, 8.0)
	var low := place(&"furniture/table_low", &"hall", 10.0, 8.0)
	loot(&"coin_stack_medium", low, 0.3, 0.3)
	place(&"furniture/couch", &"hall", 10.0, 5.5, 0)
	place(&"furniture/couch", &"hall", 10.0, 10.5, 180)
	place(&"furniture/armchair", &"hall", 13.2, 8.0, -90)
	place(&"decor/candelabra_floor", &"hall", 7.2, 6.0)
	fireplace(&"hall", Wall.N, 15.4)
	var cards := place(&"furniture/table_medium_tablecloth", &"hall", 4.4, 8.0)
	on(cards, &"props/candle_triple", 0.3, 0.2)
	on(cards, &"props/bottle_a_green", -0.4, -0.2)
	for side: float in [-1.0, 1.0]:
		place(&"furniture/chair_rustic", &"hall", 4.4 + side * 1.2, 8.0, 0.0 if side > 0 else 180.0)
	shelf_loot(&"crown", &"hall", Wall.S, 13.6, 2.85)
	floor_loot(&"grandfather_clock", &"hall", 0.9, 12.9, 90)
	wall_loot(&"painting_portrait", &"hall", Wall.E, 6.4, 2.40)
	wall_loot(&"painting_landscape", &"hall", Wall.W, 2.4, 2.25)
	hide(&"curtain", &"hall", Wall.S, 2.0)
	hide(&"curtain", &"hall", Wall.S, 10.2)
	hide(&"wardrobe", &"hall", Wall.E, 8.2)
	hide(&"wardrobe", &"hall", Wall.N, 2.0)
	chandelier(&"hall", 6.2, 8.0)
	chandelier(&"hall", 13.8, 8.0)
	for x: float in [4.4, 13.0]:
		torch(&"hall", Wall.N, x)
	shelf_loot(&"ring_box", &"hall", Wall.W, 14.6, 2.65)
	shelf_loot(&"necklace", &"hall", Wall.E, 10.4, 2.85)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 4.8)
	loot(&"globe", tall, 0.0, 0.0, 0)
	for x: float in [6.6, 8.4, 10.2]:
		against(&"furniture/bookcase_tall", &"library", Wall.N, x)
	var study := place(&"furniture/table_medium", &"library", 5.0, 4.4)
	on(study, &"props/candle_triple", 0.4)
	on(study, &"props/book_set", -0.4)
	place(&"furniture/armchair", &"library", 8.8, 4.4, 90)
	place(&"furniture/rug_rectangle_a", &"library", 9.0, 4.4, 90)
	hide(&"wardrobe", &"library", Wall.S, 5.0)
	hide(&"chest", &"library", Wall.E, 2.8)
	shelf_loot(&"figurine", &"library", Wall.S, 9.4, 2.65)
	torch(&"library", Wall.W, 4.0)
	torch(&"library", Wall.S, 7.2)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.E, 3.6))
	against(&"furniture/cabinet_small", &"bedroom", Wall.E, 5.6)
	shelf_loot(&"scepter", &"bedroom", Wall.N, 2.4, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.S, 5.4)
	place(&"furniture/rug_oval_a", &"bedroom", 3.6, 4.0)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.W, 10.0, 2.40)
	place(&"furniture/armchair", &"bedroom", 4.0, 8.2, 20)
	hide(&"curtain", &"bedroom", Wall.E, 8.8)
	torch(&"bedroom", Wall.E, 1.6)
	torch(&"bedroom", Wall.W, 8.2)

func _south() -> void:
	# Kedi hazine kapısının önünde uyur.
	hazard(&"cat", &"gallery", 10.2, 5.6, -90)
	wall_loot(&"painting_cat", &"gallery", Wall.S, 4.4, 2.20)
	wall_loot(&"painting_portrait", &"gallery", Wall.S, 7.4, 2.25)
	hide(&"curtain", &"gallery", Wall.E, 2.2)
	hide(&"wardrobe", &"gallery", Wall.N, 9.6)
	place(&"furniture/couch", &"gallery", 5.4, 3.0, 180)
	torch(&"gallery", Wall.S, 5.9)
	torch(&"gallery", Wall.N, 4.4)

	# Kedinin kendi odası: minderler, boş kâseler, bir de altından heykeli.
	place(&"furniture/rug_oval_a", &"cat_room", 6.4, 3.8)
	place(&"props/pillow_a", &"cat_room", 6.0, 3.7, 15, 0.16)
	place(&"props/pillow_b", &"cat_room", 6.8, 4.0, 70, 0.16)
	place(&"props/cat_bowl_empty", &"cat_room", 4.6, 3.2)
	place(&"props/cat_bowl_empty", &"cat_room", 4.9, 3.5)
	place(&"decor/toy_ball", &"cat_room", 8.6, 1.4)
	place(&"furniture/couch", &"cat_room", 10.0, 6.6, 180)
	on(against(&"furniture/cabinet_medium", &"cat_room", Wall.N, 5.4), &"props/fish", 0.2, 0.0, 0, 90)
	shelf_loot(&"statue_golden_cat", &"cat_room", Wall.E, 2.0, 2.65)
	hide(&"chest", &"cat_room", Wall.S, 3.2)
	hide(&"bed", &"cat_room", Wall.S, 7.4)
	torch(&"cat_room", Wall.N, 7.6)
	torch(&"cat_room", Wall.S, 5.2)

	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 4.0, 2.40)
	shelf_loot(&"crown", &"treasury", Wall.E, 6.2, 2.85)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 5.4, 2.65)
	hide(&"chest", &"treasury", Wall.S, 2.6)
	hide(&"wardrobe", &"treasury", Wall.E, 3.0)
	hide(&"curtain", &"treasury", Wall.W, 9.2)
	torch(&"treasury", Wall.S, 4.0)
	torch(&"treasury", Wall.E, 4.6)
	shelf_loot(&"chest_gold", &"treasury", Wall.W, 5.8, 2.65)
	shelf_loot(&"gold_bar", &"treasury", Wall.E, 9.6, 2.65)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"treasury", 4.2, 7.8))

	_garden()

	place(&"furniture/rug_rectangle_a", &"entrance", 6.0, 4.0, 90)
	for x: float in [3.2, 8.8]:
		against(&"furniture/armor_stand", &"entrance", Wall.S, x)
	loot(&"coin_pouch", against(&"furniture/table_small", &"entrance", Wall.N, 2.4))
	shelf_loot(&"mantel_clock", &"entrance", Wall.W, 2.6, 2.20)
	hide(&"wardrobe", &"entrance", Wall.E, 5.4)
	hide(&"chest", &"entrance", Wall.S, 10.4)
	torch(&"entrance", Wall.N, 3.6)
	torch(&"entrance", Wall.N, 8.6)

	getaway(&"courtyard", 18.0, 8.6)
	place(&"structure/well", &"courtyard", 8.0, 7.0)
	place(&"structure/tree", &"courtyard", 42.0, 7.6)
	place(&"structure/tree", &"courtyard", 3.0, 9.0, 70)
	place(&"structure/tree", &"courtyard", 48.4, 4.0, 150)
	for x: float in [27.0, 29.0, 31.0, 35.0, 37.0, 39.0]:
		place(&"structure/hedge", &"courtyard", x, 10.0)
		place(&"structure/hedge", &"courtyard", x, 5.0)
	place(&"furniture/barrel_large", &"courtyard", 6.4, 2.0)
	place(&"furniture/crates_stacked", &"courtyard", 31.0, 1.8)
	place(&"furniture/barrel_small_stack", &"courtyard", 28.4, 1.6)
	for x: float in [14.6, 21.4, 34.0]:
		torch(&"courtyard", Wall.N, x)

## Kış bahçesi: cam gibi yüksek, ortası kuyulu. Ağaçlar ve çitler salonla giriş arasında görünmeden geçirir.
func _garden() -> void:
	place(&"structure/well", &"conservatory", 6.0, 8.2, 90)
	place(&"structure/tree", &"conservatory", 2.6, 5.0, 90)
	place(&"structure/tree", &"conservatory", 9.4, 10.2, 90)
	place(&"structure/hedge", &"conservatory", 6.6, 4.6)
	place(&"structure/hedge", &"conservatory", 2.8, 11.4)
	place(&"structure/hedge", &"conservatory", 9.0, 5.4, 90)
	var tea := place(&"furniture/table_rustic_small", &"conservatory", 5.8, 13.2)
	loot(&"teapot_silver", tea)
	place(&"furniture/chair_rustic", &"conservatory", 4.7, 13.2, 180)
	place(&"furniture/chair_rustic", &"conservatory", 6.9, 13.2)
	shelf_loot(&"golden_mask", &"conservatory", Wall.N, 6.4, 2.85)
	shelf_loot(&"vase_tall", &"conservatory", Wall.W, 8.2, 2.65)
	hide(&"wardrobe", &"conservatory", Wall.N, 9.4)
	hide(&"curtain", &"conservatory", Wall.W, 11.4)
	hide(&"chest", &"conservatory", Wall.S, 8.6)
	chandelier(&"conservatory", 6.0, 8.0)
	torch(&"conservatory", Wall.N, 4.4)
	torch(&"conservatory", Wall.E, 9.6)
	torch(&"conservatory", Wall.S, 5.6)
