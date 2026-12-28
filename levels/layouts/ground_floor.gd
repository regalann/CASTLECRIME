extends LevelLayout
## Şatonun zemin katı. Çizimi ve gerekçeleri: levels/docs/plan.md

const K := LevelMarker.Kind

func _define() -> void:
	_rooms()
	_doors()
	_north()
	_corridor()
	_west()
	_hall()
	_east()
	_courtyard()
	_patrol()

func _rooms() -> void:
	room(&"pantry", "Kiler", 0, 0, 7, 9)
	room(&"kitchen", "Mutfak", 7, 0, 18, 9)
	room(&"dining", "Yemek Odası", 18, 0, 30, 9)
	room(&"guard", "Nöbetçi Odası", 30, 0, 35, 9, 4.5, Look.STONE)
	room(&"dungeon", "Zindan", 35, 0, 40, 9, 4.5, Look.STONE)
	room(&"corridor", "Servis Koridoru", 0, 9, 40, 12)
	room(&"armory", "Silah Odası", 0, 12, 9, 19, 4.5, Look.STONE)
	room(&"guest", "Misafir Odası", 0, 19, 9, 26)
	room(&"hall", "Büyük Salon", 9, 12, 23, 26, 8.5)
	room(&"library", "Kütüphane", 23, 12, 31, 19)
	room(&"stairs", "Merdiven Holü", 31, 12, 40, 19, 8.5)
	room(&"gallery", "Galeri", 23, 19, 33, 26)
	room(&"treasury", "Hazine Odası", 33, 19, 40, 26, 4.5, Look.STONE)
	room(&"courtyard", "Avlu", 0, 26, 40, 38, 4.0, Look.GRASS, true)

func _doors() -> void:
	door(&"pantry", &"corridor", 4)
	door(&"kitchen", &"corridor", 12.5)
	door(&"dining", &"corridor", 24, 2.4)
	door(&"guard", &"corridor", 32.5)
	door(&"pantry", &"kitchen", 6.5)
	door(&"kitchen", &"dining", 4.5)
	door(&"dining", &"guard", 3)
	door(&"guard", &"dungeon", 6, 1.6, DOOR_HEIGHT, &"cell")
	bars.append(&"guard|dungeon")
	door(&"corridor", &"armory", 4.5)
	door(&"corridor", &"hall", 16, 2.4)
	door(&"corridor", &"library", 27)
	door(&"corridor", &"stairs", 32.3, 1.5)
	door(&"armory", &"hall", 15.5)
	door(&"armory", &"guest", 2)
	door(&"guest", &"hall", 22.5)
	door(&"hall", &"library", 15)
	door(&"hall", &"gallery", 22.5)
	door(&"library", &"gallery", 25)
	door(&"library", &"stairs", 16)
	door(&"gallery", &"treasury", 22.5)
	door(&"hall", &"courtyard", 16, 3.0, 3.2, &"gate")
	crawl(&"stairs", &"treasury", 35)
	crawl(&"guest", &"courtyard", 2)

func _north() -> void:
	block(&"pantry", 0.5, 4.5, 0.6, 5, 1.0)
	block(&"pantry", 1.5, 7.9, 1.4, 1.4, 0.05, Look.STAND)   # mahzen kapağının yeri
	loot(&"cheese", &"pantry", 0.55, 1.15, 3.5, 15)
	loot(&"wine", &"pantry", 0.55, 1.15, 5.5, 25, "fragile")
	high_loot(&"spice_box", &"pantry", 5.5, 2.55, 0.45, 1, 0.5, 70)
	hide(&"chest", &"pantry", 6.35, 3.4, 270)

	block(&"kitchen", 12.5, 4.5, 3.5, 1.4, 0.9)
	block(&"kitchen", 10, 0.65, 2.6, 0.9, 1.0, Look.STONE)
	block(&"kitchen", 15.5, 0.5, 3, 0.6, 1.0)
	point(K.MILK, &"milk", &"kitchen", Vector3(14.6, 1.15, 0.5))
	point(K.MILK, &"milk", &"kitchen", Vector3(13.6, 1.05, 4.5))
	loot(&"copper_pot", &"kitchen", 11.6, 1.05, 4.5, 10)
	loot(&"silver_cutlery", &"kitchen", 16.3, 1.15, 0.5, 30)
	high_loot(&"golden_ladle", &"kitchen", 17.6, 2.8, 7.5, 0.5, 1, 110)
	hide(&"wardrobe", &"kitchen", 7.55, 2.5, 90)

	block(&"dining", 24, 4.5, 6, 1.4, 0.85)
	block(&"dining", 24, 3.3, 5, 0.4, 0.5)
	block(&"dining", 24, 5.7, 5, 0.4, 0.5)
	loot(&"candlestick", &"dining", 21.4, 1.0, 4.5, 25)
	loot(&"porcelain", &"dining", 26.6, 1.0, 4.5, 25, "fragile")
	high_loot(&"silver_jug", &"dining", 20, 2.35, 0.45, 1, 0.5, 80)
	high_loot(&"golden_goblet", &"dining", 28, 3.0, 0.45, 1, 0.5, 180)
	hide(&"curtain", &"dining", 24, 0.35, 0)

	block(&"guard", 33.5, 0.7, 1.6, 0.8, 0.85)
	loot(&"coin_pouch", &"guard", 33.5, 1.0, 0.7, 20)
	hide(&"chest", &"guard", 30.65, 7.2, 90)
	block(&"dungeon", 39.4, 3, 0.8, 2, 0.5)
	point(K.CELL, &"cell", &"dungeon", Vector3(37.5, 0, 4.5), 270)

func _corridor() -> void:
	# Sütunlar 40 metrelik koridorda sahibin görüşünü böler.
	block(&"corridor", 8, 9.4, 0.5, 0.5, 4.5, Look.STONE)
	block(&"corridor", 18.5, 11.6, 0.5, 0.5, 4.5, Look.STONE)
	block(&"corridor", 29.5, 11.6, 0.5, 0.5, 4.5, Look.STONE)
	block(&"corridor", 9.5, 11.55, 0.8, 0.5, 0.8)
	loot(&"small_vase", &"corridor", 9.5, 0.95, 11.55, 20, "fragile")
	high_loot(&"marble_bust", &"corridor", 0.45, 2.55, 10.5, 0.5, 1, 75, "fragile")
	hide(&"wardrobe", &"corridor", 20.5, 9.55, 0)
	hide(&"curtain", &"corridor", 39.65, 10.5, 270)

func _west() -> void:
	block(&"armory", 8.2, 18.2, 1.0, 1.0, 0.2, Look.STONE)
	loot(&"suit_of_armor", &"armory", 8.2, 0.35, 18.2, 60, "large")
	block(&"armory", 0.5, 17.2, 0.6, 1.6, 1.2)
	loot(&"dagger", &"armory", 0.55, 1.35, 17.2, 25)
	block(&"armory", 4.5, 16, 1.4, 1.4, 1.0)
	high_loot(&"ornate_sword", &"armory", 0.45, 2.8, 14.2, 0.5, 1, 130)
	hide(&"wardrobe", &"armory", 7, 12.55, 0)

	hide(&"bed", &"guest", 6.5, 24.6, 270)
	block(&"guest", 5.1, 25.5, 0.5, 0.5, 0.6)
	loot(&"necklace", &"guest", 5.1, 0.75, 25.5, 30)
	high_loot(&"mantel_clock", &"guest", 8, 2.35, 19.45, 1, 0.5, 65)
	hide(&"wardrobe", &"guest", 4.5, 19.55, 0)
	hide(&"chest", &"guest", 0.6, 22.5, 90)

func _hall() -> void:
	for x: float in [12.5, 19.5]:
		for z: float in [16.0, 22.0]:
			block(&"hall", x, z, 0.8, 0.8, 8.5, Look.STONE)
	block(&"hall", 16, 19, 2, 1, 0.5)
	block(&"hall", 16, 17.3, 2.6, 0.8, 0.6, Look.FABRIC)
	block(&"hall", 16, 20.7, 2.6, 0.8, 0.6, Look.FABRIC)
	loot(&"gramophone", &"hall", 15.4, 0.65, 19, 55, "large")
	block(&"hall", 9.6, 25.4, 0.6, 0.6, 0.9)
	loot(&"figurine", &"hall", 9.6, 1.05, 25.4, 20, "fragile")
	high_loot(&"golden_clock", &"hall", 20.5, 3.0, 12.6, 2.4, 0.8, 200, "fragile")
	high_loot(&"golden_mask", &"hall", 22.55, 2.8, 19, 0.5, 1, 140)
	high_loot(&"silver_shield", &"hall", 9.45, 2.55, 19, 0.5, 1, 85)
	hide(&"curtain", &"hall", 12.5, 25.65, 180)
	hide(&"curtain", &"hall", 20.5, 25.65, 180)

func _east() -> void:
	block(&"library", 27, 15.5, 3, 0.5, 3.4)
	block(&"library", 29.6, 18.2, 1.6, 0.8, 0.8)
	loot(&"old_book", &"library", 29.6, 0.95, 18.2, 25)
	high_loot(&"first_edition", &"library", 29.5, 3.0, 12.45, 1.2, 0.5, 170)
	high_loot(&"globe", &"library", 23.45, 2.35, 17.3, 0.5, 1, 60, "fragile")
	hide(&"chest", &"library", 23.6, 13, 90)
	hide(&"wardrobe", &"library", 27.7, 18.45, 180)

	# Kedi hazine kapısının önünde uyur.
	block(&"gallery", 30.5, 22.5, 0.9, 0.9, 0.1, Look.FABRIC)
	point(K.CAT_BED, &"cat", &"gallery", Vector3(30.5, 0.1, 22.5), 270)
	block(&"gallery", 23.6, 25.4, 0.5, 0.5, 1.0, Look.STONE)
	loot(&"large_vase", &"gallery", 23.6, 1.15, 25.4, 25, "fragile")
	high_loot(&"portrait", &"gallery", 26, 2.55, 25.55, 1, 0.5, 90)
	high_loot(&"landscape", &"gallery", 28.5, 2.8, 25.55, 1, 0.5, 120)
	hide(&"curtain", &"gallery", 31.5, 25.65, 180)

	block(&"treasury", 38.5, 19.5, 1, 0.6, 0.6)
	loot(&"gold_bar", &"treasury", 38.5, 0.75, 19.5, 40)
	high_loot(&"crown", &"treasury", 39.5, 3.0, 22.5, 0.6, 1, 250)
	high_loot(&"jewelry_box", &"treasury", 36.5, 2.8, 25.55, 1, 0.5, 160)
	hide(&"chest", &"treasury", 33.6, 24.9, 90)

	# Sahip bu merdivenden iner. Üst sahanlık, üst kat yapılınca ona bağlanacak.
	flight(&"stairs", Vector3(33.4, 0, 13.25), Vector3(37.6, 3, 13.25), 2.2)
	block(&"stairs", 38.725, 13.25, 2.25, 2.2, 3.0, Look.STONE)
	flight(&"stairs", Vector3(38.725, 3, 14.35), Vector3(38.725, 5, 17.4), 2.25)
	block(&"stairs", 35.5, 18.125, 8.7, 1.45, 0.3, Look.STONE, 4.7)
	block(&"stairs", 34.375, 17.45, 6.45, 0.1, 1.0, Look.WOOD, 5.0)
	point(K.OWNER_BED, &"owner", &"stairs", Vector3(32.2, 5.0, 18.15), 90)
	hide(&"chest", &"stairs", 31.6, 17.8, 90)

func _courtyard() -> void:
	block(&"courtyard", 16, 34, 2.4, 4, 0.8)
	extraction = AABB(Vector3(14, 0, 31.2), Vector3(4, 3, 5.6))
	for p: Vector2 in [Vector2(12, 31.5), Vector2(11.5, 34), Vector2(12, 36.5), Vector2(20, 31.5), Vector2(20, 36.5)]:
		point(K.PLAYER_SPAWN, &"spawn", &"courtyard", Vector3(p.x, 0, p.y), 180)
	block(&"courtyard", 30, 31, 3, 3, 1.4, Look.STONE)       # kuyu
	block(&"courtyard", 6, 30, 2, 1.4, 1.2)

func _patrol() -> void:
	# Sıra bir arama turudur; yapay zekâ isterse oda adına göre de seçer.
	for p: Array in [
		[&"stairs", 34.5, 16], [&"library", 25, 16.8], [&"gallery", 26, 22], [&"treasury", 36.5, 22.5],
		[&"hall", 21, 19], [&"hall", 11, 22.5], [&"guest", 3, 22.5], [&"armory", 6.5, 17.5],
		[&"corridor", 3, 10.5], [&"pantry", 3.5, 5], [&"kitchen", 12.5, 7], [&"dining", 21, 7.2],
		[&"guard", 32.5, 5], [&"corridor", 36, 10.5],
	]:
		point(K.PATROL, &"patrol", p[0], Vector3(p[1], 0, p[2]))
