extends LevelLayout
## 10. gün: Ejderha Şatosu. Üç katlı salonun ortasında altın yığını ve üstünde uyuyan ejderha.
## Salonu iki halka çevreler: altta odalar, üstte balkonlar. Hazine, iki kilitli kapının arkasında.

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
	room("K", &"kitchen", "Mutfak", TILE)
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("N", &"nave", "Giriş Salonu", TILE)
	room("U", &"guest", "Misafir Odası")
	room("Z", &"north_balcony", "Kuzey Balkonu", DARK_WOOD)
	room("Q", &"west_balcony", "Batı Balkonu", DARK_WOOD)
	room("R", &"east_balcony", "Doğu Balkonu", DARK_WOOD)
	room("W", &"south_balcony", "Güney Balkonu", DARK_WOOD)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"OOOEEEEEETTT",
		"OOOEEEEEETTT",
		"LLLHHHHHHBBB",
		"LLLHHHHHHBBB",
		"LLLHHHHHHBBB",
		"AAAHHHHHHKKK",
		"AAAHHHHHHKKK",
		"GGJNNNNNNUUU",
		"GGJNNNNNNUUU",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
	])
	floor_plan(1, [
		"...eeeeeettt",
		"ZZZZZZZZZZZZ",
		"lQQhhhhhhRRR",
		"lQQhhhhhhRRR",
		"QQQhhhhhhRRR",
		"QQQhhhhhhRRk",
		"QQQhhhhhhRRk",
		"WWWWWWWWWWWW",
	])
	floor_plan(2, [
		"............",
		"............",
		"...hhhhhh...",
		"...hhhhhh...",
		"...hhhhhh...",
		"...hhhhhh...",
		"...hhhhhh...",
	])
	_passages()
	_hoard()
	_north()
	_sides()
	_south()
	_balconies()
	_outside()
	_decor()
	patrol([&"bedroom", &"back", &"banquet", &"kitchen", &"guest", &"nave", &"hoard", &"armory", &"library",
		&"west_balcony", &"south_balcony", &"east_balcony", &"north_balcony", &"treasury", &"guard"])

func _passages() -> void:
	stairs_up(&"library", Vector2i(0, 2), Vector2i.DOWN)
	stairs_up(&"kitchen", Vector2i(11, 6), Vector2i.UP)
	locked_door(&"voice_door", &"back", &"treasury", 0, { "voice": &"deep" })
	locked_door(&"height_gate", &"banquet", &"treasury", 0, { "height": 1.60 })
	# Sahip yarıktan sığmaz, arka galeriye kütüphaneden ve salondan dolaşır.
	gap(&"bedroom", &"back", 0)
	door(&"bedroom", &"library", 1)
	wide(&"back", &"hoard", 1)
	wide(&"back", &"hoard", 4)
	door(&"library", &"hoard", 1)
	door(&"library", &"armory", 1)
	door(&"banquet", &"hoard", 1)
	door(&"banquet", &"kitchen", 0)
	door(&"armory", &"hoard", 0)
	door(&"armory", &"guard", 0)
	door(&"kitchen", &"hoard", 1)
	door(&"kitchen", &"guest", 0)
	cell_door(&"guard", &"dungeon", 0)
	door(&"guard", &"courtyard", 0)
	wide(&"nave", &"hoard", 2)
	wide(&"nave", &"hoard", 3)
	door(&"guest", &"nave", 0)
	wide(&"nave", &"courtyard", 2)
	wide(&"nave", &"courtyard", 3)
	crawl(&"guest", &"courtyard", 2)
	# Balkon halkası; üç kırık korkuluktan salona atlanır.
	door(&"north_balcony", &"west_balcony", 1)
	door(&"north_balcony", &"east_balcony", 1)
	door(&"south_balcony", &"west_balcony", 1)
	door(&"south_balcony", &"east_balcony", 0)
	for id: StringName in [&"north_balcony", &"west_balcony", &"east_balcony", &"south_balcony"]:
		rail(id, &"hoard")
	rail_break(&"north_balcony", &"hoard", 0)
	rail_break(&"west_balcony", &"hoard", 4)
	rail_break(&"east_balcony", &"hoard", 0)

func _hoard() -> void:
	# Altının üstünde her adım üç kat duyulur; ejderha horlarken yürünür.
	var dragon := hazard(&"dragon", &"hoard", 12.0, 9.6)
	dragon.zone = area(&"hoard", 0.5, 0.5, 23.0, 19.0, 8.0)
	hazard_area(&"gold_floor", &"hoard", Rect2(6.4, 5.0, 11.2, 9.4))
	floor_loot(&"chest_gold", &"hoard", 7.4, 8.0, -90)
	floor_loot(&"coin_stack_large", &"hoard", 16.4, 7.4)
	floor_loot(&"coin_stack_large", &"hoard", 15.6, 12.8, 40)
	for x: float in [3.6, 20.4]:
		for z: float in [5.0, 15.0]:
			for level in 3:
				place(&"structure/pillar", &"hoard", x, z, 0, level * STOREY)
	shelf_loot(&"sword_jeweled", &"hoard", Wall.W, 9.0, 2.65)
	shelf_loot(&"scepter", &"hoard", Wall.E, 9.0, 2.65)
	shelf_loot(&"crown", &"hoard", Wall.N, 12.0, 2.85)
	hide(&"curtain", &"hoard", Wall.S, 2.6)
	hide(&"curtain", &"hoard", Wall.S, 21.4)
	hide(&"wardrobe", &"hoard", Wall.N, 21.6)
	torch(&"hoard", Wall.N, 9.0)
	torch(&"hoard", Wall.N, 15.0)
	torch(&"hoard", Wall.S, 6.0)
	torch(&"hoard", Wall.S, 18.0)

func _north() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.0))
	tool(&"key", against(&"furniture/cabinet_small", &"bedroom", Wall.W, 5.4))
	shelf_loot(&"necklace", &"bedroom", Wall.N, 6.0, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.S, 9.6)
	place(&"furniture/rug_oval_a", &"bedroom", 6.4, 4.0)
	torch(&"bedroom", Wall.N, 8.4)

	fireplace(&"back", Wall.N, 12.0)
	wall_loot(&"painting_landscape", &"back", Wall.N, 7.0, 2.25)
	wall_loot(&"painting_portrait", &"back", Wall.N, 3.0, 2.40)
	floor_loot(&"grandfather_clock", &"back", 14.6, 0.8)
	hide(&"wardrobe", &"back", Wall.S, 12.0)
	torch(&"back", Wall.S, 9.6)
	torch(&"back", Wall.S, 14.4)
	shelf_loot(&"crown", &"back", Wall.N, 9.6, 2.65)
	shelf_loot(&"statue_golden_cat", &"back", Wall.N, 17.0, 2.85)
	shelf_loot(&"bust_marble", &"back", Wall.N, 21.0, 2.65)

	shelf_loot(&"gem_ruby", &"treasury", Wall.N, 3.6, 2.40)
	shelf_loot(&"gem_emerald", &"treasury", Wall.W, 5.2, 2.65)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 5.0, 2.85)
	hide(&"chest", &"treasury", Wall.S, 8.0)
	torch(&"treasury", Wall.N, 8.0)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 9.8, 2.65)
	shelf_loot(&"crown", &"treasury", Wall.E, 2.0, 2.85)

func _sides() -> void:
	loot(&"globe", against(&"furniture/bookcase_tall", &"library", Wall.N, 9.6))
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 7.6, 5.4), -0.4)
	place(&"furniture/armchair", &"library", 5.4, 7.6, 90)
	shelf_loot(&"ring_box", &"library", Wall.E, 9.6, 2.40)
	hide(&"wardrobe", &"library", Wall.S, 9.4)
	torch(&"library", Wall.E, 3.6)

	against(&"furniture/armor_stand", &"armory", Wall.W, 3.6)
	against(&"furniture/armor_stand", &"armory", Wall.W, 5.6)
	loot(&"helmet_knight", against(&"furniture/box_small", &"armory", Wall.S, 6.0))
	wall_loot(&"sword_shield_gold", &"armory", Wall.S, 9.4, 2.30)
	hide(&"chest", &"armory", Wall.N, 3.4)
	torch(&"armory", Wall.N, 8.6)

	var table := place(&"furniture/table_long_tablecloth", &"banquet", 6.4, 7.2, 90)
	loot(&"candelabra_silver", table, -0.4, -0.6)
	on(table, &"props/plate_food_a", 0.0, 0.8)
	shelf_loot(&"goblet_gold", &"banquet", Wall.E, 4.0, 2.40)
	wall_loot(&"painting_portrait", &"banquet", Wall.E, 9.0, 2.40)
	hide(&"curtain", &"banquet", Wall.N, 9.4)
	torch(&"banquet", Wall.S, 6.0)
	# Kedi, boy ölçer kapının önünde uyur.
	hazard(&"cat", &"banquet", 3.4, 3.4, 180)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.S, 6.4)
	tool(&"milk", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 5.4))
	loot(&"tray_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 7.4))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 3.4, 2.20)
	hide(&"chest", &"kitchen", Wall.S, 3.8)
	torch(&"kitchen", Wall.S, 5.1)

func _south() -> void:
	hide(&"chest", &"guard", Wall.W, 4.0)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 5.0))
	shelf_loot(&"helmet_knight", &"guard", Wall.S, 5.6, 2.40)
	torch(&"guard", Wall.W, 5.8)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 3.8, -90)

	for x: float in [5.6, 18.4]:
		place(&"structure/pillar_decorated", &"nave", x, 4.0, 90)
	floor_loot(&"vase_tall", &"nave", 19.6, 0.9)
	wall_loot(&"painting_cat", &"nave", Wall.S, 3.0, 2.25)
	hide(&"curtain", &"nave", Wall.N, 2.4)
	hide(&"wardrobe", &"nave", Wall.S, 21.0)
	torch(&"nave", Wall.N, 7.4)
	torch(&"nave", Wall.N, 16.6)

	hide(&"bed", &"guest", Wall.E, 4.0)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.S, 4.0))
	shelf_loot(&"mantel_clock", &"guest", Wall.N, 5.6, 2.40)
	torch(&"guest", Wall.N, 7.6)

func _balconies() -> void:
	hide(&"curtain", &"north_balcony", Wall.N, 14.0)
	hide(&"curtain", &"north_balcony", Wall.N, 34.0)
	shelf_loot(&"goblet_gold", &"north_balcony", Wall.N, 24.0, 2.65)
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"north_balcony", Wall.W, 1.4))
	torch(&"north_balcony", Wall.N, 10.0)
	torch(&"north_balcony", Wall.N, 38.0)
	hide(&"wardrobe", &"west_balcony", Wall.W, 14.0)
	wall_loot(&"painting_landscape", &"west_balcony", Wall.W, 17.4, 2.30)
	torch(&"west_balcony", Wall.W, 11.4)
	hide(&"curtain", &"east_balcony", Wall.E, 4.4)
	shelf_loot(&"gem_sapphire", &"east_balcony", Wall.E, 8.0, 2.65)
	torch(&"east_balcony", Wall.E, 10.0)
	hide(&"curtain", &"south_balcony", Wall.S, 24.0)
	hide(&"chest", &"south_balcony", Wall.S, 40.0)
	shelf_loot(&"mantel_clock", &"south_balcony", Wall.S, 14.0, 2.40)
	loot(&"coin_stack_small", against(&"furniture/pedestal", &"south_balcony", Wall.E, 2.0))
	torch(&"south_balcony", Wall.S, 18.0)
	torch(&"south_balcony", Wall.S, 30.0)

func _outside() -> void:
	getaway(&"courtyard", 24.0, 8.8)
	place(&"structure/well", &"courtyard", 9.0, 7.0)
	for x: float in [3.4, 38.0, 44.4]:
		place(&"structure/tree", &"courtyard", x, 8.4, x * 19.0)
	for x: float in [15.0, 33.0]:
		place(&"structure/pillar", &"courtyard", x, 3.4)
	torch(&"courtyard", Wall.N, 19.6)
	torch(&"courtyard", Wall.N, 28.4)

## Ejderhanın yatağı: altın tepeleri ve salona girerken altından geçilen kemer.
func _decor() -> void:
	place(&"decor/gold_pile_large", &"hoard", 7.4, 12.2)
	place(&"decor/gold_pile_large", &"hoard", 17.4, 10.2, 90)
	place(&"decor/gold_pile_large", &"hoard", 7.4, 4.4, 180)
	for at: Vector2 in [Vector2(15.6, 4.6), Vector2(17.0, 14.4), Vector2(10.6, 13.8), Vector2(4.9, 8.4)]:
		place(&"decor/gold_pile_small", &"hoard", at.x, at.y, at.x * 50.0)
	place(&"decor/dragon_arch", &"hoard", 12.0, 16.6)

	place(&"decor/gold_pile_small", &"treasury", 6.0, 3.8, 30)
	place(&"decor/gold_pile_small", &"treasury", 8.3, 4.6, 200)
	place(&"decor/gold_pile_small", &"back", 21.4, 5.4, 70)
