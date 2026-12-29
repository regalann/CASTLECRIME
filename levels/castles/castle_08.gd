extends LevelLayout
## 8. gün: Oyuncak Şatosu. Ortada iki katlı tören alanı, çevresinde rüzgârgülü gibi dizilmiş odalar.
## Kurmalı askerler tören alanını bekler; hazine kapısı yalnızca tam 1,60 m boya açılır.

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
	room("E", &"entrance", "Giriş Salonu")
	room("W", &"workshop", "Oyuncak Atölyesi", DARK_WOOD)
	room("U", &"storage", "Kutu Deposu", DARK_WOOD)
	room("Z", &"theatre", "Kukla Balkonu", DARK_WOOD)
	room("Y", &"courtyard", "Oyun Bahçesi", GRASS).open_sky = true
	floor_plan(0, [
		"OOOTTTTXXX",
		"OOOTTTTXXX",
		"LLLHHHHXXX",
		"LLLHHHHKKK",
		"LLLHHHHKKK",
		"GGJHHHHKKK",
		"GGJEEEEWWW",
		"UUUEEEEWWW",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
	])
	floor_plan(1, [
		"...ZZZZ...",
		"...ZZZZxx.",
		"...hhhh...",
		"...hhhhkkk",
		"...hhhhkkk",
		"...hhhhkkk",
	])
	_passages()
	_parade()
	_north()
	_west()
	_south_east()
	_outside()
	_decor()
	patrol([&"bedroom", &"nursery", &"parade", &"dollhouse", &"treasury", &"theatre", &"kitchen",
		&"workshop", &"entrance", &"storage", &"guard"])

func _passages() -> void:
	stairs_up(&"dollhouse", Vector2i(8, 1), Vector2i.LEFT)
	rail(&"theatre", &"parade")
	rail_break(&"theatre", &"parade", 3)
	locked_door(&"height_gate", &"parade", &"treasury", 1, { "height": 1.60 })
	door(&"treasury", &"dollhouse", 0)
	crawl(&"bedroom", &"treasury", 1)
	door(&"bedroom", &"nursery", 1)
	door(&"nursery", &"bedroom", 2)
	locked_door(&"height_gate", &"nursery", &"parade", 1, { "height": 1.20 })
	door(&"nursery", &"guard", 0)
	cell_door(&"guard", &"dungeon", 0)
	door(&"guard", &"storage", 1)
	door(&"storage", &"entrance")
	wide(&"entrance", &"parade", 1)
	wide(&"entrance", &"parade", 2)
	door(&"kitchen", &"parade", 1)
	door(&"dollhouse", &"parade")
	door(&"kitchen", &"dollhouse", 1)
	door(&"kitchen", &"workshop", 1)
	locked_door(&"height_gate", &"workshop", &"entrance", 1, { "height": 2.30 })
	wide(&"entrance", &"courtyard", 1)
	crawl(&"workshop", &"courtyard", 2)
	crawl(&"storage", &"courtyard", 0)

func _parade() -> void:
	# Müzik çalarken yürünür, susunca durulur. Kol duvarda; tutan müziği uzatır.
	var soldiers := hazard(&"soldiers", &"parade", 8.0, 8.0)
	soldiers.zone = area(&"parade", 0.6, 0.6, 14.8, 14.8, 4.0)
	soldiers.path = PackedVector3Array([spot(&"parade", 4, 4), spot(&"parade", 12, 4), spot(&"parade", 12, 12), spot(&"parade", 4, 12)])
	switch(soldiers, &"parade", Wall.W, 9.4)
	for at: Vector2 in [Vector2(4.6, 8), Vector2(11.4, 8)]:
		for level in 2:
			place(&"structure/pillar_decorated", &"parade", at.x, at.y, 90, level * STOREY)
	chandelier(&"parade", 8.0, 8.0)
	for x: float in [2.0, 14.0]:
		against(&"props/banner_triple_red", &"parade", Wall.N, x)
	hide(&"curtain", &"parade", Wall.W, 2.4)
	hide(&"curtain", &"parade", Wall.E, 6.0)
	hide(&"wardrobe", &"parade", Wall.W, 14.6)
	loot(&"coin_stack_medium", against(&"furniture/pedestal", &"parade", Wall.W, 12.6))
	shelf_loot(&"goblet_gold", &"parade", Wall.E, 14.0, 2.40)
	torch(&"parade", Wall.W, 11.4)
	torch(&"parade", Wall.E, 11.8)
	shelf_loot(&"necklace", &"parade", Wall.S, 2.0, 2.85)
	shelf_loot(&"ring_box", &"parade", Wall.S, 14.0, 2.65)
	# Askerlerin tören turunun tam karşısında.
	treasure(&"dragon_key_2", &"parade", Wall.S, 12.6)

func _north() -> void:
	owner_bed(against(&"furniture/bed_double_a", &"bedroom", Wall.W, 3.4))
	tool(&"key", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 4.0))
	shelf_loot(&"crown", &"bedroom", Wall.N, 8.0, 2.85)
	against(&"furniture/table_small", &"bedroom", Wall.E, 3.2)
	hide(&"wardrobe", &"bedroom", Wall.N, 10.0)
	place(&"furniture/rug_oval_a", &"bedroom", 6.0, 4.0)
	torch(&"bedroom", Wall.S, 3.4)

	floor_loot(&"statue_golden_cat", &"treasury", 2.0, 1.6, 45)
	shelf_loot(&"crown", &"treasury", Wall.N, 8.0, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 10.0, 2.40)
	shelf_loot(&"scepter", &"treasury", Wall.N, 12.0, 2.85)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 9.6, 2.65)
	hide(&"chest", &"treasury", Wall.S, 12.6)
	torch(&"treasury", Wall.S, 3.4)

	# Bebek evi: balkona çıkan merdiven ve hazineye açılan kapıda guguk kuşu.
	var bird := wall_hazard(&"cuckoo", &"dollhouse", Wall.N, 1.7, CastleTuning.HIGH_REACH)
	bird.zone = area(&"dollhouse", 0.5, 0.5, 3.5, 3.4)
	switch(bird, &"dollhouse", Wall.N, 1.7)
	against(&"furniture/bookcase_tall", &"dollhouse", Wall.E, 9.4)
	against(&"furniture/trunk_large_a", &"dollhouse", Wall.N, 8.0)
	shelf_loot(&"globe", &"dollhouse", Wall.N, 5.0, 2.20)
	wall_loot(&"painting_cat", &"dollhouse", Wall.E, 6.0, 2.40)
	hide(&"wardrobe", &"dollhouse", Wall.E, 2.4)
	torch(&"dollhouse", Wall.S, 9.0)

	hide(&"curtain", &"theatre", Wall.N, 4.0)
	hide(&"curtain", &"theatre", Wall.N, 12.0)
	wall_loot(&"painting_portrait", &"theatre", Wall.N, 8.0, 2.40)
	wall_loot(&"sword_shield_gold", &"theatre", Wall.W, 4.0, 2.30)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"theatre", Wall.W, 1.4))
	place(&"furniture/armchair", &"theatre", 7.0, 5.0, 0)
	torch(&"theatre", Wall.N, 6.4)

func _west() -> void:
	hide(&"bed", &"nursery", Wall.W, 3.4)
	hide(&"chest", &"nursery", Wall.W, 6.4)
	loot(&"hand_mirror", against(&"furniture/table_rustic_small", &"nursery", Wall.W, 8.0))
	place(&"furniture/rug_rectangle_stripes_a", &"nursery", 6.0, 6.0)
	shelf_loot(&"mantel_clock", &"nursery", Wall.S, 6.4, 2.20)
	shelf_loot(&"goblet_gold", &"nursery", Wall.E, 9.6, 2.40)
	torch(&"nursery", Wall.S, 4.4)
	torch(&"nursery", Wall.E, 3.0)

	hide(&"chest", &"guard", Wall.W, 4.0)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 4.6))
	shelf_loot(&"helmet_knight", &"guard", Wall.S, 2.6, 2.40)
	torch(&"guard", Wall.W, 5.8)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 3.8, -90)

	against(&"furniture/barrel_small_stack", &"storage", Wall.W, 1.9)
	against(&"furniture/box_large", &"storage", Wall.N, 8.8)
	shelf_loot(&"sword_jeweled", &"storage", Wall.S, 6.6, 2.65)
	hide(&"chest", &"storage", Wall.N, 3.6)
	torch(&"storage", Wall.S, 4.4)

func _south_east() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.2)
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.2))
	on(against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 6.2), &"props/plate_stack")
	loot(&"teapot_silver", place(&"furniture/table_medium", &"kitchen", 6.4, 6.4), 0.4)
	shelf_loot(&"candelabra_silver", &"kitchen", Wall.W, 9.6, 2.40)
	hide(&"wardrobe", &"kitchen", Wall.S, 9.6)
	torch(&"kitchen", Wall.W, 2.6)
	shelf_loot(&"chest_gold", &"kitchen", Wall.N, 2.0, 2.85)
	shelf_loot(&"bust_marble", &"kitchen", Wall.S, 2.0, 2.65)

	var bench := against(&"furniture/table_long", &"workshop", Wall.E, 4.0)
	loot(&"mantel_clock", bench, 0.4)
	against(&"furniture/barrel_small", &"workshop", Wall.N, 9.0)
	shelf_loot(&"gem_emerald", &"workshop", Wall.S, 4.0, 2.65)
	shelf_loot(&"mantel_clock", &"workshop", Wall.W, 2.6, 2.20)
	hide(&"wardrobe", &"workshop", Wall.S, 6.4)
	torch(&"workshop", Wall.N, 3.4)

	floor_loot(&"vase_tall", &"entrance", 15.0, 1.2, -90)
	wall_loot(&"painting_landscape", &"entrance", Wall.S, 10.4, 2.25)
	hide(&"curtain", &"entrance", Wall.S, 2.2)
	torch(&"entrance", Wall.S, 8.6)
	torch(&"entrance", Wall.W, 2.4)

func _outside() -> void:
	getaway(&"courtyard", 18.0, 8.8)
	place(&"structure/well", &"courtyard", 7.0, 7.0)
	for x: float in [2.8, 27.0, 36.6]:
		place(&"structure/tree", &"courtyard", x, 9.0, x * 17.0)
	for x: float in [28.0, 30.0, 32.0]:
		place(&"structure/hedge", &"courtyard", x, 5.0)
	place(&"furniture/box_large", &"courtyard", 33.0, 9.4, 20)
	torch(&"courtyard", Wall.N, 15.2)
	torch(&"courtyard", Wall.N, 21.0)

## Dükün oyuncakları. Boy cetvelleri boy ölçer kapıların yanındadır: kapının istediği boy oradan okunur.
func _decor() -> void:
	against(&"decor/height_ruler", &"nursery", Wall.E, 4.4)
	against(&"decor/height_ruler", &"parade", Wall.N, 4.4)
	against(&"decor/height_ruler", &"workshop", Wall.W, 4.4)

	place(&"decor/rocking_horse", &"nursery", 8.6, 4.3, -120)
	place(&"decor/toy_train", &"nursery", 8.2, 8.0, 60)
	var block := against(&"decor/toy_block_star", &"nursery", Wall.N, 2.6)
	against(&"decor/toy_block_heart", &"nursery", Wall.N, 3.3)
	on(block, &"decor/toy_block_crown", 0.3, 0.0, 0, 15.0)
	against(&"decor/toy_ball", &"nursery", Wall.N, 4.2)

	place(&"decor/rocking_horse", &"dollhouse", 8.4, 9.4, -150)
	against(&"decor/toy_block_crown", &"dollhouse", Wall.S, 10.2)
	against(&"decor/toy_block_star", &"dollhouse", Wall.S, 11.0)
	on(against(&"decor/toy_block_heart", &"entrance", Wall.S, 13.0), &"decor/toy_block_star", 0.0, 0.0, 0, 25.0)
	place(&"decor/toy_train", &"courtyard", 12.4, 4.6, 100)
	place(&"decor/toy_ball", &"courtyard", 24.4, 5.2)
