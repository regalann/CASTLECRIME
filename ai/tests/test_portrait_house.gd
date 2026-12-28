extends CreatureTest
## 4. şato: gözlü tablolar ve hayalet, gerçek galerilerde.

const FAR := Vector3(500, 0, 500)

var portrait: Portrait
var ghost: Ghost
var shouts := 0

func _init() -> void:
	castle_path = "res://levels/castles/castle_04.tscn"

func before_each() -> void:
	await super()
	portrait = creatures._all.filter(func(c: Creature) -> bool: return c is Portrait)[0]
	ghost = creatures._all.filter(func(c: Creature) -> bool: return c is Ghost)[0]
	shouts = 0
	EventBus.noise_made.connect(_count)
	for signal_name: StringName in [&"item_snatched", &"snatch_ended"]:
		var record := func(...args: Array) -> void: log.append([signal_name] + args)
		EventBus.connect(signal_name, record)
		_links.append([signal_name, record])

func after_each() -> void:
	super()
	EventBus.noise_made.disconnect(_count)

func _count(_at: Vector3, _loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
	shouts += int(kind == EventBus.NoiseKind.OBSTACLE)

# --- Tablo ---

func _before_portrait() -> Vector3:
	return portrait.global_position - portrait.global_basis.z * 2.0

func test_portrait_sees_only_its_eye_level() -> void:
	ghost.global_position = FAR
	for case: Array in [[1.85, false, true], [1.2, false, false], [2.6, false, false], [1.85, true, false], [2.6, true, false]]:
		creatures.setup(level)
		portrait = creatures.obstacle(portrait.obstacle_id)[0] as Portrait
		for thief in thieves:
			thief.at(FAR)
		var thief := add_thief(_before_portrait(), case[0])
		if case[1]:
			thief.crouch()
		shouts = 0
		run(CreatureTuning.PORTRAIT_NOTICE_TIME * 0.6)
		equal("%s: hemen bağırmaz" % [case], shouts, 0)
		run(1.0)
		equal("%s: gözü %.2f m'de" % [case, thief.body.eye_height()], shouts > 0, case[2])

func test_portrait_forgives_a_quick_pass_and_repeats() -> void:
	add_thief(_before_portrait())
	run(0.4)
	equal("şüphelendi", portrait.state, Portrait.State.SUSPICIOUS)
	thieves[0].at(FAR)
	run(1.0)
	equal("unuttu", portrait.state, Portrait.State.WATCHING)
	thieves[0].at(_before_portrait())
	run(10.0)
	check("10 sn'de %d kez bağırdı" % shouts, shouts >= 2 and shouts <= 4)

func test_cloth_blinds_the_portrait() -> void:
	add_thief(_before_portrait())
	EventBus.switch_changed.emit(portrait.obstacle_id, &"portrait", true, -1)
	run(3.0)
	equal("örtülü", portrait.state, Portrait.State.COVERED)
	equal("ses", shouts, 0)
	EventBus.switch_changed.emit(portrait.obstacle_id, &"portrait", false, -1)
	run(1.5)
	equal("açılınca", shouts, 1)

# --- Hayalet ---

## Koridorda, hayaletten `gap` kadar ileride, üstünde eşya olan hırsız.
func _carrier(gap: float) -> Thief:
	ghost.global_position = ghost._rounds[0]
	var way := (ghost._rounds[1] - ghost._rounds[0]).normalized()
	var thief := add_thief(ghost._rounds[0] + way * gap)
	EventBus.item_picked_up.emit(3, thief.body.peer_id)
	_look(thief, thief.body.global_position + way)
	return thief

func _look(thief: Thief, at: Vector3) -> void:
	var to := at - thief.body.global_position
	thief.body.rotation.y = atan2(-to.x, -to.z)

func test_ghost_snatches_from_behind() -> void:
	var thief := _carrier(6.0)
	run(1.0)
	equal("arkasından", ghost.state, Ghost.State.APPROACHING)
	run(6.0, func() -> bool: return seen_in_log(&"item_snatched") > 0)
	equal("kaptı", log.back(), [&"item_snatched", 1, ghost.obstacle_id])
	var from := level.room_at(thief.body.global_position)
	thief.at(FAR)
	run(30.0, func() -> bool: return seen_in_log(&"snatch_ended") > 0)
	equal("bıraktı", seen_in_log(&"snatch_ended"), 1)
	var at: Vector3 = log.filter(func(e: Array) -> bool: return e[0] == &"snatch_ended")[0][2]
	check("aynı odada", level.room_at(at) != from)
	run(10.0)
	equal("dinlenirken yeniden kapmaz", seen_in_log(&"item_snatched"), 1)

func test_ghost_freezes_while_watched() -> void:
	var thief := _carrier(6.0)
	run(0.8)
	_look(thief, ghost.global_position)
	run(0.2)
	var at := ghost.global_position
	run(8.0)
	equal("bakılırken", ghost.state, Ghost.State.FROZEN)
	near("kıpırdadı", ghost.global_position.distance_to(at), 0.0, 0.01)
	_look(thief, thief.body.global_position * 2.0 - at)
	run(8.0, func() -> bool: return seen_in_log(&"item_snatched") > 0)
	equal("arkasını dönünce", seen_in_log(&"item_snatched"), 1)

func test_walking_away_outruns_it() -> void:
	var thief := _carrier(4.0)
	walk(thief, ghost._rounds[1])
	run(7.0)
	equal("yürüyenden kaptı", seen_in_log(&"item_snatched"), 0)

func test_empty_handed_is_ignored() -> void:
	_carrier(5.0)
	EventBus.item_dropped.emit(3, Vector3.ZERO)
	run(2.0)
	equal("eli boşa", ghost.state, Ghost.State.ROAMING)

func test_staring_makes_it_give_back() -> void:
	var thief := _carrier(3.0)
	run(6.0, func() -> bool: return seen_in_log(&"item_snatched") > 0)
	for i in 20:
		_look(thief, ghost.global_position)
		run(0.1)
	equal("hemen dönüp bakınca", seen_in_log(&"snatch_ended"), 0)
	for i in 25:
		_look(thief, ghost.global_position)
		run(0.1)
	equal("uzun uzun bakınca", seen_in_log(&"snatch_ended"), 1)

func test_chandelier_keeps_it_out() -> void:
	var lamp: LevelMarker = level.tagged(LevelMarker.Kind.SWITCH, &"ghost")[0]
	var room: StringName = lamp.settings.room
	ghost.global_position = Vector3(lamp.global_position.x, 0, lamp.global_position.z) + lamp.global_basis.z * 1.5
	equal("başta odada", level.room_at(ghost.global_position), room)
	EventBus.switch_changed.emit(ghost.obstacle_id, &"ghost", true, lamp.id)
	equal("yanınca", ghost.state, Ghost.State.FLEEING)
	run(8.0)
	check("odada kaldı", level.room_at(ghost.global_position) != room)
	var inside := [0]
	run(90.0, func() -> bool:
		inside[0] += int(level.room_at(ghost.global_position) == room and ghost.state != Ghost.State.FLEEING)
		return false)
	equal("aydınlıkta gezdiği kare", inside[0], 0)
	EventBus.switch_changed.emit(ghost.obstacle_id, &"ghost", false, lamp.id)
	var back := run(120.0, func() -> bool: return level.room_at(ghost.global_position) == room)
	check("sönünce %.0f sn'de dönmedi" % back, back < 119.0)
