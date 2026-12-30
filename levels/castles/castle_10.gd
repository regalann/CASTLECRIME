extends LevelLayout
## 10. gün: Ejderha Şatosu. Üç katlı salonun ortasında altın yığını ve üstünde uyuyan ejderha.
## Salonu iki halka çevreler: altta odalar, üstte balkonlar. En tepede ejderhayı gözleyen kule.
## Hazine, iki kilitli kapının arkasında.

func _define() -> void:
	title = "Ejderha Şatosu"
	facades = [&"structure/wall_arched", &"structure/wall_archedwindow_gated", &"structure/wall", &"structure/wall_archedwindow_open"]
	inner_walls = [&"structure/wall_arched", &"structure/wall", &"structure/wall_cracked"]
	room("O", &"bedroom", "Ejderha Terbiyecisinin Odası")
	room("E", &"back", "Arka Galeri", DARK_WOOD)
	room("T", &"treasury", "Kral Hazinesi", TILE)
	room("L", &"library", "Ninni Kütüphanesi", DARK_WOOD)
	room("H", &"hoard", "Ejderhanın Salonu", TILE)
	room("B", &"banquet", "Ziyafet Odası")
	room("A", &"armory", "Silah Odası", TILE)
	room("D", &"forge", "Demirci Ocağı", DIRT)
	room("K", &"kitchen", "Mutfak", TILE)
	room("V", &"feed_store", "Ejderha Yemliği", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("N", &"nave", "Giriş Salonu", TILE)
	room("U", &"guest", "Misafir Odası")
	room("I", &"hatchery", "Kuluçka Odası")
	room("P", &"trophies", "Kupa Odası")
	room("M", &"music", "Ninni Odası")
	room("Z", &"north_balcony", "Kuzey Balkonu", DARK_WOOD)
	room("Q", &"west_balcony", "Batı Balkonu", DARK_WOOD)
	room("R", &"east_balcony", "Doğu Balkonu", DARK_WOOD)
	room("W", &"south_balcony", "Güney Balkonu", DARK_WOOD)
	room("X", &"tower", "Gözcü Kulesi", DARK_WOOD)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"OOOOEEEEEEETTTT",
		"OOOOEEEEEEETTTT",
		"LLLLHHHHHHHBBBB",
		"LLLLHHHHHHHBBBB",
		"LLLLHHHHHHHBBBB",
		"AAAAHHHHHHHKKVV",
		"AAAAHHHHHHHKKVV",
		"DDGGHHHHHHHKKVV",
		"DDGGNNNNNNNUUUU",
		"DDJGNNNNNNNUUUU",
		"YYYYYYYYYYYYYYY",
		"YYYYYYYYYYYYYYY",
		"YYYYYYYYYYYYYYY",
	])
	floor_plan(1, [
		"IIIIeeeeeeetttt",
		"IIIIZZZZZZZZZZZ",
		"lQQQhhhhhhhRMMM",
		"lQQQhhhhhhhRMMM",
		"QQQQhhhhhhhRMMM",
		"PPPQhhhhhhhRRRR",
		"PPPQhhhhhhhRRRv",
		"PPPQhhhhhhhRRRv",
		"WWWWWWWWWWWWWWW",
		"....nnnnnnn....",
	])
	floor_plan(2, [
		"...............",
		"...............",
		"....hhhhhhhXXXX",
		"....hhhhhhhXXXX",
		"....hhhhhhhXXXX",
		"....hhhhhhhXXXX",
		"....hhhhhhhrrr.",
		"....hhhhhhhrrr.",
	])
	_passages()
	_hoard()
	_north()
	_west()
	_east()
	_south()
	_balconies()
	_upper_rooms()
	_outside()
	_decor()
	safe(&"back", Wall.N, 9.6)
	patrol([&"bedroom", &"back", &"banquet", &"kitchen", &"feed_store", &"guest", &"nave", &"hoard", &"armory", &"forge", &"library",
		&"west_balcony", &"trophies", &"south_balcony", &"east_balcony", &"tower", &"music", &"north_balcony", &"hatchery",
		&"treasury", &"guard"])

func _passages() -> void:
	stairs_up(&"library", Vector2i(0, 2), Vector2i.DOWN)
	stairs_up(&"feed_store", Vector2i(14, 7), Vector2i.UP)
	stairs_up(&"east_balcony", Vector2i(12, 7), Vector2i.UP)
	locked_door(&"voice_door", &"back", &"treasury", 0, { "voice": &"deep" })
	locked_door(&"height_gate", &"banquet", &"treasury", 0, { "height": 1.60 })
	# Sahip yarıktan sığmaz, arka galeriye kütüphaneden ve salondan dolaşır.
	gap(&"bedroom", &"back", 0)
	door(&"bedroom", &"library", 1)
	wide(&"back", &"hoard", 1)
	wide(&"back", &"hoard", 5)
	door(&"library", &"hoard", 1)
	door(&"library", &"armory", 1)
	door(&"banquet", &"hoard", 1)
	door(&"banquet", &"kitchen", 0)
	door(&"banquet", &"feed_store", 0)
	door(&"armory", &"hoard", 0)
	door(&"armory", &"guard", 0)
	door(&"armory", &"forge", 0)
	door(&"forge", &"courtyard", 1)
	door(&"kitchen", &"hoard", 1)
	door(&"kitchen", &"guest", 0)
	door(&"feed_store", &"kitchen", 2)
	door(&"feed_store", &"guest", 0)
	cell_door(&"guard", &"dungeon", 0)
	door(&"guard", &"courtyard", 0)
	door(&"guard", &"nave", 0)
	door(&"guest", &"nave", 0)
	for nth in [2, 3, 4]:
		wide(&"nave", &"hoard", nth)
		wide(&"nave", &"courtyard", nth)
	crawl(&"guest", &"courtyard", 2)
	# Balkon halkası; kırık korkuluklardan salona atlanır.
	door(&"hatchery", &"north_balcony")
	door(&"hatchery", &"west_balcony", 0)
	door(&"trophies", &"west_balcony", 1)
	door(&"trophies", &"south_balcony", 1)
	door(&"music", &"north_balcony", 1)
	door(&"music", &"east_balcony", 1)
	door(&"north_balcony", &"east_balcony")
	door(&"south_balcony", &"west_balcony")
	door(&"south_balcony", &"east_balcony", 0)
	for id: StringName in [&"north_balcony", &"west_balcony", &"east_balcony", &"south_balcony", &"tower"]:
		rail(id, &"hoard")
	rail_break(&"north_balcony", &"hoard", 0)
	rail_break(&"west_balcony", &"hoard", 4)
	rail_break(&"east_balcony", &"hoard", 0)
	rail(&"south_balcony", &"nave")
	rail_break(&"south_balcony", &"nave", 3)
	rail(&"tower", &"east_balcony")
	rail_break(&"tower", &"east_balcony", 0)

func _hoard() -> void:
	# Altının üstünde her adım üç kat duyulur; ejderha horlarken yürünür.
	var dragon := hazard(&"dragon", &"hoard", 14.0, 11.0)
	dragon.zone = area(&"hoard", 0.5, 0.5, 27.0, 23.0, 8.0)
	hazard_area(&"gold_floor", &"hoard", Rect2(8.4, 6.4, 11.2, 9.4))
	floor_loot(&"chest_gold", &"hoard", 9.4, 9.4, -90)
	floor_loot(&"coin_stack_large", &"hoard", 18.4, 8.8)
	floor_loot(&"coin_stack_large", &"hoard", 17.6, 14.2, 40)
	for x: float in [4.0, 24.0]:
		for z: float in [5.4, 12.0, 18.6]:
			for level in 3:
				place(&"structure/pillar", &"hoard", x, z, 0, level * STOREY)
	chandelier(&"hoard", 7.4, 17.0)
	chandelier(&"hoard", 20.6, 17.0)
	shelf_loot(&"sword_jeweled", &"hoard", Wall.W, 10.0, 2.65)
	shelf_loot(&"scepter", &"hoard", Wall.E, 10.0, 2.65)
	shelf_loot(&"crown", &"hoard", Wall.N, 14.0, 2.85)
	hide(&"curtain", &"hoard", Wall.S, 2.6)
	hide(&"curtain", &"hoard", Wall.S, 25.4)
	hide(&"wardrobe", &"hoard", Wall.N, 25.8)
	hide(&"wardrobe", &"hoard", Wall.N, 2.2)
	torch(&"hoard", Wall.N, 10.4)
	torch(&"hoard", Wall.N, 17.6)
	torch(&"hoard", Wall.S, 6.0)
	torch(&"hoard", Wall.S, 22.0)
	torch(&"hoard", Wall.W, 18.0)
	torch(&"hoard", Wall.E, 14.6)

func _north() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.0))
	tool(&"key", against(&"furniture/cabinet_small", &"bedroom", Wall.W, 5.4))
	shelf_loot(&"necklace", &"bedroom", Wall.N, 6.0, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.S, 12.6)
	hide(&"curtain", &"bedroom", Wall.N, 13.4)
	place(&"furniture/rug_oval_a", &"bedroom", 7.4, 4.0)
	place(&"furniture/armchair", &"bedroom", 10.8, 3.4, -60)
	torch(&"bedroom", Wall.N, 8.4)
	torch(&"bedroom", Wall.S, 9.6)

	fireplace(&"back", Wall.N, 14.0)
	wall_loot(&"painting_portrait", &"back", Wall.N, 3.4, 2.40)
	wall_loot(&"painting_landscape", &"back", Wall.N, 7.4, 2.25)
	floor_loot(&"grandfather_clock", &"back", 17.0, 0.8)
	hide(&"wardrobe", &"back", Wall.S, 14.0)
	hide(&"curtain", &"back", Wall.N, 24.6)
	torch(&"back", Wall.S, 10.6)
	torch(&"back", Wall.S, 17.4)
	torch(&"back", Wall.N, 5.4)
	shelf_loot(&"crown", &"back", Wall.N, 11.0, 2.65)
	shelf_loot(&"statue_golden_cat", &"back", Wall.N, 20.0, 2.85)
	shelf_loot(&"bust_marble", &"back", Wall.S, 25.6, 2.40)

	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 3.6, 2.40)
	shelf_loot(&"gem_emerald", &"treasury", Wall.W, 5.2, 2.65)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 5.4, 2.65)
	shelf_loot(&"gold_bar", &"treasury", Wall.S, 10.0, 2.40)
	hide(&"chest", &"treasury", Wall.S, 13.0)
	hide(&"curtain", &"treasury", Wall.E, 5.4)
	torch(&"treasury", Wall.N, 7.6)
	torch(&"treasury", Wall.S, 7.8)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 10.4, 2.65)
	shelf_loot(&"crown", &"treasury", Wall.E, 2.0, 2.85)

func _west() -> void:
	loot(&"globe", against(&"furniture/bookcase_tall", &"library", Wall.N, 10.4))
	against(&"furniture/bookcase_tall", &"library", Wall.N, 12.3)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 9.0, 5.4), -0.4)
	place(&"furniture/armchair", &"library", 6.6, 8.0, 90)
	shelf_loot(&"ring_box", &"library", Wall.E, 10.0, 2.40)
	hide(&"wardrobe", &"library", Wall.S, 12.4)
	hide(&"curtain", &"library", Wall.S, 3.0)
	torch(&"library", Wall.E, 3.6)
	torch(&"library", Wall.S, 9.4)

	against(&"furniture/armor_stand", &"armory", Wall.W, 3.6)
	against(&"furniture/armor_stand", &"armory", Wall.W, 5.6)
	loot(&"helmet_knight", against(&"furniture/box_small", &"armory", Wall.S, 6.0))
	wall_loot(&"sword_shield_gold", &"armory", Wall.S, 13.4, 2.30)
	floor_loot(&"suit_of_armor", &"armory", 14.9, 5.2, -90)
	hide(&"chest", &"armory", Wall.N, 3.4)
	hide(&"wardrobe", &"armory", Wall.N, 11.6)
	torch(&"armory", Wall.N, 9.0)
	torch(&"armory", Wall.S, 4.2)

	# Demirci, hırsız yakalandığı gün kafesin parmaklıklarını burada dövdü.
	fireplace(&"forge", Wall.W, 6.4)
	place(&"decor/cauldron", &"forge", 3.4, 8.4)
	against(&"furniture/barrel_large", &"forge", Wall.W, 9.4)
	against(&"furniture/armor_stand", &"forge", Wall.E, 9.4)
	shelf_loot(&"sword_jeweled", &"forge", Wall.E, 6.4, 2.65)
	hide(&"chest", &"forge", Wall.E, 2.8)
	hide(&"wardrobe", &"forge", Wall.S, 2.4)
	torch(&"forge", Wall.E, 4.6)

	hide(&"wardrobe", &"guard", Wall.W, 3.0)
	loot(&"dagger", against(&"furniture/table_small", &"guard", Wall.N, 5.6))
	torch(&"guard", Wall.W, 5.4)
	against(&"furniture/stool_rustic", &"dungeon", Wall.S, 0.9)
	jail(&"dungeon", 2.2, 2.4, 180)

func _east() -> void:
	var table := place(&"furniture/table_long_tablecloth", &"banquet", 8.6, 7.2, 90)
	loot(&"candelabra_silver", table, -0.4, -0.6)
	on(table, &"props/plate_food_a", 0.0, 0.8)
	for x: float in [7.6, 9.6]:
		place(&"furniture/chair_a", &"banquet", x, 8.4, 180)
	shelf_loot(&"goblet_gold", &"banquet", Wall.E, 4.0, 2.40)
	wall_loot(&"painting_portrait", &"banquet", Wall.E, 9.0, 2.40)
	hide(&"curtain", &"banquet", Wall.N, 9.4)
	hide(&"wardrobe", &"banquet", Wall.S, 13.6)
	torch(&"banquet", Wall.S, 4.4)
	torch(&"banquet", Wall.N, 13.0)
	# Kedi, boy ölçer kapının önünde uyur.
	hazard(&"cat", &"banquet", 3.4, 3.4, 180)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.8)
	tool(&"milk", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.8))
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 6.8))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 3.0, 2.20)
	hide(&"chest", &"kitchen", Wall.W, 8.3)
	torch(&"kitchen", Wall.S, 5.0)

	# Yemlik: ejderhanın haftalık öğünü fıçılarda durur, merdiveni balkona çıkar.
	against(&"furniture/barrel_large", &"feed_store", Wall.W, 3.6)
	against(&"furniture/crates_stacked", &"feed_store", Wall.N, 6.4)
	place(&"props/corn_sack", &"feed_store", 5.0, 1.0)
	shelf_loot(&"spice_box", &"feed_store", Wall.W, 6.6, 2.40)
	hide(&"chest", &"feed_store", Wall.S, 4.6)
	torch(&"feed_store", Wall.W, 8.0)

	hide(&"bed", &"guest", Wall.E, 4.0)
	against(&"furniture/cabinet_small", &"guest", Wall.S, 6.0)
	shelf_loot(&"mantel_clock", &"guest", Wall.N, 6.0, 2.40)
	hide(&"wardrobe", &"guest", Wall.S, 13.4)
	place(&"furniture/rug_oval_a", &"guest", 8.0, 4.2)
	torch(&"guest", Wall.N, 7.6)
	torch(&"guest", Wall.S, 4.0)

func _south() -> void:
	for x: float in [7.4, 20.6]:
		place(&"structure/pillar_decorated", &"nave", x, 4.0, 90)
	floor_loot(&"vase_tall", &"nave", 22.6, 0.9)
	wall_loot(&"painting_cat", &"nave", Wall.S, 3.4, 2.25)
	hide(&"curtain", &"nave", Wall.N, 2.4)
	hide(&"wardrobe", &"nave", Wall.S, 25.0)
	hide(&"curtain", &"nave", Wall.N, 25.6)
	torch(&"nave", Wall.N, 7.4)
	torch(&"nave", Wall.N, 20.6)
	torch(&"nave", Wall.S, 7.2)
	torch(&"nave", Wall.S, 20.8)

func _balconies() -> void:
	hide(&"curtain", &"north_balcony", Wall.N, 10.0)
	hide(&"curtain", &"north_balcony", Wall.N, 34.0)
	shelf_loot(&"goblet_gold", &"north_balcony", Wall.N, 18.0, 2.65)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"north_balcony", Wall.E, 2.0))
	for x: float in [6.0, 14.0, 26.0, 40.0]:
		torch(&"north_balcony", Wall.N, x)
	hide(&"wardrobe", &"west_balcony", Wall.N, 10.4)
	wall_loot(&"painting_landscape", &"west_balcony", Wall.W, 10.0, 2.40)
	torch(&"west_balcony", Wall.N, 8.6)
	place(&"furniture/couch", &"west_balcony", 8.8, 6.0, 90)
	on(place(&"furniture/table_low", &"west_balcony", 10.7, 6.0, 90), &"props/book_set", 0.3)
	hide(&"curtain", &"east_balcony", Wall.E, 14.0)
	hide(&"curtain", &"south_balcony", Wall.S, 10.4)
	hide(&"chest", &"south_balcony", Wall.S, 52.0)
	shelf_loot(&"mantel_clock", &"south_balcony", Wall.S, 4.0, 2.40)
	for x: float in [7.0, 13.0, 47.0, 56.0]:
		torch(&"south_balcony", Wall.S, x)

func _upper_rooms() -> void:
	# Kuluçka: ateşin başında samanların üstünde altın bir yumurta. Ejderhanın mı, kazların mı, kimse bilmiyor.
	fireplace(&"hatchery", Wall.N, 8.0)
	place(&"decor/hay_bale", &"hatchery", 5.0, 3.0, 25)
	place(&"decor/hay_bale", &"hatchery", 11.4, 3.2, -30)
	shelf_loot(&"egg_golden", &"hatchery", Wall.N, 3.4, 2.65)
	hide(&"wardrobe", &"hatchery", Wall.W, 4.4)
	hide(&"curtain", &"hatchery", Wall.N, 13.0)
	torch(&"hatchery", Wall.S, 8.8)
	torch(&"hatchery", Wall.W, 6.6)

	shelf_loot(&"golden_mask", &"trophies", Wall.W, 4.0, 2.65)
	against(&"furniture/armor_stand", &"trophies", Wall.S, 2.0)
	for x: float in [3.0, 10.6]:
		against(&"props/banner_shield_red", &"trophies", Wall.N, x)
	hide(&"wardrobe", &"trophies", Wall.W, 8.0)
	hide(&"chest", &"trophies", Wall.S, 9.6)
	torch(&"trophies", Wall.W, 6.0)
	torch(&"trophies", Wall.E, 9.0)
	for x: float in [3.8, 8.4]:
		var inward := 90.0 if x < 6.0 else -90.0
		for z: float in [3.6, 8.4]:
			place(&"furniture/armor_stand", &"trophies", x, z, inward)
		on(place(&"furniture/pedestal", &"trophies", x, 6.0, inward), &"props/candle_triple")

	# Ninni odası: ejderhayı uyutan çalgıcılar burada prova yapar.
	place(&"decor/cello", &"music", 8.6, 8.4, -150)
	place(&"decor/music_stand", &"music", 7.4, 9.6, 30)
	place(&"decor/timpani", &"music", 9.6, 3.2)
	place(&"decor/clockwork_box", &"music", 4.0, 4.2)
	place(&"furniture/chair_a_wood", &"music", 3.4, 6.8, 180)
	place(&"furniture/chair_a_wood", &"music", 4.8, 6.8, 180)
	shelf_loot(&"figurine", &"music", Wall.N, 9.2, 2.40)
	hide(&"curtain", &"music", Wall.S, 3.0)
	hide(&"wardrobe", &"music", Wall.S, 10.4)
	torch(&"music", Wall.E, 9.0)
	torch(&"music", Wall.N, 3.6)

	shelf_loot(&"gem_sapphire", &"tower", Wall.N, 6.4, 2.65)
	loot(&"coin_pouch", place(&"furniture/table_rustic_small", &"tower", 8.4, 7.0))
	place(&"furniture/stool_rustic", &"tower", 7.4, 7.0)
	place(&"decor/cannon", &"tower", 5.0, 12.0)
	place(&"decor/cannonballs", &"tower", 6.3, 12.4)
	place(&"furniture/box_large", &"tower", 11.6, 11.0, 15)
	place(&"furniture/barrel_small", &"tower", 12.8, 11.6)
	place(&"furniture/crates_stacked", &"tower", 4.0, 3.8, 30)
	hide(&"wardrobe", &"tower", Wall.N, 11.0)
	hide(&"curtain", &"tower", Wall.E, 9.6)
	torch(&"tower", Wall.N, 8.8)
	torch(&"tower", Wall.E, 12.6)

func _outside() -> void:
	getaway(&"courtyard", 30.0, 8.8)
	place(&"structure/well", &"courtyard", 13.0, 7.0)
	for x: float in [3.4, 46.0, 56.0]:
		place(&"structure/tree", &"courtyard", x, 8.4, x * 19.0)
	for x: float in [21.0, 39.0]:
		place(&"structure/pillar", &"courtyard", x, 3.4)
	torch(&"courtyard", Wall.N, 23.4)
	torch(&"courtyard", Wall.N, 36.6)

## Ejderhanın yatağı: altın tepeleri ve salona girerken altından geçilen kemer.
func _decor() -> void:
	place(&"decor/gold_pile_large", &"hoard", 9.4, 13.6)
	place(&"decor/gold_pile_large", &"hoard", 19.4, 11.6, 90)
	place(&"decor/gold_pile_large", &"hoard", 9.4, 5.8, 180)
	for at: Vector2 in [Vector2(17.6, 6.0), Vector2(19.0, 15.8), Vector2(12.6, 15.2), Vector2(6.9, 9.8)]:
		place(&"decor/gold_pile_small", &"hoard", at.x, at.y, at.x * 50.0)
	place(&"decor/dragon_arch", &"hoard", 14.0, 20.0)

	place(&"decor/gold_pile_small", &"treasury", 8.0, 3.8, 30)
	place(&"decor/gold_pile_small", &"treasury", 10.3, 4.6, 200)
	place(&"decor/gold_pile_small", &"back", 24.6, 3.6, 70)
