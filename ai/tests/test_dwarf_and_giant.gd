extends CreatureTest
## Boy sınırı yok: ekip 0,50 m cüceye, biri 7,25 m deve dönüşebilir. Canlılar ikisine de hazır olmalı.

const S := EventBus.OwnerState
const DWARF := 0.50              # Tuning.HEIGHT_MIN
const GIANT := 7.25              # beş kişilik ekipte dört arkadaşın verdiği boy
const GRID := 0.4                # m, cücenin durabildiği yerlerin tarandığı aralık

func before_each() -> void:
	castle_path = ""
	for signal_name: StringName in [&"cat_state_changed", &"owner_state_changed", &"drop_forced", &"player_caught"]:
		var record := func(...args: Array) -> void: log.append([signal_name] + args)
		EventBus.connect(signal_name, record)
		_links.append([signal_name, record])

func _open(day: int) -> void:
	await open_castle(CastleList.scene_for_day(day))

func _room_height(id: StringName) -> float:
	return level.layout._by_id[id].height

func _wake_at(at: Vector3) -> void:
	noise(at, 9.0)
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)

func _caught() -> Array:
	return log.filter(func(e: Array) -> bool: return e[0] == &"player_caught").map(func(e: Array) -> int: return e[1])

func _fits(at: Vector3, radius: float, tall: float) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall - 0.06
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = BodyTuning.SOLID
	query.transform.origin = at + Vector3.UP * (tall * 0.5 + 0.02)
	return level.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _has_floor(at: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at + Vector3.DOWN * 0.3, BodyTuning.LAYER_WORLD)
	return not level.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Çömelmiş cücenin sığdığı, devriye noktalarından yürüyerek varılan bütün yerler.
func _dwarf_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	var seen := {}
	var queue: Array[Vector3i] = []
	for marker in level.markers(K.PATROL):
		var key := Vector3i(roundi(marker.global_position.x / GRID), roundi(marker.floor_y * 10.0), roundi(marker.global_position.z / GRID))
		if not seen.has(key):
			seen[key] = true
			queue.append(key)
	while queue:
		var key: Vector3i = queue.pop_back()
		var at := Vector3(key.x * GRID, level.global_position.y + key.y / 10.0, key.z * GRID)
		if not _fits(at, 0.13, DWARF * BodyTuning.CROUCH_RATIO) or not _has_floor(at) or level.room_at(at + Vector3.UP * 0.1) == &"":
			continue
		places.append(at)
		for step: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			if not seen.has(key + step):
				seen[key + step] = true
				queue.append(key + step)
	return places

# --- Şato sahibi ---

## Hiçbir şatoda cücenin, sahibin görüp de tutamadığı bir köşesi yok.
func test_no_corner_is_safe_for_a_seen_dwarf() -> void:
	for day in range(1, CastleList.PATHS.size() + 1):
		await _open(day)
		var home := lord.global_position
		var body := add_thief(home, DWARF).body
		thieves.back().crouch()
		var safe: Array[Vector3] = []
		var hidden := 0
		var far := 0
		var places := _dwarf_places()
		for at in places:
			body.global_position = at
			lord.global_position = home
			var path := lord.route(at)
			lord.global_position = path[-1] if path else home
			lord.rotation.y = atan2(lord.global_position.x - at.x, lord.global_position.z - at.z)
			if lord._can_grab(body, true):
				continue
			far += 1
			if not lord.can_see(body):
				hidden += 1
			elif lord.flat_distance(at) > CreatureTuning.OWNER_CORNER_RANGE or absf(at.y - lord.global_position.y) > CreatureTuning.OWNER_GRAB_HEIGHT:
				safe.append(at)
		print("  %2d. şato: %d yer, %d'ine uzanamıyor, %d'inde göremiyor" % [day, places.size(), far, hidden])
		check("%d. şatoda cüce için tarayacak yer bulunamadı" % day, places.size() > 500)
		equal("%d. şatoda görülüp tutulamayan yerler" % day, safe, [] as Array[Vector3])
		body.free()
		thieves.clear()

func test_owner_catches_a_dwarf() -> void:
	await _open(1)
	var thief := add_thief(Vector3(20, 0, 19), DWARF)
	_wake_at(thief.body.global_position)
	var seconds := run(40.0, func() -> bool: return not _caught().is_empty())
	equal("salonun ortasındaki cüce", _caught(), [1])
	print("  ortadaki cüce %.1f sn'de yakalandı" % seconds)

## Yatağın duvar tarafı, sandıkların arası: sahip oraya yürüyemez ama gördüğü cüceye uzanır.
func test_owner_reaches_into_corners_he_cannot_walk_to() -> void:
	var tried := 0
	for day: int in [4, 7, 10]:
		await _open(day)
		var home := lord.global_position
		var thief := add_thief(home, DWARF)
		var spot := Vector3.INF
		var gap := CreatureTuning.OWNER_GRAB_STRETCH
		for at in _dwarf_places():
			thief.body.global_position = at
			lord.global_position = lord.route(at)[-1]
			lord.rotation.y = atan2(lord.global_position.x - at.x, lord.global_position.z - at.z)
			if lord.flat_distance(at) > gap and lord.can_see(thief.body):
				gap = lord.flat_distance(at)
				spot = at
		lord.global_position = home
		if spot != Vector3.INF:
			tried += 1
			thief.at(spot)
			_wake_at(spot)
			var seconds := run(40.0, func() -> bool: return not _caught().is_empty())
			equal("%d. şato, %s: yürünen yere %.1f m uzaktaki cüce" % [day, level.room_at(spot + Vector3.UP * 0.1), gap], _caught(), [1])
			print("  %d. şato, %s: %.1f m uzaktaki cüce %.1f sn'de yakalandı" % [day, level.room_at(spot + Vector3.UP * 0.1), gap, seconds])
		thief.body.free()
		thieves.clear()
		log.clear()
	check("denenecek köşe kalmadı; şatolar değiştiyse günleri güncelle", tried > 0)

## Masanın altına kaçan cüce görünmez olur; sahip onu kaybeder ama orada takılıp kalmaz.
func test_hidden_dwarf_does_not_stall_the_search() -> void:
	await _open(1)
	var home := lord.global_position
	var body := add_thief(home, DWARF).body
	var spot := Vector3.INF
	for at in _dwarf_places():
		body.global_position = at
		lord.global_position = lord.route(at)[-1]
		lord.rotation.y = atan2(lord.global_position.x - at.x, lord.global_position.z - at.z)
		if not lord._can_grab(body, true) and not lord.can_see(body):
			spot = at
			break
	lord.global_position = home
	check("birinci şatoda görünmeyen yer yok", spot != Vector3.INF)
	body.global_position = spot
	_wake_at(spot)
	run(200.0, func() -> bool: return lord.state == S.SLEEPING)
	equal("sonunda", lord.state, S.SLEEPING)
	equal("yakalanan", _caught(), [])

## Yüksek odadaki devin başı ve beli kapının üstünde kalır; yandaki odadan bacakları görünür.
func test_giant_is_seen_through_a_door() -> void:
	var found := 0
	for day in range(1, CastleList.PATHS.size() + 1):
		await _open(day)
		var body := add_thief(lord.global_position, GIANT).body
		lord.state = S.SEARCHING
		for room_point in level.markers(K.PATROL):
			if _room_height(room_point.room) < GIANT:
				continue
			var at := room_point.global_position
			body.global_position = at
			# Yandaki odalarda, metre aralıklı duruş yerleri.
			for x in range(-10, 11):
				for z in range(-10, 11):
					var stand := NavigationServer3D.map_get_closest_point(lord._nav_map, at + Vector3(x, 0, z))
					var from := level.room_at(stand + Vector3.UP * 0.1)
					if from == &"" or from == room_point.room or absf(stand.y - at.y) > 0.5:
						continue
					lord.global_position = stand
					lord.rotation.y = atan2(stand.x - at.x, stand.z - at.z)
					var legs := lord.clear_line(lord._eye(), at + Vector3.UP * CreatureTuning.OWNER_EYE)
					var above := lord.clear_line(lord._eye(), at + Vector3.UP * GIANT * 0.5) or lord.clear_line(lord._eye(), at + Vector3.UP * (GIANT - 0.12))
					if legs and not above and lord.global_position.distance_to(at) < 12.0:
						found += 1
						if not lord.can_see(body):
							check("%d. şato: %s içindeki dev %s tarafından görülmedi" % [day, room_point.room, from], false)
		body.free()
		thieves.clear()
	print("  kapıdan yalnızca bacakları görünen %d durum denendi" % found)
	check("hiçbir şatoda kapıdan bakılan yüksek oda yok", found > 0)

func test_owner_catches_a_giant() -> void:
	for day in range(1, CastleList.PATHS.size() + 1):
		await _open(day)
		var rooms := level.markers(K.PATROL).filter(func(m: LevelMarker) -> bool: return _room_height(m.room) >= GIANT)
		if rooms.is_empty():
			continue
		var thief := add_thief(rooms[0].global_position, GIANT)
		_wake_at(thief.body.global_position)
		var seconds := run(90.0, func() -> bool: return not _caught().is_empty())
		equal("%d. şatoda yüksek odadaki dev" % day, _caught(), [1])
		print("  %d. şato, %s: dev, sahip uyandıktan %.1f sn sonra yakalandı" % [day, rooms[0].room, seconds])
		return
	check("yüksek odası olan şato yok", false)

# --- Kedi ---

func test_cat_chases_a_dwarf_and_fears_a_giant() -> void:
	await _open(1)
	var dwarf := add_thief(cat.global_position + Vector3(-2.5, 0, 0), DWARF)
	noise(cat.global_position, 4.0)
	run(8.0, func() -> bool: return seen_in_log(&"drop_forced") > 0)
	equal("cüceye atladı", seen_in_log(&"drop_forced"), 1)
	dwarf.at(Vector3(500, 0, 500))
	var ceiling := _room_height(level.room_at(cat.global_position + Vector3.UP * 0.1))
	var giant := add_thief(cat.global_position + Vector3(-2.5, 0, 0), GIANT)
	giant.body.body_height = minf(GIANT, ceiling - 0.05)
	run(2.0)
	equal("devi görünce", cat.state, EventBus.CatState.SCARED)

# --- Öteki canlılar ---

func _noises_of(kind: EventBus.NoiseKind) -> Array[float]:
	var heard: Array[float] = []
	var hear := func(_at: Vector3, loudness: float, noise_kind: EventBus.NoiseKind, _id: int) -> void:
		if noise_kind == kind:
			heard.append(loudness)
	EventBus.noise_made.connect(hear)
	_links.append([&"noise_made", hear])
	return heard

## Kazlar cüceden kaçar, koşan devi kovalar.
func test_geese_flee_the_dwarf_and_chase_the_giant() -> void:
	await _open(2)
	var flock := creatures.flocks[0] as GooseFlock
	var corner := func(x: float, z: float) -> Vector3: return Vector3(flock._zone.position.x + x, 0, flock._zone.position.z + z)
	run(1.0)
	var dwarf := add_thief(flock.members[0].global_position + Vector3(-4, 0, 0), DWARF)
	walk(dwarf, flock.members[0].global_position)
	var from := flock.members[0].global_position
	run(4.0, func() -> bool: return flock.state == GooseFlock.State.HERDED)
	equal("cüce yaklaşınca", flock.state, GooseFlock.State.HERDED)
	run(3.0)
	check("kazlar yerinden kıpırdamadı", flock.members[0].flat_distance(from) > 1.0)
	dwarf.at(Vector3(500, 0, 500))
	run(CreatureTuning.GOOSE_CALM_TIME + 2.0)
	var honks := _noises_of(EventBus.NoiseKind.OBSTACLE)
	var giant := add_thief(corner.call(1, 14), GIANT)
	walk(giant, corner.call(26, 1), MovementRules.Gait.RUN)
	run(8.0, func() -> bool: return flock.state == GooseFlock.State.CHASING)
	equal("koşan dev", flock.state, GooseFlock.State.CHASING)
	run(3.0)
	check("deve bağırmadılar", honks.size() > 3)

## Penguenler cücelerin arasındaki devin peşine takılır; hepsi cüceyse şaşırırlar.
func test_penguins_follow_the_giant() -> void:
	await _open(7)
	var flock := creatures.flocks[0] as PenguinFlock
	run(2.0)
	var start := flock._center()
	var side := (flock._rounds[1] - flock._rounds[0]).normalized()
	add_thief(start + side * 3.0, DWARF)
	add_thief(start + side * 3.5, DWARF)
	run(1.0)
	equal("iki cüce", flock.state, PenguinFlock.State.CONFUSED)
	var giant := add_thief(start + side * 4.0, GIANT)
	walk(giant, flock._rounds[2])
	run(10.0)
	equal("dev gelince", [flock.state, flock._mother], [PenguinFlock.State.FOLLOWING, giant.body.peer_id])
	check("peşinden gelmediler", flock._center().distance_to(start) > 2.0)

## Askerler kıpırdayan cüceyi de devi de görür.
func test_soldiers_catch_a_moving_dwarf_and_giant() -> void:
	for height: float in [DWARF, GIANT]:
		await _open(8)
		var squad := creatures.flocks[0] as SoldierSquad
		var center := squad._zone.get_center()
		var thief := add_thief(Vector3(center.x, 0, center.z) + Vector3(2, 0, 0), height)
		var alarms := _noises_of(EventBus.NoiseKind.OBSTACLE)
		EventBus.castle_cycle_changed.emit(&"soldiers", true)
		run(2.0)
		equal("%.2f m dururken" % height, alarms.size(), 0)
		walk(thief, thief.body.global_position + Vector3(0, 0, 3))
		run(1.5)
		equal("%.2f m kıpırdayınca" % height, [squad.state, alarms.size()], [SoldierSquad.State.ALARM, 1])
		thief.body.free()
		thieves.clear()

## Cücenin ince, devin kalın sesi ejderhaya ninnidir.
func test_dwarf_and_giant_sing_the_lullaby() -> void:
	await _open(10)
	var dragon := creatures._all.filter(func(c: Creature) -> bool: return c is Dragon)[0] as Dragon
	add_thief(dragon.global_position + Vector3(4, 0, 0), DWARF)
	add_thief(dragon.global_position + Vector3(4, 0, 2), GIANT)
	noise(dragon.global_position, 1.8)
	run(0.1)
	equal("tek göz", dragon.state, Dragon.State.STIRRING)
	for i in 6:
		for thief in thieves:
			noise(thief.body.global_position, Tuning.VOICE_NORMAL, EventBus.NoiseKind.VOICE, thief.body.peer_id)
		run(1.0)
	equal("ninni", [dragon.state, dragon.ear.alert], [Dragon.State.BREATHING, 0.0])

## Tablo göz hizasına bakar: cüce altından, dev üstünden geçer.
func test_portrait_misses_both() -> void:
	await _open(4)
	var portrait := creatures._all.filter(func(c: Creature) -> bool: return c is Portrait)[0] as Portrait
	for creature in creatures._all:
		if creature is Ghost:
			creature.global_position = Vector3(500, 0, 500)
	var shouts := _noises_of(EventBus.NoiseKind.OBSTACLE)
	var before := portrait.global_position - portrait.global_basis.z * 2.0
	var ceiling := _room_height(level.room_at(before + Vector3.UP * 0.1))
	add_thief(before, DWARF)
	add_thief(before + portrait.global_basis.x * 0.8, GIANT).body.body_height = minf(GIANT, ceiling - 0.05)
	run(CreatureTuning.PORTRAIT_NOTICE_TIME + 2.0)
	equal("bağırış", shouts.size(), 0)
