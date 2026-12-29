extends LevelLayout
## 1. gün: Miskin Kedi Şatosu. Öğrenme şatosu; tek kat, tek engel.
## Salon ortada, servis koridoru arkada: ikisi birlikte bir halka yapar, kaçan çıkmaza girmez.
## Hazineye üç yol vardır: kediyi kaçırmak, kediyi oyalamak, sahibin yatak odasından sürünmek.

func _define() -> void:
	title = "Miskin Kedi Şatosu"
	room("P", &"pantry", "Kiler", TILE)
	room("K", &"kitchen", "Mutfak", TILE)
	room("D", &"dining", "Yemek Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("C", &"corridor", "Servis Koridoru", DARK_WOOD)
	room("A", &"armory", "Silah Odası", TILE)
	room("U", &"guest", "Misafir Odası")
	room("H", &"hall", "Büyük Salon")
	room("L", &"library", "Kütüphane", DARK_WOOD)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("V", &"gallery", "Galeri")
	room("T", &"treasury", "Hazine Odası", TILE)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"PPKKKDDDGJ",
		"PPKKKDDDGJ",
		"CCCCCCCCCC",
		"AAHHHHLLOO",
		"AAHHHHLLOO",
		"UUHHHHVVTT",
		"UUHHHHVVTT",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
	])
	floor_plan(1, [
		".....ddd..",
		".....ddd..",
		"..........",
		"..hhhh....",
		"..hhhh....",
		"..hhhh..tt",
		"..hhhh..tt",
	])
	_passages()
	_north()
	_middle()
	_south()
	patrol([&"bedroom", &"library", &"gallery", &"treasury", &"hall", &"guest", &"armory",
		&"corridor", &"pantry", &"kitchen", &"dining", &"guard"])

func _passages() -> void:
	door(&"pantry", &"corridor", 1)
	door(&"kitchen", &"corridor", 1)
	wide(&"dining", &"corridor", 0)
	door(&"guard", &"corridor")
	door(&"pantry", &"kitchen", 1)
	door(&"kitchen", &"dining", 1)
	door(&"dining", &"guard", 0)
	cell_door(&"guard", &"dungeon", 1)
	door(&"armory", &"corridor", 1)
	wide(&"hall", &"corridor", 1)
	door(&"library", &"corridor", 0)
	door(&"bedroom", &"corridor", 1)
	door(&"armory", &"hall", 1)
	door(&"guest", &"armory", 0)
	door(&"guest", &"hall", 1)
	door(&"library", &"hall", 0)
	wide(&"gallery", &"hall", 1)
	door(&"library", &"gallery", 0)
	# Sahip bu yarıktan sığmaz: yüksek odalara koridordan dolaşır, dev olan boyunu verip saklanacak zaman bulur.
	gap(&"bedroom", &"library", 1)
	door(&"treasury", &"gallery", 0)
	wide(&"hall", &"courtyard", 1)
	crawl(&"bedroom", &"treasury", 0)
	crawl(&"guest", &"courtyard", 0)

func _north() -> void:
	var shelves := against(&"furniture/shelves", &"pantry", Wall.N, 3.0)
	on(shelves, &"props/cheese", 0.3)
	loot(&"teapot_silver", shelves, -0.3)
	against(&"furniture/keg", &"pantry", Wall.W, 4.4)
	against(&"furniture/barrel_small_stack", &"pantry", Wall.W, 6.2)
	shelf_loot(&"goblet_gold", &"pantry", Wall.E, 3.2, 2.40)
	hide(&"chest", &"pantry", Wall.N, 5.6)
	torch(&"pantry", Wall.S, 3.2)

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
	torch(&"kitchen", Wall.S, 2.8)
	torch(&"kitchen", Wall.S, 9.4)

	fireplace(&"dining", Wall.N, 6.0)
	var left := place(&"furniture/table_long_tablecloth", &"dining", 4.4, 4.2, 90)
	var right := place(&"furniture/table_long_tablecloth", &"dining", 7.6, 4.2, 90)
	loot(&"candelabra_silver", left, 0.0, -1.2)
	on(right, &"props/plate_food_b", 0.2, -0.3)
	on(left, &"props/plate", 0.2, 0.5)
	for x: float in [3.6, 5.2, 6.8, 8.4]:
		place(&"furniture/chair_rustic", &"dining", x, 2.95, 90)
	shelf_loot(&"goblet_gold", &"dining", Wall.N, 2.4, 2.85)
	shelf_loot(&"mantel_clock", &"dining", Wall.E, 5.4, 2.20)
	hide(&"wardrobe", &"dining", Wall.S, 10.0)
	hide(&"curtain", &"dining", Wall.N, 9.4)
	hide(&"wardrobe", &"dining", Wall.W, 2.2)
	torch(&"dining", Wall.S, 7.8)
	shelf_loot(&"bust_marble", &"dining", Wall.S, 6.0, 2.65)

	var desk := against(&"furniture/table_small", &"guard", Wall.N, 2.7)
	loot(&"coin_stack_small", desk)
	hide(&"chest", &"guard", Wall.W, 4.5)
	torch(&"guard", Wall.N, 2.9)
	against(&"furniture/bed_floor", &"dungeon", Wall.N, 2.6)
	jail(&"dungeon", 2.0, 5.2, -90)

	hide(&"wardrobe", &"corridor", Wall.N, 26.0)
	hide(&"curtain", &"corridor", Wall.E, 2.0)
	shelf_loot(&"bust_marble", &"corridor", Wall.W, 2.0, 2.40)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"corridor", Wall.S, 10.0))
	against(&"props/banner_red", &"corridor", Wall.N, 10.0)
	against(&"props/banner_blue", &"corridor", Wall.S, 22.0)
	for x: float in [3.0, 17.4, 30.0]:
		torch(&"corridor", Wall.N, x)

func _middle() -> void:
	against(&"furniture/armor_stand", &"armory", Wall.W, 2.0)
	against(&"furniture/armor_stand", &"armory", Wall.W, 5.8)
	shelf_loot(&"sword_jeweled", &"armory", Wall.W, 3.9, 2.65)
	against(&"furniture/box_small", &"armory", Wall.S, 4.2)
	against(&"props/sword_shield", &"armory", Wall.S, 4.3, 1.9)
	hide(&"wardrobe", &"armory", Wall.N, 2.4)
	torch(&"armory", Wall.E, 2.4)

	hide(&"bed", &"guest", Wall.S, 4.6)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.W, 5.2))
	shelf_loot(&"mantel_clock", &"guest", Wall.N, 6.0, 2.20)
	hide(&"chest", &"guest", Wall.W, 3.4)
	place(&"furniture/rug_oval_a", &"guest", 4.4, 3.4)
	torch(&"guest", Wall.E, 3.0)

	# İki sıra sütun, ortada oturma köşesi; kapılardan bakan sahip salonun tamamını göremez.
	for x: float in [4.0, 12.0]:
		for z: float in [4.6, 11.4]:
			place(&"structure/pillar", &"hall", x, z)
			place(&"structure/pillar", &"hall", x, z, 0, STOREY - FLOOR_TOP)
	place(&"furniture/rug_rectangle_stripes_a", &"hall", 8.0, 8.0)
	var low := place(&"furniture/table_low", &"hall", 8.0, 8.0)
	loot(&"coin_stack_medium", low, 0.3, 0.3)
	place(&"furniture/couch", &"hall", 8.0, 5.5, 0)
	place(&"furniture/couch", &"hall", 8.0, 10.5, 180)
	fireplace(&"hall", Wall.N, 11.2)
	shelf_loot(&"crown", &"hall", Wall.S, 13.0, 2.85)
	floor_loot(&"grandfather_clock", &"hall", 0.9, 11.6, 90)
	wall_loot(&"painting_portrait", &"hall", Wall.E, 6.6, 2.40)
	wall_loot(&"painting_landscape", &"hall", Wall.W, 2.0, 2.25)
	hide(&"curtain", &"hall", Wall.S, 3.0)
	hide(&"curtain", &"hall", Wall.S, 11.0)
	hide(&"wardrobe", &"hall", Wall.E, 8.2)
	chandelier(&"hall", 8.0, 8.0)
	for x: float in [2.6, 9.0]:
		torch(&"hall", Wall.N, x)
	shelf_loot(&"helmet_knight", &"hall", Wall.N, 14.0, 2.40)
	shelf_loot(&"ring_box", &"hall", Wall.W, 10.0, 2.65)
	shelf_loot(&"necklace", &"hall", Wall.E, 10.0, 2.85)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 4.8)
	loot(&"globe", tall, 0.0, 0.0, 0)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 6.6)
	var study := place(&"furniture/table_medium", &"library", 4.6, 4.4)
	on(study, &"props/candle_triple", 0.4)
	loot(&"coin_stack_small", study, -0.4)
	hide(&"wardrobe", &"library", Wall.S, 4.6)
	hide(&"chest", &"library", Wall.E, 2.8)
	shelf_loot(&"globe", &"library", Wall.W, 5.6, 2.20)
	torch(&"library", Wall.W, 4.0)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.E, 3.6))
	against(&"furniture/cabinet_small", &"bedroom", Wall.E, 5.6)
	shelf_loot(&"scepter", &"bedroom", Wall.N, 2.4, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.S, 5.4)
	place(&"furniture/rug_oval_a", &"bedroom", 3.6, 4.0)
	torch(&"bedroom", Wall.E, 1.6)

func _south() -> void:
	# Kedi hazine kapısının önünde uyur.
	hazard(&"cat", &"gallery", 6.2, 2.4, -90)
	wall_loot(&"painting_cat", &"gallery", Wall.S, 2.4, 2.20)
	wall_loot(&"painting_portrait", &"gallery", Wall.S, 4.6, 2.25)
	hide(&"curtain", &"gallery", Wall.E, 6.0)
	torch(&"gallery", Wall.S, 5.8)
	torch(&"gallery", Wall.N, 4.4)

	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 4.0, 2.40)
	shelf_loot(&"crown", &"treasury", Wall.E, 6.2, 2.85)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 5.4, 2.65)
	hide(&"chest", &"treasury", Wall.S, 2.6)
	hide(&"wardrobe", &"treasury", Wall.E, 3.0)
	torch(&"treasury", Wall.S, 4.2)
	shelf_loot(&"candelabra_silver", &"treasury", Wall.N, 6.2, 2.20)
	shelf_loot(&"chest_gold", &"treasury", Wall.W, 5.8, 2.65)

	getaway(&"courtyard", 18.0, 8.6)
	place(&"structure/well", &"courtyard", 8.0, 7.0)
	place(&"structure/tree", &"courtyard", 33.0, 7.6)
	place(&"structure/tree", &"courtyard", 3.0, 9.0, 70)
	for x: float in [25.0, 27.0, 29.0]:
		place(&"structure/hedge", &"courtyard", x, 10.0)
	place(&"furniture/barrel_large", &"courtyard", 6.4, 2.0)
	place(&"furniture/crates_stacked", &"courtyard", 29.0, 2.2)
	place(&"furniture/barrel_small_stack", &"courtyard", 26.4, 1.6)
	for x: float in [12.0, 20.0]:
		torch(&"courtyard", Wall.N, x)
