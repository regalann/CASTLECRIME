class_name CreatureTest
extends TestCase
## Canlı testlerinin ortak sahnesi: gerçek ilk şato, gerçek oyuncu gövdeleri, elle ilerletilen zaman.
## Beklemeden çalışır: run(saniye) canlıları ve hırsızları saniyede 60 adımla yürütür.

const DT := 1.0 / 60.0
const K := LevelMarker.Kind

## Hırsız: gerçek gövde, yol boyunca yürür ve gerçek adım gürültüsünü çıkarır.
class Thief:
	var body: PlayerBody
	var gait := MovementRules.Gait.WALK
	var path := PackedVector3Array()
	var stride_phase := 0.0

	func set_height(value: float) -> void:
		body.height = value
		body.body_height = value

	func crouch() -> void:
		gait = MovementRules.Gait.CROUCH
		body.body_height = body.height * BodyTuning.CROUCH_RATIO

	func at(position: Vector3) -> Thief:
		body.global_position = position
		path.clear()
		return self

	func arrived() -> bool:
		return path.is_empty()

	func step(delta: float) -> void:
		var left := MovementRules.top_speed(gait, body.height) * delta
		while left > 0.0 and not path.is_empty():
			var to := Vector3(path[0].x, body.global_position.y, path[0].z)
			var gap := body.global_position.distance_to(to)
			var moved := minf(gap, left)
			body.global_position = body.global_position.move_toward(to, left)
			stride_phase += moved / MovementRules.stride(gait)
			left -= moved
			if gap <= moved + 0.0001:
				path.remove_at(0)
		if stride_phase >= 1.0:
			stride_phase -= 1.0
			EventBus.noise_made.emit(body.global_position, MovementRules.step_loudness(gait, body.height),
					EventBus.NoiseKind.STEP, body.peer_id)

## Sınama başka bir şatoda geçecekse _init içinde yazılır.
var castle_path := "res://levels/castles/castle_01.tscn"
var level: Level
var creatures: Creatures
var cat: CastleCat
var lord: CastleOwner
var thieves: Array[Thief] = []
var log: Array = []             # [sinyal, alanlar...], sırayla
var _links: Array = []

func before_each() -> void:
	await open_castle(castle_path)
	for signal_name: StringName in [&"cat_state_changed", &"owner_state_changed", &"drop_forced", &"bait_finished", &"player_caught"]:
		var record := func(...args: Array) -> void: log.append([signal_name] + args)
		EventBus.connect(signal_name, record)
		_links.append([signal_name, record])

## Şatoyu ve canlılarını kurar; açık olan varsa onun yerine geçer.
func open_castle(path: String) -> void:
	if level:
		creatures.free()
		level.free()
	level = load(path).instantiate()
	add_child(level)
	await level.wait_navigation()
	await frames(1)
	creatures = Creatures.new()
	add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(level)
	creatures.active = true
	cat = creatures.cats[0] if creatures.cats else null
	lord = creatures.castle_owner
	lord.use_random_seed(7)

func after_each() -> void:
	for link: Array in _links:
		EventBus.disconnect(link[0], link[1])

func add_thief(at: Vector3, height := Tuning.HEIGHT_BASE) -> Thief:
	var thief := Thief.new()
	thief.body = preload("res://player/player.tscn").instantiate()
	thief.body.peer_id = thieves.size() + 1
	add_child(thief.body)
	thief.body.set_physics_process(false)
	thief.set_height(height)
	thief.at(at)
	thieves.append(thief)
	return thief

func walk(thief: Thief, to: Vector3, gait := MovementRules.Gait.WALK) -> void:
	thief.gait = gait
	thief.path = NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, thief.body.global_position, to, true)

## `until` true dönünce erken durur. Geçen süreyi döndürür.
func run(seconds: float, until := Callable()) -> float:
	var passed := 0.0
	while passed < seconds:
		for thief in thieves:
			thief.step(DT)
		creatures.tick(DT)
		passed += DT
		if until and until.call():
			break
	return passed

func noise(at: Vector3, loudness: float, kind := EventBus.NoiseKind.ITEM, peer_id := 0) -> void:
	EventBus.noise_made.emit(at, loudness, kind, peer_id)

func seen_in_log(signal_name: StringName) -> int:
	return log.filter(func(e: Array) -> bool: return e[0] == signal_name).size()

func states(signal_name: StringName) -> Array:
	return log.filter(func(e: Array) -> bool: return e[0] == signal_name).map(func(e: Array) -> Variant: return e[-1])
