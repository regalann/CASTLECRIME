extends LevelLayout
## 8. gün: Oyuncak Şatosu. Ortada iki katlı tören alanı, çevresinde rüzgârgülü gibi dizilmiş odalar.
## Kurmalı askerler tören alanını bekler; hazine kapısı yalnızca tam 1,60 m boya açılır.
## Üst katta kukla balkonu, çalışma odası ve oyuncak müzesi asker koğuşuna inen bir halka kurar.

func _define() -> void:
	title = "Oyuncak Şatosu"
	facades = [&"structure/wall_scaffold", &"structure/wall_archedwindow_open", &"structure/wall_window_open_scaffold"]
	inner_walls = [&"structure/wall_scaffold", &"structure/wall_arched", &"structure/wall"]
	room("O", &"bedroom", "Dükün Yatak Odası")
	room("T", &"treasury", "Hazine Oyuncakları", TILE)
	room("X", &"dollhouse", "Bebek Evi Odası")
	room("L", &"nursery", "Çocuk Odası")
	room("H", &"parade", "Tören Alanı", TILE)
	room("K", &"kitchen", "Mutfak", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Oyuncak Sandığı Zindanı", DIRT).dead_end = true
	room("B", &"barracks", "Kurşun Asker Koğuşu", TILE)
	room("R", &"trains", "Tren Odası")
	room("C", &"candy", "Şekerleme Kileri", TILE)
	room("E", &"entrance", "Giriş Salonu")
	room("W", &"workshop", "Oyuncak Atölyesi", DARK_WOOD)
	room("U", &"storage", "Kutu Deposu", DARK_WOOD)
	room("Z", &"theatre", "Kukla Balkonu", DARK_WOOD)
	room("D", &"study", "Dükün Çalışma Odası")
	room("M", &"museum", "Oyuncak Müzesi")
	room("Y", &"courtyard", "Oyun Bahçesi", GRASS).open_sky = true
	floor_plan(0, [
		"OOOOTTTTTXXXX",
		"OOOOTTTTTXXXX",
		"LLLLHHHHHXXXX",
		"LLLLHHHHHKKKK",
		"LLLLHHHHHKKKK",
		"GGBBHHHHHRRCC",
		"JGBBEEEEERRCC",
		"UUUUEEEEEWWWW",
		"UUUUYYYYYWWWW",
		"YYYYYYYYYYYYY",
		"YYYYYYYYYYYYY",
		"YYYYYYYYYYYYY",
	])
	floor_plan(1, [
		"DDDDZZZZZ....",
		"DDDDZZZZZxx..",
		".MMMhhhhh....",
		".MMMhhhhhkkkk",
		".MMMhhhhhkkkk",
		"..bMhhhhh....",
		"..b..........",
	])
	_passages()
	_parade()
	_north()
	_upstairs()
	_west()
	_south_east()
	_outside()
	_decor()
	safe(&"kitchen", Wall.W, 1.6)
	patrol([&"bedroom", &"nursery", &"parade", &"dollhouse", &"treasury", &"theatre", &"study", &"museum", &"kitchen",
		&"trains", &"candy", &"workshop", &"entrance", &"storage", &"barracks", &"guard"])

func _passages() -> void:
	stairs_up(&"dollhouse", Vector2i(10, 1), Vector2i.LEFT)
	stairs_up(&"barracks", Vector2i(2, 6), Vector2i.UP)
	rail(&"theatre", &"parade")
	rail_break(&"theatre", &"parade", 4)
	rail(&"museum", &"parade")
	rail_break(&"museum", &"parade", 2)
	door(&"theatre", &"study", 0)
	door(&"study", &"museum", 1)
	locked_door(&"height_gate", &"parade", &"treasury", 1, { "height": 1.60 })
	door(&"treasury", &"dollhouse", 0)
	crawl(&"bedroom", &"treasury", 1)
	door(&"bedroom", &"nursery", 1)
	door(&"nursery", &"bedroom", 3)
	locked_door(&"height_gate", &"nursery", &"parade", 1, { "height": 1.20 })
	door(&"nursery", &"guard", 0)
	door(&"nursery", &"barracks", 1)
	cell_door(&"guard", &"dungeon", 1)
	door(&"guard", &"storage")
	wide(&"barracks", &"parade")
	door(&"storage", &"entrance")
	wide(&"entrance", &"parade", 1)
	wide(&"entrance", &"parade", 3)
	door(&"kitchen", &"parade", 1)
	door(&"dollhouse", &"parade")
	door(&"kitchen", &"dollhouse", 2)
	door(&"kitchen", &"trains", 0)
	door(&"kitchen", &"candy", 1)
	# Oyuncak tren tüneli: raylar duvardan tören alanına geçer, ardından yalnız kısalar.
	crawl(&"trains", &"parade")
	door(&"trains", &"candy", 1)
	door(&"trains", &"workshop", 1)
	locked_door(&"height_gate", &"workshop", &"entrance", 0, { "height": 2.30 })
	wide(&"entrance", &"courtyard", 2)
	crawl(&"workshop", &"courtyard", 2)
	crawl(&"storage", &"courtyard", 1)

func _parade() -> void:
	# Müzik çalarken yürünür, susunca durulur. Kol duvarda; tutan müziği uzatır.
	var soldiers := hazard(&"soldiers", &"parade", 10.0, 8.0)
	soldiers.zone = area(&"parade", 0.6, 0.6, 18.8, 14.8, 4.0)
	soldiers.path = PackedVector3Array([spot(&"parade", 4, 4), spot(&"parade", 16, 4), spot(&"parade", 16, 12), spot(&"parade", 4, 12)])
	switch(soldiers, &"parade", Wall.W, 9.4)
	for at: Vector2 in [Vector2(6.0, 8), Vector2(14.0, 8)]:
		for level in 2:
			place(&"structure/pillar_decorated", &"parade", at.x, at.y, 90, level * STOREY)
	chandelier(&"parade", 10.0, 4.6)
	chandelier(&"parade", 10.0, 11.4)
	for x: float in [2.0, 10.0, 18.0]:
		against(&"props/banner_triple_red", &"parade", Wall.N, x)
	hide(&"curtain", &"parade", Wall.W, 2.4)
	hide(&"curtain", &"parade", Wall.E, 6.6)
	hide(&"wardrobe", &"parade", Wall.N, 14.6)
	loot(&"coin_stack_medium", against(&"furniture/pedestal", &"parade", Wall.W, 11.4))
	shelf_loot(&"goblet_gold", &"parade", Wall.E, 12.2, 2.40)
	torch(&"parade", Wall.W, 8.0)
	torch(&"parade", Wall.S, 3.6)
	torch(&"parade", Wall.S, 16.4)
	shelf_loot(&"necklace", &"parade", Wall.E, 4.4, 2.85)
	shelf_loot(&"ring_box", &"parade", Wall.S, 18.0, 2.65)
	# Askerlerin tören turunun tam karşısında.
	treasure(&"dragon_key_2", &"parade", Wall.S, 10.0)

func _north() -> void:
	owner_bed(against(&"furniture/bed_double_a", &"bedroom", Wall.W, 3.4))
	tool(&"key", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 4.0))
	shelf_loot(&"crown", &"bedroom", Wall.N, 8.0, 2.65)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.S, 9.4, 2.40)
	against(&"furniture/table_small", &"bedroom", Wall.E, 3.2)
	hide(&"wardrobe", &"bedroom", Wall.N, 12.4)
	place(&"furniture/rug_oval_a", &"bedroom", 7.0, 4.0)
	place(&"furniture/armchair", &"bedroom", 10.6, 3.0, -30)
	torch(&"bedroom", Wall.S, 3.4)
	torch(&"bedroom", Wall.N, 10.2)

	floor_loot(&"statue_golden_cat", &"treasury", 2.0, 1.6, 45)
	shelf_loot(&"crown", &"treasury", Wall.N, 8.0, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 10.6, 2.40)
	shelf_loot(&"scepter", &"treasury", Wall.N, 13.0, 2.65)
	shelf_loot(&"gold_bar", &"treasury", Wall.N, 15.4, 2.40)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 11.6, 2.65)
	hide(&"curtain", &"treasury", Wall.N, 5.0)
	hide(&"chest", &"treasury", Wall.S, 14.6)
	torch(&"treasury", Wall.S, 3.4)
	torch(&"treasury", Wall.S, 9.4)

	# Bebek evi: balkona çıkan merdiven ve hazineye açılan kapıda guguk kuşu.
	var bird := wall_hazard(&"cuckoo", &"dollhouse", Wall.N, 1.7, CastleTuning.HIGH_REACH)
	bird.zone = area(&"dollhouse", 0.5, 0.5, 3.5, 3.4)
	switch(bird, &"dollhouse", Wall.N, 1.7)
	against(&"furniture/bookcase_tall", &"dollhouse", Wall.E, 9.4)
	against(&"furniture/trunk_large_a", &"dollhouse", Wall.N, 8.0)
	shelf_loot(&"globe", &"dollhouse", Wall.N, 5.0, 2.20)
	shelf_loot(&"figurine", &"dollhouse", Wall.N, 11.4, 2.65)
	wall_loot(&"painting_cat", &"dollhouse", Wall.E, 6.0, 2.40)
	hide(&"wardrobe", &"dollhouse", Wall.E, 2.4)
	hide(&"curtain", &"dollhouse", Wall.S, 13.4)
	var tea := place(&"furniture/table_low", &"dollhouse", 12.0, 5.4)
	on(tea, &"props/plate_small", 0.3)
	torch(&"dollhouse", Wall.S, 7.6)
	torch(&"dollhouse", Wall.N, 13.4)

func _upstairs() -> void:
	hide(&"curtain", &"theatre", Wall.N, 4.0)
	hide(&"curtain", &"theatre", Wall.N, 12.0)
	wall_loot(&"painting_portrait", &"theatre", Wall.N, 8.0, 2.40)
	wall_loot(&"sword_shield_gold", &"theatre", Wall.W, 5.6, 2.30)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"theatre", Wall.N, 16.6))
	for x: float in [6.0, 8.4, 10.8]:
		place(&"furniture/armchair", &"theatre", x, 5.0, 0)
	torch(&"theatre", Wall.N, 6.4)
	torch(&"theatre", Wall.N, 14.6)

	var desk := place(&"furniture/table_medium_long", &"study", 9.6, 3.6)
	loot(&"coin_pouch", desk, 0.6, 0.3)
	on(desk, &"props/book_set", -0.6)
	place(&"furniture/chair_a", &"study", 9.6, 2.2, 0)
	for z: float in [2.4, 4.6]:
		against(&"furniture/bookcase_tall", &"study", Wall.W, z)
	shelf_loot(&"dagger", &"study", Wall.E, 5.8, 2.40)
	wall_loot(&"painting_landscape", &"study", Wall.S, 5.0, 2.40)
	hide(&"wardrobe", &"study", Wall.N, 4.0)
	hide(&"curtain", &"study", Wall.S, 13.0)
	torch(&"study", Wall.N, 7.4)
	torch(&"study", Wall.N, 12.0)

	# Müze: en eski kurmalı oyuncaklar burada, balkondan tören alanı görünür.
	shelf_loot(&"gem_emerald", &"museum", Wall.N, 10.0, 2.40)
	floor_loot(&"suit_of_armor", &"museum", 0.9, 2.4, 90)
	shelf_loot(&"golden_mask", &"museum", Wall.W, 5.6, 2.65)
	hide(&"wardrobe", &"museum", Wall.W, 8.0)
	hide(&"chest", &"museum", Wall.W, 10.4)
	place(&"decor/rocking_horse", &"museum", 3.6, 5.0, 60)
	var shown: Array[StringName] = [&"decor/toy_block_star", &"decor/toy_block_crown", &"decor/toy_block_heart"]
	for i in shown.size():
		on(place(&"furniture/pedestal", &"museum", 6.6 + 1.6 * i, 7.6), shown[i], 0.0, 0.0, 0, 15.0 * i)
	torch(&"museum", Wall.N, 3.2)
	torch(&"museum", Wall.N, 8.0)

func _west() -> void:
	hide(&"bed", &"nursery", Wall.W, 3.4)
	hide(&"chest", &"nursery", Wall.W, 6.4)
	loot(&"hand_mirror", against(&"furniture/table_rustic_small", &"nursery", Wall.W, 8.2))
	place(&"furniture/rug_rectangle_stripes_a", &"nursery", 7.0, 6.0)
	shelf_loot(&"mantel_clock", &"nursery", Wall.S, 7.6, 2.20)
	shelf_loot(&"goblet_gold", &"nursery", Wall.E, 9.6, 2.40)
	hide(&"curtain", &"nursery", Wall.N, 10.0)
	torch(&"nursery", Wall.S, 5.0)
	torch(&"nursery", Wall.S, 10.4)
	torch(&"nursery", Wall.E, 3.0)

	hide(&"chest", &"guard", Wall.W, 2.4)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 5.0))
	torch(&"guard", Wall.E, 5.4)
	against(&"furniture/stool_rustic", &"dungeon", Wall.S, 0.9)
	blank_wall(&"dungeon", Wall.W)   # tutsakların karalamalarına yer
	jail(&"dungeon", 2.0, 1.4, 90)

	# Koğuş: askerler geceyi burada, kurulmayı bekleyerek geçirir.
	hide(&"wardrobe", &"barracks", Wall.E, 5.4)
	shelf_loot(&"helmet_knight", &"barracks", Wall.E, 7.0, 2.40)
	torch(&"barracks", Wall.S, 3.6)
	against(&"furniture/armor_stand", &"barracks", Wall.N, 4.2)
	against(&"furniture/armor_stand", &"barracks", Wall.S, 5.4)
	against(&"props/banner_red", &"barracks", Wall.S, 1.6)
	place(&"decor/timpani", &"barracks", 4.3, 2.4)

	loot(&"spice_box", against(&"furniture/barrel_small_stack", &"storage", Wall.W, 1.9))
	against(&"furniture/box_large", &"storage", Wall.N, 9.6)
	against(&"furniture/box_small", &"storage", Wall.N, 10.8)
	against(&"furniture/crates_stacked", &"storage", Wall.W, 5.4)
	shelf_loot(&"sword_jeweled", &"storage", Wall.S, 9.4, 2.65)
	hide(&"chest", &"storage", Wall.N, 3.2)
	hide(&"curtain", &"storage", Wall.S, 12.4)
	torch(&"storage", Wall.S, 4.0)
	torch(&"storage", Wall.N, 8.0)

func _south_east() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.2)
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.2))
	on(against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 13.0), &"props/plate_stack")
	loot(&"teapot_silver", place(&"furniture/table_medium_long", &"kitchen", 8.0, 4.2), 0.4)
	shelf_loot(&"candelabra_silver", &"kitchen", Wall.W, 3.4, 2.40)
	hide(&"wardrobe", &"kitchen", Wall.S, 10.4)
	hide(&"curtain", &"kitchen", Wall.N, 5.6)
	torch(&"kitchen", Wall.N, 7.6)
	torch(&"kitchen", Wall.S, 7.4)
	shelf_loot(&"chest_gold", &"kitchen", Wall.N, 2.0, 2.85)
	shelf_loot(&"bust_marble", &"kitchen", Wall.S, 5.0, 2.65)

	place(&"decor/toy_train", &"trains", 3.8, 4.4, 40)
	shelf_loot(&"goblet_gold", &"trains", Wall.E, 2.8, 2.40)
	hide(&"chest", &"trains", Wall.W, 5.8)
	torch(&"trains", Wall.S, 2.6)

	against(&"furniture/shelves", &"candy", Wall.E, 3.4)
	loot(&"silver_jug", against(&"furniture/table_small", &"candy", Wall.S, 6.4))
	shelf_loot(&"coin_pouch", &"candy", Wall.W, 3.0, 2.40)
	hide(&"wardrobe", &"candy", Wall.S, 3.4)
	torch(&"candy", Wall.N, 3.4)
	var sweets := place(&"furniture/table_medium_long", &"candy", 4.0, 3.6)
	on(sweets, &"props/biscuit_tin", -0.8, 0.1)
	on(sweets, &"props/biscuit_tin", -0.3, -0.3, 0, 40.0)
	on(sweets, &"props/plate_food_b", 0.3, 0.2)
	on(sweets, &"props/plate_stack", 0.9, -0.2)
	place(&"props/corn_sack", &"candy", 1.0, 1.0)
	place(&"props/corn_sack", &"candy", 1.6, 1.0, 40)

	var bench := against(&"furniture/table_long", &"workshop", Wall.E, 4.0)
	loot(&"mantel_clock", bench, 0.4)
	against(&"furniture/barrel_small", &"workshop", Wall.N, 9.4)
	on(place(&"furniture/table_rustic_medium", &"workshop", 9.0, 4.2), &"decor/clockwork_box")
	shelf_loot(&"gem_emerald", &"workshop", Wall.S, 5.0, 2.65)
	shelf_loot(&"mantel_clock", &"workshop", Wall.W, 6.4, 2.20)
	hide(&"wardrobe", &"workshop", Wall.S, 7.4)
	hide(&"curtain", &"workshop", Wall.N, 12.0)
	torch(&"workshop", Wall.N, 3.6)
	torch(&"workshop", Wall.S, 13.0)

	floor_loot(&"vase_tall", &"entrance", 19.0, 1.2, -90)
	wall_loot(&"painting_landscape", &"entrance", Wall.S, 14.4, 2.25)
	hide(&"curtain", &"entrance", Wall.S, 2.2)
	hide(&"wardrobe", &"entrance", Wall.N, 10.0)
	place(&"furniture/rug_rectangle_stripes_a", &"entrance", 10.0, 4.4, 90)
	torch(&"entrance", Wall.S, 7.4)
	torch(&"entrance", Wall.S, 12.6)
	torch(&"entrance", Wall.W, 2.4)
	torch(&"entrance", Wall.E, 3.4)

func _outside() -> void:
	getaway(&"courtyard", 26.0, 12.8)
	place(&"structure/well", &"courtyard", 9.0, 11.0)
	for x: float in [3.0, 38.6, 49.0]:
		place(&"structure/tree", &"courtyard", x, 13.0, x * 17.0)
	for x: float in [39.0, 41.0, 43.0]:
		place(&"structure/hedge", &"courtyard", x, 9.0)
	place(&"furniture/box_large", &"courtyard", 44.6, 12.4, 20)
	torch(&"courtyard", Wall.N, 23.2)
	torch(&"courtyard", Wall.N, 28.8)

## Dükün oyuncakları. Boy cetvelleri boy ölçer kapıların yanındadır: kapının istediği boy oradan okunur.
func _decor() -> void:
	against(&"decor/height_ruler", &"nursery", Wall.E, 4.4)
	against(&"decor/height_ruler", &"parade", Wall.N, 4.4)
	against(&"decor/height_ruler", &"workshop", Wall.W, 3.6)

	place(&"decor/rocking_horse", &"nursery", 10.6, 4.6, -120)
	place(&"decor/toy_train", &"nursery", 9.0, 8.4, 60)
	var block := against(&"decor/toy_block_star", &"nursery", Wall.N, 2.6)
	against(&"decor/toy_block_heart", &"nursery", Wall.N, 3.3)
	on(block, &"decor/toy_block_crown", 0.3, 0.0, 0, 15.0)
	against(&"decor/toy_ball", &"nursery", Wall.N, 4.2)

	place(&"decor/rocking_horse", &"dollhouse", 13.4, 8.6, -150)
	against(&"decor/toy_block_crown", &"dollhouse", Wall.S, 3.4)
	against(&"decor/toy_block_star", &"dollhouse", Wall.S, 4.2)
	on(against(&"decor/toy_block_heart", &"entrance", Wall.S, 17.4), &"decor/toy_block_star", 0.0, 0.0, 0, 25.0)
	against(&"decor/toy_ball", &"candy", Wall.E, 6.6)
	place(&"decor/toy_train", &"courtyard", 15.0, 7.6, 100)
	place(&"decor/toy_ball", &"courtyard", 34.4, 9.2)
	place(&"decor/rocking_horse", &"courtyard", 19.4, 11.4, 30)
