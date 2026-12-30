extends CreatureTest
## 6-10. şatoların canlıları; her deneme kendi şatosunu açar.

const FAR := Vector3(500, 0, 500)

var noises: Array = []

func before_each() -> void:
	castle_path = ""
	EventBus.noise_made.connect(_hear)
	for signal_name: StringName in [&"drop_forced", &"bait_finished", &"player_grabbed", &"player_released", &"castle_cycle_hold_requested"]:
		var record := func(...args: Array) -> void: log.append([signal_name] + args)
		EventBus.connect(signal_name, record)
		_links.append([signal_name, record])

func after_each() -> void:
	super()
	EventBus.noise_made.disconnect(_hear)

func _hear(_at: Vector3, loudness: float, kind: EventBus.NoiseKind, _id: int) -> void:
	if kind == EventBus.NoiseKind.OBSTACLE:
		noises.append(loudness)

func _open(day: int) -> void:
	await open_castle(CastleList.scene_for_day(day))

func _single(tag: StringName) -> ObstacleCreature:
	return creatures._all.filter(func(c: Creature) -> bool: return c is ObstacleCreature and c.tag == tag)[0]

func _talk(thief: Thief, seconds: int, loudness := Tuning.VOICE_NORMAL) -> void:
	for i in seconds:
		noise(thief.body.global_position, loudness, EventBus.NoiseKind.VOICE, thief.body.peer_id)
		run(1.0)

# --- Papağan ---

func test_parrot_repeats_what_it_hears() -> void:
	await _open(6)
	var parrot := _single(&"parrot") as Parrot
	add_thief(parrot.global_position - parrot.global_basis.z * 2.0)
	_talk(thieves[0], 2, Tuning.VOICE_WHISPER)
	equal("fısıltı", parrot.state, Parrot.State.IDLE)
	_talk(thieves[0], 1)
	equal("konuşma", parrot.state, Parrot.State.LISTENING)
	run(CastleTuning.PARROT_DELAY - 1.5)
	equal("erken bağırdı", noises, [])
	run(1.0)
	equal("tekrarladı", noises, [CastleTuning.PARROT_NOISE])
	equal("bağırırken", parrot.state, Parrot.State.REPEATING)
	run(CreatureTuning.PARROT_REPEAT_TIME + 0.1)
	equal("sonra", parrot.state, Parrot.State.IDLE)

func test_parrot_is_silenced() -> void:
	await _open(6)
	var parrot := _single(&"parrot") as Parrot
	add_thief(parrot.global_position - parrot.global_basis.z * 2.0)
	_talk(thieves[0], 1)
	EventBus.switch_changed.emit(parrot.obstacle_id, &"parrot", true, 0)
	run(10.0)
	_talk(thieves[0], 2)
	equal("örtülüyken", noises, [])
	EventBus.switch_changed.emit(parrot.obstacle_id, &"parrot", false, 0)
	_talk(thieves[0], 1)
	EventBus.bait_placed.emit(9, &"biscuit", parrot.global_position - parrot.global_basis.z)
	run(10.0)
	equal("bisküvi yerken", [parrot.state, noises.size()], [Parrot.State.EATING, 0])
	run(CreatureTuning.PARROT_EAT_TIME)
	equal("bitirince", [parrot.state, log.back()], [Parrot.State.IDLE, [&"bait_finished", 9]])

# --- Penguenler ---

func _flock_spread(flock: Flock, at: Vector3) -> float:
	var worst := 0.0
	for member in flock.members:
		worst = maxf(worst, member.flat_distance(at))
	return worst

func test_penguins_follow_the_tallest() -> void:
	await _open(7)
	var flock := creatures.flocks[0]
	run(5.0)
	equal("kimse yokken", [flock.state, noises.size()], [PenguinFlock.State.CALM, 0])
	var start := flock._center()
	var side := (flock._rounds[1] - flock._rounds[0]).normalized()
	add_thief(start + side * 3.0, 2.2)
	add_thief(start + side * 4.0, 1.5)
	walk(thieves[0], flock._rounds[2])
	run(12.0)
	equal("en uzunun peşinde", flock.state, PenguinFlock.State.FOLLOWING)
	check("%.1f m geride" % _flock_spread(flock, thieves[0].body.global_position), _flock_spread(flock, thieves[0].body.global_position) < 8.0)
	check("kapıdan ayrılmadılar", flock._center().distance_to(start) > 4.0)
	var total: float = noises.reduce(func(sum: float, n: float) -> float: return sum + n, 0.0)
	print("  penguenler 12 sn'de %.0f gürültü yaptı" % total)
	check("%.0f gürültü, %d ses" % [total, noises.size()], total > 25.0 and noises.size() <= 25)
	thieves[1].at(thieves[0].body.global_position + Vector3(1, 0, 0))
	thieves[1].set_height(2.15)
	run(1.0)
	equal("boylar eşitlenince", flock.state, PenguinFlock.State.CONFUSED)
	noises.clear()
	run(5.0)
	equal("şaşkınken ses", noises, [])

func test_penguins_eat_fish_and_go_home() -> void:
	await _open(7)
	var flock := creatures.flocks[0]
	add_thief(flock._center() + Vector3(-3, 0, 0), 2.2)
	EventBus.bait_placed.emit(4, &"fish", flock._rounds[1])
	run(5.0)
	equal("balık varken", flock.state, PenguinFlock.State.EATING)
	thieves[0].at(FAR)
	run(CreatureTuning.PENGUIN_EAT_TIME + 10.0)
	equal("bitirdi", seen_in_log(&"bait_finished"), 1)
	equal("sonra", flock.state, PenguinFlock.State.CALM)
	for member in flock.members:
		check("avludan çıktı", flock._inside(flock._zone, member.global_position))

func test_standing_penguins_block_the_way() -> void:
	await _open(7)
	var penguin := creatures.flocks[0].members[0] as Penguin
	for i in 40:
		penguin._physics_process(DT)
	equal("duran", penguin._block.collision_layer, BodyTuning.LAYER_DOOR)
	penguin.global_position += Vector3(0.1, 0, 0)
	penguin._physics_process(DT)
	equal("yürüyen", penguin._block.collision_layer, 0)
	add_thief(penguin.global_position + Vector3(0.3, 0, 0))
	for i in 40:
		penguin._physics_process(DT)
	equal("içinde oyuncu varken", penguin._block.collision_layer, 0)

# --- Askerler ---

func test_soldiers_play_statues() -> void:
	await _open(8)
	var squad := creatures.flocks[0] as SoldierSquad
	var center := squad._zone.get_center()
	add_thief(Vector3(center.x, 0, center.z) + Vector3(-2, 0, 0))
	add_thief(Vector3(center.x, 0, center.z) + Vector3(2, 0, 0))
	walk(thieves[0], thieves[0].body.global_position + Vector3(0, 0, 5))
	var from := squad.members[0].global_position
	run(3.0)
	equal("müzikte yürüyen", noises, [])
	check("askerler yürümedi", squad.members[0].global_position.distance_to(from) > 2.0)
	EventBus.castle_cycle_changed.emit(&"soldiers", true)
	run(2.0)
	equal("ikisi de dururken", [squad.state, noises.size()], [SoldierSquad.State.WATCHING, 0])
	walk(thieves[1], thieves[1].body.global_position + Vector3(0, 0, 3))
	run(1.0)
	equal("kıpırdayana", [squad.state, noises], [SoldierSquad.State.ALARM, [CastleTuning.SOLDIER_NOISE]])
	EventBus.castle_cycle_changed.emit(&"soldiers", false)
	equal("müzik başlayınca", squad.state, SoldierSquad.State.MARCHING)

## Müzik sustuğu anda duranın payı var: yürüyen durabilir.
func test_soldiers_give_a_moment_to_stop() -> void:
	await _open(8)
	var squad := creatures.flocks[0] as SoldierSquad
	var center := squad._zone.get_center()
	add_thief(Vector3(center.x - 3, 0, center.z))
	walk(thieves[0], Vector3(center.x + 3, 0, center.z))
	run(1.0)
	EventBus.castle_cycle_changed.emit(&"soldiers", true)
	run(0.05)
	thieves[0].path.clear()
	run(2.5)
	equal("hemen duran", noises, [])

func test_soldiers_keep_their_ranks() -> void:
	await _open(8)
	var squad := creatures.flocks[0] as SoldierSquad
	var closest := [INF]
	run(60.0, func() -> bool:
		for a in squad.members:
			for b in squad.members:
				if a != b:
					closest[0] = minf(closest[0], a.global_position.distance_to(b.global_position))
		return false)
	check("%.1f m'ye sıkıştılar" % closest[0], closest[0] > 2.0)

func test_pulled_key_stops_one_soldier() -> void:
	await _open(8)
	var squad := creatures.flocks[0] as SoldierSquad
	var soldier := squad.members[1] as ToySoldier
	check("önden çekilir", not soldier.can_pull_key(soldier.global_position - soldier.global_basis.z))
	check("arkadan çekilmez", soldier.can_pull_key(soldier.global_position + soldier.global_basis.z))
	EventBus.key_pulled.emit(squad.obstacle_id, soldier.member_id)
	var at := soldier.global_position
	run(4.0)
	equal("duran", [soldier.state, soldier.global_position.distance_to(at) < 0.1], [SoldierSquad.State.UNWOUND, true])
	equal("öteki", squad.members[0].state, SoldierSquad.State.MARCHING)
	for other: ToySoldier in squad.members:
		EventBus.key_pulled.emit(squad.obstacle_id, other.member_id)
	var center := squad._zone.get_center()
	add_thief(Vector3(center.x, 0, center.z))
	EventBus.castle_cycle_changed.emit(&"soldiers", true)
	walk(thieves[0], thieves[0].body.global_position + Vector3(3, 0, 0))
	run(2.0)
	equal("hepsi durunca", noises, [])

# --- Taklit sandık ---

func test_mimic_giggles_bites_and_lets_go() -> void:
	await _open(9)
	var mimic := _single(&"mimic") as Mimic
	add_thief(mimic.global_position - mimic.global_basis.z * 3.0)
	_talk(thieves[0], 1)
	equal("konuşunca", mimic.state, Mimic.State.GIGGLING)
	run(2.0)
	equal("susunca", mimic.state, Mimic.State.HIDDEN)
	thieves[0].at(mimic.global_position - mimic.global_basis.z * 0.8)
	run(0.1)
	equal("dokununca", [mimic.state, noises], [Mimic.State.BITING, [CastleTuning.MIMIC_NOISE]])
	equal("tuttu", log.back(), [&"player_grabbed", 1, mimic.obstacle_id])
	run(CastleTuning.MIMIC_HOLD_TIME - 1.0)
	equal("daha tutuyor", seen_in_log(&"player_released"), 0)
	run(1.5)
	equal("kendisi bıraktı", [seen_in_log(&"player_released"), mimic.state], [1, Mimic.State.OPENED])
	run(5.0)
	equal("hemen yeniden ısırmaz", seen_in_log(&"player_grabbed"), 1)

func test_friend_frees_from_the_mimic() -> void:
	await _open(9)
	var mimic := _single(&"mimic") as Mimic
	add_thief(mimic.global_position - mimic.global_basis.z * 0.8)
	run(1.0)
	EventBus.player_released.emit(1)
	equal("kurtarılınca", mimic.state, Mimic.State.OPENED)
	run(CastleTuning.MIMIC_HOLD_TIME + 1.0)
	equal("bir kez bıraktı", seen_in_log(&"player_released"), 1)

## Bırakıldığı duyurulmazsa gövdesi tutulu kalır: zindanda da, sonraki soygunda da kıpırdayamaz.
func test_mimic_lets_go_whatever_ends_the_bite() -> void:
	await _open(9)
	var mimic := _single(&"mimic") as Mimic
	var me := add_thief(mimic.global_position - mimic.global_basis.z * 0.8)
	run(0.1)
	check("tutuldu", me.body._held)
	EventBus.player_caught.emit(1)
	equal("yakalanınca bırakıldı", [seen_in_log(&"player_released"), me.body._held, mimic.state], [1, false, Mimic.State.OPENED])
	EventBus.player_freed.emit(1)
	run(CreatureTuning.MIMIC_OPEN_TIME + 0.1)
	check("yeniden tutuldu", me.body._held)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 9)
	equal("soygun bitince bırakıldı", [seen_in_log(&"player_released"), me.body._held], [2, false])

func test_thrown_item_fools_the_mimic() -> void:
	await _open(9)
	var mimic := _single(&"mimic") as Mimic
	noise(mimic.global_position + Vector3(0.5, 0, 0), 3.0)
	equal("eşyaya", mimic.state, Mimic.State.OPENED)
	add_thief(mimic.global_position - mimic.global_basis.z * 0.8)
	run(5.0)
	equal("zararsız", seen_in_log(&"player_grabbed"), 0)

# --- Ejderha ---

func _dragon() -> Dragon:
	await _open(10)
	return _single(&"dragon") as Dragon

func test_dragon_stirs_then_wakes() -> void:
	var dragon: Dragon = await _dragon()
	add_thief(dragon.global_position + Vector3(4, 0, 0))
	add_thief(FAR)
	_talk(thieves[0], 3)
	equal("önce tek göz", dragon.state, Dragon.State.STIRRING)
	run(6.0)
	equal("susunca", dragon.state, Dragon.State.BREATHING)
	EventBus.noise_meter_changed.emit(0.0)
	_talk(thieves[0], 9)
	equal("sürdürünce", dragon.state, Dragon.State.AWAKE)
	equal("yalnızca salondaki düşürdü", log.filter(func(e: Array) -> bool: return e[0] == &"drop_forced"), [[&"drop_forced", 1]])
	equal("kükreme", noises, [Tuning.METER_MAX])
	run(CreatureTuning.DRAGON_AWAKE_TIME, func() -> bool: return dragon.state != Dragon.State.AWAKE)
	equal("horlaması durdu, sonra sürdü", log.filter(func(e: Array) -> bool: return e[0] == &"castle_cycle_hold_requested"),
			[[&"castle_cycle_hold_requested", &"dragon", true], [&"castle_cycle_hold_requested", &"dragon", false]])

func test_dragon_hears_steps_by_weight() -> void:
	var dragon: Dragon = await _dragon()
	var peaks: Array[float] = []
	for gait: MovementRules.Gait in [MovementRules.Gait.CROUCH, MovementRules.Gait.WALK, MovementRules.Gait.RUN]:
		creatures.setup(level)
		dragon = _single(&"dragon")
		if thieves.is_empty():
			add_thief(FAR)
		thieves[0].at(dragon.global_position + Vector3(4, 0, 4))
		walk(thieves[0], dragon.global_position + Vector3(4, 0, -5), gait)
		var peak := [0.0]
		run(3.0, func() -> bool:
			peak[0] = maxf(peak[0], dragon.ear.alert)
			return false)
		peaks.append(peak[0])
	print("  çömelen %.1f, yürüyen %.1f, koşan %.1f (uyanma %.1f)" % (peaks + [CreatureTuning.DRAGON_WAKE_AT]))
	check("sessizden gürültülüye", peaks[0] < CreatureTuning.DRAGON_STIR_AT and peaks[1] < peaks[2])

func test_lullaby_needs_both_voices() -> void:
	var dragon: Dragon = await _dragon()
	add_thief(dragon.global_position + Vector3(4, 0, 0), 1.35)
	add_thief(dragon.global_position + Vector3(4, 0, 2), 2.35)
	noise(dragon.global_position, 1.8)
	run(0.1)
	equal("tek göz", dragon.state, Dragon.State.STIRRING)
	_talk(thieves[0], 3)
	check("tek ses ninni sayıldı", dragon.lullaby < 0.1)
	noise(dragon.global_position, 1.0)
	for i in 6:
		for thief in thieves:
			noise(thief.body.global_position, Tuning.VOICE_NORMAL, EventBus.NoiseKind.VOICE, thief.body.peer_id)
		run(1.0)
	equal("ninni", [dragon.state, dragon.ear.alert], [Dragon.State.BREATHING, 0.0])
	noise(dragon.global_position, 50.0)
	run(1.0)
	equal("derin uykuda", dragon.state, Dragon.State.BREATHING)

# --- Hepsi ---

func test_state_sounds_exist_and_play() -> void:
	for tag in Creatures.STATE_SOUNDS:
		for cue: StringName in Creatures.STATE_SOUNDS[tag].values():
			check("%s sesi yok" % cue, SoundBank.CUES.has(cue))
	await _open(9)
	var cues: Array = []
	var note := func(cue: StringName, _at: Vector3) -> void: cues.append(cue)
	EventBus.sound_requested.connect(note)
	var mimic := _single(&"mimic") as Mimic
	add_thief(mimic.global_position - mimic.global_basis.z * 3.0)
	_talk(thieves[0], 1)
	EventBus.sound_requested.disconnect(note)
	equal("kıkırdama", cues, [&"mimic/giggle"])

## Her günün planındaki canlılar doğar ve hatasız yaşar.
func test_every_castle_has_its_creatures() -> void:
	var mine: Array[StringName] = [&"cat", &"geese", &"portrait", &"ghost", &"parrot", &"penguins", &"soldiers", &"mimic", &"dragon"]
	for day in range(1, 11):
		await _open(day)
		var tags := {}
		for creature in creatures._all:
			if creature is CastleCat:
				tags[&"cat"] = true
			elif creature is ObstacleCreature:
				tags[creature.tag] = true
		for tag in Castles.obstacles(day):
			check("%d. gün: %s yok" % [day, tag], tag not in mine or tags.has(tag))
		run(20.0)
