extends TestCase
## Kedi ve sahip dışındaki gerçek canlılar (ai/): sesleri onlardan çıkıyor, adımları duyuluyor mu?

## Canlısı olan engeller ve ilk görüldükleri gün.
const CREATURES: Dictionary[StringName, int] = {
	&"geese": 2, &"portrait": 4, &"ghost": 4, &"parrot": 6, &"penguins": 7, &"soldiers": 8, &"mimic": 9, &"dragon": 10,
}

var level: Level
var creatures: Creatures
var camera: Camera3D
var sfx: Sfx
var heard: Array[Array] = []        # [ses, yer]

func before_each() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	var audio: GameAudio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	sfx = audio.get_node("%Sfx")
	sfx.played.connect(func(cue: StringName, at: Vector3, _volume: float, _pitch: float) -> void: heard.append([cue, at]))

func after_each() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	for child in get_children():
		child.queue_free()
	await _settle()

func _settle() -> void:
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame

## Şatoyu gerçek canlılarıyla kurar. Canlılar karar vermez; test onları kendisi oynatır.
func _open(day: int, visitor := NightRules.NONE) -> void:
	if level:
		creatures.free()
		level.free()
	level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	level.day = day
	while NightRules.surprise(level.night_seed, day) != visitor:
		level.night_seed += 1
	add_child(level)
	await level.wait_navigation()
	creatures = Creatures.new()
	add_child(creatures)
	creatures.set_physics_process(false)
	creatures.setup(level)
	creatures.active = true
	EventBus.castle_ready.emit(day)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)
	await _settle()

func _alive(tag: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node: Node3D in get_tree().get_nodes_in_group(ObstacleSounds.GROUP):
		if node is ObstacleCreature and node.tag == tag:
			out.append(node)
	return out

func _loop(cue: StringName) -> SoundLoop:
	for node in sfx.get_children():
		if node is SoundLoop and node.cue == cue and not node.is_ending():
			return node
	return null

func _heard_at(cue: StringName, at: Vector3, within := 1.5) -> bool:
	return heard.any(func(h: Array) -> bool: return h[0] == cue and h[1].distance_to(at) < within)

func test_every_state_sound_exists() -> void:
	for tag: StringName in Creatures.STATE_SOUNDS:
		for cue: StringName in Creatures.STATE_SOUNDS[tag].values():
			check("%s için istenen %s sesi var" % [tag, cue], SoundBank.CUES.has(cue))

func test_real_creatures_sound_from_where_they_are() -> void:
	for tag: StringName in CREATURES:
		await _open(CREATURES[tag])
		var bodies := _alive(tag)
		check("%s oyunda" % tag, not bodies.is_empty())
		if bodies.is_empty():
			continue
		var body: Node3D = bodies[-1]
		camera.global_position = body.global_position + Vector3(0, 1.6, 2)
		await _settle()
		await _settle()
		if ObstacleSounds.IDLE.has(tag):
			var idle := _loop(ObstacleSounds.IDLE[tag])
			check("%s: boştaki sesi canlının kendisinden gelir" % tag, idle != null and idle.target in bodies)
		heard.clear()
		EventBus.noise_made.emit(body.global_position, 1.0, EventBus.NoiseKind.OBSTACLE, 0)
		check("%s: gürültüsü %s, kendi yerinden" % [tag, ObstacleSounds.NOISES[tag]], _heard_at(ObstacleSounds.NOISES[tag], body.global_position))
		# Duruma bağlı sesler ai/ tarafından istenir; canlının yerinden çalmalı.
		var id: int = body.member_id if body is ToySoldier else body.obstacle_id
		for state: int in Creatures.STATE_SOUNDS.get(tag, {}):
			heard.clear()
			EventBus.obstacle_state_changed.emit(id, tag, state)
			var cue: StringName = Creatures.STATE_SOUNDS[tag][state]
			check("%s: %s canlının yerinden" % [tag, cue], heard.any(func(h: Array) -> bool:
				return h[0] == cue and bodies.any(func(b: Node3D) -> bool: return b.global_position.distance_to(h[1]) < 0.5)))
			EventBus.obstacle_state_changed.emit(id, tag, 0)
		if ObstacleSounds.CYCLES.has(tag):
			for on: bool in [true, false]:
				EventBus.castle_cycle_changed.emit(tag, on)
				await _settle()
				var turning: StringName = ObstacleSounds.CYCLES[tag][3 if on else 5]
				if turning:
					var loop := _loop(turning)
					check("%s: %s canlının kendisinden gelir" % [tag, turning], loop != null and loop.target in bodies)

func test_walking_creatures_are_heard_step_by_step() -> void:
	for tag: StringName in ObstacleSounds.STEPS:
		var visitor := tag if tag in ObstacleSounds.NIGHT_VISITORS else NightRules.NONE
		await _open(CREATURES.get(tag, 1), visitor)
		var body: Node3D = _alive(tag)[0]
		camera.global_position = body.global_position + Vector3(0, 1.6, 2)
		await frames(20)
		heard.clear()
		await frames(40)
		var cue: StringName = ObstacleSounds.STEPS[tag][0]
		equal("%s: dururken adım sesi yok" % tag, heard.filter(func(h: Array) -> bool: return h[0] == cue).size(), 0)
		var way := -body.global_basis.z
		for i in 120:
			body.global_position += way * 1.2 / 60.0
			await get_tree().physics_frame
		var steps := heard.filter(func(h: Array) -> bool: return h[0] == cue)
		check("%s: 2,4 m yürürken %d adım duyuldu" % [tag, steps.size()], steps.size() >= 3 and steps.size() <= 24)
		check("%s: adımlar yürüyenin yerinden" % tag, steps.all(func(h: Array) -> bool: return h[1].distance_to(body.global_position) < 3.0))

func test_the_guest_screams_over_the_whole_castle() -> void:
	await _open(1, NightRules.GUEST)
	var at := _alive(&"guest")[0].global_position
	camera.global_position = at + Vector3(70, 0, 0)
	await frames(2)
	heard.clear()
	EventBus.noise_made.emit(at, CastleTuning.GUEST_SCREAM, EventBus.NoiseKind.OBSTACLE, 0)
	check("çığlık duyuldu", _heard_at(&"portrait/scream", at))
	var voices := sfx._voices.filter(func(v: AudioStreamPlayer3D) -> bool: return v.playing and v.max_distance >= 100.0)
	equal("70 m öteden çalıyor", voices.size(), 1)
	if voices:
		check("yakında tablodan gür", voices[0].max_db > AudioRules.NEAR_CEILING_DB)

func test_a_flock_on_the_move_does_not_chatter_without_pause() -> void:
	await _open(CREATURES[&"penguins"])
	var body: Node3D = _alive(&"penguins")[0]
	for i in 6:
		EventBus.noise_made.emit(body.global_position, 1.0, EventBus.NoiseKind.OBSTACLE, 0)
		await get_tree().create_timer(0.5).timeout
	var chatter := heard.filter(func(h: Array) -> bool: return h[0] == &"penguins/chatter").size()
	check("3 saniyede %d cıvıltı" % chatter, chatter >= 2 and chatter <= 4)
