extends TestCase
## On şatonun kendi planında: her engelin sesi, şatodaki yerinden çıkıyor mu?

const HUSHED: Array[StringName] = [&"cat", &"creaky_floor", &"gold_floor", &"voice_door", &"height_gate"]

var level: Level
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

func _open(day: int) -> void:
	if level:
		level.free()
	level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	level.day = day
	add_child(level)
	EventBus.castle_ready.emit(day)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)

func _loop(cue: StringName) -> SoundLoop:
	for node in sfx.get_children():
		if node is SoundLoop and node.cue == cue and not node.is_ending():
			return node
	return null

func _near(at: Vector3, marker: LevelMarker) -> bool:
	return at.distance_to(marker.global_position) < 2.0 or marker.zone.grow(0.5).has_point(at)

func test_every_obstacle_sounds_from_its_place() -> void:
	for day in range(1, Castles.count() + 1):
		_open(day)
		for tag in Castles.obstacles(day):
			if tag in HUSHED:
				continue
			var markers := level.tagged(LevelMarker.Kind.HAZARD, tag)
			var label := "%d. şato, %s" % [day, tag]
			check("%s: planda yeri var" % label, not markers.is_empty())
			for marker in markers:
				camera.global_position = marker.global_position + Vector3.UP * 1.6
				await _settle()
				await _check_cycle(label, tag, marker)
				if ObstacleSounds.IDLE.has(tag):
					var idle := _loop(ObstacleSounds.IDLE[tag])
					check("%s: boştaki sesi yerinde" % label, idle != null and _near(idle.global_position, marker))
				if ObstacleSounds.NOISES.has(tag):
					_check_noise(label, tag, marker)

func _check_cycle(label: String, tag: StringName, marker: LevelMarker) -> void:
	if not ObstacleSounds.CYCLES.has(tag):
		return
	var cycle: Array = ObstacleSounds.CYCLES[tag]
	for on: bool in [true, false]:
		heard.clear()
		EventBus.castle_cycle_changed.emit(tag, on)
		await _settle()
		var once: StringName = cycle[2 if on else 4]
		if once:
			check("%s: %s yerinden" % [label, once], heard.any(func(h: Array) -> bool: return h[0] == once and _near(h[1], marker)))
		var turning: StringName = cycle[3 if on else 5]
		if turning:
			var loop := _loop(turning)
			check("%s: %s yerinden" % [label, turning], loop != null and _near(loop.global_position, marker))

func _check_noise(label: String, tag: StringName, marker: LevelMarker) -> void:
	var spots: Array[Vector3] = [marker.global_position]
	if marker.zone.has_volume():
		spots = [marker.zone.position, marker.zone.end]
	# Art arda duyuran engelin ikinci sesi aralık dolmadan çalmaz.
	if ObstacleSounds.NOISE_GAP.has(tag):
		spots.resize(1)
	for at in spots:
		heard.clear()
		EventBus.noise_made.emit(at, 1.0, EventBus.NoiseKind.OBSTACLE, 1 if tag == &"fog" else 0)
		equal("%s: gürültüsü" % label, heard.map(func(h: Array) -> StringName: return h[0]), [ObstacleSounds.NOISES[tag]])
