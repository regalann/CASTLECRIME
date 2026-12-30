extends CreatureTest
## Gecenin canlı sürprizleri: misafir ve yavru kediler. Karanlıkta sahibin ve tablonun görüşü.

var noises: Array = []

func before_each() -> void:
	EventBus.noise_made.connect(_hear)
	await super()

func after_each() -> void:
	super()
	EventBus.noise_made.disconnect(_hear)
	EventBus.power_changed.emit(true)

func _hear(_at: Vector3, loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
	if kind == EventBus.NoiseKind.OBSTACLE:
		noises.append(loudness)

## Şatonun canlılarını, sürprizi bu olan bir gecenin sayısıyla yeniden doğurur.
func _open_night(what: StringName) -> void:
	level.night_seed = 1
	while NightRules.surprise(level.night_seed, level.day) != what:
		level.night_seed += 1
	creatures.setup(level)
	cat = creatures.cats[0]
	lord = creatures.castle_owner

func _guest() -> Guest:
	_open_night(NightRules.GUEST)
	return creatures._all.back() as Guest

func _litter() -> KittenLitter:
	_open_night(NightRules.KITTENS)
	return creatures.flocks.back()

func _ahead(of: Node3D, gap: float) -> Vector3:
	return of.global_position - of.global_basis.z * gap

## Salonun ortasında, önü boş.
func _in_hall(guest: Guest) -> void:
	for marker in level.markers(K.PATROL):
		if marker.room == &"hall":
			guest.global_position = marker.global_position
	for i in 16:
		guest.rotation.y = TAU * i / 16.0
		if guest.clear_line(guest.global_position + Vector3.UP, _ahead(guest, 4.5) + Vector3.UP) and guest.can_stand(_ahead(guest, 4.0)):
			return
	check("misafirin önünde boş yer var", false)

# --- Seçim ---

func test_the_night_decides() -> void:
	equal("sayı yoksa sürpriz yok", NightRules.surprise(0, 1), NightRules.NONE)
	equal("sayı yoksa gezinti de yok", NightRules.strolls(0, 1), [] as Array[float])
	for day in range(1, Castles.count() + 1):
		var seen: Array[float] = []
		for i in range(1, 60):
			var strolls := NightRules.strolls(i, day)
			equal("aynı sayı aynı gezinti", NightRules.strolls(i, day), strolls)
			equal("%d. şatoda gezinti" % day, strolls.size(), CastleTuning.STROLLS[DayRules.chapter(day)])
			check("%d. şatoda gezinti soyguna sığmıyor: %s" % [day, strolls], strolls[0] >= CastleTuning.STROLL_FIRST[0] and strolls.back() < DayRules.heist_time(day) - 30.0)
			seen.append(strolls[0])
		check("%d. şatoda hep aynı anda kalkıyor" % day, seen.max() - seen.min() > 40.0)
	var seen: Dictionary[StringName, int] = {}
	for i in range(1, 2001):
		var first := NightRules.surprise(i, 1)
		seen[first] = seen.get(first, 0) + 1
		equal("aynı sayı aynı gece", NightRules.surprise(i, 1), first)
		if NightRules.surprise(i, 2) == NightRules.KITTENS:
			check("kedisiz şatoda yavru olmaz", false)
	for what: StringName in [NightRules.NONE, NightRules.BLACKOUT, NightRules.GUEST, NightRules.KITTENS]:
		check("%s çıkıyor: %d" % [what, seen.get(what, 0)], seen.get(what, 0) > 250)
	for i in range(1, 300):
		for day: int in [1, 10]:
			for cut in NightRules.blackouts(i, day):
				check("kesinti soygunun içinde biter", cut.x >= 45.0 and cut.y < DayRules.heist_time(day) - 60.0)

func test_night_without_a_surprise_has_no_visitors() -> void:
	check("misafir ve yavru yok", not creatures._all.any(func(c: Creature) -> bool: return c is Guest or c is Kitten))

# --- Misafir ---

func test_guest_screams_and_runs() -> void:
	var guest := _guest()
	run(2.0)
	_in_hall(guest)
	var thief := add_thief(_ahead(guest, 4.0))
	run(2.0, func() -> bool: return guest.state == Guest.State.SCREAMING)
	equal("görünce", guest.state, Guest.State.SCREAMING)
	equal("bir kez çığlık atar", noises, [CastleTuning.GUEST_SCREAM])
	run(CreatureTuning.GUEST_SCREAM_TIME + 4.0)
	equal("sonra kaçar", guest.state, Guest.State.FLEEING)
	check("hırsızdan uzaklaştı", guest.global_position.distance_to(thief.body.global_position) > 7.0)
	thief.at(Vector3(500, 0, 500))
	run(60.0, func() -> bool: return guest.state == Guest.State.STROLLING)
	equal("yatışınca yine gezer", guest.state, Guest.State.STROLLING)
	var from := guest.global_position
	run(20.0, func() -> bool: return guest.global_position.distance_to(from) > 3.0)
	check("yürüyor", guest.global_position.distance_to(from) > 3.0)
	equal("kimseyi yakalamadı", seen_in_log(&"player_caught"), 0)

func test_guest_waves_at_a_small_thief() -> void:
	var guest := _guest()
	_in_hall(guest)
	var small := add_thief(_ahead(guest, 3.0), 1.30)
	run(2.0, func() -> bool: return guest.state != Guest.State.STROLLING)
	equal("cüceye", guest.state, Guest.State.GREETING)
	add_thief(_ahead(guest, 4.0))
	run(CreatureTuning.GUEST_GREET_TIME - 0.5)
	equal("el sallarken arkadaşını fark etmez", [guest.state, noises], [Guest.State.GREETING, []])
	thieves[1].at(Vector3(500, 0, 500))
	run(4.0)
	equal("aynı cüceye hemen yeniden el sallamaz", guest.state, Guest.State.STROLLING)
	near("boyu değişmedi", small.body.height, 1.30, 0.0001)

func test_guest_faints() -> void:
	var guest := _guest()
	_in_hall(guest)
	var giant := add_thief(_ahead(guest, 4.0), 2.40)
	run(2.0, func() -> bool: return guest.state != Guest.State.STROLLING)
	equal("devi görünce", [guest.state, noises], [Guest.State.FAINTED, []])
	giant.at(Vector3(500, 0, 500))
	run(CreatureTuning.GUEST_FAINT_TIME + 0.1)
	equal("ayılınca", guest.state, Guest.State.STROLLING)
	EventBus.guest_struck.emit(1)
	equal("kafasına eşya gelince", guest.state, Guest.State.FAINTED)

func test_guest_misses_the_crouching_far_and_hidden() -> void:
	var guest := _guest()
	_in_hall(guest)
	var thief := add_thief(guest.global_position + guest.global_basis.z * 3.0)
	run(3.0)
	equal("arkasındaki", guest.state, Guest.State.STROLLING)
	EventBus.power_changed.emit(false)
	guest._rest()
	_in_hall(guest)
	thief.at(_ahead(guest, 4.45))
	run(2.0)
	equal("karanlıkta uzaktaki", guest.state, Guest.State.STROLLING)
	EventBus.power_changed.emit(true)
	run(2.0)
	equal("ışık gelince", guest.state, Guest.State.SCREAMING)

# --- Yavru kediler ---

func _wake_kittens(litter: KittenLitter) -> Thief:
	var thief := add_thief(litter._bed + Vector3(0, 0, 0))
	for i in 3:
		noise(thief.body.global_position, Tuning.STEP_WALK, EventBus.NoiseKind.STEP, 1)
		run(0.4)
	return thief

func test_kittens_wake_before_their_mother_and_follow() -> void:
	var litter := _litter()
	equal("üç yavru", litter.members.size(), CastleTuning.KITTEN_COUNT)
	run(5.0)
	equal("sessizlikte", litter.state, KittenLitter.State.SLEEPING)
	var thief := _wake_kittens(litter)
	equal("adım sesine", litter.state, KittenLitter.State.FOLLOWING)
	check("anneleri uyuyor", cat.state != CastleCat.State.CHASING)
	for marker in level.markers(K.PATROL):
		if marker.room == &"hall":
			walk(thief, marker.global_position)
	run(25.0, thief.arrived)
	run(2.0)
	for kitten in litter.members:
		check("yavru peşinde: %.1f m" % kitten.flat_distance(thief.body.global_position), kitten.flat_distance(thief.body.global_position) < 3.0)
	check("miyavlıyorlar", noises.size() >= 2 and noises[0] == litter.mew())
	near("sayacın inmesini karşılar", litter.mew() / CastleTuning.KITTEN_MEW_TIME, NoiseRules.meter_decay(level.players), 0.001)
	walk(thief, litter._bed)
	run(25.0, func() -> bool: return litter.state != KittenLitter.State.FOLLOWING)
	equal("annelerine varınca", litter.state, KittenLitter.State.HOMING)
	run(10.0, func() -> bool: return litter.state == KittenLitter.State.SLEEPING)
	equal("kıvrılırlar", litter.state, KittenLitter.State.SLEEPING)
	for i in 5:
		noise(thief.body.global_position, Tuning.STEP_WALK, EventBus.NoiseKind.STEP, 1)
	run(1.0)
	equal("tokken uyanmazlar", litter.state, KittenLitter.State.SLEEPING)

func test_kittens_lose_a_hidden_thief_and_love_milk() -> void:
	var litter := _litter()
	var thief := _wake_kittens(litter)
	EventBus.bait_placed.emit(7, &"milk", thief.body.global_position + Vector3(0.0, 0.0, 0.6))
	run(1.0)
	equal("süte", litter.state, KittenLitter.State.DRINKING)
	EventBus.item_picked_up.emit(7, 1)
	run(0.2)
	equal("süt alınınca", litter.state, KittenLitter.State.HOMING)
	litter._full = 0.0
	litter._set_state(KittenLitter.State.SLEEPING)
	_wake_kittens(litter)
	hide_in(thieves[0], level.markers(K.HIDE)[0])
	thieves[1].at(Vector3(500, 0, 500))
	run(CreatureTuning.KITTEN_LOST_TIME + 0.5)
	check("saklananı bırakırlar", litter.state in [KittenLitter.State.HOMING, KittenLitter.State.SLEEPING])

func test_kittens_fear_a_giant() -> void:
	var litter := _litter()
	var thief := _wake_kittens(litter)
	walk(thief, level.markers(K.PATROL)[4].global_position)
	run(4.0)
	equal("peşindeyken", litter.state, KittenLitter.State.FOLLOWING)
	add_thief(litter._center(), 2.30)
	run(0.2)
	equal("uzun gelince", litter.state, KittenLitter.State.HOMING)

# --- Karanlık ---

func test_owner_sees_less_in_the_dark() -> void:
	var thief := add_thief(Vector3.ZERO)
	near("ışıkta", lord._sight(thief.body), CastleOwner.sight_range(Tuning.HEIGHT_BASE), 0.001)
	EventBus.power_changed.emit(false)
	near("karanlıkta", lord._sight(thief.body), CastleOwner.sight_range(Tuning.HEIGHT_BASE) * CastleTuning.BLACKOUT_SIGHT, 0.001)
	thief.set_height(0.5)
	near("cüceyi feneri kadar", lord._sight(thief.body), CastleTuning.BLACKOUT_SIGHT_MIN, 0.001)
