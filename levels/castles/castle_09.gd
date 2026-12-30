extends LevelLayout
## 9. gün: Simyacı Şatosu. Basamak basamak kayan bir plan; altında sisli bir laboratuvar, üstünde gözlemevi.
## Yerde sis, hazinede ısıran sandıklar: burada kısalmak tehlikelidir.
## Mahzen üç odalı bir dolambaçtır; üst katta asma kat ile çırağın odası iki boşluğa birden bakar.

const CELLAR := -1

func _define() -> void:
	title = "Simyacı Şatosu"
	facades = [&"structure/wall", &"structure/wall_archedwindow_open", &"structure/wall_cracked"]
	inner_walls = [&"structure/wall", &"structure/wall_cracked", &"structure/wall_scaffold"]
	room("F", &"fog_lab", "Sis Laboratuvarı", TILE)
	room("Q", &"cellar", "Kazan Mahzeni", DIRT)
	room("I", &"potions", "İksir Deposu", TILE)
	room("O", &"bedroom", "Simyacının Yatak Odası")
	room("L", &"library", "Tılsım Kütüphanesi", DARK_WOOD)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("C", &"gallery", "Kâşifler Galerisi", DARK_WOOD)
	room("T", &"treasury", "Hazine Odası", TILE)
	room("V", &"greenhouse", "Zehir Serası", DIRT)
	room("K", &"kitchen", "Şurup Mutfağı", TILE)
	room("P", &"pantry", "Ot Kileri")
	room("X", &"laboratory", "Büyük Laboratuvar", TILE)
	room("R", &"study", "Deney Odası")
	room("E", &"foundry", "Altın Dökümhanesi", TILE)
	room("N", &"mezzanine", "Asma Kat", DARK_WOOD)
	room("A", &"apprentice", "Çırağın Odası")
	room("S", &"observatory", "Gözlemevi", DARK_WOOD)
	room("Y", &"courtyard", "Zehirli Bahçe", GRASS).open_sky = true
	floor_plan(CELLAR, [
		"....FFFFF......",
		"....FFFFF......",
		"...QQQIII......",
		"...QQQIII......",
		"...QQQIII......",
		"...QQQ.........",
	])
	floor_plan(0, [
		"OOOOLLLLL......",
		"OOOOffLLL......",
		"JGGCCCCCCTTTT..",
		"GGGCCCCCCTTTT..",
		".VVqKKKXXXXXRRR",
		".VVqKKKXXXXXRRR",
		".VVPPPPXXXXXEEE",
		".VVPPPPXXXXXEEE",
		"YYYYYYYYYYYYYYY",
		"YYYYYYYYYYYYYYY",
		"YYYYYYYYYYYYYYY",
	])
	floor_plan(1, [
		"...............",
		"...............",
		"...NNNNNNtttt..",
		"...ccNNNNtttt..",
		".vvAAAAxxxxxSSS",
		".vvAAAAxxxxxSSS",
		".vvAAAAxxxxxSSS",
		".vv....xxxxxSSS",
	])
	floor_plan(2, [
		"...............",
		"...............",
		"...............",
		"...............",
		"............sss",
		"............sss",
		"............sss",
		"............sss",
	])
	_passages()
	_below()
	_north()
	_upstairs()
	_laboratory()
	_south()
	_outside()
	_decor()
	safe(&"greenhouse", Wall.W, 5.2)
	patrol([&"bedroom", &"library", &"gallery", &"treasury", &"laboratory", &"study", &"foundry", &"kitchen",
		&"pantry", &"cellar", &"potions", &"fog_lab", &"guard", &"greenhouse", &"mezzanine", &"apprentice", &"observatory"])

func _passages() -> void:
	stairs_up(&"fog_lab", Vector2i(4, 1), Vector2i.RIGHT)
	stairs_up(&"cellar", Vector2i(3, 4), Vector2i.DOWN)
	stairs_up(&"gallery", Vector2i(3, 3), Vector2i.RIGHT)
	stairs_up(&"laboratory", Vector2i(10, 7), Vector2i.RIGHT)
	rail(&"library", &"fog_lab")
	wide(&"fog_lab", &"potions", 1)
	wide(&"cellar", &"potions", 1)
	door(&"bedroom", &"library", 0)
	door(&"bedroom", &"guard", 1)
	door(&"library", &"gallery", 1)
	cell_door(&"guard", &"dungeon", 1)
	door(&"guard", &"gallery", 0)
	gap(&"guard", &"greenhouse", 0)
	door(&"treasury", &"gallery", 0)
	door(&"treasury", &"laboratory", 0)
	door(&"gallery", &"kitchen", 2)
	door(&"gallery", &"laboratory", 1)
	door(&"kitchen", &"laboratory", 0)
	door(&"kitchen", &"pantry", 1)
	door(&"pantry", &"laboratory", 0)
	door(&"pantry", &"greenhouse", 1)
	door(&"greenhouse", &"courtyard", 1)
	door(&"study", &"laboratory", 1)
	door(&"foundry", &"laboratory", 0)
	door(&"study", &"foundry", 2)
	door(&"foundry", &"courtyard", 1)
	wide(&"laboratory", &"courtyard", 1)
	crawl(&"pantry", &"courtyard", 2)
	rail(&"mezzanine", &"gallery")
	rail(&"mezzanine", &"laboratory")
	rail_break(&"mezzanine", &"laboratory", 1)
	door(&"mezzanine", &"apprentice", 0)
	rail(&"apprentice", &"laboratory")
	rail(&"apprentice", &"greenhouse")
	rail_break(&"apprentice", &"greenhouse", 1)
	rail(&"observatory", &"laboratory")
	rail_break(&"observatory", &"laboratory", 0)

func _below() -> void:
	# Sis yerden 1,50 m'ye kadar çıkar; havalandırma kolu 30 saniye dağıtır.
	var fog := hazard_area(&"fog", &"fog_lab", Rect2(0.5, 0.5, 19.0, 7.0), 0.0, CastleTuning.FOG_TOP)
	switch(fog, &"fog_lab", Wall.N, 5.6)
	var bench := against(&"furniture/table_long", &"fog_lab", Wall.E, 4.6)
	loot(&"goblet_gold", bench, 0.4)
	on(bench, &"props/bottle_c_green", 0.0, 0.8)
	on(bench, &"props/bottle_a_brown", 0.2, -0.8)
	shelf_loot(&"gem_emerald", &"fog_lab", Wall.N, 9.0, 2.65)
	shelf_loot(&"ring_box", &"fog_lab", Wall.N, 12.0, 2.40)
	against(&"furniture/barrel_large", &"fog_lab", Wall.N, 14.6)
	hide(&"wardrobe", &"fog_lab", Wall.N, 17.4)
	torch(&"fog_lab", Wall.N, 7.2)
	torch(&"fog_lab", Wall.S, 11.6)

	for z: float in [2.6, 4.4]:
		against(&"furniture/keg", &"cellar", Wall.W, z)
	against(&"furniture/crates_stacked", &"cellar", Wall.S, 7.0)
	shelf_loot(&"sword_jeweled", &"cellar", Wall.N, 9.4, 2.65)
	shelf_loot(&"silver_jug", &"cellar", Wall.S, 10.4, 2.40)
	hide(&"chest", &"cellar", Wall.E, 10.0)
	torch(&"cellar", Wall.N, 7.2)
	torch(&"cellar", Wall.E, 12.6)

	# Raflarda yıllanmış iksirler: hangisi ne yapar, simyacı bile unutmuş.
	for z: float in [2.2, 4.2]:
		against(&"furniture/shelves", &"potions", Wall.E, z)
	var brew := place(&"furniture/table_medium", &"potions", 6.6, 7.0)
	on(brew, &"props/bottle_b_green", 0.4)
	on(brew, &"decor/alembic", -0.4)
	shelf_loot(&"spice_box", &"potions", Wall.E, 8.6, 2.40)
	shelf_loot(&"necklace", &"potions", Wall.S, 8.6, 2.40)
	hide(&"wardrobe", &"potions", Wall.S, 3.0)
	hide(&"chest", &"potions", Wall.N, 10.0)
	torch(&"potions", Wall.S, 6.0)
	torch(&"potions", Wall.W, 9.6)

func _north() -> void:
	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.2))
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 3.2))
	shelf_loot(&"crown", &"bedroom", Wall.N, 7.0, 2.85)
	shelf_loot(&"jewelry_box", &"bedroom", Wall.S, 6.0, 2.40)
	hide(&"wardrobe", &"bedroom", Wall.S, 13.4)
	hide(&"curtain", &"bedroom", Wall.N, 12.4)
	place(&"furniture/rug_oval_a", &"bedroom", 7.0, 3.8)
	torch(&"bedroom", Wall.N, 9.4)
	torch(&"bedroom", Wall.S, 3.6)

	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 5.0)
	loot(&"globe", tall)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 6.9)
	against(&"furniture/bookcase_tall", &"library", Wall.N, 13.0)
	var desk := place(&"furniture/table_medium", &"library", 15.0, 3.8)
	loot(&"coin_stack_medium", desk, -0.4)
	on(desk, &"decor/alembic", 0.35)
	hide(&"curtain", &"library", Wall.N, 10.4)
	hide(&"wardrobe", &"library", Wall.N, 17.0)
	wall_loot(&"painting_landscape", &"library", Wall.E, 5.6, 2.25)
	torch(&"library", Wall.E, 3.6)
	torch(&"library", Wall.S, 10.6)

	hide(&"curtain", &"guard", Wall.S, 2.4)
	shelf_loot(&"dagger", &"guard", Wall.S, 10.0, 2.40)
	torch(&"guard", Wall.E, 5.4)
	against(&"furniture/bed_floor", &"dungeon", Wall.N, 1.4)
	jail(&"dungeon", 2.6, 2.4, 180)

	var portrait := wall_hazard(&"portrait", &"gallery", Wall.N, 5.2, 1.75)
	portrait.zone = area(&"gallery", 2.0, 0.5, 6.4, 3.4)
	wall_loot(&"painting_portrait", &"gallery", Wall.N, 14.0, 2.40)
	hide(&"curtain", &"gallery", Wall.S, 17.4)
	hide(&"wardrobe", &"gallery", Wall.N, 21.4)
	torch(&"gallery", Wall.N, 12.0)
	torch(&"gallery", Wall.N, 15.8)
	torch(&"gallery", Wall.S, 11.6)
	place(&"decor/rowboat", &"gallery", 13.0, 4.2, 80)
	place(&"furniture/trunk_large_a", &"gallery", 10.6, 4.6, 15)

	# İki sandıktan biri ısırır; konuşunca kıkırdayan taklittir.
	floor_loot(&"chest_gold", &"treasury", 13.6, 1.5)
	hazard(&"mimic", &"treasury", 9.4, 1.5)
	shelf_loot(&"crown", &"treasury", Wall.E, 5.0, 2.85)
	shelf_loot(&"scepter", &"treasury", Wall.N, 3.6, 2.65)
	shelf_loot(&"necklace", &"treasury", Wall.N, 6.4, 2.65)
	shelf_loot(&"gold_bar", &"treasury", Wall.S, 7.0, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.S, 10.0, 2.40)
	hide(&"chest", &"treasury", Wall.S, 13.0)
	hide(&"curtain", &"treasury", Wall.S, 4.8)
	torch(&"treasury", Wall.N, 11.6)
	torch(&"treasury", Wall.S, 8.6)

func _upstairs() -> void:
	shelf_loot(&"jewel_egg", &"mezzanine", Wall.N, 6.0, 2.65)
	wall_loot(&"sword_shield_gold", &"mezzanine", Wall.N, 14.0, 2.30)
	loot(&"candelabra_silver", against(&"furniture/table_rustic_small", &"mezzanine", Wall.E, 4.0))
	var watcher := wall_hazard(&"portrait", &"mezzanine", Wall.N, 10.0, 1.75)
	watcher.zone = area(&"mezzanine", 7.0, 0.5, 6.0, 6.4)
	hide(&"curtain", &"mezzanine", Wall.W, 2.0)
	hide(&"wardrobe", &"mezzanine", Wall.N, 21.0)
	torch(&"mezzanine", Wall.N, 17.4)
	torch(&"mezzanine", Wall.N, 3.2)
	place(&"furniture/couch", &"mezzanine", 17.0, 3.2)
	on(place(&"furniture/table_low", &"mezzanine", 17.0, 5.0), &"props/book_set", -0.4)

	# Çırak iki boşluğun arasında uyur: bir yanı sera, bir yanı laboratuvar.
	hide(&"bed", &"apprentice", Wall.N, 3.6)
	against(&"furniture/bookcase_tall", &"apprentice", Wall.S, 4.0)
	var notes := place(&"furniture/table_medium", &"apprentice", 7.6, 6.4)
	loot(&"coin_pouch", notes, -0.4)
	on(notes, &"props/book_set", 0.4)
	on(place(&"furniture/table_rustic_small", &"apprentice", 12.0, 4.6), &"decor/alembic")
	shelf_loot(&"figurine", &"apprentice", Wall.S, 8.6, 2.65)
	hide(&"wardrobe", &"apprentice", Wall.S, 11.6)
	torch(&"apprentice", Wall.N, 6.4)
	torch(&"apprentice", Wall.S, 6.2)

	hide(&"wardrobe", &"observatory", Wall.E, 2.4)
	floor_loot(&"grandfather_clock", &"observatory", 11.1, 8.0, -90)
	shelf_loot(&"globe", &"observatory", Wall.E, 5.4, 2.20)
	hazard(&"mimic", &"observatory", 4.6, 1.4)
	shelf_loot(&"crown", &"observatory", Wall.S, 5.0, 2.65)
	shelf_loot(&"gem_sapphire", &"observatory", Wall.N, 8.0, 2.85)
	hide(&"curtain", &"observatory", Wall.E, 12.0)
	hide(&"curtain", &"observatory", Wall.S, 8.4)
	place(&"furniture/rug_oval_a", &"observatory", 6.4, 8.0, 90)
	chandelier(&"observatory", 6.4, 8.0)
	var charts := place(&"furniture/table_medium_long", &"observatory", 6.4, 7.0)
	on(charts, &"props/book_set", -0.7)
	on(charts, &"props/candle_triple", 0.1, -0.3)
	on(charts, &"props/book_single", 0.7, 0.2, 0, 30.0)
	place(&"furniture/chair_a_wood", &"observatory", 6.0, 8.3, 180)
	place(&"decor/easel", &"observatory", 3.6, 9.6, 60)
	place(&"decor/clockwork_box", &"observatory", 6.6, 11.6, -20)
	torch(&"observatory", Wall.N, 2.6)

func _laboratory() -> void:
	var fog := hazard_area(&"fog", &"laboratory", Rect2(6.4, 4.6, 7.2, 6.8), 0.0, CastleTuning.FOG_TOP)
	switch(fog, &"laboratory", Wall.N, 16.0)
	for at: Vector2 in [Vector2(6.8, 8.6), Vector2(13.6, 6.0)]:
		place(&"furniture/barrel_large", &"laboratory", at.x, at.y)
	var bench := place(&"furniture/table_long", &"laboratory", 10.2, 7.4)
	on(bench, &"props/bottle_b_green", 0.0, 1.0)
	on(bench, &"props/bottle_c_brown", 0.2, -0.2)
	loot(&"vase_porcelain", bench, -0.4, 0.4)
	chandelier(&"laboratory", 10.0, 8.0)
	var parrot := wall_hazard(&"parrot", &"laboratory", Wall.S, 1.6, 1.9)
	switch(parrot, &"laboratory", Wall.S, 1.6)
	hide(&"curtain", &"laboratory", Wall.W, 5.8)
	hide(&"wardrobe", &"laboratory", Wall.N, 13.6)
	shelf_loot(&"gem_emerald", &"laboratory", Wall.E, 2.6, 2.85)
	torch(&"laboratory", Wall.W, 7.6)
	torch(&"laboratory", Wall.E, 8.0)
	torch(&"laboratory", Wall.S, 10.6)
	shelf_loot(&"statue_golden_cat", &"laboratory", Wall.S, 2.0, 2.65)
	shelf_loot(&"bust_marble", &"laboratory", Wall.W, 13.8, 2.85)
	shelf_loot(&"goblet_gold", &"laboratory", Wall.N, 18.0, 2.40)
	treasure(&"dragon_key_3", &"laboratory", Wall.S, 8.4)

	tool(&"wet_rag", against(&"furniture/table_small", &"study", Wall.N, 2.4))
	var trial := against(&"furniture/table_medium", &"study", Wall.E, 4.0)
	loot(&"coin_stack_small", trial, 0.4)
	on(trial, &"decor/alembic", -0.35)
	tool(&"cloth", against(&"furniture/trunk_medium_a", &"study", Wall.N, 9.0))
	shelf_loot(&"scepter", &"study", Wall.N, 5.6, 2.40)
	hide(&"wardrobe", &"study", Wall.S, 3.0)
	torch(&"study", Wall.S, 5.6)

	# Dökümhane: kurşun kazana girer, simyacının dediğine göre altın çıkar.
	fireplace(&"foundry", Wall.E, 4.0)
	place(&"decor/cauldron", &"foundry", 8.8, 4.0)
	place(&"decor/gold_pile_small", &"foundry", 7.0, 4.4)
	shelf_loot(&"gold_bar", &"foundry", Wall.S, 2.6, 2.40)
	loot(&"tray_silver", against(&"furniture/table_rustic_medium", &"foundry", Wall.N, 5.6))
	hide(&"wardrobe", &"foundry", Wall.S, 9.4)
	hide(&"chest", &"foundry", Wall.W, 5.6)
	torch(&"foundry", Wall.N, 3.0)

func _south() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.W, 2.0)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.W, 4.2)
	tool(&"wet_rag", counter)
	on(counter, &"props/frying_pan", 0.6)
	loot(&"teapot_silver", against(&"furniture/kitchen_counter", &"kitchen", Wall.W, 6.4))
	shelf_loot(&"mantel_clock", &"kitchen", Wall.E, 5.6, 2.40)
	hide(&"chest", &"kitchen", Wall.N, 5.6)
	torch(&"kitchen", Wall.S, 9.4)
	torch(&"kitchen", Wall.N, 3.4)

	against(&"furniture/shelves", &"pantry", Wall.S, 14.4)
	tool(&"biscuit", against(&"furniture/barrel_small", &"pantry", Wall.S, 7.0))
	shelf_loot(&"candelabra_silver", &"pantry", Wall.E, 5.6, 2.40)
	hide(&"chest", &"pantry", Wall.S, 4.6)
	hide(&"wardrobe", &"pantry", Wall.N, 6.6)
	torch(&"pantry", Wall.N, 12.6)
	torch(&"pantry", Wall.S, 12.6)
	var herbs := place(&"furniture/table_long", &"pantry", 9.6, 4.0, 90)
	on(herbs, &"props/cooking_pot", 0.0, -1.0)
	on(herbs, &"props/potion_green", 0.3, 0.2)
	on(herbs, &"props/corn_sack", -0.2, 1.1)

	# Sera: üst kattaki çırak camın üstünden bakar, bitkiler hırsızlara.
	place(&"structure/tree", &"greenhouse", 3.6, 8.0, 40)
	for z: float in [5.0, 11.4]:
		against(&"structure/hedge", &"greenhouse", Wall.E, z)
	against(&"decor/trough", &"greenhouse", Wall.E, 8.6)
	shelf_loot(&"golden_mask", &"greenhouse", Wall.W, 4.0, 2.85)
	shelf_loot(&"gem_sapphire", &"greenhouse", Wall.W, 13.4, 2.65)
	hide(&"curtain", &"greenhouse", Wall.N, 5.8)
	hide(&"chest", &"greenhouse", Wall.S, 2.6)
	torch(&"greenhouse", Wall.W, 2.2)
	torch(&"greenhouse", Wall.W, 11.8)

func _outside() -> void:
	getaway(&"courtyard", 34.0, 8.8)
	place(&"structure/well", &"courtyard", 17.0, 7.0)
	for x: float in [4.0, 23.4, 47.0, 57.0]:
		place(&"structure/tree", &"courtyard", x, 8.0, x * 23.0)
	for x: float in [14.0, 16.0, 44.0]:
		place(&"structure/hedge", &"courtyard", x, 3.2)
	torch(&"courtyard", Wall.N, 31.2)
	torch(&"courtyard", Wall.N, 36.8)
	torch(&"courtyard", Wall.N, 51.4)

## Simyacının kazanları ve imbikleri.
func _decor() -> void:
	against(&"decor/cauldron", &"cellar", Wall.N, 5.4)
	against(&"decor/cauldron", &"cellar", Wall.E, 2.2)
	place(&"decor/cauldron", &"cellar", 5.6, 6.4)
	on(place(&"furniture/box_small", &"cellar", 7.0, 7.2, 20), &"props/bottle_a_green")
	against(&"decor/cauldron", &"kitchen", Wall.S, 2.8)
	place(&"decor/cauldron", &"laboratory", 3.8, 7.0)

	var bench := against(&"furniture/table_medium_long", &"laboratory", Wall.N, 3.2)
	on(bench, &"decor/alembic", -0.6)
	on(bench, &"props/bottle_a_green", 0.2, 0.3)
	on(bench, &"props/bottle_c_brown", 0.8, 0.1)
	var stills := against(&"furniture/table_medium_long", &"fog_lab", Wall.S, 9.6)
	on(stills, &"decor/alembic", 0.6)
	on(stills, &"decor/alembic", -0.4, 0.2, 0, 180.0)
