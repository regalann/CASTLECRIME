extends LevelLayout
## 5. gün: Opera Şatosu. Ortada iki katlı seyirci salonu ve sahne, yanlarda localar.
## Hazineye kısa yol kulisteki sesli kapıdır; uzun yol sahneden geçip kostüm odasını dolaşır, gizli yol
## ışık köprüsünden peruk atölyesine çıkıp kırık duvardan aşağı atlar.

const CELLAR := -1

func _define() -> void:
	title = "Opera Şatosu"
	facades = [&"structure/wall_arched", &"structure/wall_archedwindow_open", &"structure/wall"]
	inner_walls = [&"structure/wall_arched", &"structure/wall"]
	room("U", &"understage", "Sahne Altı", TILE)
	room("T", &"treasury", "Mücevher Kasası", TILE)
	room("B", &"backstage", "Kulis", DARK_WOOD)
	room("O", &"bedroom", "Yıldızın Yatak Odası")
	room("D", &"costumes", "Kostüm Odası")
	room("X", &"stage", "Sahne", DARK_WOOD)
	room("W", &"scenery", "Dekor Deposu", TILE)
	room("Z", &"makeup", "Makyaj Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("S", &"auditorium", "Seyirci Salonu")
	room("K", &"buffet", "Büfe", TILE)
	room("E", &"rehearsal", "Prova Odası", DARK_WOOD)
	room("P", &"cloakroom", "Vestiyer")
	room("L", &"ticket", "Gişe")
	room("F", &"foyer", "Fuaye", TILE)
	room("M", &"instruments", "Çalgı Odası")
	room("Q", &"left_boxes", "Sol Localar")
	room("R", &"right_boxes", "Sağ Localar")
	room("N", &"balcony", "Balkon Fuayesi")
	room("H", &"wigs", "Peruk Atölyesi")
	room("I", &"light_bridge", "Işık Köprüsü", DARK_WOOD)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(CELLAR, [
		"............",
		"...UUUUUU...",
		"..UUUUUUUU..",
		"..UUUUUUUU..",
	])
	floor_plan(0, [
		"TTBBBBBBBBOO",
		"TTBuuBBuuBOO",
		"DDXXXXXXXXWW",
		"DDXXXXXXXXWW",
		"ZZSSSSSSSSKK",
		"ZZSSSSSSSSKK",
		"GJSSSSSSSSEE",
		"PPSSSSSSSSEE",
		"LLFFFFFFFFMM",
		"LLFFFFFFFFMM",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
	])
	floor_plan(1, [
		"ttHHHIIIII..",
		"ttHHHIIIIIII",
		"..xxxxxxxx.w",
		"..xxxxxxxx.w",
		"QQssssssssRR",
		"QQssssssssRR",
		"QQssssssssRR",
		"QQssssssssRR",
		"QQNNNNNNNNRR",
		"QQffNNNNffRR",
	])
	_passages()
	_stage()
	_front()
	_sides()
	_boxes()
	_hidden()
	_outside()
	_decor()
	safe(&"treasury", Wall.N, 4.2)
	patrol([&"bedroom", &"backstage", &"stage", &"auditorium", &"foyer", &"balcony", &"left_boxes",
		&"right_boxes", &"instruments", &"rehearsal", &"buffet", &"scenery", &"light_bridge", &"wigs", &"understage",
		&"costumes", &"treasury", &"makeup", &"guard", &"cloakroom", &"ticket"])

func _passages() -> void:
	# Fuayede karşılıklı iki merdiven balkona çıkar.
	stairs_up(&"foyer", Vector2i(2, 9), Vector2i.RIGHT)
	stairs_up(&"foyer", Vector2i(9, 9), Vector2i.LEFT)
	# Kulisten sahne altına iki yandan inilir; dekor deposundan ışık köprüsüne çıkılır.
	stairs_up(&"understage", Vector2i(4, 1), Vector2i.LEFT)
	stairs_up(&"understage", Vector2i(7, 1), Vector2i.RIGHT)
	stairs_up(&"scenery", Vector2i(11, 3), Vector2i.UP)
	rail(&"backstage", &"understage")
	merge(&"stage", &"auditorium")
	locked_door(&"voice_door", &"backstage", &"treasury", 0, { "voice": &"deep" })
	door(&"treasury", &"costumes", 0)
	door(&"backstage", &"bedroom", 0)
	door(&"backstage", &"stage", 0)
	door(&"backstage", &"stage", 7)
	door(&"costumes", &"stage", 0)
	door(&"costumes", &"makeup", 1)
	door(&"makeup", &"auditorium", 0)
	door(&"makeup", &"guard")
	door(&"scenery", &"stage", 1)
	door(&"scenery", &"bedroom", 0)
	door(&"scenery", &"buffet", 0)
	cell_door(&"guard", &"dungeon", 0)
	door(&"guard", &"cloakroom")
	door(&"cloakroom", &"auditorium")
	door(&"cloakroom", &"ticket", 1)
	door(&"buffet", &"auditorium", 1)
	door(&"buffet", &"rehearsal", 1)
	door(&"rehearsal", &"auditorium", 0)
	door(&"rehearsal", &"instruments", 0)
	wide(&"auditorium", &"foyer", 3)
	wide(&"auditorium", &"foyer", 4)
	door(&"ticket", &"foyer", 0)
	locked_door(&"voice_door", &"foyer", &"instruments", 0, { "voice": &"thin" })
	wide(&"foyer", &"courtyard", 3)
	wide(&"foyer", &"courtyard", 4)
	crawl(&"ticket", &"courtyard", 0)
	door(&"left_boxes", &"balcony")
	door(&"right_boxes", &"balcony")
	rail(&"balcony", &"foyer")
	rail(&"balcony", &"auditorium")
	for id: StringName in [&"left_boxes", &"right_boxes"]:
		rail(id, &"auditorium")
		rail(id, &"foyer")
		rail_break(id, &"auditorium", 0)
	door(&"wigs", &"light_bridge", 0)
	rail(&"light_bridge", &"stage")
	rail_break(&"light_bridge", &"stage", 1)
	rail_break(&"wigs", &"treasury", 1)

func _stage() -> void:
	# Orkestra sahnenin önündeki çukurda çalar; çalarken gürültü duyulmaz.
	hazard(&"clock_gong", &"auditorium", 16.0, 1.8)
	place(&"obstacles/gong_stand", &"auditorium", 16.0, 1.8)
	hide(&"curtain", &"stage", Wall.N, 5.0)
	hide(&"curtain", &"stage", Wall.N, 26.0)
	place(&"furniture/table_long_broken", &"stage", 16.0, 3.4, 90)
	shelf_loot(&"crown", &"stage", Wall.W, 4.6, 2.85)
	place(&"structure/column", &"stage", 10.6, 5.0)
	place(&"structure/column", &"stage", 21.4, 5.0)
	torch(&"stage", Wall.N, 11.0)
	torch(&"stage", Wall.N, 21.0)
	wall_loot(&"sword_shield_gold", &"stage", Wall.N, 14.6, 2.30)
	shelf_loot(&"vase_tall", &"stage", Wall.N, 9.0, 2.65)
	shelf_loot(&"gem_sapphire", &"stage", Wall.W, 6.4, 2.85)

	var dressing := against(&"furniture/table_medium_long", &"backstage", Wall.N, 5.0)
	loot(&"hand_mirror", dressing, -0.6, 0.3)
	on(dressing, &"props/candle_triple", 0.7)
	against(&"furniture/crates_stacked", &"backstage", Wall.N, 9.4)
	against(&"furniture/trunk_large_a", &"backstage", Wall.S, 13.4)
	hide(&"wardrobe", &"backstage", Wall.N, 13.0)
	hide(&"chest", &"backstage", Wall.S, 17.6)
	shelf_loot(&"goblet_gold", &"backstage", Wall.N, 16.4, 2.40)
	against(&"furniture/trunk_large_a", &"backstage", Wall.N, 21.4)
	against(&"furniture/trunk_medium_a", &"backstage", Wall.N, 22.6)
	hide(&"wardrobe", &"backstage", Wall.N, 26.0)
	torch(&"backstage", Wall.N, 7.4)
	torch(&"backstage", Wall.S, 15.4)
	torch(&"backstage", Wall.N, 24.2)

	chandelier(&"auditorium", 9.0, 8.0)
	chandelier(&"auditorium", 23.0, 8.0)
	for x: float in [7.0, 10.2, 21.8, 25.0]:
		for z: float in [5.0, 7.8, 10.6]:
			place(&"furniture/couch", &"auditorium", x, z, 180)
	loot(&"coin_stack_small", against(&"furniture/pedestal", &"auditorium", Wall.W, 6.6))
	hide(&"curtain", &"auditorium", Wall.S, 5.0)
	hide(&"curtain", &"auditorium", Wall.S, 27.0)
	torch(&"auditorium", Wall.W, 4.6)
	torch(&"auditorium", Wall.W, 10.0)
	torch(&"auditorium", Wall.E, 3.4)
	torch(&"auditorium", Wall.E, 13.4)

func _front() -> void:
	vitrine(&"foyer", 16.0, 3.4, 0, [&"necklace"])
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"foyer", Wall.N, 9.4))
	wall_loot(&"painting_portrait", &"foyer", Wall.N, 4.0, 2.40)
	wall_loot(&"painting_landscape", &"foyer", Wall.N, 28.4, 2.25)
	hide(&"curtain", &"foyer", Wall.N, 23.0)
	hide(&"wardrobe", &"foyer", Wall.N, 6.8)
	torch(&"foyer", Wall.S, 16.0)
	torch(&"foyer", Wall.N, 11.0)
	torch(&"foyer", Wall.N, 25.6)

	var till := against(&"furniture/kitchen_counter", &"ticket", Wall.S, 4.6)
	loot(&"coin_stack_medium", till)
	shelf_loot(&"teapot_silver", &"ticket", Wall.W, 3.2, 2.20)
	hide(&"chest", &"ticket", Wall.W, 5.4)
	torch(&"ticket", Wall.N, 3.6)

	hide(&"wardrobe", &"cloakroom", Wall.W, 2.4)
	wall_loot(&"painting_cat", &"cloakroom", Wall.N, 5.6, 2.40)
	torch(&"cloakroom", Wall.N, 3.8)

	# Çalgı odası: ince ses isteyen kapı ya da prova odasından dolaşmak.
	vitrine(&"instruments", 4.4, 5.4, 0, [&"gem_emerald"])
	shelf_loot(&"scepter", &"instruments", Wall.E, 3.2, 2.65)
	hide(&"chest", &"instruments", Wall.S, 2.4)
	torch(&"instruments", Wall.E, 5.4)

	# Prova odası: bale barı, piyanistin gramofonu.
	place(&"structure/barrier_half", &"rehearsal", 5.4, 7.0)
	place(&"furniture/rug_rectangle_a", &"rehearsal", 4.6, 4.2)
	floor_loot(&"gramophone", &"rehearsal", 1.1, 4.4, 90)
	shelf_loot(&"silver_jug", &"rehearsal", Wall.E, 3.0, 2.20)
	hide(&"curtain", &"rehearsal", Wall.E, 5.4)
	torch(&"rehearsal", Wall.W, 6.0)

func _sides() -> void:
	vitrine(&"treasury", 4.0, 3.4, 0, [&"ring_box"])
	shelf_loot(&"crown", &"treasury", Wall.N, 5.4, 2.85)
	shelf_loot(&"sword_jeweled", &"treasury", Wall.W, 3.0, 2.65)
	hide(&"chest", &"treasury", Wall.S, 5.0)
	torch(&"treasury", Wall.W, 5.0)
	shelf_loot(&"jewel_egg", &"treasury", Wall.W, 6.6, 2.85)
	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 2.2, 2.65)

	hide(&"wardrobe", &"costumes", Wall.W, 3.4)
	hide(&"wardrobe", &"costumes", Wall.S, 3.0)
	against(&"furniture/trunk_medium_a", &"costumes", Wall.W, 5.0)
	shelf_loot(&"helmet_knight", &"costumes", Wall.N, 5.6, 2.40)
	torch(&"costumes", Wall.N, 4.2)

	var powder := against(&"furniture/table_medium_long", &"makeup", Wall.W, 3.0)
	loot(&"coin_pouch", powder, -0.5, 0.3)
	on(powder, &"props/candle_triple", 0.6, -0.4)
	place(&"furniture/chair_a", &"makeup", 2.9, 3.0, -90)
	hide(&"wardrobe", &"makeup", Wall.S, 5.4)
	wall_loot(&"painting_portrait", &"makeup", Wall.N, 3.2, 2.25)
	torch(&"makeup", Wall.E, 5.0)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.N, 5.0))
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"bedroom", Wall.E, 4.4))
	shelf_loot(&"necklace", &"bedroom", Wall.W, 5.0, 2.20)
	hide(&"wardrobe", &"bedroom", Wall.S, 5.2)
	torch(&"bedroom", Wall.E, 6.0)

	hide(&"chest", &"scenery", Wall.W, 3.3)
	torch(&"scenery", Wall.W, 4.5)

	hide(&"curtain", &"guard", Wall.W, 2.0)
	torch(&"guard", Wall.N, 3.2)
	against(&"furniture/stool_rustic", &"dungeon", Wall.N, 3.0)
	jail(&"dungeon", 2.4, 2.4, -90)

	against(&"furniture/kitchen_stove", &"buffet", Wall.E, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"buffet", Wall.E, 4.2)
	loot(&"tray_silver", counter)
	on(against(&"furniture/kitchen_counter", &"buffet", Wall.N, 5.0), &"props/plate_stack")
	shelf_loot(&"goblet_gold", &"buffet", Wall.W, 3.0, 2.40)
	hide(&"wardrobe", &"buffet", Wall.S, 3.4)
	torch(&"buffet", Wall.W, 4.4)

func _boxes() -> void:
	for id: StringName in [&"left_boxes", &"right_boxes"]:
		var outer := Wall.W if id == &"left_boxes" else Wall.E
		var facing := 90.0 if id == &"left_boxes" else -90.0
		for z: float in [3.0, 7.0, 11.0, 15.0]:
			place(&"furniture/armchair", id, 4.4 if facing > 0.0 else 3.6, z, facing)
		hide(&"curtain", id, outer, 5.0)
		hide(&"curtain", id, outer, 17.0)
		hide(&"wardrobe", id, outer, 21.4)
		torch(id, outer, 9.0)
		torch(id, outer, 13.0)
	shelf_loot(&"globe", &"left_boxes", Wall.N, 2.0, 2.20)
	shelf_loot(&"jewel_egg", &"left_boxes", Wall.S, 4.0, 2.65)
	shelf_loot(&"mantel_clock", &"right_boxes", Wall.N, 6.0, 2.20)
	shelf_loot(&"goblet_gold", &"right_boxes", Wall.S, 4.0, 2.85)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"right_boxes", Wall.S, 6.4))
	chandelier(&"balcony", 16.0, 3.2)
	for x: float in [11.0, 21.0]:
		var buffet := place(&"furniture/table_medium_tablecloth", &"balcony", x, 3.6)
		on(buffet, &"props/plate_stack", -0.4, 0.2)
		on(buffet, &"props/candle_triple", 0.35, -0.1)
		place(&"furniture/chair_a", &"balcony", x - 1.4, 3.6, 90)
		place(&"furniture/chair_a", &"balcony", x + 1.4, 3.6, -90)
	hide(&"curtain", &"balcony", Wall.S, 16.0)
	wall_loot(&"painting_cat", &"balcony", Wall.S, 11.4, 2.40)
	wall_loot(&"painting_landscape", &"balcony", Wall.S, 20.6, 2.25)

## Seyircinin görmediği yerler: ışık köprüsü, peruk atölyesi ve sahnenin altı.
func _hidden() -> void:
	for x: float in [3.4, 9.4, 15.4]:
		on(place(&"furniture/barrel_small", &"light_bridge", x, 6.6), &"props/lantern")
	against(&"furniture/crates_stacked", &"light_bridge", Wall.N, 12.0)
	hide(&"wardrobe", &"light_bridge", Wall.N, 5.0)
	hide(&"chest", &"light_bridge", Wall.S, 22.0)
	shelf_loot(&"mantel_clock", &"light_bridge", Wall.N, 17.0, 2.40)
	torch(&"light_bridge", Wall.N, 8.0)

	# Peruk askısı niyetine bir büst.
	loot(&"bust_marble", against(&"furniture/pedestal", &"wigs", Wall.N, 3.0))
	var wigs := against(&"furniture/table_medium_long", &"wigs", Wall.S, 6.4)
	on(wigs, &"props/cloth_folded", -0.6)
	on(wigs, &"props/candle", 0.6)
	shelf_loot(&"figurine", &"wigs", Wall.N, 9.4, 2.65)
	hide(&"wardrobe", &"wigs", Wall.N, 5.6)
	hide(&"chest", &"wigs", Wall.S, 10.0)
	torch(&"wigs", Wall.S, 3.6)

	# Sahnenin altı: eski dekorlar arasında birinin gizli köşesi; maskesi rafta durur.
	place(&"decor/rowboat", &"understage", 6.4, 9.0, 70)
	place(&"decor/rocking_horse", &"understage", 11.6, 6.0, 30)
	place(&"decor/scarecrow", &"understage", 3.4, 6.4, 140)
	place(&"decor/clockwork_box", &"understage", 17.4, 5.8)
	place(&"furniture/trunk_large_a", &"understage", 15.6, 6.6, 25)
	against(&"furniture/crates_stacked", &"understage", Wall.S, 14.0)
	place(&"furniture/couch", &"understage", 25.4, 8.6, -90)
	place(&"decor/candelabra_floor", &"understage", 23.4, 10.6)
	place(&"decor/candelabra_floor", &"understage", 23.4, 6.6)
	place(&"furniture/rug_oval_a", &"understage", 23.6, 8.6)
	shelf_loot(&"golden_mask", &"understage", Wall.E, 8.0, 2.65)
	loot(&"candelabra_silver", against(&"furniture/box_small", &"understage", Wall.S, 18.6))
	hide(&"wardrobe", &"understage", Wall.S, 21.0)
	hide(&"curtain", &"understage", Wall.W, 9.6)
	hide(&"chest", &"understage", Wall.S, 11.0)
	torch(&"understage", Wall.S, 16.6)
	torch(&"understage", Wall.N, 14.0)
	torch(&"understage", Wall.E, 5.6)

func _outside() -> void:
	getaway(&"courtyard", 24.0, 8.8)
	place(&"structure/well", &"courtyard", 9.0, 7.0)
	for x: float in [3.6, 37.0, 44.0]:
		place(&"structure/tree", &"courtyard", x, 6.4, x * 40.0)
	for x: float in [13.4, 34.6]:
		place(&"structure/hedge", &"courtyard", x, 2.6, 90)
	torch(&"courtyard", Wall.N, 19.2)
	torch(&"courtyard", Wall.N, 28.8)

## Orkestranın çalgıları: bir kısmı sahnenin önünde, yedekleri çalgı odasında.
func _decor() -> void:
	place(&"decor/timpani", &"auditorium", 11.4, 1.4)
	place(&"decor/timpani", &"auditorium", 12.4, 1.1)
	place(&"decor/cello", &"auditorium", 20.0, 1.3, 160)
	place(&"decor/music_stand", &"auditorium", 20.4, 2.4, 170)
	place(&"decor/music_stand", &"auditorium", 11.8, 2.5, 190)

	against(&"decor/cello", &"instruments", Wall.W, 4.6)
	against(&"decor/cello", &"instruments", Wall.W, 5.6)
	against(&"decor/timpani", &"instruments", Wall.S, 6.0)
	against(&"decor/timpani", &"instruments", Wall.S, 7.0)
	against(&"decor/music_stand", &"instruments", Wall.N, 5.0)
	place(&"decor/music_stand", &"rehearsal", 2.6, 2.8, 20)
	for along: float in [7.2, 23.4]:
		against(&"decor/candelabra_floor", &"stage", Wall.N, along)
	against(&"decor/candelabra_floor", &"foyer", Wall.N, 20.6)
	against(&"decor/candelabra_floor", &"bedroom", Wall.N, 7.0)
