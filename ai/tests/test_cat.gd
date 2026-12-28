extends CreatureTest

const S := EventBus.CatState
const DOOR := Vector3(23.5, 0, 22.5)        # galerinin salon kapısı
const TREASURY := Vector3(34.5, 0, 22.5)

func test_one_walker_slips_past() -> void:
	walk(add_thief(DOOR), TREASURY)
	run(8.0)
	check("tek yürüyen kediyi uyandırdı", not S.CHASING in states(&"cat_state_changed"))
	check("tek yürüyen hazineye varmadı", thieves[0].arrived())

func test_five_walkers_wake_it() -> void:
	for i in 5:
		var thief := add_thief(DOOR + Vector3(0, 0, i * 0.4 - 0.8))
		thief.stride_phase = i * 0.2  # beş kişi aynı anda basmaz
		walk(thief, TREASURY)
	run(8.0, func() -> bool: return cat.state == S.CHASING)
	equal("beş yürüyenden sonra", states(&"cat_state_changed"), [S.STIRRING, S.CHASING])

func test_talking_nearby_wakes_it() -> void:
	add_thief(cat.global_position + Vector3(-3, 0, 0))
	for second in 6:
		noise(thieves[0].body.global_position, Tuning.VOICE_NORMAL, EventBus.NoiseKind.VOICE, 1)
		run(1.0)
	check("yanında konuşan uyandırmadı", S.CHASING in states(&"cat_state_changed"))

## Ses katmanı saniyede birkaç kez bildirir; uyanma süresi buna bağlı olmamalı.
func test_voice_rate_does_not_matter() -> void:
	var ear := CreatureEar.new()
	var often := CreatureEar.new()
	for i in 180:
		if i % 60 == 0:
			ear.hear(0.7, EventBus.NoiseKind.VOICE, 1)
		if i % 6 == 0:
			often.hear(0.7, EventBus.NoiseKind.VOICE, 1)
		ear.fade(DT, Tuning.CAT_CALM_DECAY)
		often.fade(DT, Tuning.CAT_CALM_DECAY)
	near("saniyede 1 ve 10 bildirim", often.alert, ear.alert, 0.75)

func test_catches_walker_and_makes_him_drop() -> void:
	var thief := add_thief(cat.global_position + Vector3(-5, 0, 0))
	noise(cat.global_position, 4.0)
	walk(thief, Vector3(11, 0, 22.5))
	var meows := [0]
	var count := func(_at: Vector3, _loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
		if kind == EventBus.NoiseKind.CAT:
			meows[0] += 1
	EventBus.noise_made.connect(count)
	run(12.0, func() -> bool: return seen_in_log(&"drop_forced") > 0)
	EventBus.noise_made.disconnect(count)
	equal("elindekini düşürdü", log.back(), [&"drop_forced", 1])
	equal("miyavladı", meows[0], 1)

func test_runner_escapes() -> void:
	var thief := add_thief(cat.global_position + Vector3(-5, 0, 0))
	noise(cat.global_position, 4.0)
	walk(thief, Vector3(3.5, 0, 5), MovementRules.Gait.RUN)
	run(7.0)
	equal("koşan yakalandı", seen_in_log(&"drop_forced"), 0)

func test_tires_and_goes_back_to_sleep() -> void:
	add_thief(Vector3(16, 0, 22.5))
	noise(cat.global_position, 4.0)
	run(1.0)
	thieves[0].body.global_position = Vector3(500, 0, 500)
	run(60.0, func() -> bool: return cat.state == S.SLEEPING)
	equal("durumlar", states(&"cat_state_changed"), [S.CHASING, S.STIRRING, S.SLEEPING])
	check("yatağına dönmedi", cat.flat_distance(Creatures.marked(level, &"cat")[0].position) < 0.3)

## 35 cm alan kediyi kaçırır; bir santim eksiği kaçırmaz.
func test_tall_friend_scares_it() -> void:
	var near_cat := cat.global_position + Vector3(-3, 0, 0)
	add_thief(near_cat, Tuning.CAT_SCARE_HEIGHT - 0.01)
	run(1.0)
	equal("2,19 m kaçırdı", cat.state, S.SLEEPING)
	thieves[0].set_height(Tuning.HEIGHT_BASE + 0.35)
	run(0.1)
	equal("2,20 m kaçırmadı", cat.state, S.SCARED)
	run(4.0)
	check("uzağa gitmedi: %.1f m" % cat.global_position.distance_to(near_cat), cat.global_position.distance_to(near_cat) > 7.0)

func test_crouched_giant_is_not_scary() -> void:
	add_thief(cat.global_position + Vector3(-3, 0, 0), 2.6).crouch()
	run(1.0)
	equal("çömelen uzun", cat.state, S.SLEEPING)

func test_growing_during_chase_saves_you() -> void:
	var thief := add_thief(cat.global_position + Vector3(-5, 0, 0))
	noise(cat.global_position, 4.0)
	run(1.2)
	equal("kovalıyor", cat.state, S.CHASING)
	thief.set_height(2.3)
	run(0.5)
	equal("uzayınca", cat.state, S.SCARED)
	equal("yakaladı", seen_in_log(&"drop_forced"), 0)

func test_giant_behind_wall_does_not_matter() -> void:
	add_thief(Vector3(35, 0, 21), 2.7)  # hazine odası, duvarın arkası
	cat.global_position = Vector3(32, 0, 20.5)
	run(0.3)
	equal("duvarın arkasındaki uzun", cat.state, S.SLEEPING)

func test_scared_cat_returns() -> void:
	add_thief(cat.global_position + Vector3(-3, 0, 0), 2.4)
	run(1.0)
	thieves[0].at(Vector3(12, 0, 34))
	run(90.0, func() -> bool: return cat.state == S.SLEEPING)
	equal("durumlar", states(&"cat_state_changed"), [S.SCARED, S.STIRRING, S.SLEEPING])

func test_milk_keeps_it_busy() -> void:
	var milk := cat.global_position + Vector3(-1.5, 0, 1.0)
	add_thief(cat.global_position + Vector3(-3, 0, 0), 2.5)
	thieves[0].at(Vector3(12, 0, 34))
	EventBus.bait_placed.emit(7, &"milk", milk)
	run(5.0)
	equal("süte gitti", cat.state, S.DRINKING)
	check("kabın başında değil", cat.flat_distance(milk) < 0.5)
	thieves[0].at(cat.global_position + Vector3(-2, 0, 0))
	noise(cat.global_position, 9.0)
	run(20.0)
	equal("içerken aldırmaz", cat.state, S.DRINKING)
	thieves[0].at(Vector3(12, 0, 34))
	var rest := run(60.0, func() -> bool: return seen_in_log(&"bait_finished") > 0)
	near("içme süresi", 25.0 + rest, Tuning.CAT_MILK_TIME, 4.0)
	run(10.0)
	equal("sonra uyudu", cat.state, S.SLEEPING)
	check("biten süt duruyor", creatures.baits.is_empty())

func test_milk_distracts_chasing_cat() -> void:
	var thief := add_thief(cat.global_position + Vector3(-5, 0, 0))
	noise(cat.global_position, 4.0)
	run(1.0)
	EventBus.bait_placed.emit(7, &"milk", thief.body.global_position)
	run(1.0)
	equal("kovalarken süt", cat.state, S.DRINKING)

func test_far_milk_and_other_baits_wait() -> void:
	EventBus.bait_placed.emit(7, &"milk", Vector3(12.5, 0, 7))
	EventBus.bait_placed.emit(8, &"corn", cat.global_position)
	run(2.0)
	equal("uzaktaki süt ve mısır", cat.state, S.SLEEPING)

func test_hidden_and_jailed_are_not_chased() -> void:
	add_thief(cat.global_position + Vector3(-4, 0, 0))
	add_thief(cat.global_position + Vector3(-4, 0, 1))
	EventBus.hide_entered.emit(0, 1)
	EventBus.player_caught.emit(2)
	noise(cat.global_position, 4.0)
	run(1.0)
	equal("kimse yok", cat.state, S.STIRRING)
	EventBus.hide_exited.emit(0, 1)
	noise(cat.global_position, 4.0)
	run(1.0)
	equal("çıkanı kovalar", cat.state, S.CHASING)
