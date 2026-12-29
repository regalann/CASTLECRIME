extends LevelLayout
## 7. gün: Buz Şatosu. Buzlu avlunun iki yanında iki bina, üst katta aralarında rüzgârlı köprü.
## Hazine karşı binanın üst katında: ya kapıyı tıkayan penguenlerin arasından ya da köprüden geçilir.

func _define() -> void:
	title = "Buz Şatosu"
	facades = [&"structure/wall", &"structure/wall_archedwindow_open", &"structure/wall_arched"]
	room("K", &"kitchen", "Mutfak", TILE)
	room("H", &"hall", "Kürk Salonu")
	room("G", &"guard", "Nöbetçi Odası", TILE)
	room("J", &"dungeon", "Buz Zindanı", DIRT).dead_end = true
	room("D", &"cold_store", "Soğuk Hava Deposu", TILE)
	room("S", &"ice_hall", "Buz Salonu", TILE)
	room("P", &"pantry", "Balık Kileri", TILE)
	room("O", &"bedroom", "Sahibin Yatak Odası")
	room("L", &"west", "Batı Köşkü", DARK_WOOD)
	room("U", &"guest", "Misafir Odası")
	room("B", &"bridge", "Rüzgârlı Köprü", TILE).open_sky = true
	room("T", &"treasury", "Hazine Odası", TILE)
	room("R", &"east", "Doğu Köşkü", DARK_WOOD)
	room("V", &"vault", "Kristal Odası", TILE)
	room("Y", &"courtyard", "Buzlu Avlu", TILE).open_sky = true
	floor_plan(0, [
		"KKKYYYYYDDD",
		"KKKYYYYYDDD",
		"HHHYYYYYSSS",
		"HHHYYYYYSSS",
		"HHHYYYYYSSS",
		"GGJYYYYYPPP",
		"...YYYYY...",
		"...YYYYY...",
		"...YYYYY...",
	])
	floor_plan(1, [
		"OOOyyyyyTTT",
		"OOOyyyyyTTT",
		"hhLBBBBBRss",
		"LLLBBBBBRRR",
		"LLLyyyyyRRR",
		"UUUyyyyyVVV",
		"...yyyyy...",
		"...yyyyy...",
		"...yyyyy...",
	])
	floor_plan(2, [
		"........ttt",
		"........ttt",
	])
	_passages()
	_west_wing()
	_east_wing()
	_outside()
	_decor()
	patrol([&"bedroom", &"west", &"guest", &"hall", &"kitchen", &"guard", &"ice_hall", &"cold_store",
		&"pantry", &"east", &"vault", &"treasury", &"bridge"])

func _passages() -> void:
	stairs_up(&"hall", Vector2i(0, 2), Vector2i.RIGHT)
	stairs_up(&"ice_hall", Vector2i(10, 2), Vector2i.LEFT)
	door(&"kitchen", &"hall", 2)
	door(&"kitchen", &"courtyard", 0)
	wide(&"hall", &"courtyard", 1)
	door(&"hall", &"guard", 1)
	door(&"hall", &"guard", 0)
	cell_door(&"guard", &"dungeon")
	# Penguenlerin tıkadığı geniş kapı; iki yanında yalnız kısaların sığdığı buz delikleri.
	wide(&"ice_hall", &"courtyard", 1)
	door(&"ice_hall", &"cold_store", 0)
	door(&"ice_hall", &"pantry", 1)
	crawl(&"cold_store", &"courtyard", 0)
	crawl(&"pantry", &"courtyard")
	door(&"bedroom", &"west")
	door(&"west", &"guest", 0)
	wide(&"west", &"bridge", 0)
	wide(&"west", &"bridge", 1)
	wide(&"east", &"bridge", 0)
	wide(&"east", &"bridge", 1)
	door(&"treasury", &"east")
	door(&"east", &"vault", 2)
	# Balkonlardan ve köprünün kırık yerlerinden avluya düşülür.
	rail(&"bridge", &"courtyard")
	rail_break(&"bridge", &"courtyard", 6)
	rail_break(&"bridge", &"courtyard", 8)
	for id: StringName in [&"bedroom", &"guest", &"treasury", &"vault"]:
		rail_break(id, &"courtyard", 0)

func _west_wing() -> void:
	against(&"furniture/kitchen_stove", &"kitchen", Wall.N, 2.2)
	var counter := against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 4.2)
	tool(&"fish", counter)
	on(counter, &"props/cooking_pot", 0.6)
	tool(&"fish", against(&"furniture/kitchen_counter", &"kitchen", Wall.N, 6.2))
	shelf_loot(&"teapot_silver", &"kitchen", Wall.W, 5.4, 2.20)
	loot(&"tray_silver", place(&"furniture/table_medium", &"kitchen", 5.6, 4.6), 0.4)
	hide(&"wardrobe", &"kitchen", Wall.W, 3.0)
	torch(&"kitchen", Wall.S, 6.0)

	fireplace(&"hall", Wall.W, 7.0)
	place(&"furniture/couch", &"hall", 4.6, 7.0, -90)
	place(&"furniture/rug_oval_a", &"hall", 2.9, 7.0, 90)
	shelf_loot(&"goblet_gold", &"hall", Wall.W, 9.6, 2.40)
	wall_loot(&"painting_portrait", &"hall", Wall.S, 8.4, 2.40)
	hide(&"wardrobe", &"hall", Wall.S, 10.7)
	loot(&"candelabra_silver", against(&"furniture/cabinet_small", &"hall", Wall.E, 9.6))
	hide(&"curtain", &"hall", Wall.E, 2.2)
	torch(&"hall", Wall.S, 4.0)
	torch(&"hall", Wall.E, 8.6)

	hide(&"curtain", &"guard", Wall.W, 2.0)
	shelf_loot(&"helmet_knight", &"guard", Wall.S, 4.6, 2.20)
	torch(&"guard", Wall.S, 2.8)
	against(&"furniture/stool_rustic", &"dungeon", Wall.S, 2.6)
	jail(&"dungeon", 2.6, 1.6, -90)

	owner_bed(against(&"furniture/bed_double_b", &"bedroom", Wall.W, 3.4))
	loot(&"hand_mirror", against(&"furniture/cabinet_small", &"bedroom", Wall.N, 3.0))
	shelf_loot(&"crown", &"bedroom", Wall.N, 7.0, 2.85)
	hide(&"wardrobe", &"bedroom", Wall.S, 4.4)
	place(&"furniture/rug_oval_a", &"bedroom", 6.4, 4.0)
	torch(&"bedroom", Wall.N, 9.4)

	against(&"furniture/bookcase_tall", &"west", Wall.W, 8.4)
	vitrine(&"west", 5.0, 8.4, 0, [&"ring_box"])
	hide(&"curtain", &"west", Wall.W, 5.8)
	torch(&"west", Wall.S, 6.0)
	torch(&"west", Wall.E, 10.6)

	hide(&"wardrobe", &"guest", Wall.W, 2.8)
	shelf_loot(&"necklace", &"guest", Wall.S, 6.0, 2.40)
	loot(&"coin_stack_small", against(&"furniture/table_small", &"guest", Wall.S, 8.4))
	torch(&"guest", Wall.N, 5.0)

func _east_wing() -> void:
	for x: float in [9.0, 7.0]:
		against(&"furniture/shelves", &"cold_store", Wall.N, x)
	against(&"furniture/crates_stacked", &"cold_store", Wall.E, 4.8)
	shelf_loot(&"goblet_gold", &"cold_store", Wall.N, 3.0, 2.65)
	loot(&"vase_porcelain", against(&"furniture/barrel_small", &"cold_store", Wall.S, 6.0))
	hide(&"chest", &"cold_store", Wall.S, 8.6)
	torch(&"cold_store", Wall.N, 5.0)

	place(&"structure/pillar", &"ice_hall", 7.0, 7.4)
	shelf_loot(&"bust_marble", &"ice_hall", Wall.E, 7.0, 2.20)
	shelf_loot(&"mantel_clock", &"ice_hall", Wall.E, 9.6, 2.40)
	wall_loot(&"painting_landscape", &"ice_hall", Wall.S, 2.6, 2.25)
	hide(&"wardrobe", &"ice_hall", Wall.W, 9.6)
	torch(&"ice_hall", Wall.S, 9.6)

	against(&"furniture/barrel_small_stack", &"pantry", Wall.E, 2.0)
	tool(&"fish", against(&"furniture/barrel_small", &"pantry", Wall.S, 8.4))
	shelf_loot(&"candelabra_silver", &"pantry", Wall.S, 3.4, 2.40)
	hide(&"chest", &"pantry", Wall.S, 6.4)
	torch(&"pantry", Wall.N, 3.6)

	wall_loot(&"sword_shield_gold", &"east", Wall.E, 9.6, 2.30)
	loot(&"coin_stack_medium", against(&"furniture/cabinet_medium", &"east", Wall.S, 3.0))
	hide(&"curtain", &"east", Wall.E, 6.0)
	torch(&"east", Wall.S, 6.0)

	vitrine(&"treasury", 6.4, 3.6, 0, [&"jewel_egg"])
	shelf_loot(&"scepter", &"treasury", Wall.N, 4.6, 2.65)
	shelf_loot(&"crown", &"treasury", Wall.E, 5.6, 2.85)
	hide(&"chest", &"treasury", Wall.S, 6.4)
	torch(&"treasury", Wall.S, 9.0)
	shelf_loot(&"chest_gold", &"treasury", Wall.N, 10.0, 2.65)
	shelf_loot(&"gem_ruby", &"treasury", Wall.W, 6.0, 2.85)
	treasure(&"dragon_key_1", &"treasury", Wall.N, 7.2)

	vitrine(&"vault", 4.6, 0.9, 0, [&"gem_emerald"])
	shelf_loot(&"gem_sapphire", &"vault", Wall.N, 8.4, 2.40)
	shelf_loot(&"sword_jeweled", &"vault", Wall.S, 7.4, 2.65)
	hide(&"wardrobe", &"vault", Wall.S, 2.8)
	torch(&"vault", Wall.E, 2.0)

func _outside() -> void:
	# Rüzgâr güneye iter; sütunların güneyi korunaklıdır.
	hazard_area(&"wind", &"bridge", Rect2(0.5, 0.3, 19.0, 7.4))
	for x: float in [4.0, 10.0, 16.0]:
		place(&"structure/pillar", &"bridge", x, 2.4)
	for x: float in [7.0, 13.0]:
		place(&"structure/column", &"bridge", x, 4.6)

	var penguins := hazard(&"penguins", &"courtyard", 17.0, 14.0, -90)
	penguins.path = PackedVector3Array([spot(&"courtyard", 17, 14), spot(&"courtyard", 11, 18), spot(&"courtyard", 9, 6), spot(&"courtyard", 16, 4)])
	penguins.zone = area(&"courtyard", 0.5, 0.5, 19.0, 24.0)
	hide(&"chest", &"courtyard", Wall.N, 10.0)
	place(&"structure/well", &"courtyard", 6.0, 18.4)
	shelf_loot(&"vase_porcelain", &"courtyard", Wall.N, 5.0, 2.40)
	for x: float in [3.0, 17.0]:
		place(&"structure/tree", &"courtyard", x, 26.0, x * 25.0)
	torch(&"courtyard", Wall.W, 17.0)
	torch(&"courtyard", Wall.E, 17.0)
	torch(&"courtyard", Wall.N, 13.6)
	getaway(&"courtyard", 10.0, 32.6)
	shelf_loot(&"globe", &"courtyard", Wall.N, 17.0, 2.65)
	shelf_loot(&"gem_sapphire", &"courtyard", Wall.W, 30.0, 2.85)

## Kar yığınları ve hırsızları izliyormuş gibi duran kardan adamlar.
func _decor() -> void:
	against(&"decor/snow_pile", &"courtyard", Wall.W, 9.0)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 5.0)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 19.4)
	against(&"decor/snow_pile", &"courtyard", Wall.W, 22.4)
	against(&"decor/snow_pile", &"courtyard", Wall.E, 32.0)
	place(&"decor/snowman", &"courtyard", 6.2, 23.0, 40)
	place(&"decor/snowman", &"courtyard", 14.4, 22.4, -30)
	against(&"decor/snow_pile", &"cold_store", Wall.E, 2.0)
	place(&"decor/snowman", &"cold_store", 10.4, 6.6, 180)
	against(&"decor/snow_pile", &"ice_hall", Wall.S, 8.2)
