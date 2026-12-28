extends LevelLayout
## 3. gün: Saat Kulesi. Üç katlı makine boşluğunun çevresinde halka halka odalar.
## Çan en tepede; kırık korkuluklardan aşağı atlayarak hızlı kaçılır.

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
	room("M", &"machine", "Makine Boşluğu", TILE)
	room("B", &"library", "Çizim Odası", DARK_WOOD)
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
	room("Z", &"belfry", "Çan Odası", DARK_WOOD)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"KKKEEEGGJ",
		"KKKEEEGGJ",
		"AAMMMMMBB",
		"AAMMMMMBB",
		"AAMMMMMBB",
		"VVHHHHHPP",
		"VVHHHHHPP",
		"YYYYYYYYY",
		"YYYYYYYYY",
		"YYYYYYYYY",
	])
	floor_plan(1, [
		"OOOCCCTTT",
		"OOOCCCTTT",
		"LLmmmmmRR",
		"LLmmmmmRR",
		"LLmmmmmRR",
		"SSNNNNNUU",
		"SSNNNNNUU",
	])
	floor_plan(2, [
		"......ttt",
		"......ttt",
		"..mmmmm..",
		"..mmmmm..",
		"..mmmmm..",
		"..nnZZZ..",
		"..nnZZZ..",
	])
	_passages()
	_ground()
	_machine()
	_upper()
	_outside()
	_decor()
	patrol([&"bedroom", &"passage", &"treasury", &"east", &"machine", &"library", &"pantry", &"hall",
		&"guest", &"storage", &"kitchen", &"workshop", &"guard", &"west", &"study", &"gallery", &"belfry", &"parts"])

func _passages() -> void:
	stairs_up(&"machine", Vector2i(5, 2), Vector2i.RIGHT)
	stairs_up(&"machine", Vector2i(3, 4), Vector2i.LEFT)
	stairs_up(&"gallery", Vector2i(2, 6), Vector2i.RIGHT)
	door(&"kitchen", &"workshop", 0)
	door(&"kitchen", &"storage", 0)
	wide(&"workshop", &"machine", 0)
	door(&"workshop", &"guard", 1)
	door(&"guard", &"library")
	cell_door(&"guard", &"dungeon", 0)
	door(&"storage", &"machine", 0)
	door(&"storage", &"guest", 1)
	door(&"library", &"machine", 2)
	door(&"library", &"pantry", 1)
	door(&"guest", &"hall", 0)
	door(&"pantry", &"hall", 1)
	wide(&"hall", &"machine", 2)
	wide(&"hall", &"courtyard", 2)
	crawl(&"guest", &"courtyard", 0)
	# Üst kat: balkonlar makine boşluğunu çevreler.
	door(&"bedroom", &"passage", 1)
	door(&"bedroom", &"west", 0)
	door(&"treasury", &"passage", 0)
	door(&"treasury", &"east", 1)
	door(&"study", &"west", 0)
	door(&"study", &"gallery", 0)
	door(&"parts", &"gallery", 0)
	door(&"parts", &"east", 1)
	for id: StringName in [&"passage", &"west", &"east", &"gallery", &"belfry"]:
		rail(id, &"machine")
	rail(&"belfry", &"gallery")
	rail_break(&"belfry", &"gallery", 0)
	rail_break(&"gallery", &"machine", 3)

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
	hide(&"chest", &"workshop", Wall.S, 7.6)
	torch(&"workshop", Wall.E, 2.6)

	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 2.0))
	shelf_loot(&"helmet_knight", &"guard", Wall.N, 5.6, 2.40)
	hide(&"wardrobe", &"guard", Wall.S, 3.2)
	torch(&"guard", Wall.N, 4.0)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 4.4, -90)

	against(&"furniture/barrel_large", &"storage", Wall.W, 5.0)
	against(&"furniture/barrel_small_stack", &"storage", Wall.W, 7.2)
	against(&"furniture/keg", &"storage", Wall.W, 9.6)
	shelf_loot(&"candelabra_silver", &"storage", Wall.E, 7.6, 2.20)
	hide(&"chest", &"storage", Wall.E, 5.0)
	torch(&"storage", Wall.E, 9.6)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.E, 3.6)
	loot(&"globe", tall)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 4.2, 6.0), 0.4)
	wall_loot(&"painting_landscape", &"library", Wall.E, 8.0, 2.25)
	hide(&"wardrobe", &"library", Wall.W, 6.6)
	torch(&"library", Wall.W, 4.6)

	hide(&"bed", &"guest", Wall.W, 4.0)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.S, 5.6))
	wall_loot(&"painting_cat", &"guest", Wall.N, 3.4, 2.25)
	torch(&"guest", Wall.S, 4.0)

	place(&"furniture/rug_rectangle_a", &"hall", 10.0, 4.0, 90)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"hall", Wall.N, 5.4))
	floor_loot(&"grandfather_clock", &"hall", 17.6, 0.8)
	wall_loot(&"painting_portrait", &"hall", Wall.S, 15.6, 2.40)
	hide(&"curtain", &"hall", Wall.S, 4.0)
	torch(&"hall", Wall.N, 7.2)
	torch(&"hall", Wall.N, 12.8)
	var guard_bird := wall_hazard(&"cuckoo", &"hall", Wall.N, 14.4, CastleTuning.HIGH_REACH)
	guard_bird.zone = area(&"hall", 8.0, 0.5, 4.0, 3.0)
	switch(guard_bird, &"hall", Wall.N, 14.4)

	against(&"furniture/shelves", &"pantry", Wall.E, 3.0)
	against(&"furniture/crates_stacked", &"pantry", Wall.E, 6.4)
	shelf_loot(&"jewel_egg", &"pantry", Wall.S, 3.6, 2.65)
	hide(&"chest", &"pantry", Wall.W, 3.6)
	torch(&"pantry", Wall.S, 2.0)

func _machine() -> void:
	# Üç kat boyunca yükselen dört direk makineyi taşır.
	for at: Vector2 in [Vector2(7.4, 5.6), Vector2(12.6, 5.6)]:
		for level in 3:
			place(&"structure/pillar", &"machine", at.x, at.y, 0, level * STOREY)
	place(&"furniture/crates_stacked", &"machine", 10.0, 5.6)
	against(&"furniture/barrel_large", &"machine", Wall.S, 17.0)
	hide(&"chest", &"machine", Wall.N, 10.4)
	hide(&"wardrobe", &"machine", Wall.S, 14.4)
	loot(&"coin_stack_small", against(&"furniture/barrel_small", &"machine", Wall.W, 5.4))
	shelf_loot(&"gem_sapphire", &"machine", Wall.E, 6.0, 2.85)
	torch(&"machine", Wall.W, 6.6)
	torch(&"machine", Wall.E, 4.6)

func _upper() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.6))
	against(&"furniture/cabinet_small", &"bedroom", Wall.N, 5.4)
	shelf_loot(&"crown", &"bedroom", Wall.N, 9.0, 2.65)
	hide(&"wardrobe", &"bedroom", Wall.S, 6.4)
	place(&"furniture/rug_oval_a", &"bedroom", 6.0, 4.2)
	torch(&"bedroom", Wall.N, 3.6)

	hazard_area(&"creaky_floor", &"passage", Rect2(0.6, 0.6, 10.8, 6.6))
	var bird := wall_hazard(&"cuckoo", &"passage", Wall.E, 4.0, CastleTuning.HIGH_REACH)
	bird.zone = area(&"passage", 8.0, 0.5, 3.5, 5.0)
	switch(bird, &"passage", Wall.E, 4.0)
	floor_loot(&"grandfather_clock", &"passage", 5.0, 0.8)
	shelf_loot(&"goblet_gold", &"passage", Wall.N, 2.0, 2.40)
	hide(&"curtain", &"passage", Wall.N, 8.4)
	torch(&"passage", Wall.W, 3.6)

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

	hide(&"curtain", &"west", Wall.W, 6.0)
	shelf_loot(&"globe", &"west", Wall.W, 2.6, 2.20)
	torch(&"west", Wall.W, 8.4)
	hide(&"curtain", &"east", Wall.E, 6.4)
	shelf_loot(&"vase_porcelain", &"east", Wall.E, 9.6, 2.40)
	torch(&"east", Wall.E, 4.2)

	hide(&"bed", &"study", Wall.S, 2.6)
	loot(&"coin_stack_medium", against(&"furniture/table_small", &"study", Wall.S, 5.0))
	wall_loot(&"painting_portrait", &"study", Wall.W, 3.0, 2.25)
	torch(&"study", Wall.S, 6.6)

	# Kadranın arkası; ortadaki kırık korkuluktan makineye atlanır.
	hazard_area(&"creaky_floor", &"gallery", Rect2(5.0, 0.6, 9.0, 3.0))
	hide(&"wardrobe", &"gallery", Wall.E, 6.4)
	wall_loot(&"painting_landscape", &"gallery", Wall.S, 16.0, 2.30)
	torch(&"gallery", Wall.S, 13.4)
	shelf_loot(&"goblet_gold", &"gallery", Wall.S, 10.4, 2.40)

	against(&"furniture/shelves", &"parts", Wall.E, 3.4)
	against(&"furniture/box_large", &"parts", Wall.S, 6.4)
	shelf_loot(&"mantel_clock", &"parts", Wall.S, 2.6, 2.40)
	hide(&"chest", &"parts", Wall.E, 5.2)
	torch(&"parts", Wall.S, 4.0)

	hazard(&"clock_gong", &"belfry", 7.0, 3.6)
	shelf_loot(&"crown", &"belfry", Wall.E, 4.0, 2.85)
	against(&"furniture/box_small", &"belfry", Wall.S, 10.4)
	hide(&"curtain", &"belfry", Wall.S, 7.0)
	torch(&"belfry", Wall.E, 6.2)

func _outside() -> void:
	getaway(&"courtyard", 22.0, 8.8)
	place(&"structure/tree", &"courtyard", 5.0, 8.0)
	place(&"structure/tree", &"courtyard", 31.6, 4.0, 60)
	place(&"structure/well", &"courtyard", 10.0, 7.0)
	place(&"furniture/crates_stacked", &"courtyard", 30.0, 9.6)
	torch(&"courtyard", Wall.N, 14.8)
	torch(&"courtyard", Wall.N, 21.2)

## Kulenin makinesi: birbirine değen dişliler, büyük kadran ve boşluğa sarkan sarkaç.
func _decor() -> void:
	hang(&"decor/clock_face_large", &"machine", Wall.N, 10.0, 10.0)
	hang(&"decor/pendulum_great", &"machine", Wall.N, 10.0, 8.35)
	_gears(&"machine", Wall.N, 15.8, 10.2, &"large", { &"medium": -20.0, &"small": 50.0 })
	_gears(&"machine", Wall.N, 4.2, 9.6, &"large", { &"medium": 200.0, &"small": 110.0 })
	against(&"decor/clockwork_box", &"machine", Wall.N, 2.95)
	against(&"decor/clockwork_box", &"machine", Wall.S, 7.1)

	against(&"decor/clockwork_box", &"workshop", Wall.S, 5.2)
	_gears(&"workshop", Wall.S, 5.3, 2.7, &"medium", { &"small": 20.0 })
	against(&"decor/clockwork_box", &"parts", Wall.W, 4.0)
	_gears(&"parts", Wall.N, 3.2, 2.2, &"medium", { &"small": 30.0 })

	# Kulenin dış yüzündeki kadran ve çan odasında, tam arkasındaki dişliler.
	hang(&"decor/clock_face_large", &"courtyard", Wall.N, 18.0, 10.0)
	_gears(&"belfry", Wall.S, 2.2, 2.4, &"large", { &"medium": -15.0, &"small": 40.0 })

## Duvarda dişleri birbirine geçen dişliler. Her dişli öncekine, verilen yönden (derece) dokunur.
func _gears(id: StringName, side: Wall, along: float, y: float, first: StringName, rest: Dictionary[StringName, float]) -> void:
	var at := Vector2(along, y)
	var size := first
	hang(StringName("decor/gear_%s" % size), id, side, at.x, at.y)
	for next in rest:
		at += Vector2.from_angle(deg_to_rad(rest[next])) * (GEAR_RADIUS[size] + GEAR_RADIUS[next] + GEAR_TOOTH)
		size = next
		hang(StringName("decor/gear_%s" % size), id, side, at.x, at.y)
