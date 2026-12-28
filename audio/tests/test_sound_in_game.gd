extends TestCase
## Ses, asıl oyunun içinde: gerçek şato, gövde, kedi ve şato sahibiyle.

const SAVE := "user://test_sound_save.json"
const CRASH := 40.0             # şatonun öbür ucundan duyulan gürültü

var main: GameMain
var audio: GameAudio
var heard: Array[StringName] = []

func before_each() -> void:
	heard.clear()
	Net.transport = EnetTransport.new(randi_range(40000, 49000))
	main = load("res://gameplay/main/main.tscn").instantiate()
	main.save_path = SAVE
	add_child(main)
	for child in main.get_children():
		if child is GameAudio:
			audio = child
	# Ana sahneye takılana kadar burada eklenir.
	if audio == null:
		audio = preload("res://audio/game_audio.tscn").instantiate()
		main.add_child(audio)
	(audio.get_node("%Sfx") as Sfx).played.connect(func(cue: StringName, _at: Vector3, _volume: float, _pitch: float) -> void: heard.append(cue))
	await frames(2)

func after_each() -> void:
	Net.leave()
	main.queue_free()
	audio = null
	Net.transport = EnetTransport.new()
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	await frames(2)

func _until(condition: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await get_tree().process_frame
	return condition.call()

func _owner() -> Node3D:
	return get_tree().get_first_node_in_group(&"castle_owner")

func _loops() -> Array:
	return audio.get_node("%Sfx").get_children().filter(func(n: Node) -> bool: return n is SoundLoop and not n.is_ending()) \
			.map(func(n: SoundLoop) -> StringName: return n.cue)

func test_a_heist_sounds_alive() -> void:
	equal("oda kuruldu", Net.host("Ada"), OK)
	check("host şatoda", await _until(func() -> bool: return not main.world.is_waiting()))
	EventBus.phase_advance_requested.emit()
	await frames(10)
	var music: MusicDirector = audio.get_node("Music")
	check("soygun müziği", music.is_heist_playing())
	check("sahip horluyor", &"owner/snore" in _loops())
	check("kedi mırlıyor", &"cat/sleep" in _loops())
	check("gece sesi", await _until(func() -> bool: return &"ambience/night" in _loops(), 2.0))

	var body := main.world.players.local_body()
	main.world.rig().controls_enabled = false
	body.move_input = Vector2(0, -1)
	check("yürüyünce ayak sesi", await _until(func() -> bool: return heard.any(func(cue: StringName) -> bool: return cue.begins_with("step/")), 4.0))
	body.move_input = Vector2.ZERO

	# Sahip duyduğu yere yürür; hiç ses duymadan uyanırsa yatağının yanında durup bakınabilir.
	var bed := _owner().global_position
	EventBus.noise_made.emit(body.global_position, CRASH, EventBus.NoiseKind.ITEM, body.peer_id)
	EventBus.noise_meter_changed.emit(Tuning.METER_MAX)
	check("sayaç dolunca sahip bağırır", await _until(func() -> bool: return &"owner/wake" in heard, 4.0))
	check("horlaması kesilir", await _until(func() -> bool: return &"owner/snore" not in _loops(), 0.5))
	check("sahip sesin geldiği yere yürür", await _until(func() -> bool: return _owner().global_position.distance_to(bed) > 4.0, 12.0))
	check("ararken her adımda terliği duyulur: %d" % heard.count(&"step/owner"), heard.count(&"step/owner") >= 4)

	Net.leave()
	await get_tree().create_timer(1.0).timeout
	equal("odadan çıkınca şato susar", _loops(), [])
	check("menü müziği döner", music.is_lobby_playing())
