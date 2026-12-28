extends LevelLayout
## 5. gün: Opera Şatosu. Ortada iki katlı seyirci salonu ve sahne, yanlarda localar.
## Hazineye kısa yol kulisteki sesli kapıdır; uzun yol sahneden geçip kostüm odasını dolaşır.

func _define() -> void:
	title = "Opera Şatosu"
	facades = [&"structure/wall_arched", &"structure/wall_archedwindow_open", &"structure/wall"]
	inner_walls = [&"structure/wall_arched", &"structure/wall"]
	room("T", &"treasury", "Mücevher Kasası", TILE)
	room("B", &"backstage", "Kulis", DARK_WOOD)
	room("O", &"bedroom", "Yıldızın Yatak Odası")
	room("D", &"costumes", "Kostüm Odası")
	room("X", &"stage", "Sahne", DARK_WOOD)
	room("W", &"scenery", "Dekor Deposu", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("S", &"auditorium", "Seyirci Salonu")
	room("K", &"buffet", "Büfe", TILE)
	room("P", &"cloakroom", "Vestiyer")
	room("L", &"ticket", "Gişe")
	room("F", &"foyer", "Fuaye", TILE)
	room("M", &"instruments", "Çalgı Odası")
	room("Q", &"left_boxes", "Sol Localar")
	room("R", &"right_boxes", "Sağ Localar")
	room("N", &"balcony", "Balkon Fuayesi")
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"TTBBBBBBOO",
		"TTBBBBBBOO",
		"DDXXXXXXWW",
		"DDXXXXXXWW",
		"GJSSSSSSKK",
		"GJSSSSSSKK",
		"PPSSSSSSKK",
		"LLFFFFFFMM",
		"LLFFFFFFMM",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
		"YYYYYYYYYY",
	])
	floor_plan(1, [
		"tt........",
		"tt........",
		"..xxxxxx..",
		"..xxxxxx..",
		"QQssssssRR",
		"QQssssssRR",
		"QQssssssRR",
		"QQNNNNNNRR",
		"QQffNNffRR",
	])
	_passages()
	_stage()
	_front()
	_sides()
	_boxes()
	_outside()
	_decor()
	patrol([&"bedroom", &"backstage", &"stage", &"auditorium", &"foyer", &"balcony", &"left_boxes",
		&"right_boxes", &"instruments", &"buffet", &"scenery", &"costumes", &"treasury", &"guard", &"cloakroom", &"ticket"])

func _passages() -> void:
	# Fuayede karşılıklı iki merdiven balkona çıkar.
	stairs_up(&"foyer", Vector2i(2, 8), Vector2i.RIGHT)
	stairs_up(&"foyer", Vector2i(7, 8), Vector2i.LEFT)
	merge(&"stage", &"auditorium")
	locked_door(&"voice_door", &"backstage", &"treasury", 0, { "voice": &"deep" })
	door(&"treasury", &"costumes", 0)
	door(&"backstage", &"bedroom", 0)
	door(&"backstage", &"stage", 0)
	door(&"backstage", &"stage", 5)
	door(&"costumes", &"stage", 0)
	door(&"costumes", &"guard", 0)
	door(&"scenery", &"stage", 0)
	door(&"scenery", &"bedroom", 1)
	door(&"scenery", &"buffet", 0)
	cell_door(&"guard", &"dungeon", 0)
	door(&"guard", &"cloakroom")
	door(&"cloakroom", &"auditorium")
	door(&"cloakroom", &"ticket", 1)
	door(&"buffet", &"auditorium", 1)
	door(&"buffet", &"instruments", 1)
	wide(&"auditorium", &"foyer", 2)
	wide(&"auditorium", &"foyer", 3)
	door(&"ticket", &"foyer", 0)
	locked_door(&"voice_door", &"foyer", &"instruments", 0, { "voice": &"thin" })
	wide(&"foyer", &"courtyard", 2)
	wide(&"foyer", &"courtyard", 3)
	crawl(&"ticket", &"courtyard", 0)
	door(&"left_boxes", &"balcony")
	door(&"right_boxes", &"balcony")
	rail(&"balcony", &"foyer")
	rail(&"balcony", &"auditorium")
	for id: StringName in [&"left_boxes", &"right_boxes"]:
		rail(id, &"auditorium")
		rail_break(id, &"auditorium", 0)

func _stage() -> void:
	# Orkestra sahnenin önündeki çukurda çalar; çalarken gürültü duyulmaz.
	hazard(&"clock_gong", &"auditorium", 12.0, 1.8)
	hide(&"curtain", &"stage", Wall.N, 6.0)
	hide(&"curtain", &"stage", Wall.N, 18.0)
	place(&"furniture/table_long_broken", &"stage", 12.0, 3.4, 90)
	shelf_loot(&"crown", &"stage", Wall.W, 4.6, 2.85)
	place(&"structure/column", &"stage", 7.6, 5.0)
	place(&"structure/column", &"stage", 16.4, 5.0)
	torch(&"stage", Wall.N, 9.0)
	torch(&"stage", Wall.N, 15.0)
	wall_loot(&"sword_shield_gold", &"stage", Wall.N, 13.0, 2.30)
	shelf_loot(&"vase_tall", &"stage", Wall.N, 10.2, 2.65)
	shelf_loot(&"gem_sapphire", &"stage", Wall.W, 6.4, 2.85)

	var dressing := against(&"furniture/table_medium_long", &"backstage", Wall.N, 5.0)
	loot(&"hand_mirror", dressing, -0.6, 0.3)
	on(dressing, &"props/candle_triple", 0.7)
	against(&"furniture/crates_stacked", &"backstage", Wall.N, 9.4)
	against(&"furniture/trunk_large_a", &"backstage", Wall.S, 8.0)
	hide(&"wardrobe", &"backstage", Wall.N, 13.0)
	hide(&"chest", &"backstage", Wall.S, 12.0)
	shelf_loot(&"goblet_gold", &"backstage", Wall.N, 16.4, 2.40)
	torch(&"backstage", Wall.N, 7.4)
	torch(&"backstage", Wall.S, 16.0)

	chandelier(&"auditorium", 12.0, 6.0)
	for x: float in [6.0, 9.2, 14.8, 18.0]:
		for z: float in [4.6, 7.2]:
			place(&"furniture/couch", &"auditorium", x, z, 180)
	loot(&"coin_stack_small", against(&"furniture/pedestal", &"auditorium", Wall.W, 7.6))
	hide(&"curtain", &"auditorium", Wall.S, 4.0)
	hide(&"curtain", &"auditorium", Wall.S, 20.0)
	torch(&"auditorium", Wall.W, 4.6)
	torch(&"auditorium", Wall.E, 9.6)

func _front() -> void:
	vitrine(&"foyer", 12.0, 3.4, 0, [&"necklace"])
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"foyer", Wall.N, 7.4))
	wall_loot(&"painting_portrait", &"foyer", Wall.N, 3.4, 2.40)
	wall_loot(&"painting_landscape", &"foyer", Wall.N, 20.6, 2.25)
	hide(&"curtain", &"foyer", Wall.N, 17.4)
	torch(&"foyer", Wall.S, 12.0)
	torch(&"foyer", Wall.N, 5.6)

	var till := against(&"furniture/kitchen_counter", &"ticket", Wall.S, 4.6)
	loot(&"coin_stack_medium", till)
	shelf_loot(&"teapot_silver", &"ticket", Wall.W, 3.2, 2.20)
	hide(&"chest", &"ticket", Wall.W, 5.4)
	torch(&"ticket", Wall.N, 3.6)

	hide(&"wardrobe", &"cloakroom", Wall.W, 2.4)
	wall_loot(&"painting_cat", &"cloakroom", Wall.N, 5.6, 2.40)
	torch(&"cloakroom", Wall.N, 3.8)

	# Çalgı odası: ince ses isteyen kapı ya da büfeden dolaşmak.
	vitrine(&"instruments", 4.4, 5.4, 0, [&"gem_emerald"])
	shelf_loot(&"scepter", &"instruments", Wall.E, 3.2, 2.65)
	hide(&"chest", &"instruments", Wall.S, 2.4)
	torch(&"instruments", Wall.E, 5.4)

func _sides() -> void:
	vitrine(&"treasury", 4.6, 3.4, 0, [&"ring_box"])
	shelf_loot(&"crown", &"treasury", Wall.N, 5.4, 2.85)
	shelf_loot(&"sword_jeweled", &"treasury", Wall.W, 3.0, 2.65)
	hide(&"chest", &"treasury", Wall.S, 5.4)
	torch(&"treasury", Wall.W, 5.0)
	shelf_loot(&"jewel_egg", &"treasury", Wall.W, 6.6, 2.85)
	shelf_loot(&"bust_marble", &"treasury", Wall.E, 5.2, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 2.2, 2.65)

	hide(&"wardrobe", &"costumes", Wall.W, 3.4)
	hide(&"wardrobe", &"costumes", Wall.S, 5.0)
	against(&"furniture/trunk_medium_a", &"costumes", Wall.W, 5.0)
	shelf_loot(&"helmet_knight", &"costumes", Wall.N, 5.6, 2.40)
	torch(&"costumes", Wall.N, 4.2)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.N, 5.0))
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"bedroom", Wall.E, 4.4))
	shelf_loot(&"necklace", &"bedroom", Wall.W, 5.0, 2.20)
	hide(&"wardrobe", &"bedroom", Wall.S, 2.0)
	torch(&"bedroom", Wall.E, 6.0)

	against(&"furniture/crates_stacked", &"scenery", Wall.E, 3.2)
	loot(&"candelabra_silver", against(&"furniture/box_small", &"scenery", Wall.S, 5.2))
	shelf_loot(&"mantel_clock", &"scenery", Wall.W, 5.4, 2.40)
	hide(&"chest", &"scenery", Wall.E, 6.6)
	torch(&"scenery", Wall.S, 4.0)

	hide(&"curtain", &"guard", Wall.W, 4.0)
	torch(&"guard", Wall.E, 4.2)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 4.2, -90)

	against(&"furniture/kitchen_stove", &"buffet", Wall.E, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"buffet", Wall.E, 4.2)
	loot(&"tray_silver", counter)
	on(against(&"furniture/kitchen_counter", &"buffet", Wall.E, 6.2), &"props/plate_stack")
	shelf_loot(&"goblet_gold", &"buffet", Wall.W, 3.4, 2.40)
	hide(&"wardrobe", &"buffet", Wall.S, 3.4)
	torch(&"buffet", Wall.W, 8.4)

func _boxes() -> void:
	for id: StringName in [&"left_boxes", &"right_boxes"]:
		var outer := Wall.W if id == &"left_boxes" else Wall.E
		var facing := 90.0 if id == &"left_boxes" else -90.0
		for z: float in [3.0, 7.0, 11.0]:
			place(&"furniture/armchair", id, 4.4 if facing > 0.0 else 3.6, z, facing)
		hide(&"curtain", id, outer, 5.0)
		hide(&"curtain", id, outer, 17.0)
		torch(id, outer, 9.0)
		torch(id, outer, 13.0)
	shelf_loot(&"globe", &"left_boxes", Wall.N, 2.0, 2.20)
	shelf_loot(&"jewel_egg", &"left_boxes", Wall.S, 4.0, 2.65)
	shelf_loot(&"mantel_clock", &"right_boxes", Wall.N, 6.0, 2.20)
	shelf_loot(&"goblet_gold", &"right_boxes", Wall.S, 4.0, 2.85)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"right_boxes", Wall.S, 6.4))
	chandelier(&"balcony", 12.0, 3.2)
	hide(&"curtain", &"balcony", Wall.S, 12.0)
	wall_loot(&"painting_cat", &"balcony", Wall.S, 9.6, 2.40)

func _outside() -> void:
	getaway(&"courtyard", 20.0, 8.8)
	place(&"structure/well", &"courtyard", 8.0, 7.0)
	for x: float in [3.6, 34.0]:
		place(&"structure/tree", &"courtyard", x, 6.4, x * 40.0)
	for x: float in [11.4, 28.6]:
		place(&"structure/hedge", &"courtyard", x, 2.6, 90)
	torch(&"courtyard", Wall.N, 15.2)
	torch(&"courtyard", Wall.N, 24.8)

## Orkestranın çalgıları: bir kısmı sahnenin önünde, yedekleri çalgı odasında.
func _decor() -> void:
	place(&"decor/timpani", &"auditorium", 7.4, 1.4)
	place(&"decor/timpani", &"auditorium", 8.4, 1.1)
	place(&"decor/cello", &"auditorium", 16.0, 1.3, 160)
	place(&"decor/music_stand", &"auditorium", 16.4, 2.4, 170)
	place(&"decor/music_stand", &"auditorium", 7.8, 2.5, 190)

	against(&"decor/cello", &"instruments", Wall.W, 4.6)
	against(&"decor/cello", &"instruments", Wall.W, 5.6)
	against(&"decor/timpani", &"instruments", Wall.S, 6.0)
	against(&"decor/timpani", &"instruments", Wall.S, 7.0)
	against(&"decor/music_stand", &"instruments", Wall.N, 3.4)
	for along: float in [3.6, 20.4]:
		against(&"decor/candelabra_floor", &"stage", Wall.N, along)
	against(&"decor/candelabra_floor", &"foyer", Wall.N, 19.2)
	against(&"decor/candelabra_floor", &"bedroom", Wall.N, 7.0)
