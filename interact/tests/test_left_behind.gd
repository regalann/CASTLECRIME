extends TestCase
## Kimsenin uzanamayacağı yerde kalan eşya geri gelir; uzanılabilen yerde kalır.

var stage: HeistStage
var items: ItemWorld
var me: PlayerBody
var spot: Vector3   # oyuncunun eşyayı elden çıkardığı yer

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	items = stage.interaction.items

func _open(scene: String, day: int) -> void:
	await stage.open(scene, day)
	await stage.level.wait_navigation()

func _start() -> void:
	await _open(HeistStage.CASTLE, 1)
	spot = stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position
	me = stage.player(1, spot)
	await frames(5)

## Oyuncu eşyayı elden çıkarır, eşya `at`ta durup kalır. Beklenecek süre kısaltılır.
func _leave(i: GameItem, at: Vector3) -> void:
	items.take(1, i)
	items.put_down(1, i)
	i.release(at)
	await frames(90)
	i.still = InteractTuning.LOST_TIME - 0.1
	await frames(15)

## Üst katı olmayan bir odanın çatısı.
func _roof() -> Vector3:
	var plan := stage.level.layout
	for r in plan.rooms:
		for c in r.cells:
			if r.level == 0 and not r.open_sky and plan.occupant(1, c.x, c.y) == null:
				var at := stage.level.to_global(Vector3(c.x + 0.5, 0.0, c.y + 0.5) * LevelLayout.CELL)
				var top := InteractRules.surface_below(stage.get_world_3d(), at + Vector3.UP * 12.0, 9.0, BodyTuning.LAYER_WORLD)
				if top != Vector3.INF:
					return top
	return Vector3.INF

func _flat(a: Vector3, b: Vector3) -> float:
	return InteractRules.flat_distance(a, b)

func test_item_on_the_roof_comes_back() -> void:
	await _start()
	var i := stage.low_item()
	var roof := _roof()
	check("çatı yok", roof != Vector3.INF)
	await _leave(i, roof + Vector3.UP * 0.1)
	check("atanın yanına gelmedi: %s" % i.global_position, _flat(i.global_position, spot) < 1.5 and absf(i.global_position.y - spot.y) < 0.3)
	check("atanın içinde belirdi", _flat(i.global_position, me.global_position) > 0.25)
	equal("yerde", i.state, GameItem.State.LOOSE)
	await frames(30)
	equal("alınamıyor", await stage.grab(me, i), &"")
	equal("eşya sesi çıktı", stage.seen(&"noise_made").filter(func(n: Array) -> bool:
			return n[2] == EventBus.NoiseKind.ITEM and _flat(n[0], spot) < 2.0).size(), 0)

func test_lost_twice_goes_home() -> void:
	await _start()
	var i := stage.low_item()
	var roof := _roof()
	await _leave(i, roof + Vector3.UP * 0.1)
	i.release(roof + Vector3.UP * 0.1)
	await frames(90)
	i.still = InteractTuning.LOST_TIME - 0.1
	await frames(15)
	check("ilk yerine dönmedi: %s" % i.global_position, i.global_position.distance_to(i.home.origin) < 0.3)

func test_item_fallen_out_of_the_castle_comes_back() -> void:
	await _start()
	var i := stage.low_item()
	items.take(1, i)
	items.put_down(1, i)
	i.release(Vector3(-40.0, InteractTuning.FALL_LIMIT - 1.0, 0.0))
	await frames(5)
	check("düşen geri gelmedi: %s" % i.global_position, _flat(i.global_position, spot) < 1.5)

func test_reachable_item_stays() -> void:
	await _start()
	var i := stage.low_item()
	var at := spot + Vector3(3.0, 0.1, 0.0)
	await _leave(i, at)
	check("yerdeki eşya yerinden oynadı", _flat(i.global_position, at) < 0.3)

## Dolabın tepesi bir arkadaşın boyuyla alınır, tek kişiyle alınmaz.
func test_wardrobe_top_needs_a_crew() -> void:
	await _start()
	var friend := stage.player(2, spot + Vector3(1.5, 0.0, 0.0))
	var i := stage.low_item()
	var top := Vector3.INF
	for m in stage.level.markers(LevelMarker.Kind.HIDE):
		if m.tag == &"wardrobe" and m.floor_y < 0.5 and m.floor_y > -0.5:
			top = InteractRules.surface_below(stage.get_world_3d(), m.global_position * Vector3(1, 0, 1) + Vector3.UP * 3.0, 2.0, BodyTuning.LAYER_WORLD)
			if top != Vector3.INF and top.y > 2.1:
				break
	check("dolap yok", top != Vector3.INF)
	await _leave(i, top + Vector3.UP * 0.05)
	check("iki kişiyken yerinde kalmadı: %s" % i.global_position, _flat(i.global_position, top) < 0.5 and i.global_position.y > 2.0)
	friend.free()
	i.still = InteractTuning.LOST_TIME - 0.1
	await frames(15)
	check("tek kişi kalınca dönmedi: %s" % i.global_position, _flat(i.global_position, spot) < 1.5)

## Merdivende elden çıkan eşya basamağa değil, yakın uçtaki düz zemine gelir: basamakta uzun olanı devrilir.
func test_item_lost_from_the_stairs_lands_at_the_near_end() -> void:
	await _open(CastleList.scene_for_day(6), 6)
	var stairs := stage.level.layout.stairs[0]
	for share: float in [0.25, 0.75]:
		spot = stage.level.to_global(stairs.bottom.lerp(stairs.top, share))
		spot = InteractRules.surface_below(stage.get_world_3d(), spot + Vector3.UP, 2.0, BodyTuning.LAYER_WORLD)
		check("merdivende durmuyor", LeftBehind.is_on(stairs, stage.level.to_local(spot)))
		me = stage.player(1, spot)
		await frames(5)
		var i := stage.low_item()
		items.take(1, i)
		equal("eline almadı", i.holder, 1)
		items.put_down(1, i)
		var end := stage.level.to_global(stairs.bottom if share < 0.5 else stairs.top)
		me.free()
		i.release(Vector3(-40.0, InteractTuning.FALL_LIMIT - 1.0, 0.0))
		await frames(60)
		check("yakın uca gelmedi: %s, uç %s" % [i.global_position, end], _flat(i.global_position, end) < 1.5 and absf(i.global_position.y - end.y) < 0.3)
		check("basamakta kaldı", not LeftBehind.is_on(stairs, stage.level.to_local(i.global_position)))

## Üst katın döşemesinin altı basılacak yer değildir: tavana yakın eşyayı üst kattaki döşemenin içinden alamaz.
func test_no_reach_through_the_floor_above() -> void:
	await _open(CastleList.scene_for_day(8), 8)
	var under := Vector3(15.52, 2.85, 12.3)
	check("üstte kat yok", stage.level.layout.occupant(1, floori(under.x / LevelLayout.CELL), floori(under.z / LevelLayout.CELL)) != null)
	check("tek kişi döşemenin içinden aldı", not LeftBehind.can_reach(stage.level, under, 0.2, 1))
	check("beş kişi alamadı", LeftBehind.can_reach(stage.level, under, 0.2, 5))

## Şatonun kendi koyduğu hiçbir eşya kaybolmuş sayılmaz: her şatoda, her kalabalıkta.
func test_every_shelf_is_reachable() -> void:
	for day in range(1, 11):
		await _open(CastleList.scene_for_day(day), day)
		stage.open_safes()
		stage.open_glass_cases()
		for crew: int in [1, 2, 5]:
			stage.level.fit_players(crew)
			await frames(2)
			for i in items.all():
				if i.tag != OwnerKey.TAG:
					check("%d. şato, %d kişi: %s %s" % [day, crew, i.tag, i.grab_point().snappedf(0.1)],
							LeftBehind.can_reach(stage.level, i.grab_point(), i.half_width(), crew))
