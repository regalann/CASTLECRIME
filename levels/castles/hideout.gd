extends LevelLayout
## Hırsızların üssü: kırda eski bir değirmen (docs/us.md). Bütün duraklar kapıdan girince görünür.
## Değirmen ile oyun köşesi en uzun devin dik durabileceği tek bir mekândır.
## Kulenin çatısı, dönen kanatları ve çevredeki kır visuals/ işidir.

func _define() -> void:
	title = "Eski Değirmen"
	facades = [&"structure/wall_scaffold", &"structure/wall_window_open_scaffold", &"structure/wall"]
	inner_walls = [&"structure/wall_scaffold", &"structure/wall"]
	room("M", &"mill", "Değirmen")
	room("G", &"games", "Oyun Köşesi")
	room("W", &"workshop", "Atölye", DARK_WOOD)
	room("L", &"loft", "Yatakhane")
	room("Y", &"yard", "Avlu", GRASS).open_sky = true
	floor_plan(0, [
		"WWMMMGG",
		"WWMMMGG",
		"YYMMMGG",
		"YYYYYYY",
		"YYYYYYY",
		"YYYYYYY",
	])
	floor_plan(1, [
		"LLmmmgg",
		"LLmmmgg",
		"..mmmgg",
	])
	floor_plan(2, [
		"..mmm..",
		"..mmm..",
		"..mmm..",
	])
	_passages()
	_mill()
	_games()
	_workshop()
	_loft()
	_yard()
	patrol([&"mill", &"games", &"workshop", &"loft", &"yard"])

func _passages() -> void:
	merge(&"mill", &"games", true)
	wide(&"mill", &"yard", 1)
	wide(&"workshop", &"mill", 1)
	door(&"workshop", &"yard", 1)
	door(&"games", &"yard", 1)
	stairs_up(&"mill", Vector2i(3, 0), Vector2i.LEFT)
	rail(&"loft", &"mill")
	# Yatakhaneden kısa yol: kırık korkuluktan atlamak.
	rail_break(&"loft", &"mill", 1)
	# Kanatların mili kulenin avluya bakan yüzünden çıkar.
	blank_wall(&"mill", Wall.S)
	open_view(&"yard")
	road(&"yard", Wall.S, 14.0)

func _mill() -> void:
	# Masanın arkası, odanın ortası değirmenin dişlilerine ayrıldı (6,0; 5,4; yarıçapı 1,4 m).
	var table := place(&"furniture/table_long", &"mill", 6.0, 8.2, 90)
	station(&"map", table, 0.0, Vector2(2.4, 1.2))
	chandelier(&"mill", 6.0, 8.6)
	wall_station(&"hats", &"mill", Wall.S, 2.2, 1.6, Vector2(1.9, 0.8))
	# Boyunu ölçmek için: boy verince kaç metre olduğun buradan okunur.
	against(&"decor/height_ruler", &"mill", Wall.S, 9.8)
	torch(&"mill", Wall.S, 8.4)
	torch(&"mill", Wall.W, 9.6)
	against(&"furniture/crates_stacked", &"mill", Wall.N, 10.4)
	# Değirmenin eski çarkları.
	hang(&"decor/gear_large", &"mill", Wall.N, 8.0, 7.2)
	hang(&"decor/gear_medium", &"mill", Wall.N, 9.63, 6.61)

func _games() -> void:
	wall_station(&"dart", &"games", Wall.N, 2.2, 1.73, Vector2(1.6, 1.6)).settings["line"] = 2.37
	wall_station(&"trophies", &"games", Wall.E, 3.4, 1.7, Vector2(3.2, 2.4))
	fireplace(&"games", Wall.E, 8.0)

	place(&"furniture/rug_rectangle_a", &"games", 3.6, 7.4)
	var table := place(&"furniture/table_rustic_medium", &"games", 3.6, 7.4)
	var seats := PackedVector3Array()
	# Oturma sırası güneyden başlar, saat yönünün tersine döner; sıra da böyle geçer.
	for turn: float in [0.0, 90.0, 180.0, -90.0]:
		var out := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(turn)) * 1.15
		place(&"furniture/chair_rustic", &"games", 3.6 + out.x, 7.4 + out.z, turn - 90.0)
		seats.append(spot(&"games", 3.6 + out.x, 7.4 + out.z))
	station(&"cards", table, 0.0, Vector2(1.2, 1.2)).settings["seats"] = seats
	chandelier(&"games", 3.6, 7.4)

	against(&"furniture/couch", &"games", Wall.S, 2.0)
	against(&"furniture/keg", &"games", Wall.N, 5.2)
	torch(&"games", Wall.N, 4.0)

func _workshop() -> void:
	station(&"bench", place(&"furniture/table_medium_long", &"workshop", 3.4, 1.35), 0.0, Vector2(2.0, 0.6))
	# Alet rafı kapının yanında: alınan alet doğruca kamyonete gider.
	for z: float in [4.2, 5.8]:
		against(&"furniture/shelves", &"workshop", Wall.W, z, -0.16)
	station(&"rack", pieces[-1], 90.0, Vector2(2.2, 0.35)).pos.z -= 0.8
	against(&"decor/clockwork_box", &"workshop", Wall.N, 6.4)
	against(&"furniture/barrel_small_stack", &"workshop", Wall.E, 3.0)
	against(&"furniture/box_small", &"workshop", Wall.S, 3.4)
	torch(&"workshop", Wall.W, 2.4)
	torch(&"workshop", Wall.S, 4.6)

func _loft() -> void:
	for z: float in [1.4, 3.1, 4.8]:
		against(&"furniture/bed_floor", &"loft", Wall.W, z)
	for x: float in [4.0, 5.7]:
		against(&"furniture/bed_floor", &"loft", Wall.S, x)
	place(&"furniture/rug_oval_a", &"loft", 4.6, 3.0)
	against(&"furniture/trunk_medium_a", &"loft", Wall.N, 3.8)
	torch(&"loft", Wall.S, 2.0)

func _yard() -> void:
	van(&"yard", 14.0, 12.8)
	# Kamyonetin iki yanında, yüzleri değirmenin kapısına dönük: ilk karede kule ve kanatlar bütün görünür.
	for at: Vector2 in [Vector2(9.0, 13.3), Vector2(18.6, 13.3), Vector2(20.2, 13.9), Vector2(7.4, 13.9), Vector2(21.8, 14.4)]:
		spawn(&"yard", at.x, at.y, rad_to_deg((Vector2(14.0, 4.0) - at).angle_to(Vector2.DOWN)))
	place(&"structure/well", &"yard", 5.0, 9.0)
	place(&"structure/tree", &"yard", 24.0, 9.6, 40)
	place(&"structure/tree", &"yard", 3.0, 13.4, 160)
	var hay := against(&"decor/hay_bale", &"yard", Wall.N, 1.6)
	on(hay, &"decor/hay_bale", 0.45, 0.0, 0, 8.0)
	against(&"decor/hay_bale", &"yard", Wall.N, 2.8)
	place(&"decor/trough", &"yard", 5.0, 11.0)
	place(&"furniture/barrel_large", &"yard", 21.6, 5.6)
	# Kapının iki yanındaki meşaleler: kulenin yüzü avlunun köşesinden 4 m içeridedir.
	for x: float in [11.2, 16.8]:
		light(&"torch", place(&"props/torch_mounted", &"yard", x, 4.0 + WALL, 0.0, TORCH_HEIGHT), Vector3(0, 0.5, 0.35))
