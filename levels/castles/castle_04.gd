extends LevelLayout
## 4. gün: Portreler Köşkü. İç bahçeyi saran dört tablolu galeri bir halka yapar.
## Hayalet halkada dolaşır; kara kedi hazinenin kapısındadır.

func _define() -> void:
	title = "Portreler Köşkü"
	inner_walls = [&"structure/wall", &"structure/wall_arched", &"structure/wall"]
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("L", &"library", "Kütüphane", DARK_WOOD)
	room("D", &"dining", "Yemek Odası")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Zindan", DIRT).dead_end = true
	room("A", &"studio", "Ressamın Atölyesi")
	room("N", &"north", "Atalar Galerisi", DARK_WOOD)
	room("W", &"west", "Batı Galerisi", DARK_WOOD)
	room("E", &"east", "Kara Galeri", DARK_WOOD)
	room("S", &"hall", "Karşılama Salonu")
	room("I", &"garden", "İç Bahçe", GRASS).open_sky = true
	room("T", &"treasury", "Hazine Odası", TILE)
	room("U", &"guest", "Misafir Odası")
	room("K", &"kitchen", "Mutfak", TILE)
	room("M", &"music", "Müzik Odası")
	room("P", &"pantry", "Kiler", TILE)
	room("Y", &"courtyard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"OOOLLLLDDDGJ",
		"OOOLLLLDDDGJ",
		"AANNNNNNNNTT",
		"AAWIIIIIIETT",
		"UUWIIIIIIEKK",
		"UUWIIIIIIEKK",
		"MMSSSSSSSSPP",
		"MMSSSSSSSSPP",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
		"YYYYYYYYYYYY",
	])
	floor_plan(1, [
		"...llll.....",
		"...llll.....",
		"..........tt",
		"..........tt",
		"............",
		"............",
		"..ssssssss..",
		"..ssssssss..",
	])
	_passages()
	_galleries()
	_rooms()
	_outside()
	_decor()
	patrol([&"bedroom", &"north", &"west", &"hall", &"east", &"treasury", &"kitchen", &"pantry",
		&"music", &"guest", &"studio", &"library", &"dining", &"guard", &"garden"])

func _passages() -> void:
	merge(&"north", &"west")
	merge(&"north", &"east")
	merge(&"west", &"hall")
	merge(&"east", &"hall")
	door(&"bedroom", &"north")
	door(&"bedroom", &"studio", 0)
	# Sahip yarıktan sığmaz, kütüphaneye galeriden dolaşır.
	gap(&"bedroom", &"library", 0)
	door(&"library", &"north", 1)
	door(&"library", &"dining", 1)
	wide(&"dining", &"north", 1)
	door(&"dining", &"guard", 0)
	door(&"guard", &"treasury")
	cell_door(&"guard", &"dungeon", 0)
	door(&"treasury", &"east")
	crawl(&"treasury", &"kitchen", 1)
	door(&"studio", &"north")
	door(&"studio", &"guest", 1)
	door(&"guest", &"west", 1)
	door(&"guest", &"music", 0)
	door(&"music", &"hall", 1)
	door(&"kitchen", &"east", 1)
	door(&"kitchen", &"pantry", 1)
	door(&"pantry", &"hall", 1)
	wide(&"garden", &"north", 3)
	door(&"west", &"garden", 1)
	window(&"east", &"garden", 1)
	wide(&"garden", &"hall", 2)
	wide(&"hall", &"courtyard", 3)
	crawl(&"music", &"courtyard", 0)

## Tablo gözlerini oynatır: `zone` gördüğü yerdir.
func _portrait(id: StringName, side: Wall, along: float, sight: Rect2) -> void:
	var p := wall_hazard(&"portrait", id, side, along, 1.75)
	p.zone = area(id, sight.position.x, sight.position.y, sight.size.x, sight.size.y)

func _galleries() -> void:
	_portrait(&"north", Wall.N, 14.0, Rect2(10.6, 0.5, 6.8, 3.0))
	_portrait(&"north", Wall.N, 21.4, Rect2(18.6, 0.5, 5.6, 3.0))
	_portrait(&"west", Wall.W, 3.6, Rect2(0.5, 0.6, 3.0, 5.6))
	_portrait(&"hall", Wall.S, 7.0, Rect2(4.0, 2.4, 6.0, 5.1))
	wall_loot(&"painting_portrait", &"north", Wall.S, 6.0, 2.40)
	wall_loot(&"painting_landscape", &"north", Wall.S, 12.0, 2.25)
	wall_loot(&"painting_cat", &"north", Wall.S, 24.0, 2.20)
	hide(&"curtain", &"north", Wall.S, 9.2)
	torch(&"north", Wall.N, 7.6)
	torch(&"north", Wall.N, 17.6)
	hide(&"curtain", &"west", Wall.E, 2.4)
	wall_loot(&"painting_landscape", &"west", Wall.E, 9.6, 2.30)
	torch(&"west", Wall.W, 7.0)
	wall_loot(&"painting_portrait", &"east", Wall.W, 9.4, 2.40)
	hide(&"curtain", &"east", Wall.W, 2.4)
	torch(&"east", Wall.E, 7.8)
	# Kara kedi loş galeride, hazine kapısının önünde.
	hazard(&"cat", &"east", 1.7, 3.6, 90)

	var ghost := hazard(&"ghost", &"north", 4.0, 2.0, 90)
	ghost.path = PackedVector3Array([spot(&"north", 2, 2), spot(&"north", 30, 2), spot(&"east", 2, 10),
		spot(&"hall", 28, 4), spot(&"hall", 4, 4), spot(&"west", 2, 6)])
	_ghost_light(ghost, &"hall", 16.0, 4.6, Wall.N, 18.0)
	_ghost_light(ghost, &"library", 8.0, 4.4, Wall.N, 12.8)
	_ghost_light(ghost, &"dining", 6.0, 4.0, Wall.S, 9.6)

	place(&"furniture/rug_rectangle_a", &"hall", 14.0, 3.6, 90)
	floor_loot(&"vase_tall", &"hall", 1.0, 4.0, 90)
	shelf_loot(&"goblet_gold", &"hall", Wall.S, 11.6, 2.40)
	loot(&"candelabra_silver", against(&"furniture/cabinet_medium", &"hall", Wall.S, 25.0))
	place(&"furniture/couch", &"hall", 21.4, 3.4, -90)
	hide(&"curtain", &"hall", Wall.S, 20.0)
	hide(&"wardrobe", &"hall", Wall.S, 28.0)
	torch(&"hall", Wall.S, 17.2)
	torch(&"hall", Wall.N, 6.0)
	shelf_loot(&"bust_marble", &"hall", Wall.N, 22.0, 2.85)

	place(&"structure/well", &"garden", 12.0, 6.0)
	for at: Vector2 in [Vector2(5, 4), Vector2(19.4, 8.6)]:
		place(&"structure/tree", &"garden", at.x, at.y, at.x * 20.0)
	for x: float in [6.0, 8.0, 16.0]:
		place(&"structure/hedge", &"garden", x, 8.6)

## Avizeyi yakan kol: hayalet o odaya giremez.
func _ghost_light(ghost: Point, id: StringName, x: float, z: float, side: Wall, along: float) -> void:
	chandelier(id, x, z)
	switch(ghost, id, side, along, { "room": id, "light": _index_of(points[-1]) })

func _rooms() -> void:
	owner_bed(against(&"furniture/bed_double_a", &"bedroom", Wall.W, 3.4))
	loot(&"necklace", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 2.4))
	shelf_loot(&"crown", &"bedroom", Wall.N, 6.0, 2.85)
	hide(&"wardrobe", &"bedroom", Wall.S, 6.0)
	place(&"furniture/rug_oval_a", &"bedroom", 6.4, 4.0)
	torch(&"bedroom", Wall.N, 8.6)

	for x: float in [3.0, 4.9]:
		against(&"furniture/bookcase_tall", &"library", Wall.N, x)
	var tall := against(&"furniture/bookcase_tall", &"library", Wall.N, 6.8)
	loot(&"globe", tall)
	loot(&"coin_stack_medium", place(&"furniture/table_medium", &"library", 8.0, 4.4))
	place(&"furniture/armchair", &"library", 11.6, 4.4, -90)
	hide(&"wardrobe", &"library", Wall.N, 10.4)
	hide(&"wardrobe", &"library", Wall.S, 11.4)
	torch(&"library", Wall.S, 9.0)
	shelf_loot(&"ring_box", &"library", Wall.N, 8.6, 2.85)
	treasure(&"pirate_map", &"library", Wall.E, 4.0)

	var table := place(&"furniture/table_long_tablecloth", &"dining", 6.0, 3.6, 90)
	loot(&"tray_silver", table, -0.4, 0.8)
	on(table, &"props/candle_triple", 0.0, -0.6)
	shelf_loot(&"teapot_silver", &"dining", Wall.N, 9.4, 2.20)
	wall_loot(&"sword_shield_gold", &"dining", Wall.N, 3.0, 2.30)
	hide(&"chest", &"dining", Wall.W, 3.2)
	torch(&"dining", Wall.S, 2.4)

	hide(&"chest", &"guard", Wall.W, 5.0)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guard", Wall.N, 2.8))
	torch(&"guard", Wall.W, 3.6)
	against(&"furniture/bed_floor", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.4, 4.0, -90)

	shelf_loot(&"scepter", &"treasury", Wall.E, 4.2, 2.65)
	shelf_loot(&"gem_emerald", &"treasury", Wall.E, 6.2, 2.40)
	shelf_loot(&"jewel_egg", &"treasury", Wall.S, 3.2, 2.85)
	hide(&"chest", &"treasury", Wall.W, 3.6)
	torch(&"treasury", Wall.N, 4.4)
	shelf_loot(&"statue_golden_cat", &"treasury", Wall.N, 6.2, 2.65)

	# Ressamın atölyesi: yarım tablolar ve tabloya asılacak örtü.
	tool(&"cloth", against(&"furniture/table_small", &"studio", Wall.W, 2.6))
	wall_loot(&"painting_cat", &"studio", Wall.W, 4.9, 2.40)
	wall_loot(&"painting_landscape", &"studio", Wall.E, 5.8, 2.20)
	against(&"furniture/crates_stacked", &"studio", Wall.S, 1.8)
	hide(&"curtain", &"studio", Wall.N, 4.6)
	torch(&"studio", Wall.W, 6.4)

	hide(&"bed", &"guest", Wall.W, 4.6)
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"guest", Wall.S, 4.6))
	shelf_loot(&"mantel_clock", &"guest", Wall.N, 3.6, 2.40)
	torch(&"guest", Wall.E, 3.6)

	loot(&"vase_porcelain", against(&"furniture/pedestal", &"music", Wall.W, 2.6))
	shelf_loot(&"sword_jeweled", &"music", Wall.W, 4.8, 2.65)
	place(&"furniture/couch", &"music", 4.2, 5.0, 0)
	hide(&"curtain", &"music", Wall.S, 5.6)
	torch(&"music", Wall.N, 4.6)

	against(&"furniture/kitchen_stove", &"kitchen", Wall.E, 2.0)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.E, 4.0)
	tool(&"milk", counter)
	on(counter, &"props/cooking_pot", -0.6)
	shelf_loot(&"goblet_gold", &"kitchen", Wall.S, 2.8, 2.40)
	hide(&"wardrobe", &"kitchen", Wall.W, 2.4)
	torch(&"kitchen", Wall.W, 3.8)

	against(&"furniture/shelves", &"pantry", Wall.E, 2.6)
	against(&"furniture/barrel_small_stack", &"pantry", Wall.E, 5.4)
	shelf_loot(&"candelabra_silver", &"pantry", Wall.W, 2.4, 2.20)
	hide(&"chest", &"pantry", Wall.S, 4.0)
	torch(&"pantry", Wall.N, 3.6)

func _outside() -> void:
	getaway(&"courtyard", 24.0, 8.8)
	for x: float in [4.0, 12.0, 36.0, 44.0]:
		place(&"structure/tree", &"courtyard", x, 7.6, x * 30.0)
	for x: float in [17.0, 31.0]:
		place(&"structure/hedge", &"courtyard", x, 3.6)
		place(&"structure/hedge", &"courtyard", x + (2.0 if x > 24.0 else -2.0), 3.6)
	torch(&"courtyard", Wall.N, 19.2)
	torch(&"courtyard", Wall.N, 25.0)

## Yarım kalmış tablolar ve ayaklı şamdanlar.
func _decor() -> void:
	place(&"decor/easel", &"studio", 5.2, 5.2, -35)
	place(&"decor/easel", &"studio", 3.4, 4.0, 40)
	place(&"decor/easel", &"garden", 8.6, 3.4, -140)
	against(&"decor/candelabra_floor", &"studio", Wall.S, 4.4)
	against(&"decor/candelabra_floor", &"library", Wall.S, 4.0)
	against(&"decor/candelabra_floor", &"dining", Wall.E, 6.8)
	against(&"decor/candelabra_floor", &"hall", Wall.N, 9.0)
	against(&"decor/candelabra_floor", &"hall", Wall.N, 26.6)
	against(&"decor/candelabra_floor", &"music", Wall.N, 6.8)
	against(&"decor/candelabra_floor", &"treasury", Wall.S, 6.9)
