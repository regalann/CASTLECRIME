extends TestCase
## Planın oynanabilir olduğunu denetler: her yere gidilir, her eşya durur ve alınabilir.

const K := LevelMarker.Kind
const ARM := 1.35               # eşyaya yatayda bu kadar yaklaşılabilmeli
const CLIMBABLE := 1.3          # bundan alçak mobilyanın üstüne çıkılabilir sayılır
const TALL_RADIUS := 0.38

var level: Level

func before_each() -> void:
	await _open("res://levels/castles/castle_01.tscn")

func _open(path: String) -> void:
	if level:
		level.free()
	level = load(path).instantiate()
	add_child(level)
	await level.wait_navigation()
	await frames(1)

## Şato değişince yollar eski şatodan değil, yenisinden gelir.
func test_navigation_follows_level_change() -> void:
	var spawn := level.markers(K.PLAYER_SPAWN)[0].position
	check("şatoda yol var", _reaches(spawn, level.markers(K.PATROL)[3].position, 0.3))
	await _open("res://levels/small_room.tscn")
	check("oda hazır", level.is_navigation_ready())
	check("eski şatonun yolu kaldı", not _reaches(spawn, Vector3(36.5, 0, 22.5), 1.0))
	check("odada yol var", _reaches(level.markers(K.PLAYER_SPAWN)[0].position, level.markers(K.PATROL)[0].position, 0.3))

func test_loot_is_placed_well() -> void:
	_check_loot()

func test_small_room() -> void:
	await _open("res://levels/small_room.tscn")
	_check_loot()

func _check_loot() -> void:
	var space := level.get_world_3d().direct_space_state
	for m in level.markers(K.LOOT) + level.markers(K.MILK):
		var ray := PhysicsRayQueryParameters3D.create(m.position, m.position + Vector3.DOWN * 0.3)
		check("%s bir yüzeyde durmuyor" % m.tag, not space.intersect_ray(ray).is_empty())
		var inside := PhysicsPointQueryParameters3D.new()
		inside.position = m.position
		check("%s mobilyanın içinde" % m.tag, space.intersect_point(inside).is_empty())
		check("%s en uzun oyuncuya bile yüksek" % m.tag, m.needed_height() <= Tuning.HEIGHT_MAX)
		equal("%s odası" % m.tag, level.room_at(m.position), m.room)
		if m.needs_transfer():
			check("%s yanındaki mobilyadan alınabiliyor" % m.tag, _climb_distance(m) > ARM)

## Boy isteyen eşyaya, üstüne çıkılabilecek en yakın mobilyanın uzaklığı.
func _climb_distance(m: LevelMarker) -> float:
	var at := Vector2(m.position.x, m.position.z)
	var nearest := INF
	for b in level.layout.blocks:
		var top := b.box.end.y
		if b.room == m.room and top >= 0.3 and top <= CLIMBABLE:
			var edge := at.clamp(Vector2(b.box.position.x, b.box.position.z), Vector2(b.box.end.x, b.box.end.z))
			nearest = minf(nearest, edge.distance_to(at))
	return nearest

func _route(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, from, to, true)

## Gezinme ağı kaba olduğu için yol yerden 45 cm kadar yukarıda çıkabilir.
## Yerden yürüyerek hedefe en fazla `tolerance` kadar yaklaşılabiliyor mu?
func _reaches(from: Vector3, to: Vector3, tolerance: float) -> bool:
	for i in 17:
		var side := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0) * tolerance * 0.95
		var path := _route(from, to + side)
		if path.is_empty():
			continue
		var end := path[-1]
		if absf(end.y - to.y) < 0.6 and Vector2(end.x - to.x, end.z - to.z).length() <= tolerance:
			return true
	return false

func test_everything_is_reachable() -> void:
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	var owner_bed := level.markers(K.OWNER_BED)[0].position
	equal("başlangıç noktası sayısı", level.markers(K.PLAYER_SPAWN).size(), Tuning.MAX_PLAYERS)
	for m in level.markers(K.LOOT) + level.markers(K.HIDE) + level.markers(K.MILK) + level.markers(K.CAT_BED):
		var tolerance := 1.75 if m.tag == &"bed" else ARM
		check("%s (%s) yanına gidilemiyor" % [m.tag, m.room], _reaches(start, Vector3(m.position.x, 0, m.position.z), tolerance))
	for m in level.markers(K.PLAYER_SPAWN) + level.markers(K.PATROL) + level.markers(K.CELL):
		check("%s (%s) noktasına gidilemiyor" % [m.name, m.room], _reaches(start, m.position, 0.3))
		check("sahip %s noktasına inemiyor" % m.name, _reaches(owner_bed, m.position, 0.3))

func test_tallest_player_fits_main_routes() -> void:
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	var capsule := CapsuleShape3D.new()
	capsule.radius = TALL_RADIUS
	capsule.height = Tuning.HEIGHT_MAX
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	var space := level.get_world_3d().direct_space_state
	for m in level.markers(K.PATROL):
		var path := _route(start, m.position)
		check("%s yolu boş" % m.name, path.size() >= 2)
		var stuck: Array[Vector3] = []
		for i in range(1, path.size()):
			var steps := maxi(ceili(path[i - 1].distance_to(path[i]) / 0.2), 1)
			for s in steps + 1:
				var p := path[i - 1].lerp(path[i], float(s) / steps)
				query.transform.origin = Vector3(p.x, Tuning.HEIGHT_MAX / 2.0 + 0.15, p.z)
				if not space.intersect_shape(query, 1).is_empty():
					stuck.append(p)
		check("2,70 m oyuncu %s (%s) yolunda sıkışıyor: %s" % [m.name, m.room, stuck], stuck.is_empty())

func test_day_one_needs_height_transfer() -> void:
	var low := 0
	var high := 0
	for m in level.markers(K.LOOT):
		if m.needs_transfer():
			high += m.value
		else:
			low += m.value
	check("ilk gün boy aktarmadan bitiyor", low < DayRules.quota(1))
	check("5. gün bu katla bitirilemiyor", low + high >= DayRules.quota(5))
	print("eşya: %d adet, boy istemeyen %d, isteyen %d, toplam %d" % [level.markers(K.LOOT).size(), low, high, low + high])

func test_every_day_has_a_castle() -> void:
	for day in range(1, 25):
		check("%d. günün şatosu yok" % day, ResourceLoader.exists(CastleList.scene_for_day(day)))

## Eşyalar hedefle birlikte değerlenir; yoksa ileriki günler bitirilemez.
func test_values_follow_quota() -> void:
	var first := _total_value()
	level.free()
	level = (load(CastleList.scene_for_day(4)) as PackedScene).instantiate()
	level.day = 4
	add_child(level)
	await level.wait_navigation()
	near("4. günün toplamı", float(_total_value()) / first, float(DayRules.quota(4)) / DayRules.quota(1), 0.02)

func _total_value() -> int:
	return level.markers(K.LOOT).reduce(func(sum: int, m: LevelMarker) -> int: return sum + m.value, 0)

func test_rooms_have_two_exits_and_hiding_places() -> void:
	for r in level.layout.rooms:
		if r.id == &"dungeon":
			continue
		var exits := level.layout.openings.filter(func(o: LevelLayout.Opening) -> bool: return r.id in [o.a, o.b])
		check("%s tek çıkışlı" % r.title, exits.size() >= 2)
		if r.id != &"courtyard":
			check("%s içinde saklanacak yer yok" % r.title, level.markers(K.HIDE).any(func(m: LevelMarker) -> bool: return m.room == r.id))

## Kedi uyurken yanından yürüyerek hazineye geçmek: tek kişi sıyrılır, beş kişi uyandırır.
func test_cat_guards_treasury() -> void:
	check("tek yürüyen kediyi uyandırıyor", _cat_alert(1) < Tuning.CAT_WAKE_AT)
	check("beş yürüyen kediyi uyandırmıyor", _cat_alert(5) >= Tuning.CAT_WAKE_AT)

func _cat_alert(people: int) -> float:
	const DT := 0.05
	var cat := level.markers(K.CAT_BED)[0].position
	var curve := Curve3D.new()
	for p in _route(Vector3(23.5, 0, 22.5), Vector3(34, 0, 22.5)):
		curve.add_point(p)
	var alert := 0.0
	var peak := 0.0
	var walked := 0.0
	while walked < curve.get_baked_length():
		var heard := NoiseRules.perceived(Tuning.STEP_WALK, curve.sample_baked(walked).distance_to(cat)) * 2.0 * people
		alert = maxf(alert + (heard - Tuning.CAT_CALM_DECAY) * DT, 0.0)
		peak = maxf(peak, alert)
		walked += Tuning.SPEED_WALK * DT
	return peak

func test_every_height_climbs_stairs() -> void:
	var heights: Array[float] = [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX]
	for h in heights:
		_walk(h, false, Vector3(32.3, 0.05, 13.25), [Vector3(38.7, 0, 13.25), Vector3(38.7, 0, 18.1), Vector3(33.0, 0, 18.1)])
	await _all_arrived()
	for i in heights.size():
		check("%.2f m merdiveni çıkamıyor, kaldığı yer %s" % [heights[i], _ends[i]], _ends[i].y > 4.9 and _ends[i].x < 34.0)

func test_crawls_admit_only_shortened_players() -> void:
	# Kediyi korkutacak kadar boy veren arkadaş da sığmalı.
	var friend := Tuning.HEIGHT_BASE - (Tuning.CAT_SCARE_HEIGHT - Tuning.HEIGHT_BASE)
	var heights: Array[float] = [Tuning.HEIGHT_MIN, friend, Tuning.HEIGHT_BASE]
	for h in heights:
		_walk(h, true, Vector3(35, 0.05, 17), [Vector3(35, 0, 21)])
		_walk(h, true, Vector3(2, 0.05, 24.5), [Vector3(2, 0, 28)])
	await _all_arrived()
	for i in heights.size():
		var fits := heights[i] < Tuning.HEIGHT_BASE
		equal("%.2f m hazine geçidinden geçiyor" % heights[i], _ends[i * 2].z > 20.5, fits)
		equal("%.2f m avlu geçidinden geçiyor" % heights[i], _ends[i * 2 + 1].z > 27.5, fits)

## Gezinti oyuncusu da kurala uyar: boy yalnızca yakındaki arkadaştan gelir.
func test_walker_height_comes_from_friend() -> void:
	var me := DevWalker.new()
	var friend := DevWalker.new()
	me.position = Vector3(12, 0.05, 31.5)
	friend.position = me.position + Vector3(1, 0, 0)
	level.add_child(me)
	level.add_child(friend)
	await frames(2)
	friend.give_to(me, 0.35)
	near("alan uzadı", me.height, Tuning.CAT_SCARE_HEIGHT)
	near("veren kısaldı", friend.height, Tuning.HEIGHT_BASE - 0.35)
	friend.give_to(me, 5.0)
	near("toplam boy değişmedi", me.height + friend.height, Tuning.HEIGHT_BASE * 2.0)
	var before := me.height
	me.position.x += Tuning.TRANSFER_RANGE + 2.0
	me.give_to(friend, 0.2)
	near("uzaktan boy geçmez", me.height, before)

var _ends: Array[Vector3] = []
var _walking := 0

## Yürüyüşler aynı anda sürer (yürüyenler birbirine çarpmaz); bittiği yer `_ends` listesine yazılır.
func _walk(height: float, crouching: bool, from: Vector3, targets: Array[Vector3]) -> void:
	var slot := _ends.size()
	_ends.append(from)
	_walking += 1
	var walker := DevWalker.new()
	walker.height = height
	walker.crouching = crouching
	walker.position = from
	level.add_child(walker)
	for target in targets:
		var still := 0
		while still < 20:
			var to := target - walker.position
			to.y = 0.0
			if to.length() < 0.1:
				break
			var before := walker.position
			walker.auto_direction = to.normalized()
			await frames(1)
			still = still + 1 if walker.position.distance_to(before) < 0.005 else 0
	_ends[slot] = walker.position
	walker.free()
	_walking -= 1

func _all_arrived() -> void:
	while _walking > 0:
		await frames(1)
