extends LevelLayout
## 3. gün: Saat Kulesi. Üç katlı makine boşluğunun çevresinde halka halka odalar.
## Çan en tepede; kırık korkuluklardan aşağı atlayarak hızlı kaçılır. En üstte de halka kapanır:
## batı balkonunun merdiveni, üst yol, çan odası ve galerinin merdiveni.

## Dişlilerin diş dibi yarıçapı ve diş boyu (`assets/_build/castle_02_03.py`).
const GEAR_RADIUS: Dictionary[StringName, float] = { &"large": 1.0, &"medium": 0.6, &"small": 0.34 }
const GEAR_TOOTH := 0.13

func _define() -> void:
	title = "Saat Kulesi"
	inner_walls = [&"structure/wall", &"structure/wall_scaffold", &"structure/wall"]
	room("K", &"kitchen", "Mutfak", TILE)
	room("E", &"workshop", "Dişli Atölyesi", DARK_WOOD)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("A", &"storage", "Yağ Deposu", TILE)
	room("Q", &"coal", "Kömürlük", DIRT)
	room("M", &"machine", "Makine Boşluğu", TILE)
	room("B", &"library", "Çizim Odası", DARK_WOOD)
	room("W", &"archive", "Arşiv", DARK_WOOD)
	room("V", &"guest", "Misafir Odası")
	room("H", &"hall", "Giriş Holü")
	room("P", &"pantry", "Kiler", TILE)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("C", &"passage", "Guguk Geçidi", DARK_WOOD)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("L", &"west", "Batı Balkonu")
	room("R", &"east", "Doğu Balkonu")
	room("S", &"study", "Çırak Odası")
	room("N", &"gallery", "Saat Galerisi", DARK_WOOD)
	room("U", &"parts", "Yedek Parça Odası", TILE)
	room("X", &"hourglass", "Kum Saati Odası")
	room("I", &"walk", "Üst Yol", DARK_WOOD)
	room("Z", &"belfry", "Çan Odası", DARK_WOOD)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"KKKEEEEGGGJ",
		"KKKEEEEGGGJ",
		"AAMMMMMMMBB",
		"AAMMMMMMMBB",
		"QQMMMMMMMWW",
		"QQMMMMMMMWW",
		"VVHHHHHHHPP",
		"VVHHHHHHHPP",
		"YYYYYYYYYYY",
		"YYYYYYYYYYY",
		"YYYYYYYYYYY",
	])
	floor_plan(1, [
		"OOOCCCCCTTT",
		"OOOCCCCCTTT",
		"LLmmmmmmmRR",
		"LLmmmmmmmRR",
		"LLmmmmmmmRR",
		"LLmmmmmmmRR",
		"SSNNNNNNNUU",
		"SSNNNNNNNUU",
	])
	floor_plan(2, [
		"XXXc....ttt",
		"XXXc....ttt",
		"IImmmmmmm..",
		"IImmmmmmm..",
		"lImmmmmmm..",
		"lImmmmmmm..",
		"IInnZZZZZ..",
		"IIZZZZZZZ..",
	])
	_passages()
	_ground()
	_machine()
	_upper()
	_top()
	_outside()
	_decor()
	safe(&"treasury", Wall.E, 4.0)
	patrol([&"bedroom", &"passage", &"treasury", &"east", &"machine", &"library", &"archive", &"pantry", &"hall",
		&"guest", &"coal", &"storage", &"kitchen", &"workshop", &"guard", &"west", &"hourglass", &"walk", &"belfry",
		&"gallery", &"study", &"parts"])

func _passages() -> void:
	stairs_up(&"machine", Vector2i(7, 2), Vector2i.RIGHT)
	stairs_up(&"machine", Vector2i(3, 5), Vector2i.LEFT)
	stairs_up(&"gallery", Vector2i(2, 6), Vector2i.RIGHT)
	stairs_up(&"west", Vector2i(0, 5), Vector2i.UP)
	door(&"kitchen", &"workshop", 0)
	door(&"kitchen", &"storage", 0)
	wide(&"workshop", &"machine", 1)
	door(&"workshop", &"guard", 1)
	door(&"guard", &"library")
	cell_door(&"guard", &"dungeon", 0)
	door(&"storage", &"machine", 0)
	door(&"storage", &"coal", 1)
	door(&"coal", &"machine", 0)
	door(&"coal", &"guest", 1)
	door(&"library", &"machine", 1)
	door(&"library", &"archive", 1)
	door(&"archive", &"machine", 1)
	door(&"archive", &"pantry", 1)
	door(&"guest", &"hall", 0)
	door(&"pantry", &"hall", 1)
	wide(&"hall", &"machine", 3)
	wide(&"hall", &"courtyard", 3)
	crawl(&"guest", &"courtyard", 0)
	# Üst kat: balkonlar makine boşluğunu çevreler.
	door(&"bedroom", &"passage", 1)
	door(&"bedroom", &"west", 0)
	door(&"treasury", &"passage", 0)
	door(&"treasury", &"east", 1)
	door(&"study", &"west", 1)
	door(&"study", &"gallery", 0)
	door(&"parts", &"gallery", 0)
	door(&"parts", &"east", 1)
	# En üst: üst yol, çan odasıyla kum saati odasını bağlar.
	door(&"walk", &"hourglass", 1)
	door(&"walk", &"belfry")
	for id: StringName in [&"passage", &"west", &"east", &"gallery", &"belfry", &"walk"]:
		rail(id, &"machine")
	rail(&"walk", &"west")
	rail(&"walk", &"gallery")
	rail(&"belfry", &"gallery")
	rail(&"hourglass", &"passage")
	rail_break(&"hourglass", &"passage", 1)
	rail_break(&"belfry", &"gallery", 1)
	rail_break(&"gallery", &"machine", 4)

func _ground() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.4)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.4)
	loot(&"teapot_silver", counter, 0.3)
	on(counter, &"props/plate_stack", -0.5)
	on(place(&"furniture/table_medium", &"kitchen", 6.4, 4.4), &"props/plate_food_a")
	shelf_loot(&"goblet_gold", &"kitchen", Wall.N, 8.4, 2.40)
	hide(&"wardrobe", &"kitchen", Wall.S, 6.0)
	torch(&"kitchen", Wall.S, 9.0)

	var bench := against(&"furniture/table_long", &"workshop", Wall.N, 4.4)
	on(bench, &"props/lantern", -0.3, -0.6)
	shelf_loot(&"mantel_clock", &"workshop", Wall.N, 9.4, 2.65)
	shelf_loot(&"ring_box", &"workshop", Wall.W, 5.4, 2.20)
	against(&"furniture/crates_stacked", &"workshop", Wall.N, 7.0)
	hide(&"chest", &"workshop", Wall.S, 9.2)
	hide(&"wardrobe", &"workshop", Wall.S, 2.6)
	loot(&"figurine", place(&"furniture/table_medium_long", &"workshop", 11.6, 3.6, 90), 0.4, 0.4)
	torch(&"workshop", Wall.E, 2.6)
	torch(&"workshop", Wall.W, 3.9)

	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 2.0))
	shelf_loot(&"helmet_knight", &"guard", Wall.N, 5.6, 2.40)
	hide(&"wardrobe", &"guard", Wall.S, 3.2)
	floor_loot(&"suit_of_armor", &"guard", 8.2, 0.9)
	against(&"furniture/armor_stand", &"guard", Wall.N, 10.0)
	torch(&"guard", Wall.N, 4.0)
	torch(&"guard", Wall.S, 6.6)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 4.4, -90)

	against(&"furniture/barrel_large", &"storage", Wall.W, 5.0)
	against(&"furniture/keg", &"storage", Wall.N, 4.6)
	shelf_loot(&"candelabra_silver", &"storage", Wall.E, 5.4, 2.20)
	hide(&"chest", &"storage", Wall.S, 2.8)
	torch(&"storage", Wall.W, 3.4)

	# Kömürlük: kazanın yakıtı. Kurumun içinde parlayan bir şey unutulmuş.
	against(&"furniture/box_large", &"coal", Wall.W, 2.0)
	against(&"furniture/crates_stacked", &"coal", Wall.W, 5.6)
	loot(&"coin_pouch", against(&"furniture/barrel_small", &"coal", Wall.S, 3.4))
	shelf_loot(&"silver_jug", &"coal", Wall.E, 5.2, 2.40)
	hide(&"wardrobe", &"coal", Wall.N, 3.2)
	torch(&"coal", Wall.W, 3.7)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.E, 3.4)
	loot(&"globe", tall)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 4.6, 4.0), 0.4)
	place(&"decor/easel", &"library", 5.4, 1.6, 20)
	hide(&"wardrobe", &"library", Wall.W, 2.8)
	torch(&"library", Wall.S, 3.6)

	for z: float in [2.2, 4.0]:
		against(&"furniture/bookcase_tall", &"archive", Wall.E, z)
	against(&"furniture/bookcase_tall", &"archive", Wall.N, 2.4)
	on(place(&"furniture/table_small", &"archive", 3.8, 4.2), &"props/book_set")
	wall_loot(&"painting_landscape", &"archive", Wall.W, 3.0, 2.25)
	hide(&"chest", &"archive", Wall.S, 4.0)
	torch(&"archive", Wall.E, 5.7)

	hide(&"bed", &"guest", Wall.W, 4.0)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.S, 5.6))
	wall_loot(&"painting_cat", &"guest", Wall.N, 3.4, 2.25)
	torch(&"guest", Wall.S, 4.0)

	place(&"furniture/rug_rectangle_a", &"hall", 14.0, 4.0, 90)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"hall", Wall.N, 6.4))
	floor_loot(&"grandfather_clock", &"hall", 24.6, 0.8)
	wall_loot(&"painting_portrait", &"hall", Wall.S, 20.0, 2.40)
	place(&"furniture/couch", &"hall", 6.8, 4.4, 90)
	hide(&"curtain", &"hall", Wall.S, 4.4)
	hide(&"curtain", &"hall", Wall.S, 23.6)
	hide(&"wardrobe", &"hall", Wall.N, 3.6)
	torch(&"hall", Wall.N, 8.4)
	torch(&"hall", Wall.N, 16.8)
	torch(&"hall", Wall.N, 22.4)
	var guard_bird := wall_hazard(&"cuckoo", &"hall", Wall.N, 18.4, CastleTuning.HIGH_REACH)
	guard_bird.zone = area(&"hall", 12.0, 0.5, 4.0, 3.0)
	switch(guard_bird, &"hall", Wall.N, 18.4)

	against(&"furniture/shelves", &"pantry", Wall.E, 3.0)
	against(&"furniture/crates_stacked", &"pantry", Wall.E, 6.4)
	shelf_loot(&"jewel_egg", &"pantry", Wall.S, 3.6, 2.65)
	hide(&"chest", &"pantry", Wall.W, 3.4)
	torch(&"pantry", Wall.S, 2.3)

func _machine() -> void:
	# Üç kat boyunca yükselen dört direk makineyi taşır.
	for at: Vector2 in [Vector2(9.6, 5.8), Vector2(18.4, 5.8), Vector2(9.6, 10.4), Vector2(18.4, 10.4)]:
		for level in 3:
			place(&"structure/pillar", &"machine", at.x, at.y, 0, level * STOREY)
	place(&"furniture/crates_stacked", &"machine", 14.0, 8.0)
	place(&"decor/clockwork_box", &"machine", 14.0, 6.2, 180)
	against(&"furniture/barrel_large", &"machine", Wall.S, 17.6)
	against(&"furniture/barrel_large", &"machine", Wall.E, 9.6)
	hide(&"chest", &"machine", Wall.N, 13.4)
	hide(&"wardrobe", &"machine", Wall.S, 20.6)
	hide(&"wardrobe", &"machine", Wall.W, 6.6)
	loot(&"coin_stack_small", against(&"furniture/barrel_small", &"machine", Wall.W, 5.0))
	shelf_loot(&"gem_sapphire", &"machine", Wall.E, 11.8, 2.85)
	torch(&"machine", Wall.W, 8.2)
	torch(&"machine", Wall.E, 8.2)
	torch(&"machine", Wall.S, 11.4)

func _upper() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.6))
	against(&"furniture/cabinet_small", &"bedroom", Wall.N, 5.4)
	shelf_loot(&"crown", &"bedroom", Wall.N, 9.0, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.S, 6.4)
	place(&"furniture/rug_oval_a", &"bedroom", 6.0, 4.2)
	torch(&"bedroom", Wall.N, 3.6)

	hazard_area(&"creaky_floor", &"passage", Rect2(4.4, 0.6, 10.8, 6.6))
	var bird := wall_hazard(&"cuckoo", &"passage", Wall.E, 4.0, CastleTuning.HIGH_REACH)
	bird.zone = area(&"passage", 16.0, 0.5, 3.5, 5.0)
	switch(bird, &"passage", Wall.E, 4.0)
	floor_loot(&"grandfather_clock", &"passage", 10.0, 0.8)
	shelf_loot(&"goblet_gold", &"passage", Wall.N, 6.4, 2.40)
	hide(&"curtain", &"passage", Wall.N, 13.0)
	torch(&"passage", Wall.W, 3.6)
	torch(&"passage", Wall.N, 15.6)

	shelf_loot(&"scepter", &"treasury", Wall.N, 4.0, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 6.0, 2.40)
	shelf_loot(&"sword_jeweled", &"treasury", Wall.E, 5.4, 2.85)
	hide(&"chest", &"treasury", Wall.S, 3.0)
	torch(&"treasury", Wall.N, 7.6)
	shelf_loot(&"mantel_clock", &"treasury", Wall.E, 2.0, 2.85)
	shelf_loot(&"necklace", &"treasury", Wall.S, 6.0, 2.85)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 10.0, 2.65)
	shelf_loot(&"bust_marble", &"treasury", Wall.N, 1.6, 2.65)
	shelf_loot(&"coin_stack_large", &"treasury", Wall.W, 5.8, 2.65)

	hide(&"curtain", &"west", Wall.W, 5.4)
	shelf_loot(&"globe", &"west", Wall.W, 2.6, 2.20)
	torch(&"west", Wall.W, 7.4)
	hide(&"curtain", &"east", Wall.E, 6.4)
	hide(&"wardrobe", &"east", Wall.E, 12.8)
	shelf_loot(&"vase_porcelain", &"east", Wall.E, 9.6, 2.40)
	torch(&"east", Wall.E, 4.2)
	torch(&"east", Wall.E, 11.2)

	hide(&"bed", &"study", Wall.S, 2.6)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"study", Wall.S, 5.0))
	wall_loot(&"painting_portrait", &"study", Wall.W, 3.0, 2.25)
	torch(&"study", Wall.S, 6.6)

	# Kadranın arkası; ortadaki kırık korkuluktan makineye atlanır.
	hazard_area(&"creaky_floor", &"gallery", Rect2(9.4, 0.6, 12.0, 3.0))
	hide(&"wardrobe", &"gallery", Wall.E, 6.4)
	hide(&"curtain", &"gallery", Wall.S, 7.0)
	wall_loot(&"painting_landscape", &"gallery", Wall.S, 21.0, 2.30)
	place(&"furniture/couch", &"gallery", 15.0, 5.4, 180)
	torch(&"gallery", Wall.S, 17.4)
	torch(&"gallery", Wall.S, 4.4)
	shelf_loot(&"goblet_gold", &"gallery", Wall.S, 10.4, 2.40)

	against(&"furniture/shelves", &"parts", Wall.E, 3.4)
	against(&"furniture/box_large", &"parts", Wall.S, 6.4)
	shelf_loot(&"mantel_clock", &"parts", Wall.S, 2.6, 2.40)
	hide(&"chest", &"parts", Wall.E, 5.2)
	torch(&"parts", Wall.S, 4.0)

## En üst kat: çan, kulenin çevresini dolanan yol ve kum saatlerinin odası.
func _top() -> void:
	hazard(&"clock_gong", &"belfry", 19.0, 3.6)
	place(&"obstacles/bell_great", &"belfry", 19.0, 3.6)
	shelf_loot(&"crown", &"belfry", Wall.E, 4.0, 2.85)
	against(&"furniture/box_small", &"belfry", Wall.S, 25.0)
	hide(&"curtain", &"belfry", Wall.S, 20.0)
	hide(&"chest", &"belfry", Wall.S, 5.0)
	torch(&"belfry", Wall.E, 6.2)
	torch(&"belfry", Wall.S, 7.0)
	place(&"decor/clockwork_box", &"belfry", 11.6, 3.8, 20)
	place(&"furniture/trunk_medium_a", &"belfry", 13.2, 4.4, -30)

	hide(&"wardrobe", &"walk", Wall.W, 18.6)
	shelf_loot(&"figurine", &"walk", Wall.W, 21.4, 2.40)
	on(against(&"furniture/table_small", &"walk", Wall.W, 5.4), &"props/lantern")
	torch(&"walk", Wall.W, 3.0)
	torch(&"walk", Wall.S, 4.0)

	against(&"decor/clockwork_box", &"hourglass", Wall.W, 4.0)
	loot(&"spice_box", place(&"furniture/table_medium", &"hourglass", 6.2, 3.6), 0.3)
	shelf_loot(&"jewelry_box", &"hourglass", Wall.N, 9.4, 2.65)
	shelf_loot(&"golden_mask", &"hourglass", Wall.N, 2.6, 2.40)
	hide(&"wardrobe", &"hourglass", Wall.S, 9.6)
	hide(&"chest", &"hourglass", Wall.N, 5.0)
	torch(&"hourglass", Wall.N, 7.2)

func _outside() -> void:
	getaway(&"courtyard", 22.0, 8.8)
	place(&"structure/tree", &"courtyard", 5.0, 8.0)
	place(&"structure/tree", &"courtyard", 39.6, 4.0, 60)
	place(&"structure/tree", &"courtyard", 33.0, 9.4, 140)
	place(&"structure/well", &"courtyard", 11.0, 7.0)
	place(&"furniture/crates_stacked", &"courtyard", 37.0, 9.6)
	for x: float in [27.0, 29.0]:
		place(&"structure/hedge", &"courtyard", x, 4.4)
	torch(&"courtyard", Wall.N, 18.8)
	torch(&"courtyard", Wall.N, 25.2)
	torch(&"courtyard", Wall.N, 35.0)

## Kulenin makinesi: birbirine değen dişliler, büyük kadran ve boşluğa sarkan sarkaç.
func _decor() -> void:
	hang(&"decor/clock_face_large", &"machine", Wall.N, 14.0, 10.0)
	hang(&"decor/pendulum_great", &"machine", Wall.N, 14.0, 8.35)
	_gears(&"machine", Wall.N, 21.8, 10.2, &"large", { &"medium": -20.0, &"small": 50.0 })
	_gears(&"machine", Wall.N, 6.2, 9.6, &"large", { &"medium": 200.0, &"small": 110.0 })
	against(&"decor/clockwork_box", &"machine", Wall.N, 6.6)
	against(&"decor/clockwork_box", &"machine", Wall.N, 16.6)

	against(&"decor/clockwork_box", &"workshop", Wall.S, 11.6)
	_gears(&"workshop", Wall.S, 11.7, 2.7, &"medium", { &"small": 20.0 })
	against(&"decor/clockwork_box", &"parts", Wall.W, 4.0)
	_gears(&"parts", Wall.N, 3.2, 2.2, &"medium", { &"small": 30.0 })

	# Kulenin dış yüzündeki kadran ve çan odasında, tam arkasındaki dişliler.
	hang(&"decor/clock_face_large", &"courtyard", Wall.N, 22.0, 10.0)
	_gears(&"belfry", Wall.S, 14.2, 2.4, &"large", { &"medium": -15.0, &"small": 40.0 })
	_gears(&"walk", Wall.W, 14.0, 2.0, &"medium", { &"small": 20.0 })

## Duvarda dişleri birbirine geçen dişliler. Her dişli öncekine, verilen yönden (derece) dokunur.
func _gears(id: StringName, side: Wall, along: float, y: float, first: StringName, rest: Dictionary[StringName, float]) -> void:
	var at := Vector2(along, y)
	var size := first
	hang(StringName("decor/gear_%s" % size), id, side, at.x, at.y)
	for next in rest:
		at += Vector2.from_angle(deg_to_rad(rest[next])) * (GEAR_RADIUS[size] + GEAR_RADIUS[next] + GEAR_TOOTH)
		size = next
		hang(StringName("decor/gear_%s" % size), id, side, at.x, at.y)
