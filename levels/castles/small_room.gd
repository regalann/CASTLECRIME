extends LevelLayout
## Birinci hedef için tek oda: iki oyuncu, boy aktarımı, yüksekte eşyalar, bir alçak geçit, bir merdiven.

func _define() -> void:
	title = "Deneme Odası"
	room("R", &"room", "Deneme Odası")
	room("N", &"nook", "Alçak Geçit Arkası", TILE).dead_end = true
	room("B", &"balcony", "Balkon", DARK_WOOD).dead_end = true
	floor_plan(0, ["RRRRN", "RRRRN", "RRRRN"])
	floor_plan(1, ["rrrr.", "rrrr.", "rrBB."])
	stairs_up(&"room", Vector2i(0, 2), Vector2i.RIGHT)
	rail(&"balcony", &"room")
	crawl(&"room", &"nook", 1)
	shelf_loot(&"goblet_gold", &"room", Wall.N, 4.0, 2.40)
	shelf_loot(&"crown", &"room", Wall.N, 10.0, 2.85)
	loot(&"candelabra_silver", place(&"furniture/table_medium", &"room", 3.4, 4.6))
	loot(&"coin_stack_small", against(&"furniture/pedestal", &"nook", Wall.E, 6.0))
	loot(&"vase_porcelain", against(&"furniture/pedestal", &"balcony", Wall.E, 2.0))
	hide(&"wardrobe", &"room", Wall.W, 2.4)
	hide(&"chest", &"room", Wall.E, 10.0)
	hide(&"curtain", &"balcony", Wall.S, 4.0)
	torch(&"room", Wall.N, 7.0)
	torch(&"nook", Wall.N, 2.0)
	torch(&"balcony", Wall.S, 6.6)
	extraction = area(&"room", 12.0, 1.0, 2.0, 2.0)
	spawn(&"room", 8.0, 4.0, 180)
	spawn(&"room", 10.0, 4.0, 180)
	patrol([&"room", &"balcony"])
