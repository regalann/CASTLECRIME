extends TestCase
## Şatoların engelleri: uyarı, şato saati, gürültü ve adımlar.

class FakePlayer extends Node3D:
	var peer_id := 7
	var height := Tuning.HEIGHT_MIN
	var ground := &""
	var swimming := false

	func floor_tag() -> StringName:
		return ground

	func is_swimming() -> bool:
		return swimming

class FakeObstacle extends Node3D:
	var obstacle_id := 0
	var tag := &""

var sfx: Sfx
var heard: Array[Array] = []

func before_each() -> void:
	heard.clear()
	var audio: GameAudio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	sfx = audio.get_node("%Sfx")
	sfx.played.connect(func(cue: StringName, _at: Vector3, _volume: float, pitch: float) -> void: heard.append([cue, pitch]))

func after_each() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	for child in get_children():
		child.queue_free()
	await _settle()

## Bilgisayar yavaşken arka arkaya fizik karesi koşabilir; her ikisinden de geçilmesini bekler.
func _settle() -> void:
	for i in 2:
		await get_tree().physics_frame
		await get_tree().process_frame

func _heard(cue: StringName) -> bool:
	return heard.any(func(h: Array) -> bool: return h[0] == cue)

func _loops() -> Array:
	return sfx.get_children().filter(func(n: Node) -> bool: return n is SoundLoop and not n.is_ending()) \
			.map(func(n: SoundLoop) -> StringName: return n.cue)

func _day_of(tag: StringName) -> int:
	for day in range(1, Castles.count() + 1):
		if tag in Castles.obstacles(day):
			return day
	return 0

func _obstacle(tag: StringName, at := Vector3.ZERO) -> FakeObstacle:
	var node := FakeObstacle.new()
	node.tag = tag
	node.add_to_group(ObstacleSounds.GROUP)
	add_child(node)
	node.global_position = at
	return node

func _start(tag: StringName) -> FakeObstacle:
	var node := _obstacle(tag, Vector3(2, 0, 0))
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, _day_of(tag))
	await _settle()
	return node

func test_every_obstacle_has_a_sound() -> void:
	# Zeminler adımla, sesli ve boy ölçer kapı ile vitrin isteyerek ses çıkarır; kedinin kendi sesi vardır.
	var asked := [&"cat", &"creaky_floor", &"gold_floor", &"voice_door", &"height_gate"]
	for day in range(1, Castles.count() + 1):
		for tag in Castles.obstacles(day):
			check("%s ses çıkarıyor" % tag, tag in asked or ObstacleSounds.CYCLES.has(tag) or ObstacleSounds.NOISES.has(tag))
	for tag in ObstacleSounds.CYCLES:
		check("%s şato saatinde var" % tag, CastleClock.CYCLES.has(tag))

func test_tables_name_real_sounds() -> void:
	for cycle: Array in ObstacleSounds.CYCLES.values():
		for i: int in [0, 2, 4]:
			check("%s sesi var" % cycle[i], not cycle[i] or SoundBank.CUES.has(cycle[i]))
		for i: int in [3, 5]:
			check("%s döngüsü var" % cycle[i], not cycle[i] or SoundBank.LOOPS.has(cycle[i]))
	for cue: StringName in ObstacleSounds.NOISES.values() + ObstacleSounds.STEPS.values().map(func(s: Array) -> StringName: return s[0]):
		check("%s sesi var" % cue, SoundBank.CUES.has(cue))
	for cue: StringName in ObstacleSounds.IDLE.values() + Ambience.BEDS.values():
		check("%s döngüsü var" % cue, SoundBank.LOOPS.has(cue))

func test_wind_warns_then_blows() -> void:
	var obstacles: ObstacleSounds = sfx.get_parent().get_node("Obstacles")
	_obstacle(&"wind", Vector3(2, 0, 0))
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, _day_of(&"wind"))
	# Kare beklemeden bakılır; yüklü makinede iki kare çeyrek saniyeyi aşar.
	near("uyarı esintiden 2 sn önce", obstacles._warn_in[&"wind"], CastleTuning.WIND_PERIOD - CastleTuning.WIND_TIME - 2.0, 0.01)
	obstacles._process(20.0)
	check("uyarı ıslığı", _heard(&"wind/warn"))
	EventBus.castle_cycle_changed.emit(&"wind", true)
	await _settle()
	check("esinti sürer", &"wind/gust" in _loops())
	EventBus.castle_cycle_changed.emit(&"wind", false)
	await _settle()
	check("esinti diner", &"wind/gust" not in _loops())

func test_gong_strikes_while_it_masks() -> void:
	await _start(&"clock_gong")
	EventBus.castle_cycle_changed.emit(&"clock_gong", true)
	await get_tree().create_timer(ObstacleSounds.GONG_WAIT + 0.3).timeout
	check("çan art arda vurur", heard.filter(func(h: Array) -> bool: return h[0] == &"clock/gong").size() >= 2)

func test_soldiers_march_until_the_music_stops() -> void:
	await _start(&"soldiers")
	check("yürürken müzik kutusu çalar", &"soldiers/music" in _loops())
	EventBus.castle_cycle_changed.emit(&"soldiers", true)
	await _settle()
	check("susunca tak diye dururlar", _heard(&"soldiers/stop"))
	check("müzik kesilir", &"soldiers/music" not in _loops())

func test_dragon_snores_and_breathes() -> void:
	await _start(&"dragon")
	check("nefes alırken duyar", &"dragon/breathe" in _loops())
	EventBus.castle_cycle_changed.emit(&"dragon", true)
	await _settle()
	check("horlar", &"dragon/snore" in _loops())
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 10)
	equal("soygun bitince susar", _loops(), [])

func test_noise_comes_from_the_nearest_obstacle() -> void:
	await _start(&"portrait")
	_obstacle(&"ghost", Vector3(20, 0, 0))
	EventBus.noise_made.emit(Vector3(2, 0, 0), CastleTuning.PORTRAIT_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
	check("tablo bağırır", _heard(&"portrait/scream"))
	check("uzaktaki hayalet karışmaz", not _heard(&"ghost/boo"))

## Gıcırdayan döşemenin kendi gürültüsü yoktur; üstündeki kazın bağırışını susturmamalı.
func test_a_wide_zone_does_not_swallow_the_noise_inside_it() -> void:
	await _start(&"creaky_floor")
	_obstacle(&"geese", Vector3(3, 0, 0))
	EventBus.noise_made.emit(Vector3(0.5, 0, 0), CastleTuning.GOOSE_HONK, EventBus.NoiseKind.OBSTACLE, 0)
	check("kaz bağırır", _heard(&"geese/honk"))

func test_short_players_cough_high() -> void:
	await _start(&"fog")
	add_child(_player())
	EventBus.noise_made.emit(Vector3(2, 0, 0), CastleTuning.COUGH_NOISE, EventBus.NoiseKind.OBSTACLE, 7)
	equal("öksürür", heard.back()[0], &"fog/cough")
	near("kısanınki ince", heard.back()[1], HeightRules.voice_pitch(Tuning.HEIGHT_MIN), 0.01)

func test_geese_waddle_and_murmur() -> void:
	var goose := await _start(&"geese")
	check("sürü gaklar", &"geese/murmur" in _loops())
	for i in 8:
		goose.position.x += 0.1
		await get_tree().physics_frame
	check("yürürken şapırdar", _heard(&"step/goose"))

func test_special_floors_and_water() -> void:
	var body := _player()
	add_child(body)
	body.ground = &"gold_floor"
	_step()
	check("altında altın sesi", _heard(&"step/gold"))
	body.ground = &"creaky_floor"
	_step()
	check("tahta gıcırdar", _heard(&"step/creak"))
	body.swimming = true
	_step()
	check("yüzerken kulaç", _heard(&"step/swim"))

func _step() -> void:
	EventBus.noise_made.emit(Vector3.ZERO, Tuning.STEP_WALK, EventBus.NoiseKind.STEP, 7)

func _player() -> FakePlayer:
	var body := FakePlayer.new()
	body.add_to_group(&"players")
	return body
