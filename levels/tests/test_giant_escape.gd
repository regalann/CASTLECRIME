extends CreatureTest
## Yüksek odada dev olan, boyunu geri verip saklanmaya yetişebilir mi? Gerçek şato sahibiyle denenir:
## dev en yüksek rafların altındadır, sahip onun gürültüsüne uyanır, dev REACTION kadar sonra boyunu
## vermeye başlar, dolaba sığınca koşup girer. Yetişemiyorsa odaya dolap koy ya da sahibin yolunu uzat.

const S := EventBus.OwnerState
const GIANT := 5.80          # beş kişilik ekipte en yüksek eşyanın istediği boy
const HIGH := 4.0            # bundan uzun boy isteyen eşyaların altı denenir
const REACTION := 0.5        # sn, uyarıyı görüp tuşa basana kadar
const NEAREST := 5           # en yakın bu kadar saklanma yerinden biri kurtarmalı
const SEARCH := 75.0         # sn, saklandıktan sonra bu kadar aranır

func test_01() -> void: await _check_day(1)
func test_02() -> void: await _check_day(2)
func test_03() -> void: await _check_day(3)
func test_04() -> void: await _check_day(4)
func test_05() -> void: await _check_day(5)
func test_06() -> void: await _check_day(6)
func test_07() -> void: await _check_day(7)
func test_08() -> void: await _check_day(8)
func test_09() -> void: await _check_day(9)
func test_10() -> void: await _check_day(10)

func before_each() -> void:
	castle_path = ""
	EventBus.player_caught.connect(_on_caught)
	_links.append([&"player_caught", _on_caught])

func _on_caught(peer_id: int) -> void:
	log.append(peer_id)

func _check_day(day: int) -> void:
	await open_castle(CastleList.PATHS[day - 1])
	level.fit_players(Tuning.MAX_PLAYERS)
	var thief := add_thief(lord.global_position, GIANT)
	for loot in level.markers(K.LOOT):
		if loot.needed_height() < HIGH or level.layout.room_by_id(loot.room).open_sky:
			continue
		var below := Vector3(loot.global_position.x, loot.floor_y, loot.global_position.z) + loot.global_basis.z * 0.6
		var from := NavigationServer3D.map_get_closest_point(level.get_world_3d().navigation_map, below)
		check("%s (%s) altındaki dev hiçbir dolaba yetişemiyor" % [loot.tag, loot.room],
				_nearest_spots(from).any(func(spot: LevelMarker) -> bool: return _survives(thief, from, spot)))

func _nearest_spots(from: Vector3) -> Array[LevelMarker]:
	var lengths: Dictionary[int, float] = {}
	var spots := level.markers(K.HIDE)
	for spot in spots:
		var path := NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, from, _front(spot), true)
		var length := 0.0 if path and path[-1].distance_to(_front(spot)) < 1.0 else INF
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		lengths[spot.id] = length
	spots.sort_custom(func(a: LevelMarker, b: LevelMarker) -> bool: return lengths[a.id] < lengths[b.id])
	return spots.slice(0, NEAREST)

## Saklanmak için durulan yer.
func _front(spot: LevelMarker) -> Vector3:
	return spot.global_position + spot.global_basis.z * (HideSpot.STYLES[spot.tag].depth + 0.55)

func _survives(thief: Thief, from: Vector3, spot: LevelMarker) -> bool:
	creatures.setup(level)
	creatures.thieves.reset()
	lord = creatures.castle_owner
	lord.use_random_seed(7)
	log.clear()
	thief.set_height(GIANT)
	thief.at(from)
	noise(from, Tuning.VOICE_SHOUT)
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)
	run(REACTION)
	var fits := minf(spot.max_height, 2.0)
	while thief.body.height > fits:
		thief.set_height(maxf(thief.body.height - TransferRules.rate(thief.body.height) * DT, fits))
		run(DT)
	walk(thief, _front(spot), MovementRules.Gait.RUN)
	run(20.0, func() -> bool: return thief.arrived() or not log.is_empty())
	if log.is_empty():
		EventBus.hide_entered.emit(spot.id, thief.body.peer_id)
		thief.at(spot.global_position)
		run(SEARCH, func() -> bool: return not log.is_empty() or lord.state == S.RETURNING)
	return log.is_empty()
