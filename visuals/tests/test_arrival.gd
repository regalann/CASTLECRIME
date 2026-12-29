extends TestCase
## Bir şatoya ilk gelişte oynayan film: ne zaman açılır, şatonun içinde neye bakar, nasıl biter.

const VISUALS := preload("res://visuals/visuals.tscn")
const CREATURES := preload("res://ai/creatures.tscn")
const TICK := 1.0 / 60.0
const CREWS: Array[Array] = [[1.85], [1.85, 1.2, 2.4, 0.8, 1.6], [Tuning.HEIGHT_MIN, Tuning.HEIGHT_MAX], [Tuning.HEIGHT_MAX, Tuning.HEIGHT_MAX, Tuning.HEIGHT_MAX, Tuning.HEIGHT_MAX, Tuning.HEIGHT_MAX]]

var finale: Finale
var castle: Level
var creatures: Creatures

func before_each() -> void:
	castle = null
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	finale = visuals.get_node(^"Finale")

func after_each() -> void:
	finale.close()
	finale.set_process_unhandled_input(true)

func _enter(day: int) -> void:
	if castle:
		creatures.free()
		castle.free()
	castle = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	add_child(castle)
	await castle.wait_navigation()
	creatures = CREATURES.instantiate()
	add_child(creatures)
	creatures.setup(castle)
	await process_frames()

func _start(day: int, seconds := int(Tuning.HEIST_TIME)) -> void:
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)
	EventBus.heist_time_changed.emit(seconds)

func _play(until: float) -> void:
	while finale.stage and finale.stage._clock < until:
		finale.stage._physics_process(TICK)
		finale.stage._process(TICK)
		finale._process(TICK)

func _nearest_flame(lights: CastleLights, eye: Camera3D) -> OmniLight3D:
	var flames := lights._casters.duplicate()
	flames.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool:
		return a.global_position.distance_to(eye.global_position) < b.global_position.distance_to(eye.global_position))
	return flames[0]

func _key(code: Key, echo := false) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	return event

func test_only_the_first_visit_is_shown() -> void:
	await _enter(1)
	_start(1)
	check("ilk gelişte film açılmadı", finale.stage is Arrival and finale.visible)
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 1)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	_start(1)
	check("aynı şatoya dönünce film yine açıldı", finale.stage == null and not finale.visible)
	EventBus.session_ended.emit(&"")
	_start(1, int(Tuning.HEIST_TIME) - 60)
	check("yarıda katılana film gösterildi", finale.stage == null)
	EventBus.heist_time_changed.emit(int(Tuning.HEIST_TIME))
	check("film soygunun ortasında açıldı", finale.stage == null)
	_start(1)
	check("yeni odada film açılmadı", finale.stage is Arrival)

func test_the_film_ends_in_the_players_eyes() -> void:
	await _enter(1)
	var eye := Camera3D.new()   # oyuncununki
	add_child(eye)
	eye.make_current()
	EventBus.castle_ready.emit(1)   # alevler yansın
	_start(1)
	var film := finale.stage as Arrival
	near("filmin süresi", finale.seconds_left(), Arrival.OUTSIDE + Arrival.GUARD + Arrival.SLEEPER, 0.05)
	var cues: Array[StringName] = []
	film.cue.connect(cues.append)
	_play(Arrival.OUTSIDE - 0.1)
	check("yol görünmüyor", film.source == FinaleStage.Source.STAGE and get_viewport().disable_3d)
	_play(Arrival.OUTSIDE + 0.1)
	check("şatonun içi görünmüyor", film.source == FinaleStage.Source.WINDOW and get_viewport().disable_3d)
	equal("pencere başka bir dünyaya açılıyor", film.window.find_world_3d(), castle.get_world_3d())
	near("görüntüdeki alevin gölgesi soluk", _nearest_flame(film.lights, film._eye).shadow_opacity, 1.0)
	_play(film.length() - 0.04)
	check("perde kapanmadı: %s" % film.opened(), film.opened() < 0.01)
	_play(film.length() + 0.1)
	near("oyuncunun önündeki alevin gölgesi soluk", _nearest_flame(film.lights, get_viewport().get_camera_3d()).shadow_opacity, 1.0)
	check("oyuncunun gözü görünmüyor", film.source == FinaleStage.Source.PLAYER and not get_viewport().disable_3d and not finale._view.visible)
	_play(film.length() + 1.0)
	check("film kendiliğinden kapanmadı", finale.stage == null and not finale.visible)
	equal("filmin anları", cues, [&"shush", &"peek", &"snore"] as Array[StringName])   # &"arrive" perdeyle birlikte çıkar

func test_a_key_skips_it() -> void:
	Controls.ensure_actions()
	await _enter(1)
	_start(1)
	finale._unhandled_input(_key(KEY_ENTER))
	check("soygunu başlatan tuş filmi geçti", finale.seconds_left() > 1.0)
	_play(1.0)
	finale._unhandled_input(_key(KEY_W, true))
	var talk: InputEvent = InputMap.action_get_events(Controls.PUSH_TO_TALK)[0].duplicate()
	talk.set(&"pressed", true)
	finale._unhandled_input(talk)
	check("basılı kalan tuş ya da konuşma tuşu filmi geçti", finale.seconds_left() > 1.0)
	finale._unhandled_input(_key(KEY_W))
	equal("tuş filmi geçmedi", finale.seconds_left(), 0.0)
	_play(finale.stage.length() + TICK * 2.0)
	check("tuştan sonra oyuncunun gözü açılmadı", finale.stage.source == FinaleStage.Source.PLAYER)

func test_trouble_cuts_it_short() -> void:
	await _enter(1)
	var me := Net.my_id()
	for trouble: Callable in [
			func() -> void: EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING),
			func() -> void: EventBus.cat_state_changed.emit(0, EventBus.CatState.CHASING),
			func() -> void: EventBus.player_stunned.emit(me, me + 1, 2.0),
			func() -> void: EventBus.player_shoved.emit(me, me + 1, Vector3.BACK)]:
		EventBus.session_ended.emit(&"")
		_start(1)
		_play(1.0)
		EventBus.player_stunned.emit(me + 1, me, 2.0)
		check("arkadaşın sersemlemesi filmi kesti", finale.seconds_left() > 1.0)
		trouble.call()
		equal("film kesilmedi", finale.seconds_left(), 0.0)

## Film sürerken oda kapanabilir. Kapanan film, aynı karede silinen şatoya bir daha bakmaz.
func test_a_closed_film_lets_go_of_the_castle() -> void:
	await _enter(1)
	_start(1)
	_play(Arrival.OUTSIDE + 0.5)
	finale.close()
	creatures.free()
	castle.free()
	castle = null
	await process_frames()
	check("film kapanmadı", finale.stage == null and not get_viewport().disable_3d)

## Kamera nöbetçiyle ve sahiple aynı odada durur, arada duvar yoktur.
func test_every_castle_shows_its_guard_and_its_owner() -> void:
	for day in range(1, Castles.count() + 1):
		await _enter(day)
		var id: StringName = Castles.for_day(day).id
		var shots: Dictionary[String, CastleShot] = { "nöbetçi": CastleShot.of_guard(castle, id), "sahip": CastleShot.of_owner(castle) }
		for who in shots:
			var shot := shots[who]
			check("%s: %s bulunamadı" % [id, who], shot != null)
			if shot == null:
				continue
			for at: Vector3 in [shot._far, shot._near]:
				equal("%s: kamera %s ile aynı odada değil" % [id, who], castle.room_at(at), castle.room_at(shot.subject()))
				check("%s: %s çok yakın: %s" % [id, who, at.distance_to(shot.subject())], at.distance_to(shot.subject()) > 1.2)
				var ray := PhysicsRayQueryParameters3D.create(at, shot.subject(), BodyTuning.SOLID)
				var hit := castle.get_world_3d().direct_space_state.intersect_ray(ray)
				check("%s: %s ile kamera arasında bir şey var" % [id, who], hit.is_empty() or hit.position.distance_to(shot.subject()) < 0.6)

func test_the_whole_crew_comes_along() -> void:
	for heights: Array in CREWS:
		var crew: Array[FinaleStage.Actor] = []
		for tall: float in heights:
			crew.append(FinaleStage.Actor.make(crew.size(), crew.size(), tall))
		var film := Arrival.new()
		var theme := CastleThemes.for_day(1 + heights.size())
		var cues: Array[StringName] = []
		add_child(film)
		film.setup(finale._layout(1 + heights.size()), theme, crew)
		film.cue.connect(cues.append)
		equal("gelenler", film._van.riders.size() + film._giants.size(), heights.size())
		var start := film._van.position.z
		var starry := ShootingStars.are_over(theme)
		equal("yıldızlı gecede yıldız bekliyor", film._star != null, starry)
		while film._clock < film.length():
			film._physics_process(TICK)
			film._process(TICK)
		check("yıldız kaymadı", film._star == null)
		equal("kayan yıldız", film.get_children().any(func(n: Node) -> bool: return n is ShootingStars and (n as ShootingStars).visible), starry)
		equal("fırtınalı gecenin şimşeği", cues.count(&"thunder"), int(theme.storm))
		var gap := film._van.position.z - Getaway.NOSE - film._gate
		check("kamyonet yanaşmadı: %s" % (start - film._van.position.z), start - film._van.position.z > 10.0)
		check("kamyonet duvara çarptı: %s" % gap, gap > 2.0)
		film.free()
