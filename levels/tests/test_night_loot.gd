extends CastleCase
## Her gece başka ganimet: eşyalar yer değiştirir, gözde değişir, günün dengesi ve boy kuralları bozulmaz.

const SEEDS: Array[int] = [1, 2, 3, 77, 123456789, 0x7fffffff]
const NIGHTS := 20

func _open_night(day: int, night_seed: int) -> void:
	if level:
		level.free()
	level = (load(CastleList.PATHS[day - 1]) as PackedScene).instantiate()
	level.day = day
	level.night_seed = night_seed
	add_child(level)
	await level.wait_navigation()
	await frames(1)

func _plan(day: int, night_seed := 0) -> LevelLayout:
	var castle: Level = (load(CastleList.PATHS[day - 1]) as PackedScene).instantiate()
	var plan: LevelLayout = castle.layout_script.new()
	castle.free()
	if night_seed:
		plan.shuffle_loot(night_seed)
	return plan

func _loot(plan: LevelLayout) -> Array:
	return plan.points.filter(func(p: LevelLayout.Point) -> bool: return p.kind == K.LOOT)

func _tags(plan: LevelLayout) -> Array:
	return _loot(plan).map(func(p: LevelLayout.Point) -> StringName: return p.tag)

func _star(plan: LevelLayout) -> Array:
	return _loot(plan).filter(func(p: LevelLayout.Point) -> bool: return p.star)

## On şato, altı ayrı gece, beş ayrı ekip: her eşyaya yetişilir, hiçbiri mobilyaya, kapıya ya da tavana girmez.
func test_every_night_can_be_played() -> void:
	for day in range(1, Castles.count() + 1):
		for night_seed in SEEDS:
			await _open_night(day, night_seed)
			check_value(day)
			for players in range(1, Tuning.MAX_PLAYERS + 1):
				level.fit_players(players)
				await get_tree().physics_frame
				check_loot(players)
				_check_ceiling(players)
			check_furniture()

func _check_ceiling(players: int) -> void:
	for p: LevelLayout.Point in _loot(level.layout):
		if p.base > 0.0:
			var tip := p.pos.y - p.floor_y - LevelMarker.GRIP + LevelKit.bounds(StringName("loot/%s" % p.tag)).end.y
			check("%s (%s) %d kişide tavana giriyor" % [p.tag, p.room, players], tip <= p.tip_limit + 0.01 or p.pos.y - p.floor_y <= p.base + 0.01)

func test_same_night_is_same_on_every_machine() -> void:
	for day in range(1, Castles.count() + 1):
		var one := _plan(day, 42)
		var two := _plan(day, 42)
		equal("%d. şatoda eşyalar" % day, _tags(one), _tags(two))
		equal("%d. şatoda gözde" % day, _loot(one).find(_star(one)[0]), _loot(two).find(_star(two)[0]))

## Eşyalar aynı eşyalardır; değişen yerleridir. Boysuz alınanlar boysuz alınır kalır.
func test_nights_keep_what_the_castle_has() -> void:
	for day in range(1, Castles.count() + 1):
		var plain := _plan(day)
		equal("%d. şatoda sayısız gecede gözde yok" % day, _star(plain).size(), 0)
		for night_seed in SEEDS:
			var night := _plan(day, night_seed)
			for tier in 3:
				var before := _loot(plain).filter(func(p: LevelLayout.Point) -> bool: return plain._tier(p) == tier).map(func(p: LevelLayout.Point) -> String: return p.tag)
				var after := _loot(night).filter(func(p: LevelLayout.Point) -> bool: return night._tier(p) == tier).map(func(p: LevelLayout.Point) -> String: return p.tag)
				before.sort()
				after.sort()
				equal("%d. şatoda %d. kattaki eşyalar" % [day, tier], after, before)

## Yirmi gecede yerler gerçekten karışır, gözde de değişir.
func test_nights_differ() -> void:
	for day in range(1, Castles.count() + 1):
		var plain := _tags(_plan(day))
		var moved := 0
		var stars: Dictionary[StringName, bool] = {}
		var crown_rooms: Dictionary[StringName, bool] = {}
		for i in NIGHTS:
			var night := _plan(day, hash([day, i]))
			var tags := _tags(night)
			for j in tags.size():
				moved += int(tags[j] != plain[j])
			stars[_star(night)[0].tag] = true
			for p: LevelLayout.Point in _loot(night):
				if p.tag == &"crown":
					crown_rooms[p.room] = true
		var share := moved * 100 / (NIGHTS * plain.size())
		check("%d. şatoda eşyaların yalnızca %%%d'i yer değiştiriyor" % [day, share], share >= 60)
		check("%d. şatoda gözde hep aynı: %s" % [day, stars.keys()], stars.size() >= 4)
		check("%d. şatoda taç hep aynı odalarda: %s" % [day, crown_rooms.keys()], crown_rooms.size() >= 4)
		print("%2d. gecede eşyaların %%%d'i yer değiştiriyor, %d ayrı gözde, taç %d odada" % [day, share, stars.size(), crown_rooms.size()])

func test_star_is_the_most_valuable() -> void:
	for day in range(1, Castles.count() + 1):
		await _open_night(day, 5)
		var stars := level.markers(K.LOOT).filter(func(m: LevelMarker) -> bool: return m.star)
		equal("%d. şatoda bir gözde" % day, stars.size(), 1)
		equal("%d. şatoda adı" % day, level.star(), stars[0].tag)
		for m in level.markers(K.LOOT):
			var is_safe := m.tag == LevelLayout.SAFE_LOOT   # kasadaki külçe yarışa girmez, yeri de değişmez
			check("%d. şatoda %s gözdeden değerli" % [day, m.tag], m.star or is_safe or m.value < stars[0].value)
