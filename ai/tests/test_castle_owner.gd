extends CreatureTest

const S := EventBus.OwnerState
const FAR := Vector3(12, 0, 42)

func wake_at(at: Vector3) -> void:
	noise(at, 9.0)
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)

func hide_marker(tag: StringName, room: StringName) -> LevelMarker:
	for marker in level.markers(K.HIDE):
		if marker.tag == tag and marker.room == room:
			return marker
	return null

func test_wakes_only_when_meter_is_full() -> void:
	noise(Vector3(35, 0, 14), 60.0)
	EventBus.noise_meter_changed.emit(99.0)
	run(1.0)
	equal("99'da", lord.state, S.SLEEPING)
	EventBus.noise_meter_changed.emit(100.0)
	equal("100'de", lord.state, S.SEARCHING)

## En yakındaki bile kaçacak kadar, uzaktaki saklanacak kadar zaman bulur.
func test_gives_time_to_hide() -> void:
	add_thief(level.markers(K.OWNER_BED)[0].global_position + lord.global_basis.z * -2.0)
	noise(thieves[0].body.global_position, 9.0)
	for case: Array in [["yatağın önündeki", thieves[0].body.global_position, 4.0], ["salondaki", Vector3(20, 0, 19), 7.0]]:
		creatures.setup(level)
		lord = creatures.castle_owner
		thieves[0].at(case[1])
		wake_at(case[1])
		var seconds := run(30.0, func() -> bool: return lord.state == S.CHASING)
		print("  %s: %.1f sn" % [case[0], seconds])
		check("%s %.1f sn'de fark edildi" % [case[0], seconds], seconds > case[2])

func test_goes_to_the_noise_first() -> void:
	wake_at(Vector3(20.5, 0, 7))
	run(40.0, func() -> bool: return level.room_at(lord.global_position) == &"kitchen")
	equal("ilk vardığı yer", level.room_at(lord.global_position), &"kitchen")

## Kimseyi bulamazsa 90 sn arar, döner, uyur.
func test_search_ends_and_he_sleeps() -> void:
	wake_at(Vector3(20, 0, 19))
	var rooms := {}
	var searching := run(200.0, func() -> bool:
		rooms[level.room_at(lord.global_position)] = true
		return lord.state == S.RETURNING)
	near("arama süresi", searching, Tuning.OWNER_SEARCH_TIME, 5.0)
	print("  90 sn'de gezdiği odalar: %s" % [rooms.keys()])
	check("yalnızca %d oda gezdi" % rooms.size(), rooms.size() >= 6)
	run(60.0, func() -> bool: return lord.state == S.SLEEPING)
	equal("durumlar", states(&"owner_state_changed"), [S.SEARCHING, S.RETURNING, S.SLEEPING])
	check("yatağında değil", lord.global_position.distance_to(level.markers(K.OWNER_BED)[0].position) < 0.5)

func test_catches_who_stands_still() -> void:
	add_thief(Vector3(20, 0, 19))
	wake_at(Vector3(20, 0, 19))
	run(60.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
	equal("yakaladı", log.back(), [&"player_caught", 1])
	run(3.0)
	equal("aramaya döndü", lord.state, S.SEARCHING)
	run(200.0, func() -> bool: return lord.state == S.SLEEPING)
	equal("zindandakini yeniden yakaladı", seen_in_log(&"player_caught"), 1)

func test_struck_in_his_sleep() -> void:
	var from := Vector3(20, 0, 19)
	EventBus.owner_struck.emit(1, from)
	run(CreatureTuning.OWNER_ROUSE_TIME - 0.1)
	equal("önce homurdanır", lord.state, S.SLEEPING)
	run(0.2)
	equal("sonra uyanır", lord.state, S.SEARCHING)
	EventBus.owner_struck.emit(1, from)
	run(CreatureTuning.OWNER_WAKE_TIME + 30.0, func() -> bool: return lord.flat_distance(from) < 1.0)
	check("fırlatanın yerine gitmedi, %.1f m uzakta" % lord.flat_distance(from), lord.flat_distance(from) < 1.0)

## Uyanıkken kafasına eşya yiyen yerde oturur: dolabı bırakır, dibindekini görmez, gürültüyü duymaz.
## Kalkınca eşyayı en son atanın yerine gider.
func test_struck_while_awake() -> void:
	var from := Vector3(20, 0, 19)
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	add_thief(FAR)
	hide_in(thieves[0], wardrobe)
	lord.wake()
	lord._go_to_spot(wardrobe.id, true)
	run(1.0)
	EventBus.owner_struck.emit(2, FAR)
	var at := lord.global_position
	var taunter := add_thief(at - lord.global_basis.z)
	run(4.0)
	near("otururken gövdesinin tepesi", lord._solid.global_position.y + CreatureTuning.OWNER_TALL * 0.5 - at.y, CreatureTuning.OWNER_SITS_TALL, 0.01)
	EventBus.owner_struck.emit(2, from)
	noise(at + Vector3(3, 0, 0), 9.0)
	run(CreatureTuning.OWNER_DAZE_TIME - 4.1)
	near("sersemken yürüdü", lord.flat_distance(at), 0.0, 0.01)
	equal("sersemken yakaladı", seen_in_log(&"player_caught"), 0)
	equal("bir kez sersemledi", states(&"owner_dazed"), [CreatureTuning.OWNER_DAZE_TIME])
	taunter.at(Vector3(500, 0, 500))
	run(30.0, func() -> bool: return lord.flat_distance(from) < 1.0)
	check("son atanın yerine gitmedi", lord.flat_distance(from) < 1.0)
	near("kalkınca gövdesinin tepesi", lord._solid.global_position.y + CreatureTuning.OWNER_TALL * 0.5 - lord.global_position.y, CreatureTuning.OWNER_TALL, 0.05)
	equal("dolaptaki bulundu", seen_in_log(&"player_caught"), 0)

## Kovaladığını unutur: arkadaşı eşya atan, kaçacak on saniye kazanır.
func test_struck_while_chasing() -> void:
	var thief := add_thief(Vector3(9.5, 0, 10.5))
	lord.global_position = Vector3(5.5, 0, 10.5)
	lord.wake()
	lord._start_chase(1)
	run(1.0)
	EventBus.owner_struck.emit(2, FAR)
	equal("kovalamayı bıraktı", lord.state, S.SEARCHING)
	var at := lord.global_position
	walk(thief, Vector3(36, 0, 10.5), MovementRules.Gait.RUN)
	run(CreatureTuning.OWNER_DAZE_TIME - 0.1)
	near("sersemken koştu", lord.flat_distance(at), 0.0, 0.01)
	run(40.0, func() -> bool: return lord.flat_distance(FAR) < 1.0)
	check("eşyayı atanın yerine gitmedi", lord.flat_distance(FAR) < 1.0)
	equal("kaçan yakalandı", seen_in_log(&"player_caught"), 0)

## Kalkınca bir süre yeniden sersemlemez: durmadan eşya yese de yere çivilenmez, kovaladığından da ayrılmaz.
func test_cannot_be_pinned_to_the_floor() -> void:
	var thief := add_thief(Vector3(500, 0, 500))
	lord.wake()
	lord._begin(CastleOwner.Step.GO)
	var one_round := CreatureTuning.OWNER_DAZE_TIME + CreatureTuning.OWNER_DAZE_REST
	var passed := 0.0
	while passed < 3.0 * one_round - 1.0:
		EventBus.owner_struck.emit(1, Vector3(36, 0, 10.5))
		passed += run(0.5)
	equal("%.0f saniyede sersemlediği" % passed, seen_in_log(&"owner_dazed"), 3)
	thief.at(lord.global_position - lord.global_basis.z * 4.0)
	lord._start_chase(1)
	EventBus.owner_struck.emit(2, FAR)
	equal("kalktıktan hemen sonra gelen eşya", lord.state, S.CHASING)

## Her sersemleyişten sonra daha hızlı kalkar, bir sınıra kadar. Uyuyunca yatışır.
func test_gets_up_faster_every_time() -> void:
	add_thief(Vector3(500, 0, 500))
	lord.wake()
	lord._begin(CastleOwner.Step.GO)
	var speeds: Array[float] = []
	for time in CreatureTuning.OWNER_TEMPER_MAX + 2:
		lord.global_position = Vector3(5.5, 0, 10.5)
		lord._goal = Vector3(36, 0, 10.5)
		lord._hurry = true
		lord._begin(CastleOwner.Step.GO)
		run(1.0)
		var at := lord.global_position
		run(1.0)
		speeds.append(lord.flat_distance(at))
		lord._daze_rest = 0.0
		EventBus.owner_struck.emit(1, Vector3(36, 0, 10.5))
		run(CreatureTuning.OWNER_DAZE_TIME)
	print("  sersemledikçe hızı: %s" % [speeds.map(func(v: float) -> String: return "%.2f" % v)])
	near("ilk hızı", speeds[0], CreatureTuning.OWNER_HURRY_SPEED, 0.05)
	for i in range(1, speeds.size()):
		near("%d. kalkıştaki artış" % i, speeds[i] - speeds[i - 1],
				CreatureTuning.OWNER_HURRY_SPEED * CreatureTuning.OWNER_TEMPER if i <= CreatureTuning.OWNER_TEMPER_MAX else 0.0, 0.05)
	lord._set_state(S.SLEEPING)
	lord.wake()
	equal("uyuyup uyanınca", lord._temper(), 1.0)

## Koridorda önünden koşan hırsıza saniyede kaç metre yaklaşır?
func _closes_in(height: float, mass := 0.0) -> float:
	var thief := thieves[0] if thieves else add_thief(FAR)
	thief.set_height(height)
	thief.body.carried_mass = mass
	thief.at(Vector3(11.5, 0, 10.5))
	lord.global_position = Vector3(6.5, 0, 10.5)
	lord._warmth = 1.0
	lord._start_chase(1)
	walk(thief, Vector3(36, 0, 10.5), MovementRules.Gait.RUN)
	run(1.0)
	var gap := lord.flat_distance(thief.body.global_position)
	run(2.0)
	equal("%.2f m kovalanıyor" % height, lord.state, S.CHASING)
	return (gap - lord.flat_distance(thief.body.global_position)) / 2.0

## Koşan hırsızdan yalnızca biraz hızlıdır; uzunun ve yüklünün peşinden de fırlamaz. Cüce ondan hızlı koşar.
func test_chases_a_little_faster_than_the_thief() -> void:
	lord.wake()
	for case: Array in [[1.85, 0.0], [1.85, 15.0], [1.85, 22.0], [2.7, 0.0], [4.4, 0.0]]:
		near("%.2f m, %.0f kg taşıyana" % case, _closes_in(case[0], case[1]), CreatureTuning.OWNER_CHASE_EDGE, 0.1)
	check("en uzun dev daha çabuk yakalanır", _closes_in(7.25) > CreatureTuning.OWNER_CHASE_EDGE + 0.3)
	check("cüce arayı açar", _closes_in(0.5) < -0.3)
	var calm := lord._chase_speed(thieves[0].body)
	lord._dazes = 1
	near("bir kez sersemletilince", lord._chase_speed(thieves[0].body), calm * (1.0 + CreatureTuning.OWNER_TEMPER), 0.01)

## Hemen üstüne atılmaz: gördüğünü önce gösterir, sonra ağır ağır hızlanır. Üç metre önündeki bile kaçabilir.
func test_first_sight_gives_a_head_start() -> void:
	var thief := add_thief(Vector3(9.5, 0, 10.5))
	lord.global_position = Vector3(6.5, 0, 10.5)
	lord.wake()
	lord._start_chase(1)
	var at := lord.global_position
	run(CreatureTuning.OWNER_SURPRISE_TIME - 0.1)
	near("şaşkınken koştu", lord.flat_distance(at), 0.0, 0.01)
	walk(thief, Vector3(36, 0, 10.5), MovementRules.Gait.RUN)
	run(2.0)
	var lead := lord.flat_distance(thief.body.global_position)
	check("kaçan arayı açtı: %.1f m" % lead, lead > 5.5)
	run(3.0)
	equal("kaçan yakalandı", seen_in_log(&"player_caught"), 0)
	lord._lose()
	run(0.5)
	lord._start_chase(1)
	equal("az önce kovaladığına yeniden şaşırdı", lord._surprise, 0.0)

## Sahip yaklaşınca nefesini tutan, bütün arama boyunca bulunmaz.
func test_silent_hider_is_safe() -> void:
	add_thief(FAR)
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	hide_in(thieves[0], wardrobe)
	wake_at(Vector3(20.5, 0, 7))
	run(200.0, func() -> bool: return lord.state == S.SLEEPING)
	equal("sahip uyudu", lord.state, S.SLEEPING)
	equal("susan bulundu", seen_in_log(&"player_caught"), 0)

## Nefesini tutmayan, sahip dibine gelince bulunur; uzaktayken bulunmaz.
func test_breathing_hider_is_found() -> void:
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	add_thief(FAR).careful = false
	hide_in(thieves[0], wardrobe)
	lord.wake()
	run(CreatureTuning.OWNER_WAKE_TIME + 0.1)
	for case: Array in [[4.0, 0], [2.0, 1]]:
		lord.global_position = wardrobe.global_position + wardrobe.global_basis.z * case[0]
		lord.face(wardrobe.global_position, 10.0)
		lord._begin(CastleOwner.Step.LOOK, 6.0)
		run(CreatureTuning.OWNER_BREATH_TIME[0] + CreatureTuning.OWNER_PEEK_TIME + 1.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
		equal("%.0f m'deyken" % case[0], seen_in_log(&"player_caught"), case[1])

## Kapağını aralayan, nefesini tutsa bile önündeki sahibe görünür; arkası dönükken görünmez.
func test_ajar_door_gives_the_hider_away() -> void:
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	add_thief(FAR).pose = HideSpot.AJAR
	hide_in(thieves[0], wardrobe)
	lord.wake()
	run(CreatureTuning.OWNER_WAKE_TIME + 0.1)
	var out := wardrobe.global_basis.z
	lord.global_position = wardrobe.global_position + out * 4.0
	for case: Array in [["arkası dönükken", out, false], ["yüzü dönükken", -out, true]]:
		lord.face(lord.global_position + case[1], 10.0)
		lord._begin(CastleOwner.Step.LOOK, 6.0)
		lord._suspect_at = Vector3.INF
		for i in 90:
			lord.face(lord.global_position + case[1], 10.0)
			lord._watch_hidden(DT)
		equal(case[0], lord._spot_known, case[2])

## Kapağı yüzüne yiyen sahip sendeler; kaçan o sırada uzaklaşır. Her seferinde kapağı daha çabuk açar.
func test_slam_gives_time_to_run() -> void:
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	var out := wardrobe.global_basis.z
	var checks: Array[Array] = []
	var note := func(id: int, state: int) -> void: checks.append([id, state])
	EventBus.hide_spot_checked.connect(note)
	add_thief(FAR)
	lord.wake()
	run(CreatureTuning.OWNER_WAKE_TIME + 0.1)
	var waits: Array[float] = []
	for time in 2:
		hide_in(thieves[0], wardrobe)
		lord.global_position = wardrobe.global_position + out * 2.0
		lord._go_to_spot(wardrobe.id, true)
		checks.clear()
		run(5.0, func() -> bool: return not checks.is_empty())
		equal("önce kapağı tuttu", checks, [[wardrobe.id, HideSpot.HANDLE]] as Array[Array])
		waits.append(run(3.0, func() -> bool: return checks.size() > 1))
		equal("sonra açtı", checks.back(), [wardrobe.id, HideSpot.OPENED])
		var before := lord.global_position
		come_out(thieves[0], wardrobe.global_position + out)
		EventBus.hide_slammed.emit(wardrobe.id, 1)
		equal("kapağı bıraktı", checks.back(), [wardrobe.id, 0])
		walk(thieves[0], Vector3(20, 0, 19), MovementRules.Gait.RUN)
		run(CreatureTuning.OWNER_SLAM_DAZE - 0.1)
		near("geri sendeledi", lord.flat_distance(before), CreatureTuning.OWNER_SLAM_PUSH, 0.25)
		equal("sersemken yakalayamaz", seen_in_log(&"player_caught"), 0)
		run(0.3)
		equal("ayılınca peşine düşer", lord.state, S.CHASING)
		var lead := lord.flat_distance(thieves[0].body.global_position)
		check("kaçan %.1f m önde" % lead, lead > 7.0)
	check("ikincisinde kapağı daha çabuk açtı: %.1f, %.1f sn" % [waits[0], waits[1]], waits[1] < waits[0] - 0.1)
	equal("her makineye sersemlediği duyuruldu", states(&"owner_dazed"), [CreatureTuning.OWNER_SLAM_DAZE, CreatureTuning.OWNER_SLAM_DAZE])
	near("kapak da kızdırır", lord._temper(), 1.0 + 2.0 * CreatureTuning.OWNER_TEMPER, 0.001)
	EventBus.hide_spot_checked.disconnect(note)

func test_talking_hider_is_found() -> void:
	add_thief(FAR)
	hide_in(thieves[0], hide_marker(&"wardrobe", &"kitchen"))
	wake_at(Vector3(20.5, 0, 7))
	run(40.0, func() -> bool: return level.room_at(lord.global_position) == &"kitchen")
	noise(thieves[0].body.global_position, Tuning.VOICE_WHISPER, EventBus.NoiseKind.VOICE, 1)
	run(3.0)
	equal("fısıldayan bulundu", seen_in_log(&"player_caught"), 0)
	lord.global_position = Vector3(18.5, 0, 3.0)
	noise(thieves[0].body.global_position, Tuning.VOICE_NORMAL, EventBus.NoiseKind.VOICE, 1)
	run(10.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
	equal("konuşan", seen_in_log(&"player_caught"), 1)

func test_seen_entering_hiding_spot() -> void:
	var wardrobe := hide_marker(&"wardrobe", &"kitchen")
	add_thief(wardrobe.global_position + wardrobe.global_basis.z)
	lord.global_position = Vector3(24, 0, 2.5)
	lord.wake()
	lord._start_chase(1)
	run(0.3)
	hide_in(thieves[0], wardrobe)
	run(10.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
	equal("gözünün önünde saklanan", seen_in_log(&"player_caught"), 1)

## İki köşe dönüp uzaktaki dolaba giren kurtulur.
func test_escape_by_breaking_sight() -> void:
	var wardrobe := hide_marker(&"wardrobe", &"armory")
	add_thief(Vector3(11, 0, 22.5))
	lord.global_position = Vector3(18.5, 0, 22.5)
	lord.wake()
	lord._start_chase(1)
	run(0.3)
	thieves[0].gait = MovementRules.Gait.RUN
	thieves[0].path = [Vector3(8, 0, 22.5), Vector3(2, 0, 20), Vector3(2, 0, 18), wardrobe.global_position + wardrobe.global_basis.z]
	run(6.0, func() -> bool: return thieves[0].arrived())
	var unseen: float = lord._seen_ago[1]
	hide_in(thieves[0], wardrobe)
	run(200.0, func() -> bool: return lord.state == S.SLEEPING or seen_in_log(&"player_caught") > 0)
	check("kovalarken gözden kaybetmedi (%.1f sn)" % unseen, unseen > CreatureTuning.OWNER_SAW_HIDING)
	equal("köşeyi dönen yakalandı", seen_in_log(&"player_caught"), 0)

func test_feet_under_curtain() -> void:
	var curtain := hide_marker(&"curtain", &"dining")
	add_thief(FAR, 2.6)
	hide_in(thieves[0], curtain)
	lord.wake()
	run(3.0)
	lord.global_position = curtain.global_position + curtain.global_basis.z * 3.0
	lord.face(curtain.global_position, 10.0)
	lord._begin(CastleOwner.Step.LOOK, CreatureTuning.OWNER_LOOK_TIME)
	run(8.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
	equal("perdenin altındaki ayaklar", seen_in_log(&"player_caught"), 1)

func test_walls_and_back_block_sight() -> void:
	var door: LevelMarker = level.markers(K.DOOR).filter(func(m: LevelMarker) -> bool:
		return &"kitchen" in m.room.split("|") and &"corridor" in m.room.split("|"))[0]
	var at := Vector3(door.global_position.x, 0, door.global_position.z)
	var through := Vector3(0, 0, 1)  # koridor mutfağın güneyindedir
	var body := add_thief(at - through * 2.0).body
	lord.global_position = at + through * 1.5
	lord.face(body.global_position, 10.0)
	check("açık kapıdan görmüyor", lord.can_see(body))
	body.global_position += Vector3(3, 0, 0)
	lord.face(body.global_position, 10.0)
	check("duvarın arkasını görüyor", not lord.can_see(body))
	body.global_position -= Vector3(3, 0, 0)
	lord.face(lord.global_position + through, 10.0)
	check("arkasını görüyor", not lord.can_see(body))

func test_short_and_crouched_are_harder_to_see() -> void:
	var tall := CastleOwner.sight_range(2.7)
	var normal := CastleOwner.sight_range(1.85)
	var low := CastleOwner.sight_range(1.85 * BodyTuning.CROUCH_RATIO)
	check("uzun %.1f, normal %.1f, çömelen %.1f" % [tall, normal, low], tall > normal and normal > low)

func test_all_jailed_ends_quietly() -> void:
	add_thief(Vector3(20, 0, 19))
	var stop := func(_id: int) -> void: EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 1)
	EventBus.player_caught.connect(stop)
	wake_at(Vector3(20, 0, 19))
	run(60.0, func() -> bool: return seen_in_log(&"player_caught") > 0)
	EventBus.player_caught.disconnect(stop)
	check("gün bitti ama canlılar sürüyor", not creatures.active)
	run(5.0)
	equal("yakalama", seen_in_log(&"player_caught"), 1)

## Sayaç kilitli kalmasın: hangi şatoda, nerede olursa olsun yatağına döner.
func test_always_returns_in_every_castle() -> void:
	var done := {}
	for day in range(1, 11):
		var path := CastleList.scene_for_day(day)
		if done.has(path):
			continue
		done[path] = true
		if day > 1:
			await open_castle(path)
		for marker in level.markers(K.PATROL) + level.markers(K.PLAYER_SPAWN).slice(0, 1):
			lord.wake()
			lord.global_position = marker.global_position
			lord._start_return()
			var seconds := run(90.0, func() -> bool: return lord.state == S.SLEEPING)
			check("%s, %s: %.0f sn'de dönemedi" % [path.get_file(), marker.room, seconds],
					lord.state == S.SLEEPING and seconds < CreatureTuning.OWNER_LOST_LIMIT)
