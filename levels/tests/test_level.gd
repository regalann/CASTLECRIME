extends CastleCase
## Kurucunun ve deneme odasının kendisi: gezinme haritası, gün, merdiven, alçak geçit.

const CASTLE := "res://levels/castles/castle_01.tscn"
const ROOM := "res://levels/small_room.tscn"

## Şato değişince yollar eski şatodan değil, yenisinden gelir.
func test_navigation_follows_level_change() -> void:
	await open(CASTLE)
	var spawn := level.markers(K.PLAYER_SPAWN)[0].position
	var far := level.markers(K.PATROL)[3].position
	check("şatoda yol var", reaches(spawn, far, 0.3))
	await open(ROOM)
	check("oda hazır", level.is_navigation_ready())
	check("eski şatonun yolu kaldı", not reaches(spawn, far, 1.0))
	check("odada yol var", reaches(level.markers(K.PLAYER_SPAWN)[0].position, level.markers(K.PATROL)[0].position, 0.3))

func test_small_room() -> void:
	await open(ROOM)
	check_loot(2)
	check_furniture()

## Oyuncu sayısı değişince raf, üstündeki noktayla birlikte taşınır ve eşyalara haber verilir.
func test_shelves_follow_crew_size() -> void:
	await open(CASTLE, 1, 5)
	var news := [0]
	var count := func() -> void: news[0] += 1
	EventBus.castle_heights_changed.connect(count)
	var crown: LevelMarker = level.markers(K.LOOT).filter(func(m: LevelMarker) -> bool: return m.tag == &"crown")[0]
	var tall := crown.needed_height()
	var gap := crown.position.y - crown.model.position.y
	EventBus.crew_size_changed.emit(2)
	check("iki kişide raf inmedi: %.2f, %.2f" % [tall, crown.needed_height()], crown.needed_height() < tall - 0.5)
	near("eşya rafından ayrıldı", crown.position.y - crown.model.position.y, gap, 0.001)
	EventBus.crew_size_changed.emit(2)
	equal("yalnızca değişince haber verilir", news[0], 1)
	EventBus.castle_heights_changed.disconnect(count)

func test_every_day_has_a_castle() -> void:
	for day in range(1, 25):
		check("%d. günün şatosu yok" % day, ResourceLoader.exists(CastleList.scene_for_day(day)))

## Aynı şato başka bir günde açılınca eşyaları o günün hedefine göre değerlenir.
func test_values_follow_day() -> void:
	for day: int in [1, 4, 10]:
		await open(CASTLE, day)
		check_total(day)

func test_stairs_and_crawls_by_height() -> void:
	await open(ROOM)
	# Kediyi korkutacak kadar boy veren arkadaş da geçide sığmalı.
	var friend := Tuning.HEIGHT_BASE - (Tuning.CAT_SCARE_HEIGHT - Tuning.HEIGHT_BASE)
	var heights: Array[float] = [Tuning.HEIGHT_MIN, friend, Tuning.HEIGHT_BASE, DOOR_HEIGHT]
	var crawl: LevelLayout.Opening = level.layout.openings[0]
	var step := level.layout.stairs[0]
	for h in heights:
		_walk(h, true, crawl.pos + Vector3(-2.0, 0.05, 0), [crawl.pos + Vector3(2.0, 0, 0)])
		_walk(h, h > LevelLayout.CEILING, step.bottom + Vector3.UP * 0.05, [step.top])
	await _all_arrived()
	for i in heights.size():
		equal("%.2f m alçak geçitten geçiyor" % heights[i], _ends[i * 2].x > crawl.pos.x + 1.0, heights[i] < Tuning.HEIGHT_BASE)
		check("%.2f m merdiveni çıkamıyor, kaldığı yer %s" % [heights[i], _ends[i * 2 + 1]], _ends[i * 2 + 1].y > LevelLayout.STOREY - 0.1)

## Kedi uyurken yanından yürüyerek hazineye geçmek: tek kişi sıyrılır, beş kişi uyandırır.
func test_cat_guards_treasury() -> void:
	await open(CASTLE)
	check("tek yürüyen kediyi uyandırıyor", _cat_alert(1) < Tuning.CAT_WAKE_AT)
	check("beş yürüyen kediyi uyandırmıyor", _cat_alert(5) >= Tuning.CAT_WAKE_AT)

func _cat_alert(people: int) -> float:
	const DT := 0.05
	var cat := level.markers(K.HAZARD)[0].position
	var curve := Curve3D.new()
	for p in route(level.layout.spot(&"gallery", 1.0, 2.0), level.layout.spot(&"treasury", 2.0, 2.0)):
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

## Gezinti oyuncusu da kurala uyar: boy yalnızca yakındaki arkadaştan gelir.
func test_walker_height_comes_from_friend() -> void:
	await open(ROOM)
	var me := DevWalker.new()
	var friend := DevWalker.new()
	me.position = level.markers(K.PLAYER_SPAWN)[0].position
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
