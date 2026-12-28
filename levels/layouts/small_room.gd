extends LevelLayout
## Birinci hedef için tek oda: iki oyuncu, boy aktarımı ve yüksekte bir eşya.

func _define() -> void:
	room(&"room", "Deneme Odası", 0, 0, 12, 10)
	room(&"nook", "Alçak Geçit Arkası", 12, 0, 16, 10)
	crawl(&"room", &"nook", 5)
	high_loot(&"golden_goblet", &"room", 6, 2.55, 0.45, 1, 0.5, 100)
	high_loot(&"crown", &"room", 9.5, 3.0, 0.45, 1, 0.5, 250)
	block(&"room", 2, 5, 1, 2, 0.8)
	loot(&"candlestick", &"room", 2, 0.95, 5, 25)
	block(&"nook", 15, 5, 1, 1, 0.8)
	loot(&"gold_bar", &"nook", 15, 0.95, 5, 40)
	hide(&"wardrobe", &"room", 2.5, 0.55, 0)
	hide(&"chest", &"room", 11.4, 8, 270)
	extraction = AABB(Vector3(5, 0, 8), Vector3(2, 3, 1.8))
	point(LevelMarker.Kind.PLAYER_SPAWN, &"spawn", &"room", Vector3(5, 0, 7), 180)
	point(LevelMarker.Kind.PLAYER_SPAWN, &"spawn", &"room", Vector3(7, 0, 7), 180)
	point(LevelMarker.Kind.PATROL, &"patrol", &"room", Vector3(6, 0, 5))
