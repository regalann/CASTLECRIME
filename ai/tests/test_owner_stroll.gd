extends CreatureTest
## Sahibin kendiliğinden kalkıp odaları dolaşması ve uykusunun kaçması.

const S := EventBus.OwnerState
const FAR := Vector3(500, 0, 500)

## On şatonun hepsinde kalkar, birkaç oda gezer, yatağına döner. Kimse uyandırmadığı için arama durumuna geçmez.
func test_strolls_and_goes_back_to_bed() -> void:
	for path in CastleList.PATHS:
		await open_castle(path)
		var bed := lord.global_position
		log.clear()
		lord.stroll()
		equal("%s: kalktı" % path, lord.state, S.RETURNING)
		run(CreatureTuning.OWNER_WAKE_TIME - 0.1)
		near("%s: doğrulurken yürüdü" % path, lord.flat_distance(bed), 0.0, 0.01)
		var rooms := {}
		var farthest := 0.0
		var seconds := 0.0
		while lord.state != S.SLEEPING and seconds < 200.0:
			seconds += run(0.5)
			rooms[level.room_at(lord.global_position)] = true
			farthest = maxf(farthest, lord.flat_distance(bed))
		print("  %s: %.0f sn, %d oda, en uzak %.0f m" % [path.get_file(), seconds, rooms.size(), farthest])
		equal("%s: durumlar" % path, states(&"owner_state_changed"), [S.RETURNING, S.SLEEPING])
		check("%s: %d oda gezdi" % [path, rooms.size()], rooms.size() >= 3)
		check("%s: %.0f saniye sürdü" % [path, seconds], seconds > 15.0 and seconds < 100.0)
		check("%s: yatağına dönmedi" % path, lord.flat_distance(bed) < 0.5)

## Hangi odaları seçerse seçsin yolu kısadır: kat kat inip çıkmaz, gecenin yarısını ayakta geçirmez.
func test_never_strolls_too_far() -> void:
	for path in CastleList.PATHS:
		await open_castle(path)
		var bed := lord.global_position
		var longest := 0.0
		for night in 30:
			var length := 0.0
			var from := bed
			for stop: Vector3 in lord._pick_stops() + [bed]:
				lord.global_position = from
				length += lord.path_length(stop)
				from = stop
			lord.global_position = bed
			longest = maxf(longest, length)
		print("  %s: en uzun gezinti %.0f m" % [path.get_file(), longest])
		check("%s: %.0f m gezdi" % [path, longest], longest < 180.0)

## Doğrulana kadar kimseyi görmez, duymaz: yanındaki bile kaçacak zaman bulur.
func test_sees_nobody_while_getting_up() -> void:
	add_thief(lord.global_position - lord.global_basis.z * 1.5)
	lord.stroll()
	noise(thieves[0].body.global_position, Tuning.STEP_RUN, EventBus.NoiseKind.STEP, 1)
	run(CreatureTuning.OWNER_WAKE_TIME - 0.1)
	equal("kalkarken", lord.state, S.RETURNING)
	run(3.0)
	check("ayağa kalkınca önündekini görmedi", lord.state in [S.CHASING, S.SEARCHING])

## Kalkmış, koridorda yürüyor.
func _in_the_corridor() -> void:
	lord.stroll()
	run(CreatureTuning.OWNER_WAKE_TIME + 0.5)
	lord.global_position = Vector3(6.5, 0, 10.5)
	lord._stops.assign([Vector3(36, 0, 10.5)])
	lord.forget_path()
	run(1.0)
	equal("geziniyor", lord.state, S.RETURNING)

## Gezerken gördüğünün peşine düşer; elinden kaçırırsa uyandırılmış gibi doksan saniye arar.
func test_sees_a_thief_on_his_way() -> void:
	_in_the_corridor()
	add_thief(lord.global_position + Vector3(4, 0, 0))
	run(2.0, func() -> bool: return lord.state == S.CHASING)
	equal("gördü", lord.state, S.CHASING)
	thieves[0].at(FAR)
	run(5.0, func() -> bool: return lord.state == S.SEARCHING)
	near("kalan arama", run(200.0, func() -> bool: return lord.state == S.RETURNING), Tuning.OWNER_SEARCH_TIME, 6.0)

## Belirgin sesin peşine düşer; evin kendi gürültüsüne ve hafif sese yalnızca bakar.
func test_hears_on_his_way() -> void:
	_in_the_corridor()
	var near_him := lord.global_position + Vector3(4, 0, 0)
	noise(near_him, Tuning.STEP_WALK, EventBus.NoiseKind.STEP, 1)
	equal("yürüyenin adımı", lord.state, S.RETURNING)
	noise(near_him, CastleTuning.CUCKOO_NOISE, EventBus.NoiseKind.OBSTACLE)
	equal("guguk", lord.state, S.RETURNING)
	noise(near_him, Tuning.STEP_RUN, EventBus.NoiseKind.STEP, 1)
	equal("dibinde koşan", lord.state, S.SEARCHING)
	run(10.0, func() -> bool: return lord.flat_distance(near_him) < 1.0)
	check("sesin yerine gitmedi", lord.flat_distance(near_him) < 1.0)

func test_meter_fills_on_his_way() -> void:
	_in_the_corridor()
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)
	equal("sayaç doldu", lord.state, S.SEARCHING)
	near("arama", run(200.0, func() -> bool: return lord.state == S.RETURNING), Tuning.OWNER_SEARCH_TIME, 6.0)
	run(60.0, func() -> bool: return lord.state == S.SLEEPING)
	equal("sonra uyur", lord.state, S.SLEEPING)

func test_struck_on_his_way() -> void:
	var from := Vector3(20, 0, 19)
	lord.stroll()
	EventBus.owner_struck.emit(1, from)
	equal("kalkarken eşya yiyen", lord.state, S.SEARCHING)
	run(CreatureTuning.OWNER_WAKE_TIME + 30.0, func() -> bool: return lord.flat_distance(from) < 1.0)
	check("atanın yerine gitmedi", lord.flat_distance(from) < 1.0)

## Zaten ayaktaysa gezintiye kalkmaz.
func test_no_stroll_while_awake() -> void:
	lord.wake()
	run(CreatureTuning.OWNER_WAKE_TIME + 1.0)
	lord.stroll()
	equal("ararken", lord.state, S.SEARCHING)
	EventBus.owner_struck.emit(1, Vector3(20, 0, 19))
	lord._set_state(S.SLEEPING)
	EventBus.owner_struck.emit(1, Vector3(20, 0, 19))
	lord.stroll()
	equal("kafasına eşya gelmişken", lord.state, S.SLEEPING)

## Gecenin sayısındaki anda kalkar; o an ayaktaysa o gezinti atlanır.
func test_gets_up_on_time() -> void:
	level.night_seed = 5
	level.day = 7
	creatures.setup(level)
	lord = creatures.castle_owner
	creatures.active = true
	var times := NightRules.strolls(5, 7)
	var whole := DayRules.heist_time(7)
	EventBus.heist_time_changed.emit(ceili(whole - times[0] + 1.0))
	equal("vaktinden önce", lord.state, S.SLEEPING)
	EventBus.heist_time_changed.emit(floori(whole - times[0]))
	equal("vaktinde", lord.state, S.RETURNING)
	run(200.0, func() -> bool: return lord.state == S.SLEEPING)
	EventBus.heist_time_changed.emit(floori(whole - times[0]) - 1)
	equal("aynı gezinti yinelenmez", lord.state, S.SLEEPING)
	lord.wake()
	EventBus.heist_time_changed.emit(floori(whole - times[1]))
	run(300.0, func() -> bool: return lord.state == S.SLEEPING)
	EventBus.heist_time_changed.emit(1)
	equal("ayaktayken gelen gezinti atlanır", lord.state, S.SLEEPING)

## Uykusu kaçan sahip bir daha yatmaz; haber uyanmadan da sonra da gelebilir.
func test_sleepless_owner_never_lies_down() -> void:
	for early: bool in [true, false]:
		creatures.setup(level)
		lord = creatures.castle_owner
		if early:
			EventBus.owner_sleepless.emit()
		lord.wake()
		if not early:
			EventBus.owner_sleepless.emit()
		run(4.0 * Tuning.OWNER_SEARCH_TIME, func() -> bool: return lord.state != S.SEARCHING)
		equal("haber %s gelince" % ("önce" if early else "sonra"), lord.state, S.SEARCHING)
