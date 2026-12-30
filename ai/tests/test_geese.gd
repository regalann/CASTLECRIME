extends CreatureTest
## 2. şatonun kaz sürüsü, gerçek avluda ve gerçek oyuncu gövdeleriyle.

const S := GooseFlock.State
const SHORT := 1.35
const FAR := Vector3(500, 0, 500)

var flock: GooseFlock
var honks := 0

func _init() -> void:
	castle_path = "res://levels/castles/castle_02.tscn"

func before_each() -> void:
	await super()
	flock = creatures.flocks[0]
	honks = 0
	EventBus.obstacle_state_changed.connect(_note)
	EventBus.noise_made.connect(_count)

func after_each() -> void:
	super()
	EventBus.obstacle_state_changed.disconnect(_note)
	EventBus.noise_made.disconnect(_count)

func _note(id: int, tag: StringName, state: int) -> void:
	log.append([&"obstacle_state_changed", id, tag, state])

func _count(_at: Vector3, _loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
	honks += int(kind == EventBus.NoiseKind.OBSTACLE)

func seen() -> Array:
	return states(&"obstacle_state_changed")

func corner(x: float, z: float) -> Vector3:
	return Vector3(flock._zone.position.x + x, 0, flock._zone.position.z + z)

func in_coop() -> int:
	return flock.members.filter(func(g: Goose) -> bool: return flock._inside(flock._coop, g.global_position)).size()

func test_flock_guards_the_yard() -> void:
	equal("kaz sayısı", flock.members.size(), CastleTuning.GOOSE_COUNT)
	var start := flock.members[0].global_position
	var spread := [0.0]
	run(60.0, func() -> bool:
		for goose: Goose in flock.members:
			spread[0] = maxf(spread[0], goose.flat_distance(flock.members[0].global_position))
		return false)
	check("yerinden kıpırdamadı", flock.members[0].flat_distance(start) > 3.0)
	check("sürü %.1f m dağıldı" % spread[0], spread[0] < 5.0)
	equal("kimse yokken", seen(), [])
	equal("ses", honks, 0)

func test_walker_passes() -> void:
	walk(add_thief(corner(1, 14)), corner(26, 1))
	run(12.0)
	check("varamadı", thieves[0].arrived())
	equal("yürüyen", seen(), [])

func test_runner_is_chased_and_calms_down() -> void:
	var thief := add_thief(corner(1, 14))
	walk(thief, corner(26, 1), MovementRules.Gait.RUN)
	run(0.5)
	equal("yarım saniye koşan", flock.state, S.ALERT)
	run(4.0)
	equal("koşan", flock.state, S.CHASING)
	thief.path.clear()
	run(CreatureTuning.GOOSE_CALM_TIME + 0.5)
	equal("duran", flock.state, S.GUARD)
	equal("durumlar", seen(), [S.ALERT, S.CHASING, S.GUARD])
	check("%d bağırış" % honks, honks >= 20)

func test_short_sprint_is_forgiven() -> void:
	var thief := add_thief(corner(1, 14))
	walk(thief, corner(26, 1), MovementRules.Gait.RUN)
	run(0.5)
	thief.gait = MovementRules.Gait.WALK
	run(5.0)
	equal("hemen yürüyen", seen(), [S.ALERT, S.GUARD])

## Bağırışları sayacı beş kişide yarım dakikada, iki kişide onun yarısında doldurur.
func test_honking_fills_the_meter() -> void:
	var thief := add_thief(corner(3, 5))
	var crowd := NoiseMeter.new()
	var pair := NoiseMeter.new()
	pair.players = 2
	var add := func(_at: Vector3, loudness: float, kind: EventBus.NoiseKind, id: int) -> void:
		if kind == EventBus.NoiseKind.OBSTACLE:
			crowd.add(loudness, kind, id)
			pair.add(loudness, kind, id)
	EventBus.noise_made.connect(add)
	var passed := 0.0
	var pair_time := 0.0
	while not crowd.is_full() and passed < 60.0:
		if thief.arrived():
			walk(thief, corner(24, 5) if thief.body.global_position.x < corner(13, 0).x else corner(3, 5), MovementRules.Gait.RUN)
		run(DT)
		passed += DT
		crowd.tick(DT)
		if pair.tick(DT):
			pair_time = passed
	EventBus.noise_made.disconnect(add)
	print("  sayaç beş kişide %.0f, iki kişide %.0f sn'de doldu" % [passed, pair_time])
	check("beş kişide %.0f sn" % passed, passed > 25.0 and passed < 35.0)
	check("iki kişide %.0f sn" % pair_time, pair_time > 12.0 and pair_time < 20.0)

func test_leaving_the_yard_ends_the_chase() -> void:
	var thief := add_thief(corner(13, 13))
	thief.gait = MovementRules.Gait.RUN
	thief.path = [corner(13, 5), corner(13, 13), corner(13, 22), corner(13, 30)]
	run(3.0)
	equal("koşan", flock.state, S.CHASING)
	run(8.0)
	equal("avludan çıkan", flock.state, S.GUARD)
	for goose: Goose in flock.members:
		check("avludan çıktı", flock._inside(flock._zone, goose.global_position))

## Kısa oyuncu arkalarından yürüyerek sürüyü kümese sokar, uzun olan sürgüyü kapatır.
func _herd(seconds: float) -> float:
	var thief := thieves[0]
	return run(seconds, func() -> bool:
		var stray: Goose = null
		for goose: Goose in flock.members:
			if not flock._inside(flock._coop, goose.global_position) \
					and (stray == null or goose.path_length(flock._nest(goose)) > stray.path_length(flock._nest(stray))):
				stray = goose
		if stray == null:
			return true
		# En geride kalanın arkasına geçer: kümesten uzak tarafına.
		var path := stray.route(flock._nest(stray))
		var behind := stray.global_position - (path[1] - stray.global_position).normalized() * 1.5
		if thief.arrived() or thief.path[-1].distance_to(behind) > 1.0:
			walk(thief, behind)
		return false)

func test_short_player_herds_them_into_the_coop() -> void:
	add_thief(corner(2, 2), SHORT)
	var seconds := _herd(120.0)
	print("  kümese sürme: %.0f sn" % seconds)
	equal("kümesteki", in_coop(), CastleTuning.GOOSE_COUNT)
	equal("ses", honks, 0)
	EventBus.switch_changed.emit(flock.obstacle_id, &"geese", true, 0)
	thieves[0].at(FAR)
	run(2.0)
	equal("sürgü kapandı", flock.state, S.PENNED)
	walk(add_thief(corner(1, 14)), corner(26, 1), MovementRules.Gait.RUN)
	run(CreatureTuning.GOOSE_COOP_TIME + 5.0)
	equal("koşana aldırmaz", flock.state, S.PENNED)
	equal("kümeste kaldı", in_coop(), CastleTuning.GOOSE_COUNT)
	EventBus.switch_changed.emit(flock.obstacle_id, &"geese", false, 0)
	run(20.0)
	equal("sürgü açılınca çıkarlar", in_coop(), 0)

func test_without_latch_they_come_back() -> void:
	add_thief(corner(2, 2), SHORT)
	_herd(120.0)
	thieves[0].at(FAR)
	run(CreatureTuning.GOOSE_COOP_TIME - 2.0)
	equal("bir süre oyalanır", in_coop(), CastleTuning.GOOSE_COUNT)
	run(15.0)
	equal("sonra çıkar", in_coop(), 0)

func test_short_runner_is_not_chased() -> void:
	walk(add_thief(corner(1, 14), 1.4), corner(26, 1), MovementRules.Gait.RUN)
	run(8.0)
	check("kısa koşanı kovaladı", not S.CHASING in seen())

func test_corn_distracts() -> void:
	EventBus.bait_placed.emit(4, &"milk", corner(9, 6))
	run(1.0)
	equal("süt", flock.state, S.GUARD)
	EventBus.bait_placed.emit(5, &"corn", corner(9, 6))
	walk(add_thief(corner(1, 14)), corner(26, 1), MovementRules.Gait.RUN)
	run(5.0)
	equal("yerken", flock.state, S.EATING)
	run(CreatureTuning.GOOSE_EAT_TIME + 5.0)
	equal("bitince", log.filter(func(e: Array) -> bool: return e[0] == &"bait_finished"), [[&"bait_finished", 5]])
	equal("sessiz", honks, 0)

func test_new_day_starts_calm() -> void:
	walk(add_thief(corner(1, 14)), corner(26, 1), MovementRules.Gait.RUN)
	run(3.0)
	log.clear()
	creatures.setup(level)
	equal("başlangıç", log.filter(func(e: Array) -> bool: return e[0] == &"obstacle_state_changed"),
			[[&"obstacle_state_changed", flock.obstacle_id, &"geese", S.GUARD]])
